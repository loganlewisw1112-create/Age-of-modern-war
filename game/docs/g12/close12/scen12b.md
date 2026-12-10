# scen12b: scenario writer, difficulty and who decides the end

Bullet 8 of "Still not done" in `docs/G12_LATER_SLICES.md`. Two items. Both live only inside the scenario writer and
the scenario system; a match without a scenario does not run any of it.

## 1. Easy and Hard scale the map's own forces too

### Before
With a Map Editor map and "Use the map's own units, buildings, triggers and win rules" on, Easy and Hard scaled only
the scenario's own placed forces. The map's own enemy units came as the map had them on every difficulty.

### Now
When the map's units are in use, the difficulty scales them by the same rule and the same number as the scenario's
own forces (`ScenarioGen12._handicap`):
- Every side but the first is the opposition. Your own map units are not scaled.
- A group of n units (or buildings) of one type becomes max(1, round(n x military)). Easy is x0.6, Hard x1.5.
- Not scaled: anything with a tag (an objective, a way to lose or a map trigger may count it), units in a company or
  carrying cargo, and buildings that are a headquarters or hold a garrison or an air field.
- Fewer (Easy): the last placed of the group are taken away before the match starts (no wreck, no loss counted).
- More (Hard): the copies stand on the nearest free ground next to the group, facing the same way.

The Map page line under the switch now ends with "Easy and Hard scale the map's untagged units and buildings of the
computer's sides like your own placed forces (x1.5 on this difficulty); tagged ones, headquarters, companies and
garrisons stay as the map has them." The difficulty list's tooltip says it too. The after-action report has a line
such as "Difficulty: the map's own computer forces x1.5, 6 before, 9 now (tagged ones are never scaled)".
A map unit or building that MapIO could not place where the map puts it (off the map, for example) is not scaled;
the report then adds "Difficulty: 1 of the map's computer units or buildings could not be placed where the map puts
them, so they were not scaled" instead of skipping it without a word (review fix, scen12br).

My scenarios, where Easy or Hard is picked before Start, now says it too (review fix, scen12br): under the
objectives of a written scenario it shows "Easy and Hard scale the map's own computer units and buildings too
(untagged ones), by the same number as the scenario's forces." (or "...scale the scenario's own computer forces."
without the map's units) and the "Who decides the end: ..." line. The Difficulty list and Start button tooltips say
the same.

### Numbers (test map: 4 untagged militia, 2 untagged signal masts, 1 tagged depot for the enemy)
| Difficulty | Militia before | Militia now | Masts before | Masts now | Tagged depot |
|---|---|---|---|---|---|
| Normal | 4 | 4 | 2 | 2 | 1 |
| Hard (x1.5) | 4 | 6 | 2 | 3 | 1 |
| Easy (x0.6) | 4 | 2 | 2 | 1 | 1 |

(The enemy side's own start package adds 1 militia on top in every row; the test counts it apart.)

## 2. Who decides the end

### Before
A map trigger that wins or loses a side, or the usual headquarters rule, could end the match before the scenario
decided. The report said so, but the scenario had no result and the records file did not keep it.

### Now
The Map page has a choice, **Who decides the end**:
- **The scenario alone** (the default for a new scenario, and for a template copied to My scenarios): its
  objectives, its ways to lose and its time limit, and the map's win rule when the map's rules are used (the scenario
  checks that rule itself and records the result, as world12z made it). No map trigger and no headquarters rule ends
  the match: the match runs with no win rule of its own ("endless"), and the map's triggers lose their win and lose
  actions (their other actions, such as messages, spawns and reveals, still run). Losing a headquarters puts no side
  out: every side is out only when it has no units and no buildings left (the rule MapIO already uses for sides placed
  without a headquarters). So that a match can still end when your side is gone, your side loses (reason
  "wiped_out") when it has no units and no buildings left, and (reason "side_out") if it is put out of the match any
  other way.
- **The map's rules too**: as before. A map trigger or the headquarters rule can end the match first; then the
  scenario has no result, and the report says so.

The line under the choice says what it means. The report has a "Who decides the end: ..." line. The choice is saved
in the scenario file as `ends_by: "scenario"` or `"map"`. A file without it (the built-in templates, scenarios
written before this) keeps the old behaviour ("map"), so the templates play exactly as before.

### Numbers (written scenario, objective survive 600 s)
- Enemy headquarters destroyed at 1 s. Before (and with "the map's rules too"): the match ended there by the
  headquarters rule, scenario result empty. Now with "the scenario alone": the match is still running at 11 s,
  scenario not decided.
- Map trigger "enemy wins" at 3 s. Before (and with "the map's rules too"): the match ended at 3 s, reason
  "trigger", side 2 the winner, scenario result empty. Now with "the scenario alone": 1 win action taken out, the
  trigger's message still shows, the match is still running at 10 s.
- Your side destroyed at 1 s: with "the scenario alone" the scenario is lost (reason "wiped_out") within a second,
  side 2 wins, and the report says "Lost: your side had no units and no buildings left".
- Review fix (scen12br). Your own headquarters destroyed at 1 s, "the scenario alone". Before the fix: your side was
  marked out ("has been eliminated" alert), every order was refused ("Issuer is not an active side."), and the match
  did not end, so you watched with no control until the time limit or for ever. Now: both sides stay in, no
  elimination alert, your move order is taken, the match goes on and the scenario decides. The same for the enemy
  headquarters: before, the computer side was marked out and stopped thinking with 7 units and buildings left; now it
  stays in and keeps playing.

## Files
| File | Change |
|---|---|
| `sim/systems/scenario12.gd` | `ENDS`, `ends_by()`, `ends_text()`; `setup()` calls the new `_scale_map_forces()` (map's rules on) and `_scenario_alone()` ("scenario"); `on_tick()` loses by "wiped_out"; `validate()` checks `ends_by`; `report_lines()` adds who decides, the wiped-out reason and the difficulty line; `copy_of()` gives a copy without the key "scenario". |
| `sim/systems/scenario12.gd` (scen12br) | `_scenario_alone()` puts every side on Victory's no-headquarters list; `on_tick()` loses by "side_out"; `_scale_map_forces()` counts map entries it could not find; `report_lines()` says both. |
| `presentation/menu/scenario_menu.gd` (scen12br) | `rules_lines()` and `_show_rules()`: My scenarios shows what the difficulty scales and who decides the end; Difficulty and Start tooltips. |
| `presentation/menu/scenario_writer12.gd` | "Who decides the end" choice (`WriterEndsBy`) and its line (`WriterEndsText`) on the Map page; `set_ends_by()`; new scenarios start with "scenario"; the map line and the difficulty tooltip name the scaling. |
| `tests/test_scen12b.gd` (new) | Nine tests, below. |
| `docs/g12/close12/world12z.md`, `docs/g12/SCENARIOS_AND_REPLAY.md` | The lines this fix made wrong. |

## Checks
`tests/test_scen12b.gd`:
- Difficulty: the numbers in the table above for Normal, Hard and Easy; the tagged depot and your own tagged
  riflemen unchanged; the report line on Hard and Easy and none on Normal; still there after 2 s; two Hard matches
  give the same state hash; the Map page line names the scaling.
- The writer: a new scenario has "the scenario alone"; the choice and its line are on the Map page; "map" survives a
  save and load (same hash); an unknown value is a problem; a copied template gets "scenario"; the templates
  themselves have no key.
- Headquarters rule, trigger and wiped out: the numbers above, in both modes.
- Each fix fails when taken out (checked by commenting out each call): no scaling fails the difficulty test; no
  `_scenario_alone` fails the headquarters, trigger and wiped-out tests; no wiped-out line fails the wiped-out test.
- Review fixes (scen12br), four more tests, each failing when its fix is taken out (checked 2026-12-10, line
  replaced by `pass` or `false`, then put back): losing a headquarters puts no side out (both sides in, no
  elimination event, the player's move order taken); a side put out another way loses by "side_out"; a map militia
  off the map is counted and reported; My scenarios shows the scaling line and who decides, with the tooltips.

Run: `bash tests/run.sh --only=test_scen12b,test_world12z,test_scenario12,test_scenario_gen12,test_scenario_ui12,test_scenario_writer12`
(every test file that names `scenario12`) gave `RESULT pass=35 fail=0 files=6` and `TESTS OK` (2026-12-09), and
after the review fixes (scen12br, 2026-12-10) `RESULT pass=39 fail=0 files=6` (log `.plan/s12/tmp/scen12br/tests.log`).
Options-off hashes, 2026-12-10, after the review fixes: `runs_c.gd -- --cfgs=base --seeds=1,2,3 --ticks=14000` gave
6ee9c0407535 9e73727e09b4 6520b431c8fe, and `runs_c.gd -- --cfgs=base --seeds=4,5 --fa=human_b --fb=machine
--ticks=14000` gave 9dfd6f4aef29 08f5ed47fe37: all five unchanged (logs `.plan/s12/tmp/scen12br/hash_a.log`,
`hash_b.log`).

## Still not right
- With "the scenario alone", if every enemy side is gone but an objective can no longer be met (for example "kill
  20" with 15 enemies left on the map), the match runs on until the time limit, or until the player quits.
- Scenarios saved before this change have no choice in their file and keep "the map's rules too" until the player
  picks the other one.
- Hard copies of map units are placed on the nearest free ground; on a crowded map some may not fit (none were left
  out on the test map). The report line counts the ones actually placed.
- Skipped from the review (owner 2026-12-10, "fix the bugs and gaps only"): the map's units are still matched to
  their map entries by exact point, not tagged with their entry when placed; an entry that cannot be matched is now
  counted in the report, not scaled.
- Not seen in a window (the rules allow Godot only with `--headless`); the choice is checked by the tests only.
