-- Compare annual growth in sales with growth in contribution.
SELECT sale_year, SUM(orders) AS orders,SUM(sales) AS sales,SUM(contribution) AS contribution,
       100.0*SUM(contribution)/NULLIF(SUM(sales),0) AS margin_pct
FROM insight.trade GROUP BY sale_year ORDER BY sale_year;
-- Account for the difference between list price and the money left after direct costs.
SELECT channel,orders,list_value,discount,refund,goods_cost,fee,contribution,margin_pct
FROM insight.channels ORDER BY sales DESC;
-- Which segments would be worth a win-back test?
SELECT * FROM insight.segments ORDER BY sales DESC;
-- How does excluding newer buyers affect the repeat rate?
SELECT * FROM insight.repeat_bias ORDER BY start_year,start_month;
SELECT * FROM insight.repeat_rate ORDER BY repeat_pct DESC;
-- Six-month retention, weighted by number of buyers in eligible cohorts.
SELECT age_month,SUM(active_buyers) AS active_buyers,SUM(buyers) AS eligible_buyers,
       100.0*SUM(active_buyers)/NULLIF(SUM(buyers),0) AS pct
FROM insight.cohorts
WHERE active_buyers IS NOT NULL GROUP BY age_month ORDER BY age_month;
-- Inspect the best contribution within each product family, keeping tied items.
SELECT * FROM insight.products WHERE family_rank=1 ORDER BY contribution DESC;
