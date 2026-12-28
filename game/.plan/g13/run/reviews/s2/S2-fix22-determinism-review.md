# S2 fix round 22: determinism, saves and replay (6d55fc29e..12e335235, B-297..B-301)

Reviewer: revb19 (Opus 5.5). I wrote none of this code. Clean copies were made with git archive (light, no `.godot/imported`) in scratchpad/b19: game = 12e335235, o9c, o789, o85, o6d = 6d55fc29e. Setup: DLL_EQ for all five, WT_SIM_EQ_12e.
Scripts are in RUN/tmp/revb19: runall19.sh (steps setup|parse|old|tests|hash5|hash|run), build19.sh (probe19.gd = probe18.gd + add19.gd), add19.gd (new targets Z11..Z14). Parse result: `PROBE PASS mode=run (0 targets, 0 fail)`.

## Verdict: ACCEPT

Every determinism, save and replay check passed. One behaviour bug was found (B-306, deterministic, saves fine) with a new save target. It does not block determinism.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. Old saves (9c3ebf765, 789471bdb, 85ee7c6af, 6d55fc29e) load on 12e335235 and run 1500 ticks | PASS: `PROBE PASS mode=old (16 targets, 0 fail)`, 16/16 `resave_typed=SAME`, 0 SCRIPT ERROR in all five logs. 7 saves come from o9c, and 3 d41 saves each from o789, o85 and o6d | RUN/evidence/s2/revb19-oldsaves.log, -oldsaves-save9c/-save789/-save85/-save6d.log |
| 2. Save/replay test files (test_save, test_save13, test_save13s2, test_replay12, test_replay13, test_portal_load13) | PASS: `RESULT pass=38 fail=0 files=6`, `TESTS OK` | RUN/evidence/s2/revb19-saves-tests.log |
| 3. hash5, G13 off | PASS: `HASH5 PASS (5/5)`, all seeds MATCH | RUN/evidence/s2/revb19-hash5.log |
| 4. Same-seed double run | PASS: run 1 = run 2 for all five. g12 3cfce4d7 (required). net13 fc8e7e78, practice13 c92e530d, s2_noorder f743eceb and s2_flowA 260dfbaf did not move | RUN/evidence/s2/revb19-endhash.log |
| 5. Save, load, run on: A..Z10 | PASS: 35 targets reached, all `-> SAME 600 ticks (end_typed=SAME)`. W and X are NOT REACHED by design (pre-B-278 fixture, as in revb17/18). The 2 SCRIPT ERRORs are the known harness error in `_cabin16` before target A (also 2 in revb18). `PROBE FAIL (38 targets, 3 fail)`: the 3 are W, X and the first Z12 attempt (fixture, below) | RUN/evidence/s2/revb19-saveload.log |
| 5a. Z11 park13 mid-drive | SAME. The carrier leaves and retry_parks sends waiter 909993 with `park13: true` (target (12.5,2.6)). Saved at t165 mid-drive; park13 is kept after the load | `TARGET Z11`, `Z19 Z11` in revb19-saveload.log |
| 5b. Z12 stopped by the retry_parks re-check | SAME. A hull is put on the target spot. The next tick the re-check stops the parker: PARK_WHY "Waiting: no free bay on B1." and the order is erased. Saved t166; +2 the hull is sent to another floor. (First try with a player Stop on the carrier: the carrier was already in the cabin, so NOT REACHED; a hull was used instead) | revb19-saveload-Z12.log |
| 5c. Z13 park wait cleared by a player Stop | SAME and STAYED. The Stop erases PARK_WHY. Saved t13; +2 the carrier leaves and the spot is free, yet the vehicle stays at (5.6,5.0) live and after the load (distance 0.0000 / 0.0000) | `TARGET Z13`, `Z19 Z13 ... STAYED` in revb19-saveload.log |
| 5d. Z14 trace (Z12 with no step before the save, hull kept) | SAME, and shows B-306: the parker alternates stop / send again each tick and creeps toward the hull | revb19-saveload-Z14.log (Z14TRACE) |
| 6. Code read | Done: no determinism hazard (below) | this file |

## Code read (`git diff 6d55fc29e 12e335235 -- game/sim` + presentation)

- **New state is saved.** `park13` (PARK_KEY) lives on `uorder`, which is saved. The probe confirms this: Z11 and Z12 round-trip it, and the d41_noorder old save gains `park13` on 12e and re-saves SAME. PARK_WHY was already saved. No new unsaved fields; `_leaving` was removed.
- **G13 off.** PARK_KEY is written only in G13 paths: retry_parks (Floor11.tick, G13 only), clear_landing, _send_clear, _make_way. The apply_command erase is guarded by `net13`. hash5 and g12 agree.
- **Iteration.** retry_parks walks the floor and vehicle arrays in order; `_aboard` is sorted (as before). `_way_spot`'s `.filter` keeps array order. No Dictionary order reaches sim state. No random, `Time.` or `OS.`.
- **Floats.** `distance_to < 0.01` / `>= 0.01` and `_box_gap < 0` work on saved floats, so they are deterministic.
- **Queries no longer write.** `_park_try` is pure. `_way_spot`, `_make_way` (mark only once sent) and `_unboard` now use it, so the revb18 finding 2 note (PARK_WHY left by `_way_spot`) is fixed.
- **View.** `under_floor_view.gd _right_click` emits `command_requested` only (lift/stairs dicts, or `_order` -> `understrike_order`). `Floor11.is_vehicle` is a read. The `is_inside_tree` return is view-only. `bunker_hud.gd` reads PARK_WHY; `FullFloor13.in_repair_bay` is a read (no writes).

## Findings

1. **B-306 (behaviour, not determinism).** retry_parks stops a park13 parker with `_spot_clear`, then sends it again on the next tick through `_park_try`, whose claim_spot branch skips `_spot_clear`. With a standing hull on a claimed bay, the parker alternates each tick and creeps toward the hull (Z14). Caveat: this was reproduced with a probe-placed hull that holds no claim. Logged in BUGS.md.
2. **Harness.** The 2 known SCRIPT ERRORs (`_cabin16`, before target A) remain. W and X are unreachable by B-278 design.

## NOT VERIFIED

- B-306 with a real (claimed or released) leaver instead of a probe-placed hull. Command: write a target from the B-298 cases (leaver stopped by the player on its bay while its trip is cancelled), add it to RUN/tmp/revb19/add19.gd, then `bash RUN/tmp/revb19/build19.sh && bash RUN/tmp/revb19/runall19.sh run <name>` (needs scratchpad/b19 again: `bash RUN/tmp/revb19/runall19.sh setup`).
- Everything else asked for ran.
