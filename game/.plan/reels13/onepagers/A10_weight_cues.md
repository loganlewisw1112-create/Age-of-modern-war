# A10. Vehicles that show their weight

**Idea in one line.** Make vehicles show their speed and weight when they start, stop and change speed: a jeep bobs lightly, a howitzer dips hard, and a column of vehicles does not bob in perfect step.

**Why.** These small cues are what make a tank read as forty tons. What exists today (checked in the code):
- A ground vehicle gets one small bob, at most 1 pixel, when it starts or stops (`presentation/view/motion.gd:88-99, 314-316, 413-415`; switched on where `presentation/view/entity_layer.gd` sets `m.susp12 = true`). It is the same for a jeep and a howitzer, does not depend on speed, and nothing reacts to a change of speed while moving.
- Walkers and Machines already keep a deeper brake dip (2.35 px) and launch squat (1.55 px) (`motion.gd:101-103, 406-412`).
- While moving there is a 0.85 px suspension rock and a small sway into turns (`motion.gd:371-378`).
- Gun recoil already scales by weapon class, with a per-unit override (`presentation/view/veh_anim61.gd:133-143`).

**How in our game.**
- Scale the existing start/stop bob by the speed just before the change and by weight class (`motion.gd:96-99, 261`).
- Fire the same bob when speed drops or rises sharply while still moving.
- Give the bob a per-unit phase; the rolling rock and idle frames already have one, the bob does not (`motion.gd:374`, `veh_anim61.gd:204`).
- Recoil: only tune the per-unit values where a big gun sits on a light hull.
- View only, free-running.

**Size.** Small.

**Needs first.** Nothing below 700 drawn units. Above that every motion cue switches off, recoil included (`entity_layer.gd:25`, the `MOTION_CAP` line, and the `motion_on =` line in the same file, checked), so A9 is needed for big battles.

**Risks and unknowns.** Overdone springs look toy-like; the right amounts are a tuning job. The opt-in native drawing copy (off by default) has none of the newer bob code, so it would need porting or must stay off.

**Confidence.** Medium (high that the gap exists).

**You decide.** The current motion rule keeps the vehicle bob to "a pixel or less". Do you want heavy vehicles to dip deeper than that?
