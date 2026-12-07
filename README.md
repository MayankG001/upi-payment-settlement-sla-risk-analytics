# UPI Merchant Payment Operations & T+1 Settlement SLA Analytics

## Business Context & Problem Statement
High-volume digital payment aggregators process millions of daily UPI transactions across multiple Partner Service Provider (PSP) bank switches. However, intermittent switch timeouts during peak evening checkout windows (`19:00–21:59 IST`) and delayed `T+1` merchant payouts (>24 hours) directly erode Gross Transaction Value (GTV) and merchant retention.

This project audits **50,000 Q3 FY26 UPI merchant transactions (₹124.12 Cr GTV)** across **600 merchants**, **8 Indian cities**, **5 PSP bank switches**, and **4 payment rails** (`UPI Intent`, `UPI QR`, `UPI Collect`, `RuPay Credit on UPI`) to isolate technical failure bottlenecks, quantify working-capital SLA delays, and model a dynamic PSP smart-routing intervention.

---

## Executive Findings & Financial Impact
* **Checkout Congestion Surge:** Overall checkout failure rates surge **2.14x** during evening peak windows (**4.95%** during `19:00–21:59 IST` vs. **2.31%** off-peak).
* **Technical GTV Leakage:** Isolated **832 technical switch declines** (`U30_ISSUER_TIMEOUT`, `U16_RISK_THRESHOLD`, `NPCI_U67_DEEMED_PENDING`), representing **₹2.08 Cr** in quarterly leaked GTV.
* **PSP Switch Divergence:** `SBI UPI Switch` (**2.76%** technical decline rate, **717 ms** average latency, **21.57%** T+1 SLA breach rate) and `Yes Bank PSP` (**2.46%** technical decline rate, **632 ms** latency) exhibit more than double the technical failure rate of `HDFC Bank PSP` (**1.20%**).
* **T+1 Settlement SLA Compliance:** Identified **7,193 completed payouts** exceeding the 24-hour T+1 settlement window, locking up **₹17.67 Cr** in delayed merchant working capital.
* **ML Risk Segmentation & ROI Simulation:** Trained an **Isolation Forest** anomaly detection model (`contamination = 0.075`) flagging **45 high-risk merchants**. Simulating a dynamic smart-routing rule that shifts peak traffic away from degraded switches recovers **41.5%** of technical declines, generating **₹3.45 Cr in annualized GTV** and **₹4.31 Lakh** in incremental net MDR revenue.

---

## Repository Structure
```text
├── upi_merchant_settlement_raw.csv                 # 50,000-row Q3 FY26 UPI payment & settlement ledger
├── upi_reconciliation_sla_audit.sql                # PostgreSQL/BigQuery CTE pipeline for reconciliation & SLA auditing
├── psp_routing_anomaly_engine.py                   # Python Isolation Forest anomaly detection & BI data exporter
├── BI_UPI_Transactions_Enriched.csv                # Enriched 50,000-row dataset with ML risk flags for BI
├── BI_Merchant_SLA_Risk_Scorecard.csv              # 600-merchant risk scorecard ranked by anomaly score
├── UPI_Settlement_Reconciliation_Model.xlsx        # Formula-driven Excel reconciliation & sensitivity workbook
├── UPI_Payment_Operations_Dashboard.twb            # Interactive Tableau dashboard for switch & SLA diagnostics
├── Executive_Case_Study_UPI_Settlement_SLA.pdf     # 1-page executive consulting case study
└── README.md                                       # Project documentation, schema & resume summary
```

---

## Data Methodology & Regulatory Benchmarks
* **NPCI UPI Ecosystem & Response Code Schema:** Transaction rails and decline reason codes (`U30_ISSUER_TIMEOUT`, `U16_RISK_THRESHOLD`, `NPCI_U67_DEEMED_PENDING`, `ZA_INSUFFICIENT_FUNDS`, `ZM_INVALID_MPIN`, `Z9_USER_CANCELLED`) follow [NPCI UPI Product & Ecosystem Statistics](https://www.npci.org.in/what-we-do/upi/product-statistics).
* **RBI Settlement Turnaround Time (TAT) Framework:** T+1 24-hour merchant payout compliance thresholds align with the [Reserve Bank of India (RBI) Harmonisation of Turnaround Time (TAT) Guidelines](https://www.rbi.org.in/).

---

## Executive Summary
> **FinTech Payment Operations & UPI Settlement SLA Analytics | SQL, Python, Excel, Tableau**
> * Audited **50,000+ UPI merchant transactions** (**₹124.12 Cr GTV**) across 600 merchants and 5 PSP bank switches using multi-stage **SQL CTEs** to diagnose payment declines and T+1 settlement SLA breaches (>24 hours).
> * Uncovered a **2.14x surge in checkout failure rates** during evening peak hours (**4.95% vs. 2.31%** off-peak) and isolated **832 technical declines** (**₹2.08 Cr** leaked GTV) alongside **₹17.67 Cr** in delayed merchant working capital.
> * Built an **Isolation Forest** anomaly detection pipeline in **Python** to flag **45 high-risk merchants** and modeled a dynamic PSP smart-routing rule projected to recover **₹3.45 Cr in annualized GTV** and **₹4.31 Lakh** in net platform MDR revenue.
