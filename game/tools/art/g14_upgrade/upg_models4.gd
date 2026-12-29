## Art upgrade batch 3 (2026-12-11): Transport Gunship, Conductor, Vanta Gunship (game models, baseline palette, added
## cockpit and marking detail), IFV and APC (new full-scale models).
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")
const A8 = preload("upg_air8.gd")

const UP := Vector3(0, 0, 1)
const HELM := Color8(30, 36, 40)
const VISOR := Color8(150, 120, 60)


static func _helm(pt: Dictionary, T: Dictionary, c: Vector3, r := 0.17) -> void:
	var hp: Array = []
	for j in 8:
		hp.append(c + Vector3(cos(TAU * j / 8.0) * r, sin(TAU * j / 8.0) * r * 0.9, 0))
	M.dpoly(pt, T, hp, HELM, UP)
	M.dpx(pt, T, c + Vector3(r * 0.5, 0.03, 0.01), VISOR, UP)


static func _glare(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var p := Vector3(a.x, s * a.y, a.z)
		var q := Vector3(b.x, s * b.y, b.z)
		M.dline(pt, T, p, p.lerp(q, 0.55), U.GL_GLARE, Vector3(0, s, 0.6))
		M.dline(pt, T, p.lerp(q, 0.7), q, U.GL_SKY, Vector3(0, s, 0.6))
		M.dline(pt, T, p + Vector3(-0.1, 0, -0.14), q + Vector3(0.1, 0, -0.14), U.GL_DEEP, Vector3(0, s, 0.2))


static func _circ(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 12) -> void:
	for i in n:
		M.dline(pt, T, c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r, c + Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0) * r, col, UP)


# ====================================================================== the three gunships
static func transport_gunship(S: Array, T: Dictionary, a := {}) -> void:
	var o := {"hk": 2.0, "rot": 0.3}
	o.merge(a, true)
	o["hk"] = 2.0
	A8.transport_gunship(S, T, o)
	if bool(a.get("spin_only", false)):
		return
	var Tb: Dictionary = A8._bt(T, o, float(A8.ALT.tg), Vector3(0, 0, 1.3))
	var pt := M.part(S, 2.5)
	_glare(pt, Tb, Vector3(3.8, 0.28, 1.4), Vector3(3.15, 0.4, 1.62))
	_glare(pt, Tb, Vector3(2.75, 0.4, 1.98), Vector3(2.05, 0.46, 2.1))
	_helm(pt, Tb, Vector3(3.4, 0, 1.73))
	_helm(pt, Tb, Vector3(2.3, 0, 2.28))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		for i in 3:   # unit number, formation strip and hazard band on the tail boom
			M.dline(pt, Tb, Vector3(-3.4 - i * 0.16, s * 0.19, 1.74), Vector3(-3.4 - i * 0.16, s * 0.19, 1.94), U.STENCIL, nl)
		M.dline(pt, Tb, Vector3(-4.2, s * 0.19, 1.98), Vector3(-4.75, s * 0.19, 2.02), U.FORM, nl)
		M.dline(pt, Tb, Vector3(-5.5, s * 0.19, 1.82), Vector3(-5.5, s * 0.19, 2.12), U.HAZ, nl)
		M.dline(pt, Tb, Vector3(-5.6, s * 0.19, 1.82), Vector3(-5.6, s * 0.19, 2.12), U.HAZ, nl)
		M.dline(pt, Tb, Vector3(3.0, s * 0.72, 1.05), Vector3(2.5, s * 0.8, 1.05), U.HAZ, nl)   # rescue arrow by the cockpit


static func conductor(S: Array, T: Dictionary, a := {}) -> void:
	var o := {"hk": 2.0, "rot": 0.3}
	o.merge(a, true)
	o["hk"] = 2.0
	A8.conductor(S, T, o)
	if bool(a.get("spin_only", false)):
		return
	var Tb: Dictionary = A8._bt(T, o, float(A8.ALT.cd), Vector3(0, 0, 1.3))
	var pt := M.part(S, 2.5)
	_glare(pt, Tb, Vector3(2.55, 0.26, 1.6), Vector3(1.5, 0.38, 1.84))
	_glare(pt, Tb, Vector3(0.9, 0.4, 2.14), Vector3(0.0, 0.42, 2.2))
	_helm(pt, Tb, Vector3(1.85, 0, 2.03), 0.15)
	_helm(pt, Tb, Vector3(0.4, 0, 2.44), 0.15)


static func vanta(S: Array, T: Dictionary, a := {}) -> void:
	var o := {"hk": 2.0, "rot": 0.3}
	o.merge(a, true)
	o["hk"] = 2.0
	A8.vanta_b(S, T, o)
	if bool(a.get("spin_only", false)):
		return
	var Tb: Dictionary = A8._bt(T, o, float(A8.ALT.vb), Vector3(0, 0, 1.6))
	var pt := M.part(S, 2.5)
	_glare(pt, Tb, Vector3(5.6, 0.28, 2.02), Vector3(4.2, 0.5, 2.26))
	_glare(pt, Tb, Vector3(3.8, 0.52, 2.32), Vector3(2.6, 0.5, 2.38))
	for fx: float in [5.05, 3.9, 2.9]:
		M.dline(pt, Tb, Vector3(fx, -0.52, 2.2 + (5.05 - fx) * 0.05), Vector3(fx, 0.52, 2.2 + (5.05 - fx) * 0.05), U.FRAME, UP)
	_helm(pt, Tb, Vector3(4.5, 0, 2.42))
	_helm(pt, Tb, Vector3(3.4, 0, 2.52))
	# sliding cabin door on each side (owner 2026-12-11): door skin over both hull facets, window, rail, handle, step
	for s: float in [-1.0, 1.0]:
		var dp := func(fx: float, t: float) -> Vector3:
			var k := clampf((3.5 - fx) / 4.5, 0.0, 1.0)
			var w := lerpf(1.1, 1.15, k) + 0.03
			var zc := lerpf(1.5, 1.6, k)
			var h := lerpf(0.85, 0.9, k)
			var ch := Vector3(fx, s * w, zc + 0.15 * h)
			if t >= 0.0:
				return ch.lerp(Vector3(fx, s * (0.55 * w + 0.02), zc + h + 0.02), t)
			return ch.lerp(Vector3(fx, s * (0.62 * w + 0.02), zc - h - 0.02), -t)
		var nu := Vector3(0, s, 0.6)
		var nd := Vector3(0, s, -0.3)
		var x0 := 3.0
		var x1 := 1.05
		M.dpoly(pt, Tb, [dp.call(x0, 0.86), dp.call(x1, 0.86), dp.call(x1, 0.0), dp.call(x0, 0.0)], U.PLATE, nu)
		M.dpoly(pt, Tb, [dp.call(x0, 0.0), dp.call(x1, 0.0), dp.call(x1, -0.8), dp.call(x0, -0.8)], U.PLATE.darkened(0.12), nd)
		for e: Array in [[x0, 0.86, x1, 0.86, nu], [x0, -0.8, x1, -0.8, nd], [x0, 0.86, x0, 0.0, nu], [x0, 0.0, x0, -0.8, nd], [x1, 0.86, x1, 0.0, nu], [x1, 0.0, x1, -0.8, nd]]:
			M.dline(pt, Tb, dp.call(e[0], e[1]), dp.call(e[2], e[3]), U.FRAME, e[4])
		M.dline(pt, Tb, dp.call(x0, 0.0), dp.call(x1, 0.0), U.SEAM, nu)
		var wq := [dp.call(2.75, 0.74), dp.call(1.7, 0.74), dp.call(1.7, 0.2), dp.call(2.75, 0.2)]
		M.dpoly(pt, Tb, wq, U.GL_DEEP, nu)
		M.dline(pt, Tb, wq[0], wq[1], U.FRAME, nu)
		M.dline(pt, Tb, wq[1], wq[2], U.FRAME, nu)
		M.dline(pt, Tb, wq[2], wq[3], U.FRAME, nu)
		M.dline(pt, Tb, wq[3], wq[0], U.FRAME, nu)
		M.dline(pt, Tb, dp.call(2.6, 0.62), dp.call(2.2, 0.62), U.GL_GLARE, nu)
		M.dline(pt, Tb, dp.call(2.1, 0.34), dp.call(1.85, 0.34), U.GL_SKY, nu)
		M.dline(pt, Tb, dp.call(3.1, 0.95), dp.call(-0.95, 0.95), U.STEEL_D, nu)     # upper rail, running aft for the door's travel
		M.dline(pt, Tb, dp.call(3.1, -0.88), dp.call(-0.6, -0.88), U.STEEL_D, nd)    # lower rail
		U._rivets(pt, Tb, dp.call(0.9, 0.9), dp.call(-0.9, 0.9), 7, nu)
		M.dline(pt, Tb, dp.call(1.25, -0.2), dp.call(1.25, -0.42), U.STEEL, nd)     # handle
		M.dline(pt, Tb, dp.call(1.4, 0.1), dp.call(1.6, 0.1), U.HAZ, nu)            # rescue marking
		M.dline(pt, Tb, dp.call(2.9, -0.7), dp.call(1.15, -0.7), U.HAZ, nd)         # sill hazard line
		L.bx(pt, Tb, 1.2, 2.85, minf(s * 0.74, s * 0.95), maxf(s * 0.74, s * 0.95), 0.6, 0.66, L.rp(U.STEEL_D))   # boarding step


# ====================================================================== shared ground helpers
## Tracked running gear: road wheels with tyres, hubs and lugs, drive sprocket (front or rear), idler, link ticks, mud.
static func _run(S: Array, T: Dictionary, f0: float, f1: float, yc: float, w: float, h: float, nw: int, wr: float, sprocket_front: bool) -> void:
	for s: float in [-1.0, 1.0]:
		L.track(S, T, f0, f1, s * yc, w, h)
		var pt := M.part(S, 0.1)
		var yi := s * (yc + w * 0.36)
		var yo := s * (yc + w * 0.52)
		var st: Array = L.rp(U.STEEL_D)
		var a0 := f0 + h * 0.75 + wr
		var a1 := f1 - h * 0.75 - wr
		for i in nw:
			var fx := lerpf(a0, a1, float(i) / (nw - 1))
			L.cylr(pt, T, fx, wr + 0.02, yi, yo, wr, L.rp(U.RUBBER), 12, {"edge": false})
			L.cylr(pt, T, fx, wr + 0.02, yo, yo + s * 0.03, wr * 0.68, st, 10, {"edge": false})
			L.cylr(pt, T, fx, wr + 0.02, yo + s * 0.03, yo + s * 0.07, wr * 0.26, L.rp(U.STEEL), 6, {"edge": false})
			for k in 6:
				var an := TAU * k / 6.0 + P.wa(wr)
				M.dpx(pt, T, Vector3(fx + cos(an) * wr * 0.47, yo + s * 0.05, wr + 0.02 + sin(an) * wr * 0.47), U.HOLE, Vector3(0, s, 0))
		var fs := (f1 - h * 0.5) if sprocket_front else (f0 + h * 0.5)
		var fi := (f0 + h * 0.55) if sprocket_front else (f1 - h * 0.55)
		L.cylr(pt, T, fs, h * 0.62, yi, yo, h * 0.36, st, 12, {"edge": false})
		for k in 10:
			var an := TAU * k / 10.0 + P.wa(h * 0.36)
			M.dpx(pt, T, Vector3(fs + cos(an) * h * 0.36, yo + s * 0.02, h * 0.62 + sin(an) * h * 0.36), U.STEEL, Vector3(0, s, 0))
		L.cylr(pt, T, fs, h * 0.62, yo, yo + s * 0.04, h * 0.14, L.rp(U.DARK), 8, {"edge": false})
		L.cylr(pt, T, fi, h * 0.6, yi, yo, h * 0.3, st, 12, {"edge": false})
		L.cylr(pt, T, fi, h * 0.6, yo, yo + s * 0.04, h * 0.1, L.rp(U.STEEL), 6, {"edge": false})
		var n := int((f1 - f0 - h) / 0.19)
		for i in n:
			var fx := f0 + h * 0.5 + i * 0.19 + P.lk(0.19)
			M.dline(pt, T, Vector3(fx, yo, 0.0), Vector3(fx, yo, 0.09), Color8(88, 86, 78), Vector3(0, s, 0))
		for i in 4:
			var t := (i + 0.5) / 4.0
			for e: Array in [[f1 - h * 0.7, f1, 0.7], [f0 + h * 0.7, f0, -0.7]]:
				t = fposmod(i + 0.5 + float(e[2]) / 0.7 * P.dist() / 0.19, 4.0) / 4.0
				var fx := lerpf(e[0], e[1], t)
				M.dline(pt, T, Vector3(fx, s * (yc - w * 0.45), lerpf(h, h * 0.3, t) + 0.02), Vector3(fx, s * (yc + w * 0.45), lerpf(h, h * 0.3, t) + 0.02),
					Color8(92, 90, 82), Vector3(e[2], 0, 0.7))
		for i in 8:
			M.dpx(pt, T, Vector3(lerpf(a0, a1, i / 7.0), yo + s * 0.08, 0.12 + 0.1 * (i % 3)), U.DIRT, Vector3(0, s, 0))


static func _glacis(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z0: float, z1: float, zb0: float, zb1: float, rp: Array) -> void:
	var g0 := PackedVector2Array([Vector2(-hw, z0), Vector2(hw, z0), Vector2(hw, z1), Vector2(-hw, z1)])
	var g1 := PackedVector2Array([Vector2(-hw, zb0), Vector2(hw, zb0), Vector2(hw, zb1), Vector2(-hw, zb1)])
	M.loft(pt, T, [[f0, g0], [f1, g1]], rp)


static func _periscope(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float) -> void:
	var u := Vector3(cos(yaw), sin(yaw), 0)
	var v := Vector3(-sin(yaw), cos(yaw), 0)
	L.bx(pt, T, c.x - 0.1, c.x + 0.1, c.y - 0.1, c.y + 0.1, c.z, c.z + 0.13, L.rp(U.HULL_D))
	M.dline(pt, T, c + u * 0.11 - v * 0.07 + Vector3(0, 0, 0.08), c + u * 0.11 + v * 0.07 + Vector3(0, 0, 0.08), U.GL_SKY, u)


static func _headlight(pt: Dictionary, T: Dictionary, c: Vector3) -> void:
	L.bx(pt, T, c.x - 0.08, c.x + 0.08, c.y - 0.14, c.y + 0.14, c.z, c.z + 0.22, L.rp(U.DARK))
	M.dpx(pt, T, c + Vector3(0.09, -0.04, 0.12), U.HOT, Vector3(1, 0, 0))
	M.dpx(pt, T, c + Vector3(0.09, 0.05, 0.12), U.GL_GLARE, Vector3(1, 0, 0))
	M.dline(pt, T, c + Vector3(0.1, -0.16, 0.26), c + Vector3(0.1, 0.16, 0.26), U.STEEL, Vector3(1, 0, 0))


static func _whip(pt: Dictionary, T: Dictionary, b: Vector3, h: float) -> void:
	L.cylz(pt, T, b.x, b.y, b.z, b.z + 0.12, 0.05, L.rp(U.DARK), 6)
	M.dline(pt, T, b + Vector3(0, 0, 0.12), b + Vector3(-0.12, 0, h), U.DARK)
	M.dpx(pt, T, b + Vector3(-0.12, 0, h), U.HAZ)


# ====================================================================== IFV
## Tracked infantry fighting vehicle after the M2A3 Bradley: front drive sprocket, six road wheels, two-man turret with
## a 25 mm chain gun, twin-tube missile launcher on the turret's left, commander's independent sight, rear ramp.
const IZ := 1.92     # hull roof


static func ifv(S: Array, T: Dictionary, a := {}) -> void:
	if P.only():
		_ifv_turret(S, M.sub(T, Vector3(-0.1, 0.15, 0)))
		return
	_run(S, T, -3.25, 3.15, 1.3, 0.5, 0.86, 6, 0.3, true)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var pl: Array = L.rp(U.PLATE)
	L.bx(pt, T, -3.2, 3.0, -1.05, 1.05, 0.38, 0.9, dk)
	L.bx(pt, T, -3.3, 1.5, -1.6, 1.6, 0.86, IZ, sk)
	_glacis(pt, T, 1.5, 3.3, 1.6, 0.86, IZ, 0.62, 0.9, sk)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		# bolted armour skirts in five plates, team stripe along their top edge
		L.bx(pt, T, -3.1, 2.9, minf(s * 1.6, s * 1.69), maxf(s * 1.6, s * 1.69), 0.66, 1.3, pl)
		for i in 4:
			var fx := -3.1 + (i + 1) * 1.2
			M.dline(pt, T, Vector3(fx, s * 1.71, 0.66), Vector3(fx, s * 1.71, 1.3), U.HOLE, nl)
		for i in 5:
			for z: float in [0.74, 1.22]:
				U._rivets(pt, T, Vector3(-3.0 + i * 1.2, s * 1.71, z), Vector3(-2.0 + i * 1.2, s * 1.71, z), 4, nl)
		M.dpoly(pt, T, [Vector3(-3.0, s * 1.71, 1.0), Vector3(2.8, s * 1.71, 1.0), Vector3(2.8, s * 1.71, 1.16), Vector3(-3.0, s * 1.71, 1.16)], U.TEAMG, nl, true)
		# upper side armour tiles, stencil, firing-port periscopes along the rear roof edge
		for i in 5:
			var f0 := -3.2 + i * 0.94
			U._rect(pt, T, [Vector3(f0 + 0.06, s * 1.62, 1.84), Vector3(f0 + 0.88, s * 1.62, 1.84), Vector3(f0 + 0.88, s * 1.62, 1.38), Vector3(f0 + 0.06, s * 1.62, 1.38)], U.SEAM, nl)
			for cx: float in [0.14, 0.8]:
				for cz: float in [1.44, 1.78]:
					M.dpx(pt, T, Vector3(f0 + cx, s * 1.62, cz), U.RIVET, nl)
		for i in 3:
			M.dline(pt, T, Vector3(0.3 - i * 0.14, s * 1.62, 1.5), Vector3(0.3 - i * 0.14, s * 1.62, 1.72), U.STENCIL, nl)
		for i in 2:
			_periscope(pt, T, Vector3(-1.9 - i * 0.7, s * 1.3, IZ), s * PI * 0.5)
		# glacis side: headlight cluster with guard, tow shackle, mud
		_headlight(pt, T, Vector3(2.85, s * 1.25, 1.02))
		M.dline(pt, T, Vector3(3.32, s * 0.9, 0.7), Vector3(3.32, s * 0.9, 0.84), U.STEEL, Vector3(1, 0, 0))
		# rear: stowage box, tail light, tow hook
		L.bx(pt, T, -3.62, -3.3, minf(s * 0.95, s * 1.55), maxf(s * 0.95, s * 1.55), 1.1, 1.75, dk)
		M.dline(pt, T, Vector3(-3.63, s * 1.0, 1.45), Vector3(-3.63, s * 1.5, 1.45), U.SEAM, Vector3(-1, 0, 0))
		M.dpx(pt, T, Vector3(-3.63, s * 1.25, 1.52), U.STEEL, Vector3(-1, 0, 0))
		M.dpx(pt, T, Vector3(-3.31, s * 1.45, 0.98), U.RED, Vector3(-1, 0, 0))
		M.dpx(pt, T, Vector3(-3.31, s * 1.3, 0.98), U.HAZ, Vector3(-1, 0, 0))
	# rear ramp with its door, handle and hinge
	U._rect(pt, T, [Vector3(-3.31, -0.85, 1.8), Vector3(-3.31, 0.85, 1.8), Vector3(-3.31, 0.85, 0.5), Vector3(-3.31, -0.85, 0.5)], U.DARK, Vector3(-1, 0, 0))
	U._rect(pt, T, [Vector3(-3.32, -0.6, 1.65), Vector3(-3.32, 0.05, 1.65), Vector3(-3.32, 0.05, 0.7), Vector3(-3.32, -0.6, 0.7)], U.SEAM, Vector3(-1, 0, 0))
	M.dline(pt, T, Vector3(-3.33, -0.05, 1.1), Vector3(-3.33, -0.05, 1.3), U.STEEL, Vector3(-1, 0, 0))
	U._rivets(pt, T, Vector3(-3.32, -0.8, 0.56), Vector3(-3.32, 0.8, 0.56), 8, Vector3(-1, 0, 0))
	# glacis: trim vane, engine access panel and louvres (right), driver hatch with periscopes (left)
	var gl := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, lerpf(IZ, 0.9, (fx - 1.5) / 1.8) + 0.03)
	var gn := Vector3(0.5, 0, 0.87)
	U._rect(pt, T, [gl.call(2.1, -1.45), gl.call(3.15, -1.45), gl.call(3.15, 1.45), gl.call(2.1, 1.45)], U.SEAM, gn)
	U._rivets(pt, T, gl.call(2.16, -1.4), gl.call(2.16, 1.4), 14, gn)
	U._rect(pt, T, [gl.call(1.55, 0.15), gl.call(2.05, 0.15), gl.call(2.05, 1.4), gl.call(1.55, 1.4)], U.DARK, gn)
	for i in 5:
		M.dline(pt, T, gl.call(1.62 + i * 0.09, 0.25), gl.call(1.62 + i * 0.09, 1.3), U.HOLE, gn)
	_circ(pt, T, Vector3(1.05, -0.85, IZ + 0.02), 0.36, U.DARK)
	M.dline(pt, T, Vector3(0.75, -0.85, IZ + 0.02), Vector3(0.9, -0.85, IZ + 0.02), U.STEEL, UP)
	for k in 3:
		_periscope(pt, T, Vector3(1.38, -0.85 + (k - 1) * 0.3, IZ), 0.0)
	# hull roof: cargo hatch, panel seams, exhaust grille with staining, antenna mounts
	U._rect(pt, T, [Vector3(-1.5, -0.75, IZ + 0.02), Vector3(-3.0, -0.75, IZ + 0.02), Vector3(-3.0, 0.75, IZ + 0.02), Vector3(-1.5, 0.75, IZ + 0.02)], U.DARK, UP)
	M.dline(pt, T, Vector3(-1.5, 0.0, IZ + 0.02), Vector3(-3.0, 0.0, IZ + 0.02), U.SEAM, UP)
	U._rivets(pt, T, Vector3(-1.58, -0.7, IZ + 0.02), Vector3(-1.58, 0.7, IZ + 0.02), 8, UP)
	M.dline(pt, T, Vector3(-2.2, -0.9, IZ + 0.02), Vector3(-2.2, -0.76, IZ + 0.02), U.STEEL, UP)
	for i in 6:
		M.dline(pt, T, Vector3(1.3 - i * 0.1, 1.0, IZ + 0.02), Vector3(1.3 - i * 0.1, 1.5, IZ + 0.02), U.HOLE, UP)
	M.dline(pt, T, Vector3(0.7, 1.3, IZ + 0.02), Vector3(0.1, 1.45, IZ + 0.02), U.STAIN, UP)
	M.dline(pt, T, Vector3(1.48, -1.55, IZ + 0.02), Vector3(1.48, 1.55, IZ + 0.02), U.SEAM, UP)
	_whip(pt, T, Vector3(-3.0, 1.4, IZ), 1.1)
	if not P.bare():
		_ifv_turret(S, M.sub(T, Vector3(-0.1, 0.15, 0), float(a.get("scan", 0.0))))


static func _ifv_turret(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 2)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var pl: Array = L.rp(U.PLATE)
	var z0 := IZ
	var z1 := IZ + 0.62
	L.cylz(pt, T, 0.0, 0.0, z0, z0 + 0.08, 1.02, dk, 16)
	L.bx(pt, T, -1.0, 1.0, -0.95, 0.95, z0 + 0.06, z1, sk, Vector3(0.28, 0.2, 0.0))
	L.bx(pt, T, -1.5, -0.95, -0.8, 0.8, z0 + 0.12, z1 - 0.06, dk)                                    # bustle
	L.bx(pt, T, 0.85, 1.25, -0.3, 0.3, z0 + 0.12, z0 + 0.52, pl)                                     # mantlet
	L.rod(pt, P.rT(T, 0.2), Vector3(1.2, 0.0, z0 + 0.32), Vector3(3.3, 0.0, z0 + 0.32), 0.045, L.rp(U.DARK), 6)   # 25 mm barrel
	L.rod(pt, T, Vector3(1.2, 0.0, z0 + 0.32), Vector3(1.9, 0.0, z0 + 0.32), 0.075, L.rp(U.STEEL_D), 6)
	L.rod(pt, P.rT(T, 0.2), Vector3(3.0, 0.0, z0 + 0.32), Vector3(3.35, 0.0, z0 + 0.32), 0.07, L.rp(U.DARK), 6)   # muzzle brake
	for i in 3:
		M.dline(pt, P.rT(T, 0.2), Vector3(3.06 + i * 0.1, -0.08, z0 + 0.32), Vector3(3.06 + i * 0.1, 0.08, z0 + 0.32), U.HOLE)
	L.rod(pt, T, Vector3(1.2, 0.2, z0 + 0.3), Vector3(1.7, 0.2, z0 + 0.3), 0.025, L.rp(U.DARK), 4)     # coaxial MG
	# twin-tube missile launcher, stowed on the left side
	L.bx(pt, T, -0.7, 0.45, -1.36, -0.98, z0 + 0.12, z0 + 0.62, dk)
	for z: float in [z0 + 0.26, z0 + 0.48]:
		for i in 8:
			var an := TAU * i / 8.0
			M.dpx(pt, T, Vector3(0.46, -1.17 + cos(an) * 0.09, z + sin(an) * 0.09), U.STEEL, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(0.46, -1.17, z), U.HOLE, Vector3(1, 0, 0))
	U._rect(pt, T, [Vector3(-0.65, -1.37, z0 + 0.58), Vector3(0.4, -1.37, z0 + 0.58), Vector3(0.4, -1.37, z0 + 0.16), Vector3(-0.65, -1.37, z0 + 0.16)], U.SEAM, Vector3(0, -1, 0))
	M.dline(pt, T, Vector3(-0.2, -1.37, z0 + 0.3), Vector3(0.0, -1.37, z0 + 0.3), U.HAZ, Vector3(0, -1, 0))
	# gunner's sight (front left of the gun), commander's independent sight (rear right)
	L.bx(pt, T, 0.25, 0.75, -0.7, -0.3, z1, z1 + 0.3, dk)
	M.dpoly(pt, T, [Vector3(0.76, -0.64, z1 + 0.06), Vector3(0.76, -0.36, z1 + 0.06), Vector3(0.76, -0.36, z1 + 0.24), Vector3(0.76, -0.64, z1 + 0.24)], U.GL_DEEP, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.77, -0.44, z1 + 0.19), U.GL_GLARE, Vector3(1, 0, 0))
	L.cylz(pt, T, -0.55, 0.55, z1, z1 + 0.2, 0.2, dk, 8)
	L.bx(pt, T, -0.72, -0.38, 0.4, 0.7, z1 + 0.2, z1 + 0.52, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(-0.37, 0.5, z1 + 0.4), U.GLOW, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(-0.37, 0.6, z1 + 0.34), U.GL_SKY, Vector3(1, 0, 0))
	# hatches, periscopes, team roof panel, smoke dischargers, stowage basket, antennas, wind sensor
	_circ(pt, T, Vector3(0.1, 0.5, z1 + 0.02), 0.3, U.DARK)
	_circ(pt, T, Vector3(-0.1, -0.35, z1 + 0.02), 0.28, U.DARK)
	M.dline(pt, T, Vector3(0.1, 0.3, z1 + 0.02), Vector3(0.1, 0.42, z1 + 0.02), U.STEEL, UP)
	for k in 4:
		var an := -0.6 + k * 0.4
		_periscope(pt, T, Vector3(0.1 + cos(an) * 0.42, 0.5 + sin(an) * 0.42, z1), an)
	M.dpoly(pt, T, [Vector3(-0.9, -0.7, z1 + 0.02), Vector3(-0.5, -0.7, z1 + 0.02), Vector3(-0.5, 0.25, z1 + 0.02), Vector3(-0.9, 0.25, z1 + 0.02)], U.TEAMG, UP, true)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			L.rod(pt, T, Vector3(0.7 - i * 0.02, s * (0.5 + i * 0.1), z0 + 0.35), Vector3(0.95, s * (0.62 + i * 0.13), z0 + 0.5), 0.04, L.rp(U.DARK), 5)
		M.dline(pt, T, Vector3(-0.9, s * 0.96, z0 + 0.2), Vector3(0.6, s * 0.96, z0 + 0.2), U.SEAM, Vector3(0, s, 0))
		U._rivets(pt, T, Vector3(-0.9, s * 0.96, z0 + 0.5), Vector3(0.6, s * 0.96, z0 + 0.5), 8, Vector3(0, s, 0))
		L.rod(pt, T, Vector3(-1.5, s * 0.8, z1 - 0.06), Vector3(-1.5, s * 0.8, z1 + 0.14), 0.02, L.rp(U.STEEL_D), 3)
	L.rod(pt, T, Vector3(-1.5, -0.8, z1 + 0.14), Vector3(-1.5, 0.8, z1 + 0.14), 0.02, L.rp(U.STEEL_D), 3)
	L.bx(pt, T, -1.45, -1.05, -0.7, -0.1, z1 - 0.06, z1 + 0.12, L.rp(U.CANVAS))
	L.bx(pt, T, -1.42, -1.08, 0.1, 0.6, z1 - 0.06, z1 + 0.1, L.rp(U.TAN))
	_whip(pt, T, Vector3(-1.35, 0.72, z1 - 0.06), 1.0)
	L.rod(pt, T, Vector3(-0.95, -0.82, z1), Vector3(-0.95, -0.82, z1 + 0.35), 0.015, L.rp(U.STEEL), 3)
	M.dpx(pt, T, Vector3(-0.95, -0.82, z1 + 0.37), U.WHITE)


# ====================================================================== APC
## Eight-wheeled armoured personnel carrier after the Stryker: four axles, sloped bow, driver front left, engine front
## right, commander's cupola, remote weapon station, rear ramp, stowage and tools along the sides.
const AZ := 2.28


static func apc(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	for s: float in [-1.0, 1.0]:
		for fx: float in [2.35, 1.15, -0.75, -1.95]:
			L.cylr(wh, T, fx, 0.54, s * 1.02, s * 1.38, 0.54, L.rp(U.RUBBER), 14, {"edge": false})
			L.cylr(wh, T, fx, 0.54, s * 1.38, s * 1.41, 0.3, L.rp(U.HULL_D), 10, {"edge": false})
			L.cylr(wh, T, fx, 0.54, s * 1.41, s * 1.45, 0.12, L.rp(U.STEEL), 6, {"edge": false})
			for k in 8:
				var an := TAU * k / 8.0 + P.wa(0.54)
				M.dpx(wh, T, Vector3(fx + cos(an) * 0.22, s * 1.43, 0.54 + sin(an) * 0.22), U.HOLE, Vector3(0, s, 0))
				M.dpx(wh, T, Vector3(fx + cos(an + 0.2) * 0.46, s * 1.39, 0.54 + sin(an + 0.2) * 0.46), Color8(62, 62, 58), Vector3(0, s, 0))
			M.dpx(wh, T, Vector3(fx - 0.2, s * 1.4, 0.2), U.DIRT, Vector3(0, s, 0))
			M.dpx(wh, T, Vector3(fx + 0.25, s * 1.4, 0.12), U.DIRT, Vector3(0, s, 0))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var pl: Array = L.rp(U.PLATE)
	L.bx(pt, T, -3.4, 2.9, -0.98, 0.98, 0.45, 1.1, dk)                    # lower hull between the wheels
	L.bx(pt, T, -3.5, 1.55, -1.36, 1.36, 1.05, AZ, sk)                    # upper hull
	_glacis(pt, T, 1.55, 3.45, 1.36, 1.05, AZ, 0.78, 1.2, sk)
	L.bx(pt, T, 3.3, 3.55, -1.1, 1.1, 0.55, 0.85, dk)                     # bumper with winch
	M.dline(pt, T, Vector3(3.56, -0.25, 0.7), Vector3(3.56, 0.25, 0.7), U.STEEL, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var y := s * 1.38
		# bolt-on armour tiles in two rows, team stripe along the upper side as on the current sprite
		for i in 6:
			var f0 := -3.45 + i * 0.83
			for zr: Array in [[1.12, 1.62], [1.66, 2.0]]:
				U._rect(pt, T, [Vector3(f0 + 0.05, y, zr[1]), Vector3(f0 + 0.78, y, zr[1]), Vector3(f0 + 0.78, y, zr[0]), Vector3(f0 + 0.05, y, zr[0])], U.SEAM, nl)
				M.dpx(pt, T, Vector3(f0 + 0.12, y, zr[1] - 0.06), U.RIVET, nl)
				M.dpx(pt, T, Vector3(f0 + 0.7, y, zr[1] - 0.06), U.RIVET, nl)
				M.dpx(pt, T, Vector3(f0 + 0.12, y, zr[0] + 0.06), U.RIVET, nl)
				M.dpx(pt, T, Vector3(f0 + 0.7, y, zr[0] + 0.06), U.RIVET, nl)
		M.dpoly(pt, T, [Vector3(-3.4, y, 2.04), Vector3(1.5, y, 2.04), Vector3(1.5, y, 2.2), Vector3(-3.4, y, 2.2)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(0.9 - i * 0.14, y, 1.72), Vector3(0.9 - i * 0.14, y, 1.94), U.STENCIL, nl)
		# wheel-arch lip, stowage: rolled tarp, jerry cans, shovel and pick
		M.dline(pt, T, Vector3(-3.3, y, 1.08), Vector3(2.9, y, 1.08), U.HOLE, nl)
		L.rod(pt, T, Vector3(-3.2, s * 1.48, 1.5), Vector3(-1.9, s * 1.48, 1.5), 0.13, L.rp(U.CANVAS), 6)
		for fx: float in [-2.9, -2.2]:
			M.dline(pt, T, Vector3(fx, s * 1.62, 1.38), Vector3(fx, s * 1.62, 1.62), U.DARK, nl)
		for i in 2:
			L.bx(pt, T, -1.6 + i * 0.4, -1.28 + i * 0.4, minf(s * 1.38, s * 1.56), maxf(s * 1.38, s * 1.56), 1.3, 1.75, L.rp(Color8(86, 92, 74)))
			M.dpx(pt, T, Vector3(-1.44 + i * 0.4, s * 1.57, 1.68), U.DARK, nl)
		if s > 0.0:
			M.dline(pt, T, Vector3(-0.6, y + 0.02, 1.45), Vector3(0.7, y + 0.02, 1.45), U.TAN, nl)
			M.dline(pt, T, Vector3(0.7, y + 0.02, 1.36), Vector3(0.7, y + 0.02, 1.54), U.STEEL_D, nl)
			# exhaust with heat shield on the right flank
			L.bx(pt, T, 0.9, 1.5, 1.36, 1.52, 1.25, 1.6, dk)
			for i in 4:
				M.dline(pt, T, Vector3(1.0 + i * 0.13, 1.53, 1.3), Vector3(1.0 + i * 0.13, 1.53, 1.56), U.HOLE, nl)
			M.dline(pt, T, Vector3(0.85, 1.4, 1.7), Vector3(0.4, 1.4, 1.95), U.STAIN, nl)
		else:
			M.dline(pt, T, Vector3(-0.6, y - 0.02, 1.45), Vector3(0.6, y - 0.02, 1.45), U.TAN, nl)
			M.dpoly(pt, T, [Vector3(0.6, y - 0.02, 1.36), Vector3(0.85, y - 0.02, 1.36), Vector3(0.85, y - 0.02, 1.56), Vector3(0.6, y - 0.02, 1.56)], U.STEEL_D, nl)
		# bow: headlight cluster with guard, mirror on a stalk, tow shackle; rear: tail lights
		_headlight(pt, T, Vector3(2.95, s * 1.05, 1.3))
		L.rod(pt, T, Vector3(1.9, s * 1.36, 1.95), Vector3(2.2, s * 1.7, 2.2), 0.02, L.rp(U.DARK), 3)
		L.bx(pt, T, 2.16, 2.24, minf(s * 1.62, s * 1.84), maxf(s * 1.62, s * 1.84), 2.1, 2.4, L.rp(U.DARK))
		M.dline(pt, T, Vector3(3.47, s * 0.8, 0.9), Vector3(3.47, s * 0.8, 1.04), U.STEEL, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(-3.51, s * 1.25, 1.3), U.RED, Vector3(-1, 0, 0))
		M.dpx(pt, T, Vector3(-3.51, s * 1.1, 1.3), U.HAZ, Vector3(-1, 0, 0))
		# smoke dischargers on the forward roof corners
		for i in 4:
			L.rod(pt, T, Vector3(1.2, s * (0.9 + i * 0.1), AZ), Vector3(1.42, s * (0.95 + i * 0.13), AZ + 0.2), 0.04, L.rp(U.DARK), 5)
	# rear ramp with door, handle, hinge bolts
	U._rect(pt, T, [Vector3(-3.51, -1.0, 2.15), Vector3(-3.51, 1.0, 2.15), Vector3(-3.51, 1.0, 0.6), Vector3(-3.51, -1.0, 0.6)], U.DARK, Vector3(-1, 0, 0))
	U._rect(pt, T, [Vector3(-3.52, -0.1, 2.0), Vector3(-3.52, 0.7, 2.0), Vector3(-3.52, 0.7, 0.85), Vector3(-3.52, -0.1, 0.85)], U.SEAM, Vector3(-1, 0, 0))
	M.dline(pt, T, Vector3(-3.53, 0.0, 1.3), Vector3(-3.53, 0.0, 1.5), U.STEEL, Vector3(-1, 0, 0))
	U._rivets(pt, T, Vector3(-3.52, -0.95, 0.66), Vector3(-3.52, 0.95, 0.66), 9, Vector3(-1, 0, 0))
	# bow plate: trim seams, engine grille (right), driver hatch with three periscopes (left)
	var gl := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, lerpf(AZ, 1.2, (fx - 1.55) / 1.9) + 0.03)
	var gn := Vector3(0.5, 0, 0.87)
	M.dline(pt, T, gl.call(2.5, -1.3), gl.call(2.5, 1.3), U.SEAM, gn)
	U._rivets(pt, T, gl.call(2.56, -1.25), gl.call(2.56, 1.25), 12, gn)
	U._rect(pt, T, [gl.call(1.65, 0.2), gl.call(2.4, 0.2), gl.call(2.4, 1.2), gl.call(1.65, 1.2)], U.DARK, gn)
	for i in 7:
		M.dline(pt, T, gl.call(1.72 + i * 0.1, 0.28), gl.call(1.72 + i * 0.1, 1.12), U.HOLE, gn)
	U._rect(pt, T, [gl.call(1.62, -1.15), gl.call(2.2, -1.15), gl.call(2.2, -0.35), gl.call(1.62, -0.35)], U.DARK, gn)
	for k in 3:
		_periscope(pt, T, gl.call(2.3, -0.75 + (k - 1) * 0.28) + Vector3(0, 0, -0.03), 0.0)
	# roof: commander's cupola with vision blocks, two air-guard hatches, panel seams, antennas
	var rz := AZ + 0.02
	L.cylz(pt, T, 0.55, -0.7, AZ, AZ + 0.16, 0.38, dk, 10)
	_circ(pt, T, Vector3(0.55, -0.7, AZ + 0.18), 0.28, U.DARK, 10)
	for k in 6:
		var an := TAU * k / 6.0
		M.dpx(pt, T, Vector3(0.55 + cos(an) * 0.39, -0.7 + sin(an) * 0.39, AZ + 0.1), U.GL_SKY, Vector3(cos(an), sin(an), 0))
	for s: float in [-1.0, 1.0]:
		U._rect(pt, T, [Vector3(-1.9, s * 0.25, rz), Vector3(-3.0, s * 0.25, rz), Vector3(-3.0, s * 1.05, rz), Vector3(-1.9, s * 1.05, rz)], U.DARK, UP)
		M.dline(pt, T, Vector3(-2.45, s * 1.05, rz), Vector3(-2.45, s * 1.2, rz), U.STEEL, UP)
		U._rivets(pt, T, Vector3(-3.4, s * 1.28, rz), Vector3(1.4, s * 1.28, rz), 22, UP)
	M.dline(pt, T, Vector3(-1.5, -1.3, rz), Vector3(-1.5, 1.3, rz), U.SEAM, UP)
	M.dline(pt, T, Vector3(-0.2, -1.3, rz), Vector3(-0.2, 1.3, rz), U.SEAM, UP)
	M.dpoly(pt, T, [Vector3(-0.35, 0.3, rz), Vector3(-1.35, 0.3, rz), Vector3(-1.35, 1.1, rz), Vector3(-0.35, 1.1, rz)], U.TEAMG, UP, true)
	_whip(pt, T, Vector3(-3.3, 1.2, AZ), 1.1)
	_whip(pt, T, Vector3(-3.3, -1.2, AZ), 0.8)
	# remote weapon station: pedestal, cradle, heavy MG, sight unit with lenses, ammunition box
	var Tw := M.sub(T, Vector3(0.6, 0.45, 0), float(a.get("scan", 0.0)))
	var rw := M.part(S, 2)
	L.cylz(rw, Tw, 0.0, 0.0, AZ, AZ + 0.3, 0.2, dk, 8)
	L.bx(rw, Tw, -0.3, 0.35, -0.16, 0.16, AZ + 0.3, AZ + 0.62, pl)
	L.rod(rw, P.rT(Tw, 0.08), Vector3(0.3, 0.0, AZ + 0.5), Vector3(1.75, 0.0, AZ + 0.5), 0.035, L.rp(U.DARK), 5)
	L.rod(rw, Tw, Vector3(0.3, 0.0, AZ + 0.5), Vector3(0.9, 0.0, AZ + 0.5), 0.055, L.rp(U.STEEL_D), 5)
	L.rod(rw, Tw, Vector3(1.6, 0.0, AZ + 0.5), Vector3(1.78, 0.0, AZ + 0.5), 0.05, L.rp(U.DARK), 5)
	L.bx(rw, Tw, -0.2, 0.25, 0.16, 0.48, AZ + 0.32, AZ + 0.66, L.rp(U.DARK))
	M.dpx(rw, Tw, Vector3(0.26, 0.26, AZ + 0.54), U.GLOW, Vector3(1, 0, 0))
	M.dpx(rw, Tw, Vector3(0.26, 0.38, AZ + 0.46), U.GL_SKY, Vector3(1, 0, 0))
	L.bx(rw, Tw, -0.25, 0.2, -0.5, -0.16, AZ + 0.3, AZ + 0.56, L.rp(Color8(86, 92, 74)))
	M.dline(rw, Tw, Vector3(0.21, -0.45, AZ + 0.44), Vector3(0.21, -0.2, AZ + 0.44), U.HAZ, Vector3(1, 0, 0))
