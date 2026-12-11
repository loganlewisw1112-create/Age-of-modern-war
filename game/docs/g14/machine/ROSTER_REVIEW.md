# Cross-roster check (rev-3)

Sources: the 14 ORCH montages `/home/claude/mach14/evidence/orch/<id>_zoom.png`, all opened. The harrower montage has no set labels. I also measured team-mask density over every sheet: alpha pixel count of each mask divided by the sprite's, all sets, using the manifests.

## (a) Silhouettes too close to tell apart at a glance
1. **borer vs grinder.** Both are low, segmented crawlers with a white spoked or spiked cutter disc at the nose and cyan side strips (borer idle/move vs grinder idle/crawl). At RTS zoom the only difference is size; grinder reads as a small borer.
   Fix: give grinder a distinct profile, for example a raised jaw or leg-breaker arm, or a wider, flatter body.
2. **rift vs mantis (landed) vs the existing Vault Spider.** All three are four long dark legs under a compact body with a cyan-striped dorsal hump (rift idle/move vs mantis idle_landed/deploy_snipe). Mantis's rail lance is foreshortened in most facings, and its folded rotors are thin. Rift's triple dorsal pods are the only clear marker.
   Fix: make the mantis lance and folded wing-blades read longer and brighter when landed, or give rift a heavier blade-front.
3. **drillfang, grinder and borer `tunnel` sets.** All three are the same row of brown dirt mounds; only the length differs (drillfang/grinder short, borer wide). That is acceptable for a hidden unit, but a player cannot tell which unit is tunnelling.
   Fix: a per-unit marker in the mound (drill-tip glint for drillfang, cutter sparks for grinder, wide double ridge for borer).
4. **harrower vs relay (packed: idle/move).** Both are low, boxy, flat grey decks on short splayed legs. Harrower's front grippers separate them in attack frames, but in idle and move the two outlines are close.
   Fix: give relay's packed mast a visible stowed profile above the deck.

No other pairs collide. skitters (a swarm of small spiders), wasps (a flying swarm), shrike (delta jet), pavise (biped with a tall shield), mantlet (curved wall), warbeast (big quadruped) and jammer (spider with a violet crown) all read as distinct.

## (b) Palette or detail drift
1. **jammer: a violet/purple palette nobody else uses.** The core crystal, antenna crown, charge arcs and pulse dome are all purple (jammer montage: idle, charge, pulse, jam_building). The Machine kit is dark grey with cyan, amber and red/orange eyes.
   Fix: make the jam effect cyan or white, or ask the owner whether purple is meant to mark EW units.
2. **wasps: amber body as the dominant colour.** Every wasp is an orange-amber body with grey wings. Elsewhere amber is only an accent (wasps montage: hover, fly, sting). The detail level is also the lowest in the roster: each wasp is a few pixels.
3. **mantis: the lightest and most cyan unit.** It has many cyan stripes and a pale grey-white body in fly (mantis montage fly 4/7; mantis_contact.png). Everything else is darker grey with sparse cyan.
4. **warbeast: lighter and denser plating than the rest.** It has the most plates and spikes of any unit (warbeast montage, all frames), and its death frame 5 turns into a brown-black charred blob, a palette no other death uses (others go dark grey with smoke).
5. **grinder: the effect hides the unit.** The detonate frame 4 orange fireball covers the whole unit (grinder montage). Detonate 7 is a dark pillar standing in a crater, which does not read as the Grinder. In crawl/idle the detail level is lower than its neighbours: the body is a black blob with white spikes.
6. **Team-mask density drift** (not visible in montages, but it is a look/team-colour issue). Mask pixels as a share of sprite pixels:

   | Unit | Mask share | Notes |
   |---|---|---|
   | harrower | 2.40% | |
   | shrike | 1.94% | |
   | skitters | 1.80% | |
   | pavise | 1.58% | |
   | jammer | 1.44% | |
   | warbeast | 1.41% | |
   | drillfang | 1.12% | |
   | relay | 1.05% | |
   | wasps | 0.64% | |
   | **mantis** | **0.29%** | |
   | **rift** | **0.26%** | |
   | **grinder** | **0.16%** | crawl set 0.0% |
   | **mantlet** | **0.03%** | 0% in idle, move, wall_deploy |
   | **borer** | **0.02%** | bunker_breach 0.0% |

   The five bold units would show almost no team colour in game. verify_unit.py does not catch this.

## (c) Sharp weapon edges
- **Sharp, with tapered points and steel highlights:**
  - warbeast: claws and tusks
  - mantlet: bottom ram spikes and corner finials
  - pavise: shield point and tail spike
  - shrike: wing edges and nose
  - rift: claw tines
  - mantis: rail lance tip and fore-limb serrations
  - borer: drill spokes
  - grinder: cutter spikes
  - wasps: stingers
  - relay: leg-tip cones
  - skitters: leg tips and mandibles (tiny, but pointed)
- **Not sharp enough:**
  1. **harrower grippers.** In the harrower montage, bottom row and the top-row attack frames, the grippers still read as chunky rectangular jaws with tooth notches, not tapered points. This is the owner's explicit decision ("its grippers must be sharp"), so it should be confirmed in harrower's own review.
  2. **drillfang pincers.** In the drillfang montage, top-row frames 1-3, the front pincers are grey rectangular blocks. The tail stinger is tapered and yellow-tipped, which is fine.
  3. **mantlet rams.** The cone tips are sharp but point backwards, away from the wall (mantlet montage bash 3/5; detail in mantlet.md finding 2).
  4. **jammer** has no weapon edge to judge.

## Seen in passing (outside my units, for the owning reviewers)
- **warbeast `gore 3`:** the stand-in target is an olive tracked hull with a turret. That reads as a tank, which may count as "a specific Human unit".
- **grinder** sets are arm / detonate / emp_disarmed, with a full fireball. Check this against the owner decision: "Grinder cripples (breaks a heavy walker's leg), it does not kill outright".
