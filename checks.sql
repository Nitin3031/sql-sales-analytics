-- Confirm that joins, order aggregation, dates and report windows conserve revenue.
SELECT 'Sales lines' AS test_name, COUNT(*) AS actual, 60398 AS expected FROM retail_bi.lines
UNION ALL SELECT 'Unmatched keys', COUNT(*), 0 FROM retail_bi.lines
WHERE product_name IS NULL OR country IS NULL
UNION ALL SELECT 'Original date gaps', COUNT(*), 19 FROM retail_bi.lines WHERE source_date IS NULL
UNION ALL SELECT 'Recovered dates', COUNT(*), 16 FROM retail_bi.lines WHERE date_status = 'Recovered'
UNION ALL SELECT 'Conflicting dates', COUNT(*), 0 FROM retail_bi.lines WHERE date_status = 'Conflict'
UNION ALL SELECT 'Unassigned revenue', SUM(amount), 34 FROM retail_bi.lines WHERE order_date IS NULL
UNION ALL SELECT 'Unique orders', COUNT(DISTINCT order_number), 27659 FROM retail_bi.orders
UNION ALL SELECT 'Order rows', COUNT(*), 27659 FROM retail_bi.orders
UNION ALL SELECT 'All orders revenue', SUM(revenue), 29356250 FROM retail_bi.orders
UNION ALL SELECT 'Dated customer totals', SUM(spend), 29356216 FROM retail_bi.customer_report
UNION ALL SELECT 'Complete years', COUNT(*), 3 FROM retail_bi.annual
UNION ALL SELECT 'First growth rate is null', COUNT(*), 1 FROM retail_bi.annual WHERE revenue_yoy_pct IS NULL
UNION ALL SELECT 'Annual revenue', SUM(revenue), 29267155 FROM retail_bi.annual
UNION ALL SELECT 'Product revenue', SUM(revenue), 29267155 FROM retail_bi.product_report
UNION ALL SELECT 'Product-year rows', COUNT(*), 885 FROM retail_bi.product_report;
