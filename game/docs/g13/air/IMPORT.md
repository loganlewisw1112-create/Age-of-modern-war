# G13 slice 5: air wing art in the game

What the owner approved, where it is in the game, how it was brought in and what does not exist yet. No picture was redrawn, scaled or recoloured.

## Aircraft

| Set | From | Facings | Frames | In the game | Team colour |
|---|---|---|---|---|---|
| Wyvern | `docs/g13/anim/wyvern/` | 16 | 78 | `assets/art/g13_air/wyvern/` | yes |
| Gryphon | `docs/g13/anim/gryphon/` | 16 | 93 | `assets/art/g13_air/gryphon/` | none in the approved art |
| Basilisk | `docs/g13/anim/basilisk/` | 16 | 77 | `assets/art/g13_air/basilisk/` | yes |
| Seraph | `docs/g13/anim/seraph/` | 16 | 76 | `assets/art/g13_air/seraph/` | none in the approved art |
| Furies (Strix, Harpy, Halo) | `docs/g13/anim/furies/` | 8 | 338 | `assets/art/g13_air/furies/` | Strix and Halo; Harpy has none |

Every sheet, sequence and effect of the five approved manifests is in, at 1x and at @2x, with the shadow of every frame. The states of each aircraft are the sequences in its manifest.

`tools/art/g13_air_import.py` cuts the sheets into chunks (one sequence in one facing row), trims clear borders, packs each chunk as lossless WebP and writes one `.airpack` per density. It
then reads every chunk back and compares every cell of every sheet (colour, shadow, team pixels, both densities) with the approved file; it fails on one different pixel. What lies under a fully
clear pixel is not kept. `.airpack` is an extension Godot does not import, so the art is on the disk and in memory once.

For another aircraft in this format (G14): `py -3.13 tools/art/g13_air_import.py --manifest=<file> --name=<name> --out=<dir>`, then `art.open("<name>", "res://assets/art/<dir>/")`. The manifest's
own facing count, cell sizes and ground points are used; nothing about the five is built in.

## Floors

In the owner's bunker order, shallow to deep. `tools/art/g13_air_floor_layers.gd` has the approved drawing scripts (`tools/art/g13_floor_<view>.gd`, unchanged) render every frame in layers;
`tools/art/g13_air_floor_pack.py` packs them.

| Floor | Views in the game | Frames of the loop | What the picture shows |
|---|---|---|---|
| Basilisk | `basilisk_full` | 32 | hall with the build line, the rack hangar behind it, the ramp tube |
| Seraph | `seraph_rooms`; `seraph_module` once the build module is bought | 48, 48 | `rooms`: hall, workshop, cradle tube; `module`: hall, the module hangar, the transfer bay (2140 px wide, it pans) |
| Hospital | `hospital_rooms` | 32 | hall with its wards, the supply room behind it |
| Gryphon | `gryphon_lift`; `gryphon_turn` for the turn-round | 96, 128 | hall with the build line, hangar, central tube; `lift` also the workshop beside it |
| Wyvern | `wyvern_full`; `wyvern_turn` for the turn-round | 128, 128 | hall with the build line, hangar, central tube; `full` also the rooms behind and beside it |
| Furies | `furies_lift` | 32 | hall, central tube, the two rooms behind it |
| Deep stores | `stores_lift` | 32 | hall, the two rooms behind it |

Layers: 0 ground (rock, rooms, tubes, floor), 1 what lies flat on it (shadows, painted marks, plates and pits level with the floor), 2 to 6 what stands, from the back to the front, each with
`depth_tiles`, the key a vehicle is sorted by (as in `full_floor_view13`). Every pixel is in exactly one layer. Each layer is a still picture plus the 32 px tiles that move; 16 frames of the
loop are one chunk.

Checks at packing, for every frame: the layers read back from the pack are the rendered pieces (0 pixels differ); put together they are the finished frame of the same render (every 16th frame and the
key frame, 0 differ); the key frame is the approved still in `docs/g13/contact/floors/` (0 pixels differ in all ten).

After most floors were approved the kit's rock grew by one row of tiles at the right edge (commit 8cb7f6646, made for the Seraph tube). The approved stills do not have that strip, so the
approved pixels are used there (Basilisk and Deep stores 6,223 pixels, Furies 18, the others none). There is one approved still per
view. The other frames come from the approved drawing scripts; the renderer takes two short cuts to save time, and one middle frame of every view was drawn again without them (`--plain`): the same pixels.

## Size

| Aircraft | On disk | Hovering, 1x | Hovering, @2x | Largest sequence, 1x | Largest sequence, @2x |
|---|---|---|---|---|---|
| Wyvern | 16.7 MB | 0.7 MB | 2.7 MB | 1.2 MB (deck deck) | 4.6 MB (deck deck) |
| Gryphon | 30.8 MB | 1.7 MB | 6.8 MB | 2.7 MB (salvo salvo_0) | 10.6 MB (salvo salvo_0) |
| Basilisk | 7.5 MB | 0.2 MB | 1.0 MB | 0.5 MB (damage crash_0) | 2.0 MB (damage crash_0) |
| Seraph | 32.7 MB | 1.3 MB | 5.2 MB | 2.3 MB (land glide_0) | 9.2 MB (land glide_0) |
| Furies | 3.5 MB | 0.0 MB | 0.2 MB | 0.1 MB (strix_w crash_0) | 0.2 MB (strix_w crash_0) |

| Floor view | On disk | In memory while shown |
|---|---|---|
| `basilisk_full` | 1.31 MB | 43.3 MB |
| `seraph_rooms` | 2.36 MB | 47.8 MB |
| `seraph_module` | 1.78 MB | 40.8 MB |
| `hospital_rooms` | 0.90 MB | 34.2 MB |
| `gryphon_lift` | 5.46 MB | 54.3 MB |
| `gryphon_turn` | 3.93 MB | 43.3 MB |
| `wyvern_full` | 3.74 MB | 39.6 MB |
| `wyvern_turn` | 4.42 MB | 44.4 MB |
| `furies_lift` | 1.04 MB | 38.1 MB |
| `stores_lift` | 1.01 MB | 33.1 MB |

All together 117.0 MB on disk.

MB = 1,000,000 bytes. Memory is texture bytes counted from the packs, in the facing that needs most; a floor counts its still picture and the two largest neighbouring parts of its loop.

Budget for all air wing pictures together: 128 MB (PROVISIONAL), never passed; a full budget lets the least recently drawn pictures go, then draws aircraft from the 1x art. One hovering aircraft holds one chunk; a floor on screen holds its still picture and two chunks of its loop.

## What does not exist yet

No approved art was found for these; nothing was invented in their place.

1. The three iris portals on the surface (central, interceptor, medevac): shut, opening, open.
2. Pop-up gun turrets, point-defence guns and the blast collar round a portal.
3. The surface pad and its pad lift. `a_g13_air_portal` and `a_g13_air_pad` have no picture.
4. The Furies' launch cells as part of the surface collar.
5. The tubes on their own. They exist only as drawn in the floor pictures, from the floor that looks into them.
6. Floor states other than running: being dug, fitted out, no power, emergency, shutdown, damaged, destroyed.
7. Catapult sled, cradle and portal feed as separate pictures: they are only in the floor pictures and in the aircraft's own launch frames.
8. Floors at @2x. Aircraft have it.
9. Team colours on Gryphon, Seraph and Harpy: the approved sheets have no team pixels.

Not brought in although approved: the single-room views of the floors (`main`, `build`, `hangar`, `lift`, `store`, `strix`, `harpy`, `halo`, `ramphead`). The full views above show those rooms.

## Two lines in shared files that the owner of those files must add

- `export_presets.cfg`, `include_filter`: add `*.airpack`. Without it an exported game has no air wing art. (Tests and the editor read it already.)
- `.gitattributes`: `*.airpack binary`.
