# G12 balance pass (bal12)

Every G12 number was a first value. This pass measured each G12 match option with computer-against-computer matches,
compared the new catalog units' costs with existing units, and changed the numbers that stood out. Only content
numbers changed; no code, no test.

## Files changed
- `content/g12/rules_g12_ops.json`: mission work times, sabotage down time, recon reach.
- `content/g12/rules_g12_land.json`: `farm_yield` only (timber and foraging numbers untouched).
- `content/g12/defs_g12_catalog.json`: Eclipse and Dreadwing costs; and (bal12b) `"ammo_max": 0` removed from the
  Mauler and the Panthera, which stopped both from ever striking.

Copies of the three files as they were before: `.plan/s12/tmp/bal12/orig/`.

## How it was measured
- Harness: `.plan/s12/tmp/bal12/bal.gd` (from `ai12d/runs_c.gd`), many matches per Godot process, one JSON line per
  match; driver `run.sh`; tables `flags.mjs`, `tab.mjs`, `run2.mjs`. Outputs: `.plan/s12/tmp/bal12/out/` (A = before,
  B = after).
- Matches: computer against computer, 1200 s, seeds 1-3, maps `river_crossing_s` and `proc_city_m` (town), pairs
  Human A v Human B, Human A v Machine, Human B v Shadow Coalition: 18 matches per option. No match ended before
  1200 s, so the result is the **share**: side 0's surviving value (units and buildings at cost) over both sides'.
- Recorded per side: kills and losses, kills by the unit type that fired the killing shot, income by ledger cause,
  units built, every G12 event (courses, kits, upgrades, hardening, missions and their result, farms, doctrine).
- Options in the matrix: `tactical_ai`, `depth`, `ops`, `doctrine` (computer picks), `env` (storm season with day and
  night), `land` with `tactical_ai` (the computer only farms when `tactical_ai` is on), and all of them together
  (with supply high, careers, languages and ecology as well).
- Doctrine alone: each of the five doctrines given to side 0, side 1 none, river map, 3 pairs, 3 seeds.

### Options that do not change computer play
In the triage match (Human A v Human B, seed 1, river) `careers`, `languages`, `ecology`, `supply: high` and `land`
without `tactical_ai` gave exactly the options-off kills (88/25 and 39/138), losses and end values; only the state hash
differed. The computer never reaches the normal supply cap in 1200 s (end pop about 25), never farms without
`tactical_ai`, and names, crews, languages and wildlife do not touch combat. They were not measured further.

## Noise
Spread of one options-off match's share (3 seeds x 2 maps): Human A v Human B 0.069, Human A v Machine 0.137,
Human B v Shadow Coalition 0.036. An option is flagged when its mean share moves by more than twice the two-sample
standard error from that spread ("x noise" below). Human B v Shadow Coalition is lopsided with options off (0.95):
the Shadow Coalition computer collapses in every match. That is not a G12 number and was left alone.

## Results per option
Share of side 0 by pair (change from options off / standard error), kills/losses of both sides over the 18 matches,
largest change in units of noise.

| option | HA v HB | HA v Machine | HB v Shadow | kills/losses | largest x noise |
|---|---|---|---|---|---|
| options off | 0.53 | 0.48 | 0.95 | 1149/1415 | - |
| tactical_ai | 0.47 (-0.06/0.04) | 0.54 (+0.05/0.08) | 0.95 (+0.00/0.02) | 1069/1321 | 1.6 |
| depth | 0.48 (-0.05/0.04) | 0.49 (+0.01/0.08) | 0.91 (-0.04/0.02) | 1091/1280 | 2.0 |
| doctrine (computer picks) | 0.48 (-0.05/0.04) | 0.53 (+0.04/0.08) | 0.94 (-0.00/0.02) | 951/1197 | 1.1 |
| env (storm, day and night) | 0.49 (-0.04/0.04) | 0.47 (-0.01/0.08) | 0.95 (+0.01/0.02) | 1179/1432 | 1.0 |
| ops, before | 0.51 (-0.02/0.04) | 0.53 (+0.04/0.08) | 0.95 (+0.00/0.02) | 1162/1457 | 0.6 |
| ops, after | 0.51 (-0.02/0.04) | 0.53 (+0.04/0.08) | 0.93 (-0.01/0.02) | 1150/1441 | 0.6 |
| land + tactical_ai, before | 0.52 (-0.01/0.04) | 0.51 (+0.03/0.08) | 0.95 (+0.00/0.02) | 1308/1597 | 0.4 |
| land + tactical_ai, after | 0.52 (-0.00/0.04) | 0.50 (+0.01/0.08) | 0.95 (+0.00/0.02) | 1117/1414 | 0.1 |
| all, before | 0.58 (+0.05/0.04) | 0.54 (+0.06/0.08) | 0.94 (-0.01/0.02) | 1168/1440 | 1.2 |
| all, after | 0.51 (-0.02/0.04) | 0.53 (+0.04/0.08) | 0.95 (+0.01/0.02) | 1154/1406 | 0.6 |

No option moves a pair's result by much more than the seed noise, before or after. The largest is soldier depth on
Human B v Shadow Coalition (exactly 2.0, and Shadow still loses at 0.91).

Doctrine alone (side 0 has it, side 1 has none, river map, n = 3 per pair): largest change 0.9 x noise (manoeuvre);
side 0 kill/loss ratio 1.03 (firepower) to 1.20 (infantry) against 1.14 with no doctrine. No doctrine decides a match.
Computer picks over 18 matches: every faction used each of its three listed doctrines.

### Use counts and money
Per side-match (36 side-matches per option) unless a total is given.

| option | what the computer did |
|---|---|
| depth | courses learned 4.2, kits 4.2, side upgrades 0.8, buildings hardened 1.1. Totals: marksmanship 80, close quarters 34, fieldcraft 33, breaching 5 (courses and learning by doing); kits breacher 58, signaller 50, marksman 42; upgrades optics 11, armour 9, radios 9 |
| all | before: kits 5.1, courses 3.1, upgrades 1.1, hardened 1.4. After: 4.5, 3.3, 0.9, 1.6 |
| ops, before | 42 missions, 13 succeeded (raid 3 of 5, recon 5 of 14, sabotage 5 of 23) |
| ops, after | 36 missions, 13 succeeded (raid 4 of 4, recon 4 of 10, sabotage 5 of 22) |
| all, missions | before 38, 4 succeeded; after 36, 5 succeeded |
| land + tactical_ai, before | 12 farmsteads (all Human A), founded at about 48 s; 2536 credits per farm over the next 1152 s; paid back its 200 credits in 83-99 s; crops 10.5% of all credits earned |
| land + tactical_ai, after | 12 farmsteads; 1028 credits per farm; paid back in 220-233 s; crops 4.5% of all credits |

Income with options off, per side-match: HQ stipend 7200, salvage deliveries 6112, ore deliveries 3888, refinery ammo
828, refinery fuel 725, market ore 651. End credits, mean per side: 1029 options off, 970 to 1194 in every option; the
largest pile (7770 options off, 7810 depth) is the stage bank in `ai_stage.gd`, the same with options off.

Runaway check: the unit type with the most kills in a side-match makes a median 32-40% of that side's kills in every
option, the same as options off. Highest single side-match: 72% with options off (Human A wall tower), 93% with all
options after (Human A riflemen, one match). No G12 unit or option makes one unit type dominate.

## Numbers changed
| file | number | old -> new | why |
|---|---|---|---|
| rules_g12_land.json | farm_yield | 30.0 -> 12.0 | A farmstead paid back its 200 credits in 83-99 s and returned 12.7 times its cost in 19 minutes; a player who farms every depot would get about 130 credits a minute per depot. At 12 it pays back in 220-233 s and returns about 5 times its cost. Match results did not move either way. |
| rules_g12_ops.json | raid.work_secs | 6 -> 4 | Parties that reach the target die while they work. |
| rules_g12_ops.json | sabotage.work_secs | 8 -> 5 | Same. |
| rules_g12_ops.json | sabotage.down_secs | 90 -> 120 | A success is rare and costs a party at risk; a longer stop makes it worth the risk. |
| rules_g12_ops.json | recon.reach | 3.0 -> 7.0 | A reconnaissance party had to walk within 3 tiles of the point; now it watches from 7 (the marked area is still 10 tiles round the point). |
| rules_g12_ops.json | recon.work_secs | 8 -> 4 | Shorter time exposed. |
| defs_g12_catalog.json | m_eclipse cost | 340/120/50 -> 280/100/40 | See the catalog section. |
| defs_g12_catalog.json | m_dreadwing cost | 1400/420/320 -> 1800/540/420 | See the catalog section. |
| defs_g12_catalog.json | m_mauler, a_panthera ammo_max | 0 -> removed (bal12b) | With 0 the unit is always out of ammo and never strikes. A bug, not a balance number. See "Gaps closed", part 2. |

The mission changes moved success with `ops` from 31% to 36% and with all options from 11% to 14%, without moving the
share. Small, the right way, nothing else worse, so kept. Most parties are lost on the way in, which numbers cannot
fix (below).

## Catalog units
(econ12 later put the catalog units in the computer's build list, tactical_ai on only: see [econ12.md](econ12.md).)
At the time of this lane the computer never built a catalog unit: in all 243 matches every side stays at stage 8 and the computer's build lists
do not name catalog units. So the catalog was checked without matches, in two ways.

**Cost per unit of firepower and toughness** (`.plan/s12/tmp/bal12/cat.mjs`, data `units.json`): value =
square root of (damage x accuracy / seconds between shots x HP) per 100 credits of total cost (credits + salvage + ore),
against existing units of the same role and faction, and the unit each was based on.

| unit | value | compared with | ratio |
|---|---|---|---|
| Stinger | 15.9 | Combat Drone 16.4 | 0.97 |
| **Eclipse** | 11.0 | Combat Drone 16.4, Stinger 15.9 | **0.67** |
| Hornet, Harrier | 7.9, 8.1 | Interceptor Swarm 7.1, Attack Helicopter 7.9 | 1.11, 1.14 |
| Raptor | 6.1 | Interceptor Swarm 7.1, Interceptor 6.2 | 0.86 |
| Jackal | 19.8 | Scout Crawler 19.7, Tracked Platform 21.3 | 1.0 |
| Juggernaut, Arachnid, Goliath | 12.0, 12.5, 11.0 | Heavy Walker 14.3, Hover Tank 13.5, Colossus 11.0 | 0.84, 0.88, 0.77 |
| Rover | 14.0 | Tracked Platform 21.3, Hover Tank 13.5 | 0.66 |
| Enforcer | 18.5 | Rifle Suit 19.1 | 0.97 |
| Overlord | 6.0 | VTOL Dropship 6.6, Attack Helicopter 7.9 | 0.90 |
| Falcon, Stormwing | 5.9, 6.2 | Interceptor 6.2 | 0.96, 1.0 |
| Rampart | 23.7 | Robotic UGV 23.3 | 1.02 |
| Vanguard | 17.1 | Rifle Suit 19.1 | 0.90 |
| **Dreadwing** | same bomb as the Stealth Strike Drone (300 damage, 1.5 splash), 3 drops instead of 2, 2140 against 2000 | | **1.40** bomb damage per credit |

Mauler and Panthera (close combat), Phantom and Watcher (unarmed scouts), Salvor (3 times the load for 3.5 times the
cost), Packhorse (twice the ammo for 2.25 times the cost) and Lifeline (flies, 6 wounded) have no armed peer of their
kind; their costs look in line with what they carry and were left.

**Equal-cost fights** (`.plan/s12/tmp/bal12/duel.gd`, results `duel1.txt`): each unit bought with the same budget as a
group of reference units, on open grass, both groups attack-moving, 2 seeds. Used only where it agrees with the cost
table:
- Eclipse against riflemen: kept 59% of its value; Stinger 87%, Outrider 77%. Agrees with 0.67.
- Rover beat Main Battle Tanks at equal cost in both seeds; Tracked Platform and Hover Tank lost. So the Rover's 0.66
  on paper does not show in a fight, and it was **not changed**.
- Juggernaut, Arachnid and Goliath lost to Main Battle Tanks at equal cost while the Heavy Walker won both. The
  Juggernaut pair died in 9 s without a kill, which the weapon numbers do not explain (1900 HP each against four
  tanks of 110 damage every 3 s). Not changed: the cost table puts them within 25% of their peers, and the fight
  result needs looking into before a number is moved on it.
- Air to air: Raptor, Falcon, Stormwing and Interceptor did the same against attack helicopters (damaged, none killed
  in 150 s). Overlord and VTOL Dropship did no damage to tanks in 150 s with an attack-move order; not explained.

Changed: **Eclipse** 510 -> 420 total (value 0.82 of the Combat Drone, with range 7 against 5 and fire in any
direction). **Dreadwing** 2140 -> 2760 total (bomb damage per credit 1.09 times the Stealth Strike Drone's, with more
HP and less speed).

## Flagged and not changed
- **Missions are mostly lost on the way in.** Human A lost 22 of its 24 missions before the change and reached the
  work phase twice. Machine and Shadow Coalition sides never send a mission. Party sizes and routes are code
  (`sim/ai/ops_ai12.gd`): posted `need code.ops_ai12.party`. bal12b tried larger parties and gave up the try
  ("Gaps closed", part 4).
- **Only Human A can farm.** `land12.gd` accepts a building whose id contains "depot"; Human B's, the Shadow
  Coalition's and the Machine's supply buildings never qualify. Code and an owner decision (land is being redesigned):
  posted `need code.land12.depot_words`.
- Soldier depth on Human B v Shadow Coalition: 2.0 x noise, the edge of the flag line, and the lopsided pair still
  ends 0.91. Left.
- Doctrine factors, env numbers, depth costs, tactical numbers, supply, forge and xeno match blocks, town house
  numbers: nothing measured moved past the noise line and every feature with a choice was used, so they stay at their
  first values.
- The catalog heavies and the Overlord: explained in "Gaps closed", part 1; no number changed.

## Tests that pin a first value (posted as needs, not edited)
- `tests/test_land12.gd` lines 138-139: `4 * 24` and `"24 credits"` become `4 * 10` and `"10 credits"` (yield 12 at
  fertility 0.8 rounds to 10 a harvest). Need `test.land12.farm_yield`.
- `tests/test_catalog12.gd` line 21 `m_dreadwing` 1400, 420, 320 -> 1800, 540, 420; line 25 `m_eclipse` 340, 120, 50
  -> 280, 100, 40. The approved table in `docs/g12/CATALOG_STATS_DRAFT.md` (rows M-04, M-17) needs the same. Need
  `test.catalog12.costs`.

## Checks
- Options-off hashes, after all changes (`ai12d/runs_c.gd --cfgs=base --seeds=1,2,3 --ticks=14000`):
  `6ee9c0407535` `9e73727e09b4` `6520b431c8fe`; `--seeds=4,5 --fa=human_b --fb=machine`: `9dfd6f4aef29`
  `08f5ed47fe37`. All five as before (`.plan/s12/tmp/bal12/h_123.txt`, `h_45.txt`).
- Tests: `bash tests/run.sh --only=test_land12,test_ops12,test_doctrine12,test_tactical12,test_depth12,test_depth12_close,test_supply12,test_catalog12,test_env12,test_houses12,test_forge_match12,test_eco_match12,test_ai12_ops,test_ai12_strike,test_ai12_depth,test_det7`
  gives `RESULT pass=100 fail=2 files=16`. The two failures are the pinned values above
  (`test_catalog12::test_every_unit_matches_the_approved_table`, `test_land12::test_farmstead`); they pass once the
  needs are applied. No test names a changed file directly. Output: `.plan/s12/tmp/bal12/t_all.txt`.

## Gaps closed by bal12b and bal12c
A second pass on the gaps above: lane bal12b (parts 1, 4 and the melee fix), then lane bal12c after bal12b's
connection dropped (the catalog rerun, the air-only finding and the checks in parts 2, 3 and 5).
- bal12b's tools and outputs, `.plan/s12/tmp/bal12b/`: `duelx.gd` (bal12's equal-cost fight with a log of every shot
  and damage event); `melee.gd`; `cat_match.gd` + `catrun.sh` + `cattab.mjs` (catalog units in real matches);
  `opsb.gd` + `opsrun.sh` + `opstab.mjs` (bal12's harness plus a log of every mission and of where and by what each
  party member died); results in `out/` and the `*.txt` files.
- bal12c's, `.plan/s12/tmp/bal12c/`: `cat_match.gd` (bal12b's tool plus a tally of air-only weapon damage by target
  kind, and a landing log for one unit with `--dbg=<unit>`), `catrun.sh`, `cattab.mjs`, `aironly.mjs` (who carries
  an air-only weapon), `hash.sh`; results in `out/` (C2, C3), `C2_table.txt`, `dbg_*.txt`, `h_*.txt`, `t_all.txt`.

### 1. The equal-cost fights, explained
All of them come from the round model (`content/g7/rules_g8_rounds.json`, G7 LETHAL8) and the weapon classes, not
from a fault in G12 code (`duelx1.txt`, `duelx_whatif.txt`).
- **Juggernaut (2 against 4 Main Battle Tanks, both dead in 9.5 s, no kill).** It does fire: first shot 0.1 s after the
  tanks come in range, 4 shots, 2 hits of 351 on the same tank (702 of its 1000 HP). A tank round that goes through
  armour takes 45% of the target's design HP, whatever that HP is: 855 a hit on a 1900-HP Juggernaut, so it dies to 3
  hits, the same as a 1000-HP tank. The four tanks landed 6 hits in about 6 s of fighting (the first 3.4 s is driving).
- **Goliath and Arachnid** are the same: 990 a hit on the 2200-HP Goliath, 675 on the 1500-HP Arachnid, 3 hits each.
  Against tank guns their extra HP buys nothing, so a unit at 1.6 to 2.3 times a tank's price fights like one tank.
- **Heavy Walker wins** because it costs what a tank costs (1060 against 1050), so the fight is 4 against 4; its rail
  round always goes through (450 a hit, 3 hits a tank), with accuracy 0.85 against 0.8.
- The Juggernaut and Goliath cannons are not in the round table, so they fire the default for their class, the HEAT
  rocket (500 mm against 450 mm: partly through, 351 a hit on a tank). A what-if with the rail round changed nothing:
  still 3 hits to kill a tank.
- What-if (in one process, nothing saved): each heavy given its own armour class with the kill share scaled to a
  1000-HP tank, so HP counts. They then lasted 15 to 35 s and killed 1 or 2 tanks, but still lost every fight: one gun
  each against twice as many guns.
- Two of my Goliath fights ran to 150 s: the Goliath (range 10) hits tanks that cannot see it (sight 9), killed two,
  then walked on past the rest to its attack-move point. That is the test setup, not the unit.
- **Fix it would need (owner decision, not made):** an armour class per catalog heavy in `rules_g8_rounds.json`
  `class_by_def` (as the Colossus has `superheavy` and the APCs `cn_apc`), and then a lower cost or more firepower
  (the draft's open question 4, second weapons). It is a G7 file and the old Hover Tank has the same problem (3 lost
  to 4 tanks), so nothing was changed.
- **Overlord (no damage to tanks).** It fires and hits (70 to 80%), but its howitzer is artillery class, which fires
  HE fragments (12 mm): against 450 mm of tank armour a hit does 8 (13 from behind). Tanks have no anti-air gun, so
  neither side can hurt the other. It carries 24 rounds, 96 s of fire, then nothing until it rearms. Against
  riflemen it does 135 a hit and killed 34 to 36 of 80 in 150 s. It is the anti-infantry and anti-building gunship the
  approved table describes ("circles and shells ground targets"). Its splash 1.6 does nothing: the sim splashes only
  indirect fire (`combat.gd` `_fire`), so every direct-fire weapon with a splash number hits one target (Juggernaut
  0.8, Goliath 1.0, Harrier 0.8, the old Colossus cannon 1.2). Making it real needs `"indirect": true` on the howitzer
  (changes how it aims) or a direct-fire splash rule in `combat.gd`; neither was done.
- **VTOL Dropship** is a transport (10 slots) whose gun is an anti-air autocannon: a 30 mm round stops on tank
  armour, 1 to 2 a hit. By design; an old unit.

### 2. Catalog units in real matches
The computer never builds a catalog unit, so `cat_match.gd` gives each side its catalog units in a normal
computer-against-computer match: at 120 s each catalog item is finished twice at its own building (the normal
production path, so aircraft get a home and units their rally point), and the idle ones get an attack-move on the
enemy base every 60 s, as a player would order. 8 matches of 1200 s: Human A v Machine, base options and all options,
river and town maps, each faction on each side. The match `base machine v human_a, seed 2, river` ended at 602 s,
a Machine win; the others ran the full time.

First run (bal12b, `out/C_*`): no script errors, every unit moved and took damage. Two faults:
- **Mauler and Panthera never struck.** Both had `"ammo_max": 0`, so the ammo check always said "no ammo". The old
  Assimilator, with the same claw and no `ammo_max`, strikes. bal12b removed the two `ammo_max` entries in
  `defs_g12_catalog.json`. In a fight at equal cost the Panthera then killed 13 of 17 riflemen
  (`duelx_melee_after.txt`).
- **The Overlord landed on open ground** (467 `AirNoPad` events): the tool had built no VTOL pad, which the Overlord
  needs. A harness gap, not a game fault; `cat_match.gd` now places a VTOL pad for Human A.

Rerun with both changes (bal12c, `.plan/s12/tmp/bal12c/out/C2_*`, table `C2_table.txt`): 8 matches, no script
errors. A second run of the same 8 matches (`C3`, the tool with an air-only tally added) gave the same unit table,
so the runs repeat exactly. Over 16 of each unit (32 Stingers, which come in pairs):
- **Moved:** every unit, 16 of 16.
- **Fired:** every armed unit. The unarmed ones (Phantom, Watcher, Salvor, Packhorse, Lifeline, Paladin) did not, as
  designed. The Dreadwing drops bombs instead of firing: 36 strikes, 10800 damage. The Mauler now strikes: 16 of 16
  hit, 909 damage, which can only be on infantry (melee does nothing to armour, see below).
- **Took damage:** every unit type. Only 6 of the 16 Salvors, which gather near their base.
- **Died:** every unit type except the Salvor (0 of 16 died; 922 damage taken in all). It was not killed in these
  matches, so its death was not seen.
- **Overlord on its pad:** it landed 1277 times, was serviced 352 times and waited beside a taken pad 102 times.
  `AirNoPad` fell from 467 to 38, all in two matches (33 and 5). In the one traced (33), every `AirNoPad` came after
  one of its pads was destroyed (`AirPadLost`) while the VTOL pad still stood; why the standing pad was not picked
  then was not traced.

Found in the rerun, not fixed:
- **The Panthera hurts nothing the Machine owns.** It strikes (16 of 16 hit) but does 0 damage: melee uses the old
  damage table (`content/g5/units_g5.json`, `melee`: infantry 1.0, light, heavy, building and fortification 0), and
  the Machine has no unit with infantry armour (49 light, 18 heavy, 5 medium). Against Human B, which has 44
  infantry-armour units, it works. A design choice for the owner: let the pounce hurt light armour, or accept that
  it is a unit against soldiers only. Not changed. Log: `.plan/s12/tmp/bal12c/dbg_panthera.txt`.
- **An Overlord with no ammo lifts off and lands again every 2 ticks.** On its pad with 0 ammo, it is given a target
  it cannot shoot; the chase makes it move, the flight code lifts any landed VTOL that moves, and it lands again at
  once. 559 landings in one match and 568 in another, against 3 to 57 in the others. In the first match the loop
  ran from 222 s; the Overlord was rearmed 116 s later. Code (`sim/systems/air.gd` `_tick_one`, or the combat
  chase): posted `need code.air.landed_no_ammo`. The old VTOL Dropship uses the same code and probably does the same;
  not checked. Log: `.plan/s12/tmp/bal12c/dbg_overlord.txt`, `dbg_overlord2.txt`.

### 3. Air-to-air missiles hit ground units
Weapons marked `air_only` should only hit aircraft. The rule is written in `Air.can_target` (`sim/systems/air.gd`),
but combat (`sim/systems/combat.gd` `_g5_ok`) asks that rule only when the target is an aircraft, and the combat
weapon record has no `air_only` field. So these weapons also fire at ground units and buildings. Old code (G5).

Weapons with `air_only`, and who carries them: `aam_missile` (Interceptor, Falcon, Stormwing), `g12_raptor_aam`
(Raptor), `swarm_aa` (Interceptor Swarm), `g6_sam` (SAM Site), `g6_ciws_laser` (Laser CIWS), `g6_flak_twin` (Flak
Battery, AA Barge, the Armored Train's second gun), `g6_net` (Net Launcher Post), `g6_pulse_aa` (Pulse Spire Mk II),
`g6_manpads` (MANPADS Team), `g6_exo_aa_missile` (AA Suit). List made by `.plan/s12/tmp/bal12c/aironly.mjs`.

Damage these weapons did in the 8 catalog matches (C3; only catalog units fired them, no old unit with one fired):

| unit | weapon | to aircraft in flight | to landed aircraft | to ground units | to buildings | share on the ground |
|---|---|---|---|---|---|---|
| Falcon | aam_missile | 20328 | 0 | 22743 | 5285 | 58% |
| Stormwing | aam_missile | 19824 | 84 | 26857 | 6909 | 63% |
| Raptor | g12_raptor_aam | 13664 | 931 | 6087 | 8574 | 50% |

The fix, first line of `_g5_ok`:
`if bool(s.get("air_only", false)) and not (t.kind == "unit" and bool(stats(t).is_air)): return false`.
It also needs `"air_only": bool(wd.get("air_only", false))` in the combat weapon record (beside `naval_only`), the
same test in the ground-unit shortcut of `_valid_target`, and the same rule in the native target finder
(`native/rts_core/src/find.rs`, which has no `air_only` rule), or air-only shooters sent to the script finder.
Landed aircraft stay fair targets, as `Air.can_target` says. Not done here: other lanes are running matches on
`combat.gd`. Posted `need code.combat.air_only`. Whether the fix moves the options-off hashes was not checked.

### 4. Mission parties: a try, given up
bal12b changed `sim/ai/ops_ai12.gd` to send larger parties (5 for a raid, 6 for sabotage, 3 for recon, at least 3,
4 and 2) and to mark down targets whose way in passes enemy guns the side has seen, then ran bal12's 18 `ops`
matches with a log of every mission and of where and by what each party member died (`opsb.gd`; tables
`OB_table.txt` before, `OT_table.txt` with the change).
- Before: 36 missions, 13 succeeded (36%). Human A sent 9, none succeeded, none reached the work phase; all 25 of its
  dead fell on the way in, at a median 82% of the way, to scout crawlers (11), militia (8) and walkers (3). Human B
  sent 27, 13 succeeded.
- With the change: 35 missions, 10 succeeded (29%). Human A still 0 of 9, now losing 40 soldiers on the way in
  instead of 25. Human B 10 of 26. Kills and losses over the 18 matches 1329/1595 against 1150/1441. Human A's share
  fell 0.06 against both opponents (0.51 -> 0.44 against Human B, 0.53 -> 0.47 against the Machine).
- So bigger parties only lose more soldiers: they are still caught near the target by units that move, which a
  penalty for seen guns cannot foresee. bal12b put the file back (byte-identical to
  `.plan/s12/tmp/bal12b/orig/ops_ai12.gd`, checked again by bal12c). Missions stay as bal12 left them.

### 5. Checks after the ammo_max change (bal12c)
- Options-off hashes: `6ee9c0407535` `9e73727e09b4` `6520b431c8fe` (`--seeds=1,2,3`) and `9dfd6f4aef29`
  `08f5ed47fe37` (`--seeds=4,5 --fa=human_b --fb=machine`), all five as before (`.plan/s12/tmp/bal12c/h_123.txt`,
  `h_45.txt`).
- The 16 tests above: `RESULT pass=100 fail=2 files=16`, the same two failures as before (the pinned Dreadwing and
  Eclipse costs, the pinned farm yield), no script errors (`.plan/s12/tmp/bal12c/t_all.txt`). No test names the
  Mauler's or the Panthera's ammo.

## Not done
- Mission parties and the depot rule need code (needs posted); the number changes only nudged missions, and the
  larger-party try made them worse (part 4).
- Air-to-air missiles still hit ground units, and an Overlord with no ammo still lifts and lands in a loop: both
  code, needs posted (`code.combat.air_only`, `code.air.landed_no_ammo`).
- Catalog heavies (Juggernaut, Arachnid, Goliath) get nothing from their extra HP against tank rounds, and the
  Overlord's splash does nothing: an armour class per heavy in `rules_g8_rounds.json` and a direct-fire splash rule
  are owner decisions (part 1). The Panthera cannot hurt the Machine (part 2): owner decision.
- The two pinned test values (`test.land12.farm_yield`, `test.catalog12.costs`) wait on the owner.
- The Salvor was never killed in a match, and the old units with air-only weapons never fired one in these matches,
  so neither was seen.
- Maps: two (river and town). Seeds: 3 per pair and map, so a change smaller than about 0.08 share on Human A v
  Human B, or 0.16 on Human A v Machine, cannot be told from noise.
- No player-side play: a human who builds many farmsteads, sends missions by hand or uses catalog units was not
  measured.
