# I1. Show real reloads in Last Protocol

**Idea in one line.** In Last Protocol, a soldier shows the reload animation exactly when the simulation says they are reloading, so the staggered squad reloads become visible.

**Why.** You could read "half the squad is reloading, push now", and see that sergeants matter. What exists today (checked in the code):
- Last Protocol already simulates real magazines and sergeant-staggered reloads (`sim/systems/discipline71.gd:355-360`).
- The screen ignores them. It plays a made-up reload, 0.8 s in every 5 s, that has nothing to do with the sim (`presentation/view/motion.gd:672-674`).
- Sentinel units already draw their real reload from the sim (`sim/render_snap.gd:237-240`), so the pattern exists.

**How in our game.**
- Add a "reloading" bit to the frame data, next to the Sentinel bits. It is read from the sim, not saved, so results cannot change.
- Draw it with the existing reload frames.
- In Last Protocol, switch off the made-up timer in both places it lives (`motion.gd:673` and the line in `presentation/view/entity_layer.gd` commented "cosmetic reload 0.8 s in 5 s").
- No new art. No native change.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.**
- Missing the second copy of the timer, or the fast path for the newer poses (`g7_col_sq`) overriding the reload frame.
- Whether this frame choice still shows above 700 drawn units has not been checked.
- Skirmish keeps the made-up timer, so the two modes look different.

**Confidence.** High.

**You decide.** Only approval. A separate, larger question: should skirmish ever get real magazines? That changes balance for every rifle squad.
