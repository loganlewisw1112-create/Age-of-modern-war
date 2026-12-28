# Mushhushshu (Vhessar v2, war-beast)

Hooded dragon-hound of the Ishtar Gate, pack hunter-killer, 6.7 m tongue to stinger (shot list size_m; head ~2.8 m up).
Owner-approved concept sheet `docs/g19/vhessar_v2/sheets/mushhushshu_v2_concept.png` (all v2 sheets approved
2026-12-10 15:59). Traces to: SPEC_v2 row and Q12 A (one serpent bloodline, Ishtar Gate silhouette kept: long viper
S-neck and head, lion forelegs, raptor hind legs, scorpion stinger tail; a frill of bone spines and torn membrane
instead of horns, NO horns), the 12:52 Shedu redesign look bar (horror war-beast: gaunt waist, exposed ribs, scars,
jagged bone crest and plates, layered fang rows, raw gullet, venom strings; darkened venom palette, acid only in eyes,
venom and stinger glands), Q8 A hunt (tongue tastes prey, the stinger spray marks it), Q5 A (v1 slot and set ids
kept). Shot-list brief: gate pounce = long leap onto a lone unit and pins it. The model is the approved one; M4 added
only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing, frill breathes in and out, forked tongue flicks (out, in, out), head sways, tail tip sways |
| prowl | move | 8 | 10 | yes | low stalking gait on the gait phase (ph = j/8, stride 1.0 m), head low and weaving, tail swinging, tongue tasting |
| bite | attack | 6 | 10 | no | ready; wind-up (neck coils back, jaws part, frill flares); strike low and forward with the viper fangs swung out; jaws slam shut with an acid burst; tearing shake with venom; recover |
| venom_tail | attack | 6 | 9 | no | ready; the stinger arches high over the back (wind-up); cocks back, head ducks aside; stabs forward over the head and sprays venom; the spray hangs; recover |
| gate_pounce | signature | 8 | 9 | no | stalking crouch; coiled deep crouch (wind-up, dust); spring; apex 1.25 m up with claws spread and jaws wide, tail streaming; drop; lands pinning the prey under the forepaws (acid burst, dust, shock ring); pinning bite with venom; recover |
| coil_guard | defense | 4 | 7 | no (holds) | drops low, the tail wraps round the front, neck coils back, frill flared, jaws open; holds the last frame |
| feral | feral | 6 | 10 | yes | network cut: neck whipping side to side, frill fully flared, jaws snapping with venom, claws raking, tail lashing and flinging venom, eyes blazing (acid flares) |
| death | death | 6 | 7 | no | hit recoil (head thrown up), stagger, legs buckle, crashes rolled onto its side with dust, tail falls limp round it, ends lying still; eyes fade to dark |

Parts: lean ribbed torso with scars, shoulder and hip bone plates, lion forelegs (bone-plated forearms, hooked claws,
dewclaw), raptor hind legs (bone quills on the thighs, raised sickle claw), long viper S-neck with bone crest, viper
head (two pairs of slit acid eyes, folding viper fangs, fang rows, forked tongue, frill), dorsal crest, barbed stinger
tail with venom bulb and glowing gland slits, spiked bronze collar, broken leash chain, trophy skull, team colour =
collar bib + strips + tail-root cloth (team mask). FX (FX pass only): earth dust, acid bursts, landing shock ring,
venom spray from the fangs, stinger venom spray, blazing eye flares.

Cell 142 x 104 at 1x (284 x 208 @2x), pivot (72, 68): sized from the measured extents of every frame of every set in
all 8 facings (left 64, right 60, up 59, down 29 px round the pivot) plus a margin.

ORCH defaults (builder): the pounce leaps in place (apex 1.25 m, no root motion; the game moves the unit); new pose
keys glow (eyes: 1 normal, >1 blazing, 0 dark), dust / burst / pin / ring / venom (effects), seed; the stinger spray
(already in the approved model) now draws only in the FX pass; death rolls 0.4 rad onto the side with the body at
0.55 m; fps values.

Files: `tools/art/g18_vh2_mushhushshu.gd` (model, `_fx`, `sets()`), `tools/art/g18_vh2_beasts_a_lib.gd` (viper_head
glow parameter, effect helpers); `docs/g19/vhessar_v2/mushhushshu/` (sheets 1x/@2x + masks, icon, manifest, contact
sheet, preview/*.gif).
