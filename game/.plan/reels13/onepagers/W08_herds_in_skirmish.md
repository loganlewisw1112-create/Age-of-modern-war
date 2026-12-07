# W8. Herds and birds that scatter when fighting starts

**Idea in one line.** Skirmish maps get grazing herds and flocks of birds that scatter when fighting breaks out nearby.

**Why.** The map reacts to the battle, and fleeing animals work as a soft alarm. Herds already work in Last Protocol (`presentation/view/world7_layer.gd:12-14, 268-312`, checked). No outside source was opened for this idea.

**How in our game.**
- Lift the Last Protocol-only switch (`world7_layer.gd:17-18`) for a skirmish set of animals.
- Place them from the map seed.
- **Needed fix:** animals may flee only from things you or an ally can see. Otherwise a fleeing herd gives away an enemy hidden in fog (checked: today herds flee from any event with a position, with no visibility test, `presentation/view/world7_layer.gd:316-341`).
- Display only.

**Size.** Small to one slice.

**Needs first.**
- Animal art made from web reference research (your rule).
- Ecology is already on the roadmap: terrestrial ecology and migration in G12, autonomous ecology in G17, wildlife toggles in G18 (`docs/ROADMAP.md:406`).

**Risks and unknowns.**
- Giving away hidden enemies.
- Clutter.

**Confidence.** Medium.

**You decide.** Now, or fold it into the roadmap's ecology work (G12 migration, G17 ecology, G18 wildlife toggles)?
