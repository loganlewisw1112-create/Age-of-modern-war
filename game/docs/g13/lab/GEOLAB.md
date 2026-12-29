# Geology + materials lab (RES-03-R)

Status: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING. Design sheets only: no game code, no import. Every number is PROVISIONAL.

Sheets: `geolab_sheet.png`, `geolab_states.png`, loop `geolab_loop.gif`. Layout: `layout_geolab_v1.json`, `geolab_wireframe_v1.png`.
Drawn by `tools/art/g13_floor_geolab.gd`; layout and checks by `tools/art/g13_geolab_layout.py`. Sources: `../discoveries/RESEARCH.md`.

## Place

First of four equal bays, 40 x 20 m each, in the strip east of the main lab hall (x 80-168, y 0-56 m), 4 m of rock between them.
A 4 m tunnel with its own door leaves the hall at y 30-34. The corridor serves all four bays. The layout script runs nine checks and all pass:
inside the strip, lifts and stairs clear, no overlaps, clear of the maglev lifts and tubes, sample route, core route, tunnel mouth clear, equal bays, 3 m aisles.

## Rooms and how each works

| Room | How it works |
|---|---|
| Core store | rack 10 x 2.4 x 5 m; a stacker on a floor rail fetches one tray |
| Logging table | the tray passes under a scan arch |
| Cutting and thin sections | core saw, lapping plate, polishing bench: a slice becomes thin enough for light to pass |
| Microscope room | three microscopes show the slice in polarised light on their screens |
| Furnaces | two box furnaces to 1700 C; an arm lifts the glowing crucible to the cooling table |
| Presses | two load frames squeeze a block until it splits |
| Fume and dust plant | bag filter, scrubber, double filter, fan, stack |
| Sealed sample suite | dock, glove boxes, vault, its own exhaust |

Unknown samples come in a sealed box on a small cart, one lane in and one lane out.
Loop 18 s, 108 frames. Six staff posts, all residents.

## States

Dug, fitting out 1 and 2, working, no power, damaged, destroyed: same signs, lamps and light as the other full floors.

## Numbers, PROVISIONAL

First add-on lab with tunnel: 800 credits, 180 ore, 200 timber, 60 s, 25 power, taken unchanged from `../FULL_FLOORS.md` section 9. Staff 6, one per drawn post.
