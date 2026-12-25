# S2 fix round 5: code review (reva23)

Reviewed HEAD fa59b92d0 (g13-s2) against 2454cbbe8: `git diff 2454cbbe8 HEAD -- sim tests presentation docs/g13/SLICE2_PLAY.md`, without the art
generators and assets. That covers practice13.gd, test_practice13s2.gd and SLICE2_PLAY.md (s2-fx72, B-205/B-206), test_portal_load13.gd
(s2-fx73, B-207/B-208), and full_floor_view13.gd + test_floor_view13.gd (s2-art8, B-203). trips13.gd is unchanged in this range: fx73 only
added tests.

## Verdict: ACCEPT

I found no code defect. Every reva22 finding is closed or carried as an info item, and both cases the A57(b) amendment requires are tested and
kill mutants. Two of my six mutants survive. Both are test gaps outside what the contract requires, logged as B-213 (minor) and B-214 (cosmetic)
for a later round.

## Evidence I ran
- Targeted tests: `RUN/evidence/s2/reva23-tests.log`, `RESULT pass=167 fail=0 files=8 time_ms=734081` / `TESTS OK`. The eight files were
  test_practice13s2, test_portal_load13, test_floor_view13, test_carrier_trips13, test_cut_freight13, test_trips13, test_save13s2 and
  test_orders13s2. The worktree was clean in sim/tests/presentation; the header line records an empty `git diff --stat`.
- Mutants: `RUN/evidence/s2/reva23-mutants.log`, runner `RUN/tmp/reva23/mut.py` (chk2's runner with its board id changed), Git Bash,
  CRLF-aware. Every row has a real RESULT line and `RESTORED ... identical=True`. Afterwards `git diff --stat HEAD -- sim tests presentation`
  was empty, recorded in the log (`== after:`) and checked again by hand.
- Harness fault (mine): the runner's subprocess board posts failed silently (capture_output), so **no `mutant.in_place` / `mutant.restored` fact was
  posted during the run** (08:40-08:55Z). I posted them late (board seq 6470-6481) with the shas, plus a `warn mutant.posts` to orch (6482). The
  restore itself is proven by the sha lines in the log.

## Findings
1. **tests/test_practice13s2.gd: the end of the answer window is never asserted (mutant R2 survives).** Severity: minor (test gap). Bug B-213.
   - practice13.gd:986-987 (`_hold_fire`): `if not _may_shoot(w, hits, side, int(unit.get("target", -1))): unit.target = -1`. Disabled
     (`if false and ...`): `RESULT pass=13 fail=0`, `MUTANT R2 rc=0 -> SURVIVED`.
   - Why: Combat's return fire leaves `target` on the crew. Only this line drops it once the crew has not hit for 60 ticks. The
     lower/higher-id test moves the crew to Bunker 1, out of range, before the 60 ticks pass, and then checks only `s2.hit_by`. So "the
     party answers for up to 60 ticks after its last hit" (SLICE2_PLAY step 3) has no upper end in any test.
   - By reading the code is right, because the filter line is there. Whether Combat keeps firing at a stale `target` on hold fire without this
     line is NOT VERIFIED (no probe).
   - Repro: apply R2 (`RUN/tmp/reva23/R2.old/new`) and run test_practice13s2.
   - Fix: after the answer, set the crew idle **in range**, step more than 60 ticks, and assert no party ShotFired at it after last hit + 60.
2. **tests/test_practice13s2.gd: "no chase after it" is not asserted (mutant R3 survives).** Severity: cosmetic (test gap). Bug B-214.
   - practice13.gd:981: `Movement.stop_path(unit)   # no chase after it` replaced by `pass` still gives pass=13 fail=0.
   - By reading, a dropped attack keeps its path. The scout can then walk toward the crew until `_astray` re-orders it (at most 10 ticks;
     the leave step re-orders in the same tick). It does not fire, so A57b holds either way.
3. **practice13.gd `_hold_fire` keeps a Machine `attack` order on a building.** Severity: info.
   - `_may_shoot` is true for any non-unit. If the Machine AI ever ordered a party scout to attack a building, it would fire first. That
     goes against step 3's "nor on a building" and "never fire first".
   - A57(b) itself names only unarmed units, and the 14 fx72 traces show `party_shots_at_buildings=0` in every run (fx72-traces.md). I did not
     find the AI issuing `attack` orders to the party. NOT VERIFIED in play.
4. **practice13.gd:982-983 attack_move → move: bounded churn, not a loop.** Severity: info (check 2).
   - The rewrite sends the scout toward the AI's own goal. `_astray` (on tick % 10 == 0) or `_leave_step` (the same tick) re-orders it to its
     place or exit. That is at most 10 ticks of walking per AI re-issue.
   - A `move` order still returns fire (combat.gd:432-434, code 3 only skips when not hit within RETURN_FIRE_TICKS). So a scout shot by an
     armed unit is never trapped:
     - `hold` becomes `hold_fire`, which returns fire;
     - an `attack` on an armed unit is kept;
     - an armed last_attacker always passes `_may_shoot`.
   - Everything is confined to `s2.ids`: `_hold_fire` is called only from `_raid_step` (:870) and `_leave_step` (:1036), with `_alive(s2.ids)`.
5. **practice13.gd `_hits`: `hit_by` lingers after the party is gone.** Severity: info (check 3).
   - It is not cleared on the re-arm or when `ids` is empty, because `_raid_step` returns before `_hold_fire`. The next party's first `_hits`
     prunes it: older than 60 ticks, or the entity is gone. `_may_shoot` checks the time anyway, so nothing can be answered from a stale
     entry.
   - Saved: it lives in sys_state, and the save body is `var_to_bytes(world.to_dict())` (save_system.gd:7,49), which keeps int keys.
   - Default for old saves: `s2.get("hit_by", {})`. The prune walks sorted keys, and insertion follows `s2.ids` order, so it is deterministic.
   - No test saves and loads while an answer window is open. That is NOT VERIFIED by test; by reading it is right.
6. **full_floor_view13.gd:491 `_goods_step` duplicates `pallet_step_of` (:396) for float input.** Severity: info.
   - The two give the same step for every integer `moved`. An exact integer quotient is exact in IEEE, and the 1e-6 epsilon only matters
     when the capacity is 10^6 or more. So the door clip's p and the kneel/rise `kneel_goods_<p>` always agree.
7. **full_floor_view13.gd `_work_frame` on a top-up load.** Severity: info, and older than this round.
   - A load opens with the empty-deck `down` clips, and `moved` is the total aboard after the load (trips13.gd:2886). A carrier that already
     held goods when it started a load would show a bare deck in the work opening.
   - No current path loads onto a loaded deck that I found. NOT VERIFIED.

## Checks
| # | check | result |
|---|---|---|
| 1 | items vs spec and contracts | B-205: A57(b) amendment + ruling met. A crew that never hit is never shot, whatever its id: test_b205 never-shot covers idle/hold/attack_move/attack orders, and lower/higher-id covers the id order. A crew ordered to attack is answered, also in ticks it does not fire (killed by my R1). B-206: the b170 re-arm is now asserted (`rearm == ["armed", []]`), the deck_frame doc is fixed, and the alert reads "Lost: Recon Scout". B-207/B-208: the player-send turn-back test (job -1, leg13 "") and the work→rise edge / trip-removed checks; fx73 M2/M3 KILLED. B-203: loaded door clips at step p, both ends match their kneel/rise frames (A56 no-pop); R4, R5, R6 KILLED. |
| 2 | `_hold_fire` rewrites confined, no trap, no loop | PASS by reading (f4). Info f3. |
| 3 | `hit_by` saved / default / fixed prune order | PASS by reading (f5). Pruning is tested (`not has(crew)` after 62 ticks). |
| 4 | no weakened tests; CRLF | PASS. test_practice13s2 was CRLF at both revisions (601/601 → 763/763 CRLF lines). With CR stripped, the diff is only additions plus the b170 assert, which changed from `raid in ["armed","done"]` to the stricter `check_eq(rearm, ["armed", []])` + `raid == "armed"`. test_floor_view13: the old door lists are kept as prefix/suffix of the new ones, the 3-4 tick hold is kept and is now also applied to the turn-back, and a door-pose no-jump check was added. test_portal_load13: `moved_outside` is kept and extended to the trip-removed tick, and edges and the new test were added. Nothing was removed. |
| 5 | art8 view pure; `_goods_step` right for partial loads and turn-backs | PASS. It reads only `v` and the clips. Partial (250 of 400 → p=4): the load closes on `towers_goods_4_0` → `kneel_goods_4_3`, and the unload opens `kneel_goods_4_3` → `towers_goods_4_0`. Turn-back: `moved` is set before `_goods_home` (trips13.gd:2875-2878), so p is the step of the goods that went home. The rise is bare (cargo 0) and closes with the empty `up` clips. Mutants R5 (unload p forced to 6) and R6 (1-tick turn-back work) are KILLED. Info f6, f7. |
| 6 | no dead paths | None. The `loaded` fallback (manifest without goods clips) is reachable only with an older manifest, which is intended (A56 "do not fake it"). |
| 7 | SLICE2_PLAY step 3 true | True by code: Recon Scout is `move_class: foot` (content/units.json:282-285), so "walks" is right, and the 60-tick answer window matches `RAID_ANSWER_TICKS`. "Lost: Recon Scout" comes from hud.gd:2279 `_name_of` and is NOT VERIFIED on screen. "Never fire first ... nor on a building" holds in all 14 fx72 traces (f3 is the uncovered case). |
| 8 | reva22 info items | f6 (only idle on hold fire): fixed (hold, attack_move, attack handled). f7 (the view tests copy `_deck13`): still a copy; under_floor_view.gd:2225 calls `FFV.deck_frame(v, cargo, load_max())`, the same path the tests take. Not a bug. f8 (`_bend` second loop, practice13.gd:562 `clear.get(c, _bend_clear(...))` evaluates eagerly): still there, perf only, the result is correct. Not a bug. |

## Mutants (all fresh; none repeats fx72 M1-M6/F1-F6, fx73 or chk2)
| id | file (sha256 before = after) | mutation | test | result |
|---|---|---|---|---|
| R1 | sim/systems/practice13.gd (f11f9b82…) | `RAID_ANSWER_TICKS := 60` → `5` | test_practice13s2 | KILLED (pass=12 fail=1: answers only in crew-fire ticks), restored identical |
| R2 | practice13.gd (f11f9b82…) | `target` filter → `if false and …` | test_practice13s2 | **SURVIVED** (pass=13 fail=0) → B-213, restored identical |
| R3 | practice13.gd (f11f9b82…) | attack drop `Movement.stop_path(unit)` → `pass` | test_practice13s2 | **SURVIVED** (pass=13 fail=0) → B-214, restored identical |
| R4 | presentation/view/full_floor_view13.gd (73e3593b…) | `closes = gup if load else up` → `up` | test_floor_view13 | KILLED (pass=24 fail=2), restored identical |
| R5 | full_floor_view13.gd (73e3593b…) | `p := _goods_step(moved, cap) if load else 6` | test_floor_view13 | KILLED (pass=24 fail=2), restored identical |
| R6 | sim/systems/trips13.gd (0a38079b…) | turn-back `turn_ticks := 1` | test_portal_load13,test_floor_view13 | KILLED (pass=37 fail=2: floor view; portal_load alone would not see it), restored identical |

Board: the `mutant.in_place` / `mutant.restored` facts were posted late (seq 6470-6481); see Evidence.

## NOT VERIFIED
- Whether Combat keeps firing at a stale `target` without R2's line (B-213 impact). By reading only.
- "Lost: Recon Scout" on screen. The Machine AI issuing `attack` on a building to a party scout (f3).
- A save/load round trip with an open answer window (f5). A top-up load (f7).
- hash5 / G13-off hash: not rerun. fx72-hash5.log, fx73-hash5.log and art8-hash5.log exist but I did not reproduce them.
- The fx72 trace set: I did not rerun it.
