# window12: watched in a real game window

The "not watched in a real window" parts of the Still not done list (drawing at paused far zoom, the QRF VTOL
fast-rope drop, the Medevac Hook hoist). Nothing was fixed here; this lane only looked.

## How it was run

- The real game (`presentation/main.tscn`) in a real 1600 x 900 window, not headless, Godot 4.7.2, sim on the main
  thread (`--sim-thread=off`, so the driver can read the world between steps).
- Driver: `.plan/s12/tmp/window12/drive.gd`, one case per run (`--case=far|vtol|hook`, `--dir=` for the Hook).
  Each picture is the window's own viewport image, HUD included. The mouse pointer rests in the middle of the
  window, so the unit under it gets the hover brackets in some frames; that is the pointer, not a fault.
- Pictures and logs: `.plan/s12/tmp/window12/far/`, `vtol/`, `hook/` (the six picked frames per case are named
  `pick1..6_*.png`; `sheet_*.png` are crops of every frame side by side).

## 1. Paused match at far zoom

Default skirmish, paused on the first frame, zoomed out as far as the game allows (0.5; asking for 0.4 is clamped).
Shots at frame 40 and frame 300 (`far/far_f040.png`, `far/far_f300.png`); the two are pixel-identical.

What a player sees: the PAUSED banner, the headquarters drawn in full, the six starting units drawn as the blue
far-zoom unit markers, five rock and debris patches drawn on the grass inside the explored circle, and the road.
Nothing is missing and nothing pops in later. Entity layer at frame 300: 405 decor pieces, far detail level 2.

Verdict: the paused far-zoom fix holds in a real window.

## 2. QRF VTOL fast-rope drop

Default skirmish. A QRF VTOL hovering beside the player's base with four riflemen aboard, facing a three-quarter
view (facing 45 degrees), camera at zoom 1.6 following it. Order: unload here (`unload_all`). The drop ran from
tick 24 to tick 120 (96 ticks, 4.8 s); all four men got off. Frames every 8 ticks
(`vtol/sheet_all.png`); the six picked:

1. `pick1_t000`: order given. The VTOL hovers, rotors turning, cargo badge 4.
2. `pick2_t016`: both ropes are down to the ground, one each side of the cabin, clearly two lines in this facing.
3. `pick3_t032`: the craft has climbed to its higher drop hover; a man is sliding down each rope.
4. `pick4_t040`: the first man reaches the ground at the left rope foot; the badge drops to 3.
5. `pick5_t064`: the last man is on the rope; the first three are walking off to the sides.
6. `pick6_t096`: ropes stowed, the craft back at its normal hover, four men on the ground.

What looks wrong:

- In `pick4_t040` the first man to touch the ground is drawn as the blue stand-in figure (the far-zoom marker
  shape), not as a soldier, for at least one frame; in the next shot (8 ticks later) he is a soldier. The later
  three men are drawn as soldiers at once. This is the Still not done "stand-in icon" item (a unit put straight
  onto the map) seen in a real window. In this test no rifleman had been on screen before the drop; in a real
  match a rifleman picture is usually already loaded, so a player sees it less often.
- The VTOL was not selected in this run, so the known "ring and health bar stay at normal height" item was not
  looked at here.

## 3. Medevac Hook hoist

Last Protocol map (the only place it flies lifts), set up as in `tests/test_hooksim12.gd`: the hospital's fleet
helicopters taken off the fleet, one Medevac Hook beside the roof pad, one wounded soldier 30 tiles from the base
centre, booked with the hospital's medevac order. Camera at zoom 1.6 following the Hook. Two runs so the Hook
hovers in two facings:

- south run (`--dir=s`): facing 90 degrees (nose toward the lower left of the screen), hoist ticks 280 to 460;
- east run (`--dir=e`): facing 45 degrees (nose toward the bottom of the screen), hoist ticks 240 to 420.

Both hoists took exactly 180 ticks (9 s: lower 3 s, strap 2 s, up 3 s, stow 1 s), as the sim says. Frames every 10
ticks (`hook/hook_s_*.png`, `hook/hook_e_*.png`); six picked per facing (`pick_s1..6`, `pick_e1..6`: ticks 0, 40,
70, 110, 150, 180). Close-ups: `hook/zoom_s.png`, `hook/zoom_e.png`.

What a player sees, both facings: the Hook flies out and stops in a hover over the casualty, who is standing
there with his health bar. The litter goes down, the soldier is gone from the ground and the orange litter lies at
his spot while he is strapped in, then the litter rises under the cabin (seen clearly hanging under the hull in the
east run at tick 120) and disappears into the door. The Hook then flies back to the hospital roof pad.

What looks wrong:

- The map is at night. Over the dark ground the Hook is grey on grey; with the pale rotor disc over it the hull
  looks washed out, close to see-through. A player can find it, but it does not stand out like the VTOL does by day.
  (Not measured whether any sprite is drawn with alpha below 1; this is how it looks.)
- The cable cannot be seen in the south run at all, and only as a faint thin line in the east run while the litter
  hangs. The known "1 px line that almost disappears over dark ground" item is confirmed: on this night map it
  mostly does disappear.
- In both runs the casualty's spot was right beside the base wall, so the litter, lying at his feet, is drawn on
  top of the wall. That comes from where this test put him, but a player would see it whenever a casualty lies
  against a wall.
- The door, arm and litter near the cabin were not clearly readable in either facing at this zoom; the "hidden
  behind the hull in four facings" item could not be checked further from these shots.

## What is still not right (for the Still not done list)

- Stand-in figure for about one frame when a fast-roped man reaches the ground and no unit of his type has been
  drawn yet (real window, skirmish).
- Medevac Hook at night: hull washed out under the rotor disc; cable mostly invisible; litter drawn over a wall when
  the casualty lies against one.
- Not looked at here: the VTOL ring and health bar during the drop hover (VTOL was not selected), the VTOL in the
  two side-on facings (this run used the 45-degree facing), the door gun.

## Check lines

- No code, art or test changed, so no test was run (RESULT: none run; nothing to test).
- Options-off hashes after this lane (2026-12-10): `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`
  (logs `.plan/s12/tmp/window12/hash1.log`, `hash2.log`).
