# G12 Tunnel Fleet: MB borer design sheets (BOR-01)

Status: **all twelve designs approved by the owner (2026-12-03).** Leviathan, sent back three times, was approved as
the mega-shield tunnel boring machine on crawlers.
Nothing here is in the game yet. No definition, sprite sheet or art group changes until these sheets and the contact
sheet below are approved (BOR-02 onward). Real-world references: `ROSTER_DESIGN_REFERENCES.md`.

![Twelve borer design sprites](contact/borers.png)

![Twelve borer outlines at one scale](contact/borers_outlines.png)

The sprites are one facing each (heading down-right), drawn by `tools/art/g12_borer_designs.gd` from the models in
`tools/art/g12_borer_models.gd` with the project pixel kit: 64x32 tile, light from the upper left, three-tone
volumes, hard 1-px outline. The soldier beside each machine is 1.8 m tall.

## Rules every sheet follows

- **A borer is a tunnel boring machine, not a surface vehicle.** Each has a cutting tool at the front, a body
  that fills the bore it cuts, and a way to push itself forward (tracks in a cut floor, gripper shoes, or thrust
  against its own lining). None has a turret-on-hull tank layout.
- **One job each.** A sheet names the one thing that machine does that no other borer does, and what it gives up.
- **Own outline.** No hull is shared, including between machines of similar size.
- **Lift weight class** (proposed, new): how the machine reaches the UNDERSTRIKE floor.
  - *Light*: rides the lift with another light load.
  - *Medium*: rides the lift alone.
  - *Heavy*: rides the lift alone and the lift moves at half speed.
  - *Oversize*: does not fit the lift. Assembled on the bunker floor from lift loads.
- **Sizes** are approximate, read off the design models.
- **Bore to surface** is in sim ticks; the plain tunnel exit without a borer is 200. "None" means the machine
  cannot open a surface exit.

## Summary (all numbers are proposals unless marked kept)

| Class | Name | Stage | Credits / ore | Build s | HP | Armour | Speed | Sight | Crew | Passengers | Lift | Bore to surface |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| MB-01 | Wraith | 8 | 350 / 70 (kept) | 20 | 300 | light | 4.4 | 12 | 2 | 4 | Light | 170, infantry only |
| MB-02 | Needle | 8 | 220 / 40 | 14 | 140 | light | 3.8 | 14 | none | 0 | Light | none |
| MB-03 | Viper | 8 | 400 / 80 | 22 | 280 | light | 4.8 | 9 | 2 | 4 | Light | 85, infantry only |
| MB-04 | Delver | 9 | 550 / 110 (kept) | 28 | 520 | heavy | 3.1 | 8 | 3 | 0 | Medium | 130 |
| MB-05 | Badger | 9 | 650 / 140 | 30 | 680 | heavy | 3.0 | 8 | 3 | 8 | Medium | 120 |
| MB-06 | Striker | 9 | 700 / 150 | 30 | 460 | medium | 3.4 | 8 | 3 | 0 | Medium | 60, then cooldown |
| MB-07 | Watchdog | 9 | 600 / 120 | 28 | 560 | medium | 2.2 | 13 | 3 | 0 | Medium | none |
| MB-08 | Ironclad | 10 | 950 / 220 | 40 | 950 | heavy | 2.4 | 7 | 4 | 8 + 1 vehicle | Heavy | 150, wide |
| MB-09 | Titan | 10 | 900 / 240 | 40 | 900 | heavy | 1.8 | 7 | 4 | 0 | Heavy | 140 |
| MB-10 | Leviathan | 10 | 1400 / 360 | 55 | 1300 | heavy | 1.2 | 7 | 6 | 0 | Oversize | none |
| MB-11 | Phantom | 10 | 1100 / 200 | 38 | 380 | light | 4.0 | 12 | 2 | 4 | Light | 150, at a chosen site |
| MB-12 | Atlas | 10 | 800 / 160 (kept) | 34 | 820 (kept) | heavy | 2.0 (kept) | 7 | 4 | 0 | Heavy | 180, wide and lined |

---

## MB-01 Wraith: silent infiltration borer

- **Real machine basis:** pipe-jacking microtunnelling machine: a slim steel tube that crushes its spoil and leaves
  no spoil train.
- **Near-future element:** vibration-cancelling hull mounts and a slow crushing cone in place of a spinning head,
  so it cuts under the hearing threshold of seismic sensors.
- **Cutter:** smooth crushing cone, no teeth showing.
- **Size:** 7.2 m long, 1.9 m bore. **Lift class:** Light.
- **Crew / passengers:** 2 / 4 infantry.
- **Weapon:** none.
- **Distinct function:** the only borer that is not heard while boring (Watchdog and seismic sensors detect it only
  at a quarter of their range).
- **Trade-off:** thin skin, slow cut, opens an infantry-only exit.
- **Stage / cost / HP / speed:** 8 / 350 credits, 70 ore / 300 / 4.4.
- **Outline against the other eleven:** the only plain tapered tube: a matte cylinder ending in a blunt cone, on two
  small track pods, with nothing above the hull line. Every other borer has a mast, a boom, a cab, a deck or a
  wide head breaking its outline.

## MB-02 Needle: probe borer

- **Real machine basis:** horizontal directional drill rig: a small crawler with an inclined drill mast and a rod rack.
- **Near-future element:** steerable sensor head on the drill string that maps rock, voids and enemy tunnels ahead.
- **Cutter:** rotary drill bit on a rod string, about 0.3 m bore. It drills a probe hole, not a tunnel.
- **Size:** 4.6 m long. **Lift class:** Light.
- **Crew / passengers:** unmanned / none.
- **Weapon:** none.
- **Distinct function:** reveals the UNDERSTRIKE map along a long straight line from where it stands, and marks
  enemy tunnels it crosses.
- **Trade-off:** cuts no tunnel anything can travel, carries nobody, dies to anything.
- **Stage / cost / HP / speed:** 8 / 220 credits, 40 ore / 140 / 3.8.
- **Outline:** the only one with a long inclined mast: an ochre drill mast rising front-to-back over a small crawler,
  with a cable reel at the tail. The smallest of the twelve.

## MB-03 Viper: fast raid borer

- **Real machine basis:** earth auger / auger boring machine for soft ground.
- **Near-future element:** a ceramic-flighted screw driven at speed, with spoil blown back as slurry so there is no
  spoil train.
- **Cutter:** open auger screw, the whole front third of the machine.
- **Size:** 6.4 m long, 1.6 m bore. **Lift class:** Light.
- **Crew / passengers:** 2 / 4 infantry.
- **Weapon:** none.
- **Distinct function:** fastest machine underground and the fastest infantry exit (85 ticks).
- **Trade-off:** loud, lightly built, short sight; soft ground only, so it is slowed in hard-rock cells.
- **Stage / cost / HP / speed:** 8 / 400 credits, 80 ore / 280 / 4.8.
- **Outline:** a visible corkscrew for a nose, a narrow hull and a cab at the very back. The only borer whose front
  is a screw and whose cab sits behind everything else.

## MB-04 Delver: general works borer (was MOLE-X)

*Redesigned 2026-12-02 after owner review: the roadheader read as a surface excavator.*

- **Real machine basis:** articulated (steerable) shield machines used for curved drives: short shield sections
  joined by bellows so the machine bends through a tight radius.
- **Near-future element:** three powered joints that follow a dig plan on their own. It moves like a worm: the
  body snakes side to side on the level and arches up and down when it climbs or dives (owner, 2026-12-03).
- **Cutter:** dome cutterhead studded with picks. (The side cutter arm was removed on the owner's instruction,
  2026-12-03.)
- **Size:** about 8.5 m long in three sections, 2.4 m bore. **Lift class:** Medium.
- **Crew / passengers:** 3 / none.
- **Weapon:** none.
- **Distinct function:** the only borer that cuts side galleries and chambers off an existing tunnel, and the only
  one that turns inside its own length.
- **Trade-off:** average at everything else; no passengers.
- **Stage / cost / HP / speed:** 9 / 550 credits, 110 ore / 520 / 3.1.
- **Outline against the other eleven:** the only bent one: three short drums on a curve, like a grub, with dark
  bellows between them, a gripper pad on each, and a round dome nose. Nothing stands
  above the hull line.

## MB-05 Badger: assault carrier borer

- **Real machine basis:** short single-shield hard-rock machine.
- **Near-future element:** an armoured troop drum behind the shield and a rear assault ramp that drops the moment
  the head breaks through.
- **Cutter:** four-spoke open cutterhead.
- **Size:** 6.8 m long, 3.2 m bore, short and fat. **Lift class:** Medium.
- **Crew / passengers:** 3 / 8 infantry.
- **Weapon:** roof remote weapon station, machine gun.
- **Distinct function:** the only armed troop carrier: it delivers a full squad through its own breach and covers
  them.
- **Trade-off:** slow for its size class, small bore that no vehicle can follow.
- **Stage / cost / HP / speed:** 9 / 650 credits, 140 ore / 680 / 3.0.
- **Outline:** a stubby drum about as tall as it is long, a four-spoke head, a lowered ramp at the tail and a gun
  station on the roof. The shortest length-to-height ratio of the twelve.

## MB-06 Striker: thermal breach borer

- **Real machine basis:** thermal spallation / plasma drilling rigs trialled for hard rock.
- **Near-future element:** a ring of plasma torches that spalls rock without touching it.
- **Cutter:** torch ring around a ceramic dome; no rotating head.
- **Size:** 8.2 m long, six-sided hull. **Lift class:** Medium.
- **Crew / passengers:** 3 / none.
- **Weapon:** none (the torch ring damages structures it bores under: proposal, see open points).
- **Distinct function:** fastest surface breach of any borer (60 ticks), then a long cooling period before it can
  bore again.
- **Trade-off:** the heat is seen by every sensor, and it is helpless while cooling.
- **Stage / cost / HP / speed:** 9 / 700 credits, 150 ore / 460 / 3.4.
- **Outline:** a six-sided hull with a long dome nose, a comb of tall cooling fins along the back and two stacks.
  The only one with fins, and the only one with no cutterhead.

## MB-07 Watchdog: tunnel defence borer (was Sentinel)

- **Real machine basis:** seismic survey vibrator truck and tunnel probe-drilling rig.
- **Near-future element:** a phased geophone array that fixes other borers by their cutting noise.
- **Cutter:** one small probe drill only. It moves through tunnels already cut and cannot cut its own.
- **Size:** 7.6 m long, low. **Lift class:** Medium.
- **Crew / passengers:** 3 / none.
- **Weapon:** remote autocannon, used in tunnels and bunker rooms.
- **Distinct function:** the only borer that fights underground and the only one that detects enemy boring, once
  its four outriggers are planted.
- **Trade-off:** cannot bore, cannot surface, slow, blind to the Wraith beyond short range.
- **Stage / cost / HP / speed:** 9 / 600 credits, 120 ore / 560 / 2.2.
- **Outline:** a low hull with four outrigger legs ending in round pads, a sensor mast and a gun station. The only
  one standing on legs.

## MB-08 Ironclad: armoured vehicle carrier

- **Real machine basis:** double-shield machine: two drums joined by a telescopic section, pushed by gripper shoes.
- **Near-future element:** a roll-through vehicle deck inside the trailing shield.
- **Cutter:** full-face disc cutterhead, wide bore.
- **Size:** 13.5 m long, 4.2 m bore. **Lift class:** Heavy.
- **Crew / passengers:** 4 / 8 infantry and 1 vehicle.
- **Weapon:** none.
- **Distinct function:** the only borer that carries a vehicle and opens an exit wide enough for vehicles to use.
- **Trade-off:** slow, expensive, and a single kill loses the whole load.
- **Stage / cost / HP / speed:** 10 / 950 credits, 220 ore / 950 / 2.4.
- **Outline:** two drums with a narrower joint between them, a flat vehicle deck with rails and a raised tail ramp.
  The only one visibly made of two shields.

## MB-09 Titan: hard-rock mining borer

- **Real machine basis:** open gripper main-beam machine, with roof-bolting rigs behind the head.
- **Near-future element:** in-line ore sorting on the conveyor, so cut rock arrives as usable ore.
- **Cutter:** large eight-spoke disc cutterhead.
- **Size:** 14.0 m long, 4.6 m head on an open beam. **Lift class:** Heavy.
- **Crew / passengers:** 4 / none.
- **Weapon:** none.
- **Distinct function:** the only borer that produces ore while it cuts, and the only one unaffected by hard-rock
  cells.
- **Trade-off:** second slowest, no passengers, long and exposed behind the head.
- **Stage / cost / HP / speed:** 10 / 900 credits, 240 ore / 900 / 1.8.
- **Outline:** a big disc head on a thin open ochre beam, side gripper shoes, two upright bolting rigs and a conveyor
  to a rear cab. The only one where you can see through the body behind the head.

## MB-10 Leviathan: mega-shield on crawlers

*Redesigned a third time 2026-12-02: the gallery miner is dropped. The Leviathan is a round borer again, and the
biggest one.*

- **Real machine basis:** the largest shield machines built, the 17.6 m Mixshield class (the Tuen Mun to Chek Lap
  Kok machine: a 17.63 m cutterhead, about 120 m long with its backup train, about 4,850 t). What makes them read
  as what they are: one cutterhead as tall as a house, a short thick shield behind it, and a train of backup
  gantries carrying the control cabin, ventilation duct and slurry plant.
- **Near-future element:** it is a vehicle. A real mega-shield is pushed off the lining it builds; ours carries the
  shield on four crawler units and tows a short two-deck backup gantry, so it drives to the face under its own power.
- **Cutter:** one spoked cutterhead 8 m across with disc cutters along eight spokes, muck openings between them,
  gauge cutters round the rim and a centre nose.
- **Size:** about 16 m long with the gantry, 8 m wide, 8.7 m to the top of the shield. The tallest and heaviest
  machine by far. **Lift class:** Oversize (assembled on the floor).
- **Crew / passengers:** 6 / none.
- **Weapon:** none.
- **Distinct function:** cuts vehicle gallery: tunnel wide enough for two columns to pass, where every unit moves
  faster.
- **Trade-off:** slowest machine, highest purchase cost, cannot surface, must be assembled underground.
- **Stage / cost / HP / speed:** 10 / 1400 credits, 360 ore / 1300 / 1.2.
- **Outline against the other eleven:** the same family (a round face) at twice the height: a huge dark disc with
  pale spokes and a hazard ring, a fat shield with a team band riding above two pairs of crawlers, and behind it an
  ochre two-deck gantry with a cabin, a yellow ventilation duct and blue and rust slurry pipes.

## MB-11 Phantom: porpoising exit borer

*Redesigned a second time 2026-12-02: the upward reamer and turf lid are replaced.*

- **Real machine basis:** the Boring Company's Prufrock, which is built to "porpoise": it launches from the
  surface, mines underground and re-emerges at the far end with no launch or reception pit dug for it.
- **Near-future element:** a pitch knuckle amidships, so the whole front half tilts up and the machine climbs out
  of its own tunnel at a point it is given; sound-damping tiles and battery drive so it does it quietly; and a
  portal collar it leaves in the breach as the frame of the exit.
- **Cutter:** five-spoke soft-ground cutterhead, with a probe spike through the hub that breaks surface first and
  looks around before the head follows.
- **How it moves (owner, 2026-12-03):** as a rigid machine. It does not snake. The body stays straight; only the
  front half moves, on its knuckle and two rams. The head is lowered a little to drive, laid flat to cut level and
  tilted up 32 degrees to climb out. Sheet: `docs/g12/contact/borers_phantom_motion.png`.
  **Approved by the owner 2026-12-03.**
- **Size:** about 9.5 m long, 2.0 m bore; the nose stands about 3.7 m up when pitched. **Lift class:** Light.
- **Crew / passengers:** 2 / 4 infantry.
- **Weapon:** none.
- **Distinct function:** opens a hidden exit at a point the player picks: the enemy does not see the exit until a
  unit comes out of it or a detector is near.
- **Trade-off:** the dearest of the light machines, thin, slow to open its exit (it must plant its skids and pitch
  up first).
- **Stage / cost / HP / speed:** 10 / 1100 credits, 200 ore / 380 / 4.0.
- **Outline against the other eleven:** the only one that is not straight in side view: a dark tiled tube on a
  short track, bent upward in the middle like a breaching whale, a wide steel collar round its neck, two rams and
  skids under the raised half, and a thin spike out of the cutter.

## MB-12 Atlas: lining and construction borer

*Redesigned 2026-12-02 after owner review: the hoop, silos and wheeled gantry are replaced.*

- **Real machine basis:** segmental-lining shield machines, which build the tunnel ring behind themselves and
  push forward off the ring they have just built.
- **Near-future element:** fast-set printed grout between segments, so the ring carries load as soon as it is
  placed.
- **Cutter:** shield cutterhead with six spokes.
- **Size:** about 11 m long including the lining it stands in; 3.4 m shield inside a 4.0 m lining.
  **Lift class:** Heavy.
- **Crew / passengers:** 4 / none.
- **Weapon:** none.
- **Distinct function:** the only borer whose tunnel is lined as it goes: lined tunnel cannot be collapsed and its
  surface exit is permanent and wide.
- **Trade-off:** slowest surface exit (180 ticks) and the highest running cost: lining spends ore for every cell
  it lines.
- **Stage / cost / HP / speed:** 10 / 800 credits, 160 ore / 820 / 2.0.
- **Outline against the other eleven:** the only one that is mostly pale: a wide white segmented tube with the
  green shield poking out of its mouth on a ring of rams, and an ochre feed rail along the crown carrying curved
  segments.

---

## Open points for the owner

1. **Atlas against the scope text.** The scope calls Atlas "slowest and most expensive", but today it has the
   fastest bore (90 ticks) and the Leviathan needs a higher price to earn its place. Proposal above: Leviathan has
   the highest purchase cost and lowest speed; Atlas has the slowest surface exit and the highest running cost.
2. **Lift weight classes** are new. If the lift should stay simple, drop them and keep only "Leviathan is
   assembled on the floor".
3. **Striker damage.** Whether its torch ring should hurt structures it surfaces under, or only breach fast.
4. **Watchdog cannot bore.** It is a borer by family and look but only travels cut tunnel. Say if it should cut
   slowly instead.
5. **Hard-rock cells** (slow Viper, ignored by Titan) do not exist yet. Without them, Viper's limit becomes "loud"
   only and Titan keeps only the ore yield.
6. **Closest outlines by measured overlap:** Delver and Striker (0.78 on a crude area-overlap score). They read
   apart by eye (a bent three-part grub against a straight hull with a fin comb) but they are the pair to look at
   first.
7. **Atlas is drawn standing in its own lining.** In game the pale tube would be part of the sprite. Say if the
   lining should instead appear only on the tunnel it leaves behind.
8. **Leviathan is wide, long and tall.** Its footprint would be about two tiles across and four long, and it stands
   nearly nine metres high, so it will overlap whatever is drawn behind it.
