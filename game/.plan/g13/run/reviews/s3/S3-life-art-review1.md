# S3 life-support floors: art review 1 (s3-ad1, 2026-12-22)

| Module | Verdict | In one line |
|---|---|---|
| Water plant | **FIX** | Closest to the bar. Reads as a water plant at once. Broken pipe joints, states too alike, workers too few and hard to see. |
| Medicine floor | **FIX (largest)** | Does not read as medicine or as a cleanroom. Machines are thin, floor is empty, white workers vanish. |
| Hydroponics bay | **FIX** | The racks sell it at once. Pipes lie across the truck lane, the air handler is a blank box, the "no water" sign is hidden. |

No module passes, so nothing here is "ART DIRECTOR PASS". Coordinates are pixels in the named picture at full size.
Colours and machine choices are mostly right; this is a fix round, not a restart.

## What a player understands in five seconds (floor.png, labels ignored)
- **Water:** "Tanks, blue filters, pipes, a big white tank with a blue gauge: a water works." Correct.
- **Medicine:** "Some steel tanks and conveyor benches: a small factory, perhaps a brewery or a food plant." Wrong. The only pills are a few red pixels on the blister line.
- **Hydroponics:** "Lettuce and tomatoes under pink lamps: an indoor farm." Correct, and the best read of the three.

## Must fix on all three floors

**A1. Working and idle look the same.** `states.png`, top row. Between the working and idle panels only 3.0 % (water), 3.3 % (medicine) and 5.8 % (hydro) of the hall pixels change visibly. Idle, no input and no crew then share the same amber lamp pools, so the player sees "amber" three times. Each state needs one large sign of its own that survives half size:
- Working: machine lights and screens on, light pools at each machine, visible movement.
- Idle (store full): work lights off, machines dimmed, the full store as the loudest thing. Medicine's two extra pallets and hydro's crate stack are the right idea; water has only a thin gauge.
- No input: the empty source must be the loudest thing. Only medicine's bare orange rack does this today.
- No crew: see A3.

**A2. Workers are hard to find.** Storage and Workshop workers read because they wear a bright yellow top over dark navy trousers, many stand against plain floor pads, and there are more of them. Here, in each `floor.png`:
- Water: blue coveralls against blue pumps and vessels: membrane technician (1135,747), pump fitter (1204,777). The two in yellow vests, (1185,600) and (835,749), are found quickly. Put all four plant workers in the yellow vest; keep the chemist's white coat.
- Medicine: all-white figures among white machines (1092,521), (1147,575), (863,656), and pale blue ones (1008,662), (955,806). Keep the suit but add a strong coloured cap (`gea_fbd.jpg` shows a bright red one), blue mask and gloves, and dark boots.
- Hydro: green clothes beside green crops and tanks: grower (807,700), nutrient technician (1118,815). Give everyone the white vest and orange cap the harvester already has.
- Draw all 9 workers the sim asks for. Five or six in an 80 x 56 m hall looks abandoned, and the write-ups leave this open.

**A3. The "worker outline" in No crew is not a person.** `medicine/states.png`, about (437,2316): enlarged, it is a small amber stool: two legs and a bar, no head. The other two floors show the same mark. Draw a full 18 px figure with head, shoulders and legs, brighter than the ring.

**A4. Workers move at impossible speed.** Every loop is about 5.8 s, so long walks are squeezed. Worked out from the route points and times in the drawing scripts at 4 m per tile:

| Worker | Distance | Time | Speed |
|---|---|---|---|
| Harvester, walk back | about 20 m | 0.58 s | about 35 m/s |
| Compounder, each way | about 31 m | 1.4-1.5 s | about 21 m/s |
| Pump fitter | about 11 m | 1.0 s | about 11 m/s |
| Filter operator | about 9 m | 1.5 s | about 6 m/s |

A normal walk is about 1.4 m/s. The owner has asked for realistic animation and will reject people who dart across the floor. Lengthen each loop to fit the walk, or shorten the route (a trolley, a nearer drop point). Machine loops can stay at 48 frames and repeat under a longer worker loop.

**A5. Things pop at the loop point.**
- `cycle_granulator_op.gif`: in the last frame the bowl is full of white powder, in the next it is empty. It also never docks: it stops in front of the machine, though the write-up says "push the bowl home".
- `cycle_press_op.gif`: in the last frame the operator stands on the floor empty-handed; in the next they are on the step holding a bin.
- Show the bowl rolling under the granulator, locking and coming out empty; show the operator picking up the bin and stepping up.

**A6. Two cycle sheets are cut off.** `water/cycle.png` and `medicine/cycle.png` are blank (transparent) from about y 3200 down. Missing: most of control operator frames 5-8, most of the medicine packer, the whole QC analyst row. In several rows of the three sheets the fourth frame is also cut by the right edge. The owner cannot approve what is not there. Wrap the rows or split the sheet.

## Water plant: must fix
1. **The first pipe run is broken.** `floor.png` (1052,555): the brown pipe from raw tank 1 ends in a cap beside feed pump 1 (1052,575), and that pump has no outlet pipe. No pipe is visible from tank 2 to pump 2 (1085,555). Join tank to pump inlet and pump outlet to the filter header, for both. `uf_aqua.jpg` shows it.
2. **Two more loose ends.** Distribution pump 2 (680,663) has no pipes. The blue pipe off the ultrafiltration rack drops to a capped stub (1423,708) and leads nowhere, and it uses the "clean" blue before the water is clean.
3. **The ultrafiltration rack is bare tubes between posts.** (1362-1475, 610-712). `uf_waldsassen.jpg` shows a square steel frame and thick dark header pipes with elbows into the tubes. Add the frame, both headers and the elbows. This is the machine in the floor's title.
4. **Pipework is thin for a water works.** `ro_elprat.jpg` and `uf_aqua.jpg` show large flanged headers, valves and gauges. Add flanges, valves on the filter outlets, a second pipe layer by the reverse-osmosis banks, and cross-braces on their frames (`ro_north.jpg`).
5. **State signs (A1).** Idle: a far larger "full" sign on the clean tank than its thin gauge. No input: the warning triangle on raw tank 1 is good; keep it.

## Medicine floor: must fix
1. **Make it a cleanroom.** `floor.png`, area (680-1300, 565-890). It has the same cracked, stained concrete as a garage, and its "glass" reads as a handrail. The other two sides are only a painted line. Give it a smooth, seamless mid-tone floor (pale green or blue-grey, dark enough that white suits stand out), glass panes with visible reflections and a solid top rail, and low cut-away glass on the open sides. Reference: `BTEC_Bioreactors.jpg`, `gea_single.jpg`.
2. **Say "medicine" without a label.** Add large, plain signs: a green or white cross on the cartons and cold rack, big blister cards with coloured pills, racks of filled vials, an open bin of tablets at the press. Today the finished stock (1125,848) is plain brown boxes.
3. **Fill the empty floor.** Emptiest: the cleanroom's south-east (1050-1280, 750-845) and the strip between the drums and the lane (980-1150, 540-640). Storage and Workshop fill their zones with floor pads, goods and tools. Move machines closer, add pads, and use the space for a second packing station, bin racking and staged pallets.
4. **The two long lines are the weakest machines.** Vial line (780-930, 672-768) and blister line (1012-1200, 682-795) are low flat benches with boxes on top. `me_blister.jpg` shows a waist-high steel cabinet with a door, film running over several rollers, a big reel and people working at it. Give both a tall body with doors, guards, rollers and a control panel, and put a glass cover on the vial line.
5. **The tablet press lacks its body.** (918-1035, 610-718). `me_press2.jpg` shows a tall white housing with two hoppers fed by curved pipes from above. Ours is a low turntable and its hoppers have no feed. Add the housing and the pipes. The tablet bin is a closed yellow block that tablets land on; make it an open bin on a stand. The operator's step is a similar yellow block floating above its shadow (1010,674); make it a real step with treads.
6. **Fermenters and freeze dryer need their pipework.** Fermenters (1150-1258, 512-605): `BTEC_Bioreactors.jpg` is a mass of hoses, valves, gauges and tall control cabinets; ours has one white hose each. Freeze dryer (1335-1490, 620-725): in `Production_freeze_dryer.jpg` the domed door nearly fills the face plate; ours is a small wheel on a blank plate. Enlarge the door and fill the frame with pumps and pipes.

## Hydroponics bay: must fix
1. **Pipes lie across the truck lane.** `floor.png`: the yellow feed pipe crosses at floor level from (1144,735) to (1312,653), and the blue condensate pipe from (1280,789) to (1444,703). The write-up says the lane is kept clear. Put both in a covered floor trench or carry them overhead, as the water floor does.
2. **The air handler is a blank box.** (1310-1468, 610-720). It is the largest plain surface on the floor, with two fans stuck on. Add panel seams, access doors with handles, filter grilles, a coil section, pipes, a control box and roof detail. RESEARCH.md lists no photo of an air handler; find at least three first.
3. **The "no water" warning is hidden.** `hydro/states.png`: the sign sits behind the clean-water tank with only its tip showing, at about (1481,893). I could not see any crew either, though the caption says "crew checking". Bring sign and crew in front of the tank.
4. **Only some crops wilt without water.** The plug row's top tier stays bright green and the tomatoes stay red. The write-up says the crops turn yellow-brown. Wilt all six rows.
5. **The nutrient station is not connected.** The blue circulation pump (1042,840) joins nothing, and dose pumps A (1065,809) and B (1100,827) have no pipe to the yellow line; only the third does. Connect all four. The overhead blue pipe drops at a slant through the air to the tank (1173,728): use a vertical drop with a bracket.
6. **The rack faces are too regular.** Each tier repeats similar plants at even spacing, and the young row looks like dots on white boards. `hy_vf.jpg` shows deep shelves, leaves spilling over the tray edge and bright lamp bars above them. Vary the plants, let leaves overhang, and darken the depth behind them.

## Nice to have
- Water, Damaged: more spray and leaking water; water still pulses along the pipes and the UV lamps stay lit.
- Water: the control operator barely moves; I could not make out the radio call in the frames I sampled.
- Medicine: the white duct stops at the edge of the west door (650,437) instead of going through it. The blue feed pipe to the stills hangs unsupported, (615,455)-(720,530).
- Medicine: the packer's pallet never gains a carton. Hydro: the packer's crate never fills.
- Hydro: the crate stack, which is the food gauge, is partly hidden behind the germination cabinet (767,535).
- Label squares cover the grower (hydro 6) and a press hopper (medicine 7).

## Good, do not change
- **Water:** the process order, pipe colour code with moving pulses, the big clean tank, four blue filters with red hand wheels, bolted cartridge housings, blue reverse-osmosis banks, violet UV glow, pumps on red bases. The membrane technician drawing out, rinsing and returning an element is the best loop of the set.
- **Medicine:** the process order, fermenters with amber sight ports, three columns on tripod stands, perforated granulator bowl, the empty orange rack in No input, the extra pallets in Idle.
- **Hydro:** six racks at different growth stages, pink light on the floor, tomatoes on strings, the scissor lift, coloured dose tanks, the collapsed rack in Damaged.
- **All:** hall, lift, stairs, scale beside the approved floors, outline style, the red No power state, the building stages.

## Is each machine recognisable without its label?
- **Yes:** raw and clean tanks, filters, pumps, reverse-osmosis banks, UV reactor, fermenters (as steel vats), grow racks, tomato row, scissor lift, dose tanks, germination cabinet.
- **Partly:** ultrafiltration rack, cartridge housings, chromatography columns, freeze dryer, tablet press, granulator, weighing booth.
- **No:** vial line, blister line, QC bench, gowning room, air handler.

## Write-up claims against the pictures
| Claim | Result |
|---|---|
| Hydro: drive aisle kept clear | False: two pipes at floor level |
| Hydro: warning at the tank with no water | Drawn, but hidden behind the tank |
| Hydro: crops turn yellow-brown | Partly: plug row top tier and tomatoes do not |
| Medicine: glazed cleanroom | Two sides only, and they read as a railing |
| Medicine: granulator bowl pushed home | Not shown; the powder vanishes |
| No crew: a worker outline at every post | Reads as a stool |
| Water: feed pumps push into four filters | Pump 1 is not connected |
| Loops of 48 frames | 6 of the 16 GIFs hold 30-43 frames, some held longer; total time is about the same (5.8-5.9 s) |
| Photos looked at before drawing | The photo files are in the scratch folders and show what the list says. No air handler photo is listed |

## Not checked
- Stopped on ORCH's budget message, so there was no second look at these findings.
- `anim12_check.gd --motion` was not run (no Godot in this brief), so foot sliding is not measured. MOTION12 was searched, not read in full.
- GIFs: 11 evenly spaced frames of each, plus the first frame again. The loop point frame by frame only for compounder, press operator, granulator operator and harvester.
- Damaged, building and No power were seen as stills only; Damaged and No input have no GIF to judge.
- Storage and Workshop were judged from `scale_compare.png`; their own folders hold only a wireframe and a layout file, not opened.
- `FULL_FLOORS.md`, `IMPORT.md` and `G13_SCOPE.md` were read in part. Game numbers and the layout against the sim were not checked.
- Reference photos opened: 6 water, 9 medicine, 4 hydro. Not opened: `ro_quimpac`, `ro_contain`, `me_research`, `chrom_col`, `col_b`, `col_c`.
