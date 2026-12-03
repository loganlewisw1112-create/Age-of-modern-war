# G12 slice 5a: Machine redraws, second pass (proposal, awaiting owner approval)

Owner review of the first sheets, 2026-12-03:

- **Gorilla Brute**: liked. Wanted more detail and more working features. Done below.
- **Ember Hound, Reef Lurker**: struck from the roster. Both definitions are removed from
  `content/g71/defs_g71_hive9_roster.json`.
- **Everything else**: not approved. Redesigned from scratch after looking at real machines and reference pictures.

Nothing here is in the game. Sprite sets, wrecks and icons follow only after approval.

- Sheets: `contact/machine_redraw_1.png`, `contact/machine_redraw_2.png`, outlines `contact/machine_redraw_outlines.png`
- Models: `tools/art/g12_machine_models.gd`. Sheet script: `tools/art/g12_machine_designs.gd`
- Closest pair of outlines: Forge Node and Nanite Ram, 0.76 overlap (both long tracked hulls with an arm).

## What the research looked at

Picture searches and articles on: robot combat vehicles (Ripsaw M5, Type-X, THeMIS, Uran-9), the 2S4 Tyulpan heavy
mortar, breaching vehicles (Keiler NG, M1150, Terrier), the Krasukha-4 jammer, cabless haul trucks (Scania AXL,
Volvo TA15), container workshops that print metal parts, scrap shredders and shears, pack-mule and inspection
quadrupeds (LS3, Spot, Vision 60), jumping robots (Salto), spider and artillery walker concept sheets, hover-craft
concept sheets, interceptor drones (Roadrunner, Coyote, Anvil) and the Festo dragonfly robot. Ideas and layouts
were taken from these; no design is a copy of one.

## The designs

| Definition | Design | Draws on | Working features shown |
|---|---|---|---|
| g71_m_brute | Knuckle-walker, shape as approved | (owner-approved shape) | Piston-hammer fists with ram plates, elbow rams, layered shoulder plates, belt-fed shoulder gun with ammunition drum, six smoke dischargers, glowing chest grille, exhaust stacks, knee guards, toe claws |
| g71_m_forge_node | Low carrier, two welding arms arched over a build table | Container workshops that weld parts up layer by layer; car-plant robot arms | Half-built hull on the table, wire spools, open clamshell roof, radiator bank, four track pods |
| g71_m_gravity_mortar | Long tube hinged at the stern, base plate on the ground | 2S4 Tyulpan | Five accelerator rings, two raising rams, shell carousel, loading tray |
| g71_m_nanite_ram | Full-width V plough, two line-charge launchers, ripper arm | Keiler NG, M1150 | Plough tines, push arms and rams, nanite spray heads behind the plough |
| g71_m_reclaimer | Crab-like: shear claw, grab claw, maw, smelter hump | Scrap shears, grabs, shredders | Two toothed drums, glowing pour slots, stack, print cradle at the back; amber marks kept |
| m_artillery_node | Six-wheel rover with a six-tube revolver mortar | Rover rocker suspension; revolver launchers | Tube ring on trunnions, ground plate on rams |
| m_ew_node | Turning jammer head with three dishes | Krasukha-4 | Four outrigger jacks, lattice mast with ring array, generator |
| m_hauler | Cabless tipper | Scania AXL, Volvo TA15 | Sensor wedge nose, ribbed tub on tipping rams, loader arm with clam bucket |
| m_siege_crawler | Flat wedge hull, long gun in a rear cradle | Robot-tank studies | Four track pods, round drum behind the breech, stern spades, sensor mast |
| g71_m_vault_spider | Spider with oversized spring hind legs | Salto jumping robot; jumping spiders | Coil packs on the jump legs, four walking legs, eye cluster, twin chin guns |
| g71_m_mega_walker | Crab stance, hull hung below the knees | Crane outriggers; walker concept sheets | Armoured thighs, leg rams, three-claw feet, twin long guns, missile rack, spine radiators, chin gun |
| m_repair_bot | Dog-legged quadruped with one arm | Spot with arm, ANYmal | Welding head, tool pack, beacon |
| m_maint_swarm | Walking nest box with four tool drones | Box launchers for quadcopters (Anvil) | Open lids, six charging cells, drones with tool arms |
| m_munitions_drone | Four-legged pack mule | LS3 | Shell racks as panniers with rounds showing, tube guard, sensor head on a neck |
| m_breacher_crawler | Three armour shells over ten legs | Woodlice; sapper frame charges | Square frame charge held upright on two arms |
| m_captain | Tall bird-legged command machine | Wading birds; airborne radar aircraft | Sensor halo, four swept aerial vanes, long gun arm, designator hand |
| g71_m_arc_skimmer | Manta hull with a forked prow | Tuning forks; catamarans | Arc between the tines, lift rings underneath, thrust fins |
| m_interceptor_swarm | Three cross-finned interceptors | Roadrunner, Coyote | Four fins in a cross, nose vanes, twin engines, seeker eye |
| m_mimic_drone | Lift fan in a ring with six projector petals | Shrouded-fan drones | Petals that throw the false picture, warhead pod under the hub |
| g71_m_signal_wasp | Four-winged relay scout | Festo dragonfly robot | Two wing pairs, segmented aerial tail, sensor head, relay dish |

Not changed (they keep the picture they have): m_tracked, m_lancer, m_swarm, m_drone, m_scout_crawler,
m_coordinator, m_drone_carrier, m_hydro_skiff, m_walker, g7_m_packhunter, m_hover_tank.

## Knock-on from striking the two units

`tests/test_hive9.gd::test_catalog_ge_60` now fails. It requires at least 60 Machine units in the G7.1 catalog and
the two removals take it below that. The limit was left alone (it is a pass/fail rule): the owner should say
whether the number comes down to match, or two new Machine units take the empty places.
