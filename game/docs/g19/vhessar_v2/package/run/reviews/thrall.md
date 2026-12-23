# M5 review: thrall (reviewer rev-a)

**Verdict: ACCEPT with notes**

Inputs: `sheets/thrall_v2_concept.png`. Crops: `reviews/m5/thrall_comp_p0.png`, `thrall_zoom1x.png`. Verifier re-run: `reviews/m5/thrall-verify.log` = `VERIFY thrall PASS checks=157`.

| # | Item | Looked for | Found |
|---|---|---|---|
| 1 | Faithful | lean hunched labourer, no hood, ragged bone-spine frill, bone-slat basket, bone-and-stone mattock, slave collar, team rags on both arms and loin | Basket on the back, stone-headed mattock, lean hunch, team rags (idle 4x). Matches the sheet. |
| 2 | Scary | | Basket slats, mattock and tail break the outline; lean, long-armed; mamba palette as approved. Not a blob. |
| 3 | Size | 2.3 m hunched | Verifier height check PASS; taller than the trooper even hunched. |
| 4 | Bristling frill | Thralls use the frill instead of a hood | tool_swing f1: jaw open with pale spines round the neck, but the frill is only a few px at 1x (`thrall_zoom1x.png` tiles 1-2). See note 1. |
| 5 | Fangs @2x | | tool_swing facing 3 @2x f0-f1: red open jaw with fang pixels. The tongue is not separable. |
| 6 | Wind-up | | tool_swing f1 mattock overhead, f2-f3 the pick bites the ground with chips. build f1/f3/f5 overhead, f2/f4/f6 hammer, the stepped block rises with venom light. |
| 7 | Defense / death | | cower crouches small and holds. death ends down and still. Facing 1 is foreshortened toward the camera (tile 5), so it reads less clearly as lying than facing 3 (tile 6). |
| 9 | Horns | | None. The back facings 4-5 show the basket and an uneven frill, no paired spikes. |
| 10 | Team | | 8-18 px per facing (rags), present in all 8; 8 px in facing 2. |
| 11 | Doc | | Table = manifest; ORCH defaults flagged. |
| 12 | Verifier | | PASS. |

## Findings
1. (note) The bristling frill in the wind-up is barely visible at 1x. `thrall_tool_swing.png` f1, facings 1 and 3: only a few pale spine pixels round the neck. The sheet's "frill up, hissing" reads mainly from the open jaw.
2. (note) death facing 1 last frame (`thrall_zoom1x.png` tile 5): the body lies along the screen vertical, so at 1x it can read as standing. The mattock flung out sideways helps.
3. (note) Team colour is 8 px in facing 2.
