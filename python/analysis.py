
"""
Marketing Campaign ROI and Funnel Analysis
Run from the project root:
    python python/analysis.py
"""

import pandas as pd
import numpy as np
from pathlib import Path
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
OUTPUT = ROOT / "outputs"
OUTPUT.mkdir(exist_ok=True)

campaigns = pd.read_csv(DATA / "campaigns.csv")
daily_spend = pd.read_csv(DATA / "daily_campaign_spend.csv", parse_dates=["date"])
events = pd.read_csv(DATA / "events.csv", parse_dates=["event_time"])
orders = pd.read_csv(DATA / "orders.csv", parse_dates=["order_time"])

# -----------------------------
# 1. Funnel analysis
# -----------------------------
funnel = (
    events.assign(value=1)
    .pivot_table(
        index="channel",
        columns="event_type",
        values="user_id",
        aggfunc=pd.Series.nunique,
        fill_value=0
    )
    .reset_index()
)

for col in ["Visit", "Signup", "Add_to_Cart", "Purchase"]:
    if col not in funnel.columns:
        funnel[col] = 0

funnel["visit_to_signup_rate"] = funnel["Signup"] / funnel["Visit"]
funnel["signup_to_cart_rate"] = funnel["Add_to_Cart"] / funnel["Signup"].replace(0, np.nan)
funnel["cart_to_purchase_rate"] = funnel["Purchase"] / funnel["Add_to_Cart"].replace(0, np.nan)
funnel["overall_conversion_rate"] = funnel["Purchase"] / funnel["Visit"]

funnel["visit_to_signup_dropoff"] = 1 - funnel["visit_to_signup_rate"]
funnel["signup_to_cart_dropoff"] = 1 - funnel["signup_to_cart_rate"]
funnel["cart_to_purchase_dropoff"] = 1 - funnel["cart_to_purchase_rate"]

funnel = funnel.sort_values("overall_conversion_rate", ascending=False)
funnel.to_csv(OUTPUT / "funnel_by_channel.csv", index=False)

print("\nFunnel by Channel")
print(funnel.round(4))

# -----------------------------
# 2. ROI analysis
# -----------------------------
spend = (
    daily_spend.groupby("campaign_id", as_index=False)
    .agg(impressions=("impressions", "sum"),
         clicks=("clicks", "sum"),
         total_spend=("spend", "sum"))
)

revenue = (
    orders.groupby("campaign_id", as_index=False)
    .agg(orders=("order_id", "nunique"),
         purchasing_customers=("user_id", "nunique"),
         total_revenue=("revenue", "sum"))
)

roi = (
    campaigns.merge(spend, on="campaign_id", how="left")
    .merge(revenue, on="campaign_id", how="left")
)

roi[["orders", "purchasing_customers", "total_revenue"]] = roi[["orders", "purchasing_customers", "total_revenue"]].fillna(0)

roi["cost_per_purchase"] = roi["total_spend"] / roi["orders"].replace(0, np.nan)
roi["cac"] = roi["total_spend"] / roi["purchasing_customers"].replace(0, np.nan)
roi["roas"] = roi["total_revenue"] / roi["total_spend"].replace(0, np.nan)
roi["roi_pct"] = ((roi["total_revenue"] - roi["total_spend"]) / roi["total_spend"].replace(0, np.nan)) * 100

roi = roi.sort_values("roi_pct", ascending=False)
roi.to_csv(OUTPUT / "campaign_roi_summary.csv", index=False)

print("\nCampaign ROI Summary")
print(roi[["campaign_name", "channel", "total_spend", "orders", "total_revenue", "cac", "roas", "roi_pct"]].round(2))

# -----------------------------
# 3. Segment analysis by device
# -----------------------------
device_funnel = (
    events.pivot_table(
        index=["channel", "device"],
        columns="event_type",
        values="user_id",
        aggfunc=pd.Series.nunique,
        fill_value=0
    )
    .reset_index()
)

for col in ["Visit", "Signup", "Add_to_Cart", "Purchase"]:
    if col not in device_funnel.columns:
        device_funnel[col] = 0

device_funnel["conversion_rate"] = device_funnel["Purchase"] / device_funnel["Visit"]
device_funnel["checkout_dropoff"] = 1 - (device_funnel["Purchase"] / device_funnel["Add_to_Cart"].replace(0, np.nan))
device_funnel = device_funnel.sort_values("checkout_dropoff", ascending=False)
device_funnel.to_csv(OUTPUT / "funnel_by_device.csv", index=False)

print("\nWorst Checkout Drop-off Segments")
print(device_funnel.head(10).round(4))

# -----------------------------
# 4. Budget reallocation scenario
# -----------------------------
# Simple rule:
# - Increase spend 15% for campaigns with ROAS > 3
# - Decrease spend 20% for campaigns with ROAS < 1
# - Keep the rest unchanged
scenario = roi.copy()
scenario["recommended_budget_change_pct"] = np.select(
    [
        scenario["roas"] > 3,
        scenario["roas"] < 1
    ],
    [
        0.15,
        -0.20
    ],
    default=0.00
)

scenario["recommended_spend"] = scenario["total_spend"] * (1 + scenario["recommended_budget_change_pct"])

# Assume revenue changes proportionally with spend for high and mid performers, but weak campaigns only recover 50% of cut impact.
scenario["expected_revenue_after_change"] = np.where(
    scenario["recommended_budget_change_pct"] >= 0,
    scenario["total_revenue"] * (1 + scenario["recommended_budget_change_pct"]),
    scenario["total_revenue"] * (1 + scenario["recommended_budget_change_pct"] * 0.50)
)

scenario["expected_profit_before"] = scenario["total_revenue"] - scenario["total_spend"]
scenario["expected_profit_after"] = scenario["expected_revenue_after_change"] - scenario["recommended_spend"]
scenario["profit_lift"] = scenario["expected_profit_after"] - scenario["expected_profit_before"]

scenario.to_csv(OUTPUT / "budget_reallocation_scenario.csv", index=False)

print("\nBudget Reallocation Scenario")
print(scenario[[
    "campaign_name", "roas", "total_spend", "recommended_budget_change_pct",
    "recommended_spend", "expected_profit_before", "expected_profit_after", "profit_lift"
]].round(2))

# -----------------------------
# 5. Charts for portfolio/README
# -----------------------------
plt.figure(figsize=(10, 6))
plt.bar(funnel["channel"], funnel["overall_conversion_rate"] * 100)
plt.xticks(rotation=45, ha="right")
plt.ylabel("Overall Conversion Rate (%)")
plt.title("Overall Funnel Conversion Rate by Channel")
plt.tight_layout()
plt.savefig(OUTPUT / "conversion_rate_by_channel.png", dpi=200)
plt.close()

plt.figure(figsize=(10, 6))
roi_for_chart = roi.sort_values("roas", ascending=False)
plt.bar(roi_for_chart["campaign_name"], roi_for_chart["roas"])
plt.xticks(rotation=60, ha="right")
plt.ylabel("ROAS")
plt.title("Return on Ad Spend by Campaign")
plt.tight_layout()
plt.savefig(OUTPUT / "roas_by_campaign.png", dpi=200)
plt.close()

plt.figure(figsize=(10, 6))
worst_checkout = device_funnel.head(10).copy()
worst_checkout["segment"] = worst_checkout["channel"] + " - " + worst_checkout["device"]
plt.bar(worst_checkout["segment"], worst_checkout["checkout_dropoff"] * 100)
plt.xticks(rotation=60, ha="right")
plt.ylabel("Checkout Drop-off (%)")
plt.title("Worst Checkout Drop-off Segments")
plt.tight_layout()
plt.savefig(OUTPUT / "worst_checkout_dropoff_segments.png", dpi=200)
plt.close()

print(f"\nOutput files saved to: {OUTPUT}")
