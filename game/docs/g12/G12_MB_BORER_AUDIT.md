# G12 audit 2 — the MB borers today

**Status:** audit only, 2026-12-02, on `g12-scope` (cut from `6389ead2`). Nothing in the game was changed. Feeds [the G12 first-slice scope](../G12_FIRST_SLICE_SCOPE.md).

## Counts

- Planned: 12 (MB-01 to MB-12).
- In the game: 3 (`a_mb_wraith`, `a_mb_delver`, `a_mb_atlas`), all in `content/units.json`.
- With their own art: 0. All three draw a surface vehicle through `assets/art/shared_roster.json`.
- With any written description beyond a name: 12, one table row each in `docs/understrike/Specs/04_MILITARY_FLEET_AND_WARFARE.md`. Nine of those have no definition, art, stats or code.

## The three that exist

| | MB-01 Wraith | MB-04 Delver | MB-12 Atlas |
|---|---|---|---|
| Definition | `a_mb_wraith` | `a_mb_delver` | `a_mb_atlas` |
| Drawn as | the IFV (`ifv`) | the mine clearer (`a_mine_clearer`) | the G7.1 breacher (`a_g71_breacher`) |
| Stage | 8 | 9 | 10 |
| Cost / build time | 350 credits, 70 ore / 20 | 550 credits, 110 ore / 28 | 800 credits, 160 ore / 36 |
| Hit points, armour | 300, light | 520, heavy | 820, heavy |
| Speed / sight | 4.4 / 12 | 3.1 / 8 | 2.0 / 7 |
| `understrike_support` | `survey_ticks: 200` | `hard_rock_work: 1` | `exit_clearance: 1` |
| `understrike_exit_width` | 1 (default) | 1 (default) | 2 |
| Bore-to-surface time | 170 ticks | 130 ticks | 90 ticks (200 with no borer) |

All three: role `engineering`, move class `vehicle`, population 3, radius 0.6, no weapon, no passengers, Human A only.

## What the sim does with them (`sim/systems/understrike11.gd`)

| Mechanic | Where | Effect |
|---|---|---|
| Production | `production.gd` 31, 49, 141, 199 | Built only at the UNDERSTRIKE entrance, and only with a Vehicle Workshop online. Recognised by the id prefix `a_mb_`, not by the `understrike_borer` flag (nothing reads that flag). The finished borer is parked on a workshop floor with fewer than two vehicles (`park_borer`). |
| Command card | `presentation/hud/hud.gd` 1110 | The three build buttons are a hard-coded list. |
| Local support | `_borer_support()` 480 | A borer helps only the floor it is parked on, and not while that floor is occupied. The best single value counts; two of the same borer add nothing. |
| Wraith: survey | 347 | A sector survey of a raided or occupied floor keeps tracking contacts for 200 extra ticks (400 in all). |
| Delver: hard rock | 462 | Parked on the deepest floor, it adds 1 to the dig rate of a new floor through hard rock or a fault. No effect in soft rock. |
| Atlas: wide exit | 959, 816, 80 | A surface exit bored from its floor opens with clearance 2: more exit cells, and wide vehicles can use it. The Atlas itself needs such an exit (`understrike_exit_width: 2`) or the lift. |
| Bore to surface | 331–338 | 300 credits and 100 ore. The time is set by a hard-coded list of the three ids. |
| Capture | `capture71.gd` 27, 32 | Tagged `mb_borer` and `human_a_only`: other factions cannot take the fleet. |

What they do not do: they take no part in the G11.1 dig plans (`understrike_works11.gd` never mentions a borer, so corridors, wings and stairways are dug by crews at the same speed with or without one), they carry nobody, they do not fight, they do not tunnel on the surface map, and nothing about them is shown boring. In play they are parked bonuses that look like an IFV, a mine clearer and a breacher.

Tests that pin today's behaviour: `tests/test_understrike11.gd` lines 436–457 and 500. Any redesign has to update them on purpose.

## The other nine: what the documents say

The only description of MB-02, 03, 05, 06, 07, 08, 09, 10 and 11 is the table in `docs/understrike/Specs/04_MILITARY_FLEET_AND_WARFARE.md` (one role line and one trade-off line each). That spec calls all twelve "approved as a design direction and distinct roles" with dimensions, weapons and balance still to be proposed and playtested, and lists what a full spec sheet per class should hold.

| Designation | Role in the spec | Trade-off in the spec |
|---|---|---|
| MB-02 Needle | Micro-bore probe, precision route maker, sensor deployment | Cannot move squads or heavy equipment |
| MB-03 Viper | Fast small-team insertion, compact personnel passage | Limited stores, low support |
| MB-05 Badger | Armoured tunnelling troop carrier, defended drop-off | Broad profile needs route clearance, low stealth |
| MB-06 Striker | High-energy rapid assault borer for breakthrough timing | Heat, power, noise, wear |
| MB-07 Sentinel | Counter-tunnelling detection and local defence | Better in defence than mobile assault |
| MB-08 Ironclad | Protected heavy troop and cargo insertion | Cost, large tunnels, transport bottlenecks |
| MB-09 Titan | Difficult-rock excavation, deep support, military engineering | Slow, expensive, prominent survey signature |
| MB-10 Leviathan | Strategic mega-tunnel builder, logistics corridors | Very large, slow, high resource demand |
| MB-11 Phantom | High-tier adaptive low-signature recon and special operations | High maintenance and material cost, limited throughput |

Other mentions:

- `docs/ROADMAP.md` G11 Phase 2 (line 152): "first combined-arms set from the 12 MB borers (MB-01 Wraith, MB-04 Delver … MB-12 Atlas, working names)".
- `docs/ROADMAP.md` G12 (line 189): the owner's 2026-12-02 decision that all twelve are in G12.
- `docs/ROADMAP.md` G13 (line 205): still says "the remaining borer classes and custom vehicle design". The first half now conflicts with the G12 decision and needs editing when this scope is approved; custom vehicle design can stay in G13.
- `docs/ROADMAP.md` G16 (line 244): "programmable hybrid-material tunnelling (MB-12 Atlas route blueprints)".
- `docs/ROADMAP.md` decision 3 (line 321): MB-04 "MOLE-X" was renamed Delver so that names stay unique. The spec table still says MOLE-X.
- `docs/understrike/Specs/02_WORLD_BUNKER_CONSTRUCTION.md` line 42: "A heavy borer cannot fit through an unmodified WRAITH-sized passage".
- `docs/understrike/Specs/08_PHASES_TESTS_AND_DEFINITION_OF_DONE.md`: test MIL-01, "Borer geometry and route: cannot pass through undersized tunnel or invalid geology".
- `docs/understrike/Specs/09_DECISIONS_01_TO_32.md` line 44: the MB names are working designations; distinct classes and Human A exclusivity are binding.

One name clash: "Sentinel" (MB-07) is already a line of Human A infantry and a building (`g7_sent_*`, "Sentinel Barracks"). None of the other eight working names is used by any definition. The owner renamed MB-07 to **Watchdog** on 2026-12-02.
