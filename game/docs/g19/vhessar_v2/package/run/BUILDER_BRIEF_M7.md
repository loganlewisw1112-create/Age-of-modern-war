# G18 Vhessar v2, M7: machine redesign 3 (builder addendum)

Read `/home/claude/vh18/v2/BUILDER_BRIEF.md` first. Its paths, export commands, sheet contract, gotchas, rules and
board protocol all apply. This addendum replaces that brief's machine design rules: its checklist item 4 and the
Lancer-style vocabulary.

## What changed
On 2026-12-10 the owner rejected the slithering serpent machines and asked for a complete rethink of the 4 Vhessar
AI machines: Lancer, Throne Sled, Sentinel Obelisk and Strider. Read the "Machine redesign 3 interview" (MQ1-MQ9 plus
ORCH defaults) in `/home/claude/loganlewisw1112-create/age-of-modern-war/game/docs/g18/vhessar_v2/SPEC_v2.md`.
Every design line must trace to an MQ answer or be labelled "ORCH default".

**The design, in one line:** hovering AI constructs. A crystal-lattice brain (cold geometric crystal, venom-green light)
sits at the centre. Separated, dark black-green scale-plate shards with bronze edges float around it with green light
and field arcs in the gaps. Military hardware is mounted on the plates: ion turrets, missile tubes, flak pods. The
plates carry Vhessar marks: the coiled-serpent sigil (a snake coiled around a crystal lattice) and etched rune glyphs.

## Hard rules (the reviewer checks every one)
1. **Hover.** No part touches the ground. Keep a visible gap of 1-2 m plus a ground shadow or glow disc under the unit. No legs, wheels, tracks or feet, and nothing that reads as legs at 1x.
2. **Lattice.** The mind is a multi-faceted crystal lattice (many facets, several nodes, green), clearly visible from every facing, partly framed by the plates. Never one round glowing eye, never orange or red, and never a single lens or sensor that reads as the Machine faction's eye.
3. **Plates.** 5-10 large, readable plates per unit (more on the Lancer), built with `H.shard_n` (faceted, sharp). There must be visible gaps between plates, with field arcs or light in the gaps. Plates must not be tiny confetti: at 1x each main plate must still read. No boxy hull and no single box body.
4. **Weapons.** They are real military hardware on the plates: barrels, tube clusters with missile caps, turret rings, ion coils. They must read as weapons at @2x. Every attack pose shows a wind-up: plates lock into position and the lattice flares, then fire.
5. **Faction marks.** At least one coiled-serpent sigil per unit, plus rune etchings on the main plates (thin bronze or green inlay lines on the plate faces). Use original invented glyph shapes, not any real-world script. Use `M.dline`/`M.dpoly` on the plate faces, slightly offset outward.
6. **Palette.** Worn black-green alloy with bronze edges and venom-green lattice and ion light, mood 0.5 like the old Lancer. No Machine-faction greys, and no orange or red eye light.
7. **Team colour.** Visible from the front, side and back, for example as enamel bands on 2-3 plates (`K.CLOTH`, `{"team": true}`).
8. **Scary, not a toy.** The silhouette is aggressive and asymmetric where sensible, with sharp shards, heavy weapons and a cold AI glow. No cute proportions, no smooth bubbles, no plain tubes as armour.
9. **Roles and set names stay the same** (see `shotlists_v2.json`).
   - **Lancer** (12-13 m class, main battle). Sets: idle, move, beam_fire (heavy ion cannon), overcharge_lance (signature: overcharged ion lance), shield_tilt (defense: plates close into a shield wall), disrupted, death.
   - **Throne Sled** (~7 m, command). A floating dais carrying a seated Hierarch under a canopy of plates, with an aura. Sets: idle, move, sun_disc, ritual_stage, aura_ward, disrupted, death.
   - **Sentinel Obelisk** (~5.6 m, anti-air). It hovers; to plant, its plates lock into a tall tower and anchor field-spikes into the ground. Sets: idle, move, plant, aa_fire (missile pods plus ion flak upward), uproot, bulwark_field, disrupted, death.
   - **Strider** (~5-7 m, fast skirmisher). A small, sleek, fast construct. Sets: idle, stride (fast hover glide), blade_cut (edge plates swing out as blades), pulse_lance (ion pulse), phase_dash, light_guard, disrupted, death.
   - "disrupted": fields flicker, plates drift apart and sag, the lattice dims and stutters.
   - "death": the fields fail, the plates fall and scatter on the ground, and the lattice cracks and goes dark.
10. **Sizes** come from meta.json. Ground origin and canvas are as in the brief. Note that hovering raises `top`.

## Shared library
Build the shared parts in `$G/tools/art/g18_vh2_ai_lib.gd` (owned by builder b1):
- `lattice(S, T, size, pulse, glow)`
- `plate(S, T, ..., runes, sigil, team)`
- `field_arc(S, a, b, ...)`
- `ion_turret`
- `missile_tubes`
- `flak_pod`
- `hover_shadow`
- `sigil`
- `runes`

The old files `g18_vh2_machines_lib.gd`, `g18_vh2_lancer.gd`, `g18_vh2_strider.gd`, `g18_vh2_throne_sled.gd` and
`g18_vh2_sentinel_obelisk.gd` are snapshotted in `docs/g18/vhessar_v2/scratched/machines_v2a/` for rollback. You
REPLACE the 4 unit files: new models, same contract (SPRITE_CANVAS, build, poses, plus what the sprite tool needs).
Do not edit `g18_vh2_machines_lib.gd`: other units do not use it, but it stays as the rollback reference.

## Output for each unit
- Concept sheet: `$W/sheets/<id>_v3_concept.png`. Layouts load from `bin/layouts_units/<id>.py`, which overrides the entry of the same name in `bin/layouts.py`. For the Lancer, copy the 'lancer' entry from `layouts.py` into a new `bin/layouts_units/lancer.py`; do not edit `layouts.py`. The existing `layouts_units/{strider,throne_sled,sentinel_obelisk}.py` are snapshotted for rollback, so edit them freely.
- Self-check against the hard rules above plus the base brief's items 1, 5, 6 and 7. Report what you looked for and what you found, per item.
- The concept sheets go to the owner for approval. Do NOT build sprite sheets in this step.
