# Learning Log

Short notes on new things I learned, in my own words where possible. 2 to 3 lines each.

| Date | Step | Concept | What it means |
|------|------|---------|---------------|
| 2026-12-02 | 0 | STRUCT vs ARRAY (nested fields) | `device` is a STRUCT: one bundle of fields per row, read it with a dot (`device.category`). `event_params` is an ARRAY of STRUCTs: a list of key/value notes per row, so I have to UNNEST it and pick the key I want (like `ga_session_id`). |
| 2026-12-02 | 0 | Free console tabs | Schema, Details and Preview on a table cost nothing because they do not run a query. Use Preview instead of `SELECT *` to look at data. |
| 2026-12-03 | Funnel | CTE (`WITH`) | A CTE lets me build a cleaned-up table first, then query it, so the session ID can be used after it's created. |
| 2026-12-03 | Funnel | Counting sessions | `COUNT(DISTINCT CONCAT(user, '-', CAST(session AS STRING)))` counts unique visits instead of events. The session ID is a number, so it has to be turned into text before joining it to the user ID. The `'-'` stops two different pairs from making the same text. |
| 2026-12-03 | Funnel | Conditional count (pivot) | `COUNT(DISTINCT IF(condition, key, NULL))` counts unique sessions for one step at a time, so all 4 steps fit side by side in one row and I can divide them. |
| 2026-12-03 | Funnel | `SAFE_DIVIDE` and `ROUND` | `SAFE_DIVIDE` returns NULL instead of an error if the bottom number is 0. `ROUND(x, 1)` keeps one decimal place. |
| 2026-12-03 | Funnel | Adding a split | To split the funnel, carry the column through the first CTE (`device.category`, read with a dot), `GROUP BY` it in the funnel CTE, and show it in the final SELECT. A column can only be used in a later block if an earlier block passed it along. |
| 2026-12-03 | Funnel | Checking a split | The groups should add back up to the unsplit totals. If they don't, rows are being lost or counted twice. |
| 2026-12-03 | Funnel | `CASE WHEN` | SQL's "if this, then that". `CASE WHEN medium IN ('<Other>', '(data deleted)') THEN 'Unknown' ELSE medium END` relabels the hidden values as one group and keeps everything else the same. |
| 2026-12-03 | Funnel | Text date to real date | `event_date` is text like '20201201'. `PARSE_DATE('%Y%m%d', event_date)` turns it into a real date, and `FORMAT_DATE('%Y-%m', ...)` turns that into a month label like '2020-12'. |
| 2026-12-03 | Funnel | Splits catch data problems | A funnel step can't be bigger than the step before it. When November showed more checkouts than carts (208%), that meant a tracking problem, not real behaviour. Splitting by time is a good way to find these. |
| 2026-12-04 | Funnel | Minimum group size | Small groups give fake-looking rates (3 views and 1 purchase = 33%). I kept only countries with at least 1,000 view sessions, a rule instead of an arbitrary top 10. |
| 2026-12-04 | Funnel | Filtering after counting | `WHERE view_sessions >= 1000` on the funnel CTE filters whole countries, because the counting already happened in the CTE. Inside one query the same thing is done with `HAVING`. |
| 2026-12-04 | Channels | Revenue per user | Total revenue divided by ALL users from a channel, buyers and non-buyers. It shows which channel brings the most valuable people, not just the most people. |
| 2026-12-04 | Channels | `event_params` is the expensive column | Leaving out the UNNEST of `event_params` cut the bytes from about 700 MB to 127 MB. The nested list is most of the table's size. |
| 2026-12-04 | Channels | `RANK()` window function | `RANK() OVER (ORDER BY x DESC)` gives each row its position (1 = highest) by looking at all rows together. WHERE runs before RANK, so filtering out Unknown first means the ranks run 1 to 4 with no gap. |
| 2026-12-04 | Trend | Weekly grouping | `DATE_TRUNC(date, WEEK)` turns every date into the Sunday that starts its week, so I can group by week. To compare with a fixed date, write `DATE '2020-11-22'`. |
| 2026-12-04 | Trend | Partial periods | The last week (Jan 31) only had 1 day of data, so its numbers look tiny. Partial weeks or months should be left out of trend charts or clearly labelled. |
| 2026-12-04 | Products | Share of total with `SUM() OVER ()` | `SUM(x) OVER ()` puts the grand total of the whole column on every row, so `x / SUM(x) OVER ()` gives each row's share of the total, without a second query. |
| 2026-12-04 | Products | UNNEST in FROM | `FROM table AS e, UNNEST(e.items) AS item` turns one purchase with 3 products into 3 rows, one per product. Here multiplying rows is the point, unlike `event_params` where I only wanted one value. |
| 2026-12-04 | Products | Window functions run before LIMIT | `SUM(x) OVER ()` is worked out on all rows first, and LIMIT only cuts the output afterwards. So the top 10 shares are of ALL revenue and add up to well under 100%. |
| 2026-12-04 | Validation | `COUNTIF` and duplicates | `COUNTIF(condition)` counts rows where something is true. Comparing `COUNT(*)` with `COUNT(DISTINCT id)` shows duplicates: if they differ, some IDs appear more than once. Watch for placeholder IDs like '(not set)' that `DISTINCT` counts as one value. |
| 2026-12-04 | Validation | `LOGICAL_OR` session flags | `LOGICAL_OR(event_name = 'purchase')` with `GROUP BY session_key` gives one row per session with TRUE/FALSE for "did this happen at least once". Then `COUNTIF(NOT carted)` counts sessions that skipped a step. |
| 2026-12-04 | Validation | Step-ratio vs strict funnel | My funnel divides session counts at each step. It doesn't follow the same sessions through every step. 24% of buyers had no add to cart in that session, so the cart rates are approximate. |
