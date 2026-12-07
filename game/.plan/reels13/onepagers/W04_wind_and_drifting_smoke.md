# W4. Wind, and smoke that drifts with it

**Idea in one line.** Skirmish gets a steady wind; smoke screens drift and thin with it, and line of sight follows the moving cloud.

**Why.**
- Smoke is a fixed circle today (`sim/systems/senses7.gd:207-209, 343-357`, checked). Drifting smoke is a tool you have to time and aim upwind.
- A drift model already ships in Last Protocol: gas spreads, fades and drifts downwind with its own saved wind (`sim/systems/gas71.gd:6-9`, checked).
- Wind exists only in Last Protocol (`sim/systems/weather71.gd:16-17`).

**How in our game.**
- Step 1: a saved, seeded wind for any match, copying the Last Protocol gas pattern. Storms can strengthen it.
- Step 2: move smoke clouds with the wind every few ticks, or store smoke in a grid like the gas.
- It changes match results wherever smoke is used, so the replay check files are refreshed.

**Size.** Small.

**Needs first.** Nothing. W5 (fire leans with wind), W12 (sway) and T1 (smoke laid upwind) use it.

**Risks and unknowns.**
- Sight checks with many clouds are unmeasured.
- Whether the native sight code also checks smoke is unknown.

**Confidence.** High.

**You decide.** Is wind always on, or tied to the weather setting?
