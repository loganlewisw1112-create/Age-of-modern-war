# C7. A slow speed, and a "paused: you can still give orders" banner

**Idea in one line.** Add a 0.5x game speed, and tell the player that orders work while paused.

**Why.**
- Big battles are easier to command slowly.
- Orders already work during pause and are replay-safe, because every order is stamped for the next tick (`sim/world.gd:712-725`). This was read from code; it has not been run.
- Age of Empires II DE has a Slow speed (opened: https://www.ageofempires.com/age-ii-de-accessibility/).
- They Are Billions advertises giving orders while paused (opened: https://store.steampowered.com/app/644930/They_Are_Billions/).

**How in our game.**
- Add a button to the speed buttons (`presentation/hud/hud.gd:208-215`).
- Game speed only changes how fast frames feed the sim (`presentation/match_view.gd:612-613`), so results cannot change.
- Add a banner while paused.
- Display only.

**Size.** Small.

**Needs first.** Nothing. It must be off in online play (G18).

**Risks and unknowns.** None known beyond online play (G18).

**Confidence.** High.

**You decide.** Nothing.
