"""Fail closed on missing coverage, incomplete measurements or repeatable slowdowns."""
import json
import math
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import sys
import tempfile

FUNCTIONAL = {"Tests/" + name + ".gd" for name in (
    "farm_regression", "architecture", "full_farm", "halfling_home", "menu_layout", "nature_preview")}
BENCH = "Tests/release_performance.gd"
# Microseconds. These are CPU timings, not render times.
BUDGET = dict(orchard_access=6000, root_dawn=1000, normal_walk=3000, full_walk=6000, normal_menu=100000, full_menu=100000,
              normal_save=10000, full_save=10000, rain=12000, snow=12000, pet=5000, human_tick=6000, hills_tick=6000, ridge_dawn=6000, ridge_crossing=6000, human_stride=6000, market_human=6000, market_hills=6000, halfling_stride=6000, mangalitsa_walk=6000, pond_walk=6000, hills_herds=6000, pig_litters=1000, goat_pair=1000, shelter_rain=6000, duck_swim=6000, duck_pickup=6000, family_dawn=15000, well_round=6000, thirsty_herd=6000, stock_pickup=6000, journal=3000, winter_pond=6000, herd_response=6000, feed_gesture=6000, pen_icons=2000, menu_navigation=6000, normal_milling=6000, full_milling=6000, stable_visit=6000)
BUDGET.update(starter_welcome=10000, hills_shipping_visit=3000)
NEW_FEATURE_BUDGET = dict(orchard_book=3000, orchard_tasks=1000)
LIMIT = 1.10


def coverage(files):
    if any(p.startswith("GodotProject/") and p.endswith((".gd", ".tscn", ".tres", ".godot", ".gdshader")) for p in files):
        if not FUNCTIONAL.intersection(files) or BENCH not in files:
            raise ValueError("Gameplay changes require updated runnable regression AND release performance tests")


def parse(log, orchard=False):
    metrics = {}
    if "ERROR:" in log or "RELEASE BENCH PASS" not in log:
        raise ValueError("Incomplete benchmark or engine error")
    for line in log.splitlines():
        if line.startswith("METRIC "):
            _, name, value = line.split()
            number = float(value)
            if name in metrics or not math.isfinite(number) or number <= 0:
                raise ValueError("Invalid metric " + name)
            metrics[name] = number
    expected = BUDGET.keys() | (NEW_FEATURE_BUDGET.keys() if orchard else set())
    if metrics.keys() != expected:
        raise ValueError("Missing or unexpected metrics " + str(metrics.keys() ^ expected))
    return metrics


def measure(project, orchard=False):
    result = subprocess.run(["godot", "--headless", "--path", str(project), "--script",
                             str(Path(BENCH).resolve())], stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=150)
    print(result.stdout, flush=True)
    result.check_returncode()
    return parse(result.stdout, orchard)


def compare(pairs):
    rows = {}
    for key, budget in (BUDGET | NEW_FEATURE_BUDGET).items():
        if key not in BUDGET and not any(key in b for a, b in pairs):
            continue  # Unit tests for a pre-orchard pair.
        new = statistics.median(b[key] for a, b in pairs)
        has_ref = all(key in a for a, b in pairs)
        if not has_ref and (key in BUDGET or any(key in a for a, b in pairs)):
            raise ValueError("Incomplete paired metric " + key)
        ref = statistics.median(a[key] for a, b in pairs) if has_ref else None
        ratio = statistics.median(b[key] / a[key] for a, b in pairs) if has_ref else None
        rows[key] = dict(base_us=ref, current_us=new, ratio=ratio, budget_us=budget,
                         passed=new <= budget and (ratio is None or ratio <= LIMIT))
    return rows


def gate(base, report):
    changed = subprocess.check_output(["git", "diff", "--name-only", "--diff-filter=ACMRT",
                                       base, "HEAD"], text=True).splitlines()
    coverage(changed + subprocess.check_output(["git", "diff", "--name-only", "--diff-filter=D",
                                                base, "HEAD", "--", "GodotProject"], text=True).splitlines())
    with tempfile.TemporaryDirectory() as tmp:
        # Only the previous game is used. Both runs share the candidate's scenario and engine.
        archive = Path(tmp) / "base.tar"
        subprocess.run(["git", "archive", "-o", str(archive), base, "GodotProject"], check=True)
        subprocess.run(["tar", "-xf", str(archive), "-C", tmp], check=True)
        ref = Path(tmp) / "GodotProject"
        current = Path("GodotProject").resolve()
        shutil.copytree(current / "Art/Kenney", ref / "Art/Kenney", dirs_exist_ok=True)
        subprocess.run(["godot", "--headless", "--path", str(ref), "--editor", "--import"],
                       check=True, timeout=180, stdout=subprocess.DEVNULL)
        # The candidate must always measure the two new workloads. The old
        # release can omit them only when it predates the Orchard Book.
        orchard_source = ref / "Systems/OrchardState.gd"
        ref_orchard = orchard_source.is_file() and "static func book_lines(" in orchard_source.read_text()
        for i in range(5):
            if i % 2:
                new, old = measure(current, True), measure(ref, ref_orchard)
            else:
                old, new = measure(ref, ref_orchard), measure(current, True)
            report["pairs"].append([old, new])
            rows = compare(report["pairs"])
            report["metrics"] = rows
            if i in (2, 4) and all(r["passed"] for r in rows.values()):
                return
    raise ValueError("Performance gate failed: " + ", ".join(k for k, r in rows.items() if not r["passed"]))


if __name__ == "__main__":
    base = sys.argv[1]
    report = dict(base=base, commit=os.getenv("GITHUB_SHA"), pairs=[], metrics={}, passed=False)
    try:
        gate(base, report)
        report["passed"] = True
    except Exception as exc:
        report["error"] = str(exc)
        raise
    finally:
        Path("performance.json").write_text(json.dumps(report, indent=2))
        with open(os.getenv("GITHUB_STEP_SUMMARY", os.devnull), "a") as out:
            print("## Performance against", base[:12], file=out)
            print("|Scenario|Base µs|Candidate µs|Paired change|Budget µs|Result|\n|---|---:|---:|---:|---:|---|", file=out)
            for name, row in report["metrics"].items():
                reference = "New feature" if row["base_us"] is None else f"{row['base_us']:.2f}"
                change = "n/a" if row["ratio"] is None else f"{row['ratio']-1:+.1%}"
                print(f"|{name}|{reference}|{row['current_us']:.2f}|{change}|{row['budget_us']}|{'PASS' if row['passed'] else 'FAIL'}|", file=out)
            if "error" in report:
                print(report["error"], file=out)
