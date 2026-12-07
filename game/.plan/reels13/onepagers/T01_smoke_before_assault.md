# T1. The AI lays smoke before it attacks

**Idea in one line.** When the AI must attack across open ground under fire, it first covers the crossing with smoke and then goes in.

**Why.** Today the AI crosses open ground with no smoke screen. A force that screens its advance reads as a real combined-arms opponent. All the pieces already exist (checked in the code):
- Smoke already blocks sight in every match (`sim/systems/senses7.gd:207-209, 343-359`).
- The AI's attack already runs in phases: advance, recon, suppress, assault (`sim/ai/doctrine/doc_operational.gd:4-9, 446-480`).
- But the AI uses smoke only to cover a retreat (`doc_operational.gd:805-824`).

**How in our game.**
- In the suppress phase (`doc_operational.gd:453`), ask the existing route planner how exposed the approach is (`sim/ai/doctrine/doc_tactical.gd:200-204`).
- If it is too exposed and a unit or gun can fire smoke, give it a smoke task on the open stretch, the same way the retreat smoke is ordered (`:823-824`).
- Script only, no native code. It changes match results, so the replay check files are refreshed.

**Size.** Small.

**Needs first.** Nothing. If drifting smoke and wind (W4) are built, smoke must be laid upwind of the crossing.

**Risks and unknowns.**
- Smoke can blind the AI's own covering fire.
- The AI may run short of smoke if it spends it on every attack.
- Not yet checked: how a smoke task on the retreat path is actually fired.

**Confidence.** Medium-high.

**You decide.** Nothing beyond approval.
