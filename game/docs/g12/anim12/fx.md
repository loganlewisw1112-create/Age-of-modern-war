# FX12: runtime unit effects (G12 slice 12, agent `fx`)

File: `presentation/view/fx12.gd`. MatchView creates it after `fx_layer` (z 3), calls `setup`, feeds every
`ShotFired` after `fx_layer.on_shot` (so it can reuse `fx_layer.muzzle7_last`, the measured barrel tip of that shot),
and ticks it after `fx_layer` with the entity layer's LOD. Tests: `tests/test_fx12.gd`. `FX12_OFF=1` turns it off (perf A/B).

## What already existed (VFX61) and is not drawn again

Flash glow + flame sprite, ground light, mg and autocannon casings, barrel smoke, launcher backblast puffs, the class
tracer line, rocket trail, and one dust puff behind moving ground vehicles every few ticks. FX12 adds only what is
missing from that list.

## Effects and what each is modelled on

| Effect | When | Modelled on |
|---|---|---|
| Flash shape: rifle 4, mg 5 radial petals + short forward cone | each shot, 30-45 ms | Birdcage or pronged flash hiders split the gas into radial jets between the slots. The flash lasts one or two frames. |
| Autocannon: forward cone + 2 side spurts | each shot, ~50 ms | Gas leaving a ported muzzle |
| Tank gun / artillery: 2 lateral jets + forward lobe + reddish disc ahead of the muzzle | each shot, ~60 ms | The muzzle brake turns gas sideways. The "intermediate flash" is the reddish disc in front of the muzzle that the shock wave makes ([Muzzle flash, Wikipedia](https://en.wikipedia.com/wiki/Muzzle_flash)). |
| Hull-side bloom (additive soft pool) | each shot | The flash lights the gun's own hull. VFX61 already lights the ground. Size comes from the class light radius and the unit size. |
| Tracer head moving to the target | mg, autocannon, 1 in 4 rifle rounds | Belts mix a tracer in every 4-5 rounds. Speed is about 850 m/s, which is roughly 2600 px/s on screen here. |
| Rifle cases (brass), mg belt links (steel) | each shot | Ejected to the right of the bore. They arc, bounce twice with restitution 0.35, lie on the ground, then fade (1.1-1.5 s). |
| Dust ring + low dust cloud under tank guns / artillery | each shot | Blast overpressure lifts a ring of dust around a heavy gun ([DTIC AD0838748](https://apps.dtic.mil/sti/pdfs/AD0838748.pdf), a muzzle-device handbook covering dust raised by gun blast). The cloud drifts with the wind and settles in 1.3-2.2 s. |
| Backblast ground dust fan | launchers | Gas thrown backward lifts a cone of dust behind the tube |
| Track dust + grit | moving tracked | Dust is taken from both track rears. The emission rate is proportional to speed relative to the unit's top speed, because unpaved dust rises linearly with vehicle speed and mass. Tracked and wheeled vehicles are modelled separately ([DTIC ADA326039](https://apps.dtic.mil/sti/pdfs/ADA326039.pdf)). Grit arcs and dies on landing. Dust is coloured by terrain, drifts with the wind and settles in 1.4-2.4 s ("settling rate high", [NLM report](https://collections.nlm.nih.gov/ocr/nlm:nlmuid-101676909-bk)). |
| Wheel dust | moving wheeled / hover | Same as tracks, with less grit |
| Footfall ring + puffs | walkers (legged vehicles), cadence 0.9-1.9 steps/s per foot | Alternating feet |
| Footfall puff | soldiers, small | Light dust at each step |
| Exhaust | moving vehicles with an engine: darker and denser with speed | Rear-deck exhaust point, rising with the wind |
| Idle exhaust | stationary vehicles with an engine | Thin blue-grey haze, 2.5 puffs/s |
| Rotor wash rings + outwash dust | airborne rotorcraft | Brownout is ground-effect downwash, and the outwash ring spreads radially. It is stronger the lower the aircraft hovers, because hover height is scaled by rotor radius ([arXiv 2412.16438](https://arxiv.org/html/2412.16438v1), [DTIC ADA509010](https://apps.dtic.mil/sti/pdfs/ADA509010.pdf)). The ring radius is about 0.75 x the art cell width. |
| Jet flame flicker + heat shimmer | airborne jets (anim61 burner or air_high) | Short additive cone with 2-frequency flicker, plus translucent wavy streaks trailing behind |

Scale: unit scale = art cell width / 44 (0.45 .. 2.6); weapon size = VFX61 class flash / 3. Every spawn draws its
randomness from `hash(unit id, shot number or counter, sim tick)` (no shared rng). The same input therefore gives the
same particles, and the test checks this with `digest()`.

## Rendering

Soft dust, smoke and bloom blobs are quads textured with one smooth radial-gradient texture. A gradient has no edge to
pixelate, so they stay clean at any zoom. Flash shapes, tracers, cases, links, grit, rings and jets are pure vector
triangles with per-vertex colour. Three proxies draw them:

- ground (absolute z 1, under the units): rings, dust and footfalls
- over (normal blend): grit, cases, exhaust and shimmer
- additive: flash, bloom, tracer head and jet flame

Each layer is two `canvas_item_add_triangle_array` calls per frame.

## Cost

Particle caps are low 350, medium 600 (the default) and high 900. Spawns past the cap are dropped. Units off screen,
in fog or hidden are skipped, and nothing runs at far LOD (lod 2). At mid LOD (lod 1) only the flash and bloom are drawn.

- Synthetic probe (`.plan/s12/tmp/fx/perf12.gd`): 200 units, all on screen, all moving, each firing about every
  0.3 s, measured over 540 frames. Total CPU per frame, tick plus triangle build:

  | Quality | Avg | Tick p95 | Build p95 |
  |---|---|---|---|
  | high | 4.7 ms | 2.5 ms | 3.9 ms |
  | medium | 3.7 ms | 2.3 ms | 3.0 ms |
  | low | 3.4 ms | | |

- In game, headless (`--autostart --autostart-seed=7 --spawn-test=200 --fps-log --fps-quit=25 --prof`), A/B with
  `FX12_OFF=1`, with about 99 units drawn at zoom 1:

  | | Avg frame | FPS avg | FPS p10 | FX12 cost (avg) | FX12 cost (peak, opening battle) |
  |---|---|---|---|---|---|
  | FX12 on | 8.18 ms | 133 | 106 | p_fx12 0.27 ms + build 0.14 ms | about 2.8 ms |
  | FX12 off | 7.34 ms | 140 | 138 | | |

  Both runs dip at different moments, mostly from the simulation. GPU cost was not measured, because headless runs
  have no renderer.

## Not verified

Nobody has looked at the effects on screen: headless runs draw nothing visible. The shapes, sizes and alphas need a
look in a real window at zoom 0.5, 1 and 2.5.
