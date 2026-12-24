USE [RoastlineAnalytics];
GO
-- 03. Separate actual order dates from the fixed reporting cutoff.
SELECT MIN(sold_on) AS first_order,MAX(sold_on) AS last_order,
       DATEDIFF(day,MIN(sold_on),MAX(sold_on))+1 AS calendar_span,
       COUNT(DISTINCT sold_on) AS trading_days FROM insight.baskets;
SELECT YEAR(sold_on) AS sale_year,MONTH(sold_on) AS sale_month,COUNT(*) AS orders,
       COUNT(DISTINCT sold_on) AS active_days,DAY(EOMONTH(sold_on)) AS days_in_month
FROM insight.baskets GROUP BY YEAR(sold_on),MONTH(sold_on),DAY(EOMONTH(sold_on))
ORDER BY sale_year,sale_month;
GO
