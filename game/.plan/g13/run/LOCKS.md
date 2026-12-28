# File locks (ORCH only). One owner per file at a time.

| Slice | Owner | Files / regions |
|---|---|---|
| - | ORCH | everything else, including practice13.gd, network13.gd, main.gd, understrike_floor11.gd (free again), the portal art, all git writes |
| 1 | fx16 (from fx15) | tools/art/g13_floor_portal*.gd, g13_portal_sprites.gd, assets/art/g13_portal/, docs/g13/portal/, docs/g13/contact/floors/floor_portal* |
| 1 | fx11 | sim/systems/trips13.gd, tests/test_trips13.gd (from fx9, done) |
| 1 | fx11 | sim/systems/{network13,links13,practice13}.gd, understrike_works11.gd (portal completion only), presentation/hud/network_page13.gd, docs/g13/*.md (reason for units_hash), tests/test_{network13,links13,practice13,save13,orders13}.gd; trips13.gd only after fx9 posts done |
| 1 | fx13 (from fx11) | sim/systems/trips13.gd, links13.gd, network13.gd, network_page13.gd, tests/test_trips13.gd, test_links13.gd, test_network13.gd |
| 2 | s2-wp6 | sim/world.gd, understrike11.gd, understrike_floor11.gd, network13.gd, food12.gd (take only), links13.gd (spend_at calls only), sim/systems/stock13.gd, freight13.gd (stub), fullfloor13.gd (stub), raids13.gd (stub), presentation/main.gd (--load-options only), tests/test_stock13.gd |
| 2 | s2-wp7 | sim/content.gd (unit() fallback), sim/systems/production.gd, sim/systems/content13.gd, content13/*.json, tests/test_carrier13.gd |
| 2 | s2-art2 | tools/art/g13_fullfloor_sprites.gd (new), assets/art/g13_floor_storage/, assets/art/g13_floor_workshop/ (new) |
| 2 | ad23 | reviews/s2/FLR-02-R-storage-art1.md (read-only elsewhere) |
| 2 | s2-art3c | tools/art/g13_stage_storage.gd, tools/art/g13_floor_storage_stage.gd, docs/g13/stages/ (storage files) |
| 2 | s2-art1 | tools/art/g13_carrier_sprites.gd (new), assets/art/g13_carrier/ (new), docs/g13/carrier/ sheet files it writes |
| 2 | s2-art1b (from s2-art1) | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/, .plan/s12/base/g13_carrier/ |
| 2 | s2-art1c (from s2-art1b) | same as s2-art1b |
| 2 | s2-wp8a | sim/systems/trips13.gd, network13.gd (only the load/unload/set_home routing lines, A39), tests/test_carrier_trips13.gd, tests/test_cut_freight13.gd |
| 2 | s2-wp8b | sim/systems/freight13.gd, tests/test_freight13.gd |
| 2 | s2-wp9a | sim/systems/fullfloor13.gd, floor_types13.gd, understrike_works11.gd (fill-in + portal cost via spend_at, A39), tests/test_fullfloor13.gd, test_floor_types13.gd |
| 2 | s2-art3d (from s2-art3c) | same as s2-art3c |
| 2 | ad24 | reviews/s2/LOG-01d-art1.md (read-only elsewhere) |
| 2 | s2-wp9b | sim/systems/stock13.gd, fullfloor13.gd, floor_types13.gd (blocked cells only), understrike_floor11.gd (blocked-cell hook only, art2.blockers), tests/test_storage13.gd, tests/test_workshop13.gd |
| 2 | s2-wp8c (from s2-wp8a) | same as s2-wp8a + the network13 tick gate line |
| 2 | s2-art1d (from s2-art1c) | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/, .plan/s12/base/g13_carrier/ |
| 2 | ad25 | reviews/s2/FLR-02-R-storage-art2.md (read-only elsewhere) |
| 2 | s2-art3e (from s2-art3d) | tools/art/g13_stage_storage.gd, tools/art/g13_floor_storage_stage.gd, docs/g13/stages/ (storage files) |
| 2 | s2-wp10 | sim/systems/raids13.gd, links13.gd (cause sabotage + raid damage only), tests/test_raids13.gd |
| 2 | s2-wp11a | presentation/hud/hud.gd, network_page13.gd, freight_page13.gd (new), floor_card13.gd (stub), tests/test_orders13s2.gd |
| 2 | s2-wp11c (from s2-wp11a) | same as s2-wp11a |
| 2 | s2-wp11d | presentation/hud/hud.gd, network_page13.gd, freight_page13.gd, tests/test_orders13s2.gd |
| 2 | s2-wp11b | presentation/hud/floor_card13.gd, presentation/view/full_floor_view13.gd (new), under_floor_view.gd, presentation/hud/bunker_hud.gd, tests/test_floor_view13.gd |
| 2 | s2-art3f (from s2-art3e) | same as s2-art3e |
| 2 | s2-art1e (from s2-art1d) | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/ |
| 2 | ad26 (art director, read-only) | reviews/s2/ART1-carrier-r3.md |
| 2 | s2-wp11e (from s2-wp11b) | same as s2-wp11b + presentation/art/art_catalog.gd (G5_GROUPS line only) |
| 2 | s2-wp11f (from s2-wp11d) | presentation/hud/hud.gd, network_page13.gd, freight_page13.gd, tests/test_orders13s2.gd |
| 2 | s2-art1f | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/ |
| 2 | s2-wp11g (from s2-wp11f) | presentation/hud/hud.gd, network_page13.gd, freight_page13.gd, tests/test_orders13s2.gd |
| 2 | s2-int | sim/systems/freight13.gd, understrike11.gd (bay validators :288 :1248 :1407 only), trips13.gd, network13.gd (send/repair lines), raids13.gd, floor_types13.gd, fullfloor13.gd, understrike_floor11.gd, tests/test_integrate13s2.gd (new) |
| 2 | s2-wp11h | presentation/view/full_floor_view13.gd, under_floor_view.gd (_fit_rooms), tools/art/g13_fullfloor_sprites.gd, assets/art/g13_floor_workshop/, tests/test_floor_view13.gd |
| 2 | s2-art1g (from s2-art1f) | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/ |
| 2 | s2-art3g (from s2-art3f) | same as s2-art3e |
| 2 | s2-int2 (from s2-int) | same as s2-int + presentation/hud/network_page13.gd (cause words only) + tests/test_storage13.gd (:279 per A48c) |
| 2 | ad27 (art director, read-only) | reviews/s2/LOG-01d-art3.md |
| 2 | s2-wp11i (from s2-wp11h) | presentation/view/full_floor_view13.gd, tests/test_floor_view13.gd, assets/art/g13_floor_workshop/, presentation/hud/bunker_hud.gd (:343 only, B-131) |
| 2 | s2-art3h (from s2-art3g) | same as s2-art3e |
| 2 | s2-wp12 | sim/systems/practice13.gd, presentation/main.gd (practice option only), tests/test_fct13s2.gd, test_save13s2.gd, test_practice13s2.gd, tests/fixtures/ (new s2 fixture), ../PLAY_G13_S2.bat, docs/g13/SLICE2_PLAY.md |
| 2 | s2-art3i (from s2-art3h) | same as s2-art3e |
| 2 | s2-wp12b (from s2-wp12) | same as s2-wp12 |
| 2 | s2-art3j (from s2-art3h) | same as s2-art3e |
| 2 | s2-art3k (from s2-art3j) | same as s2-art3e |
| 2 | s2-wp12c | sim/systems/practice13.gd, tests/test_practice13s2.gd, docs/g13/SLICE2_PLAY.md, sim/systems/trips13.gd + fullfloor13.gd (carrier parking/home logic only, A51b), new regression test file |
| 2 | ad28 | reviews/s2/FLR-02-R-storage-art3.md (read-only elsewhere) |
| 2 | s2-art3l (round 4) | same as s2-art3e |
| 2 | s2-wp12d (from wp12c), s2-art3m (from art3l) | same files as predecessors |
| 2 | reva17, revb2 | reviews/s2/S2-code-review.md, S2-determinism-review.md (read-only elsewhere) |
| 2 | reva18 (from reva17) | same as reva17 |
| 2 | revb3 (from revb2) | reviews/s2/S2-determinism-review.md, BUGS.md rows |
| 2 | s2-wpp | tools/perf/bench13.gd, tools/perf/bench13.sh, docs/g13/PERF13.md (slice 2 section) |
| 2 | s2-fx61 | sim/systems/understrike11.gd (_tick_operations, borer_workshop only), sim/systems/trips13.gd (none unless B-138 needs a hook), tests/test_workshop13.gd, test_fct13s2.gd, test_orders13s2.gd, test_save13s2.gd, test_carrier_trips13.gd |
| 2 | ad29 | reviews/s2/FLR-02-R-storage-art4.md |
| 2 | s2-art4a | tools/art/g13_stage_workshop.gd, tools/art/g13_floor_workshop_stage.gd (new), docs/g13/stages/workshop_* and the workshop sections of STAGES.md/RESEARCH.md |
| 2 | reva19, revc11 | reviews/s2/S2-rereview.md, S2-play-review.md, BUGS.md rows |
| 2 | s2-art4b (from art4a), revc12 (from revc11) | same as predecessors |
| 2 fix2 | s2-fx62 | sim/systems/fullfloor13.gd (alert text only), presentation/hud/network_page13.gd, presentation/hud/freight_page13.gd, presentation/hud/bunker_hud.gd (alert placement), tests/test_orders13s2.gd, docs/g13/SLICE2_PLAY.md, RUN/tmp/s2-wp11a/mouse_driver.gd, new tests/test_text13s2.gd |
| 2 fix2 | s2-fx63 | sim/systems/trips13.gd, sim/systems/understrike11.gd, the surface link-line view file (claim by path), tests/test_carrier_trips13.gd, tests/test_workshop13.gd, new tests/test_portal_load13.gd |
| 2 fix2 | s2-fx64 | presentation/view/under_floor_view.gd, presentation/view/full_floor_view13.gd, tools/art/g13_fullfloor_sprites.gd (stage export), new assets/art/g13_floor_stages/, tests/test_floor_view13.gd |
| 2 fix2 | s2-art4c | as s2-art4b |
| 2 | s2-art4d | tools/art/g13_stage_workshop.gd, tools/art/g13_floor_workshop_stage.gd, docs/g13/stages/workshop_*, workshop section of STAGES.md |
| 2 fix2 | s2-fx65 (from fx62), s2-fx66 (from fx63), s2-fx67 (from fx64), s2-art4e (from art4d) | same files as predecessors |
| 2 fix2 | s2-fx68 (from fx67) | fx67 files + presentation/hud/floor_card13.gd (Back Rooms button only) |
| 2 fix2 | s2-fx68 | + tests/test_portal_motion13.gd PURE_SIM_CALLS (add read-only Trips13 calls after reading them) |
| 2 fix2 | s2-fx66 | + sim/systems/practice13.gd (raid arm timing, A51a under A53) |
| 2 | s2-art5a | tools/art/g13_floor_storage_stage.gd, tools/art/g13_stage_storage.gd, tools/art/g13_stage_workshop.gd, tools/art/g13_floor_workshop_stage.gd, docs/g13/stages/*, assets/art/g13_floor_stages/ (re-export by running the exporter only) |
| 2 fix2 | s2-fx69 (from fx66) | fx66 files incl. practice13.gd |
| 2 fix3 | s2-dbg7 | sim/systems/practice13.gd, tests/test_practice13s2.gd, docs/g13/SLICE2_PLAY.md step 3 |
| 2 fix3 | s2-fx70 | sim/systems/trips13.gd, the move-order validation file (claim by path), presentation/view/full_floor_view13.gd (deck frames), tests/test_portal_load13.gd, tests/test_floor_view13.gd, tests/test_carrier_trips13.gd |
| 2 | s2-art5b (from art5a) | as s2-art5a |
| 2 | s2-dbg8 | tools/art/g13_floor_storage_stage.gd, tools/art/g13_stage_storage.gd, tools/art/g13_stage_workshop.gd, tools/art/g13_floor_workshop_stage.gd, docs/g13/stages/*, assets/art/g13_floor_stages/ (exporter output) |
| 2 fix3 | s2-dbg9 (from dbg7) | practice13.gd, test_practice13s2.gd, SLICE2_PLAY.md step 3 |
| 2 fix3 | s2-dbg10 (from dbg9) | practice13.gd, test_practice13s2.gd, SLICE2_PLAY.md step 3 |
| 2 fix3 | s2-dbg11 (from dbg10) | practice13.gd, test_practice13s2.gd, SLICE2_PLAY.md step 3 |
| 2 fix3 | s2-dbg12 (from dbg11) | practice13.gd, test_practice13s2.gd, SLICE2_PLAY.md step 3 |
| 2 | s2-art6 | carrier generator (claim by path) + assets/art/g13_carrier/, presentation/view/full_floor_view13.gd (deck_frame only) |
| 2 | s2-dbg13 | the 4 stage generators, docs/g13/stages/*, assets/art/g13_floor_stages/ |
| 2 | s2-art7 | presentation/view/full_floor_view13.gd (deck_frame), tests/test_floor_view13.gd, tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/* |
| 2 fix4 | s2-dbg14 | sim/systems/practice13.gd, tests/test_practice13s2.gd, docs/g13/SLICE2_PLAY.md step 3 |
| 2 fix4 | s2-fx71 | sim/systems/understrike_floor11.gd (kneel refusal), tests/test_orders13s2.gd or the kneel test file (claim by path) |
| 2 fix4 | s2-chk1 (verify dbg14) | read-only on practice13.gd unless a check fails; BUGS.md last column |
| 2 | s2-art8 | tools/art/g13_carrier_sprites.gd, assets/art/g13_carrier/*, presentation/view/full_floor_view13.gd (deck/_work_frame), tests/test_floor_view13.gd |
| 2 fix5 | s2-fx72 | sim/systems/practice13.gd, tests/test_practice13s2.gd, docs/g13/SLICE2_PLAY.md step 3 |
| 2 fix5 | s2-chk2 | mutants only: sim/systems/trips13.gd, sim/systems/understrike_floor11.gd (restore byte-identical) |
| 2 | s2-art9 (from dbg13) | as s2-dbg13 |
| 2 fix5 | s2-fx73 | sim/systems/trips13.gd (_unload_here returned branch only), tests/test_portal_load13.gd |
| 2 | s2-art10 (from art9) | as s2-dbg13 |
| 2 | s2-art11 | tools/art/g13_floor_workshop_stage.gd, tools/art/g13_floor_storage_stage.gd, tools/art/g13_stage_*.gd, docs/g13/stages/*, assets/art/g13_floor_stages/ |
| 2 | s2-dbg15 | B-212 root cause: sim/ movement/save files it names in a claim first (no practice13.gd/test_practice13s2.gd edits without a need to orch) |
| 2 fix6 | s2-fx74 | sim/systems/practice13.gd, tests/test_practice13s2.gd |
| 2 | s2-art12 | tools/art/g13_fullfloor_sprites.gd (STAGE_AD_PASS + workshop stage export only), assets/art/g13_floor_stages/, tests/test_floor_view13.gd (workshop stage asserts) |
| 2 fix7 | s2-fx75 | sim/systems/practice13.gd (_may_shoot/_hits), tests/test_practice13s2.gd |
| 2 fix7 | s2-fx76 | presentation/hud/freight_page13.gd, presentation/hud/network_page13.gd, tests/test_hud13.gd, docs/g13/SLICE2_PLAY.md (B-218/B-220 lines only) |
| 2 fix7 | s2-fx77 | presentation/view/ carrier/floor draw-order code for B-219 (claims exact file on board), its view test |
| 2 fix7 | s2-fx78 | sim/systems/trips13.gd (approach/final routing), tests/test_trips13*.gd or a new tests/test_carrier_route13.gd |
| 2 fix8 | s2-fx79 | presentation/view/full_floor_view13.gd, presentation/view/under_floor_view.gd (stage label/bay overlay only), floor alert/info layout file it claims, SHIFT+F refusal path it claims, tests/test_floor_view13.gd |
| 2 fix8 | s2-dbg16 (successor of fx78) | sim/systems/trips13.gd, tests/test_carrier_route13.gd |
| 2 fix9 | s2-fx80 | presentation/hud/network_page13.gd (B-225), sim/systems/practice13.gd (B-226 _may_shoot/_armed_building), tests/test_hud13.gd, tests/test_practice13s2.gd |
| 2 fix8 | s2-dbg17 (successor of dbg16) | sim/systems/trips13.gd, sim/systems/understrike_floor11.gd (_tick_transfer hook line only), tests/test_carrier_route13.gd |
| 2 fix9 | s2-fx81 | presentation/hud/freight_page13.gd, floor card / full-floor card HUD file it claims (B-230), G12 button tooltip file it claims (B-231), docs/g13/SLICE2_PLAY.md (B-227 lines only), a new tests/test_hud13s2b.gd |
| 2 fix8 | s2-dbg18 (successor of dbg17) | sim/systems/trips13.gd, sim/systems/understrike_floor11.gd (hook), sim/systems/practice13.gd (_enter_in line only), tests/test_carrier_route13.gd |
| 2 fix8 | s2-dbg19 (successor of dbg18) | sim/systems/practice13.gd (let-through walk line only) |
| 2 fix10 | s2-fx82 | sim/systems/trips13.gd (unload stock timing B-229), sim/systems/fullfloor13.gd + stock13.gd (B-232), tests it claims |
| 2 fix11 | s2-fx83 | B-233 (carrier deck look; file per root cause, claim on board), presentation/hud/freight_page13.gd + bunker_hud.gd (B-234, B-232 reach), sim/systems/understrike11.gd (_shut13 B-232 reach only) |
| 2 fix11b | s2-fx84 (successor of fx83) | tests/test_hud13s2b.gd, tests/test_hud13s2c.gd, BUGS.md rows B-232..234; source edits only if a test shows a real fault |
| 2 fix12 | s2-dbg20 | sim/systems/understrike_floor11.gd (net13 lift hook), sim/systems/trips13.gd (lift_held/lift_landing), tests/test_carrier_route13.gd, tests/test_portal_load13.gd (B-233 pin assert) |
| 2 fix13 | s2-fx85 | sim/systems/trips13.gd (lift_spots), tests/test_carrier_route13.gd |
| 2 fix14 | s2-fx86 | sim/systems/trips13.gd (_still and its callers), tests/test_carrier_route13.gd |
| 2 fix14b | s2-fx87 (successor of fx86) | sim/systems/trips13.gd, tests/test_carrier_route13.gd |
| 2 fix14c | s2-fx88 (successor of fx87) | sim/systems/trips13.gd, tests/test_carrier_route13.gd |
| 2 fix14d | s2-dbg21 (successor of fx88) | sim/systems/trips13.gd, tests/test_carrier_route13.gd |
| 2 fix15 | s2-fx89 | sim/systems/trips13.gd (route search cost, re-plan cadence), tests/test_carrier_route13.gd |
| 2 fix16 | s2-dbg22 | sim/systems/trips13.gd, tests/test_carrier_route13.gd; understrike_floor11.gd only net13-gated if B-241 needs it (claim on board) |
