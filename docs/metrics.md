# How to read the analysis

The observation window covers 1 January 2024 through 31 December 2025. The source is synthetic. The [generator](https://github.com/Nitin3031/sql-data-warehouse/blob/main/tools/generate.py) changes the acquisition mix over time and assigns different fees to each channel. Growth and pricing differences reflect those assumptions.

## Financial views

[Trading SQL](../sql/01_trading.sql) starts with a paid or refunded line from the sales export. The order ID is the counting unit for the financial and loyalty reports. Fully refunded orders still incur the original product costs and channel fees.

| Report | Grain | How to use it |
| --- | --- | --- |
| [trade](../reports/trade.csv) | Month × city × channel | Sum the components before calculating a ratio. |
| [monthly](../reports/monthly.csv) | Calendar month | Compare sales against the same month in the prior year. YTD resets in January. |
| [channels](../reports/channels.csv) | Selling channel | Compare contribution per order and return rates. |
| [products](../reports/products.csv) | SKU | Rank by contribution within family, keeping ties. |
| [repeat_rate](../reports/repeat_rate.csv) | First paid channel | Count the next paid order within 90 days. |
| [repeat_bias](../reports/repeat_bias.csv) | First paid month | Compare observed repeats with mature cohorts. |
| [cohorts](../reports/cohorts.csv) | First paid month × age from 0 to 11 | Measure active share after the first purchase. |
| [segments](../reports/segments.csv) | RFM segment | Review the size, spend and frequency of each group. |

The sales export contains 62,244 units, including 1,996 returned units. List value of ₹38,112,685 less discounts of ₹2,531,393 and refunds of ₹1,317,741 gives **₹34,263,551** in net sales. Product cost of ₹21,310,098 and fees of ₹2,303,088 leave **₹10,650,365** in contribution, or **31.1%** of sales.

Channel margin divides total contribution by total sales. Contribution per order uses all orders, including those fully refunded. The unit return rate is the returned quantity divided by units shipped. Net sales already include discounts and refunds.

## Customer definitions

The [loyalty views](../sql/02_loyalty.sql) keep baskets with positive net sales. The first such order sets the buyer's cohort and original acquisition channel. A first order on 2 October 2025 has 90 days through the end of December. A first order on 3 October does not.

The 90-day rate counts a second purchase within 90 elapsed days. Month-six retention instead asks whether the buyer purchased in the sixth calendar month following acquisition. Within-month repeat orders do not inflate the distinct count. To combine cohorts at a given age, divide the sum of active buyers by the sum of buyers in observable cells. Future cells are blank. Observed cells with no activity are zero.

### RFM rules

Each customer gets three scores as of 31 December 2025. Tied values receive the same score. These business thresholds are assumptions that can be changed and retested.

| Score | Recency in days | Frequency in paid orders | Monetary value in INR |
| ---: | --- | --- | --- |
| 5 | 0–30 | 8 or more | 12,000 or more |
| 4 | 31–60 | 5–7 | 6,500–11,999 |
| 3 | 61–90 | 3–4 | 3,500–6,499 |
| 2 | 91–180 | 2 | 1,500–3,499 |
| 1 | 181 or more | 1 | Below 1,500 |

The first matching rule wins. Champions score at least four on every measure. At risk requires recency of two or below plus frequency and monetary scores of at least three each. Recent first includes a single paid visit within 60 days. Lapsed covers the remaining buyers inactive for over 180 days. Other active includes everyone else.

## Power BI

The first page uses a single trade table. Select a city and year to compare channel economics. The second page uses three independent summaries. First-channel selections affect repeat metrics. Segment selections affect the segment charts. The retention curve uses its own cohort denominators. The summaries do not support channel-specific RFM or retention drilldowns.

The Power BI project contains two pages, 18 visuals, four import tables and 15 DAX measures. Its Power Query tables embed the aggregated exports as a snapshot. To change the inputs, regenerate the reports with `python analyze.py`, close Power BI Desktop, run `python build_report.py`, then reopen and refresh. Rebuilding replaces the generated report definitions. Save custom edits separately.

The project files were checked against [Microsoft's report definitions](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-report). The [semantic model](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-dataset) loaded through Microsoft's Tabular Object Model. Visual rendering and DAX execution in Power BI Desktop remain unverified.
