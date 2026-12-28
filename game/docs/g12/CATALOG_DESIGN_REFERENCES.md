# G12 ART-02: catalog designs (26 faction variants, round 5)

Status: **25 of 26 designs approved by the owner on 2026-12-03 (round 5). AH-07 Vanguard (was Aegis) was redone to a new owner picture (round 8) and awaits approval.** Since then (2026-12-03) the stats table was
approved and all 26 were wired in: definitions in `content/g12/defs_g12_catalog.json`, game sprites from
`tools/art/g12_catalog.gd` (art group `g12_catalog`), tests in `tests/test_catalog12.gd`. The game-size sprites
still need the owner's sign-off (`docs/g12/contact/catalog_game_machine.png`, `catalog_game_human.png`).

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
| M-01 | Stinger (was Wasp), tactical quadrotor | 1.6 m across, about a person | Gun-carrying quadcopters (general knowledge) | Unchanged from round 1 (approved shape), now at person size |
| M-02 | Hornet, twin-engine attack drone | large aircraft | Bell V-247 unmanned tiltrotor | Two swivelling jet pods on the wing tips, chin gun, four missiles, V tail |
| M-03 | Harrier (was Reaper), autonomous gunship | large aircraft | Sikorsky S-97 Raider | Coaxial rotors plus pusher propeller, no cockpit, rocket pods, chin gun |
| M-04 | Dreadwing, hunter-killer | large aircraft | Tailless lifting-body drones (general knowledge; no catalog picture) | Arrowhead body, buried engines, turned-down tips, six half-sunk weapons |
| M-05 | Phantom (was Wraith), covert infiltration drone | 1 m, a few helmets across | Ducted-fan hover drones (RQ-16 T-Hawk class) | Same design as round 1, cut to a fifth of the size |
| M-06 | Raptor, delta-wing interceptor | large aircraft | Canard-delta fighters (general knowledge) | No canopy, canards, twin canted fins |
| M-07 | Watcher, compact optical scout | 0.4 m, a little bigger than a helmet | Targeting-pod optics; indoor inspection drones | Same design as round 1, cut to helmet size |
| M-17 | Eclipse, advanced spherical drone | 1.2 m, smaller than a person | Ring-shrouded lift fans | Same design as round 1, halved |

## Machine AI, ground

| ID | Unit | True size | Real basis | What ours is |
|---|---|---|---|---|
| M-09 | Mauler, heavy predatory machine | about 3 m nose to tail, 1.5 m tall: a large bear | Vision 60 armed robot dog | Same design, cut from rhino to bear size |
| M-10 | Jackal, wheeled combat drone | 2.6 m long (round 3: 2.5 times bigger) | Small robotic combat vehicles with hub motors | Same design: narrow spine, a wheel on a swing arm at each corner, sensor head, twin cannon one side, missiles the other |
| M-11 | Behemoth (was Juggernaut, before that Leviathan), heavy autonomous tank | tank size | Ripsaw M5 and Milrem Type-X; the four-track layout of the 09C picture | Redone: four separate track units under armour shells, long gun, a rotary cannon on an arm each side of the turret, missile rack, hard-kill launchers, mast sight |
| M-12 | Rover (was Crawler), all-terrain combat rover | armoured-car size | Planetary-rover running gear | Added: deep-tread off-road wheels, heavier gun with sleeve and muzzle brake, missile box on each turret cheek, gun blister each side of the hull |
| M-13 | Arachnid, armored spider tank | about 10 m across the legs | Six-legged walking machines (general knowledge); layout of the 10A picture | Redone from nothing: wide faceted hull slung low, six legs each with a hip turntable, an upper arm and a long armoured blade, full tank turret, nose sensor block, two gun pods |
| M-14 | Enforcer, humanoid combat unit | 2.1 m | Heavy electric humanoids (general knowledge); build of the 11C picture | Redone: sensor head under a flat hood, big drum shoulders, deep chest, narrow waist, open-frame legs with plates, rifle held in both hands, shoulder launcher |
| M-15 | Goliath (was Colossus), heavy bipedal walker | about 7 m tall | Gun house on a hip ring; build of the 11D picture | Redone: hip drives, armoured thighs, backward knees with rams, two-toed feet, twin cannon on the right, missile pod on the left, point-defence gun, radiator and engine pack |
| M-16 | Salvor (was Harvester), salvage collector | heavy-truck size | Scrap-yard grapple loaders and tipping haulers; the wedge 6x6 of the 13B picture | Round 3: it gathers salvage. Wedge drive unit with no cab, a toothed push blade that doubles as a shear, a knuckle-boom crane with a grapple claw, an open tipping hopper shown part full of cut scrap |

## Modern Human

| ID | Unit | True size | Real basis | What ours is |
|---|---|---|---|---|
| AH-01 | Outrider (was Sentinel), tactical quadrotor | 2.4 m across the rotors (round 5: four times bigger) | Armed quadcopters (general knowledge); the 01B picture | Wedge body, four folding arms with open propellers, slung gun and drum, nose camera |
| AH-02 | Overlord, heavy VTOL gunship | large aircraft | Tiltrotor transports (V-22 class) and the AC-130 side-firing gunship (general knowledge) | Round 3, redone as a real aircraft: armoured fuselage, glazed flight deck, high wing with a tilting proprotor on each tip, twin-fin tail over a ramp, chin rotary cannon, a howitzer and two autocannon out of the left side, missiles on stub pylons |
| AH-03 | Falcon, supersonic interceptor | fighter size | Current twin-tail fighters (general knowledge) | Unchanged |
| AH-04 | Stormwing (was Tempest), delta-wing interceptor | 30% smaller than round 1 | Tailless delta studies (general knowledge) | Same design, smaller |
| AH-05 | Panthera, mechanical panther | 2.4 m plus tail | Running robots (MIT Cheetah class, general knowledge); pose and build of the 08C picture | Redone: crouched long body, deep chest, round drive unit with an amber sensor at each shoulder and hip, folded legs, flat head with ears and amber eyes, long segmented tail arched over the back |
| AH-06 | Rampart (was Bastion), wheeled combat drone | 1.9 m | Small armed ground robots; the 09B picture | Redone: flat tub between four knobbly wheels, angled wheel guards, sensor ball, a machine gun rail and a grenade launcher rail. No side walls |
| AH-07 | Vanguard (was Aegis), humanoid assault robot | 1.93 m, half a head taller than a soldier | The owner's second picture (sent 2026-12-03) | **Round 8, awaiting approval.** Detailed model in the stance of that picture (detail sheet `docs/g12/contact/catalog_ah07_vanguard_detail.png`, carry and shouldered firing poses, eye-level and game-camera views). For play it has its own game-size model (`aegis_small`): the same robot in a few big high-contrast parts so it stays clear at 19 pixels: light brow slab, one orange eye, grey shoulder guards with a lit panel, orange chest vent, light rifle with a dark muzzle, grey thigh and shin plates with an orange strip, light feet. Sheet: `docs/g12/contact/catalog_ah07_vanguard_game_size.png` |
| AH-08 | Packhorse (was Mule), ground logistics rover (2X) | 3 m | US Army S-MET | Unchanged |
| AH-09 | Lifeline, flying medical assistant | large aircraft | Tactical Robotics Cormorant (shrouded fans for casualty pick-up); layout of the 14A picture | Redone: long white fuselage with red flanks and tail fin, glazed roof, four big shrouded lift fans (two by the nose, two on the tail wing), rear ramp, red crosses |
| AH-10 | Paladin (was Guardian), shield projector | 0.3 m, held in two hands | The faceted ball of the 15B picture; the shield is the game's own invention | No rotors. Round 4: the field is one curved wall in front of a standing soldier, 2.2 m high and about 2 m across. Front only; flanks and back are open. The sheet shows it in use at true size with a stand-in figure behind the wall |

## Owner decisions (2026-12-03)

1. **Factions.** The 16 Machine AI units go to the existing `machine` faction. The 10 Modern Human units go to
   `human_a` only.
2. **Names.** Every catalog name that clashed with something already in the game was changed (owner, 2026-12-03:
   "fix all name clashes in full"). Final names: M-01 **Stinger** (was Wasp), M-03 **Harrier** (was Reaper),
   M-05 **Phantom** (was Wraith, then Shade), M-11 **Behemoth** (was Juggernaut, before that Leviathan), M-12 **Rover** (was Crawler),
   M-15 **Goliath** (was Colossus), M-16 **Salvor** (was Harvester), AH-01 **Outrider** (was Sentinel),
   AH-04 **Stormwing** (was Tempest), AH-06 **Rampart** (was Bastion), AH-07 **Vanguard** (was Aegis),
   AH-08 **Packhorse** (was Mule), AH-10 **Paladin** (was Guardian). The other 13 names had no clash. Each new name
   was checked against every string in `content/` and the art roster. Model keys in the scripts keep the old words.
3. **Stats and roles.** Claude drafts each unit's numbers from the closest existing unit of the same class and
   faction, in one table; the owner approves or changes the table before anything is wired in.
4. **Harvester.** It is a salvage gatherer, on the game's existing salvage and gatherer rules.
5. **Facings and animation.** Match what existing units of each class have, for now. Later in G12 every unit in the
   game is to be made much richer than the current standard.
6. **Tiny units** (Watcher, Guardian, Shade). Draw them 2 to 3 times true size and put a small team-colour marker
   under them. The owner answered "option 1 and 2 ... I think?", so this is to be confirmed on the first in-game look.

## Still open

- Two catalog pictures were not designed (heavy cargo VTOL drone, compact tracked combat drone): the catalog lists
  them as extra references, not approved designs.
- Vanguard is charcoal, grey and orange as in the owner's picture; it carries no team colour.
- Several pictures are from published games; the designs follow their build but are not part-for-part copies.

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
