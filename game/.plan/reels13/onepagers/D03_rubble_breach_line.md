# D3. Rubble breach line

**Idea in one line.** A dead wall or gate leaves a strip of rubble on its tiles. Foot soldiers cross it slowly and get light cover on it; vehicles cannot cross.

**Why.** Today a dead wall is just a hole. With rubble, the gap becomes a choke point both sides fight over. This is the "rubble line" from the reel turned into tactics. Proof: Company of Heroes 1 (smashed barricades and craters as cover), Company of Heroes 3 (walls blown by satchel charges), Headquarters: World War II (tanks break stone walls), and GOBILLIONS' own Steam page: "leave a breach you need to defend".

**How in our game.**
- Deterministic sim change.
- Reuse the fieldworks system (`sim/systems/fieldworks.gd`). Its "foot only" passability works for any type (`:206-215`); its cover and foot slow-down are written for sandbags, trenches and wire only (`:152`, `:201`), so rubble needs a few lines added there. Add one new neutral type, "rubble".
- Place it on the dead piece's tiles from the wall-death code (`sim/world.gd:1000-1001`).
- Collect all wall deaths in a tick and update pathfinding once at the end of the tick. Last Protocol has over a thousand walls (reviewer's count), and updating per piece is expensive.
- Only for walls and gates. Line of fire through the gap stays open, as today.
- New rubble strip art from the code models. D1's shards settle onto it.
- An earlier idea to build a new rubble store was dropped: fieldworks already does the job.

**Size.** Small to medium, plus the rubble art. Not blue-sky.

**Needs first.** Nothing. It unlocks D5's rubble cover, D7 (clearing), D11 (tanks crossing), and part of D4.

**Risks and unknowns.** Many walls dying in one tick (the once-per-tick update handles it, but the cost at Last Protocol scale is unmeasured). The slow-down needs balance. Whether a new fieldwork type needs a save-version bump is unchecked (probably not). Results must match with the native core on and off; designed to, not yet run.

**Confidence.** High.

**You decide.** Do vehicles never cross, or do heavy ones cross slowly (needs D11)? Does rubble replace the wall's wreck (a wreck is already placed on that tile, and it already gives foot soldiers within one tile light cover in every mode, `sim/systems/morale.gd:9`)? Rubble's own cover should be on top of that, not a duplicate.

