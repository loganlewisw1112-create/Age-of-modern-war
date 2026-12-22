## G13 concept model: UGV-R Courser, Human A fast wheeled raider / escort robot (owner interview 2026-12-19).
## Metres; x forward, y right, z up. Same mesh library and part keys as the REBUILD12 lanes:
##   D (metres travelled, wheels turn by D / r), steer / turn, bump, rec / flash / smoke (25 mm pair),
##   atf (ATGM launch 0..1), elev, scan, sway, t, exh, damaged, hk (2 = hi-def detail).
## Courser keys: hunch 0..1 (drops ride height to fire from cover), mast 0..1 (telescoping sensor mast),
##   drone 0/1 (upgrade 1: rear quad-drone launcher), lch 0..1 (launch: lid opens, drone climbs out),
##   dozer 0/1 (upgrade 2: wedge nose).
## Size: 3.2 m long, 1.9 m over the tyres, 1.6 m to the turret roof; under the 3.5 m UGV cap (I14).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const X = preload("res://tools/art/g12_rb_xwheel_models.gd")

const OLIVE := Color8(96, 102, 80)
const OLIVE_D := Color8(66, 70, 56)
const OLIVE_L := Color8(114, 119, 98)
const DARK := Color8(30, 32, 30)
const GUN := Color8(40, 42, 42)
const STEEL := Color8(132, 136, 134)
const STEEL_D := Color8(70, 74, 72)
const TEAM := Color8(200, 40, 40)
const LENS := Color8(110, 196, 228)
const GLASS := Color8(60, 90, 110)
const LAMP := Color8(234, 222, 160)
const RED := Color8(170, 40, 34)
const HAZ := Color8(196, 160, 60)

const SCALE := 1.15     # drawn at 1.15 of the model (owner 2026-12-19: "slightly bigger"); UNITS "scale"
const RAKE := -0.045    # nose-down rake (rad): front sits lower than the tail
const SPRING := Color8(176, 128, 44)
const WR := 0.45        # tyre radius
const WW := 0.32        # tyre width
const YT := 0.94        # half track (hub plane)
const AX := [1.05, -1.05]


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func courser(S: Array, T: Dictionary, a := {}) -> void:
	var hd := X._hd(a)
	var hu := clampf(_f(a, "hunch"), 0.0, 1.0)
	var drop := 0.2 * hu
	var zf := 0.62 - drop                       # frame height the arms meet
	_susp(S, T, a, hd, zf, drop)
	var Tb := X._body(T, a, 0.7)
	Tb = M.sub(Tb, Vector3(0, 0, -drop))
	Tb = X._piv(Tb, Vector3(-1.05, 0, 0.6), 0.0, RAKE * (1.0 + 0.6 * hu))
	_hull(S, Tb, a, hd)
	_fenders(S, Tb, a, hd)
	_face(S, Tb, a, hd)
	if _f(a, "dozer") > 0.0:
		_dozer(S, Tb, a, hd)
	if _f(a, "drone") > 0.0:
		_launcher(S, Tb, a, hd)
	_turret(S, Tb, a, hd)
	_mast(S, Tb, a, hd)
	if a.has("exh"):
		X._puff(M.part(S, 2), Tb, Vector3(-1.62, 0.42, 0.62), _f(a, "exh"))
	X._dmg(S, Tb, a, [[Vector3(0.6, 0.66, 0.72), Vector3(0, 1, 0), 0.22], [Vector3(-0.9, -0.2, 0.95), Vector3(0, 0, 1), 0.25]],
		Vector3(-1.3, 0.0, 0.95), [])


## Long-travel double-wishbone corners: tyre on its upright, upper and lower A-arms to the frame, a yellow coil-over
## to a tower on the hull side, bump stop. Each corner rides its own travel (bump) while moving; hunch compresses all four.
static func _susp(S: Array, T: Dictionary, a: Dictionary, hd: bool, zf: float, drop: float) -> void:
	var D := _f(a, "D")
	var mv := X._moving(a)
	var tn := _f(a, "turn")
	for j in AX.size():
		var x := float(AX[j])
		for s: float in [-1.0, 1.0]:
			var bz := _f(a, "bump", 0.045) * sin(x * 2.3 + D * 2.9 + s * 1.1) if mv else 0.0
			var st := _f(a, "steer") * 0.55 if j == 0 else 0.0
			var spin := -(D * (1.0 - 0.12 * tn * s)) / WR
			X._wheel(S, T, x, s * YT, WR, WW, st, spin, bz, Color8(58, 62, 54), hd)
			var am := M.part(S, 0)
			var yu := s * (YT - WW * 0.5 - 0.07)                      # upright, inboard of the rim
			var lo := Vector3(x, yu, WR + bz - 0.13)
			var hi := Vector3(x, yu, WR + bz + 0.14)
			var arm := L.rp(STEEL_D)
			L.rod(am, T, lo, hi, 0.045, L.rp(GUN), 4)                    # upright
			for dx: float in [-0.24, 0.24]:
				L.rod(am, T, Vector3(x + dx, s * 0.44, zf - 0.16 - drop * 0.3), lo, 0.035, arm, 4)   # lower A-arm
				L.rod(am, T, Vector3(x + dx * 0.7, s * 0.5, zf + 0.12 - drop * 0.6), hi, 0.03, arm, 4)  # upper A-arm
			# coil-over from the lower arm to the tower
			var b0 := lo.lerp(Vector3(x, s * 0.44, zf - 0.16), 0.3) + Vector3(0, 0, 0.03)
			var b1 := Vector3(x - 0.04, s * 0.56, zf + 0.5 - drop)
			L.rod(am, T, b0, b1, 0.03, L.rp(STEEL), 4)                                     # damper shaft
			var ax := (b1 - b0)
			var pr := ax.cross(Vector3(1, 0, 0)).normalized() * 0.075
			var n := 8
			var prev := b0 + ax * 0.12
			for i in n + 1:
				var t := 0.12 + 0.76 * float(i) / float(n)
				var q := b0 + ax * t + pr * (1.0 if i % 2 == 0 else -1.0)
				if i > 0:
					M.dline(am, T, prev, q, SPRING, Vector3(0, s, 0))
				prev = q
			L.cylz(am, T, b1.x, b1.y, b1.z - 0.02, b1.z + 0.05, 0.07, L.rp(OLIVE_D), 6)          # tower cap
			if hd:
				L.rod(am, T, b0 + ax * 0.05, b0 + ax * 0.32, 0.05, L.rp(SPRING.darkened(0.25)), 5)  # damper body


## Mean face: narrow slit lamps under a brow, armoured skid plate, push bar stubs.
static func _face(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, Tb, 1.36, 1.78, -0.42, 0.42, 0.26, 0.42, L.rp(STEEL_D), Vector3(0.14, 0.0, 0.04))      # skid plate
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0.6, s * 0.25, 0.75)
		M.dpoly(pt, Tb, [Vector3(1.4, s * 0.1, 0.81), Vector3(1.48, s * 0.4, 0.765), Vector3(1.5, s * 0.4, 0.745), Vector3(1.42, s * 0.12, 0.79)], LAMP, nl)
		M.dpoly(pt, Tb, [Vector3(1.36, s * 0.08, 0.83), Vector3(1.46, s * 0.42, 0.79), Vector3(1.41, s * 0.42, 0.81), Vector3(1.31, s * 0.08, 0.85)], DARK, nl)  # brow
		L.bx(pt, Tb, 1.6, 1.8, s * 0.3 - 0.05, s * 0.3 + 0.05, 0.42, 0.6, L.rp(GUN), Vector3(0.06, 0.0, 0.0))   # push-bar stubs
	if hd:
		M.dline(pt, Tb, Vector3(1.75, -0.36, 0.43), Vector3(1.75, 0.36, 0.43), STEEL, Vector3(1, 0, 0.3))


## Faceted monocoque: steep glacis, sides tucked in under a chined sponson line, flat deck, raked tail.
static func _hull(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 1)
	var sec := func(w0: float, w1: float, w2: float, z0: float, z1: float, z2: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-w0, z0), Vector2(w0, z0), Vector2(w1, z1), Vector2(w2, z2), Vector2(-w2, z2), Vector2(-w1, z1)])
	M.loft(pt, Tb, [
		[-1.6, sec.call(0.4, 0.5, 0.44, 0.44, 0.62, 0.84)],
		[-1.32, sec.call(0.5, 0.66, 0.58, 0.38, 0.62, 0.94)],
		[1.05, sec.call(0.5, 0.66, 0.58, 0.38, 0.62, 0.94)],
		[1.62, sec.call(0.36, 0.46, 0.34, 0.44, 0.6, 0.72)]], L.rp(OLIVE), {"mats": {}})
	# deck plates and panel seams
	var nz := Vector3(0, 0, 1)
	M.dline(pt, Tb, Vector3(1.05, -0.54, 0.945), Vector3(1.05, 0.54, 0.945), OLIVE_D, nz)
	M.dline(pt, Tb, Vector3(-0.85, -0.54, 0.945), Vector3(-0.85, 0.54, 0.945), OLIVE_D, nz)
	# engine / battery deck: louvres at the rear
	for i in 6:
		var x := -1.2 + 0.06 * i
		M.dline(pt, Tb, Vector3(x, -0.38, 0.945), Vector3(x, 0.38, 0.945), DARK, nz)
	# team plates: both flanks, nose and tail
	for s: float in [-1.0, 1.0]:
		var yy := s * 0.665
		M.dpoly(pt, Tb, [Vector3(-0.55, yy, 0.66), Vector3(0.55, yy, 0.66), Vector3(0.55, s * 0.635, 0.82), Vector3(-0.55, s * 0.635, 0.82)],
			TEAM, Vector3(0, s, 0.3), true)
		M.dpx(pt, Tb, Vector3(1.6, s * 0.3, 0.66), LAMP, Vector3(1, 0, 0))                 # head lamps
		M.dpx(pt, Tb, Vector3(-1.6, s * 0.36, 0.7), RED, Vector3(-1, 0, 0))              # tail lamps
		M.dpx(pt, Tb, Vector3(1.63, s * 0.22, 0.5), STEEL, Vector3(1, 0, 0))             # tow eyes
	M.dpoly(pt, Tb, [Vector3(1.6, -0.2, 0.62), Vector3(1.6, 0.2, 0.62), Vector3(1.6, 0.2, 0.7), Vector3(1.6, -0.2, 0.7)], TEAM, Vector3(1, 0, 0.4), true)
	M.dpoly(pt, Tb, [Vector3(-1.6, -0.24, 0.64), Vector3(-1.6, 0.24, 0.64), Vector3(-1.6, 0.24, 0.76), Vector3(-1.6, -0.24, 0.76)], TEAM, Vector3(-1, 0, 0.3), true)
	# drive cameras on the glacis corners
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, 1.2, 1.32, s * 0.44 - 0.05, s * 0.44 + 0.05, 0.9, 0.99, L.rp(DARK))
		M.dpx(pt, Tb, Vector3(1.33, s * 0.44, 0.95), LENS, Vector3(1, 0, 0))
	# whip antennas at the rear corners
	var sw := 0.06 * _f(a, "sway") + (0.05 * sin(_f(a, "D") * 4.0) if X._moving(a) else 0.0)
	for s: float in [-1.0, 1.0]:
		var b := Vector3(-1.45, s * 0.5, 0.86)
		M.dline(pt, Tb, b, b + Vector3(-0.12 - sw, 0.0, 0.95), Color8(40, 42, 40), Vector3(1, 0, 0))
	if hd:
		for i in 8:
			M.dpx(pt, Tb, Vector3(lerpf(-1.25, 1.0, i / 7.0), 0.5, 0.945), STEEL, nz)
			M.dpx(pt, Tb, Vector3(lerpf(-1.25, 1.0, i / 7.0), -0.5, 0.945), STEEL, nz)
		L.bx(pt, Tb, -0.8, -0.45, -0.5, -0.36, 0.94, 1.02, L.rp(OLIVE_D))                     # tool / tow-cable box
		L.bx(pt, Tb, 0.75, 0.98, 0.32, 0.5, 0.94, 1.0, L.rp(OLIVE_D))                       # radio box


## Angular fenders over each wheel, with mud flaps.
static func _fenders(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 1)
	for x: float in AX:
		for s: float in [-1.0, 1.0]:
			var y0 := s * 0.6
			var y1 := s * 1.14
			# top plate, raked front and back edges
			M.prism(pt, Tb, [Vector3(x - 0.34, y0, 0.97), Vector3(x + 0.34, y0, 0.97), Vector3(x + 0.26, y1, 0.95), Vector3(x - 0.26, y1, 0.95)],
				Vector3(0, 0, -0.05), L.rp(OLIVE_D))
			# outer flare lip, angled down and out
			M.prism(pt, Tb, [Vector3(x - 0.26, y1, 0.95), Vector3(x + 0.26, y1, 0.95), Vector3(x + 0.2, y1 + s * 0.04, 0.84), Vector3(x - 0.2, y1 + s * 0.04, 0.84)],
				Vector3(0, -s * 0.03, 0), L.rp(OLIVE))
			if hd:
				M.dline(pt, Tb, Vector3(x - 0.25, y1 + s * 0.01, 0.94), Vector3(x + 0.25, y1 + s * 0.01, 0.94), OLIVE_L, Vector3(0, s, 0.4))
				M.dpx(pt, Tb, Vector3(x, y1 + s * 0.03, 0.88), STEEL, Vector3(0, s, 0))


## Upgrade 2: wedge dozer nose on two push arms, hazard-striped edge.
static func _dozer(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 1)
	var ram := L.rp(OLIVE_D)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Tb, Vector3(1.45, s * 0.3, 0.5), Vector3(1.86, s * 0.4, 0.42), 0.05, L.rp(STEEL_D), 5)
	M.face(pt, Tb, [Vector3(2.08, 0.0, 0.12), Vector3(1.84, -0.82, 0.14), Vector3(1.8, -0.82, 0.58), Vector3(2.0, 0.0, 0.62)], Vector3(1.6, 0, 0.45), ram)
	M.face(pt, Tb, [Vector3(2.08, 0.0, 0.12), Vector3(1.84, 0.82, 0.14), Vector3(1.8, 0.82, 0.58), Vector3(2.0, 0.0, 0.62)], Vector3(1.6, 0, 0.45), ram)
	for s: float in [-1.0, 1.0]:
		M.face(pt, Tb, [Vector3(2.0, 0.0, 0.62), Vector3(1.8, s * 0.82, 0.58), Vector3(1.72, s * 0.82, 0.58), Vector3(1.92, 0.0, 0.62)], Vector3(1.6, 0, 0.45), L.rp(OLIVE))
		for i in 4:
			var t0 := i / 4.0
			var t1 := (i + 0.5) / 4.0
			var p0 := Vector3(2.08, 0.0, 0.12).lerp(Vector3(1.84, s * 0.82, 0.14), t0) + Vector3(0.005, 0, 0.0)
			var p1 := Vector3(2.08, 0.0, 0.12).lerp(Vector3(1.84, s * 0.82, 0.14), t1) + Vector3(0.005, 0, 0.0)
			M.dpoly(pt, Tb, [p0, p1, p1 + Vector3(-0.01, 0, 0.09), p0 + Vector3(-0.01, 0, 0.09)], HAZ, Vector3(1, s * 0.3, 0))
	if hd:
		M.dline(pt, Tb, Vector3(2.03, 0.0, 0.4), Vector3(1.83, -0.8, 0.4), STEEL, Vector3(1, -0.3, 0))
		M.dline(pt, Tb, Vector3(2.03, 0.0, 0.4), Vector3(1.83, 0.8, 0.4), STEEL, Vector3(1, 0.3, 0))


## Upgrade 1: rear quad-drone launcher box; lch opens the lid and a spotter quad climbs out with its rotors turning.
static func _launcher(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 2)
	var x0 := -1.5
	var x1 := -0.95
	var z0 := 0.94
	var z1 := 1.22
	L.bx(pt, Tb, x0, x1, -0.42, 0.42, z0, z1, L.rp(OLIVE_D), Vector3(0.0, 0.0, 0.02))
	var lch := clampf(_f(a, "lch"), 0.0, 1.0)
	var op := clampf(lch * 2.0, 0.0, 1.0) * 1.9                                     # lid hinges at the rear edge
	var hz := Vector3(x0, 0.0, z1)
	var lid: Array = []
	for p: Vector3 in [Vector3(0, -0.42, 0), Vector3(x1 - x0, -0.42, 0), Vector3(x1 - x0, 0.42, 0), Vector3(0, 0.42, 0)]:
		lid.append(hz + Vector3(p.x * cos(op), p.y, p.x * sin(op) + 0.01))
	M.dpoly(pt, Tb, lid, OLIVE, Vector3(-sin(op), 0, cos(op)))
	M.dline(pt, Tb, lid[1], lid[2], DARK, Vector3(-sin(op), 0, cos(op)))
	if op < 0.2:
		M.dpoly(pt, Tb, [Vector3(-1.3, -0.12, z1 + 0.012), Vector3(-1.15, -0.12, z1 + 0.012), Vector3(-1.15, 0.12, z1 + 0.012), Vector3(-1.3, 0.12, z1 + 0.012)], TEAM, Vector3(0, 0, 1), true)
	if lch > 0.15 and _f(a, "dout") == 0.0:
		var up := clampf((lch - 0.3) / 0.7, 0.0, 1.0)
		var c := Vector3((x0 + x1) * 0.5, 0.0, z0 + 0.12 + 1.2 * up * up)
		_quad(S, Tb, c, _f(a, "t") * 40.0 + lch * 60.0, hd)


static func _quad(S: Array, Tb: Dictionary, c: Vector3, ph: float, hd: bool) -> void:
	var pt := M.part(S, 3)
	L.bx(pt, Tb, c.x - 0.12, c.x + 0.12, c.y - 0.08, c.y + 0.08, c.z - 0.04, c.z + 0.05, L.rp(DARK))
	M.dpx(pt, Tb, c + Vector3(0.125, 0, 0.0), LENS, Vector3(1, 0, 0))
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var arm := c + Vector3(cos(t) * 0.22, sin(t) * 0.22, 0.03)
		L.rod(pt, Tb, c + Vector3(0, 0, 0.02), arm, 0.015, L.rp(GUN), 4)
		var r := 0.1
		var q := ph + i
		M.dline(pt, Tb, arm + Vector3(cos(q) * r, sin(q) * r, 0.02), arm - Vector3(cos(q) * r, sin(q) * r, -0.02), Color8(150, 150, 146), Vector3(0, 0, 1))


## Compact remote turret: twin 25 mm autocannon on a common cradle, sight head, 2-tube ATGM pod on the left trunnion.
static func _turret(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var tu := M.part(S, 2)
	var Tt := X._piv(Tb, Vector3(-0.1, 0, 0.94), _f(a, "scan"))
	L.cylz(tu, Tt, -0.1, 0.0, 0.94, 1.02, 0.42, L.rp(OLIVE_D), 12)                         # ring
	# faceted turret body
	M.loft(tu, Tt, [
		[-0.62, PackedVector2Array([Vector2(-0.34, 1.0), Vector2(0.34, 1.0), Vector2(0.3, 1.3), Vector2(-0.3, 1.3)])],
		[0.2, PackedVector2Array([Vector2(-0.4, 1.0), Vector2(0.4, 1.0), Vector2(0.34, 1.34), Vector2(-0.34, 1.34)])],
		[0.5, PackedVector2Array([Vector2(-0.28, 1.04), Vector2(0.28, 1.04), Vector2(0.22, 1.24), Vector2(-0.22, 1.24)])]], L.rp(OLIVE))
	M.dpoly(tu, Tt, [Vector3(-0.55, -0.12, 1.305), Vector3(-0.35, -0.12, 1.305), Vector3(-0.35, 0.12, 1.305), Vector3(-0.55, 0.12, 1.305)], TEAM, Vector3(0, 0, 1), true)
	# sight head, right
	L.bx(tu, Tt, -0.05, 0.25, 0.22, 0.4, 1.32, 1.5, L.rp(DARK))
	M.dpoly(tu, Tt, [Vector3(0.255, 0.25, 1.36), Vector3(0.255, 0.37, 1.36), Vector3(0.255, 0.37, 1.47), Vector3(0.255, 0.25, 1.47)], GLASS, Vector3(1, 0, 0))
	M.dpx(tu, Tt, Vector3(0.26, 0.3, 1.43), LENS, Vector3(1, 0, 0))
	# smoke dischargers, 3 a side, rear flanks
	for s: float in [-1.0, 1.0]:
		for i in 3:
			L.cylf(tu, M.sub(Tt, Vector3(-0.35 + 0.1 * i, s * 0.36, 1.2), s * 0.6, -0.5), -0.08, 0.08, 0.035, 0.0, L.rp(GUN), 6)
	# elevating cradle with the twin 25 mm
	var Tg := X._piv(Tt, Vector3(0.3, 0, 1.16), 0.0, _f(a, "elev"))
	var k := _f(a, "rec") * 0.12
	L.bx(tu, Tg, 0.25, 0.62, -0.22, 0.22, 1.06, 1.26, L.rp(OLIVE_D), Vector3(0.06, 0.0, 0.03))   # mantlet
	for s: float in [-1.0, 1.0]:
		var y := s * 0.12
		L.cylf(tu, Tg, 0.6 - k, 1.95 - k, 0.035, 1.16, L.rp(DARK), 6, {}, -1.0, y)              # barrel
		L.cylf(tu, Tg, 0.6 - k, 0.85 - k, 0.055, 1.16, L.rp(GUN), 6, {}, -1.0, y)               # barrel jacket
		L.cylf(tu, Tg, 1.82 - k, 1.97 - k, 0.05, 1.16, L.rp(DARK), 6, {}, -1.0, y)              # muzzle brake
	X._flash(M.part(S, 4), Tg, Vector3(1.98 - k, -0.12, 1.16), Vector3(1, 0, 0), 0.4 * _f(a, "flash"))
	X._flash(M.part(S, 4), Tg, Vector3(1.98 - k, 0.12, 1.16), Vector3(1, 0, 0), 0.4 * _f(a, "flash"))
	X._smoke(M.part(S, 4), Tg, Vector3(2.0, 0.0, 1.16), _f(a, "smoke"), 0.7)
	# ATGM pod, left trunnion: two tubes, caps blow off on launch
	var Tp := Tg
	L.bx(tu, Tp, -0.4, 0.55, -0.66, -0.4, 1.1, 1.38, L.rp(OLIVE_D), Vector3(0.0, 0.0, 0.02))
	L.rod(tu, Tp, Vector3(-0.05, -0.4, 1.2), Vector3(-0.05, -0.3, 1.2), 0.04, L.rp(STEEL_D), 4)
	var atf := clampf(_f(a, "atf"), 0.0, 1.0)
	for j in 2:
		var zc := 1.17 + 0.14 * j
		L.cylf(tu, Tp, 0.55, 0.6, 0.06, zc, L.rp(OLIVE_L if not (atf > 0.0 and j == 0) else DARK), 8, {}, -1.0, -0.53)   # tube cap
	if atf > 0.0:
		var mz := Vector3(0.6 + 2.4 * atf, -0.5, 1.17 + 0.25 * atf)
		var fx := M.part(S, 4)
		L.cylf(fx, Tp, mz.x - 0.22, mz.x, 0.04, mz.z, L.rp(OLIVE_D), 6, {}, -1.0, mz.y)        # missile in flight
		X._flash(fx, Tp, Vector3(mz.x - 0.22, mz.y, mz.z), Vector3(-1, 0, 0), 0.3)
		X._smoke(fx, Tp, Vector3(-0.5, -0.5, 1.2), atf, 0.8)                                   # back-blast
	if hd:
		M.dline(tu, Tt, Vector3(-0.6, -0.31, 1.3), Vector3(0.18, -0.33, 1.34), OLIVE_D, Vector3(0, 0, 1))
		M.dline(tu, Tt, Vector3(-0.6, 0.31, 1.3), Vector3(0.18, 0.33, 1.34), OLIVE_D, Vector3(0, 0, 1))


## Telescoping sensor mast from the rear right deck: three stages, EO/IR head with a radar panel. mast 0..1.
static func _mast(S: Array, Tb: Dictionary, a: Dictionary, hd: bool) -> void:
	var pt := M.part(S, 2)
	var m := clampf(_f(a, "mast"), 0.0, 1.0)
	var b := Vector3(-0.78, 0.44, 0.94)
	L.cylz(pt, Tb, b.x, b.y, 0.94, 1.08, 0.08, L.rp(OLIVE_D), 8)                               # stowed housing
	var h := 0.12 + 1.3 * m
	var st: Array = [[0.0, 0.055, GUN], [0.42, 0.045, STEEL_D], [0.84, 0.035, STEEL]]
	for e in st:
		var z0 := 1.08 + float(e[0]) * m
		var z1 := minf(1.08 + h, z0 + 0.45 + 0.02)
		if z1 > z0 + 0.02:
			L.rod(pt, Tb, Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), float(e[1]), L.rp(e[2] as Color), 6)
	var top := Vector3(b.x, b.y, 1.08 + h)
	var Th := X._piv(Tb, top, _f(a, "scan") * 1.5 + _f(a, "t") * 0.8 * m)
	L.cylz(pt, Th, top.x, top.y, top.z, top.z + 0.16, 0.1, L.rp(DARK), 8)                      # EO/IR ball
	M.dpx(pt, Th, top + Vector3(0.105, 0.0, 0.09), LENS, Vector3(1, 0, 0))
	M.dpx(pt, Th, top + Vector3(0.105, 0.04, 0.05), GLASS, Vector3(1, 0, 0))
	if m > 0.5:
		L.bx(pt, Th, top.x - 0.03, top.x + 0.03, top.y - 0.16, top.y + 0.16, top.z + 0.17, top.z + 0.36, L.rp(OLIVE_D))   # radar panel
		if hd:
			M.dpx(pt, Th, top + Vector3(0.0, 0.0, 0.42), RED)                                # beacon
			M.dline(pt, Th, top + Vector3(0, 0, 0.36), top + Vector3(0, 0, 0.42), DARK)
