# A-code-12: B-108 worker warm-up and the B-110/B-111/B-109 facing far rule, code/determinism/speed review (reva12)

Tree: `G13_Dev/verify/game` detached at c11f6cab. Diff b2437bf3..c11f6cab (art_catalog.gd, under_view_switch.gd, under_floor_view.gd,
test_face_ease13.gd, test_floor_entry13.gd). Written on a guard nudge at call 45; every planned run had finished.

## Verdict: ACCEPT
No defects found. B-108: the surface warm-up never waits. Every tint, spin and hi-def job is waited exactly once, including at hd_clear
mid-job and at app exit. The bytes match the old main-thread path, and a surface frame measured 1.5-2.7 ms headless. Facing: the view stays
pure in G13 and G12, nothing goes non-finite, the clears work and the trail is bounded. The F6 rewrite is honest. No bugs logged (B-113 is
still free).

## Runs
| Run | Result | Evidence |
|---|---|---|
| tests/run.sh --only= the 15 files named in the brief | `RESULT pass=195 fail=0 files=15 time_ms=288239`, `TESTS OK`, 0 ERROR lines | evidence/s1/reva12-tests.log |
| hash5 on verify | `HASH5 PASS (5/5)`, seeds 1-5 MATCH | evidence/s1/reva12-hash5.log, tmp/reva12/hash5.out |
| face12 (mine), G13 and G12, IFV and Leviathan: start with the path 157 deg behind, redirect back, a 160-deg corner, blocked with a path (zero move), standing, a slow mover, close() | `purity: updates=740 with a sim field changed by the view=0` (var_to_str of the floors, sys_state and the unit around every update, with a second update in the same tick every 7th); `non-finite hull values=0` (every `_faces` value and every goal/travel/moved); trail most points 22 (IFV) / 33 (Leviathan) at 0.002 and 0.049 tile a tick; close: `faces before=2 after=0 goals=0 face_tick=-1`; 30 ticks later `drawn=1.2000 sim=1.2000` in all four | tmp/reva12/face12.gd, face12.out |
| art12 (mine), real engine frames (hd_pump once a frame), switch bound, units of new defs lowered | after bind (IFV + rifleman): worst 1.81 ms (2.65 ms in the first run); Atlas lowered with its sheet not decoded: worst 1.48 ms; Leviathan + Wraith: worst 1.81 ms. 0 frames over 4 ms, `main tints +0`, `hd sync builds +0`, every warm-up done, 175 put back while decoding | tmp/reva12/art12.gd, art12.out |
| art12 part 2: B-083 edges | (a) hd_clear with a tint in flight: jobs 0, never lands; (b) `_sheet` over an in-flight tint: `same bytes=true, main tints +0`; (b2) hd_flush lands a tint; (c) hd_clear with a spin cut in flight: dropped; (d) `spin_texture` over an in-flight cut: `same bytes=true`; `nothing left running=true`; no engine ERROR in the output | tmp/reva12/art12.out |
| sl12 (mine): a real G13 save, load and re-entry, main.tscn windowed, network13 + practice13, APPDATA redirected | `save: '' exists=true`; `load: '' new MatchView=true`; re-entry of bunker 39 floor 0: `placeholder sprites=0, art=true`; screenshots before the save and after the load are the same (B1 Vehicle Workshop, IFV in bay 1); `after main left the tree: pf=0 tint=0 spin=0 hd=0 art_job=[] art_waited=1`; 0 ERROR/SCRIPT lines. The save went to tmp/reva12/appdata, not the real save folder | tmp/reva12/sl12.gd, sl12.out, sl12b.out, shots/sl12_before.png, shots/sl12_after.png |

## Findings
1. **No defect: B-083 holds for the new jobs.** The ids in `_tint_jobs` and `_spin_jobs` (art_catalog.gd:1019, :636) are touched only on the
   main thread. Each worker gets a pre-filled `{"img": null}` and writes only that key (`_tint_work` :1033, `_spin_work` :659). The only
   place that erases a job is `_tint_land`/`_spin_land` (:1040, :668), right after its single wait. Those are called from `_sheet` (:332),
   `spin_texture` (:603), `hd_pump` (:863-872, only when completed), `hd_flush` (:890-893) and `hd_clear` (:903-906). `_tint_start` and
   `_spin_start` never start a second job for a key that is running. At exit, main.gd:67 `_exit_tree` → hd_flush covers all four job maps
   (sl12: all 0). On match end nothing calls hd_clear: finished jobs stay unwaited until the next match's hd_pump or the exit flush. They are
   still waited once, but a finished tint holds its sheet image until then (low, memory only).
2. **No race on shared caches.** Workers read `_imgs` images that nothing writes once they are loaded. `_sheet` and `tint_bytes` duplicate
   before they tint; `hd_frame_image` and `get_region` read only. `_sheets`, `_spt`, `_hdf`, `_imgs` and the queues are main-thread only.
   No code clears `_sheets` or `_imgs`, so a late `_tint_land` cannot put back a stale sheet.
3. **The frame budget is soft, not a hard 2 ms (low, as designed).** `warm_step` (under_view_switch.gd:241-255) checks the clock before
   each item, so one item can overrun it. `hd_pump` (:226) has its own 1 ms (HD_BUDGET_USEC), with one landing of overrun. Measured
   worst surface `_process` was 1.48-2.65 ms headless. test_g allows `WARM_BUDGET_USEC + 8000` (10 ms). That catches the B-108 class
   (200-700 ms), but it would not catch a slide to 5-9 ms.
4. **Main-thread decodes left on the surface (low, measured cheap).** art12 counted `main decodes` +2/+1/+2: `ifv.png`, `rifleman.png`,
   `a_mb_atlas.png`, `a_mb_leviathan.png`, `a_mb_wraith.png`. The manifest maps `"ifv": "icons/ifv.png"`, so these are the per-def icons
   that `warm_step` makes with `ArtCatalog.icon` once no decode is in flight. They are not prefetched (only icons under UnderFloorView.ART
   are). They fall inside frames of 1.81 ms or less.
5. **Pure refactors confirmed.** `unit_frame` (art_catalog.gd:534) is the removed entity_sprite body line for line (same def, frames,
   boring, ANIM12 override). `unit_files` (:940) is the removed prefetch_units body, with the empty spec returning [] instead of `continue`.
   `warm_unit` builds the same hi-def key (`file|colour|maxi(0,fi)|srow`) and the same `_hd_queue` entry shape as `_hd_ahead`. `_warm_spin`
   uses entity_sprite's state rule and spin_col. Bytes: test_g compares hi-def, spin and tint output against the draw's own functions, and
   art12 (b)/(d) compare against the main-thread tint and cut.
6. **Facing far rule: pure, finite, bounded.** A27: 0 of 740 updates changed a sim field (face12). The NaN worry: `mv nan` in dbg4's logs
   comes from dbg4's own script (tmp/dbg4/faces.py:43 writes `float('nan')` when d <= 0.01), not from the game. In the view, `travel` is
   computed only when moved > 0.0001 (under_floor_view.gd `_hull_goal`); `far` needs `moved > 0`; the only division is by the constant
   FACE_SLIDE. face12 found no non-finite value, including in blocked ticks (path, zero move) and same-tick updates. `_face_clear` runs in
   open() (:182) and close() (:196); the close() case is measured (face12, test_b109). The trail is trimmed by distance first: at most
   22/33 points, under FACE_TRAIL_MAX 64. The G12 path (`g13` false) ran through the same probe and the new tests with no failure.
7. **F6 rewrite is honest.** The only lines removed by `git diff b2437bf3..c11f6cab -- tests | grep '^-[^-]'` are the old F6 setup and its
   check (`u.ufacing = 0.9`, `u.ufp = Vector2(14.0, 8.9)`, and the `check(... > 0.5, "a driven turn does not snap")`). The new version
   drives the sim's own `_walk` 130 deg off the hull at 0.09 tile a tick. It checks that the hull turned more than 0.1 rad and at least
   0.5 rad short of the travel, and it keeps a "does not snap" check (> 0.5 rad off the sim). By the far formula the turn is about
   0.85 rad of 2.27, so both bounds really bind. It does not cover IFV speed, where one update turns about 2.0 of 2.27 rad. dbg2-design.md
   lists that as an accepted limit ("like G12's snap").
8. **Not a facing bug (probe artefact).** In sl12 the parked IFV was drawn at 0.785 rad against a "sim" 0.0. That unit has no `ufacing`
   key, so the view uses its default PI/4 and my probe used 0.0. The drawn value is the same before the save, right after the load
   (first frames) and 60 frames later.

## NOT VERIFIED
- open() clearing a view without a close() first (moving straight from one bunker to another while underground). Checked by code only.
- Frame times with the real renderer. All my B-108 timings are headless. fx53's windowed numbers were not re-run.
- Whether the warm proxy's frame at t=0.0 is the floor's first-draw frame for ANIM12/animated units (carried over from A-code-10).
- The art of the far turn at 2x on film (dbg4's open item). I read only the two save/load screenshots.
