# chk1 review: CONTRACTS.md (C1-C13, R9-R10) + plan/s1.md, slice 1

**Verdict: NEEDS CHANGES.** 2 BLOCKER, 8 MAJOR, 6 MINOR.

Method: I read the code (sed/grep on this tree, base 979f0fbd). No Godot probe was run. Every CONFIRMED item below rests on code
I read at the cited lines, not on a run.

---------------------------------------------------------------------------------------------------------------------
## CONFIRMED (proved by the code at the cited lines)

### 1. BLOCKER: a portal wing crashes the floor grid and the floor view. C10 misses 6 `Works.TEMPLATES[...]` reads
Evidence: `sim/systems/understrike_floor11.gd:171` `bool(Works.TEMPLATES[work.template].vehicles)` and `:184`
`Works.TEMPLATES[work.template].props` run inside `_grid(floor)`. `_grid` runs for every `find_path`, `_enter` and `_step_toward`
on the floor. `presentation/view/under_floor_view.gd:609`, `:611`, `:1281` and `:1306` do the same (:609 runs for every done
wing on every draw). None of these sites is in C10 or in a WP touch list. C10 lists only works11 :300/:360/:614,
bunker_hud :250/:309/:318, hud :1752/:2028 and under_floor_view :227/:490-491/:580.
Failing sequence: WP2a adds "portal" to Content13.TEMPLATES only. `understrike_plan` wing/portal is accepted, and the first
dug cell puts a work with `template "portal"` into `floor.works`. The next `UnderstrikeFloor11.tick` for any unit on that
floor calls `_grid`, and `TEMPLATES["portal"]` raises "Invalid access to key". test_portal13's `find_path(...)` check hits
the same line. Ownership makes it worse: floor11 belongs to WP1, which finishes before WP2a creates `template_def`.
Replace C10's works11 bullet with:
> - works11: `static func template_def(id: String) -> Dictionary` = `TEMPLATES.get(id, Content13.template(id))`, **added by WP1**
>   (WP1 owns this one function in works11 until `fact wp1.done`). Every `TEMPLATES[...]` read goes through it:
>   works11 :300, :360, :614; **understrike_floor11.gd :171, :184 (WP1)**; bunker_hud.gd :250, :309, :318; hud.gd :1236-1237,
>   :1752, :2028; under_floor_view.gd :227, :490-491, :580, **:609, :611, :1281, :1306 (WP3b)**. Re-grep
>   `grep -rn "TEMPLATES\[" sim presentation tools` before closing; any hit outside works11 is a bug.
In plan WP1 Touch, add `understrike_floor11.gd:171, :184 through Works.template_def` and
`understrike_works11.gd: template_def only`. In WP3b, add `under_floor_view.gd :609, :611, :1281, :1306`. Note that :609
draws a service-bay mark for every done wing with `vehicles: true`. The portal must be skipped there
(`and String(work.template) != "portal"`), or it is drawn as a workshop bay.

### 2. BLOCKER: Practice13.setup runs before the HQ exists
Evidence: C9/WP1b put `Practice13.setup` inside `Network13.setup`, which is called at world.gd:625, right after
`MatchWorld12.setup`. The start packages, and with them the HQ (`_place_start_package`, world.gd:628-630), map entities
(:631-632) and Scenario12 (:636) come after it. WP1b needs "ENTRANCE beside the HQ (offsets of main.gd:567)", and main.gd:563-567
reads `w.buildings_of(pf, hq_def)[0]`.
Failing sequence: `new_match` with network13+practice13 runs Practice13.setup and finds no HQ, so it either places nothing or
places entrance A and six power plants at guessed cells. `_place_start_package` then spawns the HQ on top of them. With no HQ
the side is also eliminated by Victory on tick 1. test_practice13 cannot pass.
Replace the C9 hook line and the WP1b paragraph line with:
> world.gd new_match, after `Scenario12.setup(w)` (:636) and before `w._spawn_bridge()`:
> `if w.sys_state.has("network13") and bool(w.cfg.get("practice13", false)): Network13.setup_practice(w)` (WP1 adds the line and an
> empty `setup_practice` in network13.gd; WP1b fills `setup_practice` by calling `Practice13.setup(w)`). `Network13.setup` at :625
> creates state only, including `practice = {"cave_in": "armed", "first": -1}`.

### 3. MAJOR: "busy borer" is judged from `uorder`, but floor11 erases `uorder` when the unit reaches the eye
Evidence: understrike_floor11.gd:756-757 `if _walk(...): unit.erase("uorder")` (also :752-753 when no path is found). C5 says
"A borer is busy when its uorder has net13_bore/net13_line/net13_trip". Once the Leviathan reaches the face, its uorder is
gone, so it is "not busy" for the whole time it is boring. The Atlas is likewise "not busy" for the whole time it is lining.
Failing sequence: the Atlas lines link L and sits at the eye. The player selects it and orders Send to Bunker 2. That passes
"This borer is busy with another job." The Atlas enters L. Lining pauses with the wrong text ("not at the portal") and its ore
plan is broken. The same hole lets a second Connect or Line take a borer that is already working.
Replace in C5:
> A borer is busy when it is `bore.borer` of a link with a `bore` record, `lining.atlas` of a link with a `lining` record, or the
> `unit_id` of a trip (read from sys_state.network13, never from `uorder`: floor11 erases `uorder` at the target).
> The `net13_bore` / `net13_line` key only marks the drive to the eye.

### 4. MAJOR: G12's common validator hides C5 refusals 2 and 4 on the real path
Evidence: world.gd:744-750 `preview_command` and :767 `_apply_due_commands` call `_common_validate` first. world.gd:798-799
returns "Issuer is not an active side." when `alive` is false. world.gd:821-828 returns "Not your building." for a
missing entity or another side's building when `building_id` is set. Every network13_* command carries `building_id`.
Failing sequence: the plan's test_network13 rows "alive = false -> 'Your side has been defeated.'" and "another side's
entrance -> 'Select a bunker entrance you control.'" fail through preview/submit. The HUD greys the button with the G12
text, which breaks test_orders13's "the preview reason equals the validator text". Refusal 4 is only reachable for
"not ENTRANCE / no floors".
Replace C5 "Common refusals" paragraph's last two items with:
> Through `w.preview_command` / `submit` (the only paths the HUD and tests use) G12's `_common_validate` runs first and its texts
> stand: defeated side -> "Issuer is not an active side."; missing or foreign `building_id` -> "Not your building.". Network13's own
> order is then 1 "UNDERSTRIKE III is not on in this match." 2 "Only Modern Human bunkers can do this." 3 "Select a bunker entrance
> you control." (entity not ENTRANCE or no floors). Tests assert through `preview_command`.
In plan WP1 tests, change the two rows to the G12 texts.

### 5. MAJOR: the surface lift ignores reservations, so arrivals overfill a reserved floor
Evidence: understrike11.gd:1076-1077 `_lift_error` (down) only checks `floor.vehicles.is_empty()`, then lowers up to 2
vehicles (`_nearby_vehicles` slice(0, 2), :1050). C8 does not list this site.
Failing sequence: a trip reserves 1 bay on Bunker 2 B1, which is empty. The player lowers two IFVs into B1 from the surface,
which is allowed. The trip arrives, is appended as the 3rd vehicle (bays_used 3 > 2) and parks on top of
`BAYS[0] + (0, 1.2)` (`_home`, floor11:287). count_check rule 3 stays green only because `arrival_free` clamps at 0, so the
check never sees it.
Add to C8 Sites:
> understrike11.gd:1076 `_lift_error` down branch: also refuse with "A vehicle from another bunker is coming to this floor: use
> another floor." when `reserved_bays(floor) > 0`; with G13 off reserved_bays is 0, so G12 is unchanged.
Change C4 rule 3's `arrival_free(floor) >= 0` to `U.bays_used(floor) + reserved_bays(floor) <= arrival_bays(floor) +
(passing vehicles on that floor)`. The clamp makes the current text unable to fail.

### 6. MAJOR: a trip at_portal (or returning) at a destroyed bunker is orphaned
Evidence: C7 "Entrance destroyed" covers units on its floors (G12 kills them, understrike11.gd:1371-1378), trips in a link
heading to it or away from it, and trips with both ends gone. A trip in phase **at_portal** at that bunker has its unit in
`trip.unit`. It is on no floor (so G12 does not kill it) and in no link. Its `portal` record has just been erased.
"Heading TO it -> returning" is also undefined for a trip that is already returning toward it.
Failing sequence: the IFV turns back to A and waits at_portal because B3 is full. A's entrance is destroyed. The bunker and
portal records are erased. The trip retries every 20 ticks against an erased portal: either a null error, or a unit kept
forever in population by add_transit_population.
Add to C7 "Entrance destroyed":
> trips in phase at_portal at its portal -> unit restored to w.entities at entrance.pos and `w.destroy(id,
> "bunker_entrance_destroyed", killer)`, TripEnded{result "lost"}; trips in a link whose leg start or leg end is that bunker:
> phase returning with `dir` pointing to the live end and `portal` = the live end's portal (whatever the phase was), reason
> "%s was destroyed."; their reservation at the dead bunker released.

### 7. MAJOR: count_check rule 4 cannot pass while a link is severed
Evidence: C7 erases the dead bunker's portals at once, but C6 keeps the link (`severed`) while trips still name it. Its
`a`/`b` then point at an erased portal. C4 rule 4 requires that `portal.link` and `link.a/b` agree both ways.
Failing sequence: test_cut13 "destination destroyed mid-link" plus "count_check == [] throughout" fails on the first
tick after the destroy.
Replace C4 rule 4's first clause with:
> `portal.link` and `link.a/b` agree both ways for every end whose portal record exists; a `severed` link has exactly one live end.

### 8. MAJOR: an occupied or restoring portal floor (G12 raids) is not part of "usable" or arrival
Evidence: G12 raids occupy floors (understrike11.gd:794 `floor.occupied_by`, then `repair_ticks`) and block lift unloads
into such a floor (floor11.gd:825-826, :882-883). Raids are automatic (`_raid_can_start`, :740). In slice 1 nothing in G12
changes `entrance.owner`: grep finds owner writes only on units (count9:484, infect71:91, patron10:343, vehicle_crew9:43,
weld_shop10:48). So C7's "capture" never happens in play, while occupation does. C6 USABLE and C7 to_bay ignore it.
Failing sequence: the Machine raids and occupies Bunker 2 B1, its portal floor. A trip arrives, is appended into the
occupied floor and drives to a bay among raiders. A send to Bunker 2 is also accepted.
Replace C6 USABLE with:
> a link is USABLE iff state == open, both end bunkers have the same owner, that owner is human_a, and both portal floors are
> `U.sector_operational(floor) and not floor.has("raid")`.
Add to C7 in_link:
> far end reached and its floor is not operational -> phase held at that end, reason "Waiting: B%d of %s is held by the enemy.",
> re-checked every 20 ticks; after CUT_WAIT_TICKS -> returning.

### 9. MAJOR: at_portal has no undo, and it deadlocks when the Leviathan holds the portal floor
Evidence: C5 cancel refuses anything but to_portal. `arrival_bays` is fixed at 2 (C8). The Leviathan takes both bays
(units.json:180) and cannot use the lift (units.json:181), so it never leaves the portal floor unless a usable link exists.
Failing sequence: the far bunker is destroyed, or the link is collapsed and never re-bored. The IFV waits at_portal on A's
B3 for the rest of the match: "Next: free a bay on B3" names an action the player cannot take. That breaks R9 and rule 11
("no way to undo").
Replace C5 cancel row with:
> network13_cancel_trip: phases to_portal and at_portal. at_portal: the unit is appended to that portal floor's `vehicles` at the eye
> (allowed over the bay count, like a lane passer), uorder erased, trip erased, TripEnded{result "cancelled"}. Refusals: "That trip is
> in the link: it cannot be stopped now." (in_link/held/returning/to_bay), "That trip has already arrived." (no such trip).
In C14, the Cancel Trip button is "Shown when: its trip is in to_portal or at_portal".

### 10. MAJOR: WP1b's and WP2b's tests depend on WP2a bodies that run at the same time
Evidence: plan s1.md:17 runs WP2a, WP2b and WP1b together. The WP1 stubs "return 'Not built yet.' / do nothing" for `usable`,
`eye`, `route`, `build_portal_now` and `cut` (s1.md:20-24, :51). WP1b needs `route` and `build_portal_now`, plus `cut` and trips
for the cave-in. WP2b's trips call `usable`, `eye` and `cut` (test_cut13).
Failing sequence: WP2b's fixture link is open, but stub `usable` returns false, so every send is refused "There is no
open link". test_practice13 never finds a clean route for bunker B. Both packages stall, or fake the functions in their own
files.
Replace s1.md:20-21 with:
> WP1 creates links13.gd and trips13.gd. In links13 it writes FULL bodies for `usable` (C6 rule), `eye` (work rect position + (2.5,
> 0.8)) and `cut` (state change + `link.cut` + event + `Trips13.on_cut`, refusals as C6); everything else returns "Not built yet." /
> does nothing. WP1b's tests and acceptance wait for `fact wp2a.done` and `fact wp2b.done` (it may write code before that).

---------------------------------------------------------------------------------------------------------------------
## CONFIRMED MINOR

### 11. MINOR: C8 sites :285 and :1231 change G12 results in edge cases
Evidence: understrike11.gd:285 `bays_used + bays <= 2` and :1231 `2 - bays_used(level) < load` are not equal to the clamped
`arrival_free` when bays_used > 2 (three vehicles with a Workshop Wing) and `load` or `bays` is 0. Example: `-1 < 0` is true
(floor skipped), but `maxi(0, -1) < 0` is false (floor eligible).
Replace the C8 Sites text for those two lines with:
> :285 -> `bays_used(floor) + SimWorld.UnderstrikeFloor11.reserved_bays(floor) + bays <= SimWorld.UnderstrikeFloor11.arrival_bays(floor)`;
> :1231 -> `SimWorld.UnderstrikeFloor11.arrival_bays(level) - bays_used(level) - SimWorld.UnderstrikeFloor11.reserved_bays(level) < load`
> (no clamp at hard-coded sites; `arrival_free` keeps its clamp for display and validators).

### 12. MINOR: :1145 sorting changes G12 behaviour with G13 off
Evidence: understrike11.gd:1145 `for id in active.keys()`. OPERATIONS keys are inserted by `_track` in activity order, not id
order. Entries are erased when idle (:1194-1195) and re-added later. Two bunkers of one side that spend in `_tick_operations`
(repairs, work rate) would change order. hash5 seeds are unlikely to hold two active bunkers, so the check would not catch it.
Replace C8's last bullet with:
> understrike11.gd:1145 -> `var ids := active.keys(); if w.sys_state.has("network13"): ids.sort()` (G12 order kept when off).

### 13. MINOR: hud.gd:1263 changes G12 presentation when off
Evidence: `vehicles.size() < 2` against `arrival_free > 0` differs when a Leviathan is parked. C8 admits this, but rule 1 says
G13 off "behaves exactly as G12".
Replace with:
> hud.gd:1263 -> `SimWorld.UnderstrikeFloor11.arrival_free(floors[i]) > 0` only when `SimWorld.Network13.on(w)`; else the G12 line.

### 14. MINOR: a reservation and the parked unit both count during to_bay
Evidence: C4 erases the reservation only when to_bay ends. From the append (in_link -> to_bay) until the unit reaches its
bay, both `bays_used` and `net13_reserved` count it, so arrival_free reads one bay too few. A send in that window is wrongly
refused.
Replace in C4 "Moves":
> in_link -> to_bay: ... appended ...; the reservation is erased in the same tick (the unit now counts through bays_used).

### 15. MINOR: to_portal has silent infinite waits
Evidence: floor11.gd:817-818 (no power: the lift never starts) and :825-826 (destination sector lost) wait with no event.
C7's to_portal reasons cover only `phase == "blocked"`.
Add to C7 to_portal:
> `uorder.phase == "lift"` and the bunker has no power -> reason "Waiting: no power for the lift in %s."; the portal floor not
> operational -> reason "Waiting: B%d is held by the enemy." Also: the unit found in `understrike_lift.units` or on the surface
> (player sent it up) -> cancelled, reason "Sent to the surface.", and `uorder.net13_trip` erased so no G13 key reaches a surface
> entity (understrike11 `_start_lift` :1130-1134 keeps `uorder`).

### 16. MINOR: route direction symmetry is undefined
Evidence: C6 "ties: x first" plus "same cells, both directions". A stepped line with a fixed tie rule is not symmetric when
reversed.
Replace:
> `route(w, a, b)`: compute from the lesser of a, b (x, then y), and return the cells reversed when the call's order differs, so
> `route(b, a) == route(a, b)` reversed.

---------------------------------------------------------------------------------------------------------------------
## SUSPECTED (reasoned from code, not proved by a run)
- S1 (MINOR): count_check rule 1 does not recurse into `unit.cargo`. `_count_vehicle_population` does
  (understrike11.gd:1019-1024). A Phantom with 4 infantry sent on a trip would hide lost or duplicated passengers. Add
  "and every `cargo` array, recursively" to rule 1.
- S2 (MINOR): Practice13's cave-in sets `cave_in = "done"` even when `cut` refuses a lined link. If the owner lines the link
  before step 5, the scripted cave-in never fires. Add: "set done only when cut returns ''". Also define "30 % of its link" as
  measured from the trip's own start end. A dir -1 trip otherwise qualifies at once.
- S3: `bunker_stack.gd:21` `ROW_H` is a `const`. "ROW_H = floor(...) when on" needs a `_row_h()` function at every use (:59, :81,
  :87, :91-94). Builder note only.

---------------------------------------------------------------------------------------------------------------------
## Checked and found fine
- world.gd:17-19 preloads; :195-228 COMMANDS; :625 setup site; :677/:678 tick insertion (Network13 runs after floor11, so a unit
  reaching the eye with its uorder just erased is seen the same tick); :1201 `restore_parked_tracking`; :1047 the entrance hook
  runs after `entities.erase`.
- Save path: save_system.gd uses `var_to_bytes(to_dict())` with a JSON header only. Int dict keys, Vector2i and float ufp
  round-trip exactly. Replays use `store_var` (replay12.gd:140-149), so command ints survive too. No JSON in the state path.
  `units_hash` via JSON.stringify(sort_keys) is a header-only value and cannot touch state_hash.
- replay12.gd:25 header and :76 `check()`; `content_hash` hashes `Content.rules()` only (:65-67), as C10 says.
- economy.gd:64 is `add_parked_population`; the C9 hook site is right. Victory defeats on HQ only (victory.gd:146-151), so units
  in `trip.unit` cannot make a side count as defeated. Fog, combat and SimIndex read only w.entities, so a trip unit cannot be
  targeted.
- works11 `_access` :156, `plan` wing branch :297-314, `validate_command` :368, `_finished` :617, REACH 6 / NORTH_MAX_X 13 (portal
  x 0..8, `build_portal_now(..., 7)` fits). `_cancel` refunds only CELL_COST (G12 wing rule). G12 has no demolition, so "portal
  demolished" cannot happen in slice 1.
- floor11 :392, :828, :923 sites and the `passing_to` exemption shape; `_ensure_positions` (:305-317) re-homes a unit whose
  `ufloor` differs, so C4's "set ufp and ufloor on append" is required and present.
- Leviathan (units.json:166-184) and Atlas (:204-221) fields; LINK_CLEARANCE 2 admits the Leviathan; G12 has no entrance
  capture path (grep), as noted in finding 8.
- G13-off ids: every `_new_id` in the contracts is behind `on(w)`.

## Not checked
- No Godot probe was run. The crash in finding 1 is read from code, not reproduced.
- Owner play step 1 (B, switcher, 15 rows), C13/C14 HUD layout and hotkey collisions with project.godot, WP3a/3b drawing, art
  (check 17).
- Speed gates (10 bunkers at 2k) beyond reading the per-tick loops: they are O(links + trips), with sort per tick.
- FLR-01 table vs FULL_FLOORS.md section 4 (U3-36), stack_fit.json units.
- Slice 2+ freight, link `kind`, raids: only confirmed that `Links13.cut` is the single entry point and that trip records can be
  extended with `.get` defaults.
- `Practice12.placement_errors` behaviour on the practice13 map.
