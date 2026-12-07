# E1. When effects run out, drop dust, not explosions

**Idea in one line.** When effect limits fill up, keep explosions, deaths and effects near the centre of the screen, and drop dust and haze first.

**Why.**
- One effect system has a limit on live particles. When it is full, it silently drops **new** particles (`presentation/view/fx61_engine.gd:72-73`, checked).
- Meanwhile, dust and haze from earlier blasts hold their slots for 4-11 s (`:282-295`).
- So in a long fight a new explosion can lose its flame. That consequence is inferred, not seen in a run.
- Halo 3 hit its 256-effect limit, and its biggest set piece then drew no effects at all (opened: https://www.gamedeveloper.com/game-platforms/gamefest-how-i-halo-3-i-s-lots-and-lots-of-sparks-got-made).
- A mobile studio with hundreds of units per battle cuts "small, fast, frequent" effects first (opened: https://www.pocketgamer.biz/vfx-optimisation-in-midcore-games-commonly-overlooked-techniques-and-advanced-methods/).

**How in our game.**
- Count drops per effect type.
- When a blast meets a full limit, remove the oldest low-priority puff instead of dropping the blast.
- Rank the per-frame budget by distance to screen centre.
- Use fewer particles for frequent small effects when many are live.
- Same counters for the other two effect systems (`presentation/view/fx12.gd:30, 67`, `presentation/view/fx_layer.gd:11`).
- Display only.

**Size.** Small.

**Needs first.** Nothing. M1 helps tuning. E7 and V4 should wait for this.

**Risks and unknowns.** Mostly tuning. Finding a puff to remove must be cheap (keep a list per effect type), or the fix itself costs time.

**Confidence.** High on the rule. The numbers are unmeasured.

**You decide.** Nothing.
