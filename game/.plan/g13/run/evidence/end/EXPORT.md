# The exported build of G13: how to make it, and what was proven (end-fix3, 2026-12-29)

State: branch g13-end in `G13_Dev/wt3`, before slices 7 and 9 were merged. The pack was made on 2026-12-29 between 02:18 and 02:55.
**The last export is made again on the final merged state of G13** (section 5).

## 1. Make it
Engine: Godot 4.7.2 stable. No export templates are installed and none were fetched, so there is no finished .exe yet. What was made and played is the **pack** (`--export-pack` needs no templates).
With templates installed the same preset makes the program: `--export-release "Windows Desktop" <folder>/g13.exe`. That was NOT TRIED.

In `game/`, with an own APPDATA folder, from Git Bash (`W` is the engine, `OUT` a folder outside the repository):

    git status --porcelain -uall > "$OUT/status_before.txt"
    timeout 5400 "$W" --headless --path . --export-pack "Windows Desktop" "$OUT/g13.pck" > "$OUT/export.log" 2>&1

- Preset: `export_presets.cfg`, all resources plus `*.json, *.rtsmap, *.cut, *.airpack, *.bin`; without `.plan`, `perf`, `docs`, `native`.
- Time: about 37 minutes when the pictures are already imported. The first run must import them all: 45 minutes were not enough (import done, packing at 34 %). Allow 90 minutes. The engine must not be stopped half way.
- Disk space: 1.3 GB for `.godot` (import cache) and 0.95 GB for the pack; have 5 GB free.
- Beside the pack belongs `bin/rts_core.dll` (the fast native part; it is never inside a pack). It is found beside the program and also in a folder `bin/` beside the program (both tried). Without it the game starts with two error lines about the missing extension and uses the slower script version.

## 2. Clean up afterwards
The export imports all art and writes into the source tree:
- 1260 untracked `.import` and `.uid` files. **Never commit them.** Remove them with `py -3.13 clean.py list "$OUT/status_before.txt"`, read the list, then the same with `delete` (run in `game/`; copy in `evidence/end/tools/clean.py`). The script holds one date, "older than the exports": set it to the start of your export first. It leaves files that were there before, older ones and those behind a link.
- 2362 `assets/**/*.import` files that git ignores, and `.godot/`. They are the import cache: keep them, or the next export takes the long way.
- `bin/~rts_core.dll`, a copy the engine makes while it runs. Delete it if it is left.

Then `git status` must show no `.import`, no `.uid` and no deleted file.

## 3. Play it
    mkdir play; cp "$W" play/game.exe; cp bin/rts_core.dll play/; cd play; ./game.exe --main-pack "$OUT/g13.pck"

The matches below were driven by `evidence/end/tools/play.sh` and `drive.gd` (every bunker, floor, back room and page, four camera turns).

## 4. What was proven
**It reads the pack, not the source tree.** The game ran as a copy of the engine in a folder with no project. `res://` has no place on the disk; `docs/G13_SCOPE.md`, `project.godot`, `portal.png` and `main.gd` are not found, while `main.gdc`, `project.binary` and `clinic/input_a.bin` are.

**Seven practice matches** at 1600x900 in a real window. All: ended by themselves with code 0, 0 error lines, 0 pink pictures.

| Match | Last tick | Seen by eye |
|---|---|---|
| slice 1 | 2027 | map, fog, floors, pages, camera turns |
| slice 2 | 2192 | floors, map |
| slice 3 | 3176 | homes, life support, water, medicine, hydroponics, commons |
| slice 4 | 3208 | rail station, transport hub, security floor |
| slice 5 | 3169 | all seven air floors, map |
| slice 6 | 2988 | base, finds page, civil page, storage with back rooms |
| slice 8 | 1315 | airfield, Drop Facility, Hangar, UGV Works and Bay, camera turns |

Contact sheets: `evidence/end/fix3/pack_s<N>_<k>.jpg`; logs `pack_s<N>.log`. Not every sheet was looked at; the pink count covers all pictures. Longest single frame: 765 ms (first opening of the station floor of slice 4); no floor hung.

The slice 6 match opens with no find dug and no lab built, so those rooms were drawn separately from the pack: nine kinds of find, the refinery and the main lab with its add-on strip, 58 pictures, 0 errors (`pack_rooms_finds.jpg`, `pack_rooms_lab.jpg`). Four add-on labs side by side and their damaged looks are set by the picture script, not played.

**Contents** (`pck.py`, `art.py`, `pack_probe.log`): 78,114 files. All 138 `.bin` files of the art are in the pack, have the right size and unpack. Every game picture has its imported copy, stored without loss. 611 of 36,641 pictures were compared pixel by pixel with the source: 610 look the same in every visible pixel. One differs in 877 almost invisible pixels (`g13_air/portal/cradle_skin_cover.png`): the import setting `fix_alpha_border` most likely repaints the colour of pixels that are at most 8 % solid. 130 pictures have such pixels. Nothing to see in the game.

Known and harmless: 138 `.len` files are not in the pack (notes for art tools, the game does not read them). `a_g13_carrier_states@2x.png` and its mask are not imported (40,700 pixels wide; the game does not load them). That setting lies in an `.import` file that git ignores: **a fresh clone does not have it**, and its first import may complain about these two sheets.

**Native part**: rts_core 0.6.5 loads and the simulation runs on its own thread in all matches (`pack_native.log` for the three places tried).

## 5. Look again at the last export
1. All matches again, with slices 7 and 9. In wt9 `presentation/hud/maglev_page13.gd` (line 1251 on 2026-12-29) read a picture with `Image.load_from_file`: that finds nothing in a pack. It must use `ArtFile13.image`.
2. Two mends are newer than this pack and were not seen in a pack:
   - shots stopped by active protection or reactive tiles end where they were stopped (`presentation/view/stopped13.gd`);
   - the PROTOCOL card no longer comes back over an open bunker floor (`presentation/ui7/protocol_advisor.gd`; seen in `pack_s6_7.jpg`, first picture).
3. `clean.py` again, and `git status`.
4. A real .exe, once the owner has export templates.

## 6. Still open when this was written
- `stop_b.log`: 46 pass, 1 fail. The failing test is the one for the PROTOCOL card; the test was wrong and is corrected, but not run again. `tmp/end-fix3/after2.sh` is the run that proves it, and that the stronger tests catch planted faults 21, 33 and 34.
- The pack itself lies in the session's scratchpad (`scratchpad/pack/g13.pck`). It is older than the two mends above.

## 7. The last export, on the final state of G13 (2026-12-29, merge a2ab7b902)
- Export 09:24 to 09:56, code 0, 1.21 GB. 24 error lines, all "Failed decoding WebP image" for the moving design pictures in `docs/g13/maglev/art`, which are not part of the game.
- All nine practice matches played from the pack by `evidence/end/tools/drive.gd`, extended by the maglev, grid, design, refit and blueprint pages (slice 9: two of its ten bunkers). All ended by themselves with code 0, 0 pink pictures, 0 script errors. One error line each, written while the engine closes ("5 resources still in use at exit").

| Match | Last tick | Longest single frame |
|---|---|---|
| slice 1 | 2367 | 80 ms |
| slice 2 | 2528 | 62 ms |
| slice 3 | 3522 | 270 ms |
| slice 4 | 3733 | 499 ms |
| slice 5 | 3515 | 53 ms |
| slice 6 | 3359 | 277 ms |
| slice 7 | 2965 | 380 ms |
| slice 8 | 1474 | 53 ms |
| slice 9 | 4828 | 335 ms |

- Looked at by eye: slice 7 (floors, designs, blueprints, map) and slice 9 (pages, floors, maglev hall and back rooms, map). The rest by the pink count only.
- 1,428 `.import` and `.uid` files of the export removed again. A real .exe still needs the export templates.
