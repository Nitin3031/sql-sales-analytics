USE [RoastlineAnalytics];
GO
-- 10. Compare share of sales and share of contribution.
SELECT channel,sales,contribution,
       ROUND(100.0*sales/NULLIF(SUM(sales) OVER(),0),2) AS sales_share_pct,
       ROUND(100.0*contribution/NULLIF(SUM(contribution) OVER(),0),2) AS contribution_share_pct
FROM insight.channels ORDER BY sales DESC;
SELECT family,SUM(units) AS units,SUM(sales) AS sales,
       ROUND(100.0*SUM(units)/NULLIF(SUM(SUM(units)) OVER(),0),2) AS unit_share_pct,
       ROUND(100.0*SUM(sales)/NULLIF(SUM(SUM(sales)) OVER(),0),2) AS sales_share_pct
FROM insight.products GROUP BY family ORDER BY sales DESC;
GO
