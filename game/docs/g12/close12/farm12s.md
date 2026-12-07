# Farm buildings in the sim (lane farm12s)

The four Human A farm buildings the owner approved on 2026-12-07 now work in the game. They need the Land use option,
and they make food, not credits. The food stock itself (eating, hunger, selling) is lane food12.

## What it does

| Building | Tiles | Workers | Cost | Build | HP | Power | Food at full speed |
|---|---|---|---|---|---|---|---|
| Field Farm | 5 x 5 | up to 8 | 250 + 63 timber | 30 s | 600 | none | 30 per 10 s (summer, grass) |
| Greenhouse | 3 x 3 | up to 4 | 450 + 113 timber | 45 s | 400 | uses 5; half speed without | 20 per 10 s |
| Container Grow Lab | 4 x 4 | 2 per container, 6 | 700 + 175 timber | 45 s | 700 | uses 10; stops without | 18 per 10 s (6 per container) |
| Vertical Grow Tower | 4 x 4 | exactly 2 | 1200 + 300 timber | 75 s | 900 | uses 15; stops without | 16 per 10 s |

- **Land use off:** the buildings are refused and left off the build card. No state is made.
- **Workers:** only Work Crews (`engineer`). Select them and right-click an own finished farm (`assign12`). They take
  the places one by one, in order, and go inside. Any other order brings a worker out and frees its place. The card has
  an "Unassign worker" button (`unassign12`, the last place). Soldiers are refused. Crews stay assigned in winter.
- **Speed by workers:**
  - Field Farm: 20/36/50/62/73/83/92/100%.
  - Greenhouse: 35/62/83/100%.
  - Lab: each container 50% with 1 worker, 100% with 2. The Lab's speed is the mean of its three containers.
  - Tower: 0 below 2 workers.
- **Speed also scales with:**
  - Season. Field Farm: summer 1, mud 0.8, storm 0.9, winter 0. Greenhouse: winter 0.8, storm 0.9, else 1. Lab and
    Tower: no effect. With no seasons in the match it counts as summer.
  - Ground (Field Farm only): the mean over its 25 cells, with grass 1, dirt 0.5 and anything else 0.
- **Enemy check:** an enemy unit within 8 tiles of the building centre stops the work.
- **Crop cycle:** each bed (the Lab has 3 containers, the others 1) runs four stages: plant, young, growing, then ripe
  and harvest. At full speed the stages take:
  - Field Farm: 24/24/24/48 s.
  - Greenhouse: 10/20/20/70 s.
  - Lab and Tower: 20/30/30/40 s.
- **Harvest and food:** in the harvest stage the bin or crate fills head by head. A full one is carried to the store,
  and its food is added there through `Food12.add(w, fid, n, "farm")`, whole bins or crates only:
  - Field Farm: 6 bins of 60 food per cycle.
  - Greenhouse: 24 crates of 10.
  - Lab: 12 crates of 6 per container.
  - Tower: 16 crates of 12.
- **Computer player:** `Farm12.ai_step(w, fid)` runs every 100 ticks. It does two things:
  - It sends idle Work Crews into farms with free places and keeps one out for building.
  - When food is short (stock under 150, or less made than eaten per minute), it orders a Field Farm on fertile ground
    near its base, or else a Greenhouse. It orders one farm at a time and stops at 4.

  It reads only its own units, buildings and food, and the map ground.

## For the art lanes

The building's `f12` field is described in board fact `farm12.contract` (seq 2212). It holds:

- per place: the worker, its job and a looping work phase;
- per bed: the crop stage and its progress, the bin or crate fill, the item being carried, the stack, and the machine
  state `{st, p}`.

Values change only on sim ticks. The progress counters are integers, so save, load and replays match.

## Files

- New: `content/g12/defs_g12_farm.json` (defs and rules `g12_farm`), `sim/systems/farm12.gd`, `tests/test_farm12.gd`.
- Edited: `sim/systems/timber12.gd`. `assign12` and `unassign12` on a farm building go to Farm12, and so do setup, tick,
  info and the build gate. The edit also adds `gate_place`.
- Edited: `presentation/hud/timber12_hud.gd`: right-click a farm, the farm card title and the Unassign button, and
  hiding farms on the build card with land use off.

## How it was checked

- `bash tests/run.sh --only=test_farm12`: 9 passed, 0 failed. The tests cover:
  - land use off;
  - costs and the contract fields;
  - workers one by one, soldiers refused, unassign, and an order freeing a place;
  - the Greenhouse rate over 4 minutes (440 to 520 food), and half speed without power;
  - the Lab's containers, and the Tower needing 2;
  - Field Farm ground, season, and the enemy stop;
  - food in whole bins, and save and load;
  - the computer player assigning crews and building.
- `test_wood12`, `test_wood12u` and `test_land12` pass (the farmstead text was updated to food on owner authority).
- The five hashes with options off are unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37.

## Applied since (2026-12-07)

- The three needs are in: the Field Farm's ground check at placement (`construction.gd` calls `Timber12.gate_place`),
  farm workers kept out of the computer player's builders (`ai_controller.gd`), and the computer player's farm step
  (`tactical12.gd` calls `Farm12.ai_step`).
- Fixes from the close-out review (rev12a, rev12b):
  - The computer player takes only idle Work Crews into farms. Crews that are gathering join only while food runs
    short, and at most half of them. Each farm's free places are counted once per decision, so spare crews spread over
    the farms instead of all being sent to the first one.
  - The tractor works only when its driver (slot 0) is inside; until then it stays in the shed.
  - When a farm stops, a bin or crate on its way to the store is set down at once, and the Lab's pallet jack finishes
    when its container is empty, so no machine is drawn frozen with a worker who has left.
  - When a worker leaves, the farm decides again at once instead of up to a second later.
  - A hungry side's morale cap is applied again at the end of every tick, after Morale's own recovery.
  - The Grow Tower card says "needs 2 workers" when one is inside.

## Still open

- **Power numbers** for the Lab (10) and Tower (15) are my picks. The brief says only "needed".
- A farm destroyed with workers inside sends no FarmWorkerOut event for the seated workers (they are put out and
  idle, as they should be; only the event is missing).
- The Human A computer player builds its farms one after another until it has four, because a new farm counts as
  short until its first harvest. It never went hungry in testing and sold its surplus.
