# Wave 2 brief (read after CLIP_GUIDE.md; this file wins where they differ)
The owner called wave 1 "PHENOMENAL" and ordered 60+ more. Same bar or higher. All 47 wave-1 clips in `clips/` are finished and approved: read the ones near your work and copy their techniques; never edit them.

## Lessons from wave 1
- Your scratch files go in a subfolder named after your id under the session scratchpad, never at its top (agents overwrote each other).
- Stock `R.dust` can draw hard dark outlines where puffs stack (combined opacity over ~0.6): use fewer, thinner, fainter puffs (copy the soft dust in `clips/drop_landing.gd` or `clips/slide_cover.gd`).
- Good sources: gaits `walk run sprint stealth_creep`; contacts with walls `vault lean_fire slide_cover`; rolls and `root` work `dodge_roll thrown_getup`; prone `prone_fire crippled_crawl`; wrecks and rigid-body parts `collapse blown_apart`; pistol on a sling `pistol_draw pistol_fire`; knife `blade_stab`; two robots `drag_cripple being_repaired`; groups: the actor engine in `squad_patrol` (preload it; see how `squad_contact` and `squad_breach` use it).
- Hunt overlaps with numbers, not only by eye: a small scratch script that samples capsule distances (rifle vs head, chest, thighs; hand vs scenery) every 0.02 s found most real faults.
- Preview scenery goes in `props` (left out of the game sprites). The victim of a takedown goes there too.
- Keep the canvas (`cw`, `ch`) only as big as the action needs. Disk is nearly full: no videos, no large dumps, delete your own scratch when done.
- Judge motion at speed too: view 16+ frames of the fastest 0.3 s.

## Victims (made by `melee2`, file `victims.gd`; its header says how to use it)
`V.kind` comes from the environment variable `VICTIM`: `soldier` (default), `blood` (same soldier; dark blood on stabs and heavy hits, restrained, no gore or severed parts), `robot` (rival machine: sparks, cables, oil), `none` (nothing drawn).

## Owner rule (2026-12-22)
Blackline NEVER fires blind or unaimed. No gun held over or round cover without the head behind the sight, no spraying from the hip. Every shot is aimed, eye behind the optic (pistol: eye behind its sights). From cover it exposes itself just enough to aim.
- Owner 2026-12-22: no bending or dodging round bullets ("this aint the matrix"). Machine moves must stay physically believable: real weight, gravity, momentum, pushing off the ground.
- Owner 2026-12-22: guns are waterproof. In water the rifle stays shouldered and aimed like SEALs coming ashore, never held overhead.
