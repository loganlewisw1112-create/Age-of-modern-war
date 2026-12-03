# G12 slice 10 (Phase III): land use and tactical AI

Both are off unless switched on in skirmish setup ("Land use", "Tactical AI") or in a scenario. A match without
them creates no state for them and runs exactly as before.

## Land use (`sim/systems/land12.gd`, config `land: true`)

The map is divided into regions of 8 by 8 cells. Each region has:

- **Timber**: 40 for each forest cell, starting at 80% of that.
- **Fertility**: from the ground in the region (grass 1.0, dirt 0.5, forest 0.4, hill 0.3), averaged.

**Foraging.** Order foot soldiers standing in woodland to forage (Land page of the orders card, or the
`forage12` command). Each forager cuts 1 timber a second, worth 2 credits. Any other order ends it. A region
with less than 1 timber left gives nothing. Vehicles cannot forage.

**Regrowth.** Every 10 seconds a region regrows 6% of the gap to what it can carry, never past it, and not
from nothing: a region stripped below 5% of its capacity stays bare. Nothing grows in winter; mud season grows
at 80% and storm season at 90%.

**Farmsteads.** A supply depot can be turned into a farmstead for 200 credits (`farm12`). It pays
30 credits x the region's fertility x the season factor every 10 seconds. It pays nothing while an enemy unit
is within 8 cells, and cannot be set up on ground with fertility under 0.2. A depot stays a depot: it keeps its
supply role.

The unit card shows "Foraging" and the region's timber; a farmstead's card shows its yield. The after-action
report has a LAND section with timber and crops earned.

Numbers: `content/g12/rules_g12_land.json`. Test: `tests/test_land12.gd`.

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

- Added 2026-12-03: a farmstead has a fenced farm plot on its own free ground beside the depot, and foragers
  work at cutting sites placed on free cells by the trees ([details](LAND_AND_TOWN_ART.md)). A depot with no free
  ground beside it cannot become a farmstead. The forager's own body does not animate.
- Timber is paid as credits; there is no separate timber resource.
- The tactical layer does not plan attacks, flank or use cover. It is four fixed rules.
- All numbers are first values and have not been balanced in play.
