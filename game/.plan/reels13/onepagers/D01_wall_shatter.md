# D1. Wall shatter (the reel 2 effect)

**Idea in one line.** When a wall, gate or tower dies, its picture breaks into stone shards, small chips where it was hit and bigger chunks around, which tumble and settle into rubble.

**Why.** Today a dead wall plays a generic explosion and leaves a burning wreck. This is the exact effect in the GOBILLIONS reel, and it makes every breach a moment the player watches. It changes no game outcome, so it is safe. The method is a published, standard real-time technique (Müller-Fischer et al., SIGGRAPH 2013).

**How in our game.**
- View only. It never feeds the simulation, so replays and saves are untouched.
- Hook: the existing death handler `presentation/view/fx_layer.gd:449` (`on_destroyed`), with a branch for wall types.
- The sim deletes the wall before the view hears about it (`sim/world.gd:995-996`), so we add a small view-side record of each live wall's last picture (the frame chosen at `presentation/view/batch_art.gd:1133-1147`).
- Break patterns are made ahead of time: 6-8 per wall art type, stored in the repo. At run time we turn the pattern so the dense side faces the hit. The game does not record where a wall was hit when it dies (`sim/world.gd:996-997`), so the view must guess it from the last shot it saw at that wall, or use the centre of a group of walls that died together. We write our own small cutter (about 150-250 lines, estimated).
- All shards are drawn in one call, the way `presentation/view/fx12.gd:893-896` already draws effects.
- 6-10 shards per wall piece plus 3-5 chips. More would be 2-4 pixel noise at our scale (estimated from the 64 px tile).
- When a blast kills a row of pieces in one tick (`sim/systems/combat.gd:2154-2159`), they break as one strip.
- A shard budget per frame; shards freeze after about 1.5 s into a rubble stamp. At low effects level or far zoom, shards are skipped.
- The pattern is picked from the wall's id, so a replay looks the same.

**Size.** About half a slice. Not blue-sky.

**Needs first.** Nothing. Looks much better with D2 (broken-core art), and hands over to D3 (rubble line).

**Risks and unknowns.** Without inside-of-wall art the shards look paper thin. Frame cost with 20-50 walls dying at once has never been measured. Pre-made patterns can repeat. We do not know GOBILLIONS' engine or exact rules; no devlog exists.

**Licence.** We write our own code. "Godot Polygon Fracture 2D" is MIT and may be read for reference only. "Breakable 2D Sprites" states no licence anywhere: do not use it. (Licence readings, not legal advice.)

**Confidence.** High.

**You decide.** Do shards stay as rubble art or fade? At what effects level do they switch off?

