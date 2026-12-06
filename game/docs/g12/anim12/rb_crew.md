# REBUILD12 lane `rb_crew`: the five weapon crews of g12_fit

File: `tools/art/g12_rb_crew.gd` (figure mode of `tools/art/g12_rb.gd`, contract `docs/g12/REBUILD12_CONTRACT.md`).
Built by agents `rb_crew` (models, poses) and `rb_crew2` (spacing, fitting, weapon readability, commander references,
checks). Scratch build: `.plan/s12/tmp/rb_crew2/out`; strips `.plan/s12/tmp/rb_crew2/out/strips/<id>.png`.

## What changed for all five

- Jointed men (two-bone IK soldier of `g12_roster_models_inf.gd`), 8 facing rows at `V7.row_yaw(k)`, every frame
  posed; weapons modelled (tripod MG, M2 on M3 tripod, 84 mm recoilless tube, 40 mm break-open launchers), with
  belts, cans, brass, flash, backblast.
- Build: `bulk` lowered from 2.1-2.2 to 1.8-1.9 so the men are as slim as the old 17-18 px soldiers. Height is the
  rig's 18 px standing (9.8 px per metre).
- Spacing: men stand ~14-15 px (1.4 m) apart, and the line between every pair is set off each row's depth axis
  (45 deg rows 0/4, 90 deg rows 3/7, 135 deg rows 2/6, 159 deg rows 1/5), so no pair stacks into one clump in any
  row. Rule written in the file at `SPACING`.
- g12_fit equipment: the pipeline's `fitting: true` lays the equipment OVER every frame, which put the crates and
  rockets on top of men standing in front of them (rows 3 and 7). All five now use `fitting: false` and draw the
  same equipment themselves (same positions, sizes, colours as `FM.fit`, metres x 9.8) as items depth-sorted with
  the men.
- Weapons at normal size: lit top line and dark underside line on the 84 mm tube (lighter tube colour), lit top
  edge and barrel highlight on the MG and the M2 at 1x (before: only at hk 2).

## a_g71_mg_crew
- References: M240 (Wikipedia); FM 3-22.68 Crew-Served Machine Guns; battleorder.org USMC MG section.
- Differs from old: the gun is on a tripod with a belt from an open can; gunner prone behind it, assistant kneeling
  on the feed side lifting the belt, ammunition man with two cans; reload lifts the feed cover and lays a new belt;
  on the move gun, tripod pack and cans are carried by three separate men.
- Weak: at 1x the belt is a few dots; the prone gunner and the gun overlap by design (shoulder in the butt).

## a_hmg_team
- References: M2 Browning (Wikipedia, component weights), FAS M2 fact sheet, FM 3-22.68.
- Differs from old: M2 on the M3 tripod, gunner kneeling at the spade grips, assistant on the belt, spotter with
  binoculars; reload lifts the top cover and pulls the retracting handle; moving: receiver, tripod, barrel + can
  carried by three men; sandbag arc and air sight are now depth-sorted.
- Weak: the receiver box is dark at 1x even with the highlight.

## b_at_rocket_team
- References: Carl Gustaf (Wikipedia), Backblast area (Wikipedia), GlobalSecurity recoilless weapons.
- Differs from old: gunner kneeling with the tube on the right shoulder; loader opens the venturi, slides the round
  in and taps the helmet; backblast cone of gas and dust goes behind the venturi; loader and rifleman stay out of it,
  rifleman now covers to the right front; prone fire has the body angled off the tube axis.
- Weak: the tube is still thin (0.8 px radius) at 1x; the highlight makes it read, not its size.

## b_commander
- References (one search, result summaries only, pages not opened): combatreform.org EIB RTO task
  (AN/PRC-77 / AN/PRC-119 manpack radio), Ranger Handbook RTO duties (issuu), FM 7-92 whip antenna (GlobalSecurity).
  A platoon command team is the leader with an RTO beside him carrying a manpack radio and whip antenna.
- Differs from old: jointed officer with rifle, binoculars (idle_1 glassing), map case, radio pack on his own back
  (squad_size is 1, so no separate RTO figure); pointing pose for `command`; standard and map table depth-sorted.
- Weak: no separate radio operator (the unit is one man); the map board is the table of the fitting, not in hand.

## b_grenadiers
- References: M203, M320 (Wikipedia), FM 3-22.31 40 mm grenade launcher (GlobalSecurity).
- Differs from old: four men with break-open 40 mm launchers, lobbed fire raised ~25 deg, men firing in turn with
  a short flash, puff and the round leaving; reload breaks the barrel down and thumbs a round in; echelon of four
  14 px apart.
- Weak: the 40 mm round in flight is one pixel blob at 1x.

## Third pass (agent `rb_crew3`): recognisable as the old crews

Scratch build `.plan/s12/tmp/rb_crew3/out`; old-above-new crops (idle, fire_s, then idle with the team mask in
magenta, 8 rows) in `.plan/s12/tmp/rb_crew3/c1/<id>.png` (script `.plan/s12/tmp/rb_crew3/crop.py`).

- Faction look, sampled from the old idle frames (8 rows): Human A olive (96,96,64)/(64,64,48)/(48,64,32); Human B
  olive-khaki (80,80,48) with brown webbing (64,48,32); the rebuilt B men were a lighter tan (112,96,64)/(128,112,80)
  and are now `KIT_B` suit (86,82,52), webbing (66,50,32). The commander's coat is darker brown (86,68,48).
- Helmets (`_hat`, drawn over the rig's open helmet): A a domed shell with a visor band across it, B a wide flat
  brim (~6-7 px at 1x) with a shallow dome, the commander a peaked cap. The team colour (mask) is now where the old
  picture has it and about as large: the A visor band, the B brim, the cap band. Before it was only the rig's two
  upper-arm dots (old mask ~200-240 px per 8 idle rows, rebuilt 86-130). The arm dots stay (rig, not this file).
- Spacing (`_spos`, SCREEN LAYOUT): men off the gun stand at fixed screen places in every row, as the old pictures
  do: a back line and one man in front, ~11-13 px apart. Grenadiers: three on the back line, one in front (was a
  14 px echelon that stacked heads in rows 0, 3, 7). AT team and MG crew: two behind, one in front between them.
  HMG: gun and crew moved 5 px back so the muzzle reaches the sandbag arc and the men kneel behind it (assistant
  r -9.6, spotter (-13, 10.5)); off the gun the HMG group stands 7 px further back.
- The pole with a red light: it was the AN/PRC radio whip (red LED tip of the `radio` pack) on the HMG third man and
  on the commander. The old pictures have no radio: HMG has a dark mast with a ring sight (kept), the commander a
  planted flag and a map table (kept), the grenadiers a dark red range stake with a red pennant (the stake's red box
  is now a pennant). Both radio packs are now `small` packs.

## Check lines
Last build (rb_crew3 run1, `.plan/s12/tmp/rb_crew3/out`): `RB_RUN ids=5 ok=5 fail=0`, no RB_EDGE.
- `ANIM12_CHECK_INF group=g12_fit units=5 ok=5 skip=0 fail=0`
- `HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0`

(Note: `--only` with a comma list matched no unit, `units=0`; the lines above are the whole scratch dir, which
holds exactly these five ids.) Team-mask pixels over the 8 idle rows, old / rebuilt: MG crew 196/210, HMG 205/223,
AT 237/279, commander 50/56, grenadiers 226/372.

## Still weak (after rb_crew3; see the fourth pass below for what rb_crew4 changed)
- Gun modes (fire, reload, deployed) still place the men in the crew frame round the weapon: the MG crew in rows 4-5
  and the AT team in rows 3-4 of fire_s still overlap a little. The SCREEN LAYOUT is used off the gun.
- HMG gun moved 5 px back: the baseline `anim61` muzzle points (kept by the pipeline) were not moved with it, so the
  runtime muzzle flash may sit ~5 px ahead of the drawn muzzle in some rows. Not checked in game.
- Commander: the old picture also has team colour on the collar / shoulders; only the cap band (and the rig's arm
  dots) carry it now. The radio is gone, so the R_RTO / R_RH / R_PRC references describe kit no longer drawn.
- Grenadier team colour is larger than the old one (372 vs 226 px): brim plus the rig's arm dots.
- Weapons at 1x: launchers, MG and the 84 mm tube still read (lit top lines); the M2 receiver stays dark.

## Not verified
- Not looked at in the game itself, only in crops of the sheets and the checks. The @2x sheets were not viewed.
- The commander references are search-result summaries; the pages were not opened.

## Fourth pass (agent `rb_crew4`): placement round the weapons, HMG muzzle, team colour, M2 at 1x

Scratch build `.plan/s12/tmp/rb_crew4/out`; old-above-new strips (idle, fire_s, 8 rows) in
`.plan/s12/tmp/rb_crew4/cmp/cmp_<id>.png`; overlap probe `.plan/s12/tmp/rb_crew4/probe.gd`, final log
`.plan/s12/tmp/rb_crew4/probe_final.log`.

What changed (only `tools/art/g12_rb_crew.gd`):
- PLACEMENT RULE (`_declutter`, used for every frame through the new `scene()`): the men who work a weapon have a
  nominal place and a short list of nearby places (`cands`). For each facing row every free man is drawn alone at 1x
  and takes the first place whose box does not cut an already placed man's box by more than 2 px in both axes, is
  not inside the g12_fit equipment (crates, sandbag arc, stakes), and (third man) does not cut the weapon's box.
  Hands set by `_hand` are re-solved after the move. Decisions are cached per id/frame/row/alive, so 1x and 2x agree.
- MG / HMG assistant gunner now feeds from an open ammunition can beside him (can, hands and belt start move with
  him; the belt to the feed tray runs longer) instead of reaching across the gunner. Deploy: assistant kneels at
  the front of the tripod planting the front leg. Wounded / aid: the casualty falls clear of the gunner.
- HMG gun moved forward 11.4 px: the barrel lies in the embrasure of the sandbag arc (gap in its top layer) with
  the muzzle 0.45 m past the parapet; the tripod front leg rests on the bottom sandbag; crew kneels inside the arc.
- Commander: team-colour collar tabs on both shoulders as on the old picture; the manpack-radio references
  (R_RTO, R_RH, R_PRC) removed, `refs` now describes the kit actually drawn.
- Human B brim: brim in helmet colour, team band on its centre (grenadiers 2.4 px half-width, AT team 2.9 / 0.7).
- M2 receiver: lighter box with a lit top face, a lit top edge and dark side line, a lighter two-line feed / top
  cover plate with its hinge (also on the carried receiver).

Team-mask pixels over the 8 idle rows, old / rebuilt: MG 196/210, HMG 205/221, AT 237/209, commander 50/64,
grenadiers 226/210.

Overlap measurement (probe, every crew, row, gun-mode frame, every alive count; boxes = each man drawn alone with
this file's draw code; `shared_px` = pixels both men cover): gun-mode pairs cutting by > 2 px in both axes went from
1139 (rb_crew3) to 196 unmarked + 121 marked `touch`. Of the 196: 89 share no pixel (boxes cut only by an arm or a
rifle end), 84 share 1-6 px (hands / weapon ends), 23 share more (worst: HMG peek_l rows, MG / HMG wounded-aid with
the third man). Commander 0. Grenadiers 15, all <= 3 px. Remaining cases and why they are left:
- `touch` pairs (marked in the scene): assistant laying the belt on the feed tray beside the gunner who lifts the
  cover (reload_0), assistant and gunner both on the tripod (deploy), AT loader at the gunner's breech / tapping his
  helmet (reload), aid man's hands on the casualty. These men must be within arm's reach of each other; the overlap
  is occlusion of the nearer man over the farther, depth-sorted, not one drawn through the other.
- Unmarked small cuts: in rows where the gun axis is along the screen, the assistant 0.7-0.9 m beside the gunner
  is partly in front of him; every candidate place within reach of the feed was tried and the least cut kept.
- Third man against the weapon: 2 cases left (was 520 counted as any non-gunner pixel on the weapon before the
  assistant's hands were excluded).

## HMG muzzle (task 2) and muzzle7: needs the orchestrator
The figure entries have no `anim61.muzzle`; the runtime points are `assets/art/muzzle7.json` `u.<id>.p.<pose>`,
measured from the old pictures. Those old points are not one projection of a gun: for the HMG, matching them from
one gun place needs 8-17 px sideways shifts that differ per row (rows 0, 1, 2, 5). With the gun now through the
embrasure the drawn muzzle (fire, px from the pivot) vs muzzle7 stand is: r0 (16,4)/(22,-3), r1 (-7,7)/(0,-1),
r2 (-14,4)/(-22,2), r3 (-21,-3)/(-23,-4), r4 (-14,-11)/(-21,-15), r5 (9,-14)/(-2,-17), r6 (16,-11)/(20,-15),
r7 (23,-3)/(23,-4). The MG crew, AT team and grenadiers are off their old points too (since rb_crew). Because
`tests/test_muzzle7.gd::test_tips_lie_on_the_barrel_in_the_fire_frame` requires every point on a drawn barrel, the
orchestrator must re-measure muzzle7 (`tools/art/muzzle7_gen.gd`) for these five ids at integration; posted as `need`.

## Still weak (after rb_crew4)
- 23 gun-mode pairs still share more than 6 px (listed in the probe log), mostly peek_l and wounded/aid rows.
- Off the gun (walk, run, prone, crawl, die, drag/carry) men still cut each other's boxes (other_frame_pairs: MG
  377, HMG 447, AT 306, grenadiers 1247 over all alive counts); the SCREEN LAYOUT of rb_crew3 was kept and the
  placement rule was not applied there.
- The HMG pit is crowded: three men inside a 1.2 m sandbag arc.
- Commander collar tabs are one pixel each side at 1x.

## Not verified (rb_crew4)
- Not seen in the game; muzzle flash at runtime not checked (needs the muzzle7 re-measure first).
- @2x sheets not viewed; alive sheets only measured by the probe, not viewed.

Check lines (rb_crew4, `.plan/s12/tmp/rb_crew4/out`): `RB_RUN ids=5 ok=5 fail=0`, no RB_EDGE;
`ANIM12_CHECK_INF group=g12_fit units=5 ok=5 skip=0 fail=0`; `HD12_CHECK group=g12_fit units=5 ok=5 skip=0 upscaled=0 fail=0`.
