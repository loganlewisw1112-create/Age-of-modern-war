"""Regenerate handoff/README.md: the units table (family, checks, sets, GIFs) from the manifests and the run logs."""
import json
import os
import re
import sys

sys.path.insert(0, "/tmp/bk")
import blight_shots  # noqa: E402

ROOT = "/tmp/bk/handoff"
FAM = [("Fungal Horrors", "gnasher shelfback blister melter broodcap howler dragger mawroot strangler gnawroot"),
       ("War-bugs", "stinghound retcher rupture flenser stinger mourner pitlurker sunderer weaver cleaver quiller gorer lobber flakmaw delver crusher sower brooder"),
       ("Lashers", "lasher alpha thresher vaulter hatchripper hush"),
       ("Flyers", "swarmer snatcher broodwing drifter dangler"),
       ("Titans", "shroudwalker behemoth maelstrom")]


def status(u):
    """Run both Machine checks fresh on the files as they are now (never trust an old run log)."""
    import subprocess
    run = f"{ROOT}/run"
    out_v = subprocess.run(["python3", "verify_unit.py", u], cwd=run, capture_output=True, text=True).stdout
    out_m = subprocess.run(["python3", "mask_check.py", u], cwd=run, capture_output=True, text=True).stdout
    mv = re.findall(rf"VERIFY {u} (\w+)(?: failures=\d+)? checks=(\d+)", out_v)
    mm = re.findall(rf"MASKCHECK {u} (\w+)", out_m)
    v = f"{mv[-1][0]} checks={mv[-1][1]}" if mv else "not run"
    m = mm[-1] if mm else "not run"
    return v, m


rows, done, total = [], 0, 0
n = 0
for fam, units in FAM:
    for u in units.split():
        total += 1
        mp = f"{ROOT}/game/docs/blight/{u}/{u}_manifest.json"
        if not os.path.exists(mp):
            rows.append(f"| {total} | {u} | {fam} | not built | | | |")
            continue
        man = json.load(open(mp))
        v, m = status(u)
        if v.startswith("PASS") and m == "PASS":
            done += 1
        sets = ", ".join(f"{s['set']} ({len(s['frames'])})" for s in man["sheets"])
        gifs = len(os.listdir(f"{ROOT}/game/docs/blight/{u}/preview"))
        kills = sum(1 for p in man["previews"] if "victim" in p and p.get("lethal", True))
        hits = sum(1 for p in man["previews"] if "victim" in p and not p.get("lethal", True))
        rows.append(f"| {total} | {man['name']} (`{u}`) | {fam} | {v} | {m} | {sets} | {gifs} ({kills} kill, {hits} hit) |")

txt = open(f"{ROOT}/README.md").read()
a = txt.index("## Units")
b = txt.index("## What is in each unit folder")
table = "## Units\n\n| # | Unit | Family | Check | Team-mask check | Animation sets (frames) | GIFs |\n|---|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n\n"
txt = txt[:a] + table + txt[b:]
txt = re.sub(r"\*\*Status:\*\*.*?\n\n", f"**Status:** {done} of {total} units complete (both checks PASS).\n\n", txt, flags=re.S)
# (the fixed sections of README.md are edited in place; only the status line and the units table are generated)
open(f"{ROOT}/README.md", "w").write(txt)
print(f"README: {done}/{total} complete")
