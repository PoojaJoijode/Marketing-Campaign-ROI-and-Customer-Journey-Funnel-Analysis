
-- Marketing Campaign ROI and Funnel Analysis
-- Works in PostgreSQL with minor syntax adjustments for other SQL systems.

-- 1. Create tables
DROP TABLE IF EXISTS campaigns;
DROP TABLE IF EXISTS daily_campaign_spend;
DROP TABLE IF EXISTS events;
DROP TABLE IF EXISTS orders;

CREATE TABLE campaigns (
    campaign_id INT PRIMARY KEY,
    campaign_name VARCHAR(100),
    channel VARCHAR(50),
    channel_group VARCHAR(50),
    objective VARCHAR(50),
    start_date DATE,
    end_date DATE
);

CREATE TABLE daily_campaign_spend (
    date DATE,
    campaign_id INT,
    impressions INT,
    clicks INT,
    spend NUMERIC(12,2)
);

CREATE TABLE events (
    event_id INT PRIMARY KEY,
    user_id VARCHAR(20),
    session_id VARCHAR(20),
    event_time TIMESTAMP,
    event_type VARCHAR(30),
    campaign_id INT,
    channel VARCHAR(50),
    device VARCHAR(30),
    location VARCHAR(50),
    product_category VARCHAR(50)
);

CREATE TABLE orders (
    order_id VARCHAR(20) PRIMARY KEY,
    user_id VARCHAR(20),
    session_id VARCHAR(20),
    order_time TIMESTAMP,
    campaign_id INT,
    product_category VARCHAR(50),
    revenue NUMERIC(12,2),
    discount_pct NUMERIC(5,2)
);

-- 2. Funnel summary by channel
WITH funnel AS (
    SELECT
        channel,
        COUNT(DISTINCT CASE WHEN event_type = 'Visit' THEN user_id END) AS visits,
        COUNT(DISTINCT CASE WHEN event_type = 'Signup' THEN user_id END) AS signups,
        COUNT(DISTINCT CASE WHEN event_type = 'Add_to_Cart' THEN user_id END) AS add_to_carts,
        COUNT(DISTINCT CASE WHEN event_type = 'Purchase' THEN user_id END) AS purchases
    FROM events
    GROUP BY channel
)
SELECT
    channel,
    visits,
    signups,
    add_to_carts,
    purchases,
    ROUND(100.0 * signups / NULLIF(visits, 0), 2) AS visit_to_signup_rate,
    ROUND(100.0 * add_to_carts / NULLIF(signups, 0), 2) AS signup_to_cart_rate,
    ROUND(100.0 * purchases / NULLIF(add_to_carts, 0), 2) AS cart_to_purchase_rate,
    ROUND(100.0 * purchases / NULLIF(visits, 0), 2) AS overall_conversion_rate,
    ROUND(100.0 * (visits - signups) / NULLIF(visits, 0), 2) AS visit_to_signup_dropoff_pct,
    ROUND(100.0 * (signups - add_to_carts) / NULLIF(signups, 0), 2) AS signup_to_cart_dropoff_pct,
    ROUND(100.0 * (add_to_carts - purchases) / NULLIF(add_to_carts, 0), 2) AS cart_to_purchase_dropoff_pct
FROM funnel
ORDER BY overall_conversion_rate DESC;

-- 3. Funnel by device and channel
WITH funnel AS (
    SELECT
        channel,
        device,
        COUNT(DISTINCT CASE WHEN event_type = 'Visit' THEN user_id END) AS visits,
        COUNT(DISTINCT CASE WHEN event_type = 'Signup' THEN user_id END) AS signups,
        COUNT(DISTINCT CASE WHEN event_type = 'Add_to_Cart' THEN user_id END) AS add_to_carts,
        COUNT(DISTINCT CASE WHEN event_type = 'Purchase' THEN user_id END) AS purchases
    FROM events
    GROUP BY channel, device
)
SELECT
    channel,
    device,
    visits,
    signups,
    add_to_carts,
    purchases,
    ROUND(100.0 * purchases / NULLIF(visits, 0), 2) AS conversion_rate,
    ROUND(100.0 * (add_to_carts - purchases) / NULLIF(add_to_carts, 0), 2) AS checkout_dropoff_pct
FROM funnel
ORDER BY checkout_dropoff_pct DESC;

-- 4. Campaign ROI analysis
WITH spend AS (
    SELECT
        campaign_id,
        SUM(impressions) AS impressions,
        SUM(clicks) AS clicks,
        SUM(spend) AS total_spend
    FROM daily_campaign_spend
    GROUP BY campaign_id
),
revenue AS (
    SELECT
        campaign_id,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(DISTINCT user_id) AS purchasing_customers,
        SUM(revenue) AS total_revenue
    FROM orders
    GROUP BY campaign_id
)
SELECT
    c.campaign_name,
    c.channel,
    c.objective,
    s.impressions,
    s.clicks,
    COALESCE(r.orders, 0) AS orders,
    s.total_spend,
    COALESCE(r.total_revenue, 0) AS total_revenue,
    ROUND(s.total_spend / NULLIF(r.orders, 0), 2) AS cost_per_purchase,
    ROUND(s.total_spend / NULLIF(r.purchasing_customers, 0), 2) AS cac,
    ROUND(COALESCE(r.total_revenue, 0) / NULLIF(s.total_spend, 0), 2) AS roas,
    ROUND(100.0 * (COALESCE(r.total_revenue, 0) - s.total_spend) / NULLIF(s.total_spend, 0), 2) AS roi_pct
FROM campaigns c
LEFT JOIN spend s ON c.campaign_id = s.campaign_id
LEFT JOIN revenue r ON c.campaign_id = r.campaign_id
ORDER BY roi_pct DESC NULLS LAST;

-- 5. Monthly trend
WITH monthly_spend AS (
    SELECT
        DATE_TRUNC('month', date) AS month,
        campaign_id,
        SUM(spend) AS spend,
        SUM(clicks) AS clicks
    FROM daily_campaign_spend
    GROUP BY DATE_TRUNC('month', date), campaign_id
),
monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', order_time) AS month,
        campaign_id,
        SUM(revenue) AS revenue,
        COUNT(DISTINCT order_id) AS orders
    FROM orders
    GROUP BY DATE_TRUNC('month', order_time), campaign_id
)
SELECT
    ms.month,
    c.channel,
    SUM(ms.spend) AS spend,
    SUM(ms.clicks) AS clicks,
    SUM(COALESCE(mr.orders, 0)) AS orders,
    SUM(COALESCE(mr.revenue, 0)) AS revenue,
    ROUND(SUM(COALESCE(mr.revenue, 0)) / NULLIF(SUM(ms.spend), 0), 2) AS roas
FROM monthly_spend ms
JOIN campaigns c ON ms.campaign_id = c.campaign_id
LEFT JOIN monthly_revenue mr
    ON ms.month = mr.month
    AND ms.campaign_id = mr.campaign_id
GROUP BY ms.month, c.channel
ORDER BY ms.month, c.channel;

-- 6. Identify the biggest leakage point by channel
WITH funnel AS (
    SELECT
        channel,
        COUNT(DISTINCT CASE WHEN event_type = 'Visit' THEN user_id END) AS visits,
        COUNT(DISTINCT CASE WHEN event_type = 'Signup' THEN user_id END) AS signups,
        COUNT(DISTINCT CASE WHEN event_type = 'Add_to_Cart' THEN user_id END) AS add_to_carts,
        COUNT(DISTINCT CASE WHEN event_type = 'Purchase' THEN user_id END) AS purchases
    FROM events
    GROUP BY channel
),
dropoffs AS (
    SELECT
        channel,
        'Visit to Signup' AS funnel_stage,
        ROUND(100.0 * (visits - signups) / NULLIF(visits, 0), 2) AS dropoff_pct
    FROM funnel
    UNION ALL
    SELECT
        channel,
        'Signup to Add to Cart' AS funnel_stage,
        ROUND(100.0 * (signups - add_to_carts) / NULLIF(signups, 0), 2) AS dropoff_pct
    FROM funnel
    UNION ALL
    SELECT
        channel,
        'Add to Cart to Purchase' AS funnel_stage,
        ROUND(100.0 * (add_to_carts - purchases) / NULLIF(add_to_carts, 0), 2) AS dropoff_pct
    FROM funnel
)
SELECT *
FROM (
    SELECT
        channel,
        funnel_stage,
        dropoff_pct,
        ROW_NUMBER() OVER (PARTITION BY channel ORDER BY dropoff_pct DESC) AS leakage_rank
    FROM dropoffs
) x
WHERE leakage_rank = 1
ORDER BY dropoff_pct DESC;
