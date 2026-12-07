# V5. Helicopters tilt to speed up and flare to stop

**Idea in one line.** Helicopters dip their nose to speed up and lift it to stop.

**Why.**
- The motion layer gives aircraft smooth turning but no body cue: the bob, rock and sway are for ground vehicles and soldiers only (`presentation/view/motion.gd:28-29, 303`, checked).
- Real helicopters tilt the rotor to move (opened by the researcher: https://en.wikipedia.org/wiki/Helicopter_flight_controls).

**How in our game.**
- A pitch amount from the change in speed, for rotary aircraft only.
- Drawn as a small up-or-down shift, or as a pitch frame if the sheet has one (unknown).
- Display only.

**Size.** Small.

**Needs first.** Nothing. A9, for big battles: this is drawn by the motion layer, which is off above 700 drawn units.

**Risks and unknowns.** Without pitch frames in today's 8-facing sheets it may be only a small shift.

**Confidence.** Medium.

**You decide.** Are pitch frames worth adding to the aircraft sheets?
