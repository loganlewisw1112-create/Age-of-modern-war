# W3. Fire, muzzle flashes and flares light up the night

**Idea in one line.** At night, burning ground, gunfire, flares and vehicle lamps cast light, so you can see where the fight is.

**Why.** Night already darkens skirmish matches that switch on the day-night clock, and cuts sight and accuracy (`presentation/view/fac_atmo7.gd:496-500, 1918-1928`; accuracy: `sim/systems/env12.gd:7-8`, `sim/systems/accuracy8.gd:475`; checked). But almost nothing glows, so the fight is hard to read. Flares exist only in Last Protocol (`presentation/view/atmo71_layer.gd:30-32`).

**How in our game.**
- Extend the night layer's existing glow pools (`fac_atmo7.gd:1931-1940`) with light from:
  - fires, which are in the frame data for every match (`sim/render_snap.gd:17`);
  - shots (`presentation/view/fx12.gd:262-279`);
  - flares.
- Use soft additive glow sprites, not Godot's 2D lights. Godot's lights are limited per sprite (a community report puts it at 15-16, for the other renderer: https://forum.godotengine.org/t/working-around-godots-2d-light-limitations-for-a-dark-game/81311).
- Draw all glows as one batch. Display only.

**Size.** One slice.

**Needs first.** Nothing. It is the cheap cousin of batch 1 A12 (lit sprites); A12 could reuse these light sources later.

**Risks and unknowns.**
- Draw calls per glow pool are unmeasured.
- Outside Last Protocol, something has to fire the flares (the AI or you).

**Confidence.** Medium-high.

**You decide.** Nothing.
