# C6. Drag a circle to suppress, attack or repair an area

**Idea in one line.** Drag a circle to suppress an area, attack everything in it, or repair everything in it. Hold Alt to keep the repair area active.

**Why.** Beyond All Reason has area attack and area repair by dragging a circle, and Alt keeps repair running (opened: https://www.beyondallreason.info/commands-20). Our suppress order takes only a point today (`presentation/hud/g2_commands.gd:478`, checked).

**How in our game.**
- Copy the existing drag-circle tool used for auto-evacuation and resupply (`presentation/view/g4b_input.gd:315-336`).
- Give suppress a radius, and add area attack and area repair orders.
- The circle shape already exists in the sortie order (`:283`).
- Targets are scanned in id order, capped.
- It is a recorded order, so replays stay correct; matches that never use it must give the same replay check as before.

**Size.** One slice.

**Needs first.** Nothing.

**Risks and unknowns.** Scan cost of large circles at 10,000 units (unmeasured).

**Licence.** Ideas only.

**Confidence.** Medium-high.

**You decide.** Nothing.
