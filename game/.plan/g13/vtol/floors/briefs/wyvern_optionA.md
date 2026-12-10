# Wyvern option A: weapons lift room moved west (owner decision 2026-12-09)

Problem found by fl-wyvern-11 (test frame `out/wyvern_full/frames/floor_wyvern_full_f00.png`, test script `tools/art/g13_floor_wyvern_full.gd`): drawn together, the weapons lift room (`g13_floor_wyvern_lift.gd`, x 1.5..11.5, y -13..-1) and the storage hangar (`g13_floor_wyvern_hangar.gd`, x 8..17.8, y -9.4..0) overlap by 3.5 x 8.4 tiles; the lift room's crane runway and a column stand inside the hangar; the shaft pit (x 7.2..9.8, y -11.8..-9.2) runs through the lower store's rack row (stackers 5 and 6 at x 8.29 and 9.91, y -11.5). A taxi tunnel cannot fix it inside the fixed 1800x960 frame.

OWNER CHOSE OPTION A (binding): move the weapons lift room west. Target: room about x -3.0..7.0, y -13..-1.5, its east end still at its real door [5,7] (the door does NOT move); at least 1 tile of rock between it and the hangar's west wall (x 8); the shaft moved west to about x -2.5..0.1, y -8..-5.4, clear of the store racks (x 1..14, y -13.6..-9.45), the store aisle (x 1..17.8, y -9.4..-5.0, 10 m down: the shaft must not pass through it either; shift further west or north if needed and say where it ended) and the central launch tube. The hangar, the lower store level and the main hall are NOT changed. Verify the room's top corner stays inside the frame with a test frame.

## Part 1 (fl-wyvern-12): relay the weapons lift room
- Relay `g13_floor_wyvern_lift.gd` to the new room and shaft: same contents and same loop story (packed racks up from the magazine, check station, hand-off at the door, spent rack down), re-arranged for the new shape with the door at the room's east end; nothing drawn through anything; the hand-off at the door still visible.
- Any other Wyvern script that draws or assumes the old room or shaft position (grep main, turn, build, hangar, store, full) is updated to match; views that change are re-rendered.
- Re-render `wyvern_lift` fully: frames, sheet, lossless GIF (`.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), seam.
- Post a board fact `wyvern.lift_geometry` with the final room rect, shaft rect and door, for the other agents.
- Then update the test script `g13_floor_wyvern_full.gd` so its frame 0 shows hall, lift room, hangar and lower store all clear of each other; render that one frame and look at it. Stop there: a successor builds the full view's loop.
Write only: the Wyvern scripts in `tools/art/` (copy each to your tmp first), Wyvern render folders, your tmp folder.

## Part 2 (fl-stores-3): move the shared shaft on the deep stores floor
The weapons lift shaft is shared with the deep stores / magazine floor (`g13_floor_stores.gd`, `g13_floor_stores_lift.gd`). Wait for the `wyvern.lift_geometry` fact on the board (read the board; meanwhile read the scripts), then move that shaft and its landing on the stores floor to the same plan position, re-arranging what stood there so nothing overlaps and the loop story is unchanged; re-render the stores views that change (frames, sheets, lossless GIFs, seams). If the stores floor's shaft is in fact a different lift or the position is not tied to the Wyvern's, change nothing and report that with evidence.
Write only: the two stores scripts (copy to tmp first), `out/stores/`, `out/stores_lift/`, your tmp folder.

Always pass `--out=<abs folder>` to the driver.
