# b2-machines: Sentinel Obelisk concept sheet layout (copied from the 'lancer' entry, mood 0.5). Sizes from scenes/sentinel_obelisk/meta.json.
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  SENTINEL OBELISK  -  anti-air tower-serpent',
    'subtitle': 'Machine sheet (M3), Lancer vocabulary (12:52 redesign Q7-Q11). Owner row: slithers, then coils upright into a tower and fans its '
                'blade hood skyward to fire; uproots by uncoiling. No legs, no boxes, no single eye (Q3 A, Q13 A).',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 68, 'ground': (0.5, 0.94), 'ruler': 7, 'title': 'FRONT (planted)', 'sub': 'coiled upright, hood crown half-folded'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 68, 'ground': (0.55, 0.94), 'ruler': 7, 'title': 'SIDE (planted)', 'sub': '15 m along the body; 7.5 m tall coiled'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 68, 'ground': (0.5, 0.94), 'title': 'BACK', 'sub': 'dorsal blade vanes, team plates, coil base'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 42, 'ground': (0.5, 0.95), 'title': '3/4', 'sub': 'blade plates over cable muscle, conduits glowing'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 35, 'ppm': 100, 'target': (2.3, 0.17, 7.0), 'el': 8, 'title': 'JAW-GUN HEAD', 'sub': 'flak fang cannons, throat, twin slits'},
        {'box': (2010, 480, 370, 250), 'scene': 'neutral', 'az': 300, 'ppm': 150, 'target': (-0.25, -0.8, 2.25), 'el': 22, 'title': 'MIND CORE', 'sub': 'armoured hump on the coil, slits'},
        {'box': (20, 745, 590, 650), 'scene': 'move', 'az': 30, 'ppm': 52, 'el': 30, 'ground': (0.38, 0.62), 'title': '1  SLITHER (move)', 'sub': 'travels low, crown folded, head up'},
        {'box': (620, 745, 590, 650), 'scene': 'plant', 'az': 30, 'ppm': 72, 'el': 18, 'ground': (0.5, 0.86), 'title': '2  COIL-UP (plant, signature)', 'sub': 'coils into a tower; uproot plays it back (uncoil)'},
        {'box': (1220, 745, 590, 650), 'scene': 'aa_fire', 'az': 25, 'ppm': 37, 'el': 10, 'ground': (0.5, 0.96), 'title': '3  SKY FLAK (aa_fire, attack)', 'sub': 'head and crown turn skyward, fang cannons fire up'},
        {'box': (1820, 745, 560, 650), 'scene': 'bulwark_field', 'az': 30, 'ppm': 62, 'el': 15, 'ground': (0.5, 0.92), 'title': '4  BULWARK FIELD (defense)', 'sub': 'crown spread as a canopy, venom-light rings rise'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 40, 'ground': (0.62, 0.92), 'ruler': 7, 'human': 0.18, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Sentinel Obelisk (v2)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: SPEC_v2 Q3/Q13, 12:52 redesign Q7-Q11, ORCH default)', 'lines': [
            'SPEC row + Q13: an anti-air serpent that slithers low, then coils to deploy: the last 9 m wind into a grounded coil base and the front 5.6 m stands up as a swaying tower (7.5 m to the crown). Uproot = uncoil. No legs, no boxes. Q7 Lancer vocabulary: blade-plate rings over cable muscle, venom conduits, tall dorsal blade vanes.',
            'SPEC "hood crown": a full ring of jagged blades round the head; folded it lies down the neck, firing it opens skyward like a crown while the head turns straight up. Q9 jaw-gun head: fang cannons fire flak blade-darts that burst high (bursts ~5-7 m above the head: ORCH default, builder); two slit sensors per side, never one eye.',
            'Q10 mind core in an armoured hump on top of the coil, glimpsed only through slits. Q11 worn black-green alloy, tarnished bronze; acid glow only in conduits, slits, core and weapons. Bulwark field = jagged venom-light rings round the tower (ORCH default, builder). Team colour (shown blue) = enamelled plates and outer crown blades.',
        ]},
    ],
    'chips': {'at': (1332, 1714), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((30, 26, 24), 'cable'), ((150, 104, 50), 'tarnished bronze'),
        ((196, 146, 72), 'bronze edge'), ((150, 236, 120), 'core glow'), ((196, 255, 58), 'acid venom'), ((60, 110, 190), 'team (shown)')]},
}
