# Oracle-speaker (Vhessar v2, Hierarch caste, voice to the machine minds)

The Oracle-speaker is the Hierarch-caste speaker to the machine minds. It stands 3.27 m to the hood crown and 3.44 m when reared in the AI link (shot list size_m 3.27).

- **Body:** apex-predator body with a cobra hood, forked tongue, slit acid pupils, long fangs and long hooked claws.
- **Robe:** a long dark robe in two layers of torn panels, slit for the legs and the tail, under a torn mantle. A carved bone pectoral hangs on a bronze chain, with bone-bead cords and armlets.
- **Hood:** a HUGE hood (1.75 m x 1.15 m) veiled in torn dark cloth with a bone-bead fringe. A bone-bead veil hangs across the face under the cowl, and the acid eyes burn from its shadow.
- **Mind-shard:** a crystal mind-shard (mind-core glass) is grown into the left palm, with venom-light veins up the wrist. Two counter-rotating rings of glyph light orbit that hand.

It traces to these owner answers:
- Q1 A: apex predator.
- Q2 A: size.
- Q3 A: machine minds.
- Q4: dark robe and torn mantle.
- Q7 A: palette.
- Q10 A: huge veiled hood, NO horns.
- Q11 A: every unit bites. The bite is on the concept sheet but is not a sprite set (see below).

The sprites follow the owner-approved concept sheet `oracle_speaker_v2_concept.png` (approved 2026-12-10 15:59). The shot-list brief text mentions a gold slit-mask and gold rings. The approved sheet has none of that: it shows a bone-bead veil, acid eyes and acid/crystal glyph rings. The sprites follow the approved sheet (no redesign).

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | Shard hand raised. Breathing bob, the huge hood breathes (flare 0.69 to 0.81), tongue flick, head scans. The two glyph rings turn (counter-rotating) round the shard. |
| walk | move | 8 | 10 | yes | Digitigrade gait loop (ph = j/8, stride 0.85). The robe panels swing with the leg on their side. The shard hand stays raised with the rings turning, the other arm swings, the tail counter-sways. |
| script_bolt | attack | 6 | 10 | no | Ready. Wind-up: the hood flares full, the shard hand is drawn back and the rings blaze (orbit 1.4, shard 1.35). Thrust: the bolt of glyph light shoots out (0.45). The full bolt hits with a burst and a glyph ring. The burst spreads and fades. Recover. |
| ai_link | signature | 8 | 8 | no | Rears; the hand rises and the glyph rings expand (orbit 1.6). The venom-light tether reaches out to the link marker (0.15, 0.55, 1.0). Two glyph rings settle on the marker. A pulse runs down the tether twice while the rings turn. It holds the link. |
| veil | defense | 4 | 8 | no (holds last) | Crouches while the dome of glyph light rises round it: meridians, rings, glyph marks and a ground ring (0.3 to 1.0). Holds. |
| death | death | 6 | 8 | no | The knees buckle. It sags onto its knees and slumps forward into a heap under the hood. The glyph rings flare out and die; the eyes and pectoral glyph fade. It ends still. |

## Parts

- **K.predator:** h 3.6, bulk 1.05, hood 1.75 x 1.15 (huge), tail 1.15, hunch 0.2, head 1.3, 7 bands.
- **`g18_vh2_robes_lib`:** robe body, two-layer torn skirt with a team hem band, torn mantle, team stole (front and spine), cord belt, long claws, armlets, acid eyes, hood veil, veiled cowl, mind-shard, glyph rings.
- **Unit file:** pectoral, script bolt, AI-link tether and marker, veil dome.
- **FX (FX pass only, no outline):** bolt, glyph marks, rings, burst, tether, pulse, dome, ground rings, the pectoral's glowing glyph, venom spray.

## 1x readability

Bone-bead cord strings and cord plaques, and the armlet bead bands, are drawn at @2x only. At 1x they are sub-pixel speckle. The hood's bead fringe and the face veil stay at both scales, because they are the Oracle's identity at 1x.

## Team colour

Team colour is on the stole down the chest and spine and on the hem band round the outer robe (team mask). Measured at 1x:
- idle: at least 24 team px per cell.
- walk: 19 in every frame and facing.
- low point: 12 (death).

No 1x widening was needed.

## ORCH defaults (builder)

- **AI-link tether:** the concept has it reaching about 5 m off-panel. In the sprites it ends on an in-cell link marker about 2 m out (glyph rings and a ground ring), which stands for the machine. The game draws the real line to the target. The concept pose in `poses()` is unchanged; `sets()` overrides `link`.
- **Script bolt:** drawn 3.6 m (the concept has 5.5 m), so the cell stays 156 px wide. The bolt is a projectile and its range is set in game.
- **Glyph-ring rotation:** added with the `orot` key.
- **Veil:** plays once and holds.
- **Death:** ends in a slumped kneeling heap, not a full topple. A full forward fall on this rig stands the tail straight up.
- **Venom bite:** the concept's "venom bite" pose is not in the frozen shot list, so it is not shipped as a set. The model keeps the pose key `bite`.
- **fps values.**

## Cell

156 x 88 px at 1x (10 px/m), pivot (78, 64). The width is for the script bolt in the screen-horizontal facings.

## Files

- `tools/art/g18_vh2_oracle_speaker.gd` (sets, build, poses, pectoral)
- `tools/art/g18_vh2_robes_lib.gd`
- `docs/g19/vhessar_v2/oracle_speaker/` (sheets at 1x and @2x with masks, icon, manifest, contact sheet, preview/*.gif)
