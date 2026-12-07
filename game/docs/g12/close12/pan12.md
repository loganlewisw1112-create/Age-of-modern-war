# Panthera pounce against light Machine units (pan12)

Owner pick: the Panthera does half damage to light Machine units.

Code: `content/g12/defs_g12_catalog.json` (the pounce weapon entry), `sim/systems/catalog12.gd` (the rule),
`sim/systems/combat.gd` (four lines that call it). New test: `tests/test_pan12.gd`.

## What changed
Before, the pounce (`g12_panthera_pounce`, 55 damage, class melee) used the melee row of the armour table, which gives
0 to light armour. Most Machine units have light armour (41 of 61), so the Panthera did nothing to them.

Now the pounce entry has `"machine_light_mult": 0.5`. When a pounce hits a unit whose definition is Machine faction
with light armour, the hit does 55 x 0.5 = 27.5 instead of 0. Every other multiplier (doctrine, cover, facing and so
on) still applies on top, as for any hit. Everything else is unchanged:
- heavy Machine units: still 0;
- light units of the other factions: still 0;
- soldiers: still 55;
- other melee weapons (the Machine claw `g6_claw`, `g5_takedown`): no rule, still use the melee row;
- the armour table itself is not changed.

How it works: combat stats carry `ml12` only for a weapon with `machine_light_mult`. Right before a hit is applied,
`Catalog12.vs_machine_light` gives a copy of the stats with damage x 0.5 and a class name (`melee_ml12`) that has no row
in the armour table, so the table multiplies by 1. That class is also absent from the cover and suppression tables,
like melee, so nothing else about the hit changes. The Damage event for such a hit reads `cls: melee_ml12`; nothing in
the game reads that field for melee. `Combat.shot_damage` (used by squad focus fire and the Last Protocol fire
discipline to estimate damage) uses the same rule, so its estimate matches the real hit.

## Target choice
Target choice was not the problem. The target finder picks the nearest visible enemy and does not look at damage, in
both the script and the native search, so the Panthera already ran at light Machine units. It now hurts them.

## Numbers
Probe: `.plan/s12/tmp/pan12/probe.gd`. One idle Panthera (420 hp) and one enemy 8 tiles away on open grass. The
Panthera finds the target on its own, runs to it (first strike after about 1.3 s) and strikes every 1.2 s at 90% hit
chance: about 20.6 damage a second against light Machine units.

| Target | hp | per strike | kill, target cannot fire back | kill, real fight | Panthera hp left |
|---|---|---|---|---|---|
| Captain | 220 | 27.5 | 9.8 s | 9.8 s | 411 |
| Jackal | 340 | 27.5 | 16.8 s | 19.1 s | 83 |
| Stalker Synth | 450 | 27.5 | 22.6 s | 21.4 s | 400 |
| Mauler | 520 | 27.5 | 24.4 s | 23.3 s | 420 (its claw does 0 to the Panthera) |
| Enforcer | 520 | 27.5 | 24.9 s | 26.1 s | 391 |
| Spider Layer | 600 | 27.5 | 28.2 s | 28.2 s | 381 |
| Rover | 620 | 27.5 | 29.5 s | Panthera lost | 0 (Rover left with about 317 hp) |
| Salvor (unarmed) | 700 | 27.5 | 32.9 s | 32.9 s | 420 |
| Goliath, Juggernaut (heavy) | | 0 | never | Panthera lost | |
| Human B armoured car (light) | 360 | 0 | never | Panthera lost | |
| Rifleman | 100 | 55 | 3.2 s | 5.9 s | 417 |

## How it was checked
- `tests/test_pan12.gd` (4 tests): the weapon entry and the unchanged melee row; damage per strike on six light Machine
  units (27.5), two heavy Machine units (0), two Human B light vehicles (0), a soldier (55), and the Machine claw (0 on
  light armour, no rule); an idle Panthera finds, chases and destroys a Salvor 8 tiles away within 40 s with every
  strike at 27.5; a Panthera striking a Human B field ambulance still does 0 and its hp does not move.
- `bash tests/run.sh --only=test_pan12,test_catalog12`: pass=11 fail=0.
- Every other test file that mentions melee, pounce or Panthera: `--only=test_army71,test_roof7`: pass=20 fail=0.
- The five match hashes, options off: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all equal to
  before. Those matches (Human A v Human B, Human B v Machine) have no Panthera fighting Machine units, so they show
  that nothing else moved; the rule itself is covered by the test and the probe.

## Not done
- The Panthera still attacks the nearest enemy even when its strike does 0 (heavy Machine units, light vehicles of
  the other factions) and keeps striking it for nothing until it dies or is ordered away. Every unit in the game picks
  targets this way; changing it was not part of this item.
- No computer player change: the computer builds and sends the Panthera as before.
