# Putting the railway art into the game

State: drawn in a match by `presentation/view/rail_view13.gd` (see "Where the game draws it"). ART DIRECTOR PASS - OWNER REVIEW PENDING for all of it.
All numbers are in `assets/art/g13_rail/manifest.json`. Numbers marked PROVISIONAL are the artist's, not the plan's.

## Making the pictures again
From the `game` folder, one Godot at a time (`--headless --path . -s <script> -- <args>`):
1. `tools/art/g13_rail_sprites.gd -- --car=engine` (also `armour`, `freight`, `vehicle`): 80 to 125 s each.
2. `tools/art/g13_rail_export.gd -- --gen=station,hub,track,crew` (any of them).
3. `tools/art/g13_rail_sprites.gd -- --join`: writes the manifest. Always last.
Shapes: `g13_rail_model.gd` (cars), `g13_rail_rooms.gd` (track, station, lift, hub), `g13_rail_yard.gd` (hub's yard).

## Common rules
- `iso(x, y) = ((x - y) * 32, (x + y) * 16)`, 9.8 px up for each metre. Draw a room sprite at `iso(origin + shift) - pivot`.
- A sheet is a strip of `frames` cells of `w` x `h`. Origins: station (-6, 3), hub (0, 0), a track tile its own tile.
- Class `ground`: before all units. `sorted`: among units by `origin.x + origin.y + key`. `move`: as sorted, at a shift the game works out. `near`: after all units.
- No double-size (@2x) pictures were made. Room backgrounds, the hall's near wall and `rail_n` are wider than 256 px; everything that moves is under it.

## Cars (`vehicles`)
- 16 rows, 22.5 degrees each: row = round(yaw / 22.5 deg) mod 16. 0 = +x, 4 = +y, 12 = -y. Car middle to middle: 3.5 tiles.
- `move12` turns the wheels by the way travelled: frame = way / `move12_tile` * 8. Backwards when it runs toward its end B.
- Freight: body frame, then `load_NN` (sides up) or `loadopen_NN` (sides down), NN = pallets in steps of 3.
- Armoured car aiming: a `hull_*` frame, then each turret at its `at` point, turret row = its own yaw.
- Vehicle car: passenger at `deck.anchor`, then the `lash_*` layer. `swing_*` needs the neighbour track empty; else `ramp_a` or `ramp_b`.

## Station
- Tracks at local x 0.80 (home) and 2.20 (visitor). Two cars show, middles at y 2.75 and 6.25.
- The station is the lift's BOTTOM floor. Deck height = (1 - Lift13.depth) * floors * 7.35 m; above 7.35 m do not draw it.
- At height 0 the deck's truss must not show: clip the deck picture to its 12 x 12 m hatch, with 60 px free above the hatch.
- Weight's foot: max(0.2, 4.9 - 0.55 * deck height) metres. Head wheels play while the deck moves, backwards on the way up. PROVISIONAL
- Gate frame 4 (down) only with the deck level; frame 0 at all other times.
- Crane: `crane_cycle` keys, straight lines between them. Ropes are two dark lines from the grab up to 6.6 m.
- `ground_dark` without power, `ground_damaged`, `ground_ruin`; `stage_dig`, `stage_shell`, `stage_fit` while it is built.
- The hall's plain rock walls for the wing's tiles must be left out, as for `portal` in `_dig_objects`.

## Hub
- `ground` lies over the hall's concrete. `mouth` is the west tunnel alone, drawn over the hall's wall sprites.
- The track field is sorted by y: car key = 20 + (y - 6) + x * 0.01 (`car_key`). x + y puts a car over the lamps before it.
- Roads: `roads`. w1 is set aside for tracks 3 and 4, w2 for track 4. Blade and machine frames 0 (straight) to 3 (aside).
- Yard: `gantry_cycle` keys, two rope lines up to 5.6 m; `jacks` 0 to 5; `shunter` x 8.2 to 14.6; `saw` at 12 Hz.
- Tiles the yard blocks: `blocks`, also board fact `s4.hub_blocks`. The simulation must take them over before the yard is shown, or units drive through it.
- `ground_dark` and `ground_damaged` have no yard pieces of their own: tint the pieces with the floor's own dimming. `ground_ruin` holds the fallen gantry: leave the yard pieces out.

## Track on links
- `track_x`, `track_y`, `track_cAB`: frames laid, 4 steps of laying, cut, relaid. A curve is one tile, far tighter than real track.
- On the map the tunnels are only shown by the hologram of the tunnel map (F7, `tunnel_holo13.gd`), drawn in code, not with these tiles.

## Known gaps
- Where a dug room is laid open behind the west wall, the shaft is only marked as an outline on the floor.

## Where the game draws it
- `presentation/view/rail_view13.gd`: stations, hubs, lifts, trains and their loads on the floors (`draw_ground`, `add_items`), and the lines, trains and hatch on the map (`attach`).
- `presentation/hud/rail_page13.gd` holds the cards, `attack_page13.gd` the attack cards and alerts.
- `tests/test_rail_view13.gd` and `tests/test_rail_page13.gd` check them. With G13 off: `bash tools/hash5.sh <game folder> <log>` must give 5 of 5.

## Gates, shaft and hatch
- Gates: `station.gate_n`, `station.gate_s`, `hub.gate_w`, frames 0 shut to 5 up at 3 a second. `gate_s` is cut at 1.1 m like its wall.
- Shaft: on every floor above the station, west wall, y 3 to 6. Draw `inside`, the deck clipped to `opening`, then `front` (frame 1 while the deck moves).
- Hatch: `ground` (frame 1 = beacons on), the station's deck clipped to the 3 x 3 tile hole, then `leaves` 0 shut to 5 open.
