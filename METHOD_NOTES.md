# Method notes: key decisions in detail

The README gives the short version. This file has the full reasoning behind each decision.


## Hidden traffic sources: kept as "Unknown", not removed

The dataset is a public sample that Google has partly hidden for privacy. For about 1 in 5 product viewing sessions, the user's first traffic medium shows as `<Other>` or `(data deleted)` instead of a real channel. I combined these into one group called **Unknown** and kept it in the analysis instead of deleting it.

**Why not just remove them?**

1. **They are a big share of the data.** Unknown users make up 21.2% of product viewing sessions (11,750 of 55,502) and 24.5% of purchases (889 of 3,626). Removing them would throw away about a quarter of all buyers.
2. **They don't behave like everyone else.** Unknown users convert at 7.6% versus 6.5% for the store overall. Across all 92 days, `(data deleted)` on its own converted at 12.3%. So the hidden values are not random gaps. If they were random, removing them would be harmless. Because they aren't, removing them would bias the results.
3. **It would change the headline numbers.** Without them, overall conversion would drop from 6.5% to about 6.3% (2,737 of 43,752, worked out from the same query). The store would look worse than it really is, and the channel totals would no longer add up to the main funnel.
4. **The real channels could be hiding in there.** Unknown users really came from organic, paid, referral or direct traffic. We just can't see which. Leaving them out would make each channel look like it brings fewer buyers than it actually does.

**How I handle it:** Unknown appears in tables and totals so every number adds up, but I don't rank it or base any recommendation on it. The channel comparisons only use the four channels we can see, and the limitations section says that about 1 in 4 purchases come from a channel we can't identify.

Source: `sql/03_analysis.sql`, funnel piece 6B clean (Nov 26, 2020 to Jan 31, 2021). The 12.3% figure is from funnel piece 6 (all 92 days).

## Date window: Nov 26, 2020 to Jan 31, 2021

The `add_to_cart` event is missing on most days from Nov 1 to Nov 25, 2020, while checkouts and purchases were recorded every day. That made November show more checkouts than carts, which is impossible. I checked every day and found 23 broken days, all between Nov 1 and Nov 25. So every funnel number uses the 67 clean days from Nov 26 onward. This still includes Black Friday (Nov 27) and Cyber Monday (Nov 30).

Source: `sql/03_analysis.sql`, funnel pieces 7, 7B and 7C.

## Funnel rates are step ratios

Each funnel step counts sessions that had that event, and each rate divides one step by the one before. It doesn't track the exact same sessions through every step. I checked how much this matters: of 3,626 sessions with a purchase, 24.1% had no add to cart in the same session (3.5% had no product view, and only 1 had no checkout). So the view to cart rate is probably a bit too low and the cart to checkout rate a bit too high. The checkout to purchase rate is reliable. View to cart is still the biggest drop either way.

Source: `sql/04_validation.sql`, check 3.
