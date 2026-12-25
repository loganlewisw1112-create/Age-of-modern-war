extends RefCounted
## HT-90 ATLAS tractor, 10.5 x 3.5 x 3.8 m, 10x10, after the owner's concept sheet. x = 0 at the middle, ground z = 0, coupling at x = HX.
## Keys: steer (rad), lamp 0..1, spin.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("../blackline_study/mastodon.gd")
const A = preload("atlas_kit.gd")
const HX := -2.65
const WR := 0.66
const AX := [3.15, 1.65, -1.35, -2.80, -4.25]
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)
const YB := 1.62      # cab half width at the belt
const YT := 1.49      # at the roof edge

static func sp(s: float, x: float, u: float, e := 0.0) -> Vector3:      # cab side above the belt
	return Vector3(x, s * (lerpf(YB, YT, u) + e), lerpf(2.25, 3.30, u))

## "plain" = without any Atlas name or badge (the box trailer for the Blackline uses this).
static var plain := false
static func tractor(S: Array, T: Dictionary, a := {}) -> void:
	C.rng.seed = 90
	plain = bool(a.get("plain", false))
	var lit := float(a.get("lamp", 1.0))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var st: float = float(a.get("steer", 0.0)) * [1.0, 0.6, 0.0, 0.0, -0.25][i]
			var W := M.sub(T, Vector3(AX[i], s * 1.40, WR), st)
			A.tyre(S, W, s, WR, 0.52)
	_chassis(S, T)
	_fenders(S, T)
	_cab(S, T, lit)
	_front(S, T, lit)
	_towers(S, T)

static func _chassis(S, T) -> void:
	var p := M.part(S, 0)
	for s: float in [-1.0, 1.0]:
		L.bx(p, T, -5.20, 4.60, minf(s * 0.38, s * 0.52), maxf(s * 0.38, s * 0.52), 0.92, 1.28, A.g(A.CHS))
	for i in 5:
		var x: float = AX[i]
		L.rod(p, T, Vector3(x, -1.2, WR), Vector3(x, 1.2, WR), 0.085, A.g(A.CHS), 10)
		L.cylz(p, T, x, 0, 0.45, 0.88, 0.22, A.g(A.GRD), 14, {"edge": false})
		for s: float in [-1.0, 1.0]:
			C.shade = 1.0
			C.spring(S, T, Vector3(x + 0.05, s * 0.80, 1.34), Vector3(x + 0.05, s * 0.86, 0.62), 0.085, A.GOLD)
	for x: float in [-5.0, -3.5, -2.0, -0.4, 1.0, 2.4]:
		L.bx(p, T, x - 0.08, x + 0.08, -0.40, 0.40, 0.98, 1.22, A.g(A.CHS))
	L.bx(p, T, -0.6, 0.9, -0.36, 0.36, 0.62, 1.0, A.g(A.GRD), Vector3(0.05, 0.05, 0.05))
	# deck and coupling
	L.bx(p, T, -1.70, 2.30, -1.00, 1.00, 1.28, 1.40, A.g(A.GRD))
	L.bx(p, T, -3.45, -1.80, -0.58, 0.58, 1.26, 1.38, A.g(A.CHS), Vector3(0.10, 0.10, 0.06))
	L.cylz(p, T, HX, 0, 1.38, 1.47, 0.58, A.g(A.RIM), 28, {"edge": false})
	C.disc(p, T, Vector3(HX, 0, 1.474), ZU, 0.10, A.BLK, 14)
	A.q(p, T, [Vector3(HX, -0.05, 1.47), Vector3(HX - 0.56, -0.20, 1.47), Vector3(HX - 0.56, 0.20, 1.47), Vector3(HX, 0.05, 1.47)], A.BLK, ZU)
	# tail: beam, lamps, stripes
	L.bx(p, T, -5.25, -5.12, -1.60, 1.60, 0.86, 1.14, A.g(A.GRD), Vector3(0, 0, 0.02))
	for s: float in [-1.0, 1.0]:
		A.hazard(p, T, Vector3(-5.25, s * 0.95, 0.90), Vector3(-5.25, s * 1.55, 0.90), Vector3(0, 0, 0.12), Vector3(-1, 0, 0), 0.13)
		A.lamp(p, T, Vector3(-5.25, s * 0.80, 1.00), Vector3(-1, 0, 0), 0.045, A.AMB.darkened(0.2))
	# tanks between the wheel groups
	for s: float in [-1.0, 1.0]:
		var q := M.part(S, 1)
		L.bx(q, T, -0.36, 0.72, minf(s * 1.00, s * 1.70), maxf(s * 1.00, s * 1.70), 0.56, 1.42, A.g(A.GRL), Vector3(0.0, 0.0, 0.05))
		for x: float in [-0.12, 0.48]:
			L.bx(q, T, x - 0.03, x + 0.03, minf(s * 0.98, s * 1.715), maxf(s * 0.98, s * 1.715), 0.545, 1.435, A.g(A.GRD), Vector3(0, 0, 0.05))
			A.q(q, T, [Vector3(x - 0.03, s * 1.715, 0.56), Vector3(x + 0.03, s * 1.715, 0.56), Vector3(x + 0.03, s * 1.715, 0.70), Vector3(x - 0.03, s * 1.715, 0.70)], A.GOLD, Vector3(0, s, 0))
		C.disc(q, T, Vector3(0.18, s * 1.45, 1.424), ZU, 0.07, A.GOLD.darkened(0.2), 12)

## Faceted guards: one over the two front axles, one over the three rear ones.
static func _fenders(S, T) -> void:
	for s: float in [-1.0, 1.0]:
		for o: Array in [[Vector2(3.98, 1.02), Vector2(3.72, 1.43), Vector2(1.08, 1.43), Vector2(0.80, 1.05)], [Vector2(-0.44, 1.05), Vector2(-0.72, 1.43), Vector2(-4.90, 1.43), Vector2(-5.18, 1.00)]]:
			var p := M.part(S, 2)
			for i in 3:
				var a: Vector2 = o[i]
				var b: Vector2 = o[i + 1]
				var d := (b - a).normalized()
				var n := Vector2(d.y, -d.x) if Vector2(d.y, -d.x).y > 0.0 or i == 1 else Vector2(-d.y, d.x)
				if n.y < 0.0:
					n = -n
				n *= 0.06
				M.prism(p, T, [Vector3(a.x, s * 1.02, a.y), Vector3(b.x, s * 1.02, b.y), Vector3(b.x, s * 1.75, b.y), Vector3(a.x, s * 1.75, a.y)], Vector3(n.x, 0, n.y) * 0.95, A.g(A.GRA))
				M.prism(p, T, [Vector3(a.x, s * 1.765, a.y) + Vector3(n.x, 0, n.y), Vector3(b.x, s * 1.765, b.y) + Vector3(n.x, 0, n.y), Vector3(b.x, s * 1.765, b.y) - Vector3(n.x, 0, n.y) * 1.6, Vector3(a.x, s * 1.765, a.y) - Vector3(n.x, 0, n.y) * 1.6], Vector3(0, -s * 0.05, 0), A.g(A.GRL))
			var x0: float = (o[1] as Vector2).x
			var x1: float = (o[2] as Vector2).x
			for k in (2 if s0(x0, x1) < 3.0 else 4):
				var x := lerpf(x0, x1, (k + 0.5) / (2 if s0(x0, x1) < 3.0 else 4))
				A.q(p, T, [Vector3(x - 0.09, s * 1.765, 1.39), Vector3(x + 0.09, s * 1.765, 1.39), Vector3(x + 0.09, s * 1.765, 1.45), Vector3(x - 0.09, s * 1.765, 1.45)], A.AMB, Vector3(0, s, 0))

static func s0(a: float, b: float) -> float:
	return absf(a - b)

static func _sec(y1: float, y2: float, z0: float, zb: float, zt: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-y1, z0), Vector2(y1, z0), Vector2(y1, zb), Vector2(y2, zt - 0.13), Vector2(y2 - 0.16, zt), Vector2(-y2 + 0.16, zt), Vector2(-y2, zt - 0.13), Vector2(-y1, zb)])

static func _cab(S, T, lit: float) -> void:
	var b := M.part(S, 1)
	M.loft(b, T, [[2.28, _sec(YB, YT, 1.46, 2.25, 3.43)], [3.92, _sec(YB, YT, 1.46, 2.25, 3.43)], [4.46, _sec(YB, YT, 1.46, 2.25, 3.43)], [4.90, _sec(1.58, 1.46, 1.46, 2.20, 2.34)], [5.04, _sec(1.50, 1.38, 1.40, 2.05, 2.18)]], A.g(A.GRA), {"edge": true})
	L.bx(b, T, 3.96, 4.98, -1.54, 1.54, 0.98, 1.47, A.g(A.GRD))
	# windscreen
	var at := func(t: float, v: float, e := 0.0) -> Vector3:
		var p := Vector3(4.485, 1.33, 3.37).lerp(Vector3(4.895, 1.36, 2.355), t)
		return Vector3(p.x, p.y * v, p.z) + Vector3(0.927, 0, 0.374) * e
	var n := Vector3(0.927, 0, 0.374)
	var g := M.part(S, 2)
	A.q(g, T, [at.call(0.05, -1.0), at.call(0.05, 1.0), at.call(0.97, 1.02), at.call(0.97, -1.02)], A.BLK, n, 0.012)
	for v: float in [-1.0, 1.0]:
		A.q(g, T, [at.call(0.10, v * 0.025), at.call(0.10, v * 0.96), at.call(0.93, v * 0.98), at.call(0.93, v * 0.025)], A.GLS, n, 0.018)
		A.q(g, T, [at.call(0.10, v * 0.50 - 0.15), at.call(0.10, v * 0.50 + 0.10), at.call(0.93, v * 0.50 - 0.05), at.call(0.93, v * 0.50 - 0.35)], Color(0.55, 0.66, 0.78, 0.22), n, 0.022)
		L.rod(g, T, at.call(0.97, v * 0.18, 0.03), at.call(0.60, v * 0.72, 0.03), 0.010, A.g(A.BLK), 5)
		L.rod(g, T, at.call(0.70, v * 0.40, 0.035), at.call(0.52, v * 0.92, 0.035), 0.013, A.g(A.BLK), 5)
	L.beam(g, T, at.call(0.05, 0.0, 0.01), at.call(0.97, 0.0, 0.01), 0.05, 0.04, A.g(A.GRD))
	# visor and roof edge
	M.prism(g, T, [Vector3(4.30, -1.44, 3.45), Vector3(4.80, -1.36, 3.40), Vector3(4.80, 1.36, 3.40), Vector3(4.30, 1.44, 3.45)], Vector3(0, 0, -0.07), A.g(A.GRL))
	for s: float in [-1.0, 1.0]:
		var ny := Vector3(0, s, 0)
		var ns := Vector3(0, s, 0.12).normalized()
		var d := M.part(S, 2)
		# side glass
		A.q(d, T, [sp(s, 3.36, 0.06), sp(s, 4.72, 0.06), sp(s, 4.42, 0.88), sp(s, 3.36, 0.88)], A.BLK, ns, 0.006)
		A.q(d, T, [sp(s, 3.43, 0.12), sp(s, 4.61, 0.12), sp(s, 4.36, 0.82), sp(s, 3.43, 0.82)], A.GLS, ns, 0.012)
		A.q(d, T, [sp(s, 3.62, 0.12), sp(s, 3.86, 0.12), sp(s, 4.06, 0.82), sp(s, 3.82, 0.82)], Color(0.55, 0.66, 0.78, 0.20), ns, 0.016)
		A.q(d, T, [sp(s, 2.62, 0.10), sp(s, 3.12, 0.10), sp(s, 3.12, 0.84), sp(s, 2.74, 0.84)], A.BLK, ns, 0.006)
		A.q(d, T, [sp(s, 2.72, 0.16), sp(s, 3.06, 0.16), sp(s, 3.06, 0.78), sp(s, 2.80, 0.78)], A.GLS, ns, 0.012)
		# doors: seams, pulls, name
		var sd := func(x: float, z: float, e := 0.0) -> Vector3: return Vector3(x, s * (YB + e), z)
		for x: float in [3.24, 4.80]:
			M.dline(d, T, sd.call(x, 1.50, 0.006), sd.call(x, 2.25, 0.006), A.BLK, ny)
		M.dline(d, T, sp(s, 3.24, 0.0, 0.006), sp(s, 3.24, 0.95, 0.006), A.BLK, ns)
		M.dline(d, T, sd.call(2.34, 1.50, 0.006), sd.call(4.80, 1.50, 0.006), A.BLK, ny)
		M.dline(d, T, sd.call(2.30, 2.25, 0.006), sd.call(4.86, 2.25, 0.006), A.GRL.lightened(0.15), ny)
		L.bx(d, T, 3.32, 3.52, minf(s * (YB - 0.01), s * (YB + 0.025)), maxf(s * (YB - 0.01), s * (YB + 0.025)), 2.08, 2.13, A.g(A.BLK))
		var u := Vector3(s, 0, 0)
		if not plain:
			A.text(d, T, "ATLAS", Vector3(3.52 if s > 0.0 else 4.66, s * YB, 1.72), u, ZU, 0.26, ny)
		if not plain:
			A.logo(d, T, Vector3(2.78, s * YB, 1.66), u, ZU, 0.42, ny)
		if not plain:
			A.q(d, T, [sd.call(3.52, 1.58), sd.call(4.66, 1.58), sd.call(4.66, 1.63), sd.call(3.52, 1.63)], A.GOLD, ny)
		# team mark on the rear pillar
		A.q(d, T, [sp(s, 2.36, 0.12), sp(s, 2.54, 0.12), sp(s, 2.58, 0.62), sp(s, 2.36, 0.62)], Color.WHITE, ns, 0.010, true)
		# mirrors
		L.rod(d, T, Vector3(4.60, s * 1.50, 3.22), Vector3(4.84, s * 1.92, 3.16), 0.022, A.g(A.BLK), 6)
		L.rod(d, T, Vector3(4.74, s * 1.58, 2.30), Vector3(4.84, s * 1.92, 2.42), 0.022, A.g(A.BLK), 6)
		L.bx(d, T, 4.74, 4.90, minf(s * 1.80, s * 2.04), maxf(s * 1.80, s * 2.04), 2.72, 3.18, A.g(A.GRD), Vector3(0.03, 0.0, 0.02))
		L.bx(d, T, 4.74, 4.90, minf(s * 1.80, s * 2.04), maxf(s * 1.80, s * 2.04), 2.40, 2.67, A.g(A.GRD), Vector3(0.03, 0.0, 0.02))
		# steps up to the door
		for z: float in [0.62, 0.96]:
			L.bx(d, T, 4.02, 4.52, minf(s * 1.45, s * 1.70), maxf(s * 1.45, s * 1.70), z, z + 0.05, A.g(A.STL.darkened(0.2)))
		for x: float in [4.05, 4.49]:
			L.rod(d, T, Vector3(x, s * 1.66, 0.62), Vector3(x, s * 1.66, 1.40), 0.022, A.g(A.STL.darkened(0.3)), 6)
		L.rod(d, T, Vector3(3.20, s * 1.70, 1.62), Vector3(3.20, s * 1.62, 2.75), 0.018, A.g(A.BLK), 6)
	# roof: lamp bar, pods, beacons, aerials
	var r := M.part(S, 3)
	L.bx(r, T, 4.18, 4.40, -1.02, 1.02, 3.52, 3.74, A.g(A.GRD), Vector3(0.02, 0.02, 0.02))
	for y: float in [-0.8, 0.8]:
		L.rod(r, T, Vector3(4.28, y, 3.42), Vector3(4.28, y, 3.54), 0.03, A.g(A.BLK), 6)
	for i in 5:
		A.lamp(r, T, Vector3(4.402, -0.78 + i * 0.39, 3.63), XU, 0.075, Color8(70, 74, 80).lerp(A.LMP, lit), 0.22 * lit)
	L.bx(r, T, 2.45, 3.80, -0.95, 0.10, 3.43, 3.62, A.g(A.GRL), Vector3(0.12, 0.05, 0.05))
	for i in 6:
		A.q(r, T, [Vector3(2.65 + i * 0.13, -0.80, 3.62), Vector3(2.71 + i * 0.13, -0.80, 3.62), Vector3(2.71 + i * 0.13, -0.10, 3.62), Vector3(2.65 + i * 0.13, -0.10, 3.62)], A.BLK, ZU)
	L.bx(r, T, 2.60, 3.45, 0.35, 1.05, 3.43, 3.56, A.g(A.GRA), Vector3(0.05, 0.05, 0.05))
	C.disc(r, T, Vector3(3.02, 0.70, 3.564), ZU, 0.22, A.GRD, 20)
	for s: float in [-1.0, 1.0]:
		L.cylz(r, T, 4.02, s * 1.20, 3.42, 3.56, 0.060, A.g(A.AMB), 12, {"edge": false})
		L.rod(r, T, Vector3(2.45, s * 1.18, 3.42), Vector3(2.30, s * 1.20, 4.30), 0.012, A.g(A.BLK), 5)

static func _front(S, T, lit: float) -> void:
	var p := M.part(S, 2)
	# grille with slats, mark in the middle, tall white running lights
	L.bx(p, T, 4.98, 5.075, -0.92, 0.92, 1.44, 2.12, A.g(A.GRD), Vector3(0.02, 0.0, 0.03))
	A.q(p, T, [Vector3(5.075, -0.82, 1.50), Vector3(5.075, 0.82, 1.50), Vector3(5.075, 0.78, 2.04), Vector3(5.075, -0.78, 2.04)], A.BLK, XU)
	for i in 5:
		L.bx(p, T, 5.06, 5.115, -0.80, 0.80, 1.525 + i * 0.108, 1.575 + i * 0.108, A.g(A.RIM))
	if not plain:
		A.logo(p, T, Vector3(5.12, 0, 1.62), Vector3(0, 1, 0), ZU, 0.30, XU)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(5.045, 0, 0)
		A.q(p, T, [o + Vector3(0, s * 1.16, 1.50), o + Vector3(0, s * 1.24, 1.50), o + Vector3(-0.01, s * 1.24, 2.02), o + Vector3(-0.01, s * 1.16, 2.02)], Color8(120, 126, 134).lerp(Color8(244, 250, 255), lit), XU)
	# bumper: three-sided beam, lamps, tow hooks, skid plate
	var b := M.part(S, 2)
	M.prism(b, T, [Vector3(4.20, -1.75, 1.18), Vector3(4.86, -1.72, 1.18), Vector3(5.25, -1.18, 1.18), Vector3(5.25, 1.18, 1.18), Vector3(4.86, 1.72, 1.18), Vector3(4.20, 1.75, 1.18)], Vector3(0, 0, -0.54), A.g(A.GRA))
	M.prism(b, T, [Vector3(4.40, -1.40, 0.64), Vector3(5.10, -1.00, 0.64), Vector3(5.10, 1.00, 0.64), Vector3(4.40, 1.40, 0.64)], Vector3(-0.28, 0, -0.22), A.g(A.CHS))
	A.q(b, T, [Vector3(5.25, -0.42, 0.78), Vector3(5.25, 0.42, 0.78), Vector3(5.25, 0.42, 1.04), Vector3(5.25, -0.42, 1.04)], A.BLK, XU)
	L.rod(b, T, Vector3(5.27, -0.30, 0.91), Vector3(5.27, 0.30, 0.91), 0.055, A.g(A.STL.darkened(0.2)), 14)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0.54, s * 0.39, 0).normalized()
		var c0 := Vector3(5.25, s * 1.18, 0)
		var c1 := Vector3(4.86, s * 1.72, 0)
		var f := func(t: float, z: float) -> Vector3: return c0.lerp(c1, t) + Vector3(0, 0, z)
		A.q(b, T, [f.call(0.06, 0.76), f.call(0.94, 0.76), f.call(0.94, 1.08), f.call(0.06, 1.08)], A.BLK, nl)
		A.lamp(b, T, f.call(0.30, 0.92) + nl * 0.01, nl, 0.105, Color8(90, 94, 100).lerp(A.LMP, lit), 0.25 * lit)
		A.lamp(b, T, f.call(0.70, 0.92) + nl * 0.01, nl, 0.080, A.AMB, 0.15 * lit)
		C.pipe(b, T, [Vector3(5.24, s * 0.70, 0.98), Vector3(5.38, s * 0.70, 0.96), Vector3(5.40, s * 0.70, 0.78), Vector3(5.33, s * 0.70, 0.72), Vector3(5.24, s * 0.70, 0.74)], 0.034, A.GOLD, 8)
		A.q(b, T, [Vector3(5.25, s * 0.86, 0.68), Vector3(5.25, s * 1.12, 0.68), Vector3(5.25, s * 1.12, 0.74), Vector3(5.25, s * 0.86, 0.74)], A.GOLD, XU)

## Behind the cab: two cooling and power towers, the hose mast.
static func _towers(S, T) -> void:
	for t: Array in [[1.44, 2.20, 3.56], [0.62, 1.36, 3.74]]:
		var p := M.part(S, 1)
		var z: float = t[2]
		M.loft(p, T, [[t[0], PackedVector2Array([Vector2(-1.52, 1.42), Vector2(1.52, 1.42), Vector2(1.52, z - 0.34), Vector2(1.22, z), Vector2(-1.22, z), Vector2(-1.52, z - 0.34)])], [t[1], PackedVector2Array([Vector2(-1.52, 1.42), Vector2(1.52, 1.42), Vector2(1.52, z - 0.34), Vector2(1.22, z), Vector2(-1.22, z), Vector2(-1.52, z - 0.34)])]], A.g(A.GRA if z < 3.6 else A.GRD.lightened(0.05)))
		for s: float in [-1.0, 1.0]:
			var ny := Vector3(0, s, 0)
			var x0: float = t[0] + 0.07
			var x1: float = t[1] - 0.07
			var f := func(x: float, h: float, e := 0.035) -> Vector3: return Vector3(x, s * (1.52 + e), h)
			A.plate(S, T, [f.call(x0, 1.50), f.call(x1, 1.50), f.call(x1, 2.28), f.call(x0, 2.28)], 0.035, A.GRL, ny)
			A.plate(S, T, [f.call(x0, 2.34), f.call(x1, 2.34), f.call(x1, z - 0.38), f.call(x0, z - 0.38)], 0.035, A.GRA.lightened(0.06), ny)
			var d := M.part(S, 2)
			if z < 3.6:
				for i in 5:
					A.q(d, T, [f.call(x0 + 0.08, 2.46 + i * 0.09), f.call(x1 - 0.08, 2.46 + i * 0.09), f.call(x1 - 0.08, 2.505 + i * 0.09), f.call(x0 + 0.08, 2.505 + i * 0.09)], A.BLK, ny)
			else:
				if not plain:
					A.logo(d, T, Vector3((x0 + x1) * 0.5, s * 1.555, 2.46), Vector3(s, 0, 0), ZU, 0.62, ny)
			for h: float in [1.85, 2.42 if z < 3.6 else 3.24]:
				L.bx(d, T, x0 + 0.05, x0 + 0.20, minf(s * 1.55, s * 1.585), maxf(s * 1.55, s * 1.585), h, h + 0.05, A.g(A.BLK))
			A.q(d, T, [f.call(x0 + 0.02, 1.52), f.call(x1 - 0.02, 1.52), f.call(x1 - 0.02, 1.57), f.call(x0 + 0.02, 1.57)], A.GOLD, ny)
		for i in 2:      # fans on top
			var c := Vector3((t[0] + t[1]) * 0.5, -0.55 + i * 1.10, z + 0.006)
			C.disc(p, T, c, ZU, 0.31, A.GRL, 24)
			C.disc(p, T, c + ZU * 0.004, ZU, 0.27, A.BLK, 24)
			for k in 7:
				var q := TAU * k / 7.0
				M.dpoly(p, T, [c + ZU * 0.008 + Vector3(cos(q), sin(q), 0) * 0.05, c + ZU * 0.008 + Vector3(cos(q + 0.25), sin(q + 0.25), 0) * 0.25, c + ZU * 0.008 + Vector3(cos(q + 0.62), sin(q + 0.62), 0) * 0.24], Color8(70, 72, 76), ZU)
			C.disc(p, T, c + ZU * 0.012, ZU, 0.045, A.GRL, 12)
	for s: float in [-1.0, 1.0]:      # exhaust stacks between cab and tower
		var e := M.part(S, 2)
		L.rod(e, T, Vector3(2.24, s * 1.30, 1.60), Vector3(2.24, s * 1.30, 3.70), 0.075, A.g(A.STL.darkened(0.35)), 12)
		L.rod(e, T, Vector3(2.24, s * 1.30, 3.68), Vector3(2.16, s * 1.36, 3.86), 0.070, A.g(A.BLK), 12)
	# hose mast with a gold face and a cross top
	var m := M.part(S, 2)
	L.bx(m, T, -0.02, 0.36, -0.34, 0.34, 1.40, 3.12, A.g(A.GRL), Vector3(0.0, 0.0, 0.0))
	L.bx(m, T, -0.10, 0.44, -0.62, 0.62, 3.12, 3.24, A.g(A.GRD), Vector3(0.05, 0.05, 0.05))
	A.hazard(m, T, Vector3(-0.02, -0.22, 2.50), Vector3(-0.02, 0.22, 2.50), Vector3(0, 0, 0.42), Vector3(-1, 0, 0), 0.15)
	for s: float in [-1.0, 1.0]:
		A.q(m, T, [Vector3(0.05, s * 0.34, 1.70), Vector3(0.29, s * 0.34, 1.70), Vector3(0.29, s * 0.34, 2.9), Vector3(0.05, s * 0.34, 2.9)], A.GRD, Vector3(0, s, 0))
		A.q(m, T, [Vector3(0.08, s * 0.34, 2.0), Vector3(0.26, s * 0.34, 2.3), Vector3(0.26, s * 0.34, 2.8), Vector3(0.08, s * 0.34, 2.5)], A.GOLD, Vector3(0, s, 0), 0.012)

## Air, power and data lines from the mast to the trailer's front wall. b = where they plug in (tractor frame).
static func hoses(S, T, b: Vector3) -> void:
	var p := M.part(S, 2)
	C.shade = 1.0
	var cl := [Color8(176, 40, 34), Color8(44, 86, 160), Color8(26, 27, 30), Color8(26, 27, 30), A.GOLD]
	for i in 5:
		var y := -0.24 + i * 0.12
		var a := Vector3(-0.04, y, 2.95)
		var e := b + Vector3(0, y * 1.3, 0)
		C.hose(p, T, [a, a + Vector3(-0.25, 0, -0.10), a.lerp(e, 0.55) + Vector3(0, y * 0.4, -0.62 - 0.05 * i), e + Vector3(0.18, 0, -0.10), e], 0.026, cl[i], 7)
