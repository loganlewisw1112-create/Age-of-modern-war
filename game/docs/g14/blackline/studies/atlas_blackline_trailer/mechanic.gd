extends RefCounted
## Hover mechanic: a flat black slab, 0.66 x 0.84 x 0.12 m, that sits flush in the trailer wall. Out of its dock, four shrouded fans and two tool arms unfold.
## Frame: origin at the middle of its back, x = out from the wall (the side with the eye), y right, z up.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("../blackline_study/mastodon.gd")
const K = preload("../blackline_study/veh_kit.gd")
const B = preload("../blackline_study/blackline_model.gd")
const A = preload("atlas_kit.gd")
const HW := 0.33
const HH := 0.42
const TH := 0.12
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)

static func _oct(w: float, h: float, c: float, x: float) -> Array:
	return [Vector3(x, -w + c, -h), Vector3(x, w - c, -h), Vector3(x, w, -h + c), Vector3(x, w, h - c), Vector3(x, w - c, h), Vector3(x, -w + c, h), Vector3(x, -w, h - c), Vector3(x, -w, -h + c)]

## The dock: a shaped pocket in the wall with rails, contacts and one status lamp.
static func recess(S, F: Dictionary) -> void:
	C.shade = 0.80
	var p := M.part(S, 0)
	var o := _oct(HW + 0.10, HH + 0.10, 0.12, 0.10)
	var i := _oct(HW + 0.015, HH + 0.015, 0.09, 0.10)
	for k in 8:      # raised collar round the pocket
		var j := (k + 1) % 8
		M.prism(p, F, [o[k], o[j], i[j], i[k]], Vector3(-0.10, 0, 0), C.rp(Color8(66, 71, 78)), {"edge": true})
	M.dpoly(p, F, _oct(HW + 0.015, HH + 0.015, 0.09, 0.006), C.BLK, XU)
	for s: float in [-1.0, 1.0]:
		L.bx(p, F, 0.0, 0.03, s * 0.20 - 0.02, s * 0.20 + 0.02, -0.34, 0.34, C.rp(C.OCHRE))
		for z: float in [-0.10, 0.0, 0.10]:
			C.disc(p, F, Vector3(0.02, s * 0.06, z), XU, 0.020, Color8(176, 150, 96), 10)
	A.q(p, F, [Vector3(0.10, -0.05, HH + 0.045), Vector3(0.10, 0.05, HH + 0.045), Vector3(0.10, 0.05, HH + 0.070), Vector3(0.10, -0.05, HH + 0.070)], Color8(150, 196, 206), XU)
	C.shade = 1.0

## Folding arm in the pocket: pushes the slab r metres out from the wall, clear of the docked robots, before the fans open.
static func launch(S, F: Dictionary, r: float) -> void:
	if r < 0.03:
		return
	C.shade = 0.80
	var p := M.part(S, 1)
	var n := 4
	var a := r / n
	var h := sqrt(maxf(0.0, 0.32 * 0.32 - a * a)) * 0.5
	for i in n:
		for e: float in [-1.0, 1.0]:
			var y := e * 0.030
			L.beam(p, F, Vector3(i * a, y, -e * h), Vector3((i + 1) * a, y, e * h), 0.022, 0.036, C.rp(C.PODD if e > 0.0 else C.OCHRE))
			L.rod(p, F, Vector3((i + 1) * a, -0.048, e * h), Vector3((i + 1) * a, 0.048, e * h), 0.016, C.rp(C.STEEL), 8)
		L.rod(p, F, Vector3((i + 0.5) * a, -0.048, 0), Vector3((i + 0.5) * a, 0.048, 0), 0.016, C.rp(C.STEEL), 8)
	L.bx(p, F, r - 0.025, r, -0.07, 0.07, -0.19, 0.19, C.rp(C.DARK))      # latch plate on the slab's back
	C.shade = 1.0

## u 0 = folded flat, 1 = working. tl / tr = where the left and right tool tips go (own frame). spin = blade angle.
static func mechanic(S, F: Dictionary, u: float, tl := Vector3(0.52, -0.10, -0.16), tr := Vector3(0.52, 0.12, -0.10), spin := 0.0, arms := 1.0, tuck := 0.0) -> void:
	C.shade = 0.66
	var p := M.part(S, 2)
	var body := Color8(50, 52, 57)
	M.prism(p, F, _oct(HW, HH, 0.085, TH - 0.02), Vector3(-(TH - 0.02), 0, 0), C.rp(body))
	M.prism(p, F, _oct(HW - 0.03, HH - 0.03, 0.075, TH), Vector3(-0.02, 0, 0), C.rp(body.lightened(0.05)))
	var q := M.part(S, 3)
	# face: brow plate, the one red eye, seams
	M.prism(q, F, [Vector3(TH + 0.025, -0.15, 0.10), Vector3(TH + 0.025, 0.15, 0.10), Vector3(TH + 0.025, 0.19, 0.20), Vector3(TH + 0.025, 0.12, 0.30), Vector3(TH + 0.025, -0.12, 0.30), Vector3(TH + 0.025, -0.19, 0.20)], Vector3(-0.03, 0, 0), C.rp(C.CREAM))
	C.disc(q, F, Vector3(TH + 0.027, 0, 0.20), XU, 0.066, C.BLK, 20)
	C.disc(q, F, Vector3(TH + 0.031, 0, 0.20), XU, 0.040, C.rl(), 18)
	C.disc(q, F, Vector3(TH + 0.034, 0.010, 0.213), XU, 0.014, B.HOT, 10)
	for s: float in [-1.0, 1.0]:
		C.rivets(q, F, Vector3(TH, s * 0.27, -0.33), Vector3(TH, s * 0.27, 0.33), XU, 0.13, 0.009)
	K.vent(q, F, Vector3(TH + 0.002, 0, -0.33), Vector3(0, 0.12, 0), Vector3(0, 0, 0.035), XU, 3)
	# four shrouded fans: flat on the slab when folded, level when working
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			_fan(S, F, s, e, u, spin, tuck)
	for s: float in [-1.0, 1.0]:
		_arm(S, F, s, minf(u, arms), tl if s < 0.0 else tr)
	C.shade = 1.0

static func _fan(S, F, s: float, e: float, u: float, spin: float, tuck := 0.0) -> void:
	var r := 0.145
	var z := 0.17 if e > 0.0 else -0.17
	var c0 := Vector3(TH + 0.004, s * 0.168, z - 0.02 if e < 0.0 else z - 0.06)
	# each fan swings on its own hinge pin: out beside the slab, or tucked in front of and behind it for tight gaps
	var th := lerpf(0.86, -0.40, tuck)
	var c1 := Vector3(TH * 0.5 + e * cos(th) * 0.29, s * (HW - 0.02 + sin(th) * 0.29), 0.10)
	if u < 0.5:      # folded: a flush round cover
		var p := M.part(S, 3)
		if e < 0.0:
			K.ring(p, F, Vector3(TH, s * 0.165, -0.09), XU, r * 0.86, 0.004, r, 0.004, C.rp(C.CREAM), false, 24)
			for i in 5:
				M.dline(p, F, Vector3(TH + 0.006, s * 0.165 - 0.10, -0.09 - 0.08 + i * 0.04), Vector3(TH + 0.006, s * 0.165 + 0.10, -0.09 - 0.08 + i * 0.04), Color8(70, 74, 81), XU)
		return
	var p := M.part(S, 3)
	var h := Vector3(TH * 0.5, s * (HW - 0.02), 0.10)
	var d := (c1 - h).normalized()
	L.beam(p, F, h, c1 - d * r, 0.035, 0.045, C.rp(C.PODD))
	L.rod(p, F, h - ZU * 0.05, h + ZU * 0.05, 0.030, C.rp(C.STEEL), 10)
	K.ring(p, F, c1, ZU, r + 0.018, -0.045, r + 0.018, 0.045, C.rp(C.CREAM), false, 26)
	K.ring(p, F, c1, ZU, r, -0.045, r, 0.045, C.rp(C.DARK), true, 26)
	K.ring(p, F, c1, ZU, r, 0.045, r + 0.018, 0.045, C.rp(C.PODD), false, 26)
	C.disc(p, F, c1 - ZU * 0.02, ZU, r, Color(0.06, 0.065, 0.075, 0.80), 24)
	for i in 5:
		var t := spin * e * s + TAU * i / 5.0
		M.dpoly(p, F, [c1 + Vector3(cos(t), sin(t), 0) * 0.03, c1 + Vector3(cos(t + 0.10), sin(t + 0.10), 0) * r * 0.95, c1 + Vector3(cos(t + 0.55), sin(t + 0.55), 0) * r * 0.92], Color(0.30, 0.32, 0.36, 0.85), ZU)
	L.rod(p, F, c1 - ZU * 0.04, c1 + ZU * 0.02, 0.030, C.rp(C.STEEL.darkened(0.2)), 10)
	for a: float in [0.0, PI / 2]:
		L.rod(p, F, c1 + Vector3(cos(a), sin(a), 0) * r - ZU * 0.03, c1 - Vector3(cos(a), sin(a), 0) * r - ZU * 0.03, 0.007, C.rp(C.STEEL), 5)

static func _arm(S, F, s: float, u: float, tip: Vector3) -> void:
	var p := M.part(S, 4)
	if u < 0.5:      # folded into two slots at the bottom of the slab
		L.beam(p, F, Vector3(TH + 0.010, s * 0.285, 0.24), Vector3(TH + 0.010, s * 0.285, -0.24), 0.045, 0.030, C.rp(C.PODD))
		return
	var a := Vector3(TH - 0.01, s * 0.22, -0.24)
	var w := 0.12      # wrist to tool tip
	var fd := (tip - a).normalized()
	var wr := tip - fd * w
	var r: Array = B.ik(a, wr, 0.30, 0.30, Vector3(-0.15, s * 0.5, -0.9))
	var k: Vector3 = r[0]
	var e: Vector3 = r[1]
	L.rod(p, F, a - Vector3(0, 0.045, 0), a + Vector3(0, 0.045, 0), 0.042, C.rp(C.STEEL), 12)
	L.beam(p, F, a, k, 0.042, 0.055, C.rp(C.CREAM.lightened(0.05)))
	L.rod(p, F, k - Vector3(0, 0.035, 0), k + Vector3(0, 0.035, 0), 0.034, C.rp(C.STEEL), 12)
	L.beam(p, F, k, e, 0.034, 0.042, C.rp(C.PODD))
	L.rod(p, F, a + Vector3(0.02, 0, 0.03), k.lerp(e, 0.3), 0.009, C.rp(C.STEEL), 5)
	C.ball(p, F, e, Vector3(0.028, 0.028, 0.028), C.STEEL, 10)
	var d := (tip - e).normalized()
	var v := d.cross(ZU).normalized()
	if s > 0.0:      # fine welding torch with a cable
		L.rod(p, F, e, e + d * 0.07, 0.017, C.rp(C.DARK.lightened(0.1)), 10)
		L.rod(p, F, e + d * 0.07, tip - d * 0.012, 0.008, C.rp(Color8(176, 120, 70)), 8)
		C.hose(p, F, [e + d * 0.02, e - d * 0.06 + ZU * 0.05, k + ZU * 0.05, a + ZU * 0.06], 0.008, C.BLK, 5)
	else:            # two-finger gripper
		L.bx(p, M.sub(F, e + d * 0.035), -0.018, 0.018, -0.032, 0.032, -0.016, 0.016, C.rp(C.STEEL.darkened(0.2)))
		for g: float in [-1.0, 1.0]:
			L.beam(p, F, e + d * 0.04 + v * g * 0.026, tip + v * g * 0.016, 0.012, 0.020, C.rp(C.OCHRE))
