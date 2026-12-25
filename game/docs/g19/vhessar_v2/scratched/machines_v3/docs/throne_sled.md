# Throne Sled (Vhessar v2, machine redesign 3: hovering command dais)

Command dais, 7.1 m (shot list `size_m`; 7.3 m prow to rear, top 6.6 m, lowest plate 1.06 m in the neutral pose, from b2's scene
dump). Sprites are built from the approved model in `/home/claude/vh18/v2/sheets/throne_sled_v3_concept.png` (owner approved
2026-12-10 23:07, "approved"). The look is unchanged except for the 1x readability tweaks listed below.

Traces to the "Machine redesign 3 interview" in `SPEC_v2.md`:
- MQ1: a hovering AI construct. Nothing touches the ground; it casts a ground shadow and has a broken venom field ring. In every set
  except death, the lowest solid point is at least 0.77 m up (measured from the model, see Sweep).
- MQ2: the command lattice (hexagonal master crystal, geode ring, strut cage) floats in an open well at the front of the deck. It is
  never one round eye.
- MQ3: 16 separated scale-plate shards on fields, with venom arcs in the gaps:
  - 6 deck plates and 2 keel plates
  - the seat, the sigil backrest and 2 armrests
  - a vault of 4 broad lames over the throne, with 2 hooked fang shards on its lip
  - They lock open to fire, float out into the arena, and close down to ward.
- MQ4: the command role is kept. The seated Hierarch (current v2 look, Q2/Q4/Q10) uses `K.predator` with the
  `g18_vh2_armour_lib` power armour, a torn dark mantle, a huge hood and a bronze circlet. He has no horns. Aura.
- MQ5: two twin-barrel ion turrets, one front-left and one rear-right (asymmetric).
- MQ6: worn black-green alloy, bronze edges, venom light.
- MQ7/MQ8: the coiled-serpent sigil on the top lame and on the backrest, with invented runes on the main plates.
- Team enamel (`K.CLOTH`): prow, both side decks, the front and rear lames, and the mantle strips.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Hover bob. Every shard drifts on its own phase (bob plus a slight sideways drift). The lattice pulses and turns, the field arcs re-seed (flicker), the Hierarch breathes (body bob), his head nods and his hood breathes |
| move | move | 8 | 10 | yes | Hover glide: nose down, vault tucked back, side decks drawn in. The rear quarter plates and the rear keel stream behind on a one-period wave. Roll sway and double-rate bob; seamless loop |
| sun_disc | attack | 6 | 10 | no | Venom ion lance (the v1 set id is kept). Frame 0: half lock and the Hierarch starts to point. Frame 1: wind-up, with the vault fanned open, the prow lifted, the side decks braced, the lattice flared and a charge orb. Frames 2-3: the lance fires and both turrets flash and fire. Frame 4: the lance thins. Frame 5: recover |
| ritual_stage | signature | 8 | 8 | no | The deck plates float out flat into a ring arena round the throne and the vault lifts. The lattice rises into a column of light rings, and the arena and aura rune rings spread on the ground. The Hierarch raises both arms. It holds for 2 frames, then returns |
| aura_ward | defense | 4 | 6 | no, holds | The vault closes down over the throne, the deck rims tilt up into a bowl and a dome cage of venom meridians rises. Plays once and holds |
| disrupted | disrupted | 6 | 8 | no, holds | EMP: the fields flicker (glow 0.05 / 0.4 / 0.05 / 0.22 / 0 / 0.14). The plates drift apart, sag and tilt off true but still float (lowest point 0.77 m). The lattice stutters (`flick`) and dims, and sparks jump between the emitters. The Hierarch sags with his arms down. It holds |
| death | death | 6 | 8 | no | The fields fail: the plates drop, staggered and accelerating, and scatter on the ground. The lattice falls, cracks and goes dark. The Hierarch topples forward off the falling seat (kit `predator` fall) and lies on the ground with his mantle flat. It ends still for 2 frames |

Cell 204 x 128 px at 1x, pivot (102, 92) at the dais centre on the ground. Union extents over every set, frame and facing at 1x and @2x
(`scratch/s8_extent.py`):
- left/right 92 px (the sun_disc lance)
- up 83 px (the ritual_stage lattice column)
- down 27.5 px (the ritual arena ring)

That leaves a margin of at least 8 px. The old cell (164 x 142) was too narrow for the lance.

Parts (shared `tools/art/g18_vh2_ai_lib.gd`, ORCH-owned, unchanged):
- `lattice`, `plate`, `field_arc`, `hover_shadow`, `ion_turret`
- `beam`, `charge`, `muzzle_flash`, `sparks`, `fallen`

The Hierarch's armour is `g18_vh2_armour_lib.armour` and `ground_ring` (read-only).

Effects (skipped on the body pass, `K.FX`): lance, muzzle flashes, aura and arena rune rings, light-column rings, ward dome, ground field
ring, and sparks.

Sprite changes by s8 (M7), within the approved look:
- **1x rider readability.** At 1x only (`K.HD` false), the hood is 18% wider and flared to at least 0.9 in living poses, the circlet uses a
  brighter bronze (236, 190, 104), and the vault radius is 0.2 m larger, so the hood clears the vault lip. @2x is unchanged from the
  concept. ORCH default (builder).
- **Idle drift.** Every shard drifts on its own phase (`bph`, a bob plus a sideways drift) instead of one shared offset. The Hierarch
  breathes (`hier.bob`).
- **Sprite lance length.** The lance is 6 m (5.5 m on the first firing frame), not the concept's 9 m, so the cell stays 204 px wide.
  ORCH default (builder).
- **Death.** The Hierarch topples forward off the seat (kit `fall`, `fall_dir` -1, with the body lifted to rest on the ground). Once he
  has toppled the lap drape goes, and the back mantle lies flat. Before this change, mantle shards pierced 2.2 m below the ground in the
  fallen pose.

Sweep (`/home/claude/vh18/v2/scratch/s8_sweep.py`, all sets, frames and facings at 1x and @2x;
`/home/claude/vh18/v2/reviews/m7/throne_sled_sweep.png` and `.txt`):
- **Hover.** 0 flags. The model's lowest solid point per frame (`scratch/s8_hover.gd`) is:
  - idle 1.02-1.10 m
  - move 0.93 m
  - sun_disc 0.96 m
  - ritual_stage 0.91 m
  - aura_ward 1.06 m
  - disrupted 0.77 m
  - death: on the ground from frame 3, as intended
- **Legs.** 57 flags, all false positives: faint dark hover-ring or shadow segments on the ground.
- **Single eye.** 0 flags.
- **Horns.** 269 flags, all false positives: the bronze lips of vault lames seen edge-on, and the approved circlet rods down the hood
  sides. No horn.

ORCH defaults (builder):
- the lance length and the 1x rider tweaks above
- the Hierarch survives the EMP (he sags) and topples at death
- no root motion
- fps values as in the table

Files:
- `tools/art/g18_vh2_throne_sled.gd`
- `docs/g19/vhessar_v2/throne_sled/`: sheets at 1x and @2x with masks, icon, manifest, contact sheet, and `preview/*.gif`
- Evidence: `/home/claude/vh18/v2/evidence/m6/throne_sled-{build,guard,preview,verify}.log`

Fix (M7 review, fixer f5, 2026-12-11): rev-h REJECT 1 (lattice hidden at facing 5). The occluder was the seated Hierarch, not the backrest/lames (measured: narrowing the backrest and raising the rear lame changed nothing). The command lattice now floats 1.1 m above the deck rim, 0.6 m further forward (body LCB 1.75/0/1.2) and 31 % larger (LS 0.92), so it shows above/beside the rider from behind. Visible lattice px at 1x, facing-5 minimum per live set (flat-magenta diagnostic, `F5_LATDIAG=1`): before 3-8, after 38-72 (every facing >= 38). 1x rider: s8's 1.18x hood width / 0.9 flare floor reverted to 1.0x / 0.65, and the kit hood's bright green back plus its two false eye-marks (they merged into one dark oval: a one-eyed read at f4/f6) are darkened / dropped at 1x in the throne file (`_hood_1x`; kit unchanged). sun_disc k3 beam length 6.0 -> 5.3 (the moved lattice pushed the lance out of the 1x cell at f3/f7). move: pitch -0.17 and trail 1.8 per frame (nose-down tuck, rear plates stream further, vault tucks harder). Live frames keep a dim field ring (disrupted k0/k2/k4 had none). Compare: `reviews/m7/throne_sled_fix_compare.png`; sweep: `reviews/m7/throne_sled_fix_sweep.png` (0 unreviewed).
