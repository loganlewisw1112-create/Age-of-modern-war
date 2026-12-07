# D13. Connected collapse for big structures (blue-sky)

**Idea in one line.** Large buildings are made of cells. Destroy enough supporting cells and the unsupported part falls into its neighbours. Every building, not only walls, shatters with the D1 effect.

**Why.** Collapses spread and look physical. Proof: Brigador Killers ("adjacent tiles can begin to collapse as well"). Noita does a pixel version, but says nothing about determinism, so it cannot be copied as is.

**How in our game.**
- Sim: each big structure gets a cell graph, checked by a support search adapted from the one in `sim/systems/fissures7.gd:644-673`, deterministic.
- View: the D1 cutter applied to each visible face of the building.

**Size.** Multi-slice. Blue-sky.

**Needs first.** D1 must prove the look. D2 for states. Overlaps D12.

**Risks and unknowns.** Large art and sim scope. Cost at scale unknown.

**Confidence.** Low (medium for the visual half once D1 exists).

**You decide.** Fold into G16?
