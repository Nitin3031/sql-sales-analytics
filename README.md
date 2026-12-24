# Roastline · Channel margins and customer retention

**Would you move more sales to a marketplace?** In this simulation, Marketplace processed 835 more orders than Store but generated ₹2.58 million less contribution. A marketplace order left ₹230 after fees and product costs, compared with ₹686 in Store.

![Contribution per order is 686 rupees in Store, 642 on the Web and 230 on Marketplace](docs/economics.png)

Roastline is a fictional Indian coffee retailer. This project uses [39,185 sales lines](data/sales.csv) from the [incremental warehouse](https://github.com/Nitin3031/sql-data-warehouse) to study 20,595 orders across six cities in 2024 and 2025. Amounts are in Indian rupees. The simulation makes the assumptions reproducible and the results specific to this example.

[Power BI project](powerbi/Roastline.pbip) · [SQL questions](sql/04_questions.sql) · [Eight report exports](reports) · [Metric definitions](docs/metrics.md)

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

The second purchase can occur on any channel. The [SQL](sql/02_loyalty.sql) groups lines into orders before using `LEAD()` to locate the next visit. Two different products in one basket count as one visit.

![2025 cohorts by first paid month, with unobservable months left blank](docs/retention.png)

The chart measures activity in a specific calendar month. Across both years, 866 of 4,059 eligible buyers returned in month six, or **21.3%**. A buyer can miss month five and still be active in month six.

## Which buyers would be worth contacting?

The [RFM report](reports/segments.csv) identifies **874 previously valuable buyers** who had not ordered for more than 90 days. They account for ₹7.19 million of historical sales. A sensible experiment would randomly hold out part of this group and compare 30-day contribution per assigned buyer after subtracting offer costs. Past spending alone does not establish how much a campaign could recover.

## Reproduce the analysis

From this repository's root, use Python 3.12 in a virtual environment.

```sh
python -m pip install -r requirements.txt
python analyze.py
python test_reports.py -v
python build_report.py
```

The default path uses the included CSV and DuckDB. It writes eight CSVs in `reports/` and rebuilds the [Power BI project](powerbi). The tests reconstruct repeat purchases, all 288 cohort cells and financial totals from individual sales lines. The SQL files also passed Microsoft ScriptDom syntax checks. Live SQL Server execution was not tested here.

### Use SQL Server

Build the companion warehouse first. In this repository, run the following commands against the same dedicated database. They create the `insight` schema if needed and replace the analytics views in it.

```powershell
python -m pip install -r requirements-sqlserver.txt
python analyze.py --server ".\SQLEXPRESS"
python build_report.py
```

The default database is `RoastlineLab`. Use Windows authentication and Microsoft ODBC Driver 18. For a local development instance with a self-signed certificate, the optional flag is `--trust-local-cert`. Open [the question pack](sql/04_questions.sql) in SSMS to explore the results, then run the [sample checks](sql/05_verify.sql).

### Open the dashboard

Download or clone the **whole repository**. Open `powerbi/Roastline.pbip` in a Power BI Desktop version with project support, then select **Refresh**. The model includes aggregated data as Power Query tables and needs no external credentials. [Report notes](docs/metrics.md#power-bi) explain the two pages, filter scope and validation performed.
