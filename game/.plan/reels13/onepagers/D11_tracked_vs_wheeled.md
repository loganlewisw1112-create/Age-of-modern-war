# D11. Tracked versus wheeled vehicles

**Idea in one line.** Split "vehicle" into tracked and wheeled, so tanks can cross rubble and broken walls that trucks and jeeps cannot.

**Why.** It makes heavy armour the breach tool. Proof: Headquarters: World War II: "jeeps cannot punch through stone walls, but tanks could".

**How in our game.**
- Deterministic sim change.
- Today there is one "vehicle" movement class (`sim/native_core.gd:21-22`). The split touches the class tables in `sim/systems/movement.gd`, the native core, and every vehicle definition.
- Crew bail-out and vehicle wear find vehicles by that class name (`sim/systems/vehicle_crew9.gd:7-8`, `sim/systems/vehicle_wear9.gd:11-12`), and the terrain speed table is keyed by it (`sim/terrain.gd:94-121`), so a new class would silently drop tanks out of them unless they are updated too.
- Cheaper option: keep one movement class and add a per-unit `chassis: tracked | wheeled` setting that adds a tracked row to the speed table and passability. This works only if tanks and trucks can keep sharing one pathfinding class; if rubble passability really has to differ between them, the full split is needed.

**Size.** One slice. Not blue-sky, but wide.

**Needs first.** Nothing. It gives D3 its "heavy vehicles cross slowly" option.

**Risks and unknowns.** A ramp slope rule already exists (`sim/systems/elevation.gd:255-262`); tracked and wheeled slope numbers belong there. Each new class adds pathfinding memory and build time in the native core (to measure). Every vehicle needs a class.

**Confidence.** Medium.

**You decide.** Is the difference worth it, and if so, a new movement class or the cheaper chassis setting?

