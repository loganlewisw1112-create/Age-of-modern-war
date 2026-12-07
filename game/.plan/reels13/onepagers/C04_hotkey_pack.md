# C4. Hotkey pack

**Idea in one line.** New keys for:
- cycling sub-groups inside a selection;
- cycling idle combat units (PERIOD already cycles idle workers, `hotkeys.gd:17`);
- stepping back through older alerts;
- saving and jumping to camera spots;
- cycling bases;
- following a unit with the camera.

**Why.** These are the standard tools for commanding big armies. StarCraft II has them all: Tab sub-groups, idle cycling, Space through earlier alerts, saved camera spots, base cycling (opened: https://news.blizzard.com/en-us/article/6640645/game-guide-simplified-controls). Today Space jumps to the last alert only, and there are no camera bookmarks (`presentation/ui5/panels/hotkeys.gd:17`).

**How in our game.**
- Add the keys to the hotkey table (`hotkeys.gd:15-22`).
- **Key clashes:**
  - TAB already means "next build category" (`:18`).
  - F2-F5 and F9 are taken (`:21-27`).
  - So TAB could change meaning when units are selected, and bookmarks could go on Ctrl+Shift+number or on keys you set yourself.
- Check that follow-cam does not duplicate the F4 "team cam".
- W1's storm banner joins the alert list.
- Display only.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** Key collisions, and learning cost.

**Licence.** Ideas only.

**Confidence.** High.

**You decide.** What TAB does, and which keys hold camera bookmarks.
