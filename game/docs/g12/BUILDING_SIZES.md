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

## Close-out (2026-12-06)

The three items left open by slice 11 are done. Aircraft were measured from their own sprites (about 11.3 px per m).

| Building | Footprint before -> after | Change |
|---|---|---|
| Seismic Bay | 3 -> 3 | Bay 9.1 m deep and 5.2 m wide outside (was 6.0 m by 4.4 m), walls 5.9 m, earth roof to 6.5 m. Service door 4.0 m wide and 5.3 m high (was 3.6 m by 3.1 m), 0.6 m over the top of the crawler's 4.7 m thumper tower as modelled, so no lowered mast is needed. Crawler: 7.0 m long, 2.8 m wide. |
| Shade Dart Pad | 3 -> 3 | The parked Dart is gone from the building picture. A Dart on the deck now shows one Dart. |
| Helipad (Human B) | 2 -> 3 | Plot 12 m (was 8 m). Asphalt landing surface 10.2 m with a white edge line, yellow touchdown circle, white H and green edge lights; floodlight tower, fuel drums and pump, crates, windsock. |
| Forward Helipad (Human B) | 2 -> 3 | Plot 12 m (was 8 m). Aluminium landing mat 10 m with a white H, orange corner markers and lights; sandbag wall on the back edge, windsock, crates, drums. |
| Light Hangar (Human B) | 2 -> 2 | The old hall was 5.8 m wide outside, too narrow for the Recon Plane's 5.6 m wing once the walls are counted. Redrawn as an arched corrugated-steel hangar 7.2 m wide, 4.2 m high at the crown, 6.1 m deep, with a door about 7 m wide: 0.7 m clear each side of the wing. It stays 2 x 2 because the airfield apron slot it sits on is fixed at 2. Upgrade levels add a fuel trailer and ammo crates, then a tool cart, engine stand and work lights, then a concrete shell with earth berms and sandbags. |

Widest aircraft against the pad plot, 8 m before and 12 m after: Heavy-Lift 9.5 m, 119% -> 79%; Gunship 7.7 m,
96% -> 64%. The VTOL Dropship (6.7 m, 56%) could not use these pads before (see Side effects).

Files: sizes in `content/g5/air.json`; Human B models in `tools/art/g12_roster_models_bld.gd` (new section at the end);
Seismic Bay and Dart Pad in the same file; `tools/art/g12_fit.gd` draws the three Human B buildings from those models and
got a `--only=<ids>` partial run; `tools/art/g5_bld.gd` table sizes for the two pads set to 3.

### Checks

- `g12_roster.gd -- --only=a_cg_seismic_bay,a_cg_shade_dart_pad`: rc 0, `G12_ROSTER a_cg_seismic_bay size=3`, merged
  into the group manifest.
- `g12_fit.gd -- --only=b_helipad,b_forward_helipad,b_hangar_light`: rc 0, `b_helipad model size=3`,
  `b_forward_helipad model size=3`, `b_hangar_light model size=2`, 42 old files removed. Compared with the manifest from
  before the run: only those three buildings and their icons changed; all 1484 listed files exist with matching md5.
- `g5_bld_gen.gd` (whole group): rc 0, `G5_BLD_ART wrote 938 files`. Compared with a snapshot from before the run: only
  the b_helipad and b_forward_helipad entries changed (size 2 -> 3) and their 22 files; every other file is
  byte-identical and all 937 listed md5s match. These two g5_bld pictures are not the ones the game shows (g12_fit
  replaces them); the run only keeps the old group in line with the content size.
- Tests: test_airops71, test_borers12, test_g10_content, test_g10_counterghost, test_map_io, test_stage10,
  test_art_unique12, test_art_g3b, test_art_g5_bld, test_editor_g5, test_vtol8 (the only tests that name these
  buildings are test_art_g5_bld and test_editor_g5). First run: `RESULT pass=85 fail=1 files=11`. The one failure was
  test_art_g3b ("sane frame size a_cg_decoy_flare", with image load errors); that run overlapped another lane
  regenerating the g12_roster group (10:21Z to 10:27Z). Rerun of test_art_g3b alone afterwards:
  `RESULT pass=5 fail=0 files=1`. test_art_g5_bld passes, including "footprint size matches content" for both pads.

Pictures (current designs, each beside its unit and a 1.8 m soldier):
`.plan/s12/tmp/bld12b/cg_two.png` (Seismic Bay from both sides beside the crawler; Dart Pad with one Dart) and
`.plan/s12/tmp/bld12b/b_air.png` (Helipad and Forward Helipad with a Heavy-Lift landed; Light Hangar beside the Recon
Plane, at level 0 and level 3).

### Side effects

- Under the existing VTOL rule (`sim/systems/airfield.gd` pad_fits: a VTOL may use a pad only if the pad is at least its
  landing size, 3), the VTOL Dropship and the CN Vanta can now land on Human B Helipads and Forward Helipads. Before,
  at size 2, they could not. No rule was changed.
- The CN Vanta is drawn 16 m across, wider than the 12 m plot.
- A Helipad takes two craft. They park 0.9 tile (3.6 m) apart (`sim/systems/air.gd`), closer than their rotors. This is
  sim behaviour and was not changed.
- No web source was read in the close-out: the two pages tried did not open. The pad and bay rules above are slice 11's.

## Air close-out (2026-12-06)

The four air items above (parking, VTOL dropship on Human B pads, Vanta, pad placement) are done. Sizes are each craft's
widest outline across its 8 facings, measured from its own landed (or idle) sprite at 11.3 px per m:
`content/g5/air.json` `rules.g5_air.size_m`, 29 helicopters and VTOLs.

What it does now:

- **Parking.** Two craft on one pad stand at least the larger one's size apart, never closer than the old 0.9 tile
  (3.6 m). A pad takes a second craft only when both fit across it; otherwise the second sets down on open ground beside
  the pad (`sim/systems/air.gd`, section AIR12). Human A Helipad (8 m) and Human B Helipad (12 m): one helicopter each.
  FARP (16 m): two 7 m Attack Helicopters, 7.0 m apart. Small drones (about 2 m) keep the old 0.9 tile row exactly.
- **A pad is home only to craft that fit on it (HELI12, owner pick).** A pad gives a home slot to a craft only when it
  fits beside the craft already homed there (`Airfield.home_fits`, the parking rule above). An 8 m or 12 m helipad is
  home to one helicopter, and production refuses a second one (`no_free_pad`, also on the build button). A craft made
  anyway beside a full pad gets no home. Two 2.1 m Loyal Wingman drones still share an 8 m pad; on the Last Protocol
  start the drones appear after the helicopters, find no room on a helicopter's pad and fly with no home (visitors on
  any free pad). Before HELI12 the second craft kept its home slot and set down beside the pad (`Air.home_room`,
  removed). Details: `docs/g12/close12/heli12.md`.
- **VTOL Dropship on Human B pads.** The one that reaches them is Human B's own (6.7 m, 56% of the 12 m pad): it keeps
  using them. Human A's (8.0 m) still never takes a 2 x 2 helipad.
- **Vanta.** Landing square 3 -> 4 (`content/g7/defs_g7_vanta.json`) and a size rule in `Airfield.pad_fits`: a VTOL
  never takes a pad or airfield base narrower than it is drawn. The Vanta (14.3 m A, 14.9 m B since HELI12; were 15.5
  and 16.0 m) is not offered a 12 m Human B pad or an 8 m airfield base. The 16 m FARP still takes Vanta A. Its home is unchanged: the barracks roof
  deck of its CN facility.
- **Own home first.** The size rule never turns a craft away from its own home. Without this the Overlord (19.6 m),
  built into a heavy hangar at an 8 m airfield, came back and stopped on open ground 5 tiles from the airfield instead of
  on it (found by the home check below, fixed in `Air._own_field`).
- **Pad placement.** `.plan/s12/tmp/air12/pads_place.gd`: the computer player's own site search for both 3 x 3 Human B
  pads, both sides, every map, four anchors round each HQ: `PADPLACE maps=14 tries=176 placed=176 no_site=0
  placement_problems=0`.

Every craft's home, checked (`.plan/s12/tmp/air12/home_probe.gd`, log `.plan/s12/tmp/air12b/home_all.txt` and
`home_machine.txt`). Each craft is made at its producer by the real production path, then sent home from 14 tiles out
by the player's return order and by low fuel:

| Craft | Built at | Stands at after the return |
|---|---|---|
| Attack Helicopter, Transport Gunship, Conductor, wingman drones (A) | Helipad (8 m) | centred on that pad |
| Gunship 7.7 m, Heavy-Lift 9.6 m (B) | Helipad (12 m) | centred on that pad |
| VTOL Dropship A 8.0 m | heavy hangar at the Airfield | on that airfield, 2 tiles from the hangar |
| Overlord 19.6 m | heavy hangar at the Airfield | centred on the Airfield's 20 m landing spot (HELI12) |
| VTOL Dropship B 6.7 m | heavy hangar at the Aerodrome | on that aerodrome, 2 tiles from the hangar |
| Machine Hornet, Harrier, Lifter, Swarm Queen, Drone Carrier | drone bay at the Launch Rail | on that rail, 3.8 tiles from the bay |
| Vanta A 14.3 m, Vanta B 14.9 m (HELI12) | Sentinel barracks, CN facility | centred on the barracks roof deck (15 x 7 m) |

Hangar craft came back to their field, not into the hangar, before AIR12 too (AirNoPad alert); that is unchanged.
Counter-Ghost aircraft and Shadow Coalition aircraft have no home in the air system (they never had one); the CN stealth
dropship's home is covered by test_airfix71.

### Checks

- `tests/test_air12_close.gd` (new, 7 tests): `RESULT pass=7 fail=0 files=1`. It covers no overlap on a shared pad,
  the old row for small craft, two helicopters on the FARP, a land order onto a full pad, the row rule for every pair of
  sizes, where the Vanta and the dropships fit, and "every craft lands at its own home" (14 craft with a producer and a
  home, each made by production and sent home).
- State hash, full AI-against-AI matches of 14,000 ticks (`.plan/s12/tmp/ai12d/runs_c.gd`), rerun after the own-home
  fix, all five the same as before AIR12: base seeds 1, 2, 3 `6ee9c0407535` `9e73727e09b4` `6520b431c8fe`; Human B
  against Machine seeds 4, 5 `9dfd6f4aef29` `08f5ed47fe37`. Logs `.plan/s12/tmp/air12b/h_123.txt` and `h_45.txt`.
  Run again after the home-slot fix: the same five hashes (`.plan/s12/tmp/air12d/h_123.txt`, `h_45.txt`).
- The 29 test files that cover aircraft, pads, airfields and the maps and modes they appear in (`test_air`,
  `test_airfield`, `test_vtol8`, `test_lpmode7` and 25 more). Before the home-slot fix: `RESULT pass=283 fail=2
  files=29` (`.plan/s12/tmp/air12c/tests29.txt`), both failures in `test_vtol8`. After it: `RESULT pass=284 fail=1
  files=29` (`.plan/s12/tmp/air12d/tests29.txt`). `test_vtol8`: 4 pass, 1 fail.
  - `test_vtol8_aircraft_return_to_own_pad_centred`: fixed in code. It failed because a Loyal Wingman drone took a
    helicopter's pad while the helicopter was out (the home-slot bullet above). It passes now.
  - `test_vtol8_land_on_small_helipad_redirects`: still fails, on purpose. It orders a 7 m helicopter onto an 8 m
    Helipad that already holds its own helicopter. Under the room rule that pad holds one, so the ordered one lands
    beside it. Before AIR12 the two stood 3.6 m apart on the pad and overlapped by 3.4 m. The test change (the pad's
    own helicopter takes off first, then the order is given) waits on need `test.vtol8` (board seq 1598).
- The "taken" pad setup in `tools/airfix71_probe.gd` (`apply_state`) now fills a helipad or FARP by room
  (orchestrator decision). The craft under test leaves its pad first, then other craft are placed on the pad until it
  has no room left for it. Before, the extra craft were placed while the craft under test still stood on the pad, so
  under the new room rule they set down beside it and the pad ended up empty. The test's expected results are
  unchanged: with its pad taken, every craft must hold beside it with an alert. After the change:
  `test_airfix71`, `test_airops71`, `test_air12_close`: `RESULT pass=21 fail=0 files=3` (16 matrix cases, 0
  failures). Run again after the home-slot fix, inside the 29-file run above: `test_airfix71` 6 pass, `test_airops71`
  8 pass, `test_air12_close` 7 pass, 0 fail (`.plan/s12/tmp/air12d/tests29.txt`).

Picture: `.plan/s12/tmp/air12b/look.png` (zoomed crops `look_zoom.png`), a windowed game screenshot from a save built
by `.plan/s12/tmp/air12/look_build.gd`. The FARP holds two Attack Helicopters, each on its own H, rotors clear of each
other. The Human B Helipad holds one Gunship in its touchdown circle and nothing else. The Vanta A sits on the yellow
roof deck of the Sentinel barracks; it fills the deck end to end and its tail reaches just past the deck's back edge
(the 0.5 to 0.7 m mismatch below). The Human B pad and its Gunship are owned by the Human A side in that save so the
two sides do not fight; the art is the Human B art.

## Not done

- Forward Repair and Patron Office (Shadow Coalition) are still small beside the Recovery Truck and Patron CAS. Both are
  built on the owner-approved G10 building pictures with G12 fittings added, so fixing them means redrawing G10 art.
- The placement check did not cover the three Last Protocol maps (lp_test512, last_protocol, lp_test768): they refuse a
  skirmish match.

Settled by the owner's picks on 2026-12-06 and done in the close-out (HELI12, `docs/g12/close12/heli12.md`):

- Vanta bigger than its roof deck (15 x 7 m): both Vantas are drawn at 0.93, Vanta A 14.3 m and Vanta B 14.9 m across
  (were 15.5 and 16.0 m). Both land on the roof deck in a match.
- Overlord (19.6 m) wider than every pad and airfield base: the Human A Airfield has a 5 x 5 tile (20 m) landing spot
  beside its 8 m base, in the sim and in the building art. An Overlord built at its heavy hangar stands on the spot and
  returns to it.
- Two home slots on a pad that holds one helicopter: a pad is now home only to craft that fit on it, so an 8 m or 12 m
  helipad is home to one helicopter and production refuses a second one. `test_airfield` was changed to match (need
  board seq 1765, applied).
- The `test_vtol8` change (need board seq 1598: the pad's own helicopter takes off first) was applied by the
  orchestrator.
