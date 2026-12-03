# G12: town houses you can enter, and art for farms and foragers

Built 2026-12-03 to close three gaps left by slices 8 to 10. Owner review of the pictures is open.

## Town houses (`sim/systems/houses12.gd`, command `occupy12`)

On any map with town houses (the Township map, Industrial Heartland, Last Protocol's town), foot soldiers can go
inside one.

- **How:** select infantry, press the Garrison key (Z) and click the house.
- **What happens:** when the first soldier reaches it, the house becomes a Fortified House of that side with four
  places. Inside, soldiers take half damage, are hidden until they fire, and shoot from the windows. Any other
  order brings them out.
- **Enemy options:** shoot the house down (1,600 hit points; the soldiers inside are thrown out hurt) or clear it
  with the Clear Building order. A house destroyed while held stays rubble.
- **Giving it up:** when the last soldier leaves, the house is an ordinary house again and either side can take it.
- A match where nobody enters a house keeps no state for this and runs exactly as before.

Test: `tests/test_houses12.gd` (3 of 3).

Limits: the computer player does not occupy houses by its own choice. Vehicles and heavy infantry cannot go in.
The town's ordinary houses are older, smaller-scale pictures than the Fortified House; redrawing them belongs to
the building-scale work the owner asked for on 2026-12-03.

## Art (`tools/art/g12_land.gd`, models in `tools/art/g12_land_models.gd`, group `assets/art/g12_land/`)

Drawn after looking at reference pictures (Bing image search, 2026-12-03). No source is copied part for part.

| Picture | What it shows | Drawn from |
|---|---|---|
| Fortified House | The town's one-storey house prepared for defence: windows sandbagged up to a loophole, the door blocked and a side entry cut, a sandbag position at the door, a lookout post through the roof, wire on the approach, the side's flag | Pictures of houses prepared as strongpoints and field-manual diagrams of the same |
| Farm plot | A fenced, tilled 8 m x 8 m plot: a corrugated grain bin with cone roof and unloading auger, a windpump on a lattice mast, a polytunnel, raised beds, a post-and-wire fence with a gate gap | Aerial pictures of small farms with grain bins and polytunnels |
| Cutting site | A 4 m x 4 m patch of trodden ground: a log on a sawhorse with a chainsaw, a stack of cut lengths, a stump | Pictures of forestry sawhorses and log stacks |

The house is 8 m x 8 m on the ground with walls 3 m high, so a 1.8 m soldier reaches a little over half way up the
wall. The grain bin is 2.3 m across and 4.3 m to the top of its cone.

Sheets: `docs/g12/contact/land/land_town.png` (design sheet with a soldier for scale) and
`docs/g12/contact/land/town12_play.png` (in the game). To see it in the game:
`--autostart --autostart-map=proc_city_m --debug-select=town12`.

## Where the farm plot and cutting sites stand (`sim/systems/land12.gd`)

Both are real placed objects on their own ground, not pictures laid over the map. Nothing else can be built on
them and units walk round them.

- **Free ground** means: inside the map, buildable terrain (no road, wood, water, ridge or map building), and no
  building, unit, resource or wreck on it (`ground_free`).
- **Farm plot (2 x 2 tiles):** placed when a depot becomes a farmstead, on free ground touching the depot. The
  side in front of the depot is tried first; ground wedged against another building is the last choice, so lanes
  stay open. If there is no free ground beside the depot the order is refused with a message and nothing is
  charged. Destroying the plot (500 hit points) ends the farmstead; losing the depot removes the plot.
- **Cutting site (1 x 1 tile):** each forager works at a site on the nearest free cell within 2.6 tiles, beside
  the trees and never in them. Foragers close together share one site. A site is taken away when nobody is
  working at it.
- The pictures fit their footprints exactly (the generator fails if a model reaches more than 6 pixels past its
  footprint; all three measure 0).

Tests: `tests/test_land12.gd` (8 of 8), including `test_farm_plot_takes_its_own_free_ground` and
`test_cutting_sites_stand_on_free_ground_and_never_overlap`. The `town12` scene also prints a placement audit from
the running game; on 2026-12-03 it reported `placement_problems=0`.

Limits: the plot and the cutting site are still pictures (the windpump does not turn and the saw does not move),
and the soldier beside a cutting site stands still. That belongs to the animation work the owner asked for on
2026-12-03. A computer player does not make farmsteads or forage by its own choice beyond what slice 10 already
does.
