# AIRWING_SPEC: Human A air wing, 20 units + Skyforge Aerospace Complex (M1, synced to the final roster and art in M4, designer3)

Design file: `game/content/g12/defs_airwing.json` (new ids only, merged by sim/content.gd FRAGMENT_DIRS g12). Paper balance: `out/BALANCE.md`. Audit: `evidence/m4/sync_audit.log` (M4 sync), `evidence/m1/audit_fix2.log` (M1 fix round), earlier `audit.log`, `audit_after_orch_edit.log`.

Source tags: BRIEF (owner answer, BRIEF.md), `balanced vs <id> (path:line)` (scaled from a verified existing unit), ORCH_DEFAULT (GOAL/orch default, BRIEF silent), DESIGNER_DEFAULT (my choice, no other source). Checks: VERIFIED = opened this run, INFERRED = from what is stated, UNVERIFIED.

## Format facts learned (VERIFIED)
- Unit def (a_overlord content/g12/defs_g12_catalog.json:33; a_attack_heli content/g5/air.json:85): name, faction, stage_min, role, armor (light/heavy), move_class (air_low/air_high), hp, speed, sight, pop, radius, weapon (id into the weapons table), is_air, aircraft (jet/heli/vtol/micro), hangar (light/heavy/pad/bay), ammo_max, fuel_max, fuel_per_tile 0.0, fuel_burn, lz_size. The g10 audit also needs `stage_max` and a `cost` block on the unit def (content/g10/defs_g10_core.json:391, tools/g10_roster_audit.gd:124-135 is the checking code in this run's copy).
- Weapons table: class in {small_arms, at, autocannon, artillery, energy} (armor_mult: content/weapons.json), damage, range, cooldown, accuracy, optional splash, anti_air / anti_air_low / anti_air_high / air_only, indirect (content/g5/air.json:4-80, content/g12/defs_g12_catalog.json weapons).
- Production: {name, spawns:[id], facility, cost, train_time, faction, stage_min}; sim/content.gd:100-117 `_link_fragment_production` appends the id to the facility building's `produces`, so a Skyforge module only needs `facility` on each unit's production entry.
- Buildings: size, hp, armor building, sight, power (negative = draw), buildable, requires [building ids], cost, build_time, stage_min, stage_max, plus air_field fields (content/g5/air.json a_airfield: strips, slots_base, slots_per_strip, hangar_light/heavy, pad_slots, vtol_spot). a_airfield vtol_spot 5 = 20 m, so 1 tile = 4 m.
- Sizes in metres exist only in rules.g5_air.size_m (content/g5/air.json:1124-1130), which a fragment cannot extend. CONTRACTS (acked 13:03) adds a unit field `size_m`; the JSON carries it, but it is impl NEW: sim/systems/airfield.gd:606-621 (`size_m`, `size_m_of`) reads only rules.g5_air.size_m and falls back to lz_size x 4 m, so airfield.gd must be changed to read def.size_m (listed under 'NOT in the design' below).
- Upgrades: none per unit exist in the game (research.json = global projects, rules_g12_depth*.json = vehicle upgrades). Two upgrades per unit are in the acked unit field `aw_upgrades` ({id,name,cost,time_s,requires_level,effect} plus a `text` line that matches the effect); the Skyforge 3-level tree is the acked `aw_levels` field on a_aw_skyforge. Both fields are impl NEW (nothing reads them yet).
- Overlord pad: the existing a_overlord needs a >= 20 m pad (vtol_spot 5, a_airfield). The new Overlord is 29.3 m (measured, designer4), fits only the capstone pad (vtol_spot 8 = 32 m, orch default 2026-12-11; was 7 = 28 m).
- Real enemy ids found: Machine m_stinger, m_hornet, m_harrier, m_dreadwing, m_raptor, m_eclipse, m_watcher, m_phantom, m_interceptor_swarm, m_micro_drone, m_drone_carrier, m_swarm_queen, m_stealth_drone, m_mauler, m_jackal, m_juggernaut, m_goliath, m_arachnid, g7_m_burrower, m_jammer_obelisk, m_relay_lattice; Shadow Coalition x_*. The named enemies Wasp, Skitter, Shrike, Harrower, Warbeast, Drillfang, Borer and Vhessar units have NO id in content (grep of content and docs found none): counters list the closest real ids and the BRIEF names in text. UNVERIFIED: how they map.

## Tech/stage defaults (ORCH_DEFAULT, BRIEF silent)
Near-future (10): stage 8-9. Sci-fi (10): stage 10. Skyforge core stage 8. DLC units stage 10. stage_max 13 on every def (DESIGNER_DEFAULT; matches content/g10/defs_g10_core.json:391 x_silent_rotor). 11 pure flyers (F) + 5 hybrids (H: Kestrel, Stonefall, Spindle, Pathmaker, Canopy) = 16 base units (BRIEF Q3 said 20; owner dropped Railhawk, Sunder, Stork, Halo, Starhook, LEDGER 16:12), + 3 DLC (Meteor, Lodestar, Zenith; Starhook dropped) + Overlord = 20 units, + the Skyforge = 21 designs.

## Flail (`a_aw_flail`)
- Job: Anti-swarm / air superiority (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 8 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_attack_heli` (content/g5/air.json:85).
- Size: 12.7 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- Production building: `a_aw_sf_flightline` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 560 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| armor | light | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| speed | 5.0 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| pop | 3 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| cost cr/sal/ore | 760/260/150 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| train_time s | 30 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| stage_min / stage_max | 8 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_attack_heli (content/g5/air.json:85) |
| ammo_max / fuel_max / fuel_burn | 180 / 300 / 1.0 | DESIGNER_DEFAULT, scaled from a_attack_heli |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_flail_flak`: autocannon 18 dmg, rng 8, cd 0.6, acc 0.8, = 24.0 raw dps | balanced vs `vtol_flak` (content/g5/air.json:48, 20/0.8 acc 0.7 = 17.5 raw dps, rng 7) as the flak-class anchor and compared on dps with a_attack_heli's `heli_rockets` (content/g5/air.json:4, 18.0 dps); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `airburst_flak`. Params: burst_radius=1.4, swarm_mult=1.5, swarm_def="units with hp <= 200" [DESIGNER_DEFAULT]
- Counters: beats m_stinger, m_micro_drone, m_eclipse, m_swarm_queen; weak to m_juggernaut, m_goliath, m_arachnid. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Proximity fuzes: burst radius x1.25, cooldown x0.9 [DESIGNER_DEFAULT]
  2. Ceramic nacelles: hp x1.2 [DESIGNER_DEFAULT] (F7: the old 'heavy-armor damage taken x0.9' had no effect field and is dropped)
- ART NOTES: Tiltrotor in the Human A olive/grey paint; two big nacelles on stub wings that tilt (flight pose: nacelles forward, hover pose: nacelles up). Chin-mounted multi-barrel flak cannon with a visible ammo drum. Moving parts: 2 rotors (blur), nacelle tilt on move/stop, barrel spin on attack. Reads differently from a_attack_heli: twin-rotor wide stance, no tail rotor, flak drum instead of rocket pods.
  - Art checklist for every unit: size 12.7 m at 11.3 px/m = ~144 px wide; silhouette must read at game zoom against the closest unit `a_attack_heli`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Mantaray (`a_aw_mantaray`)
- Job: Anti-swarm / air superiority (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_interceptor` (content/g5/air.json:166).
- Size: 13.0 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (more detail, better weapons), 17:00 (13.3 m measured, +15.6% vs 11.5, flagged), ART_NOTES_v3 m3r_b (bay 4 missiles, 2 pods, 2 tip AAM, 25 mm gun).
- Production building: `a_aw_sf_flightline` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 420 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| armor | light | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| speed | 8.5 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| sight | 12 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1000/320/260 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| train_time s | 36 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / light | balanced vs a_interceptor (content/g5/air.json:166) |
| ammo_max / fuel_max / fuel_burn | 120 / 400 / 1.8 | DESIGNER_DEFAULT, scaled from a_interceptor |
| weapon (primary) | `aw_mantaray_arc`: energy 22 dmg, rng 7, cd 0.7, acc 0.9, = 28.3 raw dps | balanced vs `swarm_aa` (content/g5/air.json:57); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `microwave_cone`. Params: cone_deg=60, drone_mult=2.0, drone_def="air units with hp <= 200", weapons=["aw_mantaray_arc", "aw_mantaray_aam", "aw_mantaray_pod", "aw_mantaray_gun"], stores={"bay_missiles": 4, "tip_aam": 2, "rocket_pods": 2, "rockets_per_pod": 7} [DESIGNER_DEFAULT]
- Extra weapons: `aw_mantaray_aam` (at 60 dmg, rng 9, cd 2.5, acc 0.88, = 21.1 raw dps) [balanced vs aam_missile 70/3.0 (content/g5/air.json:27): bay 2 AAM + 2 interceptors + 2 tip rails; DESIGNER_DEFAULT]; `aw_mantaray_pod` (artillery 18 dmg, rng 6, cd 1.0, acc 0.7, = 12.6 raw dps) [balanced vs heli_rockets 45/2.0 (content/g5/air.json:4): 2 pylons x 7-tube airburst pods (14 rockets); DESIGNER_DEFAULT]; `aw_mantaray_gun` (autocannon 10 dmg, rng 6, cd 0.5, acc 0.75, = 15.0 raw dps) [balanced vs heli_hmg 14/0.5 (content/g5/air.json:19): 25 mm gun port; DESIGNER_DEFAULT]
- Counters: beats m_stinger, m_micro_drone, m_interceptor_swarm, m_drone_carrier; weak to m_raptor, m_dreadwing. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Phased emitters: cone angle 60 -> 80 deg [DESIGNER_DEFAULT]
  2. Void-lattice skin: hp x1.2, speed x1.1 [DESIGNER_DEFAULT]
- ART NOTES: 13.0 m (designer4 measurement of the approved model; earlier 13.3 m estimate) faceted dark flying wing, tip rails and wing pods. Signature: leading-edge microwave emitters with shutters. Weapons: 2 microwave emitters; bay 4 missiles (2 AAM + 2 interceptors, doors hinge out 100 deg); 2 pylons with 7-tube airburst rocket pod (14 rockets); 2 tip rail AAM; 25 mm gun port; 2 chaff arrays; 5 DAS. Modes: attack cone, missile engagement, cruise, bank. Page art/m3r_b/mantaray_concept.png.
  - Art checklist for every unit: size 13.0 m at 11.3 px/m = ~147 px wide; silhouette must read at game zoom against the closest unit `a_interceptor`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Swiftlance (`a_aw_swiftlance`)
- Job: Anti-swarm / air superiority (headline adaptable fighter) (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_interceptor` (content/g5/air.json:166).
- Size: 12.5 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- Production building: `a_aw_sf_flightline` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 400 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| armor | light | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| speed | 12.5 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| sight | 13 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1100/340/280 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| train_time s | 36 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / light | balanced vs a_interceptor (content/g5/air.json:166) |
| ammo_max / fuel_max / fuel_burn | 100 / 400 / 2.0 | DESIGNER_DEFAULT, scaled from a_interceptor |
| weapon (primary) | `aw_swiftlance_lance`: at 60 dmg, rng 9.5, cd 2.2, acc 0.88, = 24.0 raw dps | balanced vs `aam_missile` (content/g5/air.json:27); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `mode_switch`. Params: switch_s=1.2 [DESIGNER_DEFAULT]
- Modes (aw_modes): dash (speed=12.5, accuracy_mult=0.8, evade_mult=1.3, note=hypersonic: swept wings, fastest air unit in the roster); hover (speed=3.0, accuracy_mult=1.2, cooldown_mult=0.8, note=wings fold forward, vectored-thrust dogfight) [DESIGNER_DEFAULT]
- Counters: beats m_hornet, m_harrier, m_raptor, m_dreadwing; weak to x_technical_aa. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Thrust vectoring: mode switch time 1.2 -> 0.7 s [DESIGNER_DEFAULT]
  2. Targeting array: hover accuracy x1.1, range +1 [DESIGNER_DEFAULT] (effect now {hover_accuracy_mult 1.1, range_add 1})
- ART NOTES: Two clearly different silhouettes of one airframe. DASH: swept-back delta, wings folded back, nose spike. HOVER: wings pivot forward and out to a wide X, belly nozzles drop. Mode-switch animation: 6-frame wing pivot. Dark grey faceted, small amber nozzle glow only in hover. Distinct from a_interceptor: variable-geometry wings and the two-pose silhouette.
  - Art checklist for every unit: size 12.5 m at 11.3 px/m = ~141 px wide; silhouette must read at game zoom against the closest unit `a_interceptor`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Ravager (`a_aw_ravager`)
- Job: Ground attack: tank buster (30 mm gun runs, anti-tank missiles) + area saturation (rocket/cluster salvos) (LEDGER 16:09, 16:15) (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_attack_heli` (content/g5/air.json:85).
- Size: 8.9 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (Netcaster: change function, drop mine-laying), 16:15 (tank buster + saturation), 17:14 (better name, shorter tube barrels), 17:30 (renamed Ravager; id a_aw_ravager, weapons aw_ravager_*), ART_NOTES_v3 m3r_b (size 9.2 m measured). Old numbers hp 480 / 800 cr / aw_netcaster_mine removed; new hp, speed, cost, ammo are DESIGNER_DEFAULT (A-10 style armoured tub, 2 more gun/missile weapons).
- Production building: `a_aw_sf_flightline` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 560 | balanced vs a_attack_heli (content/g5/air.json:85) +33% (armoured cockpit tub, tank buster); DESIGNER_DEFAULT |
| armor | light | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| speed | 5.2 | balanced vs a_attack_heli (content/g5/air.json:85) +16% (gun-run speed); DESIGNER_DEFAULT |
| sight | 12 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| pop | 3 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1000/340/240 | balanced vs a_attack_heli (content/g5/air.json:85): +43% credits for 1.9x raw dps; DESIGNER_DEFAULT |
| train_time s | 40 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_attack_heli (content/g5/air.json:85) |
| ammo_max / fuel_max / fuel_burn | 36 / 320 / 1.0 | DESIGNER_DEFAULT, scaled from a_attack_heli |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_ravager_gun`: at 40 dmg, rng 6.5, cd 1.0, acc 0.85, = 34.0 raw dps | balanced vs heli_rockets 45/2.0 = 18.0 dps (content/g5/air.json:4): 1.9x dps, rng 6.5 vs 7 (short gun run); 30 mm 7-barrel cannon, art ART_NOTES_v3 m3r_b; DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `tank_buster`. Params: gun="aw_ravager_gun", tubes=5, rounds_per_tube=2, tube_loads=["aw_ravager_atgm", "aw_ravager_salvo"], stations=6, no_mines=true [DESIGNER_DEFAULT]
- Modes (aw_modes): gun_run (weapon=aw_ravager_gun, note=30 mm 7-barrel gun run on armour); at_salvo (weapon=aw_ravager_atgm, note=5 dorsal tubes fire anti-tank missiles); saturation (weapon=aw_ravager_salvo, note=5 dorsal tubes fire rocket/cluster salvos on an area) [DESIGNER_DEFAULT]
- Counters: beats m_mauler, m_jackal, m_goliath, m_juggernaut, x_technical_mortar; weak to m_stinger, m_eclipse, x_technical_aa. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Tungsten rounds: gun damage x1.2 [DESIGNER_DEFAULT]
  2. Deep tube magazines: rounds per tube 2 -> 3 [DESIGNER_DEFAULT]
- ART NOTES: Low swept manta wedge (shape kept from the approved Netcaster page): wide swept wing, canted tip fins, long nose, slim root nacelles, armoured cockpit tub. Signature: dorsal fan of 5 short tubes (0.48 m long at build scale; missile launches from the stub mouths). Weapons: 30 mm 7-barrel cannon (1100 rds) + 6 stations (2 bombs, 2 x 19-tube rocket pods = 38 rockets, 2 x triple AT rails = 6 AT) + 5 dorsal tubes x 2 rounds (AT missile or cluster rocket) + 2 chaff dispensers; NO mines. Moving parts: tube fan elevation, lift doors, tail flap. Modes: gun run, AT salvo, saturation, transit, hover. Size 9.2 m measured (+8% vs the 8.5 spec, in the 9.8 band). Page art/m3r_b/ravager_concept.png.
  - Art checklist for every unit: size 8.9 m at 11.3 px/m = ~101 px wide; silhouette must read at game zoom against the closest unit `a_attack_heli`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Kestrel (`a_aw_kestrel`)
- Job: Anti-swarm / air superiority (BRIEF Q6/Q8/Q7). Type: H (hybrid, lands and fights on the ground). Tech: NF (near-future). Stage: 8 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_outrider` (content/g12/defs_g12_catalog.json:32).
- Size: 6.3 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (better landing gear + weapons payload), 17:14 (realistic rotors), ART_NOTES_v3 m3r_b + fx_b (6.5 m measured; 20 mm chin cannon + 4 micro missiles per body).
- Production building: `a_aw_sf_flightline` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 520 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| armor | light | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| speed | 6.2 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| sight | 12 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| pop | 3 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| cost cr/sal/ore | 720/240/140 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| train_time s | 28 | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32); DESIGNER_DEFAULT |
| stage_min / stage_max | 8 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_outrider (content/g12/defs_g12_catalog.json:32) |
| ammo_max / fuel_max / fuel_burn | 240 / 280 / 1.0 | DESIGNER_DEFAULT, scaled from a_outrider |
| lz_size | 1 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_kestrel_burst`: autocannon 12 dmg, rng 7.5, cd 0.4, acc 0.75, = 22.5 raw dps | balanced vs `heli_hmg` (content/g5/air.json:19); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `perch`. Params: perch_sight_mult=1.3, perch_acc_mult=1.15, perch_range_mult=1.25, land_s=1.5, weapons=["aw_kestrel_burst", "aw_kestrel_micro"], micro_missiles_per_pack=16 [DESIGNER_DEFAULT]
- Extra weapons: `aw_kestrel_micro` (at 30 dmg, rng 8.5, cd 2.0, acc 0.8, = 12.0 raw dps) [balanced vs heli_rockets 45/2.0 (content/g5/air.json:4): 4 micro missiles per body on 2 rails (16 per pack); DESIGNER_DEFAULT]
- Modes (aw_modes): flight (speed=6.2, note=four quadrotors in diamond formation); perch (speed=0.0, sight_mult=1.3, accuracy_mult=1.15, range_mult=1.25, note=lands on ridge or roof tile, rotors fold, acts as AA sentry) [DESIGNER_DEFAULT]
- Counters: beats m_stinger, m_hornet, m_harrier, m_eclipse; weak to m_raptor, m_dreadwing. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Mesh link: perched Kestrels within 6 tiles share targeting: accuracy x1.1 [DESIGNER_DEFAULT]
  2. Quick-fold arms: land/take-off 1.5 -> 0.8 s [DESIGNER_DEFAULT]
- ART NOTES: 6.5 m pack of four quadrotor bodies in a diamond (owner-approved exception). Rotors rebuilt (motor bell, hub, spinner, 3 twisted blades with amber tip caps, ducted guard). Per body: 20 mm chin cannon (120 rds) + 4 micro missiles on 2 rails (16 per pack). Gear: 4 talon legs (hip block, knee, oleo with chrome rod, drag brace, torque link, foot pad, 3 toe claws, heel claw): stowed / down / gripping. Modes: flight, chase, ridge perch, roof perch. Page art/m3r_b/kestrel_concept.png.
  - Art checklist for every unit: size 6.3 m at 11.3 px/m = ~71 px wide; silhouette must read at game zoom against the closest unit `a_outrider`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Hammerhead (`a_aw_hammerhead`)
- Job: Heavy strike (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_strike_jet` (content/g5/air.json:140).
- Size: 15.8 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- Production building: `a_aw_sf_heavy_works` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 700 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| armor | light | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| speed | 7.0 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| pop | 5 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1250/420/320 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| train_time s | 44 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / heavy | balanced vs a_strike_jet (content/g5/air.json:140) |
| ammo_max / fuel_max / fuel_burn | 4 / 500 / 1.8 | DESIGNER_DEFAULT, scaled from a_strike_jet |
| weapon (primary) | `aw_hammerhead_buster`: artillery 340 dmg, rng 3, cd 6.0, acc 0.85, = 48.2 raw dps | balanced vs `g12_overlord_howitzer` (content/g12/defs_g12_catalog.json:11); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `high_altitude_bunker_buster`. Params: ground_aa_range_mult=0.6, fortification_mult=2.0 [DESIGNER_DEFAULT]
- Counters: beats m_goliath, m_juggernaut, x_bunker_hatch, x_tunnel_entrance; weak to m_raptor, m_interceptor_swarm. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Deep-penetrator casings: building/fortification damage x1.2 [DESIGNER_DEFAULT]
  2. Cold-soak airframe: ground AA range mult 0.6 -> 0.5 [DESIGNER_DEFAULT]
- ART NOTES: Broad twin-boom flying-wing bomber, hammer-shaped nose with a forward sensor bar (the 'hammerhead'). Open bomb bay doors on attack (visible bunker-buster rack). Moving parts: bay doors, landing gear on ground. Distinct from a_strike_jet: larger, wide-nosed T-plan with twin tails and no cockpit canopy.
  - Art checklist for every unit: size 15.8 m at 11.3 px/m = ~179 px wide; silhouette must read at game zoom against the closest unit `a_strike_jet`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Chimera (`a_aw_chimera`)
- Job: Heavy strike (modular loadout) (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_strike_jet` (content/g5/air.json:140).
- Size: 12.5 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (way more detail), ART_NOTES_v3 m3r_b (bay loadouts AT 4 / AA 4 / bomb 6 unchanged; 4 pylons, 2 tip AAM, 25 mm gun port).
- Production building: `a_aw_sf_heavy_works` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 720 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| armor | light | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| speed | 6.5 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| sight | 12 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1300/420/340 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| train_time s | 42 | balanced vs a_strike_jet (content/g5/air.json:140); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / heavy | balanced vs a_strike_jet (content/g5/air.json:140) |
| ammo_max / fuel_max / fuel_burn | 24 / 450 / 1.6 | DESIGNER_DEFAULT, scaled from a_strike_jet |
| weapon (primary) | `aw_chimera_at`: at 85 dmg, rng 8.5, cd 2.4, acc 0.85, = 30.1 raw dps | balanced vs `heli_rockets` (content/g5/air.json:4); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `loadout_swap`. Params: swap_s=6, swap_sites=["a_aw_skyforge", "a_aw_pathmaker"], weapons=["aw_chimera_at", "aw_chimera_aa", "aw_chimera_bomb", "aw_chimera_gun"], pylons=4, tip_aam=2 [DESIGNER_DEFAULT]
- Modes (aw_modes): anti_armor (weapon=aw_chimera_at); anti_air (weapon=aw_chimera_aa); bombs (weapon=aw_chimera_bomb) [DESIGNER_DEFAULT]
- Extra weapons: `aw_chimera_aa` (at 55 dmg, rng 10, cd 2.0, acc 0.88, = 24.2 raw dps) [existing; DESIGNER_DEFAULT]; `aw_chimera_bomb` (artillery 220 dmg, rng 2.5, cd 5.0, acc 0.85, = 37.4 raw dps) [existing; DESIGNER_DEFAULT]; `aw_chimera_gun` (autocannon 10 dmg, rng 6, cd 0.5, acc 0.75, = 15.0 raw dps) [balanced vs heli_hmg 14/0.5 (content/g5/air.json:19): 25 mm gun port, 220 rds; DESIGNER_DEFAULT]
- Counters: beats whatever it is loaded for (armor / air / structures); weak to wrong loadout; vulnerable at the pad while swapping. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Quick-swap rails: swap 6 -> 3 s [DESIGNER_DEFAULT]
  2. Reinforced bay: hp x1.15, ammo x1.5 [DESIGNER_DEFAULT]
- ART NOTES: 11 m sawtooth delta, canards, canted tails (unchanged). Bay loadouts AT 4 / AA 4 / bomb 6 + 4 pylons (inner: AT 2 / AAM 1 / bomb 1 each; outer: targeting pod, ECM pod) + 2 tip AAM + 25 mm gun port (220 rds). EOTS, IRST, 6 DAS. Tricycle gear with doors. Page art/m3r_b/chimera_concept.png.
  - Art checklist for every unit: size 12.5 m at 11.3 px/m = ~141 px wide; silhouette must read at game zoom against the closest unit `a_strike_jet`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Stonefall (`a_aw_stonefall`)
- Job: Heavy strike (BRIEF Q6/Q8/Q7). Type: H (hybrid, lands and fights on the ground). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_attack_heli` (content/g5/air.json:85).
- Size: 12.0 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (functionality, firing capability, deployable rocket pod), ART_NOTES_v3 m3r_c (10.4 m, chin 30 mm, ATGM rails, 2 x 7-tube pods, pod 7 ready rockets + 2 cassettes).
- Production building: `a_aw_sf_heavy_works` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 560 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| armor | light | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| speed | 4.8 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| cost cr/sal/ore | 900/300/220 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| train_time s | 36 | balanced vs a_attack_heli (content/g5/air.json:85); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_attack_heli (content/g5/air.json:85) |
| ammo_max / fuel_max / fuel_burn | 40 / 320 / 1.0 | DESIGNER_DEFAULT, scaled from a_attack_heli |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_stonefall_rockets`: at 55 dmg, rng 8, cd 1.8, acc 0.8, = 24.4 raw dps | balanced vs `g12_harrier_rockets` (content/g12/defs_g12_catalog.json:5); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `drop_pod`. Params: pod={"hp": 300, "armor": "heavy", "weapon": "aw_stonefall_pod", "life_s": 40, "ready_rockets": 7, "spare_cassettes": 2, "elevation_deg_max": 31}, charges=2, recharge_s=60, weapons=["aw_stonefall_rockets", "aw_stonefall_cannon", "aw_stonefall_atgm", "aw_stonefall_pod"] [DESIGNER_DEFAULT]
- Modes (aw_modes): flight (speed=4.8); landed (speed=0.0, accuracy_mult=1.15, armor=heavy, note=lands beside the pod, hunkered) [DESIGNER_DEFAULT]
- Extra weapons: `aw_stonefall_cannon` (autocannon 14 dmg, rng 6.5, cd 0.5, acc 0.75, = 21.0 raw dps) [balanced vs heli_hmg 14/0.5 (content/g5/air.json:19): chin 30 mm cannon; DESIGNER_DEFAULT]; `aw_stonefall_atgm` (at 80 dmg, rng 9, cd 3.0, acc 0.88, = 23.5 raw dps) [balanced vs aw_chimera_at 85/2.4 (this file): twin ATGM rails x2 (4 missiles); DESIGNER_DEFAULT]; `aw_stonefall_pod` (at 40 dmg, rng 8, cd 1.2, acc 0.8, = 26.7 raw dps) [existing; DESIGNER_DEFAULT]
- Counters: beats x_tunnel_entrance, x_safehouse, x_bunker_hatch; weak to m_hornet, m_harrier. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Heavy pods: pod hp 300 -> 420, life 40 -> 55 s [DESIGNER_DEFAULT]
  2. Third pod: charges 2 -> 3 [DESIGNER_DEFAULT]
- ART NOTES: 10.4 m wide swept-wing striker, hoist hump, canted fins, khaki pod barrel slung in the belly. Weapons: chin 30 mm x1; ATGM twin rail x2 (4 missiles); 7-tube rocket pod x2 (14 rockets); wingtip AAM rail x2; chaff/flare block x2. Deployable pod: 4 crushable oleo legs, elevation rams 0 to 31 deg, breech door, 7 ready rockets + 2 spare 7-rocket cassettes; steel blast plate unfolds to 7.6 x 6.4 m. Carrier gear: 4 oleo legs with hinge knuckle and drag brace. Page art/m3r_c/stonefall_concept.png.
  - Art checklist for every unit: size 12.0 m at 11.3 px/m = ~136 px wide; silhouette must read at game zoom against the closest unit `a_attack_heli`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Glare (`a_aw_glare`)
- Distinct from the Counter-Ghost `a_cg_watch_rotor` (content/g10/defs_g10_counterghost.json:412, `thermal: true`): that flag is only an accuracy/optics flag (sim/systems/accuracy8.gd:263 reads it with nvg and sniper class), it does not reveal cloaked units; Glare's sweep cone is a reveal-stealth detector with 16-tile reach and a rotating 90 deg cone, the AWACS-class radar plus the thing the watch rotor lacks (VERIFIED line 263; that no cg unit reveals stealth is INFERRED). Closest-stat anchor stays a_awacs.
- Job: Hunt the hidden (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_awacs` (content/g6/defs_units_g6.json:19).
- Size: 12.5 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (smaller practical radar dish), ART_NOTES_v3 m3r_d (2.8 m rotodome on struts, 2 array slabs, lidar pods).
- Production building: `a_aw_sf_recon_lab` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 520 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| armor | light | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| speed | 5.2 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| sight | 14 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1200/380/300 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| train_time s | 40 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs a_awacs (content/g6/defs_units_g6.json:19) |
| ammo_max / fuel_max / fuel_burn | 60 / 450 / 1.0 | DESIGNER_DEFAULT, scaled from a_awacs |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_glare_dazzle`: energy 10 dmg, rng 6, cd 1.0, acc 0.8, = 8.0 raw dps | balanced vs `carrier_gun` (content/g5/air.json:68); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `sweep_cone_detector`. Params: cone_deg=90, range_tiles=16, sweep_deg_s=40, reveals_stealth=true, rotodome_m=2.8 [DESIGNER_DEFAULT]
- Counters: beats x_ghost_infiltrator, x_stealth_drone, x_stealth_apc, x_ghost_runner, x_stealth_transport, m_stealth_drone; weak to x_technical_aa, m_raptor. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Wide-band lidar: cone 90 -> 130 deg [DESIGNER_DEFAULT]
  2. Thermal memory: revealed units stay visible 4 s after the cone leaves [DESIGNER_DEFAULT]
- ART NOTES: 10 m: scythe wings, twin canted fins, SMALL 2.8 m rotodome raised on twin strut pairs with two flat top-hat array slabs behind it and wingtip lidar pods. Sensors: rotodome, 2 array slabs, chin EO/IR turret, 2 lidar pods, 4 DAS; 2 flare/chaff boxes. No weapons drawn. Tricycle gear, 4 belly lift nozzles. Rotodome pans (90 deg cone + 8 deg beam wedge). Page art/m3r_d/glare_concept.png.
  - Art checklist for every unit: size 12.5 m at 11.3 px/m = ~141 px wide; silhouette must read at game zoom against the closest unit `a_awacs`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Nightjar (`a_aw_nightjar`)
- Job: Hunt the hidden (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_cg_watch_rotor` (content/g10/defs_g10_counterghost.json:412).
- Size: 10.3 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (APPROVED AS IS; "no weapons, pinging only"). The 8-damage dart is removed; aw_nightjar_ping (0 damage) is a sensor slot only, needed because tools/aw_roster_audit.gd flags a unit with no weapon.
- Production building: `a_aw_sf_recon_lab` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 440 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| armor | light | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| speed | 4.0 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| sight | 13 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| pop | 3 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| cost cr/sal/ore | 800/260/170 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| train_time s | 32 | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_cg_watch_rotor (content/g10/defs_g10_counterghost.json:412) |
| ammo_max / fuel_max / fuel_burn | 6 / 500 / 0.6 | DESIGNER_DEFAULT, scaled from a_cg_watch_rotor |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_nightjar_ping`: small_arms 0 dmg, rng 6, cd 2.0, acc 0.7, = 0.0 raw dps | 0-damage sensor ping slot: Nightjar is unarmed (LEDGER 16:09); present only because the audit rejects a unit with no weapon; DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `sonar_buoys`. Params: charges=6, buoy_radius_tiles=8, life_s=240, ping_s=2, quiet_detect_mult=0.5 [DESIGNER_DEFAULT]
- Counters: beats x_ambush_cell, x_ghost_infiltrator, x_pmc_sniper; weak to m_raptor, m_hornet. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Deep-listening buoys: buoy radius 8 -> 11 [DESIGNER_DEFAULT]
  2. Long-life cells: buoy life 240 -> 360 s [DESIGNER_DEFAULT]
- ART NOTES: 7.5 m, APPROVED AS IS and locked (art/m3_hunt/nightjar_concept.png). Unarmed: pings and drops sonar buoys only (LEDGER 16:09).
  - Art checklist for every unit: size 10.3 m at 11.3 px/m = ~116 px wide; silhouette must read at game zoom against the closest unit `a_cg_watch_rotor`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Spindle (`a_aw_spindle`)
- Job: Hunt the hidden (BRIEF Q6/Q8/Q7). Type: H (hybrid, lands and fights on the ground). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_cg_qrf_vtol` (content/g10/defs_g10_counterghost.json:435).
- Size: 14.3 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (practical heavy landing gear, wide underground scan, one practical nose turret), ART_NOTES_v3 m3r_c (22 m swath GPR, 6 m depth, chin 20 mm turret, spike removed).
- Production building: `a_aw_sf_recon_lab` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 700 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| armor | light | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| speed | 4.2 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1100/380/300 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| train_time s | 40 | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs a_cg_qrf_vtol (content/g10/defs_g10_counterghost.json:435) |
| ammo_max / fuel_max / fuel_burn | 60 / 420 / 1.0 | DESIGNER_DEFAULT (chin cannon belt; was 30 for the spike) |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_spindle_chin`: autocannon 14 dmg, rng 6, cd 0.6, acc 0.75, = 17.5 raw dps | balanced vs lmg 7/0.45 (content/weapons.json:102): chin 20 mm cannon turret, self-defence only; DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `gpr_scan`. Params: plant_s=4, detect_radius_tiles=12, reveals_underground=true, stuck_while_planted_s=2, scan_swath_m=22, scan_depth_m=6, b_scan=true, booms=2 [DESIGNER_DEFAULT]
- Modes (aw_modes): flight (speed=4.2); planted (speed=0.0, note=landed on 4 heavy legs, 2 booms deployed: wide ground-penetrating scan (22 m swath, 6 m deep); reveals burrowers) [DESIGNER_DEFAULT]
- Counters: beats g7_m_burrower; weak to m_mauler, m_jackal, m_raptor. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Wide-array geophones: detect radius 12 -> 16 [DESIGNER_DEFAULT]
  2. Fast plant: plant 4 -> 2 s [DESIGNER_DEFAULT]
- ART NOTES: 9 m, forward-swept canards, hunched hull, wide 4-leg stance on heavy oleo legs (17 px pads). Signature: wide GPR scan: 2 lateral boom arms (reach 3.9 m) with 4 plates + a vibroseis plate; B-scan echo hyperbolas on the front cut faces of a 22 m soil cutaway (6 m deep); the old spike is removed. Weapon: one chin 20 mm cannon turret (slew ring, EO ball, ammo box + belt). Modes: flight / landing / landed / booms deploying / scanning / chin gun. Page art/m3r_c/spindle_concept.png.
  - Art checklist for every unit: size 14.3 m at 11.3 px/m = ~162 px wide; silhouette must read at game zoom against the closest unit `a_cg_qrf_vtol`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Faraday (`a_aw_faraday`)
- Job: Hunt the hidden (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `g71_ew_drone` (content/g71/defs_g71_fleet.json:149).
- Size: 11.6 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (more detail/functionality), ART_NOTES_v3 m3r_d (2 tip field emitters, DF ring, AESA cheeks). Numbers unchanged.
- Production building: `a_aw_sf_recon_lab` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 500 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| armor | light | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| speed | 5.0 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| sight | 13 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| pop | 4 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1250/400/320 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| train_time s | 42 | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs g71_ew_drone (content/g71/defs_g71_fleet.json:149) |
| ammo_max / fuel_max / fuel_burn | 40 / 420 / 1.0 | DESIGNER_DEFAULT, scaled from g71_ew_drone |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_faraday_arc`: energy 14 dmg, rng 7, cd 0.8, acc 0.8, = 14.0 raw dps | balanced vs `carrier_gun` (content/g5/air.json:68); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `hardened_bubble`. Params: radius_tiles=7, jam_mult=1.0, hack_immune=true, trace_range_tiles=20, trace_s=15, tip_field_emitters=2 [DESIGNER_DEFAULT]
- Counters: beats m_jammer_obelisk, m_relay_lattice, x_shadow_ew, x_pmc_ew, x_backdoor_hacker; weak to m_raptor, m_hornet, m_harrier. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Larger cage: bubble radius 7 -> 9 [DESIGNER_DEFAULT]
  2. Counter-trace: traced hackers take 20% more damage from all friendlies [DESIGNER_DEFAULT]
- ART NOTES: 8 m skeletal truss wings, tip hoop emitters, spear fuselage. Unarmed in the art: 2 tip field emitters, 2 root hoops, capacitor bank, DF ring (4 blades), jammer pod, 2 AESA cheeks, chin lidar, 2 flare boxes. Tricycle gear. Page art/m3r_d/faraday_concept.png.
  - Art checklist for every unit: size 11.6 m at 11.3 px/m = ~131 px wide; silhouette must read at game zoom against the closest unit `g71_ew_drone`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Pinpoint (`a_aw_pinpoint`)
- Job: Hunt the hidden (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_cg_sensor_drone` (content/g10/defs_g10_counterghost.json:136).
- Size: 8.2 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:18 (keep + more detail), ART_NOTES_v3 m3r_d (3 mast heads, chin gimbal, 4 acoustic blisters). Numbers unchanged.
- Production building: `a_aw_sf_recon_lab` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 360 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| armor | light | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| speed | 5.6 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| sight | 15 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| pop | 2 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| cost cr/sal/ore | 720/220/150 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| train_time s | 28 | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_cg_sensor_drone (content/g10/defs_g10_counterghost.json:136) |
| ammo_max / fuel_max / fuel_burn | 40 / 320 / 0.8 | DESIGNER_DEFAULT, scaled from a_cg_sensor_drone |
| lz_size | 1 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_pinpoint_designator`: small_arms 6 dmg, rng 6, cd 0.5, acc 0.65, = 7.8 raw dps | balanced vs `door_guns` (content/g5/air.json:11); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `triangulate`. Params: trigger_radius_tiles=18, reveal_s=8, internal_cd_s=3, mast_heads=3 [DESIGNER_DEFAULT]
- Counters: beats x_pmc_sniper, x_ambush_cell, x_cell_at; weak to m_stinger, m_micro_drone, m_swarm_queen. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Third sensor mast: reveal 8 -> 12 s [DESIGNER_DEFAULT]
  2. Fusion link: trigger radius 18 -> 24 [DESIGNER_DEFAULT]
- ART NOTES: 5.5 m dart with canards, cranked delta wings, three tall blade masts (3-mast triangle with green lines). Unarmed in the art: 3 mast heads, chin gimbal, 4 acoustic blisters, 6 DAS, IR flash window, 2 flare boxes. Tricycle gear. Page art/m3r_d/pinpoint_concept.png.
  - Art checklist for every unit: size 8.2 m at 11.3 px/m = ~93 px wide; silhouette must read at game zoom against the closest unit `a_cg_sensor_drone`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Veil (`a_aw_veil`)
- Job: Support / logistics (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: NF (near-future). Stage: 8 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_transport_gunship` (content/g5/air.json:107).
- Size: 10.6 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:20 (escort shield for others: jams AA, flare/chaff screens over friendly aircraft and the ground push), 17:14 (smaller, more discreet turrets), ART_NOTES_v3 m3r_d (DIRCM ball turrets 0.61 m, belly turret retracts flush).
- Production building: `a_aw_sf_logistics_dock` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 600 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| armor | light | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| speed | 5.0 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| pop | 3 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| cost cr/sal/ore | 700/240/140 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| train_time s | 28 | balanced vs a_transport_gunship (content/g5/air.json:107); DESIGNER_DEFAULT |
| stage_min / stage_max | 8 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / heli / pad | balanced vs a_transport_gunship (content/g5/air.json:107) |
| ammo_max / fuel_max / fuel_burn | 80 / 320 / 1.0 | DESIGNER_DEFAULT, scaled from a_transport_gunship |
| lz_size | 2 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_veil_flare`: small_arms 6 dmg, rng 5, cd 0.6, acc 0.6, = 6.0 raw dps | balanced vs `door_guns` (content/g5/air.json:11); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `smoke_chaff_corridor`. Params: length_tiles=12, width_tiles=3, life_s=25, charges=4, enemy_aa_acc_mult=0.5, blocks_los=true, escort_shield={"radius_tiles": 6, "jam_enemy_aa_acc_mult": 0.7, "flare_chaff_screens": {"charges": 3, "life_s": 20, "radius_tiles": 4, "friendly_air_missile_evade": 0.5, "covers_ground_push": true}, "dircm_turrets": 2} [DESIGNER_DEFAULT]
- Counters: beats x_technical_aa, m_raptor, m_interceptor_swarm; weak to m_stinger, m_eclipse. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Wide corridor: width 3 -> 5 tiles [DESIGNER_DEFAULT]
  2. Long burn: life 25 -> 40 s [DESIGNER_DEFAULT]
- ART NOTES: 9 m forward-swept dart, 2 fat wingtip chaff canisters, slatted vent. Defence/escort: 2 small DIRCM ball turrets (0.61 m, 0.30 m high; dorsal collar and a belly turret that retracts flush and extends 0.6 m only when jamming) with jam tether beams, 2 ECM blades, ECM canoe, 4 dispenser boxes x4 cells, 6-lens warning ring, towed decoy reel, smoke vent, chin gun dome 0.48 m. Escort-shield scene: flare/chaff screen over friendly aircraft and the ground push. Gear: nose + 2 mains. Page art/m3r_d/veil_concept.png.
  - Art checklist for every unit: size 10.6 m at 11.3 px/m = ~120 px wide; silhouette must read at game zoom against the closest unit `a_transport_gunship`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Pathmaker (`a_aw_pathmaker`)
- Distinct from the FARP `a_g71_farp` (content/g71/defs_g71_air.json:20: a 300-credit building, 2 rotorcraft pads, hot-pit refuel and rearm, `field_buildable`, lp-era): the FARP is a fixed, buildable, helipad-only structure; Pathmaker is a mobile, landable VTOL that can be moved under fire, serves jets and VTOLs as well as rotorcraft (pad_slots 2, up to 3), and is the only forward site besides the Skyforge for Chimera loadout swaps (acts as a mobile FARP plus swap site, DESIGNER_DEFAULT). Not a duplicate: nothing in the 35 existing air units folds into a pad.
- Job: Support / logistics (BRIEF Q6/Q8/Q7). Type: H (hybrid, lands and fights on the ground). Tech: NF (near-future). Stage: 9 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_vtol_dropship` (content/g5/air.json:188).
- Size: 17.6 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:18 (modular pad kit that self-assembles + flying deck), 17:14 (pad must also be usable by the Anvil), 17:25 (pad >= 24 x 24 m, 6 x 6 tiles), ART_NOTES_v3 m3r_c + fx_c (24.4 m pad, 4 cassettes / 2 per sortie, hover 2.6 m; size 17.6 m measured, +10% in band).
- Production building: `a_aw_sf_logistics_dock` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 1300 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| armor | heavy | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| speed | 3.6 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| sight | 11 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| pop | 6 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1500/520/300 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| train_time s | 46 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| stage_min / stage_max | 9 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs a_vtol_dropship (content/g5/air.json:188) |
| ammo_max / fuel_max / fuel_burn | 100 / 500 / 1.0 | DESIGNER_DEFAULT, scaled from a_vtol_dropship |
| lz_size | 3 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_pathmaker_flak`: autocannon 20 dmg, rng 7, cd 0.8, acc 0.7, = 17.5 raw dps | balanced vs `vtol_flak` (content/g5/air.json:48); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `forward_pad`. Params: deploy_s=6, pack_s=5, pad_slots=2, rearm_radius_tiles=4, loadout_swap=true, pad_size_m=24.4, pad_tiles=6, anvil_capable=true, cassettes=4, cassettes_per_sortie=2, flying_deck={"hover_alt_m": 2.6, "small_aircraft_land_and_rearm": true} [DESIGNER_DEFAULT]
- Modes (aw_modes): flight (speed=3.6); deployed (speed=0.0, note=drops a 24.4 x 24.4 m heavy-duty pad kit (2 of 4 cassettes per sortie) that self-assembles, then flies off for more; the Anvil dropship can land, refuel and take off from it); flying_deck (speed=0.0, note=hovers 2.6 m up as a flying deck: small aircraft land on it and rearm) [DESIGNER_DEFAULT]
- Counters: beats map control / raids; weak to m_raptor, m_dreadwing. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Auto-loader: rearm speed x1.5 [DESIGNER_DEFAULT]
  2. Third pad: pad slots 2 -> 3 [DESIGNER_DEFAULT]
- ART NOTES: 17.6 m wedge lifting body with a flat deck (painted spots), two flank cassettes, vectored nozzle housings, tail fins. Unarmed in the art. Stores: 4 AM2 pad-kit cassettes (9 x 2.6 x 1.3 m; 2 per sortie), 2 rearm arms, 2 fuel reels, magazine hatch. Dropped pad: 24.4 x 24.4 m heavy-duty (6 x 6 tiles, 40 AM2 rows, reinforced 16 x 16 m centre, tie-down lugs), 6 lay-bots self-assemble it, then the carrier flies off for more; the Anvil Dropship (its own pad is 24 m) can land on it. Flying deck: hovers 2.6 m, 3 Kestrels on spots + 1 inbound. Gear: 4 oleo legs. Page art/m3r_c/pathmaker_concept.png.
  - Art checklist for every unit: size 17.6 m at 11.3 px/m = ~199 px wide; silhouette must read at game zoom against the closest unit `a_vtol_dropship`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Canopy (`a_aw_canopy`)
- Job: Support / logistics (BRIEF Q6/Q8/Q7). Type: H (hybrid, lands and fights on the ground). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_awacs` (content/g6/defs_units_g6.json:19).
- Size: 16.0 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (redesign, more practical), 17:14 (6 rim emitter masts tucked in, smaller, aerodynamic), ART_NOTES_v3 m3r_c + fx_c (masts 2.6 m raised, 0.30 m ring emitters).
- Production building: `a_aw_sf_logistics_dock` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 900 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| armor | heavy | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| speed | 4.4 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| sight | 12 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| pop | 5 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1400/460/380 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| train_time s | 46 | balanced vs a_awacs (content/g6/defs_units_g6.json:19); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs a_awacs (content/g6/defs_units_g6.json:19) |
| ammo_max / fuel_max / fuel_burn | 60 / 450 / 1.0 | DESIGNER_DEFAULT, scaled from a_awacs |
| lz_size | 3 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_canopy_pd`: energy 14 dmg, rng 7, cd 0.7, acc 0.8, = 16.0 raw dps | balanced vs `swarm_aa` (content/g5/air.json:57); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `shield_formation`. Params: flight_radius_tiles=6, flight_shield_hp=400, dome_radius_tiles=10, dome_shield_hp=1500, dome_regen_hp_s=40, blocks_artillery=true, blocks_emp=true, deploy_s=5, rim_masts=6, centre_mast=1, flare_chaff_blisters=2 [DESIGNER_DEFAULT]
- Modes (aw_modes): flight (speed=4.4, note=shields aircraft in 6 tiles); dome (speed=0.0, note=landed, anchors a big energy dome) [DESIGNER_DEFAULT]
- Counters: beats m_goliath, x_technical_mortar, a_drone_emp; weak to sustained fire above 1500 hp. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Hardened emitters: dome shield 1500 -> 2200 [DESIGNER_DEFAULT]
  2. Wide field: flight radius 6 -> 8 [DESIGNER_DEFAULT]
- ART NOTES: 13 m hex umbrella with knife prow and tail blades. 6 rim emitter masts (2.6 m raised, 0.7 m folded; leaning in, shark-fin fairings, 0.30 m ring emitters) + centre mast (3 stage, radar face). No guns (2 flare/chaff blisters). Power: turbine/battery module, 7 radiator fins, 2 stacks, 6 capacitor banks. Gear: 4 oleo legs. Modes: flight / landing / dome (masts up) / stowed. Page art/m3r_c/canopy_concept.png.
  - Art checklist for every unit: size 16.0 m at 11.3 px/m = ~181 px wide; silhouette must read at game zoom against the closest unit `a_awacs`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Meteor (`a_aw_meteor`)
- Job: DLC orbital drop / assault (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_vtol_dropship` (content/g5/air.json:188).
- Size: 22.2 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:50 (21 m, +27%, to carry 6 pods; accepted as orch default pending owner), ART_NOTES_v3 m3r_e (6 pods; 6 troops or 1 light buggy each; aft PD cannon).
- Production building: `a_aw_sf_orbital_gantry` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 1000 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| armor | heavy | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| speed | 7.0 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| sight | 13 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| pop | 6 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| cost cr/sal/ore | 2200/700/560 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| train_time s | 60 | balanced vs a_vtol_dropship (content/g5/air.json:188); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / heavy | balanced vs a_vtol_dropship (content/g5/air.json:188) |
| ammo_max / fuel_max / fuel_burn | 60 / 500 / 1.5 | DESIGNER_DEFAULT, scaled from a_vtol_dropship |
| weapon (primary) | `aw_meteor_pd`: energy 16 dmg, rng 7, cd 0.7, acc 0.8, = 18.3 raw dps | balanced vs `swarm_aa` (content/g5/air.json:57); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `drop_pod_launcher`. Params: pods_per_salvo=3, pod_cargo={"foot": 6, "vehicle": 1}, land_s=6, range="map", reload_s=90, pods_carried=6 [DESIGNER_DEFAULT]
- Counters: beats mover; assault delivery; weak to m_raptor, m_dreadwing. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Heavy pods: pods carry 10 foot or 2 light vehicles [DESIGNER_DEFAULT; base pod now 6 foot or 1 vehicle per the art]
  2. Rapid reload: reload 90 -> 60 s [DESIGNER_DEFAULT]
- ART NOTES: 21 m twin-hull pod carrier: tiled hulls joined by forward and aft decks, open pod well between them, swept outboard wings, canted fins, 6 nozzles, X-37 style tile belly. 6 drop pods in cradles (4 clamp arms + gas ejector piston each; pod pushed 3.4 m), 2 belly floor doors, aft PD cannon 1, flare/chaff boxes 2. Pod states: fall, chute, retro (4 crush legs, 4 rockets), open (4 petals; 6 troops or 1 light buggy). Never lands. Page art/m3r_e/meteor_concept.png.
  - Art checklist for every unit: size 22.2 m at 11.3 px/m = ~251 px wide; silhouette must read at game zoom against the closest unit `a_vtol_dropship`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Lodestar (`a_aw_lodestar`)
- Job: DLC space-to-air superiority (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_interceptor` (content/g5/air.json:166).
- Size: 11.1 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:09 (more detail, weapon capability and capacity), ART_NOTES_v3 m3r_e (10.4 m; lance + cheek gun + 4 bay stations + 6 pylon stores).
- Production building: `a_aw_sf_orbital_gantry` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 520 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| armor | light | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| speed | 14.0 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| sight | 14 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| pop | 4 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| cost cr/sal/ore | 1500/460/380 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| train_time s | 40 | balanced vs a_interceptor (content/g5/air.json:166); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / jet / light | balanced vs a_interceptor (content/g5/air.json:166) |
| ammo_max / fuel_max / fuel_burn | 60 / 500 / 2.0 | DESIGNER_DEFAULT, scaled from a_interceptor |
| weapon (primary) | `aw_lodestar_lance`: at 130 dmg, rng 11, cd 3.0, acc 0.88, = 38.1 raw dps | balanced vs `aam_missile` (content/g5/air.json:27); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `dive_strike`. Params: dive_s=3, first_hit_mult=1.8, vs_armor="heavy", weapons=["aw_lodestar_lance", "aw_lodestar_gun", "aw_lodestar_aam", "aw_lodestar_bomb"], stores={"bay_stations": 4, "bay_aam": 2, "bay_bombs": 2, "pylon_stores": 6, "pylon_glide_bombs": 2, "pylon_aam": 4} [DESIGNER_DEFAULT]
- Extra weapons: `aw_lodestar_gun` (autocannon 12 dmg, rng 6.5, cd 0.5, acc 0.8, = 19.2 raw dps) [balanced vs heli_hmg 14/0.5 (content/g5/air.json:19): 25 mm cheek gun; DESIGNER_DEFAULT]; `aw_lodestar_aam` (at 60 dmg, rng 10, cd 2.5, acc 0.88, = 21.1 raw dps) [balanced vs aam_missile 70/3.0 (content/g5/air.json:27): 2 bay AAM + 4 pylon AAM; DESIGNER_DEFAULT]; `aw_lodestar_bomb` (artillery 160 dmg, rng 2.5, cd 5.0, acc 0.85, = 27.2 raw dps) [balanced vs aw_chimera_bomb 220/5.0 (this file): 2 bay bombs + 2 pylon glide bombs; DESIGNER_DEFAULT]
- Counters: beats m_dreadwing, m_raptor, m_hornet, Vhessar warships (no id exists); weak to x_technical_aa. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Reentry plating: dive first-hit mult 1.8 -> 2.2 [DESIGNER_DEFAULT]
  2. Burn staging: speed x1.1 [DESIGNER_DEFAULT]
- ART NOTES: 10.4 m needle with knife fins, tiled nose, one 8-petal nozzle. Weapons: lance 1; 25 mm cheek gun 1; internal bay 4 stations (2 AAM, 2 bombs); 6 pylon stores (2 glide bombs, 4 AAM). Tricycle gear with oleo struts and drag braces. Clean (stores off) in dive and re-entry. Page art/m3r_e/lodestar_concept.png.
  - Art checklist for every unit: size 11.1 m at 11.3 px/m = ~125 px wide; silhouette must read at game zoom against the closest unit `a_interceptor`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Zenith (`a_aw_zenith`)
- Job: DLC space-to-air superiority (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_g71_conductor` (content/g71/defs_g71_fires.json:67).
- Size: 31.8 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:15 (orbital battleship), 16:50 (30 m, 34 m with barrel; accepted as orch default pending owner), 17:14 (spinal lance removed), ART_NOTES_v3 m3r_e (12 turrets, 64 VLS, 12 wing missiles, CIWS, lasers). hp, cost, speed unchanged. The art has no gear (never lands): lz_size 3 and hangar heavy are left as in M1 and flagged.
- Production building: `a_aw_sf_orbital_gantry` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 2600 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| armor | heavy | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| speed | 4.4 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| sight | 15 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| pop | 9 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| cost cr/sal/ore | 3000/950/780 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| train_time s | 70 | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_high / vtol / heavy | balanced vs a_g71_conductor (content/g71/defs_g71_fires.json:67) |
| ammo_max / fuel_max / fuel_burn | 200 / 700 / 1.0 | DESIGNER_DEFAULT, scaled from a_g71_conductor |
| lz_size | 3 | DESIGNER_DEFAULT |
| weapon (primary) | `aw_zenith_battery`: autocannon 32 dmg, rng 10, cd 0.5, acc 0.8, = 51.2 raw dps | unchanged from M1 (heavy twin turrets 4, flank twin turrets 6, ventral twin ball turrets 2 = 12 turrets); DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `high_ground_aura`. Params: radius_tiles=12, enemy_air_high_speed_mult=0.75, first_strike_acc=1.2, weapons=["aw_zenith_battery", "aw_zenith_vls", "aw_zenith_pylon", "aw_zenith_ciws", "aw_zenith_laser"], turrets={"heavy_twin": 4, "flank_twin": 6, "ventral_twin": 2}, vls_cells=64, wing_missiles=12 [DESIGNER_DEFAULT]
- Extra weapons: `aw_zenith_vls` (at 70 dmg, rng 12, cd 1.2, acc 0.85, = 49.6 raw dps) [balanced vs aam_missile 70/3.0 (content/g5/air.json:27): 64 VLS cells in 2 blocks, ripple fire cd 1.2, rng 12, ground and air; DESIGNER_DEFAULT]; `aw_zenith_pylon` (at 100 dmg, rng 11, cd 3.0, acc 0.88, = 29.3 raw dps) [balanced vs aw_lodestar_lance 130/3.0 (this file): 12 wing missiles, rng 11; DESIGNER_DEFAULT]; `aw_zenith_ciws` (autocannon 12 dmg, rng 5.5, cd 0.3, acc 0.85, = 34.0 raw dps) [balanced vs aw_overlord_laser 18/0.4 (this file): 4 CIWS, air-only; DESIGNER_DEFAULT]; `aw_zenith_laser` (energy 18 dmg, rng 8, cd 0.4, acc 0.85, = 38.2 raw dps) [copy of aw_overlord_laser 18/0.4 (this file): 3 laser PD; DESIGNER_DEFAULT]
- Counters: beats m_dreadwing, m_raptor, m_hornet, Vhessar flyers; weak to massed ground AA, m_goliath. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Reactor boost: battery damage x1.15 [DESIGNER_DEFAULT]
  2. Aura array: aura radius 12 -> 16 [DESIGNER_DEFAULT]
- ART NOTES: 30 m orbital battleship (34 m with the removed barrel; no spinal lance): long delta hull, flush armoured dorsal spine, citadel and mast aft of centre, twin tall tail fins, three main nozzles, X-37-style tile belly. Weapons as drawn: heavy twin turrets 4, flank twin turrets 6, ventral twin ball turrets 2, VLS 64 cells (2 blocks), wing pylon missiles 12, CIWS 4, laser PD 3, flare/chaff banks 2. No gear (never lands). Poses: hold, fire (each turret on its own target, VLS salvo, PD lasers), belly view, re-entry. Page art/m3r_e/zenith_concept.png.
  - Art checklist for every unit: size 31.8 m at 11.3 px/m = ~359 px wide; silhouette must read at game zoom against the closest unit `a_g71_conductor`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Overlord (flying fortress) (`a_aw_overlord`)
- Job: Capstone: command fortress + super-gunship (BRIEF Q6/Q8/Q7). Type: F (pure flyer). Tech: SF (sci-fi). Stage: 10 (ORCH_DEFAULT; DLC 10 = ORCH_DEFAULT). Closest existing: `a_overlord` (content/g12/defs_g12_catalog.json:33).
- Size: 29.3 m across (DESIGNER_DEFAULT; vs a_vtol_dropship 8.0 m, a_attack_heli 7.0 m, old a_overlord 19.6 m: content/g5/air.json:1125-1126).
- M4 sync, LEDGER 16:18 (howitzer and keel railgun REMOVED; missile racks, turrets everywhere, point defence), ART_NOTES_v3 m3r_a (8 stub-wing stations; chin, door, ramp, dorsal, ventral guns; CIWS, lasers, flares; outrigger legs). hp, pop, cost, aura, drone wing unchanged.
- Production building: `a_aw_sf_capstone_pad` (module of the Skyforge).

| Stat | Value | Source |
|---|---|---|
| hp | 4800 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| armor | heavy | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| speed | 3.0 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| sight | 15 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| pop | 12 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| cost cr/sal/ore | 5200/1700/1300 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| train_time s | 120 | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33); DESIGNER_DEFAULT |
| stage_min / stage_max | 10 / 13 | ORCH_DEFAULT / DESIGNER_DEFAULT |
| move_class / aircraft / hangar | air_low / vtol / heavy | balanced vs a_overlord (content/g12/defs_g12_catalog.json:33) |
| ammo_max / fuel_max / fuel_burn | 300 / 900 / 1.0 | DESIGNER_DEFAULT, scaled from a_overlord |
| lz_size | 8 | ORCH_DEFAULT 2026-12-11 = vtol_spot 8 (32 m); was 7 (28 m) before the 29.3 m measurement |
| weapon (primary) | `aw_overlord_chin`: autocannon 30 dmg, rng 10, cd 0.6, acc 0.8, = 40.0 raw dps | balanced vs aw_zenith_battery 32/0.5 (this file): 30 mm chin twin turret, slower cooldown 0.6; DESIGNER_DEFAULT |

- Ability (impl NEW, not in code): `command_fortress`. Params: limit_per_player=1, requires_building="a_aw_sf_capstone_pad", weapons=["aw_overlord_chin", "aw_overlord_turrets", "aw_overlord_atgm", "aw_overlord_rockets", "aw_overlord_aam", "aw_overlord_ciws", "aw_overlord_laser"], drone_wing={"unit": "g71_ucav", "max_active": 6, "launch_every_s": 6, "recall": true}, aura={"radius_tiles": 14, "friendly_air_damage_mult": 1.15, "friendly_air_speed_mult": 1.1, "friendly_air_regen_hp_s": 2}, stub_wing_stations={"total": 8, "atgm_launchers": 2, "rocket_pods": 2, "aa_pods": 2, "tip_aam_rails": 2}, gun_mounts={"chin": 1, "dorsal": 2, "ventral": 2, "side_doors": 4, "ramp": 1}, point_defence={"ciws": 2, "lasers": 2, "flare_chaff_banks": 6, "dircm": 2} [DESIGNER_DEFAULT]
- Extra weapons: `aw_overlord_turrets` (autocannon 20 dmg, rng 8, cd 0.5, acc 0.75, = 30.0 raw dps) [balanced vs vtol_flak 20/0.8 acc 0.7 (content/g5/air.json:48): dorsal 35 mm + 20 mm, ventral 30 mm x2, door guns 12.7 mm x4, ramp gun; DESIGNER_DEFAULT]; `aw_overlord_atgm` (at 120 dmg, rng 12, cd 3.0, acc 0.88, = 35.2 raw dps) [balanced vs aw_chimera_at 85/2.4 (this file): 2 four-rail launchers (8 missiles), +41% damage, rng 12; DESIGNER_DEFAULT]; `aw_overlord_rockets` (artillery 30 dmg, rng 9, cd 1.0, acc 0.7, = 21.0 raw dps) [balanced vs heli_rockets 45/2.0 (content/g5/air.json:4): 2 x 19-tube pods (38 rockets), splash 2.2; DESIGNER_DEFAULT]; `aw_overlord_aam` (at 70 dmg, rng 12, cd 2.0, acc 0.88, = 30.8 raw dps) [balanced vs aam_missile 70/3.0 (content/g5/air.json:27): 2 four-tube AA pods + 2 tip rails (10 missiles), cd 2.0; DESIGNER_DEFAULT]; `aw_overlord_ciws` (autocannon 12 dmg, rng 5.5, cd 0.3, acc 0.85, = 34.0 raw dps) [balanced vs aw_overlord_laser 18/0.4 (this file): 2 CIWS radome guns, air-only point defence; DESIGNER_DEFAULT]; `aw_overlord_laser` (energy 18 dmg, rng 8, cd 0.4, acc 0.85, = 38.2 raw dps) [unchanged from M1 (2 laser turrets); DESIGNER_DEFAULT]
- Counters: beats anything on the ground or in the air within 12 tiles (all-rounder; the longest weapon, AT and AA missiles, reaches 12; the 14-tile aura is unchanged); weak to x_technical_aa, m_raptor, m_dreadwing, mass AA nests. (BRIEF Q6 and the unit's brief line; real ids where they exist, otherwise the BRIEF's named enemy.)
- Upgrades (2, cost 15%/25% of unit credits, time 30/45 s, need Skyforge level 2/3, DESIGNER_DEFAULT; stored in aw_upgrades, field requires_level (CONTRACTS ack 13:03)):
  1. Fortress plating: hp x1.15, aura regen 2 -> 4 hp/s [DESIGNER_DEFAULT]
  2. Wing bays: drone wing 6 -> 10, launch every 4 s [DESIGNER_DEFAULT]
- ART NOTES: 29.3 m (measured; was 27.6 m) flying fortress: twin-pontoon catamaran, 4 ducted fans at the corners, 2 swept stub wings (span 25.2 m) with 3 pylons + 1 tip rail each, tall twin canted tail fins, command citadel aft, chin turret on a pointed nose. Weapons as drawn: chin twin 30 mm + EO ball; dorsal fore twin 35 mm, dorsal aft twin 20 mm; ventral twin 30 mm x2; door guns 12.7 mm x4; ramp gun; pylon 1 four-rail AT launcher x2 (8 missiles); pylon 2 19-tube rocket pod x2 (38); pylon 3 four-tube AA pod x2 (8); tip AAM rail x2; CIWS radome gun x2; laser turret x2; flare/chaff banks x6; DIRCM x2. NO howitzer, NO railgun. Gear: 4 oleo legs on outrigger beams (13.9 m off the centreline, hull 3.0 m up) on the 32 m capstone slab. 2 drone bays (g71_ucav). No white downwash spikes: dust disc + shimmer rings. DIFFERENCES FROM CONDUCTOR unchanged (no main rotor, 3.9x wider, deck-launched auto-replenished wing, aura ring). Page art/m3r_a/overlord_concept.png.
  - Art checklist for every unit: size 29.3 m at 11.3 px/m = ~331 px wide; silhouette must read at game zoom against the closest unit `a_overlord`; team-colour mask on the Human A paint panels; stealth-military palette (dark grey, faceted, little glow) on sci-fi units; shadow below; no clipping when modes switch.

## Skyforge Aerospace Complex (`a_aw_skyforge` + modules)
- BRIEF Q9: massive airfield with hangars and development labs, its own upgrade tree, builds all 20 units (16 base + 3 DLC + Overlord). Stage 8 (ORCH_DEFAULT). Requires an existing `a_airfield` (DESIGNER_DEFAULT; a_airfield content/g5/air.json:639).
- Core footprint: size 6 tiles (24 m) (DESIGNER_DEFAULT; 3x the a_airfield size 2 base, whose field also extends over its apron), hp 9000 (3x a_airfield 3000), power -90 (a_airfield -20, x4.5), cost 3000/1200/700 credits/salvage/ore (a_airfield 900/400/200), build_time 120 s (a_airfield 60). Air-field data: strips 2, slots_base 10, slots_per_strip 3, pad_slots 4, vtol_spot 5 (20 m), using a_airfield fields (DESIGNER_DEFAULT).
- The Skyforge core builds nothing by itself; each module builds one unit group via `production.facility` (CONTRACTS), and requires the core in `requires`.

| Module id | Name | Footprint (tiles / m) | hp | power | cost cr/sal/ore | build s | stage | Builds |
|---|---|---|---|---|---|---|---|---|
| a_aw_sf_flightline | Skyforge Flight Line | 6 / 24 m | 2400 | -36 | 900/350/200 | 50 | 8 | Flail, Mantaray, Swiftlance, Ravager, Kestrel |
| a_aw_sf_heavy_works | Skyforge Heavy Works | 6 / 24 m | 2800 | -40 | 1000/400/250 | 55 | 8 | Hammerhead, Chimera, Stonefall |
| a_aw_sf_recon_lab | Skyforge Recon Lab | 5 / 20 m | 2200 | -35 | 900/350/220 | 50 | 8 | Glare, Nightjar, Spindle, Faraday, Pinpoint |
| a_aw_sf_logistics_dock | Skyforge Logistics Dock | 6 / 24 m | 2600 | -38 | 900/350/200 | 50 | 8 | Veil, Pathmaker, Canopy |
| a_aw_sf_dev_lab | Skyforge Development Lab | 5 / 20 m | 1800 | -30 | 1200/500/300 | 60 | 8 | nothing (research hub) |
| a_aw_sf_capstone_pad | Skyforge Capstone Pad | 8 / 32 m | 3500 | -30 | 2200/900/600 | 80 | 10 | Overlord (flying fortress) |
| a_aw_sf_orbital_gantry | Skyforge Orbital Gantry | 6 / 24 m | 3000 | -40 | 1800/700/500 | 70 | 10 | Meteor, Lodestar, Zenith |

All module numbers DESIGNER_DEFAULT, scaled from a_airfield (content/g5/air.json) and the 'dev lab = research hub' brief. Capstone pad: `air_field airfield`, vtol_spot 8 (32 m; ORCH_DEFAULT 2026-12-11, was 7), 0 strips, 0 slots (UNVERIFIED how sim/systems/airfield.gd treats a 0-slot airfield; sim/systems/airfield.gd:34 FIELD_KINDS includes airfield). Orbital Gantry carries `dlc: space_expansion` (pre-acked field name used on a building).
Requires chain: flightline/heavy_works/recon_lab/logistics_dock/dev_lab need the core; capstone_pad and orbital_gantry need the core + dev_lab (enforced by `requires`).

### 3-level upgrade tree (DESIGNER_DEFAULT; format mirrors rules.g5_air.upgrades, content/g5/air.json:1089 (rules.g5_air.upgrades); now the aw_levels field on a_aw_skyforge in the JSON)
| Level | Cost cr/sal/ore | Time s | Effects |
|---|---|---|---|
| L1 Foundry | built with the core | 120 | 10 base slots, 4 modules (flight line, heavy works, recon lab, logistics dock) and dev lab buildable; all 16 base units buildable |
| L2 Hardened Hangars and Labs | 1500/600/400 | 60 | +4 slots, hangar repair 10 hp/s (rules.g5_air.hangar_l2_repair_hp_s = 10.0, content/g5/air.json:1065), unit train times x0.9, unit upgrade 1 of every unit unlocked |
| L3 Apex Complex | 2500/900/700 | 90 | +4 slots, repair 20 hp/s, train times x0.8, rearm x1.5, unit upgrade 2 unlocked, capstone pad (Overlord) and orbital gantry (DLC) buildable |

### Skyforge art states (for art agents)
- construction: 3 frames (foundation slab + crane arms; steel frame with half-built hangar roof; cladding going on).
- idle: 6 module bays with closed doors, rotating radar mast, two aircraft parked on the apron, beacon lights off.
- producing: the producing module's bay doors slide open, welding sparks and gantry arm moving, a build-progress light strip; one animation per module type (flight line, heavy works, recon lab, logistics dock, capstone pad, gantry).
- upgrade levels: L1 = base look; L2 = extra hangar wings and a second radar mast, brighter apron markings; L3 = ring of landing lights, armored roof plates, big painted H and dome over the dev lab.
- launch: a runway catapult sequence: an aircraft rolls, a launch rail flashes, a vertical-lift pad raises and a VTOL lifts off (2 variants: jet catapult, VTOL lift).
- plus damaged (smoke, one broken hangar door) and destroyed (collapsed roof, fire) for gameplay.
- Visual: same Human A paint and markings, stealth-military dark panels, almost no glow; footprint 24 m core + module wings. Distinct from a_airfield (flat runway apron): vertical hangars, gantry cranes, dev-lab dome.

## Overlord vs CONDUCTOR (a_g71_conductor, content/g71/defs_g71_fires.json:67)
| | CONDUCTOR (VERIFIED) | New Overlord (design) |
|---|---|---|
| Frame | 7.1 m single-rotor heli (content/g5/air.json:1125) | 29.3 m flying fortress, no main rotor, catamaran hull with 4 ducted-fan pods |
| hp / pop | 1600 / 6 | 4800 / 12 |
| Weapons | chin rotary rail (46 dmg, cd 0.35, rng 9), side cannon, missile cells, laser CIWS | 8 stub-wing stations (2 four-rail AT launchers = 8 missiles, 2 x 19-tube rocket pods, 2 four-tube AA pods, 2 tip AAM), 10 gun mounts (chin twin 30 mm, dorsal 35/20 mm, ventral 30 mm x2, door guns x4, ramp gun), 2 CIWS, 2 laser turrets, 6 flare/chaff banks; NO howitzer, NO railgun (LEDGER 16:18) |
| Drone wing | YES, Loyal Wingman drones (a_g71_wingman, content/g71/defs_g71_fires.json:95; conductor71 role wingman :119; sim/systems/conductor71.gd:12-13, :399): separately built, lp_only 1-pop drones fielded alongside the gunship (INFERRED separately built: the wingman has its own def and hangar pad) | deck-launched and auto-replenished wing of up to 6 active g71_ucav (content/g71/defs_g71_fleet.json:119), one every 6 s, recall; not a separately built escort (DESIGNER_DEFAULT) |
| Air aura | none (VERIFIED: no aura in its def) | radius 14 tiles: friendly aircraft +15% damage, +10% speed, +2 hp/s |
| Production | lp_only (Last Protocol), no production entry | Skyforge capstone pad (28 m), one per player |

The real difference: not 'has a drone wing' but how it is run. Overlord = one deck-launched, auto-replenished g71_ucav wing + a 14-tile friendly-air aura + the Skyforge capstone pad + 29.3 m vs 7.1 m; CONDUCTOR = a Last Protocol-only command gunship whose wingmen are separate units.

## NOT in the design (flagged)
- Orbit layer (out of scope per GOAL.md): DLC units are designed as atmosphere units with space-expansion gating only.
- impl NEW (no code exists): Spindle wide GPR underground scan, Pathmaker pad-kit drop and flying deck, Ravager tube salvos, Overlord aura / drone wing / multi-weapon fire, Veil escort shield, mode switching (aw_modes), domes, pods, drop-pods, and every aw_ability; they are the handoff list for the coding agents.
- Code change needed: sim/systems/airfield.gd `size_m` / `size_m_of` (:606-621) must read the unit def's `size_m` before the lz_size x 4 m fallback. Until then in game sizes are: Zenith 31.8 -> 12 m (lz_size 3), Meteor 22.2 -> 8 m, Pathmaker 17.6 -> 12 m, Mantaray 13.0 -> 8 m, Flail 12.7 -> 8 m (sizes as measured by designer4), and `Airfield.pad_fits` (:593-603) would let these VTOLs land on pads narrower than drawn (review F6).
- Code change needed: nothing reads `aw_upgrades` or `aw_levels` (impl NEW); the capstone pad is a 0-slot airfield (UNVERIFIED that Airfield field registration accepts it).
- Retiring the old a_overlord (`replaces`) is a code change for the handoff.

## Audit result (check 1; LEDGER 2026-12-10 13:10 PT F5 orch ruling: NO change to the audit script or its bar)
- Latest run (M4 sync, designer3): `evidence/m4/sync_audit.log`: `CORE_GAMEPLAY_DEFS 28`, `ORPHANS 0`, `ROLE_GAPS 8`, 0 `Content:` lines, exit 4 (command in the designer3 report). M1 runs: `evidence/m1/audit_fix2.log`. Earlier: `audit.log` (first run, no exit line), `audit_after_orch_edit.log` (after orch moved upgrades/size_m; no `exit=` line), `audit_without_airwing.log` (baseline).
- Report format per the ruling: ORPHANS 0 and 0 `Content:` errors for the new defs. `CORE_GAMEPLAY_DEFS 28` after the M4 sync (20 units + 8 buildings, `ORPHANS 0`, `ROLE_GAPS 8`; was 33 with 25 units).
- The non-zero exit code is NOT from the air wing. It comes only from (a) the 8 human_a role gaps, identical in audit_without_airwing.log (infantry -> rifle_squad and antitank -> at_team at stages 7-10 have no def; content/factions.json:25-26), and (b) the G10 script's `core_gameplay_defs < 60` bar (tools/g10_roster_audit.gd:43-44; same bar at tools/aw_roster_audit.gd:63-64), sized for Shadow Coalition's core roster (61 x_ ids listed; bar = 60); this roster has 28 and cannot reach it. Each condition overwrites `code` (2 for <60, 3 for orphans, 4 for role gaps; the last wins), so the exit is 4 now and would be 2 if the role gaps were fixed; it can never be 0.
- The bar is not weakened, skipped or narrowed. The audit script differs from tools/g10_roster_audit.gd only in the id list and the six shadow_coalition -> human_a literals (evidence/m1/audit_diff.log). The exit code stays visible in every report. FLAGGED TO OWNER by orch for confirmation.
- Environment-only errors: the missing GDExtension res://bin/rts_core.gdextension (linux lib not built).

- M4 sync note on Nightjar: the audit script rejects a unit with no weapon (`bad_weapon`, tools/aw_roster_audit.gd:145-146), so the unarmed Nightjar carries `aw_nightjar_ping`, a 0-damage sensor-ping slot (evidence/m4/sync_audit.log first run: `a_aw_nightjar:bad_weapon:` when the weapon was simply removed).
