# I3. The rifle kicks on each real shot

**Idea in one line.** The recoil kick plays on each actual shot instead of every 0.55 s while the soldier is firing.

**Why.**
- Muzzle flashes already appear once per real shot (`presentation/view/fx_layer.gd:117-122`, checked).
- The kick runs on its own clock (`presentation/view/motion.gd:33, 268-270`), so flash and body can disagree.
- A note in the code already plans this: "on_shot adds the exact shots once wired" (`motion.gd:268`).
- In Last Protocol, machine-gun crew bursts would then show their real simulated fire rates for free (the crew-weapon rules run only in Last Protocol, `sim/systems/crew71.gd:2, 19`).

**How in our game.**
- When the shot event arrives (the effects layer already gets it), trigger the existing kick for that shooter.
- Drop the clock for units that fired this frame.
- Display only, no new art, no native change.

**Size.** Small.

**Needs first.** Nothing. A9 makes it work above 700 drawn units.

**Risks and unknowns.** Shot events are very frequent in 10,000-unit battles. The kick uses no effect slot, so the cost should be small (unmeasured).

**Confidence.** Medium-high.

**You decide.** Nothing.
