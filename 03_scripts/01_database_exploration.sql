USE [RoastlineAnalytics];
GO
-- 01. What objects are available? What does a row in each one mean?
SELECT s.name AS schema_name,o.name AS object_name,o.type_desc
FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id
WHERE s.name IN ('gold','insight') AND o.type IN ('U','V')
ORDER BY s.name,o.name;
SELECT COLUMN_NAME,DATA_TYPE,IS_NULLABLE FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA='gold' AND TABLE_NAME='fact_sales' ORDER BY ORDINAL_POSITION;
SELECT COUNT(*) AS line_count,COUNT(DISTINCT order_id) AS distinct_orders,
       COUNT(DISTINCT buyer_id) AS buyers_including_returns
FROM gold.fact_sales;
-- A line key is safer than order and SKU. Some items occur twice in one basket.
SELECT TOP (10) order_id,sku,COUNT(*) AS occurrences
FROM gold.fact_sales GROUP BY order_id,sku HAVING COUNT(*)>1 ORDER BY occurrences DESC,order_id,sku;
GO
