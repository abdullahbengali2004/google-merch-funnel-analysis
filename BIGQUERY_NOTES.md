# BigQuery Cheat Sheet

The patterns I used most in this project, to review before interviews. The examples are short versions of my real queries in `sql/03_analysis.sql`.

## 1. Query only the days you need (`_TABLE_SUFFIX`)

The data is one table per day (`events_20201126`, `events_20201127`...). The `*` reads them all, and `_TABLE_SUFFIX` picks which days.

```sql
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210131'
```

**Why it matters:** BigQuery charges by bytes read. This filter skips whole tables, so it cuts cost. A normal `WHERE` on a column doesn't.

## 2. Bytes depend on columns, not rows

- Check the bytes estimate (top right of the editor) before running.
- Never `SELECT *`. Pick only the columns you need.
- `event_params` and `items` are the heavy columns. Dropping `event_params` took one query from about 700 MB to 127 MB.
- Use the Preview tab to look at data for free.

## 3. Nested fields: STRUCT vs ARRAY

- **STRUCT** (one bundle per row): read it with a dot, e.g. `device.category`, `geo.country`, `traffic_source.medium`.
- **ARRAY** (a list per row): you have to `UNNEST` it.

**Pull one value out of `event_params`** (gives one value per row):
```sql
(SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS session_id
```

**Turn a list into rows** (one row per product in a purchase):
```sql
FROM events AS e, UNNEST(e.items) AS item
```

## 4. Build a session ID

```sql
CONCAT(user_pseudo_id, '-', CAST(session_id AS STRING)) AS session_key
```
A session is user + session number. The ID is a number, so it is cast to text first.

## 5. Funnel in one row (conditional count)

```sql
COUNT(DISTINCT IF(event_name = 'view_item', session_key, NULL)) AS view_sessions,
COUNT(DISTINCT IF(event_name = 'add_to_cart', session_key, NULL)) AS cart_sessions
```
Each step becomes its own column, so I can divide them.

## 6. Safe rates

```sql
ROUND(SAFE_DIVIDE(cart_sessions, view_sessions) * 100, 1) AS view_to_cart_pct
```
`SAFE_DIVIDE(top, bottom)` returns NULL instead of an error when dividing by 0. **The step you reached goes on top, where you started goes on the bottom.** A rate over 100% means something is upside down or broken.

## 7. CTEs (`WITH`)

```sql
WITH events AS (...),   -- step 1: pull and clean the columns
funnel AS (...)         -- step 2: count from step 1
SELECT ... FROM funnel  -- step 3: calculate rates
```
Build one block at a time and check each one. A column can only be used later if an earlier block passed it along.

## 8. Relabel values (`CASE WHEN`)

```sql
CASE WHEN traffic_source.medium IN ('<Other>', '(data deleted)') THEN 'Unknown'
     ELSE traffic_source.medium END AS medium
```

## 9. Dates

```sql
PARSE_DATE('%Y%m%d', event_date)             -- '20201201' text -> real date
FORMAT_DATE('%Y-%m', date)                   -- date -> '2020-12'
DATE_TRUNC(date, WEEK)                       -- date -> the Sunday starting its week
WHEN week = DATE '2020-11-22' THEN 'Black Friday'
```

## 10. Window functions

```sql
RANK() OVER (ORDER BY revenue_per_user DESC)          -- position, 1 = highest
total_revenue / SUM(total_revenue) OVER ()            -- share of the grand total
```
- `WHERE` runs before `RANK()`, so filtered rows don't take a rank.
- Window functions run before `LIMIT`, so a top 10's shares are of ALL rows.

## 11. Validation patterns

```sql
COUNT(*) - COUNT(DISTINCT transaction_id)    -- duplicates if > 0
COUNTIF(session_id IS NULL)                   -- count rows where something is true
LOGICAL_OR(event_name = 'purchase')           -- per session: did it happen at least once?
```
Always check that splits add back up to the total.

## 12. Save results (not used in this project, good to know)

```sql
CREATE OR REPLACE TABLE my_dataset.funnel_overall AS
SELECT ...
```
Or export from the results panel: Save results → CSV.

## My top lessons

1. **`_TABLE_SUFFIX` cuts cost, column filters don't.** I once guessed a one-month query would cost more. It cost less, because fewer tables were opened.
2. **Top of the fraction = the step you reached.** My `SAFE_DIVIDE` was upside down once and gave rates far over 100%.
3. **Impossible numbers mean broken data, not real behaviour.** More checkouts than carts in November led to finding 23 days of missing tracking.
4. **Check what an event actually contains before using it.** Product view events mostly listed 12 products, so "views per product" would have been wrong.
5. **Splits must add up to the total.** It's the fastest way to catch rows lost or counted twice.
