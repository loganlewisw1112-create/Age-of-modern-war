extends SceneTree
## G12 slice 5a: design contact sheets for the 22 Machine redraws (tools/art/g12_machine_models.gd). Design
## proposals for the owner's review only: nothing is written under assets/ and no art group changes.
##   godot --headless --path . -s tools/art/g12_machine_designs.gd [-- --out=<dir>]
## Second pass (2026-12-03): 20 designs after the owner's review of the first sheets.
## Writes machine_redraw_1.png, machine_redraw_2.png and machine_redraw_outlines.png.
## Prints "G12_MACHINE_DESIGNS n=<n> max_overlap=<pair> <value>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const MM = preload("res://tools/art/g12_machine_models.gd")

var _dir := "res://docs/g12/contact"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in MM.LIST:
		var big := String(e[1]) == "mega_walker"
		var r := L.render(func(S, T): MM.build(e, S, T), 0.0, 520 if big else 400, 460 if big else 340, Vector2(240 if big else 190, 380 if big else 250), 40 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": String(e[2]), "sub": String(e[3]), "figure": true})
		var s := L.silhouette(r.img)
		sil.append(s)
		outl.append({"img": s, "label": String(e[2]).left(22)})
	L.sheet(cells.slice(0, 10), 4, 3, "G12 MACHINE REDRAWS, SECOND PASS, 1 OF 2 (PROPOSAL)", _dir.path_join("machine_redraw_1.png"), {"grid": true})
	L.sheet(cells.slice(10), 4, 3, "G12 MACHINE REDRAWS, SECOND PASS, 2 OF 2 (PROPOSAL)", _dir.path_join("machine_redraw_2.png"), {"grid": true})
	L.sheet(outl, 6, 2, "G12 MACHINE REDRAWS - OUTLINES", _dir.path_join("machine_redraw_outlines.png"))
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [MM.LIST[i][2], MM.LIST[j][2]]
	print("G12_MACHINE_DESIGNS n=%d max_overlap=%s %.2f" % [sil.size(), pair, worst])
	quit()
