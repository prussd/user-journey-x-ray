-- Когорта определяется по первой неделе активности пользователя, UTC.
-- Неполные недели 3 мая и 14–18 сентября не включаем в результат.
WITH weekly_activity AS (
    SELECT DISTINCT
        visitorid,
        date_trunc('week', event_time AT TIME ZONE 'UTC')::date AS week_start
    FROM events_with_categories
    WHERE event_time < TIMESTAMPTZ '2015-09-14 00:00:00+00'
),
cohort_activity AS (
    SELECT
        visitorid,
        week_start,
        MIN(week_start) OVER (PARTITION BY visitorid) AS cohort_week
    FROM weekly_activity
),
cohort_counts AS (
    SELECT
        cohort_week,
        (week_start - cohort_week) / 7 AS week_number,
        COUNT(*) AS active_users
    FROM cohort_activity
    WHERE cohort_week >= DATE '2015-05-04'
    GROUP BY cohort_week, week_number
),
cohort_sizes AS (
    SELECT cohort_week, active_users AS cohort_size
    FROM cohort_counts
    WHERE week_number = 0
)
SELECT
    s.cohort_week,
    w.week_number,
    s.cohort_size,
    COALESCE(c.active_users, 0) AS active_users,
    ROUND(100.0 * COALESCE(c.active_users, 0) / s.cohort_size, 4) AS retention_pct
FROM cohort_sizes AS s
CROSS JOIN LATERAL generate_series(
    0, (DATE '2015-09-07' - s.cohort_week) / 7
) AS w(week_number)
LEFT JOIN cohort_counts AS c
    ON c.cohort_week = s.cohort_week
   AND c.week_number = w.week_number
ORDER BY s.cohort_week, w.week_number;
