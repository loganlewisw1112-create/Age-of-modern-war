# Lancer (Vhessar v2, main battle machine, serpent-forged)

Biomechanical war-serpent, 12.6 m (shot list `size_m`; 11 m nose to tail along the body). Sprites are built from the
approved model in `sheets/lancer_v2r2_concept.png` (owner approved all 22 sheets 2026-12-10 15:59). The look is unchanged. Traces to:
Q7 (rings of angular blade-plates over twisted cable musculature, venom conduits glowing between the plate rows, a hood
built from jagged blades), Q8 (front third permanently reared, still slithers), Q9 (jaw-gun head: split skull, jaws drop
to fire the beam from the throat, fang cannons down the sides), Q10 (mind core glimpsed only through slits in an armoured
hump), Q11 (worn black-green alloy, tarnished bronze edges, acid glow only in conduits, slits, throat and muzzles).
Q3 A / Q13 A and the 12:52 redesign: it slithers. It has no legs, no boxes and no single eye (twin slit sensors per side).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Hood breathing (flare 0.27..0.43), slight rear and sway, head scans, the venom light pulses |
| move | move | 8 | 10 | yes | Sidewinder loop: the body wave travels one full period toward the tail over 8 frames; the reared head rides level and bobs slightly |
| beam_fire | attack | 6 | 10 | no | Wind-up: the hood-prow rears, flares to full and the jaws start to drop. Then the jaws open fully, the throat beam lances out and peaks, thins in the follow-through, and the jaws close (recover) |
| overcharge_lance | signature | 8 | 8 | no | The coil braces (coil 0.25 to 0.7) while the hood flares to full. Venom motes converge into a growing orb in the open throat, then the huge beam fires, held for 2 frames with recoil. It fades and the coil eases |
| shield_tilt | defense | 4 | 6 | no, holds | Coils round the core and raises the blade hood as a shield (the approved COIL pose); plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the hull sags onto its belly plates, the head and neck droop, the hood folds and slumps back along the neck. Conduits, core slits, eye slits and throat flicker dark (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0). Sparks jump off the plates; it holds dark |
| death | death | 6 | 8 | no | The reared third topples forward to the ground, the hood folds back, the hull settles, the jaw goes slack, the glow fades to dark. Ends lying still (last 2 frames equal) |

Cell 252 x 158 px at 1x, pivot (126, 106). Measured with `scratch/s1_bbox.gd` over every frame of every set in all 8 facings (beam included) plus a 4 px margin.

Parts: inner spine core and 5 twisted cables; 2 venom conduits; 23 rings of 7 blade-plates plus belly plates and dorsal
fins (team plates on the top centre line, every 4th ring); mind-core hump with 8 slits under bronze vent fins; blade
stinger tail; jaw-gun head (skull wedge, brow blades, 2 x 2 slit sensors, 2 fang cannons, hinged lower jaw with blade
teeth, throat emitter); 2-layer blade hood (outer bottom blade = team). Effects (skipped on the body pass, `K.FX`): beam,
charge orb and motes, EMP sparks.

Sprite pose keys added for M4. The defaults leave the approved look unchanged:
- `th` / `hang`: neck angle override, used for the death topple.
- `sag`: the hull settles.
- `droop`: the folded hood slumps back along the neck instead of hanging down. Without it, the hanging blades read as legs once the neck is low.
- `bl`: beam length in metres.
- `charge`, `spark` / `sseed`.
- `glow` now has a dark level below 0.12, through `gc()`.
- A ground guard stops hood blades from cutting into the ground.

ORCH defaults (builder):
- The sprite beam is 7 m (beam_fire) and 8 m (overcharge) long, not the 12 m of the concept sheet, to keep the cell size sane. The game's projectile carries the real range.
- No root motion.
- fps values as in the table.
- The overcharge's "rings collapse into the lance" (v1 brief) is now the coil brace plus a charge orb, per the v2 rule that the coil braces for the overcharge.
- The throat emitter stays faintly lit with the jaw shut, as on the approved sheet.

Files:
- `tools/art/g18_vh2_lancer.gd` (standalone, not moved onto the machines lib, so the approved look is untouched)
- `docs/g19/vhessar_v2/lancer/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/lancer/`
