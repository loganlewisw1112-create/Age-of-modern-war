# M5 review: bashmu (reviewer rev-b)

**Verdict: ACCEPT with notes** (0 REJECT findings, 5 notes)

Verifier re-run: `python3 verify_v2.py bashmu` -> `VERIFY bashmu PASS checks=245` (`bashmu-verify.log`).

Evidence (all in `/home/claude/vh18/v2/reviews/m5/`):
- `bashmu_revb_comp.png`: the one composite, built by `revb_comp.py bashmu`. It holds idle 1x x4 NEAREST in facings 0-7; coil_crush, venom_bite and burst_out at 1x (x2 NEAREST) and @2x, facings 1 and 3; feral, death, tunnel and burrow at facing 1.
- View tiles cut from it: `bashmu_revb_v1.png` to `bashmu_revb_v7.png`.
- Zooms: `bashmu_revb_z_heads1x.png` (idle facings 0/1/2/7 at 6x), `bashmu_revb_z_coil.png`, `bashmu_revb_z_head2x.png` (@2x head, fangs and tongue), `revb_z_curl_heads.png` (row 1: armor_curl f1, row 3: @2x idle head f7).
- Compared against `/home/claude/vh18/v2/sheets/bashmu_v2_concept.png`.

## Main question: does the merged-plate 1x read as an armoured serpent?
Yes. On the concept sheet the armour is many small pale triangular chips. At 1x the sprite now shows large tan, stained-bone and brown plate facets split by near-black green seams. The dorsal edge is a clear sawtooth of plate tips, and a keel runs along the back.

The side and diagonal facings (2, 3, 6, 7) read cleanly as a long, thick, plated serpent:
- the auger snout tapers to a point;
- white tusks show under the jaw;
- one spade forelimb with pale claws is planted;
- the tail tapers.

The foreshortened facings (1, 5) are more compact, but the head, claw and plated back still separate. No facing reads as pale speckle or as a pile of chips. This is the same design as the sheet: auger snout, spade forelimbs, ridged bone dorsal armour, a team-plated armoured hood at the neck, and a near-black green hide.

## Checklist
| # | Item | Pass | What I looked for / found |
|---|---|---|---|
| 1 | Faithful | yes | Sheet: auger snout with spiral flutes, spade forelimbs with 4 claws, jagged bone dorsal plates and keel, team hood plates fanned from the neck, near-black green hide, yellowed/stained bone. Sprite: all present (idle f0-7, `bashmu_revb_v1/v2`). The burst_out f3 arch (`v5`, facing 3) matches the sheet's BURST-OUT key. The 1x plates are browner than the sheet's pale bone (see note 1). |
| 2 | Scary, not toy | yes | The silhouette is broken by plate tips, dorsal spikes, tusks and claws in every facing. Proportions are a long, low, predatory body with a pointed snout. Grim stained-bone/near-black palette. Not a round blob. The armor_curl ball is spiky and plated, not smooth (`revb_z_curl_heads.png` row 1). |
| 3 | Size | yes (note 2) | Contact sheet: the Human trooper is 39 px @2x (about 1.9 m). Bashmu is 6-7x his length. The side facings span 14.1-14.3 m opaque (shot list 11.9 m). |
| 4 | Hood flare at 1x | yes | venom_bite f1 (facings 1 and 3): the grey team hood plates fan out wide behind the raised head. coil_crush f1: the head rears with the hood plates up. burst_out f3-f7 facing 1: the hood plates are spread wide. Visible at 1x x2 (`v3`, `v4`, `v5`). |
| 5 | Fangs/tongue @2x | yes (note 3) | Big white tusks and a fang row with a red gullet line at @2x in all frames. In feral and venom_bite the open red mouth shows venom strings (`bashmu_revb_z_head2x.png`). The forked tongue is only a dark 3-4 px tick under the auger in idle f1 and f3. |
| 6 | Wind-ups | yes | coil_crush f0 coiled, f1 head pulled up high with the jaw open and the hood up, f2-f4 strike down, f5 recover. venom_bite f0 rear, f1 coil back high (wind-up), f2 strike with venom and dirt, f3-f5 follow-through and recover. burst_out f0 tunnel ridge, f1-f2 the auger breaks the ground with debris (build-up), f3-f5 erupts and rears with the jaw wide, f6-f7 leans over. Acid-venom px per frame confirm the timing (venom_bite f0=0 in every facing, peak at f2). |
| 7 | Defense / feral / death | yes | armor_curl rolls into a tight plated ball with the hood as a shield (f2-f3) and ends on the guard (non-loop, the last frame is held). feral: head whips, jaw snaps, venom flung, plates bristle, claws rake: wild. death: recoil, head drops, ends lying flat, still (f4-f5 differ only by about 300 px of eye/dust fade). |
| 8 | Machine rules | n/a | beast |
| 9 | No horns | yes | Checked the head in all 8 idle facings at 6x and the attack/feral/death frames at facing 1. There is no paired upward head spike. The auger is a single forward cone. The upward spikes in facing 1 sit on the dorsal ridge, well behind the head (`bashmu_revb_z_heads1x.png` top right). The burst_out hood plates splay sideways, not upward. |
| 10 | Team colour | yes | Team-mask px in idle f0 per facing: 124/110/117/162/186/169/139/127. The neutral-grey hood plates are visible in all 8 idle tiles. Blue on the contact sheet reads on the hood, collar and chains. tunnel keeps two team hood plates above the ridge. |
| 11 | Doc truth | yes | The doc sets table (10 sets; frames 4/8/6/4/6/6/8/4/6/6; kinds) matches the manifest and the shot list. CELL 240x166 matches. ORCH defaults are flagged, incl. the 1x plate merge. The sheets show what the table says (tunnel ridge with plates, coil round a pier, curl, death lying still). |
| 12 | Verifier | yes | PASS, checks=245. |

## Notes (minor, no fix required for M5)
1. **1x plate tone** (`bashmu_idle.png`, all facings; `bashmu_revb_v1.png`). The merged 1x plates are averaged toward tan/brown. In the flat facings the body pattern can read a little like desert camouflage rather than pale bone plating. The dark seams and sawtooth edges still carry the "plates" read. If anything is tuned later, lift the plate tops one step toward the sheet's yellowed bone. Do not add chips back.
2. **Size** (`bashmu_idle.png` facings 3 and 7). The opaque side span is 14.3 m and 14.1 m against shot list `size_m` 11.9 m. The doc says "about 12.5 m along the body". That is about 20% over, so either note the real on-screen span in the doc or check the scale. This is not a clear miss: it is still a 12-14 m beast and much bigger than the trooper.
3. **Tongue @2x** (`bashmu_idle@2x.png` facing 3/7, f1 and f3; `bashmu_revb_z_head2x.png` top row). The tongue flick is a near-black 3-4 px sliver under the auger and barely reads. The fangs read well.
4. **Burrow clipping** (`bashmu_burrow.png` facing 1, f0-f5; `bashmu_revb_v7.png` row 3). A small pale auger tip pokes out of the near (camera-side) base of the dirt mound in every frame, as if the drill passed through the mound. It is 2-3 px at 1x.
5. **coil_crush 1x density** (`bashmu_coil_crush.png` facing 1 f1-f5; `bashmu_revb_z_coil.png`). This is the busiest set at 1x: the pier, chunk FX and plates add small pale flecks inside the coil. The coil outline, the big outer-loop plates and the head (grey hood, white tusks) still read. It is the set closest to the old speckle problem.
