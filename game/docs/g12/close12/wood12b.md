# wood12b: timber buildings in the game (G12 close-out)

The three approved wood buildings (docs/g12/WOOD_DESIGNS.md, sheets in docs/g12/contact/wood/) have game art that
follows the timber state the sim keeps on each building: the log pile, the transfer device moving each log, the saw
cutting it board by board, the workers, and the sawn bundles.

| Building | Side | Footprint | Transfer device | Saw |
|---|---|---|---|---|
| Timber Yard (`a_timber_yard`) | Human A | 4 x 4 tiles (16 x 16 m) | small unmanned pedestal knuckle-boom crane | band mill |
| Sawmill (`b_sawmill`) | Human B | 4 x 4 tiles (16 x 16 m) | pedestal log loader | carriage and headsaw |
| Cutters Camp (`x_cutters_camp`) | Shadow Coalition | 3 x 3 tiles (12 x 12 m) | rolling A-frame gantry with a chain hoist | chainsaw mill on trestles |

Same scale as every G12 building: 4 m a tile, about 10 pixels a metre, four view sides, a team mask for every
picture and a command icon.

## How a log moves

1. The vehicle comes home loaded and parks in its lane inside the building.
2. Human A and Shadow: the vehicle's own crane puts its logs on the pile, one at a time. Human B: the feller-skidder
   drops its whole hitch in the drop lane; that hitch is the pile.
3. The yard's transfer device takes one log at a time to the saw table: from the parked vehicle's load when a loaded
   vehicle stands in the lane, otherwise from the pile. A cycle is drawn in 47 frames picked from the cycle's phase;
   the sim cycle is 48 ticks at the Yard and the Sawmill (2.4 s) and 52 ticks at the Camp (2.6 s): over the source,
   down, grip, lift out, swing to the hold beside the table, lower on, open, back to rest. If the saw is still busy,
   the device waits at the hold with the log.
4. The saw cuts 5, 6 or 7 boards from the log (owner: "i want 5-7 timber per log"), one pass per board. Each board is
   1 timber and lands on a sawn bundle, with stickers between the layers. A full bundle is strapped and taken away.

## What changed in this pass (wood12pb4 and wood12pb5)

- **One log size per building.** A log keeps one size from the pile or the truck to the crane and the table. The
  size is the mean of the yard's own logs (Human A 0.195 m radius x 4.6 m, Human B 0.214 x 6.16 m, Shadow 0.208 x
  4.2 m). The carried log takes that size while it is lifted out (frames 16-18), so it does not jump on the table.
- **Piles under the release spot (need 2036).** The vehicles release each log at a fixed spot. Each pile is now
  centred under it: Human A pile centre (-1.0, 0.75) under the release spot (-1.0, 0.75, 0.9), building frame, logs
  along f. Shadow: the log truck is drawn at 0.82 of its model size, so its release spot is (-1.368, 0.89, 0.697)
  (wood12pv5, board seq 2095). The Shadow pile centre is (-1.368, 0.66): 0.23 m nearer the camp, because centred
  at 0.89 its outer bottom log and the open tongs came within 0.02 m of the parked truck. Each row fills from the
  middle outwards, so the next log goes to the free slot nearest under the release spot.
- **Human A crane moved.** The pile now sits where the crane column was, so the column moved from (-1.0, 0.2) to
  (0.0, -1.4). The spot first suggested, (-1.0, -1.5), put the hold beside the table only 2.96 m from the column.
  That is under the jib's shortest length, so the main boom would have risen into the eave beam. At (0.0, -1.4) the
  reach is as before: hold 3.9 m, table 5.6 m, truck bunk 5.7 m. The deck skids moved under the new pile. The rest
  pose moved to (-3.3, -0.9, 3.0), 3.3 m from the column and clear of the pile, so the idle crane does not hold its
  jib right across the yard. Two back-path points sit 0.1 m lower so the jib clears the eave beam.
- **Shadow gantry frame moved.** The near A-frame and its rail moved from f -0.5 to f 1.4, past the new pile (which
  reaches f 0.93). The rails now run r -2.7 to 2.05, so they stop short of the scrap shed. The skid logs moved under
  the pile (f -2.47 and -0.27).
- **Cut pace (need 2036).** content/g12/rules_g12_land.json, logs cut per second: harwarder 1.0 -> 0.8, log truck
  0.8 -> 0.4, feller-skidder 1.2 -> 0.33. The orch's reason: one log a second is not believable for a real crane.
  The harwarder first went to 0.4. Then test_wood12::test_cycle_cuts_hauls_and_saws failed (25 logs cut in 180 s;
  it wants 30). The test stays as it is (no owner words), so the orch asked for the slowest harwarder pace that
  passes with a margin: 33 logs cut and 60 timber in the 180 s. Measured with the test's own steps
  (`.plan/s12/tmp/wood12pb6/cutprobe.gd`): 0.5 cut 24.5, 0.7 cut 30.8, 0.75 cut 32.7, 0.8 cut 35.4 (timber 191),
  1.0 cut 34.9. Final pace 0.8, the slowest tried that clears 33.
- **Shadows of the moving parts.** Each layered part casts its own ground shadow on open ground.
- **Draw order with the parked vehicle.** Each part that overlaps the parked vehicle is drawn before it. Its pixels
  that stand in front of the vehicle come back after it in a `<part>_v` layer. This fixed two faults: the Shadow
  gantry's near leg was hidden behind the parked log truck, and the Sawmill's dropped hitch was drawn over the
  parked feller-skidder from view sides 2 and 3. The game draws the `_v` layers the same way
  (presentation/view/entity_layer.gd, wood lines only).
- **Draw-order check.** The generator puts together four scenes per building and view side with the vehicle parked,
  in the game's draw order. It compares each one with one true depth-buffered render of the same scene, object by
  object, per pixel. Limit 0.5 % of the object pixels.

## Logs onto the pile (wood12b7, 2026-12-07)

Review rev12c found three faults. All three are fixed and the art was regenerated.

- **Logs passed through the pile.** The vehicles let go of each log at ground height, so a carried log went through
  the upper rows of the pile.
  - The vehicle lane raised the release point above a full pile (board fact `wood12.release`, seq 2554).
  - In the building frame the release points are now Timber Yard (-1.0, 0.75, 2.45) and Cutters Camp
    (-1.417, 0.915, 2.554).
  - The yard now draws the released log falling into its slot in 7 frames (states `fl<slot>_<frame>`): frames 0-4
    drop it under gravity, and frames 5-6 roll it into the slot with a small bounce. After that the full pile shows.
  - The falling log and the pile under it are one picture, so they never draw in the wrong order.
  - The game picks the fall frame from the vehicle's unload progress between 0.75 and 1
    (`presentation/view/wood12_bld_view.gd`).
  - Human B has no fall: its skidder drops the whole hitch on the ground.
- **Pile logs overlapped.** The random log sizes made neighbouring pile logs overlap by up to 3.1 cm (Human A) and
  2.4 cm (Shadow). Each slot's radius is now cut so it stands 3 mm clear of the logs and skids under it. The largest
  cut is 2 cm. Human A's mean log radius went from 0.195 to 0.188 m.
- **Real vehicle shapes.** The clearance check now uses the vehicles' own collision shapes from the vehicle tool, not
  boxes.
  - With the real stakes, the Human A crane's tines could not close on the truck's first log: its middle sits 6 cm
    from a stake. The grapple now grips every log 0.3 m forward of its middle.
  - The crane's lowest point over the truck went from 2.6 to 3.05 m, the real stake tops.
- **Human B skidder over its hitch.** This was fixed in the sim: a loaded skidder now waits out of the lane while the
  hitch lies there (`sim/systems/timber12.gd`). The blocked case went from 1040 ticks to 0.

Checks after the final regen (2026-12-07):

- WOOD12B_CLEAR: Timber Yard 0.030 m, Sawmill 0.027 m, Cutters Camp 0.030 m; fail=0.
- WOOD12B_MOTION: Timber Yard grip 1.16 m, slew 13.2 deg, boom 13.9 deg; Sawmill and Camp as before; fail=0.
- WOOD12B_FALL: Timber Yard 20 slots, closest to the pile 0.010 m; Cutters Camp 15 slots, 0.004 m; fail=0.
- WOOD12B_ORDER: Timber Yard 0.21 %, Sawmill 0.09 %, Cutters Camp 0.42 % (limit 0.5 %).
- WOOD12B_CHECK: 6288 states, fail=0.
- Carried log against the pile below: Timber Yard 0.205 m, Cutters Camp 0.539 m.
- Human A crane against the parked harwarder: 0.061 m (was -0.040).
- Tests: `bash tests/run.sh --only=test_wood12v,test_wood12,test_art_unique12,test_wood12b_art,test_wood12u,test_land12`
  -> `RESULT pass=49 fail=0 files=6`.
- Options-off hashes are unchanged.
- The `buildings_sawing.png` fall rows were checked once by eye. The log drops from the grapple onto the pile and
  settles into its slot, and nothing passes through the pile.

## Timber in 10 minutes (one side, two workers, against the Machine)

Probe `.plan/s12/tmp/wood12pb/match_probe.gd`, 600 s after the building is up.

| Side | Before need 2036 | New cut pace | Change |
|---|---|---|---|
| Human A | 763 | 741 (harwarder 0.8; 649 at 0.4) | -3 % |
| Human B | 924 | 702 | -24 % |
| Shadow | 641 | 563 | -12 % |

Human A at 0.8: `.plan/s12/tmp/wood12pb6/m_human_a.txt` (first timber 28 s after the order; 36/112/348/741 at 60/120/300/600 s; 132 logs cut). Mean boards per log is 6.02-6.03 for all three sides. In the Shadow run with the enemy AI on, the Machine destroyed
the camp at 542 s (265 timber at 300 s). The Shadow figure above is the same run with the enemy AI off
(`.plan/s12/tmp/wood12pb5/match_probe_noai.gd`). Its first 300 s match the AI-on run exactly.

## Files

- `tools/art/g12_wood_bld_models.gd`: building models, piles and slot order, saw, bundles, workers, the transfer
  devices and their poses, the clearance and motion checks.
- `tools/art/g12_wood_buildings.gd`: the generator. It writes `assets/art/g12_wood_bld/` and the contact sheets, and
  prints WOOD12B_CLEAR, WOOD12B_MOTION, WOOD12B_ORDER and WOOD12B_CHECK. `--check-only` runs the clearance and motion
  checks only; `--order=<dir>` saves the worst draw-order pair.
- `presentation/view/wood12_bld_view.gd`: picks the states from the building's `w12`.
- `presentation/view/entity_layer.gd`: `_push_wood12` draws the layered parts and their `_v` layers.
- `tests/test_wood12b_art.gd`: every state on disk, saw and device frames move, device clearance and steps, one log
  size, the picker, the snapshot provider.
- `content/g12/rules_g12_land.json`: the cut pace.

## Checks (regen 4, wood12pb5 and wood12pb6)

- WOOD12B_CLEAR (smallest gap between moving parts and everything else, every frame; fail below 0.02 m):
  `a_timber_yard worst=0.030 at log v saw bed frame 34 (pile slot 0) fail=0`;
  `b_sawmill worst=0.027 at tine v ground frame 15 (pile slot 7) fail=0`;
  `x_cutters_camp worst=0.030 at log v trestle frame 34 (pile slot 0) fail=0`.
- WOOD12B_MOTION (largest step from one frame to the next):
  `a_timber_yard grip=1.16 m slew=12.7 deg boom=13.4 deg yaw=0.0 deg fail=0`;
  `b_sawmill grip=1.25 m slew=7.2 deg boom=11.8 deg yaw=5.5 deg fail=0`;
  `x_cutters_camp grip=1.17 m slew=0.0 deg boom=0.0 deg yaw=0.0 deg fail=0` (limits 1.25 m, 15 deg, 15 deg).
- WOOD12B_ORDER (game draw order against a true depth render, share of object pixels that differ; limit 0.5 %):
  `a_timber_yard worst 0.21% side 3`, `b_sawmill worst 0.09% side 1`, `x_cutters_camp worst 0.38% side 3`;
  all 12 building sides fail=0. Regen 1 had failed on the Sawmill sides 2-3 (2.2-3.4 %, the hitch drawn over the
  parked skidder) and Shadow side 3 (0.59 %); the fix that draws an overlapping part before the vehicle cleared them.
- WOOD12B_CHECK: `buildings=3 states=5308 fail=0`, generator exit 0, 7114 files in `assets/art/g12_wood_bld/`.
- Pile logs against the scene and the parked vehicle: smallest gap Human A 0.208 m (crane pad), Shadow 0.259 m
  (the parked log truck proxy).
- Tests: `bash tests/run.sh --only=test_wood12,test_land12,test_save` -> `RESULT pass=26 fail=0 files=3`;
  `bash tests/run.sh --only=test_wood12b_art,test_art_g5_bld,test_art_unique12` -> `RESULT pass=15 fail=0 files=3`.
- Options-off hashes after the final cut pace: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (all five equal; `.plan/s12/tmp/wood12pb6/hash1.txt`, `hash2.txt`).
- Contact sheets: `docs/g12/contact/wood/game/buildings.png` and `buildings_sawing.png`. Looked at once after regen 4.
  Human A: the pile lies in the open yard under the release spot, logs in even rows of one size; the crane works
  under the eave and swings the log to the table without touching the roof. Human B: the dropped hitch lies flat in
  the drop lane; the loader reaches it and lays the log on the carriage. Shadow: the pile sits under the gantry
  between the frames; the hoist carries the log to the trestle mill. No part runs through a roof or another part at
  sheet size, which agrees with the clearance figures above. Nothing was changed after the look.

## Sources

- Peterson Cat 569 SM/EHC stationary knuckleboom loader for mill yards: https://petersoncat.com/node/31726
- Hiab/Jonsered stationary forestry cranes: https://hiab.com/en/products/forestry-cranes
- Palfinger Epsilon timber cranes: https://www.palfinger.com/gb/en/our-products/cranes/epsilon-timber-cranes.html
- Wood-Mizer LT40 Super Hydraulic and log loader: https://woodmizer.com/us/lt40-super-hydraulic-portable-sawmill
- Forwarder unloading time study (about 23 s per grapple load): https://silvafennica.fi/raw/1546
- OSHA sawmill lumber stacking (unit packages with stickers): https://osha.gov/etools/sawmills/lumber-storage/sorting-stacking-piling
- Clemson Extension, sticker spacing: https://lgpress.clemson.edu/publication/using-your-portable-sawmill-to-cut-stickers-for-lumber-drying/

## Known gaps and not done

- Parts are ordered among themselves by depth, like painting back to front. Small slivers can still be wrong where a
  carried log passes over nearer pile logs (the WOOD12B_ORDER figures above).
- The Human B cab in the clearance check is still a box (the vehicle tool lists no shape for it).
- Clearance and motion are checked at every frame, not between frames.
- **Fall speed.** The fall takes the last quarter of the unload cycle (Human A 0.4 s, Shadow 0.375 s), so a 2 m drop
  is about 3 times faster than real gravity.
- **Sideways drift.** There is one release point per yard, and the outer slots sit up to 1.25 m to the side of it, so
  the log drifts sideways as it falls. It looks swung off the grapple.
- **Shadow log size.** The log truck's drawn log (3.28 m) is smaller than the Camp's pile logs (4.2 m), so the log
  grows a little while it falls.
- Overlays have no selection outline. Their shadows show only on open ground.
- The Human B and Shadow 10-minute figures were measured at their final paces; only Human A was re-measured
  after the harwarder went to 0.8 (741). The draw order in the running game is checked only through the generator's
  own composite, not on screen.
