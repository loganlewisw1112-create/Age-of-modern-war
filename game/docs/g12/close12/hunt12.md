# hunt12: animals feed the army

The owner chose option A (hunting) on 2026-12-08, from the three options in `world12z.md` section 2.

## What it does

Only when both the **Ecology** and **Land use** options are on. With either one off nothing changes.

- At each ecology step (every 30 s), the game looks at every 8 x 8 region. If a side that eats has an idle foot
  unit there, that region gives a little food from its grazers and browsers.
- Idle foot unit: a unit that moves on foot, has no order but idle or hold, is not moving, and is not inside a
  building or a transport.
- Machine does not eat, so it does not hunt.
- One hunt per region per step. The region gives a quarter of its grazers and browsers, at most 2 animals, split
  over the two species by their numbers. When a kind would be left with less than half an animal, the rest of it is
  taken too, but only if that still fits in the hunt's quarter (at most 2). If it does not fit, the small rest stays.
  (worldfix12: before the review fix this rest was always taken, so one hunt could take more than 2, for example
  2.45 from 7.5 grazers and 0.6 browsers.)
- Food: 6 for a grazer, 9 for a browser. It goes into the side's food stock (Food12), like a farm's food.
- Two sides with idle foot units in the same region split that one hunt equally. Sides are taken in side id order.
  Each side keeps its part of a food until it adds up to a whole one.
- The animals taken are booked in the ecology ledger as eaten. The herd gets smaller, and the ledger check still
  balances.
- A quarter is more than a herd breeds in one step (grazers about 19%, browsers about 13% at most), so a small herd
  hunted every step dies out. A big herd loses 2 animals a step and stays.
- Shelling kills animals, so a shelled region gives less food later.
- The computer player needed no new code: its idle soldiers hunt where they stand.

## Numbers (first values for the owner)

In `content/g12/rules_g12_xeno.json`, `match.hunt`: `share 0.25`, `max 2.0`, `food: grazer 6, browser 9`.

- One region gives at most 18 food a step (2 browsers). A full Field Farm makes 90 food a step (6 bins x 60 food
  every 120 s). So a full region of animals gives at most a fifth of one Field Farm.
- My first values (a tenth, at most 1 animal, 10 and 15 food) let every herd breed faster than it was hunted, so no
  herd could be hunted out. I raised the share and lowered the food per animal.

Computer against computer, map `river_crossing_s`, seed 1, 14,000 ticks (700 s), ecology and land use on
(`.plan/s12/tmp/hunt12b/measure.gd`, output `.plan/s12/tmp/hunt12b/measure.txt`):

| Match | Food from hunting | Food from farms | Animals hunted | Regions hunted | Books |
|---|---|---|---|---|---|
| Shadow v Machine | Shadow 153 (154 before the worldfix12 cap), Machine none | none | 15 grazers, 7 browsers | 1 | 23 steps, 0 bad |
| Human A v Shadow | Human A 493, Shadow 290 | Human A 1,800 | 74 grazers, 38 browsers | 14 | 23 steps, 0 bad |
| Human A v Shadow, hunting off | none | Human A 1,800 | none | 0 | 23 steps, 0 bad |

- worldfix12 re-ran this after capping the mop-up (`.plan/s12/tmp/worldfix12a/measure.txt`): Human A v Shadow is the
  same to the hash (4372c91d12aa); Shadow v Machine made 153 food instead of 154 (one hunt took 0.1 grazer less).
- Human A got about a quarter as much food from hunting as from its farms. Shadow, which made no farm food in this
  match, got 290 food it did not have before.
- The map's herds still grow over 700 s (grazers 5,990 to 7,543). Only the herds that soldiers stand on shrink.
- With hunting on the match plays out differently (food changes what each side can train), so its state hash
  differs from the hunting-off run. That is expected: it is behind both options.

## What the player sees

- The ground line on the unit card and in the F8 ecology map key ("Under the mouse: ...") ends with
  `; hunted for food: 3.5 (last step 2.0, 14 food)` for a region where hunting happened.
- The food readout counts hunted food in its "+made a minute".
- The after-action report's ECOLOGY section has a line like
  `Hunted for food: browsers 38, grazers 74; food: You 493, Modern AI 290.`

## Files

| File | Change |
|---|---|
| `sim/systems/eco_match12.gd` | `_hunt()` runs in `step()` after the war's harm and before the ledger check, only when Food12 is on. `can_hunt()`, `hunters()`, `hunt_food()`, `hunted_in()`, `hunt_text()`. The ground line and the report line. |
| `content/g12/rules_g12_xeno.json` | `match.hunt`: the numbers above. |
| `tests/test_hunt12.gd` (new) | 13 tests, below (4 added by worldfix12). |
| `docs/g12/FORGE_AND_XENOGENESIS.md` | A "Hunting" item under Ecology; the "Not done" line that said animals change nothing in play. |

No HUD, Food12 or view file was changed: the F8 key already shows the ground line.

## Checks

`tests/test_hunt12.gd`:
- off with ecology but no land use, and with land use but no ecology;
- a hunter takes at most 2 animals, the herd is smaller by exactly that against the same match without the hunter,
  the ledger balances, the food goes into the stock, a `FoodMade` event names the hunt, a unit with an order does
  not hunt;
- Machine does not hunt;
- two sides in one region: one hunt, split equally, in side id order;
- a heavy shelling before the hunt gives less food over 6 steps and a smaller herd;
- a herd of 2 grazers with a hunter on it is hunted out, books balanced all the way;
- a full region gives under half a Field Farm a step (18 against 90);
- the ground line says "hunted for food" and the report has the hunting line;
- a computer match (Human A v Shadow, 3,000 ticks) run twice gives the same hash, the computer hunts, books balance;
- worldfix12: a region of 7.5 grazers and 0.6 browsers gives at most its take of 2 animals in one hunt, and the
  ledger books exactly what was taken (this test fails with the old rule: 2.45);
- worldfix12: save and load after a hunt split between two sides keeps the kept fractions; three more hunts give the
  same food and the same state hash as the match that was never saved;
- worldfix12: a unit in a building, and a unit carried in an APC, do not hunt;
- worldfix12: a side that is out of the match does not hunt.

Run: `bash tests/run.sh --only=test_hunt12,test_eco_match12,test_xeno12,test_land12,test_food12,test_aar12,test_forge_match12`
gave `RESULT pass=52 fail=0 files=7` and `TESTS OK` (2026-12-08, after the last code change).

Options off, the five state hashes are unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe` (base, seeds 1 to 3)
and `9dfd6f4aef29 08f5ed47fe37` (Human B v Machine, seeds 4 and 5), 14,000 ticks each
(`.plan/s12/tmp/ai12d/runs_c.gd`; logs `.plan/s12/tmp/hunt12b/hash_a.txt`, `hash_b.txt`).

worldfix12 run: `bash tests/run.sh --only=test_eco_match12,test_farm12,test_food12,test_hunt12,test_scenario12,test_scenario_gen12,test_scenario_ui12,test_scenario_writer12,test_sim12f,test_world12z,test_map_io,test_victory`
gave `RESULT pass=111 fail=0 files=12` and `TESTS OK` (2026-12-08). Options-off hashes unchanged
(`.plan/s12/tmp/worldfix12a/hash_a.txt`, `hash_b.txt`).

## Still not right
- A rest of less than half an animal that does not fit in a hunt stays in the region. It is no longer hunted (a
  region under half an animal gives nothing) and may breed back.

- The numbers are first values. The owner may want hunting smaller or larger.
- Any idle foot unit hunts, a soldier holding a line as well as a work crew. Units do not walk out to hunt; they
  hunt only where they stand.
- Stalkers (the predator) are not hunted.
- The hunt is not drawn: no animation, no animals on the map. It shows only in text.
- Not seen in a window: the rules allow Godot only with `--headless`, so the F8 line is checked by the tests only.
