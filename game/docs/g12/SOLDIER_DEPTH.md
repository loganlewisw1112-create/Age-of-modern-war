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

| Vehicle upgrade (whole side, needs a vehicle factory) | Cost | Effect |
|---|---|---|
| Add-on armour | 250 | Every ground vehicle takes 15% less damage |
| Smoke dischargers | 150 | A vehicle that is hit fires a smoke screen: shots at it are 40% worse for 8 s; reloads in 45 s |
| Thermal sights | 200 | Every ground vehicle shoots 10% better |

A vehicle factory is any finished building of the side that builds ground vehicles (motor pool, heavy plant,
underground factory). Ground vehicles are the human ones that move as a vehicle, hovercraft or amphibian.
Numbers: `content/g12/rules_g12_depth_close.json`.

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

- The computer player's use of soldier depth belongs to lane ai12 and is written up in `docs/g12/close12/ai12.md`.
- Smoke dischargers lower the hit chance; they do not lay a smoke cloud that blocks sight.
- The numbers are first values. They have not been balanced in play.

## Close-out (2026-12-06)

What changed, all behind the existing switches ("Soldier depth" for 1 to 3, "Named soldiers" for 4 and 5):

1. **Marks and badges** (`presentation/view/depth12_overlay.gd`, added to the match view after the other world
   overlays). A red bracket sits round every enemy your side has marked (shooter and spotter teams, signallers),
   with a pointer above its health bar; it blinks in its last 2 seconds.
   Your own soldiers carry small badges beside the head: blue for each finished course (MK marksmanship,
   CQ close quarters, FC fieldcraft, BR breaching), amber for the kit (SC scope, CH charges, RD radio), a green
   bar while on a course, and a red "course dropped: <reason>" note for 6 seconds. Nothing is drawn at far zoom
   or with depth off. Display only; it reads the world between sim steps.
2. **Courses hold soldiers** (`sim/systems/depth12.gd`). A soldier who starts a course stops where he is and
   gets the order "course12": no automatic fire, no chase, only return fire when hit. The course is dropped,
   and the reason kept for 30 seconds in the inspector ("Course dropped: Close quarters (fired his weapon)") and
   on the `TrainingCancelled` event, when he fires, walks more than 6 tiles off the barracks, loses the barracks,
   or is given an order on his own ("ordered away"). An order to a group leaves soldiers on a course out and
   goes to the rest. A finished course lifts the hold.
3. **Vehicle upgrades**: the table under 7g. Bought from the Soldiers page with the same order as the soldier
   upgrades; the inspector of a vehicle lists what it carries and shows a smoke screen while it is up.
4. **Vehicle crews** (`sim/systems/soldiers12.gd`). Each crewed human vehicle has named seats, chosen from the
   match seed and the vehicle's id like soldier names, so they never change and cost nothing to store:
   commander, gunner, driver (unarmed: commander, driver) for ground vehicles; pilot and gunner (unarmed: pilot,
   co-pilot) for helicopters; pilot for jets; captain or skipper, helmsman, gunner for ships and boats. The first
   seat is two ranks above the vehicle's rank, the second one above; pilots and captains take officer titles
   (Lt, Capt, Maj). Drones, robots, sentries and machines have no crew. The inspector leads with the commander
   and the kills, then the rest of the crew. Kills count to the vehicle. A crew with 3 kills or a veteran
   vehicle that is destroyed goes on the fallen roll as "Sgt A. Hale and crew (Main Battle Tank)", with every
   seat listed. The after-action report gets a CREWS section.
5. **Roll of honour** (`presentation/menu/roll12_screen.gd`, button on the end screen). Three plain lists:
   soldiers (anyone with a kill, a finished course or veteran rank: rank, kills, courses, kit), crews with kills
   (vehicle, rank, kills, every seat), and the fallen, newest first (rank, kills, match time, crew). Back or Esc
   closes it. Shown only when named soldiers were on.

Checks:

| Check | State | Evidence |
|---|---|---|
| Options off hash exactly as before | Met | same seed before and after the change, see below |
| On a course: held, no fire of his own, stays in place; a soldier beside him does fire | Met | `test_depth12_close` |
| Firing drops the course, reason in the inspector and the event | Met | same file |
| Group order leaves him out; an order to him alone ends the course | Met | same file, twice: `on_command` called directly, and orders sent through a live match's order queue (he stays put while the other soldier walks off; the lone order drops the course as "ordered away" and he walks) |
| Vehicle upgrades: need a factory, armour, thermals, smoke and its reload | Met | same file |
| Crews: seats, stable names, officers for pilots, no crew on drones/robots/machines, off when the switch is off | Met | same file |
| Crew kills, a notable crew on the fallen roll | Met | same file |
| Save and load keep crew kills, vehicle upgrades, smoke screens, course start and the hold; both copies run on alike | Met | same file |
| Soldiers page sells the vehicle upgrades, greyed out with the reason | Met | same file |
| Roll of honour screen lists the living, crews and the fallen | Met | same file |
| Overlay: one marker over the marked enemy, badges and course bar, nothing at far zoom or with depth off | Met | same file, overlay built directly |
| Owner look at the overlay, page and roll screen in a match | **Open** | screenshots below |

Hashes (options off, `.plan/s12/tmp/depth12/hash_off.gd` and `hash_fight.gd`, 20 ticks a second). Before is the
code before this close-out; after was run again at 10:56Z with both hooks in (the overlay in the match view and
`Depth12.on_command` in the order queue). Before = after on all three:

| Run | Before | After |
|---|---|---|
| default match, seed 12345, 2400 ticks | `54f67a6bef57c258b3d4b50c60a79daf5e84e710e86e1e91501c6f386c12d11e` | `54f67a6bef57c258b3d4b50c60a79daf5e84e710e86e1e91501c6f386c12d11e` |
| default match, seed 777, 2400 ticks | `9ed1b2fc4c9032d05646fb599545230bfab0e42f1bc3b5c589af5469be43cd1e` | `9ed1b2fc4c9032d05646fb599545230bfab0e42f1bc3b5c589af5469be43cd1e` |
| soldiers and tanks fighting, seed 4242, 1600 ticks | `21c16ecb0488c6cec8af663a55220ac9577641c1a8f69e74e496c6d3ac7de738` | `21c16ecb0488c6cec8af663a55220ac9577641c1a8f69e74e496c6d3ac7de738` |

Screenshots (windowed, from a real match with both switches on, made by `.plan/s12/tmp/depth12/make_save.gd`):
`.plan/s12/tmp/depth12/roll_screen.png` (roll of honour over the end screen) and
`.plan/s12/tmp/depth12/soldiers_page.png` (Soldiers page with the three vehicle upgrades; thermal sights greyed
out because that side already bought them). Debug flags: `--debug-roll12` (end screen opens the roll),
`--debug-depth12-page` with `--debug-select=engineers` (selects trained soldiers, opens the page).

Overlay screenshot: `.plan/s12/tmp/depth12/overlay3.png` (1600 x 900, normal zoom, the four trained soldiers
selected). It shows the red bracket round an enemy truck marked by the signaller, with the pointer above its
health bar, and the badges over the trained soldiers: CQ FC RD, BR CH, MK SC, and the green course bar with MK
over the soldier on a course. Made from `.plan/s12/tmp/depth12/shot2.sav` (`make_save2.gd`: the same match as
above, but the two enemies by the base are unarmed trucks, so they are still alive and marked when the shot is
taken; with riflemen they were shot dead before it). Command:
`"$G" --path . -- "--load=$W/.plan/s12/tmp/depth12/shot2.sav" --debug-select=engineers --debug-depth12-page "--autoshot=$W/.plan/s12/tmp/depth12/overlay3.png" --autoshot-delay=6`.
After the first look the marker was too small and too pale and sat on the health bar, so it was redrawn round the
body in a stronger red, and the badges were made a little larger (13 px high, 10 px text).

Tests (2026-12-06, `bash tests/run.sh --only=...`, both hooks in):

- `test_depth12_close` alone, with the new overlay: `RESULT pass=12 fail=0 files=1` (11:03Z).
- The 14 files (test_depth12, test_soldiers12, test_aar12, test_doctrine12, test_det7, test_ui3, test_depth12_close,
  test_ai12_depth, test_cine7, test_cnmission8, test_ops12, test_real61, test_scenario_ui12, test_squad7), started
  11:11Z: `RESULT pass=113 fail=0 files=14 time_ms=712854`, `TESTS OK`.
- The run before it (10:56Z) had one failure, `test_ai12_depth::test_courses_kits_upgrades_and_teams` ("and
  finish them (0)"): the computer player gave each soldier a hold order right after his course order, and with
  the order hook in, an order to him alone ends the course ("ordered away"), so every course ended the tick it
  began. Lane ai12d removed that hold order from `sim/ai/depth_ai12.gd` at 11:09Z; the run above includes it.

Not done:

- No owner look yet at the overlay, the Soldiers page or the roll screen in a played match.
- The marker pointer and the game's own pinned or suppressed sign share the space above an enemy's health bar;
  over a pinned, marked enemy they can overlap. Not seen in a shot.
- Smoke dischargers lower the hit chance only; no smoke cloud blocks sight.
- All numbers are first values, not balanced in play.
