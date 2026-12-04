# ANIM12 lane inf_cnb: the 18 foot soldiers of art group g12_cnb

Owner: agent `inf_cnb`, G12 slice 12. The generator is `tools/art/g12_cnb.gd` and the models file is
`tools/art/g12_cnb_models.gd`, in the section headed "ANIM12 (G12 slice 12): real poses".

## Result

`ANIM12_CHECK_INF group=g12_cnb units=18 ok=18 skip=0 fail=0`. This was run after a fresh regenerate and again
after a second regenerate.

- **Before:** fail=18. Neighbouring walk frames differed by 2 to 5 px. Crawl frames differed by 1 px. Reload
  differed from idle by 0 to 8 px, and the engineers' fire_s by 9 px.
- **Output:** the second regenerate wrote the same bytes as the first.
- **APCs:** the two APCs, their `_gun` and `_rkt` sheets, wrecks and icons have the same md5 as before the
  slice.
- **Manifest:** only the soldier sheet hashes and their packed `bytes` changed, and all stay under the infantry
  budget.
- **g12_fit:** `tools/art/g12_fit.gd` still parses.

## What changed and what did not

- **Unchanged:**
  - Frame names, their order, the cell (56x46) and the pivot (26,38).
  - `idle` and `idle_0`, which still go through `FIG.draw`, so the approved look at rest is byte-identical.
  - crouch, prone, fire_p, wounded, die_0..2 and act_0/1, which are still drawn by the old rig.
- **Redrawn from a jointed figure:** idle_1, walk_0..5 (walk_a and walk_b are their aliases), run_0..5, fire_s
  (and the `fire` alias), fire_c, reload_0/1, throw_0/1 and crawl_0/1.
- **How the figure works:**
  - Feet and hands are placed in the body frame.
  - Knees and elbows come from a two-bone solve: thigh 3.72 and shin 3.12, the FIG idle leg lengths; upper arm
    2.8 and forearm 2.7.
  - The pelvis sways sideways over the stance foot, and the shoulders yaw against the hips.
  - The parts, radii, colours, team armbands and depth sort are the same as FIG.draw, so the frames match the
    idle frame.
- **Gear on the soldier:** the role gear (`_back`, `_head`, `_front`) follows the new hip, lean, sway and head
  offset. The engineers' tool case and cutting torch now hang from the left hand.

## The sets and what each is modelled on

| Set | What moves | Modelled on |
|---|---|---|
| walk_0..5 | Contact (heel strike, toe up), down (hip lowest, knee loading), up/passing, toe-off, swing back, swing through, then the same with the other leg. Hip drops 0.3 to 0.6 and rises 0.2. Pelvis sways over the stance foot. Shoulders counter-rotate 0.2 rad. The rifle swings with the chest, bounces, and the muzzle dips against the step. Unarmed engineers swing their arms opposite to the legs. | The four walk key poses contact / down / passing / up (Richard Williams' breakdown, summarised in Wikipedia "Walk cycle" and the Pluralsight walk-cycle guide). |
| run_0..5 | Contact under the body, mid-stance down (hip lowest), push-off on the toe, heel kicked up behind, knee drive, reach. Lean 1.6. The rifle is carried at port arms across the chest and swings with a 0.32 rad shoulder yaw. Unarmed: elbows bent, arms pumping. | Run cycle with a flight phase where both feet are off the ground and the arms reach furthest (Adobe "animation run cycle" guide). |
| fire_s / fire | Bladed stance with the weak foot forward and knees bent. Stock in the shoulder, cheek down on the stock (head lowered and turned in). Shoulders pushed back by recoil and the muzzle climbing. Muzzle flash, and a brass case thrown out to the right. | Standing shouldered fire with recoil into the shoulder pocket. |
| fire_s, special weapons | Jammer: three violet pulse arcs and no flash. Launcher and harpoon: a launch-gas puff. Engineers (no weapon): the torch held forward with a cutting arc and sparks. | |
| fire_c | The same hold from a kneel: rear knee down, front foot planted. | |
| reload_0 / reload_1, box-magazine weapons (carbine, DMR, jammer battery) | reload_0: out of the shoulder with the muzzle up, eyes on the magwell, empty magazine pulled down in the left hand. reload_1: fresh magazine palmed into the well (brass round on top), muzzle coming back down to the aim line. | The rifle reload taken muzzle-up out of the shoulder (American Rifleman, "Understanding the Tactical Reload"; gunmagwarehouse AR reload article). |
| reload, shotgun (B CN gunner) | reload_0: gun rolled, a red shell thumbed into the loading port. reload_1: gun back in the shoulder, fore-end racked, spent hull in the air. | Pump-shotgun loading through the port, then racking the fore-end. |
| reload, launcher (B OP EMP) | reload_0: frame broken open, muzzle tipped down, a 40 mm round held at the cylinder. reload_1: frame swung shut and level. | Break-open revolver grenade launcher drill. |
| reload, harpoon (B OP hunter) | reload_0: muzzle up, a barbed bolt pushed into the muzzle. reload_1: at the hip, cranking the cable drum. | Muzzle-loaded spear gun with a winch. |
| reload, engineers | reload_0: tool in the right hand, gas cartridge drawn from the belt. reload_1: cartridge fitted to the tool at chest height. | |
| throw_0 / throw_1 | throw_0 wind-up: front foot stepped out, weight back (lean -0.6), throwing hand cocked behind the head, off arm pointing at the target, shoulders turned 0.55 rad. throw_1 follow-through: weight onto the bent front leg (lean 1.8), arm whipped down across the body, back foot dragged up on its toe, grenade ahead and climbing with a faint streak. The weapon is slung muzzle-down behind the right shoulder. | Overarm grenade throw: wind-up and follow-through. |
| crawl_0 / crawl_1 | Low crawl. One elbow reaches forward past the head while the opposite knee is drawn up and out to the side. The other leg lies straight and the other hand is back by the shoulder. The weapon goes forward with the reaching hand. The two frames are mirror images. Head held up off the ground. | Military low/high crawl (opposite elbow and knee). |
| idle_1 (the idle pair is idle_0 = idle, then idle_1) | Breath in (chest and plate swell, shoulders rise 0.4), weight shifted onto the right leg (pelvis sways 0.55), left knee eased forward, muzzle sagging, head turning slightly. | Standing at ease and shifting weight. |

**Ground lock:** the planted foot moves back by `WALK_D/3` = 1.53 rig units (about 1.5 px) per walk frame against
the hip. If the runtime advances the unit about that much per frame (one cycle = 9.2 units), the planted foot
does not slide. The run uses `RUN_D` = 6.0.

## Soldiers done

All 18 soldiers:

- **B CN line:** team leader, radio, deploy, scanner, EW, gunner, medic.
- **B OP line:** leader, marksman, hunter, EMP, anti-drone, purge, medic.
- **Suit pilots and engineers:** both suit pilots (A and B) and both facility engineers (A and B).

## Not verified

- **In the game:** frame timing and how far the unit moves per walk frame (foot lock) at runtime were not
  checked. Only the sheets and strips were looked at.
- **Facings:** close-ups were looked at for 3 soldiers (team leader, OP EMP, facility engineer) on facings 1, 2,
  3, 5 and 6, and the check strips for all 18. Facings 0, 4 and 7 were not looked at closely.
- **Small detail:** at 17 px some small things are hard to read, such as the magazine in the hand, the brass
  case and the off arm in the throw wind-up. On back-facing rows the back gear (pennant pole, aerials) hides
  much of the weapon.
- **fire_c:** the kneel's back knee is solved by IK and sits a little above the ground rather than on it.
