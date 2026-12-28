extends SceneTree
## Fit check: measures the real craft models against the strip, hangars and doors.
const M = preload("res://tools/art/g7_cn_mesh.gd")
func box(S: Array) -> AABB:
	var b := AABB()
	var first := true
	for p in S:
		for f in p.f:
			for q in f.w:
				if first: b = AABB(q, Vector3.ZERO); first = false
				else: b = b.expand(q)
	return b
func _init() -> void:
	var dir := (get_script() as Script).resource_path.get_base_dir()
	var F = load(dir + "/frigate_model.gd")
	var A = load(OS.get_environment("ANVIL"))
	var T := M.pose(Vector2.ZERO, 0.0)
	var res := {}
	for n in ["drop_gear", "drop_air", "anvil_mech", "anvil_tank", "anvil_parked"]:
		var S: Array = []
		match n:
			"drop_gear": F.D.build(S, T, {"gear": 1.0, "fine": 0.0})
			"drop_air": F.D.build(S, T, {"gear": 0.0, "tilt": 0.35, "fine": 0.0})
			"anvil_mech": A.anvil(S, T, {"cargo": "mech"})
			"anvil_parked": A.anvil(S, T, {"cargo": "mech", "legs": 1.0, "zs": 5.95, "tz": 0.0})
			"anvil_tank": A.anvil(S, T, {"cargo": "tank"})
		var b := box(S)
		res[n] = b
		print("BOX %s x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f" % [n, b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z])
	var d: AABB = res.drop_gear
	var bad := 0
	var t := func(name: String, gap: float) -> int:
		print("%s %s: %.2f m" % ["FIT" if gap >= 0.5 else "TIGHT" if gap >= 0.0 else "HIT", name, gap])
		return 0 if gap >= 0.5 else 1
	bad += t.call("dropship ends to hangar pillars", 16.1 - maxf(d.end.x + 0.6, -d.position.x - 0.6))
	bad += t.call("dropship top to hangar ceiling", 32.0 - (F.DECK + 2.15 + d.end.z))
	bad += t.call("parked dropship to hangar back wall", 45.5 - (34.8 + d.end.y))
	bad += t.call("parked dropship to strip edge (doors can shut)", (34.8 + d.position.y) - 24.0)
	bad += t.call("pair, wing to wing", 2.0 * (12.2 + res.drop_air.position.y))
	bad += t.call("dropship to door edge while climbing out", 24.8 - (12.2 + 20.4 * 0.07 + res.drop_air.end.y))
	bad += t.call("dropship to the one ahead", F.PIT - d.size.x)
	for n in ["anvil_parked", "anvil_mech", "anvil_tank"]:
		var b: AABB = res[n]
		bad += t.call(n + " height under shut doors", 36.5 - (F.DECK + 2.6 + b.size.z))
		bad += t.call(n + " length on the pad", 17.0 - maxf(b.end.x, -b.position.x))
		bad += t.call(n + " width on the pad", 24.0 - maxf(b.end.y, -b.position.y))
	var G: Array = []
	F._tower(G, T, "b")
	var g := box(G)
	print("BOX gate x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f" % [g.position.x, g.end.x, g.position.y, g.end.y, g.position.z, g.end.z])
	bad += t.call("Anvil tail to the gate", (F.bx(7) + res.anvil_mech.position.x) - g.end.x)
	var low := -INF      # foremost point of the gate at the height the doors travel (door plates and ribs end at 40.2 m)
	for p in G:
		for f in p.f:
			var zlo := INF
			var xhi := -INF
			for q in f.w:
				zlo = minf(zlo, q.z)
				xhi = maxf(xhi, q.x)
			if zlo < 42.0: low = maxf(low, xhi)
	print("gate front at door height x %.2f, doors end x %.2f" % [low, F.bx(7) - 16.75])
	bad += t.call("heavy pad doors to the gate", (F.bx(7) - 16.75) - low)
	var R2: Array = []
	F._fins(R2, T)
	var gap := INF      # nearest corner of a radiator to a corner of a gate column, at the same height
	for p in G:
		for f in p.f:
			for q in f.w:
				for p2 in R2:
					for f2 in p2.f:
						for q2 in f2.w: gap = minf(gap, q.distance_to(q2))
	bad += t.call("gate to the radiators (corner to corner)", gap)
	print("DONE not-fit=%d" % bad)
	quit(0)
