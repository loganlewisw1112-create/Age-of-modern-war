# ANIM12: g12_catalog (26 units)

Generator: `tools/art/g12_catalog.gd` (`_anim12`, `_draw12`). Models: `tools/art/g12_catalog_models.gd`.

## How the frames are made

- Each new frame is a fresh render of the design model with its parts in new positions. Whole-sprite tilts and
  shifts are not used. The pose reaches the model through the static `CM.A` (`set`, `t`, `n`, `amp`, `fx`).
  When `CM.A` is empty, every model draws exactly what it drew before. The `idle` column is bit-identical, and the
  function signatures other lanes call are unchanged. Two helpers gained an optional argument that defaults to the
  old picture: `_twheel(..., a0)` and `_prop(..., a)`.
- Moving parts hang off child poses (`_pv`: turn about a pivot, then shift). Legs use two-bone IK (`_leg`), and the
  plates and drives fixed to a limb follow it through `_seg`. Feet follow `_step`: planted and sliding back under the
  body for the duty fraction of the cycle, then lifted and swung forward.
- The frames are appended after every column `G7Anim.apply` adds, mask included, and `G7Anim.remeasure` runs after.
  The `anim61` keys written are `idle12`, `move12`, `fire12`, `reload12`, `turn_l12` / `turn_r12` (ground units),
  and `move12_tile`. Unarmed units set `anim12_unarmed`.
- The frame counts are the contract budget for the cell width. Up to 70 px: 4/8/4/3. 71 to 135 px: 3/6/3/3.
  Over 135 px: 3/4/3/2. `a_overlord` (230 px) uses the over-135 budget.
- A frame that would leave its cell is redrawn. Flash, smoke and plume shrink first (`fx`), and only then the
  movement (`amp`); the generator logs each case. `_self_check` prints the checker's own difference measure per
  frame (`ANIM12_WEAK` when a frame is under its limit).
- Machine units keep their cyan light lines and red-orange eyes in every frame. Lights move with the parts they sit
  on and are never removed.

## What the motion is modelled on

| Mechanism | Source / rule used |
|---|---|
| Quadruped walk (Mauler, Panthera) | Lateral-sequence walk: footfalls go left hind, left fore, right hind, right fore, a quarter cycle apart. The duty factor for a mammal walk is about 0.65 (Mauler uses 0.7 as a heavy machine). See [Wikipedia: Gait](https://en.wikipedia.org/wiki/Gait), [Frontiers in Zoology 2019](https://frontiersinzoology.biomedcentral.com/track/pdf/10.1186/s12983-019-0299-8) and [RVC repository](https://rvc-repository.worktribe.com/OutputFile/1387282). |
| Hexapod (Arachnid) | Alternating tripod: front and rear legs of one side step with the middle leg of the other side, the two tripods half a cycle apart, duty factor about 0.5 (0.55 used here). See [Hiwonder: tripod gait](https://www.hackster.io/HiwonderRobot/tripod-gait-for-hexapod-robots-biology-to-inverse-kinematic-1d94b0) and [Ting, Blickhan & Full 1994](https://scholarblogs.emory.edu/neuromechanicslab/files/2024/06/Ting-Blickhan-Full-1994.pdf). |
| Bipeds (Enforcer, Vanguard, Goliath) | Walking with alternate legs: each foot planted about 60 % of the cycle, the pelvis lowest at double support, the body rolling over the stance leg and two heaves per cycle. Goliath's knees bend backward, as in a large bird. |
| Gun recoil | The barrel runs back along its own axis, then returns to battery (`_kick`: full travel at the shot, then a decaying run-out). The hull is thrown back, passes level on the rebound and settles (`_rock`). Scale reference: the 120 mm M256 tank gun has a recoil stroke of about 305 mm ([Wikipedia: M256](https://en.wikipedia.org/wiki/M256)). Pixel-art travel is exaggerated so that it reads at game size. |
| Rotors and fans | Each frame advances the blades by half a blade spacing: 2-blade rotors a quarter turn every two frames, 3-blade discs a third of a turn every two frames, so the loop closes. Coaxial rotors (Harrier) and paired fans turn in opposite directions. |
| Tiltrotor (Overlord) | Nacelles stand up to hover and tilt forward in cruise, as on the V-22 conversion. This is from general knowledge; no search was spent on it. |
| Jet fighters | The plume breathes at loiter and stretches at full power. Air-to-air rounds are ejected from a bay and their motors lit clear of the airframe; reload shows the bay door open with the round on its trapeze (F-22-style bays). This is from general knowledge, not searched. |
| Wheels / tracks | Tread lugs (or tread marks on smooth tyres) turn half a lug spacing per frame. Each wheel rides its own suspension travel at its own phase. Track links on the top run move forward while the outer face runs back. `move12_tile` is set from wheel radius × rotation per cycle (link travel for tracks; stride / duty × drawn scale for legs). |

## Per unit

Sets: I = idle12, M = move12, F = fire12, R = reload12, T = turn_l12 / turn_r12 (ground units only).
Aircraft keep `bank_l` / `bank_r` for turns. Body motion for aircraft is added by the generator: a hover bob in I,
nose down in M for rotorcraft and drones, and a kick in F.

| Unit | Frames I/M/F/R | What moves |
|---|---|---|
| m_stinger | 4/8/4/3 | I: four rotors spinning, belly gun gimbal sweeping. M: rotors, nose down. F: rotary gun recoils, flash, smoke. R: gun dips, empty drum drops away, full drum swung in. |
| m_hornet | 3/6/3/3 | I: lift-jet pods trimming out of step, short breathing plumes. M: pods swung toward level, long plumes, V-tail ruddervators working. F: outer missile drops clear and lights, then leaves a smoke trail. R: dorsal loader hatch open, next missile run out along its rail, pods dipped to the service angle. |
| m_harrier | 3/6/3/3 | I: coaxial rotors counter-rotating, pusher prop spinning, chin turret tracking. M: same, nose down. F: rocket pods flash and smoke, airframe kick. R: pods tip nose-down for loading, missile slides back onto its rail. |
| m_dreadwing | 3/4/3/2 | I: exhaust-slot plumes breathing, drooped elevons trimming, chin turret sweeping. M: long plumes, elevons working. F (bomb): inner store drops free, falling nose-down. R: next store winched up into the recess on its cable. |
| m_phantom | 4/8/-/- (unarmed) | I: shoulder fans spinning, the three blade-legs drifting, eye pulsing. M: blades swept back and working against each other to steer. |
| m_raptor | 3/4/3/2 | I: plume breathing, foreplanes trimming. M: long plume, foreplanes and rudders working. F: round ejected from the belly bay and lit, then a smoke trail. R: bay door open, next round on its trapeze. |
| m_watcher | 4/8/-/- (unarmed) | I: fans spinning, lens turning and glowing, fins flexing, probe arm reaching. M: arm folded, fins swept. |
| m_eclipse | 4/8/4/3 | I: ring fan spinning, sensor and gun half turning to search. M: fan, upper half keeping its aim. F: laser bolts from both pods, pods jolt back. R: capacitor vents glow white and puff coolant. |
| m_mauler | 4/8/4/3 | I: breathing heave, turret sweep, tail swing. M: four-beat walk, back heaving and rolling, head nodding, tail swinging. F (claw/ram): lunge, head down, jaw driven forward, spark. R: spine plates lift to vent heat with steam. T: body twists into the turn, feet planted. |
| m_jackal | 4/8/4/3 | I: sensor head and both weapon pods sweeping out of step, aerial sway. M: four wheels turning (tread marks, hub bolts), each on its own swing-arm travel, spine pitching. F: twin cannon recoil, flash, hull rock. R: feed cover up, fresh belt drawn in. T: four-wheel steer, hull lean. |
| m_juggernaut | 3/4/3/2 | I: turret search, side cannon arms elevating out of step, mast sight panning. M: track links running on four separate track units, each unit riding its own bogie, hull pitching, exhaust haze. F: long gun recoils its full stroke, hull thrown back, flash and smoke. R: roof loader hatch up, round rising to the breech. T: front track pods steer into the turn and rear pods out, hull leans. |
| m_rover | 3/6/3/3 | I: turret search, hull gun blisters sweeping, mast sight panning. M: six wheels rolling (lugs turning) on independent travel. F: gun recoil in its sleeve, hull rock, flash. R: missile box lids up, missiles sliding in. T: all-wheel steer, lean. |
| m_arachnid | 3/4/3/2 | I: hull sway, turret sweep, roof gun hunting. M: alternating-tripod walk, hull heaving. F: heavy gun recoil, hull rocks back on its legs, flash and smoke. R: bustle autoloader hatch up, round riding up into the breech. T: hull yaw with the turret holding its aim. |
| m_enforcer | 4/8/4/3 | I: weight shift, head sweeping, rifle breathing sway, aerial. M: biped walk (60 % stance), lean, roll. F: rifle kicks back into the shoulder with muzzle climb, shoulders rock back, flash. R: rifle down and canted, magazine out (the spent one falling) and a new one in. T: body twists and leans, head looks into the turn. |
| m_goliath | 3/4/3/2 | I: weight shift, gun house sweeping on its hip ring, point-defence gun hunting. M: heavy backward-knee biped walk, heave and roll. F: twin cannon run back (one after the other), hull rocks back on its knees. R: ammunition hatch on the cannon housing up, clip going in. T: gun house leads the turn, lean. |
| m_salvor | 3/6/-/- (unarmed) | I: knuckle-boom crane working (slew, boom, stick, grapple swing). M: six wheels rolling on their travel, scrap load jostling, crane stowed but swaying. T: front axle steers, lean, crane slewing. |
| a_outrider | 4/8/4/3 | I: four props (diagonal pairs counter-rotating), nose camera looking round. M: props, nose down. F: slung gun recoil and flash. R: gun tilts down, drum swapped. |
| a_overlord | 3/4/3/2 | I: proprotors turning, nacelles trimming upright, chin turret and sensor ball searching, exhaust haze. M: nacelles tilted forward toward airplane mode. F: side-firing howitzer recoils inboard along its axis, autocannon kick, flash and smoke off the left side. R: howitzer run in, next round coming up from the rack. |
| a_falcon | 3/4/3/2 | I: twin plumes breathing, all-moving tailplanes trimming. M: afterburner plumes, tailplanes working. F: round ejected from the side bay and lit, smoke trail. R: side bay open, round on its trapeze. |
| a_stormwing | 3/4/3/2 | I: twin plumes, elevons trimming. M: long plumes, elevons working (pitch and roll). F: round from the belly bay. R: bay open, round on its trapeze. |
| a_panthera | 4/8/4/3 | I: breathing, head turning to look, tail tip flicking. M: cat walk in lateral sequence, shoulders and hips rising out of step, tail swinging against the stride. F (pounce): body thrown forward and up, fore paws reaching, jaw open. R: lands low, head down, tail lashing. T: body yaw, lean, head into the turn. |
| a_rampart | 4/8/4/3 | I: sensor ball and both gun rails scanning, aerial. M: four lug wheels rolling on swing-arm travel, hull bucking. F: machine gun recoil on its rail, flash. R: gun rail elevates, ammunition box lid up, belt feeding. T: skid steer (hull lean), guns lead the turn. |
| a_vanguard | 4/8/4/3 | I: weight shift, head scanning, aerial. M: biped walk. F: rifle in the shoulder kicks straight back, muzzle climb, shoulders rock back, flash. R: rifle down and canted, magazine out and in. T: twist and lean. |
| a_packhorse | 3/6/-/- (unarmed) | I: follow-me lamp blinking, whip aerial swaying. M: eight wheels turning (tread marks) on their own travel, strapped load bouncing, aerial whipping. T: skid-steer lean. |
| a_lifeline | 3/4/-/- (unarmed) | I: four shrouded fans spinning (pairs counter-rotating), rear ramp moving, beacons flashing red and white alternately. M: ramp raised and locked for forward flight, fans, beacons. |
| a_paladin | 4/8/-/- (unarmed) | I: amber threat sensor stepping round the panels, emitter lines pulsing. M: short hops on its stub feet, turning one panel width per hop, feet tucking. T: leaning hop. |

## Not verified

- Whether the runtime plays these well in game; only the sheets and strips were looked at.
- The `move12_tile` values are computed, not measured against in-game foot or track sliding.
- The tiltrotor and fighter-bay mechanisms come from general knowledge; the 4-search budget went on gait and recoil.
