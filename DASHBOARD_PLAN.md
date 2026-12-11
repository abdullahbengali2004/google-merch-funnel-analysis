# Dashboard Plan: Google Merch Store Funnel (Tableau Public)

One page, built in Tableau Public from the 9 CSVs in `data/results/`. The layout and text style follow my reference doc "Dashboard Patterns from Tableau Public Business Dashboards": a layered header, a row of KPI cards that each carry a comparison, charts in their own cards under small section headers, and chart subtitles that state the finding in a full sentence.

Every number below comes from a query in `sql/03_analysis.sql`. Numbers marked *(calc)* are simple arithmetic on query results.

**Size:** Fixed, 1200 px wide x about 1800 px tall (portrait, scrolls on Tableau Public). Background white, each chart on a very light grey card (#F7F7F7) with white space between.

---

## Layout at a glance

```
+--------------------------------------------------------------------+
| HEADER: label / title / scope line / headline sentence             |
+----------------+----------------+----------------+-----------------+
| KPI 1          | KPI 2          | KPI 3          | KPI 4           |
| Sessions       | Conversion     | Revenue        | Revenue / user  |
+----------------+----------------+----------------+-----------------+
| WHERE WE LOSE CUSTOMERS                                            |
| [ HERO: Funnel, 4 bars, drop % between steps ]  | [New vs         |
|                       (2/3 width)               |  returning]     |
+-------------------------------------------------+------------------+
| WHICH CHANNELS BRING BUYERS                                        |
| [ Revenue per user by channel, sorted bars, avg line ]             |
+--------------------------------------------------------------------+
| WHEN PEOPLE BUY                                                    |
| [ Weekly sessions (bars) + conversion (line), holiday weeks marked]|
+---------------------------------+----------------------------------+
| DOES THE FUNNEL BREAK ANYWHERE? | WHAT SELLS                       |
| [ Conversion by device + country| [ Revenue by category, top 8 ]   |
|   dot plot, store avg line ]    | [ Top 10 products ]              |
+---------------------------------+----------------------------------+
| DATA NOTES (small text) + source link                              |
+--------------------------------------------------------------------+
```

The funnel is the one focal point: it's the biggest chart and the only one in the accent colour by default.

---

## 1. Header (text objects)

| Layer | Text |
|---|---|
| Small all-caps label | GOOGLE MERCHANDISE STORE · MARKETING FUNNEL REVIEW |
| Title | Where are we losing customers, and which channels bring buyers? |
| Scope line | GA4 sample ecommerce data · Nov 26, 2020 to Jan 31, 2021 (67 days) · 271,118 sessions |
| Headline sentence (key numbers bold) | **3 in 4** product viewers never add to cart, and returning visitors bring **67%** of revenue. |

---

## 2. KPI cards (one row of 4)

Labels written as plain questions, like the Control Room dashboard. Big number, small comparison line under it.

| Card label | Big number | Comparison line | Source |
|---|---|---|---|
| How many visits? | **271,118** sessions | 25.5% were returning visits *(calc)* | `new_vs_returning.csv` |
| How many viewers bought? | **6.5%** | of product-viewing sessions ended in a purchase (3,626 of 55,502) | `funnel_overall.csv` |
| How much did we sell? | **$250,844** | 67.0% came from returning visits | `channel_revenue.csv`, `new_vs_returning.csv` |
| What is a visitor worth? | **$1.01** per user *(calc: $250,844 / 247,786 users)* | Referral $1.40 · Paid search $0.58 | `channel_revenue.csv` |

**Tableau tip:** build each card as its own sheet with the number as Text, big font (28 to 32 pt), the label above in small caps grey, the comparison line below in 10 pt grey. Or type the KPIs as text objects, since they don't change with filters.

---

## 3. Hero: the funnel (section header: WHERE WE LOSE CUSTOMERS)

**Title:** Purchase funnel, product view to purchase
**Subtitle (the finding):** 3 in 4 product-viewing sessions never add to cart. After that, about half drop out at each step.

| Step | Sessions | Kept from previous step |
|---|---|---|
| Viewed a product | 55,502 | |
| Added to cart | 14,578 | 26.3% |
| Started checkout | 7,433 | 51.0% |
| Purchased | 3,626 | 48.8% |

**Chart:** horizontal bars, one per step, top to bottom in funnel order, bars starting at 0. Label each bar with the session count, and put the "kept %" between bars as a small label (or in a column on the right).
**Colour:** all 4 bars in the accent colour (dark blue #1F4E79). Make the **view to cart** drop label bold, since it's the biggest leak.
**Small note under the chart (grey, 9 pt):** Rates divide each step by the one before. 24% of buyers had no add to cart in the same visit, so the cart rates are approximate.

**Tableau steps:**
1. Connect to `funnel_overall.csv`. In the Data Source tab, select the 4 `*_sessions` columns, right-click, **Pivot**. Rename "Pivot Field Names" to `Step` and "Pivot Field Values" to `Sessions`.
2. Rename the step values with Aliases (Viewed a product, Added to cart, Started checkout, Purchased) and sort them manually in funnel order.
3. `Step` on Rows, `SUM(Sessions)` on Columns, bar mark, label on.
4. For the % between steps, either type them as annotations or use a table calc: `SUM([Sessions]) / LOOKUP(SUM([Sessions]), -1)`.

### Side card: new vs returning visits
**Title:** Returning visitors
**Subtitle:** Returning visits are 1 in 4 sessions but 2 in 3 dollars, and they buy about 5 times as often (3.29% vs 0.67%).
**Chart:** two 100% stacked bars, "Share of sessions" (25.5% returning / 74.5% new) and "Share of revenue" (67.0% / 33.0%). Returning in the accent colour, new in light grey. Direct labels, no legend.
**Source:** `new_vs_returning.csv`. You'll need calculated fields for the shares, e.g. `SUM([Sessions]) / TOTAL(SUM([Sessions]))`.

---

## 4. Channels (section header: WHICH CHANNELS BRING BUYERS)

**Title:** Revenue per visitor by first channel
**Subtitle:** A referral visitor is worth $1.40, about 1.6 times an organic visitor ($0.86). Paid search brings the least per visitor ($0.58).
**Chart:** horizontal bars of `revenue_per_user`, sorted high to low, axis from $0. Reference line at the store average $1.01. Unknown at the bottom in grey, with the label "Unknown (hidden in sample)".
**Tooltip:** users, buyers, total revenue, user conversion %.
**Also show (as text labels to the right of each bar, or a small table under it):** user conversion % (referral 1.82%, direct 1.36%, organic 1.18%, paid 0.98%).
**Small note:** Channel = how the user FIRST found the store, not the channel of each visit. No ad cost data, so this shows value per visitor, not return on spend.
**Source:** `channel_revenue.csv`

**Aliases to set once (used everywhere):** `(none)` → Direct, `cpc` → Paid search, `organic` → Organic search, `referral` → Referral, `Unknown` → Unknown (hidden in sample).

---

## 5. Weekly trend (section header: WHEN PEOPLE BUY)

**Title:** Weekly visits and conversion, Nov 2020 to Jan 2021
**Subtitle:** Black Friday to mid-December brought more buyers, not just more visitors. Early January had plenty of visitors but the lowest conversion (0.56%).
**Chart:** dual axis. Bars = `sessions` (light grey), line = `session_conversion_pct` (accent colour). Both axes start at 0. Holiday weeks: colour those 3 bars a slightly darker grey and label them "Black Friday", "Cyber Monday", "Christmas" using the `holiday` column.
**Filter out** the week of 2021-01-31 (only 1 day of data).
**Small note:** Uses all 92 days. Conversion here = purchase sessions / all sessions, so it's lower than the funnel's 6.5% (which only counts sessions that viewed a product).
**Source:** `weekly_trend.csv`

---

## 6. Device and country (section header: DOES THE FUNNEL BREAK ANYWHERE?)

**Title:** View to purchase conversion by device and country
**Subtitle:** No device or large country breaks the funnel: every one converts between 6.2% and 7.7%, close to the store's 6.5%.
**Chart:** dot plot. One row per device (desktop, mobile, tablet) and per country (US, India, Canada, UK, France, Spain), x = `view_to_purchase_pct`, axis from 0% to 10%, reference line at 6.5%. Dots grey, no accent, because the point is that nothing stands out.
**Tooltip:** sessions at each step and the 3 step rates, so a curious viewer can see the whole funnel for that group.
**Small note:** Tablet (83 purchases), France (68) and Spain (77) are small groups. Only countries with at least 1,000 product-viewing sessions are shown.
**Sources:** `funnel_by_device.csv`, `funnel_by_country.csv` (two small sheets stacked in one card is easiest).

---

## 7. Products (section header: WHAT SELLS)

**Category chart**
**Title:** Revenue by product category
**Subtitle:** Apparel brings 45.3% of revenue. No other category passes 8%.
**Chart:** sorted horizontal bars of `pct_of_revenue`, top 8 categories, Apparel in the accent colour, the rest grey. Filter out the blank and `(not set)` rows (or group them as "No category").
**Source:** `top_categories.csv`

**Products chart**
**Title:** Top 10 products by revenue
**Subtitle:** 9 of the top 10 are winter clothing. Together they make only 22.9% of revenue, so sales are spread across many products.
**Chart:** numbered list or sorted bars with revenue labels. Canteen Bottle Black in a different shade, since it's the only non-clothing item and the most units sold (225).
**Source:** `top_products.csv`

---

## 8. Data notes (footer, small grey text)

- Data: Google Analytics 4 obfuscated sample ecommerce dataset (BigQuery public data). Some values are hidden for privacy.
- Funnel, channel, device, country, product and new vs returning numbers use Nov 26, 2020 to Jan 31, 2021. Add to cart wasn't recorded on most days from Nov 1 to 25, 2020.
- About 1 in 4 purchases come from users whose first channel is hidden ("Unknown").
- Product views and add to carts can't be measured per product in this sample (most events carry a list of 12 products), so the product charts use purchases only.
- About 1% of purchase events look like duplicates, so revenue may be slightly high.
- Analysis and SQL: [GitHub link once published].

---

## Colours

| Use | Colour | Hex |
|---|---|---|
| Accent (focus) | Dark blue | #1F4E79 |
| Context / everything else | Grey | #BFBFBF |
| Unknown channel | Light grey | #D9D9D9 |
| Text | Near black / mid grey | #222222 / #6B6B6B |

**Channel colours** (only if a chart needs channels in colour; the bar chart above can stay one colour): Organic search #0072B2, Direct #E69F00, Referral #009E73, Paid search #CC79A7, Unknown #D9D9D9. These come from the Okabe-Ito colour-blind-safe palette. Set them once in Tableau (Edit Colors on the `medium` field) so every sheet uses the same ones.

## Design checks before publishing

- [ ] The funnel is the biggest, most obvious chart
- [ ] Every bar and axis starts at 0 (no cut-off axes)
- [ ] No more than 5 lines on any chart (the weekly chart has 1)
- [ ] No pie charts (the only part-of-whole chart is the 2-part stacked bar)
- [ ] Same channel names and colours on every sheet
- [ ] Gridlines, borders and axis lines removed or very light; direct labels instead of legends where possible
- [ ] Every chart subtitle states its finding with a number
- [ ] Date range and data notes visible on the page
- [ ] Every number on the dashboard matches the README

## Filters

Decision (Dec 4, 2026): **no global filters.** My brief listed filters for channel, device, country and date, but the CSVs are already summed up separately (one file per view), so a single filter can't control every chart at once. Each chart already shows its own split, and the tooltips carry the detail. Adding filters would need one more table (one row per day x device x channel x country), which I can add later if a reviewer asks for it.
