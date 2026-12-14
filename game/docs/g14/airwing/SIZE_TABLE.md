# designer4 size_m table (2026-12-11)

Method: tmp/designer4/measure.gd builds each approved model with its aw_anim_<key>.gd build(S,T,pose,fx=false) at yaw 0 (cruise/move frame 0; first frame of first sheet if no move seq), takes min/max of every face vertex in model metres (effects, rotor blur, plumes excluded). length = forward extent, span = lateral extent. size_m = max(length, span) rounded to 0.1 m. Log: evidence/m5/designer4_measure.log. Ravager builds from aw_anim_netcaster.gd.

| unit | old size_m | measured length | span | new size_m | % change |
|---|---|---|---|---|---|
| a_aw_flail | 9.0 | 12.74 | 10.03 | 12.7 | +41.1% |
| a_aw_mantaray | 13.3 | 9.50 | 13.00 | 13.0 | -2.3% |
| a_aw_swiftlance | 10.5 | 12.45 | 6.11 | 12.5 | +19.0% |
| a_aw_ravager | 9.2 | 8.88 | 7.49 | 8.9 | -3.3% |
| a_aw_kestrel | 6.5 | 6.26 | 6.23 | 6.3 | -3.1% |
| a_aw_hammerhead | 15.0 | 12.00 | 15.84 | 15.8 | +5.3% |
| a_aw_chimera | 11.0 | 12.51 | 12.00 | 12.5 | +13.6% |
| a_aw_stonefall | 10.4 | 12.00 | 10.43 | 12.0 | +15.4% |
| a_aw_glare | 10.0 | 12.54 | 12.13 | 12.5 | +25.0% |
| a_aw_nightjar | 7.5 | 10.32 | 8.82 | 10.3 | +37.3% |
| a_aw_spindle | 9.0 | 14.30 | 10.22 | 14.3 | +58.9% |
| a_aw_faraday | 8.0 | 11.54 | 11.59 | 11.6 | +45.0% |
| a_aw_pinpoint | 5.5 | 8.15 | 6.00 | 8.2 | +49.1% |
| a_aw_veil | 9.0 | 10.63 | 10.51 | 10.6 | +17.8% |
| a_aw_pathmaker | 17.6 | 17.60 | 16.40 | 17.6 | +0.0% |
| a_aw_canopy | 13.0 | 16.04 | 13.00 | 16.0 | +23.1% |
| a_aw_meteor | 21.0 | 22.22 | 19.20 | 22.2 | +5.7% |
| a_aw_lodestar | 10.4 | 11.11 | 6.24 | 11.1 | +6.7% |
| a_aw_zenith | 30.0 | 31.82 | 26.00 | 31.8 | +6.0% |
| a_aw_overlord | 27.6 | 29.30 | 25.20 | 29.3 | +6.2% |

Cross-checks: Wyvern (g13_wyvern_anim cruise) length 16.36 m vs 16 m label (+2%). Row-0 screen extent from the same points /10 px per m vs rv_m4b w_r0: flail 12.61 vs 13.0, hammerhead 14.81 vs 15.0, kestrel 6.29 vs 6.4, mantaray 12.74 vs 13.0, ravager 8.77 vs 9.0 (all within 3%).
Notes: Kestrel = 4-body pack in the model layout; Pathmaker = airframe only (24.4 m pad is separate); Mantaray 13.0 vs earlier 13.3 note (current model).
Flags: Overlord 29.3 m exceeds the capstone pad vtol_spot 7 = 28 m (AIRWING_SPEC line 14); Zenith 31.8. _note strings in defs_airwing.json still quote the old size_m (left, change nothing else). ART NOTES prose in the spec still quotes old sizes.
