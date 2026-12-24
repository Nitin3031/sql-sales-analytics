USE [RoastlineAnalytics];
GO
-- A compact Power BI extract, additive across months, cities and channels.
CREATE OR ALTER VIEW insight.trade AS
SELECT YEAR(sold_on) AS sale_year,MONTH(sold_on) AS sale_month,channel,city,
       COUNT(*) AS orders,SUM(units) AS units,SUM(returned) AS returned,
       SUM(list_value) AS list_value,SUM(discount) AS discount,SUM(refund) AS refund,
       SUM(net_sales) AS sales,SUM(goods_cost) AS goods_cost,SUM(fee) AS fee,
       SUM(contribution) AS contribution
FROM insight.baskets
GROUP BY YEAR(sold_on),MONTH(sold_on),channel,city;
GO
-- Channel economics. Ratios are calculated from totals, never averaged across groups.
CREATE OR ALTER VIEW insight.channels AS
SELECT channel,SUM(orders) AS orders,SUM(sales) AS sales,SUM(contribution) AS contribution,
       SUM(discount) AS discount,SUM(refund) AS refund,SUM(fee) AS fee,SUM(goods_cost) AS goods_cost,
       SUM(list_value) AS list_value,100.0*SUM(returned)/NULLIF(SUM(units),0) AS unit_return_pct,
       100.0*SUM(contribution)/NULLIF(SUM(sales),0) AS margin_pct,
       1.0*SUM(contribution)/NULLIF(SUM(orders),0) AS contribution_per_order
FROM insight.trade GROUP BY channel;
GO
-- 05. Which channel retains the most per order?
SELECT channel,orders,sales,fee,contribution,
       ROUND(contribution_per_order,2) AS per_order,ROUND(margin_pct,1) AS margin_pct
FROM insight.channels ORDER BY contribution_per_order DESC;
-- Bridge the gap. Sales already exclude refunds and discounts.
SELECT s.sales-m.sales AS sales_difference,m.goods_cost-s.goods_cost AS cost_advantage,
       m.fee-s.fee AS fee_advantage,s.contribution-m.contribution AS contribution_gap,
       100.0*(m.fee-s.fee)/NULLIF(s.contribution-m.contribution,0) AS fee_share_pct
FROM insight.channels s CROSS JOIN insight.channels m
WHERE s.channel='Store' AND m.channel='Marketplace';
GO
