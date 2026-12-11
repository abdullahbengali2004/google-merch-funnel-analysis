# Mistakes Log

Every mistake I made while writing the SQL, what went wrong, and what I learned.

| Date | Step | What I wrote | What went wrong | Fix | Lesson (one line) |
|------|------|--------------|-----------------|-----|-------------------|
| 2026-12-03 | Funnel piece 7b | Predicted a November-only query (`_TABLE_SUFFIX BETWEEN '20201101' AND '20201130'`) would cost MORE bytes than the all-days query | Wrong prediction about cost | It costs LESS: the filter means BigQuery only opens the 30 November tables instead of all 92 | `_TABLE_SUFFIX` filters cut bytes because fewer tables are read; normal WHERE filters on columns don't. |
| 2026-12-04 | Products piece 11 | `SAFE_DIVIDE(view_sessions, purchase_sessions)` | Logic error / wrong result: the fraction was upside down, so rates came out far above 100% | `SAFE_DIVIDE(purchase_sessions, view_sessions)` | In `SAFE_DIVIDE(a, b)`, a is the top (the step you reached) and b is the bottom (where you started). A rate over 100% is a red flag. |

## Patterns and practice
(Every few steps: patterns in my mistakes and practice queries that target them.)
