# T5. Soldiers keep their fire team

**Idea in one line.** Soldiers stay in their A or B fire team for the whole fight; only new arrivals are assigned.

**Why.** Today the squad is re-split into teams every think, by position in a list (`sim/systems/squad_ai.gd:930-942`, checked). One death can therefore swap half the squad between teams (inferred from the rule). During bounding overwatch you could see soldiers cross over mid-move.

**How in our game.**
- Each soldier gets a saved team number, set the first time the squad thinks.
- Newcomers join the smaller team.
- It changes match results, so the replay check files are refreshed.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** It has to fit the existing bounding-overwatch state.

**Confidence.** Medium-high.

**You decide.** Nothing.
