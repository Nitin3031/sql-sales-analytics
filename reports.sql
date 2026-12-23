-- Are changes in revenue explained by order count or by spend per order?
SELECT sales_year, order_count, revenue, avg_order_value, orders_yoy_pct,
       revenue_yoy_pct, avg_order_yoy_pct
FROM retail_bi.annual ORDER BY sales_year;
GO

-- Is the mix of orders changing? Count a mixed basket once.
SELECT YEAR(order_date) AS sales_year, includes_bike, COUNT(*) AS order_count,
       SUM(revenue) AS revenue, CAST(SUM(revenue)/COUNT(*) AS decimal(16,2)) AS avg_order_value
FROM retail_bi.orders WHERE YEAR(order_date) BETWEEN 2011 AND 2013
GROUP BY YEAR(order_date), includes_bike ORDER BY sales_year, includes_bike DESC;
GO
SELECT sales_year, bike_orders, mixed_orders, attachment_pct
FROM retail_bi.annual ORDER BY sales_year;
GO

-- Segment share of dated revenue, including the partial boundary years.
SELECT segment, COUNT(*) AS buyers, SUM(spend) AS revenue,
       CAST(100.0 * SUM(spend) / SUM(SUM(spend)) OVER () AS decimal(8,2)) AS share_pct
FROM retail_bi.customer_report GROUP BY segment ORDER BY revenue DESC;
GO

-- Separate declines on continuing products from lines with no observed sales.
SELECT sales_year,
       SUM(CASE WHEN yoy_change < 0 AND revenue > 0 THEN 1 ELSE 0 END) AS continuing_declines,
       SUM(CASE WHEN yoy_change < 0 AND revenue = 0 THEN 1 ELSE 0 END) AS no_current_sales,
       SUM(CASE WHEN below_prior_average = 1 THEN 1 ELSE 0 END) AS below_average
FROM retail_bi.product_report WHERE sales_year > 2011 GROUP BY sales_year ORDER BY sales_year;
GO
SELECT date_status, COUNT(*) AS line_count, SUM(amount) AS revenue
FROM retail_bi.lines GROUP BY date_status ORDER BY line_count DESC;
