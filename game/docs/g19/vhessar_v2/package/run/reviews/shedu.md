# M5 review: shedu (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/shedu_v2r2_concept.png` (r2, approved; the rejected r1 was not used). Crops: `reviews/m5/shedu_comp_p0.png`, `_p1.png`, `_p2.png`, `shedu_zoom1x.png`. Verifier re-run: `reviews/m5/shedu-verify.log` = `VERIFY shedu PASS checks=179`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | r2 horror war-beast: hunched quadruped, long clawed forelimbs, split-jaw viper, crown of bone spines, torn bone-spine wings, bone plates with bronze spikes, chains, team war-banner, near-black green with sickly belly | All present at 4x idle (p0): heavy bone-plate saddle with spikes, banner pole, pale talons, long tail, folded spine-wings. No r1 (round/toy) traits. |
| 2 | Scary | | Bone plates and wing spines break the outline in every facing. Gaunt legs, low head, predatory. Dark palette. |
| 3 | Size | 12.2 m | Idle side facings span about 12 m nose to tail; screen height 7.6-10.2 m incl. banner. OK vs the sheet's ~12 m / 4.5 m hump. |
| 4 | Frill/crown flare | | gore facing 1 f1: the spine crown fans round the split jaw. Reads at 1x as a spiky ring. |
| 5 | Fangs/tongue @2x | | gore facing 3 @2x f1-f2: open split jaw with red gullet and fang rows; venom spray f3. |
| 6 | Wind-up | | gore f1 crown flare and jaw split, f2 lunge, f3 venom hit. gate_breaker_charge f0 threat rear, f1-f5 head-low charge with stride dust, f6 impact ring. |
| 7 | Defense / feral / death | | wing_brace spreads the wings and holds. feral: jaws split, venom sprays, the head thrashes up (`shedu_zoom1x.png` tiles 5-6); reads wild. death ends lying on its belly, legs folded (tile 2). |
| 9 | Horns | | No paired upward head spikes in any facing. The crown spines are radial. One crown spine stands alone above the head in gore facing 3 f2, which reads as a spine, not a horn pair. |
| 10 | Team | | The banner is the team area. 35-107 px in facings 0-2 and 4-6; only 13-14 px in facings 3 and 7 (banner edge-on). Present in all 8. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) Team colour is thin in side facings. In `shedu_idle.png` facings 3 and 7, the edge-on banner leaves only 13-14 team px (`shedu_comp_p2.png`, last row). The sheet also puts team colour only on the banner, so this is faithful. A team strip on the saddle cloth would make it read from the side.
2. (note) death facing 1 (`shedu_comp_p2.png`) collapses mostly toward the camera, so the "lying" read is weaker than in facing 3, but the last frames are still and low.
