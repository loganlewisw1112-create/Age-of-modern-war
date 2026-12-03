# G12 later slices: scope and status

Owner instruction (2026-12-03): after the first slice ("Tunnel Fleet", `G12_FIRST_SLICE_SCOPE.md`), carry out the
rest of G12 slice by slice. This file is the plan and the running record. Each slice has what is built, how it is
checked, and where it stands. The order puts small, self-contained work first and the art the owner must approve
early, so approval does not hold up code.

Rules that apply to every slice (from the owner):

- Every unit, vehicle and building has its own design. Sprites come from kit scripts under `tools/art/`.
- The owner approves art at design-sheet stage before a full sprite set is made final.
- Real-world engineering mixed with plausible near-future hardware. Machine designs are next-generation.
- Write-ups are plain: no filler, no jargon.

## Slice 2: catalog units (done)

The 26 approved catalog units are in the game. See `g12/CATALOG_STATS_DRAFT.md`.

| Check | State | Evidence |
|---|---|---|
| Definitions match the approved table | Met | `tests/test_catalog12.gd` 7 of 7 |
| Every unit can be built, routed, drawn | Met | same test; `test_art` 7 of 7; `test_muzzle7` 8 of 8 |
| Special rules change an outcome | Met | Paladin front shield, Phantom hidden when still (same test) |
| Seen in the practice match | Met | click test 11 of 11; `g12/contact/play/g12_borer_6_catalog_units.png` |
| Owner sign-off on game-size art | **Open** | `g12/contact/catalog_game_machine.png`, `catalog_game_human.png` |

## Slice 3: borer leftovers (done)

Lift weight classes, the choice of which borer bores, and the deepening view. Recorded in
`G12_FIRST_SLICE_SCOPE.md` under "What was built differs".

## Slice 4: no pop-cap skirmish (done)

What it is: a "Supply cap" choice in skirmish setup.

- **Standard**: as before. Build depots to raise the cap.
- **High (400)**: every side can field 400 supply without depots.
- **No cap**: the player has no limit. AI sides stop at 400, so an AI army cannot grow until the match stalls.

How it works: match config key `supply` (modes in `content/g12/rules_g12_supply.json`). A mode other than standard
gives each side a supply floor, the same mechanism Last Protocol uses. A standard match is not touched.

| Check | State | Evidence |
|---|---|---|
| Standard match unchanged | Met | `tests/test_supply12.gd`: same state hash with and without the key |
| No cap lifts the player, holds the AI at 400 | Met | same test |
| High gives every side 400 | Met | same test |
| Unknown mode refused | Met | same test |
| Save and load keep the mode | Met | same test, identical hash after loading |
| Setup screen offers the choice | Met by code and menu tests; **owner look open** | `SupplyOption` in `presentation/menu/skirmish_setup.gd`; `test_ui3`, `test_skirm9` pass |
| Performance | Measured, see below | `tools/perf/supply12_probe.gd` |

Performance, sim only, headless, one machine, 2026-12-03. The sim runs 20 ticks a second, so a tick has 50 ms.
Player units (four infantry to one tank) attack-moving across the map:

| Player units | Mean tick | Worst tick |
|---|---|---|
| 200 | 2.3 ms | 21.5 ms |
| 400 | 4.0 ms | 39.1 ms |
| 800 | 8.2 ms | 76.9 ms |
| 1500 | 11.0 ms | 124.3 ms |

Reading: the average stays well inside the budget up to 1500 units. Single ticks go over it from about 800 units
(a short hitch when a very large group is given one order). Drawing cost was not measured; that needs a windowed
run on the owner's machine. Not done: level-of-detail changes for very large armies.

## Slice 5: art backlog redraws (5a: 11 designs approved, 6 third-pass designs awaiting owner approval)

5a status, 2026-12-03, after two owner reviews. Approved: Forge Node, Gravity Mortar, Reclaimer, Artillery Node,
EW Node, Cargo Hauler, Vault Spider, Mega Siege Walker, Repair Bot, Arc Skimmer, Interceptor Swarm. Changed and
awaiting review (sheet `g12/contact/machine_redraw_3_changed.png`): Gorilla Brute (guns removed), Nanite Ram (new
ripper boom), Maintenance Swarm, Munitions Drone, Breacher Crawler, Captain Node (all four redesigned). Struck
from the roster: Ember Hound, Reef Lurker, Signal Wasp, Siege Crawler (deleted) and Mimic Drone (unbuildable,
definition kept for the disguise rule). See `g12/MACHINE_REDRAW_DESIGNS.md` for what each removal changed.
`test_hive9::test_catalog_ge_60` fails (needs 60 Machine units); owner to decide. The 11 approved designs are in
the game: sprite sets in `assets/art/g12_machine/` from `tools/art/g12_machine_redraw.gd`.

From `g12/G12_ART_BACKLOG.md`. Machine first, then Human B, then the rest.

- **5a Machine, same picture (22 definitions).** Groups 1, 2, 4, 5, 6, 16, 24, 25, 26, 27, 28 of the Rank 1 table.
  Each gets its own next-generation design, a design sheet for the owner, then a sprite set, wreck and icon.
- **5b Human B, same picture (19 definitions, 17 of them the mirrored Counter-Nanite roster).** Human B versions
  get their own gear, colours and silhouettes instead of a copy of Human A's.
- **5c Same outline (44 definitions)**, the Shadow Coalition infantry and buildings first.
- **5d Wrecks and icons**: 41 definitions with no wreck, 37 with no icon, plus the shared ones.

Checks: `tests/test_art_unique12.gd` extended so that no two definitions in the redrawn set share a picture or an
outline; the audit tool's counts for the redrawn groups drop to zero; owner approval of each design sheet recorded
in `g12/` before the sprite set is made final.

## Slice 6: richer animation

Every unit gets more than the present idle, move and fire frames, matched to how the machine really moves:
tracked vehicles get track and suspension motion, walkers a full gait, aircraft banking and rotor or thrust
changes, infantry reload and stance changes. Done through the kit scripts so that all sets stay consistent.
Check: per-class frame lists in a test, and contact sheets for the owner.

## Slice 7: human depth

Training facilities and courses, readiness, bunk rotation, base security, combined arms and close-quarters
battle, recon and sniper teams, upgrades, specialists. Split into its own slices; 7a is done first because the
others build on a per-soldier record.

### 7a Named soldiers and careers (done)

Veterancy (experience and five ranks) was already in the game from G6.1. 7a adds the person:

- Every human foot soldier has a name, shown with their rank: "Sgt J. Mercer". The name comes from the match seed
  and the soldier's id, so it never changes and costs nothing to store.
- Kills are counted per soldier and shown first in the unit inspector.
- A soldier with 3 kills or the rank of veteran and above who dies goes on a roll of the fallen (last 30).
- "Named soldiers" switch in skirmish setup, on by default. A match started without it keeps no record, so
  older saves, replays and reference hashes are not affected.

| Check | State | Evidence |
|---|---|---|
| Off: no record, match unchanged | Met | `tests/test_soldiers12.gd` 6 of 6 |
| Names stable, varied, differ by seed | Met | same test |
| Machines and vehicles are not named | Met | same test |
| Kills counted and shown in the inspector | Met | same test |
| Notable dead go on the fallen roll | Met | same test |
| Save and load keep careers | Met | same test |
| Owner look at the inspector line and the switch | **Open** | |

Not done in 7a: a screen that lists the roll and the fallen (belongs with the after-action report, slice 8);
names for vehicle crews.

### 7b onward (not started)

Training courses and readiness, bunk rotation, base security, close-quarters battle, recon and sniper teams,
specialists and upgrades. Each needs its own scope note before code.

## Slice 8: maps and modes

New biomes, urban depth, a procedural map generator, special operations missions, weather and day and night in
every mode, after-action reports.

## Slice 9: expanded-design items

Scenario schema and creator, replay recording, BLACK OPERATIONS and CRUCIBLE prototypes, Academy, doctrine and
formation identity.

## Slice 10: Forge and XENOGENESIS G12 contracts

Forge language generation and communication foundations; XENOGENESIS species, ecology, population and environment
contracts; representative offline fixtures. Also the Phase III G12 items: tactical AI, surface gathering, farms,
terrestrial ecology.

## Owed from the first slice

- Full regression run on the candidate commit (S1-07). Not run in the build session: the full suite takes two to
  three hours and the session was told not to run it.
- Owner playtest of `PLAY_G12_1.bat` (S1-08).
- Owner review of the art backlog (S1-03), the Delver worm motion and the Vanguard game-size look.
- `tests/test_art_g3b.gd` "sane frame size" fails for sprites wider or taller than 128 px. It already failed
  before G12 for two older units; the large borers and catalog aircraft add to it. The 128 px limit is from G3b
  and no longer fits; the owner should say whether the limit is raised or the check retired.
