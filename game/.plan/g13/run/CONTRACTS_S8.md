# Slice 8 "Surface strike group": names (ORCH, 2026-12-25). Tree G13_Dev/wt8, branch g13-s8, cut from g13-s2 at c590396c7.
- Match rule: `strike13` (cfg and rules flag, beside `network13`). Off = byte-identical to today. All new definitions load only when it is on (scope SAFE-S8): `content13/strike/*.json`, read the way content13 is read now.
- Art groups: g13_anvil, g13_juggernaut, g13_juggernaut_hangar, g13_ugv. Loader part for `composites`: presentation/art/composite13.gd (owner s8-imp1).
- Sim files: sim/systems/ugv13.gd (state key `ugv13`; owner s8-ugv1), sim/systems/anvil13.gd (`anvil13`), sim/systems/jugg13.gd (`jugg13`). Tests: tests/test_ugv13.gd, test_anvil13.gd, test_jugg13.gd, test_strike_art13.gd, test_fct13s8.gd, test_safe13s8.gd.
- Commands start with `ugv_`, `anvil_`, `jugg_`. HUD: presentation/hud/strike13_hud.gd. View: presentation/view/strike13_view.gd.
- Non-square footprints: one shared function for "tiles of a building" used by placement, navigation and picking (contract to be posted by s8-imp1 as fact s8.footprint; the Blackline practice build solved the same thing with Content.rects/blocks, readable in G14_Dev/wt_play/game/sim/content.gd, read only).
- Practice rule: `practice13_s8`; launcher PLAY_G13_S8.bat.
