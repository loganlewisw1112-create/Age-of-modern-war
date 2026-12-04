# MOTION12: the twelve MB borers (`g12_borers`)

Generator: `tools/art/g12_borers.gd` (`_plan12`, `_draw12`, `_anim12`, `_spin_img`, `_hd_sheet`). Model:
`tools/art/g12_borer_models.gd` (`SPIN12`, `_spin12`, `_dust`, `_links`). Contract: `docs/g12/MOTION12_CONTRACT.md`.
The approved `idle` frame, the cells, pivots and every pre-slice-12 column are unchanged (ANIM12 check compares the
idle frame to the baseline). The wave-1 ANIM12 columns after them were redrawn.

Checks (after a fresh regenerate):

```
MOTION12_CHECK group=g12_borers units=12 ok=12 fail=0 walker=0 wheeled=0 tracked=12 spin=12 armed=2
ANIM12_CHECK group=g12_borers units=12 ok=12 skip=0 unarmed=10 fail=0
HD12_CHECK group=g12_borers units=12 ok=12 skip=0 upscaled=0 fail=0
```

Strips: `.plan/s12/strips/m_borers/` (`<id>_motion.png`, `<id>_spin.png`, and `bore_cycle_badger_ironclad.png`: the 9-frame bore cycle, two facings).

## What every borer now has

- `anim61.motion12 = {"kinds": ["tracked", "spin"], "track": {"pitch_m": link pitch}}`.
- **move12: 6 frames** for all twelve (Wraith and the big cells had 4). One cycle carries the belt one link (so
  `move12_tile` = 4 m / pitch is a whole number of links). The top run moves forward over the carrier rollers and sags
  between them with a ripple that travels with the links; the ground run stays put on the ground (it slides aft past
  the hull); the belt climbs the rear idler and runs down over the front sprocket. Road wheels roll by the distance
  travelled (one pitch / wheel radius per cycle); each carries k hub marks with k picked so that this turn is a whole
  number of mark steps (within a few per cent), so the loop closes without a jump. The 9-tooth drive sprocket turns one
  tooth per link. The hull rides its suspension: two small bounces per link (lift 0.06 m, heavy 0.03 m), a slow pitch
  (0.009 / 0.004 rad) and roll; antennas whip a little behind the bounce.
- **Spin layer** `units/<id>_spin.png` + `units/<id>_spin@2x.png`, 6 phases, same cell / pivot / 8 facing rows.
  Each cell is the idle model with its cutter turned p/6 of one loop, keeping only the pixels that change between
  phases or differ from the body's idle cell: whatever the body hides in a facing (the face seen from behind, the
  far side of the rim) is left out. For the layer only (`B.SPIN12`), each cutterhead also carries a carbide tooth pair
  and a dark muck opening on every spoke, and a ring of gauge cutters on the rim (light / dark, a whole number per
  spoke step) so the turn also reads from the side facings. `spin12 = {file, hd_file, n: 6, part: "cutter", hz,
  ramp_s, turn_per_loop, rpm, skip}`; hz (phases a second) = rpm / 60 x 6 / turn per loop.
- **Bore cycle:** `bore_0..2` stay; `bore12_0..5` follow them and are appended to `g7.bore_frames` (9 frames). The
  machine creeps forward on its thrust (0 -> 0.10 m and back: `SHOVE`) and shudders as the discs ride the rock (lift
  up to 0.035 m, pitch and roll a few mrad: `SHUD`); cuttings and rock dust are thrown off the rim of the head and fall
  in arcs, with a muck heap at the foot of the face (`_dust`, pose key `dust`, loops); exhaust runs. Gripper machines
  keep their shoes clamped while the thrust rams extend (see table). Crawlers are drawn as in `bore_0..2` (standing).
  The spin layer is drawn over these at `work` speed.
- **Armed (Badger, Watchdog): fire12 = 4 frames** — shot (flash, barrel at full run-back, case leaving), mount at its
  furthest (hull nose-up and sunk at the rear on its suspension, barrel still back, smoke at the muzzle), return with
  overshoot (barrel 3-4 cm forward of battery, hull dips past level), settled. `kick12`: Badger 0.04 m (heavy machine
  gun), Watchdog 0.09 m (autocannon, outriggers taking some of it).

## Per borer

| Unit | Cutter / spinning part | Turn per loop | rpm rest / drive / bore | hz idle / move / work | ramp_s | Track pitch | Notes |
|---|---|---|---|---|---|---|---|
| Wraith | 3-spoke crushing cone (microtunnel) + gauge ring | 1/3 | 4 / 10 / 30 | 1.2 / 3 / 9 | 1.0 | 0.6 m | |
| Needle | drill string (two helical flutes) + 4-tooth reamer at the tip | 1/2 | 10 / 30 / 120 | 2 / 6 / 24 | 0.8 | 0.6 m | string is ~1.4 px wide: reads as a flicker, not a clear turn |
| Viper | single-start auger: flights screw aft, one flight pitch = one turn | 1 | 10 / 20 / 60 | 1 / 2 / 6 | 1.0 | 0.6 m | flights wrap in the layer so it loops |
| Delver | dome cutter, 8-fold button rows | 1/8 | 1 / 3 / 8 | 0.8 / 2.4 / 6.4 | 2.0 | 0.6 m | layer skipped on 32 frames where the chain moves (move, worm, dive, bore, turns); there the body frames turn the dome |
| Badger | 4-spoke soft-ground head + gauge ring | 1/4 | 2 / 5 / 12 | 0.8 / 2 / 4.8 | 1.5 | 0.6 m | fire12 4, kick 0.04 |
| Striker | 3-spoke centre bit + dome discs (layer: 9 and 6 per ring) | 1/3 | 4 / 10 / 30 | 1.2 / 3 / 9 | 1.0 | 0.6 m | |
| Watchdog | probe drill and its drive spindle (two helical flutes) | 1/2 | 10 / 30 / 90 | 2 / 6 / 18 | 0.8 | 0.6 m | fire12 4, kick 0.09; bore12 with outriggers down |
| Ironclad | 6-spoke disc cutterhead + gauge ring | 1/6 | 1.5 / 4 / 9 | 0.9 / 2.4 / 5.4 | 2.5 | 0.6 m | double shield: driving, shields closed and shoes in; boring, shoes clamped, front shield creeping out 0.1 m on the main rams |
| Titan | 8-spoke disc cutterhead + gauge ring | 1/8 | 1 / 3 / 7 | 0.8 / 2.4 / 5.6 | 3.0 | 0.6 m | boring: shoes clamped, beam thrust 0 -> 0.2 m, muck riding the conveyor |
| Leviathan | 8-spoke disc head, rim muck buckets, gauge ring | 1/8 | 0.8 / 2 / 4 | 0.64 / 1.6 / 3.2 | 4.0 | 0.9 m | duct fan turning in bore12 |
| Phantom | 5-spoke head on the pitching nose + gauge ring | 1/5 | 2 / 5 / 12 | 1 / 2.5 / 6 | 1.5 | 0.6 m | layer skipped on `bore_*`, `level_*`, `bore12_*` (head pitched away from the idle pose); bore12 uses the climbing head pose |
| Atlas | 6-spoke segmental-lining shield head + gauge ring | 1/6 | 1 / 2.5 / 6 | 0.6 / 1.5 / 3.6 | 3.0 | 1.07 m | boring: rams shove 0 -> 0.18 m, segment feed |

Speeds: real hard-rock and shield cutterheads turn at a few rpm, slower the larger the head; microtunnel heads, augers
and drill strings much faster. The values keep that order (smallest heads fastest, Leviathan slowest) but are
exaggerated so the change from rest to driving to boring is easy to see; ramp_s grows with the size of the head.

## Sources

Three web searches (cap 3), read as search summaries; no page was fetched in full:

- Gripper TBM operating principle, Herrenknecht: https://herrenknecht.com/en/products/productdetail/gripper-tbm
  (grippers brace against the wall, thrust cylinders push the turning head; buckets lift muck to chutes and a belt).
- Double shield TBM, Herrenknecht: https://www.herrenknecht.com/en/products/productdetail/double-shield-tbm/ ; Robbins:
  https://www.robbinstbm.com/?p=94 ; US4420188A double shield TBM: https://patents.google.com/patent/US4420188 (shoes
  clamp, front shield advances on the main rams, then the shoes release and the gripper shield is drawn up).
- Tunnel boring machine overview: https://wikipedia.com/wiki/Bore_tunnel (larger machines turn slower).
- Crawler undercarriage: https://constructionequipment.com/undercarriage-basics and
  https://parts.wirtgen-group.com/en-be/parts-guide/wirtgen/undercarriage-crawler-drive/ (sprocket drives the chain,
  idler tensions it, bottom rollers carry the weight, top rollers carry the upper run).

Not from those sources (general engineering knowledge, not verified this pass): the rpm figures, and the rule that the
top run of a crawler moves at twice vehicle speed over the ground while the ground run stands still.

## Limits

- The spin layer is computed from the idle pose. Where the body frame moves the cutter (bore shove up to 0.1 m,
  suspension bounce, fire rock), the layer can sit up to about a pixel off the body's cutter. Delver and Phantom skip it
  where the cutter is somewhere else.
- Needle's drill string and Watchdog's probe are 1-2 px wide at game scale: they flicker rather than visibly screw round.
- The runtime (easing between hz over ramp_s, `work` while boring, the kick spring) is not in this lane; it reads the
  data above.
- Regenerating now takes about 10 minutes (the spin layer is compared pixel by pixel in GDScript at both densities).
