#!/usr/bin/env python3
"""Build the v2 review page folder /home/claude/vh18/v2/site from docs/g18/vhessar_v2 (ORCH, M6)."""
import json, os, re, shutil
from PIL import Image

G = "/home/claude/loganlewisw1112-create/age-of-modern-war/game/docs/g18/vhessar_v2"
OUT = "/home/claude/vh18/v2/site"
REV = "/home/claude/vh18/v2/reviews/m5/verdicts.json"
shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT)
shot = json.load(open(f"{G}/shotlists.json"))
order = [k for k in shot if not k.startswith("_")]

# roster rows from SPEC_v2 section 2, same order as the shot list
spec = open(f"{G}/SPEC_v2.md").read()
sec = spec[spec.index("## 2. Roster v2"):spec.index("## 3.")]
rows = [l for l in sec.splitlines() if l.startswith("| ") and not l.startswith("| Unit") and not l.startswith("|---") and "SCRATCHED" not in l]
assert len(rows) == len(order), (len(rows), len(order))
verdicts = json.load(open(REV)) if os.path.isfile(REV) else {}

units, files = [], []
for u, row in zip(order, rows):
    cells = [c.strip() for c in row.strip("|").split("|")]
    title, group, hood, size, design = cells[0], cells[1], cells[2], cells[3], cells[4]
    m = json.load(open(f"{G}/{u}/{u}_manifest.json"))
    os.makedirs(f"{OUT}/u/{u}", exist_ok=True)
    sets = []
    for s in m["sheets"]:
        dst = f"u/{u}/{s['set']}.gif"
        shutil.copy(f"{G}/{u}/preview/{s['set']}.gif", f"{OUT}/{dst}"); files.append(dst)
        sets.append({"n": s["set"], "k": s["kind"], "f": len(s["frames"]), "fps": s["fps"], "hold": s.get("hold_last", False), "g": dst})
    for extra in ["showcase", "turn_8_facings"]:
        shutil.copy(f"{G}/{u}/preview/{extra}.gif", f"{OUT}/u/{u}/{extra}.gif"); files.append(f"u/{u}/{extra}.gif")
    shutil.copy(f"{G}/{u}/{u}_contact.png", f"{OUT}/u/{u}/contact.png"); files.append(f"u/{u}/contact.png")
    cs = {"fang": "pilots/fang_v2_concept.png", "shedu": "pilots/shedu_v2r2_concept.png", "lancer": "sheets/lancer_v3_concept.png", "strider": "sheets/strider_v3_concept.png", "throne_sled": "sheets/throne_sled_v3_concept.png", "sentinel_obelisk": "sheets/sentinel_obelisk_v3_concept.png", **{m: f"sheets/{m}_m8_concept.png" for m in ["ai_trooper","ai_ravager","ai_stalker","viper_tactician","viper_marksman","viper_heavy","viper_shade","viper_breacher"]}, "ai_ziggurat": "sheets/ai_ziggurat_m8r3c_concept.png"}.get(u, f"sheets/{u}_v2_concept.png")
    im = Image.open(f"{G}/{cs}").convert("RGB")
    im.thumbnail((1600, 1600), Image.LANCZOS)
    im.save(f"{OUT}/u/{u}/concept.jpg", quality=86); files.append(f"u/{u}/concept.jpg")
    name = re.sub(r"\s*\(.*?\)\s*", "", title).strip()
    units.append({"id": u, "name": name, "group": shot[u]["group"], "hood": hood, "size": size, "brief": design,
                  "sets": sets, "review": verdicts.get(u, {})})
for f in ["lineup_1x.png", "lineup_2x.png", "castes_1x_zoom4.png", "contact_all.png"]:
    shutil.copy(f"{G}/{f}", f"{OUT}/{f}"); files.append(f)
shutil.copy("/home/claude/vh18/v2/site_index.html", f"{OUT}/index.html"); files.append("index.html")
shutil.copy("/home/claude/vh18/v2/weak.json", f"{OUT}/weak.json"); files.append("weak.json")
json.dump(units, open(f"{OUT}/units.json", "w")); files.append("units.json")
json.dump([{"as": f, "path": f"{OUT}/{f}"} for f in files], open("/home/claude/vh18/v2/site_files.json", "w"))
print(len(files), "files", sum(os.path.getsize(f"{OUT}/{f}") for f in files) // 1024, "KB")
