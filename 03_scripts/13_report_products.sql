USE [RoastlineAnalytics];
GO
-- 13. Include all catalog items. A new item may have no observed sales.
CREATE OR ALTER VIEW gold.report_products AS
SELECT c.sku,c.item,c.family,COALESCE(p.units,0) AS units,COALESCE(p.returned,0) AS returned,
       COALESCE(p.sales,0) AS sales,COALESCE(p.contribution,0) AS contribution,
       CAST(p.margin_pct AS decimal(9,2)) AS margin_pct,p.family_rank,
       CASE WHEN p.sku IS NULL THEN 'No sales' WHEN p.contribution<=0 THEN 'Review price'
            WHEN p.margin_pct<25 THEN 'Low margin' ELSE 'Core range' END AS action_group
FROM gold.dim_products c LEFT JOIN insight.products p ON p.sku=c.sku;
GO
SELECT * FROM gold.report_products ORDER BY family,family_rank,sku;
IF (SELECT COUNT(*) FROM gold.report_products)<>24 OR
   (SELECT SUM(contribution) FROM gold.report_products)<>10650365
    THROW 52213, 'Product checks failed.', 1;
SET NOCOUNT ON;
IF (SELECT COUNT(*) FROM insight.baskets)<>20595 OR (SELECT COUNT(*) FROM insight.rfm)<>6343
    THROW 51201, 'Basket or paying customer count changed.', 1;
IF (SELECT SUM(eligible) FROM insight.repeat_rate)<>5631 OR
   (SELECT SUM(repeat_buyers) FROM insight.repeat_rate)<>3626
    THROW 51202, 'Repeat purchase totals changed.', 1;
IF (SELECT COUNT(*) FROM insight.cohorts)<>288 OR
   EXISTS (SELECT 1 FROM insight.cohorts WHERE age_month=0 AND active_buyers<>buyers)
    THROW 51203, 'Cohort population mismatch.', 1;
IF (SELECT SUM(sales) FROM insight.segments)<>34263551 OR
   (SELECT SUM(contribution) FROM insight.trade)<>10650365
    THROW 51204, 'Financial totals changed.', 1;
IF (SELECT COUNT(*) FROM insight.monthly WHERE last_year_sales IS NOT NULL)<>12
    THROW 51205, 'Incomplete previous-year comparison.', 1;
PRINT 'All sample analytics checks passed.';
GO
