# G19 "Orbit": scope, started with the Vhessar ground army and the Blight

**Status:** STARTED 2026-12-22. This is not a full G19 scope. It adds two unit packages to G19: the Vhessar ground army (26 units) and a new late-game faction, the Blight (42 units). Everything already planned for G19 stays as written in the sources below.

- **Order:** G18 → G19 → G20 ([roadmap](ROADMAP.md)). G19 is DLC 1 and starts only after the base game is accepted at G18.
- **Vhessar:** already a G19 faction (the arrival war, 21 ships). On 2026-12-22 the owner approved adding the 26 ground units to the G19 plan.
- **Blight:** on 2026-12-22 the owner said: "blight is NEW late game faction (add it to g19 as well)". This replaces the "base game" default in the Blight faction spec.
- **War frigate (owner, 2026-12-25):** the Human A flagship, the Heirloom, gets its space battles and its place in the campaign here, as slice F7 of [its own plan](g14/war_frigate/PLAN.md). The ground version is built in G14 and boarding after G16.
- **What exists:** finished art and animation for all 68 units, imported in full on 2026-12-22 (art only): `docs/g19/vhessar_v2/` and `docs/blight/`, with generators in `tools/art/`. No unit definitions, stats, costs or game code exist for either faction, so neither appears in the game yet.
- **What is mine, not reviewed by the owner:** the work items and their order.

## Sources

- [Roadmap, G19 section](ROADMAP.md), [Space Expansion GDD](SPACE_EXPANSION_GDD.md) and [delivery plan](SPACE_EXPANSION_DELIVERY_PLAN.md).
- [Campaign vision, Part 2](CAMPAIGN_VISION.md): the arrivals, the arrival war and the ship rosters.
- [Faction depth decisions](../../docs/superpowers/plans/2026-11-23-faction-depth-decisions.md): the locked Vhessar and Unbound answers.
- Vhessar package: [README](g19/vhessar_v2/package/README.md), [spec](g19/vhessar_v2/SPEC_v2.md), run records in `g19/vhessar_v2/package/run/`.
- Blight package: [README](blight/package/README.md), one doc per unit in `blight/`, checks in `blight/package/run/`.
- Blight rules: the owner's document "Blight faction spec (Age of Modern War)", roster approved 2026-12-11 and extended 2026-12-12. It is not in the repo; the rules below are a summary.

## Vhessar ground army (26 units)

Serpent-predators 9 to 11 ft tall. Hood shape shows caste, and there are no horns. The locked faction rules still apply: castes, seed beachheads, the Seed Ark and boarding, with Duel and Board as the only ritual buttons and no kneel mechanic.

| Group | Units |
|---|---|
| Caste infantry (12) | Hierarch, Exalted, Oracle-speaker, Fang, Spinecaster, Bulwark, Planter, Mender, Thorn-warden, Thrall, Levy, Saboteur |
| Viper special forces (5) | Tactician, Marksman, Heavy, Shade, Breacher |
| War-beasts (5) | Mushhushshu, Shedu, Ugallu, Anzu (flyer), Bashmu (burrower) |
| AI war-machines (4) | Lattice Trooper, Ravager, Fang Stalker, Ushumgal War-Titan |

- The Ushumgal (id `ai_ziggurat`) is 36.3 m long. It carries four Viper riders and a five-warrior belly garrison, and serves as a mobile command post. The garrison needs its own code.
- Ummu was scratched by the owner. Its files, and the other scratched designs, are in `scratched/` for the record only. Do not build from them.
- The package was made under the old slice number. The import moved `docs/g18/` to `docs/g19/` and updated the paths in the docs and generators. The generator files keep their `g18_vh2_` names, and the run records are unchanged.

## The Blight (42 units)

A new late-game faction: an alien fungus-and-bug ecosystem that wages war. It arrived in ancient times, lay dormant miles down, and was disturbed by a lost pre-collapse experiment. It is not one of the arrivals and has no ship roster. It wakes after the arrival war. Everything it does is biology, nothing magical.

| Family | Units |
|---|---|
| Fungal Horrors (10) | Gnasher, Shelfback, Blister, Melter, Broodcap, Howler, Dragger, Maw Root, Strangler, Gnawroot |
| War-bugs (18) | Stinghound, Retcher, Rupture, Flenser, Stinger, Mourner, Pitlurker, Sunderer, Weaver, Cleaver, Quiller, Gorer, Lobber, Flakmaw, Delver, Crusher, Sower, Brooder |
| Lashers (6) | Lasher, Alpha, Thresher, Vaulter, Hatchripper, Hush |
| Flyers (5) | Swarmer, Snatcher, Broodwing, Drifter, Dangler |
| Titans (3) | Shroudwalker, Behemoth, Maelstrom |

### How it plays (from the owner's spec)

- **Control:** relay Brains burst up from below and control every Blight unit in their radius. Units outside every radius fall back to instinct and ignore orders.
- **Infection:** all living things can be infected, the Vhessar included. The Machine is immune. Medics slow it and hospitals cure it. Bodies dragged to a Nest become Turned; burned or blown-apart bodies cannot.
- **Economy:** biomass for almost everything, and Ichor from held deep sites for Brains and Titans. It never uses credits, timber, food, ore, salvage or power.
- **Production:** Spawning Pits, pods planted by Brooders, and Surge waves released when the Surge meter fills. Normal waves are 50 or more bugs, with hundreds in massive battles.
- **Titan cap:** 2 at once in normal matches, up to 5 in massive ones.
- **Weak to:** fire, bright light, clean kills and losing its Brains. Winter has no effect.
- **Bunkers:** only Human A builds them. The Blight raids, rots and collapses them, and its tunnels are temporary.
- **Defeat:** every relay Brain and every Nest destroyed.
- **Gore:** maximum by default, with a setting that tones it down.

### Not in the package

The spec also calls for the art below. The unit package leaves it out. Concept boards for the Turned animals and the Turned Vhessar were drawn on 2026-12-12; check with the owner what else exists before drawing more.

- The Turned: 11 looks with 3 stages each.
- 10 structures: Relay Brain, Nest, Spawning Pit, Digester, Taproot, Burrow Mound, Deep Shaft, Spore Tower, Gill Wall and Mutation Bed.
- Brood pods and rot ground.
- Toned-down versions of the gore frames.
- Horde pile-up and climb-over animations.

## Work items (proposed)

| ID | Work | Depends on |
|---|---|---|
| VHG-00 | **Done 2026-12-22.** Art imported; the package's check passes for 26 of 26 units, and a test re-render of Fang's idle set matched the shipped sheets pixel for pixel | None |
| VHG-01 | Unit definitions, stats, costs and counters for the 26 units | VHG-00 |
| VHG-02 | Caste, beachhead and machine-link behaviour, beast feral and machine disrupted states, Duel and Board | VHG-01 |
| VHG-03 | Ushumgal: riders, garrison, command post, artillery mode | VHG-01 |
| VHG-04 | Vhessar buildings, AI and skirmish setup | VHG-02 |
| BLT-00 | **Done 2026-12-22.** Art imported; both package checks pass for 42 of 42 units. The generators were not re-run: they expect Linux paths (`/tmp/bk`, `/tmp/aomw`) | None |
| BLT-01 | Remaining Blight art: structures, pods, rot ground, the Turned, toned-down gore, horde movement | Owner approves each sheet |
| BLT-02 | Unit definitions, stats, costs and counters for the 42 units | BLT-00 |
| BLT-03 | Brains and control radius, biomass and Ichor, Nests and production, Surge meter | BLT-01, BLT-02 |
| BLT-04 | Infection, the Turned, medics and hospitals, rot, bunker air filters and lockdown | BLT-03 |
| BLT-05 | Horde movement and the speed budget for waves of 50 to several hundred | BLT-02 |
| BLT-06 | Titans, Blight AI and skirmish setup | BLT-03, BLT-05 |
| FRG (F7) | The war frigate in space. Not broken into items; it waits for the space battles to be scoped | F6 of the [frigate plan](g14/war_frigate/PLAN.md) |
| ARR-01 | Balance and tests for both factions against every existing faction and each other | VHG-04, BLT-04, BLT-06 |

## Owner decisions (2026-12-22)

1. **When the Blight appears:** after the arrival war. The war wakes it, and it becomes the threat of the endless crisis that follows.
2. **Who can command it:** players can, in Skirmish only. In the campaign and Living World the AI always runs it, as with the other new DLC factions.
3. **Art in the repo:** everything in both packages, imported now ("import the art now for em both in full"). This replaces the owner's earlier answer the same day, which left the review records out.
4. **Zha'rek Broods:** removed from the G20 plan. The Blight fills the hive role, and G20 now has three minor powers.

## Still open

- How the Blight fits each of the four arrival-war outcomes (Repel, Viceroy, Alliance with the cult, Lost), which already lead into their own endless crises.
- The stage at which the Blight unlocks in Skirmish.
- The Brain cap, the control radius and the mutation research tree.
