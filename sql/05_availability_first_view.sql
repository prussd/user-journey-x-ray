-- H5: первый просмотр каждого посетителя, покупка того же товара за 24 часа.
WITH period_events AS NOT MATERIALIZED (
    SELECT visitorid, itemid, event, event_time, available
    FROM events_with_categories
    WHERE event_time >= TIMESTAMPTZ '2015-05-04 00:00:00+00'
      AND event_time <  TIMESTAMPTZ '2015-09-15 00:00:00+00'
),
first_views AS (
    SELECT DISTINCT ON (visitorid)
        visitorid, itemid, event_time, available
    FROM period_events
    WHERE event = 'view'
      AND event_time < TIMESTAMPTZ '2015-09-14 00:00:00+00'
    ORDER BY visitorid, event_time, itemid
),
purchases AS (
    SELECT DISTINCT v.visitorid
    FROM first_views v
    JOIN period_events c
        ON c.visitorid = v.visitorid
       AND c.itemid = v.itemid
       AND c.event = 'addtocart'
       AND c.event_time > v.event_time
       AND c.event_time <= v.event_time + INTERVAL '24 hours'
    JOIN period_events t
        ON t.visitorid = c.visitorid
       AND t.itemid = c.itemid
       AND t.event = 'transaction'
       AND t.event_time > c.event_time
       AND t.event_time <= v.event_time + INTERVAL '24 hours'
),
visitor_flags AS (
    SELECT v.visitorid,
           v.available::int AS available,
           CASE WHEN p.visitorid IS NOT NULL THEN 1 ELSE 0 END AS purchased
    FROM first_views v
    LEFT JOIN purchases p USING (visitorid)
)
SELECT available, purchased, COUNT(*) AS visitors
FROM visitor_flags
GROUP BY available, purchased
ORDER BY available NULLS FIRST, purchased;
