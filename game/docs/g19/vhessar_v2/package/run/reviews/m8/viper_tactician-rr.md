# viper_tactician: M8 RE-REVIEW after r8f REJECT F1 (r8l, two-key; I built none of this): 2026-12-12

**Verdict: ACCEPT with notes.** r8f F1 (tail standing near-vertical beside/above the blade-hood in facing 0) is CLOSED in every
facing of grenade_lunge and blade_strike, and no tail stands above the hood in carbine_burst. FULL coverage: every frame of every set
seen at 1x x2, @2x facings 0-7 of carbine_burst, blade_strike, grenade_lunge, cover and death, flagged cells @2x x3.
0 REJECT findings; 9 rulings/notes below.

Scope: s11g (`board/handoff/s11g.md`, seq 542: `VL.tail_carry`, TEL -0.2 on blade_strike/grenade_lunge, gap2 tool) and s11i
(`board/handoff/s11i.md`, seq 629: carbine_burst TEL -0.2, blade_strike 1 la raise kept 0.6, death carbine end z -0.5); doc
`$G/docs/g18/vhessar_v2/viper_tactician.md` "s11i pass" + Known weaknesses; r8f `reviews/m8/viper_tactician.md` (seq 515); ORCH seq
340 (sweep.gap), 365 (ledger.screen_horn_triage), 518 (sweep.gap2), 560. Sheets read: `$G/docs/g18/vhessar_v2/viper_tactician/
viper_tactician_<set>[@2x].png` (built 06:52-06:58, after the model edit at 06:50). Approved sheet `sheets/viper_tactician_m8_concept.png`
(read, downscaled copy `reviews/m8/r8l/concept_small.png`). Crop tool `reviews/m8/r8l/crop.py` (union alpha bbox, NEAREST, grey bg).

## Re-run numbers (mine vs builder)
| Check | r8l | Builder s11i (seq 629, evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY viper_tactician PASS checks=179`, exit 0 (`reviews/m8/viper_tactician-verify-rr.log`) | PASS 179 (`evidence/m8/viper_tactician-verify.log`) | yes, `diff` identical |
| sweep `scratch/s11g_sweep.gd` via `scratch/s11g_run.sh` from $G (as `scratch/s11i_pipe.sh`), out `reviews/m8/r8l_sweep/`, rc 0 | 42 set frames: horn3D 0; scr_horn 3 frames (carbine_burst 2, 4 row 5; blade_strike 3); strut FAIL 8 frames (walk 6; blade_strike 2-3; cover 0-3; death 1); UPRIGHT geo fail frames 0 (geo entries 8, incl. poses; set: blade_strike[1] 1 entry), FX entries 43 (S11G_UPRIGHT line); 47 incl. poses: scr_horn 6, horn 1 (0.034 m, pose), strut FAIL 12, warn 12 (`reviews/m8/viper_tactician-sweep-rr.log`, `-sweep-rr.json`) | the same (doc "s11i pass": upright geo 2 -> 0, scr_horn 3, strut 8) | yes: JSON byte-identical (`cmp` vs `evidence/m8/viper_tactician-sweep.json`), log identical except Godot banner |

Note on the doc: it says "set FX upright entries 62 -> 62"; the S11G_UPRIGHT summary line reports `fx_entries=43` (set + poses) and the
per-frame `fx` counts on the set lines sum to 62 (carbine 6+2+6, blade 3, grenade 39+5+1). Both come from the same log; no mismatch in data,
only in which counter is quoted.

## Findings / rulings
1. **F1 CLOSED: the tail is carried low in every facing of grenade_lunge and blade_strike.** Facing 0 grenade_lunge frames 1-6 and
   blade_strike frame 3: the banded tail runs out horizontally to the left at body height (the long striped bar left of the body), no
   column beside or above the hood. Facing 1 (r8f note 2, the 45 deg tail over the right rim): gone; frames 2-4 show the hood only.
   Facings 2-7: tail low behind/right, below the hood top. Matches the approved GRENADE LUNGE / BLADE STRIKE panels (tail low behind).
   Sweep: UPRIGHT geo fail 0 in every set frame (log lines `S11 viper_tactician grenade_lunge[0..7]`, `blade_strike[0..5]`).
   Crops: `reviews/m8/viper_tactician-rr-grenade_lunge-1x_x2.png`, `-rr-grenade_lunge-2x_r0-7.png`, `-rr-blade_strike-1x_x2.png`,
   `-rr-blade_strike+cover-2x_r0-7.png`. carbine_burst (s11i TEL): facings 0-7 frames 0-5 no tail above the hood
   (`-rr-carbine_burst-1x_x2.png`, `-rr-carbine_burst+death-2x_r0-7.png`).
2. **Ruling, blade_strike frame 1 part 16 (forearm blade) +0.10 m above the hood at a 45 deg slant, facing 5 = NOT a horn read, ACCEPT note.**
   @2x x3: a short dark nub, about 2-3 px @2x, slanting up-right off the hood's top-right corner, with the dark cocked arm/carbine below
   it on the right; at 1x it is 1-2 px and merges with the bronze rim corner (the design puts a blade tip at each widest hood corner).
   One frame (0.1 s, the cock), diagonal, single. Sweep: `blade_strike[1] ... UPRIGHT geo fail 0 (entries 1)`, doc: `(16, 5, 0.1,
   'blob_or_slant')`. Crop: `reviews/m8/viper_tactician-rr-flagged-2x_x3.png` (blade_strike r5 f1).
3. **Ruling, blade_strike facing 0 frame 1 "dark shape at the hood's top-left" (r8f) = the cocked forearm with the grey bone blade lying
   along the hood's top-left rim, NOT a horn.** It follows the rim line, does not rise above the hood top, no upright piece. Crop:
   flagged montage (blade_strike r0 f1); 1x in `-rr-blade_strike-1x_x2.png` r0 f1.
4. **Ruling, the 8 strut-FAIL frames = NOT strut/extra-leg reads, ACCEPT** (I agree with r8f item 5). @2x x3: walk 6 facing 1, the
   carbine lies across the body, nothing below the feet; death 1 facings 0-1, the grey forearm blade runs diagonally down the left side
   and the dark carbine stays inside the silhouette, no separate stick at the ground line (r8f's note: the carbine near the ground line;
   at the s11i build I do not see it standing out below the body); cover 0 facings 0-1, the levelled carbine is a horizontal dark bar at
   hip height. blade_strike 2-3 facings 1-3 at @2x: the forearm blade level inside the flat swing ring, reads as the slash. Sweep: strut
   fail walk[6] 1, blade_strike[2] 2, [3] 3, cover[0] 3, [1..3] 2 each, death[1] 2 (log `S11 viper_tactician ...` lines). Crops: flagged
   montage (walk r1 f6, death r0-r1 f1, cover r0-r1 f0), `-rr-blade_strike+cover-2x_r0-7.png`.
5. **Ruling, FX screen-horn carbine_burst frames 2 and 4, facing 5 (bolt, part 19; muzzle flash part 18) = NOT a horn, ACCEPT note.**
   @2x x3: a 1 px dashed lime streak with a brighter tip, rising up-right at about 25 deg from vertical off the hood's top-right rim
   (gap2 UPX: part 19 FAIL above 0.55 m at 26.4 deg; part 18 FAIL above 0.06 at 25.5 deg). It is the most upright FX on the unit and in a
   still frame it touches the rim; I accept it because it is glow-colour (not armour), dashed, single, changes position every frame
   (frame 3 it has left the rim, 0.98 m up) and reads as a shot in the burst. Crops: flagged montage row 1 (carbine_burst r5 f2-4),
   `-rr-carbine_burst-1x_x2.png` r5.
6. **Ruling, FX blade_strike frame 3 venom swing trail (part 20), facings 6-7 = NOT a horn, ACCEPT note.** UPX: row 6 FAIL above 0.14 m at
   16.4 deg, row 7 above 0.15 m at 25.6 deg. @2x: lime strokes at the top of the swing arc over the head, part of the curved trail that
   circles the body in the same frame; one frame (0.1 s). Facing 6 frame 3 is the more upright one (a short lime stroke at the hood's
   top-left in `-rr-blade_strike+cover-2x_r0-7.png` r6 f3); at 1x it is 1-2 lime px. Crops: flagged montage (blade_strike r7 f3), 2x sheet r6-r7 f3.
7. **Ruling, FX grenade_lunge frames 3-6 (grenade in flight, blast) = NOT a horn, ACCEPT.** UPX grenade_lunge[3] 39 + [4] 5 + [6] 1
   entries (e.g. `[6] row 5 part 19 FAIL above 0.11 ang 22.7`). Flight: a single lime dot (facing 5 frame 3 above the hood, one frame).
   Blast facings 5-6 frames 5-6: a fan of several lime spray strands at about 45 deg beside the head around the glowing orb and ring,
   reads as an explosion. Crops: flagged montage (grenade_lunge r5 f5-6), `-rr-grenade_lunge-2x_r0-7.png`.
8. **Note, cover facing 1 frames 0-3: the tail rises diagonally up-right beside the hood's right side, tip about at hood-top level**
   (about 35-40 deg from vertical by eye at @2x x3). Banded, thick, tapering, curved: reads as a tail, not above the hood; sweep cover[0..3]
   UPRIGHT geo fail 0 (entries 0). cover was not given `tail_el`; not a defect, watch item. Crops: flagged montage (cover r1 f0),
   `-rr-cover-1x_x2.png` r1.
9. **Note, death facings 4-6 frames 2-3: the falling body seen end-on puts the snout at the top as a pointed green tip.** It is the head
   itself (jaw/snout, green scales), not a spike on the hood; sweep horn 0, upright 0 in death. Crop: `-rr-carbine_burst+death-2x_r0-7.png`
   (right block, r4-r6 f2-3).

## What I looked for / found, per set (1x x2, one Read per set; @2x r0-7 for the attack/signature/defense/death sets)
- idle (`-rr-idle-1x_x2.png`), walk (`-rr-walk-1x_x2.png`): horn: nothing on or above the hood in any facing; strut: legs only, walk 6
  see 4; team blue pauldron/band visible in all 8 facings.
- carbine_burst: wind-up frames 0-1 (shoulder + hood flare), bolts frames 2-4 diagonal in every facing except facing 5 (ruling 5);
  carbine reads as a dark bullpup bar with green coil glow @2x (small, as r8f/doc noted).
- blade_strike: cock frame 1, flat slash frames 2-3 with swing ring, recover 4-5; rulings 2, 3, 6; tail low (1).
- grenade_lunge: coil frames 1-2, underarm hurl 3-4, blast 5-6, recover 7; tail low (1); ruling 7.
- cover: kneels behind the flared hood and holds frames 0-3; note 8.
- death: staggers, drops, lies still at frames 4-5; carbine falls with the body (facings 1-2, 5-6 frames 3-5 a long dark bar: a weapon on the
  ground, not a leg); note 9.
- Single eye: n/a for Vipers (slit eyes; none lone/round seen). Faithful: hood (bronze rim, black lames, rune line), forearm blade, carbine,
  grenade orb, palette, blue team plates as on the approved sheet; no horn on the head in any frame. Scary at 1x: angular hood + striped
  tail + gaping red jaw in front facings, not a round blob.

## NOT_EXECUTED
- Contact sheet, preview GIFs, palette guard, eye script: not viewed/run by r8l (verify covers preview/manifest presence).
- Builder crops `scratch/s11i_t_carbine_burst_r0-7.png`, `scratch/s11i_t_blade_strike_r0-7.png`, `scratch/s11g_t_*`: not read (own crops used).
- Per-facing team-mask pixel counts (r8f note 6): not re-measured.
- Angles in items 5-8 by eye from crops are estimates; the sweep numbers quoted are from the log.

Budget: ~28 tool calls, 12 image reads; brief-style estimate ~240k (crossed the 231k hand-off line by ~10k to finish the write + post
instead of a hand-off).
