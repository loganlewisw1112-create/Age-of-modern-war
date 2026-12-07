# E6. Tracers like real belts, and one shared effect palette

**Idea in one line.**
- Machine guns and autocannons show a tracer every fifth round.
- Each faction has its own tracer colour.
- There is a dark gap near the muzzle.
- All effect colours come from one small shared palette.

**Why.**
- Real machine-gun belts often carry a tracer every fifth round ("four-to-one"), tracer colours differ by country, and a delay element makes the trace start a short way from the muzzle (opened: https://en.wikipedia.org/wiki/Tracer_ammunition).
- A pixel-art colour guide says to keep strong colours for focal points and avoid dithering (opened: https://www.adobe.com/uk/products/firefly/discover/pixel-art-colour-palette.html). Blasts would then stand out over tracers and dust.
- Today each effect type picks its own colours freely (`presentation/view/fx61_core.gd:22-30, 110-122`).

**How in our game.**
- Change the tracer colour settings, the tracer line and the tracer head (`presentation/view/fx12.gd:353-363`), using the existing seeded pattern.
- Rifles keep today's 1 in 4.
- Display only.

**Size.** Small.

**Needs first.** E3 first, so that thinning tracers is a look choice, not a speed fix.

**Risks and unknowns.** You may want more tracers for readability.

**Confidence.** High on facts. Medium on the look.

**You decide.** Tracer colour per faction, and sign-off on the palette.
