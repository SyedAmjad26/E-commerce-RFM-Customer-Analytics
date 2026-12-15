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

## How to View
1. Review the PostgreSQL cleaning, RFM scoring, and QA scripts in the `sql_scripts/` directory.
2. Download `ecommerce_rfm_dashboard.pbix` from the `dashboard/` directory.
3. Open the file in **Power BI Desktop** (all data is imported into the model, so no live PostgreSQL connection is required to interact with the report).
