# Three simulation bug fixes (fix12)

Code: `sim/systems/combat.gd` (bugs 1 and 2), `sim/systems/air.gd` (bug 3). Test helper: `tools/airfix71_probe.gd`
(one fixture change, approved by the orchestrator on need `test.airfix71`, seq 1641). No test file was edited and
`native/rts_core` was not changed.

These are fixes, not new rules, so they are not behind a match option. They act only when a match has aircraft or
anti-air weapons; the five reference matches have neither and hash exactly as before (see "How it was checked").

## 1. Anti-air weapons hit ground units and buildings
**What was wrong.** Weapons marked `air_only` (aam_missile, g12_raptor_aam, swarm_aa, g6_sam, g6_ciws_laser,
g6_flak_twin, g6_net, g6_pulse_aa, g6_manpads, g6_exo_aa_missile) also shot tanks, soldiers and buildings. Combat
asked the air rule (`Air.can_target`) only when the target was an aircraft, and the weapon record combat reads had no
`air_only` flag. The native target finder and the native unit step have no such rule either.

**Change.**
- The weapon record gets `air_only`. The unit record gets `air_t`: an aircraft as `Air.can_target` sees it (`is_air`,
  or a move class starting with "air", which also covers the Counter-Ghost craft).
- `_g5_ok`: an `air_only` weapon takes only aircraft. A landed aircraft is still a target, as it was before.
- `_valid_target`: an `air_only` weapon drops a ground unit, building or bridge it was aimed at.
- `find_target` and `_find`: an `air_only` shooter skips every building. The building half of the search never asked
  `_g5_ok`, so the first rerun still showed missiles hitting buildings; this closed it.
- Native hand-off: the shooter flag 8 (the one used for "cannot reach a roof mount") is also set for an `air_only`
  shooter. On that flag the native finder and the native unit step hand the shooter back to the GDScript code, which
  has the rule. No Rust change.
- Player orders: an attack order on a ground target with only `air_only` units selected is refused with
  "Selected units can only engage aircraft."

**Numbers.** Catalog run, the same 8 matches as bal12c (Human A against the Machine, both sides, both maps, base and
all options, 1200 s each, bal12c's `cat_match.gd` unchanged). Damage by `air_only` weapons:

| Shooter, weapon | to ground units, before | after | to buildings, before | first rerun | after |
|---|---|---|---|---|---|
| Falcon, aam_missile | 22743 | 0 | 5285 | 2597 | 0 |
| Stormwing, aam_missile | 26857 | 0 | 6909 | 3024 | 0 |
| Raptor, g12_raptor_aam | 6087 | 0 | 8574 | 9582 | 0 |

Shots at targets on the ground fell from 404 / 487 / 230 to 9 / 3 / 59, and all their damage went to landed
aircraft (756 / 168 / 4062). Damage to aircraft in flight: 20328 / 19824 / 13664 before, 21924 / 16044 / 14409
after.

Unit table against bal12c's: every catalog unit was still built, moved and, if armed, fired. Total damage dealt fell
for the three missile craft (Falcon 48354 to 22680, Stormwing 53670 to 16212, Raptor 29250 to 18643). The other units'
numbers moved too, because the matches play out differently once the missiles stop hitting tanks. Two of the eight
matches ended early with a Machine win: base Machine v Human A seed 2 river crossing (602 s before, 441 s after) and
all-options Machine v Human A seed 2 river crossing (full 1200 s before, 685 s after). Human A's missile craft no
longer kill Machine ground units, which is part of why.

## 2. A landed aircraft with no ammo took off and landed every 2 ticks
**What was wrong.** Combat gave an aircraft on its pad with no ammo a target out of range. The chase made it move,
the flight code lifts any landed helicopter or VTOL that moves, in the air it had no ammo so it went straight back
and landed, and the next combat step lifted it again.

**Change.** New check `_dry_grounded` in `combat.gd`: a landed aircraft whose unit has ammo (`ammo_max` above 0) and
has none left does not chase. Only the automatic chase: a player's attack order still lifts it. The Vanta has
`ammo_max` 0 (it fires from its own magazines), so it is never held.

**Numbers.** Overlord landings per match in the same 8 catalog matches: before, 559 and 568 in two matches and 3 to 57
in the others; after, 3 to 24 in every match. All 8 matches: 1277 landings and 1269 take-offs before, 109 and 100
after. Trace of one match (base Human A v Machine seed 1 river crossing, the 559 match): before, Overlord 79 landed
558 times and took off within 4 ticks of landing 542 times; after, Overlord 79 landed 7 times and Overlord 80 4 times,
and no take-off came within 4 ticks of a landing. Second trace (all options, Human A v Machine seed 1 city, the 568
match): after, 2 and 1 landings, none followed by a take-off within 4 ticks. (An earlier trace, made before the
building part of fix 1, showed one take-off 1 tick after a landing by an Overlord with 13 rounds left and its pad
gone; it had ammo, so it was not this bug, and it is not in the final run.)

Probe (`.plan/s12/tmp/fix12/fix12_probe.gd --case=dry`): a VTOL Dropship and an Overlord on their pads with no ammo
and none in stock, an enemy truck in sight but out of range, 60 s: 0 take-offs and 0 landings each; both kept the
truck as their target for 1198 of 1200 ticks.

## 3. The second helicopter of a small helipad circled
**What was wrong.** The Human A Helipad gives two home slots but has room for one 7 m helicopter. When both came back,
the second found its pad taken and circled beside it until the first flew again or its own fuel ran low.

**Change (`air.gd`).**
- `_mate_holds71`: true when a craft's own helipad or FARP has no room for it and a craft with the same home pad has
  landed on it.
- `_beside71`: the craft then flies to the nearest open ground beside the pad (the same search as the low-fuel
  give-up) and lands there. Event `AirNoPad` with reason `pad_mate` (the player sees "no pad, landing in the open
  beside base").
- `_service`: a craft standing beside its own pad (within 21 tiles) is rearmed and refuelled from that pad. Without
  this it never was: the helipad's service radius is 2.6 tiles and the open-ground search starts at 3 tiles.
- Home slots and the pad room rule are unchanged.

**Numbers.** Probe (`fix12_probe.gd --case=pad`, both orders of who lands first): two Attack Helicopters of one
helipad fly out 14 tiles, run dry 1 s apart and return. The first lands on the pad. The second gets `AirNoPad`
(pad_mate) on the tick the first lands and lands 3.54 tiles from the pad centre 3.2 to 3.4 s after it turned back,
with 0 ticks of circling, and is rearmed there (16 of 16 rounds).

**Test helper change.** `test_airfix71`'s "pad taken" case spawned its filler helicopter on the pad, where it took the
pad's free home slot and so became a pad-mate: the new rule landed the test craft beside the pad instead of making it
wait. On the orchestrator's decision (need seq 1641) `tools/airfix71_probe.gd` now releases the filler's home slot, so
"taken" means taken by a craft based elsewhere. The test file and its expected results are unchanged.
`test_airfix71`: 6 of 6 pass.

## How it was checked
- Parse checks: `combat.gd`, `air.gd` and `tools/airfix71_probe.gd` parse; all three saved with LF line endings.
- Five reference matches (`runs_c.gd` setup through `.plan/s12/tmp/fix12/aocount.gd`, 14000 ticks):
  6ee9c0407535 9e73727e09b4 6520b431c8fe (seeds 1 to 3) and 9dfd6f4aef29 08f5ed47fe37 (seeds 4 and 5, Human B v
  Machine), all as before. No `air_only` weapon fired and no aircraft event happened in them, so these matches show
  only that nothing else changed.
- Catalog: 8 matches, no script errors (`.plan/s12/tmp/fix12/C5_driver.txt`, tables `.plan/s12/tmp/fix12b/C5_table.txt`
  against `.plan/s12/tmp/bal12c/C3_table.txt`).
- Tests: 71 test files that touch combat, air, anti-air weapons, the catalog and performance, in 5 batches run side
  by side (`bash tests/run.sh --only=<batch>`, lists in `.plan/s12/tmp/fix12/batch0.txt` to `batch4.txt`, output in
  `.plan/s12/tmp/fix12b/tb0.txt` to `tb4.txt`): pass=155 fail=0, pass=130 fail=0, pass=138 fail=0, pass=131 fail=2,
  pass=142 fail=0. The two failures are known and not caused by this work: `test_catalog12` (Dreadwing and Eclipse
  costs, need seq 1504) and `test_vtol8_land_on_small_helipad_redirects` (need seq 1598). The performance tests
  passed under the parallel load. No script errors.
- `test_airfix71` alone after the helper change: pass=6 fail=0.
- Probes and traces rerun on the final code (`.plan/s12/tmp/fix12b/p_dry.txt`, `p_pad1.txt`, `p_pad2.txt`,
  `dbg_overlord.txt`, `dbg_overlord2.txt`): the numbers above.

## Not done
- The VTOL Dropship's numbers before the fix were not measured (the probe ran only on the fixed code).
- A helicopter that landed beside its pad stays there until its next flight; it does not move onto the pad when the
  pad frees. Fixed 2026-12-08 (`small12z.md`): it now hops onto its pad once the pad is free.
- Machine Harrier and Hornet `AirNoPad` counts rose in the catalog (40 to 49, 25 to 38). The catalog counts events
  by type only, so how many of these are the new `pad_mate` landing and how many are other reasons was not measured.
