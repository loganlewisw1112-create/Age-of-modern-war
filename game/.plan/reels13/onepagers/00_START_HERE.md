# Start here: 107 ideas in two batches

Each idea has its own one-page file in this folder. Approve, reject or change any of them; approved ones go into the next G slice plan.

- **Batch 1 (39 pages):** the two reels and the optimization research. Ids M, D, A, S, R.
- **Batch 2 (68 pages):** six new tracks. Ids I (infantry), V (vehicles), E (combat effects), T (unit AI and tactics), W (weather and living battlefield), C (command and control). Batch 2 builds on batch 1 by id and never repeats it.

## What the two reels are
- **Reel 1** shows a free Houdini plug-in wrapping NVIDIA's **Kimodo**, an AI model that turns a typed sentence into a human motion clip on your own graphics card. We would not need Houdini. It does humans only: no mechs, vehicles or weapons. See A1.
- **Reel 2** is Team Telor explaining wall destruction in their game **GOBILLIONS**: the wall breaks into irregular stone pieces (small where hit, bigger around), falls into a rubble line, and the horde pours through the gap. See D1 and D3.

# Batch 1

## Suggested order
1. **M1 Measure first.** Nothing about speed is known for G8-G12. Every speed idea waits on this.
2. **Breach gameplay core, together:** D3 rubble line, D6 breach memory, D5 cover, D4 crush. Small to small-medium, all on one hook.
3. **Breach look, alongside:** D1 wall shatter with D2's broken-core art. View only, so it can run in parallel.
4. **Cheap animation wins:** A2 importer, A7 soldier walk, A5 foot dust, A3 step 1, A9 animation in big battles (sized by M1), then A10 weight cues.
5. **Your Kimodo trial** (A1) can run any time; A1 is built only if the trial looks good.
6. **A4 legged rebuild** in batches with A6, and A11 turrets.
7. **Speed work the measurement supports:** S2, S3 stage 1, R2, R3, R4.
8. **Follow-ons:** D7, D8, D9, D11, A3 step 2 with A8 (both touch the parked native drawing copy once), R5, R6, A13, D10, S3 stage 2, S4-S7.
9. **Blue-sky last:** D12, D13, A12, S8.

## The ideas
| Id | Idea | Size | Confidence |
|---|---|---|---|
| M1 | Measure first: fresh speed baseline | Small to one slice | High |
| D1 | Wall shatter (reel 2 effect) | Half slice | High |
| D2 | Damage-state walls, inside art | One slice | Medium |
| D3 | Rubble breach line | Small-medium | High |
| D4 | Falling-wall crush | Small | High / medium balance |
| D5 | Cover from craters, rubble, wrecks | Small | High |
| D6 | Breach memory and AI | Small | Medium-high |
| D7 | Clearing rubble, salvage | Small | Medium |
| D8 | Collapse warning | Small | Medium |
| D9 | Sappers from tunnels | One slice | Medium |
| D10 | Mouseholing | One slice | Low-medium |
| D11 | Tracked vs wheeled | One slice | Medium |
| D12 | Cave-ins, sinking ground | Multi-slice, blue-sky | Low-medium |
| D13 | Big-structure collapse | Multi-slice, blue-sky | Low |
| A1 | Kimodo deaths, hits, falls (reel 1) | One slice after trial | Medium-low on quality |
| A2 | Motion importer and viewer | Small | High |
| A3 | Per-frame timing | Small, then one slice | Medium-high |
| A4 | Rebuild ~23 legged machines (19 plus 4 exo suits) | Multi-slice | High |
| A5 | Foot dust on the foot plant | Small | High |
| A6 | Walker gait polish | Small-one slice | High |
| A7 | Soldier walk from real numbers | Small | High |
| A8 | Mocap soldier movement | One slice | Medium |
| A9 | Animation in huge battles | Small | Medium |
| A10 | Vehicle weight cues | Small | Medium |
| A11 | Smooth turrets | Small-one slice | Medium |
| A12 | Lit sprites | Multi-slice, blue-sky | Medium-low |
| A13 | Antennas and cables | One slice | Medium-low |
| S2 | Install designed exact cuts | One slice | Medium-high |
| S3 | Two-PC replay check, cheaper hash | Small, then one slice | High / medium |
| S4 | Cheaper sim for far idle units | One slice+ | Medium |
| S5 | Sleep/wake, spread spikes | One slice per 2-3 systems | Medium-low |
| S6 | Cheaper unit data reads | Multi-slice | Low-medium |
| S7 | Path budget by work | One slice | Medium |
| S8 | Multi-core native core | Multi-slice, blue-sky | Low-medium |
| R2 | Cut wasted draw calls | One slice | Medium |
| R3 | Redraw only on change | Small per layer | Medium |
| R4 | Loading-screen warm-up | Small | High |
| R5 | Lasting craters and scorch marks | One slice | Medium |
| R6 | Instanced particles and debris | One slice | Medium |

## Honest limits of batch 1
- No speed gain in any page is measured. Every number is from a dated file in the repo or is marked as an estimate.
- The reels were read from frames and on-screen captions; the audio could not be transcribed.
- Licence notes are readings, not legal advice.
- Still open: Kimodo's quality on combat motion (your trial), Adobe's Mixamo terms at the source, the BONES-SEED and HY-Motion licences, GOBILLIONS' engine and breach rule, and which soldiers in the game are drawn by the jointed figure that A2, A7 and A8 build on (most infantry use the older g7 figure).
- Ideas the research dropped (already built, wrong for our renderer, or unlicensed) are listed in `.plan/reels13/out/SYNTHESIS_part1.md` section 5 and `SYNTHESIS_part2.md` section 6.

# Batch 2

## The rule that shapes batch 2
Many ideas here are "the game already simulates it, but you can't see it": storms, night, component damage, staggered reloads, strike warnings, crew drills. Those are display-only, cheap, and cannot break replays, so they go first. Ideas that change match results are grouped so the replay check files are refreshed once per group.

## Suggested order
1. **M1 and the A9 decision (batch 1) first,** for costs, and for whether motion shows above 700 drawn units. Neither blocks the small items below.
2. **Quick display-only wins:**
   - W1 night fix and storm look, C7 slow speed, C4 hotkeys, C2 colour-blind colours, W2 winter look.
   - E1 effect budget, I1 Last Protocol reloads, I3 recoil on shot, I2 step 1, I4 idle scan, I9 melee lunge, V1 wheels by distance.
   - E4 strike marker (after you set its fog rule), E5 alerts (a made tone until the speech-voice terms are read), E2 shake.
3. **Draw-call and look items, measured against M1:** E3 then E6 tracers, V2 then V7 turning, V5 helicopters, V6 wakes, E8, E7 after E1, V4 after A10 and E1.
4. **AI tactics, one replay refresh:** T6 first, then T2, T3, T1, T5, T4. Ship with batch 1 D6 and D5. T7 goes last because it shifts every replay.
5. **Command orders, one replay refresh:** C1, C3, C6, C5.
6. **Other simulation changes, one replay refresh:** I6 medics, E9 cook-off, V8 towing.
7. **Environment simulation:** W4 wind and smoke, W5 fire, W10 wetness, with T9. Then W6 ice after W2.
8. **Art slices, in parallel lanes:**
   - I7 pose gap, I8 crew poses, V3 damage overlays, I5 after I2 and I7.
   - W7 construction stages, W8 herds, W3 lights, W9 and E10 sound.
9. **Later:** T8 (after its code check), C8, C9, C10, E12, W10 tracks, W11 cold, W12 sway, E11 (after a real run confirms it).
10. **Native drawing bundle, with batch 1 A3 step 2 and A8:** I2 step 2 dive, I10's hands-up pose if you approve surrender, and I8 crew poses if crews draw on that path.
11. **Blue-sky last:** I10 surrender, I11 layered soldiers, V9-V12, W13 dam flood, C11 replay timeline.

## The ideas
| Id | Idea | Size | Confidence |
|---|---|---|---|
| I1 | Real reloads in Last Protocol | Small | High |
| I2 | Drop to the ground, no snap | Small, then one slice | High (step 1) |
| I3 | Recoil on each real shot | Small | Medium-high |
| I4 | Waiting soldiers look around | Small | High |
| I5 | Bounding overwatch in the bodies | Small | Medium-high |
| I6 | Medics wait for the fire to drop | Small | Medium |
| I7 | Wound and panic poses for 67 sheets | One slice | Medium |
| I8 | Barrel swaps and AT loaders | One slice | Medium |
| I9 | Melee lunge | Small | Medium |
| I10 | Surrender | Blue-sky | Low-medium |
| I11 | Legs and torso drawn separately | Blue-sky | Low |
| V1 | Wheels turn by distance in big battles | Small | High (fault) / medium (cost) |
| V2 | Drive round corners, no side-slip | Small | Medium |
| V3 | Show why a tank stopped | Small to one slice | Medium |
| V4 | Exhaust puff on pull-away | Small | Medium |
| V5 | Helicopter tilt and flare | Small | Medium |
| V6 | Ship wakes that trail and fade | Small | Medium |
| V7 | Back up instead of spinning | Small | Low-medium |
| V8 | Recovery vehicles tow | One slice | Low-medium |
| V9 | Real turning in the simulation | Blue-sky | Low-medium |
| V10 | Hull-down | One slice | Low |
| V11 | Turret swing time in the simulation | Multi-slice | Low |
| V12 | Waterline at fords | One slice | Low |
| E1 | Drop dust, not explosions | Small | High (rule) / numbers unmeasured |
| E2 | Blast shake and comfort settings | Small | Medium-high |
| E3 | All tracers in one draw | Small | Medium |
| E4 | Incoming-strike marker | Small | Medium |
| E5 | Alerts that show where | Small | Medium |
| E6 | Real tracer belts, shared palette | Small | High / medium look |
| E7 | Wrecks keep smoking | Small | Medium |
| E8 | Heavy-hit jolt | Small | Low-medium |
| E9 | Ammunition cook-off | One slice | Medium |
| E10 | Impact and battle sound | Small plus one slice | Medium |
| E11 | No death before the shell lands | Small or one slice | Low-medium |
| E12 | Fights glow at far zoom | One slice | Low-medium |
| T1 | AI smokes before it attacks | Small | Medium-high |
| T2 | Covered retreats | Small | Medium-high |
| T3 | Cover that faces the enemy | Small | High |
| T4 | No wasted fire on dying targets | Small | Medium |
| T5 | Soldiers keep their fire team | Small | Medium-high |
| T6 | One shared threat check | Small | Medium |
| T7 | Squads ripple into motion | Small | Medium |
| T8 | Lone vehicles target smartly | Check, then small or multi-slice | Low-medium |
| T9 | AI avoids fire, ice, floods | Small per hazard | Medium |
| W1 | Show storms and real night | Small to one slice | High |
| W2 | Winter that looks like winter | Small plus 6 tiles | High |
| W3 | Fire and flashes light the night | One slice | Medium-high |
| W4 | Wind and drifting smoke | Small | High |
| W5 | Fire in grass, wind, rain | One slice | Medium-high |
| W6 | Ice that cracks | One slice | Medium |
| W7 | Construction stages, lived-in bases | Two slices | Medium |
| W8 | Herds and birds | Small to one slice | Medium |
| W9 | Ambient map sound | Small to one slice | Medium-high |
| W10 | Wet ground and tracks | One slice per step (step 1 may be more) | Medium |
| W11 | Cold and shelter in winter (opt-in) | One slice | Low-medium |
| W12 | Trees sway | Small to one slice | Low-medium |
| W13 | Blow the dam | Multi-slice | Low-medium |
| C1 | Shift-queue orders with lines | One slice | High |
| C2 | Colour-blind team colours | Small | High |
| C3 | Build 5/20/100, repeat | Small | High |
| C4 | Hotkey pack | Small | High |
| C5 | Drag a line to spread units | One slice | Medium-high |
| C6 | Circle area orders | One slice | Medium-high |
| C7 | Slow speed, pause banner | Small | High |
| C8 | Formation symbols at far zoom | One slice | Medium |
| C9 | Range ring | Small to one slice | Medium |
| C10 | Arrive-together timing | One slice | Medium |
| C11 | Replay timeline | Multi-slice | Medium-low |

## Words used on the pages
- **Native:** the fast Rust part of the game (`native/rts_core`). Some movement, targeting and drawing run there.
- **Draw call:** one instruction to the graphics card. Our working rule is that many shapes cost one each in our renderer, so fewer is faster; M1 measures whether that holds.
- **Batch / batched:** many pictures sent in one draw call.
- **Replay check files (hash):** saved fingerprints that prove a replay plays out identically. Anything that changes match results means refreshing them.
- **Motion layer:** the display code that adds smooth turns, bobs, recoil and flinches. It switches off above 700 drawn units (in the working copy also at the army level-of-detail setting; see the last limit below).
- **Display only:** changes what you see, never what happens, so it cannot break replays.

## Honest limits of batch 2
- No cost or speed number is measured. Every cost is an estimate until M1 runs.
- **Above 700 drawn units the motion layer switches off.** Every motion idea here (I2-I5, V2, V4, V5, V7, E8) shows only in smaller fights until batch 1 A9 is built.
- **Much of the infantry depth exists only in Last Protocol:** magazines, crew drills, melee, overwatch symbols. I1, I5, I8 and I9 show it there first. Bringing it to skirmish is a separate, larger balance decision.
- **Tile scale:** the code says 4 m per tile in some places and 7 m in others. You need to pick one; until then, distances are tuned in tiles.
- Things that need a real game run before building: whether night shows correctly in skirmish, whether giving orders while paused works, and whether units die before their artillery shell lands (E11).
- No source was found on how Company of Heroes, Supreme Commander or World in Conflict budget their effects. E1 rests on Halo 3, a mobile strategy game, and our own code.
- Our radio voices use Windows' built-in speech voices. Whether those can ship in a commercial game is unchecked. Licence notes are readings, not legal advice.
- While this was reviewed, another session was editing `presentation/view/entity_layer.gd`. In that working copy the motion layer also switches off at the army level-of-detail setting, not only above 700 drawn units. Re-check the 700-unit wording once that edit lands; some line numbers in that file have moved.
- Dropped ideas (already built, wrong for our renderer, or only worth it later) are listed in `.plan/reels13/out/SYNTHESIS_part3.md` section 4 and `SYNTHESIS_part4.md` section 4.
