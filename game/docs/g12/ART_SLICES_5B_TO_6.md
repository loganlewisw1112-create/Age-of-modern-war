# G12 slices 5b, 5c, 5d and 6: what was drawn

Built on 2026-12-03 without design-sheet review, on the owner's instruction to finish G12 without stopping.
Every picture here is open to owner review; the sheets to look at are listed with each slice.

## 5b Human B's own Counter-Nanite line (20 definitions)

Human B's Counter-Nanite soldiers, operators, gunners, engineer and two carriers were copies of Human A's pictures.
Each now has its own: Human B colours, its own head gear (brimmed helmet, welding hood, two pilot helmets, hard
hat), its own back and chest gear, and for the carriers slat armour, a dozer blade or bull bar, an exhaust stack,
drums or spare wheels and a snorkel.

- Scripts: `tools/art/g12_cnb_models.gd`, `tools/art/g12_cnb.gd`. Output: `assets/art/g12_cnb/`.
- Sheets: `contact/cnb_soldiers_1.png`, `cnb_soldiers_2.png`, `cnb_apcs.png`.

## 5c Own equipment for definitions that shared an outline (46 definitions)

43 definitions drew the same outline as a sibling (same hull, different paint). Each now carries equipment that
says what it does, added to its existing sheet in every facing and every frame: 32 vehicles, aircraft, squads and
buildings get a fitting (mast, launcher, drum, crane, dish and so on); 14 Shadow Coalition soldiers get gear drawn
on the figure (pack, radio, tube, medical bag, goggles).

- Scripts: `tools/art/g12_fit_models.gd` (the fittings), `g12_fit_figures.gd` (soldier gear), `g12_fit.gd`.
  Output: `assets/art/g12_fit/`.
- Sheets: `contact/fit_1.png` to `fit_8.png`, before on the left, now on the right.
- Some older sprites are drawn smaller than true scale, so their fittings are scaled to match (table `SCALE`).
- The strike drone is too small to give up team-colour area; its fitting takes the team colour instead.

## 5d Wrecks and icons (84 wrecks, 16 icons)

40 definitions left no wreck and 44 shared another unit's wreck. Each now has a wreck made from its own picture:
the hull sagged, burnt, holed, with a scorch mark under it. 16 definitions that had no command icon have one.

- Script: `tools/art/g12_wrecks.gd`. Output: `assets/art/g12_wrecks/`.
- Sheets: `contact/wrecks_1.png`, `wrecks_2.png`.
- Standing figures (Glass Stalker, Mimic, Prototype Walker) burn where they stand; they do not fall over.

## Audit after 5b to 5d (`tools/art/g12_art_audit.gd`, 574 definitions)

| Count | Before slice 5 | Now |
|---|---|---|
| Definitions sharing a picture | 55 groups | 1 group: Drone and the retired Mimic Drone, which is meant to look like it |
| Definitions sharing an outline | 44 | 0 |
| Definitions with no wreck | 41 | 0 |
| Definitions sharing a wreck picture | many | 0 |
| Definitions with no icon | 37 | 0 |

Left: 3 groups (7 definitions) whose wrecks have the same outline though not the same picture, and one pair of
icons that match (the Drone and the Mimic Drone again).

## 6 Richer animation

Almost every unit already had the movement set from G6.1: running-gear phases, recoil and a damaged look for
ground vehicles; banking for aircraft and ships; a six-frame gait for walkers; walk, run, crouch, prone, crawl,
reload, throw and three death frames for soldiers. 24 vehicles did not: the Shadow Coalition's vehicles, boats and
aircraft, and Human A's maintenance drone. They have it now.

| Class | Frames added | Units |
|---|---|---|
| Wheeled and tracked | two running-gear phases, recoil, damaged | 13 |
| Legged carrier (Exo Mule) | recoil, damaged | 1 |
| Boats and the mini submarine | bank left, bank right, recoil, damaged | 4 |
| Aircraft | bank left, bank right, damaged | 6 |
| Maintenance drone | six gait frames, recoil, damaged | 1 |

- Script: `tools/art/g12_anim.gd`. Output: `assets/art/g12_anim/`. Sheets: `contact/anim_1.png` onward.
- The running-gear phases touch only the lowest quarter of the vehicle. The older pass lightened every dark pixel
  in the lower half, which striped these dark hulls.
- The Shadow Coalition sheets keep four facing rows. The view's packer learned to handle a four-row sheet
  (`presentation/view/batch_art.gd`, `pack_layout` and `split_image`).
- Check: `tests/test_anim12.gd` lists the frames each class must have and tests every unit in the game against
  its class.

Not done in slice 6:

- Suspension travel and rotor speed changes as separate frames. The game already tilts and bobs vehicles and
  spins rotors in the view; no new frames were drawn for them.
- Shadow Coalition soldiers keep their own G10 frame set (walk, run, hit, three death frames, goggles up and
  down). They have no crouch, prone or reload frames.
- Not watched in a running match.
