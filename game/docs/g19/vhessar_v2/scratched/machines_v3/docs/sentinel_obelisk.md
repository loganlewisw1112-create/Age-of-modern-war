# Sentinel Obelisk (Vhessar v2, machine redesign 3: hovering anti-air obelisk)

Anti-air, 5.6 m (shot list `size_m`). Measurements from b2's scene dump:
- Hovering: 3.6 x 4.0 m, top 5.92 m, lowest plate 1.10 m.
- Planted tower: top 7.45 m, lowest solid 2.12 m, field-stake ring of radius 2.5 m on the ground.

Sprites are built from the approved model in `/home/claude/vh18/v2/sheets/sentinel_obelisk_v3_concept.png` (owner approved
2026-12-10 23:07, "approved"). The look is unchanged except for the s8 sprite tweaks listed below.

Traces to the "Machine redesign 3 interview" in `SPEC_v2.md`:
- MQ1: a hovering AI construct with a ground shadow and a broken venom field ring. In every set except death, the lowest solid point
  is at least 0.68 m up. Planted, the tower holds 2.12 m clear.
- MQ2: an upright crystal lattice at the core. Never one round eye.
- MQ3: 10 separated plate shards on fields, with venom arcs from the lattice to every emitter:
  - 4 tall pylons
  - a 3-shard capstone
  - a 3-shard collar
- MQ4: anti-air that roots in place. ORCH default: the pylons lock upright into a tall tower, and the collar fires field-spikes into
  the ground. The spikes are crystal stakes, never legs.
- MQ5: the AA hardware on the pylons, asymmetric:
  - a 6-tube missile pod and a 4-tube missile pod
  - 2 ion flak pods
- MQ6: worn black-green alloy, bronze edges, venom light.
- MQ7/MQ8: the coiled-serpent sigil on two pylons, with invented runes on the main plates.
- Team enamel (`K.CLOTH`): two pylons, the front cap shard and (s8) the rear collar shard.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Hover bob. Every shard drifts on its own phase (bob plus a slight radial drift), the lattice pulses and turns, and the field arcs re-seed (flicker) |
| move | move | 8 | 10 | yes | Hover glide: nose down, pylons tucked, the collar streams behind on a one-period wave. Roll sway and double-rate bob; seamless loop |
| plant | signature | 8 | 8 | no | The coil-up (the v1 set id is kept). The pylons lock upright into the tower, the cap and the lattice rise and the collar flattens into a ring. From frame 4 the collar fires six field-spikes as crystal darts with light streaks. They embed as stakes in a broken venom anchor ring, and the lattice flares as they land. It holds locked |
| aa_fire | attack | 6 | 10 | no | Planted. Frame 0: half lock, with the hardware swinging up. Frame 1: wind-up, with the pylons locked out, the hardware pointing skyward, the tubes opening, the lattice flared and a charge orb. Frames 2-4: the missiles ripple out of the pods and climb, and the ion flak pods flash and spin while their bolts streak up and burst. Frame 5: recover |
| uproot | move | 6 | 8 | no | The spikes pull out and vanish over the first 2 frames. The tower unlocks and settles back into the loose hover. Ends in the hover pose |
| bulwark_field | defense | 4 | 6 | no, holds | Planted. The pylons step out and a hexagonal field wall of venom rings and vertical arcs rises round the tower. Plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the fields flicker (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0.14). The plates drift apart, sag and tilt off true but still float (lowest point 0.68 m). The lattice stutters (`flick`) and dims, and sparks jump. It holds |
| death | death | 6 | 8 | no | The fields fail: the plates drop, staggered and accelerating, and scatter on the ground. The lattice drops, cracks and goes dark. It ends still for 2 frames |

Cell 124 x 160 px at 1x, pivot (62, 134) at the obelisk axis on the ground. Union extents over every set, frame and facing at 1x and @2x
(`scratch/s8_extent.py`):
- left/right 47 px (death scatter)
- up 125.5 px (the aa_fire missiles and flak bursts)
- down 21 px (the stake ring and the death scatter)

That leaves margins of at least 5 px. The old cell was 228 x 200.

Parts (shared `tools/art/g18_vh2_ai_lib.gd`, ORCH-owned, unchanged):
- `lattice`, `plate`, `field_arc`, `hover_shadow`
- `missile_tubes`, `flak_pod`, `missile`, `beam`, `muzzle_flash`
- `crystal`, `charge`, `sparks`, `fallen`

Effects (skipped on the body pass, `K.FX`): flak bolts and bursts, missiles in flight, muzzle flashes, the anchor ring, the bulwark
wall, the ground field ring, and sparks.

Sprite changes by s8 (M7), within the approved look:
- **Lattice in every facing.** The pylon set is turned -22.5 deg (`PYR`) and the pylons are 1.0 m wide (was 1.2 m). Before, the
  lattice was hidden behind a diagonal pylon in about half the 8 facings. Note that rows 1 and 5 also carry the 0.36 rad head twist of
  `V7.row_yaw`. The lattice now shows through a gap in all 8 facings, hovering and planted. The weapon assignment and the asymmetry are
  unchanged (`ws` keeps each weapon's side offset).
- **Idle drift.** Every shard drifts on its own phase (`bph`).
- **Field-stakes.** The sweep flagged the stakes as leg-like: at 1x they were 0.75 m upright plus a 0.5 m spark, and they lined up
  under the tower. They now stand 0.5 m, lean 0.3 m outward, and carry a short 0.25 m spark that leans out.
- **EMP sag.** The body drops 0.2 m (was 0.4 m) and the plates drop 0.06-0.2 m (was 0.1-0.35 m), so the hover gap stays visible
  (0.68 m, was 0.35 m).
- **aa_fire effects.** The flak bursts climb to 1.6-5.0 m along the bore (was 2.2-7.4 m) and the missiles climb 1.0-3.7 m (was
  1.2-5.8 m), so the effects fit a 160 px cell.
- **Team on the rear collar shard.** After the pylon turn, the verifier counted too little team colour through the move cycle in
  facings 4 and 6 (1-2 px). With the rear collar shard enamelled, the minimum is 10 px in move and 9 px in idle.
- All of these are ORCH defaults (builder).

Sweep (`/home/claude/vh18/v2/scratch/s8_sweep.py`, all sets, frames and facings at 1x and @2x;
`/home/claude/vh18/v2/reviews/m7/sentinel_obelisk_sweep.png` and `.txt`):
- **Hover.** 0 flags. The model's lowest solid point per frame (`scratch/s8_hover.gd`) is:
  - idle 0.94 m
  - move 1.09 m
  - plant 1.27 m rising to 2.12 m
  - aa_fire 2.12 m
  - uproot 2.12 m falling to 1.10 m
  - bulwark_field 2.12 m
  - disrupted 0.68 m
  - death 0.13 m on the ground
- **Legs.** 250 flags. They are the collar emitter fangs (green glass), the short leaning stakes and the darts in flight, with a
  visible gap below the tower; reviewed by eye, they are not legs after the stake fix. The flags in bulwark_field are field-wall arcs.
- **Single eye.** 0 flags.
- **Horns.** Not applicable (no rider).

ORCH defaults (builder): the tweaks above, no root motion, and fps values as in the table.

Files:
- `tools/art/g18_vh2_sentinel_obelisk.gd`
- `docs/g19/vhessar_v2/sentinel_obelisk/`: sheets at 1x and @2x with masks, icon, manifest, contact sheet, and `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/m6/sentinel_obelisk-{build,guard,preview,verify}.log`
