# E5. Alerts that show where

**Idea in one line.** The "under attack" alert pulses at its spot on the minimap. When your soldiers are concussed, dazed or thrown by a blast, a short radio call and the same pulse tell you where.

**Why.** The alert already knows its position and has a 10 s limit (`presentation/hud/hud.gd:1901-1907, 2040-2049`, checked), but nothing marks it on the minimap. The blast system already sends concussed, dazed and thrown events (`sim/systems/blast8.gd:342, 406, 446`, checked). Concussed and thrown carry a position; dazed carries only the soldier, whose position the screen already knows. The benefit to the player is inferred.

**How in our game.**
- Pass the alert position to the minimap's existing ring drawing (`presentation/hud/minimap.gd:597`).
- Listen to the blast events for your own soldiers, limited per area so it does not spam.
- Display only.

**Size.** Small.

**Needs first.** A radio line, or a generated tone instead.

**Risks and unknowns.** Alert spam in big fights.

**Licence.** Our radio voices are made with Windows' built-in speech voices. Whether Microsoft's terms allow shipping them in a commercial game has not been checked. These are readings, not legal advice.

**Confidence.** Medium.

**You decide.** Are new Windows-voice radio lines OK before those terms are read?
