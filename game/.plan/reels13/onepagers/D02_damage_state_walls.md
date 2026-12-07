# D2. Damage-state walls with inside-of-wall art

**Idea in one line.** Walls and buildings show four states (intact, cracked, breached, rubble), with real broken-core art (rebar, concrete fill, brick), and the state changes what the wall does.

**Why.** The player can read how close a wall is to failing before it fails. It also answers the question a viewer asked under the reel: "can attackers squeeze through immediately?" A visible breached state is that answer. Proof: Headquarters: World War II uses three building states, with the defenders' bonus shrinking as damage grows. Company of Heroes 3 has partial and full collapse.

**How in our game.**
- Today there are only two looks: normal and "damaged" below half health (`presentation/view/batch_art.gd:1133-1147`). Add more steps (for example "breached" below a quarter).
- Wall models in `tools/art` render the extra states and an inside texture that the D1 shards also use.
- Rules, all deterministic and based on health: a damaged building protects its garrison less (`sim/systems/garrison.gd:430`); a breached wall stops blocking fire (`sim/systems/fortify.gd:528`).
- Optional: foot soldiers can climb slowly through a breached wall, vehicles cannot. This is the awkward part. Today passability is set per building type, not per building (`sim/systems/movement.gd:55-92`), so it needs a type swap at the threshold or a new per-building setting. Nobody has checked whether a cheap way exists.
- Build on ordinary building health. `sim/systems/walls71.gd` is Last Protocol only and is the wrong place.

**Size.** One slice, mostly art: each new state needs all 16 connection pictures (`conn_0`-`conn_15`) for each of the 9 wall, gate and tower types (`assets/generated/manifest.json`). Walls have no hi-def 2x sheets today, so hi-def wall art would be extra work. The climb-through option adds movement, AI and save work.

**Needs first.** Nothing. Feeds D1 (inside art) and D3 (rubble is the last state).

**Risks and unknowns.** A lot of art, and bigger wall sheets in memory. The climb-through route is unproven.

**Confidence.** Medium. The proof games are confirmed; the build route is a design on confirmed hooks.

**You decide.** How many states. Whether a breached wall lets foot soldiers through before it dies. Per your art rule, the broken-core art should be drawn from web reference photos of real breached walls.

