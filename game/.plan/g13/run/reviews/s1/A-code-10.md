# A-code-10: B-102 facing and B-095 art warm-up, code/determinism/speed review (reva10)

Tree: `G13_Dev/verify/game` detached at e8fe5b78. Diff f11420ec..e8fe5b78 (under_floor_view.gd, under_view_switch.gd, test_face_ease13.gd,
test_floor_entry13.gd). Ended early on a guard nudge at call 41; what is left is under NOT VERIFIED.

## Verdict: REJECT (B-095 part only)
- B-102 facing: ACCEPT. Pure view, bounded enough, snaps kept, G12 path correct, the fixture change is honest.
- B-095 art: the shared static `_art` and the worker decode meet the B-083 rule and are waited exactly once. But the surface warm-up added in
  under_view_switch.gd moves the hitch onto the surface. When a unit with a new def appears in the player's bunker, the next surface frame calls
  `ArtCatalog.entity_sprite`. That call waits on the main thread for the sheet decode the prefetch asked for one frame earlier, then builds the
  hi-def frame. Headless, that froze one frame for 319 ms (Atlas) and 722 ms (Leviathan). Logged as B-108 (major PERF).

## Runs
| Run | Result | Evidence |
|---|---|---|
| tests/run.sh --only= 12 files (test_under_view13 does not exist, dropped) | `RESULT pass=148 fail=0 files=12 time_ms=190965`, `TESTS OK`; 0 ERROR lines | evidence/s1/reva10-tests.log |
| hash5 on verify (wt's tools/hash5.sh) | `HASH5 PASS (5/5)`, all five seeds MATCH (finished after handoff) | evidence/s1/reva10-hash5.log, tmp/reva10/hash5.out |
| face10 (mine), G13 and G12 | purity: `updates=200 with a sim field changed by the view=0` (var_to_str of every floor, sys_state and the unit, before and after each update, along a turning path walked by Floor11._walk); rewind clears (goal reset, drawn = sim); teleport 4 tiles snaps (`drawn=-0.500 sim=-0.500`); slow mover 0.002 t/tick: `most trail points=477`; re-entry after 60 hidden ticks: drawn `-0.80, -0.39 x3, -0.28 ... 0.51` toward sim 1.57 (a turn on the spot, no snap) | tmp/reva10/face10.out, face10.gd |
| art10 (mine) | free a view mid-decode: `free took 132.5 ms, waited=1 (want 1), job empty=true`; later pump and warm start nothing, total waits 1; surface `_process` warm frames `n=5 mean=167.36 ms max=390.42 ms`; icon frames mean 1.36 ms max 2.85; prefetch frames mean 0.08 ms; `prefetch_bunkers steady: 0.067 ms a call` | tmp/reva10/art10.out |
| art10b (mine), the order seen in play | bind with one IFV `430.8 ms`; (a) Atlas lowered, sheet not decoded: `worst 319.4 ms (frame 30), total 321.5 ms`; (b) another row, sheet decoded: worst 16.6 ms; (c) after hd_flush: worst 23.1 ms; (d) Leviathan lowered: `worst 722.4 ms`, total 724.7 ms | tmp/reva10/art10b.out |

## Findings
1. **B-108 (major PERF, B-095 regression on the surface).** under_view_switch.gd:225 runs `ArtCatalog.entity_sprite(q[0], q[1], 0.0)` on the
   frame after `prefetch_bunkers` (:58) queued it (`_queue_warm` :83). The prefetch has only just asked for the decode. `_image` sees the
   request (art_catalog.gd:204, `_pf_land(rel, true)`) and blocks the main thread until it lands, then builds the hi-def frame. Result: a
   one-frame surface freeze of 319 ms for an Atlas and 722 ms for a Leviathan (art10b). This happens every time a unit of a new def reaches the
   player's bunker, and in the first frames after match start. Before this change the surface paid nothing for it. fx50's perf log measured
   only the entry frames, so this was never measured. The test (test_floor_entry13 test_d) binds with a plain Dictionary that has no
   `team_color`, so `_queue_warm` returns at once and the warm path never runs in any test.
   Suggested fix: warm a unit only once its sheet files are in `ArtCatalog._imgs` (skip and re-queue while `_pf_jobs` has them), or drop the
   surface warm and keep the worker prefetch alone.
2. **Bind cost at match start (minor PERF, not attributed).** `bind_match_view` took 245.8 ms (art10) and 430.8 ms (art10b) headless, with
   ArtCatalog already loaded. I did not break it down; it runs at match start.
3. **art_wait on PREDELETE blocks (low).** under_floor_view.gd:197: freeing any floor view waits for the shared static decode, which the view
   does not own: 132.5 ms in art10. It only matters if the switch is freed within about the first 0.1 s after bind, which is rare. Correct for
   B-083 (waited once); app exit is covered because the switch always owns a floor view (under_view_switch.gd:38), whose PREDELETE waits. main.gd
   `_exit_tree` calls only `hd_flush`, not `art_wait`.
4. **B-109 (cosmetic, facing state not cleared on leave).** `close()` (:183) and the hidden `_process` (:531 `if not visible: return`) keep
   `_faces`/`_face_goal`/`_face_tick`. After returning to the bunker, a vehicle that moved less than FACE_JUMP while unseen takes the stale trail
   as a drive. In face10 it shows one 44-degree step, then turns on the spot at its turn rate for about 1.5 s to a facing the sim already has.
   It does not snap. G13 at 7cd30e7b did the same; G12 979f0fbd drew the sim facing directly. A floor switch does clear it (unseen ids are
   erased). A real load rebuilds the MatchView (main.gd `_begin_world`), so a load is not affected. Fix: clear the three on close()/open().
5. **Trail bounded by distance, not count (low).** `_hull_goal` :752 appends one point per moving tick and trims to `reach` tiles. A slow mover
   keeps reach/speed points: 477 at 0.002 tile a tick. It stays bounded and costs microseconds, but there is no count cap.
6. **One test no longer tests its words (minor, test gap).** test_face_ease13.gd:295-298 "a driven turn does not snap" sets ufacing 0.9 and
   moves 0.1 tile north. The hull goal is now the path chord (north, -1.57), so the check passes whether or not the view snaps.
   Under B-102 a driving hull steps up to FACE_STEP_MAX a tick with no rate, so the check should be rewritten. It was not removed.
7. **Fixture change (test_face_ease13), judged honest.** Removed lines (`git diff ... -- tests | grep '^-[^-]'`): the old `_drive(..., face, ...)`
   signature and its body `u.ufacing = face` / `u.ufp += (0,-0.09)`, plus the four calls `_drive(STRAIGHT,10)`, `_drive(JOG,jog_ticks)`,
   `_drive(STRAIGHT,60)`, `_drive(0.0,300)`. The new path p1/p2/p3/east has the same geometry and the same 0.09 tile a tick. Every `check`
   line in `_jog_check` is unchanged. The old final drive moved north while facing east, which no sim vehicle does. No assertion was removed
   or loosened.

## Checked and fine
- A27: face10 found no sim field written in either mode. `_path_ahead` only reads `uorder.path`; `_walk` pops passed waypoints
  (understrike_floor11.gd:791), so path[0] is the next one.
- Row rules: `_face_row` uses the same 45-degree rounding as `ArtCatalog.facing_index`. `sheet_row` shifts by whole rows, so the boundaries
  line up. The step is capped below 45 degrees, so the view never jumps two rows.
- B-083 for the art: the worker gets a duplicated file list and a pre-sized `out`, and writes only its own slots. The task id lives in
  static `_art_job`, touched only on the main thread. `art_wait` is idempotent and waited once (art10, test_floor_entry13 b/c/f). There is no
  race on the statics, because every static access is from the main thread.
- Textures: same `_png` decode and `ImageTexture.create_from_image`, and the same `load()` fallback for bunker files only (portal has none),
  as the old `_load_tex`. test_floor_entry13 a-c compare the bytes and pass in my run.
- New match or load in one session: `_art` holds only g11_bunker manifest props and tiles plus portal props. That is the same files for
  every faction and every match, as the old loader, so there is no stale or wrong-faction art. The unit sheets go through ArtCatalog as before.
- Surface prefetch every 30 frames: 0.067-0.08 ms a call; PF_MAX 64 (6 in flight here); `_warm_seen` capped at 512.

## NOT VERIFIED
- (hash5 since finished: HASH5 PASS 5/5.)
- A real save/load in G13 mode followed by re-entering a floor: not run, cut by the nudge. Reasoned only from code: `load_from` →
  `_begin_world` builds a new MatchView and switch, and the static `_art` is faction-neutral.
- B-108 timings are headless; I did not measure a windowed real-renderer surface frame.
- The bind cost breakdown (finding 2).
- Whether the warm proxy's t=0.0 frame matches the floor's first-draw frame for animated units.
