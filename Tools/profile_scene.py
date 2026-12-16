"""Diagnostic only: compare identical seeded scene phases across refactor commits.
No production files or release gate thresholds are changed. Instrument temporary archives.
"""
import json
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
import tempfile

VERSIONS = {
    "release": "e483af90c79ae5b9da25773f3f339d89c4101a3d",
    "models": "edc415569eb9d8c77a076075cbcce124b0e531c0",
    "animation": "0770f8c2a15d7e3f9aafbd1e91ded9bc8e5bb83b",
    "camera": "e9b446318f829a41e35be73f0851f45cfa0b00f7",
    "typed": "bc8c714d60adae0329cd4fee635a977f10f3a8ef",
}
# Each marker begins the next phase; the interval before the first marker is
# positioning, avatar animation, model sync and pond outing.
MARKERS = [
    ("avatar_and_sync", "\tupdate_bird_care(delta)"),
    ("poultry", "\tupdate_pigs(delta)"),
    ("pigs", "\tif pond_guests and farm.clock>=next_pond_frame:"),
    ("pond", "\tupdate_cow_models(delta)"),
    ("cattle", "\tupdate_sheep_models(delta)"),
    ("sheep_and_reactions", "\tupdate_lighting()"),
    ("lighting_and_egg_display", "\tupdate_trade_displays()"),
    ("trade_and_cosmetics", "\t# Tool actions sync affected beds, dawn and explicit world refreshes sync all."),
    ("bed_sync", None),
]
PHASES = [name for name, _ in MARKERS] + ["camera"]

def instrument(path):
    source = path.read_text()
    match = re.search(r"^func update_scene\(delta: float\) -> void:\n(?:\t[^\n]*\n|\n)*", source, re.M)
    if not match:
        raise ValueError("Missing update_scene")
    body = match.group().rstrip()
    entry = "\tupdate_season_visuals()"
    if body.count(entry) != 1:
        raise ValueError("Unexpected scene entry")
    body = body.replace(entry, "\tvar probe_start:=Time.get_ticks_usec()\n" + entry, 1)
    for i, (_, marker) in enumerate(MARKERS):
        if marker is None:
            marker = ("\tFarmCamera.update_tracking(self,uv,delta)" if "\tFarmCamera.update_tracking(self,uv,delta)" in body
                      else "\tvar viewport_size := get_viewport().get_visible_rect().size")
        if body.count(marker) != 1:
            raise ValueError("Ambiguous phase: " + marker)
        body = body.replace(marker, f"\tprobe_totals[{i}]+=Time.get_ticks_usec()-probe_start\n\tprobe_start=Time.get_ticks_usec()\n" + marker, 1)
    body += "\n\tprobe_totals[9]+=Time.get_ticks_usec()-probe_start\n\tprobe_frames+=1\n\n"
    fields = "var probe_totals:Array[int]=[" + ",".join(["0"]*len(PHASES)) + "]\nvar probe_frames:int=0\n\n"
    path.write_text(source[:match.start()] + fields + body + source[match.end():])

def run():
    data = {}
    root = Path.cwd()
    driver = str(root / "Tests/profile_scene.gd")
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        projects = {}
        for label, sha in VERSIONS.items():
            dest = tmp / label
            dest.mkdir()
            subprocess.run(["git", "fetch", "--no-tags", "--depth=1", "origin", sha], check=True)
            tar = dest / "project.tar"
            subprocess.run(["git", "archive", "-o", str(tar), sha, "GodotProject"], check=True)
            subprocess.run(["tar", "-xf", str(tar), "-C", str(dest)], check=True)
            project = dest / "GodotProject"
            projects[label] = project
            shutil.copytree(root / "GodotProject/Art/Kenney", project / "Art/Kenney", dirs_exist_ok=True)
            instrument(project / "FarmWorld3D.gd")
            subprocess.run(["godot", "--headless", "--path", str(project), "--editor", "--import"],
                           check=True, timeout=180, stdout=subprocess.DEVNULL)
            data[label] = {}
        order = list(VERSIONS)
        for trial in range(3):
            for label in order if trial % 2 == 0 else reversed(order):
                env = dict(os.environ, XDG_DATA_HOME=str(tmp / f"data-{label}-{trial}"))
                result = subprocess.run(["godot","--headless","--path",str(projects[label]),"--script",driver],
                                        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, timeout=150)
                print(label, trial, result.stdout, flush=True)
                result.check_returncode()
                if re.search(r"SCRIPT ERROR|Parse Error|Failed to load script", result.stdout):
                    raise ValueError("Engine error in diagnostic")
                seen = set()
                for line in result.stdout.splitlines():
                    if not line.startswith("PROFILE "):
                        continue
                    row = json.loads(line[8:])
                    scenario = row["scenario"]
                    if scenario in seen or row["frames"] != 1200 or len(row["phase_us"]) != len(PHASES):
                        raise ValueError("Incomplete diagnostic scenario")
                    seen.add(scenario)
                    data[label].setdefault(scenario, []).append(row)
                if seen != {"human_normal", "human_full", "hills_full"}:
                    raise ValueError("Missing diagnostic scenario")
        report = {}
        for label, scenarios in data.items():
            report[label] = {}
            for scenario, rows in scenarios.items():
                report[label][scenario] = {"frame_us": statistics.median(row["frame_us"] for row in rows),
                    **{phase: statistics.median(row["phase_us"][i] for row in rows) for i, phase in enumerate(PHASES)}}
        print(json.dumps(report, indent=2))
        Path("scene-profile.json").write_text(json.dumps({"versions": VERSIONS, "raw": data, "median": report}, indent=2))
        with open(os.environ.get("GITHUB_STEP_SUMMARY", os.devnull), "a") as out:
            for scenario in ("human_normal", "human_full", "hills_full"):
                print("### " + scenario + " (µs/frame, diagnostic instrumentation)", file=out)
                print("|Phase|"+"|".join(VERSIONS)+"|",file=out)
                print("|---|"+"---:|"*len(VERSIONS),file=out)
                for key in ["frame_us"] + PHASES:
                    print("|"+key+"|"+"|".join(f"{report[label][scenario][key]:.2f}" for label in VERSIONS)+"|",file=out)

if __name__ == "__main__":
    run()
