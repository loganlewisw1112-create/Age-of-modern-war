# NATIVE_COMBAT71: the full native combat port (G7.1 E2, owner option A)

Owner decision (board `owner.sim_gate.answer`, seq 358): **full native combat port**. The gate is unchanged: the 2k
benchmark sim ms/tick at or below G6 on the same PC (alternating pairs, median). If the port lands and the gate is still
missed, stop and ask the owner again (`owner.sim_gate.ask` with numbers). Author: PERFSIM71-4 (2026-11-08). Successors
update the phase table (section 8) with measured numbers; nothing here is a promise until it has a log line.

## 1. Where the time is (start of the port)

2k fight (river_crossing_s, 600 ticks), loaded PC, medians: G6 34.0 ms/tick, G7.1 49.9 ms (1.71x, `base4_pairs.txt`).
Profiled G7.1 44.2 ms (`runs/prof_g71_b.log`): combat 25.7 (cmb.act 20.5, cmb.np 3.8, cmb.ngrid 1.3), movement 6.0,
morale 2.1, blast8 1.8, fog 1.6, wounds 1.5, supply 1.5, intel 1.1, squad_ai 0.9. G6 profiled 23.5.

Inside cmb.act (20.5): cmb.find 2.8 (f.units 2.1, f.eb 0.5), fire.stray 2.5, fire.dmg 2.2, PERF8_muzzle 1.7 (sidestep 1.15),
fire.resolve 1.6, eng.chase_path 1.2, dmg.near_miss 0.9, PERF8_sq 0.8, accmult 0.4, splash 0.3. The other ~6-7 ms is
GDScript dispatch: _unit_tick / _pick / _valid_target / _engage / _fire early exits for ~150-250 acting units a tick.

Two facts set the design (PERFSIM71-2/-3):
- Prefiltering in native and finishing in GDScript saves nothing (ss_split / mz_cands: ~0.03 ms): the cost is the
  GDScript statements and Dictionary reads per candidate, not the geometry.
- Rust reading entity Dictionaries through `Variant::get_named` (combat_prep.rs `gn`) costs ~1.9-4 us per unit for ~12
  fields. PERFSIM71-4 tried pointer-level reads (`fastdict.rs`, `dictionary_operator_index_const`, no Variant clone) for
  the prep: **no faster** (section 8). Every Dictionary field access costs ~150-250 ns from Rust; the win has to come
  from reading each field once per tick (the mirror) and deleting GDScript work, not from a faster read.

## 2. What combat reads and writes

Per acting unit e (shooter) and per candidate / target c. "Writers" = files that assign the field (grep
`\.<field> *=`, 2026-11-08, sim/): the list shows why write hooks on every field are not an option.

| Field | Read by (combat path) | Writers | During Combat.tick | Mirror strategy |
|---|---|---|---|---|
| id, kind, def, owner | everything | spawn only | fixed | per-tick fill (owner), def -> dx table (cmb_tabs) |
| pos | find, range, LOS, splash, stray | movement + 20 others (air, transport, blast8, ...) | fixed (checked: mirror_check after act) | per-tick fill |
| team / tf flags | find, ally tests | derived (cmb_tabs, rebuilt on team change) | fixed | cmb_tabs |
| air_landed | find flags, can_target | air, vanta7 | fixed | per-tick fill (nflags bit) |
| target | _unit_tick, _pick, act skip | 33 files; combat writes it in the act loop | **volatile** | live read / write-through by the native loop |
| moving, path | _unit_tick, _engage, Accuracy8 | movement + 9; combat via Movement.stop_path / order_path | **volatile** | live read after a callback |
| cd_ticks, cooldown | _unit_tick, _fire | combat (prep countdown + _fire), blast8, morale, wounds, g5_mech | **volatile** (_fire writes) | prep value, write-through |
| order (type, engaged, target_id, bk, lost, last_pos) | _unit_tick dispatch | 40 files; combat in the act loop | **volatile** (own row only) | live read |
| broken | _unit_tick | morale, medical, world, combat | fixed in combat (morale runs before) | per-tick fill (checked) |
| hp, wounded, hid, last_hit_tick, last_attacker, suppression, morale | target validity, Damage, Accuracy8 | damage, wounds, medical, g4b_mech, ... | **volatile** via Damage.apply_hit | the hit set (w.cache.cmb_ev) |
| last_fired_tick | Fog.concealed (forest) | combat, g5_mech, naval | **volatile** (shooter) | shooter row refresh |

The exactness trap (PERFSIM71-2): a value cached at prep time is only exact for a field that nothing writes during the act
loop. Everything marked volatile must be read live (fastdict pointer read: ~tens of ns) or updated in the mirror at the
write. Combat itself already has the right dirty set: `Damage.apply_hit` records every hit entity id in `w.cache.cmb_ev`
(the SIM10K act-skip proof uses it), deaths go through the same path, and the shooter is the only other entity a
`_unit_tick` writes. So after every GDScript callback the native loop refreshes the shooter row, the rows of ids added
to cmb_ev, and drops dead ids.

## 3. The mirror (rts_core 0.6.0, `native/rts_core/src/mirror.rs`)

Owned by the `RtsCombat` object combat.gd already keeps in `w.cache.combat_lc` (never saved, never hashed; a fresh
world builds it again, so save/load and hot_state are unaffected). Rows = the live FULL units of this tick in input
(ascending id) order; `row[id]` maps back. Columns: ids, pos (Vector2 f32, the dict value bit for bit), owner, tf, dx,
target, moving, cd (after the countdown), ocode (0 idle, 1 hold, 2 attack_move, 3 attack, 4 other), broken.

Filled by `RtsCombat.prep_mirror`, a drop-in for `prep_units_ids`: same arguments, same 13-entry result, same writes
(firing - 1, cd_ticks - 1, cooldown = cd / TICK_RATE, same Variant types), same `[need_ids]` no-write early return. Reads:
always-present keys (pos, firing, target, moving, order, owner: set at spawn, never erased, grep 2026-11-08) by
pointer; optional keys (cd_ticks, cooldown, broken, last_hit_tick, air_landed, order.type, order.engaged) through
`variant_get_named` on the element pointer (no clone of the unit or order Dictionary); writes in place through
`dictionary_operator_index`. Order-type compares stay Variant `==` (same semantics as the 0.5.x prep).

Phase 2+ add columns the same way (stats by dx: range, sight, min_range, aa, indirect, builder, armed, is_air, roof,
naval_only, roof_out; then hp/armor for Damage). Building rows (towers act too) come with the act-loop phase.

## 4. Sync strategy

- **Tick-fixed fields** (pos, owner, def, team flags, air_landed, broken): filled once per tick in prep_mirror. Proof:
  `Combat.mirror_debug` runs `_mirror_check` (GDScript reads, independent of the Rust code) right after prep (every
  column vs the Dictionaries) and after the act loop (pos, owner must still match every live row): 0 mismatches expected.
  The after-act pass also counts act-time changes of the volatile columns (`mirror_vol`) so later phases know their size.
- **Volatile fields**: never trusted from the snapshot after the first write. The native act loop (phase 3) is the
  writer of target / cd / order for the shooter it is running (writes go to the Dictionary and the row together); after
  any GDScript callback (fire, Damage, Movement.order_path, Spread8) it re-reads the shooter row and the cmb_ev rows.
- **Write hooks in other systems: none.** Too many writers (section 2) and none of them run inside Combat.tick.

Measured (PERFSIM71-4, `runs/m4_dbg.log`, 2k fight 600 ticks, `sim_ab3.gd --dbg=1`): 899,011 mirror rows, **0
mismatches** at prep and 0 for pos / owner after the act loop (so pos and owner really are tick-fixed in Combat.tick);
volatile changes during the act loop: target 63,793 rows (~106 a tick), cd 17,141, moving 16,175, order code 516,
broken 0. Same hash 8fd794b3 with the check on (it only reads).

## 5. rng draw order

Combat's draws all happen in `_fire` (one `w.rng.chance(acc)`, two `randf_range` on a miss), `Stray8.on_miss` (<= 1),
`Damage.apply_hit` / Wounds / Shrapnel (their own), `_splash`. The act loop runs shooters in ascending id order with
buildings interleaved (`ablds`). A native act loop keeps that order and **calls back into GDScript for every shot**
(phase 3), so every draw still happens in GDScript, on `w.rng`, in the same order. A later phase that ports a draw site
must take the generator state in and give it back (SimRng is a GDScript object: its algorithm is ported bit for bit
and its state written back before any GDScript draw runs), one draw site at a time, each with its own A/B hash.

## 6. Fallback and A/B oracle

Every phase is a static toggle in the owning GDScript file, default on, with the old path kept:
`Combat.native_mirror` (phase 1), later `Combat.native_find`, `Combat.native_act`, ... A missing method (older DLL)
falls back silently. Oracle per phase: native on == off state hash (sim_ab3 `--pm=0|1` style flag), two identical runs,
test_hot_state GOLD / GOLD_FLAT 17/17, tests/test_perfsim71.gd (adds the toggle to PATHS), mirror_debug 0 mismatches.

## 7. Phase order

1. **Mirror + prep (this generation).** prep_mirror replaces prep_units_ids (cmb.np). Exact on its own.
2. **Native target search.** `_find` whole (unit candidates with all filters + enemy-building cells) on mirror columns:
   Fog.concealed_enemy / G4bMech hidden (`hid`) / _g6_hidden / WallFire7.cand_ok fall back to the GDScript _find
   whenever their trigger is present (any `hid` entity of that team, WallFire7.any, a G6 hidden bit, a concealable
   candidate in forest) so the native path covers the common case exactly. Needs: stats columns, visible cells (already
   passed to scan_vis), the eb grid as packed rects. The candidate filter chain to port or guard (in _find order):
   team / range / min range / visible cell (packed already) -> alive -> `Fog.concealed_enemy` (unit with `morale` key:
   `hid` + `spot` team list; `last_fired_tick` within REVEAL_TICKS reveals; `Senses7.hidden(w, fid, c)`; FOREST cell and
   not `_spotted`) -> `G4bMech.hidden_from` (only when `hid`) -> `_g6_hidden` (G6_VIS bit only) -> air / landed / aa ->
   `_g5_ok` (naval_only, wounded, Air.can_target for air) -> `WallFire7.cand_ok` (only when WallFire7.any and the
   shooter is not exempt). Senses7.hidden and _spotted read the senses7 spot state: either port that state as packed
   per-team arrays (rts_core RtsSpot already holds the spot pass) or guard: native returns "fallback" for a candidate
   that has `morale` and is not revealed by firing, and GDScript finishes that one query.
3. **Native act driver.** One call runs the act loop (skip codes, ablds interleave, _unit_tick dispatch for idle / hold /
   attack_move / attack / move-return-fire / bk, _pick, _valid_target, range / LOS (native line_clear + height_los) /
   min range, cooldown / Status gate) and calls a GDScript Callable only to fire (`_fire` body from Traverse7.lay on),
   to chase (`Movement.order_path`), to stop a path, for Spread8.mark and for a building's Cards8a filter. Rows refreshed
   after each callback (section 4).
4. **Fire resolve native**: muzzle_blocked + Accuracy8.mult + Status / Morale / Wounds multipliers as packed columns;
   the hit draw still through the callback until (5).
5. **Draw sites native** (section 5), then Stray8.on_miss, then Damage.apply_hit's common path (armor facing, cover,
   suppression) with Wounds / Shrapnel / Morale hooks as callbacks.
6. **Other systems** (movement 6.0, morale 2.1, blast8 1.8, fog 1.6, wounds 1.5, intel 1.1): the gate needs ~3 ms from here
   as well, whatever combat reaches (PERFSIM71-2 Amdahl).

## 8. Phases: estimate vs measured

Estimates are profiled-ms per tick saved on the 2k fight (profiled totals inflate ~10-15%); measured = paired runs.

| Phase | Estimate (saved) | Risk | Measured | Evidence |
|---|---|---|---|---|
| 1 mirror + prep_mirror | 1.5-2.5 of cmb.np 3.8 | low (drop-in, oracle) | **~0** (cmb.np on 3.57 / 3.97 vs off 3.67 / 3.84, two profiled pairs) | .plan/perfsim71/m4p_pairs.txt, runs/m4p_q* |
| 2 native _find | 2.0 of 2.8 | medium (filters) | - | - |
| 3 native act driver | 5-7 of the ~7 dispatch | high (largest exactness surface) | - | - |
| 4 fire resolve | 2-3 (muzzle 1.7, resolve 1.6, accmult 0.4) | medium | - | - |
| 5 draws + stray + damage | 3-5 (stray 2.5, dmg 2.2, near_miss 0.9) | high (rng, many hooks) | - | - |
| 6 other systems | >= 3 needed | medium | - | - |

**Phase 1 result and what it changes (PERFSIM71-4).** Pointer-level reads did not make prep cheaper: the profiled cmb.np
is the same with prep_mirror and with prep_units_ids (above; unprofiled pairs were too noisy to resolve anything, a
PERFDRAW71 10k run overlapped them). So the hypothesis "Variant clones / get_named are the cost" is falsified: a native
read of one Dictionary field costs ~150-250 ns whatever the method (Godot hashes the String key and walks the HashMap on
every access; ~15 field accesses + 3 writes per unit ~= the ~2.5-3 us/unit measured). Consequences for every later phase:
(a) never refill a column from Dictionaries a second time in a tick: prep already pays one read per field per unit, so
every later native phase must take tick-fixed values from the mirror (they are free now) and read only the volatile
fields live, and only for the units it actually decides on; (b) the saving of phases 2-5 comes from removing GDScript
statements (dispatch, filters, math), not from faster reads, so estimate a phase by the GDScript it deletes minus ~0.2 us
per live Dictionary read it keeps; (c) a cheaper prep needs fewer reads, not faster ones (e.g. a per-unit "unchanged
since last tick" proof) and is not on the critical path.

Honest total: phases 1-5 at their estimates remove ~14-19 profiled ms of combat's 25.7, i.e. G7.1 ~1.25-1.35x G6
before phase 6. The gate needs phase 6 too. Expected generations: 1 (phase 1) + 1 (2) + 2-3 (3) + 1 (4) + 2-3 (5) + 1-2 (6).
