-- Первый календарный день пользователя в UTC+3.
-- Группа первого дня: покупка, корзина без покупки или только просмотр.
WITH first_day AS (
    SELECT visitorid, MIN((event_time AT TIME ZONE 'Europe/Moscow')::date) AS day
    FROM events_with_categories
    GROUP BY visitorid
),
segments AS (
    SELECT e.visitorid,
           CASE WHEN BOOL_OR(e.event = 'transaction') THEN 'purchased'
                WHEN BOOL_OR(e.event = 'addtocart') THEN 'cart_abandoned'
                ELSE 'view_only' END AS segment,
           MAX(e.event_time) AS last_event
    FROM events_with_categories e
    JOIN first_day f ON f.visitorid = e.visitorid
        AND (e.event_time AT TIME ZONE 'Europe/Moscow')::date = f.day
    GROUP BY e.visitorid
),
eligible AS (
    SELECT *
    FROM segments
    WHERE last_event + INTERVAL '168 hours' <= (SELECT MAX(event_time) FROM events_with_categories)
)
SELECT s.segment, COUNT(*) AS users,
       COUNT(*) FILTER (
           WHERE EXISTS (
               SELECT 1
               FROM events_with_categories e
               WHERE e.visitorid = s.visitorid
                 AND e.event_time >= s.last_event + INTERVAL '24 hours'
                 AND e.event_time <= s.last_event + INTERVAL '168 hours'
           )
       ) AS returned
FROM eligible s
GROUP BY s.segment
ORDER BY s.segment;
