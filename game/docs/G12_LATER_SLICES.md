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

Two further notes from the owner while playing became slices 11 and 12 (both done, below):

- **Slice 11: building scale.** "buildings done in g12 need proper sizing in porportion to the units they
  train/etc". Every G12 building is to be checked against the largest unit it trains or houses and resized where
  it is too small or too large.
- **Slice 12: animation.** "all the units/vehicles in g12 need wayyy better more realistic animations for their
  movements, shooting, agility, standing still, etc, reloading, everything".

## Slice 11: building scale (done 2026-12-04)

Six Counter-Ghost buildings resized to the units they keep (commit `e28b6f18`). Write-up and what is not done:
[BUILDING_SIZES.md](g12/BUILDING_SIZES.md).

## Slice 12: animation (done 2026-12-05)

Three waves (articulated frame sets, hi-def sheets with effects, real motion), then REBUILD12: the 81 units that were
only older pictures rebuilt as models with eight facings, hi-def and full animation; all 40 Shadow soldiers at true
scale; 18 vehicles in larger cells (owner: "Yes, larger cells"). Commits `497d15c7` to `17dc87e3`. Write-up, checks
and what is not done: [SLICE12_ANIMATION.md](g12/SLICE12_ANIMATION.md); contract: [REBUILD12_CONTRACT.md](g12/REBUILD12_CONTRACT.md).

## Close-out: art and gameplay (2026-12-06)

The owner asked for everything left in G12's art and animation and its gameplay to be finished, and for G12 to stop
there. Each lane wrote its own record (linked). Every new feature is off unless it is switched on for a match; with
them off a match plays exactly as before (the same state hash on five seeds, checked after every lane).

Full regression after the close-out: all 291 test files, 2,181 tests (2026-12-07, run `.plan/s12/tmp/orch/full/final*`).
It found four problems; three were fixed and their tests rerun:
- the Timber Yard, Sawmill and Cutters Camp had the fixed hotkey W, the global pan-up key. They now take a free
  letter from their name (`test_ui_panels`).
- the "View NE [Q/E]" label sat under the drone camera window at 1920x1080. It now sits under the COMMAND button
  (`test_ui_fit`).
- the map editor's two Test Play boxes pushed its top bar off the screen at UI scale 150%. They now sit in a pop-up
  under one **Play options** button (`test_ui_fit`, `test_editor12x`).

The fourth is `test_thread::test_snapshot_matches_world`, a timing check: snapshot building must stay under 2 times
a floor. It came in at 2.25 times in two long runs and passed in seven others, including alone and after each test
that ran before it. The G12 snapshot hooks return at once when land use is off, so this is load on the shared
machine, not a G12 slowdown. One test group stopped once inside `test_army71` (exit 127, no script error); the files
from there on were rerun and passed.

**Art and animation**
- Weapon crews (crew12, polish12, fin12): men are no longer drawn through each other or through their crates, cans
  and sandbags. Tall items (flag pole, HMG mast, AT rockets, grenadier stake) no longer cross a man. Crew frames
  swap at runtime, and reduced crews have hi-def sheets. [crew12.md](g12/close12/crew12.md)
- Rebuilt units (rbfix12): wheels and tracks match the model, Shadow soldiers drawn lighter, ace numbers, Colossus
  muzzle flash, exo mule knees, tracked hulls rock, old icons cleared, kit checked against references, Shadow boats
  to the length rule, rotor blades in the air. [rbfix12.md](g12/close12/rbfix12.md)
- Small moving parts (parts12): wheels, tread marks, lift fans, drill rods, swarm rotors, track sag, still blades
  under turning rotors. [parts12.md](g12/close12/parts12.md)
- Drawing in the game (view12): one shadow per aircraft, APC recoil, sheet gutters, a hi-def setting, the
  first-load stall moved off the main thread, two levels of detail for large armies (400 units with hi-def on: no
  frame over 100 ms on a quiet machine). [view12.md](g12/close12/view12.md)
- Buildings (bld12): Seismic Bay door, Shade Dart Pad and Human B airfields sized to the craft they keep. Helipads
  (air12): one helicopter per small pad, parking rows spaced by craft size, the Vanta needs a four-tile landing
  zone, and every craft lands back at its own home. [BUILDING_SIZES.md](g12/BUILDING_SIZES.md)
- The live art was regenerated twice (chains c12a and c12b). Every art check passes; art tests 416 of 417, the one
  left waits on the owner (below).

**Gameplay**
- Computer player (ai12): uses soldier depth (courses, kits, teams), runs special operations, forms waves up, goes
  round flanks and takes cover at halts. With tactical AI on, 53% of planned waves strike.
  [ai12.md](g12/close12/ai12.md)
- Scenario writer (scen12, polish12): Scenarios, My scenarios, a screen to write a scenario by hand: map and sides
  (Map Editor maps too), match options, forces placed by clicking the map, objectives, briefing; delete, and copy a
  template. [scen12.md](g12/close12/scen12.md)
- Soldier depth (depth12): marks and badges on the map, a soldier on a course holds his place, vehicle upgrades,
  named vehicle crews, a roll of honour on the end screen. [SOLDIER_DEPTH.md](g12/SOLDIER_DEPTH.md)
- Languages and ecology in matches (world12): two new match options. Enemy sides speak their own language and your
  side learns words from what it intercepts. Fighting strips plants and kills animals, and an ecology map (F8) shows
  plant health. [FORGE_AND_XENOGENESIS.md](g12/FORGE_AND_XENOGENESIS.md)
- Balance (bal12): 243 computer matches. No G12 option moves a result by more than twice the seed noise. Changed:
  farm yield, mission work times and recon reach, Eclipse and Dreadwing costs (the owner confirms three of these,
  below). Fixed: the Mauler and Panthera never struck. [bal12.md](g12/close12/bal12.md)
- Combat and aircraft fixes (fix12): anti-air weapons (air-to-air missiles, SAM, flak, CIWS, MANPADS) now fire only
  at aircraft; the Falcon, Stormwing and Raptor had done half or more of their damage to tanks and buildings. A
  landed aircraft with no ammo no longer hops off its pad (an Overlord landed about 560 times a match, now at most
  24). A helicopter whose small pad is held by its pad-mate lands beside the pad and is rearmed there instead of
  circling. [fix12.md](g12/close12/fix12.md)

**Owner decisions, applied (2026-12-06 and 2026-12-07)**
- Numbers: Dreadwing 1800/540/420, Eclipse 280/100/40, farm yield 12. The tests now expect these.
- Helipads (heli12): a small helipad is home to one helicopter. You cannot build a helicopter when every pad already
  has one; the button says why in plain words. The Vanta is drawn 0.93 the size so it fits its deck, and the Human A
  Airfield has a 5 x 5 tile landing spot for the Overlord.
- Farms: each side farms from its own main supply building (Human A Logistics Depot, Human B Salvage Yard, Shadow
  Black Market). Machine does not farm.
- The Panthera's pounce does half damage to light Machine units.
- Timber (wood12s, wood12u, wood12pb, wood12pv): built to the six approved designs. Only the side's basic worker
  gathers, and only once assigned to its wood building, at most two (a driver and a yard worker). The vehicle fills
  log by log and goes home full. At the Human A Timber Yard a fixed, unmanned crane lifts each log from the truck or
  the pile to the saw. Each log gives 5 to 7 timber. Machine has no wood. Write-ups: [wood12u.md](g12/close12/wood12u.md),
  [wood12b.md](g12/close12/wood12b.md), [wood12v.md](g12/close12/wood12v.md), designs [WOOD_DESIGNS.md](g12/WOOD_DESIGNS.md).
- Map Editor (ed12x): per player Unlimited resources, Instant build, Reveal map, and Free placement of units and
  buildings on any ground. [ed12x.md](g12/close12/ed12x.md)
- Human A farm buildings (owner, 2026-12-07): Field Farm (up to 8 workers), Greenhouse (up to 4), Container Grow Lab
  (three containers on one plot, 2 workers each) and Vertical Grow Tower (needs 2). Design sheets first, then built.
  Each assigned worker is drawn at his own job and can be seen from all four sides; the working pictures cut away
  roofs, near walls and tall crop rows to show the crew (closed pictures stay whole). Costs 250 / 450 / 700 / 1200
  credits plus a quarter of that in timber; the Greenhouse runs at half speed without power, the Lab and Tower stop.
  Designs [FARM_DESIGNS.md](g12/FARM_DESIGNS.md); write-ups [farm12s.md](g12/close12/farm12s.md),
  [farm12ga.md](g12/close12/farm12ga.md), [farm12gb.md](g12/close12/farm12gb.md).
- Food (food12, owner 2026-12-07): farms make food, kept as a stock (200 at the start). Every 10 seconds each side
  eats one meal for each 10 of its population. A side with no food gets hungry: its soldiers' morale falls toward a
  floor and it trains no new infantry (Work Crews are exempt); the HUD says "No food: build or work farms". Food
  can be sold for credits at 1 each (Sell 50, or Sell surplus, which keeps 3 minutes of meals). The computer player
  sells its surplus and builds farms when short. Machine has no food and never eats. The numbers are first values.
  [food12.md](g12/close12/food12.md)

**Fix round before the push (2026-12-07)**
The owner asked for everything that looked off or missing to be fixed before G12 goes to main.
- Farms (sim12f): a destroyed farm tells every worker inside, and every worker walking there, that it is gone; a
  worker still walking stops and goes idle. The computer counts the food its farms will make before it orders
  another: one farm per match where it had built four. [farm12s.md](g12/close12/farm12s.md)
- Bridge repair costs timber: 75 timber for each 300 salvage, paid in 10 parts as the work goes. The computer waits
  for the timber before it starts. (`repair.gd`, `ai_tactics.gd`)
- Timber lane (pass12): only the side's own vehicles drive on it; everything else goes round. Timber per 10 minutes
  is unchanged (Human A 741, Human B 702, Shadow 563). [wood12s.md](g12/close12/wood12s.md)
- Log fall (fall12): a log the vehicle lets go drops under real gravity, bounces a little and rolls into its slot;
  pile logs are now the same size as the logs on the vehicle. The yard crane never grips a log that is still
  rolling. [wood12b.md](g12/close12/wood12b.md)
- Crane colours (tint12): checked; the Harwarder and Log Truck cranes are not team painted (0 untinted team pixels).
- Computer player (ai12x): builds what its barracks or factory needs first; Shadow sells salvage while it saves.
  [ai12x.md](g12/close12/ai12x.md)
- Map Editor (ed12y): Instant build now covers every building step (fortification lines, rail, minefields, the
  bridge layer, hangars, understrike works, facility upgrades and the facility's own wall turret rebuild). Free
  placement works while Live runs, for units and buildings; with it off, a Live building needs buildable ground.
  The two Test Play boxes are remembered. [ed12x.md](g12/close12/ed12x.md)
- Independent review of this round (four read-only reviewers, each finding proven), then fixed: in winter the
  computer built Field Farms that make nothing and starved; it now plans with the season and builds a Greenhouse.
  A lost farm no longer reports a worker who had already walked off or died. The yard crane's log cut now waits
  until the grapple reaches the pile (2 of 36 falls lose their last 3 frames). A timber lane opens the tick its
  building is gone. While Live runs, a building with Free placement off needs open buildable ground. A borer
  that bores an exit under Instant build waits out only its cooldown. Missing tests added (bridge crew timber
  wait, walking worker stop, season, the untested Instant build paths, Live overlap).

Full regression after the fix round and the review fixes: all 294 test files, 2,224 tests, 0 failures (2026-12-08,
run `.plan/s12/tmp/orch/full/fin2*`). One test group's Godot process ran out of memory in the art tests with five
groups running at once; the rest of that group was rerun alone and passed. Options-off state hashes on five seeds:
6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, the same as before the round.

**Last items round (2026-12-08)**
The owner asked for every item under "Still not done" to be fixed. Seven lanes, then six read-only reviewers
(each finding proven), then six fix lanes.
- Weapon crews (owner): no sandbags, crates or other fieldworks travel with a mobile team, and nothing moves by
  itself. Every item (gun, tripod, spare barrel, ammunition can, rocket tube, rocket carrier) is in a man's hands
  or on a man's back in every moving frame, drag and carry frames included; set down only when the team stops.
  A generator check counts the kit in all 842 crew frames: none lost, none made. [art12z.md](g12/close12/art12z.md)
- Art: ace numbers whole on their plate in every frame; the upper track run sags on every tracked vehicle with a
  visible run (borers, Machine, the Feller-Skidder); muzzle points come from each model's barrel tip (447 rows).
  Forward Repair and Patron Office are redrawn at 3 tiles. [small12z.md](g12/close12/small12z.md)
- Computer player, waves (wave12): mission parties check the guns the side knows about along the path they will
  walk, keep a minimum distance for reconnaissance, and an escort lets go of every soldier when its job starts or
  ends. [wave12.md](g12/close12/wave12.md)
- Computer player, economy (econ12; owner choice "Tactical AI only"): with tactical_ai on it keeps building units
  while it saves and builds catalog units; ordinary matches are unchanged. A losing side now gets its first
  factory (330 s on the seed that had none). With land use on, Shadow sells salvage only while the shared price is
  at least 80% of base. [econ12.md](g12/close12/econ12.md)
- Drawing (draw12z): unit, turret, wreck, building, effect, shadow, spin, timber-layer and airfield-tile sheets
  are built off the main thread; barks follow their unit. [draw12z.md](g12/close12/draw12z.md)
- Scenario writer (world12z): a Map Editor map can bring its own units, buildings, triggers and win rule (switch
  on the Map page). The scenario's objectives decide the result; if the map's win rule is met first the scenario
  ends won or lost with that reason shown. [world12z.md](g12/close12/world12z.md)
- Hunting (hunt12; owner's option A): with ecology and land use on, idle foot units take food from grazers and
  browsers at each ecology step (a quarter of the herd, at most 2 animals), and the herd shrinks.
  [hunt12.md](g12/close12/hunt12.md)
- Timber lane: shut unless the timber vehicle is moving through it, with or without a driver; another own vehicle
  ordered into the building goes to the open ground beside it. Timber per 10 minutes before and after: Human A
  705 and 685, Human B 597 and 597, Shadow 492 and 557. [small12z.md](g12/close12/small12z.md)
- Helicopters: one that lands beside its busy pad is refuelled there and hops onto the pad when it frees; a player
  order to land elsewhere, move or attack ends that wait.

- Owner decisions 2026-12-08: the timber lane stays shut while its vehicle is parked (`test_pass12` now expects
  that, and still checks the open lane), and the Badger's thicker roof gun is on (its idle picture changed, cell
  92x74 to 92x76, muzzle point now on the gun).

Full regression after this round: all 302 test files (301 with tests), 2,309 tests, 0 failures (2026-12-08, run
`.plan/s12/tmp/orch/full/fin3*`; two groups crashed on memory and were rerun alone; `test_thread`'s speed check
failed once under load and passed alone). The lane test, the Badger tests and the art tests were run again after
the two owner decisions (77 tests, 0 failures). Options-off hashes unchanged: `6ee9c0407535 9e73727e09b4
6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`.

**Last three (2026-12-08, after the round above)**
- Drawing (drawmain12): map decor, POIs and stand-in icons are read off the main thread. Units in a building
  production queue get their sheet before they leave the factory (stand-in draws 2,593 to 2,743 before, 123 to 183
  after; longest wait about 0.5 s before, 231 to 286 ms after). A paused match at far zoom still builds its decor.
  [draw12z.md](g12/close12/draw12z.md)
- QRF VTOL (vtolfix12): the door gun is drawn in every frame (owner decision). The shot starts within 1 px of the
  gun in all 8 facings; it was 12.6 and 24 px off in two. Only the VTOL's five picture files changed.
  [art12z.md](g12/close12/art12z.md)
- Timber (timberfix12): Human A is back up, 685 to 718 per 10 minutes (705 before the lane change); Human B 603,
  Shadow 557. The vehicle turned into its shut lane up to a second late and the yard device waited for the last
  craned log to settle; both fixed. The lane is still shut while the vehicle is parked or away.
  [small12z.md](g12/close12/small12z.md)
- Each of the three was checked by an independent reviewer; the proven findings were fixed.

Full regression after the last three: all 302 test files (301 with tests), 2,322 tests, 0 failures (2026-12-08, run
`.plan/s12/tmp/orch/full/fin4*`). One group crashed on memory and was rerun alone; `test_thread`'s speed check and
`test_art_machine` (a picture that could not be loaded when memory ran out) failed once with five groups running
and passed alone. Options-off hashes unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29
08f5ed47fe37`.

**QRF VTOL fast-rope (2026-12-09)**
- The owner saw a black line hanging from the QRF Insert VTOL: a fast-rope, drawn in every frame with three
  troops standing in an open door. All of that is out of the base art; both side doors are shut in flight.
- Owner decisions: the VTOL is a real 6-seat carrier (its data said `capacity: 6`, but the game reads
  `cargo_slots`, so it had never carried anyone), and it always fast-ropes from a hover.
- Ordered to unload in the air it holds still and never lands. It climbs 1.5 m while the doors open, a bar and
  rope swing out of each side door (2 s), then one man goes down every 0.6 s, alternating left and right, each
  landing at his rope foot 2.5 m out beside the craft; then the ropes are let go and the doors shut (1 s). A move
  order during the drop keeps the rest aboard. Unwalkable ground under the ropes is refused with a plain reason.
  Landed, the men are out at once.
- The picture reads the sim's rope state, so it follows the drop tick for tick and no soldier is drawn twice.
  No rope shows while the craft flies in, lands or leaves.
- Every other air carrier behaves as before (six carriers compared tick for tick with the old code).
  [vtolrope12.md](g12/close12/vtolrope12.md), [vtolsim12.md](g12/close12/vtolsim12.md)

**Medevac Hook hoist (2026-12-09)**
- The owner asked for the Medevac Hook to be fixed the same way. Its open door, hoist cable and orange litter
  were drawn in every frame. They are out of the base art: doors shut and hoist arm folded in all 8 facings, the
  wreck and the icon.
- Nothing in the game read the Hook's `medevac` flag, so it had never carried anyone. Now, in a match with the
  Last Protocol hospital, a side with a Hook gets real lifts from the hospital card: the Hook flies out, holds a
  hover beside the casualty and never lands, lowers the litter (3 s), he is strapped in (2 s), winched up (3 s)
  and pulled in (1 s), then it flies him to the roof pad and he is admitted.
- A move order during the hoist ends the pickup and leaves him on the ground with his booking cancelled. If the
  Hook is shot down he waits for the next helicopter. If he walks off while the litter is coming down the Hook
  hovers over him again. A downed soldier, the only kind the card books, stays on the litter point all the way.
  The old fleet helicopter lifts are tick for tick as before.
- The hoist is its own 14-frame set that plays only during a real pickup and follows the sim tick for tick:
  door opens, arm swings out, litter down on a thin swaying cable, casualty in the litter, up, in, door shut.
  A hoist cut short sinks back over 8 ticks; it does not jump.
- Found by the picture review and fixed for the VTOL too: the rotor disc was drawn twice, 15 px apart, in the
  hoist and rope-drop frames. Now one disc, on the hub.
- The muzzle table was regenerated; only the Hook's entry changed (its old points sat on the baked-in litter).
- Two independent reviews (game rules, picture); the proven findings were fixed, each with a test that fails
  when the fix is taken out. [hookhoist12.md](g12/close12/hookhoist12.md)

Save and load fix (2026-12-09): on Last Protocol a save taken partway through a creep cycle used to load into a
different creep and fissure state than the uninterrupted match. The creep source table is now saved with the
match (`sim/systems/creep.gd`, `sim/systems/cores.gd`, 4 tests in `tests/test_creep_save12.gd`). Full regression
after it: all 307 test files (306 with tests), 2,382 tests, 0 failures (run `.plan/s12/tmp/orch/full/fin7*`; three
groups crashed on memory and their remaining files were rerun; `test_art` and `test_perf_g6` each failed once
under load and passed alone). Options-off hashes unchanged.

Full regression after the VTOL and Hook work: all 306 test files (305 with tests), 2,378 tests, 0 failures
(2026-12-09, run `.plan/s12/tmp/orch/full/fin6*`). Two groups crashed on memory and their remaining files were
rerun. Three tests failed once with several groups running and passed alone: `test_art` (sheets that could not
be loaded when memory ran out) and two speed checks, `test_flow71` and `test_perf_g6`, neither of which
measures code this work changed. Options-off hashes unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe
9dfd6f4aef29 08f5ed47fe37`.

**Still-not-done round (2026-12-10)**
The owner asked for every item under "Still not done" to be fixed. Nine lanes, one read-only review per lane (each
finding proven by running it), a fix pass, then a look in a real game window. Lane docs are in `docs/g12/close12/`.
- Computer player numbers ([aiwave12.md](g12/close12/aiwave12.md); tactical_ai only): a ready wave stays home while
  a much bigger enemy army is about, so 71% of planned waves strike (15 of 21, was 60%). Reconnaissance parties look
  at the road the next wave takes when the enemy base cannot be watched: 9 missions in three matches, all 9 reached
  their target alive. The first catalog unit comes at about 10 to 14 minutes, and Human B and Shadow now have
  catalog roles.
- Computer use of the VTOL and the Hook ([aiair12.md](g12/close12/aiair12.md); tactical_ai only): a computer Human A
  side at stage 10 builds a Counter-Ghost Garage, an Insert VTOL Pad and one QRF VTOL (in Last Protocol also a
  Medevac Helipad and a Hook). While its wave is on its way the VTOL loads soldiers, flies them to the wave's flank
  and fast-ropes them down; only the men who were aboard then attack. In Last Protocol it books medevac lifts.
- Save and load with men inside a carrier (found by the aiair12 review; `sim/systems/transport.gd`,
  `tests/test_carrier_save12.gd`): a save taken while soldiers ride any carrier, a player's APC included, used to
  load into a match that played out differently once they got out. Fixed; a save in the middle of a computer VTOL
  lift now ends on the same hash as the unbroken match.
- Drawing ([draw12b.md](g12/close12/draw12b.md)): units from a spawn system (CN facility units, drone bays, Machine
  skirmish waves, threat spawns, the LP director, Hive replication, Patron mercs, the robot fleet and others) get
  their picture built ahead once that system runs in the match: 30 such types spawned at once showed the stand-in
  icon for 17 frames before, 0 after. Facility-sign and effect pictures are read on a worker thread: main-thread
  reads at view setup 143 before, 52 after.
- Muzzle points ([muzzle12b.md](g12/close12/muzzle12b.md), [muzzle12c.md](g12/close12/muzzle12c.md)): the Patron
  CAS shot point is on the drawn jet in all 8 facings. Five Shadow aircraft (Stealth Transport, Silent Rotor,
  Stealth Drone, Shock Drone, Recon Drone) drew their flash up to 26 px under the aircraft; now 1.4 px or less from
  the gun. The robot mule, strike drone and cargo carrier never fire and carry no shot points. The Amphib Crawler,
  Artillery Node, OP Tactical APC, Recovery Truck and two Spider Killer facings were set by hand onto the drawn gun.
- QRF VTOL ([vtol12b.md](g12/close12/vtol12b.md)): rope, health bar and door-gun fixes; the art rebuilds
  byte-identical from the current code.
- Medevac Hook and fleet helicopter ([hook12b.md](g12/close12/hook12b.md)): a player's order to a helicopter on a
  lift cancels the lift cleanly before the casualty is aboard, and a waiting lift no longer takes that helicopter
  back until the order is done. After a lift the Hook takes the next waiting lift or flies home. It turns to a
  facing that shows its hoist door to the camera. A fleet helicopter whose casualty is admitted another way is
  released at once.
- Scenario writer ([scen12b.md](g12/close12/scen12b.md)): Easy and Hard scale the map's own computer units and
  buildings too. A written scenario chooses who decides the end; with "the scenario alone" no map trigger and no
  headquarters rule ends the match.
- Timber ([timber12b.md](g12/close12/timber12b.md)): with the lane shut, the park cell on the building edge is
  closed to every unit except the building's own timber vehicle, and every kind of order is sent round a shut lane.
- Real window ([window12.md](g12/close12/window12.md)): the paused far-zoom view looks right. The VTOL drop and the
  Hook hoist both play from start to end. What looked wrong is listed below.

Full regression after the round: all 317 test files, 2,460 tests, 0 failures (2026-12-10, run
`.plan/s12/tmp/orch/full/fin8*`). One test group ran out of memory with five groups running at once; the rest of
that group was rerun alone and passed. Two art tests failed to load six sheets in the crowded run and passed when
run alone. Options-off state hashes on five seeds: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29
08f5ed47fe37, the same as before the round.

**Still not done**
- Owner has not looked in game at: the hunting numbers, the food numbers, the redrawn Forward Repair and Patron
  Office.
- Owner choices that stand: in ordinary matches the computer builds no units while it saves and no catalog units;
  the Hook has a medical job only in Last Protocol.
- Computer player (tactical_ai): research while building units is 11 projects against a goal of 18 (Human A v
  Machine, six seeds); closing it needs a change to how the computer pays for its research building. Fewer waves
  leave (34 to 27). Missions are early two-soldier road reconnaissance; sabotage and raids are still rare. Shadow
  builds a catalog unit in one match of three.
- Computer VTOL and Hook (tactical_ai): lifts are rare. In three 30,000-tick skirmishes measured after the last
  change, one match had 2 lifts and two had none; in one of those the VTOL was never queued. A rest period in the
  saving rule was tried and removed: with it the garage was never built (6 of 6 matches). Saving for the VTOL still
  costs the side waves; the count after the last change is not measured. Only about 3 of up to 6 picked men board.
  The VTOL does not protect itself. The Hook flew 1 of 244 bookings in the Last Protocol match (fleet helicopters
  are nearer).
- Hook in a real window, night Last Protocol map: the hull is grey on dark ground under the pale rotor disc and
  looks washed out; the hoist cable is hard to see or not seen at all; the litter is drawn on top of a wall when
  the casualty lies against it.
- VTOL in a real window: the first man down a rope showed the stand-in figure for a moment when no rifleman had
  been on screen before. Side-on, the two ropes still read as one line. The selection ring stays on the ground in
  the hover (only the bar moves up); the owner has not confirmed that. Side-on, the door gun can hardly be seen.
  Not watched: the ring and bar with the VTOL selected, the side-on facings, the door gun firing.
- Drawing: a unit type whose spawn system has not started yet in the match, the LP base army at match start, the
  Hive roster units and units from systems with no entry are not built ahead and can show the stand-in icon for
  about 0.3 s. Building ahead uses more picture memory (33.6 to 67 MB against 16.8 MB). The ground and 2 overlay
  pictures are still read on the main thread at setup.
- Muzzle points: the other older units' points are only shown to agree with their own flash rule, not checked by
  eye. The Mauler, the Spider Layer, three Spider Killer facings and a few gun-end-on facings shoot from the body.
  The Recon Drone's point is about 1 px under its barrel tip.
- Scenario writer: if an objective can no longer be met, the match runs on until the time limit or until the
  player quits. Scenarios saved earlier and the built-in templates keep "the map's rules too". Not seen in a game
  window.
- Timber: checked in test layouts, not across many full matches with land use on. A unit standing on an inner lane
  cell when the lane shuts is pushed out in one jump of about 1 tile.

## Owed from the first slice

All four are closed:

- Full regression (S1-07): run on `eb73a2dd` on 2026-12-03 ([REGRESSION_2026-12-03.md](g12/REGRESSION_2026-12-03.md));
  the close-out run is listed above.
- Owner playtest of `PLAY_G12_1.bat` (S1-08): done 2026-12-03, approved.
- Owner review of the art backlog (S1-03), the Delver worm motion and the Vanguard game-size look: covered by the
  same approval ("i approve of g12 in full").
- `tests/test_art_g3b.gd` "sane frame size": the limit was raised from 128 to 256 px by the owner on 2026-12-06.
