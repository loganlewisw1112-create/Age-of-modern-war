# FLR-02-R Storage dig and fit-out stages: art director review 3 (ad28, Opus 5.5)

**Verdict: REJECT, on one blocking defect.** The dig1 gate's vent duct hangs 3.6 m up in mid-air. It is not connected to the fan
that should feed it and has nothing holding it up (finding 1). The owner's rules reject anything floating. All nine round-2
findings and A50 are closed (see the table below), and the motion, clearance and unchanged checks pass when I re-run them. The fix is
narrow: two lines in the dig1 branch, then re-render the two dig1 views. After that, round 4 only needs to check finding 1 and the
two minor findings.

Frames: dig views from `RUN/evidence/s2/art3k-loops/frames/` (128 per view), fit views from `RUN/evidence/s2/art3g-loops/frames/`
(64 per view). Each frame is 1800x960 and shows for 500 ms. The crops are in `RUN/tmp/ad28/` (c1-c14). Screen positions come from
the kit's `iso()` with ORG (900, 330), using the poses in `tmp/s2-art3k/audit.json`.

## Check lines (re-run by me, `RUN/evidence/s2/`)
- `ad28-seams.log` (`tmp/s2-art3g/seams.py` on `tmp/s2-art3k/audit.json`): `VIOLATIONS: 0`. All 8 views show `0 clashing pairs`.
  Loader `max 0.99 m/fr` against a limit of 1.00. Forklifts `<= 0.74` against 0.80. Walkers `<= 0.41` against 0.75. Walkers turn `45.0` deg/frame at most.
  `crane_load 0.139` against 0.150.
- `ad28-screen.log` (`tmp/s2-art3k/screen.py`): `SCREEN OVERLAPS (duct x vehicle): 0` and
  `SCREEN OVERLAPS (static gate part x duct, dig views): 0   3D OVERLAPS: 0`. The closest gate part is 9.5 px from a duct in dig2 and 10.6 px in dig1.
- `ad28-unchanged.log` (approved sheets re-rendered from the current tree): `floor_storage_sheet.png ... differing pixels: 0`,
  `floor_storage_rooms_sheet.png ... differing pixels: 0`. **Fit-view freshness:** the fit frames are from art3g, and the generator
  was edited after they were made. I re-rendered one frame of each fit view (fit1_hall f20, fit1_rooms f17, fit2_hall f14,
  fit2_rooms f30) from the current tree. All four show `differing pixels: 0` against the art3g frames used in the GIFs and the sheet.
- `ad28-gifs.log`: all 8 GIFs have the same frame count as their source frames (fit2_hall has 63 of 64 because the encoder merged a
  duplicate frame), and each is 1760x920. Comparing GIF frames with the source frames leaves 3.8k-7.0k px of 1.6M at a channel step
  of 24 or more. That is palette noise and in the same range for every view.
- Scope limit: the seams and screen checks test recorded boxes against each other. They do not check whether a part is connected or
  supported, which is why finding 1 got past them.

## Round-2 findings and A50 re-judged
| # | Round-2 finding | Now | Seen in |
|---|---|---|---|
| 1 | dig2 duct through the loader cab | CLOSED. The fan stands west of the lane. A riser goes up from it, and the run crosses 3.6 m up to the west jamb, away from the cab. At f30, f32 and f34 the duct stays up and to the left of the cab. | `c1_dig2gate.png`, `c2_gate34.png` |
| 2 | baghouse through its legs | CLOSED. The body sits seated on top of the red braced leg frame at f00, f16, f32 and f48. | `c10_bag.png` |
| 3 | vehicle steps | CLOSED. Over dig1_hall f38-f46 the loader moves well under its own length per frame, so its positions overlap from frame to frame. The seams check gives a loader max of 0.99 m and a handler max of 0.74 m. | `c5_arc.png`, seams |
| 4 | LHD spins on the spot | CLOSED. The loader curves out of the gate lane while it travels, and the front and rear frames bend at the hinge. It never rotates in place. | `c5_arc.png` f38/f40/f43/f46 |
| 5 | rock reads as blocks | CLOSED. The walls and the crest are faceted, mixed-tone planes with slanting branching joints, and there are no course lines. The muck heap reads as a faceted mound. | `c6_rock.png`, `c7_sheetface.png` |
| 6 | walker 180 snap | CLOSED. At the end of its beat at f16-f23, walk_control turns 270, 315, 0, 45, 90 degrees, a side, three-quarter or front facing in each frame, with no mirror snap. | `c12_walk.png` (4x) |
| 7 | baghouse plain cube | CLOSED. It now has three inspection doors, a dark inlet, a roof vent disc, a blue roof walkway and a yellow handrail on a braced leg frame. The hopper sits under the body and is hidden from this camera, which I accept. | `c10_bag.png` |
| 8 | swing jaw cube, no rope | CLOSED. The jaw is a red-oxide plate with ribs, with housings on the shaft ends, a yellow hook block and two slings. A dark rope from the trolley gets longer as the load lowers into the frame (f14, f28). A rigger holds a tag line. | `c13_jaw.png` f00/f14/f28/f40 |
| 9 | A-frame gantry without a photo | CLOSED. The gantry has been removed, and no gantry appears in any view. | `c10_bag.png` |
| A50 | gate boom touches the duct | CLOSED. At the dig2 gates the boom stands raised on the east post and the sign sits low on the west post. At the dig1 gate the boom is on the south post. Screen and 3D overlaps are both 0. The bucket passes the boom very closely, but the seams check finds no contact. | `c1`, `c2`, `c3_dig1gate.png` |

## Findings
1. **BLOCKING. dig1 hall and rooms, every frame (for example dig1_hall f00, dig1_rooms f00, and the sheet close-up "COMPRESSOR,
   GATE WORKS..."): the vent duct floats in mid-air and is not connected to its fan.**
   - **Where:** `tools/art/g13_floor_storage_stage.gd` l.494-497. The fan is `duct_fan(pt, 0.9, 7.35, ...)`, and its mouth is 0.5-1.5 m up. The duct
     starts at `(1.0, 7.7, 3.6)` and runs to the jamb.
   - **What is wrong:** nothing rises from the fan to 3.6 m, and the duct's east end is offset from the fan in plan (y 7.7 against
     7.35). On screen (`c4_dig1duct.png`, 4x) an orange two-segment duct starts in empty space above the floor and ends in a blunt
     cap. The fan's orange drum stands on the floor below and to the right of it, with a clear gap between them. The 0.5 m hanger
     stubs (`ST.duct`, l.229-230) point up into nothing.
   - **Why it matters:** a duct with no supply and no support is a floating part, which the owner's rules reject. dig2 does this
     correctly: it has a riser from the fan's mouth (l.509).
   - **How to fix:** copy the dig2 pattern.
     - Add a riser `duct(pt, Vector3(1.02, 7.35, 1.5), Vector3(1.02, 7.35, 3.6), 0.3)` from the fan's mouth.
     - Start the 3.6 m run at `(1.02, 7.35, 3.6)`. Keep it at y <= 7.98 so it stays out of the 8.14-8.86 lane.
     - Or move the fan under the run's start point.
     - Re-render dig1 hall and rooms, the GIFs and the sheet, then re-run the seams and screen checks.
     - Add a connectivity check to the screen check: every duct end must touch a fan mouth, a jamb, or another duct segment.
2. **Minor. dig1 rooms, spares room (dig1_rooms f10, and the sheet close-up "DRILL JUMBO AT THE CONTROL FACE"): the sprayed rock
   shoulder in front of the shotcrete manipulator reads as a smooth light-grey concrete box** (`c8_grey.png`, `c9_dig1r.png`).
   - **What is wrong:** this is `_end(... ST.SHOT ..., 0.05)` at u 3.0 (l.164). It has flat faces, straight edges and an even tone. The
     other sprayed walls, and `Shotcrete_Covered_Cliff_Auckland.jpg`, show a lumpy skin that follows the rock underneath.
   - **How to fix:** give the end face the same faceted height field as `_mass`/`_side`, with a jitter of at least 0.1, plus a few
     darker patches.
3. **Minor. Sheet, panel "FIT-OUT 1/3 - ROOMS": the caption runs off the right edge of the sheet and reads "...CRATES AND CABLE
   CA"** (`c14_cap.png`). The caption sits below the art, not over it, but it is cut off.
   - **How to fix:** shorten the caption in `tmp/s2-art3k/compose.py` l.20, for example to "BAGHOUSE ON ITS LEGS, FITTER ON
     SCISSOR LIFT, FAN SKID INCHED, CRATES, CABLE PULL".

## Checklist summary
| Check | Result |
|---|---|
| Wall and gate passage | PASS |
| Gate props vs vehicles and duct | PASS (screen 0, 3D 0) |
| Seams and wraps | PASS |
| Vehicle steps and turns | PASS |
| People's steps and turns | PASS (seen at 4x) |
| Crane hoist | PASS |
| Clearances | PASS |
| Rock vs photos | PASS |
| Geometry vs the finished floor | PASS (approved sheets 0 px, fit frames fresh 0 px) |
| Labels | No label over the art; one caption truncated (finding 3) |
| Floating or unsupported parts | FAIL (finding 1) |
| Under-detailed | One minor item (finding 2) |

## NOT VERIFIED
- I opened no research photos and made 0 web fetches. I judged the rock and shotcrete against RESEARCH.md's descriptions and the
  approved style, not against the images.
- I did not check every frame. I sampled the frames listed above, and the checks cover the rest.
- The boom barrier, the sign, the muck skip, the handler and the baghouse have no photo; RESEARCH.md marks all of them NOT VERIFIED.
- I did not measure scale (18 px soldier, 4 m tile) this round. The walkers look consistent with the approved floor.
