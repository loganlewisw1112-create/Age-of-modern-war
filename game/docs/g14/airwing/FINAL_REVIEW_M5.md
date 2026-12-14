# Final review M5 (rv_m5), 2026-12-11 ~08:00Z
Reviewer rv_m5 built none of this. Read-only on the repo and the package. Evidence: /home/claude/airwing/evidence/m5/rv_m5_*
(verify logs per key, selftest, roster audit, index checks, zip listing, zip-vs-repo CRC, verify freshness). Scripts and crops:
/home/claude/airwing/tmp/rv_m5/ (idx.py, zipcmp.py, chunks.py, candeath.py, check.py = rv_m4c contract check with Zenith v3 added,
contract_zenith.json, grid_zenith.jpg, concept_zenith.jpg, z_zen1.png, z_can1.png, z_lv1.jpg, z_lv2.jpg, l3mask.txt, sfm_out.txt,
z_glare_sweep.jpg, unz/ = unzipped sprites_support.zip). Godot 4.7.2 headless, one run at a time.

## Overall verdict: REJECT (narrow, package index only)
All art and design items PASS. One blocking gap: the README file index no longer matches the PNG files in the package dir
(B4/F1 below), so GOAL check 6 cannot pass as the package stands. Fix = rebuild the index from the files as stored/delivered.

## Part A: per key
| key | verdict | verify (my run, exit 0) |
|---|---|---|
| zenith (v3) | ACCEPT (notes Z1-Z3) | AW_SPRITE_VERIFY sheets=8 cells=688 fail=0 |
| canopy (death after fx_c1) | ACCEPT: C1 FIXED, C2 FIXED | sheets=8 cells=768 fail=0 (repo) and fail=0 from the unzipped copy |
| skyforge_core (new key) | ACCEPT: K1 FIXED | SKYFORGE_VERIFY states=11 sheets=7 frames=33 cells=33 fail=0 |
| skyforge_flightline / heavy_works / recon_lab / logistics_dock / dev_lab / capstone_pad / orbital_gantry | ACCEPT: U1, U2, D1 FIXED | each states=10 sheets=6 frames=29 cells=29 fail=0 |
| skyforge_airfield | ACCEPT (unchanged) | states=6 sheets=4 frames=20 cells=20 fail=0 |
| skyforge (standalone level-1 base) | ACCEPT as documented in README | states=11 sheets=7 frames=43 cells=43 fail=0 |
| composite preview | ACCEPT: K2 FIXED | built by tmp/fx_sf/previews.py from docs/aw/anim/skyforge_<k>/ only |
| glare, stonefall, stonefall_pod (fx_m4b fix, no reviewer had re-checked it) | ACCEPT: G1 FIXED | 608 / 672 / 528 cells, fail=0 |
Module selftest (`--unit=skyforge_recon_lab --selftest`): 3 injected breaks each detected, PASS, exit 0 (V1 from m4c fixed:
the selftest now runs on module keys). Log evidence/m5/rv_m5_skyforge_recon_lab_selftest.log.

### Zenith vs the approved v3 page (art/m4/zenith_v3_concept.png): ACCEPT
- Contract (check.py): 16 facings, 22.5 deg, 8 sheets each with 1x/@2x/mask/@2x mask/shadow/shadow@2x; idle, move, move_reentry,
  attack (turrets), attack_missiles, attack_pd, damage_1..3, death; edge_cells=0 and empty=0 on every sheet; fx cannon_hit 8,
  pd_burst 6, missile_hit 8 frames, all non-empty. Issues: none. Not a mode unit (correct: no mode list in GOAL).
- Weapons blended (pass): grid_zenith.jpg + z_zen1.png (@2x idle_2 r3, tur_3 r3/r6, pd_2 r3, msl_4 r6, tur_2 r10). Turrets sit in
  deck wells and side casemates in hull grey; no light-grey turret boxes, no long barrels, no sponsons, matching the page's
  "after (v3)" panels. near-white px = 0 on hover, cruise, reentry, turrets, pd, damage, death sheets.
- Tracers (pass): tur_3 r3 and r6: tracers leave from the flank casemates on the hull side; pd_2 r3: thin PD/laser lines from the
  flush domes. No spinal cannon on any viewed facing (plain nose cone; page "spinal lance removed 17:14, stays removed").
- No new white spike cones (pass): the only near-white mass is msl_* (max 226 px, msl_6) = thin VLS missile smoke trails climbing
  off the deck (page "VLS lids open and salvo climbing") and wing-bay missiles falling clear: munitions, not cones.
- Z1 (minor, owner/integration) the 3 main nozzles burn amber spikes in turrets/missiles/pd cells but are unlit in idle (hover)
  and move (cruise), so the flames switch on when it starts firing. The page's hover view says "three main nozzles lit". Cosmetic.
- Z2 (owner item, already in README) reentry sheath = bold orange translucent plates around the hull (grid row 3).
- Z3 (owner item NOT in README) "bay doors anim-only (open doors visible only from below)" from s12 (LEDGER 08:05Z) is missing
  from the README's open list.

### Canopy death: ACCEPT (C1, C2 FIXED)
- C1 FIXED. candeath.py (connected components, sprite alpha > 200, fire = red/orange px) over all 56 death cells with fire: 2
  cells still separate, crash_3 r11 (gap 0.2 m) and crash_3 r12 (0.3 m), i.e. 2-3 px, reading as touching; rv_m4c found 16 cells
  at 1.9-6.5 m. z_can1.png (crash_3 r0 :w, crash_4 r0, crash_4 r10, crash_5 r3, crash_3 r8): fireball at the hull edge.
- C2 FIXED. No near-white px painted on crash_3 r0 (:w crop); no fire cell has > 30 near-white px. Two small amber nozzle points
  remain under the hull on r8/r10 (< 60 px): not white, not cones. Hover idle_0 r0 spike stays an owner item (README lists it).

### Skyforge after fx_sf: ACCEPT, GOAL check 4 PASS
- K1 FIXED. skyforge_core is the core building only (hall, tower, radar; z_lv2.jpg last panel), 11 states, 33 cells. The old
  `skyforge` key stays as the standalone level-1 base and README says so.
- K2 FIXED. tmp/fx_sf/previews.py reads only docs/aw/anim/skyforge_<k>/ (core = skyforge_core) and titles the image "from SHIPPED
  keys only"; art/m4/preview_skyforge_complex.png shows one fire truck, one shelter row (5), 4 igloos, 4 tanks: no doubled base.
- K3 FIXED. offset_m in every module manifest (flightline -24,-32; dev_lab 2,-34; heavy_works 28,-32; recon_lab -26,-6;
  logistics_dock 30,-4; capstone_pad 2,28; orbital_gantry 34,24; core 2,-4; airfield 0,0) = the m4c scratch table, plus a
  `complex` block in skyforge_core_manifest.json (origin, compose formula, level_look rule, key list).
- U1 FIXED. Upgrade level steps (sfm_out.txt): 3.35-7.49 % of the cell per step on every module (was 0.20-0.48 %). By eye
  (z_lv1.jpg, z_lv2.jpg): recon lab 2 dishes -> + wing and 3rd dish -> armoured roofs + lamp mast; heavy works 2 cranes -> + tower
  block and 3rd crane -> armoured roofs; gantry tower -> + hangar block -> second block with armoured roofs. Each level reads.
- U2 FIXED. Team mask px L1 -> L3 (l3mask.txt): core 1400 -> 3201, flightline 1108 -> 3092, heavy_works 700 -> 1410, recon_lab
  472 -> 2076, logistics 517 -> 2672, dev_lab 1248 -> 2139, capstone 1969 -> 6678, gantry 2165 -> 3218; stripes visible on the L3
  roofs (magenta in z_lv1/z_lv2).
- D1 FIXED. dev lab active a2: small cyan emitter on a roof stack, no tall beam (z_lv2.jpg first panel).
- GOAL check 4 ("art for every state: construction, idle, producing, each upgrade level, launch"): PASS. Every key verifies
  fail=0 with its states; levels read; runway launch (airfield) and VTOL launch (core) exist. Open owner calls stay as listed in
  README (A2 runway stub, U3 level look via upgrade_N, A1 airfield fixed at L3).

## Part B: package
| item | verdict | evidence |
|---|---|---|
| B4 README index, roster, concept versions, open items | FAIL (index) | rv_m5_index_check.log, rv_m5_index_check2.log |
| B5 sprite zips | PASS | rv_m5_zip_listing.log, rv_m5_zip_vs_repo.log, rv_m5_unzipped_canopy_verify.log |
| B6 check 1 audit + number trace | PASS (notes D1-D3) | rv_m5_roster_audit.log |
| B7 check 3 verify freshness + contact sheets | PASS | rv_m5_verify_freshness.log |
| B8 privacy | PASS | grep scan below |

### B4 README: FAIL (narrow)
- F1 BLOCKING. At 07:50Z the index matched 66/66 (size + SHA-256 prefix; zips checked in pkg_big/). At 07:55Z, with no file mtime
  change, all 33 PNGs in /mnt/user-data/outputs/AoMW_AirWing_M5_final/ (concepts/*, previews/*) are exactly +5770 bytes and
  their hashes differ (rv_m5_index_check2.log). chunks.py: the store (rclone fuse mount of the outputs file store) injected a
  5758-byte `caBX` C2PA (JUMBF "c2pa") chunk after IHDR; pixel chunks unchanged. So the README index does not match the
  package files, and copies sent from the outputs store will likely carry the same chunk. Fix (orch): after the files are in
  their final place (outputs + Downloads), recompute sizes/hashes from the files as read back there, or index the original
  bytes and state that the store adds a C2PA chunk to PNGs; then re-run tmp/rv_m5/idx.py against the delivered copy.
- Pass: no file in the package is missing from the index and nothing indexed is missing (59 files + 7 zips; README excluded).
- Pass: roster = 20 units + Skyforge (Overlord; Flail, Mantaray, Swiftlance, Kestrel; Hammerhead, Chimera, Ravager, Stonefall;
  Glare, Nightjar, Spindle, Faraday, Pinpoint; Veil, Pathmaker, Canopy; Meteor, Zenith, Lodestar). GOAL says 25; the owner
  dropped 5 units 2026-12-10 ~16:12 PT (LEDGER), so 20 + Skyforge is the owner's roster.
- Pass: concept page per unit is the latest approved version (hash match to source): Flail = m4/flail_v2 (shimmer), Swiftlance =
  m4/swiftlance_v2, Zenith = m4/zenith_v3, Ravager = m3r_b/ravager (not Netcaster); all others are their newest m3r_* /
  m3_strike2 / m3_hunt page; Skyforge and Overlord = m3r_a.
- F2 (minor) README still says "_Final checks pending._" (placeholder to replace with this verdict).
- F3 (minor) open-items list is truthful but incomplete: missing Zenith bay doors anim-only (Z3), Zenith nozzles unlit in
  idle/move (Z1), Pathmaker land/deploy sheets pivot on the pad centre (m4b P2), Meteor PD fires forward only / doors hard to see
  (m4b MT2/MT3), Zenith pad fit (D3 below).

### B5 sprite zips: PASS
- 6 sprite zips + art_scripts.zip in pkg_big/. Keys per role: air_superiority = flail, kestrel, mantaray, swiftlance; capstone =
  overlord, skyforge, skyforge_core, skyforge_airfield + 7 modules; dlc = lodestar, meteor, meteor_pod, zenith; ground_strike =
  chimera, hammerhead, ravager, stonefall, stonefall_pod; hunt = faraday, glare, nightjar, pinpoint, spindle; support = canopy,
  pathmaker, veil. All 32 key folders under docs/aw/anim are covered; every path is game/docs/aw/anim/<key>/... (art_scripts:
  game/tools/art/aw_*.gd, all 56 repo aw_*.gd included).
- zipcmp.py: 1498 zip members, CRC + size == repo file, 0 diffs; 0 repo files in those key folders missing from the zips.
- Unzipped sprites_support.zip into tmp/rv_m5/unz (134 MB); `aw_sprite_verify.gd -- --unit=canopy --dir=<unzipped anim dir>`
  (the tool reads --dir as its root, aw_sprite_verify.gd:26): sheets=8 cells=768 fail=0, exit 0.

### B6 GOAL check 1: PASS
- `godot --headless --path . -s tools/aw_roster_audit.gd`: CORE_GAMEPLAY_DEFS 28, ORPHANS 0, ROLE_GAPS 8 (pre-existing human_a
  infantry/antitank gaps), 0 "Content:" lines, units 20, production 20, orphan_defs [], exit 4 (owner-accepted ruling: exit 4
  comes from the 8 pre-existing role gaps + the 60-def bar). Package design/defs_airwing.json and design/aw_roster_audit.gd
  are byte-identical to the repo files.
- Number trace, 10 spot checks vs docs/AIRWING_SPEC.md / LEDGER: Flail hp 560, speed 5.0, cost 760/260/150, train 30
  (DESIGNER_DEFAULT vs a_attack_heli); Hammerhead train 44 (DESIGNER_DEFAULT); Canopy dome_shield_hp 1500, cost 1400/460/380,
  train 46 (DESIGNER_DEFAULT); Zenith cost 3000/950/780, train 70, vls_cells 64 (DESIGNER_DEFAULT); Overlord hp 4800, train 120
  (DESIGNER_DEFAULT), lz_size 8 (ORCH_DEFAULT 2026-12-11); capstone pad vtol_spot 8 = 32 m (spec line 14 + LEDGER 07:45Z ORCH
  DEFAULT); Skyforge size 6, hp 9000, power -90 (spec line 610); size_m all 20 = designer4 measured table (LEDGER 07:10Z ORCH
  DEFAULT, evidence/size_table.md). 10/10 traced.
- D1 (minor) every unit `_note` in defs_airwing.json still quotes the OLD size_m (e.g. Flail "size_m 9.0 m" vs field 12.7);
  designer4 flagged it and left it. Stale text, misleading for integrators.
- D2 (minor) spec "Size: N m across (DESIGNER_DEFAULT ...)" lines now carry measured values that LEDGER logs as an ORCH DEFAULT;
  the tag is wrong; Zenith ART NOTES still say "30 m" vs size_m 31.8.
- D3 (integration/owner) the pad-fit default was applied to Overlord only. Zenith is 31.8 m (larger than the 29.3 m Overlord)
  with lz_size 3 (12 m); 13 of 20 units have lz_size x 4 m < size_m (e.g. Canopy 12 vs 16.0, Pathmaker 12 vs 17.6). The game reads
  lz_size only until size_m lands, so landing-spot sizing is undecided for these.

### B7 GOAL check 3: PASS
- Every one of the 32 keys has a verify log with fail=0 newer than its newest sheet file (rv_m5_verify_freshness.log): 15 from my
  runs (zenith, canopy, 10 skyforge keys, glare, stonefall, stonefall_pod), the rest from rv_m4a/rv_m4b runs after their last
  sheet change.
- 6 contact sheets, one per job (contact_capstone_overlord, contact_air_superiority, contact_ground_strike, contact_hunt,
  contact_support, contact_dlc), built 07:48:25-07:48:48Z, after the last sheet change (zenith 07:45:20Z, skyforge 07:42:15Z).
  Skyforge has preview_skyforge_complex + preview_skyforge_modules in addition.

### B8 privacy: PASS
- grep over package text (md/json/log/gd) for names, mail, passwords, keys/tokens, other projects and family/legal terms: no hit
  (only false positives: "nozzle housings", "tokens" in the budget line). Zip member scan: only game/docs/aw/anim/<key>/*.png|json
  and game/tools/art/aw_*.gd. Notes: reviews contain sandbox paths (/home/claude/...), and docs/LEDGER.md names the owner's
  Downloads path; neither is a secret. Nothing was pushed (out of scope).

## GOAL checks 1-6
| check | verdict | evidence / gap |
|---|---|---|
| 1 design file, loads, audit 0 errors, numbers traced | PASS | audit ORPHANS 0, 0 Content, exit 4 per ruling; 10/10 numbers traced (notes D1-D3) |
| 2 owner approves a concept per unit before sprites | PASS (per LEDGER) | owner approvals logged; packaged pages are the latest approved versions (hash match) |
| 3 full animated sets, verify 0 failures, one contact sheet per job | PASS | 32/32 keys fail=0 with fresh logs; 6 contact sheets |
| 4 Skyforge art for every state | PASS | all 10 skyforge keys fail=0; levels read; L3 team stripes; offsets; composite from shipped keys |
| 5 separate reviewer checks the package | DONE: package REJECT (narrow) | this file |
| 6 handoff in chat + Downloads, README index matches | FAIL (index) / delivery NOT_EXECUTED | F1: 33 PNG sizes/hashes differ from the index after the store added C2PA chunks |

## What the owner/orch should act on
1. Rebuild the README index from the delivered bytes (F1) and replace "_Final checks pending._" (F2); re-run idx.py on the
   Downloads copy after commit.
2. Add the missing open items (F3) and fix the stale size_m text (D1, D2); decide landing-spot sizes for Zenith and the other
   units larger than lz_size x 4 m (D3).
3. Zenith nozzles unlit in idle/move (Z1): accept or relight.

NOT_EXECUTED: delivery to chat and to C:\Users\logan\Downloads (orch's step; I cannot check the Downloads copy); verify from
unzipped copies of the other 5 role zips (CRC match to repo instead); owner-by-eye approval itself (taken from LEDGER); in-game
integration view; per-frame review of every Zenith facing (verify covers all cells; I viewed facings 0, 3, 6, 10 + r3 strips +
@2x zooms).
