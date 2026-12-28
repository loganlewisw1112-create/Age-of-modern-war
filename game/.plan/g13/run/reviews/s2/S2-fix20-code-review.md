# S2-fix20 code review (reva36, Opus 5.5): 789471bdb..85ee7c6af on g13-s2

Files: sim/systems/fullfloor13.gd, trips13.gd, understrike_floor11.gd; presentation/hud/freight_page13.gd, network_page13.gd;
tests test_carrier_route13, test_hud13s2d. Rulings read: B-278, B-282, B-283, escape.creep, expect.b278, play.escape, A58.moving, A58.pose,
B-262, B-271, carrier.cabin_noorder, carrier.g12move, b263.b235, parking.tests.

**Cut short by a guard NUDGE at 70%.** The 4-file test run was started but had printed no result when the nudge came (run.sh buffers its
output). The probe and the mutants were written but NOT RUN. Everything below comes from reading the code unless it says otherwise.

## Verdict
**REJECT** on finding 1. It is clear from the code and does not need the probe. The start-depth floor lets an overlapped carrier take a step
that ends deeper than the pose it has now, down to the depth where the overlap began. That breaks play.escape ("every step makes the gap
better and it never goes deeper"). The play.escape question itself is still open: the probe that answers it was written but not run.

## Findings
1. **(major, A58 / play.escape) trips13.gd:1197 + 1219-1228: the "not deeper" floor is the start depth, not the pose now.**
   - `_deep_floor` returns `_room_floor(start[id])`. `start[id]` only ever gets deeper (line 1225). So once the carrier has got partly
     out (pose -0.05 after starting at -0.30), `_step_blocker` lets through any way whose room is at least -0.30 - 1e-4.
   - That includes a way straight back in, or a turn whose leg-facing hull goes deeper. The old per-tick floor (pose - 1e-4) refused it.
   - escape.creep is met: creep is bounded by the start depth. play.escape ("never steps deeper") is not.
   - It also applies to plain carriers under player orders (B-263 step check). A player order across the hull is driven back in, down to
     the start depth.
   - Probably the play.escape cause (NOT VERIFIED). `[unit.ufp]` is measured at the stored `ufacing` (`_hull_room` uses ufacing for a
     single point), while the way's first pose uses the leg's facing. A turn toward the exit can read deeper than the pose:
     - before: refused every tick, so the carrier stood still (dbg30);
     - now: allowed while it stays above the start depth, which the Leviathan driving in had made deep (dbg31 t3483-3525).
   - Fix idea:
     - floor = `max(start, pose_now) - OVERLAP_EPS`, with the pose taken at the way's own first-leg facing. That bounds creep by the start
       and refuses any step deeper than now.
     - Or measure "now" with the same facing as the way.
   - Probe P1 / P2 (written, NOT RUN) show it and settle play.escape: RUN/../scratchpad a36 `tests/test_r36probe.gd`.
2. **(medium, escape.creep) trips13.gd:1221-1223: stale overlap13 entries.**
   - An entry is erased only when `_step_blocker` measures that same hull clear. The callers pass `_hulls(floor, unit)` or `_still`.
   - So in these cases the entry for a hull stays on the carrier for good:
     - a hull that leaves the floor (lift, death, link) while overlapped;
     - a hull that starts moving, when the caller is `_touches_ahead(_still ...)`;
     - any hull while the carrier stands and takes no step checks.
   - If that hull id overlaps the carrier again later at -0.05, the old -0.30 floor applies, which is a deeper step allowed (as in f1).
   - Nothing else clears the key (grep `OVERLAP_START`: trips13 only). It is saved with the unit.
   - Probe P1b (written, NOT RUN).
3. **(medium, B-278 liveness, NOT VERIFIED) understrike_floor11.gd:1003-1012 + trips13.gd:1424-1429: carriers that board on floor S and are
   re-ordered back to S see each other's old hulls on S.**
   - A rider stays in S.vehicles at its boarding spot (the link point) until it steps off.
   - `lift_spots`, through `lift_landing`, reads `_hulls(dest, unit)`, which leaves out only `unit` itself. With dest == S, every other
     rider that boarded on S is a hull at the link point.
   - So two carriers that boarded together and are both sent back to S may each be held by the other's ghost, and wait for good. Each
     names the other carrier as the parked vehicle.
   - test_b278_..._sent_back covers one carrier only.
   - Probe P3 (written, NOT RUN).
4. **(low, HUD words) freight_page13.gd SHIP_WORDS: the Stock page lost detail.**
   - "carrier loading", "carrier moving" and "carrier held in the link" became "loading", "moving" and "held".
   - So the page now reads "Goods on the way: held." with no word on what holds it. B-281's fix is right for "assigned".
5. **(low, B-280, NOT VERIFIED) trips13.gd:386-391 and 1794-1798: when `claim_spot` returns INF, the fall-back (`_two_bay_spot`, `_home`,
   `_bay_spot`) is the old path with no claim check.**
   - On a floor that is really full, this can send a vehicle to a spot another vehicle holds.
   - It is the G12 fall-back, but it is not named in B-280's "no two vehicles one spot".
   - `_park_spot` also passes skip = -1, so the unit's own trip hold, if it has one on that floor, counts against it.

## What holds (by reading)
- **B-278 / B-279.**
  - `leaves_cabin` is gone, and nothing copies a position.
  - `apply_command` keeps phase "lift" for a unit in the cabin (network13), and `_tick_unit` returns for a unit in the cabin.
  - `rides_on` decides who rides on, but not on the reserve lift, and only for carriers (`_lands_clear`). Non-carriers keep the G12
    set-down.
  - The cabin is re-sent only when no rider bound for the landing is blocked. Re-ordered carriers then get the WAIT_CABIN words through
    `cabin_wait(aboard)`, so the ping-pong guard always gives a named reason.
  - The player's way out: re-order the blocked rider, or clear the landing.
  - A unit that dies in the cabin: `find_unit` comes back empty and the unit is dropped (as before).
  - Save: the cabin fields are the old ones. overlap13 and cabin_why13 sit on the unit (var_to_bytes keeps int keys).
- **B-280.** `claims()` is the one table: move-off (`_move_spot`), `_held`/`fits`, `_park_spot` and `_bay_target` all read it.
  - It iterates in list order, with holds by sorted id, so it is deterministic.
  - It names the service bay.
  - `except` is matched by identity. `trip.unit` is the live unit while the vehicle is in the link, so `_bay_target`'s except is
    correct.
- **G13 off.** Every floor11 change is gated:
  - `aboard` is gated on net13;
  - the `_tick_unit` guard is gated on network13;
  - `onward`, `blocked` and `cabin_wait` are filled or used only under net13;
  - with G13 off, `landed == t.to`, `count` is unchanged, and the removed `back` path was always 0.
  - trips13 and fullfloor13 are G13 modules.
- **B-282:** LOAD_HINT is on every Stock row tooltip and on the card buttons (ruling allows the Stock page).
- **B-283:** test_b277 saves in memory now. Grep of the changed tests: no `user://` writes left.
- **Test expectations:** only test_b271 obeys-a-new-order and test_b277 new-order changed, both approved in expect.b278, and both
  stricter. No other assert was removed or loosened (diff `^-` lines read).

## What I ran
- `bash tests/run.sh --only=test_carrier_route13,test_trips13,test_fullfloor13,test_hud13s2d` on the scratch copy, which matches
  85ee7c6af by cmp for all 8 changed files.
  - Log: RUN/evidence/s2/reva36-tests.log.
  - **No result**: the run hit my 1500 s timeout (log line `exit=124`) before run.sh printed anything. The Godot pair it started is gone (the only Godot processes left started at 01:43:59, after mine).

## NOT VERIFIED
- The 4 test files: rerun `cd <scratch a36>/game && APPDATA="$(cygpath -w $PWD/appdata)" bash tests/run.sh --only=test_carrier_route13,test_trips13,test_fullfloor13,test_hud13s2d`.
- The probes (play.escape answer, f1, f2, f3): `... bash tests/run.sh --only=test_r36probe`.
  - File: C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/a36/game/tests/test_r36probe.gd.
- Mutants MA (apply_command phase), MB (claims driving), MC (cabin_wait aboard) and MD (_tick_unit cabin guard).
  - Command: `bash C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/a36/mut.sh`.
- f5 and the HUD fit of the long cabin-wait line on the unit card.
