# REBUILD12 lane `rb_inf`: the 14 Shadow Coalition foot soldiers as jointed figures

Model file: `tools/art/g12_rb_inf.gd` (`UNITS`, `kit(id)`, `pose(kit, frame)`, `draw(cv, id, k, frame, o, opt)`).
Group `g12_fit`, section `infantry`, cell 80 x 64, pivot (40, 54), 58 frames, **eight facing rows** (owner decision
`fact rb.rows8`; row k is drawn at yaw k * PI / 4, as `g12_roster_models_inf.gd::draw`).
Scratch build (agent `rb_inf2`): `.plan/s12/tmp/rb_inf2/out` (`g12_rb_run.gd`, 14 ids). Helpers in the same folder:
`measure.py` (idle box new / old per row, frames touching the cell edge), `view.py` (crop frames x rows, 1x or @2x).

## The figure

One jointed figure for every frame: hip, knee and ankle solved by two-bone IK to where the feet are put (boot with
pitch for heel strike and toe-off), shoulder, elbow and wrist solved to where the hands are put, plus pelvis height,
forward lean, sideways weight shift (sway), shoulder yaw, breath and head turn. Body proportions, tube radii, shading
ramps are the ones of `g12_roster_models_inf.gd`.

**Size: one constant, `FIG_K` at the top of the file** (the 1x scale against the true-scale rig; `opt.hk` multiplies
it). Owner decision 2026-12-04: all Shadow Coalition soldiers at true scale, `FIG_K := 1.0` (hip 7.4 units, about 18 to
22 px tall, the size of every other faction's soldiers). Every unit's `scale_note` says so. `FIG_K := 2.65` would draw
them at the old ~56 px size (tried and measured: idle box 0.87..1.10 x 0.98..1.08 of the old picture for `x_pmc_rifle`).

**Detail.** Shapes (limbs, carrier, pouches, pack, helmet, weapon parts) are shaded tubes at every size. Single-pixel
detail is drawn only where a rig unit is more than 1 px (`_fl`, `_fp`, `_fr` with the detail level `FIG_K * hk`), so
at true scale the 1x sheet keeps clean shapes and the @2x sheet (hk 2, drawn again at twice the pixels, not upscaled)
carries: balaclava eye slot with eyes (bare faces: brows, eyes, mouth), helmet rails, chin strap, crown patch, headset
cups and boom mic, carrier shoulder straps, cummerbund edge, admin pouch, three magazine pouches with flaps, snaps and
magazine tops, MOLLE rows, battle belt with buckle and hip pouches, cargo pockets and flaps, knee pads with straps,
bloused trousers, boot soles, laces and tread, glove gauntlets, knuckles, cuffs, sleeve seams, shoulder pockets; rifle
stock and butt pad, receiver, pistol grip and trigger guard, curved magazine with base plate, handguard rail slots,
front sight, muzzle device and bore, optic with mount and lens glint, ejection port, sling (marksman: long scope with
bells and folded bipod; Ghost: suppressor); pistol slide light and serrations; RPG heat guard, both grips, optic,
venturi, warhead tip. NVG up on the mount in normal frames, down over the eyes with green lenses in `*_nvg_down`.

**Bodies on the ground** (`die_1`, `die_2`, `crawl_*`, any frame with tilt > 0.3) are drawn once off-cell, measured, and
moved so they stay inside the cell with room for the pipeline's auto-fit shift (`FIT_MX`, `FIT_MY`); before this the
lying bodies were cut at the cell bottom on rows 0, 1, 4, 5, 6.

| Frames | Pose |
|---|---|
| `idle` | rest stance, feet apart one slightly ahead, weapon at the low ready (pistol men: hands free, pistol holstered) |
| `idle_0`, `idle_1` | breath in (chest and shoulders up, weight to the left foot, muzzle up a touch); weight shift to one leg, head scanning, muzzle sagging (`pose12`) |
| `walk_0..5` (`walk_a` = walk_0, `walk_b` = walk_3) | contact, down, passing, up: planted foot slides back WALK_D / 3 per frame against the hip, pelvis bob, counter-swing (`pose12`) |
| `run_0..5` | contact, mid-stance, push-off, flight, knee drive, reach; weapon at port arms (`pose12`) |
| `fire` | shouldered, cheek weld, muzzle on the line, muzzle flash (pistol: two-handed isosceles at arm's length) |
| `fire_s` | recoil: shoulder driven back, muzzle climbing, brass ejected, no flash |
| `reload_0/1` | magazine out of the well into the off hand with the muzzle up; fresh magazine seated with the palm (pistol: same at the chest) |
| `throw_0/1` | wind-up with the grenade cocked behind the head, follow-through over the front leg, grenade in flight (`pose12`) |
| `crawl_0/1` | low crawl, opposite elbow and knee (`pose12`) |
| `hit` | thrown back off the front foot, head snapped back, right hand at the wound, left arm flung out |
| `die_0/1/2` | knees buckling with the weapon slipping; on the knees falling forward, weapon on the ground; face down, arms out, weapon beside him |
| `*_nvg_down` | the same 29 poses with the goggles flipped down over the eyes (green lenses) |

Team colour: the armband on both upper arms (team mask), as on every other soldier. The chest bands of the old
pictures (red, blue, yellow-black) are kept as each soldier's own diagonal band, not team colour.

## Per soldier

| Soldier | Weapon (game data) | Kit kept from the old picture | References |
|---|---|---|---|
| `x_ambush_cell` Ambush Cell | carbine | leaf cape: foliage clumps over back, shoulders and hood | ghillie / veil, NVG |
| `x_anchor_tech` Anchor Tech | pistol | frame pack with folded tripod legs below and sensor head above, blue-white band | manpack antenna, NVG |
| `x_broker` Broker | pistol | brimmed hat, brown case in the left hand (set down to fire, reload, throw, crawl, die) | PMC plain clothes |
| `x_cell_at` Cell AT | RPG (`at_rocket`) + carbine | RPG-7 slung on the back with warhead; shouldered to fire (back-blast, rocket leaving), muzzle-loaded on reload; red band | RPG-7 |
| `x_cell_sapper` Cell Sapper | pistol | entrenching tool on the pack, satchel at the left hip, yellow-black band | |
| `x_death_assault` Death Assault | carbine | folded ballistic shield slung on the back, shoulder armour, red band | PMC kit |
| `x_ghost_infiltrator` Ghost Infiltrator | suppressed carbine | hood, rope coil and grapnel on the back, blue band | |
| `x_pmc_assault` PMC Assault | carbine | breaching ram on the pack, shoulder armour, red-orange band | PMC kit |
| `x_pmc_rifle` PMC Rifle | rifle | ball cap with headset, tan rucksack with bedroll | PMC kit |
| `x_pmc_sniper` PMC Sniper | scoped rifle with bipod | sniper veil with fringe, rifle case on the back | ghillie / veil |
| `x_shadow_decoy` Shadow Decoy | carbine | two packed decoy inflatables on the back | |
| `x_shadow_pathfinder` Shadow Pathfinder | carbine | beacon pole with light and marker flags | |
| `x_shadow_signal` Shadow Signal | pistol | manpack radio, dish on a short mast, whip antenna, blue band | manpack radio / SATCOM |
| `x_sleeper_cell` Sleeper Cell | pistol | flat cap, long coat to the knee | |

Sources (web search results only; no page was fetched, so these are leads, not read references):
flip-up NVG mounts US5471678 / US6457179 (patents.google.com); RPG-7 (en.wikipedia.org/wiki/RPG-7,
thearmorylife.com/rpg-7); ghillie suit and sniper veil (en.wikipedia.org/wiki/Ghillie_suit, rothco.com sniper veil);
private contractors (brookings.edu "warriors for hire in Iraq", loadoutroom.com contractor loadout); manpack radio and
antennas (army.mil articles 159751 and 140589, strategypage.com satcom in a backpack). Motion: the standard walk / run
key poses (R. Williams), recalled, not looked up.

## What differs from the old picture

- **Size.** Owner decision 2026-12-04: true scale. The old Shadow pictures stood 53 to 60 px tall (idle box incl.
  shadow); the rebuild's idle box is 0.34..0.42 of that in height and 0.27..0.54 in width (per row, `measure.py`), so in
  game they are about a third of their old size, the same as every other soldier. Feet on the old ground line (bottom
  within 0 px of the old picture's on every row) and centred on the old centre (within 4 px; `x_broker` row 2 is 4 px
  off). `FIG_K` changes it in one place.
- Eight facing rows instead of four.
- A real figure in every frame instead of the old picture's parts moved by affine maps.

## Still weak

- At true scale the 1x figures tell apart mostly by silhouette (back gear: RPG, dish, beacon pole, tripod, shield, ram,
  balloons, rope, leaf cape, rucksack; hats) and the chest band colour; the pistol men (`x_anchor_tech`,
  `x_cell_sapper`, `x_shadow_signal`) differ only by back gear and band.
- The marksman rifle and the carbines are dark on a near-black figure; at 1x the weapon reads only by its outline and
  the flash. In the old-beside-new strip the shouldered RPG, back-blast and warhead read clearly.
- `die_2` and `crawl` seen end-on (rows facing straight up or down the screen) foreshorten into an upright shape.
- Only `x_cell_at` (whole strip, rows 1/3/5/7) and the @2x idle / fire / reload / NVG frames of `x_cell_at`,
  `x_pmc_sniper`, `x_shadow_signal` were looked at by `rb_inf2`; the other 11 were checked by numbers only
  (`measure.py`: size, ground line, centre, no frame touching the cell edge).
- The old pictures' palette is almost black; the figures keep it, so limbs read by their shading ramp only.
- No web page was opened for the references (search results only); the gear is drawn from general knowledge.

## Check lines (scratch build `.plan/s12/tmp/rb_inf2/out`, agent `rb_inf2`, 2026-12-05)

```
RB_RUN ids=14 ok=14 fail=0
anim12_check --group=g12_fit --dir=.plan/s12/tmp/rb_inf2/out/g12_fit --infantry
  ANIM12_CHECK_INF group=g12_fit units=14 ok=14 skip=0 fail=0
anim12_check --group=g12_fit --dir=.plan/s12/tmp/rb_inf2/out/g12_fit --hd
  HD12_CHECK group=g12_fit units=14 ok=14 skip=0 upscaled=0 fail=0
measure.py: edge=0 for all 14 (no frame of any row touches the cell edge)
```
Size failures: none reported; every unit carries the true-scale `scale_note` (owner decision), which the check honours.

# Follow-up lane `rb_inf3`: the other 26 Shadow soldiers (art group `g10_coalition`) at true scale

Owner decision 2026-12-04, "all the shadow soldiers need to be brought down to true scale": the 26 soldiers that
were 56 px pictures in `g10_coalition` are now drawn by the same jointed figure in `tools/art/g12_rb_inf.gd`, so all
40 Shadow soldiers are one size (`FIG_K` stays 1.0, every entry carries the true-scale `scale_note`). The pipeline
(`g12_rb.gd`, lane `rb_core2`, fact `rb.api2`) writes them into group `g12_fit` with `rebuilt12.base =
g10_coalition`: the 20 old columns in order, the ANIM12 columns and their `_nvg_down`, 8 rows, real `@2x`.

## What the old pictures were

Every old `g10_coalition` soldier is the same black Cell / Death body with a few pixels of mark on it
(`tools/art/g10_coalition.gd::_mark_cell`): a red cross (medics), a cyan bar on the head (hacker, EW), a gold chip
(officer, Ghost set), a bone stripe (recon), and for the Ghost set rank and Mk marks and, for the aces, a red scar
and a gold numeral. The Ghost "camouflage states" were plain crops of pose columns (rest = idle, walk = walk_a,
sprint = run_0, fire, hit, battery = idle, shield = idle), with a petal mark only on the Warden's shield state.
The rebuild keeps each of those marks and adds real gear, so the soldiers differ by silhouette as well.

## The exo-suit (Death / Ghost regiment: 17 Ghost ids, `x_death_strike`, `x_death_recon`, `x_anchor_medic`, `x_shadow_ew`)

Researched against powered-armour prototypes: SOCOM TALOS (hard armour over about 60% of the body, a powered
lower-body exoskeleton with a motorised actuator at each leg, weight carried to the waist belt) and the HULC
load-carrying exoskeleton (struts outside the legs, hip and knee actuators, a load frame at the back). Drawn as:
hard thigh plates and shin greaves, an exoskeleton strut down the outside of each leg with hip and knee actuator
hubs (status light at 2x), shoulder armour, a power pack on a spine strut to the hip belt (cooling fins at 2x,
green status light, red in the battery state), a sealed helmet with chin guard and dark face shield with a visor
glow, and a four-tube panoramic NVG (GPNVG-18 type) up on the brow mount or down over the shield with four green
tubes in the `_nvg_down` frames, battery pack on the back of the helmet. The weapon carries a green aiming laser
on the rail; the beam shows while aiming (`fire`, `fire_s`).

| Soldier | Weapon | Told apart by |
|---|---|---|
| `x_death_strike` Death Strike | rifle | the plain template suit, no marks |
| `x_death_recon` Death Recon | suppressed carbine | lighter suit, red visor, sensor block on the helmet, bone waist band |
| `x_anchor_medic` Anchor Medic | pistol | M-9 style aid bag on the back (cross on the flap), medic cross on the chest |
| `x_shadow_ew` Shadow EW | carbine | manpack jammer: four antennas (one wide blade) with cyan tips, transmit light; bone trim |
| `x_ghost_base` | rifle | gold chip, grey collar line |
| `x_ghost_judge` | carbine | antenna crown with cyan tips, cyan visor, cyan bracer on the left forearm |
| `x_ghost_warden` | rifle | heavy banded greaves, heavier build, folded shield petals either side of the pack (fanned out round him in the shield state) |
| `x_ghost_shade` | marksman rifle | long cloak panels from the shoulders, no shoulder armour, lighter build |
| `x_ghost_sergeant` | carbine | command mast with cross-arm and gold tip, cyan mesh nodes on both shoulders |
| `x_ghost_mk1` | rifle | scavenged: olive plates, open tan battery cells on the pack, bone rivet row, amber visor |
| `x_ghost_mk2` | rifle | factory-smooth dark plates, one bone trim |
| `x_ghost_mk3` | rifle | two hardpoint arms with bone pods off the pack, cyan lace at the collar, cyan visor |
| `x_ghost_ace_01..09` | rifle / carbine / marksman (n mod 3) | red heraldry scar across the chest, gold numeral (n pips at 2x), crest none / fin / horns (by n / 3), visor green / amber / red, suppressor on the even aces |

Camouflage `states` (drawn new; `opt.state`, 1x and 2x, 8 rows), function `_camo`: **rest / walk / sprint** active
camouflage: the figure half see-through (alpha 0.5 / 0.6 / 0.78) with a refracted cool grey-green tint, diagonal
shimmer bands and a bright refraction edge, the ground shadow faded; sprint leaves an after-image behind him.
**fire / hit**: camouflage drops, a flare round the outline (pale green on fire with the laser and muzzle flash;
white with a crackle across the suit on hit). **battery**: low-battery flicker, scan bands where the camouflage
drops in and out, red battery light on the pack. **shield**: a two-pixel green glow field round the figure (Warden:
the shield petals fanned out). No purple anywhere.

## The other five

| Soldier | Weapon (game data) | Gear |
|---|---|---|
| `x_cell_rifle` Cell Rifle | rifle | the plain cell rifleman: helmet with NVG, plate carrier, small pack, full-length rifle |
| `x_cell_medic` Cell Medic | pistol | M-9 style aid bag with drag handle and cross on the flap, medic cross on the chest |
| `x_backdoor_hacker` Backdoor Hacker | pistol | hood with headset, tablet on the left forearm with a lit screen, slim pack with a stub antenna (cyan tip) |
| `x_officer` Cell Officer | carbine | patrol cap with gold pip, radio pack with a tall whip antenna and handset cord, gold chip |
| `x_pmc_ew` PMC EW | carbine | ball cap with headset, tan webbing, manpack jammer with blade and whip antennas (pale tips) |

## Weapons on all 40 (owner note: dark guns barely showed at 1x)

Every rifle, carbine and marksman rifle now has a lit top edge (`RIM`, grey 118/124/132) from the stock to the
muzzle at every size, and the magazine base catches the light; the pistol slide top uses the same colour; the RPG
tube has a pale olive top edge. This changes the first 14 as well; they were rebuilt and checked again (below).

## References (rb_inf3; web search results only, no page fetched)

TALOS: en.wikipedia.org/wiki/TALOS_(uniform), army.mil/article/125325, taskandpurpose.com (SOCOM Iron Man suit
subsystems); HULC: description in the same search; GPNVG-18 and mounts: wilcoxind.com GSGM, armsunlimited.com
GPNVG-18; manpack jammers: en.wikipedia.org/wiki/Thor_III, ukdefencejournal.org.uk (Thales Storm 2), defensenews.com
(CACI TLS-BCT Manpack, 2023-12-04); medic aid bag: tactical-medicine.com (inventory of the combat medic's aid bag),
rescue-essentials.com (M-9 assault medical backpack). Green aiming laser: from the old picture and general knowledge.

## What differs from the old picture (the 26)

- **Size**: true scale, about a third of the old 56 px figure, same ground line and centre (the pipeline's auto-fit,
  `off` (2..3, 4) px). Eight facing rows instead of four.
- **Kit**: the old pictures were one black body with pixel marks; now each has its own gear (table above), the
  Ghost regiment wears a visible exo-suit, and the marks sit where they belong (cross on the chest and bag, scar on
  the plate, chip on the belt, nodes on the shoulders).
- **Camouflage states**: drawn as camouflage looks, not crops of the pose columns.
- **Weapons**: lit top edge on every gun (all 40).

## Looked at (rb_inf3)

Old beside new, row 1 old / row 2 new 1x / row 2 new @2x, `idle` and `fire`, for `x_cell_medic`, `x_officer`,
`x_pmc_ew`, `x_ghost_warden`, `x_ghost_ace_04` (`.plan/s12/tmp/rb_inf3/cmp5.png`, script `cmp.py`); camouflage
state sheets @2x rows 2 and 5 for `x_ghost_warden` (rest, shield) and `x_ghost_mk3` (rest, walk, sprint, fire, hit,
battery) (`states.png`). Fixed after looking: the battery flicker was too faint (camouflage bands at alpha 0.45),
now 0.3. The other 21 were checked by the numbers only.

## Still weak (rb_inf3)

- At 1x a true-scale figure is about 18 px: the Ghost ranks and aces tell apart mainly by back gear (mast, petals,
  cloak, hardpoint arms, open cells, jammer, aid bag), helmet crest and visor colour; the chest marks (scar,
  numeral, rivets, trim) are one or two pixels and the ace numeral is a single gold pip at 1x (n pips at @2x).
  Aces that share a crest and weapon differ only by visor colour and suppressor.
- `x_death_strike`, `x_ghost_base` and `x_ghost_mk2` differ only by small marks (chip, collar line, bone trim) and
  plate shade, as the old ones did.
- The exo strut sits one pixel outside the leg at 1x; the actuators read only at @2x.
- Walk and rest camouflage look alike (alpha 0.5 vs 0.6, shimmer phase); the sprint after-image is faint.
- The Warden's fanned shield petals are drawn at the pack's depth, so from the front they hide behind him.
- No web page was opened (search results only); the green laser and the hacker / officer kit are from general
  knowledge.

## Check lines (rb_inf3, 2026-12-05)

```
g12_rb_run.gd 26 ids -> .plan/s12/tmp/rb_inf3/out:   RB_RUN ids=26 ok=26 fail=0   (Ghost ids: states=7)
anim12_check --group=g10_coalition --dir=.plan/s12/tmp/rb_inf3/out/g12_fit --infantry
  ANIM12_CHECK_INF group=g10_coalition units=26 ok=26 skip=0 fail=0
anim12_check --group=g10_coalition --dir=.plan/s12/tmp/rb_inf3/out/g12_fit --hd
  HD12_CHECK group=g10_coalition units=26 ok=26 skip=0 upscaled=0 fail=0
g12_rb_run.gd 14 ids (weapon rim) -> .plan/s12/tmp/rb_inf3/out14:   RB_RUN ids=14 ok=14 fail=0
anim12_check --group=g12_fit --dir=.plan/s12/tmp/rb_inf3/out14/g12_fit --infantry
  ANIM12_CHECK_INF group=g12_fit units=14 ok=14 skip=0 fail=0
anim12_check --group=g12_fit --dir=.plan/s12/tmp/rb_inf3/out14/g12_fit --hd
  HD12_CHECK group=g12_fit units=14 ok=14 skip=0 upscaled=0 fail=0
```
The camouflage `states` sheets are not tested by `anim12_check` (fact `rb.api2`); they were looked at only.
