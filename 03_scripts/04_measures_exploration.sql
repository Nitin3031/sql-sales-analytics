USE [RoastlineAnalytics];
GO
-- 04. Financial totals include fully refunded orders because their costs remain.
SELECT COUNT(*) AS orders,SUM(units) AS units,SUM(returned) AS returned_units,
       SUM(list_value) AS list_value,SUM(discount) AS discounts,SUM(refund) AS refunds,
       SUM(net_sales) AS sales,SUM(goods_cost) AS costs,SUM(fee) AS fees,
       SUM(contribution) AS contribution,
       CAST(100.0*SUM(contribution)/NULLIF(SUM(net_sales),0) AS decimal(8,2)) AS margin_pct
FROM insight.baskets;
SELECT COUNT(*) AS paid_orders,COUNT(DISTINCT buyer_id) AS paying_buyers FROM insight.visits;
IF (SELECT COUNT(*) FROM insight.baskets)<>20595 OR
   (SELECT SUM(contribution) FROM insight.baskets)<>10650365
    THROW 52204, 'Order or contribution mismatch.', 1;
GO
