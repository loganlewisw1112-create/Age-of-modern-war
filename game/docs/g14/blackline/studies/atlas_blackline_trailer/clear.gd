extends SceneTree
## Writes named groups of the trailer model as triangles, for clear.py. Godot --headless --path <game> -s clear.gd -- <out.bin>
const R = preload("../blackline_study/rig.gd")
const K = preload("../blackline_study/veh_kit.gd")
const U = preload("../blackline_study/support.gd")
const Q = preload("../blackline_study/clips/zz_mastodon.gd")
const Z = preload("../blackline_study/clips/zz_boxtrailer.gd")
const X = preload("trailer.gd")
const N = preload("ring_gun.gd")
const D = preload("mechanic.gd")
const M = R.M
var fo: FileAccess
var T: Dictionary
var shard := 0
var shards := 1
var count := 0
var only := ""
var cache := {}
func mine(name: String) -> bool:
	count += 1
	return count % shards == shard and (only == "" or Array(only.split(",")).any(func(q): return name.begins_with(q)))
func raw(name: String, v: PackedVector3Array) -> void:
	var b := name.to_utf8_buffer()
	fo.store_32(b.size()); fo.store_buffer(b); fo.store_32(v.size() * 3); fo.store_buffer(v.to_byte_array())
func tris(S: Array) -> PackedVector3Array:
	var v := PackedVector3Array()
	for p in S:
		for fc in p.f:
			var w: Array = fc.w
			for i in range(1, w.size() - 1):
				v.push_back(w[0])
				v.push_back(w[i])
				v.push_back(w[i + 1])
	return v
func grp(name: String, f: Callable) -> void:
	if not mine(name):
		return
	var S: Array = []
	f.call(S)
	raw(name, tris(S))
func _init() -> void:
	T = M.pose(Vector2.ZERO, 0.0)
	fo = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	var a := OS.get_cmdline_user_args()
	shard = int(a[1])
	shards = int(a[2])
	only = a[3] if a.size() > 3 else ""
	groups()
	print("CLEAR OK")
	quit(0)
const PM = preload("../blackline_study/clips/pair_move.gd")
const P = preload("../blackline_study/pairmove.gd")
const Y = preload("ht90.gd")
const V = preload("flight.gd")
const LIFT := 0.045      # walking robots are lifted 4.5 cm (the light strips on the floor stand 1.8 cm high), so that standing on the floor does not count as touching
func up(p: Dictionary) -> Dictionary:
	var r: Transform3D = p.root
	p["root"] = Transform3D(r.basis, r.origin + Vector3(0, 0, LIFT))
	return p
func above(S: Array, z: float) -> Array:
	var o: Array = []
	for p in S:
		o.append({"f": p.f.filter(func(fc): return Array(fc.w).all(func(w): return w.z > z))})
	return o
func hv(b: float, at: Transform3D) -> Dictionary:
	var p: Dictionary = P.k_cqb(b)
	p["rifle"] = false
	p["hr"] = {"p": Vector3(0, 0, 1), "x": Vector3(1, 0, 0), "z": Vector3(0, 0, 1)}
	p.merge({"fl": P.CL.s, "fr": P.CR.s, "flyaw": P.CL.y, "fryaw": P.CR.y})
	p = P.carbine(R.full(p), P.LOW, 0.0)
	p["lh"] = P.sg_l(p.sg)
	p["rh"] = P.sg_r(p.sg)
	p["root"] = at
	return up(p)
func mech(name: String, q: Dictionary) -> void:
	if float(q.reach) > 0.0:
		grp(name, func(S): V.draw(S, T, q))
		return
	if not mine(name):
		return
	var k := str([q.fan, snappedf(q.tuck, 0.001), q.arm, q.get("tl"), q.get("tr")])      # same shape, new place
	if not cache.has(k):
		var c := q.duplicate()
		c.p = Vector3.ZERO
		c.yaw = 0.0
		var S: Array = []
		V.draw(S, T, c)
		cache[k] = tris(S)
	raw(name, Transform3D(Basis(Vector3(0, 0, 1), q.yaw), q.p) * (cache[k] as PackedVector3Array))
func groups() -> void:
	# fixed things
	grp("box_shut", func(S): X.trailer(S, T, {"nolift": true}))
	grp("box_open", func(S): X.trailer(S, T, {"nolift": true, "ramp": 1.0, "door": 1.0, "gun": 1.0, "smoke": 1.0, "clamp": 0.0, "clamp2": 0.0}))
	# in service: the ramp, doors and hatch open, the empty docks of the pair have shut their clamps again
	grp("box_use", func(S): X.trailer(S, T, {"nolift": true, "ramp": 1.0, "door": 1.0, "gun": 1.0, "smoke": 1.0, "clamp": 0.0, "clamp2": 1.0}))
	for i in 4:
		var o := (i + 1) * 0.2
		grp("box_mid%d" % i, func(S): X.trailer(S, T, {"nolift": true, "ramp": o, "door": o, "gun": 0.0, "clamp": 1.0, "clamp2": 1.0}))
	grp("walls", func(S):
		for q: float in [-X.IW, X.IW]:
			X.L.bx(M.part(S, 0), T, -8.2, 8.1, minf(q, q * 1.02), maxf(q, q * 1.02), X.FL, X.CE, X.C.rp(X.C.DARK)))
	for i in 24:
		grp("bot%d" % i, func(S):
			var p := K.rack_pose([0.0, 0.03, -0.02, 0.02][i % 4])
			p["root"] = X.dock(i)
			R.build(S, T, p))
	grp("pair_heavy", func(S): Z.pair(S, T, 1))
	grp("pair_spotter", func(S): Z.pair(S, T, 2))
	grp("dock_heavy", func(S): X.C._dock(S, T, X.HD, PI, 0.53, 1.98, true, 1.0))
	grp("dock_spotter", func(S): X.C._dock(S, T, X.SD, PI, 0.45, 1.72, false, 1.0))
	grp("store_gun", func(S): Z.gun_halves(S, T))
	grp("store_charge", func(S): Z.charges(S, T))
	grp("store_arm", func(S): Z.spares(S, T))
	for s: float in [-1.0, 1.0]:
		grp("clips_%s" % ("l" if s < 0 else "r"), func(S): X._mag_racks(S, T, s))
	grp("shop", func(S): X._workshop(S, T, 1.0))
	grp("front_l", func(S): X._front_stores(S, T, -1.0, {"shutter": 0.0}))
	grp("front_open", func(S): X._front_stores(S, T, -1.0, {"shutter": 1.0}))
	grp("front_r", func(S): X._front_stores(S, T, 1.0, {}))
	for s: float in [-1.0, 1.0]:
		grp("view_%s" % ("l" if s < 0 else "r"), func(S): X._screen(S, T, s, Vector3(X.MX, s * X.IW, X.FL + 2.13), 0.74, 0.36, 2, 2))
	for s: float in [-1.0, 1.0]:
		mech("home_%s" % ("l" if s < 0 else "r"), V.home(s))
	# the roof gun and its lift through the whole rise, in 2 % steps, then all round
	for i in 51:
		grp("rise%02d" % i, func(S): N.station(S, T, {"gun": i / 50.0}, i / 50.0))
	for i in 24:
		grp("spin%02d" % i, func(S): N.station(S, T, {"gun": 1.0, "gyaw": TAU * i / 24.0}, 1.0))
		var a := {"gun": 1.0, "gyaw": TAU * i / 24.0}
		grp("gunner%02d" % i, func(S): R.build(S, T, N.gunner(T, a)))
	for i in 11:
		grp("lids%02d" % i, func(S): N.lids(S, T, i / 50.0))
	grp("roof", func(S): X._roof(S, T, 1.0, 1.0))
	# the mechanics' flights
	for s: float in [-1.0, 1.0]:
		var n := "l" if s < 0 else "r"
		var g := V.launch(s)
		for i in g.size():
			mech("launch_%s%02d" % [n, i], g[i])
		var k := 0
		for q: Dictionary in V.aft(s):
			mech("aft_%s%03d" % [n, k], q)
			k += 1
		k = 0
		for q: Dictionary in V.fore(s):
			mech("fore_%s%03d" % [n, k], q)
			k += 1
		k = 0
		for q: Dictionary in V.turn(s):
			mech("turn_%s%02d" % [n, k], q)
			k += 1
		k = 0
		for q: Dictionary in V.pass_by(s):
			mech("pass%02d_%s" % [k, n], q)
			k += 1
		for i in 12:
			mech("mend_%s%02d" % [n, i], V.mend(i + (0 if s < 0 else 12)))
	grp("same_a", func(S): V.draw(S, T, V.service(1.0)))      # proves the moved copy equals the drawn one
	mech("same_b", V.service(1.0))
	mech("service_l", V.service(-1.0))
	mech("service_r", V.service(1.0))
	# robots on the move
	for i in 24:
		if i % 12 in [0, 5, 11]:
			for j in 5:
				grp("step%02d_%d" % [i, j], func(S):
					var p := K.rack_pose(0.0)
					var r := X.dock(i)
					p["root"] = Transform3D(r.basis, r.origin + r.basis.x * (0.10 + 0.16 * j))
					R.build(S, T, up(p)))
	for i in 30:
		var x := 6.6 - i * 0.5
		grp("walk%02d" % i, func(S): R.build(S, T, up(Z.walker(x, 0.0, 1.0 if i % 2 else -1.0, 0.0, X.FL))))
		if x < 4.8:
			grp("hwalk%02d" % i, func(S): U.heavy(S, T, hv(1.0 if i % 2 else 0.0, K.at(Vector3(x, 0, X.FL), PI)), {}))
		grp("side%02d" % i, func(S): R.build(S, T, up(Z.walker(minf(x, 4.4), -0.72, 1.0 if i % 2 else -1.0, 0.0, X.FL))))
	for i in 5:
		var x := -8.0 - i * 0.6
		grp("hramp%d" % i, func(S): U.heavy(S, T, hv(1.0, K.at(Vector3(x, 0, maxf(X.ramp_z(x - 0.35), X.ramp_z(x + 0.35))), PI)), {}))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			grp("door_%s%d" % ["l" if s < 0 else "r", i], func(S): R.build(S, T, up(Z.walker(4.98, s * (0.3 + i * 0.25), 1.0 if i % 2 else -1.0, 0.0, X.FL + (0.08 if i > 4 else 0.0), s * PI / 2))))
	for i in 6:      # the gunner walks in under the raised ring and steps up on the platform
		grp("board%d" % i, func(S):
			var p: Dictionary = Z.walker(5.2 + i * 0.36, 0.0, 1.0 if i % 2 else -1.0, 0.0, X.FL if i < 4 else X.FL + 0.13, 0.0)
			p["rifle"] = false      # its rifle stays in its dock
			R.build(S, T, up(p)))
	# the pair clear of their docks (the dock's own yoke and clamps are the approved Mastodon ones); feet are left out, they step over the 9 cm shoe
	for i in range(1, 7):
		grp("leave_h%d" % i, func(S):
			var q: Array = []
			U.heavy(q, T, hv(1.0, K.at(X.HD + Vector3(-0.05 - i * 0.3, i * 0.16, 0), PI)), {})
			S.append_array(above(q, X.FL + 0.16)))
		grp("leave_s%d" % i, func(S):
			var p: Dictionary = Z.walker(0.0, 0.0, 1.0 if i % 2 else -1.0, 0.0, X.FL)
			p["root"] = K.at(X.SD + Vector3(-0.05 - i * 0.3, -i * 0.16, 0), PI)
			var q: Array = []
			U.spotter(q, T, up(p), {})
			S.append_array(above(q, X.FL + 0.16)))
	grp("up_empty", func(S): N.station(S, T, {"gun": 0.75}, 0.75))
	grp("up_full", func(S): N.station(S, T, {"gun": 1.0}, 1.0))
	# truck turning under the nose
	grp("nose", func(S): S.append_array(above(func_box(), 1.72)))
	for i in 7:
		grp("cab%d" % i, func(S):
			var C := M.sub(M.sub(T, Vector3(X.KX, 0, 0), deg_to_rad(i * 15.0)), Vector3(-Y.HX, 0, 0))
			var q: Array = []
			Y.tractor(q, C, {})
			S.append_array(above(q, 1.60)))
func func_box() -> Array:
	var S: Array = []
	X.trailer(S, T, {"nolift": true})
	return S
