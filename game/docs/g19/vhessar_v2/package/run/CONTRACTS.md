# Contracts (M3)
- Unit script: tools/art/g18_vh2_<id>.gd -> const SPRITE_CANVAS: Vector2i; static build(S, T, a) -> Dictionary (Th or focus); static poses() -> Dictionary (first key = neutral); infantry: const SP; optional static kit() -> {name: Callable(S)}.
- Export: tools/art/g18_vh2_concept.gd -- <id> -> v2/scenes/<id>/{pose}.txt, kit_<name>.txt, meta.json {pose: {top, lo, hi, faces, head?, body_top?}, sprite_r{1,3}_k{1,2}: [ox, oy]}, sprite_r*_k*.png
- Layout: v2/bin/layouts_units/<id>.py -> LAYOUT {size, title, subtitle, panels[{box, scene, az, ppm, ground|target, el, ruler, human, title, sub}], strips, texts, chips, mood?, cell?, team?}
- Sheet: v2/sheets/<id>_v2_concept.png (2400x1800)
- Team mask colour: K.CLOTH with face opt {"team": true}
