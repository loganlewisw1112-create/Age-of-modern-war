# Water approval checklist

There are 31 water ideas. To approve one, change `[ ]` to `[x]`. Leave the box empty to reject it, and write a note after any line you want changed. Only ticked ideas go into G13.1.

Each line shows:
- **sim** if the idea changes what happens in a match, or **view** if it only changes the picture;
- its size;
- how sure the research is.

Full pages are in this folder. Start with `00_WATER_START_HERE.md`.

## How this checklist was filled in

You said: "you decide all necessary decisions - make them how i would make them no error -- tick what you believe 100% that I WOULD choose".

**The panel.**
- Five independent judges each read your own words, your track record (99 of 107 approved, 8 rejected), your standing preferences, the code, and a skeptic's case.
- An adjudicator settled the decisions, and an error critic checked every claim against the code.
- I then rechecked the critic's code claims myself.

**What got ticked.**
- An idea was ticked only when all five judges said "tick" with at least 90 percent confidence. Only **WA1, WA2 and WA6** met that bar.
- Six more were ticked because those three cannot work without them. This is the same rule as your "Add all three" for M1, S3 and A3: **WA3, WA4, WA5, WA7, WA12, WA14**.
- Every other idea except WA13 and WA28 also got five "tick" votes, at 60 to 92 percent. They missed the 100 percent bar, so they are left for you. Tick any of them and they go in.
- **Already approved items.** WA23, WA25, WA30, WA10 and WA27 overlap ideas you already approved: V6, V12, W6 and W10. Those approved items stay in G13.1 as they were. Their WA pages become reference reading for building them, with no extra scope.

## Simulation core

- [x] **WA1** Water as an integer layer the simulation owns _(sim; one slice; confidence: high)_
- [x] **WA2** Water flows downhill with momentum and is never created or lost _(sim; one slice; confidence: high for correctness)_. Built in the depth-weighted form (decision 3).
- [x] **WA3** Riverbed built from the map's existing height levels _(sim; small; confidence: medium)_. Ticked because WA2 and WA6 need it.
- [x] **WA4** Only simulate moving water, five steps a second _(sim; small; confidence: high)_. Ticked because WA2 and WA6 need it. It is not the rejected S5: it is how a new system is defined, it keeps exact saved state, and it changes no existing results.
- [x] **WA5** Rising and falling water changes paths, batched _(sim; one slice; confidence: high)_. Ticked because WA7 needs it, and so does the W13 flood cutting crossings.
- [ ] **WA11** Rust version of the water step, checked bit for bit _(sim; one slice; confidence: medium-high)_
- [x] **WA12** Tests that prove water is deterministic and conserved _(sim; small; confidence: high)_. Ticked because WA2's size and WA6's dam-break check both live here.
- [ ] **WA13** Still lakes stored as one level (only if WA4 is too slow) _(sim; one slice; confidence: low-medium)_

## What water does to the match

- [x] **WA6** Dam and bridge breaches: the reservoir really drains _(sim; one slice; confidence: high for the method)_. This is your approved W13 with the real water physics you asked for.
- [x] **WA7** Soldiers wade, slow, swim, get swept, drown on a timer _(sim; one slice; confidence: high for the mechanism)_. Ticked because WA6 needs it: the real flood kills by drowning and sweeping instead of the old rectangle.
- [ ] **WA8** Real fording depths, snorkel kits, stalling, sliding, amphibious entry _(sim; one to two slices; confidence: high for the depths)_
- [ ] **WA9** Boats ride the current, landing craft beach, storms swamp low swimmers _(sim; one slice; confidence: high for current and beaching)_
- [ ] **WA10** Rain: wet ground, puddles, mud slows vehicles, rivers rise _(sim; one slice; confidence: medium-high)_. Reference reading for your approved W10.
- [ ] **WA29** Rivers that flow: source, drain, settled before the match _(sim; small; confidence: high)_
- [ ] **WA30** Winter ice that breaks under heavy vehicles _(sim; small; confidence: medium-high)_. Reference reading for your approved W6.
- [ ] **WA31** Fighting while wading: worse aim, a little more damage _(sim; small; confidence: high)_

## What you see

- [x] **WA14** One small water-state texture every water shader reads _(view; one slice; confidence: high)_. Ticked because without it, flooded cells draw as grass: `terrain_layer.gd` falls back to the grass tile for any code it has no tile for. That would break your "visuals that show the same state".
- [ ] **WA15** Currents visibly run the right way at the right speed _(view; small; confidence: high)_
- [ ] **WA16** Shoreline foam and lapping waves _(view; small; confidence: high)_
- [ ] **WA17** The pixel-art water look _(view; small; confidence: high)_
- [ ] **WA18** Animate only chunks with water, with a quality switch _(view; small; confidence: high)_
- [ ] **WA19** Spillway and breach as a falling sheet of water _(view; small; confidence: medium-high)_
- [ ] **WA20** Flood front, drifting debris and foam, wet line _(view; one slice; confidence: medium)_
- [ ] **WA21** Rain rings and impact rings _(view; small; confidence: high)_
- [ ] **WA22** Shell splash columns sized by shell and depth _(view; small, plus art; confidence: high)_
- [ ] **WA23** Ship wakes at the real angle that linger _(view; small; confidence: high)_. Reference reading for your approved V6.
- [ ] **WA24** Ships bob, more in a storm _(view; small; confidence: high)_
- [ ] **WA25** Units sink into the water to their real depth _(view; small; confidence: medium-high)_. Reference reading for your approved V12.
- [ ] **WA26** Depth and current under the cursor for your selected units _(view; small; confidence: high)_
- [ ] **WA27** Wet ground, puddles and water marks _(view; small; confidence: high)_. Reference reading for your approved W10.
- [ ] **WA28** Optional ripple field (recommended: skip for now) _(view; small; confidence: medium)_

## Your decisions

Answers marked **(provisional)** are for ideas that are not ticked. They apply only if you tick that idea later.

1. Is a tile 4 m or 7 m? (WA3) → **4 m.**
   - `GAME_FACTS.md`: 64x32 px is 4 m, and a soldier is 1.8 m = 18 px. `airfield.gd:590` also says 4 m.
   - `formations7.gd:21 TILE_M 7.0` is only a formation-spacing constant.
   - WA2 uses the 4 m constants (G_DT_DX_Q16 = 32145).
2. Accept the placeholder bed depths for the first build? (WA3) → **Yes, as placeholders, tuned in playtest.**
   - 1.5 m per height level.
   - Water depths: shallow 0.3 m, ford 0.4 m, water 1.2 m, deep 3 m.
3. Pipe model first and measure, or plan the depth-weighted form? Recommended: pipe first. (WA2) → **Depth-weighted (local-inertial, LISFLOOD-FP: Bates 2010, de Almeida 2012) from the start.**
   - It keeps WA2's three-pass limiter and exact conservation, and costs a small integer depth table per edge.
   - The plain pipe model's waves run at about 6.3 m/s at any depth. In a 0.3 m sheet the real speed is about 1.7 m/s, so thin floods would spread about 3.7 times too fast. You asked for real-world physics and no error.
   - WA12's dam-break-versus-Ritter test is the acceptance check: fronts at 40 to 100 percent of Ritter, and no thin-sheet overspeed.
4. 16 depth-band terrain codes (recommended) or 3 coarse codes? (WA5) → **16 depth-band codes** (for example 64-79).
   - Band edges sit at the real limits (0.15, 0.3, 0.5, 0.75, 0.85, 1.0, 1.1, 1.2, 1.5, 2.4, 3, 4, 5 m). The first build uses placeholder bands that WA7 tunes.
   - No Rust change is needed: nav keeps a 256-entry terrain table per move class (`nav.rs:196`).
5. Should River Dam's dam be destructible, and by what? (WA6) → **Yes.**
   - The "not destructible" causeway (`river_dam.gd:4-5`) becomes dam-segment entities with hit points. They are added as valid targets of the engineering breach order, which today targets only enemy buildings, walls and bridges (`engineering.gd:14-15`).
   - They break to demolition charges (satchel sappers, breacher crawlers) and to enough heavy artillery or air-bomb damage, never to small arms. The breach is queued and ramped per WA6.
   - **The reservoir must also be impounded.** Today the whole valley is level 0 on both sides of the dam (`river_dam.gd:122-130`), so a breach would release nothing. The dam crest is raised and the upstream reservoir starts above the downstream river (placeholder: one level, 1.5 m; WA6's test uses 3 m).
6. Should Last Protocol's scripted flood switch to real water? (WA6) → **Yes.**
   - The blow becomes a real WA6 breach of Kessel Dam, with the reservoir impounded above the flood valley. Today both are level 0 (`sim/maps/last_protocol.gd:189, 1120-1130`).
   - The water floods the valley the old DAM_FLOOD rectangle covered. Keep the LpDamBlown event and the convoy-route closure.
   - Units die by the water, not by an instant kill:
     - foot units by WA7 drowning and sweeping;
     - vehicles by WA5's stranded-unit rule (nudge to the nearest free cell, or "drowned");
     - hover and air units are unaffected.
   - Refresh the Last Protocol replays.
7. Instant breach or a few-second ramp? Recommended: ramp. (WA6) → **A ramp of a few seconds** (a data value).
8. Current that sweeps soldiers: 0.8 m²/s (recommended) or 1.2? (WA7) → **0.8 m²/s**, the WRL 2014 working limit for trained, equipped people. Soldiers carry combat loads.
9. How long can a soldier stay afloat before drowning (20 s placeholder)? (WA7) → **20 s** (100 water steps), tuned in playtest.
10. Which factions get fording kits, and how long does kit-up take? (WA8) → **(provisional)**
    - Kits: Modern Military Power and Industrial Power tanks and heavy armour.
    - No kits: Autonomous Network (it has its own Amphibious Crawler) and Shadow Coalition.
    - Kit-up takes 30 s, with no firing and crawl speed while the kit is fitted.
11. Can a stalled vehicle be recovered? (WA8) → **(provisional)** Yes: by a recovery vehicle (your approved V8 towing, `vehicle_wear9.request_recovery`) or by engineers.
12. Can storms sink swimming vehicles and small boats? Recommended: yes, with warning. (WA9) → **(provisional)** Yes, always with a visible "taking water" warning first. WA24 must be approved together with it.
13. Must landing craft beach at their real draft, and does that replace or add to today's `beach_unload`? (WA9) → **(provisional)** Yes, at their real draft, and it **adds to** `beach_unload`. The staged unload timing stays (`mobility.gd:20-22, 391`; a_marines beach_unload_mult 2.0).
14. Does rain slow soldiers too, or vehicles only? (WA10) → **(provisional)** Both, with soldiers slowed less than vehicles.
15. Keep lumped lakes, or only if WA4 is too slow? (WA13) → **Only if WA4 is measured too slow** (M1).
16. Water art: flat pixel blues with crest lines, or softer painted? (WA17) → **(provisional)** The softer painted look, to match the hi-def unit sheets drawn from 3D models. Two of five judges preferred flat blues.
17. Ripple field at all? Recommended: skip for now. (WA28) → **Skip for now**; revisit after WA21's rings.
18. Can ice break? Recommended: yes, vehicles only, weak ice shown. (WA30) → **(provisional) Yes.**
    - Vehicles over a cell's weight limit break it, and heavy shell hits can crack it, as in your approved W6. Infantry never break it. Weak ice is shown.
    - **Rule that applies now:** water is built before winter turns rivers into fords (`env12.gd:65-73`). Until WA30 is built, your approved W6 owns ice.
      - WA5 and WA7 ignore water under unbroken ice, so frozen rivers still carry infantry.
      - When ice breaks, the cell joins WA5's path update, and foot units on it enter WA7's swim state.
19. Do engineers or marines ignore the wading penalty? (WA31) → **(provisional)** Marines only (`a_marines`, already `wade_ok: true` in `content/g6/defs_units_g6.json`). Engineers and all other units take it.
