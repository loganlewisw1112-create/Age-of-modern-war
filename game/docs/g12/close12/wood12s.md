# wood12s: timber in the sim (G12 close-out)

Built from the approved design (`docs/g12/WOOD_DESIGNS.md`, "Who gathers wood" and "What timber buys"). The
rules in plain words are in `docs/g12/LAND_AND_TACTICAL_AI.md` (land use part). Everything is behind the Land use
option (`land: true`). With it off there is no timber state, no timber cost, the wood buildings are refused, and
matches run exactly as before (hash check below).

Lanes: wood12s did the work up to its last status (board seq 1732) and died on a dropped connection; wood12s2
finished it.

## What it does

- Timber is its own resource (stock key `timber`). Human A, Human B and the Shadow Coalition start with 400.
  Machine never gets or pays timber.
- Every building a human side builds also costs timber, a quarter of its credits. Field works mostly made of
  wood (guard tower, sandbags, trench, Human A HMG nest, Human B PaK nest, Shadow tunnel entrance and bunker
  hatch) cost 30% of their credits in credits and 70% in timber. The wood buildings cost credits only. Units
  never cost timber. Cancelling a foundation (a building or a field-work line segment) gives timber back the
  same way as credits.
- One cost function, `w.cost_of(fid, def_id)` (it calls `Timber12.cost_of`): build checks, spending, line
  segments and refunds use it now; the computer player and the HUD are to use it (wood12u).
- Wood buildings: Timber Yard (Human A, 4 x 4, 300 credits), Sawmill (Human B, 4 x 4, 300), Cutters Camp
  (Shadow, 3 x 3, 250). When one is finished its vehicle appears free, parked in its lane inside the building,
  where the building art draws the lane (wood12b checked all four facings against its art: at most 0.003 tiles
  apart, same heading; its lane is open to its own side's vehicles so it can stand there). A
  lost vehicle can be rebuilt at its building for credits, only while it has none.
- No driving through (pass12): a wood building blocks every unit like any other building. Only its lane is open:
  the cells from the vehicle's park spot out to the building's open edge, a dead end. The lane is open to the
  owner's own ground vehicles only; enemy units and all soldiers go around. Since 2026-12-08 (`small12z.md`) the lane
  opens only while the building's own timber vehicle drives in or out, so no other vehicle clips its mouth cell.
  Since smallfix12 this is the same with or without a driver: a parked vehicle keeps the lane shut, and a move
  order of another own vehicle into the building is sent to the open ground beside it. The earlier line here
  ("timber did not change, 741/702/563") was not a measured before and after. Measured by smallfix12 (probe
  `.plan/s12/tmp/smallfix12a/p_rate.gd`: the test setup, two workers, 600 s, no computer player; "before" loads
  the git HEAD copy of `timber12.gd`): timber in 10 minutes before / after: Human A Timber Yard 705 / 685,
  Human B Sawmill 597 / 597, Shadow Cutters Camp 492 / 557 (at 5 minutes: 322 / 313, 267 / 267, 236 / 249).
  timberfix12 found the Human A loss (the vehicle waited a second at the porch of its shut lane, and the yard device
  waited for the last craned log of each load to settle) and fixed it with the lane still shut while the vehicle is
  parked or away: now Human A 718, Human B 603, Shadow 557 (`small12z.md`, "timberfix12").
  A lane whose building is gone opens on that tick (review fix). Test: `tests/test_pass12.gd`.
- Workers (`engineer`, `b_crew`, `x_cell_sapper` only): `assign12` sends them in, driver first, then the yard
  worker, two at most; they walk there and go inside, hidden. `unassign12` brings one out; the vehicle stays
  parked. Any other order also ends the job.
- The cycle runs once a second: drive to the nearest reachable woodland with timber, cut, haul home, unload on
  the log deck, saw into timber (3 timber a log). Sawing in logs a second: yard worker 0.5, driver alone 0.3,
  both 1.0. The driver helps saw only when the deck has no room for another load, or when there is no yard
  worker, or when no woodland is left.
- The art reads the fixed fields: vehicle `w12 = {st, load, max, driver, home}` (`home` added: the wood
  building's id), building `w12 = {logs, max, driver, yard, saw}`.
- Soldier foraging is gone: `forage12`, the forage list and the cutting sites. Woodland regions, regrowth and
  farms stay. `Land12.earned()` reports timber sawn in `timber`.
- Item 5: each side farms from its own main supply building (Human A depot, Human B salvage yard, Shadow black
  market); Machine does not farm (`Land12.is_supply`, applied by orch; tested here).

## Numbers from land-on matches

Probe `.plan/s12/tmp/wood12s2/match_probe.gd`: map river_crossing_s, 2500 credits, the Machine computer player
on the other side. Side 0 builds its wood building with three work crews, assigns two of them as soon as it is
finished, and plays ten minutes. Output in `.plan/s12/tmp/wood12s2/match_<faction>.txt`.

| | Human A, Timber Yard | Human B, Sawmill | Shadow, Cutters Camp |
|---|---|---|---|
| Built (3 crews) | 9 s | 9 s | 8 s |
| Vehicle parked in its lane, inside the building | yes | yes | yes |
| First timber after the assign order | 25 s | 24 s | 21 s |
| Timber after 1 / 2 / 5 / 10 min | 51 / 132 / 369 / 570 | 48 / 120 / 327 / 663 | 48 / 114 / 312 / 636 |
| Trips home in 10 min | 16 | 24 | 27 |
| Woodland cut (logs) | about 134 | about 158 | about 149 |
| Furthest cutting spot | 24 tiles | 24 tiles | 25 tiles |

With both workers the yards settle at about 65 timber a minute; the vehicle's hauling sets the pace, not the saw.
In the Human A match a Machine drone raid hit the Timber Yard at about 6 minutes (900 down to 548 hp) and killed
the yard worker inside; the driver carried on alone and sawed each load himself, which is why Human A falls
behind after 5 minutes.

Refunds, from the same probe: a Human A barracks costs 300 credits, 150 salvage and 75 timber; timber went
400, 325, then 400 after cancelling. Human B barracks: 250 credits, 200 salvage, 63 timber; 400, 337, 400. A
sandbag segment costs 3 credits, 5 salvage and 7 timber (was 10 credits and 5 salvage); the test below checks
that a cancelled segment gives its 7 timber back.

## Checks

- `bash tests/run.sh --only=test_wood12`: 11 pass, 0 fail (costs and stock, field-work line refund, vehicle
  parked in its lane with the w12 fields, two workers, the full cycle against a match with nobody cutting,
  driver alone against both, lost vehicle rebuilt, save and load mid-cycle with equal hashes after, item 5
  farms, each human side builds, staffs and earns, and land off changes nothing).
- Named tests: test_wood12, test_save, test_save_scale, test_ai12_depth, test_ai12_ops, test_ai12_strike,
  test_tactical12, test_ai (holds the AI fairness scan), test_skirm9: 67 pass, 0 fail. test_land12 does not
  parse until its need is applied (it calls the removed `Land12.foraging` and `Land12.SITE`); the replacement
  (`.plan/s12/tmp/wood12s2/test_land12_new.gd`, need posted) ran as a temporary copy: 7 pass, 0 fail. No other
  existing test uses `forage12`.
- Hashes, options off: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all five equal on the
  code after the orch-applied needs (`.plan/s12/tmp/wood12s/hash2_*.txt`) and again on the final code
  (`.plan/s12/tmp/wood12s2/hash3_*.txt`, same five).

## Files

- `sim/systems/timber12.gd` (new): costs, wood buildings, workers, vehicles, the cycle, info lines.
- `sim/systems/land12.gd`: foraging removed; calls Timber12 for setup, tick, orders and info.
- `content/g12/defs_g12_wood.json` (new): the three buildings, three vehicles and the rebuild entries. Sprite
  keys are the def ids, as wood12b and wood12v asked.
- `content/g12/rules_g12_land.json`: the `timber` rules.
- Timber lines in `sim/systems/construction.gd`, `sim/systems/fortify.gd`, `sim/systems/production.gd` (applied
  by orch from needs 1699-1701); `sim/world.gd` need 1698.
- `tests/test_wood12.gd` (new); `docs/g12/LAND_AND_TACTICAL_AI.md` land part.

## Not done

- The computer player and the HUD for timber (wood12u). Until then the computer player does not build a wood
  building and can run short of timber with land use on, and the HUD's forage button still sends `forage12`,
  which is now refused (presentation/hud/g2_commands.gd and presentation/main.gd).
- Bridge repair: done in sim12f (2026-12-07). With land use on, a side that uses timber pays timber too, the same
  share as a building: a quarter of the salvage (300 salvage, 75 timber), paid in the same 10 steps as the salvage
  (`Repair.bridge_cost`, `sim/systems/repair.gd`). Without the timber the repair stops with "Not enough timber to
  continue repairs." and nothing of that step is paid. Machine, and every side with land use off, pay salvage only,
  as before.
- The unused cutting-site def `s_cut_site12` stays in `content/g12/defs_g12_houses.json` (not this lane's file).
- All numbers are first values, not balanced in play.
