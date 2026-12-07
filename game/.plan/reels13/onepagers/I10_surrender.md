# I10. Surrender (blue-sky, Last Protocol first)

**Idea in one line.** A broken Last Protocol soldier with an empty magazine and no way back raises their hands instead of running.

**Why.** There is no surrender anywhere in the game (searched). The Close Combat series models surrender when soldiers are out of ammunition (opened by the researcher: https://en.wikipedia.org/wiki/Close_Combat_(series)). It adds a human moment and a reason to cut a unit off.

**How in our game.**
- The rule: a soldier surrenders if all three hold:
  - broken (`sim/systems/morale.gd:609-618`);
  - empty magazine (`sim/systems/discipline71.gd`);
  - no rally path.
- It changes match results, so the replay check files are refreshed.
- One new frame column, on the newer sheets only. It ships with the native-record bundle (A3 step 2, A8).
- The big unknown is prisoners: escort, value and release all need designing.

**Size.** Blue-sky. One slice for the rule and frame, more for prisoners.

**Needs first.**
- I1, so magazines are readable.
- The native-record bundle.

**Risks and unknowns.**
- Tone.
- The AI exploiting it.
- Scope of prisoner handling.

**Confidence.** Low-medium.

**You decide.** Should the game have surrender and prisoners at all?
