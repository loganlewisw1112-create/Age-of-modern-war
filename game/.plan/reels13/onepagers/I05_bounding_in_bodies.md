# I5. Show bounding overwatch in the soldiers' bodies

**Idea in one line.** In Last Protocol, the covering team kneels or peeks toward its arc and the moving team runs and drops, using frames we already have. The tactic then reads at every zoom, not only from the icons.

**Why.**
- A designer's blog on Company of Heroes says its cover and firing arcs are tied to visible objects so positioning reads easily (opened: https://gamedeveloper.com/design/on-company-of-heroes). A GDC 2012 squad-AI talk says the visible squadmates are where squad AI must look smart (only its summary was opened: https://gdcvault.com/play/1015665/contactUs).
- Today the tactic shows only as drawn symbols, and only when zoomed in (`presentation/view/signals71_layer.gd:48, 281-320`, checked).

**How in our game.**
- The signals layer already knows each tracked soldier's role and pose (`signals71_layer.gd:108-113`).
- Pass that to the unit drawing and map it:
  - hug wall → crouch;
  - peek → the existing peek frames;
  - bound → run;
  - overwatch → crouch facing the arc.
- Keep the icons as an option. Display only.

**Size.** Small.

**Needs first.**
- I2, for the drop at the end of a bound.
- I7, because 67 sheets have no peek frames.

**Risks and unknowns.** Sheets without the newer pose set have no peek frames. The fast drawing path for the newer poses (`g7_col_sq`) must be taught the new pose key.

**Confidence.** Medium-high.

**You decide.** Keep or hide the icons once the bodies show the tactic.
