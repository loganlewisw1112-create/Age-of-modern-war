# b8 (M8 legged AI mechs): War Ziggurat concept sheet layout (from the ai_ravager vehicle entry, mood 0.5).
# Sizes from scenes/ai_ziggurat/meta.json (neutral: top 18.0 m at the mast tip, 12.7 m across the feet, 20.2 m nose of the cannon to the rear toes).
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  WAR ZIGGURAT (ai_ziggurat, M8)  -  AI 4-legged walking fortress',
    'subtitle': 'M8 concept. Owner interview AQ1-AQ3 + AQ7: main heavy plasma cannon, missile batteries, side plasma turrets, artillery mode (legs plant and brace), '
                'mobile field command centre, garrison for 5 Vhessar warriors. Guns at the 03:32 bar. Never one eye, no Machine grey or orange.',
    'panels': [
        {'box': (20, 90, 470, 700), 'scene': 'neutral', 'az': 0, 'ppm': 32, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 18, 'title': 'FRONT', 'sub': 'cannon mantlet, core, sensor band, banner'},
        {'box': (500, 90, 560, 700), 'scene': 'neutral', 'az': 90, 'ppm': 26, 'el': 8, 'ground': (0.62, 0.9), 'ruler': 18, 'title': 'SIDE', 'sub': '18.0 m to the mast tip; 4 terraced tiers'},
        {'box': (1070, 90, 470, 700), 'scene': 'neutral', 'az': 180, 'ppm': 32, 'el': 8, 'ground': (0.5, 0.93), 'title': 'BACK', 'sub': 'garrison ramp (shut), banners, team plates'},
        {'box': (1550, 90, 830, 440), 'scene': 'neutral', 'az': 325, 'ppm': 19, 'el': 18, 'ground': (0.5, 0.93), 'title': '3/4', 'sub': '12.7 m across the feet; rune pylons, mast array'},
        {'box': (1550, 540, 270, 250), 'scene': 'neutral', 'az': 25, 'ppm': 44, 'el': 14, 'target': 'head', 'title': 'COMMAND DECK', 'sub': 'sensor band, mast array'},
        {'box': (1830, 540, 270, 250), 'scene': 'kit_cannon', 'az': 40, 'ppm': 52, 'el': 20, 'target': (-2.4, 0.0, 1.2), 'title': 'CANNON BREECH', 'sub': 'capacitors, lock wheel, dampers'},
        {'box': (2110, 540, 270, 250), 'scene': 'kit_cannon', 'az': 25, 'ppm': 56, 'el': 14, 'target': (4.3, 0.0, 1.2), 'title': 'EMITTER CROWN', 'sub': 'coil packs, ported collar, prongs'},
        {'box': (20, 810, 590, 620), 'scene': 'plasma_cannon', 'az': 30, 'ppm': 22, 'el': 12, 'ground': (0.42, 0.9), 'title': '1  PLASMA CANNON (wind-up)', 'sub': 'capacitors, coils and the crown flare, core opens; then a plasma lance'},
        {'box': (620, 810, 590, 620), 'scene': 'missile_battery', 'az': 30, 'ppm': 22, 'el': 12, 'ground': (0.45, 0.92), 'title': '2  MISSILE BATTERY (attack)', 'sub': 'batteries rise and tilt, hatches open, warheads launch'},
        {'box': (1220, 810, 580, 620), 'scene': 'siege_deploy', 'az': 30, 'ppm': 19, 'el': 12, 'ground': (0.4, 0.9), 'title': '3  SIEGE DEPLOY + ARTILLERY FIRE', 'sub': 'legs spread and plant, piles driven, hull drops, cannon elevates and fires'},
        {'box': (1810, 810, 570, 620), 'scene': 'garrison_hatch', 'az': 145, 'ppm': 22, 'el': 16, 'ground': (0.55, 0.86), 'title': '4  GARRISON HATCH (signature)', 'sub': 'hull kneels, ramp telescopes down from a lit bay, 5 Vhessar warriors deploy'},
        {'box': (20, 1450, 520, 330), 'scene': 'neutral', 'az': 30, 'ppm': 13, 'el': 8, 'ground': (0.6, 0.93), 'ruler': 18, 'human': 0.16, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (550, 1450, 640, 330), 'scale': 1, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'War Ziggurat (1x)'), ('soldier_k1', 1, 'Human trooper'), ('mega_walker_r1_k1', 1, 'Machine mega walker (same body type)')]},
    ],
    'texts': [
        {'box': (1200, 1450, 1180, 330), 'title': 'DESIGN (traces: M8 interview AQ1-AQ3, AQ7, owner 03:32 gun bar, ORCH default)', 'lines': [
            'AQ7 walking fortress: 18.0 m to the mast tip (meta, neutral), hull 8.8 x 7.8 m, 12.7 m across the feet. ORCH default (builder): a stepped ziggurat hull of four riveted terraced tiers on 4 massive armoured column legs (knees fore and aft, clawed feet), not the Machine mega walker (grey box on splayed spider legs).',
            'AQ7 + AQ1 main heavy plasma cannon (plasma_cannon_v2, 03:32 gun bar): 10 m coil-wrapped barrel, capacitor banks, breech lock wheel, recoil dampers, targeting array, emitter crown, in a riveted sigil mantlet on trunnions; it all flares before the shot (wind-up).',
            'AQ7 missile batteries (missile_rack_v2, 2 x 9 warheads) rise and tilt on lift brackets, hatches open; side plasma turrets (twin plasma_cannon_v2 + 3-lens array) on the lower flanks (point_defense).',
            'AQ7 artillery mode: siege_deploy spreads and plants the legs, drives bronze anchor piles, locks brace struts and drops the hull 2.6 m; the cannon elevates 35 degrees for the long-range siege shot (artillery_fire); undeploy reverses it.',
            'AQ7 field command centre + garrison: command deck with a sensor band (8-lens cluster + 3-lens arrays, never one eye) and an antenna mast array; garrison_hatch: the hull kneels, the rear ramp telescopes down from a lit bay, 5 Vhessar warriors (kit predators) file out.',
            'AQ1-AQ3: riveted panels, panel breaks, bronze trim, buttresses, actuators, pistons, vents; carved serpent sigils + lit rune bands on every tier, 4 rune pylons; lattice core in tier 3\'s face, flaring on attacks. Team (blue): banners, flank panels, thighs, racks, turrets, ramp.',
        ]},
    ],
    'chips': {'at': (1212, 1726), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'), ((196, 146, 72), 'bronze trim / rivets'),
        ((150, 236, 120), 'lattice crystal'), ((196, 255, 58), 'venom glow'), ((98, 160, 24), 'dim rune'), ((60, 110, 190), 'team (shown)')]},
}
