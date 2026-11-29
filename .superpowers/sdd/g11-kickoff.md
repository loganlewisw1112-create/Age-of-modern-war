# G11 UNDERSTRIKE kickoff

**Delivery status:** The [G11 Windows-tested baseline](https://github.com/loganlewisw1112-create/Age-of-modern-war/commit/9aa77215aa5d4317ff9bcb849eac2e85b9fe32f9) was published with 1,856 passing Windows regression checks. It includes excavation through B15, six functional modules, lift and repair, infantry and security, sector combat and raids, alternate exits and save continuity. The sections below record the original kickoff scope. [G11.1 full-screen UNDERSTRIKE](../../game/docs/understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md) is the immediate next slice.

Start from the integrated G10.1 baseline on `g71`. Its [stabilization report](g10.1-stabilization-report.md) records 1,842 passing checks across 242 suites. [ROADMAP](../../game/docs/ROADMAP.md) and the [UNDERSTRIKE acceptance spec](../../game/docs/understrike/Specs/08_PHASES_TESTS_AND_DEFINITION_OF_DONE.md) govern the slice.

## First implementation

1. Trace the normal construction command, simulation identity allocation, map geometry updates and save/load path. Reuse the existing world and versioned save system.
2. Establish underground coordinates and persistent bunker, floor and sector IDs. Gate bunker construction in the authoritative command path to Human A at Stage 8 or later. Verify faction and stage rejection and existing surface save compatibility.
3. Add a bounded excavation job in a known geology fixture. Verify stock and geometry are applied once, a mid-job save resumes deterministically and dirty navigation updates stay local.

## First playable checkpoint

In a Stage 8 Human A match, place a bunker, excavate a second floor, build an automated vehicle workshop and take two compatible vehicles down and back on the concealed elevator. Switch between surface, cutaway and floor views during the operation and save/reload mid-trip. Verify that both vehicles retain identity, the surface battle continues and the entrance can be attacked. Keep the design extensible to 15 floors.

## Original follow-on scope

Follow with Phase II exploration, the initial borer and infantry roster, sector capture, legal enemy raids and persistent surface breakthroughs. Carry forward tactical pause, engineering templates, durable saves, speed and accessibility controls. Reuse shared identity, persistence, event ledger and scheduler contracts for XENOGENESIS and establish the Myrieme Forge package/schema and independent tool foundation. Preserve the roadmap acceptance gates and run the existing surface regression before closing G11.
