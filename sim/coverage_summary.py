"""Compare Verilator coverage points from two runs of the same lab model."""

import argparse
import json
import re
from pathlib import Path


RTL_FILES = ("rtl/apb_master.sv", "rtl/apb_slave.sv", "rtl/apb_lab_top.sv")
METRICS = ("line", "branch", "toggle")
RECORD = re.compile(r"C '(.*)' (\d+)")


def read_points(path):
    points = {}
    with path.open(encoding="utf-8") as data_file:
        if data_file.readline().strip() != "# SystemC::Coverage-3":
            raise ValueError(f"{path}: unexpected Verilator coverage format")
        for record in data_file:
            match = RECORD.fullmatch(record.rstrip("\r\n"))
            if not match:
                raise ValueError(f"{path}: invalid coverage record")
            fields = dict(field.split("\x02", 1) for field in match[1].split("\x01") if field)
            if fields.get("t") not in METRICS:
                continue
            filename = fields["f"].replace("\\", "/")
            for source in RTL_FILES:
                if filename == source or filename.endswith("/" + source):
                    fields["f"] = source
                    break
            else:
                continue
            key = tuple(sorted(fields.items()))
            if key in points:
                raise ValueError(f"{path}: duplicate RTL point {key}")
            points[key] = int(match[2])
    return points


def sort_key(point):
    return point["file"], point["line"], point["metric"], point["description"]


def compare(baseline, extended):
    if baseline.keys() != extended.keys():
        raise ValueError("The two runs do not have the same instrumented RTL points")
    by_file = {source: {metric: [0, 0, 0] for metric in METRICS} for source in RTL_FILES}
    uncovered = []
    gains = []
    for key, base_hits in baseline.items():
        fields = dict(key)
        extended_hits = extended[key]
        source, metric = fields["f"], fields["t"]
        counters = by_file[source][metric]
        counters[0] += int(base_hits > 0)
        counters[1] += int(extended_hits > 0)
        counters[2] += 1
        point = {
            "file": source,
            "line": int(fields["l"]),
            "metric": metric,
            "description": fields["o"],
            "instance": fields["h"],
        }
        if extended_hits == 0:
            uncovered.append(point)
        if base_hits == 0 and extended_hits > 0 and metric != "toggle":
            gains.append(point)
    totals = {
        metric: [sum(counts[metric][column] for counts in by_file.values()) for column in range(3)]
        for metric in METRICS
    }
    if any(values[2] == 0 for values in totals.values()):
        raise ValueError("The RTL is missing one or more requested coverage metrics")
    return {
        "totals": totals,
        "files": by_file,
        "uncovered": sorted(uncovered, key=sort_key),
        "new_code_points": sorted(gains, key=sort_key),
    }


def describe(hit, total):
    return f"{hit:4}/{total:<4} {100 * hit / total:6.2f}%" if total else "not instrumented"


def print_report(report):
    print("RTL code coverage from Verilator")
    print("Points hit at least once; baseline and extended use the same instrumented model.")
    print("The totals include rtl/ only. A toggle point is one direction on one bit.")
    print()
    print(f"{'Source':24} {'Metric':8} {'Baseline':>17} {'Extended':>17}")
    for source, metrics in (("All RTL", report["totals"]), *report["files"].items()):
        for metric, (before, after, total) in metrics.items():
            print(f"{source:24} {metric:8} {describe(before, total):>17} {describe(after, total):>17}")
    print()
    for title, points in (
        ("Newly hit line and branch points", report["new_code_points"]),
        ("Uncovered points in the extended run", report["uncovered"]),
    ):
        print(title)
        if not points:
            print("  None")
        for item in points:
            print(
                f"  {item['file']}:{item['line']}  {item['metric']}  "
                f"{item['description']}  ({item['instance']})"
            )
        print()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("extended", type=Path)
    parser.add_argument("--json", action="store_true", help="emit coverage counts as JSON")
    args = parser.parse_args()
    report = compare(read_points(args.baseline), read_points(args.extended))
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print_report(report)


if __name__ == "__main__":
    main()
