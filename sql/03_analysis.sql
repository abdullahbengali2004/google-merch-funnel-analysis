-- 03_analysis.sql
-- Google Merch Store funnel analysis
-- Dataset: bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*

-- ============================================================
-- FUNNEL, PIECE 2 (one day test): unique sessions at each funnel step on Dec 1, 2020
-- ============================================================
WITH events AS (
  SELECT
    user_pseudo_id,
    event_name,
    (
      SELECT value.int_value
      FROM UNNEST(event_params)
      WHERE key = 'ga_session_id'
    ) AS ga_session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX = '20201201'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
)

SELECT
  event_name,
  COUNT(DISTINCT CONCAT(user_pseudo_id, '-', CAST(ga_session_id AS STRING))) AS sessions
FROM events
GROUP BY event_name;
-- Bytes processed: 16.25 MB. Result (Dec 1, 2020): view_item 1,265 | add_to_cart 460 | begin_checkout 229 | purchase 100. Steps go down in order, as expected.

-- ============================================================
-- FUNNEL, PIECE 3 (one day test): funnel counts side by side plus step-to-step conversion % on Dec 1, 2020
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX = '20201201'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL)) AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL)) AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL)) AS purchase_sessions
  FROM events
)

SELECT
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1) AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1) AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1) AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 16.25 MB. Result (Dec 1, 2020): 1,265 view -> 460 cart (36.4%) -> 229 checkout (49.8%) -> 100 purchase (43.7%). Overall 7.9% of viewing sessions bought. Biggest drop: view -> cart.

-- ============================================================
-- FUNNEL, PIECE 4 (headline): overall funnel counts and step-to-step conversion % for all 92 days
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
)

SELECT
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 949.09 MB. Result (all 92 days): 77,020 view -> 15,188 cart (19.7%) -> 11,106 checkout (73.1%) -> 4,848 purchase (43.7%). Overall 6.3%.
-- Biggest drop: view -> cart, about 4 in 5 viewing sessions never add to cart.

-- ============================================================
-- FUNNEL, PIECE 5: funnel counts and conversion % by device, all 92 days
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    device.category AS device_category,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    device_category,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY device_category
)

SELECT
  device_category,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 984.25 MB. Result (all 92 days):
--   desktop 44,819 -> 8,790 (19.6%) -> 6,392 (72.7%) -> 2,749 (43.0%), overall 6.1%
--   mobile  30,501 -> 6,077 (19.9%) -> 4,474 (73.6%) -> 1,995 (44.6%), overall 6.5%
--   tablet   1,700 ->   321 (18.9%) ->   240 (74.8%) ->   104 (43.3%), overall 6.1%
-- Check: every column adds back up exactly to the piece 4 totals (77,020 / 15,188 / 11,106 / 4,848).
-- Finding: all devices convert about the same. The view -> cart drop happens on every device, so it is not a mobile problem.

-- ============================================================
-- FUNNEL, PIECE 6: funnel counts and conversion % by traffic medium (FIRST-TOUCH, user level), all 92 days
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    traffic_source.medium AS medium,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    medium,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY medium
)

SELECT
  medium,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 987.18 MB. Result (all 92 days, first-touch medium):
--   organic         25,740 -> 4,735 (18.4%) -> 3,411 (72.0%) -> 1,347 (39.5%), overall  5.2%
--   (none)          17,678 -> 3,512 (19.9%) -> 2,515 (71.6%) -> 1,079 (42.9%), overall  6.1%
--   referral        14,090 -> 2,922 (20.7%) -> 2,203 (75.4%) -> 1,056 (47.9%), overall  7.5%
--   <Other>         10,589 -> 1,983 (18.7%) -> 1,383 (69.7%) ->   506 (36.6%), overall  4.8%
--   (data deleted)   5,755 -> 1,471 (25.6%) -> 1,203 (81.8%) ->   707 (58.8%), overall 12.3%
--   cpc              3,168 ->   565 (17.8%) ->   391 (69.2%) ->   153 (39.1%), overall  4.8%
-- Check: every column adds back up exactly to the piece 4 totals (77,020 / 15,188 / 11,106 / 4,848).
-- Obfuscated values (<Other> + (data deleted)) = 16,344 of 77,020 view sessions (21.2%) and 1,213 of 4,848 purchases (25.0%).

-- ============================================================
-- FUNNEL, PIECE 6B: funnel by first-touch traffic medium, with obfuscated values ('<Other>', '(data deleted)') grouped as 'Unknown', all 92 days
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CASE
      WHEN traffic_source.medium IN ('<Other>', '(data deleted)') THEN 'Unknown'
      ELSE traffic_source.medium
    END AS medium,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    medium,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY medium
)

SELECT
  medium,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 987.18 MB. Result (all 92 days, first-touch medium):
--   organic   25,740 -> 4,735 (18.4%) -> 3,411 (72.0%) -> 1,347 (39.5%), overall 5.2%
--   (none)    17,678 -> 3,512 (19.9%) -> 2,515 (71.6%) -> 1,079 (42.9%), overall 6.1%
--   Unknown   16,344 -> 3,454 (21.1%) -> 2,586 (74.9%) -> 1,213 (46.9%), overall 7.4%
--   referral  14,090 -> 2,922 (20.7%) -> 2,203 (75.4%) -> 1,056 (47.9%), overall 7.5%
--   cpc        3,168 ->   565 (17.8%) ->   391 (69.2%) ->   153 (39.1%), overall 4.8%
-- Check: Unknown = <Other> + (data deleted) from piece 6 on every column; other rows unchanged; totals still 77,020 / 15,188 / 11,106 / 4,848.

-- ============================================================
-- FUNNEL, PIECE 7: funnel counts and conversion % by month, all 92 days
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', event_date)) AS month,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    month,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY month
)

SELECT
  month,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
ORDER BY month;
-- Bytes processed: 990.06 MB. Result:
--   2020-11  25,943 -> 2,201 ( 8.5%) -> 4,585 (208.3%) -> 1,617 (35.3%), overall 6.2%
--   2020-12  27,976 -> 8,450 (30.2%) -> 4,362 ( 51.6%) -> 2,116 (48.5%), overall 7.6%
--   2021-01  23,105 -> 4,537 (19.6%) -> 2,159 ( 47.6%) -> 1,115 (51.6%), overall 4.8%
-- Check: carts, checkouts and purchases add up exactly to piece 4. Views add to 77,024 (4 more than 77,020): sessions crossing midnight at a month boundary count once in each month.
-- DATA FLAG: November has MORE checkout sessions than cart sessions (208.3%). add_to_cart looks under-recorded in November. Investigate before using November cart numbers.

-- ============================================================
-- FUNNEL, PIECE 7B (data check): daily funnel for November 2020, to find when add_to_cart tracking was broken
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    PARSE_DATE('%Y%m%d', event_date) AS day,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20201130'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    day,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY day
)

SELECT
  day,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
ORDER BY day;
-- Bytes processed: 344.32 MB (about a third of the 990 MB all-days query, because only 30 of 92 tables are read).
-- Result (30 rows): add_to_cart sessions are 0 on Nov 2-10, 12-15 and 21-24, and near 0 on Nov 1 (1) and Nov 20 (3).
-- Partial days with carts far below checkouts: Nov 16, 19, 25. Normal (carts above checkouts): Nov 17-18 and Nov 26-30.
-- Checkouts and purchases are recorded every day. Nov 11 row was not copied; daily carts sum to 2,204 without it vs 2,201 for the month, so Nov 11 is almost certainly 0 too.
-- Not a clean switch: cart tracking goes on and off through November and only works steadily from Nov 26.

-- ============================================================
-- FUNNEL, PIECE 7C (data check): every day in all 92 days where checkout sessions are higher than cart sessions (impossible, so cart tracking was broken)
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    PARSE_DATE('%Y%m%d', event_date) AS day,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    day,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY day
)

SELECT
  day,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
WHERE cart_sessions < checkout_sessions
ORDER BY day;
-- Bytes processed: 990.06 MB. Result: 23 rows, ALL in November 2020 (Nov 1-16, Nov 19-25). No December or January days.
--   18 days with 0 carts (Nov 2-15, Nov 21-24) and 5 days with a few carts but far more checkouts (Nov 1, 16, 19, 20, 25).
-- Conclusion: cart tracking is broken Nov 1-25, 2020 (except Nov 17-18). From Nov 26, 2020 to Jan 31, 2021 every day is clean.

-- ############################################################
-- CLEAN WINDOW: from here on, funnel queries use Nov 26, 2020 to Jan 31, 2021 (67 days),
-- because add_to_cart tracking is broken on Nov 1-25 (see pieces 7B and 7C).
-- ############################################################

-- ============================================================
-- FUNNEL, PIECE 4 CLEAN (HEADLINE): overall funnel counts and step-to-step conversion %, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
)

SELECT
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel;
-- Bytes processed: 678.63 MB. Result: 55,502 view -> 14,578 cart (26.3%) -> 7,433 checkout (51.0%) -> 3,626 purchase (48.8%). Overall 6.5%.
-- Check: carts, checkouts and purchases match the prediction from pieces 7 and 7B (14,581 / 7,434 / 3,627) within 3 sessions (midnight overlap).
-- Biggest drop: view -> cart (about 3 in 4 viewing sessions never add to cart). Cart -> checkout and checkout -> purchase each lose about half.

-- ============================================================
-- FUNNEL, PIECE 5 CLEAN: funnel counts and conversion % by device, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    device.category AS device_category,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    device_category,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY device_category
)

SELECT
  device_category,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
ORDER BY view_sessions DESC;
-- Bytes processed: 703.92 MB. Result:
--   desktop 32,392 -> 8,446 (26.1%) -> 4,300 (50.9%) -> 2,054 (47.8%), overall 6.3%
--   mobile  21,883 -> 5,822 (26.6%) -> 2,968 (51.0%) -> 1,489 (50.2%), overall 6.8%
--   tablet   1,227 ->   310 (25.3%) ->   165 (53.2%) ->    83 (50.3%), overall 6.8% (small group, treat with caution)
-- Check: rows add up exactly to piece 4 clean (55,502 / 14,578 / 7,433 / 3,626).
-- Finding: devices convert about the same at every step. Mobile is not a weak spot.

-- ============================================================
-- FUNNEL, PIECE 6B CLEAN: funnel by first-touch traffic medium, hidden values grouped as 'Unknown', Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CASE
      WHEN traffic_source.medium IN ('<Other>', '(data deleted)') THEN 'Unknown'
      ELSE traffic_source.medium
    END AS medium,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    medium,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY medium
)

SELECT
  medium,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
ORDER BY view_to_purchase_pct DESC;
-- Bytes processed: 706 MB. Result (first-touch medium):
--   referral  10,102 -> 2,793 (27.6%) -> 1,483 (53.1%) ->   782 (52.7%), overall 7.7%
--   Unknown   11,750 -> 3,308 (28.2%) -> 1,734 (52.4%) ->   889 (51.3%), overall 7.6%
--   (none)    12,737 -> 3,381 (26.5%) -> 1,708 (50.5%) ->   804 (47.1%), overall 6.3%
--   organic   18,644 -> 4,546 (24.4%) -> 2,254 (49.6%) -> 1,033 (45.8%), overall 5.5%
--   cpc        2,269 ->   550 (24.2%) ->   254 (46.2%) ->   118 (46.5%), overall 5.2% (small group)
-- Check: rows add up exactly to piece 4 clean (55,502 / 14,578 / 7,433 / 3,626).
-- Unknown = 21.2% of view sessions (11,750 / 55,502) and 24.5% of purchases (889 / 3,626).

-- ============================================================
-- FUNNEL, PIECE 8: funnel by country (countries with at least 1,000 view sessions), Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    geo.country AS country,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

funnel AS (
  SELECT
    country,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL))      AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL))    AS cart_sessions,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', session_key, NULL)) AS checkout_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))       AS purchase_sessions
  FROM events
  GROUP BY country
)

SELECT
  country,
  view_sessions,
  cart_sessions,
  checkout_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1)         AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(checkout_sessions, cart_sessions) * 100, 1)     AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, checkout_sessions) * 100, 1) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 1)     AS view_to_purchase_pct
FROM funnel
WHERE view_sessions >= 1000
ORDER BY view_sessions DESC;
-- Bytes processed: 713.17 MB. Result (6 countries, 37,713 of 55,502 view sessions = 68.0%):
--   United States  24,441 -> 6,470 (26.5%) -> 3,272 (50.6%) -> 1,592 (48.7%), overall 6.5%
--   India           5,206 -> 1,327 (25.5%) ->   665 (50.1%) ->   328 (49.3%), overall 6.3%
--   Canada          4,222 -> 1,136 (26.9%) ->   594 (52.3%) ->   286 (48.1%), overall 6.8%
--   United Kingdom  1,740 ->   450 (25.9%) ->   229 (50.9%) ->   119 (52.0%), overall 6.8%
--   France          1,102 ->   278 (25.2%) ->   131 (47.1%) ->    68 (51.9%), overall 6.2% (small)
--   Spain           1,002 ->   274 (27.3%) ->   150 (54.7%) ->    77 (51.3%), overall 7.7% (small)
-- Finding: no big country differs much from the store average (6.5%). The funnel doesn't break in any one country.

-- ============================================================
-- CHANNELS, PIECE 9A: users, buyers, revenue, revenue per user and user conversion % by first-touch medium, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    user_pseudo_id,
    event_name,
    CASE
      WHEN traffic_source.medium IN ('<Other>', '(data deleted)') THEN 'Unknown'
      ELSE traffic_source.medium
    END AS medium,
    ecommerce.purchase_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
),

channels AS (
  SELECT
    medium,
    COUNT(DISTINCT user_pseudo_id)                                    AS users,
    COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS buyers,
    SUM(IF(event_name = 'purchase', revenue, NULL))                   AS total_revenue
  FROM events
  GROUP BY medium
)

SELECT
  medium,
  users,
  buyers,
  ROUND(total_revenue, 2)                     AS total_revenue,
  ROUND(SAFE_DIVIDE(total_revenue, users), 2) AS revenue_per_user,
  ROUND(SAFE_DIVIDE(buyers, users) * 100, 2)  AS user_conversion_pct
FROM channels
ORDER BY total_revenue DESC;
-- Bytes processed: 126.58 MB (much lower than the funnel queries because event_params isn't read). Result:
--   organic   86,295 users, 1,016 buyers, $74,288 revenue, $0.86 per user, 1.18% buy
--   referral  41,924 users,   763 buyers, $58,532 revenue, $1.40 per user, 1.82% buy
--   Unknown   49,637 users,   872 buyers, $56,557 revenue, $1.14 per user, 1.76% buy
--   (none)    57,994 users,   791 buyers, $54,588 revenue, $0.94 per user, 1.36% buy
--   cpc       11,936 users,   117 buyers,  $6,879 revenue, $0.58 per user, 0.98% buy (small group)
-- Totals: 247,786 users, 3,559 buyers, $250,844 revenue.
-- Check: buyers per channel are at or below purchase sessions from piece 6B clean, as expected.
-- To validate later: duplicate purchase events could double-count revenue (compare purchase events with distinct transaction_id).

-- ============================================================
-- CHANNELS, PIECE 9B: rank the 4 known channels by revenue per user and by user conversion (Unknown left out), Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    user_pseudo_id,
    event_name,
    CASE
      WHEN traffic_source.medium IN ('<Other>', '(data deleted)') THEN 'Unknown'
      ELSE traffic_source.medium
    END AS medium,
    ecommerce.purchase_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
),

channels AS (
  SELECT
    medium,
    COUNT(DISTINCT user_pseudo_id)                                    AS users,
    COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS buyers,
    SUM(IF(event_name = 'purchase', revenue, NULL))                   AS total_revenue
  FROM events
  GROUP BY medium
)

SELECT
  medium,
  users,
  buyers,
  ROUND(total_revenue, 2)                                       AS total_revenue,
  ROUND(SAFE_DIVIDE(total_revenue, users), 2)                   AS revenue_per_user,
  ROUND(SAFE_DIVIDE(buyers, users) * 100, 2)                    AS user_conversion_pct,
  RANK() OVER (ORDER BY SAFE_DIVIDE(total_revenue, users) DESC) AS revenue_per_user_rank,
  RANK() OVER (ORDER BY SAFE_DIVIDE(buyers, users) DESC)        AS conversion_rank
FROM channels
WHERE medium != 'Unknown'
ORDER BY revenue_per_user_rank;
-- Bytes processed: about 126.58 MB. Result: 1 referral ($1.40 per user, 1.82% buy), 2 (none) ($0.94, 1.36%), 3 organic ($0.86, 1.18%), 4 cpc ($0.58, 0.98%).
-- Both rankings give the same order. Unknown is left out because WHERE runs before RANK().

-- ============================================================
-- TREND, PIECE 10: weekly sessions, purchase sessions and session conversion %, holiday weeks labelled, all 92 days
-- (all 92 days are fine here: this doesn't use add_to_cart, so the November tracking gap doesn't matter)
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK) AS week,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
),

weekly AS (
  SELECT
    week,
    COUNT(DISTINCT session_key)                                    AS sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL)) AS purchase_sessions
  FROM events
  GROUP BY week
)

SELECT
  week,
  CASE
    WHEN week = DATE '2020-11-22' THEN 'Black Friday'
    WHEN week = DATE '2020-11-29' THEN 'Cyber Monday'
    WHEN week = DATE '2020-12-20' THEN 'Christmas'
    ELSE ''
  END AS holiday,
  sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(purchase_sessions, sessions) * 100, 2) AS session_conversion_pct
FROM weekly
ORDER BY week;
-- Bytes processed: 990.06 MB. Result (week starts Sunday): sessions / purchase sessions / conversion
--   2020-11-01                25,453 / 231 / 0.91%
--   2020-11-08                22,465 / 349 / 1.55%
--   2020-11-15                25,441 / 368 / 1.45%
--   2020-11-22 Black Friday   27,216 / 494 / 1.82%
--   2020-11-29 Cyber Monday   31,023 / 599 / 1.93%
--   2020-12-06                38,369 / 749 / 1.95%   <- busiest week and best conversion
--   2020-12-13                33,833 / 594 / 1.76%
--   2020-12-20 Christmas      22,702 / 232 / 1.02%
--   2020-12-27                20,339 / 143 / 0.70%
--   2021-01-03                28,818 / 162 / 0.56%   <- lots of traffic, lowest conversion
--   2021-01-10                27,724 / 228 / 0.82%
--   2021-01-17                27,501 / 353 / 1.28%
--   2021-01-24                26,478 / 328 / 1.24%
--   2021-01-31 (1 day only)    2,849 /  18 / 0.63%   <- partial week, leave out of charts
-- Check: purchase sessions add up to 4,848 (= piece 4). Week of Nov 1 purchases (231) also match the daily numbers in piece 7B.

-- ============================================================
-- PRODUCTS, PIECE 11: per product, sessions that viewed it, sessions that bought it, and view -> purchase %, products with at least 500 view sessions, all 92 days
-- (all 92 days are fine: only view_item and purchase are used, not add_to_cart)
-- ============================================================
WITH events AS (
  SELECT
    e.event_name,
    item.item_name AS product,
    CONCAT(
      e.user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(e.event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
    UNNEST(e.items) AS item
  WHERE e.event_name IN ('view_item', 'purchase')
),

products AS (
  SELECT
    product,
    COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL)) AS view_sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL))  AS purchase_sessions
  FROM events
  GROUP BY product
)

SELECT
  product,
  view_sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(purchase_sessions, view_sessions) * 100, 2) AS view_to_purchase_pct
FROM products
WHERE view_sessions >= 500
ORDER BY view_sessions DESC;
-- Bytes processed: 1.03 GB. Result: 297 products. Top 8 by view sessions:
--   Super G Unisex Joggers                18,243 viewed / 227 bought / 1.24%
--   Google Navy Speckled Tee              17,591 / 133 / 0.76%
--   Google Zip Hoodie F/C                 17,159 / 225 / 1.31%
--   YouTube Icon Tee Grey                 14,205 /  59 / 0.42%
--   Google Campus Bike Eco Tee N...       14,179 /  41 / 0.29%
--   Google Land & Sea French Terry...     12,123 /  28 / 0.23%
--   Google Land & Sea Cotton Cap          12,060 / 109 / 0.90%
--   Google Women's Striped L/S            11,837 /   0 / 0.00%   <- needs checking
-- DO NOT REPORT view_sessions or view_to_purchase_pct from this query: see the items-per-view_item check in 04_validation.sql.
-- DATA FLAGS: (1) one product with 18,243 view sessions out of 77,020 total looks very high, so check how many items a view_item event carries;
--             (2) Women's Striped L/S has 0 purchases, check item names/ids before calling it a finding.

-- ============================================================
-- PRODUCTS, PIECE 12A: units sold, revenue and share of revenue by product category, purchase items only, Nov 26, 2020 to Jan 31, 2021
-- (purchase item lists are reliable; view_item and add_to_cart item lists are not, see 04_validation.sql)
-- ============================================================
WITH items AS (
  SELECT
    item.item_category       AS category,
    item.quantity            AS units,
    item.item_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
    UNNEST(e.items) AS item
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND e.event_name = 'purchase'
),

categories AS (
  SELECT
    category,
    SUM(units)   AS units_sold,
    SUM(revenue) AS total_revenue
  FROM items
  GROUP BY category
)

SELECT
  category,
  units_sold,
  ROUND(total_revenue, 2)                                                AS total_revenue,
  ROUND(SAFE_DIVIDE(total_revenue, SUM(total_revenue) OVER ()) * 100, 1) AS pct_of_revenue
FROM categories
ORDER BY total_revenue DESC;
-- Result: 22 categories, 15,574 units, $250,732. Top: Apparel 3,601 units / $113,551 / 45.3%,
--   then New 7.5%, Bags 7.4%, Campus Collection 5.5%, Shop by Brand 5.1%, Accessories 5.0%, Uncategorized Items 4.6%, Drinkware 4.3%.
--   Blank category 2.3% ($5,797); '(not set)' row has NULL units and revenue.
-- Check: $250,732 item revenue vs $250,844 order revenue in piece 9A (same window), only $112 apart (0.04%). Item-level and order-level revenue agree.
-- Note: the category field mixes product types (Apparel, Bags, Drinkware) with collections (New, Clearance, Campus Collection, Shop by Brand).

-- ============================================================
-- PRODUCTS, PIECE 12B: top 10 products by revenue, with share of ALL product revenue, purchase items only, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH items AS (
  SELECT
    item.item_name           AS product,
    item.quantity            AS units,
    item.item_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
    UNNEST(e.items) AS item
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
    AND e.event_name = 'purchase'
),

products AS (
  SELECT
    product,
    SUM(units)   AS units_sold,
    SUM(revenue) AS total_revenue
  FROM items
  GROUP BY product
)

SELECT
  product,
  units_sold,
  ROUND(total_revenue, 2)                                                AS total_revenue,
  ROUND(SAFE_DIVIDE(total_revenue, SUM(total_revenue) OVER ()) * 100, 1) AS pct_of_revenue
FROM products
ORDER BY total_revenue DESC
LIMIT 10;
-- Bytes processed: 125.36 MB. Result (units / revenue / share of all revenue):
--   Google Zip Hoodie F/C            162 / $8,136 / 3.2%
--   Google Crewneck Sweatshirt N...  173 / $7,920 / 3.2%
--   Super G Unisex Joggers           210 / $6,520 / 2.6%
--   Google Men's Tech Fleece Grey     84 / $6,181 / 2.5%
--   Google Crewneck Sweatshirt Gr... 123 / $5,665 / 2.3%
--   Google Badge Heavyweight Pull... 112 / $5,422 / 2.2%
--   Google Black Cloud Zip Hoodie     83 / $4,681 / 1.9%
--   Google Canteen Bottle Black      225 / $4,442 / 1.8%   <- most units, only non-clothing item
--   Android Iconic Crewneck Sweat...  92 / $4,213 / 1.7%
--   Google Men's Puff Jacket Black    44 / $4,140 / 1.7%
-- Top 10 = $57,320 = 22.9% of all product revenue. SUM() OVER () runs before LIMIT, so shares are of ALL products.
-- (Some names are cut off in the console; full names come from the CSV export.)

-- ============================================================
-- BONUS, PIECE 13: new vs returning visits (ga_session_number = 1 vs > 1): sessions, purchase sessions, conversion % and share of revenue, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id, '-',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key,
    (
      SELECT value.int_value
      FROM UNNEST(event_params)
      WHERE key = 'ga_session_number'
    ) AS session_number,
    ecommerce.purchase_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
),

visits AS (
  SELECT
    CASE
      WHEN session_number = 1 THEN 'New'
      WHEN session_number > 1 THEN 'Returning'
      ELSE 'Unknown'
    END AS visit_type,
    COUNT(DISTINCT session_key)                                    AS sessions,
    COUNT(DISTINCT IF(event_name = 'purchase', session_key, NULL)) AS purchase_sessions,
    SUM(IF(event_name = 'purchase', revenue, NULL))                AS total_revenue
  FROM events
  GROUP BY visit_type
)

SELECT
  visit_type,
  sessions,
  purchase_sessions,
  ROUND(SAFE_DIVIDE(purchase_sessions, sessions) * 100, 2)               AS session_conversion_pct,
  ROUND(total_revenue, 2)                                                AS total_revenue,
  ROUND(SAFE_DIVIDE(total_revenue, SUM(total_revenue) OVER ()) * 100, 1) AS pct_of_revenue
FROM visits
ORDER BY visit_type;
-- Bytes processed: 678.66 MB. Result:
--   New        201,927 sessions / 1,348 purchase sessions / 0.67% / $82,760  / 33.0% of revenue
--   Returning   69,191 sessions / 2,278 purchase sessions / 3.29% / $168,084 / 67.0% of revenue
-- Check: purchase sessions add up to 3,626 (= piece 4 clean) and revenue to $250,844 (= piece 9A), both exact. No Unknown row.
-- Finding: returning visits are 25.5% of sessions but 67.0% of revenue, and convert about 5 times as often (3.29% vs 0.67%).

