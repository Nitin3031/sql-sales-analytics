"""Rebuild the two Power BI pages from the aggregate CSV reports. No credentials or local paths."""
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
P = ROOT / "powerbi"
MODEL = P / "Roastline.SemanticModel"
REPORT = P / "Roastline.Report"
R = REPORT / "definition"
BASE = "https://developer.microsoft.com/json-schemas/fabric/"
DEF = "item/report/definition/"
INK, DARK, TEAL, RUST, PAPER = "#172E33", "#123F42", "#177268", "#AB4A29", "#F5F4EE"
SCALAR = "#,0"
CURRENCY = '"₹"#,0;("₹"#,0);"₹"0'
PERCENT = "0.0%"


def write(path, content, schema=None):
    if schema:
        content = {"$schema": BASE+schema+"/schema.json", **content}
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(content, indent=2, ensure_ascii=False)+"\n", encoding="utf-8", newline="\n")


def table(name, file, fields, measures):
    # Store values as a typed M literal. A fresh checkout can refresh offline.
    columns, types, numbers = [], [], set()
    for key, label, dtype in fields:
        columns.append({"name": label, "dataType": dtype, "sourceColumn": label,
                        "summarizeBy": "none"})
        types.append(label + (" = text" if dtype == "string" else " = Int64.Type"))
        if dtype != "string":
            numbers.add(key)
    lines = ["let", "    Input = #table(type table [" + ", ".join(types) + "], {"]
    with (ROOT / "reports" / (file+".csv")).open(encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            values = []
            for key, _, _ in fields:
                value = row[key]
                if value == "":
                    values.append("null")
                elif key in numbers:
                    values.append(str(int(value)))
                else:
                    values.append('"' + value.replace('"', '""') + '"')
            lines.append("        {" + ", ".join(values) + "},")
    lines[-1] = lines[-1].rstrip(",")
    lines.extend(["    })", "in", "    Input"])
    return {"name":name, "columns":columns,
            "measures":[{"name":label,"expression":dax,"formatString":fmt} for label,dax,fmt in measures],
            "partitions":[{"name":name,"mode":"import","source":{"type":"m","expression":lines}}]}


def make_model():
    trade = table("Trade","trade",[
        ("sale_year","YearKey","int64"), ("sale_month","MonthNo","int64"),
        ("channel","Channel","string"), ("city","City","string"),
        ("orders","OrderCount","int64"), ("sales","NetINR","int64"),
        ("contribution","ContributionINR","int64"), ("fee","FeesINR","int64"),
        ("refund","RefundINR","int64"), ("discount","DiscountINR","int64"),
        ("goods_cost","CostINR","int64"), ("units","Units","int64"), ("returned","Returned","int64")],[
        ("Net sales","SUM('Trade'[NetINR])",CURRENCY),
        ("Contribution","SUM('Trade'[ContributionINR])",CURRENCY),
        ("Margin","DIVIDE([Contribution], [Net sales])",PERCENT),
        ("Orders","SUM('Trade'[OrderCount])",SCALAR),
        ("Fees","SUM('Trade'[FeesINR])",CURRENCY),
        ("Refunds","SUM('Trade'[RefundINR])",CURRENCY),
        ("Unit return rate","DIVIDE(SUM('Trade'[Returned]), SUM('Trade'[Units]))",PERCENT),
        ("Contribution per order","DIVIDE([Contribution], [Orders])",CURRENCY)])
    repeat = table("Acquisition","repeat_rate",[
        ("first_channel","Origin","string"),("acquired","NewBuyers","int64"),
        ("eligible","Mature","int64"),("repeat_buyers","Repeated","int64")],[
        ("Paid buyers","SUM('Acquisition'[NewBuyers])",SCALAR),
        ("Eligible buyers","SUM('Acquisition'[Mature])",SCALAR),
        ("Repeat buyers","SUM('Acquisition'[Repeated])",SCALAR),
        ("90 day repeat rate","DIVIDE([Repeat buyers], [Eligible buyers])",PERCENT)])
    segments = table("Groups","segments",[
        ("segment","Segment","string"),("buyers","Customers","int64"),("sales","Spend","int64")],[
        ("Segment sales","SUM('Groups'[Spend])",CURRENCY),("Buyers","SUM('Groups'[Customers])",SCALAR)])
    retention = table("Cohort","cohorts",[
        ("start_year","StartYear","int64"),("start_month","StartMonth","int64"),
        ("age_month","Age","int64"),("buyers","Size","int64"),("active_buyers","Seen","int64")],[
        ("Retention","DIVIDE(SUM('Cohort'[Seen]), CALCULATE(SUM('Cohort'[Size]), "
                     "FILTER('Cohort', NOT ISBLANK('Cohort'[Seen]))))",PERCENT)])
    write(MODEL / "definition.pbism", {"version":"4.0","settings":{}}, "item/semanticModel/definitionProperties/1.0.0")
    write(MODEL / "model.bim", {"name":"Roastline","compatibilityLevel":1567,
          "model":{"culture":"en-US","defaultPowerBIDataSourceVersion":"powerBI_V3",
                   "sourceQueryCulture":"en-US","tables":[trade,repeat,segments,retention]}})
    return {t["name"]:{m["name"] for m in t["measures"]} for t in (trade,repeat,segments,retention)}


def lit(value):
    return {"expr":{"Literal":{"Value":value}}}


def color(code):
    return {"solid":{"color":lit("'"+code+"'")}}


def box(**properties):
    return [{"properties":properties}]


def build():
    measures = make_model()
    write(P / "Roastline.pbip", {"version":"1.0","artifacts":[{"report":{"path":REPORT.name}}],
          "settings":{"enableAutoRecovery":True}}, "pbip/pbipProperties/1.0.0")
    write(REPORT / "definition.pbir", {"version":"4.0","datasetReference":{"byPath":{"path":"../"+MODEL.name}}},
          "item/report/definitionProperties/2.0.0")
    write(R / "version.json", {"version":"2.0.0"}, DEF+"versionMetadata/1.0.0")
    write(R / "report.json", {"themeCollection":{"baseTheme":{"name":"CY24SU10","reportVersionAtImport":"5.59",
          "type":"SharedResources"}}}, DEF+"report/2.0.0")
    pages = ["f4c60000000000000001","f4c60000000000000002"]
    write(R / "pages" / "pages.json", {"pageOrder":pages,"activePageName":pages[0]}, DEF+"pagesMetadata/1.0.0")
    for i,label in enumerate(["01  Channel economics  •  INR","02  Customer retention  •  Dec 2025"]):
        path = R / "pages" / pages[i]
        write(path / "page.json", {"name":pages[i],"displayName":label,"displayOption":"FitToPage",
              "height":720,"width":1280,"objects":{"background":box(color=color(PAPER),transparency=lit("0D"))}},
              DEF+"page/2.0.0")

        def visual(index, kind, title, layout, tab, roles, tint=TEAL, sort=None):
            x,y,w,h = layout
            key = f"{1000+i*100+index:020x}"
            def field(item):
                kind = "Measure" if item in measures[tab] else "Column"
                return {kind:{"Expression":{"SourceRef":{"Entity":tab}},"Property":item}}
            state = {}
            for role,items in roles.items():
                state[role] = {"projections":[{"field":field(item),"queryRef":tab+"."+item,
                                               "nativeQueryRef":item} for item in items]}
            query = {"queryState":state}
            if sort:
                query["sortDefinition"] = {"sort":[{"field":field(sort),"direction":"Ascending"}]}
            container = {"background":box(show=lit("true"),color=color("#FFFFFF"),transparency=lit("0D")),
                         "title":box(show=lit("true"),text=lit("'"+title+"'"),fontColor=color(INK),
                                     fontSize=lit("13D"),alignment=lit("'left'"))}
            properties = {}
            if kind == "card":
                properties = {"labels":box(color=color(tint),fontSize=lit("25D")),
                              "categoryLabels":box(show=lit("false"))}
            if kind in ("clusteredBarChart", "clusteredColumnChart", "lineChart"):
                properties = {"dataPoint":box(defaultColor=color(tint))}
            obj = {"name":key,"position":{"x":x,"y":y,"z":index,"width":w,"height":h,"tabOrder":index},
                   "visual":{"visualType":kind,"query":query,"objects":properties,
                             "visualContainerObjects":container,"drillFilterOtherVisuals":True}}
            write(path / "visuals" / key / "visual.json",obj,DEF+"visualContainer/2.1.0")

        if i==0:
            for j,metric in enumerate(["Net sales","Contribution","Margin","Orders"]):
                visual(j,"card",metric,(24+j*312,20,296,112),"Trade",{"Values":[metric]},DARK)
            visual(4,"clusteredBarChart","Net sales by channel",(24,148,480,250),"Trade",
                   {"Category":["Channel"],"Y":["Net sales"]})
            visual(5,"clusteredBarChart","Contribution per order",(520,148,460,250),"Trade",
                   {"Category":["Channel"],"Y":["Contribution per order"]},RUST)
            visual(6,"slicer","Year",(996,148,260,122),"Trade",{"Values":["YearKey"]})
            visual(7,"slicer","City",(996,286,260,410),"Trade",{"Values":["City"]})
            visual(8,"lineChart","Monthly sales by year",(24,414,480,282),"Trade",
                   {"Category":["MonthNo"],"Series":["YearKey"],"Y":["Net sales"]},TEAL,"MonthNo")
            visual(9,"tableEx","Fees and returns",(520,414,460,282),"Trade",
                   {"Values":["Channel","Fees","Refunds","Unit return rate"]})
        else:
            for j,metric in enumerate(["Paid buyers","Eligible buyers","Repeat buyers","90 day repeat rate"]):
                visual(j,"card",metric,(24+j*312,20,296,112),"Acquisition",{"Values":[metric]},DARK)
            visual(4,"clusteredColumnChart","90-day repeat rate by first channel",(24,148,528,264),
                   "Acquisition",{"Category":["Origin"],"Y":["90 day repeat rate"]},RUST)
            visual(5,"lineChart","Active share by month since first paid order",(568,148,688,264),
                   "Cohort",{"Category":["Age"],"Y":["Retention"]},TEAL,"Age")
            visual(6,"clusteredBarChart","Net sales by RFM segment",(24,428,528,268),"Groups",
                   {"Category":["Segment"],"Y":["Segment sales"]})
            visual(7,"tableEx","Customer groups at 31 December 2025",(568,428,688,268),"Groups",
                   {"Values":["Segment","Buyers","Segment sales"]})


if __name__ == "__main__":
    build()
