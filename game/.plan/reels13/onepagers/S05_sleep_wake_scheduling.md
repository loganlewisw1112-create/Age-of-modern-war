# S5. Let idle units sleep, and spread out periodic work

**Idea in one line.** Systems that run on a timer (morale, supply, wounds, intel) skip units nothing has touched, and their work is spread across ticks instead of landing on the same tick.

**Why.** Smoother frames. Intel alone spikes about 7.3 ms every 10 ticks in our 2k profile. Factorio did this for its roboports, and our own combat code already skips idle units.

**How in our game.**
- Per-system "wake" flags set by events; a central timing table that staggers the periodic systems.
- Caution from our own records: several newer systems write every unit every tick by design, and the hooks needed to prove "nothing changed" were rejected before (`docs/NATIVE_COMBAT71.md:287-288, 306`). So this may apply to fewer systems than hoped.

**Size.** One slice per 2-3 systems.

**Needs first.** M1.

**Risks and unknowns.** A missed wake silently changes outcomes (check by comparing against "always run"). Changing timing needs new reference results. Gain is estimated: a few ms in 10k idle or march scenes, under 1 ms in a 2k fight.

**Confidence.** Medium-low.

**You decide.** Approve new reference results.

