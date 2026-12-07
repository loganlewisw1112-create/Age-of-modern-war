extends "res://tests/test_base.gd"
## G12 farms (farm12ga, 2026-12-07): game art for the Field Farm and the Greenhouse (assets/art/g12_farm_a,
## tools/art/g12_farm_bld_a.gd, models tools/art/g12_farm_bld_models_a.gd) and the picker
## (presentation/view/farm12_view_a.gd). Every assigned worker at its own job with a looping work phase (riders on
## the transplanter and the trolleys, the packer on the trailer, the cart pusher with the cart); the rig drives the
## three passes, the bins go to the cold store on the loader forks and come back without a jump; the crop bands follow
## the rig; nothing moving passes through the scene; the picker's frame counts match the art.
const BASE := "res://assets/art/g12_farm_a/"
const View = preload("res://presentation/view/farm12_view_a.gd")
const FB = preload("res://tools/art/g12_farm_bld_models_a.gd")
const GENA = preload("res://tools/art/g12_farm_bld_a.gd")
const SIZES := {"a_field_farm": 5, "a_greenhouse": 3}


func _man() -> Dictionary:
	var p := BASE + "manifest.json"
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


## A building snapshot as the view's sim-thread snap packs it. Slots [present, ph, job]; bed dict.
func _pack(slots: Array, b: Dictionary, why := "") -> PackedInt32Array:
	var a := PackedInt32Array([slots.size(), 1, View.WHY.find(why) if why != "" else 0, 1])
	for s: Array in slots:
		a.append_array([1 if bool(s[0]) else 0, int(float(s[1]) * 1000.0) if float(s[1]) >= 0.0 else -1000, maxi(0, View.JOBS.find(String(s[2])))])
	var mv := float(b.get("mv", -1.0))
	a.append_array([1, int(b.get("stage", 0)), int(b.get("fill", 0)), int(b.get("max", 12)), int(mv * 1000.0) if mv >= 0.0 else -1000,
		int(b.get("store", 0)), int(b.get("smax", 6)), maxi(0, View.MST.find(String(b.get("st", "shed")))),
		int(float(b.get("p", 0.0)) * 1000.0), int(float(b.get("gp", 0.0)) * 1000.0)])
	return a


func _parts(def: String, v: PackedInt32Array) -> Array:
	var e := {"def": def, "built": true, "hp": 100.0}
	var sn := {"g71": {View.KEY: {7: v}}}
	return [View.appearance(7, e, sn), View.parts(7, e, sn).map(func(p): return String(p[0]))]


const NONE := [false, -1.0, ""]


func _field_cases() -> Dictionary:
	var crew := [[true, 0.2, "drive"], [true, 0.3, "plant"], [true, 0.5, "carry"], [true, 0.7, "plant"], [true, 0.1, "store"],
		[true, 0.4, "carry"], NONE, NONE]
	var cut := [[true, 0.2, "drive"], [true, 0.3, "cut"], [true, 0.5, "pack"], [true, 0.7, "cut"], [true, 0.1, "store"], NONE, NONE, NONE]
	return {
		"alone, planting by hand": _pack([NONE, NONE, NONE, [true, 0.3, "plant"], NONE, NONE, NONE, NONE], {"stage": 0, "st": "shed", "gp": 0.5}),
		"planting": _pack(crew, {"stage": 0, "st": "plant", "gp": 0.5, "store": 3}),
		"harvest, tractor back from the stack": _pack(cut, {"stage": 3, "st": "harvest", "gp": 0.45, "store": 2}),
		"bin trip": _pack(cut, {"stage": 3, "st": "lift", "p": 0.5, "mv": 0.5, "gp": 0.34, "store": 2}),
		"watering": _pack([[true, 0.2, "drive"], [true, 0.6, "hoe"], NONE, NONE, NONE, NONE, NONE, NONE], {"stage": 1, "st": "water", "gp": 0.5}),
		"enemy near": _pack([[true, -1.0, ""], [true, -1.0, ""], NONE, NONE, NONE, NONE, NONE, NONE], {"stage": 2, "st": "shed"}, "enemy"),
	}


func _glass_cases() -> Dictionary:
	return {
		"alone, picking": _pack([NONE, NONE, [true, 0.5, "pick"], NONE], {"stage": 3, "st": "pick", "gp": 0.5, "store": 4, "smax": 8, "max": 10}),
		"full crew, cart out": _pack([[true, 0.1, "tend"], [true, 0.6, "tend"], [true, 0.3, "run"], [true, 0.9, "stack"]],
			{"stage": 2, "st": "cart", "p": 0.6, "mv": 0.6, "gp": 0.25, "store": 8, "smax": 8, "max": 10}),
		"planting": _pack([[true, 0.25, "plant"], [true, 0.5, "plant"], [true, 0.75, "carry"], [true, 0.0, "stack"]], {"stage": 0, "st": "wait", "gp": 0.4, "smax": 8}),
	}


func test_farm12a_view_rules() -> void:
	var fc := _field_cases()
	var r: Array = _parts("a_field_farm", fc["alone, planting by hand"])
	var ps: Array = r[1]
	check_eq(String(r[0]), "b", "Field Farm draws its working scene")
	check(ps.has("w0_plant_%d" % int(0.3 * View.JF)) and ps.has("ms") and ps.has("g"), "a lone worker plants by hand at slot 0's spot, the machines stay in the shed: %s" % str(ps))
	check(ps.has("c2_0") and not ps.has("c3_0"), "hand planting fills the bands with the stage progress: %s" % str(ps))
	r = _parts("a_field_farm", fc["planting"])
	ps = r[1]
	var q := int(0.5 * View.NQ)
	check(ps.has("k_%d" % q) and ps.has("p_%d" % q) and ps.has("it"), "the tractor and transplanter on the passes: %s" % str(ps))
	check(ps.has("r0_%d_%d" % [q, int(0.3 * View.NR)]) and ps.has("r1_%d_%d" % [q, int(0.7 * View.NR)]), "slots 1 and 3 ride the transplanter at their own phase: %s" % str(ps))
	check(ps.has("w2_carry_%d" % int(0.5 * View.JF)) and ps.has("w5_carry_%d" % int(0.4 * View.JF)) and ps.has("w4_store_%d" % int(0.1 * View.JF)), "carriers and the store hand on foot: %s" % str(ps))
	check(not ps.any(func(n): return String(n).begins_with("w0_")), "the driver is in the cab")
	check(ps.has("c0_0") and ps.has("c1_0") and ps.has("c3_0") and not ps.has("c2_0"), "bands planted where the rig has passed: %s" % str(ps))
	r = _parts("a_field_farm", fc["harvest, tractor back from the stack"])
	ps = r[1]
	check(ps.has("kb1_%d" % int(0.3 / 0.4 * View.NB)) and ps.has("t_%d" % View.QSTOP[2]) and not ps.any(func(n): return String(n).begins_with("k_")), "after a bin trip the tractor reverses back to the trailer at its stop (no jump): %s" % str(ps))
	check(ps.has("tk_%d_%d" % [View.QSTOP[2], int(0.5 * View.NR)]), "slot 2 packs on the trailer: %s" % str(ps))
	check(ps.has("c0_4") and ps.has("c1_4") and ps.has("c3_3"), "cut bands behind the rig, ripe ahead: %s" % str(ps))
	r = _parts("a_field_farm", fc["bin trip"])
	ps = r[1]
	check(ps.has("kl2_%d" % int(0.5 * View.NL)) and ps.has("t_%d" % View.QSTOP[3]) and ps.has("s_2"), "the third bin rides to stack place 2 on the forks: %s" % str(ps))
	r = _parts("a_field_farm", fc["watering"])
	ps = r[1]
	check(ps.has("kw") and ps.has("g_%d" % int(0.5 * View.NG)) and not ps.has("g") and ps.has("c5_1"), "watering: the gun cart winds in, the tractor waits in the shed: %s" % str(ps))
	check(ps.has("w1_hoe_%d" % int(0.6 * View.JF)), "the hoer at work: %s" % str(ps))
	r = _parts("a_field_farm", fc["enemy near"])
	check((r[1] as Array).has("w0_i") and (r[1] as Array).has("w1_i") and (r[1] as Array).has("ms"), "stopped: workers idle, machines in the shed: %s" % str(r[1]))
	var gc := _glass_cases()
	r = _parts("a_greenhouse", gc["alone, picking"])
	ps = r[1]
	check_eq(String(r[0]), "b3", "Greenhouse draws its scene at the crop stage")
	var tq := int(0.5 * View.NT)
	check(ps.has("t0_pick_%d" % tq) and ps.has("u0_pick_%d_%d" % [tq, int(0.5 * View.NR)]) and ps.has("tw1") and ps.has("c") and ps.has("k_4"), "a lone picker rides trolley 0: %s" % str(ps))
	r = _parts("a_greenhouse", gc["full crew, cart out"])
	ps = r[1]
	tq = int(0.25 * View.NT)
	check(ps.has("u0_tend_%d_%d" % [tq, int(0.1 * View.NR)]) and ps.has("u1_tend_%d_%d" % [tq, int(0.6 * View.NR)]), "both trolley riders tend at their own phase: %s" % str(ps))
	check(ps.has("c_%d" % int(0.6 * View.NC)) and ps.has("k_1") and not ps.any(func(n): return String(n).begins_with("w2_")), "the runner pushes the cart; the full pallet starts again: %s" % str(ps))
	check(ps.has("w3_stack_%d" % int(0.9 * View.JF)), "the packer stacks: %s" % str(ps))
	r = _parts("a_greenhouse", gc["planting"])
	ps = r[1]
	check_eq(String(r[0]), "b0", "planting stage scene")
	check(ps.has("w0_plant_3") and ps.has("w1_plant_6") and ps.has("w2_carry_9") and ps.has("tw0") and ps.has("tw1"), "planters and the tray carrier on foot, trolleys parked: %s" % str(ps))


func test_farm12a_picker_matches_the_art() -> void:
	check(View.JF == FB.JF and View.NQ == FB.NQ and View.NL == FB.NL and View.NB == FB.NB and View.NR == FB.NR and View.NG == FB.NG
		and View.NT == FB.NT and View.NC == FB.NC and View.NFILL == FB.NFILL and View.FSMAX == FB.FSMAX and View.GSMAX == FB.GSMAX
		and View.BANDS == FB.BANDS, "picker frame counts match the models")
	check(View.QSTOP == FB.QSTOP and View.FIELD_JOBS == FB.FIELD_JOBS and View.GH_JOBS == FB.GH_JOBS, "harvest stops and on-foot jobs match the models")
	# band b (pass b / 2, half b % 2: 0 = r < 0) is passed by the transplanter at BAND_Q[b]: its hitch is past the half's far end
	for bnd in View.BANDS:
		var hp: Vector3 = FB.hitch_pose(View.BAND_Q[bnd], 0.8)[0]
		var pc: float = FB.PC[bnd / 2]
		var on_pass := absf(hp.x - pc) < 0.2
		var past := hp.y >= -0.05 if bnd % 2 == 0 else hp.y <= 0.05
		if bnd / 2 == 1:   # pass 1 runs to -r: its half 1 is passed at the middle, half 0 at the end
			past = hp.y <= 0.05 if bnd % 2 == 1 else hp.y <= -5.0
		elif bnd % 2 == 1:
			past = hp.y >= 4.6
		check(past or not on_pass, "band %d is behind the transplanter at pass frame %d (hitch %s)" % [bnd, View.BAND_Q[bnd], str(hp)])


func test_farm12a_every_state_on_disk() -> void:
	var man := _man()
	if not check(not man.is_empty(), "assets/art/g12_farm_a/manifest.json exists (run tools/art/g12_farm_bld_a.gd)"):
		return
	var bl: Dictionary = man.get("buildings", {})
	for id in SIZES:
		if not check(bl.has(id), "%s has art" % id):
			continue
		var e: Dictionary = bl[id]
		check_eq(int(e.get("size", 0)), int(SIZES[id]), "%s footprint" % id)
		var f12: Dictionary = e.get("f12", {})
		check(int(f12.get("jf", 0)) == View.JF and int(f12.get("nq", 0)) == View.NQ and int(f12.get("nl", 0)) == View.NL and int(f12.get("nb", 0)) == View.NB
			and int(f12.get("nr", 0)) == View.NR and int(f12.get("nt", 0)) == View.NT and int(f12.get("nc", 0)) == View.NC, "%s: frame counts as the picker" % id)
		var bases: Array = ["b"] if id == "a_field_farm" else ["b0", "b1", "b2", "b3"]
		var st: Dictionary = e.get("states", {})
		var missing: Array = []
		for f in 4:
			var names: Array = ["rot_%d" % f, "rot_%d_damaged" % f, "rot_%d_build_0" % f, "rot_%d_build_1" % f, "rot_%d_build_2" % f]
			for bn: String in bases:
				names.append("rot_%d_%s" % [f, bn])
			var part_names: Array = []
			for pr: Array in GENA.parts(id, f):
				part_names.append("rot_%d_%s" % [f, pr[0]])
			for nm: String in names + part_names:
				if not st.has(nm):
					missing.append(nm)
				elif part_names.has(nm) and not (st[nm] as Dictionary).has("dy"):
					missing.append(nm + " (no dy)")
		check(missing.is_empty(), "%s: every state on disk with its depth (missing %d: %s)" % [id, missing.size(), str(missing.slice(0, 6))])
	# every part name the picker can give exists
	for def: String in SIZES:
		var cases := _field_cases() if def == "a_field_farm" else _glass_cases()
		for k in cases:
			var r := _parts(def, cases[k])
			for nm: String in r[1]:
				for f in 4:
					check((bl.get(def, {}).get("states", {}) as Dictionary).has("rot_%d_%s" % [f, nm]), "%s %s: state rot_%d_%s" % [def, k, f, nm])


func test_farm12a_clearance_and_motion() -> void:
	for id in SIZES:
		var c := FB.clear(id)
		check_eq(int(c.fail), 0, "%s: no moving part passes through the scene (worst gap %.3f m at %s)" % [id, c.worst, c.at])
		var m := FB.motion(id)
		check_eq(int(m.fail), 0, "%s: smooth frame steps (machine %.2f m, hand %.2f m, turn %.1f deg)" % [id, m.mach, m.hand, m.turn])
