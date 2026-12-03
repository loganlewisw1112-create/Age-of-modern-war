# G12 slice 5a: Machine redraws (proposal, awaiting owner approval)

22 Machine definitions shared a picture with another definition (`G12_ART_BACKLOG.md`, Rank 1). Each now has its
own design. These are design sheets only: nothing is wired into the game until the owner approves.

- Sheets: `contact/machine_redraw_1.png`, `contact/machine_redraw_2.png`, outlines `contact/machine_redraw_outlines.png`
- Models: `tools/art/g12_machine_models.gd`. Sheet script: `tools/art/g12_machine_designs.gd`
- Closest pair of outlines: Nanite Ram and Reclaimer, 0.70 overlap (both are long tracked hulls; the ram has the
  wedge and boom, the Reclaimer the intake, arms and printer stack).

| Definition | Design | Why it looks like this |
|---|---|---|
| g71_m_forge_node | Four-axle carrier with an open printing bay | A gantry runs over the bed and prints a hull; feedstock drums at the back, repair arm on the side |
| g71_m_gravity_mortar | Tracked carrier, one short fat tube on a turntable | Steep tube with recuperators, drum magazine, recoil spade at the back |
| g71_m_nanite_ram | Tracked wedge with a charge boom | Plough nose splits the wall; the boom sets the charge off against it first |
| g71_m_reclaimer | Tracked hull with a toothed intake | Two shredder rollers, grab arms to drag scrap in, printer stack at the back; amber marks kept |
| m_artillery_node | Light six-wheeler, twin mortar tubes | Four outrigger feet take the recoil a light chassis cannot |
| m_ew_node | Small four-wheeler that is mostly mast | Telescopic mast, two array panels, a dish, whip aerials |
| m_hauler | Six-wheel tipper | Open tub with a load, loading scoop at the nose, no weapon |
| m_siege_crawler | Casemate assault gun | No turret: long gun in a sloped casemate, wide tracks, rear spades, side ammunition bins |
| g71_m_brute | Knuckle-walker | Forearms as thick as the body with slab fists for walls; one cannon on the shoulder |
| g71_m_vault_spider | Four long spring legs over a small body | Legs fold high so it can crouch and jump a wall; twin chin guns |
| m_repair_bot | Small four-legged tool carrier | Welding arm, tool rack, beacon |
| m_maint_swarm | Dock cart with three tool drones | The cart carries power and spares; the drones do the work |
| m_munitions_drone | Six-legged pack carrier | Two rows of ammunition cans on its back |
| m_breacher_crawler | Flat six-legged crawler | Holds one shaped charge in two front arms |
| m_captain | Slim two-legged command machine | Fan of aerials, link panel on the back, one light laser |
| g71_m_mega_walker | Four-legged gun platform | Hull stands above a tank so the siege gun clears walls; counterweight behind |
| g71_m_ember_hound | Lean running quadruped | Glowing heat vents down the spine, jaw laser, whip aerial tail |
| g71_m_arc_skimmer | Twin-pod hover sled | Catamaran layout for fast turns; bridge gun, arc prongs on each pod |
| m_interceptor_swarm | Three dart interceptors | Leader and two wingmen fly as one unit |
| m_mimic_drone | Ducted disc | One shrouded fan, projector panels round the rim, dive spike under the hub |
| g71_m_signal_wasp | Dragonfly-layout scout | Four small rotors, long tail boom with the relay dish |
| g71_m_reef_lurker | Awash ambush boat | Flat arrow hull barely above the water, forward laser, thin sensor mast |

Not changed (they keep the picture they have): m_tracked, m_lancer, m_swarm, m_drone, m_scout_crawler,
m_coordinator, m_drone_carrier, m_hydro_skiff, m_walker, g7_m_packhunter, m_hover_tank.

After approval: sprite sets, wrecks and icons for all 22, wired into the art catalog, with
`tests/test_art_unique12.gd` extended to cover them.
