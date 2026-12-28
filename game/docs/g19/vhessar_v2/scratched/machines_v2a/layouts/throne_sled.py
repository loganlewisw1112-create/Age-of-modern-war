# b2-machines: Throne Sled concept sheet layout (copied from the 'lancer' entry, mood 0.5). Sizes from scenes/throne_sled/meta.json.
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  THRONE SLED  -  serpent-forged command dais',
    'subtitle': 'Machine sheet (M3), Lancer vocabulary (12:52 redesign Q7-Q11). Owner row: a serpent-forged dais that slithers on a coiled hull, carrying a '
                'seated Hierarch under a hood-canopy; aura; ritual stage. No legs, no boxes, no single eye (Q3 A, Q13 A).',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 52, 'ground': (0.5, 0.94), 'ruler': 7, 'title': 'FRONT', 'sub': 'Hierarch enthroned under the blade-hood canopy'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 70, 'ground': (0.5, 0.94), 'ruler': 7, 'title': 'SIDE', 'sub': '6.9 m across the coil, 6.5 m to the canopy top (20 m hull)'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 47, 'ground': (0.5, 0.94), 'title': 'BACK', 'sub': 'neck pillar, dorsal blades, team plates'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 43, 'ground': (0.5, 0.94), 'title': '3/4', 'sub': 'coil round a blade pedestal, star deck, canopy'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 30, 'ppm': 68, 'target': (0.1, 0.0, 4.1), 'el': 8, 'title': 'CANOPY HEAD + HIERARCH', 'sub': 'jaw-gun head over the bronze-circlet hood'},
        {'box': (2010, 480, 370, 250), 'scene': 'neutral', 'az': 20, 'ppm': 125, 'target': (2.6, 0.7, 1.0), 'el': 32, 'title': 'MIND CORE', 'sub': 'armoured hump on the front coil, slits'},
        {'box': (20, 745, 590, 650), 'scene': 'slither', 'az': 30, 'ppm': 62, 'el': 18, 'ground': (0.5, 0.86), 'title': '1  SLITHER (move)', 'sub': 'coil loosens, the tail sidewinds, the dais rides on top'},
        {'box': (620, 745, 590, 650), 'scene': 'venom_light', 'az': 40, 'ppm': 46, 'el': 12, 'ground': (0.62, 0.9), 'title': '2  VENOM LIGHT (attack, was sun_disc)', 'sub': 'Hierarch points, the canopy head fires over him'},
        {'box': (1220, 745, 590, 650), 'scene': 'ritual_stage', 'az': 30, 'ppm': 52, 'el': 30, 'ground': (0.5, 0.8), 'title': '3  RITUAL STAGE (signature)', 'sub': 'the coil unrolls into a ring arena round the dais'},
        {'box': (1820, 745, 560, 650), 'scene': 'aura_ward', 'az': 30, 'ppm': 62, 'el': 14, 'ground': (0.5, 0.92), 'title': '4  AURA WARD (defense)', 'sub': 'canopy closes down, cage of venom light'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 38, 'ground': (0.62, 0.92), 'ruler': 7, 'human': 0.16, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Throne Sled (v2)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: SPEC_v2 Q2/Q3/Q4/Q10/Q13, 12:52 redesign Q7-Q11, ORCH default)', 'lines': [
            'SPEC row + Q3/Q13: a war-serpent lies coiled round a jagged blade pedestal; the deck is a star of blade plates with bronze crown-teeth; it slithers by loosening the coil. "~6 m" read as the dais footprint: 6.9 m across, 20 m of hull (ORCH default, builder). Q7: blade-plate rings over cable muscle, venom conduits.',
            'Hood-canopy: the serpent\'s neck rises behind the blade throne and its fan of jagged blades spreads over the Hierarch (canopy-over-the-throne idea: ORCH default, builder). Q9 jaw-gun head: the venom-light beam replaces the v1 sun-disc; twin slits per side and a brow pair, never one eye. Q10 mind core in a hump on the coil, seen through slits.',
            'Seated Hierarch (Q2 3.3 m, Q4 power armour under a torn dark mantle, Q10 huge hood with the bronze circlet; kit predator, crouched onto the seat with a mantle drape: ORCH default, builder). Ritual stage: the coil unrolls into a ring arena with a venom-light ring. Aura ward: venom-light cage. Q11 worn black-green alloy, tarnished bronze. Team colour (blue) = deck plates, hull plates, mantle strips.',
        ]},
    ],
    'chips': {'at': (1332, 1714), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'),
        ((196, 146, 72), 'bronze edge'), ((36, 38, 28), 'mantle'), ((58, 122, 52), 'Hierarch scale'), ((196, 255, 58), 'acid venom'), ((60, 110, 190), 'team (shown)')]},
}
