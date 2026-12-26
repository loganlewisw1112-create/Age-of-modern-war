# Found materials (DISC-R1) and the Refinery module

Status: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING. Design sheets only: no game code, no import. Every number is PROVISIONAL.

Sheets: `splitter.png`, `cask.png`, `refinery.png`, loop `refinery_loop.gif`.
Drawn by `tools/art/g13_finds_vehicles.gd` and `tools/art/g13_refinery.gd`. Sources: `../discoveries/RESEARCH.md`.

## Short list (decided by the owner, 2026-12-25)

| Find | Stock key | New? |
|---|---|---|
| Ore body | `ore` | no |
| Coarse-crystal body | `rare_metals` | no |
| Quartz vein | `quartz` | yes |
| Cut stone, ribs, plates | `exotics`, shown as "unclassified material" | yes, one key for all three so the stock never tells the origin |
| Hot ground | none, a heat source for a power module | no |
| Void, cavern | none | no |

Only two new resources: `quartz` and `exotics`. Metal veins feed `ore` and coarse crystal feeds `rare_metals`. This settles decision 5 for slice 6.
Only Human A has bunkers (decision 16), so the machines and the module are for Human A only. Worker residents run them, placed by automation (decision 21).

## Quartz

- Research: the Geology + materials lab moves the find to "supported", which unlocks the splitter-loader and the refinery's quartz line.
- Machine: Quartz Splitter-Loader, 8.0 x 2.2 x 2.3 m, tracks, 8 t hopper.
- Cycle: the drill sets a row of holes; the wedge is driven in and a crack runs from hole to hole; two gathering arms sweep the rock on to a belt; the hopper belt fills a freight wagon. No blasting, so the quartz stays clean.
- Use: refined quartz for optics and chips in later specialised factories.

## Unclassified material

- Extraction asks the player first (DISC-03).
- Machine: Cask Carrier, 9.5 x 2.6 x 2.8 m, six wheels, one sealed cask.
- Cycle: a diamond wire runs through two drilled holes and cuts one block free; the lid is set aside; the crane lowers the block into the cask; lid on, four clamps shut.
- Use: research and rare unlocks. One cask is one unit.

## Refinery module, 28 x 20 m (7 x 5 tiles), one storey

1 tip hopper, 2 jaw crusher, 3 double screen, 4 optical sorter that throws dark pieces into a red bin with air jets, 5 magnet drum, 6 two covered acid baths in a bund, 7 wash and dryer drum, 8 big-bag filler, 9 sealed cell with a remote arm, 10 roller door to the tunnel.
Exotics only ever enter the sealed cell. Its walls are cut low in the pictures; the real cell is closed and 3.2 m high. Three staff posts. States as on the other floors.

## Numbers, PROVISIONAL

| Item | Number | Set against |
|---|---|---|
| Refinery | 700 credits, 160 ore, 175 timber, 55 s, 30 power | between the first and a further add-on lab (800 and 600 credits); timber a quarter of credits (decision 19) |
| Quartz line | 8 t raw gives 4 refined in 30 s | one full hopper per run; not tested |
| Sealed cell | one cask in 60 s | twice the quartz run; not tested |
| Splitter-loader | 350 credits, 60 ore, no timber | guess; units never cost timber (decision 19); no comparable unit cost was read |
| Cask carrier | 450 credits, 80 ore, no timber | guess, as above |
