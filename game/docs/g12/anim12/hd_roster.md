# HD12 lane hd_roster: hi-def sheets for art group g12_roster

Owner: agent `hd_roster`, G12 slice 12, second wave. Contract: `docs/g12/HD12_CONTRACT.md`.
Generator: `tools/art/g12_roster.gd` (section "HD12"). Models: `tools/art/g12_roster_models_veh.gd` (section "HD12",
`hd_detail`) and `tools/art/g12_roster_models_inf.gd` (`HDK` scaling and the "HD12" section).

## Result

- **Hi-def check:** `HD12_CHECK group=g12_roster units=31 ok=31 skip=0 upscaled=0 fail=0`.
- **ANIM12 checks still pass:** `ANIM12_CHECK group=g12_roster units=18 ok=18 skip=0 unarmed=7 fail=0` and
  `ANIM12_CHECK_INF group=g12_roster units=13 ok=13 skip=0 fail=0`.
- **Units:** all 31 (18 vehicles, mechs, robots and aircraft, and 13 foot soldiers). None are upscaled or skipped.
- **Files:** 62 new PNGs (`units/<id>@2x.png` and `units/<id>@2x_mask.png`), 24.6 MB in total. The manifest gains an
  `hd` entry per unit (`{"k": 2, "file", "mask"}`). Nothing else in an entry changes.
- **Other files:** the 1,972 PNGs that were in `assets/art/g12_roster/` before this lane still have the same md5.
  This covers the normal sheets, masks, wrecks, icons, buildings and shadows. A run with the hi-def pass turned off
  (`--hd_only=__none__`) writes a manifest byte-identical to the one before the lane.
- **Run time:** a full regenerate takes about 4.5 minutes. It took about 2 minutes before this lane.

## How the sheets are made

**Same frames.** A sheet has the same frames in the same order and the same 8 facing rows. The cell is
`2 fw x 2 fh` and the pivot is doubled. The normal pass is not changed: the hi-def sheets are drawn after every normal
sheet is final.

### Vehicles, mechs, robots and aircraft (18)

- **Drawn from the model:** the base columns and every ANIM12 frame. They use the same draw callables and poses as the
  normal frames. The model is built, given its hi-def detail in its own metres, then placed at twice the size about
  the ground point (`_hfn`, `CM._place`). When `HDK == 1` the callable is exactly the old one.
- **Derived in image space:** these are made again from the hi-def cells by the operations `G7Anim` uses, with every
  pixel length doubled:
  - the walker cycle `walk_0..5` (ANIMA61 rig, with its pixel bob doubled)
  - `recoil` (the shift is doubled)
  - `damaged` (the scorch grain and hatch are doubled)
  - `bank_l` / `bank_r`
  - `burner` (the flame length and width are doubled)
- **Origin of the derived-frame code:** it is a copy of the `g12_catalog.gd` HD12 code, so this group does not
  depend on another lane's file.
- **Tone band:** the renderer darkens faces between 0.05 and 0.95 m up. A face that moves in or out of that band when
  the model is doubled keeps the tone it has on the normal sheet.
- **Outline:** the selection outline is sized in pixels, so it is two passes (2 px) at hi-def. That is the same width
  in the world. Without this the two smallest units missed the overlap gate (decoy flare 0.77, Killswitch 0.82).

### Foot soldiers (13)

- **Drawn at twice the scale:** every frame is drawn again by the soldier's rig with `RI.HDK = 2`. This covers the
  old FIG frames and the ANIM12 jointed figure. The rig scale is `C.FIG_S * 2` and the foot point is `O * 2`.
- **Pixel-sized things are doubled:** gear tube radii, muzzle flash and its streak, the coil bolt, the plasma
  bolt and steam, the jammer arcs, magazines, cells, shells, grenades, and the Bulwark shield spans. Single points,
  such as brass, lamps, team marks and boosters, become 2x2 blocks.
- **Line width:** 1 px lines (aerials, leads, cables, dog legs) stay 1 px, so they come out finer.
- **Order of operations:** the light pass (`_hd_relief`) runs on every frame, then the doubled outline.

## Detail added

### Vehicles

`hd_detail` adds the following:

- **Panel seams** across each plate at the unit's seam pitch, plus one along wide plates.
- **Plate edges, by plating style:**
  - Riveted armour on the CG ground vehicles has bolt rows round every plate, a lit bolt head on alternate bolts,
    and a lit edge on decks.
  - Machine plate on the mechs and robots has a lit lip on the edges toward the light.
  - Aircraft skin has flush panel lines and soft rivet rows.
- **Louvred vents** on some side plates, chosen at random with a fixed seed.
- **Wear:** chipped paint on upper faces, and grime and mud on low faces.
- **Access hatches** on the largest deck of a part, with lit and shadowed edges, a handle and hinges.
- **Glints on optics:** a glint and a lighter pane edge on glazing decals. Lens, lamp and sight points get a second
  pixel so they keep their size, lit when they are glass.
- **Stowage** on the main deck (only where marked in the tables below): a strapped kit box and a pair of jerrycans,
  as solid boxes.

The counts below are for one model build of each unit (one frame). The style is in `HD_STYLE`.

| Unit | Plating, seam pitch | Seams | Bolts / rivets | Lit edges | Vents | Hatches | Glints | Stowage | Wear marks |
|---|---|---|---|---|---|---|---|---|---|
| a_cg_apc Bulwark | riveted, 1.1 m | 86 | 1562 | 7 | 6 | 1 | 3 | yes | 127 |
| a_cg_ghost_runner ISV | riveted, 0.9 m | 29 | 492 | 14 | 7 | 1 | 1 | yes | 57 |
| a_cg_net_ugv | riveted, 0.5 m | 19 | 668 | 3 | 9 | 2 | 1 | - | 38 |
| a_cg_seismic_crawler | riveted, 1.2 m | 22 | 512 | 10 | 7 | 2 | 1 | yes | 69 |
| a_cg_suit_cage_truck | riveted, 1.3 m | 116 | 1670 | 17 | 16 | 3 | 2 | - | 61 |
| a_cg_ward_coach | riveted, 1.1 m | 76 | 1112 | 18 | 8 | 1 | 10 | yes | 108 |
| a_cg_exo_mule | machine, 0.6 m | 24 | - | 48 | 8 | 1 | 1 | yes (load) | 28 |
| a_cg_tracker (dog) | machine, 0.4 m | 4 | - | 24 | 2 | 1 | 0 | - | 2 |
| a_cg_spider_killer | machine, 0.4 m | 16 | - | 28 | 5 | 2 | 0 | - | 13 |
| a_g71_heavy_mech | machine, 0.95 m | 144 | - | 257 | 25 | 6 | 2 | - | 138 |
| a_g71_light_mech | machine, 0.8 m | 12 | - | 104 | 19 | 1 | 1 | - | 30 |
| a_cg_cap_knife | skin, 1.0 m | 32 | 1228 | 15 | 1 | 1 | 1 | - | 19 |
| a_cg_decoy_flare | skin, 0.3 m | 8 | 220 | 1 | 0 | 1 | 0 | - | 7 |
| a_cg_medevac_hook | skin, 1.0 m | 64 | 1482 | 19 | 1 | 3 | 3 | - | 40 |
| a_cg_qrf_vtol | skin, 1.0 m | 95 | 2808 | 25 | 7 | 2 | 2 | - | 75 |
| a_cg_sensor_drone | skin, 0.4 m | 22 | 908 | 5 | 1 | 1 | 2 | - | 12 |
| a_cg_shade_dart | skin, 1.0 m | 98 | 1684 | 12 | 3 | 2 | 2 | - | 65 |
| a_cg_watch_rotor | skin, 1.0 m | 54 | 1866 | 23 | 6 | 1 | 36 | - | 27 |

### Foot soldiers (all 13: Interceptor, Bulwark, Seeker, Ward Prime, Ward Shadow, Recovery, Hound Handler, Seismic Sapper, Killswitch Tech, Night Watch, Coilgunner, Plasma Gunner, Dust Operator)

The figure is about 36 px tall at hi-def, against 18 px on the normal sheet. Every frame gets the doubled rig and
the light pass.

- **Light pass:** a lit rim on the upper left, a shaded lower edge, and a crease under every overhang. Overhangs
  include the helmet brim over the face, the plate over the belt, pouch flaps and the thigh over the knee.
- **Jointed-figure frames:** these are the frames that carry the pose work: idle_1, walk, run, fire_s, fire_c,
  reload, throw and crawl. They also get the following detail, each drawn in its part's own depth slot, so a far
  limb's detail is hidden behind the body like the limb itself:
  - **Legs:** boot sole and heel, lace highlight, boot-top cuff, a lit knee pad, and trouser folds above and below
    the knee.
  - **Arms:** sleeve cuff, a lit elbow pad, the inner elbow fold, glove knuckles and the finger gap round the grip.
  - **Harness:** shoulder straps down to the belt, pouch flap lines with snaps, and a belt buckle.
  - **Head:** a highlight on the helmet shell, the rim seam, and a chin strap on open helmets.
  - **Weapon:** a lit top edge along the receiver and barrel, a dark trigger guard and grip, and the muzzle bore.
- **Old-rig frames:** idle, idle_0, crouch, prone, fire_p, wounded, die_0..2 and act_0/1 get the doubled rig and the
  light pass only. They are drawn by the shared `g7_cn_fig.gd`, which this lane may not edit.

## Strips looked at

- **Check strips:** the HD check wrote `.plan/s12/strips/hd_roster/<id>@2x.png` for all 31 units.
- **Side-by-side crops:** these show the normal cell enlarged above the hi-def cell, and were looked at for:
  - APC idle (a tank-class hull)
  - heavy mech move frames
  - light mech idle, move12 and fire12
  - Interceptor: idle, walk, run, fire, reload, throw and crouch, in two facings
  - Bulwark: walk, run, fire, reload and throw
  - Killswitch: idle, walk, fire, reload and crouch

## Not verified

- **In game:** the hi-def sheets have not been looked at in the running game, at zoom or drawn at half size.
- **Coverage of the visual check:** the other 24 units were checked only by the HD12 check and the downscaled check
  strips. They were not inspected cell by cell.
- **Facings:** only one or two facings per unit were looked at closely.
- **Detail counts:** the counts in the vehicle table are for one model build. Pose frames move parts, so a frame can
  show slightly more or less.
- **Dog and spider glints:** the tracker dog and spider-killer show no glints, because their sensor points are not
  drawn as glass.
- **Thin hand-held gear:** 1 px gear lines (aerials, the Killswitch boom, leads) are thinner in the world at hi-def
  than on the normal sheet.
