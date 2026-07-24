-- Retail Sales Analysis — SQL Queries
-- Database: Parch & Posey-style retail/paper sales dataset
-- Tables: accounts, orders, region, sales_reps, web_events
-- Dialect: PostgreSQL (verified against Postgres 16)

-- ============================================================
-- EDA
-- ============================================================

-- Q1: How many rows are in each table?
SELECT 'accounts' AS table_name, COUNT(*) AS row_count FROM accounts
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'region', COUNT(*) FROM region
UNION ALL SELECT 'sales_reps', COUNT(*) FROM sales_reps
UNION ALL SELECT 'web_events', COUNT(*) FROM web_events;

-- Q2: What is the date range of orders?
SELECT MIN(occurred_at) AS earliest_order, MAX(occurred_at) AS latest_order
FROM orders;

-- Q3: How many of each type of paper has been sold?
SELECT
    SUM(standard_qty) AS total_standard_qty,
    SUM(gloss_qty)    AS total_gloss_qty,
    SUM(poster_qty)   AS total_poster_qty
FROM orders;

-- Q4: How much, in dollars, have each of the paper types sold?
SELECT
    ROUND(SUM(standard_amt_usd), 2) AS total_standard_usd,
    ROUND(SUM(gloss_amt_usd), 2)    AS total_gloss_usd,
    ROUND(SUM(poster_amt_usd), 2)   AS total_poster_usd
FROM orders;

-- Q5: What is the most profitable paper type?
SELECT paper_type, total_usd FROM (
    SELECT 'standard' AS paper_type, SUM(standard_amt_usd) AS total_usd FROM orders
    UNION ALL SELECT 'gloss', SUM(gloss_amt_usd) FROM orders
    UNION ALL SELECT 'poster', SUM(poster_amt_usd) FROM orders
)
ORDER BY total_usd DESC
LIMIT 1;

-- Q6: What are the top five accounts by average total amount?
SELECT a.name AS account_name, ROUND(AVG(o.total_amt_usd), 2) AS avg_total_amt_usd
FROM orders o
JOIN accounts a ON a.id = o.account_id
GROUP BY a.name
ORDER BY avg_total_amt_usd DESC
LIMIT 5;

-- Q7: What channel do most of the online sales come from?
SELECT channel, COUNT(*) AS event_count
FROM web_events
GROUP BY channel
ORDER BY event_count DESC;

-- Q8: Which region_id has the largest number of sales persons?
SELECT region_id, COUNT(*) AS num_sales_reps
FROM sales_reps
GROUP BY region_id
ORDER BY num_sales_reps DESC;

-- ============================================================
-- Joins
-- ============================================================

-- Q9: Which web events channel had the highest total quantity sold
-- of all three types of paper?
SELECT
    w.channel,
    SUM(o.standard_qty + o.gloss_qty + o.poster_qty) AS total_paper_qty
FROM web_events w
JOIN orders o ON o.account_id = w.account_id
GROUP BY w.channel
ORDER BY total_paper_qty DESC;

-- Q10: Which region, by name, has the highest amount of sales in USD?
SELECT r.name AS region_name, ROUND(SUM(o.total_amt_usd), 2) AS total_sales_usd
FROM orders o
JOIN accounts a ON a.id = o.account_id
JOIN sales_reps s ON s.id = a.sales_rep_id
JOIN region r ON r.id = s.region_id
GROUP BY r.name
ORDER BY total_sales_usd DESC;

-- ============================================================
-- CTEs, Sub Queries, and Temp Tables
-- ============================================================

-- Q11: Categorize each region's average sales as "Above Average" or
-- "Below Average" based on the average for the company as a whole.
WITH region_avg AS (
    SELECT r.name AS region_name, AVG(o.total_amt_usd) AS avg_sales_usd
    FROM orders o
    JOIN accounts a ON a.id = o.account_id
    JOIN sales_reps s ON s.id = a.sales_rep_id
    JOIN region r ON r.id = s.region_id
    GROUP BY r.name
),
company_avg AS (
    SELECT AVG(total_amt_usd) AS company_avg_sales_usd FROM orders
)
SELECT
    ra.region_name,
    ROUND(ra.avg_sales_usd, 2) AS region_avg_sales_usd,
    ROUND(ca.company_avg_sales_usd, 2) AS company_avg_sales_usd,
    CASE WHEN ra.avg_sales_usd > ca.company_avg_sales_usd THEN 'Above Average'
         ELSE 'Below Average' END AS category
FROM region_avg ra, company_avg ca
ORDER BY region_avg_sales_usd DESC;

-- Q12: What are the total quantities of each paper type sold for the
-- top region?
WITH top_region AS (
    SELECT r.id AS region_id, r.name AS region_name
    FROM orders o
    JOIN accounts a ON a.id = o.account_id
    JOIN sales_reps s ON s.id = a.sales_rep_id
    JOIN region r ON r.id = s.region_id
    GROUP BY r.id, r.name
    ORDER BY SUM(o.total_amt_usd) DESC
    LIMIT 1
)
SELECT
    tr.region_name,
    SUM(o.standard_qty) AS total_standard_qty,
    SUM(o.gloss_qty)    AS total_gloss_qty,
    SUM(o.poster_qty)   AS total_poster_qty
FROM orders o
JOIN accounts a ON a.id = o.account_id
JOIN sales_reps s ON s.id = a.sales_rep_id
JOIN top_region tr ON tr.region_id = s.region_id
GROUP BY tr.region_name;

-- ============================================================
-- Windowing Functions
-- ============================================================

-- Q13: What are the average sales in USD by region and sales person?
-- Include region name, sales person's name, and account name.
-- Include first 20 rows.
SELECT
    r.name AS region_name,
    s.name AS sales_rep_name,
    a.name AS account_name,
    ROUND(AVG(o.total_amt_usd) OVER (PARTITION BY r.name, s.name), 2) AS avg_sales_usd_by_rep
FROM orders o
JOIN accounts a ON a.id = o.account_id
JOIN sales_reps s ON s.id = a.sales_rep_id
JOIN region r ON r.id = s.region_id
ORDER BY r.name, s.name, a.name
LIMIT 20;

-- Q14: What is the running total of sales by month?
-- Return the first twenty rows.
SELECT
    TO_CHAR(occurred_at, 'YYYY-MM') AS order_month,
    ROUND(SUM(total_amt_usd), 2) AS monthly_sales_usd,
    ROUND(SUM(SUM(total_amt_usd)) OVER (
        ORDER BY TO_CHAR(occurred_at, 'YYYY-MM')
    ), 2) AS running_total_usd
FROM orders
GROUP BY order_month
ORDER BY order_month
LIMIT 20;

-- Q15: Create a seven-day moving average of orders.
WITH daily_sales AS (
    SELECT
        date(occurred_at) AS order_date,
        SUM(total_amt_usd) AS daily_total_usd
    FROM orders
    GROUP BY order_date
)
SELECT
    order_date,
    ROUND(daily_total_usd, 2) AS daily_total_usd,
    ROUND(AVG(daily_total_usd) OVER (
        ORDER BY order_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_7day
FROM daily_sales
ORDER BY order_date
LIMIT 20;
