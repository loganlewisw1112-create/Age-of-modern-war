# G12 slice 10: Forge and XENOGENESIS foundations

Two offline modules. Neither is read by a match. Both are pure functions over plain data, give the same output
for the same input, and have tests and stored fixtures. They are the contracts later stages build on; the full
acceptance of both systems is planned for G17 (see `docs/ROADMAP.md`).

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

## Not done

- Nothing in a match uses a Forge language yet: no unit barks, no intercepts, no names from a package.
- The ecology model does not drive a match. The in-match land rules (`docs/g12/LAND_AND_TACTICAL_AI.md`) are a
  separate, much smaller model.
- No evolution, no genetics, no disease, no climate change over time. Those are later XENOGENESIS stages.
- The fixture numbers are tuned only so the valley stays stable; they are not balanced against anything.
