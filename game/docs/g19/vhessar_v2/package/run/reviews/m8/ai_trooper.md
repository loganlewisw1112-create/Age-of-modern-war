# ai_trooper (Lattice Trooper): M8 independent review (r8d, two-key; I built none of it) - 2026-12-11

**Verdict: ACCEPT with notes** (0 REJECT findings, 10 notes). All four ORCH-referred items are ruled not a defect: the 10 pauldron
screen-horn cells, death frames 2-5, the facing-1 bolt stream and the facing-0 missile trail. One watch item for the owner preview: N2.

Inputs: concept `sheets/ai_trooper_m8_concept.png`, doc `$G/docs/g18/vhessar_v2/ai_trooper.md`, model `tools/art/g18_vh2_ai_trooper.gd`.
The model's mtime is 12:18:38 and it is byte-equal to `scratch/s10c_ai_trooper_final.gd`. Both predate the builder sweep (13:03) and the build
(sheets 13:04-13:08, `scratch/s10c_pipe_ai_trooper.status`: every step exit 0). Handoffs s10b.md / s10c.md, board seq 340, 357, 360, 365, 427.

## Re-run numbers (mine vs builder)
| Check | r8d (this review) | Builder s10c (evidence/m8) | Match |
|---|---|---|---|
| verify | `VERIFY ai_trooper PASS checks=179` (reviews/m8/ai_trooper-verify.log) | PASS checks=179 | yes |
| 3D sweep `scratch/s10c_sweep.gd` from $G (s10c_pipe.sh line), rc 0, 46 s | 336 cells, 34 fail cells: walk 2, rifle_burst 4, cover_brace 4 (all scrhorn, pauldron parts 81/89/95, 0.5-0.6 px), death 24 (scrhorn 24, horn 2: f4 r0 +0.13 m, f5 r0 +0.60 m). Strut 0, bore 0, legvis 0 in every set. leg_vis_min 0.48 living (walk), 0.20 death (reviews/m8/ai_trooper-sweep.log, -sweep.json) | the same per-set lines, 47 s | yes: the JSON is equal after dropping `secs` (eye block included) |
| eye `scratch/s10_eye.py` | 672 cells, 0 flags (reviews/m8/ai_trooper-eye.log) | 0/672 | yes: the log is identical |

The sweep's horn and scrhorn checks DID run for this unit. Each row carries `horn.crown` and `scrhorn.crown_px`, and death f4-f5 r0 give real 3D horn hits.
So the 0 for overdrive_volley, idle and disrupted is a measured 0, unlike the Ravager and Stalker (no `head` tag there). Max bore dot: rifle_burst 0.75,
overdrive 0.79 and cover_brace 0.74 in the sweep rows, all below 0.8.

## Rulings on the ORCH-referred items
1. **Pauldron top tier, 10 screen-horn cells (seq 427): ACCEPT as not a horn read.** The cells are walk f2 r2 and f6 r0, rifle_burst f1-4 r0,
   and cover_brace f2-3 r0 and r2.
   - Seen at @2x x2 next to 1x x4 for all 10 cells (`reviews/m8/ai_trooper-pauldron_cells-2x_k2.png`, also the top-left of `ai_trooper-r8d_flagged_A.png`).
   - The flagged part is the broad, rounded top of one pauldron plate. It stands about level with the hunched head's crown, 0.5-0.6 px above it, which is about 1 px at @2x.
   - At 1x there is no point, no taper and no upward prong. The silhouette top is one continuous blocky mass of head and pauldrons. Its brightest mark is the flat grey team plate.
   - It is single per cell (one side flags), so it is not a pair.
   - Faithful: the approved FRONT panel shows layered pauldrons rising to head height on both sides.
2. **Death f2-5 (24 scrhorn cells, 3D horn f4 r0 and f5 r0): ACCEPT as false positives.** Seen in the builder crops `scratch/s10c_death_fp_f2.png` .. `f5.png`
   (pasted on the right of `reviews/m8/ai_trooper-death-2x_r01234567+builder_fp_f2-5.png` and the lower left of `ai_trooper-r8d_flagged_A.png`),
   and in my death @2x rows 0-7 (`ai_trooper-r8d_flagged_B.png`, left).
   - The body tips forward and lies down. The flagged parts are the pod, pauldrons, arms and a foot (sweep worst strings `[pod]`, `[arms]`, parts 81/89/97/15) of a body that is falling or lying.
   - There is no standing head to have a horn: the crown is 0.09-0.98 m in f4-f5.
   - Nothing thin stands up from the lying mass in any facing.
   - The dropped rifle in f2-3 swings out to the side. It is not a leg-like stick; the sweep's strut_worst_reach is -0.1 px, so it does not fail.
3. **FX: bolt stream in facing 1 (rifle_burst f2-4, overdrive_volley f3-6): ACCEPT as not a strut read.**
   - Crops: `ai_trooper-FX_cells-2x_k2.png` (rifle_burst r1 f3 and overdrive r1 f5 at @2x x2), and the 1x x2 sheets.
   - It is a 1 px bright venom-green straight beam with a bolt head. It leaves the muzzle at the hip and runs down-left at about 35 deg below horizontal.
   - It ends in the air at knee-to-shin height, about 9-11 px at 1x above the feet line by eye on the crop, and about 15 px at 1x to the left of the feet.
   - The legs are dark, armoured and near vertical with clawed feet. The beam is glowing, thin, angled and never touches the ground, so it reads as fire toward the viewer, not as a leg.
   - Doc note: the doc's "down to about foot level" overstates the reach.
4. **FX: dotted missile trail rising over the head, overdrive_volley facing 0 f3-6: ACCEPT as not a horn read (watch item, N2).**
   - Crops: `ai_trooper-FX_cells-2x_k2.png` (overdrive r0 f4 and r0 f5), and `ai_trooper-overdrive_volley-1x_x2.png` / `-2x_r01234567.png` row 0.
   - It is a single dashed green-and-dark line. It starts at the right edge of the head crown and rises about 20 deg from vertical.
   - It grows over the frames: short in f3, about 5 px above the crown in f4, about 12 px in f5-f6. The topmost opaque pixel moves y32 → 27 → 20 → 20; see the "body crown" column of `ai_trooper-r8d_fx_measure.log`, which counts the trail as body.
   - The sweep's scrhorn is 0 in these cells, so the trail is just outside the 0.35 m head column.
   - Why it is not a horn: it is glowing, dashed FX, not body-coloured armour. It is not paired. It extends and flies off within 4 frames (about 0.44 s at 9 fps).
     The approved OVERDRIVE VOLLEY panel itself shows dotted missile trails at head level.
   - The ledger rule (seq 365) puts FX-only reads to the reviewer, and this is consistent with r8c's ruling on the Viper rotary bolt streak.
   - It is the closest thing to a horn in the unit, though: at 1x it can look like a thin antenna on the head for 2 frames.
   - Facing 7 f4-6 has the same trail at about 50 deg from vertical (`ai_trooper-FX_cells-2x_k2.png`, overdrive r7 f5). That is diagonal, like the Viper R1 50-56 deg "spear held out" cells, so it is not a horn.

## Findings (all notes)
1. **Note (evidence): every re-run matches** (table above). The scrhorn/horn checks ran for this unit, so the 10 pauldron cells and 24 death cells are real
   measurements, and they are ruled above.
2. **Note (horn watch item): overdrive_volley facing 0 f4-f6 missile trail** (ruling 4). If the owner preview reads it as an antenna, the builder fix is to launch the missile flatter (MSL_P).
   The goal is that in facing 0 the trail leaves the head area at 45 deg or more from vertical.
   - The doc says yaws below 2.2 rad cross the head column in facing 5 or 7 (`scratch/s10c_c2.out`, `c4.out`), so MSL_Y has no room to change.
   - Not a REJECT.
3. **Note (bolt streams beside the head, facings 4-5):** rifle_burst r4/r5 f2-4 and overdrive r4/r5 f3-6. The beam rises about 40-45 deg from vertical from the
   shouldered muzzle beside the head, with its tip up to about 14 px above the crown (r5 f5).
   - It is a single continuous glowing beam from the muzzle, not attached to the head and not paired, so it reads as fire, not a horn.
   - Crops: `ai_trooper-FX_cells-2x_k2.png` (overdrive r4 f5), `ai_trooper-rifle_burst-1x_x2.png` rows 4-5. @2x of rifle_burst r4/r5 was not enlarged (NOT_EXECUTED).
4. **Note (faithful / signature read):** the overdrive pod swing-up does not read at 1x or @2x 1:1 in any facing, and the missiles leave outboard and back.
   - Facings 3-4 f4-6: a dotted trail runs down-back to knee height behind the legs (`ai_trooper-gun+guard_cells-2x_k2.png`, overdrive r3 f5; `ai_trooper-FX_cells-2x_k2.png`, r4 f5).
   - The concept panel has the pod popping over the shoulder and missiles going forward.
   - Both changes are ORCH-directed (seq 360 b) and listed in the doc's Known weaknesses.
   - The dotted trail is not a strut read: it is dashed glow, outside the leg line, and ends in the air.
5. **Note (team colour):** verify PASS, but team is thin. Minimum team-mask px per frame at 1x, by facing 0-7 (r8d_tools.py `team`):
   | Set | Facings 0-7 |
   |---|---|
   | idle | 4/4/4/5/4/9/6/5 |
   | walk | 4/5/4/5/6/5/5/6 |
   | rifle_burst | 5/5/6/6/6/4/6/6 |
   | overdrive_volley | **3**/5/4/5/5/5/4/**3** |
   | cover_brace | 7/6/8/6/7/9/5/5 |
   | disrupted | 6/10/4/9/8/6/9/**2** |
   | death | 4/4/4/4/4/5/**3**/5 |
   - The verifier checks only idle frame 0 and the move cycle, so it passes. Idle facings 0, 1, 2 and 4 sit exactly on the 4 px floor.
   - The grey team plates are visible as small patches on the pauldron tops and forearms in all 8 facings (crops in `ai_trooper-r8d_flagged_A.png` / `_B.png`), but the team read is weak.
6. **Note (single eye / face at 1x):** no single eye anywhere. Eye check 0/672, and by eye in every frame of the 7 sheets.
   - At 1x the 7-lens + 2-slit array resolves to 1-3 green specks on the dark wedge head. It never shows one dominant round lens.
   - The brightest marks near the head in facings 0-2 are the flat grey team plates on the pauldron tops, which are not round and not lit.
   - The face does not read as a lens array at 1x (scale; the concept's IN-GAME SCALE panel looks the same).
7. **Note (defense):** cover_brace drops into a deep crouch with the rifle braced and holds, and that does read.
   - The forearm wall plate does not read as a distinct shield at 1x, or at @2x in facing 1 (`ai_trooper-gun+guard_cells-2x_k2.png`, cover_brace r1 f3).
   - The concept's COVER BRACE panel shows a clear sigil plate.
8. **Note (wind-ups at 1x):**
   - rifle_burst f0-1: the shoulder raise is visible in facings 3/7 and subtle in 0-2. The core flare is a few px.
   - overdrive_volley f0-2: core vent flare specks only; the pod rise is not visible (N4).
   - The firing frames read clearly in both sets.
   - disrupted reads close to idle plus sparks, because the slump was removed (ORCH seq 360 a; the doc lists it).
9. **Note (guns @2x):** the rifle reads as a real long weapon at @2x x2. It is shouldered, with a long banded barrel, bronze rings, muzzle glow and the bolt stream
   (`ai_trooper-gun+guard_cells-2x_k2.png`, rifle_burst r3 f3, r7 f1). The glowing plasma-coil bands of the approved rifle panel are muted to a few green px. It is not a toy gun.
10. **Note (doc truth):** the doc's status section still lists the 10 pauldron cells as "Not yet fixed" and gives "Next: PD_Z 0.12-0.15". ORCH seq 427 has since
    ruled them bulk class for review (ruling 1), so the status section is stale. The bolt-stream reach is overstated (ruling 3). Sets table vs manifest: see the appendix line.

## What I looked for, and what I found
- **Horn (anything above the head), every frame of 7 sets x 8 facings at 1x x2:** nothing body-coloured stands above the head in any living frame. The pauldron
  plates are level with the crown (ruling 1). In FX: the facing-0 missile trail (ruling 4, N2), the facing 4-5 bolt beams (N3), and the facing-7 trail is diagonal (ruling 4).
- **Strut / extra leg:** sweep strut 0 in all sets. Worst reach: overdrive -1.7 px, disrupted -3.2 px, death -0.1 px (dropped rifle, out to the side by eye).
  The FX in facing 1 (ruling 3) and the low trails in facings 3-4 (N4) end in the air, so neither is a strut read.
- **Single eye:** N6. Bore dot max 0.79.
- **Faithful:** wedge android head, V-chest, layered pauldrons, digitigrade clawed legs, long rifle, black-green armour with bronze trim and venom-green glow,
  grey team plates: all match the approved sheet. Departures are the ORCH-directed pod and missile changes (N4), the muted rifle coils (N9) and the weak wall plate (N7).
- **Scary, not toy, at 1x:** a hunched, armoured, broken silhouette (pauldrons, rifle, clawed digitigrade legs). It is dark and muddy on a mid-grey ground
  (the shared M8 note), and the bronze reads orange-brown. Not a round or cute blob.
- **Death:** tips forward and lies flat in facings 0-4 and 7, and settles into a low heap seen from behind in facings 5-6. It holds, and the glow is out in f4-5.
- **Team colour:** N5.

## Crops and logs (all in /home/claude/vh18/v2/reviews/m8/)
- Logs: ai_trooper-verify.log, ai_trooper-sweep.log, ai_trooper-sweep.json (with the eye block), ai_trooper-eye.log, ai_trooper-r8d_fx_measure.log.
  The last one is a partial measurement: its glow filter does not separate the dark trail dashes, so only its topmost-pixel heights are used (ruling 4).
- 1x x2 sheets, every frame and every facing, as read: ai_trooper-idle+cover_brace+disrupted-1x_x2.png, -walk+death-1x_x2.png, -rifle_burst-1x_x2.png,
  -overdrive_volley-1x_x2.png. The singles are also saved.
- @2x, as read: ai_trooper-overdrive_volley-2x_r01234567.png, ai_trooper-r8d_flagged_A.png, which holds the pauldron cells, the builder death crops and the FX cells
  (also saved alone as -pauldron_cells-2x_k2.png and -FX_cells-2x_k2.png), and ai_trooper-r8d_flagged_B.png, which holds death @2x rows 0-7 and the gun and guard cells
  (alone: -death-2x_r01234567.png, -gun+guard_cells-2x_k2.png).
- Tools: r8a_tile.py (sheets, @2x rows), r8d_tools.py (stack, team count, head and full cell crops).

## NOT_EXECUTED
- ai_trooper-rifle_burst+cover_brace-2x_r01234567.png was built but NOT read (budget). rifle_burst and cover_brace were judged from the 1x x2 sheets plus the
  enlarged cells: rifle r0 f1-4, r1 f3, r3 f3, r7 f1 and cover r0/r2 f2-3, r1 f3.
- @2x enlargement of rifle_burst r4/r5 f2-4 (rising beams) and of idle, walk and disrupted (only the flagged pauldron cells).
- The contact sheet, preview GIFs and the builder composite scratch/s10c_visual_read.png were not viewed. The palette guard was not re-run.
- A numeric FX-to-feet / FX-to-crown measurement was attempted, but the method did not separate FX from body. The distances above are read by eye from the crops.
- SUMMARY_r8d.md was not written (single unit; the summary is in the final report).
- Appendix (r8d call 30): doc sets table vs manifest: sets ['idle', 'walk', 'rifle_burst', 'overdrive_volley', 'cover_brace', 'disrupted', 'death'] mismatch [] cell {100} {(50, 66)} hold_last {'idle': False, 'walk': False, 'rifle_burst': True, 'overdrive_volley': True, 'cover_brace': True, 'disrupted': True, 'death': True}
