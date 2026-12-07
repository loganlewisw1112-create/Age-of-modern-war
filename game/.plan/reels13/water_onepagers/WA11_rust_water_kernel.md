# WA11. A Rust version of the water step, checked bit for bit against GDScript

**Idea in one line.** Port the water step to the native core as `RtsWater.step(...)`. It works on integer arrays and returns new arrays plus the list of changed cells. A toggle runs either path, and the state hash must match.

**Why.**
- The water step is a tight integer loop over many cells. That is the kind of code the native core speeds up most. The repo's native combat work reached roughly 5-6x (`docs/NATIVE_COMBAT71.md`), though not on water.
- Whole-number add, multiply and shift give the same result however the compiler vectorises the loop. Floats would not.
- The repo's own rule for every native phase: keep the old path, and A/B the hash (`docs/NATIVE_COMBAT71.md` section 6).

**How in our game.**
- This is simulation.
- **Pattern to copy.** `native/rts_core/src/nav_api.rs:24` takes packed arrays. A static toggle works like the native combat mirror.
- **Arrays.** Read inputs as slices and copy them into a Rust `Vec`, as `act.rs:125-126` does. Return a **new** packed array, as `combat.rs:142` does. GDScript assigns the results back into `sys_state` itself.
- **Why not change arrays in place.** gdext packed arrays are copy-on-write values. Whether a Rust write to an array passed in shows up in GDScript was not confirmed, so the design avoids the question.
- **Toolchain.** The crate pins `godot = "=0.5.5"` (`native/rts_core/Cargo.toml:13`). It has no nightly features and no toolchain file, so stable Rust builds it.
  - Rust's `std::simd` is nightly-only, so don't use it.
  - Plain `i32` loops are enough; LLVM vectorises them on its own (inferred).
- **Rounding.** Use exactly WA2's rounding: `mulq16_tz` (toward zero) for friction and the height term, and WA1's `fshr` (in `i64`) wherever a floor is wanted. Rust's `>>` on signed numbers already floors, but the same helpers on both sides keep the two paths visibly identical.
- **Precedence trap.** The researcher caught a real one: `a >> 8 + b >> 8` parses as `a >> (8 + b) >> 8` in Rust.
- **Old DLLs.** A DLL without the method must fall back to GDScript silently, as the native core already does.

**Pseudocode.**
```rust
// fn mulq16_tz(x: i64, k: i64) -> i64 { ((x.abs() * k) >> 16) * x.signum() }   // WA2's helper
#[func]
fn step(&mut self, depth: PackedInt32Array, bed: PackedInt32Array, flux: PackedInt32Array,
        awake: PackedByteArray, w: i32, h: i32) -> Dictionary {
    let mut d = depth.as_slice().to_vec();
    let b = bed.as_slice();
    let mut f = flux.as_slice().to_vec();
    let mut changed: Vec<i32> = Vec::new();
    for ci in 0..n_chunks(w, h) {                       // ascending, same order as GDScript
        if awake.as_slice()[ci] == 0 { continue; }
        for i in chunk_cells(ci, w, h) {                // ascending
            if i % (w as usize) != (w as usize) - 1 {           // the last column has no east edge
                let dh = (b[i] as i64 + d[i] as i64) - (b[i + 1] as i64 + d[i + 1] as i64);
                let q = mulq16_tz(f[2 * i] as i64, FRIC_Q16) + mulq16_tz(dh, G_DT_DX_Q16);   // WA2 pass 1, in i64
                f[2 * i] = q.clamp(-Q_MAX, Q_MAX) as i32;
            }
            /* south edge the same way; mm moved this step = q / 5 */
        }
    }
    /* then WA2's pass 2 (limiter) and pass 3 (apply per edge), each as its own loop over the same awake chunks; push changed cells */
    dict! { "depth": PackedInt32Array::from(d.as_slice()), "flux": PackedInt32Array::from(f.as_slice()),
            "changed": PackedInt32Array::from(changed.as_slice()) }
}
```

**Size.** One slice, after the GDScript version is stable.

**Needs first.** WA1, WA2 and WA4 in GDScript, plus the WA12 tests.

**Risks and unknowns.**
- The speed-up is unmeasured.
- An i32 product overflow is the classic split. Add a clamp-and-scale case to WA1's test table: (1,500,000 x 3,000,000) / 4,000,000 = 1,125,000. It fails if Rust does not widen to i64.
- No `cargo build` was run during research.

**Seen in.**
- The godot-rust (gdext) PackedArray docs and the gdext book (VERIFIED).
- Rust `std::simd` docs (VERIFIED).
- The gdext licence is MPL-2.0 (VERIFIED). It is already a dependency, and our own files stay ours. This is a reading, not legal advice.

**Confidence.** Medium-high.

**You decide.** Nothing.
