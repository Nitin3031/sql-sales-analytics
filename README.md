# Retail sales analytics in SQL

**Which category sells the most units, and which brings in the most revenue?** Accessories account for 59.77% of units sold. Bikes account for 96.46% of revenue. Ranking categories by only one measure misses that difference.

This project uses SQL Server to explore **60,398 sales lines across 27,659 orders**, compare product performance and build customer and product reports. The [companion warehouse](https://github.com/Nitin3031/sql-data-warehouse) shows how six raw files become the three Gold tables used here.

## Sales by category

| Category | Units | Revenue in source units | Share of revenue |
| --- | ---: | ---: | ---: |
| Bikes | 15,205 | 28,316,272 | 96.46% |
| Accessories | 36,112 | 700,262 | 2.39% |
| Clothing | 9,106 | 339,716 | 1.16% |
| **All categories** | **60,423** | **29,356,250** | **100%** |

These totals include all lines. The individual percentages are rounded. The result follows from aggregating units and revenue by category, then comparing each total with the full dataset.

```sql
WITH category_sales AS (
    SELECT p.category, SUM(f.quantity) AS units,
           SUM(f.sales_amount) AS revenue
    FROM gold.fact_sales AS f
    JOIN gold.dim_products AS p ON p.product_key = f.product_key
    GROUP BY p.category
)
SELECT category, units, revenue,
       ROUND(100.0 * units / SUM(units) OVER (), 2) AS unit_share_pct,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 2) AS revenue_share_pct
FROM category_sales
ORDER BY revenue DESC;
```

## Explore the analysis

![Exploratory analysis and advanced SQL reporting sequence](02_docs/Project%20Roadmap.png)

| Question | Scripts and methods |
| --- | --- |
| What is in the database? | Inspect the [tables and columns](03_scripts/01_database_exploration.sql), [dimensions](03_scripts/02_dimensions_exploration.sql) and [date range](03_scripts/03_date_range_exploration.sql). |
| What is the scale of the business? | Calculate [key measures](03_scripts/04_measures_exploration.sql), [group sales and customers](03_scripts/05_magnitude_analysis.sql) and [rank products and buyers](03_scripts/06_ranking_analysis.sql). |
| How did sales change? | Compare [monthly results](03_scripts/07_change_over_time_analysis.sql), [running totals](03_scripts/08_cumulative_analysis.sql) and [product sales against earlier years](03_scripts/09_performance_analysis.sql) with window functions. |
| Which groups matter most? | Calculate [revenue shares](03_scripts/10_part_to_whole_analysis.sql) and [segment customers and products](03_scripts/11_data_segmentation.sql) with CASE expressions. |

## Two reporting views

**[Customer report](03_scripts/12_report_customers.sql)** returns 18,482 buyers with dated sales. It calculates distinct orders, sales, recency, average order value and monthly spend. Customers with fewer than 12 months between their first and last purchases are New. At 12 months or more, those spending over 5,000 are VIP and the rest are Regular.

| Customer segment | Buyers | Sales from dated lines |
| --- | ---: | ---: |
| New | 14,629 | 11,086,797 |
| Regular | 2,200 | 7,503,991 |
| VIP | 1,653 | 10,760,470 |
| **Total** | **18,482** | **29,351,258** |

**[Product report](03_scripts/13_report_products.sql)** covers 130 of the 295 catalog products. It measures sales, order count, unique buyers and average selling price. Of the products with dated sales, 66 earned over 50,000, 58 earned 10,000 to 50,000 and six earned under 10,000.

**Why the totals differ.** Both views exclude the 19 lines missing an order date. Their value of 4,992 explains the gap between 29,356,250 and 29,351,258. The extract runs from December 29, 2010 to January 28, 2014. Only 2011–2013 cover complete calendar years.

## Run the analysis

Use SQL Server 2022 or later for `DATETRUNC`. Read the [setup guide](00_setup/SETUP%20GUIDE%20-%20read%20me%20first.pdf) and choose one setup route on a disposable instance.

- **CSV import.** Put the [CSV files](01_datasets/csv-files) in `C:\sql\sql-data-analytics-project\01_datasets\csv-files\` or edit the three input paths in [00_init_database.sql](03_scripts/00_init_database.sql). **This script drops and recreates `DataWarehouseAnalytics` if it exists.**
- **Backup restore.** Restore the [database backup](01_datasets/DataWarehouseAnalytics.bak) as `DataWarehouseAnalytics` on a clean instance. Skip script 00.

The optional Docker setup uses a public example password. Keep it isolated and change the credentials before exposing the service.

Select `DataWarehouseAnalytics` and run scripts 01–13 in [03_scripts](03_scripts) in order. Scripts 12 and 13 recreate their report views. To reproduce the customer totals, run this query.

```sql
SELECT customer_segment, COUNT(*) AS buyers, SUM(total_sales) AS sales
FROM gold.report_customers
GROUP BY customer_segment
ORDER BY buyers DESC;
```

## Earlier portfolio version

The [portfolio-v1 branch](https://github.com/Nitin3031/sql-sales-analytics/tree/portfolio-v1) preserves the order-mix analysis, date recovery rules and 15 checks used to explain why average order value fell as revenue grew.

[MIT license](LICENSE)
