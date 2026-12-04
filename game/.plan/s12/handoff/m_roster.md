# m_roster handoff (call 127, stopped on budget.handoff_now)

## Latest check lines (regen 3, files=1061 EXIT=0; the assets on disk now)
- `MOTION12_CHECK group=g12_roster units=18 ok=17 fail=1 walker=5 wheeled=4 tracked=2 spin=6 armed=11`
  - `FAIL a_cg_sensor_drone: the spinning part shows on 1 of 8 facing rows`
- `ANIM12_CHECK group=g12_roster units=18 ok=18 skip=0 unarmed=7 fail=0`
- `HD12_CHECK group=g12_roster units=31 ok=31 skip=0 upscaled=0 fail=0`
- `ANIM12_CHECK_INF group=g12_roster units=13 ok=13 skip=0 fail=0`

## Soldier hashes
I hashed 65 soldier PNGs before any change and again after regen 3: none changed. The `.import` files were left out of the comparison.

## Done per unit (on disk from regen 3)
- Walkers: `motion12.gait` and `move12_tile` both come from `RV.gait12`, which also poses the legs. Each walker has `turnstep12_l` / `_r` with 4 frames each.
  - Heavy mech: 12 frames, lateral-sequence walk, duty 0.75.
  - Light mech: 8 frames, two-legged walk, duty 0.6.
  - Exo mule: 8 frames, lateral-sequence walk, duty 0.75.
  - Tracker dog: 8 frames, lateral-sequence walk, duty 0.7.
  - Spider killer: 8 frames, alternating tripod.
- Wheeled units have `motion12.roll` with sym 2; each wheel turns half a turn per cycle.
  - Ghost runner, suit cage truck and ward coach: 6 frames.
  - Net UGV: 8 frames.
- Tracked units turn their road-wheel hubs. APC: pitch 0.16 m. Seismic crawler: pitch 0.15 m. Both move 4 links per cycle.
- Spin layers with `spin12`, 8 phases, normal and @2x: medevac hook, watch rotor, qrf vtol, decoy flare, sensor drone and shade dart. The sensor drone layer fails the rows check.
- fire12: 4 frames for gun, mortar and bite, 5 for autocannon and MG. kick12 is set on all 11 armed units.
- Cap knife is jet only and has no spin layer.

## Left to do
- The code was changed after regen 3 and has not been regenerated. Both files pass `--check-only`. The changes:
  - The spin layer now renders the blades on their own, so no body pixels leak into it.
  - The sensor drone and dart fans now have light metal blades.
- Next step: run regen 4 (about 20 min), then the four checks. The sensor drone may still fail the rows check. Its fan is hidden by the duct from the front facings; if it still fails, move the fan aft or make it larger.
- After regen 4, look at the `_spin` strips.
- Then post `done`.
- Not done: the upper run of the tracks does not sag or ripple. The shared track drawing in `L.track` draws it flat.

## Stray files
- Scratch files in `.plan/s12/tmp/m_roster/`: `hash_before.txt`, `regen1-3.log`, `hm_crop.png`, `hm_fire.png`, `rn_crop.png`, `mule.png`.
- Strips in `.plan/s12/strips/m_roster/`.

## Docs
`docs/g12/anim12/m_roster.md` is written. It describes the code as it is now, including the spin fix that regen 3 does not have yet. It covers each unit's kinds, the gait, roll and track numbers, the recoil, and the sources.

The JSON version of this handoff is `.plan/s12/handoff/m_roster-1.json`.
