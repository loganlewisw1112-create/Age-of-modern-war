# S3 life-support floors: art review 3 (s3-ad3, 2026-12-22)

| Module | Verdict | In one line |
|---|---|---|
| Water plant | **PASS** (ART DIRECTOR PASS - OWNER REVIEW PENDING) | Floor, machines and states at the bar. Both musts fixed. |
| Medicine floor | **PASS** (ART DIRECTOR PASS - OWNER REVIEW PENDING) | The strongest of the three, denser than Storage or Workshop. All musts fixed. |
| Hydroponics bay | **FIX (one loop)** | Racks, floor and four of the five loops pass. The seeder's tray vanishes in mid-air, away from the rack. |

PASS is not owner approval. When H5 is done, hydroponics needs only a look at the new `cycle_seeder.gif` and its row in
`cycle.png`, not another full review. Frame numbers count 8 a second from 0 (0-143). GIF coordinates are in the 3x GIF.

## The one must
**H5. Hydroponics, seeder: the tray disappears twice.** `hydro/cycle_seeder.gif`, and `cycle.png`, seeder pictures 3 and 7.
- **At the rack (the reason for FIX):** in frames 98-109 the seeder bends over open floor. The tray is still about 15 game px short of the
  rack post, nearly a body height. At 110 it is gone and nothing has been added to the rack. The caption and write-up say "slot it in".
- **At the table:** the tray is in the hands at 24, gone by 26, back at 62. No tray lies in front of the seeder meanwhile.
- **Do:** end the walk in front of the first bay of row 5, about tile (7.0, 10.55) instead of (6.45, 10.55), facing the rack. Move the tray from the
  hands on to a visible gap in a tier, and leave it there until the seeder's back is turned. Lay it on the table at 26-61, with plugs
  appearing in it. Take the extra walking time (about 3 s) from the sowing step.
- This is the same fault as H2 and H3 in review 2 (goods that vanish), so it is held to the same standard.

## Review 2 musts
| Must | Result | Where I saw it |
|---|---|---|
| S1 no sign on the lift deck | FIXED | All three `states.png` and `floor.png`: plain steel and four masts. The board has a case, a top edge and a cable, and shows only when stopped |
| S2 lights behind objects | FIXED | Medicine `machines.png`, granulator: the lamp stands behind the tower. Hydroponics No input: the amber lights pass behind the tomato rack |
| W1 element keeps its size | FIXED | `cycle_membrane_tech.gif`, every third frame: one length from 24 to 132; shorter only while it is inside the vessel |
| M1 one medicine import list | FIXED | `life/IMPORT.md` points to `medicine/IMPORT.md`, which lists six posts and the gate at x 5-7 |
| H1 racks | FIXED | `hydro/machines.png`: dark depth behind each tier, lamp bars, plants over the lip, recognisable young plants, a plug row that goes from bare cubes to seedlings |
| H2 harvester's crate | FIXED | `cycle_harvester.gif`: one crate size in hands, on the stand and on the hoist; heads go in one by one (9-72) |
| H3 packer | FIXED | `cycle_packer.gif`: heads out of the water (3-30), lid (33-39), crate to the line (42-54), empty one back (60-72), second crate on top (126) |
| H4 scissor lift | FIXED | `cycle_grower.gif`: arms join base and deck; from 36 the hands are at the top planted tier |

## The pictures nobody had checked
| Picture | Result |
|---|---|
| `cycle.png` (3) | All 16 rows complete, 8 pictures each. Only the seeder row does not show what its caption says |
| `machines.png` (3) | Good. Water pipes, valves and pumps join up; medicine is the best sheet of the set |
| `floor.png` (3) | Good. Labels match the objects |
| `scale_compare.png` | People, walls, lift and stairs match the approved floors |
| Compounder | Good, but one bin on the cart flashes (list, M-a) |
| Fermentation technician | Good: sample, light, analyser, log, back |
| Granulator operator | Good: bin sinks and refills, bowl comes out empty |
| Press operator | Good: bin keeps its size up and down the steps, hand reaches the tub |
| Medicine packer | Good: carton keeps its size, sits on the rollers, rolls away |
| QC analyst | Good, quiet |
| Nutrient technician | Good: in front of the manifold, no pipe crossed, hand at each tap |
| Seeder | **H5** |
| Filter operator | Good: hands on the turning wheel. The floor mat flashes (list, W-a) |
| Hydroponics packer | Good. Half hidden by the table, but the heads, lid and crate are readable |

**Loop points:** frames 140-143 and 0-3 of all 12 loops I stripped run on without a jump or a changed object.
**Feet:** I saw no slide at the sampled frames. I did not measure it.

## Hydroponics beside Storage and Workshop
At the bar now. The racks have more depth and variety than Storage's, and the floor is no emptier than the Workshop's middle.
The front left is the weakest part, but not something to reject. A real bay would have a tray washer with a drying rack of empty trays
there, and two or three wheeled trolleys of seedlings waiting to go to the racks. (My own knowledge, not from a photo I opened.)

## Fix at import (does not hold the sheets)
**Water**
- **W-a. Mat flashes.** `cycle_filter_operator.gif`, frames 45, 107 and 112: the work mat at about (270,183) jumps in front of the drain grating for
  one frame. Put mats and gratings in the still background in a fixed order: mat first, grating on top.
- **W-b. Control operator sits on nothing.** `cycle_control_operator.gif`, all frames: thighs level, no seat, hands short of the desk. Draw a
  stool with a post and foot under the operator at (11.55, 13.36), and move both toward the desk until the hands touch its edge.

**Medicine**
- **M-a. Cart bin flashes.** `cycle_compounder.gif`, 93-101: the full bin is lowered into the empty one already there; at frame 100 the cart is bare, at 101
  a bin is back. Set the full bin on the free half of the cart, then lift the empty one off. The cart must never be bare.
- **M-b. Air lock cross faces the screen.** `floor_plain.png` (895,495): it looks like a menu icon, unlike the wall crosses. Draw it in the plane of the
  glass wall below it, with a case 2 px thick, on the same post.

**Hydroponics**
- **H-a. Hoist roof flashes.** `cycle_harvester.gif`, frames 113 and 121, at (87,21): the roof switches between grey and yellow. Keep it
  grey with yellow edges all the time.
- **H-b. Loose pipe ends at the air handler.** `floor_plain.png`: a short blue stub lies on the plinth at (1360,649); remove it or join it to the
  condensate line. The two chilled-water pipes stop at (1451,551) and (1462,556) with no fitting; add a wall flange to each.
- **H-c. Idle collars on the crate stack.** `states.png`, Idle, about (1310,325): the round cyan collars look like a bowl with horns round a square stack.
  Use a square frame, as on the medicine pallets.
- **H-d. Building 3 shows full crops.** `states.png`, Building 3: no water or light is connected yet, but the racks are ripe. Draw empty trays.
- **H-e. Front left floor.** Add the tray washer and trolleys described above, between the packing table and row 6, outside the green lines and the seeder's path.

**All floors**
- **A-a.** At import, check every loop for one-frame changes in things that do not move. W-a and H-a look like drawing-order slips; I did not read the scripts to confirm it.

## Nice to have
- Water: the membrane technician holds the element by one end (30-39); hands nearer the middle would look heavier.
- Labels 7 and 18 still cover the granulator top on medicine `floor.png`; `machines.png` shows it clear.

## Not checked
- Loops were judged from extracted frames, not playing: every 3rd or 4th frame (grower every 6th, control operator every 5th), plus every frame at the doubtful places.
  A script compared all frames of all 16 loops for one-frame changes; I opened its largest hits, not every hit.
- Pump fitter and water chemist: only their `cycle.png` rows, plus ten frames of the fitter.
- The freeze dryer door opening and the bin carts' full trip: no loop file shows them.
- States are stills at half size; blinking was not seen. Reference photos were not reopened. No Godot, so positions were not
  checked against the scripts, nor game numbers against the sim.
