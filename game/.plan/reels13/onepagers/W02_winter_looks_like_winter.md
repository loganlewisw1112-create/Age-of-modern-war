# W2. Winter that looks like winter

**Idea in one line.** A winter match draws the map with the snow tiles and shows frozen rivers as ice. Mud season darkens off-road ground.

**Why.** Winter is invisible or wrong today (checked in the code):
- The map stays green.
- Rivers are silently turned into fords (`sim/systems/env12.gd:65-73`).
- Snow tiles already exist for 11 of 14 ground types. Only water, bridge and ford are missing.
- Foxhole shows snow building up on ground and structures (opened: https://foxhole.wiki.gg/wiki/Weather).

**How in our game.**
- When the season is winter, draw the map with the snow tile set (`presentation/view/terrain_layer.gd:13-14`, loader `:385-408`).
- **New art:** snow and ice tiles for water, bridge and ford: 3 tiles x 2 variants = 6 tiles.
- The view needs to know which river cells became fords. That means a small saved list, or the view can work it out itself.
- Display only (the ground data does not change). If the list of frozen river cells is saved in the game state, the winter replay check files are refreshed once.

**Size.** Small code plus 6 tiles.

**Needs first.** Nothing.

**Risks and unknowns.** The shoreline blend overlays may have no snow versions (not checked).

**Confidence.** High.

**You decide.** Approve the 6 new tiles, drawn from web reference research as you require.
