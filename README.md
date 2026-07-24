# Retail Sales Analysis (SQL)

Exploratory and analytical SQL project against a retail/paper-sales dataset (accounts, orders, regions, sales reps, and web marketing events). Written and verified against PostgreSQL.

## Contents

- **[Data_Dictionary.docx](Data_Dictionary.docx)** — every column across all 5 tables, with data type, description, and primary/foreign key identification.
- **[ERD.png](ERD.png)** — entity relationship diagram showing how the 5 tables connect.
- **[Answers_and_SQL.docx](Answers_and_SQL.docx)** — all 15 analysis questions with SQL and results, organized into EDA, Joins, CTEs/Subqueries, and Window Functions sections.
- **[queries.sql](queries.sql)** — the same 15 queries as plain, runnable SQL.
- **[parch-and-posey.sql](parch-and-posey.sql)** — the dataset (schema + data) used for this analysis.

## Database

5 tables:

| Table | Rows | Description |
|---|---|---|
| `accounts` | 351 | Customer companies purchasing paper products |
| `orders` | 6,912 | Paper orders placed by accounts |
| `region` | 4 | The four U.S. sales regions |
| `sales_reps` | 50 | Sales representatives |
| `web_events` | 9,073 | Marketing/web touchpoints tied to an account |

`region` → `sales_reps` → `accounts` → `orders` / `web_events` (see ERD for details).

## Questions Answered

**EDA:** row counts, order date range, paper quantities/revenue sold by type, most profitable paper type, top 5 accounts by average order value, top online sales channel, region with the most sales reps.

**Joins:** web event channel with the highest total paper quantity sold, region with the highest total sales.

**CTEs / Subqueries:** categorizing each region's average sales vs. the company-wide average, paper quantities sold in the top region.

**Window Functions:** average sales by region and sales rep, running total of monthly sales, 7-day moving average of daily sales.

## Setup

To reproduce locally with PostgreSQL:

```bash
createdb parch_posey
psql -d parch_posey -f parch-and-posey.sql
psql -d parch_posey -f queries.sql
```
