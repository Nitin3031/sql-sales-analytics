USE [RoastlineAnalytics];
GO
CREATE OR ALTER VIEW insight.monthly AS
WITH m AS (
    SELECT YEAR(sold_on) AS sale_year, MONTH(sold_on) AS sale_month,
           COUNT(*) AS orders, SUM(net_sales) AS sales, SUM(contribution) AS contribution
    FROM insight.baskets GROUP BY YEAR(sold_on),MONTH(sold_on)
), rolling AS (
    SELECT *, SUM(sales) OVER (PARTITION BY sale_year ORDER BY sale_month
                              ROWS UNBOUNDED PRECEDING) AS ytd_sales,
           LAG(sales) OVER (ORDER BY sale_year,sale_month) AS prior_observed_sales
    FROM m
)
SELECT r.*, y.sales AS last_year_sales,
       100.0*(r.sales-y.sales)/NULLIF(y.sales,0) AS yoy_pct
FROM rolling r LEFT JOIN m y ON y.sale_year=r.sale_year-1 AND y.sale_month=r.sale_month;
GO
-- 07. The year comparison matches the exact prior calendar month, even with gaps.
SELECT sale_year,sale_month,orders,sales,prior_observed_sales,last_year_sales,
       ROUND(yoy_pct,2) AS yoy_pct,contribution FROM insight.monthly ORDER BY sale_year,sale_month;
SELECT sale_year,SUM(orders) AS orders,SUM(sales) AS sales,SUM(contribution) AS contribution
FROM insight.monthly GROUP BY sale_year ORDER BY sale_year;
GO
