# Retail sales analysis in SQL Server

**Do most accessory sales happen alongside a bike purchase?** Across 27,659 retail orders, the answer is no. Orders without a bike generated **61.1% of accessory revenue**. Looking only at accessories sold with bikes would miss most of this category’s sales.

![Accessory sales split between 10,961 orders without a bike and 7,247 orders with a bike](02_docs/accessory-orders.png)

[Query roadmap](02_docs/Project%20Roadmap.png) &nbsp; / &nbsp; [Analysis notes](02_docs/Project_Notes_Sketches.pdf) &nbsp; / &nbsp; [Setup guide](00_setup/SETUP%20GUIDE%20-%20read%20me%20first.pdf) &nbsp; / &nbsp; [Companion warehouse](https://github.com/Nitin3031/sql-data-warehouse)

## How to reproduce the order split

A bike and a helmet sit on separate lines of the same order. Filtering to accessories before grouping would hide the bike. This query checks every line for a bike, sums only the accessory lines, then counts each qualifying order once.

```sql
WITH baskets AS (
    SELECT f.order_number,
           MAX(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS has_bike,
           SUM(CASE WHEN p.category = 'Accessories'
                    THEN f.sales_amount ELSE 0 END) AS accessory_sales,
           SUM(CASE WHEN p.category = 'Accessories'
                    THEN f.quantity ELSE 0 END) AS accessory_units
    FROM gold.fact_sales AS f
    JOIN gold.dim_products AS p ON p.product_key = f.product_key
    GROUP BY f.order_number
)
SELECT has_bike, COUNT(*) AS orders, SUM(accessory_units) AS units,
       SUM(accessory_sales) AS revenue,
       ROUND(100.0 * SUM(accessory_sales)
             / NULLIF(SUM(SUM(accessory_sales)) OVER (), 0), 1) AS revenue_pct
FROM baskets
WHERE accessory_units > 0
GROUP BY has_bike
ORDER BY has_bike;
```

| Bike in the order | Orders | Accessory units | Accessory revenue | Share |
| --- | ---: | ---: | ---: | ---: |
| No | 10,961 | 22,597 | 428,077 | 61.1% |
| Yes | 7,247 | 13,515 | 272,185 | 38.9% |
| **Total** | **18,208** | **36,112** | **700,262** | **100%** |

The other useful measure is the proportion of bike orders that also include an accessory. That is **47.7%** (7,247 of 15,205 bike orders). I would track this rate separately from accessory sales on orders without bikes. These figures describe the same purchase and cannot tell us whether a customer bought a bike earlier.

## Units and revenue tell different stories

![Category comparison showing that accessories lead on units and bikes lead on revenue](02_docs/category-mix.png)

Accessories account for **59.77% of units** but only **2.39% of sales revenue**. Bikes account for **96.46% of revenue**. A stock replenishment review needs unit counts alongside the [revenue breakdown](03_scripts/10_part_to_whole_analysis.sql). Revenue alone cannot establish which category is most profitable.

## Which customers account for the most sales?

![New, Regular and VIP buyers compared by share of customers and sales](02_docs/customer-mix.png)

The [customer view](03_scripts/12_report_customers.sql) reports 1,653 VIP buyers out of 18,482 customers. They generated 10,760,470 of the 29,351,258 in dated sales. A one-time buyer stays in the New segment even if the purchase was years ago. Use recency to distinguish recent customers from inactive ones.

The [product view](03_scripts/13_report_products.sql) has 130 rows for products with dated sales. The catalog has 295 entries. Start a zero-sales analysis from the full product list so the other 165 remain visible.

### Why two revenue totals appear

| Scope | Sales lines | Revenue in source units |
| --- | ---: | ---: |
| All sales, including the order split above | 60,398 | 29,356,250 |
| Missing an order date | 19 | 4,992 |
| Included in customer and product reports | 60,379 | 29,351,258 |

The first recorded order date is December 29, 2010 and the last is January 28, 2014. Use 2011–2013 for full-year comparisons. For products that skip a year, `LAG()` returns the previous observed year.

## Run the analysis

Use SQL Server 2022 or later for `DATETRUNC`. The [setup guide](00_setup/SETUP%20GUIDE%20-%20read%20me%20first.pdf) covers both routes. For Docker, change the sample password and restrict the port to localhost before starting the container.

1. Restore the [database backup](01_datasets/DataWarehouseAnalytics.bak) on a clean instance, **or** import the three [Gold CSVs](01_datasets/csv-files) with [script 00](03_scripts/00_init_database.sql). **Script 00 drops and recreates `DataWarehouseAnalytics`.** Skip it after a restore.
2. Select `DataWarehouseAnalytics`. Run the numbered files in [03_scripts](03_scripts) in order. Start with [database exploration](03_scripts/01_database_exploration.sql), inspect [rankings](03_scripts/06_ranking_analysis.sql), then review [trends](03_scripts/07_change_over_time_analysis.sql), [running totals](03_scripts/08_cumulative_analysis.sql) and [product comparisons](03_scripts/09_performance_analysis.sql).
3. Check the [segmentation rules](03_scripts/11_data_segmentation.sql) and run scripts 12 and 13 to create the report views. The [printable roadmap](02_docs/Project%20Roadmap.pdf) lists each query and its purpose.

The [earlier order-mix study](https://github.com/Nitin3031/sql-sales-analytics/tree/portfolio-v1) examines changes in average order value with a separate date-recovery rule.

[MIT license](LICENSE)
