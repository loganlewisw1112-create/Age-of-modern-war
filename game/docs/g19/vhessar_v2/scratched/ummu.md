# Ummu (Vhessar v2, beast, brood-queen)

Brood-queen and living siege nest, 16.9 m (shot list size_m; meta nose-to-tail extent, about 17 m along the body, 7.4 m
across the legs, hide about 4.2 m at the hump, frill crest 5.3 m, banner tip 7.7 m). The biggest Vhessar beast:
- a bloated serpent body on three pairs of short pillar legs, ribs pressing through the stretched hide, scars;
- a jagged bone keel and flank spines;
- rows of egg sacs glowing acid-green through splits in the hide along both flanks;
- a crest of bone-spine frills with torn membrane on the head and down the neck;
- the bloodline's cavernous four-section split jaw, with fang rows, raw gullet, forked tongue and two pairs of slit eyes.

She hatches Ugallu. Traces to:
- Q12 A: one serpent bloodline, Ummu-Hubur silhouette kept. Frills replace the v1 horn tiers; NO horns (Q10 A).
- 12:52 redesign: horror war-beast at the approved Shedu bar, darkened venom palette, acid only in eyes, venom and sacs.
- Q5 A: the v1 sets are kept (crawl, bite, hatch, protective_curl).
- Q8 A: venom marks the prey.
- Brief: war-fittings kept minimal (a living siege nest). Team colour is the war-banner on the hump plus cloth on the
  chains and flank strips.

The owner approved the concept sheet (`/home/claude/vh18/v2/sheets/ummu_v2_concept.png`) on 2026-12-10 at 15:59. The
sprites use its poses as key frames.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 5 | yes | breathing: the egg sacs pulse out of phase, the crest frill breathes, the head sways and the split jaw works (tongue shows), the tail sways, the banner stirs |
| crawl | move | 8 | 8 | yes | slow pillar-leg walk: the three leg pairs step in a wave, gait phase j/8 (seamless). Body and tail sway, head held low, banner streaming |
| bite | attack | 6 | 10 | no | rears. Wind-up: the neck coils back, the four jaws part and the crest flares. Lunges with the jaws split wide and venom spraying (FX). The jaws slam shut, she recoils (venom hangs), recover |
| hatch | signature | 8 | 8 | no | the flank sacs swell and pulse, she rears into the concept hatch pose, the sacs burst one after another (raw cavities, torn skin, slime FX). A hatchling pushes out of a sac, five hatchlings drop wet to the ground beside her flank and run; she roars over them |
| protective_curl | defense | 4 | 8 | no (hold) | wraps into a C round the brood with the jaws out and the crest flared, three hatchlings sheltered inside the curl; holds the guard |
| feral | feral | 6 | 10 | yes | network cut: thrashing, the head whips side to side, the jaws snap and fling venom (FX), the crest is flared, the flank spines and plates bristle, the legs stamp in dust (FX), the sacs pulse hard, the tail lashes |
| death | death | 8 | 8 | no | recoils rearing with the jaws wide, staggers, the legs buckle, she slumps onto her belly, the head crashes down in dust (FX), a last tail twitch, lies still. Eyes and egg sacs fade to dark |

Parts: serpent body (`B.body`: hide, bone plates, keel, bronze spikes, belly scutes), chains with team cloth (trophy skulls
at @2x), neck frill sail, ribs, flank spines, split-jaw head (`B.split_head`, eye glow), pillar legs (`legs`), egg sacs
(`sac`: pulse, glow, burst), war-banner (`B.banner`, team), flank cloth strips (team), Ugallu hatchlings (`B.hatchling`).
FX (FX pass only, M4): venom sprays and drips, birth-slime spray, dust.

Readability at 1x (M4): the bloated mass, crest, sacs, banner and legs already read at 10 px/m. Only the sub-pixel scar
lines and the trophy skulls on the chains are dropped at 1x (`K.HD` false). @2x and the concept look are unchanged.

ORCH defaults (builder):
- Fps values.
- Hatchlings land 3.6 to 5 m from the centreline on the sac flank, kept close to the body so every facing fits the cell.
  The concept spread them out to 6.9 m.
- Five sacs burst (ids 1, 2, 3, 12, 14, as in the concept).
- The banner stays lashed upright in death.
- In death the eye and sac glow fade to the near-black hide colour.

Size: CELL 322 x 200 (1x, 10 px/m), PIV (161, 121). Every set fits all 8 facings with a margin of 8 px or more.

Files: `tools/art/g18_vh2_ummu.gd` (`sets()`, `keys` animation layer over `keys0`, sac pulse/glow, hatchling spill);
`tools/art/g18_vh2_beasts_b_lib.gd` (`split_head` glow, body bristle, FX-gated venom/spray, warm STONE);
`docs/g19/vhessar_v2/ummu/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif); evidence
`/home/claude/vh18/v2/evidence/ummu/`.
