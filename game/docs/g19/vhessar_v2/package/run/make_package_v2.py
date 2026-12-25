#!/usr/bin/env python3
"""ORCH M6: build the v2 handoff package and README index, then zip it.
    python3 make_package_v2.py
Writes /home/claude/vh18/v2/package/vhessar_ground_army_v2/ and vhessar_ground_army_v2.zip."""
import glob, json, os, shutil, subprocess, zipfile

GAME = "/home/claude/loganlewisw1112-create/age-of-modern-war/game"
W = "/home/claude/vh18/v2"
PK = f"{W}/package/vhessar_ground_army_v2"
D = "game/docs/g18/vhessar_v2"
shutil.rmtree(f"{W}/package", ignore_errors=True)
os.makedirs(PK)

# game files
def _skip(d, names):   # scratched designs: keep their concept sheets, docs and model scripts, not their old sprite folders
    if "/scratched" in d.replace("\\", "/"):
        return [n for n in names if os.path.isdir(os.path.join(d, n)) and n not in ("sheets", "tools", "docs", "layouts", "machines_v2a", "machines_v3", "ziggurat_m8a")]
    return []
shutil.copytree(f"{GAME}/docs/g18/vhessar_v2", f"{PK}/{D}", ignore=_skip)
os.makedirs(f"{PK}/game/tools/art/vh2r")
arts = sorted(glob.glob(f"{GAME}/tools/art/g18_vh2_*")) + [f"{GAME}/tools/art/g18_vh_refs.gd"]
for f in arts:
    shutil.copy(f, f"{PK}/game/tools/art/")
shutil.copy(f"{GAME}/tools/art/vh2r/vh2r.c", f"{PK}/game/tools/art/vh2r/")

# run record
R = f"{PK}/run"
os.makedirs(R)
for f in ["GOAL.md", "CONTRACTS.md", "LOCKS.md", "ROSTER.md", "BUILDER_BRIEF.md", "BUILDER_BRIEF_M7.md", "SPRITE_BRIEF.md", "REVIEW_BRIEF.md",
          "verify_v2.py", "rebuild_v2.sh", "shotlists_v2.json", "make_package_v2.py", "build_site_v2.py"]:
    shutil.copy(f"{W}/{f}", f"{R}/{f}")
shutil.copy("/home/claude/vh18/INCIDENTS.md", f"{R}/INCIDENTS.md")
shutil.copytree(f"{W}/evidence", f"{R}/evidence")
os.makedirs(f"{R}/reviews")
for f in sorted(glob.glob(f"{W}/reviews/m5/*.md")) + [f"{W}/reviews/m5/verdicts.json"] + \
        sorted(glob.glob(f"{W}/reviews/m5/*_fix_compare.png")) + sorted(glob.glob(f"{W}/reviews/m5/*_fix2_compare.png")):
    shutil.copy(f, f"{R}/reviews/")
os.makedirs(f"{R}/reviews/m8")
for f in sorted(glob.glob(f"{W}/reviews/m8/*.md")):
    shutil.copy(f, f"{R}/reviews/m8/")
os.makedirs(f"{R}/reviews/m7")
for f in sorted(glob.glob(f"{W}/reviews/m7/*.md")) + sorted(glob.glob(f"{W}/reviews/m7/*_fix_compare.png")) + sorted(glob.glob(f"{W}/reviews/m7/*_sweep.png")):
    shutil.copy(f, f"{R}/reviews/m7/")
os.makedirs(f"{R}/board")
shutil.copy(f"{W}/board/board.jsonl", f"{R}/board/board.jsonl")
shutil.copytree("/home/claude/vh18/ref", f"{R}/ref")

shot = json.load(open(f"{GAME}/docs/g18/vhessar_v2/shotlists.json"))
order = [k for k in shot if not k.startswith("_")]
NUNITS = len(order)
ver = json.load(open(f"{W}/reviews/m5/verdicts.json"))

def vline(u):
    for p in (f"{W}/evidence/m8/{u}-verify.log", f"{W}/evidence/m6/{u}-verify.log"):
        if os.path.isfile(p):
            return [l for l in open(p).read().strip().splitlines() if l.startswith("VERIFY")][-1]
    return "NOT RUN"

rows, nsets, npng, ngif = [], 0, 0, 0
names = {}
spec = open(f"{GAME}/docs/g18/vhessar_v2/SPEC_v2.md").read()
sec = spec[spec.index("## 2. Roster v2"):spec.index("## 3.")]
specrows = [l for l in sec.splitlines() if l.startswith("| ") and not l.startswith("| Unit") and not l.startswith("|---") and "SCRATCHED" not in l]
for u, row in zip(order, specrows):
    nm = row.strip("|").split("|")[0].strip().split(" (")[0]
    man = json.load(open(f"{PK}/{D}/{u}/{u}_manifest.json"))
    s = len(man["sheets"])
    png = len([f for f in os.listdir(f"{PK}/{D}/{u}") if f.endswith(".png")])
    gif = len(os.listdir(f"{PK}/{D}/{u}/preview"))
    nsets += s; npng += png; ngif += gif
    sheet = {"fang": "pilots/fang_v2_concept.png", "shedu": "pilots/shedu_v2r2_concept.png",
             "lancer": "sheets/lancer_v3_concept.png", "strider": "sheets/strider_v3_concept.png", "throne_sled": "sheets/throne_sled_v3_concept.png", "sentinel_obelisk": "sheets/sentinel_obelisk_v3_concept.png", "ai_ziggurat": "sheets/ai_ziggurat_m8r3c_concept.png",
             **{m: f"sheets/{m}_m8_concept.png" for m in ("ai_trooper", "ai_ravager", "ai_stalker", "viper_tactician", "viper_marksman", "viper_heavy", "viper_shade", "viper_breacher")}}.get(u, f"sheets/{u}_v2_concept.png")
    rows.append(f"| {nm} | `{u}` | {shot[u]['group']} | {s} | {png} | {gif} | `{D}/{sheet}` | `{D}/{u}.md` | {vline(u)} | {ver[u]['v']} |")

readme = f"""# Vhessar ground army v2: handoff package

The redesigned Vhessar ground army for Age of Modern War: {NUNITS} units, art and animation only.
- 12 caste infantry, 5 Viper special forces, 5 war-beasts, 4 AI war-machines (Lattice Trooper, Ravager, Fang Stalker,
  Ushumgal War-Titan). Ummu was scratched by the owner; its files, the old slithering and hovering machines and the
  rejected War Ziggurat r1 are in `game/docs/g18/vhessar_v2/scratched/`.
- Built from the v2 interview: 9-11 ft hooded serpent-predators, caste shown by hood shape (no horns), one beast
  bloodline. The 4 AI war-machines and the Viper caste follow the M8 interview (AQ1-AQ7, WQ0-WQ3) and the
  Ushumgal interview (ZQ1-ZQ8): military mechs with carved serpent sigils, runes, rivets, multi-lens sensor faces
  (never one eye) and real weapon anatomy; the Ushumgal folds its cobra hood at rest so its 4 riders show.
- Each unit was approved by the owner as a concept sheet first. The sprites are rendered from that same model with the
  game's Godot 4.7 pipeline: 8 facings, true scale, team masks, @2x sheets, icons, a GIF per set, contact sheets.
- Every unit passes the verifier and was accepted by an independent reviewer (0 REJECT). Open notes are in
  `run/reviews/`, `run/reviews/m7/` (scratched hovering machines) and `run/reviews/m8/` (M8 units).
- v1 (`docs/g18/vhessar/`) is untouched and stays as the rollback.

**Start here:**
- `{D}/lineup_2x.png`: every unit at true scale beside Human A and Machine.
- `{D}/contact_all.png`: all {NUNITS} units on one page.
- `{D}/sheets/` and `{D}/pilots/`: the approved concept sheets.
- Each unit's `preview/showcase.gif`.

## Index

### Design and handoff
| File | What it is |
|---|---|
| `{D}/SPEC_v2.md` | Owner answers Q1-Q14, the Shedu/Lancer redesign answers, the machine redesign 3 answers MQ1-MQ9, roster with traces, change log vs v1, status |
| `{D}/shotlists.json` | Machine-readable roster: sets, kinds, minimum frames, sizes |
| `{D}/CLAUDE_CODE_PROMPT.md` | Paste-ready prompt for your coding agent to add this art to the repo (art only, no wiring) |
| `{D}/pilots/rejected_r1/` | The first Shedu and Lancer pilots you rejected, kept for the record |
| `{D}/scratched/` | Scratched designs, kept for the record: Ummu (doc + concept sheet) and the old slithering machines (concept sheets, docs, model scripts). Their old sprite folders are left out of this package to keep it small. |

### Faction sheets
| File | What it is |
|---|---|
| `{D}/lineup_1x.png`, `{D}/lineup_2x.png` | Idle frame 0 of all {NUNITS} units at true scale, beside the Human A trooper and the Machine Brute, Vault Spider and Mega Walker |
| `{D}/castes_1x.png`, `{D}/castes_1x_zoom4.png` | The 12 infantry at game zoom, grouped by hood: huge circlet hood, wide war-hood, narrow priest hood, ragged frill |
| `{D}/contact_all.png` | All {NUNITS} units: idle and the signature move |
| `{D}/palette_check.txt` | Machine key-colour pixel scan and material palette check |

### Units ({NUNITS} units, {nsets} animation sets, {npng} PNGs, {ngif} GIFs)
Each unit folder holds:
- the 1x sheet, @2x sheet, team mask and @2x mask for every set (rows are facings 0-7, columns are frames);
- `<id>_icon.png`;
- `<id>_manifest.json` (cell, pivot, fps, loop, hold_last);
- `<id>_contact.png`;
- `preview/<set>.gif` for every set, plus `turn_8_facings.gif` and `showcase.gif`.

| Unit | id | Group | Sets | PNGs | GIFs | Approved concept sheet | Doc | Final verify | Review |
|---|---|---|---|---|---|---|---|---|---|
""" + "\n".join(rows) + f"""

### Generators (`game/tools/art/`)
| File | What it is |
|---|---|
| `game/tools/art/g18_vh2_kit.gd` | Shared v2 kit: palettes, tube/blob/hood primitives, the predator body |
| `game/tools/art/g18_vh2_hard.gd`, `game/tools/art/g18_vh2_gear.gd` | Hard-surface shards, blades, spikes, torn membranes; straps, studs, skulls, kilts, glaives |
| `game/tools/art/g18_vh2_<group>_lib.gd` | Shared models per group: armour, robes, harness, beasts_a, beasts_b; `g18_vh2_mech_lib.gd` for the M8 AI war-machines and `g18_vh2_viper_lib.gd` for the Viper caste (`g18_vh2_ai_lib.gd` belongs to the scratched hovering machines) |
| `game/tools/art/g18_vh2_<id>.gd` (one per unit) | Each unit's model and poses |
| `game/tools/art/g18_vh2_sheet.gd` | Renders one unit's sheets, masks, icon and manifest: `godot --headless --path game -s tools/art/g18_vh2_sheet.gd -- --unit=<id>` |
| `game/tools/art/g18_vh2_palette_guard.py` | Run after the sheet render: removes stray Machine key colours from blended pixels |
| `game/tools/art/g18_vh2_preview.py` | GIFs and contact sheet per unit |
| `game/tools/art/g18_vh2_lineup.py` | Lineup, hood-caste sheet, all-unit contact page, palette check |
| `game/tools/art/g18_vh2_concept.gd`, `game/tools/art/g18_vh2_export.gd`, `game/tools/art/vh2r/vh2r.c` | Concept-sheet path: scene export and the shaded C renderer used for the approved sheets |
| `game/tools/art/g18_vh_refs.gd` | Reference renders (Machine and Human A) for the side-by-side sheets |

### Run record (`run/`)
| File | What it is |
|---|---|
| `run/GOAL.md`, `run/CONTRACTS.md`, `run/LOCKS.md`, `run/ROSTER.md` | Squad-run kickoff files: frozen goal and Done-when checks, shared names, path ownership, roster |
| `run/BUILDER_BRIEF.md`, `run/BUILDER_BRIEF_M7.md`, `run/SPRITE_BRIEF.md`, `run/REVIEW_BRIEF.md` | Briefs for the concept builders, sprite builders and reviewers |
| `run/verify_v2.py` | The per-unit acceptance check |
| `run/rebuild_v2.sh` | Final re-render of every unit: sheet, palette guard, previews, verify |
| `run/evidence/m6/` | Final build, guard, preview and verify logs for every unit |
| `run/reviews/` | Independent reviews of the 17 creature units (rev-a to rev-f), re-reviews after fixes, fix before/after crops, `verdicts.json` |
| `run/reviews/m7/` | Independent reviews of the 4 redesigned AI machines (rev-g to rev-k), re-reviews, fix compares and frame sweeps |
| `run/INCIDENTS.md` | What went wrong during the run and the rule added for each |
| `run/board/board.jsonl` | Agent board |
| `run/ref/` | Machine and Human A reference renders used by the preview and lineup tools |
| `run/check_index.py` | `python3 run/check_index.py` confirms this index matches the files |
"""
open(f"{PK}/README.md", "w").write(readme)

open(f"{R}/check_index.py", "w").write('''#!/usr/bin/env python3
"""Confirms README.md's index matches the package: every path it names exists, and the per-unit counts are right."""
import json, os, re, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
t = open("README.md").read(); bad = []
for p in set(re.findall(r"`((?:game|run)/[^`<>*]+?)`", t)):
    if not os.path.exists(p): bad.append("missing " + p)
D = "game/docs/g18/vhessar_v2"
n = 0
NUNITS = len([k for k in json.load(open(f"{D}/shotlists.json")) if not k.startswith("_")])
for line in t.splitlines():
    m = re.match(r"\\| (.+?) \\| `(\\w+)` \\| \\w+ \\| (\\d+) \\| (\\d+) \\| (\\d+) \\|", line)
    if not m: continue
    n += 1
    u, sets, png, gif = m.group(2), int(m.group(3)), int(m.group(4)), int(m.group(5))
    man = json.load(open(f"{D}/{u}/{u}_manifest.json"))
    if len(man["sheets"]) != sets: bad.append(f"{u} sets")
    if len([f for f in os.listdir(f"{D}/{u}") if f.endswith(".png")]) != png: bad.append(f"{u} png")
    if len(os.listdir(f"{D}/{u}/preview")) != gif: bad.append(f"{u} gif")
    if "PASS" not in line: bad.append(f"{u} verify not PASS")
    if "REJECT" in line: bad.append(f"{u} review REJECT")
if n != NUNITS: bad.append(f"unit rows {n} != {NUNITS}")
print("\\n".join(bad) if bad else "INDEX PASS"); sys.exit(1 if bad else 0)
''')
print(subprocess.run(["python3", f"{R}/check_index.py"], capture_output=True, text=True).stdout.strip())
z = f"{W}/package/vhessar_ground_army_v2.zip"
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
    for root, _, fs in os.walk(PK):
        for f in fs:
            p = os.path.join(root, f)
            zf.write(p, os.path.relpath(p, f"{W}/package"))
print("ZIP", z, os.path.getsize(z) // (1 << 20), "MB")
