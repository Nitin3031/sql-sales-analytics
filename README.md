# Roastline · Channel margins and customer retention

**Would you move more sales to a marketplace?** In this simulation, Marketplace processed 835 more orders than Store but generated ₹2.58 million less contribution. A marketplace order left ₹230 after fees and product costs, compared with ₹686 in Store.

![Contribution per order is 686 rupees in Store, 642 on the Web and 230 on Marketplace](02_docs/economics.png)

Roastline is a fictional Indian coffee retailer. This project uses [39,185 sales lines](01_datasets/csv-files/gold.fact_sales.csv) from the [incremental warehouse](https://github.com/Nitin3031/sql-data-warehouse) to study 20,595 orders across six cities in 2024 and 2025. Amounts are in Indian rupees. The simulation makes the assumptions reproducible and the results specific to this example.

[Query roadmap](02_docs/Project%20Roadmap.png) · [Analysis notes](02_docs/Project_Notes_Sketches.pdf) · [SQL scripts](03_scripts) · [Optional Power BI project](02_docs/Roastline%20Power%20BI.zip)

## What explains the gap?

| Measure | Store | Marketplace | Effect on Store's advantage |
| --- | ---: | ---: | ---: |
| Net sales after discounts and refunds | 10,614,327 | 10,524,636 | +89,691 |
| Product costs | 6,341,771 | 7,149,220 | +807,449 |
| Channel fees | 109,800 | 1,788,465 | +1,678,665 |
| **Contribution** | **4,162,756** | **1,586,951** | **+2,575,805** |

Fees account for **65.2% of the contribution gap**. Marketplace also had a higher unit return rate, 5.36% versus 2.18%. Refunds already reduce net sales. Deducting them again would overstate the gap.

Before moving volume, compare the same products at similar discounts and test a lower fee. Delivery and customer acquisition costs are missing. The analysis cannot establish which channel generates the highest final profit.

```sql
SELECT channel, orders, sales, fee, contribution,
       ROUND(contribution_per_order, 2) AS per_order,
       ROUND(margin_pct, 1) AS margin_pct
FROM insight.channels
ORDER BY contribution_per_order DESC;
```

## How often did buyers come back?

Of 6,343 customers with a paid purchase, **5,631 had a full 90 days of follow-up** by 31 December 2025. Of those, 3,626 made another paid purchase within 90 days, a **64.4% repeat rate**. Dividing all observed repeats by all buyers would give 62.6% because the latest arrivals had less time to return.

| First paid channel | Eligible buyers | Repeated within 90 days | Repeat rate |
| --- | ---: | ---: | ---: |
| Store | 1,603 | 1,058 | 66.0% |
| Web | 2,130 | 1,363 | 64.0% |
| Marketplace | 1,898 | 1,205 | 63.5% |

The second purchase can occur on any channel. The [SQL](03_scripts/09_performance_analysis.sql) groups lines into orders before using `LEAD()` to locate the next visit. Two different products in one basket count as one visit.

![2025 cohorts by first paid month, with unobservable months left blank](02_docs/retention.png)

The chart measures activity in a specific calendar month. Across both years, 866 of 4,059 eligible buyers returned in month six, or **21.3%**. A buyer can miss month five and still be active in month six.

## Which buyers would be worth contacting?

The [RFM report](03_scripts/11_data_segmentation.sql) identifies **874 previously valuable buyers** who had not ordered for more than 90 days. They account for ₹7.19 million of historical sales. A sensible experiment would randomly hold out part of this group and compare 30-day contribution per assigned buyer after subtracting offer costs. Past spending alone does not establish how much a campaign could recover.

## Reproduce the analysis in SQL Server

1. Extract the repository and open the [setup guide](00_setup/SETUP%20GUIDE%20-%20read%20me%20first.pdf). Use SQL Server 2019 or newer with an editor that recognizes `GO`. The warehouse project does not need to be installed.
2. In [00_init_database.sql](03_scripts/00_init_database.sql), set `@root` to the server-side [csv-files folder](01_datasets/csv-files). The SQL login needs bulk import access. The optional Docker setup mounts this folder at `/input/csv-files`.
3. Run script 00 once on a fresh instance or in an empty `RoastlineAnalytics` database. It reads the Gold customer, product and sales CSVs. Bronze and Silver exports are included for tracing individual values.
4. Execute scripts 01–13 in order. Some scripts create views used by later files. The final checks compare totals with the sample dataset.

| Scripts | Question |
| --- | --- |
| [01](03_scripts/01_database_exploration.sql) · [02](03_scripts/02_dimensions_exploration.sql) · [03](03_scripts/03_date_range_exploration.sql) · [04](03_scripts/04_measures_exploration.sql) | Which tables, dates, dimensions and measures are available? |
| [05](03_scripts/05_magnitude_analysis.sql) · [06](03_scripts/06_ranking_analysis.sql) | How do channels and products compare? |
| [07](03_scripts/07_change_over_time_analysis.sql) · [08](03_scripts/08_cumulative_analysis.sql) | How did sales change by month, year and running total? |
| [09](03_scripts/09_performance_analysis.sql) · [10](03_scripts/10_part_to_whole_analysis.sql) · [11](03_scripts/11_data_segmentation.sql) | Which customers returned, what share did each category generate and how do RFM segments differ? |
| [12](03_scripts/12_report_customers.sql) · [13](03_scripts/13_report_products.sql) | How can analysts reuse the customer and product results? |

```sql
SELECT COUNT(*) AS paying_buyers, SUM(eligible) AS eligible,
       SUM(repeat_90) AS repeated, SUM(sales) AS sales
FROM gold.report_customers;

SELECT COUNT(*) AS products, SUM(contribution) AS contribution
FROM gold.report_products;
```

All 14 scripts ran on SQL Server Express. The [customer report](01_datasets/csv-files/gold.report_customers.csv) has 6,343 buyers and ₹34,263,551 in net sales. The [product report](01_datasets/csv-files/gold.report_products.csv) has 24 products and ₹10,650,365 in contribution.

### Optional dashboard

Extract [Roastline Power BI.zip](02_docs/Roastline%20Power%20BI.zip), open `Roastline.pbip` in Power BI Desktop with project support and select Refresh. The two pages use an embedded aggregate snapshot of the same data, independent of the SQL connection. The report definitions and model were checked programmatically. Desktop rendering remains unverified.
