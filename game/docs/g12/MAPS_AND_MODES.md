# G12 slice 8: maps and modes

Everything here is a match option and is off by default. A match that does not ask for it runs exactly as before.

## Seasons, storms, day and night (`sim/systems/env12.gd`)

Match config: `env: {season: summer | winter | mud | storm, clock: true | false}`. Set on the skirmish setup screen
(Season, Day and night).

| Season | What changes |
|---|---|
| Summer | Nothing. |
| Winter | Rivers and ponds are frozen at the start: water becomes ground that can be forded anywhere. |
| Mud season | Vehicles off a road move at 65% speed. Soldiers are not slowed. |
| Storm season | A storm arrives after 60 s, lasts 60 s, then 120 s of clear weather, and so on. In a storm aircraft take no new move or attack orders and everyone sees 25% less far. |

Day and night: the match runs day 240 s, dusk 40 s, night 160 s, dawn 40 s. The night rules are the ones Last
Protocol already had (soldiers without night vision shoot worse unless lit); they now work in every mode. The HUD
clock shows the season and whether a storm is on.

## Procedural maps (`sim/maps/procedural12.gd`)

Five new skirmish maps. Each is a generator, not a fixed layout: the match seed decides where the woods, ridges,
ponds, hills and resource piles go, so a new seed is a new map of the same kind.

| Map id | Name | Ground |
|---|---|---|
| `proc_plains_m` | Open Country | Temperate: woods, low hills, ponds |
| `proc_desert_m` | Dry Basin | Desert: open sand, rock ridges, few trees |
| `proc_snow_m` | Frozen Plain | Snow: forest belts, lakes, ridges |
| `proc_waste_m` | Dead Zone | Wasteland: ruined plants, rock, little cover |
| `proc_city_m` | Township | A town in the middle: a street grid with houses and factory blocks, fields outside |

Fixed on every one: 128 x 128 cells, four starts, a road from each start to the centre, the same base resources for
every side, point symmetry (every side gets the same ground). Each generated map must pass the standard map checks
(every start and resource reachable on foot and by vehicle); the generator retries up to 12 times with the same seed.

Height: plain ground is level 1 and every hill is level 2 with sloped edges all round, so a unit on a hill sees
and shoots further and nothing is cut off. Township has five rises outside its streets.

Limits: no cliffs, valleys or ridges (two levels only), no rivers or bridges, no naval play. Foot
soldiers can go inside the town's houses (Garrison key, then click the house): see [town houses](LAND_AND_TOWN_ART.md).

## Special operations missions (`sim/systems/ops12.gd`)

Match config: `ops: true` (setup screen: Special operations). Orders are on the Missions page of the orders card.

A mission is a party of 2 to 6 foot soldiers sent to do one job and walk back to where they started. At most three
missions run at a time for a side.

| Mission | Cost | What the party does |
|---|---|---|
| Raid | 150 cr | Walks to an enemy building, takes 6 s to set charges, leaves. The charges go off 5 s later for 900 damage. |
| Sabotage | 100 cr | Walks to an enemy production building and takes 8 s to wreck the machinery. The building builds nothing for 90 s. |
| Reconnaissance | 40 cr | Walks to a point and watches for 8 s. Every enemy within 10 cells is marked and stays visible through fog for 60 s. |

A mission fails if the whole party dies. Any other order to a soldier takes that soldier off the mission; the Call
off button ends it for the whole party. Finished missions are kept for the after-action report.

Limits: the Raid, Sabotage and "Recon: enemy ground" buttons pick the nearest enemy building even if you have not
seen it yet. The party gets no stealth; it walks and fights like any other soldiers. The computer player does not
run missions.

## After-action report (`sim/systems/aar12.gd`)

Shown on the end screen of every mode, under the totals. It only reads the match; it cannot change it.

- Forces: trained, built, destroyed, lost, and what is still standing.
- Soldier roll: living soldiers with kills, best first (needs Named soldiers on).
- The fallen: notable soldiers who died, with their kills and when they fell.
- Special operations: every mission, how it ended and how many came back.
- Training: how many soldiers finished a course, and the base threat state (needs Soldier depth on).
- Conditions: season and weather.

A section with nothing to say is left out. `Aar12.text(w, fid)` gives the same report as plain text.

## Tests

`tests/test_env12.gd`, `tests/test_procmap12.gd`, `tests/test_ops12.gd`, `tests/test_aar12.gd`.

## Open for the owner

- `tests/test_maps.gd::test_maps_json_matches_generators` expects exactly 6 skirmish maps; there are now 11. The
  check was left as it is: changing the expected number is the owner's call.
- All numbers above are first values and have not been balanced.
