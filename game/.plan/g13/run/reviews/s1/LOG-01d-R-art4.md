PASS (after the text re-check below: the three RESEARCH.md fixes are made; every image is unchanged from the art4 review; sprite-stage list stands)

# LOG-01d-R art review, fourth submission: freight carrier "Dray" (ad6, 2026-12-16)

Reviewer `ad6`, independent art director. I drew none of this art and had not judged it before. Judged: `docs/g13/carrier/` as it stood
on 2026-12-16 (files dated 21:23-21:27, carr5's submission). This is an art director verdict only. Nothing here says anyone approved the art.

## What I opened (all myself, at full size unless noted)

- Pages: `carrier_damage.png` (four cells cropped with the captions cut off and judged first, then the caption bands read separately),
  `carrier_bogie.png`, `carrier_large.png`, `carrier_goods.png`, `carrier_steer.png`, `carrier_sequence.png`, `carrier_facings.png`,
  `carrier_lineup.png`, `carrier_night.png`. Not opened: the composed `carrier_sheet.png` (1900 x 8456), which is these pages stacked.
- `native_1x_check.png` (1164 x 144) at x2, and its heavy cell at x4 (`RUN/tmp/ad6/n1x_heavy_x4.png`).
- GIF: PIL says 62 stored frames, 110 ms, frame 0 and frame 61 identical (`first==last True`). Frames 0, 7, 15, 22, 30, 38, 46, 54, 61 viewed
  in `RUN/tmp/ad6/gif9.png` (at 1/3 size).
- Damage bar: `RUN/tmp/ad3/anvil_dmg_bar.png`.
- Crops in `RUN/tmp/ad6/`: `d_tl/d_tr/d_bl/d_br.png` (damage cells without captions), `bl_rampstub_x3.png`, `bl_smoke_x2.png`,
  `bl_smokebox_x4.png`, `bl_nearA_x5.png`, `bl_tyres_x3.png`, `br_rampA_x3.png`, `dmg_caps.png`.
- Text: `docs/G13_SCOPE.md` 106-120 and 162-163; `RUN/reviews/s1/LOG-01d-R-art3.md`; `RUN/evidence/s1/carrier/fixcheck.md` (as claims);
  `docs/g13/carrier/RESEARCH.md`; grep of `tools/art/g13_carrier_model.gd`, `g13_carrier_sheet.gd`, `compose_sheet.py` for the damage
  pose, the steer angles and the captions.

## Cold look at the damage pictures (written before reading any caption)

- Clean and light (top row): unchanged from art3. Light has five black blotches on the deck and curb.
- Heavy, left: soft, dark, dithered smoke rising from mid-deck in two masses, darkest low down, wider and thinner going up; the far rail,
  the pallets and the ground show through. Small orange flame on the deck and a second one on the near skirt. A dashed pale line runs along
  the near side above the curb. Ramp at end A is down in two leaves of different tone with a bright line across the fold, the outer leaf
  skewed. The near end A tower is gone; I could not pick out a stub at this size (at x5 there is a dark broken top at deck level). On
  the floor below the near curb, a small dark object with a teal dot and an amber dot. Tan pallets on the floor beyond end B. A grey
  box under the smoke, which reads as a pallet seen through smoke, not as smoke.
- Heavy, right: two leaning smoke columns, translucent, over the deck; flame mid-deck; at end A one tower full with its lamp head and
  one headless tower at about half height; the ramp seen nearly edge-on as a bent plate; pallets on the floor at end B.

Then the captions. Heavy-left says: listing 7 deg toward three flat tyres (dashed line = level edge), battery pod burning with flames out
of its side, end A tower snapped at half height with its head (dark cap, teal dome, amber beacon) on its side on the floor, ramp A
kinked with a light crease, deck fire, black smoke from both fires, pallets shed. Heavy-right: the same from the far side, smoke over
the deck, ramp A kinked. All of that matches what I saw, with the notes in the table.

## Fix list 1-5 of art3

| # | Fix | Verdict | Visible proof |
|---|---|---|---|
| 1 | Smoke | **MET** | Both heavy cells and the 1x heavy cell: round, soft, dithered puffs, no outline, no flat top; rail, pallets and ground show through the upper part (`bl_smoke_x2.png`, `n1x_heavy_x4.png`). Same family as the Anvil damaged sprite (translucent round dark puffs), denser, which suits a battery fire |
| 2a | Tower head | **MET** | On the floor below the near curb in heavy-left: dark cap, teal dome, amber beacon, about 15 px on the x4 page and 4-5 px at 1x. **Floor instead of deck: acceptable.** It is physically right (it fell off the listing low side), the caption says "on the floor below", and on the floor it stands alone against the ground where on the deck it would be lost among scorch and pallets. The snapped stub reads clearly in heavy-right (headless tower at half height); in heavy-left it is hard to pick out (the corner reads as "tower missing"), which still tells the story |
| 2b | Battery hatch | **Cut from caption: acceptable** | The caption now claims only "a battery pod burning, flames out of its side", and an orange flame does come out of the near skirt with smoke above it. The rule is "visible, or out of the text"; it is out of the caption, openly. But RESEARCH.md still claims it (new fix 1 below) |
| 2c | Ramp A kink | **MET** | `bl_rampstub_x3.png`: two leaves in two tones with a bright crease across the fold, the outer leaf skewed. Clearly different from the plain lowered ramp in sequence steps 2 and 7 and goods steps 1-4 |
| 2d | List | **MET (with the guide)** | The near curb runs visibly below the dashed "level" line on the x4 page; the caption names the line. The guide is not in the 1x check (`n1x_heavy_x4.png`), which is right. Without the guide the lean stays subtle (sprite-stage list) |
| 3 | Bogie tags | **MET** | No two tags overlap. Whole bogie: 2 has a leader to the tyre seam, 3 to the inner tyre, 4 to the ring rim, 5 to the arm, 6 to the cylinder. Cut-away: 1 inner tyre, 2 ring, 3 deck plate, 4 side member; the hidden column is dropped and the caption says why. Steered caption names "the cut-away cell (top right)" and uses its numbers 1-4, which match |
| 4 | Winch | **MET on the sheet** | Grey drum, wound-cable marks, a flange at each end, the dark end beam in front, a white cable from under the beam to the yellow hook block on the floor; the caption says exactly that and no longer claims a fairlead roller. RESEARCH.md still claims the roller (new fix 1) |
| 5 | Small captions | **MET** | Large view: "red tail lamps at end A" gone. Goods step 2: "pallets go on at end A", no dock mover. RESEARCH section 7: 72 rendered, 62 stored, first = last, which matches the file |

## Did anything that passed get worse?

No. Large views, goods, sequence, steering, facings, line-up and night pages look as art3 passed them. The GIF loop still closes, and the
APC stays inside both gates in the large views, sequence and 1x check. No load crosses a closed gate or ramp in the views I checked. The
steering plan diagrams now have their arrows in a clear lane under the outline (an art3 sprite-stage item, done).

## Captions and text against pictures

Sheet captions: all match their pictures (damage page as above; bogie, winch, large, goods checked line by line). One small number
difference: the bogie page says "steered 34 deg (crab)" (`g13_carrier_sheet.gd` cell `bogie_cut1`, 0.6 rad), while the steering page says
"crab 40 deg" (0.7 rad). Each caption is true of its own cell (non-blocking, list below).

RESEARCH.md, which is part of this submission, still says three things the sheet does not show:
- Section 3 step 2: "seen in the sheet's winch cell: drum, flanges, wound cable, **fairlead roller**, cable out to the hook block".
  There is no roller; the sheet caption was corrected, this line was not.
- Section 3 step 3: "a **cargo net** goes over ... (stakes, rail and **net** hold the load)". The sheet draws and captions a strap
  ("strap over the load", goods step 5 "cargo strap over the top").
- Damage reference 8: "Taken: the burning battery pod is **a black opening with flame coming out of it**". The artist cut that claim from
  the caption because the opening cannot be seen at the design's size; the research text still says it was taken.

These are text faults of the same kind as art3 fixes 4 and 5, against the binding rule "everything the text claims must be visible in the
sheet at its scale, or come out of the text". A reader of RESEARCH.md looking for the roller, the net or the black opening would not find
them. That is the only reason for this REJECT.

## Fix list (text only; do not redraw anything)

1. RESEARCH.md section 3 step 2: drop "fairlead roller" from what the winch cell shows (or say the cable runs out from under the end beam,
   as the sheet caption does).
2. RESEARCH.md section 3 step 3: say "cargo strap" instead of "cargo net", in both places, to match the sheet.
3. RESEARCH.md damage reference 8: say what was actually taken: flames come out of the burning pod's side (the open hatch is too small to
   show at the pod's size and is not drawn as a claim).

On those three edits, with no change to any image, I see nothing on the sheet that blocks the proposal.

## Sprite-stage list (non-blocking)

- Heavy damage: the list must read without the dashed guide in the sprite (the guide belongs to the sheet only); the three flat tyres
  and the light-damage flat tyre are not distinguishable at x4 or 1x, so give the low side's tyres a visible squash.
- Heavy-left: the snapped stub at the near end A corner is hard to pick out; give it a lighter top or torn rods that read at 1x.
- Heavy damage at 1x: the fallen head is 4-5 px; keep the teal and amber pixels.
- Bogie page vs steering page: 34 deg vs 40 deg for "crab"; make them agree when the sprites set the angle.
- Carried over from art3, still open: `anim12_check.gd --motion` (never run); crab and spin in the iso views barely differ from straight;
  GIF clips the APC at the frame edge while arriving and leaving and sees ramp B only from behind; flame 2-frame flicker; dead lamp and
  flat tyre at a full 1x pixel.

## NOT VERIFIED

- MOTION12 compliance; the live game (not run).
- The 7 deg list and the "level" line position as numbers: I judged only what is visible.
- Pixel identity of the passed pages with carr4's cells (`celldiff.log` is the artist's; I compared by eye only).
- Real reference photos: not reopened by me; I rely on RESEARCH.md and earlier reviews.
- 9 of 62 GIF frames viewed, at 1/3 size.

## Text re-check (ad6, 2026-12-16, after the coordinator's RESEARCH.md edits)

Verdict: **PASS**. Art director verdict only; nothing here says anyone approved the art.

- Line 47: the winch cell is now described as "drum, flanges, wound cable, cable running out from under the end beam to the hook block".
  That matches the picture. Fix 1 MET.
- Lines 51-53: "a cargo strap goes over" and "stakes, rail and strap hold the load". That matches the large GOODS view and goods step 5.
  Fix 2 MET.
- Line 130, reference 8: "Taken: flames come out of the side of the burning battery pod (its open hatch is too small to show at this
  size, so the sheet does not claim it)". This is true of the heavy-left cell. Fix 3 MET.
- I searched the whole file for fairlead, roller, net, black opening, hatch, dock mover, end A tail lamps and the frame count. What is left
  matches the sheet. "Roller and link marks" on the conveyors and "hatched battery pods" are drawn and passed in earlier reviews. Section 7
  gives "72 rendered, 62 stored", which matches the file.
- Every image and `compose_sheet.py` still carries its art4 time stamp (21:27 and 21:23); only RESEARCH.md changed (21:36).

The sprite-stage list above still applies.
