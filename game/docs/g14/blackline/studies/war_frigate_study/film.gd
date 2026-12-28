extends SceneTree
## Films of the frigate. The ship that never moves is built once; every moving piece is built once and only placed anew in each frame. film/ (Rust) draws it.
## Godot --headless --path <game> -s film.gd -- --story=launch --shots=a,b --fps=24 --out=<folder>      see film.py
const W = preload("whole.gd")
const FX = preload("../blackline_study/ship_fx.gd")
const R = preload("../blackline_study/rig.gd")
const D = preload("../blackline_study/dropship2.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const UP := Vector3(0, 0, 1)
static var T := M.pose(Vector2.ZERO, 0.0)
static var pal := {}
static var pals: Array = []
static var ids := {}                    # name of a piece -> number
static var blobs: Array = []            # its numbers, ready to write
static var inst := PackedFloat32Array()      # pieces placed in this frame
static var ni := 0
static var tag := ""                 # what the next pieces belong to; only the collision check reads it
static var tags: Array = []
static var puffs := PackedFloat32Array()
static var lamps := PackedFloat32Array()

static func pack(S: Array) -> PackedByteArray:
	var b := PackedFloat32Array()
	var nf := 0
	var nd := 0
	for p in S:
		nf += p.f.size()
		nd += p.dec.size()
	b.append_array([nf >> 16, nf & 65535, nd >> 16, nd & 65535])
	for p in S:
		for f in p.f:
			var id = pal.get(f.rp)
			if id == null:
				id = pals.size()
				pal[f.rp] = id
				pals.append(f.rp)
			var n: Vector3 = f.n
			b.append_array([(1 if f.team else 0) + (2 if f.edge else 0) + (4 if f.glass else 0) + (8 if f.has("nocast") else 0) + (16 if f.has("soil") else 0), id, f.dt, n.x, n.y, n.z, f.w.size()])
			b.append_array((f.w as PackedVector3Array).to_byte_array().to_float32_array())
	for p in S:
		for d in p.dec:
			var k: int = {"line": 0, "px": 1, "poly": 2, "puff": 3}[d.k]
			b.append_array([k, 1 if d.get("team", false) else 0, d.col.r, d.col.g, d.col.b, d.col.a, d.n.x, d.n.y, d.n.z, d.get("r", 0.0)])
			match k:
				0: b.append_array([2, d.a.x, d.a.y, d.a.z, d.b.x, d.b.y, d.b.z])
				2:
					b.append(d.w.size())
					for q: Vector3 in d.w: b.append_array([q.x, q.y, q.z])
				_: b.append_array([1, d.a.x, d.a.y, d.a.z])
	return b.to_byte_array()

static func piece(name: String, make: Callable) -> int:      # built the first time it is asked for
	if ids.has(name): return ids[name]
	var S: Array = []
	make.call(S)
	return given(name, S)
static func given(name: String, S: Array) -> int:
	if not ids.has(name):
		ids[name] = blobs.size()
		blobs.append(pack(S))
	return ids[name]
static func put(id: int, X: Transform3D) -> void:
	var b := X.basis
	inst.append_array([id, b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z, X.origin.x, X.origin.y, X.origin.z])
	ni += 1
	tags.append(tag)
static func at(p: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, p)
static func puff(p: Vector3, r: float, c: Color) -> void: if c.a > 0.002 and r > 0.01: puffs.append_array([p.x, p.y, p.z, r, c.r, c.g, c.b, c.a])
static func dust(p: Vector3, r: float, c: Color, seed: int) -> void: if c.a > 0.003 and r > 0.01: puffs.append_array([p.x, p.y, p.z, -r, c.r, c.g, c.b, minf(c.a, 0.95) + (seed & 1023)])      # a cloud lit by the sun, not a glow
static func lamp(p: Vector3, r: float, c: Color, k: float) -> void: if k > 0.01: lamps.append_array([p.x, p.y, p.z, r, c.r * k, c.g * k, c.b * k])
static func hs(i: float, k: float) -> float: return FX.hs(i, k)
static func glide(u: float, a := 0.22) -> float:      # heavy machinery: even speed-up, steady run, even braking
	u = clampf(u, 0.0, 1.0)
	var v := 1.0 / (1.0 - a)
	if u < a: return v * u * u / (2.0 * a)
	if u > 1.0 - a: return 1.0 - v * (1.0 - u) * (1.0 - u) / (2.0 * a)
	return v * (u - a * 0.5)
static func ring(u: float, f := 2.2, d := 3.0) -> float: return exp(-d * u) * sin(TAU * f * u) if u > 0.0 else 0.0      # what a stop leaves swinging

# ------------------------------------------------------------ Blackline dropship, same keys as FX.ship
static func ship(st: Dictionary) -> void:
	var p := FX.full(st)
	var base: Transform3D = p.get("base", Transform3D.IDENTITY)      # the ground it stands on or left from
	var X: Transform3D = base * p.X
	var fi := float(p.fine)
	var fk := "%d" % int(fi)
	_grp("fix" + fk, "fix", [fi], func(S: Array) -> void:
		D.fore(S, T)
		for s: float in [-1.0, 1.0]:
			D.side(S, T, s)
			D.fin(S, T, s)
			D.wing_pod(S, T, s)
		D.roof(S, T)
		D.boom(S, T), X)
	var hd := FX._piece("head", [fi], true, func(S: Array) -> void:
		D.head(S, T)
		FX._split(S, FX._chin))
	put(given("head" + fk, [hd[0]]), X)
	put(given("chin" + fk, [hd[1]]), X * FX._about(FX.tp(FX.CHIN), FX._basis(p.guns.get("chin", FX.REST.chin)) * FX._basis(FX.REST.chin).inverse()))
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := FX._piece(nm, [fi], true, func(S: Array) -> void:
			D.turret(S, T, s, 0.0)
			FX._split(S, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		put(given(nm + "a" + fk, [tu[0]]), X)
		var a: Vector2 = p.guns.get(nm, Vector2(PI + s * 0.25, 0.0))
		put(given(nm + "b" + fk, [tu[1]]), X * FX._about(FX.tp(Vector3(-5.5, s * 2.12, 1.82)), FX._basis(a) * Basis(UP, PI + s * 0.25).inverse()))
		_grp("launch%d" % int(s) + fk, "launch%d" % int(s), [fi, 0.0], func(S: Array) -> void: D.launcher(S, T, s, 0.0), X)
	_grp("roof" + fk, "roof", [fi, 0.0, 0.0], func(S: Array) -> void: D.roof_bay(S, T, 0.0, 0.0), X)
	var dr := snappedf(float(p.door), 0.04)
	var rm := snappedf(float(p.ramp), 0.04)
	_grp("door%s%.2f%.2f" % [fk, dr, rm], "door", [fi, dr, rm], func(S: Array) -> void: D.door(S, T, dr, rm), X)
	var gd := snappedf(clampf(float(p.gear), 0.0, 1.0), 1.0 / 32.0)
	for i in 4:
		var th := FX._piece("eng%d" % i, [fi], true, func(S: Array) -> void: D.thruster(S, T, D.ENG[i][0], D.ENG[i][1], 0.0, 0.0))
		put(given("eng%da" % i + fk, [th[0]]), X)
		put(given("eng%db" % i + fk, [th[1]]), X * FX.nozzle(i, p.tilts[i]))
		var mv := (FX.pad(p, i) if gd >= 0.97 else Vector3(0, 0, -0.22 * R.ss(0.75, 0.97, gd))).snapped(Vector3(0.03, 0.03, 0.02))
		var key := "leg%d%s %.3f %s" % [i, fk, gd, mv]
		if not ids.has(key):
			var lg := FX._piece("leg%d" % i, [fi, gd], true, func(S: Array) -> void: D.leg(S, T, i, gd))
			var o: Array = []
			FX._put_leg(o, lg, i, Transform3D.IDENTITY, 1.0, mv)
			given(key, o)
		put(ids[key], X)
	for i in 6:
		_grp("tube%d" % i + fk, "tube%d" % i, [fi, 0.0], func(S: Array) -> void:
			D.tube(S, T, i, 0.0)
			D.draw_pod(S, T, i, 0.0), X, false)
	var su := 0.0
	for i in 4:
		if float(p.plumes[i]) > 0.01:
			var j := FX.jet(p, i)
			flame(base * (j.p as Vector3), base.basis * (j.x as Vector3), 0.86 * D.U, float(p.plumes[i]), float(p.t), i + int(p.get("seed", 0)) * 7)
			su += float(p.plumes[i]) * 0.25
	if st.get("glow", true): lamp(X * Vector3(0, 0, -0.6), 5.0, Color(1.0, 0.62, 0.30), su * 0.75)
	for q: Array in [[Vector3(-3.0, 0, 9.0), Color(1.0, 0.12, 0.08), 0.0], [Vector3(-3.0, 0, 3.1), Color(1.0, 0.12, 0.08), 0.5]]:      # beacons on back and belly, one flash a second
		var u := fposmod(float(p.t) + q[2] + int(p.get("seed", 0)) * 0.137, 1.0)
		beacon(X * (q[0] as Vector3), q[1], exp(-pow((u - 0.10) / 0.055, 2.0)))
static func beacon(p: Vector3, c: Color, k: float, s := 1.0) -> void:      # small hard lamp with a weak halo
	puff(p, 0.26 * s, Color(1.0, lerpf(c.g, 1.0, 0.45), lerpf(c.b, 1.0, 0.35), 0.9 * k))
	puff(p, 0.95 * s, Color(c.r, c.g, c.b, 0.17 * k))
static func _grp(name: String, nm: String, key: Array, make: Callable, X: Transform3D, grow := true) -> void:
	if not ids.has(name): given(name, FX._piece(nm, key, grow, make))
	put(ids[name], X)
static func flame(o: Vector3, ax: Vector3, r: float, k: float, t: float, seed := 0, ca := Color(1.0, 0.46, 0.13), cb := Color(1.0, 0.88, 0.62)) -> void:      # hot gas in a vacuum: a bright root that spreads and is gone within a few metres
	var fr := floorf(t * 24.0 + 0.5)
	var L := r * (1.6 + 4.6 * k) * (1.0 + 0.10 * (hs(fr, seed) - 0.5) + 0.05 * sin(t * 31.0 + seed * 2.0))
	var g := clampf(0.35 + 0.75 * k, 0.0, 1.0)
	for i in 11:
		var u := i / 10.0
		var w := pow(1.0 - u, 1.4)
		puff(o + ax * L * u, r * (0.92 - 0.42 * u + 0.25 * u * u), Color(ca.r, ca.g * (1.0 - 0.35 * u), ca.b * (1.0 - 0.35 * u), 0.20 * g * w))
		if i < 6: puff(o + ax * L * u * 0.7, r * (0.60 - 0.07 * i), Color(cb.r, cb.g, cb.b, 0.26 * g * (1.0 - u)))
static func vapour(p: Vector3, d: Vector3, age: float, life: float, seed: float, k := 1.0, size := 1.0) -> void:      # gas let out into a vacuum: it flies straight on, thins and is gone
	if age < 0.0 or age > life: return
	for i in 7:
		var a := age - i * 0.05
		if a < 0.0: continue
		var j := Vector3(hs(i, seed) - 0.5, hs(i, seed + 3.0) - 0.5, hs(i, seed + 7.0) - 0.5) * 0.7
		puff(p + (d + j).normalized() * (0.4 + 5.0 * a * (0.7 + 0.6 * hs(i, seed + 1.0))) * size, (0.35 + 2.1 * a) * size, Color(0.62, 0.72, 0.84, 0.13 * k * pow(1.0 - age / life, 1.5) * minf(1.0, a * 9.0)))

# ------------------------------------------------------------ writing
static func view(o: Dictionary) -> Array:      # from the eye to a point, or by angles; fov = width of the picture in degrees
	var at_: Vector3 = o.at
	var e: Vector3 = o.eye - at_
	var d := e.length()
	return [rad_to_deg(atan2(e.y, e.x)), rad_to_deg(asin(e.z / d)), o.get("roll", 0.0), d, at_.x, at_.y, at_.z, 1600.0 / (2.0 * d * tan(deg_to_rad(o.fov) * 0.5)) / 11.3137, o.get("ox", 0.0), o.get("oy", 0.0)]

func _init() -> void:
	var o := {"fps": "24", "shots": "", "story": "launch"}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2: o[p[0]] = p[1]
	var dir := (get_script() as Script).resource_path.get_base_dir()
	var ST = load(dir + "/film_" + o.story + ".gd")
	if ST == null or not ST.can_instantiate():
		print("ERROR story")
		quit(1)
		return
	var fps := float(o.fps)
	for sh: Dictionary in ST.shots():
		if not String(sh.name) in String(o.shots).split(","): continue
		var t0 := Time.get_ticks_msec()
		ST.shot = sh
		var sid := given("static " + String(sh.get("set", "ship")), ST.scenery(String(sh.get("set", "ship"))) if not ids.has("static " + String(sh.get("set", "ship"))) else [])
		var t1 := Time.get_ticks_msec()
		var n := int(round((sh.t1 - sh.t0) * fps))
		var fb := PackedFloat32Array()
		var c0 := view(ST.camera(sh, sh.t0))      # the light stays where it stands at the start of the shot: upper left of the picture, in front
		var az := deg_to_rad(sh.get("sun", c0)[0])
		var el := deg_to_rad(sh.get("sun", c0)[1])
		var v := Vector3(cos(el) * cos(az), cos(el) * sin(az), sin(el))
		var u := (UP - v * v.z).normalized()
		var r := v.cross(u)
		var l := (r * -0.62 + u * 0.66 + v * 0.50).normalized()
		var f := (r * 0.8 - u * 0.35 + v * 0.45).normalized()
		var sc: Array = sh.shadow
		fb.append_array([n, l.x, l.y, l.z, f.x, f.y, f.z, sc[0].x, sc[0].y, sc[0].z, sc[1], sc[2] if sc.size() > 2 else 6000, sh.get("amb", 0.30), sh.get("fill", 0.26)])
		var used := {sid: 0}
		var order: Array = [sid]
		var f0 := Vector3.ZERO
		var off := Vector2.ZERO
		var far := Vector2.ZERO
		var hor := 0.0
		var tagl: Array = []
		for i in n:
			var t: float = sh.t0 + i / fps
			var cm: Dictionary = ST.camera(sh, t)      # the stars turn with the eye: moved from frame to frame by the angle it has turned
			var fw: Vector3 = (cm.at - cm.eye).normalized()
			var rg := UP.cross(fw).normalized()      # to the right in the picture, as in film/src/main.rs
			var up := rg.cross(fw)
			if up.z < 0.0: up = -up
			var ro := deg_to_rad(cm.get("roll", 0.0))
			var rr := rg * cos(ro) + up * sin(ro)
			var uu := up * cos(ro) - rg * sin(ro)
			if i > 0: off += Vector2(-f0.dot(rr), f0.dot(uu)) / f0.dot(fw) * 800.0 / tan(deg_to_rad(cm.fov) * 0.5) + sh.get("drift", Vector2.ZERO) / fps
			f0 = fw
			far = Vector2(maxf(far.x, absf(off.x)), maxf(far.y, absf(off.y)))
			inst.clear()
			puffs.clear()
			lamps.clear()
			ni = 0
			tags.clear()
			tag = ""
			ST.frame(sh, t)
			fb.append_array(view(cm))
			if sh.has("land"):      # over land the horizon stays on the horizon
				var ty := 800.0 / tan(deg_to_rad(cm.fov) * 0.5) * -fw.z / Vector2(fw.x, fw.y).length()
				if i == 0: hor = ty
				off.y = ty - hor
				far.y = maxf(far.y, absf(off.y))
			var gr: Vector3 = ST.ground(t) if sh.has("land") else Vector3.ZERO
			fb.append_array([off.x, off.y, sh.get("sky", 1.0), gr.x, gr.y, sh.get("land", 0.0)])
			fb.append(ni)
			tagl.append("|".join(tags))
			for k in ni:
				var id := int(inst[k * 13])
				if not used.has(id):
					used[id] = order.size()
					order.append(id)
				inst[k * 13] = used[id]
			fb.append_array(inst)
			fb.append(puffs.size() / 8)
			fb.append_array(puffs)
			fb.append(lamps.size() / 7)
			fb.append_array(lamps)
		var stem := "%s/%s_%s" % [o.out, o.story, sh.name]
		var a := FileAccess.open(stem + ".frm", FileAccess.WRITE)
		a.store_buffer(fb.to_byte_array())
		a.close()
		a = FileAccess.open(stem + ".mesh", FileAccess.WRITE)
		a.store_float(order.size())
		for id: int in order: a.store_buffer(blobs[id])
		a.close()
		if sh.name == "chk":
			a = FileAccess.open(stem + ".names", FileAccess.WRITE)
			for id: int in order: a.store_line(str(ids.find_key(id)))
			a.close()
			a = FileAccess.open(stem + ".tags", FileAccess.WRITE)
			for q: String in tagl: a.store_line(q)
			a.close()
		var pb := PackedFloat32Array()
		for rp in pals:
			for i in 6:
				var c: Color = rp[mini(i, rp.size() - 1)]
				pb.append_array([c.r, c.g, c.b])
		a = FileAccess.open(stem + ".pal", FileAccess.WRITE)
		a.store_buffer(pb.to_byte_array())
		a.close()
		print("SHOT %s sky %d %d %d frames %d pieces %d, ship %.1fs, frames %.1fs" % [sh.name, int(far.x) + 4, int(far.y) + 4, int(hor), n, order.size(), (t1 - t0) / 1000.0, (Time.get_ticks_msec() - t1) / 1000.0])
	quit(0)
