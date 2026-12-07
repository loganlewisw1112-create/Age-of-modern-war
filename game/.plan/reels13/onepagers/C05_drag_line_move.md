# C5. Drag a line to spread units along it

**Idea in one line.** Right-drag a line on the ground and the selected units spread out evenly along it. Facing from the drag direction can come later.

**Why.** It is the fastest way to set a firing line. All three of these games have it:
- Beyond All Reason (opened: https://www.beyondallreason.info/commands-20).
- Supreme Commander (opened: https://supcom.standardof.net/supreme-commander/controls/giving-orders/).
- Total War, in deployment (opened: https://wiki.totalwar.com/w/Mastering_Battles.html).

Facing by drag during battle could not be confirmed, so facing comes later.

**How in our game.**
- Move and attack-move get a "line from A to B" option.
- Our formation code already places each soldier in a slot without paths crossing (`sim/systems/formations7.gd:984-1068`), and it has a matching native copy. So the line is fed in as a new formation shape. No new slot code is written.
- The native copy must match or fall back.
- It is a recorded order, so replays stay correct; matches that never use it must give the same replay check as before.

**Size.** One slice.

**Needs first.** Nothing. Pairs with C1 (queue line moves).

**Risks and unknowns.**
- A burst of path requests when 500 units get new goals at once. Batch 1 S7 (path budget) covers that.
- The native copy must match.

**Licence.** Ideas only.

**Confidence.** Medium-high.

**You decide.** Nothing now. Facing later.
