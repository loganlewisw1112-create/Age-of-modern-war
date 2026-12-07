# C1. Shift-queue move and attack orders, with route lines

**Idea in one line.** Hold Shift to chain move, attack and attack-move orders. The chain is drawn as coloured lines for the selected units.

**Why.** You set a route once and turn to another front, which matters at our battle sizes. It is standard in big RTS games:
- Beyond All Reason runs queued commands one by one and colours the lines green for move, purple for fight and red for attack (opened: https://www.beyondallreason.info/commands-20).
- Supreme Commander: Shift and right-click queues after the current order (opened: https://supcom.standardof.net/supreme-commander/controls/giving-orders/).
- We already queue with Shift for walls and patrols, but not for move or attack (`presentation/match_view.gd:1506, 1539, 1559`, checked).

**How in our game.**
- Add an "append" flag to move, attack and attack-move, using the same key rule as walls (`presentation/view/g4b_input.gd:183`).
- Each unit gets a saved queue, which the sim works through on arrival.
- **Fix the reviewer found:** a queued leg started by the sim must not look like a fresh player order to the squad AI (`SquadAI.on_direct_order`).
- Lines are drawn only for the selection, capped, and one batched line per order type, because each line costs a draw call.
- It is a recorded order, so replays stay correct; matches that never use it must give the same replay check as before.
- Later: drag a queued waypoint, as in Supreme Commander.

**Size.** One slice.

**Needs first.** Nothing.

**Risks and unknowns.**
- The save format changes.
- Rules for clearing a queue (patrol, guard).
- How queues mix with battle plans: a plan never overrides a direct order (`sim/systems/plans.gd`).

**Licence.** Ideas only. Nothing copied.

**Confidence.** High.

**You decide.** Nothing.
