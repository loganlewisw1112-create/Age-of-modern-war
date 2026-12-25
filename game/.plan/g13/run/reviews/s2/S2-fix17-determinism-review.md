# S2 fix round 17: determinism and saves (9c3ebf765..619fa9497, B-243..B-249)

Reviewer: revb14 (Opus 5.5). I wrote none of this code. Range: a5e34544a, ada88a286, 619fa9497 (trips13.gd, test_carrier_route13.gd,
test_hud13s2c.gd, bunker_stack.gd, network_page13.gd). Clean copies: `git archive <commit> game | tar -x` of 619fa9497 and 9c3ebf765 into
scratchpad/b14/{new,old} (no spaces), the repo's `game/.godot/*.cfg` and `uid_cache.bin` copied in. `git diff --quiet 9c3ebf765 619fa9497 -- bin`
-> BIN_UNCHANGED; `cmp` of both copies' bin/rts_core.dll with the worktree's -> DLL_EQ_new, DLL_EQ_old. One Godot at a time
(RUN/tmp/revb14/runall.sh), APPDATA=RUN/tmp/revb14/appdata. Probe: RUN/tmp/revb14/probe14.gd = revb13's probe13 plus targets L, M, N, O,
NEWKEY lines (escape13 / stood13 / lift13 on live and loaded worlds at the save, typed), RUN14 lines (ticks each new key was live after the save),
old_lev save and flow-A play for --mode=old. Stopped at the guard NUDGE (72% of cap): checks 3 and 4 were not run.

## Verdict: PARTIAL (no determinism failure found; checks 3 and 4 NOT VERIFIED; no new bug)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 on clean 619fa9497 | `HASH5 PASS (5/5)` (seeds 1-5 MATCH), 0 SCRIPT ERROR | RUN/evidence/s2/revb14-hash5.log |
| 2. A-G, J (unchanged targets) | each `s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; E `sig_size=13`; J `STAND J at_save=true ... same=true erased=["t153", "t153"] least_gap_live=0.015`; CHECKS stock/count/fuel all `[]` | RUN/evidence/s2/revb14-probe14-run.log |
| 2. H, I, K (adapted) | all three `SAME 600 ticks (end_typed=SAME)`, typed SAME at save; `STAND ... same=true least_gap_live=0.150`. Behaviour changed by B-246: on the stand tick (t3) the trips pass now re-plans the lift drive round the held vehicle, so the reason is `''` at save (`saved t3: stage=lift step_block13=3 reason='' car_order=true`) and no later stand happens (`ticks live={ "other": 600 }`). revb13's stand check (`step_block13 == save tick` and a named reason) therefore failed for H, I, K in that run (`PROBE FAIL mode=run (15 targets, 4 fail)`). Adapted check: `step_block13 == stand tick` (H, I, K all show `step_block13=3`, so it holds on the logged values), edited in probe14.gd line 578; the re-run with it was NOT run (NUDGE). | same |
| 2L. Save mid-escape (`escape13` live) | `TARGET L at=403 escape13 live since t401, saved t403: order={... "phase": "final", "net13_trip": 76, "escape13": true } all_gap=-0.200`; `NEWKEY L escape13 live=true/bool loaded=true/bool ... order_typed=SAME`; `SAME 600 ticks (end_typed=SAME)`; `RUN14 L ... { "escape13": 29, ...}`; `STAND L ... same=true` | same |
| 2M. Save while `stood13` is set | NOT REACHED. Scan of four sources (b246 fixture 600 ticks, test b247's two carriers 1500, H pose 600, practice s2 + keep order 3000): `stood13` was never present at the end of a tick (the trips pass of the same tick replaces or erases a stood carrier's order; `_way_imminent` covers every step `_touches_ahead` stands). The first injection (step_blocked on the b246 world at t3) returned `step_blocked=false` (that world had already re-planned). Fixed to inject on the H pose before its stand tick; NOT run. | same |
| 2N. Save during a lift-drive re-plan | `TARGET N at=3 lift-drive re-plan at t3: replan_at=13 ... order={... "phase": "exit", ... &"route": "lift", &"exit_pos": (5.6, 3.0) }` -> `SAME 600 ticks (end_typed=SAME)`, `NEWKEY N ... order_typed=SAME`. No `lift13` held tick occurred (a way round existed). | same |
| 2O. Save after a Leviathan parked centred | `TARGET O at=115 Leviathan parked at t115 ufp=(10.5, 2.6) facing=0.833 centred(10.5,2.6)=true` (b249 fixture) -> both worlds play flow A 1500 ticks: `SAME 600 ticks (end_typed=SAME)` (label fixed text; the loop ran 1500), `trip_ended_at=1410`, no " covers the lift landing." reason, stock/count `[]`, fuel 400 -> 400 | same |
| 2. Overall | 0 SCRIPT ERROR in the run log; every reached target SAME at save and end. | same |
| 3. 3000-tick end hashes 9c3ebf765 vs 619fa9497 | NOT VERIFIED (not run). Command: `bash RUN/tmp/revb14/runall.sh hash` (needs the scratch copies rebuilt as in the header) | - |
| 4. Old saves 9c3ebf765 -> 619fa9497, 1500 ticks | NOT VERIFIED (not run). Command: `bash RUN/tmp/revb14/runall.sh old` (old_lane, old_bay, old_link, old_lift = carrier in WAIT_LIFT, old_sig, old_liftdrive, old_lev = Leviathan at BAYS[0] then flow A) | - |

## Code read

- `stood13`: erased at the top of every `step_blocked` call, set only when a carrier stands; `_moving` (`a or b and not c`: `and` binds first,
  correct) then counts it as still for the rest of that movement pass. Order-dependent within the pass (floor order), same on every run. Observed:
  never alive at a tick end in four sources (2M), so it does not reach a save or the hash in those runs.
- `escape13` / `_escape`: pure float search (16 headings from the stored facing, `wrapf`, `Vector2.from_angle`, 0.05 steps), no random or time
  source; the order is an ordinary saved dict (2L round trips typed). `_escape_run` now guards `i < last.size()`.
- `_tick_lift_drive` / `_drive_lift`: trip keys `lift13` (bool), `route_retry`, `replan_at` (ints); same retry pattern as the portal and bay stages.
  `order.route` / `order.exit_pos` are set by dot assignment and print as StringName keys (`&"route"`), as `_drive_off` already did; typed
  compare SAME after save (2N).
- `_two_bay` / `_two_bay_spot`: reads the unit def and `floor.room`; `_bay_target` passes `trip.unit` (a dict). Only G13 trips.
- `lift_landing` / `_note_lift_block` now use `_hulls` (driving vehicles too); `lift_spots` riders filtered by `carrier_order`. No new random,
  `Time.` or `OS.` use. HUD changes are reads only (`bays_used`, `reserved_bays`). G13 off: hash5 equal (check 1).

## Findings

No new bug (BUGS.md last id B-253, re-checked right before writing). Note for the next reviewer: an old save holding a Leviathan at BAYS[0] keeps
that pose after load (the new park spot applies only to new `_to_bay` orders); whether a carrier can then ever land on that floor is the open part
of check 4.

## NOT VERIFIED

- Check 3 (end hashes, incl. whether B-249 / B-246 move flowA) and check 4 (old saves incl. WAIT_LIFT and BAYS[0] Leviathan): not run.
- Target M (save with `stood13` set): not reached naturally; the injected variant was not run.
- H, I, K with the adapted stand check: values logged, re-run not done.
- Whether L's carrier ends clear of the Atlas (the probe logs the least gap, -0.200 = the start overlap, not the end gap).
