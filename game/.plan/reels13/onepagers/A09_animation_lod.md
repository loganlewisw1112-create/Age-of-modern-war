# A9. Keep full animation on the units you are looking at in huge battles

**Idea in one line.** Above about 700 units on screen, keep turret tracking, smooth turning and recoil for the units that matter: selected ones, ones near the middle of the screen, walkers and tanks.

**Why.** Today all of that switches off at once above about 700 drawn units (`presentation/view/entity_layer.gd:1177, 1512`). So the biggest battles, the ones that should look best, look the stiffest. Rotors already ignore this limit, which shows an exception per unit is workable.

**How in our game.**
- A per-unit test next to the existing limit (selected, distance to screen centre, unit class), with a budget of how many units get full motion.
- View only.

**Size.** Small.

**Needs first.** M1, to size the budget. It keeps A10 and A11 visible in big fights (foot dust, A5, is limited by zoom, not by this limit).

**Risks and unknowns.** Frame time. The motion step cost 2.7 ms at the Last Protocol peak, so the budget must be measured, not guessed.

**Confidence.** Medium.

**You decide.** Nothing.

