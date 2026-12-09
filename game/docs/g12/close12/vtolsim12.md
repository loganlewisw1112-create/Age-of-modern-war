# vtolsim12: the QRF Insert VTOL carries six and fast-ropes them down (owner 2026-12-08: "Yes, do both")

## What was wrong

- The QRF Insert VTOL (`a_cg_qrf_vtol`) said `"capacity": 6`, but the transport code reads `cargo_slots`. So it was not
  a carrier: it could not load anyone, and the HUD showed no load or unload buttons for it.
- Even as a carrier it would have landed to unload, like every other air carrier, unless every man aboard was
  `airdrop_ok`. The owner wants it to fast-rope from a hover every time.

## What changed

Content (`content/g10/defs_g10_counterghost.json`, this unit only): added `"cargo_slots": 6`, `"cargo_caps": {"foot": 6}`,
`"cargo_accepts": ["foot"]` and `"fast_rope": true`. `capacity` stays. The caps and accepts match the working air carriers
(`a_transport_gunship`: `cargo_caps`, `cargo_accepts`); with caps a squad counts by its men (`squad_size`), so six seats
are six men. No vehicles. The HUD load / unload buttons, the load order and the boarding walk all key off
`Transport.is_carrier` (`cargo_slots > 0`), so they now work for it with no view change. As for every air carrier, men
board only while it is landed.

Sim (`sim/systems/transport.gd`), only for a def with `fast_rope: true`:
- Ordered to unload while airborne (unload at a point, or unload here), it flies to the point, stops and holds still in
  the air. It never calls the landing code on this path.
- Rig: 2.0 s (40 ticks). Then one man every 0.6 s (12 ticks), in ascending id order. After the last man, stow 1.0 s
  (20 ticks); then the drop is over and the craft is free.
- Two ropes, one from each side door (vtoljoin12, as a UH-60 fast-ropes from both doors). The men alternate: the 1st
  down the left rope (model +y), the 2nd down the right, and so on. Each is put down at his rope foot: model point
  (-0.7 m, +/-2.5 m), the end of each rope bar in `tools/art/g12_roster_models_veh.gd` (`BAR12_X` = -0.7,
  `BAR12_Y` = 2.5). At 4 m a tile that is u = -0.175 (along the nose), v = +/-0.625, turned with the facing:
  `foot = pos + (cos f, sin f) * u + (-sin f, cos f) * v` (`Transport.rope_foot(p, f, side)`, the same turn as
  `ramp_pt` and the art's yaw). Then he walks 2 tiles further out on his own side (on each side the 2nd and 3rd men 1
  tile ahead / behind, every third man 1 tile further out) so the next has room.
- At the start the facing snaps to the nearest of the 8 drawn facings whose two rope feet are on walkable ground (own
  facing first), so the drawn row and the sim points agree.
- Any move during rig, drop or stow (a move or attack order, anything that gives it a path) ends the drop at once: the
  men still aboard stay aboard. A new unload order starts a new drop when it gets there. An unload ordered during
  the stow (ropes still rigged) does not rig again: the phase goes back to drop and the next man goes down one gap
  (12 ticks) after the order (vtoljoin12c).
- Refused: if no facing puts both rope feet on walkable ground at the drop point (water, cliff, building), the unload
  order is refused with "The troops cannot fast-rope there: the ground under the rope is not walkable." (unload at a
  point, unload here). If the ground changes while it flies there, the drop fails with that reason as an
  `UnloadFailed` event, like the other unload errors.
- Landed: it unloads at once around itself, exactly as before (the old path). It still lands and loads on the ground
  like the other carriers.
- State is plain data on the carrier, saved and hashed with the entity: `c.rope12 = {ph, t0, t1, at, f, q, n}` (see the
  comment above `ROPE12` in the file). The transport cache rebuilds from it after a load.
- Events: `FastRope` `{id, owner, ph}` with ph `rig` (start), `done` or `stopped` (with `aboard`); each man gives the
  usual `UnitUnloaded` with `cause: "fast_rope"`, his `pos` and `rope` (0 left, 1 right).

`sim/systems/air.gd` and `sim/systems/mobility.gd`: not changed. A rotorcraft idle in the `air` phase already holds
still, so nothing there needed a change.

Render snapshot (`sim/render_snap.gd`): see the next section.

The computer player does not use the VTOL as a carrier; this lane did not add that. It could already build the VTOL as
an aircraft; nothing in the AI loads it.

## What the view reads (done in vtoljoin12, `VehAnim61.deploy12_col`)

For a carrier in a drop, `snap.g7u[id].rope12` is a fresh dictionary, and the carrier also has `FLAG_UNLOAD`:

| field | meaning |
|---|---|
| `ph` | `"rig"` (door, bar, rope), `"drop"` (men going down), `"stow"` (rope let go, door shut) |
| `t0` | tick the phase began |
| `t1` | tick of the next event: rig end (= the first man reaches the ground), next man down, stow end |
| `n` | men put down so far |
| `aboard` | men still aboard (also the cargo count bits 8..15) |
| `q` | men still to go down in this drop |
| `foot` | left rope foot, tiles (Vector2) |
| `feet` | [left, right] rope feet: each man stands exactly at his rope's foot when he appears |
| `sides` | rope of each man still to go, in order (0 left, 1 right); the j-th is put down on tick `t1 + j * gap` |
| `slide` | 24 ticks: how long the view draws a man on the rope, ending on his drop tick (not a sim rule) |
| `at` | hover point, tiles; `f` facing (radians, one of the 8 drawn facings) |
| `gap` | ticks between two men (12) |
| `ro` | -1, or the tick an unload ordered during the stow re-opened the drop; no slide is drawn starting before it |

Timing in ticks (20 a second): rig 40, gap 12, stow 20. A drop of 6 takes 40 + 5 x 12 + 20 = 120 ticks (6.0 s)
from start to free. The view draws the man that is put down on tick T on his rope from tick T - 24 to T - 1, and from T he is the real
soldier at the rope foot, so nothing has to be hidden (`tests/test_vtolsim12.gd` test 10 checks this every tick). With
two ropes and a man every 12 ticks, each rope carries one man at a time. When the key disappears before the stow ends
(a `FastRope` `stopped` event), the drop was cut short: the ropes go at once and the doors shut. The landed unload has
no `rope12` (men step out at once).

## Numbers before and after

| | before (HEAD 181af109) | after |
|---|---|---|
| `Content.unit("a_cg_qrf_vtol").cargo_slots` | none (not a carrier) | 6 |
| men it can load | 0 | 6 (7th refused "The transport is full.") |
| unload of 6 in the air | impossible | rig 40 ticks, men at +40, +52, +64, +76, +88, +100, free at +120 |
| craft landed during an air unload | n/a | 0 ticks |
| distance man to rope foot when he appears | n/a | < 0.01 tile, 4 facings checked (0, 90, 180, -45 deg) |
| rope foot out from the centre line | n/a | 0.625 tile (2.5 m), left and right (vtoljoin12; was 0.4375 on the left only) |
| gunship unload (no flag), same scenario | done 46 ticks, landed, men (39.5,35.5) (39.5,34.5) (38.5,35.5) (40.5,35.5) | the same |

The gunship row was measured with HEAD's `transport.gd` swapped in for one run and swapped back
(`.plan/s12/tmp/vtolsim12a/head_gunship.gd`, outputs `probe_head.txt` and `probe_lane.txt` there).

## Checks

- `tests/test_vtolsim12.gd` (new, 9 tests): loads 6, refuses a 7th and a tank; the unload order holds in the air and
  never lands, first man at the rig time, then 12 ticks apart, held still, stow then free, men walk clear; the rope foot
  on the door side in 4 facings; a move order mid-drop keeps the other four aboard; unwalkable drop point refused
  (at a point and "here"); landed unload is immediate; the gunship gives the HEAD numbers; save and load mid-drop give
  the same men at the same ticks and points and the same hash; the snapshot carries `rope12` and `FLAG_UNLOAD`.
- Reverts (each swapped in, run, swapped back): HEAD's definition: 7 of 9 fail (the gunship test passes, as it should,
  and the landed test now checks its three are aboard first); `fast_rope()` returning false: 6 of 9 fail;
  snapshot hook off: the snapshot test fails.
- `bash tests/run.sh --only=test_vtolsim12,test_transport,test_air_transport,test_g10_content,test_air12_close,test_heli12,test_vtolrope12,test_view5,test_view6,test_hot_state,test_thread,test_vtol8,test_cnfac7,test_naval_g6,test_mobility,test_seq7`: `RESULT pass=164 fail=0 files=16`, TESTS OK.
- Options-off hashes unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37.
- After vtoljoin12 (two ropes, 2.5 m feet, test 10 added): `tests/test_vtolsim12.gd` 10 of 10 pass. The joined lane
  list of 24 files (see `vtolrope12.md` Checks): `RESULT pass=223 fail=1 files=24`, the one fail the
  `test_thread` timing check while the hash runs used the CPU; `test_thread` alone: `RESULT pass=4 fail=0 files=1`.
  Options-off hashes re-run after the join: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37
  (unchanged).

## Still not right

- If the craft is shot down mid-drop, the men still aboard die with it (the air carrier rule), as before.
- The computer player does not use the VTOL as a carrier.
- If a man cannot be put down (his rope foot became unwalkable mid-drop and no cell is free near it), he stays aboard
  and the next man takes his rope; the picture then jumps one step for that rope.

## vtoljoin12 changes (2026-12-09)

- Two ropes, men alternate left / right, each rope foot 2.5 m out (was one rope, 1.75 m out, left only). The drop
  needs both feet on walkable ground. Rig, gap and stow times are unchanged.
- The snapshot entry gained `feet`, `sides` and `slide`; `UnitUnloaded` gained `rope`.
- Test expectations changed: test 3 (foot 0.625 tile, sides alternate) and test 9 (sides, slide, right foot). New test
  10: the end-to-end check, at every tick, of the frame the view picks against the sim (two facings).

## vtoljoin12c review fixes (2026-12-09)

- Unload ordered during the stow: was a second 40-tick rig (first man +41 ticks after the order). Now the phase goes back
  to `drop`, `t1` = order tick + 12, and `rope12.ro` (saved, in the snapshot) marks the tick. Measured (test 12): men at
  +12, +24, +36, +48, +60, ropes still alternating, nobody lost or duplicated. Every other carrier is untouched.
- Test gap closed: test 11 saves and loads during the stow (all men down, cargo empty). The drop ends on tick 123 in the
  played and the loaded game and the final hashes match; with the `rope12` clause of `Transport._cache` removed it fails.
- Rope feet unchanged (2.5 m out, 0.7 m aft): the picture review's hidden far rope is fixed in the art by a higher deploy
  hover (see vtolrope12.md); moving the feet further out made it worse (probe numbers there).
