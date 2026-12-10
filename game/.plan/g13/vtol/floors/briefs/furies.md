# Brief: UA-05 FURIES DRONE FLOOR
- Board id: `fl-furies`. MAX_TOKENS: 900000. MAX_TOOL_CALLS: 180. MAX_WEB_FETCHES: 0.
- Script: `tools/art/g13_floor_furies.gd` (spec file stem `floor_furies`, name "UA-05 FURIES DRONE FLOOR").
- Render folder: `.plan/g13/vtol/floors/out/furies/`. Frames: 32.
- Owner answers this floor must show: 1, 4, 6, 7, 8, 10, 15, 16, 17. Read `_shared.md` in this folder first.
- Drones: `FU` (tools/art/g13_furies_anim.gd): `FU.base("strix" | "harpy" | "halo", mode)`, each about 2 m, launched
  from 0.5 m canisters (about 2.3 m long). Strix: jet loitering munition with folding tandem wings. Harpy: the
  mass-produced swarm drone with folding arms. Halo: ring-wing anti-drone interceptor.

## Openings (spec.tubes)
1. Central tube: shaft, axis w, rect [-13.5, -1.0, 0.75, 13.25], gate [5, 9]. BACKUP path only (answer 16): the
   revolver's guide tube points through this gate; the gate stays shut in the loop (lamp green).
2. Weapons lift: room, axis n, rect [5, 7, -2.5, 0], gate [5, 7], hd 4.5: warheads, charges and jammer noses.
3. Hangar: room, axis n, rect [16, 19, -5, 0], gate [16, 19], hd 5: reload racks of canisters.

## Mechanisms to design (this floor is all machines; make each one legible)
- LAUNCH CELLS (answer 16): eight narrow vertical cells bored from this floor up into the main portal's armoured
  collar. Draw their lower ends as a bank of eight armoured sleeves standing against the west wall north of the gate
  (the strip x 0.15..0.95, y 1.3..4.7, west of the main lift) running up through the top of the wall, each with a
  breech hatch at the bottom and a status lamp. One cell is the RECOVERY cell: drones drop back down it into a catch
  funnel.
- LOADER: a rammer shuttle on a rail along the cell bank that takes a canister from the revolver, carries it to the
  next empty cell and rams it up (Navy TRAM style: a canister moved on rails, tilted upright, then pushed home).
- REVOLVER: the firing end of the magazine, a six-chamber drum on a turntable near x 1.6..4.4, y 5.4..8.6, which
  turns the chosen canister into place for the loader; its guide tube toward the gate is the backup path.
- CHAIN MAGAZINE (answer 15): about 48 canisters on a long chain that snakes up and down over sprockets inside an
  open frame (Zumwalt AGS magazine and vertical-carousel style), about x 4.8..12.5, y 5.4..8.6, up to about 6.5 m.
  Canister end caps are colour coded by type and loadout so the mix is visible. The chain moves every frame.
- COLD GAS: bottle bank, compressor and manifold to the cells (the pause between salvos is the compressor).
- MOVABLE ROBOT CELLS (answer 17): six to eight identical build cells in the south band (y 9.6..13.8, x 3.4..20),
  each a pallet-sized base with a robot, a fixture and a type sign (Harpy, Strix or Halo colour). One cell is being
  retooled in the loop (a cart swaps its fixture, the sign changes colour). A mix board (a big screen) shows the
  target mix as three bars. Carts take finished drones to canistering.
- RECOVERY LINE (answers 6 and 17) along the north band (y 0.3..4.6, x 7.4..15.6): catch funnel and chute from the
  recovery cell, belt conveyor, camera scan arch, robot battery swap or refuel (drone-dock style: pushers centre the
  drone, a gripper pulls the battery to a charger rack), fresh pre-packed nose or charge fitted, run-up in a test
  cage, canistering robot, then onto the chain. A strip-down bench for damaged drones. (The funnel is at the cell
  bank on the west wall; route the chute or a belt from it to the line as you see fit, for example along y 0.5.)
- Booth x 0.2..3.0, y 12.4..13.8. Fuel hydrant only at the Strix refuel point.

## The loop (32 frames; one salvo and the refill, keep the story)
- The chain advances all the time; the revolver indexes one chamber per shot; the loader takes each canister to a
  cell and rams it up; that cell's lamp goes from empty to loaded; a puff of cold gas shows a shot leaving (the
  drone itself is gone up the cell at once: it flies out at the portal, not on this floor). Fire about six in the
  loop, one after another, then the compressor gauge recovers while the chain refills from the lines.
- A drone drops down the recovery cell into the funnel and rides the recovery line; drones already on the belt each
  move on one station, so the line looks the same at 1.00 as at 0.00.
- One build cell retools once; carts shuttle; robots work; a pack comes up the weapons lift.
- Seamless: every chain link, belt item and chamber ends where the next one started.

## Strip (8)
Chain brings a canister to the revolver; revolver turns it to the loader; loader carries it to a cell; rammer pushes
it up and the hatch shuts; cold-gas shot (lamp and puff); a drone drops down the recovery cell into the funnel; scan
and battery swap on the recovery line; re-canistered and back on the chain.

## Close-ups (suggested)
The cell bank with the loader; the revolver and the chain magazine; a robot cell being retooled; the recovery line's
battery-swap dock.
