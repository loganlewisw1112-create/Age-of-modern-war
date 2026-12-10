# Wyvern full-floor view (fl-wyvern-11)

Owner (2026-12-09): "wyvern floor looks amazing -- but need to see the full version of the floor with the weapons lift + lower 16 rack storage hangar + main launch tube + its animation (full launch sequence from lower storage hangar + from production line to launch) + main level 8 piece storage hangar / the wyvern main floor might need its own taxi tunnel for the same reason as the others; to make room for the weapons lift".

Deliver ONE new view, floor name `wyvern_full` (script `tools/art/g13_floor_wyvern_full.gd`), a single picture of the live Wyvern floor with everything attached at its real door, laid open:
- the main hall with the five-cell production line, router, deck and the central launch tube;
- the weapons lift room behind its door [5,7], laid open with real working space (take it from `g13_floor_wyvern_lift.gd`);
- the 8-jet storage hangar (one rectangle, from `g13_floor_wyvern_hangar.gd`), hall north wall cut low (the `NCUT` flag) so everything is seen;
- the lower 16-jet rack level and the hangar's two-way lift joining them (from `g13_floor_wyvern_store.gd`), fully in frame and readable in the same picture. If the hangar floor hides it, cut part of the hangar floor away or step the picture so both levels read at once; say how.
Taxi tunnel decision (yours, by test frame): if the weapons lift room laid open with working space collides with or crowds the hangar (less than about one tile of rock between them, or either hides the other), give the hangar a short taxi tunnel from its door [12,16], as on the Gryphon floor (`g13_floor_gryphon_hangar.gd` has the tunnel code), and set the hangar back only as far as needed, still one rectangle straight back, never wrapping the hall. If they fit cleanly without it, do not add one. Say which and why. If you add a tunnel, the other Wyvern views will be relaid afterwards by another agent: list exactly what changed.

One loop (128 frames unless you need 160) showing BOTH full launch sequences without a jump at the seam:
 A. production line to launch: a jet finishes cell 5, the router sends it through the hangar door (or to launch prep), it is armed from the weapons lift room, carried to the deck, the deck runs out into the tube, it lifts off;
 B. lower store to launch: the stacker brings a jet out of a rack cell, the store AGV takes it to the lift, the lift brings it up, the crane or lane moves it to the door, the carts carry it to the deck, armed, deck out, lift-off.
Reuse the existing timing functions where you can (the build, hangar, store, turn and lift scripts each have a loop; `g13_floor_wyvern_turn.gd` already combines several). Close-ups (double size) on: launch at the tube, weapons hand-off, lift between levels, rack cell pick. Strip of 8 numbered steps covering A then B. Legend in number order, lines under 105 characters.
Nothing drawn through anything else; nothing past the frame edge; scale 4 m tile, 18 px soldier. Always pass `--out=<abs folder>` to the driver (`.plan/g13/vtol/floors/out/wyvern_full`). GIF with the lossless writer `.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`.
You may write only: the new script, a view-gated flag in an existing Wyvern script if unavoidable (copy to your tmp first; existing views must draw as before), files under `out/wyvern_full/`, scratch in your tmp folder.

---
# UPDATE for fl-wyvern-13 (overrides the taxi tunnel paragraph above)

The owner chose option A: no taxi tunnel. The weapons lift room has been moved west by fl-wyvern-12: room x -3..7, y -13..-1.5; shaft pit x -2.5..0.1, y -8..-5.4; door [5,7] unchanged; 1 tile of rock to the hangar (x 8..17.8, y -9.4..0). `g13_floor_wyvern_lift.gd` is relaid; `g13_floor_wyvern_full.gd` is a ~30-line test script whose frame 0 (`out/wyvern_full/frames/floor_wyvern_full_f00.png`: look at it first) shows the four parts clear of each other in plan. Do not move any room, shaft or door.

What the test frame gets wrong, and you must fix in the full view:
1. The hangar's tall west and back walls hide the east third of the lift room (lane end, turntable, door) and the store. Cut walls low (0.4 to 0.7 m footing, hazard top) wherever a wall stands in front of something the view must show: the hall north wall along both rooms (the `NCUT` pattern), the hangar's west wall, the lift room's walls, and whatever else is needed. Everything the owner listed must be readable at once.
2. The lower 16-jet rack level is not visible. Show it in the same picture: for example cut the hangar's floor slab away over part of the store aisle and draw the rack row (it lies north of the hangar, 10 m down) laid open with rock walls cut back, the hangar lift's columns joining the levels. Say what you cut.
3. Then the loop with both launch sequences, close-ups, strip, legend, sheet, GIF as specified above.
Brief of the move, for reference: `.plan/g13/vtol/floors/briefs/wyvern_optionA.md`. Quote `--out="<abs folder>"` (the path has spaces).

---
# ROUND 2 (fl-wyvern-14): finish the full view. This section is your job.

fl-wyvern-13 delivered `wyvern_full` (script `tools/art/g13_floor_wyvern_full.gd`, 128 frames, sheet, GIF; its loop table is commented at the top of the script; backups and scratch in `.plan/g13/vtol/floors/tmp/fl-wyvern-13/`). Look at the sheet first. No room, shaft or door may move in plan.

Defects to fix:
1. Real clash in the layout: the lower store's rack row (x 1..14, y -13.6..-9.45, floor 10 m down) has stacker tops reaching 0.4 to 0.9 m ABOVE hall-floor level, and its west part (x 1..7) lies under the weapons lift room, whose floor slab is at 0 m. Fix it in the geometry, not by hiding: lower the store level (and the hangar lift's travel, landing, labels that quote "10 M") by the amount needed so every stacker top, sprinkler main and light stays at least 1 m below the underside of a 1 m slab under the weapons room and the hangar (so about 2 to 3 m deeper: you measure it), in `g13_floor_wyvern_store.gd` / `g13_floor_wyvern_hangar.gd` constants. All views that show the store or the lift travel then need re-rendering: `wyvern_store`, `wyvern_hangar` (lift well), `wyvern_turn` if it shows it, and `wyvern_full`.
2. The full view shows only half the store: stackers 1 to 4 (west of x 7.2) are not drawn because they sit under the weapons room floor. The owner asked to SEE the 16-cell store in the full view. Show all eight stackers: cut a window in the weapons lift room's floor slab over the rack row (dark section face and hazard lip, as done for the hangar floor), ghosting or shifting within the view only whatever of the lift room stands on that patch (its north-east corner: armourer's booth and blast screen at y -10.3; drives on the north wall are further west). If a lift-room item must be relocated to keep it readable, relocate it in `g13_floor_wyvern_lift.gd` properly (and re-render `wyvern_lift`) rather than ghosting something the legend names. Say what you cut.
3. The rack-cell pick is half hidden behind the parked crane bridge and the lift columns: park the crane elsewhere during the pick, or pick from a stacker that is in clear view, and re-aim that close-up.
4. Confirm `wyvern_build` is unchanged by the `NOJET` flag: render two of its frames and compare with the existing ones pixel for pixel.
5. The hangar shows 7 stowed jets in the loop with the door bay kept empty for the cart. Keep that mechanism if it is the only one that works, but the title and legend must say plainly "8 bays - 7 stowed + door bay kept clear" or, better, show the eighth jet stowed whenever the door bay is not in use (seam must still match).
Then re-render what changed, sheets, lossless GIFs (`.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), seams.
You may write only: the Wyvern scripts in `tools/art/` (copy each to your tmp first), Wyvern render folders, your tmp folder. Quote `--out="<abs folder>"`.

---
# ROUND 3 (fl-wyvern-15): make the store pick readable. This section is your job.

fl-wyvern-14 finished ROUND 2 (store now 13 m down, floor window in the weapons room, crane parks over the transfer spot in the full view). Look at `out/wyvern_full/floor_wyvern_full_sheet.png` and at frame 67 full size around the hangar lift (crop about x 1300..1760, y 150..560 of the 1760x920 frame). No room, shaft, door, depth or loop timing may change.

Defects to fix, all in `tools/art/g13_floor_wyvern_full.gd` only (view-only changes; the other Wyvern views must not change):
1. The rack-cell pick (store AGV S crabs under jet X in stack 8's lower cell, jacks it, carries it to the lift deck) is buried behind the four hangar-lift guide columns, the two east crane runway columns carried down to the store floor, the lift's upper frame and the handrails. In the full view only: cut every post, column, frame and rail that stands between the camera and the pick/lift-deck path down to a short stub with a hazard-striped cut cap (the same "cut low to show" language as the walls), or draw them as thin outlines only, so that jet X, the AGV, the stacker beams of that cell and the lift deck are in clear view in every frame of the pick, the lift ride up and the crane lift-off (B half, about U 0.00 to 0.30). Whatever is cut must still read as supported (stubs at both ends). Add one legend line saying the lift columns are cut short in this view.
2. The floor cut in the hangar over the lift end may be widened west or south by up to 1.5 tiles if that shows more of the cell and aisle without removing a stowed jet's bay.
3. Re-aim and re-frame the "rack cell pick" and "hangar lift between the levels" close-ups on the now-clear subject; pick the frame where the AGV is under the jet with the jacks up. Strip panels 5 and 6 likewise.
4. Fix the stale "10 m" comment in the store script header (comment only).
Then re-render wyvern_full: all 128 frames (runs of at most 4 frames per Godot process), key frame, sheet, lossless GIF (`.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), seams at 127->0 and 63->64. Look at full-size crops of the pick area in at least frames 64, 66, 68, 70, 74, 78, 82, 88 before the full render and again after.
You may write only: `tools/art/g13_floor_wyvern_full.gd`, the comment in `g13_floor_wyvern_store.gd` (copy each to your tmp first), `out/wyvern_full/`, your tmp folder. Quote `--out="<abs folder>"`.
