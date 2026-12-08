# ai12x: Shadow computer player builds its barracks and factory

Done 2026-12-07 (G12 close-out fixes). File changed: `sim/ai/ai_econ.gd`. New test: `tests/test_ai12x.gd`.

## What was wrong

On river_crossing_s the Shadow computer player built almost nothing: its safehouse, one cache, and nothing else in
10 minutes. Three causes, one after the other:

1. Its barracks (`x_underground_barracks`) needs a Tunnel Entrance first. The computer player asked for the
   barracks over and over, never got a legal site for it, and never built the Tunnel Entrance. Its log said "no
   legal site found for x_underground_barracks" 12 to 15 times per match, on every map tried.
2. Its factory (`x_underground_factory`) needs a Weld Shop. The computer player only builds the Weld Shop (its
   refinery) after the factory, so the factory never came either.
3. With Land use on, once 1 and 2 were fixed, it still never paid for the factory. Credits went to soldiers and to
   rebuilding sappers while it waited, and salvage piled up to 1700 unused. The humans and the Machine sell or buy
   on the market through their G6 module; Shadow has no G6 buildings, so that module never runs for it.

## What changed

- A barracks or factory that needs another building first now builds that building first, then itself. While the
  needed building is going up, the rest of the build order carries on. Barracks and factories with no such need
  (every human and Machine one) take the same path as before.
- A side with no G6 module (only Shadow today) sells spare salvage on the market while it saves for a building it
  cannot pay for: 100 salvage at a time, at most once every 20 s, and only salvage beyond what the building needs
  plus 300 kept for units. It stops as soon as it has the credits. Each unit sold lowers the shared salvage price by 1%, down to its 40%
floor, and the price takes 180 s to drift back. Measured: the first 100-salvage sale pays about 122 credits, each
later one 20 s after it pays 84. While Shadow saves this way, every side sees the floor price (sell 0.84, buy 1.2
credits instead of 3). That is a side effect on the shared market for the owner to judge.

## Numbers (Shadow computer player against the Machine computer player, 600 s)

Before the fix (old `ai_econ.gd` loaded in the same process): 1 or 2 buildings, 12 to 15 "no legal site" lines,
no barracks, no factory, on river_crossing_s and on the three maps below.

After:

| Map, seed | Land use | Barracks done | Weld Shop done | Factory done | Salvage sales | Buildings | Units trained |
|---|---|---|---|---|---|---|---|
| river_crossing_s, 1 | off | 85 s | 114 s | 171 s | 0 | 6 | 19 |
| river_crossing_s, 2 | off | 87 s | 118 s | 171 s | 0 | 6 | 21 |
| river_crossing_s, 1 | on | 114 s | 152 s | 356 s | 8 | 7 | 22 |
| river_crossing_s, 2 | on | 127 s | 162 s | none | 7 | 6 | 29 |
| coastal_front_m, 1 | off | 84 s | 108 s | 193 s | 0 | 6 | 25 |
| coastal_front_m, 1 | on | 109 s | 142 s | 392 s | 8 | 7 | 28 |
| industrial_heartland_m, 1 | off | 75 s | 109 s | 205 s | 0 | 6 | 22 |
| industrial_heartland_m, 1 | on | 111 s | 147 s | 322 s | 6 | 7 | 22 |
| valley_conquest_l, 1 | off | 75 s | 109 s | 190 s | 0 | 6 | 22 |
| valley_conquest_l, 1 | on | 112 s | 146 s | 315 s | 6 | 7 | 27 |

"Barracks done" is when it finished; it was placed about 15 s earlier. "Units trained" counts every unit made,
sappers too. Probe: `.plan/s12/tmp/ai12xc/match_p.gd`; outputs in `.plan/s12/tmp/ai12xe/`.

## Checks

- `bash tests/run.sh --only=test_ai12x`: `RESULT pass=6 fail=0 files=1`. The six tests: the needed building comes
  first and the barracks waits while it is going up; human and Machine barracks have no extra step; Shadow has its
  barracks up by 120 s (Land use off) with no "no legal site" line; the salvage sale raises credits, waits 20 s
  before the next one, and does not sell salvage that is not spare; a human side never sells through this path;
  with Land use on, seed 1, the factory is placed by 450 s.
- Lane and Shadow AI tests (`test_ai`, `test_ai12_ops`, `test_ai12_depth`, `test_ai12_strike`, `test_ai12x`, the
  G10 Shadow tests, `test_stage10`, `test_eco_match12`, `test_forge_match12`, `test_wood12`, `test_wood12u`,
  `test_food12`, `test_understrike11`, `test_machine_g6`, `test_transport`): `RESULT pass=241 fail=0 files=25`,
  `TESTS OK` (log `.plan/s12/tmp/ai12xe/tests.txt`).
- Options-off hashes, all five equal to before: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (`.plan/s12/tmp/ai12xe/h123.txt`, `h45.txt`). Those are Human A v Human B and Human B v Machine. Matches with a
  Shadow side do change, on purpose.

## Not done

- (Fixed by econ12, see [econ12.md](econ12.md): factory done at 330 s.) River_crossing_s, seed 2, Land use on: still no factory by 600 s. The Machine wipes out its army around 360 s
  (2 units left) and the credits go to rebuilding sappers. That is a side losing, not a stuck build order.
- Officer training (`sim/ai/ai_tactics.gd`) does not hold back for a building the side is saving for. A test patch
  of that alone did not get the factory built, so it was left as it is.
