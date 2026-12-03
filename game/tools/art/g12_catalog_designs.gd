extends SceneTree
## G12 ART-02: design contact sheets for the 26 faction variants of the owner's approved design catalog
## (tools/art/g12_catalog_models.gd). One facing each. Design proposals for the owner's review only: nothing is
## written under assets/, and no roster entry, definition or art group changes.
##   godot --headless --path . -s tools/art/g12_catalog_designs.gd [-- --out=<dir>]
## Writes catalog_machine_air.png, catalog_machine_ground.png, catalog_human.png and one _outlines.png each.
## Prints "G12_CATALOG_DESIGNS <sheet> n=<n> max_overlap=...". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g12_catalog_models.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")

var _dir := "res://docs/g12/contact"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
	_sheet("machine_air", C.MACHINE_AIR, 4, "G12 ART-02 - CATALOG DESIGNS: MACHINE AI, AIR (8, PROPOSAL, ROUND 8 NAMES)")
	_sheet("machine_ground", C.MACHINE_GROUND, 4, "G12 ART-02 - CATALOG DESIGNS: MACHINE AI, GROUND (8, PROPOSAL, ROUND 8 NAMES)")
	_sheet("human", C.HUMAN, 5, "G12 ART-02 - CATALOG DESIGNS: MODERN HUMAN (10, PROPOSAL, ROUND 8 NAMES)")
	_aegis_portrait()
	quit()


## AH-07 at eight times the sheet's pixel density (each metre about 80 px), so every part can be read. Top row:
## seen from eye level, the angle of the owner's picture (the model is leaned toward the camera; no ground shadow),
## in the carry pose of the picture and the shouldered firing pose, then the true-size unit beside a soldier.
## Bottom row: the same two poses from the game's own camera.
func _aegis_portrait() -> void:
	var cells: Array = []
	var poses: Array = [[C.aegis, "CARRY (AS THE PICTURE)"], [C.aegis_fire, "FIRING (SHOULDERED)"]]
	for e: Array in poses:
		var fn: Callable = e[0]
		var r := L.render(func(S, T): C._place(fn, S, M.sub(T, Vector3.ZERO, 0.0, 0.3, 0.3), 8.0, Vector3.ZERO), 0.0, 520, 520,
			Vector2(250, 440), 7, false)
		cells.append({"img": r.img, "pivot": r.pivot, "label": "AH-07 VANGUARD  " + String(e[1]), "sub": "8X DETAIL, EYE-LEVEL VIEW, SCALED UP FROM 1.93 M"})
	var t := L.render(func(S, T): C.aegis_small(S, T), 0.0, 120, 120, Vector2(50, 90), 7)
	cells.append({"img": t.img, "pivot": t.pivot, "label": "TRUE SIZE IN THE GAME VIEW", "sub": "BESIDE A SOLDIER", "figure": true})
	for e: Array in poses:
		var fn: Callable = e[0]
		var r := L.render(func(S, T): C._place(fn, S, T, 8.0, Vector3.ZERO), 0.0, 520, 520, Vector2(250, 440), 7)
		cells.append({"img": r.img, "pivot": r.pivot, "label": "AH-07 VANGUARD  " + String(e[1]), "sub": "8X DETAIL, GAME CAMERA"})
	L.sheet(cells, 3, 2, "G12 ART-02 - AH-07 VANGUARD, ROUND 8 (PROPOSAL)", _dir.path_join("catalog_ah07_vanguard_detail.png"))
	var small: Array = []
	for e: Array in [[C.aegis_small, "CARRY"], [C.aegis_small_fire, "FIRING"]]:
		var fn: Callable = e[0]
		for yaw: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			var r := L.render(func(S, T): fn.call(S, T), yaw, 64, 64, Vector2(32, 48), 7)
			small.append({"img": r.img, "pivot": r.pivot, "label": String(e[1]), "sub": "GAME SIZE", "figure": true})
	L.sheet(small, 4, 8, "G12 ART-02 - AH-07 AT GAME SIZE (1.93 M) BESIDE A SOLDIER, 8X ZOOM, FOUR FACINGS", _dir.path_join("catalog_ah07_vanguard_game_size.png"))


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
