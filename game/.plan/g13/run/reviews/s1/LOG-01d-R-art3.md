# LOG-01d-R art review, third submission: freight carrier "Dray" (ad4, 2026-12-16)

Verdict: **REJECT** (narrow: damage presentation and the bogie page; the design itself stands)

Reviewer `ad4`, independent art director. I drew none of this art and had not judged it before. Judged: `docs/g13/carrier/` as it
stood on 2026-12-16 (files dated 19:45, carr4's submission). Rulings applied: the APC is the game's approved `a_apc`, unaltered,
whips standing; the Bulwark is correctly absent. Nothing here says anyone approved the art.

## What I opened

- Every page: `carrier_damage.png`, `carrier_bogie.png`, `carrier_large.png`, `carrier_sequence.png`, `carrier_goods.png`,
  `carrier_lineup.png`, `carrier_night.png`, `carrier_steer.png`; `carrier_facings.png` and the title block seen in the composed
  `carrier_sheet.png` (1900 x 8224, viewed at 1/4 in `RUN/tmp/ad4/sheet_q.png`); `native_1x_check.png` (1152 x 144) at x2 and x3-x4.
- GIF: 62 stored frames (`PIL`: `62 True` = frame 0 and frame 61 byte-identical, 110 ms); 9 frames (0, 8, 16, 24, 32, 40, 48, 55, 61)
  in `RUN/tmp/ad4/gif_grid.png`.
- Nearest-neighbour crops in `RUN/tmp/ad4/`: `heavyL_x2.png`, `heavyR_x2.png`, `heavy_details_x4.png`, `n1x_x2.png`, `n1x_dmg_x3.png`,
  `n1x_apc_x4.png`, `winch_x2.png`, `cut_tags_x4.png`, `steer_tags_x4.png`, `large_endA_x2.png`.
- Text: `docs/G13_SCOPE.md` lines 113, 162-163; `RUN/reviews/s1/LOG-01d-R-art2.md`; `docs/g13/carrier/RESEARCH.md`;
  `RUN/evidence/s1/carrier/fixcheck.md` (treated as claims).
- Damage bar: `RUN/tmp/ad3/anvil_dmg_bar.png` (approved Anvil drop facility, clean and damaged).
- Not opened by me: the real photos in `RUN/tmp/ad3/ref/` and `RUN/tmp/carr2/ref/` (ad3 opened them and described them in art2), the
  portal sheet and the Anvil handoff folder beyond the damage bar crop.

## A1-A6

| # | Fix | Verdict | Visible proof |
|---|---|---|---|
| A1 | Damage that shows | **PARTLY** | Light: MET. `n1x_x2.png` cell 2 has five black blotches on the deck; it differs from the clean cell at 1x. Heavy: the smoke is the problem. In `heavyL_x2.png` the plume is an opaque mid-grey box with a flat top and hard dark outline, standing among the pallets. It reads as a grey crate or tarp, not smoke. In `heavyR_x2.png` it is a solid near-black mitten-shaped blob with a hard outline. Both read as solid at 1x too (`n1x_dmg_x3.png`, left cell: a grey slab beside the white pallet). The approved bar's smoke (`anvil_dmg_bar.png`, right) is soft, round, translucent and dark, and the ground shows through. The caption claims vs. the picture: **snapped tower** shown (stub at end B near corner in heavy-left, end A far corner in heavy-right). **Tower head lying on the deck** is not readable: the only candidate is a shapeless grey lump on the deck in heavy-right (`heavy_details_x4.png` tile 3), with no dome, beacon or lamp. **Hatch hanging open** is a small red/olive smear with a few dark pixels at the skirt (tile 2), not a door and a hole. **Ramp A kinked** reads as a normal lowered bifold ramp in both heavy cells. The **5-degree list** is not visible to my eye: the near and far rails stay parallel to the clean cell's. **Shed pallets** on the floor are clear. **Flames** are small but present |
| A2 | Winch in one view | **MET** (caption over-claims) | `winch_x2.png`: grey drum with wound-cable marks, one yellow flange, white cable to a yellow hook block on the floor. But the caption says "a yellow flange at each end" (the right drum end is plain grey), "the fairlead roller at the deck end" (no roller drawn; the cable comes out from under the beam), and "near frame plate ... cut away" (a long dark beam still crosses in front of the drum) |
| A3 | Layout | **MET** | Title block at the top of `carrier_sheet.png`: item, PROPOSAL FOR REVIEW, scale, soldier = 18 px. The large views are 2 x 2 with no void; vehicles are centred in their cells. Line-up: the bore is clipped under the road slab, the APC and clearance text sit at the top of panel A off the bore wall, and the dimensions are below the road. Portal labels clear the frame. The remaining margins (steer band, damage-page gutter) are acceptable |
| A4 | Bogie page | **PARTLY** | The deck plate, side member and curb are now attached, with yellow cut faces (top-right cell). Defects the owner will see: **overlapping number tags**. Cut-away: tags 2 and 3 overlap (`cut_tags_x4.png`). Steered cell: tag 3 is drawn over another tag, which is hidden (`steer_tags_x4.png`). **Tags are not on their parts.** Whole bogie: "2 gap between the pair" and "3 inner tyre" sit on the yoke above the tyres, not on the seam or the inner tyre. Cut-away: "1 inner tyre" is on the yellow yoke, and "3 column" points at the plate underside, where no column is visible (fixcheck admits it is hidden). **Steered caption**: "Same numbers as the cell on the left", but the cell has no left neighbour. Its tags 4 and 5 sit on the deck plate and side member, which is the cut-away numbering, while the whole-bogie cell above uses 4 for the turntable and 5 for the swing arm. The tyre-pair gap is still a dark seam |
| A5 | RESEARCH.md section 6 | **MET** | Refs 5-6 (bbt-se.com MSV photos) are listed with what was taken; it states that the real MSV is crewed with two cabs and the Dray is uncrewed by choice (Q5) |
| A6 | Goods step 1 | **MET** | `carrier_goods.png` step 1: stakes and rail stand along both sides; steps 2-5 agree; caption matches |

## Did anything that passed get worse?

No regression found. The large views, sequence, facings, steering and night pages match what art2 passed. The large views are now x6
and denser. The sequence and goods cells are centred. The GIF loop now closes (frame 0 = frame 61, checked). The APC stays inside both
gates in the large views, the sequence and the 1x check. In the views I checked, no part of the load crosses a closed gate or ramp.

## Captions checked against pictures (beyond A1-A6)

- `carrier_large.png` lower right: "(red tail lamps at end A)". In daylight no red lamp shows at end A (`large_endA_x2.png`: teal
  domes, dark caps). The red lamps do show lit in sequence step 6, goods step 6 and the night page.
- `carrier_goods.png` step 2: "the dock mover pushes pallets on". No dock mover is drawn.
- `RESEARCH.md` section 7 says the GIF has 72 frames with the last equal to the first; the file has 62 stored frames (the loop does close).
- Every other caption I read matches its picture.

## Fix list (for the artist; the design stays as it is)

1. **Smoke**: replace both heavy-damage plumes (and the 1x heavy cell) with smoke that reads as smoke: soft, translucent dark puffs with
   broken edges, getting lighter and wider as they rise, so the carrier and the ground show through. Follow the approved Anvil
   damaged sprite. No opaque fills and no hard outlines.
2. **Make each heavy-damage claim visible, or cut it from the caption.**
   - **Tower head:** draw it on the deck beside the stub, recognisable by its dark cap, teal dome and amber beacon, lying on its side.
   - **Battery hatch:** a hinged door clearly hanging down from the pod, with a black opening behind it and flame coming out of it.
   - **Ramp A kink:** two planes at clearly different slopes with a light crease at the fold.
   - **List:** the deck edge visibly lower on the flat-tyre side compared with the clean cell (2-3 px at x4).
3. **Bogie page tags**: no two tags may overlap. Put each tag on its part or join it with a leader line: inner tyre on the inner
   tyre, gap on the seam between the tyres, column on a visible column (show it, or drop tag 3). Change the steered caption to name
   the cell it copies, and use that cell's numbers.
4. **Winch caption**: draw the second flange and the fairlead roller and cut away the beam in front of the drum, or make the
   caption say only what is drawn.
5. **Small caption fixes** (quick, same pass): make the large view's "red tail lamps at end A" visible (lamps lit) or drop the
   words; drop the "dock mover" or draw it; correct the GIF frame count in RESEARCH.md section 7.

## Sprite-stage list (does not block once 1-5 are done)

- Run `anim12_check.gd --motion`; render a travelling cycle where the lugs turn (still not run by anyone).
- Crab and spin in iso: exaggerate the bogie angle by about 1 px at the wheel ends.
- Plan-view steering diagrams: the motion arrow and spin circle cross bogie symbols; draw them over a clear lane.
- GIF: the APC is clipped by the frame edge while arriving and leaving; ramp B is seen only from behind.
- Light damage: the dead tower lamp and the flat tyre are only readable at x4; keep them at least a full pixel at 1x in the sprites.
- Heavy-damage flames are 3-5 px at 1x; at sprite stage give them a 2-frame flicker.

## NOT VERIFIED

- MOTION12 compliance (`anim12_check.gd --motion` not run); the live game (not run; Godot not started, per brief).
- The 5-degree list and the 0.09 m dip as numbers: I judged only what is visible, not the model values.
- Real-reference grounding: I did not reopen the photos; I rely on art2's description and on RESEARCH.md section 6.
- I viewed 9 of the 62 GIF frames.
- Whether the Anvil damaged sprite in `anvil_dmg_bar.png` is itself owner-approved: it came from the Anvil handoff folder named as the bar.
