# S2 fix round 5, lane (b): determinism and saves (s2.hit_by and the new _hold_fire rewrites)

Reviewer: revb7 (Opus 5.5). I wrote none of this code. Commit under review: fa59b92d0 (HEAD of g13-s2). I read
`git diff 2454cbbe8 HEAD -- sim`, which is only sim/systems/practice13.gd (+47 -6): `RAID_ANSWER_TICKS`, `_hold_fire` (now rewrites
`idle`/`hold` to hold_fire, drops an `attack` on a crew it may not shoot, and turns `attack_move` into `move`), `_hits` (s2.hit_by)
and `_may_shoot`. The worktree's sim/ is the same as HEAD (`git diff --quiet HEAD -- sim`). Clean copies: `git archive <c> -- .` of
2454cbbe8 and HEAD in my scratchpad, each with `.godot/extension_list.cfg` and `global_script_class_cache.cfg` copied in (revb6's trap).
The G12 hashes in both copies match revb6's, so the native extension loaded.

## Verdict: ACCEPT (one pre-existing bug logged, B-212, not caused by this round)

s2.hit_by saves and loads exactly. At all four hit_by states, the live and loaded worlds match: s2 typed SAME, whole to_dict typed SAME,
and state_hash SAME on each of 600 ticks. Loaded keys and values stay `int:int`. A save from 2454cbbe8 with the party at its slots
loads at HEAD and plays 1500 ticks to `raid=done` with 0 script errors. G13 off and no-raid matches give the same 3000-tick hashes at
2454cbbe8 and at HEAD. Both new loops have a fixed order, and none of the state they keep is a float.

## Checks run

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 (`bash RUN/tools/hash5.sh . RUN/evidence/s2/revb7-hash5.log`) | `HASH5 PASS (5/5)`, e.g. `seed 1 expected 6ee9c0407535 got 6ee9c0407535 MATCH` | RUN/evidence/s2/revb7-hash5.log |
| 2. Live vs loaded (RUN/tmp/revb7/probe7.gd, built on revb6's probe: real SaveSystem file, typed compare of s2 and whole to_dict, 600 ticks with the hash compared every tick). Engineer 26 ("Work Crew") is put 3 tiles from scout 86 and given a real `attack` command at t=73 | `TARGET C:hit at=95 ... hit_by={ 26: 94 } loaded_hit_by={ 26: 94 } loaded_types=["int:int"] ... s2_typed=SAME whole_typed=SAME -> SAME 600 ticks`. `TARGET C:ans at=104` (a scout ShotFired at crew 26 this tick) `-> SAME 600 ticks`. `TARGET C:keep60 at=154` (crew sent home at t=95; entry exactly 60 ticks old, the last tick it is kept) `-> SAME 600 ticks`. `TARGET C:pruned at=155 ... hit_by={  } has_key=false ... -> SAME 600 ticks` (the key is erased when empty). `PROBE PASS mode=run (4 targets, 0 fail)`, `SCRIPT ERROR lines: 0` | RUN/evidence/s2/revb7-live-vs-load.log |
| 2b. The rewrite of `hold` (forced on scout 86 on both worlds every 30 ticks after the load, `--force=hold`) | `SAME 600 ticks`, `hold: 20, held: 20` (20 rewrites to hold_fire on each world) | same |
| 3. A 2454cbbe8 save at the slots (`--mode=save` in the 2454cbbe8 copy), loaded in the HEAD copy (`--mode=old`) | `SAVED slots at=243 err='' ... orders=["hold_fire", "hold_fire", "hold_fire", "hold_fire"]`, then `OLD old_slots.sav at=243 raid=sent keys=[... no hit_by ...] -> ran to 1743 raid=done party_left=0 removed_in_sight=0 hit_by_ticks=0 link=open`, `PROBE PASS mode=old`, `SCRIPT ERROR lines: 0` | same |
| 4. 3000-tick end hashes (`--mode=hash`) | Same in the 2454cbbe8 copy, the HEAD copy and the worktree: `g12 hash=3cfce4d7...`, `net13 hash=fc8e7e78...`, `practice13 hash=c92e530d...`, `practice13_s2_noorder raid=armed hash=f743eceb...` (these also match revb6's values) | same |

## Code read (item 5)

- `_hits`, hit recording: it loops over `ids`, an Array in spawn order. It keeps the larger tick for each crew (`at > hits.get(att)`),
  so the result does not depend on the order. It writes only s2.hit_by.
- `_hits`, pruning: it iterates `keys()` sorted ascending and erases from a copy of the keys. It also erases a crew that is gone, and it
  erases `hit_by` itself when the dict is empty. An old save has no key, and `s2.get("hit_by", {})` gives the default.
- State types: keys are `int(last_attacker)`, values are `int(last_hit_tick)`, and RAID_ANSWER_TICKS is an int const. A real file load
  keeps them `int:int` (check 2). No float is stored, and nothing reads random, the clock or the OS.
- `_hold_fire` writes only party units: `order`, `target`, `last_attacker` and the path (`Movement.stop_path`). The `attack_move` to
  `move` rewrite goes through `Movement.apply_command` with one unit, so `_player_default_form` returns early. The statics
  `_group_flow`/`_q_size` are reset at the end. It runs in `Network13.tick`, after `_apply_due_commands` and before `SYSTEM_ORDER`, which
  is the same place a player command is applied.

## Findings

1. **B-212 (pre-existing, not this round): a scout that starts moving right after a load does not step the same in the live and the
   loaded world.** Probe `--only=C:amove` saves at t=95 and then forces the same order on scout 86 in both worlds on the same tick:
   - `attack_move` gives `DIFF at tick 96 (.entities.86.pos: (14.47754, 7.010742) vs (14.4668, 7.007813))`. With `--start=7` the
     DIFF comes at tick 126.
   - `attack` on the crew (allowed, because the crew hit the party) gives a DIFF at tick 97.
   - G12's own route (`--force=cmd`, `Movement.apply_command` attack_move before the step) gives the same DIFF at tick 96 at HEAD.
   - In the 2454cbbe8 copy, which has no rewrite, `amove` gives a DIFF at tick 127 and `cmd` gives a DIFF at tick 96.

   So this round's rewrite did not cause it. Some runtime state that is not saved (a w.cache entry or native movement state is my guess,
   NOT VERIFIED) changes the first moving step after a load. The saved dicts compare SAME at the save tick. revb6's walking targets
   (A:away, A:via) were SAME, so the bug seems limited to a unit that stands still at the load and then starts to move.
2. **Info, no row: hit_by can outlive the party.** `_hold_fire` runs only while the party is alive. An entry left when the raid ends is
   never pruned. It is deterministic and saved, and entity ids only grow. This is the same kind of leftover as `away` in revb6's
   finding 1.

## NOT VERIFIED

- Whether B-212 also happens in a G12-only match (no G13). RUN/tmp/revb7/g12move.gd is written for that test but was not run: the
  guard nudged me first. The root cause of B-212 is not known.
- The AI's real `attack_move` or `hold` orders were not caught in the probe windows. The rewrites were checked by forcing the orders.
- test_practice13s2.gd and the save test files were not run by me.
