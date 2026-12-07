# G12 slice 10 (Phase III): land use and tactical AI

Both are off unless switched on in skirmish setup ("Land use", "Tactical AI") or in a scenario. A match without
them creates no state for them and runs exactly as before.

## Land use (`sim/systems/land12.gd`, config `land: true`)

The map is divided into regions of 8 by 8 cells. Each region has:

- **Woodland**: 40 logs for each forest cell, starting at 80% of that.
- **Fertility**: from the ground in the region (grass 1.0, dirt 0.5, forest 0.4, hill 0.3), averaged.

**Regrowth.** Every 10 seconds a region regrows towards what it can carry (6% growth, slower when little is
left), never past it. A stripped region still comes back slowly, from stumps and seedlings (it grows as if 5% of
its capacity were standing). Nothing grows in winter; mud season grows at 80% and storm season at 90%.

**Timber** (`sim/systems/timber12.gd`, added in the G12 close-out; design `WOOD_DESIGNS.md`). Timber is a
building material and its own resource (stock key `timber`). Soldiers no longer forage (owner, 2026-12-06).

- Who uses it: Human A, Human B and the Shadow Coalition. Each starts with 400 timber. Machine never gets or
  pays timber.
- What it costs: every building a human side builds also costs timber, a quarter of its credits (a 300-credit
  barracks adds 75 timber). Field works mostly made of wood cost 30% of their credits in credits and 70% in
  timber, with salvage and ore unchanged: guard tower, sandbags, trench, the Human A HMG nest, the Human B PaK
  nest, and the Shadow tunnel entrance and bunker hatch (their shafts are shored with timber). Units never cost
  timber. Cancelling a foundation gives the timber back the same way as the credits. One function gives the cost
  of a building for a side (`w.cost_of(fid, def_id)`); building, field-work lines, refunds, the computer player
  and the HUD use it.
- The wood buildings: Timber Yard (Human A, 4 x 4), Sawmill (Human B, 4 x 4), Cutters Camp (Shadow, 3 x 3).
  They cost credits only (300, 300, 250), are built by the side's work crew, and cannot be built with land use
  off. When one is finished its gatherer vehicle (Timber Harwarder, Feller-Skidder, Log Truck) appears free,
  parked in its lane inside the building. A lost vehicle can be rebuilt there for credits (300, 300, 240), only
  while the building has none.
- Workers: only the Work Crew (`engineer`), the Works Crew (`b_crew`) and the Cell Sapper (`x_cell_sapper`).
  The order `assign12` sends them to a wood building: the first becomes the driver, the second the yard worker,
  never more than two. They walk there and go inside (hidden, like a garrison). `unassign12` with role
  `driver` or `yard` brings one out beside the building; the vehicle stays parked. Any other order to a worker
  also ends its job.
- The work, once a second: with a driver, the vehicle drives to the nearest woodland it can reach that has
  timber left, cuts logs (one log takes one unit of woodland), hauls them home and unloads them onto the
  building's log deck (36 logs; the Cutters Camp 24). The yard worker saws logs into timber, 3 timber a log.
  Sawing speed in logs a second: yard worker alone 0.5, driver alone 0.3, both together 1.0. With a yard worker
  the driver keeps hauling and parks to help only when the deck has no room for another load. With no yard
  worker the driver saws each load himself while parked, then goes out again. No woodland left in reach: the
  vehicle parks and the driver saws. Vehicle lost: the driver stays inside and helps saw what is on the deck.
- Vehicles: Harwarder carries 12 logs and cuts 1 a second; Feller-Skidder 10 logs, 1.2 a second; Log Truck 8
  logs, 0.8 a second. Each unloads 3 logs a second.

**Farmsteads.** Each side's main supply building can be turned into a farmstead for 200 credits (`farm12`):
the Human A depot, the Human B salvage yard, the Shadow Coalition black market. Machine does not farm. A farm
plot (2 x 2) takes free ground beside it. It pays 12 credits x the region's fertility x the season factor every
10 seconds, nothing while an enemy unit is within 8 cells, and cannot be set up on ground with fertility under
0.2. The building keeps its supply role.

The building card of a wood building shows its log deck, driver, yard worker and how many are sawing; the
vehicle's card shows what it is doing and its load; a farmstead's card shows its yield. The after-action report
has a LAND section with timber sawn and crops earned.

Numbers: `content/g12/rules_g12_land.json` (`g12_land`, timber under `timber`), the wood buildings and vehicles
in `content/g12/defs_g12_wood.json`. Tests: `tests/test_land12.gd`, `tests/test_wood12.gd`.

## Tactical AI (`sim/ai/tactical12.gd`, config `tactical_ai: true`)

A layer on top of the existing computer player, for computer sides only. It uses the same orders and the same
information a player has: it sees only what its side sees and pays for what it orders. Once a second:

- **Pull back.** A unit under 30% health walks to its nearest own building. The order is given once and
  lasts 25 seconds. Aircraft and units on a mission are left alone.
- **Focus fire.** If a visible enemy unit is under 70% health and at least two of the side's units are within
  7 cells of it, the idle or fighting ones among them all shoot it. Units moving on other orders are left alone.
- **Missions** (only with special operations on). When it has seen an enemy production building, it sends up
  to three idle, healthy foot soldiers to sabotage the one nearest its base. One mission at a time, with at
  least two minutes between attempts.
- **Farms** (only with land use on). It turns one depot into a farmstead as soon as it can.

Numbers: `content/g12/rules_g12_tactical.json`. Test: `tests/test_tactical12.gd`.

## Not done

- Added 2026-12-03: a farmstead has a fenced farm plot on its own free ground beside the depot
  ([details](LAND_AND_TOWN_ART.md)). A depot with no free ground beside it cannot become a farmstead.
- Timber (2026-12-06): the computer player and the HUD for timber are a separate step (wood12u). Until then the
  computer player does not build a wood building, and with land use on it can run short of timber. Bridge
  repair still costs salvage only (it is not a building). The unused cutting-site def `s_cut_site12` is still in
  `content/g12/defs_g12_houses.json`. Timber numbers are first values.
- The tactical layer does not plan attacks, flank or use cover. It is four fixed rules.
- All numbers are first values and have not been balanced in play.
