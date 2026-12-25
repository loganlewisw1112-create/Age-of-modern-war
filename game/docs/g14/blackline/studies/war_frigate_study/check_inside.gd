extends SceneTree
## Do the lifts work? Every load against its platform, doorway and shaft; shaft against the hull; the way in under a parked Anvil.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const J = preload("craft/g13_juggernaut_model.gd")
const A = preload("craft/g13_anvil_dropship_model.gd")
const F = preload("frigate_model.gd")
const I = preload("inside_model.gd")
var bad := 0
func say(n: String, gap: float) -> void:
	if gap <= 0.0: bad += 1
	print("%s %s %.2f m" % ["FIT " if gap > 0.0 else "BAD ", n, gap])
func bb(S: Array) -> AABB:
	var b := AABB(S[0].f[0].w[0], Vector3.ZERO)
	for p in S:
		for f in p.f:
			for q in f.w: b = b.expand(q)
	return b
func _init() -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	var ar = AR.new()
	var v = V.new()
	var pw := 10.5
	var pd: float = I.LY1 - I.LY0
	var dw: float = F.LX1 - F.LX0
	var dh: float = F.LZ1 - F.LZ0 - 0.1
	print("platform %.1f x %.1f m, doorway %.1f x %.1f m" % [pw, pd, dw, dh])
	var A1: Array = []
	A.anvil(A1, T, {"cargo": "", "legs": 1.0, "zs": 5.95})
	for n in ["hunter_tank", "laser_tank", "mlrs", "refit_ifv", "cargo_carrier", "robot_mule", "two tanks", "apc", "light_mech", "runner", "cage_truck", "jug", "heavy_mech"]:
		var S: Array = []
		if n == "jug": J.juggernaut(S, T, {"crouch": 1.0, "no_prop": 1.0})
		elif n == "two tanks":
			for e in [-2.0, 2.0]: AR.hunter_tank(S, M.sub(T, Vector3(0, e, 0)), {})
		elif ar.has_method(n): ar.call(n, S, T, {})
		else: v.call(n, S, T, {})
		var b := bb(S)
		say(n + ": side on platform/doorway", minf(pw, dw) * 0.5 - maxf(b.end.y, -b.position.y))
		if n == "heavy_mech":
			print("NOTE heavy_mech rides the heavy pad lift")
			say("heavy_mech on the heavy pad lift", (31.2 - b.size.x) * 0.5)
			continue
		say(n + ": lengthwise on platform", (pd - b.size.x) * 0.5)
		say(n + ": height in doorway", dh - b.end.z)
		var lo := -99.0      # free way between the Anvil's legs at this height
		var hi := 99.0
		var roof := 99.0
		for p in A1:
			for f in p.f:
				for q in f.w:
					if q.z < b.end.z:
						if q.x < 0.0: lo = maxf(lo, q.x)
						else: hi = minf(hi, q.x)
					if absf(q.x) < b.end.y and absf(q.y) < 6.0: roof = minf(roof, q.z)
		if n == "heavy_mech" or n == "jug" or n == "cage_truck": print("NOTE %s under a parked Anvil: %.2f m (loads on the open pad instead)" % [n, minf(hi, -lo) - b.end.y])
		else: say(n + ": between the parked Anvil's legs", minf(hi, -lo) - b.end.y)
	for i in 7:
		var c := F.bx(i)
		var m := 99.0
		for x: float in [c - 11.5, c + 11.5]:
			for z: float in [I.GAL, -8.0, 0.0, 10.0, 18.0, 25.6]:
				var o := F.oct(x, I.inner(F.sec(x), 1.75))
				for j in 8:
					var a: Vector3 = o[j]
					var d: Vector3 = o[(j + 1) % 8]
					if minf(a.y, d.y) > 0.0 and (a.z - z) * (d.z - z) <= 0.0 and absf(a.z - d.z) > 0.01: m = minf(m, lerpf(a.y, d.y, (z - a.z) / (d.z - a.z)) - (I.LY1 + 0.0 if z < 25.0 else 56.0))
		say("shaft %d inside the hull" % (i + 1), m)
	print("not-fit=%d" % bad)
	quit(0)
