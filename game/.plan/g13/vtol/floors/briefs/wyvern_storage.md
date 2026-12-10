# Wyvern storage job (brief for fl-wyvern-8 and any successor)

The UA-01 WYVERN FLOOR (strike VTOL jet, 16 m long, 11 m span, 6 m folded) has just had its build side redesigned as a fully automated five-cell line with a router (new jet goes into the storage hangar, or straight to launch prep if all Wyverns are out). This job: the STORAGE side, to the owner's new decision, and bringing the Wyvern's other views up to date with the new floor.

OWNER DECISION (binding): the storage hangar attached to the Wyvern floor holds 8 Wyverns. Below it, on the store level, is a lower storage hangar holding up to 16 Wyverns on stacked rack rows (similar to the Basilisk's two-high stacking racks). The storage hangar has ITS OWN two-way lift linking it to that lower hangar, so jets can be sent down to be stored or brought up, seamlessly. Everything else on the floor is "PERFECT as is": do not change it.

Standing owner rules: an attached room is always drawn ATTACHED to the LIVE main floor in the same picture at its real door position, with its own logical shape and layout, never as a separate view, never inside a copy of the 20 x 14 hall, never with the main hall roofed over; loops cover the full life cycle; every shortfall gets fixed, not listed.

## Files
- `tools/art/g13_floor_wyvern.gd`: main floor, just changed by fl-wyvern-6 (notes in `.plan/g13/vtol/floors/tmp/fl-wyvern-6/`).
- `g13_floor_wyvern_build.gd`: build-to-launch loop. Do not edit.
- `g13_floor_wyvern_hangar.gd`: the complete picture so far: live floor + a 2-jet hangar laid open + the weapons lift room merged via `LIFTV.spec()`; draws the hangar in the hall layer so rock and wall in front are cut away; has `_shift(S, d)`.
- `g13_floor_wyvern_lift.gd`: weapons lift room attached behind the north door.
- `g13_floor_wyvern_turn.gd`: return, repair, reload, relaunch loop.
- Renders: `.plan/g13/vtol/floors/out/wyvern/`, `wyvern_build/`, `wyvern_hangar/`, `wyvern_lift/`, `wyvern_turn/`.
- Stacking racks and stacker crane reference: `tools/art/g13_floor_basilisk_hangar.gd` and `out/basilisk_hangar/` (read only; another agent edits the Basilisk scripts).

## What fl-wyvern-6 changed under the derived scripts
`_line(S)` now draws the five-cell line; the kit lift's lowered phase is drawn only in the main spec's pit tube; the hangar door now shuts at 0.69-0.75 (was 0.62-0.68); in `_hangar_cross` the stowed near jet appears from 0.71 and the deep jet from 0.75, and it calls `_fin(S)` (the finished jet's road into the hangar, 0.62-0.69 tail first); the finished jet's AGV goes down "the hangar's lift" behind the shut door. New reusable statics: NS, NP, KIT, HOME, LPH, ROUTE_DECK, `_agv(S, x, y, yaw, z)`. The hangar script's own story timing (its lifts at 0.62-0.66, door 0.62-0.68) needs re-timing to match. All derived scripts still pass `--check-only`.

## Deliverables, in priority order
A. STORAGE HANGAR, 8 JETS (rework `g13_floor_wyvern_hangar.gd`, floor name `wyvern_hangar`): attached to the live new floor at its real door, laid open, sized for 8 folded Wyverns in marked bays with honest room to move a jet from any bay to the door, ground power at each bay; its own two-way jet lift inside the hangar (platform for one folded Wyvern on its carrier, guide columns, linear-motor or rack drive, gates, interlock lamps, locks); a mover system (AGV carriers or tug); fire protection. Keep the weapons lift room merged in the same picture if it fits; say what you did. Loop locked to the main floor timing: the finished jet from the line enters and is put in a bay; one jet goes down the hangar lift; one comes up; the stowed pair goes out to the deck as the main loop needs. Bay contents must match at the loop seam.
B. LOWER STORE-LEVEL HANGAR, 16 JETS: in the SAME picture as its own laid-open level directly below the storage hangar (for example the hangar floor cut away along one side, or the lower level drawn dropped below and offset with the lift shaft visibly joining the two; choose what reads best and say why), with stacked rack rows holding 16 folded Wyverns (two-high racks), a stacker crane or rack lift that takes a jet from the hangar lift's lower landing to a rack cell and back, lighting, power to each cell, fire protection. The loop shows one jet going down, being racked, and one taken from a rack and sent up. If it truly cannot share one picture legibly, make a second floor name `wyvern_store` (new script `g13_floor_wyvern_store.gd`) that still shows the live floor and the hangar above with the lift joining them; never an isolated room.
C. BRING THE OTHER VIEWS UP TO DATE: re-render `wyvern_turn` and `wyvern_lift` on the new floor (fix whatever the new line or timing breaks). Lift room shortfalls to fix: the hand-off at the door is hidden behind the jamb (make it visible); the spent rack does not come from the hall (show it coming back from the hall); the inside face of the blast door is not drawn. In the turn loop the hangar and lift room should be laid open as in A if the budget allows.
D. Legends in number order, every line under 105 characters; the main sheet's hangar label must say 8 jets plus 16 below with its own lift (you may edit only that label text and hangar-related timing or drawing in the main script if A needs it; copy the file to your tmp first and re-render the main floor if you change it).
Priority if the budget runs short: A, B, D, then C. Say plainly what is left.

## You may write only
`g13_floor_wyvern_hangar.gd`, `g13_floor_wyvern_lift.gd`, `g13_floor_wyvern_turn.gd`, a new `g13_floor_wyvern_store.gd` if needed, the narrow main-script edits allowed in D (copy every file to your tmp folder before editing), files under the Wyvern render folders (not `wyvern_build/`), and scratch in your own `.plan/g13/vtol/floors/tmp/<your board id>/`.

## Known facts
The kit camera and frame are fixed (CW 1800, CH 960), so an attached room's rect is limited by the crop; each tube's `cross` callable runs twice per frame, so add each label once; labels are only allowed in the hall callable; a polygon whose normal points away from the camera is not drawn; a shaft with deep=false draws no floor, draw it yourself; the kit clips shafts at wall height and the rock rim hides strips along near edges unless you draw in the hall layer; names already used by the kit or a parent script (`platform`, `_hall`, `HW`, `_kind`) cannot be reused; child scripts cannot call `super` in static functions, use a preloaded constant; `var x := <untyped loop value>` fails to parse; `Godot --headless --path . --check-only -s <script>` catches parse errors fast; a parse error makes the driver hang until `timeout` (pass `< /dev/null` to see errors); `--frames=` takes only `a-b`, a single frame is `--frame=N`; the sheet takes its legend from the json written by the key-frame render; rendering is slow while other agents render and two Godot processes at once have run out of memory: render in runs of at most 4 frames, one process at a time, checkpoint between runs. GIF: `python tools/art/g13_floor_gif.py "<out dir>" <file stem>`.

## Easy to miss
Never edit the kit, the driver, `g13_floor_wyvern_build.gd` or anything under docs/; no git changes; never stop processes by name; no web; no subagents; no GENESIS offer, skill offer or follow-up menu in your output.

---
# ROUND 2 (fl-wyvern-9): owner rejected the hangar's shape. This section overrides anything above that conflicts.

fl-wyvern-8 delivered a first version (scripts in `tools/art/`, backups and scratch in `.plan/g13/vtol/floors/tmp/fl-wyvern-8/`, sheet `out/wyvern_hangar/floor_wyvern_hangar_sheet.png`: look at it first). Its hangar is a stepped room that wraps round the north-east corner of the main hall, with the lower store level dropped off the east edge and partly out of frame.

OWNER DECISION (binding): the Wyvern storage hangar must NOT wrap around the main floor. It just keeps going back north-east from its door, as ONE larger rectangular room, as compact as possible while leaving room to move Wyverns about (8 jets, wings folded to 6 m, 16 m long). My reading: a plain rectangle directly behind the real hangar door on the north wall [12,16], extending away from the hall (grid north, and east only as far as the frame needs), with no part of it alongside the hall's east wall. If the rock straight behind the weapons lift door [5,7] is needed by the weapons lift room, keep the hangar clear of it.

What to keep from fl-wyvern-8: 8 bays with ground power, the hangar's own two-way lift, the 16-jet lower store hangar on two-high racks with a stacker crane, the loop story (finished jet in, one jet down, one up, stowed pair out to the deck, bays matching at the seam), fire protection, legends in order under 105 characters, the lift-room fixes and the turn view on the new floor. An overhead bridge crane is acceptable as the mover if it honestly lets any jet reach the door and the lift; floor movement with a clear lane is better if it fits.

What to fix:
1. Hangar = one rectangle as above. Jets in tidy rows, a clear lane to the door and to the lift, everything inside the picture (nothing running past the crop edge). The kit camera and frame are fixed (CW 1800, CH 960); for an attached room behind the north wall the earlier Gryphon agent found the rect must satisfy roughly x0 + y0 >= -14.2 and x1 + |y0| <= 27.5 (verify with one test frame).
2. Lower store level: must be fully in frame and readable. If the hangar and the lower level do not both fit legibly in one picture, split into two floor names that each still show the live floor: `wyvern_hangar` (hangar laid open, lift going down into a visible shaft mouth) and `wyvern_store` (same picture, but the hangar floor is cut away to a ghost outline and the lower level is laid open in its place, lift columns joining them, racks and stacker fully seen). Never an isolated room.
3. Remove the stray thin red lines over open space, and anything drawn past the frame edge.
4. Hangar strip and close-ups framed on the action (crane or mover, lift deck, rack cell).
5. Stale frames f48 and up in `out/wyvern_hangar/frames/` are from an old version: do not delete (blocked); render your loop to cover exactly the frames you use and build the GIF only from those (copy them to a tmp folder if the GIF tool takes the whole folder).
6. GIFs: each under about 10 MB. The Furies agent's `.plan/g13/vtol/floors/tmp/fl-furies-5/gif_small.py` does this losslessly (changed pixels only); read and reuse it (copy to your tmp). Apply to `wyvern_turn` (22 MB) and `wyvern_hangar` (15 MB) too.
7. Re-render `wyvern_turn` and `wyvern_lift` only where the new hangar shape changes what they show.
You may write only: `g13_floor_wyvern_hangar.gd`, a new `g13_floor_wyvern_store.gd`, `g13_floor_wyvern_turn.gd`, `g13_floor_wyvern_lift.gd` (copy each to your tmp before editing), files under the Wyvern render folders (not `wyvern_build/`), and scratch in your own tmp folder.

---
# ROUND 3 (fl-wyvern-10): two open defects left by fl-wyvern-9. This section is your job.

fl-wyvern-9 rebuilt the hangar as one rectangle (x 8.0..17.8, y -9.4..0) behind door [12,16] and added the `wyvern_store` view. The owner's shape decision stands: do not change the rectangle's footprint or wrap anything round the hall. Backups and scratch of the previous agent: `.plan/g13/vtol/floors/tmp/fl-wyvern-9/` (its `gif_small.py` copy sorts frames by number: use that one).

Fix:
1. Hangar view: the near row of four bays and the near-spot hand-off are mostly hidden behind the hall's north wall. Cut the hall north wall low (about 0.7 m footing with a hazard top) along the hangar's span, keeping the real door frame [12,16] standing or cut with it so the hand-off shows, and stop or blank-flange the wall mains across the cut. The Seraph and Furies scripts do exactly this: read `svc_cut_wall` / `SVC_CUT` in `tools/art/g13_floor_seraph.gd` and `NCUT` / `NGAPS` / `_services` in `tools/art/g13_floor_furies.gd` for the pattern (the kit draws no wall tile where a 0.05 m room tube gap is declared). Add a label saying the wall is cut low to show the room. Both rows of bays, the lane, the transfer spot and the lift must all be readable; move the fourth close-up back onto the near-spot hand-off.
2. Store view: the lift columns cross stacker 8 in the main picture. Move stacker 8 or the columns' drawing (or ghost only what is in front) so neither is drawn through the other.
3. Apply the same low wall cut in `wyvern_turn` and `wyvern_store` wherever the hangar or the lower level is shown behind that wall, if it helps them read; re-render what changes.
4. `wyvern_lift` GIF is 9.9 MB: remake it lossless with gif_small.py from its existing frames. `wyvern_build` GIF is 10.5 MB: same. Do not re-render those views.
5. Look for any other overlap or thing drawn through another in the hangar, store and turn views (crane against jets or columns, lift deck against its gate, AGVs through pedestals) on montages of every 4th frame; fix what you find.
6. Seam for the turn view: measure it.
You may write only: `g13_floor_wyvern_hangar.gd`, `g13_floor_wyvern_store.gd`, `g13_floor_wyvern_turn.gd`, and `g13_floor_wyvern.gd` only for a view-gated wall-cut flag that leaves the main view unchanged (copy each to your tmp before editing); files under the Wyvern render folders; scratch in your tmp folder. Stale frames f48+ in `out/wyvern_hangar/frames/` stay; build GIFs from exact frame copies.
