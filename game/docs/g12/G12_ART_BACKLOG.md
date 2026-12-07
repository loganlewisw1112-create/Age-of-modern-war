# G12 ART-05: art redraw backlog

Status: **delivered for owner review (S1-03), then redrawn in slices 5a to 5d** (`../G12_LATER_SLICES.md`). The
owner approved G12 in full on 2026-12-03. The counts below are the audit as first delivered, before the redraws.

What was checked: all 552 unit and building definitions. For each one the tool looks up the picture the
game really draws (after every art group is merged), its wreck, its command icon and its separate turret sheet, and
groups the definitions that draw the same picture (same pixels) or the same outline (same shape, any colours).

- Tool: `tools/art/g12_art_audit.gd`. Run: `godot --headless --path . -s tools/art/g12_art_audit.gd -- --sheets=docs/g12/contact/audit`
- Full machine-readable result: `docs/g12/g12_art_audit.json`
- Contact sheets, first frame of every definition, one set per faction, each cell marked where it shares:
  `docs/g12/contact/audit/audit_<faction>_<n>.png` (human_a 3 sheets, human_b 2, machine 1, shadow_coalition 1, shared 1)

The count beside each heading is the number of definitions that need a picture of their own: every member of a
group except one, which keeps the existing picture.

## Summary

| What is shared | Groups | Definitions to redraw |
|---|---|---|
| Main picture (same pixels) | 31 | 44 |
| Main outline only (different colours or details, same shape) | 28 | 44 |
| Wreck (same pixels) | 27 | 40 |
| Wreck outline only | 4 | 22 |
| Command icon (same pixels) | 22 | 26 |
| Separate turret sheet | 0 | 0 |

Also found:

- **41 vehicle, aircraft and naval definitions have no wreck of their own.** They leave generic rubble.
- **37 definitions have no command icon.** The command card falls back to a generic one.
- **No definition has a separate turret sheet in the merged art.** Turrets are drawn into the hull frames, so there
  is nothing to compare. Wall turrets are buildings and are covered by the main-picture check.
- One definition has no sprite by design: `bridge_span` (drawn by the bridge overlay).
- The 55 borrowed sprites from the first audit are gone (`shared_roster.json` is empty).

## Rank 1: same main picture (44 to redraw)

These are the worst cases: two or more different things look identical on the battlefield.

| Faction | Class | Definitions to redraw |
|---|---|---|
| machine | vehicle | 18 |
| human_a | infantry | 16 |
| machine | aircraft | 3 |
| human_a | vehicle | 2 |
| human_b | infantry | 2 |
| human_b | aircraft | 1 |
| machine | naval | 1 |
| shadow_coalition | building | 1 |
| **Total** | | **44** |

| # | Size | Faction | Class | Definitions that draw the same thing |
|---|---|---|---|---|
| 1 | 8 | machine | vehicle | `g71_m_forge_node`, `g71_m_gravity_mortar`, `g71_m_nanite_ram`, `g71_m_reclaimer`, `m_artillery_node`, `m_ew_node`, `m_hauler`, `m_tracked` |
| 2 | 4 | machine | vehicle | `g71_m_brute`, `g71_m_vault_spider`, `m_lancer`, `m_repair_bot` |
| 3 | 4 | human_a, human_b | infantry | `g7_b_cn_gunner`, `g7_b_cns_gunner`, `g7_cn_gunner`, `g7_cns_gunner` |
| 4 | 3 | machine | aircraft, vehicle | `m_interceptor_swarm`, `m_maint_swarm`, `m_swarm` |
| 5 | 3 | machine | aircraft, vehicle | `m_drone`, `m_mimic_drone`, `m_munitions_drone` |
| 6 | 3 | machine | vehicle | `m_breacher_crawler`, `m_scout_crawler`, `m_siege_crawler` |
| 7 | 2 | human_a, human_b | infantry | `g7_b_cn_team_leader`, `g7_cn_team_leader` |
| 8 | 2 | human_a, human_b | infantry | `g7_b_op_antidrone`, `g7_op_antidrone` |
| 9 | 2 | human_a, human_b | infantry | `g7_b_op_emp`, `g7_op_emp` |
| 10 | 2 | human_a, human_b | infantry | `g7_b_op_hunter`, `g7_op_hunter` |
| 11 | 2 | human_a, human_b | infantry | `g7_b_op_leader`, `g7_op_leader` |
| 12 | 2 | human_a, human_b | infantry | `g7_b_op_marksman`, `g7_op_marksman` |
| 13 | 2 | human_a, human_b | infantry | `g7_b_op_medic`, `g7_op_medic` |
| 14 | 2 | human_a, human_b | infantry | `g7_b_op_purge`, `g7_op_purge` |
| 15 | 2 | human_a, human_b | vehicle | `g7_b_op_tactical_apc`, `g7_op_tactical_apc` |
| 16 | 2 | machine | vehicle | `m_captain`, `m_coordinator` |
| 17 | 2 | shadow_coalition | building | `x_apex_patron_desk`, `x_patron_office` |
| 18 | 2 | human_a, human_b | vehicle | `g7_b_cn_strike_apc`, `g7_cn_strike_apc` |
| 19 | 2 | human_a, human_b | infantry | `g7_b_cn_scanner`, `g7_cn_scanner` |
| 20 | 2 | human_a, human_b | infantry | `g7_b_cn_radio`, `g7_cn_radio` |
| 21 | 2 | human_a, human_b | infantry | `g7_b_cn_medic`, `g7_cn_medic` |
| 22 | 2 | human_a, human_b | infantry | `g7_b_cn_ew`, `g7_cn_ew` |
| 23 | 2 | human_a, human_b | infantry | `g7_b_cn_deploy`, `g7_cn_deploy` |
| 24 | 2 | machine | aircraft | `g71_m_signal_wasp`, `m_drone_carrier` |
| 25 | 2 | machine | naval | `g71_m_reef_lurker`, `m_hydro_skiff` |
| 26 | 2 | machine | vehicle | `g71_m_mega_walker`, `m_walker` |
| 27 | 2 | machine | vehicle | `g71_m_ember_hound`, `g7_m_packhunter` |
| 28 | 2 | machine | vehicle | `g71_m_arc_skimmer`, `m_hover_tank` |
| 29 | 2 | human_a | infantry | `engineer`, `g7_fac_engineer` |
| 30 | 2 | human_a, human_b | aircraft | `cn_vanta_a`, `cn_vanta_b` |
| 31 | 2 | human_b | infantry | `b_crew`, `g7_b_fac_engineer` |

## Rank 2: same outline, infantry and buildings included (44 to redraw)

Different colours or small details, but the same shape, so they still read as the same thing at game size.

| Faction | Class | Definitions to redraw |
|---|---|---|
| shadow_coalition | infantry | 13 |
| shadow_coalition | building | 8 |
| human_a | vehicle | 7 |
| human_b | building | 6 |
| human_a | aircraft | 3 |
| human_b | infantry | 3 |
| human_a | infantry | 2 |
| human_a | building | 1 |
| machine | vehicle | 1 |
| **Total** | | **44** |

| # | Size | Faction | Class | Definitions that draw the same thing |
|---|---|---|---|---|
| 1 | 8 | shadow_coalition | infantry | `x_ambush_cell`, `x_cell_at`, `x_cell_rifle`, `x_cell_sapper`, `x_pmc_assault`, `x_pmc_rifle`, `x_pmc_sniper`, `x_sleeper_cell` |
| 2 | 6 | shadow_coalition | infantry | `x_anchor_tech`, `x_death_assault`, `x_death_strike`, `x_shadow_decoy`, `x_shadow_pathfinder`, `x_shadow_signal` |
| 3 | 3 | shadow_coalition | building | `x_cache`, `x_forward_repair`, `x_remote_cache` |
| 4 | 3 | human_a | infantry | `a_g71_am_team`, `a_g71_mg_crew`, `a_hmg_team` |
| 5 | 3 | shadow_coalition | building | `x_apex_vault_wing`, `x_underground_barracks`, `x_vault_core` |
| 6 | 3 | human_a | vehicle | `a_g71_drone_ambulance`, `a_ugv`, `g71_ugv_mg` |
| 7 | 3 | human_a | vehicle | `a_g71_flame_tank`, `a_laser_tank`, `g71_hunter_tank` |
| 8 | 3 | shadow_coalition | building | `x_apex_patron_desk`, `x_broker_exchange`, `x_patron_office` |
| 9 | 2 | shadow_coalition | building | `x_disguised_workshop`, `x_weld_shop` |
| 10 | 2 | shadow_coalition | building | `x_bunker_hatch`, `x_tunnel_entrance` |
| 11 | 2 | human_a, human_b | building | `a_helipad`, `b_helipad` |
| 12 | 2 | human_a, human_b | building | `a_hangar_light`, `b_hangar_light` |
| 13 | 2 | human_a | building | `a_g71_rotary_rail`, `a_t7_railgun` |
| 14 | 2 | human_a, human_b | building | `a_forward_strip`, `b_forward_strip` |
| 15 | 2 | human_a, human_b | building | `a_forward_helipad`, `b_forward_helipad` |
| 16 | 2 | human_a, human_b | building | `a_cn_facility`, `b_cn_facility` |
| 17 | 2 | human_a, human_b | building | `a_airstrip`, `b_airstrip` |
| 18 | 2 | shadow_coalition | infantry | `x_broker`, `x_ghost_infiltrator` |
| 19 | 2 | human_a, human_b | vehicle | `g8_b_cargo_carrier`, `g8_cargo_carrier` |
| 20 | 2 | machine | vehicle | `g71_m_lazarus`, `m_colossus` |
| 21 | 2 | human_a | aircraft | `a_g71_wingman`, `g7_a_strike_drone` |
| 22 | 2 | human_a | vehicle | `a_g71_mlrs`, `a_mlrs` |
| 23 | 2 | human_a | aircraft | `a_g71_medevac_heli`, `a_transport_gunship` |
| 24 | 2 | human_a, human_b | infantry | `a_g71_grenadier`, `b_grenadiers` |
| 25 | 2 | human_a, human_b | infantry | `a_g71_at_team`, `b_at_rocket_team` |
| 26 | 2 | human_a, human_b | infantry | `a_commander`, `b_commander` |
| 27 | 2 | human_a | aircraft | `a_attack_heli`, `a_g71_conductor` |
| 28 | 2 | human_a | vehicle | `a_ambulance`, `g71_robot_mule` |

## Rank 3: disguise and loadout states (owner decision 3: no exemptions)

These are not separate definitions, so the tool does not count them. They are states where the game deliberately
draws another definition's sprite:

| Where | What happens today | What is needed |
|---|---|---|
| `sim/systems/loadouts.gd` (`art_def`) | Marines in exo armour draw as `a_exo_trooper` | A sprite per marine type in armour |
| `sim/systems/loadouts.gd` (`art_def`) | Vanta aircraft draw another aircraft per loadout | A sprite per loadout |
| Machine mimic disguise (`machine_g6`) | A mimic draws as the exact unit it imitates | A mimic version of each imitated unit that a careful player can tell apart |
| Human B Counter-Nanite teams | 17 definitions mirror Human A's sheets | Counted in Rank 1 and Rank 2 above (`g7_b_cn_*`, `g7_b_op_*`) |

## Rank 4: wrecks (40 same picture, 22 more same outline, 41 missing)

| Faction | Class | Definitions to redraw |
|---|---|---|
| machine | vehicle | 11 |
| human_a | aircraft | 10 |
| human_a | vehicle | 9 |
| human_b | aircraft | 5 |
| machine | aircraft | 3 |
| human_b | vehicle | 1 |
| machine | naval | 1 |
| **Total** | | **40** |

| # | Size | Faction | Class | Definitions that draw the same thing |
|---|---|---|---|---|
| 1 | 5 | machine | vehicle | `g71_m_forge_node`, `g71_m_gravity_mortar`, `g71_m_nanite_ram`, `g71_m_reclaimer`, `m_assimilator` |
| 2 | 5 | human_a | aircraft | `a_drone_emp`, `a_drone_frag`, `a_drone_recon`, `a_drone_strike`, `g71_ew_drone` |
| 3 | 4 | human_a | aircraft | `a_g71_wingman`, `g71_ucav`, `g7_a_fpv`, `g7_a_strike_drone` |
| 4 | 4 | human_b | aircraft | `b_drone_emp`, `b_drone_frag`, `b_drone_recon`, `b_drone_strike` |
| 5 | 3 | machine | vehicle | `g71_m_brute`, `g71_m_vault_spider`, `m_repair_bot` |
| 6 | 3 | human_a | vehicle | `a_g71_drone_ambulance`, `a_ugv`, `g71_ugv_mg` |
| 7 | 3 | human_a | vehicle | `a_g71_flame_tank`, `a_laser_tank`, `g71_hunter_tank` |
| 8 | 2 | machine | naval | `g71_m_reef_lurker`, `m_hydro_skiff` |
| 9 | 2 | machine | aircraft | `g71_m_signal_wasp`, `m_drone_carrier` |
| 10 | 2 | human_a, machine | vehicle | `g71_purge_bot`, `m_maint_swarm` |
| 11 | 2 | human_a, human_b | vehicle | `g7_b_cn_strike_apc`, `g7_cn_strike_apc` |
| 12 | 2 | human_b | aircraft | `g7_b_fpv`, `g7_b_strike_drone` |
| 13 | 2 | human_a, human_b | vehicle | `g7_b_op_tactical_apc`, `g7_op_tactical_apc` |
| 14 | 2 | machine | vehicle | `m_breacher_crawler`, `m_scout_crawler` |
| 15 | 2 | machine | vehicle | `m_captain`, `m_coordinator` |
| 16 | 2 | machine | aircraft | `m_drone`, `m_mimic_drone` |
| 17 | 2 | machine | aircraft | `m_interceptor_swarm`, `m_swarm` |
| 18 | 2 | machine | vehicle | `g71_m_hive_conductor`, `m_walker` |
| 19 | 2 | machine | vehicle | `g71_m_arc_skimmer`, `m_hover_tank` |
| 20 | 2 | human_a, human_b | aircraft | `cn_vanta_a`, `cn_vanta_b` |
| 21 | 2 | human_a, shared | aircraft | `cn_gun_drone`, `g7_cn_interceptor_drone` |
| 22 | 2 | human_a | vehicle | `a_g71_mlrs`, `a_mlrs` |
| 23 | 2 | human_a | aircraft | `a_g71_medevac_heli`, `a_transport_gunship` |
| 24 | 2 | human_a, human_b | vehicle | `a_g71_breacher`, `b_armored_dozer` |
| 25 | 2 | human_a | vehicle | `a_exo_aa`, `a_exo_rifle` |
| 26 | 2 | human_a | aircraft | `a_attack_heli`, `a_g71_conductor` |
| 27 | 2 | human_a | vehicle | `a_ambulance`, `g71_robot_mule` |

Same wreck outline only:

| # | Size | Faction | Class | Definitions that draw the same thing |
|---|---|---|---|---|
| 1 | 9 | human_a, human_b | aircraft | `a_drone_emp`, `a_drone_frag`, `a_drone_recon`, `a_drone_strike`, `b_drone_emp`, `b_drone_frag`, `b_drone_recon`, `b_drone_strike`, `g71_ew_drone` |
| 2 | 8 | human_a, human_b, shared | aircraft | `a_g71_wingman`, `cn_gun_drone`, `g71_ucav`, `g7_a_fpv`, `g7_a_strike_drone`, `g7_b_fpv`, `g7_b_strike_drone`, `g7_cn_interceptor_drone` |
| 3 | 6 | machine | vehicle | `g71_m_brute`, `g71_m_brute_alpha`, `g71_m_lazarus`, `g71_m_vault_spider`, `m_colossus`, `m_repair_bot` |
| 4 | 3 | machine | aircraft | `g71_m_turret_eater`, `m_drone`, `m_mimic_drone` |

No wreck of their own: `a_g71_maint_drone`, `a_uav`, `cn_stealth_dropship`, `g71_m_ember_hound`, `g71_m_glass_stalker`, `g71_m_sapper`, `g7_cn_barrier`, `g7_cn_sentry`, `g7_m_burrower`, `g7_m_leech`, `g7_m_mimic`, `g7_m_packhunter`, `g7_m_spitter`, `g7_m_weaver`, `g8_b_cargo_carrier`, `g8_cargo_carrier`, `g8_supply_pod`, `x_captured_tank`, `x_exo_mule`, `x_ghost_drone_carrier`, `x_ghost_runner`, `x_mini_sub`, `x_patrol_boat`, `x_patron_cas`, `x_prototype_walker`, `x_recon_drone`, `x_recovery_truck`, `x_refit_ifv`, `x_river_ghost`, `x_shock_drone`, `x_shock_truck`, `x_silent_rotor`, `x_smuggler_boat`, `x_stealth_apc`, `x_stealth_drone`, `x_stealth_transport`, `x_technical_aa`, `x_technical_mg`, `x_technical_mortar`, `x_technical_recoilless`, `x_technical_rocket`

## Rank 5: command icons (26 same picture, 37 missing)

| Faction | Class | Definitions to redraw |
|---|---|---|
| human_a | infantry | 16 |
| machine | vehicle | 5 |
| human_a | vehicle | 2 |
| human_b | infantry | 2 |
| machine | aircraft | 1 |
| **Total** | | **26** |

| # | Size | Faction | Class | Definitions that draw the same thing |
|---|---|---|---|---|
| 1 | 4 | human_a, human_b | infantry | `g7_b_cn_gunner`, `g7_b_cns_gunner`, `g7_cn_gunner`, `g7_cns_gunner` |
| 2 | 3 | machine | aircraft, vehicle | `m_drone`, `m_mimic_drone`, `m_munitions_drone` |
| 3 | 3 | machine | vehicle | `m_breacher_crawler`, `m_scout_crawler`, `m_siege_crawler` |
| 4 | 2 | machine | vehicle | `m_captain`, `m_coordinator` |
| 5 | 2 | human_a, human_b | vehicle | `g7_b_op_tactical_apc`, `g7_op_tactical_apc` |
| 6 | 2 | human_a, human_b | infantry | `g7_b_op_purge`, `g7_op_purge` |
| 7 | 2 | human_a, human_b | infantry | `g7_b_op_medic`, `g7_op_medic` |
| 8 | 2 | human_a, human_b | infantry | `g7_b_op_marksman`, `g7_op_marksman` |
| 9 | 2 | human_a, human_b | infantry | `g7_b_op_leader`, `g7_op_leader` |
| 10 | 2 | human_a, human_b | infantry | `g7_b_op_hunter`, `g7_op_hunter` |
| 11 | 2 | human_a, human_b | infantry | `g7_b_op_emp`, `g7_op_emp` |
| 12 | 2 | human_a, human_b | infantry | `g7_b_op_antidrone`, `g7_op_antidrone` |
| 13 | 2 | human_a, human_b | infantry | `g7_b_cn_team_leader`, `g7_cn_team_leader` |
| 14 | 2 | human_a, human_b | vehicle | `g7_b_cn_strike_apc`, `g7_cn_strike_apc` |
| 15 | 2 | human_a, human_b | infantry | `g7_b_cn_scanner`, `g7_cn_scanner` |
| 16 | 2 | human_a, human_b | infantry | `g7_b_cn_radio`, `g7_cn_radio` |
| 17 | 2 | human_a, human_b | infantry | `g7_b_cn_medic`, `g7_cn_medic` |
| 18 | 2 | human_a, human_b | infantry | `g7_b_cn_ew`, `g7_cn_ew` |
| 19 | 2 | human_a, human_b | infantry | `g7_b_cn_deploy`, `g7_cn_deploy` |
| 20 | 2 | machine | vehicle | `g71_m_arc_skimmer`, `m_hover_tank` |
| 21 | 2 | human_a | infantry | `engineer`, `g7_fac_engineer` |
| 22 | 2 | human_b | infantry | `b_crew`, `g7_b_fac_engineer` |

No icon: `g71_m_ember_hound`, `g71_m_forge_node`, `g71_m_gravity_mortar`, `g71_m_nanite_ram`, `g71_m_reef_lurker`, `g71_m_signal_wasp`, `g71_m_vault_spider`, `x_ambush_cell`, `x_anchor_medic`, `x_anchor_tech`, `x_backdoor_hacker`, `x_broker`, `x_cell_at`, `x_cell_medic`, `x_cell_rifle`, `x_cell_sapper`, `x_death_assault`, `x_death_recon`, `x_death_strike`, `x_ghost_infiltrator`, `x_officer`, `x_patron_cas`, `x_pmc_assault`, `x_pmc_ew`, `x_pmc_rifle`, `x_pmc_sniper`, `x_prototype_walker`, `x_recon_drone`, `x_shadow_decoy`, `x_shadow_ew`, `x_shadow_pathfinder`, `x_shadow_signal`, `x_shock_drone`, `x_silent_rotor`, `x_sleeper_cell`, `x_stealth_drone`, `x_stealth_transport`

## Known limits in the art made in this slice

These were seen while drawing the G12 roster and borers and are not fixed:

- Walkers sway when they move; their legs do not step.
- Rotor discs keep spinning when a helicopter is landed.
- Infantry gear that belongs to one stance (for example a deployed bipod) is left out of the other stances.
- The bomber pads and the drone bomber have models but no definitions, so they are not in the game.
- A borer deepening the bunker (Titan) is not shown at a rock face: the new floor has no map until it is finished.
  Corridor, wing and exit boring are shown.
- Only the Delver has worm motion. The Phantom moves as a rigid machine with a pitching head (owner, 2026-12-03).
  The other ten turn their cutters in place.
