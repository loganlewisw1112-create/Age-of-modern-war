# G12 ART-02: catalog designs (26 faction variants, round 5)

Status: **all 26 designs approved by the owner on 2026-12-03 (round 5).** They are still design sheets only: nothing
is wired into the game yet, and no roster entry, definition or art group was added or changed.

Source: the owner's `AOMW_Approved_Designs_Visual_Catalog.pdf`. Each row below is one variant from that catalog.
M-08 Oracle and M-18 Nemesis were dropped from the roster by the owner in review 1.

Sheets (one facing each, with a soldier for size):

- `docs/g12/contact/catalog_machine_air.png` (8)
- `docs/g12/contact/catalog_machine_ground.png` (8)
- `docs/g12/contact/catalog_human.png` (10)
- one `_outlines.png` beside each

Regenerate: `godot --headless --path . -s tools/art/g12_catalog_designs.gd`. Models are in
`tools/art/g12_catalog_models.gd`.

## How to read the sheets

A small unit is drawn twice in its cell: enlarged in the middle so the design can be read, and at **true size** on
the right, next to the soldier. The label gives the enlargement and the true size. Large units are drawn once, at
true size.

## How the pictures were used

Round 2 follows the layout, build and pose of each catalog picture much more closely than round 1. They are still
our own models, not copies: several pictures are concept art from published games (the 11C robot, the 11D walker,
the 09B and 09C drones, the 15B ball), and the catalog itself says production assets need independent creation. So
the build, proportions and equipment match the picture; logos, markings and exact part shapes do not.

Faction look:

- **Machine AI**: blue-black gunmetal, faceted plates, no cabs or windows, red-orange sensor eyes, cyan light lines.
- **Modern Human**: grey, white and service colours, glass, aerials, markings.

## Machine AI, air

| ID | Unit | True size | Real basis | What ours is |
|---|---|---|---|---|
| M-01 | Wasp, tactical quadrotor | 1.6 m across, about a person | Gun-carrying quadcopters (general knowledge) | Unchanged from round 1 (approved shape), now at person size |
| M-02 | Hornet, twin-engine attack drone | large aircraft | Bell V-247 unmanned tiltrotor | Two swivelling jet pods on the wing tips, chin gun, four missiles, V tail |
| M-03 | Reaper, autonomous gunship | large aircraft | Sikorsky S-97 Raider | Coaxial rotors plus pusher propeller, no cockpit, rocket pods, chin gun |
| M-04 | Dreadwing, hunter-killer | large aircraft | Tailless lifting-body drones (general knowledge; no catalog picture) | Arrowhead body, buried engines, turned-down tips, six half-sunk weapons |
| M-05 | Wraith, covert infiltration drone | 1 m, a few helmets across | Ducted-fan hover drones (RQ-16 T-Hawk class) | Same design as round 1, cut to a fifth of the size |
| M-06 | Raptor, delta-wing interceptor | large aircraft | Canard-delta fighters (general knowledge) | No canopy, canards, twin canted fins |
| M-07 | Watcher, compact optical scout | 0.4 m, a little bigger than a helmet | Targeting-pod optics; indoor inspection drones | Same design as round 1, cut to helmet size |
| M-17 | Eclipse, advanced spherical drone | 1.2 m, smaller than a person | Ring-shrouded lift fans | Same design as round 1, halved |

## Machine AI, ground

| ID | Unit | True size | Real basis | What ours is |
|---|---|---|---|---|
| M-09 | Mauler, heavy predatory machine | about 3 m nose to tail, 1.5 m tall: a large bear | Vision 60 armed robot dog | Same design, cut from rhino to bear size |
| M-10 | Jackal, wheeled combat drone | 2.6 m long (round 3: 2.5 times bigger) | Small robotic combat vehicles with hub motors | Same design: narrow spine, a wheel on a swing arm at each corner, sensor head, twin cannon one side, missiles the other |
| M-11 | Leviathan, heavy autonomous tank | tank size | Ripsaw M5 and Milrem Type-X; the four-track layout of the 09C picture | Redone: four separate track units under armour shells, long gun, a rotary cannon on an arm each side of the turret, missile rack, hard-kill launchers, mast sight |
| M-12 | Crawler, all-terrain combat rover | armoured-car size | Planetary-rover running gear | Added: deep-tread off-road wheels, heavier gun with sleeve and muzzle brake, missile box on each turret cheek, gun blister each side of the hull |
| M-13 | Arachnid, armored spider tank | about 10 m across the legs | Six-legged walking machines (general knowledge); layout of the 10A picture | Redone from nothing: wide faceted hull slung low, six legs each with a hip turntable, an upper arm and a long armoured blade, full tank turret, nose sensor block, two gun pods |
| M-14 | Enforcer, humanoid combat unit | 2.1 m | Heavy electric humanoids (general knowledge); build of the 11C picture | Redone: sensor head under a flat hood, big drum shoulders, deep chest, narrow waist, open-frame legs with plates, rifle held in both hands, shoulder launcher |
| M-15 | Colossus, heavy bipedal walker | about 7 m tall | Gun house on a hip ring; build of the 11D picture | Redone: hip drives, armoured thighs, backward knees with rams, two-toed feet, twin cannon on the right, missile pod on the left, point-defence gun, radiator and engine pack |
| M-16 | Harvester, salvage collector | heavy-truck size | Scrap-yard grapple loaders and tipping haulers; the wedge 6x6 of the 13B picture | Round 3: it gathers salvage. Wedge drive unit with no cab, a toothed push blade that doubles as a shear, a knuckle-boom crane with a grapple claw, an open tipping hopper shown part full of cut scrap |

## Modern Human

| ID | Unit | True size | Real basis | What ours is |
|---|---|---|---|---|
| AH-01 | Sentinel, tactical quadrotor | 2.4 m across the rotors (round 5: four times bigger) | Armed quadcopters (general knowledge); the 01B picture | Wedge body, four folding arms with open propellers, slung gun and drum, nose camera |
| AH-02 | Overlord, heavy VTOL gunship | large aircraft | Tiltrotor transports (V-22 class) and the AC-130 side-firing gunship (general knowledge) | Round 3, redone as a real aircraft: armoured fuselage, glazed flight deck, high wing with a tilting proprotor on each tip, twin-fin tail over a ramp, chin rotary cannon, a howitzer and two autocannon out of the left side, missiles on stub pylons |
| AH-03 | Falcon, supersonic interceptor | fighter size | Current twin-tail fighters (general knowledge) | Unchanged |
| AH-04 | Tempest, delta-wing interceptor | 30% smaller than round 1 | Tailless delta studies (general knowledge) | Same design, smaller |
| AH-05 | Panthera, mechanical panther | 2.4 m plus tail | Running robots (MIT Cheetah class, general knowledge); pose and build of the 08C picture | Redone: crouched long body, deep chest, round drive unit with an amber sensor at each shoulder and hip, folded legs, flat head with ears and amber eyes, long segmented tail arched over the back |
| AH-06 | Bastion, wheeled combat drone | 1.9 m | Small armed ground robots; the 09B picture | Redone: flat tub between four knobbly wheels, angled wheel guards, sensor ball, a machine gun rail and a grenade launcher rail. No side walls |
| AH-07 | Aegis, humanoid combat unit | 2.0 m | Man-sized humanoid robots in infantry kit; sprinters' sprung running blades (general knowledge) | Built for speed and agility: light frame, hip drive, short thigh, thin shank, sprung blade foot. Armour only on chest, knees and shoulders. Helmet head with one wide visor, webbing rig, slim pack, sidearm. Round 5: the rifle is held in the shoulder as a rifleman holds it (butt in the shoulder, cheek on the stock, support hand forward), so later animation can move it like a person. Olive, grey and black only |
| AH-08 | Mule, ground logistics rover (2X) | 3 m | US Army S-MET | Unchanged |
| AH-09 | Lifeline, flying medical assistant | large aircraft | Tactical Robotics Cormorant (shrouded fans for casualty pick-up); layout of the 14A picture | Redone: long white fuselage with red flanks and tail fin, glazed roof, four big shrouded lift fans (two by the nose, two on the tail wing), rear ramp, red crosses |
| AH-10 | Guardian, shield projector | 0.3 m, held in two hands | The faceted ball of the 15B picture; the shield is the game's own invention | No rotors. Round 4: the field is one curved wall in front of a standing soldier, 2.2 m high and about 2 m across. Front only; flanks and back are open. The sheet shows it in use at true size with a stand-in figure behind the wall |

## Open points for the owner

0. **Still original.** Where you asked for a near-exact match (M-14, AH-07, AH-02, AH-05, AH-09) the build and layout
   now follow the picture, but the 11C robot is from a published game and is not reproduced part for part.
1. **Name clashes.** M-05 WRAITH and M-11 LEVIATHAN share names with the MB borers Wraith and Leviathan. AH-08 MULE
   shares a name with the Exo Mule. "Tempest" is the name of a real fighter programme.
2. **Factions.** The game code has no "Machine AI" or "Modern Human" faction yet. Which existing or new factions
   these units belong to is not decided here.
3. **Two catalog pictures were not designed**: the heavy cargo VTOL drone and the compact tracked combat drone. The
   catalog lists them as extra references, not approved designs.
4. **Tiny units.** At true size the Watcher, Guardian and Sentinel are only a few pixels. In game they may need to
   be drawn somewhat larger than life to be seen; that is your call.
5. **One facing only.** These are design sheets. Full facing sets come after approval.
6. **Harvester's job is my proposal.** The catalog calls it a ground logistics rover; round 3 makes it a salvage
   collector, as you suggested. Say if it should do something else.
7. **Round 5** changed only AH-01 (size) and AH-07 (rifle hold), at the owner's request.

## Sources (search result summaries read 2026-12-03; the pages themselves were not opened)

- Bell V-247 Vigilant: https://www.bellflight.com/products/bell-v-247 , https://en.wikipedia.com/wiki/Bell_V-247_Vigilant
- Tactical Robotics Cormorant: https://en.wikipedia.org/wiki/Tactical_Robotics_Cormorant
- Ripsaw M5: https://www.army-technology.com/projects/ripsaw-m5-robotic-combat-vehicle-rcv/ ,
  https://www.twz.com/30428/the-movie-star-ripsaw-mini-tank-has-reemerged-unmanned-and-packing-a-big-30mm-cannon.md
- Milrem Type-X: https://en.wikipedia.com/wiki/Type-X_(unmanned_ground_vehicle)
- Ghost Robotics Vision 60 with SPUR: https://spectrum.ieee.org/ghost-robotics-armed-military-robots ,
  https://newatlas.com/military/robot-dog-gun-weapon
- Sikorsky S-97 Raider: https://en.wikipedia.org/wiki/Sikorsky_S-97_Raider
- US Army S-MET: https://www.army.mil/article/236204/small_robotic_mule_other_unmanned_ground_systems_on_the_horizon ,
  https://www.army.mil/article/279963
- Autonomous PLS convoys: https://ndia.dtic.mil/wp-content/uploads/2024/tactical/Bruner.pdf

Rows marked "general knowledge" had no search result to lean on and are not sourced.
