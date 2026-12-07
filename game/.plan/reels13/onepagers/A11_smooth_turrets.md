# A11. Smooth turret aiming

**Idea in one line.** Give turrets 16 or 32 aim directions while the hull stays at 8, so guns track targets smoothly instead of jumping 45 degrees.

**Why.** A gun that snaps in 45-degree steps is the most visible sign of a budget game. Factorio's car has a separate 64-direction turret; Brigador uses 128 angles; Age of Empires DE renders 32. Giving whole vehicles more directions costs too much memory (a heavy mech at 32 would be about 1.17 GB), but turret pictures are small.

**How in our game.**
- Turrets are already a separate layer for tanks and IFVs, and the turret sheet already has its own direction-count setting (`presentation/view/veh_anim61.gd:286-303`). What is missing is an aim angle finer than the 8 rows the layer passes in today, and turret pictures rendered at 16 or 32 directions.
- Symmetric turrets can be mirrored to halve the cost.
- For all turreted vehicles built from code models. View only.

**Size.** Small to one slice.

**Needs first.** A9, for turret aim in big battles.

**Risks and unknowns.** Mirroring flips baked lighting and one-sided markings. Memory estimated at a few MB per vehicle type.

**Confidence.** Medium.

**You decide.** Nothing.

