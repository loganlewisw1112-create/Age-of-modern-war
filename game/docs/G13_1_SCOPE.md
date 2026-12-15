# G13.1 "Living Front": the 99 approved one-pager ideas, plus 9 water ideas

**Status:** APPROVED by the owner 2026-12-06 ("Approve G13.1"), with the 9 water items included. Nothing is built. Work starts after G13 closes.
- **Placement:** the owner placed this slice between G13 and G14 on 2026-12-06. It starts after G13 closes, on a branch cut from G13's close-out.
- **Name:** "Living Front" is a working name; the owner may rename it.
- **Base code:** this plan was written against `MAIN-g12-current` at `fc5d83c6`.

**Where the ideas come from:**
- Two research batches on 2026-12-06, starting from two reels (the Kimodo text-to-motion clip and the GOBILLIONS Voronoi wall break).
- One page per idea: 107 in all, in `.plan/reels13/onepagers/`, with a copy in the owner's Downloads folder under "Age of Modern War One-Pagers". Start with `00_START_HERE.md`.

**What the owner approved (2026-12-06):** 99 of the 107, ticked on the approval checklist (`https://claude.ai/artifact/N32ozknSaHr459Cos1bLyn`).
- M1, S3 and A3 were first left out, then added back on the owner's word ("Add all three"), because 16 approved ideas need them.
- **Not in this slice (8):** D4 falling-wall crush, D9 sappers, D11 tracked vs wheeled, D12 cave-ins, D13 big-structure collapse, A1 Kimodo motion, S4 cheaper sim for far idle units, S5 sleep/wake scheduling.
- **Owner note on W13:** "need to also add in real-world physics for the water". It is planned in slice 9 below.
- **Water (2026-12-06).** The W13 research step is done.
  - It produced 31 water one-pagers, WA1 to WA31. They are in `.plan/reels13/water_onepagers/`, with a copy in "Age of Modern War One-Pagers/Water".
  - On the owner's instruction ("tick what you believe 100% that I WOULD choose"), a five-judge panel ticked **9**: WA1, WA2, WA6, and their prerequisites WA3, WA4, WA5, WA7, WA12 and WA14.
  - The panel also answered the water decisions. See `00_WATER_APPROVAL_CHECKLIST.md`.
  - The other 22 water ideas wait for the owner's ticks.
  - WA10, WA23, WA25, WA27 and WA30 are reference reading for the approved W10, V6, V12 and W6. They add no scope.

**Goal:** the battle shows what the simulation already does: storms, night, real reloads, component damage, breaches, crew drills. Units move and react like real soldiers and machines. The player gets the order tools of a modern RTS. The game runs no slower than the G13 baseline, and replays stay identical with the native core on and off.

## Rules that apply to every item

1. **Measure before any speed claim.** M1 sets the baseline at slice start. Every item that may cost frame or tick time reports against it. "Faster" is a number, never an estimate.
2. **Recheck the code first.** Every file and line number on the one-pagers is from G12. G13 changes the code before this slice starts, so each item opens with a fresh read of the code it touches. A page claim that no longer holds is fixed on the page before work starts.
3. **Display-only items first.** Items that only change what is drawn or heard cannot change a match result. They need no new replay reference files. They are built first and can run in parallel.
4. **Simulation changes go in batches.** An item that changes outcomes changes every replay check file. Those items ship in grouped "replay refreshes", so the reference results are regenerated once per group, not once per item. Each refresh proves identical results with the native core on and off.
5. **The 700-unit motion limit.** Above 700 drawn units the motion layer switches off. In the current working copy it may also switch off at the army level-of-detail setting. A9 decides what stays animated in big battles. Every motion item states what it does above the limit.
6. **The native drawing copy.** The opt-in native drawing path (`native/rts_core/src/swarm_draw.rs`) must get each drawing change too, or must stay off. Native drawing changes are done together, once (slice 8, "native drawing bundle").
7. **Art is researched first.** New unit, pose, tile or animal art is drawn from web reference research of the real thing, with working mechanisms shown. The owner approves the contact sheets before full sheets are drawn. Reviews show only the current design, never old against new.
8. **Licences.** A licence reading on a page is a reading, not legal advice. The owner decides before any outside data or voice ships.
9. **Sizes.** "Small" is a few days of work inside one slice. "One slice" is one G12-style slice. A size is the page's own estimate, not a promise.

## Slices and build order

Ten slices. Slice 0 comes first. Slices 1 and 2 are display and speed work and can overlap. Slices 3 to 6 each end in one replay refresh. Slice 7 (art lanes) runs beside the others from the start, gated by the owner's sheet reviews. Slices 8 and 9 come last.

### Slice 0: ground truth (first, before anything else)

| ID | Build item | Size |
|---|---|---|
| M1 | **Speed baseline** on the G13 close-out build, on a quiet PC: tick time per system, frame time per layer, draw calls, memory, for the owner's chosen benchmark scenes. Becomes the standing test every later speed change must pass. Find or rewrite the missing `.plan/perfsim71/` scripts. | Small to one slice |
| S3-1 | **Two-PC replay check, stage 1.** Replay one recorded match on a second PC, and with the native core off, and compare every checkpoint. | Small |
| CHK-01 | **Code checks the pages asked for:** E11 (does a unit die before its shell visibly lands? needs a real run); T8 (can lone vehicles use the squad target weighting cheaply?); V6 (which ships have their own wake sheet); I7 (what the 67 sheets draw today, and whether the Counter-Nanite gap was deliberate); A3 (which path draws which soldiers, and the hard-coded cycle speeds); V10 (how maps use height); V3 (the frame-data export); C7 (do orders work while paused?); W1 (night in skirmish). | Small |
| CHK-02 | **Recheck every page anchor** against the G13 close-out (rule 2). Tile scale is settled at 4 m (decision 3); recheck that T3 and the water constants use it. | Small |

### Slice 1: show what the game already simulates (display only)

| ID | Build item | Size |
|---|---|---|
| W1 | Storm look (rain or snow, haze, countdown banner) and night that follows the game clock | Small to one slice |
| W2 | Winter map with snow tiles and frozen rivers as ice; darker off-road ground in mud season (6 new tiles, researched) | Small plus 6 tiles |
| C7 | 0.5x game speed and a "paused: you can still give orders" banner (off in online play, G18) | Small |
| C4 | Hotkey pack | Small |
| C2 | Colour-blind palettes, Friend/Foe mode, side mark on far-zoom icons | Small |
| E1 | Effect budget by importance: drop dust and haze first | Small |
| I1 | Last Protocol reload frames from the sim's real magazine state | Small |
| I3 | Recoil on each real shot | Small |
| I2-1 | Prone and standing pass through the crouch frame (step 1) | Small |
| I4 | Halted soldiers scan, and kneel after a long halt | Small |
| I9 | Melee lunge | Small |
| V1 | Wheels and tracks turn by distance in big battles | Small |
| E4 | Incoming-strike ring and countdown (after the owner sets its fog rule) | Small |
| E5 | Alerts that pulse on the minimap, and blast-effect radio calls (made tone until the voice terms are read) | Small |
| E2 | Blast shake with a comfort settings group | Small |
| A9 | Keep key animation on the units that matter above 700 drawn units, sized from M1 | Small |
| A5 | Foot dust on the frame the foot lands | Small |
| A2 | Motion importer, foot lock and side-by-side viewer (art tool) | Small |
| A7 | Soldier walk from measured human numbers (owner re-approves the walk) | Small |
| A3-1 | Per-frame display times, step 1 | Small |
| A10 | Vehicle weight cues | Small |
| R4 | Load art and warm shaders behind the loading screen | Small |

### Slice 2: draw calls and speed (measured against M1)

| ID | Build item | Size |
|---|---|---|
| R2 | Find and cut the worst draw-call offenders | One slice |
| R3 | Redraw a layer only when it changed | Small per layer |
| S2 | Install the exact speed-ups designed 2026-11-09 | One slice |
| S3-2 | Cheaper state hash for big battles | One slice |
| E3, then E6 | All tracers in one draw; then real tracer belts and one shared effect palette | Small each |
| R6 | Particles and debris as one instanced batch | One slice |
| R5 | Craters and scorch marks baked into the terrain | One slice |
| V2, then V7 | Vehicles drive round corners; then back up instead of spinning | Small each |
| V5 | Helicopter tilt and flare | Small |
| V6 | Ship wakes that trail and fade | Small |
| E8 | Heavy-hit jolt | Small |
| E7 | Wrecks keep smoking (after E1) | Small |
| V4 | Exhaust puff on pull-away (after A10 and E1) | Small |
| A11 | Turrets with 16 or 32 aim directions | Small to one slice |

### Slice 3: breaches and battlefield tactics (replay refresh 1)

| ID | Build item | Size |
|---|---|---|
| D3 | Rubble breach line: foot soldiers cross slowly with light cover; vehicles do not cross (D11 is not in this slice) | Small to medium, plus rubble art |
| D6 | Breach memory and breach-aware AI | Small |
| D5 | Cover from craters, rubble and wrecks | Small |
| D7 | Clearing rubble and salvage, with an exploit check | Small |
| D8 | Collapse warning for garrisoned buildings | Small |
| D1 | Wall shatter (view only; may run ahead in parallel) | About half a slice |
| D2 | Four damage states with researched broken-core art | One slice |
| D10 | Mouseholing (after D2 and D3) | About one slice |
| T6 | One shared "how dangerous is this spot" check, which never counts hidden enemies | Small |
| T2 | Covered retreats | Small |
| T3 | Cover that faces the enemy | Small |
| T1 | AI smokes before it attacks | Small |
| T5 | Stable fire teams | Small |
| T4 | Shared overkill list | Small |
| T8 | Lone vehicles use the squads' weighted target choice: the cheap route, if the CHK-01 code check says it works. If it needs the native combat port, it moves to slice 9 (decision 38) | Small, or multi-slice in slice 9 |
| T7 | Squads ripple into motion (last, because it shifts every replay) | Small |

### Slice 4: command and orders (replay refresh 2)

| ID | Build item | Size |
|---|---|---|
| C1 | Shift-queue orders with route lines (save format changes) | One slice |
| C3 | Build 5, 20 or 100, repeat, front-of-queue, rally to a unit | Small |
| C6 | Circle area orders: suppress, attack, repair | One slice |
| C5 | Drag a line to spread units along it | One slice |
| S7 | Path budget by work, which also covers C5's burst of path requests | One slice |
| C9 | Range ring for the selection | Small to one slice |
| C10 | Arrive-together timing for battle plans | One slice |
| C8 | One NATO-style symbol per formation at far zoom (needs C2's side mark) | One slice |
| E12 | Fights glow at far zoom, an experiment decided together with C8 | One slice |

### Slice 5: other simulation changes (replay refresh 3)

| ID | Build item | Size |
|---|---|---|
| I6 | Medics wait for the fire to drop | Small |
| E9 | Ammunition cook-off | One slice |
| V8 | Recovery vehicles tow | One slice |
| E11 | No death before the shell lands: A or B, as chosen after the CHK-01 run | Small to one slice |

### Slice 6: the living environment (replay refresh 4)

| ID | Build item | Size |
|---|---|---|
| W4 | Wind, and smoke that drifts and thins with it | Small |
| T9 | AI avoids fire, thin ice and floods (one hazard at a time, as each lands) | Small per hazard |
| W5 | Fire in grass, leaning with wind, dying in rain | One slice |
| W10 | Wet ground, then vehicle tracks (tracks after R5) | One slice per step; step 1 may be more |
| W6 | Ice that cracks under tanks and shells (after W2 and T9) | One slice |
| W11 | Cold and shelter in winter, opt-in | One slice |
| W12 | Trees and grass sway | Small to one slice |
| W9 | Ambient map sound | Small to one slice |
| E10 | Impact sound by surface, and a battle soundscape | Small plus one slice |

### Slice 7: art lanes (beside slices 1 to 6, each gated by owner sheet reviews)

| ID | Build item | Size |
|---|---|---|
| I7 | Wound and panic poses for the 67 sheets that lack them | One slice |
| I8 | Barrel swaps and anti-tank loaders (researched, sheets approved first) | One slice |
| V3 | Show why a tank stopped: cues, then overlay art | Small to one slice |
| I5 | Bounding overwatch in the bodies (after I2-1 and I7) | Small |
| W7 | Construction stages, then lived-in bases | Two slices |
| W8 | Herds and birds that scatter (researched animal art; see decision 26) | Small to one slice |
| W3 | Fire, muzzle flashes, flares and lamps light the night | One slice |
| A4 | Rebuild the ~23 remaining legged machines in 4 to 6 approved batches | Multi-slice |
| A6 | Walker gait polish, applied batch by batch with A4 | Small to one slice |
| A13 | Antennas and cables (drawn the cheap way, after R2) | One slice |

### Slice 8: native drawing bundle (one pass over the native drawing copy)

| ID | Build item | Size |
|---|---|---|
| A3-2 | Per-frame timing, step 2, in both drawing paths | One slice |
| A8 | Motion-capture soldier movement. Built from motion-capture clips only: A1 (Kimodo) is not approved, so no Kimodo clips | One slice |
| I2-2 | The dive to the ground, posed in our own pipeline (A1 is not approved) | One slice |
| (native) | Port the slice 1 to 7 drawing changes to the native copy, or record that it stays off | Folded into the above |

### Slice 9: deep and blue-sky work (last; each item needs its own design approval first)

| ID | Build item | Size |
|---|---|---|
| W13 | **Blow the dam, with real water physics** (owner note). The research step is done: the 31 water one-pagers. The design decisions are answered (decisions 3 and 41). It is built as the water items below. | See "Water" below |
| A12 | Lit sprites (after M1, R2 and W3's light sources) | Multi-slice |
| S6 | Cheaper unit data reads: stage 1 per system, stage 2 later | Multi-slice |
| S8 | Multi-core native core (needs M1, S3 and the owner lifting the "no threads inside a tick" rule) | Multi-slice |
| I10 | Surrender, Last Protocol first (after I1 and the native bundle) | One slice for the rule and frame, more for prisoners |
| I11 | Legs and torso drawn separately (after decisions on I7 and I8) | Multi-slice |
| V9 | Real turning and reversing in the sim (judge V2 and V7 first) | Multi-slice |
| V10 | Hull-down behind a crest | One slice |
| V11 | Turret swing time in the sim (after A11) | Multi-slice |
| V12 | Waterline at fords (needs a hull-bottom output from the art pipeline) | One slice |
| C11 | Replay timeline (after S3) | Multi-slice |

#### Water: W13 with real physics (one replay refresh at the end)

These are the ticked water one-pagers, in dependency order. Every sim item is integer and deterministic. The water layer is built before Env12's winter conversion.

| ID | Build item | Size |
|---|---|---|
| WA1 + WA3 + WA2 + WA4 + WA12 | **Foundation.**<br>- Integer water layer in saved state, with the bed built from height levels (4 m tiles, placeholder depths).<br>- Depth-weighted (local-inertial) flow with exact conservation, run on awake chunks at 5 Hz.<br>- Determinism, conservation and dam-break-versus-Ritter tests. | One slice |
| WA14 | **Water-state texture** that every water shader reads, so flooded cells never draw as grass (`terrain_layer.gd` falls back to the grass tile). It can start early, using terrain codes only. | One slice |
| WA5 | **Depth changes paths.** 16 depth-band codes, batched into one nav update, with the stranded-unit rule. Water under unbroken winter ice is ignored until WA30. | One slice |
| WA7 | **Soldiers in water.** They wade and slow, swim, are swept at 0.8 m²/s, and drown after 20 s. The nudge code lives in Movement. | One slice |
| WA6 | **Dam and bridge breaches.**<br>- River Dam: destructible dam segments that are valid breach targets, with the reservoir impounded one level above the river.<br>- Last Protocol: a real Kessel Dam breach.<br>- The breach ramps open over a few seconds.<br>- T9 adds retreat from rising water. | One slice |

## Size of the whole slice

This is far larger than any G12 slice.
- **Rough total:** about 80 one-slice units of work, water included (79.5; 75.5 to 83.5 depending on how multi-slice items turn out). Re-added by script from the item rows on 2026-12-15, counting "small" as a quarter slice, "small to one slice" as 0.625 and multi-slice items at 2 to 3 slices.
- **By slice:** slice 0 about 1.5, slice 1 about 6, slice 2 about 8, slice 3 about 6, slice 4 about 8, slice 5 about 3, slice 6 about 8.5, slice 7 about 10.5, slice 8 about 3, slice 9 about 25.5.
- **Water:** the 9 water items are about 5 of those slices. They replace W13's own count of 2 to 3.
- **Correction, 2026-12-15:** the earlier by-slice list added up to 88 while the total said 80 to 83. The items did not change; slices 7 and 9 had been rounded up.
- **Uncertainty:** W13 with real water physics is the largest single unknown.
- **What this is not:** an estimate of calendar time.

The owner's G12 pattern (a first slice, then later slices numbered under the same G) fits here: slice 0 and slice 1 can be approved and played first, like G12's "Tunnel Fleet".

## Done when

| Check | Required evidence |
|---|---|
| L-01 Baseline exists | M1's numbers for the benchmark scenes are written down for the G13 close-out build. Every speed item in this slice reports its before and after against them. |
| L-02 No slower | At the end, each benchmark scene's tick time and frame time are no worse than the M1 baseline. Any regression is named and approved by the owner. |
| L-03 Replays identical | Each replay refresh (slices 3 to 6, and any slice 9 sim item) regenerates the reference results once. The S3 two-PC check passes. Native core on and off give identical checkpoints. |
| L-04 Display items change nothing | A replay of a recorded match gives identical checkpoints before and after slices 1, 2, 7 and 8. |
| L-05 Each item proven | Each of the 99 items and the 9 water items has a test, a click test or a recorded owner look that shows it working. Each sim item shows a changed outcome where the page says it should. Each view item has a still or clip in `docs/g13_1/contact/`. |
| L-06 Big battles | In a scene above 700 drawn units, the A9 rule is visible: the units it names still animate, within the frame budget M1 set. |
| L-07 Art approved | Every new sheet (poses, crews, tiles, animals, walkers, construction stages, damage states) has an owner approval recorded before its full sheet was drawn. The design was researched from web references. |
| L-08 Saves | A G13 save loads and plays on. A save taken mid-flood, mid-tow and mid-queue resumes with an identical state hash. |
| L-09 Regression | A full regression run on the candidate commit, with any failure named. |
| L-10 Owner playtest | The owner plays one practice match per slice (`PLAY_G13_1_<n>.bat`). The result is recorded here before that slice closes. |

## Decisions the owner needs to make

These come from the "You decide" line of each page. The "Needed by" column says when each answer is needed.

| # | Item | Question | Needed by |
|---|---|---|---|
| 1 | M1 | Which scenes are the standing benchmark? Are 10k-unit scenes still worth timing (the 10k target was parked 2026-10-25)? | Slice 0 |
| 2 | S3 | Access to a second PC for the replay check | Slice 0 |
| 3 | all | Tile scale: 4 m or 7 m per tile (the code says both). **Answered: 4 m** (`GAME_FACTS.md`, `airfield.gd:590`; `formations7.gd` 7.0 is formation spacing only). Decided by the water panel on the owner's instruction. | Slice 0 |
| 4 | E5 | May new Windows-voice radio lines ship before the speech-voice terms are read? (A made tone until then.) | Slice 1 |
| 5 | W1 | Does the night override stay as a brightness floor, or go? | Slice 1 |
| 6 | W2 | Approve the 6 new winter tiles | Slice 1 |
| 7 | C2 | Colour-blind palettes before the match only, or switchable mid-match? | Slice 1 |
| 8 | C4 | What TAB does, and which keys hold camera bookmarks | Slice 1 |
| 9 | E4 | Fog rule for the strike ring: who sees it? | Slice 1 |
| 10 | E2 | Default shake level | Slice 1 |
| 11 | A7, A6, A8 | Re-approve the changed soldier and walker cycles | Slices 1, 7, 8 |
| 12 | A10 | May heavy vehicles dip deeper than "a pixel or less"? | Slice 1 |
| 13 | I1 | Separate question: should skirmish ever get real magazines? (Not in this slice unless approved.) | Any time |
| 14 | E6 | Tracer colour per faction, and sign-off on the shared palette | Slice 2 |
| 15 | E7 | How long a battlefield keeps smoking | Slice 2 |
| 16 | V2, V7 | Turn rate per chassis; is a guessed reverse good enough before V9? | Slice 2 |
| 17 | V5 | Are pitch frames worth adding to the aircraft sheets? | Slice 2 |
| 18 | D1, D2 | Do shards stay as rubble or fade, and at what effects level do they switch off? How many damage states? Does a breached wall let foot soldiers through before it dies? | Slice 3 |
| 19 | D3, D5 | Does rubble replace the wall's wreck? Should Last Protocol's wider wreck radius apply everywhere? | Slice 3 |
| 20 | D7, D8, D10 | Who can clear rubble, and the salvage rate; how long the collapse warning lasts; D10 after D2 and D3 (proposed) | Slice 3 |
| 21 | T7 | How long the player's own orders may be delayed (zero means only AI squads ripple) | Slice 3 |
| 22 | C3 | A count per queue slot, or a higher queue limit? | Slice 4 |
| 22a | C8, E12 | Should far zoom show a simplified picture at all (formation symbols, fight glow)? | Slice 4 |
| 22b | V8 | Is vehicle recovery worth its slice? (Approved on the checklist; confirm when slice 5 starts.) | Slice 5 |
| 23 | I6 | Should medics risk themselves, and how much suppression stops them? | Slice 5 |
| 24 | E9 | Cook-off in all modes or some; vented or catastrophic by faction | Slice 5 |
| 25 | E11 | Fix A (hold the death until impact) or B (damage lands with the shell), after the real run | Slice 5 |
| 26 | W8 | Build herds now, or fold them into the roadmap's ecology work (G12 migration, G17 ecology, G18 wildlife toggles)? | Slice 7 |
| 27 | W4 | Wind always on, or tied to the weather setting? | Slice 6 |
| 28 | W5 | How strong grass fire may be; does burnt grass change anything beyond its look? | Slice 6 |
| 29 | W6 | Does ice freeze again later? | Slice 6 |
| 30 | W10 | Should units also path around wet ground? | Slice 6 |
| 31 | W11 | Opt-in or always on; can the cold kill; should winter matches also get storms? | Slice 6 |
| 32 | E10 | Generate the sounds, or license recordings? | Slice 6 |
| 33 | I7 | Should Counter-Nanite suits and Machines cower or be dragged? Accept generated poses, or pay for real ones? | Slice 7 |
| 34 | I8, V3, W7 | Approve reference images and pose sheets; which damage states get art; how many construction stages, and whether base life shows in big battles | Slice 7 |
| 35 | I5 | Keep or hide the overwatch icons once the bodies show the tactic | Slice 7 |
| 36 | A4 | Approve each walker batch and its reference images | Slice 7 |
| 37 | I2-2 | The dive posed in our own pipeline (Kimodo is out with A1) | Slice 8 |
| 38 | T8 | If the cheap route fails, reopen the native combat port stopped on 2026-11-09? | Slice 9 |
| 39 | S6 | Fund a multi-agent wave for stage 2? | Slice 9 |
| 40 | S7, S8 | S7 pays off only if 10k battles return to scope; S8 needs the "no threads inside a tick" rule lifted | Slices 4, 9 |
| 41 | W13 | A destructible dam on River Dam, with real water physics: approve the design from the research step. **Answered** on the owner's instruction:<br>- Yes, the dam is destructible: by demolition charges and heavy artillery or bombs, never by small arms.<br>- The reservoir is impounded.<br>- The breach ramps open.<br>- Last Protocol switches to real water.<br>Details are in `00_WATER_APPROVAL_CHECKLIST.md`. | Slice 9 |
| 42 | A12, I10, I11, V9, V10, V11, C11 | Each needs its own yes at design time: the look change; surrender and prisoners at all; the soldier drawing rewrite; whether the fakes (V2, V7) are enough; how much terrain height should matter; a balance pass for turret time; whether replays matter enough now | Slice 9 |

## What the ideas left out change

- **D3** (rubble line) would have unlocked D4 and D11. Without D11, no vehicle crosses rubble. Heavy vehicles crossing slowly is not in scope.
- **V2** treats D11's tracked and wheeled setting as optional, so nothing is lost.
- **A2, A8, I2 step 2:** with A1 out, no Kimodo clips are used. A2 still imports motion-capture clips for A8.
- **S4 and S5** were the sim-side speed ideas for far idle units and timer systems. Speed work in this slice is drawing-side (R2 to R6), S2, S3, S6, S7 and S8.

[Development roadmap](ROADMAP.md) · [Approved one-pagers](../.plan/reels13/onepagers/00_START_HERE.md) · [G12 first slice, the model for this plan](G12_FIRST_SLICE_SCOPE.md)
