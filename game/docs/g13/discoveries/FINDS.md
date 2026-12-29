# Finds in the rock (DISC-01-R)

Status: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING. Design sheets only: no game code, no import. Every number is PROVISIONAL.

Sheets: `finds_chambers.png` (nine opened chambers), `finds_signs.png` (floor map marks, face of a dig, surface).
Drawn by `tools/art/g13_finds.gd`. Sources: `RESEARCH.md`.

## What the player sees

| Find | Origin group | In the rock | On the surface |
|---|---|---|---|
| Ore body | natural | rust-brown bands with a metallic core | red-brown stained ground, rusty boulders |
| Coarse-crystal body | natural | pink and white blocks, black needles | pale blocks in bare soil |
| Quartz vein and pocket | natural | thick white band, crystal clusters | a line of white teeth |
| Void | natural | black split, broken slabs, rope barrier | sunken rings, leaning fence posts |
| Wet cavern | natural | columns, hanging stones, flowstone, pool | collapsed mouth with ferns |
| Hot ground | natural | yellow crust, steam vents, mud pool; no lava | yellow ground, steam, dead trees |
| Cut and worn stone | ancient | nested door frames, steps, slabs, fallen pillar, worn marks | steps going down between two walls, lines of masonry |
| Ribs without a joint | nonhuman | seven equal curves, a door 1.1 m wide and 4.8 m high, seven-sided floor plates | seven even tips in a ring |
| Black plates | unknown | flat plates that pass through the bedding without a break, dust in even rings | one plate in a pale circle |

## How "different" reads without giving the origin away

- Nature is irregular and earthy.
- Cut stone has straight edges and wear.
- The ribs repeat in curves, have no joint, no right angle and do not fit a human body.
- The plates have no grain, no dust on them and no broken rock round them.
- HUD words describe the look only ("cut and worn stone"), never an origin word.
- The marks on the cut stone are stand-in strokes. The game must draw the glyphs from XG-02 there.

## Floor map marks

Three steps: broken amber ring (unknown), longer amber ring with the first colour (tentative), closed green ring with the material's pattern (supported).
Radius 1.15 tiles, drawn on the rock band beside the hall.

## Sizes

Chamber 28 x 20 m (7 x 5 tiles), wet cavern 40 x 28 m (10 x 7 tiles), walls 7.3 m, access drive 4 m wide.

## Seeding, PROVISIONAL

| Ore | Quartz | Coarse crystal | Void | Cavern | Hot ground | Cut stone | Ribs | Plates |
|---|---|---|---|---|---|---|---|---|
| 40 | 16 | 12 | 10 | 8 | 7 | 4 | 2 | 1 |

Natural 93 in 100, rare 7 in 100. Set against the scope's "natural geology by far the most common"; not tested in play.
Proposed limit: at most three rare finds in one match.
