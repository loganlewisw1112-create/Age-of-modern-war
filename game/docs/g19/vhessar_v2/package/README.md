# Vhessar ground army v2: handoff package

The redesigned Vhessar ground army for Age of Modern War: 26 units, art and animation only.
- 12 caste infantry, 5 Viper special forces, 5 war-beasts, 4 AI war-machines (Lattice Trooper, Ravager, Fang Stalker,
  Ushumgal War-Titan). Ummu was scratched by the owner; its files, the old slithering and hovering machines and the
  rejected War Ziggurat r1 are in `game/docs/g19/vhessar_v2/scratched/`.
- Built from the v2 interview: 9-11 ft hooded serpent-predators, caste shown by hood shape (no horns), one beast
  bloodline. The 4 AI war-machines and the Viper caste follow the M8 interview (AQ1-AQ7, WQ0-WQ3) and the
  Ushumgal interview (ZQ1-ZQ8): military mechs with carved serpent sigils, runes, rivets, multi-lens sensor faces
  (never one eye) and real weapon anatomy; the Ushumgal folds its cobra hood at rest so its 4 riders show.
- Each unit was approved by the owner as a concept sheet first. The sprites are rendered from that same model with the
  game's Godot 4.7 pipeline: 8 facings, true scale, team masks, @2x sheets, icons, a GIF per set, contact sheets.
- Every unit passes the verifier and was accepted by an independent reviewer (0 REJECT). Open notes are in
  `run/reviews/`, `run/reviews/m7/` (scratched hovering machines) and `run/reviews/m8/` (M8 units).
- v1 (`docs/g19/vhessar/`) is untouched and stays as the rollback.

**Start here:**
- `game/docs/g19/vhessar_v2/lineup_2x.png`: every unit at true scale beside Human A and Machine.
- `game/docs/g19/vhessar_v2/contact_all.png`: all 26 units on one page.
- `game/docs/g19/vhessar_v2/sheets/` and `game/docs/g19/vhessar_v2/pilots/`: the approved concept sheets.
- Each unit's `preview/showcase.gif`.

## Index

### Design and handoff
| File | What it is |
|---|---|
| `game/docs/g19/vhessar_v2/SPEC_v2.md` | Owner answers Q1-Q14, the Shedu/Lancer redesign answers, the machine redesign 3 answers MQ1-MQ9, roster with traces, change log vs v1, status |
| `game/docs/g19/vhessar_v2/shotlists.json` | Machine-readable roster: sets, kinds, minimum frames, sizes |
| `game/docs/g19/vhessar_v2/CLAUDE_CODE_PROMPT.md` | Paste-ready prompt for your coding agent to add this art to the repo (art only, no wiring) |
| `game/docs/g19/vhessar_v2/pilots/rejected_r1/` | The first Shedu and Lancer pilots you rejected, kept for the record |
| `game/docs/g19/vhessar_v2/scratched/` | Scratched designs, kept for the record: Ummu (doc + concept sheet) and the old slithering machines (concept sheets, docs, model scripts). Their old sprite folders are left out of this package to keep it small. |

### Faction sheets
| File | What it is |
|---|---|
| `game/docs/g19/vhessar_v2/lineup_1x.png`, `game/docs/g19/vhessar_v2/lineup_2x.png` | Idle frame 0 of all 26 units at true scale, beside the Human A trooper and the Machine Brute, Vault Spider and Mega Walker |
| `game/docs/g19/vhessar_v2/castes_1x.png`, `game/docs/g19/vhessar_v2/castes_1x_zoom4.png` | The 12 infantry at game zoom, grouped by hood: huge circlet hood, wide war-hood, narrow priest hood, ragged frill |
| `game/docs/g19/vhessar_v2/contact_all.png` | All 26 units: idle and the signature move |
| `game/docs/g19/vhessar_v2/palette_check.txt` | Machine key-colour pixel scan and material palette check |

### Units (26 units, 189 animation sets, 808 PNGs, 241 GIFs)
Each unit folder holds:
- the 1x sheet, @2x sheet, team mask and @2x mask for every set (rows are facings 0-7, columns are frames);
- `<id>_icon.png`;
- `<id>_manifest.json` (cell, pivot, fps, loop, hold_last);
- `<id>_contact.png`;
- `preview/<set>.gif` for every set, plus `turn_8_facings.gif` and `showcase.gif`.

| Unit | id | Group | Sets | PNGs | GIFs | Approved concept sheet | Doc | Final verify | Review |
|---|---|---|---|---|---|---|---|---|---|
| Hierarch | `hierarch` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/hierarch_v2_concept.png` | `game/docs/g19/vhessar_v2/hierarch.md` | VERIFY hierarch PASS checks=157 | ACCEPT with notes |
| Exalted | `exalted` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/exalted_v2_concept.png` | `game/docs/g19/vhessar_v2/exalted.md` | VERIFY exalted PASS checks=157 | ACCEPT with notes |
| Oracle-speaker | `oracle_speaker` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/oracle_speaker_v2_concept.png` | `game/docs/g19/vhessar_v2/oracle_speaker.md` | VERIFY oracle_speaker PASS checks=157 | ACCEPT with notes |
| Fang | `fang` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/pilots/fang_v2_concept.png` | `game/docs/g19/vhessar_v2/fang.md` | VERIFY fang PASS checks=157 | ACCEPT with notes |
| Spinecaster | `spinecaster` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/spinecaster_v2_concept.png` | `game/docs/g19/vhessar_v2/spinecaster.md` | VERIFY spinecaster PASS checks=157 | ACCEPT with notes |
| Bulwark | `bulwark` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/bulwark_v2_concept.png` | `game/docs/g19/vhessar_v2/bulwark.md` | VERIFY bulwark PASS checks=157 | ACCEPT with notes |
| Planter | `planter` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/planter_v2_concept.png` | `game/docs/g19/vhessar_v2/planter.md` | VERIFY planter PASS checks=157 | ACCEPT with notes |
| Mender | `mender` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/mender_v2_concept.png` | `game/docs/g19/vhessar_v2/mender.md` | VERIFY mender PASS checks=157 | ACCEPT with notes |
| Thorn-warden | `thorn_warden` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/thorn_warden_v2_concept.png` | `game/docs/g19/vhessar_v2/thorn_warden.md` | VERIFY thorn_warden PASS checks=157 | ACCEPT with notes |
| Thrall | `thrall` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/thrall_v2_concept.png` | `game/docs/g19/vhessar_v2/thrall.md` | VERIFY thrall PASS checks=157 | ACCEPT with notes |
| Levy | `levy` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/levy_v2_concept.png` | `game/docs/g19/vhessar_v2/levy.md` | VERIFY levy PASS checks=157 | ACCEPT with notes |
| Saboteur | `saboteur` | infantry | 6 | 26 | 8 | `game/docs/g19/vhessar_v2/sheets/saboteur_v2_concept.png` | `game/docs/g19/vhessar_v2/saboteur.md` | VERIFY saboteur PASS checks=157 | ACCEPT with notes |
| Mushhushshu | `mushhushshu` | beast | 8 | 34 | 10 | `game/docs/g19/vhessar_v2/sheets/mushhushshu_v2_concept.png` | `game/docs/g19/vhessar_v2/mushhushshu.md` | VERIFY mushhushshu PASS checks=201 | ACCEPT with notes |
| Shedu | `shedu` | beast | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/pilots/shedu_v2r2_concept.png` | `game/docs/g19/vhessar_v2/shedu.md` | VERIFY shedu PASS checks=179 | ACCEPT with notes |
| Ugallu | `ugallu` | beast | 8 | 34 | 10 | `game/docs/g19/vhessar_v2/sheets/ugallu_v2_concept.png` | `game/docs/g19/vhessar_v2/ugallu.md` | VERIFY ugallu PASS checks=201 | ACCEPT with notes |
| Anzu | `anzu` | beast | 10 | 42 | 12 | `game/docs/g19/vhessar_v2/sheets/anzu_v2_concept.png` | `game/docs/g19/vhessar_v2/anzu.md` | VERIFY anzu PASS checks=245 | ACCEPT with notes |
| Bashmu | `bashmu` | beast | 10 | 42 | 12 | `game/docs/g19/vhessar_v2/sheets/bashmu_v2_concept.png` | `game/docs/g19/vhessar_v2/bashmu.md` | VERIFY bashmu PASS checks=245 | ACCEPT with notes |
| Lattice Trooper | `ai_trooper` | infantry | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/sheets/ai_trooper_m8_concept.png` | `game/docs/g19/vhessar_v2/ai_trooper.md` | VERIFY ai_trooper PASS checks=179 | ACCEPT with notes |
| Ravager | `ai_ravager` | vehicle | 9 | 38 | 11 | `game/docs/g19/vhessar_v2/sheets/ai_ravager_m8_concept.png` | `game/docs/g19/vhessar_v2/ai_ravager.md` | VERIFY ai_ravager PASS checks=223 | ACCEPT with notes |
| Fang Stalker | `ai_stalker` | vehicle | 8 | 34 | 10 | `game/docs/g19/vhessar_v2/sheets/ai_stalker_m8_concept.png` | `game/docs/g19/vhessar_v2/ai_stalker.md` | VERIFY ai_stalker PASS checks=201 | ACCEPT with notes |
| Ushumgal War-Titan | `ai_ziggurat` | vehicle | 14 | 58 | 16 | `game/docs/g19/vhessar_v2/sheets/ai_ziggurat_m8r3c_concept.png` | `game/docs/g19/vhessar_v2/ai_ziggurat.md` | VERIFY ai_ziggurat PASS checks=333 | ACCEPT with notes |
| Viper Tactician | `viper_tactician` | infantry | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/sheets/viper_tactician_m8_concept.png` | `game/docs/g19/vhessar_v2/viper_tactician.md` | VERIFY viper_tactician PASS checks=179 | ACCEPT with notes |
| Viper Marksman | `viper_marksman` | infantry | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/sheets/viper_marksman_m8_concept.png` | `game/docs/g19/vhessar_v2/viper_marksman.md` | VERIFY viper_marksman PASS checks=179 | ACCEPT with notes |
| Viper Heavy | `viper_heavy` | infantry | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/sheets/viper_heavy_m8_concept.png` | `game/docs/g19/vhessar_v2/viper_heavy.md` | VERIFY viper_heavy PASS checks=179 | ACCEPT with notes |
| Viper Shade | `viper_shade` | infantry | 8 | 34 | 10 | `game/docs/g19/vhessar_v2/sheets/viper_shade_m8_concept.png` | `game/docs/g19/vhessar_v2/viper_shade.md` | VERIFY viper_shade PASS checks=201 | ACCEPT with notes |
| Viper Breacher | `viper_breacher` | infantry | 7 | 30 | 9 | `game/docs/g19/vhessar_v2/sheets/viper_breacher_m8_concept.png` | `game/docs/g19/vhessar_v2/viper_breacher.md` | VERIFY viper_breacher PASS checks=179 | ACCEPT with notes |

### Generators (`game/tools/art/`)
| File | What it is |
|---|---|
| `game/tools/art/g18_vh2_kit.gd` | Shared v2 kit: palettes, tube/blob/hood primitives, the predator body |
| `game/tools/art/g18_vh2_hard.gd`, `game/tools/art/g18_vh2_gear.gd` | Hard-surface shards, blades, spikes, torn membranes; straps, studs, skulls, kilts, glaives |
| `game/tools/art/g18_vh2_<group>_lib.gd` | Shared models per group: armour, robes, harness, beasts_a, beasts_b; `g18_vh2_mech_lib.gd` for the M8 AI war-machines and `g18_vh2_viper_lib.gd` for the Viper caste (`g18_vh2_ai_lib.gd` belongs to the scratched hovering machines) |
| `game/tools/art/g18_vh2_<id>.gd` (one per unit) | Each unit's model and poses |
| `game/tools/art/g18_vh2_sheet.gd` | Renders one unit's sheets, masks, icon and manifest: `godot --headless --path game -s tools/art/g18_vh2_sheet.gd -- --unit=<id>` |
| `game/tools/art/g18_vh2_palette_guard.py` | Run after the sheet render: removes stray Machine key colours from blended pixels |
| `game/tools/art/g18_vh2_preview.py` | GIFs and contact sheet per unit |
| `game/tools/art/g18_vh2_lineup.py` | Lineup, hood-caste sheet, all-unit contact page, palette check |
| `game/tools/art/g18_vh2_concept.gd`, `game/tools/art/g18_vh2_export.gd`, `game/tools/art/vh2r/vh2r.c` | Concept-sheet path: scene export and the shaded C renderer used for the approved sheets |
| `game/tools/art/g18_vh_refs.gd` | Reference renders (Machine and Human A) for the side-by-side sheets |

### Run record (`run/`)
| File | What it is |
|---|---|
| `run/GOAL.md`, `run/CONTRACTS.md`, `run/LOCKS.md`, `run/ROSTER.md` | Squad-run kickoff files: frozen goal and Done-when checks, shared names, path ownership, roster |
| `run/BUILDER_BRIEF.md`, `run/BUILDER_BRIEF_M7.md`, `run/SPRITE_BRIEF.md`, `run/REVIEW_BRIEF.md` | Briefs for the concept builders, sprite builders and reviewers |
| `run/verify_v2.py` | The per-unit acceptance check |
| `run/rebuild_v2.sh` | Final re-render of every unit: sheet, palette guard, previews, verify |
| `run/evidence/m6/` | Final build, guard, preview and verify logs for every unit |
| `run/reviews/` | Independent reviews of the 17 creature units (rev-a to rev-f), re-reviews after fixes, fix before/after crops, `verdicts.json` |
| `run/reviews/m7/` | Independent reviews of the 4 redesigned AI machines (rev-g to rev-k), re-reviews, fix compares and frame sweeps |
| `run/INCIDENTS.md` | What went wrong during the run and the rule added for each |
| `run/board/board.jsonl` | Agent board |
| `run/ref/` | Machine and Human A reference renders used by the preview and lineup tools |
| `run/check_index.py` | `python3 run/check_index.py` confirms this index matches the files |
