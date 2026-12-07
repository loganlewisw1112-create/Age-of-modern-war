extends RefCounted
## G12 farms (farm12ga, 2026-12-07): what the Field Farm and the Greenhouse show from the sim's f12 state (contract:
## board fact farm12.contract; sim/systems/farm12.gd, content/g12/defs_g12_farm.json). Art: assets/art/g12_farm_a
## (tools/art/g12_farm_bld_a.gd, models tools/art/g12_farm_bld_models_a.gd). The building draws its working scene
## (Field rot_<f>_b; Greenhouse rot_<f>_b<stage>, crop stage 0..3) and then each part as a cropped state with its own
## pivot, at the building's depth plus the state's "dy" (pixels below the pivot), never before the scene. Part names:
##   Field: c<b>_<c> crop band b (0..5: pass b/2, half b%2) at picture c (0 seedling, 1 young, 2 growing, 3 ripe,
##     4 cut), k_<q> tractor at pass frame q, p_<q> transplanter, r<seat>_<q>_<j> its two riders (slots 1 and 3),
##     t_<q> harvest trailer, tk_<q>_<j> its packer (slot 2), ms / kw tractor and implements in the shed (kw: driver
##     in, watering), ip / it transplanter / trailer parked, g / g_<q> rain gun cart parked / wound in, kl<n>_<m> /
##     kb<n>_<m> bin trip out to stack place n / back to the trailer, f_<m> hand-filled bin, s_<n> cold store stack,
##     w<k>_<job>_<j> / w<k>_i workers on foot.
##   Greenhouse: tw<k> trolley k waiting, t<k>_<job>_<q> trolley on its path, u<k>_<job>_<q>_<j> its rider, c / c_<q>
##     crate cart parked / on its trip (its pusher in it), k_<n> pallet stack, w<k>_<job>_<j> / w<k>_i workers on foot.
## A worker working alone uses slot 0's pictures. Stopped workers (no phase) stand idle at their spots.
## Snapshot (sim thread, land on): per building [slots, beds, why, on, per slot (present, ph*1000 or -1000, job),
##   per bed (on, stage, fill, max, mv*1000 or -1000, store, smax, machine state, machine p*1000, gp*1000)].
const RenderSnap = preload("res://sim/render_snap.gd")

const KEY := "farm12a"
const DEFS := {"a_field_farm": true, "a_greenhouse": true}
const JF := 12          # frames of a job loop (tools/art/g12_farm_bld_models_a.gd JF)
const NQ := 40          # tractor frames along the three passes
const NL := 32          # bin trip out frames
const NB := 30          # bin trip back frames
const NR := 6           # riders' and packer's work loop frames
const NG := 16          # rain gun cart frames
const NT := 20          # greenhouse trolley frames
const NC := 16          # crate cart trip frames
const NFILL := 5
const FSMAX := 6
const GSMAX := 8
const BANDS := 6
const BINS := 6         # bins cut in one harvest (sim items)
const QSTOP := [0, 17, 19, 21, 23, 32, 39]     # harvest: bin i fills while the tractor drives QSTOP[i]..QSTOP[i+1]
const BAND_Q := [5, 10, 25, 20, 35, 39]        # pass frame at which the rig has passed crop band b
const BED_N := 10
const JOBS := ["", "plant", "tend", "cut", "pack", "seed", "drive", "carry", "hoe", "store", "pick", "run", "stack"]
const MST := ["", "shed", "plant", "water", "harvest", "lift", "wait", "tend", "pick", "cart"]
const WHY := ["", "crew", "power", "winter", "enemy"]
const FIELD_JOBS := [["plant", "hoe", "cut"], ["hoe", "cut"], ["carry", "hoe"], ["hoe", "cut"], ["store"],
	["carry", "hoe", "cut"], ["carry", "hoe", "cut"], ["carry", "hoe", "cut"]]
const GH_JOBS := [["plant"], ["plant"], ["carry", "run"], ["stack"]]
static var _registered := false


static func register() -> void:
	if _registered:
		return
	_registered = true
	# a method callable on this script, not a lambda (a lambda in RenderSnap's static table crashed Godot at exit)
	RenderSnap.register_g71(KEY, Callable(load("res://presentation/view/farm12_view_a.gd"), "snap"))


static func _code(list: Array, s: String) -> int:
	return maxi(list.find(s), 0)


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
				int(mv * 1000.0) if mv >= 0.0 else -1000, int(d.get("store", 0)), int(d.get("smax", 1)),
				_code(MST, String(m.get("st", ""))), int(float(m.get("p", 0.0)) * 1000.0), int(float(d.get("gp", 0.0)) * 1000.0)])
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


## Bed b: {on, stage, fill, max, mv, store, smax, st, p, gp}.
static func _bed(v: PackedInt32Array, b: int) -> Dictionary:
	var o := 4 + v[0] * 3 + b * BED_N
	if b >= v[1] or o + BED_N - 1 >= v.size():
		return {"on": 0, "stage": 0, "fill": 0, "max": 1, "mv": -1.0, "store": 0, "smax": 1, "st": "", "p": 0.0, "gp": 0.0}
	return {"on": v[o], "stage": clampi(v[o + 1], 0, 3), "fill": v[o + 2], "max": maxi(1, v[o + 3]),
		"mv": float(v[o + 4]) / 1000.0 if v[o + 4] >= 0 else -1.0, "store": v[o + 5], "smax": maxi(1, v[o + 6]),
		"st": String(MST[v[o + 7]]) if v[o + 7] < MST.size() else "", "p": float(v[o + 8]) / 1000.0,
		"gp": clampf(float(v[o + 9]) / 1000.0, 0.0, 0.999)}


static func _present(v: PackedInt32Array) -> int:
	var n := 0
	for s in v[0]:
		if bool(_slot(v, s)[0]):
			n += 1
	return n


## The base state's appearance: "b" (Field working scene), "b0".."b3" (Greenhouse working scene at its crop stage),
## or "" (the closed building: land off, under construction, or damaged under half health).
static func appearance(id: int, e: Dictionary, sn: Dictionary) -> String:
	var v = _snap_of(id, e, sn)
	if v == null:
		return ""
	if String(e.get("def", "")) == "a_greenhouse":
		return "b%d" % int(_bed(v, 0).stage)
	return "b"


static func _frame(ph: float, n: int) -> int:
	return posmod(int(floor(ph * float(n))), n)


static func _count(x: int, mx: int, n: int) -> int:
	return clampi(int(round(float(x) * float(n) / float(maxi(1, mx)))), 0, n)


## The parts to draw over the base: [[state, false], ...] (the second field matches the timber view's "front" flag;
## farm parts never need it). Empty when the base is the closed building.
static func parts(id: int, e: Dictionary, sn: Dictionary) -> Array:
	var v = _snap_of(id, e, sn)
	if v == null:
		return []
	var names: Array = _field(v) if String(e.get("def", "")) == "a_field_farm" else _glass(v)
	return names.map(func(n): return [n, false])


## Field Farm parts: the crop bands, the rig (or the machines in the shed), the gun cart, the bins and the crew.
static func _field(v: PackedInt32Array) -> Array:
	var out: Array = []
	var b := _bed(v, 0)
	var stage := int(b.stage)
	var st := String(b.st)
	var gp := float(b.gp)
	var alone := _present(v) == 1
	var q := -1           # the rig's pass frame (planting, harvest, and the trailer's stop during a bin trip)
	var rig: Array = []   # the rig's parts, drawn after the bands
	var tq := -1          # pass frame of the trailer (packer)
	if st == "plant":
		q = clampi(int(gp * NQ), 0, NQ - 1)
		rig.append_array(["k_%d" % q, "p_%d" % q, "it"])
	elif st == "harvest":
		var i := clampi(int(gp * BINS), 0, BINS - 1)
		var u := gp * BINS - float(i)
		if i == 0:
			q = QSTOP[0] + int(float(QSTOP[1] - QSTOP[0]) * u)
			rig.append("k_%d" % q)
		elif u < 0.8:
			# the tractor comes back from the stack to the trailer it left at its stop
			q = QSTOP[i]
			rig.append("kb%d_%d" % [i - 1, 0 if u < 0.4 else clampi(int((u - 0.4) / 0.4 * NB), 0, NB - 1)])
		else:
			q = mini(QSTOP[i] + int(float(QSTOP[i + 1] - QSTOP[i]) * (u - 0.8) / 0.2), QSTOP[i + 1])
			rig.append("k_%d" % q)
		q = clampi(q, 0, NQ - 1)
		tq = q
		rig.append_array(["t_%d" % q, "ip"])
	elif st == "lift":
		var n := int(b.store) % FSMAX
		rig.append("kl%d_%d" % [n, clampi(int(float(b.p) * NL), 0, NL - 1)])
		tq = QSTOP[n + 1]
		rig.append_array(["t_%d" % tq, "ip"])
		if stage == 3:
			q = tq
	elif st == "water":
		rig.append_array(["kw", "g_%d" % clampi(int(gp * NG), 0, NG - 1)])
	else:
		rig.append("ms")
	for bnd in BANDS:
		var by_rig: bool = q >= BAND_Q[bnd]
		var by_hand := int(gp * BANDS) > bnd
		match stage:
			0:
				if (by_rig if st == "plant" else by_hand):
					out.append("c%d_0" % bnd)
			1, 2:
				out.append("c%d_%d" % [bnd, stage])
			3:
				out.append("c%d_%d" % [bnd, 4 if (by_rig if q >= 0 else by_hand) else 3])
	out.append_array(rig)
	if st != "water":
		out.append("g")
	if stage == 3 and st == "shed":
		out.append("f_%d" % _count(int(b.fill), int(b.max), NFILL - 1))
	out.append("s_%d" % clampi(int(b.store) % FSMAX if st == "lift" else int(b.store), 0, FSMAX))
	for s in v[0]:
		var sl := _slot(v, s)
		if not bool(sl[0]):
			continue
		var k := 0 if alone else clampi(s, 0, 7)
		var ph := float(sl[1])
		var job := String(sl[2])
		if ph < 0.0 or job == "":
			out.append("w%d_i" % k)
		elif job == "drive":
			continue   # in the tractor's cab (or the parked tractor while watering)
		elif job == "plant" and st == "plant" and (s == 1 or s == 3):
			out.append("r%d_%d_%d" % [0 if s == 1 else 1, q, _frame(ph, NR)])
		elif job == "plant" and (s == 1 or s == 3) and not alone:
			out.append("w%d_hoe_%d" % [k, _frame(ph, JF)])   # G12 review (rev12a): the planters work the rows while the last bin goes in
		elif job == "pack" and tq >= 0:
			out.append("tk_%d_%d" % [tq, _frame(ph, NR)])
		elif (FIELD_JOBS[k] as Array).has(job):
			out.append("w%d_%s_%d" % [k, job, _frame(ph, JF)])
		else:
			out.append("w%d_i" % k)
	return out


## Greenhouse parts: the two pipe-rail trolleys (riding workers), the crate cart, the pallet stack and the crew on foot.
static func _glass(v: PackedInt32Array) -> Array:
	var out: Array = []
	var b := _bed(v, 0)
	var alone := _present(v) == 1
	var q := clampi(int(float(b.gp) * NT), 0, NT - 1)
	var mv := float(b.mv)
	var used := [false, false]
	var pushing := false
	var foot: Array = []
	for s in v[0]:
		var sl := _slot(v, s)
		if not bool(sl[0]):
			continue
		var k := 0 if alone else clampi(s, 0, 3)
		var ph := float(sl[1])
		var job := String(sl[2])
		if ph < 0.0 or job == "":
			foot.append("w%d_i" % k)
		elif (job == "tend" and k <= 1) or (job == "pick" and k == 0):
			used[k] = true
			out.append_array(["t%d_%s_%d" % [k, job, q], "u%d_%s_%d_%d" % [k, job, q, _frame(ph, NR)]])
		elif k == 2 and mv >= 0.0 and (job == "run" or job == "carry"):
			pushing = true   # pushes the crate cart (drawn with it)
		elif (GH_JOBS[k] as Array).has(job):
			foot.append("w%d_%s_%d" % [k, job, _frame(ph, JF)])
		else:
			foot.append("w%d_i" % k)
	for k in 2:
		if not bool(used[k]):
			out.append("tw%d" % k)
	out.append("c_%d" % clampi(int(mv * NC), 0, NC - 1) if pushing else "c")
	var n := int(b.store)
	if pushing and mv >= 0.5:   # the crate is on the pallet from the middle of the trip
		n = 1 if n >= int(b.smax) else n + 1
	out.append("k_%d" % clampi(n, 0, GSMAX))
	out.append_array(foot)
	return out
