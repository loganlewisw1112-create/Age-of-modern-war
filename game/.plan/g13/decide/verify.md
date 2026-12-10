# Verify: SETTLED.md decisions 1-21 against docs/G13_SCOPE.md (lane `verify`, 2026-12-07)

Read-only on `docs/G13_SCOPE.md` (345 lines). I read `.plan/g13/decide/SETTLED.md`, the scope in full and `.plan/g13/decide/apply_log.md`. I compared the scope with the previous version, `.plan/g13/out/final.md`, where I needed the old sizes. Each finding below I confirmed by opening the line.

## Result

All 21 SETTLED changes are in the scope, everywhere they apply. No answer differs from SETTLED. The status block, the size sums and the low-confidence note are correct. I found four citation or quote defects. Three are pre-existing or come from the working tree moving. None of them changes a decision.

## Findings (confirmed)

1. **Broken citation, NET-03 (`docs/G13_SCOPE.md:122`).** "alerts already carry `building_id`, `presentation/hud/hud.gd:2150-2152`". In the working tree, `hud.gd:2150-2152` is `func _bunker_switch()`. At `eee1e5f8`, `hud.gd` has only 2138 lines. The alert handler that reads `building_id` is `_bunker_alert`: `hud.gd:2128-2129` at `eee1e5f8`, and `:2155-2156` in the working tree (VERIFIED). This defect is pre-existing (`.plan/g13/out/final.md:121`). Fix: cite `presentation/hud/hud.gd:2128-2129` (`eee1e5f8`).
2. **Stale working-tree line, `sim/world.gd:833` (scope lines 7, 75, 99).** Today `sim/world.gd:833` is the comment `# ===… ledger (single source of truth …)`. `LEDGER_KEYS` with timber is at `:834` (VERIFIED). The working tree moved after the apply lane read it. Fix: cite `:834` and say that working-tree line numbers drift, or cite only `eee1e5f8` `sim/world.gd:817` and say the working tree adds timber.
3. **Wrong commit for a line, NET-01 (`docs/G13_SCOPE.md:120`).** "`Understrike11.tick` (`sim/world.gd:675-676`)". At `eee1e5f8`, `Understrike11.tick(self)` is `sim/world.gd:665`, and `:675-676` is the AI loop. Line 676 is the working-tree number (VERIFIED). This breaks the line-7 claim that every `path:line` was read on `eee1e5f8`. It is pre-existing (`.plan/g13/out/final.md:119`). Fix: cite `sim/world.gd:665` (`eee1e5f8`).
4. **A paraphrase shown as an owner quote (`docs/G13_SCOPE.md:75`, added in this apply).** The scope quotes the owner, food "is either sold for credits or used to feed the population", from memory `g12-food-resource.md:11`. That memory line is the memory's own unquoted paraphrase. The owner's words as recorded are "is either sold for credits OR utilized to feed your growing population" (`sim/systems/food12.gd:2`, working tree, VERIFIED). `SETTLED.md:29` has the same quote. Fix: either drop the quote marks or quote `food12.gd:2`.

## Checks that passed (VERIFIED by reading the scope)

- **Items 1-21.** Each change in "What changes" (`SETTLED.md:49-89`) is present:
  - 1: PERF-01 :119, NET-06 :247, PLAY-07 :251, rule 8 :102, rule 1 :95, U3-21/22 :301-302.
  - 2: NET-03 :122, code rows :67-68.
  - 3: NET-03 :122, :69, PLAY-01 step :135.
  - 4: FLR-01 :124; LOG-01a :126, LOG-04 :190, LIFE-01a :166, POP-04 :170, RES-01 :208, POP-03 :171; code rows :70-71. "Larger zone" is gone.
  - 5: LOG-01c :145, LIFE-R1 :164, IND-R1 :212, IND-01 :213, POP-04 :170, DISC-R1 :210, :110, decisions row :315.
  - 6: LOG-05 :245, LOG-05-R :244, :26, G14 line :337.
  - 7: LOG-01b :127, LOG-01a-R :125, LOG-01d-R/LOG-01d :146-147, LOG-02a :129, DEF-02 :191.
  - 8: VEH-01 :228, VEH-02 :229 (about 3), :52, G14/G16 lines :337, :339.
  - 9: POP-01 :168.
  - 10: POP-02 :169, U3-23 :303.
  - 11: LIFE-01c :173, U3-03 :283, PLAY-03 :176, :179.
  - 12: XG-02 :215, U3-18 :298, G15 line :338, PLAY-05 :220.
  - 13: DEF-05/06 :193-194.
  - 14: DISC-01 :206, DISC-02 :209.
  - 15: XG-03-R :216, XG-03 :217, U3-10 :290, G19 line :342.
  - 16: DEF-01 :150, DEF-02 :191, DEF-03 :214, rule 6 :100, FCT-S1..S7, U3-06 :286, U3-16 :296, LIFE-R1 :164, rule 5 :99.
  - 17: :108, PLAY-01..07, the owner-steps headings, SAFE-S2 :152, U3-13 :293.
  - 18: PERF-01 :119, :87.
  - 19: rule 5 :99, LOG-01a/b/d, LOG-03, LOG-04, LIFE-01a, RES-01.
  - 20: VEH-03 :230, :35.
  - 21: rule 9 :103, LIFE-R1 :164, U3-05 :285.
- **Launchers and conditional wording.** A grep finds no `PLAY_G13_<n>.bat` and no `PLAY_G13_1.bat` used as a G13 launcher. The only hit is the historical question text in decisions row 17. It also finds no "if decision"/"only if decision" condition and no "decision N" in any Depends-on cell. Two "if decision" phrases remain, both history in the size notes ("was 6, plus 2 if decision 13 was yes", :260, :262).
- **Status.** :3 "The owner has not approved this scope". :4 quotes the owner's hold exactly as the memory gives it (`g13-no-build-until-owner-says.md:11`, VERIFIED) and says "Nothing starts until the owner says". :108 says "No slice starts until the owner says so".
- **Size arithmetic** from the rows (Small 0.25, One slice 1, Multi-slice 2.5, One slice to multi-slice 1.5):
  - Slice 1: 7.75 (5 one-slice + 0.5 + 9 small).
  - Slice 2: 4.5.
  - Slice 3: 12 (LIFE-R1 2.5, LIFE-01a 2.5, POP-02 1.5).
  - Slice 4: 8 (LOG-03 2.5).
  - Slice 5: 12 (DISC-R1 2, XG-02 1.25).
  - Slice 6: 8.75 (VEH-02 3).
  - Slice 7: 3.5.
  - Total: 56.5, which matches :255-264. The "was" figures match the old total of 45 (`out/final.md:252-253`). XG-02 was already One slice before this edit (`out/final.md:212`), so its 1.25 is right. SETTLED's "Small to a third" was the mistake, as `apply_log.md:18` says.
- **Low-confidence note** (:333) lists 1, 9, 10, 11, 12, 15 and 17. These are exactly SETTLED's "low" rows (`SETTLED.md:25-45`).
- **Spot-checked cited lines** (all match the claim; VERIFIED):
  - `../DECISIONS.md:16`, `:28`
  - `g12/MB_BORER_DESIGNS.md:212-214`, `:260-263`
  - `g12/WOOD_DESIGNS.md:37`, `:164-171`
  - `HOSTILE_FRONTIERS_DELIVERY.md:7`
  - `G13_1_SCOPE.md:3-4`, `:23`, `:31`, `:45`, `:48`, `:200`, `:209-211`, `:228`, `:230`
  - `Specs/00:8`, `Specs/03:45`, `:47`, `:53`, `Specs/04:24`, `Specs/05:21`, `:23`, `Specs/08:21`, `:34`, `Specs/09:14`, `:23`, `:25`, `:26-27`, `:35`, `:42`
  - `ROADMAP.md:217-221`, `:244`, `:266`, `:338-341`, `:412`
  - `G12_LATER_SLICES.md:228-229`, `:231`, `:260-262`, `:281`
  - `MYRIEME_FORGE_INTEGRATION.md:38`
  - `G12_FIRST_SLICE_SCOPE.md:113`, `:124`
  - `eee1e5f8` lines: `understrike11.gd:695`, `:698-703`, `:1139-1140`, `world.gd:817`, `land12.gd:14-15`, `:19`, `bunker_stack.gd:21-25`, `sim_index.gd:18-19`
  - working-tree lines: `food12.gd:1-5`, `land12.gd:13-15`, `:189-190`, `farm12.gd:1-3`
  - memory: `g12-human-a-farm-types.md:11`, `:17-22`

  Only the lines in findings 1-3 were wrong.
- **New claims have sources.** The new G19 line (:342) cites only "decision 15". `HOSTILE_FRONTIERS_DELIVERY.md:7` does support it ("G19 planetary surveys, habitats, initial extraterrestrial wildlife", VERIFIED), so this is not a defect. The scope could cite that line as well.

## Not checked

- I did not open `Specs/07:53-56`, `Specs/06:27-38`, `Specs/08:42-49`, `OPERATIONAL_INTELLIGENCE.md`, `PROCEDURAL_WORLD_AND_ENGINEERING.md:15`, `DYNAMIC_SCENARIO_ENGINE.md:32`, `XENOGENESIS.md:56`, or the code lines for `garrison.gd`, `production.gd`, `progression.gd`, `replay12.gd`, `under_view_switch.gd`, `under_floor_view.gd` and `understrike_floor11.gd`.
- I did not recheck every remaining code `path:line` against `eee1e5f8`. Findings 2 and 3 suggest that other code lines may be working-tree numbers too.
- I did not open the judge files `j1.md`-`j5.md`. The vote counts were checked against SETTLED only.
