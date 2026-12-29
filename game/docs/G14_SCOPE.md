# G14 "All Thirteen": scope, started with Blackline, the Machine units, the Human A air wing, four Human A vehicles and the war frigate

**Status:** STARTED 2026-12-10. This is not a full G14 scope. It holds eight things: what the existing documents already assign to G14, a complete plan for the 14 new Machine units the owner approved on 2026-12-10, a complete plan for the Human A air wing (20 aircraft and the Skyforge Aerospace Complex) folded in on 2026-12-11, a plan for three more Human A vehicles (Glaive Mk II, Heavy VTOL, RDT-12) added on 2026-12-22, a plan for the Mastodon, a heavy armed carrier, added the same day, a plan for the Rocket Buggy, a small rocket raider, also added that day, a plan for Blackline, an elite robot force with its own vehicles and dropship, added on 2026-12-24, and the ground version of the war frigate, added on 2026-12-25. The Mastodon is now part of Blackline. The rest of G14 (Stages 1-6 and 11-13 for every faction, the mod SDK, the Forge and XENOGENESIS work) is listed from its sources below and is not yet planned in slices. Nothing is built.
- **Order:** G12 → G13 → G13.1 → G14 (`ROADMAP.md:15`). G14 starts after G13.1 closes.
- **Machine units:** the owner asked for the Machine unit handoff to be folded into the G14 plan on 2026-12-10 ("fold the g14 machin units (all plans) into g14 scope/plan seamlessly"). Their art is finished and approved ("they are all approved", 2026-12-10 12:01 PT, `g14/machine/RUN_STATUS.md:43-44`). No unit definitions, stats, costs or game code exist.
- **Human A air wing:** folded in on 2026-12-11. The owner asked whether it belonged in G13; I recommended G14, and the owner said "Yes, fold into G14". The owner approved a concept for all 20 aircraft and the Skyforge before any sprites were made, the last being Zenith v3 (`g14/airwing/HANDOFF.md`, final checks row 2). Every sprite set passed its own checker (32 sprite keys, 0 failures). A draft data file with paper-balance numbers exists in the package; no game code exists.
- **Three Human A vehicles:** added on 2026-12-22 ("Add all three"), with the jobs and fixes the owner was shown that day. The owner approved the Heavy VTOL V4 in chat on 2026-12-22; the packages of the other two record their designs as owner-approved. None has a definition, stats, costs or game code.
- **Blackline:** added on 2026-12-24 as slices B1 to B5, built first in G14. The owner approved the look of all its units and answered where it fits ([design page](g14/blackline/DESIGN.md)). Its models, clips, sprite sheets and pictures are in the repo. The [building](g14/blackline/BUILDING.md) was designed and approved the same day, with its ore supply and limits; its stills are in the repo, its models not yet. No definition, stats, costs or game code exist.
- **Mastodon:** added on 2026-12-22, replaced on 2026-12-24 by the longer Blackline Mastodon (slice B3). The owner approved all 25 preview clips and the name ("All approved, Mastodon"). No definition, stats, costs, sprites or game code exist (decisions 18-20 answered the same day).
- **Rocket Buggy:** added on 2026-12-22 ("addd to g14 like the others"). The owner approved its look, size and preview clips and says they hold the rights. No definition, stats, costs, sprite sheets or game code exist.
- **War frigate:** added on 2026-12-25 ("Write it in") as slices F1 to F5, built last in G14. The owner approved the design and the whole game plan with its numbers ([plan](g14/war_frigate/PLAN.md)). Boarding follows after G16 and space in G19. No sprites, definitions or game code exist.
- **What is in the repo:** only the written plans, under `g14/machine/`, `g14/airwing/` and `g14/vehicles/`. The packages themselves (sheets, masks, GIFs, generators, checkers, and the air wing's draft data file) are in the owner's `Downloads\NEW handoffs\` folder (`G14_Machine_Units_Handoff\`, `AoMW_AirWing_M5_final\`) until MCH-00 and AWG-00 import them. The three vehicle packages are zips in the same folder until HAV-00. Two sets are the exception and are already here: the Rocket Buggy's model and preview clips in `g14/vehicles/rocket_buggy/`, and Blackline in `g14/blackline/` (its videos are on the owner's PC only).
- **What is mine:** the item breakdown, sizes, the grouping into slices and the defaults in the open decisions. None of it has been reviewed.

## Sources

- [Roadmap G14 section](ROADMAP.md) ("All Thirteen").
- [G13 scope](G13_SCOPE.md): its "Moved out of G13" and "Left for later" lists name what G13 hands to G14.
- Machine units: [package index](g14/machine/HANDOFF.md), [roster and required animation sets](g14/machine/shotlists.json), one design doc per unit (`g14/machine/<id>.md`), [designs for the nine queued units](g14/machine/DESIGNS_QUEUED_UNITS.md), [fix list](g14/machine/FIXES.md), [second reviewer's check of the fixes](g14/machine/FIXPASS_REVIEW.md), [cross-roster review](g14/machine/ROSTER_REVIEW.md), [run status and what was not checked](g14/machine/RUN_STATUS.md).
- Human A air wing: [package index and owner items](g14/airwing/HANDOFF.md), [design spec, one section per unit and the Skyforge](g14/airwing/AIRWING_SPEC.md), [paper balance](g14/airwing/BALANCE.md), [the run's goal and frozen checks](g14/airwing/GOAL.md), [decision ledger](g14/airwing/LEDGER.md), [reference research](g14/airwing/RESEARCH.md), [sprite contract](g14/airwing/AW_SPRITE_CONTRACT.md), [measured sizes](g14/airwing/SIZE_TABLE.md), [roster audit output](g14/airwing/roster_audit.log), [final independent review](g14/airwing/FINAL_REVIEW_M5.md). These are copies from the package; paths inside them (`out/`, `/home/claude/airwing/`, `content/g12/`) are the package's own and point outside this repo.
- Three Human A vehicles: [Glaive Mk II](g14/vehicles/glaive/START_HERE.md), [Heavy VTOL V4](g14/vehicles/heavy_vtol/README.md), [RDT-12 overview](g14/vehicles/rdt12/START_HERE.md), [RDT-12 integration brief](g14/vehicles/rdt12/CLAUDE_INTEGRATION.md), [RDT-12 model notes](g14/vehicles/rdt12/VEHICLE_README.md). These are copies; the Glaive copy leaves out its private source links. The VTOL README still says "approval candidate"; the owner's approval came after it was written.
- Blackline: [design page, owner decisions and file guide](g14/blackline/DESIGN.md), [every clip](g14/blackline/CLIPS.md), [support group design](g14/blackline/studies/blackline_study/SUPPORT_GROUP.md), [truck and trailer design](g14/blackline/studies/atlas_blackline_trailer/DESIGN.md).
- First Mastodon, replaced: [design and animation list](g14/vehicles/mastodon/DESIGN.md).
- Rocket Buggy: [approved design and animation list](g14/vehicles/rocket_buggy/DESIGN.md).
- War frigate: [approved game plan and build items](g14/war_frigate/PLAN.md).

## What the sources already assign to G14

| Item | What the source says | Source |
|---|---|---|
| Stage bands | "Distinct playable mechanics for every stage and every faction, with full skirmish parity: Stages 1–6 ... Stages 11–13"; Shadow Coalition bands moved to G10, so G14 covers the other factions | `ROADMAP.md`, G14 section |
| UNDERSTRIKE stage bands | "UNDERSTRIKE's 13-stage unlock bands (early shelters, mechanized bunkers, advanced boring later)" | `ROADMAP.md`, G14 section |
| Mod SDK and content pipeline | "declarative mod SDK, content pipeline and doctrines" | `ROADMAP.md`, G14 section; `EXPANDED_GAMEPLAY_DELIVERY_PLAN.md:14` |
| Forge and XENOGENESIS | "Complete remaining Forge production engines and adapters against faction/stage content; develop XENOGENESIS civilization, economic, political, military, research and engineering capabilities" | `ROADMAP.md`, G14 section |
| Maglev gate | G13 builds maglev and sophisticated power gated on Stage 10; "G14 moves the gate to its late stage band once Stages 11-13 exist" | `G13_SCOPE.md`, LOG-05 and decision 6 |
| Modular tech and retrofit | G13 ships Human A save, produce and retrofit; "G14 extends it to modular tech and other factions' eligibility" | `G13_SCOPE.md`, "Moved out of G13" and decision 8 |
| 14 Machine units (owner, 2026-12-10) | Two top-tier ground units, four underground units, a mobile signal node, an area hacker, two swarms, a gunship, a fly-and-land sniper and two shield escorts | `g14/machine/HANDOFF.md`; this document |
| Human A air wing (owner, 2026-12-11) | 20 aircraft in five jobs (air superiority, ground strike, hunt the hidden, support, a capstone) plus three DLC aircraft, all built at one new surface complex, the Skyforge | `g14/airwing/HANDOFF.md`; this document |
| Three Human A vehicles (owner, 2026-12-22) | An orbiting assault drone, the upgraded VTOL Dropship and an unarmed troop van | `g14/vehicles/`; this document |
| Blackline (owner, 2026-12-24) | An elite robot squad, a heavy and spotter pair, four vehicles, a dropship and the building that makes them | `g14/blackline/DESIGN.md`, `g14/blackline/BUILDING.md`; this document |
| Rocket Buggy (owner, 2026-12-22) | An ATV-sized armoured buggy for Human A with 20 rockets in two roof pods | `g14/vehicles/rocket_buggy/DESIGN.md`; this document |
| War frigate, ground version (owner, 2026-12-25) | One huge flagship per player for the last age: launches 336 robots, drops vehicles, lands as a forward base | `g14/war_frigate/PLAN.md` |

## The 14 Machine units

Sizes are body lengths at true scale, 10 px per metre. The roles are the owner-approved designs from chat on 2026-12-10, as recorded in `g14/machine/shotlists.json` and the unit docs.

| Unit | Where it fights | Size | What it does | Animation sets |
|---|---|---|---|---|
| **Harrower** (top tier) | Ground | 9 m | Melee brawler against every unit, best against heavies. No gun, does not attack buildings. Claw strike, a spike through armour, clamps and wrenches off a weapon, tears off a leg or armour plate. Slow, visible grab wind-up. | idle, walk, hit, puncture, disarm, rip, guard, death |
| **Warbeast** (top tier) | Ground | 10 m | All-rounder: charges through infantry, gores vehicles with its horn, claws buildings and walls, braces to defend. | idle, walk, charge, gore, claw, brace, death |
| **Drillfang** | Underground | 4.5 m | Scorpion. Burrows, surfaces beside a target, strikes with a drill-tipped tail, pins light and medium units with its claws, burrows again. | idle, walk, burrow, tunnel, surface, tail_strike, claw_pin, tail_guard, death |
| **Grinder** | Underground | 1.8 m | One-shot burrowing explosive. Crawls under its target and detonates: big damage, "can break a Juggernaut leg". It cripples; it does not kill outright. An EMP disarms it. | idle, crawl, burrow, tunnel, arm, detonate, emp_disarmed, death |
| **Borer** | Underground | 7 m | Tunnelling transport. Surfaces behind the lines and drops Skitters or a Relay. Can burrow into an UNDERSTRIKE bunker, drop Skitters inside, then rush back to base. Cannot attack while burrowed. | idle, move, burrow, tunnel, surface, unload, bunker_breach, retreat, death |
| **Rift** | Underground | 5 m | Burrows along a line and splits the ground into a temporary fissure, about 12 m long, that blocks movement: "cutting a Juggernaut off from its Anvil". No damage. Slow and exposed when it surfaces. | idle, move, burrow, cut, fissure_open, fissure_close, surface, death |
| **Relay** | Ground | 3 m | Mobile signal node. Machine hacks and swarms need one nearby. Deploys a mast and pulses. The faction's weak point. | idle, move, deploy, pulse, pack, death |
| **Jammer** | Ground | 3.5 m | Area hacker with weak health. A short pulse stuns a small group of units and shuts off turrets or production for a few seconds. | idle, move, charge, pulse, jam_building, hunker, death |
| **Skitters** | Ground | 6 × 1.2 m | A pack of six cheap crawlers, one unit. Rebuild from wrecks near a Relay. An EMP wipes the whole pack. | idle, scuttle, leap_bite, rebuild, scatter, emp_death |
| **Wasps** | Air | 5 × 1.0 m | A swarm of five cheap drones, one unit. Chips at and hunts Human support units. | hover, fly, dive, sting, evade, death |
| **Shrike** | Air | 6 m | Fast hit-and-run gunship that "hunts the Anvil and support". Very fragile. | hover, cruise, strafe, fire, evade_roll, crash |
| **Mantis** | Air, then ground | 5 m | Flies to reposition, lands and fires as a long-range armour-piercer. Vulnerable while landing and lifting off. | fly, land, idle_landed, deploy_snipe, fire, liftoff, death |
| **Pavise** | Ground | 2.4 m | Small quick escort with one tall narrow shield. Sticks to one fragile unit and blocks shots aimed at it. | idle, move, raise, block, shove, death |
| **Mantlet** | Ground | 5 m | Slow, wide carrier with a siege wall, about 6 m wide and 10 m with its wings out. Covers a group advancing behind it and bashes anything close. | idle, move, wall_deploy, block, bash, death |

**How the roster fits G13.** Several of these units are designed against what G13 adds for Human A, so they depend on it:
- The Grinder, the Harrower and the Rift are written against the **Juggernaut** (G13 slice 8, JUG): leg breaks, torn-off parts, and cutting it off from its **Anvil** pickup.
- The Shrike hunts the **Anvil Dropship** (G13 slice 8, ANV).
- The Borer enters **UNDERSTRIKE bunkers**, which become a network in G13 (slices 1 and 2) and are hidden until found (G13 DEF-04).
- The Jammer is a mobile source of the enemy EW that drops the **UGV control link** (G13 slice 8, UGV-03).
- The per-part damage the Harrower and Grinder need can build on G13's per-component borer damage (G13 DEF-05), which G13.1 puts on screen.

## The Human A air wing

Twenty aircraft for Human A and the complex that builds them, all owner-approved as concepts and drawn as full animated sets: 16 facings, `@2x`, team masks, shadows and effect sheets, on the manifest format of G13's Wyvern (`g14/airwing/AW_SPRITE_CONTRACT.md`). Sizes are the measured models (`g14/airwing/SIZE_TABLE.md`). Stages are the run's defaults (near-future 8-9, sci-fi and DLC 10), not owner answers. Type F flies only; type H also lands and fights on the ground. Every ability below is new: no code for any of them exists (`g14/airwing/AIRWING_SPEC.md`, "NOT in the design").

| Unit | Job | Type | Stage | Size | Built at | Its new ability |
|---|---|---|---|---|---|---|
| **Flail** | Air superiority | F | 8 | 12.7 m | Flight Line | Air-burst flak, extra damage against small swarm units |
| **Mantaray** | Air superiority | F | 10 | 13.0 m | Flight Line | Microwave cone against drones; missiles, rocket pods and a gun besides |
| **Swiftlance** | Air superiority | F | 10 | 12.5 m | Flight Line | Switches between dash and hover modes |
| **Kestrel** | Air superiority | H | 8 | 6.3 m | Flight Line | Perches on a ridge or roof as an anti-air sentry, with better sight, accuracy and range |
| **Ravager** | Ground strike | F | 9 | 8.9 m | Flight Line | Tank buster: 30 mm gun runs, anti-tank missiles and rocket salvos from a dorsal tube fan |
| **Hammerhead** | Ground strike | F | 9 | 15.8 m | Heavy Works | High-altitude bunker buster; ground anti-air reaches it less |
| **Chimera** | Ground strike | F | 10 | 12.5 m | Heavy Works | Swaps loadout at the Skyforge or a Pathmaker |
| **Stonefall** | Ground strike | H | 9 | 12.0 m | Heavy Works | Drops armoured rocket pods that fight for 40 s |
| **Glare** | Hunt the hidden | F | 10 | 12.5 m | Recon Lab | Rotating 90° detector cone that reveals stealth units out to 16 tiles |
| **Nightjar** | Hunt the hidden | F | 9 | 10.3 m | Recon Lab | Drops sonar buoys that keep detecting for 4 minutes |
| **Spindle** | Hunt the hidden | H | 10 | 14.3 m | Recon Lab | Lands and plants a ground-penetrating radar that reveals underground units within 12 tiles |
| **Faraday** | Hunt the hidden | F | 10 | 11.6 m | Recon Lab | A bubble that makes friendly units immune to hacking and traces the jammer |
| **Pinpoint** | Hunt the hidden | F | 9 | 8.2 m | Recon Lab | Triangulates enemies that fire within 18 tiles and reveals them for 8 s |
| **Veil** | Support | F | 8 | 10.6 m | Logistics Dock | Lays a smoke and chaff corridor that halves enemy anti-air accuracy and blocks sight |
| **Pathmaker** | Support | H | 9 | 17.6 m | Logistics Dock | Folds out a 24.4 m forward pad that rearms aircraft and is a loadout-swap site; written as able to take an Anvil |
| **Canopy** | Support | H | 10 | 16.0 m | Logistics Dock | Shields its flight; landed, it raises a dome that blocks artillery and EMP |
| **Overlord** | Capstone, one per player | F | 10 | 29.3 m | Capstone Pad | Command fortress: many weapons, a 14-tile aura for friendly aircraft and a deck-launched wing of up to 6 drones. Replaces the G12 Overlord (`a_overlord`). |
| **Meteor** | DLC | F | 10 | 22.2 m | Orbital Gantry | Launches drop pods carrying infantry or a vehicle anywhere on the map |
| **Lodestar** | DLC | F | 10 | 11.1 m | Orbital Gantry | Dive strike with extra first-hit damage against heavy armour |
| **Zenith** | DLC | F | 10 | 31.8 m | Orbital Gantry | A 12-tile aura that slows enemy high-altitude aircraft; turrets, 64 missile cells and lasers |

**The Skyforge Aerospace Complex** (`a_aw_skyforge`, stage 8, needs an existing airfield) is a 24 m core with 2 runways and 4 pads. It builds nothing itself. Each of its seven modules builds one group: Flight Line, Heavy Works, Recon Lab and Logistics Dock (stage 8); a Development Lab that builds nothing and opens the last two; the Capstone Pad (32 m, the Overlord) and the Orbital Gantry (the DLC aircraft), both stage 10. The core has three levels. Level 2 and level 3 each add slots, faster repair and faster training, and each unlocks one of every unit's two upgrades. Level 3 also opens the Capstone Pad and the Gantry. The art covers construction, idle, producing per module, every level, damaged, destroyed and the launch from the runway (`g14/airwing/AIRWING_SPEC.md`, "Skyforge Aerospace Complex").

**How the air wing fits G13 and the Machine units:**
- **Enemies named in its brief.** The run's brief named seven enemies with no id in the game: Wasp, Skitter, Shrike, Harrower, Warbeast, Drillfang and Borer (`g14/airwing/AIRWING_SPEC.md:15`). All seven are G14 Machine units above. The draft data had to fall back to existing ids for its counters, so AWG-02 points the counters at the real units once MCH-03 gives them ids.
- **Spindle and the burrowers.** Spindle's radar reveals underground units: in G14 that means the Drillfang, Grinder, Borer and Rift while burrowed (MCH-09). Its counters list today only name the Burrower (`g7_m_burrower`).
- **Faraday and the signal units.** Faraday's hack-proof bubble answers the Jammer and the Relay (MCH-13, MCH-14). The Shrike, which "hunts the Anvil and support", is the kind of raider the Veil's corridor and Canopy's shield are for.
- **Pathmaker and the Anvil.** The Pathmaker's pad is written as able to take an Anvil (`anvil_capable`), which G13 slice 8 adds (ANV).
- **Shared with G13 slice 5.** The air wing's sheets use the same manifest format and 16 facings as G13's Wyvern, Gryphon, Seraph and Basilisk. The game loads only 4 or 8 facings today (`presentation/view/batch_art.gd:740`, `:864`). G13 slice 5 has to add 16 facings and a shadow per frame before its own aircraft can be shown (`g13/anim/basilisk.md:33-35`). AWG-01 reuses that work.
- **Not in G13:** the airfield change. The game sizes a landing spot from `rules.g5_air.size_m` or `lz_size` × 4 m. It never reads a unit's own `size_m`. The G13 aircraft launch from tubes, not airfields, so this change is the air wing's alone (AWG-03).

## Three Human A vehicles

Sizes are the widest facing of each package's 1x sheet, read at 10 px per metre; HAV-00 confirms them against the models.

| Unit | Job | Size | What it must do | What the art still needs |
|---|---|---|---|---|
| **AD-46 Glaive Mk II** | Mid-size assault drone that circles a target and keeps firing. Not another fighter: the air wing already has four air superiority aircraft. | about 11.4 m | Orbit with its nose cannon on one target, four separate missile releases, rear decoys, hover, land on skids | The tilting wingtip repulsors, its signature, almost vanish at game size: brighter glow or larger movement. From some facings it reads as an ordinary jet. |
| **Heavy VTOL V4** | The upgraded VTOL Dropship (`a_vtol_dropship`), not a separate transport. The Gryphon covers bunker assaults and the Anvil carries tanks and mechs (G13). | about 20.2 m, the width the owner set for the Dropship on 2026-12-11 | Carry infantry only: no vehicles and no cargo (owner, 2026-12-22). Troops board and leave by the rear ramp, landing gear, four tilting pods, chin and rear turrets, wing bays | Very dark: it needs lighter edges or lights so it reads on dark ground and night maps |
| **RDT-12 Sprinter** | Cheap, fast, unarmed 12-seat troop van for moving infantry behind the front. The APC (`a_apc`, 10 slots, armed) stays the combat choice. | about 8.6 m | Drive, board and unload by the rear ramp and side door. The roof box is a sensor, never a weapon. | Reads as a civilian or police van: needs military cues. Its orange must not be mistaken for a team colour. |

**State of the art.** The Glaive has Godot model and export scripts and eight-facing airframe and shadow sheets for six review states. The Heavy VTOL and the RDT-12 exist only in the Python preview renderer, so neither has final sprites. The RDT-12's Godot staging was interrupted and it has no team masks.

**Infantry only (owner, 2026-12-22):** "the new design for our vtol dropship should only carry infantry troops". This drops the VTOL package's proposals for cargo slots, crates, supply delivery and vehicle loading; its crate animation is not used. The current Dropship carries 3 vehicles, or 10 infantry with vehicles aboard and 16 without (`content/g7/defs_g7_facility.json:85`), so the new one takes over its troop job but not its vehicle job. Its seat count is not set; 16 or more keeps it from being a step down for infantry.

## Blackline

An elite, quiet robot force for Human A, above Special Forces (stage 9) and beside the exo suits (stage 10). The [design page](g14/blackline/DESIGN.md) holds the roster, every owner answer and the standing rules.

| Unit | Job | Needs from the game |
|---|---|---|
| **Blackline squad** | Six separate robots from one order that move and fight as a close-quarters team | Aimed fire, two magazines then pistol, knife, creeping, charges, the seeker |
| **Deadline and Sightline** | One inseparable pair that marks and breaks one heavy target from very far away | Two robots under one order, set-up time, choice of what to break, a lone survivor that carries on |
| **Nightline** | Fast, quiet van that drops a team short of the fight | Silent drive, hidden roof gun, smoke, restock |
| **Lifeline** | Collects and rebuilds what was lost | Wreck recovery, repair on the move, rebuilding, parts |
| **Mastodon** | Drives a team in under fire and covers it | 30 mm turret, four missiles, two door guns, ramp and side doors |
| **Truck** | Hides 26 robots in what looks like a cargo truck | Disguise, roof gun, docks that recharge, rearm and repair |
| **Dropship** | Delivers 24 anywhere, three ways | Landing and ramp, jetpack drop, six drop pods, its own guns and missiles |
| **The building** | Makes, repairs, recharges and stores all of them | Roof lift for the dropship, a door for every vehicle, roof guns and guards, weapons made from delivered ore, a rack tower to buy |
| **Ore truck, Atlas ore trailer, ore bin** | Bring the ore for the weapons | Mining and hauling, belt loading beside the trailer, loading under the bin |

**Balance (owner, 2026-12-24):** no cap on the number of robots. They cost a lot and need upkeep, and a player who can pay for both has a better chance to win a long match. Housing (`pop`) still limits them as it does every unit.

**Limits for each building (owner, 2026-12-24):** 2 trucks with trailers; 2 Mastodons, 4 Nightlines or a mix; 1 Lifeline and 1 dropship, each replaced only if it is destroyed. Proposal for the mix: a Mastodon takes the room of two Nightlines.

**The building (owner, 2026-12-24).** A black fortress, 68 x 48 m, about 103 m deep with its apron, weapons works and smelter. Robots are built with empty hands and get their weapon from an arm at the end of the line. The weapons are made in the weapons works, which comes with the building and needs ore delivered to it: by a Work Crew (10), the new ore truck (40) or the new Atlas ore trailer (120), from the field or from stored ore. With no ore, robots take the spare weapons first, then wait unarmed until the waiting area (36) is full. The [building page](g14/blackline/BUILDING.md) has every answer, size and still.

**What the art still needs.** The building has approved stills and videos but no game sprites, and most of it was shown from one side only. The robots have 113 sprite sheets at 3x, but the game cannot load many of them as they are: the 92 single-robot sheets would take about 8.2 GB of graphics memory unpacked, and many are wider than the 16,384 pixels a graphics card usually accepts as one picture. The pair, the vehicles, the truck and the dropship have models and videos but no game sprites, and most of their clips were approved from a few directions, not all eight. The 21 group sheets show how a team moves; in the game each robot plays its own part.

**The space frigate** has had its own plan since 2026-12-25: [the war frigate](g14/war_frigate/PLAN.md), slices F1 to F5 at the end of G14. An older copy of its study is saved with Blackline (`g14/blackline/studies/war_frigate_study/`).

## The Rocket Buggy

An armoured buggy for Human A the size of a large ATV (2.45 m), on four big tyres, with two ten-rocket pods on a roof mount that turns and tilts apart from the body. The name is a working one. The [design page](g14/vehicles/rocket_buggy/DESIGN.md) lists what the owner fixed and every clip.

**Proposed job (mine, not the owner's):** a cheap, fast raider. It drives up, empties all 20 rockets in one burst, standing or on the move, then has to pull back and reload. Firing while moving is the owner's call (2026-12-22). The MLRS (`a_mlrs`) stays the long-range rocket artillery, and the Armored Recon Car (`a_recon_car`) stays the scout.

**What the art still needs.** Idle, driving, firing (standing, on the move and to the side), reload, EMP, repair, damage, death and wreck exist in all eight facings as approved previews, not game sheets. At about 25 px long in the 1x sheet it will be one of the smallest vehicles in the game, so its team panel, a small patch on each side, may be too small to spot. The reload and repair soldiers are plain stand-ins.

## Rules carried into this work

These are the owner's standing rules as G13 records them (`G13_SCOPE.md`, "Rules that apply to every item"). They apply here unchanged.

1. **Identical replays, and G14 off means the old hash.** Integer accounting, loops in ascending id order, no world random source in automation. New definitions change the content hash, so they load only when the match turns them on.
2. **Old saves load and play on.**
3. **The Machine never builds bunkers.** It "can raid, occupy, loot, sabotage and destroy bunkers, never build them" (`ROADMAP.md`, merge decision 2). The Borer's bunker breach is a raid. It never gives the Machine a bunker, a link or a network, and the Machine destroys food, water and medicine but never loots or uses them (G13 decision 16).
4. **Hidden means untargetable.** A bunker, link or portal the Machine has not found cannot be targeted (G13 DEF-04, INT-01). The Borer may only breach a bunker its side has found.
5. **Art.** Unique outlines, true size, every unit and moving part animated to `docs/g12/MOTION12_CONTRACT.md` and checked by `tools/art/anim12_check.gd --motion`. That check has not been run on these 14 units. Reviews show only the current design.
6. **Controls fit the unit** (owner, 2026-12-10). The Machine is also a playable faction, so each of the 14 gets its own command card and right-click orders for its real job. A unit is not done while it shows no order for the thing it exists to do.
7. **Measure before any speed claim.** Per-system tick time before and after, on the shared bench G13 builds (PERF-01).
8. **Only Human A flies the air wing.** No other side can build, capture or run the Skyforge, its modules or the 20 aircraft. Rule 5 applies to the air wing too, with its own checker (`aw_sprite_verify.gd`) run beside `anim12_check.gd --motion`. Rule 6 covers every one of its abilities and modes.
9. **The three vehicles are Human A only.** Rules 5 and 6 apply to them. Their approved shapes stay: every art change in HAV-02 is shown to the owner at game size before it replaces anything.
10. **Blackline is Human A only,** for the player and for computer players. Rules 5 and 6 apply to every unit in it. Only Blackline robots ride in its vehicles. The owner sees every new or changed clip or still before it goes in. Ramps, doors, pods, sentries and mechanics appear only while the game is really using them, never in base art. The rules on the [design page](g14/blackline/DESIGN.md) apply to all of it.
11. **The Rocket Buggy is Human A only.** Rules 5 and 6 apply to it. Its shape and size stay as approved; the owner sees every new or changed clip before it goes in. The reload soldiers, spare pods and repair welders appear only while the game is really reloading or repairing it, never in its base art.
12. **Only a player owns the war frigate,** on Human A, one at a time. Computer players never build one; they can only capture one by boarding, once that exists. Rules 5 and 6 apply to it. It carries no name and no team colours. The rules on the [plan page](g14/war_frigate/PLAN.md) apply to all of it.

## Build items

Twenty slices: five for Blackline (B1-B5), four for the Machine units (M1-M4), four for the air wing (A1-A4), one for the three Human A vehicles (H1), one for the Rocket Buggy (H3) and five for the war frigate (F1-F5). Blackline is built first (owner, 2026-12-24). H2, the first Mastodon, is replaced by B3. In the Machine and air wing sets the first slice makes the art loadable and playable as plain units; the rest add the systems the designs need. No slice starts until the owner says so.

### Slice B1: the Blackline building and sprites the game can use

| ID | Build item | Size | Depends on |
|---|---|---|---|
| BLK-00 | **Set up the sources.** Everything is in `g14/blackline/studies/`. Move the models, motion files and renderers the build needs to `tools/art/`, point them at this repo, and rebuild two robot clips and one vehicle clip to prove they run and match. 21 clips (17 of the truck, `crushed`, `mast_unload`, `night_unload`, `recharge`) come out slightly different on every run; find out why before their sprites are made. | Small | — |
| BLK-01 | **Sprites the game can load.** Set a graphics memory limit first. Choose which clips become game animations (decision 29), then trim and pack them into sheets that fit it. Add 3x sheets to the hi-def path, which today stops at `@2x`. Team masks, shadows and a separate effects layer. A squad of six at normal and closest zoom, on light, dark and night ground, is shown to the owner. | One slice to multi-slice | BLK-00 |
| BLK-02 | **Design the Blackline building. DONE 2026-12-24.** 49 stills and 25 clips approved by the owner: closed, open, every room, three building stages, two damage steps, burning and burnt out ([building page](g14/blackline/BUILDING.md)). Instead of a landing pad, the dropship comes up through the roof on a lift. | Done | — |
| BLK-03 | **Numbers for all of it.** Prices, build times, health, weapons, `pop` and upkeep for the building and every unit, anchored to Special Forces (400/120/0, stage 9, pop 4 for four, `content/g5/units_g5.json`), the Exo-Suit Trooper (450/150/150, stage 10, pop 3, `content/g6/defs_units_g6.json`) and the Overlord (1900/620/420, stage 10, `content/g12/defs_g12_catalog.json`). The proposal goes to the owner before any data is written (decisions 25-28). | About half a slice | — |
| BLK-04 | **The building in the game.** Stage 10. Built by the Work Crew, makes the squad, and later each unit below as its slice lands. It keeps the limits above for its vehicles and dropship. Four roof guns that rise when needed, small guns at the doors, up to 10 Blackline guards, missile and drone defence. Robots leave by the blast door, the pair by its floor lift, each vehicle by its own door. The medical helicopter gets its new name; its id `a_lifeline` stays, so old saves load. | One slice | BLK-03, BLK-18 |
| BLK-18 | **Building sprites the game can use.** Bring the models and scripts in from the owner's PC (`blackline_building_study`). Then the three building stages, idle, producing, roof doors and dropship lift, every door, roof guns, two damage steps, burning and burnt out, and the weapons works, within the memory limit from BLK-01. It is far bigger than any one robot sheet, so the moving parts are separate from the still ones. Shown to the owner at game size. | One slice to multi-slice | BLK-01, BLK-02 |

### Slice B2: the squad

| ID | Build item | Size | Depends on |
|---|---|---|---|
| BLK-05 | **The squad.** One order makes six robots that are hit, crippled and lost one by one. Aimed fire only: 30 rounds, switch to the second magazine, full reload after 60, pistol when the rifle is empty and an enemy is close, knife up close. They creep, and are harder to notice while creeping. Stack on doors, cover each other when moving. | One slice to multi-slice | BLK-01, BLK-04 |
| BLK-06 | **Charges and the seeker.** Up to three charges a robot in any mix: frag, breach, EMP, smoke, seeker, thermite. Each has a button; the seeker rolls, unfolds, climbs and latches. | One slice | BLK-05 |
| BLK-07 | **Upkeep.** Each robot uses up power and ammunition and refills at the building, a Nightline, a Mastodon or the parked truck. The squad card shows both. What a robot does when it runs out is decision 27. | One slice | BLK-05 |
| BLK-19 | **Ore and weapons.** The weapons works holds ore and turns it into weapons. A Work Crew (10) or the new ore truck (40) can be stationed to mine and deliver to it, or haul stored ore from the Headquarters or a depot. With no ore, robots take spare weapons first, then wait unarmed until 36 are waiting. The building's card shows ore, weapons and waiting robots. The ore truck's sprites are part of this. | One slice to multi-slice | BLK-04, BLK-05 |
| BLK-20 | **Rack tower.** Bought and attached to a finished building, which keeps working while it goes up. Stores and charges up to 192 robots. | About half a slice | BLK-04, BLK-07 |
| BLK-P1 | **Practice match.** Two squads with charges against a Machine base, day and night, long enough that upkeep matters. | Small | BLK-07 |

### Slice B3: the pair, the Nightline, the Lifeline and the Mastodon

| ID | Build item | Size | Depends on |
|---|---|---|---|
| BLK-08 | **Game sprites for the pair and the three vehicles.** All eight facings from the approved models and motion, with turrets, guns, arms and doors as separate parts. Directions the owner has not seen go to the owner first. | One slice to multi-slice | BLK-01 |
| BLK-09 | **Deadline and Sightline.** One order, one selection, two health bars. The Sightline marks or guards, never both at once. The Deadline sets up, then stops, disarms or blinds the target, using the `mobility`, `weapon` and `sensors` components units already have. If the Deadline dies the Sightline takes its gun and does both jobs; a new partner can be bought or brought back. | One slice to multi-slice | BLK-08, BLK-05 |
| BLK-10 | **Nightline.** Silent drive, roof gun, smoke, restock, unload by the ramp and side doors. | One slice | BLK-08, BLK-07 |
| BLK-11 | **Lifeline and recovery.** Orders to recover one, sweep an area, follow a squad and return. Crippled robots are repaired, dead ones rebuilt for part of the price, pieces add up to a new robot. Each wreck counts once, rebuilding always costs something, and what is on board is lost if the Lifeline is. Its two sentries step off when it stops. | One slice to multi-slice | BLK-08, BLK-05 |
| BLK-12 | **Mastodon.** Kneels, drops its ramp, unloads twelve in pairs and the pair by the side doors. The 30 mm turret, missiles and door guns pick their own targets while it drives. | One slice | BLK-08, BLK-09 |
| BLK-P2 | **Practice match.** A Mastodon and a Nightline bring in a full team; the pair cripples a heavy walker, the squad finishes it, and the Lifeline recovers the losses. | Small | BLK-12 |

### Slice B4: the truck and the dropship

| ID | Build item | Size | Depends on |
|---|---|---|---|
| BLK-13 | **Game sprites for the truck and the dropship.** As BLK-08. At 23.6 m and 30 m they are among the largest things in the game, so they count against the memory limit from BLK-01. | One slice to multi-slice | BLK-01 |
| BLK-14 | **The truck.** A computer enemy treats it as a cargo truck, and a player sees one, until a scout or anyone close spots it or a door, ramp or hatch opens. Parked, its docks recharge, rearm and repair. One of the 24 works the roof gun, so its squad is one short. The tractor can unhitch and leave. Only this truck and the ore trailer (BLK-21) are in B4; the other Atlas trucks, trailers and containers are not in G14. | One slice to multi-slice | BLK-13, BLK-07 |
| BLK-15 | **The dropship.** Three buttons: land and storm out, hover and drop by jetpack, fire the six pods at a spot. It loads by ramp and lowers its pods to load them. It has its own guns, missiles and flares and can cover a team. A robot is counted once at every moment, also in the air and in a pod. | One slice to multi-slice | BLK-13, BLK-04, BLK-05 |
| BLK-21 | **Atlas ore trailer and ore bin.** The trailer hauls 120 ore and does not mine. The ore truck fills it in the field with its fold-out belt while digging, or it is filled under an ore bin at the Headquarters or a depot. It empties at the weapons works. Sprites for both are part of this. | One slice | BLK-13, BLK-19 |
| BLK-P3 | **Practice match.** A truck ambush and a dropship raid on the same base, by night. | Small | BLK-15 |

### Slice B5: computer players and close-out

| ID | Build item | Size | Depends on |
|---|---|---|---|
| BLK-16 | **Computer Human A uses all of it.** It saves up for the building, keeps ore coming to its weapons works and its robots supplied, sends the Lifeline, and picks a way in that suits the target. It never cheats on price or upkeep. | One slice | B2-B4 |
| BLK-17 | **Checks and close-out.** Human A only. Saves made mid-drop, mid-pod, mid-recovery, mid-unload, mid-delivery of ore and with a lone Sightline resume with an identical hash. Old saves with the medical helicopter load. The G14-off hash is unchanged. Tick time and graphics memory before and after, with 100 Blacklines on the map, since there is no cap. | Small | all |
| BLK-P4 | **Practice match.** The full force on each side of a Human A mirror match, to the end. | Small | all |

**Size:** about 24.5 one-slice units by the same counting: B1 about 4.75, B2 about 5.75, B3 about 6.75, B4 about 5.75, B5 about 1.5. The building added about 4. This is my estimate, not reviewed.

### Slice M1: the roster in the game

| ID | Build item | Size | Depends on |
|---|---|---|---|
| MCH-00 | **Bring the package in.** Drop the package's `game/` folder onto the repo's `game/`: it only adds files named `g14_mach_*` or under `docs/g14/machine/`. Rebuild at least two units on this machine to prove the generators run. Run both checkers on all 14. They are in the package's `run/` folder and point at the cloud workspace they were written in (`/home/claude/mach14/...`, `verify_unit.py:18-19`), so they need their paths changed to the repo and a home under `tools/art/`. Run `anim12_check.gd --motion` on all 14 and name every failure for the owner. | Small | — |
| MCH-01 | **Sheets the game can load.** The package writes its sheets under `docs/g14/machine/<id>/`, not `assets/`. Give them an art group under `assets/art/` and register it. Teach the loader sheets with one PNG per animation set, each with its own cell size and pivot read from the manifest; rows are the 8 facings. First in-game load is the proof. G13's STK-01 builds a per-state loader for the UGV drones; this reuses it if it fits. | One slice | MCH-00 |
| MCH-02 | **Attack sets without the stand-ins.** The attack frames have posts, plates, crates, a bunker box and a leg post drawn in to show the action. Render each of those sets again with the unit alone, by the same generators, for use in the game. The stand-in versions stay as the review art. | About half a slice | MCH-00 |
| MCH-03 | **Unit definitions.** Stats, costs, roles, stage and producing building for all 14. None exist. A first-pass proposal anchored to existing Machine units goes to the owner before any data is written (decisions 1 and 2). | One slice | Owner answers 1-3 |
| MCH-04 | **Loose ends from the reviews.** The fixes the second reviewer marked not done or partly done, the round-2 fixes no separate reviewer checked, and the cross-roster notes (table below). Each is either redrawn by its generator or accepted as built by the owner; the approval on 2026-12-10 came after these were recorded, so "accept as built" is the default (decision 5). | Small to half a slice | MCH-00 |
| MCH-05 | **Ground and air units that need no new system.** Warbeast (charge, gore, claw, brace), Shrike (strafe, burst fire, evasive roll), Mantis (fly, land, snipe, lift off, weak while landing and lifting), Wasps and Skitters each moving and fighting as one group unit. Machine AI use of each. | One slice to multi-slice | MCH-01, MCH-03 |
| MCH-P1 | **Practice match.** The Machine fields the first set against a Human A base. | Small | MCH-05 |

### Slice M2: breaking parts off heavy walkers

| ID | Build item | Size | Depends on |
|---|---|---|---|
| MCH-06 | **Per-part damage on heavy walkers.** A heavy walker has parts that can be damaged or removed one at a time: a leg, a weapon, an armour plate. A lost leg cripples movement; a lost weapon stops that weapon. Units already carry `components` for mobility, weapon and sensors (for example `content/g12/defs_g12_catalog.json:26`), and G13 DEF-05 adds per-component damage for borers. Which units count as heavy walkers is decision 4. | One slice to multi-slice | G13 DEF-05 |
| MCH-07 | **Harrower.** Hit, puncture, disarm (takes a weapon) and rip (takes a leg or plate) against the part system; guard. It never targets a building. | One slice | MCH-06, MCH-01, MCH-03 |
| MCH-08 | **Grinder.** Burrow, crawl under the target, arm, detonate: heavy damage and a broken leg on a heavy walker, never an outright kill by rule. One use. An EMP disarms it. | About half a slice | MCH-06, MCH-09 |

### Slice M3: the underground units

| ID | Build item | Size | Depends on |
|---|---|---|---|
| MCH-09 | **Burrow, tunnel and surface.** One shared underground move state for Drillfang, Grinder, Borer and Rift: dig in, travel hidden as a ground mound, come up. No attack while burrowed. Detection of a burrowed unit follows the rules G13 sets for borer signature (G13 DEF-06) where they fit. | One slice | MCH-01 |
| MCH-10 | **Drillfang.** Surfaces beside a target, tail strike, claw pin on light and medium units, tail guard, burrows again. | About half a slice | MCH-09, MCH-03 |
| MCH-11 | **Rift fissure.** A temporary terrain block along the Rift's facing, about 12 m long, that opens, blocks movement and closes again. No damage. Pathfinding treats it as impassable while open. | One slice | MCH-09 |
| MCH-12 | **Borer.** Carries Skitters or a Relay; surfaces and unloads. Bunker breach: enters an UNDERSTRIKE bunker its side has found, unloads Skitters inside, retreats to base. Uses the existing bunker raid rules (`sim/systems/understrike11.gd:695-703` as read for G13) and rules 3 and 4 above. | One slice to multi-slice | MCH-09, MCH-13; G13 DEF-01, DEF-04 |

### Slice M4: signal, hacking and shields

| ID | Build item | Size | Depends on |
|---|---|---|---|
| MCH-13 | **Relay and the signal rule.** The Relay deploys its mast and pulses a signal range. Machine hacks and swarms need a Relay nearby; without one they stop working. Skitters rebuild from wrecks near a Relay. Whether "swarms" covers the Machine's existing swarm units is decision 6. | One slice | MCH-01, MCH-03 |
| MCH-14 | **Jammer.** Charge, then an area pulse that stuns a small group for a few seconds; a beam that shuts off one turret or one production building for a few seconds; hunker. Needs a Relay nearby. A Jammer in range also counts as enemy EW against the Human A UGV control link (G13 UGV-03). | One slice | MCH-13 |
| MCH-15 | **EMP against the swarms.** An EMP wipes a whole Skitters pack and disarms a Grinder. What produces an EMP on the Human side is decision 7. | Small | MCH-05, MCH-08 |
| MCH-16 | **Pavise and Mantlet.** The Pavise is assigned to one unit, stays with it and blocks shots aimed at it; shove up close. The Mantlet walks ahead of a group, deploys its wings to a 10 m wall, blocks fire for units behind it, and bashes. | One slice | MCH-01, MCH-03 |
| MCH-17 | **Checks and close-out.** Faction check (only the Machine builds these; the bunker breach never transfers anything), saves mid-burrow, mid-breach, mid-fissure and mid-rebuild resume with an identical hash, G14-off hash unchanged, tick time before and after. | Small | all |
| MCH-P2 | **Practice match.** The full roster against a Human A base with a Juggernaut, an Anvil, a UGV fleet and a found bunker. | Small | all |

**Size:** about 15.75 one-slice units by G13's counting (Small a quarter, "one slice to multi-slice" 1.5, MCH-04 taken as a half). M1 about 5, M2 about 3, M3 about 4, M4 about 3.75. This is my estimate, not reviewed, and it covers the Machine units only, not the rest of G14.

### Slice A1: the air wing in the game

| ID | Build item | Size | Depends on |
|---|---|---|---|
| AWG-00 | **Bring the package in.** Unzip every `sprites_*.zip` and `art_scripts.zip` from `Downloads\NEW handoffs\AoMW_AirWing_M5_final\` at the repo root: they add `game/docs/aw/anim/<key>/` (32 sprite keys) and `game/tools/art/aw_*.gd` (56 scripts) and nothing else. Check every file against the SHA-256 index in `g14/airwing/HANDOFF.md`. The data file goes to `content/g14/defs_g14_airwing.json`, not the package's `content/g12/` path; `content/g14` is added to `FRAGMENT_DIRS` (`sim/content.gd:52`) so it loads only when G14 is on (rule 1). Run `aw_sprite_verify.gd` on all 32 keys, the roster audit (`g14/airwing/roster_audit.log` is the package's run) and `anim12_check.gd --motion` on every unit and moving part; name each failure for the owner. Rebuild at least two keys on this machine to prove the scripts run here. `git status` must show only new files. | Small | — |
| AWG-01 | **Sheets the game can load.** Give the sheets an art group under `assets/art/` and register it. Load 16 facings, the shadow sheet per frame, the team masks and the effect sheets from each manifest, reusing the 16-facing loader G13 slice 5 adds for its own aircraft. Each Skyforge module is placed by `offset_m` from `skyforge_core_manifest.json`. The Pathmaker's land, deploy and pad-lit sheets pivot on the pad centre, about 23 m from the aircraft, so the game moves the anchor when it switches (owner item). First in-game load is the proof. | One slice | AWG-00; G13 slice 5's 16-facing loader |
| AWG-02 | **Unit definitions.** The draft file has every stat, cost, weapon and stage, all paper balance against an existing unit (`g14/airwing/BALANCE.md`) and marked as the designer's or the run's default. It goes to the owner as the first-pass proposal before it loads (decision 9). Point the counters at the Machine units' new ids from MCH-03. Bring the `_note` strings in line with the measured `size_m`. | About half a slice | AWG-00, MCH-03, owner answer 9 |
| AWG-03 | **The Skyforge.** Core, seven modules and the three-level tree (`aw_levels`). Each module builds its group through `production.facility` (`sim/content.gd:100-117` links it). The Capstone Pad is an airfield with no slots, which the airfield code may not accept (unverified). `sim/systems/airfield.gd` (`size_m_of`, `pad_fits`, `:593-621` as the package read it) learns to read a unit's own `size_m` before falling back to `lz_size` × 4 m. Until it does, 13 of the 20 aircraft land on spots smaller than they are drawn (decision 12). | One slice to multi-slice | AWG-01, AWG-02 |
| AWG-04 | **The 20 as plain aircraft.** Every aircraft flies, lands, takes off from the Skyforge and fights with its main weapon only; no abilities, modes or upgrades yet. Human A AI uses each. | One slice | AWG-03 |
| AWG-P1 | **Practice match.** Human A fields the plain air wing against the Machine. | Small | AWG-04 |

### Slice A2: modes, upgrades and extra weapons

| ID | Build item | Size | Depends on |
|---|---|---|---|
| AWG-05 | **Mode switching** (`aw_modes`). Swiftlance dash and hover, Kestrel flight and perch, Ravager gun run, AT salvo and saturation, Chimera, Stonefall, Spindle, Pathmaker and Canopy, each playing the transition sequence its manifest names. Veil's belly turret, Glare's dome pan and Meteor's pod launch use the same switch. Speed and other multipliers change with the mode. | One slice | AWG-04 |
| AWG-06 | **Per-unit upgrades** (`aw_upgrades`). Two upgrades per aircraft, bought at the Skyforge, the first needing level 2 and the second level 3. Nothing in the game reads per-unit upgrades today. | About half a slice | AWG-03 |
| AWG-07 | **Several weapons on one aircraft.** Mantaray, Ravager, Kestrel, Chimera, Stonefall, Lodestar, Zenith and the Overlord carry more than one weapon. Each weapon fires at its own targets, with its own ammunition and cooldown. | One slice | AWG-04 |

### Slice A3: what each job does

| ID | Build item | Size | Depends on |
|---|---|---|---|
| AWG-08 | **Air superiority and strike.** Flail air-burst flak; Mantaray microwave cone; Ravager tube salvos; Hammerhead high-altitude bunker buster; Chimera loadout swap at the Skyforge or a Pathmaker; Stonefall drop pods as temporary units with their own health and ammunition. | One slice to multi-slice | AWG-05, AWG-07 |
| AWG-09 | **Hunt the hidden.** Glare reveals stealth units in its rotating cone. Nightjar's buoys detect. Spindle's radar reveals underground units, including the Machine burrowers (MCH-09) and following G13's borer-signature rules (DEF-06). Faraday's bubble blocks hacking and traces the jammer, including the Jammer and the Relay (MCH-13, MCH-14). Pinpoint triangulates shooters. A revealed unit becomes targetable and nothing else changes (rule 4 still holds for bunkers). | One slice to multi-slice | AWG-04, MCH-09, MCH-13 |
| AWG-10 | **Support.** Veil's smoke and chaff corridor and escort shield; Pathmaker's forward pad, which rearms and swaps loadouts and takes an Anvil (G13 ANV); Canopy's flight shield and landed dome, which blocks artillery and EMP. The EMP part follows decision 7. | One slice to multi-slice | AWG-05, AWG-08 |

### Slice A4: the Overlord, the DLC aircraft and close-out

| ID | Build item | Size | Depends on |
|---|---|---|---|
| AWG-11 | **Overlord.** One per player, built only at the Capstone Pad. It replaces `a_overlord` (`content/g12/defs_g12_catalog.json:33`) for new matches, and old saves keep the old one (rule 2, decision 11). Every weapon station; the 14-tile aura for friendly aircraft; a deck-launched wing of up to 6 `g71_ucav` drones, one every 6 s, which it can recall. | One slice | AWG-07, AWG-03 |
| AWG-12 | **Meteor, Lodestar and Zenith.** Meteor's drop pods land infantry or a vehicle anywhere on the map. Lodestar's dive strike. Zenith's aura that slows enemy high-altitude aircraft. All three are built at the Orbital Gantry, which stays shut until the space expansion it is gated on exists (decision 13). The package designs them as atmosphere aircraft; no orbit layer. | One slice to multi-slice | AWG-07, AWG-03 |
| AWG-13 | **Checks and close-out.** Faction check (rule 8). Saves made mid mode switch, mid drop-pod, mid drone launch and mid loadout swap resume with an identical hash. The G14-off hash is unchanged. Tick time is measured before and after. | Small | all |
| AWG-P2 | **Practice match.** The full air wing against the Machine with its 14 new units, including burrowed Drillfangs and Borers for Spindle to find and a Jammer for Faraday. | Small | all, MCH-P2 |

**Size:** about 14.5 one-slice units by the same counting: A1 about 4.5, A2 about 2.5, A3 about 4.5, A4 about 3. This is my estimate, not reviewed. With the Machine units, that is about 30.25; with slices H1 and H3 below and Blackline (B1-B5), the planned part of G14 is about 65.25.

### Slice H1: three Human A vehicles

| ID | Build item | Size | Depends on |
|---|---|---|---|
| HAV-00 | **Bring the packages in.** From `Downloads\NEW handoffs\`: `AoMW_Glaive_MkII_Claude_Handoff_NEW.zip` (SHA-256 `37bc8c44...862a0`), `AoMW_Heavy_VTOL_V4_Handoff_NEW.zip` and `AoMW_RDT12_Claude_Handoff_NEW.zip`. Import only model sources, manifests and approved review images; leave out the RDT-12's `06_history_DO_NOT_IMPORT` and its branded concept sheets. Rebuild the Glaive with its own exporter on this machine. Confirm all three sizes. | Small | — |
| HAV-01 | **Rebuild the Heavy VTOL and the RDT-12 in the Godot renderer.** New overlay models with their own ids; the locked renderer files do not change. Eight facings, 1x and `@2x`, shadows. Compared with the approved preview images, facing by facing. | One slice | HAV-00 |
| HAV-02 | **Make them read at game size.** The fixes in the table above: Glaive wingtips, VTOL contrast, RDT-12 military cues and orange. One sheet per unit at 1x on light, dark and night ground, approved by the owner before HAV-03. | About half a slice | HAV-01 |
| HAV-03 | **Full animation sets.** Idle, move, turn, work, damaged and death for each, to `docs/g12/MOTION12_CONTRACT.md`, with team masks and a separate effects layer. Glaive: lift, hover, orbit, bank, cannon, each rail, decoys, landing. VTOL: gear, ramp, pods, bays, turrets. RDT-12: wheels driven by distance, steering, side door, rear doors and ramp. `anim12_check.gd --motion` on all three. | One slice to multi-slice | HAV-02 approved |
| HAV-04 | **Definitions.** Stats, costs, stage and producing building for all three, anchored to existing units: the Dropship (1400 hp, 1800/600/400, stage 9, airfield, `content/g5/air.json:188`, `:509`), the APC (520 hp, speed 3.8, 280/120/60, `content/g4/units_g4b.json`). The proposal goes to the owner before any data is written (decision 15). | Small | HAV-00 |
| HAV-05 | **Glaive in the game.** An orbit attack order that keeps the nose on one target; four missiles counted one by one; decoys; hover and landing. Human A AI use. | One slice | HAV-03, HAV-04 |
| HAV-06 | **The Dropship upgrade.** The Heavy VTOL as the later version of `a_vtol_dropship` (decision 16). Infantry only: a load order on a vehicle is refused with the reason shown. Troops walk up and down the rear ramp. A carried soldier is counted once at every moment, including in a save made mid-load. | One slice | HAV-03, HAV-04 |
| HAV-07 | **RDT-12 in the game.** Twelve foot seats through the existing transport rules (`cargo_slots`, `cargo_accepts`), load and unload orders, no attack order. Human A AI uses it behind the front, not in an assault. | About half a slice | HAV-03, HAV-04 |
| HAV-08 | **Checks and close-out.** Human A only. Saves mid-orbit, mid-load and mid-unload resume with an identical hash. Old saves with a VTOL Dropship load and play on. The G14-off hash is unchanged. Tick time before and after. | Small | all |
| HAV-P1 | **Practice match.** Human A against the Machine on a real map, day and night: a Glaive orbit attack, a Heavy VTOL landing a full load of infantry, and an RDT-12 run to a rally point. | Small | all |

**Size:** about 6.5 one-slice units by the same counting. This is my estimate, not reviewed.

### Slice H2: replaced by B3

H2 planned the first, 9 m Mastodon for ordinary troops and supplies. On 2026-12-23 the owner made it an 11.5 m Blackline vehicle, and on 2026-12-24 chose that only Blackline rides in it. Items MST-00 to MST-06 are dropped; BLK-08 and BLK-12 take their place.

### Slice H3: the Rocket Buggy

| ID | Build item | Size | Depends on |
|---|---|---|---|
| RKB-00 | **Bring the model in.** The approved model and motion files are already in `g14/vehicles/rocket_buggy/model/`. Check them against the hashes on the design page and move what the build needs to `tools/art/`. | Small | — |
| RKB-01 | **Every clip as game sprites.** All eight facings, 1x and `@2x`, with team masks, shadows and a separate effects layer. The rocket mount is a separate part, so it aims while the buggy drives. The repair soldiers are redrawn as Human A infantry, and so are the reload soldiers if decision 23 keeps them. `anim12_check.gd --motion` passes. | One slice | RKB-00 |
| RKB-02 | **Make it read at game size.** One sheet at 1x and `@2x` on light, dark and night ground, beside the Recon Car and a rifleman, with team colour that is easy to spot. The owner approves it with the new clips before RKB-04. | Small | RKB-01 |
| RKB-03 | **Definition.** Name, stats, cost, stage and producing building. Anchored to the Armored Recon Car (300 hp, speed 4.6, 260/110/40, motor pool, `content/g5/units_g5.json:68`, `:702`) and the MLRS (480 hp, speed 2.6, range 22, 12 rockets, 30 s reload, 650/220/240, stage 8, motor pool, `content/g6/defs_units_g6.json:7`, `:71`, `:108`). The proposal goes to the owner before any data is written (decision 22). | Small | RKB-00 |
| RKB-04 | **The Rocket Buggy in the game.** Move, turn and aim the mount; fire while driving (owner, 2026-12-22); a 20-rocket salvo in which each rocket is counted, flies and lands on its own; reload; sounds. EMP shutdown, damage, field repair, death and wreck play from real events. | One slice | RKB-02, RKB-03 |
| RKB-05 | **Its own controls.** Fire a salvo at a unit or a spot on the ground, hold fire, and reload now, each with a button and a right-click order where one fits. The card shows rockets left and reload progress. Human A AI fires, pulls back and reloads. | About half a slice | RKB-04 |
| RKB-06 | **Checks and close-out.** Human A only. Saves mid-salvo, with rockets in the air and mid-reload resume with an identical hash. The G14-off hash is unchanged. Tick time before and after, with many buggies firing at once. | Small | all |
| RKB-P1 | **Practice match.** Human A against the Machine on a real map, day and night: a group of buggies drives in, fires, pulls back, reloads and returns, and one is destroyed. | Small | all |

**Size:** about 4 one-slice units by the same counting. This is my estimate, not reviewed.

### Slices F1 to F5: the war frigate

Built last in G14, on the owner's choice (2026-12-25). The items, sizes and approved numbers are on the [plan page](g14/war_frigate/PLAN.md).

| Slice | What can be played after it | Size |
|---|---|---|
| F1 | The ship flies over a map, has six parts, can be crippled, repaired and wrecked | about 4.75 |
| F2 | The 80 rotary guns, the main guns and the shield | about 2.75 |
| F3 | Launch wave, Anvil and infantry drops | about 3.25 |
| F4 | Landing, the great ramp, forward base, supply ships | about 3.75 |
| F5 | Orbital strike, tractor beam, price and building steps, small maps, computer players that can fight it | about 4 |

**Needs first:** Stage 13 and its units, which are not scoped yet; the Blackline building and dropship (BLK-04, BLK-15); the Skyforge (AWG-03); the Anvil from G13 (ANV-03); the Heavy VTOL (HAV-06). The approved plan seats 24 soldiers in the Heavy VTOL, which answers the seat part of decision 15.

**Size:** about 18.5 one-slice units, on top of the G14 total given under slice A4. This is my estimate, not reviewed. Its five open questions are on the plan page.

## Loose ends from the package's own reviews (MCH-04)

All 14 passed both checkers in the final run. The independent reviewer's first pass gave 13 "accept with notes" and one reject (Mantlet, for blank team masks, since fixed). After the fix pass the second reviewer found 26 fixed, 3 partly fixed, 1 not fixed and no regressions. A second round of fixes on four units was then checked by the orchestrating agent only, not by a separate reviewer (`g14/machine/RUN_STATUS.md`).

| Unit | What the second reviewer found | State after round 2 |
|---|---|---|
| Grinder | Detonate: the leg does not shear or fold; the frames are nearly unchanged from the first version (NOT FIXED) | Redone in round 2; not independently checked |
| Borer | Bunker breach: the Borer does not back out; its body stays in place across the last three frames (PARTLY) | Redone in round 2; not independently checked |
| Jammer | Jam a building: the target's barrel has no readable droop (PARTLY) | Redone in round 2; not independently checked |
| Mantlet | Bash: the backward-pointing cone spears are still there, so the rams still read as spears (PARTLY) | Redone in round 2; not independently checked |

Cross-roster notes from the first review (`g14/machine/ROSTER_REVIEW.md`); the fix pass addressed the mask and sharp-edge items, and the rest were left as notes:
- Outlines close at game zoom: Borer and Grinder; Rift and a landed Mantis (and the existing Vault Spider); Harrower and a packed Relay.
- The Drillfang, Grinder and Borer tunnel mounds look the same, so a player cannot tell which unit is tunnelling.
- The Jammer's violet is a colour no other Machine unit uses. The Wasps are mostly amber and the Mantis is the palest unit.
- Not every set was opened on every facing by the reviewers; each review file lists what was not opened.

## Owner items left open by the air wing package

The final independent review (`g14/airwing/FINAL_REVIEW_M5.md`) passed every art and design item. Its one blocking gap was the package's README file index. The package says the index was rebuilt from the delivered files and hashed on the owner's PC. Its last ledger line records an image check of the Downloads copy that found every image byte-identical (`g14/airwing/LEDGER.md`). AWG-00 checks the hashes again. The package lists these items as the owner's, and none blocks the import (`g14/airwing/HANDOFF.md`, "Owner decisions still open"):
- **Landing spots.** Only the Overlord got a bigger pad (32 m). The Zenith is 31.8 m but keeps a 12 m spot, and 13 of the 20 have a spot smaller than their measured size (decision 12).
- **Art as drawn on the approved pages:**
  - The Skyforge runway ends in a blunt cut about 20 m past the touchdown zone.
  - The Overlord's fans do not turn.
  - The Veil lays smoke on every move frame.
  - The Stonefall pod's back-blast fan shows in every cell.
  - The Zenith's re-entry sheath is a bold orange plate fan, its three main nozzles burn only in attack cells, and its wing-bay doors open only in the animation.
  - The Meteor's point defence fires forward only, and its belly doors are hard to see from the camera.
  - The Canopy's hover shows one small pale shimmer spike.
- **Team colour.** The reviewers accepted extra team panels on the Ravager wing roots, the Swiftlance, the Pinpoint and the Stonefall and Meteor pods.
- **The run's defaults the owner can overrule:**
  - `size_m` is the measured model.
  - The capstone landing spot grew from 28 to 32 m.
  - The Skyforge's non-upgrade states use the level-1 look, so `upgrade_N` plays as the level-N idle.
  - The airfield art is fixed at level 3.
- **Text clean-up.** Unit `_note` strings and the spec's size lines still quote sizes from before the measurement; `size_m` is the one to trust (AWG-02).

## Open owner decisions (not answered)

| # | Item | Question | Default until the owner answers |
|---|---|---|---|
| 1 | MCH-03 | Which stage does each of the 14 unlock at, and which Machine building makes it? G14 adds Stages 1-6 and 11-13; the package sets no stage. | None. A proposal goes to the owner first. |
| 2 | MCH-03 | Six of the new units overlap units already in the game: Borer and the Burrower, Grinder and the Sapper, Wasps and the Drone Swarm and Micro Drone, Pavise and the Shield Drone, the Relay unit and the Relay Lattice and Coordinator Node, the Jammer unit and the Jammer Obelisk and EW Node (`g14/machine/HANDOFF.md:65-69`). Replace, keep both, or merge? | Keep both; the new units were each drawn to read as different from the old one. |
| 3 | MCH-03 | The Machine already has a Juggernaut (`m_juggernaut`), the same name as the new Human A walker. Rename one? | **ANSWERED by the owner, 2026-12-10:** the Machine unit is renamed, and in G13, not here (`G13_SCOPE.md`, JUG-00 and decision 22). The new name is Behemoth; G14 uses it. |
| 4 | MCH-06 | Which units are "heavy walkers" with parts that can be torn off? The designs name the Juggernaut. | The Human A Juggernaut and every unit in a mech or heavy-walker role; settled with the numbers. |
| 5 | MCH-04 | The four round-2 fixes and the cross-roster notes: accept as built, or redraw? | Accept as built; the owner approved all 14 after they were recorded. |
| 6 | MCH-13 | Does "hacks and swarms need a Relay nearby" apply to the Machine's existing swarm and hacking units, or only to the new ones? | Only the new ones, so nothing that works today stops working. |
| 7 | MCH-15 | What gives Human A an EMP? | Whatever EMP source the game has when G14 starts; if there is none, one is proposed with the numbers. Not checked for this plan. |
| 8 | Order | Do the Machine units come first in G14, or after the stage bands? | **PARTLY ANSWERED by the owner, 2026-12-24:** Blackline (B1-B5) is built first. After it, the default stands: M1, then A1, then the rest, since their art is done and the Machine units answer G13's Human A additions. AWG-02 needs MCH-03's ids and AWG-09 needs the burrowers and signal units. |
| 9 | AWG-02 | Every air wing number is paper balance, set by the run's designer against an existing unit, and no owner number exists. Load them as the first pass, or review them first? | Load as the first pass behind the G14 switch; the owner judges them in AWG-P1. |
| 10 | AWG-02 | The air wing's stages (near-future 8-9, sci-fi and DLC 10) are the run's defaults. G14 adds Stages 11-13: move the sci-fi, capstone or DLC aircraft up? | Keep 8-10 until the stage bands are scoped. |
| 11 | AWG-11 | The new Overlord replaces the G12 Overlord (`a_overlord`). Replace it, or keep both? | Replace for new matches; old saves keep the old one (rule 2). |
| 12 | AWG-03 | Landing spots: should every aircraft's spot match its measured size, including the Zenith at 31.8 m? | Yes, once `airfield.gd` reads `size_m`; the measured size wins. |
| 13 | AWG-12 | The DLC aircraft are gated on a space expansion and have no orbit layer. Does G14 open the Orbital Gantry? | No. The Gantry stays shut until a space expansion exists. The designs and art are kept. |
| 14 | Owner items | The art items, team-colour workarounds and run defaults listed above: accept as built, or redraw? | Accept as built; the owner approved every concept and the reviewers accepted the sprites. |
| 15 | HAV-04 | What do the three vehicles cost, which stage unlocks each, where is each built, and how many infantry does the Heavy VTOL seat? | None. A proposal goes to the owner first, with at least 16 seats. |
| 16 | HAV-06 | The Heavy VTOL carries no vehicles; the current VTOL Dropship carries 3. Does the current one stay buildable for vehicles once the Heavy VTOL is unlocked? | **ANSWERED by the owner, 2026-12-22, for now:** "keep both.... for now". Both can be built, and existing Dropships are not converted. Ask again before the current one is ever retired. |
| 17 | Order | When does slice H1 run? | After A1, since it needs nothing from the later slices. |
| 18 | MST-00 | Does the owner hold the rights to the picture the Mastodon was modelled from? | **CLOSED by the owner, 2026-12-22:** "stop asking". Rights were neither confirmed nor denied. It no longer holds up the build; do not ask again. |
| 19 | MST-03 | What does the Mastodon cost, which stage unlocks it, where is it built, and how many troops and supplies does it carry? | **REPLACED, 2026-12-24:** it is a Blackline vehicle: stage 10, built at the Blackline building, Blackline only. Its price is part of decision 26. |
| 20 | MST-05 | The approved cargo clip loads two crates. Does the Mastodon carry supplies in the game as well as troops? | Answered "both" on 2026-12-22; **REPLACED by the owner, 2026-12-24:** Blackline only. |
| 21 | Order | When does slice H2 run? | **CLOSED:** H2 is replaced by B3. |
| 22 | RKB-03 | The Rocket Buggy: Human A? What is its final name, what does it cost, which stage unlocks it, where is it built, can it fire on the move, and is the proposed job right? | Human A, like the other new vehicles. No default for the rest; a proposal goes to the owner first. Firing on the move is **ANSWERED by the owner, 2026-12-22:** "yes it can fire while moving". |
| 23 | RKB-01 | The approved reload clip has two soldiers swapping the pods. Do they really come out in a match, or does it reload another way? | They come out, only while it is reloading and standing still. |
| 24 | Order | When does slice H3 run? | After H1. |
| 25 | BLK-04 | Names for the building, the truck, the dropship, the medical helicopter, the ore truck, the ore trailer, the ore bin and the rack tower? | None set. Suggested: Blacksite (building), Coldline (truck, for its false fridge unit), Skyline (dropship), Guardian Angel (helicopter). |
| 26 | BLK-03 | What does each Blackline unit cost, and how long does it take to build? | None. A proposal goes to the owner first. The owner chose "very expensive" and no cap. |
| 27 | BLK-07 | What happens to a robot that runs out of power or ammunition? | It never dies from it: it slows down and stops sprinting, and fights with pistol and knife. |
| 28 | BLK-03 | What do an EMP and hacking do to Blackline? | The same as to other Human A robots, with nothing extra; the owner was offered a special weakness and did not pick it. |
| 29 | BLK-01 | Which of the 92 single-robot clips become game animations? | Everything a robot does in a normal match. Rare ones, such as window crashes and wire crawls, come in where the map has a use for them. |
| 30 | BLK-19 | How much ore does each weapon take, and what do the ore truck, the ore trailer, the ore bin and the rack tower cost? | None. A proposal goes to the owner with BLK-03. The loads (10, 40, 120) are set by the owner. |
| 31 | BLK-04 | May a player own more than one Blackline building, and so double its vehicle limits? | Yes. The owner set the limits "per building". |

## Not in this document yet

Stages 1-6 and 11-13 for each faction, the UNDERSTRIKE stage bands, the maglev gate move, modular tech and retrofit for the other factions, the mod SDK and content pipeline, the remaining Forge engines and the XENOGENESIS capabilities. They are G14 by the sources above and need their own scoping pass before G14 starts.

[Development roadmap](ROADMAP.md) · [G13 scope](G13_SCOPE.md) · [G13.1 scope](G13_1_SCOPE.md) · [Machine units package index](g14/machine/HANDOFF.md) · [Air wing package index](g14/airwing/HANDOFF.md) · [Heavy VTOL notes](g14/vehicles/heavy_vtol/README.md) · [Blackline design](g14/blackline/DESIGN.md) · [Rocket Buggy design](g14/vehicles/rocket_buggy/DESIGN.md) · [War frigate plan](g14/war_frigate/PLAN.md)
