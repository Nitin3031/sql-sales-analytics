USE [RoastlineAnalytics];
GO
-- Fixed, auditable bands. Equal values stay together even when many buyers order once.
CREATE OR ALTER VIEW insight.rfm AS
WITH signals AS (
    SELECT buyer_id,MAX(sold_on) AS last_purchase,
           DATEDIFF(day,MAX(sold_on),CAST('2025-12-31' AS date)) AS recency_days,
           COUNT(*) AS frequency,SUM(net_sales) AS monetary
    FROM insight.visits GROUP BY buyer_id
), scores AS (
    SELECT *,
        CASE WHEN recency_days<=30 THEN 5 WHEN recency_days<=60 THEN 4 WHEN recency_days<=90 THEN 3
             WHEN recency_days<=180 THEN 2 ELSE 1 END AS r,
        CASE WHEN frequency>=8 THEN 5 WHEN frequency>=5 THEN 4 WHEN frequency>=3 THEN 3
             WHEN frequency=2 THEN 2 ELSE 1 END AS f,
        CASE WHEN monetary>=12000 THEN 5 WHEN monetary>=6500 THEN 4 WHEN monetary>=3500 THEN 3
             WHEN monetary>=1500 THEN 2 ELSE 1 END AS m
    FROM signals
)
SELECT *,100*r+10*f+m AS rfm_code,
    CASE WHEN r>=4 AND f>=4 AND m>=4 THEN 'Champions'
         WHEN r<=2 AND f>=3 AND m>=3 THEN 'At risk'
         WHEN r>=4 AND f=1 THEN 'Recent first'
         WHEN r=1 THEN 'Lapsed'
         ELSE 'Other active' END AS segment
FROM scores;
GO

CREATE OR ALTER VIEW insight.segments AS
SELECT segment,COUNT(*) AS buyers,SUM(frequency) AS paid_orders,SUM(monetary) AS sales,
       1.0*SUM(monetary)/NULLIF(COUNT(*),0) AS revenue_per_buyer
FROM insight.rfm GROUP BY segment;
GO
-- 11. Select a candidate group for a controlled win-back offer.
SELECT * FROM insight.segments ORDER BY sales DESC;
SELECT rfm_code,COUNT(*) AS buyers,SUM(monetary) AS previous_sales
FROM insight.rfm WHERE segment='At risk' GROUP BY rfm_code ORDER BY previous_sales DESC;
GO
