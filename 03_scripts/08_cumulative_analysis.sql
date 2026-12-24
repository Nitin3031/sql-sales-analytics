USE [RoastlineAnalytics];
GO
-- 08. Compare year-to-date sales with a three-month rolling average.
SELECT sale_year,sale_month,sales,ytd_sales,
       AVG(CAST(sales AS decimal(19,2))) OVER(ORDER BY sale_year,sale_month
           ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS trailing_avg_sales,
       SUM(contribution) OVER(PARTITION BY sale_year ORDER BY sale_month
           ROWS UNBOUNDED PRECEDING) AS ytd_contribution
FROM insight.monthly ORDER BY sale_year,sale_month;
IF EXISTS(SELECT 1 FROM insight.monthly WHERE sale_month=1 AND sales<>ytd_sales)
    THROW 52208, 'January did not reset.', 1;
GO
