extends RefCounted
## Hidden roof gun: a 12.7 mm heavy machine gun on a full ring, worked by a standing Blackline. Stowed pointing back under two flush lids.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("../blackline_study/mastodon.gd")
const K = preload("../blackline_study/veh_kit.gd")
const R = preload("../blackline_study/rig.gd")
const A = preload("atlas_kit.gd")
const GX := 7.40
const FL := 1.68
const RT := 4.36
const HX0 := 5.42      # hatch opening
const HX1 := 8.11
const HW := 0.66
const RR := 0.52       # ring, inside
const RUP := 4.49      # ring height up and stowed
const RDN := 3.46
const TX := 0.90       # gun pivot ahead of the ring's middle
const TZ := 0.46       # gun pivot above the ring
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)

static func lids(S, T, u: float) -> void:
	var o := smoothstep(0.0, 0.35, u) * PI
	for s: float in [-1.0, 1.0]:
		var p := M.part(S, 2)
		var H := M.sub(T, Vector3(0, s * HW, RT + 0.012), 0.0, 0.0, -o * s)      # the lids swing up and over, never down into the bay
		var y0 := minf(0.0, -s * (HW - 0.004))
		var y1 := maxf(0.0, -s * (HW - 0.004))
		L.bx(p, H, HX0 + 0.005, HX1 - 0.005, y0, y1, -0.045, -0.008, A.g(A.GRA), Vector3.ZERO, {"edge": u > 0.02, "t": 3 if u < 0.02 else -1})
		if u < 0.5:
			var i := 0
			while i < 5:      # same ribs as the roof, so the lids vanish into it
				var x := HX0 + i * 0.542
				L.bx(p, H, x + 0.05, x + 0.542 - 0.13, minf(-s * 0.002, -s * 0.656), maxf(-s * 0.002, -s * 0.656), -0.042, 0.0, A.g(A.GRL), Vector3(0.03, 0.03, 0.0), {"edge": false})
				i += 1
		else:      # thrown open: black armoured underside with stiffeners
			C.shade = 0.72
			A.q(p, H, [Vector3(HX0 + 0.02, -s * 0.02, -0.045), Vector3(HX1 - 0.02, -s * 0.02, -0.045), Vector3(HX1 - 0.02, -s * 0.64, -0.045), Vector3(HX0 + 0.02, -s * 0.64, -0.045)], C.TAN.darkened(0.25), -ZU, 0.004)
			for i in 5:
				var x := HX0 + 0.22 + i * 0.54
				L.bx(p, H, x - 0.03, x + 0.03, minf(-s * 0.04, -s * 0.62), maxf(-s * 0.04, -s * 0.62), -0.075, -0.045, C.rp(C.OCHRE))
			for x: float in [HX0 + 0.35, HX1 - 0.35]:
				C.disc(p, H, Vector3(x, -s * 0.33, -0.05), -ZU, 0.05, C.STEEL, 10)
	if u > 0.02:      # rim and dark well
		var q := M.part(S, 1)
		C.shade = 0.72
		for s: float in [-1.0, 1.0]:
			L.bx(q, T, HX0 - 0.03, HX1 + 0.03, minf(s * HW, s * (HW + 0.05)), maxf(s * HW, s * (HW + 0.05)), 4.13, RT + 0.035, C.rp(C.DARK))
		for x: float in [HX0, HX1]:
			L.bx(q, T, x - 0.03, x + 0.03, -HW, HW, 4.13, RT + 0.035, C.rp(C.DARK))
	C.shade = 1.0

static func ring_z(u: float) -> float:
	return lerpf(RDN, RUP, smoothstep(0.30, 0.60, u))
static func yaw_of(a: Dictionary, u: float) -> float:      # it stows pointing back
	return lerpf(PI, float(a.get("gyaw", 0.0)), smoothstep(0.60, 0.75, u)) if u < 1.0 else float(a.get("gyaw", 0.0))

## The robot on the platform, in the gun's own frame (ring middle, ring height = 0). Eye exactly on the sight line, both hands on the grips.
static func gunner_pose(el := 0.0) -> Dictionary:
	var d := Vector3(cos(el), 0, sin(el))
	var up := Vector3(-sin(el), 0, cos(el))
	var p := R.full({"pel": Vector3(-0.05, 0, 1.05), "pyaw": 0.05, "ppitch": -0.14, "cyaw": 0.0, "cpitch": -0.30, "hyaw": 0.0, "hpitch": el * 0.8 - 0.05, "hoff": Vector3(0.03, 0.0, -0.03),
		"fl": Vector3(0.20, -0.17, 0), "fr": Vector3(-0.27, 0.17, 0), "flyaw": -0.08, "fryaw": 0.35, "polel": Vector3(-0.1, -0.75, -0.7), "poler": Vector3(-0.1, 0.75, -0.7), "rifle": false})
	var e: Vector3 = R.eye(p)
	p["_eye"] = e
	return p

static func platform(el := 0.0) -> float:      # platform height that puts the eye on the sight line, for a raised ring
	var e: Vector3 = gunner_pose(el)["_eye"]
	return RUP + TZ + 0.165 - e.z

static func station(S, T, a: Dictionary, u: float) -> void:
	C.shade = 0.80
	var z := ring_z(u)
	var yaw := yaw_of(a, u)
	var p := M.part(S, 2)
	var W := M.sub(T, Vector3(GX, 0, z))
	# carriage arms from the columns to the ring
	for s: float in [-1.0, 1.0]:
		# the carriage stays under the roof edge; a cranked arm reaches up through the hatch to the ring
		L.bx(p, W, 0.42, 0.62, s * 0.70 - 0.08, s * 0.70 + 0.08, -0.58, -0.42, C.rp(C.OCHRE))
		L.beam(p, W, Vector3(0.50, s * 0.66, -0.50), Vector3(0.38, s * 0.52, -0.42), 0.07, 0.10, C.rp(C.PODD))
		L.beam(p, W, Vector3(0.38, s * 0.52, -0.46), Vector3(0.36, s * 0.45, -0.08), 0.07, 0.10, C.rp(C.PODD))
	K.ring(p, W, Vector3.ZERO, ZU, RR + 0.09, -0.12, RR + 0.09, 0.0, C.rp(C.STEEL.darkened(0.2)), false, 32)
	K.ring(p, W, Vector3.ZERO, ZU, RR, -0.12, RR, 0.0, C.rp(C.DARK), true, 32)
	K.ring(p, W, Vector3.ZERO, ZU, RR, 0.0, RR + 0.09, 0.0, C.rp(C.PODD), false, 32)
	for i in 24:
		var t := TAU * i / 24.0
		C.disc(p, W, Vector3(cos(t) * (RR + 0.045), sin(t) * (RR + 0.045), 0.0), ZU, 0.012, C.BLK, 6)
	gun(S, M.sub(W, Vector3.ZERO, yaw), float(a.get("gel", 0.0)) * smoothstep(0.7, 1.0, u))
	# platform on two forks from the same wall columns: nothing stands under it, so the mechanic can fly through
	var h := lerpf(FL + 0.13, platform(float(a.get("gel", 0.0))), smoothstep(0.75, 1.0, u))
	var q := M.part(S, 1)
	L.cylz(q, T, GX, 0, h - 0.05, h, 0.45, C.rp(C.OCHRE), 24, {"edge": false})
	C.disc(q, T, Vector3(GX, 0, h + 0.002), ZU, 0.41, C.DARK, 24)
	for i in 5:
		M.dline(q, T, Vector3(GX - 0.34, -0.28 + i * 0.14, h + 0.004), Vector3(GX + 0.34, -0.28 + i * 0.14, h + 0.004), C.STEEL, ZU)
	for s: float in [-1.0, 1.0]:
		L.bx(q, T, 7.83, 7.97, s * 0.70 - 0.08, s * 0.70 + 0.08, h - 0.10, h + 0.26, C.rp(C.OCHRE))
		L.bx(q, T, 7.08, 7.92, s * 0.28 - 0.035, s * 0.28 + 0.035, h - 0.11, h - 0.05, C.rp(C.PODD))
	L.bx(q, T, 7.86, 7.94, -0.70, 0.70, h - 0.11, h - 0.02, C.rp(C.PODD))
	C.shade = 1.0

## Gun on its cradle. T = ring middle, x = the way it points.
static func gun(S, T, el: float) -> void:
	C.shade = 0.66
	var p := M.part(S, 3)
	var gc := Color8(62, 65, 71)
	for s: float in [-1.0, 1.0]:      # cradle: two raked arms off the ring
		L.beam(p, T, Vector3(RR + 0.04, s * 0.20, 0.0), Vector3(TX, s * 0.115, TZ - 0.02), 0.045, 0.09, C.rp(C.PODD))
		L.rod(p, T, Vector3(TX, s * 0.09, TZ), Vector3(TX, s * 0.155, TZ), 0.045, C.rp(C.STEEL), 14)
	L.bx(p, T, RR - 0.02, RR + 0.14, -0.27, 0.27, 0.0, 0.05, C.rp(gc))
	C.spring(S, T, Vector3(RR + 0.10, 0.0, 0.05), Vector3(TX + 0.10, 0.0, TZ - 0.09), 0.032, C.STEEL)
	var E := M.sub(T, Vector3(TX, 0, TZ), 0.0, el)
	var q := M.part(S, 4)
	L.bx(q, E, -0.33, 0.30, -0.068, 0.068, -0.075, 0.070, C.rp(gc.lightened(0.06)), Vector3(0.02, 0.0, 0.015))      # receiver
	L.bx(q, E, -0.20, 0.14, -0.060, 0.060, 0.070, 0.098, C.rp(gc), Vector3(0.03, 0.02, 0.015))      # feed cover
	L.bx(q, E, -0.36, -0.33, -0.085, 0.085, -0.080, 0.075, C.rp(C.DARK))      # back plate
	for s: float in [-1.0, 1.0]:      # spade grips
		var y := s * 0.105
		L.rod(q, E, Vector3(-0.345, s * 0.07, 0.058), Vector3(-0.445, y, 0.058), 0.012, C.rp(C.STEEL), 7)
		L.rod(q, E, Vector3(-0.345, s * 0.07, -0.070), Vector3(-0.445, y, -0.070), 0.012, C.rp(C.STEEL), 7)
		L.rod(q, E, Vector3(-0.445, y, -0.080), Vector3(-0.445, y, 0.068), 0.019, C.rp(C.BLK.lightened(0.08)), 9)
	L.bx(q, E, -0.40, -0.36, -0.045, 0.045, -0.02, 0.02, C.rp(C.STEEL))      # trigger
	# barrel: sleeve with cooling slots, heavy barrel, brake
	L.rod(q, E, Vector3(0.30, 0, 0), Vector3(0.62, 0, 0), 0.047, C.rp(gc), 14)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			C.disc(q, E, Vector3(0.36 + i * 0.065, s * 0.046, 0.012), Vector3(0, s, 0.2), 0.016, C.BLK, 8)
		C.disc(q, E, Vector3(0.36 + i * 0.065, 0, 0.047), ZU, 0.016, C.BLK, 8)
	L.rod(q, E, Vector3(0.60, 0, 0), Vector3(0.86, 0, 0), 0.030, C.rp(C.STEEL.darkened(0.35)), 12)
	L.rod(q, E, Vector3(0.84, 0, 0), Vector3(1.00, 0, 0), 0.043, C.rp(C.BLK.lightened(0.12)), 12)
	for i in 2:
		for s: float in [-1.0, 1.0]:
			C.disc(q, E, Vector3(0.885 + i * 0.06, s * 0.043, 0), Vector3(0, s, 0), 0.018, C.BLK, 8)
	C.disc(q, E, Vector3(1.003, 0, 0), XU, 0.020, C.BLK, 10)
	# sight straight above the bore, red lens
	L.bx(q, E, -0.20, -0.02, -0.035, 0.035, 0.098, 0.122, C.rp(C.DARK))
	for s: float in [-1.0, 1.0]:
		L.bx(q, E, -0.16, -0.06, minf(s * 0.034, s * 0.044), maxf(s * 0.034, s * 0.044), 0.12, 0.205, C.rp(C.PODD))
	L.bx(q, E, -0.16, -0.06, -0.044, 0.044, 0.200, 0.212, C.rp(C.PODD))
	C.disc(q, E, Vector3(-0.055, 0, 0.160), XU, 0.030, C.rl(), 12)
	# belt box on the left, belt over the edge, case chute on the right
	L.bx(q, E, -0.22, 0.12, -0.33, -0.12, -0.21, 0.02, C.rp(Color8(74, 80, 74)), Vector3(0.01, 0.01, 0.01))
	L.bx(q, E, -0.16, 0.06, -0.12, -0.06, -0.10, -0.06, C.rp(C.OCHRE))
	for i in 7:
		var t := i / 6.0
		var c := Vector3(-0.02, lerpf(-0.21, -0.06, t), 0.03 + sin(t * PI) * 0.055 + t * 0.03)
		L.rod(q, E, c + Vector3(-0.07, 0, 0), c + Vector3(0.05, 0, 0), 0.011, C.rp(Color8(168, 128, 62)), 6)
		L.rod(q, E, c + Vector3(0.05, 0, 0), c + Vector3(0.085, 0, 0), 0.007, C.rp(Color8(150, 96, 60)), 6)
	# shield: two raked plates with a gap for barrel and sight
	for s: float in [-1.0, 1.0]:
		var x0 := TX + 0.36
		C.plate(S, T, [Vector3(x0, s * 0.085, 0.10), Vector3(x0 - 0.20, s * 0.56, 0.10), Vector3(x0 - 0.2406, s * 0.56, 0.62), Vector3(x0 - 0.1911, s * 0.42, 0.74), Vector3(x0 - 0.05, s * 0.085, 0.74)], 0.022, C.CREAM, true, Vector3(1, s * 0.4, 0), true, 0.5)
		var g := M.part(S, 3)
		L.beam(g, T, Vector3(RR + 0.06, s * 0.24, 0.02), Vector3(x0 - 0.10, s * 0.30, 0.24), 0.035, 0.05, C.rp(C.OCHRE))
	var g := M.part(S, 3)
	L.bx(g, T, TX + 0.30, TX + 0.35, -0.10, 0.10, 0.10, TZ - 0.07, C.rp(C.CREAM))
	C.shade = 1.0

## The gunner's full pose and where to stand: call with the same a as the trailer.
static func gunner(T: Dictionary, a: Dictionary) -> Dictionary:
	var el := float(a.get("gel", 0.0))
	var p := gunner_pose(el)
	var e: Vector3 = p["_eye"]
	p.erase("_eye")
	var h := platform(el)
	var yaw := float(a.get("gyaw", 0.0))
	# gun frame relative to the robot's own origin (platform middle)
	var piv := Vector3(TX, 0, RUP + TZ - h)
	var d := Vector3(cos(el), 0, sin(el))
	var up := Vector3(-sin(el), 0, cos(el))
	p["pel"] = (p.pel as Vector3) + Vector3(0, -e.y, 0)      # eye on the middle line
	p["fl"] = (p.fl as Vector3) + Vector3(0, -e.y * 0.5, 0)
	p["fr"] = (p.fr as Vector3) + Vector3(0, -e.y * 0.5, 0)
	for k in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var g := piv + d * -0.445 + Vector3(0, s * 0.105, 0) + up * -0.005
		p[k + "h"] = {"p": g - d * 0.085 + Vector3(0, s * 0.034, 0), "x": (d + Vector3(0, -s * 0.05, -0.05)).normalized(), "z": Vector3(0, s, 0), "curl": 0.95}
	p["root"] = Transform3D(Basis(ZU, yaw), Vector3(GX, 0, h) + (T.get("off", Vector3.ZERO) as Vector3))
	return p
