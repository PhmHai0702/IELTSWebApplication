import React, { useEffect, useState } from "react";
import { getAllVipPlans } from "../../Services/VipPlanApi";
import { createVipCheckout } from "../../Services/VipPaymentApi";
import { getTransactions } from "../../Services/TransactionApi";
import AppLayout from "../../Components/Layout/AppLayout";
import GeneralSidebar from "../../Components/Layout/GeneralSidebar";
import NothingFound from "../../Components/Nothing/NothingFound";
import styles from "./VipPlans.module.css";
import { Crown, Loader2, CheckCircle } from "lucide-react";
import ConfirmationPopup from "../../Components/Common/ConfirmationPopup";
import useAuth from "../../Hook/UseAuth";

export default function VipPlans() {
  const [plans, setPlans] = useState([]);
  const [loading, setLoading] = useState(true);
  const [processingPlanId, setProcessingPlanId] = useState(null);
  const [currentPlanId, setCurrentPlanId] = useState(null);
  const { user } = useAuth();

  const [popup, setPopup] = useState({
    show: false,
    message: "",
    title: "Notification",
  });

  useEffect(() => {
    getAllVipPlans()
      .then((res) => setPlans(res.data))
      .catch((err) => {
        console.error("Error fetching VIP plans:", err);
        setPopup({
          show: true,
          message: "Failed to load VIP plans. Please try again.",
        });
      })
      .finally(() => setLoading(false));
  }, []);

  // Get current active plan from user's transactions
  useEffect(() => {
    const isVip = user?.isVip || user?.isvip || false;
    const vipExpireAt = user?.vipExpireAt;
    
    console.log("[VipPlans] User VIP status:", isVip, "User:", user);
    console.log("[VipPlans] VIP Expire At:", vipExpireAt);
    
    // Check if VIP is still active (not expired)
    const isVipActive = isVip && vipExpireAt && new Date(vipExpireAt) > new Date();
    console.log("[VipPlans] Is VIP Active:", isVipActive);
    
    if (isVipActive && user?.userId) {
      getTransactions({ page: 1, pageSize: 20, filterStatus: "PAID", sortBy: "createdAt", sortDir: "desc" })
        .then((res) => {
          const transactions = res.data?.items || [];
          console.log("[VipPlans] All transactions:", transactions);
          console.log("[VipPlans] Transactions with planId:", transactions.filter(t => t.planId));
          
          // Get the most recent paid transaction with a plan
          const recentTxn = transactions.find((t) => {
            const hasPlanId = (t.planId && t.planId > 0) || (t.PlanId && t.PlanId > 0);
            return hasPlanId;
          });
          
          console.log("[VipPlans] Recent transaction with plan:", recentTxn);
          
          if (recentTxn) {
            const planId = recentTxn.planId || recentTxn.PlanId;
            if (planId) {
              console.log("[VipPlans] Setting currentPlanId to:", planId);
              setCurrentPlanId(planId);
            } else {
              console.log("[VipPlans] Transaction found but no planId");
            }
          } else {
            console.log("[VipPlans] No transaction with planId found");
            setCurrentPlanId(null);
          }
        })
        .catch((err) => {
          console.error("[VipPlans] Error fetching transactions:", err);
          setCurrentPlanId(null);
        });
    } else {
      console.log("[VipPlans] User is not VIP active or userId not available");
      setCurrentPlanId(null);
    }
  }, [user]);

  const handleBuyVip = async (planId) => {
    setProcessingPlanId(planId);
    try {
      // Send userId if available from auth
      const userId = user?.userId || user?.id;
      const response = await createVipCheckout(planId, userId);
      console.log("Checkout response:", response);
      
      // Handle both camelCase and PascalCase response formats
      const sessionUrl = response.data?.sessionUrl || response.data?.SessionUrl;
      
      if (sessionUrl && sessionUrl.trim() !== "") {
        console.log("Redirecting to:", sessionUrl);
        window.location.href = sessionUrl;
      } else {
        console.error("No session URL in response:", response.data);
        setPopup({
          show: true,
          message: response.data?.message || "Unable to create checkout session. Please try again.",
          title: "Payment Error",
        });
        setProcessingPlanId(null);
      }
    } catch (error) {
      console.error("Error creating Stripe checkout session:", error);
      console.error("Full error object:", error);
      console.error("Error response:", error.response);
      console.error("Error response data:", error.response?.data);
      console.error("Error response status:", error.response?.status);
      
      // Extract error message from various possible locations
      let errorMessage = "Unable to connect to payment server. Please check your connection and try again.";
      
      if (error.response?.data) {
        const responseData = error.response.data;
        
        // Handle different response formats
        if (typeof responseData === 'string') {
          // If response is a plain string
          errorMessage = responseData;
        } else if (responseData.message) {
          // Standard format: { message: "..." }
          errorMessage = responseData.message;
        } else if (responseData.error) {
          // Alternative format: { error: "..." }
          errorMessage = responseData.error;
        } else if (responseData.title) {
          // ASP.NET validation format: { title: "..." }
          errorMessage = responseData.title;
        } else if (Array.isArray(responseData)) {
          // Array of errors
          errorMessage = responseData.map(err => err.message || err).join(', ');
        } else {
          // Try to stringify the whole object
          try {
            errorMessage = JSON.stringify(responseData);
          } catch {
            errorMessage = String(responseData);
          }
        }
      } else if (error.message) {
        errorMessage = error.message;
      }
      
      console.log("Extracted error message:", errorMessage);
      
      setPopup({
        show: true,
        message: errorMessage,
        title: "Payment Error",
      });
      setProcessingPlanId(null);
    }
  };

  if (loading) {
    return (
      <AppLayout sidebar={<GeneralSidebar />} title="VIP Plans">
        <div className={styles.loadingContainer}>
          <Loader2 size={40} className={styles.spinner} />
          <p>Loading VIP plans...</p>
        </div>

        {/* Popup */}
        <ConfirmationPopup
          isOpen={popup.show}
          message={popup.message}
          title={popup.title || "Notification"}
          confirmText="OK"
          cancelText="Close"
          type="warning"
          onConfirm={() => setPopup({ show: false, message: "", title: "Notification" })}
          onClose={() => setPopup({ show: false, message: "", title: "Notification" })}
        />
      </AppLayout>
    );
  }

  if (!plans || plans.length === 0) {
    return (
      <AppLayout sidebar={<GeneralSidebar />} title="VIP Plans">
        <NothingFound
          title="No VIP plans available"
          message="Currently there are no VIP plans created."
          imageSrc="/src/assets/sad_cloud.png"
          actionLabel="Back to Home"
          to="/home"
        />

        {/* Popup */}
        <ConfirmationPopup
          isOpen={popup.show}
          message={popup.message}
          title={popup.title || "Notification"}
          confirmText="OK"
          cancelText="Close"
          type="warning"
          onConfirm={() => setPopup({ show: false, message: "", title: "Notification" })}
          onClose={() => setPopup({ show: false, message: "", title: "Notification" })}
        />
      </AppLayout>
    );
  }

  return (
    <AppLayout sidebar={<GeneralSidebar />} title="VIP Plans">
      <div className={styles.container}>
        <h1 className={styles.title}>
          <Crown className={styles.crownIcon} /> Choose Your VIP Plan
        </h1>

        <div className={styles.planGrid}>
          {plans.map((plan) => {
            const isCurrentPlan = currentPlanId === plan.vipPlanId;
            const isVip = user?.isVip || user?.isvip || false;
            const vipExpireAt = user?.vipExpireAt;
            const isVipActive = isVip && vipExpireAt && new Date(vipExpireAt) > new Date();
            
            // Show status if:
            // 1. User is VIP active AND currentPlanId matches this plan's vipPlanId
            // OR
            // 2. User is VIP active AND we couldn't find a transaction (fallback - show on all plans or first plan)
            const showCurrentStatus = isVipActive && (isCurrentPlan || (!currentPlanId && plan.vipPlanId === plans[0]?.vipPlanId));
            
            console.log(`[VipPlans] Plan ${plan.vipPlanId} (${plan.planName || plan.name}):`, {
              currentPlanId,
              planVipPlanId: plan.vipPlanId,
              isCurrentPlan,
              isVip,
              isVipActive,
              showCurrentStatus,
              vipExpireAt,
              isFirstPlan: plan.vipPlanId === plans[0]?.vipPlanId
            });

            return (
              <div key={plan.vipPlanId} className={styles.planCard}>
                {/* Header: Plan Name */}
                <div className={styles.cardHeader}>
                  <div className={styles.headerContent}>
                    <h3>{plan.planName || plan.name}</h3>
                    {showCurrentStatus && (
                      <span className={styles.currentBadge}>
                        <CheckCircle size={16} />
                        Currently Using
                      </span>
                    )}
                  </div>
                </div>

                {/* Body: Description, Duration, Price */}
                <div className={styles.cardBody}>
                  <div className={styles.descriptionSection}>
                    <span className={styles.infoLabel}>Description:</span>
                    <span className={styles.descriptionValue}>
                      {plan.description || "null"}
                    </span>
                  </div>
                  <div className={styles.planInfo}>
                    <div className={styles.infoRow}>
                      <span className={styles.infoLabel}>Duration:</span>
                      <span className={styles.infoValue}>{plan.durationDays} days</span>
                    </div>
                    <div className={styles.infoRow}>
                      <span className={styles.infoLabel}>Price:</span>
                      <span className={styles.infoValue}>
                        {plan.price.toLocaleString("vi-VN")} VND
                      </span>
                    </div>
                  </div>
                </div>

                {/* Footer: Buy Button (aligned right) */}
                <div className={styles.cardFooter}>
                  <button
                    className={styles.buyBtn}
                    onClick={() => handleBuyVip(plan.vipPlanId)}
                    disabled={processingPlanId === plan.vipPlanId || showCurrentStatus}
                  >
                    {processingPlanId === plan.vipPlanId ? (
                      <>
                        <Loader2 size={18} className={styles.spinner} style={{ marginRight: 6 }} /> Processing...
                      </>
                    ) : showCurrentStatus ? (
                      <>
                        <CheckCircle size={18} style={{ marginRight: 6 }} /> Active Plan
                      </>
                    ) : (
                      <>
                        <Crown size={18} style={{ marginRight: 6 }} /> Buy VIPs
                      </>
                    )}
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Popup */}
      <ConfirmationPopup
        isOpen={popup.show}
        message={popup.message}
        title={popup.title || "Notification"}
        confirmText="OK"
        cancelText="Close"
        type="warning"
        onConfirm={() => setPopup({ show: false, message: "", title: "Notification" })}
        onClose={() => setPopup({ show: false, message: "", title: "Notification" })}
      />
    </AppLayout>
  );
}
