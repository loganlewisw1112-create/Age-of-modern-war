# Ushumgal War-Titan (Vhessar v2 M8, AI mega mech, vehicle group)

Serpent war-titan, 22 m long (shot list `ai_ziggurat`, size_m 22.0; internal id kept, ZQ4). Owner-approved concept sheet
`/home/claude/vh18/v2/sheets/ai_ziggurat_m8r3c_concept.png` (owner approved 2026-12-11 23:19, board seq 499: r3 direction
plus the ZQ7 hood fold, r3c). Traces to the ziggurat interview (`$W/ZIGGURAT_R2_BRIEF.md`, `ZIGGURAT_R3_BRIEF.md`,
`ZIGGURAT_R3B_BRIEF.md`, `ZIGGURAT_R3C_BRIEF.md`) and the M8 rows AQ1-AQ7 still in force. The model is the approved one
(r2 z1, r3 z2, r3b z3, r3c z4); the M8 sprite stage (s13) added only the sweep fixes listed below and the sprite sheets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 5 | yes | hull breathes (bob 0.05 m), sensor array pulses, head turns a little, hood folded flat along the neck (breathes +-0.03), tail sways, side turrets yaw; 4 riders seated |
| walk | move | 8 | 8 | yes | sprawl gait on the phase (ph = j/8, stride 2.8 m), body bob, yaw and roll sway, head counter-turns, tail sways opposite; hood folded |
| plasma_cannon | attack | 6 | 8 | no | wind-up: hood starts to flare, iris still shut; charge 0.7 (hood 0.65 flared, bore iris open, cannon elevated 0.17 rad); full charge; shot (muzzle flash, recoil); shot fades; recover (hood folding, iris shut) |
| missile_battery | attack | 6 | 8 | no | wind-up: flank cells crack open (racks 0.35, hood flare 0.3); cells open; salvo 0.2 / 0.55 / 0.9; recover |
| jaw_crush | attack | 6 | 8 | no | wind-up: hood lifts (0.1), head draws back, jaw parts; full flare (hood 1.0), head cocked back, jaw wide; lunge 0.6; bite (lunge 1.0, jaw shut, impact 0.4); impact 0.9; recover |
| claw_stomp | attack | 8 | 8 | no | wind-up: front half starts to rear (0.3, claws 0.2); rears 0.7; full rear, claws spread, hood 0.9; hood 1.0 hold; slam (forefeet down, impact 0.3); impact 0.7; recover 0.5; recover 0.85 |
| siege_deploy | signature | 8 | 8 | no | artillery mode: legs splay and plant, anchor piles drive through the feet, tail plants, body drops 1.2 m, cannon elevates to 0.61 rad (~35 deg); dust hits on frames 4-5 |
| artillery_fire | attack | 6 | 8 | no | deployed: charge 0.5 (iris open), charge 1.0, shot (recoil 1.0), shot 0.5, shot 0.85, settle |
| undeploy | move | 6 | 8 | no | reverses siege_deploy: piles up, legs gather, body rises, cannon lowers to 0.08 rad |
| garrison_hatch | signature | 6 | 6 | no | kneels (gar 0.4); belly hatch opens 0 / 0.5; ramp down, the 5 kit-predator warriors file out (0.25 / 0.6 / 1.0) (ZQ6) |
| rider_dismount | signature | 6 | 6 | no | kneels (gar 0.5); the 4 riders climb down the left flank (dis 0.3), on the flank / ground (0.6), all on the ground (1.0), climbing back (0.62); rises |
| point_defense | defense | 4 | 8 | no | side plasma turrets track (yaw +-0.4, pitch 0.45) and fire (0 / 0.6 / 0.8 / 1.0), sensor flare 0.4 |
| disrupted | disrupted | 6 | 8 | no | sags (to 1.0 by frame 4), glow flickers (0.5 / 0.15 / 0.4 / 0.1 / 0.25 / 0.12), sparks, jaw slack, hood folded |
| death | death | 6 | 8 | no | sags, the body falls and rolls 0.1, glow fades to 0, sparks on frames 0-1, cannon drifts up 0.08 -> 0.22 rad, hood folded |

Parts (approved model): long low armoured hull in a lizard sprawl on 4 massive armoured legs (thick thighs, hip drums,
twin lift rams, clawed 4-toe feet, knee spurs out to the sides), armoured cobra-hood head with the multi-lens sensor-array
face (7 lens clusters, never one eye) and a heavy armoured jaw; cobra hood that folds flat along the neck at rest (7
shingled plates per side, bronze ribs, cheek guards) and flares to attack; heavy armoured faceted tail (brace in artillery
mode); riding deck along the spine with 4 saddles in a row (cantles in team enamel, grab bars, stirrups) carrying the
Viper Tactician, Breacher, Heavy and Marksman; reins from the front rider to bronze bridle rings at the neck root; 10 m
heavy plasma cannon (plasma_cannon_v2) on a riveted cradle right of the deck, bronze iris over the bore (open only while
charging / firing); missile cells (missile_rack_v2) in the flank plates; two side plasma turrets; belly garrison bay with
keel ramp. FX (FX pass only): muzzle flash and bolts, missile trails, impact dust and shock rings, sparks.

Cell 612 x 494 at 1x, pivot (306, 351) (model CELL / PIV, set by the concept builders for the 22 m titan with the cannon
elevated, the reared claw stomp and the riders on the ground).

## Owner rows traced
- **ZQ1 body (serpent war-titan):** lizard sprawl, legs out to the sides, head low and forward, cobra-hood head with the
  sensor-array face, cannon along the spine, missile cells, belly garrison. All sets keep the approved model.
- **ZQ2 (not boxy, scary, strong legs):** thigh thickness in every swept cell >= 5.10 m (sweep `thigh_m_min`); leg
  visibility >= 0.2 in every non-death cell after the s13 brace fix (see sweep).
- **ZQ3 melee:** `jaw_crush` (hood flares, head lunges, armoured jaw crushes) and `claw_stomp` (front half rears, both
  forefeet slam); no tail attack; the tail plants as a brace in `siege_deploy` (ORCH default).
- **ZQ4 name:** Ushumgal War-Titan; id `ai_ziggurat`.
- **ZQ5 riders:** 4 Viper riders seated in a row on the deck, reins to the head; legs x1.35 thicker (LK).
- **ZQ6 belly bay:** `garrison_hatch` keeps the r2 bay and the 5 warriors; `rider_dismount` added for the riders.
- **ZQ7 hood folds at rest:** folded (hood -1) in idle, walk, garrison_hatch, rider_dismount, siege_deploy,
  artillery_fire, undeploy, point_defense, disrupted, death; flares in plasma_cannon (0.65, wind-up frame partly
  flared), jaw_crush (1.0, wind-up 0.1) and claw_stomp (0.9, 1.0 hold frame).
- **ZQ8 (owner approval 23:19, board seq 499, of r3c):** no ZQ8 row was found in the briefs; this doc traces ZQ8 to that
  approval: the sprites must stay faithful to the r3c sheet (only moves / angles below). ORCH default (builder).

## M8 sprite-stage fixes (s13; moves and angles only, no part added or removed)
- Cannon strut (r3c: 61 cells, all facing 1, worst 2.8 px below the hull line): trunnion `TR` z 2.5 -> 2.75 (cradle,
  actuators and rams follow it). ORCH default (builder).
- Rider horn, Viper Heavy (r3c: seated walk f5-7 facing 1 +0.06 m; dismount climb facing 7 +0.37-0.43 m): `RYAW` Heavy
  0.25 -> 0.3; the dismounting Heavy keeps a 0.3 rad yaw offset (`HYAW_OFF`) on the climb and on the ground; the seated
  and dismounting Heavy use its own approved sprite-set pod mount and glaive sling (`viper_heavy` sets(): pod
  (0.3, 0.1, -0.45), sling 0.25). The concept-pose pod stood upright above its hood (ORCH sweep.gap2 upright check, facings
  0-2 in every frame). ORCH default (builder).
- Leg visibility (r3c: 14 cells, claw_stomp 12, jaw_crush 1, flared 1): the rear feet brace forward and out while the
  hood flares or the front rears: `ft += (3.6 * rear, side * 2.0 * max(hood, rear), 0)` (across the 3/4 line of sight).
  ORCH default (builder).
- Disrupted strut (found by the s13 full sweep: f3-5 facing 1, muzzle 2.7 px below the hull line as the hull sags): the
  cannon tips up `elev = 0.08 + 0.1 * sag`. ORCH default (builder).

## Sweep, eye check, verify
Tool `/home/claude/vh18/v2/scratch/s13_sweep.gd` (z4 sweep + ORCH sweep.gap2 upright-near-head check per rider).
Full sweep before the disrupted fix (`scratch/s13_full1_sweep.json`): 760 cells, strut 3 (disrupted only), legvis 0,
rider_horn 0, rider_upright 0, single_eye 0 (7 lens clusters in every front cell), thin_leg 0 (thigh min 5.10 m);
rider_hidden only in the hood-flared attack cells (ZQ7: the flare covers the riders while it attacks).
Final sweep `evidence/m8/ai_ziggurat-sweep.json` (s13 chain, 00:54, on the model with all four s13 fixes): 95 frames,
760 cells, fail_cells 52, all of them rider_hidden flags in the hood-flared attack cells (plasma_cannon 14, jaw_crush 9,
claw_stomp 20, concept poses 9); strut 0, legvis 0 (leg_vis_min 0.21), thin_leg 0 (thigh min 4.72 m in death, >= 5.10 m in
every live set), single_eye 0 (7 front lens clusters in every set), rider_horn 0, rider_upright 0 (`evidence/m8/ai_ziggurat-sweep.log`).
The s13b fx_reach change (below) only shortens / moves shot FX, so the full sweep was not re-run; the FX-judged 2-set sweep
after it (`scratch/s13b_sweep2.{json,log}`) gives the same rows as the full sweep: plasma_cannon strut 0, rider_horn 0/192,
single_eye 0, rider_hidden 22 (fail_cells 14, flare design); artillery_fire fail_cells 0.
Eye check (`scratch/s10_eye.py`, merged into the sweep json under "eye"; `evidence/m8/ai_ziggurat-eye.log`): 1376 cells
(every set, frame, facing, 1x and @2x), flag_cells 0 (no single-eye blob, no orange / red light).
Verify: `VERIFY ai_ziggurat PASS checks=333` (`evidence/m8/ai_ziggurat-verify.log`).

## M8 clip fix (s13b; FX only, frame-gated)
- Verify (04:17) failed 4 checks: clipped cells in plasma_cannon frame 4 facings 3 and 7 (beam ran out of the left / right
  cell border) and artillery_fire frame 4 facing 5 (bolt ran out of the top border), 1x and @2x. Cause: the shot FX length
  grows with `shot`: beam 4 + 12 x 0.7 = 12.4 m, bolt head 3 + 9 x 0.85 = 10.65 m from the muzzle.
- Fix: a new pose key `fx_reach` (m), set only on those two frames: plasma_cannon frame 4 beam 8.0 m (frame 3 stays 6.4 m;
  a 9.0 m first try still clipped facings 3 / 7), artillery_fire frame 4 bolt head 8.3 m from the muzzle with a 2.2 m trail
  (frame 3: 7.5 m, 3.0 m). Absent in every other frame, so every other frame builds as before. CELL / PIV unchanged.
  Model diff `evidence/m8/ai_ziggurat-s13b-model.diff`: the `_weapons` shot branch reads `fx_reach` and the key appears
  only in the plasma_cannon and artillery_fire frame lists.
- Proof: scratch renders (`scratch/s13b_sprite/`) and the final sheets (`evidence/m8/ai_ziggurat-s13b-extents-*.log`):
  no clipped cell; frame 4 minimum margin plasma_cannon 10 px 1x / 19 px @2x (facings 3, 7), artillery_fire 7 px / 14 px
  (facing 5). Frames 0-3 and 5 of both sets differ from the earlier sheets only by render noise (<= 31 px per cell, max
  channel delta 6/255); frame 4 differs (FX).
- Only plasma_cannon and artillery_fire were re-rendered (one Godot run per set, logs appended to
  `evidence/m8/ai_ziggurat-build.log`). The other 12 sets were rendered from the model before this FX-only change (s13 full
  run 00:54 and ORCH resume run 03:27-04:13); their frames carry no `fx_reach` key, so the model change does not alter them.

## Eye read of the sheets (s13b)
Read `ai_ziggurat_contact.png` (scaled to 1500 px) plus 1x idle frame 0 facings 1/3/5/7 (`scratch/s13b_A_contact_1x.png`)
and @2x cells cropped to content (`scratch/s13b_B_2x_cells.png`: idle f0 facings 1/5/6, walk f2 facing 3 and f6 facing 7,
jaw_crush f2 facing 1 and f4 facing 2, claw_stomp f2 facing 0, f3 facing 5, f5 facing 3, rider_dismount f2 facing 1 and f3
facing 7). Looked for, and saw:
- Single eye: the face shows a cluster of 5-7 round green lenses in every front-facing crop (idle, jaw_crush, rider_dismount,
  claw_stomp side view 3 lenses); the death tile shows the same cluster dark. No lone lens or bore seen.
- Strut: the 10 m cannon runs along the spine over the head (idle facing 1, jaw_crush facing 1) and up and back in the
  rear views; no barrel, claw or tail end lands below its root near the ground in the crops.
- Horn on a rider: the riders are small at this crop scale; no part seen standing over a rider head, but a rider-level
  horn read was NOT judged by eye (the sweep's rider_horn 0 is the evidence).
- Legs: 4 armoured legs with orange hex hip drums, knee spurs and 4-claw bronze feet in every crop; rear view (idle
  facing 5) shows all four; no noodle read.
- 4 riders at 1x: in the side views (facings 3 and 7, 1x idle) the riders read as a row of small figures on the deck;
  in facing 1 they merge into one cluster behind the cannon cradle and in facing 5 the hull hides most of them, so I could
  not count 4 separate riders at 1x in those facings. In rider_dismount frame 3 (@2x facing 7) a row of small figures
  stands on the ground under the hull.
- Hood: folded flat (no fan) in idle, walk, rider_dismount; flared as a fan behind the head in jaw_crush f2 and claw_stomp
  f2 / f3 (large fan, rear view), edge-on plate in claw_stomp f5 facing 3.

## Known weaknesses
- While the hood flares (plasma_cannon, jaw_crush, claw_stomp) up to 3 riders are hidden in facings 0-2 (ZQ7 design).
- The rear feet slide forward / out during flared attacks (brace fix); visible as a short step.
- Shot travel is short in the last shot frames (s13b clip fix): plasma beam 6.4 -> 8.0 m, artillery bolt head 7.5 -> 8.3 m
  between frames 3 and 4; artillery_fire frame 4 facing 5 keeps only 7 px (1x) between the bolt and the top border.
- At 1x the 4 riders are countable only in the side facings (3, 7); in facings 1 and 5 they merge or are hidden (s13b eye read).
- The 12 sets other than plasma_cannon / artillery_fire are from the model before the s13b FX-only change (see above).

Files: `tools/art/g18_vh2_ai_ziggurat.gd` (model; s13 and s13b edits above), `docs/g19/vhessar_v2/ai_ziggurat/` (sheets 1x/@2x +
masks, icon, manifest, contact sheet, preview/*.gif). Evidence: `/home/claude/vh18/v2/evidence/m8/ai_ziggurat-*`.
