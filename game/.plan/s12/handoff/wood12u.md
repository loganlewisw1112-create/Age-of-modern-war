# wood12u handoff (budget.handoff_now at 17:44Z, about 101 calls used)

Brief: `.plan/s12/close12_briefs.md`, section "### wood12u (computer player and HUD for timber), started 17:2xZ".
All files below parse (`--check-only`). All files saved with LF.

## Done

### Computer player (land use on, human sides only; Machine and land off untouched)
- `sim/ai/timber_ai12.gd` (new): `on`, `want_building` (the side's wood building while it has none), `short`
  (timber < 150), `timber_only(w, fid, cost)` (could pay but for timber), `busy_ids` (own workers, walking workers and
  gatherer vehicles), `manage` (once a think: staff each own yard with assign12 from `ctx.builders`, keeping 1 builder
  out; rebuild a lost vehicle with queue_unit). State `st.t12 = {staffed, rebuilt, yard_at}`, made only when on.
- `sim/ai/ai_controller.gd`: preload TimberAI; `TimberAI.manage` after `Econ.manage_engineers` in the economy turn;
  `_context` puts own wood workers and gatherer vehicles in a new `ctx.wood12` list instead of builders/gatherers/army
  (empty dict with land off, so nothing changes).
- `sim/ai/ai_econ.gd`: preloads TimberAI and Timber12; `next_build` returns the wood building first while timber is
  short, else right after the first power plant (before the barracks; the Shadow AI never finds a site for
  x_underground_barracks on river_crossing_s even with land off, so "after the barracks" never came);
  `manage_construction` uses `w.cost_of` and does not set `saving_for` when timber alone is short (no credits held, no
  stall); reserve in `manage_engineers` uses `w.cost_of`; `find_origin` puts a wood building at `base - dir * 6`.
- `sim/ai/ai_mil.gd` reserve uses `w.cost_of`. `Content.building(x).get("cost", {})` replaced by `w.cost_of(fid, x)` in
  `ai_air.gd` (343, 346, 355, 359, 422, 423), `ai_naval.gd` (233, 236, 244, 319), `ai_g5.gd` 308, `ai_g6_lib.gd` 149,
  `ai_g6_def.gd` 97, `ai_g6_co.gd` 71 (same dict with land off).

### HUD
- `presentation/hud/timber12_hud.gd` (new): `shows`, `bar_text` ("TMB n"), `hide_build` (wood buildings off the
  build card with land off), `title` (driver/yard names, logs n/max, vehicle state), `add_card` (Unassign driver /
  Unassign yard worker, kind "timber12"), `refresh`, `smart` (right-click assign12; refused order flashes via
  mv.g2.flash; on a damaged building a refusal falls through to repair).
- `presentation/hud/hud.gd`: preload T12Hud; `_timber` label in the resource bar (visible only when the side uses
  timber); build card skips hidden wood buildings and shows `_cost_of` (new helper, w.cost_of); build tooltip uses
  `_cost_of`; `_build_reason` uses `w.cost_of`; `T12Hud.add_card` after `g4b_cmd.add_building_buttons(b)`; kind
  "timber12" in `_update_card_state` (sim reason greys it); title refresh for mode "building".
- `presentation/hud/hud_theme.gd`: cost_text "Ntb", cost_text_long "N timber".
- `presentation/hud/g2_commands.gd`: Land button "farmstead" with new tooltip; Forage button and its texts removed
  from `_land12_page` (Farmstead kept).
- `presentation/menu/scenario_writer12.gd` Land use text, `presentation/menu/skirmish_setup.gd` Land use tooltip:
  "Timber yards and farms ...".
- `sim/systems/depth12.gd`: "forage12" removed from HOLD_FROM.
- `tools/ui_playtest.gd`: never pressed Forage; unchanged.

### Needs posted (not applied yet; watch `fact need.applied`)
- `need g2input.smart`: 2 lines in `presentation/view/g2_input.gd` smart(), after the enemy check:
  `if preload("res://presentation/hud/timber12_hud.gd").smart(mv, w, pf, t, units): return true`. Until applied,
  right-click assign does nothing in the game (the helper is tested directly).
- `need main.town12`: `presentation/main.gd` town12 debug block: wood building + two crews + assign12 instead of
  forage12; print yards/walking instead of foragers/sites. If a loop variable `d` clashes there, rename it `wdn`.

### Checks so far
- `bash tests/run.sh --only=test_wood12u`: RESULT pass=9 fail=0 files=1, TESTS OK. (The test file was already written
  and run when the handoff arrived: `tests/test_wood12u.gd`, 9 tests: AI per human faction builds, staffs and earns
  within 2 min; land off no t12 state; cost_of/timber_only; fairness scan of timber_ai12.gd; HUD cost text, hide_build,
  bar; card title and right-click assign through a fake view; no forage12 in g2_commands.gd and depth12.gd.)
- Hashes (options off), logs `.plan/s12/tmp/wood12u/hash_a.txt` and `hash_b.txt`: all five equal,
  6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37. The depth12.gd HOLD_FROM edit may have landed
  while that run was going: rerun once on the final code.
- AI matches (`.plan/s12/tmp/wood12u/ai_match.gd`, river_crossing_s, seed 1, 600 s, both sides computer, outputs
  `.plan/s12/tmp/wood12u/m_<fac>_<land>_1.txt`):
  - Human A on: yard built 23 s, staffed 24 s, first timber 46 s, earned 798, timber low 159, built 15 trained 33;
    off: built 15 trained 31. (Run before the wood building moved ahead of the barracks; rerun for the write-up.)
  - Human B on: yard 43 s, staffed 45 s, first timber 65 s, earned 672, low 135, built 16 trained 48; off 16 / 51.
    (Also before the reorder; rerun.)
  - Shadow on (after the reorder): yard 15 s, staffed 17 s, first timber 36 s, earned 624, built 2 trained 19;
    off: built 1 trained 17. Shadow never gets its barracks on this map, land on or off (log: "no legal site found
    for x_underground_barracks"): not a timber problem; say so in the write-up.
  - No "refused ... timber" lines in any AI log; Machine never has timber.
- HUD screenshot (one windowed run, timeout 120, `.plan/s12/tmp/wood12u/shot_timber.gd` with `--autostart
  --autostart-factions=human_a,machine --player-ai --autostart-options=land --speed=4 --autoshot=... --autoshot-delay=40`):
  `.plan/s12/tmp/wood12u/hud_timber.png`. Shows TMB 237 in the bar and the Timber Yard card: "TIMBER YARD Driver: Work
  Crew 27 Yard: Work Crew 28 Logs 2/36 Vehicle: cutting", the greyed Timber Harwarder rebuild button, both Unassign
  buttons.

## Left to do (exact next steps)
1. Rerun Human A and Human B land on and off with the final code:
   `"$G" --headless --path . -s res://.plan/s12/tmp/wood12u/ai_match.gd -- --fac=human_a --land=1 --seed=1 --secs=600`
   (about 35 s each; `--log` prints the AI log).
2. Named tests: `bash tests/run.sh --only=test_wood12,test_land12,test_ai,test_tactical12,test_ai12_depth,test_ai12_ops,test_ai12_strike,test_skirm9,test_g2_scenarios,test_wood12u`
   (test_land12 was replaced by orch need 1808).
3. Five hashes on the final code (commands in the brief's "Shared facts").
4. Write `docs/g12/close12/wood12u.md` (what it does, numbers above, checks, not done: needs pending, Shadow
   barracks site, realism_info.gd comment still says "foraging" (not this lane's file), bridge repair salvage only).
5. Post `done wood12u` with summary, check line and files.
