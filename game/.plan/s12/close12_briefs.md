# CLOSE12 lane briefs (orchestrator copy; successors get the same brief plus the handoff file)

## Common header
Lane `<id>`, G12 close-out. MAX_TOKENS 800000, MAX_TOOL_CALLS 170. Web: at most <s> searches and <f> page fetches.
Work in `C:\Users\logan\Downloads\Age of Modern War\G11.1_Dev\g11_baseline\game` (Git Bash:
`cd "/c/Users/logan/Downloads/Age of Modern War/G11.1_Dev/g11_baseline/game"`).
First read `.plan/s12/AGENT_RULES.md` in full; its close-out section overrides older wave rules where they differ.
Board: `bash .plan/s12/b.sh post <id> orch <type> <topic> '<json>'` (sets AGENT_BOARD to `.plan/s12/board.jsonl`).
No git writes. No GENESIS, skill or follow-up offers. Plain words in everything you write.
Final message: what changed (files), the check and test lines you got, what is not done and why.

## Lanes
- crew12: weapon crews (rebuilt figures)
- rbfix12: rebuilt units other than crews
- parts12: small parts on roster, catalog, Machine and borer units; still rotor blades
- view12: runtime drawing fixes, hi-def setting, load stall, large-army level of detail
- ai12: computer player uses soldier depth and missions; tactical AI plans attacks, flanks, cover
- scen12: screen for writing a scenario by hand
- bld12 (queued): Seismic Bay door, Shade Dart Pad, Human B airfields
- depth12 (after view12 and ai12): markers and badges, courses hold soldiers, vehicle upgrades and crews, roll of honour
- world12 (after ai12): Forge language in matches, ecology in matches, timber resource, forager animation
- bal12 (last): balance of every new number

## Agent ids (wave A, 2026-12-06 08:08Z)
crew12 a0549acf798b26667 · rbfix12 ad6f4efe90a7cf49f · parts12 a24db12a0de14844a · view12 ad3388ad0c577a202 · ai12 a8689c54112b4abab · scen12 ae9005c22009c59d3
rbfix12b a671ba6734bd9fcb3 (successor of rbfix12, audited OK 318k/96)

## Owner decision 2026-12-06 (timber): changes world12, adds wood12
"yes add them, send me the design sheets // machines dont need wood scratch theirs // also scratch the idea that any
soldier can gather wood (thats dumb) --- only units that can should be the basic civilian/worker unit --- like in
stronghold crusader once its assigned to a wood factory/whatever building for that its a wood gather/cutter/etc ...
lets keep it simple"
- wood12 (NEXT free slot, before bld12): reference research + design sheets for a wood building and a gatherer
  vehicle for Human A (builder `engineer`), Human B (`b_crew`), Shadow Coalition (`x_cell_sapper`). No Machine.
  Sheets go to the owner; stop there until approved.
- world12: timber becomes its own resource; soldier foraging removed; a builder assigned to its side's wood building
  becomes its woodcutter (operates the gatherer vehicle, my reading, on the sheets for the owner to correct).
crew12b ab9c1f10696bbaf0b (successor of crew12, audited 312k/100)
view12b a908f7b7f8765d756 · rbfix12c a085d167a7253befe · bld12 a2900259bf3da9129 (09:05Z). Audited OK: scen12 308k/70, crew12b 166k/44, rbfix12b 255k/104, view12 303k/107.
Session wood-design local_f4f7e3f9-39fd-4c1c-a7fe-b063efd8619e (timber design sheets).
Leftovers for a polish lane: crew men over equipment (MG ammo can lying frames r3/r7, commander flag pole r5/r6); scenario writer: Map Editor maps, click placement, delete, copy template.
polish12 a9f9b7c1d92239dae (09:06Z)
parts12b a6e7a1d557088a167 (09:10Z) · ai12b abbdfa02925ddc852 (09:13Z). Audited OK: parts12 154k/150, ai12 102k/94, rbfix12c 195k/58 (rbfix12 done, seq 964).
09:16-09:20Z network drop (ECONNRESET / stream stall) killed parts12b, bld12, polish12, view12b and the wood-design session's turn. No usage figures from the harness for them, so no audits. Orch posted their end records (handoff/died) at 09:53Z.
Successors 09:56Z: parts12c a24c6af918e455a4c · bld12b a33da612945da82cd · polish12b a0c6436d059081901 · view12c a2dc2c9265d8ce787. Wood-design session re-prompted ("Try again").
Integration notes from rbfix12: Shadow boats come out 7-15% longer than the 4.0 x L^0.21 rule; scales 1.28/1.17/1.09/1.42 would match it (orch to apply before regenerating g12_fit/g12_anim). Front-row ace numerals still about half hidden by the rifle (written up as not done).
Boats fixed by orch 10:1xZ: scales 1.28/1.17/1.09/1.42 in g12_rb_walk_models.gd; scratch .plan/s12/tmp/orch/boats1: drawn 78/70/67/80 px vs rule 78/69/67/80 (within 1%); ANIM12/HD12/MOTION12 4/4. Update rbfix12.md and REBUILD12_CONTRACT close-out section at docs time.
bld12b a33da612945da82cd audited OK 304k/87 (handoff bld12b-1.json; tasks 1-2 live, task 3 live via g12_fit partial run). bld12c aa179938478cedcea (10:2xZ): g5_bld size 3 for the two pads (no test edit), tests, write-up. polish12b nudged 10:1xZ (cap polish12c registered).
polish12b a0c6436d059081901 audited OK 305k/82 (handoff polish12b-1.json). polish12c ae596b19edb576ab2 (10:3xZ).
view12c a2dc2c9265d8ce787 audited OK 275k/97 (handoff view12c-1.json). view12d a3bdb05ea5ad7c85d (10:4xZ).
parts12c a24c6af918e455a4c audited OK 268k/107 (handoff parts12c-1.json). parts12d a23e70476a11400fe (10:3xZ). Orch at integration: regen g12_cnb (wheel code), muzzle7_gen re-run (needs: a_paladin facing 1, four roster aircraft seq 1124).
ai12b abbdfa02925ddc852 audited OK 283k/114 (done ai12 seq 1137, but 28/30 tac waves called home). ai12c a6f1330929225b7bd (10:4xZ): make strikes land; owns ai_army.gd only for Tac12-gated code; ai_g5.gd drone refusals.
bld12c aa179938478cedcea audited OK 157k/50; done bld12 seq 1144. Open: Vanta/VTOL on B pads (owner call?), two craft 3.6 m apart on helipad (sim), Vanta 16 m on 12 m pad.
depth12 abe9ad70bef4c8e3f (10:5xZ): markers/badges overlay (hook via need), course hold + firing cancel LAST with fact depth12.course_change, vehicle upgrades, vehicle crew names, roll screen.
parts12d a23e70476a11400fe audited OK 188k/52; done parts12 seq 1185 (muzzle need seq 1175 + 1085, g12_cnb regen = orch).
polish12c ae596b19edb576ab2 audited OK 247k/78 (part B done, part A open). polish12d a75ee75b38fd9a473 (11:0xZ).
view12d a3bdb05ea5ad7c85d done view12 seq 1222 (audit on notification). Need 1218 applied (facing label 320,46; eyes-on at integration).
view12d audited OK 199k/59. view12e a11db5073b5c09005 (11:1xZ): normal-sheet stall off the main thread.
depth12 abe9ad70bef4c8e3f audited OK 287k/118 (handoff depth12-1.json; needs 1207/1213 applied 11:2xZ). depth12b a13579b976b0e5582. polish12d nudged (cap polish12e registered). ai12c nudged (cap ai12d registered).
polish12d a75ee75b38fd9a473 audited OK 240k/64 (handoff polish12d-1.json: ed8 + pole c, not yet probed/built). polish12e ac65b5477ecdbdd29 (10:59Z).
ai12c a6f1330929225b7bd audited OK 273k/103 (handoff ai12c-1.json: tac 9/18 struck, all 23 vs 36 launches, ai_g5 drone fix, hash check not run). ai12d afd05ca987b010bc7 (10:59Z).
world12 acbc0f00df126bc53 (11:02Z): Forge languages and ecology in matches, each behind its own option; timber part held for the owner's answers on the wood sheets (session wood-design asked 5 questions). depth12b warned LATE (calls 5-16, 24-36).
view12e a11db5073b5c09005 audited (see line above) 312k/84 (handoff view12e-1.json: stall fixed in probes, worst 70 ms at 400 units; test data fix, prefetch probe, full tests, write-up left). view12f abdbd7dbaf238cee2 (11:1xZ).
polish12e ac65b5477ecdbdd29 211k/52, done polish12 seq 1340 (ed11: MG lying frames clear, commander pole behind him r5-r7, edge new=0, rb_check 5/5; scratch .plan/s12/tmp/polish12/crew). Open: tall items in front of men (HMG mast, AT rockets, grenadier stake); HMG r4 two crossings.
depth12b a13579b976b0e5582 189k/78, done depth12 (113/113 on 14 files; hashes equal with hooks; overlay .plan/s12/tmp/depth12/overlay3.png).
11:27Z orch applied world12 needs 1318-1323 (world.gd, land12.gd, aar12.gd, realism_info.gd, main.gd, soldiers12.gd); all parse; need.applied seq 1354-1359.
world12 acbc0f00df126bc53 278k/75 (handoff world12-1.json: both options run in matches, own tests 13/13; hash compare, named tests, screenshots, write-up left). world12b a3465cc37bd6dcbca (11:3xZ).
ai12d afd05ca987b010bc7 257k/105 (handoff ai12d-1.json: depth course-cancel bug fixed, tac 10/19 struck, all 28 launches, 5 hashes equal on ai12c code). ai12e abc4a07e88f919a1e (11:3xZ): secure + one bounded try (tac-gated bank relief + half-way plan) + write-up.
view12f abdbd7dbaf238cee2 191k/71, done view12 seq 1383 (400u worst 34-74 ms, 0 frames over 100 ms; tests 13/13 + 39 + 81). Orch to check: main.gd scenario spawns from main thread while a sim step runs (probe crash at vehicle_wear9.gd:48 came from that pattern).
11:36Z chain c12a started (g12_fit g12_anim g12_cnb g12_wrecks muzzle7_gen), lock.assets_regen seq 1386.
Checked 11:4xZ: main.gd debug spawns take the world through match_view.world (getter joins the running sim step) and run inside one frame; scenario spawns happen in new_match before the runner exists. No sim-step race there.
TODO after chain c12a: match_view.gd _facing_hint: set_anchors_preset(PRESET_CENTER_TOP) before add_child, position Vector2(76, 52) (right of the COMMAND button, same pattern as command_layer.gd:64-65); world12b need seq 1393 (label over the alerts feed at 320,46, seen in .plan/s12/tmp/world12b/shot_languages.png).
world12b a3465cc37bd6dcbca 181k/74, done world12 seq 1409 (option-off hashes 6ee9c0407535 / 6aed2b42a3e1 unchanged; 91/1 then test_tactical12 7/0 after ai12e's ops change; screenshots + facing label left to orch).
ai12e abc4a07e88f919a1e 225k/80, done ai12 (tac 10/19 = 53%, all 28 launches; ops RICH fix; 80/80 tests; 5 hashes equal). Part B (tac-gated bank relief) gave 31/31 launches, 58% strikes; reverted by the brief's keep rule; within noise. Accepted as is.
11:55Z bal12 af55d998572d9fdb7 (balance every G12 number except timber/foraging and air) and air12 a1634a1e43997ae46 (helipad parking overlap, Vanta pad fit, VTOL Dropship check, pad placement check) started.
12:2xZ chain c12a: all generators rc=0, all checks ok, art tests 416/417; test_art7f failed on CRLF in entity_layer.gd (view12e/f saved it CRLF; test reads source text). Converted entity_layer.gd, skirmish_setup.gd, scenario12.gd, g12_rb_crew.gd to LF (repo is eol=lf). Facing label moved (need 1393). test_art7f,view5,view6,view12_close 37/37. unlock.assets_regen posted. air12 nudged (air12b cap).

- 12:26Z eyes-on army400.png (400 units, hd on, 1600x900): crowd, APCs and guns draw at the right size, no gaps, HUD clear. Frame times taken under bal12's load (9 Godot processes): mean 29.2 ms, p95 74.9; the one load frame over 100 ms is the screenshot save.
- 12:26Z air12 audit OK (harness 284031 tokens / 91 calls, from its notification; projected 615k, cap 800k).
- 12:26Z bal12 ended its turn while matrix A was still running (no done post). Resumed it by SendMessage with the same caps.
- 12:45Z air12b nudged (565k/75); handoff air12b-1.json (Overlord own-field fix, every-craft-home test 7/7, need airfix71_taken_pad seq 1476). Interim harness usage 253288/83; audit on its final notification.
- 12:48Z air12c a459b7788d461eaf1: hashes, airfix71 'taken' setup fix (orch decision: the setup in tools/airfix71_probe.gd fills the pad by room; test file and expected results unchanged), 29-test result, placeholders, done air12.
- air12b audited 254115/83 (final notification).
- air12 re-audited on its final notification 286422/94 (its 29-test run ended).
- 13:00Z bal12 nudged (560k/99), handoff bal12-1.json: all work done but the done post. Audited OK 285320/91. Numbers changed: farm_yield 30->12; ops work times, sabotage down 90->120, recon reach 3->7; Eclipse 340/120/50->280/100/40; Dreadwing 1400/420/320->1800/540/420. Tests 100/2 (two pinned literals: needs 1503 test_land12 farm_yield, 1504 test_catalog12 costs + CATALOG_STATS_DRAFT M-04/M-17 -> OWNER). Need 1505 depot words (only Human A farms) -> OWNER. Need 1506 ops parties -> bal12b.
- 13:02Z bal12b a509b3f2d97b36972: explain the odd duels (Juggernaut/Arachnid/Goliath v MBT, Overlord/VTOL Dropship no damage), catalog units in a real match, one bounded try at mission parties, write-up, done bal12.
- 13:03Z fin12 afa71a190f1848781: HMG r4 crossings + tall items in front of men (HMG mast, AT rockets, grenadier stake) in g12_rb_crew.gd, scratch only; orch regenerates after. Queued after air12c done: pad12 (one home slot on pads too small for two, Airfield.bind_home).
- 13:28-13:30Z network drop (ENOTFOUND / ECONNREFUSED) killed air12c, bal12b, fin12. No harness usage, no audits; orch posted died records seq 1565-1567.
  air12c state: hashes 5/5 equal; airfix71 setup fix in; t3 21/0; 29-test rerun 283/2 (both test_vtol8: return_to_own_pad_centred, land_on_small_helipad_redirects).
  bal12b state: duels explained (no G12 bug); Mauler/Panthera ammo_max 0 fixed in defs_g12_catalog.json; air_only missiles hit ground units (combat.gd _g5_ok, old code); ops party try reverted (13/36 -> 10/35).
  fin12 state: live g12_rb_crew.gd == fin12/g12_rb_crew.f3.gd (item moves, look-ahead, pinned off [1,2] HMG + grenadiers); f2 thru 145 up 0, pairs over 6 px 0.
- 13:49Z successors: air12d a8cdd22cf21227e13 (test_vtol8 causes, placeholders, done air12), bal12c a07c18978538e5f57 (catalog rerun, hashes, 16 tests, air_only need, write-up, done bal12), fin12b ad23932d520288d94 (build f3, checks, look, doc, done + regen need).
- 14:00Z fin12b audited 190898/52, done fin12 seq 1588 (tall items in front of men 598->0, HMG r4 crossings 0, edge 553->388 none new, checks 5/5). Chain c12b (g12_fit muzzle7_gen) started 14:00Z, lock seq 1592.
- 14:04Z bal12c audited 209910/66, done bal12 seq 1601 (tests 100/2 known, hashes 5/5 equal; catalog rerun clean; Overlord on pad). New needs: 1583 code.combat.air_only (Falcon 58%, Stormwing 63%, Raptor 50% of damage on the ground), 1584 code.air.landed_no_ammo (0-ammo Overlord lifts and lands every 2 ticks). Owner items: Panthera 0 damage to Machine (melee hurts only infantry armour), armour classes for heavy catalog units, splash for direct fire.
- Queued after air12d done: fix12 = air_only fix (combat.gd + route air_only shooters to the script finder) + landed_no_ammo (air.gd) + one home slot per small pad (airfield.gd bind_home).
- 14:19Z chain c12b done: g12_fit + muzzle7_gen rc=0, all checks ok, art tests 416/417 (only test_catalog12 costs, owner). Unlock posted.
- 14:29Z air12d nudged (562k/89), handoff air12d-1.json: test_vtol8 return test = lane break, fixed in air.gd (home_room, _register sets a new craft beside the pad); small-helipad test = intended rule, need test.vtol8 seq 1598 (5-line test change, OWNER). Room-aware bind_home tried and reverted (breaks test_airfield two-homes pin and the production cap) -> OWNER: one heli per small pad, or keep two. Left: after a flight the second homed craft circles until the pad frees or fuel runs low -> fix12 item (land beside instead). Hashes 5/5 equal on version N. 29-test run on version N ends ~14:50-15:00Z. Interim usage 253664/90; audit on final notification.
- 14:30Z air12e a4fa01cb4a1c952ad: wait for 29-test run, fill BUILDING_SIZES placeholders, done air12.
- fix12 (after air12e done and the 29-test run ends): air_only fix (combat.gd + air_only shooters to the script finder), landed_no_ammo (air.gd), returning homed craft lands beside a full pad instead of circling (air.gd).
- air12d audited 254462/90 (final; its 29-test run ended).
- 14:43Z air12d's 29-test run on version N: RESULT pass=284 fail=1 files=29 (only test_vtol8_land_on_small_helipad_redirects, need 1598). fix12 a62437212380975da started (air_only, landed_no_ammo, land beside a full pad).
- air12e audited 121570/23, done air12 seq 1627 (BUILDING_SIZES placeholders filled).
- 15:04Z fix12 nudged (565k/85), audited 285255/100. Handoff fix12-1.json: air_only fix stops ground-unit hits (Falcon 22743->0 etc.) but buildings still hit (_find building loop and find_target skip _g5_ok); landed_no_ammo fixed (Overlord 560->33, 568->9 landings); pad-mate lands beside (no circling, rearmed beside). Hashes 5/5 equal. Need 1641 test.airfix71 (fixture: filler a visitor) -> orch decision: apply (fixture only, expected results unchanged).
- 15:05Z fix12b addb7c5ac1335f7a0: building gap, C5 catalog, hashes, 71 tests in 5 batches, airfix71 fixture, fix12.md, done.
- 15:37Z fix12b audited 179021/62, done fix12 seq 1665: air_only damage to ground units and buildings 0; Overlord landings 1277 -> 109 over 8 matches, no 2-tick hops; pad-mate lands beside; airfix71 fixture (need 1641) applied, 6/6; hashes 5/5 equal; 71 tests 696/2 (the two owner pins). All lanes done; guard stopped. 14 lane files converted CRLF -> LF (g12_wood_designs.gd left: wood-design session's file). Full regression c12z started.

## Owner answer 2026-12-06 ~16:00Z: "yes use your picks - i answered the timber questions already"
- 16:0xZ full regression c12z stopped (code changes coming); its Godot processes stopped. Orch applied: item 2 (test_land12 4x10 / "10 credits",
  test_catalog12 Dreadwing 1800/540/420 and Eclipse 280/100/40, CATALOG_STATS_DRAFT M-04/M-17; needs 1503/1504), item 5 (land12.gd
  is_supply: each side farms from its factions.json "depot" role building, Machine none; HUD uses it), test_vtol8 change (need 1598).
  test_land12, test_catalog12 pass.

### Shared facts for this wave
- Hash check (options off; all five must stay equal): G="/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe";
  "$G" --headless --path . -s res://.plan/s12/tmp/ai12d/runs_c.gd -- --cfgs=base --seeds=1,2,3 --ticks=14000  -> 6ee9c0407535 9e73727e09b4 6520b431c8fe
  "$G" --headless --path . -s res://.plan/s12/tmp/ai12d/runs_c.gd -- --cfgs=base --seeds=4,5 --fa=human_b --fb=machine --ticks=14000  -> 9dfd6f4aef29 08f5ed47fe37
- 29 air tests: test_air,test_airfield,test_air_transport,test_airdef,test_ai_air_naval,test_airops71,test_g10_counterghost,test_g10_content,test_art_g5_bld,test_map_io,test_air12_close,test_ai_g6,test_airfield_g6,test_airfix71,test_art_g5_air,test_cards8c,test_cnfac7,test_cnops71,test_conductor71,test_director71,test_editor_g5,test_eng7,test_lpmap7,test_lpmode7,test_transport,test_tutorial,test_vanta7,test_view5,test_vtol8
- fix12's 71 tests: the lists in .plan/s12/tmp/fix12/batch0..4.txt.
- Timber names (fixed for every lane): buildings a_timber_yard (Human A, 4x4), b_sawmill (Human B, 4x4), x_cutters_camp (Shadow, 3x3);
  vehicles a_timber_harwarder, b_feller_skidder, x_log_truck; workers engineer, b_crew, x_cell_sapper. Design: docs/g12/WOOD_DESIGNS.md.
- Timber state the art reads (fixed): vehicle entity field w12 = {"st": one of "park","drive","cut","haul","unload","saw", "load": logs on board 0..max, "max": n};
  "drive" = going out empty, "haul" = coming home loaded, "saw" = parked at its building sawing. A vehicle with a driver has w12.driver = unit id, else -1.
  Wood building field w12 = {"logs": logs on the deck, "max": deck size, "driver": id or -1, "yard": id or -1, "saw": workers sawing now 0..2}.

### heli12 (items 3 and 4)
Owner picks: (3) a small helipad is home to ONE helicopter, and only one can be built for it; (4) the Vanta is drawn about 6% smaller so it
fits its 15 m roof deck, and the Overlord (19.6 m) gets a larger landing area at its home.
- Own: sim/systems/air.gd, sim/systems/airfield.gd, content/g5/air.json, content/g7/defs_g7_vanta.json, tools/airfix71_probe.gd,
  tests/test_air12_close.gd (air12's new file, you may extend it), new tests/test_heli12*.gd, the Vanta art generator and the Human A airfield
  (a_airfield) building art generator (find them; name them in your first status), docs/g12/BUILDING_SIZES.md (air part), new docs/g12/close12/heli12.md.
- (3) Room-aware Airfield.bind_home: a pad too small for two craft side by side (by size_m, the room rule air12 made) is home to one. can_produce
  counts homes by room, so a small helipad with one helicopter refuses a second ("no_free_pad"). Larger pads keep their slots. Check what the
  fix12 "pad-mate lands beside" rule still does for small pads (only visitors now?) and keep it simple. tests/test_airfield.gd L155-157 pins two
  homes on one a_helipad: post `need` with the exact replacement lines (one home; the second craft refused with no_free_pad). Owner authorised.
- (4) Vanta: cn_vanta_a measures 15.5 m and cn_vanta_b 16.0 m (air.json size_m). Redraw both smaller so each measures at most 15.0 m in the
  landed frame (about 6-7%), update size_m from the new sprites, and check the Vanta lands on its 15 m roof deck in a match.
  Overlord: give its home (a_airfield) a landing spot of at least 20 m (5 tiles) that the Overlord uses, in the sim (pad size) and in the
  building art; check an Overlord built there lands on it and returns to it.
- Art regen: only your two groups, under fact lock.assets_regen / unlock.assets_regen, run_in_background. Run the ANIM12/HD12/MOTION12 checks
  and the art tests for those groups (test_vanta7, test_art_g5_air, test_art_g5_bld, plus any test that covers a_airfield art).
- Checks: the five hashes equal; the 29 air tests; fix12's 71 tests. Done = rule and sizes work in matches, tests pass, write-up.

### pan12 (item 6)
Owner pick: the Panthera does half damage to light Machine units. Now the pounce (g12_panthera_pounce, class melee) does 0 to light armour
(content/g5/units_g5.json armor_mult melee row), so it does nothing to most Machine units.
- Make the pounce do half its listed damage to Machine units with light armour. Nothing else changes: other melee weapons, other factions'
  light units, heavy Machine units (still 0) stay as they are.
- Check the Panthera then picks, chases and strikes light Machine units (target finder, find_target, native hand-off may skip a zero-damage
  target). A short probe: Panthera v a light Machine unit, damage per strike and time to kill.
- Own: sim/systems/combat.gd (only the lines you need), the pounce weapon entry in content/g12/defs_g12_catalog.json, sim/systems/catalog12.gd
  if the rule sits better there, new tests/test_pan12.gd, new docs/g12/close12/pan12.md.
- Checks: the five hashes equal; test_catalog12 and every test file that mentions melee, pounce or panthera (grep -l in tests/).

### wood12s (timber in the sim)
Build the approved timber rules (docs/g12/WOOD_DESIGNS.md, "Who gathers wood" and "What timber buys"). Keep it simple.
- Everything behind `land: true` (the Land use option). Off: no timber state, no timber costs, wood buildings refused, the five hashes equal.
- Timber is its own resource: stock key "timber" (world.gd LEDGER_KEYS: post need). Human sides start with a timber stock (rules) when land is on.
  Machine never gets or pays timber.
- Costs with land on, human sides only: each building costs timber as well, about a quarter of its credits; field works mostly of wood (guard
  towers, bridges, sandbag-and-timber defences: you pick the defs, list them in the rules) cost mostly timber and fewer credits; Shadow tunnel
  shoring costs timber (find the tunnel build/dig cost). Units never cost timber. Wood buildings cost no timber. Refunds give back timber the
  same way. One function gives the cost of a def for a side; build validation, spending, refunds, the AI and the HUD all use it (post need
  for the world.gd lines).
- Wood buildings (the three above) cost credits only, are built by the side's builder, and when finished get their gatherer vehicle free,
  parked in its lane. A lost vehicle can be rebuilt at its building (credits).
- Workers: only engineer, b_crew, x_cell_sapper. Command assign12 {issuer, unit_ids, building_id}: at most two per wood building, first a
  driver, then a yard worker. They walk there and go inside (hidden like a garrison; listed on the building). Command unassign12 {issuer,
  building_id, role: "driver" or "yard"}: that worker steps out beside the building; the vehicle stays parked.
- The cycle: with a driver the vehicle drives to the nearest reachable woodland with timber (land12 regions), cuts (takes wood from the
  region), hauls the logs home and unloads them on the building's log deck. The yard worker saws logs into timber for the side. With a yard
  worker the driver keeps hauling; when the deck is full the driver parks and helps (both together fastest). With no yard worker the driver
  saws each load himself while parked, more slowly, then goes out again. No woodland left: park and saw. Lost vehicle: the driver walks back
  into the building and waits. Rates and sizes in content/g12/rules_g12_land.json, provisional.
- Set the w12 fields exactly as in "Shared facts" so the art can follow.
- Soldier foraging goes: forage12, the forage list and its cutting sites (unless you reuse them for the vehicle). Woodland regions, regrowth
  and farms stay. earned() reports timber in timber.
- Save and load keep all of it. Use only the sim's random source.
- Own: sim/systems/land12.gd, new sim/systems/timber12.gd (preferred home for wood buildings, workers and vehicles), content/g12/rules_g12_land.json,
  new content/g12/defs_g12_wood.json (the six defs and production entries; sprite keys as the art lanes ask), content/factions.json (only what
  the wood buildings need, gated so options-off AI and hashes do not change), new tests/test_wood12*.gd, docs/g12/LAND_AND_TACTICAL_AI.md
  (land part), new docs/g12/close12/wood12s.md. world.gd and existing tests: post need. test_land12's foraging tests: post need with the
  replacement (owner authorised removing foraging). Add a test for item 5: farms from Human A depot, Human B b_salvage_yard, Shadow
  x_black_market; Machine none (land12.is_supply, applied by orch).
- Not yours: AI and HUD (wood12u, after you; write the public functions it needs in timber12.gd's header), art (wood12v, wood12b).
- Checks: the five hashes; test_land12, test_wood12*, test_save*, test_ai12*, test_tactical12, test_ai_fairness*; a land-on match where
  Human A, Human B and Shadow each build a wood building, assign two workers, and earn timber (numbers in your write-up).

### wood12v (timber vehicles art)
Game art for the three gatherer vehicles exactly as approved on the sheets (docs/g12/WOOD_DESIGNS.md, docs/g12/contact/wood/*.png): sizes,
colours, parts; the log truck at 0.82 like the other Shadow trucks. The sheets are approved, so no web research.
- tools/art/g12_wood_models.gd and g12_wood_designs.gd are the wood-design session's files: read them, never edit them; preload or copy
  into your own new generator (tools/art/g12_wood_units.gd or similar).
- Eight facings and the full set the contracts ask for (docs/g12/ANIM12_CONTRACT.md, MOTION12_CONTRACT.md, HD12_CONTRACT.md): park, drive
  empty, haul loaded (logs on board; the feller-skidder drags its hitch), cut (harwarder head feeds and saws; feller-skidder disc and arms;
  log truck grapple saw), load (crane lays logs), unload, wreck. Driver in the cab when w12.driver >= 0, cab empty otherwise.
- Wire the drawing: the live sprite group, its registration, and the code that picks a row from the w12 fields (presentation/view/batch_art.gd
  and whatever picks unit art; nobody else owns them now; name them in your first status). You also register wood12b's buildings if they
  share the registration file (wood12b posts need to you).
- Regen: only your group, under lock.assets_regen. Checks: ANIM12/HD12/MOTION12 for your group, the art tests that cover unit sprites,
  test_catalog12 every-unit-has-a-sprite style tests once wood12s's defs exist.
- Contact sheet of the game sprites (all facings, every animation, a 1.8 m soldier for scale) at docs/g12/contact/wood/game/vehicles.png.
  Write-up docs/g12/close12/wood12v.md.

### wood12b (timber buildings art)
Game art for the three wood buildings exactly as approved: a_timber_yard 4x4, b_sawmill 4x4, x_cutters_camp 3x3, sized like BUILDING_SIZES.md
asks, with the vehicle's lane free so the vehicle sprite parks in it.
- Same rule on the wood-design session's files (read only). Your own generator (tools/art/g12_wood_buildings.gd or similar).
- Construction stages like the other buildings; the log deck shows w12.logs (empty, part, full); the yard drawn with 0, 1 or 2 workers at
  the saw by w12.saw, with a sawing animation (assigned workers are inside the building, so the building draws them); wreck/rubble like the others.
- Wiring and registration: building art goes wherever the other G12 buildings go; if that is a file wood12v also edits, post need to wood12v
  and orch with the exact lines.
- Regen: only your group, under lock.assets_regen. Checks: ANIM12/HD12/MOTION12 where they cover buildings, the building art tests
  (test_art_g5_bld and the G12 building tests).
- Contact sheet at docs/g12/contact/wood/game/buildings.png (each building empty, working with 1 and 2 workers, deck full, with its vehicle
  parked). Write-up docs/g12/close12/wood12b.md.

### wood12u (after wood12s): computer player and HUD for timber
Queued. AI with land on builds its wood building early, assigns two workers, pays timber costs and never stalls on timber; HUD shows timber,
timber costs on buttons, right-click a wood building with workers to assign, the building panel with driver/yard and unassign; forage button
and its texts go; scenario writer option text.
- 16:12Z wave W (owner picks + timber): heli12 a1575f150ae1f0fa6 · pan12 a816f30040012c320 · wood12s a5bdf68671aa8b9ac · wood12v a1ac36a369fdde0be · wood12b ab136802682591840. Caps 800k/170 registered seq 1668-1672; owner quote fact seq 1673. Guard re-armed.
- 16:3xZ pan12 a816f30040012c320 audited OK 190005/58, done seq 1713 (pounce 27.5 to light Machine units, Catalog12.vs_machine_light; tests 11/0 + 20/0; hashes 5/5 equal). Orch: note the rule in CATALOG_STATS_DRAFT at docs time.
- heli12 a1575f150ae1f0fa6 nudged at 73 calls, audited 297054/84, handoff heli12-1.json (homes by room + can_produce by room, Overlord 5x5 spot at a_airfield, Vanta A at 0.93 = 14.3 m; hashes 5/5 equal). heli12b: steps 2-11 of the handoff; owns presentation/art/g6_vis.gd apron_tiles spot lines; Vanta wreck scale in the wreck generator. Wingman drones now have no home on a heli pad (visitors) - check test_vtol8.
- 16:3x-16:5xZ network drop (ECONNRESET / stall) hit wood12s, wood12v, wood12b, heli12b. My STALE nudges resumed wood12v and wood12b with their own context; both posted fresh statuses at 16:57-16:59Z and carry on (second STALE came while they were down; the resumed runs are their own successors, same caps). wood12s and heli12b dead: died records posted, no audits.
- 17:0xZ orch applied wood12s needs 1698-1701 (world.gd Timber12 preload, assign12/unassign12, LEDGER_KEYS timber, cost_of; construction.gd gate + cost_of + paid.timber; fortify.gd cost_of x2 + paid.timber; production.gd Timber12.can_produce). All parse. wood12v told: it writes its own baseline (need 1710), adds g12_wood_bld to art_catalog G5_GROUPS, and is the only writer of entity_layer.gd (applies wood12b need 1726/1727).
- 17:0xZ successors: wood12s2 a4aa846f936179a0b (from wood12s seq 1732; owns timber lines in construction/fortify/production) · heli12c a6545b71b0eb0164f (heli12-1.json steps 2-11). Caps seq 1738/1739. Guard re-armed.
- 17:0xZ wood12v nudged (590k/56), handoff wood12v-1.json: models + generator written, never run; owes art_catalog, entity_layer (1727), own baseline. wood12v2 spawned.
- wood12v final notification: harness usage only for the resumed run (102323/13); first run died without usage; no guard audit, fact posted.
- 17:1xZ wood12b nudged (590k/76), handoff wood12b-1.json: group g12_wood_bld generated (516 states, check fail=0), picker wood12_bld_view.gd, test 5/5, contact sheets; left: write-up, need.applied 1690/1727 from wood12v2 then tests, dock vs lane need ~1762 to wood12s2. wood12b2 spawned.
- wood12b audited on summed harness usage 634842/80 (292096/57 + 342746/23).
- 17:1xZ orch applied heli12c need 1765 (test_airfield one home per small helipad, owner-authorised).
- 17:2xZ wood12s2 done seq 1822 (timber sim; hashes 5/5 equal; tests 67/0 + test_land12 new 7/0). Orch applied need 1808 (test_land12 replaced). Next: wood12u (AI + HUD).
- wood12s2 a4aa846f936179a0b audited OK 239585/80, done seq 1822 (vehicle parks in the art lane, dock + dock_facing; matches A/B/Shadow 570/663/636 timber in 10 min; refunds give timber back; hashes 5/5). Open: computer player and HUD (wood12u); bridge repair still salvage only (repair.gd); s_cut_site12 def unused (defs_g12_houses.json); any vehicle can drive through a wood building (passable_for vehicle).

### wood12u (computer player and HUD for timber), started 17:2xZ
Public API: sim/systems/timber12.gd header (lines 42-60) and docs/g12/close12/wood12s.md.
- Computer player, land on, human sides only (Machine untouched): builds its side's wood building early, gives it two of its builders
  (driver then yard; trains a builder if it has too few), rebuilds a lost vehicle, plans every build with w.cost_of and never stalls on
  timber (short of timber and no wood building: build it first; short of timber: keep building units and what it can afford). Only its
  own side's knowledge (test_ai fairness scan). Land off: no change, the five hashes equal.
- HUD: timber shown with the side's resources when land is on (human sides); build buttons and tooltips show w.cost_of costs including
  timber; selected builders + right-click own wood building = assign12; wood building panel: driver and yard worker (names), logs on deck
  / max, vehicle state, Unassign buttons; the vehicle's own info line; Land page keeps Farmstead, Forage button and texts go; scenario
  writer and skirmish option text for Land use ("timber yards and farms"); refusal texts shown as the HUD does for other orders.
- Forage leftovers: presentation/hud/g2_commands.gd (forage button, texts, around L1058-1090), sim/systems/depth12.gd L574 (forage12 in a
  list: remove), presentation/main.gd L687-693 (town12 debug evidence: orch-owned, post need with exact lines: assign two workers to a
  wood building instead of foraging), tools/ui_playtest.gd if it presses Forage.
- Own: sim/ai/* (only land-gated timber code), presentation/hud/* (timber parts), presentation/menu/scenario_writer12.gd and
  skirmish_setup.gd (option text only), sim/systems/depth12.gd L574, tools/ui_playtest.gd (timber parts), new tests/test_wood12u*.gd,
  new docs/g12/close12/wood12u.md. Not yours: entity_layer.gd, batch_art.gd, art_catalog.gd (wood12v2), timber12.gd (post need to orch),
  main.gd and existing tests (post need).
- Checks: the five hashes; test_wood12, test_land12, test_ai, test_tactical12, test_ai12_*, test_skirm9, test_g2* HUD tests that exist,
  your new tests; computer-player matches with land on: Human A, Human B, Shadow each v Machine, 10 min: wood building built when, workers
  assigned, timber earned, buildings and units compared with the same seeds and land off (no stall). One HUD screenshot with timber shown
  and a wood building selected (headless capture as earlier lanes did; path in the write-up).
- wood12b2 ab74e15265e6d726d audited 169123/50, done seq 1833 (art lane = sim park spot, 12/12 within 0.003 tiles; tests 13/0; contact sheets with game vehicle). Open: buildings have no hi-def sheet/wreck of their own (same as other G12 kit buildings); saw hidden from view sides 1-2 by approved back walls.
- 17:2xZ heli12c nudged (575k/92), handoff heli12c-1.json: Vanta 14.3/14.9 m live, Overlord spot art + sim, regen done (lock released 1840), test_heli12 5/0, home probe 3/3, hashes 5/5; 72-test run in background (t1_sum.txt). heli12d spawned for: test results, test_vtol8/airfix71 check, docs, done.
- 17:3xZ wood12v2 done seq 1864 (g12_wood_units live; ANIM12/HD12/MOTION12 3/3; tests 44/0; hashes equal). Its nudge crossed its done post; wood12v3 cap (1865) unused, closed with an orch done record.
- wood12v2 a33cd787b1b6f43b3 audited OK 245897/99.

## Owner notes 2026-12-06 ~17:40Z (timber polish), verbatim
"**note** the timber yards need better animation  (might need some art adjustments - minor) / need to have a small fixed crane (automated -
unmanned ) on the human faction a lumber yard to transfer collected and delivered wood from trucks to the cutting station efficiently (cutting
station is manned  by an assigned worker-> turned lumber worker as assigned) // no overlapping // smooth animations showing all the work going
on as lumber is collected /// realistic stacking animation for the lumber for all factions in full (visually see the trucks filling up as they
gather lumber - once full delivered back to assigned lumber yard) -- make the entire lumber resource gather/sourcing/cutting smoooooth and
seamlessly/realistically done **"
"**note** also make sure ALL lumber crane animations are smoooth as fuck no errors/ no running into lumber buildings or roofs or etc **"

### Shared facts for the polish (wood12pv and wood12pb)
- The whole chain must read on screen, smooth, for all three sides: the vehicle cuts logs one at a time and you see each log land on its
  load (stacked the way real forwarders / log trucks / skidder hitches carry them); it goes home only when full (or the woodland runs out);
  each log is moved from the vehicle to the cutting station; the worker saws it; sawn timber stacks up realistically.
- Transfer devices: Human A Timber Yard gets a NEW small fixed, unmanned crane (pedestal knuckle-boom, automated) that lifts each log from the
  parked harwarder's bunk to the saw's infeed deck (the harwarder's own crane stays folded while parked there). Human B Sawmill: its approved
  pedestal log loader does the same from the dropped hitch. Shadow Cutters Camp: the log truck unloads with its own crane onto the log pile
  (approved design), and the A-frame gantry's chain hoist lifts each log onto the chainsaw mill.
- Cranes (every one: vehicle cranes, yard crane, loader, gantry hoist): smooth motion (eased swings and lifts, enough frames that no step jumps;
  MOTION12-style step limits), and a clearance check in the generator: no boom, arm, grapple, hoist or carried log ever passes through a roof,
  wall, post, stack, the vehicle cab or the ground, in any frame and facing. Print the worst clearance per crane; fail on any contact.
- No overlapping anywhere: workers never stand inside logs, machines or each other; the parked vehicle sits in its lane clear of shed posts
  and walls; draw order right from every view side.
- Sim pacing (wood12pb owns timber12.gd): today unload moves 3 logs a second in one step and cut is 1 log a second. Make unload one log at a
  time at a pace the crane can visibly do (rules), keep cut per log, and expose progress for the art. Fixed contract (both lanes):
  vehicle w12 adds "cp" (cut progress of the current log, 0..1, in "cut") and "up" (unload progress of the log leaving, 0..1, in "unload");
  building w12 adds "sp" (saw progress of the log on the saw, 0..1, 0 when none), "xf" (transfer device phase of the log being moved, 0..1,
  -1 when idle) and "sawn" (logs sawn since the building was finished). All land-gated; options-off hashes unchanged. Timber earned per
  minute may change with the new pace: keep it within 15% of today's (wood12s2 match numbers) unless there is a reason; say the numbers.
- References: research real ones before drawing anything new (owner rule): stationary/pedestal log cranes at sawmills, sawmill infeed decks
  and log turners, forwarder bunk loading and log truck stake loading patterns, sawn lumber stacking with stickers. Record sources in the write-up.
- Show only current art (no before/after). Contact sheets to docs/g12/contact/wood/game/ (replace the old ones).

### wood12pv (vehicles polish)
- Own: tools/art/g12_wood_units.gd, tools/art/g12_wood_units_models.gd, presentation/view/wood12_anim.gd, the w12 parts of
  presentation/view/batch_art.gd, tests/test_wood12v.gd, assets/art/g12_wood_units/, .plan/s12/base/g12_wood_units/,
  docs/g12/contact/wood/game/vehicles.png, docs/g12/close12/wood12v.md (rewrite for the current state).
- Every log visible: load drawn at every count 0..max (harwarder 12, feller-skidder 10, log truck by its rule), in cut (the log being laid on),
  haul (wheels/tracks turning with that load) and unload (the load going down one log at a time; Human A: the yard crane lifts them, so the
  harwarder's crane stays folded in its yard; Human B: the hitch drops; Shadow: the truck's own crane). Keep sheet sizes sane: layer the load
  if baking every count costs too much, but the draw order must stay right in all 8 facings.
- Cut smooth: the head grips, saws, the tree falls, the crane swings the log onto the bunk, eased, enough frames per log.
- Checks: ANIM12, HD12, MOTION12 for the group; your crane clearance check; tests test_wood12v, test_anim61, test_anim12, test_anim12_runtime,
  test_art, test_catalog12, test_art_unique12.
### wood12pb (buildings, yard work and sim pacing)
- Own: tools/art/g12_wood_bld_models.gd, tools/art/g12_wood_buildings.gd, presentation/view/wood12_bld_view.gd, the wood lines of
  presentation/view/entity_layer.gd, tests/test_wood12b_art.gd, assets/art/g12_wood_bld/, docs/g12/contact/wood/game/buildings*.png,
  docs/g12/close12/wood12b.md (rewrite), sim/systems/timber12.gd and the timber part of content/g12/rules_g12_land.json (pacing and the
  contract fields), tests/test_wood12.gd, docs/g12/WOOD_DESIGNS.md (add a short dated section for the yard crane and the pacing; do not
  change the approved parts). Not yours: AI and HUD (wood12u is changing sim/ai/* and presentation/hud/*; tell it on the board if a public
  function in timber12.gd changes).
- Human A yard crane: new, researched, small pedestal knuckle-boom, unmanned, placed so it reaches the parked harwarder's bunk and the infeed
  deck without touching the shelter roof, posts or container; the saw's worker stays the lumber worker at the saw.
- Animate in full, from the contract fields: the transfer device moving each log (xf); the log on the saw moving through it (sp) with the
  sawyer working; a second worker (or the driver helping) off-bearing boards; the log deck stacking log by log (as many levels as the deck
  holds or close, layered like a real deck); sawn timber stacking in bundles with stickers, a full bundle strapped and taken away (sawn).
  Smooth: more frames than today's 6-frame loop where motion needs them. Prefer layered overlays drawn by the view over baking every
  combination if the state count explodes; draw order right from every view side.
- Checks: your generator check (motion step limits, crane clearance, footprint spill, overlap), tests test_wood12b_art, test_art_g5_bld,
  test_art_unique12, test_wood12, test_land12, test_save; the five hashes; a land-on match per side with timber per minute vs today.
- 17:4xZ polish lanes: wood12pv a001b1389e4d9ad2c · wood12pb aebbaf73be99351f3 (caps seq 1875/1876). Running too: wood12u a71e4839376bdbfee, heli12d aadefa570da97266a.

### Owner note 2026-12-06 ~17:45Z (overrides the transfer part of "Shared facts for the polish"), verbatim
"**note** the unmanned pedestal crane lifts each log from truck and/or stacking pile at lumber yard TO the saw/cutting table(s) **"
- The yard's transfer device always delivers to the saw (cutting table). It picks each log from the parked truck's load when a loaded
  vehicle stands in the lane, otherwise from the stacking pile (the log deck).
- Logs reach the pile by the vehicle's own unloading: Human A harwarder with its own crane (no longer "folded while parked"), Shadow log truck
  with its own crane, Human B feller-skidder drops its hitch in the drop lane, the pile. So at Human A two cranes can work at once: the
  clearance check covers crane against crane too (they take turns if paths would cross).
- Same pattern for all three: Human A new pedestal crane, Human B pedestal log loader, Shadow gantry chain hoist, each feeding its saw from
  truck or pile. One saw per yard as approved, unless research shows a second table is needed for the pace (then say why).
- Contract addition (building w12): "src" = "truck" or "pile" for the log the transfer device is moving ("" when idle). Vehicle load goes down
  when its own crane unloads to the pile (st "unload", "up") or when the yard device takes a log off it (st stays "park" or "unload"; load
  drops by one).

### Owner decision 2026-12-06 ~17:55Z: timber per log, verbatim
"i want 5-7 timber per log"
- Replaces timber_per_log 3 with timber_per_log_min 5 / timber_per_log_max 7 (wood12pb). Each log gives 5, 6 or 7, decided when it goes on
  the saw table, from a small integer hash of the building id and its logs-sawn count (never the shared RNG), so replays and save/load match.
- Each board off the saw is 1 timber and lands on the sawn stack; the saw shows exactly that many boards (contract field "bd").
- Average about 6 per log: about twice the old income per load (Human A 12 logs about 72, Human B 10 about 60, Shadow 8 about 48).
  wood12pb measures the 10-minute totals per side. Test expectations that assumed 3 change, quoting the line above.

### Owner request 2026-12-07 ~00:55Z: tester mode, verbatim
"**note** open up this slice once its done in full for me to test play in a new \"tester mode\" that only works for ME only -unlimitied credits , resources (all), unlimited unit/building placement, (similar to map editor just more freedom and advanced)-  (connected to my devices ID here - switchable with a resettable passcode) **"
Plan (orch): built as its own lane (workflow tm_*) while the timber lanes finish; offered to the owner when G12 is done in full.
- Lock: shows and works only on this PC (a salted hash of OS.get_unique_id() kept in the game files, never the raw id); switched on/off
  with a passcode the owner sets in the game (stored only as a salted hash in user://); resettable with the old passcode or a one-time
  recovery code shown once at setup. Honest limit: a local lock, not real security against someone editing the game files.
- In match: unlimited credits, salvage, ore, timber (and any other ledger key); place any unit or building, for any side, anywhere,
  any number, no tech/pop/placement limits, instant build option; delete; editor-like palette with search and categories.
- All behind match cfg "tester": true. Options-off hashes unchanged; tester matches are marked and never write records.

### Owner change 2026-12-07 ~00:58Z, verbatim
"**note** completely SCRATCH the tester mode ** thats overkill"
"**note** just give the map editor slightly more capabilites simlar to what i was talking about for the now-canceled \"tester mode\""
- Tester mode dropped (workflow stopped after read-only design work; no files changed). No device lock, no passcode.
- Map editor additions (lane ed12x), kept small:
  1. Players tab: timber in the start stock; credits spin up to 1,000,000; an "Unlimited" box per player = every resource never runs short.
  2. Test Play options: "Instant build" and "Reveal map".
  3. Units tab: "Free placement" box: place units and buildings on any ground, overlapping allowed, no placement rules (editor and the saved map).
  All new sim behaviour behind cfg keys set only by those options; options-off hashes unchanged.

### Owner note 2026-12-07 ~02:00Z, verbatim
"**note** what farming building does human faction a have?? it needs 2-3 types of farming buildings/farms/grow-labs/gro-facilities"
- Today: Human A farms only by turning its Depot into a farmstead (200 credits), which adds one 2 x 2 farm plot
  (s_farm_plot12: grain bin, windpump, polytunnel, raised beds). That one plot art is shared by Human B and Shadow too.
- Asked the owner: inside G12 now, or the next slice. Needs the new-building process first (research, one-pager sheets, owner approval).

### Owner decision 2026-12-07 ~02:05Z, verbatim
"yeah lets add a few new farm types for human faction a : field farm, greenhouse, indoor grow lab (like advanced converted shipping containers ), a seperate buildible vertical grow plot/building / goes into g12 now (start researching real references, drawing, etc, full scope as we've been doing)"
- Four Human A farm buildings, in G12: Field Farm, Greenhouse, Container Grow Lab, Vertical Grow Tower.
- Same process as timber: web research first, design sheets plus a plain write-up, owner approval, then sprites, data, sim.
- Design lanes farm12da (Field Farm, Greenhouse) and farm12db (Container Grow Lab, Vertical Grow Tower). Brief: .plan/s12/tmp/orch/farm12d_brief.md

### Owner note 2026-12-07 ~02:10Z, verbatim
"**note** container grow lab must consist of 3 side by side grow containers on one large plot + needs 2 workers per container (6total), field farm can have up to 8 workers, greenhouse can hold up to 4 workers, vertical grow needs 2 workers to function ----- they need realistic animations of working when they get assigned to each seperately/individually *"
- Container Grow Lab: three grow containers side by side on one large plot; 2 workers per container, 6 in all.
- Field Farm: up to 8 workers. Greenhouse: up to 4. Vertical Grow Tower: needs 2 to work.
- Each assigned worker gets its own realistic working animation. Relayed to farm12da and farm12db (brief updated).

### Owner approval 2026-12-07 ~06:55Z, verbatim
"approve all 4 with your picks // any food gathered is either sold for credits OR utilized to feed your growing popoulation - SIMILAR to how stronghold crusader works (the more ppl /units you have in your faction = the more your food stock will be 'eaten' up)"
- All four Human A farm buildings approved as drawn (sheets farm_human_a_1.png, farm_human_a_2.png, farm_overview.png).
- Picks approved: Depot farmstead stays; cabbages; Container with 1 worker at half speed; no power: Greenhouse half speed,
  Lab and Tower stop; Field Farm crew stays assigned in winter; quarter-timber rule; Tower keeps glass sides.
- Changed by the owner: farms make FOOD, not credits. Food is either sold for credits or eaten by the side's
  population; the bigger the army, the faster the stock is eaten.
