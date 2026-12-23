# viper_breacher (Viper Breacher): M8 FIRST review (r8i, two-key; I built none of it) - 2026-12-12

**Verdict: ACCEPT with notes** (0 REJECT findings. 4 rulings, 4 notes.) The 3D sweep re-run matches the builder byte for byte (end of file).

Inputs: concept `sheets/viper_breacher_m8_concept.png`; doc `$G/docs/g18/vhessar_v2/viper_breacher.md`; handoff
`board/handoff/s12b.md`; board seq 340 (sweep.gap), 365 (ledger.screen_horn_triage), 518 (sweep.gap2), 588/589 (s12b done/handoff);
sheets `$G/docs/g18/vhessar_v2/viper_breacher/` (05:45-05:50). Crop tools: `reviews/m8/r8i/tiles.py`, `comp.py`, `zoom.py`.

## Re-run numbers (mine vs builder)
| Check | r8i | Builder s12b (seq 588, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_breacher PASS checks=179`, exit 0 (`reviews/m8/viper_breacher-verify.log`) | PASS 179 | yes: `diff` shows only 2 Pillow DeprecationWarning lines on stderr (my log also captures stderr) |
| sweep `scratch/s12b_sweep.gd` from $G (`-- reviews/m8/r8i viper_breacher`), rc 0 | 42 set frames: horn3D 0, upright geo 0, strut FAIL 0, screen horn 4 (FX) | 42 set frames: horn3D 0, upright geo 0, strut FAIL 0 (48 WARN), screen horn 4 frames, all FX | yes, JSON byte-identical (cmp), log identical |

## Rulings and findings (set / facing (row) / frame)
1. **Ruling: shotgun_blast frames 2-3, facing 5 (FX screen horn) = NOT a horn, ACCEPT.** Frame 2: the muzzle flash is a round lime
   orb (about 6 px @2x) sitting on the hood top for one frame. Frame 3: the pellet cone is 5-6 short lime streaks fanning up and
   out, detached 6-14 px @2x above the hood, one frame. Facing 6 frame 3: the same streaks up-right, detached and clear of the hood.
   It is round or scattered, glowing, 0.1 s each (10 fps). Nothing upright is attached to the hood, and nothing is paired.
   Crops: `reviews/m8/viper_breacher-r8i-headzoom-2x_x2.png` (cells shotgun_blast r5 f2, r5 f3, r6 f3),
   `reviews/m8/viper_breacher-r8i-blast_f0-4+strike_f0-5-2x_r0-7.png` (rows 5-6), `reviews/m8/viper_breacher-r8i-shotgun_blast-1x_x2.png`.
2. **Ruling: breach_charge frames 4-5 blast cloud (worst facing 4, 2.28 m per builder) = NOT a horn, ACCEPT, with a note.**
   Frame 5, facings 4-6: the blast sphere (about hood-sized) sits over or on the hood. Thin radial rays come out of it, and one is
   near-vertical, about 15-20 px @2x (about 0.75-1 m), rising from the sphere top straight above the hood in facing 5 (also facing 4).
   Two long flat lime shards point up-right. It reads as an explosion: a broad bright sphere, rays at many angles, ground rings
   and debris, for 2 frames (0.22 s at 9 fps). It is unlike the owner's rejected horn reads (persistent upright geometry or a
   thin line held for 0.7 s, Shade F1). Notes: (a) the vertical ray over the hood in facing 5 frame 5 is the nearest thing to a
   spike in this unit. Dropping or tilting that one ray is an optional cleanup (ORCH call, not a fix order). (b) The two long
   shards point up-right on screen in ALL 8 facings, so they do not follow the facing (screen-fixed). Crops: headzoom cells
   breach_charge r4 f4, r4 f5, r5 f5; `reviews/m8/viper_breacher-r8i-breach_f1245+guard_f03+death_f2-5-2x_r0-7.png` (columns
   breach f4-f5); `reviews/m8/viper_breacher-r8i-breach_charge-1x_x2.png`.
3. **Ruling: glaive_guard facing 5, the bar near head level = NOT a horn, ACCEPT.** In frames 0-3 the parry bar comes out of the
   hood's RIGHT side at jaw / lower-hood height. It runs near horizontal, sloping slightly down to the right, with a pale tip, and it
   stays below the hood-top line in every frame. Facing 6 is the same, lower. Facing 4: a level bar across the chest on both sides.
   The read is a lateral spike at head height seen from behind. It is level, not upright. Crops: headzoom cells glaive_guard r4
   f0-3 and r5 f0-3; the composite above (columns glaive f0/f3); `reviews/m8/viper_breacher-r8i-glaive_guard-1x_x2.png`.
4. **Faithfulness: the glaive_strike sweep round the right and the straighter stance vs panel 2 = ACCEPT, with a note.** The panel
   is a low crouched lunge (body near horizontal) with the glaive flat and a flat venom ring. The sprite keeps the level glaive and
   the flat lime ring (frames 2-3, all facings), plus open jaws in facings 0-2. It loses the crouched lunge: at 1x the strike reads
   as a STANDING swing (neck/lean 0). The blade travels round the right, so the impact lands at the front-right. This is the same
   trade r8f accepted on the Heavy (r8f item 3), and the doc lists it under Known weaknesses. It is an owner-visible softening of the
   panel's predatory pose, minor. Also checked: facing 4 frames 0-2: the glaive is held out left at shoulder height, about 15-20 deg
   above horizontal, with its tip below the hood top: not a horn. Facings 5-7 frame 3: a lime tick (swing-arc end / burst) at the
   hood's right rim for one frame: FX, not a horn (same as the r8f Heavy F4 ruling). Facing 3 frames 0-1: the dark diagonal stroke left
   of the head runs DOWN-left (the glaive haft). The orange point on the hood crown is the hood's own bronze rim peak, which idle
   facing 3 also shows. Crops: headzoom cells glaive_strike r3-r7 f0-3; `reviews/m8/viper_breacher-r8i-blast_f0-4+strike_f0-5-2x_r0-7.png`;
   `reviews/m8/viper_breacher-r8i-glaive_strike-1x_x2.png`; concept panel 2.
5. **Finding (note, not REJECT): breach_charge planted charge does not read; the doc over-claims.** Frames 1-2 (the plant), facings
   0-7, @2x: there is no separate charge object at the claw or on the ground, and no arming glow. The doc says "kneels and sets it
   (arming ring glows)". At 1x x2, frames 0-3 show only a crouch, so the signature reads as crouch -> explosion. Not a REJECT: the
   approved panel 3a already hides most of the charge behind the claw, as the builder and b9 declared. Suggestion (ORCH call): make
   the arming glow show at the plant point in frames 2-3, or correct the doc's wording. Crops: the composite above (columns breach
   f1-f2), `reviews/m8/viper_breacher-r8i-breach_charge-1x_x2.png` (frames 0-3).
6. **Note (death):** facings 0-2, frames 4-5: the back-fall projects as an upright figure with the shotgun out level to the left. It
   reads as sitting or standing more than lying flat. It ends still, and the shotgun lies out in facings 1-2 (the same note r8g made
   on the Shade, item 5). Facing 5 frames 3-4: the green pointed cone above the hood rim is the head end-on (single, green, scaled):
   NOT a horn. Crops: composite above (columns death f2-f5), headzoom cells death r5 f3/f4, r1 f5, r0 f5;
   `reviews/m8/viper_breacher-r8i-death-1x_x2.png`.
7. **Note (shotgun_blast wind-up is weak at 1x):** frames 0-1 look almost identical to frames 4-5 and to idle at 1x x2 and @2x
   (facings 0-3). The documented hood flare and drum glow do not stand out, and the shot itself (2-3) reads. Not measured by pixel diff
   (NOT_EXECUTED). Crops: `reviews/m8/viper_breacher-r8i-shotgun_blast-1x_x2.png`, the blast composite (columns f0-f4).
8. **Observed, no finding (1x x2, every frame of every facing): idle, walk.** Nothing stands above the hood. The tail is carried low.
   No weapon reaches the feet line. From behind (facings 4-6) the slung glaive reads as a pale grey bar across the back, more sash than
   glaive (as r8f Heavy note 5). Crops: `reviews/m8/viper_breacher-r8i-idle-1x_x2.png`, `-walk-1x_x2.png`.

## What I looked for / found
- Horn (anything upright near or above the blade-hood, any facing): no geometry. FX only, ruled in items 1, 2 and 4. Hood crown
  peak and head end-on in death checked (items 4, 6).
- Strut: in all 7 sets at 1x x2 and the @2x columns, no weapon, glaive tip or charge lands on the feet line. The slung glaive tip in
  breach f1-2, facings 5-6, hangs at mid-body.
- Single eye: not a criterion for Vipers. The muzzle-flash orb on the hood (item 1) is one frame of FX.
- Faithful: blade-hood with bronze lames, MK3 shotgun with drum (dark stroke at 1x), glaive, war-belt, camo cloak, mamba palette as
  on the sheet. Departures: items 4 (stance, sweep side) and 5 (charge).
- Scary, not toy at 1x: dark armoured hooded serpent with a broken silhouette (lames, spikes, tail), about 49 x 44 px (idle bbox
  at 1x, `tiles.py`). Not a clean blob.
- Team colour: the cloak/pauldron band shows as the grey mask band in all 8 facings at 1x. The count is left to verify (PASS 179).

## NOT_EXECUTED
- @2x reads of breach_charge frames 0, 3, 6, 7; glaive_guard frames 1-2 for facings 0-3 and 6-7 (facings 4-5 read in the head zoom);
  death frames 0-1; shotgun_blast frame 5. All of these were seen at 1x x2 only.
- Builder crops `scratch/s12b_*_r0-7.png` and `s12b_comp_risk.png` not read (my own crops used).
- Preview GIFs, contact sheet, palette guard re-run, team-mask pixel counts, and a wind-up pixel diff (item 7).
- Budget: stopped at the 55% estimate line. Handoff in `board/handoff/r8i.md`.

## Sweep re-run
Ran after the handback: 06:08:00-06:09:17, rc 0 (`reviews/m8/r8i/sweep_times.txt`). Log `reviews/m8/viper_breacher-sweep.log`, JSON `reviews/m8/viper_breacher-sweep.json`.
- JSON byte-identical to `evidence/m8/viper_breacher-sweep.json` (cmp): MATCH. Log lines identical (diff, Godot banner excluded).
- `S11B_SETS set_frames=42 horn_fail=0 scr_horn_fail=4 strut_fail=0`; `S11G_UPRIGHT set_frames=42 upright_geo_fail_frames=0` (worst geo entry is a concept pose, pose:breach_charge); `S11_SUMMARY frames=48 scr_horn_fail=9 worst_scr_horn 2.28 m breach_charge[5] row 4 strut_fail_frames=6` (48 incl. the 6 concept poses; the extra hits are on pose:* entries, as the doc says).
