# I9. A lunge when soldiers fight hand to hand

**Idea in one line.** When a melee happens, the attacker shows a lunge or rifle-butt strike for 0.4 s.

**Why.** The melee event exists but is drawn only as a 0.8 s clash mark (`sim/systems/discipline71.gd:123`, `presentation/view/signals71_layer.gd:218`, checked).

**How in our game.**
- Reuse the existing throw frames first.
- The event already reaches the view. Display only.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** Melee only happens on Last Protocol's wall-walk, so the payoff is small.

**Confidence.** Medium.

**You decide.** Nothing.
