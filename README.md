# 🥤 FMCG Commercial, Promotions & Field Force Forensic Audit (2023–2026)

![SQL Server](https://img.shields.io/badge/SQL%20Server-T--SQL-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-.pbip%20%7C%20DirectQuery-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-90%20Measures-0D9488?style=for-the-badge)
![Data Scale](https://img.shields.io/badge/Records-2.42M%2B%20Rows-0B1120?style=for-the-badge)
![Status](https://img.shields.io/badge/Audit%20Status-Completed-16A34A?style=for-the-badge)

> **End-to-End Forensic Data Analytics Project:** Auditing **2.42M+ operational records** across **40 months (Jan 2023 – Apr 2026)** for an Egyptian beverage FMCG operation. On the surface, the business looked remarkably stable (**2.82B EGP** Net Sales, **24.32%** Gross Margin, **0.27%** Return Rate). Digging beneath the surface with **SQL Server** and **Power BI** uncovered **4 hidden operational leaks**—and prevented management from making 3 costly misdiagnoses.

---

## 📌 Executive Snapshot

| Metric | Audited Value | Business Signal |
| :--- | :---: | :--- |
| **Total Net Sales (40 Months)** | **2.82B EGP** | Stable core (`~868–869M/yr` in 2023–2025, `24.32%` Gross Margin, `0.27%` Return Rate) |
| **Target Achievement (39 Complete Months)** | **96.34%** | `-107.26M EGP` shortfall (`32/39` months missed) — caused by **calendar-day bias**, not rep failure |
| **Promo Budget Overrun (`54/54` Promos)** | **+253.82M EGP** | `273.17M` actual spend vs. `19.35M` approved (**14.12x** overall; peak **60.11x**) |
| **Below-Cost Transactions (`>26%` Discount)** | **13,638 Txns** | **-360.71K EGP** direct gross loss driven solely by `Promo #5` (`29%`) & `Promo #21` (`27%`) |
| **High-Risk GPS Check-Ins (`>500m`)** | **199,802 (49.95%)** | **App/Coordinate calibration bug**, not salesman fraud (`64.96%` flat Strike Rate across all tiers) |
| **Market Share Normalization Fix** | **292.5% → 100.0%** | Rescaled raw independent brand shares across 1,400 region-months (`Spiro Spathis` leads at `1.03x`) |

---

## 🧭 End-to-End Pipeline

```text
Raw SQL Tables (2.44M rows)
   └──► 01. SQL Forensic Cleaning (Transactional Deduplication, Style 103 Dates, 100% Share Normalization, 0 Orphan Keys)
           └──► 02. SQL Exploratory Audit (8 Business Questions uncovering 4 Plot Twists)
                   └──► 03. Power BI Star Schema (4 Facts × 6 Dims, Single-Direction 1:*, DirectQuery, 90 DAX Measures)
                           └──► 04. 4-Page Executive Dashboard & Prioritized Action Plan
```

---

## 🛠️ Phase 1: SQL Data Cleaning & Engineering Decisions

A core principle of this audit was **never deleting anomalies before proving whether they are data bugs or real business behavior**. Every destructive or structural update was executed inside `BEGIN TRANSACTION / COMMIT TRANSACTION` blocks and verified with `0` orphan keys across all tables.

### Audit Matrix (What Was Fixed vs. What Was Intentionally Retained)

| Table | Clean Rows | Issue Detected | SQL Engineering Action | Outcome & Why It Mattered |
| :--- | :---: | :--- | :--- | :--- |
| `Fact_Sales` | `2,000,000` | **20,000 Exact Duplicates** (`RepeatCount = 2` across all 14 columns) | Deduplicated via `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY (SELECT NULL))` inside a Transaction | Removed inflated revenue without touching legitimate identical-day orders (`0` duplicates verified) |
| `Fact_Sales` | `2,000,000` | **59,633 Mixed Slash Dates** (`DD/MM/YYYY` stored in `VARCHAR`) | Pre-validated with `TRY_CONVERT(DATE, Date_Key, 103)` (`0` failures), standardized & altered to `DATE NOT NULL` | Fixed doubled distinct days (**2,374 → 1,187**) and broken `MAX(Date_Key)` alphabetical sorting |
| `Fact_Sales` | `2,000,000` | **1,920,088 NULLs** in `Return_Reason` | Confirmed 100% mapped to `Qty_Returned = 0`; imputed `'No Return'` | Eliminated blank slicers and preserved clean return breakdown (`Expired`, `Wrong Order`, `Damaged`) |
| `Fact_Sales` | `2,000,000` | **2,091 rows** with `Qty_Returned > Quantity_Cases` | Audited distribution (`0` `'No Return'`, balanced reasons, 1–8 case delta) — **RETAINED** | Standard FMCG behavior (stores returning prior-invoice stock on a new invoice); return rates computed via `SUM/SUM` |
| `Fact_Sales` | `2,000,000` | **13,638 Below-Cost Sales** (`COGS > Net_Sales`) | Isolated pricing errors (`COGS > Gross_Sales = 0`) vs. heavy discounts (`Avg 28.32%`) — **RETAINED** | Prevented erasing the exact trail that exposed the **-360.7K EGP** promo margin cliff |
| `Fact_Market_Share` | `9,800` | **Brand Share Sums up to 292.50%** (Volume `227.65%`, Value `238.52%`) | Added `Norm_Volume_Share`, `Norm_Value_Share`, `Norm_Shelf_Share` via CTE Transaction (kept raw columns intact) | Closed all 1,400 `(Date × Region)` totals to **99.98%–100.02%**; flagged `1,010` (`10.3%`) `Avail = 'No'` rows with active share as a **DQ Flag** |
| `Fact_Visits` | `400,000` | **111 Same-Day Revisits** + `0/1` text flags | Verified `0` exact copies (different duration/GPS/order status) — **RETAINED**; mapped `Yes/No` & `DATE NOT NULL` | Preserved legitimate follow-up visits and flagged `199,802` visits `>500m` for EDA |
| `Fact_Targets` | `10,000` | Grain & Referential Integrity Check (`250` reps × `40` months) | Validated 1st-of-month grain, `0` nulls, `0` duplicates, and `0` orphan keys across all 4 Facts | Guaranteed zero revenue, visit, or target leakage in SQL joins and Power BI relationships |

### Featured Engineering Snippet: Transactional Market Share Normalization

```sql
-- Rescale independent brand shares to sum to 100% per (Date_Key + Region_Key)
-- Raw columns are preserved for auditability; normalized columns power Power BI.
BEGIN TRANSACTION;

WITH Region_Shares AS (
    SELECT
        Date_Key,
        Region_Key,
        SUM(Volume_Share_Percentage) AS Tot_Vol,
        SUM(Value_Share_Percentage)  AS Tot_Val,
        SUM(Shelf_Space_Share)       AS Tot_Shf
    FROM Fact_Market_Share
    GROUP BY Date_Key, Region_Key
)
UPDATE f
SET
    Norm_Volume_Share = ROUND(f.Volume_Share_Percentage * 100.0 / NULLIF(rs.Tot_Vol, 0), 2),
    Norm_Value_Share  = ROUND(f.Value_Share_Percentage  * 100.0 / NULLIF(rs.Tot_Val, 0), 2),
    Norm_Shelf_Share  = ROUND(f.Shelf_Space_Share       * 100.0 / NULLIF(rs.Tot_Shf, 0), 2)
FROM Fact_Market_Share f
INNER JOIN Region_Shares rs
    ON f.Date_Key = rs.Date_Key
   AND f.Region_Key = rs.Region_Key;

COMMIT TRANSACTION;
```

---

## 🔍 Phase 2: Forensic SQL EDA — The 4 Plot Twists

### 🔴 Plot Twist #1: The Team Missed 32 of 39 Targets — Yet Never Underperformed
* **The Surface Illusion:** Across 39 complete months, Net Sales reached `2.82B EGP` against a `2.93B EGP` target (`96.34%`, `-107.26M EGP` shortfall), with only `7` months hitting `100%+`. Worse, `Apr 2026` appeared at `3.11%` (`-71.5M` variance).
* **The Forensic Proof:**
  1. Adding `COUNT(DISTINCT Date_Key) AS Active_Days` immediately exposed `Apr 2026` as a **1-day partial month (`2026-04-01`)**, which was isolated from KPI scoring.
  2. Comparing `Avg_Daily_Sales` vs. `Avg_Daily_Target` revealed a flat sales run-rate (**`2.38M EGP/day`**) against flat monthly quotas that ignore calendar length.
  3. **100% of winning months (`7 / 7`) had 31 days.** Zero 30-day or February months ever hit `100%`. All 4 Februaries ranked bottom-4 (`86.30%–89.93%`), facing an unfair **`2.69M EGP/day`** requirement (**+13.2% daily burden**), with `2026-02` alone posting a **`-10.50M EGP`** shortfall.

| Month Length Group | Achievement % | Months Hit `100%+` | Business Diagnosis |
| :--- | :---: | :---: | :--- |
| **31-Day Months** | **98.81%** | **7 Wins** | Fair daily quota alignment |
| **30-Day Months** | **94.37%** | **0 Wins** | Structural `-3.3%` calendar penalty |
| **February (28–29 Days)** | **88.22%** | **0 Wins** | **+13.2%** unfair daily target spike (`-10.50M` worst month) |
| **Apr 2026 (1 Active Day)** | **3.11%** | **Isolated** | Partial MTD cutoff noise (`-71.5M` excluded) |

* **Channel Economics Baseline:** `Salesman App` drives **60.1%** (`1.70B EGP`, `16,000` wrong-order txns), `Direct Van` **30.0%** (`846.5M`, `8,011` wrong-order txns), and `Call Center` **10.0%** (`281.2M`, `2,612` wrong-order txns) — with identical margins (`24.31%–24.37%`) and return rates (`0.26%–0.27%`).

---

### 🔴 Plot Twist #2: `+253.82M EGP` ERP Budget Leakage & The `26%` Margin Floor Cliff
* **The Margin Floor Discovery:** Aggregating by discount tier proved that Gross Margin declines linearly from `31.00%` (at `0%` discount) down to `6.72%` at **`26%` discount** with **`0` loss-making transactions**. The instant discounts cross **`26%`**, transactions turn negative:
  * **`Promo #21` (`Mar 2024 Holiday Flash` — 27%):** `4,626` loss txns | `5.50%` margin | `-34,897.90 EGP` direct loss.
  * **`Promo #5` (`Mar 2023 Holiday Flash` — 29%):** `9,012` loss txns | `2.81%` margin | `-325,809.20 EGP` direct loss.
* **The ERP Control Breakdown:** Investigating why a "Mar 2023 Holiday Flash" generated `9.92M EGP` in discounts revealed that **all `54 / 54` active promotions ran continuously for all 40 months (`2023-01-01` to `2026-04-01`)** with no auto-expiry or budget cap:
  * **Approved Budget (`54` Promos):** `19,347,939.00 EGP`
  * **Actual Discount Spend:** `273,166,772.58 EGP`
  * **Total Budget Overrun:** **`+253,818,833.58 EGP` (`14.12x` overall)** — peaking at **`60.11x`** on `Promo #29 (Oct 2024 Mega Sale)`.
* **System-Wide `Min_Qty` Failure:** Across `1,198,843` promo transactions, discount percentage calculation had **`0` errors**, yet **`38,868` transactions violated `Min_Qty_To_Apply`** across all **`250` salesmen** and all **`3` order channels**—confirming an unguarded ERP checkout rule, not rogue behavior.

---

### 🟡 Plot Twist #3: Clearing 250 Salesmen of "Ghost Visit" Fraud (`199.8K` High-Risk GPS)
* **The Surface Trap:** Out of `400,000` field visits, **`199,802` (`49.95%`)** logged GPS distances **`>500m`** from the store, while only `10.08%` (`40,312`) fell within `<=100m`. A naive audit would accuse the field force of widespread ghost visits.
* **The Execution Parity Proof:** Cross-tabulating behavioral KPIs across GPS tiers and Egypt's 4 territories disproved fraud completely:

| GPS Distance Tier | Total Visits | Visit Share % | Strike Rate % | Avg Duration (Min) | Avg OOS Items |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **1. Valid GPS (`<= 100m`)** | `40,312` | `10.08%` | **64.90%** | **31.97** | **0.33** |
| **2. Warning GPS (`101–500m`)** | `159,886` | `39.97%` | **64.94%** | **32.07** | **0.33** |
| **3. High Risk (`> 500m`)** | `199,802` | `49.95%` | **64.99%** | **31.95** | **0.33** |

* **Territory Parity Check:** High-Risk GPS share is virtually identical nationwide — **Coastal `49.99%`**, **Delta `50.04%`**, **Greater Cairo `49.82%`**, **Upper Egypt `50.00%`**. Verdict: **mobile GPS calibration / stale store lat-long master data**, not salesman fraud.

---

### 🟢 Plot Twist #4: Shelf Space Efficiency & The `10.31%` Availability Opportunity
After normalizing all 7 beverage brands to `100%`, pricing proved tightly clustered (**`19.59–20.17 EGP`**; avg `19.90 EGP`), shifting competitive advantage from price wars to **shelf efficiency and in-stock execution** (`89.69%` avg availability → **`10.31%` OOS opportunity**):

| Brand | Avg Price (EGP) | Availability % | Norm Value Share % | Norm Shelf Share % | Value vs. Shelf Gap | Shelf Efficiency Index |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Spiro Spathis** | `19.97` | `89.14%` | **14.63%** | `14.23%` | **+0.40 pp** | **1.03x** 🟢 |
| **Sina Cola** | `19.72` | `88.93%` | `14.23%` | `13.96%` | **+0.27 pp** | **1.02x** 🟢 |
| **Coca-Cola** | `20.17` | `90.50%` | `14.43%` | `14.25%` | **+0.18 pp** | **1.01x** 🟢 |
| **V7** | `19.67` | `90.71%` | `14.46%` | `14.57%` | `-0.11 pp` | `0.99x` 🟡 |
| **Pepsi** | `20.12` | `90.64%` | `14.32%` | `14.48%` | `-0.15 pp` | `0.99x` 🟡 |
| **Shams-Cola** | `19.59` | `88.57%` | `14.12%` | `14.40%` | **-0.28 pp** | **0.98x** 🔴 |
| **Big Cola** | `20.06` | `89.36%` | `13.87%` | `14.18%` | **-0.31 pp** | **0.98x** 🔴 |

---

## 🏗️ Phase 3: Power BI Star Schema & DAX Architecture (`.pbip`)

* **Connection Mode:** Live **DirectQuery** to SQL Server (`Cola_FMCG`).
* **Semantic Model:** Clean **Star Schema** (`4` Fact tables × `6` Dimension tables: `Dim_Calendar`, `Dim_Stores`, `Dim_Products`, `Dim_Salesmen`, `Dim_Geography`, `Dim_Promotions`) with **single-direction `1:*` relationships** (`0` bi-directional filters, `0` ambiguous paths).
* **DAX Library (`_Measures`):** **90 DAX measures** organized across **6 Display Folders** (`43` Core Analytical KPIs + `47` Dynamic Conditional Formatting & SVG visual measures) built with **100% native Power BI visuals**.
* **DirectQuery Engineering Fix:** Replaced unsupported `FORMAT()` in calculated columns with native string expressions:
  ```dax
  Year_Month = YEAR( Dim_Calendar[Date_Key] ) & "-" & RIGHT( "0" & MONTH( Dim_Calendar[Date_Key] ), 2 )
  ```

### Star Schema Model View
![Power BI Star Schema](assets/star_schema.png)

---

## 📊 Phase 4: 4-Page Executive Power BI Dashboard

| Page 1: Executive Sales & Target Bias | Page 2: Promo Governance & ERP Audit |
| :---: | :---: |
| ![Sales Dashboard](assets/dashboard_p1_sales.png) | ![Promos Dashboard](assets/dashboard_p2_promos.png) |
| **Page 3: Field Force & GPS Calibration** | **Page 4: Market Share & Shelf Efficiency** |
| ![GPS Dashboard](assets/dashboard_p3_gps.png) | ![Market Share Dashboard](assets/dashboard_p4_market.png) |

---

## 🎯 Prioritized Executive Action Plan

| Priority | Owner | Actionable Recommendation | Quantified Business Impact |
| :---: | :--- | :--- | :--- |
| **P0** | IT / Finance | Enforce **auto-expiry dates**, **hard budget ceilings**, **`Min_Qty` checkout locks**, and a **26% max discount cap** in ERP | Stops **+253.82M EGP** promo leakage, `38.9K` quantity violations, and **-360.7K EGP** below-cost losses |
| **P1** | Commercial / HR | Transition monthly quotas to **`Active_Days × Daily_Quota`** and auto-exclude partial MTD months in BI | Eliminates the **+13.2% Feb penalty** and restores commission fairness across all 250 reps |
| **P2** | IT / Field Ops | Re-geocode the `2,500` store master coordinates and recalibrate mobile GPS geofencing before any HR penalties | Resolves `199.8K` false-positive High-Risk alerts and protects field morale |
| **P3** | Trade Marketing / UX | Reallocate shelf facings toward **`Spiro Spathis` (`1.03x`)** & **`Sina Cola` (`1.02x`)**, close the `10.31%` OOS gap, and add a pre-submit SKU check on `Salesman App` | Captures high-velocity shelf revenue and reduces the `16,000` app wrong-order returns |

---

## ⚠️ Data Limitations & Audit Notes

* **`Fact_Market_Share` Availability Contradiction:** `1,010` rows (`10.3%`) labeled `Availability_Status = 'No'` still carried active volume, value, and shelf share ranges matching `'Yes'` rows. Rather than dropping them and breaking the `35-region × 7-brand` matrix, they were retained in normalization and escalated as a **Data Engineering DQ Flag**.
* **Prior-Invoice Returns:** `2,091` transactions in `Fact_Sales` had `Qty_Returned > Quantity_Cases`. Verified as legitimate FMCG returns of prior-invoice cases; all return rates are aggregated at the `SUM(Qty_Returned) / SUM(Quantity_Cases)` level.
* **Partial Cutoff Month:** `Apr 2026` contains only 1 active day (`2026-04-01`) and is isolated from complete-month target achievement KPIs (`39` complete months).

---

## 📂 Repository Structure

```text
├── sql/
│   ├── 01_Data_Cleaning_Audit.sql     # Deduplication, Style 103 dates, Market Share normalization, RI checks
│   └── 02_Forensic_EDA.sql            # 8 core business questions powering the 4 Plot Twists
├── powerbi/
│   └── Cola_FMCG.pbip                 # Power BI Project (Star Schema, DirectQuery, 90 DAX Measures)
├── assets/
│   ├── star_schema.png
│   ├── dashboard_p1_sales.png
│   ├── dashboard_p2_promos.png
│   ├── dashboard_p3_gps.png
│   └── dashboard_p4_market.png
├── reports/
│   └── fmcg_executive_audit_report.pdf
└── README.md
```

---

## 👤 Author

**Mohamed Eltmsah** — Data Analyst & BI Developer (`SQL Server` • `Power BI` • `DAX` • `Python` • `Excel`)  
🔗 GitHub: [github.com/Eltmsah7](https://github.com/Eltmsah7)
