-- Use a date from another line only when the order and customer match
-- and every available date on that order agrees. Keep the input date for audit.
CREATE OR ALTER VIEW retail_bi.lines AS
WITH typed AS (
    SELECT s.order_number, CAST(s.customer_key AS int) AS customer_key,
           CAST(s.product_key AS int) AS product_key, TRY_CAST(s.order_date AS date) AS source_date,
           CAST(s.quantity AS int) AS units, CAST(s.sales_amount AS decimal(16,2)) AS amount
    FROM retail_bi.src_sales AS s
), evidence AS (
    SELECT *, MIN(source_date) OVER (PARTITION BY order_number, customer_key) AS first_seen,
              MAX(source_date) OVER (PARTITION BY order_number, customer_key) AS last_seen
    FROM typed
)
SELECT e.order_number, e.customer_key, e.product_key, e.source_date,
       CASE WHEN e.first_seen = e.last_seen THEN e.first_seen END AS order_date,
       CASE WHEN e.first_seen IS NULL THEN 'Undated'
            WHEN e.first_seen <> e.last_seen THEN 'Conflict'
            WHEN e.source_date IS NULL THEN 'Recovered' ELSE 'Observed' END AS date_status,
       e.units, e.amount, p.category, p.product_name, c.country
FROM evidence AS e
LEFT JOIN retail_bi.src_products AS p ON e.product_key = CAST(p.product_key AS int)
LEFT JOIN retail_bi.src_customers AS c ON e.customer_key = CAST(c.customer_key AS int);
GO

-- One order contributes once to average order value, even with several products.
CREATE OR ALTER VIEW retail_bi.orders AS
SELECT order_number, customer_key, country, order_date, SUM(amount) AS revenue,
       MAX(CASE WHEN category = 'Bikes' THEN 1 ELSE 0 END) AS includes_bike,
       MAX(CASE WHEN category IN ('Clothing', 'Accessories') THEN 1 ELSE 0 END) AS includes_extra
FROM retail_bi.lines
GROUP BY order_number, customer_key, country, order_date;
GO

-- Fixed calendar window. 2010 and 2014 have partial coverage in this extract.
CREATE OR ALTER VIEW retail_bi.annual AS
WITH periods AS (
    SELECT YEAR(order_date) AS sales_year, COUNT(*) AS order_count, SUM(revenue) AS revenue,
           SUM(includes_bike) AS bike_orders, SUM(includes_bike * includes_extra) AS mixed_orders,
           CAST(SUM(revenue) / COUNT(*) AS decimal(16,2)) AS avg_order_value
    FROM retail_bi.orders
    WHERE YEAR(order_date) BETWEEN 2011 AND 2013
    GROUP BY YEAR(order_date)
), trend AS (
    SELECT *, LAG(revenue) OVER (ORDER BY sales_year) AS previous_revenue,
              LAG(order_count) OVER (ORDER BY sales_year) AS previous_orders,
              LAG(avg_order_value) OVER (ORDER BY sales_year) AS previous_avg
    FROM periods
)
SELECT sales_year, order_count, revenue, avg_order_value,
       order_count - bike_orders AS orders_without_bikes, bike_orders, mixed_orders,
       CAST(100.0 * mixed_orders / NULLIF(bike_orders, 0) AS decimal(9,2)) AS attachment_pct,
       CAST(100.0 * (revenue - previous_revenue) / NULLIF(previous_revenue, 0) AS decimal(9,2)) AS revenue_yoy_pct,
       CAST(100.0 * (order_count - previous_orders) / NULLIF(previous_orders, 0) AS decimal(9,2)) AS orders_yoy_pct,
       CAST(100.0 * (avg_order_value - previous_avg) / NULLIF(previous_avg, 0) AS decimal(9,2)) AS avg_order_yoy_pct
FROM trend;
GO

-- Recency is anchored to the extract. Running this query next year gives the same result.
CREATE OR ALTER VIEW retail_bi.customer_report AS
WITH profile AS (
    SELECT customer_key, country, MIN(order_date) AS first_order, MAX(order_date) AS last_order,
           COUNT(*) AS orders_placed, SUM(revenue) AS spend,
           CAST(SUM(revenue) / COUNT(*) AS decimal(16,2)) AS avg_order_value
    FROM retail_bi.orders
    WHERE order_date IS NOT NULL
    GROUP BY customer_key, country
)
SELECT *, DATEDIFF(day, last_order, MAX(last_order) OVER ()) AS days_since_purchase,
       CASE WHEN DATEDIFF(month, first_order, last_order) < 12 THEN 'New'
            WHEN spend > 5000 THEN 'VIP' ELSE 'Regular' END AS segment
FROM profile;
GO

-- Include zero-sales years to avoid comparing a product with a nonadjacent year.
CREATE OR ALTER VIEW retail_bi.product_report AS
WITH yearly AS (
    SELECT product_key, YEAR(order_date) AS sales_year, SUM(amount) AS revenue
    FROM retail_bi.lines WHERE YEAR(order_date) BETWEEN 2011 AND 2013
    GROUP BY product_key, YEAR(order_date)
), calendar AS (
    SELECT 2011 AS sales_year UNION ALL SELECT 2012 UNION ALL SELECT 2013
), grid AS (
    SELECT p.product_key, p.product_name, p.category, y.sales_year,
           CAST(COALESCE(a.revenue, 0) AS decimal(16,2)) AS revenue
    FROM retail_bi.src_products AS p CROSS JOIN calendar AS y
    LEFT JOIN yearly AS a ON a.product_key = CAST(p.product_key AS int) AND a.sales_year = y.sales_year
), history AS (
    SELECT *, LAG(revenue) OVER (PARTITION BY product_key ORDER BY sales_year) AS previous_revenue,
           AVG(revenue) OVER (PARTITION BY product_key ORDER BY sales_year
                              ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_average
    FROM grid
)
SELECT *, CAST(revenue / 12.0 AS decimal(16,2)) AS avg_monthly_revenue,
       revenue - previous_revenue AS yoy_change,
       CASE WHEN prior_average IS NULL THEN NULL
            WHEN revenue < prior_average THEN 1 ELSE 0 END AS below_prior_average
FROM history;
GO
