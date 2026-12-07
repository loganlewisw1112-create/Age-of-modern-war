# G12 farm designs: the four Human A farm buildings

The owner asked on 2026-12-07 for Human A to get farm buildings of its own: a field farm, a greenhouse, an indoor
grow lab built from converted shipping containers, and a separate vertical grow building. They follow the timber
method: research first, design sheets approved by the owner, then game art built from the approved sheets. The
other sides farm from their own supply building (Human A Logistics Depot, Human B Salvage Yard, Shadow Black
Market). Machine does not farm.

Farms make food. Food is sold for credits or eaten by the side's population (see `close12/food12.md`).

## The four buildings

| Building | Size | Workers (owner) | Cost | Power | What it is |
|---|---|---|---|---|---|
| Field Farm | 5 x 5 tiles (20 m) | up to 8 | 250 | none | open vegetable field with a compact tractor, cold store and machine shed |
| Greenhouse | 3 x 3 tiles (12 m) | up to 4 | 450 | 5 (half speed without) | Venlo glasshouse with high-wire tomato rows, head house and buffer tank |
| Container Grow Lab | 4 x 4 tiles | 6: 2 in each of 3 containers | 700 | 10 (stops without) | three converted 40 ft grow containers side by side on one plot, with a cold store |
| Vertical Grow Tower | 4 x 4 tiles | exactly 2 | 1200 | 15 (stops without) | tall rack tower of stacked trays with a tray lift, and a processing hall |

Each also costs a quarter of its credits in timber. Food comes out in whole bins (Field Farm) or crates. The power
numbers for the Lab and Tower were picked by the build lane; the owner's brief said only that they need power.

## How each one works

**Field Farm.** The crop goes through four stages: planting, young, growing, harvest.
- **Crew:**
  - The driver (slot 0) drives the tractor; the farm's machine works only while he is inside.
  - At planting, the tractor pulls a two-row transplanter with two planters riding it.
  - While the crop grows, a hose-drag rain gun waters the field and the crew hoe between the rows.
  - At harvest, the tractor pulls a trailer with a packer on it while the rest cut by hand.
- **Bins:** the tractor carries each full bin on its forks to the cold store stack and comes back.

**Greenhouse.**
- Two workers plant, then ride the two pipe-rail trolleys along the tomato rows to tend and pick.
- A third pushes the crate cart to the pallet stack and a fourth stacks.

**Container Grow Lab.**
- In each container, one worker grows (plants, tends and cuts at the panel walls) and one packs.
- A container is dark when nobody is in it or there is no power.
- A full pallet goes to the cold store on a pallet jack.

**Vertical Grow Tower.**
- One worker seeds trays on the seeding line and packs crates; the other tends and cuts.
- The tray lift carries trays up into the racks and back down to harvest.
- With fewer than 2 workers, or no power, it stands idle with its lights off.

## Seeing the crew

Every assigned worker is drawn at his own job, and each can be seen from all four view sides. This is checked by
counting each worker's own pixels from every side: at least 40 for a worker, 20 for any other moving part. To get
there, the working pictures cut parts of the building away:
- **Lab:** the container side walls are cut to 1.1 m. From two sides the panel rows in front of a grower are also cut, and from one side the cold store.
- **Tower:** a notch is cut out of the tower from the two sides where it hid the hall.
- **Greenhouse:** the roof, the near glass, the roof beams and the tall tomato rows are cut to about 1.3 m, the head house and tank to 1.2 m.

The closed, damaged and build pictures keep the whole building.

## Sheets and art

- Design sheets (approved 2026-12-07): `contact/farm/farm_human_a_1.png` (Field Farm, Greenhouse),
  `contact/farm/farm_human_a_2.png` (Lab, Tower), `contact/farm/farm_overview.png`, `contact/farm/farm_outlines.png`.
- Game art sheets: `contact/farm/game/a_buildings.png`, `a_work.png` (Field Farm, Greenhouse) and
  `b_buildings.png`, `b_work_lab.png`, `b_work_tower.png`, `b_work_lift.png` (Lab, Tower).
- Write-ups: [farm12s.md](close12/farm12s.md) (rules and sim), [farm12ga.md](close12/farm12ga.md) (Field Farm and
  Greenhouse art), [farm12gb.md](close12/farm12gb.md) (Lab and Tower art), [food12.md](close12/food12.md) (food).

## Sources

Searched and read 2026-12-07 by the design lanes. Some were read only as search result summaries, and the pictures
were found through image search, so treat sizes as close, not exact.

- **Venlo glasshouses.**
  - Big Dutchman horticulture brochure (bay widths 6.4 to 12.8 m, gutter heights 3 to 6.5 m, pipe-rail trolleys and harvest carts): <https://www.bigdutchman.asia/uploads/leaflet/e-horticulture-brochure-2024.pdf>.
  - Prospiant Venlo Pro: <https://prospiant.com/products/growing/greenhouses/venlo-pro>.
  - Agriculture XPRT Venlo greenhouses: <https://www.agriculture-xprt.com/products/venlogreenhouses-443512>.
- **High-wire tomatoes:**
  - WUR: <https://edepot.wur.nl/507532>.
  - Alabama Extension: <https://www.aces.edu/?p=109460>.
- **Compact tractor size (John Deere 4066R):** <https://www.tractordata.com/farm-tractors/007/5/7/7575-john-deere-4066r-dimensions.html>.
- **Hose-drag irrigation traveller:**
  - NC State Extension: <https://content.ces.ncsu.edu/selection-and-management-of-efficient-self-propelled-gun-traveler-irrigation-system>.
  - Kifco E110 listing: <https://www.tractorhouse.com/listing/for-sale/220208271/2026-kifco-e110g-irrigation-equipment>.
- **Produce pallet bins (Schoeller Allibert Maxagri):** <https://www.schoellerallibert.com/us/products/2310500>.
- **Container farms (Freight Farms Greenery S):**
  - Size and power: <https://www.freightfarms.com/greenery-s>.
  - Plant panels and drip: <https://www.freightfarms.com/greenery-s-hydroponics>.
  - Rear bay layout: <https://freightfarms.com/blog/greenery-webinar-recap>.
- **Vertical farms:**
  - Intelligent Growth Solutions Growth Towers (6 to 12 m): <https://www.intelligentgrowthsolutions.com/product/growth-towers>.
  - Jones Food Company (17 tiers to 12 m), AeroFarms (12 levels, 9 m) and Plenty (seeding by robots on a conveyor line), from press coverage found by search.
- **Several containers on one plot:** Square Roots, Brooklyn (ten containers side by side), from press coverage.
