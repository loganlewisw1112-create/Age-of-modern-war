# A4. Rebuild the remaining legged machines as real walking models

**Idea in one line.** Move the roughly 19 walkers, spiders and robot dogs that are still old pictures onto the same model path as the Colossus, so all of them walk with planted feet, real joints and true hi-def.

**Why.** This is the direct answer to "move like a real mech would". These units have no hi-def at all, and some (the siege walkers) are cloned pictures with painted marks (`tools/art/g71_siege.gd:2-9`). The same rebuild already gave the Colossus and the Exo Mule code models and a true 2x sheet (whether the Colossus model solves real hip, knee and ankle joints is not yet checked). Proven recipes exist: the XCOM: The Bureau walker, and Factorio's walking machines.

**How in our game.**
- New model files in `tools/art`, using the existing gait tables (`tools/art/g12_rb.gd`), checked by the existing motion and hi-def checks (`tools/art/anim12_check.gd`).
- Units: siege walker, Lazarus, sapper, brute alpha, ember hound, glass stalker, hive conductor, walker, lancer, spider layer, stalker synth, robot dog, the six burrower-family crawlers, prototype walker, plus four exo suits.
- Batches of 4-6 units, each from web reference research.

**Size.** Multi-slice: about 23 units (19 plus 4 exo suits) in batches of 4-6, so 4-6 batches. Each art regeneration run takes about 20 minutes.

**Needs first.** Nothing. A5, A6, A10 and A11 then apply to these units too.

**Risks and unknowns.** It replaces approved art, so each batch needs your approval. Hi-def mech sheets are large (Colossus 52 MB uncompressed at 2x; the heavy mech 117 MB), so about 23 more is a real memory cost to measure.

**Confidence.** High.

**You decide.** Approve each batch. Review the reference images.

