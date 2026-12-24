extends RefCounted
## Test only: legs and feet of the six in night_unload.
const U = preload("night_unload.gd")
const R = U.R
static func dbg() -> void:
	U.setup()
	var scan: bool = FileAccess.file_exists("user://nope") or OS.get_environment("NSCAN") == "1"
	for i in 6:
		var s: int = U.acts[i].i
		var was: Array = U.FT[s]
		if not scan:
			one(i, str(was))
			continue
		if i % 3 != int(OS.get_environment("NPART")):
			continue
		for f: Array in [["l", 0], ["r", 0], ["l", 1], ["r", 1]]:
			U.FT[s] = f
			U.acts[i] = U.make(U.plan()[i])
			for n in 3:
				U.lay(i)
			one(i, str(f))
static func one(i: int, tag: String) -> void:
	var c: Dictionary = U.acts[i]
	var leg := [0.0, 0.0]
	var deep := [0.0, 0.0]
	var slip := [0.0, 0.0, ""]
	var jump := [0.0, 0.0]
	var acc := [0.0, 0.0]
	var long := 0.0
	for k in ["l", "r"]:
		for n in c.pl[k].size() - 1:
			long = maxf(long, (c.pl[k][n].s as Vector3).distance_to(c.pl[k][n + 1].s))
	var prev := {}
	var v0 := Vector3.ZERO
	var t: float = c.ga - 0.5
	while t < 9.6:
		var p := U.rob(i, t)
		var X: Transform3D = p.root
		var f := R.frames(p)
		var X0 := U.hull(t)
		var st := {"X": Transform3D(X0.basis, Vector3(X0.origin.x, 0, X0.origin.z))}
		var now := {"hip": X * (f.hip_l as Vector3).lerp(f.hip_r, 0.5)}
		for k in ["l", "r"]:
			var g: float = (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03
			if g > leg[0]:
				leg = [g, t]
			var A: Vector3 = X * (f["ankle_goal_" + k] as Vector3)
			var pins: Dictionary = p.get("pins", {})
			now[k] = X * (pins["toe " + k] as Vector3) if pins.has("toe " + k) else A
			now["m" + k] = pins.has("toe " + k)
			var a := A.z - 0.12 - (U.surf(A.x, A.y, st).x if t < U.CLEAR else 0.0)
			if a < deep[0]:
				deep = [a, t]
			for q: Dictionary in c.pl[k]:
				if t > maxf(c.ga + 0.4, float(q.d) + 0.10) and t - 0.02 > float(q.d) + 0.08 and t < minf(float(q.u) - 0.16, 9.0) and prev.has(k) and prev["m" + k] == now["m" + k]:
					var v := ((now[k] as Vector3) - (prev[k] as Vector3)).length() / 0.02
					if v > slip[0]:
						slip = [v, t, k]
		if prev.has("hip"):
			var v := ((now.hip as Vector3) - (prev.hip as Vector3)) / 0.02
			if v.length() > jump[0]:
				jump = [v.length(), t]
			if t > c.ga + 0.1 and (v - v0).length() / 0.02 > acc[0]:
				acc = [(v - v0).length() / 0.02, t]
			v0 = v
		prev = now
		t += 0.02
	print("CHK seat %d %s stride %.2f leg %.3f@%.2f ankle %.3f foot creep %.2f@%.2f%s hip %.1f m/s@%.2f jerk %d m/s2@%.2f" % [c.i, tag, long, leg[0], leg[1], deep[0], slip[0], slip[1], slip[2], jump[0], jump[1], acc[0], acc[1]])
