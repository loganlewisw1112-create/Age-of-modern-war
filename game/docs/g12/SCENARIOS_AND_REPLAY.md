# G12 slice 9: scenarios, the creator, replay

All of this is new and optional. A skirmish or Last Protocol match that does not use it runs exactly as before.

## Scenario definitions (`sim/systems/scenario12.gd`)

A scenario is plain data: who fights, on which map, what extra forces are placed, and a list of objectives. The
same format is used for authored scenarios, generated challenges and Academy lessons. The match config carries it
under `scenario`.

What a definition holds:

| Field | Meaning |
|---|---|
| `id`, `name`, `family`, `brief` | Identity and the briefing text |
| `map`, `seed`, `sides` | The same as in a skirmish config |
| `services` | Match options the scenario needs: `ops`, `depth`, `careers`, `env` |
| `assets` | Extra units and buildings placed at the start, each optionally with a `tag` |
| `objectives` | What has to be done. `needs` makes one wait for others. `optional` ones only score. |
| `fail` | Conditions that lose the scenario |
| `time_limit` | Seconds; 0 means none |
| `score` | Point weights (objective, optional, time bonus, survivors) |

Assets are placed relative to the map (`own` base, `foe` base, `mid`, or a point on the `line` between the two
bases), so one definition works on any map.

Objective types: destroy a tagged target, survive a time, reach a point with a number of units, hold a point with
no enemy near, destroy a number of enemies, finish special operations missions, hold a stock of a resource. Fail
types: lose a tagged asset, fall below a number of units.

Every condition reads the real match. An objective cannot add units, remove anything or change a number.

The scenario is won when every required objective is done and lost when a fail condition is met or the time runs
out. The score is shown with every part named. `Scenario12.validate(definition)` lists every problem with a
definition in plain sentences (unknown unit, a tag nothing carries, objectives that wait on each other in a circle,
and so on); a config with a bad scenario is refused before the match starts. `Scenario12.hash_of(definition)` gives
a stable hash for records and replays.

On the HUD the scenario's objectives replace the skirmish checklist. The open objective shows its progress and, in
Academy lessons, a hint.

## The creator (`sim/scenario_gen12.gd`, `content/g12/scenarios12.json`)

Main menu, Scenarios. Pick a family, a scenario, a difficulty and a seed; the screen shows the briefing, the
objectives, what loses it and your best local score, then starts the match.

The same scenario, difficulty and seed always produce the same definition.

Difficulty is two stated handicaps:

| Preset | Opposition's placed forces | Your starting credits |
|---|---|---|
| Easy | x0.6 | x1.5 |
| Normal | x1.0 | x1.0 |
| Hard | x1.5 | x0.7 |

Targets an objective counts on are never scaled, so the objective text stays true on every difficulty. The numbers
used are written into the definition.

### Commanders Crucible (prototypes)

| Id | Name | Job |
|---|---|---|
| cc01 | Against the Odds | Destroy the command post of a stronger force |
| cc02 | Last Stand | Keep the supply bunker standing for 8 minutes |
| cc03 | Encirclement | Bring 4 of 8 cut-off soldiers home |
| cc04 | Counteroffensive | Break two strongpoints, then hold the centre for 60 s |
| cc05 | Resource Crisis | From 150 credits to 1500 in hand inside 12 minutes |
| cc06 | Combined Arms | Destroy the battery and the tank platoon, then hold the centre |
| cc07 | Total Crisis | Survive 5 minutes, destroy the forward camp and hold 800 credits |

### Black Operations (prototypes)

| Id | Name | Job |
|---|---|---|
| bo01 | Ghost Protocol | Two of a six-man team reach the cache, two get home |
| bo02 | Counterstrike | Destroy the enemy cell before the laboratory falls |
| bo03 | Deep Recon | Two reconnaissance missions, two scouts home |
| bo04 | Asset Recovery | Reach the stranded truck and drive it home |
| bo05 | Silent War | One reconnaissance, one sabotage, one raid |
| bo06 | Black Fortress | Destroy the vault behind four towers |
| bo07 | Total Black Operations | Recon, sabotage, destroy the vault, get three of the team out |

### Academy

| Id | Lesson |
|---|---|
| ac01 | Moving |
| ac02 | Fighting |
| ac03 | Economy |
| ac04 | Holding ground |
| ac05 | Missions |

Each lesson is a scenario with a hint on every objective. The opposition does not act in the lessons.

Local records: the best result for each scenario and difficulty is kept in `user://scenario_records.json`. A win
beats any loss; otherwise the higher score wins.

## Writing a scenario by hand (`presentation/menu/scenario_writer12.gd`)

Main menu, Scenarios, My scenarios, then Write a new scenario, or Edit on a saved one. The top line holds the name,
the seed and the difficulty. Below it are five pages:

| Page | What you set |
|---|---|
| Map and sides | A built-in map, picked from the Map Editor's map list with its preview. Two to four sides: name, faction, stage, team, starting credits, a doctrine, and who plays it (the computer, or nobody, so it stands still). The first side is you. |
| Match options | Supply cap, season, day and night, soldier depth, special operations, named soldiers, land use, tactical AI. Each one is explained on the page. |
| Forces | Groups of units or single buildings placed at the start, for any side: what, how many (1 to 60), where (a side's base, the base it faces, the centre of the map, or a point on the way between the two bases, moved by some cells), and an optional tag that names the group. |
| Objectives | The seven objective types, each with its own numbers, a text, an optional hint, optional or required, and which other objectives it waits for. Below them the ways to lose (too few units left, or any of a tagged group destroyed) and the time limit. |
| Briefing | The text the player reads before the match. |

An objective's text is written from its type and numbers ("Hold the centre of the map for 30 seconds") and follows
them until you type your own. Tags are picked from the tags on the Forces page, so an objective cannot point at a
group that does not exist.

Every change is checked at once by `Scenario12.problems`: `Scenario12.validate` plus the setup check every match
goes through (map, sides, factions, stages, teams, match options). The problems are listed under the pages in plain
words, for example "Objective 2: switch Special operations on (Match options page)." Save and start stays off until
there are none.

Save writes the definition as a JSON file to `user://scenarios/<id>.json`. The id comes from the name
(`my_hold_the_ford`; `my_hold_the_ford_2` if that is taken) and stays the same when the scenario is renamed. A
scenario with problems can still be saved and finished later; My scenarios marks it unfinished and does not start it.
My scenarios lists every file in the folder, shows the briefing, the objectives and the best local score, takes the
scenario's own seed and difficulty (both can be changed before Start) and starts it the same way as a challenge.
Difficulty works as it does for the challenges: Easy and Hard scale the computer's placed forces that no objective
counts on, and your starting credits; the saved file keeps your own numbers. With the map's own units switched on,
the map's untagged computer units and buildings are scaled the same way (scen12b).
Who decides the end (scen12b, Map page): "the scenario alone" (the default for a new scenario) means no map trigger
and no headquarters rule ends the match, losing a headquarters puts no side out (a side is out only when it has no
units and no buildings left), and your side loses if it has nothing left; "the map's
rules too" lets them end it first, as scenarios written before this choice did.
My scenarios shows both for a written scenario (what Easy and Hard scale, and who decides the end) next to Difficulty
and Start.

## Replay recording (`sim/replay12.gd`)

Every new match is recorded. A replay is the match setup plus every order a player gave, each with the tick it took
effect on, plus a hash of the whole match state every two minutes and at the end. The match itself is not changed
by being recorded.

The last match is kept in `user://replays/last.rep` (written when the match ends or when you leave it). Scenarios
screen, Watch last replay: the game runs the same match again from the start and feeds the recorded orders in at
the same ticks. You can pause and change speed as in any match; your own orders are not taken.

`Replay12.play(replay)` reruns a replay without a screen and compares the hashes, so a replay that no longer
matches (edited, or made with other game data) is caught and reported with the tick where it went wrong.

## Limits

- The fourteen challenges are prototypes on the shared objective engine. They are not the full designs in
  `docs/COMMANDERS_CRUCIBLE_GDD.md` and `docs/BLACK_OPERATIONS_GDD.md`: no persistent campaign, no generated
  security layouts, no medals, no online play.
- Written scenarios use the built-in maps; a map made in the Map Editor cannot be picked yet. Forces are placed by
  base, centre or the line between the bases plus a shift in cells, not by clicking on the map. There is no delete
  button: remove a file from `user://scenarios/` by hand.
- Replay: one slot (the last match). Seeking is done by rerunning from the start; there is no rewind. Matches with
  more than 3000 units and buildings skip the mid-match hashes and keep only the final one. A replay only reruns on
  the same game data.
- A loaded save is not recorded.
- Numbers are first values and are not balanced.

## Tests

`tests/test_scenario12.gd`, `tests/test_scenario_gen12.gd`, `tests/test_replay12.gd`, `tests/test_scenario_ui12.gd`,
`tests/test_scenario_writer12.gd` (the writer screen, its files and My scenarios).
