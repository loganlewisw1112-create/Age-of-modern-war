# world12z: scenario writer maps, and animals

Two items from "Still not done" in `docs/G12_LATER_SLICES.md`.

## 1. A Map Editor map in a scenario can bring its own things

### Before
A scenario on a map made in the Map Editor got only the map's land, resources and player starts.
`Scenario12.config` always set `scenario_rules` off, so the map's own units, buildings, triggers and win rule were
thrown away.

### Now
The Map page of the scenario writer has a switch under the map list:
**"Use the map's own units, buildings, triggers and win rules"**.

- **Off** (the default, and every scenario saved before this): as before. Only land, resources and player starts.
- **On**: the match also gets
  - the map's placed units and buildings, with their tags, stock, garrisons and air fields;
  - the map's regions and triggers (they run as they do in a Map Editor Test Play);
  - the map's win rule, checked by the scenario (see "Who decides the result" below).
- Side 1 takes the map's first player start, side 2 the second, and so on (slot order). Each side gets the units,
  buildings and stock the map gives that player.
- The scenario's own forces and objectives go on top: they are placed after the map's units, and the scenario is
  won or lost by its own objectives as before, unless the map's win rule is met first (below).
- Objectives can name the tags on the map's own units and buildings. The tag lists on the Objectives page show them
  beside the tags from the Forces page. Example: a map with a tagged depot, and an objective "Destroy the group
  'depot'". A tag that is on the map's units and on the scenario's own forces too is listed as a problem: the two
  groups would otherwise count as one.
- Under the switch, one line says what the map brings, for example: "This map has 5 units and 1 building for the
  sides in this scenario, 1 region, 1 trigger and 24 resource fields. Win rule: your objectives decide; the map's
  own (survive 420 s) also ends the scenario if it is met first, won if you meet it, lost if the enemy does." It
  also says when a side's faction differs from the map player's (the map's units keep the map's faction), how many
  units belong to player starts the scenario does not use, and how many minefields the map lays (minefields are not
  counted as units).
- The switch is greyed out for a built-in map. Picking a built-in map turns it off.
- The choice is saved in the scenario file as `map_rules: true`.

### Who decides the result (worldfix12, after the review)
The review found that the map's win rule replaced the match's win rule and could end the match before the
scenario's objectives were done. The scenario result then stayed empty: not won, not lost, nothing saved in the
records. Example: map rule "survive 420 s", scenario objective "survive 600 s". The match ended at 420 s and the
scenario said nothing.

Now:
- The match keeps the scenario's usual win rule. The map's win rule is kept apart (`map_win12` in the match config)
  and the scenario checks it itself once a second, after its own objectives.
- Objectives all done first: the scenario is won, as before.
- The map's rule met first: the scenario ends there. It is won if your side met it, lost if an enemy side did. Its
  result says so with the reason `map_rule`, so the records file keeps it.
- The objective list in the match shows the map's rule as its last line ("The map's win rule: survive 420 s. Met
  first, it ends the scenario"). The after-action report says "Ended by the map's win rule (...): you met it first"
  or "the enemy met it first".
- If the match ends some other way before the scenario decides (a map trigger that wins or loses a side, or the
  usual headquarters rule), the report now says "The match ended (reason) before the scenario's objectives decided
  it" instead of nothing.

### Files
| File | Change |
|---|---|
| `sim/systems/scenario12.gd` | `config()`: with `map_rules`, keeps `scenario_rules` on and calls the new `_map_rules()` (side slots, side stock; the map's win rule goes into `map_win12`). New `map_tags()`: the map's tags for the player starts in use. `validate()` accepts those tags and lists a tag that is on both. `setup()` adds the map's tagged units and buildings to the scenario's tag lists. worldfix12: `on_tick()` checks the map's win rule (`map_rule()`, `_map_rule_team()`); `board()` and `report_lines()` show it (`map_rule_text()`). |
| `presentation/menu/scenario_writer12.gd` | The switch and its line on the Map page; `set_map_rules()`, `map_rules_text()` (worldfix12: names the map's rule and says it can end the scenario; counts minefields on their own); `tags()` lists the map's tags; picking a built-in map drops the switch. |
| `tests/test_world12z.gd` (new) | Eight tests, below. |
| `docs/g12/close12/scen12.md` | Two lines that said the map brings only its land now point here. |

A match without a scenario, a template scenario, and a written scenario with the switch off all set up exactly as
before: the new code runs only when `map_rules` is true.

### Checks
`tests/test_world12z.gd`. The test writes a Map Editor map (river_crossing_s, seed 3) and adds to it 3 tagged
riflemen for player 1, a tagged signal mast ("depot") and 2 militia for player 2, a region, a trigger that says a
line after 5 seconds, and a win rule "survive 420 seconds".

- Switch off: no problems; the config has the map's rules off; in the match none of the map's units are placed and
  the scenario's own five-man team is.
- Switch on (clicked through the switch itself): the line names 5 units, 1 building, 1 region, 1 trigger; the tag
  list has "depot" and "team"; a destroy objective on "depot" has no problems; the file keeps the switch (same hash
  after saving and loading); the config has the rules on, side slots 0 and 1, the survive-420 rule kept for the
  scenario (`map_win12`) and the match's usual win rule, and is valid. In the match: the depot, the 3 riflemen and the 2 militia are placed, the scenario's own team of 5 is on top,
  the objective sees the depot, the region is there, the trigger has fired by tick 300, and two matches give the same
  state hash. With the depot gone, the destroy objective is done.
- Built-in map: picking one drops the map file and the switch, the switch is greyed out and cannot be turned on,
  and the config has no map file and no rules flag.
- worldfix12, both orders: scenario objective survive 20 s against map rule survive 40 s: won by the objective at
  20 s, no reason. Map rule survive 20 s against objective survive 40 s: the match ends at 20 s, side 1 wins, the
  scenario result is won with reason `map_rule`, the board's map-rule line is done and the report says "you met it
  first". Map rule survive 20 s for the second player start only: lost with reason `map_rule`, side 2 wins, the report
  says "the enemy met it first".
- worldfix12: the tag "scouts" on the map's riflemen and on the scenario's team is a problem; with the switch off it
  is not. A map with 5 units, 1 building and a minefield says "5 units and 1 building" and "1 minefield".
- Each worldfix12 test fails with its fix taken out (checked: map rule, shared tag, minefield count).

Run: `bash tests/run.sh --only=test_world12z,test_scenario_writer12,test_scenario12,test_scenario_ui12,test_scenario_gen12,test_editor_scenario,test_replay12,test_ui3`
gave `RESULT pass=41 fail=0 files=8` and `TESTS OK` (2026-12-08, after the last code change).

With every option off, the state hashes are the same as before: `6ee9c0407535 9e73727e09b4 6520b431c8fe` (base,
seeds 1 to 3) and `9dfd6f4aef29 08f5ed47fe37` (Human B against Machine, seeds 4 and 5), 14,000 ticks each
(`.plan/s12/tmp/ai12d/runs_c.gd`; logs in `.plan/s12/tmp/world12za/`).

worldfix12 run: `bash tests/run.sh --only=test_eco_match12,test_farm12,test_food12,test_hunt12,test_scenario12,test_scenario_gen12,test_scenario_ui12,test_scenario_writer12,test_sim12f,test_world12z,test_map_io,test_victory`
gave `RESULT pass=111 fail=0 files=12` and `TESTS OK` (2026-12-08, after the last code change). Options-off hashes
unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (`.plan/s12/tmp/worldfix12a/`).
`docs/G12_LATER_SLICES.md` line 355 still calls this item open; the change is asked of the orchestrator (board need
`g12.later_slices`).

### Still not right
- Hard and Easy scale only the scenario's own forces, not the map's units. (Fixed by scen12b: they scale the map's
  untagged computer units and buildings too. See `scen12b.md`.)
- The map's win rule is checked once a second by the scenario, so it can end the scenario up to one second later
  than the same rule would end a plain Map Editor match.
- A map trigger that wins or loses a side, or the usual headquarters rule, can still end the match before the
  scenario decides. The report says so, but the scenario result stays empty and the records file does not keep it.
  (scen12b: the writer now has "Who decides the end"; with "the scenario alone", the default for a new scenario, no
  map trigger and no headquarters rule ends the match. See `scen12b.md`.)
- A map whose win rule this build does not know (an old "hq" file) keeps the usual win rule; the line on the Map
  page says "the usual one".
- If the map has fewer player starts than the scenario has sides, the problem list says so (the match check), but
  the switch itself does not.
- Not seen in a window: the rules allow Godot only with `--headless`, so the switch is checked by the tests only.

## 2. Animals change nothing in play

I read the ecology section of `docs/g12/FORGE_AND_XENOGENESIS.md` and searched every doc under `docs/g12/` and the
G12 and G13 scope docs. None of them says what animals should do in play. The nearest owner rule is food (farms make
food, the army eats it, 2026-12-07), and the G13.1 scope still has an open owner question about herds (decision 26).

So nothing was built. I asked the owner on the board (need `owner.design`, seq 2842) with three options:

- A. Hunting: behind ecology and land use, an idle foot unit in a region with grazers or browsers takes a little
  food from them every 30-second step; fewer animals after shelling means less food.
- B. Startled herds: behind ecology, when fighting strips a region its animals scatter and the nearest side sees a
  short alert with the direction (a scouting cue).
- C. Keep animals as they are (they show how much the fighting has hurt the land) and close the item.

The owner chose A (hunting) on 2026-12-08. It is built: see `hunt12.md`.
