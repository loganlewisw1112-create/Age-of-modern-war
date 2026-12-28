extends RefCounted
## Night raid on a seven-floor office: three box trailers in a half circle, 72 robots out, six ways in (front doors, windows, ropes, roof), a prisoner out, charges, and everybody home. Who does what stands in raidcrew.gd.
const C = preload("../sites/office.gd")
const CV = preload("../../atlas_blackline_trailer/convoy.gd")
const RC = preload("../../atlas_blackline_trailer/raidcrew.gd")
const BW = preload("../../atlas_blackline_trailer/boxwreck.gd")
const RK = preload("../raid_kit.gd")
const G = preload("../gear.gd")
const M = RK.M
const R = RK.R
const V = RK.V
const FX = RK.FX
const Z := Vector3(0, 0, 1)
const LEN := 93.0
const FLIP := RC.BOOM + 0.42          # the standing building is swapped for its falling storeys, inside the first dust
const OPEN := [["shut", 0.0], ["blown", RC.GO + 0.05], ["open", RC.GO + 1.0], ["dark", 66.4], ["gone", FLIP]]
static func info() -> Dictionary:
	var l := {}
	for q: Array in OPEN:
		l[q[0]] = C.lamps(q[0])
	return {"title": "Atlas box trailers: three-truck night raid", "len": LEN, "grade": "night", "glow": true, "states": OPEN.map(func(q): return q[0]), "paint": C.paint(), "lamps": l, "views": [
		{"name": "side", "k": 1.8, "w": 1920, "h": 1080, "bake": [2100, 1640, 1050, 1060]}, {"name": "close", "k": 4.8, "w": 1920, "h": 1080, "bake": [4700, 3400, 2350, 2200]}]}
static func bake(S: Array, T: Dictionary, st: String) -> void:
	C.bake(S, T, st)
static func look(t: float) -> Array:
	for i in range(OPEN.size() - 1, 0, -1):
		var a: float = OPEN[i][1]
		if t >= a:
			return [OPEN[i - 1][0], OPEN[i][0], clampf((t - a) / (0.05 if i == 1 or i == 4 else 0.7), 0.0, 1.0)]
	return ["shut", "shut", 0.0]
static func ch(ks: Array, t: float) -> float: return smooth(ks, t)
static func smooth(ks: Array, t: float) -> float:      # through all points, no overshoot
	var i := 0
	while i < ks.size() - 2 and t > float(ks[i + 1][0]):
		i += 1
	var m := func(j: int) -> float:
		if j <= 0 or j >= ks.size() - 1:
			return 0.0
		var a := (float(ks[j][1]) - float(ks[j - 1][1])) / (float(ks[j][0]) - float(ks[j - 1][0]))
		var b := (float(ks[j + 1][1]) - float(ks[j][1])) / (float(ks[j + 1][0]) - float(ks[j][0]))
		return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0
	var T: float = float(ks[i + 1][0]) - float(ks[i][0])
	var u := clampf((t - float(ks[i][0])) / T, 0.0, 1.0)
	var c := u * u * (3.0 - 2.0 * u)
	return lerpf(ks[i][1], ks[i + 1][1], c) + T * u * (1.0 - u) * ((1.0 - u) * float(m.call(i)) - u * float(m.call(i + 1)))
static func cam(t: float, view: String) -> Vector3:
	if view == "side":
		return Vector3(0, 5, 9.5 + 7.0 * RK.ss(18.5, 23.0, t) * (1.0 - RK.ss(31.5, 35.0, t)) + 7.0 * RK.ss(51.0, 54.5, t) * (1.0 - RK.ss(70.5, 74.5, t)))
	var K := [[0.0, 6.0, 27.0, 1.0], [6.5, -6.0, 20.0, 1.0], [11.5, -9.0, 17.0, 1.0], [14.5, -8.0, 11.0, 1.0], [17.4, -7.0, 8.0, 4.0], [19.6, -8.0, 2.0, 12.0], [22.0, -10.0, 0.0, 20.0], [24.6, -10.0, -4.0, 25.5], [26.6, -8.5, -2.0, 20.0], [28.8, -3.0, 1.0, 7.0], [31.6, -2.0, 0.0, 6.5], [34.6, 0.0, -2.0, 12.0], [38.0, 2.0, -3.0, 18.0], [40.6, 2.0, -3.0, 12.0], [42.0, 2.0, -3.0, 6.0], [47.0, 5.0, -2.0, 4.0], [51.0, 0.0, -2.0, 4.0], [54.0, 0.0, 0.0, 4.0], [57.5, 3.0, 5.0, 2.0], [60.6, 4.0, 6.0, 5.0], [63.0, -8.0, -3.0, 22.0], [66.6, -12.0, -5.0, 25.0], [69.4, -4.0, 0.0, 13.0], [71.2, 0.0, 2.0, 10.0], [74.4, -2.0, 4.0, 4.0], [78.0, -12.0, 17.0, 1.0], [81.0, -8.0, 19.0, 1.0], [85.0, 4.0, 18.0, 4.0], [93.0, 10.0, 14.0, 6.0]]
	var o := Vector3.ZERO
	for k in 3:
		o[k] = ch(K.map(func(q): return [q[0], q[k + 1]]), t)
	return o
static func ramp(t: float) -> float: return RK.ss(8.0, 9.2, t) * (1.0 - RK.ss(78.2, 79.7, t))
static func setup() -> void:
	CV.speed = func(t: float) -> float: return CV.V.path([[0.0, 8.6], [3.6, 8.6], [7.4, 0.9], [8.0, 0.0], [RC.ROLL, 0.0], [RC.ROLL + 5.0, 7.5], [LEN + 5.0, 10.5]], t)
	CV.stop = 8.0
	CV.len = LEN
	RC.setup()
static func blip(S: Array, p: Vector3, t: float, k := 1.0) -> void:
	var b := 1.0 if fposmod(t * 1.6, 1.0) < 0.35 else 0.25
	R.puff(M.part(S, 8), p, 0.07, Color(1.0, 0.30, 0.12, 0.8 * k * b))
	R.puff(M.part(S, 8), p, 0.20, Color(1.0, 0.20, 0.08, 0.28 * k * b))
# ---------------------------------------------------------------- charges
static func onwall(p: Vector3) -> Dictionary: return {"p": p, "x": Vector3(1, 0, 0), "z": Vector3(0, 1, 0)}
static func chat(a: Dictionary) -> Vector3:
	var q: Vector2 = RC.CH[a.ch[0]][a.ch[1]]
	return Vector3(q.x, q.y + 0.02, C.zf(a.ch[0]) + 1.05)
static func planted(a: Dictionary) -> float:      # when it sits: the man has knelt there
	return maxf(RC.PLANT, 0.0) + 0.35 * int(a.ch[1]) + 0.5 * int(a.ch[0])
# ---------------------------------------------------------------- frame
static func frame(D, t: float) -> void:
	setup()
	var S: Array = D.E
	var T: Dictionary = D.T
	var op := ramp(t)
	for i in 3:
		CV.draw(D, i, t, {"ramp": op, "door": op})
	# ship
	for w: Array in [[18.4, 36.0], [47.0, LEN]]:
		if t > float(w[0]) and t < float(w[1]):
			var s := RC.base(t)
			var over: bool = (t > 21.0 and t < 31.0) or (t > 51.0 and t < 69.4)
			D.ship(s, [0.0, C.TOP] if over else [0.0])
	# robots
	for n in RC.crew.size():
		var a: Dictionary = RC.crew[n]
		if n < 72:
			if op < 0.02 or t < RC.OUT - 0.9:
				continue
		elif t < 21.4 or t > RC.T_OFF2 + 1.6:
			continue
		var p := RC.pose(a, t)
		var z: float = (p.root as Transform3D).origin.z
		var o := {}
		if a.has("ch"):
			var tp := planted(a)
			var w := RK.ss(tp - 0.55, tp - 0.1, t) * (1.0 - RK.ss(tp + 0.35, tp + 0.7, t))
			if w > 0.0:
				p = RK.hold(p, chat(a) + Vector3(0, 0.10, 0), w)
			o = {"load": ["breach", "frag"] if t < tp - 0.55 else ["", "frag"]}
		elif n in RC.at_door:
			var s := -1.0 if n == RC.at_door[0] else 1.0
			var w := RK.ss(RC.GO - 5.2, RC.GO - 4.7, t) * (1.0 - RK.ss(RC.GO - 4.0, RC.GO - 3.6, t))
			if w > 0.0:
				p = RK.hold(p, Vector3(s * 1.02, 0.10, C.G + 1.25), w)
		D.robot(p, RK.planes(z), o)
	# charges on the walls and on the doors
	for a: Dictionary in RC.crew:
		if a.has("ch") and t > planted(a) and t < RC.BOOM + 0.1:
			G.charge(D.S, T, onwall(chat(a)), "breach", {"armed": 1.0, "stuck": 1.0})
			blip(S, chat(a) + Vector3(0, 0.06, 0), t)
	if t > RC.GO - 4.4 and t < RC.GO:
		for s: float in [-1.0, 1.0]:
			var c := Vector3(s * 0.98, 0.06, C.G + 1.25)
			G.charge(D.S, T, onwall(c), "breach", {"armed": 1.0, "stuck": 1.0})
			blip(S, c + Vector3(0, 0.05, 0), t)
	doors(D, t)
	ropes(D, t)
	# men
	for f: Dictionary in RC.men:
		if t > FLIP:
			break
		RK.draw_man(D, f, t)
		RK.man_shots(S, T, f, t)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (V.at(f.fall, 0.0).pel as Vector3) + Vector3(0, 0, 0.45 + float(f.get("z", 0.0))), (f.vel as Vector3).normalized() * 0.4 + Vector3(0, 0, 0.3), d, 0.6, int(float(f.end) * 7.0) % 9)
	if t > float(RC.boss.show) and op > 0.02:
		var p := RC.bpose(t)
		D.man(p, RK.planes((p.root as Transform3D).origin.z), "boss")
	RK.K.draw_rounds(S, T, t, RC.rs, true)
	fall(D, t)
static func doors(D, t: float) -> void:
	var d := t - RC.GO
	if d < 0.0 or t > FLIP:
		return
	var T: Dictionary = D.T
	for s: float in [-1.0, 1.0]:      # leaves, hinge at the outer side
		var X := RK.thrown(Transform3D(Basis.IDENTITY, Vector3(s * 1.15, -0.15, C.G)), Vector3(s * 2.6, -4.6, 3.0), Vector3(-2.6, 0.25 * s, 0.9 * s), C.G, d, 0.03) * Transform3D(Basis.IDENTITY, -Z * C.G)
		D.mesh("oleaf%d" % int(s), func(P1): C.leaf(M.part(P1, 0), T, -s, true), X, [C.G])
	RK.breach(D.E, T, Vector3(-0.8, 0.15, C.G + 1.3), Vector3(-0.2, 0.9, 0.25).normalized(), d, 1.3)
	RK.breach(D.E, T, Vector3(0.8, 0.15, C.G + 1.3), Vector3(0.2, 0.9, 0.25).normalized(), d, 1.3)
	RK.breach(D.E, T, Vector3(9.4, -2.65, C.TOP + 1.1), Vector3(-0.95, 0, 0.2).normalized(), d, 1.0)
	for x: float in [-0.9, 0.9]:
		BW.fireball(D.E, Vector3(x, 0.5, C.G + 0.9), d, 1.25, x + 2.0)
		BW.fireball(D.E, Vector3(x * 0.3 + 8.9, -2.6 + 0.4 * x, C.TOP + 0.6), d, 0.8, x + 5.0)
static func ropes(D, t: float) -> void:
	if t > FLIP:
		return
	for i in RC.ropes.size():
		var q: Dictionary = RC.ropes[i]
		var d := t - float(q.t)
		if d < 0.0:
			continue
		var A := RC.anchor(i)
		var top := Vector3(A.x, -0.02, C.zf(4) + 0.02)
		var pt := M.part(D.S, 3)
		var fly := clampf(d / 0.55, 0.0, 1.0)
		var head: Vector3 = (q.p as Vector3).lerp(top, fly) + Z * 1.6 * sin(PI * fly)
		var pts: Array = []
		if fly < 1.0:
			for j in 13:
				var u := j / 12.0
				var p: Vector3 = (q.p as Vector3).lerp(head, u)
				pts.append(p + Vector3(0.12 * sin(u * 9.0 + i), 0, -0.9 * sin(PI * u) * fly))
			if d < 0.35:
				R.puff(M.part(D.E, 8), (q.p as Vector3) + (q.d as Vector3) * 0.15, 0.22, Color(1.0, 0.8, 0.45, 0.6 * (1.0 - d / 0.35)))
				FX.soft(M.part(D.E, 6), (q.p as Vector3) + (q.d as Vector3) * 0.4, 0.3 + d, Color(0.5, 0.5, 0.5, 0.22 * (1.0 - d / 0.35)))
		else:      # falls against the wall and hangs down it
			var w := RK.ss(0.55, 1.5, d)
			for j in 17:
				var u := j / 16.0
				var a: Vector3 = top.lerp(q.p, u) - Z * 0.9 * sin(PI * u)
				var b := Vector3(A.x + 0.03 * sin(u * 11.0 + d * 4.0) * exp(-0.9 * (d - 0.55)), 0.0 if j == 0 else 0.36, lerpf(top.z, 0.06, u))
				var g := a.lerp(b, w)
				g.z = maxf(g.z, 0.05)
				pts.append(g)
			for j in 14:      # loose end on the ground
				var h := TAU * j / 9.0
				if w > 0.9:
					pts.append(Vector3(A.x + 0.20 * sin(h), 0.55 + 0.17 * cos(h) + 0.01 * j, 0.05))
		for j in pts.size() - 1:
			var u: Vector3 = pts[j + 1] - pts[j]
			if u.length() > 0.004:
				M.cyl(pt, D.T, (pts[j] + pts[j + 1]) * 0.5, u.normalized(), 0.019, u.length() * 0.5, 5, R.flat(Color8(58, 60, 64)), {"edge": false})
		# three-armed hook over the parapet
		for k in 3:
			var e := Vector3(cos(TAU * k / 3.0 + 0.5), sin(TAU * k / 3.0 + 0.5), 0.5).normalized() * 0.20
			M.cyl(pt, D.T, head + e * 0.5, e.normalized(), 0.018, 0.10, 5, RK.B.ST, {"edge": false})
# ---------------------------------------------------------------- the building comes down
static func fall(D, t: float) -> void:
	var d := t - RC.BOOM
	if d < 0.0:
		return
	var S: Array = D.E
	var T: Dictionary = D.T
	for a: Dictionary in RC.crew:      # charges, one after the other within a quarter of a second
		if a.has("ch"):
			var c := chat(a)
			var e := d - 0.06 * int(a.ch[1]) - 0.12 * int(a.ch[0])
			BW.fireball(S, Vector3(c.x, 0.4, c.z + 0.2), e, 2.6, float(a.ch[1]) + 3.0 * float(a.ch[0]))
	var u := d - 0.42
	if u >= 0.0 and u < 3.6:
		var g := 0.5 * 6.6 * maxf(0.0, u) * u
		for f in 8:      # each floor falls until it lies on the heap, then the one above flattens it
			var low := g * (1.0 + 0.03 * f)
			var z0: float = C.zf(f) if f < 7 else C.TOP
			var h := 3.6 if f < 7 else 2.6
			var rest := 0.06 + 0.24 * f
			var a := maxf(rest, z0 - low)
			var b := maxf(rest + 0.10, z0 + h - low)
			if b - a < 0.12 and u > 3.0 - 0.1 * f:
				continue
			var up := RK.ss(1.0, 9.0, a) * RK.ss(0.2, 2.2, u) * (0.4 + 0.1 * f)
			var X := Transform3D(Basis(Vector3(0, 1, 0), 0.05 * up) * Basis(Vector3(1, 0, 0), -0.04 * up) * Basis.from_scale(Vector3(1.0, 1.0, (b - a) / h)), Z * a) * Transform3D(Basis.IDENTITY, -Z * z0)
			if f < 7:
				D.mesh("fst%d" % f, func(P1): C.storey(P1, T, f, "dark"), X)
			else:
				D.mesh("froof", func(P1): C.roof(P1, T, "dark"), X)
	# dust: pressed out at the foot first, then a slow bank that rolls over the street and climbs
	var pt := M.part(S, 6)
	for i in 420:
		var h1 := FX.hs(i, 1.0)
		var h2 := FX.hs(i, 2.0)
		var h3 := FX.hs(i, 3.0)
		var h4 := FX.hs(i, 4.0)
		var heap := i % 5 > 2      # over the heap, else pressed out along the ground
		var t0 := 0.02 + 0.32 * h3 if i < 110 else 0.4 + 3.4 * h3
		var e := d - t0
		if e < 0.0:
			continue
		var life := 9.0 + 15.0 * h4
		var k := 1.0 - exp(-0.75 * e)
		var o: Vector3
		var out: Vector3
		if heap and i >= 110:
			o = Vector3(lerpf(-16.0, 16.0, h1), lerpf(-12.5, 0.0, h4), 1.2)
			out = Vector3(o.x * 0.25, 1.0 + 3.0 * h4, 1.0 + 13.0 * h2 * h2)
		elif i % 5 == 0:
			o = Vector3(16.0 if h1 > 0.5 else -16.0, lerpf(-12.0, 0.0, h2), 0.6)
			out = Vector3(signf(o.x) * (4.0 + 9.0 * h4), 4.0 * (h2 - 0.3), 1.0 + 5.0 * h4 * h4)
		else:
			o = Vector3(lerpf(-16.5, 16.5, h1), 0.3, 0.5 + 1.2 * h2)
			out = Vector3(o.x * 0.35, 1.5 + 13.0 * h4, 0.5 + 6.0 * h2 * h2)
		var p := o + out * k + Vector3(0.45, 0.10, 0.16) * e
		var r := (1.4 + 3.4 * k) * (0.7 + 0.6 * h1)
		var al := 0.20 * RK.ss(0.0, 0.25, e) * (1.0 - RK.ss(0.20, 1.0, e / life))
		if al > 0.004:
			var c := 0.36 + 0.16 * h3 + 0.10 * h2
			FX.soft(pt, p, r, Color(c, c * 0.965, c * 0.91, al))
static func glows(t: float) -> Array:
	setup()
	var o := CV.pools(0, t) + CV.pools(1, t) + CV.pools(2, t)
	var g := t - RC.GO
	if g > 0.0 and g < 0.25:
		o.append([0.0, 2.0, 9.0, 1.6 * (1.0 - g / 0.25), [1.0, 0.75, 0.42]])
	g = t - RC.BOOM
	if g > 0.0 and g < 1.1:
		o.append([0.0, 3.0, 24.0, 1.8 * (1.0 - g / 1.1), [1.0, 0.66, 0.32]])
	return o
