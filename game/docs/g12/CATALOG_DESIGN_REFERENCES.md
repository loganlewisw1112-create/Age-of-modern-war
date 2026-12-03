# G12 ART-02: catalog designs (28 faction variants)

Status: **proposal, waiting for the owner's approval of the art.** Nothing here is wired into the game: no roster
entry, definition or art group was added or changed.

Source: the owner's `AOMW_Approved_Designs_Visual_Catalog.pdf` (23 approved designs, 18 Machine AI variants and
10 Modern Human variants). Each row below is one variant from that catalog.

Sheets (one facing each, with a soldier for size):

- `docs/g12/contact/catalog_machine_air.png` (10)
- `docs/g12/contact/catalog_machine_ground.png` (8)
- `docs/g12/contact/catalog_human.png` (10)
- one `_outlines.png` beside each

Regenerate: `godot --headless --path . -s tools/art/g12_catalog_designs.gd`. Models are in
`tools/art/g12_catalog_models.gd`.

## How the pictures were used

The catalog pictures set the type, role and feel of each unit. The models are original: several of the pictures are
concept art from published games and films, and the catalog itself says production assets need independent creation.
So each design keeps what the picture is (a sphere drone, a spider tank, a coaxial gunship) and is built from real
hardware of that kind, not traced from the picture.

Faction look:

- **Machine AI**: blue-black gunmetal, faceted plates, no cabs or windows, red-orange sensor eyes, cyan light lines.
  Next-generation hardware: tilt-jets, lifting bodies, hub-motor wheels, rail gun, legs.
- **Modern Human**: grey-green and pale grey, glass canopies, aerials, visible crew features. Hardware close to what
  armies field now or are testing.

Small units are drawn enlarged so they can be read; the label says by how much (2X, 3X, 4X). The soldier beside them
is always true size.

## Machine AI, air

| ID | Unit | Real basis | What ours is |
|---|---|---|---|
| M-01 | Wasp, tactical quadrotor (3X) | Gun-carrying quadcopters (Songar class, general knowledge) | Four shrouded rotors on a faceted body, rotary gun on a belly gimbal with its drum, sensor strip |
| M-02 | Hornet, twin-engine attack drone | Bell V-247 unmanned tiltrotor (armed escort) | Same layout with the rotors swapped for two swivelling jet pods; chin gun, four missiles, V tail |
| M-03 | Reaper, autonomous gunship | Sikorsky S-97 Raider (rigid coaxial rotors plus pusher propeller) | No cockpit, stub wings with rocket pods, chin gun, twin tail |
| M-04 | Dreadwing, hunter-killer | Tailless lifting-body combat drones (general knowledge; the catalog has no picture for this one) | Arrowhead body, buried engines with flat exhaust slots, turned-down tips, six half-sunk weapons |
| M-05 | Wraith, covert infiltration drone (2X) | Ducted-fan hover drones (RQ-16 T-Hawk class) | Matt black core with one cold eye, a lift fan on each shoulder, three long blades that steer it and serve as legs; unarmed |
| M-06 | Raptor, delta-wing interceptor | Canard-delta fighters and unmanned fighter studies (general knowledge) | No canopy, canards, twin canted fins, sensor eyes in the nose |
| M-07 | Watcher, compact optical scout (4X) | Stabilised targeting-pod optics; indoor inspection drones | One big lens behind a glass nose, two small fans, steadying fins, a folding probe arm |
| M-08 | Oracle, spherical observation drone (3X) | All-round camera masts on ships | Armoured ball with a lens band all the way round, thruster pod each side, second sensor underneath, aerials |
| M-17 | Eclipse, advanced spherical drone (2X) | Ring-shrouded lift fans | Armoured core through a ring fan shroud, a gun pod each side |
| M-18 | Nemesis, next-gen combat platform | Twin-hull heavy lifters; naval rail gun trials (general knowledge) | Two hulls joined by a deck, four lift pods, a rail gun between the hulls |

## Machine AI, ground

| ID | Unit | Real basis | What ours is |
|---|---|---|---|
| M-09 | Mauler, heavy predatory machine | Ghost Robotics Vision 60 with the SPUR rifle (armed legged robot) | The same idea at rhino weight: arched armoured back, low ram head, tail counterweight, twin-gun turret and missiles on the shoulders |
| M-10 | Jackal, wheeled combat drone (2X) | Small robotic combat vehicles with hub motors | Narrow spine, a wheel on a swing arm at each corner, sensor head, twin cannon on one side and missiles on the other |
| M-11 | Leviathan, heavy autonomous tank | Ripsaw M5 and Milrem Type-X (unmanned, flat deck, remote turret) | Very low hull with no crew space, long gun, rotary cannon pod each side of the turret, hard-kill launchers, mast sight |
| M-12 | Crawler, all-terrain combat rover | Planetary-rover running gear (each wheel on its own arm and motor) | Six big airless wheels, faceted hull with lit sensor panels in place of windows, low turret |
| M-13 | Arachnid, armored spider tank | Six-legged walking machines (Mantis class, general knowledge) | Six legs round a low armoured body, gun turret on top |
| M-14 | Enforcer, humanoid combat unit (3X) | Electric humanoid robots (Atlas class, general knowledge) | Lean frame, no face, one sensor bar, battery pack with cooling fin, rifle built into the forearm |
| M-15 | Colossus, heavy bipedal walker | Tank turret on a hip ring; bird-leg walkers | Backward-bending legs that fold to lower the hull, one long gun, side cannon, roof missiles |
| M-16 | Harvester, ground logistics rover | Driverless PLS load-handling trucks | 8x8 with no cab, two containers, its own loading crane |

## Modern Human

| ID | Unit | Real basis | What ours is |
|---|---|---|---|
| AH-01 | Sentinel, tactical quadrotor (3X) | Field quadcopters flown by a soldier | Open propellers on an H frame, camera ball, two launch tubes, control aerial |
| AH-02 | Overlord, heavy VTOL gunship | AC-130 side-firing gunship; quad tiltrotor studies (general knowledge) | Four tilting ducted fans on two wings, flight deck, howitzer and two cannon out of the left side |
| AH-03 | Falcon, supersonic interceptor | Current twin-tail fighters (general knowledge) | Crewed, glass canopy, twin fins, missiles under the wings |
| AH-04 | Tempest, delta-wing interceptor | Tailless delta sixth-generation studies (general knowledge) | Crewed delta with one fin and a canopy |
| AH-05 | Panthera, mechanical panther (3X) | Running robots (MIT Cheetah class, general knowledge) | Flexing spine, motors at the shoulders, balance tail, cameras for a face; scout |
| AH-06 | Bastion, wheeled combat drone (2X) | Rheinmetall Mission Master (eight-wheel squad robot) | Machine gun on a remote mount and an armour plate each side that swings up as walking cover |
| AH-07 | Aegis, humanoid combat unit (3X) | Same class of humanoid as the Enforcer | Heavier limbs, full-height shield on the left arm, carbine, camera visor |
| AH-08 | Mule, ground logistics rover (2X) | US Army S-MET (eight-wheel robot carrying 1,000 lb for a squad) | Flat deck with rails, cases and cans, rolled stretcher, follow-me lamp |
| AH-09 | Lifeline, flying medical assistant | Tactical Robotics Cormorant (internal lift fans, carries two casualties) | Lift fans inside the body, two thrusters, a closed stretcher pod each side, red cross |
| AH-10 | Guardian, mobile shield drone (2X) | Hexacopters; the shield is the game's own invention | Six-rotor drone carrying a projector that throws a curved field wall |

## Open points for the owner

1. **Name clashes.** M-05 WRAITH and M-11 LEVIATHAN share names with the MB borers Wraith and Leviathan. AH-08 MULE
   shares a name with the Exo Mule. "Tempest" is the name of a real fighter programme.
2. **Factions.** The game code has no "Machine AI" or "Modern Human" faction yet. Which existing or new factions
   these units belong to is not decided here.
3. **Two catalog pictures were not designed**: the heavy cargo VTOL drone and the compact tracked combat drone. The
   catalog lists them as extra references, not approved designs.
4. **Enlarged drawings.** Units marked 2X, 3X or 4X are drawn larger than true size. The final sprites would be at
   true size unless you want them bigger in game.
5. **One facing only.** These are design sheets. Full facing sets come after approval.
6. **Shared concepts.** Where the catalog gives one picture to both factions (01B, 04D, 09B, 11C, 13B) the two
   variants are deliberately different machines, as the catalog requires.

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
