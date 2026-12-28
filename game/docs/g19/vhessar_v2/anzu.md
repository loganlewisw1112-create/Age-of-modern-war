# Anzu (Vhessar v2, war-beast, the only living flyer)

Winged serpent-raptor, 5.2 m perched tail fan to tongue (shot list size_m; wingspan ~8.1 m, frill top 3.3 m). Owner-
approved concept sheet `docs/g19/vhessar_v2/sheets/anzu_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59).
Traces to: SPEC_v2 row and Q12 A (one serpent bloodline, the Anzu silhouette kept: broad eagle-shaped wings with
fingered tips, raptor talons, a fanned tail - rebuilt as torn scaled membrane on bone spines, a bone-blade tail fan and
a frilled viper head on a serpent neck; NO horns), the 12:52 Shedu redesign look bar (torn membranes, jagged keel and
crest, exposed ribs, scars, layered fang rows, raw gullet; darkened venom palette, acid only in eyes, venom and the
shriek), Q1 A (slit pupils, forked tongue), Q5 A (v1 slot and set ids kept; the only living flyer). Shot-list brief:
perches on the ground when idle; storm shriek = sonic cone that stuns aircraft sensors (drawn as acid shock rings).
The model is the approved one; M4 added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| perch | idle | 4 | 4 | yes | perched on the ground, wings folded like a torn cloak: breathing, frill breathes, tongue flicks, wings stir, head turns, tail sways |
| takeoff | move | 6 | 9 | no | crouch; wings raised; the first downbeat throws it off the ground in a dust blast; climbing beats with the talons hanging, then tucked; airborne at 2.5 m |
| fly | move | 8 | 10 | yes | wing-beat loop in the air (2.6 m up): upstroke, downstroke, the body lifting on the downbeat, talons tucked, tail fan steering |
| land | move | 6 | 9 | no | gliding in; wings flared back to brake, talons swung down; settling beats; touchdown in a dust blast; wings fold |
| dive_strike | attack | 6 | 10 | no | hovering high on an upstroke (wind-up); folds into the stoop; plunges head and talons first; talons strike (acid burst); rakes through with a bite and venom; climbs away |
| grapple | attack | 6 | 9 | no | swoops in low; talons thrown forward (wind-up); clamps the target (acid burst); mantles the wings over it and bites (venom); shakes it; lets go and lifts |
| storm_shriek | signature | 6 | 8 | no | rises into a hover; wings drawn up and head pulled back (wind-up); wings flung open, jaws wide; the shriek rolls out as acid shock rings that spread out and away |
| wing_shield | defense | 4 | 7 | no (holds) | the wings wrap forward and down round the body, head tucked behind them, frill flared; holds the last frame |
| feral | feral | 6 | 10 | yes | network cut: thrashing wild on the ground (one hop), wings flailing, neck whipping, frill flared, jaws snapping with venom, tail fan lashing, eyes blazing (acid flares), dust |
| death | death | 6 | 7 | no | struck (rears, wings flung up, jaws split); staggers; collapses forward; crashes rolled onto its side with the torn wings sprawled, dust; ends lying still; eyes fade to dark |

Parts: keeled ribbed torso with scars, raptor legs (thigh quills, heavy talons, raised sickle claw), serpent neck with
crest, frilled viper head (two pairs of slit acid eyes, fang rows, forked tongue, frill), dorsal crest, torn scaled
membrane wings on bone spines with leading-edge barbs and wrist hooks, serpent tail with a bone-blade fan, spiked bronze
collar, trophy skull; team colour = collar bib, wrist bands and streamers, tail-root band (team mask). FX (FX pass
only): shriek shock rings, dust blasts, acid bursts at the talons, venom spray, blazing eye flares.

Cell 140 x 132 at 1x (280 x 264 @2x), pivot (70, 103): sized from the measured extents of every frame of every set in
all 8 facings (left/right 66 and up 99 px round the pivot, set by the spreading shriek rings over the hover; down 24 px)
plus a margin. Flight altitude is drawn in the sprite (the pivot stays the ground point under the body).

ORCH defaults (builder): fly altitude 2.6 m and dive start 2.9 m inside the sprite (no root motion); takeoff and land are
one-shot moves (loop false) and fly is the looping move; new pose keys roll (death fall, thrash), glow (eyes), dust /
burst / venom (effects), seed; the shriek rings (already in the approved model) now draw only in the FX pass; fps
values.

Files: `tools/art/g18_vh2_anzu.gd` (model, `_fx`, `sets()`), `tools/art/g18_vh2_beasts_a_lib.gd` (viper_head glow
parameter, effect helpers); `docs/g19/vhessar_v2/anzu/` (sheets 1x/@2x + masks, icon, manifest, contact sheet,
preview/*.gif).
