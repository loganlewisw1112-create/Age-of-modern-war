# G12 first slice — "Tunnel Fleet": own art for the borrowed 55, and twelve real borers

**Status:** APPROVED by the owner 2026-12-02, with the five answers under "Owner decisions" below. Development started 2026-12-02 on `g12-tunnel-fleet` (cut from `g12-scope`): DOC-01, ART-01, the BOR-01 design sheets and the ART-02 and borer contact sheets come first and then wait for the owner's two design reviews. This document and its two audits are the only changes on `g12-scope`, which was cut from `origin/g11.1-understrike-fullscreen` at `6389ead2` because `origin/g11` is still at `b47851e1` and does not contain the G11.1 close-out. No game code, content or art was touched.

**Audits behind this scope:** [shared art](g12/G12_ART_SHARING_AUDIT.md) (with [the full roster](g12/g12_art_roster.csv)) and [MB borers](g12/G12_MB_BORER_AUDIT.md).

**Goal:** In one practice match the owner can build all twelve MB borers, see twelve different tunnel boring machines, and use each for a job no other borer does. On the surface, nothing Human A fields is wearing another unit's or building's sprite.

## Why this slice first

The owner's two 2026-12-02 additions are the part of G12 that can be finished and playtested the way G11.1 was: they build on the bunker that was just approved, need no new game system, and end in something the owner can look at and play. The rest of G12 (training, base security, maps, modes, the expanded-design prototypes) is larger and stays for later slices.

## What the audits found

| | Count |
|---|---|
| Unit and building definitions in the game | 543 (185 buildings, 142 infantry, 135 ground vehicles, 59 aircraft, 22 ships) |
| Entries in `shared_roster.json` that borrow a sprite | 55, all Human A: 44 Counter-Ghost, 7 G7.1, 3 borers, the UNDERSTRIKE entrance |
| Definitions that draw a picture another definition also draws | 172, in 74 groups |
| New sprites needed to make every picture unique | 99: the 55 above plus 44 found outside the list (22 Machine, 19 Human B of which 17 are Counter-Nanite teams and APCs mirrored from Human A, 3 others) |
| Further redraws for "same outline, different colours" | about 43 in 28 groups (25 buildings, vehicles and aircraft; 18 infantry) |
| MB borers planned / in the game / with their own art | 12 / 3 / 0 |
| Borers with a role line in the UNDERSTRIKE spec but nothing else | 9 |

Today's three borers are parked bonuses: each helps only the floor it sits on (longer contact tracking, faster hard-rock digging, a wider surface exit) and shortens the bore to the surface. None of them digs a dig plan, carries anyone or fights, and they look like an IFV, a mine clearer and a breacher.

## Build items

Work runs in this order. ART comes before BOR only where they compete for the same hands; the borer design sheets (BOR-01) can be reviewed while ART-03 is being drawn.

### Part A — art, in the owner's order: borrowed sprites first, then the wider audit

| ID | Build item |
|---|---|
| ART-01 | **Uniqueness check.** A test that resolves every definition to its picture the way the game does and fails when any two definitions, infantry included, draw the same picture or the same outline, or when anything falls back to the placeholder silhouette. It starts with a list of today's known offenders taken from the audit; entries can only be removed. |
| ART-02 | **Designs for the 52 non-borer borrowed entries**, as pixel contact sheets for owner review before full sheets are drawn: 21 buildings (including the UNDERSTRIKE entrance and the Bulwark APC shed), 14 infantry, 10 vehicles, 7 aircraft. Every one gets its own outline. Infantry may keep Human A body proportions, but each needs its own outline and must also differ in at least two of gear, weapon and pose (owner decision 4). Real engineering mixed with plausible near-future hardware, in Human A's existing style. |
| ART-03 | **Draw the 52** through pixel-art kit scripts (`tools/art/g12_roster_*.gd`, a new `g12_roster` art group), each to the same standard as the sprite it replaces: facings, animation frames, team-colour mask, wreck, command icon, and for buildings the construction, damage and rotation states. |
| ART-04 | **Retire the borrowing.** Remove each `shared_roster.json` entry as its art lands, until the file is empty. Remove the hard-coded "entrance uses the ATGM bunker icon" line in `art_catalog.gd`. |
| ART-05 | **Wider art audit.** Contact sheets of all 543 definitions by faction and class, an automated near-duplicate pass, and a look at wrecks, icons and turret overlays, which the first audit did not compare. Output: a ranked redraw backlog (`docs/g12/G12_ART_BACKLOG.md`), starting from the 44 and 43 already found, plus the disguise and loadout states that owner decision 3 brings in. This slice delivers the backlog, not the redraws. |

### Part B — the twelve borers

| ID | Build item |
|---|---|
| BOR-01 | **Design sheet for each of the twelve** (`docs/g12/MB_BORER_DESIGNS.md`): the real machine it is based on, its near-future element, cutter type, size and lift weight class, crew, passengers, weapon if any, its one distinct function, its trade-off, stage, cost. Owner review before art and code. The proposal to review is the table below. |
| BOR-02 | **Art for all twelve** (`tools/art/g12_borers.gd`, group `g12_borers`): surface sheet with idle, move and boring frames (the cutter turns), wreck, command icon, and the same sprite on the bunker floor map. Twelve outlines that cannot be mistaken for each other or for a surface vehicle. |
| BOR-03 | **Data, not hard-coded names.** Twelve definitions and production entries. Replace the `a_mb_` name checks, the three-id bore-time list in `understrike11.gd` and the three-button list in `hud.gd` with fields on the definition. A Borers sub-menu on the bunker command card, since twelve buttons will not fit beside the others. |
| BOR-04 | **Rework Wraith, Delver and Atlas**: new stats and the functions in the table below. Their current bonuses are kept where the table says so. |
| BOR-05 | **The nine new borers**, each with the one function in the table below, built on bunker systems that already exist (surveys, new-floor digging, dig plans and faults, surface exits, raids and alerts, the lift, transport). |
| BOR-06 | **Borers visibly bore.** A borer that is digging drives to the rock face on the floor map and cuts tile by tile; a bore to the surface shows the machine breaking through. |
| BOR-07 | **Saves.** A G11.1 save with the old three borers loads and plays on. A save taken mid-bore resumes with an identical state hash. |
| PLAY-01 | **Practice match** (`PLAY_G12_1.bat`): the G11.1 three-floor practice bunker with a workshop, all twelve borers unlocked and resources to build them, and a surface base that shows the redrawn Counter-Ghost units and buildings. |
| DOC-01 | **Roadmap.** Mark this slice in `ROADMAP.md`; change the G13 line "the remaining borer classes" (custom vehicle design stays in G13); in the UNDERSTRIKE spec table fix "MOLE-X" to Delver and rename MB-07 Sentinel to Watchdog. |

### Proposed borer designs (for review under BOR-01)

Each borer has one job that no other has. "Uses" names the existing system it plugs into.

| | Based on | Distinct function in this slice | Trade-off | Uses |
|---|---|---|---|---|
| MB-01 Wraith | Microtunnelling (pipe-jacking) machine; battery-electric, vibration-damped | **Scout.** Shows rock types and faults in its floor's dig zones before a plan is approved. Keeps today's longer contact tracking. Carries one four-man squad. | Light armour, narrow bore, no vehicle exit | Surveys, dig-plan geology |
| MB-02 Needle | Directional drilling rig on a small tracked carrier; unmanned, with a sensor string | **Early warning.** Drills a sensor line; raids on its floor and the one below are announced early. | Cannot dig a passage, carry anyone or fight | Raids and alerts |
| MB-03 Viper | Auger boring machine with a crew cab | **Fast infantry exit.** Bores an infantry-only surface exit in about half the normal time and delivers one squad through it. | Vehicles cannot use its exit; no support bonus | Bore to surface, infantry exits |
| MB-04 Delver | Roadheader: boom-mounted cutting head, loading apron, conveyor | **Dig-plan workhorse.** Corridors, wings and stairways on its floor are dug faster. Keeps today's hard-rock bonus. | Moderate speed, unarmed | Dig plans |
| MB-05 Badger | Single-shield tunnel boring machine scaled to an APC, rear ramp | **Armoured carrier.** Takes eight infantry out through a vehicle exit under armour and holds the exit mouth with a machine gun. The first armed borer. | Wide and loud; needs a vehicle-width exit | Transport, vehicle exits |
| MB-06 Striker | Hard-rock cutterhead with a thermal spallation torch ring | **Fastest breakthrough.** The shortest vehicle-width bore to the surface. | Must cool down before boring again | Bore to surface |
| MB-07 Watchdog (was Sentinel) | Seismic listening array and small drill on a tracked carrier, remote weapon station | **Counter-tunnelling.** Parked on a floor, it weakens raids there and fights them. | Cannot bore an exit; poor on the move | Raids, floor defence |
| MB-08 Ironclad | Double-shield tunnel boring machine, two-section body with a cargo deck | **Heavy lift without the lift.** Carries one vehicle and eight infantry to the surface through a wide exit in one trip, even when the lift is out. | Expensive; needs an Atlas-width exit | Wide exits, transport |
| MB-09 Titan | Main-beam gripper machine with a large disc cutterhead and rock-bolting rigs | **Deepening.** New floors are excavated faster in any rock, with the largest bonus in hard rock and faults; shoring a fault on its floor costs less. | Slow, heavy, costly | New-floor excavation, faults |
| MB-10 Leviathan | Large-diameter slurry shield with trailing gantry cars | **Vehicle galleries.** The only borer that digs vehicle-width corridors in the dig zones (corridors are infantry-only today). | Too big for the lift: assembled on its floor and takes both vehicle spaces | Dig plans (one new plan type) |
| MB-11 Phantom | Convertible variable-density machine in a faceted shell, active vibration cancelling | **Chosen exit.** The player picks where its surface exit opens (today the site is automatic). | Late, expensive, one squad only | Bore to surface |
| MB-12 Atlas | Tunnel boring machine with a segment erector and lining printer | **Finished routes.** What it bores is lined as it goes: exits open wide (as today) and dig plans on its floor are shored in advance, so a fault does not stop them. | Slowest and most expensive; extra ore per tile | Wide exits, dig plans, faults |

Stage bands, costs, hit points and speeds are set on the design sheets. The starting proposal keeps Wraith at Stage 8, Delver at 9 and Atlas at 10 and places the nine new borers between Stage 8 and 10.

## Done when

| Check | Required evidence |
|---|---|
| S1-01 Borrowed sprites gone | `shared_roster.json` is empty. All 55 former entries draw art made for them. Before-and-after contact sheets are in `docs/g12/`. |
| S1-02 Outline rule holds for new art | The ART-01 test passes with all 55 removed from its known-offender list: none of the new sprites, infantry included, shares a picture or outline with any definition. The owner has looked at the infantry sheet and agrees the 14 also differ in at least two of gear, weapon and pose. |
| S1-03 Wider audit delivered | `G12_ART_BACKLOG.md` lists every remaining offender with counts by faction and class, ranked, and the owner has reviewed it. |
| S1-04 Twelve borers exist | Twelve definitions, twelve approved design sheets, twelve sprite sets. Each can be built in the practice match from the Borers menu. |
| S1-05 Each borer has its own job | One sim test per borer shows its function changing an outcome (for example: the same plan through a fault stops without an Atlas and completes with one), and a test shows no two borers grant the same benefit. No borer is recognised by its name in code. |
| S1-06 They look like they bore | In the practice match a digging borer is seen at the rock face on the floor map, and a breakthrough is seen on the surface. Checked by the scripted click test and by the owner. |
| S1-07 Saves and regression | A G11.1 save with the old borers loads and plays on; a mid-bore save resumes with an identical hash. Full regression run on the candidate commit, with any failure named. |
| S1-08 Owner playtest | The owner plays `PLAY_G12_1.bat`, builds and uses the twelve borers, looks over the redrawn Human A roster, and the result is recorded here before the slice is closed. |

### Where the checks stand (2026-12-03)

| Check | State | Evidence |
|---|---|---|
| S1-01 | Met | `shared_roster.json` is `{}`; sheets in `docs/g12/contact/` |
| S1-02 | Met by test; owner look at the infantry sheet recorded in `g12/ROSTER_DESIGN_REFERENCES.md` | `tests/test_art_unique12.gd` 5 of 5, borrowed list empty |
| S1-03 | Delivered, **owner review open** | `g12/G12_ART_BACKLOG.md`, `g12/g12_art_audit.json`, sheets in `g12/contact/audit/` |
| S1-04 | Met, except the owner's approval of the reworked Delver and Phantom motion | twelve definitions and sprite sets; Borers page lists twelve (click test) |
| S1-05 | Met | `tests/test_borers12.gd`, one test per borer plus the no-duplicate and no-names-in-code test |
| S1-06 | Met by click test, **owner look open** | `--debug-select=borer_ui_test` 11 of 11; pictures in `g12/contact/play/` |
| S1-07 | Save tests met; full regression run on `eb73a2dd` (1996 pass, 8 fail, five fixed) | `test_saves_old_borers_and_mid_bore`; [REGRESSION_2026-12-03.md](g12/REGRESSION_2026-12-03.md) |
| S1-08 | Met 2026-12-03 | The owner played `PLAY_G12_1.bat` and wrote "i approve of g12 in full". Two playtest notes (building scale, animation) are recorded in `G12_LATER_SLICES.md` as slices 11 and 12 |

What was built differs from the plan above in these places:

- The functions follow the scope table (Part B), not the longer wording in the design sheets, where the two differ.
- Lift weight classes are in (added after the first pass): light borers share the lift, medium ones (Delver, Badger, Striker, Watchdog) ride alone, heavy ones (Ironclad, Titan, Atlas) ride alone and the lift takes twice as long, and the Leviathan never rides it.
- When several borers that can bore an exit are parked on one floor, the fastest ready one is used unless the player selects a parked borer on the floor map first; the Bore Surface Exit button names the machine that will cut.
- A new floor being dug is shown on the deepest floor as a cut beside the lift with its progress; a Titan parked there is drawn working at the cut.
- The Phantom moves as a rigid machine with a pitching head, not as a worm (owner, 2026-12-03). The Delver keeps worm motion.
- The 26 catalog units were added after the owner approved their stats table (`g12/CATALOG_STATS_DRAFT.md`): definitions in `content/g12/`, sprites from `tools/art/g12_catalog.gd`, tests in `tests/test_catalog12.gd`. Their game-size art still needs the owner's sign-off.

## Size of the slice

64 new sprite sets (52 roster entries and 12 borers), twelve small sim functions on existing bunker systems, one new dig-plan type, one test for art uniqueness, one practice match. No new game system. The two owner reviews at contact-sheet stage (ART-02, BOR-01) are there so that no full sheet is drawn for a design the owner would reject.

## Left for later G12 slices

- **Art backlog redraws** from ART-05, all required by the owner's decisions: the 44 remaining shared pictures (22 Machine, 19 Human B including the 17 mirrored Counter-Nanite definitions, 3 others), the roughly 43 same-outline cases including all 18 infantry, own art for the disguise and loadout states (Machine mimic, exo armour, the enlarged dropship), and whatever the contact-sheet review adds.
- **Human depth:** training facilities and courses, readiness, bunk rotation, base security, combined arms and CQB, recon and sniper teams, upgrades, named soldiers and careers, specialists, veterancy.
- **Maps and modes:** new biomes, urban depth, procedural map generator, special operations missions, weather and day/night for every mode, after-action reports.
- **No pop-cap skirmish.**
- **Expanded-design items for G12:** scenario schema and creator, replay recording, BLACK OPERATIONS and CRUCIBLE prototypes, Academy, doctrine and formation identity.
- **Forge and XENOGENESIS G12 contracts**, and the Phase III G12 items (tactical AI, surface gathering, farms, terrestrial ecology).

Left for G13 or later, not G12: borers tunnelling between bunkers and logistics corridors, custom vehicle design, per-component borer damage, signature and stealth simulation, Atlas route blueprints (G16).

## Owner decisions (2026-12-02)

The five open questions were put to the owner on 2026-12-02. Answers:

| # | Question | Decision | Effect on this scope |
|---|---|---|---|
| 1 | All twelve borers playable in this slice, or only designed and drawn? | **All twelve playable**, each with its one function. | As proposed (BOR-04, BOR-05). |
| 2 | Rename MB-07 "Sentinel", which clashes with the Human A Sentinel infantry line and building? | **Rename to MB-07 Watchdog.** No existing definition uses that name. | Table above and DOC-01 updated. The other eight working names stay. |
| 3 | Do deliberate look-alikes (Machine mimic disguise, exo-armour loadout swap, Human B Counter-Nanite teams on Human A's sheets) count as reused sprites? | **Redraw everything. No exemptions.** | The 17 Human B definitions and the disguise and loadout states join the redraw backlog (ART-05). See the note below. |
| 4 | How different must two infantry types be? | **Both tests:** each infantry type has its own outline, and also differs in at least two of gear, weapon and pose at game zoom. | ART-01 fails on shared infantry outlines; the 14 roster infantry are designed to this bar; all 18 same-outline infantry in the audit need redrawing. |
| 5 | What follows this slice? | **Human depth, with the art backlog beside it.** Slice 2 starts training facilities and readiness; redraws continue in batches by faction, Machine first, then Human B. | Recorded for slice 2 scoping. |

Note on decision 3, to settle at the design review: a mimic exists to be mistaken for the unit it copies. "Its own art" is read here as the disguised mimic getting its own sprite that resembles the target without reusing the target's sheet, and marines in exo armour getting an exo sprite of their own instead of the exo trooper's. If the disguise sprite is visibly different to the enemy player, the mimic's deception gets weaker, so how close the copy may look is a gameplay choice as well as an art one.

[Development roadmap](ROADMAP.md) · [Shared art audit](g12/G12_ART_SHARING_AUDIT.md) · [MB borer audit](g12/G12_MB_BORER_AUDIT.md) · [G11.1 slice, the model for this one](understrike/G11_1_FULL_SCREEN_FIRST_PLAYABLE.md)
