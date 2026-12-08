extends SceneTree
## art12z (G12 last fixes, 2026-12-08): muzzle points from each gun's model barrel tip, not from a general rule.
## For every unit drawn from a 3D model by the G12 roster, catalog and borer generators, the fire-frame model is built
## at each of the 8 facing rows (same pose as the sheet's "fire" column, drawing origin = the sheet pivot) and every
## call of the model's muzzle-flash function records its barrel tip (tools/art/muzzle12.gd). Nothing is rendered.
## Writes assets/art/muzzle12_model.json: {"v": 1, "u": {def: [row0..row7]}}, each row an Array of barrels [[x, y]]
## in px from the pivot. tools/art/muzzle7.gd uses these rows before its image rules (flash / edge).
## The rb pipeline (tools/art/g12_rb.gd) already writes its model muzzle (anim61.muzzle from UNITS[id].muzzle) and
## muzzle7.gd reads that for the rebuilt12 units.
## Run: godot --headless --path . -s tools/art/muzzle12_gen.gd   then tools/art/muzzle7_gen.gd. Deterministic.

const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const MZ = preload("res://tools/art/muzzle12.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const ROS = preload("res://tools/art/g12_roster.gd")
const CAT = preload("res://tools/art/g12_catalog.gd")
const BOR = preload("res://tools/art/g12_borers.gd")
const CATM = preload("res://tools/art/g12_catalog_models.gd")
const BM = preload("res://tools/art/g12_borer_models.gd")
const OUT := "res://assets/art/muzzle12_model.json"


## sc: the unit's drawn scale. CM._place scales the drawn model about the drawing origin after it is built, so the
## recorded (unscaled) screen points are scaled the same way (the projection is linear about the origin).
func _rows(fn: Callable, pitch: float, sc := 1.0) -> Array:
	var rows: Array = []
	for k in 8:
		MZ.REC = []
		var S: Array = []
		fn.call(S, M.pose(Vector2.ZERO, V7.row_yaw(k), Vector3.ZERO, pitch, 0.0))
		var r: Array = []
		for p: Vector2 in MZ.REC:
			var q := [int(roundf(p.x * sc)), int(roundf(p.y * sc))]
			if not r.has(q):
				r.append(q)
		rows.append(r)
	MZ.REC = null
	return rows


func _init() -> void:
	var u := {}
	var fam := {"roster": 0, "catalog": 0, "borers": 0}
	var none: Array = []
	var add := func(id: String, rows: Array, f: String) -> void:
		var n := 0
		for r in rows:
			n += 1 if not (r as Array).is_empty() else 0
		if n == 0:   # no barrel tip in the model (no gun drawn by a flash function): the image rules stay
			none.append(id)
			return
		u[id] = rows   # a row with no tip (gun hidden in that facing's pose) keeps the image rule's point
		fam[f] = int(fam[f]) + 1
	for e in RV.VEHICLES:
		var id := String(e[0])
		add.call(id, _rows(func(S, T): RV.build(id, S, T, {"flash": 1.0, "rec": 0.0, "fire": 0.0}), -0.03), "roster")
	for e in ROS.AIR:
		var id := String(e[0])
		var alt := ROS._air_alt(id)
		add.call(id, _rows(func(S, T): RV.build(id, S, M.sub(T, Vector3(0, 0, -alt)), {"flash": 1.0, "rec": 0.0, "fire": 0.0}), 0.03), "roster")
	for e in CAT.LIST:
		var air := not (String(e[3]) in ["vehicle", "walker"])
		CATM.A = {"set": "fire", "t": 0.0}
		add.call(String(e[0]), _rows(func(S, T): CAT.build(e, S, T, true), 0.03 if air else -0.03, float(e[2])), "catalog")
		CATM.A = {}
	for key in BOR.IDS:
		BM.POSE = {"flash": 1.0, "rec": 0.0, "fire": 0.0}
		add.call(String(BOR.IDS[key]), _rows(func(S, T): BOR._build(key, S, T), -0.02), "borers")
		BM.POSE = {}
	var ks: Array = u.keys()
	ks.sort()
	var o := {}
	for k in ks:
		o[k] = u[k]
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": 1, "u": o}, "", true) + "\n")
	f.close()
	print("MUZZLE12_MODEL units=%d roster=%d catalog=%d borers=%d no_tip=%d %s" % [o.size(), fam.roster, fam.catalog, fam.borers, none.size(), str(none)])
	quit()
