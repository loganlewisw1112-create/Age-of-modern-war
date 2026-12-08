# G12 slice 10: Forge and XENOGENESIS foundations

Two modules, built offline first. Both are pure functions over plain data, give the same output for the same
input, and have tests and stored fixtures. They are the contracts later stages build on; the full acceptance of
both systems is planned for G17 (see `docs/ROADMAP.md`). Since the G12 close-out each one drives a match option,
off by default (see "In matches" below).

## Forge: generated languages (`sim/forge12.gd`)

A language is generated from a profile into a package.

- **Profile**: a seed, consonants and vowels, weighted syllable shapes, forbidden sound sequences, word length
  limits, word order, affixes, and optional canon words. Profiles are in `content/g12/rules_g12_forge.json`:
  `scav_cant`, `machine_proto` and `fixture_xeno_a`.
- **Package**: sound inventory, a word for each of 72 fixed concept ids (enemy, attack, north, water and so on),
  names, and message templates, with a checksum.

What it does:

| Call | Result |
|---|---|
| `validate_profile(p)` | A list of plain sentences saying what is wrong; empty when the profile is usable. |
| `generate(p)` | The package. Same profile and engine version give the same package. |
| `checksum(pkg)`, `verify(pkg)` | Detects a package that was edited or built by another engine version. |
| `word(pkg, concept)`, `inflect(pkg, concept, form)` | A word, and its plural, agent, place, negative or honorific form. |
| `names(pkg, kind, n, scope)` | Names for people, places, units or operations; no repeats inside a scope. |
| `say(pkg, intent, slots)` | A typed message (for example enemy sighted to the north) as native text, a word-for-word gloss and an English subtitle. |
| `interpret(pkg, msg, known)` | What an observer who knows only some concepts understands of a message. |
| `quality(pkg)` | Duplicate words, forbidden sequences, clusters that cannot be said, empty words. |
| `bible(pkg)` | The language written out as a document. |

Rules it keeps:

- Each word has its own random stream from the seed and the concept id, so adding a concept later does not change
  words already generated.
- A word listed under `canon` in the profile is used exactly as written and is never replaced.
- Concept ids are only added at the end of the list; they are never renamed or reordered.

Stored output: `tests/fixtures/forge12/*.json` (the three packages; the test fails if generation changes) and
`docs/g12/forge/*.md` (the three languages written out). Regenerate both with `tools/forge/forge12_export.gd`.
Test: `tests/test_forge12.gd`.

## XENOGENESIS: species, environment, ecology, population (`sim/xeno12.gd`)

A world is a set of species, a set of regions, and how many of each species live in each region. `step()`
advances it one season.

- **Species**: kind (producer, herbivore, carnivore, omnivore, sapient), diet, the temperature and water range it
  tolerates, growth, mortality, how much it eats, how much food it is, how readily it moves, and the most a unit
  of area can hold.
- **Region**: biome, temperature, water, fertility, area, neighbours.

What a step does, in fixed order: plants grow towards what the region can carry; animals eat (never more than
half of a food source in one step); fed animals breed; unfed animals starve or move to a neighbouring region;
populations under half an individual are recorded as locally extinct. A hungry sapient population raises a
refugee intent. Intents are proposals only: nothing acts on them yet.

Rules it keeps:

- No random numbers. The same world gives the same result, and a world saved to JSON and loaded again hashes
  the same.
- Every change is in a ledger: births, starved, eaten, died, moved in, moved out. `audit(world)` checks that the
  ledger adds up to the change in each population and that every animal that left one region arrived in another.
- A step never creates a species that was not in the world.

Fixture: `temperate_valley` in `content/g12/rules_g12_xeno.json` (grass, shrub, grazer, a predator and a sapient
people over a few regions). It is test data, not canon. Test: `tests/test_xeno12.gd` (validation, a stable
long run, drought, extinction, migration, the audit, save and load).

## In matches (G12 close-out)

Two match options, both off by default: **Enemy languages** (`languages`) and **Ecology** (`ecology`). They are
switches in skirmish setup and keys in scenario files. Code: `sim/systems/forge_match12.gd`,
`sim/systems/eco_match12.gd`, and `sim/systems/match_world12.gd`, which `sim/world.gd` calls at setup, at the end
of each step and when an order is applied. What the player sees: `presentation/hud/world12_view.gd`. Rule numbers:
`g12_forge.match` and `g12_xeno.match` in the two rules files.

### Enemy languages

- **Who speaks what.** Shadow Coalition speaks Scavenger cant (`scav_cant`), the Machine speaks Machine protocol
  (`machine_proto`). Human sides speak English and have no language package.
- **Barks.** A unit of a speaking side says a line in its language. The player sees it over the unit for 4.5
  seconds: the unit's name and the line, with the English under it (`Shedge: zunze ge roo` / `"Moving."`). Only
  the player's own units and enemy units the player can see; at most 4 on screen.
  - An order: move or patrol gives "Moving.", attack or attack-move "Attacking the target.", stop, hold or guard
    "Holding position."
  - Hit: "Taking fire!", or "Requesting support." under 35% health.
  - The first sight of an enemy unit: "Enemy sighted to the north" (or south, east, west).
  - Limits: a side speaks at most once every 5 seconds, acknowledges orders at most once every 10 seconds, and
    one unit speaks at most once every 15 seconds.
- **Intercepts.** Once a second, for each pair of enemy sides: if a unit is within 12 cells of a unit of a speaking
  enemy side, its side hears one line, at most once every 25 seconds per pair. What the talking unit is doing
  (holding, moving, attacking, badly hurt) picks a set of three lines, used in turn.
  The player's side gets two lines in the alerts feed: the line as heard, then what the side makes of it and the
  word it learned (`We make out 1 of 3 words: see. New word: enemy (5 known).`). When every word of a line is
  known, the feed gives its meaning (`It means: "Danger nearby."`).
- **Learning.** A side starts knowing no word of an enemy language. Each intercept teaches the first unknown word
  in the line. Each enemy unit of that side destroyed teaches the next word of a fixed list of 24 (enemy, see,
  unit, attack, target, move, there, hold, here, fire, the four directions, ...), then the rest of the 72 concepts.
- **Names.** Bark speakers have unit names from the package; Shadow and Machine missions in the after-action
  report have operation names from it (`KUKTIX`); Shadow soldiers have person names from it (`soldiers12.gd`).
- **After-action report.** A LANGUAGES section: for each enemy language, lines intercepted and words understood.
- The language bibles in `docs/g12/forge/*.md` now list the two lines added for matches (`moving`,
  `under_fire`). The stored packages did not change (checksums same as the fixtures).

### Ecology

- **Regions.** The map is cut into regions of 8 by 8 cells (the same grid as the land rules). Each region is a
  XENOGENESIS region with five species: grass, shrub, grazer, browser, stalker (no sapient settlers).
  Fertility comes from the land rules; water is 0.4 + 0.6 x share of water cells + 0.25 x share of forest cells;
  area is 8 x share of land cells; temperature follows the season (summer 16, winter 1, mud 9, storm 12; the season
  is fixed for a match).
- **Start.** Plants at 70% of what the region can carry; grazers 6, browsers 3, stalkers 0.4 per unit of area,
  scaled by how well the region suits them and by its fertility.
- **Step.** Every 30 seconds. Fighting harms the region it happens in: an indirect shell 2, a strike 6, any hit
  0.2, a unit destroyed 4, a building destroyed 8. At the step, plants lose up to 90% (harm / (harm + 30) of that)
  and animals up to 95% (harm / (harm + 10)). These losses are booked in the ledger as killed by the fighting, and
  the ledger audit runs on every step.
- **Effect on play.** Plant health (plants now / plants at the start, at most 1) multiplies wood regrowth and
  farm yields under the land rules. With the option off it is exactly 1.0.
- **Hunting** (owner's choice, 2026-12-08; only with land use on too). At each step, a region where a side that
  eats (not Machine) has an idle foot unit gives a quarter of its grazers and browsers, at most 2 animals, as food
  (6 a grazer, 9 a browser) into that side's food stock. One hunt per region per step; two sides there split it
  equally. The animals are booked in the ledger as eaten, so the herd shrinks, and a small herd hunted every step
  dies out. Shelling that kills animals means less food later. The ground line (unit card and the F8 map key)
  says "hunted for food" where it happened, and the ECOLOGY report lists the animals hunted and each side's food.
  Details and numbers: `docs/g12/close12/hunt12.md`.
- **What the player sees.** F8 or the "Ecology map (F8)" button (bottom right, beside the Idle button) colours
  each region by plant health (green full, yellow half, brown bare), drawn under units and buildings so team
  colours stay true. A key on a dark box at the bottom left names the region under the mouse. The unit card has a
  ground line (`Ground: grassland, plants 98%, browsers 33, grazers 60, stalkers 3`). The after-action report has
  an ECOLOGY section: each species at the start, now and killed by the fighting; regions stripped bare (under
  10% of their plants); species gone from the map.

### Numbers

Computer against computer, seed 1, map `river_crossing_s`, 14,000 ticks (700 seconds), both options and land
rules on (`.plan/s12/tmp/world12/drive.gd`, log `.plan/s12/tmp/world12b/drive_after.txt`, 11:37Z):

| Match | Barks | Intercepts | Words understood | Ecology | Same hash twice |
|---|---|---|---|---|---|
| Shadow v Machine | 72 | 42 | Shadow 11 of 72 Machine words; Machine 36 of 72 Shadow words | 23 steps, audit failures 0, 0 of 144 regions bare, no species gone; grass 69,885 to 50,530 (1,679 killed by the fighting) | yes, `0a6448fe8f46` |
| Human A v Shadow | 38 | 25 | Human A 20 of 72 Shadow words | 23 steps, audit failures 0, 0 of 144 regions bare, no species gone | yes, `0e464f959acd` |

Grazers and browsers grow over the 700 seconds (5,990 to 7,585 and 2,995 to 4,464 in the first match): the
fixture is tuned for a valley over seasons, not for a battlefield over minutes.

### How it was checked

- Options off, the state hash is the same as before any of this work (harness `.plan/s12/tmp/ai12c/runs_c.gd`,
  base config, seed 1, 14,000 ticks, `--det`): Human A v Human B `6ee9c0407535` before (11:04Z) and after
  (11:32Z); Human B v Machine `6aed2b42a3e1` before and after; both runs gave the same hash twice. Logs:
  `.plan/s12/tmp/world12/base_before_*.txt`, `.plan/s12/tmp/world12b/after_*.txt`.
- Tests, 11:30 to 11:35Z: `test_forge12, test_xeno12, test_land12, test_det7, test_scenario12, test_scenario_ui12,
  test_ui3, test_tactical12, test_forge_match12, test_eco_match12, test_depth12_close, test_aar12,
  test_soldiers12, test_real61`: 91 passed, 1 failed. The failure is
  `test_tactical12::test_ai_sends_a_sabotage_party_when_operations_are_on` (no mission started). Its cause is
  the computer player's operations rule in `sim/ai/ops_ai12.gd` (no party while the home army is under half its
  next wave: 3 against 11 in that test), changed at 10:53Z; the test last passed at 10:25Z. Languages and
  ecology are off in that test. Lane ai12e changed `ops_ai12.gd` again at 11:45Z; `test_tactical12` rerun at
  11:48Z: 7 passed, 0 failed.
- After the last change to `world12_view.gd`: `test_forge_match12, test_eco_match12`: 13 passed, 0 failed (11:39Z).
- New tests: `tests/test_forge_match12.gd` (option off creates nothing, who speaks what, order barks and their
  limit, intercepts teach words, full knowledge gives the meaning, a computer match run twice gives the same hash)
  and `tests/test_eco_match12.gd` (option off creates nothing, regions from the map, steps on time and the books
  balance, fighting cuts plants and kills animals, farms and wood slow where plants are gone, same hash twice,
  what the player sees).
- Screenshots: taken by the orchestrator in the in-game check after the art rebuild. The two commands, from
  `game/` in Git Bash, with `G` the Godot console exe from `.plan/s12/AGENT_RULES.md` and `W="$(pwd -W)"`:
  - Languages: `timeout 120 "$G" --path . -- --autostart --autostart-factions=shadow_coalition,machine
    --player-ai --autostart-options=languages --speed=4 "--autoshot=$W/.plan/s12/tmp/world12b/shot_languages.png"
    --autoshot-delay=12`
  - Ecology: `timeout 120 "$G" --path . -- --autostart --autostart-factions=shadow_coalition,machine
    --player-ai --autostart-options=ecology,land --eco-overlay --speed=4
    "--autoshot=$W/.plan/s12/tmp/world12b/shot_ecology.png" --autoshot-delay=25`
  - One earlier languages shot (11:31Z, before the art lock, delay 25) showed the old one-line intercept cut off
    at the edge of the alerts feed and running under the "View NE [Q/E]" label; that is why the intercept is now
    two short lines. No bark was on screen at that moment.
  - The shots kept are `.plan/s12/tmp/orch/eyes/languages.png` and `.plan/s12/tmp/orch/eyes/ecology2.png` (12:2xZ,
    after the art rebuild). Languages: barks over the units and the two-line intercepts in the alerts feed, all
    readable. The first ecology shot had the button and key over the objectives panel and the map tinting the
    units green; the orchestrator moved the button and key and drew the map under the units, and `ecology2.png`
    shows the result.

## Not done

- Barks now follow the unit for their 4.5 s and stay where it died ([draw12z.md](close12/draw12z.md)); nobody has
  watched this in a real windowed match yet.
- Human sides have no language and no barks (they speak English; the existing radio lines cover them).
- Company names do not come from a language package (`companies.gd` is unchanged).
- The ecology feeds plant health into play (wood regrowth, farm yields) and, with land use on, animals feed the
  army through hunting (`docs/g12/close12/hunt12.md`). Animals do nothing else in play: they do not fight, block
  or warn. The hunting numbers are first values for the owner.
- No evolution, no genetics, no disease, no climate change over time. Those are later XENOGENESIS stages. The
  season does not change during a match.
- The fixture numbers are tuned only so the valley stays stable; they are not balanced against a battlefield.
- No new art: barks are text boxes, and the ecology map is coloured squares.

Fixed after the lane: the "View NE [Q/E]" label (`presentation/match_view.gd`) sat on the first line of the alerts
feed. It now sits just right of the [F3] COMMAND button at the top centre, clear of the feed and the panels.
