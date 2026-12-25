# Atlas box trailer for the Blackline (working title, no name chosen)

Human A. Part of the HT-90 Atlas group. Owner's answers, 2026-12-23. Stills APPROVED by the owner 2026-12-23. All 24 clips APPROVED by the owner 2026-12-24. No stats, not in the G14 plan.

## Decided by the owner
- **Shape:** a large covered box trailer. Robots stand in slim charging docks against both side walls, with a walkway down the middle.
- **Load:** 26 robots: 24 regular Blacklines (four squads of 6) plus one heavy and its spotter in their own docks.
- **Outside:** disguised as an ordinary cargo trailer, with no Atlas name or badge.
- **Disguise in the game:** enemies see a cargo trailer. Scouts, or anyone close, can spot it. Opening a door, ramp or hatch ends it.
- **Exits:** rear ramp and side doors.
- **Roof gun:** a hatch in the roof opens and a heavy machine gun on a 360-degree swivel comes up, with a Blackline standing behind it. The gunner is one of the 24, so its squad is one short on the ground.
- **Parked:** recharge, rearm and light repairs.
- **Hover mechanic (new small unit):** two, one per wall, inside the trailer only. Docked, each is a flat black panel that almost melts into the wall, with one red eye. It slides out and unfolds two slim tool arms and small shrouded fans. It does light repairs on docked robots.
- **Tractor:** the standard HT-90.

## My readings, not confirmed
- "Transport only" was ticked together with recharge, rearm and light repairs. Read as: transport is its main job and the rest happens while parked.
- The gun answer began with "a", the option that also had smoke launchers. Read as: smoke is included.
- Badly broken robots still go to the Lifeline.

## Measured on the model
| Item | Figure |
|---|---|
| Truck and trailer together | 23.6 m long, 4.08 m wide over the mirrors, 4.45 m to the aerial tips |
| Trailer | 16.5 m long, 3.8 m wide, roof at 4.36 m, floor at 1.68 m, four axles |
| Docks | 12 a wall, 0.90 m apart |
| Walkway between the two rows of docked robots | 2.34 m clear |
| Gap between heavy and spotter | 1.28 m |
| Tallest docked robot | 2.08 m, under a 2.52 m ceiling |
| Heavy in its dock | 10 cm from the wall |
| Hover mechanic | 0.66 x 0.84 x 0.12 m |

## Clearance check (owner's request, 2026-12-23: wider, and the mechanic must fly past everything)
- `bash check.sh` builds every pose from the model and measures the exact distances against `rules.txt`; last result in `clearances.txt`: 0 rules failed. Rebuild the checker first with `cargo build --release` in `clear/`.
- Closest the mechanic gets to anything on its routes: 11 cm (a dock post at the front). Docked robots 16 cm on leaving the wall, then 0.58 m or more in the walkway. Under the stowed gun and the raised lift: 16 cm or more.
- Rule for the clips: the mechanic waits while the lift platform is moving. The gun rises first, then the gunner walks in under it and rides up. The gunner leaves its rifle in its dock.
- The heavy's gun on its back is 3.2 m tall and does not fit inside, so the gun is stowed in two halves by the ramp, one on each wall.
- Tightest machinery gap: gun and lift through the hatch, 4 cm.
- Not checked: the first step of the heavy and spotter out of their docks (the approved Mastodon docks hold them there).
- Fixed on the way: gun carriage cut the roof edge, roof lids swung down through the bay, open clamps of neighbouring docks crossed, heavy's dock touched the wall, the mechanic had no way out of its pocket before its fans opened.
- `before_wide/` holds the narrower version.

## Added 2026-12-23 (owner: "Add items 1 to 5")
1. **Rifle ammunition:** six full magazines in a wall clip beside every dock, 144 in all. Real Blackline magazines.
2. **Own power:** six battery modules in a cabinet at the front right, cable to the dock rail. Four lockers under the floor with two modules each. A quiet generator inside the false fridge unit on the nose. How long it lasts is not decided.
3. **Fire protection:** roof gun belts and the heavy's magazines now sit in an armoured locker with a roller shutter, front left. Weak outer wall panel behind it, shown only as hair seams. Four bottles by the lift, pipe along the ceiling, a nozzle over every dock. The breaching charges stay on their open shelf under the left mechanic, and the rifle magazines are open at the docks.
4. **Hidden cameras:** lenses in the holes of the four upper corner castings, two per corner. Screen with four views above each mechanic, small one by the ramp.
5. **Spare parts and tools:** rack under the right mechanic: a spare arm, five joint motors, two fans, four tool heads.

Moved to make room: heavy's dock 9 cm toward the ramp, front half of the heavy's gun 5 cm.
Model keys: `shutter`, `locker`, `nose` (0..1 open), `nopair`. Scenes: ammo, store, power, park, fix.

## Still missing (suggested, nothing decided)
Armour behind the ribs, lights that go dark before a door opens, hand releases for doors and ramp, a name.

## Clips chosen by the owner, 2026-12-23 (10 subjects, 23 clips)
| Subject | Clips |
|---|---|
| 1 Driving | road and a wide turn |
| 2 Unloading | fast assault; silent at night; inside view |
| 3 Roof gun | pop up, fire, go back down; fire while driving |
| 4 Heavy pair | out, join the gun, fire; inside view of the docks |
| 5 Mechanic | full repair run; swap a broken arm; two mechanics at once |
| 6 Return | board, dock, rearm; fast pickup under fire; damaged robots walk in on their own legs, dock and get fixed there |
| 7 Parked | unhitch and drive off; ambush |
| 8 Smoke | cover an escape; cover the unloading |
| 9 Hit | blast goes out, fire put out; same hit from inside |
| 10 Destroyed | hit, burns, robots get out; total loss; jackknife crash |

Left out by the owner: checkpoint, rough ground, full circle of fire, power on show, small-arms fire.

## Clip 24, asked for by the owner 2026-12-23: three-truck night raid (`box_raid`)
Owner's words: three of these trucks pull up to a large building, park in a semicircle and unload ALL their Blacklines; they organise outside and hold defensive positions while the rest unload; then they enter in coordination from several positions and ways: throwing or shooting a rope to climb the wall, front double doors and up the stairs, several windows, and one Blackline dropship hovering at the roof while its robots drop onto the roof and work down.
- Building: office block, SEVEN floors (owner 2026-12-23: "bigger - up to 7 floors"), front steps, double doors, flat roof with a stair hut.
- Time and style: NIGHT, quiet arrival, then doors, windows and roof at the same second. Owner's pick.
- Ending, in this order (owner: "a then c then d then b"): the teams meet and hold the building; the target (a prisoner or a case) is brought out under cover and loaded into a trailer; charges are placed, everyone pulls out and the building comes down; everyone has boarded and the trucks and dropship leave.
- Who does what (72 from the trucks, 12 from the dropship): 18 guard outward behind the trucks, 18 kneel in an arc and cover the windows, 12 take the front doors (six of them the stairs), 10 climb five ropes to windows on floors two to four, 8 go through ground-floor windows, 4 carry charges, 2 watch the left corner; the dropship team clears the top three floors downward, two hold the roof.
- Files: `raidcrew.gd` (who, where, when; its `report()` lists late or overlapping robots), `convoy.gd` (three trucks), `blackline_study/sites/office.gd`, `blackline_study/clips/box_raid.gd`. Render: `python -I raidvid.py box_raid bake`, then `video`.
- Not answered by the owner, my defaults, told to them: guards inside fight back once the raid starts; the front wall and roof fade away so all teams are seen inside.

## My design choices, for the owner to judge
- The back looks like container doors but is one ramp in two leaves.
- Each side door is a piece of the ribbed wall that drops outward and has steps on its inside.
- A false fridge unit on the nose explains the heat from the charging docks.
- Smoke tubes under four roof lids.
- Heavy and spotter kneel in their approved docks at the front, facing the ramp.

## Files
- Sheets: `out/designs/1_CLOSED.png` to `8_PARKED_ALONE.png`, made by `sheets.py`.
- Models: `ht90.gd`, `trailer.gd`, `ring_gun.gd`, `mechanic.gd`, `flight.gd` (the mechanic's routes), `atlas_kit.gd`. Scenes: `blackline_study/clips/zz_boxtrailer.gd`. Renderer: `still.py`.

## Carry over
- Dock look: `rack` and `rack_pose` in `blackline_study/veh_kit.gd`, and the approved frigate vault (picture 18).
- Heavy and spotter docks: the approved Mastodon and Nightline.
- Inside is Blackline black with very little red. No red shows outside while disguised.
- Approval order: stills first, then clips.

## Owner rules on markings and lights (2026-12-23)

- No Atlas name or badge anywhere on this truck: trailer sides, ramp, cab doors, grille. The box carries only a small size code, handling marks and the unit patch. (`ht90.gd` key `"plain"`; the other HT-90 trucks keep their badges.)
- The truck and trailer lights stay lit at night: corner lamps, the row of lamps along the bottom rail, cab markers. The owner loves them.
- Nothing else glows at night. The cables between cab and trailer are dark (`V.dull = true` in a night clip).

## Owner rule on damaged robots (2026-12-23)

No cot, stretcher or folding rack in the trailer. A damaged robot that still has both legs walks to its own dock as it is and the wall mechanic fixes it there. A robot in pieces is collected separately by the Lifeline. The folding rack was removed from `trailer.gd`; the clip `box_limp` replaces the carry-in clip.

## State (2026-12-24)

- All 23 trailer clips and the night raid are rendered, checked and APPROVED by the owner on 2026-12-24 ("Approve all 24").
- Videos: `blackline_study/final/video/box_*_side.mp4`; the raid also has `box_raid_close.mp4` (and `box_raid_close_small.mp4` for the phone). All of them play in `blackline_study/final/Blackline_clips.html`.
- The eight still sheets were redrawn on 2026-12-23 without badges and without the folding rack.
- Nothing is in G14. That waits for the owner.
