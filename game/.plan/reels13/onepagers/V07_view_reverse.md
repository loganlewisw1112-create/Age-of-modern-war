# V7. Vehicles back up instead of spinning around

**Idea in one line.** When a vehicle's facing would flip almost all the way round for a short move, draw it backing up (hull keeps its facing, tracks run backwards) instead of spinning on the spot.

**Why.** Tanks reverse; spinning in place looks wrong. OpenRA and the Spring engine both support reversing (their source code, opened by the researcher: https://raw.githubusercontent.com/OpenRA/OpenRA/bleed/OpenRA.Mods.Common/Activities/Move/Move.cs and https://sources.debian.org/src/spring/98.0%2Bdfsg-1/rts/Sim/MoveTypes/GroundMoveType.h).

**How in our game.**
- In the motion step (`presentation/view/motion.gd:237-241`), add a reverse flag per vehicle.
- Run the track animation backwards (`presentation/view/veh_anim61.gd`).
- Display only.

**Size.** Small.

**Needs first.** V2 (same turning code). A9, for big battles: this is drawn by the motion layer, which is off above 700 drawn units.

**Risks and unknowns.** The display cannot see how long the move is, so it guesses. It looks wrong if the unit then drives far backwards.

**Licence.** OpenRA and Spring are GPL. Ideas only, no code.

**Confidence.** Low-medium.

**You decide.** Is a guessed reverse good enough, before the real one (V9)?
