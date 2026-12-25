extends RefCounted
## Shared pieces for the dropship clips (made by `flight`). Metres, x forward, y RIGHT, z up. "Scene space" = what a clip draws in: world minus ground(t).
##
## const FX = preload("../ship_fx.gd")
##
## SHIP   FX.ship(S, T, st)      in effects(): hull, moving guns, legs and flames.      FX.shadow(S, st)   in props(): its ground shadow only.   Several ships: call once per ship
##   Same look as D.build, about 4 times faster (parts are cached), same keys: door ramp gear pod missiles aa aa_yaw grip fine X ... (not cut). fine defaults to 0. Extra keys:
##   "tilts" [4] lean of each thruster (1 = 22 deg, forward flight; may go to -0.7 = braking)   "plumes" [4] thrust 0 cold .. 0.75 hover .. 1.25   order: front right, front left, rear right, rear left
##   "guns" {"rear_l": Vector2(yaw, pitch), "rear_r":, "chin":}  ship frame, yaw 0 = forward, + = right, pitch + = up. Missing = rest
##   "wake" 0..1 the red lights come on from nose to tail (1)      "t" clip time (flame flicker): always pass it
##   Legs are springs: with gear 1 every pad stays on the ground by itself while the hull is lowered (0.30 m) or lifted (0.22 m) or rolled. "spot": Transform3D of the parking place (default identity) keeps the pads from sliding
## FLY    P = FX.path("name", [[t, x, y, z, yaw_deg], ...], LEN, {opt})  cached; st = FX.fly(P, t, {more keys})  gives X, tilts, plumes, t, v (m/s), speed, alt
##   Adds inertia, bank in turns, nose down to go and up to brake, thrusters that lean BEFORE the ship moves, hover bob.
##   opt: "in"/"out": true = already flying at the first / last key (else it rests there)   "mass" 0.30 smoothing (s)   "bank" 1.0  "nose" 1.0  "bob" 1.0   "touch": [t, speed] = pads meet the ground then, at that speed: legs compress and rebound; key z = 0 from there on
##        "travel": true = the clip moves the ground: use  static func ground(t): return FX.travel(P, t)  and X stays near the middle of the canvas
##   FX.light_up(age) -> plume of an engine that was lit age seconds ago (cough, flare, idle 0.30); draw FX.light_up_fx(S, st, engine, age) with it
## GROUND FX.downwash(S, T, t, func(t0): return st at t0, ground)   dust ring, wind streaks and flying bits; strength follows height and thrust on its own. FX.wash(st) = that strength 0..1
##        FX.thump(S, T, st, age, power)  dust kicked out from all four pads at touch-down
## GUNS   FX.aim(st, gun, point) -> Vector2 for "guns"    FX.can(st, gun, point) -> free line of fire?   FX.track(gun, rows, t, st, shift) -> smooth following, see there    FX.muzzle(st, gun, k) -> {"p", "x", "y", "port"}, gun = "rear_l" | "rear_r" (twin barrels, k 0/1) | "chin"
##        FX.tube(st, "belly_l"|"belly_r"|"wing_l"|"wing_r"|"rim0".."rim3"|"roof", k 0-5) -> {"p", "x"} mouth of a missile tube (belly: missiles 1, roof: aa 1)
##        FX.cannon(S, T, t, times, func(t0, i): return FX.muzzle(state(t0), gun, i), func(t0, i): return hit point or null, ground)  flash, tracer, brass, strike at the hit point.  FX.strike = the hit alone
## MISSILE m = FX.missile(S, T, age, from, dir, target, opt) -> {"p", "x", "tf", "hit": seconds since impact}    then FX.blast(S, T, target, m.hit, size, {"air": true for a mid-air hit})    FX.missile_time(...) = flight time
## OTHER  FX.flares(S, T, t, times, func(t0, i): return FX.flare_port(state(t0), i), ground)     FX.incoming(S, T, t, rows, ground) enemy tracers, FX.ricochet(S, T, p, n, age, seed)     FX.burning(S, T, engine, t, since, state, ground, k)
##        FX.shake(X, t, k) rattle     FX.tubes(pt, points, radii, colours, sides) soft tube: every pixel is covered once, so nothing bubbles
## Soft things stay under 60 % cover in total: above that the renderer draws a hard dark line round them. Over the ship's own shadow only 33 % is left, so flames get fainter close to the ground.
const D = preload("dropship2.gd")
const K = preload("veh_kit.gd")
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const UP := Vector3(0, 0, 1)
const U := 1.4
const HB := 3.40
const G := 9.81
const DT := 0.02
const REST := {"rear_l": Vector2(PI - 0.25, 0.0), "rear_r": Vector2(PI + 0.25, 0.0), "chin": Vector2(0.0, -0.1587)}
const CHIN := Vector3(8.75, 0, -1.10)
static var layered := OS.get_environment("SHIP_LAYERS") == "1"      # the picture tool draws the shadow as its own layer: flames may stay bright near the ground

static func tp(v: Vector3) -> Vector3:      # the drawing's own units -> metres in the ship frame
	return v * U + Vector3(0, 0, HB)

static func engine(i: int) -> Vector3:      # hinge point of thruster i in the ship frame
	return tp(Vector3(5.5 if i < 2 else -5.5, 4.15 if i % 2 == 0 else -4.15, 0.95))

static func hs(i: float, k: float) -> float:      # steady noise 0..1
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)

# ================================================================ the ship
static var _comp := {}
static var _last: Array = []      # [state, parts] of the last few ships drawn

static func _piece(name: String, key: Array, grow: bool, make: Callable) -> Array:
	if not _comp.has(name):
		_comp[name] = []
	for c: Array in _comp[name]:
		if c[0] == key:
			return c[1]
	var S: Array = []
	B.rng.seed = 91
	B.lit = 1.0
	D.fine = float(key[0]) > 0.0
	make.call(S)
	if grow:
		D._grow(S, 0)
	for p in S:
		for f in p.f:
			var far := 0.0
			for v: Vector3 in f.w:
				far = maxf(far, v.distance_to(f.w[0]))
			f["big"] = far > 0.45
	(_comp[name] as Array).push_front([key.duplicate(), S])
	if (_comp[name] as Array).size() > 3:
		(_comp[name] as Array).pop_back()
	return S

static func _basis(a: Vector2) -> Basis:
	return Basis(UP, a.x) * Basis(Vector3(0, 1, 0), -a.y)

static func _about(c: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, c - b * c)

static func _split(S: Array, test: Callable) -> void:      # moves what passes the test out of part 0 into a new part 1
	var a: Dictionary = S[0]
	var q := M.part(S, a.layer)
	for k in ["f", "dec"]:
		var keep: Array = []
		for i in (a[k] as Array).size():
			var f: Dictionary = a[k][i]
			var ps: Array = []
			if f.has("w"):
				ps = Array(f.w)
			else:
				for e in ["a", "b"]:
					if f.has(e):
						ps.append(f[e])
			if test.call(k, i, ps):
				q[k].append(f)
			else:
				keep.append(f)
		a[k] = keep
	for p in S:
		p.sum = Vector3.ZERO
		p.n = p.f.size()
		for f in p.f:
			p.sum += f.c

static func _chin(_k: String, _i: int, ps: Array) -> bool:
	var d := Vector3(1.0, 0.0, -0.16).normalized()
	for v: Vector3 in ps:
		if v.z > -0.80:
			return false
		var q := v - CHIN
		if q.length() > 0.50:
			var r := q - Vector3(0, 0.09, 0)
			if r.dot(d) < 0.2 or (r - d * r.dot(d)).length() > 0.13:
				return false
	return true

static func full(st: Dictionary) -> Dictionary:
	var p: Dictionary = st.merged({"fine": 0.0, "wake": 1.0, "t": 0.0, "guns": {}, "spot": Transform3D.IDENTITY}).merged(D.DEF)
	if not p.has("tilts"):
		p["tilts"] = [p.tilt, p.tilt, p.tilt, p.tilt]
	if not p.has("plumes"):
		p["plumes"] = [p.plume, p.plume, p.plume, p.plume]
	return p

static func _build(st: Dictionary) -> Array:
	for l: Array in _last:
		if l[0] == st:
			return l[1]
	var p := full(st)
	var X: Transform3D = p.X
	var T := M.pose(Vector2.ZERO, 0.0)
	var fi := float(p.fine)
	var o: Array = []
	var w := float(p.wake)
	_put(o, _piece("fix", [fi], true, func(S: Array) -> void:
		D.fore(S, T)
		for s: float in [-1.0, 1.0]:
			D.side(S, T, s)
			D.fin(S, T, s)
			D.wing_pod(S, T, s)
		D.roof(S, T)
		D.boom(S, T)), X, w)
	var hd := _piece("head", [fi], true, func(S: Array) -> void:
		D.head(S, T)
		_split(S, _chin))
	_put(o, [hd[0]], X, w)
	var gc: Vector2 = p.guns.get("chin", REST.chin)
	_put(o, [hd[1]], X * _about(tp(CHIN), _basis(gc) * _basis(REST.chin).inverse()), w)
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := _piece(nm, [fi], true, func(S: Array) -> void:
			D.turret(S, T, s, 0.0)
			_split(S, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		_put(o, [tu[0]], X, w)
		var a: Vector2 = p.guns.get(nm, Vector2(PI + s * (0.25 + float(p.gun)), 0.0))
		_put(o, [tu[1]], X * _about(tp(Vector3(-5.5, s * 2.12, 1.82)), _basis(a) * Basis(UP, PI + s * 0.25).inverse()), w)
		_put(o, _piece("launch%d" % int(s), [fi, p.missiles], true, func(S: Array) -> void: D.launcher(S, T, s, float(p.missiles))), X, w)
	_put(o, _piece("roof", [fi, p.aa, p.aa_yaw], true, func(S: Array) -> void: D.roof_bay(S, T, float(p.aa), float(p.aa_yaw))), X, w)
	_put(o, _piece("door", [fi, p.door, p.ramp], true, func(S: Array) -> void: D.door(S, T, float(p.door), float(p.ramp))), X, w)
	for i in 4:
		var th := _piece("eng%d" % i, [fi], true, func(S: Array) -> void: D.thruster(S, T, D.ENG[i][0], D.ENG[i][1], 0.0, 0.0))
		_put(o, [th[0]], X, w)
		_put(o, [th[1]], X * nozzle(i, p.tilts[i]), w)
		var gd := clampf(float(p.gear), 0.0, 1.0)
		var lg := _piece("leg%d" % i, [fi, gd], true, func(S: Array) -> void: D.leg(S, T, i, gd))
		if gd >= 0.97:
			_put_leg(o, lg, i, X, w, pad(p, i))
		else:
			_put_leg(o, lg, i, X, w, Vector3(0, 0, -0.22 * R.ss(0.75, 0.97, gd)))
	if float(p.door) > 0.0:
		_put(o, _piece("cabin", [fi, p.grip], false, func(S: Array) -> void: D.cabin(S, T, float(p.grip))), X, w)
	for i in 6:
		var dr: float = p.pod[i] if i < (p.pod as Array).size() else 0.0
		_put(o, _piece("tube%d" % i, [fi, dr], false, func(S: Array) -> void:
			D.tube(S, T, i, dr)
			if dr <= 1.0:
				D.draw_pod(S, T, i, dr)), X, w)
	_last.push_front([st.duplicate(true), o])
	if _last.size() > 3:
		_last.pop_back()
	return o

static func nozzle(i: int, tilt: float) -> Transform3D:      # how thruster i is turned in the ship frame
	return _about(engine(i), Basis(Vector3(0, 1, 0), 0.38 * tilt))

static func jet(st: Dictionary, i: int) -> Dictionary:      # mouth of thruster i and the way it blows, scene space
	var p := full(st)
	var Z: Transform3D = p.X * nozzle(i, p.tilts[i])
	return {"p": Z * (engine(i) - UP * 2.114), "x": -Z.basis.z}

static func _put(o: Array, parts: Array, X: Transform3D, wake: float) -> void:
	for p in parts:
		_one(o, p, X, wake)

static func _one(o: Array, p: Dictionary, X: Transform3D, wake: float) -> void:
	var bs := X.basis
	var fs: Array = []
	var ds: Array = []
	for f in p.f:
		fs.append({"w": X * (f.w as PackedVector3Array), "n": bs * (f.n as Vector3), "c": X * (f.c as Vector3), "rp": f.rp, "team": f.team, "t": f.t, "dt": f.dt, "edge": f.edge, "glass": f.glass, "big": f.big})
	for d in p.dec:
		var q: Dictionary = d.duplicate()
		var at := Vector3.ZERO
		if d.has("w"):
			at = d.w[0]
			q.w = X * (d.w as PackedVector3Array)
		else:
			at = d.a
			q.a = X * (d.a as Vector3)
			if d.has("b"):
				q.b = X * (d.b as Vector3)
		if d.n != Vector3.ZERO:
			q.n = bs * (d.n as Vector3)
		if wake < 1.0:
			var c: Color = d.col
			if c.r > 0.85 and c.r > c.g * 1.25:
				var on := clampf((wake * 1.30 - clampf((14.5 - at.x) / 30.0, 0.0, 1.0)) / 0.10, 0.0, 1.0)
				q.col = Color(c.r, c.g, c.b, c.a * on) if c.a < 0.98 else Color8(60, 14, 12).lerp(c, on)
		ds.append(q)
	o.append({"layer": p.layer, "bias": p.bias, "f": fs, "dec": ds, "sum": bs * (p.sum as Vector3) + X.origin * float(p.n), "n": p.n})

static func pad_point(i: int) -> Vector3:      # middle of the sole of leg i, ship frame, as drawn
	var e: Array = D.GEAR[i]
	return tp(Vector3(float(e[0]) - (0.22 if i < 2 else -0.22), float(e[1]) * (2.52 if i < 2 else 2.62), -HB / U))

## Where pad i must go, as a shift in the ship frame away from its drawn place.
static func pad(p: Dictionary, i: int) -> Vector3:
	var X: Transform3D = p.X
	var c := pad_point(i)
	var w := X * c
	var home: Vector3 = (p.get("spot", Transform3D.IDENTITY) as Transform3D) * c
	var hold := 1.0 - R.ss(0.22, 0.42, w.z)
	if Vector2(home.x - w.x, home.y - w.y).length() > 1.2:
		hold = 0.0
	var goal := Vector3(lerpf(w.x, home.x, hold), lerpf(w.y, home.y, hold), clampf(0.0, w.z - 0.22, w.z + 0.30))
	return X.basis.inverse() * (goal - w)

static func _put_leg(o: Array, parts: Array, i: int, X: Transform3D, wake: float, mv: Vector3) -> void:
	var e: Array = D.GEAR[i]
	var top := tp(Vector3(e[0], float(e[1]) * (float(e[2]) - (0.02 if i < 2 else 0.0)), e[3]))
	var kn := pad_point(i) + UP * 0.70
	var d := (kn - top).normalized()
	var l := top.distance_to(kn)
	var mvp := func(v: Vector3) -> Vector3: return v + mv * clampf(((v - top).dot(d) / l - 0.65) / 0.33, 0.0, 1.0)
	for p in parts:
		var q: Dictionary = p.duplicate()
		q.f = (p.f as Array).map(func(f: Dictionary) -> Dictionary:
			var g: Dictionary = f.duplicate()
			var w := PackedVector3Array()
			for v in f.w:
				w.append(mvp.call(v))
			g.w = w
			return g)
		q.dec = (p.dec as Array).map(func(f: Dictionary) -> Dictionary:
			var g: Dictionary = f.duplicate()
			for k in ["a", "b"]:
				if f.has(k):
					g[k] = mvp.call(f[k])
			if f.has("w"):
				var w := PackedVector3Array()
				for v in f.w:
					w.append(mvp.call(v))
				g.w = w
			return g)
		_one(o, q, X, wake)

static func ship(S: Array, _T: Dictionary, st: Dictionary) -> void:
	S.append_array(_build(st))
	var p := full(st)
	for i in 4:
		if float(p.plumes[i]) > 0.01:
			var j := jet(p, i)
			flame(S, j.p, j.x, 0.86 * U, float(p.plumes[i]), float(p.t), i, 6.0, float(st.get("dim", 1.0)))

static func shadow(S: Array, st: Dictionary) -> void:
	for p in _build(st):
		var q := M.part(S, p.layer)
		for f in p.f:
			if f.big:
				q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n

# ================================================================ soft things
## Tube through pts with a radius and a colour at every point: only the wall that faces the camera is drawn, so its cover is even.
static func tubes(pt: Dictionary, pts: Array, rad: Array, cols: Array, n := 8) -> void:
	var rows: Array = []
	var u := Vector3.ZERO
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
		if d.length() < 0.0001:
			d = UP
		d = d.normalized()
		if u == Vector3.ZERO:
			u = d.cross(UP if absf(d.z) < 0.9 else Vector3(1, 0, 0)).normalized()
		u = (u - d * u.dot(d)).normalized()
		var v := d.cross(u)
		var r: Array = []
		for k in n:
			var a := TAU * k / n
			r.append((pts[i] as Vector3) + (u * cos(a) + v * sin(a)) * float(rad[i]))
		rows.append(r)
	for i in pts.size() - 1:
		var col: Color = (cols[i] as Color).lerp(cols[i + 1], 0.5)
		if col.a < 0.004:
			continue
		var m: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for k in n:
			var j := (k + 1) % n
			var q := PackedVector3Array([rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]])
			var nn := (q[2] - q[0]).cross(q[3] - q[1])
			if nn.length_squared() < 1e-12:
				continue
			nn = nn.normalized()
			if nn.dot((q[0] + q[1] + q[2] + q[3]) * 0.25 - m) < 0.0:
				nn = -nn
			if nn.z < -0.88:
				continue
			pt.dec.append({"k": "poly", "w": q, "col": col, "team": false, "n": nn})

static func cap(z: float) -> float:      # how much cover soft things may have at height z over the ship's own shadow
	return 0.57 if layered else lerpf(0.33, 0.57, R.ss(5.0, 13.0, z))

const FL := [[1.00, 1.00, Color(1.0, 0.30, 0.06), 0.45], [0.86, 0.90, Color(1.0, 0.42, 0.10), 0.55], [0.70, 0.76, Color(1.0, 0.62, 0.20), 0.9], [0.52, 0.60, Color(1.0, 0.86, 0.52), 1.5], [0.34, 0.42, Color(1.0, 0.96, 0.78), 1.9]]
## Jet flame from o along ax. r = nozzle radius, k = thrust 0..1.25 (len1 metres long at 1 for a ship's nozzle), t for the flicker.
static func flame(S: Array, o: Vector3, ax: Vector3, r: float, k: float, t: float, seed := 0, len1 := 6.0, dim := 1.0) -> void:
	var pt := M.part(S, 2)
	var fr := floorf(t * 25.0 + 0.5)
	var L := len1 * r / 1.2 * (0.20 + 0.80 * k) * (1.0 + 0.09 * (hs(fr, seed) - 0.5) + 0.05 * sin(t * 31.0 + seed * 2.0))
	var hit := 1.0
	if ax.z < -0.05:
		hit = clampf((o.z - 0.05) / (-ax.z * L), 0.02, 1.0)      # the ground cuts it off
	var c := cap(o.z) * clampf(0.35 + k * 0.75, 0.0, 1.0) * dim
	var m := 7
	for q: Array in FL:
		var a := 1.0 - pow(1.0 - c, float(q[3]) / 5.3)
		var pts: Array = []
		var rad: Array = []
		var cols: Array = []
		for i in m + 1:
			var s := minf(pow(float(i) / m, 1.15) * float(q[1]), hit)
			var w := s / float(q[1])
			pts.append(o + ax * L * s + Vector3(hs(fr, seed + 3) - 0.5, hs(fr, seed + 5) - 0.5, 0) * 0.16 * s * r)
			rad.append(r * float(q[0]) * (0.90 + 0.14 * sin(minf(w * 9.0, PI))) * pow(maxf(0.0, 1.0 - w), 0.62) * (1.0 + 0.05 * sin(w * 24.0 - t * 40.0)) + 0.004)
			var cc: Color = q[2]
			cols.append(Color(cc.r, cc.g * (1.0 - 0.25 * w), cc.b * (1.0 - 0.4 * w), a * pow(maxf(0.0, 1.0 - w), 0.55)))
		tubes(pt, pts, rad, cols, 10)
	if hit < 0.98:      # it splashes on the ground
		var g := o + ax * L * hit
		for i in 7:
			_disc(pt, Vector3(g.x, g.y, 0.03 + 0.01 * i), r * (2.8 - 0.36 * i) * (1.0 - hit * 0.5), Color(1.0, 0.40 + 0.08 * i, 0.10 + 0.07 * i, 0.042 * minf(k, 1.0) * (1.0 - hit * 0.4)), 14)

static func _disc(pt: Dictionary, c: Vector3, r: float, col: Color, n := 9, ph := 0.0, sq := 1.0) -> void:
	var w := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var x := cos(a) * r
		var y := sin(a) * r * sq
		w.append(c + Vector3(x * cos(ph) - y * sin(ph), x * sin(ph) + y * cos(ph), 0))
	pt.dec.append({"k": "poly", "w": w, "col": col, "team": false, "n": Vector3.ZERO})

static func soft(pt: Dictionary, c: Vector3, r: float, col: Color) -> void:      # round patch that thins out to its rim; col.a = cover in the middle
	var a := 1.0 - pow(1.0 - col.a, 0.25)
	for e in 4:
		R.puff(pt, c, r * (1.0 - 0.22 * e), Color(col.r, col.g, col.b, a))

static func light_up(a: float) -> float:      # cough, flare-up, idle
	if a <= 0.0:
		return 0.0
	var cough := 0.16 * exp(-pow((a - 0.06) / 0.035, 2.0)) + 0.10 * exp(-pow((a - 0.17) / 0.03, 2.0))
	return cough + R.ss(0.24, 0.36, a) * (0.30 + 0.62 * exp(-maxf(0.0, a - 0.36) * 5.0))

static func light_up_fx(S: Array, st: Dictionary, i: int, a: float) -> void:      # a breath of burnt fuel that rolls out from under the nozzle
	if a < 0.0 or a > 1.6:
		return
	var pt := M.part(S, 8)
	var c: Vector3 = jet(st, i).p
	for j in 5:
		var b := a - 0.05 - 0.05 * j
		if b < 0.0 or b > 1.2:
			continue
		var g := b / 1.2
		var h := hs(j, i)
		var q := c + Vector3(cos(h * TAU), sin(h * TAU), 0) * (0.3 + 1.7 * sqrt(g)) + Vector3(0, 0, -1.2 * minf(1.0, b * 3.0) + 0.9 * g)
		for e in 3:
			R.puff(pt, q + UP * 0.02 * e, (0.5 + 1.0 * sqrt(g)) * (1.0 - 0.28 * e), Color(0.36, 0.34, 0.33, 0.055 * (1.0 - g)))

# ================================================================ dust under the ship
static func wash(st: Dictionary) -> float:
	var p := full(st)
	var k := 0.0
	for v in p.plumes:
		k += float(v) * 0.25
	var z: float = (p.X as Transform3D).origin.z
	return clampf(k * 1.25, 0.0, 1.0) * clampf(1.0 - z / 17.0, 0.0, 1.0)

static func downwash(S: Array, T: Dictionary, t: float, at: Callable, ground := Callable(), amount := 1.0) -> void:
	var pt := M.part(S, 7)
	var cache := {}
	var put := func(rate: float, life: float, sal: float, f: Callable) -> void:
		var n0 := int(floor(t * rate))
		for j in int(life * rate) + 1:
			var i := n0 - j
			var t0 := i / rate
			var a := t - t0
			if a < 0.0 or a > life:
				continue
			var key := int(round(t0 * 25.0))      # the ship's state is looked up 25 times a second at most
			if not cache.has(key):
				var s := full(at.call(key / 25.0))
				var cs: Array = []
				for e in 4:
					var q := jet(s, e)
					cs.append((q.p as Vector3) + (q.x as Vector3) * ((q.p as Vector3).z / maxf(0.3, -(q.x as Vector3).z)))
				cache[key] = [wash(s), cs, (s.X as Transform3D).origin]
			var c: Array = cache[key]
			if float(c[0]) < 0.03:
				continue
			var e := posmod(i, 4)
			var hub: Vector3 = c[1][e]
			var h := hs(i, sal)
			var away := hub - (c[2] as Vector3)
			var an := atan2(away.y, away.x) + (h - 0.5) * 4.4
			f.call(i, a, a / life, float(c[0]) * amount, hub + R.gshift(ground, t0, a), Vector3(cos(an), sin(an), 0), hs(i, sal + 1.7))
	put.call(56.0, 1.8, 0.3, func(i: int, a: float, g: float, k: float, hub: Vector3, d: Vector3, h: float) -> void:      # dust rolling outward
		var v := 9.0 + 9.0 * k * (0.6 + 0.8 * h)
		var c := hub + d * (1.6 + v * (1.0 - exp(-2.0 * a)) / 2.0) + UP * (0.10 + 1.5 * g * g * (0.4 + h))
		var r := (0.8 + 2.4 * sqrt(g)) * (0.75 + 0.5 * h)
		var al := (0.115 if layered else 0.068) * k * pow(1.0 - g, 1.2) * minf(1.0, a * 9.0)
		for e in 5:      # long soft rolls lying across the wind
			_disc(pt, c + UP * 0.07 * e, r * (1.45 - 0.27 * e), Color(0.76, 0.72, 0.60, al * 0.58), 11, atan2(d.y, d.x) + PI * 0.5 + (h - 0.5) * 0.7, 0.52))
	put.call(56.0, 0.42, 5.1, func(i: int, a: float, g: float, k: float, hub: Vector3, d: Vector3, h: float) -> void:      # wind streaks along the ground
		var s := 1.5 + 21.0 * a * (0.7 + 0.5 * h)
		M.dline(pt, T, hub + d * s + UP * 0.05, hub + d * (s + 0.9 + 1.1 * h) + UP * 0.05, Color(0.85, 0.83, 0.72, 0.26 * k * sin(PI * g))))
	put.call(34.0, 0.9, 9.4, func(i: int, a: float, g: float, k: float, hub: Vector3, d: Vector3, h: float) -> void:      # bits of soil and grass, thrown flat, skipping
		var z := absf((1.2 + 2.6 * h * k) * a * sin(PI * minf(1.0, a * 2.2)) * (1.0 - g)) * 0.8 + 0.04
		var c := hub + d * (1.8 + 15.0 * k * (0.5 + h) * (1.0 - exp(-1.9 * a)) / 1.9) + UP * z
		var w := Vector3(cos(a * 30.0 + i), sin(a * 30.0 + i), 0.5 * sin(a * 23.0)) * (0.10 + 0.12 * h)
		M.dline(pt, T, c - w, c + w, Color(0.24, 0.21, 0.15, 0.55 * minf(1.0, k * 2.0)) if i % 3 != 0 else Color(0.55, 0.56, 0.36, 0.55 * minf(1.0, k * 2.0))))

static func thump(S: Array, T: Dictionary, st: Dictionary, a: float, power := 1.0) -> void:
	if a < 0.0 or a > 1.3:
		return
	var p := full(st)
	var pt := M.part(S, 7)
	var g := a / 1.3
	for i in 4:
		var c: Vector3 = (p.X as Transform3D) * pad_point(i)
		c.z = 0.0
		for j in 9:
			var an := j * 0.698 + i
			var h := hs(j, i + 2.0)
			var q := c + Vector3(cos(an), sin(an), 0) * (0.9 + 3.4 * power * (1.0 - exp(-4.0 * a)) * (0.6 + 0.6 * h)) + UP * (0.1 + 0.7 * g * h)
			for k in 2:
				_disc(pt, q + UP * 0.08 * k, (0.35 + 1.1 * sqrt(g)) * (1.0 - 0.35 * k), Color(0.76, 0.72, 0.60, 0.10 * power * pow(1.0 - g, 1.3)), 8, h * 5.0, 0.75)
			if a < 0.5:
				var z := maxf(0.03, (1.6 + 1.6 * h) * a - 4.9 * a * a)
				var d := Vector3(cos(an + 0.3), sin(an + 0.3), 0) * (0.8 + 4.5 * a * (0.5 + h)) + UP * z
				M.dline(pt, T, c + d, c + d * 1.03 + UP * 0.05, Color(0.24, 0.21, 0.15, 0.58))

# ================================================================ flying
static var _paths := {}

static func _track(ks: Array, c: int, t: float, op0: bool, op1: bool) -> float:      # smooth curve through column c; open ends carry on straight
	var n := ks.size()
	var sl := func(i: int) -> float: return (float(ks[i + 1][c]) - float(ks[i][c])) / (float(ks[i + 1][0]) - float(ks[i][0]))
	if n == 1:
		return ks[0][c]
	if t <= float(ks[0][0]):
		return float(ks[0][c]) + ((t - float(ks[0][0])) * float(sl.call(0)) if op0 else 0.0)
	if t >= float(ks[n - 1][0]):
		return float(ks[n - 1][c]) + ((t - float(ks[n - 1][0])) * float(sl.call(n - 2)) if op1 else 0.0)
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h := float(ks[i + 1][0]) - float(ks[i][0])
	var s := (t - float(ks[i][0])) / h
	var tn := func(j: int) -> float:
		if j == 0:
			return sl.call(0) if op0 else 0.0
		if j == n - 1:
			return sl.call(n - 2) if op1 else 0.0
		var d0: float = sl.call(j - 1)
		var d1: float = sl.call(j)
		if d0 * d1 <= 0.0:
			return 0.0
		var h0 := float(ks[j][0]) - float(ks[j - 1][0])
		var h1 := float(ks[j + 1][0]) - float(ks[j][0])
		return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)
	var a := float(ks[i][c])
	var b := float(ks[i + 1][c])
	return (2 * s * s * s - 3 * s * s + 1) * a + (s * s * s - 2 * s * s + s) * h * float(tn.call(i)) + (3 * s * s - 2 * s * s * s) * b + (s * s * s - s * s) * h * float(tn.call(i + 1))

static func _soft(a: PackedFloat32Array, sig: float) -> PackedFloat32Array:      # three box filters = a bell
	var n := a.size()
	var w := maxi(1, int(round(sig / DT)))
	for pass_ in 3:
		var o := PackedFloat32Array()
		o.resize(n)
		var sum := 0.0
		for i in range(-w, w + 1):
			sum += a[clampi(i, 0, n - 1)]
		for i in n:
			o[i] = sum / float(2 * w + 1)
			sum += a[clampi(i + w + 1, 0, n - 1)] - a[clampi(i - w, 0, n - 1)]
		a = o
	return a

static func _diff(a: PackedFloat32Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for i in a.size():
		var j := mini(i + 1, a.size() - 1)
		var k := maxi(i - 1, 0)
		o.append((a[j] - a[k]) / (DT * (j - k)))
	return o

const T0 := -3.0      # the tables start this long before the clip
static func path(name: String, ks: Array, len: float, opt := {}) -> Dictionary:
	if _paths.has(name):
		return _paths[name]
	var n := int((len + 2.0 - T0) / DT) + 1
	var mass: float = opt.get("mass", 0.30)
	var tb: Array = []
	for c in range(1, 5):
		var a := PackedFloat32Array()
		for i in n:
			a.append(_track(ks, c, T0 + i * DT, opt.get("in", false), opt.get("out", false)) if c != 4 else deg_to_rad(_track(ks, 4, T0 + i * DT, false, false)))
		tb.append(_soft(a, mass * 0.58))
	if opt.has("touch"):
		var tt: float = opt.touch[0]
		var v0: float = opt.touch[1]
		var w := TAU * 0.95
		for i in n:
			var t := T0 + i * DT
			if t >= tt:
				tb[2][i] = -v0 / w * exp(-2.6 * (t - tt)) * sin(w * (t - tt))
			else:
				tb[2][i] = lerpf(tb[2][i], v0 * (tt - t), R.ss(tt - 0.9, tt - 0.05, t))
	var vx := _diff(tb[0])
	var vy := _diff(tb[1])
	var vz := _diff(tb[2])
	var af := PackedFloat32Array()      # forward, right, up acceleration in the heading frame
	var ar := PackedFloat32Array()
	var vf := PackedFloat32Array()
	var ax := _diff(vx)
	var ay := _diff(vy)
	for i in n:
		var c := cos(tb[3][i])
		var s := sin(tb[3][i])
		af.append(ax[i] * c + ay[i] * s)
		ar.append(-ax[i] * s + ay[i] * c)
		vf.append(vx[i] * c + vy[i] * s)
	var az := _soft(_diff(vz), 0.10)
	af = _soft(af, 0.20)
	ar = _soft(ar, 0.20)
	var nose := PackedFloat32Array()
	var bank := PackedFloat32Array()
	var tilt := PackedFloat32Array()
	var kn: float = opt.get("nose", 1.0)
	var kb: float = opt.get("bank", 1.0)
	for i in n:
		var l := mini(i + int(0.30 / DT), n - 1)      # the thrusters lead, the hull follows
		var h := maxi(i - int(0.06 / DT), 0)
		nose.append((-0.60 * atan2(af[h], G) - 0.055 * clampf(vf[h] / 30.0, -1.0, 1.0)) * kn)
		bank.append(atan2(ar[h], G) * kb)
		tilt.append(clampf(af[l] / 5.0 + vf[l] * 0.014, -0.75, 1.15))
	nose = _soft(nose, 0.12)
	bank = _soft(bank, 0.12)
	var P := {"n": n, "x": tb[0], "y": tb[1], "z": tb[2], "yaw": tb[3], "vx": vx, "vy": vy, "vz": vz, "az": az, "nose": nose, "bank": bank, "tilt": _soft(tilt, 0.08),
		"rr": _soft(_diff(_diff(bank)), 0.06), "pr": _soft(_diff(_diff(nose)), 0.06), "bob": opt.get("bob", 1.0), "travel": opt.get("travel", false)}
	_paths[name] = P
	return P

static func _v(P: Dictionary, k: String, t: float) -> float:
	var s := clampf((t - T0) / DT, 0.0, float(int(P.n) - 1.001))
	var i := int(s)
	var a: PackedFloat32Array = P[k]
	return lerpf(a[i], a[i + 1], s - i)

static func travel(P: Dictionary, t: float) -> Vector2:
	return Vector2(_v(P, "x", t), _v(P, "y", t))

static func _bob(P: Dictionary, t: float) -> Dictionary:
	var v := Vector2(_v(P, "vx", t), _v(P, "vy", t)).length()
	var k: float = float(P.bob) * (1.0 - 0.75 * R.ss(3.0, 14.0, v)) * R.ss(0.15, 2.5, _v(P, "z", t))
	return {"k": k, "p": Vector3(0.10 * sin(t * 1.31 + 0.4) + 0.04 * sin(t * 2.7), 0.12 * sin(t * 1.07 + 2.0) + 0.04 * sin(t * 2.3 + 1.0), 0.15 * sin(t * 1.9) + 0.06 * sin(t * 3.1 + 0.7)) * k,
		"r": (0.016 * sin(t * 1.23 + 1.1) + 0.007 * sin(t * 2.9)) * k, "n": (0.011 * sin(t * 1.43) + 0.005 * sin(t * 3.3 + 2.0)) * k}

static func fly(P: Dictionary, t: float, more := {}) -> Dictionary:
	var b := _bob(P, t)
	var c := _bob(P, t + 0.25)      # what the thrusters are already correcting
	var o := Vector3(_v(P, "x", t), _v(P, "y", t), _v(P, "z", t)) + (b.p as Vector3)
	if P.travel:
		var g := travel(P, t)
		o -= Vector3(g.x, g.y, 0)
	var bank := _v(P, "bank", t) + float(b.r)
	var nose := _v(P, "nose", t) + float(b.n)
	var X := Transform3D(Basis(UP, _v(P, "yaw", t)) * Basis(Vector3(0, 1, 0), -nose) * Basis(Vector3(1, 0, 0), -bank), o)
	var rr := clampf(_v(P, "rr", t + 0.10) * 0.10, -0.22, 0.22) + (float(c.r) - float(b.r)) * 6.0
	var pr := clampf(_v(P, "pr", t + 0.10) * 0.10, -0.22, 0.22) + (float(c.n) - float(b.n)) * 6.0
	var lift := 0.72 * (1.0 + _v(P, "az", t + 0.05) / G) / maxf(0.5, cos(bank)) - (float(c.p.z) - float(b.p.z)) * 0.35
	var tl := _v(P, "tilt", t)
	var yr := (_v(P, "yaw", t + 0.35) - _v(P, "yaw", t + 0.15)) * 1.6      # turning on the spot: one side leans forward, the other back
	var pl: Array = []
	var ti: Array = []
	for i in 4:
		var s := 1.0 if i % 2 == 0 else -1.0
		pl.append(clampf(lift - s * rr + (pr if i < 2 else -pr), 0.12, 1.25))
		ti.append(clampf(tl - s * clampf(yr, -0.5, 0.5) + (float(b.n) - float(c.n)) * 9.0, -0.8, 1.2))
	var v := Vector3(_v(P, "vx", t), _v(P, "vy", t), _v(P, "vz", t))
	var st := {"X": X, "tilts": ti, "plumes": pl, "t": t, "v": v, "speed": Vector2(v.x, v.y).length(), "alt": _v(P, "z", t)}
	st.merge(more, true)
	return st

## The same transform with a quick rattle on top (engines spooling, hits): k 1 = 1 cm and a tenth of a degree.
static func shake(X: Transform3D, t: float, k: float) -> Transform3D:
	var o := Vector3(sin(t * 71.0) + sin(t * 113.0 + 1.0), sin(t * 83.0 + 2.0) + sin(t * 127.0), sin(t * 97.0 + 0.5) + sin(t * 61.0 + 3.0)) * 0.006 * k
	return X * Transform3D(Basis(Vector3(1, 0, 0), 0.0018 * k * sin(t * 67.0 + 1.0)) * Basis(Vector3(0, 1, 0), 0.0014 * k * sin(t * 89.0)), o)

# ================================================================ guns
static func pivot(gun: String) -> Vector3:
	return tp(CHIN) if gun == "chin" else tp(Vector3(-5.5, -2.12 if gun == "rear_l" else 2.12, 1.82))

static func aim(st: Dictionary, gun: String, point: Vector3) -> Vector2:
	var l: Vector3 = (st.get("X", Transform3D.IDENTITY) as Transform3D).affine_inverse() * point - pivot(gun)
	return Vector2(atan2(l.y, l.x), atan2(l.z, Vector2(l.x, l.y).length()))

static func _out(gun: String, yaw: float) -> float:      # rear guns: 0 = straight aft, + = outward and round to the front, PI = straight ahead
	return wrapf(PI - (1.0 if gun == "rear_r" else -1.0) * yaw, -PI * 0.5, PI * 1.5)

static func low(gun: String, yaw: float) -> float:      # how far down the gun can look that way without hitting its own ship
	if gun == "chin":
		return -1.40 if absf(wrapf(yaw, -PI, PI)) < 1.9 else 9.0
	var a := _out(gun, yaw)
	if a < -0.12:
		return 0.80 if a > -0.9 else 0.35
	return -0.62 if a < 0.60 else (-0.62 + (a - 0.60) / 0.15 * 0.58 if a < 0.75 else (-0.04 if a < PI + 0.03 else 0.35))

static func can(st: Dictionary, gun: String, point: Vector3) -> bool:
	var a := aim(st, gun, point)
	return a.y > low(gun, a.x) and a.y < (0.10 if gun == "chin" else 1.35)

## Where a gun looks at time t. rows: [[t, target, swing time], ...], target = a point in scene space (Vector3), a fixed direction (Vector2) or null = rest.
## shift: added to every point (use Vector3(-g.x, -g.y, 0) with g = ground(t) when the points are world points). The gun keeps following its point while the ship moves; rear guns swing round the outside, never through the hull.
static func track(gun: String, rows: Array, t: float, st: Dictionary, shift := Vector3.ZERO) -> Vector2:
	var val := func(q) -> Vector2:
		var a: Vector2 = REST[gun]
		if q is Vector3:
			a = aim(st, gun, q + shift)
		elif q is Vector2:
			a = q
		if gun == "chin":
			return Vector2(clampf(a.x, -1.89, 1.89), a.y)
		return Vector2(_out(gun, a.x), maxf(a.y, low(gun, a.x)))      # already lifted over the tail where it must be: no jump on the way
	var cur: Vector2 = val.call(null)
	for r: Array in rows:
		var d := t - float(r[0])
		if d <= 0.0:
			break
		var g: Vector2 = val.call(r[1])
		var s := d / float(r[2] if r.size() > 2 else 0.55)
		var over := 0.0 if s >= 1.6 else 0.035 * sin(clampf((s - 0.75) / 0.85, 0.0, 1.0) * TAU) * exp(-s)      # a touch too far, then back
		var gap := g - cur
		cur = cur + gap * R.ss(0.0, 1.0, s) + gap.limit_length(1.2) * over
	if gun != "chin":
		cur.x = (1.0 if gun == "rear_r" else -1.0) * (PI - cur.x)
	cur.y = clampf(cur.y, low(gun, cur.x), 0.10 if gun == "chin" else 1.35)
	return cur

static func muzzle(st: Dictionary, gun: String, k := 0) -> Dictionary:
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var a: Vector2 = st.get("guns", {}).get(gun, REST[gun])
	var b := X.basis * _basis(a)
	var c := X * pivot(gun)
	var m := Vector3(1.57, 0.09, 0.0) if gun == "chin" else Vector3(1.92, -0.085 if k % 2 == 0 else 0.085, 0.02)
	return {"p": c + b * m * U, "x": b.x, "y": b.y * (1.0 if k % 2 == 1 or gun == "chin" else -1.0), "port": c + b * Vector3(0.25, 0.22 if k % 2 == 1 else -0.22, -0.05) * U}

static func tube(st: Dictionary, name: String, k: int) -> Dictionary:
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var s := -1.0 if name.ends_with("_l") else 1.0
	var o := Vector3.ZERO
	var b := Basis.IDENTITY
	if name.begins_with("belly"):
		var e := R.ss(0.0, 0.8, float(st.get("missiles", 1.0)))
		b = _basis(Vector2(0, -0.20 * e))
		o = Vector3(1.72, s * lerpf(1.94, 2.36, e), lerpf(0.02, -0.50, e)) + b * Vector3(1.20, -0.27 + 0.27 * (k % 3), -0.15 + 0.30 * int(k / 3.0))
	elif name.begins_with("wing"):
		o = Vector3(6.85, s * 2.36 - 0.145 + (k % 2) * 0.29, -0.145 + int(k / 2.0) * 0.255)
	elif name.begins_with("rim"):
		var i := int(name.right(1))
		var an := TAU * k / 6.0
		var tl: Array = full(st).tilts
		var N := nozzle(i, tl[i])
		var y := 4.15 + 1.66
		return {"p": X * N * tp(Vector3((5.5 if i < 2 else -5.5) + 1.50, (y if i % 2 == 0 else -y) + cos(an) * 0.26, 1.0 + sin(an) * 0.26)), "x": (X.basis * N.basis).x}
	else:
		var up := float(st.get("aa", 1.0))
		b = _basis(Vector2(float(st.get("aa_yaw", 0.0)), 0.45 * R.ss(0.6, 1.0, up)))
		o = Vector3(-3.55, 0, 2.542 + 0.42 * R.ss(0.3, 1.0, up)) + b * Vector3(0.84, -0.28 + 0.28 * (k % 3), -0.12 + 0.24 * int(k / 3.0))
	return {"p": X * tp(o), "x": X.basis * b.x}

static func _vel(ground: Callable, t0: float) -> Vector3:
	if not ground.is_valid():
		return Vector3.ZERO
	var g: Vector2 = (ground.call(t0 + 0.02) - ground.call(t0 - 0.02)) / 0.04
	return Vector3(g.x, g.y, 0)

static func streak(S: Array, T: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, core: Color) -> void:      # tracer
	var pt := M.part(S, 8)
	M.cyl(pt, T, (a + b) * 0.5, b - a, r * 0.6, a.distance_to(b) * 0.5, 5, R.flat(col), {"edge": false}, 0.0, r)
	M.dline(pt, T, a.lerp(b, 0.45), b, core)

## Aimed autocannon fire. times: one entry per shot (0.09-0.12 s apart, bursts of 3-6). mz(t0, i) -> FX.muzzle(...), hit(t0, i) -> point struck (scene space at t0) or null.
static func cannon(S: Array, T: Dictionary, t: float, times: Array, mz: Callable, hit: Callable, ground := Callable(), size := 1.0) -> void:
	var pt := M.part(S, 8)
	for i in times.size():
		var t0: float = times[i]
		var d := t - t0
		if d < 0.0 or d > 1.7:
			continue
		var m: Dictionary = mz.call(t0, i)
		var back := R.gshift(ground, t0, d)
		var p: Vector3 = m.p
		var x: Vector3 = m.x
		if d < 0.045:      # flash at the muzzle: it rides with the gun
			for q: Array in [[x, 1.5, 0.20], [(m.y as Vector3) + x * 0.5, 0.6, 0.11], [x * 0.5 - (m.y as Vector3), 0.6, 0.11]]:
				var e: Vector3 = (q[0] as Vector3).normalized() * float(q[1]) * size
				tubes(pt, [p, p + e * 0.35, p + e], [0.07 * size, float(q[2]) * size, 0.01], [Color(1.0, 0.95, 0.75, 0.36), Color(1.0, 0.75, 0.35, 0.30), Color(1.0, 0.45, 0.12, 0.14)], 6)
		elif d < 0.45:
			var g := d / 0.45
			R.puff(pt, p + back * 0.6 + x * (0.5 + 1.0 * g) + UP * 0.4 * g, (0.18 + 0.5 * g) * size, Color(0.72, 0.70, 0.67, 0.11 * (1.0 - g)))
		var h = hit.call(t0, i)
		var far := p.distance_to(h) if h != null else 150.0
		var s := 2.0 + 330.0 * d
		if s < far and s < 150.0:
			streak(S, T, p + back + x * maxf(1.0, s - 5.5), p + back + ((h as Vector3) - p).normalized() * s if h != null else p + back + x * s, 0.050 * size, Color8(255, 70, 40), Color8(255, 215, 180))
		elif h != null:
			strike(S, T, (h as Vector3) + back, d - (far - 2.0) / 330.0, i, size)
		if d < 1.5:
			var j := hs(i, 4.0)
			var v := _vel(ground, t0) + (m.y as Vector3) * (1.6 + j) - x * 0.6 + UP * (0.5 + 0.8 * j)
			var c := R.bounce(m.port, v, d, 0.03, 0.4, 0.3, j * 6.0, 15.0)
			if (c[0] as Vector3).z > 0.05 or d < 1.2:
				M.cyl(pt, T, (c[0] as Vector3) + back, c[1], 0.030, 0.10, 5, R.flat(Color8(196, 150, 70)), {"edge": false})

static func strike(S: Array, T: Dictionary, p: Vector3, d: float, seed := 0, size := 1.0) -> void:      # a shell hits the ground
	if d < 0.0 or d > 0.9:
		return
	var pt := M.part(S, 8)
	if d < 0.06:
		for e in 3:
			R.puff(pt, p + UP * 0.12, (0.42 - 0.12 * e) * size, [Color(1.0, 0.45, 0.12, 0.15), Color(1.0, 0.7, 0.3, 0.15), Color(1.0, 0.95, 0.8, 0.22)][e])
	var g := d / 0.9
	var lean := Vector3(hs(seed, 1.0) - 0.5, hs(seed, 2.0) - 0.5, 0) * 0.8
	var hgt := (1.7 * (1.0 - exp(-9.0 * d)) - 0.9 * d * d) * size
	tubes(pt, [p, p + (lean * 0.4 + UP * 0.5) * hgt, p + (lean + UP) * hgt], [(0.18 + 0.35 * g) * size, (0.24 + 0.6 * g) * size, (0.10 + 0.6 * g) * size], [Color(0.50, 0.45, 0.35, 0.34 * (1.0 - g)), Color(0.60, 0.56, 0.45, 0.30 * (1.0 - g)), Color(0.66, 0.62, 0.50, 0.05 * (1.0 - g))], 7)
	for j in 5:
		var h := hs(j, seed)
		var v := Vector3(cos(h * TAU), sin(h * TAU), 0) * (1.2 + 2.0 * hs(j, seed + 9)) + UP * (3.0 + 2.6 * h)
		var q := v * d - UP * 4.9 * d * d
		if q.z > 0.0:
			M.dline(pt, T, p + q * size, p + (q + v * 0.018) * size, Color8(62, 52, 38) if j > 1 else Color8(255, 180, 90))

# ================================================================ missiles, explosions
static func _curve(from: Vector3, dir: Vector3, to: Vector3, opt: Dictionary) -> Array:      # points along the flight, and the distance flown at each
	var l := from.distance_to(to)
	var a := from + dir.normalized() * l * float(opt.get("bow", 0.35))
	var b := to - (opt.get("dive", (to - from).normalized() * 0.8 - UP * 0.35) as Vector3).normalized() * l * 0.30
	var o: Array = []
	var s := 0.0
	for i in 25:
		var u := i / 24.0
		var p := from * pow(1 - u, 3) + a * 3 * u * pow(1 - u, 2) + b * 3 * u * u * (1 - u) + to * u * u * u
		if i > 0:
			s += p.distance_to(o[i - 1][0])
		o.append([p, s])
	return o

static func _far(d: float, opt: Dictionary) -> float:      # metres flown d seconds after launch
	var v0: float = opt.get("v0", 22.0)
	var ac: float = opt.get("acc", 150.0)
	var vm: float = opt.get("speed", 110.0)
	var tb := (vm - v0) / ac
	return v0 * d + 0.5 * ac * d * d if d < tb else v0 * tb + 0.5 * ac * tb * tb + vm * (d - tb)

static func _when(s: float, opt: Dictionary) -> float:
	var a := 0.0
	var b := 30.0
	for i in 26:
		var m := (a + b) * 0.5
		if _far(m, opt) < s:
			a = m
		else:
			b = m
	return b

static func _on(c: Array, s: float) -> Vector3:
	for i in range(1, c.size()):
		if float(c[i][1]) >= s:
			return (c[i - 1][0] as Vector3).lerp(c[i][0], (s - float(c[i - 1][1])) / maxf(0.0001, float(c[i][1]) - float(c[i - 1][1])))
	return c[c.size() - 1][0]

static func missile_time(from: Vector3, dir: Vector3, to: Vector3, opt := {}) -> float:      # seconds from launch to impact
	return _when(_curve(from, dir, to, opt)[24][1], opt)

## Missile d seconds after launch. from, dir = FX.tube(...), to = where it strikes (all in scene space at launch). opt: v0, acc, speed (m/s), bow 0.35 (how long it holds its first heading), dive (direction of arrival),
##   size 1.0, smoke 1.0, stop (age at which it is shot down: it vanishes, draw FX.blast(.., {"air": true}) there), t0 and ground (clips that travel), enemy true (pale body)
static func missile(S: Array, T: Dictionary, d: float, from: Vector3, dir: Vector3, to: Vector3, opt := {}) -> Dictionary:
	var c := _curve(from, dir, to, opt)
	var tf := minf(_when(c[24][1], opt), float(opt.get("stop", 99.0)))
	var back := R.gshift(opt.get("ground", Callable()), float(opt.get("t0", 0.0)), d)
	var s := minf(_far(minf(d, tf), opt), c[24][1])
	var p := _on(c, s) + back
	var x := (_on(c, s + 0.5) - _on(c, maxf(0.0, s - 0.5))).normalized()
	if s + 0.5 > float(c[24][1]):
		x = (_on(c, s) - _on(c, s - 1.0)).normalized()
	var out := {"p": p, "x": x, "tf": tf, "hit": d - tf}
	if d < 0.0 or d > tf + 2.8:
		return out
	var z: float = opt.get("size", 1.0)
	var pt := M.part(S, 8)
	if d < tf:
		var rp: Array = K.IN if opt.get("enemy", false) else D.PX
		M.cyl(pt, T, p - x * 0.50 * z, x, 0.095 * z, 0.50 * z, 8, rp)
		M.cyl(pt, T, p + x * 0.13 * z, x, 0.095 * z, 0.13 * z, 8, R.flat(Color8(190, 44, 34)), {"edge": false}, 0.0, 0.02 * z)
		var u := x.cross(UP).normalized()
		var v := x.cross(u)
		for k in 4:
			var n := u * cos(PI * 0.5 * k + 0.78) + v * sin(PI * 0.5 * k + 0.78)
			var q := [p - x * 0.98 * z + n * 0.09 * z, p - x * 0.62 * z + n * 0.09 * z, p - x * 0.88 * z + n * 0.30 * z, p - x * 1.04 * z + n * 0.30 * z]
			var side := n.cross(x) * 0.02
			M.face(pt, T, q, p - side * 9.0, rp)
			M.face(pt, T, q, p + side * 9.0, rp)
		flame(S, p - x * 1.0 * z, -x, 0.13 * z, 1.0, d + from.x, 7, 19.0)
	var sm: float = opt.get("smoke", 1.0)
	if sm > 0.0:      # the trail stays where it was made and swells
		var pts: Array = []
		var r0: Array = []
		var r1: Array = []
		var c0: Array = []
		var c1: Array = []
		for i in 19:
			var a := minf(d, tf) * (1.0 - i / 18.0)
			var age := d - a
			var q := _on(c, _far(a, opt)) + back - x * (1.3 * z if i == 0 else 0.0)
			var h := Vector3(hs(i, 1.3 + from.y) - 0.5, hs(i, 2.1) - 0.5, hs(i, 3.7) - 0.3) * 0.9 * age
			pts.append(q + h)
			var g := clampf(1.0 - age / 2.6, 0.0, 1.0)
			var r := (0.13 + 0.62 * sqrt(age) * (0.8 + 0.4 * hs(i, 8.0))) * z
			r0.append(r)
			r1.append(r * 0.55)
			c0.append(Color(0.80, 0.79, 0.77, 0.17 * sm * g))
			c1.append(Color(0.88, 0.87, 0.85, 0.20 * sm * g))
		tubes(pt, pts, r0, c0, 7)
		tubes(pt, pts, r1, c1, 7)
	if d < 0.5:      # kick of the motor at the tube
		var g := d / 0.5
		for e in 4:
			var w := hs(e, from.x)
			R.puff(pt, from + back - dir.normalized() * (0.4 + 1.6 * w * g) + Vector3(w - 0.5, hs(e, 3.0) - 0.5, 0.6 * g) * 1.2 * g, (0.25 + 0.75 * g) * z, Color(0.80, 0.78, 0.75, 0.13 * (1.0 - g)))
		if d < 0.09:
			for e in 3:
				R.puff(pt, from + back, (0.7 - 0.2 * e) * z, Color(1.0, 0.55 + 0.2 * e, 0.2 + 0.28 * e, 0.22))
	return out

## Explosion d seconds after it went off at p. size 1 = missile (fireball 2.5 m). opt: "air": true = in the air: no soil, shards and smoke fingers in every direction
static func blast(S: Array, T: Dictionary, p: Vector3, d: float, size := 1.0, opt := {}) -> void:
	if d < 0.0 or d > 3.2:
		return
	var air: bool = opt.get("air", false)
	var sd := p.x * 3.1 + p.y * 1.7
	var pt := M.part(S, 8)
	if d < 0.55:      # fire: lobes that swell, darken and break up
		var g := d / 0.55
		var k := pow(1.0 - g, 0.8)
		for j in 6:
			var h := hs(j, sd)
			var v := Vector3(cos(j * 1.05 + h), sin(j * 1.05 + h), (h - 0.3) if air else 0.35 + 0.8 * h) * (0.0 if j == 5 else 1.0)
			var c := p + (v * (0.35 + 1.6 * (1.0 - exp(-7.0 * d))) + UP * (0.3 + 1.1 * g)) * size
			var r := (0.9 + 1.0 * (1.0 - exp(-9.0 * d))) * size * (1.0 - 0.35 * g) * (0.8 + 0.4 * h)
			for e in 3:
				var q: Color = [Color(1.0, 0.34, 0.08), Color(1.0, 0.62, 0.20), Color(1.0, 0.95, 0.78)][e]
				R.puff(pt, c + UP * 0.05 * e, r * (1.0 - 0.27 * e), Color(q.r, q.g * (1.0 - 0.4 * g), q.b * (1.0 - 0.5 * g), (0.036 + 0.014 * e) * k))
	for j in 9:      # smoke: few, faint, slow
		var h := hs(j, sd + 5.0)
		var a := d - 0.16 - 0.08 * h
		if a < 0.0:
			continue
		var g := clampf(a / 2.9, 0.0, 1.0)
		var v := Vector3(cos(j * 0.9), sin(j * 0.9), (h - 0.4) if air else 0.0) * 1.9 * (1.0 - exp(-3.0 * a))
		soft(pt, p + (v + UP * (0.5 + (1.2 + 1.6 * h) * a * 0.9)) * size, (0.8 + 1.9 * sqrt(g)) * size, Color(0.30, 0.28, 0.27, 0.105 * minf(1.0, a * 4.0) * pow(1.0 - g, 1.2)))
	if not air and d < 1.5:      # soil thrown up in fingers
		var g := d / 1.5
		var hgt := (5.2 * (1.0 - exp(-7.0 * d)) - 1.6 * d * d) * size
		for j in 5:
			var h := hs(j, sd + 7.0)
			var l := Vector3(cos(j * 1.257 + h), sin(j * 1.257 + h), 0) * (0.25 + 0.55 * h)
			tubes(pt, [p, p + (l * 0.35 + UP * 0.35) * hgt, p + (l * 0.75 + UP * 0.75) * hgt, p + (l * 1.1 + UP * (0.95 + 0.2 * h)) * hgt], [(0.35 + 0.5 * g) * size, (0.42 + 0.7 * g) * size, (0.38 + 0.9 * g) * size, 0.05], [Color(0.33, 0.28, 0.20, 0.05 * (1.0 - g)), Color(0.40, 0.34, 0.25, 0.15 * (1.0 - g)), Color(0.46, 0.40, 0.30, 0.15 * (1.0 - g)), Color(0.5, 0.45, 0.35, 0.0)], 7)
	for j in (14 if air else 20):
		var h := hs(j, sd + 9.0)
		var h2 := hs(j, sd + 11.0)
		var v := Vector3(cos(h * TAU), sin(h * TAU), 0) * (3.0 + 7.0 * h2) + UP * ((h2 - 0.4) * 9.0 if air else 5.0 + 8.0 * h)
		var q := v * d * sqrt(size) - UP * 4.9 * d * d
		if p.z + q.z < 0.02:
			if d < 1.3 and not air:
				continue
			continue
		if j % 4 == 0 and d < 0.9:      # burning bits with a thin smoke finger
			var tail: Array = []
			var al: Array = []
			var ra: Array = []
			for i in 6:
				var b := maxf(0.0, d - 0.09 * i)
				tail.append(p + v * b * sqrt(size) - UP * 4.9 * b * b)
				ra.append(0.05 + 0.05 * i)
				al.append(Color(0.42, 0.38, 0.35, 0.26 * (1.0 - i / 5.0) * (1.0 - d / 0.9)))
			tubes(pt, tail, ra, al, 5)
			M.dline(pt, T, p + q, p + q + v.normalized() * 0.3, Color8(255, 190, 110))
		else:
			var w := Vector3(cos(d * 17.0 + j), sin(d * 17.0 + j), sin(d * 13.0)) * (0.07 + 0.10 * h) * size
			var u := w.cross(UP).normalized() * w.length() * 0.6
			var col: Array = D.PY if air else [Color8(40, 33, 24), Color8(54, 45, 33), Color8(70, 59, 44), Color8(86, 73, 55), Color8(100, 86, 66), Color8(112, 98, 76)]
			M.prism(pt, T, [p + q - w - u, p + q + w - u, p + q + w + u, p + q - w + u], UP * -0.08 * size, col, {"edge": false})
	R.sparks(S, T, p + UP * 0.3, d, 22, 11.0 * sqrt(size), UP * (0.2 if air else 1.0), 0.6, int(sd) + 3)
	if not air and d < 1.6:
		var g := d / 1.6
		for j in 12:
			var h := hs(j, sd + 2.0)
			_disc(pt, p * Vector3(1, 1, 0) + Vector3(cos(j * 0.524), sin(j * 0.524), 0) * (0.8 + 4.2 * (1.0 - exp(-3.5 * d)) * (0.7 + 0.5 * h)) * size + UP * 0.15, (0.6 + 1.2 * sqrt(g)) * size, Color(0.72, 0.67, 0.55, 0.09 * pow(1.0 - g, 1.3)), 8, h * 6.0, 0.8)

# ================================================================ flares, enemy fire, damage
static func flare_port(st: Dictionary, k: int) -> Dictionary:      # dispensers on both sides of the tail root: world speed of the ship included
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var s := 1.0 if k % 2 == 0 else -1.0
	var h := hs(k, 6.0)
	return {"p": X * tp(Vector3(-7.9, s * 0.95, 0.75)), "v": (st.get("v", Vector3.ZERO) as Vector3) * 0.85 + X.basis * Vector3(-3.0 - 3.0 * h, s * (9.0 + 4.0 * h), 1.5 - 5.0 * hs(k, 7.0))}

static func flare_at(q: Dictionary, a: float) -> Vector3:      # where a flare is, a seconds after it left the port q
	var e := (1.0 - exp(-1.5 * a)) / 1.5      # air drag on the way out, then it sinks
	var p: Vector3 = (q.p as Vector3) + (q.v as Vector3) * e - UP * 7.0 * (a - e)
	p.z = maxf(p.z, 0.06)
	return p

static func flares(S: Array, _T: Dictionary, t: float, times: Array, port: Callable, ground := Callable(), life := 2.4) -> void:
	for i in times.size():
		var d := t - float(times[i])
		if d < 0.0 or d > life + 0.8:
			continue
		var q: Dictionary = port.call(float(times[i]), i)
		var back := R.gshift(ground, float(times[i]), d)
		var at := func(a: float) -> Vector3: return flare_at(q, a) + back
		var pt := M.part(S, 8)
		var pts: Array = []
		var rad: Array = []
		var col: Array = []
		var on := clampf((life - d) / 0.4, 0.0, 1.0)
		for j in 9:
			var a := maxf(0.0, d - 0.085 * j)
			pts.append((at.call(a) as Vector3) + Vector3(hs(j, i) - 0.5, hs(j, i + 3) - 0.5, 0.3) * 0.045 * j)
			rad.append(0.08 + 0.055 * j)
			col.append(Color(0.86, 0.84, 0.80, 0.30 * (0.25 if j == 0 else 1.0 - j / 8.0) * maxf(on, 0.35) * clampf((life + 0.8 - d) / 0.8, 0.0, 1.0)))
		tubes(pt, pts, rad, col, 6)
		if on > 0.0:
			var f := (0.85 + 0.3 * hs(floorf(t * 25.0), i)) * on * minf(1.0, 0.4 + d * 5.0)
			for e in 5:
				R.puff(pt, pts[0], (0.95 - 0.19 * e) * f, [Color(1.0, 0.42, 0.10, 0.06), Color(1.0, 0.55, 0.18, 0.08), Color(1.0, 0.72, 0.35, 0.10), Color(1.0, 0.90, 0.65, 0.14), Color(1.0, 1.0, 0.92, 0.20)][e])

## Enemy fire. rows: [[t0, from, to, hits], ...] scene space at t0. hits true: it strikes there and glances off (to must lie on the hull at arrival, see FX.fly_time); false: it goes on past.
static func fly_time(from: Vector3, to: Vector3) -> float:
	return from.distance_to(to) / 260.0

static func incoming(S: Array, T: Dictionary, t: float, rows: Array, ground := Callable()) -> void:
	for i in rows.size():
		var r: Array = rows[i]
		var d := t - float(r[0])
		if d < 0.0 or d > 1.2:
			continue
		var a: Vector3 = r[1]
		var b: Vector3 = r[2]
		var back := R.gshift(ground, float(r[0]), d)
		var x := (b - a).normalized()
		var s := 1.0 + 260.0 * d
		var l := a.distance_to(b)
		if d < 0.04:
			var pt := M.part(S, 8)
			tubes(pt, [a, a + x * 0.35, a + x * 0.9], [0.03, 0.10, 0.01], [Color(1.0, 0.95, 0.75, 0.5), Color(1.0, 0.8, 0.4, 0.45), Color(1.0, 0.5, 0.2, 0.2)], 6)
		if s < (l if r[3] else l + 70.0):
			streak(S, T, a + back + x * maxf(0.3, s - 4.0), a + back + x * s, 0.034, Color8(178, 232, 96), Color8(240, 255, 200))

static func ricochet(S: Array, T: Dictionary, p: Vector3, n: Vector3, d: float, seed := 0) -> void:      # p travels with the hull
	if d < 0.0 or d > 0.5:
		return
	R.sparks(S, T, p, d, 9, 6.5, n, 0.42, seed)
	var pt := M.part(S, 9)
	if d < 0.06:
		for e in 3:
			R.puff(pt, p + n * 0.05, 0.42 - 0.13 * e, [Color(1.0, 0.5, 0.15, 0.2), Color(1.0, 0.8, 0.4, 0.25), Color(1.0, 1.0, 0.9, 0.4)][e])
	if seed % 3 != 1 and d < 0.16:
		var v := (n + Vector3(hs(seed, 1) - 0.5, hs(seed, 2) - 0.5, hs(seed, 3) - 0.3) * 1.5).normalized()
		var s := 90.0 * d
		streak(S, T, p + v * maxf(0.1, s - 1.6), p + v * s, 0.028, Color8(178, 232, 96), Color8(240, 255, 200))

## Thruster i is hit: fire out of the intake and a dark trail behind. at(t0) -> state, since = clip time it caught fire, k 0..1 how hard it burns. Set its "plumes" entry to 0 or let it stutter yourself.
static func burning(S: Array, T: Dictionary, i: int, t: float, since: float, at: Callable, ground := Callable(), k := 1.0) -> void:
	var d := t - since
	if d < 0.0:
		return
	var top := func(q: float) -> Vector3: return (at.call(q).X as Transform3D) * (engine(i) + UP * 0.75)
	var pt := M.part(S, 8)
	var p: Vector3 = top.call(t)
	var on := k * minf(1.0, d * 3.0)
	var wind := Vector3.ZERO      # flames lean back in the slipstream
	wind = (top.call(t - 0.1) as Vector3) + R.gshift(ground, t - 0.1, 0.1) - p
	wind = (wind * 10.0).limit_length(14.0) * 0.12
	for j in 5:
		var h := hs(j, floorf(t * 12.0 + j * 0.37))
		var o := p + Vector3(cos(j * 1.257), sin(j * 1.257), 0) * (0.0 if j == 0 else 1.15)
		var l := (1.7 + 1.3 * h) * on
		var e := (UP + wind + Vector3(sin(t * 9.0 + j * 2.0), cos(t * 8.0 + j), 0) * 0.18) * l
		for q: Array in [[0.62, 1.0, Color(1.0, 0.33, 0.07, 0.10)], [0.42, 0.75, Color(1.0, 0.58, 0.16, 0.12)], [0.22, 0.5, Color(1.0, 0.92, 0.65, 0.17)]]:
			var c: Color = q[2]
			tubes(pt, [o, o + e * 0.35 * float(q[1]), o + e * 0.75 * float(q[1]) + wind * 0.2, o + e * float(q[1]) + wind * 0.4], [float(q[0]) * 0.8, float(q[0]), float(q[0]) * 0.6, 0.03], [c, c, Color(c.r, c.g * 0.8, c.b * 0.7, c.a * 0.8), Color(c.r, c.g * 0.6, c.b * 0.5, 0.0)], 7)
	var pts: Array = []
	var r0: Array = []
	var c0: Array = []
	var r1: Array = []
	for j in 15:
		var a := minf(0.18 * j, d)
		pts.append((top.call(t - a) as Vector3) + R.gshift(ground, t - a, a) + UP * (0.6 + 1.5 * a) + Vector3(hs(floorf((t - a) * 5.0), 1.0) - 0.5, hs(floorf((t - a) * 5.0), 2.0) - 0.5, 0) * 0.8 * a)
		r0.append(0.55 + 0.75 * a)
		r1.append(0.30 + 0.45 * a)
		c0.append(Color(0.17, 0.16, 0.16, 0.24 * on * pow(1.0 - j / 14.0, 0.8) * minf(1.0, a * 2.5)))
	tubes(pt, pts, r0, c0, 8)
	tubes(pt, pts, r1, c0, 8)
	for j in 3:
		var c := fposmod(t * 2.3 + j * 0.33, 1.0) / 2.3
		R.sparks(S, T, (top.call(t - c) as Vector3) + R.gshift(ground, t - c, c), c, 5, 4.0, UP + wind, 0.42, int(floorf(t * 2.3 + j * 0.33)) + j * 7)
