# UGV Fleet + UGV Works: research brief

Written 2026-12-10, before any spec or art, at Logan's request. Every design choice later in the spec cites a line here.
Each item has a tag:
- **[REAL]** is fielded or proven in combat.
- **[DEMO]** is a prototype or trade-show integration, 2023–2026.
- **[FUTURE]** is a game extrapolation from DEMO tech, one step ahead of the real world.

## 1. The light / medium / heavy family is a real concept
- **[REAL] The US Army RCV program** planned three variants: Light, Medium and Heavy.
  - Light (RCV-L) was a sub-10 t "scout/escort" and expendable. QinetiQ's prototype is about 7 t.
  - Medium (RCV-M) was 10–20 t, "durable", and more survivable than the Light.
  - Heavy (RCV-H) was non-expendable, "as survivable as a crewed system".
  - In 2024 the Army collapsed the three into one common chassis. In 2025 it reportedly halted the program. Sources: CRS IF11876 (2021–2025 editions), Breaking Defense 2020-11.
  - **Design use:** the weight classes follow the original RCV logic. Light drones are cheap and expendable, Medium drones are durable, and Heavy drones are near-crewed survivability, with cost and HP scaled to match. Our future-war setting keeps all three, which the real Army did not.

## 2. Real reference platforms (weapon fits; sizes superseded by §2b)
> The Light / Medium / Heavy labels and the tile lengths in this table are the v1 mapping. Since the owner's size rule (I14), the game hulls follow §2b: L = Lyut/TerMIT class, M = THeMIS class, H = Mission Master class. Ripsaw and Type-X remain here only as evidence for which weapons fit a robot hull.
| Class | Real reference | Mass | Size L×W×H | Speed | Armament seen |
|---|---|---|---|---|---|
| Light | Milrem THeMIS [REAL, in service with 16 countries incl. Ukraine] | 1.63 t | 2.4×2.0×1.15 m | ~20 km/h | 7.62/12.7 MG, 40 mm AGL, 30 mm, ATGM, 6× loitering munitions |
| Medium | Textron Ripsaw M5 (RCV-L/M) [DEMO] | 7.5 t (L) / 10.5 t (M) | 5.94×2.67×1.51 m (M) | 40+ mph (L) | 30 mm Mk44 + coax, CROWS-Javelin, anti-aircraft, C-UAS; armor vs 12.7 mm, add-on armor up to 20 t |
| Heavy | Milrem Type-X [DEMO] | 12 t | 6.0×2.9×2.2 m | 80 km/h road / 50 off-road | 25–50 mm cannon, Javelin/MMP/Akeron LP ATGM, tethered drone; STANAG 4569 level 4 |

Sources: Wikipedia THeMIS and Type-X, Textron Ripsaw M5 datasheets (2019–2026), Milrem product pages.
**Design use (v1, superseded by §2b):**
- At 4 m per tile, UGV-L is about 0.6 tile long (THeMIS class).
- UGV-M is about 1.5 tiles (Ripsaw class).
- UGV-H is about 1.5 tiles long but taller and wider (Type-X class).
- The game already has `a_ugv` / `g71_ugv_mg`, which are THeMIS models. The new light hull must look clearly different from them.

## 2b. Smaller than a tank (owner rule, added 2026-12-10)
The owner ruled that none of the drones may be tank-sized. Each game size is a design choice ([D]) placed in the class of these real robots. The game's own Human A MBT sprite and its `mbt` radius 0.7 are the in-game "tank" comparison. The size references became:
- **[REAL] L, Ukraine's Liut (Lyut):** gross weight 330 kg (Militarnyi). Ukraine's TerMIT is a low-profile tracked UGV that carries 300 kg and mounts 12.7 mm or Mk-19 modules (Kyiv Independent, ITC).
- **[REAL] M, Milrem THeMIS:** 2.4×2.0×1.15 m, 1.63 t (section 2).
- **[DEMO] H, Rheinmetall Mission Master CXT2:** 3.16×2.25×1.53 m, 2,636 kg. The Mission Master XT is 3.72×2.57 m.
- **Design use:**
  - The game hulls are L 1.6 m, M 2.4 m and H 3.5 m.
  - The old Ripsaw (5.9 m) and Type-X (6 m) references are dropped as size targets. They stay only as weapon-fit evidence.
  - No 50 mm gun. THeMIS already carries a 30 mm R400S station at 1.6 t, so 30 mm is the heaviest cannon.

## 3. Anti-infantry role (Picket)
- **[REAL] Ukraine's "Lyut" (Fury)** uses a 7.62 mm PKT with 360° cameras, has about 800 m effective range, and was approved for service in March 2025. It works as a suppression point that lets other units maneuver.
- **[REAL] The "Droid TW-12.7"** used a 12.7 mm MG to stop a night assault and destroyed an MT-LB with its troops (Dec 2025).
- **[REAL] Ukrainian twin-rifle turrets** are cheap enough to mass-produce. Frontline's Burya turret puts a 40 mm Mk19 AGL on THeMIS. Sources: https://mod.gov.ua/en/news/frontline-units-test-new-robotic-turrets-armed-with-assault-rifles , https://www.unmannedairspace.info/?p=36087
- **[REAL] Ukraine's UGV scale:** more than 25,000 missions in August 2026 alone, and more than 200 manufacturers. Sources: https://united24media.com/war-in-ukraine/ukraine-is-giving-its-ground-robots-some-wild-defenses-against-russian-fpv-drones-24144 , https://foreignpolicy.com/2026/04/13/russia-ukraine-war-drones-ground-robots-ugvs/
- **Design use:**
  - Weapon tiers go 7.62 MG, then 12.7 HMG, then 40 mm airburst AGL.
  - Picket's role is suppression: it pins infantry so others can maneuver.
  - The heavy Picket can damage light vehicles (the MT-LB precedent).

## 4. Anti-air role (Skyward)
- **[DEMO] THeMIS with a Stinger 4-pack** on Moog's launcher, at DSEI 2025 (M-SHORAD concept).
- **[DEMO] Rheinmetall Mission Master CXT** with a Skyranger 762 gun station (DSEI 2025). Source: https://www.janes.com/defence-intelligence-insights/defence-news/defence/rheinmetall-showcases-mission-master-ugv-with-compact-skyranger
- **[DEMO] ARX Gereon with Vigil + Mark 1 interceptors.** Each missile is under 2 kg and engages under 2 km (DVD 2026). The Gereon has also been shown with the Dedrone Defender 2 EW payload (AUSA 2025). Sources: https://www.armyrecognition.com/news/army-news/2026/gereon-ugv-mounts-vigil-launcher-and-mark-1-missile-for-crewless-mobile-air-defense-with-uk-forces , https://armyrecognition.com/news/army-news/2025/ausa-2025-arx-robotics-combat-gereon-ugv-teams-with-dedrone-defender-2-for-counter-drone-missions
- **[DEMO] Forterra MESA with a 10-cell HAL10 VESPID** counter-drone launcher (AUSA 2026).
- **[DEMO] DOK-ING Komodo + Mangart 25 AD turret** (SIDEC 2025). Source: https://armyrecognition.com/news/army-news/2025/croatia-and-slovenia-unveil-komodo-ugv-with-mangart-25-ad-turret-to-counter-drones
- **[DEMO] Aurelius "Archimedes" directed-energy C-UAS laser** mounted on an American Rheinmetall UGV (AUSA 2026).
- **[REAL] AeroVironment LOCUST 20 kW laser** on the JLTV, delivered to the US Army.
- **Design use:**
  - Skyward-L is a gun and EW jammer, against small drones.
  - Skyward-M carries interceptor missile pods plus a gun.
  - Skyward-H is a radar node with long-range missiles.
  - **[FUTURE]** The tier-3 weapon is a compact laser. It's real on bigger vehicles and only a demo on UGVs, so the game puts it one tier up.

## 5. Anti-armor role (Breaker)
- **[REAL/DEMO] THeMIS with Javelin,** fired on the move (Kongsberg, DSEI). THeMIS has also been shown with MBDA Brimstone, which uses radar plus semi-active laser guidance. Source: https://www.fie.undef.edu.ar/ceptm/?p=4455
- **[DEMO] Type-X with MBDA Akeron LP and the RFHunter direction finder** (2025).
- **[DEMO] THeMIS / Type-X with UVision Hero-120 loitering munitions:** up to 6 canisters, about 40 km and about 1 hour of flight, with an anti-tank warhead. EDGE has shown THeMIS with HUNTER 2-S swarming munitions. Sources: https://www.joint-forces.com/?p=36336 , https://asiapacificdefencereporter.com/posts/milrem-robotics-unveils-ugv-equipped-with-hunter-2-s-swarming-drones
- **[DEMO] Ripsaw M5 with the MCT-30 turret** (30/40 mm Bushmaster) and CROWS-Javelin.
- **Design use:**
  - Breaker-L is an ATGM ambusher.
  - Breaker-M has a 30 mm cannon plus ATGM.
  - Breaker-H has twin ATGM pods plus a 30 mm cannon (v1.1: no 50 mm).
  - **[DEMO→game]** A tier-3 loitering-munition pod gives indirect top-attack.
  - The deploy/brace animation (asked for in the interview) fits firing ATGMs from a halt.

## 6. Control link and EW (the core drone rule)
- **[REAL] Uran-9 in Syria:** the claimed control range was about 2.8 km, but the real range was 300–500 m among low buildings. There were 17 short losses of control (up to 1 min) and 2 long ones (up to 1.5 h). The command truck had to stay within about 400 m. (Russian MoD researcher Anisimov, 2018.)
- **[REAL] Fiber-optic UGVs (Ukraine, Brave1, 2025):** they can't be jammed, but the cable snags on obstacles. One example, Bambetel, falls back to a radio relay through a Mavic drone if the fiber breaks.
- **[REAL] The Murakha UGV** has multiple control channels and works under EW. Source: https://kyivindependent.com/ukraine-approves-new-ground-robots-to-relieve-infantry-strained-by-mobilization-crisis/amp/
- **[REAL] Airborne relay pods and robot relay nodes** extend UGV control range (DTIC / SPAWAR, 2004).
- **[REAL] DARPA SubT:** robots dropped Wi-Fi "breadcrumb" mesh nodes to keep their link underground. Team CERBERUS's carrier robots each held 4 nodes.
- **Design use:**
  - The link range comes from the lab, the garage and relays, with line-of-sight loss in towns.
  - Jamming causes brief losses of control.
  - Upgrades: a fiber-optic spool (immune to jamming, but limited range and the cable can snag), a relay drone, and a mesh radio.
  - Remote deploy through UNDERSTRIKE tunnels uses breadcrumb relay nodes, which ties straight into the bunker network.

## 7. Autonomy, human control and swarming
- **[REAL] Milrem MIFIK:** follow-me, waypoint navigation, obstacle detection with auto-stop, and return-home.
- **[REAL] US policy, DoDD 3000.09 (2023):** weapons must allow "appropriate levels of human judgment over the use of force."
- **[DEMO] DARPA OFFSET:** swarms of up to 250 air and ground robots, run through a human-swarm interface.
- **[DEMO] The RCV effort** worked toward one operator controlling several vehicles.
- **Design use:**
  - Autonomous mode (when the link is lost) means the drone finishes its current move, then returns home or holds. It fires only in self-defense and with a reduced hit chance, which mirrors the human-judgment rule.
  - Swarm bonus: drones of the same role share targeting data, so accuracy and sight go up with the number of drones nearby.

## 8. Survivability
- **[REAL] FPV drones are the UGV's main predator.** Units avoid daylight runs. Ukraine fits net-firing defenses (Mangal) and cages.
- **[REAL] Trophy APS** has been upgraded for top-down drone threats.
- **[REAL] Iron Fist Light Decoupled** is sized for light and medium vehicles.
- **Design use:**
  - Armor upgrades go cage/net kit, then reactive tiles, then hard-kill APS (UGV-M and UGV-H only).
  - Light drones stay fragile, which matches the expendable logic in section 1.

## 9. Power and mobility
- **[REAL]** THeMIS is a hybrid. Hybrid military vehicles offer silent electric drive and silent watch: the eJLTV runs about 30 min on electric power, with lower thermal and acoustic signatures.
- **Design use:** the mobility tier 2 upgrade is "Silent Drive". A short electric burst gives a lower detection radius. The ramp-launch speed burst uses the same battery.

## 10. Factory (UGV Works) and garage (UGV Bay)
- **[REAL] Arsenal-1's published rendering** shows a grey building with solar panels on its roof (Business Insider via AOL: https://aol.com/palmer-luckeys-startup-anduril-raises-142725000.html). This is the source for the Works' solar roof.
- **[REAL] Anduril Arsenal-1 (Ohio)** is a "hyperscale", software-defined plant that builds many autonomous product types on reconfigurable lines from one software stack.
  - Building 1 has about 866,000 sq ft of production space.
  - Production began in 2026.
  - The products are designed for modularity and mass production.
- **[REAL] Ukrainian combat UGVs** have held a position for 45 days, with maintenance and reloading every 48 h.
- **[DEMO] Autonomous battery hot-swap hubs** service a rover in under 2 minutes (planetary-fleet prototype, 2024). Patented robotic service stations swap fuel tanks and batteries with an arm. Sources: https://arxiv.org/abs/2401.08497 , https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/9873408
- **[DEMO] iMUGS:** THeMIS deployed from a Boxer APC and teamed with a tethered drone. Source: https://www.edrmagazine.eu/milrem-robotics-demonstrates-off-road-autonomy
- **Design use:**
  - The UGV Works line is modular and software-defined. L2 retools faster, and L3 adds a second line, as Arsenal plans to add buildings.
  - The UGV Bay's repair and rearm bay uses a robot arm for a battery hot-swap plus an ammo cassette swap.
  - Ramp launch is the bay's marsupial-style quick deploy.
  - **[FUTURE]** The tunnel deploy (drones driving out at UNDERSTRIKE exits, with breadcrumb relays laid behind them) is a game extrapolation of SubT tech.

## What this changes from the interview
Nothing you chose conflicts with the research. It adds the following, all flagged in the spec:
- A fiber-optic link upgrade.
- Breadcrumb relay nodes for the tunnel deploy.
- Silent Drive as a mobility tier.
- Cage → reactive → APS as the armor tiers.
- A laser as the tier-3 anti-air weapon, tagged **[FUTURE]**.
- A loitering-munition pod as the tier-3 anti-armor weapon.

## Sources
- CRS IF11876, The Army's RCV Program: https://www.everycrsreport.com/reports/IF11876.html
- Breaking Defense, Meet the Army's future family of robot tanks: https://breakingdefense.com/2020/11/meet-the-armys-future-family-of-robot-tanks-rcv/
- THeMIS: https://en.wikipedia.org/wiki/THeMIS
- Type-X: https://milremrobotics.com/product/type-x-combat and https://en.wikipedia.org/wiki/Type-X_(unmanned_ground_vehicle)
- Liut weight: https://militarnyi.com/?p=295830
- TerMIT: https://kyivindependent.com/ukraine-approves-new-ground-robots-to-relieve-infantry-strained-by-mobilization-crisis/amp/
- Mission Master CXT2: https://www.rheinmetall.com/Rheinmetall%20Group/brochure-download/Uncrewed-Systems/D1228e0825-Mission-Master-CXT2-Cargo.pdf
- Mission Master XT: https://www.armyrecognition.com/app94
- Ripsaw M5: https://www.textronsystems.com/sites/default/files/_documents/Ripsaw%20M5_datasheet.pdf
- Lyut: https://www.pravda.com.ua/eng/news/2025/03/18/7503435 and https://defence-blog.com/?p=83541
- TW-12.7 Droid: https://defence-blog.com/?p=88936
- THeMIS + Stinger (Moog/Thales): https://armyrecognition.com/news/army-news/2025/dsei-2025-milrems-ugv-and-moogs-launcher-team-up-for-autonomous-air-defense-on-the-battlefield
- Gereon + Mark 1: https://www.armyrecognition.com/news/army-news/2026/gereon-ugv-mounts-vigil-launcher-and-mark-1-missile-for-crewless-mobile-air-defense-with-uk-forces
- Forterra MESA + VESPID: https://www.armyrecognition.com/archives/archives-defense-exhibitions/2026-archives-news-defense-exhibitions/ausa-2026-news/forterra-mesa-ugv-mounts-10-bay-hal10-launcher-with-vespid-mk-1-counter-drone-interceptors
- Aurelius laser on a UGV: https://interestingengineering.com/military/directed-energy-weapon-can-neutralize-aerial-threats
- LOCUST on JLTV: https://newatlas.com/military/laser-weapons-mobile-us-army-small-vehicles
- Hero-120 on THeMIS: https://milremrobotics.com/product/themis-combat-with-hero-120
- Type-X + Akeron LP: https://thedefensepost.com/2025/07/10/milrem-robotics-tank-killer/amp/
- Uran-9 Syria: https://taskandpurpose.com/news/russia-uran-9-robot-tank-problems/
- Fiber-optic UGVs: https://www.twz.com/land/unmanned-ground-vehicles-controlled-via-fiber-optic-cables-being-tested-by-ukraine.md and https://www.pravda.com.ua/eng/news/2025/12/24/8013285
- MIFIK autonomy: https://www.edrmagazine.eu/milrem-robotics-demonstrates-off-road-autonomy
- DoDD 3000.09: https://www.esd.whs.mil/Portals/54/Documents/DD/issuances/dodd/300009p.PDF
- DARPA OFFSET: https://www.darpa.mil/research/programs/offensive-swarm-enabled-tactics
- DARPA SubT breadcrumbs (CERBERUS): https://arxiv.org/pdf/2207.04914
- UAV relay for UGVs: https://apps.dtic.mil/sti/pdfs/ADA429236.pdf
- Ukraine UGVs vs FPV: https://united24media.com/war-in-ukraine/ukraine-is-giving-its-ground-robots-some-wild-defenses-against-russian-fpv-drones-24144
- Trophy vs drones: https://www.twz.com/air/trophy-armored-vehicle-protection-system-gains-new-ability-to-defeat-drones.md
- Iron Fist Light: https://www.army.mil/article/263069
- Silent drive (eJLTV): https://www.twz.com/44014/new-ejltv-hybrid-electric-variant-of-militarys-light-tactical-vehicle-revealed
- Anduril Arsenal-1: https://www.janes.com/defence-intelligence-insights/defence-news/industry/andurils-arsenal-1-facility-aims-to-provide-flexible-capacity-for-defence-production
- Battery hot-swap hub: https://arxiv.org/abs/2401.08497
- 45-day UGV hold: https://www.atlanticcouncil.org/blogs/ukrainealert/ukraines-robot-army-will-be-crucial-in-2026-but-drones-cant-replace-infantry/
