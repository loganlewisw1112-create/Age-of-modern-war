# b2-machines: Strider concept sheet layout (copied from the 'lancer' entry, mood 0.5). Sizes from scenes/strider/meta.json.
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  STRIDER  -  fast skirmish war-serpent',
    'subtitle': 'Machine sheet (M3), Lancer vocabulary (12:52 redesign Q7-Q11). Owner rows: sidewinds at speed, two-fang blade prow, '
                'pulse lance, phase dash. The v1 blade-legs are gone: slithers, no legs, no boxes, no single eye (Q3 A, Q13 A).',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 205, 'ground': (0.5, 0.86), 'ruler': 2, 'title': 'FRONT', 'sub': 'low, prow fangs forward, twin brow slits'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 104, 'ground': (0.42, 0.86), 'ruler': 2, 'title': 'SIDE', 'sub': '5 m along the body (7.3 m fang tip to stinger), top 1.4 m'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 190, 'ground': (0.5, 0.86), 'title': 'BACK', 'sub': 'small blade hood, team plates, stinger'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 120, 'ground': (0.55, 0.8), 'title': '3/4', 'sub': 'blade plates over cable muscle, conduits glowing'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 40, 'ppm': 200, 'target': (2.05, 0.0, 0.92), 'el': 8, 'title': 'TWO-FANG PROW', 'sub': 'hooked blade fangs, pulse lance, twin slits'},
        {'box': (2010, 480, 370, 250), 'scene': 'neutral', 'az': 60, 'ppm': 210, 'target': (-0.5, 0.41, 0.8), 'el': 50, 'title': 'MIND CORE', 'sub': 'armoured hump, glimpsed through slits'},
        {'box': (20, 745, 590, 650), 'scene': 'sidewind', 'az': 30, 'ppm': 108, 'el': 38, 'ground': (0.5, 0.58), 'title': '1  SIDEWIND (stride / move)', 'sub': 'sidewinder at speed on belly plates, hood folded flat'},
        {'box': (620, 745, 590, 650), 'scene': 'blade_cut', 'az': 25, 'ppm': 120, 'el': 18, 'ground': (0.55, 0.66), 'title': '2  BLADE CUT (attack)', 'sub': 'fangs scissor open, venom cut-arcs, hood flares'},
        {'box': (1220, 745, 590, 650), 'scene': 'pulse_lance', 'az': 60, 'ppm': 84, 'el': 16, 'ground': (0.5, 0.62), 'title': '3  PULSE LANCE (attack)', 'sub': 'rears, lance extends, pulse beam with shock rings'},
        {'box': (1820, 745, 560, 650), 'scene': 'phase_dash', 'az': 35, 'ppm': 62, 'el': 32, 'ground': (0.3, 0.62), 'title': '4  PHASE DASH (signature)', 'sub': 'flattens and smears: afterimage plates in venom light'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 95, 'ground': (0.62, 0.88), 'ruler': 2, 'human': 0.18, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 3, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Strider (v2)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: SPEC_v2 Q3/Q13, 12:52 redesign Q7-Q11, ORCH default)', 'lines': [
            'Q3/Q13 + SPEC row: a 5 m skirmish serpent that sidewinds at speed on belly plates; no legs (v1 blade-legs removed), no boxes. Q7 Lancer vocabulary: rings of angular blade-plates, tips swept back, over twisted cable muscle; venom conduits glow along both flanks; swept dorsal blade fins; blade stinger.',
            'SPEC row two-fang blade prow: a hooked alloy blade from each jaw corner, bronze cutting edge and venom groove; it opens into a scissor cut. Pulse lance: a bronze-ringed barrel under the skull, firing a pulse beam with shock rings. Q9: jaw-gun skull, two slit sensors per side plus a twin brow pair (never one eye).',
            'Q10 mind core in a small armoured hump, glimpsed only through slits under bronze vents. Q11 worn black-green alloy, tarnished bronze; acid glow only in conduits, slits, core and weapons. Small hood = light machine (ORCH default, builder). Phase dash = afterimages of glowing plates (ORCH default, builder). Team colour (shown blue) = enamelled plates and outer hood blades.',
        ]},
    ],
    'chips': {'at': (1332, 1714), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((30, 26, 24), 'cable'), ((150, 104, 50), 'tarnished bronze'),
        ((196, 146, 72), 'bronze edge'), ((150, 236, 120), 'core glow'), ((196, 255, 58), 'acid venom'), ((60, 110, 190), 'team (shown)')]},
}
