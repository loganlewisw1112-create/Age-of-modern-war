# A-code-15: code, determinism and save review of 9bda4cec (B-118), 6f27656f (B-120), c0a2e3d0 (B-121)

Reviewer: reva15 (built none of this). Tree: wt/game at HEAD c0a2e3d0 (asked for 6f27656f; c0a2e3d0 was added by orch mid-review and is view/test/doc only).

## Verdicts
| Commit | Bug | Verdict |
|---|---|---|
| 9bda4cec | B-118 trip vehicles turn with their floor path | **ACCEPT**, with follow-up F1 = **B-123** (minor, new with this commit) |
| 6f27656f | B-120 trip-name memory belongs to one world | **ACCEPT** |
| c0a2e3d0 | B-121 surface lift card reason | **ACCEPT**, with F3 = **B-124** (cosmetic words) |

## Runs (all mine)
- Targeted tests, 13 files: `RESULT pass=156 fail=0 files=13 time_ms=157569`, `TESTS OK` (evidence/s1/reva15-tests.log).
- hash5: `HASH5 PASS (5/5)`; e.g. `seed 5 expected 08f5ed47fe37 got 08f5ed47fe37 MATCH` (evidence/s1/reva15-hash5.log).
- Fail-first, test_trip_face13 against the view at 9bda4cec^ (FACE_EASE_VIEW=tmp/reva15/old_view.gd): `RESULT pass=2 fail=2`; the two drive tests fail (Atlas 1.56/1.44/1.44 tile, IFV 2.60/2.58/2.58, IFV 180 4.32/4.32/3.89 tile >45 deg); the staging-turn and ring tests pass on both (they guard what is kept) (evidence/s1/reva15-tripface-oldview.log).
- test_lower_pick13: `RESULT pass=9 fail=0`; against hud.gd at c0a2e3d0^ (LOWER_PICK_HUD): `RESULT pass=7 fail=2` (test_surface_card_names_every_floor_when_none_is_free, test_no_vehicle_near_leads_when_a_floor_is_also_full) (evidence/s1/reva15-lowerpick.log, reva15-lowerpick-oldhud.log).
- Live G13 save -> load -> floor re-entry, trip vehicle mid-path (tmp/reva15/sl.gd from ad22/trip5.gd setup: link opened by hand and vehicle parked = SCRIPTED; send, quick floor switch, `main.save_to` / `main.load_from` real; own APPDATA, save landed in tmp/reva15/appdata/.../saves/reva15_mid.sav, sim-thread off):
  - IFV 1x (evidence/s1/reva15-saveload-ifv1x.log): saved t117 in stage approach; after load the face shows the sim facing at once in the same row (`IV load t120 drawn=-0.983 row=7`, before save `drawn=-1.099 row=7`), then the staging turn at the trip rate 0.113/tick (t123-t128, r7 -> r6 once), final run r6. `FACE dep 0.00 / switch 0.00 / load 0.00` tile >45 deg; no row jump after the switch or the load.
  - Atlas 3x (evidence/s1/reva15-saveload-atlas3x.log): saved t182 in stage final; `IV load t185 drawn=-1.571 row=6` = pre-save; `FACE dep 0.00 / switch 0.00 / load 0.00`.
  - B-120 live: a probe entry `99999: "STALE-BEFORE-LOAD"` before the save is gone after the load: `NAMES after-load-paused t120 world_is_current=true ... map={ 75: "IFV" }` (and `{ 75: "MB-12 Atlas" }` in the Atlas run).

## 9bda4cec (B-118)
Checked: `_update_faces` (presentation/view/under_floor_view.gd:700-743), `own`/`plain` (:720-723), `_trip_drive` (:892-893), `_hull_goal` (:751-783), `_update_ring` (:572-609), Trips13 stages (sim/systems/trips13.gd `_approach_step` :625-652, `_hold_emerge`/`_tick_emerge` :1050-1069, `_tick_to_bay` :1964-1984).
- **A27 read-only: yes.** `_trip_drive` reads `g` (view state), `u.has("uorder")` and `_ring` (view). Writes only `_faces`/`_face_goal`/`g.row_at` (view). hash5 PASS.
- **G13 off: unchanged.** `in_trip` is `{}` when `g13` is false, so `own` is always true, as before.
- **Phase changes.** Emerge: the order is held as `trip.pend` (no `uorder`) and the unit stands at the eye for drive_ticks, so `g.still` passes FACE_STOP_TICKS and the trail restarts before the restored order drives: no ring trail leaks into the chord. Staging turn: the floor erases `uorder` on arrival, so the turn is the trip's (live: 0.113 rad/tick, ends on the sim facing). Final run to the eye: chord = straight travel, drum/nose leads (live r6 straight). Entry: `_entering` continues from `_faces`. Floor re-entry and load: `open()` -> `_face_clear()`; load builds a new MatchView; first sight shows the sim facing (B-109).
- **Flip-flop:** `g.driving` changes only after FACE_STOP_TICKS still ticks or on a move, and `uorder` only on sim events, so `_trip_drive` cannot alternate each tick; a flip changes the rule, not the face (no rows skipped except the far rule).
- **Designed trip facings kept:** staging turn, ring out (`_ring`), ring in (`_entering`), `_pre_emerge`. (CONTRACTS A34 is the hi-def art rule; the drum-leads check was done on the final run and entry.)
- **Tests honest:** the new file drives the sim's own `Floor11._walk`, checks >45 deg distance and that the turn finishes, at 1x/2x/3x; fail-first reproduced above. No existing test changed. Gap: no test for a trip vehicle that stops mid-path with its order (F1).

**F1 (B-123, minor, new with this commit).** A trip vehicle that stops with its order kept (blocked way, A36 queue stop, waiting with an order) falls out of `_trip_drive` once `_hull_goal` sets `driving=false` (:767-770), so it is neither its own hull nor sticky: it turns at turn_rate to the sim facing with no margin. 9bda4cec made the driving part sticky (held at a row edge by FACE_ROW_MARGIN), so the stop now pops one row 4 ticks later, B-111's defect. Probe `tmp/reva15/probe_stop.gd` (test_trip_face13's fixture, drive along 0.40 rad, then speed 0 with the order kept): trip `["0.392/r0","0.392/r0","0.392/r0","0.400/r1",...]`; same drive without a trip stays r0; on the 9bda4cec^ view the trip vehicle drove in r1 and did not pop (evidence/s1/reva15-probe-stop.log, reva15-probe-stop-oldview.log). Suggested direction (not a fix): treat a trip vehicle with an order outside the ring as own/sticky also when stopped. Not seen in the two live films (no mid-path stop happened).

**F2 (note, not a bug).** Live IFV t100->t101: the drawn face went 0.785 (r1, default; the SCRIPTED parked vehicle had no `ufacing`) to -1.335 (r6) in one update: the B-110 far rule ("up to 3.5 rows in one update, like G12's snap"), an accepted limit, now also applied to trips by design.

**F4 (possible, NOT VERIFIED).** If the trips tick runs before the floor walk within a step, a to_bay vehicle at its bay has no order but is still on a trip for one tick: one non-sticky update, so the F1 pop could also show at the end of a trip. Not measured.

## 6f27656f (B-120)
Checked: network_page13.gd :811-847, :876-909; hud.gd :656-669, :2092-2100, :2256-2260; save_system/main.load_from.
- **Quickload (same or later tick):** `main.load_from` -> `SimWorld.from_dict` -> a new RefCounted world, so the WeakRef no longer matches and the map is cleared. Live: stale probe entry dropped, only the live trip kept (see Runs). The tick check covers a rewind of the same object.
- **New match, same process:** new world instance -> cleared (test_new_world_with_a_reused_trip_id_names_the_new_vehicle; WeakRef to a freed RefCounted returns null, ids are not reused).
- **G13 off:** `remember_trip_names` syncs then returns before reading `network13`; read-only, hash5 PASS.
- **Stale names / growth:** within one world, trip ids are unique (`_new_id`), live trips overwrite, Arrived and Ended erase before any owner check, and every Network13 event reaches `alert()` (signal path `world_events`). Bounded by the live trips plus any whose end event was missed; cleared on world change. No stale name path found.
- **Tests:** the 3 changed tests swap a direct `_trip_names[7] = "IFV"` for `_remember()` = `_sync_names(w)` + the same write; assertions are byte-identical. This is needed because `_ended_alert` now syncs to the test's world. Not weaker. 4 new tests are real.

## c0a2e3d0 (B-121)
Checked: hud.gd :1314-1339 (`lower_refusal`, NO_VEHICLE_NEAR), :1798-1804 (card refresh), understrike11 `_lift_error` :1057-1084.
- NO_VEHICLE_NEAR is word-for-word the sim's (understrike11.gd:1084). On the surface (`not bunker.active`) a refused card now takes `lower_refusal`; the bunker screen keeps the per-floor reason. The tooltip line 'Lower the idle vehicles near the entrance to the first free floor.' matches `_lower_pick` (first floor with no error).
- Tests: only additions (4 tests, StubMV members, two preloads); no assertion changed or removed. LOWER_PICK_HUD is the fail-first switch only (default HudDefault); fail-first reproduced 2 FAIL.
- **F3 (B-124, cosmetic words).** When a floor is full and another is free but no vehicle is near, the line reads 'Move an idle friendly ground vehicle near the entrance. No floor can take them. B1: Return the vehicles on this floor first.' (asserted by test_no_vehicle_near_leads_when_a_floor_is_also_full). 'No floor can take them' is not true there: B2 is free. The lead sentence alone, or 'B1: ...' after it without that clause, would be true.

## NOT VERIFIED
- F1 in a real match (only the unit-fixture probe); F4 sim order within a step.
- Arrival side (eye -> bay) across a save/load, and sim-thread on with save/load (both films ran `--sim-thread=off`).
- The ring frames themselves (no crops taken), and the cave-in turn-back drive live.
- c0a2e3d0 in the running game (tests only); its doc line in SLICE1_PLAY.md not checked against the live practice supply.
