# S2 fix round 4, lane (b): determinism, saves, replays, speed

Reviewer: revb6 (Opus 5.5). I wrote none of this code. Commit under review: 2454cbbe8 (HEAD of g13-s2). I read
`git diff 84faacab5 HEAD -- sim`, which is practice13.gd only (240 lines changed, per `git diff --stat`): `_old_keys`, `_hold_fire`/`_crew_of`/`_unarmed`/`_crews`/`_crew_far`,
the bent-walk crew avoidance in `_bend`/`_bend_clear`, `_still`, `_leave` (late leave), `_begun`/`_too_late`, `_away`, and the A55d
let-through moved after the re-plan in `_wait_step`. I also read `git diff 84faacab5 HEAD -- presentation` (full_floor_view13.gd,
under_floor_view.gd). The worktree has uncommitted changes from other agents in assets/, docs/, tools/art/, tests/test_floor_view13.gd and
presentation/view/full_floor_view13.gd. None of them are in sim/. The scratch copies below are clean `git archive` copies.

## Verdict: ACCEPT

G13 off is unchanged. A G12 match, a G13 match with no practice, and practice13 with no raid (s2 off, and s2 on with no orders) give the
same 3000-tick hash at HEAD as at 84faacab5. At all six new party states, live and loaded worlds match: typed compare of s2 SAME, typed compare
of the whole to_dict SAME, and state_hash SAME on each of 600 ticks. Saves from 828118944 and from 84faacab5, taken in sent and in leaving,
load at HEAD, play on to `raid=done` and leave no scout, with 0 script errors. This also confirms B-168 is fixed.
`_hold_fire` writes only to party units. Every new loop has a fixed order, and no new state is a float. The view changes only read the sim.
No new bug rows. Three info notes follow.

## Checks run

| Check | Result line | Evidence |
|---|---|---|
| 1. G13 off vs G12, five seeds (`bash RUN/tools/hash5.sh . RUN/evidence/s2/revb6-hash5.log`) | `HASH5 PASS (5/5)`, seeds 1-5 each `MATCH` (e.g. `seed 1 expected 6ee9c0407535 got 6ee9c0407535 MATCH`) | RUN/evidence/s2/revb6-hash5.log |
| 2. Saves, replays, portal (`tests/run.sh --only=test_save13s2,test_save13,test_save,test_portal_load13,test_replay13`, APPDATA=RUN/tmp/revb6/appdata, which now holds `Godot/app_userdata`) | `RESULT pass=31 fail=0 files=5 time_ms=92724`, `TESTS OK`. The run includes the five new kneel refusal tests (`PASS test_portal_load13::test_a_mixed_selection_with_a_kneeling_carrier_is_refused_as_a_whole` and others) | RUN/evidence/s2/revb6-saves.log |
| 3. Live vs loaded. New probe RUN/tmp/revb6/probe.gd, built on revb5's raid_probe.gd: a real SaveSystem file save and load, typed compare of `practice.s2` and of the whole `to_dict()`, then live and loaded stepped 600 ticks with the same orders, state_hash compared every tick. Flow A: keep 200 fuel at Bunker 2 from Bunker 1 | `A:hold at=243` (all 4 orders `hold_fire` at their slots), `A:ret at=282` (a rifleman attacks scout 86, and a scout fires back this tick with `last_attacker` = the rifleman), `A:away at=894` (`away={ 86: [2, 19], 89: [2, 19] }` after an engineer was set at the home edge), `L:late at=309` (`again=true`, party held at its edge until the carrier was in the link, as in test_b170), `A:cut at=444`, `A:via at=842`. Each line ends `s2_typed=SAME whole_typed=SAME -> SAME 600 ticks`, with 0 SCRIPT ERROR lines | RUN/evidence/s2/revb6-live-vs-load.log |
| 4. Old saves, loaded at HEAD and played 1500 ticks (probe `--mode=old`). The 828118944 saves come from revb5's real build (RUN/tmp/revb5/old). The 84faacab5 saves come from a real 84faacab5 copy (`git archive 84faacab5` into my scratchpad, RUN/tmp/revb6/oldnew6.gd `--mode=save`, in RUN/tmp/revb6/old84) | `OLD old_sent.sav at=249 raid=sent keys=["raid", "ids", "at", "home", "cell"] -> ran to 1749 raid=done party_left=0 removed_in_sight=0` (828118944). `OLD old_sent.sav at=50 raid=sent ... -> ran to 1550 raid=done party_left=0` and `OLD old_leaving.sav at=846 raid=leaving ... -> ran to 2346 raid=done party_left=0 removed_in_sight=0` (84faacab5). `PROBE PASS mode=old (4 targets, 0 fail)`, `SCRIPT ERROR lines: 0`. (revb5's 828118944 at=249 save threw 542 x `'all'` and 929 x `'spot'` errors in 84faacab5 and stayed `leaving party=4`.) | same |
| 5. No side effects: end hashes after 3000 ticks (probe `--mode=hash`) in a clean 84faacab5 copy, a clean HEAD copy and the worktree | All three are identical: `g12 hash=3cfce4d7...`, `net13 hash=fc8e7e78...`, `practice13 hash=c92e530d...`, `practice13_s2_noorder raid=armed hash=f743eceb...` | same |
| 6. Per-tick cost, 2000 ticks of flow A (`oldnew6.gd --mode=time`), each build in its own scratch copy, alternated, run twice | 84faacab5: `total_ms=5012`/`4907`, `per_tick_us=2506`/`2453`, `worst_tick_us=44808`/`44607 at=19`. HEAD: `total_ms=3858`/`4138`, `per_tick_us=1929`/`2069`, `worst_tick_us=36127`/`38657 at=19`. Each build gives the same end hash on both runs (`dfef0fc2...` and `1c2cbdfd...`) | same |

On a busy machine HEAD came out faster than 84faacab5, so the run shows no measurable `_hold_fire` cost. It is busy-machine wall time from one scenario, not a gate.
The end hash of flow A changed (`dfef0fc2` to `1c2cbdfd`). That is expected, because the party now behaves differently. The worst tick is still the plan tick 19.

## Code read

**`_hold_fire` stays inside the party (item 5).** It loops over `s2.ids` or `alive` (spawn order) and writes only that unit's `order`,
`target` and `last_attacker`. The arrival block in `_raid_step` writes `pos`, `order`, `target` and the path for that party unit, plus the
existing `cache.erase("sim_index")`. `_crews`, `_crew_far`, `_crew_of` and `_unarmed` only read. Order of work: `Network13.tick`, and so
`_tick_s2`, `_raid_step`/`_leave_step` and `_hold_fire`, runs in `world.gd:step()` before the `SYSTEM_ORDER` loop that holds Combat (world.gd:700).
`_hold_fire` therefore clears a crew `last_attacker` or target before Combat reads it on the same tick. Machine AI orders come after Combat,
in `AiController.think`, and Combat sees them on the next tick after `_hold_fire` has run.

**Order and floats (item 5).**
- `_crews` sorts `[id, pos]`. `_crew_far` uses `any` (no order). `_bend` keeps the existing `[round(len*100), y, x]` sort and caps tries at 8.
- The `clear` dict is keyed by Vector2i and is only looked up.
- `_old_keys` iterates a literal dict. Its writes don't depend on order, and it writes only keys that are missing (setup at :245 writes all
  nine, so it adds nothing to a state this build made).
- `_away` reads `_edges` (sorted `[len_sq, y, x]`).
- New s2 values are ints, int arrays, a bool (`again`), and `away` as `{int id: [int, int]}`. None is a float. var_to_bytes keeps the int keys:
  A:away compares SAME with typed keys after a real file load. Float maths stays in geometry and decisions, as in 84faacab5.
- Nothing new reads random, the clock or the OS (`_unarmed` reads Content).

**Presentation stays pure.**
- `FFV.view_fields` takes the fresh dict that `Trips13.portal_view` builds (it returns a new literal) and adds `span`/`moved` to it.
- `deck_frame` and `_work_frame` only read.
- `under_floor_view._deck13` only reads `net.trips` and `goods_of`.
- No sim write was found in either file's diff.

## Findings

1. **Info, no row: stale s2 keys.** `away` is never cleared. It stays after `done` (probe: `&"away": { 89: [2, 11] }` in a finished
   flow A s2), and the `again` reset erases `all, bent, seen, cut, left, via, out, again` but not `away`. Entity ids only grow
   (`world.gd:1118 next_id += 1`), so a stale entry can never steer a later scout. It is deterministic and saved, so it is harmless. It only
   makes s2 bigger.
2. **Info, no row: per-tick work in every practice13_s2 match.** `_old_keys` builds a 9-key dict and calls `_human_a` (which sorts the
   faction ids) on every tick in every state, including `done`. That is trivial next to the 2 ms tick above. `_too_late` (a `_enter_in` lookup)
   runs every tick of `sent` until the raid has begun.
3. **Info, harness trap (posted as a fact).** A `git archive` copy also needs `.godot/extension_list.cfg`, not just the class cache. Without it
   the native `res://bin/rts_core.gdextension` does not load, and every hash is different (G12 3000-tick `44830a32...` against `3cfce4d7...`),
   but the run stays stable. My first HEAD copy lacked the file. I threw those numbers out and re-ran with the file. The finding comes from
   comparing the copies, not from this commit.

## NOT VERIFIED

- No real 828118944 save taken in `leaving` was tested. The only 828118944 "leaving" file (revb5's) was written at tick 6000 with
  `raid=done`. The leaving path for a party with no record is covered by the real 828118944 `sent` save, which `_old_keys` turns into
  leaving, and by `test_b168` (stripped keys, not run by me).
- In L:late the party is held unseen at its edge, so it is removed on the next tick. A late party already walking in sight was not probed.
- A:ret puts a rifleman by script (teleported next to a scout, with a real `attack` command). The return fire is only as checked by the hit
  condition (a scout's ShotFired with `last_attacker` = the rifleman). I did not check whether a scout ever returns fire at a Human A building.
  That question belongs to reva's lane (B-169 behaviour).
- test_practice13s2.gd and test_floor_view13.gd were not run by me (not in my brief).
- The "raid=" field in the probe TARGET lines is the live raid after the 600 ticks, not the state at the hit. The hit state is the target's
  condition (probe `_hit`).
- Timing is busy-machine wall time from one scenario, run twice per build.
