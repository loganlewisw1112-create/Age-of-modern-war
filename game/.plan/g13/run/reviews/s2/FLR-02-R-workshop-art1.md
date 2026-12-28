# FLR-02-R Vehicle workshop dig and fit-out stages: art director review 1 (ad30, Opus 5.5)

**Verdict: ACCEPT** (ART DIRECTOR PASS - OWNER REVIEW PENDING, per A52). I found no blocking defect. There are 4 minor findings
and 1 observation for the owner. Review ended early on the budget guard's nudge (76%), at about 45 of 75 calls; what was not
looked at is listed under NOT VERIFIED.

## Check lines (re-run by me, logs in `RUN/evidence/s2/`)
- `ad30-parse.log`: `PARSE res://tools/art/g13_stage_workshop.gd OK`, `PARSE res://tools/art/g13_floor_workshop_stage.gd OK`.
- The audit (`tmp/s2-art4a/audit.gd`, one Godot) wrote `RUN/tmp/ad30/audit.json`: `AUDIT dig_hall frames 128`, `dig_rooms 128`, `fit_hall 64`, `fit_rooms 64`, `AUDIT DONE`.
- `ad30-seams.log`: `VIOLATIONS: 0`, with 0 clashing pairs in all 4 views. LHD 0.90 m against 1.00; handler and forklift 0.74 and 0.73 against 0.80;
  test load 0.135 m against 0.150 (A47); walkers 0.31 m against 0.75, turning at most 45.0 degrees.
- `ad30-screen.log`: `SCREEN OVERLAPS (duct x vehicle): 0`; `static gate part x duct: 0   3D OVERLAPS: 0`; `DUCT ENDS UNCONNECTED: 0 of 3072`.
- `ad30-unchanged.log`: `floor_workshop_sheet.png` and `floor_workshop_rooms_sheet.png` both show `differing pixels: 0`. This compares s2-art4a's
  existing renders, made at 17:10 and 17:19, after the last generator edit at 16:45:28. I did not render them again.
- `ad30-gifs.log`: 4 GIFs, each 1760x920 at 500 ms; dig 128 frames, fit 64 frames, matching the PNG frame counts.

## Defect classes looked for, and what I saw (3x crops in `RUN/tmp/ad30/`)
| Class | Frames / crop | Seen |
|---|---|---|
| Floating or unconnected ducts, gate boom (A50) | dig_rooms f0, f40 `a_gate.png` | The fan riser comes out of the drum and runs to the west jamb. The boom on the east post is clear of the duct. PASS |
| Vehicles stepping too far or spinning | dig f20/30/38/44 `b_banks.png` + seams | The loader and handler move smoothly with no spin; seams finds 0. PASS |
| Parts through each other | all crops + seams/screen | None seen; 0 in the 3D checks. PASS |
| Rock, lining, jumbo (toy-like or under-detailed) | dig_rooms f64/f100 `c_jumbo.png` | Faceted rock with dark joints. The two-boom jumbo has red drifters and a canopy, the drill pattern is on the face, and a crewman stands clear. PASS |
| Shotcrete manipulator | dig_rooms f64/f72/f100 `d_booth.png`, `e_manip.png` (6x) | Reads as a manipulator at 1-3x; see finding 2 |
| Hoist without ropes; load test (A47) | fit_rooms f0/f32 `f_load.png` | Two dark rope falls run plumb from the trolley to the hook and spreader. The blocks rise and fall. PASS |
| Girder B, end trucks, crated trolley | fit_rooms f0/f32 `g_girderB.png` | The girder sits on dunnage with handrail stanchions, clear of the runway column. The end truck shows its blue motor and the crate is wrapped. PASS (end truck wheels hard to see at 3x) |
| Booth erection | fit_rooms f32/f48 `h_booth.png` | Dark filter bank at the far end, white panels with posts beyond, plenum grid, grates, and a fitter on a tower that moves between frames. PASS |
| Weld, battery and fabrication shop | fit_rooms f32/f48 `i_weld.png` | Plasma table with its gantry parked, red screens with a welder, a sheeted brake with straps, panels on the floor. PASS |
| Finished parts identical to the approved floor | unchanged log | 0 px on both approved sheets. The floating reel-bank housing (box at z 4.6-5.3 m with no hanger) is the approved `_reels` geometry, not a stage fault |
| Labels over art | sheet at half size | None; captions sit under each panel. PASS |
| Matches real practice (RESEARCH photos) | RESEARCH.md workshop table | Bridge crane order (runway, then bridge) and the booth panels, grates and filter frames match the cited photos. The proof-load blocks and the erection order are stated NOT VERIFIED there. I opened no photo myself |

## Findings
1. **Minor. dig hall and dig rooms f38-f50: the banksman stands 0.75 m beside the skip handler's flank** while it lifts the skip
   (audit: person at (12.0, 2.95) and handler centre (12.0, 2.55), a 0.4-tile = 1.6 m centre gap; the handler body is ±0.65 m).
   On screen at 3x his figure is drawn over the handler's nose (`b_banks.png` f38, f44). Real practice keeps a banksman out of the
   machine's reach and in the driver's view. This is the same position as the accepted Storage dig (storage_stage.gd:523), so it is not a
   regression. **Fix:** move the banksman about 1 tile further south or west (for example (8.6, 4.4) local), in sight of the tip.
2. **Minor. dig rooms, booth manipulator (f64, f72, f100, `e_manip.png` at 6x):** the boom is a thick yellow bar joined to the carrier
   only by 1 px lines, so close up it reads as a bar floating above the carrier. No spray stream runs from the nozzle to the wall; the
   `_spray` specks sit at x rx-1.6 and are not seen at the nozzle. art4c lesson 6 says the same. **Fix:** draw the boom's base section
   as a solid 2-3 px member from a turret on the carrier, and a short grey plume from the nozzle to the wall it is spraying.
3. **Minor (provenance). The dig frames were rendered by a Godot process started 16:44:32** (`tmp/s2-art4a/logs/all.out`), before the
   16:45:28 edit to `g13_floor_workshop_stage.gd`. That edit is the fit rope falls in `_load_test` (fit-only code), so the dig pixels
   should match the current code. My audit and checks ran on the current code, but I did not prove pixel equality for dig. **Fix:** none
   needed unless the dig views are re-rendered for another reason; note it in STAGES evidence.
4. **Minor (check coverage). fit_hall seams lists no walkers**, but STAGES says "two fitters carry crates along the aisles" in the hall.
   Only `walker_n13.5` and `walker_w7.0` are logged, in the rooms view. Either the hall carriers are not logged by `_vlog` (so their steps
   and turns go unchecked) or they are the same two walkers. **Fix:** log every hall walker, or reword STAGES.

## Observation for the owner (no action for this item)
The hall mucking chain (loader route, skip, handler, hopper, banksman) runs on the Storage dig2 clock with the same positions, because
the POL gate sits where the Storage dust-room gate does. The two floors' dig halls will look the same in motion. The plan allows a
shared stage kit; the owner may want a different route per floor later.

## NOT VERIFIED
- Frames I looked at: dig_rooms f0, 20, 30, 38, 40, 44, 64, 72, 100; fit_rooms f0, 32, 48; the overviews dig_rooms f64 and
  fit_rooms f32; the sheet at half size. I did not open the dig_hall or fit_hall frames individually; they are the same scene as the
  rooms views' hall part. I did not open `workshop_lessons_3x.png`.
- Not cropped: the small G12 workshop props in the dig hall (Viper, engine stand, cabinet), the wash bay gantry parts on dunnage, the
  battery shop and electronics room at 3x, and the forklift crate cycle.
- No research photo opened and 0 web fetches. I did not check the GIF pixels against the PNGs (the GIFs are cropped and quantized; frame
  counts and timing match).
