# V6. Ship wakes that trail and fade

**Idea in one line.** Ships already draw a short V-shaped wake; turn it into a trail that fades out behind them.

**Why.**
- Ships already turn slowly (`presentation/view/motion.gd:28-29`, checked), and a wake shows heading and speed at a glance.
- The V angle is a known physical pattern (opened by the researcher: https://en.wikipedia.org/wiki/Kelvin_wake_pattern).

**How in our game.**
- A wake already exists: ships without their own wake picture get two short lines in a V with a moving highlight (`presentation/view/fx_layer.gd:628-662, 711-727`, checked). It does not trail or fade, and which ships have their own wake pictures is not yet known.
- Add a trail of fading pieces, drawn in one batch (E3's pattern).
- Display only.

**Size.** Small.

**Needs first.** A check of which ships have their own wake pictures.

**Risks and unknowns.** The V shape already exists; only the trail and the fade are new.

**Confidence.** Medium.

**You decide.** Nothing.
