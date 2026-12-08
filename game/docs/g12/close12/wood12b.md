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
  - The yard now draws the released log falling into its slot (states `fl<slot>_<frame>`). After that the full pile
    shows. The fall was redone in real time in fall12 (next section).
  - The falling log and the pile under it are one picture, so they never draw in the wrong order.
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

## The log falls in real time (fall12, 2026-12-07)

The owner's review found three things wrong with the fall: it was about 3 times faster than gravity, the log drifted
sideways in the air, and the Shadow log grew as it fell. All three are fixed.

- **Straight down under real gravity.** The log drops from the release point straight down onto whatever is under
  it: the pile top or the skids. The fall takes sqrt(2h / 9.81) seconds. From 2.0 m that is 0.65 s, not 0.4 s. It
  does not move sideways in the air.
- **Then it rolls into its slot.** On landing it bounces a little: it keeps 15 % of its landing speed, so up to
  5 cm. Then it rolls over the pile to its slot, as logs do on a log deck. It leaves the landing with 30 % of its
  landing speed sideways, speeds up going down (a rolling log), loses a little to friction, and never creeps slower
  than 0.5 m/s. The roll is at most 1.04 m (Human A) and 0.67 m (Shadow).
- **Frames at their real moment.** One frame every 0.1 s (two sim ticks). Each slot has as many frames as its fall
  needs: Human A 5-15 frames (0.54-1.54 s), Shadow 6-11 frames (0.58-1.07 s). The game counts the frame from the
  sim tick the log was let go. So the fall keeps its pace when the vehicle starts its next cycle, waits or drives
  off, and while the yard device works (`presentation/view/wood12_bld_view.gd`, `FALL_N` and `_fall_frame`).
- **Unload pace unchanged.** While unloading, the harwarder lets a log go every 1.65 s and the log truck every
  1.55 s. The longest fall (1.54 s and 1.07 s) ends before the next log is let go, so no rule number changed. On the
  outer slots the roll runs on while the crane lifts its next log.
- **One log size.** Every pile log is now the vehicle's drawn log: Human A 4.4 m x 0.20 m radius, Shadow 3.28 m x
  0.156 m (the log truck's log as drawn at 0.82). The log keeps one size from the grapple to its slot. The Shadow
  pile is narrower to suit (1.65 m across) and sits centred under the release point (-1.417, 0.915). Each row rests
  4 mm clear of the two logs under it. Sawn bundle boards are no longer than the log (Human A 4.4 m, Shadow 3.2 m).
- **Checks.** The clearance check now samples every 0.025 s of each fall, not only the drawn frames. The landing
  and the roll path keep 4 mm more than the 1 cm limit, so the straight steps between path points stay clear. The
  generator fails if the picker's frame counts differ from the models'.

Checks after the fall12 regen (2026-12-08, `.plan/s12/tmp/fall12/regen.log`, generator exit 0, 17 min):

- WOOD12B_FALL (every 0.025 s of every fall): Timber Yard 20 slots, 189 frames, longest 1.54 s, closest to the pile
  0.004 m (the settled slot's own gap), building 0.193 m; Cutters Camp 15 slots, 123 frames, longest 1.07 s, pile
  0.004 m, building 0.284 m; fail=0.
- WOOD12B_CLEAR: Timber Yard 0.030 m, Sawmill 0.027 m, Cutters Camp 0.030 m; fail=0.
- WOOD12B_MOTION: Timber Yard grip 1.16 m, slew 13.2 deg, boom 14.0 deg; Sawmill 1.25 m; Cutters Camp 0.93 m;
  fail=0.
- WOOD12B_ORDER: Timber Yard 0.20 %, Sawmill 0.09 %, Cutters Camp 0.21 % (limit 0.5 %); fail=0.
- WOOD12B_CHECK: `buildings=3 states=6556 fail=0`, 9439 files.
- Picker in a real land match (`.plan/s12/tmp/fall12e/view_probe.gd`, 300 s after the yard is up): every fall
  frame came at its tick (one frame per two ticks from the release), the fall ran on through the next unload cycle
  and through the yard device's cycle, and each log settled after its slot's frame count. Human A 48 falls, Shadow 48 falls, 0 frames off
  their tick.
- Tests: `bash tests/run.sh --only=test_wood12,test_wood12b_art,test_art_unique12,test_land12` ->
  `RESULT pass=35 fail=0 files=4` (two new tests: `test_fall12_drop_straight_real_gravity`,
  `test_fall12_fall_states_exist`).
- Options-off hashes unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37. No rule number
  changed, so timber in 10 minutes was not re-measured.
- The fall rows of `buildings_sawing.png` (Human A slot 4, 16 pictures; Shadow slot 4, 12) were looked at once.
  Human A: the log comes down straight under the grapple, lands on the pile, and lies in its slot one size all the
  way. Shadow: the same, but the log is small at sheet size and the roll is only a few pixels.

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
- Human A: when the harwarder lets go its last log, the yard device may start lifting that log off the pile while
  it is still rolling. Fixed (2026-12-07, narrowed after review): when the Human A device's grapple reaches the
  pile slots (device frames 10 to 17, the ones that depend on the slot) and the top log is still rolling, that log
  settles into its slot at once (`wood12_bld_view.gd` `snap`), so the grapple never closes on a moving log. Probe
  (Human A against the Machine computer, land use on): 36 releases, 34 full falls, 2 cut, each at frame 9 of 12 on
  slot 10, so only the last 3 frames of the roll are skipped. The rule is for the Timber Yard only; the Shadow
  device lifts a pile log 1.3 s after a release at the earliest and its longest fall is 1.07 s (same probe, Cutters
  Camp: 38 releases, 38 full falls, 0 cut). Replaced 2026-12-08 (`small12z.md`): the sim now holds the device's
  lift from the pile until the released log has settled, for every yard, and the view's early-settle rule is gone, so
  no fall is cut.
- Overlays have no selection outline. Their shadows show only on open ground.
- The Human B and Shadow 10-minute figures were measured at their final paces; only Human A was re-measured
  after the harwarder went to 0.8 (741). The draw order in the running game is checked only through the generator's
  own composite, not on screen.
