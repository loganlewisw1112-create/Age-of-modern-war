# G12 slice 5a: Machine redraws, third pass

All 17 designs are approved and in the game (see "In the game" below).

- Sheets: `contact/machine_redraw_3_changed.png` (the six designs changed in this pass, for review),
  `contact/machine_redraw_1.png`, `contact/machine_redraw_2.png` (all 17), outlines `contact/machine_redraw_outlines.png`
- Models: `tools/art/g12_machine_models.gd`. Sheet script: `tools/art/g12_machine_designs.gd`
- Closest pair of outlines: Forge Node and Nanite Ram, 0.69 overlap.

## Owner reviews, 2026-12-03

**First review.** Gorilla Brute liked (wanted more detail). Ember Hound and Reef Lurker struck from the roster.
Everything else rejected and redesigned after reference research.

**Second review.** Approved as drawn: Forge Node, Gravity Mortar, Reclaimer, Artillery Node, EW Node, Cargo
Hauler, Vault Spider, Mega Siege Walker, Repair Bot, Arc Skimmer, Interceptor Swarm. The rest:

| Unit | Owner said | Done in this pass |
|---|---|---|
| Gorilla Brute | No guns or projectiles; the fists are the weapon | Shoulder cannon, belt feed, ammunition drum and smoke dischargers removed. Two pressure bottles on the back feed the fist rams |
| Nanite Ram | Needs a better, more functional ripper arm | New excavator boom on a turntable ending in a two-jaw shear |
| Maintenance Swarm | Complete rethink | New design, below |
| Munitions Drone | Complete rethink | New design, below |
| Breacher Crawler | Complete rethink; looked like a cockroach | New design, below; no legs, no shells |
| Captain Node | Make it look like the Machines' hero soldier | New design, below |
| Siege Crawler | Struck | Removed from the game (see "Units struck") |
| Signal Wasp | Struck | Removed from the game |
| Mimic Drone | Struck | Taken off the build list (see "Units struck") |

**Third review.** All six approved, with three changes, all done:

- Captain Node: the red crest and the aerial are removed. Nothing stands above the helmet.
- Gorilla Brute: its attack is to stand up on its hind legs and slam a wall with its fists, or slam the ground
  and throw units back. The fire frame is now the reared-up pose. Rule: `sim/systems/brute12.gd`, unit key
  `slam12`. A blow that lands on a unit throws every enemy soldier (and other body light enough to be thrown)
  within 2.5 tiles (Alpha 3.0) away from the Brute, up to 9 m (Alpha 11 m) at the centre and 3 m (4 m) at the
  edge; they land with the usual fall damage and knock-down. A blow on a building throws nobody. The Brute no
  longer has an ammunition count. Test: `tests/test_brute12.gd`.
  Effect: a ground slam draws two dust rings that spread to the throw radius plus dust puffs round it; a wall
  slam draws a dust puff (`presentation/view/fx_layer.gd`). Not yet watched in a running match.
  Not done: vehicles and squads are not pushed; the weapon is still of class "cannon" in the damage table.

## The six designs changed in the third pass

| Definition | Design | Draws on | Working features shown |
|---|---|---|---|
| g71_m_brute | Knuckle-walker, shape as approved, no guns | (owner-approved shape) | Piston-hammer fists with ram plates, elbow rams, pressure bottles and hoses for the fists, layered shoulder plates, glowing chest grille, exhaust stacks, knee guards, toe claws |
| g71_m_nanite_ram | Full-width V plough, two line-charge launchers, ripper boom | Keiler NG, M1150; excavator demolition shears | Boom on a turntable with two boom rams and a stick ram; shear head with a hooked fixed jaw that is driven into the wall and a moving jaw on its own ram, with teeth; plough tines, nanite spray heads |
| m_maint_swarm | Six-wheeled tender with a tilted rack of six charging cells; three ball-cage drones | Wheeled carriers that launch drones from a rack of cells; ball-cage inspection drones | Lit cells for the drones at home, tool-swap arm, spares bin, homing mast; each drone is one fan inside hoops with a tool stinger |
| m_munitions_drone | Tracked sled with three ammunition cassettes and a conveyor boom | Tracked resupply robots; ammunition vehicles that feed a gun over a conveyor arm | Cassettes with shell noses showing, cradle rails, tower and boom on two rams, rounds riding the belt, drop chute at the end |
| m_breacher_crawler | Small tracked demolition robot with a boom larger than itself | Remote demolition robots (Brokk) | Four outriggers planted, three-part boom, shaped charge on stand-off legs, hydraulic breaker beside it, split blast shield, four spare charges on the deck, camera mast |
| m_captain | Armoured two-legged commander, half as tall again as a soldier | Heavy armoured infantry concept work in general; plate armour (gorget, tassets, greaves) | Wedge helmet with one red eye slit and no crest, lit chest chevron, layered shoulder plates with rank bars, mantle of armour slats down the back, twin-rail rifle, forearm shield |

Pictures looked at for this pass (picture searches only, no pages opened): armoured robot soldier and commander
concept art, Brokk demolition robots, wheeled and tracked carriers that launch drone swarms, ammunition resupply
ground robots, excavator demolition shears. Layouts and ideas were taken from these; no design copies one.

## In the game

`tools/art/g12_machine_redraw.gd` builds the sprite sets for the approved designs into `assets/art/g12_machine/`:
8 facings, team mask, burnt wreck, command icon (17 units); vehicles have idle / move / fire / two track frames, walkers
idle / two walk frames / fire, the Interceptor Swarm the aircraft set with ground shadows; the six units that do
a job (Forge Node, Reclaimer, Hauler, Repair Bot, Maintenance Swarm, Munitions Drone) also have a work frame. The group is merged last by
`presentation/art/art_catalog.gd` and replaces the older picture, wreck and icon of the same definition. Game-size
sheet: `contact/machine_redraw_game.png`.

Five are drawn smaller than the design so the picture stays near the space the unit takes up on the map:
Mega Siege Walker 0.6, Hauler 0.7, Arc Skimmer 0.75, Reclaimer 0.8, Vault Spider 0.85. The others are true size.

To add a design after approval: put its definition id in `APPROVED` in `g12_machine_redraw.gd`, run that script,
then `tools/art/muzzle7_gen.gd`.

## Approved in the second review (unchanged)

| Definition | Design | Draws on |
|---|---|---|
| g71_m_forge_node | Low carrier, two welding arms arched over a build table | Container workshops that weld parts up layer by layer; car-plant robot arms |
| g71_m_gravity_mortar | Long tube hinged at the stern, base plate on the ground | 2S4 Tyulpan |
| g71_m_reclaimer | Crab-like: shear claw, grab claw, maw, smelter hump | Scrap shears, grabs, shredders |
| m_artillery_node | Six-wheel rover with a six-tube revolver mortar | Rover rocker suspension; revolver launchers |
| m_ew_node | Turning jammer head with three dishes | Krasukha-4 |
| m_hauler | Cabless tipper | Scania AXL, Volvo TA15 |
| g71_m_vault_spider | Spider with oversized spring hind legs | Salto jumping robot; jumping spiders |
| g71_m_mega_walker | Crab stance, hull hung below the knees | Crane outriggers; walker concept sheets |
| m_repair_bot | Dog-legged quadruped with one arm | Spot with arm, ANYmal |
| g71_m_arc_skimmer | Manta hull with a forked prow | Tuning forks; catamarans |
| m_interceptor_swarm | Three cross-finned interceptors | Roadrunner, Coyote |

Not changed (they keep the picture they have): m_tracked, m_lancer, m_swarm, m_drone, m_scout_crawler,
m_coordinator, m_drone_carrier, m_hydro_skiff, m_walker, g7_m_packhunter, m_hover_tank.

## Units struck, and what that changed

- **Ember Hound, Reef Lurker, Signal Wasp**: definitions deleted from `content/g71/defs_g71_hive9_roster.json`.
- **Siege Crawler**: definition and production entry deleted. Also removed from the Crawler Works build list, the
  traverse-rate table and the parts table. Two places needed a replacement:
  - Machine Stage 7 roles: "heavy" and "antitank" fall back to the Walker (the base role); "artillery" is the
    Artillery Node again.
  - Siege Array company: was 4 Siege Crawlers, 4 Artillery Nodes, 3 Tracked. Now 6 Artillery Nodes, 5 Tracked
    (same head count of 15). Owner may want a different mix.
- **Mimic Drone**: taken off the Launch Rail production list and the Stage 10 unlock list, so no side can build
  it. Its definition is kept and marked retired, because the disguise rule in `sim/systems/machine_g6.gd` and
  three tests (`test_machine_g6`, `test_view6`, `test_roof7`) are written against it. Deleting the definition
  means deleting that rule and those test cases; that is a separate decision.

Tests changed to match the roster (each change mirrors an owner-ordered removal, none loosens a limit):

- `tests/test_stage10.gd`: Mimic Drone removed from the expected Machine Stage 10 unlock list.
- `tests/test_content_g6.gd`: Mimic Drone is on a `RETIRED` list; the test now checks that nothing produces it.
- `tests/art_unique12_known.json`: Siege Crawler removed, and the three units that had shared its picture
  (g7_m_packhunter, m_drone_carrier, m_hydro_skiff), as the test itself requires when an entry stops sharing.

Still failing, left for the owner:

- `tests/test_hive9.gd::test_catalog_ge_60` requires at least 60 Machine units in the G7.1 catalog. The removals
  take it below that. The limit was not touched: either the number comes down, or new Machine units fill the
  places.

