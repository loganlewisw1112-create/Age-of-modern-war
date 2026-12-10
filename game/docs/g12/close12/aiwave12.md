# Computer player numbers: waves, missions, research, catalog units (aiwave12)

Bullets 1 and 2 of "Still not done" in `docs/G12_LATER_SLICES.md`. Work by aiwave12a (ended with the session, no
hand-off), aiwave12b (finished the code and probes) aiwave12c (the granted test change and the checks) aiwave12r (review fixes) and aiwave12s (the checks after them). Everything here runs only with the match
option `tactical_ai` (the missions also need special operations). With it off nothing new runs and nothing new is written
to the state. (aiwave12r: aiwave12c's road look for reconnaissance also ran with special operations alone, tactical_ai
off, and changed those matches: runs_c.gd `--cfgs=ops` seeds 1 and 2 gave other hashes, and 7 missions were sent where
none were before. It is now behind tactical_ai too; test `test_recon_looks_at_the_road_without_a_fresh_look`.)

Code: `sim/ai/strike12.gd`, `sim/ai/tactical12.gd`, `sim/ai/ai_army.gd`, `sim/ai/ai_stage.gd`, `sim/ai/ai_util.gd`,
`sim/ai/ops_ai12.gd`, `content/g12/roles_g12_catalog.json`. Tests: `tests/test_aiwave12.gd` (9 tests).

Probes (computer against computer, river_crossing_s, 1200 s):
- Waves and missions: `.plan/s12/tmp/wave12a/runs_w.gd` (the wave12 probe), human_a v human_b, seeds 1-3, both sides
  added. Before: `.plan/s12/tmp/aiwave12a/b0_*.txt`. After (final code): `.plan/s12/tmp/aiwave12b/a2_*.txt`.
- Research and catalog units: `.plan/s12/tmp/aiwave12a/m.gd` (econ12's probe plus catalog first times). Final code:
  `.plan/s12/tmp/aiwave12b/e4_*.txt`. Traces: `.plan/s12/tmp/aiwave12b/rt5.txt` (research), `ct.gd` (Shadow).

## 1. Planned waves that strike: 71% (was 59-60%)

Why waves did not strike (match evidence, human_a v human_b seeds 1-3): Human A's first wave (13-18 units) and
Human B's (27-34) both left at 421 s, met mid-map on the way to the form-up point, and Human A's wave was cut down
every time. A planned wave that dies on the march never strikes.

Change: a side that has seen an enemy army at least 1.5 times the size of its own ready wave (and at least 8 armed
units) in the last 150 s keeps that wave at home, where its towers fight too, until the enemy army has come to its
base or for at most 180 s (`strike12.hold_launch`, asked by `ai_army` before a launch).

| tactical_ai, seeds 1-3 | planned waves | struck | share | waves launched |
|---|---|---|---|---|
| before (b0) | 20 | 12 | 60% | 34 |
| after (a2) | 21 | 15 | 71% | 27 |

Tests: `test_hold_launch_rule`, `test_ready_wave_waits_for_a_bigger_enemy_army`, and (aiwave12r)
`test_strike_tick_notes_the_enemy_army_it_sees`: `strike12.tick` counts the armed enemy units the side sees, with
nothing set by hand. Before, no test failed when that count was switched off.

## 2. Missions: 9 sent with tactical_ai, all 9 reached their target alive (was 3 sent in 12 side-matches). Short of 12.

Why so few: a reconnaissance party may only go to a point by the enemy base after a fresh, clear look there (wave12b's
rule), which a side rarely has, so it was almost never sent. Change: when the base point cannot be looked at, the party
looks at the road its next wave takes instead, 60% of the way from home to the wave's target, outside the enemy base
(`ops_ai12._plan`, `ROAD_FRAC`).

| seeds 1-3, both sides | missions | reached the target alive |
|---|---|---|
| every option on (tactical_ai and special operations) | 9 | 9 |
| special operations only, tactical_ai off | 7 with aiwave12c's code; now 0, as before this lane | - |

All 9 are two-soldier reconnaissance trips to a road point mid-map, most sent at 92-108 s when little is there yet,
51-55 tiles from home. So "reached alive" here measures an easy early walk. No sabotage or raid was sent in these
matches, so this says nothing about whether those parties survive. The brief asked for at least 12 measured missions
with tactical_ai on: 9 were measured (seeds 1-3); more seeds were not run (owner 2026-12-10: finish, no new probes). Test: `test_recon_looks_at_the_road_without_a_fresh_look`.

## 3. Research while building units: 11 projects (old code 18, before this lane 9). Not met.

Human A v Machine, seeds 1-6, both sides added. Old code (before econ12's unit flow): 18. Before this lane: 9 (e1).

- Kept: the flow never opens a waiting research project (`RESEARCH_FIRST`); before it was kept shut only within 700
  credits of its cost. 9 to 12 projects (e2), the unit flow kept.
  Units built (Human A v Machine, seeds 1-6, both sides): while the bank saves 134 before (e1), 122 after (e4), about
  9% fewer; outside it 376 before, 356 after. Test: `test_flow_keeps_a_far_research_project`.
- With the first catalog unit (point 4) on top: 11 (e4: seed 1: 5, seed 2: 4, seed 4: 2, seeds 3, 5, 6: 0).
- Tried and removed: banking the next project as soon as a defensive core is home. Same 11; it almost never applied.

Why it stays short (trace `rt5.txt`, seed 5): the Machine's research building went up only at 1140-1200 s. The plan
banks its 1320 credits only after the first wave (600 s) and drops the bank whenever the army falls below a third of
its launch size; credits run 100-900 at about 6 a second while 3000-5600 salvage sits unused. Human A lost its army at
630 s and spent the rest of the match defending (no research while defending). These are the same limits the old code
had; it reached 18 on other match paths. Closing this needs a change to how the computer pays for its research
building or uses its salvage, which is more than this bullet.

## 4. Catalog units: first one at 575-840 s on 21 of 24 sides

- Human B and Shadow get catalog roles: they have no units in the approved G12 catalog, so their roles name their own
  stage 8-10 units the computer otherwise never builds: Human B Shock Troops and Scrap Mech (Landship at stage 10),
  Shadow PMC Assault and Ghost Infiltrator (Death Squad at stage 9-10). Same stage and build-list rules.
- The first catalog unit of a side no longer waits for the plan's buildings, a saved-for building, the research
  building or a waiting research project, once its first wave has gone or from 9 minutes, and it is paid out of the
  bank (`ai_stage._catalog`, key `cat12:first` in `ai_util.bank_exempt`). Later ones wait as before.

| final code (e4), first catalog unit | sides with one | first at |
|---|---|---|
| Human A v Machine, seeds 1-6 | 12 of 12 | 575-740 s, one at 1097 s |
| Human A v Human B, seeds 1-3 | 6 of 6 | 586-792 s |
| Human B v Shadow, seeds 1-3 | 4 of 6 | Human B 663-840 s; Shadow 657 s in seed 2, none in seeds 1 and 3 |

Before: 586-1155 s, and none on Human A v Machine seeds 4 and 6. In use: 17 of the 21 sides' catalog units moved and fired in the
match; 4 never moved (Human A's Outrider in Human A v Machine seeds 1, 2 and 4, the Machine's Jackal in seed 1).

Why Shadow mostly has none (trace `ct.gd`, seed 1): it stays at its 20 pop cap with 20-300 credits; it queued one at
about 800 s, which was not finished by 1200 s.

Tests: `test_human_b_and_shadow_catalog_roles`, `test_first_catalog_unit_does_not_wait_for_the_plan`,
`test_first_catalog_unit_from_nine_minutes_out_of_the_bank`, `test_catalog_waits_for_research`. (aiwave12r: the first
half of `test_catalog_waits_for_research` had no research building, so an earlier rule stopped the unit and the test
passed with the research-first rule switched off. It now places the research building first.)

## Checks

Run by aiwave12s on 2026-12-10, on the tree at 434e88f1 plus this round's changes.

- `bash tests/run.sh --only=test_aiwave12`: `RESULT pass=9 fail=0 files=1`.
- The three review fixes, each switched off at once (road look ungated, research-first catalog rule off, `_note_seen`
  call removed): `RESULT pass=6 fail=3`. The three tests that failed are the three that name them:
  `test_recon_looks_at_the_road_without_a_fresh_look`, `test_catalog_waits_for_research`,
  `test_strike_tick_notes_the_enemy_army_it_sees`. The files were put back byte for byte afterwards.
- Every test file that names `sim/ai/` code or `tactical_ai` (28 files) plus `test_stages`:
  `RESULT pass=266 fail=0 files=29`.
- `test_econ12::test_flow_keeps_research_and_buildings` (line 235): the owner granted the change (board seq 4027); the
  test now expects 1900 and passes. It is no longer open.
- Options-off hashes, `runs_c.gd --cfgs=base`, seeds 1-3 and seeds 4-5 (Human B v Machine), 14000 ticks:
  `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`, all five as before.

## Still not right

- Research with tactical_ai on: 11 projects, not 18 (see 3).
- Waves launched fell: tactical_ai only 34 to 27, every option on 26 (wave12's goal was at least 29). Holding a ready
  wave against a bigger army is part of that.
- Missions: 9 measured with tactical_ai, not the 12 asked; all are early two-soldier reconnaissance trips to the road,
  so they show nothing about sabotage or raid parties, which are still rare.
- Shadow builds a catalog unit in one match of three.
- Not re-measured after the review fixes (owner 2026-12-10: no new probes): the tactical_ai numbers above come from
  the a2/e4 probes. The review fixes change only matches with tactical_ai off (the road look) and tests, so those
  numbers should still hold, but they were not run again.
