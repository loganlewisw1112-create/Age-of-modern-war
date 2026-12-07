# E3. Draw all tracer lines in one go

**Idea in one line.** Draw every tracer line in one batch per frame, as the newer effect system already does for its particles.

**Why.**
- Today every non-laser shot, rifles included, draws a tracer line made of 2-3 separate line draws (`presentation/view/fx_layer.gd:381-391, 542-553`, checked).
- The newer effect system sends its whole layer in at most two batches (`presentation/view/fx12.gd:884-896`, checked).
- Godot's docs say drawing many lines in one call is faster than many single lines.
- Whether each line really costs its own draw call is our project's working rule, not a documented engine fact, so M1 must measure it.

**How in our game.**
- Build all tracer lines into one triangle list.
- The bright core and glow become colours in that list.
- Display only.

**Size.** Small.

**Needs first.** M1, to prove the saving. Do this before E6.

**Risks and unknowns.** Drawing order against muzzle flashes and explosions may change.

**Confidence.** Medium (it rests on the draw-call rule).

**You decide.** Nothing.
