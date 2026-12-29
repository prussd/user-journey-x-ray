-- 1–7 и 8–14 июня 2015 года, UTC.
-- Одна покупка считается только в строгой 24-часовой воронке EDA.
WITH period_events AS NOT MATERIALIZED (
    SELECT visitorid, itemid, event, event_time
    FROM events_with_categories
    WHERE event_time >= TIMESTAMPTZ '2015-06-01 00:00:00+00'
      AND event_time <  TIMESTAMPTZ '2015-06-16 00:00:00+00'
),
weekly_users AS (
    SELECT
        v.visitorid,
        DATE_TRUNC('week', v.event_time AT TIME ZONE 'UTC')::date AS week_start,
        BOOL_OR(t.visitorid IS NOT NULL) AS purchased
    FROM period_events v
    LEFT JOIN period_events c
        ON c.visitorid = v.visitorid
       AND c.itemid = v.itemid
       AND c.event = 'addtocart'
       AND c.event_time > v.event_time
       AND c.event_time <= v.event_time + INTERVAL '24 hours'
    LEFT JOIN period_events t
        ON t.visitorid = c.visitorid
       AND t.itemid = c.itemid
       AND t.event = 'transaction'
       AND t.event_time > c.event_time
       AND t.event_time <= v.event_time + INTERVAL '24 hours'
    WHERE v.event = 'view'
      AND v.event_time < TIMESTAMPTZ '2015-06-15 00:00:00+00'
    GROUP BY v.visitorid, week_start
),
user_flags AS (
    SELECT
        visitorid,
        BOOL_OR(week_start = DATE '2015-06-01') AS week_1,
        BOOL_OR(week_start = DATE '2015-06-08') AS week_2,
        BOOL_OR(week_start = DATE '2015-06-01' AND purchased) AS buyer_1,
        BOOL_OR(week_start = DATE '2015-06-08' AND purchased) AS buyer_2
    FROM weekly_users
    GROUP BY visitorid
)
SELECT
    CASE
        WHEN week_1 AND week_2 THEN 'both_weeks'
        WHEN week_1 THEN 'week_1_only'
        ELSE 'week_2_only'
    END AS segment,
    COUNT(*) AS visitors,
    COUNT(*) FILTER (WHERE buyer_1) AS buyers_week_1,
    COUNT(*) FILTER (WHERE buyer_2) AS buyers_week_2
FROM user_flags
GROUP BY 1
ORDER BY 1;
