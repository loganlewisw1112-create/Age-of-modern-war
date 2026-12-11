# Air wing research: real-world references for the next concept pass

Author: research agent, 2026-12-10. Scale note: game kit scale is ~9.8 px/m (LEDGER 13:45 owner ruling), so 1 m ~ 10 px.
Labels: **[SRC n]** = fact read in a page I opened this run (list at bottom, "Sources opened"). **INFERRED** = my reasoning or
background knowledge, not read this run. **DESIGN** = my recommendation, not a fact. 45 web calls used; two fetches failed
(DIRCM and Rocket Cargo wiki pages), so topics 5 (seismic) and 7 are weaker. Quotes: none beyond a few words.

Pixel conversions in brackets use 9.8 px/m, rounded.

---------------------------------------------------------------------------------------------------------------------

## 1. Heavy gunship armament layouts (Overlord)

**What exists**
- AC-130J Ghostrider: 29.3 m long, 39.7 m span, 11.9 m tall [287 px / 389 px / 117 px], eight crew [SRC 1]. Weapons: a trainable
  30 mm cannon and a trainable 105 mm cannon, plus stand-off munitions (GBU-39 SDB, GBU-69 glide munition, AGM-114 Hellfire,
  AGM-176 Griffin) [SRC 1]. Two EO/IR sensor turrets and a mission console form the "Precision Strike Package" [SRC 1].
  Position of the guns (both fire out of the LEFT side of the fuselage, ahead of the wing) is INFERRED from background knowledge; the
  fact sheet I opened does not state it. The point for a top-down view: the big guns are SIDE-firing, a gunship circles a target.
- AH-64 Apache: 17.73 m long, 14.63 m rotor [174 px / 143 px], four stub-wing pylon stations, plus a wingtip Stinger station on Longbow
  variants [SRC 22]. 30 mm M230 chain gun under the forward fuselage with 1,200 rounds [SRC 22]. Pylon loads are Hellfires and Hydra 70
  rocket pods; mission examples: 16 Hellfire (anti-armor), or 8 Hellfire + 38 rockets, or 76 rockets (escort) [SRC 22]. A modernisation
  concept adds a hardpoint under each wing (4 to 6) and shows four-rail launchers carrying 16 Hellfires, with the wings stretched
  but similar in outline [SRC 2]. Nose sensor turret (TADS/PNVS or MTADS) and a Longbow radar dome on the rotor mast [SRC 22].
- Mi-24 Hind: 17.5 m fuselage, rotor 17.2 to 17.3 m, stub wingspan about 6.5 m (varies by variant) [SRC 3] [171 px fuselage, 64 px wing].
  Layout: gunner in front tandem seat, pilot behind and above, a troop compartment with side doors under the engines, retractable
  tricycle gear on most variants [SRC 3]. Chin gun options: 12.7 mm Yak-B rotary in a chin turret (1,470 rounds), or a fixed 30 mm
  GSh-30K [SRC 3]. Wing: 4 pylons plus 2 wingtip stations on standard versions, outer pylons on the night versions carry 8 ATGMs
  each [SRC 3]. Munitions: S-5/S-8/S-13/S-24 rocket pods, gun pods (UPK-23/GUV), bombs, ATGMs [SRC 3]. The Hind is the real-world
  "gunship plus troop carrier" - the closest match to Overlord.
- V-22: 17.5 m long, 25.8 m wide with rotors, 11.6 m rotors [SRC 15]. Armed concepts that actually flew: removable M240/M2 ramp gun,
  an optional retractable belly minigun (GAU-17) and the BAE remote belly turret IDWS (360 kg, used on half the Afghanistan fleet in
  2009 but often flown without); a fuselage pylon carrying ~140 kg of munitions was tested in 2014 [SRC 15]. Lesson: tiltrotor armament
  is light, belly and ramp, and trades off against weight.
- Close-in defence: Phalanx CIWS is 4.7 m tall, ~5.7-6.2 t, a six-barrel 20 mm gun under a barrel-shaped white radome, 1,550-round drum
  [SRC 20]. The land version (C-RAM) sits on a trailer with its own generator, with radar and FLIR [SRC 20]. Remote weapon stations
  generally carry M240/M2/M134D/GAU-19 machine guns, 30-40 mm cannons, grenade launchers [SRC 21].

**Hardpoint capacity heuristic (for a 25-30 m airframe)**
- Attack helicopters ~17.5 m carry 4 pylons + 2 tip stations (Apache, Hind) [SRC 22, 3]. A-10 (16.3 m) carries 11 [SRC 10]. MQ-9
  (20 m span) carries 6 [SRC 30]. F-35 has 6 external + 2 bays [SRC 27].
- DESIGN: a 25-30 m rotor-less or twin-rotor gunship has about 1.5x the Apache length, so 6 stub-wing pylons (3 per side) + 2 tip
  stations is realistic and readable. Each pylon carries ONE visible store type: 4-rail Hellfire/JAGM launcher, 19-tube rocket pod
  (INFERRED size ~0.4 m wide, ~1.8 m long; Hydra 70 is 2.75 in), or a gun pod.

**Visual details that sell realism at top-down**
1. Stub wings with distinct pylon stations, evenly spaced, each carrying a *different readable shape* (4-rail launcher = flat box with
   four small circles on end view, rocket pod = round-nosed tube cluster, gun pod = long thin cylinder).
2. A chin turret with a long single barrel pair, offset to the nose centreline, plus a small sensor ball beside it (Apache nose and
   Hind chin turret layout [SRC 22, 3]).
3. Door guns in the side troop doors (Hind has large side doors [SRC 3]) and a ramp gun at the rear (V-22 [SRC 15]): small barrel + shield
   stubs poking out.
4. Dispenser boxes (chaff/flare) as small dark rectangles on the tail boom / rear fuselage; see topic 7.
5. A belly/dorsal remote turret: low flat dome with a gun and sensor head (Phalanx/RWS look [SRC 20, 21]).
6. Muzzle-blast scorch and ammo-belt feed detail near guns; cartridge-case ejection chute under the sponson (INFERRED).
7. "Avatar" note, real-world logic only: stub-wing pylons, chin turret, door guns, rocket pods are all standard attack-helicopter
   practice (Hind and Apache above). Do not copy any film silhouette; use the pylon counts and gun placement above.

**Named references**
- AC-130J fact sheet: https://www.afsoc.af.mil/About-Us/Fact-Sheets/Display/Article/2547234/ac-130j-ghostrider/
- Apache concept article: https://www.twz.com/new-ah-64-apache-concept-features-bigger-wings-for-more-weapons
- Mi-24 spec: https://old.weaponsystems.net/weaponsystem/FF01 - Mi-24 Hind.html
- AH-64 / V-22 / Phalanx / RWS: https://en.wikipedia.org/wiki/Boeing_AH-64_Apache , .../Bell_Boeing_V-22_Osprey , .../Phalanx_CIWS , .../Remote_weapon_station

---------------------------------------------------------------------------------------------------------------------

## 2. Military airbase realism (Skyforge)

**Dimensions [SRC 6, 7]** (US Air Force facility classes):
- Runway width: fighter 45.7 m (150 ft) [448 px]; B-52 class 91.5 m; C-17 landing zone 27.4 m; C-130 landing zone 18.3 m min (22.9 m
  typical); helicopter strip 22.9 m [SRC 6]. Alternate combat runway: 27.4 m wide, 2,300 m long with 91 m paved overruns at each end
  [SRC 6]. Shoulders 15.2 m (Class A) to 60 m (Class B) [SRC 6].
- Taxiway: 15.2 m (Class A) / 22.9 m (Class B); rotary-wing taxiway 15 m; shoulders 7.5 m (A) / 15.2 m (B) [SRC 7].
- Runways carry white markings with a number 1-36 [SRC 6]. The standard threshold bars / centreline dashes / touchdown-zone / aiming-point
  pattern is INFERRED background (the page did not describe it). A mobile aircraft arresting system (MAAS) is used on ACR strips, with
  permanent anchor foundations possible [SRC 6]; arrestor cable sits across the runway about 300 m in from each end (INFERRED).
- Hardened aircraft shelter (HAS): steel-lined concrete about 460 mm thick walls [SRC 5]; NATO shelters designed to survive a direct 500 lb
  bomb hit [SRC 23]; usually fighter-sized only, one aircraft in older designs [SRC 5, 23]; doors are blast doors (INFERRED shape: arch
  with a wide door end). Dispersal matters: wider spacing, or small groups of 2-4 aircraft on road runways [SRC 23].
- Revetments for fuel (POL), ammunition storage and aircraft parking are standard for expeditionary bases [SRC 4]; munitions storage
  is limited by explosive safety quantity-distance arcs [SRC 4]. Actual distances not in the pages I could read.
- Temporary runways: matting types and panels (see topic 10) [SRC 24].

**Layout principles (INFERRED from the sources above plus general knowledge)**
- One long runway with a parallel taxiway on the side of the apron; connectors at angles; hold-short lines.
- Hardstand/apron next to hangars; shelters along taxiway loops (arranged in rows, nose toward the taxiway).
- Fuel farm: 3-6 round tanks inside earth berms, with a truck fill stand; kept apart from everything else.
- Munitions storage area: earth-covered igloos (low mounds with a front door face), well away from the apron, with an access road.
- Control tower near the apron end with an all-round glass cab; a rotating radar on a short tower; blast walls between parked aircraft.
- Apron lighting: tall mast with a flat array of lamps ("high mast"), casting cones; perimeter fence and road.

**Realism cues at top-down**
1. Runway: wide grey strip with white threshold bars, dashed centreline, big numbers, black rubber streaks in touchdown zones,
   a darker overrun/arrestor strip.
2. Shelters as repeated low arches, gunmetal roof, dark door end, access taxi spur to each.
3. Fuel farm: round tank tops with spoke lines and berm rings; munitions igloos as green mounds with earth tone.
4. Blast walls as short straight bars; revetments as U-shaped earth walls; parked aircraft with chocks and tow bars.
5. Tower with a visible glass cab; radar dish with sweep arm; wind sock.
6. Apron markings: yellow taxi centrelines, red/white hold lines, painted parking boxes.

**Owner feedback tie-in**: LEDGER 13:20 says Skyforge flight-line and orbital-gantry labels were on the wrong buildings. DESIGN: put
the flight line (aircraft parking and runway) on the long axis; the orbital gantry as a separate tall truss tower with a clear exclusion
ring (munitions/launch safety area, INFERRED).

**Named references**
- Runway and taxiway facility pages: https://stg.wbdg.org/FFC/AF/AFMAN/111111_Runway.pdf , https://stg.wbdg.org/FFC/AF/AFMAN/112211_Taxiway.pdf
- HAS facility page: https://stg.wbdg.org/FFC/AF/AFMAN/141182_Hardened_Aircraft_Shelters.pdf
- Bare-base planning: https://www.wbdg.org/FFC/AF/AFP/afpam10_219_v6.pdf ; HAS overview: https://en.wikipedia.org/wiki/Hardened_aircraft_shelter

---------------------------------------------------------------------------------------------------------------------

## 3. Practical landing gear for heavy VTOL / STOVL / rough-field aircraft

**Facts**
- Harrier: "bicycle" layout, two main units on the fuselage centreline plus two small outrigger wheels near the wingtips to hold the wings
  level; four rotating nozzles [SRC 16]. It operated from camouflaged rough sites and small clearings and "alert pads" [SRC 16].
- F-35B: lift fan (50 in, 20,000 lbf), swivel nozzle, roll posts for roll control [SRC 8]. A Navy report quoted by The Aviationist says
  vertical-landing pads face ~1,700 F and Mach 1 exhaust, can melt asphalt and spall normal concrete; pads need heat-resistant,
  single-pour reinforced concrete about 100 x 100 ft (30.5 m = 299 px) with a 50 ft (15 m) paved apron [SRC 9]. Deck plates on carriers also
  were a concern; Lockheed disputed the severity [SRC 9]. Wheeled gear on the F-35B is conventional tricycle; shape not read this run.
- V-22: rotor downwash exceeds 80 knots and can destroy unstrengthened helipads; throws debris; hurt 10 bystanders in 2010 [SRC 15].
- C-130: can use unprepared strips; ski versions exist [SRC 17]. A400M: operates from short, soft strips; tactical take-off 980 m and landing
  770 m; in a 2012 grass-strip test a rejected take-off broke the left main wheels through the surface and it still returned undamaged
  [SRC 18]. (Tyre count/low-pressure tyres and sponson housing of the main gear: INFERRED from background, not read; both aircraft have
  multi-wheel main gear carried in side fairings so the cargo hold stays clear.)
- Apollo LM: four folding legs (chosen over 3 or 5), each with an aluminium honeycomb crushable shock absorber and footpad; 1.7 m contact
  probes under the pads; legs fold for launch; spread 9.4 m across (gear out) vs 4.2 m folded [SRC 26]. This is the template for "Mars
  lander style legs".

**Design logic**
- Wheels roll on prepared surfaces; skids/pads are for rough or soft ground. Heavy VTOL hover craft should land on pads that spread load
  (disc feet) with an oleo strut or crushable telescoping leg above; wide footprint = stable on slopes.
- Retractable legs: leg folds into a sponson/bay; show the leg half-retracted for a "landing" animation.

**Visual cues at top-down**
1. Four legs, pads visible beyond the hull edge at the landed pose (owner note: "landed panel shows no pad and legs barely visible",
   LEDGER 13:20). Pad diameter about 1 m real, which is ~10 px; exaggerate to 14-18 px.
2. Leg = telescoping tube (two-tone: bright chrome inner tube, dark outer), a diagonal drag strut, a hinge block at the hull.
3. Harrier-style outriggers: small wheel pairs on wing booms (Kestrel), with a clear wheelbase; wheels as paired dark ovals.
4. A scorched pad ring or heat-staining under VTOL pods; landing-light on each leg.
5. Per unit: Kestrel (fast jet VTOL) = 2 centreline main wheel units + 2 outrigger wheels [SRC 16 pattern]. Spindle (heavy) = four
   strut legs with disc pads. Stonefall pod = short splayed legs on crushable feet [SRC 26 pattern]. Pathmaker = pad-laying: wide
   low-pressure tyres or tracks (INFERRED).

**Named references**
- Harrier: https://en.wikipedia.org/wiki/Hawker_Siddeley_Harrier ; F-35B heating: https://theaviationist.com/2010/11/24/the-f-35b-heating-problems/
- Rolls-Royce LiftSystem: https://www.rolls-royce.com/products-and-services/defence/aerospace/combat-jets/rolls-royce-liftsystem
- Apollo LM legs: https://en.wikipedia.org/wiki/Apollo_Lunar_Module ; C-130 / A400M: https://en.wikipedia.org/wiki/Lockheed_C-130_Hercules , .../Airbus_A400M_Atlas

---------------------------------------------------------------------------------------------------------------------

## 4. Ground-attack jets (Netcaster's new job)

**Facts**
- A-10: 16.26 m long, 17.53 m span, 4.47 m tall [159 px / 172 px / 44 px] [SRC 10]. 11 pylon stations (8 wing, 3 fuselage), a 30 mm
  GAU-8/A seven-barrel gun with 1,174 rounds, up to 7,258 kg of ordnance (bombs, Maverick, rockets, Sidewinders, fuel tanks, flare/chaff
  and ECM pods) [SRC 10]. Two TF34 turbofans (engines high at the rear: [SRC 11]); loiter long, speed ~420 mph [SRC 11].
- Su-25: much smaller (~14.4 m span, 47 ft 2 in), 10-11 stations, ~9,700 lb ordnance, twin 30 mm gun, ~250 rounds, titanium armour tub
  for the pilot, spaced engines, rough forward strips; relies on rockets, Kh-25/29, bombs more than the gun [SRC 11].
- MQ-9: 20 m span (66 ft), six pylons, Hellfires up to eight, GBU-12/38/39, ~30 h ISR endurance [SRC 30]. DESIGN note: a CAS drone is
  stand-off; the article did not call it a CAS aircraft explicitly [SRC 30].

**Gun run vs stand-off**: a gun run puts the jet low and in line with the target (short, exposed, high-volume); missiles/glide bombs let
the aircraft stay back. A-10 and Su-25 trade between the two [SRC 11].

**What makes a CAS airframe look like one (top-down)**
1. Straight, broad, high-aspect wings with 4-5 pylons per side, loaded with mixed stores (rocket pods, Maverick-style missiles, a bomb).
2. Big gun under the nose with a visible barrel cluster or a fairing that is offset from the centreline (the A-10 gun is nearly central,
   nose gear offset [SRC 10, INFERRED]).
3. Two engines carried above/behind (A-10) or tucked at the root (Su-25) [SRC 11].
4. Armoured cockpit tub (a darker block around the canopy) [SRC 11].
5. Rear-mounted tail fins/twin tail, wing-tip pods.
6. Flare/chaff dispensers near the tail (see topic 7).
DESIGN for Netcaster: keep the existing shape, remove mine rails, add six wing pylons with a nose gun pod and a rocket/missile mix.

**Named references**
- https://milavia.net/aircraft/a-10/a-10_specs.htm , https://militarymachine.com/a-10-vs-su-25 , https://en.wikipedia.org/wiki/General_Atomics_MQ-9_Reaper

---------------------------------------------------------------------------------------------------------------------

## 5. Ground-penetrating radar / seismic sensing from aircraft (Spindle)

**Facts**
- Helicopter-borne GPR (MDPI Remote Sensing, 2021): a 3 m antenna arm, 30 cm strip width, hung on nylon cables from a ~12 m suspension;
  10-50 MHz; flown 10-70 m above ground at ~5-10 m/s; design target 20-30 m depth, reliably saw objects at ~5 m in the field; a silage-pit
  bottom at ~2 m, a cable at ~70 cm; results shown as B-scans (radargram slices) with GNSS tags [SRC 14]. Low frequency = deep and coarse.
- UAV GPR exists in the literature (patents and papers listed by the search), but I did not open them; the paper I opened only
  mentions UAV work in its review [SRC 14]. Seismic sensing from an aircraft: NOT researched (no source opened). INFERRED: real seismic
  work puts geophones on the ground; an aircraft would drop or lower sensors, or use laser vibrometry. Treat as fiction.

**Design logic for "wide underground scan when deployed" (DESIGN, INFERRED)**
- Aircraft hovers or lands, lowers a long antenna boom or dish plate (like the 3 m arm + cables) and sweeps. The scan footprint is a
  swath under the flight path, not a sphere.

**How to visualise at top-down**
1. Hovering Spindle with a boom or ring of antenna plates lowered under the belly; cables with a weight; ring of boom arms at 90 deg.
2. Ground effect: a translucent expanding ring or sweeping arc (cyan/green) on the terrain; behind the sweep, ghost outlines of tunnels
   and bunkers (dashed, fading with depth) - matches a radargram's depth-faded hyperbolas [SRC 14].
3. Wide scan = semi-transparent disc (radius larger than hull) whose edge pulses; depth rings labelled in metres.
4. A small nose turret (owner asked for one practical nose turret): chin turret like Apache/Hind with a single cannon [SRC 22, 3].
5. A GPR antenna looks like a long flat panel or box on struts; low-frequency GPR is physically big (metres) [SRC 14].

**Named references**
- https://mdpi.com/2072-4292/13/4/667 (helicopter GPR). Others (not opened): the UAV GPR patents listed in search results (US 10895637, 11714189).

---------------------------------------------------------------------------------------------------------------------

## 6. Practical small airborne radar / sensors (Glare)

**Facts**
- E-3 Sentry: rotodome 9.1 m (30 ft) diameter [89 px], 1.8 m (6 ft) thick at centre, held 3.4 m above the fuselage on two struts, rotated
  hydraulically; passive electronically scanned pulse-Doppler radar [SRC 19].
- E-7 Wedgetail MESA: fixed array in a dorsal fin ("top hat"); 360 deg coverage = two side arrays at 120 deg each + a top-hat array for
  60 deg fore and aft; range over 600 km; airframe 33.6 m long, 35.8 m span [SRC 12]. Antenna assembly 10.8 x 3.4 m [106 px x 33 px]
  with side arrays 7.3 x 2.7 m [SRC 13]. Beam width 2-8 deg, scan time 3-40 s [SRC 13].
- Apache Longbow: a radome on the rotor mast, small (~1 m, INFERRED) [SRC 22].
- AESA panels, conformal arrays and pods: general knowledge (INFERRED), not read this run; real nose-AESA panels are flat faceted
  planes with a hex/grid texture; pod-mounted radars hang under the fuselage as long cylinders (INFERRED).
- F-35: six DAS infrared sensors for all-round view; EOTS in a faceted chin window [SRC 27].

**Practical-small guidance (DESIGN)**
- "Smaller dish": replace the big rotating dish with either (a) a flat fixed fin array as on E-7 (a top hat is a flat vertical slab, not a
  dish [SRC 12, 13]) or (b) a small rotodome ~2-4 m (INFERRED) on short struts, or (c) a nose-mounted flat panel. The E-3 dome is 9.1 m,
  which would be ~90 px, too large for a small drone; scale to the airframe.

**Top-down cues**
1. Fixed fin or fairing with thin rectangle panel lines on each face (three faces: two side + one end).
2. Small rotodome: a rotating disc with a spoke/line pattern and visible two-strut mounting.
3. Sensor ball and chin fairing with a faceted window; small dots for DAS windows around the hull [SRC 27].
4. Lidar pod: a short cylinder with a window and a rotating mirror (INFERRED); pod hangs on a pylon.
5. Radar sweep wedge on the ground, narrower and sharper than a circle (beam width 2-8 deg [SRC 13]).

**Named references**
- https://en.wikipedia.org/wiki/E-7A_Wedgetail , https://en.wikipedia.org/wiki/Multi-role_Electronically_Scanned_Array ,
  https://en.wikipedia.org/wiki/Boeing_E-3_Sentry

---------------------------------------------------------------------------------------------------------------------

## 7. Aircraft self-defence suites (Veil)

**Facts**
- F-35: two compartments behind the weapon bays hold flares, chaff and towed decoys; DAS (six IR sensors) gives missile warning [SRC 27].
- A-10: carries flares, chaff and ECM pods [SRC 10]. Su-25: self-sealing, foam-filled fuel tanks and spaced engines (passive protection)
  [SRC 11]. Apache: passive IR countermeasures [SRC 22]. Phalanx / C-RAM is a gun-based "last-ditch" defence with a radar and FLIR [SRC 20].
- DIRCM: fetch failed. INFERRED from background: a small gimbal turret (laser jam head) on the tail boom or belly, ~0.3-0.5 m, with a
  missile-warning sensor ring around the hull; two turrets for 360 deg on helicopters; flares dispensed in sets as backup.
- Active protection for aircraft ("hard kill") is mostly vehicle-APS in reality; for aircraft it is INFERRED / fiction.
- Smoke: INFERRED, a ground-vehicle device; for aircraft use as a visual effect of defensive "obscurant cloud".

**Design logic**
- Layered defence: warn (sensors) -> decoy (chaff, flare, towed decoy) -> jam (DIRCM) -> hard-kill (gun/laser CIWS) -> survive (armour).
- Veil = support unit; give it a ring of sensor windows and 2 DIRCM turrets and 4 flare/chaff boxes; shield effect for allies: DIRCM beam
  tethers to friendly units (DESIGN).

**Top-down cues**
1. Rectangular dispenser boxes with small slots on the tail / sponsons; burst of flare dots in an arc when fired.
2. DIRCM turret: small ball with a short tube on the spine and belly; faint laser line to a threatening missile.
3. Towed decoy: a thin cable trailing from the tail with a small dart at the end (~0.2 s trail).
4. Missile-warning sensors: small dark lens dots in a ring around the nose/tail.
5. Chaff cloud: glittering fading rectangle behind the aircraft.

**Named references**
- https://en.wikipedia.org/wiki/Lockheed_Martin_F-35_Lightning_II (countermeasure compartments); https://en.wikipedia.org/wiki/Phalanx_CIWS

---------------------------------------------------------------------------------------------------------------------

## 8. Air-launched weapons capacity for small fighters (Mantaray, Kestrel, Chimera, Lodestar)

**Facts**
- F-35: two internal bays, two stations each; inboard stations carry one AIM-120 each; outboard stations up to 2,500 lb (1,500 lb on the B)
  and can hold up to four SDBs (three on the B); stealth config = 2 AAMs + 2 bombs; "beast mode" adds six external stations: wingtip
  AIM-9X/ASRAAM, plus 5,000 lb and 2,500 lb stations under each wing; examples: eight AIM-120 + two AIM-9, or six 2,000 lb bombs + two AIM-120
  + two AIM-9 [SRC 27]. Gun: GAU-22/A 25 mm (internal on the A with 182 rounds; centreline pod on B/C with 220 rounds) [SRC 27].
- AIM-120C: 3.65 m long, 178 mm diameter, 484 mm wingspan, ~160 kg [SRC 28] [36 px long, ~2 px diameter]. AIM-9X and JAGM dimensions were
  not read (INFERRED: AIM-9 ~3 m long, 127 mm diameter; Hellfire/JAGM ~1.8 m, 178 mm).
- MQ-9: six pylons, Hellfire up to eight [SRC 30].

**Design implications (DESIGN)**
- Small fighter (~12-15 m): internal bay holds 2 big AAMs + 2 bombs (4 stations); 2 wingtip rails (short AAMs); 4 wing pylons for beast mode.
- Missiles are slim: at 9.8 px/m the AIM-120 body is ~36 px long and 2 px wide - exaggerate to 3-4 px so it reads.
- A gun pod hangs as a long thin pod on the centreline [SRC 27].

**Top-down cues**
1. Internal bay: two dark rectangles under the fuselage with door seams; open-door state when firing.
2. Wingtip rails with small AAMs with crossed fins; wing pylons showing mix of bomb (fat teardrop) and missile (thin).
3. Gun pod: long cylinder with a blast vent hole at the muzzle.
4. Conformal stations: flush panels along the fuselage corners (INFERRED) for a stealthy look.
5. Per unit counts (DESIGN, INFERRED): Mantaray 2 bay AAMs + 2 pylons; Kestrel 2 bay + 2 wing pylons + gun pod (hybrid VTOL: payload lower than fighters
   because of lift hardware); Chimera 4 pylons + bay (ground-strike lean); Lodestar 6 pylons or a larger bay (DLC "capacity" ask).

**Named references**
- https://en.wikipedia.org/wiki/Lockheed_Martin_F-35_Lightning_II , https://en.wikipedia.org/wiki/AIM-120_AMRAAM

---------------------------------------------------------------------------------------------------------------------

## 9. Orbital drop and space-to-air concepts (Meteor, Zenith, Lodestar DLC)

**Facts (what I could confirm)**
- Air Force cargo pod test: a "demonstrator agile cargo pod" flew inside a SpaceX Starfall capsule on a Falcon 9 rideshare on 20 Oct 2026;
  sensors measured temperature, shock and vibration; payload examples were rations, first aid, water, comms, batteries, a desalination
  unit [SRC 31]. Pod shape, mass, shielding, landing method: NOT in that article.
- X-37: 8.92 m long, 4.55 m span, 2.9 m tall, 4,990 kg [87 px / 45 px / 28 px]; shuttle-derived shape; silica ceramic tile heat shield; 2.1 x 1.2 m
  payload bay; lands autonomously on a runway [SRC 29].
- SUSTAIN, Hot Eagle, DARPA/USMC orbital logistics: search results listed pages, but I did not open them: NOT VERIFIED beyond the
  existence of the programs. INFERRED from background: Hot Eagle was a 1960s-style concept of a rocket carrying a squad (~12 Marines) to any point on Earth in
  under 2 h; SUSTAIN is a USMC concept using commercial point-to-point rocket delivery; reentry capsules use an ablative heat shield and parachutes
  or retro-rockets (Starfall capsule type unknown).
- Apollo LM-style legs for the final landing [SRC 26].

**How pods/carriers plausibly look (DESIGN)**
- Meteor: a small capsule (blunt cone, ~3-4 m, INFERRED) with ablative heat shield on the bottom, drogue + main chutes or a retro-rocket ring;
  after landing the shield is jettisoned and the pod opens in petals/clamshell. 
- Zenith: a lifting-body or spaceplane (X-37 look [SRC 29]) acting as an orbital carrier: dark tile belly, small tail fins, payload bay doors, with
  turrets only possible as bay-deployed; "more weapons and turrets" = deployable defence turrets after landing.
- Lodestar DLC: a heavier version of the capsule, pod-launched weapons (INFERRED).
- Reentry visuals: glowing orange-white leading edge, plasma trail, charred heat shield (spalled), ablative "streak" marks.

**Top-down cues**
1. Heat shield in dark charcoal with burnt orange rim; separate shield discard debris.
2. Cargo door seams, lifting eyes, tie-down rails, small RCS thruster nozzles (small black dots on edges).
3. Landing legs or crush rings; parachute remnants after landing.
4. Reentry glow and trail with a ground impact flash for 'orbital drop'.
5. A launch gantry on Skyforge (owner note: gantry labelled wrong) - launch tower with fixed service arms and a flame trench (INFERRED).

**Named references**
- https://theaviationist.com/2026/10/22/us-air-force-tests-rocket-cargo-pod/ ; https://en.wikipedia.org/wiki/Boeing_X-37
- Not opened (listed by search): https://afresearchlab.com/rocket-cargo-for-agile-global-logistics/ , https://en.wikipedia.org/wiki/SUSTAIN_(military) ,
  https://www.wikiwand.com/en/articles/Project_Hot_Eagle

---------------------------------------------------------------------------------------------------------------------

## 10. Shield / dome emitter concepts and forward-pad deployment (Canopy, Pathmaker)

**Facts**
- Iron Dome battery: typically 3-4 launchers, each with 20 interceptors; one EL/M-2084 radar; a battle-management unit; launchers are
  scattered and operated remotely; Tamir interceptor ~3 m long, 160 mm diameter, 90 kg; range 4-70 km; a battery is said to protect about
  150 km2 [SRC 25]. Launcher size/spacing: not given.
- Phalanx C-RAM (trailer with generator, radar, FLIR) protects ~1.3 km2 [SRC 20].
- Expeditionary matting: PSP/M8 about 10 ft x 15 in; M8A1 22 x 144 in; AM2 aluminium honeycomb 24 x 144 in (0.61 x 3.66 m = 6 x 36 px);
  panels interlock with hooks and clips, staggered brick pattern, anchored with stakes; a 150 x 3,000 ft strip built in 11 days (1941); a 200 x 5,000 ft
  runway in two days by a small engineer team [SRC 24].
- VTOL pads: heat-resistant pour, ~30.5 m square with 15 m apron [SRC 9]; helicopter pad 1-2 x largest helicopter length; strip 22.9 m [SRC 6].

**Design logic**
- Canopy (shield emitter): real-world anchor is a dispersed battery: an emitter mast + radar + battle-management truck + several satellite
  emitter nodes spaced widely, linked wirelessly [SRC 25]. DESIGN: central emitter mast with 3-4 satellite pylons; the shield is a
  hemisphere/dome anchored on the nodes; range shown as a footprint with visible nodes.
- Pathmaker: a pad-laying vehicle that unrolls interlocking panels (AM2 style) and sets a square pad with painted H or circle; needs 30 m
  heat-hardened square for heavy VTOL (SRC 9) so panel grid should show 6 x 36 px tile lines.

**Top-down cues**
1. Matting grid pattern (brick offset) with edge clips; the pad has painted border, corner lights and a centre marking.
2. Emitter node: tripod/mast with ring dish; ground cable runs; generator trailer next to it; radar panel.
3. Dome edge shimmer that fades at the ground ring; hexagonal cells only when hit.
4. Satellite pylons around the main emitter at roughly equal angles, each with a small light.
5. Pad status lights (green perimeter) and wind sock.

**Named references**
- https://en.wikipedia.org/wiki/Iron_Dome , https://en.wikipedia.org/wiki/Marston_Mat , https://en.wikipedia.org/wiki/Phalanx_CIWS

---------------------------------------------------------------------------------------------------------------------

## Design takeaways (unit -> concrete realism details to add)

All numbers at 9.8 px/m. Items marked DESIGN are recommendations, not facts.

| Unit | Takeaways |
|---|---|
| Overlord (25-30 m) | (1) 6 stub-wing pylons (3/side) + 2 tip stations, each different store (4-rail launcher, 19-tube rocket pod, gun pod) [SRC 22, 3]. (2) Chin turret, one barrel pair, offset sensor ball [SRC 22, 3]. (3) Two side-door guns and a ramp gun [SRC 3, 15]. (4) Dorsal remote turret / CIWS-style radome [SRC 20]. (5) Flare/chaff boxes on the tail and DIRCM turret. (6) Visible landing gear/pads when landed. Avoid copying any film ship. |
| Skyforge (base) | (1) Runway 45 m wide (~450 px), white threshold bars and dashed centreline [SRC 6]. (2) Parallel taxiway 23 m wide, spurs to arched shelters in rows [SRC 7, 5]. (3) Fuel farm with berm ring tanks; munitions igloos far from apron [SRC 4]. (4) Tower with glass cab + radar mast. (5) Blast walls, revetments, high-mast lights. (6) Separate gantry with exclusion ring, correct labels (LEDGER 13:20). |
| Mantaray | (1) Internal bay doors with 2 AAMs + 2 bombs (stealth config) [SRC 27]. (2) Wingtip AAM rails. (3) Exaggerate missile width to 3-4 px. (4) Faceted chin sensor window and DAS dots [SRC 27]. (5) Flare/chaff slots behind the bay. |
| Kestrel | (1) Bicycle gear + wingtip outriggers [SRC 16]. (2) 2 wing pylons + gun pod [SRC 27]. (3) Visible nozzle / lift fan doors; scorched pad ring [SRC 8, 9]. (4) 2 bay AAMs. (5) Wheel pairs readable beyond wing edge. |
| Chimera | (1) Stronger ground-strike loadout: 4 pylons + bay [SRC 27]. (2) Panel lines, access hatches, pitot, antenna blades. (3) Nose gun port. (4) Chin sensor. (5) Flare dispensers. (6) Distinct signature feature (not rotors). |
| Lodestar (DLC) | (1) 6 external stations + internal bay; mixed bomb/missile [SRC 27, 30]. (2) Pod launcher interface for orbital drop (pylon with clamp). (3) Gun pod centreline. (4) Heavier gear. (5) Re-entry shield markings if it is a spaceplane [SRC 29]. |
| Netcaster | (1) Remove mine rails. (2) Straight wing, 4-5 pylons per side with rocket pods + missile + bomb [SRC 10, 11]. (3) Big nose gun fairing [SRC 10]. (4) Armoured cockpit tub, twin engines at rear [SRC 11]. (5) Flare/chaff at tail. |
| Stonefall | (1) Pod with 4 splayed crushable legs and footpads [SRC 26]. (2) Visible fire ports and rocket tubes (deployable rocket pod with tube grid, 19-tube style). (3) Heat-hardened pad ring beneath. (4) Ammo box and feed. |
| Glare | (1) Smaller sensor: fixed fin array (3 faces) or ~3 m rotodome on two struts [SRC 12, 13, 19]. (2) Faceted chin sensor [SRC 27]. (3) Beam wedge on ground 2-8 deg [SRC 13]. (4) Hull panel lines, antennae. (5) Small DAS dots. |
| Spindle | (1) Four strut legs with disc pads and honeycomb-style crush tubes [SRC 26]. (2) Boom/ring with GPR plates lowered under belly on cables [SRC 14]. (3) Wide scan disc with depth rings and ghost tunnel outlines. (4) One chin turret with a single cannon [SRC 22]. (5) Heat-hardened landing pad staining [SRC 9]. |
| Faraday | (1) Sensor/EW pods under wings (long cylinders). (2) Flat fixed radar panels on fuselage [SRC 12, 13]. (3) Small mast antennas and blades. (4) Lidar pod. (5) Distinct role marks. Functionality unspecified by owner: ask orch. |
| Veil | (1) Two DIRCM turrets on spine and belly (INFERRED). (2) Four chaff/flare boxes. (3) Towed-decoy cable trail [SRC 27]. (4) Missile-warning lens ring [SRC 27]. (5) Smoke/obscurant puff effect. |
| Canopy | (1) Central emitter mast + 3-4 satellite pylons [SRC 25]. (2) Generator trailer + control truck. (3) Ground power cables. (4) Dome edge ring on the terrain. (5) Pad-style anchoring with matting [SRC 24]. |
| Pathmaker | (1) Roll of interlocking panels 0.6 x 3.7 m with brick pattern [SRC 24]. (2) Wide low-pressure tyres/tracks. (3) Finished pad ~30 m square (VTOL spec) with border paint [SRC 9]. (4) Edge clips and stakes. (5) Beacon lights. |
| Meteor | (1) Blunt capsule with charred ablative shield on the bottom. (2) Chute/retro ring, open-petal doors. (3) RCS nozzle dots. (4) Re-entry glow and impact flash. (5) Landing crush ring or legs [SRC 26, 31]. |
| Zenith | (1) X-37-like body with dark tile belly, two angled fins [SRC 29]. (2) Payload bay doors opening to deploy turrets. (3) Multiple deployable turrets (DESIGN). (4) Runway-style gear. (5) Re-entry heating marks. |
| Hammerhead / Flail / Nightjar | Owner approved as is (LEDGER 16:09): no change. |
| Swiftlance | Not in the 16:09 verdict (approved at 13:45 with detailing request); apply topic 8 missile/bay cues. |
| Pinpoint | Owner verdict pending (LEDGER); no research applied. |

---------------------------------------------------------------------------------------------------------------------

## Sources opened (all fetched this run; stored copies, retrieval dates as shown by the tool where given)

1. https://www.afsoc.af.mil/About-Us/Fact-Sheets/Display/Article/2547234/ac-130j-ghostrider/
2. https://www.twz.com/new-ah-64-apache-concept-features-bigger-wings-for-more-weapons
3. https://old.weaponsystems.net/weaponsystem/FF01 - Mi-24 Hind.html
4. https://www.wbdg.org/FFC/AF/AFP/afpam10_219_v6.pdf (first 100,000 of 388,981 chars only)
5. https://stg.wbdg.org/FFC/AF/AFMAN/141182_Hardened_Aircraft_Shelters.pdf
6. https://stg.wbdg.org/FFC/AF/AFMAN/111111_Runway.pdf
7. https://stg.wbdg.org/FFC/AF/AFMAN/112211_Taxiway.pdf
8. https://www.rolls-royce.com/products-and-services/defence/aerospace/combat-jets/rolls-royce-liftsystem
9. https://theaviationist.com/2010/11/24/the-f-35b-heating-problems/
10. https://milavia.net/aircraft/a-10/a-10_specs.htm
11. https://militarymachine.com/a-10-vs-su-25
12. https://en.wikipedia.org/wiki/E-7A_Wedgetail
13. https://en.wikipedia.org/wiki/Multi-role_Electronically_Scanned_Array
14. https://mdpi.com/2072-4292/13/4/667
15. https://en.wikipedia.org/wiki/Bell_Boeing_V-22_Osprey (first 100,000 of 230,673 chars)
16. https://en.wikipedia.org/wiki/Hawker_Siddeley_Harrier (first 100,000 of 130,578 chars)
17. https://en.wikipedia.org/wiki/Lockheed_C-130_Hercules (first 100,000 of 145,008 chars; gear layout not found)
18. https://en.wikipedia.org/wiki/Airbus_A400M_Atlas (first 100,000 of 136,770 chars; gear layout not found)
19. https://en.wikipedia.org/wiki/Boeing_E-3_Sentry
20. https://en.wikipedia.org/wiki/Phalanx_CIWS
21. https://en.wikipedia.org/wiki/Remote_weapon_station
22. https://en.wikipedia.org/wiki/Boeing_AH-64_Apache (first 100,000 of 269,822 chars)
23. https://en.wikipedia.org/wiki/Hardened_aircraft_shelter
24. https://en.wikipedia.org/wiki/Marston_Mat
25. https://en.wikipedia.org/wiki/Iron_Dome (first 100,000 of 169,996 chars)
26. https://en.wikipedia.org/wiki/Apollo_Lunar_Module
27. https://en.wikipedia.org/wiki/Lockheed_Martin_F-35_Lightning_II (first 100,000 of 470,650 chars)
28. https://en.wikipedia.org/wiki/AIM-120_AMRAAM (first 100,000 of 119,043 chars)
29. https://en.wikipedia.org/wiki/Boeing_X-37 (first 100,000 of 105,938 chars)
30. https://en.wikipedia.org/wiki/General_Atomics_MQ-9_Reaper (first 100,000 of 262,392 chars)
31. https://theaviationist.com/2026/10/22/us-air-force-tests-rocket-cargo-pod/

Failed fetches (nothing read): Directional infrared counter-measures wiki; Air Force Rocket Cargo wiki; AN/AAQ-24 Nemesis wiki.
Caveat: fetch results came through a summarising model; the numbers above are what it returned, not raw page text. Spot-check any number before
it becomes a hard design constant.
