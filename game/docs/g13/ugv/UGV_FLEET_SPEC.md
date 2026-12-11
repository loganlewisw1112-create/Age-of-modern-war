# UGV Fleet + UGV Works: design spec v1.3 (Human A)

Status: v1 was APPROVED by the owner on 2026-12-10. **v1.1 applies the owner's later size rule [I14], v1.2 adds the building detail pass [I15], and v1.3 redesigns the Bay lift and second storey [I16].** All three are in the change log at the end.
Repo baseline: `loganlewisw1112-create/age-of-modern-war` @ `3f228bff`.

**Trace tags.** Every rule carries one of these tags:
- **[I#]** comes from your interview answer number #. The answers are listed at the end.
- **[R§]** comes from that section of the research brief.
- **[D]** is my default. It's open for your review, and the numbers are anchored to existing Human A units in the repo.

All stats use the repo's own scale and fields (`hp`, `speed`, `sight`, `pop`, `cost {credits, salvage, ore}`, `train_time`, weapon `damage/range/cooldown/accuracy`).
Anchor units already in the repo:
- `ifv`: 450 hp, speed 3.6, pop 3, costs 350/150/100, trains in 25 s.
- `mbt`: 1000 hp, speed 2.6, pop 4, costs 600/200/250, trains in 40 s.
- `a_ugv`: 380 hp, speed 3.0, pop 1, costs 260/90/60, trains in 16 s.

---

## 1. Roster: 3 roles × 3 weights = 9 variants  [I1][I2][I3][R§1]
Each name is the weight letter plus the role name [I12]. The light / medium / heavy split follows the US Army's original RCV family logic [R§1]:
- Light is cheap and expendable.
- Medium is durable.
- Heavy is close to crewed survivability.

| id | Name | Role | Unlock | Real-world basis |
|---|---|---|---|---|
| `a_ugv_l_picket` | **UGV-L Picket** | Anti-infantry | L1 core | Lyut / THeMIS-class MG robot [R§3] |
| `a_ugv_m_skyward` | **UGV-M Skyward** | Anti-air | L1 core | THeMIS + Stinger, Gereon + Mark 1, MESA + VESPID [R§4] |
| `a_ugv_h_breaker` | **UGV-H Breaker** | Anti-armor | L1 core | Mission Master-class hull + twin ATGM pods + 30 mm [R§2b][R§5] |
| `a_ugv_m_picket` | UGV-M Picket | Anti-infantry | Lab L2 | TW-12.7 Droid + 40 mm AGL [R§3] |
| `a_ugv_l_skyward` | UGV-L Skyward | Anti-air | Lab L2 | Gereon + Dedrone EW, Skyranger 762 [R§4] |
| `a_ugv_l_breaker` | UGV-L Breaker | Anti-armor | Lab L2 | THeMIS + Javelin, fired on the move [R§5] |
| `a_ugv_h_picket` | UGV-H Picket | Anti-infantry | Lab L3 | Heavy hull with twin HMG + AGL [D] |
| `a_ugv_h_skyward` | UGV-H Skyward | Anti-air | Lab L3 | Radar node + long-range missiles; the laser comes at tier 3 [R§4] |
| `a_ugv_m_breaker` | UGV-M Breaker | Anti-armor | Lab L3 | THeMIS + Javelin / R400S 30 mm [R§2][R§5] |

The L2 and L3 split is [D]. L2 opens the cheaper variants that sit closest to the core trio, and L3 opens the heavy ones.

### 1a. Hull scale  [I14][R§2b]
All three hulls are far smaller than a tank. The verifier measures each drone's drawn width against the game's own MBT sprite: L at most 45%, M at most 60%, H at most 75% (measured: 40%, 54%, 71%). Scale is 4 m per tile. The game sizes are design choices [D] placed in the class of the real robots listed.

| Hull | Real reference | True size L×W | Footprint radius | Silhouette notes |
|---|---|---|---|---|
| L | Class of Ukraine's Lyut (330 kg gross) and TerMIT tracked robots (no published dimensions found; size is [D]) | **1.6 × 1.3 m** | 0.25 | Small wedge body bridging two track pods, nose sensor bar, cyclops mast. Under soldier height. |
| M | Milrem THeMIS (1.63 t, 2.4×2.0×1.15 m) | **2.4 × 1.7 m** | 0.4 | Low wedge hull over band tracks, flat mission deck, gunmetal glacis. Must read as **different** from the existing `a_ugv` / `g71_ugv_mg` THeMIS models, through the wedge hull, skirts and optics. |
| H | Rheinmetall Mission Master CXT2 (3.16×2.25×1.53 m, 2.6 t) / XT (3.72×2.57 m) | **3.5 × 2.2 m** | 0.5 | Armored box hull with appliqué blocks, full skirts, engine deck. It's a drone, not a tank: no tank gun. |

For comparison, Human A's `mbt` has radius 0.7 and `ifv` has 0.6. Every new hull is smaller.

**Look [I10]:** a blend of a realistic near-future UGV, Juggernaut-family armor plating and color, and sharp sci-fi optics, with high detail.
- **Shared Human A identity:** a team-color stripe on the mast and nose.
- **Glowing optic:** cyan in the link-OK state, amber in autonomous mode.
- Models are drawn in design units and built at true size by a uniform factor (L 0.64, M 0.62, H 0.58), so their detail keeps its proportions.

### 1b. Stats [D, re-anchored for the smaller hulls, v1.1]
| id | hp | armor | speed | sight | pop | radius | cost (cr/salv/ore) | train s | weapon(s) (main / aux) |
|---|---|---|---|---|---|---|---|---|---|
| a_ugv_l_picket | 190 | light | 4.0 | 10 | 1 | 0.25 | 140/55/20 | 11 | ugv_mg762 |
| a_ugv_m_picket | 400 | light | 3.6 | 10 | 1 | 0.4 | 260/100/50 | 17 | ugv_hmg127 / ugv_agl40 |
| a_ugv_h_picket | 640 | medium | 3.2 | 10 | 2 | 0.5 | 420/160/120 | 26 | 2× ugv_hmg127 / ugv_agl40 |
| a_ugv_l_skyward | 180 | light | 4.0 | 12 | 1 | 0.25 | 160/65/30 | 12 | ugv_cuas_gun + EW pod |
| a_ugv_m_skyward | 380 | light | 3.6 | 12 | 1 | 0.4 | 300/120/70 | 19 | ugv_interceptor / ugv_cuas_gun |
| a_ugv_h_skyward | 620 | medium | 3.1 | 16 | 2 | 0.5 | 460/180/160 | 28 | ugv_lr_sam / ugv_cuas_gun + radar |
| a_ugv_l_breaker | 180 | light | 3.8 | 10 | 1 | 0.25 | 180/65/50 | 13 | ugv_atgm_lt (brace) |
| a_ugv_m_breaker | 400 | light | 3.5 | 10 | 1 | 0.4 | 320/130/100 | 20 | ugv_atgm / ugv_ac30 |
| a_ugv_h_breaker | 660 | medium | 3.1 | 10 | 2 | 0.5 | 480/190/170 | 28 | 2× ugv_atgm salvo / ugv_ac30 |

**Anchor logic:**
- M sits next to the existing THeMIS-class `a_ugv` (380 hp, pop 1, 260 credits).
- L is under it: the cheap, expendable class [R§1].
- H stays well below the IFV's and MBT's survivability, since it's a drone, not a tank.
- All 9 take `energy: true` and `leaves_wreck: true`.

### 1b-2. Other defaults not covered by a table above [D]
These values appear in `content/defs_g13_ugv.json` and are flagged here so the data file holds nothing the spec doesn't:
- **UGV-L Skyward EW pod:** disrupts enemy drones within 4 tiles.
- **UGV-H Skyward radar:** shares air tracks with friendly units (its sight is 16).
- **UGV Works** sight 8. **UGV Bay** sight 8.
- **Global techs (3c):** each takes 60 s to research.
- **Power draw:** UGV Works −80, UGV Bay −20. The Motor Pool draws −40.
- **UGV-H Picket:** `weapon_count` 2 for its twin HMG.

### 1c. New weapons [D, anchored as noted]
| id | class | damage | range | cooldown | acc | flags | anchor |
|---|---|---|---|---|---|---|---|
| ugv_mg762 | small_arms | 9 | 8 | 0.3 | 0.7 | suppress | lmg/hmg in between |
| ugv_hmg127 | small_arms | 12 | 10 | 0.3 | 0.65 | suppress, light-vehicle ok | g5_hmg |
| ugv_agl40 | small_arms | 14 | 9 | 1.2 | 0.6 | splash 1.0 (airburst), infantry ×1.5 | [R§3] Mk19 |
| ugv_cuas_gun | autocannon | 12 | 7 | 0.4 | 0.75 | anti_air_low, anti_drone | heli_hmg / g6_ugv_gun |
| ugv_interceptor | at | 60 | 10 | 2.5 | 0.85 | guided, air_only, anti_air, anti_air_low, anti_drone | g6_manpads 85/10 (smaller missile [R§4]) |
| ugv_lr_sam | at | 80 | 13 | 3.5 | 0.85 | guided, air_only, anti_air(_low/_high) | nv_sam 70/12 |
| ugv_atgm_lt | at | 120 | 11 | 5.0 | 0.85 | guided, requires brace | g6_atgm 130/11 |
| ugv_atgm | at | 130 | 12 | 5.5 | 0.85 | guided, requires brace | g6_atgm |
| ugv_ac30 | autocannon | 18 | 8 | 0.55 | 0.72 | anti_air_low | autocannon 16/7 |

---

## 2. Drone rules

### 2a. Control link  [I9][R§6]
**Link sources and their radius in tiles:**
- UGV Works: 18.
- UGV Bay: 18, or 24 at Bay L2.
- Comms Tower (existing building): 14.
- Command Vehicle (existing unit): 10.
- Relay node: 8.

**Line of sight:** a drone whose link line passes through buildings or forest loses 40% of the radius. This comes from the Uran-9, whose real range dropped to 300–500 m among low buildings [R§6].

**Jamming:** an enemy EW unit or building in range starts brief link dropouts. Each 5 s window has a 30% chance of a 2–6 s dropout. This is modeled on the Uran-9's 17 short losses of control [R§6].

**Autonomous mode** applies while out of link or during a dropout, and is shown by the amber optic plus the jammed animation [I11]:
- The drone finishes its current move order.
- It only returns fire. It never starts an engagement, which mirrors the human-judgment rule in DoDD 3000.09 [R§7].
- Its accuracy is multiplied by 0.6.
- The swarm bonus is off.
- After 10 s without a link it drives home (MIFIK-style return-home [R§7]) unless it was given a Hold order.

### 2b. Swarm bonus  [I9][R§7]
- Each extra **same-role** drone within 5 tiles that is **linked** adds +5% accuracy and +1 sight to the group. The cap is +3 drones (+15%), or +5 with the Swarm AI global tech.
- The drones share their target list, so all of them can fire at any target one of them sees.

### 2c. Automated building  [I4][R§10]
- **Maintain-a-fleet:** the lab has a target count for each unlocked variant (0–20).
  - When a drone dies and the count falls below target, the lab queues a replacement automatically.
  - Losses, pop cap and resources are all checked, and the lab pauses with a status flag when it's short.
- **Manual queue:** works like any facility queue. Hand-queued items are built before auto-rebuilds.
- **Lines:** L1 has 1 line. L2 runs that line at ×1.35 speed (train time ÷ 1.35). L3 adds a second parallel line.
- **Visible assembly:** each build plays its role's assembly sequence on the line (§4). The finished drone rolls out of the door at the far end.
  - With a UGV Bay attached, it rolls into storage.
  - Without one, it goes to the rally point.

---

## 3. Upgrades

### 3a. UGV Works levels  [I7]
| Level | Cost | Time | Unlocks | Visual |
|---|---|---|---|---|
| L1 (build) | 900/400/200 | 60 s | Core trio, 1 line, link radius 18 | Base hall |
| L2 | 600/250/150 | 45 s | 3 L2 variants, line ×1.35, tier-2 drone upgrades | Second roof bay, cooling stacks, a bigger sensor mast |
| L3 | 900/400/300 | 60 s | 3 L3 variants, second line, tier-3 upgrades, the global techs | Second assembly line, radar dome, energy storage pods |

- UGV Works [D]: 3200 hp, armor `building`, sight 8, `stage_min` 8 [I13], requires `motor_pool`.
- Footprint: 8×5 tiles [I5], placed with the composites loader. The rollout door is on the short end.

### 3b. Role tracks: weapon, armor and mobility, with 3 tiers each  [I8]
Each tier applies to all 3 weights of that role. Tier 1 is available at L1, tier 2 needs L2, and tier 3 needs L3.
Costs are tier 1: 200/80/40, tier 2: 400/160/100, tier 3: 700/280/200, and research takes 30/45/60 s [D].

| Track | Picket (anti-infantry) | Skyward (anti-air) | Breaker (anti-armor) |
|---|---|---|---|
| Weapon T1 | Stabilized mount: +15% accuracy | Radar cueing: +2 range against air | Fire-on-move: brace time −50% [R§5] |
| Weapon T2 | Heavy belts: +20% damage, +50% ammo | Dual-seeker interceptors: +20% damage | Tandem warhead: +25% damage against heavy armor |
| Weapon T3 ★ | Airburst AGL pod on every Picket (L adds one) [R§3] | **[FUTURE] Compact laser turret:** infinite ammo, 3 dmg per 0.2 s against air_low and drones, range 7 [R§4] | Loitering munition pod: ability to launch 2 munitions, range 20, top-attack, 90 s recharge [R§5] |
| Armor T1 | Cage/net kit: −30% damage from drones and top-attack hits [R§8] | same | same |
| Armor T2 | Reactive tiles: +20% max hp | same | same |
| Armor T3 ★ | Light hull gets smoke and decoys (one free miss per 20 s). M and H hulls get **hard-kill APS**, which intercepts 1 rocket or ATGM per 12 s [R§8] | same | same |
| Mobility T1 | Band tracks: +10% speed | same | same |
| Mobility T2 | Silent Drive ability: 15 s on electric, detection radius halved, +10% speed, 60 s recharge [R§9] | same | same |
| Mobility T3 | Autonomy kit: autonomous-mode accuracy ×0.8 instead of ×0.6, plus follow-me formation [R§7] | same | same |

**★ marks tier-3 upgrades that show on the sprite [I8].** To cap the art, only Weapon T3 and Armor T3 are visible. Each is drawn as an **overlay layer** on the same cells and pivot as the base sheets (idle, move and fire), so there are no 4× full re-renders.

### 3c. Rare global drone techs (3, each needs UGV Works L3)  [I8 "some rare option 4"]
| Tech | Cost | Effect | Basis |
|---|---|---|---|
| Mesh Relay Network | 1200/500/300 | Every linked UGV becomes a relay node (radius 6), so links can chain | Robot relay nodes [R§6] |
| Fiber-Optic Spool | 900/400/250 | Toggle per drone: jam-immune within 12 tiles of its spawn source, then the link ends. A 5% chance per 10 tiles of rough terrain to snag the cable and break the link | Ukrainian fiber-optic UGVs [R§6] |
| Swarm AI Targeting | 1500/600/400 | Swarm cap goes from 3 to 5, and shared targets get +10% accuracy | DARPA OFFSET [R§7] |

---

## 4. UGV Bay (garage module)  [I5][I6]
- **Placement:** one Bay per UGV Works, 4×5 tiles. It snaps to the rollout end, so the combined footprint is 12×5.
- **Stats [D]:** 1800 hp; costs 400/180/80; builds in 30 s; requires a UGV Works.
- **Storage:** finished drones from the line drive in. Light drones take 1 slot, medium 2 and heavy 3.
  - The Bay holds 12 slots at L1 and 44 at L2 (12 ground-floor slots + 32 deck bays; deck bays take L-class drones only).
  - Stored drones are safe from fire until the Bay is destroyed. Then they are ejected at 50% hp.
- **Bay L2 [I6][I16]** costs 500/220/120 and takes 40 s. It adds a **second-storey parking deck** served by an internal vehicle lift, raises capacity from 12 to 44 slots and raises the link radius to 24.

### 4a. Bay L2 deck and lift  [I16]
The owner asked for a complete lift redesign: better function and design, efficient, with an open lift door the drones drive through on the second storey, and room upstairs for as many of the smaller drones as possible [I16].

| Item | Design | Basis |
|---|---|---|
| Deck | Open-sided parking deck on the ground-floor roof: walls on the two far sides, columns and a 1 m parapet on the two camera sides, 3.6 m clear height, roof with machine room, HVAC, relay mast and safety rail. | Multi-storey car-park layout [D] |
| Deck bays | **32 nose-out bays**, 1.5 m wide × 1.8 m deep, for L-class drones only (L hull 1.6 × 1.3 m, section 1a). Four columns of 5 / 7 / 9 / 11 bays off two 2.4 m drive aisles plus a cross aisle. Every bay opens straight onto an aisle (no tandem parking), so any drone can leave without moving another. M and H hulls (2.4 m and 3.5 m) do not fit a deck bay and keep to the 12 ground-floor slots. | Aisle 2.4 m because tracked drones skid-steer on the spot (L diagonal ≈ 2.1 m) [D] |
| Lift shaft | Enclosed steel hoistway inside the footprint at the exit-wall corner (3.9 × 3.8 m). Twin guide rails, counterweight, roof machine room, glazed outer face so the car is visible from outside. | Traction vehicle lift [D] |
| Car | 3.5 × 3.4 m platform with a 3.2 m **turntable floor**. Carries 2 L drones (or 1 M, for moving an M between the ground floor and a deck service visit; M never parks on the deck) per trip. No H: a 3.5 × 2.2 m hull cannot turn on a 3.2 m turntable. Drones board at ground level from the apron / tunnel-hatch side (outer roll-up door on the exit wall) or from inside the Bay (inner roll-up door). The turntable swings them a quarter turn on the way up so they leave nose-first. | Turntable-floor car lifts are used in tight car parks [D] |
| Deck landing door | **3.1 m-wide framed portal, 2.7 m clear width × 2.6 m clear height**, on the camera-facing side of the shaft. Bi-parting leaves retract into the jamb pockets, so the opening is clear when open. Striped jambs, light curtains, call panel, READY/HOLD status bar. It opens straight onto a hatched landing, a queue box and the spine aisle. Open by default at L2. | Owner request [I16] |
| Trip | 6 s per trip, either direction **[D]**. A deck sortie releases ground drones first; deck drones follow down the lift, 2 per trip, and leave through the exit doors. **Drain time:** a full deck (32) needs 16 trips down and 15 empty returns, about 186 s at 6 s per trip. That makes the deck a reserve store, not a fast-sortie rack; the ground floor (12 slots) is the fast-sortie stock. If that is too slow, the alternatives are a faster trip [D] or a second car. Owner call. | [D] |


| Capability | Available | Behavior | Basis |
|---|---|---|---|
| **Sortie button** [I6] | L1 | Send all stored drones, or one role, to the rally point. Doors cycle and drones leave in role groups. | [D] |
| **Field rearm & repair bay** [I6] | L1 | Drones return home automatically below 35% hp or at 0 ammo (toggle). Service arms swap the battery and ammo cassette in 8 s, then repair 20 hp/s. There are 2 arms at L1 and 4 at L2. | Hot-swap hub under 2 min, 48 h service cycle [R§10] |
| **Ramp launch / speed burst** [I6] | L2 | The front ramp extends. Drones that leave in a sortie get +60% speed for 6 s. | Marsupial deploy [R§10], Silent Drive battery [R§9] |
| **Remote deploy via tunnels** [I6] | L2, and an own UNDERSTRIKE entrance or FOB exists | Pick an exit within 60 tiles. The drones vanish into the hatch; transit takes 20 s plus distance ÷ 3 s. They come out with a **breadcrumb relay node** (link radius 8 for 90 s), so they're linked on arrival. | DARPA SubT breadcrumbs [R§6][R§10], tagged **[FUTURE]** |

---

## 5. Art and animation list (M3 scope)
Pipeline: the house G12/G13 mesh pipeline (`tools/art/g7_cn_mesh.gd` meshes, rendered in Godot headless) with 8 facing rows for ground vehicles (house fact `rb.rows8`). Every sheet gets a @2x version and a team mask.

### 5a. Each of the 9 drones  [I10][I11]
| State | Frames × rows | Note |
|---|---|---|
| idle | 4 × 8 | Optic pulse, antenna sway |
| move | 6 × 8 | Track links cycle, hull bob |
| fire | 4 × 8 | Muzzle or missile flash + recoil; one sequence per weapon |
| deploy / brace | 6 × 8 | Breaker: lowers and spades. Skyward: launcher or radar goes up. Picket: stabilizers drop. |
| jammed / autonomous | 4 × 8 | Antenna flicker, optic goes amber, track jitter |
| ramp launch | 6 × 8 | Dust plume + speed streaks |
| repair / rearm in bay | 6 × 2 | Only the 2 facings that match the bay's service lanes |
| destroyed | 6 × 8 + wreck 1 × 8 | |
| overlay: Weapon T3 | idle, move, fire on the same grid | |
| overlay: Armor T3 | idle, move, fire on the same grid | Drawn as the full fit a T3 hull carries: the T2 reactive tiles plus the T3 item (smoke/decoy launchers on L, hard-kill APS panels and launchers on M/H) |

### 5b. UGV Works, fixed iso orientation  [I5][I7][I11]
- Construction: 8 frames.
- Idle ambient loop: 6 frames each for L1, L2 and L3.
- Assembly line, one sequence per role: 12 frames each, drawn as overlay layers on line 1 and line 2. The steps are chassis, tracks, turret or payload, paint/QC scan, then roll-off.
- Level-up transformations: L1→L2 and L2→L3, 10 frames each (scaffolding and crane).
- Damage at each level: damaged, a 6-frame burning loop, and ruin.

### 5c. UGV Bay  [I6][I11]
- Construction: 8 frames.
- Idle: L1 and L2.
- Doors open and close: 6 frames.
- Ramp extend: 6 frames.
- Second-story build: 10 frames.
- Vehicle lift (L2) [I16]: 6 frames. Two L drones ride up on the turntable car: board at ground (apron door open), doors close, car rises while the turntable swings, arrives, deck door opens and the drones drive out onto the landing. Play reversed for a ride down. Idle L2 shows the car parked up with the deck door open.
- Tunnel hatch: 6 frames.
- Service arms: 6 frames.
- Damage: damaged, burning and ruin, for L1 and L2.

### 5c-2. Building detail pass  [I15][R§10]
The owner asked for intricate, realistic details on both buildings [I15]. Each item is a kind of equipment that real factories and vehicle depots use. Items with a specific real-world reference cite it. Items that move are animated in the idle loops.

**UGV Works:**
| Area | Details |
|---|---|
| Outer skin | Ribbed metal cladding and a concrete plinth on the camera-facing end. Downpipes, wall-pack lights and CCTV cameras. A personnel door with awning, exit sign and steps. Cladding ribs and fire-hose cabinets along the gallery parapet. |
| Apron | Painted green pedestrian walkway and yellow bollards. A parts-delivery area with pallets and crates, track-belt rolls and a parked forklift. Lane chevrons out of each rollout door. |
| Transformer yard | Two transformers with cooling fins and bushings, a fence and a hazard plate. This is where the line's power draw comes from. |
| Roof plant | A solar array (Anduril Arsenal-1's renderings show a solar roof [R§10]). HVAC units whose fans turn, exhaust fans, a roof hatch, a safety rail and lightning rods. |
| Inside | High-bay lights. Cable tray and electrical cabinets with status LEDs, tool boards and a team banner. Parts racks holding track sets, hull plates and turret modules. A painted AGV lane with an automated guided vehicle that shuttles track sets to the line (animated). |
| Robot cells | Each station on each built line has yellow mesh safety guarding on posts, plus an operator panel with screen, e-stop and stack light. |

**UGV Bay:**
| Area | Details |
|---|---|
| Exit wall | Ribbed cladding and painted bay numbers 1 and 2 over the doors. Red/green traffic lights beside each door (green when open). Wall packs, CCTV, and a personnel door with exit sign. |
| Apron | Two charging pedestals with cable loops and pulsing status lights (hybrid drones [R§9]). Bollards, a drainage grate, a hydrant, and a wash-down arch with spray nozzles and a mist puff in idle. |
| Service side | Inspection-pit grates under every service spot, tool chests, and a battery-cassette rack whose charge lights blink (the hot-swap rearm of [R§10]). Ammo lockers with hazard diamonds. |
| Roof | A link relay mast (the Bay is a link source, spec 2a), taller at L2. HVAC and a safety rail. |
| L2 | An external stair with handrail up to the second-storey deck. The deck has painted aisles, white bay lines, direction arrows, a hatched lift landing and queue box, soffit lights, a service niche with fast chargers and a battery cabinet, and up to 32 parked L drones. The lift shaft has a glazed outer face, roof machine room with status light, LIFT plates, and the landing portal described in section 4a. |

### 5d. Effects (delivered as `art/fx/`, 1x + @2x, `ugv_fx_manifest.json`)
- Interceptor launch and burst.
- Laser beam (a tier-3 [FUTURE] item).
- Loitering munition launch.
- APS intercept flash.
- 40 mm airburst.
- Breadcrumb relay node blink.

---

## 6. Repo integration notes (for the coding agent; out of scope this run)
- New defs go in `content/g13/defs_g13_ugv.json` (units, weapons, production, research), in the same shape as `content/g12/defs_g12_catalog.json`.
- New art group: `assets/art/g13_ugv/` with `ugv_manifest.json`.
- Generators: `tools/art/g13_ugv_models.gd`, `g13_ugv_sheet.gd`, `g13_ugv_works.gd`, `g13_ugv_fx.gd`, `g13_ugv_verify.py`.
- `factions.json` `human_a.stage_unlocks["8"]` gets the additions `a_ugv_works`, `a_ugv_bay` and the core trio.
- **Open question for the owner:** the existing `a_ugv` ("Robotic UGV", Motor Pool, Stage 9) and the LP-only `g71_ugv_mg` overlap in role. [D] keeps both untouched.

## 7. Out of scope
- Gameplay code wiring.
- AI opponent usage of the fleet.
- Balance tuning against other factions beyond these anchored first-pass numbers.
- Sound.

## Interview answers (2026-12-10)
- **I1:** 3 combat roles: anti-infantry, anti-armor, anti-air.
- **I2:** One role per weight: light anti-infantry, medium anti-air, heavy anti-armor. Every role also exists in all 3 weights.
- **I3:** The core trio comes first. The other 6 unlock through lab upgrades.
- **I4:** Maintain-a-fleet plus a manual queue, with a visible robotic assembly line.
- **I5:** The lab is 8×5, plus a separately built, attached garage module that stores drones and deploys them fast.
- **I6:** One garage. It upgrades to a second story with better deployment. It has all four of: sortie, ramp launch with speed burst, rearm and repair bay, and remote deploy through UNDERSTRIKE and rally tunnels.
- **I7:** The lab has 3 levels.
- **I8:** Per-role weapon, armor and mobility tracks with 3 tiers, plus a few rare global techs.
- **I9:** Control link with EW weakness, plus a swarm bonus.
- **I10:** The look blends a realistic near-future build, the Juggernaut family, and angular sci-fi, with high detail.
- **I11:** Drone states: deploy/brace, jammed, ramp launch, and repair in bay. Lab sets: an assembly line per role, level-ups, garage operations and damage.
- **I12:** Names use military designations: UGV Works, UGV-L/M/H.
- **I13:** Unlocks at Stage 8, alongside UNDERSTRIKE.

- **I14** (after approval, 2026-12-10): "none of these tracked drones should be tank size - must be smaller."
- **I15** (2026-12-10): "the building and module garage each need intricate and realistic details/functionalities."
- **I16** (2026-12-10): "ugv bay building - the lift to second story needs a complete redeisng - beter functionality and design as well as efficiently capably + a open lift door for the ugv's to drive through on the second story (second story should have room for as many ugvs as possible inside (the smaller ones)".

## Change log
- **v1.1 (2026-12-10, owner rule I14):**
  - Hulls are now L 1.6 m (Lyut/TerMIT class), M 2.4 m (THeMIS class) and H 3.5 m (Mission Master class). They were 2.5 / 5.9 / 6.0 m.
  - Footprint radius is now 0.25 / 0.4 / 0.5. It was 0.35 / 0.6 / 0.75, and the MBT is 0.7.
  - HP and costs are re-anchored lower to match.
  - H Breaker's 50 mm cannon is removed. Its main weapon is now twin ATGM pods and its aux is 30 mm. M and H Breakers now list ATGM as main and 30 mm as aux.
  - `ugv_cannon50` is deleted.
- **v1.2 (2026-12-10, owner rule I15):** adds the building detail pass (section 5c-2). No stats changed.
- **v1.3 (2026-12-10, owner rule I16):**
  - Replaces the external lift tower with an internal shaft and a turntable car, and adds the camera-facing deck landing portal (section 4a).
  - The second storey becomes a 32-bay L-class parking deck. Bay L2 capacity goes from 24 to **44** slots (12 ground + 32 deck).
  - New lift trip time of 6 s [D], with the full-deck drain time stated (about 186 s). The `lift_l2` sequence is redrawn (section 5c).
  - The lift door on the apron side is an open-mesh roller grille under a glazed transom, so the car shows at every point of the ride.
  - Bay fixtures moved clear of the shaft: personnel door, wall pack, battery rack, roof HVAC; the relay mast and roof rail now sit on the deck roof.
