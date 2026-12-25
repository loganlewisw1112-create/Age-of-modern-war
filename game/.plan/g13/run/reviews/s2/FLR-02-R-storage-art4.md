# FLR-02-R Storage dig and fit-out stages: art director review 4 (ad29, Opus 5.5)

**Verdict: ACCEPT.** I judge all three round-3 findings closed. I found no new defect and no regression in the three
re-rendered views (dig1 hall, dig1 rooms, dig2 rooms). The checks pass when I re-run them, and the approved finished floor
still re-renders with 0 differing pixels.

Frames: `RUN/evidence/s2/art3m-loops/frames/` (dig1 hall, dig1 rooms, dig2 rooms, 128 frames each). The other views are
unchanged from round 3 (art3k dig2 hall, art3g fit views), and ad28 closed them. My crops are in `RUN/tmp/ad29/`.

## Check lines (re-run by me, `RUN/evidence/s2/`)
- `ad29-seams.log` (`tmp/s2-art3g/seams.py` on `tmp/s2-art3m/audit.json`): `VIOLATIONS: 0`. All 8 views show `0 clashing pairs`.
  The figures match round 3: loader `0.99` against 1.00 (dig1), `0.90` (dig2); `crane_load 0.139` against 0.150; walkers `<= 0.41`
  against 0.75, turning at most `45.0` degrees per frame.
- `ad29-screen.log` (`tmp/s2-art3m/screen.py`, unchanged): `SCREEN OVERLAPS (duct x vehicle): 0`,
  `SCREEN OVERLAPS (static gate part x duct, dig views): 0   3D OVERLAPS: 0`, `DUCT ENDS UNCONNECTED: 0 of 4608 checked`
  (`dig1_hall   duct ends checked 768 (records); unconnected 0 in 0 frames`, and the same for dig1_rooms). The closest gate part is
  10.6 px from the dig1 duct and 9.5 px from the dig2 duct.
- `ad29-unchanged.log` (approved sheets re-rendered from the current tree into `RUN/tmp/ad29/unch`):
  `floor_storage_sheet.png: rendered (1784, 5383) committed (1784, 5383) differing pixels: 0` and
  `floor_storage_rooms_sheet.png: rendered (1784, 2904) committed (1784, 2904) differing pixels: 0`.
- `ad29-diff-vs-art3k.log`: for art3m against art3k at f00/f40/f64/f100, the changed pixels are confined to these areas:
  - dig1 hall: 779-837 px inside (622,411)-(760,658). That is the duct area plus a few faint pixels on the racking below. I looked
    at the racking at 2x and could see no difference.
  - dig1 rooms: about 3.3k px inside (622,255)-(770,658). That is the duct area plus the spares shoulder.
  - dig2 rooms: 8054-8094 px, only at the three lined shoulders.
  Nothing else moved.
- `ad29-gifs.log` / `ad29-gifs2.log`: all 8 GIFs are 1760x920 at 500 ms. dig1 hall, dig1 rooms, dig2 rooms and dig2 hall have
  128 frames each. fit1 hall, fit1 rooms and fit2 rooms have 64 each, and fit2 hall has 63, as in round 3. Each of the three
  re-rendered GIFs is closer to the art3m frames than to the art3k frames, which shows they were rebuilt. Against the art3m crop
  (20,30,1780,950), 4.3k-7.3k of 1.62M px differ by a channel step of 24 or more (art3k: 4.7k-9.3k). That is palette noise.
  - Proof by eye: the dig1 hall GIF frame 0 shows the riser (`tmp/ad29/gifduct.png`).
- Freshness: the generators were last written at 02:15 on 2026-12-18. The art3m frames are from 15:56 and the sheet from 16:18,
  so they were made after the last generator edit.

## Round-3 findings re-judged
| # | Round-3 finding | Now | Seen in |
|---|---|---|---|
| 1 | BLOCKING: the dig1 duct floats and is not joined to its fan | CLOSED. The code has a riser `(1.02, 7.35, 1.5) -> (1.02, 7.35, 3.6)` from the fan mouth, a leg to y 7.98, then the run to the jamb at x -0.3 (`g13_floor_storage_stage.gd` l.503-508), the same pattern as dig2. On screen at 3x (dig1_hall f00 and f26), the orange riser comes straight out of the fan drum and bends at 3.6 m. The run goes up and left and ends against the north jamb next to the gate opening. No end is free and nothing hangs in the air. In f26 the handler and the skip pass below the duct and well clear of it. It looks the same in the sheet close-up "COMPRESSOR, GATE WORKS...". | `duct3x.png`, `cu2.png`, `gifduct.png`, screen `DUCT ENDS UNCONNECTED: 0` |
| 2 | Minor: the dig1 spares shotcrete shoulder reads as a smooth box | CLOSED. At 3x (dig1_rooms f10), the front face is now faceted and lumpy, with darker patches and a ragged crest. It no longer reads as cast concrete. The same skin is on the dig2 lined shoulders (dig2_rooms f64, east and west rooms, and the close-up "JUMBO AT THE ASSAY FACE"), so the rooms are consistent. The shoulder keeps a block-like outline because of the cutaway convention (the flat dark +y cut face), and I accept that. | `shot3x.png`, `misc2x.png`, `cu1.png`, `cu3.png` |
| 3 | Minor: the "FIT-OUT 1/3 - ROOMS" caption is cut off | CLOSED. The caption reads in full: "FIT-OUT 1/3 - ROOMS: BAGHOUSE ON ITS LEGS, FITTER ON SCISSOR LIFT, FAN SKID INCHED, CRATES, CABLE PULL". It sits below the art. | `cap.png` |

## Findings
None blocking and none minor.

Observation only, no action needed for this item: the dig1 run ends flush against the jamb with no wall sleeve or flange.
At this scale it reads as the duct passing into the jamb, so it is not a floating part.

## Checklist summary
| Check | Result |
|---|---|
| Floating or unsupported parts | PASS (dig1 riser added; connectivity 0 unconnected of 4608) |
| Interpenetration (seams, screen, 3D) | PASS (0 / 0 / 0) |
| Vehicle and people steps and turns (snapping) | PASS (unchanged from round 3) |
| Under-detailed (shotcrete shoulders) | PASS |
| Labels | PASS (none over the art; all captions whole) |
| Geometry against the approved finished floor | PASS (0 px on both sheets) |
| Regressions in re-rendered views | None (changes confined to the duct and the shoulders) |

## NOT VERIFIED
- I opened no research photos and made 0 web fetches. I judged the shotcrete against round 3's description of the Auckland photo
  and against the other sprayed walls.
- I did not view every frame. I viewed f00, f10, f26 and f64 crops plus the sheet. Pixel diffs at f00/f40/f64/f100 cover the
  question of what changed, and the seams and screen checks cover all frames by record.
- The connectivity check tests recorded end points, not drawn pixels, and it treats the jamb as a band. I confirmed the dig1 join
  by eye at 3x only.
- I did not measure scale this round, and I ran no in-game import.
