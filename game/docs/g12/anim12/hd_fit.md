# HD12 lane `hd_fit`: @2x sheets of art groups `g12_fit` and `g12_anim`

Contract: `docs/g12/HD12_CONTRACT.md`. Generators: `tools/art/g12_fit.gd` (section HD12 at the end; hooks in `_unit`
and `_figure`) and `tools/art/g12_anim.gd` (section HD12 at the end: `hd_up`, `hd_put`; hook in `_unit`).
Regenerate: `godot --headless --path . -s tools/art/g12_fit.gd` and `... -s tools/art/g12_anim.gd`.

## Result (last fresh regenerate of both groups, 2026-12-03)

```
HD12_CHECK group=g12_fit units=31 ok=31 skip=0 upscaled=31 fail=0
HD12_CHECK group=g12_anim units=24 ok=24 skip=0 upscaled=24 fail=0
ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0
ANIM12_CHECK_INF group=g12_fit units=19 ok=19 skip=0 fail=0
ANIM12_CHECK group=g12_anim units=24 ok=24 skip=0 unarmed=1 fail=0
```

All 789 files of both groups that existed before this lane (sheets, masks, alive sheets, buildings, icons) are
byte-identical to the copies hashed before the first edit. The two manifests differ from the pre-lane bytes only by
the added `hd` blocks and the `@2x` lines in `files`: removing exactly those gives the old file hash back.
110 `@2x` files, 14,921,465 bytes in all (g12_fit 11,766,934; g12_anim 3,154,531).

## Method

None of the 55 units has a model behind its body. Every one is an owner-approved older picture: the vehicles of both
groups, the Shadow Coalition soldiers, and also the five crews. The crew part rig in `g12_fit_figures.gd` moves the
pixels of a source picture from `g71_army` / `g6_units`. It does not render a figure, so it cannot draw a crew at twice
the density. That means the crews are upscaled too, not hi-def as the brief assumed.

- **Body: Scale2x (EPX) per cell** (`AN.hd_up`). Each output pixel is a copy of the source pixel or one of its four
  edge neighbours, picked by the Scale2x rule. Colour equality allows a tolerance of 40 (alpha and summed RGB), and
  pixels that are nearly clear all count as equal, so shaded art still gets its silhouette and edge diagonals
  smoothed. Neighbours are read inside the cell only (the edge pixel repeats), so nothing crosses a cell border. The
  team mask goes through the same pixel choices and lines up exactly. Integer work only.
- **g12_fit fittings drawn at real 2x on top.** Covers the 12 vehicles and the 5 crews. The fitting model
  (`FM.fit`) is built again with every world point scaled by 2 about the unit origin, and its one-pixel decals
  become 2 x 2. It is rendered round the doubled padded pivot and laid over the enlarged *pre-fitting* picture on
  every old column, so no enlarged copy of the fitting sits under it. The mask is cleared under it, except for
  `KEEP_MASK`. The ANIM12 columns, where the animator moved the fitting with the hull pixel by pixel, keep the
  enlarged final frame.
- Manifest: `hd = {k: 2, file, mask, upscaled: true, how}`. The g12_fit vehicles and crews also carry
  `fitting_2x: true`.

## Lists

### Real hi-def (0)
None. No unit in either group has a model-drawn body.

### Upscaled (55): edge-smoothed enlargement, NOT hi-def
- g12_fit vehicles, with the fitting at real 2x on the old columns (12): a_laser_tank, g71_hunter_tank, a_ugv,
  g71_ugv_mg, a_mlrs, g8_b_cargo_carrier, m_colossus, g71_robot_mule, a_g71_conductor, a_transport_gunship,
  g7_a_strike_drone, cn_vanta_b
- g12_fit crews, with the fitting at real 2x on every column (5): a_g71_mg_crew, a_hmg_team, b_grenadiers,
  b_at_rocket_team, b_commander
- g12_fit Shadow Coalition soldiers (14): x_ambush_cell, x_anchor_tech, x_broker, x_cell_at, x_cell_sapper,
  x_death_assault, x_ghost_infiltrator, x_pmc_assault, x_pmc_rifle, x_pmc_sniper, x_shadow_decoy,
  x_shadow_pathfinder, x_shadow_signal, x_sleeper_cell
- g12_anim vehicles (24): a_g71_maint_drone, x_captured_tank, x_refit_ifv, x_exo_mule, x_ghost_drone_carrier,
  x_ghost_runner, x_shock_truck, x_stealth_apc, x_technical_mg, x_technical_aa, x_recovery_truck,
  x_technical_mortar, x_technical_recoilless, x_technical_rocket, x_mini_sub, x_patrol_boat, x_river_ghost,
  x_smuggler_boat, x_patron_cas, x_recon_drone, x_stealth_drone, x_shock_drone, x_silent_rotor, x_stealth_transport

### Skipped (0)
None needed `hd12_skip`.

## Known limits and what was not verified
- Strips looked at: x_captured_tank, a_laser_tank, a_hmg_team, x_pmc_rifle and cn_vanta_b, each beside its normal
  strip. The other 50 were checked only by the HD12 check.
- The crews' casualty sheets (`alive_sheets` `_a1`..`_a3`) have no `@2x`. The contract's `hd` entry has one file and
  the runtime reads only that.
- The game was not run, so the runtime loading of these sheets (`ART_HD`) was not seen.
- A second regenerate to compare `@2x` bytes run against run was not done. The code is integer and fixed-seed, the
  same as the normal sheets, which came out byte-identical.
