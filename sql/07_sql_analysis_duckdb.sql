-- Marketing Campaign ROI and Customer Journey Funnel Analysis
-- Step 7 SQL Analysis for DuckDB
--
-- Run with:
-- python python/run_step7_sql_analysis.py
--
-- The Python runner creates normalized views first:
-- campaigns, spend, events, orders
--
-- IMPORTANT:
-- Your spend file only needs campaign_id and spend.
-- No spend_date column is required.

-- OUTPUT: sql_data_quality_summary.csv
WITH dq AS (
    SELECT
        'campaigns' AS table_name,
        COUNT(*) AS total_rows,
        COUNT(DISTINCT campaign_id) AS distinct_campaigns,
        NULL::BIGINT AS distinct_customers,
        MIN(start_date)::DATE AS min_date,
        MAX(end_date)::DATE AS max_date,
        SUM(CASE WHEN campaign_id IS NULL OR campaign_id = '' THEN 1 ELSE 0 END) AS null_key_rows
    FROM campaigns

    UNION ALL

    SELECT
        'events' AS table_name,
        COUNT(*) AS total_rows,
        COUNT(DISTINCT campaign_id) AS distinct_campaigns,
        COUNT(DISTINCT customer_id) AS distinct_customers,
        MIN(event_date)::DATE AS min_date,
        MAX(event_date)::DATE AS max_date,
        SUM(CASE WHEN campaign_id IS NULL OR campaign_id = '' OR customer_id IS NULL OR customer_id = '' THEN 1 ELSE 0 END) AS null_key_rows
    FROM events

    UNION ALL

    SELECT
        'orders' AS table_name,
        COUNT(*) AS total_rows,
        COUNT(DISTINCT campaign_id) AS distinct_campaigns,
        COUNT(DISTINCT customer_id) AS distinct_customers,
        MIN(order_date)::DATE AS min_date,
        MAX(order_date)::DATE AS max_date,
        SUM(CASE WHEN campaign_id IS NULL OR campaign_id = '' OR customer_id IS NULL OR customer_id = '' THEN 1 ELSE 0 END) AS null_key_rows
    FROM orders

    UNION ALL

    SELECT
        'spend' AS table_name,
        COUNT(*) AS total_rows,
        COUNT(DISTINCT campaign_id) AS distinct_campaigns,
        NULL::BIGINT AS distinct_customers,
        NULL::DATE AS min_date,
        NULL::DATE AS max_date,
        SUM(CASE WHEN campaign_id IS NULL OR campaign_id = '' THEN 1 ELSE 0 END) AS null_key_rows
    FROM spend
)
SELECT *
FROM dq
ORDER BY table_name;

-- OUTPUT: sql_funnel_by_campaign.csv
WITH campaign_events AS (
    SELECT
        campaign_id,
        COUNT(*) AS total_events,
        COUNT(DISTINCT customer_id) AS visitors,
        COUNT(DISTINCT COALESCE(session_id, customer_id)) AS sessions,

        COUNT(DISTINCT CASE
            WHEN event_type IN ('impression', 'ad_impression', 'view', 'page_view', 'landing_page_view', 'visit', 'session_start')
            THEN customer_id END
        ) AS awareness_users,

        COUNT(DISTINCT CASE
            WHEN event_type IN ('click', 'ad_click', 'email_click', 'link_click')
            THEN customer_id END
        ) AS click_users,

        COUNT(DISTINCT CASE
            WHEN event_type IN ('product_view', 'view_product', 'product_detail', 'detail_view')
            THEN customer_id END
        ) AS product_view_users,

        COUNT(DISTINCT CASE
            WHEN event_type IN ('add_to_cart', 'cart_add', 'add_cart', 'cart')
            THEN customer_id END
        ) AS cart_users,

        COUNT(DISTINCT CASE
            WHEN event_type IN ('checkout', 'begin_checkout', 'checkout_start')
            THEN customer_id END
        ) AS checkout_users
    FROM events
    GROUP BY campaign_id
),

campaign_orders AS (
    SELECT
        campaign_id,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(DISTINCT customer_id) AS purchaser_users,
        SUM(revenue) AS revenue
    FROM orders
    GROUP BY campaign_id
)

SELECT
    COALESCE(c.campaign_id, ce.campaign_id, co.campaign_id) AS campaign_id,
    c.campaign_name,
    c.channel,
    c.target_segment,

    COALESCE(ce.total_events, 0) AS total_events,
    COALESCE(ce.visitors, 0) AS visitors,
    COALESCE(ce.sessions, 0) AS sessions,
    COALESCE(ce.awareness_users, 0) AS awareness_users,
    COALESCE(ce.click_users, 0) AS click_users,
    COALESCE(ce.product_view_users, 0) AS product_view_users,
    COALESCE(ce.cart_users, 0) AS cart_users,
    COALESCE(ce.checkout_users, 0) AS checkout_users,
    COALESCE(co.purchaser_users, 0) AS purchaser_users,
    COALESCE(co.orders, 0) AS orders,
    ROUND(COALESCE(co.revenue, 0), 2) AS revenue,

    ROUND(100.0 * COALESCE(ce.click_users, 0) / NULLIF(ce.awareness_users, 0), 2) AS awareness_to_click_rate_pct,
    ROUND(100.0 * COALESCE(ce.product_view_users, 0) / NULLIF(ce.click_users, 0), 2) AS click_to_product_view_rate_pct,
    ROUND(100.0 * COALESCE(ce.cart_users, 0) / NULLIF(ce.product_view_users, 0), 2) AS product_view_to_cart_rate_pct,
    ROUND(100.0 * COALESCE(co.purchaser_users, 0) / NULLIF(ce.cart_users, 0), 2) AS cart_to_purchase_rate_pct,
    ROUND(100.0 * COALESCE(co.purchaser_users, 0) / NULLIF(ce.visitors, 0), 2) AS visitor_to_purchase_rate_pct
FROM campaigns c
FULL OUTER JOIN campaign_events ce
    ON c.campaign_id = ce.campaign_id
FULL OUTER JOIN campaign_orders co
    ON COALESCE(c.campaign_id, ce.campaign_id) = co.campaign_id
ORDER BY revenue DESC, visitor_to_purchase_rate_pct DESC;

-- OUTPUT: sql_campaign_roi_summary.csv
WITH campaign_spend AS (
    SELECT
        campaign_id,
        SUM(spend) AS total_spend
    FROM spend
    GROUP BY campaign_id
),

campaign_events AS (
    SELECT
        campaign_id,
        COUNT(*) AS total_events,
        COUNT(DISTINCT customer_id) AS visitors,
        COUNT(DISTINCT COALESCE(session_id, customer_id)) AS sessions
    FROM events
    GROUP BY campaign_id
),

campaign_orders AS (
    SELECT
        campaign_id,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(DISTINCT customer_id) AS purchaser_users,
        SUM(revenue) AS revenue
    FROM orders
    GROUP BY campaign_id
)

SELECT
    COALESCE(c.campaign_id, cs.campaign_id, ce.campaign_id, co.campaign_id) AS campaign_id,
    c.campaign_name,
    c.channel,
    c.target_segment,
    COALESCE(ce.total_events, 0) AS total_events,
    COALESCE(ce.visitors, 0) AS visitors,
    COALESCE(ce.sessions, 0) AS sessions,
    COALESCE(co.purchaser_users, 0) AS purchaser_users,
    COALESCE(co.orders, 0) AS orders,
    ROUND(COALESCE(co.revenue, 0), 2) AS revenue,
    ROUND(COALESCE(cs.total_spend, 0), 2) AS spend,

    ROUND(COALESCE(co.revenue, 0) / NULLIF(co.orders, 0), 2) AS average_order_value,
    ROUND(COALESCE(cs.total_spend, 0) / NULLIF(co.purchaser_users, 0), 2) AS cac,
    ROUND(COALESCE(co.revenue, 0) / NULLIF(cs.total_spend, 0), 2) AS roas,
    ROUND(100.0 * (COALESCE(co.revenue, 0) - COALESCE(cs.total_spend, 0)) / NULLIF(cs.total_spend, 0), 2) AS roi_pct,
    ROUND(100.0 * COALESCE(co.purchaser_users, 0) / NULLIF(ce.visitors, 0), 2) AS conversion_rate_pct
FROM campaigns c
FULL OUTER JOIN campaign_spend cs
    ON c.campaign_id = cs.campaign_id
FULL OUTER JOIN campaign_events ce
    ON COALESCE(c.campaign_id, cs.campaign_id) = ce.campaign_id
FULL OUTER JOIN campaign_orders co
    ON COALESCE(c.campaign_id, cs.campaign_id, ce.campaign_id) = co.campaign_id
ORDER BY roi_pct DESC NULLS LAST, roas DESC NULLS LAST;

-- OUTPUT: sql_channel_roi_summary.csv
WITH campaign_roi AS (
    SELECT
        COALESCE(c.channel, 'Unknown') AS channel,
        COALESCE(c.campaign_id, cs.campaign_id, co.campaign_id, ce.campaign_id) AS campaign_id,
        COALESCE(ce.visitors, 0) AS visitors,
        COALESCE(co.purchaser_users, 0) AS purchaser_users,
        COALESCE(co.orders, 0) AS orders,
        COALESCE(co.revenue, 0) AS revenue,
        COALESCE(cs.total_spend, 0) AS spend
    FROM campaigns c
    FULL OUTER JOIN (
        SELECT campaign_id, SUM(spend) AS total_spend
        FROM spend
        GROUP BY campaign_id
    ) cs
        ON c.campaign_id = cs.campaign_id
    FULL OUTER JOIN (
        SELECT campaign_id, COUNT(DISTINCT customer_id) AS visitors
        FROM events
        GROUP BY campaign_id
    ) ce
        ON COALESCE(c.campaign_id, cs.campaign_id) = ce.campaign_id
    FULL OUTER JOIN (
        SELECT campaign_id, COUNT(DISTINCT order_id) AS orders, COUNT(DISTINCT customer_id) AS purchaser_users, SUM(revenue) AS revenue
        FROM orders
        GROUP BY campaign_id
    ) co
        ON COALESCE(c.campaign_id, cs.campaign_id, ce.campaign_id) = co.campaign_id
)

SELECT
    channel,
    COUNT(DISTINCT campaign_id) AS campaigns,
    SUM(visitors) AS visitors,
    SUM(purchaser_users) AS purchaser_users,
    SUM(orders) AS orders,
    ROUND(SUM(revenue), 2) AS revenue,
    ROUND(SUM(spend), 2) AS spend,
    ROUND(SUM(revenue) / NULLIF(SUM(spend), 0), 2) AS roas,
    ROUND(100.0 * (SUM(revenue) - SUM(spend)) / NULLIF(SUM(spend), 0), 2) AS roi_pct,
    ROUND(SUM(spend) / NULLIF(SUM(purchaser_users), 0), 2) AS cac,
    ROUND(100.0 * SUM(purchaser_users) / NULLIF(SUM(visitors), 0), 2) AS conversion_rate_pct
FROM campaign_roi
GROUP BY channel
ORDER BY roi_pct DESC NULLS LAST, revenue DESC;

-- OUTPUT: sql_segment_performance.csv
WITH event_segments AS (
    SELECT
        COALESCE(c.target_segment, 'Unknown') AS target_segment,
        COALESCE(e.product_category, 'Unknown') AS product_category,
        COUNT(*) AS total_events,
        COUNT(DISTINCT e.customer_id) AS visitors
    FROM events e
    LEFT JOIN campaigns c
        ON e.campaign_id = c.campaign_id
    GROUP BY 1, 2
),

order_segments AS (
    SELECT
        COALESCE(c.target_segment, 'Unknown') AS target_segment,
        COALESCE(o.product_category, 'Unknown') AS product_category,
        COUNT(DISTINCT o.order_id) AS orders,
        COUNT(DISTINCT o.customer_id) AS purchaser_users,
        SUM(o.revenue) AS revenue
    FROM orders o
    LEFT JOIN campaigns c
        ON o.campaign_id = c.campaign_id
    GROUP BY 1, 2
)

SELECT
    COALESCE(es.target_segment, os.target_segment) AS target_segment,
    COALESCE(es.product_category, os.product_category) AS product_category,
    COALESCE(es.total_events, 0) AS total_events,
    COALESCE(es.visitors, 0) AS visitors,
    COALESCE(os.purchaser_users, 0) AS purchaser_users,
    COALESCE(os.orders, 0) AS orders,
    ROUND(COALESCE(os.revenue, 0), 2) AS revenue,
    ROUND(100.0 * COALESCE(os.purchaser_users, 0) / NULLIF(es.visitors, 0), 2) AS conversion_rate_pct,
    ROUND(COALESCE(os.revenue, 0) / NULLIF(os.orders, 0), 2) AS average_order_value
FROM event_segments es
FULL OUTER JOIN order_segments os
    ON es.target_segment = os.target_segment
   AND es.product_category = os.product_category
ORDER BY revenue DESC, conversion_rate_pct DESC NULLS LAST;

-- OUTPUT: sql_daily_campaign_performance.csv
WITH daily_events AS (
    SELECT
        event_date AS activity_date,
        campaign_id,
        COUNT(*) AS total_events,
        COUNT(DISTINCT customer_id) AS visitors,
        COUNT(DISTINCT COALESCE(session_id, customer_id)) AS sessions
    FROM events
    WHERE event_date IS NOT NULL
    GROUP BY 1, 2
),

daily_orders AS (
    SELECT
        order_date AS activity_date,
        campaign_id,
        COUNT(DISTINCT order_id) AS orders,
        COUNT(DISTINCT customer_id) AS purchaser_users,
        SUM(revenue) AS revenue
    FROM orders
    WHERE order_date IS NOT NULL
    GROUP BY 1, 2
)

SELECT
    COALESCE(de.activity_date, ord.activity_date) AS activity_date,
    COALESCE(de.campaign_id, ord.campaign_id) AS campaign_id,
    c.campaign_name,
    c.channel,
    COALESCE(de.total_events, 0) AS total_events,
    COALESCE(de.visitors, 0) AS visitors,
    COALESCE(de.sessions, 0) AS sessions,
    COALESCE(ord.purchaser_users, 0) AS purchaser_users,
    COALESCE(ord.orders, 0) AS orders,
    ROUND(COALESCE(ord.revenue, 0), 2) AS revenue,
    ROUND(100.0 * COALESCE(ord.purchaser_users, 0) / NULLIF(de.visitors, 0), 2) AS conversion_rate_pct
FROM daily_events de
FULL OUTER JOIN daily_orders ord
    ON de.activity_date = ord.activity_date
   AND de.campaign_id = ord.campaign_id
LEFT JOIN campaigns c
    ON COALESCE(de.campaign_id, ord.campaign_id) = c.campaign_id
ORDER BY activity_date, campaign_id;

-- OUTPUT: sql_budget_recommendation.csv
WITH campaign_metrics AS (
    SELECT
        COALESCE(c.campaign_id, cs.campaign_id, ce.campaign_id, co.campaign_id) AS campaign_id,
        c.campaign_name,
        c.channel,
        c.target_segment,
        COALESCE(ce.visitors, 0) AS visitors,
        COALESCE(co.purchaser_users, 0) AS purchaser_users,
        COALESCE(co.orders, 0) AS orders,
        COALESCE(co.revenue, 0) AS revenue,
        COALESCE(cs.total_spend, 0) AS spend,
        COALESCE(co.revenue, 0) / NULLIF(cs.total_spend, 0) AS roas,
        100.0 * (COALESCE(co.revenue, 0) - COALESCE(cs.total_spend, 0)) / NULLIF(cs.total_spend, 0) AS roi_pct,
        COALESCE(cs.total_spend, 0) / NULLIF(co.purchaser_users, 0) AS cac,
        100.0 * COALESCE(co.purchaser_users, 0) / NULLIF(ce.visitors, 0) AS conversion_rate_pct
    FROM campaigns c
    FULL OUTER JOIN (
        SELECT campaign_id, SUM(spend) AS total_spend
        FROM spend
        GROUP BY campaign_id
    ) cs
        ON c.campaign_id = cs.campaign_id
    FULL OUTER JOIN (
        SELECT campaign_id, COUNT(DISTINCT customer_id) AS visitors
        FROM events
        GROUP BY campaign_id
    ) ce
        ON COALESCE(c.campaign_id, cs.campaign_id) = ce.campaign_id
    FULL OUTER JOIN (
        SELECT campaign_id, COUNT(DISTINCT order_id) AS orders, COUNT(DISTINCT customer_id) AS purchaser_users, SUM(revenue) AS revenue
        FROM orders
        GROUP BY campaign_id
    ) co
        ON COALESCE(c.campaign_id, cs.campaign_id, ce.campaign_id) = co.campaign_id
)

SELECT
    campaign_id,
    campaign_name,
    channel,
    target_segment,
    visitors,
    purchaser_users,
    orders,
    ROUND(revenue, 2) AS revenue,
    ROUND(spend, 2) AS spend,
    ROUND(roas, 2) AS roas,
    ROUND(roi_pct, 2) AS roi_pct,
    ROUND(cac, 2) AS cac,
    ROUND(conversion_rate_pct, 2) AS conversion_rate_pct,

    CASE
        WHEN spend = 0 AND revenue > 0 THEN 'Investigate missing spend data'
        WHEN roas >= 3 AND conversion_rate_pct >= 5 THEN 'Increase budget'
        WHEN roas >= 2 AND roi_pct > 0 THEN 'Maintain and test scaling'
        WHEN roas >= 1 AND roi_pct >= 0 THEN 'Optimize before scaling'
        WHEN revenue = 0 OR orders = 0 THEN 'Pause or rebuild campaign'
        ELSE 'Reduce budget and review targeting'
    END AS budget_recommendation,

    CASE
        WHEN roas >= 3 AND conversion_rate_pct >= 5 THEN 1
        WHEN roas >= 2 AND roi_pct > 0 THEN 2
        WHEN roas >= 1 AND roi_pct >= 0 THEN 3
        ELSE 4
    END AS priority_rank
FROM campaign_metrics
ORDER BY priority_rank, roi_pct DESC NULLS LAST, roas DESC NULLS LAST;