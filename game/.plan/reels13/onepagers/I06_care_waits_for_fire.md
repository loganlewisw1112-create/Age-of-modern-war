# I6. Medics wait for the fire to drop

**Idea in one line.** Buddy aid and medics do not start treating while they or the casualty are pinned. Under fire, only a quick tourniquet-type job runs.

**Why.**
- Real combat casualty care puts returning fire and getting to cover first (opened by the researcher: https://en.wikipedia.org/wiki/Tactical_combat_casualty_care).
- It gives your smoke and suppression another use.
- Today any idle medic walks straight in, with no fire check (`sim/systems/wounds.gd:918-985`, checked).

**How in our game.**
- In the care assignment, skip carers who are pinned or heavily suppressed, and casualties lying in fire.
- Already in id order, with no random draws.
- It changes match results, so the replay check files are refreshed. Best done in the same refresh as E9 and V8.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.**
- In heavy fights medics may idle all battle, so the threshold needs tuning.
- How to test "casualty lying in fire" cheaply is not settled.

**Confidence.** Medium.

**You decide.** Should medics risk themselves, and how much suppression stops them?
