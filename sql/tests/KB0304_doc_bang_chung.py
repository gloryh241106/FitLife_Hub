"""Kiểm tra CSV chính và lập bảng IO từ Messages, không kết nối SQL."""
import csv
import re
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[2] / "docs" / "evidence"


def records(path):
    with path.open(encoding="utf-8-sig", newline="") as source:
        return list(csv.DictReader(source))


def verify_load(version):
    folder = ROOT / "P3.05_KB03" / version / "CSV"
    counts = Counter()
    for path in folder.glob("*_summary.csv"):
        detail = records(path.with_name(path.name.replace("_summary", "_requests")))
        for row in records(path):
            if row["Cache"] != "Warm":
                continue
            batch = [item for item in detail if (item["BatchId"], item["Run"]) == (row["BatchId"], row["Run"])]
            assert len(batch) == 40 and {int(item["Invoice"]) for item in batch} == set(range(930030001, 930030041))
            assert Counter(item["Status"] for item in batch) == {"THANH_CONG": 30, "HET_HANG": 10}
            assert all(item["ErrorNumber"] == item["Retries"] == "0" and
                       int(item["Applied"]) == (item["Status"] == "THANH_CONG") for item in batch)
            assert row["Success"] == "30" and row["SoldOut"] == "10" and row["Check"] == "PASS"
            assert row["Version"] == version and int(row["CoveringIndex"]) == (version == "Opt")
            assert row["InitialStock"] == "30" and row["ProductPairs"] == "1" and row["DelayMs"] == "0"
            assert row["FinalStock"] == row["Errors"] == "0" and row["Revenue"] == "4800000" and row["Loyalty"] == "30"
            counts[int(row["Sessions"])] += 1
    assert counts == {2: 2, 10: 2, 20: 2, 40: 2}
    print(version, "PASS 8 Warm x 40")


def summarize_plans():
    folder = ROOT / "KB0304_IO"
    rows = []
    for path in sorted(folder.glob("*.rpt")):
        log = path.read_text(encoding="utf-8-sig")
        reads = re.findall(r", logical reads (\d+)", log)
        # Last outer execution, excluding parse/compile and nested subtotals.
        times = re.findall(r"SQL Server Execution Times:\s+CPU time = (\d+) ms,\s+elapsed time = (\d+) ms", log)
        plans = sorted(folder.glob(path.stem + "-*.sqlplan"), key=lambda p: int(p.stem.split("-")[-1]))
        assert reads and times and plans, path
        for plan in plans:
            assert ElementTree.parse(plan).find(".//{*}RunTimeCountersPerThread") is not None, plan
        rows.append([*path.stem.split("_"), sum(map(int, reads)), *times[-1], len(plans), path.name])
    assert len(rows) == 32
    with (folder / "IO_TIME.csv").open("w", encoding="utf-8-sig", newline="") as dest:
        writer = csv.writer(dest, lineterminator="\n")
        writer.writerow(["KB", "Version", "Run", "Query", "LogicalReads", "CPUms", "ElapsedMs", "Plans", "Messages"])
        writer.writerows(rows)
    print(len(rows), "Messages,", sum(row[-2] for row in rows), "actual plans")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O")
    for name in ("Base", "Opt"):
        verify_load(name)
    summarize_plans()
