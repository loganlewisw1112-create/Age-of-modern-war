# V8. Recovery vehicles actually tow

**Idea in one line.** A recovery vehicle hooks a broken-down vehicle and drags it back.

**Why.** Breakdowns exist, and a "tow" placeholder exists. It stores who is towing and runs a timer, but nothing moves (`sim/systems/vehicle_wear9.gd:37-44`, checked).

**How in our game.**
- The towed vehicle follows the tower at a fixed distance, as convoy followers already do (`sim/systems/convoy.gd:1-18`).
- Id order, no random draws.
- It changes match results, so the replay check files are refreshed (ship it with I6 and E9).
- The native movement core must not move the towed vehicle at the same time; how to stop it is unknown.

**Size.** One slice.

**Needs first.** The shared replay-check refresh.

**Risks and unknowns.** Pathing a two-vehicle unit, and towing through rubble or over bridges.

**Confidence.** Low-medium.

**You decide.** Is vehicle recovery worth a slice?
