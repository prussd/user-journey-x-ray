-- H4: конверсия в будни и выходные по неделям.
-- Те же правила, период и UTC, что в sql/01_weekly_funnel.sql.
-- Экспорт результата: statistical_analysis/weekday_weekend.csv.
WITH period_events AS NOT MATERIALIZED (
    SELECT visitorid, itemid, event, event_time
    FROM events_with_categories
    WHERE event_time >= TIMESTAMPTZ '2015-05-04 00:00:00+00'
      AND event_time <  TIMESTAMPTZ '2015-09-15 00:00:00+00'
),
daily AS (
    SELECT
        (v.event_time AT TIME ZONE 'UTC')::date AS day,
        COUNT(DISTINCT v.visitorid) AS visitors,
        COUNT(DISTINCT t.visitorid) AS buyers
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
      AND v.event_time < TIMESTAMPTZ '2015-09-14 00:00:00+00'
    GROUP BY day
)
SELECT
    DATE_TRUNC('week', day::timestamp)::date AS week_start,
    CASE
        WHEN EXTRACT(ISODOW FROM day) <= 5 THEN 'weekday'
        ELSE 'weekend'
    END AS day_type,
    SUM(visitors) AS visitors,
    SUM(buyers) AS buyers,
    COUNT(*) AS days_count
FROM daily
GROUP BY 1, 2
ORDER BY 1, 2;
