# WA1. Water as an integer layer the simulation owns

**Idea in one line.** Give every map cell a water depth and flow stored as whole numbers in the simulation's saved state, updated by one new system, with no floats and no randomness, so replays and the native core always agree.

**Why.**
- Today water never moves. It is a fixed terrain code (`sim/terrain.gd:11-18`: WATER 4, FORD 6, SHALLOW 9, DEEP 10) with no depth, flow or level.
- Every other water idea that changes the match needs a depth and a current per cell: floods, drowning, being swept away, fording, beaching and dam breaks.
- Lockstep RTS teams that shipped all landed on the same rule: whole-number maths in the simulation and floats only for the picture. Examples are Age of Empires, Rapture/Tundra, and a cross-platform RTS author who moved to 64-bit fixed point after desyncs between CPUs.
- A float drift in an accumulating layer like water shows up only late, as a replay hash mismatch.

**How in our game.** This is simulation and changes outcomes.
- **Where it lives.** A new system, working name `sim/systems/water13.gd`. Its state goes in `w.sys_state["water13"]`, as Env12 does with its own key (`sim/systems/env12.gd:55-80`).
- **Hashing and saving come free.** `sys_state` is part of `to_dict()` (`sim/world.gd:1148`). `state_hash()` hashes `var_to_bytes(to_dict())` (`sim/world.gd:1181-1185`). Saves list `sys_state` (`sim/save_system.gd:25`).
- **Data.** Use `PackedInt32Array` only, never a float array:
  - `depth` in mm;
  - `bed` in mm (see WA3);
  - `flux` with 2 per cell, the east and south edges;
  - `awake` flags per chunk (see WA4).
- **Order.** Add the system to `SYSTEM_ORDER` (`sim/world.gd:180`) before `Movement`, so units see this tick's water.
- **Shift rule.**
  - Godot's own source rejects `>>` on a negative number in debug builds (`core/variant/variant_op.h`, master and 4.4-stable; 4.7.2 is inferred). A release build quietly computes it, so debug and release would disagree.
  - Never shift a value that can be negative. Use one floor helper, the same in GDScript and Rust.
- **Ties.** Where a split needs a tie-break, the remainder goes to the lowest neighbour index. No RNG anywhere.

**Pseudocode.**
```gdscript
# sim/systems/water13.gd (simulation, integers only)
const KEY := "water13"
static func fshr(a: int, k: int) -> int:          # floor(a / 2^k) for any sign; same formula in Rust
	if a >= 0: return a >> k
	return -((-a + (1 << k) - 1) >> k)
static func fdiv(a: int, b: int) -> int:          # floor(a / b) for b > 0; GDScript "/" truncates toward zero
	var q := a / b
	return q - 1 if (a % b != 0 and a < 0) else q
static func init(w: SimWorld) -> void:
	var n: int = w.map.w * w.map.h
	var s := {"ver": 1, "gen": 0,
		"depth": PackedInt32Array(), "bed": PackedInt32Array(), "flux": PackedInt32Array(),
		"awake": PackedByteArray()}
	s.depth.resize(n); s.bed.resize(n); s.flux.resize(n * 2)
	w.sys_state[KEY] = s
static func head(s: Dictionary, i: int) -> int:     # water surface level in mm
	return s.bed[i] + s.depth[i]
```
The build must add these test vectors (`fshr(a, k)` → expected, the same in GDScript and Rust):

| a | k | expected |
|---|---|---|
| 7 | 1 | 3 |
| −7 | 1 | −4 |
| −1 | 3 | −1 |
| −8 | 3 | −1 |
| −9 | 3 | −2 |
| −257 | 8 | −2 |
| 2147483647 | 8 | 8388607 |
| −2147483648 | 8 | −8388608 |

The expected values are worked out by hand, not program output. In Rust, run `fshr` in `i64`: negating −2,147,483,648 overflows an `i32`.

**Size.** One slice, for the layer, the helper, the tests and the save/hash wiring. It moves no water by itself.

**Needs first.** Nothing. WA2 to WA13 and the sim side of WA14 all build on it.

**Risks and unknowns.**
- GDScript `int` is 64-bit but Rust `i32` wraps. Clamp every value into the i32 range, or the two paths split.
- Memory is about 16 bytes per cell (depth, bed and two flux values): about 1 MB on a 256x256 map, hashed at each replay mark (every 600 ticks, `sim/replay12.gd:17`).
- Whether `var_to_bytes` gives stable bytes for this dictionary layout is unchecked.

**Seen in.**
- Gaffer On Games on floating-point determinism.
- The Rapture/Tundra lockstep article.
- The cross-platform RTS article.
- Age of Empires "1500 archers".
- Godot source `variant_op.h`.

All of these were opened by the researchers (VERIFIED).

**Confidence.** High that this is the right foundation. The cost is unmeasured.

**You decide.** Nothing here. The tile size (4 m or 7 m) affects WA2 and WA3.
