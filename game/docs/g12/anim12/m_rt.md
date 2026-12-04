# MOTION12 runtime (lane m_rt)

Section 5 of `docs/g12/MOTION12_CONTRACT.md`: the game plays the third-wave data. Everything is draw-only.
`tests/test_motion12.gd` checks that the sim state hash stays the same with the runtime on and off.

## 1. Spin layer (rotor, propeller, fan, cutter head)

- **Manifest.** `BatchArt.spin12_of(spec, frames)` reads `spin12` from three places, in this order: the unit entry,
  `anim61.spin12`, then `anim61.motion12.spin12`. It normalises the entry to
  `{file, hd_file, n, part, hz: [idle, move, work], ramp_s, skip, skip_cols, fw, fh, pivot, facings}`.
  - The cell, pivot and facings come from the unit entry.
  - The result is cached in the unit spec and in the cache slot `c[45]` (`BatchArt.cache_unit`).
  - It is kept out of the `anim61` column selectors (`c[32]`), because `tests/test_anim61` reads every selector value
    as a column.
- **Phase.** `VehAnim61.spin_phase` / `spin_col` advance a phase for each unit, measured in phases per second, toward
  the `hz` of the unit's state.
  - The speed changes linearly. It crosses the whole idle-to-work range in `ramp_s`, using the trapezoid rule.
  - A unit seen for the first time, or after a 1 s gap, starts at its target speed on a phase seeded from its id.
  - No layer is drawn when the body frame is one of the `skip` frames.
- **Batch path.** `BatchArt.resolve_spin` places the sheet untinted (team tint off) on one of two atlases:
  - the normal atlas, or
  - the hi-def atlas when the body is drawn from its hi-def sheet (`c[44] > 1`). It uses `hd_file`, and the source
    rect stays in normal pixels like every hi-def cell.

  Four-facing sheets use `ArtCatalog.unit_sheet_row`. The layer follows their body, which stays on the normal sheet.

  `EntityLayer._push_spin12` pushes the layer after the body, turret and roof guns. It uses the same depth key, ground
  point and `mod6` as the body, so cloak, the hi-def fade and the hit flash apply to it too. Units hidden by fog are
  skipped before the body is drawn, so the layer is skipped with them.

  The unit's state decides the speed:
  - `work` when the unit has `FLAG_WORK`
  - `move` when it is moving or airborne
  - `idle` otherwise

  A unit with a spin layer is kept off the native kernel and off the per-snapshot record cache.
- **Non-batch path.** `ArtCatalog.entity_sprite` adds `"spin": {texture, offset}`. The texture is hi-def when the body
  frame is hi-def, and reports the normal cell size. The spin hooks that draw it:
  - `under_floor_view._draw_spin12`, for units on bunker floors
  - `overlay_layer._spin12_region`, for the surface breakthrough borer and vehicles on the lift

## 2. Borers

- Under the floor, `under_floor_view` posts each working borer with `"boring": "level" | "up"`. The surface
  breakthrough (`overlay_layer._draw_breakthrough`) uses a proxy with `"boring": "up"`.
- `entity_sprite` gives both of these, and any unit for which `is_working` is true, the `work` speed. The cutter spools
  up over `ramp_s` when boring starts and runs down to `move` or `idle` when it stops.
- In the snapshot, a surface unit carries no boring flag: `RenderSnap` only marks a cutting exit. So on the batch path,
  `FLAG_WORK` is the only signal for `work`.

## 3. Recoil

- On each shot, `VehAnim61.kick_px` moves the sprite `kick12` metres (10 px per metre) back along the line of fire.
  - The line of fire points toward the screen position of the last shot target, or along the drawn facing when there is
    no target.
  - The spring: `x(a) = -K e^(-z w a) cos(w_d a)`, with `z = 0.45`. The spring runs at about 7 Hz for light weapons and
    2.6 Hz for a 0.4 m kick. It overshoots by about 20 % and has settled by 0.7 s.
- When a unit has no `kick12`, the kick comes from `KICK12_DEF` by weapon class (`fx61_core.weapon_class` of the
  unit's weapon). There is one value for vehicles and one for soldiers.
- Soldiers also get a muzzle climb of up to 0.7 px.
- The shot clock is `VehAnim61.shot_age`, the same one `fire12` / `reload12` use.
- The entity layer turns on `Motion.kick12`, so the old linear push is no longer added to `out_px`. Wired in
  `EntityLayer._kick12`.

## 4. Walkers

- `BatchArt.veh_cols` reads `turnstep12_l` / `turnstep12_r` from `anim61`, or from `anim61.motion12`.
- In `VehAnim61.pick12`, a unit that is not travelling and turns faster than 0.25 rad/s plays the set for its turn
  direction at 5 frames per second. It comes after `fire12` / `reload12` and before idle.
- `move12` still plays by distance.

## 5. Ground vehicles

- The entity layer turns on `Motion.susp12`. For vehicle and heavy classes (walkers and Machines excluded), one damped
  bob `Motion.bob12` replaces the brake and launch squat:
  - at most 1 px vertically
  - a 2.4 Hz swing that decays with a 0.16 s time constant and is over by 0.8 s
  - a stop dips first; a start sits back first
- Its clock is two new state slots, `S_MVT` and `S_MVS`.
- Callers that do not turn the switches on keep the older squat and kick, which `tests/test_anim61` pins.

## Evidence

- `bash tests/run.sh --only=test_motion12,test_hd12,test_fx12,test_anim12,test_anim12_runtime,test_anim61,test_vfx61,test_view5,test_g10_content,test_turret7,test_muzzle7`
  printed `RESULT pass=103 fail=0 files=11` and `TESTS OK`.
- The smoke run (`--debug-select=anim12 --anim12-defs=a_mb_badger,a_g71_heavy_mech,a_cg_qrf_vtol --fps-quit=12`)
  finished with 0 script errors and `FPS_SUMMARY avg=145`.
- The real manifests already carry `spin12` for 11 units:
  - `a_transport_gunship`, `g7_a_strike_drone`, `cn_vanta_b`, `a_g71_conductor`, `g71_m_arc_skimmer`, `m_maint_swarm`
  - five four-facing `x_*` drones

  All of them resolve on the normal and hi-def atlases.

## Not verified / limits

- The pictures have not been looked at; no screenshot can be taken from here.
- Units drawn by the native swarm kernel keep its own built-in linear kick and squat; the kernel's Rust code was not
  changed. These are old-art units with no hi-def sheet, no ANIM12 set and no spin layer.
- Spin sheets go into the atlas whole, without the gutter between cells that hi-def unit sheets get. At far zoom,
  mipmapping could bleed a little colour from the next cell along a cell edge.
- There is no surface sim flag for a borer that is boring, apart from the exit breakthrough. A borer drawn by the batch
  layer runs at `work` speed only with `FLAG_WORK`.
