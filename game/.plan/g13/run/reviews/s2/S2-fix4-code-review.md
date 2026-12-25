# S2 fix round 4: code review (reva22)

Reviewed HEAD 2454cbbe8 (g13-s2) against 84faacab5: `git diff 84faacab5 HEAD -- sim tests docs/g13/SLICE2_PLAY.md presentation`. That covers
practice13.gd, test_practice13s2.gd, test_portal_load13.gd (fx71), full_floor_view13.gd, under_floor_view.gd, test_floor_view13.gd and SLICE2_PLAY.md.
I left the art generators and assets out. The worktree has s2-art8's uncommitted edits in full_floor_view13.gd and test_floor_view13.gd, so I
mutated only HEAD copies of those two files, under RUN/tmp/reva22.

## Verdict: REJECT (narrow: test and evidence gaps; I found no code defect)

The round-4 code fixes the root causes. `_hold_fire` + the hold-fire settle remove the idle auto-engage that killed engineer 30 (B-169).
`_old_keys` defaults every setup key (B-168), the late-leave adds the after-send A55d guard (B-170), and B-200/B-201 are pure view changes.
My targeted tests pass. But:
- (f1) The test for B-169's unarmed filter is missing. Mutant M1 drops `can_build or can_gather` from `_unarmed`, which makes the Work Crew
  count as armed (it carries a pistol), and **test_practice13s2 still passes**.
- (f2) reva21's mutant evidence for fix round 3 is invalid: its harness never ran a test. My first sim mutant run had the same fault.
  After the fix I got through only M1 before the budget guard stopped me, so `_old_keys`, the late-leave, `_hold_fire` and the `_crew_of`
  filter have no valid mutant result.

## Evidence I ran
- Targeted tests: `RUN/evidence/s2/reva22-tests.log`: `RESULT pass=114 fail=0 files=7 time_ms=297266` / `TESTS OK`. The seven files were
  test_practice13s2, test_portal_load13, test_floor_view13, test_carrier_trips13, test_portal_motion13, test_orders13s2 and test_save13s2. The
  worktree held art8's WIP in full_floor_view13.gd and test_floor_view13.gd, and the log header records it.
- The unit probe `RUN/tmp/reva22/units.gd` (output in reva22-mutants.log) found these Human A unit types in the practice13_s2 match (keep 200,
  1500 ticks, sampled every 25):
  - `engineer`: weapon=pistol, can_build=true, can_gather=true, so `_unarmed` is true;
  - `recon`: weapon=carbine, so `_unarmed` is false.
  - The carrier `a_g13_carrier` has weapon "" in content13/units13.json, so it is unarmed.
- Mutants: `RUN/evidence/s2/reva22-mutants.log`. Runners: `RUN/tmp/reva22/mut.py` (sim, sha + byte restore), `runcopy.gd` + `all.sh` / `sim.sh`.

## Findings
1. **test_practice13s2.gd: B-169's unarmed filter is untested (mutant M1 survives).** Severity: minor (test gap, checks 2, 3, 7). Bug B-205.
   - `_unarmed` (practice13.gd, B-169 block) decides two things. `_hold_fire` / `_crew_of` use it to drop `last_attacker` and `target` when
     they are an unarmed Human A unit. `_crews` uses it for the walk's crew distance.
   - The engineer carries a pistol, so `can_build`/`can_gather` is the only thing that marks it unarmed.
   - With those two dropped (M1), all 10 tests pass: `RESULT pass=10 fail=0`, `MUTANT M1 rc=0 -> SURVIVED`, restored identical.
   - The 14 runs pass because the scouts never fire first: hold fire only returns fire. No run makes a Work Crew shoot a scout, so the
     return-fire filter is never exercised.
   - By reading, the filter also leaks within one tick. `_hold_fire` runs before Combat. Combat walks units in ascending id: crews 30, then
     scouts 86+. A crew that is ordered to attack hits a scout earlier in the same Combat pass. damage.gd sets `last_attacker`, and the scout
     can return fire in that tick (combat.gd `_` branch → `_return_fire`).
   - Repro: run M1. Probe `RUN/tmp/reva22/crewfight.gd` orders engineer 30 to attack a scout on hold fire. I wrote it but did not run it (budget).
   - The design has a cost too. A57b makes an armed Work Crew "unarmed", so the scouts cannot defend themselves against an attack the player
     orders from a crew. Check 2 asks about this. I record it as a design consequence, NOT VERIFIED in play.
2. **reva21's mutant table (S2-fix3-code-review.md) is invalid.** Severity: major (evidence, check 1). Bug B-204.
   - `RUN/evidence/s2/reva21-mutants.log` has 0 `FAIL`/`RESULT` lines. Every row reads `rc=1 -> KILLED` with no test output.
   - `mut.py` runs `subprocess.run(["bash", ...])` from Windows Python. That `bash` is not Git Bash, so it exits 1 at once.
   - My first run with the same script did the same. Copy-run M1..M6 returned rc=1 in seconds, with no output. I marked it INVALID in the log.
   - The fixed runner uses `C:/Program Files/Git/usr/bin/bash.exe` and makes the snippets CRLF-aware, because practice13.gd is CRLF.
   - So the round-3 kills (B-152, B-154, B-157, B-158) are unproven, and M10 "inconclusive" had the same cause.
3. **test_practice13s2.gd `test_b170_a_late_party_does_not_cut`: the re-arm after a late leave is not asserted.** Severity: minor (test gap).
   - It checks `String(s2.raid) in ["armed", "done"]`. If the `again` branch in `_leave_step` lost `s2.raid = "armed"`, the raid would end
     "done" and the test would still pass.
   - My mutant for this (M5) did not apply in the first run (CRLF), and I did not reach it in the rerun. NOT VERIFIED by mutant.
   - By reading, the late-leave neither loops nor strands the party:
     - it runs only from `sent` before `_begun`;
     - `_leave(late)` sets `via`/`out`, and `_leave_step` walks via the bend or straight home;
     - every scout is removed out of sight, or after RAID_HOME_LIMIT;
     - the re-arm happens once the party is empty, and `skip` stops the same trip from being picked again;
     - each later trip gets at most one spawn/leave cycle.
   - `away` and `stuck` are not cleared on re-arm. That is harmless: the new scouts get new ids, and saves use var_to_bytes, which keeps int keys.
4. **full_floor_view13.gd:407-408 (HEAD): the `deck_frame` doc is stale.** Severity: cosmetic. Bug B-206 (with f5).
   - It still says "Off the portal a deck with goods is the strapped one". After B-200 that holds only for a full load or an unknown capacity.
5. **SLICE2_PLAY.md step 3: the alert text "Lost: Recon".** Severity: cosmetic (check 9). Part of B-206.
   - hud.gd:2279 shows `Lost: <Content name>`, and `recon` is named "Recon Scout" in content/units.json, so the alert would read "Lost: Recon
     Scout". NOT VERIFIED on screen; another table may override the name.
   - The rest of step 3 matches dbg14-traces.md: 0 party shots at unarmed units, 0 unarmed lost, the recon killed by owner 1 in the forward
     runs. "Their walk keeps away from your Work Crew where it can" is true in the code, but the practice plan is unchanged (bend 9,11), so
     the crew is spared by hold fire, not by the walk.
6. **practice13.gd `_hold_fire`: only an idle scout is moved onto hold fire.** Severity: info (by reading).
   - If the Machine AI gives a scout an `attack_move`, or any auto-acquiring order, between the 10-tick `_astray` re-orders, Combat picks the
     target itself within the tick, after the filter has run.
   - The 14 traces show no case of this.
7. **The view tests copy `under_floor_view._deck13` instead of calling it.** Severity: minor (coverage, check 6).
   - test_floor_view13 reaches the view through `FFV.view_fields` + `FFV.deck_frame(v, cargo, load_max())`, and so does `_deck13`.
   - By reading the two match, but drift in under_floor_view.gd would not be caught.
8. **practice13.gd `_bend`'s second loop: the cache does no work.** Severity: info (perf). The second loop's
   `clear.get(c, _bend_clear(...))` evaluates `_bend_clear` even for cached cells.

## Checks
| # | check | result |
|---|---|---|
| 1 | reva21 findings fixed at root | f1/B-168: `_old_keys` (root). f2/B-169: the idle auto-engage is removed (root; filter untested, f1). f3/B-170: after-send guard, and the re-plan now runs before the late check and re-times `walk_in` (root). f4: fx71 tests for move, attack_move, hold, stop and a mixed selection. f5: the `_places` doc and the :333 comment are fixed; the "scout number n" comment occurs once (`_slot_pos`). The mutant proof is missing (f2). |
| 2 | `_hold_fire` safe, practice only | It touches only `s2.ids`. Combat, SquadAI and G12 are unchanged; `_still` is used only in practice13. A scout on hold fire returns fire at armed attackers. The exceptions are f1 (crew attack) and f6. |
| 3 | unarmed test right per unit type | engineer → unarmed (via can_build/can_gather), recon → armed, carrier → unarmed (no weapon). Right for all three. Untested (f1). |
| 4 | late-leave cannot loop or strand | PASS by reading (f3). The re-arm is not asserted. |
| 5 | view pure; `load_max()` read-only | PASS. portal_view returns a new dict, view_fields writes only into it, and load_max reads Content only. |
| 6 | under_floor_view matches full_floor_view13 | PASS by reading (f7). |
| 7 | no weakened tests | PASS. The 3 removed floor-view asserts expected `goods_travel` at kneel/rise; B-163/A56 now require the loaded clips, and the new asserts are stricter. practice13s2 dropped 400 (= cap, a duplicate) and added 50 and 350. portal_load13 removed nothing. |
| 8 | no dead paths | none found. Stale comment (f4). |
| 9 | SLICE2_PLAY step 3 true | True apart from the alert name (f5). |

## Mutants
| id | file (sha256 before) | mutation | test | result |
|---|---|---|---|---|
| M1 | practice13.gd (b4ca4f96…) | `_unarmed` = weapon-only (drops can_build/can_gather) | test_practice13s2 | **SURVIVED** (pass=10 fail=0), restored identical |
| M2 | practice13.gd | `_old_keys(w, s2)` call → `pass` | test_practice13s2 | NOT RUN validly (first run: harness fault; stopped before the rerun) |
| M3 | practice13.gd | late-leave guard → `if false and …` | test_practice13s2 | NOT RUN validly |
| M4 | practice13.gd | `_hold_fire` loop over `[]` | test_practice13s2 | NOT RUN (CRLF mismatch first, then stopped) |
| M5 | practice13.gd | drop the re-arm `s2.raid = "armed"` | test_practice13s2 | NOT RUN (CRLF mismatch first, then stopped) |
| M6 | practice13.gd | `_crew_of` → false | test_practice13s2 | NOT RUN validly |
| M7 | copy ffv_m7.gd (f5b5a8d8…; HEAD copy ce733126…) | B-200 partial frame off → `if false and capacity…` | 4 test_b200 methods on a HEAD test copy | KILLED (4/4 methods fail; control copy 0 fail) |
| M8 | copy ffv_m8.gd (1b6ecb94…) | B-201 order: ramp_a_down before towers_down | same | KILLED (test_b200_partial_load_is_continuous… door order) |

After all of them, `git diff --stat HEAD -- sim tests presentation` lists only full_floor_view13.gd and test_floor_view13.gd. Both are s2-art8's
WIP and I never touched them. practice13.gd is back at sha b4ca4f96….

## NOT VERIFIED
- Mutants M2-M6, which is the kill proof for `_old_keys`, the late-leave, `_hold_fire` and `_crew_of`.
- The crewfight probe (f1 leak). f3, f6 and f8 are by reading only.
- The "Lost: Recon Scout" text on screen.
- hash5 / G13-off hash: not rerun. chk1-hash5.log, fx71-hash5.log, art6-hash5.log and art7-hash5.log exist but are not reproduced.
- dbg14-traces.md: the handoff says part of the trace set ran before the final edits. I did not rerun it.
