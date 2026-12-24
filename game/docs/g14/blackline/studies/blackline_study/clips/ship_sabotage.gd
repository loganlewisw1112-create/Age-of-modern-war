extends RefCounted
## Sabotage and vanish, dark night. The ship touches down behind a ridge, six robots go through a gully to the fence of a missile site and lie still while a searchlight passes. Fence cut, one sentry taken with the knife,
## one with two suppressed rounds, both dragged into the dark. A charge on each launcher and on the radar, the control cabin cleared, nobody raises the alarm. Out the way they came, the last pair backward up the ramp;
## as the door shuts the charges go one after the other, missiles cook off, and the ship slips away dark in front of the fire. It never fires a shot.
const RK = preload("../raid_kit.gd")
const C = preload("../sites/samsite.gd")
const SG = preload("sneak_grab_stab.gd")
const DB = preload("drag_body.gd")
const PB = preload("plant_breach.gd")
const RC = preload("roll_charge.gd")
const CF = preload("../charge_fx.gd")
const TK = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const P = C.P
const FX = RK.FX
const R = RK.R
const V = RK.V
const M = R.M
const Z := Vector3(0, 0, 1)
const PAD := Vector3(-69.0, 3.0, 0.0)
const TD := 0.8                     # down behind the ridge
const UP1 := 4.6
const GO := 8.7                     # first robot through the fence
const TD2 := 36.4                   # back for them
const UP2 := 45.7
const B0 := 46.2                    # first charge
const LEN := 53.4
const TCAB := 24.9
const DEADT := [["L1", B0], ["RD", B0 + 0.55], ["L2", B0 + 1.10]]
const OPEN := [["shut", 0.0], ["cab", TCAB], ["d1", B0 + 0.14], ["d2", B0 + 0.69], ["d3", B0 + 1.24]]

static func info() -> Dictionary:
	var l := {}
	for q: Array in OPEN:
		l[q[0]] = C.lamps("shut" if q[0] == "shut" else "open") if q[0] in ["shut", "cab"] else ([] if q[0] != "d1" else C.lamps("open"))
	return {"title": "Dropship: sabotage and vanish", "len": LEN, "grade": "night", "glow": true, "states": OPEN.map(func(q): return q[0]), "paint": C.paint(""), "lamps": l, "views": [
		{"name": "side", "k": 2.6, "w": 1920, "h": 1080, "bake": [4300, 2000, 2700, 900]}, {"name": "close", "k": 5.4, "w": 1920, "h": 1080, "bake": [5400, 2600, 3500, 1150]}]}
static func bake(S: Array, T: Dictionary, st: String) -> void:
	C.build(S, T, "shut" if st == "shut" else "open", {"clip": true, "dead": {"d1": ["L1"], "d2": ["L1", "RD"], "d3": ["L1", "RD", "L2"]}.get(st, [])})
static func look(t: float) -> Array:
	for i in range(OPEN.size() - 1, 0, -1):
		var a: float = OPEN[i][1]
		if t >= a:
			return [OPEN[i - 1][0], OPEN[i][0], clampf((t - a) / (0.45 if i == 1 else 0.12), 0.0, 1.0)]
	return ["shut", "shut", 0.0]
static func cam(t: float, v: String) -> Vector3:
	var sh := Vector3.ZERO
	for q: Array in DEADT:
		var a := t - float(q[1])
		if a > 0.0 and a < 0.9:
			sh += Vector3(0, 0, 0.22) * exp(-a * 6.0) * sin(a * 42.0)
	var c := RK.Q.ch([[0.0, -57.0, 4.0, 3.0], [4.0, -52.0, 4.0, 2.0], [8.0, -38.0, 4.0, 1.5], [12.0, -28.0, 3.0, 1.0], [17.0, -14.0, 1.5, 1.0], [27.5, -10.0, 1.0, 1.0], [32.0, -17.0, 1.5, 1.0], [36.4, -36.0, 4.0, 2.0], [40.0, -47.0, 4.0, 3.0], [44.7, -47.0, 4.0, 3.0], [46.9, -27.0, 5.0, 3.0], [49.4, -25.0, 7.0, 4.0], [LEN, -16.0, 7.0, 5.0]] if v == "side"
		else [[0.0, -58.0, 4.0, 2.0], [2.6, -54.0, 4.0, 1.5], [6.0, -38.5, 3.0, 1.2], [9.6, -35.5, 3.4, 1.2], [13.0, -29.0, 9.4, 1.2], [16.6, -23.6, 12.2, 1.0], [21.6, -24.0, 11.4, 1.0], [23.0, -20.6, 5.4, 1.0], [24.6, -4.0, 3.0, 1.0], [26.0, 2.0, 5.0, 1.0], [28.6, 1.5, 5.0, 1.0], [32.0, -10.0, 6.4, 1.0], [35.6, -28.0, 6.4, 1.2], [38.0, -35.5, 4.0, 1.4], [40.8, -49.0, 3.6, 2.0], [44.6, -52.5, 3.4, 2.4], [46.4, -21.0, 3.0, 3.0], [49.4, -14.0, 3.0, 4.0], [51.4, -31.0, 22.0, 8.0], [LEN, -22.0, 27.0, 8.0]], t)
	return Vector3(c[0], c[1], c[2]) + sh

# ================================================================ the ship: dark, low, never fires
static func base(t: float) -> Dictionary:
	if t < 20.0:
		var A := FX.path("sab_a", [[-1.4, -74.0, 10.0, 6.0, 160], [0.0, -69.4, 3.6, 0.9, 177], [TD, PAD.x, PAD.y, 0.0, 180], [UP1, PAD.x, PAD.y, 0.0, 180], [UP1 + 1.6, -71.5, 3.0, 4.0, 181], [UP1 + 3.4, -86.0, 0.0, 6.6, 184], [UP1 + 6.0, -128.0, -8.0, 9.0, 190], [20.0, -300.0, -30.0, 12.0, 190]], 20.0, {"in": true, "out": true, "bob": 0.2})
		var s := FX.fly(A, t)
		var idle := RK.ss(0.1, 0.7, t - TD) * (1.0 - RK.ss(UP1 - 0.6, UP1, t))
		s["plumes"] = (s.plumes as Array).map(func(x): return lerpf(x, 0.20, idle))
		return s.merged({"spot": pad(), "wake": 1.0, "dim": 0.45, "gear": 1.0 - RK.ss(UP1 + 0.6, UP1 + 2.0, t), "door": 1.0 - RK.ss(UP1 + 0.4, UP1 + 1.6, t), "ramp": 1.0 - RK.ss(UP1 - 0.5, UP1 + 0.8, t)}, true)
	if t < UP2:
		var A := FX.path("sab_b", [[TD2 - 6.0, -58.0, -74.0, 15.0, 104], [TD2 - 4.0, -58.0, -40.0, 9.0, 112], [TD2 - 2.4, -62.0, -16.0, 5.6, 142], [TD2 - 1.0, -68.0, 0.0, 2.6, 172], [TD2, PAD.x, PAD.y, 0.0, 180], [UP2 + 1.0, PAD.x, PAD.y, 0.0, 180]], LEN, {"in": true, "touch": [TD2, 1.0]})
		var s := FX.fly(A, t)
		var idle := RK.ss(0.1, 1.0, t - TD2) * (1.0 - RK.ss(UP2 - 1.0, UP2, t))
		s["plumes"] = (s.plumes as Array).map(func(x): return lerpf(x, 0.20, idle))
		return s.merged({"spot": pad(), "wake": 1.0, "dim": 0.45, "gear": RK.ss(TD2 - 3.0, TD2 - 1.4, t), "door": RK.ss(TD2 - 4.0, TD2 - 2.8, t), "ramp": RK.ss(TD2 - 2.8, TD2 - 1.2, t) * (1.0 - RK.ss(UP2 - 0.3, UP2 + 1.0, t))}, true)
	var A := FX.path("sab_c", [[UP2 - 0.2, PAD.x, PAD.y, 0.0, 180], [UP2 + 0.6, PAD.x, PAD.y, 0.4, 178], [UP2 + 1.9, -67.0, 6.0, 4.4, 150], [UP2 + 3.6, -56.0, 20.0, 8.0, 92], [UP2 + 5.4, -40.0, 36.0, 11.0, 50], [LEN, -8.0, 50.0, 13.0, 24]], LEN + 3.0, {"out": true})
	return FX.fly(A, t, {"spot": pad(), "wake": 1.0, "dim": 0.45, "gear": 1.0 - RK.ss(0.8, 2.2, t - UP2), "door": 1.0 - RK.ss(0.7, 1.9, t - UP2), "ramp": 1.0 - RK.ss(UP2 - 0.3, UP2 + 1.0, t)})
static func pad() -> Transform3D: return Transform3D(Basis(Z, PI), PAD)

# ================================================================ lights that move
const TW := Vector3(-31.0, 15.4, 6.0)
static func beam(t: float) -> Vector3:      # middle of the searchlight on the ground
	var c := RK.Q.ch([[0.0, -40.0, 27.0, 0], [3.0, -43.5, 20.0, 0], [5.2, -41.0, 11.0, 0], [6.5, -35.4, 5.0, 0], [7.5, -33.0, -2.2, 0], [9.0, -34.0, -11.0, 0], [12.0, -43.0, -14.0, 0], [16.0, -46.0, 4.0, 0], [19.0, -43.0, 20.0, 0], [23.0, -32.0, 27.0, 0], [27.0, -22.0, 27.0, 0], [31.0, -30.0, 28.0, 0], [B0, -34.0, 27.0, 0], [B0 + 1.4, -19.0, 8.0, 0], [LEN, -17.0, 6.0, 0]], t)
	return Vector3(c[0], c[1], 0.0)
static func fires() -> Array: return [[C.L1 + Vector3(1.0, 0.6, 0.9), B0, 2.6], [C.RD + Vector3(0.6, 0.4, 1.0), B0 + 0.55, 2.0], [C.L2 + Vector3(-1.0, 0.6, 0.9), B0 + 1.10, 2.6]]
static func power(t: float) -> float:      # the searchlight dies with the generators
	var d := t - B0 - 0.55
	return 1.0 if d < 0.0 else maxf(0.0, 1.0 - d * 1.6) * (0.35 + 0.65 * absf(sin(d * 31.0)))
static func glows(t: float) -> Array:
	var b := beam(t)
	var o := [[b.x, b.y, 4.6, power(t), [1.16, 1.16, 1.06]]]
	for q: Array in fires() + cook().map(func(x): return [x[3], x[4], 1.2]):
		var d: float = t - float(q[1])
		if d < 0.0:
			continue
		var c: Vector3 = q[0]
		var low := 1.0 if c.z < 4.0 else 0.55
		o.append([c.x, c.y, 34.0 * float(q[2]) / 2.0, 0.95 * low * exp(-d * 2.4), [1.25, 0.86, 0.52]])
		if c.z < 4.0:
			o.append([c.x, c.y, 16.0, (0.42 + 0.05 * sin(t * 13.0 + c.x) + 0.05 * sin(t * 21.0)) * RK.ss(0.1, 0.7, d), [1.10, 0.74, 0.44]])
	return o
static func cook() -> Array:      # missiles going off by themselves: [launch, from, dir, to, bang]
	var o: Array = []
	for q: Array in [[B0 + 1.75, C.L1 + Vector3(-5.2, -1.0, 4.2), Vector3(-0.35, -0.2, 0.9), Vector3(-34.0, -30.0, 26.0)], [B0 + 2.5, C.L2 + Vector3(4.6, -0.6, 4.0), Vector3(0.1, -0.3, 0.95), Vector3(10.0, -40.0, 24.0)], [B0 + 3.2, C.L1 + Vector3(-5.6, 0.4, 3.0), Vector3(0.6, 0.1, 0.6), Vector3(2.0, 11.5, 0.3)], [B0 + 4.3, C.L2 + Vector3(5.0, 0.2, 3.0), Vector3(-0.5, 0.1, 0.8), Vector3(-6.0, -30.0, 20.0)]]:
		q[2] = (q[2] as Vector3).normalized()
		o.append(q + [float(q[0]) + FX.missile_time(q[1], q[2], q[3], CK)])
	return o
const CK := {"v0": 14.0, "acc": 60.0, "speed": 46.0, "bow": 0.6, "size": 1.5, "smoke": 1.0}

# ================================================================ poses from the hand-made clips, put into the scene
static func ap(X: Transform3D, h) -> Variant:
	if h is Array:
		return [ap(X, h[0]), ap(X, h[1]), h[2]]
	if h is Dictionary:
		h = (h as Dictionary).duplicate()
		h.p = X * (h.p as Vector3)
		h.x = X.basis * (h.x as Vector3)
		h.z = X.basis * (h.z as Vector3)
	return h
static func wld(p0: Dictionary) -> Dictionary:      # robot pose with its root folded into every key
	var p := R.full(p0).duplicate()
	var X: Transform3D = p.get("root", Transform3D.IDENTITY)
	var f: Dictionary = R.frames(p)
	for q: Array in [["p", "pelvis"], ["c", "chest"], ["h", "head"]]:
		p[q[0] + "B"] = X.basis * V.fb(f[q[1]])
		for k: String in ["yaw", "pitch", "roll"]:
			p[q[0] + k] = 0.0
	for k: String in ["l", "r"]:
		var ft := R._foot(p, k)
		p["f" + k + "B"] = X.basis * Basis(ft[1], (ft[2] as Vector3).cross(ft[1]), ft[2])
		p["f" + k] = X * (p["f" + k] as Vector3)
		p["k" + k] = X.basis * (f["kd_" + k] as Vector3)
		p["pole" + k] = X.basis * (p["pole" + k] as Vector3)
		p["f" + k + "yaw"] = 0.0
		p["f" + k + "pitch"] = 0.0
		p[k + "h"] = ap(X, p[k + "h"])
	for k: String in ["knife", "pistol"]:
		if p.has(k):
			p[k] = ap(X, p[k])
	for k: String in ["pel", "rp"]:
		p[k] = X * (p[k] as Vector3)
	for k: String in ["rd", "ru", "hoff"]:
		p[k] = X.basis * (p[k] as Vector3)
	p.erase("pins")
	p["root"] = Transform3D.IDENTITY
	return p
static func reroot(p: Dictionary) -> Dictionary:      # root back under the hips
	var o := Vector3(p.pel.x, p.pel.y, 0)
	var X := Transform3D(Basis.IDENTITY, -o)
	for k: String in ["pel", "fl", "fr", "rp"]:
		p[k] = (p[k] as Vector3) - o
	for k: String in ["lh", "rh", "knife"]:
		if p.has(k):
			p[k] = ap(X, p[k])
	p["root"] = Transform3D(Basis.IDENTITY, o)
	return p
static func xy(v: Vector3) -> Vector2: return Vector2(v.x, v.y)
static func gnd(yaw: float, p: Vector2) -> Transform3D: return Transform3D(Basis(Z, yaw), Vector3(p.x, p.y, 0))
const T_PL := 2.72      # how long planting takes
static func plant(X: Transform3D, u: float) -> Dictionary:      # up to the slap as made, then the same steps back while the hand goes home
	var e := 1.34
	var p := PB.pose(u if u < e else maxf(0.0, 2.0 * e - u))
	if u >= e:
		var h: Dictionary = PB.pose(e).rh
		var k := 1.0 - RK.ss(0.0, 0.55, u - e)
		p["rh"] = ["rifle", h, k] if k > 0.0 else "rifle"
		TK.clamp_hand(p, "r")
	p["root"] = X
	return p
static func mx(a: Dictionary, b: Dictionary, w: float) -> Dictionary:      # two baked soldiers; hands on the rifle become points in space, and the rifle travels too
	a = open_hands(a)
	b = open_hands(b)
	var o := V._mix(a, b, w)
	if a.has("rp") and b.has("rp"):
		var X := func(p: Dictionary) -> Transform3D: return Transform3D(V.fb(V.B.fx(R._T(), p.rp, p.rd, p.ru)), p.rp).orthonormalized()
		V.put_gun(o, (X.call(a) as Transform3D).interpolate_with(X.call(b), w))
	return o
static func open_hands(p: Dictionary) -> Dictionary:
	if not (p.lh is String or p.rh is String):
		return p
	p = p.duplicate()
	var f: Dictionary = V._frames(p, R._T())
	for k: String in ["l", "r"]:
		if p[k + "h"] is String:
			p[k + "h"] = V.grip(f.pose, p[k + "h"], k)
	return p
static func strap(v: Dictionary) -> Vector3: return V.pt(v, "chest", DB.STRAP)
static func hang(X: Transform3D, u: float, gun: bool) -> Dictionary:      # the man on the drag handle
	var v := DB.him(u)
	if gun:
		v["rifle"] = true
		DB.vgun(v, Transform3D.IDENTITY, 1.0)
	v["root"] = X
	return V.bake(v)

# ================================================================ who does what
static var acts: Array = []
static var men: Array = []
static var rs: Array = []
static var seg: Array = []          # per robot [[from, to, fade in, fade out, Callable(t)], ..]
static var W := {}
const HA := 0.12                    # the sentry by the west launcher looks down the yard
const GA := Vector2(-21.4, 12.2)
const GB := Vector2(7.0, -1.6)
static func lane(p: Vector2, foot: bool) -> float:      # steps and floor of the cabin
	if p.x < -2.9 or p.x > 3.9 or p.y < 3.7 or p.y > 7.45:
		return 0.0
	if p.y < 6.28:
		return 1.0
	if p.x < 1.9 or p.x > 3.4:
		return 0.0
	return maxf(0.0, 0.80 - 0.24 * floorf((p.y - 6.28) / 0.26)) if foot else clampf(1.0 - (p.y - 6.2) / 1.15, 0.0, 1.0)
static func setup() -> void:
	if not W.is_empty():
		return
	W = {"ok": true}
	var hz := RK.on_ship(pad(), 1.0, lane)
	var w := func(x: float, y: float) -> Vector2: return xy(pad() * Vector3(x, y, 0))
	var gap := Vector2(-35.0, 2.4)
	var spot := [Vector2(-35.85, 2.35), Vector2(-37.5, 1.2), Vector2(-37.3, 4.3), Vector2(-38.7, 0.2), Vector2(-38.8, 5.4), Vector2(-40.3, -0.7)]
	var K0 := GA - Vector2.from_angle(HA) * SG.D
	var XK := gnd(HA, K0)
	var F1 := Transform3D(Basis(Z, 0.12), C.L1)
	var F2 := Transform3D(Basis(Z, -0.16), C.L2)
	var W1 := F1 * Transform3D(Basis.IDENTITY, Vector3(-0.05, 1.555, 0))
	var WR := Transform3D(Basis.IDENTITY, C.RD) * Transform3D(Basis.IDENTITY, Vector3(-0.05, 1.555, 0))
	var out := xy(PB.OUT)
	var at := func(X: Transform3D, p: Vector2) -> Vector2: return xy(X * Vector3(p.x, p.y, 0))
	var N := [Vector2(-33.4, -1.6), Vector2(-31.6, -7.4), Vector2(-27.0, -9.4), Vector2(-15.0, -9.2)]      # north way in, behind the bank
	var N2 := [Vector2(-15.0, -8.9), Vector2(-27.0, -9.0), Vector2(-31.4, -7.0), Vector2(-33.2, -1.6)]
	var A := [Vector2(-32.8, 4.8), Vector2(-31.6, 10.0)]      # south way
	var BKW := [Vector2(-4.6, 7.3), Vector2(-11.0, 7.0), Vector2(-17.5, 7.4), Vector2(-23.6, 9.4), Vector2(-28.4, 11.7), Vector2(-31.4, 10.2), Vector2(-32.8, 5.0)]
	var start := func(k: int) -> Dictionary:
		var s := 1.0 if k % 2 else -1.0
		var n := int(k / 2)
		var ly := 3.0 - 0.95 * s
		return {"o": k, "at": w.call(-9.8 + 1.18 * n, s * 0.62), "h": 0.0, "t": 1.05 + 0.30 * n + 0.14 * (k % 2), "hz": hz, "ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": pad(), "till": TD + 0.2, "from": UP2 - 0.4}, "do": [
			["run", [w.call(-13.0, s * 0.66), w.call(-16.6, s * 0.76), Vector2(-49.0, ly), Vector2(-41.8, 4.4 if s < 0.0 else 0.6), spot[k]], {"v": 4.9, "hf": [0.0, 0.1, -0.1, 0.0, 0.4, -0.4][k], "kn": 0.0 if k == 0 else 1.0, "lo": 1}],
			["till", RK.gotime(spot[k], [gap], 3.6, GO + 0.44 * k)]]}
	var seat := [[-6.8, -1.0], [-6.6, 1.0], [-5.2, 1.0], [-4.0, 1.0], [-4.0, -1.0], [-5.2, -1.0]]
	var home := func(k: int, from: Vector2, way: Array, arr: float, v := 5.0) -> Array:      # back through the fence at arr and up the ramp
		var s: float = seat[k][1]
		var pts := way + [gap]
		var o: Array = [["till", RK.gotime(from, pts, v, arr)], ["run", pts + [Vector2(-41.0, 4.2 if s < 0.0 else 0.8), Vector2(-49.4, 3.0 - 0.8 * s), w.call(-16.4, 0.74 * s), w.call(-13.0, 0.66 * s)] + ([w.call(seat[k][0], 0.72 * s)] if k > 1 else []), {"v": v, "hf": 0.0}]]
		return o
	var fin := func(u: Dictionary, more: Array) -> float: return RK.unit(u.merged({"do": u.do + more}, true)).end      # clock after these steps
	seg = [[], [], [], [], [], []]
	men = []
	# ---------------------------------------------------------------- 0: the knife, then the body
	var u0: Dictionary = start.call(0)
	var a0 := [["run", [gap] + A + [Vector2(-28.6, 11.7)], {"v": 4.2, "hf": 0.05, "lo": 1}], ["walk", [Vector2(-26.4, 11.95), K0], {"v": 2.5, "hf": HA}]]
	var TKN: float = fin.call(u0, a0)
	var lie := V.bake(SG.him(4.2))
	var c0 := xy(strap(lie) - strap(DB.him(0.0)))
	var DR := 3.3
	var TDR := TKN + 4.10
	var XD := func(t: float) -> Transform3D: return XK * Transform3D(Basis.IDENTITY, Vector3(c0.x - DB.SPEED * (t - TDR), c0.y, 0))
	var e0 := xy((XD.call(TDR + DR) as Transform3D).origin)
	seg[0] = [[TKN, TDR + 0.55, 0.15, 0.55, func(t: float) -> Dictionary:
		var p := SG.world(minf(t - TKN, 4.2))
		p["root"] = XK
		return p], [TDR, TDR + DR + 0.5, 0.0, 0.5, func(t: float) -> Dictionary:
		var p := DB.pose(t - TDR)
		p["root"] = XD.call(minf(t, TDR + DR))
		return p]]
	W["tk"] = TKN
	W["a"] = func(t: float) -> Dictionary:      # the sentry
		if t < TKN + 0.05:
			return V.bake(RK.alive(men[0], t))
		var v := {}
		if t < TDR + 0.5:
			v = SG.him(minf(t - TKN, 4.2))
			v["root"] = XK * (v.get("root", Transform3D.IDENTITY) as Transform3D)
			v = V.bake(v)
			if t < TKN + 0.3:
				v = mx(V.bake(RK.alive(men[0], t)), v, RK.ss(TKN + 0.05, TKN + 0.3, t))
		if t > TDR:
			var d: Dictionary = hang(XD.call(minf(t, TDR + DR)), minf(t - TDR, DR), true)
			v = d if t >= TDR + 0.5 else mx(d, mx(v, d, RK.ss(TDR, TDR + 0.5, t)), 1.0)
			if t > TDR + DR:      # let go of: he sinks flat
				var l := SG.him(4.2)
				var q := xy((d.pel as Vector3)) - xy(XK.basis * (lie.pel as Vector3))
				l["root"] = Transform3D(XK.basis, Vector3(q.x, q.y, 0)) * (l.get("root", Transform3D.IDENTITY) as Transform3D)
				v = mx(d, V.bake(l), RK.ss(TDR + DR, TDR + DR + 0.45, t))
		return v
	u0["do"] = u0.do + a0 + [["till", TKN + 0.6], ["walk", [e0], {"v": 1.2, "hd": HA}], ["till", TDR + DR + 0.55], ["walk", [Vector2(-28.3, 13.3)], {"v": 2.2, "hf": 0.0, "kn": 1.0}]]
	# ---------------------------------------------------------------- 1: covers, then the west launcher
	var u1: Dictionary = start.call(1)
	var a1 := [["run", [gap] + A + [Vector2(-29.6, 13.2)], {"v": 4.1, "hf": 0.0, "kn": 1.0}], ["till", TKN + 2.4], ["run", [Vector2(-26.8, 10.4), Vector2(-23.9, 7.6), at.call(W1, out)], {"v": 3.8, "hf": 0.12}]]
	var P1: float = fin.call(u1, a1)
	seg[1] = [[P1, P1 + T_PL, 0.2, 0.25, func(t: float) -> Dictionary: return plant(W1, t - P1)]]
	u1["do"] = u1.do + a1 + [["till", P1 + T_PL + 0.05], ["run", [Vector2(-22.4, 7.2), Vector2(-24.4, 8.7)], {"v": 3.4, "hf": 0.1, "kn": 1.0}]]
	# ---------------------------------------------------------------- 2 and 3: second sentry, control cabin
	var u2: Dictionary = start.call(2)
	var a2 := [["run", [gap] + N + [Vector2(-10.0, -7.8), Vector2(-6.4, -5.6)], {"v": 4.8, "hf": 0.35, "lo": 1}], ["walk", [Vector2(-4.4, -4.7)], {"v": 2.2, "hf": 0.27}]]
	var S2: float = fin.call(u2, a2)
	var EB := S2 + 0.52
	men = [RK.man({"at": GA, "h": HA + 0.9, "do": [["till", 9.0], ["face", HA]], "sd": 0.3}), RK.man({"at": GB, "h": 0.4, "do": [["till", 11.0], ["face", 1.0], ["till", 14.6], ["face", 0.3]], "end": EB, "vel": Vector3(-1.6, -0.5, 0.1)})]
	a2 += [["fire", 2, Vector3(GB.x, GB.y, 1.42)], ["wait", 0.25], ["run", [Vector2(2.4, -3.6), Vector2(5.4, -0.9), Vector2(5.9, 3.6), Vector2(5.1, 7.8), Vector2(2.75, 8.3)], {"v": 4.4, "hf": -PI / 2.0, "lo": 1}]]
	var CA: float = fin.call(u2, a2)      # at the foot of the steps
	W["cab"] = CA
	var op := Vector3(-1.3, 5.72, 2.25)
	a2 += [["walk", [Vector2(2.6, 6.6), Vector2(2.45, 5.8), Vector2(1.7, 5.72)], {"v": 2.6, "hf": PI, "fire": [[1.02, 2, op], [1.32, 1, op + Z * 0.3]]}], ["wait", 0.8], ["face", 0.6]]
	men.append(RK.man({"at": Vector2(op.x, op.y), "h": -PI / 2.0, "z": 1.0, "do": [["till", CA + 0.62], ["aim", Vector3(2.5, 6.0, 2.2)]], "end": CA + 1.14, "vel": Vector3(-1.2, 0.0, 0.1), "show": TCAB}))
	u2["do"] = u2.do + a2 + home.call(2, Vector2(1.74, 5.74), [Vector2(2.5, 5.9), Vector2(2.6, 6.8), Vector2(1.6, 8.4)] + BKW, 37.85, 5.4)
	var fb: Dictionary = men[1]
	var rest := V.bake(RK.fpose(fb, EB + 1.9))
	var fr := V.frames(rest)
	var ud := (xy(fr.head.pos) - xy(fr.pelvis.pos)).normalized()
	var hb := (-ud).angle()
	var o3: Vector2 = xy(fr.pelvis.pos) - xy(V.pt(DB.him(0.0), "pelvis")).rotated(hb)
	var u3: Dictionary = start.call(3)
	var a3 := [["run", [gap] + N + [Vector2(-10.4, -8.2), Vector2(-7.2, -7.2)], {"v": 4.8, "hf": 0.5, "kn": 1.0}], ["till", EB + 0.25], ["run", [Vector2(0.6, -4.4), o3 + ud * 0.5, o3], {"v": 4.8, "hf": hb}]]
	var T3 := maxf(fin.call(u3, a3), EB + 1.9)
	var D3 := 2.1
	var X3 := func(t: float) -> Transform3D: return gnd(hb, o3 + ud * DB.SPEED * (t - T3))
	var e3 := xy((X3.call(T3 + D3) as Transform3D).origin)
	seg[3] = [[T3, T3 + D3 + 0.5, 0.6, 0.5, func(t: float) -> Dictionary:
		var p := DB.pose(minf(t - T3, D3))
		p["root"] = X3.call(minf(t, T3 + D3))
		return p]]
	W["b"] = func(t: float) -> Dictionary:
		if t < EB:
			return V.bake(RK.alive(fb, t))
		var v := V.bake(RK.fpose(fb, minf(t, EB + 1.9)))
		var g := V.gun_x(RK.fpose(fb, t))
		if t > T3:
			var d := hang(X3.call(minf(t, T3 + D3)), minf(t - T3, D3), false)
			v = mx(v, d, RK.ss(T3, T3 + 0.6, t))
			if t > T3 + D3:
				var l := SG.him(4.2)
				var q := xy(d.pel as Vector3) - xy(lie.pel as Vector3).rotated(hb)
				l["root"] = gnd(hb, q) * (l.get("root", Transform3D.IDENTITY) as Transform3D)
				v = mx(v, V.bake(l), RK.ss(T3 + D3, T3 + D3 + 0.45, t))
			v["rifle"] = true
			V.put_gun(v, g)
		return v
	var c3 := Vector2(4.3, 8.9)
	u3["do"] = u3.do + a3 + [["till", T3 + 0.7], ["walk", [e3], {"v": 1.3, "hd": hb}], ["till", T3 + D3 + 0.55], ["run", [Vector2(5.0, -1.2), Vector2(5.9, 3.2), Vector2(5.7, 7.2), c3], {"v": 4.6, "hf": 1.0, "kn": 1.0}]] + home.call(3, c3, [Vector2(1.6, 8.7)] + BKW, 37.4, 5.4)
	# ---------------------------------------------------------------- 4: the radar
	var u4: Dictionary = start.call(4)
	var a4 := [["run", [gap] + N + [Vector2(-7.0, -9.6), at.call(WR, out)], {"v": 4.9, "hf": 0.0}]]
	var P4: float = fin.call(u4, a4)
	seg[4] = [[P4, P4 + T_PL, 0.2, 0.25, func(t: float) -> Dictionary: return plant(WR, t - P4)]]
	var c4 := Vector2(-4.0, -8.3)
	u4["do"] = u4.do + a4 + [["till", P4 + T_PL + 0.05], ["run", [c4], {"v": 3.0, "hf": 0.5, "kn": 1.0}]] + home.call(4, c4, N2, 36.0)
	# ---------------------------------------------------------------- 5: rolls one under the east launcher
	var u5: Dictionary = start.call(5)
	var q5 := Vector2(9.0, 0.4)
	var tgt := xy(F2 * Vector3(-2.4, -0.4, 0))
	var h5 := (tgt - q5).angle() - 0.06
	var a5 := [["run", [gap] + N + [Vector2(1.6, -7.6), Vector2(8.6, -6.6), Vector2(9.4, -3.0), q5], {"v": 4.8, "hf": h5}]]
	var P5: float = fin.call(u5, a5)
	seg[5] = [[P5, P5 + 2.2, 0.2, 0.5, func(t: float) -> Dictionary:
		var p := RC.pose(minf(t - P5, 1.9))
		p["root"] = gnd(h5, q5)
		return p]]
	u5["do"] = u5.do + a5 + [["till", P5 + 0.8], ["face", h5 - 0.01, 1.0], ["till", P5 + 2.4]] + home.call(5, q5, [Vector2(9.0, -3.0), Vector2(7.6, -6.6), Vector2(1.0, -7.4)] + N2, 36.5, 5.2)
	# ---------------------------------------------------------------- the first pair is the last out: holds the bank, then backward up the ramp
	for k in 2:
		var u: Dictionary = [u0, u1][k]
		var p: Vector2 = [Vector2(-28.3, 13.3), Vector2(-24.4, 8.7)][k]
		var s: float = seat[k][1]
		var m: Array = home.call(k, p, [Vector2(-30.2, 12.0), Vector2(-31.5, 10.0), Vector2(-32.8, 5.0)] if k == 0 else [Vector2(-28.0, 11.0), Vector2(-31.2, 10.2), Vector2(-32.6, 5.2)], 38.75 - 0.45 * k)
		m[1][1] = (m[1][1] as Array).slice(0, 5) + [w.call(-16.6, 0.78 * s)]
		m[1][2] = {"v": 5.0, "hf": 0.0}
		u["do"] = u.do + m + [["walk", [w.call(-15.6, 0.72 * s), w.call(-12.4, 0.64 * s), w.call(float(seat[k][0]) - 1.6, 0.72 * s)], {"v": 3.0, "hd": 0.0}]]
	W.merge({"p1": P1, "p4": P4, "p5": P5, "w1": W1, "wr": WR, "x5": gnd(h5, q5), "tgt": tgt, "t3": T3, "eb": EB})
	acts = [u0, u1, u2, u3, u4, u5].map(func(u): return RK.unit(u))
	# gate and tower: they never look inwards until it is too late
	men += [RK.man({"at": Vector2(-3.4, 17.4), "h": 1.3, "do": [["till", B0 + 0.35], ["face", -2.4], ["till", B0 + 1.3], ["run", [Vector2(1.6, 21.0), Vector2(3.0, 32.0)], {"v": 5.0}]]}), RK.man({"at": Vector2(8.8, 17.2), "h": 1.7, "do": [["till", B0 + 0.4], ["face", -2.6], ["till", B0 + 1.0], ["face", -0.9]], "end": B0 + 1.32, "vel": Vector3(-2.2, 2.6, 0.8)}),
		RK.man({"at": Vector2(-31.0, 15.6), "h": -2.2, "z": 4.0, "do": [["till", 5.0], ["face", -1.9], ["till", 11.0], ["face", 2.7], ["till", 20.0], ["face", 1.4], ["till", B0 + 0.3], ["face", -0.8]]})]
	rs = RK.rounds(acts)

static func rpose(i: int, t: float) -> Dictionary:
	var p := RK.pose(acts[i], t)
	var hit := false
	for q: Array in seg[i]:
		if t <= float(q[0]) or t >= float(q[1]):
			continue
		var w: float = (RK.ss(q[0], float(q[0]) + float(q[2]), t) if float(q[2]) > 0.0 else 1.0) * (1.0 - RK.ss(float(q[1]) - float(q[3]), q[1], t))
		var x := wld(q[4].call(t))
		if w >= 1.0:
			p = x
		elif seg[i].size() > 1 and q == seg[i][0] and t > float(q[1]) - float(q[3]):      # goes over into the next piece, not back into the script
			p = x
		else:
			p = R.mix(p if hit else wld(p), x, w) if not (hit and q == seg[i][1]) else x
		if hit and q == seg[i][1]:      # knife -> drag
			p = R.mix(W["_k"], x, RK.ss(q[0], float(q[0]) + 0.55, t))
		var wf: float = RK.ss(q[0], float(q[0]) + 0.55, t) if hit else w
		if wf > 0.0 and wf < 1.0:      # the feet step over, they do not slide
			p["fl"] = (p.fl as Vector3) + Z * 0.07 * maxf(0.0, sin(TAU * minf(wf, 0.5)))
			p["fr"] = (p.fr as Vector3) + Z * 0.07 * maxf(0.0, sin(TAU * (maxf(wf, 0.5) - 0.5)))
		W["_k"] = p
		hit = true
	if hit:
		p["root"] = Transform3D.IDENTITY
		return reroot(p)
	if i == 0 and t > 6.0 and t < GO:      # cuts the wire: left hand follows the glowing line
		var a := t - CUT0
		var k := RK.ss(-0.4, 0.0, a) * (1.0 - RK.ss(CUTL, CUTL + 0.35, a))
		if k > 0.0:
			var c := cutline(clampf(a / CUTL, 0.0, 1.0))
			p = RK.hold(p, c + Vector3(-0.10, 0, 0), k)
	return p
static func poses(t: float) -> Array:
	var o: Array = []
	for i in 6:
		if t > TD + 0.25 and t < UP2 - 0.45:
			o.append(["b%d" % i, rpose(i, t)])
	return o

# ================================================================ one picture
const CUT0 := 7.35
const CUTL := 0.95
const FY := 1.62      # the flap: y FY .. FY + 1.56, 2.0 high
static func cutline(u: float) -> Vector3:
	var s := u * 5.5
	if s < 2.0:
		return Vector3(-35.0, FY + 1.56, 0.05 + s)
	if s < 3.5:
		return Vector3(-35.0, FY + 1.56 - (s - 2.0) * 1.04, 2.05)
	return Vector3(-35.0, FY, 2.05 - (s - 3.5))
static func wire(pt, T: Dictionary, y0: float, y1: float, z0: float, z1: float) -> void:      # mesh in the plane x = 0
	var c := Color(0.62, 0.65, 0.66, 0.34)
	var st := 0.30
	var n := int((y1 - y0 + z1 - z0) / st)
	for i in range(-int((z1 - z0) / st), int((y1 - y0) / st) + 1):
		var a := y0 + i * st
		var p := Vector2(maxf(a, y0), z0 + maxf(0.0, y0 - a))
		var q := minf(y1 - p.x, z1 - p.y)
		if q > 0.02:
			M.dline(pt, T, Vector3(0, p.x, p.y), Vector3(0, p.x + q, p.y + q), c)
			M.dline(pt, T, Vector3(0, y0 + y1 - p.x, p.y), Vector3(0, y0 + y1 - p.x - q, p.y + q), c)
	for z: float in [z0, z1]:
		M.dline(pt, T, Vector3(0, y0, z), Vector3(0, y1, z), P.MT[1])
static func frame(D, t: float) -> void:
	setup()
	var S: Array = D.E
	var T: Dictionary = D.T
	var s := base(t)
	if t < 13.0 or t > TD2 - 5.8:
		D.ship(s)
		if s.alt < 13.0:
			FX.downwash(S, T, t, base, Callable(), 0.6)
		if t > TD2 and t < TD2 + 2.5:
			FX.thump(S, T, base(TD2), t - TD2, 0.6)
		if t < TD + 2.5:
			FX.thump(S, T, base(TD), t - TD, 0.6)
	for i in 6:
		var p := rpose(i, t)
		var z: float = (p.root as Transform3D).origin.z
		var full := ["frag", "thermite", "breach"]
		var tp: float = [1e9, W.p1, 1e9, 1e9, W.p4, W.p5][i]
		if i == 5:
			full = ["smoke", "breach", "frag"]
		D.robot(p, RK.planes(z), {"load": full if t < tp + (RC.OFF if i == 5 else PB.T_OFF) else full.slice(0, 2) + [""]})
	# charges
	for q: Array in [[W.p1, W.w1, B0], [W.p4, W.wr, B0 + 0.55]]:
		var u := t - float(q[0])
		if u >= PB.T_OFF and t < float(q[2]):
			var X: Transform3D = q[1]
			var it: Dictionary = PB.held(u, PB.body(u)) if u < PB.T_SLAP else PB.seat()
			var on := RK.ss(PB.T_SLAP, PB.T_SLAP + 0.2, u)
			G.charge(D.S, T, it, "breach", {"root": X, "armed": on, "stuck": RK.ss(PB.T_SLAP - 0.02, PB.T_SLAP + 0.06, u)})
			if on > 0.0:
				blip(S, X * ((it.p as Vector3) + Vector3(0, 0.05, 0)), t, on)
	var v := t - float(W.p5)
	if v >= RC.OFF and t < B0 + 1.10:
		var X: Transform3D = W.x5
		if v < RC.REL:
			G.charge(D.S, T, RC.item(RC.pose(v), v), "frag", {"root": X, "armed": RK.ss(0.62, 0.78, v)})
		else:      # on its edge over the ground, slower and slower, comes to lie under the truck
			var it := RC.item(RC.pose(RC.REL), RC.REL)
			var a := X * Vector3(it.p.x, it.p.y, 0)
			var L := Vector2(a.x, a.y).distance_to(W.tgt)
			var dir := ((W.tgt as Vector2) - Vector2(a.x, a.y)).normalized()
			var d := v - RC.REL
			var tr := L / 3.4
			var g := clampf(d / (2.0 * tr), 0.0, 1.0)
			var x := L * (2.0 * g - g * g)
			var side := Vector3(-dir.y, dir.x, 0)
			var tip := RK.ss(0.94, 1.0, g) * PI * 0.5
			var up := side * cos(tip) + Z * sin(tip)
			var f := Vector3(dir.x, dir.y, 0).rotated(side, x / 0.0645)
			f = (f - up * f.dot(up)).normalized()
			var o := a + Vector3(dir.x, dir.y, 0) * x + Z * lerpf(0.066, 0.022, sin(tip))
			G.charge(D.S, T, {"p": o, "x": f, "z": up}, "frag", {"armed": 1.0})
			blip(S, o + Z * 0.05, t, 1.0)
			if d < 2.0 * tr:
				TK.dust(S, o, 0.12, 0.05, Vector3(0, 0, 0.02), 0.30, 0.08)
	# men
	D.man(W.a.call(t))
	D.man(W.b.call(t))
	for i in range(2, men.size()):
		RK.draw_man(D, men[i], t)
	var ks := t - float(W.tk)
	if ks > SG.STAB and ks < 6.0:
		var XK := gnd(HA, GA - Vector2.from_angle(HA) * SG.D)
		V.hurt(S, T, XK * V.pt(SG.alive(SG.STAB), "chest", V.NECK_R), XK.basis * Vector3(0.1, 1.0, 0.25), ks - SG.STAB, 0.7, 3)
		V.hurt(S, T, XK * V.pt(SG.him(SG.OUT + 0.02), "chest", V.NECK_R), XK.basis * Vector3(-0.2, 1.0, 0.35), ks - SG.OUT - 0.02, 1.0, 5)
	for f: Dictionary in [men[1], men[2]]:
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (V.at(f.fall, 0.0).pel as Vector3) + Z * (0.45 + float(f.get("z", 0.0))), (f.vel as Vector3).normalized() * -0.4 + Z * 0.3, d, 0.6, 3)
	RK.K.draw_rounds(S, T, t, rs, true)
	RK.K.steps(S, t, acts)
	# the fence panel and its flap
	D.mesh("wire", func(P1):
		var pt := M.part(P1, 0)
		wire(pt, T, 0.9, FY, 0.05, 2.3)
		wire(pt, T, FY + 1.56, 3.9, 0.05, 2.3)
		wire(pt, T, FY, FY + 1.56, 2.05, 2.3)
		for k in 3:
			M.dline(pt, T, Vector3(-0.09 * (k + 1), 0.9, 2.3 + 0.105 * (k + 1)), Vector3(-0.09 * (k + 1), 3.9, 2.3 + 0.105 * (k + 1)), Color8(54, 55, 55)), Transform3D(Basis.IDENTITY, Vector3(-35, 0, 0)))
	var op := RK.ss(CUT0 + CUTL + 0.05, CUT0 + CUTL + 0.5, t)
	D.mesh("flap", func(P1): wire(M.part(P1, 0), T, 0.0, 1.56, 0.05, 2.05), Transform3D(Basis(Z, -1.9 * op), Vector3(-35, FY, 0)))
	var ca := t - CUT0
	if ca > 0.0 and ca < CUTL + 1.2:
		var pt := M.part(S, 8)
		for i in 56:
			var u := i / 55.0
			var age := ca - u * CUTL
			if age > 0.0 and age < 0.9:
				var k := exp(-age * 4.0)
				R.puff(pt, cutline(u), 0.035 + 0.03 * k, Color(1.0, 0.25 + 0.6 * k, 0.08 + 0.5 * k * k, 0.75 * k))
		if ca < CUTL:
			R.puff(pt, cutline(ca / CUTL), 0.16, Color(1.0, 0.62, 0.28, 0.35))
			R.sparks(S, T, cutline(ca / CUTL), fposmod(ca, 0.12), 5, 1.4, Vector3(-0.4, 0, -0.3), 0.22, int(ca / 0.12))
	# searchlight
	var g := beam(t)
	var pw := power(t)
	var lamp := TW + (g - TW).normalized() * 0.5
	FX.tubes(M.part(S, 7), [lamp, lamp.lerp(g, 0.35), lamp.lerp(g, 0.75)], [0.18, 0.9, 2.0], [Color(0.92, 0.94, 0.86, 0.34 * pw), Color(0.86, 0.90, 0.84, 0.16 * pw), Color(0.8, 0.86, 0.82, 0.0)], 14)
	R.puff(M.part(S, 8), lamp, 0.34, Color(1.0, 0.98, 0.86, 0.9 * pw))
	# the ripple
	for q: Array in fires():
		var d := t - float(q[1])
		if d < 0.0:
			continue
		var c: Vector3 = q[0]
		FX.blast(S, T, c, d, q[2])
		FX.blast(S, T, c + Vector3(-3.4, 0.6, 0.6), d - 0.22, float(q[2]) * 0.7)
		FX.blast(S, T, c + Vector3(3.2, -0.4, 0.8), d - 0.40, float(q[2]) * 0.6)
		RK.blaze(S, c + Z * 0.4, t, 2.1, c.x, RK.ss(0.15, 0.6, d))
		RK.blaze(S, c + Vector3(-2.8, 0.2, 0.2), t, 1.5, c.x + 4.0, RK.ss(0.4, 0.9, d))
		RK.column(S, c + Z * 1.6, t, 18.0, 1.9, c.x * 0.1 + 5.0, Vector3(1.4, -0.6, 0), 0.10, int(64 * RK.ss(0.0, 3.0, d)))
	for q: Array in cook():
		var d := t - float(q[0])
		if d > 0.0 and d < 5.0:
			FX.missile(S, T, d, q[1], q[2], q[3], CK)
		FX.blast(S, T, q[3], t - float(q[4]), 1.3, {"air": (q[3] as Vector3).z > 4.0})
static func blip(S: Array, p: Vector3, t: float, k: float) -> void:
	var b := 1.0 if fposmod(t * 1.6, 1.0) < 0.35 else 0.25
	R.puff(M.part(S, 8), p, 0.07, Color(1.0, 0.30, 0.12, 0.8 * k * b))
	R.puff(M.part(S, 8), p, 0.20, Color(1.0, 0.20, 0.08, 0.28 * k * b))
