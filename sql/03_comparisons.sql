-- Channel economics. Ratios are calculated from totals, never averaged across groups.
CREATE OR ALTER VIEW insight.channels AS
SELECT channel,SUM(orders) AS orders,SUM(sales) AS sales,SUM(contribution) AS contribution,
       SUM(discount) AS discount,SUM(refund) AS refund,SUM(fee) AS fee,SUM(goods_cost) AS goods_cost,
       SUM(list_value) AS list_value,100.0*SUM(returned)/NULLIF(SUM(units),0) AS unit_return_pct,
       100.0*SUM(contribution)/NULLIF(SUM(sales),0) AS margin_pct,
       1.0*SUM(contribution)/NULLIF(SUM(orders),0) AS contribution_per_order
FROM insight.trade GROUP BY channel;
GO
CREATE OR ALTER VIEW insight.segments AS
SELECT segment,COUNT(*) AS buyers,SUM(frequency) AS paid_orders,SUM(monetary) AS sales,
       1.0*SUM(monetary)/NULLIF(COUNT(*),0) AS revenue_per_buyer
FROM insight.rfm GROUP BY segment;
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
