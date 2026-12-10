# Brief: UA-03 BASILISK INTERCEPTOR FLOOR
- Board id: `fl-basilisk`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_basilisk.gd` (spec file stem `floor_basilisk`, name "UA-03 BASILISK INTERCEPTOR FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/basilisk/`. Frames: 32.
- Owner answers this floor must show: 1, 3, 4, 5, 6, 7, 8, 10, 12. Read `_shared.md` in this folder first.
- Aircraft: Basilisk, `BA` (tools/art/g13_basilisk_anim.gd): about 9 m long, 8 m span, 4.5 m folded (`tele` 0),
  lift turbines (`lift`, `lt`), side weapon bays (`bay`, `trap`).

## Openings (spec.tubes)
1. Ramp tube: kind ramp, axis n, 12 m wide at x 8..11, rising at 60 degrees from the rim (see `_basilisk_tube`,
   `_rise()` and `_rz()` in the sheet 1 reference for the ramp face and height function; rect
   [8, 11, -1 - rise, -1], gate [8, 11]). Sleds and the aircraft on them go in its `cross`.
2. Weapons lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5.
3. Hangar: room, axis n, rect [14, 17, -8, 0], gate [14, 17], hd 5. Holds 3 stowed Basilisks.

## The catapult (answer 12) - the heart of this floor
- TWO TRACKS in the tube and across the hall: the launch track (centre about x 8.8) and the return track (centre
  about x 10.2), each a linear-motor trough with stator segments (launch coaster style: fins along the track centre).
- FOUR SLEDS circulate: up the launch track, release at the top (out of sight), cross to the return track, ride down
  into the hall, onto a TRANSFER TABLE (a switch table that slides sideways on its own cross rails, about y 8.6..10)
  which carries the sled across to the launch track, then forward under the loader, then to the ramp foot.
- Make the loop exactly ONE shot: give each sled a position s = (i + PH) mod 4 along one closed path, so after one
  loop every sled stands where the next one stood. Segment 0..1: ramp foot, launch, up and out of sight. 1..2: out
  of sight, then down the return track into the hall. 2..3: to the transfer table and across. 3..4: under the
  loader (unload, load), forward to the ramp foot.
- A RETURNING Basilisk rides down on each return sled (answer 12: returners settle onto an empty sled at the top).
- READY CAROUSEL: a turntable about 7 tiles across centred near (14.5, 6.5), six radial berths each holding an
  interceptor with wings folded, turning one berth (60 degrees) per shot. At the berth beside the tracks the LOADER
  (a transfer gantry over the launch track and that berth) lifts the returner off the sled into the empty berth, the
  carousel turns, and the loader sets the next armed interceptor on the sled. Each berth's aircraft moves on to the
  state the next berth had, so the carousel looks the same after each shot. Around the carousel: a rearm and refuel
  station (a robot swapping pre-packed side-bay racks, answer 10; a hydrant fuel arm, answer 6) and an inspection
  platform with a crew.
- ALERT: the interceptor on the sled at the ramp foot has its turbines spun up and a beacon spinning.
- DRIVE: linear-motor drive cabinets (kit `cabinet()`) beside the tracks with a bus duct from the services shaft;
  label them as fed from the air wing energy bank on the stores floor (answer 7).

## Other zones (tiles)
- Weapons prep x 5.2..7.6, y 0.3..4.6: lift platform, packed side-bay racks (kit `pack()`), a cart taking racks to
  the rearm station.
- Hangar apron in front of the door [14, 17], feeding the carousel's north berth.
- Pulse line y 10.6..13.8, x 6.4..19.6: five stations of about 2.6 tiles, airframes along x on `agv()` carts:
  FRAME, ROBOT DRILLING AND RIVETING, ENGINES AND LIFT TURBINES, WEAPON BAYS AND SYSTEMS, TEST AND FOLD (answer 3).
- Repair and refit bay x 3.3..6.2, y 5.2..9.2, between the main lift and the tracks: a damaged Basilisk on jacks.
- Booth (scramble control) x 0.2..3.0, y 12.4..13.8.
- Keep the carousel, loader and transfer table clear of the pulse line; move things a little if they collide, and
  say what you moved.

## Strip (8)
Alert on the sled at the ramp foot; launch up the ramp; a returner riding down the return track; the transfer table
carrying the sled across; the loader lifting the returner into the empty berth; the carousel turning; the loader
setting the next interceptor on the sled; rearm and refuel at the carousel station.

## Close-ups (suggested)
The ramp foot with both tracks; the loader and transfer table; the carousel with the rearm station; a pulse line
station.
