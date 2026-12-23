# b2 (M7 machine redesign 3): Throne Sled concept sheet layout, from the 'lancer' entry (mood 0.5).
# Sizes from scenes/throne_sled/meta.json + scene dump (scratch/b2_measure.py).
LAYOUT = {
    'size': (2400, 1800),
    'mood': 0.5,
    'title': 'VHESSAR v2  |  THRONE SLED (machine redesign 3)  -  hovering command dais',
    'subtitle': 'M7 concept. Owner interview 21:02-22:14 (MQ1-MQ9): a floating dais of separated scale-plates round a command lattice, a seated Hierarch under a '
                'segmented plate vault, ion turrets, serpent sigil and runes. Hovers: no legs, no wheels, no boxes, no single eye, no Machine grey or orange.',
    'panels': [
        {'box': (20, 90, 380, 640), 'scene': 'neutral', 'az': 0, 'ppm': 60, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 7, 'title': 'FRONT', 'sub': 'lattice well before the throne, prow, turrets'},
        {'box': (410, 90, 820, 640), 'scene': 'neutral', 'az': 90, 'ppm': 72, 'el': 8, 'ground': (0.5, 0.93), 'ruler': 7, 'title': 'SIDE', 'sub': '7.3 m prow to rear, top 6.6 m, lowest plate 1.06 m clear'},
        {'box': (1240, 90, 380, 640), 'scene': 'neutral', 'az': 180, 'ppm': 60, 'el': 8, 'ground': (0.5, 0.93), 'title': 'BACK', 'sub': 'sigil backrest, team lame, rear turret'},
        {'box': (1630, 90, 750, 380), 'scene': 'neutral', 'az': 325, 'ppm': 44, 'el': 22, 'ground': (0.5, 0.93), 'title': '3/4', 'sub': 'separated deck plates, arcs in the gaps, vault over the throne'},
        {'box': (1630, 480, 370, 250), 'scene': 'neutral', 'az': 30, 'ppm': 95, 'el': 8, 'target': (-0.6, 0.0, 4.8), 'title': 'HIERARCH UNDER THE VAULT', 'sub': 'huge hood, bronze circlet rim, armour'},
        {'box': (2010, 480, 370, 250), 'scene': 'neutral', 'az': 35, 'ppm': 120, 'el': 18, 'target': (1.15, 0.0, 2.3), 'title': 'COMMAND LATTICE', 'sub': 'master crystal, geode ring, strut cage'},
        {'box': (20, 745, 590, 650), 'scene': 'glide', 'az': 30, 'ppm': 62, 'el': 20, 'ground': (0.5, 0.86), 'title': '1  GLIDE (move)', 'sub': 'nose down, vault tucked, rear plates stream'},
        {'box': (620, 745, 590, 650), 'scene': 'sun_disc', 'az': 35, 'ppm': 46, 'el': 14, 'ground': (0.62, 0.86), 'title': '2  SUN DISC (attack)', 'sub': 'vault fans open, plates lock, lattice flares; ion lance + turrets'},
        {'box': (1220, 745, 590, 650), 'scene': 'ritual_stage', 'az': 30, 'ppm': 46, 'el': 30, 'ground': (0.5, 0.8), 'title': '3  RITUAL STAGE (signature)', 'sub': 'deck plates float out into a ring arena, lattice rises'},
        {'box': (1820, 745, 560, 650), 'scene': 'aura_ward', 'az': 30, 'ppm': 54, 'el': 16, 'ground': (0.5, 0.86), 'title': '4  AURA WARD (defense)', 'sub': 'vault closes down, deck rims rise, dome of field light'},
        {'box': (20, 1410, 560, 370), 'scene': 'neutral', 'az': 35, 'ppm': 36, 'el': 12, 'ground': (0.62, 0.92), 'ruler': 7, 'human': 0.16, 'title': 'SCALE', 'sub': 'concept scale vs a 1.8 m human'},
    ],
    'strips': [
        {'box': (590, 1410, 720, 370), 'scale': 2, 'items': [
            ('UNIT:sprite_r1_k1', 1, 'Throne Sled (v3)'), ('soldier_k1', 1, 'Human trooper'),
            ('brute_r1_k1', 1, 'Machine brute'), ('vault_spider_r1_k1', 1, 'Machine vault spider')]},
    ],
    'texts': [
        {'box': (1320, 1410, 1060, 370), 'title': 'DESIGN (traces: machine redesign 3 interview MQ1-MQ9, ORCH default)', 'lines': ['MQ1 hovering AI construct: nothing touches the ground; lowest plate 1.06 m up, cast shadow plus a broken venom field-ring (ORCH default: hover 1-2 m, ground shadow). MQ4 role kept: command (ORCH default: Hierarch rider + aura). 7.3 m prow to rear, top 6.6 m (scene dump / meta).', 'MQ2 command lattice: hexagonal master crystal, geode ring, icosahedral strut cage, cold venom green; it floats in an open well at the front of the deck, before the throne, seen from every side (builder). Ritual stage lifts it into a ring of light; never one eye.', 'MQ3 16 separated scale-plate shards on field emitters, venom arcs in the gaps: 6 deck plates + 2 keel shards round the lattice, seat, sigil backrest and armrests, and a vault of 4 broad, short lames over the throne with two hooked fang shards on its lip (a hood, not fronds; builder). They lock open to fire, float out into the arena, close down to ward.', 'Seated Hierarch, current v2 look (Q2/Q4/Q10 via the Hierarch unit: power armour from the armour kit, torn dark mantle, huge hood with the bronze circlet rim, NO horns). MQ5 self-defence: two twin-barrel ion turrets, front-left and rear-right (asymmetric; builder). Sun disc (v1 id kept): plates lock, lattice flares and charges, ion lance + turret fire.', 'MQ6 worn black-green alloy, bronze lip under every plate, venom light. MQ7/MQ8 coiled-serpent sigil on the top lame and the backrest; invented runes on the main plates. Command aura = rune ground ring (Hierarch aura look); aura ward = dome of field meridians (ORCH default, builder). Team (shown blue) = enamel on prow, side decks, front and rear lames, mantle strips.'],
        },
    ],
    'chips': {'at': (1332, 1726), 'cols': [((34, 46, 37), 'worn alloy'), ((40, 58, 42), 'alloy'), ((150, 104, 50), 'tarnished bronze'), ((196, 146, 72), 'bronze edge / runes'),
        ((150, 236, 120), 'lattice crystal'), ((196, 255, 58), 'venom / ion light'), ((36, 38, 28), 'mantle'), ((60, 110, 190), 'team (shown)')]},
}
