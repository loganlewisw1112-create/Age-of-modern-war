extends RefCounted
## The same hit seen from inside: the wall bangs, the armoured shutter of the ammunition locker bulges and glows but holds, the weak panel lets the blast out on the far side, and every nozzle along the ceiling drops white cloud over the docked robots. The fire is out; all of them are still there.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const HT = preload("box_hit.gd")
const FX = preload("../ship_fx.gd")
const X = V.X
const A = V.A
const C = V.C
const L = X.L
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 9.6
const H := HT.H
const B := HT.B
const NOZ := HT.NOZ
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: the same hit from inside", "len": LEN, "loop": false, "cw": 236, "ch": 112, "px": 0.5, "py": 0.76, "K": 9, "views": [315, 340]}
static func ground(t: float) -> Vector2:
	return HT.ground(t) + Vector2(HT.hull(t).basis.x.x, 0.0) * 0.0 + Vector2((V.van(HT.tab(), t).x - HT.ground(t).x) + 1.7, V.van(HT.tab(), t).y - HT.ground(t).y)
static func hull(t: float) -> Transform3D:
	return V.hulls(HT.tab(), t, ground(t), HT.springs(t))[0]
static func squad(_t: float) -> Array:
	return []
static func heat(t: float) -> float:
	var k := 0.0
	for c: float in [B] + HT.COOK:
		if t >= c:
			k = maxf(k, exp(-3.0 * (t - c)) * (1.0 if c == B else 0.6))
	return maxf(k, 0.55 * V.ss(B, B + 0.2, t) * (1.0 - V.ss(NOZ + 0.5, NOZ + 2.0, t)))
static func props(S: Array, _T: Dictionary, t: float) -> void:
	V.road(S, V.bend(0.0, -1.9, 200.0, 10.0, 0.0), ground(t), 0.0, 3.9, 40.0)
	var dark := t > B and t < B + 0.75 and FX.hs(floorf(t * 16.0), 5.0) > 0.45
	var F: Array = V.rig(S, HT.tab(), t, ground(t), HT.springs(t), {"cut": {"near": 1.0}, "nodock": true, "light": "off" if dark else "white"}, V.steer(HT.curve(t)))
	V.stuff(S, F[0], 1.0, 3, [-1.0, 1.0])
	var jolt := 0.0
	for c: float in [H, B] + HT.COOK:
		var d := t - c
		if d > 0.0 and d < 0.6:
			jolt += (1.0 if c == B else 0.3) * exp(-7.0 * d) * sin(d * 46.0)
	for i in 12:      # they hang in their clamps and shake
		if absf(jolt) < 0.02:
			W.dock(S, i, F[0])
		else:
			var p := W.docked(i)
			var w := jolt * (0.7 + 0.6 * FX.hs(i, 3.0))
			p["croll"] = float(p.get("croll", 0.0)) + 0.035 * w
			p["hroll"] = float(p.get("hroll", 0.0)) - 0.10 * w
			p["hyaw"] = float(p.get("hyaw", 0.0)) + 0.06 * w
			var n := S.size()
			R.build(S, M.pose(Vector2.ZERO, 0.0), p)
			R._move(S, n, S.size(), F[0])
	var n := S.size()
	shutter(S, t)
	R._move(S, n, S.size(), F[0])
static func shutter(S: Array, t: float) -> void:      # dents, glowing slits, soot over the shut slats
	if t < H:
		return
	var T := M.pose(Vector2.ZERO, 0.0)
	var p := M.part(S, 3)
	var n := Vector3(0, 1, 0)
	var y := -X.IW + 0.376
	var k := heat(t)
	var u := V.ss(B, B + 0.06, t)
	for i in 5:      # buckled outward in the middle
		var r := (0.42 - 0.075 * i)
		var pts: Array = []
		for j in 14:
			var a := TAU * j / 14.0
			var h := 0.85 + 0.3 * FX.hs(j, 6.0)
			pts.append(Vector3(7.58 + cos(a) * r * h, y + 0.022 * i * u, X.FL + 1.12 + sin(a) * r * 1.7 * h))
		M.dpoly(p, T, pts, Color(0.05 + 0.03 * i, 0.05 + 0.03 * i, 0.055 + 0.03 * i, 0.42 * u), n)
	for i in 21:
		var z := X.FL + 0.14 + i * 0.094
		var h := FX.hs(i, floorf(t * 18.0))
		var w := 0.20 + 0.27 * sin(PI * i / 20.0)
		if k > 0.03:
			M.dline(p, T, Vector3(7.58 - w, y + 0.03, z), Vector3(7.58 + w, y + 0.03, z), Color(1.0, 0.42 + 0.35 * k * h, 0.10 + 0.3 * k * k, minf(1.0, k * (0.7 + 0.6 * h))), n)
	for i in 3:
		var soot: Array = []
		for j in 12:
			var a := TAU * j / 12.0
			var h := FX.hs(j, 11.0 + i)
			soot.append(Vector3(clampf(7.58 + cos(a) * (0.36 + 0.14 * h), 7.07, 8.09), y + 0.034, X.FL + 1.75 + 0.12 * i + sin(a) * (0.34 + 0.2 * h)))
		M.dpoly(p, T, soot, Color(0.03, 0.03, 0.03, 0.20 * V.ss(B, B + 1.2, t)), n)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, HT.tab(), ground, t, 0.22)
	var X0 := hull(t)
	var pt := M.part(S, 8)
	var d := t - H
	if d >= 0.0:
		R.sparks(S, T, X0 * Vector3(7.6, -1.36, 2.9), d, 14, 4.0, Vector3(0, 1.0, 0.4), 0.45, 5)
	for i in HT.COOK.size() + 1:
		var c: float = B if i == 0 else HT.COOK[i - 1]
		var e := t - c
		if e < 0.0 or e > 0.6:
			continue
		R.sparks(S, T, X0 * Vector3(7.35 + 0.45 * FX.hs(i, 2.0), -1.34, 2.2 + 1.4 * FX.hs(i, 3.0)), e, 18 if i == 0 else 9, 5.0 if i == 0 else 3.4, Vector3(-0.3, 1.0, 0.5), 0.55, i + 9)
		var k := maxf(0.0, 1.0 - e / 0.30)
		if k > 0.0:      # flames squeeze out round the edges of the shutter and lick up to the ceiling
			for q: Array in [[7.10, 2.6, -0.6], [8.05, 2.9, 0.3], [7.40, 3.72, -0.2], [7.80, 3.72, 0.2]]:
				var o := X0 * Vector3(q[0], -1.38, q[1])
				var v := X0.basis * Vector3(q[2], 0.55, 0.75) * (0.75 if i == 0 else 0.42) * (0.4 + 0.6 * k)
				for f: Array in [[0.17, 1.0, Color(1.0, 0.36, 0.08, 0.26)], [0.09, 0.7, Color(1.0, 0.80, 0.40, 0.38)]]:
					var col: Color = f[2]
					col.a *= k
					FX.tubes(pt, [o, o + v * 0.5 * float(f[1]), o + v * float(f[1])], [float(f[0]) * 0.8, float(f[0]), 0.02], [col, col, Color(col.r, col.g * 0.7, col.b, 0.0)])
			for g in 4:
				R.puff(pt, X0 * Vector3(7.5, -1.2, 2.8), 0.35 + 0.2 * g, Color(1.0, 0.55, 0.20, 0.07 * k))
	smoke(S, t)
	nozzles(S, t)
static func smoke(S: Array, t: float) -> void:      # a little dark smoke that got past the shutter, runs back under the ceiling
	for k in 30:
		var b := B + 0.05 + 0.05 * k
		var d := t - b
		if d < 0.0 or d > 3.2:
			continue
		var h := FX.hs(k, 4.0)
		var c := hull(t) * Vector3(7.5 - (0.5 + 1.5 * h) * d, -1.25 + 0.7 * FX.hs(k, 7.0) * minf(1.0, d), minf(3.6 + 0.9 * d, 4.02 - 0.16 * h))
		FX.soft(M.part(S, 8), c, 0.14 + 0.16 * minf(d, 1.6), Color(0.14, 0.14, 0.15, 0.26 * minf(1.0, d * 4.0) * (1.0 - d / 3.2)))
static func nozzles(S: Array, t: float) -> void:
	var X0 := hull(t)
	var pt := M.part(S, 8)
	for i in 14:
		var x := 6.30 if i == 13 else (3.85 if i == 12 else 2.95 - X.PITCH * i)
		var t0 := NOZ + (6.3 - x) * 0.035      # the pressure runs along the pipe
		var o := Vector3(x, -X.IW + 0.17, 4.09)
		var on := V.ss(t0, t0 + 0.08, t) * (1.0 - V.ss(t0 + 1.55, t0 + 2.05, t))
		if on > 0.0:      # hard cone under each nozzle
			for j in 5:
				var a := (j - 2) * 0.24 + 0.05 * sin(t * 31.0 + j + i)
				var v := Vector3(sin(a), 0.42 + 0.10 * cos(j * 2.0), -1.0) * (0.95 + 0.15 * FX.hs(j, floorf(t * 25.0)))
				FX.tubes(pt, [X0 * o, X0 * (o + v * 0.45), X0 * (o + v)], [0.02, 0.09, 0.20], [Color(0.96, 0.98, 1.0, 0.50 * on), Color(0.94, 0.96, 0.98, 0.26 * on), Color(0.92, 0.94, 0.96, 0.0)], 6)
		for k in 17:      # it falls, spreads over the floor and thins out
			var b := t0 + 0.12 * k
			var d := t - b
			if d < 0.0 or d > 3.6:
				continue
			var h := FX.hs(k, i * 1.0)
			var h2 := FX.hs(k, i + 40.0)
			var fall := 1.0 - exp(-1.5 * d)
			var c := X0 * Vector3(x + 0.9 * (h - 0.5) * (0.3 + 0.9 * fall) - 0.10 * d, -X.IW + 0.3 + (0.35 + 1.75 * h2) * fall, maxf(X.FL + 0.16 + 0.35 * h, 4.0 - 2.45 * fall * (0.75 + 0.5 * h)))
			FX.soft(pt, c, 0.16 + 0.32 * fall, Color(0.90, 0.92, 0.94, 0.27 * minf(1.0, d * 5.0) * pow(1.0 - d / 3.6, 1.2)))
	for k in 40:      # and spills over the open edge
		var b := NOZ + 0.5 + 0.075 * k
		var d := t - b
		if d < 0.0 or d > 1.7:
			continue
		var h := FX.hs(k, 77.0)
		var c := X0 * Vector3(6.5 - 14.0 * h - 0.5 * d, 1.55 + 0.5 * d, X.FL + 0.22 - 0.55 * d * d)
		FX.soft(pt, c, 0.20 + 0.22 * d, Color(0.90, 0.92, 0.94, 0.20 * minf(1.0, d * 4.0) * (1.0 - d / 1.7)))
