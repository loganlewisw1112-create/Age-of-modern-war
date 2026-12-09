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

## vtolrope12 (owner 2026-12-08)

Owner, looking at the QRF Insert VTOL (`a_cg_qrf_vtol`): "what is that black string or something hanging down? is that for repelling? make sure thats not baked into the base art for it - animation is key to make this feel realistic for real deployments".

What is there now: `vtol()` in `tools/art/g12_roster_models_veh.gd` draws, in every frame, a fast-rope hanging from a rope bar, three troops standing in an open side door, and the slid-back door leaf. The unit is a transport (`capacity: 6`, `aircraft: heli`); troops leave through the transport and mobility unload code (`sim/systems/transport.gd`, `sim/systems/mobility.gd`: `begin_unload`, `unload_ticks`).

Do this:
- Research first (web search, real photos and video stills; name them in the doc): how troops fast-rope from a tiltrotor or helicopter (V-22, V-280, UH-60, MH-47 FRIES bar): the bar swings out, the rope is kicked out and hits the ground, men go down one after another about a body length apart, the rope is released or pulled in, the aircraft leaves. Also what the aircraft looks like in transit (doors, nobody standing in the door, no rope).
- Base pictures (idle, move, fire, landed, parked, idle12, move12, fire12, reload12 and the spin layers): no rope, no rope bar swung out, no troops standing in the doorway. Door shut in transit unless your references say otherwise; the door gun the owner approved stays, drawn so it makes sense with the door (gunner's window or the forward part of the door). The muzzle point must stay within 1 px of the gun in all 8 facings (tests in `tests/test_art12z.gd` must still pass; regenerate `assets/art/muzzle7.json` if the sheet changes, VTOL row only).
- A deployment animation, drawn from the model as its own frames (pose keys, like fire12): door slides open, bar swings out, rope drops and straightens, troops slide down it one at a time (the rope carries a man in some frames, the count of men shown going down follows the number unloaded where that is clean), rope released or reeled in, door closes. On the ground (landed) troops step out of the open door and no rope is used. Rotor wash on the rope: it sways, it does not hang like a rod.
- In the game: the animation plays while the VTOL is really unloading in the air (find the unload state the view can read; the transport or mobility unload timer), and troops appear on the ground at the foot of the rope, not under the fuselage centre, if that can be done in the view without changing the sim. Presentation and art only. If the sim must change to make it right (for example an unload time long enough for the rope), do not change it: post a `need` with topic `owner.base_change`, the evidence and the smallest change, and make the animation fit the time there is. The five options-off hashes must not change (run them at the end if you touched anything under `sim/`; nothing under `sim/` should be touched).
- Check the other aircraft in the same model file for the same fault (a deployment prop baked into every frame: the Medevac Hook's litter on its hoist cable, the Watch Rotor) and list what you find in the doc with a picture; fix only the VTOL, and say plainly what the others show.
- Tests in a new file `tests/test_vtolrope12.gd`: no rope and no doorway troops in any base frame (compare a render with the rope forced on against the shipped sheet, or count rope-coloured pixels below the hull); the deploy frames exist and the rope reaches the ground in the hold frames; the view picks the deploy frames only while unloading in the air; muzzle within 1 px still holds. Each test must fail when its fix is reverted.
- Regenerate only the VTOL (`g12_roster.gd -- --only=a_cg_qrf_vtol --hd_only=a_cg_qrf_vtol`); check with file hashes that only the VTOL's files and manifest rows changed. Back up tables under `.plan/s12/tmp/vtolrope12/backup/`.
- Pictures for the owner, new design only, no old-versus-new: `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (idle, 8 facings, whole aircraft in frame) and `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (the deployment frames in order, one facing, plus one frame for each of the other facings).
- Doc: `docs/g12/close12/vtolrope12.md`. Post a `need` with the exact wording for `docs/G12_LATER_SLICES.md`.

Files: `tools/art/g12_roster_models_veh.gd`, `tools/art/g12_roster.gd` (only what the new frames need), `assets/art/g12_roster/` (VTOL files, manifest), `assets/art/muzzle7.json`, the view file that picks aircraft frames (find it; `presentation/view/veh_anim61.gd` or the air view; `presentation/view/entity_layer.gd` only if the frame pick lives there), `tests/test_vtolrope12.gd`, `docs/g12/close12/vtolrope12.md`. Run at the end: `test_vtolrope12,test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_draw12z,test_air12_close,test_heli12` plus any test file that reads the transport unload.

## vtolrope12, review fixes

Fix every finding in `.plan/s12/tmp/review/findings_rope.json` that does not need the sim or content to change (the `cargo_slots` and hover-rope rule are with the owner; do not touch `sim/` or `content/`):
- View (`presentation/view/veh_anim61.gd`): never show the bar or rope while the craft is moving; start the rig clock only once it holds still in the air; no one-frame flicker to a base frame between stowing and the landed step-out; when the craft lands instead, no rope at all.
- Add a test that drives the `entity_layer.gd` hook (a snapshot of a VTOL with cargo and the unload flag picks a deploy12 column; flags off, in transit, landed-no-unload pick base columns) and fails when the hook is deleted.
- Men on the rope must read as soldiers at game scale: legs gripping the rope, arms up on it, helmet, pack, a body lean; about a body length between two men in every facing (look at your fast-rope references again). The rope must bend: a mid-rope curve that differs between the hold frames, and the foot lying on the ground. Regenerate only the VTOL and look at the 2x sheet yourself in at least 3 facings before you finish.
- Dropped troops and the rope: in the view only, if it is clean, keep a just-dropped soldier hidden until his slide ends and show him first at the rope foot; if that is not clean inside your files, say so under "Still not right".
- Correct the doc: the craft lands whenever the spot is landable and hovers only over unlandable ground with all-airdrop cargo.
- Replace the owner pictures: `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (unchanged design, keep) and a new `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` at 3x zoom, one facing per row for 3 facings, frames in order, big enough to see the men.
Same files as the vtolrope12 section. Run the same test list at the end.

## vtolsim12 (owner 2026-12-08: "Yes, do both")

The owner approved two game changes for the QRF Insert VTOL (`a_cg_qrf_vtol`), board fact `owner.authority`:
1. It is a real 6-seat carrier. Its definition in `content/g10/defs_g10_counterghost.json` has `"capacity": 6` but the game reads `cargo_slots` (`sim/systems/transport.gd`). Add `"cargo_slots": 6` (keep `capacity`). Check what else a carrier aircraft needs to load infantry (cargo kinds, load orders, the HUD load and unload buttons) by comparing with an air carrier that already works, and give the VTOL the same.
2. It always fast-ropes from a hover. Add a definition flag (for example `"fast_rope": true`) on this unit only. A carrier with that flag, ordered to unload, flies to the drop point, holds still in the air (it does not land to unload, whatever the ground and whatever the passengers' `airdrop_ok`), waits a short rig time (door, bar, rope: about 2 s), then puts its passengers on the ground one at a time, about 0.6 s apart, each at the foot of the rope: a point beside the craft on its door side (the model's rope bar is on the craft's left, +y in model space, about 1.5 m out; turn it with the craft's facing), then each soldier walks a couple of tiles clear so the next has room. After the last one a short stow time, then the craft is free. A move order during the drop stops it: the men still aboard stay aboard. If the drop point is not walkable (water, cliff, building), the unload is refused with a plain reason, as other unload errors are. The craft can still land and load on the ground as other carriers do; when it unloads while already landed, the troops step out at once as today.
Make the state the view needs readable from the render snapshot (`sim/render_snap.gd`): unloading in the air, how many are still aboard, and the rope phase (rigging, dropping, stowing) or the tick each began, so the picture can follow the sim exactly. Another agent is changing the view (`presentation/view/veh_anim61.gd`, `presentation/view/entity_layer.gd`) and the VTOL art at the same time: do not touch those files or anything under `assets/` or `tools/art/`; write what the view should read (field names, values, timing in ticks) into your doc and a `need` with topic `view.vtol_rope`.
Rules: the change applies only to units with the new flag, so every other carrier behaves exactly as before. Saved and hashed like other transport state; save and load in the middle of a drop gives the same result. The five options-off hashes must not change (run them at the end). If they do change, stop and post `need owner.base_change` with the evidence. The computer player does not need to use the VTOL as a carrier in this lane; say so in the doc.
Tests, new file `tests/test_vtolsim12.gd`: the VTOL loads 6 and refuses a 7th; ordered to unload it holds in the air and never lands; the first man reaches the ground after the rig time and the rest follow one at a time at the stated spacing; each appears at the rope foot on the door side for at least 3 facings; a move order mid-drop keeps the rest aboard; unwalkable drop point is refused; landed unload is immediate; another air carrier without the flag behaves as before (same ticks, same positions as on HEAD); save and load mid-drop. Each test must fail when its part is reverted.
Files: `content/g10/defs_g10_counterghost.json` (this unit only), `sim/systems/transport.gd`, `sim/systems/air.gd` and `sim/systems/mobility.gd` only where the unload path needs it, `sim/render_snap.gd`, `tests/test_vtolsim12.gd`, `docs/g12/close12/vtolsim12.md`. Existing test expectations are not to be changed; if one must change because the unit now carries troops, post a `need` naming the test and line. Run at the end: `test_vtolsim12,test_transport,test_air_transport,test_g10_content,test_air12_close,test_heli12,test_vtolrope12` plus any test file that reads the transport or render-snapshot code you touched, then the five hashes.

## vtoljoin12: the picture follows the real drop

Two lanes are done and uncommitted on top of 181af109: `vtolrope12` (art and view; docs/g12/close12/vtolrope12.md; second review `.plan/s12/tmp/review/findings_rope2.json`) and `vtolsim12` (the QRF VTOL is a 6-seat carrier that fast-ropes from a hover; docs/g12/close12/vtolsim12.md holds the snapshot field table; board `need view.vtol_rope`). Join them and fix what the reviews left. You own all the files of both lanes for this pass, plus `presentation/view/entity_layer.gd`.
1. The view reads the sim. `VehAnim61.deploy12_col` (or its caller) takes its phase and timing from `snap.g7u[id].rope12` (rig, drop, stow; ticks), not from its own clock, so door, bar, rope, each man's slide and the stow happen exactly when the sim does them. Each man's slide ENDS on the tick the sim puts him on the ground; that means the slide of the next man to drop starts before his drop tick (the sim knows the schedule: `t0`, `gap`, `q`). If the snapshot lacks something for this, add it in `sim/render_snap.gd` / `sim/systems/transport.gd` without changing the timing rules. Keep the view's fallback for a landed step-out. Fix the second review's nit: a one-tick moving blip during the hover must not cancel the rig or show a base frame.
2. A soldier is never drawn twice. He is drawn on the rope until his drop tick and on the ground from that tick, at the rope foot, then walks clear. If the sim already puts him at the foot on that tick, nothing needs hiding; check it and prove it with a test.
3. A rope on each side. Real helicopters (UH-60) fast-rope from both side doors at once; look at references before drawing. The model gets a door, bar and rope on the right side too, so in every one of the 8 facings at least one rope and its men are in view. The sim alternates sides: man 1 left, man 2 right, and so on (`Transport.rope_foot` takes the side; the snapshot says which side each queued man uses), each walking clear on his own side. The stepped-clear man must not merge with the man on the rope in any facing (second review, row 0): draw only men who are on the rope; the men on the ground are the real units. The base frames stay as they are except that the right side also has a shut door (no rope, no troops in any base frame; the tests for that must still pass and must now cover both sides).
4. Rope foot distance: the men should land beside the craft, not under its hull. Put each rope foot about 2.5 m out from the centre line on its side in the model and use the same number in the sim. If the hover picture allows it cleanly, lift the craft a little higher during the drop so more rope shows; if not, say so.
5. Regenerate only the VTOL; check by file hash that only its files and manifest rows changed; re-run `muzzle7_gen.gd` (table must change in the VTOL row only, or not at all); muzzle within 1 px in all 8 facings still holds.
6. Tests: extend `tests/test_vtolrope12.gd` and `tests/test_vtolsim12.gd` (these are this round's files, so their expectations may change where the design changed; say which). New: a headless end-to-end test that loads 6 men into a VTOL, orders the unload, and at every tick checks the frame the view picks against the sim phase, that no man is both on the rope and on the ground, that men alternate sides and stand at the foot on their drop tick. Each test must fail when its part is reverted. Every other carrier behaves as on HEAD (keep the gunship comparison). The five options-off hashes must not change; run them at the end.
7. Pictures for the owner, new design only: `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (idle, 8 facings) and `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (3x zoom, the drop in order for 4 facings chosen so both door sides are seen). Look at them yourself.
8. Docs: bring `docs/g12/close12/vtolrope12.md` and `vtolsim12.md` in line with what is true now; correct `docs/g12/anim12/roster.md` line 64 and `docs/g12/ROSTER_DESIGN_REFERENCES.md` line 46, which still describe a rope in the base art (allowed for this lane). Post one `need` with the exact wording for `docs/G12_LATER_SLICES.md` (done line and what is still not right, including the Medevac Hook's baked hoist cable and litter).
Run at the end: `test_vtolrope12,test_vtolsim12,test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_draw12z,test_air12_close,test_heli12,test_transport,test_air_transport,test_g10_content,test_anim61,test_animb61,test_motion12,test_view12_close,test_view5,test_view6,test_hot_state,test_thread,test_vtol8,test_mobility`, then the five hashes.

## vtoljoin12, review fixes

Fix every finding in `.plan/s12/tmp/review/findings_join1.json` (picture) and `findings_join2.json` (sim). Same files as vtoljoin12. In short:
- Far rope hidden in 4 of 8 facings (sheet rows 0, 2, 3, 7) and its men land under the hull on screen. Move both rope feet far enough out (and along the nose if needed), the same number in the model and in `Transport.rope_foot`, so that in every facing each man's landing point is clear of the drawn hull; add a test that checks, per facing, that each sim rope foot projects outside the hull's opaque pixels of the hover frame and counts each rope's pixels. If a rope still cannot be seen in a facing, say exactly which rows in the doc.
- Landed step-out never plays (the sim unloads a landed craft in one tick). Start it from the cargo count falling while landed, never drawing a man whose unit is already on the ground (so: doors open, then shut, no men in the door), or remove the fallback frames and the test; pick the one that is true to what the player sees, and correct the doc.
- In rows 1 and 5 the man at the rope's bottom is 5 to 7 px from the sim rope foot, so he jumps on landing: hold the sway at zero at the foot in the slide frames; test the last slide frame's feet against the projected rope foot per facing (2 px or less).
- Sim test gap: save and load during the stow (after the last man is down) must give the same final hash and `rope12` must end on the same tick; the test must fail without the `_cache` clause.
- An unload ordered during the stow: put the phase back to drop with the next man one gap later (no second 40-tick rig); test it; nobody lost or duplicated.
- After a move order mid-drop the doors must not show half open while the craft flies: use the shut-door base frame when moving.
- Docs: correct the stale lines the picture review names in `docs/g12/close12/vtolrope12.md`; note that the door gun is hidden under the wing in rows 3 and 7.
Regenerate only the VTOL if the model changed (hash check; muzzle table VTOL row only). Refresh `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (3x, 4 facings, both door sides) and look at it. Run the vtoljoin12 test list and the five hashes at the end. Post a `need` with final wording for `docs/G12_LATER_SLICES.md` that replaces seq 3395.

## hookhoist12 (owner 2026-12-09: "fix the medevac hook the same way")

The Medevac Hook (`a_cg_medevac_hook`, model `hook()` in `tools/art/g12_roster_models_veh.gd`) draws, in every frame, an open cabin door, the rescue hoist with its cable paid out and an orange litter hanging and swinging under it. The owner had the same fault fixed on the QRF VTOL (read `## vtolrope12`, `## vtolsim12`, `## vtoljoin12: the picture follows the real drop` and `## vtoljoin12, review fixes` in this file, and `docs/g12/close12/vtolrope12.md`, `vtolsim12.md`: that is the pattern, and its review findings are the mistakes not to repeat). Owner words for the VTOL: "make sure thats not baked into the base art for it - animation is key to make this feel realistic for real deployments".

Do this, in this order, posting a status that names each point as you finish it:
1. Find what the Hook really does in the game. Its definition has `"medevac": true`. `sim/systems/hospital71.gd` has a real medevac lift: a fleet helicopter (`hosp71_fleet` "heli") flies out, loads a casualty and flies back. Find out whether the Hook takes part in any of it or whether its flag is read by nothing (the VTOL's `capacity` was read by nothing). Write down exactly what a player can do with a Hook today.
2. Research first (web search, real photos and video stills, at most 6 fetches; name them in the doc): HH-60M / UH-60 medevac hoist rescue. The hoist arm sits above the cabin door; the door is open only for the hoist; the cable goes down with a litter (or a medic on a jungle penetrator), the casualty is strapped in, the litter is winched up, turned into the cabin, the door shuts. In transit: door shut, hoist arm stowed against the fuselage, no cable, no litter.
3. Base pictures (every base column, all 8 facings, spin layers, wreck, icon): no cable, no litter, door shut, hoist arm stowed. Tests must prove it by counting pixels, as `tests/test_vtolrope12.gd` does.
4. A hoist animation as its own frames drawn from the model (pose keys, like the VTOL's `deploy12`): door slides open, arm swings out, empty litter goes down on the cable (the cable sways in the rotor wash and is not a rod; its length follows the hover height), litter on the ground, a casualty in the litter, litter winched up with a slow spin, pulled into the cabin, arm stowed, door shut. Nothing cut off at the cell edge; no jump between the base frame and the first hoist frame. The casualty on the litter is drawn only while the real soldier is off the ground (never drawn twice).
5. In the game the hoist plays only while a Hook is really picking a casualty up from a hover, and the picture reads its phase and ticks from the render snapshot (`sim/render_snap.gd`), with no clock of its own, so it follows the sim tick for tick; never while it moves, lands or is parked; a one-tick moving blip does not flicker.
6. The sim side, approved by the owner for this unit only (board fact `owner.authority`): if the Hook does not take part in medevac today, make it a real medevac helicopter in the simplest way that fits the existing code: a side that owns a Hook gets real lifts from `hosp_medevac` the way a fleet heli gives them, and a Hook picks the casualty up by hoist from a hover (it does not land): arrive over him, hold still, lower (about 3 s), strap in (about 2 s), winch up (about 3 s), stow (about 1 s), fly him to the hospital pad. If the Hook already takes part, change only the pickup to a hover hoist with those phases. State is plain data, saved and hashed; save and load at any phase gives the same result. A Hook shot down mid-lift follows the existing rule for a lost lift. A move order from the player cancels the pickup cleanly (the casualty is put back or never left the ground; nobody lost or duplicated). Every other unit and the abstract lift behave exactly as on HEAD (compare tick for tick against a HEAD copy of the file, as the VTOL lane did). The five options-off hashes must not change (run them). If they change, stop and post `need owner.base_change` with the evidence. The computer player needs no new behaviour.
7. Regenerate only the Hook (`g12_roster.gd -- --only=a_cg_medevac_hook --hd_only=a_cg_medevac_hook`); check by file hash that only its files and manifest rows changed; `muzzle7.json` must not change (the Hook is unarmed).
8. Tests in new files `tests/test_hookhoist12.gd` (art and view) and `tests/test_hooksim12.gd` (sim), with an end-to-end headless test that books a lift and checks at every tick the frame the view picks against the sim phase and that the casualty is never both on the litter and on the ground. Each test must fail when its part is reverted. No committed test expectation may be edited; if one must change, post a `need` naming test and line.
9. Pictures for the owner, new design only, no old-versus-new: `.plan/s12/tmp/hookhoist12/hook_base_8.png` (idle, 8 facings, whole aircraft in frame) and `.plan/s12/tmp/hookhoist12/hook_hoist_strip.png` (3x zoom, the hoist in order, 4 facings chosen so the door side and the far side are both seen). Look at them yourself.
10. Docs: `docs/g12/close12/hookhoist12.md` (what was wrong, what changed, references, timings, the snapshot fields, check lines, what is still not right, said plainly); correct any doc line that still describes the litter in the base art (`docs/g12/anim12/roster.md`, `docs/g12/ROSTER_DESIGN_REFERENCES.md`). Post a `need` with the exact wording for `docs/G12_LATER_SLICES.md`.
Files: `tools/art/g12_roster_models_veh.gd` (the `hook()` function and helpers it needs; do not change `vtol()`), `tools/art/g12_roster.gd`, `assets/art/g12_roster/` (Hook files and manifest), `presentation/view/veh_anim61.gd`, `presentation/view/entity_layer.gd`, `sim/systems/hospital71.gd`, `sim/render_snap.gd`, `content/g10/defs_g10_counterghost.json` (this unit only), the two new test files, the docs named. The VTOL work in the same files is finished and uncommitted: do not undo it, and run its tests too.
Run at the end: `test_hookhoist12,test_hooksim12,test_vtolrope12,test_vtolsim12,test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_draw12z,test_air12_close,test_heli12,test_g10_content,test_anim61,test_animb61,test_motion12,test_view12_close,test_view5,test_view6,test_hot_state,test_thread` plus every test file that reads `hospital71.gd` (grep for it), then the five hashes.

## hookpic12: picture fixes after the picture review

Owner (2026-12-09): "hurry up get it all done for me already". Work fast; no research; no new scope.

The picture reviewer's findings are in `.plan/s12/tmp/review/findings_rv6p.json` (P1 to P4), its probe and pictures in `.plan/s12/tmp/review/rv6p/`. Fix them:

1. P1 double rotor: in the Hook's hoist frames and the VTOL's deploy12 frames the spin layer (rotor disc) is drawn about 15 px below the body's hub, so two discs show. First find out what the real game draws (drive `entity_layer.gd` headless, do not trust the reviewer's composite), then make one rotor disc, on the hub, in every hoist and deploy frame, all 8 facings, for both units.
2. P2 jump: when a hoist ends early (cancel in lower, strap, up or stow; Hook destroyed) the picture must not jump: sink back to the base height over a few ticks, the same way the normal end does. Check the VTOL rope drop cancel path for the same jump and fix it the same way if it has it.
3. P3 cable: the hoist cable must read as a thin cable with a slight sway at game scale, not a thick straight black rod. Only the Hook's hoist frames change.
4. P4: finish the 8-facing probe (frame picked against the sim phase at every tick, all 8 directions) and write in the doc, honestly, what a player sees in each facing.
5. Each code fix gets a test that fails when it is reverted (`tests/test_hookhoist12.gd`, `tests/test_vtolrope12.gd`). Regenerate only the Hook's art (and the VTOL's only if point 1 needs it); every other unit's files must stay byte-identical (hash before and after). `muzzle7.json` must not change.
6. Refresh the two owner pictures (`.plan/s12/tmp/hookhoist12/hook_base_8.png`, `hook_hoist_strip.png`) and, if the VTOL's art changed, `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png`; look at them yourself.
7. Run `bash tests/run.sh --only=test_hookhoist12,test_vtolrope12,test_vtolsim12,test_art12z,test_draw12z` and the five options-off hashes at the end; correct `docs/g12/close12/hookhoist12.md`; post a `need` with any change to the "still not right" wording.

Files you own: `presentation/view/entity_layer.gd`, `presentation/view/veh_anim61.gd`, `tools/art/g12_roster_models_veh.gd`, `tools/art/g12_roster.gd`, the Hook's and VTOL's files under `assets/art/g12_roster/`, `tests/test_hookhoist12.gd`, `tests/test_vtolrope12.gd`, the lane doc. Another agent is fixing the sim side at the same time: do NOT edit `sim/`, `content/`, `tests/test_hooksim12.gd` or `tests/test_vtolsim12.gd`; if a fix needs a sim change, post a `need` instead. Run at most one Godot at a time and never kill a Godot you did not start.
