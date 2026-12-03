# G12 slice 7b to 7g: soldier depth

One match option, "Soldier depth" in skirmish setup (off by default; config key `depth`). With it off nothing is
stored and no match changes. Code: `sim/systems/depth12.gd`. Numbers: `content/g12/rules_g12_depth.json`.
Test: `tests/test_depth12.gd` (12 tests). Orders are on the Soldiers page of the orders card; a greyed-out
button's tooltip says why.

It applies to human foot soldiers, the same ones that get names in slice 7a.

## 7b Training and readiness

| Course | Cost | Time | Effect |
|---|---|---|---|
| Marksmanship | 40 | 30 s | Shoots 10% better beyond 6 tiles |
| Close quarters | 40 | 30 s | Shoots 25% better inside 3 tiles instead of 10% worse |
| Fieldcraft | 30 | 25 s | Loses readiness in combat 30% more slowly |
| Breaching | 50 | 35 s | Can blow a charge on an enemy building |

- A soldier starts a course standing within 6 tiles of a barracks. Walking away drops the course; nothing is
  refunded.
- Learning by doing: every fifth kill earns a course free. A kill inside 3 tiles counts toward Close quarters,
  any other toward Marksmanship.
- Readiness runs from 0 to 100 and starts at 80. It scales accuracy from 0.80 (at 0) to 1.05 (at 100). It falls
  0.25 a second for 10 seconds after firing or being hit, falls 0.03 a second otherwise, and rises at a bunk.

## 7c Bunks and refreshers

- A bunk is a barracks, bunker or headquarters. A soldier within 4 tiles of one who is not fighting gains 1.5
  readiness a second.
- The ceiling on readiness sinks one point every 20 seconds since the last refresher, down to 70. Forty seconds
  of unbroken rest at a bunk is a refresher and puts the ceiling back to 100.
- So rotation matters: troops kept at the front tire and stay tired; troops pulled back for a rest come back sharp.

## 7d Base security

- Each side has a threat state. Green: no enemy near. Amber: an enemy unit within 14 tiles of one of its
  buildings. Red: within 7 tiles. It steps down one state at a time after 15 quiet seconds.
- Defenders inside the outer line stand to: 8% better accuracy at amber, 15% at red.
- A finished building can be hardened once for 60 credits: a quarter more hit points.
- The state is shown in the title of the Soldiers page; an event is raised on every change.

## 7e Close quarters and breaching

- Inside 3 tiles a soldier with the Close quarters course shoots 25% better; one without it 10% worse.
- Breach: a soldier with the Breaching course or a breacher kit, within 2.5 tiles of an enemy building, blows a
  charge. The building takes 120 damage and every enemy within 3 tiles of it is pinned. One charge per order;
  the soldier can breach again after 45 seconds (27 with the kit).

## 7f Shooter and spotter teams

- Select two soldiers and press Form team: the first is the shooter, the second the spotter.
- While the spotter is within 3 tiles, the shooter is 20% better beyond 6 tiles, and each second the spotter marks
  the nearest enemy in sight within 12 tiles for 8 seconds.
- Every friendly shot at a marked enemy is 10% better. This is the mutual-support call: one team finds the
  target, everyone hits it.
- The team ends when either soldier dies.

## 7g Kits and upgrades

| Kit (one per soldier) | Cost | Effect |
|---|---|---|
| Marksman | 35 | 10% better beyond 6 tiles |
| Breacher | 45 | Can breach without the course; next charge in 27 s instead of 45 |
| Signaller | 40 | Marks the nearest enemy without a partner |

| Upgrade (whole side, needs a barracks) | Cost | Effect |
|---|---|---|
| Optics for all | 150 | Every soldier shoots 5% better |
| Body armour | 200 | Every soldier takes 10% less damage |
| Section radios | 120 | Marks last 12 seconds instead of 8 |

## Checks

| Check | State | Evidence |
|---|---|---|
| Off: no state, same hash as a match without the key | Met | `test_off_keeps_nothing` |
| A course costs, takes time, changes shooting; walking away cancels | Met | two tests |
| Readiness falls in a fight, returns at a bunk, refresher | Met | one test |
| Threat states rise and step down; defenders stand to | Met | one test |
| Hardening, breach, team and marks, kits and upgrades, learning by doing | Met | five tests |
| Save and load keep it, and both copies run on identically | Met | one test |
| Soldiers page builds, greys out with a reason, issues the order | Met | one test, headless |
| Owner look at the page and the numbers in a match | **Open** | |

## Not done

- The enemy commander does not use any of this: it does not train, issue kits, form teams, breach or harden.
- No marker is drawn over a marked enemy, and no course or kit badge on the soldier. The inspector lists them.
- Soldiers on a course are not held in place or kept out of a fight; firing does not cancel the course.
- Vehicle upgrades and vehicle crews are not covered.
- The numbers are first values. They have not been balanced in play.
