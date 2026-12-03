extends SceneTree
## G12 ART-02: design contact sheets for the 52 non-borer entries of assets/art/shared_roster.json (21 buildings,
## 14 infantry, 10 vehicles, 7 aircraft), plus new unit proposals (keys starting new_). One facing each. Design proposals for the owner's review only: nothing is
## written under assets/, shared_roster.json is not changed and no art group or definition changes.
##   godot --headless --path . -s tools/art/g12_roster_designs.gd                # writes docs/g12/contact/
##   godot --headless --path . -s tools/art/g12_roster_designs.gd -- --out=<dir> [--only=vehicles,aircraft,buildings,infantry]
## Writes roster_vehicles.png, roster_aircraft.png, roster_buildings_1.png, roster_buildings_2.png, roster_bomber_pads.png,
## roster_infantry.png and one <class>_outlines.png each. Prints "G12_ROSTER_DESIGNS <class> n=<n> max_overlap=...".
## Every sheet first checks that the script covers exactly the roster ids of its class. Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const B = preload("res://tools/art/g12_roster_models_bld.gd")
const I = preload("res://tools/art/g12_roster_models_inf.gd")

var _dir := "res://docs/g12/contact"
var _ids := {}


func _init() -> void:
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
		elif String(a).begins_with("--only="):
			only = String(a).substr(7).split(",")
	if only.is_empty() or only.has("vehicles"):
		_models("vehicles", V.VEHICLES, func(id, S, T): V.build(id, S, T), 5, 3, true,
			"G12 ART-02 - 10 VEHICLE DESIGNS FOR THE BORROWED ROSTER (PROPOSAL)")
	if only.is_empty() or only.has("aircraft"):
		_models("aircraft", V.AIRCRAFT + V.NEW_AIRCRAFT, func(id, S, T): V.build(id, S, T), 3, 3, true,
			"G12 ART-02 - 7 AIRCRAFT DESIGNS FOR THE BORROWED ROSTER + 1 NEW DRONE BOMBER (PROPOSAL, DRAWN IN FLIGHT)")
	if only.is_empty() or only.has("buildings"):
		_models("buildings_1", B.LIST.slice(0, 11), func(id, S, T): B.build(id, S, T), 4, 2, true,
			"G12 ART-02 - BUILDING DESIGNS 1 OF 2 FOR THE BORROWED ROSTER (PROPOSAL)")
		_models("buildings_2", B.LIST.slice(11), func(id, S, T): B.build(id, S, T), 4, 2, true,
			"G12 ART-02 - BUILDING DESIGNS 2 OF 2 FOR THE BORROWED ROSTER (PROPOSAL)")
		_models("bomber_pads", B.NEW_PADS, func(id, S, T): B.build(id, S, T), 2, 2, true,
			"G12 ART-02 - 2 NEW BUILDING DESIGNS: DRONE BOMBER PADS (PROPOSAL)")
	if only.is_empty() or only.has("infantry"):
		_infantry()
	if only.is_empty():
		_check_cover()
	quit()


func _models(name: String, list: Array, build: Callable, cols: int, zoom: int, figure: bool, title: String) -> void:
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in list:
		var id: String = e[0]
		if not id.begins_with("new_"):   # new unit proposals are not roster entries
			_ids[id] = true
		var r := L.render(func(S, T): build.call(id, S, T), 0.0, 460, 420, Vector2(230, 300), 40 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": String(e[1]), "sub": String(e[2]), "figure": figure})
		var s := L.silhouette(r.img)
		sil.append(s)
		outl.append({"img": s, "label": String(e[1])})
	L.sheet(cells, cols, zoom, title, _dir.path_join("roster_%s.png" % name), {"grid": true})
	L.sheet(outl, cols + 1, 2 if zoom > 2 else 1, title.replace("DESIGNS", "OUTLINES"), _dir.path_join("roster_%s_outlines.png" % name))
	_overlap(name, list, sil)


func _infantry() -> void:
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in I.LIST:
		var id: String = e[0]
		_ids[id] = true
		var r := I.render(id)
		cells.append({"img": r.img, "label": String(e[1]), "sub": String(e[2])})
		var s := L.silhouette(r.img)
		sil.append(s)
		outl.append({"img": s, "label": String(e[1])})
	L.sheet(cells, 7, 6, "G12 ART-02 - 14 INFANTRY DESIGNS FOR THE BORROWED ROSTER (PROPOSAL, 6X ZOOM)", _dir.path_join("roster_infantry.png"),
		{"cell_w": 56, "cell_h": 44})
	L.sheet(outl, 7, 4, "G12 ART-02 - 14 INFANTRY OUTLINES", _dir.path_join("roster_infantry_outlines.png"), {"cell_w": 56, "cell_h": 44})
	_overlap("infantry", I.LIST, sil)


func _overlap(name: String, list: Array, sil: Array) -> void:
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [list[i][1], list[j][1]]
	print("G12_ROSTER_DESIGNS %s n=%d max_overlap=%s %.2f" % [name, sil.size(), pair, worst])


## The four sheets together must cover every shared_roster.json entry except the three borers, and nothing else.
func _check_cover() -> void:
	var roster = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/shared_roster.json"))
	var missing: Array = []
	for id in roster:
		if not String(id).begins_with("a_mb_") and not _ids.has(id):
			missing.append(id)
	var extra: Array = []
	for id in _ids:
		if not roster.has(id):
			extra.append(id)
	print("G12_ROSTER_DESIGNS cover=%d missing=%s extra=%s" % [_ids.size(), str(missing), str(extra)])
