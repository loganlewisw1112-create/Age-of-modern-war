extends RefCounted
## The dropship's own pod hoists and the way two Blacklines climb into a pod (made by `base` for ship_pods_load and ship_pods_load_combat). World metres.
## The six claw units of dropship2.tube() leave their collars on four telescopes, carry each pod out to a free place, press its nose into the ground, let go and go back up;
## when the pod is shut again they come down, take the steel ring, pull it out and draw it back into the collar. At rest every piece is exactly where the approved ship has it.
## WHY THE PODS ARE SET DOWN SPREAD OUT: an open pod covers 4.3 x 3.4 m, the slots are 1.85 m apart. PLACE puts the front pod 1.9 m ahead and the middle one 2.8 m outboard; the rear one goes
## straight down, 0.23 m inboard and turned by 10 degrees. No petal touches another petal, a landing leg or a robot that waits beside it, so all six can be open at once.
## A pod plan q: {slot 0-5, down [a,b] claws set it down, open [a,b] petals fall, on [t0,t1] robot 0 / 1 stands on its shoe plates, pull [a,b] plates draw them in and they curl, shut [a,b], claw [a,b] claws come back, lift [a,b]}
##   down may be null: the pod already stands there, claws up (from t = -inf)
## X = ship transform at time t (Callable xf(t)).
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const K = preload("veh_kit.gd")
const D = preload("dropship2.gd")
const P = preload("pod2.gd")
const FX = preload("ship_fx.gd")
const Q = preload("clips/squad_patrol.gd")
const H = preload("clips/power_up.gd")
const C = preload("clips/collapse.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const UR := 0.34               # shoe plates run out: both sit in them
const SIT := 1.30              # seconds from standing on the plates to sitting
const GAP := 1.81              # carriage above the pod's landed origin when the claws hold the ring
const REL := 0.12              # claws let go this long after the pod stands
const UPT := 0.80              # and are back in the collar this much later
const PLACE := [Vector2(1.55, -2.25), Vector2(-1.25, -5.3), Vector2(-4.05, -2.27), Vector2(1.55, 2.25), Vector2(-1.25, 5.3), Vector2(-4.05, 2.27)]
const TURN := [0.0, 0.0, -0.18, 0.0, 0.0, 0.18]      # the claw unit turns the rear pods a little as it sets them down, so their petals miss the landing legs
const MARK := 2.15             # where a robot waits: this far from the pod's axis, just clear of the falling petal

static func at(o: Vector3, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Z, y), o)

static func spot(q: Dictionary) -> Transform3D:      # landed frame
	return at(place(q), TURN[q.slot])

static func place(q: Dictionary) -> Vector3:
	var p: Vector2 = q.get("at", PLACE[q.slot])
	return Vector3(p.x, p.y, 0)

# ================================================================ the claw units
static func heave(a: float) -> float:      # 0 before, then 1 with a slow heavy bounce
	return 0.0 if a <= 0.0 else 1.0 - exp(-a * 3.4) * (cos(a * 8.5) + 0.35 * sin(a * 8.5))

## How the hull answers to pods taken off and put on: [sink in metres, roll]. full = all six hanging.
static func sag(plans: Array, t: float) -> Vector2:
	var z := 0.0
	var r := 0.0
	for q: Dictionary in plans:
		var s := 1.0 if int(q.slot) > 2 else -1.0
		var w := heave(t - float(q.lift[0]) - 0.12) + (1.0 - heave(t - float(q.down[1]) + 0.10) if q.down != null else 0.0)
		var a := t - float(q.lift[1])
		z += 0.026 * w
		r -= s * 0.0036 * w
		if a > 0.0 and a < 2.0:      # the pod hits its stop
			z -= 0.014 * exp(-a * 6.0) * sin(a * 26.0)
			r -= s * 0.0018 * exp(-a * 5.0) * sin(a * 22.0)
	return Vector2(z, r)

static func _out(s: float) -> float:      # sideways way for a lowering of s: straight out of the collar first, straight down at the end
	return R.ss(0.18, 0.58, s)

static func carriage(q: Dictionary, t: float, X: Transform3D) -> Dictionary:      # X of the claw unit's middle (collar height), s 0 stowed .. 1 at the planted pod, open, held
	var s := 0.0
	var open := 0.0
	var held := true
	var a: float = q.lift[0]
	if t >= a:
		var u := clampf((t - a) / (float(q.lift[1]) - a), 0.0, 1.0)
		s = 1.0 - float(H.trk([[0.0, 0.0], [0.12, 0.030], [0.24, 0.20], [0.40, 0.42], [0.72, 0.80], [0.90, 0.955], [1.0, 1.0]], u))
	else:
		var d0 := -1e6
		var d1 := -1e6
		if q.down != null:
			d0 = q.down[0]
			d1 = q.down[1]
		if t < d1:
			s = H.trk([[0.0, 0.0], [0.14, 0.12], [0.30, 0.25], [0.72, 0.60], [0.90, 0.88], [1.0, 1.0]], clampf((t - d0) / (d1 - d0), 0.0, 1.0))
		else:
			held = false
			var c0: float = q.claw[0]
			var c1: float = q.claw[1]
			open = R.ss(d1 + REL, d1 + REL + 0.15, t) * (1.0 - R.ss(c1 + 0.03, c1 + 0.19, t))
			if t < c0:
				s = 1.0 - float(H.trk([[0.0, 0.0], [0.30, 0.40], [0.72, 0.80], [1.0, 1.0]], clampf((t - d1 - REL - 0.12) / UPT, 0.0, 1.0)))
			else:
				s = H.trk([[0.0, 0.0], [0.20, 0.18], [0.60, 0.50], [0.74, 0.585], [1.0, 1.0]], clampf((t - c0) / (c1 - c0), 0.0, 1.0))
	var slot := X * at(Vector3(D.TUBE[q.slot].x, D.TUBE[q.slot].y, D.HB))
	var g := place(q) + Z * GAP
	var o := slot.origin
	var h := _out(s)
	var pos := Vector3(lerpf(o.x, g.x, h), lerpf(o.y, g.y, h), lerpf(o.z, g.z, s))
	return {"X": Transform3D(X.basis.slerp(Basis(Z, TURN[q.slot]), s), pos), "slot": slot, "s": s, "open": open, "held": held}

static func podx(q: Dictionary, t: float, X: Transform3D) -> Transform3D:      # landed frame of the pod
	var c := carriage(q, t, X)
	if not c.held or float(c.s) >= 0.9999:
		return spot(q)
	return (c.X as Transform3D) * at(Vector3(0, 0, -GAP))

## Ship state for FX: collars as approved but without claws, those are drawn here. Call before FX.ship and FX.shadow; state key "pod" = [2,2,2,2,2,2].
static func seed_tubes() -> void:
	for i in 6:
		FX._piece("tube%d" % i, [0.0, 2.0], false, func(S: Array) -> void:
			var T := M.pose(Vector2.ZERO, 0.0)
			D.tube(S, T, i, 0.0)
			var E: Array = []
			claws(E, T, Vector3(D.TUBE[i].x, D.TUBE[i].y, D.HB), 0.0)
			S[0].f = (S[0].f as Array).slice(0, (S[0].f as Array).size() - (E[0].f as Array).size())
			S[0].dec = (S[0].dec as Array).slice(0, (S[0].dec as Array).size() - (E[0].dec as Array).size()))

## The four claws of dropship2.tube().
static func claws(S: Array, T: Dictionary, c: Vector3, open: float) -> void:
	var pt := M.part(S, 1)
	var rh := D.PODR + 0.17
	var e := c
	for k in 4:
		var an := PI / 4.0 + PI / 2.0 * k
		var F := M.sub(T, e + Vector3(cos(an) * rh, sin(an) * rh, -0.16), an, open * 0.45)
		B.rod(pt, F, Vector3(0, -0.14, 0), Vector3(0, 0.14, 0), 0.065, B.ST, 9)
		B.bx(pt, F, -0.07, 0.05, -0.09, 0.09, -0.62, 0.03, D.PX, 0.03)
		B.bx(pt, F, -0.155, -0.02, -0.12, 0.12, -0.67, -0.50, D.PY, 0.03)
		K.strip(pt, F, Vector3(0.052, 0, -0.50), Vector3(0.052, 0, -0.14), 0.035, Vector3(1, 0, 0), 0.05)
		K.ram(pt, T, e + Vector3(cos(an + 0.16) * (rh + 0.02), sin(an + 0.16) * (rh + 0.02), -0.05), B.bp(F, Vector3(0.03, 0.11, -0.34)), 0.035, 0.24)

static func _tele(pt, T, a: Vector3, b: Vector3) -> void:      # three-stage telescope, thick end at the ship
	var d := b - a
	var l := d.length()
	var u := d / maxf(l, 0.001)
	B.rod(pt, T, a, a + d * 0.42, 0.058, D.PX, 8)
	B.rod(pt, T, a + d * 0.42 - u * minf(0.05, l * 0.1), a + d * 0.42 + u * 0.01, 0.070, B.ST, 8)
	B.rod(pt, T, a + d * 0.40, a + d * 0.74, 0.044, B.ST, 8)
	B.rod(pt, T, a + d * 0.74 - u * minf(0.04, l * 0.1), a + d * 0.74 + u * 0.01, 0.054, B.PH, 8)
	B.rod(pt, T, a + d * 0.72, b, 0.032, B.KN, 7)
	B.rod(pt, T, b - u * 0.02 + Z * 0.0, b + Z * 0.04, 0.060, B.ST, 8)

static func hoist(S: Array, T: Dictionary, q: Dictionary, t: float, X: Transform3D) -> void:
	var c := carriage(q, t, X)
	var n := S.size()
	claws(S, T, Vector3.ZERO, c.open)
	var rh := D.PODR + 0.17
	if float(c.s) > 0.012:      # hidden in the collar when stowed: the ring that carries the claws
		var h := M.part(S, 1)
		K.ring(h, T, Vector3.ZERO, Z, rh + 0.045, -0.14, rh + 0.045, -0.04, D.PX, false, 24)
		K.ring(h, T, Vector3.ZERO, Z, rh - 0.055, -0.14, rh - 0.055, -0.04, D.PX, true, 24)
		K.ring(h, T, Vector3.ZERO, Z, rh - 0.055, -0.04, rh + 0.045, -0.04, B.PH, false, 24)
		K.ring(h, T, Vector3.ZERO, -Z, rh - 0.055, 0.14, rh + 0.045, 0.14, D.PX, false, 24)
	K.move(S, n, c.X)
	if float(c.s) > 0.012:
		var h := M.part(S, 1)
		for k in 4:
			var an := PI / 4.0 + PI / 2.0 * k
			var o := Vector3(cos(an) * (rh - 0.02), sin(an) * (rh - 0.02), 0)
			_tele(h, T, (c.slot as Transform3D) * (o - Z * 0.10), (c.X as Transform3D) * (o - Z * 0.05))
		var a: Vector3 = (c.slot as Transform3D) * Vector3(rh * 0.92, 0, -0.10)      # hose
		var b: Vector3 = (c.X as Transform3D) * Vector3(rh, 0, -0.05)
		var l := a.distance_to(b)
		B.cable(h, T, [a, a.lerp(b, 0.33) - Z * 0.10 * l, a.lerp(b, 0.70) - Z * 0.11 * l, b], 0.018)

# ================================================================ the pods
static func opened(q: Dictionary, t: float, side: bool) -> float:      # falling: faster and faster, one hop. Rising: heavy, hard stop. The two way-out petals lead
	var a: float = q.open[0]
	var b: float = q.open[1]
	if t < float(q.shut[0]):
		if side:
			a += 0.05
			b += 0.05
		var w := clampf((t - a) / (b - a), 0.0, 1.0)
		if w >= 1.0:
			var k := (t - b) / 0.16
			return 1.0 - 0.035 * 4.0 * k * (1.0 - k) if k < 1.0 else 1.0
		return w * w * (0.75 + 0.25 * w)
	a = q.shut[0]
	b = q.shut[1]
	if side:
		a += 0.08
	else:
		b -= 0.12
	var u := clampf((t - a) / (b - a), 0.0, 1.0)
	return 1.0 - lerpf(u * u * (3.0 - 2.0 * u), pow(u, 1.7), 0.55)

static func plates(q: Dictionary, t: float) -> float:      # u of the shoe plates, and of both robots once they are drawn in
	if t < float(q.shut[0]) - 9.0 or t < float(q.open[0]):
		return 0.0
	var run: float = R.ss(float(q.open[1]) + 0.05, float(q.open[1]) + 0.60, t)      # empty plates run out as soon as the petals lie
	var l: float = float(q.pull[1]) - float(q.pull[0])
	return UR * run * (1.0 - float(H.trk([[float(q.pull[0]), 0.0], [float(q.pull[0]) + 0.62 * l, 0.62], [float(q.pull[1]), 1.0]], t)))

static func petals(S: Array, a: float, b: float) -> void:      # way-out petals open by a, side petals by b
	var T := M.pose(Vector2.ZERO, 0.0)
	B.rng.seed = 55
	B.lit = 1.0
	P.base(S, T, 0.0, 0.0)
	for q: float in [90.0, -90.0, 180.0, 0.0]:
		var o := b if absf(q) == 90.0 else a
		P.petal(S, T, q, o, 0.0, B.PL)
		if absf(q) == 90.0:
			P.tail(S, T, q, o, 0.0, 0.0, 0.0)
			P.clip(S, T, q, o)


static func _still(name: String, open: float, clip: bool) -> Array:
	return FX._piece("hoist_" + name, [0.0], false, func(S: Array) -> void:
		petals(S, open, open)
		if clip:
			K.clip_ground(S, 0))

static func pod(S: Array, T: Dictionary, q: Dictionary, t: float, X: Transform3D, lit := 1.0) -> void:
	B.lit = lit
	var F := podx(q, t, X)
	var a := opened(q, t, false)
	var b := opened(q, t, true)
	var low := F.origin.z < 0.45
	if a <= 0.0 and b <= 0.0:
		if F.origin.z <= 0.0001:
			FX._put(S, _still("shut", 0.0, true), F, 1.0)
		else:
			var n := S.size()
			FX._put(S, _still("free", 0.0, false), F, 1.0)
			if low:
				K.clip_ground(S, n)
		return
	if a >= 1.0 and b >= 1.0:
		FX._put(S, _still("open", 1.0, true), F, 1.0)
	else:
		var n0 := S.size()
		petals(S, a, b)
		K.move(S, n0, F)
		K.clip_ground(S, n0)
	var n1 := S.size()
	for i in 2:
		P.shoes(S, T, i, plates(q, t))
	K.move(S, n1, F)

## Earth pushed up where the nose went in, and the hole it leaves.
static func hole(S: Array, T: Dictionary, q: Dictionary, t: float, shift := Vector3.ZERO) -> void:
	var w := 1.0
	if q.down != null:
		w = R.ss(float(q.down[1]) - 0.22, float(q.down[1]) + 0.02, t)
	if w <= 0.0:
		return
	var o := at(place(q) + shift)
	var pt := M.part(S, 0)
	if t > float(q.lift[0]):
		var ps: Array = []
		for i in 18:
			ps.append(o * P.pt3(i * 20.0, 0.52 + 0.03 * sin(i * 2.3), 0.012))
		M.dpoly(pt, T, ps, Color8(24, 21, 18), Z)
	var rp := B.ramp([[38, 34, 28], [56, 50, 41], [76, 68, 56], [94, 85, 70], [110, 100, 84], [132, 122, 104]])
	for i in 24:
		var a := i * 15.0 + 5.0 * sin(i * 5.1)
		var r := 0.60 + 0.05 * sin(i * 3.7)
		var h := (0.035 + 0.03 * absf(sin(i * 4.9))) * w
		var c := o * P.pt3(a, r, 0.0)
		M.cyl(pt, T, c + Z * h * 0.5, Z, 0.075 + 0.03 * absf(sin(i * 2.9)), h * 0.5, 6, rp, {"edge": false}, i * 1.3, 0.045)

static func kick(S: Array, q: Dictionary, t: float) -> void:      # dust where the nose goes in and comes out
	for e: Array in [[float(q.down[1]) - 0.18, 0.34] if q.down != null else [-99.0, 0.3], [float(q.lift[0]) + 0.10, 0.30]]:
		for j in 3:
			C.dust(S, place(q) + P.pt3(j * 120.0 + 40.0, 0.62, 0.02), t - float(e[0]) - 0.03 * j, float(e[1]), P.pt3(j * 120.0 + 40.0, 0.25, 0.0), 0.75)

static func glows(S: Array, T: Dictionary, q: Dictionary, t: float, X: Transform3D) -> void:      # latches, claws, stops
	var pt := M.part(S, 8)
	var F := podx(q, t, X)
	latches(pt, F, t - float(q.shut[1]) + 0.02, 0.028)
	for j in 8:      # breath of air pressed out as it shuts
		var d := t - float(q.shut[1]) - 0.02 * (j % 3)
		if d > 0.0 and d < 0.9:
			var g := d / 0.9
			R.puff(pt, F * (P.pt3(45.0 + 45.0 * j, 0.66 + 0.55 * sqrt(g), 0.12 + 0.10 * g)), 0.07 + 0.17 * sqrt(g), Color(0.80, 0.80, 0.78, 0.13 * (1.0 - g)))
	var c := carriage(q, t, X)
	for e: Array in [[float(q.claw[1]) + 0.16, -0.58, 0.74], [float(q.lift[1]), -0.17, 0.92]]:
		var d := t - float(e[0])
		if d < 0.0 or d > 0.45:
			continue
		for j in 4:
			var an := PI / 4.0 + PI / 2.0 * j
			var v: Vector3 = (c.X as Transform3D) * Vector3(cos(an) * float(e[2]), sin(an) * float(e[2]), e[1])
			FX.soft(pt, v, 0.18, Color(1.0, 0.16, 0.08, 0.42 * (1.0 - d / 0.45)))
			if d < 0.30:
				R.sparks(S, T, v, d, 3, 1.1, Vector3(cos(an), sin(an), 0.1), 0.28, int(q.slot) * 4 + j)

static func latches(pt: Dictionary, F: Transform3D, t: float, gap: float, life := 0.50) -> void:      # red ripple round the seams, bottom to top
	for j in 16:
		var d := t - gap * j
		if d < 0.0 or d > life:
			continue
		var z: float = [0.20, 0.52, 0.86, 1.17][j / 4]
		var c := F * P.pt3(45.0 + 90.0 * (j % 4), P.rad(z) + 0.035, z)
		var f := (1.0 - d / life) * minf(1.0, d / 0.02)
		FX.soft(pt, c, 0.17, Color(1.0, 0.16, 0.08, 0.50 * f))
		R.puff(pt, c, 0.040, Color(1.0, 0.62, 0.46, 0.95 * f))

# ================================================================ climbing in
static var f34: Dictionary = {}
static func sitting() -> Dictionary:
	if f34.is_empty():
		f34 = P.fold_pose(0, UR)
	return f34

static func tread(q: Vector3) -> float:      # height of the open way-out petal under a point of the pod's frame
	var x := absf(q.x)
	return float(P.petal_z(x)[0]) + 0.010 if x < 1.71 and absf(q.y) < 0.40 else 0.0

static func headings(go: Dictionary, h: Array, y1: float, turn := 0.55, look := 0.22) -> void:      # hips follow the path, turned to y1 at the end
	var tmp := {"go": [go.duplicate(true)]}
	Q.compile(tmp)
	var t := float(go.a) + (0.42 if not h.is_empty() else 0.0)      # from the firing line: time to come about
	while t < float(go.b) - turn - 0.15:
		var d := Q.pos(tmp, t + look) - Q.pos(tmp, t - 0.02)
		if d.length() > 0.01:
			var y := d.angle()
			if not h.is_empty():
				y = float(h[-1][1]) + wrapf(y - float(h[-1][1]), -PI, PI)
			h.append([t, y])
		t += 0.15
	h.append([float(go.b) - 0.12, float(h[-1][1]) + wrapf(y1 - float(h[-1][1]), -PI, PI)] if not h.is_empty() else [float(go.b), y1])

## Actor for robot w (0 = -x side, 1 = +x side) of pod q. ways = [{"a","b","pts" (world, last point left out)}] first; o: extra actor keys, "wait" true = it stops on its mark and steps in from there,
## else the last way runs straight on to the plates.
static func walker(q: Dictionary, w: int, ways: Array, o := {}) -> Dictionary:
	var G := at(place(q), PI * w + float(TURN[q.slot]))
	var F: Transform3D = sitting().root
	var sl: Vector3 = F * (f34.fl as Vector3)
	var sr: Vector3 = F * (f34.fr as Vector3)
	var e := (sl + sr) * 0.5
	var yf := PI * w + float(TURN[q.slot]) + atan2(F.basis.x.y, F.basis.x.x)
	var v := func(x: float) -> Vector2:
		var z := G * Vector3(x, e.y, 0)
		return Vector2(z.x, z.y)
	var on: float = q.on[w]
	var go: Array = []
	var h: Array = (o.get("h", []) as Array).duplicate(true)
	var wait: bool = o.get("wait", true)
	for i in ways.size():
		var g: Dictionary = (ways[i] as Dictionary).duplicate(true)
		if i == ways.size() - 1:
			if wait:
				if g.get("lead", true):
					g.pts.append(v.call(-MARK - 0.55))
				g.pts.append(v.call(-MARK))
			else:
				g.pts.append(v.call(-MARK - 0.45))
				g.pts.append(v.call(e.x))
				g["b"] = on
		var L := 0.0
		for j in (g.pts as Array).size() - 1:
			L += (g.pts[j] as Vector2).distance_to(g.pts[j + 1])
		var sp := L / (float(g.b) - float(g.a))
		if not g.has("n"):
			g["n"] = maxi(3, int(round(L / clampf(0.42 + 0.17 * sp, 0.5, 1.05))))
		g.merge({"ft": "l", "ra": 0.4, "rb": 0.5})
		headings(g, h, yf if i == ways.size() - 1 else float(g.get("face", 0.0)), float(g.get("turn", 0.55 if sp < 2.2 else 0.32)))
		go.append(g)
	if wait:
		go.append({"a": on - float(o.get("step", 1.30)), "b": on, "n": 4, "ft": "r", "ra": 0.30, "rb": 0.45, "pts": [v.call(-MARK), v.call(e.x)]})
	var d := {"seed": 1.3 * int(q.slot) + 2.1 * w, "go": go, "h": h, "lo": [[0.0, 0.0]], "look": [[on - 2.6, 0.3 - 0.6 * w], [on - 1.5, 0.0]], "lk": [[on - 2.2, -0.13], [on - 1.2, -0.62], [on - 0.3, -0.55], [on, -0.35]]}
	for k in o:
		if not k in ["h", "wait", "step"]:
			d[k] = o[k]
	var c := Q.compile(d)
	var all: Array = []      # the last four footfalls: ground, petal, plates
	for s: String in ["l", "r"]:
		for f: Dictionary in c.pl[s]:
			all.append([f.d, s, f])
	all.sort_custom(func(a, b): return a[0] < b[0])
	for j in 4:
		var f: Dictionary = all[all.size() - 1 - j][2]
		var goal: Vector3 = sl if all[all.size() - 1 - j][1] == "l" else sr
		var z := G * Vector3([goal.x, goal.x, -1.40, -1.88][j], goal.y * (1.0 if j < 2 else 0.9), 0)
		f["s"] = Vector3(z.x, z.y, 0)
		f["y"] = yf
		if j < 2:      # exactly where the shoes are: height and turn too
			f["zz"] = goal.z
			f["y"] = yf + (float(f34.flyaw) if all[all.size() - 1 - j][1] == "l" else float(f34.fryaw))
	for a: Array in all:
		a[2]["z"] = tread(G.affine_inverse() * (a[2].s as Vector3)) if float(a[2].d) > on - 1.5 else 0.0
		if a[2].has("zz"):
			a[2]["z"] = a[2].zz
	c["on"] = on
	return c

static func lift(c: Dictionary, k: String, t: float) -> Vector2:      # ground under this foot, and how far up the flight it is
	var A: Array = c.pl[k]
	for i in A.size():
		if t <= float(A[i].u):
			if t >= float(A[i].d):
				return Vector2(A[i].z, 0)
			var s := (t - float(A[i - 1].u)) / (float(A[i].d) - float(A[i - 1].u))
			var z0: float = A[i - 1].z
			var z1: float = A[i].z
			return Vector2(lerpf(z0, z1, R.ss(0.0, 0.52, s) if z1 > z0 else R.ss(0.45, 1.0, s)) + (0.06 + 0.10 * absf(z1 - z0)) * sin(PI * s) * (1.0 if z1 + z0 > 0.0 else 0.0), s)
	return Vector2(A[-1].z, 0)

static func climb(c: Dictionary, t: float) -> Dictionary:      # the walker on steps
	var p := Q.actor(c, t)
	var l := lift(c, "l", t)
	var r := lift(c, "r", t)
	var m := 0.0
	for i in 9:
		var u := t + (i - 4) * 0.055
		m += (minf(lift(c, "l", u).x, lift(c, "r", u).x) * 0.6 + maxf(lift(c, "l", u).x, lift(c, "r", u).x) * 0.4) / 9.0
	if m <= 0.0 and l.x <= 0.0 and r.x <= 0.0:
		return p
	p.root.origin.z = m
	p["fl"] = (p.fl as Vector3) + Z * (l.x - m)
	p["fr"] = (p.fr as Vector3) + Z * (r.x - m)
	p.erase("pins")
	var z: float = p.pel.z
	Q.legs(p, 1.0)
	p["rp"] = (p.rp as Vector3) + Z * (float(p.pel.z) - z)
	p["cpitch"] = float(p.cpitch) - 0.10 * R.ss(0.0, 0.3, absf(l.x - r.x))
	for k: String in ["l", "r"]:      # soles take the slope of the shoes
		var e: float = c.pl[k][-1].d
		p["f%spitch" % k] = lerpf(p["f%spitch" % k], f34["f%spitch" % k], R.ss(e - 0.16, e - 0.01, t))
		if t >= e and f34.has("f%sB" % k):
			p["f%sB" % k] = f34["f%sB" % k]
	return p

static func shift(p: Dictionary, d: Vector3) -> Dictionary:      # same pose, seen from a frame that lies d behind
	var o := p.duplicate()
	for k: String in ["pel", "fl", "fr", "rp"]:
		o[k] = (o[k] as Vector3) + d
	for k: String in ["lh", "rh"]:
		o[k] = R.grip(p, p[k], "l" if k == "lh" else "r").duplicate()
		o[k]["p"] = (o[k].p as Vector3) + d
	return o

static func held(p: Dictionary, along: float) -> Dictionary:      # right hand round the fore-end of the upright rifle, as in pod2
	return {"p": (p.rp as Vector3) + (p.rd as Vector3).normalized() * along + Vector3(0.0, 0.135, 0), "x": Vector3(0.1, -1, -0.3), "z": Vector3(1, 0.1, 0), "curl": 0.6}

const RIM := {"p": Vector3(0.05, -0.38, 0.312), "x": Vector3(0.45, -0.35, -0.75), "z": Vector3(0, 0, 1), "curl": 0.1}

static func rest_hand(p: Dictionary, k: String) -> void:
	var s: Vector3 = R.frames(p)["shoulder_" + k]
	var h: Dictionary = (R.grip(p, p[k + "h"], k) as Dictionary).duplicate()
	h["p"] = s + ((h.p as Vector3) - s).limit_length(0.596)
	p[k + "h"] = h


## Robot w of pod q; c = its walker(). Drawn from the first step until the petals are shut.
static func boarder(q: Dictionary, w: int, c: Dictionary, t: float, X: Transform3D) -> Dictionary:
	var on: float = c.on
	if t < on:
		return climb(c, t)
	var i := int(q.slot) * 2 + w
	var a := t - on
	var F := podx(q, t, X) * at(Vector3.ZERO, PI * w) * (sitting().root as Transform3D)
	var br := sin(t * 2.3 + i * 1.7)
	if a < SIT:
		var s0 := climb(c, on)
		var X0: Transform3D = F.affine_inverse() * (s0.root as Transform3D)
		var K0 := shift(s0, X0.origin)
		for n: String in ["fl", "fr", "flB", "frB"]:
			K0[n] = f34[n]
		var ks := {}
		var e := a / SIT
		var pel: Vector3 = H.trk([[0.0, K0.pel], [0.30, Vector3(0.47, 0.0, 0.84)], [0.62, Vector3(0.21, -0.01, 0.46)], [0.86, Vector3(0.035, 0.0, 0.243)], [1.0, f34.pel]], e)
		ks["pel"] = pel
		ks["pyaw"] = H.trk([[0.0, K0.pyaw], [0.5, 0.10], [1.0, f34.pyaw]], e)
		ks["ppitch"] = H.trk([[0.0, K0.ppitch], [0.32, -0.34], [0.66, -0.10], [0.90, 0.20], [1.0, f34.ppitch]], e)
		ks["proll"] = 0.0
		ks["cyaw"] = H.trk([[0.0, K0.cyaw], [0.45, -0.10], [0.72, -0.05], [1.0, f34.cyaw]], e)
		ks["cpitch"] = H.trk([[0.0, K0.cpitch], [0.34, -0.78], [0.62, -0.72], [0.90, -0.50], [1.0, f34.cpitch]], e)
		ks["croll"] = H.trk([[0.0, K0.croll], [0.55, -0.10], [1.0, f34.croll]], e)
		ks["hyaw"] = H.trk([[0.0, K0.hyaw], [0.25, -0.35], [0.55, -0.45], [0.85, 0.05], [1.0, f34.hyaw]], e)      # looks where the hand goes down
		ks["hpitch"] = H.trk([[0.0, K0.hpitch], [0.25, -0.75], [0.60, -0.70], [0.90, -0.25], [1.0, f34.hpitch]], e)
		ks["hroll"] = 0.0
		ks["hoff"] = (K0.hoff as Vector3).lerp(f34.hoff, R.ss(0.3, 1.0, e))
		for n: String in ["fl", "fr", "flB", "frB", "flyaw", "fryaw", "flpitch", "frpitch"]:
			ks[n] = f34[n]
		ks["kl"] = Vector3(1, -0.12, 0.2).lerp(f34.kl, R.ss(0.1, 0.8, e))
		ks["kr"] = Vector3(1, 0.20, 0.2).lerp(f34.kr, R.ss(0.1, 0.8, e))
		var v: float = R.ss(0.02, 0.44, e)      # rifle: from across the body to upright at the right side, down with the hips
		ks["rp"] = (H.trk([[0.0, K0.rp], [0.36, Vector3(0.62, 0.40, 1.50)], [0.66, Vector3(0.47, 0.41, 1.36)], [1.0, f34.rp]], e) as Vector3)
		ks["rd"] = R._dir(R._dir(K0.rd, Vector3(0.10, -0.25, -0.97), minf(1.0, v * 1.6)), f34.rd, v)
		ks["ru"] = R._dir(K0.ru, f34.ru, v)
		ks["lgrip"] = K0.lgrip
		ks["polel"] = (K0.polel as Vector3).normalized().lerp(f34.polel, R.ss(0.25, 0.7, e))
		ks["poler"] = (K0.poler as Vector3).normalized().lerp((f34.poler as Vector3).normalized(), R.ss(0.1, 0.6, e))
		var p := R.full(ks)
		p["rh"] = R.mix_item(R.grip(p, "rifle", "r"), held(p, 0.62), R.ss(0.10, 0.44, e))
		if e >= 0.98:
			p["rh"] = R.mix_item(p.rh, R.grip(f34, f34.rh, "r"), (e - 0.98) / 0.02)
		var mid := {"p": Vector3(0.24, -0.50, 0.70), "x": Vector3(0.5, -0.4, -0.7), "z": Vector3(0.2, -0.6, 0.8), "curl": 0.2}
		p["lh"] = R.mix_item(R.grip(p, "rifle", "l"), mid, R.ss(0.20, 0.46, e)) if e < 0.46 else R.mix_item(mid, RIM, R.ss(0.42, 0.66, e))
		if e >= 0.46:
			p["lh"] = R.mix_item(mid, RIM, R.ss(0.46, 0.66, e))
		p["cl"] = "flat"
		p["cr"] = "flat"
		if e < 0.12:
			for n: String in ["lh", "rh"]:
				p[n] = R.mix_item(K0[n], R.grip(p, p[n], "l" if n == "lh" else "r"), e / 0.12) if n == "rh" else p[n]
		rest_hand(p, "l")
		rest_hand(p, "r")
		p["root"] = F
		return p
	var u := plates(q, t)
	var p := P.fold_pose(0, u)
	p["root"] = podx(q, t, X) * at(Vector3.ZERO, PI * w) * (p.root as Transform3D)
	p.erase("cl")
	p.erase("cr")
	var wt: float = R.ss(on + SIT, on + SIT + 0.25, t) * (1.0 - R.ss(float(q.pull[0]) - 0.05, float(q.pull[0]) + 0.30, t))      # waiting for the other
	p["hyaw"] = float(p.hyaw) + wt * (0.10 * sin(t * 1.9 + i) + 0.10)
	p["hpitch"] = float(p.hpitch) + wt * (0.16 + 0.03 * br)
	p["cpitch"] = float(p.cpitch) + 0.012 * br * wt
	if u > 0.24:
		p["lh"] = R.mix_item(R.grip(p, p.lh, "l"), RIM, R.ss(0.28, 0.335, u))
		rest_hand(p, "l")
	if u < 0.24:      # curled tight: the hand stays within the arm's reach
		rest_hand(p, "r")
	p["lit"] = lerpf(1.0, 0.22, R.ss(float(q.pull[1]) - 0.35 + 0.12 * w, float(q.pull[1]) - 0.10 + 0.12 * w, t))
	return p
