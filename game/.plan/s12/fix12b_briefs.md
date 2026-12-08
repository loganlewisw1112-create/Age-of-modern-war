# Fix lanes after the G12 close-out (owner 2026-12-07: "fix everything that looks off or missing BEFORE we push")

Game folder: `C:\Users\logan\Downloads\Age of Modern War\G11.1_Dev\g11_baseline\game` (quote every path, it has spaces).
Godot: `G="/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"`.

Rules for every lane:
- Read `.plan/s12/AGENT_RULES.md` once and follow it. Status every 5 tool calls (calls_used, tokens_used_est,
  next_action). Post with `bash .plan/s12/b.sh post <your board id> orch <type> <topic> '<json>'`. Read directives
  with `bash .plan/s12/b.sh read --for <your board id> --type directive` every 10 calls. On `budget.handoff_now`
  write `.plan/s12/handoff/<your board id>.json` (done, left to do, exact next step, files touched), post
  `handoff done`, and end your reply with the word HANDED_OFF.
- Never commit. Never kill processes you did not start. LF line endings. No GENESIS, skill or follow-up offers.
- Options-off state hashes must stay `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`:
  `"$G" --headless --path . -s res://.plan/s12/tmp/ai12d/runs_c.gd -- --cfgs=base --seeds=1,2,3 --ticks=14000` and
  `... --cfgs=base --seeds=4,5 --fa=human_b --fb=machine --ticks=14000`, grep `hash=`.
- Never change an existing test expectation. New tests go in the new test file your lane names.
- Edit only the files your lane owns; for anything else post `need` (file, what, why). `sim/world.gd`,
  `presentation/main.gd` and `presentation/view/entity_layer.gd` belong to the orchestrator.
- Docs: plain words, short sentences, no jargon.
- If you are a successor: the earlier agent's work is on disk. Look at `git -C .. diff -- <your files>` and any
  handoff file before changing anything; keep what is right, finish what is not.
- Finish with `done <lane>` on the board. Final reply: what changed, check lines, test RESULT line, the five hashes,
  anything still not right.

## fall12: the log falling onto the yard pile

The timber yards draw the log the parked vehicle lets go falling onto the pile (Human A Timber Yard and Shadow
Cutters Camp; Human B has no fall). Three things look wrong:
1. Too fast: the fall uses the last quarter of the unload cycle (A about 0.4 s, X 0.375 s), so a ~2 m drop is about
   3x faster than real gravity.
2. Sideways drift: one release point per yard, outer pile slots up to 1.25 m to the side, so the log drifts sideways
   in the air.
3. Shadow log grows while falling: the log truck's drawn log (3.28 m x r0.156 at 0.82 scale) is smaller than the
   Camp's pile logs (about 4.2 m x r0.205); Human A grows a little too (4.4 m x r0.20 to 4.6 m x r0.188).

Make it look real:
- The log drops straight down under real gravity (t = sqrt(2h/9.81)) from the release point onto whatever is under
  it (the pile top or the ground), then rolls and settles sideways into its slot, as logs do on a log deck. No
  sideways motion in free fall. A small bounce on landing is fine.
- Frame timing in real time: work out the fall window in seconds from the sim rules (`content/g12/rules_g12_land.json`
  unload pace and `drop` phase; sim `sim/systems/timber12.gd`, 20 ticks a second) and place each fall frame at its
  real moment. If the window is too short for a real drop plus roll, you may slow the unload pace in
  `rules_g12_land.json` (land use on only), add fall frames, or let the settle run a little into the next pick (your
  call; keep it simple). If a rule number changes: re-run `bash tests/run.sh --only=test_wood12,test_land12,test_wood12u`
  and re-measure timber in 10 minutes with `.plan/s12/tmp/wood12pb/match_probe.gd` (how: `docs/g12/close12/wood12b.md`);
  report before/after.
- No size change in the air: make each yard's pile logs the same length and mean radius as its vehicle's drawn log
  (A 4.4 m r 0.20; X 3.28 m r 0.156 as drawn at 0.82), or another way that keeps the log one size from grapple to
  slot. "One log size per building" still holds (device and saw table log too; `tests/test_wood12b_art.gd` checks it).
- Release points (board fact `wood12.release`, seq 2554) stay: A (-1.0, 0.75, 2.45), X (-1.417, 0.915, 2.554).
- Keep WOOD12B_CLEAR, WOOD12B_MOTION, WOOD12B_FALL (never into a log or skid below), WOOD12B_ORDER (<= 0.5 %),
  WOOD12B_CHECK fail=0.

Owns: `tools/art/g12_wood_bld_models.gd`, `tools/art/g12_wood_buildings.gd`, `presentation/view/wood12_bld_view.gd`,
`content/g12/rules_g12_land.json` (unload pace / drop only), `assets/art/g12_wood_bld/`,
`docs/g12/contact/wood/game/buildings.png`, `buildings_sawing.png`, `docs/g12/close12/wood12b.md`, new test functions
in `tests/test_wood12b_art.gd` (add only). Read first: `.plan/s12/handoff/wood12b7.json`, `docs/g12/close12/wood12b.md`.
Regenerate: post `fact lock.assets_regen {"by":"<id>","what":"assets/art/g12_wood_bld","state":"locked"}`; iterate
with `--check-only`; then `"$G" --headless --path . -s tools/art/g12_wood_buildings.gd -- --contact=<abs>/docs/g12/contact/wood/game --order=<abs>/.plan/s12/tmp/fall12/order`
with run_in_background, log `.plan/s12/tmp/fall12/regen.log` (60-90 min), status every 4 min; then unlock. Tests:
`bash tests/run.sh --only=test_wood12,test_wood12b_art,test_art_unique12,test_land12`. Look once at the new fall rows of
`buildings_sawing.png` (crop and zoom with PIL, Read the PNG) and say what you saw. Update wood12b.md (drop the three
gaps from "Known gaps" if fixed).

## pass12: only the lane of a wood building lets vehicles through

The wood buildings (`a_timber_yard`, `b_sawmill`, `x_cutters_camp`, `content/g12/defs_g12_wood.json`) had
`"passable_for": ["vehicle"]` on the whole footprint, so any vehicle could drive through them. Fix:
- Only the lane (cells the timber vehicle drives through to its park spot) is passable for vehicles; the rest blocks
  everyone. If clean, the lane is passable only for the building's own side (the first agent chose own-team
  vehicle-only gates through `Movement.set_gate` with vonly, without changing movement.gd, and removed passable_for
  from the defs; check that work).
- Timber vehicles still drive in, park, unload and leave exactly as before (Human B's skidder waits out of the lane
  while its hitch lies there). Timber in 10 minutes per side must not drop (probe `.plan/s12/tmp/wood12pb/match_probe.gd`;
  baseline measured by the first agent: Human A 741; measure B and Shadow before/after too, before = numbers in
  `docs/g12/close12/wood12b.md`: B 702, Shadow 563).
- Test that an enemy tank and an own non-timber vehicle go around a wood building.
Owns: `sim/systems/timber12.gd`, `content/g12/defs_g12_wood.json`, pathing code you need (limit any shared pathing
edit to the passability rule), `tests/test_pass12.gd`, `docs/g12/close12/wood12s.md` ("drive through" bullet). Tests:
`bash tests/run.sh --only=test_wood12,test_land12,test_wood12u,test_wood12b_art,test_pass12` plus pathing tests you
touch. Final reply also: lane cells per building, timber before/after.

## ai12x: Shadow computer player's underground barracks

The Shadow computer player never found a site for `x_underground_barracks` on `river_crossing_s` ("no legal site
found", `sim/ai/ai_econ.gd`), then built almost nothing (`docs/g12/close12/wood12u.md` ~76-80, ~112). The first agent
found and fixed it in `ai_econ.next_build`, plus a second deadlock (`x_underground_factory` needs `x_weld_shop`, which
the AI only built after the factory). Its last numbers: river_crossing_s now builds tunnel 21 s, barracks 70 s (land
off) / 99 s (land on), weld shop, factory (land off 151 s). Left: run the five hashes (Human A v B and B v Machine;
they must not change; if they do, stop and post `need`), check land-on Shadow factory timing, check the same AI
on 2-3 other maps, a short match probe (units trained by 600 s, land on and off), tests, write-up.
Owns: `sim/ai/ai_econ.gd`, other `sim/ai/*` placement code (not `timber_ai12.gd`), `tests/test_ai12x.gd`,
new `docs/g12/close12/ai12x.md`, the barracks bullets in `docs/g12/close12/wood12u.md`. Tests:
`bash tests/run.sh --only=test_ai,test_ai12_ops,test_ai12_depth,test_ai12_strike,test_ai12x` plus Shadow/G10 AI tests
(`grep -l "shadow\|x_underground" tests/*.gd`). Shadow matches are allowed to change; say so.

## ed12y: Map Editor gaps

From `docs/g12/close12/ed12x.md` "Not done" (read it first):
1. Instant build must cover everything a player builds (walls, fieldworks, fortification lines, bridge layer, hangars,
   understrike digs, rail, minefields, cn facility upgrades: the first agent mapped these), for every player, only
   when the match cfg has `instant_build`. It had started on `fortify.gd` `_next_job` and `construction.gd`; check them.
2. Free placement must also apply to Live mode placing.
3. Remember the Test Play boxes (Instant build, Reveal map; in the "Play options" pop-up in
   `presentation/editor/editor_panels.gd`) between editor sessions, in the user settings the game already saves.
4. Reveal map stays human-only (computer players keep their fog so they play fair). Leave it; say so in the write-up.
Keep `tests/test_editor12x.gd` passing (the boxes stay CheckBox nodes named EdTestInstantBuild / EdTestRevealMap).
The editor must still fit: `"$G" --headless --path . -s tools/ui_fit_test.gd -- --fit-res=1280x720,1920x1080,2560x1440,3440x1440 --fit-scales=1,0.75,1.5 --fit-screens=editor`
prints `issues=0`.
Owns: `presentation/editor/*`, `sim/systems/construction.gd`, `sim/systems/fortify.gd`, the other build-step systems
for item 1 (not `farm12.gd`, `food12.gd`, `repair.gd`, `timber12.gd`, `sim/ai/*`), `presentation/menu/settings.gd` (only
for the boxes), `tests/test_ed12y.gd`, `docs/g12/close12/ed12x.md`. Tests: `bash tests/run.sh --only=test_editor12x,test_ed12y`
plus tests of each system you touch. Final reply also: the fit result line.

## sim12f: farm and bridge sim gaps (Land use on only)

1. A farm destroyed with workers inside sent no `FarmWorkerOut` event for the seated workers (`sim/systems/farm12.gd`;
   `docs/g12/close12/farm12s.md` "Still open"). Send it for each worker, same shape as the normal one.
2. The Human A computer player built its farms one after another until it had four (a new farm counted as short of
   food until its first harvest). Count food a farm will make so it builds the next farm only when still short.
3. Bridge repair cost salvage only (`sim/systems/repair.gd`); with land use on it should also cost timber with the same
   share rule buildings use. Land use off: exactly as before.
The first agent (sim12f, 38 calls) did all three code changes, the five hashes were equal on its first version, its
probe v2 gave 1 farm per seed (was 4), never hungry, surplus sold 1967-2332, and `tests/test_sim12f.gd` 6/6. It was
running the named tests when it died. Left: check the diff, rerun the five hashes on the final version, run
`bash tests/run.sh --only=test_farm12,test_food12,test_wood12,test_land12,test_eco_match12,test_sim12f` plus repair/bridge
tests (`grep -l repair tests/*.gd`), update the docs. Scratch: `.plan/s12/tmp/sim12f/`.
Owns: `sim/systems/farm12.gd`, `food12.gd`, `repair.gd`, `tests/test_sim12f.gd`, `docs/g12/close12/farm12s.md`,
`food12.md`, the bridge repair bullets in `wood12s.md` and `wood12u.md`.

## tint12: team colour on the timber vehicles' layers

The last vehicle regen printed `LAYERS ... mask_px=0` for the Harwarder and the Log Truck (Feller-Skidder 70175), so
their crane layers carry no team mask. Find out if that leaves team-painted pixels untinted in the game; fix only if so.
The first agent (tint12, 47 calls) measured with probes in `.plan/s12/tmp/tint12/` (probe*.gd, probeB/C logs): part C
found 0 true team pixels left untinted in the game for hw and lt (crane extra tint: hw 2 px, lt 0); it was rerunning
part C against an untagged true render (the tagged render added object outlines, which were the 8127 extra px; a
fresh untagged render equals the sheet column exactly). Left: finish that rerun; if it confirms no untinted team
pixels, change no art, write the numbers into `docs/g12/close12/wood12v.md` ("Not done, and known limits": replace the
team colour bullet with what was measured). If it finds untinted team pixels, fix the generator so layers carry the
mask like the feller-skidder's and regenerate (`fact lock.assets_regen` for `assets/art/g12_wood_units`, about 95 min,
status every 4 min, unlock after; ANIM12_CHECK ok=3 fail=0; `bash tests/run.sh --only=test_wood12v,test_wood12,test_art_unique12,test_wood12u`).
Owns: `tools/art/g12_wood_units.gd`, `tools/art/g12_wood_units_models.gd`, `presentation/view/wood12_anim.gd`, the w12
part of `presentation/view/batch_art.gd`, `assets/art/g12_wood_units/`, `.plan/s12/base/g12_wood_units/`,
`docs/g12/contact/wood/game/vehicles.png`, `docs/g12/close12/wood12v.md`, new tests in `tests/test_wood12v.gd` (add only).
