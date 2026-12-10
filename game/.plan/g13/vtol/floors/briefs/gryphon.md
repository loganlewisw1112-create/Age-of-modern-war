# Brief: UA-02 GRYPHON TRANSPORT FLOOR
- Board id: `fl-gryphon`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_gryphon.gd` (spec file stem `floor_gryphon`, name "UA-02 GRYPHON TRANSPORT FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/gryphon/`. Frames: 32.
- Owner answers this floor must show: 1, 3, 4, 5, 6, 7, 8, 10, 11. Read `_shared.md` in this folder first.
- Aircraft: Gryphon, `GR` (tools/art/g13_gryphon_anim.gd): about 22 m long, 25.2 m span, 7.9 m with the wings swept
  for stowage (`sweep` 1), rear ramp (`ramp`), four maglev lift pods (no hot jet exhaust), 16 troops or 8 troops and
  one light vehicle (kit `ltv()`).

## Openings (spec.tubes)
1. Central tube: shaft, axis w, rect [-13.5, -1.0, 0.75, 13.25], gate [5, 9]; deck and aircraft in its `cross`.
2. Hangar: room, axis n, rect [10, 13, -7, 0], gate [10, 13], hd 6.5. Holds 1 stowed Gryphon, nose south.
3. Weapons lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5.
4. Vehicle lift: pit, rect [10, 12, 8, 9], depth 5: its own lift from the bunker garage (answer 11); the light
   vehicle rides up on it (`lift_platform()` + `ltv(..., z)` in the pit's `cross`).
5. Casualty lift: pit, rect [3, 5, 10, 12], depth 5: down to the hospital floor (answers 11 and 14).

## Zones (tiles)
- Deck lane y 4.6..9.4, x 0..9.8. Heavy deck 26 m long (6.5 tiles), half-width 1.6 tiles, home at x 1.5..8.0, out in
  the tube centred on x -7.25. The Gryphon stands on it nose west, so its rear ramp comes down at about x 8.3 when
  the deck is home. No fuel point (maglev: a power top-up arm instead, answer 6); a pod-swap robot and the power arm
  stand at the deck side.
- Weapons prep x 5.2..8.4, y 0.3..4.4: lift platform, a rack of sealed 4-tube launcher pods (kit `pod()`), boxed gun
  belts, flare and chaff cartridges, a check robot, a pod cart (answer 10: pods swap whole, HIMARS style).
- Hangar apron x 8.6..14.2, y 0.3..4.4: keep clear.
- Repair and refit bay x 14.4..20, y 0.3..4.4: a damaged Gryphon on jacks, nose west, gantry, platforms, parts.
- Transit x 9.8..14.3, y 4.6..9.4: keep clear (the vehicle lift pit is on its south edge).
- Line station 3 TEST AND FOLD x 14.4..20, y 4.7..9.3: a finished Gryphon, wing-swing test, pod run-up.
- Ready room with armoury x 5.3..8.5, y 9.7..13.8, beside the gate and the deck (answer 11): an armoured room (low
  thick walls about 2.6 m so we see in), kit lockers, benches, a briefing screen, a door to the deck lane; on its
  east side an armoury counter where a robot arm issues weapons, ammunition and grenades from racks.
- Line station 1 FRAME AND WINGS x 8.7..14.3, y 9.7..13.8 and station 2 PODS - LAUNCHERS AND SYSTEMS x 14.4..20,
  y 9.7..13.8: airframes along x, noses west, on `agv()` carts, gantry, swing-wing jig, robots, the four maglev pods
  on stands. Flow: 1 to 2 (east), 2 to 3 (north), 3 west along the transit to the deck.
- Booth x 0.2..3.0, y 12.4..13.8.

## The loop (32 frames; adjust the numbers, keep the story)
- 0.00-0.36 Boarding at home (Ready going to Alert): the ramp is down; the light vehicle comes up on the vehicle
  lift, drives to the ramp foot and up into the cabin; eight troops file out of the ready room and up the ramp
  (they vanish inside the aircraft); the pod cart finishes a launcher-pod swap; the power arm uncouples.
- 0.36-0.42 ramp up, beacon spinning; gate leaves open 0.34-0.42.
- 0.42-0.56 the deck runs out; 0.56-0.62 the wings swing out to full span in the tube; 0.62-0.76 pods at full
  thrust, it lifts and climbs out of the floor.
- 0.76-0.90 deck home empty; gate shuts 0.90-0.96.
- From about 0.55 the hangar door opens and the stowed Gryphon rolls out on its cart, down the apron, west along the
  transit, and by 1.00 stands on the deck where the first one stood, ramp coming down (0.96-1.00). The hangar door
  shuts over 0.00-0.06.
- Over 0.45-1.00 eight fresh troops walk in from the main lift to the ready room and take the places the first
  eight left, and the vehicle lift goes down empty.
- A stretcher with a medic goes down the casualty lift once in the loop (an extraction casualty, answer 11).
- Throughout: line robots and crews work; the armoury robot issues kit; the weapons lift brings pods up.

## Strip (8)
Boarding (troops and vehicle); ramp up and gate open; deck running out; wings swinging out in the tube; lift-off;
deck home; the stowed Gryphon rolling out of the hangar; the casualty lift taking a wounded soldier down while fresh
squads fill the ready room.

## Close-ups (suggested)
The ready room and armoury; the deck with the ramp down and the vehicle boarding; the weapons prep with pods; a line
station.
