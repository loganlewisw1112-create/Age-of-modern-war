# b1 (M7 machine redesign 3): Strider concept sheet layout (from the 'lancer' entry, mood 0.5).
# Sizes from scenes/strider/meta.json (neutral: x -2.93..3.46 = 6.4 m, top 3.52 m; lowest plate 1.22 m, scene dump).
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  STRIDER (machine redesign 3)  -  hovering AI construct, fast skirmisher',
    'subtitle': 'M7 concept. Owner interview 21:02-22:14 (MQ1-MQ9): a small crystal-lattice mind in a dart of separated floating shards, pulse lance, '
                'edge-blades that swing out as scythes, phase dash. Hovers: no legs, no boxes, no single eye, no Machine grey or orange.',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 95, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 4, 'title': 'FRONT', 'sub': 'lattice over the prow, mandibles, wing blades'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 105, 'el': 8, 'ground': (0.47, 0.93), 'ruler': 4, 'title': 'SIDE', 'sub': '6.4 m prow to tail, top 3.5 m, hovers 1.2 m clear'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 95, 'el': 8, 'ground': (0.5, 0.93), 'title': 'BACK', 'sub': 'sigil scales, dorsal blade, tail slivers'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 78, 'el': 20, 'ground': (0.5, 0.92), 'title': '3/4', 'sub': 'separated shards on field emitters, arcs in the gaps'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 35, 'ppm': 105, 'el': 16, 'target': (0.0, 0.0, 2.25), 'title': 'LATTICE MIND', 'sub': 'small master crystal, geode ring, strut cage'},
        {'box': (2010, 480, 370, 250), 'scene': 'kit_sigil_plate', 'az': 0, 'ppm': 200, 'el': 6, 'target': (0.0, 0.0, 0.95), 'title': 'SIGIL + RUNES (dorsal scale)', 'sub': 'serpent coiled round the lattice; invented glyphs'},
        {'box': (20, 745, 590, 650), 'scene': 'blade_cut', 'az': 20, 'ppm': 80, 'el': 22, 'ground': (0.45, 0.8), 'title': '1  BLADE CUT (attack)', 'sub': 'edge-blades swing out and lock as scythes, lattice flares, the scissor cut'},
        {'box': (620, 745, 590, 650), 'scene': 'pulse_lance', 'az': 25, 'ppm': 56, 'el': 16, 'ground': (0.74, 0.8), 'title': '2  PULSE LANCE (attack)', 'sub': 'mandibles part, lattice flares, ion pulse with a shock ring'},
        {'box': (1220, 745, 590, 650), 'scene': 'phase_dash', 'az': 35, 'ppm': 56, 'el': 24, 'ground': (0.62, 0.8), 'title': '3  PHASE DASH (signature)', 'sub': 'tucks and smears forward: venom-glass afterimages behind'},
        {'box': (1820, 745, 560, 650), 'scene': 'light_guard', 'az': 30, 'ppm': 88, 'el': 14, 'ground': (0.5, 0.82), 'title': '4  LIGHT GUARD (defense)', 'sub': 'edge-blades cross over the lattice'},
        {'box': (20, 1410, 560, 370), 'scene': 'stride', 'az': 35, 'ppm': 52, 'el': 12, 'ground': (0.62, 0.88), 'ruler': 4, 'human': 0.14, 'title': 'SCALE (stride glide)', 'sub': 'concept scale vs a 1.8 m human; stride: nose down, tucked'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Strider (v3)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: machine redesign 3 interview MQ1-MQ9, ORCH default)', 'lines': [
            'MQ1 hovering AI construct: nothing touches the ground; lowest shard 1.22 m up, cast shadow plus a broken venom field-ring (ORCH default: hover 1-2 m). MQ4 role kept: fast skirmisher; 6.4 m prow to tail, top 3.5 m (meta); sleek dart, low and wide.',
            'MQ2 the same crystal-lattice mind as the Lancer at 0.78 m cage radius, open above the prow so it reads from every side. MQ3 11 separated shards on bronze field emitters, venom arcs in the gaps: prow, two mandible fangs, two hooked edge-blades, two sigil scales, dorsal blade, keel, two tail slivers.',
            'MQ5 + ORCH default (fast ion skirmisher): a 2.5 m pulse lance (ion barrel, three coils, muzzle prongs) between the mandibles. Blade cut (builder): the edge-blades swing forward as scythes; pulse lance: mandibles part. Every attack winds up: shards lock, lattice flares, then strike (ORCH default).',
            'Phase dash (ORCH default): tucks and smears forward, leaving venom-glass afterimages of its shards. Light guard (builder): the edge-blades cross in front of the lattice.',
            'MQ6 worn black-green alloy, bronze lips, venom-green light. MQ7/MQ8 coiled-serpent sigil on both dorsal scales; invented bronze rune glyphs, lit green on prow and dorsal blade. Team (shown blue) = enamel bands on prow, dorsal blade, left tail sliver (ORCH default, builder).',
        ]},
    ],
    'chips': {'at': (1332, 1726), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'), ((196, 146, 72), 'bronze edge / runes'),
        ((150, 236, 120), 'lattice crystal'), ((196, 255, 58), 'venom / ion light'), ((98, 160, 24), 'dim field'), ((60, 110, 190), 'team (shown)')]},
}
