# S3 life-support floors: art review 2 (s3-ad2, 2026-12-22)

| Module | Verdict | In one line |
|---|---|---|
| Water plant | **FIX (small)** | The floor itself is at the bar. Held by the shared lift sign and one worker loop. |
| Medicine floor | **FIX (small)** | Now the strongest of the three, and clearly medicine. Held only by the shared lift sign and wrong text in `IMPORT.md`. |
| Hydroponics bay | **FIX (medium)** | Much better, but the racks are still flat and three of its five worker loops do not hold up. |

No module is "ART DIRECTOR PASS - OWNER REVIEW PENDING" yet. After the musts below, water and medicine need only a look at
the new pictures, not a third full review. Hydroponics needs its racks and loops looked at again.
Coordinates are pixels in the named picture at full size. Frame numbers count 8 a second from 0.

## Must fix

**S1. All three: take the sign off the lift deck.** See the ruling below. It is the first thing anyone sees on every floor.
**S2. All three: the green aisle lights are painted over things that stand in front of them.** Medicine: on the granulator
tower (`machines.png`, granulator panel, about (965,690) and (1020,715)). Hydroponics: along the dark back of the tomato rack
(`floor.png` 890-1130, 560-690). S1's ruling removes them when running; where they stay, draw them behind objects.

**W1. Water, membrane technician: the element changes size in the hands.** `cycle_membrane_tech.gif`: a long white tube at
frame 25 is a short stub at 26, long again on the trolley at 35, a stub at 48, long at 58. Carry it at one length throughout.

**M1. Medicine: `life/IMPORT.md` describes the old floor.** Its hand-written medicine tables contradict the generated block
and the pictures. Replace them with a pointer to `medicine/IMPORT.md`. Details under "Write-ups".

**H1. Hydroponics, racks (review 1 item 6, still open in part).** They fill most of the floor.
- The young row (`floor.png` label 2) is still small dots on white boards, the exact fault named last time.
- Rows 1, 3 and 6 now have varied, overhanging leaves, but every shelf has a pale board right behind the plants, so the
  rack reads as a flat wall. `hy_vf.jpg` shows deep shelves, a gap over the plants and bright lamp bars under the shelf above.
- Darken the space behind each tier, draw a lamp bar with thickness, and give the young row small but recognisable plants.
- The plug row (label 5) repeats one plug at one spacing along its whole length. Break it up.

**H2. Harvester: the crate changes size.** `cycle_harvester.gif`: about 6 px wide in the hands at frame 8, about 27 px on the
floor at 9 (beside an 18 px person), small again at 78, large on the hoist at 118. Use one crate size a person can carry.
The hands also never reach the plants or the crate while it fills (frames 9-76).

**H3. Packer: nothing is packed.** `cycle_packer.gif`: stands with hands at the sides at the sink (0-21), a small full crate
appears in the hands at 22, disappears at 38, and the crate on the table never changes. Show heads lifted out of the water,
set in the crate, and the crate filling.

**H4. Scissor lift: the deck floats and does not reach the top.** `cycle_grower.gif`, frames 30-110: the crossed arms lie flat on
the yellow base and do not reach the deck. The caption says "checks the top tier", but the grower's head is about two tiers
below it. Draw standing scissor arms joined to base and deck, and raise it to the top tier.

## Ruling on the signs
**The deck sign reads as a menu icon laid over the bunker, not as part of it.** The deck is a black diamond with symbols
facing the screen, not lying on the floor. It covers the front lift mast, leaving a stump, and its tip lies over raw tank 1 on the
water floor (`floor.png` (892,510) and (995,453)). The approved Storage and Workshop floors show plain steel deck and all
four masts (`scale_compare.png`). Vehicles use the lift, so they would drive over it or hide it. I agree with ORCH on the
running state and go further: no sign on the deck in any state. The mast board alone reads clearly at half size in `states.png`.

| State | Lift deck | Mast board | Aisle lights | What else carries the state |
|---|---|---|---|---|
| Working | plain steel | none | none | light pools, green stack lamps, moving machines (already there) |
| Idle, store full | plain steel | cyan bars | none | dimmed hall, lit full store |
| No input | plain steel | amber struck ring | amber | empty store ringed, warning triangle, crew |
| No crew | plain steel | pale figure | none | figure and ring at each post |
| No power | plain steel | red bolt (battery lit) | none | dark hall, red emergency lamps |
| Damaged | plain steel | red cross | red | fire, smoke, crew |
| Building 1-3 | plain steel | none | none | as drawn |

Give the board a casing with visible thickness and a cable, so it looks fixed to the mast. The rings, figures and pointers
at posts and stores may stay: they mark a place and are only used when the floor has stopped.

## Fix at import (does not hold the sheets)
- **Water:** the pump fitter is completely hidden behind pipes and the pump at frames 51, 63 and 117, and partly for much of the
  walk; route in front. The chemist crouches on open floor with no tap drawn. The control operator's radio call and pointing cannot be made
  out. The pipe into the clean tank slants down its side; use a vertical drop.
- **Medicine:** white workers are findable by their red caps but still small against white machines, the compounder most of
  all. In Idle, the cyan bars float in the air over the pallets (`states.png` (1435,425)); put them on a post. In No input, the triangle covers the
  bare rack it points at ((1435,765)). The granulator's supply bin stays full while the bowl fills.
- **Hydroponics:** the harvester stands at the very edge of the hoist plate with a hard black shadow (frames 99-130). The nutrient technician walks through the
  tank outlet pipes (frames 18, 50-56, 100). The food stack shows as four flat green tiles; stack crates higher. The air handler roof is still
  two large plain surfaces.
- **All:** workers turn on the spot in one frame.

## Nice to have
- Water, Damaged: puddles, fire and a fallen pipe now show; a visible jet at the burst would finish it.
- Hydroponics: the front left quarter is bare floor. Label squares still cover pieces (water 14, medicine 7 and 18, hydroponics 10).

## Review 1 checklist
| Item | Result | Where |
|---|---|---|
| A1 states look different | FIXED | all three `states.png`: every state separable at half size |
| A2 workers easy to find | water, hydroponics FIXED; medicine PART | yellow tops, white with orange caps; red caps |
| A2 nine workers | overruled | ruling `s3.life_crew`: 5/6/5 are drawn |
| A3 empty-post figure | FIXED | medicine `states.png` (570,2250): head, body and legs |
| A4 walking speed | FIXED | tables give 1.4 m/s at most; frame counts of the pump fitter's walk agree |
| A5 pops at the loop point | FIXED | granulator docks and comes out empty; press operator lifts and climbs |
| A6 cut-off cycle sheets | FIXED | all 16 rows complete, 8 frames each |
| Water 1 feed pumps joined | FIXED | `floor.png` (1050,575), (1085,555) |
| Water 2 loose ends | FIXED | both distribution pumps piped; teal line runs from rack to high-pressure pumps |
| Water 3 ultrafiltration rack | FIXED | square frame, dark headers at both ends |
| Water 4 heavier pipework | FIXED | flanges, red valves, collectors, cross-braces |
| Water 5 full and empty signs | FIXED | clean tank panel in Idle, both raw tanks in No input |
| Medicine 1 cleanroom | FIXED | smooth blue-green floor, glass with reflections and top rail on all sides |
| Medicine 2 reads as medicine | FIXED | crosses, blister mural, vials, tablet tub, marked cartons |
| Medicine 3 empty floor | FIXED | suite and north side are full |
| Medicine 4 vial and blister lines | FIXED | tall bodies, reel, hopper, hot tunnel, glass cover |
| Medicine 5 tablet press | FIXED | housing, two fed hoppers, open tub, real steps |
| Medicine 6 fermenters, freeze dryer | FIXED | hoses, valves, large domed door, pumps in frame |
| Hydro 1 pipes off the lane | FIXED | cross overhead on posts |
| Hydro 2 air handler | PART | doors, portholes, grilles, coil pipes and five references; roof plain |
| Hydro 3 no-water warning | FIXED | `states.png` No input: sign, panel and crew in view |
| Hydro 4 all rows wilt | FIXED | all six rows, same panel |
| Hydro 5 nutrient station joined | FIXED | three dose pumps, circulation pump, vertical drop |
| Hydro 6 rack faces | PART | see H1 |

## The loops the artists asked about
- **Granulator operator:** not a jump. Frames 141, 142, 143, 0 move the bowl and operator by about the same 1-2 px a step; the
  larger pixel count is the last stride closing to a stand. No action.
- **Membrane technician slide:** I could not see it at 4x; I did not measure it. The size change (W1) is what the eye catches.
- **Harvester on the hoist plate:** at its edge, small. The crate size (H2) matters more.
- **Farm packer's crate never fills:** confirmed, H3.
- Best loops: medicine packer, press operator and granulator operator. Carried things keep their size and feet, hands and machine agree.

## What the owner would notice first
| Floor | Good | Bad |
|---|---|---|
| Water | big white tank, blue filters and colour-coded pipes with moving water: a water works at a glance | the green arrows |
| Medicine | dense, detailed glass suite; crosses, pills and vials say what it is with no label | the green arrows |
| Hydroponics | long planted rows under pink light: an indoor farm at a glance | the green arrows, then racks that look like flat speckled walls |

Beside Storage and Workshop: water and medicine hold their own in detail, medicine is denser than either. Hydroponics
matches their scale and style, but its racks are flatter than Storage's.

## Write-ups against the pictures
- **Water:** matches, except the tap, the radio call and the pointing, which cannot be seen. The sign section must follow the ruling.
- **Hydroponics:** "lift heads, pack" and the top-tier check are not what the loops show (H3, H4). Sign section as above.
- **Medicine `WRITEUP.md`:** matches. The freeze dryer door swinging open is claimed but is shut in every picture I opened.
- **Medicine `IMPORT.md`:** worker table and steps agree with the loops.
- **`life/IMPORT.md`, medicine tables:** wrong. Gate 1 at x 6-8 (generated block: 5-7); a second north gate with cold shelves
  that is not drawn; an old carton count (12, 18, 3); a batch desk; finished goods at (19, 11.7). The generated block's list of medicine worker posts is empty.
  Its state-sign lines must follow the ruling.

## Not checked
- GIFs were judged from extracted frames, not playing: 13 loops at every third frame, the three 9 s loops at every frame, plus close-ups of
  9 loops. The exact last-to-first step was viewed only for the granulator; for the rest I relied on pixel counts, where no other loop point stands out.
- Foot sliding was not measured. Walking speeds come from the artists' tables apart from the one cross-check.
- No Godot, so nothing was re-rendered and positions were not checked against the scripts. Game numbers were not checked against the sim.
- Reference photos opened: `hy_vf.jpg` and one air handler photo. The others were taken from review 1 and the reference lists.
- States were seen as stills at half size; blinking and running lights were not seen moving.
