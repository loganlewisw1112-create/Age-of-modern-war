# Age of Modern War — RDT-12 Sprinter handoff

**Approved visual direction:** V0.3, unmarked graphite-black, silver and orange rapid troop transport. **Status:** approved preview direction and demonstration; not a native runtime release. This handoff consolidates the existing work without changing the approved geometry, images or films. No game repository has been modified.

## Open in this order

1. `01_vehicle/RDT12_V03/review/RDT12_V03_review.png` — actual geometry-rendered design review.
2. `02_demonstrations/RDT12_2min_Extended_Vehicle_Trials.mp4` — owner-approved two-minute demonstration; original 30-second version also included.
3. `CLAUDE_INTEGRATION.md` — implementation instructions, acceptance gates and known gaps.
4. `01_vehicle/RDT12_V03/README.md` and `source/rdt12.py` — actual model, state list and renderer instructions.
5. `05_renderer_dependencies/AoMW_Renderer_Handoff.zip` — exact supplied renderer dependency, including canonical source and contracts. Extract if not already available in the project.

## Folder map

| Folder | Contents | Authority |
|---|---|---|
| `01_vehicle` | V0.3 model source, native staging helper, 1x/2x atlases, manifests, 32 true 4x views, GIF and review image | Current approved preview baseline |
| `02_demonstrations` | Complete 120s film, original 30s film, boarding GIF, selected rendered stills | Motion/look reference only |
| `03_demo_source` | Original Python scene generators, synthesized WAV audio, extension MP4 and render logs | Reproduction and review only |
| `04_concept_references` | Unmarked design references and earlier branded concept references | Design intent; not sprite evidence |
| `05_renderer_dependencies` | Original renderer ZIP, production notes, 208-technique handbook, visual research supplement | Production reference and renderer contracts |
| `06_history_DO_NOT_IMPORT` | Original V0.1, unmarked revision and V0.3 archives | History/rollback only; old branded artwork is superseded |
| `07_validation` | Package verification and SHA-256 inventory | Packaging evidence |

## Locked decisions

- Preserve the approved V0.3 vehicle silhouette and details. No vehicle manufacturer marks, Apexion text, faction insignia or grille badge. Silver/orange graphic accents are retained as approved.
- Proposed Human Faction A transport; actual roster placement and runtime ID need checking against the target repository.
- Twelve visual passenger seats and demonstration of boarding, seating, unloading. Keep vehicle access parts visually articulated, wheel motion driven by traveled distance, and steering readable.
- Roof module in actual V0.3 geometry is an optical sensor housing, not a weapon. Some concept art depicts an armed module; it is not the approved sprite geometry. Do not silently substitute it.
- The demonstrations are fictional test range footage, not real DoD testing. The infantry are procedural review models, not a delivered runtime animation set.

## Packaging scope

All current sprite assets, model and staging code, both final films, original demonstration source and audio, references, renderer dependency and earlier vehicle revisions are included. The 2,880 intermediate JPEG files used to assemble the films are omitted to keep this a practical single download; selected original stills are supplied and the scene generators are preserved. Original Python files retain the environment paths and Linux assumptions of the render session; see reproduction notes. No new rendering or Godot integration was attempted in this packaging pass.
