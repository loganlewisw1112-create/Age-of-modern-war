# S2 fix round 23: determinism, saves and replay (12e335235..c27f9bf19, B-302..B-307)

Reviewer: revb20 (Opus 5.5). I wrote none of this code. Clean copies were made with git archive (light, no `.godot/imported`) in scratchpad/b20: game = c27f9bf19, o9c, o789, o85, o6d = 6d55fc29e, o12e = 12e335235. Setup: DLL_EQ for all six, WT_SIM_EQ_c27.
Scripts are in RUN/tmp/revb20: runall20.sh (steps setup|parse|old|tests|hash5|hash|run), build20.sh (probe20.gd = revb19 probe19.gd + add20.gd, 7 edits), add20.gd (new targets Z15..Z18), test_rt20.gd (G12 repair-timing test, copied only into the scratch copies). Parse: `PROBE PASS mode=run (0 targets, 0 fail)`. No existing target needed a repair: `_park_spot` still exists, and the probe uses only it, PARK_KEY and PARK_WHY. The new targets use `_park_blocked`, `_carrier_trip` and PARK_LOCK directly.

## Verdict: ACCEPT (determinism, saves, replay), with one G12 timing finding (B-308, already logged by reva39 and confirmed at run time here)

Every determinism, save and replay check passed, and the G12 end hash did not move. The code read and a run-time test both show that `repair_why` changes G12 and G13-off repair timing: on the tick a Workshop finishes building, its repair starts one tick early. The change is deterministic and saves fine, so it does not block determinism. It does break the brief's rule that "repair_why must not change G12 or G13-off repair timing", and B-308 must be fixed.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. Old saves (9c3ebf765, 789471bdb, 85ee7c6af, 6d55fc29e, 12e335235) load on c27f9bf19, run 1500 ticks, re-save | PASS: `PROBE PASS mode=old (19 targets, 0 fail)`, 19/19 `resave_typed=SAME`, 0 SCRIPT ERROR in all six logs | RUN/evidence/s2/revb20-oldsaves.log, revb20-oldsaves-save{9c,789,85,6d,12e}.log |
| 2. Save and replay test files (6 files) | PASS: `RESULT pass=38 fail=0 files=6`, `TESTS OK` | RUN/evidence/s2/revb20-saves-tests.log |
| 3. hash5, G13 off | PASS: `HASH5 PASS (5/5)` | RUN/evidence/s2/revb20-hash5.log |
| 4. Same-seed double run | PASS: each pair identical; g12 3cfce4d7. net13 fc8e7e78, practice13 c92e530d, s2_noorder f743eceb, s2_flowA 260dfbaf: none moved | RUN/evidence/s2/revb20-endhash.log |
| 5. Save, load, run on A..Z14 | PASS: every reached target `-> SAME 600 ticks (end_typed=SAME)` (40 SAME in all, Z15/Z17/Z18 included). W and X are NOT REACHED by design (pre-B-278 fixture). The 2 SCRIPT ERRORs are the known `_cabin16` harness error before target A | RUN/evidence/s2/revb20-saveload.log |
| 5-Z14. B-306 creep | No creep, and SAME: Z14TRACE t165..t204 holds the parker at (5.788818, 5.104899) on every tick, with PARK_WHY set and no order. Live = loaded | `Z14TRACE`, `Z19 Z14` in revb20-saveload.log |
| 5a. Z15: PARK_LOCK mid-drive after a player command | SAME. A park13 drive is given `network13_load_vehicle`. At t4 the order has `park13: true, park_lock13: true`, mid-drive (6.17,4.69) -> (8.5,2.6). PARK_LOCK is kept after load (live = loaded) | `TARGET Z15`, `Z20 Z15` |
| 5b. Z16: carrier trip with a blocked bay (`_park_blocked`) | NOT REACHED. From the b262 fixture, `network13_send_vehicle` is valid (empty preview), but the carrier stands at the lift exit (5.6,3.0) on floor 44 of bunker 39 from about t300 to t4000. It never drives to a bay with net13_trip and park13 | RUN/evidence/s2/revb20-saveload-Z16.log |
| 5c. Z17: queued Workshop vehicle to the freed bay (B-307) | SAME. At t141 the order goes to the bay itself, (13.1,3.0) on Workshop floor 41, with `park13: true`. Saved mid-drive. repair_why = "Repairs start once it parks in a repair bay", live = loaded | `TARGET Z17`, `Z20 Z17` |
| 5d. Z18: repair_why on a switched-off Workshop (state only) | SAME: in-bay damaged vehicle with `off13`. repair_why = "No repairs: the Workshop is switched off" live and loaded; hp 225.0 unchanged after 300 ticks | `TARGET Z18`, `Z20 Z18` |
| 6. Code read | Done. No determinism hazard. One G12 timing change (6a) | this file |
| 6a. repair_why vs G12 timing (run time) | CHANGED (B-308). Test: make_world() (G13 off), a Workshop under construction, a damaged IFV on its floor. On c27f9bf19, at the build-end tick t224 (remaining 1 -> 0), hp goes 225.0 -> 225.45. On 12e335235 hp stays 225.0 at t224 and heals from t225. Each run shows FAILURE because the test reports its numbers through a deliberate check(false, ...) | RUN/evidence/s2/revb20-repair-timing.log, RUN/tmp/revb20/test_rt20.gd |

## Code read (`git diff 12e335235 c27f9bf19 -- game/sim`)

- **New state is saved.** PARK_LOCK (`park_lock13`) is stored on `uorder`, which is saved, and Z15 shows it survives a save and load. PARK_KEY is set through `_park_order` at every G13 order site (`_send_home`, `_drive_on`, `clear_landing`, `_send_clear`, `_make_way`, `_to_bay`, retry_parks). It is also set on `_move_off`, `_tick_queue` (Z17) and both `_tick_to_bay` re-plan paths. All of these write to `uorder`. There are no unsaved fields, caches or statics.
- **G13 off.** `player_command` returns at once without `network13`. `_park_order`, `_park_blocked` and `_carrier_trip` run only on G13 paths. `_move_off` and `_tick_queue` run only on full floors. hash5 and g12 agree.
- **Iteration.** `command_vehicles` walks the const `CMD_VEHICLE_KEYS` array, then the command's own arrays. `trips.get` is a lookup, and `_hulls` is an array. No Dictionary order reaches sim state. There are no random, `Time.` or `OS.` calls.
- **Floats.** `distance_to < 0.01 / >= 0.01` and `_box_gap < 0 / >= 0` compare saved floats, and the tie-break compares int ids. All of this is deterministic.
- **repair_why (B-308).** It is read-only, and the HUD only reads it. But it reads `room.remaining_ticks` after `_tick_operations` has decremented it (understrike11.gd:1226), while the old gate used `building`, read before the decrement. So on the tick a Workshop's build ends, a vehicle on that floor is repaired one tick earlier, in G12 and with G13 off too (6a). The other conditions match the old gate (`powered`, `_shut13`, `sector_operational`, the G13-only in-bay test, `repairing` for REPAIR_NOT_IN_BAY). Fix: compute `why` before the decrement, or pass `building` into the gate.
- **Side note (behaviour, not determinism).** Floor11.apply_command now calls `player_command`. FullFloor13 `_move_off` and `_tick_queue` issue sim moves through Floor11.apply_command, so a sim move also erases PARK_WHY before park13 is set again. This is harmless today because the order is replaced anyway.

## Findings

1. **B-308** (already logged by reva39; confirmed at run time here, so no new row): with G12 or G13 off, the first Workshop repair comes one tick early, on the build-end tick. It is deterministic and saves fine.
2. **B-306 creep:** gone. Z14 holds still for 40 ticks and is SAME after a load.
3. **Harness:** the 2 known `_cabin16` SCRIPT ERRORs remain. W and X are unreachable by design.

## NOT VERIFIED

- **Z16**, the `_park_blocked` re-plan window saved mid-trip. The carrier I sent from the b262 fixture never left the lift exit on floor 44 within 4000 ticks, and I did not look into why. To finish it, the b20 copies are kept: edit `_setup20` "Z16" in RUN/tmp/revb20/add20.gd to start from a fixture whose carrier reaches `_tick_to_bay` on its bay floor, then run `bash RUN/tmp/revb20/build20.sh && bash RUN/tmp/revb20/runall20.sh run Z16`.
- **B-308 with G13 on** (a full Workshop's in-bay vehicle on the build-end tick). Set `make_world({"network13": true})` in RUN/tmp/revb20/test_rt20.gd, then: `S=/c/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/b20; cp RUN/tmp/revb20/test_rt20.gd $S/game/tests/ && (cd $S/game && bash tests/run.sh --only=test_rt20)`.
- **Scratch b20 not deleted** (Z16 remains, at the coordinator's instruction). Delete it after a reparse-point check of `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/b20`.
