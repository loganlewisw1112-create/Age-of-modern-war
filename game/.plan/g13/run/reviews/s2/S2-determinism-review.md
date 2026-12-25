# S2 review, lane (b): determinism, saves, replays, speed

Reviewers: revb2 (checks run, probe written), revb3 (finished: re-read every cited line, traced the link.load mutant, logged bugs).
Neither built any of slice 2. Tree: g13-s2 at 54061caac (`git rev-parse --short HEAD` -> `54061caac`).

## Verdict: ACCEPT with findings

Nothing found breaks determinism, saves or replays in the game. B-136 must be fixed before WP-P measures anything with G13 on.
B-138 should be settled when ORCH runs check 19 (mutants), because one form of the "link.load not kept" mutant cannot be killed.

## Checks run (revb2; result lines quoted from the evidence files)

| Check | Result line | Evidence |
|---|---|---|
| Hash five ways on 54061caac | `HASH5 PASS (5/5)` | RUN/evidence/s2/revb2-hash5.log |
| Save/replay tests `--only=test_save13s2,test_save13,test_replay13,test_save` | `RESULT pass=19 fail=0 files=4 time_ms=67568`, `TESTS OK` (the ERROR lines are test_save's own negative cases) | RUN/evidence/s2/revb2-saves.log |
| Live world vs loaded world probe (RUN/tmp/revb2/live_vs_load.gd: practice13_s2 + keep order + B4 upgrade; at each checkpoint save, load, then step the LIVE world and the loaded one side by side 600 ticks) | `CHECK at=200 trips=["carrier/to_portal"] raids=true up13=fit -> SAME 600 ticks` ... `CHECK at=5200 trips=[] raids=false up13=storage -> SAME 600 ticks`, `PROBE PASS (8 checks, 0 fail)`, `EXIT=0` | RUN/evidence/s2/revb2-live-vs-load.log |

Reading checks (revb2, re-checked by revb3 where a finding cites them):
- G12-file diffs (production, understrike11, understrike_floor11, understrike_works11, content.gd, world.gd): every G13-off path is unchanged.
  The end-of-step reconcile is gated on `sys_state.has("network13")` (sim/world.gd:722-723, read by revb3).
- stock13, freight13, fullfloor13, raids13, trips13, practice13: decision loops run in sorted id order; no random source, no time source.
  The unsorted loops (trips13.gd `_resync_loads` :164, :170; fullfloor13.gd:642 `_exists`) only count or test membership, so order does not matter.
- A51c: test_save13s2.gd:230-262 shows a slice 1 save differs 600 ticks on only by the new `link.load` key. Accepted as a G13-on format addition.
- revb3 did not run Godot.

## Findings

1. **B-136, medium (speed tool, not the game).** tools/perf/bench13.gd:435-482 `_step_timed`, the bench's copy of SimWorld.step, ends at the event
   log (:474-481) without the slice 2 `Stock13.reconcile` that sim/world.gd:722-723 runs when G13 is on. Today no bench scene turns G13 on
   (:32 `["2k", "10k", "lp_peak", "bunkers2", "bunkers10"]`; only :449-450 mention Network13), so nothing diverges yet. The first G13-on scene
   would print `BENCH13 PERSYS_DIVERGED` (:162) and leave out the time reconcile takes. The bench also has no freight10 scene and no Network13
   split (reconcile, intake, links, trips, freight, fullfloor, raids), which s2.md WP-P and the per-tick cost row (s2.md:352) ask for.
   Reproduce: read the two functions side by side; add a G13-on scene and run `-s res://tools/perf/bench13.gd -- --scenes=<it>`.
2. **B-137, minor (speed, G13 on only).** sim/systems/raids13.gd:44-52 scans a link when `tick % 20 == id % 20` (RAID_SCAN_TICKS 20, :17,
   PROVISIONAL). On any tick where a link scans, `_candidates` (:83-91) walks every surface unit. With 12 links on different ids, 12 of every
   20 ticks pay for a pass over all units. The same row covers sim/systems/stock13.gd:212-225: `reconcile` runs twice a tick
   (network13.gd:308 and world.gd:723) and calls `located` (:110-126) for every side and all 7 keys. Each of those calls sorts the bunkers and
   shipments again, which is not the "cached sums" that s2.md:352 promises. Neither has been timed. Reproduce: WP-P at 2k units with 10 bunkers
   and 12 links, with enemies near the links.
3. **B-138, minor (test strength, check 19).** Trips13.tick calls `_resync_loads` first (trips13.gd:1215; body :161-172). It rewrites every
   kept `link.load` from a full recount. Two things run earlier in the same step: commands (world.gd:696, before Network13.tick at :700;
   Trips13.apply -> `_relink_all` at trips13.gd:569) and Links13.tick (network13.gd:317-318, before Trips13.tick at :319-320; on_cut :2177,
   on_link_lost :2192). If a mutant drops `_relink_all` for those events, the resync puts the count right before any end-of-step check runs.
   Those checks are count_check 4d (network13.gd:483-488), tests/test_carrier_trips13.gd:92-100 and tests/test_cut_freight13.gd:97, so **no
   test kills that form of the mutant**.
   The in-tick form does get killed, judging by the code (not run): dropping `_relink` at trips13.gd:1225, or the +-1 at :152-153. The kill
   comes from **tests/test_carrier_trips13.gd** (the test that sends a carrier with fuel and an IFV): `check(seen_load, "link.load 1 while it is inside")`
   and `"link.load 0 after"` at :257-259, plus the per-step recount in `_step` at :97-100. RUN/evidence/s2 holds no mutant run yet.
   Reproduce: copy the tree outside the repo, make `_relink_all` return at once, then run test_carrier_trips13, test_cut_freight13 and test_trips13.
   Expected: all pass. That correction replaces revb2's draft 6, which said the check "can only fail inside a tick". The end-of-step checks
   do see drift that happens after the resync; they cannot see drift that happens before it.
4. **B-139, minor (test strength).** tests/test_save13s2.gd:75-90 `_roundtrip` compares the loaded world with a twin built by `from_dict` from
   the same dictionary (:85-88), never with the live world `w`. Both are rebuilt worlds, so state that the live world keeps and a load drops
   (a cache outside sys_state) cannot show up there. For now revb2's probe covers it: `PROBE PASS (8 checks, 0 fail)`. Fix: step a deep copy
   of w made before the save beside the loaded world.
5. **Info, no row.** sim/replay12.gd:73-80 `units_hash` always adds Content13's `units_hash_part` (content13.gd:143-144), even with G13 off.
   check() (:107-108) compares it only when the header has the key. So a replay recorded with slice 1 code, G13 on or off, is now refused
   with "This replay was made with different unit data and cannot be rerun.", because slice 2 changed units13.json. G12 replays have no key
   and still play. That is C10 working as designed; the owner should be told. Not run.
6. **Info, no row.** The per-tick resync (finding 3) costs one pass over trips and links per tick with no sort. That fits s2.md:352
   ("no sort") but makes the kept counter redundant between ticks. That is a design note for ORCH, not a defect.

## NOT VERIFIED
- Every speed claim (findings 1, 2, 6): nothing was timed.
- The mutant results in finding 3 come from reading the code, not from a run.
- Finding 5 comes from reading the code; no slice 1 replay was played.
