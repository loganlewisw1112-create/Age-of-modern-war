# M5 review: mushhushshu (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/mushhushshu_v2_concept.png`. Crops: `reviews/m5/mushhushshu_comp_p0.png`, `_p1.png`, `mush_zoom.png`. Verifier re-run: `reviews/m5/mushhushshu-verify.log` = `VERIFY mushhushshu PASS checks=201`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | viper S-neck, bone-spine frill, lion forelegs, raptor hind legs, scorpion stinger tail, spiked collar, team bib and strips, bone plates | All present. The raised stinger tail with acid bulb, collar, plated flanks and pale talons are visible in idle 4x (p0) and @2x (`mush_zoom.png`). |
| 2 | Scary | | Spined back, stinger and frill break the outline; dark palette with bone. See note 1 on the 1x frill. |
| 3 | Size | 6.7 m | Idle 4.0-5.1 m screen height; the side facings span about 6.5 m tongue to tail. OK. |
| 4 | Frill flare | | bite facing 3 f1: the frill stands up round the open head (`mush_zoom.png` tile 5). |
| 5 | Fangs/tongue @2x | | bite facing 3 @2x f1-f3: open jaw with fangs and acid eyes, venom spray f3. A tongue is not separable at @2x; fangs are. |
| 6 | Wind-up | | bite f0-f1 rear and frill flare, f2 strike. venom_tail f1-f2 the tail arches over the back, f3-f4 spray. gate_pounce f0-f1 crouch, f2-f4 leap, f5-f6 pin with impact ring. |
| 7 | Defense / feral / death | | coil_guard drops low and holds. feral: head thrash, venom drool, tail whip; reads wild. death ends collapsed and still (p1). |
| 9 | Horns | | none. The frill is a radial crest of many spines (@2x facings 3/4). |
| 10 | Team | | 17-29 px per facing on the bib and strips (p1 last row). Present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The frill reads as a rounded cap at 1x. In `mushhushshu_idle.png` facings 4-6, the crest outline is rounded (`mushhushshu_comp_p0.png` idle row). The spines only separate at @2x. It flares well in the attacks.
2. (note) The tongue is not separable at @2x; fangs and acid eyes are. Minor against item 5.
