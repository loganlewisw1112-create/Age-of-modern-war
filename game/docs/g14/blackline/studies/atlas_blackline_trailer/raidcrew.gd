extends RefCounted
## Everybody in box_raid: 72 Blacklines out of three trailers, 12 out of a dropship, the guards and the man they came for. Written as short scripts for raid_kit.gd; the way out of the trailers comes from boxwalk.gd.
const RK = preload("../blackline_study/raid_kit.gd")
const C = preload("../blackline_study/sites/office.gd")
const CV = preload("convoy.gd")
const W = preload("boxwalk.gd")
const X = preload("trailer.gd")
const TK = preload("../blackline_study/terrain_kit.gd")
const R = RK.R
const Q = RK.Q
const SD = RK.SD
const FX = RK.FX
const Z := Vector3(0, 0, 1)
# ---------------------------------------------------------------- the clock
const OUT := 9.2          # first robots step off
const SHOOT := 18.4       # ropes go up
const T_ON := 22.6        # the dropship holds at the roof
const T_OFF := 28.2
const GO := 30.0          # doors, windows and roof
const BIND := 41.0
const LEAD := 42.4        # the man is walked out
const PLANT := 51.8       # charges
const PULL := 54.0        # everybody out
const T_ON2 := 56.6
const T_OFF2 := 69.0
const BOOM := 71.0
const LAST := 72.0        # the outer guards go aboard
const ROLL := 80.4
const DOORX := 0.55

static func v(x: float, y: float) -> Vector2: return Vector2(x, y)
static func v3(p: Vector2, z: float) -> Vector3: return Vector3(p.x, p.y, z)
static func ss(a: float, b: float, t: float) -> float: return RK.ss(a, b, t)

# ================================================================ heights
static func ground(p: Vector2, foot: bool) -> float:      # yard, front steps, ground floor
	if p.y <= 0.15 and p.x > C.X0 and p.x < C.X1 and p.y > C.YB:
		return C.G
	if absf(p.x) > 3.4 or p.y > 2.66 or p.y < 0.15:
		return 0.0
	if p.y < 1.30:
		return C.G
	return C.G - 0.15 * (floorf((p.y - 1.30) / 0.34) + 1.0) if foot else C.G * (1.0 - (p.y - 1.30) / 1.50)
static func flat(f: int) -> Callable:
	return ground if f == 0 else RK.flat(C.zf(f))
static func stair(f: int) -> Callable:      # both flights between floor f and f + 1
	var z := C.zf(f)
	var h := C.FH * 0.5
	var u := func(d: float, foot: bool) -> float:
		if d <= 0.0:
			return 0.0
		return minf(h, (floorf(d / 0.38) + 1.0) * h / 10.0) if foot else clampf(d / 3.8 * h + 0.09 * minf(1.0, d * 4.0), 0.0, h)
	return func(p: Vector2, foot: bool) -> float:
		return z + (float(u.call(p.x - C.SX0, foot)) if p.y > -1.85 else h + float(u.call(C.SX1 - p.x, foot)))
const UP := [Vector2(9.6, -1.05), Vector2(14.0, -1.05), Vector2(14.85, -1.2), Vector2(14.85, -2.5), Vector2(14.0, -2.65), Vector2(9.6, -2.65)]
## Points and heights from floor a to floor b by the stairs, added behind the points in p. -> ["run" points, hz rows]
static func climb(p: Array, a: int, b: int) -> Array:
	var o := p.duplicate()
	var hz: Array = []
	var f := a
	while f != b:
		var g := f if b > a else f - 1
		var w := UP.duplicate()
		if b < a:
			w.reverse()
		hz.append([o.size(), stair(g)])
		o.append_array(w)
		f += 1 if b > a else -1
		hz.append([o.size() - 1, flat(f)])
	return [o, hz]
static func rampz(i: int) -> Callable:
	var I := CV.parked(i).affine_inverse()
	return func(p: Vector2, foot: bool) -> float:
		var q := I * Vector3(p.x, p.y, 0)
		return W.surf(q.x, q.y, {}).x if foot else W.ride(Vector2(q.x, q.y), {}).x
static func world(i: int, x: float, y: float) -> Vector2:
	var q := CV.parked(i) * Vector3(x, y, 0)
	return Vector2(q.x, q.y)
static func local(i: int, p: Vector2) -> Vector2:
	var q := CV.parked(i).affine_inverse() * Vector3(p.x, p.y, 0)
	return Vector2(q.x, q.y)

# ================================================================ the dropship
const RAMP2 := 0.70
static func hang(tip: float) -> Vector3:      # where the ship stands so that the ramp's lip is over the roof, tip metres above it
	return Vector3(-27.9, -6.3, C.TOP + tip - RK.deckz(-16.4, RAMP2, true))
static func shipx(tip: float) -> Transform3D:
	return Transform3D(Basis(Z, PI), hang(tip))
const DROP := 1.35
const TIP2 := 0.10
static func base(t: float) -> Dictionary:
	if t < 44.0:
		var e := hang(DROP)
		var A := FX.path("br_a", [[18.4, -30.0, -92.0, 44.0, 90], [20.4, -31.0, -44.0, 37.0, 92], [21.8, -29.6, -17.0, e.z + 2.4, 128], [T_ON, e.x, e.y, e.z, 180], [T_OFF, e.x, e.y, e.z, 180], [30.4, -33.0, -9.0, e.z + 4.0, 186], [33.0, -58.0, -20.0, 40.0, 204], [36.0, -104.0, -50.0, 48.0, 210]], 44.0, {"in": true, "out": true, "bob": 0.25})
		return FX.fly(A, t, {"gear": 0.0, "wake": 0.0, "dim": 0.5, "door": ss(21.0, 22.0, t) * (1.0 - ss(T_OFF + 0.5, T_OFF + 1.6, t)), "ramp": RAMP2 * ss(22.0, 22.9, t) * (1.0 - ss(T_OFF, T_OFF + 0.6, t))})
	var e := hang(TIP2)
	var A := FX.path("br_b", [[47.0, -98.0, -58.0, 47.0, 30], [50.0, -52.0, -30.0, 38.0, 60], [51.6, -33.0, -12.0, e.z + 2.0, 140], [T_ON2, e.x, e.y, e.z, 180], [T_OFF2, e.x, e.y, e.z, 180], [70.8, -34.0, -10.0, e.z + 5.0, 196], [73.2, -46.0, -36.0, 42.0, 262], [77.0, -20.0, -74.0, 44.0, 350], [81.2, 24.0, -58.0, 38.0, 30], [84.6, 34.0, -26.0, 33.0, 300], [87.2, 40.0, -46.0, 36.0, 275], [91.0, 42.0, -88.0, 44.0, 270]], 98.0, {"in": true, "out": true, "bob": 0.25})
	return FX.fly(A, t, {"gear": 0.0, "wake": 0.0, "dim": 0.5, "door": ss(51.0, 52.0, t) * (1.0 - ss(T_OFF2 + 0.5, T_OFF2 + 1.6, t)), "ramp": RAMP2 * ss(52.0, 52.9, t) * (1.0 - ss(T_OFF2, T_OFF2 + 0.6, t))})

# ================================================================ on the rope
const WALL := 0.52        # hips' plumb line to the wall face
const WF := 0.24          # wall face (pillar)
const ROPES := [-12.6, -9.8, -7.0, 4.2, 7.0]
static func anchor(i: int) -> Vector3: return Vector3(ROPES[i], 0.36, C.zf(4) - 0.02)
## Feet flat on the wall, hand over hand. h = metres climbed (drives the hands), lean 0 climbing .. 1 hanging still, ready.
static func onrope(h: float, lean: float) -> Dictionary:
	var c := 0.92
	var p := h / c
	var w := sin(TAU * (p + 0.10)) * (1.0 - lean)
	var push := sin(2.0 * TAU * (p - 0.17)) * (1.0 - lean)
	var d := {"pel": Vector3(-0.06 + 0.02 * push, -0.02 * w, 1.02), "pyaw": -0.10 * w, "ppitch": 0.10, "proll": -0.08 * w, "cyaw": 0.16 * w, "cpitch": -0.02 - 0.03 * push, "croll": 0.10 * w, "hyaw": 0.0, "hpitch": lerpf(0.34, 0.0, lean), "hroll": 0.0, "hoff": Vector3(0.01, 0, 0)}
	for q: Array in [["l", 0.0, -1.0], ["r", 0.5, 1.0]]:
		var k: String = q[0]
		var s: float = q[2]
		var u := fposmod(p - float(q[1]), 1.0)
		var hold := 0.56
		var z: float
		var out := 0.0
		if u < hold:
			z = lerpf(1.98, 1.98 - hold * c, u / hold)
		else:
			var e := (u - hold) / (1.0 - hold)
			z = lerpf(1.98 - hold * c, 1.98, ss(0.0, 1.0, e))
			out = sin(PI * e)
		z = lerpf(z, 1.86 if k == "l" else 1.60, lean)
		out *= 1.0 - lean
		d[k + "h"] = TK.grab(Vector3(WALL - 0.14 - 0.07 * out, s * (0.02 + 0.07 * out), z), Vector3(0.55, -s * 0.35, 0.75), Vector3(-0.4, s * 0.9, 0.2), 0.95 - 0.5 * out)
		d["pole" + k] = Vector3(-0.35, s * 0.85, -0.8)
		u = fposmod(p - float(q[1]) - 0.5, 1.0)
		var fd := 0.60
		var a := 1.18
		var b := 0.0
		if u < fd:
			z = lerpf(0.78, 0.78 - fd * c, u / fd)
		else:
			var e := (u - fd) / (1.0 - fd)
			z = lerpf(0.78 - fd * c, 0.78, ss(0.0, 1.0, e))
			b = sin(PI * e)
			a -= 0.35 * b
		z = lerpf(z, 0.52 if k == "l" else 0.36, lean)
		d["f" + k] = Vector3(WALL - 0.02 - 0.13 * b * (1.0 - lean), s * lerpf(0.13, 0.20, lean), z)
		d["f" + k + "yaw"] = s * 0.12
		d["f" + k + "pitch"] = a
		d["k" + k] = Vector3(0.35, s * 0.55, 0.75)
	TK.on_back(d)
	return R.full(d)
## c = {"x": rope, "z": height to hang at, "a": start, "b": there, "sx": metres it shifts sideways before it goes in, "go"}
static func rope_h(c: Dictionary, t: float) -> float:
	var T: float = float(c.b) - float(c.a)
	var u := clampf(t - float(c.a), 0.0, T)
	var ra := 0.5
	var vm: float = float(c.z) / (T - ra)
	return vm * (u * u / (2.0 * ra) if u < ra else (u - ra * 0.5 if u < T - ra else T - ra - (T - u) * (T - u) / (2.0 * ra)))
static func rope_x(c: Dictionary, t: float) -> float:
	return float(c.x) + float(c.sx) * ss(float(c.go) - 1.0, float(c.go) - 0.15, t)
static func roped(c: Dictionary, t: float) -> Dictionary:
	var h := rope_h(c, t)
	var p := onrope(h, ss(float(c.b) - 0.5, float(c.b) + 0.1, t))
	p["root"] = Transform3D(Basis(Z, -PI / 2.0), Vector3(rope_x(c, t), WF + WALL, h))
	return p

# ================================================================ one actor = parts, one after the other
static func start(i: int, d: int, ga: float, pts: Array, look: Vector2, o := {}) -> Dictionary:      # out of dock d of truck i to a place in the world
	var q := {"i": d, "ga": ga, "v": o.get("v", 3.7), "hu": 1.0, "k": o.get("k", 1.0), "pts": (o.get("way", []) as Array) + pts.map(func(p): return local(i, p)), "look": [[0.0, local(i, look)]]}
	if o.has("side"):
		q["side"] = true
		q["vs"] = 1.9
		q["v"] = minf(float(q.v), 4.8) if o.has("v") else 3.0
	var c := W.leave(q)
	for n in 2:
		W.lay(c)
	var P := CV.parked(i)
	var e: float = c.gb + 0.40
	var g: Transform3D = P * (W.rob(c, e).root as Transform3D)
	return {"truck": i, "dock": d, "seg": [[-1.0, "dock", c, P]], "t": e, "at": pts[-1], "h": atan2(g.basis.x.y, g.basis.x.x), "k": o.get("k", 1.0), "f": 0}
## Goes on with a script from where and when the last part ended.
static func act(a: Dictionary, do: Array, o := {}) -> Dictionary:
	var u := {"at": a.at, "h": a.h, "t": a.t, "w0": o.get("w0", true), "k0": a.k, "hz": o.get("hz", flat(a.f)), "do": do, "o": float((a.seg as Array).size()) + float(a.get("dock", 0)) * 0.13}
	if o.has("ride"):
		u["ride"] = o.ride
	var c := RK.unit(u)
	if o.has("rise"):      # jumps up onto something: raid_kit's jump only goes down, so its height starts lower
		var w: Array = c.air[int(o.get("nr", 0))]
		var dz: float = o.rise
		c["mod"] = func(p: Dictionary, t: float) -> Dictionary:
			var s := (t - float(w[0])) / (float(w[1]) - float(w[0]))
			if s > 0.0 and s < 1.0:
				var g: Transform3D = p.root
				g.origin.z -= dz * (1.0 - s)
				p["root"] = g
			return p
	(a.seg as Array).append([a.t, "unit", c])
	var kn := 0.0
	for s: Array in do:
		if s[0] in ["run", "walk", "jump"]:
			var e: Dictionary = s[-1] if s[-1] is Dictionary else {}
			kn = e.get("kn", 0.0)
		elif s[0] == "face":
			kn = s[2] if s.size() > 2 else kn
	a.t = c.end
	a.at = c.last[0]
	a.h = c.last[1]
	a.k = kn
	return c
static func one(q: Array, t: float) -> Dictionary:
	match q[1]:
		"dock":
			var p := W.rob(q[2], t)
			p["root"] = (q[3] as Transform3D) * (p.root as Transform3D)
			return p
		"home":
			var p := W.docked(q[2])
			p["root"] = (q[3] as Transform3D) * (p.root as Transform3D)
			return p
		"rope": return roped(q[2], t)
	return RK.pose(q[2], t)
static func pose(a: Dictionary, t: float) -> Dictionary:
	var s: Array = a.seg
	var i := s.size() - 1
	while i > 0 and t < float(s[i][0]):
		i -= 1
	var p := one(s[i], t)
	var bl: float = s[i][4] if s[i].size() > 4 else 0.30
	var d := t - float(s[i][0])
	if i > 0 and d < bl:
		p = blend(one(s[i - 1], t), p, ss(0.0, bl, d))
	return p
static func blend(q: Dictionary, p: Dictionary, w: float) -> Dictionary:
	for e: Dictionary in [q, p]:
		for k in ["pins", "flB", "frB", "cl", "cr"]:
			e.erase(k)
	var o := R.mix(q, p, w)
	o["root"] = (q.root as Transform3D).interpolate_with(p.root, w)
	return o

# ================================================================ who does what
static var crew: Array = []      # 72 from the trucks, then 12 from the ship
static var men: Array = []
static var boss := {}
static var rs: Array = []
static var ropes: Array = []
static var ga: Array = []
static var late: Array = []
static var at_door := [-1, -1]
static func bpose(t: float) -> Dictionary:
	return RK.fpose(boss, t)
const HOLDA := 14.5
static func cordon(a: float) -> Vector2: return Vector2(HOLDA * sin(deg_to_rad(a)), -4.0 + HOLDA * cos(deg_to_rad(a)))
## Where man j of truck i waits, and the way there. Those for the far places come out first, so nobody has to pass anybody.
const AT_WALL := {0: [["low", 0], [], [], ["low", 0], ["win", -5.6, 1.0], ["win", -5.6, -1.0], ["low", 2], ["win", -8.4, 1.0], ["win", -8.4, -1.0], ["low", 1], ["flank", 0], ["flank", 1]], 2: [[], [], ["low", 3], ["win", 5.6, -1.0], ["win", 5.6, 1.0], ["win", 8.4, -1.0], ["win", 8.4, 1.0], ["low", 4], ["ch", 0], ["ch", 1], ["ch", 2], ["ch", 3]]}
const LWAIT := [Vector2(-14.5, 1.0), Vector2(-10.9, 1.0), Vector2(-4.1, 2.2), Vector2(3.0, 4.4), Vector2(9.9, 1.0)]
static func stage(i: int, j: int) -> Array:      # [way, place, looks at]
	if i == 1:
		var p := Vector2(-1.4 - 1.40 * (j / 2), 12.6 + 1.5 * (j % 2))
		return [[], p, v(p.x * 0.6, 0.0)]
	if i == 0 and j < 3:
		return [[], RSPOT[j], v(ROPES[j], 0.3)]
	if i == 2 and j < 2:
		return [[], RSPOT[3 + j], v(ROPES[3 + j], 0.3)]
	var q: Array = AT_WALL[i][j]
	var s := -1.0 if i == 0 else 1.0
	var pre: Array = [v(14.7 * s, 1.75)]
	if i == 0 and j > 3:
		pre = [v(-22.6, -6.2), v(-20.6, -0.6)] + pre
	elif i == 2:
		pre = [v(14.9, 5.0)] + pre
	match q[0]:
		"low":
			var w: Vector2 = LWAIT[q[1]]
			return [([] if j == 3 else pre) + ([v(w.x, 1.75)] if int(q[1]) in [1, 4] else ([v(5.2, 2.0)] if int(q[1]) == 3 else [])), w, v(w.x, -6.0)]
		"win":
			var x: float = float(q[1]) + float(q[2]) * 0.55
			return [pre + [v(x + 0.5 * s, 1.75)], v(x, 0.98), v(x, -8.0)]
		"flank": return [pre.slice(0, 2), [v(-17.6, -0.8), v(-19.4, 2.2)][q[1]], [v(-16.4, -12), v(-24, -14)][q[1]]]
	var n: int = q[1]
	return [[], v(14.3 + 1.4 * (n % 2), 7.5 + 1.45 * (n / 2)), v(8, 0)]
static func gas() -> void:
	ga.resize(24)
	for n in 8:
		ga[11 - n] = OUT + 0.44 * n
		ga[23 - n] = OUT + 0.44 * n - 0.06
	for n in 4:
		ga[n] = OUT + 0.10 + 0.62 * n
		ga[12 + n] = OUT + 0.34 + 0.62 * n
const G := {0: [Vector2(-12.6, -2.6), Vector2(-3.7, -3.7), Vector2(6.9, -3.9), Vector2(-1.7, -3.7), Vector2(2.4, -3.7)], 1: [Vector2(-14.2, -2.9), Vector2(-2.4, -3.2), Vector2(7.9, -4.0)], 2: [Vector2(-11.4, -3.4), Vector2(-5.6, -2.7), Vector2(-1.6, -3.0), Vector2(5.6, -3.4)], 3: [Vector2(-13.6, -2.6), Vector2(-5.4, -3.0), Vector2(2.6, -3.2)],
	4: [Vector2(2.4, -2.9), Vector2(-4.6, -2.4), Vector2(-11.6, -2.9)], 5: [Vector2(2.0, -2.6), Vector2(-5.0, -2.8), Vector2(-12.0, -2.5)], 6: [Vector2(2.6, -3.0), Vector2(-4.0, -2.3), Vector2(-11.0, -3.0)]}
static func g3(f: int, i: int, h := 1.15) -> Vector3: return v3(G[f][i], C.zf(f) + h)
static func turn(a: Vector2, b: Vector2) -> float: return (b - a).angle()

static func setup() -> void:
	if not crew.is_empty():
		return
	gas()
	for i in 3:
		for d in 24:
			crew.append({})
	for i in 3:
		outer(i)
		ring(i)
	for j in 12:
		for i in 3:
			var ds: int = _ix(i, j) - 24 * i
			var way: Array = [[Vector2(-13.9, -1.7)], [Vector2(-14.3, -1.7)]][j % 2]
			var q := stage(i, j)
			if i == 0 and j < 4:
				crew[ds] = start(0, ds, ga[ds], q[0] + [q[1]], q[2], {"side": 1, "v": 2.7 if j == 3 else 3.7})
				crew[ds]["j"] = j
				continue
			crew[i * 24 + ds] = start(i, ds, ga[ds], q[0] + [q[1]], q[2], {"way": way})
			crew[i * 24 + ds]["j"] = j
	doorteam()
	for j in 12:
		team_a(crew[_ix(0, j)], j)
		team_c(crew[_ix(2, j)], j)
	roofteam()
	guards()
	prisoner()
	leave_all()
	at_door = [_ix(1, 0) , _ix(1, 1)]
	ropes = []
	for i in 5:
		for a: Dictionary in crew:
			if a.has("rope") and int(a.rope.rope) == i:
				for q: Array in a.seg:
					if q[1] == "unit" and q[2].has("mute"):
						var ts: float = q[2].shots[0]
						var m: Dictionary = R.rifle_muzzle(RK.pose(q[2], ts))
						ropes.append({"t": ts, "p": m.p, "d": (m.x as Vector3).normalized()})
	rs = []
	for n in crew.size():
		for s: Array in crew[n].seg:
			if s[1] == "unit" and not (s[2].shots as Array).is_empty() and not s[2].has("mute"):
				rs.append_array(RK.rounds([s[2]]))
static func _ix(i: int, j: int) -> int:
	if i == 0 and j < 4:
		return [2, 1, 0, 3][j]
	return i * 24 + ((9 - j / 2) if j % 2 == 0 else (21 - j / 2))

static func outer(i: int) -> void:      # six keep the street behind the truck
	var p := {12: Vector2(9.6, 7.8), 13: Vector2(0.6, 8.0), 14: Vector2(13.0, 5.6), 15: Vector2(4.6, 9.0), 23: Vector2(-14.6, 5.0), 22: Vector2(-17.2, 6.6)}
	for d: int in p:
		var q: Vector2 = p[d]
		var o := {"side": 1} if d < 16 else {"way": [Vector2(-14.0, 2.4)]}
		if d == 14:
			o["way"] = [Vector2(6.6, 5.6)]
		crew[i * 24 + d] = start(i, d, ga[d], [world(i, q.x, q.y)], world(i, q.x * 1.9, 44.0), o)
		crew[i * 24 + d]["job"] = "outer"
static func ring(i: int) -> void:      # six kneel in an arc before the building and cover the windows
	var a: Array = [[-27.0, -33.6, -40.2, -46.8, -53.4, -60.0], [19.5, 12.5, 5.5, -5.5, -12.5, -19.5], [60.0, 53.4, 46.8, 40.2, 33.6, 27.0]][i]
	var ds := [0, 1, 2, 3, 11, 10] if i > 0 else [11, 10, 9, 21, 8, 20]
	if i == 0:
		a = [-27.0, -33.6, -40.2, -46.8, -53.4, -60.0]
	for n in 6:
		var p := cordon(a[n])
		var o := {"side": 1, "v": 4.8 if i == 2 and n > 1 else 3.7} if n < 4 and i > 0 else {"way": [Vector2(-13.6, -1.8)]}
		var pre: Array = []
		if i == 0:
			pre = [Vector2(-22.6, -6.0), Vector2(-20.6, -0.6)]
		crew[i * 24 + ds[n]] = start(i, ds[n], ga[ds[n]], pre + [p], Vector2(p.x * 0.8, 0.0), o)
		crew[i * 24 + ds[n]]["job"] = "ring"

# ---------------------------------------------------------------- front doors
static func doorteam() -> void:
	var wait := [v(-1.50, 0.56), v(1.50, 0.56), v(-2.45, 0.62), v(2.45, 0.62), v(-3.05, 0.95), v(3.05, 0.95), v(-1.2, 3.5), v(1.2, 3.5), v(-2.1, 3.9), v(2.1, 3.9), v(-1.5, 4.9), v(1.5, 4.9)]
	var spot := [v(-3.0, -3.9), v(3.3, -3.2), v(-1.0, -2.9), v(0.7, -3.6), v(-3.5, -0.95), v(3.6, -0.75)]
	var top := [v(2.9, -3.7), v(0.1, -2.5), v(3.6, -1.1), v(4.6, -3.7), v(-3.4, -2.8), v(6.4, -0.9)]
	for k in 12:
		# nearest men take the far side, so nobody crosses
		var a: Dictionary = crew[_ix(1, k)]
		a["k12"] = k
		var s := -1.0 if k % 2 == 0 else 1.0
		var w: Vector2 = wait[k]
		var on := absf(w.x) < 3.4 and w.y < 2.0
		var t0 := 19.0 + 0.30 * k
		var do: Array = [["till", t0], ["run", ([v(s * 0.5, 10.6), v(s * 1.2, 7.0), v(s * 1.3, 3.2)] if on else [v(s * 0.5, 10.6), v(w.x, 7.0)]) + [w], {"v": 3.6, "hf": -PI / 2 if not on else (0.0 if s < 0.0 else PI), "kn": 1.0 if k > 3 else 0.0, "lo": 1}]]
		var e := GO + 0.22 + 0.33 * k
		if k < 6:
			var p: Vector2 = spot[k]
			var g: Vector2 = G[0][3 if s < 0.0 else 4]
			var pts := [v(s * DOORX, 0.35), v(s * DOORX, -0.9), p]
			do += [["till", e], ["walk", pts, {"v": 3.0, "hf": turn(p, g) if k < 2 else [0, 0, PI, 0.0, PI, 0.0][k], "fire": [[0.95 if k == 0 else 1.0, 3, g3(0, 3 if s < 0.0 else 4)]] if k < 2 else []}]]
		else:
			var n := k - 6
			var q := climb([v(s * DOORX, 2.2), v(s * DOORX * 0.8, 0.2), v(1.2, -2.35 + 0.0 * n), v(8.6, -2.35)], 0, 1)
			var p: Vector2 = top[n]
			do += [["till", GO + 2.4 + 0.36 * n], ["walk", q[0] + [p], {"v": 4.3, "hf": [PI, 0.4, PI, 2.2, PI, PI][n], "hz": q[1]}]]
		act(a, do)
		a.f = 0 if k < 6 else 1

# ---------------------------------------------------------------- ropes and windows
const RSPOT := [Vector2(-15.4, 8.4), Vector2(-10.9, 10.2), Vector2(-7.8, 11.0), Vector2(4.6, 12.2), Vector2(8.8, 11.2)]
const GAP := [Vector2(-11.1, 5.3), Vector2(-8.7, 7.6), Vector2(-7.3, 8.5), Vector2(4.0, 9.9), Vector2(7.3, 8.5)]      # between the kneeling men
const UPW := [[3, -11.2, 0], [3, -8.4, 1], [2, -8.4, 1], [3, 5.6, 2], [2, 8.4, 3]]        # rope -> floor, window, guard it takes: first man up
const LOW := [[2, -14.0, 0], [1, -11.2, 0], [1, -5.6, 1], [2, 2.8, 2], [1, 5.6, 2]]       # second man
static var up0 := [0.0, 0.0, 0.0, 0.0, 0.0]
static func climber(a: Dictionary, i: int, first: bool) -> void:
	var w: Array = UPW[i] if first else LOW[i]
	var f: int = w[0]
	var x: float = ROPES[i]
	var foot := v(x, WF + WALL + 0.04)
	var do: Array = []
	var A := anchor(i)
	if first:
		do = [["face", turn(a.at, v(x, 0.3)), 1.0], ["till", SHOOT - 0.24 + 0.05 * i], ["fire", 1, A + Vector3(0, 0, 0.4)], ["till", SHOOT + 0.8 + 0.05 * i], ["run", [GAP[i], foot], {"v": 4.4, "hf": -PI / 2}]]
	else:
		do = [["wait", 0.1]]
	var c := act(a, do)
	if first:
		c["mute"] = true
	var s0: float = a.t
	if not first:
		s0 = maxf(a.t + 0.7, up0[i] + 2.0)
		act(a, [["till", s0 - [0.9, 0.8, 1.5, 1.4, 1.5][i]], ["run", [[], [], [v(-6.6, 1.9)], [v(4.3, 2.4)], [v(9.4, 1.95), v(7.2, 1.95)]][i] + [foot], {"v": 3.4, "hf": -PI / 2}]])
		s0 = maxf(s0, a.t)
	var z := C.zf(f) + 0.55
	var dx: float = float(w[1]) - x
	var r := {"x": x, "z": z, "a": s0 + 0.15, "b": s0 + 0.15 + z / 2.6 + 0.5, "sx": signf(dx) * 0.45, "go": GO, "rope": i}
	if r.b > GO - 0.6:
		late.append("rope %d %s hangs only at %.2f" % [i, first, r.b])
	if first:
		up0[i] = s0
	(a.seg as Array).append([s0, "rope", r, null, 0.35])
	a["rope"] = r
	a.t = GO + 0.06 * i
	a.at = v(rope_x(r, GO), WF + WALL)
	a.h = -PI / 2
	a.k = 0.0
	a.f = f
	var land := v(float(w[1]) + signf(dx) * 0.55, -1.45)
	var g := G[f][w[2]] as Vector2
	var hold: Vector2 = {3: [v(-10.2, -3.0), v(-7.4, -1.4), v(6.4, -2.4)], 2: [v(-13.6, -2.4), v(-8.2, -2.9), v(0.8, -1.4), v(7.4, -2.2)], 1: [v(-10.4, -1.7), v(-6.2, -2.6), v(5.0, -1.1)]}[f][w[2]]
	act(a, [["jump", land, z, C.zf(f), {"hop": 0.42, "hf": turn(land, g), "hz": flat(f)}], ["fire", 3, g3(f, w[2]), 0.42], ["wait", 0.5], ["walk", [hold], {"v": 1.9, "hf": 0.0 if hold.x < 0.0 else PI}]], {"hz": RK.flat(z), "w0": false})
	a.seg[-1].resize(5)
	a.seg[-1][4] = 0.22
static func window0(a: Dictionary, x: float, s: float, g: int, t0: float) -> void:      # ground floor: over the sill
	a["win"] = [x, s]
	var land := v(x + s * 0.55, -1.45)
	var e := GO + 0.12 + (0.0 if s < 0.0 else 0.34)
	var hold: Vector2 = {-8.4: [v(-10.6, -1.8), v(-7.0, -3.6)], -5.6: [v(-6.5, -1.2), v(-5.0, -3.0)], 5.6: [v(5.0, -3.6), v(6.0, -0.9)], 8.4: [v(8.7, -3.7), v(7.7, -0.6)]}[x][0 if s < 0.0 else 1]
	var gz := g3(0, g)
	act(a, [["till", e], ["jump", land, C.G, C.G, {"hop": 0.92, "hf": turn(land, G[0][g]), "hz": ground}], ["fire", 3, gz, 0.40 if s < 0.0 else 0.9], ["wait", 0.7], ["walk", [hold], {"v": 1.9, "hf": 0.0 if hold.x < 0.0 else PI}]], {"rise": C.G})
	a.f = 0
static func team_a(a: Dictionary, j: int) -> void:
	wall(a, j, 0)
static func team_c(a: Dictionary, j: int) -> void:
	wall(a, j, 2)
static func wall(a: Dictionary, j: int, i: int) -> void:
	if j < 3 - i / 2:
		climber(a, j if i == 0 else 3 + j, true)
		return
	var q: Array = AT_WALL[i][j]
	match q[0]:
		"low": climber(a, q[1], false)
		"win": window0(a, q[1], q[2], {-8.4: 0, -5.6: 1, 5.6: 2, 8.4: 2}[q[1]], 0.0)
		"flank": a["job"] = "flank"
		"ch":      # the charges come in when the ground floor is quiet
			var n: int = q[1]
			var p: Vector2 = CH[0][n] + v(0, 0.62)
			act(a, [["till", GO + 6.2 + [0.0, 0.8, 0.9, 1.7][n]], ["run", [v(7.3, 8.5), v(1.6, 4.0), v(DOORX, 1.6), v(DOORX, -0.6), v(p.x + (1.0 if p.x < 0.0 else -1.0), -2.9), p], {"v": 4.0, "hf": -PI / 2, "kn": 1.0}]])
			a["ch"] = [0, n]
			a["n4"] = n
			a["job"] = "charge"
const CH := {0: [Vector2(-9.2, -5.44), Vector2(-4.6, -5.44), Vector2(2.15, -5.44), Vector2(7.6, -5.44)], 1: [Vector2(-4.3, -5.44), Vector2(4.8, -5.44)], 3: [Vector2(-5.0, -5.44), Vector2(6.9, -5.44)], 5: [Vector2(-4.8, -5.44), Vector2(4.0, -5.44)]}
## Start times so that all of rows [earliest start, metres] pass one point gap seconds apart, first come first served.
static func file(rows: Array, v_: float, gap: float, open := -1e9) -> Array:
	var ix := range(rows.size())
	var arr := rows.map(func(q): return maxf(open, float(q[0]) + float(q[1]) / v_))
	ix.sort_custom(func(a, b): return arr[a] < arr[b])
	var o: Array = []
	o.resize(rows.size())
	var last := -1e9
	for j: int in ix:
		last = maxf(last + gap, arr[j])
		o[j] = last - float(rows[j][1]) / v_
	return o
static func plant(a: Dictionary, f: int, n: int) -> void:
	var p: Vector2 = CH[f][n] + v(0, 0.62)
	act(a, [["till", PLANT - 1.6], ["run", [v(p.x, -3.4), p], {"v": 3.0, "hf": -PI / 2, "kn": 1.0}]])
	a["ch"] = [f, n]

# ---------------------------------------------------------------- from the roof down
static func roofteam() -> void:
	var X0 := shipx(DROP)
	var I0 := X0.affine_inverse()
	var hr := func(p: Vector2, foot: bool) -> float:      # the ramp, carried on past its lip: nobody sinks before the jump
		return X0.origin.z + RK.deckz((I0 * Vector3(p.x, p.y, 0)).x, RAMP2, foot)
	var w := func(x: float, y: float) -> Vector2:
		var q := X0 * Vector3(x, y, 0)
		return Vector2(q.x, q.y)
	var stack := [v(9.0, -1.55), v(9.0, -3.80), v(8.4, -0.95), v(8.4, -4.45), v(7.4, -1.5), v(7.4, -3.9), v(6.6, -2.3), v(6.4, -5.0), v(5.4, -1.4), v(5.2, -3.6), v(2.6, -1.3), v(2.2, -7.6)]
	for m in 12:
		var s := 1.0 if m % 2 else -1.0
		var n := m / 2
		var t0 := T_ON + 0.05 + 0.40 * n + 0.18 * (m % 2)
		var a := {"seg": [], "t": t0, "at": w.call(-9.6 + 1.15 * n, s * 0.62), "h": 0.0, "k": 0.0, "f": 7, "ship": m}
		var lip: Vector2 = w.call(-16.15, s * 0.6)
		var land := lip + v(1.9, 0)
		var rk: int = [10, 11, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9][m]
		var do: Array = [["run", [lip], {"v": 4.2, "hf": 0.0, "lo": 1}], ["jump", land, C.TOP + DROP, C.TOP, {"hop": 0.22, "hf": 0.0, "hz": RK.flat(C.TOP)}]]
		var tg: Array = [Vector3(-2.0, -3.4, C.TOP + 1.15), Vector3(4.6, -7.4, C.TOP + 1.15)]
		if m < 2:
			do += [["walk", [land + v(2.6, -1.2 * s)], {"v": 2.8, "hf": 0.0, "fire": [[0.35, 3, tg[m]]]}], ["wait", 1.6]]
		do += [["run", [stack[rk]], {"v": 5.0, "hf": 0.0 if rk > 3 else (-1.35 if rk % 2 == 0 else 1.35), "kn": 1.0 if rk > 5 else 0.0}]]
		if rk > 9:
			a.f = 7
			act(a, do + [["face", [0.9, -1.2][m], 1.0]], {"hz": hr, "ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": X0, "till": T_ON + 0.05}})
			a["in"] = a.t
			crew.append(a)
			continue
		var f: int = [6, 6, 6, 6, 5, 5, 5, 4, 4, 4][rk]
		var k: int = [0, 1, 2, 3, 0, 2, 3, 0, 2, 3][rk]
		var go := GO + 0.40 + 0.42 * rk
		var q := climb([], 7, f)
		var g0 := g3(f, 0)
		var pre: Array = [[v(7.0, -1.1), v(5.4, -1.2)], [v(7.6, -2.2), v(5.4, -3.5)], [v(4.4, -2.2), v(0.6, -1.4)], [v(4.4, -2.4), v(-0.2, -3.2)]][k]
		var d2: Array = [[["fire", 3, g0, 0.34]], [["fire", 2, g0, 0.5]], [["fire", 3, g3(f, 1)]], [["wait", 0.5], ["walk", [v(-5.6, -1.9)], {"v": 2.8, "hf": PI, "fire": [[1.25, 3, g3(f, 2)]]}]]][k]
		do += [["till", go], ["walk", q[0] + pre, {"v": 4.3, "hf": turn(pre[1], G[f][[0, 0, 1, 1][k]]), "hz": q[1]}]] + d2
		a.f = f
		a["in"] = 0.0
		act(a, do, {"hz": hr, "ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": X0, "till": T_ON + 0.05}})
		a["in"] = a.t
		crew.append(a)

# ================================================================ guards
static func guards() -> void:
	var ends := {}
	for a: Dictionary in crew:
		for s: Array in a.seg:
			if s[1] != "unit":
				continue
			for q: Array in s[2].fire:
				var p: Vector3 = q[2]
				var key := "%.1f/%.1f/%d" % [p.x, p.y, int(round(p.z))]
				if not ends.has(key) or float(q[0]) + 0.1 < float(ends[key][0]):
					ends[key] = [float(q[0]) + 0.10, (pose(a, float(q[0])).root as Transform3D).origin]
	var add := func(p: Vector2, z: float, i: int, show: float) -> void:
		var e: Array = ends.get("%.1f/%.1f/%d" % [p.x, p.y, int(round(z + 1.15))], [])
		if e.is_empty():
			late.append("nobody shoots the guard at %s z %.1f" % [p, z])
			return
		var from: Vector3 = e[1]
		var d := (p - v(from.x, from.y)).normalized()
		var aim := v3(v(from.x, from.y), from.z + 1.3)
		var end: float = e[0]
		var t0 := maxf(GO - 2.4 if z < C.TOP - 1.0 else T_ON - 0.6, end - 7.0)
		var do: Array = [["wait", 0.2 + 0.13 * i]]
		if end - GO > 1.6 and z < C.TOP - 1.0:
			do = [["till", GO + 0.15 + 0.1 * i], ["fire", 4, aim + Vector3(0.6, 0.3, 0.2)]]
			while end - float(RK.man({"at": p, "h": 1.2, "z": z, "t": t0, "do": do}).clock) > 1.3:
				do += [["wait", 0.35 + 0.1 * i], ["fire", 4 if do.size() % 4 else 3, aim + Vector3(-0.5, 0.4, 0.25 * (do.size() % 3))]]
		else:
			do += [["till", end - 0.75], ["aim", aim]]
		men.append(RK.man({"at": p, "h": 1.0 + 0.6 * i, "z": z, "t": t0, "do": do, "end": end, "vel": Vector3(d.x * 1.6, d.y * 1.6, 0.25), "show": show}))
	for f: int in G:
		for i in (G[f] as Array).size():
			add.call(G[f][i], C.zf(f), i, GO - 0.2)
	add.call(v(-2.0, -3.4), C.TOP, 0, 0.0)
	add.call(v(4.6, -7.4), C.TOP, 1, 0.0)

# ================================================================ the man they came for
const BV := 3.4
static func prisoner() -> void:
	var at := v(-0.6, -1.2)
	var q := climb([v(7.4, -2.6)], 1, 0)
	var ramp := [world(2, -15.6, 0.0), world(2, -12.9, 0.0), world(2, -8.6, 0.0), world(2, -1.0, 0.0)]
	var way: Array = q[0] + [v(1.4, -1.7), v(0.0, -0.4), v(0.0, 3.2), v(5.7, 9.3), v(8.6, 15.6)] + ramp
	var nr: int = (q[0] as Array).size() + 5
	var hz: Array = q[1] + [[nr, rampz(2)]]
	var f := RK.man({"at": at, "h": 0.6, "t": BIND + 0.9, "look": "boss", "do": [["till", LEAD], ["run", way, {"v": BV}]], "hands": true, "show": GO - 0.2,
		"idle": func(t: float) -> Dictionary: return RK.V.full(R.mix(RK.hands_up(t), RK.bound(t), ss(BIND, BIND + 0.8, t))) if t > GO + 0.8 else RK.V.stand().merged({"rifle": false}, true)})
	var z := {"hz": [[-1.0, flat(1)]]}
	for r: Array in hz:
		(z.hz as Array).append([LEAD + 0.175 + RK.plen(at, way.slice(0, int(r[0]) + 1)) / BV, r[1]])
	f["mod"] = func(p: Dictionary, t: float) -> Dictionary:
		var g: Transform3D = p.root
		var h: Callable = z.hz[0][1]
		for r: Array in z.hz:
			if t >= float(r[0]):
				h = r[1]
		g.origin.z += float(h.call(v(g.origin.x, g.origin.y), false))
		p["root"] = g
		return p
	boss = f
	boss["in"] = LEAD + 0.35 + RK.plen(at, way) / BV
	# four walk with him: two ahead, one with a hand on his shoulder, one behind
	var join := LEAD + 0.175 + RK.plen(at, [way[0]]) / BV
	for e: Array in [[8, 2.4], [7, -2.4], [6, -0.95], [9, 4.0]]:
		var a: Dictionary = crew[_ix(1, int(e[0]))]
		var arr := join - float(e[1]) / BV
		var pre: Array = [v(6.2, -2.4 + 0.2 * (int(e[0]) % 2))] if int(e[0]) == 9 else []
		var t0 := RK.gotime(a.at, pre + [way[0]], BV, arr)
		if t0 < float(a.t):
			late.append("escort %d late" % e[0])
		var side: Array = way.duplicate()
		var c := act(a, [["till", t0], ["run", pre + side, {"v": BV, "lo": 1, "hz": hz.map(func(r): return [int(r[0]) + pre.size(), r[1]])}]])
		a["done"] = true
		a["escort"] = e[0]
		(a.seg as Array).append([a.t + 0.1, "home", crew[_ix(2, 8 + [8, 7, 6, 9].find(int(e[0])))].dock, CV.parked(2), 0.6])

# ================================================================ out, and home
static func leave_all() -> void:
	plant(crew[_ix(1, 10)], 1, 0)
	plant(crew[_ix(1, 11)], 1, 1)
	for a: Dictionary in crew:
		pass
	# the ship takes its twelve back off the roof
	var X2 := shipx(TIP2)
	var hr := RK.on_ship(X2, RAMP2, RK.flat(C.TOP))
	var rows: Array = []
	var who: Array = []
	for a: Dictionary in crew:
		if a.has("ship"):
			var q := (climb([v(8.4, -2.0)], a.f, 7) if int(a.f) < 7 else [[v(7.6, -5.2 if int(a.ship) else -3.0)], []])
			var s := 1.0 if int(a.ship) % 2 else -1.0
			var lip := v(X2.origin.x + 16.6, X2.origin.y - 0.55 * s)
			a["way"] = [q[0] + [v(4.0, lip.y), lip], q[1], s]
			who.append(a)
			rows.append([[49.4, 52.0, 54.4, 56.8][int(a.f) - 4], RK.plen(a.at, a.way[0])])
	var go := file(rows, 4.6, 0.36, T_ON2 + 0.4)
	for i in who.size():
		var a: Dictionary = who[i]
		var n := 0
		for g in who.size():
			if float(who[g].way[2]) == float(a.way[2]) and go[g] + float(rows[g][1]) / 4.6 < go[i] + float(rows[i][1]) / 4.6 - 0.01:
				n += 1
		var p := X2 * Vector3(-3.6 - 1.05 * n, 0.62 * float(a.way[2]) * -1.0, 0)
		var pts: Array = a.way[0] + [v(p.x, p.y)]
		act(a, [["till", go[i]], ["run", pts, {"v": 4.6, "hf": PI, "hz": a.way[1] + [[(a.way[0] as Array).size() - 2, hr]]}]], {"ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": X2, "from": T_OFF2 - 0.1}})
		if a.t > T_OFF2 - 0.2:
			late.append("ship man %d aboard at %.2f" % [a.ship, a.t])
		a["done"] = true
	# through the front door
	rows = []
	who = []
	for i in 3:
		for d in 24:
			var a: Dictionary = crew[i * 24 + d]
			if a.has("done") or a.get("job", "") in ["outer", "ring", "flank"]:
				continue
			if a.has("win"):      # back out of the window it came in by
				var x: float = a.win[0]
				var s: float = a.win[1]
				act(a, [["till", PULL + (0.0 if s < 0.0 else 0.7)], ["run", [v(x + s * 0.45, -1.25)], {"v": 3.4, "hf": PI / 2, "lo": 1}], ["jump", v(x + s * 0.45, 1.35), C.G, 0.0, {"hop": 0.66, "hf": PI / 2, "hz": RK.flat(0.0)}]])
				a["way"] = []
				continue
			var q := climb([v(8.4, -2.0)] if int(a.f) > 0 else [], a.f, 0)
			if int(a.f) > 0:
				q[0] = (q[0] as Array) + [v(1.6, -1.6)]
			a["way"] = [q[0], q[1]]
			who.append(a)
			rows.append([[PULL + 0.1, PULL + 0.1, LEAD + 5.0, LEAD + 3.5][int(a.f)], RK.plen(a.at, (q[0] as Array) + [v(0, -0.4)])])
	go = file(rows, 4.5, 0.34)
	var seat := [0, 0, 0]
	for i in who.size():
		var a: Dictionary = who[i]
		var x := 0.5 if a.truck == 2 else -0.5
		var i0: int = a.truck
		var m: int = seat[i0]
		seat[i0] += 1
		var out: Array = [[v(-3.4, 4.0), v(-11.1, 5.3), v(-14.6 - 1.15 * (2 - m % 3), 8.2 - 1.3 * (m / 3))], [v(-1.5, 8.0), v(-2.27, 10.35), v(-6.0 - 1.2 * (3 - m % 4), 13.6 - 1.3 * (m / 4))], [v(1.5, 8.0), v(5.7, 9.3), v(10.6 + 1.25 * (2 - m % 3), 12.2 - 1.3 * (m / 3))]][i0]
		act(a, [["till", go[i]], ["run", a.way[0] + [v(x, -0.4), v(x, 2.9)] + out, {"v": 4.5, "hz": a.way[1], "hf": [2.9, 2.2, 0.9][i0]}]])
		a.f = 0
	# up the ramps: one file for each wall
	for i in 3:
		var od := [13, 15, 12, 14]
		for m in 4:
			var a: Dictionary = crew[i * 24 + od[m]]
			var L: Array = [world(i, X.DX0 + 0.60, 4.5), world(i, X.DX0 + 0.60, 3.2), world(i, X.DX0 + 0.60, 1.1), world(i, X.dock(a.dock).origin.x + 0.2, 0.5)]
			act(a, [["till", LAST + 0.75 * m], ["run", L, {"v": 3.4, "hz": [[0, rampz(i)]]}]])
			a["home"] = a.t
			(a.seg as Array).append([a.t, "home", a.dock, CV.parked(i)])
		for s in 2:
			rows = []
			who = []
			for a: Dictionary in crew:
				var tr: int = a.get("truck", -1)
				if a.has("done") or tr < 0 or a.has("home"):
					continue
				var dk: int = a.dock
				if a.get("job", "") == "charge":      # they change places with the four who took the prisoner to the right-hand truck
					tr = 1
					dk = crew[_ix(1, [8, 7, 6, 9][int(a.n4)])].dock
				if tr != i or (dk < 12) != (s == 0):
					continue
				var sg := -1.0 if s == 0 else 1.0
				var tip := world(i, -13.0, sg * 0.60)
				var pre: Array = []
				var job: String = a.get("job", "")
				if job == "outer":
					pre = [world(i, -14.4, 2.4)] if a.at != world(i, -14.6, 5.0) else []
					if dk < 16:
						pre = [world(i, -9.6, 4.4)] + pre
				else:
					pre = [[v(-20.6, -0.6), v(-23.4, -7.0), world(0, -14.8, -0.9)], [v(-10.6, 13.4), world(1, -14.8, -1.2)], [v(11.3, 17.4), world(2, -15.0, -0.8)]][i]
					if i == 0 and float(a.at.x) < -18.5 or i == 1 and float(a.at.x) < -10.0:
						pre = pre.slice(1)
				if job != "outer":
					for m in pre.size() - 1:
						var u: Vector2 = ((pre[m + 1] as Vector2) - (pre[m] as Vector2)).normalized()
						pre[m] = (pre[m] as Vector2) + u.orthogonal() * -0.42 * sg
				a["way"] = pre + [tip]
				a["dk"] = dk
				var e: float = float(a.t) + 0.1
				if job == "outer":
					e = LAST + 0.05 * dk
				elif job in ["ring", "flank"]:
					e = 60.4
				elif i == 2:
					e = maxf(e, float(boss["in"]) - 1.5)
				who.append(a)
				rows.append([e, RK.plen(a.at, a.way)])
			go = file(rows, 4.3, 0.46)
			for m in who.size():
				var a: Dictionary = who[m]
				var x := X.dock(a.dk).origin.x
				var sg := -1.0 if s == 0 else 1.0
				var pts: Array = a.way + [world(i, -8.8, sg * 0.55), world(i, x, sg * 0.50)]
				act(a, [["till", go[m]], ["run", pts, {"v": 4.3, "hz": [[(a.way as Array).size() - 2, rampz(i)]]}]])
				a["home"] = a.t
				(a.seg as Array).append([a.t, "home", a.dk, CV.parked(i)])
				if a.t > ROLL - 2.6:
					late.append("truck %d dock %d home at %.2f" % [i, a.dk, a.t])

# ================================================================ checks
static func where(a: Dictionary, t: float) -> Vector3:
	var s: Array = a.seg
	var i := s.size() - 1
	while i > 0 and t < float(s[i][0]):
		i -= 1
	if s[i][1] == "unit":
		var c: Dictionary = s[i][2]
		var P := Q.pos(c, t)
		return Vector3(P.x, P.y, float((RK._hz(c, t) as Callable).call(P, false)))
	if s[i][1] == "dock":
		var P := Q.pos(s[i][2], t)
		var q: Vector3 = (s[i][3] as Transform3D) * Vector3(P.x, P.y, 0)
		return q + Z * W.ride(P, {}).x
	return (one(s[i], t).root as Transform3D).origin
static func report() -> void:
	setup()
	for l: String in late:
		print("NOTE late: " + l)
	for i in 3:
		print("NOTE truck %d at the stage: %s" % [i, range(12).map(func(j): return snappedf(crew[_ix(i, j)].seg[1][0], 0.1))])
	print("NOTE door team up: %s" % [range(6, 12).map(func(j): return snappedf(crew[_ix(1, j)].seg[1][2].end, 0.1))])
	print("NOTE ropes: %s" % [crew.filter(func(a): return a.has("rope")).map(func(a): return [a.rope.rope, snappedf(a.rope.a, 0.1), snappedf(a.rope.b, 0.1)])])
	print("NOTE roof team set: %s" % [crew.filter(func(a): return a.has("ship")).map(func(a): return snappedf(a["in"], 0.1))])
	print("NOTE boss aboard %.2f, ga last %.2f, rounds %d, men %d" % [boss["in"], ga.max(), rs.size(), men.size()])
	var worst := {}
	var t := OUT
	while t < ROLL:
		var p: Array = crew.map(func(a): return where(a, t))
		for i in p.size():
			for tr in 3:
				var l := local(tr, v(p[i].x, p[i].y))
				if absf(l.x) < 8.4 and absf(l.y) < 2.25 and p[i].z < 1.2 and p[i].z < 20.0:
					var k := "trailer%d/%d" % [tr, i]
					if not worst.has(k):
						worst[k] = [0.0, t, l]
			for j in range(i + 1, p.size()):
				if absf(p[i].z - p[j].z) < 1.5:
					var d := v(p[i].x - p[j].x, p[i].y - p[j].y).length()
					if d < 0.50 and p[i].z + p[j].z < 60.0:
						var home: bool = t > float(crew[i].get("home", 1e9)) - 2.0 or t > float(crew[j].get("home", 1e9)) - 2.0
						var k := "%d-%d%s" % [i, j, " (in trailer)" if home else ""]
						if not worst.has(k) or d < float(worst[k][0]):
							worst[k] = [d, t, p[i]]
		t += 0.1
	for k: String in worst:
		if not k.ends_with(")"):
			print("NOTE close %s %.2f at %.1f  %s" % [k, worst[k][0], worst[k][1], worst[k][2]])
	print("NOTE pairs %d" % worst.size())
