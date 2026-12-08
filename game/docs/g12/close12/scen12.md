# Scenario writer (scen12): a screen for writing a G12 scenario by hand

Before this, the Scenarios screen could only start the fourteen challenges and five lessons made from templates. A
definition could be written as data, but there was no screen for it. Now there is one.

## What the player does

Main menu, Scenarios, My scenarios (a new fourth button beside Commanders Crucible, Black Operations and Academy).
"Write a new scenario" opens the writer; "Edit" opens the selected one in it.

The writer has a top line (name, seed, difficulty), five pages and a problem list:

- **Map and sides**: a built-in map, picked from the Map Editor's map list with its preview. Two to four sides, each
  with a name, faction, stage, team, starting credits, a doctrine, and who plays it (the computer, or nobody, so it
  stands still as in the Academy lessons). The first side is you.
- **Match options**: supply cap, season, day and night, soldier depth, special operations, named soldiers, land use,
  tactical AI. Each one has its plain explanation beside it.
- **Forces**: groups of units or single buildings placed at the start, for any side: what (that side's units and
  buildings for its faction and stage), how many (1 to 60), where (a side's base, the base it faces, the centre, or a
  point on the way between the bases, moved some cells right and down) and an optional tag.
- **Objectives**: all seven objective types of the schema (destroy a tagged group, hold out, bring units to a place,
  hold a place, destroy a number of enemies, finish special operations missions, have a stock of a resource), each
  with its own numbers, a text, a hint, optional or required, and which other objectives it waits for. Below them
  the ways to lose (too few units left, or any of a tagged group destroyed) and the time limit.
- **Briefing**: the text read before the match.

An objective's text is written from its type and numbers ("Hold the centre of the map for 30 seconds") and keeps
following them until the player types their own. Tags are chosen from the tags on the Forces page.

Every change is checked straight away. The problems are listed under the pages in plain words, for example
"Objective 2: switch Special operations on (Match options page)." or "All sides are on the same team: there is
nobody to fight." Save and start stays off while there are problems. Save always works, so an unfinished scenario
can be kept; My scenarios marks it "unfinished" and will not start it.

My scenarios lists every file in the scenarios folder with its briefing, objectives, ways to lose, time limit and
best local score, loads the scenario's own seed and difficulty (both can still be changed), and starts it the same
way as a challenge. A file that cannot be read is listed as "cannot be read" and cannot be started or edited.

## How it works

| File | Change |
|---|---|
| `presentation/menu/scenario_writer12.gd` (new) | The writer screen. Every edit goes through `set_title`, `set_side`, `set_option`, `add_asset` / `set_asset`, `add_objective` / `set_objective` / `remove_objective`, `add_fail` / `set_fail`, and so on; the controls call the same functions, so the test drives the screen exactly as a player does. Reuses `ed2_map_browser.gd` for the map list and preview and `ed2_model.gd` for the unit and building palette. |
| `presentation/menu/scenario_menu.gd` | My scenarios family, Write a new scenario / Edit buttons, problem lines for unfinished files, `open_writer`, `close_writer`, `debug_open_writer` (screenshot hook). The three template families behave as before. |
| `sim/systems/scenario12.gd` | `config()` now passes `services.supply` (only when it is not "standard"). New: `USER_DIR` (`user://scenarios`), `normalize` (whole-number floats back to integers after JSON), `slug`, `path_for`, `free_id`, `save_file`, `load_file`, `list_files`, `problems`. `validate()` is unchanged. |
| `sim/scenario_gen12.gd` | The difficulty scaling moved out of `make()` into `_handicap()`, with the same steps in the same order. New `with_difficulty()` and `config_for()` apply a seed and a difficulty to a written scenario. |

`Scenario12.problems(definition)` is `validate()` plus three more checks: forces on a side that does not exist, a
first side left to the computer, and the first setup problem `SimWorld.validate_config` finds in the match the
definition sets up (map, number of sides, factions, stages, teams, match options). The writer then rewords the
sentences for its pages: objective numbers instead of ids in quotes, page names instead of field names.

Files: one JSON file per scenario, `user://scenarios/<id>.json`, keys sorted. The id comes from the name at the
first save (`my_bridgehead`; `my_bridgehead_2` if that file exists) and stays the same when the scenario is renamed,
so an edit saves over the same file. Objectives and ways to lose are numbered 1, 2, 3; when one is removed, the rest
are renumbered and the "waits for" lists follow.

Difficulty works as it does for the challenges: Hard multiplies the computer's placed forces that no objective
counts on by 1.5 and your credits by 0.7; Easy by 0.6 and 1.5. The saved file keeps the player's own numbers; the
scaling is applied when the match starts and written into the match's copy of the definition.

A match without a scenario, and every template scenario, sets up exactly as before: `config()` only adds `supply`
when a definition asks for it, which no template does, and `make()` runs the same steps as before (the template tests
pass unchanged).

## Checks

New `tests/test_scenario_writer12.gd`, five tests:

- a new scenario lists "no objectives yet (Objectives page)" and cannot be started;
- "Bridgehead" is written through the screen's own functions (map, sides with a faction change and a doctrine,
  supply high, winter, day and night, soldier depth, special operations, a tagged building, an untagged enemy group of
  4, a tagged five-man team placed a quarter of the way along the line, destroy, hold after destroy, an optional
  reconnaissance mission, a way to lose, 15-minute time limit). It has no problems, saves to the folder, is listed,
  loads with the same `Scenario12.hash_of` as before saving, opens in the writer again unchanged, saves an edit over
  the same file, and a second scenario with the same name gets `my_bridgehead_2`;
- My scenarios lists it with its seed 7 and Hard, Start gives a config that `SimWorld.validate_config` accepts, with
  supply, season, day and night, soldier depth, special operations and the doctrine in it; the enemy group of 4
  becomes 6, the tagged post stays 1, your credits are x0.7. Two matches started from that config are stepped 300
  ticks and end with the same state hash; the board has the 3 objectives and the tagged groups were placed (1 post,
  5 team). Edit opens it in the writer, Save and start asks for the match, the list shows the new name;
- the problems read in plain words (no field names, no ids in quotes), each fix clears its problem, and removing an
  objective renumbers the rest and their "waits for" lists;
- a broken file is listed as "cannot be read" and cannot be started or edited.

Run (only the named tests, as the brief asks):
`bash tests/run.sh --only=test_scenario_writer12,test_scenario12,test_scenario_ui12,test_scenario_gen12,test_editor_scenario,test_replay12,test_ui3`
gave `RESULT pass=34 fail=0 files=7` and `TESTS OK` after the last change.

Screenshot: one windowed run under `timeout 120` with `main.gd --autoshot`,
`.plan/s12/tmp/scen12/writer_objectives.png` (the worked example "Hold the Ford" on the Objectives page). The
`--debug-scenario-writer` flag needs a change to `main.gd` (asked for on the board, need seq 753, not applied
yet), so the run used `.plan/s12/tmp/scen12/shot_writer.gd`: it loads the real main scene, waits for the game's
boot signal, opens Scenarios and the writer, and main.gd's own `--autoshot` saves the window. Fixed after looking
at it: the difficulty box had no width and showed nothing; second counts showed 61 instead of 60 and the resource
amount 1501 instead of 1500 (a SpinBox steps from its minimum, which was 1; the minimum is now 0 and a 0 is reported
as a problem); the place and number labels on the hold row ran together; "Open from the start" and "Opens after 1"
are now "Opens at the start" and "Opens after objective 1". These fixes were not photographed again (the brief
allows one run); the tests were run again after them.

## Not done

- Only the built-in maps can be chosen; picking a Map Editor map gives a plain message and keeps the old map.
- Forces are placed by base, centre or the line between the bases plus a shift in cells, not by clicking the map.
- No delete button and no copy of a template into My scenarios; files are removed by hand from `user://scenarios/`.
- `--debug-scenario-writer` in `presentation/main.gd` waits on the orchestrator (need seq 753). Without it the
  screen is reached by the menus only.
- Only the Objectives page was looked at in a real window. The Map and sides, Match options, Forces and Briefing
  pages are covered by the tests but were not seen on screen.

## Close-out polish

The first four items of "Not done" above are done (lanes polish12, polish12b, polish12c).

### What changed
- **Map Editor maps.** The Map page lists the maps saved in the Map Editor (`user://maps/*.rtsmap`) beside the
  built-in ones. Picking one stores its file in the scenario (`map_file`); the match then uses that map's land and
  player starts, not its own units, triggers or win rules (`Scenario12.config` sets `scenario_rules` off). A file
  that cannot be read gives a plain message and the old map stays. Picking a built-in map again drops the file.
  (Later, lane world12z: a switch on the Map page now brings the map's own units, buildings, triggers and win rules
  too; see `docs/g12/close12/world12z.md`.)
- **Place by clicking the map.** The Forces page shows the map (256 px picture in a 260 x 260 box) with the player
  starts and a small square per force: green yours, red the other side's, yellow the one being placed. "Place on
  map" beside a force, then a click on the picture, puts that force at the clicked cell. It is stored as the centre
  of the map plus a shift in cells, so the match puts it on exactly that cell of the same map. The shift boxes now
  go from -250 to 250 cells.
- **Delete, with a question first.** My scenarios has a Delete button. It asks "Delete "<name>"?" and names the
  file; the answers are "Delete" and "Keep it". Only a `.json` file directly in the scenarios folder is removed.
- **Copy a template.** The template families have "Copy to My scenarios": the template with the seed on the screen
  becomes the player's own scenario, named "<name> (copy)" (id `my_<name>_copy`), with the difficulty chosen on
  the screen. It is saved, selected in My scenarios and opened in the writer.
- After looking at the screenshot: the place name "On the way from Opposition's base to your base" was cut off in
  its box; it now reads "From Opposition's base towards yours" ("From your base towards Opposition's" for your own
  forces). The map picture's tooltip called the round start marks squares; fixed.

### Checks
Four new tests in `tests/test_scenario_writer12.gd` (nine in the file now):
- a Map Editor map file (river_crossing_s, seed 3, written with `MapGen.to_file`) is listed on the Map page;
  picking it sets the map file, the scenario has no problems, the config has the file and the map's own rules off
  and is valid, the saved file loads with the same hash, two matches from it run 300 ticks to the same state hash
  and the five-man team is placed; picking a built-in map again drops the file;
- "Place on map", then a left click sent to the map picture's own input (picture drawn scaled to fit a 300 x 260
  box) sets the force to the clicked cell, the writer works out the same cell as the match, the click is used up,
  and in a started match every man of the five-man team stands within 4 cells of that cell;
- Delete only asks (file still there, the question names the scenario and the file), "Keep it" keeps it, "Delete"
  removes it and the list is empty, a second answer removes nothing;
- Copy to My scenarios writes one file named "<name> (copy)" with an id `my_..._copy`, family mine, no template
  generator; My scenarios shows it selected, the writer has it open with no problems, an edit saves over the same
  file and the copy starts with a valid config.

Run: `bash tests/run.sh --only=test_scenario_writer12,test_scenario12,test_scenario_ui12,test_scenario_gen12,test_editor_scenario,test_replay12,test_ui3`
gave `RESULT pass=38 fail=0 files=7` and `TESTS OK` after the last change. The first run had one failure in the new
click test itself: it sent the click for an unscaled picture, but the picture box is never smaller than 260 x 260,
so the picture is drawn scaled. The writer was right; the test now works the click out the way the picture is drawn.

Screenshot: one windowed run, `timeout 120` with `--debug-scenario-writer=forces --autoshot=...`:
`.plan/s12/tmp/polish12/writer_forces.png`. It shows the Forces page of the worked example "Hold the Ford", five
forces, each with "Place on map", and the map on the right with "Click the map to place force 4 (2 x Main Battle
Tank)." and force 4's yellow square 30% of the way from the opposition's base. The two text fixes above were made
after it and were not photographed again; the tests were run again after them.

### Not done
- ~~A Map Editor map brings only its land and player starts; its own units, triggers and win rules are not used.~~
  Done in lane world12z: "Use the map's own units, buildings, triggers and win rules" on the Map page.
- A click does not check the land: the match puts each man on the nearest free cell within 12 cells. On a
  built-in map the land under a cell changes with the seed; the cell stays the same.
- Delete cannot be undone (the question says so).
- Only the Forces page was seen in a window. The Map page with a Map Editor map, the Delete question and the Copy
  button are covered by the tests only. Not tried by hand in a full game.
