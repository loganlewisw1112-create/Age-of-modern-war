# ed12x: a few more map editor tools

The owner asked for the map editor to get "slightly more capabilities", like the cancelled tester mode
(unlimited resources, place anything anywhere) but kept small. This is what was added.

## What was added

### Players tab
- **Timber** is now in each player's start stock, beside salvage, ore, fuel and ammo.
- **Credits** go up to 1,000,000 (was 50,000).
- **Unlimited** box for each player. When it is ticked, that player never runs short of anything in the
  match: credits, salvage, ore, fuel, ammo, timber, rare metals (every key in `SimWorld.LEDGER_KEYS`).
  The tick is saved with the map (`"unlimited": true` on the player) and goes into the match as the side's
  `unlimited` key. Hover the box for a tooltip.

### Test Play options (the **Play options** button right of Test Play opens a small pop-up with both boxes)
- **Instant build**: every building finishes the moment it is placed, for every player (also a foundation
  placed with "Built" off finishes as soon as a work crew touches it). Match cfg key `instant_build`.
- **Reveal map**: you (every human side) see the whole map all match, no fog. Match cfg key `reveal_map`.
  This reuses the existing scenario trigger "reveal" (a whole-map reveal that is re-applied after each fog pass).
- These two are not saved in the map. The editor remembers them between sessions in the game's own user
  settings file (section `editor`, keys `test_instant_build` and `test_reveal_map`; see ed12y below).

### Units & buildings tab
- **Free placement** box. When it is ticked, units and buildings go down on any ground (water, rock,
  cliffs), may overlap each other and the start areas, and skip the airfield room and shore rules. Only
  "off the map" is still refused.
- Each thing placed this way is marked in the map file (`"free": true` on that entity). Validate,
  Test Play and saved-map loading skip the ground and overlap checks for those entities only, so the map
  loads and plays with them where you put them. Things placed with the box off keep every rule.
- In the match a freely placed unit is not pushed out of ground it could not normally stand on
  (`free12` on the unit; `Movement._rescue` leaves it alone).

## How to use it
1. Players tab: set credits and stock, or tick **Unlimited** for a player.
2. Units & buildings tab: tick **Free placement**, then click anywhere to place.
3. Top bar: press **Play options**, tick **Instant build** and/or **Reveal map**, then press **Test Play**.

## How it is built (all off by default)
- `sim/world.gd`: a side with `unlimited` gets the key on its faction; `can_afford` always says yes for it and
  `spend` tops every ledger key back up to at least 1,000,000 (`UNLIMITED_FLOOR`), also once at match start,
  so code that reads the balance directly sees plenty.
- `sim/systems/construction.gd`: with cfg `instant_build` a new foundation is completed at once; the completion
  steps moved into `_finish` (same steps, same order).
- `sim/map_io.gd`: player `unlimited` -> side `unlimited`; cfg `reveal_map` -> whole-map trigger reveal for human
  sides; entity `free` -> validate skips its ground/overlap/shore checks and the spawned unit gets `free12`.
- `sim/systems/movement.gd`: `_rescue` returns early for a `free12` unit.
- Editor: `ed2_tab_players.gd`, `ed2_tab_units.gd`, `ed2_scenario.gd` (`test_play_cfg(path, seed, opts)`),
  `editor_panels.gd` (the two boxes).
- None of these keys exist unless one of the new boxes is ticked, so ordinary matches are unchanged.

## Checks
New test file `tests/test_editor12x.gd` (5 tests):
- an Unlimited human side with land use on: 400 purchases of every Human A building cost (timber included) and
  a cost of 9,000,000 of every key are never refused, no key ever drops below 1,000,000; then 30 real build
  orders through the command path: no order refused for money or materials;
- Instant build: the building is complete at once, full health, ConstructionCompleted sent; with the option off
  it is still under construction; an unbuilt foundation finishes when a crew reaches it;
- Free placement: off, a soldier cannot go in water; on, a soldier and a building go in a pond, overlapping;
  the map validates with 0 issues (without the `free` key the same spots are refused), saves, reads back with
  the same cells, and in the match both are where they were put after 30 ticks;
- Players tab and Test Play boxes: timber stock, 1,000,000 credits, Unlimited on/off (off removes the key),
  both boxes feed the cfg; Reveal map: the human side sees every cell; boxes off: fog and no reveal as before;
- options off: no new keys in a plain match, cfg or map file; spend and can_afford work as before.

RESULT test_editor12x pass=5 fail=0
RESULT existing editor tests (test_editor_core 10, test_editor_g5 4, test_editor_g6 8, test_editor_scenario 5) pass=27 fail=0
RESULT test_save 6, test_save_scale 1, test_land12 7, test_wood12u 9, test_map_io 12 pass=35 fail=0
RESULT combined run (10 files) pass=67 fail=0, TESTS OK, 0 script errors
RESULT parse check (--check-only) of the 9 changed .gd files: 0 errors; all files LF
RESULT options-off hashes: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37 (all five equal)
RESULT windowed editor demo tour (timeout 120): rc=0, Players tab and top bar fit without overlap

Screenshot (windowed, the editor demo tour): `.plan/s12/tmp/ed12x/players_testplay.png` (Players tab with the
Unlimited boxes and timber, top bar with Instant build and Reveal map). The Units tab with the Free placement box:
`.plan/s12/tmp/ed12x/demo/08_units_tab.png`.

## Not done
- No tester-mode lock or passcode (dropped by the owner).
- Reveal map shows the map to human sides only. Computer players keep their fog, so they still play fair.
  This is on purpose and stays.

Changed in the final regression (2026-12-07): with the two boxes in the top bar, the bar ran off the screen at UI scale
150% (`test_ui_fit`: 1432 px wide on a 1280 px screen). The boxes moved into a pop-up under one **Play options** button.
They work as before, and the fit tool reports no issues on the editor at 75, 100 and 150%.

## ed12y: the gaps closed (2026-12-07)

### Instant build now covers everything a player builds
With the match cfg key `instant_build` (Test Play box **Instant build**), for every player, human or computer:
- buildings and foundations (as before), and the understrike entrance;
- fortification lines (walls, gates, towers laid with a line order): every segment stands on the next fortify tick
  after the line is ordered, when a builder on the line takes its next job (`fortify.gd`);
- fieldworks: they are built through the normal build step, so a crew finishes one on the first touch;
- rail: the whole line is laid at once once an engineer is on the job, each tile still paid for (`rail.gd`);
- minefields: every mine is laid at once, each still paid for; if the money runs out the engineers go on as
  usual (`mines.gd`);
- bridge layer: the span is down on the next tick (`mobility.gd`);
- hangars, hangar upgrades and the extra airstrip: ready on the next airfield pass (`airfield.gd`);
- understrike: a new floor is dug at once, rooms are ready at once, a bored exit and a rear stairway open on the
  next pass (each still needs bunker power and a working shaft, as always; a borer that bores an exit waits out
  only its cooldown, not the bore time it skipped), dig plans on a floor are dug and fitted in one pass
  (`understrike11.gd`, `understrike_floor11.gd`, `understrike_works11.gd`);
- command-network facility upgrades: done at once (`cn_facility.gd`).
Every one of these asks `Construction.instant(w)`. The key is absent in a normal match, so nothing changes there.
- a wall turret the facility rebuilds by itself after it is lost: the site is up at once, paid as usual, with no
  job for an engineer (`wallturret7.gd`; fix round 2026-12-07).
Not covered: the farm, food, repair and timber systems (other lanes own them).

### Free placement in Live
With **Free placement** ticked, placing while Live runs skips the ground and overlap rules too. The Live unit is
marked like a freely placed map unit, so it is not pushed out of water or rock. The map itself is not changed.
With the box off, a building placed while Live runs now needs buildable ground under its whole footprint (the
same ground rule the map check uses). Before the fix round it went down anywhere, water included.

### The Test Play boxes are remembered
Ticking or unticking a box saves it at once in the user settings file. The next editor session starts with the
same ticks. A headless run (tests, tools) starts with both off and never writes the player's file.

### Checks
- New test file `tests/test_ed12y.gd` (18 tests): instant build for a wall line, rail (15 tiles, all paid), a
  minefield (every mine laid), the bridge layer, a hangar, understrike (entrance, new floor, room) and a facility
  upgrade, each against the same order with the option off; Live free placement (off: refused in water; on: the
  soldier stands in the pond after 30 Live ticks, the map is unchanged); the same for a building (Company HQ);
  the boxes come back ticked in a new session, feed the Test Play cfg, and an unticked box stays off.
  Fix round and review (2026-12-07): the hangar upgrade, the extra airstrip, a bored exit, the borer's lock-out,
  the rear stairway and a dig plan, each on and off; the facility's own wall turret rebuild under Instant build;
  a Live building refused on water and on another building with the box off, placed with it on.
- RESULT test_ed12y pass=18 fail=0
- RESULT test_editor12x, test_ed12y, the four older editor test files, test_fort, test_fieldworks, test_rail,
  test_mines, test_mobility, test_airfield, test_airfield_g6, test_understrike11, test_understrike_works11,
  test_facility71 and the seven tests that use the settings store (22 files): pass=184 fail=0, TESTS OK
- RESULT options-off hashes: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37 (all five equal)
- RESULT editor fit (1280x720 to 3440x1440, UI scale 75, 100, 150 %): FIT RESULT screens=12 controls=1164 issues=0
