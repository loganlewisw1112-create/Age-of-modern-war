# G12 last open items (owner 2026-12-08: "Yes, fix them all")

The owner asked for every item in `docs/G12_LATER_SLICES.md` "Still not done" to be fixed. Six lanes. G12 only:
no G13 work.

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
  `... --cfgs=base --seeds=4,5 --fa=human_b --fb=machine --ticks=14000`, grep `hash=`. So a behaviour change goes
  behind the match option it belongs to (tactical_ai, land use, the G12 world options...). If a real fix cannot be
  done without changing a normal match, do not force it: post `need` with topic `owner.base_change`, the evidence and
  the smallest change, and carry on with the rest. The orchestrator asks the owner.
- Never change an existing test expectation. New tests go in the new test file your lane names.
- Edit only the files your lane owns; for anything else post `need` (file, what, why). `sim/world.gd`,
  `presentation/main.gd` and `presentation/view/entity_layer.gd` belong to the orchestrator.
- Art: the owner rejects designs drawn without looking at real references. Before you redraw or resize anything,
  look at real photos or drawings (web search) of what it shows, and name the references in your doc. Show only the
  new design in contact sheets, never old-versus-new. Units and buildings must fit each other in size.
- Docs: plain words, short sentences, no jargon. Each lane writes `docs/g12/close12/<lane>.md` (what changed, why,
  numbers before and after, check lines, what is still not right) and corrects the doc lines its fix makes wrong.
- If you are a successor: the earlier agent's work is on disk. Look at `git -C .. diff -- <your files>`,
  `git -C .. status --porcelain -- <your files>` and any handoff file before changing anything; keep what is right,
  finish what is not.
- Finish with `done <lane>` on the board. Final reply: what changed, check lines, test RESULT line, the five hashes,
  anything still not right.

## wave12: computer attack waves and mission parties
Read `docs/g12/close12/ai12.md` whole first (what was tried, the kept code, the probe, why `strike12.gd` was put back).
Goals, with `tactical_ai` on (the probe in ai12.md, same maps and seeds):
- at least two thirds of planned waves strike (now 10 of 19, 53%);
- with every option on, at least 29 waves launched (base 36; now 28);
- mission parties: more than half reach their target alive (now most die on the way in). Find out why they die
  (route, size, escort, timing, what they meet) from match evidence before changing anything.
Owns: the computer player's wave, tactics and mission files that ai12 changed (list them from ai12.md and git log),
except `sim/ai/ai_econ.gd`, `sim/ai/ai_stage.gd` and `manage_bridge` in `sim/ai/ai_tactics.gd` (econ12 / done).
New test file `tests/test_wave12.gd`. Doc `docs/g12/close12/wave12.md`.

## econ12: computer economy gaps
1. While the computer saves for its next stage it builds no units unless attacked (`docs/g12/close12/ai12.md`,
   G12_LATER_SLICES "Still not done"). It should keep a steady flow of units while it saves, and still reach its
   next stage in reasonable time. Measure both before and after.
2. The computer never builds the catalog units (`docs/g12/close12/bal12.md` "Catalog units": every side stays at
   stage 8 and its build lists name no catalog unit). Make it build them when it can, through the same stage and
   build-list rules it uses for every other unit (`content/g12/defs_g12_catalog.json`). Show them built and used in
   real matches.
3. Land use on, `river_crossing_s` seed 2: a side that is losing has no factory by 600 s (`docs/g12/close12/ai12x.md`).
   Find why and fix it.
4. Shadow selling salvage while it saves holds the shared salvage price at its floor for every side
   (`docs/g12/close12/ai12x.md`, `sim/systems/market.gd`). Change the selling so it gets the credits it needs without
   pinning the shared price: for example only sell while the price is at least a set share of its base, smaller
   batches, or a gap long enough for the price to come back. Measure credits gained and the price over a match.
Owns `sim/ai/ai_econ.gd`, `sim/ai/ai_stage.gd`, the computer's build-list content, new test file `tests/test_econ12.gd`,
doc `docs/g12/close12/econ12.md`. Keep each change behind the option it belongs to (see the hash rule).

## art12z: unit art leftovers
1. Ace numbers: in the front rows the rifle held across the chest hides about half of each digit
   (`docs/g12/close12/rbfix12.md` section 2, the measured table). Make every ace digit readable at 1x and hi-def in
   every frame (a place on the man the rifle never covers, for example the helmet or the shoulder, or a badge).
2. Track sag: shows only on the Seismic Crawler (`docs/g12/close12/parts12.md` section 6). Every tracked vehicle
   whose upper track run can be seen gets sag; for those whose skirts hide it, say so with the evidence.
3. Muzzle points: set by a general rule, not per gun (`parts12.md`). Take each gun's muzzle point from its model's
   barrel tip, for every unit that fires, so shots and flashes leave the real muzzle in every facing.
4. Crew frames: a few still touch a crate (`docs/g12/close12/crew12.md`: HMG 10, and the MG gunner's hand at the feed
   can). Bring both counts to 0 by the same clearance check crew12 used.
5. OWNER NOTE (2026-12-08, top priority in this lane): "hmg team shouldnt have an entire sandbag set up thats
   unrealistic and looks stupid moving around the map". Remove the sandbag emplacement from the HMG team. Research
   how a real heavy machine gun team moves and sets up (photos: M2 .50 cal team carrying gun, tripod and ammo cans;
   gun on its tripod in the open). Moving frames: the crew carries the gun, the tripod and the ammo, nothing else.
   Stopped or firing frames: the gun on its tripod, crew behind it, ammo can beside it; no sandbag wall, no crate
   stack. Check the other weapon crews (MG, AT, mortar, grenadier...) for the same fault, any fixed fieldwork that
   travels with a mobile team, and fix those the same way.
   OWNER NOTE 2 (2026-12-08): "someone needs to carry the ammo can not just a random ammo can moving around the
   battlefield next to each hmg team". Nothing may move by itself. While the team moves, every item (gun, tripod,
   each ammo can, spare barrel, tube, rounds, base plate) is in a man's hands or on his back, in every frame and
   every facing, and it is the same man who puts it down and picks it up. On the ground only while the team is
   stopped. Check this for every weapon crew, frame by frame, with a check in the generator (an item with no
   carrier in a moving frame fails) and a test. Item 4's crate-touch counts then apply to what is left.
Owns the unit art generators and their outputs for these items (`tools/art/...`, the matching `assets/art/...`), the
art data they read, new test file `tests/test_art12z.gd`, doc `docs/g12/close12/art12z.md`. Regenerate only what
changes; run the art checks the generators have.

## draw12z: drawing in the game
1. Turret, wreck and building sheets are still built on the main thread (`docs/g12/close12/view12.md`, sections 5
   and 8 moved unit sheets to worker threads). Move these the same way, so no sheet is built on the main thread, and a
   unit, turret, wreck or building never shows its stand-in for more than a few frames. Measure: sheets built on the
   main thread, worst frame time, stand-in time, on the view12 probe (400 units, hi-def on and off).
2. Barks (`docs/g12/FORGE_AND_XENOGENESIS.md` "Barks"): a bark appears where the unit was when it spoke and does not
   follow a moving unit. Make it follow the unit for its 4.5 s, and stay where the unit died if it dies.
Owns the view and sheet files view12 changed (list from view12.md), the bark drawing code, new test file
`tests/test_draw12z.gd`, doc `docs/g12/close12/draw12z.md`. `entity_layer.gd` is the orchestrator's: post `need`.

## world12z: scenario writer maps and animals
1. Scenario writer (`docs/g12/close12/scen12.md`): a Map Editor map brings only its land and player starts
   (`Scenario12.config` sets `scenario_rules` off). Bring the map's own units, buildings, resources, regions,
   triggers and win rules too, with a choice in the scenario screen to use them or not; the scenario's own forces and
   objectives go on top.
2. Animals change nothing in play (`docs/g12/FORGE_AND_XENOGENESIS.md`, ecology). Read the design and the owner's
   approved contracts in that doc and in `docs/g12/` first. If they say what animals should do in play, build that,
   behind the ecology option. If they name no effect, do not invent one: post `need` with topic `owner.design`, two or
   three short options, and carry on with item 1.
Owns the scenario writer files (`presentation/...scen...`, `sim/...scenario12...`), the world12 ecology files, new
test file `tests/test_world12z.gd`, doc `docs/g12/close12/world12z.md`.

## hunt12: animals feed the army (owner chose option A, 2026-12-08)
world12z item 2. Owner's choice: **hunting**. With both the ecology option and land use on, a side with an idle
foot unit in a region that has grazers or browsers takes a little food from them at each ecology step (30 s). The
animals taken are booked in the XENOGENESIS ledger as eaten by people, so the herd shrinks and can be hunted out;
shelling that kills animals therefore means less food later. Read `docs/g12/FORGE_AND_XENOGENESIS.md` (ecology,
ledger), `docs/g12/close12/food12.md` and `docs/g12/close12/world12z.md` first.
- Sides that do not eat (Machine) do not hunt. Food goes into the side's food stock (Food12).
- One hunt per region per step; when two sides have idle foot units there, split it in a fixed order (deterministic).
- First numbers: small beside a farm (a full region of animals should give well under one Field Farm). Put them in
  content, not code, and say in the doc they are first values for the owner.
- The player must be able to see it: a line in the ecology map (F8) or the food HUD tooltip saying food came from
  hunting, and the computer player needs no new code (it has idle foot units anyway).
- Off unless ecology and land use are both on: the five options-off hashes must not change.
Owns the world12 ecology files, new test file `tests/test_hunt12.gd`, doc `docs/g12/close12/hunt12.md`; correct the
"animals change nothing in play" lines in FORGE_AND_XENOGENESIS.md. For Food12 or HUD files post `need` if another
lane's agent is editing them (check `git -C .. status`); otherwise make the smallest change.

## small12z: buildings, helicopters, timber leftovers
1. Forward Repair and Patron Office (Shadow Coalition) are small beside the Recovery Truck and Patron CAS
   (`docs/g12/BUILDING_SIZES.md`). Size them to the vehicles they keep, by the same rule BUILDING_SIZES uses, with
   reference research first; redraw their art at the new size.
2. A helicopter that landed beside its pad stays there until its next flight (`docs/g12/close12/fix12.md`,
   `heli12.md`). When its pad (its home slot) is free, it moves onto it.
3. Timber lane: an own vehicle can clip the lane's mouth cell for a moment (`docs/g12/close12/wood12s.md`). Stop it:
   only the wood building's own timber vehicle uses the lane.
4. Log fall: a log's last roll can overlap the yard crane's next lift (`docs/g12/close12/wood12b.md`). Make the
   crane wait for the roll to end, or the roll end before the lift, with no log ever moving under the grapple.
Owns those two Shadow buildings' content and art, the helicopter landing code (`sim/systems/airfield.gd` and the
heli files fix12 and heli12 changed), `sim/systems/timber12.gd` lane code, `presentation/view/wood12_bld_view.gd` and
the wood art generators, new test file `tests/test_small12z.gd`, doc `docs/g12/close12/small12z.md`.

## artfix12

Fix what the art review (`rw12a`) proved in the art12z lane. Files: `tools/art/g12_rb_crew.gd`, `tools/art/anim12_check.gd` (test hooks only), `tools/art/g12_borer_models.gd`, the crew generators, `assets/art/g12_fit/` (regenerate), `tests/test_art12z.gd`, `docs/g12/close12/art12z.md`. Review pictures and probe: `.plan/s12/tmp/review/rw12a/`.

Owner rule (do not weaken): nothing moves by itself. In every moving frame every item of the crew is in a man's hands or on a man's back. No sandbags, crates or fieldworks.

1. Drag and carry frames (`_casualty`, about line 1645 of `g12_rb_crew.gd`): the gun, tripod, rocket tube, rocket pack and M79s vanish because `h.items = []` and `w.items = []`. Keep the casualty's back load and give the dragging or carrying man his load on his back. Applies to every weapon crew (HMG, MG, AT rocket, grenadiers, and the reduced-crew sheets).
2. Item conservation: no item is created or lost between frames of one crew size. `_dropped` for `barrel_can` must draw the barrel too (prone, die frames); the MG crew's second can and slung rifle the same. Remove the double tripod (`_on_back` then a second `_load`, about line 1631).
3. Make the generator check real: for each crew and crew size, every frame (moving and stopped) holds the same set of item kinds as the walk frame; in moving frames all of them are on men. Print a FAIL count like CREW_CARRY_FAIL. Add the test to `test_art12z.gd`; it must fail if fix 1 or 2 is reverted.
4. Tests that fail on revert: (a) the place-rule exemption: call `_rebuilt` on a shifted synthetic spec, no error for a listed id, error for an unlisted id; (b) track sag for the borer `_trk` and machine `_track` builders in a moving frame; (c) crew equipment-touch count (THRU_TOTAL 0, EQ_MIN); (d) ace digit whole at its plate, not gold pixels anywhere in the cell.
5. `assets/art/g12_fit/manifest.json`: fitting labels still say SANDBAG ARC, AMMUNITION CRATES, ROCKET CRATE, "planted standard and map table". Fix them at the generator so they describe what is drawn now.
6. `a_mb_badger`: the muzzle tip sits on hull because the roof gun barrel is not visible at 1x. Draw the barrel thick enough to show at 1x in all 8 facings and regenerate its muzzle row; if that cannot be done cleanly, say so under "Still not right" in the doc with the reason.
7. Regenerate the changed sheets, run `tools/art/anim12_check.gd` and `bash tests/run.sh --only=test_art12z,test_anim12,test_muzzle7` (and any other art test that reads these sheets), then make enlarged strips of the HMG, MG and AT crews for walk, crawl, drag, carry, prone at `.plan/s12/tmp/artfix12/` and look at them yourself.
8. Update `docs/g12/close12/art12z.md` plainly: what was wrong, what changed, numbers, what is still not right.

Do not touch sim code. The five options-off hashes cannot change from art; do not run them.

## Review fix lanes (wavefix12, econfix12, worldfix12, drawfix12)

Each lane fixes every finding in its review file and nothing else. Read the file first; it gives file, line, what is wrong, how it fails and a suggested fix. Check each finding yourself before changing code. Fix bugs and gaps; fix nits too unless the fix is risky. Every code fix gets a test that fails when the fix is reverted. Update the lane doc plainly (what was wrong, what changed, numbers measured, what is still not right). Do not edit `docs/G12_LATER_SLICES.md`; post a `need` with the exact wording instead. Run your lane's tests and the neighbouring tests that read the same code. The five options-off hashes must not change: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37 (sim lanes run them at the end; commands are in "Rules for every lane").

- **wavefix12**: `.plan/s12/tmp/review/findings_wave.json`. Files: `sim/ai/ops_ai12.gd`, `tests/test_wave12.gd`, `docs/g12/close12/wave12.md`. The escort hold leak is the priority. Give `_safe_point` a minimum distance. Test the known guns against the planned path if that is clean to do, else fix the comment and doc. Add the escort life-cycle tests. Restate the missions table honestly.
- **econfix12**: `.plan/s12/tmp/review/findings_econ.json`. Files: `content/g12/roles_g12_catalog.json`, `sim/ai/ai_stage.gd`, `sim/ai/ai_econ.gd`, `tests/test_econ12.gd`, `docs/g12/close12/econ12.md`. Owner decision 2026-12-08: "Tactical AI only" (flow and catalog units only with tactical_ai on; ordinary matches stay as they are). So: move the catalog list out of `faction_stage_roles` "10" so the research panel does not list it; gate the salvage price guard so an options-off Shadow match behaves exactly as before this round; add the option-gate test; pin each part of the seed-2 factory fix with its own test or drop the part; keep `fl.next` when a window closes; keep the stage-advance cost shut once research is done unless you measure that the advance is not delayed; find why Human A v Machine units-while-saving fell 52 to 40 and fix or state it. Write the owner decision into the doc.
- **worldfix12**: `.plan/s12/tmp/review/findings_world.json`. Files: `sim/systems/scenario12.gd`, `presentation/menu/scenario_writer12.gd`, `sim/systems/eco_match12.gd`, `tests/test_world12z.gd`, `tests/test_hunt12.gd`, `docs/g12/close12/world12z.md`, `docs/g12/close12/hunt12.md`. Scenario bug: with map rules on, the scenario's own objectives decide the result; when the map's win rule fires first it is recorded in the scenario result with a reason (won or lost) and shown; test both orders. Cap the hunting mop-up within the take. Add the three hunting tests. Shared tag: list it in validate(). Minefields not counted as units.
- **drawfix12**: `.plan/s12/tmp/review/findings_draw.json`. Files: `presentation/view/batch_art.gd`, `presentation/view/entity_layer.gd` (only to move the airfield strip, decor, POI and LOD-icon decodes off the main thread if that is clean; else list them under "Still not right"), `tests/test_draw12z.gd`, `docs/g12/close12/draw12z.md`. Add the five worker-path tests. Fix the rotated build-stage prefetch. Correct the stand-in wording. Presentation only: do not run the hashes.
- **smallfix12**: `.plan/s12/tmp/review/findings_small.json`. Files: `sim/systems/timber12.gd`, `sim/systems/air.gd`, `tests/test_small12z.gd`, `docs/g12/close12/small12z.md`, `docs/g12/close12/wood12s.md`. Lane: with no driver the lane opens only while the vehicle is moving; add the fresh-yard test with own tanks passing (0 ticks inside the building) and a tank ordered onto the mouth cell. Aircraft: a player land_at, move or attack order clears `pad12`; a craft that gave up on low fuel or landed beside its pad gets refuelled there (or may hop when the hop ends on its own pad) so it never sits beside a free pad for good; test both. Check the two-craft race for one pad with a probe. Doc: name the two factions the device test covers; measure timber per 10 minutes for the three wood buildings before (git stash is forbidden: load the HEAD copy of the changed files in a probe, as earlier lanes did) and after, and record both. Sim lane: run the five hashes at the end.

## Last three (drawmain12, vtolfix12, timberfix12)

Owner 2026-12-08: fix these three items from "Still not done". The tree is committed at `02b2ffc2`; everything you change is on top of it. Each code fix gets a test that fails when the fix is reverted. Check the cause yourself before changing code and write measured numbers, before and after, in the lane doc. Do not edit `docs/G12_LATER_SLICES.md`; post a `need` with the exact wording for it. Run your lane's tests and the neighbouring tests that read the same code. The five options-off hashes must not change: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37.

- **drawmain12**: map decor, POIs and the stand-in (LOD) icons are still decoded on the main thread when first needed, so a unit can show its stand-in icon for about 0.4 to 1.1 s when many unit types appear at once. Move these decodes to the worker path that already exists for unit and building sheets (see `docs/g12/close12/draw12z.md`, "Still not right", and `_sh_prefetch_bld` / `art._img`). Then cut the stand-in time: prefetch the sheets of every unit type a match can produce (both sides' rosters) at match start or as soon as production is queued, so a unit that appears already has its sheet. Measure the longest main-thread decode and the stand-in time with the existing probe (`tools/perf/view12_army_probe.gd` or the one the draw12z doc names) before and after. Files: `presentation/view/batch_art.gd`, `presentation/view/entity_layer.gd`, other `presentation/view/` files only if the decode lives there, `tests/test_draw12z.gd`, `docs/g12/close12/draw12z.md`. Presentation only: do not run the hashes, but nothing under `sim/` may change.
- **vtolfix12**: the QRF VTOL's muzzle tip is 3 to 5 px off the drawn gun in two facings (see `docs/g12/close12/art12z.md`). Find which two facings and why (model point, projection, mirrored frame, or a hand-set row), fix it at the source so the generator writes the right point, regenerate only what is needed (`assets/art/muzzle7.json` / `muzzle12_model.json`; keep a backup copy under `.plan/s12/tmp/vtolfix12/`), and add a test that the muzzle point lies within 1 px of the gun tip in all 8 facings. Check the other units that share the same path for the same error and fix them if the cause is shared. Show only the new result: write a strip of the 8 facings with the muzzle point marked to `.plan/s12/tmp/vtolfix12/`. Files: `tools/art/muzzle7.gd`, `tools/art/muzzle7_gen.gd`, `tools/art/muzzle12.gd`, `tools/art/muzzle12_gen.gd`, the VTOL's model file, `tests/test_art12z.gd`, `docs/g12/close12/art12z.md`. No sim change.
- **timberfix12**: Human A gathers 20 less timber per 10 minutes after the lane change (705 before, 685 after; Human B 597 and 597; Shadow 492 to 557). The cause was not traced. Trace it: log the Human A harwarder's cycle (drive out, cut, load, drive home, wait at porch, lane opens, drive in, unload) tick by tick before (HEAD~1 copy of `sim/systems/timber12.gd` loaded in a probe; `git stash`, `restore` and `reset` are forbidden) and after, and find where the time goes. Fix it without reopening the lane to other vehicles (owner decision: the lane stays shut while its vehicle is parked or away). The goal is Human A back to at least 705 with Human B and Shadow no lower than now. If the loss cannot be removed, say exactly why with the numbers. Files: `sim/systems/timber12.gd`, `tests/test_small12z.gd`, `docs/g12/close12/small12z.md`, `docs/g12/close12/wood12s.md`. Do not change `tests/test_pass12.gd` (owner-approved expectation). Sim lane: run the five hashes at the end.

## Last three, review fixes (drawmain12 again)

- **drawmain12** (successor work): fix every finding in `.plan/s12/tmp/review/findings_draw3.json`. The bug first: with the far-zoom reuse early return in `_refresh`, a paused match (or the editor) at far zoom never lands the worker reads and never builds the decor; the reviewer's probe is `.plan/s12/tmp/review/rv3d/pausefar.gd`. Land reads and rebuild decor before that early return (or skip the reuse while reads are pending), and add a behaviour test for it. Replace the two source-text tests with behaviour tests, pin the decor-after-buildings priority, clear `_decor_files` when the map changes. Prefetch units from the other spawn paths too if that is clean (CN facility queue, drone bays, the Machine, Hive and Patron systems, reinforcements); else list them plainly under "Still not right". Give measured ranges, not best single values. Same files as the drawmain12 bullet above, plus `presentation/view/lod_icons.gd`. Post a `need` with corrected wording for `docs/G12_LATER_SLICES.md`.

## vtolfix12, second pass (owner 2026-12-08: "Yes, draw it")

- **vtolfix12**: the owner approved drawing the QRF VTOL's door gun in every frame (board fact `owner.authority`). Set `DOOR_GUN12 := true` in `tools/art/g12_roster_models_veh.gd`, regenerate only the VTOL's sheets in `assets/art/g12_roster` (use the generator's `--only=` switch if it has one; if it has none, regenerate the group and check with the manifest that only the VTOL's files changed, and say so), then re-run `tools/art/muzzle7_gen.gd` (and `muzzle12_gen.gd` if its input changed). Back up the JSON tables first under `.plan/s12/tmp/vtolfix12/backup2/`. Then fix every finding in `.plan/s12/tmp/review/findings_vtol3.json`: the shipped muzzle point must be within 1 px of the gun tip, as the frames shown when it shoots draw it (fire12 columns of the live sheet), in all 8 facings, rows 2 and 4 included; the test must check the shipped table against the shipped sheet; add a test that calls the measuring code (`measure_unit` / `model_tips`) so reverting `muzzle7.gd` fails without regenerating the JSON; drop the now-unneeded hull fallback if the door gun makes it dead code. Update `tests/art_unique12_known.json` or any picture-hash list only if the generator's own tooling does that; if an existing test expectation must change because the approved picture changed, post a `need` naming the test and line instead of editing it. Write one strip of the 8 facings as shipped, muzzle point marked, to `.plan/s12/tmp/vtolfix12/vtol_shipped.png` (one row, no comparison). Correct `docs/g12/close12/art12z.md`. Files: `tools/art/g12_roster_models_veh.gd`, `assets/art/g12_roster/` (VTOL files and manifest), `tools/art/muzzle7.gd`, `tools/art/muzzle7_gen.gd`, `assets/art/muzzle7.json`, `assets/art/muzzle12_model.json`, `tests/test_art12z.gd`, `docs/g12/close12/art12z.md`. Run `test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_crew71` at the end. No sim change. Post a `need` with the exact wording for `docs/G12_LATER_SLICES.md`.
