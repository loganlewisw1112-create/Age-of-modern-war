extends RefCounted
## Wide shot, sunset. Five ships come in low over the hills to a dug-in frontline base under shellfire. Three brake onto the marked pads and drop their ramps, two swing their tails to the front wall and let
## their robots down by jetpack. Sixty robots form squads and go out through the gate toward the smoke; the ships lift one after the other. Drawn by raidvid.py (scenery baked), actors: raid_kit.gd.
const RK = preload("../raid_kit.gd")
const F = preload("../sites/fob.gd")
const FX = RK.FX
const R = RK.R
const J = preload("../jetpack.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 30.0
const TD := [11.7, 10.3, 12.7]      # wheels down
const UP := [21.2, 19.2, 23.2]      # lifts again
const HV := [9.3, 10.1]             # the two others hang still
const GO := [18.3, 19.1]            # and leave

static func info() -> Dictionary:
	return {"title": "Dropship: five ships into the frontline base", "len": LEN, "grade": "dusk", "states": ["base"], "paint": F.paint(""), "views": [
		{"name": "side", "k": 1.5, "w": 1920, "h": 1080, "bake": [4500, 2000, 2350, 1050]}, {"name": "close", "k": 3.0, "w": 1920, "h": 1080, "bake": [5500, 2700, 2100, 1420]}]}
static func bake(S: Array, T: Dictionary, _st: String) -> void: F.build(S, T, "")
static func look(_t: float) -> Array: return ["base", "base", 0.0]
static func cam(t: float, v: String) -> Vector3:
	var sh := Vector3.ZERO
	for q: Array in SHELL:
		var d := t - float(q[0])
		if q[4] and d > 0.0 and d < 0.6:
			sh += Vector3(0, 0, 0.35) * exp(-d * 7.0) * sin(d * 46.0)
	if v == "side":
		var c := RK.Q.ch([[0.0, -76.0, -1.0], [4.0, -58.0, -1.0], [9.0, -24.0, 0.0], [14.0, 2.0, 1.0], [20.0, 24.0, 1.0], [LEN, 56.0, 0.0]], t)
		return Vector3(c[0], c[1], 5.0) + sh
	if t < 15.4:      # lead ship: in, down, ramp, first files
		var c := RK.Q.ch([[0.0, -40.0, 0.0, 6.0], [8.0, -34.0, 0.0, 5.0], [11.0, -22.0, 0.0, 2.5], [15.4, -8.0, 0.0, 1.5]], t)
		return Vector3(c[0], c[1], c[2]) + sh
	if t < 22.4:      # jetpack drop
		var c := RK.Q.ch([[15.4, 44.0, -19.0, 5.0], [22.4, 50.0, -15.0, 2.0]], t)
		return Vector3(c[0], c[1], c[2]) + sh
	var c := RK.Q.ch([[22.4, 58.0, -1.0, 1.0], [LEN, 74.0, 0.0, 1.0]], t)      # out of the gate
	return Vector3(c[0], c[1], c[2]) + sh

# ================================================================ ships
static func rest(i: int) -> Transform3D: return Transform3D(Basis(Z, PI), F.PADS[i])
static func st(i: int, t: float) -> Dictionary:
	if i < 3:
		var p: Vector3 = F.PADS[i]
		var T: float = TD[i]
		var a := t - T
		var o := {"spot": rest(i), "wake": 1.0}
		if t < UP[i]:
			var P := FX.path("in%d" % i, [[T - 14.0, p.x - 176.0, p.y * 1.05, 15.0, 0], [T - 10.0, p.x - 119.0, p.y * 1.02 + 2.0, 13.5, 0], [T - 7.0, p.x - 74.0, p.y - 1.0, 11.5, 0], [T - 5.2, p.x - 44.0, p.y, 10.0, 6], [T - 3.8, p.x - 20.0, p.y, 8.4, 62], [T - 2.6, p.x - 5.5, p.y, 6.4, 142], [T - 1.6, p.x, p.y, 4.4, 180], [T, p.x, p.y, 0.0, 180]], LEN, {"in": true, "touch": [T, 1.1]})
			var s := FX.fly(P, t)
			var idle := RK.ss(0.1, 1.2, a)
			var pl: Array = (s.plumes as Array).map(func(x): return lerpf(x, 0.24, idle))
			s.merge(o.merged({"gear": RK.ss(-4.2, -2.5, a), "door": RK.ss(-2.1, -1.0, a), "ramp": RK.ss(-0.55, 0.75, a), "plumes": pl, "guns": sweep(i, t)}), true)
			return s
		var u := t - float(UP[i])
		var y := -1.0 if i == 0 else 1.0
		var P := FX.path("out%d" % i, [[float(UP[i]) - 0.2, p.x, p.y, 0.0, 180], [float(UP[i]) + 0.5, p.x, p.y, 0.3, 180], [float(UP[i]) + 1.9, p.x - 1.0, p.y, 6.0, 180], [float(UP[i]) + 3.6, p.x - 14.0, p.y + y * 2.0, 10.0, 184], [float(UP[i]) + 6.0, p.x - 52.0, p.y + y * 5.0, 12.0, 182], [float(UP[i]) + 9.0, p.x - 112.0, p.y + y * 7.0, 13.0, 180]], LEN + 4.0, {"out": true})
		return FX.fly(P, t, o.merged({"gear": 1.0 - RK.ss(1.0, 2.6, u), "door": 1.0 - RK.ss(-0.1, 1.3, u), "ramp": 1.0 - RK.ss(-1.0, 0.2, u) if u < 0.2 else 0.0, "guns": sweep(i, t)}))
	var h: Vector3 = F.HOV[i - 3]
	var T: float = HV[i - 3]
	var G: float = GO[i - 3]
	var y := -1.0 if i == 3 else 1.0
	var P := FX.path("hov%d" % i, [[T - 9.6, h.x - 134.0, h.y * 0.62, 17.0, 0], [T - 6.4, h.x - 88.0, h.y * 0.80, 15.0, 0], [T - 3.9, h.x - 45.0, h.y * 0.95, 12.6, 4], [T - 2.4, h.x - 17.0, h.y, 10.8, 60], [T - 1.2, h.x - 3.0, h.y, 9.5, 146], [T, h.x, h.y, h.z, 180], [G, h.x, h.y, h.z, 180], [G + 1.6, h.x - 4.0, h.y + y * 2.0, 11.0, 184], [G + 3.6, h.x - 28.0, h.y + y * 9.0, 13.5, 180], [G + 6.4, h.x - 82.0, h.y + y * 15.0, 14.0, 178], [G + 10.0, h.x - 160.0, h.y + y * 18.0, 15.0, 178]], LEN + 2.0, {"in": true, "out": true})
	return FX.fly(P, t, {"gear": 0.0, "wake": 1.0, "door": RK.ss(T - 1.7, T - 0.7, t) * (1.0 - RK.ss(G - 0.5, G + 0.7, t)), "ramp": 0.0, "guns": sweep(i, t)})
static func sweep(i: int, t: float) -> Dictionary:
	return {"rear_l": Vector2(PI + 0.25 + 0.30 * sin(t * 0.8 + i), -0.12 + 0.06 * sin(t * 1.3)), "rear_r": Vector2(PI - 0.27 + 0.30 * sin(t * 0.7 + i * 2.0), -0.12 + 0.06 * sin(t * 1.1)), "chin": Vector2(0.5 * sin(t * 0.6 + i), -0.2)}

# ================================================================ robots
static var acts: Array = []
static var dk: Array = []
const LANE := [[Vector2(-5.0, -24.6), Vector2(18.0, -23.4), Vector2(40.0, -23.0), Vector2(48.5, -13.0), Vector2(54.0, -3.0), Vector2(62.0, -0.8)],
	[Vector2(6.0, 0.0), Vector2(30.0, -0.4), Vector2(48.0, 0.0), Vector2(62.0, 0.0)],
	[Vector2(-5.0, 24.0), Vector2(16.0, 22.4), Vector2(38.0, 21.0), Vector2(48.0, 10.0), Vector2(54.0, 3.0), Vector2(62.0, 0.8)]]
static func setup() -> void:
	if not acts.is_empty():
		return
	for i in 3:
		var X := rest(i)
		var hz := RK.on_ship(X, 1.0, RK.flat(0.0))
		var w := func(x: float, y: float) -> Vector2:
			var q := X * Vector3(x, y, 0)
			return Vector2(q.x, q.y)
		var hold := []
		var lane := []
		var out := []
		out.resize(12)
		for k in 12:      # two files; the first six take the ground, the next six pass through them
			var s := 1.0 if k % 2 else -1.0
			var n := int(k / 2)
			var toe: Vector2 = w.call(-16.6, s * 0.8)
			hold.append(toe + Vector2(11.4 - 2.1 * n, -s * (1.4 + 1.1 * (n % 3))))      # the first out runs farthest, nobody is overtaken
			var l := []
			for j in LANE[i].size():
				var p: Vector2 = LANE[i][j]
				var d: Vector2 = (p - (LANE[i][j - 1] as Vector2 if j > 0 else toe)).normalized()
				if j == 0 and p.x < (hold[-1] as Vector2).x + 3.0:
					continue
				l.append(p + d.orthogonal() * s * (1.25 if p.x < 60.0 else 0.62))
			lane.append(l)
		for s in 2:      # each file keeps its distance all the way to the gate
			var rows := []
			for n in 6:
				var sd := 1.0 if s else -1.0
				var a := float(TD[i]) + 0.62 + 0.40 * n + 0.18 * s
				rows.append([a + RK.plen(w.call(-7.9 + 1.25 * n, sd * 0.62), [w.call(-9.6, sd * 0.64), w.call(-16.4, sd * 0.78), (w.call(-16.6, sd * 0.8) as Vector2) + Vector2(1.6, -sd * 0.3), hold[2 * n + s]]) / 3.9 + 0.95, RK.plen(hold[2 * n + s], lane[2 * n + s])])
			var g := RK.queue(rows, 4.5, 0.46, (27.4 + 0.2 * s - 0.4) if i == 1 else -1e9)
			for n in 6:
				out[2 * n + s] = g[n]
		for k in 12:
			var s := 1.0 if k % 2 else -1.0
			var n := int(k / 2)
			var a := float(TD[i]) + 0.62 + 0.40 * n + (0.18 if s > 0 else 0.0)
			acts.append(RK.unit({"o": i * 12 + k, "ship": i, "at": w.call(-7.9 + 1.25 * n, s * 0.62), "h": 0.0, "t": a, "w0": false, "hz": hz, "ride": {"X": func(t: float) -> Transform3D: return st(i, t).X, "X0": X, "till": float(TD[i]) + 1.5},
				"do": [["run", [w.call(-9.6, s * 0.64), w.call(-16.4, s * 0.78), (w.call(-16.6, s * 0.8) as Vector2) + Vector2(1.6, -s * 0.3), hold[k]], {"v": 3.9, "hf": -s * (0.35 + 0.25 * (2 - n % 3)), "kn": 1.0 if (k % 3) != 0 else 0.0}], ["till", out[k]], ["run", lane[k], {"v": 4.5}]]}))
	# the two hovering ships: twelve jetpack drops each, two squads of six; first down stands nearest the gate and leaves first
	var all := []
	for i in 2:
		var K2 = RK.copy("drop_kit.gd")
		var sh := func(t: float) -> Dictionary: return st(3 + i, t)
		K2.ship = sh
		var c: Vector3 = F.HOV[i]
		var up := -1.0 if i == 0 else 1.0
		var rows: Array = []
		for k in 12:
			var s := (1.0 if k % 2 else -1.0) * up      # the file nearer the gate steps off first
			var n := int(k / 2)
			var o := 1.0 if k % 2 else -1.0      # outer file
			var land := Vector2(c.x + 14.6 + 0.45 * n + (1.4 if o > 0 else 0.0) + 0.25 * sin(k * 2.7), c.y + s * (0.9 + 0.40 * (n % 4)))
			var q := {"rack": (5 - n) + (6 if s > 0 else 0), "y": 0.62 * s, "off": float(HV[i]) + 0.55 + 0.63 * k, "land": land, "H": 0.0, "hop": 0.55 + 0.1 * (k % 3), "free": 0.95 + 0.04 * (k % 4), "v2": 2.2 + 0.1 * (k % 3), "h3": 0.95, "fist": float(k % 3 == 1), "pop": 0.75 + 0.12 * (k % 4), "side": 0.9 * s, "up": 1.2, "mv": [], "seed": k * 1.7 + i}
			q["mv"] = [[0.5, 0.6, [land + Vector2(0.5, 0)], 0.0, 0.0]]
			q["TT"] = K2._make(q).T
			var y0 := 0.62 * o * up
			q["hold"] = Vector2(c.x + 19.8 + 1.25 * o, c.y - up * (7.0 - 2.4 * n + 0.5 * o))
			q["gate"] = [Vector2(55.0 + 1.0 * o, up * 6.0), Vector2(61.5, up * 0.5 + y0), Vector2(68.0, y0), Vector2(82.0, y0 * 1.1), Vector2(97.0 - 2.4 * (n % 3) - (4.0 if n > 2 else 0.0), up * (3.4 + 2.8 * n) + s * 1.4)]
			rows.append(q)
		all.append(rows)
		dk.append(K2)
	var last := 0.0
	for g: int in 4:      # squad after squad through the gate: ship 4 first half, ship 5 first half, then the second halves
		var i := g % 2
		var top := last
		for s in 2:
			var ks := [0, 1, 2].map(func(n: int) -> int: return 2 * (n + (3 if g > 1 else 0)) + s)
			var e := ks.map(func(k: int) -> Array:
				var q: Dictionary = all[i][k]
				return [maxf(float(HV[i]) + 7.0, float(q.TT) + 1.47 + (q.hold as Vector2).distance_to(q.land) / 3.4), RK.plen(q.hold, (q.gate as Array).slice(0, 3))])
			var o := RK.queue(e, 4.5, 0.46, top + 0.2 * s)
			for n in 3:
				all[i][ks[n]]["go"] = o[n]
				last = maxf(last, float(o[n]) + float(e[n][1]) / 4.5 + 0.6)
	for i in 2:
		var up := -1.0 if i == 0 else 1.0
		for k in 12:
			var q: Dictionary = all[i][k]
			var g: float = float(q.go) - float(q.TT)
			var L := RK.plen(q.hold, q.gate)
			var arr := g + L / 4.5 + 0.4
			q["mv"] = [[0.45, (q.hold as Vector2).distance_to(q.land) / 3.4 + 0.5, [q.hold], 0.12 * (1.0 if k % 2 else -1.0), float(k % 2)], [g, L / 4.5 + 0.4, q.gate, 0.15 * up, 0.0]]
			q["low"] = [[g, arr - 0.2]]
			q["fire"] = [[arr + 0.35 + 0.15 * (k % 3), 3, Vector3(130.0, up * (6.0 + 2.0 * k), 1.2)], [arr + 1.2 + 0.2 * (k % 2), 3, Vector3(132.0, up * (3.0 + 2.0 * k), 1.2)]]
		dk[i].setup(all[i], dk[i].ship)

# ================================================================ the fight outside
const SHELL := [[1.2, 78, -14, 2.0, false], [2.6, -20, -55, 1.8, false], [4.1, 84, 26, 2.2, false], [5.3, 30, 55, 1.9, true], [6.6, 72, -34, 2.0, false], [8.2, 90, 6, 2.2, false], [9.4, -46, 51, 1.8, true], [11.0, 76, 30, 2.0, false], [12.6, 24, -50, 1.9, true], [14.0, 98, -12, 2.2, false],
	[15.6, 25, -9, 2.0, true], [17.4, 74, -22, 2.0, false], [18.9, 40, 51, 1.9, true], [20.6, 104, 14, 2.3, false], [22.2, 86, 34, 2.1, false], [23.7, 60, -52, 1.9, false], [25.3, 112, -16, 2.4, false], [27.0, 96, 30, 2.2, false], [28.6, 116, 6, 2.4, false]]
static func tracers(S: Array, T: Dictionary, t: float) -> void:
	for i in 190:
		var t0 := i * 0.165 + 0.1 * FX.hs(i, 1.0)
		for j in 4:
			var d := t - t0 - 0.07 * j
			if d < 0.0 or d > 1.1:
				continue
			var out: bool = FX.hs(i, 2.0) > 0.38
			var y: float = [-38.0, -27.0, -15.5, 16.0, 31.0, 40.0, -9.4, 9.4][int(FX.hs(i, 3.0) * 7.99)]
			var hi := 6.1 if absf(y) > 35.0 or absf(y) < 10.0 else 2.6
			var a := Vector3(62.5, y, hi)
			var b := Vector3(108.0 + 30.0 * FX.hs(i, 4.0), y * 0.7 + 40.0 * (FX.hs(i, 5.0) - 0.5), 0.6)
			if not out:
				var q := a
				a = b
				b = q + Vector3(-1.0 if hi < 4.0 else -30.0, 6.0 * (FX.hs(i, 6.0) - 0.5), 1.2)
			var x := (b - a).normalized()
			var s := 95.0 * d
			if s < a.distance_to(b):
				FX.streak(S, T, a + x * s, a + x * (s + 2.6), 0.045, Color(1.0, 0.24, 0.12, 0.9) if out else Color(0.45, 1.0, 0.35, 0.9), Color(1.0, 0.80, 0.65) if out else Color(0.85, 1.0, 0.75))
			if d < 0.05 and out:
				R.puff(M.part(S, 8), a + x * 0.5, 0.55, Color(1.0, 0.72, 0.35, 0.5))

static func frame(D, t: float) -> void:
	setup()
	for i in 5:
		var s := st(i, t)
		if absf(s.X.origin.x) > 165.0:
			continue
		D.ship(s)
		if s.alt < 14.0:
			FX.downwash(D.E, D.T, t, func(x: float) -> Dictionary: return st(i, x), Callable(), 0.8)
		if i < 3:
			var a := t - float(TD[i])
			if a > 0.0 and a < 2.5:
				FX.thump(D.E, D.T, st(i, TD[i]), a, 0.8)
	for c: Dictionary in acts:
		if t > float(TD[c.ship]) - 1.9 and t < LEN + 1.0:
			var p := RK.draw(D, c, t)
	RK.K.steps(D.E, t, acts)
	for K2 in dk:
		var i: int = dk.find(K2)
		if t < float(HV[i]) - 1.6:
			continue
		for k in K2.bots.size():
			D.robot(K2.rob(k, t))
			var b: Dictionary = K2.bots[k]
			var a: float = t - float(b.tp)
			var X: Transform3D = K2.pack(k, t)
			var bu: float = K2.burn(b, t)
			D.pack(X, {"lit": 1.0})
			if bu > 0.02:
				J.flame(D.E, D.T, X, [bu, bu], J.down(X, 0.10), t)
		K2.fx(D.E, D.T, t)
	tracers(D.E, D.T, t)
	for q: Array in SHELL:
		var d := t - float(q[0])
		if d >= 0.0 and d < 7.0:
			FX.blast(D.E, D.T, Vector3(q[1], q[2], 0), d, q[3])
	for q: Array in [[86, -20, 1.4, 30.0, 3.2, 1.0], [97, 22, 1.4, 27.0, 3.0, 2.0], [78, 41, 0.3, 22.0, 2.4, 3.0], [112, -34, 0.3, 26.0, 3.0, 4.0]]:
		RK.column(D.E, Vector3(q[0], q[1], q[2]), t, q[3], q[4], q[5])
		RK.blaze(D.E, Vector3(q[0], q[1], float(q[2]) * 0.6), t, 1.9, q[5])

static func poses(t: float) -> Array:      # for out/rk/slip.gd
	var o: Array = []
	for c: Dictionary in acts:
		if t > float(TD[c.ship]) + 0.2:
			o.append(["s%d_%d" % [c.ship, int(c.o) % 12], RK.pose(c, t)])
	for i in 2:
		for k in 12:
			if t > float(dk[i].bots[k].T) + 1.0:
				o.append(["h%d_%d" % [i, k], dk[i].rob(k, t)])
	return o
