# RTS: Age of Modern War — historical slice notes

> **Current delivery:** [Shipped milestones](../README.md#shipped-milestones) run through the Windows-tested [G11 UNDERSTRIKE baseline](https://github.com/loganlewisw1112-create/Age-of-modern-war/commit/9aa77215aa5d4317ff9bcb849eac2e85b9fe32f9). [G10.1](../.superpowers/sdd/g10.1.lock) is the verified Windows ZIP. [G11.1 full-screen UNDERSTRIKE](docs/understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md) was closed on 2026-12-02 with the owner's playtest approval and is merged into `g11` from `g11.1-understrike-fullscreen`.
>
> The build instructions and measurements below describe historical G0–G7.1 checkpoints. See the [development roadmap](docs/ROADMAP.md) for current status.

The newest playable build is the **2026-11-22 G7.1 checkpoint** (`build/RTS_Age_of_Modern_War_G71_2026-11-22/`,
also in Downloads; pck md5 `0d9b68a59f6abc40372bc40486bcb1d7`). It is G7 plus G7.1 wave 1, wave-2 work on the tree,
the Vanta2 flight fix, and the hive director C1–C6 stubs (dread / feints / siege roster / Overmind). Later gates (G8–Pre-G10) shipped on top of this tree; see root README and `docs/ROADMAP.md`.

A classic real-time strategy skirmish built in **Godot 4.7.2**. It is offline and single-player.

You pick one of **three factions** (Human A, Human B, Machine), start each side at **Stage 7, 8 or 9**, and fight up to three autonomous AIs, free-for-all or in teams, on one of **three maps**: River Crossing (96×96), Industrial Heartland (160×160) or Valley Conquest (256×256). Battles can involve thousands of units.

## What you can do in this build
- Start a skirmish from the menu (see G3a below for factions, teams and victory modes): seed, per-side credits and AI difficulty, economy profile.
  - All 13 stages are listed. Stages 7, 8 and 9 are playable; research and advance mid-match (see G3b below).
- **Economy:**
  - Engineers gather salvage and ore and deliver them to the HQ or a depot.
  - Credits come from the treasury plus an HQ stipend.
  - Power is a flow: generators produce it, and production stalls with LOW POWER when it runs short.
  - The supply cap comes from the HQ and depots.
- **Build:** generator, depot, barracks, motor pool and guard tower. A placement ghost shows a legal or illegal reason and the cost.
- **Train:** work crews, rifle squads (4), AT teams (2), recon scouts, IFVs and main battle tanks.
- **Fight:**
  - Select by click, drag, shift or double-click.
  - Right-click is a smart command (move, attack, gather or assist construction).
  - Hotkeys: A attack-move, S stop, H hold. Ctrl+1–9 saves a control group and 1–9 recalls it.
  - Armor classes matter: small arms barely scratch tanks.
  - Fog of war, with remembered enemy buildings.
  - Vehicles and buildings leave persistent wrecks.
- **Win** by destroying the enemy HQ, or play Endless. The AI follows the same rules you do:
  - it issues the same commands;
  - it pays the same costs;
  - it only knows what its units can see.
  - It won't launch an offensive before a grace period: about 7 minutes on Normal, 10 on Easy, 5 on Hard.
- Save and load: F5 / F9, or the pause menu.

## Run it
- **Windows:** double-click `game/run.bat`.
- **Git Bash:** `bash game/run.sh`.

The first launch imports the project once (a few seconds). Needs Godot 4.7.2: `winget install GodotEngine.GodotEngine --version 4.7.2`, or set `GODOT` to your Godot exe.

Useful flags (append to the launcher):

| Flag | What it does |
|---|---|
| `--autostart` | Skip the menu |
| `--autostart-seed=N` | Set the match seed |
| `--autostart-factions=human_a,human_b,machine` | Skip the menu with these sides (you are the first) |
| `--autostart-map=<id>` / `--autostart-stages=7,8,9` | Map (`river_crossing_s`, `industrial_heartland_m`, `valley_conquest_l`) and start stage per side |
| `--spawn-test=N --fps-log` | Spawn N extra fighting units and log fps (perf runs) |
| `--player-ai --speed=8` | Watch AI vs AI |
| `--ui-playtest=<dir>` | Scripted UI playtest |
| `--autoshot=<png> --autoshot-delay=N` | Save a screenshot after N seconds |

## Verify it
```bash
bash game/tests/run.sh
```
This runs 200 headless tests (22 files): ledger conservation, command validation, placement rules, power/supply stalls, pathing, combat, fog fairness, victory, save round-trip, same-seed determinism, AI autonomy and fairness, stages and research, maps, native-core parity and fidelity-tier parity. Other checks:
- `game/tools/soak.gd`: AI vs AI to a winner.
- `game/tools/bench.gd` and `game/tools/scale_bench.gd`: sim performance (`scale_bench` covers 1k–10k units on any map, native on/off).
- `bash game/tools/build_native.sh`: rebuilds the Rust native core (`game/native/rts_core` → `game/bin/rts_core.dll`; needs Rust). The built DLL is committed, so you only need this if you change the Rust code.
- `game/tools/ui_playtest.gd`: a menu → build → train → attack-move flow driven by synthetic input.

## G2 "Smart Warfare" (2026-10-23)
- **Supply:** ammo and fuel with resupply near the HQ, depots and supply trucks; the refinery converts ore into fuel and ammo.
- **Combat:**
  - directional armor (flank the tanks);
  - infantry cover, suppression/pinning, and morale break/retreat/rally;
  - vehicle component damage (mobility/weapon/sensors);
  - ridges block line of fire, and infantry hide in forest.
- **Engineer repair.** Wrecks leave scrap you can harvest.
- **Officers** command groups on delegated missions (secure / hold / attack / patrol) and report their phase and reasons. Also patrol, guard and formations.
- **The river bridge** can be demolished (Shift+right-click) and rebuilt; traffic reroutes over the fords.
- **The AI** uses all of the above.
- More detailed vehicle and building art.
- Evidence: `PROGRESS.md`, `perf/PERF_REPORT_G2_2026-10-23.md`. Packaged build: `build/RTS_Age_of_Modern_War_G2/`.

## G3a "Factions + Skirmish" (2026-10-23)
- **Three factions**, each with its own buildings, units, art and economy twist:
  - **Human A, Modern Military Power:** the G1/G2 combined-arms army.
  - **Human B, Industrial Power:** salvage economy (the Salvage Yard pulls in scrap), tough infantry, rebuilt tanks, artillery trucks.
  - **Machine, Autonomous Network:** energy-bound units that recharge near hubs, no morale; combat drones (air), walkers, artillery nodes.
- **Skirmish setup:**
  - 2–4 sides, each set to You, AI or Closed, with faction, team, colour, credits and AI level;
  - free-for-all or teams, with allied shared vision;
  - arcade / standard / simulation economy.
- **Victory modes:** HQ elimination, territory control (hold N% of map sectors), hold the bridge for N seconds, Endless, or two combined with AND/OR.
- **New weapons:** artillery (indirect fire, splash, minimum range) and anti-air rules (only small arms, machine guns and autocannons hit drones).
- **The AI** plays every faction, picks targets among several enemies and cooperates with allies.
- Evidence: `PROGRESS.md`, `perf/PERF_REPORT_G3a_2026-10-23.md`. Packaged build: `build/RTS_Age_of_Modern_War_G3a/` (see its `PLAY_ME.txt`).

## G3b + Scale "Big Armies" (2026-10-24)
- **Two new maps:**
  - Industrial Heartland (160×160): factories, rail siding, refinery site, ruined plant, two bridges plus fords, 6 spawn sites.
  - Valley Conquest (256×256): river branches, central dam, airfields, foothills, 8 spawn sites.
  - Both are generated from a seed, deterministic, and validated for fair, reachable spawns.
- **Stage 7 → 8 → 9:**
  - Each side picks its start stage.
  - Stage 7 has an older roster: Cold-War Tank, Towed Field Gun, Siege Crawler.
  - Stage 9 adds drones, electronic warfare and precision fire for each faction (12 new units and 5 new buildings, all with art).
  - **Research** at a research building.
  - **Advance** by clicking once the stage panel's gates are met (owner-approved gates; see `docs/CONTRACTS_G3b.md` §3.2).
  - Advancing never spawns free gear.
- **EW jamming and guided weapons.**
- **Refinery:** now refines only while fuel or ammo is below its cap, so ore can be saved.
- **Scale:**
  - a **native core in Rust** (`game/native/rts_core`, loaded as a GDExtension) for movement, pathfinding, flow fields, spatial queries, fog and line of sight;
  - **fidelity tiers** (units far from any enemy update less often, with identical fight outcomes);
  - shared entity indexes;
  - a batched renderer with culling and zoomed-out unit icons.
- **The AI** researches, advances, uses Stage 9 units, routes over several crossings, commits decisive waves on big maps, and stays under 1 ms per tick per side at 5,000 units.
- Evidence: `PROGRESS.md`, `perf/PERF_REPORT_G3b_2026-10-24.md`. Packaged build: `build/RTS_Age_of_Modern_War_G3b/`. Keep `rts_core.dll` next to the exe.

## G4 "Foundations, Editor, Fortifications" (2026-10-24)
- **Map & scenario editor** (main menu > Map Editor): terrain, rivers, lakes, ocean, beaches, cliffs, hills, trees/rocks/decor, units and buildings for any player, symmetry, undo/redo, triggers and victory presets, validate, save `.rtsmap`, test-play, and play it from Skirmish Setup.
- **Walls, gates, towers:** drag-built wall lines (8 directions), per-team gates with Lock/Unlock, wall towers, breach by attack or engineer charges.
- **Troop transports:** load by right-click, cargo strip, unload at point / all, officer "Transport to point".
- **8 new human units:** APC, Sniper (concealment), Mortar (deploy), Combat Engineer (mines, charges); Flamer (forest fire), Halftrack, Scrap Mech, Rocket Truck. All have art, frames and effects.
- **Engine:** the sim runs on its own thread, with a render snapshot; new terrain (shallow/deep water, beach, cliff, hill) and movement classes (amphibious, naval, air); map files with triggers; save/load at 10k units.
- **AI:** builds walls/gates, lays mines, uses transports, fields the new units, and breaches walls that force a detour.
- **Scale:** native core 0.3.1. 2k fight 21 ms/tick; 10k march 63 ms; 10k all-fighting 104 ms (still about half speed). See `perf/PERF_REPORT_G4_2026-10-24.md`.
- Evidence: `PROGRESS.md`. Packaged build: `build/RTS_Age_of_Modern_War_G4/` (keep `rts_core.dll` next to the exe).

## G5 "Full Spectrum" (2026-10-25)
- **Air war:**
  - airfields with hangars you buy and upgrade, and extra airstrips;
  - Airfield Engineer Teams (click to assign, then automatic upkeep);
  - helipads as restock points;
  - helicopters, gunships and VTOLs land on any open area big enough;
  - VTOL dropship (2 vehicles + a squad of 8).
- **Naval war:** shipyards, ships, shore bombardment, amphibious landings.
- **17 new human ground units**, including the Drone Team: 3 soldiers, 4 drone styles, then tactical breach, takedown and stack-up.
- **Support:** logistics truck "auto" restock; medics and ambulances auto-evacuate wounded to a Hospital or Field Hospital.
- **UI:** refreshed layout that fits at 7 resolutions x 3 UI scales (0 clipped controls), the original RTS Mil typeface, and a 16-step tutorial.
- **AI:** uses air, naval, drones, medevac and the new units.
- **Scale:** native core 0.4.2. 10k all-fighting is about 94-101 ms/tick, still under target.
- Valley AI soaks still draw; see PROGRESS G5 evidence. Packaged build: `build/RTS_Age_of_Modern_War_G5/`.

## G6 "Command & Terrain" (2026-10-25) — delivered PARTIAL (see PROGRESS G6 evidence)
- **True elevation:** 4 height levels with ramps and cliffs; high ground sees and shoots farther and takes less damage
  from below. Bold in-game look approved by the owner (taller cliff faces, level tint, baked shadows).
- **Companies, armies, Commanders:** Company HQ, Army Builder (presets + custom, 15-45 elements), captains and
  lieutenants, armies under a Commander; a built Company HQ raises the supply cap to 200.
- **AI:** military doctrine (overwatch, suppress, flank, assault, hold high ground, raids, exfil) for enemy and allies;
  AI Commanders that assist the player (4 playstyles, never override an order from the last 20 s); ally commands;
  wave AI for survival.
- **89 new units and buildings** with their systems: mines, fieldworks, garrisons, rail, engineering, subs + sonar,
  carriers, radar/SAM, CIWS, jammers, call-ins, auras, Machine specials, strike batteries; exo-suits and loadouts;
  marketplace; compact airfields; Stage 10; survival mode (any map + Ridge Bastion, River Dam); editor Live mode.
- **Not met (owner parked both):** 10k all-fighting speed on an elevated map (target 62.5 ms/tick; measured 296.5 under
  heavy background load, 143-156 under shared agent load) and AI soak winners on every map (5/11; Valley and
  Heartland draw). Frame rate gates pass: 2k on screen p10 83.7 fps, 10k zoomed out p10 111.1 fps.
- Packaged build: `build/RTS_Age_of_Modern_War_G6/` (also copied to Downloads).

## G6.1 "Field Command" (2026-10-26) — delivered PARTIAL (see PROGRESS G6.1 evidence)
Scoped by the owner in two question passes. Every level of the army now thinks for itself, and the game looks and sounds new.
- **Chain of command:** General > Commander > Captain > Lieutenant > squad leader > soldier. Orders go down by radio with
  a delay (jammers slow or cut links), reports come up ("Contact, enemy armour, north-east!"), cut-off units act on their
  last orders. Each side fights from what it *believes* about the enemy (fading last-known positions, decoys), not the truth.
- **AI generals:** hand a company or army to an AI Commander on "Auto (general)" with a budget. It picks its own operations
  (strike, infil/exfil, deliberate attack with fix-and-flank, defend in depth, counter-attack, recon in force, screen, supply
  raid, refit), buys replacements within the budget, calls artillery, air sorties and JTAC marks (never danger-close),
  sets up medevac, attaches ammo bearers and reports in plain lines. Enemy AI sides can run the same engine (off by default).
- **Officers:** battle drills (stack up and breach, bounding overwatch, react to contact, fix-and-flank and pincers, defence
  in depth, routes around minefields and open ground under fire); officers stay behind the line.
- **Squads:** shared targets and return fire, cohesion, cover, spreading under artillery, role-aware targeting, wounded fall
  back to medics; stances (aggressive, defensive, hold fire, hold position); 8 formations; Teams panel (F2); double-click
  selects a squad, Ctrl+double-click a platoon.
- **Command mode (F3):** draw objectives, an axis of advance and phase lines for a company; the chain of command executes it.
- **Realism:** weapon-scaled suppression and pinning, fatigue, veterancy (green to hero, with chevrons), leader traits.
- **Ammo bearer** (all factions): restocks 3 units fully, joins a squad ([ / ]), reloads at supply points; the AI uses them.
- **Owner-reported fixes:** Company HQ refuses a company you can't house (with the reason) and shows training progress;
  no market cap ("Buy max"); vehicles go about 3x further on fuel; match setup "Starting resources" up to 50k of each.
- **Look and sound:** new infantry animation (walk/run cycles, crouch, prone/crawl, firing, reload, throw, death), smooth
  motion, rotating tank/IFV turrets, recoil, tracks, banking aircraft and ships; new effects (muzzle flashes, tracers,
  layered explosions, craters, burning wrecks, smoke screens, dust); generated battle sound and radio chatter (Windows
  speech voices through a radio filter) with Settings > Audio sliders.
- **Verified (2026-10-26, final build):** full test suite run (105 files): every failure found was fixed or shown to be
  load noise (AI fair play, rifle-vs-tank, fast-path movement parity; the 3 timing tests pass on an idle PC); fixed-result
  hash tests 17/17 after the G6.1 re-baseline (two identical capture runs); 42 playtests from the packaged build in a clean
  folder: 34 fully pass, 0 script errors in all 42; the flicker probe passes 8/8; enemy general on vs off: no errors, no
  invariant failures, same AI think time.
- **Fixed today:** units flickering or not drawn; the AI general knew about enemy deaths it never saw; pinned, suppressed and
  tired units did not slow down in the shipped build (fast movement path); tanks backed away from riflemen showing their rear.
- **Follow-up (2026-10-26 afternoon):** 6 of the 7 failing playtest flows fixed and green from source (g4b 68/0, air 98/0,
  mines 29/0, airdef 37/0, support 37/0, vfx61 14/0). The causes were in the test flows, not the game: G6.1's extra card
  buttons pushed some units onto page 2 of the card, double-click now selects one squad, a minefield's size is random, a
  scout placed beside the tank duel, a SAM check that counted another unit's shots. Frame rate on an idle PC: 2,000 units
  on screen p10 85.2 fps (gate 60) PASS; 10,000 zoomed out p10 262.5 fps (gate 30) PASS.
- **Follow-up 2 (2026-10-26 afternoon):** simulation cost now 1.18x G6 at 2,000 fighting units (median of 6 alternating
  runs on an idle PC: 17.12 vs 14.52 ms per tick; limit 1.2x) with identical results (cached morale leader list;
  native core 0.5.2 applies the realism movement factors itself). Fixed a formation bug: any group over 12 in formation
  had slots ~30 tiles behind its target, so a big group ordered forward walked back toward its base; groups over 12 now
  form blocks of up to 12 side by side. The officer61 flow passes from source (17/0: advance, contact drill, stack-up,
  assault). The new build (pck ec9b69d4, native core 0.5.2) passed officer61 16/1, flick61 8/0, squad61 26/0,
  company61 41/0, air 98/0 and the core flow 33/0 from a clean folder, 0 script errors.
- **Known issues (honest):** in the packaged officer61 run the company went from the contact drill straight to the assault
  without stacking up first (timing-dependent; it stacks in the run from source). The full 42-flow packaged run was not
  repeated for this build. The enemy general stays off by default (in AI-vs-AI matches the AI fields no companies).
- Packaged build: `build/RTS_Age_of_Modern_War_G61/` + `build/RTS_Age_of_Modern_War_G61_2026-10-26.zip` (also in Downloads).

## G7 "Signalborne / Last Protocol" (2026-10-30) — delivered, with the late additions (see PROGRESS G7 evidence)
Scope: `docs/G7_REFERENCE.md` (master scope + owner amendments 13.9a fissures, 13.9b base layout, 13.9c-2 … 13.9c-54
facility, Sentinels, defences, Last Protocol base, flows, lethality and cards).
- **Last Protocol** (main menu, its own mode; the map is locked out of skirmish): hold a tight two-ring base (61x61) in
  the top corner of a 768x768 map, flat, with the Counter-Nanite facility in its exact centre, against the Machine's nanite creep, which escalates in phases, opens fissures and
  canyons with growths rising out of them, sends Weavers and ends in THE TIDE. Strike teams hit nanite cores; ops room on
  F4; protocol advisor card; cinematic intro (skippable in Settings). Six helipads (4 Attack Helicopters, 2 transport
  gunships; the Airlift in a heavy hangar). A 100-Sentinel barracks reserve released in tiers as pressure rises (posts,
  quick-reaction squads of 4-8, breach surge, ~20% last stand), automatic or from the barracks card, finite with a slow
  paid trickle.
- **The facility as a fortress (~4x to break):** Sentinels (48 always on watch at the gate, towers and every wall run, on
  rotation, reinforced from the garrison as attacks grow; bearers, menders, facility engineers run themselves);
  walkable castle-style wall-walks; no direct fire through walls from inside (artillery, raised mounts and air excepted;
  an open gate is a gap); unmanned wall turrets; an outer APC gate that hardens when enemies close; rotary CIWS on the
  command centre roof (BRRRT, straight stream spreading with range, ~25 deg depression limit); a drone-bay hive of
  defence drones; counter-nanite armoured suits per role from the armory + suit bay; the CN Vanta gunship from the
  barracks rooftop pad; muzzle flashes from barrels and turrets that turn before firing.
- **Counter-nanite line:** operators; APCs with dome shield, side panels, .50 pods and a pop-out 6-tube rocket pod;
  limpet / harpoon / disruptor weapons; the anti-walker pincer that topples heavy walkers and blows them up; stealth and
  regular VTOL dropships with rear-ramp loading; the facility (gate > decon > staging > garages > pad / helipad).
- **Signalborne ports:** player-flown drone with exact replay, wounds and casualty care, senses (units act on what they
  see and hear), threat units (burrowers, mimics, leeches, cocoons, webs), turret line, squads redrawn at true scale.
- **Bases:** compact, function-grouped rings, gate / ring / service roads, floodlights and street lights, cameras with
  real sight, auto turrets at gates and corners.
- **Late additions (13.9c-39 … 13.9c-54, 2026-10-28/30):**
  - Roof mounts (CIWS) out of reach of ground melee and demolition (13.9c-39).
  - No population cap in skirmish (owner choice recorded in 13.9c-40; **parked, not built in G7**: skirmish keeps its 120 cap).
  - Last Protocol map 768x768, base near the top corner, flat, facility centred, rings closed, validated by `map.validate()` (13.9c-41).
  - Regular VTOL dropships land only on open ground or the big pad, never the small helipads, and must load (13.9c-42).
  - Fatigue only from activity; exhausted idle soldiers inside the walls rest in the barracks and return to post (13.9c-43).
  - Player controls for strike teams (PURGE MISSION, single-step orders, Drive or Fly) and four spec-ops missions
    (escort, core raid, recon & mark, rescue / extract) on the command bar, team card and F4 (13.9c-44).
  - Returning aircraft land exactly centred on their own pad (13.9c-45).
  - Regular VTOL cargo: 1 APC + 2 suits + infantry (13.9c-46).
  - Realistic lethality: per-round physics (calibre, speed, mass, penetration, armour classes), blast throw, concussion
    "short comas" (13.9c-47). Fortress balance deliberately not retuned (owner ruling).
  - Facility building cards: command centre, defences, magazine (airdrop retrieval op), armory, garages, barracks, air
    pads, aid station, lab (13.9c-48).
  - Realistic per-shot hit chance: movement, sighting, visibility, being under fire, posture, training (13.9c-49).
  - 3-APC vehicle airlock, slightly faster doors; APCs and teams leave and return through the facility (13.9c-50).
  - Building cards live in the bottom command bar as tabs (13.9c-51).
  - Realistic knock-down, throw and unconscious animation (13.9c-52).
  - Stray rounds with friendly fire ("Friendly fire!" alert), shot placement, blast daze, fire discipline with sidestep
    and fire-over-kneeling mates, combat spacing; automatic artillery holds fire danger-close to friendly troops (13.9c-53).
  - New art for the airdrop cargo carrier, supply pod and carrier garage; facility starts with 6 engineers (13.9c-48).
- **Status (2026-10-30):**
  - Tests: 170/170 files green, 1,405 checks, 0 failures, 0 script errors (.plan/suite7/SUMMARY.txt, 2026-10-30).
  - Determinism: hash goldens re-baselined on the final tree (two identical gold61 runs, 16/16) (the late additions change hashes; see PROGRESS "Oracle / authority
    changes"), test_hot_state 17/0, test_det7 6/0, test_determinism 5/0.
  - Idle-PC performance (final code): sim at 2k 1.42x G6.1 (18.86 vs 26.80 ms; gate 1.2x NOT met, accepted for G7 by the owner, 13.9c-54); fps p10 at 2k 64.4 (gate 60, PASS);
    at 10k zoomed out 218.7 (gate 30, PASS).
  - Last Protocol soak on the 768 map (seed 77, THE TIDE at 600 s): 1,251 s, countdown defeat, 3/3 cores alive, no ring fallen, 0 script errors.
  - Last Protocol windowed playtests (packaged build, clean folder): lpmode7 18/0, lpmenu7 14/0, lpmap7 45/0, cnfac7 174/0, drone7 14/0, h 33/0.
  - Late-addition flows: each green on its agent's final run (facexit8, vtol8, cnmission8, specops8, cards8a/b/c, blast8, supply8, lpmenu7, lpmap7).
  - Packaged build: pck md5 c1db446b5534fd06faf22fff6cdcc85e; clean-folder smoke lpmode7 18/0, lpmenu7 14/0, lpmap7 45/0, cnfac7 174/0, drone7 14/0, h 33/0, 0 script / load errors; Downloads/RTS_Age_of_Modern_War_G7_2026-10-30(.zip).
  - Parked for the next slice (owner, 2026-10-28: "STOP focusing on the skirmish"): no population cap in skirmish
    (13.9c-40), the skirmish-hosted all-in-one facility flow facint7.
  - Known open items: 8-APC hardened exit ~83 s vs ~70 s target (13.9c-50); sim cost 1.42x G6.1 (13.9c-54; native
    combat port planned); rifles do not damage hardened buildings such as an HQ; the airdrop pod has no parachute-fall frame.
  - Balance numbers are provisional. Fortress balance was not retuned for the new lethality (owner ruling,
    2026-10-29). Full evidence: PROGRESS.md "G7 Done-when evidence" and "G7 late additions (13.9c-39..53)".

## G7.1 checkpoint (2026-11-22) — not a closed wave
Playable build: `build/RTS_Age_of_Modern_War_G71_2026-11-22/` (also in Downloads). Wave 1 is committed
(`82a887a`, suite 177/177). Wave 2 is in the tree: Conductor and wingmen, ammo tiers, kill zones, crews,
walls and turrets, discipline, counter-nanite grenades and shield drone, hospital, gas and masks, gore and
care, and the Vanta2 flight fix from this slice (momentum, bank, strafe, twin front guns; `test_vanta7` 7/0).
Left open: Last Protocol peak about 24 fps (gate 30), 2,000-unit case about 35 fps (gate 60), and waves 3–6.
The stop note is the "SLICE STOP" block at the top of `PROGRESS.md`.

## Historical checkpoint status
- **Done and verified:** G0+G1 core loop, G2 Smart Warfare, G3a Factions + Skirmish, G3b maps and stages, G4 editor / walls / transports / new units (see PROGRESS.md for the G4 items that are NOT met: 10k all-fighting speed, 2 Valley AI soaks drawing, G4 windowed fps unmeasured). Evidence is in `PROGRESS.md`.
- **Measured performance (this PC, quiet):**
  - **Sim:** 2,000 fighting units average 29.5 ms per tick (p95 38.3), within the 20 Hz budget. That's about 4–5x faster than G3a.
  - **10,000 units on Valley Conquest:** 86.7 ms per tick (p95 124), over budget, so the game runs at about half speed.
  - **On screen:** rendering alone holds 71 fps at 2,000 units and 171 fps at 10,000 zoomed out. While the sim runs on the main thread, frame rate drops to about 22 fps with 2,000 fighting. See `perf/PERF_REPORT_G3b_2026-10-24.md`.
- **Not in this slice:**
  - naval units and aircraft beyond drones (G4c/G4d; the water terrain and move classes are in);
  - Stages 1–6 and 11–13 (Stage 10 arrived in G6; audio arrived in G6.1).
  These are gates G4–G6 in the roadmap.
- **Visual direction** for later gates: `docs/vision/` (owner mockups; reference only, not scope).
- All costs and stats are **provisional balance fixtures** (`game/content/*.json`), not approved numbers.
- Design sources: `RTS_Age_of_Modern_War_Claude_Handoff/` (immutable). Engineering contracts: `game/docs/CONTRACTS.md`, `CONTRACTS_G2.md`, `CONTRACTS_G3a.md`, `CONTRACTS_G3b.md`.


## Future expansion authority (2026-11-27)

[Space Expansion master design](docs/SPACE_EXPANSION_GDD.md) records the approved DLC 1 / DLC 2 numbering, True Dynasty and independent starts, stellar catalog, Hidden Chronicle and engineering guidance. These are future planning specifications only; do not implement ahead of existing gates. No change to current source, build, save format or completion status.


## G18 design integration

Current G18 design: offline solo remains; Inheritance/Living World strictly offline single-player; internet Last Protocol co-op, Skirmish co-op/PvP, DEAD SECTOR and SUBTERRANEAN WARFARE. Independently controlled open-source gaming platform; indie-cost direct hosting and relay fallback; mode-exclusive PATHOGEN and DEEPWAR. UNDERSTRIKE is an integrated Human A branch, not DLC. G17 full XENOGENESIS/Myrieme Forge acceptance; G18 final base game; G19 Space Expansion; G20 Beyond Civilization. No code changes or implementation claimed.

This is a historical playable-slice entry point; G18 is future scope, not a shipped feature.

[Master GDD](docs/G18_MASTER_GDD.md) · [G18 delivery](docs/G18_DELIVERY_PLAN.md) · [Networking](docs/G18_ONLINE_MULTIPLAYER.md) · [Platform](docs/G18_OPEN_GAMING_PLATFORM.md) · [New mode designs](docs/DEAD_SECTOR_GDD.md), [SUBTERRANEAN WARFARE](docs/SUBTERRANEAN_WARFARE_GDD.md).


## Expanded gameplay design integration — 2026-11-27

Historical playable slice retained; current roadmap adds five future modes and creator/community systems, all planned, no shipped claims.

[Expanded master](docs/EXPANDED_GAMEPLAY_MASTER_GDD.md) · [Integrated delivery](docs/EXPANDED_GAMEPLAY_DELIVERY_PLAN.md) · [Shared scenario engine](docs/DYNAMIC_SCENARIO_ENGINE.md). No implementation or gate completion claimed.
