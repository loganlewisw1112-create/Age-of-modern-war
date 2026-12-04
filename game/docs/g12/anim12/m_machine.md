# MOTION12, lane `m_machine` (art group `g12_machine`, 17 Machine AI units)

Contract: `docs/g12/MOTION12_CONTRACT.md`. Generator: `tools/art/g12_machine_redraw.gd` (section MOTION12: `KINDS12`,
`KICK12`, `SPIN12`, `_motion12`, `_spin_layer`). Models: `tools/art/g12_machine_models.gd` (section MOTION12:
`GAIT12`, `foot12`, `load12`, `gait12_data`, `_fo12`, `_ik12`, `_blades12`; `_track`, `_wheel`, `_rec`, `_puff`).
The approved `idle` frame, cell, pivot and every older column are unchanged: new frames are appended, and every
new code path runs only when a pose is set (`MM.PZ` not empty) or a spin phase is asked for (`MM.SPIN >= 0`).

## Shared mechanisms

| What | How | Numbers |
|---|---|---|
| Gait (`foot12`) | Per leg: swing first (foot lifts on a sine arc, swings forward on an ease-in/ease-out curve, sets down), then stance (planted; it moves back in the body frame at exactly body speed). Step length against the body = stride x duty. `motion12.gait` is written by `gait12_data` from the same function at the same frame times, scaled to game metres (x FIT). | 8 move frames; phases on whole frames, so a foot is never sampled half-lifted at the ground |
| Legs (`_ik12`) | Two-bone solve with segment lengths measured from the approved rest pose; the knee is bent toward the side it is built bent to. Hips ride with the body (sink, roll, pitch). Feet are flat boxes and stay flat while planted. | lengths per unit below |
| Body load (`load12`) | Sinks as a foot takes the weight (first 40 % of its stance), rolls up on the side of a lifted foot (weight on the other side), pitches nose-down as a fore foot loads. Guns and aerials lag by one frame of that motion (Mega Walker). | amplitudes per unit below |
| Turn on the spot | `turnstep12_l` / `turnstep12_r`, 4 frames each, sampled mid-step: the same gait, with each foot's offset taken round the body centre (`_fo12`), so planted feet move against the turn and one foot is up per frame. Body yaws a little to and fro. | |
| Tracks (`_track`) | One move cycle (6 frames) runs the belt one link pitch. Road wheels carry three spokes that roll on the belt: rolling radius pitch x 3 / 2 pi, so each turns exactly a third of a turn per cycle (the spokes look the same again: the loop closes). The slack upper run sags between the end wheels and a ripple runs along it with the belt. Inner track of a turn at 35 %. | `motion12.track.pitch_m` = clamp(1.1 h, 0.3, 0.6) x FIT |
| Wheels (`_wheel`) | Six tread blocks and three spokes (and on the hi-def sheet six hub nuts on the move frames) turn a third of a turn per 6-frame cycle, 20 deg a frame: rolling without slip, `move12_tile` = 4 m / (2 pi r / 3). | `motion12.roll` {wheel_r_m, deg_per_frame 20, sym 3} |
| Hull on springs (`_opt12`) | Wheeled and tracked hulls bounce twice a cycle (0.03 m), pitch (0.012 rad) and roll (0.01 rad) once a cycle. | |
| Recoil (`_rec`, 4 fire frames) | shot: weapon at full recoil travel (1.0), flash; mount at its furthest: weapon run out to 0.55 while the hull is rocked back furthest (pitch 0.04 rad on vehicles); overshoot: weapon 0.1 past battery, hull pitched forward 0.012; settled. Smoke (`_puff`) drifts up and back off the muzzle over the last two frames. | `anim61.kick12` per unit below |
| Spin layer (`_spin_layer`) | `units/<id>_spin.png` and `_spin@2x.png`: each facing, each phase, the unit at rest is drawn with the spinning part at that phase and again without it; only the pixels that differ are kept, so parts hidden by the body are left out. Blades (`_blades12`) are a bright leading edge with two fading trailing streaks over a faint disc. | `spin12` on the sprite entry |

## Per unit

| Unit | kinds | Move numbers | Recoil (fire12) | kick12 |
|---|---|---|---|---|
| Gorilla Brute | walker | diagonal-sequence knuckle-walk LH, RF, RH, LF (phases 0 / .25 / .5 / .75), duty 0.75, stride 0.9 m, lift 0.32 m; hind legs 0.86 + 1.03 m (knee forward), arms 1.47 + 1.35 m (elbow out and back), fists planted a little behind the rest place so the straight arm can reach; chest sinks 0.07 m, rolls 0.04, pitches 0.035 onto each fist | rears up, slams (fists and hammer plates out, chest pitched down, hind knees taking it), rebounds off the ground, settles on all fours; stacks smoke over the last two frames | 0.15 |
| Mobile Forge Node | tracked | 6 frames, one 0.6 m link per cycle, sprung hull | torches discharge and kick back 0.4 m, run out, overshoot, settle; hull rocks | 0.03 |
| Gravity Mortar | tracked | 6 frames, one 0.6 m link | tube slides 0.55 m back down its axis into the base plate (flash), runs out, overshoots, settles; smoke rises off the muzzle | 0.25 |
| Nanite Ram | tracked | 6 frames, one 0.6 m link | launchers kick back along their axes (0.45 / 0.25 m), run out, overshoot forward, settle; smoke drifts | 0.12 |
| Reclaimer | tracked (x0.8) | 6 frames, one 0.6 m link (0.48 m in game) | shear lunges and bites, recovers, jaw overshoots open, settles | 0.05 |
| Artillery Node | wheeled | 6 frames, wheel r 0.48 m, 20 deg a frame, tile 3.98 | tube cluster slides 0.35 m back, runs out, overshoots, settles; hull rocks; smoke | 0.2 |
| EW Node | wheeled (unarmed) | 6 frames, wheel r 0.55 m | none | none |
| Cargo Hauler | wheeled (unarmed, x0.7) | 6 frames, wheel r 0.62 m (0.434 m in game) | none | none |
| Vault Spider | walker (x0.85) | alternating tripod (L1 R2 L3 / R1 L2 R3), duty 0.625, stride 1.0 m, lift 0.3 m; walking legs 1.21 + 2.20 m, knee high and out; jump-leg femur swings about the hip with the stride, tibia 2.40 + tarsus 1.93 m solved to the foot; body sinks 0.05, rolls 0.03 | right gun then left recoil along the barrels, body rocks back and the legs take it, overshoot, settle | 0.06 |
| Mega Siege Walker | walker (x0.6) | lateral sequence LH, LF, RH, RF, duty 0.75 (three feet always down, one leg up at a time), stride 2.4 m, claw lift 0.9 m; thigh 3.69 + shin 5.13 m, knee up and out; hull sinks 0.1, rolls 0.02, pitches 0.012; barrels and aerial lag the hull | twin guns run back (1.0 / 0.6 m), flash, the hull dips 0.22 m on bending knees and pitches, returns, overshoots up, settles; smoke off both muzzles | 0.35 |
| Repair Bot | walker | lateral-sequence walk (was a trot, which has only two feet down), duty 0.75, stride 0.36 m, lift 0.13 m; legs 0.42 + 0.48 m, knees bent back as on the robot dogs; body sinks 0.025, rolls 0.05, pitches 0.04 | none (unarmed) | none |
| Maintenance Swarm | wheeled, spin (rotor) | 6 frames, wheel r 0.2 m; cage-drone rotors on the spin layer: 2 blades, 6 phases (half a turn), 24 phases/s | none (unarmed) | none |
| Munitions Drone | tracked (unarmed) | 6 frames, one 0.33 m link | none | none |
| Breacher Crawler | tracked | 6 frames, one 0.37 m link | charge goes off at the wall, boom recoils 0.3 m back, overshoots forward, settles; smoke and liner glow | 0.08 |
| Captain Node | walker (biped) | human walk, feet half a cycle apart, duty 0.625 (both feet down twice a cycle, never both up), stride 1.1 m, lift 0.2 m; legs 0.69-0.73 + 0.71 m, knee forward, knees kept a little bent (body 0.07 m lower than at rest); body lowest as each foot loads, sways over the standing leg | rail rifle back 0.28 m into the shoulder, body pitches back and dips, returns, overshoots, settles; muzzle glow then a wisp | 0.12 |
| Arc Skimmer | hover, spin (fan) | 4 frames (hover, unchanged); four lift fans on the spin layer, 3 blades, 4 phases (a third of a turn), 12 / 18 phases/s, ramp 1.2 s | arc discharge, nose kicks up 0.07 rad, recovers, overshoots, settles | 0.05 |
| Interceptor Swarm | jet | 4 frames (unchanged) | leader then each wingman fires in turn (leader pushed back 0.35 m), then the formation settled | 0.02 |

## Sources looked at (web)

- Gait: gorilla and great-ape walking footfall studies (Kent Academic Repository mountain-gorilla gait work, e.g.
  https://kar.kent.ac.uk/67175; NSF PAR "Great ape walking kinematics", https://par.nsf.gov/biblio/10049075; PLOS ONE
  figure on diagonal vs lateral sequence, https://pmc.ncbi.nlm.nih.gov/articles/PMC4100729/figure/pone-0101758-g002):
  apes use both sequences, large gorillas a higher duty factor and lower stride frequency; diagonal sequence kept
  for the Brute, lateral sequence for the machines.
- Static quadruped walking (three legs down, support polygon, duty 0.75, body sway): Ye et al. 2021 "Smooth static
  walking for quadruped robots" (https://linqi-ye.github.io/docs/2021Smooth%20Static%20Walking%20for%20Quadruped%20Robots%20based%20on%20the%20Lemniscate%20of%20Gerono.pdf);
  RVC repository animal duty-factor data (https://rvc-repository.worktribe.com/OutputFile/1390551).
- Recoil: US patent 4038905 (tank cannon recoil travel 7 to 14 in) https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/4038905;
  DRDO variable recoil study (https://publications.drdo.gov.in/ojs/index.php/dsj/article/download/19406/8423/88315);
  DTIC on recoil loads into the hull (https://apps.dtic.mil/sti/tr/pdf/ADA417401.pdf). Recuperator run-out and a
  small counter-recoil overshoot follow these.
- Wheels, tracks, rotor blur: no search spent (three-search cap); rolling without slip and the belt/road-wheel
  relation are geometry, rotor blur follows the contract's description.

## Check

Fresh full regenerate (2026-12-04, all 17 units, 109 files), then:

- `MOTION12_CHECK group=g12_machine units=17 ok=17 fail=0 walker=5 wheeled=4 tracked=6 spin=2 armed=12`
- `ANIM12_CHECK group=g12_machine units=17 ok=17 skip=0 unarmed=5 fail=0`
- `HD12_CHECK group=g12_machine units=17 ok=17 skip=0 upscaled=0 fail=0`

Strips in `.plan/s12/strips/m_machine/`. Looked at: Mega Walker, Vault Spider, Brute (motion), Nanite Ram (motion),
Arc Skimmer and Maintenance Swarm (spin layers). The others passed the check and were not inspected frame by frame.

Known limits:
- Arc Skimmer: the lift fans sit under the hull, so the spin layer shows only thin slivers at the ring edges
  (it passes the visibility check, but it reads weakly in game).
- Maintenance Swarm: the cage drones leave their idle stations in the idle12 / move12 / turn frames, so those frames
  are in `spin12.skip`; there the drones keep the still rotor disc drawn in the body sheet.
- Fire overshoot is kept small (weapon 0.04 of its travel past battery, hull 0.008 rad forward) because several
  units sit within a pixel or two of the cell edge; the Mega Walker shows its overshoot in the hull only, and the
  Gravity Mortar's hull rocks at a quarter of the others (its base plate takes the recoil).
- `--units=<id,id>` was added to the generator for development runs; a plain run builds all 17.
- Not covered: the runtime (spin layer drawing, kick12 spring, turnstep playback) belongs to another lane.
