# G12 audit 1 — which definitions share a sprite

**Status:** audit only, 2026-12-02, on `g12-scope` (cut from `6389ead2`). Nothing in the game was changed. Feeds [the G12 first-slice scope](../G12_FIRST_SLICE_SCOPE.md).

## What was checked

Every unit and building definition the game loads (`content/units.json`, `content/buildings.json` and the fragments in `content/g4`, `g5`, `g6`, `g7`, `g71`, `g10`, merged the way `sim/content.gd` merges them) was resolved to the image the game draws for it, following `presentation/art/art_catalog.gd`: the base manifest, then each art group's manifest (new ids only, except `g71_hive9`, which overrides), then the aliases in `assets/art/shared_roster.json`. Two definitions count as sharing when their main image (unit sheet, or a building's `built` state) is byte-for-byte the same picture, whether through one file or through identical copies.

The full list of all 543 definitions with the sprite each one draws is in [g12_art_roster.csv](g12_art_roster.csv).

## Counts

| | Definitions | Draw a picture another definition also draws | New sprites needed to make them unique |
|---|---|---|---|
| Buildings | 185 | 37 | 21 (plus 1, see note) |
| Infantry | 142 | 58 | 32 |
| Ground vehicles | 135 | 53 | 33 |
| Aircraft | 59 | 22 | 11 |
| Ships | 22 | 2 | 1 |
| **Total** | **543** | **172, in 74 groups** | **98 (plus 1)** |

"New sprites needed" keeps one definition per group on the existing picture and redraws the rest.

Where the 98 come from:

| How the sharing happens | Count | Who |
|---|---|---|
| `shared_roster.json` alias (the borrowed-sprite list) | 54 | All Human A: 43 Counter-Ghost (`a_cg_*`) entries, seven G7.1 entries, the three MB borers and the UNDERSTRIKE entrance. By type: 20 buildings, 14 infantry, 13 vehicles, 7 aircraft |
| The art group's own manifest points a second id at the same picture (`alias_of`) | 18 | Human B Counter-Nanite teams and APCs mirror Human A's (`g7_b_cn_*`, `g7_b_op_*`), plus the suit gunner |
| Separate files with identical pixels, or two manifest entries naming one file | 26 | 22 Machine units in `g71_hive9` (one "node" picture serves eight definitions), `g7_fac_engineer` and `g7_b_fac_engineer` reusing the engineer and crew sheets, `cn_vanta_b`, `x_patron_office` |

Note: the 55th alias, `a_cg_bulwark_apc_shed`, borrows the Counter-Nanite facility's garage prop (`g7_cn_garage`), which no other definition draws, so it does not appear in the table below. It is still a borrowed picture and counts toward the owner's 55.

One definition has no sprite entry at all: `bridge_span`, which is drawn by the bridge overlay code instead.

## Table 1 — definitions that draw the same picture

Groups 1–47 are the `shared_roster.json` entries; the rest were found by comparing pictures.

| # | Sprite (original owner) | Class | Faction | Also drawn as | How it is shared | New sprites needed |
|---|---|---|---|---|---|---|
| 1 | `a_attack_heli` (art/g5_air/units/a_attack_heli.png) | aircraft | human_a | `a_cg_watch_rotor` | shared_roster alias | 1 |
| 2 | `a_drone_recon` (art/g5_units/units/a_drone_recon.png) | aircraft | human_a | `a_cg_sensor_drone` | shared_roster alias | 1 |
| 3 | `a_drone_strike` (art/g5_units/units/a_drone_strike.png) | aircraft | human_a | `a_cg_shade_dart` | shared_roster alias | 1 |
| 4 | `a_g71_medevac_heli` (art/g71_cn/units/a_g71_medevac_heli.png) | aircraft | human_a | `a_cg_medevac_hook` | shared_roster alias | 1 |
| 5 | `a_interceptor` (art/g5_air/units/a_interceptor.png) | aircraft | human_a | `a_cg_cap_knife` | shared_roster alias | 1 |
| 6 | `a_vtol_dropship` (art/g5_air/units/a_vtol_dropship.png) | aircraft | human_a | `a_cg_qrf_vtol` | shared_roster alias | 1 |
| 7 | `g7_a_fpv` (art/drone7/units/g7_a_fpv.png) | aircraft | human_a | `a_cg_decoy_flare` | shared_roster alias | 1 |
| 8 | `a_airfield` (art/g5_bld/buildings/a_airfield_rot_0.png) | building | human_a | `a_cg_shade_dart_pad` | shared_roster alias | 1 |
| 9 | `a_atgm_bunker` (art/g6_bld/buildings/a_atgm_bunker_rot_0.png) | building | human_a | `a_cg_seismic_bay` | shared_roster alias | 1 |
| 10 | `a_drone_cc` (art/g6_bld/buildings/a_drone_cc_rot_0.png) | building | human_a | `a_cg_drone_cage`, `a_cg_ugv_nest` | shared_roster alias | 2 |
| 11 | `a_exo_garage` (art/g6_bld/buildings/a_exo_garage_rot_0.png) | building | human_a | `a_cg_cage_dock`, `a_cg_suit_cage`, `a_cg_workshop` | shared_roster alias | 3 |
| 12 | `a_fob` (art/g6_bld/buildings/a_fob_rot_0.png) | building | human_a | `a_g71_shield_dome` | shared_roster alias | 1 |
| 13 | `a_forward_helipad` (art/g5_bld/buildings/a_forward_helipad_built.png) | building | human_a | `a_cg_medevac_helipad` | shared_roster alias | 1 |
| 14 | `a_forward_strip` (art/g5_bld/buildings/a_forward_strip_rot_0.png) | building | human_a | `a_cg_cap_strip`, `a_cg_insert_vtol_pad` | shared_roster alias | 2 |
| 15 | `a_hangar_heavy` (art/g5_bld/buildings/a_hangar_heavy_lvl_0.png) | building | human_a | `a_cg_mule_stall` | shared_roster alias | 1 |
| 16 | `a_hangar_light` (art/g5_bld/buildings/a_hangar_light_lvl_0.png) | building | human_a | `a_cg_ghost_runner_bay` | shared_roster alias | 1 |
| 17 | `a_helipad` (art/g5_bld/buildings/a_helipad_built.png) | building | human_a | `a_cg_watch_helipad` | shared_roster alias | 1 |
| 18 | `a_repair_bay` (art/g6_bld/buildings/a_repair_bay_rot_0.png) | building | human_a | `a_cg_ward_coach_house` | shared_roster alias | 1 |
| 19 | `depot` (generated/buildings/depot_built.png) | building | human_a | `a_cg_kennel_annex` | shared_roster alias | 1 |
| 20 | `guard_tower` (generated/buildings/guard_tower_built.png) | building | human_a | `a_g71_searchlight` | shared_roster alias | 1 |
| 21 | `motor_pool` (generated/buildings/motor_pool_built.png) | building | human_a | `a_cg_garage`, `a_understrike_entrance` | shared_roster alias | 2 |
| 22 | `research_station` (generated/buildings/research_station_built.png) | building | human_a | `a_cg_command` | shared_roster alias | 1 |
| 23 | `a_combat_engineer` (generated/units/a_combat_engineer.png) | infantry | human_a | `a_cg_killswitch_tech` | shared_roster alias | 1 |
| 24 | `a_eod` (art/g6_units/units/a_eod.png) | infantry | human_a | `a_cg_seismic_sapper` | shared_roster alias | 1 |
| 25 | `a_jtac` (art/g6_units/units/a_jtac.png) | infantry | human_a | `a_cg_recon`, `a_g71_dust_operator` | shared_roster alias | 2 |
| 26 | `a_manpads` (art/g6_units/units/a_manpads.png) | infantry | human_a | `a_cg_night_watch` | shared_roster alias | 1 |
| 27 | `engineer` (generated/units/engineer.png) | infantry | human_a | `a_cg_recovery`, `g7_fac_engineer` | shared_roster alias; manifest entry reuses the same image | 2 |
| 28 | `g71_wall_sentinel` (art/g71_fleet/units/g71_wall_sentinel.png) | infantry | human_a | `a_cg_spider_killer` | shared_roster alias | 1 |
| 29 | `g7_cns_aegis` (art/g7_cnsuits/units/g7_cns_aegis.png) | infantry | human_a | `a_cg_ward_prime` | shared_roster alias | 1 |
| 30 | `g7_cns_bastion` (art/g7_cnsuits/units/g7_cns_bastion.png) | infantry | human_a | `a_cg_breach` | shared_roster alias | 1 |
| 31 | `g7_cns_breaker` (art/g7_cnsuits/units/g7_cns_breaker.png) | infantry | human_a | `a_cg_intercept` | shared_roster alias | 1 |
| 32 | `g7_op_hunter` (art/g7_cn/units/g7_op_hunter.png) | infantry | human_a | `a_cg_hound_handler`, `a_cg_ward_shadow`, `g7_b_op_hunter` | shared_roster alias; manifest alias_of | 3 |
| 33 | `g7_sent_arc` (art/g7_sentinels/units/g7_sent_arc.png) | infantry | human_a | `a_g71_plasma_gunner` | shared_roster alias | 1 |
| 34 | `g7_sent_marksman` (art/g7_sentinels/units/g7_sent_marksman.png) | infantry | human_a | `a_g71_coilgunner` | shared_roster alias | 1 |
| 35 | `a_apc` (generated/units/a_apc.png) | vehicle | human_a | `a_cg_seismic_crawler` | shared_roster alias | 1 |
| 36 | `a_exo_rifle` (art/g6_units/units/a_exo_rifle.png) | vehicle | human_a | `a_g71_light_mech` | shared_roster alias | 1 |
| 37 | `a_exo_trooper` (art/g6_units/units/a_exo_trooper.png) | vehicle | human_a | `a_g71_heavy_mech` | shared_roster alias | 1 |
| 38 | `a_g71_breacher` (art/g71_defences/units/a_g71_breacher.png) | vehicle | human_a | `a_mb_atlas` | shared_roster alias | 1 |
| 39 | `a_g71_maint_drone` (art/g71_defences/units/a_g71_maint_drone.png) | vehicle | human_a | `a_cg_exo_mule` | shared_roster alias | 1 |
| 40 | `a_mine_clearer` (art/g6_units/units/a_mine_clearer.png) | vehicle | human_a | `a_mb_delver` | shared_roster alias | 1 |
| 41 | `a_ugv` (art/g6_units/units/a_ugv.png) | vehicle | human_a | `a_cg_ghost_runner` | shared_roster alias | 1 |
| 42 | `b_recovery_truck` (generated/units/b_recovery_truck.png) | vehicle | human_b | `a_cg_suit_cage_truck` | shared_roster alias | 1 |
| 43 | `g71_robot_dog` (art/g71_fleet/units/g71_robot_dog.png) | vehicle | human_a | `a_cg_tracker` | shared_roster alias | 1 |
| 44 | `g7_cn_strike_apc` (art/g7_cn/units/g7_cn_strike_apc.png) | vehicle | human_a | `a_cg_apc`, `g7_b_cn_strike_apc` | shared_roster alias; manifest alias_of | 2 |
| 45 | `g7_op_tactical_apc` (art/g7_cn/units/g7_op_tactical_apc.png) | vehicle | human_a | `a_cg_ward_coach`, `g7_b_op_tactical_apc` | shared_roster alias; manifest alias_of | 2 |
| 46 | `ifv` (generated/units/ifv.png) | vehicle | human_a | `a_mb_wraith` | shared_roster alias | 1 |
| 47 | `x_ghost_runner` (art/g10_coalition/units/x_ghost_runner.png) | vehicle | shadow_coalition | `a_cg_net_ugv` | shared_roster alias | 1 |
| 48 | `g7_cn_deploy` (art/g7_cn/units/g7_cn_deploy.png) | infantry | human_a | `g7_b_cn_deploy` | manifest alias_of | 1 |
| 49 | `g7_cn_ew` (art/g7_cn/units/g7_cn_ew.png) | infantry | human_a | `g7_b_cn_ew` | manifest alias_of | 1 |
| 50 | `g7_cn_gunner` (art/g7_cn/units/g7_cn_gunner.png) | infantry | human_a | `g7_b_cn_gunner`, `g7_b_cns_gunner`, `g7_cns_gunner` | manifest alias_of | 3 |
| 51 | `g7_cn_medic` (art/g7_cn/units/g7_cn_medic.png) | infantry | human_a | `g7_b_cn_medic` | manifest alias_of | 1 |
| 52 | `g7_cn_radio` (art/g7_cn/units/g7_cn_radio.png) | infantry | human_a | `g7_b_cn_radio` | manifest alias_of | 1 |
| 53 | `g7_cn_scanner` (art/g7_cn/units/g7_cn_scanner.png) | infantry | human_a | `g7_b_cn_scanner` | manifest alias_of | 1 |
| 54 | `g7_cn_team_leader` (art/g7_cn/units/g7_cn_team_leader.png) | infantry | human_a | `g7_b_cn_team_leader` | manifest alias_of | 1 |
| 55 | `g7_op_antidrone` (art/g7_cn/units/g7_op_antidrone.png) | infantry | human_a | `g7_b_op_antidrone` | manifest alias_of | 1 |
| 56 | `g7_op_emp` (art/g7_cn/units/g7_op_emp.png) | infantry | human_a | `g7_b_op_emp` | manifest alias_of | 1 |
| 57 | `g7_op_leader` (art/g7_cn/units/g7_op_leader.png) | infantry | human_a | `g7_b_op_leader` | manifest alias_of | 1 |
| 58 | `g7_op_marksman` (art/g7_cn/units/g7_op_marksman.png) | infantry | human_a | `g7_b_op_marksman` | manifest alias_of | 1 |
| 59 | `g7_op_medic` (art/g7_cn/units/g7_op_medic.png) | infantry | human_a | `g7_b_op_medic` | manifest alias_of | 1 |
| 60 | `g7_op_purge` (art/g7_cn/units/g7_op_purge.png) | infantry | human_a | `g7_b_op_purge` | manifest alias_of | 1 |
| 61 | `cn_vanta_a` (art/g7_vanta/units/g7_vanta_cannon_missiles_flares.png) | aircraft | human_a | `cn_vanta_b` | manifest entry reuses the same image | 1 |
| 62 | `g71_m_signal_wasp` (art/g71_hive9/units/g71_m_signal_wasp.png) | aircraft | machine | `m_drone_carrier` | manifest entry reuses the same image | 1 |
| 63 | `m_drone` (art/g71_hive9/units/m_drone.png) | aircraft | machine | `m_mimic_drone`, `m_munitions_drone` | manifest entry reuses the same image | 2 |
| 64 | `m_interceptor_swarm` (art/g71_hive9/units/m_interceptor_swarm.png) | aircraft | machine | `m_maint_swarm`, `m_swarm` | manifest entry reuses the same image | 2 |
| 65 | `x_apex_patron_desk` (art/g10_coalition/buildings/x_apex_patron_desk/rot_0.png) | building | shadow_coalition | `x_patron_office` | manifest entry reuses the same image | 1 |
| 66 | `b_crew` (generated/units/b_crew.png) | infantry | human_b | `g7_b_fac_engineer` | manifest entry reuses the same image | 1 |
| 67 | `g71_m_reef_lurker` (art/g71_hive9/units/g71_m_reef_lurker.png) | ship | machine | `m_hydro_skiff` | manifest entry reuses the same image | 1 |
| 68 | `g71_m_arc_skimmer` (art/g71_hive9/units/g71_m_arc_skimmer.png) | vehicle | machine | `m_hover_tank` | manifest entry reuses the same image | 1 |
| 69 | `g71_m_brute` (art/g71_hive9/units/g71_m_brute.png) | vehicle | machine | `g71_m_vault_spider`, `m_lancer`, `m_repair_bot` | manifest entry reuses the same image | 3 |
| 70 | `g71_m_ember_hound` (art/g71_hive9/units/g71_m_ember_hound.png) | vehicle | machine | `g7_m_packhunter` | manifest entry reuses the same image | 1 |
| 71 | `g71_m_forge_node` (art/g71_hive9/units/g71_m_forge_node.png) | vehicle | machine | `g71_m_gravity_mortar`, `g71_m_nanite_ram`, `g71_m_reclaimer`, `m_artillery_node`, `m_ew_node`, `m_hauler`, `m_tracked` | manifest entry reuses the same image | 7 |
| 72 | `g71_m_mega_walker` (art/g71_hive9/units/g71_m_mega_walker.png) | vehicle | machine | `m_walker` | manifest entry reuses the same image | 1 |
| 73 | `m_breacher_crawler` (art/g71_hive9/units/m_breacher_crawler.png) | vehicle | machine | `m_scout_crawler`, `m_siege_crawler` | manifest entry reuses the same image | 2 |
| 74 | `m_captain` (art/g71_hive9/units/m_captain.png) | vehicle | machine | `m_coordinator` | manifest entry reuses the same image | 1 |

## Table 2 — same outline, different colours or detail (first look at "the rest")

The owner's rule gives every vehicle and building its own outline. These 28 groups have pixel-identical outlines but different colouring or surface detail, so the check above does not catch them. Making each one unique means about 43 more redraws: 25 buildings, vehicles and aircraft that break the outline rule outright, and 18 infantry, which are allowed to share body proportions but should be checked for clearly different gear, weapon and pose. ` = ` joins definitions that are already in Table 1 together.

| # | Class | Definitions with one outline, different colours or detail |
|---|---|---|
| 1 | aircraft | `a_attack_heli` = `a_cg_watch_rotor` / `a_g71_conductor` |
| 2 | aircraft | `a_cg_medevac_hook` = `a_g71_medevac_heli` / `a_transport_gunship` |
| 3 | aircraft | `a_g71_wingman` / `g7_a_strike_drone` |
| 4 | building | `a_airstrip` / `b_airstrip` |
| 5 | building | `a_cg_cap_strip` = `a_cg_insert_vtol_pad` = `a_forward_strip` / `b_forward_strip` |
| 6 | building | `a_cg_ghost_runner_bay` = `a_hangar_light` / `b_hangar_light` |
| 7 | building | `a_cg_medevac_helipad` = `a_forward_helipad` / `b_forward_helipad` |
| 8 | building | `a_cg_watch_helipad` = `a_helipad` / `b_helipad` |
| 9 | building | `a_cn_facility` / `b_cn_facility` |
| 10 | building | `a_g71_rotary_rail` / `a_t7_railgun` |
| 11 | building | `x_apex_patron_desk` = `x_patron_office` / `x_broker_exchange` |
| 12 | building | `x_apex_vault_wing` / `x_underground_barracks` / `x_vault_core` |
| 13 | building | `x_bunker_hatch` / `x_tunnel_entrance` |
| 14 | building | `x_cache` / `x_forward_repair` / `x_remote_cache` |
| 15 | building | `x_disguised_workshop` / `x_weld_shop` |
| 16 | infantry | `a_commander` / `b_commander` |
| 17 | infantry | `a_g71_am_team` / `a_g71_mg_crew` / `a_hmg_team` |
| 18 | infantry | `a_g71_at_team` / `b_at_rocket_team` |
| 19 | infantry | `a_g71_grenadier` / `b_grenadiers` |
| 20 | infantry | `x_ambush_cell` / `x_cell_at` / `x_cell_rifle` / `x_cell_sapper` / `x_pmc_assault` / `x_pmc_rifle` / `x_pmc_sniper` / `x_sleeper_cell` |
| 21 | infantry | `x_anchor_tech` / `x_death_assault` / `x_death_strike` / `x_shadow_decoy` / `x_shadow_pathfinder` / `x_shadow_signal` |
| 22 | infantry | `x_broker` / `x_ghost_infiltrator` |
| 23 | vehicle | `a_ambulance` / `g71_robot_mule` |
| 24 | vehicle | `a_cg_ghost_runner` = `a_ugv` / `a_g71_drone_ambulance` / `g71_ugv_mg` |
| 25 | vehicle | `a_g71_flame_tank` / `a_laser_tank` / `g71_hunter_tank` |
| 26 | vehicle | `a_g71_mlrs` / `a_mlrs` |
| 27 | vehicle | `g71_m_lazarus` / `m_colossus` |
| 28 | vehicle | `g8_b_cargo_carrier` / `g8_cargo_carrier` |

## Other look-alike paths found in the code

These are not definition-to-definition sharing in the tables above, and each needs a decision rather than a count:

| Where | What happens | Suggested treatment |
|---|---|---|
| `art_catalog.gd` `icon()` | The UNDERSTRIKE entrance's command icon is hard-coded to the ATGM bunker's icon | Redraw with the entrance |
| `art_catalog.gd` `icon()` | Any id without an authored icon gets one cut from its unit sheet, so borrowed sprites also give borrowed icons | Fixed for free when the sprite is redrawn |
| `_merge_shared_art()` | Aliases also copy the wreck and icon entries | Each redraw needs its own wreck and icon |
| `placeholder_for()` | A definition with no art draws as a class silhouette (dot, box, delta, hull, block) | Nothing uses it today; the new check should fail if anything does |
| `sim/systems/loadouts.gd` (`art_def`) | Marines in exo armour draw as `a_exo_trooper`; Vanta aircraft draw per loadout | Deliberate state changes; leave alone |
| `sim/systems/machine_g6` disguise | A Machine mimic draws as the unit it imitates | Deliberate; leave alone |
| `entity_layer.gd` `XL_REMAP` | `a_vtol_dropship` draws the enlarged `g7_a_vtol_dropship_xl` sheet; the alias `a_cg_qrf_vtol` still draws the old small one | Resolved when `a_cg_qrf_vtol` gets its own art |
| `weld_shop10.gd` `art_alias` | Coalition technicals swap to a per-weapon sheet | Each weapon already has its own sheet |
| `G5_GROUPS` | Lists a `g6_new` group whose manifest is not in the checkout | Harmless; noted for the wider audit |

## Limits of this audit

It compares whole pictures and outlines. It cannot see a hull redrawn with small changes, a shared hull under a different turret, or infantry that differ only by colour. Those need eyes on contact sheets, which is build item ART-05 in the scope. Wrecks, turret overlays, icons and building damage states were not compared one by one.
