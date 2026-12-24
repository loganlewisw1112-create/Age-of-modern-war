extends RefCounted
## Loading up. The ship stands on its legs, ramp down, engines idling. Two files of five run up the ramp, muzzles down, split to both sides, turn and back into
## the racks; two men cover outward at the foot of the ramp until the last has passed, then back up it with their rifles on the field. Clamps close in a ripple,
## ramp folds, door shuts, heads dip, lights go to standby, the wall closes over them. One-shot.
## The near wall and roof open as a clean cut that runs along the ship and closes again the same way.
## The lower half (ship built from cached parts, robots on sloping ground) is shared: ship_land_storm and ship_extract preload this file.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 14.4
const V := 3.15
const FOLD := [9.75, 11.15]        # ramp folds up to level
const SHUT := [11.10, 12.05]       # door closes
const THUMP := 12.05
const SLEEP := 12.35               # heads dip, front to rear
const OPEN := [1.7, 3.3]           # the cut runs forward along the ship
const CLOSE := [13.25, 14.15]

static func info() -> Dictionary:
	return {"title": "Dropship: loading up", "len": LEN, "loop": false, "cw": 256, "ch": 190, "px": 0.45, "py": 0.74, "views": [292, 225], "K": 6}

static func ground(t: float) -> Vector2:      # the camera follows the files from the field into the bay
	return Vector2(cx(t), 0)

static func cx(t: float) -> float:
	return lerpf(-15.4, -10.0, R.ss(0.8, 6.4, t))

# ================================================================ the cast: 0-5 left file and its cover man, 6-11 right; index = rack
static var acts: Array = []

static func setup() -> void:
	if not acts.is_empty():
		return
	for i in 12:
		acts.append(cover(i) if i % 6 == 5 else runner(i))

static func runner(i: int) -> Dictionary:
	var s := -1.0 if i < 6 else 1.0
	var n := i % 6
	var h: float = [0.0, 0.35, 0.8, 0.15, 0.6][n]           # hair of difference between men
	var rx := D.rack(i).origin.x
	var x0 := -17.6 - 2.45 * n - (0.25 if n > 0 else 0.0) - (0.0 if s < 0.0 else 0.78) + 0.10 * sin(n * 2.4 + s)
	var a := -0.9
	var P := [Vector2(x0 + V * a, s * 0.80), Vector2(-17.2, s * 0.72), Vector2(-10.2, s * 0.60), Vector2(rx - (0.22 if n == 0 else 0.10), s * 0.55)]
	var L := 0.0
	for j in 3:
		L += (P[j] as Vector2).distance_to(P[j + 1])
	var b := a + L / (V + 0.06 * sin(n * 1.7 + s)) + 0.30
	var face := -s * PI / 2.0
	var c := {"i": i, "s": s, "near": b - (0.35 if n == 0 else 0.0), "seed": i * 1.7, "hu": 0.55, "w": [[0.0, 0.0]], "lo": [[0.0, 0.0]],
		"go": [{"a": a, "b": b, "n": int(round((b - a) / 0.305)), "ft": "l" if (n + (0 if s < 0.0 else 1)) % 2 == 0 else "r", "ra": 0.0, "rb": 0.60, "pts": P},
			{"a": b + 0.03 + 0.04 * h, "b": b + 1.08 + 0.06 * h, "n": 3, "ft": "l" if s < 0.0 else "r", "ra": 0.32, "rb": 0.34, "pts": [P[3], Vector2(rx, s * 1.36)]}],
		"h": [[b - 0.55, 0.0], [b, face * 0.62], [b + 0.42, face]],
		"look": [[0.0, 0.0], [0.6 + h, 0.0], [0.85 + h, -0.35 * s], [1.3 + h, -0.35 * s], [1.6 + h, 0.0], [b - 0.9, 0.0], [b - 0.45, -0.45 * s], [b + 0.2, 0.0]], "lk": [[0.0, -0.10], [2.0 + h, 0.04], [3.2 + h, -0.10]]}
	return rackin(Q.compile(c))

static func cover(i: int) -> Dictionary:
	var s := -1.0 if i < 6 else 1.0
	var o := 0.0 if s < 0.0 else 0.62
	var rx := D.rack(i).origin.x
	var a := 4.25 + o
	var b := 8.60 + o
	var P := [Vector2(-17.3, s * 3.75), Vector2(-16.75, s * 1.55), Vector2(-15.6, s * 0.80), Vector2(-13.5, s * 0.66), Vector2(rx, s * 0.66)]
	var out := PI - s * 0.75
	var c := {"i": i, "s": s, "sd": "r" if s < 0.0 else "l", "seed": i * 1.7, "hu": 0.4, "sul": [[b - 1.0, 0.0], [b - 0.6, 1.0]],
		"go": [{"a": a, "b": b, "n": 14, "ft": "r", "ra": 0.50, "rb": 0.55, "pts": P},
			{"a": b + 0.04, "b": b + 1.12, "n": 3, "ft": "r" if s < 0.0 else "l", "ra": 0.32, "rb": 0.34, "pts": [P[4], Vector2(rx, s * 1.36)]}],
		"h": [[a - 0.05, out], [a + 1.25, PI], [b - 0.50, PI], [b, PI + s * 0.95], [b + 0.45, PI + s * PI / 2.0]],
		"w": [[b - 0.95, 1.0], [b - 0.45, 0.0]], "lo": [[0.0, 1.0]],
		"k": [[a - 0.42, 1.0 if s < 0.0 else 0.0], [a + 0.02, 0.0]],
		"ay": [[0.0, 0.0], [0.6 + o, 0.0], [0.9 + o, -0.28 * s], [1.9 + o, -0.28 * s], [2.2 + o, 0.16 * s], [3.0, 0.16 * s], [3.5 + o, 0.0], [4.7 + o, 0.0], [5.0 + o, 0.22 * s], [5.9 + o, 0.22 * s], [6.2 + o, -0.12 * s], [6.9 + o, 0.0]],
		"gp": [[a, 0.0], [a + 1.6, -0.10], [b - 1.0, -0.16]]}
	return rackin(Q.compile(c))

## The last footfalls stand exactly in the rack's shoes.
static func rackin(c: Dictionary) -> Dictionary:
	var X := D.rack(c.i)
	for k: String in ["l", "r"]:
		var q: Dictionary = c.pl[k][-1]
		var p := X * Vector3(0, -0.14 if k == "l" else 0.14, 0)
		q.s = Vector3(p.x, p.y, 0)
		q.y = X.basis.get_euler().z + (-0.06 if k == "l" else 0.06)
		q["up"] = 0.025
	c["in"] = float(c.go[1].b)
	c["cl"] = float(c.go[1].b) + 0.44 + 0.03 * (int(c.i) % 6)      # its clamps
	return settle(c)

## The hull settles on its legs as the weight comes aboard and jumps when ramp and door hit their stops.
static func hull(t: float) -> Transform3D:
	var z := -0.035 * R.ss(2.6, 7.4, t)
	for q: Array in [[FOLD[1], 0.010], [THUMP, 0.030]]:
		var d: float = t - float(q[0])
		if d > 0.0:
			z -= float(q[1]) * exp(-d / 0.28) * sin(d * 17.0)
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, z))

static func rob(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var w := R.ss(float(c.in) - 0.42, float(c.in) + 0.30, t)
	var p: Dictionary
	if t > float(c.in) + 0.48:
		p = K.rack_pose()
		p["root"] = hull(t) * D.rack(i)
	else:
		p = man(c, t, {"X": hull(t), "ramp": ramp_for(hull(t).origin.z)})
		if w > 0.0:
			p = into(p, K.rack_pose(), w, R.ss(float(c.in) - 0.12, float(c.in) + 0.47, t))
	# clamps bite: the frame takes a small knock; the door's thump goes through all of them
	var d := t - float(c.cl) - 0.16
	var kn := 0.0
	if d > 0.0:
		kn += 0.030 * exp(-d / 0.13) * sin(d * 26.0)
	d = t - THUMP - 0.012 * (5 - i % 6)
	if d > 0.0:
		kn += 0.034 * exp(-d / 0.16) * sin(d * 24.0)
	if w >= 1.0:
		var e := t - SLEEP - 0.085 * (i % 6) - (0.0 if i < 6 else 0.04)
		var dip := R.ss(0.0, 0.42, e)
		p["cpitch"] = float(p.cpitch) + kn
		p["hpitch"] = float(p.hpitch) + kn * 1.6 - 0.50 * dip + 0.05 * sin(PI * clampf((e - 0.42) / 0.3, 0.0, 1.0)) + 0.012 * sin(t * 1.9 + i) * (1.0 - dip)
		p["hyaw"] = 0.10 * sin(i * 2.1) * (1.0 - dip) * R.ss(float(c.in) + 0.4, float(c.in) + 0.9, t)
		p["lit"] = 1.0 - 0.80 * R.ss(0.25, 0.60, e)
	return p

static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	for i in 12:
		var p := rob(i, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-cx(t), 0, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

static func state(t: float) -> Dictionary:
	setup()
	var g: Array = []
	for i in 12:
		var a: float = acts[i].cl
		g.append(1.0 - R.ss(float(acts[i].in) - 2.0, float(acts[i].in) - 1.4, t) + R.ss(0.0, 1.0, (t - a) / 0.18))
	var fold: float = R.curve([[FOLD[0], 1.0], [FOLD[1], 0.0]], t)
	var door: float = R.curve([[SHUT[0], 1.0], [SHUT[1] - 0.10, 0.06, "i"], [SHUT[1], 0.0, "l"]], t)
	var cut := R.ss(OPEN[0], OPEN[1], t) - R.ss(CLOSE[0], CLOSE[1], t)
	return {"t": t, "X": hull(t), "ramp": minf(fold, ramp_for(hull(t).origin.z)), "door": door, "grips": g, "cut": cut, "plume": 0.20 + 0.012 * sin(t * 3.7), "bay": snappedf(1.0 - 0.72 * R.ss(SLEEP + 0.35, SLEEP + 0.95, t), 0.02)}

static func scene(t: float) -> Dictionary:      # the ship as the picture sees it
	var st := state(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-cx(t), 0, 0)) * (st.get("X", Transform3D.IDENTITY) as Transform3D)
	st["spot"] = Transform3D(Basis.IDENTITY, Vector3(-cx(t), 0, 0))
	return st

static func props(S: Array, _T: Dictionary, t: float) -> void:
	shade(S, scene(t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	ship(S, scene(t))
	FX.downwash(S, T, t, scene, ground, 0.55)

# ================================================================ SHARED: the ship with an opening wall and one clamp state per rack (parts, legs, flames: ship_fx.gd)
const CUTX := [-10.8, 4.4]
static var _done: Array = []

## st = ship_fx state plus: cut 0..1 (how far the opening has run along the hull), grips [12], bay (cabin lights 0..1). Draw in effects(), shadow in props().
static func parts(st: Dictionary) -> Array:
	var ks := st.duplicate()
	ks.erase("t")
	for l: Array in _done:
		if l[0] == ks:
			return l[1]
	var p := FX.full(st)
	var X: Transform3D = p.X
	var T := M.pose(Vector2.ZERO, 0.0)
	var fi := float(p.fine)
	var w := float(p.wake)
	var cut: float = p.get("cut", 0.0)
	var o: Array = []
	FX._put(o, FX._piece("l_hull", [fi], true, func(S: Array) -> void:
		D.fore(S, T)
		D.side(S, T, -1.0)
		for s: float in [-1.0, 1.0]:
			D.fin(S, T, s)
			D.wing_pod(S, T, s)
		D.boom(S, T)), X, w)
	if cut < 1.0:
		var wall := FX._piece("l_wall", [fi], true, func(S: Array) -> void:
			D.side(S, T, 1.0)
			D.roof(S, T))
		var aa := FX._piece("roof", [fi, p.aa, p.aa_yaw], true, func(S: Array) -> void: D.roof_bay(S, T, float(p.aa), float(p.aa_yaw)))
		for q: Array in [wall, aa]:
			FX._put(o, sliced(q, lerpf(CUTX[0], CUTX[1], cut)) if cut > 0.0 else q, X, w)
	var hd := FX._piece("head", [fi], true, func(S: Array) -> void:
		D.head(S, T)
		FX._split(S, FX._chin))
	FX._put(o, [hd[0]], X, w)
	FX._put(o, [hd[1]], X * FX._about(FX.tp(FX.CHIN), FX._basis(p.guns.get("chin", FX.REST.chin)) * FX._basis(FX.REST.chin).inverse()), w)
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := FX._piece(nm, [fi], true, func(S: Array) -> void:
			D.turret(S, T, s, 0.0)
			FX._split(S, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		FX._put(o, [tu[0]], X, w)
		FX._put(o, [tu[1]], X * FX._about(FX.tp(Vector3(-5.5, s * 2.12, 1.82)), FX._basis(p.guns.get(nm, FX.REST[nm])) * Basis(Z, PI + s * 0.25).inverse()), w)
		FX._put(o, FX._piece("launch%d" % int(s), [fi, p.missiles], true, func(S: Array) -> void: D.launcher(S, T, s, float(p.missiles))), X, w)
	FX._put(o, FX._piece("door", [fi, p.door, p.ramp], true, func(S: Array) -> void: D.door(S, T, float(p.door), float(p.ramp))), X, w)
	for i in 4:
		var th := FX._piece("eng%d" % i, [fi], true, func(S: Array) -> void: D.thruster(S, T, D.ENG[i][0], D.ENG[i][1], 0.0, 0.0))
		FX._put(o, [th[0]], X, w)
		FX._put(o, [th[1]], X * FX.nozzle(i, p.tilts[i]), w)
		var gd := clampf(float(p.gear), 0.0, 1.0)
		var lg := FX._piece("leg%d" % i, [fi, gd], true, func(S: Array) -> void: D.leg(S, T, i, gd))
		FX._put_leg(o, lg, i, X, w, FX.pad(p, i) if gd >= 0.97 else Vector3(0, 0, -0.22 * R.ss(0.75, 0.97, gd)))
	if float(p.door) > 0.0 or cut > 0.0:
		var bay: float = p.get("bay", 1.0)
		FX._put(o, FX._piece("l_cabin", [fi, bay], false, func(S: Array) -> void:
			B.lit = bay
			D.cabin(S, T, 1.0)
			S.resize(1)), X, w)
		var g: Array = p.get("grips", [])
		var rk: Array = []
		B.lit = bay
		for i in 12:
			var F := D.rack(i)
			rack(rk, B.fx(T, F.origin, F.basis.x, Z), g[i] if i < g.size() else 1.0, 0.075 * (i % 2))
		B.lit = 1.0
		for q: Dictionary in rk:
			for f: Dictionary in q.f:
				f["big"] = false
		FX._put(o, rk, X, w)
	if cut > 0.0:
		FX._put(o, FX._piece("l_mach", [fi], false, func(S: Array) -> void: D.machinery(S, T)), X, w)
	for i in 6:
		var dr: float = p.pod[i] if i < (p.pod as Array).size() else 0.0
		FX._put(o, FX._piece("tube%d" % i, [fi, dr], false, func(S: Array) -> void:
			D.tube(S, T, i, dr)
			if dr <= 1.0:
				D.draw_pod(S, T, i, dr)), X, w)
	_done.push_front([ks, o])
	if _done.size() > 2:
		_done.pop_back()
	return o

static func ship(S: Array, st: Dictionary) -> void:
	S.append_array(parts(st))
	var p := FX.full(st)
	for i in 4:
		if float(p.plumes[i]) > 0.01:
			var j := FX.jet(p, i)
			FX.flame(S, j.p, j.x, 0.86 * FX.U, float(p.plumes[i]), float(p.t), i)

## The shadow is that of the whole ship: the opening is only there for the eye.
static func shade(S: Array, st: Dictionary) -> void:
	var q := {}
	for k in ["door", "ramp", "gear", "missiles", "aa", "aa_yaw", "tilts", "guns", "X", "spot", "pod"]:
		if st.has(k):
			q[k] = st[k]
	FX.shadow(S, q)

## What is left of the parts ahead of x = xc.
static func sliced(parts: Array, xc: float) -> Array:
	var o: Array = []
	for p: Dictionary in parts:
		var q := p.duplicate()
		q.f = []
		q.dec = []
		for f: Dictionary in p.f:
			var w := _cutx(f.w, xc)
			if w.size() >= 3:
				var g := f.duplicate()
				g.w = w
				if w.size() != (f.w as PackedVector3Array).size():
					var c := Vector3.ZERO
					for v in w:
						c += v
					g.c = c / float(w.size())
				q.f.append(g)
		for d: Dictionary in p.dec:
			if d.has("w"):
				var w := _cutx(d.w, xc)
				if w.size() >= 3:
					var g := d.duplicate()
					g.w = w
					q.dec.append(g)
			elif (d.a as Vector3).x > xc and (not d.has("b") or (d.b as Vector3).x > xc):
				q.dec.append(d)
		if not q.f.is_empty():
			o.append(q)
	return o

static func _cutx(w: PackedVector3Array, xc: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in w.size():
		var a := w[i]
		var b := w[(i + 1) % w.size()]
		if a.x >= xc:
			o.append(a)
		if (a.x >= xc) != (b.x >= xc):
			o.append(a.lerp(b, (xc - a.x) / (b.x - a.x)))
	return o

## K.rack with one clamp state per rack: every second pair of arms lifts a hand's breadth while open, so that neighbours never cross. Closed it is K.rack.
static func rack(S: Array, F: Dictionary, grip: float, lift := 0.0) -> void:
	grip = clampf(grip, 0.0, 1.0)
	var n := S.size()
	K.rack(S, F, 1.0)
	if grip >= 1.0:
		return
	var pt: Dictionary = S[n]
	# drop the arms of the closed rack (three rods a side, drawn after the post and pads) and draw them where they are now
	var h := 1.42
	var full := M.part([], 1)
	var post := M.part([], 1)
	B.bx(post, F, -0.26, -0.19, -0.13, 0.13, 0.05, h + 0.30, B.PH, 0.02)
	B.bx(post, F, -0.21, -0.13, -0.085, 0.085, 0.92, 1.06, B.FR, 0.02)
	B.bx(post, F, -0.21, -0.15, -0.10, 0.10, h - 0.10, h + 0.06, B.FR, 0.02)
	for s: float in [-1.0, 1.0]:
		arm(post, F, s, grip, lift * (1.0 - grip))
		B.bx(post, F, -0.15, 0.20, s * 0.14 - 0.075, s * 0.14 + 0.075, 0.0, 0.025, B.ST, 0.01)
	pt.f = post.f
	pt.sum = post.sum
	pt.n = post.n
	full.clear()

static func armpts(s: float, grip: float, up: float) -> Array:      # shoulder of the arm, elbow, tip, finger
	var a := lerpf(1.45, 0.12, grip)
	var p := Vector3(-0.21, s * 0.15, 1.44)
	var e := p + Vector3(0.0, s * 0.20, 0.05 + up)
	var d := Vector3(cos(a), s * sin(a) * 0.9, 0.0)
	return [p - Vector3(0, s * 0.05, 0), e, e + d * 0.30, e + d * 0.30 + Vector3(0, -s * 0.10 * grip, -0.05)]

static func arm(pt, F, s: float, grip: float, up: float) -> void:
	var q := armpts(s, grip, up)
	B.rod(pt, F, q[0], q[1], 0.028, B.ST, 8)
	B.rod(pt, F, q[1], q[2], 0.030, B.PH, 6)
	B.rod(pt, F, q[2], q[3], 0.026, B.FR, 6)

# ================================================================ SHARED: robots of the squad engine on the field, the ramp and the cabin floor
const XE := D.X0 * D.U               # sill: the ramp's hinge below, cabin floor above
const XT := -15.92                   # toe of the ramp
const RIB := 0.020                   # they stand on the cross ribs

## Height of the ground under a point and its slope along x. st: X (ship) when it is not standing at rest, "field" = true when the ramp is not there.
static func surf(x: float, y: float, st: Dictionary) -> Vector2:
	if st.get("field", false):
		return Vector2.ZERO
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var ux := x - X.origin.x
	var tl := X.basis.x.z / X.basis.x.x      # trim of the ship
	var z := 0.0
	var g := 0.0
	if ux >= XE and absf(y) < 2.1:
		z = D.FLOOR + X.origin.z + tl * ux
		g = tl
	elif ux > XT - 0.02 and absf(y) < 1.95:
		var ta := tan(-D.door_ang(1.0, st.get("ramp", 1.0)))
		z = HINGE + ta * (ux - XE) + RIB + X.origin.z + tl * ux
		g = ta + tl
	return Vector2(maxf(z, 0.0), g if z > 0.0 else 0.0)

const HINGE := D.HB + 0.03

## Value of "ramp" that puts the toe on the ground when the hull stands dz higher or lower than at rest.
static func ramp_for(dz: float) -> float:
	var a := asin(clampf((D.HB - 0.03 + dz) / 7.73, 0.05, 0.60))
	var y := clampf((a - 0.03) / (RA - 0.03), 0.0, 1.0)
	return 0.5 - sin(asin(1.0 - 2.0 * y) / 3.0)
const RA := 0.451345                 # asin((HB - 0.03) / 7.73)

## The same with a slope in front of the sill, for a foot in the air.
static func over(x: float, y: float, st: Dictionary) -> float:
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var ux := x - X.origin.x
	var z := surf(x, y, st).x
	if not st.get("field", false) and absf(y) < 2.1 and ux < XE and ux > XE - 1.2:
		var e := maxf(0.0, XE - 0.03 - ux)
		z = maxf(z, D.FLOOR + X.origin.z - e * e / (e + 0.12) * 1.05)
	return z

## No footfall across the sill or the toe of the ramp.
static func settle(c: Dictionary) -> Dictionary:
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			var s: Vector3 = q.s
			if absf(s.y) > 2.0:
				continue
			var cx := cos(float(q.y))
			var a := minf(0.135 * cx, -0.11 * cx) - 0.05 * absf(sin(float(q.y))) - 0.02
			var b := maxf(0.135 * cx, -0.11 * cx) + 0.05 * absf(sin(float(q.y))) + 0.02
			for e: float in [XE, XT]:
				if s.x + a < e and s.x + b > e:
					s.x = e - a if e - a - s.x < s.x - (e - b) else e - b
			q.s = s
	return c

## A planted foot on its surface: [sole point, forward, up, contact, pin]
static func planted(q: Dictionary, k: String, c: Dictionary, t: float, st: Dictionary) -> Array:
	var P := Q.plant(q, k, c, t)
	var y: float = P[1]
	var a: float = P[2]
	var f := Vector3(cos(y), sin(y), 0)
	var L := 0.19 if P[4] != null else (0.135 if a < 0.0 else -0.11)
	var pv: Vector3 = q.s
	var g := surf(pv.x, pv.y, st)
	pv.z = g.x + float(q.get("up", 0.0))
	var up := Vector3(-g.y, 0, 1).normalized()
	var fw := (f - up * f.dot(up)).normalized()
	pv += fw * L
	var fa := fw * cos(a) + up * sin(a)
	return [pv - fa * L, fa, up * cos(a) - fw * sin(a), P[3], P[4] if P[4] == null else pv]

static func foot(c: Dictionary, k: String, t: float, st: Dictionary) -> Array:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d):
				return planted(q, k, c, t, st)
			var q0: Dictionary = P[i - 1]
			if not q.has("amp"):      # one smooth arc, just high enough for everything on the way
				var amp := 0.0
				for n in 11:
					var s := 0.10 + 0.08 * n
					var f := air(c, k, q0, q, lerpf(q0.u, q.d, s), st)
					for r: float in [-0.12, 0.0, 0.15]:
						var v: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * r
						amp = maxf(amp, (over(v.x, v.y, st) + 0.030 * sin(PI * s) - v.z) / hump(s))
				q["amp"] = minf(amp, 0.34)
			var o := air(c, k, q0, q, t, st)
			o[0] = (o[0] as Vector3) + Z * float(q.amp) * hump(o[5])
			return o
	return planted(P[-1], k, c, t, st)

static func _need(f: Array, st: Dictionary) -> float:      # how high this foot must be to clear what is under it
	var z := -1e3
	for r: float in [-0.12, 0.0, 0.15]:
		var v: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * r
		z = maxf(z, over(v.x, v.y, st) + 0.02 - (f[1] as Vector3).z * r)
	return z

static func hump(s: float) -> float:
	return R.ss(0.0, 0.34, s) * (1.0 - R.ss(0.62, 1.0, s))

static func air(c: Dictionary, k: String, q0: Dictionary, q: Dictionary, t: float, st: Dictionary) -> Array:      # swinging foot over the blended surface
	var A := planted(q0, k, c, q0.u, st)
	var E := planted(q, k, c, q.d, st)
	var fA := Q.plant(q0, k, c, q0.u)
	var fE := Q.plant(q, k, c, q.d)
	var o := Q.foot(c, k, t)
	var s: float = o[5] if o.size() > 5 else (t - float(q0.u)) / (float(q.d) - float(q0.u))
	var e := s * s * (3.0 - 2.0 * s)
	var hi: float = (o[0] as Vector3).z - lerpf((fA[0] as Vector3).z, (fE[0] as Vector3).z, e)      # its own arc, flatter uphill: the knee is high enough already
	var sl := absf(surf((q.s as Vector3).x, (q.s as Vector3).y, st).y)
	var w: Vector3 = (o[0] as Vector3) - Z * hi * (minf(0.75, 1.6 * sl) if ((E[0] as Vector3) - (A[0] as Vector3)).z < -0.05 else minf(0.45, sl)) + ((A[0] as Vector3) - (fA[0] as Vector3)).lerp((E[0] as Vector3) - (fE[0] as Vector3), e)
	var gA := surf((q0.s as Vector3).x, (q0.s as Vector3).y, st).y
	var gE := surf((q.s as Vector3).x, (q.s as Vector3).y, st).y
	var y: float = o[1]
	var up := Vector3(-lerpf(gA, gE, e), 0, 1).normalized()
	var f := Vector3(cos(y), sin(y), 0)
	var fw := (f - up * f.dot(up)).normalized()
	var a: float = o[2]
	if c.has("fold") and ((E[0] as Vector3) - (A[0] as Vector3)).z < -0.05:      # going down: a flatter foot clears the sill with a lower knee
		a *= 1.0 - 0.62 * minf(1.0, 3.0 * sl) * minf(1.0, 6.0 * s * (1.0 - s))
	return [w, fw * cos(a) + up * sin(a), up * cos(a) - fw * sin(a), "", null, s, y]

static func ride(P: Vector2, st: Dictionary) -> Vector2:      # height the hips ride at and the slope they feel: the ground, smoothed over a stride
	if st.get("field", false) or absf(P.y) > 1.95:
		return Vector2.ZERO
	var X: Transform3D = st.get("X", Transform3D.IDENTITY)
	var ux := P.x - X.origin.x
	var tl := X.basis.x.z / X.basis.x.x
	var tg := tan(-D.door_ang(1.0, st.get("ramp", 1.0)))
	var l := HINGE + RIB + tg * (minf(ux, XE) - XE) + X.origin.z + tl * ux
	l = 0.5 * (l + sqrt(l * l + 0.010))
	l = lerpf(0.0, l, R.ss(XT - 0.6, XT + 0.4, ux))
	var f := R.ss(XE - 0.80, XE + 0.40, ux)
	return Vector2(lerpf(l, D.FLOOR + X.origin.z + tl * ux, f), tg * R.ss(XT - 0.5, XT + 0.5, ux) * (1.0 - R.ss(XE - 0.6, XE + 0.5, ux)))

## How far the hips have to come down so that no leg is longer than it is, averaged over a fifth of a second: they dip before the long step, not in it.
static func sink(c: Dictionary, t: float, st: Dictionary, pel: Vector3) -> float:
	var P0 := Q.pos(c, t) - (st.get("X", Transform3D.IDENTITY) as Transform3D).origin.x * Vector2(1, 0)
	if st.get("field", false) or P0.x < XT - 1.5 or P0.x > XE + 1.5:
		return 0.0
	var o := 0.0
	for j in range(-3, 4):
		var u := t + j * 0.035
		var P := Q.pos(c, u)
		var b := Basis(Z, Q.key(c, "h", u))
		var hz := ride(P, st).x + pel.z
		var worst := 0.0
		for k: String in ["l", "r"]:
			var f := foot(c, k, u, st)
			var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * 0.12
			var h := Vector3(P.x, P.y, hz) + b * Vector3(pel.x, pel.y - 0.125 if k == "l" else pel.y + 0.125, 0)
			var e := Vector2(h.x - a.x, h.y - a.y).length()
			worst = maxf(worst, h.z - a.z - sqrt(maxf(0.0, 1.0 - e * e)))
		o += worst * (4 - absi(j)) / 16.0
	return minf(o * 1.30, 0.20)

## Carries: butt in the chest's frame, bore and top as seen from the heading (they do not dip when the trunk leans), place of the left hand.
const RUN := {"l": [Vector3(0.210, 0.195, 0.250), Vector3(0.46, -0.76, -0.38), Vector3(0.25, -0.30, 0.9), 0.56],      # across the body, muzzle low over the outer side
	"r": [Vector3(0.215, -0.110, 0.285), Vector3(0.48, 0.72, -0.44), Vector3(0.30, 0.30, 0.90), 0.40]}
const STEEP := {"l": [Vector3(0.215, 0.165, 0.250), Vector3(0.10, -0.55, -0.83), Vector3(0.60, -0.55, 0.60), 0.50],      # muzzle down and out
	"r": [Vector3(0.235, -0.020, 0.270), Vector3(0.08, 0.54, -0.84), Vector3(0.85, 0.10, 0.42), 0.42]}

## Q.actor on real ground. c may carry "sul" keys: 1 = rifle steep down on side c.sd ("l" or "r"), 0 = the engine's carry.
static func man(c: Dictionary, t: float, st: Dictionary) -> Dictionary:
	var d := Q.actor(c, t)
	var P := Q.pos(c, t)
	var H := Q.key(c, "h", t)
	var inv := Basis(Z, -H)
	var ri := ride(P, st)
	var rz := ri.x
	var w := clampf(Q.key(c, "w", t), 0.0, 1.0)
	var g := ri.y * cos(H)      # + uphill ahead
	d["cpitch"] = float(d.cpitch) - 0.32 * g * (1.0 - 0.7 * w)
	d["ppitch"] = float(d.ppitch) - 0.20 * g
	d["pel"] = (d.pel as Vector3) + Vector3(0.05 * g, 0, -0.020 * absf(g))
	d.pel.z -= sink(c, t, st, d.pel)
	var ft := {"l": foot(c, "l", t, st), "r": foot(c, "r", t, st)}
	if c.has("fold"):      # and never folds up tighter than a runner's leg
		for k: String in ["l", "r"]:
			if ft[k].size() > 5:
				var s: float = ft[k][5]
				var hp := Vector3(P.x, P.y, rz) + Basis(Z, H) * ((d.pel as Vector3) + Vector3(0, -0.125 if k == "l" else 0.125, 0))
				var a: Vector3 = (ft[k][0] as Vector3) + (ft[k][2] as Vector3) * 0.12 - hp
				var L := a.length()
				var lim: float = c.fold
				var want := 0.5 * (L + lim + sqrt((L - lim) * (L - lim) + 0.008))
				var on := minf(1.0, 5.0 * s * (1.0 - s))
				ft[k][0] = (ft[k][0] as Vector3) + (a / L * 0.35 - Z * 0.65).normalized() * (want - L) * on
				var q: Vector3 = ft[k][0]      # nor swings its heel up to the hip: the knee would have no way to point
				var top := hp.z - 0.12 - 0.46
				var low := 0.5 * (q.z + top - sqrt((q.z - top) * (q.z - top) + 0.004))
				ft[k][0] = Vector3(q.x, q.y, lerpf(q.z, maxf(low, minf(q.z, _need(ft[k], st))), on))
	for k: String in ["l", "r"]:      # a swinging foot goes round the standing leg
		var o: Array = ft["r" if k == "l" else "l"]
		if ft[k].size() > 5:
			var e: Vector3 = (ft[k][0] as Vector3) - (o[0] as Vector3)
			e.z = 0.0
			var of := R.fwd(o[6], 0.0) if o.size() > 6 else ((o[1] as Vector3) * Vector3(1, 1, 0)).normalized()
			var out := Vector3(-of.y, of.x, 0) * (-1.0 if k == "l" else 1.0)
			var lat := e.dot(out)
			var lon := (e - out * lat).length() / 0.34
			var need := pow(maxf(0.0, 1.0 - lon * lon), 2.0) * (0.165 - lat)
			if lon < 1.0 and need > 0.0:
				ft[k][0] = (ft[k][0] as Vector3) + out * need * minf(1.0, 6.0 * float(ft[k][5]) * (1.0 - float(ft[k][5])))
	for k: String in ["l", "r"]:
		var f: Array = ft[k]
		d["f" + k] = inv * ((f[0] as Vector3) - Vector3(P.x, P.y, rz))
		var fx: Vector3 = inv * (f[1] as Vector3)
		var fz: Vector3 = inv * (f[2] as Vector3)
		d["f" + k + "yaw"] = atan2(fx.y, fx.x)
		d["f" + k + "pitch"] = asin(clampf(fx.z, -1.0, 1.0))
		if absf((f[1] as Vector3).x * (f[2] as Vector3).x) > 1e-9 and absf(surf(P.x, P.y, st).y) + absf(surf((f[0] as Vector3).x, (f[0] as Vector3).y, st).y) > 1e-4:
			d["f" + k + "B"] = Basis(fx, fz.cross(fx), fz)
		d["c" + k] = f[3]
		if f[4] != null:
			d["pins"] = {"toe " + k: inv * ((f[4] as Vector3) - Vector3(P.x, P.y, rz))}
	Q.legs(d)
	if c.has("fold"):      # the knee keeps pointing square off the leg, even when the shin trails level behind the hip
		var fr := R.frames(d)
		for k: String in ["l", "r"]:
			if ft[k].size() > 5:
				var l: Vector3 = ((fr["ankle_goal_" + k] as Vector3) - (fr["hip_" + k] as Vector3)).normalized()
				var kd: Vector3 = (fr["kd_" + k] as Vector3).normalized()
				d["k" + k] = kd.lerp(Vector3(-l.z, 0.05 * (1.0 if k == "r" else -1.0), l.x).normalized(), minf(1.0, 6.0 * float(ft[k][5]) * (1.0 - float(ft[k][5]))))
	arms(d, c, t, w, g)
	d["root"] = Transform3D(Basis(Z, H), Vector3(P.x, P.y, rz))
	return R.full(d)

## Hangs the rifle again after the trunk has moved.
static func arms(d: Dictionary, c: Dictionary, t: float, w: float, up := 0.0) -> void:
	var v := (Q.pos(c, t + 0.03) - Q.pos(c, t - 0.03)).length() / 0.06
	var r := Q.run_w(v)
	var lo := Q.key(c, "lo", t) * (1.0 - r)
	var C := Q.carries()
	var sd_: String = c.get("sd", "l" if float(c.get("s", -1.0)) < 0.0 else "r")
	var S: Array = STEEP[sd_].duplicate()
	var rr := R.ss(0.7, 2.3, v) * (1.0 - R.ss(float(c.get("near", 1e3)) - 1.15, float(c.get("near", 1e3)) - 0.60, t))
	for i in 4:
		S[i] = lerp(S[i], RUN[sd_][i], rr)
	var F: Dictionary = R.frames(d).chest
	var tw := Basis(Z, 0.45 * (float(d.cyaw) - 0.12))
	for i in [1, 2]:
		var x: Vector3 = tw * ((S[i] as Vector3).normalized() + (Vector3(0, 0, 0.55 * maxf(0.0, up)) if i == 1 else Vector3.ZERO)).normalized()
		S[i] = Vector3(x.dot(B.bd(F, Vector3(1, 0, 0))), x.dot(B.bd(F, Vector3(0, 1, 0))), x.dot(B.bd(F, Vector3(0, 0, 1))))
	var su := Q.key(c, "sul", t, 1.0 if not c.has("lo") or not c.has("ay") else 0.0)
	var a: Array = []
	for i in 3:
		a.append((((C.ready[i] as Vector3).lerp(C.low[i], lo)).lerp(C.run[i], r)).lerp(S[i], su))
	var cp := TAU * Q.phase(c, t)
	a[0] += Vector3(0, 0, 0.007 * cos(2.0 * cp - 4.8) * R.ss(0.1, 1.1, v))
	var sd: float = c.get("seed", 0.0)
	var k := Q.kicks(c.get("shots", []), t, 0.040)
	var slow := Q.kicks(c.get("shots", []), t, 0.11)
	var br := sin(t * 4.7 + sd) * (1.0 - R.ss(0.1, 1.1, v))
	var pu := Q.key(c, "gp", t) + 0.006 * k + 0.009 * slow + 0.0025 * br
	var gy := Q.key(c, "ay", t) + 0.004 * slow + 0.002 * sin(t * 3.1 + sd * 2.0)
	d["lgrip"] = lerpf(lerpf(lerpf(0.56, 0.62, lo), S[3], su), 0.63, w)
	Q.gun(d, w, Vector3(cos(gy) * cos(pu), sin(gy) * cos(pu), sin(pu)), 0.016 * k, a[0], a[1], a[2])
	if w < 1.0:
		Q.reach(d)
		if w <= 0.0:
			clear_legs(d)

## The low rifle gives way to a rising knee: the muzzle lifts just as much as it has to.
static func clear_legs(d: Dictionary) -> void:
	for n in 5:
		var f := R.frames(d)
		var a: Vector3 = d.rp
		var x: Vector3 = (d.rd as Vector3).normalized()
		var push := 0.0
		for k: String in ["l", "r"]:
			for e: Array in [[f["hip_" + k], f["knee_" + k], 0.130], [f["knee_" + k], f["ankle_" + k], 0.110]]:
				var q := Geometry3D.get_closest_points_between_segments(a, a + x * 1.07, e[0], e[1])
				push = maxf(push, float(e[2]) - q[0].distance_to(q[1]))
		if push <= 0.0:
			return
		d["rd"] = (x + Vector3(x.x, x.y, 0).normalized() * push * 0.30 + Z * push * 0.9).normalized()
		d["rp"] = a + Z * push * 0.25
		Q.reach(d)

## Blend pose p (planted feet stay) into pose q standing at the same root.
static func into(p: Dictionary, q: Dictionary, w: float, wg := -1.0) -> Dictionary:      # wg = weight for the rifle, when it comes later than the body
	var o := R.mix(p, q, w)
	if wg >= 0.0:
		var g := R.mix(p, q, wg)
		for n in ["rp", "rd", "ru", "lgrip", "polel", "poler"]:
			o[n] = g[n]
	for k: String in ["l", "r"]:
		for e: String in ["", "yaw", "pitch", "B"]:
			var n := "f" + k + e
			if p.has(n):
				o[n] = p[n]
			else:
				o.erase(n)
		o["c" + k] = p.get("c" + k, "")
	o["root"] = p.root
	var a: Vector3 = o.pel
	Q.legs(o)
	o["rp"] = (o.rp as Vector3) + (o.pel as Vector3) - a
	Q.reach(o)
	return o
