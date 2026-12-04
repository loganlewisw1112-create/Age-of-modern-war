# G12 full regression, 2026-12-03

Commit `eb73a2dd` on `g12-tunnel-fleet`. Every `tests/test_*.gd` file (266), run with `bash tests/run.sh --only=...`
in five parallel groups. The four failures first seen in groups 2 and 4 were run again alone and failed the same way.

| Group | Files | Passed | Failed |
|---|---|---|---|
| 0 | 53 | 416 | 0 |
| 1 | 54 | 402 | 1 |
| 2 | 53 | 384 | 3 |
| 3 | 53 | 400 | 3 |
| 4 | 53 | 394 | 1 |
| Total | 266 | 1996 | 8 |

## Failures waiting on an owner decision (known before this run)

| Test | What fails | Decision needed |
|---|---|---|
| `test_hive9::test_catalog_ge_60` | The blended Machine catalog has fewer than 60 units | Machine roster count |
| `test_maps::test_maps_json_matches_generators` | `maps.json` lists 11 skirmish maps, the test expects 6 | Skirmish map count |
| `test_art_g3b::test_g3b_units` | 25 unit sheets have frames over the 128 px limit | Frame size limit |

## Failures found by this run (caused by earlier G12 slices, not yet fixed)

| Test | What fails | Cause |
|---|---|---|
| `test_art_machine::test_machine_units` | 14 Machine units have no bright cyan pixel in the idle views; `m_maint_swarm` has no walk frames | The slice 5a and catalog redraws (`g12_machine`, `g12_catalog`) use red-orange eyes and, on these units, no cyan line. `m_maint_swarm` used to be skipped as G5 art; its redraw lives in `g12_machine`, so the skip no longer applies. |
| `test_art_machine::test_drone_air_fields` | `m_interceptor_swarm` shadow is empty at its pivot | Same skip: the swarm's shadow is several blobs, and the unit was not checked here while its art was in `g5_air`. |
| `test_view5::test_g5_art_groups_merged` | `a_hmg_team` art path is not under `g5_units` | Slice 5c (`g12_fit`) replaces that sheet on purpose. The test still names the old folder. |
| `test_anim61::test_split_atlas_blocks` | Packed sheet of `a_overlord` is 2088 px wide, limit 2046 | The `g12_catalog` redraw has 238 px frames. It needs a wide atlas page. |
| `test_elevation::test_builtin_maps_validate_reachable` | The five `proc_*_m` maps have one height level | The slice 8 map generator makes flat maps. |

At the time of this run none of these was weakened, skipped or fixed. The fixes are in the next section.

## Fixes for the five new failures (owner go-ahead 2026-12-03: "Yes, fix all five")

| Failure | Fix | Kind |
|---|---|---|
| No cyan on 13 Machine redraws | Cyan light lines added to the models of the Brute, Forge Node, Gravity Mortar, Reclaimer, Artillery Node, Hauler, Repair Bot (`g12_machine_models.gd`) and the Harrier, Phantom, Raptor, Watcher, Eclipse, Jackal (`g12_catalog_models.gd`). Art regenerated; only these sheets changed. Picture: `contact/fixes/cyan_lines.png`. | Art |
| Maintenance Swarm walk frames, Interceptor Swarm shadow | `tests/test_art_machine.gd`: a unit defined by a G5 art group stays out of this G3/G4 test when G12 redraws it, as it was before the redraw. The two swarms keep the G5 frame layout. | Test expectation |
| HMG team art path | `tests/test_view5.gd`: the path may be under `g5_units` or `g12_fit`. | Test expectation |
| Overlord sheet 2088 px | The Overlord is drawn at 97% (`g12_catalog.gd`); frames are 230 px wide (were 238). | Art |
| Generated maps had one height level | `sim/maps/procedural12.gd`: every hill is height level 2 with sloped edges all round, by the same rule old maps use when they load (`Elevation.migrate_hill`). Township gets five rises outside the streets from their own generator, so the rest of its layout for a seed is unchanged. Pictures: `contact/fixes/hill_city.png`, `contact/fixes/hill_desert.png`. | Game rule |

The two test changes alter a pass/fail decider. The authority is the owner's go-ahead above; each change is
commented at the line it touches.

Result after the fixes: test_art_machine, test_view5, test_anim61, test_elevation and test_art_unique12 pass
(39 of 39). The three failures waiting on owner decisions are unchanged.

A wider run after the fixes (62 art, view, map, scenario and AI test files) found one more: the muzzle-flash
table (`assets/art/muzzle7.json`, built from the art by `tools/art/muzzle7_gen.gd`) still held the Overlord's tip
points from before it was drawn at 97%. The table was regenerated; only the 14 redrawn units' entries changed.
test_muzzle7, test_vfx61, test_turret7, test_wallturret7, test_look7, test_anim61 and test_art_machine then pass
(68 of 68). The rest of that run: 387 passed; the only failures were the three waiting on owner decisions.
