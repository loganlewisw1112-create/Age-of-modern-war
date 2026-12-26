# Blackline: what it is, what the owner decided, and where the files are

**Faction:** Human A only. **State on 2026-12-24:** the look of every unit below is approved. Nothing is in the game: no stats, costs, sounds or code exist. The build plan is in [G14 scope](../../G14_SCOPE.md), slices B1 to B5.

This page wins where an older note in `studies/` differs. Some of those notes still call Blackline a Machine unit, or the dropship a Machine version of the Anvil; the owner corrected that on 2026-12-23. The owner is quoted word for word; everything marked "proposal" is mine.

## The roster

| Unit | Name | What it is | Size | Carries |
|---|---|---|---|---|
| Squad | **Blackline** | Six quiet, elite rifle robots from one order | 2.1 m tall | Rifle, pistol, knife, up to three charges each |
| Pair, heavy half | **Deadline** | Kills or cripples one heavy target from very far away with a 60 mm gun | 2.5 m tall | 16 shells, micro carbine |
| Pair, spotter half | **Sightline** | Marks targets, guards the Deadline, takes over its gun if it dies | 2.1 m tall | Rifle, 10 shells, radar, four small drones |
| Van | **Nightline** | Fast, quiet way in and out | 8.8 m long | 8 seats, both docks for the pair, 1 spare rack |
| Recovery | **Lifeline** | Six wheels and two huge arms; brings back the broken, the dead and the pieces | 7.9 m long | Four body racks, two sentries on the back step |
| Heavy carrier | **Mastodon** | Drives the team into a fight and covers it | 11.5 m long | 12 seats, both docks for the pair, 1 spare rack |
| Truck | no name yet | Semi truck disguised as a plain cargo truck | 23.6 m long | 24 Blacklines and the pair, two hover mechanics inside |
| Dropship | no name yet | Lands, hover-drops by jetpack, or fires pods into the ground | 30 m long | 24: 12 in the bay, 12 in six belly pods |
| Building | no name yet | Makes all of the above; its own [building page](BUILDING.md) | 68 x 48 m | 2 trucks, 2 Mastodons or 4 Nightlines, 1 Lifeline, 1 dropship |

The Deadline and Sightline are one unit: bought, selected and ordered together. Sizes are measured from the models.

**Not Blackline:** a small six-wheeled assault transport was drawn and the owner did not approve it. Its model file is here only because the Nightline, the Lifeline and a squad clip reuse parts of it. Never build it as a unit.

## How they fit in the game (owner, 2026-12-24)

| Question | Answer |
|---|---|
| Which slice | G14, built first, ahead of the Machine units and the air wing |
| Where they are built | A new [Blackline building](BUILDING.md), approved 2026-12-24 |
| When | Stage 10 |
| How many | No cap on robots. Vehicles and the dropship have [limits for each building](BUILDING.md#limits-for-each-building-owner) |
| What balances them | Very expensive, and they need upkeep: "if you can afford them and maage their upkeep , you have better oppurtunity to win longer with them" |
| Losses | The Lifeline repairs crippled robots, rebuilds dead ones for part of the price, and turns loose pieces into a new one. Without a Lifeline they are lost |
| Who rides | Blackline only, in all four vehicles. This replaces the 2026-12-22 answer that the Mastodon carries ordinary troops and supplies |
| Names | Deadline, Sightline, Nightline and Lifeline are final. The existing medical helicopter called Lifeline (`a_lifeline`) gets a new name |
| Who uses them | The player and computer players on Human A. No other faction |
| Space frigate | Planned since 2026-12-25 on [its own page](../war_frigate/PLAN.md): the ground version comes last in G14 |

"EMP and hacking hurt them" was offered as a balance rule and not picked, so there is no special weakness to either.

## Rules that always hold

- Approved looks and clips do not change. A new or changed clip goes to the owner first.
- They always aim, head down behind the sight. No blind fire, no hip fire, no dodging bullets.
- Real weight and gravity. They cannot fly; the jetpack only brakes a drop and is then thrown off.
- The squad's dropship clips use no ropes. The truck's night raid does, by the owner's order.
- Guns work in water and are never held overhead.
- Quiet, not invisible: harder to notice when creeping, and shots give away less. No cloak.
- Team colour is one small metal patch on the left shoulder, and small panels on vehicles.
- Vehicles are as black as the robots, with a few small red sensors. No light strips and no red on glass.
- The truck shows no Atlas name or badge. Its lamps stay lit at night; its paint and cables never glow.
- No cot in the truck: a robot that can walk goes to its own dock, and one in pieces is the Lifeline's job.

## The clips

185 clips: [full list](CLIPS.md). The owner approved the vehicle, pair, mission and truck clips by name and called the first 47 robot clips "PHENOMENAL". The owner saw the other robot clips and the 17 earlier dropship clips and changed or removed some; no separate approval of the rest is on record.

The building has 25 more, [listed on its page](BUILDING.md#the-25-clips).

**The videos are not in this repo**, by the owner's choice. They are on the owner's PC in `Downloads\Blackline Videos\`, sorted by unit.

## What is in `studies/`

The folders keep the names they have on the owner's PC, because the scripts find each other by those names.

| Folder | What it holds |
|---|---|
| `blackline_study/` | Robots, pair, Nightline, Lifeline, Mastodon and dropship: models, all clips, briefs, renderers |
| `blackline_study/final/sprites/` | 113 robot sprite sheets at 3x with their data files, eight facings each |
| `blackline_study/out/designs/` | Design sheets |
| `blackline_study/final/locations/`, `final/stills/` | Mission location pictures, the army picture and the line-up |
| `atlas_blackline_trailer/` | The truck and trailer: models, clearance check, eight design sheets in `out/designs/` |
| `war_frigate_study/` | The space frigate: models, notes, pictures 1 to 63, copied on 2026-12-24 while it was still being worked on, so out of date. Its four films are with the videos |
| `blackline_army/`, `blackline_lineup/` | Scripts for the two big stills |
| `art_upgrade_preview/`, `desert_vehicle_study/` | Only the older vehicle models the frigate loads |

Start with `blackline_study/CLIP_GUIDE.md`, then `SUPPORT_GROUP.md`, `SHIP_CLIPS.md`, `SHIP_RAID_CLIPS.md` and the trailer's `DESIGN.md`.

**To run a script:** it needs Godot 4.7.2, and looks for the game two folders up in `G13_Dev/wt/game`. Copy the `studies/` folders next to a `G13_Dev/wt` checkout, or change that path in the script. The fast renderers (`fast`, `fast3`, `film`, `ray`, `clear`) are Rust source; build them with `cargo build --release`.

`.gdignore` keeps Godot from importing anything in this folder.

[Building](BUILDING.md) · [Clip list](CLIPS.md) · [G14 scope](../../G14_SCOPE.md)
