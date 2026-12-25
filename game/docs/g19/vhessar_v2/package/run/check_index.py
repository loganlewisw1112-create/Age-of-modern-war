#!/usr/bin/env python3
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
    m = re.match(r"\| (.+?) \| `(\w+)` \| \w+ \| (\d+) \| (\d+) \| (\d+) \|", line)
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
print("\n".join(bad) if bad else "INDEX PASS"); sys.exit(1 if bad else 0)
