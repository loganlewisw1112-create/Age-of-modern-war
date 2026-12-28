extends SceneTree
## G13 slice 4 LOG-03: in-game sheets of the tunnel train (assets/art/g13_rail/units/), cut from tools/art/g13_rail_model.gd with the project's renderer.
##   godot --headless --path . -s tools/art/g13_rail_sprites.gd -- --car=engine|armour|freight|vehicle   (one process a car; writes units/<id>*.png and units/<id>.json)
##   godot --headless --path . -s tools/art/g13_rail_sprites.gd -- --join                                (units/*.json and rooms/rooms.json into manifest.json, icons)
## 16 facing rows, 22.5 degrees apart, row = round(yaw / 22.5 deg) mod 16 (yaw 0 = +x of the map, 4 = +y). One cell size and pivot for every sheet of a
## car, so a layer lands on its body with the same offset. Pivot = the car's middle on the rail head. The next car's pivot is 14.0 m along the track.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const H = preload("res://tools/art/g6_lib.gd")
const CN = preload("res://tools/art/g7_cn_lib.gd")
const R = preload("res://tools/art/g13_rail_model.gd")

const OUT := "res://assets/art/g13_rail/"
const ROWS := 16
const W := 300
const HH := 260
const PIV := Vector2(150, 150)
const TW := 128
const TPIV := Vector2(64, 72)
const MOVE := 8
const MOVE_DEG := 22.5
const NAMES := {"engine": "a_g13_rail_engine", "armour": "a_g13_rail_armour", "freight": "a_g13_rail_freight", "vehicle": "a_g13_rail_vehicle"}
const TITLES := {"engine": "UR-1 Engine", "armour": "UR-2 Armoured car", "freight": "UR-3 Freight car", "vehicle": "UR-4 Vehicle car"}


func _init() -> void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--car="):
			_car(s.substr(6))
		elif s == "--join":
			_join()
	quit()


static func ride(i: int) -> Vector3:      # the hull on its springs: two small bounces a cycle, a slow roll
	var t := TAU * i / MOVE
	return Vector3(0.05 * sin(2.0 * t), 0.004 * sin(2.0 * t + 1.2), 0.012 * sin(t))


## Frames of one car: {sheet: [[name, params, base params of a layer or null], ...]}
func _specs(car: String) -> Dictionary:
	var fan := {"fan": -1.0} if car == "engine" else {}
	var g := func(o: Dictionary) -> Dictionary: return fan.merged(o, true)
	var main: Array = [["idle", g.call({})], ["idle12_1", g.call({"beacon": false, "ride": Vector3(0.05, 0.0, 0.006)})], ["idle12_2", g.call({"ride": Vector3(-0.05, 0.003, -0.006)})]]
	for i in MOVE:
		main.append(["move12_%d" % i, g.call({"spin": deg_to_rad(MOVE_DEG) * i, "ride": ride(i)})])
	main.append(["turn_l12", g.call({"steer": deg_to_rad(-9.0), "ride": Vector3(0, 0, 0.02)})])
	main.append(["turn_r12", g.call({"steer": deg_to_rad(9.0), "ride": Vector3(0, 0, -0.02)})])
	var st: Array = []
	for i in 3:
		st.append(["brake_%d" % i, g.call({"brake": [0.3, 0.7, 1.0][i], "spin": deg_to_rad(MOVE_DEG) * i, "ride": Vector3(0, -0.004 * i, 0)})])
	for i in 4:
		st.append(["couple_%d" % i, g.call({"couple": i / 3.0})])
	st.append(["lamps_a", g.call({"lamps": 1})])
	st.append(["lamps_b", g.call({"lamps": -1})])
	st.append(["damaged_light", g.call({"dmg": 1})])
	st.append(["damaged_heavy", g.call({"dmg": 2})])
	st.append(["destroyed", {"dmg": 3, "sides": 0.45, "yaw1": 0.35, "beacon": false}])
	var out := {"": main, "states": st}
	match car:
		"engine":
			for i in 4:
				st.append(["door_%d" % i, g.call({"door": i / 3.0})])
			var sp: Array = []
			for i in 4:
				sp.append(["spin_%d" % i, {"fan": i / 4.0}, {"fan": -1.0}])
			out["spin"] = sp
		"armour":
			var fire := [{"rec1": 1.0, "flash1": 1.0, "rec2": 1.0, "flash2": 1.0, "ride": Vector3(0, 0.012, 0)}, {"rec1": 0.7, "flash1": 0.35, "rec2b": 1.0, "flash2b": 1.0, "ride": Vector3(0, 0.008, 0)},
				{"rec1": 0.35, "rec2": 0.5, "rec2b": 0.4, "ride": Vector3(0, -0.005, 0)}, {"rec1": 0.1}]
			for i in 4:
				main.append(["fire12_%d" % i, fire[i].merged({"ports": 1.0})])
			for i in 3:
				main.append(["reload12_%d" % i, {"load": [0.5, 1.0, 0.5][i], "rec1": 0.12 * (i % 2)}])
			for i in 3:
				st.append(["door_%d" % i, {"door": float(i > 0), "ports": float(i == 2)}])
			var hull: Array = []
			for f: Array in main.slice(0, 3 + MOVE + 2):
				hull.append(["hull_" + String(f[0]), (f[1] as Dictionary).merged({"guns": false}, true)])
			hull.append(["hull_damaged_light", {"guns": false, "dmg": 1}])
			hull.append(["hull_damaged_heavy", {"guns": false, "dmg": 2}])
			out["hull"] = hull
		"freight":
			for i in 4:
				st.append(["sides_%d" % i, {"sides": i / 3.0}])
			var lay: Array = []
			for op: float in [0.0, 1.0]:
				for i in range(1, 9):
					lay.append(["%s_%02d" % ["load" if op == 0.0 else "loadopen", i * 3], {"sides": op, "pallets": i * 3}, {"sides": op}])
			out["layers"] = lay
		"vehicle":
			for i in 5:
				st.append(["swing_%d" % i, {"swing": i / 4.0}])
			for i in range(1, 5):
				st.append(["swing_ramp_%d" % i, {"swing": 1.0, "ramp_a": i / 4.0, "ramp_b": i / 4.0}])
			for e: String in ["a", "b"]:
				for i in range(1, 5):
					st.append(["ramp_%s_%d" % [e, i], {"ramp_" + e: i / 4.0}])
			var lay2: Array = []
			for sw: float in [0.0, 1.0]:
				for i in range(1, 4):
					lay2.append(["%s_%d" % ["lash" if sw == 0.0 else "lash_swing", i], {"swing": sw, "lash": i / 3.0}, {"swing": sw}])
			out["layers"] = lay2
	return out


func _render(car: String, a: Dictionary, row: int, layer := false) -> Dictionary:
	return L.render(func(S: Array, T: Dictionary) -> void: R.build(S, T, car, a), row * TAU / ROWS, W, HH, PIV, 7, not layer)


## The pixels a layer adds to its base frame.
static func _diff(full: Image, base: Image) -> Image:
	var o := Image.create(full.get_width(), full.get_height(), false, Image.FORMAT_RGBA8)
	for y in full.get_height():
		for x in full.get_width():
			var p := full.get_pixel(x, y)
			if p.a > 0.0 and p != base.get_pixel(x, y):
				o.set_pixel(x, y, p)
	return o


func _car(car: String) -> void:
	var t0 := Time.get_ticks_msec()
	var id: String = NAMES[car]
	var specs := _specs(car)
	var imgs := {}
	var u := Rect2i()
	for sh: String in specs:
		for f: Array in specs[sh]:
			for r in ROWS:
				var layer: bool = f.size() > 2
				var res := _render(car, f[1], r, layer)
				var raw: Image = res.raw
				var mask: Image = res.mask
				if layer:
					raw = _diff(raw, _render(car, f[2], r, true).raw)
				var rc := raw.get_used_rect()
				if rc.size != Vector2i.ZERO:
					u = rc if u.size == Vector2i.ZERO else u.merge(rc)
				imgs["%s|%s|%d" % [sh, f[0], r]] = [raw, mask, layer]
	u = u.grow(1)
	var dir := ProjectSettings.globalize_path(OUT) + "units/"
	DirAccess.make_dir_recursive_absolute(dir)
	var files := {}
	for sh: String in specs:
		var list: Array = specs[sh]
		var img := Image.create(u.size.x * list.size(), u.size.y * ROWS, false, Image.FORMAT_RGBA8)
		var msk := img.duplicate() as Image
		for i in list.size():
			for r in ROWS:
				var e: Array = imgs["%s|%s|%d" % [sh, list[i][0], r]]
				var at := Vector2i(i, r) * u.size
				img.blit_rect(e[0], u, at)
				if not e[2]:
					msk.blit_rect(e[1], u, at)
		var fn := id + ("" if sh == "" else "_" + sh)
		img.save_png(dir + fn + ".png")
		var rec := {"file": "units/%s.png" % fn, "frames": list.map(func(f): return f[0])}
		if not msk.is_invisible():
			msk.save_png(dir + fn + "_mask.png")
			rec["mask"] = "units/%s_mask.png" % fn
		files[sh] = rec
	var piv := PIV - Vector2(u.position)
	var entry := {"name": TITLES[car], "facings": ROWS, "fw": u.size.x, "fh": u.size.y, "file": files[""].file, "mask": files[""].mask, "frames": files[""].frames,
		"pivot": [int(piv.x), int(piv.y)], "length_m": 14.0, "size_m": [14.0, 3.2], "row_deg": 22.5,
		"g7": {"art": "G13 slice 4 s4-art1 (LOG-03)", "class": "vehicle", "scale": "4 m/tile, 9.8 px/m (fact art.scale)", "mirror": -1, "model": "tools/art/g13_rail_model.gd", "exporter": "tools/art/g13_rail_sprites.gd"},
		"anim61": {"v": 1, "damaged": "damaged_light", "idle12": ["idle", "idle12_1", "idle12_2"], "move12": range(MOVE).map(func(i): return "move12_%d" % i),
			"move12_tile": snappedf(4.0 / (deg_to_rad(MOVE_DEG) * R.WR[car] * MOVE), 0.0001), "turn_l12": "turn_l12", "turn_r12": "turn_r12",
			"motion12": {"kinds": ["wheeled"] + (["spin"] if car == "engine" else []),
				"roll": {"wheel_r_m": R.WR[car], "deg_per_frame": MOVE_DEG, "sym": 4, "back": "play move12 backwards when the car moves toward its end B"},
				"ride_dy": range(MOVE).map(func(i): return -int(round(ride(i).x * M.ZP)))}},
		"sheets": {}, "clips": {"brake": ["brake_0", "brake_1", "brake_2"], "couple": range(4).map(func(i): return "couple_%d" % i)},
		"damage": {"light": "damaged_light", "heavy": "damaged_heavy", "destroyed": "destroyed"}}
	for sh: String in files:
		if sh != "" and sh != "spin":
			entry.sheets[sh] = files[sh]
	var pts := func(list: Array) -> Array:
		var o: Array = []
		for r in ROWS:
			var T0 := M.pose(PIV, r * TAU / ROWS)
			o.append(list.map(func(p: Vector3):
				var q := M.scr(T0, p) - Vector2(u.position)
				return [snappedf(q.x, 0.1), snappedf(q.y, 0.1)]))
		return o
	entry["lamps"] = {"a": pts.call([Vector3(R.HL, -1.22, 1.1), Vector3(R.HL, 1.22, 1.1)]), "b": pts.call([Vector3(-R.HL, -1.22, 1.1), Vector3(-R.HL, 1.22, 1.1)])}
	entry["fires"] = pts.call([Vector3(2.4, -0.2, 2.6 if car in ["engine", "armour"] else 1.2), Vector3(-4.4, 0.2, 2.6 if car in ["engine", "armour"] else 1.2)])
	match car:
		"engine":
			entry["anim12_unarmed"] = true
			entry["spin12"] = {"file": files.spin.file, "n": 4, "part": "fan", "hz": {"idle": 10.0, "move": 24.0, "work": 24.0}, "ramp_s": 1.5, "skip": ["destroyed", "damaged_heavy"]}
			entry.clips["door"] = range(4).map(func(i): return "door_%d" % i)
		"armour":
			entry.anim61["fire12"] = range(4).map(func(i): return "fire12_%d" % i)
			entry.anim61["reload12"] = range(3).map(func(i): return "reload12_%d" % i)
			entry.anim61["kick12"] = 0.03
			entry.clips["door"] = ["door_0", "door_1", "door_2"]
			entry["turrets"] = {"gun": _turret(id, "gun", 1), "twin": _turret(id, "twin", 2)}
			entry.turrets.gun["at"] = pts.call([Vector3(R.T1_F, 0, 2.95)]).map(func(q): return q[0])
			entry.turrets.twin["at"] = pts.call([Vector3(R.T2_F, 0, 2.95)]).map(func(q): return q[0])
			entry.turrets["draw"] = "to aim: hull sheet frame (hull_*), then each turret at its `at` point of the car's row, the turret's own row = its world yaw; the baked main sheet is the car at rest and in transit"
		"freight":
			entry["anim12_unarmed"] = true
			entry.clips["sides"] = range(4).map(func(i): return "sides_%d" % i)
			entry["load"] = {"sheet": "layers", "step": 3, "max": 24, "shut": "load_%02d", "open": "loadopen_%02d", "draw": "over the body frame, same cell; shut while the sides are up, open from sides_3; add motion12.ride_dy on move frames",
				"slot": pts.call(range(24).map(func(i): return R.pallet_slot(i)))}
		"vehicle":
			entry["anim12_unarmed"] = true
			entry.clips["swing"] = range(5).map(func(i): return "swing_%d" % i)
			entry.clips["swing_ramps"] = range(1, 5).map(func(i): return "swing_ramp_%d" % i)
			entry.clips["ramp_a"] = range(1, 5).map(func(i): return "ramp_a_%d" % i)
			entry.clips["ramp_b"] = range(1, 5).map(func(i): return "ramp_b_%d" % i)
			entry["deck"] = {"anchor": pts.call([Vector3(0, 0, R.DECK_Z + 0.02)]).map(func(q): return q[0]), "z_m": R.DECK_Z, "swing_deg": rad_to_deg(R.SWING),
				"draw": "body frame, the passenger's own sprite at `anchor` (yaw = the car's, plus swing_deg while swung), then lash_<n> or lash_swing_<n> of the layers sheet"}
	var f := FileAccess.open(dir + id + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(entry, " ", true))
	f.close()
	print("G13_RAIL car=%s cell=%s pivot=%s sheets=%s ms=%d" % [car, str(u.size), str(piv), str(files.keys()), Time.get_ticks_msec() - t0])


func _turret(id: String, part: String, k: int) -> Dictionary:
	var fr: Array = [["idle", {}], ["fire_0", {"rec1": 1.0, "flash1": 1.0, "rec2": 1.0, "flash2": 1.0}], ["fire_1", {"rec1": 0.7, "flash1": 0.35, "rec2b": 1.0, "flash2b": 1.0}],
		["fire_2", {"rec1": 0.35, "rec2": 0.5, "rec2b": 0.4}], ["fire_3", {"rec1": 0.1}]]
	if k == 1:
		fr.append_array([["reload_0", {"load": 0.5}], ["reload_1", {"load": 1.0}], ["reload_2", {"load": 0.5}]])
	var img := Image.create(TW * fr.size(), TW * ROWS, false, Image.FORMAT_RGBA8)
	var msk := img.duplicate() as Image
	for i in fr.size():
		for r in ROWS:
			var res := L.render(func(S: Array, T: Dictionary) -> void:
				if k == 1: R.gun1(S, T, fr[i][1])
				else: R.gun2(S, T, fr[i][1]), r * TAU / ROWS, TW, TW, TPIV, 7, false)
			img.blit_rect(res.raw, Rect2i(0, 0, TW, TW), Vector2i(i, r) * TW)
			msk.blit_rect(res.mask, Rect2i(0, 0, TW, TW), Vector2i(i, r) * TW)
	var fn := "units/%s_%s" % [id, part]
	img.save_png(ProjectSettings.globalize_path(OUT) + fn + ".png")
	var out := {"file": fn + ".png", "fw": TW, "fh": TW, "pivot": [TPIV.x, TPIV.y], "facings": ROWS, "frames": fr.map(func(f): return f[0]), "fire_hz": 12.0, "turn_deg_s": 40.0 if k == 1 else 90.0}
	if not msk.is_invisible():
		msk.save_png(ProjectSettings.globalize_path(OUT) + fn + "_mask.png")
		out["mask"] = fn + "_mask.png"
	return out


# ------------------------------------------------------------------ manifest
func _join() -> void:
	var dir := ProjectSettings.globalize_path(OUT)
	var man := {"group": "g13_rail", "version": 1, "tile": [64, 32], "vehicles": {}, "icons": {}, "buildings": {}, "infantry": {}, "rooms": {}}
	var ico := {"images": {}, "manifest": {}}
	DirAccess.make_dir_recursive_absolute(dir + "icons")
	for car: String in NAMES:
		var id: String = NAMES[car]
		if not FileAccess.file_exists(dir + "units/%s.json" % id):
			continue
		var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "units/%s.json" % id))
		man.vehicles[id] = e
		var fw := int(e.fw)
		var fh := int(e.fh)
		var s := Image.load_from_file(dir + String(e.file))
		var m := Image.load_from_file(dir + String(e.mask))
		var s8 := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)      # the icon cutter wants eight rows
		var m8 := s8.duplicate() as Image
		for r in 8:
			s8.blit_rect(s, Rect2i(0, r * 2 * fh, fw, fh), Vector2i(0, r * fh))
			m8.blit_rect(m, Rect2i(0, r * 2 * fh, fw, fh), Vector2i(0, r * fh))
		CN.icon(ico, id, H.tint(s8, m8, L.TEAM), fw, fh, 1)
		(ico.images["icons/%s.png" % id] as Image).save_png(dir + "icons/%s.png" % id)
		man.icons[id] = "icons/%s.png" % id
	if FileAccess.file_exists(dir + "rooms/rooms.json"):
		man.rooms = JSON.parse_string(FileAccess.get_file_as_string(dir + "rooms/rooms.json"))
	var f := FileAccess.open(dir + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, " ", true))
	f.close()
	print("G13_RAIL manifest vehicles=%d rooms=%d" % [man.vehicles.size(), man.rooms.size()])
