# WA31. Fighting while wading: worse aim, no cover, no building

**Idea in one line.** Soldiers wading deeper than the knee fire less accurately and take slightly more damage. Swimmers can't fire at all, and nothing can be built in water. Crossings become something to plan with smoke, suppression and a bridgehead.

**Why.**
- Real river crossings are about exposure. The researchers found a US Army account of the Siverskyi Donets crossing: a pontoon bridge took over 2 hours to build, was shelled 20 minutes after it was spotted, and 50-70 vehicles were lost.
- **Advanced Squad Leader** lets fording units fire only as area fire, with just their own (inherent) firepower, and allows no fortifications in water. The Crossfire tabletop rules let only indirect fire hit boats, at double effect.
- **Today only hills give foot cover** (`sim/terrain.gd:139-141`), and building is allowed only on grass, dirt, beach and hill (`:125-126`). Water already blocks building. Wading changes nothing else.

**How in our game.**
- This is simulation.
- **Cover.** `Terrain.cover_mult` (`terrain.gd:139-141`) gets a depth term: foot standing in water over about 0.5 m takes about 5 percent more damage. This is a PLACEHOLDER.
- **Aim.** Foot units wading over the knee fire with an accuracy penalty, and swimmers (WA7) don't fire.
- **Building.** Building is already blocked on water codes. Make sure WA5's new depth-band codes are blocked too.
- **Hidden.** Line of sight is unchanged. Native line-of-sight blocks only on codes 7, 8 and 12 (`native/rts_core/src/combat.rs:15`), so new water codes don't affect it.

**Pseudocode.**
```gdscript
static func cover_mult_q8(code: int, mc: String, depth_mm: int) -> int:     # 256 = 1.0
	if mc == "foot" and depth_mm > TUNE_WADE_EXPOSED_MM: return 270        # about +5% damage taken
	return 256
static func fire_acc_q8(e: Dictionary, depth_mm: int) -> int:
	if e.get("swim_on", false): return 0
	return 205 if depth_mm > TUNE_KNEE_MM else 256                          # about -20%: PLACEHOLDER
```

**Size.** Small.

**Needs first.** WA1 and WA7.

**Risks and unknowns.** Balance only. Mixing a water penalty with Hill cover needs a rule for which wins.

**Seen in.**
- Advanced Squad Leader B21 (VERIFIED).
- Crossfire waterborne rules on balagan.info (VERIFIED).
- US Army article on the Siverskyi Donets crossing (VERIFIED).
- Company of Heroes 2 newbie guide: some infantry have no shallow-water penalty (VERIFIED, secondary). That suggests a per-unit exemption, for example engineers.

**Confidence.** High that it fits. The values are by feel.

**You decide.** Should some units (engineers, marines) ignore the wading penalty?
