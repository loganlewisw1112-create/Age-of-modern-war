extends RefCounted
## Test only: heavy and spotter of night_unload without the van.
const U = preload("night_unload.gd")
const R = U.R
const P = U.P
const M = R.M
const LEN := 10.4
static func info() -> Dictionary:
	return {"title": "test", "len": LEN, "loop": false, "cw": 64, "ch": 56, "px": 0.5, "py": 0.72, "K": 14}
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var h := U.heavy(t)
	P.heavy(S, T, h, U.heavy_o(t))
	if t < U.T_JOIN:
		var n: int = S.size()
		U.H.rifle(S, U.B.fx(T, h._bar.p, h._bar.x, h._bar.z), {"only": "barrel"})
		R._move(S, n, S.size(), h.root)
	R._move(S, 0, S.size(), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	var n: int = S.size()
	P.spotter(S, T, U.spotter(t), U.spot_o(t))
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, Vector3(-0.8, -0.3, 0)))
	if t < 4.0:      # sill, step and lintel of the left door, thin lines only
		var p := M.part(S, 9)
		for z: float in [0.70, 2.44]:
			M.dline(p, T, Vector3(0.16, -0.85, z), Vector3(1.40, -0.85, z), Color(1, 0.8, 0.2))
		M.dline(p, T, Vector3(0.24, -1.14, 0.40), Vector3(1.32, -1.14, 0.40), Color(1, 0.8, 0.2))
static func dbg() -> void:
	clearance()
	var o := {}
	var t := 2.6
	var y := {}
	while t < 10.4:
		var h := U.heavy(t)
		var p := h.duplicate()
		p.erase("root")
		var q := {"jaw": 1.0}
		P.U.heavy([], M.pose(Vector2.ZERO, 0.0), p, q)
		if q.reach_l > 1.0 or q.reach_r > 1.0:
			print("CHK %.2f arms l %.2f r %.2f" % [t, q.reach_l, q.reach_r])
		var f := R.frames(p)
		for k in ["l", "r"]:
			var g: float = (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03
			if g > 0.995:
				print("CHK %.2f heavy leg %s %.3f" % [t, k, g])
		var s := R.full(U.spotter(t))
		f = R.frames(s)
		for k in ["l", "r"]:
			var g: float = (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03
			if g > 0.995:
				print("CHK %.2f spotter leg %s %.3f" % [t, k, g])
		t += 0.05
static func clearance() -> void:
	var T := {"C": {}}
	var t := 9.75
	var hw := 0.0
	var worst := {"heavy": [9.0, 0.0], "spotter": [9.0, 0.0]}
	while t < 12.6:
		var X := U.hull(t)
		for q: Array in [["heavy", U.heavy(t)], ["spotter", U.spotter(t)]]:
			var f := R.frames(R.full(q[1]))
			for k: String in f:
				if typeof(f[k]) != TYPE_VECTOR3 or k.begins_with("kd_"):
					continue
				var v: Vector3 = X.affine_inverse() * ((q[1].root as Transform3D) * (f[k] as Vector3))
				if absf(v.x) < 4.2 and v.z > 0.1 and v.z < 2.9 and absf(v.y) < worst[q[0]][0]:
					worst[q[0]] = [absf(v.y), t]
		t += 0.05
	print("CHK nearest joint to the van's centre line ", worst)
