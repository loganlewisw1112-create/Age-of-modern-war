# V4. Exhaust puff when a vehicle pulls away

**Idea in one line.** A diesel puff from the exhaust when a vehicle starts or speeds up sharply.

**Why.** A cheap, visible sign of engine load that pairs with batch 1 A10's weight bob. No outside source; it is a judgment call.

**How in our game.**
- Use the change in drawn speed (`presentation/view/motion.gd:261`).
- Emit through the existing exhaust effect path (`presentation/view/fx12.gd:6-16`, not re-checked by the reviewer).
- Display only.
- Track marks are not part of this idea; batch 2 W10 and batch 1 R5 already cover them.

**Size.** Small.

**Needs first.** A10, which uses the same start/accelerate trigger, and E1, because they share the effect limit. A9, for big battles: the speed it reads comes from the motion layer, which is off above 700 drawn units.

**Risks and unknowns.** More pressure on the effect limit in big fights. E1 decides what is dropped first.

**Confidence.** Medium.

**You decide.** Nothing.
