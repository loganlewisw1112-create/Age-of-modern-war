# farm12ga: in-game art for the Field Farm and the Greenhouse (G12 close-out)

The two Human A farms (`a_field_farm`, `a_greenhouse`) now have game art from the approved design sheet
(`docs/g12/contact/farm/farm_human_a_1.png`), and the game picks what they show from the farm state the sim keeps on
each building (`f12`, contract board fact `farm12.contract`). They draw in the game once the orchestrator applies the
`entity_layer.gd` / `art_catalog.gd` need (see Hook).

## What was built

- **Game models** `tools/art/g12_farm_bld_models_a.gd` (built from the design models `tools/art/g12_farm_models_a.gd`).
- **Generator** `tools/art/g12_farm_bld_a.gd`, same method as the Lab and Tower (`g12_farm_bld_b.gd`). For each
  building and each of the 4 view sides: closed, damaged, three build stages, the working scene (Field `rot_<f>_b`;
  Greenhouse `rot_<f>_b0`..`b3`, one per crop stage), and every moving or changing part as a small cropped picture
  with its own depth. Output `assets/art/g12_farm_a/`: 8215 files, 27 MB (Field Farm 6068 states, Greenhouse 2084).
- **View** `presentation/view/farm12_view_a.gd`: reads the sim's `f12` state on the sim thread (per slot: present,
  phase, job; per bed: stage, fill, store, machine state and progress, carry progress, crop progress `gp`), then
  picks the parts.
- **Hook**: needs lines in `presentation/view/entity_layer.gd` and `g12_farm_a` in the art catalog (`G5_GROUPS`).
  Exact lines: `.plan/s12/tmp/farm12ga6/need_entity_layer.txt` (need posted 2026-12-07, seq 2439). Applied by the
  orchestrator on 2026-12-07 (`Farm12ViewA`, `_push_farm12a`, ids -(4000000 + id*64 + i), `G5_GROUPS` += `g12_farm_a`).
- **Test** `tests/test_farm12_art_a.gd`: view rules, the picker against the art, every state the view can ask for
  is on disk, clearance and motion.

## What the buildings show

**Field Farm** (8 worker places, one crop bed in six bands, tractor, cold store, shed).
- Slot 0 drives the tractor (in the cab, not drawn on foot). Slot 4 works the cold store in every stage.
- Planting (stage 0): the tractor pulls the transplanter along three passes (40 frames); the two planters ride on
  it (slots 1 and 3, 6-frame loop) and the crop bands appear as the rig passes them. Slots 2, 5, 6 and 7 carry
  trays.
- Growing (stages 1 and 2): workers hoe between the rows (12-frame loops); the rain gun cart is wound in across
  the field while the driver sits in the parked tractor.
- Harvest (stage 3): the tractor pulls the trailer; the packer (slot 2) packs on it, and slots 1, 3, 5, 6 and 7 cut
  by hand. The trailer stops six times. At each stop the tractor unhitches, carries the full bin on its forks to
  the cold store stack (32 frames) and comes back (30 frames). The bands change to stubble as the rig passes.
- With the machine in the shed in the ripe stage, workers cut by hand into a hand bin that fills in 5 steps.
- The cold store stack shows up to 6 bins. A worker working alone uses slot 0's pictures. Stopped workers stand
  idle at their places.

**Greenhouse** (4 worker places, tomato rows under glass, head house, buffer tank).
- The working scene is a cut-away, as in the approved sheet: roof glass off, near walls off, and the rows, inner
  and near columns, head house and buffer tank cut at 1.2 to 1.3 m so the crew inside stays in view. The far wall
  frame stands full height so it still reads as a greenhouse. The inner roof members (gutters, chords, ridges) are
  left off with the roof glass (dollhouse view, accepted by the orchestrator, seq 2437).
- Planting (stage 0): slots 0 and 1 plant along the rows, slot 2 carries trays. Tending (stages 1 and 2) and
  picking (stage 3): slots 0 and 1 ride the two pipe-rail trolleys along the rows (20 frames along the path, rider
  6-frame loop).
- From stage 1 slot 2 pushes the crate cart to the pallet stack (16 frames); slot 3 stacks. The stack shows up to
  8 crates. Trolleys not in use and the cart wait at their parked spots.

## Changes made while finishing (farm12ga5 and farm12ga6)

- Layout moves so every worker is seen from every side: the store hand, the carriers' lane, the cutters and the
  hoe worker moved; the rain gun has its own lane and the hose reel moved with its hose.
- The planters' seat was raised 0.23 m on two pads because the tray rack shelves hid seated riders (raising the
  seat alone to 0.85 m only reached 37 visible pixels; the riders now show at least 41). Riders sit upright.
- The Greenhouse's waiting trolleys and parked cart are now cut against the young crop (stage 0), like the idle
  workers. Cut against the tall crop they left holes in themselves when the crop was young (draw-order check 0.74%,
  over the 0.50% limit). Now, at stages 2 and 3, a waiting trolley can show over about 40 pixels of the row in
  front of it; the check passes (worst 0.40%).

## Checks

Full regen, 2026-12-07, ended 09:10Z, exit 0 (`.plan/s12/tmp/farm12ga6/regen.log`):

```
FARM12A_CLEAR a_field_farm worst=0.010 at slot 1 cut hand v trailer, frame 0 tests=15880088 fail=0
FARM12A_MOTION a_field_farm machine=1.13 m hand=0.43 m (slot 2 carry frame 4) turn=45.0 deg fail=0
FARM12A_CLEAR a_greenhouse worst=0.050 at crate cart v pallet stack, cart frame 8 tests=850965 fail=0
FARM12A_MOTION a_greenhouse machine=0.52 m hand=0.45 m (cart pusher frame 4) turn=45.0 deg fail=0
FARM12A_VISIBLE a_field_farm worst=20 at side 3 gun (workers at least 42, riders at least 41)
FARM12A_VISIBLE a_greenhouse worst=42 at side 1 w2_run
FARM12A_ORDER a_field_farm worst 0.26% side 2
FARM12A_ORDER a_greenhouse worst 0.40% side 0
FARM12A_CHECK buildings=2 states=8152 fail=0
```

CLEAR: no moving part passes through floors, walls, racks or other parts (smallest gap in metres). MOTION: the
largest step between frames stays under the limits (1.25 m machine, 0.45 m hand, 50 degrees turn). VISIBLE: every
worker and rider picture shows at least 40 of its own pixels from every side, every other part at least 20. ORDER:
the parts drawn in the game's order match one true 3D render to within the stated percentage (limit 0.50%).

Tests, `bash tests/run.sh --only=test_farm12_art_a,test_farm12` (2026-12-07):

```
RESULT pass=37 fail=0 files=5   (test_farm12_art_a, test_farm12_art_b, test_farm12, test_food12, test_land12, run by the orchestrator after the hook)
```

## Contact sheets

`docs/g12/contact/farm/game/`:
- `a_buildings.png`: closed, working from sides 0 to 3, idle, per building.
- `a_work.png`: the job loops, the planters on the transplanter, the packer on the trailer, the bin trip out and
  back, the cart trip and the greenhouse trolley riders.

Looked at once by the orchestrator: both buildings read correctly from all four sides; the Field shows the tractor, the
transplanter and the crew in the rows; the Greenhouse cut-away reads as a glasshouse frame with the crew, trolleys
and cart in view.

## Open items

1. **The rain gun cart parked is at the limit from side 3**: exactly 20 visible pixels, the part minimum, because
   the shed roof stands in front of it.
2. **Bin trips are fast.** The sim gives a bin 3 s (`mv`) to reach the store, for a trip of 7 to 24 m, so the
   tractor drives quickly.
3. **Uneven harvest stops.** The six trailer stops are 17, 2, 2, 2, 9 and 7 pass frames apart (chosen so the tractor
   never jumps), so some bins fill in a short stretch of field.
4. **Implements swap without a drive.** When the stage changes (planting, then watering, then harvest) the tractor's
   implement changes in place; there is no drive to the shed and back.
5. **Tractor and trailer touch at the turns** (pass frames 9 to 16 and 24 to 31): their boxes meet at the hitch
   while turning. The clearance check does not cover the tractor against its own trailer.
6. **The cart runner's steps follow the cart**, not his own work phase, because he is drawn with the cart.
7. **Waiting trolleys at stages 2 and 3** can show over about 40 pixels of the row in front of them (see above).
