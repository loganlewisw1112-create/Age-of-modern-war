# G13 "Underground air wing": design sheet (AIR)

**Status:** DESIGN for owner review. The owner's answers below came from a question-and-answer design session on
2026-12-07/08. Numbers marked PROVISIONAL are my proposals, not owner decisions. Nothing is built.
- **Owner's brief (2026-12-07):** launchable VTOL aircraft built inside an UNDERSTRIKE bunker, each with its own new
  factory facility; each launches its own way; "picture a deep center 'tube' up to ground launch 'portal' with multiple
  seperate launch bays/facilites/factories"; each a new VTOL with folding wings and no visible rotors; Human A only, built
  only in and through a bunker; advanced: each "must unlock ... with a few seperate upgrades/unlockes first".
- **Art (owner, 2026-12-08):** "lets also fully do the art/fully develop each aircraft/launch feature/the tube/the
  everything concerning this for me to see visually and see actually how itll look in the game --- we'll simply 'attach'
  these along with the g13 plan". This covers the art for this feature. The G13 build itself still waits for the owner
  (`G13_SCOPE.md` status line).
- **Where in G13:** a new slice right after slice 4 (owner, 2026-12-08). See `G13_SCOPE.md`, slice 5.
- Working notes with every answer: `.plan/g13/vtol/DESIGN_NOTES.md`.

## The layout in one picture

```
 surface   [pad+lift]       ((( IRIS PORTAL )))          (( interceptor portal ))    (( medevac portal ))
              ||                 |  central |                     //                        ||
              ||   [hangar][DRONE FACTORY]=@  tube    |                    //  angled ramp tube       ||  cradle-lift
              ||                 |          |=[INTERCEPTOR FACTORY][hangar x3]            ||  tube
              ||  [hangar][TRANSPORT FACTORY]=== deck |                                          ||
              ||                 |          |=== deck [STRIKE FACTORY][hangar x2]         ||
              ||                 |__________|                         [MED BAY + MEDEVAC FLOOR][hangar]
```
- **Central launch tube:** one vertical tube from the deepest air floor to one iris portal. The drone, transport and
  strike factories open onto it, each on its own floor (the player picks the floors).
  - **Size (owner, 2026-12-08):** "main tube for airbase in bunker i think should be approx 50 x 50 m (should fit every
    design we have?)". It does: the biggest airframes are the Seraph (about 24 m long) and the Gryphon (about 22 m long,
    25.2 m span with wings out). Every design climbs the tube with its wings out, leaving at least 12 m to spare on each
    side. At 4 m per tile, the tube and its portal take about 12.5 x 12.5 tiles.
- **Interceptor ramp tube:** its own angled tube (about 60 degrees) from the interceptor floor to its own iris portal.
- **Medevac cradle tube:** its own vertical tube from the med-bay floor to its own (smaller) iris portal.
- **Surface pad + pad lift:** beside the central portal, for aircraft that cannot come back down the tube.

## The five aircraft

"UA" is UNDERSTRIKE Air, like the borers' "MB". None of the names is used anywhere else in the game's content (checked 2026-12-08). Sizes are PROVISIONAL, scaled from the real aircraft named
(game scale: 4 m per tile, a 1.8 m soldier = 18 px).

| | Strike VTOL fighter | Assault transport | Air-defence interceptor | Heavy medevac | Drone swarm |
|---|---|---|---|---|---|
| Game name (owner: "mythical but millitary type names", 2026-12-08) | UA-01 Wyvern | UA-02 Gryphon | UA-03 Basilisk | UA-04 Seraph | UA-05 Furies |
| Crew | Pilot (crewed) | 2 crew + 2 door gunners | None (autonomous) | 4 crew + 6 medics + 2 security | None |
| Load | Internal missile bay + nose cannon | 16 troops (two 8-man squads), or 8 troops + 1 light vehicle; armed (see below) | Air-to-air missiles + gun | Up to 16 stretchers (max) | Kamikaze, grenade-drop, or jamming/decoy |
| Hidden lift | 4-point: front lift fan behind a spine door + rear swivel nozzle + 2 wingtip swivel nacelles | Corner thrust pods: 4 maglev air-lift pods that swivel (lift, cruise, strafe sideways), no flame (owner, 2026-12-08) | Drop-down lift turbines: swing out of the hull to lift, fold flush to fly | 4 maglev air-lift pods on stub-wing tips, cold air only, no flame (owner, 2026-12-08) | Bladeless ring thrusters |
| Wing fold | B swing back along the body (nacelles stay on the tips) | A fold up at mid-wing | D telescoping (slides out after the catapult shot) | C one-piece wing turns on a ring onto the spine | B swing back, spring-loaded, snaps open after ejection |
| Launch | Slide-out deck into the central tube, then hover-climb | Slide-out deck into the central tube at its floor (not to the top), then hover-climb | Sled catapult up its own angled ramp tube; every built interceptor fires in turn, about 4 s apart | Padded cradle carries it the full height of its own tube | Cold-gas salvo of 6, revolver-style: one at a time while the magazine turns; auto-reloads 6 after a medium cooldown |
| Size, PROVISIONAL | about 16 m long, 11 m span, 6 m folded (F-35B: 15.6 m, 10.7 m) | about 22 m long, 25.2 m span, 7.9 m swept for stowage (V-22 carries 24 troops at 17.5 m) | about 9 m long, 8 m span, 4.5 m folded (XQ-58: 9.1 m, 8.2 m) | about 24 m long, 20 m span, 5 m folded (CH-47 carries 24 stretchers) | about 2 m long, 2.4 m span, fits a 0.5 m tube |
| Hangar holds | 2 | 1 | 3 | 1 | 2 reload racks of 6 (12) |
| Credits, PROVISIONAL | 1,300 (strike jet 900) | 2,000 (VTOL dropship 1,800) | 1,000 (interceptor 850) | 2,200 | 120 each |

Behaviour:
- **Strike fighter:** crewed strike on ground targets; missile bay doors open only to fire.
- **Assault transport, defences (owner, 2026-12-08):** "defensive strafe like the presidential c17 + 4tube missle launch bays on each side of aircraft that pop out when necessary for defensive measures in the air (smaller missles - surface to ground or surface to air capable) + nose minigun". Design:
  - **Defensive suite**, modelled on the C-17 and VC-25 (Air Force One): missile-warning sensors fire flare and chaff dispensers by themselves, and two laser-jammer turrets (LAIRCM/DIRCM style) blind heat-seeking missiles.
  - **Two pop-out launchers**, one on each side. Each is a 4-tube box that slides out of a flush bay when needed, tilts up 34 degrees so its missiles clear the pods and wings (owner, 2026-12-08), and retracts after firing; the bay closes behind it. It fires small missiles at air or ground targets, the missile type picked per salvo.
    - Defensive mode is automatic against incoming aircraft, drones and missiles near the transport.
    - The player can also aim it at ground targets.
    - It reloads only in its bay.
  - **Nose minigun** in a chin turret, plus the two door gunners.
- **Assault transport, load:** set up in its bay before launch as 16 troops or 8 troops + 1 light vehicle (the swap takes bay
  time, PROVISIONAL 20 s). Drops troops anywhere on the map, door gunners cover the landing.
- **Interceptor:** scrambles by itself when enemy aircraft, drones or missiles come within range of the bunker and comes
  home when they are gone; the player can also send it out. Every interceptor built in the bunker can launch in one
  sequence.
- **Medevac:** uses the game's existing wounded and auto-evacuation system (`sim/systems/medical.gd`: a carrier with
  stretcher slots on auto-evac picks up its side's wounded inside an area and takes them to a hospital). Its hospital is
  the bunker med bay. 16 stretcher slots.
- **Drone swarm:** no recon (owner dropped it). Every reload has a delay before the next relaunch (owner). Kamikaze
  drones are one-way, so the magazine reloads from stock; grenade and jamming drones fly back and drop into the
  magazine's reload feed.
- **Drone swarm, three types (owner, 2026-12-08):** "for the furies i like all - option a b and c we NEED -- option b(s)
  should be the most 'mass' produced for bunker defense swarm". The Furies family is three drone types, all fired from the
  revolver magazine:
  - **UA-05A Strix**, loitering munition. The magazine fits each round's nose before launch: a seeker warhead (kamikaze),
    a bomblet dispenser (6 grenades, then flies home) or a jammer/decoy (flies home).
  - **UA-05B Harpy**, hover attack drone. This is the mass-produced bunker-defence swarm. My proposal, PROVISIONAL:
    - It is built in batches of 6 and is the cheapest type.
    - The bunker keeps a standing swarm that launches by itself when enemies come near, like the interceptor's auto-scramble.
    - Harpies hover-attack: they drop grenades, dive or jam. There is no perching (owner, 2026-12-08); a Harpy is either flying on a task or stowed in the magazine.
    - They fly back into the reload feed.
  - **UA-05C Halo**, ring-wing drone hunter. It needs no folding, so it reloads fastest. It hunts enemy drones and helicopters
    with a proximity charge, can also act as a kamikaze or jammer, and hovers as a tail-sitter.

## Launch control: timing the shared tube

Owner, 2026-12-08: "make sure the launch sequences are timed perfectly even if multiple of different types on different
levels are launching". Proposal:
- **One lane, booked in slots.** The central tube is split into one segment per floor. Every launch, drone ejection and
  return books the segments it will use, each for a time window: deck slide-out at its own floor, then each segment it
  climbs through, then the portal.
- **No overlap, no idle gaps.** A booking starts at the earliest moment it overlaps no other booking, with a 1 s safety
  margin. A slide-out deck counts as filling its floor's segment until it has slid back in, so a deeper aircraft never
  meets an open deck.
- **Fixed order, so replays match.** Requests are booked in order of the tick they were given, then shallowest floor
  first, then entity id. No random numbers (G13 rule 1).
- **Convoys.** Aircraft can climb one behind another, at least one floor apart.
- **The iris** is fully open 0.5 s before the first booked aircraft reaches it, stays open while further bookings arrive
  within 6 s, and closes after the last one clears. The point-defence guns are active whenever it is open.
- **Returns** book a descent only if a window exists before the next launch. Otherwise they land on the pad (see below).
- **The interceptor and medevac tubes** have their own lanes and never wait on the central tube.

Example, PROVISIONAL timings (deck 3 s each way, climb 1 s per floor, iris 3 s to open): one order at tick 0 launches
the drone salvo (floor 2), the transport (floor 6) and the strike fighter (floor 8).

| Time | Portal | Floor 2 (drones) | Floor 6 (transport) | Floor 8 (strike) |
|---|---|---|---|---|
| 0-3 s | iris opening | magazine turns to the first drone | deck slides out | deck slides out |
| 3-8 s | open | drones fired one per second, each out in about 1 s | waits; lifts off at 5 s so it reaches floor 2 as the last drone clears | waits |
| 6-9 s | open | | deck slides back in | waits; lifts off at 8 s, reaching floor 6 at 10 s after the deck is in |
| 9-11 s | open | magazine starts reloading (medium cooldown) | transport climbs floors 2→0 and clears the portal at 11 s | climbing |
| 16 s | open | | | strike clears the portal; its deck slides back in |
| 16-19 s | iris closing | | | |

Three types from three floors are out in about 16 s, and no two ever share a segment.

## Coming home

Owner: a mix of "back down the tube" and "surface pad, then down"; drones "fly back and drop into the reload feature of
the magazine"; then "mix of option 1 and 2" (option 1: tube if free, else pad; option 2: fixed per aircraft).
- **Defaults:** each aircraft has a fixed default. Strike and interceptor: down their tube. Transport: the pad.
  Medevac: always its own cradle tube. Drones: the magazine.
- **Fallback:** if the default is blocked, it switches to the other. Blocked means a launch is booked, or the tube or
  portal is damaged. A transport whose pad is full can use the tube.
- This is my reading of the owner's "mix"; it needs the owner's check.

## Facilities

- **Factory floors:** each aircraft has its own factory, a whole purpose-dug floor (a new floor type, `G13_SCOPE.md`
  FLR-01), sized in metres to the aircraft and its crew, opening onto its tube.
  - The strike and transport factories each have a slide-out launch deck.
  - The drone factory has the revolver magazine.
  - The interceptor factory has the sled loader at the foot of its ramp tube.
- **Med bay:** the med bay floor holds the medevac and acts as the bunker's hospital, with its own cradle-lift tube.
- **Hangars:** each factory has an attached hangar. More hangars can be built, depending on the aircraft type, how many
  aircraft there are, and whether the ground beside the factory has been dug out. Capacities are in the table above.
- **Iris portals:** heavily armoured, camouflaged to look like ground while shut, and defended by three things:
  - pop-up gun turrets that rise from the rim against infantry and vehicles;
  - point-defence guns against aircraft, drones and missiles while the iris is open;
  - an armoured blast collar with very high hit points, resistant to bunker-busters.
  The medevac and interceptor portals are smaller versions.
- **Pad + pad lift:** a hard pad beside the central portal, with its own lift down to the hangar floors.

## Unlock chains

Owner: a separate chain for each aircraft.
1. Stage 10.
2. Build the Launch Tube & Portal. The interceptor and medevac chains need their own tube instead.
3. Three research unlocks for that aircraft, in order:

| Aircraft | 1. Airframe | 2. Lift system | 3. Launch system |
|---|---|---|---|
| Strike fighter | VTOL strike airframe | Four-post lift | Slide-out launch deck |
| Assault transport | Assault lifter airframe | Corner thrust pods | Slide-out launch deck (heavy) |
| Interceptor | Autonomous interceptor airframe | Drop-down lift turbines | Ramp catapult tube |
| Medevac | Air ambulance airframe | Maglev air-lift pods (no flame) | Cradle lift tube |
| Drone swarm | Swarm drone airframe | Bladeless ring thrusters | Revolver cold-gas magazine |

4. Build that aircraft's factory floor. Then the aircraft can be built.

Research names are PROVISIONAL. Research runs through G13's labs once they exist (RES-01, slice 6). Before that slice,
the unlocks run as plain research projects, as today.

## Rules carried from G13

- **Human A only.** Every other faction is refused every order here: building, running or extending, including by
  capture, the editor, old saves and difficulty overrides (FCT rule). Other factions can raid, occupy, loot, sabotage or
  destroy portals, tubes and factories, but only once their side has found them. A camouflaged portal stays undiscovered
  until it is seen open or found by scouting.
- **Art:** web image research first, a contact sheet approved before the full sheet, no reused outline, sized in metres,
  every moving part animated to MOTION12 (`docs/g12/MOTION12_CONTRACT.md`, checked by `tools/art/anim12_check.gd --motion`).
- **Timber:** every new floor, tube and portal costs about a quarter of its credit cost in timber; aircraft cost no timber.
- **Saves and replays:** launch bookings are saved; a save made mid-launch resumes with an identical hash.

## Art to make (contact sheets first)

1. **The five aircraft.** Each needs flying, folded, hover and transition poses. The Gryphon also needs its pop-out launchers, chin minigun, flare and chaff dispensers and laser-jammer turrets. Their moving parts need animating:
   - strike: wingtip nacelles, rear nozzle, spine fan door, missile bay doors;
   - transport: corner pods, wing fold, door guns, ramp;
   - interceptor: drop-down turbines, telescoping wing;
   - medevac: belly louvres, ring-turn wing, side doors;
   - drones: ring thrusters, wing snap-open.
2. **The five factory floors.** Each has its working machinery: assembly rigs, slide-out decks, the revolver magazine,
   the sled loader, the cradle.
3. **Hangar modules** for each aircraft type.
4. **The tubes:** the central tube on each floor it passes, the interceptor ramp tube with its sled, and the medevac
   cradle tube.
5. **The three iris portals:** shut and camouflaged, opening, open, with pop-up turrets, point-defence guns and the
   blast collar.
6. **The surface pad and pad lift.**

### Art progress

- **Step 1, aircraft contact sheet (2026-12-08), waiting for the owner's approval:** `docs/g13/contact/air_aircraft.png` has one row per aircraft, shown flying and stowed, with a soldier for scale. `air_aircraft_outlines.png` has the flying outlines at one scale.
  - Drawn by `tools/art/g13_air_models.gd` (metre-scale models on the G12 kit), rendered by `godot --headless --path . -s tools/art/g13_air_designs.gd`.
  - Closest pair of outlines: Gryphon and Seraph, 0.65 overlap. Earlier sheets accepted borers at 0.78 and the Machine redraw at 0.69.
  - The Furies are drawn at three times real size so they can be read; the label says so.
- **Image references used:**
  - Wyvern: EWR VJ 101C wingtip nacelles, F-35B lift-fan door and swivel nozzle.
  - Gryphon: Dornier Do 31 lift pods, Bell X-22 corner pods, C-17 high wing, T-tail and ramp.
  - Basilisk: XQ-58 Valkyrie rail launch, chined body and V-tail.
  - Seraph: V-22 wing stow ring.
  - Furies: Jetoptera bladeless rings, Switchblade swing-back wings.
- **Owner review of step 1 (2026-12-08):** "gryphon needs new wing design and foldout function + new nose shape and cockpit shape /// seraph heavy medevac needs complete redesign - its ugly as fuck and so vaueg and bland /// furies/drone swarm(s) - these drones need complete redesign they look like shit and need better functionality //////// the other two are PERFECT".
  - **Approved:** UA-01 Wyvern and UA-03 Basilisk as drawn.
  - **Round 2, three options each, waiting for the owner's pick:** `docs/g13/contact/air_options_gryphon.png`, `air_options_seraph.png` and `air_options_furies.png`, drawn by `tools/art/g13_air_option_models.gd` and rendered by `tools/art/g13_air_options.gd`.
  - Gryphon: A, a gull wing with a Sto-Wing fold and tandem armoured cockpits; B, a joined box wing with a greenhouse nose; C, a forward-swept wing with canards, a fold-down wing and a chined shark nose. It keeps its pods, defences, launchers, minigun and ramp.
  - Seraph:
    - A, Manta: a blended body with 3 lift fans under butterfly doors.
    - B, Skycrane: carries a detachable field-hospital pod it can set down as an aid station.
    - C, Ark: two decks, sponson lift fans and rescue hoists.
    - B would add a new behaviour (a pod left on the ground that treats wounded nearby), which is not yet in the rules.
  - Furies:
    - A, Strix: a loitering munition whose nose (warhead, bomblets or jammer) is swapped in the magazine.
    - B, Harpy: unfolds into a hover drone that perches on roofs with its fans off to ambush, drops grenades or dives.
    - C, Halo: a ring-wing dart that needs no folding, so it reloads fastest, hunts enemy drones and hovers as a tail-sitter.
    - The new behaviours would change the rules in "Behaviour" once one is picked.
  - New references: the Grumman Sto-Wing (ASME), the joined-wing and box-wing studies, Aurora's fan-in-wing SPRINT design (TWZ), palletised aeromedical pods and the EMERCOM medical modules, the Switchblade 600, Coyote and SQUID, and Lanius-style ambush drones.
- **Owner picks from round 2 (2026-12-08):** "gryphon: option a cockpick but NEEDS new wing design and folding mechanism ///medevac designs are all shitty as fuck honestly (whatever folding mechanism i decide for gryphone we'll also utilize for the medevac just make it more effcetive and efficient) /// for the furies i like all - option a b and c we NEED -- option b(s) should be the most 'mass' produced for bunker defense swarm".
  - **Gryphon:** keeps the option A nose (tandem armoured cockpits). Its wing and fold are to be redesigned again.
  - **Seraph:** all three options rejected. It will be redesigned again and will use the Gryphon's chosen fold, made more effective and efficient.
  - **Furies:** all three approved as three drone types (Strix, Harpy, Halo). Harpy is the mass-produced bunker-defence swarm.
  - **Round 3:** six wing-and-fold concepts on the Gryphon A body, in `docs/g13/contact/air_wings_gryphon.png`.
    - Models: `gry_w1` to `gry_w6` in `tools/art/g13_air_option_models.gd`. Runner: `tools/art/g13_air_wings.gd`.
    - W1, swing wing (F-14, Tu-160): one-piece panels on pivots at a roof glove; straight out for 16.4 m of span, swept back over the roof to 7.9 m.
    - W2, 3-stage telescoping wing (Makhonine MAK-10): two thinner panels nest in the root wing and run out on rails; 16.4 m out, 8.8 m in. No hinges.
    - W3, Z-fold (Fairey Gannet): the middle panel hinges up at 4.4 m and the tip folds back down beside it; 8.8 m folded.
    - W4, turntable wing (V-22 stow): one stiff wing on a roof bearing ring turns 90 degrees and lies along the cabin; a V-tail replaces the T-tail so the wing clears it.
    - W5, ring wing (annular): an elliptical ring round the cabin top, 9.2 m, nothing folds.
    - W6, tandem stub wings: short wings fore and aft carry the four pods, which do the lifting; 7.9 m, nothing folds.
    - The owner's pick was meant to become the Seraph's fold as well.
- **Owner picks from round 3 (2026-12-08):** "swing wing for gryphon + fix and make the tail wing smaller and beter proportionally to the airvehicle (more realistic size not this overlarged shit) --- 6th option would look great on the medevac".
  - **Gryphon:** W1, the swing wing, on the option A nose. The tail is cut down to real proportions: a shorter fin and a smaller horizontal tail.
  - **Seraph:** gets W6's layout, tandem stub wings with the lift pods on their tips and nothing folding, on a body of its own.
  - **Round 4 sheets:**
    - `docs/g13/contact/air_gryphon_swing.png`: the approved Gryphon with its wings out (hover), half swept (fast cruise) and stowed, plus a view from behind. Model: `gryphon(S, T, fly, sweep)`.
    - `docs/g13/contact/air_options_seraph_w6.png`: three Seraphs on the W6 layout, each flying and landed with its doors open:
      - S1 Lifeline: 4 big jet pods and a glass bubble nose.
      - S2 Sanctuary: 6 jet pods, so it can lose one and still land, and two decks.
      - S3 Mercy: 4 cold-air ducted fans, so there is no hot blast on the medics working beneath it.
      - All three share a 24 m cabin for 16 litters, a split side door (the top swings up, the bottom drops as a ramp), a rear ramp, a rescue hoist and a small tail.
    - Model: `ser_w6`. Runner: `tools/art/g13_air_final.gd`.
- **Owner picks from round 4 (2026-12-08):** "s1 + a cockpit exactly like the gryphons // the 4tube pop out missile bays on gryphon needs to angle upwards so when it fires it clears the aircrafts (moving) parts".
  - **Seraph:** approved as S1 Lifeline with the Gryphon's tandem armoured cockpits (`seraph_cell`; the option A nose scaled 1.25x to the wider cabin).
  - **Seraph lift (owner, 2026-12-08):** "the 4 jet engines for this aircraft use AIR/MAGLEV tech to hover without ANY flames".
    - Each of the 4 pods is a rim-driven fan on magnetic (maglev) bearings, turned by electromagnet coils in the casing (the glowing bands).
    - It moves only cold air: a fan face at the intake, stator vanes in a wide exit duct, and a pale downwash. There is no combustion, flame or heat.
    - Pods point down to hover and swivel level to cruise. Model: `_magpod`.
- **Owner, 2026-12-08:** "lets change the lines color on the four seraph engines to deep red + then give the gryphon the same 4 engines".
  - The coil lines are deep red.
  - The Gryphon's four corner pods are now the same maglev air-lift pods: cold air, no flame. It keeps their positions and its sideways strafe.
- **Owner, 2026-12-08:** "both the seraph and grypon body/wing colors need to exaclty match that dark gunmetal of the engines they now have".
  - The Gryphon's and Seraph's body, wings and tail now use the engines' dark gunmetal (UD, RGB 64 70 68) instead of the bunker grey-green (UH).
- **Owner, 2026-12-08:** "remove the 'team' colors for the gryphon and seraph aricraft + make the gryphons winds more porportionate to the actual large size of the vehicle (so they hold realistic functionality and purpose)".
  - The team colour patches are gone from both aircraft.
  - The Gryphon's swing wing is now sized to give real cruise lift on a 22 m airframe:
    - 25.2 m span, so span over length is about 1.15 (the C-17 is about 1.2).
    - 3.6 m root chord and 1.8 m tip chord, with flap, aileron and slat lines, on a bigger roof glove.
    - The pivots move out to the glove edge, 2.6 m from the centre line.
  - Fully swept to 77 degrees, like the F-14's deck oversweep, the wings lie over the roof and under the tailplane and stay 7.9 m wide.
- **Under-wing gear (owner, 2026-12-08).**
  - The owner asked for "either compact dual engines under each wing (matching the main 4 body engines) AND/OR drop down dual missle tubes/defensive chaffe measures", and then for "any underwing engines should face BACK not down".
  - I drew three options in `docs/g13/contact/air_options_gryphon_underwing.png`: U1 rear-facing maglev engines, U2 missile tubes with a chaff pod, and U3 both.
  - The owner then decided: "nahhh lets remove everything from the wings for that - keep it as is for now (chaffing defensive measures are ok to add but make it simple/streamlined and nothing massively noteiceable".
  - **Result:** nothing hangs under the wings. Each wing has only a small flush chaff/flare dispenser strip set into its top near the tip.
  - The `_wing_kit` options stay in the code as a record and are not used by the approved Gryphon.
  - **Gryphon launchers:** they used to point straight ahead, level with the front lift pods, so a missile would have hit the pod.
    - Each launcher now slides out of its bay, then tilts up 34 degrees and 10 degrees outward on a hinge at its rear foot, pushed by a lift ram.
    - Its missiles pass about 2.5 m over the front pod. They stay ahead of the swing wing, which only ever moves backwards.
    - It still reloads only in its bay.
  - **Sheets:**
    - `docs/g13/contact/air_gryphon_swing.png`: hover, firing, firing seen from the side, fast cruise, stowed and a side view.
    - `docs/g13/contact/air_seraph_final.png`: flying and landed, each from the front and from the side.
- **Next, after approval:** full animated sheets for the five aircraft (MOTION12), then contact sheets for the factory floors, hangars, tubes, portals and pad (items 2 to 6).
- **Added (owner, 2026-12-08):** custom impact and explosion animations for every air weapon (see Flight behaviour, item 10).
- **Fixed (owner, 2026-12-08: "harpy needs its rotors back / fix how the air being pushed underneath each looks"):**
  - The Harpy has its rotors back: a 3-blade prop on a motor hub just above each of its four duct lips, with a faint spinning blur when it flies.
  - The air pushed out of every lift fan and maglev pod (Gryphon, Seraph, Harpy, Strix, Halo, Mercy) is no longer a solid white spike. It is now a see-through column that leaves the duct about as wide as the fan, then spreads, slows and twists as it falls: a pale core at the exit, broken rings that widen and fade, a faint body and four swirl streaks. The ground and units below show through it. (`_downwash` in `tools/art/g13_air_option_models.gd`.)
  - The air sheets now render with `render_air`: the craft is outlined without the air, then the air is laid on top, so the outline pass no longer edges the air in black where it crosses the ground shadow.

## Flight behaviour (owner Q&A, 2026-12-08, one question at a time)

Sketch: the round 1 flight options widget in the session (turning, Wyvern attack, troop drop, descent).

1. **Turning:** "1c mix + gryphon and seraph each 4 engines turn independantly depdning on the movement/maneuver".
   - The fast jets (Wyvern, Basilisk, Strix) bank in wide arcs.
   - The hover types (Gryphon, Seraph, Harpy) can stop and pivot on the spot.
   - On the Gryphon and Seraph, each of the 4 maglev pods swivels on its own to suit the manoeuvre:
     - all four down to hover;
     - all four tilted back to fly forward;
     - opposite corners tilted opposite ways to pivot on the spot;
     - one side's pods tilted sideways to slide (strafe) sideways.
2. **Wyvern attack:** "2a and 2c - realistic/strategically". It picks the mode by the situation (approved by the owner, 2026-12-08):
   - **Strafing runs** (fly in, cannon plus missile bay, overshoot, loop back) when anti-air covers the target, or the target is spread out or moving (convoys, troop lines). Speed keeps it alive.
   - **Hover station** (stop at range on its lift fans, fire missiles from standoff) when no anti-air covers the target and it is a fixed target such as a building, a gun or a bunker door.
3. **Gryphon troop drop:** "mix by load + can still touch down fully if player requests with just troops".
   - **Troops only:** low hover jump by default. It hovers about 1 m up with the ramp down, the troops jump off, and it never touches down.
   - **With the light vehicle:** a full touchdown, ramp down, and the vehicle drives off.
   - **Player choice:** the player can order a full touchdown with troops only as well.
4. **Coming down:** "depends on the aircraft/situation/reason". Approved by the owner, 2026-12-08:

   | Aircraft | Into its tube or onto the pad | In the field |
   |---|---|---|
   | Wyvern | Arrives overhead, then straight down (4A) | Does not land in the field |
   | Gryphon | Straight down (4A) | Glide and flare (4B); corkscrew (4C) if anti-air is near the landing zone |
   | Basilisk | Glides down its angled ramp tube on its lift turbines | Does not land in the field |
   | Seraph | Straight down into its cradle tube (4A) | Glide and flare (4B) to the wounded; corkscrew (4C) if anti-air is near |
   | Furies | Drops straight into the magazine's reload feature | None of them land or perch |
5. **Gryphon landing-zone defence:** 5A side-slide. While troops unload it slides sideways on its swivelling pods, staying over the landing zone and keeping a door gunner and a pop-out launcher facing the threat.
6. **Seraph pickup:** 6C, decided by the ground.
   - It lands beside the wounded when the ground is clear and flat. Medics bring the stretchers in up the split side-door ramp.
   - It hovers and winches them up on the side hoist when it cannot land: rubble, rooftops, trees, or under fire.
7. **Waiting in the air:** "by type //// + if either of the jets have lift jets at all they should also be able to just hover and reserve power as necessary when stationary in the air".
   - The hover types (Gryphon, Seraph, Harpy) hold a hover with a slight bob.
   - Both jets can hover too: the Wyvern on its lift fan, rear swivel nozzle and tip nacelles, and the Basilisk on its drop-down turbines.
   - When holding still they drop into a hover to save power. They fly a racetrack orbit instead only while enemy anti-air is in range, because a moving target is harder to hit (approved by the owner, 2026-12-08).
8. **Basilisk intercepts:** "by target strategically and intelligantly". It picks the tactic per target:
   - against fast jets, a head-on missile shot from range, then it breaks off (8A);
   - against slow targets (helicopters, drones, transports), it gets behind them with gun and missiles (8B);
   - when it starts above the target, it dives in, fires and climbs away (8C).
9. **Harpy swarm:** "they get launched when necessary (remove any perching they arent stationary - either active and on GO or back in the bunker)".
   - Perching is removed.
   - A Harpy is either flying on a task or stowed in the bunker magazine, never idle outside.
   - The magazine launches Harpies when a threat comes in range, and they go back to the magazine when the task is done.
   - The perched art state and the claw legs are to be changed on the Harpy art.
10. **Strix use:** the player picks a target and a nose (kamikaze, bomblets or jammer) and launches. If launched with no target, it loiters over an area and strikes the first valid target it sees.
    - **New art item (owner):** "we'll also need a custom impact/explosion animations for all of these air vehicles missles/weapons". Every air weapon gets its own impact and explosion animation:
      - Wyvern: cannon and missiles.
      - Gryphon: pop-out launcher missiles, chin minigun, door guns, flares and chaff.
      - Basilisk: air-to-air missiles and gun.
      - Strix: warhead, bomblets and jammer burst.
      - Harpy: grenades, dive and jammer.
      - Halo: proximity charge.
11. **Flight height:** bands by type.
    - **Drones fly low:** rifles and light guns can hit them.
    - **Gryphon and Seraph cruise in the middle band** and drop low to land, unload or hoist.
    - **Wyvern and Basilisk fly high:** only anti-air reaches them. They dive into lower bands to attack.
12. **Gryphon wing sweep** (automatic, like the F-14).
    - **Straight out:** for hover, take-off, landing, cruising and slow flight.
    - **Half swept:** only for a high-speed dash.
    - **Fully swept:** only to stow in the hangar, on the deck or in the tube.
13. **Halo use:** automatic and player-ordered. The bunker launches Halos by itself against enemy drones and helicopters in range, like the Basilisk scramble. The player can also send them at a chosen air target.

## Full animated sheets: owner answers (2026-12-08, one question at a time)

1. **Scale:** true scale for all five (10 px per metre, soldier 18 px). Gryphon wing about 252 px across; the Furies are tiny and read as swarms.
2. **Downwash in game:** the see-through column under every pod and fan whenever it lifts, plus an animated ground ring when low (landing, take-off, low hover). The ring changes with terrain: dust on dirt, spray on water, snow on snow, leaves in forest. Column and ring fade with height.
3. **Rollout:** one aircraft at a time, each approved before the next. Order: Gryphon, Seraph, Wyvern, Basilisk, then the Furies.
4. **Gryphon set,** on top of hover idle, move, turn and damaged (owner picked all four groups):
   - launch and recovery: rises out of the tube with the wings stowed, swings them out, pods swivel to fly; home: wings oversweep to 77 deg and it sinks into the tube;
   - flight transitions: each pod swivels on its own between hover and cruise, half sweep for a dash and back, 5A side-slide strafe, banked turns;
   - combat: launchers pop out, tilt 34 deg up and 10 deg out, fire 4 and fold away; chin-gun bursts; chaff from the wing-tip strips;
   - troops and destruction: low-hover troop drop and a full touch-down with the ramp and troops running out; damage smoke stages, crash and explosion.
5. **Impacts:** each aircraft's round includes its own weapons' impact and explosion animations.
6. **Facings:** 16 for the Gryphon, Seraph, Wyvern and Basilisk (every 22.5 deg); 8 for the Furies drones.
7. **Review:** a looping animated preview (GIF) of every sequence at game speed, plus the full sprite sheet.

- **Gryphon full animated sheets, round 1 (2026-12-08, owner: "Yes, start Gryphon"):** 8 sheets, 93 frames, 16 facings, @2x and shadow sheets, impact and ground-wash effects, 20 looping previews. Record: `docs/g13/anim/gryphon.md`; files: `docs/g13/anim/gryphon/`. Approved by the owner, 2026-12-08: "approved, start the seraph".
- **Seraph full animated sheets, round 2 (2026-12-08):** 7 sheets, 76 frames, 16 facings, @2x and shadow sheets, ground-wash effect, 16 looping previews. Hover, slide, pivot on the spot, banks, cruise, pod swivel, corkscrew descent, cradle launch and recovery, glide-and-flare landing with the split side doors and ramp opening, litter teams loading, hoist rescue, damage and crash. Unarmed, so no weapon impacts. Record: `docs/g13/anim/seraph.md`; files: `docs/g13/anim/seraph/`. Approved by the owner, 2026-12-08: "approved, start the wyvern".
- **Wyvern full animated sheets, round 3 (2026-12-08):** 6 sheets, 78 frames, 16 facings, @2x, shadow and team-mask sheets, cannon, missile, ejection-parachute and ground-wash effects, 18 looping previews. Hover on four points, slide, pivot on the spot, conversion to cruise and back, afterburner, wide banks, dive and pull-up, deck launch with the wings unfolding and recovery into the tube, missile run and hover-station missile shot, cannon strafe, damage and crash with the pilot ejecting. Record: `docs/g13/anim/wyvern.md`; files: `docs/g13/anim/wyvern/`. Approved by the owner, 2026-12-08: "Approved, start Basilisk".
- **Basilisk full animated sheets, round 4 (2026-12-08):** 6 sheets, 77 frames, 16 facings, @2x, shadow and team-mask sheets, missile air-burst, gun-hit and ground-wash effects, 16 looping previews. Hover on the two lift turbines, slide, pivot on the spot, conversion to cruise and back, dash, wide banks, hard break turns, dive and climb, the catapult launch out of its ramp tube with the wings sliding out, and the glide home into the tube. It also has the head-on missile shot from side bays on trapezes, a chin-gun burst, and damage and crash. Uncrewed, so no ejection. Record: `docs/g13/anim/basilisk.md`; files: `docs/g13/anim/basilisk/`. Approved by the owner, 2026-12-08: "Approved, start the Furies" (side bays included).
- **Furies full animated sheets, round 5 (2026-12-08):** one full sheet for every loadout variant (owner: "need a full sheet for every variation of the furies"): Strix with a seeker warhead, bomblets or a jammer; Harpy with grenades, a dive charge or a jammer; Halo with a proximity charge or a jammer. That is 8 sheets with 39 to 45 frames each, 8 facings, @2x, shadow and team-mask sheets. Each holds launch from the portal, flight or hover, attack, home into the reload feed, damage and crash. There are effect sheets for the warhead, grenade, dive charge, proximity charge, jammer pulses and ground wash, and 30 looping previews. Owner, 2026-12-08: "furies (the 2 rocket/drones) need realistic jet propulsion no air -- make them realistic". The Strix and the Halo now fly on micro turbojets with hot exhaust, in place of the bladeless air rings. The Strix has a belly scoop intake and a tail nozzle. The Halo has cheek intakes, its nozzle at the ring's centre, and jet vanes, so it stands on its jet as a tail-sitter (Anduril Roadrunner). The Harpy keeps its props. The Strix comes home on a recovery parachute, as jet target drones do. Record: `docs/g13/anim/furies.md`; files: `docs/g13/anim/furies/`. Approved by the owner, 2026-12-08: "Approved, start sheets" (parachute recovery included).

## Facility contact sheets (Art to make, items 2 to 6, each approved before the next)

- **Step 2, the five factory floors (2026-12-08), waiting for the owner's approval:**
  `docs/g13/contact/floors/air_factory_floors.png` has one panel per floor with numbered labels. Each floor is also on
  its own as `floor_<name>.png`, with its labels in `floor_<name>.json`.
  - Drawn by `tools/art/g13_air_floors.gd` the way the bunker view draws a floor (`under_floor_view.gd`): the fixed
    20 x 14 hall, the g11_bunker tiles, back walls, lips, lift and stairs. The new machinery is modelled in metres and
    the approved aircraft are at true size. Run `--floor=<0..4>` for each floor, then `--sheet`.
  - **Layout proposal, needs the owner's check:** every tube stands in the rock right behind a back wall, never inside
    the hall, so a floor that a tube passes keeps all its hall space.
    - The central tube (50 x 50 m) stands behind the west (upper-left) wall, between the lift and the stairs. A factory
      reaches it through a 16 m armoured gate whose blast leaves slide into the wall.
    - The interceptor ramp tube and the medevac cradle tube stand behind the north (upper-right) wall.
    - The camera sees into a tube over the back wall (the rock is cut at wall height, as the view already draws it) and
      through the open gate.
  - **What each floor holds:**
    - **UA-01 Wyvern:** the slide-out deck run out into the central tube with a Wyvern on it (base carriage on floor
      rails, rack drive, counterweight, telescoping box girders). Also an assembly bay (jig towers, work platforms,
      gantry crane, drilling robot), a fit-out bay with a weapons loader at the open missile bay, the missile store,
      wing jig, engine stand, launch control booth and hangar door.
    - **UA-02 Gryphon:** the heavy deck (12.8 m wide, six-tile carriage) with a Gryphon on it, wings out to 25.2 m in
      the tube. Also an assembly bay with the wings swept to 7.9 m, maglev pod stands, a swing-wing jig, troop
      marshalling for 16 troops or 8 troops and a light vehicle, launcher reloads, a flare store and the hangar door.
    - **UA-05 Furies:** the revolver magazine: six canisters turn on a spine, and the top one fires up a fixed guide tube
      at 20 degrees, through the gate into the central tube. Also a breech loader robot, the cold-gas bottle bank and
      compressor, and the reload feed up from a catch funnel in the tube. There are three lines (Strix, Harpy, Halo)
      with robots, nose bins and test cages, a warhead locker, grenade crates, chargers, and the door to the attached
      hangar (2 reload racks of 6).
    - **UA-03 Basilisk:** the 60-degree ramp tube with its linear-motor trough, and the catapult sled on the flat run
      (holdback, lug socket). The sled loader is a transfer gantry that drops the next interceptor on the returned sled.
      Also the ready line, flywheel cabinets that store the motor's energy, two assembly jigs, the scramble control
      booth and the hangar door.
    - **UA-04 Seraph:** the cradle tube with its lift platform on hoist ropes (shiplift style), and the Seraph on its
      transfer cradle (four padded saddles, ramp down) on rails through a 24 m gate. Also casualty receiving with 16
      stretcher bays, two operating theatres, a decon arch and triage lane, medical stores and an oxygen bank.
  - **Image references used (Bing image search, 2026-12-08):**
    - assembly: the F-35 final assembly line (jigs, work platforms), drone and UAV production lines;
    - launch: the B-52 rotary launcher (revolver magazine), LOCUST and Coyote tube launchers, the EMALS shuttle track
      (linear-motor sled), zero-length launch rails;
    - lifts and halls: Syncrolift ship lifts (cradle tube), carrier hangar bays and elevators, underground hangars
      (Musko, Zeljava, Chiashan);
    - medical: USNS Mercy casualty receiving.
    - No source is copied part for part.
  - **Build notes, for when G13 is built:**
    - The bunker view draws 7 tiles of rock behind each back wall. A floor with the central tube needs about 14 (a
      1-tile rim and the 12.5-tile tube), so the view's framing must change for those floors.
    - The tubes stand in rock that the dig zones behind those walls would otherwise use.
    - The Seraph's hangar is still open. The sheet shows no hangar door on its floor: the Seraph has no fold. Its
      cradle bay could serve as its one-place hangar.
- **Owner, 2026-12-08, on that sheet:** "i LIKE what youve done but i want to 10x each floors capabilites and functions
  and HOW it operates in full --- ask me questions one at a time and lets THEN redo them". The 18 answers, with the
  research behind each option, are in `.plan/g13/vtol/FLOORS_QA.md`. In short:
  1. **Mixed automation:** robots do the heavy, repetitive and dangerous jobs; crews do inspections, fitting, flying,
     troops and the hospital. A power cut slows a floor, it never stops it.
  2. **Each floor comes complete**, with no upgrade tiers or module slots.
  3. **A pulse line plus a repair and refit bay** on each aircraft floor: airframes step through stations on
     self-driving carts (5 for the Basilisk, 4 for the Wyvern, 3 for the Gryphon and the Seraph).
  4. **Weapons:** a deep armoured magazine with fast linear-motor weapons lifts beside the central tube, a weapons prep
     area on each armed floor, and a ready store of about two loads per aircraft.
  5. **Readiness:** Stowed, Ready or Alert per aircraft, with an auto mode that raises it when enemies come near; the
     player can set and lock any aircraft.
  6. **Coming home:** an engines-running pit stop on the launch rig if an order waits, the repair bay if damaged, the
     hangar otherwise, chosen automatically.
  7. **Fuel and power:** a deep fuel store piped to hydrant points at every rig, and the air wing's own flywheel and
     battery bank for launch surges; the air wing counts as Defense in a power shortage.
  8. **Safety, real and contained:** one deep stores floor (magazine cells, fuel tanks, a firewall between, the energy
     bank); blast deflectors, foam and sprinklers, blast doors on every gate, and magazine cells that vent into a blast
     shaft so a hit never chains.
  9. **Wyvern:** a long deck carrying two Wyverns nose to tail.
  10. **Weapons go in as pre-packed loads**, swapped whole by a robot (bay racks, sealed launcher pods, belt boxes).
  11. **Gryphon:** ready room, robot armoury and vehicle bay with its own lift; a new Extract order, with wounded sent
      straight down to the hospital.
  12. **Basilisk:** a loop of four sleds on two tracks in the ramp tube plus a ready carousel at the loader, so the
      whole stock fires about 4 s apart; returners ride down the return track.
  13. **Seraph hospital in depth:** the G7.1 trauma ward chain (triage, surgery, intensive care, recovery, quarantine,
      prosthetics, morgue) with robot surgery, a blood bank and pharmacy, and a mass-casualty mode.
  14. **A two-floor medical complex:** a Seraph flight floor (cradle, hangar, Seraph line and repair bay, receiving,
      triage, decon) over a hospital floor, linked by two casualty lifts.
  15. **Furies:** a chain magazine of about 48 canisters of any type feeding the revolver; mixed salvos; the pause
      between salvos is the cold-gas recharge (a balance change).
  16. **Furies launch:** about 8 own launch cells set into the main portal's collar, one of them the recovery feed,
      with the central tube as a backup.
  17. **Furies lines:** movable robot cells that retool to hold a target mix the player sets, plus a recovery line and
      a strip-down bench.
  18. **Presentation:** one sheet per floor (seven floors) with the labelled floor, double-size close-ups and a
      numbered strip of how it runs, plus a looping animated preview of each floor now.

## Air wing floors: layout decisions (owner, 2026-12-08/09)

Thirty views across seven floors; sheets, key stills and loops are in `docs/g13/contact/floors/` (`floor_<view>_sheet.png`, `floor_<view>.png`, `floor_<view>_loop.gif`). Checks and known limits: `docs/g13/FLOORS_QA.md`.

Full layout per floor (floor plus every attached room in one picture): `floor_wyvern_full`, `floor_gryphon_lift`, `floor_furies_lift`, `floor_basilisk_full`, `floor_seraph_module`, `floor_hospital_rooms`, `floor_stores_lift`.

Rules that apply to every floor:
- Every room or shaft behind a door is drawn attached to the live main floor, in the same picture, at its real door, with its own shape, laid open. Never a separate view of a room on its own.
- Loops cover the whole life cycle: build, store, ready, launch, return, repair, reload, relaunch.
- Where a room sits behind the hall's north wall, that wall is cut down to a low footing so the room and the hand-off at the door can be seen.
- Big attached hangars and modules hang off a short taxi tunnel when a lift room needs the rock behind its own door (Gryphon and Seraph). The Wyvern has no tunnel: its weapons lift room moved west instead (owner's option A).

Per floor:
- **UA-01 Wyvern.** Five-cell automated build line with a router to hangar or launch prep.
  - Storage hangar: ONE rectangular room, 39 x 38 m, straight back from its door, never wrapping round the hall. 8 bays (wings folded to 6 m) in two rows, clear cart lane, 25 t bridge crane, own two-way lift. It runs with 7 jets stowed and the door bay kept clear as the cart's waiting spot (owner accepted, 2026-12-09).
  - Lower store: 16 more on eight two-high sinking stackers, 13 m below the hangar (was 10 m; deepened so rack tops clear the weapons lift room's floor slab by at least 1.1 m).
  - Weapons lift room (owner's option A, 2026-12-09): 40 x 46 m, moved west of the hangar; its door did not move. Shaft pit x -2.5..0.1, y -8..-5.4, shared with the deep stores floor. No taxi tunnel.
  - Full view (`floor_wyvern_full`): hall, launch tube, weapons lift room, hangar and lower store in one picture; loop runs line-to-launch then store-to-launch.
- **UA-02 Gryphon** (approved 2026-12-09). Six-bay garage reached by a 13 x 19 m taxi tunnel from the roll-up door, garage set back so the weapons lift room fits directly behind its own door. Neither door moved. Turntable, wing-sweep gauge and wash arch at the tunnel head.
- **UA-03 Basilisk.** Hangar for 24; weapons lift room behind door 5-7; ramp head 37 to 60 m up the launch ramp (catch table 38 m, surface hatch 52 m above the floor). Full view (`floor_basilisk_full`): all three attached in one picture, the ramp drawn shortened at a break mark with the head 26 m down its axis (orchestrator's choice of option A, owner delegated 2026-12-09).
- **UA-04 Seraph.** Two Seraphs, refit only. A lost Seraph is replaced only by buying the build-and-storage module (builds one, stores two, about double the floor's cost); the roll door stays locked until it is bought. Module 54 x 34 m, reached by a 12 m wide taxi tunnel. The roll door and tunnel sit one tile west of the private launch tube (tube 30 m wide), so tube and tunnel no longer share a wall. Medical services lift room in its own walls behind its own door, one tile further west. Wings do not fold: 10.8 m over the pods in a 12 m door, self-driving cradle, no tug.
- **UA-05 Furies.** Canister store 40 x 26 m at its real roll door, about 1000 canisters, one main and two aisle stacker cranes. Halo, Strix and Harpy life loops. Weapons lift room (owner asked for it 2026-12-09): 22 x 18 m behind the existing lift door 5-7, 16 m shaft (same in the main view), the cart rides the lift, 5 m of rock from the store; full layout view `floor_furies_lift` shows floor, lift room and store together.
- **Hospital** (approved 2026-12-09). Medical services lift and the Wyvern weapons lift are separate lifts in separate shafts.
- **Deep stores.** Weapons lift loading station behind the north door, L-shaped in three bays round the floor's blast vent shaft; the shaft is the Wyvern's, at the same plan position. Vent header duct runs in a grated floor trench.

### Answers and layouts side by side: what the game does (slice 5, 2026-12-28)

Where one of the 18 answers and a later approved floor differ, the later one counts.

- **Answer 3, stations of the build lines** (`content13/air/aircraft.json`, `factories`):
  - Basilisk 5: the answer, and the approved floor draws five (`tools/art/g13_floor_basilisk.gd`, "Five stations").
  - Wyvern 5 instead of 4: "Five-cell automated build line" above is later.
  - Gryphon 3: the answer.
  - Seraph 1 instead of 3: the flight floor is "refit only" above, and the approved module "builds one": one jig in which one
    aircraft goes through all its steps (`tools/art/g13_floor_seraph_module.gd`, "THE ONE-AIRFRAME BUILD LINE").
- **Answer 14, two casualty lifts:** both, as the approved Seraph and hospital floors draw them (lifts A and B), beside the
  medical services lift in its own shaft, which carries only medical stores (`sim/systems/air_hospital13.gd`).
- **Answer 17, the target mix:** numbers per drone type; the line that is furthest from its number is built first.
- **Answer 5:** Alert burns fuel or charge; Ready costs nothing.
- **Answer 7, Defense in a shortage:** where bunkers run their own grid (slice 3), an air floor draws 30 percent of its `power`
  value in the Defense class (15 for a factory; PROVISIONAL, `sim/systems/content13_s5.gd`).

## Bunker stack: every floor in one bunker (owner, 2026-12-10)

Checked by putting every approved floor on one plan grid (hall tile 0,0 = 0 m; rooms only behind the north and west
walls) and testing all 40,320 orders of the seven air floors and the maglev terminal floor
(`tools/art/g13_bunker_stack_fit.py`, results in `docs/g13/maglev/stack_fit.json`). Anything that runs between floors
(launch tubes, the Basilisk ramp, lift shafts) must miss every room it passes.

- **Order, shallow to deep:** Basilisk, Seraph, Hospital, Gryphon, Wyvern, Furies, Deep stores, then the maglev
  terminal floor (G13 LOG-05) as the deepest floor. Ordinary floors can sit between them. 0 conflicts.
- **Basilisk gets its own magazine** (owner, 2026-12-10). It no longer uses the shared weapons lift. This settles the
  Basilisk part of AIR-11.
- **The Wyvern weapons lift room gets a stop on the shared weapons lift** (owner, 2026-12-10). It also keeps its own
  shaft to the deep stores. The shared lift runs Gryphon, Wyvern, Furies, Deep stores, and on down to the maglev
  terminal floor's weapons lift room.
- **The Seraph cradle tube moves out of the Basilisk hangar** (owner, 2026-12-10), because Basilisk sits above Seraph
  and the tube used to rise through the Basilisk hangar. It moves 9 tiles east, to x 82-112 m, y -36 to -4 m
  (`TUBE` in `tools/art/g13_floor_seraph.gd`). The hall, its launch rails, the 24 m gate and every room are unchanged
  (owner's option C). Behind the gate, a transfer bay (x 46-82 m) takes the cradle nose-first. Its bogies swivel 90
  degrees, as at the refit traverser, and it rolls 36 m sideways onto the tube platform. The return is the same in
  reverse. The tube sits off the fixed floor screen, so **the Seraph floor pans east to it**, like the maglev
  terminal floor: full detail, every loop runs on the floor's clock on or off screen. All three Seraph views were
  redrawn (flight floor, module bought, attached rooms).
- **Floor-to-floor depth: 24 m (6 tiles)** (owner asked to set one, 2026-12-10). The deepest need between two
  neighbours in this order is 24.0 m: the hospital's medical services lift (platform up from 14 m below) over the
  Gryphon garage, with a 1.5 m slab and 2 m of rock (Inferred values), `tools/art/g13_bunker_floor_pitch.py`.
  Effects on approved art: the Seraph service lift (drawn 16 m) and the Furies weapons lift shaft (drawn 16 m) become
  24 m; the Basilisk ramp hatch (drawn 52 m) is 48 m up if Basilisk is floor 2.
- **Known limits:** the Basilisk ramp's path north is estimated (about 60 degrees, 52 m rise), not read from its
  model. "Hospital directly under Seraph" is inferred from the Seraph service lift. The central launch tube runs
  past the west wall of every floor above the deepest tube floor, so those floors cannot dig wings into that rock.

## Open for the owner

- PROVISIONAL sizes, costs and timings; the owner moved on to the art (2026-12-08) without changing them.
- The reading of the return rule above.
- The transport set-up swap time.
- Whether the strike fighter's missile bay also carries anti-air missiles. The owner picked only the missile bay and the
  nose cannon.

## Sources (web research, 2026-12-07/08)

- Wing folds (round 3):
  - [Swing wing (Wikipedia)](https://en.wikipedia.org/wiki/Swing_wing)
  - [Makhonine Mak-10 telescoping wing (Wikipedia)](https://en.wikipedia.org/wiki/Makhonine_Mak-10)
  - [XB-70 folding wingtips (NASA)](https://www.nasa.gov/centers/armstrong/history/experimental_aircraft/XB-70.html)
  - [LTV XC-142 tilt wing (Wikipedia)](https://en.wikipedia.org/wiki/LTV_XC-142)
  - [Folding wing, including the Fairey Gannet (Wikipedia)](https://en.wikipedia.org/wiki/Folding_wing)
  - [Closed wing (Wikipedia)](https://en.wikipedia.org/wiki/Closed_wing)

- Transport defences:
  - [C-17 flares (US Air Force)](https://www.af.mil/News/Article-Display/Article/713894/flares-keep-birds-in-the-sky)
  - [Air Force One defences (The Aviationist)](https://theaviationist.com/2018/10/23/these-are-the-systems-that-protect-air-force-one-from-heat-seeking-missiles/)
  - [Bomb bay: slide-out launchers on rails (Wikipedia)](https://en.wikipedia.org/wiki/Bomb_bay)
- Hidden lift, real:
  - [Ryan XV-5 Vertifan](https://en.wikipedia.org/wiki/Ryan_XV-5_Vertifan)
  - [Lilium Jet](https://en.wikipedia.org/wiki/Lilium_Jet)
  - [Aurora XV-24 LightningStrike](https://en.wikipedia.org/wiki/Aurora_XV-24_LightningStrike)
  - [Jetoptera (New Atlas)](https://newatlas.com/aircraft/jetoptera-bladeless-hsvtol/)
  - [Rolls-Royce LiftSystem](https://en.wikipedia.org/wiki/Rolls-Royce_LiftSystem)
  - [EWR VJ 101](https://en.wikipedia.org/wiki/EWR_VJ_101)
  - [Dornier Do 31](https://en.wikipedia.org/wiki/Dornier_Do_31)
  - [Bell X-22](https://en.wikipedia.org/wiki/Bell_X-22)
- Sci-fi inspiration only. Nothing here is copied from these ships:
  - [UD-4 dropship overview](https://www.avpcentral.com/ud-4-cheyenne-aliens-dropship-overview)
  - [Halopedia: VTOL](https://www.halopedia.org/VTOL)
  - [Halopedia: D77 Pelican](https://www.halopedia.org/D77-TC)
- Folding and launch:
  - [Switchblade](https://en.wikipedia.com/wiki/Switchblade_600)
  - [V-22 wing stow (Navy)](https://www.navy.mil/Press-Office/News-Stories/Article/3178207/frce-marks-maintenance-firsts-with-v-22-repairs)
  - [Soft/cold launch](https://en.wikipedia.org/wiki/Soft_launch_(missile))
  - [Hard launch](https://en.wikipedia.org/wiki/Hard_launch)
  - [Titan II](https://www.wikipedia.org/wiki/Titan_II)
  - [Željava Air Base](https://www.wikipedia.org/wiki/Zeljava_Air_Base)
  - [Carrier elevators](https://strasam.org/en/defense/naval-weapons-and-systems/vertical-logistics-on-floating-fortresses-the-elevator-systems-of-nimitz-and-ford-class-aircraft-carriers-4178)
- Sizes:
  - [F-35B (RAF)](https://www.raf.mod.uk/aircraft/lightning/)
  - [XQ-58 Valkyrie](https://www.wikipedia.com/wiki/XQ-58)
  - [CH-47 (US Army)](https://www.army.mil/article/137584)
- [EWR VJ 101C (vtol.org)](https://vtol.org/vstol/VSTOLWheel/EWRVJ101-C.htm): wingtip swivelling nacelles (Wyvern)
- [Dornier Do 31 (Deutsches Museum)](https://deutsches-museum.de/en/flugwerft-schleissheim/exhibition/helicopter-and-vtol-aircraft/dornier-do-31): lift-jet pods (Gryphon, Seraph)
- [XQ-58 rail launch (USAF)](https://www.afmc.af.mil/News/Photos/igphoto/2003112029): rocket-assisted rail launch (Basilisk)
- [Jetoptera bladeless propulsion (New Atlas)](https://newatlas.com/aircraft/jetoptera-bladeless-hsvtol/): ring thrusters (Furies)
