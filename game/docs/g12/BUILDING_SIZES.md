# G12 slice 11: buildings sized to the units they keep

Owner note (2026-12-03): buildings drawn in G12 must be in proportion to the units they train or house.

## Rules used

- Scale: one tile is 4 m, so a footprint of size n is 4n m square. A soldier is 1.8 m.
- A landing pad's surface is at least one rotor diameter across (FAA AC 150/5390-2B).
- A vehicle bay holds its largest vehicle with room to work round it (USAF vehicle maintenance facility guide,
  UFC 4-214-02).
- People-sized parts (doors, tents, racks) keep their real size. Only the surface or bay that holds the unit grows.

## What changed

| Building | Footprint | Change |
|---|---|---|
| Cage Dock | 2 -> 3 | Drawn at true scale. It was a 3 x 3 design shrunk to two-thirds. |
| Seismic Bay | 2 -> 3 | Bay 6 m deep, service door 3.6 m wide and 3.1 m high. |
| Watch Helipad | 2 -> 3 | Deck 10 m across (was 7.5 m). Stem and struts thickened. |
| Insert VTOL Pad | 3 -> 4 | Pad 14.8 m square (was 10.8 m). |
| Medevac Helipad | 2 -> 3 | Pad 9.5 m across (was 5.8 m). Tent, rack and windsock moved to the corners. |
| Shade Dart Pad | 2 -> 3 | Deck 10 m square (was 6.7 m). The Dart parks square, not corner to corner. |

Sizes are in `content/g10/defs_g10_counterghost.json`; models in `tools/art/g12_roster_models_bld.gd`; art regenerated
with `tools/art/g12_roster.gd` (only these six buildings changed).

Widest unit against footprint width, before and after: Medevac Hook 119% -> 79%, Watch Rotor 106% -> 71%, QRF VTOL
98% -> 73%, Shade Dart 87% -> 58%, Suit Cage Truck 81% -> 54%, Seismic Crawler 74% -> 49%.

## Checks

- No map, scenario or computer-player layout names these buildings; the computer player sites by the definition's size.
- `--debug-select=pads12` places all six in a row with their units and audits the footprints:
  `PADS12 placement_problems=0` (proc_plains_m, seed 7). Picture: `contact/sizes/pads12_play.png`.
- Building beside its unit, one sheet: `contact/sizes/resized_six.png`.
- Tests: test_airops71, test_borers12, test_g10_content, test_g10_counterghost, test_map_io, test_stage10 pass.

## Not done

- Forward Repair and Patron Office (Shadow Coalition) are still small beside the Recovery Truck and Patron CAS. Both are
  built on the owner-approved G10 building pictures with G12 fittings added, so fixing them means redrawing G10 art.
- The Seismic Crawler's raised drill mast is taller than the bay door. It is assumed to lower for the bay; no lowered
  frame is drawn.
- The general Human B airfields (Helipad, Forward Helipad, Light Hangar, all 2 x 2) have not been measured against
  every aircraft that lands on them.
- The Shade Dart Pad picture includes a parked Dart, so a real Dart beside it shows two.
