# Owner review list

Art and playtests waiting for the owner. Nothing here is approved by the owner.

| Slice | Item | Status | Image / how to check | How to swap |
|---|---|---|---|---|
| 2 | LOG-01d-R: tunnel freight carrier (Dray), contact sheet | ART DIRECTOR PASS - OWNER REVIEW PENDING (4th submission, 2026-12-15) | game/docs/g13/carrier/carrier_sheet.png and carrier_loading_loop.gif | Change tools/art/g13_carrier_model.gd, then run tools/art/g13_carrier_sheet.gd and docs/g13/carrier/compose_sheet.py. No game sprites exist yet. |
| 1 | LOG-01a-R: link portal (dig, shell, fit, launch, service, blocked, collapsed) | OLD RING: passed 2026-12-15. ENLARGED RING (owner ordered 2026-12-16): art director REJECTED 2026-12-16, being reworked, not ready for the owner | game/docs/g13/portal/shots/*.png (real game pictures; north view). West view seen only as separate sprites. | Change tools/art/g13_portal_sprites.gd and rerun it, or replace the PNGs in assets/art/g13_portal/props with the same names, sizes and pivots (manifest.json). |
| 1 | LOG-01a: blocked-state beacon on the door (B-074) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad15, 2026-12-17) | game/docs/g13/portal/shots/blocked.png, blocked_unlit.png, collapsed.png | MOUNT / mount_shift in presentation/view/portal_view13.gd |
| 1 | Bunker view: hi-def Leviathan and Atlas drawn solid (B-077), leaf sort and eye facing (B-078, B-079) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad15, 2026-12-17) | .plan/g13/run/evidence/s1/fx36-boring.png, fx35-atlas.png | floor_frame in presentation/view/under_floor_view.gd |
| 1 | Bunker view lighting (B-086, also fixes a G12 fault): hall light pools now light the floor under units, not the units; props standing in a pool lose ~+14 brightness | ART DIRECTOR REVIEW PENDING | .plan/g13/run/evidence/s1/fx43-lights.png (before / after / changed pixels) | _floor_layer and _glows.show_behind_parent in presentation/view/under_floor_view.gd |
| 1 | LOG-01a: service loop (IFV out and in through the door, single file on the door axis) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad16, 2026-12-17) | game/docs/g13/contact/floors/floor_portal_service_loop.gif | DEPART_PATH / ARRIVE_PATH in tools/art/g13_floor_portal.gd |
| 1 | Owner note (ad16): with single-file traffic (A28) the vehicles drive on the painted centre lines in the passage and bore; keep, or repaint as edge lines with arrows? | OWNER CALL | game/docs/g13/contact/floors/floor_portal_service_loop.gif frames 6, 8, 15 | lane paint in the portal floor art |
| 1 | Owner note (ad16): the "LIFT · at surface" screen label covers most of a vehicle standing at the lift | OWNER CALL | .plan/g13/run/tmp/fx36/fx43west/ enter 000-007 | label offset in under_floor_view.gd |
| 1 | LOG-01a: service wing loop (IFV whole, crop 570 high) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad17, 2026-12-17) | game/docs/g13/contact/floors/floor_portal_service_wing_loop.gif | wing crop in docs/g13/portal/SPRITES.md |
| 1 | LOG-01a: service contact sheet (HOW IT RUNS panels, ONE LANE THROUGH THE MOUTH) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad17, 2026-12-17) | game/docs/g13/contact/floors/floor_portal_service_sheet.png | s.strip in tools/art/g13_floor_portal_service.gd |
| 1 | Lighting look (props in light pools keep their shading; B-086) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad16 sheet scale, ad17 zoomed; props only) | .plan/g13/run/evidence/s1/fx43-lights.png | _glows layer order in under_floor_view.gd |
| 1 | Owner note (fx47, B-096): bunker vehicles now hold their drawn facing through short side steps and start a real turn a moment late (up to 0.86 s for a Leviathan, 0.43 s for a one-bay vehicle); applies in G12 matches too (view only, no save or replay change) | OWNER CALL | .plan/g13/run/evidence/s1/fx47-boring.png | FACE_HOLD_ROWS in under_floor_view.gd |
| 1 | LOG-01a: boring film after the B-096 fix (no side-view pop) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad18, 2026-12-17) | .plan/g13/run/evidence/s1/fx47-boring.png | facing rule in under_floor_view.gd |
| 1 | LOG-01a: boring film after the B-102 fix (no side-view pop, faces the eye in all 24 frames) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad19, 2026-12-17) | .plan/g13/run/evidence/s1/dbg2-boring.png | facing rule in motion not passed (B-110, B-111) |
| 1 | OWNER CALL (ad19): how a big bunker vehicle should start when its path is behind it. The sim drives at once, so the view either slides the hull round (now) or snaps it (G12). A turn on the spot before driving would need a sim change. The Leviathan now spins half a circle in about 0.55 s. | OWNER CALL | .plan/g13/run/tmp/ad19/sL_l4start.png | |
| 1 | OWNER CALL: realistic pivot before driving | Bunker vehicles start driving at full speed on the first tick in the direction of their path (G12 sim, understrike_floor11 _walk). The view can only turn the drawn hull fast; a real "turn on the spot, then drive" needs a sim change (G13-on only to keep the G12 hash). Not in G13 unless you ask. | reviews/s1/LOG-01a-art13.md F3 | — |
| 1 | OWNER CALL (ad20, taste; updates row 21's 0.55 s): a Leviathan ordered to a point behind it now whirls 180 degrees in 3 frames (0.15 s: rear quarter, the approved side view for one frame, front) while driving 0.2 tile; G12 flips it in one frame. Keep the quick whirl or ask for G12's flip? The sim-level pivot is the existing call. | OWNER CALL | .plan/g13/run/tmp/ad20/sL_l4start.png | under_floor_view.gd facing far rule |
| 1 | ART DIRECTOR PASS - OWNER REVIEW PENDING: .plan/g13/run/tmp/ad20/sD_l4a.png, sE_l4b.png, sMirror.png, sCorners.png (ad20 LOG-01a-art14: bunker vehicle facing at starts, redirects, corners, stops and return, c11f6cab) | REVIEW | .plan/g13/run/reviews/s1/LOG-01a-art14.md | |
| 1 | ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/tmp/ad20/bor15_0.png, bor15_1.png, bor15_2.png (Leviathan boring frames 0-23, c11f6cab); RUN/tmp/ad21/hall_sheet.png, RUN/tmp/ad21/trip_sheet.png (trip alert-line words, c11f6cab) - ad21 |

| 1 | ART DIRECTOR PASS - OWNER REVIEW PENDING: .plan/g13/run/evidence/s1/ad22-after1b-dep-ifv.png, evidence/s1/ad22-after1b-dep-atlas.png, evidence/s1/ad22-after2b-arr-ifv.png, evidence/s1/ad22-cut1-atlas-back.png, evidence/s1/ad22-d5a3-atlas-ring.png (ad22 LOG-01a-art15: trip vehicles turn with their floor path, B-118, 9bda4cec) |
| 2 | OWNER CALL (check flag): the MOTION12 check reads move12 on sheet row 1 only. On the Dray carrier's rows 1 and 5 the camera looks along the hull and the approved deck skirt hides every tyre, so nothing changes (0 px); the tyres turn on the other 6 rows (799-1011 px per step). The row order matches G12 (evidence/s2 art1c; tmp/s2-art1c/rows_cmp.png, row15_zoom.png). No trick added (an earlier beacon blink was removed). Options: let the check use any row where the wheels show, or change the approved skirt. Recommendation: let the check use a row where wheels show. Check 17 stays FAIL until you decide. UPDATE (ORCH, ad24): no owner call needed: MOTION12_CONTRACT.md:47 already requires the hull to ride its suspension through the move cycle; the carrier lacks that, which is the real defect. s2-art1d adds the bounce; the check is unchanged. | RESOLVED BY CONTRACT (no owner action) |
| s2 | Workshop full floor: baked stand-in vehicles in repair bays hidden in game so real vehicles show (A46) | ORCH CALL - OWNER REVIEW PENDING | .plan/g13/run/evidence/s2/wp11b-workshop-hall-four-vehicles.png |
| s2 | LOG-01d carrier sprites | ART DIRECTOR PASS - OWNER REVIEW PENDING | .plan/g13/run/evidence/s2/LOG-01d-carrier-contact.png |
| 31 | FLR-02-R Storage dig and fit-out stages (8 loops + sheet), forward-tipping skip | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad35, review 7, after muck chain round 3 and the B-209..B-211 follow-ups). Note: no real photo shows a fork-mounted skip tipping; the design rests on 4 photos of rotary-emptied vessels and 1 of a grizzly (tmp/s2-dbg13/RESEARCH.md) | docs/g13/stages/storage_stages_sheet.png |
| 31b | FLR-02-R Vehicle workshop dig and fit-out stages (4 loops + sheet + lessons) | ART DIRECTOR PASS - OWNER REVIEW PENDING (ad35, review 7) | docs/g13/stages/workshop_stages_sheet.png |
| s2 | Vehicle workshop Back Rooms layers re-split (bay vehicles separated), technical re-export of approved art (B-290) | OWNER REVIEW PENDING | before: .plan/g13/run/evidence/s2/revc22-shots/revc22-r-03-r-four-backrooms.png (painted Leviathan/Ironclad/Badger baked in); after: .plan/g13/run/evidence/s2/fx100-shots/fx100-rooms.png and fx100-mixrooms.png; old asset files kept in evidence/s2/fx100-before-assets/ |
| s2 | Workshop bays are borer-sized; small vehicles look small in them (B-291) | OWNER PENDING | .plan/g13/run/evidence/s2/fx100-shots/fx100-mixhall.png, fx100-mixrooms.png (Ironclad 158x108 px, IFV 60x46, APC 64x48, tank 68x50, local px) |

## Question for the owner (logged 2026-12-21, not blocking)
- **Vehicles moved out of the way (owner 2026-12-21: "keep it realistic"; ORCH reads that as keep as built: idle crews move aside, Hold stays put).** As built: a vehicle with no order standing on a lift landing or in a portal lane may be driven a few tiles aside so a lift rider or carrier can get through; it says why on its card. A vehicle on Hold is never moved. A vehicle you moved there earlier and that has since gone idle counts as "no order" and can be moved. Keep this, or should any vehicle you placed stay put until you move it (traffic then waits and says why)?

## Slice 3: life-support floors (2026-12-22)
| Item | State | Pictures (on g13-s3, game/docs/g13/life/) |
|---|---|---|
| Water treatment floor | ART DIRECTOR PASS - OWNER REVIEW PENDING | water/floor.png, water/states.png, water/cycle_*.gif |
| Medicine production floor | ART DIRECTOR PASS - OWNER REVIEW PENDING | medicine/floor.png, medicine/states.png, medicine/cycle_*.gif |
| Hydroponics bay | NOT YET PASSED: seeder loop (H5) being fixed; the rest is at the bar | hydro/floor.png, hydro/states.png, hydro/cycle_*.gif |
Reviews: reviews/s3/S3-life-art-review1.md to review3.md
- **Slice 3, residents (POP-02)**: assets/art/g13_life/residents, sheets docs/g13/life/residents/ (faces.png, contact_sheet.png, loops.gif). ORCH check passed on the second version; art director in use pending - OWNER REVIEW PENDING.
| s4 | LOG-03-R train: engine, armoured car, freight car, vehicle car, and what moves on them | ART DIRECTOR PASS (judged by ORCH 2026-12-25; wheel tone lowered after it as ORCH asked) - OWNER REVIEW PENDING | wt4/game/docs/g13/rail/sheet_train.png, sheet_train_moving.png | tools/art/g13_rail_model.gd, then docs/g13/rail/IMPORT.md "Making the pictures again" |
| s4 | LOG-04-R station wing and freight lift | ART DIRECTOR PASS (judged by ORCH 2026-12-25) - OWNER REVIEW PENDING. The lift row was redrawn AFTER that verdict (the deck rises from the station, it does not sink) and has not been judged again | wt4/game/docs/g13/rail/sheet_station.png | tools/art/g13_rail_rooms.gd, then IMPORT.md as above |
| s4 | LOG-05-R rail hub: hall, turnouts, signal cabin, maintenance yard, and what moves in it | ART DIRECTOR PASS (judged by ORCH 2026-12-25) - OWNER REVIEW PENDING | wt4/game/docs/g13/rail/sheet_hub.png, sheet_hub_moving.png | tools/art/g13_rail_rooms.gd and g13_rail_yard.gd, then IMPORT.md as above |
| s4 | Track strip: laying, laid, cut, relaid | ART DIRECTOR PASS (judged by ORCH 2026-12-25) - OWNER REVIEW PENDING | wt4/game/docs/g13/rail/sheet_track.png | tools/art/g13_rail_rooms.gd, then IMPORT.md as above |
| s4 | Tunnel gates (station and hub), freight lift shaft on the floors above, surface hatch | ART DIRECTOR PASS (judged by ORCH 2026-12-25) - OWNER REVIEW PENDING | wt4/game/docs/g13/rail/sheet_gates_shaft_hatch.png | tools/art/g13_rail_rooms.gd, then IMPORT.md as above |
| s4 | FLR-02-R part: the Security + command floor while it is built (digging the back rooms, fitting out) | ART DIRECTOR PASS (judged by ORCH 2026-12-25) - OWNER REVIEW PENDING | wt/game/.plan/g13/run/evidence/s4/view3/security_stages_sheet.png | tools/art/g13_floor_security_stage.gd, exported by g13_fullfloor_sprites.gd --stages --type=security |
| 8 | Surface strike group at night: Works, R&D Hangar, Drop Facility, four camera turns each | OWNER REVIEW PENDING (looked at by s8-mem1 only) | .plan/g13/run/evidence/s8/mem1/sheet_night_works.png, sheet_night_hangar.png, sheet_night_yard.png | night states in the building manifests; lamps in presentation/view/fac_atmo7.gd |
| 8 | Drone effects in play: interceptor, laser, 40 mm airburst, loitering munition, hard-kill charge, relay node | OWNER REVIEW PENDING (looked at by s8-mem1 only) | .plan/g13/run/evidence/s8/mem1/sheet_fx1.png, sheet_fx2.png | assets/art/g13_ugv/fx; presentation/view/ugv13_fx.gd |
| 8 | Juggernaut and its hangar at tier 3, by day, firing, at night, wreck | OWNER REVIEW PENDING (looked at by s8-mem1 only) | .plan/g13/run/evidence/s8/mem1/sheet_jug.png | assets/art/g13_juggernaut*; presentation/art/composite13.gd |
| 8 | Practice match of the strike group | OWNER REVIEW PENDING | PLAY_G13_S8.bat with game/docs/g13/SLICE8_PLAY.md | content13/strike/*.json (all numbers PROVISIONAL) |
| 8 | ANV-R1 drafts, NOT in the game: the Drop Facility being built (three stages, four camera turns) and the Service Gantry with Repair Mites repairing Anvil 2 (ten pictures) | ART DIRECTOR PASS - OWNER REVIEW PENDING (looked at by s8-fin1 only; no web photo research was done, the brief allowed none) | .plan/g13/run/evidence/s8/fin1/anv_r1_build.jpg, anv_r1_repair.jpg, full size in anv_r1/ | until decided the game shows the darkened empty yard while building, and the gantry repairs without moving |

## Slice 6 sheets (s6-art1, judged by ORCH 2026-12-25): ART DIRECTOR PASS - OWNER REVIEW PENDING
Folder tmp/s6-art1/out/docs/g13/ (goes into docs/g13/ with slice 6).
- discoveries/finds_chambers.png, finds_signs.png: PASS. Nine finds read apart at game size; marks have three stages.
- lab/geolab_sheet.png, geolab_states.png: PASS. Best room of the slice; all states clear.
- materials/refinery.png, splitter.png, cask.png: PASS. FIX AT IMPORT: the destroyed refinery needs broken machines (tanks down, dryer split), most still stand.
- spoil/ejector.png, spoil_works.png: PASS. FIX AT IMPORT: black gap at the top of the back corner (filled chamber; also small ones in finds and cave life).
- discoveries/cave_life.png: PASS. Bats are specks at game size, that is right for 38 cm; the card shows them.
- FIX AT IMPORT: cask step 1, give the black block a lighter edge so that it stands off the black plate.
- GIFs not watched by ORCH.

## Slice 5 surface art (s5-view1, judged by ORCH 2026-12-25): ART DIRECTOR PASS - OWNER REVIEW PENDING
- Iris portal (shut, opening, open, damaged), pop-up turrets, blast collar: wt/game/.plan/g13/run/evidence/s5/view1/look2.png, play/fight/11_ramp.png.
- Pad and lift: seen empty only; judged again when a landing is shown. Landing through the portal jumps: being fixed (s5-view2).
- Landing through the portal and on the pad: fixed (evidence/s5/view2/play/land/13_land_portal.png, 14_land_pad.png); full wing in the air: play/look/25_full_wing.png. PASS by ORCH 2026-12-25.

## Slice 6 signs of the finds (s6-forge1, judged by ORCH 2026-12-25): ART DIRECTOR PASS - OWNER REVIEW PENDING
- Four sign systems, whole and worn, on walls and on the card: wt3/game/docs/g13/discoveries/signs_glyphs.png.
- Seraph launch from the cradle portal: evidence/s5/view3/play/seraph/24_seraph_launch.png, PASS by ORCH 2026-12-25. Landing at the wounded (24_seraph_down.png): NOT passed, it lands on top of them; being fixed.
- Slice 6 game pictures: refinery in 7 states and the nine finds (evidence/s6/imp1/sheets/refinery_states.png, finds_chambers.png): PASS by ORCH 2026-12-25, owner review pending. Geology lab: one fault open (black strip behind the unbuilt bay).
- Slice 5: Seraph lands beside the wounded, litter teams (evidence/s5/view4/play/seraph_1080/24_seraph_down.png), Wyvern strafing by day (strafe_1080/22_strafe_near.png), ruins of portal and pad (ruins_1080b/28_ruin_pad.png): PASS by ORCH 2026-12-25, owner review pending.
- Slice 6: main lab floor running and its two building stages, cask carrier, ejector truck, quartz splitter with all headings, damage and wrecks (evidence/s6/imp2/sheets/lab_stage_dig.png, lab_stage_fit.png, machine_*_headings.png): PASS by ORCH 2026-12-25, owner review pending. Open: right back room cut at the picture edge.
- 2026-12-28 slice 5 air wing: 61 icons (evidence/s5/hud1/icons_contact.png) and screens (evidence/s5/hud1/shots_1280, shots_1920) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 6: main lab floor with back rooms and building stages, geology lab in all states, splitter, cask carrier, spoil ejector truck (evidence/s6/imp3) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 7: upgraded sprites on pads, at factory exits, in selection rings, and new team colour marks (evidence/s7/art0b2/fit sheet_pads, sheet_exit_dropship, sheet_rings; team_marks.png without the FPV drone) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 7: medevac hoist with cable and litter, VTOL rope drop with soldiers on the ropes, FPV drone team colour (tmp/s7-art0b3/h2.png, z_vtol.png, t_g7_a_fpv.png) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 7: aimed turrets of main battle tank and IFV; APC ramp, ambulance doors, command mast, loiter truck container, bridge layer (evidence/s7/art0c 01 to 03) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 7: carriers with drone panels, ramp, emitter and launcher; medevac doors; reloads; MLRS; breacher; purge bot; airlift drop; aerostat (evidence/s7/art0c 04 to 07, drone trails and crate edge being corrected) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 5: final air wing screens, map orders with keys, research cards of the 15 air projects (evidence/s5/hud2/shots_1920) - ART DIRECTOR PASS - OWNER REVIEW PENDING.
- 2026-12-28 slice 7: turning roof gun of the strike APC and tactical APC (evidence/s7/art0c 08, 09), icon sources (10) - ART DIRECTOR PASS - OWNER REVIEW PENDING.

## Slice 9: power grid between bunkers (2026-12-28), ART DIRECTOR PASS - OWNER REVIEW PENDING
- Pictures: `G13_Dev/wt9/game/docs/g13/grid/` (substation states, power line beside the tunnel, icons, six clips). Switch blades open when it trips or is switched off, fans run and arrows show the way while power is shared, cold vapour and a red lamp when it trips, crane and crew for the repair, a burnt-out wreck.
- To be seen by the owner: new gear (switches, copper bars, fans, nitrogen tank, arrow board, red lamp) stands inside the substation that is already in the approved terminal picture; no approved part was moved.
- Idle, sharing and taking differ at game size only by arrows and fans.

## Slice 7: working states in the game (2026-12-28), ART DIRECTOR PASS - OWNER REVIEW PENDING
- `evidence/s7/art0b4/win/` (doors, masts, work, turrets, fights in the running game) and `tmp/s7-art0b4/` v.png (ropes, hoist), m.png (rocket launchers, balloon truck), q.png (drones with thin exhaust streams), picture 11 (air drop).
- Open: a small old wreck piece lies on each new wreck.

## Slice 9: maglev terminal and its rooms at rest (2026-12-28)
ART DIRECTOR PASS - OWNER REVIEW PENDING. The moving pictures are the approved ones, 96 of 96 frames equal. New is only the empty terminal at rest (which machines stand where): `evidence/s9/art1/rest_1920x1080_whole.png`, `rest_maglev_rooms_full.png`.
- s6: ORCH art pass 2026-12-28: finds, machines, refinery, lab, strip, map signs (evidence/s6/view1/p1080): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s9: ORCH art pass 2026-12-28: heavy strip, tunnel throat, terminal with cars (evidence/s9/art2/heavy_*, throat_full, hall_guests): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s6: ORCH art pass 2026-12-28: dark empty lab, plates work point, ejector truck, cave, machines in links and beside racks (evidence/s6/view2/p1080): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s9: ORCH art pass 2026-12-28: heavy strip, throat with trains, tunnel link, nine clips, train cars (evidence/s9/art3): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s7: ORCH art pass 2026-12-28: upgraded units in play (evidence/s7/art0b5/win): wreck piles, pallet drop, launchers, turrets, doors, masts, touchdown, rings, mouse frame: ART DIRECTOR PASS - OWNER REVIEW PENDING; open: loose flame, medevac pad blue box, white arc at the airdrop
- s6: ORCH art pass 2026-12-28: six icons (evidence/s6/hud1/icons.png): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s6 screens (evidence/s6/hud2/p1080b, p720b): ART DIRECTOR PASS - OWNER REVIEW PENDING
- s7: ORCH art pass 2026-12-28: five vehicle kits (plates, slat cage, sensor mast, roof cage, nose armour; G13_Dev/wt7/game/docs/g13/packages/sheet_*.png): ART DIRECTOR PASS - OWNER REVIEW PENDING; bare steel is being made a little darker
- 2026-12-28 slice 5: practice match PLAY_G13_S5.bat with game/docs/g13/SLICE5_PLAY.md - OWNER PENDING (nobody has played it). Small open point: opening some screens can cost one slow frame (up to 81 ms).
- 2026-12-28 slice 9 rule set by the orchestrator, OWNER may change it: a power line between bunkers stays cold as long as one of its two ends pays for the cooling (the design document said it trips when either end fails; then a dark bunker could never be joined again).
- 2026-12-28 slice 7 vehicle kits (plates, slat armour, roof cage, mast, bow armour; docs/g13/packages): ART DIRECTOR PASS on the looks, OWNER REVIEW PENDING; final redraw running. The check's pass rule was changed on the way (counts patches, not single pixels); both numbers are listed in the README.

## Slice 9: maglev terminal floor on screen (2026-12-28)
ART DIRECTOR PASS - OWNER REVIEW PENDING. Hall, back rooms, throat and heavy strip drawn from the approved films, 0 pixels off; the darkness over rooms not yet built and the dark strip under the title are choices of the build, not approved art. Pictures: evidence/s9/view1. Known gaps: no icon yet (pink square, comes with the screens job), no east throat picture, no wrecked substation picture.

## Slice 6 playtest (2026-12-28): OWNER PENDING
Double-click PLAY_G13_S6.bat, play list in game/docs/g13/SLICE6_PLAY.md. Played by a helper in branches from saves, all 11 steps, not in one unbroken match.

## Slice 7 borer branches (s7-art2, judged by ORCH 2026-12-28): ART DIRECTOR PASS - OWNER REVIEW PENDING
Twelve parts, one per borer branch, game/docs/g13/branches/ (one sheet each, contact_game_size.png). Each reads as a mounted working part with its joints, rams and feeds; sizes fit the borer; clear at game size. Weakest: the Watchdog's gun shield is small at game size.

## Slice 7 vehicle kits in the game (s7-view1/view2, judged by ORCH 2026-12-28): ART DIRECTOR PASS - OWNER REVIEW PENDING
Seen on the map (group, turning, firing), on a workshop floor and under a carrier: evidence/s7/view2. Cages, slat armour, plates and masts sit on hull and turret and turn with them; readable at game size.
- 2026-12-28, slice 7 pictures, ART DIRECTOR PASS - OWNER REVIEW PENDING: Hook hoist rows (door, arm, litter, cable clear) and team colours of the upgraded tanks.
- 2026-12-28, slice 7, ART DIRECTOR PASS - OWNER REVIEW PENDING: the redrawn vehicle kits (docs/g13/packages/contact_armoured.png, contact_trucks.png), all twelve borer branches (docs/g13/branches/contact_working.png and one sheet each), the slice 7 screens (evidence/s7/hud1, hud2: designs, refits, borer card, blueprints, base templates, company reorganization, 1280x720 and 1920x1080).
- 2026-12-29, slice 9, ART DIRECTOR PASS - OWNER REVIEW PENDING: maglev terminal, train, track, power and module pages (evidence/s9/hud1/1280x720). Slice 7: firing flash of seven units on their weapon.
- 2026-12-29, clean-up, ART DIRECTOR PASS - OWNER REVIEW PENDING: the back corner of the Gryphon and Wyvern floors is no longer cut off (evidence/end/fix2/air_floor_tops.png); every approved pixel is unchanged.
- 2026-12-29, slice 9, ART DIRECTOR PASS - OWNER REVIEW PENDING: the Anvil's ride on the heavy strip, vehicle racks, substation (evidence/s9/view2/final).

## Close of G13 (2026-12-29)
- **Decision for the owner:** vehicles that stand together overlap on the screen, because they are drawn at true size and still keep the old distance (a tank is 11.9 m long, the distance is 5.6 m). Keep it, or let the big vehicles keep more distance? That changes every battle a little.
- **For the owner to know:** 2,000 units are drawn about 18 % slower than in G12 since slice 7; the 1.7x G6 bar is missed (1.89x, G12 itself 1.88x).
- **Playtests of slices 1 to 9: OWNER PENDING** (`PLAY_G13_S1.bat` to `PLAY_G13_S9.bat`).
