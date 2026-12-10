# G13 underground air wing: owner design decisions (working notes)

Started 2026-12-07/08 with the owner, in Q&A. Not yet in `docs/G13_SCOPE.md`. No build (owner rule: no G13 build until they say).

## Owner's brief (2026-12-07)
Launchable air vehicles that are built inside an UNDERSTRIKE bunker, each with its own NEW development facility/factory room.
Each launches its own way from inside the bunker. Picture a deep central tube up to a ground launch portal, with separate
launch bays/factories opening onto it. Each is a NEW VTOL with folding wings and no visible rotors. Human A only, built
only in and through an UNDERSTRIKE bunker. Advanced: each must be unlocked through a few separate upgrades/unlocks first.
Researched on the web, as with earlier development.

## Decided so far
| # | Aircraft | Crew | Launch | Hidden lift | Notes |
|---|---|---|---|---|---|
| 1 | Strike VTOL fighter | Crewed | Hover-climbs up the central tube | Rear swivel nozzle + 2 wingtip swivel nacelles ("quickest agility and speed") | Owner's own mix of systems 4 and 7 |
| 2 | Assault transport | Crewed + troops | A platform slides straight out of its bay into the tube at that floor (it does NOT ride to the top), then it hover-climbs | Corner thrust pods (4 swivelling armoured jet pods) | |
| 3 | Air-defence interceptor | Uncrewed | Sled catapult | Drop-down lift turbines (swing out of the hull, fold flush) | |
| 4 | Heavy medevac / rescue | Crewed | Cradle lift, full height, in its OWN lift tube(s) per bunker, from the med-bay facility | (open) | Up to 16 stretchers max + 6 medics + 4 crew + 2 security/defence |
| 5 | Recon/strike drone swarm | Uncrewed | Cold-gas salvo of 6, revolver-style: one at a time, magazine rotates; auto-reloads 6 more after a medium cooldown | Bladeless ring thrusters | |

Layout: one central tube with the factory bays stacked on different floors opening onto it, one ground portal (medevac excepted: own tube).

## Lift-system names used in the Q&A
1 fans inside the wing (Ryan XV-5) · 2 tilting flap fans (Lilium, XV-24) · 3 bladeless rings (Jetoptera) ·
4 lift fan + swivel nozzle (F-35B) · 5 corner thrust pods (ideas: Halo/Mass Effect dropships; real Bell X-22) ·
6 belly lift-jet grid under louvres (ideas: Aliens dropship; real Dornier Do 31) · 7 wingtip swivel nacelles (real EWR VJ 101C) ·
8 drop-down lift turbines (sci-fi invention). Sci-fi entries are inspiration only; no film or game ship is copied.

## Decided in round 4-5 (2026-12-08)
- **Medevac lift:** 6 belly lift-jet grid.
- **Strike lift:** 4-point: front lift fan behind a spine door + rear swivel nozzle + 2 wingtip swivel nacelles (owner chose 4-point over 3-point).
- **Unlocks:** a chain per aircraft: Stage 10 → build the Launch Tube & Portal → 3 research unlocks for that aircraft (airframe, lift system, its launch system) → build its factory. Each aircraft's chain is separate.
- **Return:** owner: "a mix of back down the tube + surface pad, then down; the drones fly back and drop into the reload feature of the magazine". Then: "mix of option 1 and 2" (option 1: tube if free, else pad; option 2: fixed per aircraft).
  My reading (to confirm): each aircraft has a fixed default (strike and interceptor: tube; transport: pad; medevac: its own cradle tube; drones: magazine), and when its default is blocked (launch under way, damaged tube or portal) it falls back to the other.
- **Wing folds (matched set):** Strike B swing back (nacelles stay on the tips); Transport A fold up at mid-wing; Interceptor D telescoping (slides out after the catapult shot); Medevac C whole wing turns on a ring; Drones B swing back (spring-loaded, snap open after ejection).
- **Facilities:** a whole floor each (new floor type) + an attached hangar. More hangars can be built, depending on the aircraft type, how many aircraft, and whether the ground has been dug out.
- **Where:** a new slice right after slice 4 (rail and hubs). G13 goes from 7 slices to 8.

## Decided in round 6-7 (2026-12-08)
- **Strike arms:** internal missile bay (guided air-to-ground missiles behind doors) + nose cannon.
- **Transport load:** two set-ups: 16 troops (two 8-man squads) + 2 crew + 2 door gunners, OR 8 troops (one squad) + one light vehicle. (Swapped in its bay before launch; to confirm.)
- **Interceptor:** auto-scrambles when enemy aircraft, drones or missiles come in range of the bunker, returns when they're gone; can also be sent out manually. Air-to-air missiles + gun.
- **Drone swarm modes:** kamikaze strike, grenade-drop strike, jamming/decoy. Recon dropped (owner). Owner: "any reloading for the drones has a period of delay while they reload and get relaunched".
- **Medevac:** uses the existing wounded/auto-evac system (`sim/systems/medical.gd`: wounded slots, auto-evac area, carry to a hospital); its hospital is the bunker med bay. (To confirm.)
- **Portal door:** iris door, heavily fortified, heavy armour, camouflaged, and defended. Same for the medevac's portal.
- **Interceptor launch:** its OWN launch tube, "fully designed and scoped". It can launch every interceptor built in the bunker one after another.
  This replaces "rail up the central tube wall".
- **Hangars:** sized per aircraft: strike 2, interceptor 3, transport 1, medevac 1, drones 2 reload racks of 6 (12). Each extra hangar needs its own dug-out space.

## Owner note (2026-12-08), mid-Q&A
"after we plan out the design(s) for everything im asking for here --- lets also fully do the art/fully develop each aircraft/launch feature/the tube/
the everything concerning this for me to see visually and see actually how itll look in the game --- we'll simply 'attach' these along with the g13 plan
so its already relatively done in full if posible". This is the owner's go-ahead for the art of this feature only. It is not a go-ahead for the G13 build.

## Decided in round 8 (2026-12-08)
- **Interceptor tube:** an angled ramp tube (about 60 degrees) from the interceptor floor to its own iris portal. The sled throws each interceptor out; a loader moves the next onto the returned sled.
- **Launch gap:** about 4 s between interceptors.
- **Portal defences:** pop-up gun turrets + point-defence guns + armoured blast collar.
- **Art steps:** web image research → contact sheets of every item for owner approval → full animated sheets.
- **Owner note:** "the strike fighter ALSO will have a slide out platform --- make sure the launch sequences are timed perfectly even if multiple of different types on different levels are launching".

Full design written to `docs/g13/AIR_WING_DESIGNS.md`.
