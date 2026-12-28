# S3 civilian bunker: art review 4 (s3-ad4, 2026-12-22)

| Piece | Verdict | In one line |
|---|---|---|
| Residential quarters | **PASS WITH FIXES** | Cabins, washhouse, laundry and common room are at the bar. The berth racks, half of all homes, read as shop shelves. |
| Clinic wing | **PASS WITH FIXES** | Reads as a clinic at once. Four objects or states are wrong, and the version for a west wall is missing. |
| Life support | **PASS WITH FIXES** | The best of the four: the flow of air and heat can be followed. Three open pipe ends. |
| Commons | **PASS WITH FIXES** | Canteen, kitchen, classroom and hall read at once. The kettles do not read; the fire glow spills. |

When its "before" list is done and has been looked at, a piece is **ART DIRECTOR PASS - OWNER REVIEW PENDING**. That is not owner
approval. No full second review is needed: new crops of the listed places are enough.

I stopped at the orchestrator's budget message, before my last close looks; see "Not checked". Crops: `RUN/evidence/s3/ad4/`.
Frame numbers count from 0. "Game size" is `floor_plain.png` at 0.75, which matches the hall in the 1280 x 720 game pictures.

## Residential quarters

### Before it goes into the game
- **R1. Berth racks look like store shelves.** `floor_plain.png` (960-1260, 610-810); crop `res_racks.png`. Cream frames with white, red and
  dark specks in every cell look like the linen shelves just south of them. No sleeper can be made out, though the text says a third of the
  residents sleep behind curtains. *Should be:* one long mattress line per berth, a pillow at one end only and one blanket colour. On about a
  third of the berths, one plain dark curtain over most of the opening. In a few open berths, a head on the pillow. One clear ladder per rack instead
  of red step specks, and no small clutter. The linen shelves can stay as they are.
- **R2. Damaged does not show what its caption says.** `states.png`, Damaged; crop `res_damaged.png`. The caption says "burst washhouse main" and "duct
  down". The washhouse looks dry and whole, and the long duct still hangs unbroken from wall to laundry. Only the cabin fire reads. *Should be:* a
  real gap in the duct with the missing length on the aisle below, and a water jet with a blue pool over the washhouse floor. Otherwise remove the words.
- **R3. Hot water goes nowhere.** `floor_plain.png` (910-925, 535-550); crop `res_hot_water.png`. The red pipe ends in an open elbow beside the second
  cylinder, and the blue one stops just short of the washhouse wall. *Should be:* both run into that wall with a flange.
- **R4. The laundry basket vanishes.** `loop_laundry.gif`, frames 48-57; crop `res_laundry_basket_f44-59.png`. It is carried to the cupboard (47), is in
  neither the hands nor on the floor while the shirts are put away, and is back in the hands at 58. *Should be:* it stands on the floor beside the
  resident for those frames.
- **R5. Residents need their own layer.** About 60 figures are drawn by the floor script, and I found no switch like `GAME` / `RESIDENTS` in the commons
  script. In the game the simulation draws up to 60 residents itself (POP-02), so the floor would show them twice. Add the same switch. What a resident
  moves (washer door, shirts, blanket, blocks) must stand at rest when that resident is not drawn.

### Nice to have
- **No power:** torch pools are flat cream ovals with hard edges, like plates (crop `res_no_power_torches.png`). Use a soft, dimmer pool joined to the
  person by a short beam. The red emergency lamps are bare squares in the air: add a post or wall bracket.
- `loop_shift_worker.gif`: the mug appears in the hand. Take it from the table and put it back.
- The free end of the duct over the laundry stops at a post with no grille. Add one, so it has a purpose.
- The text is honest that there are 18 showers where the ship rule asks for 20. Two more would close the point.

## Clinic wing

### Before it goes into the game
- **C1. Dressing trolley.** `machines.png`, treatment couch panel, top left of the couch; crop `clinic_trolley_couch_sterilizer.png`. It is a grey heap
  that touches the couch, and medic 1 spends about half the loop at it. *Should be:* two flat shelves on four thin legs, white cloth on top, one blue
  bowl and one white roll. Leave 3-4 px of clear floor between trolley and couch.
- **C2. The sterilizer carries what looks like a red cross.** Same crop, right. The red hand wheel on the white door is a red X. The write-up itself says
  the red cross is a protected emblem and must not be used. *Should be:* a dark steel ring with a hub, on a larger round grey door.
- **C3. Damaged: a brown stain with a hard edge.** `states.png`, Damaged, lower right; crop `clinic_damaged_glow.png`. The fire glow is a flat brown patch
  that runs over the floor edge and the wall end on to the rock outside. *Should be:* a soft orange glow, cut off at the floor and walls.
- **C4. A wing behind the west wall is not drawn.** The write-up says so. The digging rules have a west zone (`sim/systems/understrike_works11.gd`, line 6), so
  a player can ask for it. *Should be:* a drawn west version with the door on the hall side, beds and signs turned the right way, and one check
  picture. If it is not ready, the game must refuse the west wall for this wing, with a reason.

### Nice to have
- No power: the two red lamps are large flat squares in mid-air, one over the bin (crop `clinic_no_power_lamps.png`). Make them small wall lamps.
- `loop_medic_dressing.gif`: wound and bandage are a few pixels. A bright white bandage about twice as long would show what is being done.
- `loop_medic_ward.gif`, frames 76-126: the medic stands against the drip and the patient, and the three merge. Move the medic half a step to the foot.
- Building 3 says "lights off", but the room is nearly as bright as when working. Dim it.

## Life support

### Before it goes into the game
- **L1. The supply duct ends in the air.** `floor_plain.png` (1395-1450, 540-580); crops `ls_duct_and_oxygen_end.png`, `ls_pipe_ends.png`. The big blue duct stops as a
  round cap above the grey box on the air handler. This is the one joint that shows the clean air leaving the machine. *Should be:* an elbow down into the
  box with a collar.
- **L2. Oxygen seems to run into the hot water.** Same crop. The green main comes down over the air handler and ends exactly at the corner of the red pipe.
  *Should be:* set it at least 6 px away and end it in a green nozzle on the grey box, as the text says ("feed oxygen into the supply air").
- **L3. The red pipe stops short of hot tank 1.** `floor_plain.png` (1145-1150, 705-712); crop `ls_pipe_ends.png`, top right. It ends in a cap beside the tank;
  the blue one reaches it. *Should be:* it enters the tank wall with a flange.

### Nice to have
- `cycle.png`, air engineer: the clean panel browns within about a second at frames 134-138 while the engineer stands there. Let it darken slowly from
  about 115, or swap to the next panel.
- The write-up admits that no photo of a liquid scrubber was opened. Open one or two and compare the towers. They read well as they are.
- No power: the engineer turning the manifold by hand is hard to find. Give that figure a torch.

## Commons

### Before it goes into the game
- **M1. The two kettles are not kettles.** `floor_plain.png` (825-890, 535-580); crop `com_kettles.png`. Close up there is a bowl between two pillars, but the bowl's
  side is grey on grey, so at game size a pale disc on two blocks looks like a stool or a small round table. *Should be:* a deeper, bright steel bowl with
  a dark rim, a tilting wheel, a tap and a raised lid. The label says 150 litres, the write-up says 2 m wide; a bowl that wide holds far more. Make the
  two agree or drop the figure.
- **M2. Damaged: the fire glow has a hard edge and crosses the wall.** `states.png`, Damaged, at the range; crop `com_damaged_glow.png`. The orange disc lies over the
  kitchen wall and on the drive aisle. Same cure as C3.
- **M3. Look at the new loop files once.** The seven `cycle_*.gif` of the two s3-art9 floors were written at 18:25, after my strips. I judged the
  source frames in the scratch folder, not these GIFs. Someone must play them once before the owner sees the sheets.

### Nice to have
- `cycle.png`, teacher: the text says hands go up. At 3x I could not see one. Raise two or three arms clearly above the heads.
- The pupils are adults. The write-up says there is no child figure, but the residential floor now has one: use it for the class and the empty play corner.
- `WRITEUP.md` calls this floor LIFE-01b. In `G13_SCOPE.md` that is the self-sufficiency readout; the canteen, hall and classroom are **POP-04**.
- The write-up says no photo of a kitchen, classroom or recreation room was opened. Open at least one of a tilting kettle for M1.

## What is good and must not change
- **Residential:** the open cabins with their own colours, the row lines on the floor, the day/moon panels, blue and coral washhouse doors, washing lines, play mat.
- **Clinic:** pale walls, green cross at the door, three beds with moving monitors, the cabinet that shows the stock, nine states that differ.
- **Life support:** duct colours that say where the air is, spray in the towers, the reserve windows, the lit reserve when full, the bottle change.
- **Commons:** the canteen as one clear block, tray belt, dish washer's loop, chairs on tables at night, ceiling down on the tables.

## The six questions
| | Residential | Clinic | Life support | Commons |
|---|---|---|---|---|
| Realism, sizes, flow | Good; R3 | Good | Good; L1-L3 | Good; M1 |
| Reads in two seconds | Yes, except racks | Yes | Yes | Yes |
| Layout, lift and stairs clear | Yes | Yes; C4 | Yes | Yes |
| States differ and are true | Damaged is not (R2) | Yes; C3 | Yes | Yes; M2 |
| Loops | 4 of 5 clean; R4 | 2 of 2 run on | 3 of 3 clean | 4 of 4 clean at the frames seen |
| Same standard as the finished floors | Yes, except racks | Yes | Yes | Yes |

**Numbers against `content13_s3.gd`:** 240 homes; clinic 4 x 3 tiles, 2 medics, 150 residents, 12 medicine; life support 600 residents, 3 engineers, 4800 air and
7200 heat (8 and 12 hours at 24 steps a day); commons 600 residents, 4 stewards. All agree with the write-ups.

**For the import:** `HALL_BLOCKS` has no rows yet for residential, life support or commons.

## Not checked
- Loops were judged from still strips, not playing: every 8th frame for residential and clinic, every 6th for life support and commons, closer at some places.
  A one-frame flash between those could be missed. s3-art8's own check lists no flashes in its loops; I did not repeat it. Sliding feet were not measured.
- Unfinished close looks: the server's hand-over of the plate, the cook's empty pan at the loop point (138-0), the pupils' hands, and whether the kitchen has a
  clear doorway to the dry store.
- Whether the bare red lamps also occur on the finished floors: not compared. That is why they are only "nice to have".
- Bottles, seats, toilets, showers and berths were not counted one by one. s3-art8's audit log says 240 of 240 berths reach the lift.
- `states.png` of commons was written again at 18:25, after I looked at the 17:53 file. Its size in bytes is the same; I did not open it again.
- Reference photos were not reopened, so research was judged from the write-ups. No Godot was run, and no `anim12_check.gd --motion`.
- `FULL_FLOORS.md` and the art rules in `G13_SCOPE.md` were read in part; `MOTION12_CONTRACT.md` was not opened.
