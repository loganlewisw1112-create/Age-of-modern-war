extends RefCounted
## Inside view, a new arm: the mechanic comes out of the wall, takes the spare arm off the rack under its pocket, flies it to a robot that lost its right arm, holds it to the shoulder and welds it on. The robot tries the arm and takes its rifle in both hands again.
const N := preload("../../atlas_blackline_trailer/boxmend.gd")
const X := N.X
const V := N.V
const R := N.R
const M = R.M
const P := N.P
const LEN := 26.0
const I := 17
const T_GRIP := 6.2
const T_FIT := 13.0                # the arm is in the socket
const T_REL := 15.4                # the gripper lets go, the torch goes on
const W0 := 13.5
const W1 := 16.6
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: mechanic fits a new arm", "len": LEN, "loop": false, "cw": 124, "ch": 62, "px": 0.5, "py": 0.93, "K": 14, "views": [135, 110]}
static func ground(t: float) -> Vector2:
	return Vector2(N.P.V.path([[0.0, 2.6], [8.0, 2.4], [11.4, -0.4], [19.2, -0.4], [22.4, 2.4], [26.0, 2.6]], t), 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
static var m := {}
static var hold := {}
static func hanging(w: float) -> Dictionary:      # the robot with its new arm: 0 = hangs, 1 = back on the rifle
	var p := N.W.docked(I)
	var r0 := P.hang(p, R.frames(p), 1.0, 0.03)
	var lift := {"p": (r0.p as Vector3) + Vector3(0.36, 0.03, 0.40), "x": Vector3(0.70, 0.1, 0.70), "z": r0.z, "curl": 0.1}
	var fist := lift.duplicate()
	fist["curl"] = 1.0
	p["rh"] = P.seq([[0.0, r0], [0.36, lift, 0.36], [0.46, fist, 0.09], [0.56, lift, 0.09], [0.66, fist, 0.09], [1.0, P.rr(p), 0.30]], w)
	return p
static func grip() -> Vector3:
	return N.shoulder(I, 1.0) + Vector3(0.0, -0.02, -0.17)
static func seam() -> Vector3:
	return N.shoulder(I, 1.0) + Vector3(0.0, -0.15, 0.05)
static func setup() -> void:
	if not m.is_empty():
		return
	var sh := N.shoulder(I, 1.0)
	var b := Vector3(sh.x + 0.40, 0.87, X.FL + 1.84)
	var by := PI / 2 + 1.0 - TAU
	var o := N.pocket(1.0) - Vector3(0, N.REACH, 0)
	hold = {"rack": Transform3D(Basis(Vector3(0, 1, 0), PI / 2), Vector3(X.MX + 0.20, X.IW - 0.15, X.FL + 0.15)), "fit": Transform3D(Basis.IDENTITY, grip())}
	var F := N.K.at(b, by)
	var L := Transform3D(F.basis.inverse(), Vector3.ZERO)
	L.origin = Vector3(0.46, -0.08, -0.10) - L.basis * Vector3(0, -0.05, 0)
	hold["carry"] = L
	var r := Vector3(X.MX + 0.62, 0.93, X.FL + 0.68)      # beside the rack
	m = N.out(1.0, 0.6)
	m.p += [[3.5, N.hover(X.MX, 0.40, N.HZ)], [4.6, N.hover(X.MX + 0.55, 0.42, 1.05)], [5.5, r], [6.7, r], [7.6, Vector3(r.x - 0.05, 0.60, X.FL + 1.05)], [8.5, N.hover(X.MX - 0.3, 0.20, 1.30)], [10.5, N.hover(b.x + 0.6, 0.18, 1.42)], [11.3, N.hover(b.x + 0.05, 0.50, 1.78)], [12.0, b], [17.0, b], [18.0, Vector3(b.x + 0.22, 0.36, X.FL + 1.62)], [19.8, Vector3(b.x + 0.22, 0.34, X.FL + 1.60)], [20.8, N.hover(b.x + 1.0, 0.22, N.CZ)], [22.1, N.hover(X.MX - 0.4, 0.26, N.CZ)], [23.0, N.hover(X.MX, 0.42, N.HZ)], [23.8, o], [24.6, o], [25.8, N.pocket(1.0)]]
	m.yaw += [[3.3, -PI / 2], [4.9, by], [7.4, by], [8.4, -PI * 1.02], [10.6, -PI * 1.02], [11.5, by], [19.7, by], [21.2, -PI * 2.0], [21.9, -PI * 2.05], [23.1, -PI * 2.5], [26.0, -PI * 2.5]]
	m.tuck += [[7.6, 1.0], [8.5, 0.0], [10.3, 0.0], [11.1, 1.0], [17.3, 1.0], [18.2, 0.4], [19.6, 0.4], [20.6, 0.0], [22.2, 0.0], [22.9, 1.0]]
	m.open += [[23.85, 1.0], [24.6, 0.0]]
	m.free += [[23.5, 1.0], [23.8, 0.0]]
	m.arm += [[22.4, 0.0], [23.4, N.REACH], [24.6, N.REACH], [25.8, 0.0]]
	m.tl += [[T_GRIP, (hold.rack as Transform3D) * Vector3(0, -0.05, 0), 0.8], [T_FIT + 0.5, (hold.fit as Transform3D) * Vector3(0, -0.05, 0), 0.4], [T_REL + 0.7, "fly", 0.6], [23.9, "up", 0.8]]
	m.tr += [[W0, func(t: float) -> Vector3: return seam() + bead(t), 0.8], [W1 + 0.6, "fly", 0.6], [23.9, "up", 0.8]]
static func bead(t: float) -> Vector3:
	var u := clampf((t - W0) / (W1 - W0), 0.0, 1.0)
	return Vector3(-0.05 + 0.10 * absf(fposmod(u * 3.0, 2.0) - 1.0), 0.0, 0.012 * sin(u * 20.0))
static func arm_at(F: Transform3D, t: float) -> Transform3D:      # frame of the grip point of the loose arm
	var c: Transform3D = F * (hold.carry as Transform3D)
	c.basis = Basis(Vector3(0, 1, 0), 0.10 * sin(t * 4.0) * exp(-0.6 * maxf(0.0, t - 7.4))) * c.basis
	var g: Transform3D = (hold.rack as Transform3D).interpolate_with(c, P.ss(T_GRIP + 0.35, 7.7, t))
	return g.interpolate_with(hold.fit, P.ss(11.9, T_FIT, t))
static func st(t: float) -> Dictionary:
	var o := N.state(m, t)
	if t > T_GRIP and t < T_FIT + 0.5:
		o.tl = (o.F as Transform3D).affine_inverse() * (arm_at(o.F, t) * Vector3(0, -0.05, 0))
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var F: Array = V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], {"cut": {"near": -1.0}, "nodock": true})
	V.put(S, V.store("pair2", func(A, B): V.E.pair(A, B, 2)), F[0])
	V.put(S, V.store("halves-1", func(A, B): V.E.gun_halves(A, B, 1.0)), F[0])
	for i in range(12, 24):
		if i != I:
			N.W.dock(S, i, F[0])
	var n := S.size()
	var o := st(t)
	var p := hanging(clampf((t - 17.2) / 2.6, 0.0, 1.0))
	if t < T_FIT:
		p["hide"] = ["armr"]
		R.build(S, T, p)
		var k := S.size()
		var a := hanging(0.0)
		a["hide"] = N.V.E.SP.ALL.filter(func(q): return q != "armr")
		R.build(S, T, a)
		R._move(S, k, S.size(), (hold.rack if t < T_GRIP else arm_at(o.F, t)) * Transform3D(Basis.IDENTITY, -grip()))
		if fposmod(t, 2.3) < 0.10 or fposmod(t, 3.7) < 0.08:      # the torn joint still spits
			R.sparks(S, T, seam() + Vector3(0, 0.08, -0.04), 0.06, 4, 0.8, Vector3(0, -0.6, 0.1), 0.3, int(t))
	else:
		R.build(S, T, p)
	N.draw(S, T, o)
	N.weld(S, T, seam() + bead(t), t, W0 + 0.1, W1, Vector3(0.2, -0.7, 0.2), 3)
	R._move(S, n, S.size(), F[0])
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	var own := hanging(0.0)
	own["hide"] = ["armr"]
	N.gap(m, [own, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22, 23], 0.6, 25.8, int(q[0]), int(q[1]), st)
