# FLR-02-R dig and fit-out stages, Storage and Vehicle workshop: art director review 6 (ad34, Opus 5.5)

**Storage: REJECT.** **Vehicle workshop: REJECT.**

Tip: s2-dbg8, commit dc812322f. Frames: `RUN/evidence/s2/dbg8-loops/frames`. Crops and scripts: `RUN/tmp/ad34/` (`g.py` builds the grids).

The ad33 blocking defect is mostly fixed. The grizzly is now wider than the skip and shows past it, rock lands on the bars, and muck shows under them. B-160, B-161 and B-162 are fixed.

Both floors still fail on the tip (finding 1). It is a bottom-dump mechanism with no photo behind it. All three photos I could get show vessels emptied by rotating them. It also reads as the skip growing a dark skirt, not as doors opening.

The workshop also fails on finding 2: the small workshop's red tool cabinet is buried inside the site cabin.

The guard nudged me at 70%. Gaps are listed at the end.

## Checks re-run (one Godot, no renders)
- `ad34-parse.log` (Godot, `tmp/s2-dbg8/parse.gd`): `PARSE ... OK` for all 4 generators.
- `ad34-seams-storage.log`: `VIOLATIONS: 0`.
- `ad34-seams-workshop.log`: `VIOLATIONS: 0`.
- `ad34-screen-storage.log`: `SCREEN OVERLAPS (duct x vehicle): 0`, `static gate part x duct ... 0   3D OVERLAPS: 0`, `DUCT ENDS UNCONNECTED: 0 of 4608 checked`.
- `ad34-screen-workshop.log`: the same three zeros, with `0 of 3072 checked`.
- `ad34-unchanged.log`: `differing pixels: 0` for floor_storage, floor_storage_rooms, floor_workshop and floor_workshop_rooms.
- All 5 python logs are byte-identical to the dbg8 logs (`diff -q`).
- They read dbg8's audit JSON (21:03) and dbg8's `unch` renders, not fresh renders of mine.
- The generators were last edited at 20:26 (storage kit) and 20:19 (workshop). The audit JSON (21:03) is newer than both.
- Hall against rooms at the tip: the pixels are identical in all three pairs, f118-f6. I compared the crops with `g.py same`, and 0 frames differ. So the hall crops below also stand for dig1_rooms, dig2_rooms and dig_rooms.

## Findings
1. **MAJOR, blocking. Both floors, all six dig views. The skip's bottom-dump tip has no photo behind it, and it does not read as a dump.**
   - **Frames:** f124-f3. Crops: `tipA.png` (dig1, 3x), `tipB.png` (dig2, 3x), `tipC.png` (workshop, 3x), `tipA5.png` and `tipC5.png` (5x), `tip1x.png` (1x).
   - **What I saw at 3x:**
     - f125-f2: one flat dark plate hangs under the skip's near side, reaching almost to the bars.
     - It has no hinge, door edge, rib or gap. It shades like the skip body, so the skip looks twice as deep.
     - The heap sinks into the box. Brown rock then shows on the bars beside the plate.
     - The falling stream shows only at 5x: a 2-4 px column between the mast and the plate edge.
   - **At 1x game scale** (dig2, f118-f10): the skip grows a dark lower half and then shows empty. No falling rock and no door can be read.
   - **Real practice:**
     - My three photos all show a vessel emptied by rotating it: the Granby side-dump car (its body tips sideways and the side door swings out), the Rammelsberg mine tubs on their tipping cradle, and the Force Crag grizzly bin.
     - None shows bottom flaps on a vehicle-carried skip. dbg8 also had no photo of one.
     - Fork-mounted muck skips in tunnelling are normally forward-tipping (ad33 said the same).
     - The tip design therefore fails the mandatory rule of 3 real photos per design: it has 0 photos for the flaps and 1 for the grizzly.
   - **Fix (either):**
     - (a) Redraw it as a forward-tipping fork skip. The skip rotates about 100-120 degrees on its front pivot over the grizzly, the heap slides out over the lip as a visible tumbling stream, and it then rights itself.
     - (b) Keep bottom doors, but first find and list 3 photos of fork-mounted bottom-dump hoppers. Then draw two lighter-toned doors with visible hinge lines and a clear gap, and a stream at least 6 px wide at 1x.
     - Then check f118-f6 again at 1x and 3x in all six views.
2. **MAJOR. Workshop dig_hall and dig_rooms, all frames. The red tool cabinet is inside the site cabin, and the bench butts its west wall like a beam.**
   - **The cabinet:** `g13_floor_workshop_stage.gd:343` places `ST.cabin(17.0-19.2, 12.85-13.55)`. `_small_module:355` places `cabinet(17.0-17.4, 13.0-13.3, h 1.4)`. That is fully inside the cabin's footprint and height, so the cabinet is never seen.
   - **The bench:** the bench (`:354`, 15.6-16.8 x 13.0-13.3, 0.9 m) ends 0.2 tile from the cabin.
   - **What shows:** at 5x (`cabin_wash.png`) the bench reads as a plain tan timber beam pushed into the cabin's west wall. It has no legs, top, vice or tools.
   - **Why it matters:** these are parts inside each other. STAGES names "a red tool cabinet" that cannot be seen, and the bench is toy-like.
   - **Fix:**
     - Move the cabin clear of the small workshop props, for example east of the tyre stack, or move the bench and cabinet.
     - Give the bench legs, a top and a vice.
     - Re-check the cabin's 0.3 m base (`cabin()` starts its body at z 0.3 with only the step under it). At 5x it looks grounded, but it should sit on visible skids or blocks.
3. **Minor. Workshop fit_rooms, west paint booth scissor lift (f16-f40). Its arms fade into the white booth panels, and the fitter is not hanging a panel.**
   - **Crop:** `mewp_w.png`, 4x.
   - **What:** the X arms are thin pale-grey lines on the white back wall. At f24-f32 the deck seems to float over the chassis. STAGES says the fitter is "hanging the next panel", but he only stands there; he holds no panel.
   - **Fix:** draw the arms in a darker steel and 2 px wide, and put a panel in the fitter's hands at the wall.
4. **Minor (under-detailed). Workshop fit_rooms, battery shop and electronics (f20).**
   - **Crop:** `fitrooms.png`, 3x.
   - **Battery shop:** the "three charger racks" are featureless dark boxes, with no shelves, chargers or cables. The hydrogen fan housing could not be found at 3x.
   - **Electronics:** the benches are plain boxes with blue tops and no legs or equipment. The racks are one long dark box.
   - **Fix:** draw shelf lines or chargers on the racks, legs and a monitor or tools on the benches, and the fan housing on the wall.
5. **Minor (under-detailed). Workshop dig_hall, the lining stock (f60, `digrooms.png` 3x).**
   - The mesh sheets are a plain tan slab with no mesh grid. The steel sets are red bars. No bearers show under either, but STAGES says "on bearers".
   - **Fix:** draw the mesh grid and lift the stacks onto visible bearers.

## Bugs B-159 to B-162
| Bug | Now | Seen in |
|---|---|---|
| B-159 tip | PARTLY FIXED. The grizzly is wider than the skip and visible, rock shows on the bars and in the bin, and the heap empties only there. Still open: finding 1. | tipA/B/C 3x, tipA5/C5 5x, tip1x |
| B-160 parking | FIXED. In dig2_hall f44-f50 the handler backs about 1 tile away with its forks clear. At f66 it is parked while the loader tips. It drives in again at f82-f86. | `park.png` 3x |
| B-161 forklift | FIXED. In fit_hall the forks go down at f29-f31, the truck reverses at f34 leaving the crate on the floor, drives back in at f38, lifts at f41 and drives off at f44-f50. I did not crop the bearers at 5x. | `fork.png` 3x |
| B-162 scissor lift | FIXED in the hall bay. At f0 it is down, at f16 rising and at f32 up: chassis, X arms, deck with rails and fitter, all below the beam. The west room's lift: finding 3. | `mewp_h.png` 3x, `mewp_w.png` 4x |

## Defect classes checked
| Class | Where | Seen |
|---|---|---|
| Things that vanish or are not shown | the tip; the tool cabinet | Tip: rock is seen landing but not falling (finding 1). Cabinet: hidden (finding 2). |
| Equipment against real practice | the skip tip, handler parking, forklift hand-over, scissor lifts | Finding 1 fails. The parking, forklift and hall lift are fine. |
| Parts through each other | cabinet in cabin; bench against cabin; skip over grizzly; loader and skip | Finding 2. Otherwise only occlusion; the 3D overlap check is 0. |
| Floating parts | scissor arms; cabin base; skip | West-room lift deck reads as floating (finding 3). The cabin looks grounded at 5x. |
| Hoists without ropes | fit_hall proof-load test | A dark rope is visible at f16. PASS |
| Snapping | seams logs; parking, forklift and scissor lift sequences | Seams 0. Smooth in all sequences I viewed. PASS |
| Toy-like or under-detailed | rooms sweep | Findings 2, 4 and 5. |
| Wash bay (fit_hall) | 4x, `washbay.png` | Slab, drains, rails, splash screen, and gantry beam on dunnage all present. The drains are flat black plates. PASS |
| Powerpack shop | 5x | Matches the text. PASS |
| Storage dig rooms | dig1_rooms west cut, f60, 3x (`sdig1.png`) | The jumbo has drill marks on the face. The cabin is fine. The scaler's body is hard to separate from the grey heap block. Not judged at 5x. |
| Finished parts identical to approved floors | unchanged log | 0 px on all 4 sheets. PASS |

## Research (6 web fetches: Commons API searches, plus 2 thumbnail downloads)
- Searches: "ore pass grizzly" (books only), "bottom dump mine car" (0 hits), "LHD dumping ore pass" (0 hits), "filetype:bitmap tipping skip" (search too busy), "filetype:bitmap Granby car" (1 hit), "filetype:bitmap ore chute grizzly mine" (0 hits).
- https://commons.wikimedia.org/wiki/File:Soudan_Underground_Mine_SP_IMG_1084_granby_car_intermediate_type.JPG: a Granby side-dump car. The body tips sideways on its frame and the side door swings out. It is emptied by rotating it, not through bottom flaps.
- https://commons.wikimedia.org/wiki/File:Goslar_-_UNESCO-Weltkulturerbe_Rammelsberg_Kraftzentrale_letzter_Hunt_(Haus_K)_(01-2).jpg: mine tubs on a tipping cradle frame. They are emptied by rotating them.
- https://commons.wikimedia.org/wiki/File:Grizzly_Hopper,_Force_Crag_Mine_-_geograph.org.uk_-_3474734.jpg (dbg8's copy): a grizzly bin wider than the vehicle, with its dark throat down to a chute. It supports the grizzly as drawn.
- Files are in `RUN/tmp/ad34/ref/`; the grid is `refgrid.jpg`.

## Coverage gaps (stopped on the guard nudge at 70%)
- Storage dig2_rooms rooms (`sdig2.png` was built but not opened) and the Storage fit views (fresh frames not opened). I relied on dbg8's fresh log: 0 px.
- Workshop dig_rooms north cut: viewed only at 3x f60 (jumbo, POL loader). The battery shop's closed face and the electronics heading scaler were not cropped.
- I did not open the stage sheets, `workshop_lessons_3x.png` or the GIFs.
- I did not check the forklift crate's bearers at 5x.
- I sampled most loops only at the frames named. I did not go through every frame.
- I made no fresh render and did no in-game run.
