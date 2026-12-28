extends SceneTree
## G13 slice 7: barrel tips of the redrawn units (assets/art/g14_upgrade). Measures only those units again and writes
## them into the two tables the game reads, so the flash leaves the new barrel:
##   assets/art/muzzle12_model.json  the model points of the few units listed there: the new model's own points;
##   assets/art/muzzle7.json         the measured tips (tools/art/muzzle7.gd, unchanged rules).
## Every other unit and building keeps its bytes. Run after g14_up_install.gd:
##   godot --headless --path . -s tools/art/g14_upgrade/up14_muzzle.gd [-- --dry]
const M7 = preload("res://tools/art/muzzle7.gd")
const Turret13 = preload("res://presentation/view/turret13.gd")
const TABLE := "res://assets/art/muzzle7.json"
const MODEL := "res://assets/art/muzzle12_model.json"
## Two armed units whose model table names no gun: the end of the gun the model does draw (the dropship's chin gun, the mine clearer's roof
## machine gun), projected with the same view as the other units.
const POINTS := {
	"a_vtol_dropship": [[[43, 15]], [[-26, 23]], [[-49, 15]], [[-69, -8]], [[-49, -31]], [[20, -39]], [[43, -31]], [[63, -8]]],
	"a_mine_clearer": [[[16, -31]], [[2, -26]], [[-5, -26]], [[-14, -30]], [[-14, -36]], [[0, -41]], [[6, -41]], [[16, -37]]],
}
## Aircraft with the same weapon under both wings (upg_work14.gd muzzle() names the +y one): shots alternate between the sides. The body
## of a helicopter hides the far pod in every heading but the two along the camera (rows 1 and 5): there only the near one takes the shots.
const PAIRS := ["a_attack_heli", "a_cg_watch_rotor", "a_strike_jet", "a_interceptor", "a_falcon", "a_stormwing"]
const HIDDEN := {"a_attack_heli": true, "a_cg_watch_rotor": true}
const W14 = preload("upg_work14.gd")
const LANE = preload("up14_models.gd")
const MESH = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const MAN := "res://assets/art/g14_upgrade/manifest.json"


func _init() -> void:
	var dry := OS.get_cmdline_user_args().has("--dry")
	Content.load_all()
	ArtCatalog.load_all()
	var g14 = JSON.parse_string(FileAccess.get_file_as_string(MAN))
	var man: Dictionary = ArtCatalog.manifest()
	var model = _ints(JSON.parse_string(FileAccess.get_file_as_string(MODEL)))
	var table = _ints(JSON.parse_string(FileAccess.get_file_as_string(TABLE)))
	print("UP14_MUZZLE same_text=", _text(table) == FileAccess.get_file_as_string(TABLE), " model_same_text=", _text(model) == FileAccess.get_file_as_string(MODEL))
	var n := 0
	for sec in ["infantry", "vehicles"]:
		for id: String in (g14.get(sec, {}) as Dictionary):
			if g14[sec][id].has("aux"):
				continue
			var s: Dictionary = man[sec][id]
			var mz = (s.get("anim61", {}) as Dictionary).get("muzzle")
			if POINTS.has(id):
				model.u[id] = POINTS[id].duplicate(true)
			elif PAIRS.has(id):
				model.u[id] = _pair(id, mz)
			elif model.u.has(id):
				var rows := []
				if mz is Array and mz.size() == 8:
					for p in mz:
						rows.append([_ints(p)])
					model.u[id] = rows
				else:
					model.u.erase(id)
				print("UP14_MUZZLE model ", id, " ", rows)
			M7._m12 = model.u
			if not table.u.has(id):
				if (s.get("frames", []) as Array).has("fire") or String(Content.unit(id).get("weapon", "")) != "":
					print("UP14_MUZZLE new ", id)
				else:
					continue
			var m := M7.measure_unit(s)
			M7.model_tips(id, s, m)
			# a barrel end further than 2 px from a drawn pixel (a door gun behind a rotor disc): the model's own point, not a flash-coloured lamp
			var rows14 := M7.model_rows(id, s)
			if rows14.size() == 8 and (m.p as Dictionary).has("stand"):
				for r in 8:
					if not String(m.s.stand)[r] in ["m", "n"] and not (rows14[r] as Array).is_empty():
						m.p.stand[r] = [[int(roundf(rows14[r][0][0])), int(roundf(rows14[r][0][1]))]]
						m.s.stand = String(m.s.stand).substr(0, r) + "m" + String(m.s.stand).substr(r + 1)
			if (m.p as Dictionary).is_empty():
				print("UP14_MUZZLE none ", id)
				table.u.erase(id)
				continue
			if m.has("t"):   # a turret drawn on its ring: the point the game uses (ring and barrel end), not the bare turret picture's
				for r in 8:
					var tp: Array = Turret13.tips(id, r, r)
					if tp.size() == 1:
						m.t[r] = [[int(roundf(tp[0].x)), int(roundf(tp[0].y))]]
						m.s.t = String(m.s.t).substr(0, r) + "m" + String(m.s.t).substr(r + 1)
			var was = table.u.get(id, {})
			print("UP14_MUZZLE ", id, " code ", m.s, " was ", was.get("p", {}).get("stand", []), " now ", m.p.stand, " model ", mz)
			table.u[id] = m
			n += 1
	if not dry:
		_write(MODEL, _text(model))
		_write(TABLE, _text(table))
	print("UP14_MUZZLE done ", n, " dry=", dry)
	quit()


## Both sides of a pair in the 8 rows: the stored point of the +y side and its mirror picture.
func _pair(id: String, mz: Array) -> Array:
	var at: Vector3 = W14.muzzle(id)
	var rows := []
	for r in 8:
		var T: Dictionary = MESH.pose(Vector2.ZERO, V7.row_yaw(r))
		var d: Vector2 = (MESH.scr(T, at * Vector3(1, -1, 1)) - MESH.scr(T, at)) * float(LANE.UNITS[id].get("scale", 1.0))
		var one := [int(mz[r][0]), int(mz[r][1])]
		var two := [int(roundf(mz[r][0] + d.x)), int(roundf(mz[r][1] + d.y))]
		if HIDDEN.has(id) and r != 1 and r != 5:
			rows.append([one if d.y < 0.0 else two])
		else:
			rows.append([one, two])
	return rows


func _text(v) -> String:
	return JSON.stringify(v, "", true) + "\n"


func _write(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()


## JSON numbers come back as floats; whole ones are written as whole numbers again.
func _ints(v):
	if v is Dictionary:
		for k in v:
			v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _ints(v[i])
	elif v is float and v == floorf(v):
		return int(v)
	return v
