USE [RoastlineAnalytics];
GO
-- 02. Examine all profiles and products, including buyers with only refunded baskets.
SELECT city,COUNT(*) AS profiles FROM gold.dim_customers GROUP BY city ORDER BY profiles DESC,city;
SELECT family,COUNT(*) AS catalog_size FROM gold.dim_products GROUP BY family ORDER BY family;
SELECT channel,COUNT(DISTINCT buyer_id) AS customers FROM gold.sales GROUP BY channel ORDER BY channel;
SELECT COUNT(*) AS profiles_without_paid_orders FROM gold.dim_customers c
WHERE NOT EXISTS(SELECT 1 FROM insight.visits v WHERE v.buyer_id=c.buyer_id);
GO
