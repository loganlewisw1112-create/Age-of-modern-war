# ANIM12, lane `machine` (art group `g12_machine`, 17 Machine AI units)

Generator: `tools/art/g12_machine_redraw.gd` (frame plan `_sets12`, pose `_pose12`, hull motion `_opt12`, frame pass
`_anim12`). Models: `tools/art/g12_machine_models.gd`. The pose is the static `PZ`
(`{set: idle|move|fire|reload|turn, i, n, t = i/n, dir}`), read through `_ps() _pi() _ph() _mov() _rec() _rl()
_scan() _turn()`. With `PZ` empty every offset is exactly zero (or the code takes the original branch), so the
`idle` column and every older column draw as before; the check confirms the idle frame is unchanged. New frames are
appended after `G7Anim.apply`, on all 8 facing rows, with their team mask, then `G7Anim.remeasure`.

Frames per unit: `idle12` = idle, i12_1, i12_2; `move12` = 4 frames (6 for walkers with cells up to 135 px);
`fire12` = f12_0..2; `reload12` = r12_0..1; `turn_l12` / `turn_r12` = tl12 / tr12 (not for the interceptor swarm,
which is an aircraft). Unarmed (no fire / reload): hauler, repair bot, maintenance swarm, munitions drone, EW node.
`move12_tile` = 4 m / (metres per cycle x FIT), from `CYCLE_M`, so links and feet do not slide.

Every frame keeps the cyan light lines and the red-orange eyes: they are drawn on the moving parts, never removed.

## Shared mechanisms

| What | Helper | Modelled on |
|---|---|---|
| Track links | `_track` / `_tracks` / `_pods`: link plates on the top run travel forward and on the outer side travel back, one link pitch per cycle; the inner track of a turn runs at 35 % | A track is laid still on the ground; against the hull the top run moves forward, the ground run back |
| Wheels | `_wheel`: six tread blocks and three hub spokes turn a third of a revolution per cycle; `steer` turns the wheel about its kingpin | Rolling without slip; Ackermann / all-wheel steer |
| Walking | `_gait(ph, stride, lift, duty)`: the foot is planted and slides back under the body for `duty` of the cycle, then swings forward on a sine arc; knees follow half the foot travel | Stance / swing phases of a walk |
| Hull on springs | `_opt12` (vehicles): lift and pitch on the move, nose up on the shot then settle, lean out of a turn | Sprung hull over the running gear; recoil acts above the centre of mass |
| Recoil | `_rec()` = 1, 0.4, 0.1 over the fire frames, along the weapon's own axis | Recoil stroke and recuperator run-out |
| Arms | `_armd`: tool tip moved by d, second elbow 60 %, first 25 %, so the links bend | Six-axis industrial arm |
| Exhaust / smoke | `_puff` | Muzzle smoke, vent steam |

Cell size is fixed by the old frames, so on several units the idle picture sits within 2 px of the cell edge on
one facing. Motions there go inward (back, up, toward the body) rather than out past the nose; this is why some
weapons flash at the muzzle or fork instead of throwing a bolt forward.

## Per unit

| Unit | idle12 | move12 | fire12 | reload12 | turn | Real mechanism |
|---|---|---|---|---|---|---|
| Gorilla Brute (`g71_m_brute`) | body breathes up and down, rolls, head scans | knuckle-walk in a diagonal sequence (left hind, right fore, right hind, left fore), each limb planted 70 %, body bobs twice a cycle | rears up (approved attack pose), slams both fists down with the body pitching forward, hammer ram plates punch out, exhaust stacks flare and puff, accumulator gauges empty | ram plates retract, gauges refill, stacks vent | body leans and yaws slightly; head turns into the turn; fists stay planted | Gorilla knuckle-walk (primate diagonal-sequence gait); hydraulic hammer fed by accumulators |
| Mobile Forge Node (`g71_m_forge_node`) | the two weld arms trade passes over the hull being built, wire spools pay out | tracks run, arms fold up off the table and sway | both torches swing to the front, discharge (flash) and kick back | arms drop back toward the table, spools feed wire, the radiator bank vents and flickers | tracks (inner slower), arms swing toward the turn | Car-plant welding robots; wire-arc additive manufacturing cells |
| Gravity Mortar (`g71_m_gravity_mortar`) | shell carousel ticks to and fro | tracks run, carousel creeps | tube slides back down its own axis into the base plate with a muzzle flash, then smoke, then runs out; rings flash hot | carousel indexes one shell (1/8 turn), the loading tray carries the shell up to the breech | tracks | Heavy self-propelled mortar with a rear-hinged tube and ground base plate |
| Nanite Ram (`g71_m_nanite_ram`) | launchers rock, boom turntable swings, shear jaw opens and closes | tracks run, shear jaw works | the two line-charge launchers kick back along their axes in turn, flash, then smoke | launchers drop flat and a fresh charge box slides in, then they rise | boom slews into the turn, tracks | Armoured breaching vehicle: mine plough, line-charge launchers, excavator demolition shear |
| Reclaimer (`g71_m_reclaimer`) | shredder drums turn a little, grab fingers open and close, both arms hunt | tracks, drums turn, arms tucked and swaying | the shear lunges down and its lower blade bites, cut sparks, drums spin | grab feeds a piece into the maw, smelter pour slot glows white, stack smokes | arms lean into the turn, tracks | Scrap-yard shear, orange-peel grab and twin-shaft shredder |
| Artillery Node (`m_artillery_node`) | revolver drum ticks, whip aerial sways | six wheels turn, aerial trails | tube cluster slides back along its axis, top tube flashes, then smoke | drum indexes 60 degrees to the next loaded tube | corner wheels steer opposite ways | Rocker-bogie rover suspension; revolver launcher |
| EW Node (`m_ew_node`, unarmed) | jammer head slews to sweep its side dishes, top dish nods, mast lamp blinks | wheels turn, outrigger jacks pulled up, top dish stowed flat and bobbing; mast legs held drawn | none | none | front wheels steer, head counter-slews | Truck-mounted radar jammer with outrigger jacks |
| Cargo Hauler (`m_hauler`, unarmed) | loader arm lifts and swings, clam opens and closes | wheels turn, arm folded tight, load shifts in the tub | none | none | front and rear axles steer opposite ways | Cabless autonomous quarry truck, all-wheel steer, knuckle-boom loader |
| Vault Spider (`g71_m_vault_spider`) | body sways and rolls | walking legs step in alternating diagonal pairs (duty 0.6), jump legs shuffle | twin chin guns recoil along their barrels in turn, flashes, body rocks back | jump legs squat as the coil packs charge (coils go hot one by one), breech blocks cycle | body yaws and rolls, legs side-step | Jumping spider; spring-linkage jumping robots |
| Mega Siege Walker (`g71_m_mega_walker`) | turret traverses, hull rises and settles | lateral-sequence walk (one leg lifted at a time, duty 0.75), claw feet lift, curl and plant | twin guns run back along their axes, flash, hull dips on its legs, smoke | bustle autoloader slides out and throws the spent case, hull settles as it runs | hull yaws, turret counter-traverses | Crawler crane outriggers; quadruped lateral-sequence walk; bustle autoloader |
| Repair Bot (`m_repair_bot`, unarmed) | arm runs its welding head along a seam, weld spark, beacon blinks | trot: diagonal leg pairs together, knees fold in the swing, body bobs twice a cycle, arm tucked | none | none | body yaws and rolls, legs side-step | Quadruped inspection robot dog with a back-mounted arm |
| Maintenance Swarm (`m_maint_swarm`, unarmed) | the three cage drones orbit their work points (each frame a new place), empty rack cells blink amber, tool arm dips into the spares bin, mast beacon blinks | six wheels turn; the drones trail the tender and trade places in the formation | none | none | front wheels steer, drones swing out to the turn side | Drone-in-a-box carriers with charging cells; ball-cage inspection drones |
| Munitions Drone (`m_munitions_drone`, unarmed) | rounds and belt slats step up the conveyor a third of a spacing per frame, boom rises and lowers on its rams, cassette lamps step | tracks run; belt and rounds travel one round spacing per cycle; a round drops out of the chute; boom bobs | none | none | tracks (inner slower) | Ammunition resupply vehicle with a conveyor boom feeding the gun |
| Breacher Crawler (`m_breacher_crawler`) | camera head pans, boom nods | tracks run, outriggers fold up off the ground, boom pulled back, camera pans | the shaped charge goes off where it is held on its stand-off legs (flash), then the charge is gone, smoke, liner glow, boom recoils back and returns | boom folds back over the deck and takes a fresh charge from the rack (rack slot empty), then carries it forward | outriggers up, camera turns into the turn | Remote demolition robot (outriggers, three-part boom); shaped breaching charge on a stand-off |
| Captain Node (`m_captain`) | helmet turns one way then the other, weight shifts from leg to leg, shield hand settles | biped walk: feet half a cycle apart, each planted 60 %, knee bends and foot lifts in the swing, body bobs twice a cycle and leans in, shield arm swings against its leg, mantle slats swing | rail rifle recoils straight back along its rails into the shoulder, rails flash hot, muzzle flash, shoulders rock back, muzzle glow after | spent power cell drops out of the rifle, then the left hand brings a fresh cell (lamp lit) to the seat | body yaws and leans, helmet looks into the turn | Human walk cycle; rifle drill (recoil into the shoulder, magazine change) |
| Arc Skimmer (`g71_m_arc_skimmer`) | hull bobs on its air cushion, the arc between the tines crawls, fan wash flickers in the lift rings, whip aerial sways | nose dips, thrust fins flare (flame length pulses), spray kicks up behind, arc crawls | both tines discharge into the fork (hot flash), the nose kicks up, the gap goes dark; then the tine tips glow | emitter studs charge one by one (violet to hot), the arc builds back across the gap half then whole | hull rolls and yaws into the turn | Hovercraft on lift fans; Tesla-coil spark gap |
| Interceptor Swarm (`m_interceptor_swarm`, aircraft) | each dart drifts in its slot and rolls a little, engines flicker | wingmen surge and fall back, slide in and out and roll as they hold station, leader drifts, engine flames pulse | the three fire in turn from the nose (leader first, pushed back by the shot), muzzle flashes | after the pass the wingmen are tucked in close behind the leader, then open back out to their slots | aircraft: no turn frames | Formation keeping of small jet interceptors (drone hunters) |

## Check

`ANIM12_CHECK group=g12_machine units=17 ok=17 skip=0 unarmed=5 fail=0` (fresh regenerate, 2026-12-04). Strips in
`.plan/s12/strips/machine/`, all 17 looked at.
