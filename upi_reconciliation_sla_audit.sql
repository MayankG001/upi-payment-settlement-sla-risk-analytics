-- FinTech Payment Operations & Merchant Settlement Reconciliation Pipeline
-- Engine: PostgreSQL 15+ / BigQuery Standard SQL
-- Purpose: Diagnose peak-hour PSP technical declines, T+1 settlement SLA breaches, and merchant working capital exposure
-- Source Table: upi_merchant_settlement_raw (50,000 Q3 FY26 UPI transactions across 600 merchants & 5 PSP switches)

WITH base_transactions AS (
    SELECT
        txn_id,
        CAST(txn_timestamp AS TIMESTAMP) AS txn_ts,
        EXTRACT(HOUR FROM CAST(txn_timestamp AS TIMESTAMP)) AS txn_hour,
        DATE_TRUNC('week', CAST(txn_timestamp AS TIMESTAMP)) AS txn_week,
        merchant_id,
        merchant_category,
        city,
        psp_bank_switch,
        payment_rail,
        amount_inr,
        txn_status,
        decline_code,
        switch_latency_ms,
        settlement_tat_hours,
        CASE
            WHEN EXTRACT(HOUR FROM CAST(txn_timestamp AS TIMESTAMP)) BETWEEN 19 AND 21 THEN 'Peak_Window_19_21'
            ELSE 'Off_Peak_Window'
        END AS traffic_window,
        CASE
            WHEN txn_status = 'FAILED_TECH' THEN 1
            ELSE 0
        END AS is_tech_decline,
        CASE
            WHEN txn_status = 'SUCCESS' AND settlement_tat_hours > 24.0 THEN 1
            ELSE 0
        END AS is_sla_breach
    FROM upi_merchant_settlement_raw
),

-- Query 1: PSP Bank Switch Reliability, Latency & Peak vs. Off-Peak Diagnostics
psp_performance_summary AS (
    SELECT
        psp_bank_switch,
        payment_rail,
        traffic_window,
        COUNT(*) AS total_attempts,
        SUM(CASE WHEN txn_status = 'SUCCESS' THEN 1 ELSE 0 END) AS successful_txns,
        SUM(is_tech_decline) AS technical_declines,
        ROUND(
            100.0 * SUM(CASE WHEN txn_status = 'SUCCESS' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0),
            2
        ) AS auth_success_rate_pct,
        ROUND(
            100.0 * SUM(is_tech_decline) / NULLIF(COUNT(*), 0),
            2
        ) AS tech_decline_rate_pct,
        ROUND(AVG(switch_latency_ms), 0) AS avg_latency_ms,
        ROUND(SUM(CASE WHEN is_tech_decline = 1 THEN amount_inr ELSE 0 END) / 10000000.0, 2) AS leaked_gtv_cr
    FROM base_transactions
    GROUP BY 1, 2, 3
),

-- Query 2: Merchant T+1 Settlement SLA Breach & Trapped Working Capital Scorecard
merchant_sla_exposure AS (
    SELECT
        merchant_id,
        merchant_category,
        city,
        COUNT(*) AS total_txns,
        ROUND(SUM(amount_inr) / 100000.0, 2) AS total_gtv_lakh,
        SUM(is_tech_decline) AS tech_decline_txns,
        ROUND(100.0 * SUM(is_tech_decline) / NULLIF(COUNT(*), 0), 2) AS tech_decline_rate_pct,
        SUM(is_sla_breach) AS sla_breach_txns,
        ROUND(
            100.0 * SUM(is_sla_breach) /
            NULLIF(SUM(CASE WHEN txn_status = 'SUCCESS' THEN 1 ELSE 0 END), 0),
            2
        ) AS sla_breach_rate_pct,
        ROUND(SUM(CASE WHEN is_sla_breach = 1 THEN amount_inr ELSE 0 END) / 100000.0, 2) AS trapped_working_capital_lakh,
        ROUND(AVG(switch_latency_ms), 0) AS avg_switch_latency_ms,
        ROUND(AVG(CASE WHEN txn_status = 'SUCCESS' THEN settlement_tat_hours END), 2) AS avg_settlement_tat_hours
    FROM base_transactions
    GROUP BY 1, 2, 3
)

SELECT
    m.merchant_id,
    m.merchant_category,
    m.city,
    m.total_txns,
    m.total_gtv_lakh,
    m.tech_decline_txns,
    m.tech_decline_rate_pct,
    m.sla_breach_txns,
    m.sla_breach_rate_pct,
    m.trapped_working_capital_lakh,
    m.avg_switch_latency_ms,
    m.avg_settlement_tat_hours,
    CASE
        WHEN m.sla_breach_rate_pct >= 50.0 OR m.trapped_working_capital_lakh >= 15.0 THEN 'P1_Immediate_Treasury_Escalation'
        WHEN m.sla_breach_rate_pct >= 20.0 OR m.tech_decline_rate_pct >= 5.0 THEN 'P2_PSP_Reroute_Watchlist'
        ELSE 'P3_Standard_SLA'
    END AS ops_action_tier
FROM merchant_sla_exposure m
ORDER BY m.trapped_working_capital_lakh DESC, m.sla_breach_rate_pct DESC;
