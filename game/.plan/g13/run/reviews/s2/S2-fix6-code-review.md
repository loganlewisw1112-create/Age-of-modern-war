# S2 fix round 6: code review (reva24)

Scope: `git diff fa59b92d0 HEAD -- sim tests` at HEAD bc93ce1f2 (g13-s2): practice13.gd (B-212 touch line :925; B-213..B-215
`_hold_fire` / `_hits` / `_may_shoot` / `_shielded`), tests/test_practice13s2.gd (+4 tests), tests/test_still_load13.gd (new).
practice13.gd sha256 819c6351c3c2... = git blob 3c857fc17 = HEAD.

## Verdict: REJECT

B-212 is accepted as is: right root cause, right fix, a real regression test (mutant M1 killed). B-215 is rejected: its own rule
("a building only if it is armed, a turret ... and it hit the party") is not met for 12 of the 19 armed human_a building types (20 with the shared Guard Tower)
(finding 1, probe below). Recording a building in `_hits` has no test (mutant M3 survives, finding 2). Both are small fixes.

## Evidence I ran

- Targeted tests (HEAD, clean sim/tests): `RESULT pass=73 fail=0 files=8 time_ms=188542` / `TESTS OK`, RUN/evidence/s2/reva24-tests.log
  (test_practice13s2, test_still_load13, test_save13s2, test_save13, test_save, test_portal_load13, test_raids13, test_integrate13s2).
- 5 mutants, RUN/evidence/s2/reva24-mutants.log (runner RUN/tmp/reva24/mut.py = s2-fx74's mut.py with the poster id set to reva24;
  10 board posts `mutant.in_place` / `mutant.restored` from reva24 in board.jsonl, all five `"identical":true`).
- Turret probe, RUN/evidence/s2/reva24-turret-probe.log (RUN/tmp/reva24/turret_probe.gd: spawns each building for side 0 in a practice13_s2
  match and calls `Practice13._may_shoot(w, {id: w.tick}, 0, id)`, that is, the building hit the party this tick).
- Static scans: RUN/tmp/reva24/poswrites.py (direct `pos` writes in sim outside movement.gd / hot_state.gd / *13.gd and whether a
  `HotState.touch` / `set_pos` / destroy follows), RUN/tmp/reva24/blds.py (every building in content/**.json by faction and its
  weapon fields).
- After the run: `git diff --stat HEAD -- sim tests` is empty; practice13.gd sha256 819c6351... again.

## Findings

1. **sim/systems/practice13.gd:1018 `_may_shoot`: the armed-building test misses the turret7 and turret71 turrets.** Severity: minor
   (rule gap in this round's fix). Bug B-216.
   - What: a building counts as armed only when `Content.building(def).weapon != ""`. Human A's turret7 turrets (a_t7_autocannon,
     a_t7_automortar, a_t7_emp, a_t7_hmg_nest, a_t7_hulldown, a_t7_microwave, a_t7_railgun, a_t7_thermite) keep their weapon in the
     def's `t7` block (Turrets7.cfg_of, turrets7.gd:59-64). The four turret71 turrets (a_g71_flak, a_g71_hpm, a_g71_laser_ciws,
     a_g71_rotary_rail) keep theirs in their own config. Their `weapon` is empty.
   - Why it matters: these turrets fire through Turrets7/Turrets71 → `Damage.apply_hit(w, b, ...)`, which sets
     `target.last_attacker = building id` (damage.gd:180). `_hits` records the hit (`_shielded` is true for any Human A building), but
     `_may_shoot` returns false, so `_hold_fire` (:985) erases the scout's `last_attacker` every tick. The party then never answers
     a turret that is shooting it, although B-215's own rule says an armed building that hit the party may be answered. It errs on the
     safe side: the party still never shoots an unarmed unit.
   - Repro (reva24-turret-probe.log): `def=guard_tower content_weapon='hmg' ... may_shoot_after_hit_now=true`,
     `def=a_t7_hmg_nest content_weapon='' t7_weapon='g7_twin50' turret7=true ... may_shoot_after_hit_now=false`,
     `def=a_t7_autocannon ... t7_weapon='g7_ac30' ... false`, `def=a_g71_flak ... turret71=true ... false`, `def=depot ... false`.
     a_t7_hmg_nest is a G12 build item (content/g12/rules_g12_land.json:14 wood_works).
   - Fix direction (not mine to make): ask what actually fires, not the one key. For example, treat a building as armed when Combat's
     own `stats(e).weapon != ""` or `turret7` / `turret71` is set on its def. Add a_t7_hmg_nest (or any t7 turret) to
     test_b215_only_an_armed_building_that_hit_the_party_may_be_answered.
   - Other Human A armed buildings are right by the `weapon` key: a_atgm_bunker, a_coastal_battery, a_howitzer_pit, a_laser_ciws,
     a_popup_turret, a_sam_site, a_wall_tower, plus the shared guard_tower. a_fob (garrison) is right as unarmed: garrisoned infantry
     fire as their own unit entities, and those units stay armed units for `_shielded`.

2. **practice13.gd:1000 `_hits`: recording a building's hit has no test (mutant M3 survives).** Severity: minor (test gap). Bug B-217.
   - What: M3 keeps `_hits` to units only (adds `and kind == "unit"`). test_practice13s2 still passes: `RESULT pass=17 fail=0`.
   - Why: test_b215_only_an_armed... calls `_may_shoot` with a hand-made `{turret: tick}` dict and never goes through `_hits`. No test
     has an armed building hit a scout and then checks that the party may answer it (`s2.hit_by` holds the building, or the scout's
     `last_attacker` survives `_hold_fire`). This is the path finding 1 breaks, which is why the gap matters.
   - Repro: reva24-mutants.log, M3.

3. **tests/test_practice13s2.gd B-213 / B-214: honest, and enough.** Severity: info.
   - B-213: the late-shot check plus the field check on `target` killed R2 (fx74-mutants.log `RESULT pass=16 fail=1`). The comment
     says Combat reads only `last_attacker` for a scout on hold fire or a move, never `target`. So the target filter (:987) affects
     only the target field. The test asserts the field itself and says so. That is honest. I did not check the Combat claim line by line.
   - B-214: the test's own comment says the 0.3-tile position bound cannot fail alone. That is honest. The asserting part is the end
     state, `path` empty and `moving` false after 100 forced ticks, and it killed R3. It checks only the final tick, but a kept path
     would still be there, so that is enough.
   - No assert was weakened: the diff to test_practice13s2.gd is additions only (+172 / -0).

4. **tests/test_still_load13.gd: the practice case guards B-212; the G12 case is a control only.** Severity: info.
   - The practice case kills M1 (touch line removed): `FAIL test_still_load13::test_practice_party_on_its_places_moves_the_same_after_a_load`,
     `RESULT pass=1 fail=1`. It checks that the unit moved (`went > 0.1`), so it cannot pass because nothing moved.
   - The G12 case (an idle unit at t=200 ordered to move, 600 ticks hash-compared) passes with and without the fix. No direct `pos`
     write is involved, so it cannot catch this class. It still has value: it shows the save/load/compare harness gives no false DIFF
     on plain G12, which dbg15 §2 also measured. It is meaningful as a control, not as a regression guard.
   - Note: the test writes `user://still13-*.sav` and removes it afterwards. test_save does the same, so this is the suite's own
     convention.

5. **B-212 root cause: confirmed; no other G13 direct `pos` write on a live unit.** Severity: info.
   - The mechanism is in hot_state.gd:19, :37-38 ("A synced, clean, non-moving unit is not read from its dict"). dbg15-rootcause.log
     shows `touch` on the 4 scouts or `reset_movement` turning the DIFF into `SAME 600 ticks`. M1 confirms it.
   - G13 sim files: trips13.gd:1359/1382/1780/1802 write `trip.pos`, an integer route position, not an entity. trips13.gd:2258, :2314,
     :2513 and understrike11.gd:1406 write `pos` just before `w.destroy`. understrike11.gd:963 writes it just before
     `w.entities.erase` (quartered). understrike11.gd:1387 is followed by `HotState.touch` (:1393). understrike_floor11.gd:661 moves
     floor-local raider dicts (ids -1000-i, not in `w.entities`). network13, links13, freight13, fullfloor13, stock13 and raids13 have
     no `pos` write. practice13.gd:921 is the only one, and it is now touched.
   - G12, grep only and not audited (poswrites.py lists 36 writes with no touch, set_pos or destroy in the function). Most are
     buildings, jobs, bodies, aircraft or snapshots. The unit writes that could be in the same class are:
     tunnels10.gd:299 (units coming out of tunnel transit), cn_facility.gd:759 (APCs placed on their spawn tick), and
     g5_mech.gd:446/452 (drones, `moving` stays false). These are pre-existing and outside this round. They are listed for ORCH, not
     logged as bugs, because I did not reproduce any of them.

6. **B-215 `_may_shoot` / `_shielded`: no G12 or non-party path changes, no loop, no dead path.** Severity: info.
   - `_shielded`, `_may_shoot` and `_hits` are called only from `_hold_fire` (:971-987), which runs only for the s2 party (`_raid_step`,
     `_leave_step`). The removed `_crew_of` has no callers left (grep). `hit_by` may now hold a building id. It is G13-only s2 state and
     is pruned when the entity is gone (:1006).
   - Order rewrite: idle/hold → RAID_STANCE; a dropped attack → RAID_STANCE + stop_path; attack_move → one `move` (:982-983). Nothing
     turns a `move` or RAID_STANCE back into attack, so a tick does at most one rewrite per scout, re-done only if the Machine re-orders.
     That is not a loop (same as reva23 f4).
   - `_may_shoot(-1)` → `{}` → not shielded → true: harmless, because Combat ignores target -1. I saw no dead branch.

7. **tests/test_practice13s2.gd B-214/B-215 tests write `pos` straight into the dict with no `HotState.touch`.** Severity: info.
   - Where: test_b215_an_attack_order... sets the scout's `pos` each tick; test_b214 sets the crew's `pos` each tick.
   - This is the same pattern as B-212, so the native steering may hold a different position than the dict. The RED runs show the
     setups still bite (fx74-b215-red.log shots at t=75, 85, 95; M2/M4 kill test_b215_an_attack_order), so the results stand.
     Adding a touch would make the setup exact.

## Mutant table (all fresh; restored byte-identical, sha256 819c6351... before and after each)

| id | change (practice13.gd) | test | RESULT | verdict |
|---|---|---|---|---|
| M1 | remove the B-212 `SimWorld.HotState.touch(w, int(ids[n]))` line (:925) | test_still_load13 | `RESULT pass=1 fail=1` (practice case FAIL) | KILLED |
| M2 | `_may_shoot`: drop the building-without-weapon `return false` | test_practice13s2 | `RESULT pass=16 fail=1` (b215_only_an_armed... FAIL) | KILLED |
| M3 | `_hits`: record units only (`and kind == "unit"`) | test_practice13s2 | `RESULT pass=17 fail=0` | SURVIVED (f2, B-217) |
| M4 | `_shielded`: units only (pre-fix scope, no building clause) | test_practice13s2 | `RESULT pass=15 fail=2` (both b215 tests FAIL) | KILLED |
| M5 | `_may_shoot` window `<=` → `<` | test_practice13s2 | `RESULT pass=16 fail=1` (b215_only_an_armed... FAIL) | KILLED |

Note on M2: only the unit-level test killed it, not test_b215_an_attack_order_on_a_building_is_dropped. With M2 a building has no hit
record, so the window check still returns false. The 600-tick scene test therefore does not separate "unarmed building" from "armed
building that has not hit".

## NOT VERIFIED

- End to end: I did not run a t7 turret shooting a party scout to watch the answer being dropped. Finding 1 is shown by the
  `_may_shoot` probe plus reading damage.gd:180 and practice13.gd:985.
- hash5 / G13-off hash: not rerun by me (fx74-hash5.log, dbg15-hash5.log are theirs).
- The Combat claim that a hold-fire or move scout never reads `target` (B-213 comment): not traced.
- The G12 candidates in finding 5 (tunnels10:299, cn_facility:759, g5_mech:446/452): not reproduced.
- Full suite: not run (ORCH's).
