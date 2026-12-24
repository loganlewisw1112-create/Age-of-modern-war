extends SceneTree
## Builds one still and writes its faces for the renderer: --st=<state> --az= --el= --roll= --out=
const M = preload("res://tools/art/g7_cn_mesh.gd")
var buf := PackedFloat32Array()
var pal := {}
var pals: Array = []
func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2: o[p[0]] = p[1]
	var dir := (get_script() as Script).resource_path.get_base_dir()
	var F = load(dir + "/frigate_model.gd")
	if F == null:
		print("ERROR model"); quit(1); return
	var st: Dictionary = {}
	var sts := {
		"closed": {"door": 0.0, "thrust": 0.6},
		"half": {"door": 0.55, "slide": 0.0, "thrust": 0.25},
		"slide": {"door": 1.0, "slide": 0.5, "heavy": 0.0, "thrust": 0.25},
		"ready": {"door": 1.0, "slide": 1.0, "heavy": 0.0, "thrust": 0.25},
		"launch": {"door": 1.0, "slide": 1.0, "heavy": 9.0, "wave": [92, 60, 34, 15, 4, 0, 0], "thrust": 0.25},
	}
	st = sts[o.get("st", "closed")].duplicate()
	st["fine"] = float(o.get("fine", "0"))
	st["tower"] = o.get("tower", "")
	st["part"] = o.get("part", "")
	var real: bool = o.get("cut", "") == "real"
	if o.get("cut", "") != "" and not real: st = {"scene": o.cut, "fine": st.fine, "tower": st.tower, "part": st.part}
	var T := M.pose(Vector2.ZERO, 0.0)
	var S: Array = []
	if st.has("scene"):
		var I = load(dir + "/inside_model.gd")
		if I == null:
			print("ERROR inside model"); quit(1); return
		if String(st.scene) in ["wlong", "wcross", "wlifts"]: I = load(dir + "/whole.gd")
		if String(st.scene) in ["reactor", "rcore", "rpower", "rgallery", "rfeed", "rhot", "rlift"] or String(st.scene).begins_with("rchk_"): I = load(dir + "/reactor.gd")
		if st.scene in ["ready", "board", "anvil", "floor", "shaft"]: I = load(dir + "/hangar.gd")
		if String(st.scene) in ["vault", "vhall", "vrack", "vshops", "vlift"]: I = load(dir + "/vault.gd")
		if String(st.scene) in ["barracks", "mess", "bunks", "gearup", "stairs"]: I = load(dir + "/barracks.gd")
		if String(st.scene) in ["reserve", "aisle"]: I = load(dir + "/reserve.gd")
		if String(st.scene) in ["garage", "ghall", "workshop", "gload", "walkers", "gheavy"]: I = load(dir + "/garage.gd")
		if String(st.scene) in ["bdeck", "bramp", "landed", "bdrop", "bhangar", "bsteps"]: I = load(dir + "/belly.gd")
		if String(st.scene) in ["control", "cboss", "croom", "ctable", "cdesk", "cout", "cshut", "cchk_a", "cchk_b", "cchk_c", "cchk_d", "cchk_e", "cchk_f", "cchk_g"]: I = load(dir + "/control.gd")
		if String(st.scene) in ["bridge", "bmain", "bhelm", "bstar", "bbattle", "badm", "bcabin", "bgate", "bout", "bhalf", "bshut"] or String(st.scene).begins_with("bchk_") and not String(st.scene) in ["bchk_ramp", "bchk_deck", "bchk_black", "bchk_drop"]: I = load(dir + "/bridge.gd")
		I.build(S, T, st)
	elif real: load(dir + "/bridge.gd").outside(S, T, st)
	else: F.build(S, T, st)
	# turn the ship so that a camera at azimuth az (0 = off the bow, + = starboard) and elevation el sees it
	var az := deg_to_rad(float(o.get("az", "40")))
	var el := deg_to_rad(float(o.get("el", "35")))
	var v := Vector3(cos(el) * cos(az), cos(el) * sin(az), sin(el))
	var up := Vector3(0, 0, 1)
	var u := (up - v * v.dot(up)).normalized().rotated(v, deg_to_rad(float(o.get("roll", "0"))))
	var r := u.cross(v)
	var V := Vector3(0.6124, 0.6124, 0.5).normalized()
	var U := (up - V * V.dot(up)).normalized()
	var W := U.cross(V)
	var X := Transform3D(Basis(W, U, V) * Basis(r, u, v).transposed(), Vector3.ZERO)
	F.K.move(S, 0, X)
	if float(o.get("persp", "0")) > 0.0:      # true perspective: persp = metres from the eye to the point "at"
		var D := float(o.persp)
		var a: PackedStringArray = o.at.split(",")
		var c := X * Vector3(float(a[0]), float(a[1]), float(a[2]))
		for p in S:
			for f in p.f: f.w = near(f.w, c, V, D * 0.93)
			for d in p.dec:
				if d.has("w"): d.w = near(d.w, c, V, D * 0.93)
			p.f = p.f.filter(func(f): return f.w.size() > 2)
			p.dec = p.dec.filter(func(d): return d.w.size() > 2 if d.has("w") else [d.a, d.get("b", d.a)].all(func(w): return (w - c).dot(V) < D * 0.93))
			for f in p.f:
				f.n = seen(f.n, c + V * D - f.w[0], V)
				for i in f.w.size(): f.w[i] = c + (f.w[i] - c) / (1.0 - (f.w[i] - c).dot(V) / D)
			for d in p.dec:
				if d.n != Vector3.ZERO: d.n = seen(d.n, c + V * D - (d.w[0] if d.has("w") else d.a), V)
				if d.has("r"): d.r /= 1.0 - (d.a - c).dot(V) / D
				for k in ["a", "b"]:
					if d.has(k): d[k] = c + (d[k] - c) / (1.0 - (d[k] - c).dot(V) / D)
				if d.has("w"):
					for i in d.w.size(): d.w[i] = c + (d.w[i] - c) / (1.0 - (d.w[i] - c).dot(V) / D)
	var lo := Vector2(INF, INF)
	var hi := -lo
	var nf := 0
	for p in S:
		nf += p.f.size()
		for f in p.f:
			for q in f.w:
				var a := Vector2((q.x - q.y) * 8.0, (q.x + q.y) * 4.0 - q.z * 9.8)
				lo = lo.min(a)
				hi = hi.max(a)
	var f := FileAccess.open(String(o.out), FileAccess.WRITE)
	f.store_32(1)
	buf.append(S.size())
	for p in S:
		buf.append_array([p.layer, p.bias, p.sum.x, p.sum.y, p.sum.z, p.n, p.f.size(), p.dec.size()])
		for fc in p.f:
			var id = pal.get(fc.rp)
			if id == null:
				id = pals.size()
				pal[fc.rp] = id
				pals.append(fc.rp)
			buf.append_array([(1 if fc.team else 0) + (2 if fc.edge else 0) + (4 if fc.glass else 0) + (8 if fc.has("nocast") else 0), id, -1, fc.dt, fc.n.x, fc.n.y, fc.n.z, fc.c.x, fc.c.y, fc.c.z, fc.w.size()])
			for q in fc.w: buf.append_array([q.x, q.y, q.z])
		for d in p.dec:
			var k: int = {"line": 0, "px": 1, "poly": 2, "puff": 3}[d.k]
			buf.append_array([k, 1 if d.get("team", false) else 0, d.col.r, d.col.g, d.col.b, d.col.a, d.n.x, d.n.y, d.n.z])
			match k:
				0: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.b.x, d.b.y, d.b.z])
				1: buf.append_array([1, d.a.x, d.a.y, d.a.z])
				2:
					buf.append(d.w.size())
					for q in d.w: buf.append_array([q.x, q.y, q.z])
				3: buf.append_array([2, d.a.x, d.a.y, d.a.z, d.r, 0, 0])
	buf.append(0)
	f.store_32(0)
	f.store_32(buf.size())
	f.store_buffer(buf.to_byte_array())
	f.store_32(pals.size())
	var pb := PackedFloat32Array()
	for rp in pals:
		for i in 6:
			var c: Color = rp[mini(i, rp.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	f.store_buffer(pb.to_byte_array())
	f.close()
	var j := FileAccess.open(String(o.out) + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify({"lo": [lo.x, lo.y], "hi": [hi.x, hi.y]}))
	j.close()
	print("OK faces=%d parts=%d box=%s %s" % [nf, S.size(), lo, hi])
	quit(0)

func seen(n: Vector3, e: Vector3, V: Vector3) -> Vector3:      # the renderer hides faces by their normal, so tip it just enough to match what the eye sees
	var a := n.dot(V)
	if n.dot(e) > 0.0: return n if a > 0.02 else (n + V * (0.02 - a)).normalized()
	return n if a < 0.0 else (n - V * (a + 0.02)).normalized()

func near(w: PackedVector3Array, c: Vector3, V: Vector3, m: float) -> PackedVector3Array:      # cut off what is beside or behind the eye
	var o := PackedVector3Array()
	for i in w.size():
		var p := w[i]
		var q := w[(i + 1) % w.size()]
		var a := (p - c).dot(V) - m
		var b := (q - c).dot(V) - m
		if a <= 0.0: o.append(p)
		if (a < 0.0) != (b < 0.0) and a != 0.0 and b != 0.0: o.append(p.lerp(q, a / (a - b)))
	return o
