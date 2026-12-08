# food12: food as a side stock (G12 close-out, Human A farms and food)

Owner, 2026-12-07: food is either sold for credits or eaten by the side's growing population, as in Stronghold
Crusader. Everything here is behind the Land use option. A match without it has no food state.

## What it does
- **Stock.**
  - Human A, Human B and the Shadow Coalition start with 200 food.
  - Machine has no food and never eats.
  - Food lives in `sys_state.food12`, not in the world ledger, so `LEDGER_KEYS` is unchanged.
- **Making food.**
  - The Depot farmstead (`farm12`) now makes food instead of credits. It makes 12 per 10 s, multiplied by the
    ground's fertility, the season and the plant health, and nothing while enemies are close.
  - Its info line reads "Farmstead: N food every 10 s".
  - The new farm buildings (farm12s) add food through `Food12.add(w, fid, n, "farm")`.
- **Eating.** Every 10 s each side eats `ceil(pop used x 0.1)`. A side with 100 pop eats 10; one with 0 pop eats
  nothing.
- **Hungry.** A side is hungry when its stock cannot cover a meal. It eats what is there and stays hungry until its
  stock covers the next meal. While it is hungry:
  - Its soldiers' morale is held under a ceiling that falls 0.5 a second. The ceiling stops at the rally line + 5
    (65). Hunger alone never breaks a squad and never stops a broken squad from rallying.
  - It cannot train new infantry. The reason is "No food: build or work farms". Work Crews and the other
    farm workers (`engineer`, `b_crew`, `x_cell_sapper`) still train, so a starving side can still work its farms.
  - The HUD readout turns red and reads "HUNGRY". The sim sends `FoodShort` when hunger starts and `FoodFed` when it ends.
- **Selling.** `sell_food12 {issuer, amount}` turns food into credits at 1 food for 1 credit.
  - The side needs a finished main supply building: the Depot, the Salvage Yard or the Black Market.
  - Surplus is everything above 3 minutes of meals (18 meals).
- **HUD** (resource bar, beside timber):
  - The readout is "FOOD n  +made/-eaten a min". It is amber with under a minute of meals left and red when hungry.
  - The Sell 50 button sells 50 food. Sell surplus (n) sells the surplus.
  - A button is greyed when it cannot sell, and its tooltip gives the reason.
  - The readout is hidden for Machine and when land use is off.
- **Computer player.** Every 10 s, right after its meal, it reads only its own stock:
  - When it is short of food (hungry, or under a minute of meals left), it turns a supply building into a farmstead.
    It tries at most once every 30 s.
  - Otherwise it sells its surplus when that is 50 or more.
  - This runs for every computer side with land use on, whether tactical AI is on or off. It is in
    `sim/ai/tactical12.gd` as `food_choices`. Building and staffing the new farm buildings belongs to farm12s, and it
    can use `Food12.short(w, fid)`.
- **Unlimited** (map editor): the side's food never runs below the unlimited floor, it is never hungry, and it has no
  surplus to sell.
- **Map Editor.** The Players tab has a Food start stock (side cfg `stock.food`). 0 means the default of 200. The
  Unlimited tooltip names food.
- **Save and load** keep the stock, hunger, the hungry seconds, the per-minute figures and the AI's next try time.

## API (fact food12.api)
`const Food12 = preload("res://sim/systems/food12.gd")`, with these functions:
- `add(w, fid, n, src)`
- `take(w, fid, n, cause)`
- `stock(w, fid)`
- `has_food(w, fid)`
- `hungry(w, fid)`
- `short(w, fid)`
- `meal(w, fid)`
- `surplus(w, fid)`
- `rates(w, fid)`, which returns `{made, eaten}` for the last minute
- `can_produce(w, fid, item)`

## Files
- New:
  - `sim/systems/food12.gd`
  - `presentation/hud/food12_hud.gd`
  - `tests/test_food12.gd`
  - this record
- Edited:
  - `sim/systems/land12.gd`: the farmstead makes food; it sets up and ticks Food12; info and report lines.
  - `sim/ai/tactical12.gd`: `food_choices`.
  - `presentation/editor/ed2_tab_players.gd`: the food start stock and the Unlimited tooltip.
- Needs that the orchestrator applied (board 2249-2254):
  - `sim/world.gd`: `const Food12`, and `"sell_food12": Food12` in COMMANDS.
  - `sim/systems/production.gd`: the hunger gate after the Timber12 gate.
  - `presentation/hud/hud.gd`: preload, var, `F12Hud.build` and `F12Hud.refresh`.
  - `tests/test_land12.gd` line 117: "10 credits" becomes "10 food".
- `sim/ai/tactical12.gd` also calls `Farm12.ai_step` (farm12s need 2234) from `food_choices`. It loads `farm12.gd` at
  run time, so a broken `farm12.gd` cannot stop `tactical12.gd` from parsing.

## How it was checked
- `tests/test_food12.gd` has 14 tests and runs after the world.gd, production.gd and hud.gd needs were applied:
  - no state with land use off;
  - the start stock, including Machine and Human B and the Shadow Coalition;
  - the meal sizes for pop 0, 1, 10, 11, 15, 100 and 101;
  - eating follows the pop used, six meals a minute;
  - hunger: the stock goes to 0, the `FoodShort` event, the morale ceiling and its floor at 65, the train button
    saying "No food", the HUD warning, and being fed again;
  - farm workers still train while the side is hungry;
  - selling: 50 food for 50 credits, the refusals and the surplus;
  - the farmstead makes food and pays no credits;
  - Unlimited;
  - the editor start stock;
  - the computer player selling surplus and founding a farmstead, both called directly and in a running match;
  - save and load keep the state and the loaded match gives the same hash;
  - two identical runs give the same hash;
  - the HUD readout and both buttons.
- Test runs:
  - `bash tests/run.sh --only=test_food12,test_land12`: `RESULT pass=21 fail=0 files=2`.
  - `--only=test_food12,test_tactical12,test_ai`: `RESULT pass=39 fail=0 files=3`. test_ai includes the AI fairness
    scan.
  - `--only=test_land12,test_wood12,test_wood12u,test_tactical12,test_eco_match12,test_editor12x`, run before the
    test_land12 line was changed: `RESULT pass=47 fail=1`. The one failure was the "10 credits" line.
- The options-off hashes, after the needs were applied, are 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29
  08f5ed47fe37. All five are equal to the previous values. Files: `.plan/s12/tmp/food12/h_123.txt` and `h_45.txt`.

## Close-out (sim12f, 2026-12-07)
- The Human A computer player no longer builds four farms in a row. Before it orders a farm it now counts the food
  its farms will make (`Farm12.planned_rate`), not only what they made so far. In a 930 s probe it built 1 farm per
  seed (was 4), never went hungry and sold 1967-2332 food. Details in `farm12s.md`. `food12.gd` did not change.

## Not done
- There is no way to buy food. The orchestrator ruled (board 2255) that the owner asked only for selling, so the
  refusal text is "No food: build or work farms".
- Infantry already in a production queue when hunger starts still finishes. Only new orders are refused.
