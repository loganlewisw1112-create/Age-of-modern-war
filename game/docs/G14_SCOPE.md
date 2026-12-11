# G14 "All Thirteen": scope, started with the Machine units

**Status:** STARTED 2026-12-10. This is not a full G14 scope. It holds two things: what the existing documents already assign to G14, and a complete plan for the 14 new Machine units the owner approved on 2026-12-10. The rest of G14 (Stages 1-6 and 11-13 for every faction, the mod SDK, the Forge and XENOGENESIS work) is listed from its sources below and is not yet planned in slices. Nothing is built.
- **Order:** G12 → G13 → G13.1 → G14 (`ROADMAP.md:15`). G14 starts after G13.1 closes.
- **Machine units:** the owner asked for the Machine unit handoff to be folded into the G14 plan on 2026-12-10 ("fold the g14 machin units (all plans) into g14 scope/plan seamlessly"). Their art is finished and approved ("they are all approved", 2026-12-10 12:01 PT, `g14/machine/RUN_STATUS.md:43-44`). No unit definitions, stats, costs or game code exist.
- **What is in the repo:** only the written plans, under `g14/machine/`. The package itself (sheets, masks, GIFs, generators, checkers) is in the owner's `Downloads\NEW handoffs\G14_Machine_Units_Handoff\` folder until MCH-00 imports it.
- **What is mine:** the item breakdown, sizes, the grouping into four slices and the defaults in the open decisions. None of it has been reviewed.

## Sources

- [Roadmap G14 section](ROADMAP.md) ("All Thirteen").
- [G13 scope](G13_SCOPE.md): its "Moved out of G13" and "Left for later" lists name what G13 hands to G14.
- Machine units: [package index](g14/machine/HANDOFF.md), [roster and required animation sets](g14/machine/shotlists.json), one design doc per unit (`g14/machine/<id>.md`), [designs for the nine queued units](g14/machine/DESIGNS_QUEUED_UNITS.md), [fix list](g14/machine/FIXES.md), [second reviewer's check of the fixes](g14/machine/FIXPASS_REVIEW.md), [cross-roster review](g14/machine/ROSTER_REVIEW.md), [run status and what was not checked](g14/machine/RUN_STATUS.md).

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

## Rules carried into this work

These are the owner's standing rules as G13 records them (`G13_SCOPE.md`, "Rules that apply to every item"). They apply here unchanged.

1. **Identical replays, and G14 off means the old hash.** Integer accounting, loops in ascending id order, no world random source in automation. New definitions change the content hash, so they load only when the match turns them on.
2. **Old saves load and play on.**
3. **The Machine never builds bunkers.** It "can raid, occupy, loot, sabotage and destroy bunkers, never build them" (`ROADMAP.md`, merge decision 2). The Borer's bunker breach is a raid. It never gives the Machine a bunker, a link or a network, and the Machine destroys food, water and medicine but never loots or uses them (G13 decision 16).
4. **Hidden means untargetable.** A bunker, link or portal the Machine has not found cannot be targeted (G13 DEF-04, INT-01). The Borer may only breach a bunker its side has found.
5. **Art.** Unique outlines, true size, every unit and moving part animated to `docs/g12/MOTION12_CONTRACT.md` and checked by `tools/art/anim12_check.gd --motion`. That check has not been run on these 14 units. Reviews show only the current design.
6. **Controls fit the unit** (owner, 2026-12-10). The Machine is also a playable faction, so each of the 14 gets its own command card and right-click orders for its real job. A unit is not done while it shows no order for the thing it exists to do.
7. **Measure before any speed claim.** Per-system tick time before and after, on the shared bench G13 builds (PERF-01).

## Build items

Four slices. The first makes the art loadable and playable as plain units; the next three add the systems the designs need. No slice starts until the owner says so.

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
| 8 | Order | Do the Machine units come first in G14, or after the stage bands? | First, since their art is done and they answer G13's Human A additions. |

## Not in this document yet

Stages 1-6 and 11-13 for each faction, the UNDERSTRIKE stage bands, the maglev gate move, modular tech and retrofit for the other factions, the mod SDK and content pipeline, the remaining Forge engines and the XENOGENESIS capabilities. They are G14 by the sources above and need their own scoping pass before G14 starts.

[Development roadmap](ROADMAP.md) · [G13 scope](G13_SCOPE.md) · [G13.1 scope](G13_1_SCOPE.md) · [Machine units package index](g14/machine/HANDOFF.md)
