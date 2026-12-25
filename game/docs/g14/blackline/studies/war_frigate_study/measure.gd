extends SceneTree
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const J = preload("craft/g13_juggernaut_model.gd")
const A = preload("craft/g13_anvil_dropship_model.gd")
const B = preload("../blackline_study/blackline_model.gd")
const MA = preload("../desert_vehicle_study/crawler_model.gd")
func rep(n: String, S: Array, zmax := 1e9) -> void:
	var b := AABB()
	var first := true
	var c := 0
	for p in S:
		c += p.f.size()
		for f in p.f:
			for q in f.w:
				if q.z > zmax: continue
				if first:
					b = AABB(q, Vector3.ZERO)
					first = false
				else: b = b.expand(q)
	print("BOX %s  x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f  L %.1f W %.1f H %.1f  faces %d" % [n, b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z, b.size.x, b.size.y, b.size.z, c])
func _init() -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	print("identity ", M.wm(T, Vector3(1, 2, 3)))
	for n in ["hunter_tank", "laser_tank", "mlrs", "cargo_carrier", "refit_ifv", "robot_mule"]:
		var S: Array = []
		AR.new().call(n, S, T, {})
		rep(n, S)
	for n in ["apc", "heavy_mech", "light_mech", "mule", "runner", "cage_truck"]:
		var S: Array = []
		V.new().call(n, S, T, {})
		rep(n, S)
	var S1: Array = []
	J.juggernaut(S1, T, {})
	rep("juggernaut", S1)
	S1 = []
	J.juggernaut(S1, T, {"crouch": 1.0, "no_prop": 1.0})
	rep("juggernaut crouched", S1)
	S1 = []
	A.anvil(S1, T, {"cargo": "", "legs": 1.0, "zs": 5.95})
	rep("anvil gear only", S1, 1.0)
	for p in S1:
		var lo := INF
		var c := Vector3.ZERO
		for f in p.f:
			for q in f.w:
				if q.z < 1.0: lo = minf(lo, q.z); c = q
		if lo < 1.0: print("  leg part near ", c)
	S1 = []
	MA.crawler(S1, T, {})
	rep("mastodon", S1)
	S1 = []
	B.build(S1, T, B.low_ready())
	rep("blackline", S1)
	quit(0)
