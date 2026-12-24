USE [RoastlineAnalytics];
GO
CREATE OR ALTER VIEW insight.products AS
SELECT family,sku,item,SUM(units) AS units,SUM(returned) AS returned,
       SUM(net_sales) AS sales,SUM(contribution) AS contribution,
       100.0*SUM(contribution)/NULLIF(SUM(net_sales),0) AS margin_pct,
       DENSE_RANK() OVER (PARTITION BY family ORDER BY SUM(contribution) DESC) AS family_rank
FROM gold.sales GROUP BY family,sku,item;
GO
-- 06. A product can sell many units yet leave little contribution.
SELECT family,item,units,sales,contribution,family_rank
FROM insight.products WHERE family_rank<=2 ORDER BY family,family_rank,item;
SELECT TOP(5) WITH TIES item,units,returned,100.0*returned/NULLIF(units,0) AS return_pct
FROM insight.products ORDER BY 100.0*returned/NULLIF(units,0) DESC;
GO
