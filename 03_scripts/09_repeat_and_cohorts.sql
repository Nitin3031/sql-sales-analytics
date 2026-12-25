USE [RoastlineAnalytics];
GO
-- A fixed observation date makes refreshes reproducible. Data ends on 31 Dec 2025.
CREATE OR ALTER VIEW insight.acquisition AS
SELECT buyer_id, channel AS first_channel, sold_on AS first_date,
       YEAR(sold_on)*12+MONTH(sold_on) AS cohort_no,
       next_purchase, DATEDIFF(day,sold_on,next_purchase) AS days_to_next,
       CASE WHEN DATEDIFF(day,sold_on,CAST('2025-12-31' AS date)) >= 90 THEN 1 ELSE 0 END AS eligible,
       CASE WHEN DATEDIFF(day,sold_on,CAST('2025-12-31' AS date)) >= 90
            THEN CASE WHEN DATEDIFF(day,sold_on,next_purchase) <= 90 THEN 1 ELSE 0 END
       END AS repeat_90
FROM insight.visits WHERE visit_no=1;
GO

-- Count the first channel once per buyer. The next order can be in any channel.
CREATE OR ALTER VIEW insight.repeat_rate AS
SELECT first_channel,COUNT(*) AS acquired,SUM(eligible) AS eligible,
       SUM(repeat_90) AS repeat_buyers,100.0*SUM(repeat_90)/NULLIF(SUM(eligible),0) AS repeat_pct,
       SUM(CASE WHEN next_purchase IS NOT NULL THEN 1 ELSE 0 END) AS ever_repeated
FROM insight.acquisition GROUP BY first_channel;
GO

-- Customers acquired in Q4 have unequal time to repeat. Compare the naive and mature rates.
CREATE OR ALTER VIEW insight.repeat_bias AS
SELECT YEAR(first_date) AS start_year,MONTH(first_date) AS start_month,
       COUNT(*) AS buyers,SUM(eligible) AS mature_buyers,
       SUM(CASE WHEN days_to_next<=90 THEN 1 ELSE 0 END) AS observed_repeats,
       100.0*SUM(CASE WHEN days_to_next<=90 THEN 1 ELSE 0 END)/COUNT(*) AS naive_pct,
       100.0*SUM(repeat_90)/NULLIF(SUM(eligible),0) AS mature_pct
FROM insight.acquisition GROUP BY YEAR(first_date),MONTH(first_date);
GO

-- Build a complete 12-month grid. Observed months with no visits are zero.
-- Future months are NULL, so a recent cohort never looks as if everyone left.
CREATE OR ALTER VIEW insight.cohorts AS
WITH ages AS (
    SELECT 0 AS age_month UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
    UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11
), cohorts AS (
    SELECT cohort_no,YEAR(first_date) AS start_year,MONTH(first_date) AS start_month,
           COUNT(*) AS buyers
    FROM insight.acquisition GROUP BY cohort_no,YEAR(first_date),MONTH(first_date)
), activity AS (
    SELECT a.cohort_no,YEAR(v.sold_on)*12+MONTH(v.sold_on)-a.cohort_no AS age_month,
           COUNT(DISTINCT v.buyer_id) AS active_buyers
    FROM insight.acquisition a JOIN insight.visits v ON v.buyer_id=a.buyer_id
    GROUP BY a.cohort_no,YEAR(v.sold_on)*12+MONTH(v.sold_on)-a.cohort_no
)
SELECT c.start_year,c.start_month,t.age_month,c.buyers,
       CASE WHEN c.cohort_no+t.age_month<=2025*12+12 THEN COALESCE(a.active_buyers,0) END AS active_buyers,
       CASE WHEN c.cohort_no+t.age_month<=2025*12+12
            THEN 100.0*COALESCE(a.active_buyers,0)/NULLIF(c.buyers,0) END AS retention_pct
FROM cohorts c CROSS JOIN ages t LEFT JOIN activity a
  ON a.cohort_no=c.cohort_no AND a.age_month=t.age_month;
GO
-- 09. How does the 90-day repeat rate compare by first paid channel?
SELECT * FROM insight.repeat_rate ORDER BY repeat_pct DESC;
SELECT * FROM insight.repeat_bias ORDER BY start_year,start_month;
-- Only observable cells contribute to the denominator.
SELECT age_month,SUM(active_buyers) AS active_buyers,SUM(buyers) AS eligible_buyers,
       100.0*SUM(active_buyers)/NULLIF(SUM(buyers),0) AS pct
FROM insight.cohorts WHERE active_buyers IS NOT NULL GROUP BY age_month ORDER BY age_month;
GO
