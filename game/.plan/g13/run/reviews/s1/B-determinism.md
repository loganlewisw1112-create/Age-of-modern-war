Verdict: ACCEPT (no blocking fault found; three minor findings, one test gap)

# Slice 1 review B: determinism, saves, replays (revb1)
Scope: `git diff 979f0fbd..HEAD` for sim/, native/, content/ and the G13 sim tests. presentation/ not reviewed (still being edited).
Probe: `.plan/g13/run/tmp/revb1/probe_busy.gd` (parts save, replay, hostile, lock). Evidence: `.plan/g13/run/evidence/s1/revb1-*.log`.

## What I ran, with result lines
| Check | Command / evidence | Result line |
|---|---|---|
| G13 off = G12 (5 seeds) | `bash RUN/tools/hash5.sh . RUN/evidence/s1/revb1-hash5.log` | `HASH5 PASS (5/5)`; all five equal the reference (6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37), same as wp2c-r16-hash5.log |
| Saves, busy 4-bunker match, 9000 ticks x 3 seeds | probe `--part=save --seed=1/2/3`: run A straight; run B file save+load at 19 ticks; run C to_dict -> var_to_bytes -> from_dict at the same 19 ticks; hashes every 50 ticks; count_check every tick in all runs | revb1-save-s1/2/3.log: `mode=file loads=19 ... load_mismatch=[] first_divergent_tick=-1 first_err='' -> PASS` and the same for `mode=dict`, all three seeds; straight runs `first_err=''` |
| Save content | the runs cover 4-7 bores incl. re-bores of collapsed spans, lining start, cave-ins, damage collapses, crew reopens, sends both ways, cancels, trips turning back and waiting (seed 3), capture at 5200 and retake at 5900, a destroyed bunker at 6800 (2 LinkLost), refusals of many kinds; saves at mid-bore (t2), lining start (2601), capture (5201), destroy (6801) plus 14 random ticks | event tallies in each log's `straight` line |
| Old G12 save + fixture | covered by test_save13 (run by wp5/ORCH, 3/3); not rerun by me | NOT rerun |
| Replay, G13 on | probe `--part=replay`: practice match, connect, Atlas queue, send, duplicate send, cancel, resend, Atlas send, reopen orders, return sends, line orders, plus refused orders (no link, bad link id, other side) | revb1-replay.log: `REPLAY on: ok=true checked=43 why='' end_equal=true`; through a file: `ok=true checked=43` |
| Replay before units_hash | same record with `header.units_hash` erased | `check='' ok=true checked=43` |
| Wrong units_hash | header units_hash = "0000" | `This replay was made with different unit data and cannot be rerun.` |
| Replay, G13 off | plain match, all five network13 orders submitted, a G12 order | `refusals=[5 x "UNDERSTRIKE III is not on in this match."] has_network13=false ok=true checked=13` |
| Hostile orders | probe `--part=hostile`: 5 order types x 7 id fields x 9 bad values (String, null, [], {}, 1.5, -1, max int, true, Vector2), each field missing, other side, dead bunker, vehicle already travelling, cancel from the wrong bunker | revb1-hostile.log; see F1 |
| Mutation tests | 8 mutants, each in its own copy outside the repo (copies deleted), targeted test files | revb1-mut-*.log; control copy `RESULT pass=34 fail=0 files=3` |

## Findings (reproduced)
### F1. minor: malformed id fields are not refused and two orders half-apply
- Where: every `int(cmd.get(...))` in network13.gd:207-210, links13.gd:82, :88, :97, :123, :131, :142, :169-187, trips13.gd:280, :337, :351-357.
- Steps: probe `--part=hostile` (revb1-hostile.log). With a field set to null, [], {} or a Vector2, `int()` raises `SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.` (236 times in the log); the validator aborts and `preview_command` returns "" (lines `HOSTILE accepted? ...`); at the step the order is treated as valid and apply runs until it hits the same error.
- Wrong state left behind: `network13_connect` with a valid portal pair and `vehicle_id=null` creates the link and emits Network13BoreStarted (links13.gd:172) before it fails at :174, leaving `link 114 ... state=boring bore={ "from": 56, "borer": -1, ... }` with no `bore.owner`; both portals are now taken. `network13_line_link` with a bad vehicle_id writes `lining {atlas: -1, ...}` at :181 before failing at :182 (`link 109 ... lining={ "atlas": -1, ...}`). count_check stayed [] and nothing crashed.
- Root cause: no type check on order fields. The class is older than G13: G12's `_common_validate` (world.gd:832 `int(c.building_id)`) fails the same way (control in the log: `queue_unit building_id=null preview=''`). The half-applied G13 records are new.
- Reach: only crafted orders (a hand-edited replay or a UI bug); the HUD sends ints. Fix: in `Network13.validate_command`, refuse any present id field whose type is not int/float with one plain line, and apply after the record is complete (set borer/atlas before `_new_link`/the lining dict is stored).
- Strings, floats, -1, max int, true and missing fields are all refused in plain words ("Choose a parked vehicle.", "Select a bunker entrance you control.", etc.). Other side: "Not your building."; dead bunker: "Not your building."; already travelling: "This vehicle is already on its way."

### F2. minor (test gap): the issuer half of refusal 3 is not pinned by any test
- Mutant m5 deleted network13.gd:211-212 (issuer faction_def != human_a). test_fct13 still `RESULT pass=8 fail=0` (revb1-mut-m5.log).
- Why it survives: every test case also has an entrance whose owner fails refusal 3 or 4, so the order is still refused, only with refusal 4's words. C5 says refusal 3 comes before 4 for a non-Human issuer with a missing or foreign entrance. Add one test: Machine issuer, building_id of a Human A bunker it does not own -> "Only Modern Human bunkers can do this."

## Mutation results (each mutant in a copy outside the repo)
| Mutant | Rule broken | Tests run | Result |
|---|---|---|---|
| m1 trips13.gd:235 reservation not stored | A6 reservation | trips13, cut13, network13 | killed, `pass=13 fail=17` |
| m2 trips13.gd:243 `_release` does nothing | reservations released | trips13, cut13 | killed, `pass=6 fail=13` |
| m3 trips13.gd:89 `_cut_ahead` false | R16 no trip passes a cut | cut13, net_flow13 | killed, `pass=18 fail=1` (only test_save_in_every_phase) |
| m4 links13.gd:564 lined links can collapse | lined cannot collapse | links13, cut13 | killed, `pass=23 fail=2` |
| m5 network13.gd:211 issuer faction check removed | C5 refusal 3 / FCT | fct13 | SURVIVED, `pass=8 fail=0` (F2) |
| m6 economy.gd:66 no transit population | count once (population) | network13, trips13 | killed, `pass=19 fail=1` |
| m7 replay12.gd:107 units_hash not compared | SAFE-01 units_hash | replay13, replay12 | killed, `pass=8 fail=1` |
| m8 links13.gd:417 severed link kept by any trip naming it | R14 / B-003 | net_flow13, cut13 | killed, `pass=17 fail=2` |
Note on m3: only one test kills it. R16's turn-back-into-a-cut case is guarded by that single save test; a direct test (a trip past the cut turned back toward it) would be stronger.

## Reading results (not run)
- Determinism: every G13 loop over network13 dicts goes through sorted keys (network13.gd:37, links13.gd:22, trips13.gd:28). No RandomNumberGenerator, randi/randf, Time or OS call in any G13 sim file. Floats: trip step is `int(round(speed*1000))/TICK_RATE` (trips13.gd:362), positions are Vector2 like G12's floor code. `count_check` iterates `w.factions` unsorted but is test-only. Understrike11 `_tick_operations` sorts its ids only when G13 is on (understrike11.gd:1149-1151), so off keeps G12 order (hash5 agrees).
- G13 off: every hook is behind `sys_state.has("network13")`; `reserved_bays` is 0 without the floor key; `arrival_bays` = BAYS.size() replaces the literal 2. No G13 key appears in the off replay (`has_network13=false`).
- R15: outside network13/links13/trips13, sim reads only `floor.net13_reserved` and `uorder.net13_trip` (understrike_floor11.gd:304-310, :849, :941-951), never `trip.unit`, portals or links. No write to sim state found in presentation/ by grep (reads only), but presentation was out of scope.
- Count once: count_check ran every tick of 9 x 9000 ticks of busy play with no error.
- G12 tests: `git diff --diff-filter=DMR 979f0fbd..HEAD -- tests native content` is empty: no G12 test changed, skipped or deleted; native/ and content/ untouched.

## Suspected, not reproduced
- S1 (minor): a trip waiting `at_portal` in a bunker that is then captured, while its link is not open, stays in `trip.unit` until the link reopens or the bunker is retaken or destroyed (trips13.gd:631-640). Its owner cannot cancel it (common refusal 4), and its reservation at `trip.to` is kept in that branch.
- S2 (minor, cost): per-tick work is O(trips log trips) from the sorted loops, but `_link_load` (trips13.gd:98, sorts every trip) runs once per tick for each trip waiting at a full link (:494), and `find_route` (Dijkstra with an O(bunkers^2) pick and a duplicate+sort of both paths in `_better`, :184-194) runs every 20 ticks for each at_portal trip. Trips are bounded by free bays, so fine at slice 1 sizes; worth a look with 10 bunkers in slice 2. No timing taken.
- S3 (info): with G13 off, `network13_*` orders are accepted by `submit` (they are in COMMANDS) and refused at apply, which uses a command id; G12 refused them at submit. Only a crafted order can do this; hash5 is unaffected.
- Test trap (info): tests that paint the map grass after `new_match` (test_net_flow13 `_world`, my first probe) leave the live world's nav stale while a loaded copy rebuilds it. My first save run diverged at tick 5250 for this reason; the lock probe (revb1-lock.log `LOCK no divergence` after adding `rebuild_nav`) showed it was my probe, not the game. test_save13's twin compare is not affected because both sides are rebuilt.

## NOT VERIFIED
- The G12 save fixture and old G12 saves: I did not rerun test_save13 (wp5/ORCH did).
- Replays recorded before this slice existed on disk: only simulated by deleting `units_hash` from a new header.
- Lining inside the replay probe did not start (no Atlas reached B in time); lining is covered by the save probe (2601) and test_links13.
- Speed: no timing (machine busy).
- Release-build behaviour of F1 (only the headless debug build was run).
