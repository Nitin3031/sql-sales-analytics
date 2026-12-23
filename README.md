# Why did revenue rise while average order value fell?

Between 2012 and 2013, sales revenue rose **179.86%** while average order value dropped **57.02%**. The biggest change was the mix of orders. In 2012, every recorded order included a bike. By 2013, **54.4% of orders contained no bike** and those orders accounted for just **3.6% of revenue**.

![2013 orders without bikes accounted for 54.4% of orders and 3.6% of revenue.](order-mix.svg)

## The evidence

| Year | Distinct orders | Revenue | Average order value | Orders without bikes |
|---|---:|---:|---:|---:|
| 2011 | 2,216 | 7,075,088 | 3,192.73 | 0 |
| 2012 | 3,269 | 5,842,231 | 1,787.16 | 0 |
| 2013 | 21,287 | 16,349,836 | 768.07 | 11,581 |

An order with a bike averaged 1,624.09 in 2013, down 9.1% from the previous year. An order without one averaged just 50.64. The combined average hides the size of that difference. All amounts use the source data's currency units.

**Recommendation.** Track bike and non-bike orders separately. Review whether product availability or changes in the transaction feed explain the sudden increase in lower-value orders before changing prices. These data alone cannot identify the cause.

## Analysis design

- **Count orders once.** Aggregate each basket before calculating average order value. A bike and two accessories can appear on three lines but count as one order.
- **Keep comparable periods.** Use 2011–2013 for year-over-year comparisons. The extract begins on December 29, 2010 and ends on January 28, 2014.
- **Recover dates conservatively.** Of 19 lines missing dates, 16 match an order and customer with one unambiguous date. These add 4,958 to 2013 revenue. The remaining three lines, worth 34, appear only in the all-time total. A conflicting date fails validation.
- **Compare like products.** Cross join the product catalog with the three reporting years before using `LAG()`. This separates products with declining revenue from products with no recorded sales. Zero sales can also reflect a product entering or leaving the catalog.

## Two reusable reports

| View | Grain | Questions answered |
|---|---|---|
| `retail_bi.customer_report` | One row per customer with a dated purchase | How much did each customer spend, what was the average order value and how recently did they buy? |
| `retail_bi.product_report` | One row per catalog product per full year | How did annual sales compare with the previous year and the mean of earlier years? |

Customer segments use the month boundaries between the first and last dated orders. Under 12 is **New**. At 12 or more, customers who spent over 5,000 are **VIP** and the rest are **Regular**. This is a purchase-history rule, so a one-time buyer stays in New regardless of recency. Recency uses the latest dated order in the extract.

```sql
SELECT product_name, revenue, previous_revenue, yoy_change
FROM retail_bi.product_report
WHERE sales_year = 2013 AND revenue > 0 AND yoy_change < 0
ORDER BY yoy_change, product_name;
```

## Run the analysis

From the repository directory, use Python 3.10 or newer in a virtual environment.

```sh
python -m pip install -r requirements.txt
python run.py
```

The first run downloads the CSVs listed in [sources.json](sources.json) from pinned Git commits and verifies each SHA-256 checksum. The runner caches inputs locally, runs [model.sql](model.sql), executes [15 checks](checks.sql) and prints the [reports](reports.sql). A failed check rolls back the database changes. Later DuckDB runs can work offline. Open `.cache/portfolio.duckdb` to explore the `retail_bi` schema.

### SQL Server option

The source queries use T-SQL. The local DuckDB runner adapts the view declaration and date interval syntax. For SQL Server 2019 or newer, install `pyodbc` and Microsoft ODBC Driver 18, set `PORTFOLIO_ODBC` to a connection string for a scratch database and run `python run.py --sql-server`. Use an account with permission to create schemas, tables and views. This option refuses to overwrite an existing `retail_bi` schema. The reference results below were tested with DuckDB 1.5.6.

## Cross-check the results

Across all dated orders, 1,655 VIP customers accounted for 36.70% of revenue. The product report has 885 rows, covering all 295 products for three years. The yearly product and order totals both equal 29,267,155.

This project reads a fixed three-file sales snapshot. It can run independently of the [six-file warehouse](https://github.com/Nitin3031/sql-data-warehouse). Both snapshots reconcile to 60,398 lines and 29,356,250 in total sales before calendar filtering.
