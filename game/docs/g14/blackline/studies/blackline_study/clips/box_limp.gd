extends RefCounted
## Inside view, damaged robots come home on their own two legs: one with a dead arm and a torn shoulder, one with an arm gone, the last one covers them in. Each steps into its own dock as it is, the clamps close, and the wall mechanic flies over and mends the shoulder until the arm works again.
const N := preload("../../atlas_blackline_trailer/boxmend.gd")
const V := N.V
const W := N.W
const X := N.X
const P := N.P
const R := N.R
const B := N.B
const L := X.L
const C := X.C
const M = R.M
const LEN := 21.0
const A := 20                      # dead left arm
const G := 21                      # left arm gone
const D := 23                      # covers, comes last
const FLY := 7.2
const W0 := 13.0
const W1 := 17.4
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: damaged robots walk in, dock and get fixed", "len": LEN, "loop": false, "cw": 158, "ch": 84, "px": 0.5, "py": 0.76, "K": 11, "views": [135, 110]}
static func ground(t: float) -> Vector2:
	return Vector2(lerpf(lerpf(-11.6, -6.6, V.ss(1.2, 7.8, t)), -4.6, V.ss(8.6, 12.0, t)), 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static var acts: Array = []
static var m := {}
static func setup() -> void:
	if not acts.is_empty():
		return
	acts.append(W.board({"i": A, "a": -1.4, "v": 1.75, "pts": [Vector2(-18.6, 0.9), Vector2(-13.9, 0.70)]}))
	acts.append(W.board({"i": G, "a": -0.4, "v": 1.95, "pts": [Vector2(-19.6, 0.2), Vector2(-14.0, 0.62)]}))
	acts.append(W.board({"i": D, "a": 3.9, "v": 2.9, "hold": 1.0, "k": 0.0, "at": Vector3(-40.0, 7.0, 1.0), "pts": [Vector2(-15.4, -1.9), Vector2(-13.8, 0.5)]}))
	var b: Vector3 = N.bench(A)[0]
	var y: float = float(N.bench(A)[1]) - TAU
	m = N.out(1.0, FLY)
	m.p += [[FLY + 3.0, N.hover(X.MX, 0.47, N.HZ)], [FLY + 3.7, N.hover(X.MX - 0.8, 0.30, N.CZ)], [W0 - 2.2, N.hover(b.x + 1.1, 0.20, N.CZ + 0.10)], [W0 - 1.3, N.hover(b.x, 0.36, 1.55)], [W0 - 0.6, b], [W1 + 0.5, b], [W1 + 1.5, N.hover(b.x - 0.55, 0.10, 1.45)], [LEN + 1.0, N.hover(b.x - 0.60, 0.10, 1.42)]]
	m.yaw += [[FLY + 2.8, -PI / 2], [FLY + 3.8, -PI * 0.98], [W0 - 2.4, -PI * 1.02], [W0 - 1.0, y], [LEN + 1.0, y]]
	m.tuck += [[W0 - 2.2, 1.0], [W0 - 1.4, 0.5], [LEN + 1.0, 0.5]]
	m.tl += [[W0 - 0.3, func(_t: float) -> Vector3: return b + Vector3(0.46, 0.02, -0.02), 0.8], [W1 + 0.9, "fly", 0.6]]
	m.tr += [[W0 - 0.1, func(t: float) -> Vector3: return N.seam(A) + bead(t), 0.8], [W1 + 0.6, "fly", 0.6]]
static func bead(t: float) -> Vector3:
	return Vector3(-0.05 + 0.10 * absf(fposmod(clampf(t - W0, 0.0, W1 - W0) * 0.8, 2.0) - 1.0), 0.0, 0.012 * sin(t * 5.0))
static func dead_arm(p: Dictionary, t: float, amp: float) -> Dictionary:
	var h := P.hang(p, R.frames(p), -1.0, 0.02)
	h["p"] = (h.p as Vector3) + Vector3(0.05 * sin(t * 6.6) - 0.02, -0.02, 0.0) * amp
	h["curl"] = 0.25
	return h
## The robot as it is: limps, arm dead or gone; from W1 on the mended arm lifts, makes a fist and takes the rifle again.
static func pose(c: Dictionary, t: float) -> Dictionary:
	var p := W.home(c, t)
	var i: int = c.i
	if i == D:
		return p
	var on := 1.0 - V.ss(float(c["in"]) - 0.6, float(c["in"]) + 0.2, t)
	var ph := TAU * W.Q.phase(c, t)
	if on > 0.0:      # drops onto the bad leg
		var dip := pow(0.5 + 0.5 * sin(ph + (0.0 if i == A else PI)), 2.0) * on
		p["pel"] = (p.pel as Vector3) + Vector3(0, 0, -0.050 * dip)
		p["croll"] = float(p.croll) + (0.13 if i == A else -0.09) * dip
		p["cpitch"] = float(p.cpitch) - 0.10 * on
		p["hpitch"] = float(p.hpitch) + 0.04 * on
	if i == A:
		var h := dead_arm(p, t, on)
		if t > W1 + 0.8:
			var u := t - W1 - 0.8
			var up := {"p": (h.p as Vector3) + Vector3(0.36, -0.03, 0.40), "x": Vector3(0.70, -0.1, 0.70), "z": h.z, "curl": 0.1}
			var fist := up.duplicate()
			fist["curl"] = 1.0
			var rl: Dictionary = R.grip(p, p.lh, "l")
			p["lh"] = P.seq([[0.0, h], [0.55, up, 0.55], [0.75, fist, 0.12], [0.95, up, 0.12], [1.15, fist, 0.12], [1.85, rl, 0.55]], u)
		else:
			p["lh"] = h
		p["lit"] = 1.0 if t > W1 else 0.55 + 0.45 * float(V.FX.hs(int(t * 9.0), 2.0) > 0.35)
	else:
		p["hide"] = ["arml"]
	return p
static func hurt(S: Array, T: Dictionary, p: Dictionary, i: int, t: float) -> void:      # torn shoulder, loose cables, sparks, a thread of smoke
	var f := R.frames(p)
	var X0: Transform3D = p.root
	var s: Vector3 = f.shoulder_l
	var ch: Dictionary = f.chest
	var n := S.size()
	var fixed := V.ss(W0, W1, t) if i == A else 0.0
	var o := B.bd(ch, Vector3(0.15, -1.0, 0.1))
	if fixed < 0.95:
		var q := M.part(S, 5)
		var c := s + B.bd(ch, Vector3(0.02, -0.03 if i == G else -0.095, 0.01))
		for k in (6 if i == G else 4):      # torn cables
			var a := TAU * k / 6.0 + 0.4
			var r := B.bd(ch, Vector3(cos(a), 0, sin(a))) * 0.045
			var len_ := 0.10 + 0.10 * V.FX.hs(k, 3.0)
			var e := c + r + o * len_ * 0.6 + Vector3(0.012 * sin(t * 7.0 + k), 0, -len_ * 0.75)
			L.rod(q, T, c + r, c + r + o * len_ * 0.55, 0.011, C.rp(Color8(26, 27, 30)), 5)
			L.rod(q, T, c + r + o * len_ * 0.55, e, 0.009, C.rp([C.STEEL, Color8(120, 60, 36), C.DARK][k % 3]), 5)
	R._move(S, n, S.size(), X0)
	if t < W0 or i == G:
		n = S.size()
		var w := X0 * (s + B.bd(ch, Vector3(0, -0.10, 0)))
		var per := 1.15 if i == A else 1.6
		var t0 := (floorf(t / per) + 0.25 * V.FX.hs(floorf(t / per), float(i))) * per
		R.sparks(S, T, w, t - t0, 8, 1.6, Vector3(0, -0.6, 0.6), 0.45, int(t0 * 10.0) + i)
		for k in 9:
			var d := fposmod(t, 0.16) + 0.16 * k
			R.puff(M.part(S, 8), w + Vector3(0.05 * sin(k * 2.0 + t), 0.03 * sin(k * 3.0), 0.10 + 0.45 * d), 0.03 + 0.09 * d, Color(0.20, 0.20, 0.22, 0.24 * maxf(0.0, 1.0 - d / 1.45)))
static func shift(t: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-ground(t).x, 0, 0))
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var cl: Array = []
	cl.resize(24)
	cl.fill(1.0)
	var ch: Array = []
	ch.resize(24)
	ch.fill(4)
	for c: Dictionary in acts:
		cl[int(c.i)] = snappedf(R.ss(float(c.shut), float(c.shut) + 0.22, t), 0.05)
		ch[int(c.i)] = clampi(int(floor((t - float(c.shut) - 0.35) / 1.1)) + 1, 0, 4)
	var F: Array = V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], {"ramp": 1.0, "cut": {"near": -1.0}, "clamp": cl, "charge": ch, "nodock": true, "light": "off"})
	V.stuff(S, F[0], -1.0, 2, [])
	for i in range(12, 24):
		if not i in [A, G, D]:
			W.dock(S, i, F[0])
	var n := S.size()
	for c: Dictionary in acts:
		var p := pose(c, t)
		R.build(S, T, p)
		if int(c.i) != D:
			hurt(S, T, p, c.i, t)
	N.draw(S, T, N.state(m, t))
	N.weld(S, T, N.seam(A) + bead(t), t, W0, W1, Vector3(-0.2, -0.7, 0.2), 5)
	R._move(S, n, S.size(), shift(t))
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	setup()
	var n := S.size()
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for f: Dictionary in c.pl[k]:
				if (f.s as Vector3).x < W.XT - 0.2 and float(f.get("d", -9.0)) > 0.0 and t > float(f.d) and t < float(f.d) + 0.8:
					R.dust(S, Vector3((f.s as Vector3).x, (f.s as Vector3).y, 0.01), t - float(f.d), 0.12, Vector3(0, 0, 0.04), 0.5)
	R._move(S, n, S.size(), shift(t))
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	if q[0] == "0":
		print("NOTE docked ", acts.map(func(c): return "%d %.2f" % [c.i, c.shut]))
	W.report(acts, 0.0, 12.0, 0.02, [int(q[0]), int(q[1])])
	N.gap(m, range(12, 24), FLY, LEN, int(q[0]), int(q[1]))
