# wood12v: timber gatherer vehicles in the game (G12 close-out, timber polish)

The three approved timber vehicles (docs/g12/WOOD_DESIGNS.md) have game sprites, and the game picks their picture
from the timber state the sim keeps on each vehicle. The timber polish (owner notes of 2026-12-06 ~17:40Z, in
`.plan/s12/close12_briefs.md`) rebuilt them so every log shows: the load fills one log at a time while the vehicle
cuts, and empties one log at a time when it unloads, with the crane drawn over the logs and never running into the
vehicle, the load or the ground.

| Vehicle | Side | Draw scale | Cell (normal / hi-def) | Frames (normal / hi-def) | Full load | Cut / unload frames |
|---|---|---|---|---|---|---|
| Timber Harwarder (`a_timber_harwarder`) | Human A | 1.0 | 236 x 168 / 472 x 336 | 125 / 137 | 12 logs | 54 / 100 |
| Feller-Skidder (`b_feller_skidder`) | Human B | 1.0 | 238 x 178 / 476 x 356 | 114 / 126 | 10 stems | 77 / 24 |
| Log Truck (`x_log_truck`) | Shadow Coalition | 0.82, like the other Shadow trucks | 196 x 136 / 392 x 272 | 82 / 94 | by its rule | 50 / 60 |

Eight facings, about 10 pixels per metre (twice that on the hi-def sheet), team masks, an eight-facing burnt wreck
and a command icon for each. The hi-def sheet carries more frames than the normal sheet: the ten anim12 frames, and
two more on the harwarder and the feller-skidder.

## What each vehicle shows

- **Cut.** One work cycle per log, run by the sim's cut progress (`cp`, 0 to 1). The harwarder's head grips the
  tree, saws it, the tree falls, the head strips it and cuts it to length, then the crane swings the log over the
  bunk and sets it on the next free place. The log truck's grapple saw does the same onto its bunks. The
  feller-skidder fells the tree, swings its house round and lays the stem in its rear grapple. The load grows by one
  log each cycle, at the moment the sim counts it.
- **Haul.** Wheels or tracks turning with the load on board, at every load count.
- **Unload.** One log per cycle, run by the sim's unload progress (`up`, 0 to 1). The harwarder's and the truck's
  crane take the top log off the load (it leaves the load at 0.35), lift it clear, swing it out and lay it on the
  pile beside the vehicle. It lets go at 0.75, just above the pile, and lifts straight up; the yard draws the log
  falling the last bit into its place (wood12b). The feller-skidder lowers and drops its whole hitch once.
- **Park / off.** With a driver: engine idling, logs on board shown (the harwarder's crane at its yard rest, clear
  of the bunk). With no driver, or the driver out at the saw: cab empty, engine off, logs still shown.
- **Destroyed:** burnt wreck.

Where the crane lets go of the log at the yard (vehicle frame, metres, nose +x): harwarder (-2.6, -3.3, 2.45), log
truck (-2.4, -3.0, 3.11). Both were at ground height (0.9 / 0.85) before, which put the carried log through the
upper rows of the pile. They now sit above a full pile (board fact `wood12.release`, seq 2554). In the building frame
that is Timber Yard (-1.0, 0.75, 2.45), the log's underside 0.13 m over the full pile top, and Cutters Camp
(-1.417, 0.915, 2.554), 0.16 m over it. The Camp point is the drawn log's measured centre: the manifest's drop point
scaled by 0.82 gives (-1.368, 0.89, 2.550), and the 5 cm difference is the grapple settling. The harwarder's unload
went from 120 to 100 frames with the shorter lowering. Carried log and crane against the full pile: worst gap
0.169 m (Timber Yard), 0.216 m (Cutters Camp).

## How the picture is built: body plus layers (table v2)

Baking every load count into every frame would make the sheets far too big, so each picture is a body frame with
layers drawn over it at the same depth:

- **Body frame** on the sheet: the vehicle, crane and driver with no logs on board.
- **Log layers:** the load of n logs (n = 1 up to full) as it shows on the vehicle with no crane in front of it.
- **Front layers:** for each frame, the crane pixels that sit in front of a full load. They are taken only where
  the crane is clear of the load's box, so they are in front of any smaller load too. This is what puts the crane
  over the logs.
- **Crane layers:** for frames where the crane works at the load itself (setting a log down, taking one off), one
  layer per frame and count: exactly the pixels that differ between the true render and body plus log layer.
- **Edge fill:** a front layer also takes the true-render pixels within 1 pixel (2 on hi-def) of a crane pixel that
  body plus full load gets wrong. These are outline pixels where a log beside the boom is darkened by the crane next
  to it; without them the truck differed by 28 pixels from the true render in its unload frames.

The manifest's `w12` table v2 (`assets/art/g12_wood_units/manifest.json`) lists, for each cut and unload frame, the
body column, the log layer, how many logs to draw, the front layer and the crane layer, and for park, off and haul
the log and front layer of each column. `presentation/view/wood12_anim.gd` picks the frame from `cp` / `up` and the
load; `presentation/view/batch_art.gd` reads the table and draws the layers.

Final run (run 5, 2026-12-07, log `.plan/s12/tmp/wood12pv7/regen4.log`), layered picture against the true render:

- harwarder: 636 layers on 26 pages, worst 15 px (unload frame 21, 1 log);
- feller-skidder: 745 layers on 12 pages, worst 24 px (cut frame 28, 1 log);
- log truck: 413 layers on 12 pages, worst 22 px (unload frame 0, 1 log).

All within the 24 px limit; `RESULT pass fails=0`.

Pile seeds: the logs on each vehicle are placed from a fixed random seed. With the earlier seeds some logs were hidden
behind others from some facings, and `test_wood12v` failed its "load grows" check. The seeds are now 18 (harwarder)
and 54 (log truck): every log shows in all eight facings. Seed 26 on the truck put a log 2 cm into the body and
failed the geometry check, so 54 was used.

## Checks the generator runs (the run fails and writes nothing if one fails)

- **Clearance:** boom, knuckle, head or grapple, carried log and held tree against cab, gate, stakes, bunks, wheels,
  pillar, the load on board and the ground, in every frame. Worst value per vehicle:
  harwarder 0.039 m (unload frame 34: head against a stake), feller-skidder 0.242 m (cut frame 52: head against the
  arch), log truck 0.027 m (cut frame 7: outer boom against a stake). All above zero: no contact.
- **Step:** the most any crane point moves between two frames, limit 0.50 m (about 5 pixels). Harwarder 0.428 m,
  feller-skidder 0.439 m, log truck 0.419 m. The frames of each cycle are spread by motion with an eased start and
  stop, so no swing or lift jumps.
- **Overlap:** the layered picture against the true render for sampled load counts in every facing, limit 24 pixels
  in one cell.

## Contract checks and tests

- `ANIM12_CHECK units=3 ok=3 fail=0` (the ten anim12 frames against `.plan/s12/base/g12_wood_units/`).
- `bash tests/run.sh --only=test_wood12v,test_wood12,test_art_unique12,test_wood12b_art,test_wood12u,test_land12`
  -> `RESULT pass=49 fail=0 files=6` (after both final timber regens).
- Options-off hashes unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37.
- Contact sheet looked at once after run 5: the bunk fills one log at a time while cutting, the crane is drawn over
  the logs, and the load empties one log at a time on unload.

## Asks to other lanes

- Cut pace (to wood12pb4, board seq 2036): cut at 0.4 / 0.4 / 0.33 logs a second for the harwarder,
  feller-skidder and log truck so each crane cycle plays at a pace it can visibly do, then re-measure timber earned in
  10 minutes. Done by the yard lane: harwarder 0.8, log truck 0.4, feller-skidder 0.33 (the harwarder stays at 0.8
  so `test_wood12` still passes; see wood12b.md).
- `entity_layer.gd` lines for the layers (board need `wood12pv.entity_layer`, seq 2038): applied by orch (seq 2045).

## Files

- `tools/art/g12_wood_units.gd` (generator; built from `.plan/s12/tmp/wood12pv2/gA.gd` to `gD.gd`),
  `tools/art/g12_wood_units_models.gd` (posed game models).
  `godot --headless --path . -s tools/art/g12_wood_units.gd -- [--out=<abs dir>] [--base=<abs dir>] [--contact=<abs dir>]`
  Quote every path: the repo path has spaces, and an unquoted one splits.
- `assets/art/g12_wood_units/` (the group), `.plan/s12/base/g12_wood_units/` (its ANIM12 baseline).
- `presentation/view/wood12_anim.gd`, the w12 part of `presentation/view/batch_art.gd`.
- `tests/test_wood12v.gd`.
- Contact sheet: `docs/g12/contact/wood/game/vehicles.png`.

## Not done, and known limits

- Team colour on layers (checked 2026-12-07, no art change). The harwarder's and the log truck's layers have no team
  mask (`mask_px=0`), and they need none: their cranes and loads are not team painted. A full render of every
  picture shows 0 team pixels on the crane or load of either vehicle. Then each game picture (body plus layers, as
  the game draws it) was compared with a full render of the same pose. Harwarder: 2592 pictures, 553836 team
  pixels, 0 left untinted, 2 tinted that should not be (on the crane, at most 1 per picture). Log truck: 1888
  pictures, 26918 team pixels, 0 left untinted, 0 tinted that should not be. The feller-skidder's layers carry a
  mask because its cab house is team painted and is drawn as a layer.
- A timber vehicle whose wood building is gone is no longer in the timber yard list, so it draws its normal driving
  pictures only.
- The picker is checked by tests with the sim's field layout and a made-up snapshot, and the art by the generator's
  checks, the contract checks and the contact sheet.
