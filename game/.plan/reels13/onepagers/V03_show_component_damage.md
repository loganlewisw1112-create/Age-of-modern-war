# V3. Show why a tank stopped

**Idea in one line.** A tank with a broken track shows it (track hanging, hull still), a tank whose gun is knocked out freezes its turret, and a sensor hit smokes.

**Why.** Damage to mobility (tracks or wheels), weapons and sensors, and its repair, already exist (`sim/systems/damage.gd:30`, `sim/systems/status.gd:34`, `sim/systems/repair.gd:10`, checked). But you cannot tell why a tank stopped moving or stopped firing.

**How in our game.**
- Draw cues when mobility or weapon reach zero.
- No field for this was found in the frame data by searching for its name (another name could carry it; not checked), so a new read-only export is probably needed. It is not saved, so results cannot change.
- Damage overlays are drawn in the code-model pipeline.
- Display only.

**Size.** Small (cues) to one slice (overlay art).

**Needs first.** The frame-data export.

**Risks and unknowns.**
- Overlays per facing (8) per chassis is real art work.
- Clutter at far zoom.

**Confidence.** Medium.

**You decide.** Which damage states deserve art.
