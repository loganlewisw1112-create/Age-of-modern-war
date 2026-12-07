# Water one-pagers: start here

These are 31 one-page ideas for realistic water in RTS: Age of Modern War. They come from five research tracks (wa1 to wa5) run by Sonnet 5.5 agents, plus their successors. Every idea says how it would work in our game, why, and gives pseudocode.

Pages marked **simulation** change what happens in a match, so they must be whole-number maths and deterministic. Pages marked **view-only** change only the picture, so floats and the GPU are fine there.

Nothing here is built yet, and no cost was measured. Each page says what is unchecked.

## How the pieces fit

One water state, owned by the simulation, drives everything:
- the rules (paths, speed, drowning);
- the picture (shaders, foam, splashes).

```
WA1 integer water layer ── WA3 riverbed ── WA2 pipe flow ── WA4 sleep + 5 Hz
        │                                     │
        │          ┌──────────────────────────┼──────────────────────────┐
        │          WA5 depth changes paths    WA6 dam break       WA29 rivers flow
        │          │
        │          WA7 soldiers ── WA8 vehicles ── WA9 boats ── WA30 ice ── WA31 fighting in water
        │
        └── WA14 water state texture (view) ── WA15-WA28 everything you see
```

## Simulation core (build first)

| Page | One line |
|---|---|
| WA1 | Depth and flow per cell, as integers in saved state, with one floor helper shared by GDScript and Rust. |
| WA2 | Pipe-model flow: momentum, friction, exact volume conservation, all rounding symmetric. |
| WA3 | Riverbed built from the map's existing height levels. |
| WA4 | Simulate only chunks where water moves, at 5 steps a second. |
| WA5 | Depth flips terrain codes with a margin, batched into one path update. |
| WA11 | Rust version of the step, checked bit for bit. |
| WA12 | Determinism and conservation tests, including the dam-break comparison. |
| WA13 | Lakes as one level (optional, only if WA4 is too slow). |

## What water does to the match

| Page | One line |
|---|---|
| WA6 | Dam and bridge breaches lower the ground; the reservoir really drains. |
| WA7 | Soldiers wade, slow, swim, get swept by depth x speed, and drown on a timer. |
| WA8 | Real fording depths per vehicle, snorkel kits, stalling, sliding, amphibious entry. |
| WA9 | Boats ride the current, landing craft beach at their draft, storms swamp low swimmers. |
| WA10 | Rain makes ground wet, puddles form, mud slows vehicles, rivers rise. |
| WA29 | Rivers get a source and a drain and a settled current before the match. |
| WA30 | Winter ice carries infantry but breaks under heavy vehicles. |
| WA31 | Wading soldiers aim worse and take a little more damage. |

## What you see

| Page | One line |
|---|---|
| WA14 | One small "water state" texture every water shader reads. |
| WA15 | Currents visibly run the right way at the right speed. |
| WA16 | Shoreline foam and lapping waves. |
| WA17 | The pixel-art water look: depth colour, stepped loop, palette cycling far away. |
| WA18 | Animate only chunks with water, with a quality switch. |
| WA19 | Spillway and breach as a falling sheet. |
| WA20 | Flood front, drifting debris and foam, wet line left behind. |
| WA21 | Rain rings and impact rings. |
| WA22 | Shell splash columns sized by shell and depth. |
| WA23 | Ship wakes at the real angle that linger and fade. |
| WA24 | Ships bob, more in a storm. |
| WA25 | Units sink into the water up to their real depth. |
| WA26 | Depth and current under the cursor, coloured for your selected units. |
| WA27 | Wet ground, puddles and water marks. |
| WA28 | Optional ripple field (recommended: skip for now). |

## Suggested order

1. **Foundation:** WA1 + WA3 + WA2 + WA4 + WA12, as one slice.
2. **Picture:** WA14 + WA17 + WA18. Today's water then looks better at once, even before it moves.
3. **Gameplay:** WA5 + WA7 + WA26, then WA8.
4. **Floods:** WA6 + WA20 + WA19.
5. **The rest,** in any order.

View-only pages that read only terrain codes (WA14 to WA18, WA23, WA24) can start before the simulation exists.

## Decisions only you can make

| # | Page | Question |
|---|---|---|
| 1 | WA3 | Is a tile 4 m or 7 m? It changes the bed step and every water speed. |
| 1b | WA3 | Accept the placeholder bed depths (1.5 m per height level; 0.3 / 0.4 / 1.2 / 3 m of water for shallow / ford / water / deep) for the first build? |
| 2 | WA2 | Accept the pipe model's fixed wave speed, or plan the depth-weighted form? Recommended: build the pipe model first, measure with WA6's test. |
| 3 | WA5 | 16 depth-band terrain codes (recommended) or 3 coarse codes? |
| 4 | WA6 | Should River Dam's dam be destructible, and by what? |
| 5 | WA6 | Should Last Protocol's scripted flood switch to real water? |
| 6 | WA6 | Instant breach or a few-second ramp? Recommended: ramp. |
| 7 | WA7 | Current strength that sweeps soldiers: 0.8 m²/s (recommended) or 1.2? |
| 8 | WA7 | How long a soldier stays afloat before drowning (20 s placeholder)? |
| 9 | WA8 | Which factions get fording kits, and how long kit-up takes? |
| 10 | WA8 | Can a stalled vehicle be recovered? |
| 11 | WA9 | Can storms sink swimming vehicles and small boats? Recommended: yes, with warning. |
| 12 | WA9 | Must landing craft beach at their real draft? If so, does that replace today's timed `beach_unload` or add to it? |
| 13 | WA10 | Does rain slow soldiers too, or vehicles only? |
| 14 | WA13 | Keep lumped lakes, or only if WA4 is too slow? |
| 15 | WA17 | Water art direction: flat pixel blues with crest lines, or softer painted? |
| 16 | WA28 | Ripple field at all? Recommended: skip for now. |
| 17 | WA30 | Can ice break? Recommended: yes, vehicles only, weak ice shown. |
| 18 | WA31 | Do engineers or marines ignore the wading penalty? |

**Answered on the owner's instruction** ("tick what you believe 100% that I WOULD choose"):
- **Ticked:** WA1, WA2, WA6 (all five judges said tick at 90 percent or more), plus their prerequisites WA3, WA4, WA5, WA7, WA12 and WA14.
- **Decisions:** tile 4 m; placeholder beds accepted; depth-weighted flow from the start; 16 depth bands; River Dam's dam destructible, with its reservoir impounded; Last Protocol switches to real water; ramped breach; swept at 0.8 m²/s; 20 s afloat.
- **Interim ice rule:** until WA30, water under unbroken ice is ignored.
- Answers on unticked ideas are marked provisional.
- Full answers and reasons are in `00_WATER_APPROVAL_CHECKLIST.md`. The remaining ideas are left for the owner to tick.

## Notes on the evidence

- **VERIFIED** means a researcher opened the page and it says so. **INFERRED** means the researcher's own reasoning. **UNVERIFIED** means it was seen only in a search snippet.
- Real-world numbers (fording depths, flood limits, landing depths) are for real people and vehicles. They are starting points, not game balance.
- Some figures carry warnings on their page:
  - the Army ford table's columns came out scrambled;
  - the pipe model's wave speed in WA2 (and so WA6's front speed) is the researcher's own derivation, not a source;
  - there is no source for shell splash size.
- Licence notes are readings, not legal advice. No third-party code is copied: every page is our own code.
