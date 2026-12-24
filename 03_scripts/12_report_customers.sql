USE [RoastlineAnalytics];
GO
-- 12. One row per paying customer. Repeat flags are NULL for immature cohorts.
CREATE OR ALTER VIEW gold.report_customers AS
SELECT r.buyer_id,c.city,a.first_channel,a.first_date,r.last_purchase,
       r.recency_days,r.frequency AS paid_orders,r.monetary AS sales,
       CAST(1.0*r.monetary/NULLIF(r.frequency,0) AS decimal(18,2)) AS avg_paid_order,
       r.rfm_code,r.segment,a.days_to_next,a.eligible,a.repeat_90
FROM insight.rfm r JOIN insight.acquisition a ON a.buyer_id=r.buyer_id
JOIN gold.dim_customers c ON c.buyer_id=r.buyer_id;
GO
SELECT segment,COUNT(*) AS buyers,SUM(sales) AS sales,SUM(eligible) AS eligible,
       SUM(repeat_90) AS repeated FROM gold.report_customers GROUP BY segment ORDER BY sales DESC;
IF (SELECT COUNT(*) FROM gold.report_customers)<>6343 OR
   (SELECT SUM(repeat_90) FROM gold.report_customers)<>3626
    THROW 52212, 'Customer checks failed.', 1;
GO
