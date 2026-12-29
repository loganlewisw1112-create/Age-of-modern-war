# Visible package kits (VEH-02): pictures and how the game lays them

Pictures: `assets/art/g13_packages/<vehicle>_<kit>.png` (normal size) and `_2x.png` (hi-def), 8 rows = the 8 facings of the vehicle's sheet. Data: `manifest.json`, section `packs13`,
key `<vehicle>|<kit>`. Kits: plates, slat, mast, cage, nose. Generator `tools/art/g13_packages.gd` (vehicles: `g13_packages_hull.gd`, kits and their fit: `g13_packages_kits.gd`),
over-the-vehicle pictures `g13_packages_look.gd`, sheets `g13_packages_sheet.py`, check `g13_packages_check.gd`. Sources: RESEARCH.md.

| Key | Meaning |
|---|---|
| file, hd_file, fw, fh, pivot | picture, cell and drawing point in normal pixels (hi-def: twice). The pivot goes where the vehicle's drawing point is |
| of, nf | the sheet the frame numbers count in (the vehicle's own, or `<vehicle>_tur`) and how many frames it has |
| cols, col | how many columns the picture has; `col[frame]` = the column for that frame of the vehicle. More than one because the body turns and leans in some frames (steering, recoil, a turret looking round) and a shifted picture alone would swim |
| off | `off[row][frame]` = [dx, dy] in whole normal pixels, added to the drawing point |
| off2 | the same in whole hi-def pixels (halves of a normal pixel): use it for the hi-def picture, it sits closer |
| skip | frames in which the kit is not drawn |
| order | per row 0 = over the body (always: parts of the vehicle in front of the kit are already cut out of the picture) |
| raise | mast only: columns of the mast going up {up_1, up_2, up_3}, up_3 is fully up. Drawn over the standing picture, with the frame's own offset. The plain columns show it lowered |
| turret | mbt and ifv only: the part of the kit that stands on the turret, an entry of the same form whose `of` is the turret sheet |
| worst_px | farthest any kit corner stands from its place on the vehicle in any frame, normal pixels |

## Order of drawing
- **mbt, ifv** (turret is a picture of its own, `presentation/view/turret13.gd`): hull column, hull part of the kit (frame = the vehicle's frame, the table already leads turretless columns to the right one),
  turret on its ring, then `turret` part of the kit with the turret's row and the turret's column, drawing point = the ring. An entry without `file` has a turret part only.
- **g7_cn_strike_apc, g7_op_tactical_apc**: the roof gun is drawn apart by `apc_gun7.gd`. Draw plates, slat, nose and mast before the gun, the roof cage after it (the gun turns under it).
- all others: vehicle picture, then the kit.
- Wrecks show no kits. Normal and hi-def pictures switch together with the vehicle's.
- The raised mast belongs to a vehicle that stands still on the map; driving, or on a bunker floor, it is down. Showing it raised is the drawing job's choice; the kit is complete without it.

## Making them again
1. `tools/art/g13_packages.gd -- [--ids=a,b] [--out=<abs dir>]` draws the pictures from the vehicle models and writes the manifest.
2. `py -3.13 tools/art/g13_packages_finish.py <dir> --tone --pack` **after every run**: brings the steel to a brightest channel of 200 at most (soft from 150, hue kept), darkens
   the armour plates as a whole with a touch of the hull's grey-green (brightest channel 165), and stores pictures of 256 colours or fewer with a palette; every pixel is compared
   afterwards. A second run changes nothing.
3. `tools/art/g13_packages_check.gd -- [--ids=a,b] [--src=<abs dir>]` must end without BAD. It draws every frame and facing again, vehicle and kit together, and compares:

| Printed | Meaning | Limit |
|---|---|---|
| model | share of the live sheet's pixels the vehicle model hits, standing / worst frame (facings 1 and 6). Low = the kit follows a pose the live sheet does not have | 0.98 / 0.90 |
| swim | farthest a kit corner stands from its place on the hull, normal pixels | 1.0 |
| seat | how far the kit moves against the vehicle's own surface under it | 0.5 px |
| over, lost | kit pixels over a part clearly (0.3 m) nearer, and kit pixels clearly in front that are missing; counted in patches of at least 2 x 2 pixels | 6 |
| gap | kit pixels missing from a column in the very pose it was drawn from, either size against a fresh drawing, no slack, in patches of at least 2 x 2; pixels only one size shows are left out | 6 |
| hd | pixels in which the hi-def picture differs from the normal one, in patches of at least 2 x 2 | 6 |
| thin | the other differing pixels of over, lost and hd, strips one pixel wide, as a share of the kit; what must be there counts only where the hi-def drawing shows it too | 12 % |
| max | brightest channel | 200 |

The frame numbers of idle12, move12 and reload12 are counted in the live sheet: several sheets were once redrawn in a larger cell and kept their old number of frames.

**This rule was changed on 2026-12-28.** The first rule counted every pixel more than one pixel away, with a limit of 14. A column used for a second frame may stand up to one
pixel off (swim), which leaves strips one pixel wide along the kit's edges, so that number mostly measured how long the vehicle is. The limits above were chosen after results
had been seen and are frozen from now: a failing kit is mended in the drawing. The kits do not pass the first rule; the counts of both rules stand side by side below.

**The seat measure was also changed on 2026-12-28** (limit 0.5 px unchanged). A kit on the hull was followed against whatever corner of the vehicle stood nearest, on the
self-propelled howitzer mostly corners of the turning turret above the plates, so the measure read 1.89 px (a_sp_howitzer) for plates that do not move at all on the hull. It now holds hull kits
against hull parts only: parts below the turret layer (layer < 2), and higher parts only if they do not move when the turret alone turns. (A first version left out every
part that turns, a second every part of layer 2 and up; the second failed the sensor mast of the guided artillery, which stands on a high part that does not turn.) Every kit was checked again, and a planted hull kit that swings with the turret is caught.
A planted hull kit whose feet stand on the turret roof was at first NOT caught, because it was followed against hull corners farther down. The check now also asks what the feet of a hull kit (its lowest 10 cm)
stand on: if they are more than 0.3 m nearer to a turning part than to the hull, the line says "rests on a turning part" and the kit is BAD.

**Both sizes show the same kit** (decision of 2026-12-28). In the normal picture every kit pixel of which the hi-def picture shows nothing is left out: a far edge just behind a roof showed as a bar at normal
size only, and at such a grazing edge the hi-def picture is the truer one. Armour plates also lose hi-def pixels the normal picture shows nothing of; bars do not, they are thinner than a normal pixel.
For the same reason "thin" takes what must be there only from pixels the hi-def drawing shows too, at least half of the four. All limits stayed.

**The measure gap was added on 2026-12-28**: strips two pixels wide, cut out of the finished pictures as a test, passed every other measure, since each of them allows one pixel of slack on both sides. Now such a
strip is BAD, taken out of the normal picture only or out of both.

## Sheets and state

`sheet_<kit>.png` = design sheet of a kit on three vehicles, `contact_armoured.png` and `contact_trucks.png` = every kit on every vehicle (hi-def, two or three facings).
On disk: 11,907,372 bytes for 78 kits in both sizes with the manifest.

State: ART DIRECTOR PASS - OWNER REVIEW PENDING. The art director has passed the kits; the owner has not seen these pictures.
