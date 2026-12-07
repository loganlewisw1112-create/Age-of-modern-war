# A5. Foot dust exactly where and when the foot lands

**Idea in one line.** Make dust puff on the frame a foot lands, at that foot, instead of on a free-running timer.

**Why.** Dust that misses the foot looks fake at close zoom. Dust in step with the foot is what sells weight. Today the dust runs on its own timer and alternates sides at a fixed spot (`presentation/view/fx12.gd:556-577`), so it cannot match the walk.

**How in our game.**
- The model already knows where each foot is in each frame. When the sheet is made, save a small "foot lands here" list per frame.
- The effects layer fires dust when the unit enters that frame, at that foot's position.
- Picture-only units keep the timer. Same dust shapes and limits as today. View only.

**Size.** Small.

**Needs first.** Nothing. Covers more units after A4.

**Risks and unknowns.** Dust only shows at close zoom today (`presentation/view/fx12.gd:557`). It does not depend on the 700-unit motion limit: its level comes from zoom alone (`presentation/view/entity_layer.gd:1025`). The new dust should read the frame the unit layer already picks outside that limit, so it does not need A9.

**Confidence.** High.

**You decide.** Nothing.

