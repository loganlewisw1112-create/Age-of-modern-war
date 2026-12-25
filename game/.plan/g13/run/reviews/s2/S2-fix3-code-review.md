# S2 fix round 3: code review (reva21)

Commit reviewed: 84faacab5 against 828118944. Diff: `git diff 828118944 84faacab5 -- sim tests docs/g13/SLICE2_PLAY.md` (practice13.gd, trips13.gd,
understrike_floor11.gd, test_portal_load13.gd, test_practice13s2.gd, SLICE2_PLAY.md). The art commits are out of scope.
Contracts: A49, A53 and its amendment, A55 (d)-(g), A56. Bugs: B-152..B-158.

## Verdict: REJECT

The sim fixes for B-152, B-154, B-157 and B-158 are root fixes, and the mutants confirm the tests catch them. Check 3 fails, though. A
practice13_s2 save from 828118944 that is mid-raid throws a SCRIPT ERROR on every tick, and its party is never removed (f1). Also, the
practice party kills the player's Work Crew on its walk in, and SLICE2_PLAY step 3 does not say so (f2).

ORCH can downgrade f1 to minor by ruling that pre-fix-3 slice 2 saves are out of scope, since slice 2 is not merged. Even then, f2 needs a
fix or a line in SLICE2_PLAY.md.

## Evidence I ran

- Targeted tests: `RUN/evidence/s2/reva21-tests.log`. Result line: `RESULT pass=179 fail=0 files=9 time_ms=863749` / `TESTS OK`. The nine
  files are test_practice13s2, test_portal_load13, test_carrier_trips13, test_cut_freight13, test_trips13, test_orders13, test_orders13s2,
  test_understrike11 and test_save13s2. The tree was 84faacab5, and the only difference in sim/tests was tests/test_floor_view13.gd (s2-art6).
- Probe `RUN/tmp/reva21/probe.gd`: `RUN/evidence/s2/reva21-probe.log`. It has 4 modes (lost, noparty, oldsent, oldleave), keep 200 forward.
- Mutants: `RUN/evidence/s2/reva21-mutants.log`, written by `RUN/tmp/reva21/mut.py`. Each run records the sha first, applies one exact
  replacement, runs the test and restores the bytes. After restoring, the sha is checked.

## Findings

Bugs logged: f1 is revb5's B-168 (same defect, logged first; my probe confirms it, reva21-probe.log), f2 is B-169, f3 is B-170,
f4 and f5 are B-171.

1. **practice13.gd:777, :798, :828: an older save's `practice.s2` crashes the raid script.** Severity: major (check 3).
   - What: the 828118944 `s2` holds only `raid, ids, at, home, cell` (plus `cut` and `left`). The new `_raid_step` reads `s2.all` (:798)
     and `s2.trip` (:777) directly. `_leave_step` reads `s2.spot` (:828) directly. No save migration touches `practice`. I grepped
     sim/save_system.gd and found no reference.
   - Repro: probe modes `oldsent` and `oldleave` swap in the old shape at t=50. Each then logs `SCRIPT ERROR: Invalid access to property or
     key 'all'` (or `'trip'` or `'spot'`) on every tick, 2700 errors in all. Both runs end `raid=leaving` at t=1400, with the four scouts
     still on the map.
   - Why: check 3 requires that the new s2 keys load from older saves. Only `bend` (`_bend_of`), `slots`, `index`, `late` and `skip` use
     `get` with a default. `all`, `trip` and `spot` do not, nor `side` and `lead` in `_wait_step` (that state cannot come from an old save).
   - Fix direction: give every new key a `get` default (`all` falls back to `ids`, `trip` to -1, `spot` to `cell`), or treat a pre-fix-3
     `sent` or `leaving` state as `leaving` with the edge at `home`.
2. **practice13.gd walk in (`_spawn_raiders` / `_raid_step`): the scripted party kills Human A's Work Crew.** Severity: minor (practice),
   and a doc error (check 8).
   - What: in probe `lost` (keep 200 forward), `t=198 LOST engineer id=30 ... "cause": "killed", "killer_owner": 1` at (12.9, 11.9),
     beside the party's walk from the west edge (2,11) to its spot (14,7). The control `noparty` (practice raid switched off at t=0, same
     match) loses no engineer in 1400 ticks. This is the "Lost: Work Crew" alert in dbg12-cut.png: hud.gd:2279 shows "Lost: <name>" for a
     unit killed by a non-neutral side. dbg12-cut.png was rendered fresh at 21:40 with s2-dbg7's shot.gd (keep 200). Its sha 43928f6a… equals
     RUN/tmp/s2-dbg12/shots/dbg7-cut.png, not the older evidence/s2/dbg7-cut.png.
   - Answer: yes, the practice party causes it. The engineer dies only when the party is present. The event has no killer id, so I have not
     verified whether a party scout fired the last shot or a Machine AI unit it drew in did.
   - Why: SLICE2_PLAY step 3 says the party "trade[s] shots with your recon car if it is near". It does not say a Work Crew dies. The
     recon's death is `bled_out` with `killer_owner -1` in both runs, so it is not a "Lost" alert. The test asserts no party shots at
     buildings, but nothing about Human A unit losses. "Lost: Work Crew" in the owner's step 3 looks like a bug to the owner.
   - Fix direction: keep the walk in out of the scouts' gun range of Human A's units at their start positions, or hold fire on the walk in.
     Otherwise SLICE2_PLAY says it in one line and a test asserts the expected loss.
3. **practice13.gd:767-790 `_raid_step`: no lateness guard after the party is sent.** Severity: minor (A55d risk). NOT VERIFIED by repro.
   - What: the A55d let-through (`late` / `skip`) is decided only in `_wait_step` before the spawn. Once the party is sent, `_raid_step`
     marks the link seen whenever `enter[0] <= lead`. With the carrier already in the link that is always true, and there is no upper bound
     for lateness. Also, the visible-edge re-plan in `_wait_step` (:695-707) moves `home` to another edge without recomputing `walk_in`
     against `lead` and `late`.
   - Why: a slow walk (Machine AI orders, steering, a farther edge after the re-plan) lets the cut land with the carrier inside the
     raiders' reach, which A55d forbids. The traces never hit this, because the edges stayed unseen.
4. **understrike_floor11.gd:468 and test_portal_load13.gd: B-154 coverage.** Severity: minor (test gap, check 4).
   - The test sends only `move` through preview. `hold` refusal, `stop` acceptance and a mixed selection are untested.
   - `stop` is accepted and only erases `uorder`. The kneel runs on, and `kneel.order` is restored at the rise, so stop never cancels a
     kneel. The kneel always ends by time (`k.until`), and a vehicle that is gone or re-ordered ends it (trips13.gd:2862-2868). So the
     refusal cannot strand a carrier.
   - A selection with a kneeling carrier in it refuses the whole order for every unit (UX).
   - Mutant M10 (drop `hold`) came back rc=1 with no FAIL line: inconclusive, see the table.
5. **practice13.gd:468-470, :333: stale comments.** Severity: cosmetic (check 7).
   - :468 "The place of scout number n of the party" is an orphan left above `_places`. `_slot_pos` is at :432.
   - The `_places` doc says it returns `[edge, spot]`, but it returns `[edge, spot, bend]`.
   - :333 "kept from the spot-based place" refers to a removed design.
   - Every const and static func in practice13.gd is used. I counted references for each, and none is defined without use.
6. **trips13.gd:2428 `job_event_spy`: a test hook in sim.** Severity: info. It is never hashed or saved. If a test fails between setting
   and resetting it, it stays an Array for later tests (memory only).
7. **trips13.gd:2877 turn-back work time.** Severity: info. NOT VERIFIED. `_stop_ticks(w, trip, "unload")` returns `ship.ticks` when
   Freight13 set it for the job. The turn-back unload then lasts as long as the job's stop, not the deck's pallets.
8. **practice13.gd:695-707: re-plan cost.** Severity: minor perf. NOT VERIFIED. While a spawn edge is visible and no slots are found, every
   tick re-runs `_places` / `_slots`, and with them `_bend`'s A* via `Movement._compute`.

## Checks

| # | check | result |
|---|---|---|
| 1 | root fixes | B-152: the event fires once, from the rise (trips13.gd:2902-2904), with the `_tick_stop` fallback only when not unloaded13. B-154: validator refusal (floor11:468). B-157: `_unload_here` now true for returned trips and kneels; goods move at the kneel→work edge (trips13.gd:2876-2883). B-158: ceil (:2937). B-153/155/156: `_carries_goods`, timing from `_enter_in` (real state), slots and edge. All are root fixes; f3 is a residual risk. |
| 2 | Raids13 / SABOTAGE_TICKS unchanged | PASS. raids13.gd is not in the diff stat (6 files). practice13 only calls `R._mark_seen`, `_candidates` and `_main_cell`. |
| 3 | practice13 only in the practice match; old saves | Gating PASS: network13.gd:322 runs only with `net.practice`, `_slice2` only with cfg.practice13_s2, and only for the Human A side. Old saves **FAIL** (f1). |
| 4 | kneel refusal cannot strand; stop works | PASS with gaps (f4). |
| 5 | turn-back conserves stock | PASS: test asserts stock + cargo every tick, `moved_outside == []`, all fuel back. Mutant M3 killed. |
| 6 | tests not weakened | PASS. The only removed line in test_practice13s2 is a comment. test_portal_load13 changed `== 3` to `== 4`, which A56/B-158 requires, and added asserts. Carrier test files are unchanged in the range. |
| 7 | dead code / stale constants | No dead code. Stale comments (f5). |
| 8 | SLICE2_PLAY step 3 true | Mostly: edges (2,11) and (15,2), cell (13,7), first seen about 8 tiles, held 3-8 tiles inside, rev about 4 tiles, and the 1/50 let-through match dbg11-trace-*.log and dbg12-traces.md. Missing: the Work Crew loss (f2). |
| 9 | faction rules | PASS: the practice runs only for the lowest Human A side, and the party is the Machine side's. The kneel refusal applies only to units on a G13 trip, and `Network13.on` guards it. |

## Mutants

All were restored byte-identical (`identical=True` for every one). Afterwards `git diff --stat 84faacab5 -- sim tests` shows only
tests/test_floor_view13.gd (s2-art6).

| id | file (sha before) | mutation | test | result |
|---|---|---|---|---|
| M1 | trips13.gd (0a38079b…) | `_tick_stop` unloaded guard → `if true:` (B-152) | test_portal_load13::test_the_unloaded_event_fires_once | KILLED |
| M2 | trips13.gd | `_unload_here` returned branch → `if false and …` (B-157) | …::test_a_cut_after_loading_holds_and_returns_the_goods_to_stock | KILLED |
| M3 | trips13.gd | turned-back kneel skips `_goods_home` (goods move at trip end) | same | KILLED |
| M4 | trips13.gd | `kneeling()` → `return false and …` (B-154) | …::test_a_kneeling_carrier_refuses_a_move_order_until_it_has_risen | KILLED |
| M5 | trips13.gd | pallet_step ceil → round (B-158) | …::test_the_view_fields_follow_the_stages | KILLED |
| M8 | trips13.gd | rise fires `unloaded` for a turned-back trip | …::test_a_turned_back_carrier_fails_the_job_without_an_unloaded_event | KILLED |
| M10 | understrike_floor11.gd (4f535aa4…) | drop `hold` from the refusal | …::test_a_kneeling_carrier_refuses… | INCONCLUSIVE: rc=1 but no FAIL or RESULT line captured; it probably survives (the test sends only `move`) |

I did not run the practice13 mutants M6, M7 and M9. Their snippets are in RUN/tmp/reva21. I stopped at 70% of the call budget.

## NOT VERIFIED

- Whether a party scout or a Machine AI unit fired the shot that killed the Work Crew.
- f3, f7 and f8 are by reading only.
- The kill result of M6, M7 and M9.
- hash5 and G13-off hash: I did not rerun them. dbg12-hash5.log reports HASH5 PASS, but I did not reproduce it.
