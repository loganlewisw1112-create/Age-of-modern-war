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
- These two are Test Play settings for this editor session; they are not saved in the map.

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
- Instant build covers buildings made through the normal build order and foundations; walls, fieldworks and
  other systems with their own build steps keep their own speed.
- Reveal map shows the map to human sides only; computer players keep their fog.
- Free placement is not applied to Live mode placing (Live keeps its rules).
- The Test Play boxes are not remembered between editor sessions.

Changed in the final regression (2026-12-07): with the two boxes in the top bar, the bar ran off the screen at UI scale
150% (`test_ui_fit`: 1432 px wide on a 1280 px screen). The boxes moved into a pop-up under one **Play options** button.
They work as before, and the fit tool reports no issues on the editor at 75, 100 and 150%.
