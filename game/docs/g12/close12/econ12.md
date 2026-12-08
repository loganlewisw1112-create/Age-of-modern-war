# econ12: computer economy gaps

Four gaps in how the computer player spends. Lane agents econ12a, then econ12b (2026-12-08); review fixes by
econfix12a (2026-12-08, section "Review fixes" below). Files: `sim/ai/ai_stage.gd`, `sim/ai/ai_econ.gd`, new
`content/g12/roles_g12_catalog.json`, new `tests/test_econ12.gd`.

**Owner decision, 2026-12-08: "Tactical AI only".** Units while saving and catalog units run only with the match
option `tactical_ai` (the G12 computer player). Ordinary matches stay as they are. (A normal match would change if they
ran there, because every side starts at stage 8, where the Machine's Jackal and Stinger and Human A's Outrider are
allowed.) The first-factory rule and the salvage price rule run only with land use on, so an options-off match,
Shadow included, plays exactly as before this round. The five options-off state hashes are unchanged.

## What changed

1. **Units while saving** (`ai_stage._flow`, tactical_ai only). Before, the stage bank held every credit until the next
   stage was paid for, and the army built nothing unless the base was attacked. Now, while the bank saves and the army
   at home is smaller than its launch size, the bank opens for one think by at most 700 credits, 260 salvage and
   200 ore. What was spent then sets the wait before the next opening, so units get about half the HQ income and the
   bank keeps the rest. Some things never open: the plan's own buildings (lab, comms, Company HQ), the first factory's
   credits (land use), and the next research project once the credits are within 700 of it.
2. **Catalog units** (`ai_stage._catalog`, tactical_ai only). The catalog units are now in the computer player's build
   list by stage (`roles_g12_catalog.json`, key `_ai_catalog_roles`, roles `cat_raider`, `cat_light`, `cat_air`,
   `cat_line`, `cat_melee`, `cat_heavy`), for the two factions that have them (Machine, Human A). Only `ai_stage.gd`
   reads that list; it is not part of the factions' own stage roles. The same stage and research check as every other
   unit decides whether one may be built. One is queued at a time, at its own production building, while catalog units are under 2 pop plus 30% of the
   army. The bank and every other purchase rule apply. They wait until the plan's buildings and the research building
   stand, and, before the first wave, until the launch army stands.
3. **Shadow's first factory, land use on** (`ai_econ.gd`, `ai_stage._factory_bank`). Cause on river_crossing_s seed 2:
   from 150 s to 600 s Shadow earned about 3500 credits and spent 1950 on 13 sappers (Machine drones kept killing them,
   and below 4 crews it always rebuilds), 640 on officers and 980 on soldiers and a scout. When it was short of timber
   only, it stopped saving, so the credits went to units. Now, for the first factory only: it keeps saving while short
   of timber, the crew floor is 3 instead of 4, and the factory's credits are held in the bank so other purchases leave
   them alone.
4. **Salvage price** (`ai_econ._sell_salvage`, land use on only). Shadow sells spare salvage only while the shared sell
   price is at least 80% of base, and stops each sale before the price would go under 60%. Before, it sold 100 every
   20 s and held the price at its floor for every side. With land use off Shadow sells as before (100 every 20 s).

## Numbers before and after

Probe: `.plan/s12/tmp/econ12a/m.gd` (one match, both sides computer, river_crossing_s; `--old` loads the original
`ai_stage.gd` and `ai_econ.gd`). Before: `.plan/s12/tmp/econ12a/out1/`. After, final code with the review fixes:
`.plan/s12/tmp/econfix12a/out/` (same probe, copied there with `--nocat`, `--noflow` and `--eraseflow` switches added).
econ12b's own after-runs are in `.plan/s12/tmp/econ12b/out4/` (items 1 and 2) and `out3/` (items 3 and 4).

Item 1, tactical_ai on, 1200 s. "Units while saving" = units finished while the bank held something. "Time saving" =
seconds the bank held something, summed over the six sides.

| Match, seeds 1-3 | Units while saving, before | after | Time saving, before | after | Research projects, before | after |
|---|---|---|---|---|---|---|
| Human A v Human B (6 sides) | 116 | 151 | 3536 s | 3513 s | 2 | 1 |
| Human A v Machine (6 sides) | 52 | 45 | 3975 s | 3353 s | 10 | 7 |
| Human A v Machine, catalog rule off | 52 | 73 | 3975 s | 3671 s | 10 | 5 |

Human A v Machine, seeds 4-6 (before / after): units while saving 60 / 65, research projects 8 / 5. Seeds 4 and 6
give the same numbers as before; seed 5 differs.

Why Human A v Machine fell from 52 to 45 (econ12b measured 40): the catalog units. With only the catalog rule switched
off, the same matches give 73. A catalog unit costs 280-360 credits plus 100-120 salvage (Outrider 360, Jackal 280,
Stinger pair 280), several times a line soldier, so the credits the flow lets through buy fewer, larger units; the
count of units falls although the spend does not. The time spent saving also fell (3975 s to 3353 s, mostly seed 3:
Human A saved 779 s before and 267 s after), and fewer seconds of saving means fewer units counted "while saving".
Per minute of saving it is 0.78 units before and 0.81 after.

Human A v Machine seed 1, 2400 s (run with the second try below, not the kept version): Human A built 108 units
before and 105 after, researched 3 and 2; the Machine built 45 and 46, researched 3 and 3. Seed 2, 2400 s, final code:
Human A built 123 units (before 78) and researched 1 project (before 3); the Machine 65 (before 49) and 3 (before 3).
No side reached stage 9 in any run, before or after: the stage costs about 8400 credits and the first wave usually
goes out at 7-10 minutes.

A first try (econ12a) opened the whole bank: units while saving rose more, but research fell from 10 projects to 0 in
the Human A v Machine runs. Keeping the next project shut all the time (second try) gave the same numbers as before.
The kept version opens the project only while it is far off.

Item 2, catalog units built, tactical_ai on (built / fired):

| Match | Before | After |
|---|---|---|
| Human A v Machine seed 3, 1200 s | none | Stinger 4/4, Jackal 1/1, Outrider 3/3 |
| Human A v Machine seed 1, 2400 s (second-try flow, same catalog rules) | none | Outrider 3/3, Jackal 2/2, Stinger 4/4 |
| Human A v Machine seeds 1-2, 1200 s | none | Outrider 1 each (not yet in a fight) |
| Human A v Human B | none | none (Human B has no catalog units; Human A's came after 1200 s) |

An earlier version bought Outriders from 106 s; they took the credits of the first wave's units and Human A's first
wave went out at 916 s instead of 420 s. The kept version leaves that wave and the research station on time
(420 s and 553 s, as before).

Item 3, Shadow v Machine, land use on, 1200 s: factory done seed 1 at 319 s (before 319 s), seed 2 at 330 s
(before: never).

Item 4, Shadow v Machine, land use on, 1200 s (the price is shared; the Machine sells too):

| Seed | Shadow sales, before | after | Mean salvage price, before | after | Time under 70%, before | after |
|---|---|---|---|---|---|---|
| 1 | 6 sales, 510 sold, 467 cr | 2 sales, 41 sold, 69 cr | 74% | 79% | 553 s | 427 s |
| 2 | 12 sales, 900 sold, 795 cr | 1 sale, 30 sold, 53 cr | 69% | 81% | 651 s | 360 s |

Shadow gets fewer credits from salvage now, but it still has its factory by 330 s, because the factory's credits are
held (item 3).

## Review fixes (econfix12a, 2026-12-08)

The review (`.plan/s12/tmp/review/findings_econ.json`) found seven things. Each was checked in the code first. Every
code fix has a test in `tests/test_econ12.gd` that fails when the fix is taken out (mutation probe
`.plan/s12/tmp/econfix12a/mut.gd`, results `mut1.log` and `mut2.log`).

1. **Catalog units listed as "Stage 10 unlocks".** Wrong: the catalog list sat in the factions' `stage_roles` under
   "10", and the research panel lists every unit there as a Stage 10 unlock, so it named Outrider, Panthera and
   Rampart (Human A) and Jackal, Eclipse, Enforcer, Mauler and Rover (Machine), which unlock at stage 8 or 9. Now the
   list has its own key `_ai_catalog_roles` in the same file. Content skips keys that start with `_`, and only
   `ai_stage.catalog_roles()` reads it. Test: `test_catalog_not_in_stage_roles` (fails with 34 checks when the list is
   merged back into `stage_roles`).
2. **No test of the option gate.** The old test passed with the gate removed. New `test_option_gate`: the same saving
   side with a short army at home; with tactical_ai off the econ12 rules write nothing and the bank stays at 9000;
   with it on the same call opens the bank. Fails when the gate always says on.
3. **The seed-2 factory fix had no test per part.** The match test passed when any single part was taken out. Each
   part now has its own test, and the three are kept: `test_first_factory_keeps_saving` (saving kept while short of
   timber only, for the first factory and nothing else), `test_first_factory_crew_floor` (3 only with land use on while
   saving for the first factory, else 4), `test_first_factory_bank_held_and_released` (the stage plan holds the
   factory's credits, the build takes them out). The code for these moved into three small functions in `ai_econ.gd`
   (`keeps_saving`, `crew_floor`, `release_fac_bank`); what they do is unchanged. The seed-2 match test now also
   checks that the factory is finished by 600 s, not only placed. Note: on seed 2 any one part alone is enough for the
   factory by 600 s (review mutation probe); the three together are what the tests pin.
4. **The flow could open the stage-advance cost.** Once the research is done the bank holds only the advance cost,
   and the flow let up to 700 of it go to units each time. Now the stage plan marks the advance cost as kept
   (`g4.adv_keep`) once the research is done, and the flow never opens it. Tests: `test_flow_keeps_the_advance_cost`,
   `test_stage_plan_marks_the_advance_cost` (tactical_ai only; not set while research is still missing). The time to
   advance itself was not measured: no run reaches stage 9.
5. **"Nothing changes" for Human A v Machine was wrong.** Units while saving fell. Measured above: the cause is the
   catalog units (73 with that rule off), not the flow.
6. **A full army at home erased the flow's wait.** Then a wave leaving home opened a fresh window at once. Now a
   window that closes for a full army works out its wait from what was spent and keeps it. Test:
   `test_flow_keeps_wait_across_full_army`. This changes the path of some tactical_ai matches: Human A v Machine
   seed 2 researched 0 projects in 1200 s instead of 3, seed 5 researched 3 instead of 2 (seeds 1, 3, 4, 6
   unchanged; `out/hm_erase_*.txt` against `out/hm_new_*.txt`).
7. **The salvage price guard ran in every match.** It now runs only with land use on (where ai12x found the pinned
   price). With land use off Shadow sells 100 every 20 s as before this round. Test: `test_sell_options_off_unchanged`.

## Checks

- After the review fixes: `bash tests/run.sh --only=test_econ12,test_ai12x,test_stage10,test_stages,test_g10_content,
  test_ui6b,test_ai,test_tactical12,test_land12,test_wood12`: RESULT pass=108 fail=0 files=10
  (`.plan/s12/tmp/econfix12a/t2.log`). test_econ12 alone: 17 tests (`t3.log`).
- Options-off hashes after the review fixes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`,
  unchanged (`.plan/s12/tmp/econfix12a/out/hash_a.log`, `hash_b.log`).
- Before the review: wider set 101 pass, 2 fail (`test_ai::test_g3_no_hardcoded_defs`, wave12's file, now passing;
  and the catalog test on seed 1, moved to seed 3).
- `runs_c.gd --cfgs=tac,all --seeds=1,2,3 --ticks=14000` ran without errors (`.plan/s12/tmp/econ12b/out3/tacall.log`).
  These 700 s runs are not the ai12 wave probe, so the launch counts cannot be compared with ai12.md's 32 and 28.

## Still not right

- Units while saving rose for Human A v Human B (116 to 151) but fell for Human A v Machine (52 to 45), because the
  catalog units there take the credits the flow lets through and cost several times a line unit (73 with the catalog
  rule off). Human A also often keeps 19-24 pop at home, above its launch size, and the flow stays shut then.
- The flow costs research: Human A v Machine, seeds 1-6, 1200 s: 18 projects before, 12 after (both sides). Human A v
  Human B seeds 1-3: 2 before, 1 after. The next project is kept shut only once the credits are within 700 of it.
- No side reaches stage 9 within 1200 s or 2400 s, before or after, so the time to advance is not measured.
- The catalog rules and the flow run only with tactical_ai on: the owner chose this (2026-12-08, "Tactical AI only").
- Catalog units come late (often after 15 minutes) because they wait for the plan's buildings and the research
  building. Human B and Shadow have none in the catalog.
