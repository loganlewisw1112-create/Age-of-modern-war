extends "res://tests/test_base.gd"
## G12 farms (farm12gb, 2026-12-07): game art for the Container Grow Lab and the Vertical Grow Tower
## (assets/art/g12_farm_b, tools/art/g12_farm_bld_b.gd, models tools/art/g12_farm_bld_models_b.gd) and the picker
## (presentation/view/farm12_view_b.gd). Brief (.plan/s12/tmp/orch/farm12_build.md): every worker slot at its own job
## with a looping work phase; a container with nobody in it stands dark; the Tower idle below 2 workers (lights off,
## lift parked); crates filling and stacking; the tray lift moving smoothly; nothing moving passes through floors,
## walls or racks.
const BASE := "res://assets/art/g12_farm_b/"
const View = preload("res://presentation/view/farm12_view_b.gd")
const FB = preload("res://tools/art/g12_farm_bld_models_b.gd")
const GENB = preload("res://tools/art/g12_farm_bld_b.gd")
const SIZES := {"a_container_lab": 4, "a_grow_tower": 4}


func _man() -> Dictionary:
	var p := BASE + "manifest.json"
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


## A building snapshot as the view's sim-thread snap packs it.
func _pack(slots: Array, beds: Array, why := "") -> PackedInt32Array:
	var a := PackedInt32Array([slots.size(), beds.size(), View.WHY.find(why) if why != "" else 0, 1])
	for s: Array in slots:
		a.append_array([1 if bool(s[0]) else 0, int(float(s[1]) * 1000.0) if float(s[1]) >= 0.0 else -1000, maxi(0, View.JOBS.find(String(s[2])))])
	for b: Dictionary in beds:
		a.append_array([1, 3, int(b.get("fill", 0)), int(b.get("max", 6)), int(float(b.get("mv", -1.0)) * 1000.0) if float(b.get("mv", -1.0)) >= 0.0 else -1000,
			int(b.get("store", 0)), int(b.get("smax", 8)), maxi(0, View.MST.find(String(b.get("st", "rest")))), int(float(b.get("p", 0.0)) * 1000.0)])
	return a


func _parts(def: String, v: PackedInt32Array) -> Array:
	var e := {"def": def, "built": true, "hp": 100.0}
	var sn := {"g71": {View.KEY: {7: v}}}
	return [View.appearance(7, e, sn), View.parts(7, e, sn).map(func(p): return String(p[0]))]


func _lab_cases() -> Dictionary:
	var none := [false, -1.0, ""]
	var bed := {"fill": 3, "max": 6, "store": 5, "smax": 8, "st": "rest"}
	return {
		"one worker": _pack([[true, 0.3, "plant"], none, none, none, none, none], [bed, bed, bed]),
		"full crew, jack out": _pack([[true, 0.1, "cut"], [true, 0.6, "pack"], [true, 0.95, "tend"], [true, 0.2, "pack"], [true, 0.5, "plant"], [true, 0.7, "pack"]],
			[bed, {"fill": 6, "max": 6, "store": 0, "smax": 8, "st": "jack", "p": 0.4}, bed]),
		"no power": _pack([[true, -1.0, ""], [true, -1.0, ""], none, none, none, none], [bed, bed, bed], "power"),
		"empty": _pack([none, none, none, none, none, none], [bed, bed, bed], "crew"),
	}


func _tower_cases() -> Dictionary:
	return {
		"one worker": _pack([[true, -1.0, ""], [false, -1.0, ""]], [{"st": "park"}], "crew"),
		"lift up": _pack([[true, 0.4, "seed"], [true, 0.2, "tend"]], [{"st": "up", "p": 0.5, "fill": 4, "max": 12, "store": 3}]),
		"lift down, carrying": _pack([[true, 0.4, "pack"], [true, 0.8, "cut"]], [{"st": "down", "p": 0.9, "fill": 12, "max": 12, "mv": 0.5, "store": 7}]),
	}


func test_farm12b_view_rules() -> void:
	var lab := _lab_cases()
	var r: Array = _parts("a_container_lab", lab["one worker"])
	check_eq(String(r[0]), "b", "Lab draws its working scene")
	check((r[1] as Array).has("l0") and not (r[1] as Array).has("l1") and not (r[1] as Array).has("l2"), "only the container with a worker is lit: %s" % str(r[1]))
	check((r[1] as Array).has("g0_plant_%d" % int(0.3 * View.JF)), "the grower plants at its frame: %s" % str(r[1]))
	r = _parts("a_container_lab", lab["full crew, jack out"])
	var ps: Array = r[1]
	check(ps.has("l0") and ps.has("l1") and ps.has("l2"), "all three containers lit with a full crew")
	check(ps.has("j1_%d" % int(0.4 * View.NJ)) and ps.has("dr") and not ps.has("p1_%d" % int(0.2 * View.JF)), "container 1's packer drives the jack, the cold store doors stand open: %s" % str(ps))
	check(not ps.any(func(n): return String(n).begins_with("k1_")), "container 1's stack is on the jack")
	check(ps.has("k0_5") and ps.has("c0_2"), "crates stack (5 of 8) and the cart crate fills (3 of 6): %s" % str(ps))
	r = _parts("a_container_lab", lab["no power"])
	check(not (r[1] as Array).any(func(n): return String(n).begins_with("l")), "no power: every container dark")
	check((r[1] as Array).has("g0_i") and (r[1] as Array).has("p0_i"), "stopped workers stand idle at their spots")
	r = _parts("a_container_lab", lab["empty"])
	check(not (r[1] as Array).any(func(n): return String(n).begins_with("l") or String(n).begins_with("g") or String(n).begins_with("p")), "nobody: dark, no workers")
	var tw := _tower_cases()
	r = _parts("a_grow_tower", tw["one worker"])
	check_eq(String(r[0]), "bo", "Tower below 2 workers: lights off")
	check((r[1] as Array).has("mr") and not (r[1] as Array).any(func(n): return String(n).begins_with("ts")), "Tower idle: lift parked, no line trays")
	r = _parts("a_grow_tower", tw["lift up"])
	check_eq(String(r[0]), "b", "Tower with 2 workers: lights on")
	check((r[1] as Array).has("m%d" % int(0.5 * View.UP_N)) and (r[1] as Array).has("t0_seed_%d" % int(0.4 * View.JF)), "lift up and the seeder at work: %s" % str(r[1]))
	r = _parts("a_grow_tower", tw["lift down, carrying"])
	check((r[1] as Array).has("h_%d" % int(0.5 * View.HM_N)) and not (r[1] as Array).any(func(n): return String(n).begins_with("t0_")), "the seeder carries the full crate: %s" % str(r[1]))


func test_farm12b_every_state_on_disk() -> void:
	var man := _man()
	if not check(not man.is_empty(), "assets/art/g12_farm_b/manifest.json exists (run tools/art/g12_farm_bld_b.gd)"):
		return
	var bl: Dictionary = man.get("buildings", {})
	for id in SIZES:
		if not check(bl.has(id), "%s has art" % id):
			continue
		var e: Dictionary = bl[id]
		check_eq(int(e.get("size", 0)), int(SIZES[id]), "%s footprint" % id)
		var f12: Dictionary = e.get("f12", {})
		check(int(f12.get("jf", 0)) == View.JF and int(f12.get("nfl", 0)) == View.NFL and int(f12.get("nj", 0)) == View.NJ and int(f12.get("smax", 0)) == View.SMAX and int(f12.get("hm_n", 0)) == View.HM_N, "%s: frame counts as the picker" % id)
		var st: Dictionary = e.get("states", {})
		var missing: Array = []
		for f in 4:
			var names: Array = ["rot_%d" % f, "rot_%d_damaged" % f, "rot_%d_build_0" % f, "rot_%d_build_1" % f, "rot_%d_build_2" % f, "rot_%d_b" % f]
			if id == "a_grow_tower":
				names.append("rot_%d_bo" % f)
			for pr: Array in GENB.parts(id, f):
				names.append("rot_%d_%s" % [f, pr[0]])
			for nm: String in names:
				if not st.has(nm):
					missing.append(nm)
				elif nm.count("_") >= 2 and not nm.contains("build") and not nm.contains("damaged") and not nm.ends_with("_b") and not nm.ends_with("_bo"):
					if not (st[nm] as Dictionary).has("dy"):
						missing.append(nm + " (no dy)")
		check(missing.is_empty(), "%s: every state on disk with its depth (missing %d: %s)" % [id, missing.size(), str(missing.slice(0, 6))])
	# every part name the picker can give exists
	for def: String in ["a_container_lab", "a_grow_tower"]:
		var cases := _lab_cases() if def == "a_container_lab" else _tower_cases()
		for k in cases:
			var r := _parts(def, cases[k])
			for nm: String in r[1]:
				for f in 4:
					check((bl.get(def, {}).get("states", {}) as Dictionary).has("rot_%d_%s" % [f, nm]), "%s %s: state rot_%d_%s" % [def, k, f, nm])


func test_farm12b_clearance_and_motion() -> void:
	for id in SIZES:
		var c := FB.clear(id)
		check_eq(int(c.fail), 0, "%s: no moving part passes through the scene (worst gap %.3f m at %s)" % [id, c.worst, c.at])
		var m := FB.motion(id)
		check_eq(int(m.fail), 0, "%s: smooth frame steps (machine %.2f m, hand %.2f m, turn %.1f deg)" % [id, m.mach, m.hand, m.turn])
