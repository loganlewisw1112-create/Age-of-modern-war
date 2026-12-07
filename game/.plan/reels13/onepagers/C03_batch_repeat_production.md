# C3. Build 5, 20 or 100 at once, repeat builds, and rally to a unit

**Idea in one line.** Queue 5, 20 or 100 units in one click, set a factory to repeat, push an order to the front of the queue, and rally new units to a unit instead of a point.

**Why.** Far fewer clicks in long matches with thousands of units. Beyond All Reason does exactly this: Shift +5, Ctrl +20, Ctrl+Shift +100, Alt to put an order first, and a Repeat button (opened: https://www.beyondallreason.info/commands-20). Our queue holds 5, and that limit is a game rule (`sim/systems/production.gd:17, 65-66`, checked).

**How in our game.**
- Add a count to the queue order and a repeat switch.
- Either store a count per queue slot, which keeps the 5-slot rule, or raise the limit.
- Repeat re-queues only when you can afford it.
- Rally to a control group is dropped, because the sim cannot see control groups. Rally to a unit is kept.
- It is a recorded order, so replays stay correct; matches that never use it must give the same replay check as before.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.**
- Money locked in long queues.
- The AI may want the same tools.

**Licence.** Ideas only.

**Confidence.** High.

**You decide.** A count per slot, or a higher queue limit?
