<<<FILE 00_START_HERE.md>>>
# Start here: 39 ideas from the two reels and the optimization research

Each idea has its own one-page file in this folder. Approve, reject or change any of them; approved ones go into the next G slice plan.

## What the two reels are
- **Reel 1** shows a free Houdini plug-in wrapping NVIDIA's **Kimodo**, an AI model that turns a typed sentence into a human motion clip on your own graphics card. We would not need Houdini. It does humans only: no mechs, vehicles or weapons. See A1.
- **Reel 2** is Team Telor explaining wall destruction in their game **GOBILLIONS**: the wall breaks into irregular stone pieces (small where hit, bigger around), falls into a rubble line, and the horde pours through the gap. See D1 and D3.

## Suggested order
1. **M1 Measure first.** Nothing about speed is known for G8-G12. Every speed idea waits on this.
2. **Breach gameplay core, together:** D3 rubble line, D6 breach memory, D5 cover, D4 crush. All small, all on one hook.
3. **Breach look, alongside:** D1 wall shatter with D2's broken-core art. View only, so it can run in parallel.
4. **Cheap animation wins:** A2 importer, A7 soldier walk, A5 foot dust, A3 step 1, A10 weight cues, then A9.
5. **Your Kimodo trial** (A1) can run any time; A1 is built only if the trial looks good.
6. **A4 legged rebuild** in batches with A6, and A11 turrets.
7. **Speed work the measurement supports:** S2, S3 stage 1, R2, R3, R4.
8. **Follow-ons:** D7, D8, D9, D11, A8, R5, R6, A13, D10, S4-S7.
9. **Blue-sky last:** D12, D13, A12, S8.

## The ideas
| Id | Idea | Size | Confidence |
|---|---|---|---|
| M1 | Measure first: fresh speed baseline | Small | High |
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
| A4 | Rebuild ~19 legged machines | Multi-slice | High |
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

## Honest limits of this research
- No speed gain in any page is measured. Every number is from a dated file in the repo or is marked as an estimate.
- The reels were read from frames and on-screen captions; the audio could not be transcribed.
- Licence notes are readings, not legal advice.
- Still open: Kimodo's quality on combat motion (your trial), Adobe's Mixamo terms at the source, the BONES-SEED and HY-Motion licences, GOBILLIONS' engine and breach rule.
- Ideas the research dropped (already built, wrong for our renderer, or unlicensed) are listed in `.plan/reels13/out/SYNTHESIS_part1.md` section 5 and `SYNTHESIS_part2.md` section 6.
