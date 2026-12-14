# AW SPRITE CONTRACT (M4). Orch, 2026-12-10 17:45 PT. Owner said "Go, full detail" (Wyvern-level animation).
GOAL check 3: every unit has a full animated sprite set: all directions; idle, move, attack, mode-switch (where the
unit has modes), damaged, death. The verify script reports 0 failures; one contact sheet per job.
The house reference is the approved G13 Wyvern: tools/art/g13_wyvern_anim.gd + g13_wyvern_sheet.gd, output
docs/g13/anim/wyvern/ (read its manifest wyvern_manifest.json for the schema).

## Source of truth for each unit's look = the APPROVED concept model (never redesign)
| unit (id) | model function lives in | approved page |
|---|---|---|
| Overlord (a_aw_overlord) | aw_models_r_a.gd | art/m3r_a/overlord_concept.png |
| Flail (a_aw_flail) | aw_models_swarm2.gd | art/m3_swarm2/flail_concept.png |
| Mantaray (a_aw_mantaray) | aw_models_r_b.gd | art/m3r_b/mantaray_concept.png |
| Swiftlance (a_aw_swiftlance) | aw_models_swarm.gd (+ owner's pending "better detailing" pass) | art/m3_swarm/swiftlance_concept.png |
| Kestrel (a_aw_kestrel) | aw_models_r_b.gd | art/m3r_b/kestrel_concept.png |
| Hammerhead (a_aw_hammerhead) | aw_models_strike2.gd | art/m3_strike2/hammerhead_concept.png |
| Chimera (a_aw_chimera) | aw_models_r_b.gd (rocket-pod helper changed by rw_b2: hex tube faces) | art/m3r_b/chimera_concept.png |
| Ravager (a_aw_ravager; build key "netcaster") | aw_models_r_b.gd | art/m3r_b/ravager_concept.png |
| Stonefall (a_aw_stonefall) | aw_models_r_c.gd | art/m3r_c/stonefall_concept.png |
| Glare, Faraday, Pinpoint, Veil | aw_models_r_d.gd | art/m3r_d/<unit>_concept.png |
| Nightjar (a_aw_nightjar) | aw_models_hunt.gd | art/m3_hunt/nightjar_concept.png |
| Spindle, Pathmaker, Canopy | aw_models_r_c.gd | art/m3r_c/<unit>_concept.png |
| Meteor, Zenith, Lodestar | aw_models_r_e.gd | art/m3r_e/<unit>_concept.png |
| Skyforge (building) | aw_models_r_a.gd (skyforge) | art/m3r_a/skyforge_concept.png |
Paths: models under game/tools/art/; pages under /home/claude/airwing/art/.

## Output (per unit), in the repo clone: game/docs/aw/anim/<unit>/
- Sheets: `<unit>_<sheet>.png`, `<unit>_<sheet>@2x.png`, `<unit>_<sheet>_mask.png`, `<unit>_<sheet>@2x_mask.png`,
  `<unit>_<sheet>_shadow.png`, `<unit>_<sheet>_shadow@2x.png`; fx sheets `<unit>_fx_<name>.png` (+@2x).
- `<unit>_manifest.json`, same schema as wyvern_manifest.json: unit, facings 16, row_yaw_deg 22.5, scale
  "true scale (10 px per metre)", sheets{file, mask, hd{k:2,...}, shadow, shadow_hd, fw, fh, pivot, rows, frames,
  alt_m{frame: altitude m}}, sequences{name: [sheet, frame list, fps, loop]}, fx.
- REQUIRED sequence families (names fixed, verify checks them): `idle`, `move`, `attack`, `damage` (>= 3 damage
  levels), `death`. `mode` is REQUIRED for units with aw_modes (Swiftlance, Kestrel, Chimera, Stonefall, Spindle,
  Pathmaker, Canopy) and for Veil (belly turret extend), Glare (dome pan), Meteor (pod launch). Mode switchers carry a
  sequence per transition (e.g. `mode_dash_to_hover`, `mode_hover_to_dash`).
- 16 facings (rows), every cell non-empty, every cell has a non-empty team mask (>= 1 px at 1x; the 250 px concept
  bar applies to the unit's main idle/move frames), @2x at exactly 2x the 1x frame size.
- Contact sheet per job in /home/claude/airwing/art/m4/contact_<job>.png (jobs: capstone, air, strike, hunt, support,
  dlc) showing each unit's sequences at 2-3 facings.

## Tooling (built once by `pipe`, reused by every sprite agent)
- `game/tools/art/aw_sprite_lib.gd`: shared cell render (sprite + shadow + mask), merge to sheets, manifest writer.
- `game/tools/art/aw_sprite_sheet.gd`: SceneTree driver: `-- --unit=<id> --cells|--fx|--merge --tmp=<dir>
  [--rows=a-b] [--sheets=x,y]`, sequences come from `game/tools/art/aw_anim_<unit>.gd` (one file per unit: poses
  per frame, using the approved model function read-only).
- `game/tools/art/aw_sprite_verify.gd`: `-- --unit=<id>|--all` prints one line per failure and
  `AW_SPRITE_VERIFY unit=<id> sheets=<n> cells=<n> fail=<n>`; exits 1 if fail > 0. It never weakens a rule above.

## Rules
- Never change an approved model's look. If a pose needs a new moving part, add it in aw_anim_<unit>.gd or post a
  `need` to orch. Owner's bans still apply: no white spike downwash cones on new designs (subtle air-wash only).
- Render with Godot headless, one Godot per agent, 2 CPU cores shared: render rows in chunks, never hold a cell
  render loop in python.

## Amendments (orch, 18:25 PT after the pilot)
- Manifest sequences use the Wyvern dict form {sheet, frames, first, n, fps, loop, note} (pipe's form). Accepted.
- Damage sequences are named damage_1..damage_3. Mask rule: >= 250 px on idle and move frames, >= 1 px on all other
  frames, no mask pixel on a transparent sprite pixel (verify enforces).
- Unit cells hold the airframe, muzzle flash, near-muzzle tracers, jets and air-wash; hits/targets go on fx sheets.
