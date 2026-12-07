# WA12. Prove the water is deterministic, and that it conserves water

**Idea in one line.** Test water the way the repo tests everything else, plus one extra check:
- the state hash matches with the native core on and off;
- two identical runs match;
- a save loaded mid-match and stepped matches;
- total water stays the same apart from sources and drains.

**Why.**
- Water is the first new layer that adds up every step. A one-bit drift shows up only much later (Age of Empires: "tiny differences compound").
- A hash match proves both paths agree. It does not prove the water is right. A conservation check catches water being created or destroyed.
- Frontier's Realms of Ruin (GDC 2024) made `float` a compile error inside its simulation and ran 50,000+ cross-platform beta games. Our equivalent is a lint test.

**How in our game.**
- This is test code.
- **A/B test.** Put it beside the existing A/B tests. Run River Dam with a dam break at tick N, and record the hash every 50 ticks with native on and off.
- **Replay case.** Add a replay case. Replay marks happen every 600 ticks (`sim/replay12.gd:17`).
- **Conservation.** Assert that the sum of depth, plus water removed by drains, minus water added by sources, never changes.
- **Lint.** Grep `water13.gd` for `float`, `randf`, `sin(`, `sqrt(` and `Vector2(`, and fail the test if any appear. A grep cannot tell a safe `>>` from an unsafe one (WA1's `fshr` and WA2's `mulq16_tz` use it safely), so every other `>>` needs a code review. Unit nudges (WA7, WA8) write float positions, so that code must live outside `water13.gd`, or the lint needs an exception.
- **Shift vectors.** Include WA1's `fshr` test table. The same table runs in Rust.
- **Dam-break test.** WA6's comparison with Ritter lives here too. It also checks WA2's wave-speed derivation (about 30 lines of test).

**Pseudocode.**
```gdscript
func test_water_ab_and_mass() -> void:
	var a := run_match(SEED, "river_dam", {"native": false, "break_dam_at": 600})
	var b := run_match(SEED, "river_dam", {"native": true,  "break_dam_at": 600})
	for t in range(0, 6000, 50):
		assert(a.hash_at[t] == b.hash_at[t], "water desync at tick %d" % t)
	assert(a.total_mm == a.initial_mm + a.added_mm - a.drained_mm)
func test_water_lint() -> void:
	var src := FileAccess.get_file_as_string("res://sim/systems/water13.gd")
	for bad in ["float", "randf", "sin(", "sqrt(", "Vector2("]:
		assert(not src.contains(bad), "non-integer code in water sim: " + bad)
```

**Size.** Small. It runs inside the slice that builds WA1 and WA2.

**Needs first.** WA1 and WA2.

**Risks and unknowns.**
- Headless suites in this repo are long. Keep the water case to one map.
- Mid-match hashing is skipped above 3,000 entities (`replay12.gd:19`), so the test must use a small army.

**Seen in.**
- The Rapture/Tundra article: step-forward-compare, and finding the first differing byte.
- The Age of Empires checksum write-up.
- Frontier's GDC 2024 slides (only partly read).

All three are VERIFIED.

**Confidence.** High.

**You decide.** Nothing.
