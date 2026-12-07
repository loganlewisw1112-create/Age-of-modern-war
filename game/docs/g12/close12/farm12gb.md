# farm12gb: in-game art for the Container Grow Lab and the Vertical Grow Tower (G12 close-out)

The two Human B farms (`a_container_lab`, `a_grow_tower`) now draw in the game from the approved design sheet
(`docs/g12/contact/farm/farm_human_a_2.png`), and the game picks what they show from the farm state the sim keeps
on each building (`f12`, contract board fact `farm12.contract`).

## What was built

- **Game models** `tools/art/g12_farm_bld_models_b.gd` (built from the design models `tools/art/g12_farm_models_b.gd`).
  The working scene is the approved cut-away: roofs off, each container's near long wall left off, the Tower hall's
  near walls low, plus the visibility cuts described below. The near side is mirrored per view side, so the walkway is always on the camera side.
- **Generator** `tools/art/g12_farm_bld_b.gd`, same method as the Timber Yard. For each building and each of the 4
  view sides: closed, damaged, three build stages, the working scene (`rot_<f>_b`; the Tower also has a lights-off
  idle scene `rot_<f>_bo`), and every moving or changing part as a small cropped picture with its own depth.
  Output `assets/art/g12_farm_b/`: 2055 files, 8.0 MB.
- **View** `presentation/view/farm12_view_b.gd`: reads the sim's `f12` state on the sim thread, then picks the parts.
- **Hook**: `entity_layer.gd` and `g12_farm_b` in the art catalog (`G5_GROUPS`), applied by the orchestrator (need
  seq 2280, applied seq 2309).
- **Test** `tests/test_farm12_art_b.gd`.

## What the buildings show

**Container Grow Lab** (3 containers, 6 worker places: a grower and a packer per container).
- A container with a worker in it is lit. With nobody in it, or no power, it stands dark.
- The grower plants, tends or cuts (12-frame loops, jobs from `content/g12/defs_g12_farm.json`).
- The packer packs into the cart crate. The crate fills in 5 steps (0 to 6 heads) and full crates stack on the
  pallet, up to 8.
- When the stack goes out, the packer drives the pallet jack to the cold store and back (32 frames). The cold store
  doors stand open while it is out, and the stack rides on the jack.
- Stopped workers stand idle at their places.

**Vertical Grow Tower** (2 worker places).
- Below 2 workers or with no power it stands idle: grow lights off, tray lift parked, no trays on the lines.
- With 2 workers: the seeder seeds, tends and packs; the harvester tends and cuts. The tray lift runs a 40-frame
  cycle (up in frames 0 to 21, down in 22 to 39). Trays move on the seeding and harvest lines. A crate fills in 5
  steps; the seeder carries the full crate to the stack (10 frames); the stack holds up to 8.

## Every worker seen at work from all four sides (visibility fix)

The owner's rule: every assigned worker must be clearly seen at work from all four view sides. The first version
broke it (growers hidden behind the next container, the Tower hiding the hall line from side 2). Fixed in the
working scene only; the closed, damaged and build pictures keep their full walls. No see-through (alpha) is used:
parts are cut away, like a dollhouse, so every pixel is still a true 3D surface.

**Container Grow Lab** (`tools/art/g12_farm_bld_models_b.gd`)
- The far side wall of every container (with its lining, ribs and far door-end corner post) is cut down to 1.1 m
  over the container floor, with a dark cap on the cut edge. The team stripe moved down onto the cut wall; the top
  rail and the wall cabinet over the bench (it hung on that wall) are left off.
- An unlit container is shaded only over its floor and cut lining, so a dark container no longer dims the workers
  seen across it.
- The grower and his harvest cart stand where the line of sight is clear, per view side: from sides 0 and 1 the
  door half (grower 1.75 m, cart 2.75 m along the container; container 2 from side 0 at the rear, -4.3 m and
  -3.4 m, clear of the cold store), from sides 2 and 3 the rear half (grower 1.75 m, cart 0.85 m).
- From sides 2 and 3 a grower is seen back along the next container: that container's panel rows, lights and rods
  are cut to 1.5 m high over the stretch he is seen through (3 of the 5 plant channels stay).
- From side 3 only, the cold store has its roof off and its long wall facing the Lab cut to 1.1 m (a stored pallet
  stands inside). Before that it hid container 2's packer (9 px). The other sides draw the full cold store.
- The Lab has no separate idle picture, so these cut walls also show when nobody works there.

**Vertical Grow Tower**
- From sides 2 and 3 the tower stands between the camera and the processing hall. Cutting it "down to just above the
  hall roof line" cannot work: the lines of sight from the hall's work enter the tower 1.5 to 3.6 m up and climb
  about 0.8 m per metre through it. So the tower gets a notch, open from 0.45 m up:
  - Side 2: its front 1.5 m slab over the full width, plus the near half back to 5.3 m, up to just under shelf 7
    (6.85 m).
  - Side 3 (looking along the tower's long diagonal): the full width back to 4.0 m, plus the near half to the back
    wall, up to just under shelf 8 (7.8 m).
  - Corner posts, the upper tower, the roof plant and the lift rails stay. Sides 0 and 1: no cut. The lights-off
    picture uses the same notch so the parts line up.
- The harvester stands 0.35 m further along the cutter (at its near end), so from side 2 the cutter is not in front
  of him.
- The seeder stands 0.15 m further back from his machine and 0.1 m toward the magazine: from sides 1 and 2 the seed
  hopper hid him when he bent (32 to 37 px). Moving him 0.3 m the other way (toward the magazine only) made it worse
  (11 px from side 1); turning him a little did not lift side 2 over 40.

**The check** (`tools/art/g12_farm_bld_b.gd`, `FARM12B_VISIBLE`): for each building and side it renders the working
scene with each worker or part in it and counts the pixels where that worker or part is the nearest surface, taking
the lowest over sampled frames (every job, frames 0 and 6, idle; jack, lift, trays and carry at several frames). A
worker needs 40 px (a fully seen worker is about 50 to 90), a part 20 px. It runs in every generator run and adds to
the fail count. One case is accepted by the orchestrator and printed as `ACCEPTED`, not counted: the Tower's seed
tray from side 3 in the frame where it still sits inside its own magazine, under the magazine slats (4 px). Taking
the side-3 notch back to 5.3 m only raised it to 10 px (16 px one frame later), so the notch stays at 4.0 m. The
same tray reads 50 px two frames later and 126 px on the line.

Visible pixels, lowest over the sampled frames (Lab: containers 0 / 1 / 2):

| Lab | Side 0 | Side 1 | Side 2 | Side 3 |
|---|---|---|---|---|
| Growers | 54 / 54 / 56 | 57 / 54 / 54 | 60 / 59 / 59 | 58 / 58 / 60 |
| Packers | 62 / 62 / 62 | 50 / 50 / 50 | 66 / 66 / 66 | 43 / 43 / 50 |
| Jack drivers | 171 / 171 / 173 | 166 / 174 / 164 | 165 / 92 / 92 | 145 / 119 / 69 |
| Cart crates | 81 / 81 / 86 | 85 / 78 / 78 | 89 / 87 / 87 | 81 / 81 / 82 |
| Pallet stacks | 169 / 169 / 169 | 169 / 169 / 169 | 169 / 127 / 127 | 169 / 169 / 169 |

| Tower | Side 0 | Side 1 | Side 2 | Side 3 |
|---|---|---|---|---|
| Seeder | 63 | 43 | 45 | 62 |
| Harvester | 58 | 62 | 44 | 44 |
| Seeder carrying a crate | 57 | 70 | 59 | 70 |
| Tray lift | 177 | 99 | 74 | 426 |
| Hall lines | 1552 | 1557 | 1282 | 822 |
| Seed tray | 50 | 29 | 32 | 4 (accepted, in its magazine) |
| Harvest tray | 77 | 73 | 60 | 44 |
| Fill crate | 35 | 37 | 28 | 35 |
| Packing stack | 69 | 91 | 118 | 111 |

## Checks

From the generator run of 2026-12-07 (log `.plan/s12/tmp/farm12gb4/regen.log`):

```
FARM12B_CLEAR a_container_lab worst=0.030 at jack 0 v cold store floor, jack frame 14 tests=2893320 fail=0
FARM12B_MOTION a_container_lab machine=0.94 m hand=0.34 m (packer frame 8) turn=18.8 deg fail=0 (limits 1.25 m, 0.45 m, 50 deg)
FARM12B_VISIBLE a_container_lab worst=43 at side 3 packer0
FARM12B_CLEAR a_grow_tower worst=0.005 at ts v seeding conveyor, line frame -1 tests=16700672 fail=0
FARM12B_MOTION a_grow_tower machine=0.98 m hand=0.40 m (carry frame 1) turn=22.5 deg fail=0 (limits 1.25 m, 0.45 m, 50 deg)
FARM12B_VISIBLE a_grow_tower side 3 seeder=62 harvester=44 carry=70 lift=426 lines=822 ts_tray=4(LOW, ACCEPTED: inside its magazine) th_tray=44 crate=35 stack=111 fail=0 accepted=1 (px, min over frames; worker >= 40, part >= 20)
FARM12B_VISIBLE a_grow_tower worst=4 at side 3 ts_tray
FARM12B_ORDER a_container_lab worst 0.15% side 1
FARM12B_ORDER a_grow_tower worst 0.00% side 3
G12_FARM_B group=g12_farm_b files=2055
FARM12B_CHECK buildings=2 states=2000 fail=0
```

CLEAR: no moving part passes through floors, walls, racks or other parts (smallest gap in metres). MOTION: the
largest step between frames stays under the limits, so the lift, the jack and the hands move smoothly. ORDER: the
parts drawn in the game's order match one true 3D render (worst side shown, limit 0.5%).

Tests, `bash tests/run.sh --only=test_farm12_art_b,test_farm12` (2026-12-07):

```
RESULT pass=12 fail=0 files=2 time_ms=32252
TESTS OK
```

An earlier run of that pair crashed Godot on quit (rc 139): the view put a lambda into the sim's static snapshot
table, and at engine exit the lambda outlived its script. Fixed by registering a method callable on the script
(`farm12_view_b.gd` `register()`).

## Contact sheets

`docs/g12/contact/farm/game/` (rebuilt by the run above):
- `b_buildings.png`: closed, working from sides 0 to 3, idle, per building.
- `b_work_lab.png`: grower plant, tend, cut; packer; crate filling and stack; jack trip.
- `b_work_tower.png`: seeder seed, tend, pack; harvester cut; carrying a full crate; crate filling and stack.
- `b_work_lift.png`: the tray lift cycle in 12 frames.

Looked at once after the run: in `b_work_lab.png` the grower stands in the open walkway in every frame, body and
hands in view over the cut wall; the packer, the crate, the stack and the jack read as before. In `b_work_tower.png`
the seeder and the harvester are in full view at their machines. In `b_buildings.png` the Tower notch from sides 2
and 3 reads as a cut-away (the racks and the hall work show through it, the upper tower and corner posts stand).

## Open items

1. **Seed tray from side 3** (accepted, above): for a few frames, while it leaves the magazine, the tray is under
   the magazine slats.
2. **Lab bed order.** The contract says the Lab beds are "3 containers left to right at facing 0". The art maps bed
   i to design container `CR[i]` (r -5.4, -1.9, 1.6), which at facing 0 runs right to left on screen. The sim has no
   geometry, so this matters only if someone reads the contract literally.
3. **Same lambda pattern elsewhere.** `presentation/view/wood12_anim.gd` and `presentation/view/wood12_bld_view.gd`
   register their snapshot with a lambda the same way. They may crash Godot on quit in a mixed test run. Not this
   lane's files; not changed.
