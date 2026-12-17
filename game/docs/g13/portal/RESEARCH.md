# LOG-01a-R: tunnel portal - research and contact sheet

**Status:** APPROVED by the owner, 2026-12-14, with the default answer to each open question in section 3. LOG-01a (the
full sheet, sprites and the wing template in the game) can start with slice 1. No game code was changed.

**What the plan asks** (`G13_SCOPE.md`, slice 1): "Web references, working mechanism, sized to the MB-10 Leviathan and
the vehicles it serves. Owner approves the contact sheet." The portal is a dig-zone wing template where a link meets a
floor; it fits the 6-tile zone (decision 4) and costs about a quarter of its credit cost in timber (rule 5).

**Contact sheet** (`g13/contact/floors/`): `floor_portal_sheet.png` (launch) and `floor_portal_service_sheet.png`
(in service), each with its full loop and a loop of the portal wing (`floor_portal*_loop.gif`, `*_wing_loop.gif`).
Drawn by `tools/art/g13_floor_portal.gd` and `g13_floor_portal_service.gd` with the game's own models at true scale:
the MB-10 Leviathan (`tools/art/g12_borer_models.gd` `mb10`) and the APC (`a_cg_apc`).

## 1. How the real thing works (sources in section 6)

- **Starting a tunnel boring machine.** A machine is not started against open ground. In the launch shaft it sits on a
  shield cradle that holds it on the tunnel line and level, and a reaction frame with a thrust ring behind it takes the
  machine's thrust until the tunnel's own lining can (Herrenknecht). The first rings are temporary; once the initial
  drive is done the reaction frame, cradle and temporary rings are taken out and the main drive starts (the typical
  work sequence on Hong Kong drives).
- **The tunnel eye.** The shaft wall has an opening, the eye, fitted with a seal ring: rings of rubber that close round
  the shield as it enters, so ground and water cannot get in round it (Silvertown Tunnel, where the seal can was lifted
  in as one piece; a US drive where the eye seal and frame were pre-fitted to the machine).
- **Blast doors.** Cheyenne Mountain's entrance tunnel has pairs of steel blast doors about 25 tons and around a metre
  thick, set in very thick concrete walls; hydraulics close them in roughly 20 to 45 seconds, and guards can close them
  by hand if the hydraulics fail. They are hinged toward the outside so that a blast wave slams them shut. Sensors at
  the portals detect an overpressure wave and close the air valves.
- **Road tunnel portals.** The entrance carries reinforced lighting that steps down into the tunnel so drivers' eyes can
  adapt (PIARC). Jet fans hung in the crown move the air along the tunnel. Lane control signals over each lane and a
  closure system (traffic signals and boom barriers, run from the control centre) open and shut the tunnel; tunnels
  lower than their approach road have an over-height detector and warning before the portal.

## 2. The proposal: the link portal wing

Tiles are 4 m. The portal sits in the north dig zone (it can also go in the west zone, turned).

| Part | Where (tiles) | Size | Why |
|---|---|---|---|
| Approach apron | hall side, x 7.6-11.4, y 0-2.6 | 15 x 10 m | stop line, closure booms, two lanes |
| Approach gantry | y 3.0, posts x 7.4 / 11.6 | beam at 9.6-10 m | lane signals (green arrow / red X) and the over-height detector at 9.6 m: the Leviathan is 8.7 m tall, the tallest thing the portal must pass |
| Door through the hall wall | x 8-11 | 3 tiles = 12 m | the Leviathan is 8 m wide (2 tiles), so the existing 2-tile wing vehicle door (`understrike_works11.gd:36`) leaves no clearance |
| Blast bulkhead | y -1.0 .. -1.6 | 2.4 m concrete | two 6 m x 10 m blast-door leaves, hinged on the link side so a blast from the link shuts them; overpressure sensor and door control by the west hinge |
| Chamber | x 7-12, y -1.6 .. -6 | 20 x 17.6 m | holds the whole Leviathan (about 15 m with its gantry) on its launch rails; control booth on the west wall |
| Eye | the face at y -6, centre x 9.5 | opening r 5.6 m, centre 3.5 m above the floor (flat invert, floor chord 8.74 m), brush-seal band, headwall ring r 7 m | the Leviathan's cutter is r 4.1 m, centred 4.6 m above its crawlers; its crawler corners are 4.06 m across at the floor |

The footprint is 5 x 6 tiles, inside the 6-tile reach and the north zone's x limit (`NORTH_MAX_X` 13).

**Two states on the sheet:**
- **Launch.** The Leviathan on two launch guide rails (they hold line and level), a reaction frame behind its shield,
  cutter turning in the seal ring. A muck belt runs from its gantry out through the door to a skip in the hall; a
  ventilation fan in the hall blows air down a duct to the face; the first lining segments are stacked for the MB-12
  Atlas. Two crew in the booth, one walking the machine. Booms down: the link is closed.
- **In service.** Rails and frame gone; two lanes (the Leviathan's job is "tunnel wide enough for two columns to pass",
  `g12/MB_BORER_DESIGNS.md`); the lined bore with entrance lighting round the eye; two jet fans; booms up. One APC leaves
  into the link on the west lane while the east lane's signal is red; then an APC arrives on the east lane, loops round
  and parks where the first one stood (the loop is seamless).

**What a raid or a collapse would show** (not drawn yet; proposal for LOG-01a): the booms drop, both lane signals go
red, the blast doors close in a few seconds of game time, and the portal works as a sealed wall until they open.

## 3. Questions for the owner (answered 2026-12-14: every default accepted)

1. **Does the Leviathan fit the bore it cuts?** (found while sizing the eye). The approved model's cutter is
   r 4.1 m with its centre 4.6 m above the crawlers' ground (`g12_borer_models.gd`, `mb10`); the crawler corners stand 4.06 m
   either side of the axis at the floor. The first ring (r 4.2 m) held the cutter but not the crawlers; answered (a) then.
   **Now (owner's decision 2026-12-16, "yes bigger ring"; the picture is not yet seen by the owner):** the opening is r 5.6 m
   (`EYE_R`) with its centre 3.5 m up (`EYE_Z`) and the floor running level into it, so the whole machine passes: the cutter
   is 0.4 m clear of the ring, the crawler corner 0.32 m, the cradle and cabin more than 1 m. The same ring serves every link
   state. The approved link-gallery cutaway (lined bore r 4.5 m) is a different, smaller drawing and was not changed.
2. **Door width.** The portal needs a 3-tile door; every existing wing has a 2-tile one. Accept a 3-tile door for this
   template? **Answered: yes.**
3. **Maglev trough.** The maglev link (LOG-05b) shares the Leviathan gallery with a trough lane on the far side. This
   sheet shows road lanes only; the trough would enter through the same eye. Draw it in LOG-01a or leave it to LOG-05b?
   **Answered: LOG-05b.**
4. **Numbers.** Cost (and its timber quarter), build time, hit points and blast-door closing time are not set. They
   are PROVISIONAL until LOG-01a.

## 4. What this does not do

No sim code, data or sprites (those are LOG-01a, after approval). No raid state on the sheet. The link itself is not
drawn beyond the eye: vehicles are cut where they pass the eye's face.

## 5. Checks

- Both loops render with 0 errors and loop seamlessly (seam within the normal frame step: launch 995 against a
  median of 1001, service 23 against 4652).
- No overlap audit was run on this sheet: it is a contact sheet for approval, not final art. LOG-01a's final art gets
  the same audit as the floors.

## 6. Sources

| Topic | Source |
|---|---|
| Shield cradle and reaction frame with thrust ring at a TBM launch | Herrenknecht, Launching & Receiving Systems: https://herrenknecht.com/en/products/productdetail/launching-receiving-systems |
| Launch work sequence: reaction frame, cradle and temporary rings removed after the initial drive | TBM notes (Hong Kong C902): https://www.scribd.com/document/591047882/TBM |
| Eye seal ("seal can") with rows of rubber round the shield | Tunnels and Tunnelling, Silvertown Tunnel launch: https://tunnelsandtunnelling.com/?p=9961 |
| Eye seal and frame pre-fitted to a 7.91 m EPB machine | Taylor & Francis: https://www.taylorfrancis.com/chapters/oa-edit/10.1201/9781042001064-552/innovative-method-lifting-launching-7-91-epb-tbm-pre-assembled-eye-seal-frame-brandoni-brinkerhoff-della-casa-riba |
| Short-mode launch inside a shaft | Lee Tunnel TBM launch: https://waterprojectsonline.com/wp-content/uploads/case_studies/2013/Lee-Tunnel-TBM-Launch-2013.pdf |
| Cheyenne Mountain blast doors (about 25 t, hydraulic, 20-45 s, hinged outward) | Airman Magazine: https://airmanmagazine.af.mil/ImageGallery/igphoto/2002827867 ; Smithsonian: https://www.smithsonianmag.com/military-aviation/06_sep2018-norad-at-1-180969908/ ; Pinetree Line archive (portal overpressure sensors): https://candemuseum.org/sites/default/files/archives/Pinetreeline/misc/other/misc6na.html |
| Entrance lighting zones | PIARC Road Tunnels Manual: https://tunnelsmanual.piarc.org/print/book/export/html/2209 |
| Jet fan longitudinal ventilation | NYSDOT Kensington Expressway: https://kensingtonexpressway.dot.ny.gov/Content/files/PublicHearing/26 Tunnel Ventilation with Jet Fans.pdf |
| Lane signals, closure devices, height limits at portals | PIARC: https://tunnelsmanual.piarc.org/en/print/book/export/html/2210 ; SA DIT closure systems: https://dit.sa.gov.au/__data/assets/pdf_file/0008/1423187/TUN-ITS-DC2-TUNNEL-CLOSURE-SYSTEMS.pdf ; over-height detection: https://dit.sa.gov.au/__data/assets/pdf_file/0009/1423188/TUN-ITS-DC3-OVER-HEIGHT-VEHICLE-DETECTION-AND-ENFORCEMENT-SYSTEM.pdf |


## Sprites: collapse and dig stages
Photos opened by the artists (reference files stay in RUN/tmp/art2/ref and RUN/tmp/ad2/ref; nothing is copied into docs or assets):
- https://commons.wikimedia.org/wiki/File:2023_Uttarakhand_tunnel_collapse.jpg : spoil heap and broken lining at a tunnel mouth; gave the mixed block sizes and the grey-brown fines tone.
- https://commons.wikimedia.org/wiki/File:Minor_rockfall_on_Angeles_Crest_Highway_2014-11-05.jpg : angular rock at the angle of repose with a fines skirt; gave the cone plus loose blocks and chips.
- https://commons.wikimedia.org/wiki/File:Visitors_scramble_up_a_rubble_pile_left_by_a_collapsed_portion_of_the_ceiling_--_or_%22skylight%22_--_in_Indian_Tunnel._(f2ee1b30-155d-4519-3ede-2d7cb1d5ce53).jpg : ceiling-fall pile, large slabs at the toe; gave the big blocks at the toe.
- https://commons.wikimedia.org/wiki/File:Queensbury_tunnel_air_shaft_collapse_-_geograph.org.uk_-_1050898.jpg : fall under a shaft; gave the heap shape.
- https://commons.wikimedia.org/wiki/File:Tunnel_entrance_excavation_(51554363793).jpg : raw rock face, spoil floor, mesh, shotcrete arch, bolt plates; gave `build_dig` and the mesh and bolts.
- https://commons.wikimedia.org/wiki/File:Shotcrete_gun.jpg and https://commons.wikimedia.org/wiki/File:Fibre_reinforced_shotcrete.jpg : sprayed concrete texture, hose, gravel floor; gave `build_shell`.
Rubble has no lining pieces because only unlined links collapse (owner ruling). art3 did not open new photos in this pass (0 of 4 web downloads used).

### Pass 3 (art4, 2026-12-15): dig face
- https://commons.wikimedia.org/wiki/File:Tunnel_entrance_excavation_(51554363793).jpg (opened again, local copy RUN/tmp/art2/ref/tunnel_entrance_excav.jpg):
  the freshly blasted face breaks into tall irregular plates and slabs along joints, tilted a little each, orange-brown stained and grey,
  dark recesses between them, no courses; the shotcrete around it is grainy grey with bolt plates. Gave the new `build_dig` face and the
  `build_shell` shotcrete texture.
- A second dig-face photo was NOT obtained: three Commons search calls returned nothing (one with the error "too busy"), two category listings were
  empty and a last search returned only scanned PDFs (6 web requests, the brief's limit; no image downloaded). RUN/tmp/ad2/ref/angeles_rockfall.jpg was
  opened and is not a tunnel face (unused).


### Pass 4 (art5, 2026-12-15): what the photos show at the pixel level
Opened as images (montage RUN/tmp/art5/ref_montage.jpg; files stay in RUN/tmp):
- https://commons.wikimedia.org/wiki/File:Talus_from_bluff_of_Baraboo_Quartzite_(upper_Paleoproterozoic,_~1.7_Ga;_Tumbled_Rocks_Trail,_Devil%27s_Lake_State_Park,_Wisconsin,_USA)_2_(18629324149).jpg
  (new, RUN/tmp/art5/ref/talus.jpg): angular blocks of every size packed together; each block shows a lit top facet and a darker side facet split by a
  sharp ridge, and the gaps between blocks are near black. No smooth surface anywhere. Gave the `rock` material: Voronoi stones with a lit and a
  shaded facet and dark gaps, boulder patches among smaller stones, and the lumpy outline (big slabs at the toe).
- Indian Tunnel rubble pile (URL above, RUN/tmp/art2/ref/indian_tunnel.jpg, opened again): the whole pile, near slope included, is broken blocks lit
  on their tops with black gaps, not a smooth cone with debris on it. Gave "the near half is rock too".
- Tunnel entrance excavation (URL above, RUN/tmp/art2/ref/tunnel_entrance_excav.jpg, opened again): the cut rock wall left of the portal is big flat
  fracture planes sheared along one joint direction with straight vertical streaks down it (the drilled perimeter), only a few open joints; the
  shotcrete round the arch is one continuous grainy grey with bolt plates; the floor is brown gravel and spoil. Gave the `face` material (big sheared
  planes, few open joints), the half-barrel grooves and the gravel floor.
- Fibre reinforced shotcrete (URL above, RUN/tmp/art2/ref/shotcrete_fibre.jpg, opened again): a drilled hole in sprayed concrete, a dark round mouth
  with a lighter worn lip, the concrete round it mottled light and dark with no separate spots. Gave the `crete` material (continuous lumpy relief,
  cloudy passes, rare air voids) and the drill-hole mark (dark 2 px mouth, lit lip).
- A photo of half-barrel casts close up was NOT obtained: the Commons search API returned errors or only scanned PDFs (6 web calls; no image).
  The groove spacing (0.8-1.1 m) is from general drill-and-blast practice for perimeter holes and is NOT VERIFIED against a source.

## Axial ventilation fan, B-043 (fx15, 2026-12-16)
Three real photographs, opened and looked at (files kept in `.plan/g13/run/tmp/fx15/ref/`, not copied here):
1. https://commons.wikimedia.org/wiki/File:Joy_Axial_Variable_Pitch_Fan.JPG (960 px thumb): a mine axial fan on a concrete plinth. Taken: the big rolled bellmouth lip round the inlet, a hub about half the casing diameter, many broad blades, the motor terminal box on the casing, a cylindrical casing with a flanged end.
2. https://commons.wikimedia.org/wiki/File:Axialventilator.jpg: an industrial axial fan. Taken: the bolted flange ring round the casing, the domed hub, the blades leaning in a swept shape, a short casing.
3. https://commons.wikimedia.org/wiki/File:Axial_ventilation_fan.jpg: a small fan seen straight on. Taken: the blades read as swept shapes round a hub with a dark housing behind them, which is what turning reads as at small size.
Used in the sprite: round casing 2.2 m across on a skid and two saddles, a flanged discharge into a plenum and a round yellow duct of 1.6 m, a bellmouth, a hub 1 m across, 8 swept blades (8 phases of 45 degrees, 48/s), a terminal box. Not taken: the variable-pitch hub linkage (too fine for 8 px blades).

## Bore behind the opening, B-048 (fx15)
Construction, not photographs: the drawing follows the game's parallel projection (depth along the tunnel axis shifts a point up and right in n, up and left in w; nothing shrinks). Light falls off with the same cubic over 1.6 tiles the view uses for a vehicle, so a vehicle and the floor under it darken together. Lining: Atlas rings 1.5 m long, 7 segments staggered by half a segment. Reference photographs for the lining and the launch headwall are in the earlier sections of this file.
