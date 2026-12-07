# R3. Only redraw layers when something changed

**Idea in one line.** Stop redrawing layers whose picture has not changed since the last sim tick or camera move.

**Why.** Redrawing layers (plus the message-queue flush) cost 9.44 ms across 82 items at the Last Protocol peak (2026-11-22, busy PC, zoom 0.5). A slice on 2026-11-23 already did this at far zoom only. A similar fix cut terrain cost from 3.11 to 1.16 ms.

**How in our game.**
- Extend the existing far-zoom gating in `presentation/match_view.gd` to near zoom, only for layers that are provably identical between ticks.
- Then the terrain leftovers (about 1 ms in total).
- Animated or smoothed layers stay per-frame. Your "no visible trade" rule holds.

**Size.** Small per layer.

**Needs first.** M1.

**Risks and unknowns.** A wrongly gated layer would stutter. Gain is estimated at up to a few ms.

**Confidence.** Medium.

**You decide.** Nothing.

