"""Publish aggregated reports from the included snapshot or from live SQL Server views."""
import argparse
import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent
ORDER = {
    "trade": "sale_year,sale_month,channel,city",
    "monthly": "sale_year,sale_month",
    "products": "family,family_rank,sku",
    "channels": "channel",
    "cohorts": "start_year,start_month,age_month",
    "repeat_bias": "start_year,start_month",
    "repeat_rate": "first_channel",
    "segments": "segment",
}


def start(server=None, database="RoastlineLab", trust=False):
    if server:
        import pyodbc
        if not re.fullmatch("Roastline[A-Za-z0-9_]*", database) or ";" in server:
            raise ValueError("Select your Roastline project database")
        tls = "yes" if trust else "no"
        con = pyodbc.connect(f"DRIVER={{ODBC Driver 18 for SQL Server}};SERVER={server};"
                             f"DATABASE={database};Trusted_Connection=yes;Encrypt=yes;"
                             f"TrustServerCertificate={tls}", autocommit=True)
        con.execute("SELECT TOP (1) * FROM gold.sales")
        if not con.execute("SELECT 1 FROM sys.schemas WHERE name='insight'").fetchone():
            con.execute("CREATE SCHEMA insight")
    else:
        import duckdb
        con = duckdb.connect()
        con.execute("CREATE SCHEMA gold")
        con.execute("CREATE SCHEMA insight")
        con.execute("CREATE TABLE gold.sales AS SELECT * FROM read_csv(?,header=true)",
                    [str(ROOT / "data" / "sales.csv")])
    for path in sorted((ROOT / "sql").glob("0[123]_*.sql")):
        sql = path.read_text(encoding="utf-8")
        if not server:
            sql = sql.replace("CREATE OR ALTER", "CREATE OR REPLACE").replace(
                "DATEDIFF(day,", "date_diff('day',")
        for query in re.split(r"(?im)^GO\s*$", sql):
            if query.strip():
                con.execute(query)
    return con


def export(con, out):
    out.mkdir(exist_ok=True)
    for name, sort in ORDER.items():
        result = con.execute(f"SELECT * FROM insight.{name} ORDER BY {sort}")
        with (out / (name + ".csv")).open("w", newline="", encoding="utf-8") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow([field[0] for field in result.description])
            for row in result.fetchall():
                w.writerow([round(float(x), 4) if x is not None and
                            (col[0].endswith("_pct") or "_per_" in col[0]) else x
                            for col, x in zip(result.description, row)])
    print("Reports:", out)
    for row in con.execute("SELECT channel,orders,sales,contribution FROM insight.channels ORDER BY sales DESC").fetchall():
        print(tuple(row))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--server", help="Read gold.sales in the SQL Server warehouse")
    parser.add_argument("--database", default="RoastlineLab")
    parser.add_argument("--trust-local-cert", action="store_true", help="Local development instance only")
    parser.add_argument("--out", default=ROOT / "reports", type=Path)
    args = parser.parse_args()
    db = start(args.server, args.database, args.trust_local_cert)
    try:
        export(db, args.out)
    finally:
        db.close()
