# DLC delivery pipeline and release gates
Owner-approved direction 2026-11-27. No implementation started or tests run. Existing [roadmap](ROADMAP.md) and frozen gate contracts take precedence for current development; G10.1 wider regression remains open. G11–G17 base game includes full XENOGENESIS and Myrieme Forge acceptance by G17, followed by G18 Online Multiplayer & Final Base Game, G19 Space Expansion, and G20 Beyond Civilization. Dates not assigned. [Master design](BEYOND_CIVILIZATION_GDD.md).

| Workstream | Dependencies | Deliverable / exit criteria |
|---|---|---|
| P0 Base game | Current roadmap | Existing regression and milestone acceptance; UNDERSTRIKE integrated base-game work, campaign and Living World |
| P1 Shared foundations | Existing contracts and owner-reviewed future scope | Stable IDs, event ledger, versioned saves, deterministic scheduling, conservation, entitlement registry, hierarchical simulation, interfaces; no premature implementation |
| P2 Myrieme Forge (G11–G17, full acceptance by G17) | Approved independent tool design | 15 engines, versioned canonical packages, 8 adapters, offline runtime; golden tests and integration acceptance by G17 exit; parallel independent development permitted |
| P3 DLC 1 (G19) | G18 all four tracks accepted; P1/P2/P4 accepted | Home system, existing aerospace milestones/arrival war/six hull rosters, planet/orbit/ground interoperability, colony naming and language, outcome import, ownership/skirmish tests |
| P4 XENOGENESIS (G11–G17, full acceptance by G17) | P1, existing four directors, P2 interfaces | All XG-01..20 fully implemented and integrated, deterministic validation, cross-director arbitration and soak; full acceptance before G18 |
| P5 DLC 2 content (G20) | G19 complete; P2/P4 fully accepted | Seven regions, 50-system baseline, five major/three minor/one precursor concepts, canon-reviewed species/languages, complete playable rosters and authored locations |
| P6 Exploration slice | P3–P5 | Home-to-neighbor route, landing and RTS control, first contact, ancient discovery, save/load and delegation |
| P7 Civilization slice | P4–P6 | Autonomous ecology, diplomacy, economy, migration, research, engineering; distinct civilizations with credible evolution and constraints |
| P8 Warfare slice | P6–P7 | Interstellar/orbital/air/surface/underground battles; logistics, adaptive fleets and invasion/takeover |
| P9 Skirmish | Validated rosters and combat | Entitlement-aware full faction playability, presets, optional custom scenarios, legal starts, balance |
| P10 Integration/release | All applicable streams | Scale, offline, compatibility, content quality, gameplay simplicity and full polished release. No unfinished public DLC. |

Work in small dependency-driven vertical slices. Each implementation slice requires owner-reviewed GOAL, scope, acceptance contract, budget and tests before coding. Parallel tasks only with independent ownership and shared typed contracts; use existing agent rules/coordination board where applicable. Commit validated increments and preserve evidence; no claim of a shipped game build from documentation commits.

## Acceptance matrix (NOT RUN)
| ID | Test |
|---|---|
| DLC-01 | Base-only, DLC 1 only, DLC 2 entitlement/prerequisite combinations; no unowned runtime work, no unauthorized access; exact commercial dependency policy to be contracted |
| DLC-02 | Import each existing campaign ending, preserve assets/tech/territory/factions/relationships and arrival consequences; no forced restart; no arbitrary reset |
| DLC-03 | Preserve 13 stage IDs, authored campaign story and personally played battles; Living World delegation and takeover |
| DLC-04 | 50-system baseline and seven regions validated; one home system in DLC 1, remaining systems in DLC 2; fixed topology, finite boundary, varied meaningful content |
| DLC-05 | Landing/building/combat and persistent changes on suitable surfaces; hazard constraints and authored POIs |
| DLC-06 | Travel, supply, repair, route constraints, encounters and time acceleration; no duplication or bypass of critical events |
| DLC-07 | Every XG subsystem validated with isolated fixtures and cross-director integration; independent AI civilizations, imperfect intel and no default cheats |
| DLC-08 | Every Forge engine/adapter functional, deterministic, canon-locked, offline and accessible; no manual language requirement |
| DLC-09 | Ecosystems, populations, cultural evolution and diplomacy respect constraints; no runaway generation |
| DLC-10 | Economy, research, trade, engineering, capture and salvage obey prerequisites and conservation |
| DLC-11 | Multi-domain warfare and command handoff; losses, cargo, units and ownership conserved across fidelity transitions |
| DLC-12 | Owned new DLC factions fully playable in Skirmish only; no illegal Campaign/Living World switching; full roster parity and meaningful counters |
| DLC-13 | Quick-start and optional advanced customizer, legal environments, victory and independent difficulty |
| DLC-14 | Versioned saves/migrations, deterministic replay, RNG/event persistence and failure recovery; existing saves and modes regress |
| DLC-15 | Offline packaging and no required external AI/API/subscription; safe fallback for missing assets |
| DLC-16 | Profile active and distributed loads separately: tick latency, frame percentiles, CPU, RAM, save size/load, queue sizes, long soaks; budgets established on documented hardware before implementation lock |
| DLC-17 | Representative playtests: build/train/fight/explore/colonize using familiar RTS controls, delegate routine tasks, meaningful rewards and choices, no admin chores; simplify features failing fun/readability |
| DLC-18 | Canon and asset review: species, names, maps, tech, language, audio and licenses; no borrowed IP; no placeholders presented as finalized |
| DLC-19 | Complete release qualification, regression of existing modes, packaged build and reproducible evidence; no tests marked pass without evidence |

## Risks and open production work
Scope and performance: prototype one star-system transition and two independent alien powers before scaling. Content cost: modular validated roster/terrain/asset pipelines, not generic reskins. Save migration: stable IDs, transactional snapshots and regression fixtures. Director conflicts: one authoritative ledger and deterministic intent validation. Linguistic authenticity: independent tool implementation, non-acoustic adapter R&D, canon approval and fallback. Final species names, unit/building rosters, stellar catalog/coordinates/planet inventories and exact budgets remain production work; no fake completion. G20 assigned after G19; no additional DLC invented. Protect base-game delivery above all.


## 2026-11-27 — Authoritative expansion integration

DLC 1 = Space Expansion (G19); DLC 2 = Beyond Civilization (G20). UNDERSTRIKE is integrated base game. True Dynasty is the primary earned progression from Inheritance through Living World and both expansions, preserving the same civilization history. Independent preset/custom starts in either owned DLC are separate saves, never modifying Dynasty; DLC 1 standalone can continue to DLC 2. New DLC factions playable only in Skirmish. Existing campaign battle rules, endings, arrival war, rosters and current gate statuses are protected. All new work is planned, not implemented.

SP-01–15 and SP-QA-01–32 extend G19. Validate separate-save isolation and entitlement combinations, transactional import, canon compatibility and no unowned full simulation. Preserve existing pipeline and tests as planned.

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


## Expanded gameplay and creator authority — 2026-11-27

Expanded owner-approved design authority: eleven base-game experiences, including BLACK OPERATIONS (7), SIEGE WARFARE (7), CONQUEST (6), COMMANDER'S CRUCIBLE (7) and WAR THEATRE (7), in addition to the six existing/planned modes. Three shared systems (OPERATIONAL INTELLIGENCE, WORLD ARCHIVE, DYNAMIC SCENARIO ENGINE), procedural world/fortress generation, engineering templates, full scenario editor/SDK, free Workshop/Creator Store, complete replays/spectators/records, player experience, reusable platform and production readiness are integrated across G11–G18. G18 finalizes all base-game scope. Seven directors unchanged, no new director; no online Inheritance/Living World, no new official playable DLC factions outside Skirmish, Human A-only protected bunker/borer construction, no individual soldier-follow in new modes. Full XENOGENESIS and Forge acceptance at G17; G19 then G20 after G18. All planned, not implemented. Existing frozen scopes and G10.1 regression unchanged.

[Master GDD](EXPANDED_GAMEPLAY_MASTER_GDD.md) · [Delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md) · [Shared scenario engine](DYNAMIC_SCENARIO_ENGINE.md) · [Creator tools](CREATOR_TOOLKIT_AND_WORKSHOP.md) · [Platform](PLATFORM_PRODUCT_ROADMAP.md).

## G21 — Beyond Evolution extension (2026-11-27)

G21 release follows G20; see dedicated delivery plan. Existing G17 acceptance and G18–G20 ordering unchanged. Planned only; no runtime or frozen gate changes. This additive scope supersedes earlier two-DLC-only roadmap wording where applicable, not earlier mode restrictions. [Master GDD](BEYOND_EVOLUTION_GDD.md) · [Architecture](BEYOND_EVOLUTION_ARCHITECTURE.md) · [Delivery](BEYOND_EVOLUTION_DELIVERY_PLAN.md).

## G19–G22 frontier integration amendment
G19 adds functional habitats, initial extraterrestrial wildlife, surveys, research outposts and automated expeditions. G20 adds territorial claims, species distribution, first contact and autonomous societies through existing XG/Forge. G21 adds engineered habitat compatibility, lineage, succession, invasive species and restoration. G22 follows full G21 acceptance and delivers [Hostile Frontiers](HOSTILE_FRONTIERS_GDD.md). Acceptance: prior releases independently complete, no unowned runtime work, migration preserves existing state, five directors only, VANGUARD human_a only. [Detailed gates](HOSTILE_FRONTIERS_DELIVERY.md).

## Approved Phase III integration (2026-11-28)

G19–G22 depend on qualified Phase III shared contracts; preserve entitlement and faction boundaries. See [Phase III delivery](PHASE_III_INTELLIGENCE_DELIVERY.md), [intelligence architecture](AUTONOMOUS_INTELLIGENCE_ARCHITECTURE.md), [economic GDD](RESOURCE_ENERGY_INDUSTRIAL_GDD.md) and [template library](UNIVERSAL_TEMPLATE_LIBRARY.md). Planning only; no premature DLC implementation. Five general-purpose and two mode-specific directors total seven.
