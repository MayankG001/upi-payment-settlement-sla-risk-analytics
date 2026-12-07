import numpy as np
import pandas as pd
from sklearn.ensemble import IsolationForest
from sklearn.preprocessing import StandardScaler

df = pd.read_csv("upi_merchant_settlement_raw.csv", parse_dates=["txn_timestamp"])

df["txn_hour"] = df["txn_timestamp"].dt.hour
df["is_peak_window"] = np.where(df["txn_hour"].between(19, 21), 1, 0)
df["is_tech_decline"] = np.where(df["txn_status"] == "FAILED_TECH", 1, 0)
df["is_sla_breach"] = np.where((df["txn_status"] == "SUCCESS") & (df["settlement_tat_hours"] > 24.0), 1, 0)

merchant_features = (
    df.groupby(["merchant_id", "merchant_category", "city"], as_index=False)
    .agg(
        total_txns=("txn_id", "count"),
        total_gtv_inr=("amount_inr", "sum"),
        tech_declines=("is_tech_decline", "sum"),
        sla_breaches=("is_sla_breach", "sum"),
        avg_latency_ms=("switch_latency_ms", "mean"),
        avg_tat_hours=("settlement_tat_hours", "mean"),
    )
)

merchant_features["tech_decline_rate_pct"] = np.round(
    merchant_features["tech_declines"] / merchant_features["total_txns"] * 100.0, 2
)
merchant_features["sla_breach_rate_pct"] = np.round(
    merchant_features["sla_breaches"] / merchant_features["total_txns"] * 100.0, 2
)

feature_cols = ["tech_decline_rate_pct", "sla_breach_rate_pct", "avg_latency_ms", "avg_tat_hours"]
scaler = StandardScaler()
X_scaled = scaler.fit_transform(merchant_features[feature_cols])

iso = IsolationForest(n_estimators=200, contamination=0.075, random_state=42)
merchant_features["anomaly_flag"] = iso.fit_predict(X_scaled)
merchant_features["anomaly_score"] = np.round(-iso.decision_function(X_scaled), 4)
merchant_features["risk_segment"] = np.where(
    merchant_features["anomaly_flag"] == -1, "High_Risk_Anomaly", "Normal"
)

enriched_df = df.merge(
    merchant_features[["merchant_id", "anomaly_score", "risk_segment"]],
    on="merchant_id",
    how="left",
)

enriched_df.to_csv("BI_UPI_Transactions_Enriched.csv", index=False)
merchant_features.sort_values("anomaly_score", ascending=False).to_csv(
    "BI_Merchant_SLA_Risk_Scorecard.csv", index=False
)
print("Exported BI_UPI_Transactions_Enriched.csv and BI_Merchant_SLA_Risk_Scorecard.csv")
