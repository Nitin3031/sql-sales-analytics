"""Independent checks against the line export, including the right-censored cohorts."""
import csv
from collections import defaultdict
from datetime import date
import unittest

from analyze import ROOT, start


class TestReports(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.db = start()
        cls.addClassCleanup(cls.db.close)
        cls.orders = {}
        with (ROOT / "data" / "sales.csv").open() as f:
            for line in csv.DictReader(f):
                order = cls.orders.setdefault(line["order_id"],
                    [line["buyer_id"], date.fromisoformat(line["sold_on"]), 0, 0])
                net = int(line["list_value"])-int(line["discount"])-int(line["refund"])
                order[2] += net
                order[3] += net-int(line["goods_cost"])-int(line["fee"])
        cls.dates = defaultdict(list)
        for buyer,when,net,_ in cls.orders.values():
            if net > 0:
                cls.dates[buyer].append(when)
        for values in cls.dates.values():
            values.sort()

    def one(self, q):
        return self.db.execute(q).fetchone()

    def test_financials(self):
        totals = len(self.orders),sum(x[2] for x in self.orders.values()),sum(x[3] for x in self.orders.values())
        self.assertEqual(totals,(20595,34263551,10650365))
        for view in ("channels","trade","monthly"):
            self.assertEqual(self.one(f"SELECT SUM(orders),SUM(sales),SUM(contribution) FROM insight.{view}"),totals)
        self.assertEqual(self.one("SELECT SUM(sales),SUM(contribution) FROM insight.products"),totals[1:])
        self.assertEqual(self.one("SELECT SUM(buyers),SUM(sales) FROM insight.segments"),
                         (len(self.dates),totals[1]))
        self.assertEqual(self.one("SELECT COUNT(*) FROM insight.monthly WHERE sale_month=1 AND sales<>ytd_sales"),(0,))
        self.assertEqual(self.one("SELECT COUNT(last_year_sales) FROM insight.monthly"),(12,))
        self.db.execute((ROOT / "sql" / "04_questions.sql").read_text())

    def test_mature_repeat(self):
        mature = [v for v in self.dates.values() if (date(2025,12,31)-v[0]).days>=90]
        repeat = sum(len(v)>1 and (v[1]-v[0]).days<=90 for v in mature)
        self.assertEqual(self.one("SELECT SUM(eligible),SUM(repeat_buyers) FROM insight.repeat_rate"),
                         (len(mature), repeat))
        self.assertEqual(self.one("SELECT COUNT(*) FROM insight.acquisition WHERE eligible=0 AND repeat_90 IS NOT NULL"),(0,))

    def test_cohort_cells(self):
        groups = defaultdict(list)
        for v in self.dates.values():
            groups[v[0].year*12+v[0].month].append({d.year*12+d.month for d in v})
        cells = self.db.execute("SELECT start_year,start_month,age_month,buyers,active_buyers FROM insight.cohorts").fetchall()
        self.assertEqual(len(cells),len(groups)*12)
        for y,m,age,buyers,active in cells:
            first = y*12+m
            self.assertEqual(buyers,len(groups[first]))
            expected = sum(first+age in months for months in groups[first]) if first+age <= 2025*12+12 else None
            self.assertEqual(active,expected,(y,m,age))


if __name__ == "__main__":
    unittest.main()
