# Shedu (Vhessar v2, war-beast, redesign 2)

Horror war-beast and gate-breaker, 12.2 m (shot list size_m; ~4.5 m at the hump). Owner-approved concept sheet
`docs/g19/vhessar_v2/pilots/shedu_v2r2_concept.png` (redesign 2 after "shedu and lancer look like fucking toys", 12:52;
all v2 sheets approved 15:59). Traces to the 12:52 interview: Q1 horror war-beast (gaunt waist, exposed ribs, scars,
jagged bone plate, nothing round), Q2 hunched quadruped (huge raised shoulders, long clawed forelimbs with elbow spurs,
low head on a thick armoured neck), Q3 split-jaw viper (four jaw sections with fang rows round a raw gullet, venom
strings, black forked tongue, crown of bone spines with torn membrane = the lamassu crown, throat spines = the beard),
Q4 torn bone-spine wings (folded like a tattered cloak, spread to threaten), Q5 bone plate + war-fittings (bronze spikes,
chains, trophy skulls, team war-banner), Q6 darkened venom palette (near-black green, sickly belly, yellowed and stained
bone, acid only in eyes and venom). NO horns. The model (`build`, `split_head`) is the approved one, unchanged in look;
M4 added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body rise, crown spines breathe in and out), jaw sections part slightly, wings stir, tail sway, head turns |
| walk | move | 8 | 9 | yes | four-beat stride on the gait phase (ph = j/8, stride 1.6 m), body bob and pitch, tail sway, banner trails |
| gore | attack | 6 | 9 | no | split-jaw bite: ready; wind-up (rears back, neck drawn in, four jaws split, crown flared, wings half up); neck lunge with jaws wide; the jaws slam shut with an acid burst and venom spray; tearing head-shake; recover |
| gate_breaker_charge | signature | 8 | 10 | no | wind-up crouch with a pawing foreleg and the head drawn back; five frames of the long gallop (stride 2.8 m, head low, plated brow first, earth kicked up); brow-ram impact with an acid burst and shock ring; recover as the rings spread |
| wing_brace | defense | 4 | 7 | no (holds) | the torn wings lift, then sweep forward and down round the head as a bone-spined shield; the body crouches behind them, crown flared; holds the last frame |
| feral | feral | 6 | 9 | yes | network cut: the neck and head thrash side to side, jaws snapping open and shut with venom spray, crown fully flared, wings beating, foreleg raking, tail lashing, eyes blazing (acid flares) |
| death | death | 6 | 7 | no | hit recoil (head thrown up, jaws split), stagger, forelegs buckle, crashes down rolled onto its side with dust, ends lying still; the eyes fade to dark |

Parts: hunched quadruped torso with ribs and scars, clawed forelimbs (four talons, forearm plates, elbow spurs),
digitigrade hind legs, armoured neck, four-section split-jaw head with two pairs of acid eyes, crown of bone spines with
torn membrane, throat spines, spiked tail, dorsal bone shards, shoulder plates, bronze spikes, chains, trophy skulls,
team war-banner (team mask), torn bone-spine wings. FX (FX pass only): earth dust under the feet, acid impact burst,
shock rings, venom spray from the jaw tips, blazing eye flares.

Cell 188 x 140 at 1x (376 x 280 @2x), pivot (95, 90): sized from the measured extents of every frame of every set in all
8 facings (left 91, right 87, up 84, down 45 px round the pivot) plus a margin.

ORCH defaults (builder): new pose keys ny (neck swing), hy (head yaw), wb (wing brace sweep forward), glow (eye glow:
1 normal, >1 blazing, 0 dark), dust / burst / ring / venom (effects); gallop stride 2.8 m in place (no root motion);
wing_brace as the wings swept forward and down (the concept shows wings only folded and spread); death rolls onto the
side about 0.34 rad with the body at 0.9 m; fps values.

Files: `tools/art/g18_vh2_shedu.gd` (model, pose keys, `sets()`), `tools/art/g18_vh2_beasts_a_lib.gd` (effect helpers
fx_dust / fx_arc / fx_burst / fx_venom / fx_eye); `docs/g19/vhessar_v2/shedu/` (sheets 1x/@2x + masks, icon, manifest,
contact sheet, preview/*.gif).
