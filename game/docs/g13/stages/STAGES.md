# Storage floor: dig and fit-out stages (FLR-02-R, fix round 4 after the art director's third REJECT)

Files: `storage_stages_sheet.png` (8 views, 2x close-ups), `storage_<stage>_<view>_loop.gif` (8 loops; the dig loops have 128 frames,
the fit-out loops 64, all at 500 ms a frame), generators `tools/art/g13_stage_storage.gd` (shared kit) and
`tools/art/g13_floor_storage_stage.gd` (`--floor=storage_stage --stage=dig1|dig2|fit1|fit2 --view=hall|rooms`). Photos and what was
taken from each: `RESEARCH.md`.
Walls, gates, room rectangles and the finished machines' spots are the approved floor's (the stage script extends the approved
generators; finished parts are drawn by the approved functions). The approved generators are unchanged: the approved Storage hall
and rooms sheets re-render with 0 px difference (`.plan/g13/run/evidence/s2/art3m-unchanged.log`).

Motion and clearance are checked on every frame and on the wrap by `.plan/g13/run/tmp/s2-art3g/seams.py` over a record-only build
of all 8 loops (`.plan/g13/run/evidence/s2/art3m-seams.log`, `VIOLATIONS: 0`): each vehicle moves at most a quarter of its length
and at most site speed per frame (loader at most 1.0 m, forklifts at most 0.8 m), turns at most 20 degrees a frame and only while
it travels (no turning on the spot), the loader's articulation changes at most 10 degrees a frame; people walk at most 0.75 m and
turn at most 45 degrees a frame; and no vehicle or walker overlaps any recorded prop, wall, the main lift or another vehicle in 3D.
The fit2 crane load (swing jaw with housings, eye and shaft, and the hook block) is checked the same way against every prop,
person and vehicle, hangs plumb under the trolley, and is hoisted at most 0.15 m a frame.

## Rooms views and the hall
Like the approved rooms view, the hall is drawn in full in the rooms views, in its own stage. The rooms are the four back rooms
behind their gates. The loader, which crosses the hall wall, is drawn whole in its cut and clipped at the wall plane in the hall, so
it only ever passes through the gate opening.

## What each stage shows (only what is visible in the loops)
| Stage | Hall | Back rooms |
|---|---|---|
| dig1 | The small module keeps working: two loaded racks, its forklift reverses along its aisle and back. At the open west gate (8-9): compressor, gate posts with lamps, the boom barrier raised upright on the south post, a hard-hat sign low on the north post, a duct fan with the vent duct rising from its mouth to 3.6 m, then hung along the gate's north jamb into the drive, beside the lane (never over it; the boom stands on the other post, so it never touches the duct), hoses on the floor, spill on the slab. The articulated loader reverses out of the control room along the lane centre, through the gate, and round a curve in the hall (rear and front frames bend at the hinge as it goes), stops, drives forward with the arms rising to a muck skip by the gate and tips rock by rock, then reverses to the stop and trams back into the room. The skip handler (a forklift) lifts that skip full, carries it to the hopper by the main lift, the skip's bottom flaps open and the rock drops out rock by rock; it brings the skip back empty, sets it down and parks. Tyre marks show both lanes. Survey lines of the finished footprints on the slab. | Control room: two-boom jumbo drilling the face with its crew; the loader crowds into the muck heap at the face (faceted heap with loose chips), rocks go into the bucket one a frame, and after it leaves the scaler bars rock down onto the toe one by one. Spares room wall being sprayed by the shotcrete manipulator and a hand lance; wet dark edge on the fresh lining; the sprayed shoulder in front of it is a lumpy skin over the rock with darker, still-damp patches. Undug rock shows as a broken, faceted mass with dark joints, and the crest along the top of each dug wall is broken rock too (jittered, darker facets with joints and loose chips, no row of caps); sprayed walls are grey and lumpy, the unsprayed stretch is meshed and bolted. |
| dig2 | The same chain from the north gates (10-11, 14-15): the loader comes out of the dust room, curves west in the hall, stops and drives east to the skip; the handler runs the skip straight west to the hopper by the main lift. Each gate's duct fan stands west of the lane; its duct rises there, crosses 3.6 m up to the gate's west jamb and runs in along it, so neither in the hall nor on screen does it pass over the loader or the handler. Each gate's boom barrier stands raised on the east post and the hard-hat sign hangs low on the west post, so no gate part touches the duct (checked: `.plan/g13/run/evidence/s2/art3m-screen.log`, 0 duct/vehicle and 0 gate-part/duct overlaps in projection, 0 in 3D, and every duct end touches a fan mouth, a jamb or another duct: 0 unconnected ends in all 8 views). | Spares and control lined or being lined (the sprayed shoulders at the room mouths are a lumpy skin over the rock with darker patches); dust room dug, meshed and bolted, the loader clearing its last heap with the same cycle; assay face drilled by the jumbo. |
| fit1 | Hall offline. Racking on the finished pitch: uprights every 0.6 tile (2.4 m) along each row, beam planes at 0.15 m + 2.0 m per level; rows from the far end are full height, then half height, then base plates only at the near end; beams on the first bays of the first two racks. Scissor lift in the first aisle (wheeled chassis, stacked arms, deck with rails) rising and falling with a fitter. A forklift reverses a bundle of beams along the open cross aisle in front of the racks (never into an aisle), lowers it onto the two timber bearers strapped under it, drops its forks clear, backs off, drives back in, lifts it and returns. Crushers, screens and the baler sheeted on skids, tube scaffold with two workers, welder, crates, cable drums. | Dust room: the baghouse stands seated on its four legs (pyramid hopper, rotary valve and a dust skip under it, three inspection doors, the explosion-vent flange blanked off, outlet stub, roof handrail); a fitter on a scissor lift beside it rises and falls, and the fan skid is inched along on toe jacks. Fitters carry crates through the door corridors and an electrician pulls a cable from a drum along the corridor and back. At each end of a beat a walker stops and turns through the side facings, 45 degrees a frame. |
| fit2 | Store and baler finished (approved). Crushing line being erected on the finished spots: a bridge crane (runway beams on four columns, girder, trolley, two dark hoist ropes and two slings) slowly (at most 0.15 m a frame) lowers the swing-jaw assembly (red-oxide jaw stock with ribs, toothed liner, eccentric shaft through the eye, a bearing housing on each shaft end) until the housings sit on the machined seats of the side frames, and lifts it off again; a rigger guides it with a tag line; the two flywheels wait on dunnage; cone crusher shell with its ring of springs, domed upper frame and spider arms; sizing screen with decks half done; conveyor frames without belts; magnet frame with the magnet being lowered; eddy-current drum; picking cabin frame. | Finishing work: fitters on wheeled access towers rising and falling, crates carried through the door corridors, cable pulls from drums along the corridors. The rooms themselves are the approved rooms. |

Loops repeat one working cycle. Material that is handed over goes back and forth (the bundle is re-staged, the skip returns empty);
nothing appears or vanishes, so a loop shows work in progress and not progress between stages. There is no gantry in any view.

## Which photo backs which machine (full URLs in RESEARCH.md)
- Drill jumbo: Ceneri_Base_Tunnel_Drilling_Jumbo.jpg. Face with drill holes and muck: NATM.JPG.
- Shotcrete lance and lining: Bauarbeiten_oestliches_Domumfeld-Koelner_Dom-Spritzbeton-8306.jpg, Shotcrete_Covered_Cliff_Auckland.jpg.
- Articulated loader (LHD): Load_Haul_Dump,_Cobar,_2017_(01)/(02).jpg, Load_haul_dump_machine.jpg.
- Rock faces, joints and shotcrete skin: NATM.JPG, Tunnel_entrance_excavation_(51554363793).jpg, Shotcrete_Covered_Cliff_Auckland.jpg.
- Bridge crane over the jaw: New_Bridge_Crane_Installation.jpg, Ows_Bridge_Crane_Installation_(15047217963).jpg. Jaw plates: Rock_crusher_jaws.jpg, Jaw_Plates.jpg; swing jaw on its shaft: Jaw_crusher,_Sound_Democrat_mill.jpg. Cone springs: Compound_Cone_Crusher_(VSC_series).jpg.
- Racking going up: Modern_warehouse_with_pallet_rack_storage_system.jpg, Vollautomatisches_Hochregallager_fuer_Europaletten.jpg, Warehouse-plastic_industry2.jpg.
- Crushing line frames: Stone_crusher_in_Merehead_Quarry_-_geograph.org.uk_-_1449160.jpg. Scaffold: Catari_us_scaffolding_piperack.jpg.
- Scissor lift: JCB_S1930E_Scissor_Lift_at_Rajiv_Gandhi_International_Airport,_hyderabad.jpg.
- No photo: the baghouse (body, hopper, valve, doors), compressor, site cabin, muck skip with bottom flaps, lift hopper and handler,
  the beam bundle's bearers, sheeted skid-mounted crushers, welding set, cable drums, access towers. Drawn from general knowledge of
  the equipment class (sizes in metres in the code); NOT VERIFIED against a photo.
