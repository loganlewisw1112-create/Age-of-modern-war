# LIFE POP-04: clinic wing (design sheets)

Status: design sheets, and the wing as it stands in the game (both walls). **Not approved.** Numbers that are not from
`content13_s3.gd` or a cited source are provisional.

Scripts: `tools/art/g13_life_clinic.gd` (wing, medics, states), `g13_life_clinic_sheets.gd` (sheets); furniture helpers and
people come from the residential scripts.

    godot --headless --path . -s tools/art/g13_life_clinic_sheets.gd -- --module=clinic

    godot --headless --path . -s tools/art/g13_life_clinic_export.gd          (game layers, assets/art/g13_life/clinic/)

Sheets here: `floor.png`, `floor_west.png` (the wing behind the west wall), `floor_plain.png` (game scale, with the hall in front), `states.png`, `machines.png`, `cycle.png`,
`loop_medic_dressing.gif`, `loop_medic_ward.gif` (4 x), `loop_wing.gif` (3 x).

From the game's rules: wing 4 x 3 tiles, two medics, serves 150 residents, holds 12 medicine, needs power.

## Layout in metres (16 x 12 m; x to the east, y toward the hall)

| Place | Tiles x, y | Real size | What it shows |
| --- | --- | --- | --- |
| Ward, 3 beds | centres x 0.5, 1.1, 1.7; y 0.18-0.72 | bed 2.2 x 0.96 m, 1.4 m between beds | drip with a drop chamber and tube to the arm, monitor with a running pulse, gas outlets, curtain gathered at the wall |
| Medicine cabinet | 2.18-2.66; 0.12-0.27 | 1.9 x 0.6 x 2.2 m | 3 shelves of 4 vials = the store of 12; the picture shows 9 |
| Counter | 2.74-3.12 | 1.5 m | instrument tray, sharps box, wall cupboards |
| Steam sterilizer | 3.18-3.46 | 1.1 x 0.9 x 1.75 m | round grey door with a dark steel ring wheel, gauge, steam when it opens, vent pipe into the wall |
| Fridge, sink, mirror | 3.52-3.98 | 0.7 m each | |
| Treatment couch | 2.40-2.94; 1.66-1.86 | 2.2 x 0.8 m, free on all sides | raised head part, drawers, paper sheet, exam lamp on a jointed arm, bin, stool |
| Dressing trolley | 1.70-1.90; 1.50-1.64 | 0.8 x 0.6 m, 2 m of clear floor to the couch | two flat shelves on four thin legs, white cloth, one blue bowl, one roll |
| Triage desk, scale | 0.46-0.92; 1.72-1.93 | 1.8 x 0.8 m | screen, records, column scale |
| Waiting bench, supplies, oxygen | west wall | bench 3 m | three cylinders feed the green pipe to the bed outlets |
| Door, north wall | x 2.2-2.8 in the hall wall (y = 3) | 2.4 m, wide enough for a bed | glass leaf slid open, lit green cross |
| Door, west wall | y 1.2-1.8 in the hall wall (x = 4) | the same | the same, cross and door turned to the hall |

A lane at least 1.6 m wide leads from the door to the desk, the couch and every bed. A green cross is used, not a red one:
the red cross is a protected emblem.

The hall wall in front is cut to a stub, as the game's floor view does. The sheets show the wing behind a north wall. Behind
the west wall the door is in the short side (x = 4) and the green way on the floor starts there (`floor_west.png`). Both doors
stand in the tile the digging rules open (`understrike_works11` `_access`). The room is the same on both sides: beds, cabinet
and state board stand on the two back walls, which face the eye either way, and the light comes from the same side.

## The two medics (30 s loops, 8 frames a second, walking at 1.4 m/s)

1. Teal scrubs, cap, mask, gloves. Unwinds the old bandage from the shin, takes a swab at the trolley, cleans the wound (it turns
   from dark to light red), fetches a dressing, presses it on, winds the new bandage, writes the record at the trolley.
2. White coat with a green cross. Opens the cabinet, takes a vial (it leaves its place on the shelf), fills the syringe, puts the
   vial back, walks to the second bed, injects into the drip (the bag turns amber), feels the pulse, writes it down, carries the
   used tray to the sterilizer, opens it, swaps it for the sterile one and sets that on the counter.

## States

Working; night (one medic at the desk lamp); no medicine (cabinet empty, struck-out vial on the board); no medics (patients
wait); no power (torches with soft spots, two small red wall lamps); damaged (rock
fall over fridge and sink, fire whose light ends at the floor's edge and the wall top, patients led out); building 1 dug and
ribbed, 2 wall frames and water pipes, 3 clad and furnished but empty and dark. A working clinic has no state board.

## In the game (`presentation/view/clinic_view13.gd`)

| Picture | When |
| --- | --- |
| `work` | medics and medicine there, somebody is ill: patients in bed and on the couch |
| `quiet` | the same, nobody ill: beds made, the medics wait |
| `input` | no medicine in the bunker |
| `nocrew`, `power`, `damaged`, `off` | no medics; no power; floor damaged (cleared of patients); switched off (dark, no board) |
| `build1` to `build3` | thirds of the fitting-out; while it is dug the view shows bare rock as for every wing |

The cabinet shows 0, 3, 6, 9 or 12 vials for the bunker's medicine stock. A medic is drawn only for a filled post. Waiting
patients and the patient led to the door are on the sheets only: residents who walk are drawn by the simulation (POP-02).

## Sources and what was taken (pictures only looked at, none copied here)

- Wikimedia Commons, `A_typical_examination_room_and_exam_table_in_a_doctor's_office._01.jpg`: couch with paper and drawers,
  stool, instruments on the wall.
- Wikimedia Commons, `Device_and_chair_set_up_in_a_medical_room_for_treatment_during_the_day.jpg`: lamp and screen on stands.
- Wikimedia Commons, `Operating_Room_and_Sterilization_DVIDS286912.jpg`: teal scrubs, cap, white gloves, steel instrument
  trays, sterilizer.
- Wikimedia Commons, `Casualty_Care_drills_aboard_the_USS_America_(8222867).jpg`: gloved hands at a dressing, casualty card,
  supplies on the wall.
- UK MSN 1844 (M) Amendment 1 (gov.uk): ships need a separate hospital with at least one single-tier bed.
- FGI outpatient guidance, read as a search summary only (page not opened): exam room 7.4 m2, 0.81 m free at the sides and foot
  of the couch.
