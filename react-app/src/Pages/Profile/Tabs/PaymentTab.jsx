import React, { useEffect, useState } from "react";
import { getTransactions } from "../../../Services/TransactionApi";
import NothingFound from "../../../Components/Nothing/NothingFound";
import styles from "./PaymentTab.module.css";

export default function PaymentTab() {
  const [list, setList] = useState([]);
  const [loading, setLoading] = useState(true);

  const loadTransactions = () => {
    setLoading(true);
    getTransactions({ page: 1, pageSize: 20 })
      .then((res) => {
        if (res.data?.items) setList(res.data.items);
      })
      .catch(() => setList([]))
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    loadTransactions();
    
    // Refresh when tab becomes visible (user returns from payment)
    const handleVisibilityChange = () => {
      if (!document.hidden) {
        loadTransactions();
      }
    };
    
    document.addEventListener("visibilitychange", handleVisibilityChange);
    return () => document.removeEventListener("visibilitychange", handleVisibilityChange);
  }, []);

  return (
    <div className={styles.page}>
      <div className={styles.container}>
        <h2>Payment History</h2>

        {loading ? (
          <div style={{ textAlign: "center", padding: "40px", color: "#6b7280" }}>
            Loading...
          </div>
        ) : list.length === 0 ? (
          <NothingFound
            imageSrc="/src/assets/sad_cloud.png"
            title="No payments yet"
            message="When you purchase services, your transactions will appear here."
          />
        ) : (
          <div className={styles.tableWrapper}>
            <table className={styles.table}>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Amount</th>
                  <th>Status</th>
                  <th>Created</th>
                </tr>
              </thead>
              <tbody>
                {list.map((t) => (
                  <tr key={t.transactionId}>
                    <td>{t.transactionId}</td>
                    <td>
                      {t.amount.toLocaleString("vi-VN")} {t.currency}
                    </td>
                    <td>
                      <span
                        className={`${styles.statusBadge} ${
                          styles[
                            "status" +
                              (t.status?.charAt(0).toUpperCase() +
                                t.status?.slice(1).toLowerCase())
                          ]
                        }`}
                      >
                        {t.status}
                      </span>
                    </td>
                    <td>
                      {new Date(t.createdAt).toLocaleString("vi-VN", {
                        year: "numeric",
                        month: "2-digit",
                        day: "2-digit",
                        hour: "2-digit",
                        minute: "2-digit",
                      })}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
