# Strider (Vhessar v2, fast skirmisher, machine redesign 3: hovering AI construct)

Small, sleek hovering AI construct, fast skirmisher. Shot list `size_m` 7.3 m; the approved model measures 6.4 m prow
to tail, 3.3 m across the edge-blades, top 3.52 m (meta `scenes/strider/meta.json`, neutral pose: x -2.93..3.46 m,
y -1.67..1.67 m, top 3.52 m). Sprites are built from the approved model in `sheets/strider_v3_concept.png` (owner:
"approved", 2026-12-10 22:55, board seq 194). The look is unchanged. Traces to the machine redesign 3 interview
(SPEC_v2.md, 21:02-22:14):
- MQ1: it hovers. Nothing touches the ground; the lowest shard sits 1.22 m up at rest, with a cast ground shadow and a
  broken venom field ring under it. No legs, wheels, tracks or feet.
- MQ2: the same crystal-lattice mind as the Lancer at 0.78 m cage radius, open above the prow so it reads from every
  facing. Never one round eye.
- MQ3: 11 separated shards on bronze field emitters with venom arcs in the gaps: prow blade, two mandible fangs, two
  hooked edge-blades, two sigil scales, dorsal blade, keel, two tail slivers.
- MQ4 + ORCH default: role kept: fast ion skirmisher with a phase dash.
- MQ5 + ORCH default: a 2.5 m pulse lance (ion barrel, 3 coils, muzzle prongs) slung under the prow between the
  mandibles. The edge-blades swing forward as scythes for blade_cut (builder b1).
- MQ6: worn black-green alloy, bronze lips, venom-green light.
- MQ7/MQ8: the coiled-serpent sigil on both dorsal scales; invented bronze rune glyphs, lit green on the prow and dorsal
  blade.
- Team colour (ORCH default, builder): enamel bands on the prow, the dorsal blade and the left tail sliver.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 6 | 6 | yes | Hover bob (+-0.09 m). Each shard drifts on its own phase (+-0.04 m sideways, +-0.09 m up/down), slight sway, the lattice pulses (0.15..0.65) and turns, the field arcs re-seed every frame (flicker) |
| stride | move | 8 | 12 | yes | Fast hover glide: nose down (pitch -0.16), shards tucked (spread -0.4), banking roll +-0.14, the tail slivers stream and flick one full period over 8 frames, shards drift at half the idle amplitude. Seamless loop |
| blade_cut | attack | 6 | 12 | no | Wind-up: the edge-blades swing out on their roots, rising up and raked back mid-swing, and lock forward as scythes, the lattice flares (f0-f1). Strike: the scissor sweep with torn venom cut-arcs (f2-f4). Recover (f5) |
| pulse_lance | attack | 6 | 10 | no | Wind-up: the mandibles part, the prow lifts, the edge-blades brace, the lattice flares and the charge gathers (f0-f1). Fire: the ion pulse with a jagged shock ring travelling down the beam, recoil (f2-f3). Recover (f4-f5) |
| phase_dash | signature | 6 | 12 | no | Tucks and flares (f0), smears forward into venom-glass afterimages of its shards strung out behind (f1-f3), re-forms (f4-f5) |
| light_guard | defense | 4 | 8 | no, holds | The edge-blades close forward and cross above the front of the lattice, both rising and raked forward, the dorsal scales tuck, the prow pulls back; plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the fields flicker (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0.14), the shards drift apart, sag and tilt but still float (lowest shard 0.62 m), the lattice stutters and dims, sparks. Holds the last frame |
| death | death | 6 | 8 | no, holds | The fields fail, the shards fall and scatter on the ground, the lance drops, the lattice drops, cracks and goes dark. Ends lying still (last 2 frames equal) |

Cell 216 x 108 px at 1x, pivot (108, 74). Measured by s7 with a probe render (cell 240 x 170) over every frame of every
set in all 8 facings, at 1x and @2x, effects included: extents from the pivot L 104 / R 103.5 / up 69.5 / down 30 px
(pulse_lance sets the size), plus a 4 px margin.

Parts: lattice mind; 11 shards built with `AL.plate`; pulse lance (`AL.ion_cannon`, 3 coils); field arcs between the
lattice and the emitters and between the tail slivers. Effects (skipped on the body pass, `K.FX`): beam and shock
ring, charge, cut-arcs, phase afterimages, sparks, hover field ring.

Sprite pose keys (M7, s7):
- `breath` + `bt`: per-shard drift on its own phase round the loop phase (idle at 1.0, stride at 0.5).
- Existing keys from b1: `spread`, `lock`, `blade`/`sweep`/`slash`, `guard`, `phase`, `trail`/`ph`, `sag`, `fall`,
  `flare`, `pulse`, `glow`, `spin`, `flick`, `charge`, `beam`/`bl`/`pring`, `recoil`, `spark`/`sseed`, `aseed`, `fwd`.

ORCH defaults (builder):
- The sprite pulse beam is 6 m long; the game projectile carries the range.
- Hover field ring 3.9 x 2.0 m radii, centred 0.3 m ahead of the lattice (b1 sheet: 3.4 x 1.9 m at the lattice). Sweep
  fix: with the nose down in stride and phase_dash, the prow tip sat on the ring line in the near-diagonal facing.
- No root motion. fps values as in the table.

Sweep (s7, `scratch/s7_sweep.py`, all sets x 8 facings x frames at 1x and @2x): hover gap above the ground field ring,
leg-like narrow vertical elements under the body, single round bright blobs. Contact image with a verdict per flag:
`/home/claude/vh18/v2/reviews/m7/strider_sweep.png`. True 3D clearance of the lowest body face (FX off,
`scratch/s7_minz.gd`): idle >= 1.06 m, stride >= 1.00 m, blade_cut >= 1.20 m, pulse_lance >= 1.10 m, phase_dash
>= 0.96 m, light_guard >= 1.09 m, disrupted >= 0.62 m, death 0.09 m (on the ground, by design).

Fix (M7 review, fixer f4, 2026-12-11): rev-g REJECT findings 1-2 (strut reads, Hard rule 1). blade_cut f0 (r3, r7) and
f5 (r6, r7): the straight lerp swung each edge-blade through a flat sideways pose that points at the camera in the side
facings and reads as a dark strut to the ground ring; the blade now lifts on its root while it swings (sin bump, 0.85 up
and 0.35 back at mid-swing, none at rest or at the locked scythe), so it rises out and up and never points below the
hull. light_guard f1-f3 (r3, r7): the blade cross was edge-on vertical from the side; the blades now cross above the
front of the lattice (centre 1.05 m ahead, 0.72 m up), both rising (0.5, -+0.8, 0.3) with the face turned forward-up,
so the side views show diagonals above the hull bottom. Only blade_cut and light_guard changed; every other sheet is
pixel-identical to the pre-fix copy. Side effect: light_guard facing-4 min team px 5 -> 15 (note 4); disrupted facing 1
(5 px) unchanged. Sweep (`scratch/f4_sweep.py`, every set x frame x facing at 1x and @2x; thin protrusions below the
body near the ground, dark spikes, drops below the idle hover baseline), every flag checked by eye:
`/home/claude/vh18/v2/reviews/m7/strider_fix_sweep.png`; before/after: `/home/claude/vh18/v2/reviews/m7/strider_fix_compare.png`.

Files:
- `tools/art/g18_vh2_strider.gd` (uses the frozen shared lib `tools/art/g18_vh2_ai_lib.gd`)
- `docs/g19/vhessar_v2/strider/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/m6/strider-{build,guard,preview,verify}.log`

Fix 2 (M7 re-review rev-i, ORCH): the locked scythes in blade_cut pointed forward-out almost level, so in the 2:1 sprite projection a blade pointing toward the camera drew down onto the ground ring (blade_cut f1, facing 2: a strut read). The scythes and the crossed light_guard blades are now raised (rise at least 0.51 x their level length), so no blade projects below its root in any facing. Measured on the 1x sheets: no blade_cut frame drops below the idle hull bottom of its facing (max 1 px); light_guard f1 drops at most 3 px (facing 3, a transition frame).
