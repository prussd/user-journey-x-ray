-- Сопоставление статуса при просмотре и покупки того же товара.
-- Первые сутки: 19 полных недель; 7 дней: просмотры до 7 сентября.
WITH paths AS (
    SELECT v.visitorid, v.available, v.event_time AS view_time,
           c.available AS cart_available, t.available AS purchase_available,
           t.event_time AS purchase_time
    FROM events_with_categories v
    LEFT JOIN events_with_categories c
        ON c.visitorid = v.visitorid
       AND c.itemid = v.itemid
       AND c.event = 'addtocart'
       AND c.event_time > v.event_time
       AND c.event_time <= v.event_time + INTERVAL '7 days'
    LEFT JOIN events_with_categories t
        ON t.visitorid = c.visitorid
       AND t.itemid = c.itemid
       AND t.event = 'transaction'
       AND t.event_time > c.event_time
       AND t.event_time <= v.event_time + INTERVAL '7 days'
    WHERE v.event = 'view'
      AND v.event_time >= TIMESTAMPTZ '2015-05-04 00:00:00+00'
      AND v.event_time < TIMESTAMPTZ '2015-09-14 00:00:00+00'
)
SELECT available,
       COUNT(DISTINCT visitorid) AS viewers,
       COUNT(DISTINCT visitorid) FILTER (
           WHERE purchase_time <= view_time + INTERVAL '24 hours'
       ) AS buyers_24h,
       COUNT(DISTINCT visitorid) FILTER (
           WHERE purchase_time <= view_time + INTERVAL '24 hours'
             AND cart_available = false AND purchase_available = false
       ) AS buyers_cart_and_purchase_unavailable,
       COUNT(DISTINCT visitorid) FILTER (
           WHERE view_time < TIMESTAMPTZ '2015-09-07 00:00:00+00'
             AND purchase_time <= view_time + INTERVAL '24 hours'
       ) AS comparable_buyers_24h,
       COUNT(DISTINCT visitorid) FILTER (
           WHERE view_time < TIMESTAMPTZ '2015-09-07 00:00:00+00'
             AND purchase_time IS NOT NULL
       ) AS comparable_buyers_7d
FROM paths
GROUP BY available
ORDER BY available NULLS LAST;
