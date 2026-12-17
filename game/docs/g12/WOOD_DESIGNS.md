# G12 timber: wood buildings and gatherer vehicles (approved 2026-12-06)

Six designs: one wood building and one timber gatherer vehicle each for Human A, Human B and the Shadow
Coalition. Machine has no wood, so it gets none.

The owner approved all six on 2026-12-06. They are built in G12: the sprite sets are in `assets/art/g12_wood_bld`
and `assets/art/g12_wood_units`, and the timber rules are in `sim/systems/timber12.gd`.

## The sheets

All in `docs/g12/contact/wood/`:

| Sheet | What it shows |
|---|---|
| `wood_human_a.png` | Timber Harwarder and Timber Yard |
| `wood_human_b.png` | Feller-Skidder and Sawmill |
| `wood_shadow.png` | Log Truck and Cutters Camp |
| `wood_overview.png` | the three buildings with their vehicles and workers side by side, then the three vehicles loaded, all at game size |
| `wood_outlines.png` | the six outlines at game size, so you can check that no two look alike |

Each faction sheet has three rows:

1. The vehicle drawn large (twice the game's detail) with its worker beside it, then the vehicle at game size
   facing all four ways, with a 1.8 m soldier for scale.
2. How it works, step by step at game size (cut, load, haul home, unload), then its cutting head close up.
3. The wood building at game size on its tile grid with the vehicle parked in it and its two workers: the yard
   worker at the saw and the driver helping. Then the notes and the gathering rules.

Everything is drawn at real size: 4 m per tile and about 10 pixels per metre. The soldier is 1.8 m tall.

## Who gathers wood (owner's rules, approved 2026-12-06)

- Only the faction's basic worker gathers wood:
  - Human A: the Work Crew (`engineer`)
  - Human B: the Works Crew (`b_crew`)
  - Shadow Coalition: the Cell Sapper (`x_cell_sapper`)
- A worker gathers only once it is assigned to its side's wood building.
- At most two workers on each wood building: one driver and one yard worker.
  - **The driver** drives that building's gatherer vehicle: out to the trees, cut, haul the logs back, unload
    at the building, repeat.
  - **The yard worker** stays at the building and saws the logs, so the wood is ready sooner.
  - When the driver parks the vehicle at the building, the driver helps the yard worker. Both together work
    fastest.
  - With no yard worker, the driver saws the logs while parked, more slowly.
- When the driver is unassigned, it steps out and the vehicle stays parked at the building.
- Soldiers never gather. The soldier foraging from G12 slice 10 (`sim/systems/land12.gd`, rules in
  `content/g12/rules_g12_land.json`) goes away when this is built.
- Machine has no wood.
- Keep it simple.

The owner's words, 2026-12-06, answering the reading that the assigned worker drives the vehicle: "yes thats
perfect + a second worker can be assigned to the timber yard to speed up/control the lumber yard cutting of the
actual wood so its ready + when the driver parks the lumber vehicle at yard they help the worker on the yard
(speeds up the work flow with both of them - 2 on lumber yard max - one driver who can assist and one worker on
yard) /// approve all 6".

Every sheet shows these rules in green, and each building is drawn with both workers in it.

## Human A: Timber Harwarder and Timber Yard

Human A looks like a modern army: grey-green, team blue, guarded cabs, sensors.

### Timber Harwarder (gatherer vehicle)

- **Real basis:** the Ponsse Buffalo Dual. It is a forwarder (a log carrier with its own crane) that can also cut
  trees, so one machine does the whole job. The Buffalo it is built on is 11.25 m long, 2.97 m wide over the
  tyres, 3.76 m to the top of the crane, carries a 14 t load and has a 9.1 m crane (Ponsse K70).
- **Size as drawn:** 11.3 m long, 3.1 m wide, 4.5 m tall to the top of the scanner mast.
- **Parts:** eight wheels on four bogies, a jointed frame, a guarded cab with a light bar, a hybrid battery
  pack, the crane on a pillar behind the cab, a load gate, three pairs of bunk stakes, and a cutting head.
  The head has feed rollers, delimbing knives, a chainsaw bar and a camera that measures each stem.
- **Near-future parts:** one head that both cuts and loads (the real Dual swaps between a harvester head and a
  grapple), the scanner mast that finds the trees, the battery pack.
- **What it does:** drives to the trees, fells a tree and cuts it into logs, lays the logs on its own bunk,
  drives back to the yard, and stacks them on the log deck with its crane.

### Timber Yard (wood building, 4 x 4 tiles = 16 m)

- **Real basis:** an army engineer timber yard, with a Wood-Mizer LT40 band sawmill (8 m long, cuts logs up to
  6.4 m long and 91 cm across).
- **Holds:** a 12.6 m lane marked on the concrete where the harwarder parks and unloads, two log decks on
  skids, the band sawmill under an open steel shelter, stacks of sawn timber, a container office with an
  antenna, a fuel cube, a floodlight mast and the team flag.

## Human B: Feller-Skidder and Sawmill

Human B looks like heavy industry: khaki-brown, rust-red, dozer blades, exhaust stacks, drums, guard bars.

### Feller-Skidder (gatherer vehicle)

- **Real basis:** two real machines in one body.
  - A Tigercat 822 tracked feller buncher (the 822D is 4.93 m long without its boom, 3.39 m wide, 3.33 m
    tall, and cuts out to 8.4 m) carrying a Tigercat 5702-26 felling saw head. That head has a 1.625 m
    saw disc with 20 teeth, cuts trees up to 66 cm across, and holds 8 to 11 small trees in its arms.
  - The dozer blade and rear grapple arch of a track skidder (Cat 517; Tigercat's 620H wheeled skidder is
    7.4 m long and 3.3 m wide). The grapple holds the butts of a bunch of logs and drags them.
- **Size as drawn:** 8.7 m long, 14.7 m with its hitch of logs dragging behind, 3.5 m wide, 4.8 m tall.
  The saw disc is 1.6 m across.
- **Parts:** tracks, a dozer blade with warning stripes, a swinging upper house with the engine, a guarded cab
  and an exhaust stack, the boom, the felling head (clamp arms, gathering arms and the saw disc in its
  housing), and the grapple arch with its tongs at the back.
- **Near-future part:** a feller buncher that carries its own skidder grapple. Real crews use two machines.
- **What it does:** cuts each tree at the foot and holds several in its arms. Swings round and lays them in
  its own rear grapple. Drags the hitch home and drops it at the sawmill.

### Sawmill (wood building, 4 x 4 tiles = 16 m)

- **Real basis:** the open sawmills that US Army forestry engineers (the 20th Engineers) ran in France in
  1918. By the end of the war they ran 81 mills there. Added to it: a stationary knuckle-boom log loader on a
  four-leg pedestal, as used in log yards today.
- **Holds:** a drop lane for the hitch (15 x 4.4 m), the log deck sloping down to the carriage, the shed with
  its rust-red corrugated roof over the log carriage and a big circular headsaw, the engine house with a tall
  stack, the sawdust blower pipe and its heap, the log loader with its raised cab, and stacks of sawn lumber.

## Shadow Coalition: Log Truck and Cutters Camp

The Shadow Coalition looks like worn civilian trucks: faded tan, a primer door, rust, a red team patch.

### Log Truck (gatherer vehicle)

- **Real basis:** a Ural-4320 6x6 timber truck with a loader crane behind the cab (common in Russia), the
  same truck the Shadow Coalition already uses for recovery. On the crane it carries a grapple saw: a grapple
  and a chainsaw bar on one head, as tree-care crews use on truck cranes (GMT, Palfinger Mecanil). The
  grapple grips the trunk, the bar cuts it, and the crane lifts the piece away.
- **Size as designed:** 7.6 m long, 8.5 m with the logs hanging off the back, 2.5 m wide (2.9 m over the
  mirrors), 4.2 m tall with the crane folded.
- **Drawn in game at 0.82 of that**, like the other Shadow Coalition trucks (the `scale` 0.82 in
  `tools/art/g12_rb_xwheel_models.gd`). Every game-size view of the log truck on the sheets uses 0.82, including
  the truck parked in the Cutters Camp. The large detail view and the head close-up keep true proportions.
- **Parts:** the worn truck with a primer door and rust patches, a cab guard with a tarp roll and a chainsaw
  on top, the crane on a pillar with the operator's seat on top, outrigger legs, four pairs of bunk stakes, the
  grapple saw, a fuel drum, jerry cans and a spare wheel.
- **Near-future part:** none really. This is a field build from real parts.
- **What it does:** grips a trunk, saws it, lifts the piece onto its bunks, drives back, and unloads onto the
  camp's log pile with the same crane.

### Cutters Camp (wood building, 3 x 3 tiles = 12 m)

- **Real basis:** a bush sawmill: a chainsaw mill (a chainsaw on a rail frame) under a tarp, and an A-frame
  gantry with a chain hoist to lift logs onto it.
- **Holds:** the truck's 8.5 m lane, the log pile on skid logs, the chainsaw mill under a patched tarp and a
  camouflage net, the gantry, a scrap-sheet shed, a stack of squared props for shoring the Coalition's
  tunnels, drums and a fire barrel.

## Sizes

| Design | Faction | Drawn size | Footprint |
|---|---|---|---|
| Timber Harwarder | Human A | 11.3 x 3.1 m, 4.5 m tall | moves |
| Timber Yard | Human A | 16 x 16 m | 4 x 4 tiles |
| Feller-Skidder | Human B | 8.7 x 3.5 m (14.7 m with hitch), 4.8 m tall | moves |
| Sawmill | Human B | 16 x 16 m, stack 8.3 m tall | 4 x 4 tiles |
| Log Truck | Shadow | 7.6 x 2.5 m (8.5 m with logs), 4.2 m tall | moves |
| Cutters Camp | Shadow | 12 x 12 m | 3 x 3 tiles |

Each building has room for its vehicle to park and unload: the harwarder uses about 70% of the yard's length,
the feller-skidder and its hitch fill the sawmill's drop lane, and the log truck uses about 70% of the camp.

The outlines differ: the closest pair of vehicles (harwarder and log truck) overlaps 0.59, and the closest
pair of buildings (sawmill and cutters camp, comparing what stands on the ground) overlaps 0.37.

## What timber buys (approved 2026-12-06)

Timber is a building material. Keep it that simple.

- **Buildings:** each building costs some timber as well as credits, about a quarter of its credit cost. For
  example, a Human A barracks (300 credits) would add 75 timber.
- **Field works mostly made of wood:** guard towers, bridges and sandbag-and-timber defences cost mostly
  timber and fewer credits.
- **Shadow Coalition tunnels:** tunnel shoring costs timber, which is why the Cutters Camp stacks props.
- **Units never cost timber.**
- **Machine uses none.** Its costs stay as they are.
- **Starting stock:** each human side starts with enough timber for its first few buildings, so the wood
  building is not a wall at the start.

The wood buildings themselves cost no timber. Numbers would be tuned in play.

## Decisions

Settled on 2026-12-06:

- **The worker drives the vehicle:** yes, and a second worker can work the yard (see "Who gathers wood").
- **The six designs:** all approved, as drawn. That includes the 4 x 4 Timber Yard and Sawmill, the 3 x 3
  Cutters Camp, and the six names: Timber Harwarder, Timber Yard, Feller-Skidder, Sawmill, Log Truck, Cutters
  Camp.
- **What timber buys:** timber is a building material, as set out above. The owner said yes to it as proposed.
- **Log truck draw scale:** 0.82 in game, matching the other Shadow Coalition trucks. The sheets now show it so.
- **One worker only:** with a driver and no yard worker, the driver saws the logs while parked, more slowly.

Nothing is left open. How much faster two workers are than one gets tuned in play.

## Sources

Opened and read:

- Ponsse Buffalo forwarder specs (length 11.25 m, width over tyres 2.97 m, height to crane top 3.76 m, Ponsse
  K70 crane with 9.1 m reach, about 14 t bunk load): <https://www.ritchiespecs.com/model/ponsse-buffalo-forwarder>
- Tigercat 822E track feller buncher page (machine and look): <https://tigercat.com/product/822e-feller-buncher/>
- Tigercat 822D feller buncher page (from the search result: 4,930 mm long without boom, 3,390 mm wide,
  3,330 mm tall, 8.43 m cut radius): <https://www.tigercat.com/product/822d-feller-buncher>
- Tigercat 5702-26 felling saw (1,625 mm disc, 20 teeth, 1,840 mm wide, 2,910 mm tall, 660 mm cut, holds
  8 to 11 trees of 15 cm): <https://tigercat.com/product/5702-26-felling-saw/>
- Tigercat 620H skidder (7,415 mm long, 3,330 mm wide, 3,150 mm tall, grapple up to 1.76 m²):
  <https://tigercat.com/product/620h-skidder/>
- Tree Care Industry Magazine, "Truck-Mounted Grapple Saws Come To The Rescue In Disaster Cleanup" (2021):
  <https://tcimag.tcia.org/product-features/truck-mounted-grapple-saws-come-to-the-rescue-in-disaster-cleanup/>
- 20th Engineers, "The American Lumberjack In France" (forestry engineer units, 48 companies of 250 men in
  France by May 1918): <https://www.20thengineers.com/ww1-AF-ALF.html>
- Wood-Mizer LT40 Super Hydraulic portable sawmill: <https://woodmizer.com/us/lt40-super-hydraulic-portable-sawmill>

From web search results (not opened, used for numbers only):

- Ponsse Buffalo: 14 t load, up to 15 t with a balanced bogie.
- Wood-Mizer LT40: 8 m long, 1,909 kg, 21 ft (6.4 m) log length, 91 cm log diameter
  (woodmizer.co.nz LT40 listing and dealer listings).
- Cat 517 track skidder: 2,130 mm tong opening, about 18,350 kg (RitchieSpecs and Cat catalog listings).
- Ural-4320 chassis: 6x6, 12,000 kg payload (Uralaz listing). The 7.37 x 2.5 m size is the one the game's
  existing Shadow Ural uses.
- Grapple saws: GMT 035 on an Effer crane (14 in cut, 17.7 in bar, 33 in opening); Palfinger Mecanil
  SG 160 G2 (16 to 25 in bars).
- 20th Engineers ran 81 sawmills in France by the armistice (foresthistory.org papers in the search results).

Reference pictures looked at (Bing image search):

- Tigercat 5702 felling saw head
- grapple skidder dragging logs (Tigercat)
- Ponsse Buffalo Dual harwarder
- forwarder loaded with logs, side view, bunk stakes and gate
- Ural 4320 log truck with loader crane (searched in Russian: "Урал 4320 лесовоз с манипулятором")
- truck-mounted grapple saw cutting a tree on a knuckle boom
- 20th Engineers forestry sawmill and log yard, France 1918
- stationary pedestal knuckle-boom log loader in a sawmill log yard
- bush sawmill under a tarp, chainsaw mill, logging camp
- A-frame gantry with a chain hoist lifting a log onto a chainsaw mill
- Caterpillar 517 track grapple skidder

## Files

- `tools/art/g12_wood_models.gd`: the six models (vehicles in four poses each, buildings with or without their
  vehicle and worker), the workers, logs, trees and cranes.
- `tools/art/g12_wood_designs.gd`: draws the five sheets. Run from the game folder:
  `godot --headless --path . -s tools/art/g12_wood_designs.gd`. It prints the closest outline pairs.

This is the template for every new resource (owner, 2026-12-06): research real machines and buildings first,
then one building and one gatherer per faction that uses the resource, sheets approved before anything is
built.

## Yard work in the game (wood12pb, 2026-12-06)

Added after the approval above; the approved designs are unchanged except where this section says so.

Owner notes this follows: "the unmanned pedestal crane lifts each log from truck and/or stacking pile at lumber
yard TO the saw/cutting table(s)", "make sure ALL lumber crane animations are smoooth ... no running into lumber
buildings or roofs", "i want 5-7 timber per log".

- **Transfer device at each yard.** Human A: a small fixed unmanned pedestal knuckle-boom crane (column at
  f 0.0, r -1.4, moved 2026-12-07 so the log pile sits under the truck's drop spot; main boom 2.4 m, telescopic jib 1.1-5.4 m, rotator and log grapple). Human B: the approved
  pedestal log loader, now with booms, rotator and grapple (main boom 3.6 m, jib 1.5-5.6 m). Shadow: a rolling
  A-frame gantry on two ground rails along r at f -5.9 and 1.4 (the near frame moved from -0.5 on 2026-12-07; rails stop short of the scrap
  shed), beam along f at 4.2 m, trolley, chain hoist,
  spreader bar and two log tongs.
- **One log at a time** from the parked vehicle's load (Human A bunk, Human B the hitch in the tongs) or from
  the pile (Human B: the dropped hitch) to the saw table. A cycle is drawn in 47 frames, picked from the sim's
  cycle phase (48 ticks at the Timber Yard and the Sawmill, 2.4 s; 52 ticks at the Cutters Camp, 2.6 s): reach over the
  source, down, grip, lift out, swing to the hold beside the table, lower on, open, back to rest.
- **Logs onto the pile (2026-12-07).** The harwarder's and the log truck's own cranes let go of each log at one
  point just above the full pile. The yard then draws the log falling into its slot: a short drop, a small roll
  sideways into the slot and a little bounce, 7 frames, without touching the logs below, the skids or the building.
  The pile logs no longer overlap each other. The Human B skidder still drops its whole hitch on the ground.
- **Hold point.** The rules have a new phase point, hold 0.64: when the table is still busy, the device waits
  there with the log beside the table and lowers it on once the table is free. Only the device uses it.
- **Smooth and clear.** Moves speed up and slow down over a quarter of each move. The generator checks every
  frame against the scene (posts, eave beams, roofs, walls, the saw, bundles, the pile, the parked vehicle
  built from its own collision shapes and its crane at its yard rest pose). Limits: no gap under 2 cm, the grip point moves at most
  1.25 m a frame, the crane turns at most 15 degrees a frame, the main boom moves at most 15 degrees a frame.
- **Yield.** Each log gives 5, 6 or 7 boards (one timber each); the saw makes one pass per board, worked by
  the assigned worker (the driver helps), and each board goes onto a sawn bundle with stickers between layers.
  A full bundle is strapped.
- **Layout changes for the device.** Human A: the middle yard-side shelter post is gone (a steel eave beam
  carries the roof over a 7.4 m bay); the sawn bundle sits beside the bed on the yard side; the sawyer and the
  control box are on the back side. Human B: the middle yard-side shed post is gone (eave beam); the headsaw
  sits at the log face; the sloping deck is empty. Shadow: the chainsaw mill trestles moved out from under the
  tarp to the gantry line; planks are bundled under the tarp; the pile moved 0.2 m toward the camp.
- **How it is drawn.** Each building is a fixed scene plus parts (pile, saw, workers, bundle, device), each
  part cut to the pixels it shows and drawn at its own depth; the scene's parts in front of the parked vehicle
  are drawn again after the vehicle.
