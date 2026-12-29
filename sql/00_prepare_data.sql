\set ON_ERROR_STOP on
-- Запуск из корня проекта в новой пустой базе PostgreSQL через psql.
-- CSV из Retailrocket должны находиться в data/raw.
BEGIN;
SET LOCAL TIME ZONE 'UTC';

CREATE TABLE category_tree (
    categoryid integer PRIMARY KEY,
    parentid integer
);
\copy category_tree FROM 'data/raw/category_tree.csv' CSV HEADER

CREATE TEMP TABLE events_raw (
    timestamp_ms bigint,
    visitorid bigint,
    event text,
    itemid integer,
    transactionid integer
);
\copy events_raw FROM 'data/raw/events.csv' CSV HEADER

CREATE TABLE events (
    visitorid bigint NOT NULL,
    itemid integer NOT NULL,
    event text NOT NULL,
    event_time timestamptz NOT NULL,
    transactionid integer
);
INSERT INTO events
SELECT DISTINCT visitorid, itemid, event,
       to_timestamp(timestamp_ms / 1000.0), transactionid
FROM events_raw;
DROP TABLE events_raw;

CREATE TEMP TABLE properties_raw (
    timestamp_ms bigint,
    itemid integer,
    property text,
    value text
);
\copy properties_raw FROM 'data/raw/item_properties_part1.csv' CSV HEADER
\copy properties_raw FROM 'data/raw/item_properties_part2.csv' CSV HEADER

CREATE TABLE item_category_history AS
SELECT DISTINCT itemid, value::integer AS categoryid,
       to_timestamp(timestamp_ms / 1000.0) AS valid_from
FROM properties_raw
WHERE property = 'categoryid';

CREATE TABLE item_availability_history AS
SELECT DISTINCT itemid, value = '1' AS available,
       to_timestamp(timestamp_ms / 1000.0) AS valid_from
FROM properties_raw
WHERE property = 'available' AND value IN ('0', '1');
DROP TABLE properties_raw;

CREATE INDEX ON item_category_history (itemid, valid_from DESC);
CREATE INDEX ON item_availability_history (itemid, valid_from DESC);
ANALYZE item_category_history;
ANALYZE item_availability_history;

CREATE TABLE category_roots AS
WITH RECURSIVE roots AS (
    SELECT categoryid, categoryid AS root_category_id
    FROM category_tree
    WHERE parentid IS NULL
    UNION ALL
    SELECT c.categoryid, r.root_category_id
    FROM category_tree c
    JOIN roots r ON c.parentid = r.categoryid
)
SELECT * FROM roots;
CREATE UNIQUE INDEX ON category_roots (categoryid);

CREATE TABLE events_with_categories AS
SELECT e.*, r.root_category_id, a.available
FROM events e
LEFT JOIN LATERAL (
    SELECT categoryid
    FROM item_category_history h
    WHERE h.itemid = e.itemid AND h.valid_from <= e.event_time
    ORDER BY valid_from DESC
    LIMIT 1
) c ON true
LEFT JOIN category_roots r USING (categoryid)
LEFT JOIN LATERAL (
    SELECT available
    FROM item_availability_history h
    WHERE h.itemid = e.itemid AND h.valid_from <= e.event_time
    ORDER BY valid_from DESC
    LIMIT 1
) a ON true;

CREATE INDEX ON events_with_categories (visitorid, itemid, event, event_time);
CREATE INDEX ON events_with_categories (visitorid, event_time);
CREATE INDEX ON events_with_categories (event_time);
ANALYZE events_with_categories;
COMMIT;

SELECT COUNT(*) AS events_count FROM events_with_categories;
