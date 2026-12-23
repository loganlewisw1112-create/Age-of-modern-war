# BEYOND CIVILIZATION — owner-approved master DLC design
Status: approved design, 2026-11-27; not implemented, not a frozen gate. Read [Campaign Vision](CAMPAIGN_VISION.md), [Next-generation GDD](NEXTGEN_SIMULATION_GDD.md), [Roadmap](ROADMAP.md), [XENOGENESIS](XENOGENESIS.md), [Myrieme Forge](MYRIEME_FORGE_INTEGRATION.md), [Universe and civilizations](INTERSTELLAR_UNIVERSE.md) and [delivery plan](DLC_DELIVERY_PLAN.md).

## Product contract
Offline single-player civilization expansion of the existing Godot/Rust RTS; compatible owned content extends G18 online Skirmish. Inspiration: Elite Dangerous, Starfield, No Man's Sky and the expansive outer-system atmosphere of Star Wars Outer Rim; original setting, not borrowed IP. Build, discover, acquire, fight, upgrade, expand. Deep simulation is invisible by default. Selection, right-click, groups, build/train/research and direct tactical intervention remain the primary controls. Delegate routine work; no mandatory language puzzles, piloting, docking, refueling, scanning, taxes, population administration, component engineering or diplomatic paperwork. Avoid repetitive quests, forced notifications and artificial punishment for success. Every system must demonstrate gameplay value or be simplified.

## Expansion boundary and continuity
UNDERSTRIKE is a planned unimplemented base-game addition, not DLC. DLC 1 (Space Expansion, existing G19) unlocks one home star system: Earth, orbit, Moon and further planets/moons, stations, shipyards, belts, colonies and existing arrival war. Preserve all existing authored aerospace milestones and six hull rosters (Human A 21, Human B 22, Machine 24, Coalition 22, Vhessar 21, Unbound 19); no additional DLC. DLC 2 (Beyond Civilization, working title) opens remaining 49 systems across seven authored regions, including four further Core systems. Finite universe, no procedural expansion beyond boundary. G20 follows G19; full XENOGENESIS and Myrieme Forge integration must be accepted by G17 exit (before G18 and G19). Ownership unlocks access, not free technology or resources. Continue existing save; base campaign outcome directly sets player assets, surviving factions, territorial control, tech, alliances, rivalries, infrastructure and starting crises. Preserve Purge/Restore/Merge/Fall and arrival Repel/Viceroy/Alliance/Lost outcomes and their consequences; no story rewrite. Existing 13 stages remain unchanged; aerospace/interstellar capability milestones separate. Campaign personally played battle rule remains; delegation of battles in Living World/skirmish, routine assistance in campaign. New DLC factions fully playable upon ownership in Skirmish only; never switch to them in Campaign/Living World. AI encounters, trade, salvage and alliances permitted.

## Decision register (26/26)
| ID | Approved requirement |
|---|---|
| 01 D | Grounded and exotic science fiction, evolving civilizations, simple addictive RTS. |
| 02 A→B | One star system DLC 1; interstellar expanse DLC 2. |
| 03 A+D | Authored finite geography; procedural detail and dynamic history; campaign-dependent start. |
| 04 A+B | 40–60 systems initial target, planning baseline 50. |
| 05 D | Persistent suitable planetary surfaces; authored sites plus deterministic terrain; landing, building, exploring, combat; delegate surveying/management. |
| 06 D+ | New species alongside existing Vhessar/Unbound; one new XENOGENESIS director and full Forge support. |
| 07 D | Autonomous biological, cultural, political, economic, military and tech evolution; credible constraints, bounded proliferation. |
| 08 D | Detection, reconnaissance, identification, interpretation and first contact; variable by species, bypass unnecessary steps, delegate. |
| 09 D | Direct or one-click fleet travel, encounters, automated logistics, propulsion progression, gateways and safe time acceleration. |
| 10 D | Evolutionary warfare within XENOGENESIS; distinct biological/synthetic/conventional/exotic units, bounded modular tech, salvage and hybridization. |
| 11 D | Autonomous flora/fauna, predator-prey, migration, reproduction, invasive species, ecological collapse/recovery and research. |
| 12 D+A | Full geopolitics with simple allied/friendly/neutral/hostile UI; trade, alliance, war, assistance, delegate. |
| 13 D | Living economy, trade, industry, colonization, scarcity, blockades and recovery; familiar gather/build/produce. |
| 14 D | Authored and causal emergent events coordinated with Dynamic World Director; no arbitrary spawning or forced participation. |
| 15 D | Ancient civilizations, ruins, buried facilities, dormant powers, research races and lost tech; Forge + UNDERSTRIKE. |
| 16 D | Independent research trees, discoveries, reverse engineering, cooperative exchange and technology prerequisites; optional research priorities. |
| 17 D | Megacities, orbital habitats, shipyards, defenses, elevators, stellar collectors and gateways, constrained by engineering/resources. |
| 18 D | Hierarchical command from interstellar to tactical; direct control where supported; one-click objectives and takeover. |
| 19 D | Interstellar, orbital, atmospheric, surface and subterranean combat; conserved forces/logistics, coordinated invasions. |
| 20 Custom | Owned new DLC factions fully playable in Skirmish only; not Campaign/Living World. |
| 21 D | Quick presets plus optional full skirmish customization: environments, tech, factions, teams, events, wildlife, victory and scale. |
| 22 D+ | Campaign outcome directly determines DLC/Living World start; save continuity; organic access progression. |
| 23 D | Hierarchical persistent simulation; no disappearing entities or duplicate resources; offline. |
| 24 D | Adaptive, imperfect intelligence; configurable challenge; no default cheats or artificial disasters. |
| 25 D | Forge 15 engines + 8 adapters, offline runtime; one new director sharing authoritative systems. |
| 26 D | Phased internal development; complete polished expansion release after validation. |

## Gameplay loops
Explore: select destination, dispatch fleet, investigate interesting signals or delegate. Travel uses validated propulsion/range, supply and routes; contact can change plans, no forced minigame. Colonize: select suitable site and development priority (resource, industry, defense, science, civilian or balanced); validated construction, crews and logistics execute. Discover: research artifacts automatically, compete for sites, unlock meaningful capabilities. Warfare: issue defend/invade/conquer orders, assemble forces, coordinate orbital and surface actions, intercept supplies, capture or destroy infrastructure; jump into tactical RTS anywhere supported. Diplomacy: clear relations and high-level offers; AI negotiations constrained by knowledge, history and resources. Research: choose tech or broad priority, auto allocate; foreign tech requires compatible tooling, materials and knowledge. Engineering: place project, fund and supply, delegate construction; inspect or defend site. No mandatory micro for any loop.

## Skirmish
Owned faction rosters immediately unlocked; no campaign gate. Existing customizer expanded with legal map/domain combinations, independent stages/tech/resources/team/difficulty, wildlife, events and victory. Presets Classic RTS, Alien Invasion, First Contact, Planetary Conquest, Fleet Warfare, Civilization Wars, Survival Outpost and Total Sandbox. Save scenarios; optional advanced settings; quick launch. Major and minor factions require full coherent playable roster where introduced as playable; historical precursor remnants not automatically a playable faction. No unsupported start quietly substituted.

## Approved finalization components
1. Five initial major powers (two existing + three new), three minor/emerging concepts, one precursor (the hive concept was removed 2026-12-22, its role now filled by the Blight in G19); the other seven archetypes covered; minors can rise. Canon names pending Forge and review.
2. Seven regions, fifty-system baseline including home; fixed stellar layout, evolving politics, varied density; exact catalog/coordinates/planet inventories pending.
3. Full Forge production/runtime across both DLCs; all 15 engines and 8 adapters; universal integration where useful.
4. One XENOGENESIS director, 20 logical subsystems; shared authoritative state with existing four.
5. Full documentation, dependency-driven delivery, acceptance gates; protect current base-game work.

All designs above approved; specific names, faction unit definitions, system inventories, engineering budgets and content production remain pending. No implementation or testing is implied.


## 2026-11-27 — Authoritative expansion integration

DLC 1 = Space Expansion (G19); DLC 2 = Beyond Civilization (G20). UNDERSTRIKE is integrated base game. True Dynasty is the primary earned progression from Inheritance through Living World and both expansions, preserving the same civilization history. Independent preset/custom starts in either owned DLC are separate saves, never modifying Dynasty; DLC 1 standalone can continue to DLC 2. New DLC factions playable only in Skirmish. Existing campaign battle rules, endings, arrival war, rosters and current gate statuses are protected. All new work is planned, not implemented.

DLC 2 inherits all consequential DLC 1 state: colonies, fleets, commanders, research, artifacts, activated mysteries, delayed signals, political relationships and conflicts. Independent starts initialize compatible history in separate saves. Existing 50-system scope, six gameplay phases and all existing rosters remain.

[SPACE EXPANSION GDD](SPACE_EXPANSION_GDD.md) · [STELLAR SYSTEM BIBLE](STELLAR_SYSTEM_BIBLE.md) · [EXOTIC RESOURCE BIBLE](EXOTIC_RESOURCE_BIBLE.md) · [SPACE TECHNOLOGY ARCHITECTURE](SPACE_TECHNOLOGY_ARCHITECTURE.md) · [DYNAMIC SPACE ENVIRONMENT](DYNAMIC_SPACE_ENVIRONMENT.md) · [HIDDEN CHRONICLE](HIDDEN_CHRONICLE.md) · [AUTONOMOUS SPACE COMMAND](AUTONOMOUS_SPACE_COMMAND.md) · [SPACE EXPANSION DELIVERY PLAN](SPACE_EXPANSION_DELIVERY_PLAN.md)


## Corrected owner-approved execution sequence

Owner-approved sequence: G11–G17 full XENOGENESIS and Myrieme Forge integration and acceptance → G18 Online Multiplayer & Final Base Game → G19 Space Expansion → G20 Beyond Civilization (DLC 2). All 20 XENOGENESIS subsystems and full Myrieme Forge production/runtime integration (15 engines, eight adapters) must be implemented, integrated, tested and accepted by G17 exit (before G18 and G19), not merely prototyped. G20's actual interstellar gameplay and content development follows G19. G11–G17 validation may use bounded representative fixtures; it does not require the full G20 universe to be produced or exposed. DLC 2 runtime entitlement boundaries remain intact. No implementation or gate completion claimed.


## G11–G17 integrated system development — current owner authority

Owner-approved execution: distribute XENOGENESIS and full Myrieme Forge implementation/integration across G11–G17, with full acceptance required to close G17. G18 Online Multiplayer & Final Base Game → G19 Space Expansion → G20 Beyond Civilization follow in order. Pre-G18 prerequisite remains mandatory but is satisfied at G17; no standalone checkpoint after G19. G20 actual interstellar gameplay and production universe content remain after G19; representative fixtures validate all systems beforehand. Entitlement boundaries and existing gate scopes remain protected; no implementation or completion claimed.

| Gate | Assigned system work |
|---|---|
| G11 | Shared stable IDs, versioned persistence, event ledger, bounded scheduler interfaces, Forge package/schema and independent tool foundation; reuse existing contracts. |
| G12 | Forge language generation and communication foundations; XENOGENESIS species, ecology, population and environment contracts; representative offline fixtures. |
| G13 | Integrate resource, settlement, ecology and archaeology interfaces with underground discoveries; Forge ancient scripts, naming and historical language data; preserve UNDERSTRIKE faction restrictions. |
| G14 | Complete remaining Forge production engines and adapters against faction/stage content; develop XENOGENESIS civilization, economic, political, military, research and engineering capabilities using representative species and factions. |
| G15 | Integrate campaign history, generational state, linguistic evolution, communication, first-contact and archaeological interpretation; protect campaign secrets and personally played battle rules. |
| G16 | Complete outstanding XENOGENESIS subsystems and Forge integration; harden deterministic cross-director arbitration, persistence, performance, offline packages and representative stress tests. |
| G17 | Mandatory full completion and acceptance: all XG-01–20 subsystems, all 15 Forge production engines, all eight integration adapters, lightweight offline runtime, full interoperability with the four existing directors, save/load, entitlement, determinism, performance and regression evidence. No deferral of system capabilities to G18/G19/G20. |


**Current gate authority:** G17 Living World and full XENOGENESIS/Myrieme Forge acceptance → G18 Online Multiplayer & Final Base Game → G19 Space Expansion (DLC 1) → G20 Beyond Civilization (DLC 2). Both DLCs begin only after the base game is complete. No runtime changes or gate completion claimed.


## G18 current approved design authority

G18 is final base-game completion: internet multiplayer, independently owned open-source gaming platform, Last Protocol co-op, Skirmish co-op/PvP, DEAD SECTOR (PATHOGEN), and SUBTERRANEAN WARFARE (DEEPWAR). Inheritance and Living World remain strictly offline solo. UNDERSTRIKE is an integrated Human A gameplay branch, not a separate expansion; dedicated warfare scenarios reuse it. New modes preserve existing faction rights, use traditional RTS controls and have no individual soldier-follow cameras. XENOGENESIS and Myrieme Forge must be fully accepted by G17. G19 Space Expansion and G20 Beyond Civilization follow G18 acceptance; civilization continuations remain offline, compatible owned expansion content extends Skirmish only for new playable DLC factions. No mandatory platform login offline, no Steam dependency. All G18 additions planned, not implemented.

[G18 MASTER GDD](G18_MASTER_GDD.md) · [G18 ONLINE MULTIPLAYER](G18_ONLINE_MULTIPLAYER.md) · [G18 OPEN GAMING PLATFORM](G18_OPEN_GAMING_PLATFORM.md) · [DEAD SECTOR GDD](DEAD_SECTOR_GDD.md) · [PATHOGEN DIRECTOR](PATHOGEN_DIRECTOR.md) · [SUBTERRANEAN WARFARE GDD](SUBTERRANEAN_WARFARE_GDD.md) · [DEEPWAR DIRECTOR](DEEPWAR_DIRECTOR.md) · [G18 DELIVERY PLAN](G18_DELIVERY_PLAN.md)


## Expanded gameplay design integration — 2026-11-27

DLC 2 follows G19; compatible shared systems adapt to entitled interstellar content only, no new systems/regions/factions implied by this update. XENOGENESIS and Forge acceptance by G17 unchanged, no new directors.

[Expanded master](EXPANDED_GAMEPLAY_MASTER_GDD.md) · [Integrated delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md) · [Shared scenario engine](DYNAMIC_SCENARIO_ENGINE.md). No implementation or gate completion claimed.

## G21 — Beyond Evolution extension (2026-11-27)

G20 finite canonical starting universe and inherited civilization rules remain; G21 adds runtime artificial systems and civilization seeding only after G20 acceptance. Planned only; no runtime or frozen gate changes. This additive scope supersedes earlier two-DLC-only roadmap wording where applicable, not earlier mode restrictions. [Master GDD](BEYOND_EVOLUTION_GDD.md) · [Architecture](BEYOND_EVOLUTION_ARCHITECTURE.md) · [Delivery](BEYOND_EVOLUTION_DELIVERY_PLAN.md).

## Frontier integration amendment — G19 and G20
G19: habitat patches, environmental construction constraints, initial extraterrestrial populations, scientific survey/outpost objectives and discovery archive. G20: persistent territorial claims, contested corridors, regional species distributions, independent societies and automated expeditions. Use existing XG/Forge and shared ledger; no extra canonical systems, no changes to six hull rosters or arrival outcomes. G22 expands these foundations, not required for their functionality. [Hostile Frontiers](HOSTILE_FRONTIERS_GDD.md).

## Approved Phase III integration (2026-11-28)

Reuse civilization intelligence, modular templates, economy and logistics for interstellar scope. See [Phase III delivery](PHASE_III_INTELLIGENCE_DELIVERY.md), [intelligence architecture](AUTONOMOUS_INTELLIGENCE_ARCHITECTURE.md), [economic GDD](RESOURCE_ENERGY_INDUSTRIAL_GDD.md) and [template library](UNIVERSAL_TEMPLATE_LIBRARY.md). Planning only; no premature DLC implementation. Five general-purpose and two mode-specific directors total seven.
