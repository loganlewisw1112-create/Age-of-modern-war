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
- There is no screen for writing a definition by hand; the creator works from the templates. A definition can be
  written as data and started through the match config.
- Replay: one slot (the last match). Seeking is done by rerunning from the start; there is no rewind. Matches with
  more than 3000 units and buildings skip the mid-match hashes and keep only the final one. A replay only reruns on
  the same game data.
- A loaded save is not recorded.
- Numbers are first values and are not balanced.

## Tests

`tests/test_scenario12.gd`, `tests/test_scenario_gen12.gd`, `tests/test_replay12.gd`, `tests/test_scenario_ui12.gd`.
