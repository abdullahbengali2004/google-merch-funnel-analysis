-- 04_validation.sql
-- Google Merch Store funnel analysis
-- Dataset: bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*

-- ============================================================
-- CHECK: how many products are attached to each view_item event (validates products piece 11), all 92 days
-- ============================================================
SELECT
  ARRAY_LENGTH(items) AS items_in_event,
  COUNT(*)            AS events
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE event_name = 'view_item'
GROUP BY items_in_event
ORDER BY items_in_event;
-- Bytes processed: 999.86 MB (the items column is big too, so this was NOT cheap). Result: 386,068 view_item events:
--   0 items: 144,192 (37.3%) | exactly 1 item: 8,726 (2.3%) | 2 to 11 items: 13,517 (3.5%) | exactly 12 items: 219,633 (56.9%)
-- Conclusion: most view_item events carry a list of 12 products (looks like a product grid), not one product page.
-- So product "view sessions" in piece 11 are heavily inflated and must NOT be reported as product page views.
-- The overall funnel is NOT affected: it counts view_item events by event_name only and never reads items.

-- ============================================================
-- CHECK: how many products are attached to each add_to_cart and purchase event, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
SELECT
  event_name,
  ARRAY_LENGTH(items) AS items_in_event,
  COUNT(*)            AS events
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
  AND event_name IN ('add_to_cart', 'purchase')
GROUP BY event_name, items_in_event
ORDER BY event_name, items_in_event;
-- Bytes processed: 782 MB. Result:
--   add_to_cart: 56,799 events. 12 items: 51,718 (91.1%). Exactly 1 item: 1,608 (2.8%). No empty lists.
--   purchase:     4,062 events. 1 item: 1,712 (42.1%), then steadily fewer as basket size grows (largest 30). No empty lists, no spike at 12.
-- Conclusion: add_to_cart item lists have the same 12-product problem as view_item, so product-level cart numbers are NOT usable.
-- Purchase item lists look like real baskets and ARE usable.
-- Also: 4,062 purchase events vs 3,626 purchase sessions (piece 4 clean). Some sessions have 2+ purchase events: check transaction_id for duplicates before reporting revenue.

-- ============================================================
-- CHECK 1: duplicate orders. Purchase events vs distinct transaction IDs, plus missing/hidden IDs, Nov 26, 2020 to Jan 31, 2021
-- ============================================================
SELECT
  COUNT(*)                                        AS purchase_events,
  COUNT(DISTINCT ecommerce.transaction_id)        AS distinct_order_ids,
  COUNTIF(ecommerce.transaction_id = '(not set)') AS not_set_ids,
  COUNTIF(ecommerce.transaction_id IS NULL)       AS null_ids
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
  AND event_name = 'purchase';
-- Result: 4,062 purchase events | 3,597 distinct IDs (includes '(not set)' as one value) | 416 '(not set)' | 0 NULL.
--   Events with a real ID: 4,062 - 416 = 3,646. Real distinct IDs: 3,596. So 50 events repeat an order ID already seen (1.4% of events with a real ID, 1.2% of all purchase events).
--   416 events (10.2%) have a hidden ID and can't be checked.
-- Conclusion: duplicates are small. Revenue and units are slightly overstated, probably by around 1% (not measured exactly). Kept as-is and noted as a limitation.

-- ============================================================
-- CHECK 2: events with no ga_session_id (they would get a NULL session key and drop out of every session count), Nov 26, 2020 to Jan 31, 2021
-- ============================================================
WITH events AS (
  SELECT
    (
      SELECT value.int_value
      FROM UNNEST(event_params)
      WHERE key = 'ga_session_id'
    ) AS ga_session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
)

SELECT
  COUNT(*)                                                              AS all_events,
  COUNTIF(ga_session_id IS NULL)                                        AS missing_session_id,
  ROUND(SAFE_DIVIDE(COUNTIF(ga_session_id IS NULL), COUNT(*)) * 100, 2) AS missing_pct
FROM events;
-- Bytes processed: 579.45 MB. Result: 3,089,233 events, 0 missing a session ID (0.0%).
-- Conclusion: no events drop out of the session counts in the clean window. (Nov 1-25 not checked by this query.)

-- ============================================================
-- CHECK 3: of the sessions with a purchase, how many had NO view_item / add_to_cart / begin_checkout in the same session, Nov 26, 2020 to Jan 31, 2021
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

sessions AS (
  SELECT
    session_key,
    LOGICAL_OR(event_name = 'view_item')      AS viewed,
    LOGICAL_OR(event_name = 'add_to_cart')    AS carted,
    LOGICAL_OR(event_name = 'begin_checkout') AS checked_out,
    LOGICAL_OR(event_name = 'purchase')       AS purchased
  FROM events
  WHERE session_key IS NOT NULL
  GROUP BY session_key
)

SELECT
  COUNT(*)                                                        AS purchase_sessions,
  COUNTIF(NOT viewed)                                             AS no_view,
  COUNTIF(NOT carted)                                             AS no_cart,
  COUNTIF(NOT checked_out)                                        AS no_checkout,
  ROUND(SAFE_DIVIDE(COUNTIF(NOT viewed), COUNT(*)) * 100, 1)      AS no_view_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(NOT carted), COUNT(*)) * 100, 1)      AS no_cart_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(NOT checked_out), COUNT(*)) * 100, 1) AS no_checkout_pct
FROM sessions
WHERE purchased;
-- Bytes processed: 678.63 MB. Result: 3,626 purchase sessions (= piece 4 clean).
--   No view_item: 126 (3.5%) | No add_to_cart: 874 (24.1%) | No begin_checkout: 1 (0.0%)
-- Conclusion: checkout -> purchase is effectively a strict step. But about 1 in 4 buyers had no add_to_cart in the same session
-- (carted in an earlier visit, a path that skips the cart, or carts not recorded). So the funnel is a step-ratio funnel:
-- view -> cart is probably a LOWER bound and cart -> checkout an UPPER bound. View -> cart is still the biggest drop.

