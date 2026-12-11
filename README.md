# Google Merchandise Store: Where Are We Losing Customers?

**[View the interactive dashboard on Tableau Public](https://public.tableau.com/app/profile/abdullah.bengali/viz/GoogleMerchStoreWhereAreWeLosingCustomers/WhereAreWeLosingCustomers)**

![Dashboard screenshot](images/dashboard.png)

## Summary

I used SQL in BigQuery to analyze real, anonymized Google Analytics 4 (GA4) data from the Google Merchandise Store, over 3 million website events in the main 67-day window. The goal was to find where shoppers drop out of the purchase funnel and which channels bring real buyers. Two findings stood out: **nearly 3 in 4 product-viewing sessions never add to cart**, and **returning visitors are only 25.5% of sessions but bring 67% of revenue.**

**Recommendations**
1. **Fix the product page first.** Only 26.3% of product-viewing sessions add to cart, the biggest drop in the funnel. The rate is about the same on every device and in every large country, so the problem is likely the shopping experience itself, not a technical bug in one place.
2. **Bring visitors back.** Returning visits convert at almost 5 times the rate of new visits (3.29% vs 0.67%). Email sign-ups, follow-ups and product reminders could grow repeat visits and revenue.
3. **Re-check channel spending.** Referral traffic brings $1.40 in revenue per user vs $0.58 for paid search. Ad costs should be checked before moving any budget, since this dataset has none.

## Business question

1. Where are customers dropping out of the purchase funnel?
2. Which channels bring visitors who actually buy?

To answer these, I looked at the funnel, channels, devices, countries, the holiday season and product sales.

## Data

The public GA4 sample ecommerce dataset in BigQuery (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`): anonymized event data from the Google Merchandise Store, Nov 1, 2020 to Jan 31, 2021, split into 92 daily tables. I chose it because its nested fields, tracking gaps and hidden values are the same problems analysts face with real web analytics data.

## Method and key decisions

- **Sessions:** a session is `user_pseudo_id` + `ga_session_id`, pulled out of the nested `event_params` field with `UNNEST`.
- **Analysis window:** the funnel uses Nov 26, 2020 to Jan 31, 2021 (67 days). Add to cart events were missing on 23 of the first 25 days of November, which made the funnel counts impossible (more checkouts than carts). The clean window still includes Black Friday and Cyber Monday.
- **Hidden channels:** the channel was hidden for 21.2% of product-viewing sessions. These sessions bought at 7.6% vs the 6.5% average, so removing them would bias the results. I kept them in totals as "Unknown" but left them out of channel rankings and recommendations.
- **Funnel rates:** each step is divided by the step before it. 24.1% of purchasing sessions had no add to cart event, so the rates are approximate, not exact customer paths.
- **Products:** I used purchase data only. Most product view and add to cart events list 12 products at once, so they can't show interest in one product.
- **Rates, not traffic:** channels are compared on conversion rate and revenue per user, not visitor counts.
- **Query cost:** filtering daily tables with `_TABLE_SUFFIX` kept every query under 1 GB.

More detail on each decision: [METHOD_NOTES.md](METHOD_NOTES.md).

## Findings

**1. The biggest drop is between viewing a product and adding to cart.**

| Funnel step | Sessions | Kept from previous step |
|---|---|---|
| Product view | 55,502 | |
| Add to cart | 14,578 | 26.3% |
| Begin checkout | 7,433 | 51.0% |
| Purchase | 3,626 | 48.8% |

Overall, 6.5% of product-viewing sessions ended in a purchase.

**2. Strength: the funnel works the same on every device and in every large country.** Mobile converts slightly better than desktop (6.8% vs 6.3%), and the 6 largest countries range from 6.2% to 7.7%. View to cart sits at about 25 to 27% everywhere. So the drop isn't caused by one device or market. Things like product presentation, pricing or shipping information are worth looking at.

**3. Returning visitors bring most of the revenue.**

| | New visitors | Returning visitors |
|---|---|---|
| Share of sessions | 74.5% | 25.5% |
| Purchase conversion | 0.67% | 3.29% |
| Revenue | $82,760 | $168,084 |
| Share of revenue | 33.0% | 67.0% |

Returning visits were about 4.9 times more likely to end in a purchase.

**4. Channels differ a lot in value per visitor.** Referral brings $1.40 per user (1.82% buy), organic search $0.86, and paid search $0.58 (0.98% buy). Organic search still brings the most revenue overall ($74,288 from 86,295 users) because of its reach. Traffic alone doesn't show which channel is worth more.

**5. Strength: holiday traffic came with more buying, not just browsing.** From Black Friday week to mid-December, both traffic and conversion went up. The week of Dec 6 was best on both (38,369 sessions, 1.95% conversion). After the holidays, the week of Jan 3 still had 28,818 sessions but the lowest conversion (0.56%), so there is traffic in early January that isn't turning into sales.

**6. Apparel leads, but sales are spread out.** Apparel brings 45.3% of revenue, and no other category passes 8%. 9 of the top 10 products are clothing, but the top 10 together are only 22.9% of revenue.

## What to test next

| Test | Change | Measure |
|---|---|---|
| Add to cart button | A bigger button that stays on screen vs the current design | View to cart rate |
| Product info | Show shipping costs and sizing on product pages | View to cart rate |
| Re-engagement | Email sign-up offer for first-time visitors | 30-day return rate, revenue per user |
| Post-holiday offer | New Year promotion vs no promotion | Conversion rate, revenue per session |

## Limitations

- **One store, three months (2020 to 2021).** The results show the method, not today's trends.
- **Hidden values.** About 1 in 4 purchases have a hidden channel, so channel comparisons are incomplete.
- **First-touch channel.** It shows how a user first found the store, not what brought them back for each visit.
- **No cost data.** Revenue per user is not return on ad spend.
- **Tracking gaps.** Missing add to cart events, about 1% duplicated purchase events and about 10% missing order IDs add some uncertainty. Product list events also make it impossible to find products that get lots of interest but few sales.
- **Patterns, not causes.** This analysis shows patterns, not cause and effect. The A/B tests above would be needed to confirm the recommendations.

## Files

| File | What it is |
|---|---|
| `sql/03_analysis.sql` | All analysis queries, with results noted under each |
| `sql/04_validation.sql` | Data quality checks |
| `data/results/` | The 9 CSVs that feed the dashboard |
| `METHOD_NOTES.md` | Full reasoning for each key decision |
| `DASHBOARD_PLAN.md` | Dashboard layout and design rules |

## Tools

SQL, Google BigQuery, Tableau Public
