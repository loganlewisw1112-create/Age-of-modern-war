# Brief: UA-01 WYVERN STRIKE FLOOR
- Board id: `fl-wyvern`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_wyvern.gd` (spec file stem `floor_wyvern`, name "UA-01 WYVERN STRIKE FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/wyvern/`. Frames: 32.
- Owner answers this floor must show: 1, 3, 4, 5, 6, 7, 8, 9, 10. Read `_shared.md` in this folder first.
- Aircraft: Wyvern, `WY` (tools/art/g13_wyvern_anim.gd): about 16 m long, 11 m span, 6 m folded.

## Openings (spec.tubes)
1. Central tube: shaft, axis w, rect [-13.5, -1.0, 0.75, 13.25], gate [5, 9]. The deck and the jets on it go in its
   `cross`.
2. Hangar: room, axis n, rect [12, 16, -9, 0], gate [12, 16], hd 6. Holds 2 stowed Wyverns nose to tail, noses
   south. Jets leaving it go in its `cross`.
3. Weapons lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5.

## Zones (tiles)
- Deck lane y 5..9, x 0..11. The long two-jet deck (answer 9): 36 m (9 tiles), half-width about 1.3 tiles, home at
  x 1.5..10.5, out in the tube at x -11.5..-2.5 (use kit `deck()` and `deck_rails()`). Two Wyverns nose to tail,
  noses west: front spot centre about x 3.7, rear about x 8.2 (deck at home). A deck trolley rolls the rear jet
  forward to the launch spot. A water-cooled jet blast deflector panel hinges up out of the deck between the two
  spots while the front jet lifts. A fuel arm and a pack-swap robot stand at the deck side at the home position, and
  a second fuel arm rides on the deck base for the pit stop in the tube.
- Weapons prep x 5.2..11.6, y 0.3..4.4, in front of the weapons lift door: the lift platform bringing packed loads
  up, a pack bench where two robots fuse and check, a ready store rack holding about two full packs per aircraft
  (answer 4), a pack-loader cart (`amr()` carrying a `pack()`) that swaps a missile-bay rack into a jet in one move
  (answer 10). Different loadout means a different pack: show at least two pack types (band colours).
- Hangar apron x 12..16, y 0..5 (keep clear) and transit lane y 5..9, x 11..20 (keep clear): the route from the
  hangar to the deck. Hydrant points on the lane.
- Repair and refit bay x 16.3..20, y 0.3..4.7: a damaged Wyvern on jacks, nose south, panels off, a gantry crane,
  a robot, a parts rack (answer 3 and answer 6: damaged returners come here).
- Pulse line y 9.4..13.8, x 3.4..20: four stations of about 4.1 tiles, jets along x with noses west, each airframe
  on an `agv()` cart: 1 FRAME (fuselage on jig towers under a gantry), 2 ROBOT DRILLING AND RIVETING (robots on
  floor tracks, wings on), 3 ENGINES AND SYSTEMS (engine on a stand, work platforms), 4 WEAPONS FIT - PAINT - TEST
  AND FOLD. The line pulses about once a day, so in the loop the airframes stay put while the robots and crews work.
- Booth x 0.2..3.0, y 12.4..13.8.

## The loop (32 frames; adjust the numbers, keep the story)
- 0.00-0.10 Alert on the deck at home: both jets armed, beacon spinning, the pack loader finishes swapping a pack
  into the rear jet and backs away, the fuel arm uncouples.
- 0.08-0.16 gate leaves open; 0.12-0.28 the deck runs out into the tube; wings unfold on the way.
- 0.28-0.44 blast deflector up, front jet spools up and lifts, climbs out of the floor (it is clipped at the tube's
  rim: that is the ceiling of this floor). 0.44-0.50 deflector down, rear jet rolls forward on the trolley.
  0.50-0.64 it lifts and climbs out.
- 0.64-0.78 the deck comes home empty; gate shuts 0.78-0.86.
- From about 0.45 the hangar door opens and the next pair rolls out on carts, down the apron, along the transit
  lane, and by 1.00 stands on the deck's two spots, wings folded, exactly where the first pair stood at 0.00. The
  hangar door shuts over 0.00-0.06 (wrap the track past 1.0).
- Throughout: the weapons lift brings a pack up, a cart takes it to the ready rack; line robots drill and rivet;
  the repair bay crane and robot work; crews walk.

## Strip (8)
Alert on the deck with the pack swap; gate open and deck running out; front jet lifting behind the deflector; rear
jet rolled forward; rear jet climbing out; deck home and gate shut; next pair rolling out of the hangar; next pair
on the deck with the fuel arm coupled (Ready).

## Close-ups (suggested)
The deck with two jets and the deflector; weapons prep with the lift, bench and pack loader; a pulse line robot
station; the repair bay.
