extends SceneTree
## G12 BOR-01: design contact sheets for the twelve MB borers (one facing each, heading down-right). Design proposals
## for the owner's review only: nothing is written under assets/ and no art group or definition changes.
##   godot --headless --path . -s tools/art/g12_borer_designs.gd                # writes docs/g12/contact/
##   godot --headless --path . -s tools/art/g12_borer_designs.gd -- --out=<dir>
## Writes borers.png (sprites with a soldier for scale, on the tile lattice) and borers_outlines.png (flat outlines
## at one scale). Prints "G12_BORER_DESIGNS n=12 max_overlap=<pair> <value>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const B = preload("res://tools/art/g12_borer_models.gd")


func _init() -> void:
	var dir := "res://docs/g12/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in B.LIST:
		var id: String = e[0]
		var r := L.render(func(S, T): B.build(id, S, T), 0.0, 420, 300, Vector2(200, 200), 12 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": "%s %s" % [e[1], e[2]], "sub": String(e[3]), "figure": true})
		var s := L.silhouette(r.img)
		sil.append(s)
		outl.append({"img": s, "label": "%s %s" % [e[1], e[2]]})
	L.sheet(cells, 3, 3, "G12 TUNNEL FLEET - MB BORER DESIGNS (PROPOSAL, ONE FACING, SOLDIER FOR SCALE)", dir.path_join("borers.png"),
		{"grid": true})
	L.sheet(outl, 4, 2, "G12 TUNNEL FLEET - MB BORER OUTLINES AT ONE SCALE", dir.path_join("borers_outlines.png"))
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [B.LIST[i][2], B.LIST[j][2]]
	print("G12_BORER_DESIGNS n=%d max_overlap=%s %.2f" % [cells.size(), pair, worst])
	quit()
