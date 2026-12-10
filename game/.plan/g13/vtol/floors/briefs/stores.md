# Brief: AIR WING DEEP STORES FLOOR (magazine, fuel store and energy bank)
- Board id: `fl-stores`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_stores.gd` (spec file stem `floor_stores`, name "AIR WING DEEP STORES FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/stores/`. Frames: 32.
- Owner answers this floor must show: 1, 4, 7, 8, 10. Read `_shared.md` in this folder first. No aircraft and no
  tube gate. It sits below all the air floors.

## Openings (spec.tubes)
1. Weapons lifts: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5: the bottom station of the linear-motor
   weapons lift (answer 4; Ford-class style: motors at the platform corners, guide rails). Platform and loads in the
   room `build`.
2. Blast vent shaft: shaft, axis n, rect [1, 4, -4, -1], no gate (gate []), deep true: the armoured shaft the
   magazine cells vent into (answer 8). Add a vent header duct behind the north wall from the cells to this shaft
   if you can show it (a second narrow shaft-kind opening, for example rect [4, 20, -2, -1] with deep false, with
   the duct and each cell's vent outlet drawn in its `build`).
3. Pits in the hall floor for the sunk fuel tanks and the flywheel pit (see below); choose whole-tile rects.

## Zones (tiles)
- MAGAZINE CELLS (answers 4 and 8) x 7.6..20, y 0.3..5.2: four separate armoured cells side by side, thick concrete
  walls about 4.5 m high (drawn so we see in from the camera side: keep the south and east walls low, or leave the
  south face as a door frame), each with: pallet racks on both sides, a robot stacker crane on a floor rail between
  them (mast, fork carriage that goes up and down, travelling along the aisle), a blast vent panel in its back wall
  with a duct to the vent shaft, a sprinkler and foam head, an armoured sliding door to the transfer aisle. Give the
  four cells different stock: strike missile packs, launcher pods and gun belts, interceptor side-bay racks, drone
  charges and warheads (pre-packed loads, answer 10).
- TRANSFER AISLE y 5.4..7.0, x 5..20: robot carts (`amr()`) carry packed loads from the cell doors to the weapons
  lift; a pack bench where loads are built into packs by a robot.
- FIREWALL y 7.2..7.8, x 3.2..20: a thick concrete wall, wall-height, between the magazine side and the fuel side
  (answer 8), with one closed fire door for crew. It hides part of what is behind it from the camera: keep the
  things just north of it low, or lower the wall to about 4 m if it hides too much, and say so.
- FUEL STORE y 8.0..13.8, x 8..20: three big vertical tanks sunk in the rock (Red Hill style) seen as pits with the
  tank domes, manholes and level gauges; a pipe gallery along them; a pump and filter set; the manifold riser that
  runs up the services shaft to the hydrant points on every floor; a bund kerb round the area; a fill point where
  the bunker supply comes in (answer 7).
- ENERGY BANK x 0.3..7.6, y 5.2..13.8 (clear of the stairs at x 1..3, y 9..12): a flywheel pit with eight vertical
  flywheel housings (cylinders sunk in a pit, EMALS and grid-flywheel style) whose rotor marks spin in the loop,
  battery racks, inverter and switchgear cabinets (kit `cabinet()`), a grid feed from the bunker (PWR-01) and a bus
  duct up the services shaft; a charge gauge that drains on a launch surge and refills (answer 7).
- Control booth x 0.2..3.0, y 12.4..13.8.

## The loop (32 frames; one resupply order, keep the story)
- A stacker crane in one cell travels, lifts its forks to a rack slot, takes a pallet and brings it to the cell
  door; the door opens; a cart takes it along the transfer aisle to the pack bench or straight to the weapons lift;
  the lift door opens, the cart sets the pack on the platform, the platform goes up out of sight and comes back
  empty; the cart returns. Other cranes work in their cells. Make it a relay so 1.00 equals 0.00 (the cart ends
  where it began; the taken pallet's rack slot is refilled by a second crane move, or the loop shows the put-away
  of an incoming pallet).
- The energy bank: the charge gauge dips once (a catapult salvo upstairs) and recovers; flywheels spin throughout.
- Fuel: pump runs, flow lamps chase along the riser pipe.
- A fire drill in one cell is optional: foam (`foam_fall()`) only if it stays readable.

## Strip (8)
Crane picks a pallet; cell door opens and the cart takes it; pack bench builds the pack; cart at the weapons lift;
lift goes up; the vent panel, duct and blast shaft of a cell; fuel tanks, pumps and the riser; the energy bank
covering a launch surge.

## Close-ups (suggested)
One magazine cell with its stacker crane and vent; the weapons lift station with a cart; the fuel tanks and pump
set; the flywheel pit.
