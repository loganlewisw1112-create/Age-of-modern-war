# Lancer (Vhessar v2, main battle machine, machine redesign 3: hovering AI construct)

Hovering AI construct, main battle unit. Shot list `size_m` 12.6 m; the approved model measures 13.0 m prow to sting,
5.4 m across the flank shards, top 5.93 m (meta `scenes/lancer/meta.json`, neutral pose: x -6.54..6.47 m,
y -2.70..2.72 m, top 5.93 m). Sprites are built from the approved model in `sheets/lancer_v3_concept.png` (owner:
"approved", 2026-12-10 22:55, board seq 194). The look is unchanged. Traces to the machine redesign 3 interview
(SPEC_v2.md, 21:02-22:14):
- MQ1: it hovers. Nothing touches the ground; the lowest plate sits 1.50 m up at rest, with a cast ground shadow and a
  broken venom field ring under it. No legs, wheels, tracks or feet.
- MQ2: a crystal-lattice mind at the centre (hexagonal master crystal, geode ring of satellite crystals, strut cage),
  cold venom green, visible from every facing. Never one round eye.
- MQ3: 21 separated scale-plate shards float round the lattice on bronze field emitters, with venom arcs in the gaps
  and down the tail spine. They lock open to fire, swing into a blade corona (overcharge) and close into an X shield
  wall (defense).
- MQ4: role kept: main battle.
- MQ5 + ORCH default (heavy ion cannon plus missile tubes): a 4.5 m ion cannon (the lance) between two serrated
  mandible plates, a 4-tube missile battery on the left shoulder, and a twin ion turret on the rear right (builder b1).
- MQ6: worn black-green alloy, a bronze lip under every plate, venom-green lattice and ion light.
- MQ7/MQ8: the coiled-serpent sigil on both upper flank shards, and invented rune glyphs in bronze on the main plates
  (lit green on the prow and dorsal fin).
- Team colour (ORCH default, builder): enamel bands on the prow, both lower flanks, the first tail pair and the dorsal
  fin.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 6 | 6 | yes | Hover bob (+-0.12 m). Each shard drifts on its own phase (+-0.06 m sideways, +-0.13 m up/down), the body sways slightly, the lattice pulses (0.15..0.65) and turns, and the field arcs re-seed every frame (flicker) |
| move | move | 8 | 10 | yes | Hover glide: nose down (pitch -0.1), shards tucked (spread -0.3), banking roll +-0.08, the tail spine streams and sways one full period over 8 frames, shards drift at half the idle amplitude. Seamless loop |
| beam_fire | attack | 6 | 10 | no | Wind-up: plates lock (mandibles open and roll up, prow lifts, flanks brace), the lattice flares (f0-f1, charge at the muzzle). Fire: the ion beam lances out with recoil while the missile battery fires in sequence (f2-f4). Recover (f5) |
| overcharge_lance | signature | 8 | 8 | no | Rises 0.6 m, plates lock and the flank shards swing into a blade corona while the charge gathers at the muzzle (f0-f3). The huge beam fires with recoil (f4-f5), thins and the corona eases back (f6-f7) |
| shield_tilt | defense | 4 | 6 | no, holds | The four flank shards close into an X shield wall in front of the lattice, the shoulders and prow fold over it, the tail curls in; plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the fields flicker (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0.14), the plates drift apart, sag and tilt off true but still float (lowest plate 0.61 m), the lattice stutters (flick) and dims, sparks jump off the emitters. Holds the last frame |
| death | death | 6 | 8 | no, holds | The fields fail, the plates fall (staggered, accelerating) and scatter on the ground, the cannon drops, the lattice drops to the ground, cracks and goes dark. Ends lying still (last 2 frames equal) |

Cell 324 x 168 px at 1x, pivot (162, 118). Measured by s7 with a probe render (cell 340 x 240) over every frame of every
set in all 8 facings, at 1x and @2x, effects included: extents from the pivot L 158 / R 157.5 / up 113.5 / down 46 px
(the beam sets set the width), plus a 4 px margin.

Parts: lattice mind (master crystal, geode ring, strut cage, nodes); 21 plates built with `AL.plate` (prow blade, 2
mandible fangs, chin, 4 flank shards, 2 shoulder plates, dorsal fin, keel, turret plate, 3 tail chevron pairs, tail
scale, sting); ion cannon with 5 coils and muzzle prongs; 4-tube missile battery; twin ion turret; field arcs.
Effects (skipped on the body pass, `K.FX`): beam, charge, muzzle flashes, missiles, sparks, hover field ring.

Sprite pose keys (M7, s7):
- `breath` + `bt`: per-shard drift on its own phase round the loop phase (idle at 1.0, move at 0.5).
- `lock`: the opened mandibles now also roll their faces up (sweep fix: edge-on they read as a vertical bronze leg in
  the near-diagonal facing at 1x).
- `corona`: the lower corona blades sweep back (sweep fix: straight down they read as a pole to the ground from the side).
- Existing keys from b1: `spread`, `shield`, `trail`/`ph`, `sag`, `fall`, `flare`, `pulse`, `glow`, `spin`, `flick`,
  `charge`, `beam`/`bl`/`br`, `recoil`, `msl`, `spark`/`sseed`, `aseed`.

ORCH defaults (builder):
- Sprite beams are 7 m (beam_fire) and 8 m (overcharge), not the full range; the game projectile carries the range.
- Hover field ring 6.9 x 2.7 m radii, centred 0.4 m ahead of the lattice (b1 sheet: 6.3 x 2.5 m at the lattice). Sweep
  fix: with the nose down, the prow tip sat on the ring line in the near-diagonal facing.
- No root motion. fps values as in the table.

Sweep (s7, `scratch/s7_sweep.py`, all sets x 8 facings x frames at 1x and @2x): hover gap above the ground field ring,
leg-like narrow vertical elements under the body, single round bright blobs. Contact image with a verdict per flag:
`/home/claude/vh18/v2/reviews/m7/lancer_sweep.png`. True 3D clearance of the lowest body face (FX off,
`scratch/s7_minz.gd`): idle >= 1.26 m, move >= 1.10 m, beam_fire >= 1.25 m, overcharge >= 1.29 m, shield >= 1.40 m,
disrupted >= 0.61 m, death 0.03 m (on the ground, by design).

Files:
- `tools/art/g18_vh2_lancer.gd` (uses the frozen shared lib `tools/art/g18_vh2_ai_lib.gd`)
- `docs/g19/vhessar_v2/lancer/`: sheets 1x/@2x + masks, icon, manifest, contact sheet, `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/m6/lancer-{build,guard,preview,verify}.log`
