# G12 catalog units: stats and roles (approved)

Status: **approved by the owner 2026-12-03 and wired in.** The numbers below are the ones in
`content/g12/defs_g12_catalog.json`; `tests/test_catalog12.gd` fails if a definition drifts from this table.

How the open points were settled (the draft's defaults stand):

- Paladin is its own small unit. It cuts damage to 0.4 for the one nearest friendly foot soldier within 1.2 tiles,
  for shots that come from inside its 90 degree front arc. It stops rifle, laser and autocannon fire; anti-tank
  rounds and shells go through. Rule: `sim/systems/catalog12.gd`.
- Overlord fires at ground targets only.
- One weapon per unit.
- Units are built in the existing buildings.
- Speeds are before the game-wide speed factor (`rules.g71_speed_mult`), like every other unit's.
- Stinger, Phantom, Watcher, Eclipse and Outrider are free-flying drones like the Combat Drone: no hangar, no
  rearming. Hornet, Harrier, Dreadwing, Raptor, Overlord, Falcon and Stormwing use the aircraft rules (hangar,
  fuel, rearm). Phantom uses the sniper's hide-when-still rule (hidden after holding still, seen inside 3 tiles).
- Sprites: `tools/art/g12_catalog.gd`, sheets in `docs/g12/contact/catalog_game_machine.png` and
  `catalog_game_human.png`. The art still needs the owner's sign-off at game size.

How to read it:

- **Based on** is the existing unit the numbers start from. Its own numbers are in brackets so the change is visible.
- HP, speed, sight and pop use the game's existing scales (rifleman-class infantry about 70 to 160 HP, a main tank
  about 1000, speed in tiles per second).
- Weapon is `damage / range / seconds between shots`. Where an existing weapon fits it is named; "new" means a new
  weapon entry with those numbers.
- Cost is `credits / salvage / ore`, then build time in seconds, then where it is built.
- Stage is the earliest stage the unit can be built.

## Machine AI (faction `machine`)

| ID | Unit | Role in play | Based on | HP | Speed | Sight | Pop | Weapon | Cost, time, built at | Stage |
|---|---|---|---|---|---|---|---|---|---|---|
| M-01 | Stinger | Cheap gun drone, built in pairs | Combat Drone (120 HP, 4.6) | 130 | 5.0 | 9 | 1 | `drone_gun` 6 / 5 / 0.5 | pair: 280 / 120 / 30, 16 s, Assembler | 8 |
| M-02 | Hornet | Attack drone against vehicles | Attack Helicopter (420 HP, 4.5) | 440 | 5.0 | 11 | 3 | new missile 45 / 7 / 2.0 | 720 / 260 / 150, 30 s, Launch Rail | 8 |
| M-03 | Harrier | Heavy gunship, slower and tougher than Hornet | Drone Carrier (450 HP, 3.8) | 620 | 4.4 | 11 | 4 | new rocket pod 55 / 7.5 / 2.0 | 900 / 320 / 200, 36 s, Launch Rail | 9 |
| M-04 | Dreadwing | Stealth bomber: flies in, drops, flies home | Stealth Strike Drone (700 HP, 8.5) | 760 | 8.0 | 12 | 5 | bomb load, 3 drops per sortie (Stealth Strike Drone has 2) | 1800 / 540 / 420, 48 s, Launch Rail | 10 |
| M-05 | Phantom | Unarmed spy drone, hidden while it holds still | Stalker Synth's hide-when-still rule; Micro Drone body (40 HP, 6.0) | 60 | 6.0 | 12 | 1 | none | 220 / 80 / 20, 12 s, Assembler | 9 |
| M-06 | Raptor | Fighter: kills aircraft | Interceptor Swarm (320 HP, 10.0) | 360 | 10.5 | 13 | 4 | new air-to-air missile 70 / 9 / 3.0 | 880 / 300 / 200, 34 s, Launch Rail | 9 |
| M-07 | Watcher | Tiny unarmed scout with long sight | Micro Drone (40 HP, 6.0, sight 7) | 40 | 5.5 | 14 | 0 | none | 150 / 40 / 10, 10 s, Assembler | 8 |
| M-17 | Eclipse | Tough hover gun drone, fires in any direction | Signal Wasp (180 HP, 6.2) | 220 | 5.6 | 11 | 2 | `laser_mg` 9 / 7 / 0.5 | 280 / 100 / 40, 18 s, Assembler | 9 |
| M-09 | Mauler | Fast four-legged close-combat machine | Packhunter Walker (380 HP, 4.6) | 520 | 4.2 | 10 | 2 | `g6_claw` 60 / 1.5 / 1.5 | 380 / 120 / 80, 20 s, Assembler | 9 |
| M-10 | Jackal | Fast wheeled raider | Scout Crawler (110 HP, 3.8) and human Robotic UGV (380 HP, 3.0) | 340 | 4.4 | 11 | 1 | `twin_ac` 14 / 7 / 0.45 | 280 / 100 / 60, 16 s, Crawler Works | 8 |
| M-11 | Juggernaut | Heaviest Machine tank | Hover Tank (1100 HP, 3.4) | 1900 | 2.2 | 9 | 6 | new heavy cannon 150 / 9 / 3.5 | 1300 / 360 / 460, 55 s, Crawler Works | 10 |
| M-12 | Rover | Armoured car: quicker and lighter than a tank | Tracked Platform (1050 HP, 2.6) | 620 | 3.6 | 10 | 3 | new gun 60 / 8 / 2.2 | 520 / 160 / 150, 30 s, Crawler Works | 9 |
| M-13 | Arachnid | Six-legged tank, crosses rough ground | Heavy Walker (950 HP, 2.1) | 1500 | 2.4 | 10 | 5 | `g6_hover_cannon` 105 / 8.5 / 3.0 | 1000 / 280 / 360, 48 s, Crawler Works | 10 |
| M-14 | Enforcer | Line infantry robot | Stalker Synth (450 HP, 3.0) | 520 | 2.8 | 10 | 2 | new rifle 16 / 7.5 / 0.45 | 420 / 130 / 100, 22 s, Assembler | 9 |
| M-15 | Goliath | Two-legged gun walker, 7 m tall | the existing Colossus Walker (4200 HP, 1.2), scaled down | 2200 | 1.6 | 11 | 7 | new twin cannon 120 / 10 / 3.0 | 1500 / 400 / 520, 60 s, Crawler Works | 10 |
| M-16 | Salvor | Salvage gatherer: 3 times the load of a Cargo Hauler | Cargo Hauler (220 HP, 2.8, carries 20, rate 3.0) | 700 | 2.2 | 7 | 2 | none. Carries 60, gather rate 6.0 | 420 / 60 / 80, 22 s, Core | 8 |

## Modern Human (faction `human_a`)

| ID | Unit | Role in play | Based on | HP | Speed | Sight | Pop | Weapon | Cost, time, built at | Stage |
|---|---|---|---|---|---|---|---|---|---|---|
| AH-01 | Outrider | Gun drone that escorts ground troops | Loyal Wingman Drone (260 HP, 5.4) | 200 | 5.2 | 11 | 1 | `heli_hmg` 14 / 7 / 0.5 | 360 / 110 / 70, 20 s, Motor Pool | 8 |
| AH-02 | Overlord | Heavy gunship: circles and shells ground targets | VTOL Dropship (1400 HP, 3.6) | 1500 | 3.8 | 12 | 7 | new side howitzer 120 / 10 / 4.0 | 1900 / 620 / 420, 52 s, Airfield | 10 |
| AH-03 | Falcon | Fighter: kills aircraft | Interceptor (340 HP, 10.0) | 380 | 10.5 | 13 | 4 | `aam_missile` 70 / 9 / 3.0 | 950 / 300 / 220, 34 s, Airfield | 9 |
| AH-04 | Stormwing | Lighter, faster, cheaper fighter | Interceptor (340 HP, 10.0) | 300 | 11.5 | 12 | 3 | `aam_missile` 70 / 9 / 3.0 | 800 / 260 / 180, 30 s, Airfield | 9 |
| AH-05 | Panthera | Fast close-combat robot that runs down infantry | Robot Dog (180 HP, 4.2) | 420 | 4.8 | 12 | 2 | new pounce 55 / 1.5 / 1.2 (half damage to light Machine units, owner 2026-12-06) | 400 / 120 / 80, 20 s, Motor Pool | 9 |
| AH-06 | Rampart | Small cheap gun robot | Robotic UGV (380 HP, 3.0) | 320 | 3.4 | 9 | 1 | `g6_ugv_gun` 12 / 8 / 0.35 | 240 / 80 / 50, 15 s, Motor Pool | 9 |
| AH-07 | Vanguard | Fast robot rifleman | Rifle Suit (700 HP, 2.2) | 380 | 3.6 | 10 | 1 | new rifle 12 / 7.5 / 0.45 | 340 / 110 / 60, 18 s, Barracks | 10 |
| AH-08 | Packhorse | Carries ammunition to troops | Robot Mule (280 HP, 3.6) and the ammo bearer rules (load 3) | 300 | 3.4 | 7 | 1 | none. Ammo load 6 | 260 / 70 / 30, 14 s, Motor Pool | 8 |
| AH-09 | Lifeline | Flying ambulance | Medevac Helicopter (520 HP, 6.0, 4 wounded) | 480 | 5.6 | 10 | 2 | none. Carries 6 wounded | 700 / 160 / 50, 30 s, Helipad | 9 |
| AH-10 | Paladin | Front shield for one soldier | Machine Shield Drone's shield rule (halves damage in a 120 degree arc) | 60 | 2.5 | 6 | 0 | none. Front wall: damage from the front arc (90 degrees) times 0.4, for one soldier | 180 / 60 / 30, 10 s, Barracks | 9 |

## Things that were decided (kept for the record)

1. ~~Name clashes~~ Settled 2026-12-03: every clashing name was changed; the table above uses the final names
   (list in `CATALOG_DESIGN_REFERENCES.md`).
2. **Paladin (was Guardian).** The draft makes it its own small unit that sits in front of one soldier. The other way is to make it
   a piece of equipment a squad carries. A separate unit is simpler to build and to see.
3. **Overlord.** The draft has it fire at ground targets only, like a real side-firing gunship. Say if it should also
   shoot aircraft.
4. **Second weapons.** Several designs show two weapons (Harrier chin gun, Juggernaut arm cannons, Enforcer launcher).
   Existing units fire one weapon each, so the draft gives each unit one. Second weapons would be extra work on the
   combat code, not just numbers.
5. **Build menus.** Sixteen new Machine units and ten new Human units will crowd the existing build menus. The draft
   puts them in the existing buildings; a "next-gen" tab or building is the alternative.
