-- Снимок известного ассортимента на начало каждой полной недели (UTC).
-- NULL availability означает неизвестное состояние товара.
WITH RECURSIVE category_roots AS (
    SELECT categoryid, categoryid AS root_category_id
    FROM category_tree
    WHERE parentid IS NULL

    UNION ALL

    SELECT child.categoryid, p.root_category_id
    FROM category_tree AS child
    JOIN category_roots AS p
        ON child.parentid = p.categoryid
),
weeks AS (
    SELECT generate_series(
        TIMESTAMP '2015-05-04',
        TIMESTAMP '2015-09-07',
        INTERVAL '1 week'
    ) AT TIME ZONE 'UTC' AS week_start
),
latest_category AS (
    SELECT w.week_start, c.itemid, c.categoryid
    FROM weeks AS w
    JOIN LATERAL (
        SELECT DISTINCT ON (itemid)
            itemid,
            categoryid
        FROM item_category_history
        WHERE valid_from <= w.week_start
        ORDER BY itemid, valid_from DESC
    ) AS c ON TRUE
),
assortment AS (
    SELECT
        c.week_start,
        c.itemid,
        ct.root_category_id,
        a.available
    FROM latest_category AS c
    LEFT JOIN category_roots AS ct
        ON ct.categoryid = c.categoryid
    LEFT JOIN LATERAL (
        SELECT available
        FROM item_availability_history AS a
        WHERE a.itemid = c.itemid
          AND a.valid_from <= c.week_start
        ORDER BY a.valid_from DESC
        LIMIT 1
    ) AS a ON TRUE
)
SELECT
    (week_start AT TIME ZONE 'UTC')::date AS week_start,
    root_category_id,
    COUNT(*) AS total_items,
    COUNT(*) FILTER (WHERE available = true) AS available_items,
    COUNT(*) FILTER (WHERE available = false) AS unavailable_items,
    COUNT(*) FILTER (WHERE available IS NULL) AS unknown_items,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE available = true)
        / COUNT(*), 2
    ) AS available_pct
FROM assortment
GROUP BY week_start, root_category_id
ORDER BY week_start, root_category_id;
