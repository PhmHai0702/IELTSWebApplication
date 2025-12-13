// src/Pages/Transaction/PaymentSuccess.jsx
import React, { useEffect, useState } from "react";
import { useSearchParams, Link, useNavigate } from "react-router-dom";
import { CheckCircle, XCircle, PartyPopper } from "lucide-react";
import confetti from "canvas-confetti";
import styles from "./PaymentSuccess.module.css";
import axios from "axios";
import { getApiUrl } from "../../config/api";
import useAuth from "../../Hook/UseAuth";

export default function PaymentSuccess() {
  const [params] = useSearchParams();
  const navigate = useNavigate();
  const { refreshUser } = useAuth();
  const [verifying, setVerifying] = useState(false);
  const sessionId = params.get("session_id");
  const success = params.get("success") === "true" || sessionId;
  const canceled = params.get("canceled") === "true";

  useEffect(() => {
    // Always try to verify payment when on success page
    if (success) {
      console.log("[PaymentSuccess] Payment success detected, verifying payment...");
      console.log("[PaymentSuccess] Session ID:", sessionId || "not provided");
      setVerifying(true);
      
      // Verify payment (with or without sessionId - backend will handle both cases)
      const verifyData = sessionId ? { sessionId } : {};
      
      axios
        .post(
          getApiUrl("vip") + "/verify",
          verifyData,
          { withCredentials: true }
        )
        .then((response) => {
          console.log("[PaymentSuccess] Payment verified successfully:", response.data);
          // Wait a bit for database to update, then refresh user multiple times
          let retryCount = 0;
          const maxRetries = 5;
          const refreshUserWithRetry = () => {
            refreshUser()
              .then((userData) => {
                console.log("[PaymentSuccess] User data refreshed:", userData);
                // Check both camelCase and lowercase
                const isVip = userData?.isVip || userData?.isvip || false;
                const vipExpireAt = userData?.vipExpireAt || userData?.vipExpireAt;
                console.log("[PaymentSuccess] User VIP status - isVip:", userData?.isVip, "isvip:", userData?.isvip, "final:", isVip);
                console.log("[PaymentSuccess] User VIP expireAt:", vipExpireAt);
                // If still not VIP and haven't exceeded retries, try again
                if (!isVip && retryCount < maxRetries) {
                  retryCount++;
                  console.log(`[PaymentSuccess] Retrying refresh (${retryCount}/${maxRetries})...`);
                  setTimeout(refreshUserWithRetry, 2000);
                } else if (isVip) {
                  console.log("[PaymentSuccess] ✅ VIP status confirmed!");
                } else {
                  console.log("[PaymentSuccess] ⚠️ VIP status still false after all retries");
                }
              })
              .catch((err) => {
                console.error("[PaymentSuccess] Error refreshing user:", err);
                if (retryCount < maxRetries) {
                  retryCount++;
                  setTimeout(refreshUserWithRetry, 2000);
                }
              });
          };
          setTimeout(refreshUserWithRetry, 1500);
        })
        .catch((err) => {
          console.error("[PaymentSuccess] Error verifying payment:", err);
          console.error("[PaymentSuccess] Error details:", err.response?.data);
          console.error("[PaymentSuccess] Error status:", err.response?.status);
          // Still try to refresh user after delay (webhook might have processed it)
          setTimeout(() => {
            refreshUser().then((userData) => {
              console.log("[PaymentSuccess] User data refreshed after verify error:", userData);
              const isVip = userData?.isVip || userData?.isvip || false;
              console.log("[PaymentSuccess] User VIP status after error:", isVip);
            }).catch(refreshErr => {
              console.error("[PaymentSuccess] Error refreshing user after verify error:", refreshErr);
            });
          }, 3000);
        })
        .finally(() => {
          setVerifying(false);
        });
    }
  }, [success, sessionId, refreshUser]);

  useEffect(() => {
    if (success && !verifying) {
      const duration = 2 * 1000;
      const end = Date.now() + duration;

      const frame = () => {
        confetti({
          particleCount: 4,
          angle: 60,
          spread: 60,
          origin: { x: 0 },
          colors: ["#2563eb", "#facc15", "#22c55e", "#3b82f6"],
        });
        confetti({
          particleCount: 4,
          angle: 120,
          spread: 60,
          origin: { x: 1 },
          colors: ["#2563eb", "#facc15", "#22c55e", "#3b82f6"],
        });
        if (Date.now() < end) requestAnimationFrame(frame);
      };
      frame();
    }
  }, [success, verifying]);

  // Stripe redirects to success URL only when payment succeeds
  // If canceled=true, show canceled message, otherwise show success
  const isCanceled = canceled === true;
  const isSuccess = !isCanceled; // Default to success if not explicitly canceled

  return (
    <div className={styles.wrapper}>
      {isSuccess && (
        <div className={`${styles.message} ${styles.success}`}>
          <PartyPopper className={styles.icon} size={60} />
          <h2>Payment Successful!</h2>
          <p>
            {verifying
              ? "Verifying your payment..."
              : "You have been upgraded to a VIP account. Thank you for your support!"}
          </p>
          {!verifying && (
            <Link to="/profile" className={styles.link}>
              <CheckCircle size={18} />
              <span>View account information</span>
            </Link>
          )}
        </div>
      )}

      {isCanceled && (
        <div className={`${styles.message} ${styles.canceled}`}>
          <XCircle className={styles.icon} size={60} />
          <h2>Payment Canceled</h2>
          <p>You can try again anytime.</p>
          <Link to="/vipplans" className={styles.link}>
            <XCircle size={18} />
            <span>Return to select VIP plan</span>
          </Link>
        </div>
      )}
    </div>
  );
}
