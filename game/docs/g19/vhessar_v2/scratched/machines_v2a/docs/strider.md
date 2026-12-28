# Strider (Vhessar v2, fast skirmish serpent-machine)

Fast skirmish war-serpent, 7.3 m (shot list `size_m`, from fang tip to stinger; 5 m along the body). Sprites are built from the approved
model in `sheets/strider_v2_concept.png` (owner approved 2026-12-10 15:59). The look is unchanged. Traces to:
- SPEC_v2 section 2: it sidewinds at speed, with a two-fang blade prow and a pulse lance. Phase dash. No legs; the v1 blade-legs are removed.
- Q3 A / Q13 A: serpent-forged hull, slithers on belly plates, no legs, no boxes, no single eye (two slits per side plus a twin brow pair).
- The Lancer vocabulary from the 12:52 redesign (Q7 to Q11): blade-plate rings over cable musculature, venom conduits, a small blade hood, a mind core glimpsed through slits, worn black-green alloy with tarnished bronze.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Hood breathing, prow shut (scissor beak), slight sway and head scan, the venom light pulses |
| stride | move | 8 | 12 | yes | Sidewinder loop at speed (the approved SIDEWIND pose): the wave travels one full period toward the tail over 8 frames, hood folded flat, head low and swaying |
| blade_cut | attack | 6 | 12 | no | Wind-up: the hood-prow rears and flares and the fangs scissor wide open. Strike: the fangs snap shut with two crossing jagged venom cut-arcs. The arcs sweep on through the follow-through, then recover |
| pulse_lance | attack | 6 | 10 | no | Wind-up: the hood-prow rears and flares, and the ringed lance extends under the skull. A pulse beam with shock rings fires and peaks, recoils, and the lance retracts |
| phase_dash | signature | 6 | 12 | no | The hood flares (wind-up), the body flattens, then it dashes with 3 glowing afterimages of its plates strung out behind it, plus speed streaks. The afterimages dissolve and it recovers |
| light_guard | defense | 4 | 8 | no, holds | Rears, flares the hood (prow stays shut) and throws up a fan of 7 venom-light blades in front; plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the hull sags, the head slumps low but stays level with the prow shut, the hood folds. Conduits, core and brow slits flicker dark (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0). Sparks jump off the plates; it holds dark |
| death | death | 6 | 8 | no | The head drops to the ground and lies level with the prow shut, the hood folds back, the hull settles and the glow fades. Ends lying still |

Fix (M5 review): rev-a rejected the sprites (machine rule, no legs): at 1x the two-fang prow splayed into a Y under the body and read as two clawed legs with bronze feet (facing 1 in idle, stride, disrupted f2-5, death f3-5), and as a three-toed foot in death facings 0 and 2. Fixed by fixer f1: in `machines_lib.head()` the prow (Strider-only path, `c.prow`) now points forward and closes into a scissor beak, level (no downward component), and `a.fang` opens it sideways only; `fang` is 0 in every set except blade_cut. disrupted and death keep the head level on the ground (th/hang/aim) with the jaw almost shut (0.08) instead of nose-down with the prow splayed. Before/after: `/home/claude/vh18/v2/reviews/m5/strider_fix_compare.png`.

Cell 184 x 110 px at 1x, pivot (92, 60). Measured with `scratch/s1_bbox.gd` over every frame and facing (beams, afterimages and guard included) plus a 4 px margin.

Parts: shared machines lib (`g18_vh2_machines_lib.gd`) with these calls:
- hull (20 plate rings, team plate every 3rd ring)
- core hump (k 0.55)
- jaw-gun head (hk 0.5, brow slits, no fang cannons), two-fang blade prow, pulse lance
- 2-layer small blade hood (outer bottom blade = team)

Effects (skipped on the body pass, `K.FX`): cut-arcs, pulse beam and rings, afterimages and streaks, guard fan, EMP sparks.

Pose keys added for M4. The defaults leave the approved look unchanged:
- `bl`: beam length.
- `sweep`: cut-arc sweep.
- `gn` / `gd`: number and spacing of the afterimages.
- `guard`: the light-guard fan.
- From the lib: `sag`, `spark` / `sseed`, and a dark glow level below 0.12.

ORCH defaults (builder):
- The sprite pulse beam is 5 m long, not the 7 m of the concept sheet, to keep the cell size reasonable.
- light_guard has no concept pose. It is a fan of venom-light blades thrown up before the flared hood, in the same blade language.
- No root motion.
- fps values as in the table.

Files:
- `tools/art/g18_vh2_strider.gd` and `tools/art/g18_vh2_machines_lib.gd`
- `docs/g19/vhessar_v2/strider/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/strider/`
