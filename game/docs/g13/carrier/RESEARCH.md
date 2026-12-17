# LOG-01d-R: the Human A freight carrier ("Dray"), research and contact sheet

Status: PROPOSAL, not approved by anyone. Art is drawn with the project's own kit. Every size and the payload are PROVISIONAL.
No sprite, unit definition or sim code was written. Numbers below come from `sheet_numbers.json` and `facts.json`
(written by the tools); where something was not run it says NOT VERIFIED.

Files: `carrier_sheet.png` (whole sheet) and its pages `carrier_facings.png`, `carrier_large.png`, `carrier_sequence.png`,
`carrier_goods.png`, `carrier_steer.png`, `carrier_bogie.png` (running-gear detail), `carrier_lineup.png`, `carrier_damage.png`,
`carrier_night.png`, `carrier_loading_loop.gif`, `native_1x_check.png` (true 1x). Tools: `tools/art/g13_carrier_model.gd` (model),
`tools/art/g13_carrier_sheet.gd` (cells), `docs/g13/carrier/compose_sheet.py` (pages, cross-sections, GIF, numbers).

Rebuild (one Godot process at a time):
`godot --headless --path . -s tools/art/g13_carrier_sheet.gd -- --tmp=<dir> --apc-src=<abs dir holding upg_models4.gd>`
then `python docs/g13/carrier/compose_sheet.py <dir> docs/g13/carrier`. The APC model is read at run time from that folder
(the owner-approved 2026-12-11 art-upgrade preview) and is never copied into the repo; without `--apc-src` the script says so and
skips every cell that shows the APC.

## 1. What it is

One tunnel vehicle that carries either a load of palletised goods or one vehicle through the Leviathan's gallery between
bunkers. It is a low flat-bed on seven axle lines, each side one bogie (a pair of 0.70 m tyres under a turntable): 28 tyres.
Each end has a bifold drive-on ramp that stows upright as an end gate, and two lamp towers. It is the same at both ends so it never
turns round. A vehicle drives on by itself up the lowered ramp; pallets ride on three chain conveyors sunk in the deck. It is
uncrewed and runs on the bunker's logistics order.

## 2. The passenger: the game's ordinary APC (`a_apc`)

The sheet carries `a_apc`, the eight-wheeled APC drawn by `static func apc` in `upg_models4.gd`, unaltered. Measured from the
model's own points (`K.measure_apc()`, printed in `facts.json`, constants checked against it): hull x -3.53 .. 3.56 (7.09 m),
widest part the mirrors at 1.84 each side (3.68 m), wheels radius 0.54 at x 2.35, 1.15, -0.75, -1.95 and y 1.02 .. 1.45,
remote weapon station top 2.94 m, whip aerial tips 3.38 m above its wheel bottoms.

**The Bulwark (`a_cg_apc`, the engineer APC with its 5.9 m dozer blade) does NOT fit this carrier.** Its blade is 5.9 m wide
against a 3.80 m deck and a 3.7 m carry limit. An earlier pass cut the blade off to make it fit; that showed a vehicle that does not
exist, so it is not done. The Bulwark is not carried.

Fit on the carrier: APC centred (origin at f 0.03); 1.92 m of deck ahead and 1.89 m behind (to the stowed gate faces); 0.06 m
between the mirrors and the deck edge each side; its wheels sit on the two outer conveyor channels, which close under flush plates.
Whip aerials are left standing: the model has no folded state and the drawing is not altered.

## 3. How it works

1. **Height.** Hydraulic legs move the deck between 0.80 m (loading), 0.90 m (travel) and 1.05 m (high). Tyres are 0.70 m, so the
   deck cannot kneel below 0.80 m.
2. **Loading a vehicle (about 40 s, PROVISIONAL).** Carrier kneels to 0.80 m, towers sink flush, the 2.4 m bifold ramp lowers
   (19.5 degrees, 2.26 m run). The vehicle drives up on its own wheels. If dead, a winch drum (0.5 m) under each end hauls it by its
   tow hook (seen in the sheet's winch cell: drum, flanges, wound cable, cable running out from under the end beam to the hook block). Ramp folds up, towers rise. Four spring-closed tie-down arms (yellow, 0.9 m, hinged on the curb inside the 3.80 m deck
   width; hinges reach 3.64 m) stand up and each pulls a chain with an orange lever binder to a hook ring on the APC's front or rear
   outer wheel hub. Four yellow wedge chocks close in ahead of the front wheels and behind the rear wheels, on each wheel path
   (0.50 m long, 0.30 m high). The deck rises to 0.90 m.
3. **Pallets.** Three recessed chain conveyors (0.30 m wide, 0.14 m deep, roller and link marks) carry pallets row by row: 3 x 6 = 18
   game pallets. Stakes and a side rail stand along both sides from the start of loading (step 1 of the goods strip already shows them up; they fold flat only for a vehicle) and a cargo strap goes over. For goods the arms stay folded (stakes, rail and strap
   hold the load); this is a change from the first text, which had the arms clamping the rail.
4. **Steering.** Every bogie swivels as a whole. Straight: either end leads. Crab: all bogies the same angle, slides sideways to a
   bay. Spin: bogies square to a circle, turns on the spot, only in a bay or portal chamber.
5. **Lamps.** White lamp bar and tower lamps at the leading end, red at the trailing end, swapping with direction; amber beacons;
   a lidar dome under each beacon; green battery lights on twelve hatched battery pods.
6. **Power.** Battery electric (SPMT power packs are 320 kWh class). No link power assumed (Q6).
7. **Autonomy.** Uncrewed; four lidar heads guide it; a player can take over by order.

## 4. Sizes (metres; 4 m per tile; soldier 1.8 m = 18 px). All PROVISIONAL.

| Item | Value | Source |
|---|---|---|
| Deck length / usable | 11.0 / 10.76 | model |
| Length, ramps stowed / one ramp down / both | 11.24 / 13.50 / 15.77 | facts.json |
| Width | 3.80 (arm hinges 3.64) | model |
| Deck height | 0.80 / 0.90 / 1.05 | model |
| Tower top (beacon) at travel; towers down | 3.62; 1.84 | facts.json |
| Wheels | 28 tyres, 0.70 dia, 0.24 wide, pair 0.52 wide, 7 axle lines 1.30 apart (gap 0.60) | model |
| Spine underside at the low height | 0.38 | facts.json |
| Pallets | 18 (3 x 6) | model |
| Payload | 30 t, a guess; set it from the game APC's mass, not from SPMT figures | none |

### Size checks (lane geometry as before: bore r 4.5 m, road 2.0 m below the bore centre, lane 4.26 m, maglev trough 3.8 m)

| Check | Result |
|---|---|
| Carrier 3.80 m in a 4.26 m lane | 0.23 m each side |
| Outer tower top 3.62 m | 0.89 m under the bore at that offset |
| APC weapon station top 3.865 m | 1.63 m clear |
| APC mirrors (1.84 off centre, 3.33 m) | 1.18 m clear |
| APC whip tips, standing (4.305 m) | 0.84 m clear (the least; Q1) |
| Portal door 12 x 9.6 m | easily; two 6 m lanes |

## 5. What cannot ride, and why

- The Bulwark (blade 5.9 m wide). Anything over 3.7 m wide, 10 m long, or about 3.3 m above its wheels, so the Anvil, Juggernaut,
  Overlords, aircraft, hover APCs and wide borers. Only the APC was measured; every other Human A vehicle is NOT VERIFIED (Q2).
- Fuel and bulk (pallets only; LOG-01c). Two vehicles at once. Surface travel (sim must decide; NOT VERIFIED).

## 6. References really opened

Photographs and images, downloaded with curl to `RUN/tmp/carr2/ref/` and opened with Read (not copied into the repo):

| Image | What was taken |
|---|---|
| Commons `Scheuerle_Fahrzeugfabrik_Self-Propelled_Modular_Transporter.png` (960 px thumb) | bogie on a turntable, tyres in pairs, axle lines close together |
| https://upload.wikimedia.org/wikipedia/commons/0/05/Robosoon-Dafang_SPMT.JPG | unladen SPMT: deep side member, bogie brackets, gap between axle lines under one tyre diameter |
| Commons `A_Fox_NBC-detection_vehicle_is_transported_by_a_HETS_trailer.jpg` (960 px thumb) | ramps upright at the tail, load mid-deck with clear deck each end, dual tyres |
| https://commons.wikimedia.org/wiki/Special:FilePath/Chain_binder_in_use.jpg | orange lever binder with chain and hook |
| https://commons.wikimedia.org/wiki/Special:FilePath/Lash_straps_on_a_RoRo_ship.jpg | lashing hooks and straps onto a vehicle |
| https://www.gainwellengineering.com/_next/image?url=%2Fshield-hauler.png | a VENDOR RENDER (not a photograph) of an underground shield hauler: very low chassis, fat tyres, yellow frames |

Two real photographs of a tunnel multi-service vehicle (a Rowa "rowatrain" MSV for the Brenner Base Tunnel TBM supply), opened with Read
from `RUN/tmp/ad3/ref/` (`msv2.jpg`, `msv3.jpg`; not copied into the repo):

| Image | What was taken |
|---|---|
| https://www.bbt-se.com/fileadmin/_processed_/0/a/csm_5848_MSV2_01_ac37328963.jpg (page https://www.bbt-se.com/en/newsroom/detail/multiservice-vehicle-for-tbm-supply/) | a long low vehicle with the same body at both ends, big single rubber tyres, white body: the double-ended low deck |
| https://www.bbt-se.com/fileadmin/_processed_/4/7/csm_5846_MSV_3_01_d6765a2c9a.jpg | flat deck between the two ends, close-set axle lines, red tail lamps and a round sensor head on the end face: the end lamps and the lidar domes on the towers |

The real MSV is crewed, with a cab at each end. The Dray is uncrewed by choice (Q5), so the cabs are replaced by the four lamp towers
with lidar domes, and it takes the real vehicle's low double-ended layout, not its cabs. A Commons "Zeche Zollern Fahrlader" file
(a crawler loader, not an MSV) was downloaded in an earlier pass and nothing is taken from it.

Text pages opened (2026-12-16): Herrenknecht MSV page, Wikipedia (Palletized Load System, Self-propelled modular transporter, M1070
HET), army.mil PLS article, Scheuerle SPMT page, patents US4043588, US4915567, US5131673. Used for: rubber-tyred tunnel supply
vehicle with steering rear wheels, PLS self loading under a minute, SPMT steering modes and height, flatrack lockdown that stays
locked on power loss, reversible low shuttle car.

### Damage references (opened 2026-12-16, for the heavy-damage smoke and fire)

7. https://commons.wikimedia.org/wiki/File:SC_199061-S_-_Flames_and_smoke_billow_from_gas_truck_which_accidentally_caught_fire_in_Bertring,_France._19_January,_1945._(52518790676).jpg
   (960px thumb opened). A burning truck: a short, very bright flame at the base, then a column of round, lumpy puffs, darkest and
   densest just above the fire, breaking into separate bulges with ragged edges as it rises and widens; the sky shows between the
   upper puffs. Taken: dark dense puffs at the source, lighter, wider and thinner going up, broken edges, flames kept small and bright.
8. https://commons.wikimedia.org/wiki/File:Dynamivska_str_barricades_on_fire._Euromaidan_Protests._Events_of_Jan_19,_2014-4.jpg
   (960px thumb opened). A burnt-out bus shell with fire inside: the openings in the body are black or glowing, flames come out of the
   openings, the frame stays standing. Taken: flames come out of the side of the burning battery pod (its open hatch is too small to show at this size, so the sheet does not claim it).
9. https://commons.wikimedia.org/wiki/File:7.16_blm_truck_smoke_r1.jpg (960px thumb opened). Not a burning vehicle: a wildfire plume behind
   a parked truck. Used only for the plume's shape: it leans with the wind, widens steadily and its edges thin out so the background shows.
   Taken: the slight lean (drift grows with height) and the translucent edge.

Method (from the approved Anvil art in the Anvil handoff package, read only): its smoke is translucent (alpha 0.3-0.55), round,
stacked puffs with no outline. The carrier's mesh renderer gives boxes a shaded, outlined solid face, which is why the earlier plume
came out as grey blocks. The carrier's smoke is therefore a pixel layer (`smoke_layer` in `g13_carrier_model.gd`) drawn into the 1x
image after the render: round puffs, alpha 0.92 at the fire down to about 0.3 at the top, edges broken by a 4x4 ordered dither.

## 7. What was run

- Cells: `r.sh steer,facing,large,seq,goods,line,dmg,night,bogie,gif` (114 cells; the GIF renders 72 frames, the GIF writer merges
  identical neighbours so the file stores 62; first and last stored frames are byte-identical), all with `--apc-src`.
  Pages, native_1x_check, GIF and `sheet_numbers.json` from `compose_sheet.py`.
- MOTION12 plan (not run, `anim12_check.gd --motion` NOT RUN): roll with `wheel_r_m 0.35`, wheel symmetry 4 (four lugs on each rim
  turn with the `spin` phase, 90 degree repeat), height cylinder for ride, bogie swivel for steer. The APC's wheels roll with its own
  8-fold pattern through its `ph` input. Compliance NOT VERIFIED.
- Not run: the game, any test.

## 8. Open questions (defaults)

| # | Question | Default |
|---|---|---|
| Q1 | Whip tips clear the bore by 0.84 m; mirrors sit 0.06 m inside the deck edge | Accept; the real fold-down of whips is the APC art's job |
| Q2 | Which other Human A vehicles fit | LOG-01d measures all against 3.7 x 10 x 3.3 m |
| Q3 | Payload, speed, cost, hit points | PROVISIONAL, 30 t |
| Q4 | Pallets for all keys | yes; LOG-01c sets the rate |
| Q5 | Uncrewed | yes |
| Q6 | Link power | battery only |
| Q7 | Lane margin 0.23 m | accept; no passing a stopped carrier |
| Q8 | One carrier per lane direction | yes |
| Q9 | HD pass | not before the sheet is approved |

## 9. Weak points

Steering in the iso views (crab and spin) differs only slightly from straight; the plan diagram and bogie detail carry it. At 1x a
tyre is 7 px, so the running gear is a sliver. The bogie detail is drawn at 10x game scale and is not what the game shows. The GIF's
fixed camera sees ramp B only from behind; sequence step 7 shows it from the near end. Whips stand.
