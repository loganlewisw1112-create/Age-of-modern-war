# G12 later slices: scope and status

Owner instruction (2026-12-03): after the first slice ("Tunnel Fleet", `G12_FIRST_SLICE_SCOPE.md`), carry out the
rest of G12 slice by slice. This file is the plan and the running record. Each slice has what is built, how it is
checked, and where it stands. The order puts small, self-contained work first and the art the owner must approve
early, so approval does not hold up code.

Rules that apply to every slice (from the owner):

- Every unit, vehicle and building has its own design. Sprites come from kit scripts under `tools/art/`.
- The owner approves art at design-sheet stage before a full sprite set is made final.
- Real-world engineering mixed with plausible near-future hardware. Machine designs are next-generation.
- Write-ups are plain: no filler, no jargon.

## Slice 2: catalog units (done)

The 26 approved catalog units are in the game. See `g12/CATALOG_STATS_DRAFT.md`.

| Check | State | Evidence |
|---|---|---|
| Definitions match the approved table | Met | `tests/test_catalog12.gd` 7 of 7 |
| Every unit can be built, routed, drawn | Met | same test; `test_art` 7 of 7; `test_muzzle7` 8 of 8 |
| Special rules change an outcome | Met | Paladin front shield, Phantom hidden when still (same test) |
| Seen in the practice match | Met | click test 11 of 11; `g12/contact/play/g12_borer_6_catalog_units.png` |
| Owner sign-off on game-size art | **Open** | `g12/contact/catalog_game_machine.png`, `catalog_game_human.png` |

## Slice 3: borer leftovers (done)

Lift weight classes, the choice of which borer bores, and the deepening view. Recorded in
`G12_FIRST_SLICE_SCOPE.md` under "What was built differs".

## Slice 4: no pop-cap skirmish (done)

What it is: a "Supply cap" choice in skirmish setup.

- **Standard**: as before. Build depots to raise the cap.
- **High (400)**: every side can field 400 supply without depots.
- **No cap**: the player has no limit. AI sides stop at 400, so an AI army cannot grow until the match stalls.

How it works: match config key `supply` (modes in `content/g12/rules_g12_supply.json`). A mode other than standard
gives each side a supply floor, the same mechanism Last Protocol uses. A standard match is not touched.

| Check | State | Evidence |
|---|---|---|
| Standard match unchanged | Met | `tests/test_supply12.gd`: same state hash with and without the key |
| No cap lifts the player, holds the AI at 400 | Met | same test |
| High gives every side 400 | Met | same test |
| Unknown mode refused | Met | same test |
| Save and load keep the mode | Met | same test, identical hash after loading |
| Setup screen offers the choice | Met by code and menu tests; **owner look open** | `SupplyOption` in `presentation/menu/skirmish_setup.gd`; `test_ui3`, `test_skirm9` pass |
| Performance | Measured, see below | `tools/perf/supply12_probe.gd` |

Performance, sim only, headless, one machine, 2026-12-03. The sim runs 20 ticks a second, so a tick has 50 ms.
Player units (four infantry to one tank) attack-moving across the map:

| Player units | Mean tick | Worst tick |
|---|---|---|
| 200 | 2.3 ms | 21.5 ms |
| 400 | 4.0 ms | 39.1 ms |
| 800 | 8.2 ms | 76.9 ms |
| 1500 | 11.0 ms | 124.3 ms |

Reading: the average stays well inside the budget up to 1500 units. Single ticks go over it from about 800 units
(a short hitch when a very large group is given one order). Drawing cost was not measured; that needs a windowed
run on the owner's machine. Not done: level-of-detail changes for very large armies.

## Slice 5: art backlog redraws (done; 5b to 5d await owner review)

5a status, 2026-12-03, after three owner reviews. All 17 Machine designs are approved and drawn in the game from
`assets/art/g12_machine/` (`tools/art/g12_machine_redraw.gd`). Struck from the roster: Ember Hound, Reef Lurker,
Signal Wasp, Siege Crawler (deleted) and Mimic Drone (unbuildable, definition kept for the disguise rule). The
Gorilla Brute fights with its fists: it rears up and slams, and a ground slam throws enemy soldiers back
(`sim/systems/brute12.gd`). Details and what each removal changed: `g12/MACHINE_REDRAW_DESIGNS.md`.
`test_hive9::test_catalog_ge_60` fails (needs 60 Machine units); owner to decide.

5b, 5c and 5d status, 2026-12-03: built and in the game without design-sheet review, on the owner's instruction to
finish G12 without stopping. What was drawn, the sheets to review and the audit counts: `g12/ART_SLICES_5B_TO_6.md`.
The audit now finds no shared outline, no missing wreck and no missing icon; one shared picture is left on purpose
(the retired Mimic Drone looks like the Drone).

From `g12/G12_ART_BACKLOG.md`. Machine first, then Human B, then the rest.

- **5a Machine, same picture (22 definitions).** Groups 1, 2, 4, 5, 6, 16, 24, 25, 26, 27, 28 of the Rank 1 table.
  Each gets its own next-generation design, a design sheet for the owner, then a sprite set, wreck and icon.
- **5b Human B, same picture (19 definitions, 17 of them the mirrored Counter-Nanite roster).** Human B versions
  get their own gear, colours and silhouettes instead of a copy of Human A's.
- **5c Same outline (44 definitions)**, the Shadow Coalition infantry and buildings first.
- **5d Wrecks and icons**: 41 definitions with no wreck, 37 with no icon, plus the shared ones.

Checks: `tests/test_art_unique12.gd` extended so that no two definitions in the redrawn set share a picture or an
outline; the audit tool's counts for the redrawn groups drop to zero; owner approval of each design sheet recorded
in `g12/` before the sprite set is made final.

## Slice 6: richer animation (done; owner look open)

Status 2026-12-03: the 24 vehicles that still had only idle, move and fire frames (the Shadow Coalition's and one
Human A drone) now carry the full movement set; `tests/test_anim12.gd` checks every unit against the frame list
of its class. Details and what was left out: `g12/ART_SLICES_5B_TO_6.md`.

Every unit gets more than the present idle, move and fire frames, matched to how the machine really moves:
tracked vehicles get track and suspension motion, walkers a full gait, aircraft banking and rotor or thrust
changes, infantry reload and stance changes. Done through the kit scripts so that all sets stay consistent.
Check: per-class frame lists in a test, and contact sheets for the owner.

## Slice 7: human depth

Training facilities and courses, readiness, bunk rotation, base security, combined arms and close-quarters
battle, recon and sniper teams, upgrades, specialists. Split into its own slices; 7a is done first because the
others build on a per-soldier record.

### 7a Named soldiers and careers (done)

Veterancy (experience and five ranks) was already in the game from G6.1. 7a adds the person:

- Every human foot soldier has a name, shown with their rank: "Sgt J. Mercer". The name comes from the match seed
  and the soldier's id, so it never changes and costs nothing to store.
- Kills are counted per soldier and shown first in the unit inspector.
- A soldier with 3 kills or the rank of veteran and above who dies goes on a roll of the fallen (last 30).
- "Named soldiers" switch in skirmish setup, on by default. A match started without it keeps no record, so
  older saves, replays and reference hashes are not affected.

| Check | State | Evidence |
|---|---|---|
| Off: no record, match unchanged | Met | `tests/test_soldiers12.gd` 6 of 6 |
| Names stable, varied, differ by seed | Met | same test |
| Machines and vehicles are not named | Met | same test |
| Kills counted and shown in the inspector | Met | same test |
| Notable dead go on the fallen roll | Met | same test |
| Save and load keep careers | Met | same test |
| Owner look at the inspector line and the switch | **Open** | |

Not done in 7a: a screen that lists the roll and the fallen (belongs with the after-action report, slice 8);
names for vehicle crews.

### 7b to 7g Soldier depth (done; owner look open)

Training courses and learning by doing, readiness, bunks and refreshers, base threat states and hardening,
close-quarters and breaching, shooter and spotter teams with marked targets, kits and side upgrades. One match
option, off by default. What each part does, the numbers, the checks and what is not done:
`g12/SOLDIER_DEPTH.md`. Test: `tests/test_depth12.gd`.

## Slice 8: maps and modes (done; owner look open)

Write-up: `docs/g12/MAPS_AND_MODES.md`. All of it is a match option, off by default.

- Seasons (winter, mud, storm), storms, and day and night in every mode: `sim/systems/env12.gd`.
- Procedural map generator with five presets (plains, desert, snow, wasteland, town): `sim/maps/procedural12.gd`.
  The desert, snow and wasteland presets use the biome tile sets; the town preset is the urban map.
- Special operations missions (raid, sabotage, reconnaissance) in every mode: `sim/systems/ops12.gd`.
- After-action report on the end screen of every mode: `sim/systems/aar12.gd`.

Open: `test_maps` expects 6 skirmish maps and now finds 11 (owner decides the new number); numbers unbalanced;
the computer player does not run missions. Town houses can be entered since 2026-12-03
([details](g12/LAND_AND_TOWN_ART.md)).

## Slice 9: expanded-design items (done as prototypes; owner look open)

Write-ups: `docs/g12/SCENARIOS_AND_REPLAY.md`, `docs/g12/DOCTRINE_AND_FORMATIONS.md`.

- Scenario schema, validation and objective engine: `sim/systems/scenario12.gd`.
- Scenario creator (main menu, Scenarios) with seed and difficulty: `sim/scenario_gen12.gd`,
  `presentation/menu/scenario_menu.gd`, templates in `content/g12/scenarios12.json`.
- Seven COMMANDERS CRUCIBLE and seven BLACK OPERATIONS prototypes, five Academy lessons, local records.
- Replay recording of every match, rerun with hash checks, Watch last replay: `sim/replay12.gd`.
- Doctrine per side and formation identity with battle honours: `sim/systems/doctrine12.gd`.

Open: these are prototypes on one shared engine, not the full GDD designs (no persistent campaign, medals, online
play or rewind); no screen for writing a scenario by hand; numbers unbalanced. A computer side picks a doctrine
since 2026-12-03 when the match has doctrine on.

## Slice 10: Forge and XENOGENESIS G12 contracts (done as foundations; owner look open)

Forge language generation and communication foundations; XENOGENESIS species, ecology, population and environment
contracts; representative offline fixtures. Also the Phase III G12 items: tactical AI, surface gathering, farms,
terrestrial ecology.

Built 2026-12-03:

- Forge (`sim/forge12.gd`): languages generated from a profile into a checked package; words for 72 fixed
  concepts, names, typed messages with gloss and subtitle, partial understanding, quality checks. Three profiles,
  stored packages in `tests/fixtures/forge12/`, written-out languages in `docs/g12/forge/`.
- XENOGENESIS (`sim/xeno12.gd`): species, regions and populations stepped a season at a time, with a ledger that
  must add up; one offline fixture (`temperate_valley`).
- Land use (`sim/systems/land12.gd`, config `land`): regional timber and fertility, foraging, regrowth by season,
  farmsteads.
- Tactical AI (`sim/ai/tactical12.gd`, config `tactical_ai`): computer sides pull hurt units back, focus fire,
  and use missions and farms when those are on.
- Write-ups: [Forge and XENOGENESIS](g12/FORGE_AND_XENOGENESIS.md) · [land use and tactical AI](g12/LAND_AND_TACTICAL_AI.md).
- Tests: `test_forge12`, `test_xeno12`, `test_land12`, `test_tactical12`.

Open: no match uses a Forge language yet; the ecology model is offline only; every number is a first value.
Farmsteads and foragers have their own art since 2026-12-03 ([details](g12/LAND_AND_TOWN_ART.md)).

## Owner approval and playtest notes (2026-12-03)

The owner played `PLAY_G12_1.bat` on 2026-12-03 and wrote: "i approve of g12 in full". That closes S1-08 and the
open owner looks listed in the slices above. The same message asked for the smaller gaps to be fixed; done the
same day:

- The Siege Crawler's leftover art entry is gone (`tools/art/g3b*.gd`, `assets/generated/`).
- A computer side picks a doctrine (`tests/test_doctrine12.gd`).
- Town houses can be entered (`tests/test_houses12.gd`).
- Farmsteads and foragers have their own art.

Two further notes from the owner while playing, both still to do:

- **Slice 11: building scale.** "buildings done in g12 need proper sizing in porportion to the units they
  train/etc". Every G12 building is to be checked against the largest unit it trains or houses and resized where
  it is too small or too large.
- **Slice 12: animation.** "all the units/vehicles in g12 need wayyy better more realistic animations for their
  movements, shooting, agility, standing still, etc, reloading, everything".

## Owed from the first slice

- Full regression run on the candidate commit (S1-07). Not run in the build session: the full suite takes two to
  three hours and the session was told not to run it.
- Owner playtest of `PLAY_G12_1.bat` (S1-08).
- Owner review of the art backlog (S1-03), the Delver worm motion and the Vanguard game-size look.
- `tests/test_art_g3b.gd` "sane frame size" fails for sprites wider or taller than 128 px. It already failed
  before G12 for two older units; the large borers and catalog aircraft add to it. The 128 px limit is from G3b
  and no longer fits; the owner should say whether the limit is raised or the check retired.
