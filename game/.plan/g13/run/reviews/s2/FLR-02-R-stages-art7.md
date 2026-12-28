# FLR-02-R dig and fit-out stages, Storage and Vehicle workshop: art director review 7 (ad35, Opus 5.5)

**Storage: ACCEPT.** **Vehicle workshop: ACCEPT** (three minor bugs logged: B-209, B-210, B-211; none blocking).

**AD PASS line: the workshop stages MAY be marked A52 `ad_pass` ("ART DIRECTOR PASS - OWNER REVIEW PENDING"), and so may the Storage stages, with B-209..B-211 open as minor follow-ups and the fork-skip photo shortfall (finding 1) put to the owner.**

Tip: HEAD da37bf509 (g13-s2, muck chain round 3). Frames: `RUN/evidence/s2/dbg13-loops/frames`. Crops and helper: `RUN/tmp/ad35/` (`c.py` builds labelled frame grids; `c.py bbox` diffs two frames).
I drew none of this art. I made no fresh render, ran no Godot and re-ran none of the dbg13 checks; I read `evidence/s2/dbg13-final.md` for the seams / screen / unchanged / verify numbers (all 0).

## 1. The skip tip (B-164): does it read as a dump?
Yes, in all three views I cropped, at 1x and at 3x.

- **dig1_hall** (`tip1x_both.png` top row 1x, `tip3x_dig1.png` 3x, f122-f8): f122/f124 level skip with the grey-brown heap above the orange rim; f125 tilted ~30 deg forward, heap sliding to the lip; f126 ~60 deg, a tan stream from the front lip onto the bars; f127-f1 tipped ~82 deg, the body stands as a tall blue-grey box with its mouth to the grizzly and a pale rock stream heaped on the bars; f2 thinning; f3 almost level and empty; f4-f8 level empty, rock remnants on the bars draining.
- **dig2_hall** (`tip1x_both.png` bottom row, 1x, f120-f6; located with `probe_dig2.png`): the same sequence at the main lift's west grizzly. The 1x read is clear: box level - tilts - stands up with a light stream under its lip - comes back down open and empty.
- **workshop dig_hall** (`tip3x_ws.png` 3x, f122-f8, and `gif_ws_tip.png` from the GIF itself): same; the stream lands inside the grizzly collar, the cradle/mast stays at fork height under the pivot, rock is left on the bars at f3-f4 and drains by f6.
- **GIF check:** `workshop_dig_hall_loop.gif` frames 122-4 show the same tip as the PNG frames (palette-quantised; 500 ms a frame, 128 frames). All 8 GIFs have the frame counts of their loops (128 dig, 64 fit). The storage fit GIFs are dated 12-18 01:52 (not re-rendered; dbg13-fresh.log says 0 px change at f32), the rest 12-19 00:15.
- **Plausibility:** a forward-tipping fork skip (self-dumping hopper type) rotating about its front floor edge on a cradle that stays on the forks, over a floor-level grizzly wider than it, with the handler stopped short of the collar, is a real and sensible way to do this. The heavy end rises as it should, the load leaves over the front lip, nothing passes through the collar, the forklift never runs onto the bars.
- **Photos:** RESEARCH.md says plainly that none of its photos shows a fork-mounted skip dumping. What is backed: rotation-emptied vessels (2 Kipplore V-skips, Granby car, Rammelsberg tubs = 4 photos) and the grizzly (Force Crag). The fork cradle itself has no photo. I accept this because the mechanism that was failing (bottom flaps, 0 photos) is replaced by the mechanism every reference shows, and the carrier is an ordinary forklift; but it is **NOT VERIFIED against a photo of a fork-mounted tipping skip** and the owner should be told so (this is the only open point on the tip).

## Findings
1. **Info / owner point. All six dig views, f124-f3. Fork-mounted tipping skip has no direct photo** (see above). Crops: `tip3x_dig1.png`, `tip3x_ws.png`, `tip1x_both.png`. Not blocking: the motion reads at 1x and matches the rotated-vessel photos. Severity: none (disclosure).
2. **Cosmetic (motion). All dig views, f1-f3. The righting is a snap** (B-211). Crops `tip3x_dig1.png`, `tip3x_ws.png`: ~82 deg at f1, ~60-65 deg at f2, ~10 deg at f3, a ~50 deg step in one frame, while the tip goes down in ~25-30 deg steps over f124-f127. It still reads as "rights itself", but it jerks. Fix: spread the return over f2-f5.
3. **Minor (floating). Workshop fit_rooms, battery shop, f20. The yellow fan housing floats** (B-209). Crop `b167_batt.png` (4x), context `b167_north.png` (2x). The generator puts it at z 3.3-4.1 m on the north wall, but the room wall is drawn cut down, so the housing sits visually out over the dark corridor floor beyond the wall cap, attached to nothing. Fix: draw its wall face/bracket or a duct, or mount it where a wall is drawn.
4. **Minor (art against text). Workshop fit_rooms, paint booth, f16-f40. The panel "held by two clamps": no clamp is visible** (B-210a). Crop `b166_booth.png` (3x). Otherwise B-166 is fixed (below). Fix: draw the clamps, or drop them from STAGES.
5. **Minor (under-detailed / text). Workshop dig_hall, lining stock, f60** (B-210b). Crop `b167_lining.png` (4x). The steel sets are layered red H-sections with a tan spacer strip: fine. The mesh stack is a solid tan slab with a grid printed on it (reads as a waffle board, not open steel mesh) and no bearer shows under it, though STAGES says each stack is on three timber bearers. At 1x this is a ~35x25 px object, so the impact is small.
6. **Cosmetic. Workshop dig_hall, f20/f60, the red tool cabinet** (`b165_hall.png` 3x) is a plain red cube with a green label; no drawer lines. Readable as a cabinet beside a bench; not logged.

## Bugs, each against its row
| Bug | Verdict | Seen in |
|---|---|---|
| B-164 tip | FIXED. Level - tilt - pour - empty - right itself in dig1, dig2 and workshop, readable at 1x. Open only: findings 1 and 2. | `tip1x_both.png`, `tip3x_dig1.png`, `tip3x_ws.png`, `gif_ws_tip.png` |
| B-165 cabinet/bench | FIXED. Red cabinet stands west of the bench, fully visible; bench has a timber top, a blue vice, tools, and a clear floor gap (~0.6 tile) to the cabin; the cabin sits on visible skids at its east end. Legs only just read at 3x. | `b165_hall.png` 3x f20, f60 |
| B-166 scissor lift/booth | FIXED except the clamps (finding 4). Dark-steel X arms read against the white panels at f16-f40, the deck no longer floats, it rises (f16 to f24/f32) and falls (f40), the fitter is on the deck at the blue-film panel in its slot. | `b166_booth.png` 3x |
| B-167 detail | MOSTLY FIXED. Charger racks: posts, shelves, chargers with green/amber lights and black leads to the floor. Electronics: benches with legs, monitors, a supply with lights, three 19-inch racks with units and LEDs, technician at the bench. Open: the fan housing floats (finding 3), the mesh/bearers (finding 5). | `b167_batt.png` 4x, `b167_elec.png` 3x, `b167_north.png` 2x, `b167_lining.png` 4x |

## Earlier fixes still holding
| Bug | Holds? | Seen in |
|---|---|---|
| B-148 banksman | Yes. Storage dig1: the yellow banksman stands about 2 tiles west of the skip by the gate, clear of the handler and the loader, through f70-f94. | `b148b_d1.png` 2x |
| B-149 load on the carry | Yes. dig1_hall f100-f120: the heap stays above the rim the whole carry and the skip rises to its tip height on the last metres. | `b149_d1.png` 3x |
| B-150 slings | Yes. fit_hall f0/f10: dark sling legs from the spreader to the blocks; f30: blocks lifted plumb under the trolley on dark falls, dunnage left on the floor. | `b150_fit.png` 2x |
| B-151 crate | Not re-cropped at 3x (coverage gap); at 2x in `b150_fit.png` no tan "hat" shape shows on the walkers. dbg13-final reports it unchanged since its fix. |  |
| B-159 grizzly | Yes. The grizzly is wider than the skip, its bars show past the skip at every tip frame, rock lands on and drains through them. | tip crops |

## Checks 4-8
- **Toy-like / vague / recycled:** the tip, racks, benches, booth lift and test lift are specific and mechanically legible. Weak spots are findings 5 and 6 only. I saw no recycled outline among the items I cropped.
- **Motion (MOTION12):** the forklift wheels and tipping skip are not MOTION12 unit sheets; for the stage loops I checked snapping only: smooth carry (f100-f120), smooth lift (booth f16-f40, test f0-f30); one snap (finding 2).
- **Floating / clipping:** fan housing floats (finding 3). Loader and handler overlap on screen near the rack end in dig1 f86-f94 (`b148b_d1.png`), which is occlusion only; dbg13's 3D overlap check is 0. The stream stays inside the grizzly collar.
- **Workers do real work:** banksman signalling, fitter on the booth lift at the panel, technician at a bench, battery fitter walking, test-lift fitter with pendant. The booth fitter's hands on the panel/clamps cannot be read (finding 4).
- **Match to approved floors:** I relied on `dbg13-unchanged.log` (0 differing px on all four approved floor sheets) and did not crop docs/g13/contact/floors myself.

## Coverage gaps / NOT VERIFIED
- I stopped at 70% of my tool-call budget, as instructed, before opening the three stage sheets (`storage_stages_sheet.png`, `workshop_stages_sheet.png`, `workshop_lessons_3x.png`): reduced copies are in `RUN/tmp/ad35/sheet_*.png`, not judged.
- I did not open any approved floor sheet in docs/g13/contact/floors; I relied on the 0 px unchanged log.
- dig1_rooms, dig2_rooms and workshop dig_rooms tips were not cropped separately (ad34 found hall and rooms identical at the tip; the bbox diffs I ran put the tip at the same pixels).
- Storage fit views not cropped (not re-rendered; 0 px freshness per dbg13).
- B-151 not cropped at 3x. Forklift crate bearers at 5x not checked.
- No fresh render, no in-game view, no web research of my own: fork-mounted skip photo still NOT VERIFIED.
