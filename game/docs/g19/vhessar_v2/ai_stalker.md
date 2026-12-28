# Fang Stalker (Vhessar v2 M8, AI spider mech, vehicle group)

Vhessar-built AI spider hunter about 5 m across (shot list `ai_stalker`, size_m 5.0). Owner-approved concept sheet
`/home/claude/vh18/v2/sheets/ai_stalker_m8_concept.png` (M8 sheets approved 2026-12-11, 08:37 "approve the rest").
Traces to the M8 interview in `SPEC_v2.md`: AQ1 grounded military mech, super-advanced, carved serpent sigils, glowing
runes, rivets and panels, glowing sensor array, advanced weapons; AQ2 dark black-green armour, tarnished bronze trim,
venom-green glow; AQ3 the armoured lattice core in a dorsal vented hump, flaring on attacks; AQ6 medium hunter, spider
about 5 m across on 8 bladed legs, skitters, pounces, impales with the front legs, tears with fanged mandibles, gatling
plasma turret on its head beside the sensor array (owner 03:32 gun bar: ML.gatling_v2). The model is the approved one
(b8); the M8 sprite stage (s10) added only the sweep fixes listed below and the sprite sheets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | low crouch on 8 legs, body bob, core pulse, head turns, mandibles work, the raised front lances bob alternately |
| skitter | move | 8 | 12 | yes | skittering gait on the leg phase (ph = j/8, stride 1.3 m, alternate legs in opposition), front lances pumping, bob, pitch, yaw sway; abdomen carried raised |
| gatling_burst | attack | 6 | 10 | no | wind-up: crouches, front lances plant, turret barrels spin up and heat; firing (muzzle flash, plasma bolts); full spin; turret tracks; spin-down and recover |
| mandible_tear | attack | 6 | 9 | no | head drops, mandibles splay wide (concept); snap shut with a tear arc; head wrenches side to side with sparks; recover |
| pounce_impale | signature | 8 | 10 | no | coil with the lances raised; launch; airborne with legs tucked and lances high (concept); strike: lances drive down; impale with a hit ring; ring spreads; pull back; recover |
| rear_guard | defense | 4 | 8 | no (holds) | rears up on the hind legs, lances raised crossed, mandibles open, turret slewed aside; holds the last frame |
| disrupted | disrupted | 6 | 8 | no (holds) | legs splay and the body sags, sensor and core flicker and dim, sparks, head droops, turret slews aside |
| death | death | 6 | 8 | no | sags, legs splay out, rolls and drops to the ground, mandibles fall open, glow fades |

Parts: faceted thorax with dorsal sigil plate, overlapping team flank plates, vents, belly plate, the lattice core in a
dorsal vented hump, neck pistons; five-segment armoured abdomen (slope plates, sigil, runes, team segment and rear cap,
bronze spine ridge, lit vents, spiked rear cap, no tail); head with a multi-lens cluster sensor array (never one eye),
cheek plates, fanged mandibles with inner fangs and actuators; ML.gatling_v2 turret on the head's right shoulder;
8 bladed legs (coxa drum, riveted armoured femur, team on the middle pairs, sigil on the lance pair, knee actuator with
bronze spur, piston, cables, tibia with a serrated blade fin and lit rune, bronze ground spike), front pair longer
impaling lances with barbs. FX (FX pass only): muzzle flash and plasma bolts, tear arcs, hit rings, sparks.

Cell 200 x 150 at 1x (400 x 300 @2x), pivot (100, 112), unchanged from b8. Measured 1x vertex extents of every frame of
every set in all 8 facings (scratch/s10_ext.gd): left/right 88 px, up 60 px, down 29 px; all inside the cell.

## M8 sprite-stage changes (s10), all "ORCH default (builder)"
From the M8 3D frame sweep (`/home/claude/vh18/v2/evidence/m8/ai_stalker-sweep.json`, tool `scratch/s10_sweep.gd`);
no feature added or removed.
- skitter, mandible_tear and pounce_impale frames 3-7 carry the abdomen raised (pose key abd 0.4; the approved pounce
  pose already uses 0.35). The rear legs vanished behind the abdomen in the rear-quarter facings (visible share down to
  0.00-0.06 in the first sweep, `scratch/s10_st_sw1.json`).
- rear_guard and disrupted slew the turret aside (gyaw 0.5 / 0.6, rear_guard also levels it, gp -0.45), gatling_burst
  frame 4 tracks 0.25 rad: the rotary barrel bundle pointed its bore at the camera (dot 0.95), a possible single dark eye.
- New inert pose key `mpit` (mandible pitch offset, default 0, unused in the sets) and inert sweep tags in build().

## M8 sprite-stage residue fixes (s10b), all "ORCH default (builder)"
From the s10b sweep (`scratch/s10b_sweep.gd`, a copy of s10_sweep.gd with the same thresholds; explore runs
`scratch/s10b_st1.cand.json` .. `s10b_st3.cand.json`); no feature added or removed, no mandible or head change (ORCH board
seq 327).
- rear_guard and disrupted: the s10 slew alone left the gatling bore facing the camera in facing 0 (rear_guard f0-2, dot
  0.81-0.83; disrupted f2-5, dot 0.86-0.89). A level bore always lands within 22.5 deg of the camera azimuth in one of the 8
  facings (dot >= 0.8 whatever the slew; s10's suggested opposite slew -0.6 lands on facing 1), so the barrels are pitched
  down instead: rear_guard gp -0.45 t - 0.35 (slew 0.5 t kept), disrupted gp -0.45 x min(1, j/2) (slew kept; the turret
  droops as it loses power). Max bore dot over all 8 facings: rear_guard 0.72, disrupted 0.61.
- pounce_impale frame 3 (strike): lance tips at z 0.2 m in the air frame (were -0.45). From behind (facing 5) the right
  lance hid behind the thorax (0.10 visible -> 0.30). Spreading the lances wider made it worse (0.01); the tips still fall
  4.9 -> 1.1 -> -0.3 m over frames 2-4, so the strike still drives down.

## M8 head tag and horn sweep (s10d, s10f)
- s10d: `build()` returns inert sweep tags only (head range, `head_c` = Thead origin, part groups: legs bulk, lances limb,
  thorax / abdomen / turret / turret_cables bulk, mandibles prong, gun_fx / fx fx). No geometry line changed.
- Tag-only proof: idle re-rendered after the change (`scratch/s10e_st/ai_stalker/ai_stalker_idle.png`) vs the docs idle
  sheet: 8 of 960000 pixels differ, max channel delta 4 (`scratch/s10f_st_tagproof.log`, ORCH board seq 477). Render
  noise; the docs output was kept (not rebuilt).
- Horn sweep: `scratch/s10f_sweep.gd` (= s10e_sweep.gd plus one missing-key guard: the s10d tool crashed on a strut flag
  that carries a group; thresholds unchanged) -> `evidence/m8/ai_stalker-sweep.json`: 384 cells (48 frames x 8 facings),
  61 s. Prong class (mandibles): horn 0, screen-horn 0. Hits by group, all sets (cells; 3D horn = metres above the
  crown within 0.35 m of the head, screen-horn = px above the crown in the head column):

| group | class | horn cells | screen-horn cells |
|---|---|---|---|
| abdomen | bulk | 0 | 48 (worst 24.0 px, pounce_impale f3 r1) |
| fx | fx | 1 (worst 0.39 m, disrupted f1 r0) | 50 (worst 20.3 px, disrupted f2 r1) |
| gun_fx | fx | 0 | 3 (worst 10.8 px, gatling_burst f3 r5) |
| lances | limb | 3 (worst 1.19 m, rear_guard f3 r0) | 362 (worst 21.5 px, pounce_impale f1 r7) |
| legs | bulk | 0 | 230 (worst 24.7 px, death f5 r1) |
| thorax | bulk | 44 (worst 0.35 m, pounce_impale f3 r0) | 324 (worst 17.4 px, pounce_impale f3 r1) |
| turret | bulk | 48 (worst 0.62 m, disrupted f2 r0) | 382 (worst 10.4 px, rear_guard f3 r0) |
| turret_cables | bulk | 9 (worst 0.15 m, pounce_impale f3 r0) | 105 (worst 4.3 px, mandible_tear f0 r0) |

- The head gatling turret is the owner's own design (bulk class). Strut: 453 flags in 137 cells, all group mandibles, the
  same count as review r8b, which ruled them not an extra-leg read (`reviews/m8/ai_stalker.md` ruling 1); legvis 0, bore 0,
  leg_vis_min 0.21.
- Crops, worst cell per group with hits (@2x, `scratch/s10f_st_groups_2x.png`): thorax / turret / turret_cables horn
  pounce_impale f3 r0; turret screen-horn + lances horn rear_guard f3 r0; lances screen-horn pounce_impale f1 r7; fx
  disrupted f2 r1; gun_fx gatling_burst f3 r5; mandibles strut pounce_impale f1 r0; abdomen + thorax screen-horn
  pounce_impale f3 r1; legs death f5 r1; turret_cables screen-horn mandible_tear f0 r0.

## Known weaknesses
- Mandible strut read (open, posted to ORCH as a need): the head is slung low and far forward, so in the facing toward
  the camera the mandibles and chin fangs (tips about 0.5 m above the ground) project onto the feet line in nearly every
  frame (first sweep: worst 15.7 px into the band, pounce_impale). Tilting the mandibles up (mpit up to +1.1 rad) only
  brought the worst case to 9.2 px, so a pose tweak cannot clear it without changing the approved head; this needs an ORCH
  / owner call. See the final counts in `evidence/m8/ai_stalker-sweep.log`.
- Mandibles small and bronze reads orange-ish at 1x (b8 notes).
- ORCH decision (board seq 327): the mandibles are the approved concept read and are not changed; the s10b sweep still
  counts them as strut flags (453 flags in 137 cells, all group "mandibles", worst 15.7 px, pounce_impale f1 facing 1).
  The reviewer judges them visually.
- gatling_burst facing 1: the turret aims forward at the target and its bore dot is 0.795-0.80 (just under the 0.8
  threshold, not flagged) in frames 0-3 and 5; the firing frames carry the muzzle flash. Left as the approved aim.

## Files
- Model: `tools/art/g18_vh2_ai_stalker.gd`; libs `g18_vh2_mech_lib.gd` (ML), `g18_vh2_ai_lib.gd` (AL), `g18_vh2_kit.gd`.
- Sprites: `docs/g19/vhessar_v2/ai_stalker/`. Evidence: `/home/claude/vh18/v2/evidence/m8/ai_stalker-*`.
