# E-Commerce RFM Customer Segmentation & Churn Analysis

## Project Overview
An end-to-end analytics pipeline analyzing **1M+ e-commerce transactions (2010–2011)** across **5,881 unique customers (£17.74M total revenue)** to segment customer value, quantify 90-day churn, and prioritize retention marketing spend. All data cleaning, RFM scoring, and business segmentation logic is engineered upstream in PostgreSQL and modeled into a Star Schema in Power BI.

## Tech Stack
- **Database & ELT:** PostgreSQL (pgAdmin), SQL Views, CTEs, Window Functions (`NTILE`)
- **BI & Data Modeling:** Power BI Desktop, DAX, Star Schema Modeling, Drill-Down Hierarchies, Bookmarks

## Data Architecture & Workflow

### 1. Data Cleaning & ELT (PostgreSQL)
- Consolidated 2010–2011 raw transactional tables (~1M+ rows) in PostgreSQL and removed exact duplicates using `UNION ALL`.
- Standardized data types and filtered out invalid records (null customer IDs, cancelled orders, and non-positive quantities/prices).
- Built `cleaned_transactions_view` to serve as the analysis-ready Fact table.

### 2. RFM Modeling & Churn Logic (PostgreSQL)
- Computed customer-level **Recency** (days since last purchase relative to the dataset cutoff + 1-day offset), **Frequency** (distinct invoice count), and **Monetary** (`Quantity * Price`) values directly in SQL.
- Applied `NTILE(4)` quartile scoring to assign 1–4 R, F, and M scores.
- Engineered mutually exclusive `CASE WHEN` rules to map customers into six business segments (`Champions`, `Loyal`, `At Risk`, `Needs Attention`, `New`, `Lost`), aligned with a strict **90-day inactivity churn flag (`isChurned = TRUE`)** so churned accounts cannot leak into active tiers (`Champions`, `Loyal`, `New` = 0% churn).
- Exposed the customer-level output via `rfm_customer_segments_view`.

### 3. Star Schema Data Modeling (Power BI)
- Loaded `cleaned_transactions_view` as `fact_transactions` and Modeled `fact_transactions` (Fact) connected to `dim_customers` and a dedicated Calendar dimension table (`dim_calender`) via single-direction, one-to-many (`1:*`) relationships.
- Disabled Power BI's Auto Date/Time feature and added numeric sort columns to guarantee chronological month/quarter ordering while minimizing VertiPaq memory footprint.

## Key DAX Measures

Measures are evaluated dynamically against the fact table (`fact_transactions`) rather than the customer dimension table, allowing Date, Country, and Segment slicers to cross-filter cleanly across a strict one-to-many Star Schema without bidirectional relationships. Reusable base measures (measure branching) keep filter logic centralized across visuals.

### 1. Dynamic Churn Percentage
Calculates the share of customers within any filtered slice (Country, Segment, or historical purchase period) who are flagged as churned (>90 days inactive as of the dataset cutoff).

```dax
// Reusable base measure
Total Churned Customers =
CALCULATE(
    DISTINCTCOUNT('fact_transactions'[customerId]),
    'rfm_customer_segments_view'[is_churned] = TRUE()
)

// Final KPI
Churn Percentage =
DIVIDE(
    [Total Churned Customers],
    [Total Customers]),
    0
)
```

### 2. Active Revenue Share (%)
Measures the percentage of total historical revenue held by currently active (non-churned) customers, contrasting revenue stability against customer headcount churn.

```dax
// Reusable base measure
Total Not Churned Value =
CALCULATE(
    [Total Revenue],
    'rfm_customer_segments_view'[is_churned] = FALSE()
)

// Final KPI
Active Revenue % =
DIVIDE(
    [Total Not Churned Value],
    [Total Revenue],
    0
)
```

### 3. Average Customer Value (Historical LTV)
Computes realized revenue per unique customer dynamically across any selected segment or geography.

```dax
Avg Customer Value =
DIVIDE(
    [Total Revenue],
    [Total Customers]),
    0
)
```
## Dashboard Features
<!-- <img width="1165" height="728" alt="Screenshot 2026-11-09 233608" src="https://github.com/user-attachments/assets/6ce01def-6eb9-46a1-84a5-8e9bc415e7fb" /> -->
<img width="1167" height="726" alt="Screenshot 2026-12-15 002438" src="https://github.com/user-attachments/assets/447ad405-b753-4fdb-8ab7-3456f36db726" />
<img width="1168" height="727" alt="Screenshot 2026-12-15 002547" src="https://github.com/user-attachments/assets/e7deb78c-961f-46f6-93e9-ead907ba6fb1" />
<img width="1170" height="728" alt="Screenshot 2026-12-15 002619" src="https://github.com/user-attachments/assets/0d417724-80c1-45ba-8073-3367207b3491" />
<img width="1172" height="727" alt="Screenshot 2026-12-15 002604" src="https://github.com/user-attachments/assets/14e963e3-6d1e-4344-9f14-0d6dde26f208" />



## Dashboard Features
- **Multi-Page Executive Navigation:** Structured into a 2-page workflow (Business Overview and RFM Analysis) aligned with stakeholder reporting requirements.
- **Bookmark View Toggles:** Interactive bookmarks switch cleanly between **Revenue vs. Customer** views (Overview page) and **Segment vs. Country** views (RFM page) without cluttering the canvas.
- **Consolidated Drill-Down Time Series:** Replaced separate Year/Quarter/Month visuals with unified Date Hierarchy charts, allowing stakeholders to drill dynamically across time granularities.
- **Actionable KPI & Matrix Design:** Replaced raw 1–4 backend RFM scores in summary tables with business metrics (Total Revenue, Total Customers, Churn %, and Average Customer Value) and Top-N geographic retention views.

- ## Key Findings & Recommended Actions

### Key Findings
- **Extreme Revenue Concentration:** Just **19.8% of customers (`Champions`) generate 69.0% of total revenue (£12.25M)** with an average spend of **£10,505** (`3.48x` the £3,017 company baseline). Losing even 5% of Champions costs more than losing the entire `Lost` segment.
- **High-Value vs. Low-Value Churn:** Overall 90-day churn sits at **50.86%** (`2,991` customers), but churn is not equally expensive. **`At Risk` accounts represent only 11.6% of the base (`684` customers) yet account for £2.23M (12.6% of revenue)**—carrying **6.7x the average spend** of `Lost` accounts (£3,256 vs. £482).
- **The Efficiency Gap (`Loyal` vs. `Needs Attention`):** Both segments generate roughly **7.0% of total revenue (£1.25M vs. £1.24M)**, yet `Needs Attention` requires **nearly twice as many customers** (`1,536` vs. `809`) and already suffers **64.3% churn** (`987` churned vs. `549` active).
- **Early Acquisition Pipeline (`New`):** Recent first-time buyers make up **6.2% of customers (`366`)** and **0.78% of revenue (£139k)**—a small share today, but critical to convert into repeat buyers before they hit the 90-day churn cutoff.

### Recommended Actions by Segment

| Segment | Customers (% Base) | Revenue (% Total) | Avg Spend (vs. Baseline) | 90-Day Churn | Recommended Business Action |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Champions** | 1,166 (19.83%) | £12.25M (69.03%) | £10,505 (3.48x) | 0.00% | **Protect without discounting.** Offer VIP perks (early access, priority fulfillment, dedicated account support for bulk buyers) to preserve margins. |
| **At Risk** | 684 (11.63%) | £2.23M (12.55%) | £3,256 (1.08x) | 100.00% | **Highest-priority win-back budget.** Deploy personalized outreach, time-bound comeback offers, and churn surveys immediately to recover high-value accounts. |
| **Loyal** | 809 (13.76%) | £1.25M (7.03%) | £1,543 (0.51x) | 0.00% | **Grow basket size (upsell/cross-sell).** Use tiered free-shipping thresholds, product bundles, and loyalty rewards to move consistent buyers into `Champions`. |
| **Needs Attention** | 1,536 (26.12%) | £1.24M (7.01%) | £810 (0.27x) | 64.26% | **Split by churn status.** Send low-cost automated restock nudges to the **549 active** buyers before Day 90; cap paid ads on the **987 churned** accounts. |
| **Lost** | 1,320 (22.45%) | £637k (3.59%) | £482 (0.16x) | 100.00% | **Cut paid ad spend.** Suppress from paid retargeting channels; restrict strictly to near-zero-cost seasonal email blasts and shift saved budget to `At Risk`. |
| **New** | 366 (6.22%) | £139k (0.78%) | £380 (0.13x) | 0.00% | **Drive the 2nd purchase before Day 90.** Trigger automated onboarding emails and a second-order incentive at Days 14, 30, and 60. |

## How to View
1. Review the PostgreSQL cleaning, RFM scoring, and QA scripts in the `sql_scripts/` directory.
2. Download `ecommerce_rfm_dashboard.pbix` from the `dashboard/` directory.
3. Open the file in **Power BI Desktop** (all data is imported into the model, so no live PostgreSQL connection is required to interact with the report).
