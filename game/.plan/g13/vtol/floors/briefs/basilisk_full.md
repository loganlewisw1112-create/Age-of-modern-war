# Basilisk full view (fl-basilisk-6)

The owner wants ONE picture per floor showing the floor with ALL its attached rooms, plus one loop. Basilisk has three attached-room views, each showing the live main floor plus one or two rooms:
- `basilisk_hangar` (`tools/art/g13_floor_basilisk_hangar.gd`): hangar for 24 interceptors, stacker crane.
- `basilisk_lift` (`g13_floor_basilisk_lift.gd`): shows the hangar AND the lift room.
- `basilisk_ramphead` (`g13_floor_basilisk_ramphead.gd`): the ramp head / catch table up the launch ramp shaft. Not in either of the other two.
Main floor: `g13_floor_basilisk.gd`.

Build a new view `basilisk_full` in a NEW script `tools/art/g13_floor_basilisk_full.gd` (model it on `tools/art/g13_floor_wyvern_full.gd`, which does the same job for the Wyvern: read its header and how it composes the other scripts' builders, cuts walls low, and registers the view; also check how the driver `tools/art/g13_air_floors.gd` finds a floor script by name, read-only). You may not edit the kit, the driver or the GIF tool. Add view-only flags to the other Basilisk scripts only if unavoidable (static var, default off; prove the other views unchanged by a two-frame pixel compare).

What it must show, in one fixed full-screen picture (20x14 main floor, no pan or zoom, same camera as every other view):
1. The live main Basilisk floor.
2. The hangar for 24, the lift room and the ramp head, each ATTACHED at its real door or shaft mouth, at its real plan position, in its own shape, laid open. No room, door or shaft may move. Where one room hides another or the hall wall hides a hand-off, cut the wall to a low hazard-topped footing (mains end on blind flanges) or cut a floor window, as the Wyvern full view does; say what you cut in a legend line.
3. If any part cannot fit in the frame (anything with x - y > about 27.6 is off the right edge; x + y < about -16.6 off the top), stop after a test frame and report BLOCKED with the numbers rather than shrinking or moving rooms.
4. A loop that carries one interceptor through the whole cycle using the existing views' clocks: taken from a hangar rack by the stacker crane, to the lift / launch prep, armed, launched up the ramp, a returner caught at the ramp head, turned round and re-racked. Reuse the existing animation code by calling it with mapped phases; keep loop seams clean. 96 or 128 frames, whichever the existing clocks divide cleanly.
5. Sheet: labelled full floor, four double-size close-ups (one per attached room plus the launch), numbered "how it runs" strip of 8. Title must name all three rooms.
Outputs under `.plan/g13/vtol/floors/out/basilisk_full/`: frames, key still `floor_basilisk_full.png`, `floor_basilisk_full_sheet.png`, `floor_basilisk_full_loop.gif` (lossless, `.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), seam numbers.
You may write only: the new script, view-only flags in the other Basilisk scripts (copy each to your tmp first), `out/basilisk_full/`, your tmp folder `.plan/g13/vtol/floors/tmp/fl-basilisk-6/`.

---
# ROUND 2 (board id fl-basilisk-7): decision = option A, attached with a break mark

The owner left the choice to the orchestrator. Decision: the ramp head stays ATTACHED on the ramp's own axis (the owner's standing rule: nothing as a separate view or inset), drawn with the ramphead view's break-and-shift, but done so the hangar stays readable:
1. Ramp tube: solid from the floor up to a clear drafting break (zig-zag break line across the tube, both cut ends hazard-edged), then the head. Label the break with the true figures: "RAMP SHOWN SHORTENED - REAL HEAD IS xx M UP THE RAMP" (your numbers). Use the ramphead view's SHIFT unless a different shift along the same axis keeps more of the hangar clear and still fits (frame limits: x - y < 28.1, (x + y) - 0.6125 z > -20.6); the whole head through the surface hatch must be inside the frame.
2. Where the tube and head pass in front of the hangar: draw the tube lining as thin outline only (deck and rails solid so the sled reads), and keep the head's solid parts to the minimum footprint. Count which rack bays end up hidden behind the head in the key frame, say so in a legend line, and make one close-up show those bays from the hangar's own clock so nothing the floor owns is unseen on the sheet.
3. Hangar far corner: stays cut by the frame edge as in the approved hangar and lift views (only empty floor is lost).
4. Loop on the shared 32-frame PH clock family (use a multiple, 96 or 128, only if the ramp-head cycle needs it): stacker crane takes an interceptor from a rack, queue, lift room brings a rack up, armed, sled launch up the ramp through the break to the head and out of the hatch, a returner drops onto the catch table, rides down, re-racked.
5. Everything else as the brief above: sheet with labelled full floor, four close-ups, strip of 8, key still, lossless GIF, seams. Title names hangar, weapons lift room and ramp head.
