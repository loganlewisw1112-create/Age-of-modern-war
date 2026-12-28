# b1 (M7 machine redesign 3): Lancer concept sheet layout, copied from the 'lancer' entry in layouts.py (mood 0.5).
# Sizes from scenes/lancer/meta.json (neutral: x -6.54..6.47 = 13.0 m, top 5.93 m; lowest plate 1.50 m, scene dump).
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  LANCER (machine redesign 3)  -  hovering AI construct, main battle',
    'subtitle': 'M7 concept. Owner interview 21:02-22:14 (MQ1-MQ9): a crystal-lattice mind held inside separated floating scale-plates, mounted ion cannon '
                'and missiles, serpent sigil and runes. Hovers: no legs, no wheels, no boxes, no single eye, no Machine grey or orange.',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 62, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 6, 'title': 'FRONT', 'sub': 'wing shards with sigils, mandibles, cannon bore'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 58, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 6, 'title': 'SIDE', 'sub': '13.0 m prow to sting, top 5.9 m, hovers 1.50 m clear'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 62, 'el': 8, 'ground': (0.5, 0.93), 'title': 'BACK', 'sub': 'tail spine, team bands, turret, lattice'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 50, 'el': 20, 'ground': (0.5, 0.92), 'title': '3/4', 'sub': 'separated shards on field emitters, arcs in the gaps'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 35, 'ppm': 70, 'el': 14, 'target': (0.3, 0.0, 3.2), 'title': 'LATTICE MIND', 'sub': 'master crystal, geode ring, strut cage'},
        {'box': (2010, 480, 370, 250), 'scene': 'kit_sigil_plate', 'az': 0, 'ppm': 120, 'el': 6, 'target': (0.0, 0.0, 0.95), 'title': 'SIGIL + RUNES (flank plate)', 'sub': 'serpent coiled round the lattice; invented glyphs'},
        {'box': (20, 745, 590, 650), 'scene': 'glide', 'az': 30, 'ppm': 60, 'el': 20, 'ground': (0.5, 0.78), 'title': '1  GLIDE (move)', 'sub': 'nose down, shards tucked, tail spine streams'},
        {'box': (620, 745, 590, 650), 'scene': 'beam_fire', 'az': 25, 'ppm': 48, 'el': 14, 'ground': (0.72, 0.8), 'title': '2  BEAM FIRE (attack)', 'sub': 'plates lock open, lattice flares, then ion beam + missiles'},
        {'box': (1220, 745, 590, 650), 'scene': 'overcharge', 'az': 20, 'ppm': 42, 'el': 14, 'ground': (0.7, 0.84), 'title': '3  OVERCHARGE LANCE (signature)', 'sub': 'rises, flanks swing into a blade corona, charge, huge beam'},
        {'box': (1820, 745, 560, 650), 'scene': 'shield', 'az': 30, 'ppm': 66, 'el': 12, 'ground': (0.52, 0.84), 'title': '4  SHIELD TILT (defense)', 'sub': 'flank shards close into an X shield wall'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 32, 'el': 12, 'ground': (0.6, 0.88), 'ruler': 6, 'human': 0.14, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Lancer (v3)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: machine redesign 3 interview MQ1-MQ9, ORCH default)', 'lines': [
            'MQ1 hovering AI construct: nothing touches the ground; lowest plate 1.50 m up, cast shadow plus a broken venom field-ring below (ORCH default: hover 1-2 m, ground shadow). MQ4 role kept: main battle; 13.0 m prow to sting, top 5.9 m (meta).',
            'MQ2 crystal-lattice mind at the centre: hexagonal master crystal, a geode ring of 8 satellite crystals, an icosahedral cage of glowing struts and crystal nodes; cold venom green, visible from every side, never one eye.',
            'MQ3 21 separated scale-plate shards float round it on bronze field emitters, venom arcs in the gaps and down the tail spine; they lock open to fire, swing into a blade corona (overcharge) and close into an X shield wall (defense).',
            'MQ5 + ORCH default (ion cannon + missile tubes): a 4.5 m ion cannon with five ion coils and muzzle prongs between two serrated mandible plates; 4-tube missile battery on the left shoulder; twin ion turret rear right (builder, asymmetry). Wind-up: plates lock, lattice flares, fire.',
            'MQ6 worn black-green alloy, bronze lip under every plate, venom-green light. MQ7/MQ8 coiled-serpent sigil on both swept wing shards; invented rune glyphs in bronze, lit green on prow and dorsal blade. Team (shown blue) = enamel bands on prow, lower flanks, tail, dorsal blade (ORCH default, builder).',
        ]},
    ],
    'chips': {'at': (1332, 1726), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'), ((196, 146, 72), 'bronze edge / runes'),
        ((150, 236, 120), 'lattice crystal'), ((196, 255, 58), 'venom / ion light'), ((98, 160, 24), 'dim field'), ((60, 110, 190), 'team (shown)')]},
}
