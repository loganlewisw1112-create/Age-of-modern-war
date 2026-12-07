# W1. Show the storms and night the game already has

**Idea in one line.** Draw rain or snow and haze when a storm hits, with a countdown banner, and stop the Settings "Time of day" option from showing daylight while the battle is being fought at night.

**Why.** The game simulates things you cannot see (checked in the code):
- Storms already ground aircraft and cut sight by 25% (`sim/systems/env12.gd:115-131`). The only sign is a line of HUD text (`presentation/hud/hud.gd:693-694`), and nothing in the view listens to the storm event.
- Foxhole shows storms as fog that cuts vision, and players can forecast them (opened: https://foxhole.wiki.gg/wiki/Weather).
- Night: if you set Settings "Time of day" to Day, Dusk or Night, that choice wins over the game clock (`presentation/view/fac_atmo7.gd:488-494`). The default, Auto, already lets the clock win (`presentation/menu/settings.gd:18`). With Day picked, you can be shot at night on a bright screen with no warning (read from code, not run).

**How in our game.**
- **Storm:** one full-screen effect layer, like the existing one in `presentation/view/world7_layer.gd:6-11` (one extra draw call). It reads the storm state (`env12.gd:135-140`). The banner also goes into the alert list (see C4).
- **Night:** let the game clock win when there is one, or show a "NIGHT" badge. Keep a brightness floor for players who need it.
- Display only, so it cannot change results.

**Size.** Small to one slice (storm). Small (night).

**Needs first.** Nothing. M1 measures the full-screen cost.

**Risks and unknowns.** Full-screen drawing cost at 1440p is unmeasured. Heavy storms must stay readable.

**Confidence.** High (storm). High on the night problem, but read from code, not run.

**You decide.** Does the night override stay as a brightness floor, or go?
