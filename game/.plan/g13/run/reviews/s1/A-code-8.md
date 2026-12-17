# A-code-8: G13 slice 1 code, determinism and save review (reva8)

Commit under review: d87088bf in G13_Dev/verify (detached, clean). Changes since reva7 (f09a8a6a): b986fad2 (B-092 plus art), d87088bf (B-082/B-091).
`git diff --stat f09a8a6a d87088bf`: art_catalog.gd +243 -28 (net), trips13.gd 5 lines, test_trips13.gd +53, test_hd_build13.gd +237 (new), art tool and sheets.
New rows: F1 = B-098, F2 = B-099, F3 = B-100, F4 = B-101 (B-096 and B-097 were taken by ad17 and revc7 meanwhile).

## Verdict: REJECT (F1: two departures parked at the eye wait for each other for ever, player orders only; the west case is a B-085 regression that B-092 leaves in place)

B-092's own case is fixed. B-082/B-091 are byte-identical and thread-clean by test and by my own check. Determinism, saves and hash5 pass.

## Runs (verify/game at d87088bf)

| Check | Result | Evidence |
|---|---|---|
| hash5 (G13 off) | `HASH5 PASS (5/5)`: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all MATCH | evidence/s1/reva8-hash5.log |
| Targeted suite (13 files as briefed) | `RESULT pass=192 fail=0 files=13 time_ms=764049`, `TESTS OK`; no WorkerThreadPool, leak or SCRIPT ERROR line in the log | evidence/s1/reva8-tests.log |
| reva7 probe_idle.gd rerun | all six now finish: north t1409/1407/1404, west t1391/1392/1446 (at f09a8a6a west was `trips_done_at=-1`) | evidence/s1/reva8-probe-idle.log |
| reva7 probe_save.gd rerun, APPDATA tmp/reva8/appdata (user_dir printed there) | hall5, bore_north, bore_west: `same_seed_twice=true saves=112 save_load_mismatch_at=[]`; all b085 variants same as reva7 (alone/lift/cancel/move done, no mismatch); `PROBE DONE fails=2` = reva7's own two "bay" hook errors (probe fault, as in A-code-7) | evidence/s1/reva8-probe-save.log |
| probe8 (mine): ordered / back / save, both wings, gaps 1.2 and 1.6 | idle one under a player order onto the eye: done t1392-1416; idle one sent away and ordered straight back 6 times: done t1398-1417; save/load every 3 ticks during the clear: `saves=63..69 save_load_mismatch=[]`; `same_seed_twice west save: true`; count_check empty in all | evidence/s1/reva8-probe8.log; tmp/reva8/probe8.gd |
| probe8 / two8: two departures in the eye area | **never finish** (2400 ticks), both wings; see F1 | evidence/s1/reva8-probe8.log, evidence/s1/reva8-two8.log; tmp/reva8/two8.gd |
| bytes8 (mine): colours fx45 did not use (5), all 194 eight-facing hd defs, every 5th frame on a new row stride | `BYTES8 defs=194 frames=1453 differ=0`; worker path (`_hd_work` on WorkerThreadPool) `frames=1453 differ=0`; synthetic `_fix_alpha_edges` crops (blobs off every edge, alpha 1..19 texels) `crops=300 differ=0` | evidence/s1/reva8-bytes8.log; tmp/reva8/bytes8.gd |
| exit8 (mine): quit with 4 builds running, `--verbose` | no warning: the only pool line is `WorkerThreadPool: 12 threads, 3 max low-priority.`; no leak / ObjectDB line | evidence/s1/reva8-exit8.log; tmp/reva8/exit8.gd |

two8.gd reloads Trips13 from edited source in memory (`GDScript.reload`, no file changed) to compare three versions of `_tick_to_portal`: d87 (as
built), f09 (idle send removed), 74e (idle send and B-085 gate removed = 74ee89da). Control: f09 west one+idle reproduces reva7's F1
(`done_at=-1`), d87 and 74e finish it. So the reload took effect.

## 1. B-092 (trips13.gd:1068-1069, 1278)

- **Root cause:** fixed for the reported case. `_tick_to_portal` now runs `_lane_scan(...).idle` -> `_send_clear` before `_mouth_out_busy`, as
  `_approach_step` does. Every vehicle `_mouth_out_busy` flags is also in `_lane_scan`'s gap test (distance to the eye-to-wall segment <= distance
  to the eye), so an idle one is always sent first. reva7's probe passes in all six cases.
- **A27:** the write is in `_tick_to_portal`, called only from the tick dispatch (trips13.gd:996); not on `Trips13.PURE`; no presentation caller
  (grep). `_lane_scan` walks `_sorted(trips)` and the floor's vehicle array in order: deterministic; saves through the clear round-trip (probe8 save,
  132 saves, no mismatch; same seed twice equal).
- **Words:** "a vehicle is coming out of the portal" is no longer shown for a standing one (MOUTH_WAIT_EYE). But see F1 (false "driving across the
  hall") and F3 (MOUTH_WAIT_EYE shown while the vehicle drives away).
- **Break attempts:** idle one under a player order: fine. Sent away, ordered straight back (6 times): fine, the trip goes. Save/load during the
  clear: fine. **Two departures: permanent stall (F1).**
- **test_b092:** a real test for the west wing (fx46-failfirst.log: west 1.2/1.6 fail on the old code), but half of it tests nothing (F2).

## 2. B-082 / B-091 (presentation/art/art_catalog.gd)

- **LUT:** right. G12's loop gives `Color(col * (0.45 + b.r * 0.9), b.a).clamp()`: the colour depends only on the red byte, the alpha only on the
  alpha byte, and the table is made by the very same get_pixel / Color / clamp / set_pixel calls. Built on the main thread (`_hd_start`,
  `hd_frame`), passed by value to the worker. Note: keyed by `col.to_html()`, so two colours equal at 8 bits share one table; `_hdf` was already
  keyed that way in G12, team colours are constants, so not a finding.
- **Used-rect tint:** `get_used_rect` is the alpha > 0 box; inside it the byte test `md[i] != 0` is the old `get_pixel().a > 0.0` for RGBA8. Any
  other format falls back to G12's loop.
- **`_fix_alpha_edges` crop:** Godot's `Image::fix_alpha_edges` (from my knowledge of image.cpp; the 4.7.2 source is not on this machine) looks for
  the nearest texel with alpha >= 20 in a square window of radius 4 (a Chebyshev 4, i.e. up to 4*sqrt(2) apart, not a Euclidean 4), reading a copy,
  first in row order on ties. Every candidate has alpha > 0, so lies in the used rect; `u.grow(4)` is exactly that square reach; windows clipped at
  the crop edge lose only non-candidates; row-order ties are kept. So the claim holds, with "within 4" meaning the 9x9 square. Byte check: 1453
  real frames, 1453 worker frames, 300 synthetic crops, 0 differ.
- **Threading (B-083 rule):** worker writes only the pre-filled `out["img"]`; task ids and `_hd_jobs` main-thread only; `img`/`m` are cached
  sheets nobody writes; the LUT is read-only. Each running task is waited once in `_hd_land` (pump after `is_task_completed`, or `hd_flush`), then
  erased. A landed build never overwrites: `not _hdf.has(key)` and `_imgs.get(file) == j.img`. Queue capped at 64 (oldest dropped), running at 4
  (test_d). **But** nothing flushes at exit or scene change: tasks running at quit are never waited by the code (exit8: 4 running at quit). Godot
  4.7.2 prints nothing for it. After an `_hdf` clear the running builds land into the cleared cache (exit8: 4 of 4; same bytes, sheet unchanged),
  and `_hd_drawn` is never cleared, so those rows are never queued again (exit8: `queued=0`). F4, minor.
- **`hd_pump`** runs only from `hd_sprite` (`_hd_ahead`, once per process frame). With no hi-def sprite drawn, nothing lands or starts; nothing
  needs to either (a frame drawn later is built synchronously or lands then). While drawing, no starvation: completed builds land, up to 4 start,
  within 1 ms. Fine.
- **Determinism:** `grep -rlE 'ArtCatalog|art_catalog|hd_sprite' sim/` is empty. hash5 PASS.

## 3. Changed assertions f09a8a6a..d87088bf

`git diff f09a8a6a d87088bf -- tests | grep '^-[^-]'` prints nothing: no test line removed or changed. Added only:
- test_trips13 `test_b092_...` (4 variants x 3 checks): real in the west wing; north variants and two computed values unchecked (F2).
- test_hd_build13 (new, 4 tests): a) 300+ real frames vs a G12 reference copy, byte for byte incl. mipmaps: real. b) every red/alpha byte through
  the table, mask holes and a clear border: real. c) timing (mean < 2 ms, median < 1.5 ms, worst < 40 ms): may flake on a loaded machine; not a
  weakening. d) bounds and landing: real, though `hd_ahead_built > before or not started.is_empty()` passes without any landing when a row started.

## Findings

**F1 (major, blocking: permanent stall, player orders only; west = regression from B-085, not fixed by B-092).** trips13.gd:1070-1073
(`_tick_to_portal` gate), 1271-1279 (`_mouth_out_busy`), with the A30 hall queue.
- **What:** two vehicles parked in the eye area, both sent to the other bunker. The lower trip id waits "a vehicle is standing at the portal eye"
  for the other vehicle; that vehicle is on a trip, so it is not idle and is never sent clear; its own trip yields to the lower id with "another
  vehicle is driving across the hall" while nothing drives. Neither ever goes.
- **Reproduce:** tmp/reva8/two8.gd (or probe8 mode "two"): `_west_pair` / `_pair`, IFV A ordered to the eye, IFV B to eye + out*1.2, 600 ticks
  each, then `network13_send_vehicle` for both the same tick.
- **Evidence (reva8-two8.log):** d87 west: `done_at=-1 left=["74:to_portal/final/Waiting: a vehicle is standing at the portal eye.",
  "75:to_portal//Waiting: another vehicle is driving across the hall."]` for 2400 ticks; f09 the same; **74e west both: `done_at=1482`**. North
  (the near one 1.20 from the eye, staged, held in `_approach_step`): `done_at=-1` in all three versions, so the north case is older than B-085.
  Also probe8 gap 1.6 west: same stall.
- **Why it matters:** fx46's handoff accepts "they may hold each other, as before"; "before" (f09a8a6a) already had the B-085 gate. At 74ee89da
  the west case finished. A28 says ties go by trip id: the lower id should go, and a higher-id departure standing in its way should clear (or the
  lower id should not count a queued higher-id one as blocking). Words: trip 75's "driving across the hall" is false.
- **Fix idea:** in `_mouth_out_busy` (both callers), a vehicle on a higher-id `to_portal` trip of the same portal that is itself waiting
  (not `entered`/`emerge`) gets moved out of the eye area (its staging point or bay), or does not block the lower id. Test: two departures parked at
  the eye, both wings, both finish within N ticks.

**F2 (minor: test gap).** tests/test_trips13.gd `_b092_run` / `test_b092_...` (the B-092 block at :2362-2412).
- `r.at_eye` and `r.standing` are computed and never checked. In the north wing the departing vehicle stops 1.20 from the eye (> EYE_REACH
  0.75, probe8 `go_d=1.20`), so it stages and never reaches the new code: fx46-failfirst.log shows only the west variants failing on the old code.
  Half the test passes without the fix. No two-departure case.
- **Fix idea:** assert `at_eye` (or move the north target so it is at the eye), assert `standing` only while a vehicle really stands, add F1's case.

**F3 (cosmetic: words).** trips13.gd:1278. MOUTH_WAIT_EYE ("a vehicle is standing at the portal eye") is also shown while the idle vehicle drives
away on its `net13_clear` order (15-22 ticks in probe8 / probe_idle) and for any vehicle passing within the two radii. "A vehicle is in the way at
the portal eye" or a moving/standing split would be true. Minor; no stall.

**F4 (minor: robustness, presentation only).** art_catalog.gd `hd_pump` / `_hd_land` / `hd_flush` (B-082 block after hd_sprite).
- No `hd_flush` at exit or scene change: builds running at quit are never waited by the code (exit8: `quitting with running=4`). Godot 4.7.2 prints
  no warning (exit8 --verbose), so today it is silent, but the B-083 "every task waited once" rule holds only while hi-def sprites keep drawing.
- `_hd_drawn` is never cleared or bounded and survives `_hdf` clears: after a clear, rows drawn before are never built ahead again (exit8
  `redraw after clear: queued=0`); running builds land into the cleared cache (exit8: 4 of 4, same bytes).
- **Fix idea:** call `ArtCatalog.hd_flush()` from the main loop's exit (NOTIFICATION_WM_CLOSE_REQUEST / tree exiting) and clear `_hd_drawn` with
  `_hdf`; or keep `_hd_drawn` as a key set inside `_hdf`'s life.

Not filed: the idle send in `_tick_to_portal` covers the whole lane to the hall wall, so a departure already at the eye also moves idle vehicles
that only stand in the outer lane (it does not drive through them). Same scope as `_approach_step` and `_prepare_mouth`, so an arrival would move
them anyway. Reading only.

## NOT VERIFIED
- Godot 4.7.2's `fix_alpha_edges` source (read from memory of image.cpp); covered only by the byte checks above.
- An idle vehicle whose player order never ends (a "blocked" move kept for ever): my ordered case ended its order (`idle_order={}`).
- A windowed (real renderer) session for exit warnings; headless `--verbose` only.
- F1 with other vehicle types and more than two departures; the north stall's first bad commit (it is present at 74ee89da's code).
- Pixel equality on screen; the art sheet / tool changes in b986fad2 (art reviewer's).
- Full suite: ORCH runs it.
