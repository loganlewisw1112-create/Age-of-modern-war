extends RefCounted
## G12 farms (farm12gb, 2026-12-07): what the Container Grow Lab and the Vertical Grow Tower show from the sim's f12
## state (contract: board fact farm12.contract; sim/systems/farm12.gd, content/g12/defs_g12_farm.json). Art:
## assets/art/g12_farm_b (tools/art/g12_farm_bld_b.gd). The building draws its working scene (state rot_<f>_b; the
## Tower with its grow lights off rot_<f>_bo) and then each part as a cropped state with its own pivot, at the
## building's depth plus the state's "dy" (pixels below the pivot), never before the scene. Part names:
##   Lab (container c = bed c, slots 2c grower and 2c+1 packer): l<c> lit, c<c>_<m> cart crate fill, k<c>_<n> stack,
##     j<c>_<q> pallet jack trip (its driver drawn with it), dr cold store doors open, g<c>_<job>_<j> / g<c>_i grower,
##     p<c>_<j> / p<c>_i packer. A container with nobody in it, or no power, stands dark (no l<c>).
##   Tower: m<q> / mr tray lift (parked unless the lift runs), ts<q> / th<q> line trays, f_<m> crate being filled,
##     h_<q> the seeder carrying a full crate, k_<n> stack, t<k>_<job>_<j> / t<k>_i workers. Below 2 workers or
##     without power the Tower stands idle: lights off (rot_<f>_bo), lift parked, no line trays.
## Snapshot (sim thread, land on): per building [slots, beds, why, on, per slot (present, ph*1000 or -1000, job),
##   per bed (on, stage, fill, max, mv*1000 or -1000, store, smax, machine state, machine p*1000)].
const RenderSnap = preload("res://sim/render_snap.gd")

const KEY := "farm12b"
const DEFS := {"a_container_lab": true, "a_grow_tower": true}
const JF := 12          # frames of a job loop (tools/art/g12_farm_bld_models_b.gd JF)
const NFL := 40         # tray lift frames per cycle, up 0..UP_N-1, down UP_N..NFL-1
const UP_N := 22
const NJ := 32          # pallet jack frames per trip
const NFILL := 5
const SMAX := 8
const HM_N := 10
const JOBS := ["", "plant", "tend", "cut", "pack", "seed", "drive", "carry", "hoe", "store", "pick", "run", "stack"]
const MST := ["", "rest", "jack", "park", "up", "down", "wait", "shed", "water", "harvest", "lift", "cart", "pick"]
const WHY := ["", "crew", "power", "winter", "enemy"]
const LAB_JOBS := ["plant", "tend", "cut"]
const TOWER_SLOT_JOBS := [["seed", "tend", "pack"], ["tend", "cut"]]
static var _registered := false


static func register() -> void:
	if _registered:
		return
	_registered = true
	# A method callable on this script, not a lambda: a lambda kept in RenderSnap's static table outlives this
	# script at engine exit and crashed Godot on quit (rc 139) when the sim tests ran in the same process.
	RenderSnap.register_g71(KEY, Callable(load("res://presentation/view/farm12_view_b.gd"), "snap"))


static func _code(list: Array, s: String) -> int:
	var i := list.find(s)
	return maxi(i, 0)


static func snap(w, sn: Dictionary) -> Dictionary:
	var out := {}
	if not bool(w.cfg.get("land", false)):
		return out
	var st: Dictionary = sn.get("statics", {})
	for id in st:
		if not DEFS.has(String((st[id] as Dictionary).get("def", ""))):
			continue
		var e = w.entities.get(id)
		if not (e is Dictionary):
			continue
		var t = (e as Dictionary).get("f12")
		if not (t is Dictionary):
			continue
		var ws: Array = t.get("w", [])
		var ph: Array = t.get("ph", [])
		var jb: Array = t.get("job", [])
		var bd: Array = t.get("bd", [])
		var a := PackedInt32Array([ws.size(), bd.size(), _code(WHY, String(t.get("why", ""))), int(t.get("on", 0))])
		for i in ws.size():
			var p := float(ph[i]) if i < ph.size() else -1.0
			a.append_array([1 if int(ws[i]) >= 0 else 0, int(p * 1000.0) if p >= 0.0 else -1000, _code(JOBS, String(jb[i]) if i < jb.size() else "")])
		for b in bd:
			var d: Dictionary = b if b is Dictionary else {}
			var mv := float(d.get("mv", -1.0))
			var m: Dictionary = d.get("m", {}) if d.get("m", {}) is Dictionary else {}
			a.append_array([int(d.get("on", 0)), int(d.get("stage", 0)), int(d.get("fill", 0)), int(d.get("max", 1)),
				int(mv * 1000.0) if mv >= 0.0 else -1000, int(d.get("store", 0)), int(d.get("smax", SMAX)),
				_code(MST, String(m.get("st", ""))), int(float(m.get("p", 0.0)) * 1000.0)])
		out[id] = a
	return out


static func _snap_of(id: int, e: Dictionary, sn: Dictionary):
	if not DEFS.has(String(e.get("def", ""))):
		return null
	register()
	if not bool(e.get("built", true)) or float(e.get("hp", 1.0)) < 0.5:
		return null
	var g = (sn.get("g71", {}) as Dictionary).get(KEY)
	if not (g is Dictionary):
		return null
	return (g as Dictionary).get(id)


## Slot s of a snapshot: [present, phase (-1 none), job].
static func _slot(v: PackedInt32Array, s: int) -> Array:
	if s < 0 or s >= v[0]:
		return [false, -1.0, ""]
	var o := 4 + s * 3
	var j := v[o + 2]
	return [v[o] == 1, float(v[o + 1]) / 1000.0 if v[o + 1] >= 0 else -1.0, String(JOBS[j]) if j < JOBS.size() else ""]


## Bed b: {on, stage, fill, max, mv, store, smax, st, p}.
static func _bed(v: PackedInt32Array, b: int) -> Dictionary:
	var o := 4 + v[0] * 3 + b * 9
	if b >= v[1] or o + 8 >= v.size():
		return {"on": 0, "stage": 0, "fill": 0, "max": 1, "mv": -1.0, "store": 0, "smax": SMAX, "st": "", "p": 0.0}
	return {"on": v[o], "stage": v[o + 1], "fill": v[o + 2], "max": maxi(1, v[o + 3]), "mv": float(v[o + 4]) / 1000.0 if v[o + 4] >= 0 else -1.0,
		"store": v[o + 5], "smax": maxi(1, v[o + 6]), "st": String(MST[v[o + 7]]) if v[o + 7] < MST.size() else "", "p": float(v[o + 8]) / 1000.0}


static func _tower_lit(v: PackedInt32Array) -> bool:
	var n := 0
	for s in v[0]:
		if bool(_slot(v, s)[0]):
			n += 1
	return n >= 2 and String(WHY[v[2]] if v[2] < WHY.size() else "") != "power"


## The base state's appearance: "b" (the working scene), "bo" (Tower idle, lights off), or "" (the closed building:
## land off, under construction, or damaged under half health).
static func appearance(id: int, e: Dictionary, sn: Dictionary) -> String:
	var v = _snap_of(id, e, sn)
	if v == null:
		return ""
	if String(e.get("def", "")) == "a_grow_tower" and not _tower_lit(v):
		return "bo"
	return "b"


static func _frame(ph: float, n: int) -> int:
	return posmod(int(floor(ph * float(n))), n)


static func _count(x: int, mx: int, n: int) -> int:
	return clampi(int(round(float(x) * float(n) / float(maxi(1, mx)))), 0, n)


## The parts to draw over the base: [[appearance, false], ...] (the second field matches the timber view's "front"
## flag; farm parts never need it). Empty when the base is the closed building.
static func parts(id: int, e: Dictionary, sn: Dictionary) -> Array:
	var v = _snap_of(id, e, sn)
	if v == null:
		return []
	var out: Array = []
	var power := String(WHY[v[2]] if v[2] < WHY.size() else "") == "power"
	if String(e.get("def", "")) == "a_container_lab":
		var any_jack := false
		for c in 3:
			var g := _slot(v, c * 2)
			var p := _slot(v, c * 2 + 1)
			var b := _bed(v, c)
			var lit := (bool(g[0]) or bool(p[0])) and not power
			if lit:
				out.append(["l%d" % c, false])
				out.append(["c%d_%d" % [c, _count(int(b.fill), int(b.max), NFILL - 1)], false])
			var jack := String(b.st) == "jack" and (bool(g[0]) or bool(p[0]))   # never a jack driver in an empty container (rev12a)
			if jack:
				any_jack = true
				out.append(["j%d_%d" % [c, clampi(int(float(b.p) * NJ), 0, NJ - 1)], false])
			else:
				out.append(["k%d_%d" % [c, _count(int(b.store), int(b.smax), SMAX)], false])
			var driver := c * 2 + 1 if bool(p[0]) else c * 2
			for s in [c * 2, c * 2 + 1]:
				var sl: Array = g if s == c * 2 else p
				if not bool(sl[0]) or (jack and s == driver):
					continue
				var job := String(sl[2])
				var ph := float(sl[1])
				var spot := "g" if s == c * 2 else "p"
				if ph >= 0.0 and job == "pack" and (spot == "p" or not bool(p[0])):
					out.append(["p%d_%d" % [c, _frame(ph, JF)], false])
				elif ph >= 0.0 and LAB_JOBS.has(job) and (spot == "g" or not bool(g[0])):
					out.append(["g%d_%s_%d" % [c, job, _frame(ph, JF)], false])
				else:
					out.append(["%s%d_i" % [spot, c], false])
		if any_jack:
			out.append(["dr", false])
		return out
	var b := _bed(v, 0)
	var run := _tower_lit(v) and (String(b.st) == "up" or String(b.st) == "down")
	var q := -1
	if run:
		q = clampi(int(float(b.p) * UP_N), 0, UP_N - 1) if String(b.st) == "up" else UP_N + clampi(int(float(b.p) * (NFL - UP_N)), 0, NFL - UP_N - 1)
	out.append(["mr" if q < 0 else "m%d" % q, false])
	if q >= 0:
		if q <= 3 or q >= 6:
			out.append(["ts%d" % q, false])
		if q <= 29:
			out.append(["th%d" % q, false])
	var carrying := float(b.mv) >= 0.0 and bool(_slot(v, 0)[0])   # the seeder carries; never drawn when slot 0 is empty (rev12a)
	if carrying:
		out.append(["h_%d" % clampi(int(float(b.mv) * HM_N), 0, HM_N - 1), false])
	else:
		out.append(["f_%d" % _count(int(b.fill), int(b.max), NFILL - 1), false])
	out.append(["k_%d" % _count(int(b.store), int(b.smax), SMAX), false])
	for k in mini(2, v[0]):
		var sl := _slot(v, k)
		if not bool(sl[0]) or (carrying and k == 0):
			continue
		var job := String(sl[2])
		if float(sl[1]) >= 0.0 and (TOWER_SLOT_JOBS[k] as Array).has(job):
			out.append(["t%d_%s_%d" % [k, job, _frame(float(sl[1]), JF)], false])
		else:
			out.append(["t%d_i" % k, false])
	return out
