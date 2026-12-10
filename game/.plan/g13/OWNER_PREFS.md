# Owner preferences that bind G13 planning (orchestrator's notes from earlier sessions, 2026-12-02 to 12-06)

These are standing owner instructions recorded in earlier sessions. Quote them as "owner, <date>" in the scope.

1. **Every new resource gets the timber treatment** (owner, 2026-12-06: "we'll do this entire process for every NEW
   resource we'll be adding into the game just fyi"). Steps: web reference research with sources recorded; one
   gathering building and one gatherer vehicle per faction that uses it, in faction look, sized in real metres, building
   sized to its vehicle; design sheets plus a plain-words write-up approved by the owner BEFORE sprites, data or sim
   code; only the basic worker gathers, once assigned to the resource's building; soldiers never gather; the gathering
   animation shows every step (vehicle fills item by item, a transfer device moves the load, stacking is realistic,
   nothing overlaps). Template files: `tools/art/g12_wood_designs.gd`, `tools/art/g12_wood_models.gd`,
   `docs/g12/WOOD_DESIGNS.md`. G13's closed-loop food / water / air / medicine and any new underground material may be
   new resources: say which are, and plan them under this process.
2. **Unit and building art is researched first** (owner, 2026-12-03): designs drawn without web image research were
   rejected; designs show working mechanisms. Owner approves contact sheets before full sheets.
3. **Unique art for everything** (owner, 2026-12-02; ROADMAP G12): no unit, vehicle or building reuses another's sprite
   or outline.
4. **Buildings sized to the units they train or house**; **realistic, high-definition animation** for every new unit
   (owner, 2026-12-03; `docs/g12/MOTION12_CONTRACT.md`, checked by `tools/art/anim12_check.gd --motion`). Kit scale
   4 m per 64x32 tile; a soldier is 1.8 m = 18 px.
5. **Never show replaced art** in anything the owner looks at; show only the current design (owner, 2026-12-05).
6. **Bunker UI** (owner, 2026-11-30 / 12-01, G11.1): the bunker is a fixed full-screen command screen in the surface
   game's pixel art and HUD; no pan, zoom, rotation or cross-section views; no dropdown-style controls; controls dock in
   the bottom card; B / top-bar button opens it; the minimap slot is the floor stack. Built through `tools/art/g11_bunker.gd`.
7. **Slice pattern** the owner has approved twice: a first playable slice the owner can play and approve
   (`PLAY_G12_1.bat`), then later slices under the same G number; owner design reviews at contact-sheet stage so no full
   sheet is drawn for a design the owner would reject; a "Done when" table with evidence; an "owner decisions" table.
8. **G13.1 waits on G13**: G13.1 "Living Front" (approved 2026-12-06) starts on a branch cut from G13's close-out, takes
   its speed baseline (M1) on the G13 close-out build, and requires "a G13 save loads and plays on" (`docs/G13_1_SCOPE.md`).
9. **Branch**: `MAIN-g12-current` is the default and newest branch; base commit for this plan is `eee1e5f8`.
