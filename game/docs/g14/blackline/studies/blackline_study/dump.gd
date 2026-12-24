extends SceneTree
## Poses a clip and writes its faces for the fast renderer, or checks its motion.
## --clip=<name> --out=<file> [--step=0.02] [--from=0 --to=<frames>]   |   --clip=<name> --check=1
const M = preload("res://tools/art/g7_cn_mesh.gd")
var buf := PackedFloat32Array()
var pal := {}
var pals: Array = []

func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var dir := (get_script() as Script).resource_path.get_base_dir()
	var B = load(dir + "/blackline_model.gd")
	var R = load(dir + "/rig.gd")
	B.fine = true
	var A = load(dir + "/clips/" + String(o.clip) + ".gd")
	if A == null:
		print("ERROR: clip does not load")
		quit(1)
		return
	var inf: Dictionary = A.info()
	var len := float(inf.len)
	var has := {}
	for m in A.get_script_method_list():
		has[m.name] = true
	if o.has("check"):
		_check(A, R, B, inf, has)
		quit(0)
		return
	var step := float(o.get("step", "0.02"))
	var n := int(round(len / step)) + (0 if inf.get("loop", false) else 1)
	var a := int(o.get("from", "0"))
	var b := mini(n, int(o.get("to", str(n))))
	var gr: Array = []
	var f := FileAccess.open(String(o.out), FileAccess.WRITE)
	f.store_32(maxi(0, b - a))
	var two := o.has("layers")      # one run, two files: <out> = scenery, shadows, robots; <out>.top = robots, ship, effects
	var f2: FileAccess = null
	if two:
		f2 = FileAccess.open(String(o.out) + ".top", FileAccess.WRITE)
		f2.store_32(maxi(0, b - a))
	for i in range(a, b):
		var t := i * step + float(o.get("shift", "0"))
		var T := M.pose(Vector2.ZERO, deg_to_rad(float(o.get("yaw", "0"))))
		buf = PackedFloat32Array()
		var S: Array = []
		if has.has("props") and not o.has("noprops"):
			A.props(S, T, t)
		var Q: Array = [] if two else S
		for p in (A.squad(t) if has.has("squad") else [A.pose(t)]):
			R.build(Q, T, p)
		var E: Array = []
		if has.has("effects") and not o.has("nofx"):
			A.effects(E, T, t)
		_scene(S + Q if two else S)
		_scene([] if two else E)
		f.store_32(i)
		f.store_32(buf.size())
		f.store_buffer(buf.to_byte_array())
		if two:
			buf = PackedFloat32Array()
			_scene(Q)
			_scene(E)
			f2.store_32(i)
			f2.store_32(buf.size())
			f2.store_buffer(buf.to_byte_array())
		var g: Vector2 = A.ground(t) if has.has("ground") else Vector2.ZERO
		gr.append([g.x, g.y])
	if two:
		f2.store_32(pals.size())
		var p2 := PackedFloat32Array()
		for r in pals:
			for i in 6:
				var c2: Color = r[mini(i, r.size() - 1)]
				p2.append_array([c2.r, c2.g, c2.b])
		f2.store_buffer(p2.to_byte_array())
		f2.close()
	f.store_32(pals.size())
	var pb := PackedFloat32Array()
	for r in pals:
		for i in 6:
			var c: Color = r[mini(i, r.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	f.store_buffer(pb.to_byte_array())
	f.close()
	var gl: Vector2 = (A.ground(len) - A.ground(0.0)) if has.has("ground") else Vector2.ZERO
	inf["frames"] = n
	inf["props"] = has.has("props")
	inf["step"] = step
	inf["ground"] = gr
	inf["gloop"] = [gl.x, gl.y]
	var j := FileAccess.open(String(o.out) + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify(inf))
	j.close()
	print("OK %s frames=%d" % [o.clip, b - a])
	quit(0)

func _scene(S: Array) -> void:
	buf.append(S.size())
	for p in S:
		buf.append_array([p.layer, p.bias, p.sum.x, p.sum.y, p.sum.z, p.n, p.f.size(), p.dec.size()])
		for fc in p.f:
			var id = pal.get(fc.rp)
			if id == null:
				id = pals.size()
				pal[fc.rp] = id
				pals.append(fc.rp)
			buf.append_array([(1 if fc.team else 0) + (2 if fc.edge else 0) + (4 if fc.glass else 0), id, fc.t, fc.dt, fc.n.x, fc.n.y, fc.n.z, fc.c.x, fc.c.y, fc.c.z, fc.w.size()])
			for q in fc.w:
				buf.append(q.x)
				buf.append(q.y)
				buf.append(q.z)
		for d in p.dec:
			var k: int = {"line": 0, "px": 1, "poly": 2, "puff": 3}[d.k]
			buf.append_array([k, 1 if d.get("team", false) else 0, d.col.r, d.col.g, d.col.b, d.col.a, d.n.x, d.n.y, d.n.z])
			match k:
				0: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.b.x, d.b.y, d.b.z])
				1: buf.append_array([1, d.a.x, d.a.y, d.a.z])
				2:
					buf.append(d.w.size())
					for q in d.w:
						buf.append(q.x)
						buf.append(q.y)
						buf.append(q.z)
				3: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.r, 0, 0])

func _check(A, R, B, inf: Dictionary, has: Dictionary) -> void:
	var len := float(inf.len)
	var N := int(round(len / 0.01))
	var w := {"slip": [0.0, 0.0, ""], "leg": [0.0, 0.0, ""], "arm": [0.0, 0.0, ""], "low": [0.0, 0.0, ""], "speed": [0.0, 0.0, ""], "jerk": [0.0, 0.0, ""]}
	var worse := func(k: String, v: float, t: float, what: String) -> void:
		if v > float(w[k][0]):
			w[k] = [v, t, what]
	var prev := {}
	var pins := {}
	var vel := {}
	var pts0 := {}
	var ptsN := {}
	for i in N + 1:
		var t := i * 0.01
		var g2: Vector2 = A.ground(t) if has.has("ground") else Vector2.ZERO
		var g := Vector3(g2.x, g2.y, 0)
		var list: Array = A.squad(t) if has.has("squad") else [A.pose(t)]
		for m in list.size():
			var p: Dictionary = R.full(list[m])
			var f: Dictionary = R.frames(p)
			var X: Transform3D = p.get("root", Transform3D.IDENTITY)
			var tag := "robot%d " % m if list.size() > 1 else ""
			var pts := {}
			var pin := {}
			for k in ["l", "r"]:
				worse.call("leg", (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03, t, tag + "leg " + k)
				var h: Dictionary = R.grip(p, p[k + "h"], k)
				worse.call("arm", (f["shoulder_" + k] as Vector3).distance_to(h.p) / 0.61, t, tag + "arm " + k)
				var ft: Array = R._foot(p, k)
				var ball: Vector3 = ft[0] + ft[1] * 0.135
				var heel: Vector3 = ft[0] - ft[1] * 0.11
				var con: String = p.get("c" + k, "")
				if con != "":
					pin["foot " + k + (" heel" if con == "heel" else " ball")] = heel if con == "heel" else ball
				pts["foot " + k] = X * (ft[0] as Vector3)
				pts["knee " + k] = X * (f["knee_" + k] as Vector3)
				pts["hand " + k] = X * (h.p as Vector3)
				for q: Array in [["ball", ball], ["heel", heel], ["knee", f["knee_" + k]]]:
					worse.call("low", (0.05 if q[0] == "knee" else 0.0) - (X * (q[1] as Vector3)).z, t, tag + q[0] + " " + k)
			pts["pelvis"] = X * (p.pel as Vector3)
			pts["head"] = X * (B.bp(f.head, Vector3(0, 0, 0.1)) as Vector3)
			worse.call("low", 0.09 - pts.pelvis.z, t, tag + "pelvis")
			worse.call("low", 0.09 - pts.head.z, t, tag + "head")
			for nm in p.get("pins", {}):
				pin[nm] = p.pins[nm]
			for nm in pin:
				var q: Vector3 = X * (pin[nm] as Vector3) + g
				var key: String = tag + nm
				if pins.has(key) and int(pins[key][1]) == i - 1:
					worse.call("slip", q.distance_to(pins[key][0]), t, key)
				pins[key] = [q, i]
			for nm in pts:
				var key: String = tag + nm
				if prev.has(key):
					var v: Vector3 = (pts[nm] - prev[key]) / 0.01
					worse.call("speed", v.length(), t, key)
					if vel.has(key):
						worse.call("jerk", (v - vel[key]).length(), t, key)
					vel[key] = v
				prev[key] = pts[nm]
				if i == 0:
					pts0[key] = pts[nm]
				if i == N:
					ptsN[key] = pts[nm]
	print("OK clip=%s len=%.2f s loop=%s" % [String(inf.title), len, inf.get("loop", false)])
	var lim := {"slip": 0.002, "leg": 0.99, "arm": 0.99, "low": 0.004, "speed": 9.0, "jerk": 3.0}
	var txt := {"slip": "planted point slides per 10 ms (m)", "leg": "leg stretch (1 = full)", "arm": "arm stretch (1 = full)", "low": "below ground (m)", "speed": "fastest point (m/s)", "jerk": "biggest speed change per 10 ms (m/s)"}
	for k in w:
		print("OK %s %s = %.4f at t=%.2f %s" % ["PASS" if float(w[k][0]) <= float(lim[k]) else ("LOOK" if k in ["speed", "jerk"] else "FAIL"), txt[k], w[k][0], w[k][1], w[k][2]])
	if inf.get("loop", false):
		var gap := 0.0
		for k in pts0:
			gap = maxf(gap, (pts0[k] as Vector3).distance_to(ptsN[k]))
		print("OK %s loop gap (m) = %.4f" % ["PASS" if gap < 0.002 else "FAIL", gap])
