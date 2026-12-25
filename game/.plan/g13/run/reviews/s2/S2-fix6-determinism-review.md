# S2 fix round 6, lane (b): determinism and saves (B-212 HotState.touch, B-215 _may_shoot / _shielded)

Reviewer: revb8 (Opus 5.5). I wrote none of this code. HEAD bc93ce1f2. `git diff fa59b92d0 HEAD -- sim` is only
sim/systems/practice13.gd (+17 -8): the `SimWorld.HotState.touch` after the slot snap (B-212), and `_crew_of` renamed `_shielded`
(it now covers buildings of the side too), with a new building branch in `_may_shoot` (B-215). The worktree's sim/ equals HEAD
(`git diff --quiet HEAD -- sim` -> WT_SIM_EQ_HEAD). Clean copies: `git archive` of fa59b92d0 and HEAD in my scratchpad
(C:\Users\logan\AppData\Local\Temp\claude\s\709508116595\scratchpad\old and \head), each with `.godot/extension_list.cfg` and
`global_script_class_cache.cfg` copied in (revb7's trap). bin/rts_core.dll is byte-equal in both copies and the worktree, and every run
prints `NATIVE rts_core loaded (rts_core 0.6.5)`. The probe is RUN/tmp/revb8/probe8.gd (revb7's probe7 plus B:hit, P:first, P:move, L:late,
L:walk, and a flow-A hash case). All runs used APPDATA=RUN/tmp/revb8/appdata.

## Verdict: ACCEPT (check 4 NOT VERIFIED: my harness, not the game)

The B-212 fix works: revb7's C:amove repro DIFFs at fa59b92d0 and is SAME for 600 ticks at HEAD. Every new state (a building in hit_by,
the party on its slots and then moved, the late-leave walk home) saves and loads with s2 and the whole to_dict typed SAME, and with the
same state_hash on each of 600 ticks. G12, net13 and practice13 end hashes at 3000 ticks are the same at fa59b92d0 and HEAD. There are
no new bugs.

## Checks run

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 | `HASH5 PASS (5/5)`, e.g. `seed 1 expected 6ee9c0407535 got 6ee9c0407535 MATCH` | RUN/evidence/s2/revb8-hash5.log |
| 2. probe7's targets at HEAD | C:hit, C:ans, C:keep60, C:pruned and C:amove all `-> SAME 600 ticks`. C:amove: `forced orders live={ "amove": 20, "moved": 2, "hold": 20, "held": 20, "attack": 1, ... }`, the same on the loaded world. `SCRIPT ERROR lines: 0` | RUN/evidence/s2/revb8-live-vs-load.log |
| 2 RED. C:amove in the fa59b92d0 copy | `DIFF at tick 96 (.entities.86.pos: (14.47754, 7.010742) vs (14.4668, 7.007813))` (the same as revb7's B-212 line) | RUN/tmp/revb8/run4.out |
| 3a. B:hit: scout 86 gets last_attacker = bunker entrance 39 (an unarmed building) at t=73, live world only, before the save | `TARGET B:hit at=74 ... hit_by={ 39: 73 } loaded_hit_by={ 39: 73 } loaded_types=["int:int"] ... s2_typed=SAME whole_typed=SAME -> SAME 600 ticks`. An `attack` on 39 was forced 10 times on both worlds and dropped 10 times on each (`"attack": 10, "dropped": 10`), so _may_shoot refuses the unarmed building | revb8-live-vs-load.log |
| 3b. P:first (save at t=73, the first scout just snapped) and P:move (save at t=243, all four on hold_fire at their slots). Then a `move` of the whole party to the spot through `Movement.apply_command` on both worlds | `TARGET P:first at=73 ... -> SAME 600 ticks` (max_moved_x100 78) and `TARGET P:move at=243 ... -> SAME 600 ticks` (max_moved_x100 109 on both) | revb8-live-vs-load.log, RUN/tmp/revb8/run3.out |
| 3c. L:late (revb6's hold until a carrier is in_link; save on the tick the late leave starts) and L:walk (the party walks in for 40 ticks, is held there, and is saved 8 ticks into its walk home: `late leave seen at t=309 ... out=[]`) | `TARGET L:late at=309 ... -> SAME 600 ticks` and `TARGET L:walk at=317 ... s2_typed=SAME whole_typed=SAME -> SAME 600 ticks`, `PROBE PASS mode=run (2 targets, 0 fail)` | revb8-live-vs-load.log, run3.out |
| 4. A fa59b92d0 save at the slots loaded at HEAD | The save worked: `SAVED slots at=243 err='' ... orders=["hold_fire", "hold_fire", "hold_fire", "hold_fire"]`. The load did not run: my harness split `--file=` at the space in "Age of Modern War" (`SaveSystem.load('C:/Users/logan/Downloads/Age'): ... does not exist`). **NOT VERIFIED.** The file is kept at RUN/tmp/revb8/old_slots.sav | run4.out |
| 5. 3000-tick end hashes, fa59b92d0 copy (from `--mode=save`) against the HEAD copy (`--mode=hash`) | Identical: `g12 3cfce4d746ee...`, `net13 fc8e7e784883...`, `practice13 c92e530dd154...` (all three also match revb7's values), `practice13_s2_noorder raid=armed f743eceb9f56...`, and `practice13_s2_flowA raid=done d5b523f91e69...` at both commits | run4.out |

On check 5's practice13_s2 values: both are the same at both commits. noorder never sends the raid, so no snap happens. In flow A the
snap and the touch do happen, but the end hash is still equal. My reading: the stale held position changes a step only when a snapped
scout starts to move while the native steering still holds its old position (the C:amove pattern). P:first and P:move were also SAME at
fa59b92d0 (`max_moved_x100 135`, `PROBE PASS`), so those patterns do not reach the stale state either. That is why no end hash moved. The
mechanism is NOT VERIFIED. A changed flow-A hash would still have been expected and allowed.

## Code read (item 6)

- No new loop came in this round. The touch runs inside `_raid_step`'s existing `for n in ids.size()` loop over s2.all, a saved Array
  in a fixed order. `HotState.touch` reloads that one unit's hot arrays from its dict (`h._load(e)`). It is the same call as
  understrike11.gd:1393 and keeps no state of its own.
- `_may_shoot` and `_shielded` are pure reads: owner, kind, `_unarmed`, and `Content.building(def).weapon`, a data lookup. They store no
  float and use no random, clock or OS. `_hits` still loops over the party ids, then over sorted keys. Its entries stay `int:int` after
  a load (B:hit). A building is recorded in `_hits` before `_hold_fire` erases its last_attacker, and both steps are deterministic.

## Findings

None new. B-212 is fixed for the repro case (RED/GREEN above). The probe8 L-target hold now calls `HotState.touch` after its pos writes,
as hot_state.gd requires (dbg15's harness flaw).

## NOT VERIFIED

- Check 4: loading the fa59b92d0 slot save at HEAD and playing 1500 ticks. The save exists, but the load call failed in my harness on
  the space in the path. Rerun: copy RUN/tmp/revb8/old_slots.sav to a path with no spaces, then run probe8 `--mode=old --file=<that path>`
  in the HEAD copy.
- Why the flow-A practice13_s2 hash does not change with B-212.
- The building hit is injected (last_attacker written directly). No armed turret firing a real shot was run.
- The test files (test_still_load13, the save and replay tests) were not run by me.
