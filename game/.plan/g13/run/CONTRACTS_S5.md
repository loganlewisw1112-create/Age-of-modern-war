# Slice 5 "Underground air wing": names (ORCH, 2026-12-25). Tree G13_Dev/wt5, branch g13-s5, cut from g13-s4 at 7ff13777f (merge g13-s4 again before review).
- Binding: docs/G13_SCOPE.md slice 5, docs/g13/AIR_WING_DESIGNS.md (owner answers, floor order, timings), docs/g13/anim/*.md and docs/g13/contact (approved art, never redrawn).
- Match rule `airwing13` (cfg + rules flag beside `network13`; needs network13). Off = byte-identical to today. Practice rule `practice13_s5`; launcher PLAY_G13_S5.bat.
- Data: content13/air/*.json (portals, floors, aircraft, drones, timings), loaded only with the rule on, read the way content13 reads its files now. Everything not given by the owner: PROVISIONAL with its reference unit.
- Simulation, one state key each in sys_state, only when the rule is on:
  - sim/systems/air_tube13.gd (`air_tube13`): AIR-01 portal, tube, iris, turrets, collar, pad, pad lift. AIR-02 booking: function `book(world, owner, bunker, kind, segments) -> {start, end}`; kinds launch, return, eject, pad.
  - sim/systems/air_wing13.gd (`air_wing13`): AIR-03, 04, 06, 08, 09, 10: factories, hangars, crewed aircraft, homecoming, unlocks.
  - sim/systems/air_basilisk13.gd (`air_basilisk13`): AIR-05. sim/systems/air_furies13.gd (`air_furies13`): AIR-07.
  - sim/systems/air_stores13.gd (`air_stores13`): AIR-11 weapons lifts, deep stores; AIR-12 hospital floor through medical.gd.
- Floor types: register through floor_types13.gd with ids air_wyvern, air_gryphon, air_furies, air_basilisk, air_seraph, air_hospital, air_stores, in the owner's order; content part content13_s5.gd like content13_s4.gd.
- Commands start with `air_`. HUD presentation/hud/air_page13.gd. Views presentation/view/air_floor13.gd (floors), air_surface13.gd (portals, pad), aircraft through the shared manifest reader (16 facings, shadow per frame) in presentation/art/air_art13.gd; G14 AWG-01 will reuse that reader, so it reads any such manifest.
- Art import: tools/art/g13_air_import.py -> assets/art/g13_air/<aircraft|floor>/; tools never committed with .import or .uid files.
- Tests: test_air_tube13, test_air_wing13, test_air_basilisk13, test_air_furies13, test_air_stores13, test_air_art13, test_fct13s5, test_save13s5.
- Order of work: s5-sim1 (AIR-01, 02) and s5-imp1 (art import and reader) first, then s5-sim2 (03, 04, 08, 09, 10), s5-sim3 (05, 07, 11), s5-sim4 (06, 12, DEF-07, FCT, SAFE), s5-view1 (floors, portals, aircraft), s5-hud1, s5-play1.
magazine.chain 48 (owner: about 48); store.broken_percent 50, store.strip 120; lines.retool 60 (drones.json)
bank: full 1200, charge 8/s, trickle 4/s, launch 60, catapult 50, salvo 30, top_up 40, alert 2, slow 100 ticks, carry 20/s, carry_from 400, reserve 200, fuel_want 200, fuel_most 800, fuel_step 10/s (stores.json)
wards quarantine 2 beds 300 ticks 0 doses, fitting 1 chair 300 ticks 1 dose; depth: limb_hits 2, black_left 100, black_waits 1200, blood 2, dry_percent 200, blood_want 20, blood_most 60, blood_cost 5 credits, caught 200, early_percent 60, kit 10 ammo (hospital.json)
rules: crew_half 50, crew_hit 25, crew_new 1/s, rearm 2 ammo; ua_wyvern_cluster: artillery, damage 60, splash 2.4, range 8, cooldown 1, accuracy 0.9 (aircraft.json)
s5-sim9 (2026-12-28): Basilisk line 5 x 120 ticks (was 4 x 150). Hospital: H.cars = [casualty lift A, B], H.lift = services lift (stores only), its `on` switches all three; page has `cars` [{state, what, stretchers, doses, from, percent, hp, down}] beside `lift`. Load of an air floor on a bunker's own grid: C5.grid_row(type) = ["defense", power x 30 percent] (15, hospital 12, stores 9), PROVISIONAL.
