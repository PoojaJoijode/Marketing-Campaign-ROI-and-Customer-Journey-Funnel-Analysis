# Marketing Campaign ROI and Customer Journey Funnel Analysis

## Project Overview

This project analyzes marketing campaign performance and customer journey conversion for a simulated e-commerce/SaaS business. The business is spending across paid search, paid social, email, referral, organic, and direct channels, but leadership needs a clear view of which campaigns are profitable, where users are dropping off, and how marketing budget should be optimized.

The project answers three main business questions:

1. Which marketing campaigns generate the best ROI and ROAS?
2. Where is the largest customer journey drop-off?
3. How should the company reallocate budget and improve conversion?

---

## Business Problem

Marketing spend is increasing, but purchases are not growing at the same rate. The company needs to identify underperforming campaigns, high-value channels, and funnel leakage points across campaigns, channels, and customer segments.

This project solves that problem by building an end-to-end analytics solution using SQL, Python, and Power BI to analyze campaign ROI, customer journey funnel performance, daily performance trends, and campaign-level budget recommendations.

---

## Dataset

The dataset is synthetic but designed to reflect a realistic digital marketing environment.

### Source Tables

- `campaigns.csv`: Campaign details such as campaign name, channel, objective, and campaign dates.
- `daily_campaign_spend.csv`: Daily impressions, clicks, and spend by campaign.
- `events.csv`: User journey events such as visits, cart activity, and purchases.
- `orders.csv`: Purchase transactions with revenue and discount information.

---

## Tools Used

- SQL for funnel, ROI, and campaign performance analysis
- Python for exploratory analysis and data preparation
- Power BI for dashboard development
- DAX for KPI calculations and dashboard measures
- Excel optional for budget scenario planning

---

## Key KPIs

- Total Marketing Spend
- Total Revenue
- Total Orders
- ROAS
- CAC
- ROI %
- Total Visitors
- Cart Users
- Purchaser Users
- Visitor to Purchase Rate
- Cart to Purchase Rate
- Daily Revenue
- Daily Orders
- Daily Visitors
- Daily Conversion Rate
- Campaign Priority Rank
- Budget Recommendation

---

## Analysis Steps

1. Cleaned and modeled campaign, event, spend, and order data.
2. Built customer journey funnel logic from visitor activity to purchase.
3. Calculated campaign-level and channel-level marketing KPIs.
4. Created SQL output tables for Power BI dashboard development.
5. Analyzed daily revenue, orders, visitors, and conversion trends.
6. Identified high-performing and low-performing campaigns.
7. Created budget recommendation logic based on ROAS, ROI %, CAC, conversion rate, and campaign priority.
8. Designed a four-page Power BI dashboard for executive decision-making.

---

## Power BI Dashboard

The final Power BI dashboard contains four pages:

1. Executive ROI Overview
2. Customer Journey Funnel
3. Daily Campaign Performance
4. Budget Recommendation

---

## Page 1: Executive ROI Overview

This page gives leadership a high-level view of marketing performance.

### KPIs

- Total Marketing Spend
- Total Revenue
- Total Orders
- Overall ROAS
- Overall CAC
- Overall ROI %

### Visuals

- Revenue by Channel
- Spend by Channel
- Spend vs Revenue by Campaign
- Top Campaigns by Revenue and ROAS

### Slicers

- Channel
- Campaign Name

### Purpose

This page helps users quickly understand total campaign profitability, top-performing channels, and the relationship between spend and revenue.

### Screenshot

![Executive ROI Overview](screenshots/page_1_executive_roi_overview.png)

---

## Page 2: Customer Journey Funnel

This page analyzes how users move through the customer journey funnel.

### Valid Funnel Stages Used

The original SQL output showed zero values for some intermediate funnel stages, so the final Power BI funnel uses only the valid available stages:

- Visitors
- Cart Users
- Purchaser Users

### KPIs

- Total Visitors
- Total Purchasers
- Visitor to Purchase Rate
- Cart to Purchase Rate

### Visuals

- Customer Journey Funnel
- Campaign Funnel Conversion Rate
- Cart Users vs Purchasers by Campaign

### Slicers

- Channel
- Campaign Name

### Purpose

This page helps identify drop-off points in the customer journey and compare campaign-level conversion performance.

### Screenshot

![Customer Journey Funnel](screenshots/page_2_customer_journey_funnel.png)

---

## Page 3: Daily Campaign Performance

This page tracks campaign performance over time.

### KPIs

- Daily Total Revenue
- Daily Total Orders
- Daily Total Visitors
- Daily Conversion Rate

### Visuals

- Daily Revenue Trend by Channel
- Daily Orders Trend by Channel

### Slicers

- Channel
- Campaign Name
- Activity Date

### Purpose

This page helps users monitor daily performance trends and identify changes in revenue, orders, visitors, and conversion rate across channels.

### Screenshot

![Daily Campaign Performance](screenshots/page_3_daily_campaign_performance.png)

---

## Page 4: Budget Recommendation

This page provides campaign-level budget optimization insights.

### KPIs

- Total Spend
- Total Revenue
- Total Orders
- Average ROAS
- Average ROI %
- Average CAC

### Visuals

- ROAS by Campaign and Budget Recommendation
- Revenue vs Spend by Campaign
- Budget Recommendation Details
- Campaign Count by Recommendation

### Slicers

- Channel
- Budget Recommendation
- Target Segment

### Budget Recommendation Groups

Campaigns are grouped into recommendation categories such as:

- Increase budget
- Optimize before scaling
- Reduce budget and review targeting
- Investigate missing spend data

### Purpose

This page helps marketing teams decide which campaigns deserve more investment, which campaigns need optimization, and which campaigns require closer review before additional budget is allocated.

### Screenshot

![Budget Recommendation](screenshots/page_4_budget_recommendation.png)

---

## Final Power BI Tables

The final dashboard uses the following Power BI tables:

- `Campaign ROI Summary`
- `Channel ROI Summary`
- `Funnel by Campaign`
- `Daily Campaign Performance`
- `Budget Recommendation`
- `Segment Performance`

---

## Important DAX Measures

### Budget Recommendation Measures

```DAX
BR Total Spend = 
SUM('Budget Recommendation'[spend])
```

```DAX
BR Total Revenue = 
SUM('Budget Recommendation'[revenue])
```

```DAX
BR Total Orders = 
SUM('Budget Recommendation'[orders])
```

```DAX
BR Average ROAS = 
AVERAGE('Budget Recommendation'[roas])
```

```DAX
BR Average ROI % Display = 
DIVIDE(AVERAGE('Budget Recommendation'[roi_pct]), 100)
```

```DAX
BR Average CAC = 
AVERAGE('Budget Recommendation'[cac])
```

```DAX
BR Total Campaigns = 
DISTINCTCOUNT('Budget Recommendation'[campaign_id])
```

---

## Main Findings

- Referral and Email campaigns produced stronger ROI because of lower acquisition cost and stronger purchase intent.
- Campaigns such as Email Winback and Referral Rewards showed strong ROAS and are good candidates for increased budget.
- Some paid campaigns generated spend but weaker conversion performance, making them better candidates for optimization before scaling.
- Campaigns with missing or unusually low spend data need further review before budget decisions are made.
- Daily performance trends help identify fluctuations in revenue and orders across marketing channels.
- Funnel analysis showed that conversion performance varies significantly by campaign, making campaign-level funnel tracking important for budget planning.

---

## Business Recommendations

1. Increase investment in high-ROAS campaigns such as Email Winback and Referral Rewards.
2. Optimize campaigns with moderate performance before scaling budget further.
3. Reduce or review spend on campaigns with poor ROAS, weak ROI %, or high CAC.
4. Investigate campaigns with missing spend data before making budget decisions.
5. Monitor daily revenue and order trends to detect performance changes early.
6. Use funnel insights to improve cart-to-purchase conversion.
7. Compare revenue and spend together before reallocating budget across channels.

---

## How to Run

### Python

Install dependencies:

```bash
pip install pandas numpy matplotlib
```

Run the analysis:

```bash
python python/analysis.py
```

Outputs will be saved in the `outputs` folder.

---

### SQL

Load the CSV files into PostgreSQL or another SQL database and run the SQL scripts from the `sql/` folder.

Example:

```sql
sql/marketing_funnel_roi_analysis.sql
```

---

### Power BI

Import the final SQL output tables into Power BI:

- Campaign ROI Summary
- Channel ROI Summary
- Funnel by Campaign
- Daily Campaign Performance
- Budget Recommendation
- Segment Performance

Use the Power BI file:

```text
powerbi/marketing_campaign_roi_funnel_dashboard.pbix
```

---

## Project Structure

```text
Marketing-Campaign-ROI-Funnel-Analysis/
│
├── data/
│   ├── campaigns.csv
│   ├── daily_campaign_spend.csv
│   ├── events.csv
│   └── orders.csv
│
├── notebooks/
│   ├── 01_data_quality_check.ipynb
│   ├── 02_funnel_analysis.ipynb
│   ├── 03_campaign_roi_analysis.ipynb
│   ├── 04_segmentation_analysis.ipynb
│   └── 05_powerbi_dashboard_prep.ipynb
│
├── sql/
│   ├── campaign_roi_summary.sql
│   ├── channel_roi_summary.sql
│   ├── funnel_by_campaign.sql
│   ├── daily_campaign_performance.sql
│   ├── budget_recommendation.sql
│   └── segment_performance.sql
│
├── powerbi/
│   └── marketing_campaign_roi_funnel_dashboard.pbix
│
├── screenshots/
│   ├── page_1_executive_roi_overview.png
│   ├── page_2_customer_journey_funnel.png
│   ├── page_3_daily_campaign_performance.png
│   └── page_4_budget_recommendation.png
│
├── outputs/
│
└── README.md
```

---

## Portfolio Value

This project demonstrates end-to-end business analytics skills, including SQL querying, Python analysis, funnel analytics, marketing KPI measurement, DAX measure creation, Power BI dashboarding, and executive recommendation development.

The final dashboard helps business stakeholders understand campaign profitability, customer journey performance, daily trends, and marketing budget optimization opportunities.

---

## Skills Demonstrated

- Marketing campaign performance analysis
- SQL-based data preparation
- Python exploratory analysis
- Power BI dashboard design
- DAX measure creation
- Funnel analysis
- ROI and ROAS analysis
- CAC analysis
- Campaign budget optimization
- Business intelligence reporting
- Data storytelling

---

## Conclusion

The Marketing Campaign ROI and Customer Journey Funnel Analysis project provides a complete analytical view of campaign performance from executive ROI tracking to detailed budget recommendation insights.

By combining SQL, Python, Power BI, and DAX, this project turns campaign, spend, event, and order data into actionable insights that can support smarter marketing decisions, better conversion tracking, and more efficient budget allocation.