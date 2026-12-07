# D9. Sappers: undermining a wall from a tunnel

**Idea in one line.** Combat engineers dig, hidden, from a tunnel entrance to the nearest enemy wall and blow it from below. The defender sees a sign on the surface and can counter.

**Why.** A slow, readable siege option that ties the surface war to the underground game (UNDERSTRIKE). Proof: Stronghold 1 tunnelers head for the nearest reachable wall piece. The same source shows players found entrance placement hard to learn, so ours must be one command.

**How in our game.**
- Deterministic sim change.
- Extend the engineer's existing charge order (`sim/systems/g4b_mech.gd:742`), which the AI already uses on walls.
- The approach starts from a tunnel entrance (`sim/systems/tunnels10.gd`), with a dig timer in ticks.
- The surface sign reuses the existing tunnel "hollow" tell (`tunnels10.gd:65`).
- Counters: counter-dig, or a sacrificial pillar.

**Size.** One slice.

**Needs first.** Nothing hard. D6 lets the AI use the breach it makes.

**Risks and unknowns.** Players not understanding where to start the dig.

**Confidence.** Medium.

**You decide.** Which units can sap. Whether this goes in G13 UNDERSTRIKE III or the next surface slice.

