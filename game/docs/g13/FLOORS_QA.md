# G13 air wing floors: what was checked and what is still limited

Written 2026-12-09, refreshed the same evening after the Seraph, Wyvern and deep stores fix rounds. Layout decisions: `AIR_WING_DESIGNS.md`, section "Air wing floors: layout decisions". Files: `contact/floors/`. Nothing here is committed.

## How each view was checked
Each building agent ran seven checks per view: renders without script errors; frames looked at; loop seam measured (pixels changed across the loop point against a normal step); nothing floating or passing through; scale (4 m tile, 18 px soldier); labels and legend; owner answers visible. The orchestrator looked at one sheet per delivery by eye and has not watched any loop file play.

## Owner sign-off
- All seven floors approved by the owner 2026-12-10 ("approved - all floors"): Wyvern, Gryphon, Furies, Basilisk, Seraph flight, hospital, deep stores. Gryphon and hospital were first approved 2026-12-09.
- The approval covers the art as sent, including the listed limits below. Owner accepted 7 stowed plus a clear door bay for the Wyvern hangar.

## Known limits
- **Seraph.** The module was set back by shrinking its near side; the tunnel runs straight north. The rooms script still holds two unused helper functions.
- **Gryphon.** The garage is set back north rather than north-east (frame limit). Lift pods deep in the shaft are not drawn.
- **Wyvern.** The rack row of the lower level sits just north of the hangar footprint rather than directly under it. In the lower-level view the hangar is a ghost outline whose lines cross one stacker on purpose. The main Wyvern view and the turnaround view were not re-rendered after the store went to 13 m (ten turnaround frames compared pixel-identical).
- **Wyvern full view.** From above, the lower rack cells are mostly hidden behind the weapons room and hangar floors: the weapons room floor window shows the upper decks of stackers 1 to 4, and only stack 8's lower cell shows, through the hangar floor cut. The lower-store view shows all 16. Lift and crane columns and stack 8's front posts are drawn as stubs and outlines in this view only. The production line stands still during the store-to-launch half. The lift head frame and the east crane runway beam still cross above the pick area.
- **Deep stores.** The loading station's west footing stays 2.6 m high (it carries the vent deck edge and the bus duct posts); the north footing is 0.7 m. The south half of the vent duct's floor trench lies under the hall's rock rim. A roof girder crosses over the loader shuttle.
- **Basilisk full view.** The ramp head hides hangar south-row bays 1 to 3 and about half of north-row bay 1; a close-up shows them with the head left out. The hangar's far corner is cut by the frame edge (empty floor only). Re-racking is shown with a new airframe, not the same returner. The weapons lift is labelled twice (6 and 29).
- **Furies lift room.** No roof blast hatch and an open-sided headframe (a full one hid the cart on the landing). The cart rides the lift and both Furies views share one 16 m shaft clock (owner yes, 2026-12-09); the cart is not drawn deeper than 3 m down the shaft, and on the way down it is mostly covered by the empty frame it carries. The main view's frames did not change (its lift door is shut while the platform moves). The recovery sleeve is cut to 3.6 m in the lift-room view. Deluge branches have no hangers.
- **Loop files.** The GIF writer reduces colours to one 255-colour palette, so loops are not pixel-exact copies of the frames.
- **Furies.** A rack slot does not visibly empty when a stacker picks from it. The final Harpy sheet was not opened by its agent.
- **Hospital.** The north wall hides the cart for about one frame each way.

## Maglev terminal floor (LOG-05), pass 3 (2026-12-11)
Views: `floor_maglev` (the 192 x 116 m platform hall, pans), `floor_maglev_rooms` (the module band behind the north wall, walls cut at 2.4 m), `floor_maglev_heavy` (the unlockable heavy strip south of the hall), `floor_maglev_throat` (the 200 m west link throat). All four run on the same 48-frame clock.
- **Checked by machine.** `tools/art/g13_maglev_audit.gd` (main floor: every vehicle, the cart and its Wyvern, troops against every fixed item and each other, 48 frames) and `tools/art/g13_maglev_views_audit.gd` (the three views) report 0 problems. `tools/art/g13_maglev_v7_wireframe.py` layout checks all pass; `tools/art/g13_bunker_stack_fit.py` still finds 0 conflicts with the small launch tube moved west (f 96-114).
- **Ramps.** The ramp slab was drawn in a ground-mark layer (negative layer), which the pit's own floor painted over: that is why pass 2 still showed grey holes. It is now drawn depth-sorted.
- **Small launch tube moved** from f 116-134 to f 96-114 (layout v7.1 + pass 3) because it overlapped the hangar vestibule's north wall; the vestibule is now 28 x 25 m and its inner door opens onto a new re-wing bay.
- **Kit change.** `bunker_fixtures: false` in a spec turns off the bunker lift and stairs sprites (used by the three extra views). Default unchanged; the Furies key frame re-renders pixel-identical.
- **Known limits.** The rooms view cuts loads off where they rise into the floor above (a shaft head, the stacker's upper store, the tube top) instead of fading them. The throat's troughs are laid on the cavern floor and drawn in the flat ground layer, so a train always draws over them. The heavy strip uses the owner's local Anvil and Juggernaut proposal models when present (not in the repo); without them it draws same-size blocks. The high-bay's cross-dock pallet does not match the pallets on the main view's conveyor bridge one for one. Bending-beam switch throw is about 5 m (real low-speed Transrapid switch: 3.65 m).

- **Pass 3b (2026-12-11).** Air transfer hangar made 16 m deeper (r -64..0) for a parts store: two rack rows and a mobile stacker robot (charging dock in the north wall) that takes the wing crate from the high-bay parts port into storage and later to the re-wing jig. Vehicle stacker redesigned: 35 cells (two 4-tier racks), rail-guided stacker crane, returns lift from the underpass, I/O conveyor to the door; the cell emptied each half loop is refilled from the returns lift, so the store never runs down. Weapons lift room: shelving on three walls, the lift runs both ways (returns come down), a small service stacker unloads returns into storage and restocks the pick slots, and charges at an in-wall dock. Hall: power substation and a two-bay vehicle service point (mobile column lifts, hose reels, wheel dolly, tyre changer, balancer, fluid island; inverted pantograph charger, rolling scan arch) in open spots; the spares cage and crew post the owner did not want were removed. Stack fit still 0 conflicts. Views audit now samples four times per frame (robot paths between frames); 0 problems. Limits: the hangar robot's crate and the high-bay's cross-dock pallet are separate loops; vehicles in the service point stay parked (only lifts, arms and the arch move).

- **Pass 3c (2026-12-11).** Heavy strip: raised control cabin (load / transfer / launch board), two foam monitors with hydrants, Anvil cargo-pod staging rack with a rail-guided pod loader and an inspection stand, launch warning beacons and a status board at the tube, gantry access stair and gangway, heavy lift barrier and lights. Throat: route indicators before both switches, switch cabinets (point machine, beam heater), four jet fans, a cable trough with junction boxes and feeders, two refuge niches, maintenance walkways along A1 and BY. Views audit checks the throat details against every trough and both switch sweeps: 0 problems.

## Tooling notes
- Run the driver with `--out=<folder>`; without it, output goes to `docs/g13/contact/floors` and a sheet build there fails for lack of frames.
- A parse error makes the driver hang until its timeout; run with `< /dev/null` to see the error. Not fixed.
- Loop files are built with a lossless changed-pixels writer (`.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), about 1 to 3 MB each.
- **Seraph (2026-12-10, bunker stack).** The cradle tube moved 9 tiles east (x 20.5..28) behind a transfer bay; the three Seraph views render on a 2180 px wide canvas because this floor now pans (owner). Checked: launch frames 22-34 looked at one by one (rolls into the bay, bogies swivel, 36 m sideways onto the platform, platform up; return in reverse); the moved tube machinery is the approved drawing shifted, not redrawn. The rooms view's portal top and lock cylinders moved with it. Loop GIFs now use frame-difference compression (`optimize=True`): same frames, about 1.1-1.4 MB instead of 10-14 MB under Pillow 13.
- **Lab floor (bunker floor 14), 2026-12-11.** Layout v1.1 (`docs/g13/lab/layout_lab_v1_1.json`, `tools/art/g13_lab_wireframe.py`, all checks PASS): back rooms sit 12 m behind the north and west walls, out of the 4 m rock rim and the band the 7 m walls hide, reached by corridors; the autoclave sits between the hot lab and a clean corridor. Two views, 32-frame loops: `floor_lab` (entry, gowning, air shower, ISO 7 package clean room with reactors and a fill-and-seal line, dispatch rack and AMR, cold store, compute, office, autoclave unload) and `floor_lab_rooms` (laid open: change chain, chemical shower, hot lab with class III glovebox lines and breathing-air hoses, culture racks, effluent decon tanks, double-HEPA exhaust; exposure test cell with turntable, robot arm, test aerosol and extraction; control room). Suit-lab rotation exits only chemical shower → inner change → personal shower → outer change. Loop seams: main 1874 vs step median 1784; rooms 2895 vs 2759. The drawn cuts are 2 tiles wider than the rooms on their open side so the raised rock rim does not hide them. No collision audit was written for this floor (the actors follow fixed paths in open aisles).
- **Lab floor pass 2 (2026-12-11).** Hall: reagent + utility bay (bunded IBCs and drums, dosing pumps, process-water skid, nitrogen generator, chiller) with an overhead pipe rack to the reactors (flow shown while dosing .40-.56); a stores tech walks a tote of raw stock to the interlocked material pass box (hall door .15-.18, clean door .27-.31, lamp red while open) and the clean side charges reactor 1; differential pressure gauges at the clean doors; safety shower + eyewash, spill kit; UPS cabinets; O2 monitor beacon in the cold store (amber while LN2 vents). AMR route moved east of the bay (hands cases into the lift at x 4.0). Rooms: breathing-air plant (duty/standby compressors, twin purifier towers swapping, receiver, backup cylinders, CO monitor) feeding the hose rail, door from the widened autoclave clean corridor; sample canisters riding the transfer conveyor inside both glovebox lines, rapid transfer port docking; imaging bay (electron microscope); dunk tank; HEPA bag-in/bag-out ports, duty fan only; effluent sight-glass levels; test cell: arm swaps the panel through a sample hatch (.04-.28), sensor mast, camera, door interlock lamp, VHP fogging decon (.80-.92), live traces on the consoles. Layout v1.1 checks still all pass (25 items). Seams: hall 1974 vs median 2055; rooms 2953 vs 2884.
- **Lab floor pass 3 (2026-12-11): overlap audit, staff, emergency and shutdown states.** New `tools/art/g13_lab_audit.gd`: the floor kit records (REC_ON, off by default, no effect on rendering) every solid box, cylinder, upright rod and figure the scripts draw; the audit checks every pair in 3D at 192 samples per loop and classes hits MOVING / CROSS (two parts of the floor) / DEEP (inside one part, beyond a joint). It found and this pass fixed: walkers through the gowning bench, the clean-room airlock wall, the outer-change bench, an analyser, glovebox line 2 and the dispatch rack; two people on one spot at the reactor-station and glovebox handovers (now: the old shift leaves, then the new one steps in); the tote pushed through the shut pass-box door; the waiting case in the hatch chute and the AMR nosing into it; packages entering the case packer; the autoclave lamp in the rising door's path. Allowed by design: things wholly inside another (canisters in a glovebox, the tote in the pass box), people stepping through the lift door, the rack sliding out of the open autoclave. Result 0 problems in all three states (22.9 M pairs); the self-test (a crate dropped on the dispatch rack, a person at G2) is caught. More staff: lobby guard, QC tech walking the line, second cold-store tech, second compute tech, third office desk, breathing-air plant tech, effluent operator. States (`STATE` in g13_floor_lab.gd; views lab_emergency, lab_rooms_emergency, lab_shutdown, lab_rooms_shutdown): emergency = strobes, hall evacuated to the marked muster point with the warden counting, exposed worker under the safety shower, line / AMR / dosing stopped, clean doors locked, suit-lab staff queued through the chemical shower with back-to-back decon, breathing air on the backup cylinders, both HEPA fans, test cell sealed under extraction; shutdown = line stopped, lockout/tagout on the reactors and the dosing skid, bay valve tagged, pass box under UV, last autoclave cycle, AMR on its charger, shutdown crew round, hot lab fumigated (NO ENTRY), compressors locked out, one HEPA fan keeps the suite negative, last effluent heat cycle, test cell idle. Seams (last vs first frame / step max): lab 1992/3183, rooms 2972/4581, emergency 2348/2521, rooms emergency 3959/4147, shutdown 440/602, rooms shutdown 2409/2448.
- **Vehicle workshop main view (2026-12-11).** `tools/art/g13_floor_workshop.gd` from layout v1 (approved; corridors snapped to whole-tile wall gates, checks still all pass). The game's own borer models: MB-03 Viper under the wash gantry, MB-08 Ironclad over the inspection pit, MB-05 Badger whose powerpack crane bridge A lifts onto a stand and back, MB-10 Leviathan across bays 3 + 4 with a disc-cutter change from a scaffold (bridge B brings fresh cutters, takes the worn ones down). 32 t runway crane at 10.8 m (the Leviathan stands 8.7 m). Powerpack shop with jib crane, engine test cell (pack on a brake, exhaust stack), parts store (vertical lift modules, issue counter, racking), AMR parts cart to bays 1 and 2, track + wheel shop (link press, tyre changer, inflation cage), office; seven back shops seen through their doors. `tools/art/g13_workshop_audit.gd` (same method; borer and AMR footprints added from their model dimensions): fixed the end trucks and columns sunk into the runway beam, gantry posts through their rails, reels out of their housings, the bay 2/3 reel bank inside the Leviathan's tail (borer moved 0.8 m east); 0 problems; self-test catches a crate in the AMR lane and a person inside the Badger. Seam 928 vs step max 6122.
- **Vehicle workshop back shops laid open (2026-12-11).** `tools/art/g13_floor_workshop_rooms.gd`: the live hall plus two cuts (north x 5.5-21, west y 0-14.5; 2 tiles past the rooms on the open side so the raised rim does not hide them), door peeks for the other five corridors. Wash-water plant (separator, settling tanks, sand filter, alternating recycle pumps, clean water back to the gantry), POL store (bunded bulk tanks with supply lines to the bay reels, waste-oil tank on saddles, pump skid, drums), weld + fabrication (plasma table gantry and torch, two welding bays behind screens with fume arms and arc flashes, press brake), battery shop (charger racks with charge LEDs, hydrogen fan, eyewash, cart run), compressor room (duty / standby, dryer, receiver, air main), paint + blast booth (MB-01 Wraith, two painters with spray mist, floor grates, end filter bank; the door end left open), electronics + calibration (scopes with traces, calibration racks, a sensor turret slewing on its stand); 15 staff. Workshop audit now covers both views: 0 problems (4.4 M pairs); fixed the wash plant wall on the cut edge (cut widened), the booth's ceiling lines and floating lights removed, an end filter bank that would have blocked the booth door not added; self-test adds a person inside a POL tank (caught). Seam 1369 vs step median 4505.
- **Storage floor (13) layout v1 proposal (2026-12-11).** `tools/art/g13_storage_wireframe.py` -> docs/g13/storage: skip tipping hopper -> crushing + screening -> metal recovery + picking along the north wall, overhead conveyors to the aggregate bunkers and the baler, high-bay store, shipment staging, weigh + pack, secure salvage cage (raid target), back rooms (dust filter plant, assay lab, belt + spares store, line control + welfare). 9 checks, all pass. Awaiting owner approval.
- **Storage floor (13) main view (2026-12-11).** Layout v1 approved (assay corridor snapped to the whole-tile gate 56-60 m; checks still all pass). `tools/art/g13_floor_storage.gd`: skip handler brings a full muck skip off the main lift and tips it into the grizzly hopper (red lamp while tipping), apron feeder, scalping screen, jaw crusher (flywheel), cone crusher, three-deck sizing screen with dust hoods and ducts, overband magnet lifting steel to the FE bin, eddy-current drum throwing non-ferrous into the NF bin, glass picking cabin with three pickers and the valuables bin, transfer tower, two overhead conveyors at 5 m over the aisle (to the bunker shuttle head that visits the three bays, and to the channel baler whose ram strokes and pushes out a bale), secure salvage cage (vault door, ingot pallets, camera, guard), high-bay store (5 levels, two stacker cranes retrieving half a loop apart), out-feed conveyor, forklift out-feed -> stretch wrapper -> main lift, weigh + pack, four back rooms through their doors. `tools/art/g13_storage_audit.gd` (same method; skip handler and forklift footprints from their dimensions): fixed the cone crusher into the sizing screen (screen moved east), the operator booth into the hopper, the flywheel drawn as a cylinder inside the jaw (now a disc on its side), the belt through the eddy-current drum (split), the bunker shuttle head into its post, the baler ram into its hopper, rock lumps entering machine faces (now hidden at belt ends), the opaque picking-cabin roof (now glass); 0 problems; self-test catches a pallet left in the aisle and a person in the jaw crusher. Seam 1193 vs step max 5505.
- **Vehicle workshop states (2026-12-11).** `STATE` in g13_floor_workshop.gd; views workshop_emergency, workshop_shutdown, workshop_rooms_emergency, workshop_rooms_shutdown. Emergency (fire alarm): strobes, the hall at a marked muster point in the drive aisle with the warden counting, everything stopped where it stood, CO2 flood in the test cell with the fire team at its door, back shops emptied, foam deluge over the POL tanks. Shutdown (end of shift): crane bridges parked at the runway ends and locked out, wash gantry / test bed / POL pumps / compressors tagged, weld gas closed, AMR on charge, a ride-on floor scrubber working the aisle, the crew lead's checklist round (routed round the track shop), batteries left charging with the hydrogen fan on. Workshop audit over all six view-states: 0 problems (the scrubber body was first drawn through its own skirt). Seams: emergency 3227/3496, shutdown 732/1905, rooms emergency 4996/5237, rooms shutdown 800/1949 (seam / step max). The self-test person labels in the workshop and storage audits now end in ":person" (a planted person was otherwise treated as an object stored inside the machine).
- **Storage detail pass (2026-12-11).** Hydraulic rock breaker on the grizzly (parked, swings in after each tip and breaks the oversize block .40-.56, dust at the hammer), dust-suppression spray bar misting while a skip tips; tramp-metal detector on the apron feeder (flags once a loop); pull-cord e-stops with switch boxes on every belt run; belt scale with a live display; inspection platform with stair at the sizing screen and a fitter greasing; line supervisor walking the crusher frontage; overband magnet now discharges into a chute; picking-cabin chutes into three sorted bins, roof air-conditioning unit; valuables bin moved to the cabin's south side; cross-belt sampler cutting four times a loop, sample courier to the assay lab hatch and back with an empty bucket; valuables runner from the line to the vault door (lamp green while open); skid-steer loader digging bunker bay 2 and dumping into the outbound skip; pedestrian barrier rails (open at the crossings), crossing pole with convex mirror and traffic light, extinguishers; empty-pallet stack, strapping machine and a second packer. Storage audit extended to all of it (+ the loader's footprint): fixed the courier's bucket clipping the FE bin, the courier crossing the separator's throw and the magnet's steel flying across the walkway; 0 problems; self-test still catches its planted faults. Seam 1356 vs step max 6227.

## Storage - back rooms laid open + emergency / shutdown states (2026-12-11)
- New views: `floor_storage_rooms` (dust filter plant, assay lab, belt + spares store, line control + welfare laid open in
  plan position; north cut 8.5-18.5 x -7..-1, west cut -8.5..-1 x 0..12.5, padded 2 tiles on the open side) and the
  emergency / shutdown variants of both storage views (`STATE` in `tools/art/g13_floor_storage.gd`).
- Emergency = belt fire in the picking cabin: the line stops where it stood (machines held at `PH_STOP`), deluge and
  smoke over the picking belt, 13 crew mustered in the drive aisle, the supervisor (warden's vest) counts, two-man fire
  team with the trolley, the vault guard holds his post, strobes. Back rooms: dust fan stopped, explosion isolation
  shut, rooms evacuated, the control room stays manned as the fire control point.
- Shutdown: belts run empty, stacker cranes home, skip handler + forklift parked in the aisle, lockout tags on the
  feeder, both crushers, baler, both cranes, the dust fan and the splicing press; floor scrubber, checklist round, amber
  beacons. The filter's last cleaning pulses run; the control room logs the stop.
- Hall crew drawn through `crew()` (only at their posts while running); the run view is unchanged (seam 1356, same as
  before the refactor).
- Overlap audit (`tools/art/g13_storage_audit.gd`, all six view-states, 192 samples each): 0 problems, 19.7M pairs.
  Self-test catches all four planted faults (pallet in the aisle, person in the jaw crusher, person in the baghouse,
  crate in the shutdown scrubber lane).
- Loop seams (seam / median / max changed pixels): storage 1356/3303/6227, emergency 2395/2293/2509, shutdown
  209/1019/1918, rooms 1556/3413/6344, rooms emergency 3490/3563/3698, rooms shutdown 238/1019/1939 - all seam <= max.

## Security + command (bunker floor 1) - main view (2026-12-12)
- Layout v1 approved by the owner 2026-12-11 (`docs/g13/security/layout_security_v1.json`,
  `tools/art/g13_security_wireframe.py`: 10 checks pass; 3 planted faults caught). Corridor gates snapped to whole
  tiles: CBRN [14, 15], cable vault [18, 19] (layout 70-74 m), guard rest [2, 3], aid post [10, 11].
- `tools/art/g13_floor_security.gd`, 32-frame loop: entrance court (kill zone paint, walkways, stop line), guard
  posts 1 and 2 (sangars: walls with a firing slit, corner posts, camouflage net; each guard sweeps his arc), guard
  post 3 (overwatch tower, searchlight pool sweeping the court), guard post 4 (gatehouse: console, pass window,
  blast-door lamps, duress button), scan line (x-ray, metal-detector arch, full-height exit turnstile, screener and
  search guard), the two-door blast lock (interlocked: never both open; lamps per door, interlock panel), security
  wall, command post (operating-picture wall with tracks, three tiers of consoles, watch officer's dais, glass
  briefing room, duty officer's walk), comms + servers, security control (CCTV wall, interlock repeaters), armory,
  ready room (QRF), door peeks to the four back rooms.
- The loop: one person comes in from the lift while one goes out; they pass inside the lock; at the end each stands
  where the other began (same kit and facing), so the loop is seamless. Door timing: inner .20-.38, outer .38-.58,
  inner .58-.78.
- Readability: no roof slabs on the sangars, tower or gatehouse (roof-off view); the lock's south wall and door
  pockets cut at 1.1 m with hazard hatch; the security wall 3 m.
- Overlap audit `tools/art/g13_security_audit.gd`: 0 problems (1.7M pairs, 192 samples). Fixed: two console risers
  overlapping, the dais steps stacked inside each other. Self-test catches a crate on the inbound walkway and a person
  inside a server rack.
- Seam 995 vs step median 2880, max 5988.
- Not yet: the back rooms laid open, emergency (raid / lockdown) and shutdown states.

## Security + command - layout v2 proposal (2026-12-12)
- Owner: "research -- security floor needs much more detail and realism and functionality and more cohesive layout".
  Research and sources: `docs/g13/security/RESEARCH_v2.md`. Layout: `tools/art/g13_security_wireframe_v2.py` ->
  `docs/g13/security/layout_security_v2.json`, `security_wireframe_v2.png`; 13 checks pass; planted faults (a room in the
  central-tube rock, a missing lock wall, a crate on the raid entry) are caught.
- v1 errors found: the lift door is east (game `LIFT_LANDING`), not south; raiders come off that landing; the stairs
  open east; v1's two west back rooms sat in the central launch tube's rock. The approved v1 main view
  (`floor_security`) is therefore superseded once v2 is approved; it stays committed as the record.

## Maglev: every final art piece packaged as the binding reference (2026-12-12)
- Owner: "make sure every final art piece/animation/etc for maglev system is provided in full in addition to g13 - so
  when we build g13 - it uses our art as exactly what i want to see in game".
- `docs/g13/maglev/art/` (59 MB, 36 files) via `tools/art/g13_maglev_art_package.py`: 4 car / train sheets; 14 clips as
  captioned GIF + lossless WebP of every frame (10 final, 4 superseded by v7.1, Inferred); the four floor views, all 48
  frames each at full size, lossless WebP; `MANIFEST.json` with source, command, size, frame count, file sha256 and a
  per-frame pixel sha256. The packer decodes every WebP and checks each frame against its source PNG.
- Renders are the approved art: the only drawing-code change since the last maglev render commit (06d94204) is the
  overlap recorder in the floor kit; a throat frame drawn with the 06d94204 kit is pixel-identical to today's.
- Lossless WebP notes: the colour under fully transparent pixels is not kept (invisible), and a run of identical frames
  is stored as one longer frame; the checks and hashes allow for both.
- The heavy view was drawn with the owner's local Anvil and Juggernaut model files (not in the repo; scope decision 41).
- Rule (G13_SCOPE LOG-05, MAGLEV.md section 10): the game's maglev art must match the final items; a difference needs
  the owner's approval.

## Security + command - main view redrawn to layout v2 (2026-12-12)
- Owner approved layout v2 ("yes"). `tools/art/g13_floor_security.gd` rewritten to `layout_security_v2.json`: all 24
  drawn rooms and the court match the JSON rectangles exactly (metres / 4, checked by script). Back rooms (CBRN plant,
  escape shaft) are shown only as peeks through their approved tile gates [13, 14] and [16, 17].
- Loop (32 frames): a new APC rolls off the lift over the apron's drive-over under-vehicle scanner and arch, into the
  sally port; outer gate shut, two inspectors with mirrors; inner gate: the old APC reverses out of bay A1, the new one
  parks; the old one reverses into the lift. Gates never both open. Crew in and out through screening (badge gates,
  x-ray, arch, search booth, exit turnstile), the dog-leg blast tunnel, the two-door lock (one door always shut; they
  pass inside) and the vestibule. Four manned posts, searchlight sweep, guard mount inspection, armory issue window,
  CSC, decon attendant, aid post, comms, command post with operating picture and duty officer.
- Figure facing corrected: k 0 = east, 2 = south, 4 = west, 6 = north (v1 assumed k 0 = north for standing figures).
- Overlap audit `tools/art/g13_security_audit.gd` (now with vehicle boxes; a vehicle in the main lift is allowed):
  0 problems (2.95M pairs, 192 samples). Fixed on the way: wall ends crossing at corners (segments now stop half a wall
  short), duplicate shared walls, lock door slabs against their own lower jambs (doors now run in slots), the outbound
  APC's turn clipping the scan arch. Self-test catches a crate in the vehicle lane and a person in a server rack.
- Seam 7000 vs step median 8261, max 11269.
- v1 render files renamed `floor_security_v1_*` (kept as the record). New GIFs: loop, entrance, sallyport, inner, command.
- Not yet: back rooms laid open; emergency (raid / lockdown) and shutdown states.

## Security + command - back rooms, emergency (raid lockdown) and shutdown (2026-12-14)
- Six views now: floor_security, floor_security_rooms, and each in emergency and shutdown
  (`tools/art/g13_floor_security{,_rooms}{,_emergency,_shutdown}.gd`). The run view is pixel-identical to commit dff9ee8c.
- Back rooms (`g13_floor_security_rooms.gd`) at the layout v2 rectangles exactly (script check): CBRN filter plant
  (intake blast valve, pre-filter, 3 gas filter units, bypass damper, duty + standby fans, overpressure panel) and escape
  shaft + cable vault (caged-ladder shaft behind an armoured door, gland plate, 3 cable tray tiers, switchboard, gas
  bottles). Corridors drawn at the whole-tile gates [13, 14] / [16, 17] (layout: 12.5-13.5 / 16.5-17.5 tiles) because the
  renderer's wall gates are whole tiles. The cut runs x 44-82 m: clear of the Basilisk ramp (to 44 m) and the Seraph tube
  (from 82 m). The rock east of the cut stands at wall height and hides the escape room's east end, so the shaft sits at
  the room's west end by its door and the vault's contents stay west of x 18.6 tiles.
- Emergency (raid lockdown): gates and lock doors shut (gatehouse LOCKDOWN lamp, lock interlock both red), strobes,
  sirens flash; every post aims on the lift door / raid entry, searchlight held on the landing; screening closed, its two
  guards cover the doors; QRF stacked at its APC, an ammunition runner from the armory window; inner line (2 guards) in
  spine A on the vestibule door; 2 crew masked in the vestibule; relief on guard mount faces the door; decon made ready;
  CSC lift/court feeds flagged red; command post full and busy, the raid flagged on the picture. Back rooms: CBRN plant
  in filtered mode (bypass shut, both fans), the escape door unlocked and held by a guard.
- Shutdown (night watch / maintenance): APCs parked, gates locked out and tagged, lock doors shut; P1, tower and one
  gatehouse guard only (P2 and screening empty); outer lock door's ram isolated and tagged with a fitter and service
  cart; amber beacons; the night sergeant's round (spine A - link - spine B and back); CSC 1 operator, command post 2
  consoles + the watch officer. Back rooms: duty fan runs, standby fan locked out, filter unit 3's cartridge out on a
  trolley; switchboard isolated and tagged, a jointer splicing on the tray.
- New figure poses `aim` and `aim_c` in g7_cn_fig.gd (added names only; no existing art changes).
- Audit (`g13_security_audit.gd`, 6 views x 192 samples): 0 problems (14.7M pairs); state rules (lockdown + shutdown:
  no gate or lock door opens, no vehicle moves): 0 breaks. Self-test catches all 5 planted faults across 4 views.
  Fixed on the way: shutdown tag in the tunnel wall, filter trolley on the duty fan, escape room hidden by the rock.
- Seams (seam / median / max): rooms 7083/8423/11458, emergency 4018/3707/4209, rooms emergency 4746/4104/4937,
  shutdown 2265/3169/4209, rooms shutdown 2835/3704/4779 - all OK.
