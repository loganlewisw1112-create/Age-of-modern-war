# ANIM12 lane inf_roster: the 13 foot soldiers of art group g12_roster

Owner: agent `inf_roster`, G12 slice 12. The generator is `tools/art/g12_roster.gd` (not changed). The models file is
`tools/art/g12_roster_models_inf.gd`, in the section headed "ANIM12 (G12 slice 12): real poses", plus small
redraw branches inside each soldier's function.

## Result

- **Infantry check:** `ANIM12_CHECK_INF group=g12_roster units=13 ok=13 skip=0 fail=0`. This was run after a fresh
  full regenerate and again after a second one.
- **Before:** `idle_0` and `idle_1` were identical, some neighbouring walk and run frames were identical, `fire`
  differed from `idle` by about 6 px, and the reload frames by about 1 px.
- **Vehicle check:** `ANIM12_CHECK group=g12_roster units=18 ok=18 skip=0 unarmed=7 fail=0`.
- **Determinism:** two regenerates in a row wrote the same bytes for all 26 soldier sheets and masks and for the
  manifest.
- **Other files:** all 960 vehicle, building, wreck, icon and shadow PNGs in `assets/art/g12_roster/` have the same
  md5 as before the lane.
- **Manifest:** only the 13 soldiers' file hashes and their `g7.bytes` changed. The largest is 248,812 bytes, under
  the 524,288 budget.
- **Parsing:** `g12_roster.gd`, `g12_roster_designs.gd` and `g12_roster_models_veh.gd` preload this file, and all
  three still parse.

## What changed and what did not

- **Unchanged:**
  - Frame names, their order, the cell (56x44) and the pivot (24,36).
  - `idle` and `idle_0`, which still go through `FIG.draw`, so the approved look at rest is byte-identical.
  - crouch, prone, fire_p, wounded, die_0..2 and act_0/1, which are still drawn by the old rig.
- **Redrawn from a jointed figure:** idle_1, walk_0..5 (with their aliases walk_a and walk_b), run_0..5, fire_s
  (with its alias fire), fire_c, reload_0/1, throw_0/1 and crawl_0/1.
- **The figure:** inf_cnb's jointed figure from `g12_cnb_models.gd`, copied in rather than preloaded so the two
  lanes stay independent.
  - Knees and elbows come from a two-bone solve.
  - The pelvis sways over the stance foot, and the shoulders yaw against the hips.
  - The parts, colours and depth order are the same as FIG.draw.
- **How the soldier gear follows the body:**
  - Body-worn gear goes through `_gp`, which carries each old gear point with the pose's hip height, lean and sway.
    This covers packs, aerials, the ward canopy, the shield, coats, the cape, tanks and canisters.
  - Hand-held gear is redrawn along the pose's weapon axis or in the hand. This covers the long rifle, rails, boom,
    projector, pole, staff and sloped rifle.
  - Planted things (the dog and the sensor mast) stay fixed on the ground (`WORLD`).
- **Crawl:** the soldiers keep their gear in the crawl, except Bulwark's shield, Ward Prime's canopy, the dog and
  Seeker's mast.

## Shared sets (every soldier)

| Set | What moves | Modelled on |
|---|---|---|
| walk_0..5 | The leg moves through contact, down, passing, toe-off, swing back and swing through. The hip drops 0.3 to 0.6 and rises 0.2, the pelvis sways over the stance foot and the shoulders counter-rotate 0.2 rad. Weapons bob, with the muzzle dipping against the step. Free arms swing opposite to the legs. | Walk key poses contact / down / passing / up (Richard Williams' breakdown) |
| run_0..5 | Contact, mid-stance down, push-off, heel recovery (both feet off the ground), knee drive, reach. Lean 1.6. The weapon is carried at port arms across the chest, and free arms pump. | Run cycle with a flight phase |
| fire_s / fire_c | Bladed stance (kneeling for fire_c). The stock is in the shoulder, the cheek down, and the body pushed back with the muzzle climbing. Muzzle flash and brass. | Shouldered fire with recoil |
| reload_0 / reload_1 | reload_0: hunched over the weapon (lean 1.0, hip -0.6). reload_1: straightening back into the aim (lean 0.1). What the hands do depends on the weapon (see below). | |
| throw_0 / throw_1 | throw_0 wind-up: weight back, throwing hand cocked behind the head, off arm pointing at the target. throw_1 follow-through: weight on the bent front leg, arm whipped across the body, back foot dragged, grenade in flight. The weapon is slung muzzle-down. | Overarm grenade throw |
| crawl_0 / crawl_1 | Opposite elbow and knee reach forward. The two frames are mirror images. | Military low crawl |
| idle_1 | Breath in, shoulders up, weight shifted, muzzle sagging, head turning. Each soldier does this in their design-sheet stance (below). | Standing at ease |

## Per soldier

| Soldier | idle_1 stance | Fire | Reload | Special |
|---|---|---|---|---|
| CG Interceptor (carbine) | standing | shouldered, flash, brass | box magazine: muzzle up with the empty magazine out, then a fresh one seated | The calf boosters ride on the solved shins. |
| CG Bulwark (shotgun, tower shield) | standing | shouldered, no ejection | pump gun: shell thumbed into the port, then fore-end racked with the hull in the air | The shield moves with the body. It is left off in the crawl. |
| CG Seeker (DMR) | prone: chest lifts, left knee eases up, muzzle dips | shouldered standing | box magazine | The sensor mast is planted only in the prone idle pair. |
| Ward Prime (carbine) | standing | shouldered | box magazine | The canopy mast leans with the body. |
| Ward Shadow (long rifle) | settled standing aim | shouldered, long rifle along the weapon axis | box magazine | The coat skirts follow the hips. |
| Recovery (hook pole) | standing | hook jabbed up and forward with both hands on the pole | reload_0: pole upright, hands up setting the hook. reload_1: pole planted, winch line pulled down. | The pole is in the right hand on the move and in the left hand while throwing. |
| Hound Handler (carbine, dog) | standing; the dog turns its head and wags | shouldered; the dog's head comes up | box magazine | The dog trots with diagonal leg pairs and runs with a longer stride and body bob. The lead runs from the left hand to the collar. |
| Seismic Sapper (geophone staff) | standing | staff driven into the ground, with two shock rings round the foot | reload_0: left hand back to the reel for cable. reload_1: crouched, cable clipped to the staff. | The staff is carried in the right hand. |
| Killswitch Tech (jammer and boom aerial) | squat aim (kneeling design stance) | jammer pulse arcs off the boom tip, no flash | battery out, then in | The boom lies along the weapon axis. |
| Night Watch (rifle, rain cape) | standing, rifle sloped | rifle shouldered, flash, brass | box magazine | The rifle is sloped muzzle-up on the walk, and the left arm swings. The goggles follow the head. |
| Coilgunner (rail gun) | squat aim on the monopod | white-cyan bolt off the rail ends | capacitor cell pulled out (the coil bands go dark), then a charged cell seated | The monopod is drawn only kneeling. |
| Plasma Gunner (hip projector) | settled hip hold | from the hip, braced wide, body kicked back, plasma bolt | reload_0: muzzle down venting steam, hand on the hose. reload_1: level, with the bell glowing as it recharges. | The hose runs from the tank to the projector. |
| Dust Operator (mote swarm) | standing; the swarm drifts | arm thrust at the target, swarm streaming out from the hand | reload_0: swarm recalled into the canister mouths. reload_1: swarm re-forming over the open palm. | The swarm bobs ahead on the walk and run. |

**Ground lock:** this is the same as inf_cnb. The planted foot moves back by `WALK_D/3` (about 1.5 px) per walk frame
against the hip. `RUN_D` is 6.0.

## Soldiers done and left

- **Done:** all 13.
- **Left:** none.

## Notes for the owner

- **Five idle frames show a muzzle flash.** These are Ward Shadow, Plasma Gunner, Seeker, Killswitch and
  Coilgunner. Their approved design pose is a firing pose (fire_s, fire_p or fire_c), so the approved `idle` frame
  already has a flash in it.
  - `idle_1` keeps that flash, so the idle loop does not strobe like a weapon firing.
  - Plasma, Killswitch and Coilgunner have none in idle_1, because their weapon is drawn as gear.
  - Changing this means changing the approved idle.
- **Legs are hard to see on some soldiers.** On Bulwark the tower shield covers most of the body from the front
  facings, and on Night Watch the cape does. The walk mostly reads through the legs below them.

## Not verified

- **In the game:** frame timing and foot lock at runtime were not checked. Only the sheets and the check strips
  (both facings, every set, all 13 soldiers) were looked at.
- **Facings:** the other six facings were not looked at closely.
- **Small detail:** at this size some small things are hard to read, such as the magazine or cell in the hand,
  brass and the dog's leg pairs.
- **Gear depth:** hand-held gear is drawn over the body on every facing, as in the old design art. On back-facing
  rows a pole or rifle that should be behind the body is still drawn in front of it.
