# A-code-14 (reva14): 47124e6c, f83a22c0, 747760f8 on g13-s1

Reviewer: reva14 (built none of this). Tree: G13_Dev\wt\game, HEAD 747760f8. At test start the tree also held dbg5's uncommitted
under_floor_view.gd (diff md5 0d10af7a..., tmp/reva14/dirty_at_test_start.txt); during the review it was committed as 9bda4cec (B-118), which
I did not review. Tests and hash5 ran on 747760f8 plus that change.

## Verdicts
| Commit | Bugs | Verdict |
|---|---|---|
| 47124e6c | B-115, B-116 | **REJECT** (F1 = B-120: an old trip's vehicle name is shown for a reused trip id; B-115 part is right) |
| f83a22c0 | A37 | **ACCEPT** |
| 747760f8 | B-117, B-119 | **ACCEPT** (notes F5-F8) |

## Evidence I ran
- `bash tests/run.sh --only=test_trip_end_alert13,test_trip_alert13,test_lower_pick13,test_floor_entry13,test_portal_motion13,test_hud13,test_hud,test_practice13,test_hd_build13,test_understrike11`
  -> `RESULT pass=125 fail=0 files=10 time_ms=111332` / `TESTS OK` (evidence/s1/reva14-tests.log). All ten names exist; none dropped.
  Per file: trip_end_alert13 7, trip_alert13 4, lower_pick13 5, floor_entry13 8, portal_motion13 41, hud13 16, hud 4, practice13 8, hd_build13 11, understrike11 21.
- Probe `tmp/reva14/probe_names.gd` (headless `-s`): evidence/s1/reva14-probe-names.log (F1).
- hash5: `HASH5 PASS (5/5)` (evidence/s1/reva14-hash5.log).

## 47124e6c (B-115, B-116)

**B-115: the bunker on the waiting line.** `network_page13.gd:_trip_bunker` is the same rule as `trips13.gd:200 _where`, line for line: `to_bay` ->
`trip.to`, else the bunker of `net.portals[trip.portal]`, else `trip.from`. `_trip_place` uses it for `to_portal`, `at_portal`, `to_bay` and
"from → to" for the link phases (`in_link`, `held`, `returning`). The event's `building_id` is `_where` at emit time, and the alert reads the
same live trip in the same tick, so the prefix and the jump target agree with the sim in every phase. Correct.

**B-116: every TripEnded in trips13.gd, and what the HUD does with it** (`_ended_alert`, network_page13.gd ~888):
| trips13 line | result / reason | HUD | right? |
|---|---|---|---|
| 477 `_apply_cancel` | cancelled / "Trip cancelled." (player) | silent (PLAYER_ENDS) | yes |
| 672 `_stopped_short` | cancelled / "The vehicle cannot reach its ...: why." | yellow `end:<id>` | yes (system) |
| 711 `_unit_gone` | lost / "The vehicle was lost." | red `end:<id>` | yes (F4 note) |
| 717 `_unit_gone` | cancelled / "Sent to the surface." | silent | yes |
| 970, 1122 | cancelled / "New orders given." | silent | yes |
| 1145 no link at the eye | cancelled / `_no_link_words` | yellow | yes (system) |
| 1980 back home | returned / trip.reason | silent | yes (Turned-back line came first) |
| 2051 `_strand` | lost / "Lost in the link: ..." | silent | yes: Network13UnitsLost is emitted just before (2049) |
| 2078 entrance destroyed, unit on floor | lost / "X was destroyed." | silent | yes: understrike11.gd:1387 `w.destroy` -> EntityDestroyed "Lost:" |
| 2086 entrance destroyed, at_portal | lost / "X was destroyed." | silent | yes: `w.destroy(..., "bunker_entrance_destroyed")` -> EntityDestroyed "Lost:" |
No other emitter in sim/ (grep). One alert per event: `_g13_alert` is the only caller (hud.gd:2260), events come either by signal or by poll
(hud.gd:666 `if not _connected`), never both. Arrival emits Network13TripArrived only (1982), not TripEnded, so there is no double there.

**`end:` key and B-114.** `ended_trip_keys` only names `trip:<id>` keys; test_trip_end_alert13 asserts `ended_trip_keys(w, 0, ["end:7"]) == []`
with the trip erased. Holds.

**F1 (B-120, minor, words): `_trip_names` keeps an old trip's name; a new match or a loaded save shows it for a reused trip id.**
`network_page13.gd:873 static var _trip_names` is never cleared. Only `_ended_alert` erases (891), and only for a TripEnded event that reaches
`alert()` past `Network13.plays`. An arrived trip (TripArrived, no TripEnded) is never erased. `remember_trip_names` (876-884) adds only `if not _trip_names.has(id)`, so it never corrects a stale entry. Trip ids are
`w._new_id()` (trips13.gd:451), which repeat in a restarted scenario (same deterministic id sequence) and after loading an earlier save (`next_id`
is restored). Repro (evidence/s1/reva14-probe-names.log):
```
PROBE after A's trip 7 arrived, static still holds: IFV
PROBE match B _unit_name of trip 7: MB-12 Atlas
PROBE match B remembered name for trip 7: IFV
PROBE match B cancel line: Bunker 1 · IFV: trip cancelled. The vehicle cannot reach its portal on B1 of Bunker 1: the way there is blocked.
```
The Waiting line overwrites the entry (814), so the wrong name shows when the system cancel (672 or 1145) comes with no Waiting line before it.
The map also grows by one entry per arrived trip for the whole session (all sides' trips, since `remember_trip_names` has no owner filter).
G13 off: `remember_trip_names` returns at once and nothing is added (safe). Fix idea: overwrite the entry whenever the live name is known and
differs, erase on TripArrived too, and clear the map when the world object changes (new match / load).

**F2 (note): in-link words.** For `in_link`/`held`/`returning` the place is "trip.from → trip.to", the whole trip, not the current leg; on a
multi-leg route it names the destination, not the next bunker, and on a turned-back trip the arrow points away from where it drives. Not false
("on the way from 1 to 2"), not logged.

**F3 (note):** names are learned in `hud._process` after the events. A trip made and ended by the system between two HUD frames would say
"A vehicle". Not reproduced; unlikely (a cancel at the eye comes many ticks after the start).

**F4 (note, NOT VERIFIED):** "The vehicle was lost." (711) fires when the unit is neither on the floors, the lift nor in entities. If that can
happen together with an EntityDestroyed of the same unit (killed on the surface the tick it emerged), the player gets "Lost: IFV" and
"IFV: lost. The vehicle was lost.". I found no path in understrike11 that kills a floor vehicle other than the entrance loss (covered above).

Weakened tests: none. The commit adds tests/test_trip_end_alert13.gd (7 tests) and removes no line from tests/.

## f83a22c0 (A37)
The diff is one line in tests/test_portal_motion13.gd:1504: `"_unit_name"` added to `PURE_SIM_CALLS["Network13"]`. Nothing else in the file or
the audit changed (`git show --stat`: 1 insertion, 1 deletion). `Network13._unit_name` (network13.gd:122) reads `trip.get("unit", {})`,
`w.entities.get`, `Floor11.find_unit` -> `bunker_units` (builds a new local array) -> `U.bunked_infantry` (`entrance.get(..., [])`), and
`Content.unit` (static content table). No write to w, the entities, the trip or the RNG. Matches A37. **ACCEPT.**

## 747760f8 (B-117, B-119)

**B-117 reads only.** hud.gd:1308 `_lower_errors` calls `Understrike11._lift_error` (understrike11.gd:1055) once per floor with
`{"type": "understrike_lift", "floor_id", "up": false}`. Its helpers: `bunker_has_power` -> `_has_power` (reads faction), `room_online`,
`_floor`, `sector_operational`, `_lift_positions(for_exit=false)` (Construction.ring_cells, `building_at_cell`, `Movement.is_passable`),
`reserved_bays`, `_nearby_vehicles` (`w.units_of`, sorts a local array), `_rides_alone`/`lift_class` (Content). No RNG, no write to w's saved
state or any entity.
- **F5 (note):** two lazy runtime caches can be filled: `Construction._occupancy` writes `w.cache["bld_occ"]` (keyed by tick, next_id, entity
  count) and `Movement._solid_of` may fill `w.nav.solid`. Neither is in `to_dict()` / `state_hash()` (world.gd:1180-1226), and the HUD already
  took exactly this path before the commit through `w.preview_command` (validate_command -> understrike11.gd:187 `_lift_error`). Not new risk.
- **F6 (note):** hud.gd is not in test_portal_motion13 `VIEW_SOURCES`, so the A27 pure-call audit does not see this new hud -> sim call. Pre-existing
  gap (hud already called preview_command). Not logged.

**Pick with G13 on and off.** The sim's lowering check is `_lift_error`, called directly by `validate_command` (understrike11.gd:187), so a floor
with `""` is one the validator accepts by construction, G13 on (reserved bays refused) and off (any floor with a vehicle refused, which the old
G12 `size() < 2` rule got wrong). The old-caller fallback (no entrance) keeps the A14/G12 count. test_lower_pick13 covers practice start G12 and
G13, empty bunker, none free, shared reason: 5/5 PASS.

**Refusal words.** One shared floor-less reason (power, lift busy, no vehicle near) shows once; otherwise "No floor can take them. B1: ... B2: ...".
Every part is the sim's own reason, so each is true.
- **F7 (note, cosmetic):** with one floor holding vehicles and no idle vehicle near the entrance the line is "No floor can take them. B1: Return
  the vehicles on this floor first.  B2: Move an idle friendly ground vehicle near the entrance." True, but it leads with a floor problem when the
  fix is to bring a vehicle. Also hud.gd:1403 computes `lower_refusal` twice (click only; no cost issue).
- **F8 (note, NOT VERIFIED cost):** `_lower_errors` checks every floor (no early stop) and runs twice per HUD refresh while a bunker card is shown
  (hud.gd:1617 and `_understrike_command`), O(floors x own units) in `_nearby_vehicles`. Refresh is every REFRESH_SECS (hud.gd:673), not every
  frame. Not measured.

**B-119 and the B-083 thread rule.** The commit adds `_queued_proxies` (fresh dicts `{"id":0,"def","owner","facing":0.0}`, one per def in
`Content.production(item).spawns`) to the list given to `ArtCatalog.prefetch_units` and `_queue_warm`; `_queue_warm` copies into its own dict
again. No sim dictionary reaches a worker, no new worker code, no new shared container: the B-083 rule (worker writes only a pre-filled result,
task ids in a main-thread map) is untouched. `prefetch_bunkers` returns the count without proxies, so test_d's bound means what it did.
**Idle cost:** `_process` now also on the floor screen runs `prefetch_bunkers` every PREFETCH_EVERY=30 frames (two `buildings_of` loops, one
`Content.production` per queue entry, `_queue_warm` key lookups, all skip work already seen) and `warm_step` on the other frames, which with
empty `_warm`/`_icons` is a timer read and an empty loop. Nothing scales per frame when idle. The proxy's facing is 0, so only row 0's hi-def
frame is built ahead; the sheet decode (the 386-450 ms part) does not depend on facing. Not re-measured by me (fx56-perf.log is the claim).

Weakened tests: none. Adds test_lower_pick13.gd and test_floor_entry13 test_h; removes no test line.

## NOT VERIFIED
- The live check (film a sim cancel with tmp/ad21/run_trip.sh and see the end line name the right bunker): not run, budget. Both B-115 and B-116
  are verified by code reading, the unit tests and the probe only; neither line was seen on screen.
- F4 double "Lost" line: not reproduced either way.
- F8 HUD cost of `_lower_errors` with many floors and units: not measured.
- B-119 frame times (449.5 -> 31-38 ms): fx56's numbers, not re-measured.
- The test run included dbg5's uncommitted under_floor_view.gd (present at start, gone by the end).
