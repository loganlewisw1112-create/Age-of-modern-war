# b2 (M7 machine redesign 3): Sentinel Obelisk concept sheet layout, from the 'lancer' entry (mood 0.5).
# Sizes from scenes/sentinel_obelisk/meta.json + scene dump (scratch/b2_measure.py).
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  SENTINEL OBELISK (machine redesign 3)  -  hovering anti-air tower',
    'subtitle': 'M7 concept. Owner interview 21:02-22:14 (MQ1-MQ9): an obelisk of separated scale-plates round an upright crystal lattice; missile pods and ion flak '
                'on the pylons; plants by locking into a tower held by field-spikes. Hovers: no legs, no wheels, no boxes, no single eye, no Machine grey or orange.',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 74, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 7, 'title': 'FRONT (hover)', 'sub': 'missile pod left, ion flak right'},
        {'box': (410, 90, 410, 640), 'scene': 'neutral', 'az': 90, 'ppm': 74, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 7, 'title': 'SIDE (hover)', 'sub': '3.6 m across, top 5.9 m, 1.10 m clear'},
        {'box': (830, 90, 400, 640), 'scene': 'plant', 'az': 90, 'ppm': 62, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 8, 'title': 'SIDE (planted)', 'sub': 'tower 7.45 m, 2.1 m clear; stakes in a 2.5 m ring'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 74, 'el': 8, 'ground': (0.5, 0.93), 'title': 'BACK (hover)', 'sub': 'sigil pylon, team pylon, pods'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 50, 'el': 24, 'ground': (0.5, 0.94), 'title': '3/4 (hover)', 'sub': 'pylons, capstone, collar; arcs in the gaps'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 0, 'ppm': 105, 'el': 10, 'target': (0.0, 0.0, 2.75), 'title': 'LATTICE MIND', 'sub': 'upright core in the front gap of the pylons'},
        {'box': (2010, 480, 370, 250), 'scene': 'kit_sigil_plate', 'az': 20, 'ppm': 54, 'el': 8, 'target': (0.2, 0.0, 1.75), 'title': 'SIGIL PYLON + ION FLAK', 'sub': 'serpent sigil, runes, rotary flak pod'},
        {'box': (20, 745, 590, 650), 'scene': 'glide', 'az': 30, 'ppm': 70, 'el': 20, 'ground': (0.5, 0.88), 'title': '1  GLIDE (move)', 'sub': 'nose down, pylons tucked, collar streams'},
        {'box': (620, 745, 590, 650), 'scene': 'plant', 'az': 30, 'ppm': 56, 'el': 18, 'ground': (0.5, 0.88), 'title': '2  PLANT (signature)', 'sub': 'pylons lock into a tower; field-spikes stake the ground'},
        {'box': (1220, 745, 590, 650), 'scene': 'aa_fire', 'az': 25, 'ppm': 44, 'el': 6, 'ground': (0.5, 0.95), 'title': '3  AA FIRE (attack)', 'sub': 'plates lock, lattice flares; missiles + ion flak upward'},
        {'box': (1820, 745, 560, 650), 'scene': 'bulwark_field', 'az': 30, 'ppm': 54, 'el': 18, 'ground': (0.5, 0.88), 'title': '4  BULWARK FIELD (defense)', 'sub': 'pylons step out, hex field wall rises'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 40, 'el': 12, 'ground': (0.62, 0.92), 'ruler': 7, 'human': 0.16, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Sentinel Obelisk (v3)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: machine redesign 3 interview MQ1-MQ9, ORCH default)', 'lines': ['MQ1 hovering AI construct: nothing touches the ground; hover: lowest plate 1.10 m up, cast shadow plus a broken venom field-ring (ORCH default: hover 1-2 m). MQ4 role kept: anti-air that roots in place. 3.6 m across the pylons, top 5.9 m hovering, 7.45 m as a locked tower (scene dump / meta).', 'MQ2 crystal-lattice mind upright in the core: hexagonal master crystal, geode ring, icosahedral strut cage, cold venom green; seen through the open gaps between the four diagonal pylons from every side; never one eye.', 'MQ3 10 separated scale-plate shards on field emitters, venom arcs in the gaps: 4 tall pylons on the diagonals, a 3-shard capstone, a 3-shard collar. Plant (ORCH default: plates lock into a tower): pylons lock upright, the tower rises, the collar flattens and fires 6 field-spikes that fly free and embed as crystal stakes in a ground ring (light, no tethers, never legs; builder).', 'MQ5 + ORCH default (AA missile pods + ion flak): a 6-tube and a 4-tube missile pod on the front-left and rear-right pylons, rotary ion flak pods on the other two (asymmetric; builder). aa_fire only when planted: pylons lock, hardware swings skyward, lattice flares and charges, then missiles launch and flak bolts burst high. Bulwark field: pylons step out, hex field wall rises (builder).', 'MQ6 worn black-green alloy, bronze lip under every plate, venom light. MQ7/MQ8 coiled-serpent sigil on the front-right and rear-left pylons, invented runes on every plate, lit green on the capstone. Team (shown blue) = enamel bands on the front-left and rear-right pylons and the front cap shard (ORCH default, builder).']},
    ],
    'chips': {'at': (1332, 1726), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'), ((196, 146, 72), 'bronze edge / runes'),
        ((150, 236, 120), 'lattice crystal'), ((196, 255, 58), 'venom / ion light'), ((98, 160, 24), 'dim field'), ((60, 110, 190), 'team (shown)')]},
}
