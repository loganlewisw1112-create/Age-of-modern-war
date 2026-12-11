# G13 air wing floors: what was checked and what is still limited

Written 2026-12-09, refreshed the same evening after the Seraph, Wyvern and deep stores fix rounds. Layout decisions: `AIR_WING_DESIGNS.md`, section "Air wing floors: layout decisions". Files: `contact/floors/`. Nothing here is committed.

## How each view was checked
Each building agent ran seven checks per view: renders without script errors; frames looked at; loop seam measured (pixels changed across the loop point against a normal step); nothing floating or passing through; scale (4 m tile, 18 px soldier); labels and legend; owner answers visible. The orchestrator looked at one sheet per delivery by eye and has not watched any loop file play.

## Owner sign-off
- All seven floors approved by the owner 2026-12-10 ("approved - all floors"): Wyvern, Gryphon, Furies, Basilisk, Seraph flight, hospital, deep stores. Gryphon and hospital were first approved 2026-12-09.
- The approval covers the art as sent, including the listed limits below. Owner accepted 7 stowed plus a clear door bay for the Wyvern hangar.

## Known limits
- **Seraph.** The module was set back by shrinking its near side; the tunnel runs straight north. The rooms script still holds two unused helper functions.
- **Gryphon.** The garage is set back north rather than north-east (frame limit). Lift pods deep in the shaft are not drawn.
- **Wyvern.** The rack row of the lower level sits just north of the hangar footprint rather than directly under it. In the lower-level view the hangar is a ghost outline whose lines cross one stacker on purpose. The main Wyvern view and the turnaround view were not re-rendered after the store went to 13 m (ten turnaround frames compared pixel-identical).
- **Wyvern full view.** From above, the lower rack cells are mostly hidden behind the weapons room and hangar floors: the weapons room floor window shows the upper decks of stackers 1 to 4, and only stack 8's lower cell shows, through the hangar floor cut. The lower-store view shows all 16. Lift and crane columns and stack 8's front posts are drawn as stubs and outlines in this view only. The production line stands still during the store-to-launch half. The lift head frame and the east crane runway beam still cross above the pick area.
- **Deep stores.** The loading station's west footing stays 2.6 m high (it carries the vent deck edge and the bus duct posts); the north footing is 0.7 m. The south half of the vent duct's floor trench lies under the hall's rock rim. A roof girder crosses over the loader shuttle.
- **Basilisk full view.** The ramp head hides hangar south-row bays 1 to 3 and about half of north-row bay 1; a close-up shows them with the head left out. The hangar's far corner is cut by the frame edge (empty floor only). Re-racking is shown with a new airframe, not the same returner. The weapons lift is labelled twice (6 and 29).
- **Furies lift room.** No roof blast hatch and an open-sided headframe (a full one hid the cart on the landing). The cart rides the lift and both Furies views share one 16 m shaft clock (owner yes, 2026-12-09); the cart is not drawn deeper than 3 m down the shaft, and on the way down it is mostly covered by the empty frame it carries. The main view's frames did not change (its lift door is shut while the platform moves). The recovery sleeve is cut to 3.6 m in the lift-room view. Deluge branches have no hangers.
- **Loop files.** The GIF writer reduces colours to one 255-colour palette, so loops are not pixel-exact copies of the frames.
- **Furies.** A rack slot does not visibly empty when a stacker picks from it. The final Harpy sheet was not opened by its agent.
- **Hospital.** The north wall hides the cart for about one frame each way.

## Tooling notes
- Run the driver with `--out=<folder>`; without it, output goes to `docs/g13/contact/floors` and a sheet build there fails for lack of frames.
- A parse error makes the driver hang until its timeout; run with `< /dev/null` to see the error. Not fixed.
- Loop files are built with a lossless changed-pixels writer (`.plan/g13/vtol/floors/tmp/fl-wyvern-9/gif_small.py`), about 1 to 3 MB each.
- **Seraph (2026-12-10, bunker stack).** The cradle tube moved 9 tiles east (x 20.5..28) behind a transfer bay; the three Seraph views render on a 2180 px wide canvas because this floor now pans (owner). Checked: launch frames 22-34 looked at one by one (rolls into the bay, bogies swivel, 36 m sideways onto the platform, platform up; return in reverse); the moved tube machinery is the approved drawing shifted, not redrawn. The rooms view's portal top and lock cylinders moved with it. Loop GIFs now use frame-difference compression (`optimize=True`): same frames, about 1.1-1.4 MB instead of 10-14 MB under Pillow 13.
