# wood12u: computer player and HUD for timber (G12 close-out)

Builds on the timber rules from wood12s (`docs/g12/close12/wood12s.md`). Everything here only runs when the Land
use option is on and the side is a human side (Human A, Human B, Shadow Coalition). With Land use off, and for the
Machine, nothing changes: no new state, same build order, same hashes (checks below).

Lanes: wood12u did the work and the first checks; wood12u2 reran the matches, tests and hashes on the final code
and wrote this page.

## What it does

### Computer player

- Builds its side's wood building early: right after its first power plant, or before anything else while it has
  under 150 timber. It places it behind its base.
- Once the wood building stands, it sends two of its builders in (first the driver, then the yard worker). It
  always keeps at least one builder outside for construction; if it has too few, it waits and trains more the
  usual way. Workers and the gatherer vehicle are kept out of the computer player's army and builder lists, so it
  never pulls them away for other jobs.
- If the gatherer vehicle is lost, it rebuilds it at the wood building when it has the credits.
- Every building is planned with the real cost, timber included (`w.cost_of`). When it could pay for a building
  except for the timber, it does not hold its credits back, so it keeps training units and building what it can
  afford while the yard saws. It never stalls waiting for timber.
- It only looks at its own buildings and units (the fairness scan in the tests checks this).
- New file `sim/ai/timber_ai12.gd`; small hooks in `ai_controller.gd`, `ai_econ.gd`, `ai_mil.gd`; the air, naval
  and G5/G6 helpers now ask `w.cost_of` instead of the plain listed cost (the same numbers with Land use off).

### HUD

- Resource bar: "TMB n" beside the other stocks, only when the side uses timber.
- Build buttons and their tooltips show the full cost, timber included ("75tb" short, "75 timber" long). The
  reason a button is greyed uses the same cost. The wood buildings are hidden from the build card when Land use
  is off.
- Selected builders plus right-click on your own wood building sends the assign order (driver first, then the
  yard worker). If the order is refused, the HUD flashes the reason as it does for other orders. On a damaged
  wood building a refusal falls through to the normal repair order.
- Wood building card: the title shows the driver and the yard worker by name, logs on the deck out of the
  maximum, and what the vehicle is doing (for example "Driver: Work Crew 27  Yard: Work Crew 28  Logs 2/36
  Vehicle: cutting"). Two buttons, "Unassign driver" and "Unassign yard worker", greyed when the sim would refuse.
  The vehicle rebuild button is on the card too, greyed while the vehicle exists.
- The Forage button and its texts are gone from the Land page; Farmstead stays. "forage12" is gone from
  `sim/systems/depth12.gd` too.
- Option text in the skirmish setup and the scenario writer: "Timber yards and farms ...".
- New file `presentation/hud/timber12_hud.gd`; hooks in `hud.gd`, `hud_theme.gd`, `g2_commands.gd`,
  `presentation/menu/scenario_writer12.gd`, `presentation/menu/skirmish_setup.gd`.

## Match numbers

Both sides computer players, side 0 against the Machine, map river_crossing_s, seed 1, 10 minutes, Land use on
and off. Script `.plan/s12/tmp/wood12u/ai_match.gd`; outputs `.plan/s12/tmp/wood12u/f_<side>_<1 or 0>.txt`.
Run 17:48-17:53Z on the code listed in `.plan/s12/tmp/wood12u/final_md5.txt`.

Timber yield in these runs: 3 timber per log (`timber_per_log` 3 in `content/g12/rules_g12_land.json`). The
owner has since set 5 to 7 per log and wood12pb is changing `sim/systems/timber12.gd` and the rules for it; its
first timber12.gd edit landed at 17:56Z, after these runs. These numbers are not rerun with the new yield.

"Wood building finished" and "both workers inside" are seconds from the start of the match. "Lowest timber" is
the lowest stock seen in the match (every side starts with 400).

| | Human A on | Human A off | Human B on | Human B off | Shadow on | Shadow off |
|---|---|---|---|---|---|---|
| Wood building finished | 14 s | - | 15 s | - | 15 s | - |
| Both workers inside | 15 s | - | 16 s | - | 17 s | - |
| First timber | 37 s | - | 37 s | - | 36 s | - |
| Timber earned in 10 min | 813 | - | 708 | - | 624 | - |
| Lowest timber / at the end | 180 / 528 | - | 171 / 411 | - | 330 / 954 | - |
| Buildings built | 17 | 15 | 16 | 16 | 2 | 1 |
| Units trained | 30 | 31 | 44 | 51 | 19 | 17 |
| Units lost | 17 | 17 | 30 | 45 | 20 | 21 |
| Orders refused for timber | 0 | 0 | 0 | 0 | 0 | 0 |

- No stall: with Land use on each side builds as many buildings as with it off, or more, and keeps training
  units. Timber never ran out (lowest 171). Human B trains 7 fewer units with timber on: the wood building costs
  300 credits and two builders go to work in it.
- The Machine never gets timber in any run.
- The computer player sends both workers in one order; they are inside one or two seconds after the wood
  building is finished.
- Shadow builds almost nothing in either run. Its computer player never finds a place for its underground
  barracks on this map, Land use on or off (its log says "no legal site found for x_underground_barracks" 13
  times in each run). That problem is older than timber. Fixed in ai12x (2026-12-07): the barracks now goes up at
  70 s with Land use off and 99 s with it on, and the factory follows. See `docs/g12/close12/ai12x.md`. The
  table above is from before that fix.
- Earlier runs by wood12u (before the wood building moved ahead of the barracks, `m_*.txt` in the same folder)
  had the Human A yard at 23 s and the Human B yard at 43 s.

HUD picture: `.plan/s12/tmp/wood12u/hud_timber.png` (one windowed run of the game, Human A computer player
against the Machine, Land use on, 4x speed). It shows "TMB 237" in the resource bar and the Timber Yard card with
driver, yard worker, logs 2/36, the vehicle cutting, the greyed vehicle rebuild button and both Unassign buttons.

## Checks

- Named tests: `bash tests/run.sh --only=test_wood12,test_land12,test_ai,test_tactical12,test_ai12_depth,test_ai12_ops,test_ai12_strike,test_skirm9,test_g2_scenarios,test_wood12u`
  gave `RESULT pass=77 fail=0 files=10`, `TESTS OK` (test_ai 18, test_wood12 11, test_wood12u 9, test_land12 7,
  test_tactical12 7, test_g2_scenarios 7, test_ai12_depth 6, test_skirm9 5, test_ai12_strike 4, test_ai12_ops 3).
  Log `.plan/s12/tmp/wood12u/named_tests.txt`.
- `tests/test_wood12u.gd` (new, 9 tests): the computer player for each human side builds, staffs and earns
  timber within 2 minutes; Land use off makes no timber state; the cost and "short only of timber" helpers; the
  fairness scan of `timber_ai12.gd`; HUD cost text, hidden wood buildings and the bar; the card title and the
  right-click assign through a stand-in view; no "forage12" left in `g2_commands.gd` and `depth12.gd`.
  It also passed (9 pass, 0 fail, 17:57Z) on wood12pb's first timber12.gd edit; wood12pb was still changing
  timber12.gd and the rules after that.
- Hashes with options off, all five equal to before:
  6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (logs `.plan/s12/tmp/wood12u/hash2_a.txt`, `hash2_b.txt`).

## Not done

- Two orders for files this lane does not own are posted and not applied yet:
  - `presentation/view/g2_input.gd`: two lines so right-click on a wood building with builders selected calls
    the HUD's assign helper. Until they are in, right-click assign does nothing in the game (the helper itself is
    tested).
  - `presentation/main.gd`: the town12 debug block still sends the removed forage order; the replacement builds
    a wood building and assigns two workers.
- The Shadow computer player never found a site for its underground barracks on river_crossing_s. Fixed in ai12x
  (2026-12-07, `docs/g12/close12/ai12x.md`).
- `presentation/ui6/realism_info.gd` line 48 still has the comment "foraging" next to the land info call. Not this
  lane's file; the code is right, only the comment is old.
- Bridge repair: fixed in sim12f (2026-12-07). With land use on it also costs timber, a quarter of the salvage
  (75 for 300), for a side that uses timber; land use off is unchanged (`sim/systems/repair.gd`). The computer
  player waits until it has the full 75 timber before it sends a bridge crew (`sim/ai/ai_tactics.gd`
  manage_bridge, 2026-12-07).
- Match numbers are with 3 timber per log, from before wood12pb's pacing and yield change (see above).
