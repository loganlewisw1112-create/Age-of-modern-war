# Seraph module taxi tunnel (brief for fl-seraph-7 and any successor)

The UA-04 SERAPH FLIGHT FLOOR (medevac VTOL; pods span 10.8 m, wings do not fold; it rides a self-driving cradle 10.4 m wide on rails) is delivered and the owner called the floor "perfect". The bought build-and-storage module is drawn laid open directly behind the north wall. The owner wants one layout change.

OWNER DECISION (binding): the build-and-storage module must be reached by a SHORT TAXI TUNNEL from its roll door and pushed back (north-east of the main floor), the same as the Gryphon garage, for the same reason: so the lift room that sits behind its own door on the north wall (the medical services lift, door [5,7]) gets real working space where its door is, instead of being crowded by the module. Push the module only as far as that needs. Do not move the roll door or the lift door.

Owner decisions that must stay true: the floor holds two Seraphs and only maintains and refits them; a lost Seraph can only be replaced by buying the module, which builds one new Seraph and stores up to 2 extras; the module costs about double the floor; the roll door stays locked until the module is bought (locked on the main and rooms views, open on the module view); a smooth queue readies the next Seraph when one is already launched; the medical services lift is its own lift and shaft (medicine plant and stores up to this floor), separate from the Wyvern weapons lift.

Standing owner rules: an attached room is always drawn ATTACHED to the LIVE main floor in the same picture at its real door position, with its own logical shape and layout, laid open; never a separate view, never inside a copy of the 20 x 14 hall, never with the main hall roofed over; loops cover the full life cycle; every shortfall gets fixed, not listed.

## Files
- `tools/art/g13_floor_seraph.gd` (flight floor), `g13_floor_seraph_module.gd` (module view; fl-seraph-6 draws the module in the hall layer so rock and wall in front are cut away), `g13_floor_seraph_rooms.gd` (rooms view: services lift, top-of-tube portal).
- fl-seraph-6's backups and scratch: `.plan/g13/vtol/floors/tmp/fl-seraph-6/`.
- Renders: `.plan/g13/vtol/floors/out/seraph/`, `seraph_module/`, `seraph_rooms/` (48 frames each). Look at all three sheets first.
- Patterns (read only): `tools/art/g13_floor_wyvern_lift.gd` (lift room attached and laid open behind a north door), `tools/art/g13_floor_basilisk_lift.gd` (cuts the hall north wall low in the lift view so the room floor near the wall is seen).

## Deliverables, in priority order
1. MODULE VIEW: a short taxi tunnel from the roll door (12 m clear, kept: 0.6 m each side of the pods) running north-east to the module: cradle rails through it, blast door at the floor end, lamps, kerbs or guide rails, fire main, laid open like the module. The module keeps everything (build line under its gantry, two storage bays, traverser rails, parts lift and racks, fire foam). The kit camera and frame are fixed (CW 1800, CH 960), so choose a tunnel run and module position that stay in frame, and say why. Retime the module loop so the stored Seraph's run through the tunnel to the refit station is shown.
2. SERVICES LIFT ROOM: now that the rock behind its door is free, draw the medical services lift room attached directly behind door [5,7] with real working space, laid open, in the same picture as the live floor, the tunnel and the module: shaft with linear-motor rails, platform, landing gate with interlock lamps, in and out roller lanes, a small cold-chain and supplies buffer, cart dock at the door, drives, fire protection. The hand-off at the door must be visible (cut the hall wall low in this view if needed). Put it in the module view if all fits legibly, and update the rooms view so its services-lift close-up shows this room instead of only a strip of shaft.
3. Main flight floor: only label text if needed (roll door leads through the taxi tunnel to the module when bought). Re-render what changes.
4. Legends in number order, every line under 105 characters. Sheets and GIFs (each GIF under about 10 MB; if the GIF tool has no option, write a small PIL script in your tmp folder; do not edit the tool).
Priority if the budget runs short: 1, 2, 4, then 3. Say plainly what is left.

## You may write only
The three Seraph scripts (copy each to your tmp folder before editing), files under the three render folders, and scratch in `.plan/g13/vtol/floors/tmp/<your board id>/`.

## Known facts
Each tube's `cross` callable runs twice per frame, so add each label once; labels are only allowed in the hall callable; a polygon whose normal points away from the camera is not drawn; a shaft with deep=false draws no floor, draw it yourself; a "room" tube is only visible through its door; the kit clips shafts at wall height and the rock rim hides strips along near edges unless you draw in the hall layer; the hall north wall hides room floor within about 4.5 tiles of the wall unless you cut it low; names already used by the kit or a parent script (`platform`, `_hall`, `HW`, `_kind`) cannot be reused; child scripts cannot call `super` in static functions, use a preloaded constant; `var x := <untyped loop value>` fails to parse; `Godot --headless --path . --check-only -s <script>` catches parse errors fast; a parse error makes the driver hang until `timeout` (pass `< /dev/null`); `--frames=` takes only `a-b`, a single frame is `--frame=N`; the sheet takes its legend from the json written by the key-frame render; rendering is slow while other agents render and two Godot processes at once have run out of memory: runs of at most 4 frames, one process at a time, checkpoint between runs. GIF: `python tools/art/g13_floor_gif.py "<out dir>" <file stem>`.

## Easy to miss
Never edit the kit, the driver, the GIF tool or anything under docs/; no git changes; never stop processes by name; no web; no subagents; no GENESIS offer, skill offer or follow-up menu in your output.

---
# ROUND 3 (fl-seraph-8): owner wants every overlap on the Seraph floor fixed. This section is your job.

fl-seraph-7 delivered the taxi tunnel, the set-back module and the medical services lift room (scripts in `tools/art/`, backups and scratch in `.plan/g13/vtol/floors/tmp/fl-seraph-7/`). Look at all three sheets first: `out/seraph/`, `out/seraph_module/`, `out/seraph_rooms/`.

OWNER INSTRUCTION (binding): "fix all of the overlapping in the seraph floor - including all the lift(s) and add on modules for building and storage". Nothing on any Seraph sheet or loop may be drawn overlapping something it should not: rooms into rooms, machines through walls or door frames, one structure painted over another, items hiding the thing a close-up is about, badges or text on top of each other.

Known overlaps to fix (find the rest yourself):
1. The services lift room, the taxi tunnel and the module are jammed together: the room (x 3.4..7.6, y -4.35..0) touches the tunnel (x 8..11) and the module's south edge (y -4.75) with no rock or wall thickness between them, and the room's gate, fridges and racks read as standing inside the module and tunnel. Give each its own footprint with a visible wall or rock strip between them (at least half a tile), re-spacing or resizing as needed. The owner's earlier decisions stay: module reached by a short taxi tunnel from the roll door, pushed back north-east only as far as the lift room needs; lift room directly behind its own door [5,7] with real working space; neither door moves. If the frame is the limit, shrink or rearrange the module's contents before letting things overlap.
2. The lift room's out-lane and the tote's dock crossing are hidden behind the roll door's west jamb and head: move the lanes or the dock so the whole hand-off is seen.
3. The laid-open module and the Seraph in the tunnel paint over the hall wall strip beside the roll door (x 7.25..7.75 and 11..11.65): fix the draw order or cut so the wall, the door frame and what passes through read correctly.
4. Rooms view: the cradle-tube top portal frame (at about 16 m) projects over the back of the services room and covers the supplies rack in the close-up; its pocket column at x 7 stands in front of the shaft. Move, cut away or reframe so neither covers the other.
5. Rooms view: badges 1 and 3 sit almost on top of each other.
6. Every lift on the floor: the cradle tube and its platform, the services lift, the module's parts lift, the main bunker lift: check each for a platform passing through its frame, gate, ropes or load, and for neighbouring items drawn through its shaft.
7. The module's own contents: gantry legs against Seraph pods, scissor tables under a cradle, traverser rails under parked cradles, parts racks against walls, storage bays against the build line.

Method: for each of the three views render a montage of every 4th frame at full size crops over each area; list every overlap you find in a scratch file with frame and position; fix; re-render; look again. Report the list with before and after.

Also: every GIF under about 10 MB with no scaling: use the lossless changed-pixels method in `.plan/g13/vtol/floors/tmp/fl-furies-5/gif_small.py` (read it, copy it to your tmp; do not edit the GIF tool). Re-render the main flight floor fully if anything on it changes. Legends in number order, lines under 105 characters.

You may write only: the three Seraph scripts (copy each to your tmp folder before editing), files under the three render folders, and scratch in your own tmp folder.

---
# ROUND 4 (fl-seraph-10): the last Seraph fix. This section is your job.

Owner (2026-12-09): "seraph floor looks amazing just need the last fix: the seraphs private launch tube is still partially overlapped by the taxi tunnel to the garage/storage".

State: the taxi tunnel is x 8..11 (y -5..0), the cradle tube (the Seraph's private launch tube) is x 11..19, y -9..-1. They share one drawn wall face at x 11.0..11.12, the tunnel's kerb and the door-lane Seraph's pods (to x 10.85) sit over the tube's lining (x 10.5..11) and the module's east part (to x 10.95, y -13.5..-5) lies behind the tube. Previous agents left this because the roll door and the tube were both treated as fixed. The owner now wants it gone, so the constraint is relaxed as follows.

Required result: the tube and the tunnel/module read as two separate structures with visible rock and their own wall or lining between them, at least 0.75 tile, in every view and every frame; nothing of the tunnel, module, kerbs, rails or a passing Seraph drawn over the tube, its lining, portal, platform or gate, and nothing of the tube drawn over them.

How, in order of preference (take the first that works inside the fixed 1800x960 frame; verify with a test frame):
 a. Move the roll door and the tunnel west along the north wall by the amount needed (about 0.75 to 1 tile), shifting the services lift room and its door-side dock west with it if they then crowd (the lift room's own door [5,7] may shift west by the same amount if it must; keep at least half a tile of rock between room and tunnel). The flight floor's refit rails, door-lane and anything aligned to the roll door move with it.
 b. Or keep the door and move the cradle tube east by that amount, moving its portal, platform, gate, pocket girder and the flight floor's cradle rails with it, if the frame's right edge allows.
 c. Or split the gap between the two.
Also keep the module's east wall at least 0.75 tile clear of the tube's lining in plan (shorten or shift the module west; rearrange contents rather than overlap).
All three views use the same geometry: main flight floor, module view, rooms view. Re-render all three fully, sheets, lossless GIFs (`.plan/g13/vtol/floors/tmp/fl-seraph-8/gif_small.py`), seams. Update any label that quotes a position or size. Then re-check the earlier overlap list (handoff files `handoff/fl-seraph-8.json`, `handoff/fl-seraph-9.json`) still holds after the move.
You may write only: the three Seraph scripts (copy each to your tmp first), files under `out/seraph/`, `out/seraph_module/`, `out/seraph_rooms/`, scratch in your tmp folder. Always pass `--out=<abs folder>` to the driver.
