<<<FILE D01_wall_shatter.md>>>
# D1. Wall shatter (the reel 2 effect)

**Idea in one line.** When a wall, gate or tower dies, its picture breaks into stone shards, small chips where it was hit and bigger chunks around, which tumble and settle into rubble.

**Why.** Today a dead wall plays a generic explosion and leaves a burning wreck. This is the exact effect in the GOBILLIONS reel, and it makes every breach a moment the player watches. It changes no game outcome, so it is safe. The method is a published, standard real-time technique (Müller-Fischer et al., SIGGRAPH 2013).

**How in our game.**
- View only. It never feeds the simulation, so replays and saves are untouched.
- Hook: the existing death handler `presentation/view/fx_layer.gd:449` (`on_destroyed`), with a branch for wall types.
- The sim deletes the wall before the view hears about it (`sim/world.gd:995-996`), so the view keeps a small record of each live wall's last picture (`presentation/view/batch_art.gd:1133-1147`).
- Break patterns are made ahead of time: 6-8 per wall art type, stored in the repo. At run time we turn the pattern so the dense side faces the hit. We write our own small cutter (about 150-250 lines, estimated).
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

<<<FILE D02_damage_state_walls.md>>>
# D2. Damage-state walls with inside-of-wall art

**Idea in one line.** Walls and buildings show four states (intact, cracked, breached, rubble), with real broken-core art (rebar, concrete fill, brick), and the state changes what the wall does.

**Why.** The player can read how close a wall is to failing before it fails. It also answers the question a viewer asked under the reel: "can attackers squeeze through immediately?" A visible breached state is that answer. Proof: Headquarters: World War II uses three building states, with the defenders' bonus shrinking as damage grows. Company of Heroes 3 has partial and full collapse.

**How in our game.**
- Today there are only two looks: normal and "damaged" below half health (`presentation/view/batch_art.gd:1133-1147`). Add more steps (for example "breached" below a quarter).
- Wall models in `tools/art` render the extra states and an inside texture that the D1 shards also use.
- Rules, all deterministic and based on health: a damaged building protects its garrison less (`sim/systems/garrison.gd:430`); a breached wall stops blocking fire (`sim/systems/fortify.gd:528`).
- Optional: foot soldiers can climb slowly through a breached wall, vehicles cannot. This is the awkward part. Today passability is set per building type, not per building (`sim/systems/movement.gd:55-92`), so it needs a type swap at the threshold or a new per-building setting. Nobody has checked whether a cheap way exists.
- Build on ordinary building health. `sim/systems/walls71.gd` is Last Protocol only and is the wrong place.

**Size.** One slice, mostly art (each state at 8 facings, normal and hi-def 2x). The climb-through option adds movement, AI and save work.

**Needs first.** Nothing. Feeds D1 (inside art) and D3 (rubble is the last state).

**Risks and unknowns.** A lot of art, and bigger wall sheets in memory. The climb-through route is unproven.

**Confidence.** Medium. The proof games are confirmed; the build route is a design on confirmed hooks.

**You decide.** How many states. Whether a breached wall lets foot soldiers through before it dies. Per your art rule, the broken-core art should be drawn from web reference photos of real breached walls.

<<<FILE D03_rubble_breach_line.md>>>
# D3. Rubble breach line

**Idea in one line.** A dead wall or gate leaves a strip of rubble on its tiles. Foot soldiers cross it slowly and get light cover on it; vehicles cannot cross.

**Why.** Today a dead wall is just a hole. With rubble, the gap becomes a choke point both sides fight over. This is the "rubble line" from the reel turned into tactics. Proof: Company of Heroes 1 (smashed barricades and craters as cover), Company of Heroes 3 (walls blown by satchel charges), Headquarters: World War II (tanks break stone walls), and GOBILLIONS' own Steam page: "leave a breach you need to defend".

**How in our game.**
- Deterministic sim change.
- Reuse the fieldworks system (`sim/systems/fieldworks.gd`), which already has everything rubble needs: "foot only" passability (`:206-215`), cover, and a foot slow-down. Add one new neutral type, "rubble".
- Place it on the dead piece's tiles from the wall-death code (`sim/world.gd:1000-1001`).
- Collect all wall deaths in a tick and update pathfinding once at the end of the tick. Last Protocol has over a thousand walls (reviewer's count), and updating per piece is expensive.
- Only for walls and gates. Line of fire through the gap stays open, as today.
- New rubble strip art from the code models. D1's shards settle onto it.
- An earlier idea to build a new rubble store was dropped: fieldworks already does the job.

**Size.** Small to medium, plus the rubble art. Not blue-sky.

**Needs first.** Nothing. It unlocks D5's rubble cover (free), D7 (clearing), D11 (tanks crossing), and part of D4.

**Risks and unknowns.** Many walls dying in one tick (the once-per-tick update handles it, but the cost at Last Protocol scale is unmeasured). The slow-down needs balance. Whether a new fieldwork type needs a save-version bump is unchecked (probably not). Results must match with the native core on and off; designed to, not yet run.

**Confidence.** High.

**You decide.** Do vehicles never cross, or do heavy ones cross slowly (needs D11)? Does rubble replace the wall's wreck (a wreck is already placed on that tile)?

<<<FILE D04_wall_crush.md>>>
# D4. Falling-wall crush

**Idea in one line.** When a wall piece dies, foot soldiers packed against it take crush damage and a short stun. Troops standing on a collapsing wall-walk take fall damage.

**Why.** It punishes hugging the wall and gives a breach a moment of danger. It is GOBILLIONS' own selling point on Steam: "falling rubble can crush attackers".

**How in our game.**
- Deterministic sim change, applied at the moment of death in the wall-death code (`sim/world.gd` destroy).
- Foot units on the wall's tile and the two tiles on its faces take a fixed amount of damage and a short stun, in id order, no random numbers. It adds no saved state (reviewer's reasoning).
- Wall-walk: units already drop to the ground when their wall piece dies (`sim/systems/wallwalk7.gd:7-8`). What may be missing is fall damage. Nobody checked whether some is already applied. Wall-walks exist only on the counter-nanite facility ring.

**Size.** Small. It changes outcomes, so it needs a test and a rules entry.

**Needs first.** Nothing. Pairs with D1 (the look) and D3.

**Risks and unknowns.** Defenders standing at their own wall get hurt too. A blast that kills a row of walls crushes a wide strip. Balance needs a test scene.

**Confidence.** High that it can be built; medium on balance; low on the wall-walk part until the code is read.

**You decide.** Does the crush hurt the wall owner's own troops?

<<<FILE D05_battlefield_cover.md>>>
# D5. Cover from craters, rubble and wrecks

**Idea in one line.** Foot soldiers in shell craters, on rubble and behind vehicle wrecks get cover in every game mode.

**Why.** The battle makes its own cover, and the player can read it. Proof: Company of Heroes 1 (craters as cover) and Company of Heroes 3 (bomb craters and destroyed vehicles as infantry cover).

**How in our game.**
- Deterministic sim change.
- Craters already exist and are saved (`sim/systems/combat9.gd:75-108`), but give no cover today. Add a crater check to the cover test (`sim/systems/damage.gd:68-90`), next to the forest check.
- Rubble cover comes free with D3.
- Wreck cover exists only in Last Protocol (`damage.gd:78-89`). Widen it to all modes.
- The AI and the interface can read cover through the existing fieldworks function (`sim/systems/fieldworks.gd:158-172`).

**Size.** Small.

**Needs first.** The rubble part needs D3. Craters and wrecks need nothing.

**Risks and unknowns.** Heavy artillery could make cover everywhere. Tune the crater size threshold or cap the bonus.

**Confidence.** High.

**You decide.** Should wreck cover leave Last Protocol and apply everywhere?

<<<FILE D06_breach_memory_ai.md>>>
# D6. Breach memory and breach-aware AI

**Idea in one line.** The game remembers every breach. The attacking AI sends waves through open breaches; the defending AI closes them.

**Why.** Sieges become a story: the gap matters to the AI as much as to the player. It costs very little because the parts already exist. The outside proof is weak (a Rome 2 patch note seen only as a search snippet), so this stands mostly on our own code.

**How in our game.**
- Deterministic sim change.
- A saved breach record already exists but nothing calls it (`sim/systems/combat9.gd:111-115`). Call it when a wall or gate dies (`sim/world.gd:1000-1001`).
- The AI already attacks walls with mortars and engineer charges (`sim/systems/ai_g4b.gd`). Let it read the breach list and route through open ones.
- Remove an entry when the tile is rebuilt. Defenders can close a breach with sandbags (fieldworks).

**Size.** Small.

**Needs first.** Nothing. Better with D3, which makes the breach a defended choke point.

**Risks and unknowns.** The list grows in long matches, so closed breaches must be removed. Whether the breach record is part of the replay state hash is assumed yes but not traced.

**Confidence.** Medium-high.

**You decide.** Nothing beyond approval.

<<<FILE D07_clear_rubble_salvage.md>>>
# D7. Clearing rubble and salvage

**Idea in one line.** Dozers and engineers clear rubble to restore full speed or re-close a breach, and rubble gives a little salvage.

**Why.** A breach becomes something to work on after the fight, not a permanent scar. Proof: Beyond All Reason lets players reclaim wrecks for metal.

**How in our game.**
- Deterministic sim change, on top of D3's rubble.
- Two templates exist: the Last Protocol dozer clearing (`sim/systems/walls71.gd:386-395`) and engineers clearing wire in fieldworks (`sim/systems/fieldworks.gd:10-12`). The dozer one is Last Protocol only, so it must be made general.
- Salvage through the existing scrap code (`sim/world.gd:1022-1044`).

**Size.** Small.

**Needs first.** D3.

**Risks and unknowns.** An economy exploit if rubble salvage is worth more than the wall cost. Add a check.

**Confidence.** Medium.

**You decide.** Who can clear (dozers only, or engineers too) and the salvage rate.

<<<FILE D08_collapse_warning.md>>>
# D8. Collapse warning for garrisoned buildings

**Idea in one line.** Before a garrisoned building collapses, it shows cracks and dust for 2-3 seconds so troops can run out.

**Why.** Collapse feels fair instead of random. Today troops are thrown out with damage, or killed, with no warning (`sim/systems/garrison.gd:377-406`). The outside proof is weak: Company of Heroes 3 has partial and full collapse, but its effect on garrisons is not stated.

**How in our game.**
- A short countdown, counted in sim ticks, in `garrison.gd` before the eject or kill.
- A dust and crack effect in the view during the countdown.

**Size.** Small. It changes outcomes, so it needs a test and new reference results.

**Needs first.** Nothing. Fits D2: the "breached" state can be the warning.

**Risks and unknowns.** Little.

**Confidence.** Medium.

**You decide.** How long the warning lasts.

<<<FILE D09_sappers.md>>>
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

<<<FILE D10_mouseholing.md>>>
# D10. Mouseholing

**Idea in one line.** An engineer charge blows a hole in a house wall so foot soldiers can move through the building.

**Why.** In dense towns, holing through buildings is how infantry moves under fire. Proof: Brigador Killers' developers say that in a fully destructible map you cannot gate players with walls, and mouseholing must be taught.

**How in our game.**
- Deterministic sim change.
- Passability is set per building type, not per building (`sim/systems/movement.gd:55-92`). So either swap the building for a "holed" type that foot can pass, or add a per-building setting. Both are unproven.
- Garrison and town-house rules (`sim/systems/houses12.gd`) need care.

**Size.** About one slice.

**Needs first.** The engineer charge exists. Best after D2 and D3 prove the pattern.

**Risks and unknowns.** House and garrison edge cases. The type-swap route is clumsy.

**Confidence.** Low-medium.

**You decide.** Take it now, or after D2 and D3.

<<<FILE D11_tracked_vs_wheeled.md>>>
# D11. Tracked versus wheeled vehicles

**Idea in one line.** Split "vehicle" into tracked and wheeled, so tanks can cross rubble and broken walls that trucks and jeeps cannot.

**Why.** It makes heavy armour the breach tool. Proof: Headquarters: World War II: "jeeps cannot punch through stone walls, but tanks could".

**How in our game.**
- Deterministic sim change.
- Today there is one "vehicle" movement class (`sim/native_core.gd:21-22`). The split touches the class tables in `sim/systems/movement.gd`, the native core, and every vehicle definition.

**Size.** One slice. Not blue-sky, but wide.

**Needs first.** Nothing. It gives D3 its "heavy vehicles cross slowly" option.

**Risks and unknowns.** Each new class adds pathfinding memory and build time in the native core (to measure). Every vehicle needs a class.

**Confidence.** Medium.

**You decide.** Is the difference worth a new class?

<<<FILE D12_cave_ins_subsidence.md>>>
# D12. Underground cave-ins and sinking ground (blue-sky, G16)

**Idea in one line.** Underground tiles that lose their support collapse after a visible delay, and big collapses make the surface above sink.

**Why.** Digging becomes a risk to manage, and it delivers what the G16 roadmap already plans: cascading collapses, lasting ruins, sinking ground. The outside proof (Dwarf Fortress) could not be confirmed, so this is our own design choice.

**How in our game.**
- Deterministic sim change, built from parts we have: the connectivity check in `sim/systems/fissures7.gd:644-673`, shoring and fault tiles in `sim/systems/understrike_works11.gd`, and the delayed, revealing collapse in `sim/systems/tunnels10.gd:183-198`.
- Show an "unsupported" marker so collapse is predictable, never a surprise.
- Batch all ground changes into one pathfinding update per tick.
- G16 rule holds: same outcome at any effects level.

**Size.** Multi-slice. Blue-sky.

**Needs first.** Nothing in this set. Belongs with G13/G16 underground work.

**Risks and unknowns.** Frustrating if not predictable. Pathfinding cost of large sinkholes is unmeasured.

**Confidence.** Low-medium.

**You decide.** G13, or wait for G16.

<<<FILE D13_big_structure_collapse.md>>>
# D13. Connected collapse for big structures (blue-sky)

**Idea in one line.** Large buildings are made of cells. Destroy enough supporting cells and the unsupported part falls into its neighbours. Every building, not only walls, shatters with the D1 effect.

**Why.** Collapses spread and look physical. Proof: Brigador Killers ("adjacent tiles can begin to collapse as well"). Noita does a pixel version, but says nothing about determinism, so it cannot be copied as is.

**How in our game.**
- Sim: each big structure gets a cell graph checked with the existing connectivity check (`sim/systems/fissures7.gd`), deterministic.
- View: the D1 cutter applied to each visible face of the building.

**Size.** Multi-slice. Blue-sky.

**Needs first.** D1 must prove the look. D2 for states. Overlaps D12.

**Risks and unknowns.** Large art and sim scope. Cost at scale unknown.

**Confidence.** Low (medium for the visual half once D1 exists).

**You decide.** Fold into G16?
