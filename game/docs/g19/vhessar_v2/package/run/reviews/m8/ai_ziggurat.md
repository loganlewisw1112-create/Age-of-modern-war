# ai_ziggurat (Ushumgal War-Titan) - M8 independent review, r8h (two-key: built none of it)

**Verdict: ACCEPT with notes (0 REJECT findings, 7 notes).**

Inputs: approved r3c concept `sheets/ai_ziggurat_m8r3c_concept.png`; unit doc `$G/docs/g18/vhessar_v2/ai_ziggurat.md`;
sheets `$G/docs/g18/vhessar_v2/ai_ziggurat/` (model md5 492590f5629405baa0e3da7f9e72b0a1 = s13b handoff); handoffs
s13 / s13b; briefs R2 / R3C; board seq 499 (approval), 518 (sweep.gap2), 538 (rider_hidden ruling), 580 (s13b done).
Crop script: `reviews/m8/ai_ziggurat_crops.py` (read-only on the unit; writes only here).

## Checks re-run (two-key)
| Check | Mine | Builder | Match |
|---|---|---|---|
| verify | `VERIFY ai_ziggurat PASS checks=333` (`reviews/m8/ai_ziggurat-verify.log`) | PASS checks=333 (`evidence/m8/ai_ziggurat-verify.log`) | yes |
| 2-set FX sweep (plasma_cannon, artillery_fire; `scratch/s13_sweep.gd`, exact s13b command) | 96 cells, fail_cells 14, all rider_hidden 22 in plasma_cannon; strut 0, rider_horn 0/192, rider_upright 0, single_eye 0, front lens 7 in every frame; artillery_fire 0 fails (`reviews/m8/ai_ziggurat-sweep2.{json,log}`) | `scratch/s13b_sweep2.log` | per-set summary lines identical (diff empty, SW2_IDENTICAL) |
| full sweep (760 cells) | see section "Full sweep" at the end (`reviews/m8/ai_ziggurat-sweep.{json,log}`) | 760 cells, fail_cells 52, all rider_hidden (99 flags: claw_stomp 40, plasma_cannon 22, jaw_crush 18, concept 19) | see end |
| eye check `scratch/s10_eye.py` (on a copy of the builder sweep json) | `S10_EYE ai_ziggurat cells=1376 flag_cells=0` (`reviews/m8/ai_ziggurat-eye.log`, json `reviews/m8/ai_ziggurat-eyebase.json`) | cells=1376 flag_cells=0 | yes |

rider_hidden: only in hood-flared attack frames = by design (ORCH seq 538, owner ZQ7); listed, not a fail.

## What I looked at
- Concept sheet whole (Read of `sheets/ai_ziggurat_m8r3c_concept.png`).
- True 1x idle f0 facings 0-7: `reviews/m8/ai_ziggurat-idle_f0_r0-7-true1x.png`.
- Every frame of every set, 8 facings, at 0.3x of 1x (rows = facings, cols = frames):
  `ai_ziggurat-ov1-idle_pd_walk-1x_x0.3.png`, `ai_ziggurat-ov2-dis_death_undep_garr-1x_x0.3.png`,
  `ai_ziggurat-ov3-plasma_missile_jaw_art-1x_x0.3.png`, `ai_ziggurat-ov4-claw_dismount_siege-1x_x0.3.png`.
- @2x: deck/rider region of idle f0 facings 0,1,2,3,5,7, walk f2 facing 0, rider_dismount f2 facing 7, missile_battery
  f4 facing 2 (`ai_ziggurat-2x-deck_riders.png`); full @2x cells (x0.6) jaw_crush f2 facing 1, claw_stomp f3 facing 0,
  plasma_cannon f2 facing 2, rider_dismount f3 facing 7, death f5 facing 1, artillery_fire f4 facing 5
  (`ai_ziggurat-2x-key_cells-x0.6.png`, also in `ai_ziggurat-2x-key_cells+mast_r1.png`; the bottom row "mast" crops of
  that file missed the mast, the box was wrong: ignore them).
- NOT seen at @2x (budget): attack / signature / death frames other than those listed; @2x of facings 3-7 for
  plasma_cannon, missile_battery, jaw_crush, claw_stomp, siege_deploy, garrison_hatch, death. These were seen only at 0.3x.

## Checklist (looked for / found)
1. **Single eye (front facings 0-2):** looked for a lone round lens, bore or glow. Found a cluster of 4-7 round green lenses
   on the face in idle facings 0-2 (true1x crop) and in jaw_crush f2 facing 1, claw_stomp f3 facing 0, plasma_cannon f2
   facing 2 (@2x); dark lens sockets (cluster) in death f5 facing 1 and disrupted f3-5 facing 1. Sweep front_lens 7 in every
   frame; eye check 0 flags. No single-eye read. See note 4 for the plasma charge orb.
2. **Strut (cannon, claws, tail end near the ground):** the cannon runs along the spine above the head in facings 0-2 and
   rises up and back in facings 4-6 in every set (overviews); no barrel end lands near the feet line. Claws stay on the
   feet. The tail: see note 2 (tail tip at the foot line in back facings, not covered by the sweep).
3. **Legs read as massive mech legs:** 4 thick armoured legs with hex hip drums, knee spurs, 4-claw bronze feet in every
   facing at true 1x; sweep thigh_m_min >= 5.10 m in live sets (builder). In claw_stomp f0-3 facings 3-6 the rear legs
   stretch far back (brace fix) and look long, still plated (ov4), see note 5.
4. **Hood folded at rest / flared in attacks with a wind-up:** folded (no fan above the neck) in idle, walk, point_defense,
   undeploy, garrison_hatch, rider_dismount, siege_deploy, artillery_fire, disrupted, death (ov1, ov2, ov4, ov3).
   Flares: plasma_cannon f1 starts the fan and holds f2-f4, folds f5 (ov3, clearest in facings 4-6); jaw_crush grows
   f0 -> f4, folds f5; claw_stomp fan f1-f3 tall, edge-on f4-f6, folded f7. Wind-up frames present in all three.
   missile_battery: the 0.3 flare is not visible at 0.3x (note 6).
5. **Riders, horn rule:** in the @2x deck crops no rider weapon or arm stands above a rider hood (idle facings 0/1/2/3/5/7,
   walk f2 facing 0); sweep rider_horn 0, rider_upright 0. One non-rider upright: note 1 (mast).
6. **Riders read at 1x:** note 3. At @2x facings 3 and 7 the 4 hoods are countable; at true 1x they read as a bumpy green
   crew strip.
7. **Belly garrison and rider_dismount content:** garrison_hatch f4-f5 small green warriors under the belly in facings 0, 6, 7
   (ov2); rider_dismount f2-f4 figures on the flank / ground in facings 0, 6, 7 (ov4), and 4 riders on the ground between
   the legs at @2x in rider_dismount f3 facing 7, deck empty in f2 facing 7 (`ai_ziggurat-2x-deck_riders.png`).
8. **Scary, not toy at 1x:** true 1x idle: low wide sprawl, plated hull broken by bronze spikes, knee spurs, claw fans,
   spiked tail ridge, dark green and bronze palette; not a round clean blob. Faithful to the approved r3c FRONT / SIDE /
   3/4 / BACK panels (same hull, cannon right of the deck, 7-lens face, tail plates, rear mast).
9. **Team colour:** grey team plates (runtime recolour; same convention as `ai_trooper.md` note 5) on the hull flanks /
   thighs, visible in all 8 facings at true 1x; verify team checks PASS.
10. **Frame-4 shot travel:** note 7.

## Findings (all ACCEPT-level notes)
1. **Rear mast stands above the rider column in facing 1 (not swept).** idle f0 facing 1 @2x: a thin vertical rod with a
   green tip rises above the rider hoods, about 20-50 px (@2x, ~1-2.5 m) left of the rider column
   (`ai_ziggurat-2x-deck_riders.png`, top middle tile). It is the titan's approved rear mast (concept FRONT and BACK panels)
   and not a rider part; `scratch/s13_sweep.gd` applies the gap2 upright check only to rider parts (line 302 "per rider"),
   so this mast is never tested. It is thin and reads as a mast, not a horn, at 1x. ACCEPT; ORCH should rule whether gap2
   applies to titan parts near a rider head. Not checked in walk / attack frames at @2x.
2. **Tail tip lands at the foot line in back facings (strut candidate not swept).** artillery_fire f4 facing 5 @2x
   (`ai_ziggurat-2x-key_cells-x0.6.png`, bottom right): the segmented spiked tail runs down toward the camera and its spike
   ends at / below the hind feet; same in idle facings 4-6 (true1x crop) and siege_deploy facings 4-6 (ov4). The sweep
   strut candidates are cannon, missile cells and side turrets only (`s13_sweep.gd` line 16). It tapers, is centred and
   carries the ridge spikes, so it reads as a tail (and plants as a brace by ORCH default), not an extra leg. ACCEPT.
3. **Riders are hard to read at 1x.** True 1x idle (`ai_ziggurat-idle_f0_r0-7-true1x.png`): facings 3 and 7 show a row of
   small hooded figures (about 10-12 px tall), facings 0-2 a cluster, facings 4-6 mostly hidden by hull and cannon. At @2x
   facings 3 and 7 the 4 hoods are countable. Agrees with the builder (countable only in side facings). It is a faithful
   read of the concept (riders are ~3 m on a 22 m titan, concept SCALE panel), not a toy read; the owner knows they are small.
   ACCEPT, carried as a known weakness.
4. **Plasma charge orb beside the face.** plasma_cannon f2 facing 2 @2x (`ai_ziggurat-2x-key_cells-x0.6.png`, top right):
   a round bright green ball at the muzzle sits just left of the head at face height. The 7-lens cluster is beside it and
   the eye check finds no dominant blob (0 flags), so it reads as a charging muzzle, not a single eye. ACCEPT. Only facing 2
   seen at @2x; facings 0-1 f1-f2 seen at 0.3x (ov3), same orb at the muzzle.
5. **claw_stomp rear-leg stretch.** f0-f3 facings 3-6 (ov4): the brace fix pushes the rear feet far back / out; the rear
   legs look long and the feet slide between f3 and f4. Still plated and thick, no noodle read. ACCEPT (doc known weakness).
6. **missile_battery wind-up is weak; trails stand vertical.** The 0.3 hood flare and opening cells are not visible at
   0.3x (ov3, f0-f2). Missile trails in f3-f5 rise as thin dotted vertical lines in facings 2-6 (FX only; at @2x in
   missile_battery f4 facing 2 they read as a missile and spark trail, `ai_ziggurat-2x-deck_riders.png`). ACCEPT.
7. **Frame-4 shot travel is short after the clip fix.** artillery_fire facings 3 and 5: the bolt head in f4 sits almost
   where it is in f3 (7.5 -> 8.3 m), so the bolt seems to hang for a frame (ov3; @2x f4 facing 5 in the key-cells file, bolt
   just above the muzzle flash). plasma_cannon f4 beam only slightly longer than f3 (6.4 -> 8.0 m) and reaches the cell edge
   in facings 3 and 7 (ov3). It reads as the beam holding, not a defect. ACCEPT (doc known weakness).

## NOT_EXECUTED
- @2x of most attack / signature / death frames and of facings 3-7 for them (seen at 0.3x only, listed above).
- Close @2x of the mast in facing 1 (crop box missed; judged from the deck crop only).
- Contact sheet and preview GIFs, palette guard re-run, team-mask pixel counts.

## Full sweep
full sweep re-run (`reviews/m8/ai_ziggurat-sweep.{json,log}`): cells 760 fail_cells 52; rider_hidden 99 [('claw_stomp', 40), ('plasma_cannon', 22), ('jaw_crush', 18), ('concept:claw_stomp', 7), ('concept:flared', 7), ('concept:plasma_cannon', 5)]. Per-set lines vs builder `evidence/m8/ai_ziggurat-sweep.log`: diff lines 0 (`reviews/m8/ai_ziggurat-sweep-diff.txt`; the builder sweep predates the s13b FX-only change, so plasma_cannon / artillery_fire lines may differ only by FX).
