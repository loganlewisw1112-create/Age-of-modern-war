# RTS: Age of Modern War — development roadmap

## Current delivery status

| Slice | Status | Evidence or next deliverable |
|---|---|---|
| G0–G10 | Delivered | Core RTS through Shadow Coalition. The G10 lock is closed. |
| G10.1 | Complete | Closed stabilization gate, 1,842 passing checks and verified Windows ZIP. [Lock](../../.superpowers/sdd/g10.1.lock). |
| G11 | Playable baseline delivered and Windows-tested | 1,856 passing checks. [Published source](https://github.com/loganlewisw1112-create/Age-of-modern-war/commit/9aa77215aa5d4317ff9bcb849eac2e85b9fe32f9). |
| G11.1 | **Closed 2026-12-02; owner playtest approved** | Merged into `g11` from [`g11.1-understrike-fullscreen`](https://github.com/loganlewisw1112-create/Age-of-modern-war/tree/g11.1-understrike-fullscreen). 1,871 of 1,873 regression checks passed on `56c9a127` (2026-12-02), with no script errors. The two failures are a music-stem check that predates G11.1 and appears to need this checkout's audio assets imported, and a wall-clock timing probe (`test_perf_g6`) that missed its budget while another job was loading the machine and passed when rerun alone. The run was assembled from one sequential pass over the first 197 test files and five parallel groups for the remaining 47, all on that commit. A scripted click test drives the bunker screen in a real window. [Plan and status](understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md). |
| G12 | **Built; owner approved 2026-12-03** | Close-out done 2026-12-06; the owner's later decisions (timber, farms, food, map editor options) applied 2026-12-06 and 2026-12-07. [What each slice built and what is open](G12_LATER_SLICES.md). |
| G13 | **Built, owner review pending** (all nine slices merged by 2026-12-29) | UNDERSTRIKE III, nine slices. [Scope and what is open](G13_SCOPE.md#status-at-the-close-2026-12-29). |
| G13 slice 1 | **Built, owner review pending** (2026-12-17; shipped by its own PR into MAIN-g12-current) | The bunker network: link portals, bored links, vehicles sent between bunkers, and the scripted practice match (`PLAY_G13_S1.bat`). Owner steps: [play list](g13/SLICE1_PLAY.md). Not yet played by the owner. |
| G13 slices 2 to 9 | **Built, owner review pending** (merged 2026-12-25 to 2026-12-29) | One practice match each: `PLAY_G13_S2.bat` to `PLAY_G13_S9.bat`, with `g13/SLICE2_PLAY.md` to `g13/SLICE9_PLAY.md`. |
| G14–G18 | Planned | Remaining base-game development, with XENOGENESIS and Myrieme Forge acceptance by G17. |
| G13.1 | **Plan approved 2026-12-06; starts after G13 closes** | Between G13 and G14 (owner, 2026-12-06): the 99 approved one-pager ideas, plus 9 water ideas (W13 with real physics). [Scope and build order](G13_1_SCOPE.md). |
| G19–G22 | Planned | Four DLCs after G18. |

**Execution order:** G10.1 → G11 → **G11.1** → G12 → G13 → G13.1 → G14 → G15 → G16 → G17 → G18 → G19 → G20 → G21 → G22. The historical scope records below retain their original design requirements.

## Sources (the authority for each item stays in its own file)
| Source | What it holds | Status |
|---|---|---|
| `docs/G71_SCOPE.md` | G7.1 "Tide Line": parts A–J, 12 frozen Done-when checks, 6 waves | LOCKED 2026-10-31 |
| `docs/G7_REFERENCE.md` → "G8 SCOPE" + "G8 HEADLINE" | Everything moved out of G7; view rotation headline | Owner-recorded scope list |
| `docs/CAMPAIGN_VISION.md` | Campaign "Inheritance" (13 chapters), Living World, space, 6 ship rosters, arrivals | Vision record, every decision closed; not contracted |
| `docs/superpowers/specs/2026-11-23-ghost-exo-programme-design.md` | Ghost Exo Programme overlay (AI Conductor, Death squads, packages A–J) | Owner-approved 2026-11-23; G10/G15 gated |
| `docs/superpowers/plans/2026-11-23-ghost-exo-programme.md` | Ghost Exo integration + slice plan | Phase 0 docs done; engine gated to G10+ |
| `docs/understrike/` (new, from the owner's zip 2026-10-30) | UNDERSTRIKE: Human A underground bunkers, 32/32 decisions, 4 phases, 23 acceptance tests | Owner-approved design handoff. Playable G11 baseline delivered. |
| [G11.1 first playable](understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md) | Full-screen floor, movement, expansion, raid and lift contract, with build status | Closed 2026-12-02; owner playtest approved |
| `docs/understrike/References/Base_Project_v1.3/` | The original Master GDD + Development Roadmap v1.3 (G0–G6 + backlog F-001..F-025) | Base mechanics authority; long-term items folded below |
| `docs/vision/` | 6 owner mockups (continental map, stronghold sieges, company cards) | Visual direction |

## Owner-approved next-generation simulation extension (2026-11-27)

[Canonical GDD extension and 25 decisions](NEXTGEN_SIMULATION_GDD.md). Four coordinated directors, autonomous population/industry/military institutions, organic settlements, physical logistics, persistent environments, adaptive command and historical continuity are approved design direction for G15/G17. Introduce shared persistent IDs, event ledger, deterministic director framework and LOD foundation before dependent features; then civilian/settlement, industry/transport, military/facilities, environment/immersion and director behavior progressively. Integrate campaign at G15, Living World at G17, and reuse foundations in UNDERSTRIKE and G19 where relevant. The original director update does not widen frozen contracts; the subsequent owner-approved integration checkpoint and G20 sequencing supersede earlier planning assumptions. G10.1 stabilization is closed. Each future slice requires its own owner-reviewed acceptance contract, performance budgets and proof of classic RTS playability without mandatory micromanagement. Scale figures are research targets only.

## Shipped milestones

| Milestone | Delivered scope |
|---|---|
| G0–G2 | Engine spike, core RTS and Smart Warfare. |
| G3a–G3b | Factions, Skirmish, maps and Stages 7–9. |
| G4–G5 | Scale and persistence, editor, walls, transports, naval and air play, hospitals and tutorial. |
| G6–G6.1 | Companies, armies, elevation, marketplace and Field Command. [Historical delivery notes](../README.md). |
| G7–G7.1 | Last Protocol and Tide Line. |
| G8–G9 | Four Sides and the Hive Reborn Machine overhaul. |
| Pre-G10 | AI, diplomacy, combat and economy depth. |
| G10 | Shadow Coalition. [Closed gate](../../.superpowers/sdd/g10.lock). |
| G10.1 | Stabilization and verified Windows ZIP. [Closed gate](../../.superpowers/sdd/g10.1.lock). |
| G11 | UNDERSTRIKE I–II playable Windows baseline on `g11`: construction through B15, six modules, vehicle lift and workshop, infantry and sector defense, borers, raids, alternate exits and persistence. [Published source](https://github.com/loganlewisw1112-create/Age-of-modern-war/commit/9aa77215aa5d4317ff9bcb849eac2e85b9fe32f9). |
| G11.1 | **Closed 2026-12-02 (owner playtest approved). Built on `g11.1-understrike-fullscreen` and merged into `g11`.** Full-screen, fixed-frame bunker command screen in the surface game's art and HUD (B from anywhere, floor stack in the minimap slot). Units are selected and ordered on the floor map and cross floors by stairs or lift. Dig plans add corridors, four wing templates and extra stairways in the rock behind each floor's back walls, opened tile by tile, with faults to shore or cancel. Raids are fought on the map: lockdown, Auto Reinforce, collapsed stairs to reopen or bypass, and a lift emergency reserve on power loss. [Plan and status](understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md). |

---------------------------------------------------------------------------------------------------------------------
## G7.1 "Tide Line" — the Last Protocol siege upgrade (historical scope locked 2026-10-31; see `G71_SCOPE.md`)
- **A. Fixes and flow:** aircraft land on their own pads (home-pad registry), longer fuel, hot-pit service, FARPs,
  patrol loops, one-click deploy, auto logistics, mission templates, bigger hitboxes, roster panel, edge scroll, zoom
  to cursor, minimap, +20% speed.
- **B. Firepower:** rotary railgun, lasers, HPM, thermobaric / incendiary; component damage, plates, ricochets,
  nanite self-repair, death physics; MG crews, AT teams, .50 snipers, grenadiers; radial fire support, manual FPF,
  counter-battery; ammo tiers; Conductor gunship + wingmen; Vanta2.
- **C. The hive:** feel-based wave director to 1,000+ machines at ~60 min, breathers, dread meter, breaking-point
  wave; adapts, feints, regrows, hits logistics late; Gorilla brute, turret-eater swarm, siege walker, burrower;
  Reclaimer, hive Conductor, Glass stalkers; body-piles, flocks, liquid flow; wrecks as cover; Overmind voice, visible
  cores.
- **D. Defence + CN force:** hold + strike win, mid-siege objectives, supply drops, wall rotation and morale,
  runners, fallback lines, sorties, discipline and NCOs, kill-zone painting, threat forecast, hive codex, after-action
  report, one-order CN missions.
- **E. Look + perf:** night siege, layered sound, camera impact; beat every past build's fps and sim speed; effects,
  Machine art, terrain + lighting; animation last.
- **F. Robot companions:** UCAV, EW / relay drone, minelayer, UGV family, robot dogs, wall sentinels, mules, purge
  bots, hunter-tank; mesh network, telemetry, new drone bay + robot depot, ~150-robot fleet.
- **G. People + base:** engineers+, JTAC, medics+, NVG; MLRS, dozer tank, flame tank; flak towers, seismic sensors,
  wall tiers / anti-climb / firing ports / lifts; outposts; radio story; adaptive score; LP save / resume; mutators.
- **H. Offense:** multi-phase core raids, hunt the Conductor, Reclaimer hunts, rescues, op planner + auto-plan; sky
  carrier, fighter CAP; mini-bosses; creep spores; LP research; facility under siege + new CN gear + 70 s turnaround;
  military HUD; weapon sound; hive evolves; captured-machine study; persistent battlefield, smoke.
- **I. Command + world:** officer request queue, jammed-not-dead turrets, wall melee, gate defence, terrain mix,
  wind, fog, spreading fire, illumination, searchlights, darkness, hive ecosystem, machine deaths, 3 endings.
- **J. Dark Protocol (dark pass, owner-approved 2026-10-31):** full graphic gore with no slider (round-driven wounds,
  bodies and wrecks stay, burn / char, crush / trample); crawling wounded, triage and morphine; machine viscera and
  half-dead machines; the harvester swarm; nanite wound infection; trauma + decontamination hospital (medevac
  helicopters, drone ambulances, quarantine, prosthetics); horror atmosphere (silence before, night eyes, tide songs,
  bodies on display); Lazarus walker; cybernetics, stimulants, neural-link pilots; counter-nanite gas with masks and
  filters; plasma, coilguns, smart-dust, energy shields, light + heavy mechs; the separate reverse-engineering complex
  "Site Blackglass" (mountain site, 13 buildings, layered containment cells, dissection hall, breakouts and purge,
  own garrison + Warden gunship, self-destruct on overrun, capture teams, convoys, 5-stage study -> tech);
  the fallible AI war-mind; score / medal and ending cost for dark choices.

---------------------------------------------------------------------------------------------------------------------
## G8 "Four Sides" — view rotation + the visual generation (owner: rotation is G8's headline)
- **Full 4-side view rotation:** every building, prop, terrain edge and effect drawn from 4 sides (no mirroring);
  90° steps on Q / E + middle-mouse drag (rebindable); camera keeps its focus; selection, orders, minimap, fog, every
  display layer and depth sort follow the view; facing hints in the UI. (Today: 17 of 154 art generators multi-view.)
- **Art detail upgrade for all four factions**, full human redraw included. [PROPOSED placement: done with rotation,
  because rotation forces every sprite to be redrawn anyway, so each one is drawn once at the new detail level.]
- **General animation overhaul** beyond what G7 needed.
- **Presentation:** director-cam picture-in-picture for big moments, end-of-run highlight reel, end-of-run creep
  timelapse.

## G9 "Hive Reborn" — Machine overhaul and combat systems (delivered milestone scope)
- **Machine faction, full overhaul:** the blended look; all 60+ defs; silhouettes; animations; hive network, adaptive
  evolution, nanite growth, modular units; minimal self-replication, eating the battlefield (wrecks included);
  hardest-but-fair tuning; glow team colour.
- **Its 13 other counters:** strike early / cut relays, EMP / EW / hacking in full, deny material, sweep and purge,
  network virus, decapitation, starve power, reverse-engineering, firebreaks and hostile ground, coalitions, dead
  zones, hunter-killer squads as a general unit, reprogramming captured units.
- **Combat systems:** destructible terrain; armour and ballistics (facing, angle, weak spots, ammo types) for every
  match type; EW, drones and cyber beyond the G7 minimum; digging in and field fortifications; vehicle crews; vehicle
  maintenance and breakdowns.
- Carries G7.1 hive tech (director, adaptation, siege units) from Last Protocol into skirmish where it fits.

## G10 "Shadow Coalition" — 4th faction — **CLOSED (`g10.lock`)**
- **Shadow Coalition (Syndicate):** identity, mechanics, full-parity Stage 7→10 roster, art, no counter-nanites;
  **Stages 1–6** (early raider bands) and **11–13** (late syndicate, Mk III exos, 100+ squads) ship **in G10** for
  this faction (owner 2026-11-23 — inverts CAMPAIGN_VISION resolution 4 deferral to G14). Scope doc:
  `docs/G10_SCOPE.md`. Lock: `.superpowers/sdd/g10.lock`.
- AI, diplomacy, research, territory, trade-route, gathered-resource and black-market depth moved forward and closed
  in `pre_g10.lock`; G10 scope is Coalition-only.
- **Deferred look (owner 2026-11-24, non-blocking):** TECHNICAL Humvee family, SAFEHOUSE, HATCH — redesign later;
  approved-core CELL/DEATH/WALKER/CLOSE AIR locked. G14 retains other factions' early/late forms only.
- **Ghost Exo Programme (owner-approved 2026-11-23):** seamless AI-first Conductor; tip echelon = **Death** squads
  (plus Shadow Corps + Anchor); full packages in
  `docs/superpowers/specs/2026-11-23-ghost-exo-programme-design.md`; slice plan
  `docs/superpowers/plans/2026-11-23-ghost-exo-programme.md`. G10 ships skirmish/Conductor core + Human A
  **Counter-Ghost full corps** (Interceptor/Bulwark/Seeker/Ward, specialties, vehicles + **Shade Dart** 4-op
  lift-fan infil/exfil; **each vehicle type has its own garage/pad/helipad**) — org in
  `docs/superpowers/plans/2026-11-23-faction-depth-decisions.md`. Campaign Hunter build-up waits for G15.
- **Difficulty bar (owner 2026-11-23):** whole Coalition (not only exos) = **super-difficult**, **super intelligent /
  strategic** foe — difficulty by intelligence/strategy, not cheats; beatable with counters, crushing if ignored.
- **Leftover dark + G7.1 ideas (moved from Parked, owner 2026-11-23):** fold into Coalition / LP-adjacent threat and
  toolkit depth where they fit the super-intelligent difficulty bar (pick in G10 Q&A; not all must ship):
  - Dark options: grafting, turning operators, Dead Hand strike, Overmind voice outside LP, mirror fortress, blackout,
    hollow ground; husk reanimation, infiltrators wearing our dead, machines built around human remains, infected
    vehicles; Screamer, flesh-hive spire, puppet-master, nanite plague bomber, hollow giant, Mourner; dead-radio /
    mimicked voices, mercy kills, last-moment actions, shell shock; tactical nukes, hive bait, tamed nanites in blood,
    gravity weapons, LP orbital lance, morale cost for dark acts.
  - G7.1 not-picked: wall breach holes, Protocol cooldown abilities, Colossus boss, hive gunship / bomber swarm /
    interceptor darts, Wreck mimic, Signal ghost, Ferro-tide, Mirror shell, Resonator, Creep seeder, Sky anchor,
    Lodestone, Storm-maker, Parasite riders, Silent clock, Sapper Architect, living siege tower.

## G11 "UNDERSTRIKE I–II" — playable foundation and military baseline

**Delivered in the Windows playtest:** excavation through B15 and fault stabilization, six functional modules, animated vehicle lift and repairs, underground infantry training and deployment, security, borer production, sector raids and recovery, alternate exits and save continuity. The bunker card supplies the cutaway and floor schematics. The original phases and acceptance IDs below record the broader design. Full-screen movement and combat belong to G11.1. Broader director and language integration remains tracked through G17.

**Expanded design integration:** tactical pause, engineering templates, durable save foundations. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Shared stable IDs, versioned persistence, event ledger, bounded scheduler interfaces, Forge package/schema and independent tool foundation; reuse existing contracts.

Human A only (decision 28: no other faction can ever build bunkers or the borer fleet, even by capture). Unlockable
branch, not required in every mode. Needs G9's destructible terrain and persistent geometry.
- **Phase 1, bunker foundation:** bunker unlock at Stage 8; architecture for 15 floors; first floor + incremental
  expansion; basic geology clearance; modular rooms (security, barracks, workshop, storage, power, air); power and
  resource links to the surface economy; first automation policies and smart templates; surface / cutaway / floor
  cameras on ONE simulation; one concealed multi-vehicle elevator (ground panels slide open, vehicles drive off, lift
  returns, cover closes); save / load mid-operation; attackable entrance.
- **Phase 2, military:** underground exploration and fog; first combined-arms set from the 12 MB borers (MB-01 Wraith, MB-04 Delver
  … MB-12 Atlas, working names) + tunnel infantry, breach teams, underground commanders; sector capture, security
  barriers, alternate entrances; **Bore To Surface** breakthroughs that leave persistent openings; enemy temporary
  assault tunnels and raids (Machine / Human B can raid, occupy, loot, sabotage, never build); local geometry damage;
  tactical AI, maintenance, counter-recon.
- UX bar (decision 32): one objective = one order (`Expand Floor`, `Deploy Armor`, `Secure Sector`); approvals for
  major changes; every block explains what / why / next step; override any room, floor or army without turning
  automation off.
- Acceptance: UX-01..03, ELEV-01..02, GEO-01..03, MIL-01..03, FCT-01..02, INT-01, PER-01, PERF-01, AI-01, A11Y-01.

## G11.1 "UNDERSTRIKE Full-Screen RTS" — closed 2026-12-02

**Built and closed (2026-12-02) on `g11.1-understrike-fullscreen`; the owner approved the playtest and it is merged into `g11`.** Full-screen, fixed-frame bunker command screen in the surface game's art and HUD (B from anywhere, floor stack in the minimap slot). Units are selected and ordered on the floor map and cross floors by stairs or lift. Dig plans add corridors, four wing templates and extra stairways in the rock behind each floor's back walls, opened tile by tile, with faults to shore or cancel. Raids are fought on the map: lockdown, Auto Reinforce, collapsed stairs to reopen or bypass, and a lift emergency reserve on power loss. The owner's 2026-11-30 design review replaced the moving camera and live cross-sections below with a fixed command screen. Not built: rotating or mirroring a wing template. 1,871 of 1,873 regression checks passed on `56c9a127` (2026-12-02), with no script errors. The two failures are a music-stem check that predates G11.1 and appears to need this checkout's audio assets imported, and a wall-clock timing probe (`test_perf_g6`) that missed its budget while another job was loading the machine and passed when rerun alone. The run was assembled from one sequential pass over the first 197 test files and five parallel groups for the remaining 47, all on that commit. A scripted click test drives the bunker screen in a real window.

**Original scope:** Start directly from the verified G11 playtest, before G12. Build one playable three-floor Human A bunker with a full-screen isometric map, two live cross-sections, direct floor-to-floor RTS orders, a Workshop Wing and custom rear stairway, contested lift landing and a playable raid. The player-built route must change how squads reach the fight. [Build sequence and acceptance checks](understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md).

## G12 "Soldiers and Theatres" — human depth + maps and modes [PROPOSED split of the G8 list]

**Expanded design integration:** scenario creator and replay foundations, BLACK OPERATIONS/CRUCIBLE prototypes, Academy, doctrines/formation identity. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Forge language generation and communication foundations; XENOGENESIS species, ecology, population and environment contracts; representative offline fixtures.

- **Human depth:** training facilities and courses, learning by doing, readiness; bunk and rotation with refresher
  courses; full base security (perimeter layers, threat states, hardening); combined arms, breaching and CQB, recon
  and sniper teams; mutual support calls; gear and vehicle upgrades; named soldiers and careers; specialists and kits;
  veterancy completion.
- **Maps and modes:** new biomes; urban warfare depth; procedural map generator; special operations missions;
  weather and day / night for every mode (seasons: frozen rivers, mud season, storms ground aircraft); after-action
  reports for every mode.
- **No pop-cap skirmish (owner 2026-11-23, was parked 13.9c-40):** optional uncapped (or soft-cap) population for
  skirmish; perf budgets, LOD, and AI pathing must hold; setup toggle; default capped mode remains.
- **Unique art for everything (owner 2026-12-02):** every unit, vehicle and building gets its own thought-out
  design; none may reuse another's sprite. A shared style per faction is fine. Every vehicle and building has its
  own outline, with no hull shared even between versions of one base vehicle; infantry types may share body
  proportions but must differ clearly by gear, weapon and pose. Designs mix real-world engineering with plausible
  near-future hardware. Order of work: the entries in `assets/art/shared_roster.json` that borrow another sprite
  first (55 on 2026-12-02), then an audit of all remaining art.
- **MB borers redesigned (owner 2026-12-02):** all twelve MB borers (MB-01 to MB-12) are in scope. The three that
  exist (MB-01 Wraith, MB-04 Delver, MB-12 Atlas) borrow surface-vehicle sprites today and get new art plus
  rethought stats and gameplay as real tunnel boring vehicles; the other nine are designed new. Each borer has
  its own look and its own distinct function and capabilities.
- **First slice "Tunnel Fleet": approved 2026-12-02, done 2026-12-03** (built on `g12-tunnel-fleet`, now `MAIN-g12-current`). Own art for the 55
  borrowed sprites in `shared_roster.json`, a wider art audit ending in a redraw backlog, and all twelve MB borers
  designed, drawn and playable, each with one distinct function. MB-07 is named Watchdog (was Sentinel).
  State 2026-12-03: all twelve borers are built, tested and shown boring in game; the 55 sprites are redrawn; the
  redraw backlog is written. Owner playtest done and approved 2026-12-03; full regression run on `eb73a2dd`.
  [Scope and acceptance checks](G12_FIRST_SLICE_SCOPE.md) · [borer design sheets](g12/MB_BORER_DESIGNS.md) ·
  [redraw backlog](g12/G12_ART_BACKLOG.md).
- **Later slices 2 to 10: built 2026-12-03** on the same branch (pushed). Slices 7b to 10 are
  switched on per match in skirmish setup or by a scenario; a match without them runs as before. Slices 9 and 10
  are prototypes and foundations. The owner approved G12 on 2026-12-03 after playing it. From the owner's
  playtest notes: building scale against the units each building trains (slice 11, done 2026-12-04) and more
  realistic unit and vehicle animation (slice 12 with REBUILD12, done 2026-12-05). Close-out of the remaining art,
  animation and gameplay work, with a balance pass over every new number: done 2026-12-06. The owner's decisions
  were applied 2026-12-06 and 2026-12-07: timber with its six approved designs, the pinned numbers, one helicopter
  per small pad, the Vanta and Overlord sizes, farming from each side's supply building, the Panthera against light
  Machine units, Map Editor test options, four Human A farm buildings, and food (sold for credits or eaten by the
  population). [What each slice built and what is open](G12_LATER_SLICES.md).

## G13 "UNDERSTRIKE III" — the networked underground civilization (NEW)

**Expanded design integration:** procedural fortresses, industrial templates, reorganization and modernization. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Integrate resource, settlement, ecology and archaeology interfaces with underground discoveries; Forge ancient scripts, naming and historical language data; preserve UNDERSTRIKE faction restrictions.

Multiple bunkers (no fixed cap), each up to 15 floors; tunnels, military roads, rail / armoured trains, transport hubs,
automated cross-bunker shipments; late maglev; resident cohorts and visible people (inspectable, never
micromanaged); civilian districts and governance; closed-loop food / water / air / energy / medicine; energy grids
with storage and backups; specialized research; geological discoveries (natural first, plus ancient / nonhuman
structures and unknown materials; four material origins: extraterrestrial, lost advanced human, ancient nonhuman,
unresolved); custom vehicle design (save / produce / retrofit variants; all twelve MB borer classes are
built in G12, owner 2026-12-02); enemy
attacks on logistics and research. Tests LIFE-01, LOG-01..02. Owner additions: the underground air wing (2026-12-08, slice 5) and the surface strike group (2026-12-10, slice 8: Anvil Dropship family, Juggernaut and its R&D Hangar, UGV fleet with UGV Works and UGV Bay; art approved, nothing built); four full bunker floors, Security + command, Storage, Vehicle workshop and Lab ([what they do](g13/FULL_FLOORS.md), 2026-12-15); and a superconducting power grid between bunkers along the maglev links ([design](g13/POWER_GRID.md)). Scope approved by the owner 2026-12-15. [Scope, nine slices](G13_SCOPE.md).

## G13.1 "Living Front" — the approved one-pager ideas [PLAN APPROVED 2026-12-06]

The owner placed this slice between G13 and G14 on 2026-12-06. It holds the 99 one-pager ideas the owner approved on 2026-12-06, out of 107 drawn from two research batches. Topics: measuring speed first, breaches and battlefield cover, unit and vehicle animation, combat effects, unit AI tactics, weather and the living battlefield, and command tools. It runs as ten slices: ground truth and the speed baseline first, then display-only work, then simulation changes in grouped replay refreshes, art lanes alongside, and deep and blue-sky work last. W13's dam flood carries the owner's note to add real water physics. Its research produced 31 water one-pagers. On the owner's instruction, a judge panel ticked 9 of them: WA1 to WA7, WA12 and WA14. They are the integer water layer, depth-weighted flow, depth bands that change paths, soldiers in water, real dam breaches, the tests, and the water-state texture. The panel also answered the water decisions, with a 4 m tile. The owner approved the plan, water items included, on 2026-12-06. Nothing is built; work starts after G13 closes. [Scope, build order, checks and owner decisions](G13_1_SCOPE.md) · [the one-pagers](../.plan/reels13/onepagers/00_START_HERE.md).

## G14 "All Thirteen" — Stages 1–6 and 11–13 for every faction (original backlog F-025; campaign needs it)

**Expanded design integration:** declarative mod SDK, content pipeline and doctrines. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Complete remaining Forge production engines and adapters against faction/stage content; develop XENOGENESIS civilization, economic, political, military, research and engineering capabilities using representative species and factions.

Distinct playable mechanics for every stage and every faction, with full skirmish parity: Stages 1–6 (Scattered
Survivors → Industrial Revival), Stages 11–13 (Synthetic → Distributed → Apex). **Shadow Coalition** early/late stage
bands **moved to G10** (owner 2026-11-23); G14 covers **other factions'** 1–6 and 11–13 only. UNDERSTRIKE's 13-stage
unlock bands (early shelters, mechanized bunkers, advanced boring later). Owner addition, 2026-12-10: 14 new Machine units (Harrower, Warbeast, Drillfang, Grinder, Borer, Rift, Relay, Jammer, Skitters, Wasps, Shrike, Mantis, Pavise, Mantlet); art approved, no data or code. Owner addition, 2026-12-24: Blackline, an elite Human A robot force with its own building, vehicles and dropship, built first in G14; art approved except the building, no data or code. [Scope](G14_SCOPE.md).

Owner addition, 2026-12-25: the war frigate, one Human A flagship per player for the last age. Its ground version is built last in G14 (slices F1 to F5), boarding after G16 and space in G19. Design and numbers approved, no sprites, data or code. [Plan](g14/war_frigate/PLAN.md).

## G15 "Inheritance" — the 13-chapter campaign (`CAMPAIGN_VISION.md` Part 1)

**Expanded design integration:** WAR THEATRE foundations, WORLD ARCHIVE and causal objectives. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Integrate campaign history, generational state, linguistic evolution, communication, first-contact and archaeological interpretation; protect campaign secrets and personally played battle rules.

One Human A dynasty from the ash to Apex; founder (Ch 1–5) then heirs (Ch 6–13); the Healer / Dead Hand secret;
hand-crafted regional map per chapter (real-time, pausable hub) with authored operations; war director between the
beats; delayed orders by distance; carry-over of scars, people, grudges, builds; Story and Dynasty (Ironman) modes;
succession fights; named veterans; companion bloodlines; era rivals and generals who remember you; civilians and
conduct the world remembers; in-engine cinematics, voiced radio, illustrated panels, era score; ~60–80 hours.
Uses UNDERSTRIKE bunkers for its bunker floors, safehouses and tunnels; the Syndicate goes public in Chapter 9.
May reuse G7.1 J9 (cybernetics, stimulants) as dark story choices (note only).
**Ghost Exo campaign layer (approved 2026-11-23):** Ch9 reveal → Ch12–13 Death-squad build-up, Hunter + Harrow Cell,
Listeners, full intel memory, turn path — per
`docs/superpowers/specs/2026-11-23-ghost-exo-programme-design.md` Packages E/H/I/J and
`docs/superpowers/plans/2026-11-23-ghost-exo-programme.md` Phase 2.

## G16 "UNDERSTRIKE IV" — high-fidelity underground (NEW)

**Expanded design integration:** procedural underground, recovery and benchmark/save hardening. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Complete outstanding XENOGENESIS subsystems and Forge integration; harden deterministic cross-director arbitration, persistence, performance, offline packages and representative stress tests.

Mature chunk-based geology and groundwater; cascading multi-floor collapses with persistent ruins, surface subsidence
and advanced VFX (same outcome at any VFX level); programmable hybrid-material tunnelling (MB-12 Atlas route
blueprints); advanced vehicle variants; region-scale underground command; large-scale profiling and hardening;
**underground survivor view** (follow one person through the bunkers and tunnels; owner decision 1, underground only).
Tests DES-01..02, PER-01, PERF-01 at scale.

Owner addition, 2026-12-25: boarding the war frigate, deck by deck, is built right after the rest of G16 (slice F6), because it grows out of the bunker floors. [Plan](g14/war_frigate/PLAN.md).

## G17 "Living World" — after the campaign (`CAMPAIGN_VISION.md` Part 1 + vision mockup 01)

**Expanded design integration:** three shared services, world generation and strategic operation planning. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

**Integrated XENOGENESIS / Myrieme Forge scope:** Mandatory full completion and acceptance: all XG-01–20 subsystems, all 15 Forge production engines, all eight integration adapters, lightweight offline runtime, full interoperability with the four existing directors, save/load, entitlement, determinism, performance and regression evidence. No deferral of system capabilities to G18/G19/G20.

Endless world on the same save: continue the dynasty or start a new life; zoom levels settlement / army / nation /
continent; AI rivals rise and fall, world crises, any civilization can slide down the stages; the continental war
map (territory %, fleets, convoy lanes, expeditionary forces, airlift, naval support). Original backlog F-021 (deep
markets, politics, generations) and F-023 (full continent + underground / naval warfare) land here.

## G18 — Final Base Game: Online Multiplayer, Platform and New Modes

**Expanded design integration:** all five modes, full creator/editor/SDK, Workshop/free Store, replay/spectator/records, player experience, platform and release qualification. See [expanded delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md); original frozen gates remain protected.

G18 is final base-game completion: internet multiplayer, independently owned open-source gaming platform, Last Protocol co-op, Skirmish co-op/PvP, DEAD SECTOR (PATHOGEN), and SUBTERRANEAN WARFARE (DEEPWAR). Inheritance and Living World remain strictly offline solo. UNDERSTRIKE is an integrated Human A gameplay branch, not a separate expansion; dedicated warfare scenarios reuse it. New modes preserve existing faction rights, use traditional RTS controls and have no individual soldier-follow cameras. XENOGENESIS and Myrieme Forge must be fully accepted by G17. G19 Space Expansion and G20 Beyond Civilization follow G18 acceptance; civilization continuations remain offline, compatible owned expansion content extends Skirmish only for new playable DLC factions. No mandatory platform login offline, no Steam dependency. All G18 additions planned, not implemented.

[G18 MASTER GDD](G18_MASTER_GDD.md) · [G18 ONLINE MULTIPLAYER](G18_ONLINE_MULTIPLAYER.md) · [G18 OPEN GAMING PLATFORM](G18_OPEN_GAMING_PLATFORM.md) · [DEAD SECTOR GDD](DEAD_SECTOR_GDD.md) · [PATHOGEN DIRECTOR](PATHOGEN_DIRECTOR.md) · [SUBTERRANEAN WARFARE GDD](SUBTERRANEAN_WARFARE_GDD.md) · [DEEPWAR DIRECTOR](DEEPWAR_DIRECTOR.md) · [G18 DELIVERY PLAN](G18_DELIVERY_PLAN.md)

### Last Protocol: Combined Arms — retained co-op design
Offline solo remains; fully online internet co-op siege on the **same** LP ruleset (Human A vs Machine, 512²+ map, 3 rings, CN facility, cores,
creep/countdown, Tide). Solo LP stays untouched as the 1v1 reference.

- **Players:** 2–4. Shared win/lose. Shared creep meter, doomsday countdown, core HP, Tide trigger. No friendly fire
  on humans by default (toggle for hardcore).
- **Command model:** one base, many commanders. Default = **sector/role claim** (Outer / Economy / Core+CN / Field
  Strike) with free override on unclaimed units; optional **full shared pool**. Defence AI Commander fills gaps only
  in unclaimed sectors.
- **Authority:** host is sim authority (validated command/snapshot protocol; compare deterministic lockstep during production); late join =
  spectate until next checkpoint / mid-run save; disconnect = claimed units revert to defence AI, not enemy.
- **Scaling (fair, not cheats):** hive pressure, Weaver timing, Tide mass, and seed-nest count scale with player count
  via director curves — same counters, thicker tempo. Perf gate: co-op Tide must still hit shipped FPS floors.
- **Logistics:** one economy; CN teams/APCs/dropships are shared scarce assets with a claim/queue UI (no double-order
  races). Strike ops need a clear owner or a dual-confirm on the walking core.
- **Intel/UX:** shared belief fog + ping/mark layer; ring-breach and countdown alerts to all; split or PiP optional;
  one AAR with per-player medals + squad Remembered lists.
- **Modes:** Quick Co-op (scaled short run), Full Protocol (60–90 min), Iron Co-op (one shared save, no reload).
- **Out:** no PvP LP; no Coalition/Machine player slots here; no campaign save merge. Mutators reuse G7.1/G10 dark
  picks only after those ship.

---------------------------------------------------------------------------------------------------------------------

## G19 "Orbit" — space and the arrivals (`CAMPAIGN_VISION.md` Part 2)
The station; the Scepter (dormant rod weapon, its hidden cost and layered reveal); the road to orbit; how space is
played; 6 ship rosters (Human A 21 hulls, Human B 22, Machine 24, Shadow Coalition 22, Vhessar 21, Unbound 19); the
arrival war with the Vhessar conquerors and the Unbound cult as two new full skirmish factions; endings, then the
endless crisis.
- **Vhessar depth (owner 2026-11-23):** max castes/beachheads/Ark/boarding; EaW+intents+Duel/Board; **no kneel
  gameplay**; player doctrine unlocks at tech stage then locks; AI mixes/adapts live; pressure = EMP/Healer/CN
  counters + Ark/beachhead denial. Arrival outcome **Viceroy** (ex-Kneel name). See
  `docs/superpowers/plans/2026-11-23-faction-depth-decisions.md`.
- **Unbound depth (owner 2026-11-23):** strip/defection/warband chaos/Free Yards + more content; Strip/Turn/Unseed
  buttons; warbands can ignore player; doctrine unlock at tech stage (AI adapts live); pressure = steal/turn + messy
  ally risk + unpredictability. Same plan file.
- **Vhessar ground army (owner 2026-12-22):** 26 ground units join the 21 ships; art imported, no data or code.
  [G19 scope](G19_SCOPE.md).
- **The Blight (owner 2026-12-22):** a NEW late-game faction, an alien fungus-and-bug ecosystem woken from deep
  underground. 42 units; unit art imported (structures and the Turned are not in the package), no data or code. It is not one of
  the arrivals and has no ship roster; it wakes after the arrival war. Playable in Skirmish only. [G19 scope](G19_SCOPE.md).
- **War frigate in space (owner 2026-12-25):** the Human A flagship, the Heirloom, joins the space battles and the campaign
  here (slice F7). Its ground version comes in G14 and boarding after G16. [Plan](g14/war_frigate/PLAN.md).

## G11–G17 integration acceptance rule (completed by G17)

Owner-approved sequence: G11–G17 full XENOGENESIS and Myrieme Forge integration and acceptance → G18 Online Multiplayer & Final Base Game → G19 Space Expansion → G20 Beyond Civilization (DLC 2). All 20 XENOGENESIS subsystems and full Myrieme Forge production/runtime integration (15 engines, eight adapters) must be implemented, integrated, tested and accepted by G17 exit (before G18 and G19), not merely prototyped. G20's actual interstellar gameplay and content development follows G19. G11–G17 validation may use bounded representative fixtures; it does not require the full G20 universe to be produced or exposed. DLC 2 runtime entitlement boundaries remain intact. No implementation or gate completion claimed.

## Parked / undecided (not in any slice until the owner says so)
- Tactical pause with order queue is available in the G11 baseline. Wider mode-specific acceptance remains with the applicable gates.
- Surface survivor controls: out for good (merge decision 1; underground survivor view is in G16).
- Co-op LP → **G18**. No pop-cap skirmish → **G12**. Leftover dark + G7.1 ideas → **G10** (owner 2026-11-23).

## Merge decisions (OWNER, 2026-10-31; these override the source files where they differ)
1. **Survivor view: underground only.** A survivor / follow-one-person view exists inside UNDERSTRIKE bunkers and
   tunnels (decision 13), placed in G16. On the surface and in the campaign there is still no playing as one person
   on foot. Original backlog F-022 is satisfied by this underground view only.
2. **Bunkers are Human A only, ever.** Human A (the modern human faction) is the only faction that builds bunkers or
   the MB borer fleet. Human B, the Machine, the Shadow Coalition, the Vhessar and the Unbound can raid, occupy, loot,
   sabotage and destroy bunkers, never build them, including by capture, editor, old saves or difficulty overrides
   (test FCT-01 covers every one of them). UNDERSTRIKE's "Scavenger Human" = our Human B.
3. **Names kept unique:** UNDERSTRIKE's MB-04 "MOLE-X" is renamed **MB-04 DELVER**. "The Mole" stays the campaign's
   exo tunnelling pod; "burrower" stays the G7 Machine unit; "sapper" stays the G7.1 Machine siege role. (UNDERSTRIKE
   names are working designations, decision register note; the role and Human A exclusivity are unchanged.)
4. **Speed and settings:** G7.1 stays as decided (no speed control, no visible quality trades). G11 adds game-speed
   controls and an accessibility menu (reduced shake / flash, UI scale, remappable keys, non-colour threat cues).
5. **Order approved, updated 2026-11-29:** G7.1 → G8 → G9 → G10 → G10.1 → G11 → G11.1 → G12 → G13 → G14 → G15 → G16 → G17 → G18 → **G19 → G20 → G21 → G22** (full XENOGENESIS + Myrieme Forge acceptance required by G17) as listed.
   The [PROPOSED] slice placements above are the owner-approved plan; each slice still gets its own Q&A and Done-when.
   (G18 co-op LP, G12 no-pop-cap, G10 leftover dark/G7.1 ideas added owner 2026-11-23.)
6. **Dark pass (2026-10-31): everything goes into G7.1** (part J), not a separate slice.


## Owner-approved DLC extension — 2026-11-27
UNDERSTRIKE is a base-game addition, not DLC. G19 is DLC 1 (one home star system); its existing six ship rosters and arrival war are preserved. G18 completes the base game with all four original tracks plus expanded gameplay, creator, shared systems, platform and release workstreams in EXPANDED_GAMEPLAY_DELIVERY_PLAN.md. DLC 2 Beyond Civilization is G20 after G19; full XENOGENESIS and Myrieme Forge integration is mandatory by G17 exit. See [master design and 26 decisions](BEYOND_CIVILIZATION_GDD.md), [delivery pipeline, dependencies and acceptance](DLC_DELIVERY_PLAN.md), [universe bible](INTERSTELLAR_UNIVERSE.md), [XENOGENESIS](XENOGENESIS.md) and [Myrieme Forge](MYRIEME_FORGE_INTEGRATION.md). Campaign outcomes directly determine DLC/Living World starts. Fully offline, familiar RTS controls; no new DLC faction playability outside Skirmish. Expansion work is pending. G10.1 stabilization is closed.


## 2026-11-27 — Authoritative expansion integration

DLC 1 = Space Expansion (G19); DLC 2 = Beyond Civilization (G20). UNDERSTRIKE is integrated base game. True Dynasty is the primary earned progression from Inheritance through Living World and both expansions, preserving the same civilization history. Independent preset/custom starts in either owned DLC are separate saves, never modifying Dynasty; DLC 1 standalone can continue to DLC 2. New DLC factions playable only in Skirmish. Existing campaign battle rules, endings, arrival war, rosters and current gate statuses are protected. All new work is planned, not implemented.

G19 encompasses 15 SP workstreams and 32 acceptance criteria; all NOT RUN. G10.1 stabilization is closed and earlier gate scopes remain unchanged; full director and Forge integration precedes G18; G20 follows G19.

[SPACE EXPANSION GDD](SPACE_EXPANSION_GDD.md) · [STELLAR SYSTEM BIBLE](STELLAR_SYSTEM_BIBLE.md) · [EXOTIC RESOURCE BIBLE](EXOTIC_RESOURCE_BIBLE.md) · [SPACE TECHNOLOGY ARCHITECTURE](SPACE_TECHNOLOGY_ARCHITECTURE.md) · [DYNAMIC SPACE ENVIRONMENT](DYNAMIC_SPACE_ENVIRONMENT.md) · [HIDDEN CHRONICLE](HIDDEN_CHRONICLE.md) · [AUTONOMOUS SPACE COMMAND](AUTONOMOUS_SPACE_COMMAND.md) · [SPACE EXPANSION DELIVERY PLAN](SPACE_EXPANSION_DELIVERY_PLAN.md)


## G20 — Beyond Civilization (DLC 2)

After G19: complete the finite 50-system interstellar universe, seven regions, faction content, gameplay, continuity and release qualification using the already accepted XENOGENESIS and Myrieme Forge systems.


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

Expanded owner-approved design authority: eleven base-game experiences, including BLACK OPERATIONS (7), SIEGE WARFARE (7), CONQUEST (6), COMMANDER'S CRUCIBLE (7) and WAR THEATRE (7), in addition to the six existing/planned modes. Three shared systems (OPERATIONAL INTELLIGENCE, WORLD ARCHIVE, DYNAMIC SCENARIO ENGINE), procedural world/fortress generation, engineering templates, full scenario editor/SDK, free Workshop/Creator Store, complete replays/spectators/records, player experience, reusable platform and production readiness are integrated across G11–G18. G18 finalizes all base-game scope. Seven directors unchanged, no new director; no online Inheritance/Living World, no new official playable DLC factions outside Skirmish, Human A-only protected bunker/borer construction, no individual soldier-follow in new modes. Full XENOGENESIS and Forge acceptance at G17; G19 then G20 after G18. Expanded scope is planned beyond the delivered features recorded above. Existing frozen scopes remain authoritative.

[Master GDD](EXPANDED_GAMEPLAY_MASTER_GDD.md) · [Delivery](EXPANDED_GAMEPLAY_DELIVERY_PLAN.md) · [Shared scenario engine](DYNAMIC_SCENARIO_ENGINE.md) · [Creator tools](CREATOR_TOOLKIT_AND_WORKSHOP.md) · [Platform](PLATFORM_PRODUCT_ROADMAP.md).

## G21 — Beyond Evolution extension (2026-11-27)

G21 follows G20; prior frozen gates and G17 acceptance remain unchanged. Future-compatible interfaces only within approved earlier scope. Planned only; no runtime or frozen gate changes. This additive scope supersedes earlier two-DLC-only roadmap wording where applicable, not earlier mode restrictions. [Master GDD](BEYOND_EVOLUTION_GDD.md) · [Architecture](BEYOND_EVOLUTION_ARCHITECTURE.md) · [Delivery](BEYOND_EVOLUTION_DELIVERY_PLAN.md).

## Owner-approved Hostile Frontiers integration (2026-11-28)
G10.1 is closed and the G11 playable baseline is delivered. The approved early integration work includes stable species/habitat IDs and versioned schema fixtures, environmental compatibility and faction eligibility interfaces, modernization job contract stub; no full DLC content or reopening frozen gates. G12 terrestrial ecology/migration; G13 underground habitats; G14 modular technology and retrofit foundations; G15 discovery history; G16 ecological tier stress; G17 autonomous ecology and existing full director/Forge acceptance; G18 editor, wildlife toggles and entitlement acceptance. G19 planetary surveys and initial extraterrestrial ecology; G20 territorial claims and biodiversity distribution; G21 engineered habitat/lineage and ecological succession. G22 HOSTILE FRONTIERS: Kharvek, Human A-only VANGUARD and Living Universe. See [master GDD](HOSTILE_FRONTIERS_GDD.md) and [delivery](HOSTILE_FRONTIERS_DELIVERY.md). Existing gate order and acceptance remain; each addition contracted before coding.

## Phase III approved expansion (2026-11-28)

Integrate the additive G11–G18 workstream table in PHASE_III_INTELLIGENCE_DELIVERY.md; preserve existing acceptance requirements. G11.1 (closed 2026-12-02) precedes G12. Audit the source before each affected implementation.

Authoritative additive planning references: [Intelligence GDD](PHASE_III_INTELLIGENCE_GDD.md), [Architecture](AUTONOMOUS_INTELLIGENCE_ARCHITECTURE.md), [Templates](UNIVERSAL_TEMPLATE_LIBRARY.md), [Economy](RESOURCE_ENERGY_INDUSTRIAL_GDD.md), [Content bible](ECONOMIC_CONTENT_BIBLE.md), [Delivery](PHASE_III_INTELLIGENCE_DELIVERY.md). Existing frozen requirements remain protected; implementation and source verification are pending.
