# ANIM12, lane `roster` (art group `g12_roster`, vehicles only)

Generator: `tools/art/g12_roster.gd` (frame plan `_plan`, frame pass `_anim12`, rig table `RIG`).
Models: `tools/art/g12_roster_models_veh.gd`. Every builder takes an optional pose `a`; an empty pose draws the
approved model with the same primitives in the same order, so the `idle` column and every older column come out
unchanged. The new frames are drawn from the model with its parts moved, after `G7Anim.apply(out)`, so no old
column moves. Each new frame is drawn on all 8 facing rows with its team mask, then outlined like the old ones.

Infantry and building art is untouched (`g12_roster_models_inf.gd` and `_bld.gd` are not edited). The
spider-killer's sheet still comes from the infantry model for its old columns; its ANIM12 frames use a posed copy
of that model (`RV.spider`), the same parts at the same coordinates.

## Shared mechanisms

| What | How it is drawn | Modelled on |
|---|---|---|
| Track links | `_trk`: grouser bars on the top run move forward and link joints on the lower run move back, one link pitch per cycle | A crawler track is laid still on the ground; relative to the hull the top run moves forward at twice ground speed and the ground run moves back at ground speed. The grousers are drawn every fourth link (real pitch about 0.16 m is under 2 px) |
| Wheels | `_wh`: tread blocks on the upper tyre and four hub studs turn by distance / radius; per-wheel suspension travel on rough ground; front axle steers in turns | Rolling without slip: one quarter turn per move cycle, so `move12_tile = 4 / (r * pi / 2)` |
| Hull on suspension | `_hull`: pitch, roll and lift about the hull centre; running gear stays on the ground | Sprung hull over unsprung wheels / tracks |
| Gun recoil | `_gun`: the barrel slides back along its own axis, flash at the moved muzzle, smoke drifts off and up | Recoil is along the bore axis. Real strokes: about 300 mm for a 105-120 mm tank gun (heavy mech uses 0.4 m), a few cm for MGs and autocannon. Small-calibre travel is enlarged to 0.1-0.22 m so it reads at 10 px/m |
| Hull kick on a shot | fire frames: nose up, squat, then a small nose-down overshoot and settle | The recoil force acts above the centre of mass, so the hull rocks back on its suspension and recovers |
| Reload | `_open`: hatch / feed cover opens fast, stays open, closes at the end; ammo can or canister travels to the feed; gun goes to a loading elevation and back | Belt-fed weapons on remote stations are reloaded by opening the feed cover and fitting a new ammo can |
| Aerials | `_whip`: two-segment whip that sways in idle, trails back on the move, whips on a shot | Whip antennas bend under acceleration and wind |
| Exhaust | `_puff`: a dark puff rising and fading from the real stack outlet | Diesel idle exhaust |
| Legged gaits | `_step`: stance foot planted (slides back at exactly body speed in the sprite), swing foot lifted on a smooth arc; `_ik` keeps thigh and shin lengths; body bob and roll from `_body` | Footfall orders below |
| Rotors | blade angle advances each frame (one blade spacing per cycle) with a faint trailing blade; tail rotors turn in their own plane | Strobe-like look of a fast rotor at a low frame rate |

Gait sources (web search, recorded 2026-12-03): duty factor (share of the cycle a foot is down) above 0.5 is a walk;
typical mammal walk is lateral sequence (left hind, left fore, right hind, right fore) at duty about 0.65 with a 25 %
hind-to-fore phase; trot is the diagonal pairs at 50 % phase. Fast insects use the alternating tripod (front and
hind leg of one side with the middle leg of the other), duty near 0.5.
Sources: https://Www.wikipedia.org/wiki/Gait , https://rvc-repository.worktribe.com/OutputFile/1387282 ,
https://frontiersinzoology.biomedcentral.com/track/pdf/10.1186/s12983-019-0299-8 , https://ar5iv.labs.arxiv.org/html/2104.01203 .
Recoil strokes and rotor behaviour are from general knowledge, not checked by a search in this slice.

## Frame counts

By cell width (contract budget, all used): up to 70 px: idle12 4, move12 8, fire12 4, reload12 3; 71-135 px: 3/6/3/3;
over 135 px: 3/4/3/2. Ground units and walkers add `turn_l12` and `turn_r12`; aircraft keep `bank_l` / `bank_r`.
`turn_l12` steers / leans toward the model's +r side; that this matches the game's left turn was not checked in game.

## Per unit

Frames added (idle12 counts the old `idle`): per unit in the table. Unarmed units (no weapon in their definition)
carry `anim12_unarmed: true` and have no fire12 / reload12: seismic crawler, suit cage truck, exo mule, decoy flare,
medevac hook, sensor drone, shade dart. No unit is skipped.

| Unit (cell) | idle12 | move12 | fire12 | reload12 | turn_l12 / turn_r12 | Modelled on |
|---|---|---|---|---|---|---|
| a_cg_apc Bulwark (130 px; 3/6/3/3) | exhaust puff over the engine louvres, RWS scans, aerials sway | track grousers and lower-run links travel, hull pitches / bobs on its suspension, aerials trail | RWS autocannon recoils 0.22 m along its bore, flash, smoke, hull rocks nose-up and settles, aerials whip | commander's hatch opens, ammo can carried up into the RWS feed, feed cover up then shut, gun to loading elevation and back | hull rolls to the outside of the turn, tracks at half a link | Namer engineer APC; belt-fed RWS reload |
| a_cg_ghost_runner ISV (76 px; 3/6/3/3) | aerial sway, gun swing-arm scans | tread and hub studs turn (quarter turn per cycle), wheels on independent suspension travel, body pitch / bounce | swing-arm MG recoil, flash, smoke, spent cases thrown out, body kick | belt box drops out, new box held up beside the gun, then seated; gun elevated | front wheels steer, body rolls out | GM Infantry Squad Vehicle |
| a_cg_net_ugv (42 px; 4/8/4/3) | launcher head scans | wheels as above | tube pack kicks back along its axis, flash, net bundle leaves the upper tube and opens, smoke; fired tube shows empty | launcher head turns to the loading side, fresh canister slides into the empty tube, cap back | front wheels steer, lean | Net-launcher / mortar tube recoil along the bore |
| a_cg_seismic_crawler (118 px; 3/6, unarmed) | thumper drop mass winched up over two frames, falls at the loop (one thump per loop), geophone drum spokes turn, exhaust | tracks, drum, drop mass and ground plate stowed up for travel | - | - | lean, tracks | Accelerated-weight-drop seismic source (mass lifted, released onto a ground plate) |
| a_cg_suit_cage_truck (112 px; 3/6, unarmed) | capsule sways on its slings, containment beacon flashes, exhaust blown back | 16 wheels turn, front bogies on suspension, capsule pendulum swing | - | - | front bogies steer, capsule swings out | Straddle carrier with a slung load |
| a_cg_ward_coach (112 px; 3/6/3/3) | RWS scan, jammer aerials sway, exhaust from the stack | 6 wheels turn and travel, body pitch / bounce | RWS MG recoil, flash, smoke, hull kick, aerials whip | roof hatch up, ammo can passed to the RWS, feed cover up / shut, gun elevation | front axle steers, body rolls out | M-ATV / Cougar MRAP with RWS |
| a_cg_exo_mule (48 px; 4/8, unarmed) | weight shifts side to side over planted feet, sensor head looks round | trot: diagonal leg pairs together, duty 0.6, feet planted in stance, knee IK keeps bone lengths, body bounces twice a cycle | - | - | body yaw and roll into the turn | Trot gait of legged load carriers (diagonal pairs at 50 % phase) |
| a_cg_tracker dog (30 px; 4/8/4/3) | sniffing head turns, tail wags, weight shift | trot: diagonal pairs, duty 0.45, wrists bend back / stifles forward, tail wag, head bob | bite: body lunges forward, head drives forward and down, jaws open | head shake after the bite, nose down | body yaw and roll | Dog trot; lunge bite |
| a_cg_spider_killer (38 px; 4/8/4/3) | weight shift, sensor head scans | alternating tripod (front and rear of one side with the middle of the other), duty 0.5, knee IK | flechette tube flash, head recoils, body squats, smoke | magazine carried up from the belly rack and seated, head pitched to load | yaw and roll into the turn | Insect alternating tripod gait |
| a_g71_heavy_mech (170 px; 3/4/3/2) | turret traverses, body shifts weight | lateral-sequence walk LH, LF, RH, RF, duty 0.75 (three feet down), body lowest as each foot lands, knee IK | cannon runs back 0.4 m in its cradle, flash, smoke, body pitches back on the legs and squats | gun indexed down to the loading angle, stub case thrown from the bustle port, missile-cell lids up | yaw and roll | Mammal walk footfall order; tank-gun recoil stroke and autoloader indexing |
| a_g71_light_mech (88 px; 3/6/3/3) | weight rocks foot to foot, pilot's head turns, exhaust blown back off the stacks | biped walk, duty 0.6, stance foot planted, swing foot lifted with toe down, body highest over the stance leg and rolled toward it, arms swing against the legs | rotary gun recoils into the arm, barrel cluster turns, flash, smoke, body kick | gun arm lowers, feed cover up, belt box carried from the pack to the gun, claw works | body yaw and roll | Human / biped walking gait |
| a_cg_cap_knife (84 px; 3/6/3/3) | exhaust flame flicker, slight bob | flame flicker longer, gust roll and bob | wing-root cannon recoil and flash, smoke, small pitch kick | gun-bay vent door opens, cooling vapour | (bank_l / bank_r kept) | Turbojet exhaust; internal gun |
| a_cg_decoy_flare (28 px; 4/8, unarmed) | four props turn (pairs counter-rotate), flares flicker | props, body tilted into travel, gust roll | - | - | (bank kept) | Quadcopter prop pairs counter-rotate |
| a_cg_medevac_hook (200 px; 3/4, unarmed) | four-blade rotor and tail rotor turn, hover bob (hookhoist12: doors shut, hoist boom folded, no cable or litter in any base frame) | rotor, nose-down | - | - | (bank kept) | HH-60M; the rescue hoist is its own hoist12 set, played only during a real hover pickup (docs/g12/close12/hookhoist12.md) |
| a_cg_qrf_vtol (198 px; 3/4/3/2) | three-blade proprotors counter-rotate, bob (no rope in any base frame: both side doors shut) | proprotor pylons tilt forward (conversion), rotors | pintle door gun appears, recoils, flash, smoke | ammo can carried from the cabin to the door gun | (bank kept) | V-280 conversion; door gunner; the fast-rope from both side doors is its own deploy12 set, played only while it ropes men down (vtoljoin12) |
| a_cg_sensor_drone (58 px; 4/8, unarmed) | ducted fan turns, sensor ball slews | fan, body tilt, gust roll | - | - | (bank kept) | V-BAT ducted fan |
| a_cg_shade_dart (122 px; 3/6, unarmed) | hover: lift fans spin under the open louvres | cruise: jet plume flickers, gust roll and bob | - | - | (bank kept) | SPRINT fan-in-wing (fans in hover, jet in cruise) |
| a_cg_watch_rotor (198 px; 3/4/3/2) | rotor and tail rotor turn, nose sight and chin gun slew | rotor, nose-down cruise | chin gun recoil, flash, smoke, links and cases falling | ammo bay door opens, gun to stow elevation | (bank kept) | AH-64E M230 chin gun |

## Known limits

- Sheets grew. `g7.bytes` (C.packed_bytes) is now over the class budget for apc, medevac hook, qrf vtol (already over
  before), seismic crawler, suit cage truck, ward coach, watch rotor, heavy mech (already over before) and light mech.
  The contract's per-set frame maxima are respected; the g7 byte budget is not re-checked by the ANIM12 check.
- Some muzzle flashes (heavy mech cannon, light mech, spider) are kept small so they stay inside the approved cell.
- `turn_l12` / `turn_r12` direction against the game's turn sign, and the frame timing in game, were not checked in game.
