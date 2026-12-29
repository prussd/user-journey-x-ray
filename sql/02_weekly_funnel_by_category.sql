-- Неделю и категорию определяем по просмотру. 14 сентября закрывает окно 24 часов.
WITH period_events AS NOT MATERIALIZED (
    SELECT visitorid, itemid, event, event_time, root_category_id
    FROM events_with_categories
    WHERE event_time >= TIMESTAMPTZ '2015-05-04 00:00:00+00'
      AND event_time <  TIMESTAMPTZ '2015-09-15 00:00:00+00'
),
category_funnel AS (
    SELECT
        date_trunc('week', v.event_time AT TIME ZONE 'UTC')::date AS week_start,
        v.root_category_id,
        COUNT(DISTINCT v.visitorid) AS view_visitors,
        COUNT(DISTINCT c.visitorid) AS cart_visitors,
        COUNT(DISTINCT t.visitorid) AS purchase_visitors
    FROM period_events AS v
    LEFT JOIN period_events AS c
        ON c.visitorid = v.visitorid
       AND c.itemid = v.itemid
       AND c.event = 'addtocart'
       AND c.event_time > v.event_time
       AND c.event_time <= v.event_time + INTERVAL '24 hours'
    LEFT JOIN period_events AS t
        ON t.visitorid = c.visitorid
       AND t.itemid = c.itemid
       AND t.event = 'transaction'
       AND t.event_time > c.event_time
       AND t.event_time <= v.event_time + INTERVAL '24 hours'
    WHERE v.event = 'view'
      AND v.event_time < TIMESTAMPTZ '2015-09-14 00:00:00+00'
    GROUP BY week_start, v.root_category_id
)
SELECT
    week_start,
    root_category_id,
    view_visitors,
    cart_visitors,
    purchase_visitors,
    ROUND(100.0 * cart_visitors / NULLIF(view_visitors, 0), 2) AS view_to_cart_pct,
    ROUND(100.0 * purchase_visitors / NULLIF(cart_visitors, 0), 2) AS cart_to_purchase_pct,
    ROUND(100.0 * purchase_visitors / NULLIF(view_visitors, 0), 2) AS view_to_purchase_pct
FROM category_funnel
ORDER BY week_start, root_category_id NULLS LAST;
