-- All amounts are INR. Retain fully refunded baskets in the financial totals.
CREATE OR ALTER VIEW insight.baskets AS
SELECT order_id, buyer_id, sold_on, channel, city,
       SUM(units) AS units, SUM(returned) AS returned, SUM(list_value) AS list_value,
       SUM(discount) AS discount, SUM(refund) AS refund, SUM(net_sales) AS net_sales,
       SUM(goods_cost) AS goods_cost, SUM(fee) AS fee, SUM(contribution) AS contribution
FROM gold.sales
GROUP BY order_id,buyer_id,sold_on,channel,city;
GO
-- A paid visit has at least one retained item. Ignore entirely refunded orders for loyalty.
CREATE OR ALTER VIEW insight.visits AS
SELECT *, ROW_NUMBER() OVER(PARTITION BY buyer_id ORDER BY sold_on,order_id) AS visit_no,
       LEAD(sold_on) OVER(PARTITION BY buyer_id ORDER BY sold_on,order_id) AS next_purchase
FROM insight.baskets WHERE net_sales>0;
GO
CREATE OR ALTER VIEW insight.monthly AS
WITH m AS (
    SELECT YEAR(sold_on) AS sale_year, MONTH(sold_on) AS sale_month,
           COUNT(*) AS orders, SUM(net_sales) AS sales, SUM(contribution) AS contribution
    FROM insight.baskets GROUP BY YEAR(sold_on),MONTH(sold_on)
), rolling AS (
    SELECT *, SUM(sales) OVER (PARTITION BY sale_year ORDER BY sale_month
                              ROWS UNBOUNDED PRECEDING) AS ytd_sales,
           LAG(sales) OVER (ORDER BY sale_year,sale_month) AS prior_observed_sales
    FROM m
)
SELECT r.*, y.sales AS last_year_sales,
       100.0*(r.sales-y.sales)/NULLIF(y.sales,0) AS yoy_pct
FROM rolling r LEFT JOIN m y ON y.sale_year=r.sale_year-1 AND y.sale_month=r.sale_month;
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
CREATE OR ALTER VIEW insight.products AS
SELECT family,sku,item,SUM(units) AS units,SUM(returned) AS returned,
       SUM(net_sales) AS sales,SUM(contribution) AS contribution,
       100.0*SUM(contribution)/NULLIF(SUM(net_sales),0) AS margin_pct,
       DENSE_RANK() OVER (PARTITION BY family ORDER BY SUM(contribution) DESC) AS family_rank
FROM gold.sales GROUP BY family,sku,item;
GO
