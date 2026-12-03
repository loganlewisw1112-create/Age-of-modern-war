extends SceneTree
## G12 ART-02: design contact sheets for the 26 faction variants of the owner's approved design catalog
## (tools/art/g12_catalog_models.gd). One facing each. Design proposals for the owner's review only: nothing is
## written under assets/, and no roster entry, definition or art group changes.
##   godot --headless --path . -s tools/art/g12_catalog_designs.gd [-- --out=<dir>]
## Writes catalog_machine_air.png, catalog_machine_ground.png, catalog_human.png and one _outlines.png each.
## Prints "G12_CATALOG_DESIGNS <sheet> n=<n> max_overlap=...". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g12_catalog_models.gd")

var _dir := "res://docs/g12/contact"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
	_sheet("machine_air", C.MACHINE_AIR, 4, "G12 ART-02 - CATALOG DESIGNS: MACHINE AI, AIR (8, PROPOSAL, ROUND 5)")
	_sheet("machine_ground", C.MACHINE_GROUND, 4, "G12 ART-02 - CATALOG DESIGNS: MACHINE AI, GROUND (8, PROPOSAL, ROUND 5)")
	_sheet("human", C.HUMAN, 5, "G12 ART-02 - CATALOG DESIGNS: MODERN HUMAN (10, PROPOSAL, ROUND 5)")
	quit()


func _sheet(name: String, list: Array, cols: int, title: String) -> void:
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in list:
		var id: String = e[0]
		var r := L.render(func(S, T): C.build(id, S, T), 0.0, 460, 420, Vector2(230, 300), 70 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": String(e[1]), "sub": String(e[2]), "figure": true})
		var s := L.silhouette(r.img)
		sil.append(s)
		outl.append({"img": s, "label": String(e[1])})
	L.sheet(cells, cols, 3, title, _dir.path_join("catalog_%s.png" % name), {"grid": true})
	L.sheet(outl, cols + 1, 2, title.replace("DESIGNS", "OUTLINES"), _dir.path_join("catalog_%s_outlines.png" % name))
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [list[i][1], list[j][1]]
	print("G12_CATALOG_DESIGNS %s n=%d max_overlap=%s %.2f" % [name, sil.size(), pair, worst])
