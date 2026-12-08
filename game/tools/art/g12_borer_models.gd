extends RefCounted
## G12 "Tunnel Fleet": the twelve MB borers as metre-scale models (docs/g12/MB_BORER_DESIGNS.md). Each builder adds
## its parts to scene S under pose T (f = forward toward the cutter, r = right, z = up, metres) through the project
## model kit, so one model renders in every facing. Used by tools/art/g12_borer_designs.gd for the design contact
## sheet (BOR-01); the full sheets of BOR-02 will be drawn from the same builders once the designs are approved.
## Family marks shared by all twelve: hazard collar behind the cutter, worn-steel cutting gear, team band on the hull.
const MZ12 = preload("res://tools/art/muzzle12.gd")
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")   # art12z: the sagging belt (_belt12, _sag12)

const HULL := Color8(106, 112, 90)
const HULL_D := Color8(84, 90, 74)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(46, 48, 50)
const OCHRE := Color8(168, 138, 70)
const MATTE := Color8(64, 70, 78)
const MATTE_V := Color8(66, 64, 80)
const CONC := Color8(178, 174, 160)
const PIPE_B := Color8(84, 110, 128)
const RUST := Color8(132, 84, 54)
const HOT := Color8(255, 150, 58)
const HOT_L := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const TEAMG := Color8(152, 152, 152)

## id -> [designation, name, function word, length m]
const LIST := [
	["mb01", "MB-01", "WRAITH", "SCOUT"], ["mb02", "MB-02", "NEEDLE", "EARLY WARNING"],
	["mb03", "MB-03", "VIPER", "FAST INFANTRY EXIT"], ["mb04", "MB-04", "DELVER", "DIG-PLAN WORKHORSE"],
	["mb05", "MB-05", "BADGER", "ARMOURED CARRIER"], ["mb06", "MB-06", "STRIKER", "FASTEST BREAKTHROUGH"],
	["mb07", "MB-07", "WATCHDOG", "COUNTER-TUNNELLING"], ["mb08", "MB-08", "IRONCLAD", "HEAVY LIFT"],
	["mb09", "MB-09", "TITAN", "DEEPENING"], ["mb10", "MB-10", "LEVIATHAN", "VEHICLE GALLERIES"],
	["mb11", "MB-11", "PHANTOM", "CHOSEN EXIT"], ["mb12", "MB-12", "ATLAS", "FINISHED ROUTES"]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	match id:
		"mb01": mb01(S, T)
		"mb02": mb02(S, T)
		"mb03": mb03(S, T)
		"mb04": mb04(S, T)
		"mb05": mb05(S, T)
		"mb06": mb06(S, T)
		"mb07": mb07(S, T)
		"mb08": mb08(S, T)
		"mb09": mb09(S, T)
		"mb10": mb10(S, T)
		"mb11": mb11(S, T)
		"mb12": mb12(S, T)


# ------------------------------------------------------------------ ANIM12 poses (G12 slice 12)
## The pose of an ANIM12 frame, set by tools/art/g12_borers.gd around each build. Empty = the approved design pose:
## every key reads 0 through _p(), the posed branches below only run when a key is set, so `idle` and every older
## frame draw exactly as before. Keys (all optional):
##   trk_l, trk_r  track phase of the left / right crawler, in link pitches (0..1 loops); link = pitch in metres
##   ant_f, ant_r  antenna tip sway (m)        lens  1 = sensor lights lit bright      smoke  exhaust phase 0..1
##   yaw           weapon station traverse (rad)   elev  station elevation (rad)      recoil  barrel run-back (m)
##   flash         1 = muzzle flash, 0.5 = smoke at the muzzle     case  0..1 spent case ejected and falling
##   lid           ammo box / magazine lid open (0..1)   mag  magazine or box out of its seat (m)
##   grip          gripper / pad stroke 0..1     thrust  thrust stroke (m)     feed  segment feed travel (m)
##   torch         torch-ring flicker phase      bolt  rock-bolt drill rod run-out (m)   lift_pad  outrigger pads raised (m)
static var POSE := {}
const LENS_HI := Color8(196, 255, 230)
const BRASS := Color8(214, 178, 84)
const SMOKE := Color8(150, 148, 140)
const SMOKE_D := Color8(112, 112, 106)


static func _p(k: String) -> float:
	return float(POSE.get(k, 0.0))


# ------------------------------------------------------------------ HD12 surface detail (G12 slice 12, second wave)
## True only while tools/art/g12_borers.gd draws the hi-def sheet (model at twice the size, ~19.6 px per metre).
## Everything below adds surface detail that is finer than one pixel of the normal sheet: panel seams, bolt rings,
## cutter teeth, hatches, vents, hazard chevrons, wear and highlights. With HD false none of it runs, so the normal
## sheet draws exactly as before. Decals marked fine stay one pixel on the hi-def sheet (the generator doubles every
## other single-pixel decal so lamps and teeth keep their size).
static var HD := false
const SEAM := Color(0.0, 0.0, 0.0, 0.34)
const SEAM_L := Color(0.0, 0.0, 0.0, 0.2)
const GLINT := Color(1.0, 0.98, 0.9, 0.34)
const GLINT_S := Color(1.0, 1.0, 0.95, 0.6)
const SCUFF := Color(0.86, 0.84, 0.78, 0.42)
const GRIME := Color(0.16, 0.12, 0.08, 0.36)
const BOLT := Color8(178, 176, 164)
const BOLT_D := Color8(40, 40, 38)
const HAZ_Y := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)


static func _fine(pt: Dictionary) -> void:
	(pt.dec[pt.dec.size() - 1] as Dictionary)["fine"] = true


static func _fpx(pt: Dictionary, T: Dictionary, a: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	M.dpx(pt, T, a, col, nl)
	_fine(pt)


## Angle on a forward cylinder (local section angle, PI/2 = top) whose surface faces the light most in this pose.
static func _lit_t(T: Dictionary) -> float:
	var best := -2.0
	var bt := PI * 0.5
	for i in 24:
		var t := TAU * i / 24.0
		var d := M.wdir(T, Vector3(0.0, cos(t), sin(t))).dot(M.LIGHT.normalized())
		if d > best:
			best = d
			bt = t
	return bt


static func _hash(i: int, j: int) -> float:
	var h := (i * 73856093) ^ (j * 19349663) ^ 0x5bd1e995
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 1023) / 1023.0


## Skin of a forward cylinder: n longitudinal panel seams, a specular streak where it faces the light, a row of
## rivets on each seam and scuffs / grime on the lower flanks.
static func _hd_skin(pt: Dictionary, T: Dictionary, f0: float, f1: float, zc: float, r: float, n := 8, rc := 0.0, seed := 1) -> void:
	if not HD:
		return
	for k in n:
		var t := TAU * (k + 0.5) / n
		var nl := Vector3(0.0, cos(t), sin(t))
		M.dline(pt, T, L.ring_pt(f0 + 0.05, zc, r + 0.025, t, rc), L.ring_pt(f1 - 0.05, zc, r + 0.025, t, rc), SEAM, nl)
		var m := maxi(2, int((f1 - f0) / 0.45))
		for j in m:
			_fpx(pt, T, L.ring_pt(lerpf(f0 + 0.15, f1 - 0.15, float(j) / float(m - 1)), zc, r + 0.03, t + 0.07, rc), BOLT, nl)
	var lt := _lit_t(T)
	for dt: float in [-0.06, 0.0]:
		var nl := Vector3(0.0, cos(lt + dt), sin(lt + dt))
		M.dline(pt, T, L.ring_pt(f0 + 0.1, zc, r + 0.03, lt + dt, rc), L.ring_pt(f1 - 0.1, zc, r + 0.03, lt + dt, rc), GLINT if dt != 0.0 else GLINT_S, nl)
	for j in int((f1 - f0) * 3.0):
		var t := PI * (-0.15 + 1.3 * _hash(seed, j))
		var f := lerpf(f0 + 0.1, f1 - 0.1, _hash(j, seed + 7))
		var nl := Vector3(0.0, cos(t), sin(t))
		M.dline(pt, T, L.ring_pt(f, zc, r + 0.03, t, rc), L.ring_pt(f + 0.12 + 0.1 * _hash(j, 3), zc, r + 0.03, t + 0.02, rc), SCUFF if j % 3 != 0 else GRIME, nl)


## Bolt ring round a forward cylinder at f: n bolt heads, each with its shadow aft of it.
static func _hd_bolts(pt: Dictionary, T: Dictionary, f: float, zc: float, r: float, n := 16, rc := 0.0) -> void:
	if not HD:
		return
	for i in n:
		var t := TAU * (i + 0.25) / n
		var nl := Vector3(0.0, cos(t), sin(t))
		_fpx(pt, T, L.ring_pt(f, zc, r + 0.03, t, rc), BOLT, nl)
		_fpx(pt, T, L.ring_pt(f - 0.06, zc, r + 0.03, t, rc), BOLT_D, nl)


## Cutter teeth: carbide bits along both edges of every spoke and a doubled gauge row on the rim (turning with SPIN).
static func _hd_cutter(pt: Dictionary, T: Dictionary, f: float, zc: float, r: float, spokes: int, phase := 0.0, rc := 0.0) -> void:
	if not HD:
		return
	var nl := Vector3(1, 0, 0)
	var ph := phase + L.SPIN * TAU / float(maxi(1, spokes))
	var e := f + 0.05
	for i in spokes:
		var a := ph + TAU * i / spokes
		var k := maxi(3, int(r / 0.2))
		for j in k:
			var rr := r * (0.22 + 0.7 * j / float(k - 1))
			var da := 0.06 / maxf(0.2, rr)
			_fpx(pt, T, L.ring_pt(e, zc, rr, a + da, rc), Color8(236, 232, 214), nl)
			_fpx(pt, T, L.ring_pt(e, zc, rr, a - da, rc), Color8(64, 62, 56), nl)
	for i in 48:
		var a := ph + TAU * i / 48.0
		_fpx(pt, T, L.ring_pt(e, zc, r * 0.93, a, rc), Color8(222, 218, 200) if i % 2 == 0 else Color8(54, 52, 48), nl)
	M.dline(pt, T, L.ring_pt(e, zc, r * 0.2, PI * 0.75, rc), L.ring_pt(e, zc, r * 0.2, PI * 1.75, rc), GLINT_S, nl)   # hub glint


## Rectangular hatch on a flat face: corners a, a + u, a + u + v, a + v (local), normal nl. Dark gap outline,
## a lit edge, hinge pins and a handle.
static func _hd_hatch(pt: Dictionary, T: Dictionary, a: Vector3, u: Vector3, v: Vector3, nl: Vector3) -> void:
	if not HD:
		return
	var b := a + u
	var c := a + u + v
	var d := a + v
	M.dline(pt, T, a, b, SEAM, nl)
	M.dline(pt, T, b, c, SEAM, nl)
	M.dline(pt, T, c, d, GLINT, nl)
	M.dline(pt, T, d, a, GLINT, nl)
	for t: float in [0.2, 0.8]:
		_fpx(pt, T, a + u * t, BOLT, nl)
	M.dline(pt, T, a + u * 0.4 + v * 0.8, a + u * 0.6 + v * 0.8, BOLT_D, nl)


## Louvred vent on a flat face: n slats across the rectangle a, a + u, a + v.
static func _hd_vent(pt: Dictionary, T: Dictionary, a: Vector3, u: Vector3, v: Vector3, n: int, nl: Vector3) -> void:
	if not HD:
		return
	M.dpoly(pt, T, [a, a + u, a + u + v, a + v], Color(0.0, 0.0, 0.0, 0.25), nl)
	for i in n:
		var q := a + v * ((i + 0.5) / n)
		M.dline(pt, T, q, q + u, Color8(30, 30, 28) if i % 2 == 0 else Color(1.0, 1.0, 0.9, 0.3), nl)


## Hazard chevrons over the rectangle a, a + u, a + v: n yellow diagonals on black.
static func _hd_stripes(pt: Dictionary, T: Dictionary, a: Vector3, u: Vector3, v: Vector3, n: int, nl: Vector3) -> void:
	if not HD:
		return
	M.dpoly(pt, T, [a, a + u, a + u + v, a + v], HAZ_K, nl)
	for i in n:
		var s0 := float(i) / n
		var s1 := (i + 0.5) / n
		M.dpoly(pt, T, [a + u * s0, a + u * s1, a + u * minf(1.0, s1 + 0.5 / n) + v, a + u * minf(1.0, s0 + 0.5 / n) + v], HAZ_Y, nl)


## Box detail: seams round the sides near the top and bottom, a lit top edge, rivets along it, scuffs.
static func _hd_box(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, seed := 1) -> void:
	if not HD:
		return
	var zt := z1 - 0.12
	for s: float in [-1.0, 1.0]:
		var r := (r1 if s > 0.0 else r0) + s * 0.02
		var nl := Vector3(0, s, 0)
		M.dline(pt, T, Vector3(f0 + 0.05, r, zt), Vector3(f1 - 0.05, r, zt), SEAM_L, nl)
		M.dline(pt, T, Vector3(f0 + 0.05, r, z0 + 0.1), Vector3(f1 - 0.05, r, z0 + 0.1), SEAM, nl)
		var m := maxi(2, int((f1 - f0) / 0.35))
		for j in m:
			_fpx(pt, T, Vector3(lerpf(f0 + 0.1, f1 - 0.1, float(j) / float(m - 1)), r, zt - 0.06), BOLT, nl)
		for j in int((f1 - f0) * 2.0):
			var f := lerpf(f0 + 0.1, f1 - 0.2, _hash(j, seed))
			var z := lerpf(z0 + 0.1, z1 - 0.15, _hash(seed, j + 11))
			M.dline(pt, T, Vector3(f, r, z), Vector3(f + 0.15, r, z - 0.04), SCUFF if j % 2 == 0 else GRIME, nl)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(s, 0, 0)
		var f := (f1 if s > 0.0 else f0) + s * 0.02
		M.dline(pt, T, Vector3(f, r0 + 0.05, zt), Vector3(f, r1 - 0.05, zt), SEAM_L, nl)
	M.dline(pt, T, Vector3(f0 + 0.04, r0 + 0.04, z1 + 0.02), Vector3(f1 - 0.04, r0 + 0.04, z1 + 0.02), GLINT, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(f0 + 0.04, r0 + 0.04, z1 + 0.02), Vector3(f0 + 0.04, r1 - 0.04, z1 + 0.02), GLINT, Vector3(0, 0, 1))


## Crawler detail: track-pin row along the top and ground runs, road-wheel hub caps, a lit top run.
static func _hd_trk(S: Array, T: Dictionary, f0: float, f1: float, half_gauge: float, w: float, h: float) -> void:
	if not HD:
		return
	var pt := M.part(S, 0)
	for s: float in [-1.0, 1.0]:
		var rc := s * half_gauge
		var side := rc + s * (w * 0.5 + 0.03)
		var nl := Vector3(0, s, 0)
		var n := int((f1 - f0 - h * 1.4) / 0.2)
		for i in n:
			var f := f0 + h * 0.7 + (i + 0.5) * 0.2
			_fpx(pt, T, Vector3(f, side, h - 0.06), Color8(96, 96, 88), nl)
			_fpx(pt, T, Vector3(f, side, 0.06), Color8(24, 24, 22), nl)
		var nw := maxi(2, int(round((f1 - f0 - h * 1.4) / 0.6)))
		for i in nw:
			var f := lerpf(f0 + h * 0.8, f1 - h * 0.8, float(i) / float(maxi(1, nw - 1)))
			_fpx(pt, T, Vector3(f - 0.05, side, h * 0.45 + 0.05), Color8(150, 150, 140), nl)
		if not POSE.has("trk_l"):   # art12z: the lit top line only on the straight (idle) run
			M.dline(pt, T, Vector3(f0 + h * 0.7, rc - w * 0.45, h + 0.015), Vector3(f1 - h * 0.7, rc - w * 0.45, h + 0.015), GLINT, Vector3(0, 0, 1))


## Ramp plate (a beam from a to b, w wide, h thick, as L.beam draws it): anti-slip ribs across its top face and
## hazard chevrons along the lip at b.
static func _hd_ramp(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, w: float, h: float) -> void:
	if not HD:
		return
	var d := b - a
	var T2 := M.sub(T, (a + b) * 0.5, atan2(d.y, d.x), atan2(d.z, Vector2(d.x, d.y).length()))
	var hl := d.length() * 0.5
	var z := h * 0.5 + 0.015
	var nl := Vector3(0, 0, 1)
	var n := int((hl * 2.0 - 0.4) / 0.16)
	for i in n:
		var x := -hl + 0.1 + i * 0.16
		M.dline(pt, T2, Vector3(x, -w * 0.45, z), Vector3(x, w * 0.45, z), SEAM if i % 2 == 0 else GLINT, nl)
	_hd_stripes(pt, T2, Vector3(hl - 0.3, -w * 0.48, z), Vector3(0, w * 0.96, 0), Vector3(0.26, 0, 0), 7, nl)


static func _lens() -> Color:
	return LENS_HI if _p("lens") > 0.0 else LENS


## Crawler pair. Posed with trk_l / trk_r, it also draws the moving parts of each belt (see _links).
static func _trk(S: Array, T: Dictionary, f0: float, f1: float, half_gauge: float, w: float, h: float) -> void:
	if POSE.has("trk_l"):   # art12z: moving, the belt's upper run hangs between its supports
		for rc: float in [-half_gauge, half_gauge]:
			RV._belt12(S, T, f0, f1, rc, w, h)
	else:
		L.tracks(S, T, f0, f1, half_gauge, w, h)
	_hd_trk(S, T, f0, f1, half_gauge, w, h)
	if POSE.has("trk_l"):
		var pitch := float(POSE.get("link", 0.6))
		_links(S, T, f0, f1, -half_gauge, w, h, _p("trk_l"), pitch)
		_links(S, T, f0, f1, half_gauge, w, h, _p("trk_r"), pitch)


## The running belt of one crawler at phase ph (link pitches). The top run carries the grousers forward over the
## rollers, the bottom run lies on the ground and so slides back past the hull, and each road wheel turns by the
## distance travelled (a light mark on its rim).
static func _links(S: Array, T: Dictionary, f0: float, f1: float, rc: float, w: float, h: float, ph: float, pitch: float) -> void:
	var pt := M.part(S, 0)
	var s := signf(rc) if rc != 0.0 else 1.0
	var lt := Color8(104, 104, 96)
	var dk := Color8(20, 20, 18)
	var side := rc + s * (w * 0.5 + 0.025)
	var a0 := f0 + h * 0.7
	var a1 := f1 - h * 0.7
	var n := int(ceil((a1 - a0) / pitch)) + 2
	for i in range(-1, n):
		var f := a0 + (float(i) + ph) * pitch
		var bw := maxf(0.07, 0.36 * h)   # depth of the shoe-end band at the top and bottom of the belt side
		if f >= a0 and f <= a1:
			# MOTION12: the upper run sags between the carrier rollers and the ripple runs along with the links
			var zt := RV._sag12(f, f0, f1, h) + 0.01   # art12z: on the sagging belt
			M.dline(pt, T, Vector3(f, rc - w * 0.5, zt), Vector3(f, rc + w * 0.5, zt), lt, Vector3(0, 0, 1))
			var fe := minf(f + pitch * 0.45, a1)   # shoe ends of the top run: light plates moving forward
			var zs := RV._sag12(f, f0, f1, h)
			M.dpoly(pt, T, [Vector3(f, side, zs - 0.02), Vector3(fe, side, RV._sag12(fe, f0, f1, h) - 0.02), Vector3(fe, side, RV._sag12(fe, f0, f1, h) - bw), Vector3(f, side, zs - bw)], lt, Vector3(0, s, 0))
		var g := f0 + h * 0.3 + (float(i) - ph) * pitch
		if g >= f0 + h * 0.3 and g <= f1 - h * 0.3:
			var ge := minf(g + pitch * 0.45, f1 - h * 0.3)   # shoe ends of the ground run: plates sliding aft past the hull
			M.dpoly(pt, T, [Vector3(g, side, 0.02), Vector3(ge, side, 0.02), Vector3(ge, side, bw), Vector3(g, side, bw)], Color8(80, 80, 74), Vector3(0, s, 0))
			M.dline(pt, T, Vector3(g, side, 0.02), Vector3(g, side, bw), dk, Vector3(0, s, 0))
	var sl := h * sqrt(1.49)   # the belt climbing the rear idler and running down over the front sprocket
	for i in range(0, int(ceil(sl / pitch)) + 1):
		var t := (float(i) + ph) * pitch / sl
		if t > 0.0 and t < 1.0:
			M.dline(pt, T, Vector3(f0 + 0.7 * h * t, rc - w * 0.5, h * t), Vector3(f0 + 0.7 * h * t, rc + w * 0.5, h * t), lt, Vector3(-1, 0, 0.7))
		var t2 := 1.0 - t
		if t2 > 0.0 and t2 < 1.0:
			M.dline(pt, T, Vector3(f1 - 0.7 * h * t2, rc - w * 0.5, h * t2), Vector3(f1 - 0.7 * h * t2, rc + w * 0.5, h * t2), lt, Vector3(1, 0, 0.7))
	var nw := maxi(2, int(round((f1 - f0 - h * 1.4) / 0.6)))
	var rw := h * 0.3
	# MOTION12: each road wheel rolls by the distance travelled (one link pitch per cycle = pitch / rw radians). Its
	# k hub marks repeat every TAU / k, with k chosen so that turn is (within a few per cent) a whole number of mark
	# steps, so the cycle closes without a jump.
	var thc := pitch / maxf(0.05, rw)
	var km := 1
	var best := 1.0e9
	for kk in range(1, 7):
		var st := TAU / kk
		var q := thc / st
		var err := absf(q - maxf(1.0, roundf(q))) / maxf(1.0, roundf(q))
		if err < best - 0.005:
			best = err
			km = kk
	var th := ph * maxf(1.0, roundf(thc / (TAU / km))) * TAU / km
	for i in nw:
		var f := lerpf(f0 + h * 0.8, f1 - h * 0.8, float(i) / float(maxi(1, nw - 1)))
		for j in km:
			var tj := th + TAU * j / km
			M.dpx(pt, T, Vector3(f + rw * sin(tj), side + s * 0.01, h * 0.45 + rw * cos(tj)), lt, Vector3(0, s, 0))
		M.dpx(pt, T, Vector3(f, side + s * 0.012, h * 0.45), dk, Vector3(0, s, 0))
	# the drive sprocket at the front: 9 teeth, one tooth per link, so it turns a ninth per cycle (top forward)
	var sr := h * 0.4
	for j in 9:
		var tj := TAU * (j + ph) / 9.0
		M.dpx(pt, T, Vector3(f1 - h * 0.55 + sr * sin(tj), side + s * 0.01, h * 0.5 + sr * cos(tj)), lt, Vector3(0, s, 0))


## Exhaust from a stack top or vent at local point `at`: three puffs a third of a phase apart, each rising and
## drifting aft as it thins (2 px, then 1 px).
static func _puffs(S: Array, T: Dictionary, at: Vector3, rise := 0.28) -> void:
	if not POSE.has("smoke"):
		return
	var pt := M.part(S, 3)
	for m in 3:
		var t := fposmod(_p("smoke") + m / 3.0, 1.0)
		var q := at + Vector3(-0.45 * t, 0.0, (0.1 + t) * rise)
		var c: Color = SMOKE if t < 0.5 else SMOKE_D
		M.dpx(pt, T, q, c)
		if t < 0.6:
			M.dpx(pt, T, q + Vector3(0.0, 0.1, 0.0), c)
			M.dpx(pt, T, q + Vector3(-0.1, 0.0, 0.08), c)


## Muzzle flash (flash = 1) or the smoke left after it (flash = 0.5) at the muzzle point m, barrel direction d.
static func _flash(S: Array, T: Dictionary, m: Vector3, d: Vector3, size: float) -> void:
	MZ12.tip(T, m)   # art12z: the muzzle point is this barrel tip (tools/art/muzzle12.gd)
	var fl := _p("flash")
	if fl <= 0.0:
		return
	var pt := M.part(S, 3)
	var up := Vector3(0, 0, 1)
	var sd := d.cross(up).normalized()
	if fl >= 1.0:
		M.dline(pt, T, m, m + d * size * 1.6, HOT_L)
		M.dline(pt, T, m + d * size * 0.3 - sd * size * 0.6, m + d * size * 0.3 + sd * size * 0.6, HOT)
		M.dline(pt, T, m + d * size * 0.3 - up * size * 0.5, m + d * size * 0.3 + up * size * 0.5, HOT)
		M.dpx(pt, T, m + d * size * 0.6, Color8(255, 250, 220))
		M.dpx(pt, T, m + d * size * 0.9 + sd * 0.1, HOT_L)
	else:
		for i in 2:
			M.dpx(pt, T, m + d * (0.04 + 0.1 * i) - up * 0.04, SMOKE if i < 1 else SMOKE_D)
			M.dpx(pt, T, m + d * (0.06 + 0.1 * i) - up * 0.04 + sd * 0.1, SMOKE_D)


## Spent case thrown out of the receiver at point e to side s, `case` 0..1 along its arc.
static func _case(S: Array, T: Dictionary, e: Vector3, s: float) -> void:
	if not POSE.has("case"):
		return
	var t := _p("case")
	var pt := M.part(S, 3)
	M.dpx(pt, T, e + Vector3(-0.15 * t, s * (0.25 + 0.5 * t), 0.25 * sin(PI * (0.3 + 0.7 * t)) - 0.35 * t), BRASS)


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, zc: float, r: float) -> void:
	L.band(pt, T, f0, f1, zc, r, PI * 0.18, PI * 0.82, TEAMG, true)


# ------------------------------------------------------------------ MOTION12 (G12 slice 12, third wave)
## True only while tools/art/g12_borers.gd draws the spin layer (units/<id>_spin.png). The layer is the idle model
## rendered at each cutter phase; only the pixels that change between phases (or differ from the body's idle cell)
## are kept, so parts hidden by the body in a facing are left out. With SPIN12 the cutterheads also carry their gauge
## cutters round the rim (seen from the side as the head turns) and a carbide tooth pair and muck opening on every
## spoke, so the turn reads at game scale. Nothing here runs for the body frames.
static var SPIN12 := false
const TOOTH := Color8(240, 236, 214)
const MUCK := Color8(20, 18, 16)
const DUST := Color8(150, 136, 110)
const DUST_D := Color8(108, 96, 76)


const ROD_LIT := Color8(226, 230, 232)
const FLUTE := Color8(28, 28, 26)


## Spin layer only (G12 close-out): a turning drill rod from s0 to s1 drawn thick enough to read (radius r m), with a
## pale line along the side that faces the light (of the sides the camera sees) and two dark helical flutes
## (pitch m per turn) that travel half a turn per loop as the rod turns.
static func _spin_rod(pt: Dictionary, T: Dictionary, s0: Vector3, s1: Vector3, r: float, pitch: float) -> void:
	var ax := (s1 - s0).normalized()
	var u1 := ax.cross(Vector3(0, 1, 0))
	if u1.length() < 0.1:
		u1 = ax.cross(Vector3(1, 0, 0))
	u1 = u1.normalized()
	var u2 := ax.cross(u1).normalized()
	L.rod(pt, T, s0, s1, r, L.rp(STEEL), 6)
	var lit := u1
	var best := -2.0
	for k in 24:
		var t := TAU * k / 24.0
		var nr := u1 * cos(t) + u2 * sin(t)
		var wn := M.wdir(T, nr)
		if wn.dot(M.VIEW) <= 0.2:
			continue
		var dd := wn.dot(M.LIGHT.normalized())
		if dd > best:
			best = dd
			lit = nr
	M.dline(pt, T, s0 + lit * r * 1.02, s1 + lit * r * 1.02, ROD_LIT, lit)
	var ln := s0.distance_to(s1)
	var n := maxi(8, int(ln / 0.05))
	for fl in 2:
		for i in n:
			var t0 := TAU * (fl / 2.0 + (ln * i / n) / pitch + L.SPIN / 2.0)
			var t1 := TAU * (fl / 2.0 + (ln * (i + 1) / n) / pitch + L.SPIN / 2.0)
			var n0 := u1 * cos(t0) + u2 * sin(t0)
			var n1 := u1 * cos(t1) + u2 * sin(t1)
			M.dline(pt, T, s0.lerp(s1, float(i) / n) + n0 * r * 1.03, s0.lerp(s1, float(i + 1) / n) + n1 * r * 1.03,
				FLUTE, (n0 + n1).normalized())


## Spin-layer detail on a cutterhead (face plane f, axis height zc, radius r, `spokes`-fold) and, posed with `dust`,
## the muck and rock dust thrown off the face while boring.
static func _spin12(S: Array, pt: Dictionary, T: Dictionary, f: float, zc: float, r: float, spokes: int, phase := 0.0, rc := 0.0) -> void:
	if POSE.has("dust"):
		_dust(S, T, f, zc, r, rc)
	if not SPIN12:
		return
	var ph := phase + L.SPIN * TAU / float(maxi(1, spokes))
	var e := f + 0.05
	var nl := Vector3(1, 0, 0)
	for i in spokes:
		var a := ph + TAU * i / spokes
		M.dpx(pt, T, L.ring_pt(e, zc, r * 0.55, a + 0.1, rc), TOOTH, nl)
		M.dpx(pt, T, L.ring_pt(e, zc, r * 0.84, a + 0.07, rc), TOOTH, nl)
		M.dpx(pt, T, L.ring_pt(e, zc, r * 0.5, a + PI / spokes, rc), MUCK, nl)
	if r < 0.35:
		return
	var n := spokes * 2 * int(ceil(6.0 / spokes))   # gauge cutters: light / dark pairs, a whole number per spoke step
	for i in n:
		var a := ph + TAU * (i + 0.5) / n
		M.dpx(pt, T, L.ring_pt(f - 0.08, zc, r + 0.03, a, rc), TOOTH if i % 2 == 0 else MUCK, Vector3(0, cos(a), sin(a)))


## Boring (pose key dust = 0..1 through the cycle): cuttings and rock dust thrown off the rim of the turning head,
## falling in arcs to the invert, and a muck heap at the foot of the face. Loops with dust.
static func _dust(S: Array, T: Dictionary, f: float, zc: float, r: float, rc: float) -> void:
	var pt := M.part(S, 3)
	var u := _p("dust")
	for m in 24:
		var t := fposmod(u + m * 0.2917, 1.0)
		var a := TAU * fposmod(m * 0.618, 1.0)
		var q := L.ring_pt(f + 0.1 + 0.55 * t, zc, r * (0.95 + 0.45 * t), a, rc) - Vector3(0, 0, 1.1 * t * t)
		if q.z < 0.04:
			continue
		M.dpx(pt, T, q, DUST if t < 0.5 else DUST_D)
		if t < 0.3:
			M.dpx(pt, T, q + Vector3(0.08, 0.0, 0.08), DUST)
	for j in 5:   # muck heap at the foot of the face
		M.dpx(pt, T, Vector3(f + 0.15 + 0.12 * (j % 2), rc - 0.5 + 0.25 * j, 0.06), DUST_D)


## MB-01 Wraith: microtunnelling (pipe-jacking) machine. One slim sealed tube, crushing cone, no cab, low track pods.
static func mb01(S: Array, T: Dictionary) -> void:
	_trk(S, T, -2.7, 2.0, 0.66, 0.36, 0.42)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(MATTE)
	L.cylf(pt, T, -3.3, 2.5, 0.85, 1.02, sk)
	L.cylf(pt, T, 2.5, 3.25, 0.85, 1.02, L.rp(STEEL_D), 14, {}, 0.42)
	L.cylf(pt, T, 3.25, 3.42, 0.42, 1.02, L.rp(STEEL), 10)
	L.cutter_face(pt, T, 3.42, 1.02, 0.42, 3, "spoke")
	_spin12(S, pt, T, 3.42, 1.02, 0.42, 3)
	L.cylf(pt, T, -3.65, -3.3, 0.96, 1.02, L.rp(HULL_D))
	L.cylf(pt, T, -4.15, -3.65, 0.5, 1.02, L.rp(DARK), 12, {}, 0.96)
	for i in 6:
		L.ring(pt, T, -2.6 + i * 0.95, 1.02, 0.85, sk[1])
	L.hazard(pt, T, 2.28, 2.5, 1.02, 0.85)
	_team(pt, T, -1.5, -0.9, 1.02, 0.85)
	L.bx(pt, T, 1.1, 1.8, -0.22, 0.22, 1.82, 2.0, L.rp(DARK), Vector3(0.12, 0.12, 0.04))
	M.dpx(pt, T, Vector3(1.82, 0.0, 1.92), _lens())
	L.rod(pt, T, Vector3(-3.0, 0.3, 1.8), Vector3(-3.2 + _p("ant_f"), 0.3 + _p("ant_r"), 2.9), 0.03, L.rp(DARK), 3)
	if HD:   # HD12: pipe-section seams and rivets, flange bolts, crusher teeth, camera housing seams
		_hd_skin(pt, T, -3.3, 2.28, 0.85, 1.02, 8, 0.0, 1)
		_hd_bolts(pt, T, 2.5, 0.85, 1.02, 16)
		_hd_bolts(pt, T, -3.3, 0.85, 1.02, 16)
		_hd_cutter(pt, T, 3.42, 0.85, 0.42, 3)
		_hd_box(pt, T, 1.1, 1.8, -0.22, 0.22, 1.82, 2.0, 2)


## MB-02 Needle: directional drilling rig. Small unmanned crawler under a long inclined drill mast, rod rack, cable reel.
static func mb02(S: Array, T: Dictionary) -> void:
	_trk(S, T, -1.7, 1.7, 0.62, 0.36, 0.58)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.6, 1.5, -0.52, 0.52, 0.45, 1.0, L.rp(HULL), Vector3(0.25, 0.0, 0.0))
	L.bx(pt, T, -1.6, -0.5, -0.52, 0.52, 1.0, 1.45, L.rp(HULL_D), Vector3(0.0, 0.1, 0.06))
	var a := Vector3(-2.3, -0.1, 3.3)
	var b := Vector3(2.7, -0.1, 0.8)
	var d := (b - a).normalized()
	var m := M.part(S, 2)
	L.beam(m, T, a, b, 0.34, 0.3, L.rp(OCHRE))
	for i in 12:   # rack teeth along the mast
		var q := a.lerp(b, 0.05 + 0.9 * i / 11.0)
		M.dpx(m, T, q + Vector3(0, 0.18, 0.05), Color8(60, 52, 34), Vector3(0, 1, 0))
	var cg := _p("thrust") * 0.06
	L.beam(m, T, a.lerp(b, 0.2 + cg), a.lerp(b, 0.36 + cg), 0.54, 0.54, L.rp(STEEL_D))               # rotary carriage
	L.rod(m, T, a.lerp(b, 0.36) + Vector3(0, 0, 0.24), b + d * 1.7 + Vector3(0, 0, 0.24), 0.07, L.rp(STEEL))   # drill string
	for i in 5:   # joint marks that travel down the turning drill string
		M.dpx(m, T, a.lerp(b, 0.4 + 0.15 * (i + L.SPIN)) + d * 0.2 + Vector3(0, 0, 0.32), DARK, Vector3(0, 0, 1))
	if SPIN12:   # spin layer: the turning drill string (two helical flutes, half a turn per loop) and its reamer
		var u1 := d.cross(Vector3(0, 1, 0)).normalized()
		var u2 := d.cross(u1).normalized()
		var s0 := a.lerp(b, 0.36) + Vector3(0, 0, 0.24)
		var s1 := b + d * 1.7 + Vector3(0, 0, 0.24)
		_spin_rod(m, T, s0, s1, 0.13, 1.94)   # close-out: thick enough to read (was r 0.07, 1 to 2 px)
		for j in 4:
			var th := TAU * (j / 4.0 + L.SPIN / 2.0)
			var nr := u1 * cos(th) + u2 * sin(th)
			M.dpx(m, T, s1 + nr * 0.17, TOOTH if j % 2 == 0 else MUCK, nr)
	L.rod(m, T, Vector3(-0.3, -0.1, 1.0), a.lerp(b, 0.42), 0.08, L.rp(STEEL_D))            # mast prop
	L.rod(m, T, Vector3(0.9, -0.1, 1.0), a.lerp(b, 0.66), 0.07, L.rp(STEEL_D))
	for i in 3:   # rod rack on the right side
		L.rod(pt, T, Vector3(-1.3, 0.62, 1.12 + i * 0.17), Vector3(1.3, 0.62, 1.12 + i * 0.17), 0.07, L.rp(STEEL))
	L.cylr(pt, T, -1.15, 1.95, -0.3, 0.3, 0.5, L.rp(DARK), 10)                             # sensor-string reel
	L.cylr(pt, T, -1.15, 1.95, 0.3, 0.36, 0.58, L.rp(OCHRE), 10)
	L.cylr(pt, T, -1.15, 1.95, -0.36, -0.3, 0.58, L.rp(OCHRE), 10)
	L.bx(pt, T, 1.0, 1.4, -0.2, 0.2, 1.0, 1.3, L.rp(DARK))                                 # camera head (no cab: unmanned)
	M.dpx(pt, T, Vector3(1.42, 0.0, 1.18), _lens())
	L.rod(pt, T, Vector3(-1.5, 0.4, 1.45), Vector3(-1.6 + _p("ant_f"), 0.4 + _p("ant_r"), 2.7), 0.03, L.rp(DARK), 3)
	if POSE.has("reel"):   # the sensor-string reel pays out as it goes: spokes on both reel cheeks turn
		var rl := M.part(S, 2)
		var ra := _p("reel") * TAU / 3.0
		for sd: float in [-1.0, 1.0]:
			for j in 3:
				var t := ra + TAU * j / 3.0
				M.dline(rl, T, Vector3(-1.15, sd * 0.37, 1.95), Vector3(-1.15 + 0.5 * cos(t), sd * 0.37, 1.95 + 0.5 * sin(t)), STEEL, Vector3(0, sd, 0))
	if HD:   # HD12: hull seams and rivets, flank vent, hazard chevrons on the sloped nose, rack-tooth glints
		_hd_box(pt, T, -1.6, -0.5, -0.52, 0.52, 1.0, 1.45, 4)
		_hd_vent(pt, T, Vector3(-1.5, -0.535, 0.55), Vector3(0.9, 0, 0), Vector3(0, 0, 0.36), 5, Vector3(0, -1, 0))
		_hd_stripes(pt, T, Vector3(1.505, -0.45, 0.48), Vector3(0, 0.9, 0), Vector3(-0.13, 0, 0.29), 6, Vector3(1, 0, 0.45))
		for i in 12:
			var q := a.lerp(b, 0.05 + 0.9 * i / 11.0)
			_fpx(m, T, q + Vector3(0.05, 0.18, 0.05), Color8(230, 200, 120), Vector3(0, 1, 0))
	_teamflat(pt, T, -0.45, 0.95, 0.5, 1.01)   # team panel on the hull deck and down both flanks
	for sd: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-0.45, sd * 0.53, 0.6), Vector3(0.95, sd * 0.53, 0.6), Vector3(0.95, sd * 0.53, 1.0), Vector3(-0.45, sd * 0.53, 1.0)], TEAMG,
			Vector3(0, sd, 0), true)


## MB-03 Viper: auger boring machine. Long open screw out front, narrow hull, crew cab at the back.
static func mb03(S: Array, T: Dictionary) -> void:
	_trk(S, T, -3.0, 0.5, 0.56, 0.34, 0.5)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.1, 0.7, -0.74, 0.74, 0.38, 1.22, L.rp(HULL), Vector3(0.3, 0.0, 0.1))
	L.bx(pt, T, -3.1, -1.5, -0.62, 0.62, 1.22, 1.98, L.rp(HULL), Vector3(0.4, 0.1, 0.1))
	L.glass(pt, T, Vector3(-2.9, 0.58, 1.45), Vector3(-1.95, 0.58, 1.45), Vector3(-2.05, 0.55, 1.8), Vector3(-2.85, 0.55, 1.8), Vector3(0, 1, 0))
	_teamflat(pt, T, -1.3, -0.5, 0.5, 1.24)
	_puffs(S, T, Vector3(-2.75, -0.5, 2.0))   # engine breather on the cab roof (posed frames only)
	L.cylf(pt, T, 0.1, 0.9, 0.52, 0.86, L.rp(STEEL_D), 10)                                 # drive head
	L.cylf(pt, T, 0.9, 1.1, 0.72, 0.86, L.rp(OCHRE), 12)                                   # casing collar
	L.hazard(pt, T, 0.92, 1.08, 0.86, 0.72, 12)
	var au := M.part(S, 1)
	L.cylf(au, T, 1.1, 3.5, 0.2, 0.86, L.rp(STEEL_D), 8)                                   # auger shaft
	for i in 6:                                                                            # flights
		var fq := (i + L.SPIN) * 0.38 if not SPIN12 else fposmod((i + L.SPIN) * 0.38, 6 * 0.38)
		L.cylf(au, T, 1.3 + fq, 1.38 + fq, 0.6, 0.86, L.rp(STEEL), 10, {"cap_t": 2})
		if SPIN12:   # spin layer: a bright edge on each flight so the screw reads as turning
			for j in 6:
				var th := TAU * (j / 6.0 + fq / 0.38)
				M.dpx(au, T, L.ring_pt(1.34 + fq, 0.86, 0.61, th), TOOTH, Vector3(0, cos(th), sin(th)))
	L.cylf(au, T, 3.5, 3.95, 0.42, 0.86, L.rp(STEEL), 8, {}, 0.06)                         # pilot bit
	M.dpx(au, T, Vector3(3.96, 0.0, 0.86), Color8(230, 226, 200))
	if HD:   # HD12: cab roof hatch, hull louvres, collar bolts, glinting auger shaft
		var up := Vector3(0, 0, 1)
		_hd_hatch(pt, T, Vector3(-2.6, -0.25, 1.99), Vector3(0.55, 0, 0), Vector3(0, 0.4, 0), up)
		_hd_hatch(pt, T, Vector3(-0.3, -0.5, 1.23), Vector3(0.7, 0, 0), Vector3(0, 0.45, 0), up)
		for s: float in [-1.0, 1.0]:
			_hd_vent(pt, T, Vector3(-1.3, s * 0.745, 0.45), Vector3(1.3, 0, 0), Vector3(0, 0, 0.3), 6, Vector3(0, s, 0))
		_hd_bolts(pt, T, 0.9, 0.86, 0.72, 14)
		_hd_skin(au, T, 1.1, 3.5, 0.86, 0.2, 4, 0.0, 7)
		_hd_cutter(au, T, 3.95, 0.86, 0.06, 3)


static func _teamflat(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], TEAMG, Vector3(0, 0, 1), true)


## MB-04 Delver: articulated three-segment shield that bends through tight turns. (The fold-out side cutter arm was
## removed on the owner's instruction, 2026-12-03.)
static func mb04(S: Array, T: Dictionary) -> void:
	var zc := 1.45
	var rad := 1.22
	var yaws := [0.0, 0.3, 0.62]
	var hl := [1.35, 1.3, 1.25]
	# The body is a chain: each segment follows the one ahead. Still, it holds the bent design pose. Moving, a wave
	# runs from the head to the tail (L.WAVE): side to side on the level, up and down when it climbs or dives.
	var still := L.WAVE < 0.0
	var poses: Array = []
	var bend := _p("bend") if POSE.has("bend") else 1.0   # posed: the chain bent the other way (-1) or less, for a turn
	var head := Vector3(3.0, 0.5 * bend, zc) if still else Vector3(3.6, 0.0, zc)
	var mean := Vector3.ZERO
	for i in 3:
		var a: float = yaws[i] * bend if still else (0.0 if L.WAVE_V else 0.44 * L.wave(i))
		var p: float = 0.0 if still or not L.WAVE_V else 0.3 * L.wave(i)
		var h: float = hl[i]
		var d := Vector3(cos(p) * cos(a), cos(p) * sin(a), sin(p))
		var ca := head - d * h                                                                # segment centre, on its axis
		head = ca - d * (h + 0.22)
		poses.append([ca - Vector3(-sin(p) * cos(a), -sin(p) * sin(a), cos(p)) * zc, a, p])
		mean += ca / 3.0
	var shift := Vector3.ZERO if still else Vector3(0.0, -mean.y, 0.3 - (mean.z - zc) if L.WAVE_V else 0.0)
	for i in 3:
		var a: float = poses[i][1]
		var h: float = hl[i]
		var Ti := M.sub(T, (poses[i][0] as Vector3) + shift, a, float(poses[i][2]))
		_trk(S, Ti, -h + 0.25, h - 0.25, 0.82, 0.45, 0.42)
		var pt := M.part(S, 1)
		L.cylf(pt, Ti, -h, h, rad, zc, L.rp(HULL if i != 1 else HULL_D), 14)
		L.cylf(pt, Ti, -h - 0.24, -h, rad * 0.8, zc, L.rp(DARK), 12)                      # bellows joint
		L.ring(pt, Ti, -h + 0.3, zc, rad, HULL_D if i != 1 else HULL)
		var po := 0.0   # posed: the pads of each segment push out in turn, a third of a cycle apart (inchworm gripping)
		if POSE.has("grip"):
			po = 0.14 * maxf(0.0, sin(TAU * (_p("grip") - i / 3.0)))
		L.bx(pt, Ti, -0.5, 0.5, rad - 0.05 + po, rad + 0.16 + po, zc - 0.5, zc + 0.5, L.rp(STEEL_D))   # gripper pad
		M.dline(pt, Ti, Vector3(-0.5, rad + 0.18 + po, zc), Vector3(0.5, rad + 0.18 + po, zc), STEEL, Vector3(0, 1, 0))
		if HD:   # HD12: segment skin, joint bolt rings, gripper pad tread
			_hd_skin(pt, Ti, -h, h, zc, rad, 10, 0.0, 20 + i)
			_hd_bolts(pt, Ti, -h + 0.05, zc, rad, 18)
			_hd_bolts(pt, Ti, h - 0.05, zc, rad, 18)
			for j in 5:
				M.dline(pt, Ti, Vector3(-0.45 + j * 0.22, rad + 0.18 + po, zc - 0.45), Vector3(-0.45 + j * 0.22, rad + 0.18 + po, zc + 0.45), SEAM, Vector3(0, 1, 0))
		if i == 1:
			_team(pt, Ti, -0.7, 0.7, zc, rad)
		if i == 2:
			L.rod(pt, Ti, Vector3(-h - 0.2, 0.0, zc - 0.5), Vector3(-h - 1.6, 0.3, 0.25), 0.2, L.rp(RUST), 6)   # spoil hose
			_puffs(S, Ti, Vector3(-0.6, 0.0, zc + rad + 0.05), 0.2)   # posed: power-pack breather on the tail segment
		if i == 0:
			L.hazard(pt, Ti, h - 0.3, h, zc, rad)
			L.cylf(pt, Ti, h, h + 0.3, rad + 0.03, zc, L.rp(STEEL_D), 14)
			L.cylf(pt, Ti, h + 0.3, h + 1.0, rad + 0.03, zc, L.rp(STEEL), 14, {}, 0.3)       # dome cutterhead
			for k in 3:
				for j in 8:
					M.dpx(pt, Ti, L.ring_pt(h + 0.42 + k * 0.2, zc, rad * (0.92 - k * 0.24), TAU * (j + k * 0.5 + L.SPIN) / 8.0), Color8(226, 222, 200))
			M.dline(pt, Ti, Vector3(0.2, 0.5, zc + rad * 0.86), Vector3(0.9, 0.5, zc + rad * 0.86), _lens(), Vector3(0, 0.5, 0.86))
			if HD:   # HD12: cutter-ring bolts
				_hd_bolts(pt, Ti, h + 0.28, zc, rad + 0.03, 20)


## MB-05 Badger: single-shield TBM scaled to an APC. Short fat armoured drum, full-face cutterhead, rear ramp, roof MG.
static func mb05(S: Array, T: Dictionary) -> void:
	_trk(S, T, -2.4, 2.0, 1.12, 0.62, 0.72)
	var pt := M.part(S, 1)
	var zc := 1.68
	L.cylf(pt, T, -2.3, 2.25, 1.45, zc, L.rp(HULL), 16)
	L.cylf(pt, T, -1.0, -0.75, 1.53, zc, L.rp(HULL_D), 16)
	L.cylf(pt, T, 0.85, 1.1, 1.53, zc, L.rp(HULL_D), 16)
	L.hazard(pt, T, 1.95, 2.25, zc, 1.45)
	_team(pt, T, -0.5, 0.5, zc, 1.45)
	L.cylf(pt, T, 2.25, 2.55, 1.47, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 2.55, zc, 1.47, 4, "spoke", PI / 4.0)
	_spin12(S, pt, T, 2.55, zc, 1.47, 4, PI / 4.0)
	var rm := M.part(S, 1)
	L.beam(rm, T, Vector3(-2.3, 0.0, 1.0), Vector3(-3.7, 0.0, 0.1), 1.9, 0.12, L.rp(STEEL_D))   # troop ramp, lowered
	if HD:   # HD12: armour skin, bolt rings, cutter teeth, roof hatches, rear vents, ramp ribs and chevrons
		_hd_skin(pt, T, -2.3, 1.95, zc, 1.45, 10, 0.0, 5)
		for f: float in [-0.75, 1.1]:
			_hd_bolts(pt, T, f, zc, 1.53, 18)
		_hd_bolts(pt, T, 2.25, zc, 1.47, 20)
		_hd_cutter(pt, T, 2.55, zc, 1.47, 4, PI / 4.0)
		var up := Vector3(0, 0, 1)
		for f: float in [-1.9, -0.3]:
			var a := L.ring_pt(f, zc, 1.465, PI * 0.5 + 0.2)
			_hd_hatch(pt, T, a, Vector3(0.6, 0, 0), L.ring_pt(f, zc, 1.465, PI * 0.5 - 0.2) - a, up)
		for s: float in [-1.0, 1.0]:
			var t := PI * 0.5 + s * 0.62
			var a := L.ring_pt(-2.2, zc, 1.47, t)
			_hd_vent(pt, T, a, Vector3(0.7, 0, 0), L.ring_pt(-2.2, zc, 1.47, t + s * 0.22) - a, 5, Vector3(0, cos(t), sin(t)))
		_hd_ramp(rm, T, Vector3(-2.3, 0.0, 1.0), Vector3(-3.7, 0.0, 0.1), 1.9, 0.12)
	var g := M.part(S, 2)
	if not POSE.is_empty():
		_badger_rws(S, T)
		return
	L.cylz(g, T, 0.3, 0.0, 3.1, _rws_z() - 0.16, 0.36, L.rp(STEEL_D), 8)                      # remote weapon station
	L.bx(g, T, 0.05, 0.7, -0.18, 0.18, _rws_z() - 0.16, _rws_z() + 0.16, L.rp(HULL_D))
	if RWS_THICK:
		_rws_barrel(g, M.sub(T, Vector3(0.05, 0.0, _rws_z()), 0.0), 0.0)
	else:
		L.rod(g, T, Vector3(0.7, 0.0, 3.48), Vector3(1.9, 0.0, 3.5), 0.05, L.rp(DARK), 4)
	L.bx(g, T, 0.2, 0.5, 0.18, 0.42, _rws_z() - 0.16, _rws_z() + 0.06, L.rp(DARK))
	_hd_box(g, T, 0.05, 0.7, -0.18, 0.18, _rws_z() - 0.16, _rws_z() + 0.16, 9)


## Badger's roof weapon station with its moving parts (ANIM12): it traverses on its ring (yaw), the cradle elevates
## on its trunnion (elev), the heavy machine gun runs back in the cradle (recoil), flashes and throws cases to the
## right; to reload the cradle tips up, the ammo box lid opens and the box slides out on its tray (mag), the
## charging handle is pulled (cock).
static func _badger_rws(S: Array, T: Dictionary) -> void:
	var g := M.part(S, 2)
	var Ty := M.sub(T, Vector3(0.3, 0.0, 0.0), _p("yaw"))
	L.cylz(g, Ty, 0.0, 0.0, 3.1, _rws_z() - 0.16, 0.36, L.rp(STEEL_D), 8)
	var Te := M.sub(Ty, Vector3(-0.25, 0.0, _rws_z()), 0.0, _p("elev"))
	L.bx(g, Te, 0.0, 0.65, -0.18, 0.18, -0.16, 0.16, L.rp(HULL_D))
	_hd_box(g, Te, 0.0, 0.65, -0.18, 0.18, -0.16, 0.16, 9)
	var rb := _p("recoil")
	if RWS_THICK:
		_rws_barrel(g, Te, rb)
	else:
		L.rod(g, Te, Vector3(0.65 - rb, 0.0, 0.02), Vector3(1.85 - rb, 0.0, 0.04), 0.05, L.rp(DARK), 4)
	var mg := _p("mag")
	L.bx(g, Te, 0.15, 0.45, 0.18 + mg, 0.42 + mg, -0.16, 0.06, L.rp(DARK))              # ammo box
	if _p("lid") > 0.0:
		var a := _p("lid") * PI * 0.6
		var h := 0.18 + mg
		M.dpoly(g, Te, [Vector3(0.15, h, 0.07), Vector3(0.45, h, 0.07), Vector3(0.45, h + 0.24 * cos(a), 0.07 + 0.24 * sin(a)),
			Vector3(0.15, h + 0.24 * cos(a), 0.07 + 0.24 * sin(a))], STEEL)
		M.dline(g, Te, Vector3(0.3, 0.2, 0.08), Vector3(0.38, 0.02, 0.12), BRASS)              # belt end in the feed tray
	if POSE.has("cock"):
		L.rod(g, Te, Vector3(0.45, -0.2, 0.04), Vector3(0.45 - 0.35 * _p("cock"), -0.3, 0.04), 0.03, L.rp(STEEL), 3)
	_flash(S, Te, Vector3((RWS_TIP + 0.03 if RWS_THICK else 1.88) - rb, 0.0, 0.04), Vector3(1, 0, 0), 0.26)
	_case(S, Te, Vector3(0.45, 0.2, 0.06), 1.0)


## artfix12: the roof gun's barrel, thick enough to show at 1x in all 8 facings (the 0.05 m rod drew no pixel of its
## own, so the muzzle point sat on the hull). A .50 cal on a remote weapon station (Kongsberg Protector, M151 on
## Stryker / M1117): a ribbed barrel jacket at the receiver, the barrel, a flash hider at the tip. Drawn about twice
## its real thickness so it reads at game scale; light steel grey and raised on its cradle so it shows against the
## olive hull and its dark outline.
## ON by owner decision 2026-12-08 (board fact owner.authority seq 3220): the Badger idle picture changes and its
## cell grows from 92x74 to 92x76. With RWS_THICK false the old 0.05 m dark rod at 3.46 m is drawn.
const RWS_THICK := true
const RWS_TIP := 2.0
const RWS_Z := 3.6   # cradle trunnion height: the gun about 0.47 m over the 3.13 m roof, as on a Protector RWS (was 3.46)


static func _rws_z() -> float:
	return RWS_Z if RWS_THICK else 3.46


static func _rws_barrel(g, Te: Dictionary, rb: float) -> void:
	L.rod(g, Te, Vector3(0.6 - rb, 0.0, 0.02), Vector3(1.15 - rb, 0.0, 0.03), 0.1, L.rp(STEEL), 6)          # jacket
	L.rod(g, Te, Vector3(1.15 - rb, 0.0, 0.03), Vector3(RWS_TIP - 0.14 - rb, 0.0, 0.04), 0.075, L.rp(STEEL), 6)
	L.rod(g, Te, Vector3(RWS_TIP - 0.14 - rb, 0.0, 0.04), Vector3(RWS_TIP - rb, 0.0, 0.04), 0.1, L.rp(DARK), 6)   # flash hider


## MB-06 Striker: hard-rock dome with a thermal spallation torch ring. Faceted hull, cooling-fin comb and stacks aft.
static func mb06(S: Array, T: Dictionary) -> void:
	_trk(S, T, -3.2, 1.6, 1.0, 0.5, 0.62)
	var pt := M.part(S, 1)
	var zc := 1.45
	M.cyl(pt, T, Vector3(0.4, 0, zc), Vector3(1, 0, 0), 1.18, 1.8, 6, L.rp(HULL), {}, 0.0)   # hex pressure hull
	_teamflat(pt, T, -0.6, 0.4, 0.45, zc + 1.03)
	L.cylf(pt, T, 2.2, 2.5, 1.3, zc, L.rp(STEEL_D), 14)                                    # torch ring
	for i in 14:
		var t := TAU * i / 14.0
		M.dpx(pt, T, L.ring_pt(2.53, zc, 1.18, t), HOT if (i + int(_p("torch"))) % 2 == 0 else HOT_L, Vector3(1, 0, 0))
	L.ring(pt, T, 2.35, zc, 1.3, HOT if _p("torch") < 1.0 else HOT_L, 14)
	L.cylf(pt, T, 2.5, 3.4, 1.08, zc, L.rp(STEEL), 14, {}, 0.62)                           # dome
	L.cylf(pt, T, 3.4, 4.0, 0.62, zc, L.rp(STEEL), 12, {}, 0.2)
	L.cutter_face(pt, T, 4.0, zc, 0.2, 3, "spoke")
	_spin12(S, pt, T, 4.0, zc, 0.2, 3)
	if not SPIN12:
		for i in 10:   # disc cutters on the dome
			var t := TAU * i / 10.0
			M.dpx(pt, T, L.ring_pt(2.95, zc, 0.88, t), Color8(226, 222, 200), Vector3(0.6, cos(t), sin(t)))
			M.dpx(pt, T, L.ring_pt(3.65, zc, 0.46, t + 0.3), Color8(226, 222, 200), Vector3(0.6, cos(t), sin(t)))
	else:   # spin layer: the dome turns with the centre bit (a third of a turn per loop: 9 and 6 discs, whole steps)
		for i in 9:
			var t := TAU * (i + 3.0 * L.SPIN) / 9.0
			M.dpx(pt, T, L.ring_pt(2.95, zc, 0.88, t), TOOTH, Vector3(0.6, cos(t), sin(t)))
			M.dpx(pt, T, L.ring_pt(3.3, zc, 0.7, t + PI / 9.0), MUCK, Vector3(0.6, cos(t), sin(t)))
		for i in 6:
			var t := TAU * (i + 2.0 * L.SPIN) / 6.0 + 0.3
			M.dpx(pt, T, L.ring_pt(3.65, zc, 0.46, t), TOOTH, Vector3(0.6, cos(t), sin(t)))
	var rd := M.part(S, 1)
	L.bx(rd, T, -3.5, -1.4, -1.28, 1.28, 0.62, 2.0, L.rp(HULL_D))                          # heat exchanger
	for i in 7:   # cooling fins
		L.bx(rd, T, -3.4 + i * 0.29, -3.3 + i * 0.29, -1.15, 1.15, 2.0, 3.3, L.rp(STEEL_D), Vector3.ZERO, {"edge": false})
	var hf := _p("torch") >= 1.0   # the glow in the exchanger flickers with the torch ring
	M.dline(rd, T, Vector3(-3.4, 1.29, 1.2), Vector3(-1.5, 1.29, 1.2), HOT if not hf else HOT_L, Vector3(0, 1, 0))
	M.dline(rd, T, Vector3(-3.4, 1.29, 1.5), Vector3(-1.5, 1.29, 1.5), Color8(170, 80, 40) if not hf else HOT, Vector3(0, 1, 0))
	for s in [-1.0, 1.0]:
		L.cylz(pt, T, -1.0, s * 0.7, 2.4, 4.1, 0.17, L.rp(DARK), 6)                       # exhaust stacks
		_puffs(S, T, Vector3(-1.0, s * 0.7, 4.15), 0.22)
	if HD:   # HD12: torch-ring bolts, centre-bit teeth, exchanger seams, chevrons and louvres, stack heat bands
		_hd_bolts(pt, T, 2.2, zc, 1.3, 20)
		_hd_bolts(pt, T, 2.5, zc, 1.3, 20)
		_hd_cutter(pt, T, 4.0, zc, 0.2, 3)
		_hd_box(rd, T, -3.5, -1.4, -1.28, 1.28, 0.62, 2.0, 8)
		_hd_stripes(rd, T, Vector3(-3.4, 1.295, 0.7), Vector3(1.9, 0, 0), Vector3(0, 0, 0.2), 10, Vector3(0, 1, 0))
		_hd_vent(rd, T, Vector3(-3.4, -1.295, 1.0), Vector3(1.9, 0, 0), Vector3(0, 0, 0.7), 7, Vector3(0, -1, 0))
		for s: float in [-1.0, 1.0]:
			for zz: float in [3.3, 3.9]:
				for i in 8:
					var t := TAU * i / 8.0
					M.dline(pt, T, Vector3(-1.0 + 0.18 * cos(t), s * 0.7 + 0.18 * sin(t), zz), Vector3(-1.0 + 0.18 * cos(t + TAU / 8.0), s * 0.7 + 0.18 * sin(t + TAU / 8.0), zz),
						Color8(150, 92, 52), Vector3(cos(t + PI / 8.0), sin(t + PI / 8.0), 0))


## MB-07 Watchdog: seismic listening carrier. Low hull on four spread outriggers, array mast, autocannon station, probe drill.
static func mb07(S: Array, T: Dictionary) -> void:
	_trk(S, T, -2.3, 2.1, 1.05, 0.5, 0.6)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.4, 2.2, -1.3, 1.3, 0.45, 1.3, L.rp(HULL), Vector3(0.7, 0.3, 0.25))
	_teamflat(pt, T, -0.4, 0.3, 0.7, 1.32)
	for sf in [-1.0, 1.0]:
		for sr in [-1.0, 1.0]:
			var og := M.part(S, 1)
			var a := Vector3(sf * 1.5, sr * 1.0, 1.05)
			var b := Vector3(sf * 2.7, sr * 2.8, 0.55)
			L.beam(og, T, a, b, 0.2, 0.2, L.rp(OCHRE))
			var lp := _p("lift_pad")   # posed: the geophone legs draw up off the ground to drive
			L.rod(og, T, b, Vector3(b.x, b.y, 0.12 + lp), 0.09, L.rp(STEEL))
			L.cylz(og, T, b.x, b.y, 0.0 + lp, 0.14 + lp, 0.42, L.rp(STEEL_D), 8)                      # geophone pad
	var ms := M.part(S, 2)
	L.rod(ms, T, Vector3(-1.1, 0.0, 1.3), Vector3(-1.1, 0.0, 4.4), 0.1, L.rp(STEEL_D))     # listening mast
	L.bx(ms, T, -1.2, -1.06, -0.8, 0.8, 3.4, 4.4, L.rp(DARK))                              # array panel
	for i in 4:
		for j in 3:
			var lit := POSE.has("scan") and i == int(_p("scan"))   # posed: the array sweeps, one column lit at a time
			M.dpx(ms, T, Vector3(-1.04, -0.6 + i * 0.4, 3.6 + j * 0.3), LENS_HI if lit else LENS, Vector3(1, 0, 0))
	L.rod(ms, T, Vector3(-1.1, 0.0, 2.4), Vector3(-0.3, 0.0, 1.3), 0.05, L.rp(STEEL_D), 3)
	var g := M.part(S, 2)
	if not POSE.is_empty():
		_watchdog_rws(S, T)
	else:
		L.cylz(g, T, 0.7, 0.0, 1.3, 1.5, 0.45, L.rp(STEEL_D), 8)                               # remote weapon station
		L.bx(g, T, 0.35, 1.15, -0.28, 0.28, 1.5, 1.9, L.rp(HULL_D), Vector3(0.15, 0.05, 0.05))
		L.rod(g, T, Vector3(1.15, 0.0, 1.72), Vector3(3.0, 0.0, 1.76), 0.06, L.rp(DARK), 4)
	var dr := M.part(S, 1)
	L.bx(dr, T, 1.9, 2.3, 0.75, 1.15, 0.9, 1.5, L.rp(STEEL_D))                             # probe drill
	L.rod(dr, T, Vector3(2.1, 0.95, 1.5), Vector3(2.1, 0.95, 2.5), 0.06, L.rp(STEEL))
	L.rod(dr, T, Vector3(2.1, 0.95, 0.9), Vector3(2.1, 0.95, 0.0), 0.09, L.rp(STEEL))
	for i in 2:   # flutes on the turning probe drill
		M.dpx(dr, T, Vector3(2.2, 0.95, 0.15 + 0.35 * (i + L.SPIN)), DARK, Vector3(1, 0, 0))
	if SPIN12:   # spin layer: probe drill and spindle turning, two helical flutes (half a turn per loop)
		_spin_rod(dr, T, Vector3(2.1, 0.95, 2.5), Vector3(2.1, 0.95, 1.5), 0.15, 0.77)   # close-out: was r 0.06
		_spin_rod(dr, T, Vector3(2.1, 0.95, 0.9), Vector3(2.1, 0.95, 0.0), 0.15, 0.77)   # was r 0.09
	if HD:   # HD12: deck hatches and engine louvres, outrigger chevrons, probe-drill housing seams, station seams
		var up := Vector3(0, 0, 1)
		_hd_hatch(pt, T, Vector3(-2.0, -0.95, 1.31), Vector3(0.75, 0, 0), Vector3(0, 0.6, 0), up)
		_hd_hatch(pt, T, Vector3(-2.0, 0.35, 1.31), Vector3(0.75, 0, 0), Vector3(0, 0.6, 0), up)
		_hd_vent(pt, T, Vector3(-0.9, 0.76, 1.31), Vector3(0.65, 0, 0), Vector3(0, 0.26, 0), 5, up)
		_hd_vent(pt, T, Vector3(-0.9, -1.02, 1.31), Vector3(0.65, 0, 0), Vector3(0, 0.26, 0), 5, up)
		_hd_box(dr, T, 1.9, 2.3, 0.75, 1.15, 0.9, 1.5, 12)
		if POSE.is_empty():
			_hd_box(g, T, 0.35, 1.15, -0.28, 0.28, 1.5, 1.85, 13)
		for sf: float in [-1.0, 1.0]:
			for sr: float in [-1.0, 1.0]:
				var og := M.part(S, 1)
				var a := Vector3(sf * 1.5, sr * 1.0, 1.05)
				var b := Vector3(sf * 2.7, sr * 2.8, 0.55)
				var pp := Vector3(a.y - b.y, b.x - a.x, 0.0).normalized() * 0.09
				for j in 6:   # black bands across the ochre leg
					var q := a.lerp(b, 0.15 + 0.14 * j) + Vector3(0, 0, 0.11)
					M.dline(og, T, q - pp, q + pp, HAZ_K, up)


## Watchdog's autocannon station with its moving parts (ANIM12): traverse (yaw) and elevation (elev), the barrel
## runs back through the mantlet on firing (recoil), flash and a case thrown left; to reload the cradle lifts to
## the loading angle and a fresh box magazine is offered up from below into the left of the receiver (mag = metres
## still to travel), then the bolt is cocked (cock).
static func _watchdog_rws(S: Array, T: Dictionary) -> void:
	var g := M.part(S, 2)
	var Ty := M.sub(T, Vector3(0.7, 0.0, 0.0), _p("yaw"))
	L.cylz(g, Ty, 0.0, 0.0, 1.3, 1.5, 0.45, L.rp(STEEL_D), 8)
	var Te := M.sub(Ty, Vector3(-0.35, 0.0, 1.7), 0.0, _p("elev"))
	L.bx(g, Te, 0.0, 0.8, -0.28, 0.28, -0.2, 0.2, L.rp(HULL_D), Vector3(0.15, 0.05, 0.05))
	_hd_box(g, Te, 0.0, 0.8, -0.28, 0.28, -0.2, 0.15, 13)
	var rb := _p("recoil")
	L.rod(g, Te, Vector3(0.8 - rb, 0.0, 0.02), Vector3(2.65 - rb, 0.0, 0.06), 0.06, L.rp(DARK), 4)
	L.cylf(g, Te, 2.5 - rb, 2.68 - rb, 0.09, 0.06, L.rp(STEEL_D), 6)                        # muzzle brake rides with the barrel
	if POSE.has("mag"):
		var mg := _p("mag")
		L.bx(g, Te, 0.2, 0.62, -0.5 - mg * 0.4, -0.28 - mg * 0.4, -0.3 - mg, 0.05 - mg, L.rp(DARK))
		M.dline(g, Te, Vector3(0.25, -0.5 - mg * 0.4, 0.0 - mg), Vector3(0.57, -0.5 - mg * 0.4, 0.0 - mg), BRASS, Vector3(0, -1, 0))
	if POSE.has("cock"):
		L.rod(g, Te, Vector3(0.6, 0.29, 0.1), Vector3(0.6 - 0.4 * _p("cock"), 0.36, 0.1), 0.035, L.rp(STEEL), 3)
	_flash(S, Te, Vector3(2.7 - rb, 0.0, 0.06), Vector3(1, 0, 0), 0.34)
	_case(S, Te, Vector3(0.5, -0.3, 0.1), -1.0)


## MB-08 Ironclad: double-shield TBM. Two drums on a telescopic joint, troop cabin, flat vehicle deck, upright tail ramp.
static func mb08(S: Array, T: Dictionary) -> void:
	_trk(S, T, 1.2, 5.0, 1.12, 0.56, 0.6)
	_trk(S, T, -5.5, -0.9, 1.12, 0.56, 0.6)
	var pt := M.part(S, 1)
	var zc := 1.62
	var tl := _p("thrust")   # posed (<= 0): the front shield drawn back on the telescopic joint, re-set for the next stroke
	L.cylf(pt, T, 2.9 + tl, 5.1 + tl, 1.42, zc, L.rp(HULL), 16)
	L.hazard(pt, T, 4.8 + tl, 5.1 + tl, zc, 1.42)
	L.cylf(pt, T, 5.1 + tl, 5.4 + tl, 1.44, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 5.4 + tl, zc, 1.44, 6, "disc")
	_spin12(S, pt, T, 5.4 + tl, zc, 1.44, 6)
	L.cylf(pt, T, 2.2, 2.9, 1.15, zc, L.rp(DARK), 14)                                      # telescopic joint
	L.ring(pt, T, 2.45, zc, 1.15, STEEL_D)
	L.ring(pt, T, 2.7, zc, 1.15, STEEL_D)
	L.cylf(pt, T, -0.2, 2.2, 1.42, zc, L.rp(HULL), 16)                                     # gripper shield
	_team(pt, T, 0.6, 1.4, zc, 1.42)
	for s in [-1.0, 1.0]:
		var go := 0.1 * _p("grip")   # posed: the shoes clamp out against the bore during the stroke
		L.bx(pt, T, 0.3, 1.7, s * (1.47 + go) - 0.1, s * (1.47 + go) + 0.1, 0.95, 2.3, L.rp(STEEL_D))    # gripper shoes
	var dk := M.part(S, 1)
	L.bx(dk, T, -5.7, -0.2, -1.42, 1.42, 0.58, 0.92, L.rp(HULL_D))                         # vehicle deck
	L.bx(dk, T, -1.9, -0.2, -1.32, 1.32, 0.92, 2.35, L.rp(HULL), Vector3(0.0, 0.45, 0.15)) # troop cabin
	L.glass(dk, T, Vector3(-1.5, 1.3, 1.6), Vector3(-0.5, 1.3, 1.6), Vector3(-0.5, 1.24, 1.95), Vector3(-1.4, 1.24, 1.95), Vector3(0, 1, 0))
	_puffs(S, T, Vector3(-1.6, -0.9, 2.4), 0.25)   # posed: cabin power-pack exhaust
	for i in 3:   # tie-down chevrons on the deck
		var f := -5.0 + i * 1.0
		M.dline(dk, T, Vector3(f, -0.9, 0.93), Vector3(f + 0.4, 0.0, 0.93), OCHRE, Vector3(0, 0, 1))
		M.dline(dk, T, Vector3(f, 0.9, 0.93), Vector3(f + 0.4, 0.0, 0.93), OCHRE, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		L.rod(dk, T, Vector3(-5.6, s * 1.38, 1.4), Vector3(-2.0, s * 1.38, 1.4), 0.04, L.rp(STEEL), 3)
		for i in 4:
			L.rod(dk, T, Vector3(-5.6 + i * 1.2, s * 1.38, 0.92), Vector3(-5.6 + i * 1.2, s * 1.38, 1.4), 0.04, L.rp(STEEL), 3)
	L.beam(dk, T, Vector3(-5.7, 0.0, 0.9), Vector3(-6.1, 0.0, 2.6), 2.7, 0.12, L.rp(STEEL_D))   # tail ramp, raised
	if HD:   # HD12: shield skins and bolt rings, disc-cutter teeth, deck seams, cabin roof hatch, ramp ribs
		_hd_skin(pt, T, 2.9 + tl, 4.8 + tl, zc, 1.42, 12, 0.0, 13)
		_hd_skin(pt, T, -0.2, 2.2, zc, 1.42, 12, 0.0, 14)
		_hd_bolts(pt, T, 5.1 + tl, zc, 1.44, 24)
		_hd_bolts(pt, T, 2.9 + tl, zc, 1.42, 24)
		_hd_cutter(pt, T, 5.4 + tl, zc, 1.44, 6)
		_hd_box(dk, T, -5.7, -0.2, -1.42, 1.42, 0.58, 0.92, 15)
		_hd_hatch(dk, T, Vector3(-1.25, -0.5, 2.36), Vector3(0.65, 0, 0), Vector3(0, 0.55, 0), Vector3(0, 0, 1))
		_hd_vent(dk, T, Vector3(-1.85, -1.33, 1.1), Vector3(1.0, 0, 0), Vector3(0, 0, 0.45), 5, Vector3(0, -1, 0))
		_hd_ramp(dk, T, Vector3(-5.7, 0.0, 0.9), Vector3(-6.1, 0.0, 2.6), 2.7, 0.12)


## MB-09 Titan: main-beam gripper machine. Big disc cutterhead on an open girder, side gripper shoes, two bolting rigs.
static func mb09(S: Array, T: Dictionary) -> void:
	_trk(S, T, 1.5, 3.7, 0.9, 0.5, 0.55)
	_trk(S, T, -4.5, -2.5, 0.9, 0.5, 0.55)
	var pt := M.part(S, 1)
	var zc := 2.0
	L.cylf(pt, T, 3.1, 4.3, 1.75, zc, L.rp(HULL), 16)
	L.hazard(pt, T, 4.0, 4.3, zc, 1.75)
	_team(pt, T, 3.3, 3.8, zc, 1.75)
	L.cylf(pt, T, 4.3, 4.8, 1.88, zc, L.rp(STEEL_D), 18)
	L.cutter_face(pt, T, 4.8, zc, 1.88, 8, "disc")
	_spin12(S, pt, T, 4.8, zc, 1.88, 8)
	var bm := M.part(S, 1)
	L.bx(bm, T, -4.7, 3.1, -0.45, 0.45, 1.5, 2.4, L.rp(OCHRE))                             # main beam
	for i in 9:   # lattice on the beam side
		var f := -4.5 + i * 0.82
		M.dline(bm, T, Vector3(f, 0.46, 1.55), Vector3(f + 0.82, 0.46, 2.35), Color8(108, 86, 44), Vector3(0, 1, 0))
	L.bx(bm, T, -5.0, 3.0, -0.26, 0.26, 2.4, 2.56, L.rp(DARK))                             # muck conveyor
	if POSE.has("feed"):   # posed: muck riding the belt aft from the cutterhead
		for i in 11:
			var f := 2.8 - fposmod(float(i) * 0.72 + _p("feed"), 7.92)
			M.dpx(bm, T, Vector3(f, -0.08 + 0.16 * (i % 2), 2.58), Color8(120, 104, 80), Vector3(0, 0, 1))
	for f in [-4.2, 2.1]:
		for s in [-1.0, 1.0]:
			L.bx(bm, T, f - 0.2, f + 0.2, s * 0.7 - 0.2, s * 0.7 + 0.2, 0.5, 1.5, L.rp(STEEL_D))   # support legs
	for s in [-1.0, 1.0]:
		var gp := M.part(S, 1)
		var gf := -_p("thrust")             # posed: the beam slides forward through the clamped grippers, so they fall aft
		var gr := 0.32 * (1.0 - _p("grip")) if POSE.has("grip") else 0.0   # and draw in off the wall to re-set
		L.rod(gp, T, Vector3(-0.2 + gf, s * 0.45, 1.95), Vector3(-0.2 + gf, s * (1.8 - gr), 1.95), 0.18, L.rp(STEEL), 6)   # gripper ram
		L.bx(gp, T, -1.1 + gf, 0.7 + gf, s * (1.95 - gr) - 0.16, s * (1.95 - gr) + 0.16, 1.15, 2.75, L.rp(STEEL_D))               # gripper shoe
		var rg := M.part(S, 2)
		var a := Vector3(2.5, s * 0.6, 2.4)
		var b := Vector3(2.9, s * 1.5, 4.3)
		L.beam(rg, T, a, b, 0.2, 0.2, L.rp(OCHRE))                                         # rock-bolting rig
		L.rod(rg, T, b, b + (b - a).normalized() * (0.9 + _p("bolt") * (1.0 if s > 0.0 else 0.6)), 0.05, L.rp(STEEL), 3)
	var cb := M.part(S, 1)
	L.bx(cb, T, -4.5, -3.3, -0.62, 0.62, 2.56, 3.35, L.rp(HULL), Vector3(0.1, 0.1, 0.06))  # operator cabin
	L.glass(cb, T, Vector3(-4.3, 0.63, 2.8), Vector3(-3.5, 0.63, 2.8), Vector3(-3.5, 0.6, 3.15), Vector3(-4.3, 0.6, 3.15), Vector3(0, 1, 0))
	_puffs(S, T, Vector3(-4.2, -0.4, 3.4), 0.22)   # posed: cabin pack exhaust
	if HD:   # HD12: shield skin, bolt rings, disc-cutter teeth, beam seams, cabin roof hatch, gripper-shoe tread
		_hd_skin(pt, T, 3.1, 4.0, zc, 1.75, 12, 0.0, 16)
		_hd_bolts(pt, T, 4.55, zc, 1.88, 28)
		_hd_bolts(pt, T, 3.12, zc, 1.75, 24)
		_hd_cutter(pt, T, 4.8, zc, 1.88, 8)
		_hd_box(bm, T, -4.7, 3.1, -0.45, 0.45, 1.5, 2.4, 17)
		_hd_hatch(cb, T, Vector3(-4.3, -0.4, 3.36), Vector3(0.6, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			var gp := M.part(S, 1)
			var gf := -_p("thrust")
			var gr := 0.32 * (1.0 - _p("grip")) if POSE.has("grip") else 0.0
			var y := s * (1.95 - gr) + s * 0.17
			for j in 7:
				var f := -1.0 + gf + j * 0.27
				M.dline(gp, T, Vector3(f, y, 1.2), Vector3(f, y, 2.7), SEAM, Vector3(0, s, 0))
			M.dline(gp, T, Vector3(-1.05 + gf, y, 2.7), Vector3(0.65 + gf, y, 2.7), GLINT_S, Vector3(0, s, 0))


## MB-10 Leviathan: mega-shield on crawlers. The giant of the fleet, after the 17.6 m Mixshield class of record
## machines: one cutterhead as tall as a house on a short thick shield, carried on four crawler units, with a tail
## skin and a two-deck backup gantry (control cabin, ventilation duct, slurry lines) coupled behind it.
static func mb10(S: Array, T: Dictionary) -> void:
	_trk(S, T, 0.6, 4.9, 3.2, 1.4, 1.2)
	_trk(S, T, -8.6, -2.6, 2.6, 1.2, 1.0)
	var zc := 4.6
	var R := 4.0
	var pt := M.part(S, 1)
	L.bx(pt, T, 0.4, 5.0, -3.6, 3.6, 1.0, 2.2, L.rp(HULL_D), Vector3(0.3, 0.3, 0.5))        # crawler cradle
	L.cylf(pt, T, 0.6, 5.2, R, zc, L.rp(HULL), 22)                                          # shield
	for f: float in [1.6, 2.8, 4.0]:
		L.ring(pt, T, f, zc, R, HULL_D, 28)
	L.hazard(pt, T, 4.55, 5.2, zc, R, 22)
	_team(pt, T, 2.0, 3.4, zc, R)
	L.cylf(pt, T, 5.2, 6.0, R + 0.1, zc, L.rp(STEEL_D), 24)                                 # cutterhead
	L.cutter_face(pt, T, 6.0, zc, R + 0.1, 8, "disc", PI / 8.0)
	_spin12(S, pt, T, 6.0, zc, R + 0.1, 8, PI / 8.0)
	for i in 8:                                                                             # muck openings between the spokes
		var a := TAU * (i + 0.5 + L.SPIN) / 8.0 + PI / 8.0
		M.dpoly(pt, T, [L.ring_pt(6.04, zc, 1.3, a - 0.14), L.ring_pt(6.04, zc, 3.5, a - 0.09), L.ring_pt(6.04, zc, 3.5, a + 0.09), L.ring_pt(6.04, zc, 1.3, a + 0.14)],
			Color8(24, 24, 22), Vector3(1, 0, 0))
	for i in 16:                                                                            # gauge cutters round the rim
		M.dpx(pt, T, L.ring_pt(6.05, zc, R - 0.1, TAU * i / 16.0), Color8(226, 222, 200), Vector3(1, 0, 0))
	L.cylf(pt, T, 6.0, 6.3, 0.75, zc, L.rp(STEEL), 10, {}, 0.4)                             # centre nose
	if POSE.has("rim"):   # posed (boring): the muck buckets round the rim of the turning head pass by in profile
		for i in 16:
			var a := TAU * (i + L.SPIN * 2.0) / 16.0
			M.dline(pt, T, L.ring_pt(5.25, zc, R + 0.12, a), L.ring_pt(5.95, zc, R + 0.12, a), Color8(30, 30, 28) if i % 2 == 0 else Color8(200, 196, 180),
				Vector3(0, cos(a), sin(a)))
	var tl := M.part(S, 1)
	L.cylf(tl, T, -1.6, 0.6, 3.5, zc - 0.3, L.rp(HULL_D), 20)                               # tail skin
	L.ring(tl, T, -0.5, zc - 0.3, 3.5, DARK, 24)
	L.ring(tl, T, -0.42, zc - 0.3, 3.5, DARK, 24)
	L.cylf(tl, T, -2.2, -1.6, 2.6, zc - 0.5, L.rp(DARK), 16)                                # coupling
	var gt := M.part(S, 1)
	var fr: Array = L.rp(OCHRE)
	L.bx(gt, T, -9.2, -2.0, -2.4, 2.4, 1.0, 1.5, L.rp(HULL_D))                              # lower deck
	for f: float in [-8.8, -5.6, -2.4]:
		for s: float in [-1.0, 1.0]:
			L.beam(gt, T, Vector3(f, s * 2.2, 1.5), Vector3(f, s * 2.2, 5.0), 0.28, 0.28, fr)   # gantry legs
	L.bx(gt, T, -9.2, -2.0, -2.5, 2.5, 5.0, 5.3, L.rp(HULL_D))                              # upper deck
	for s: float in [-1.0, 1.0]:
		L.rod(gt, T, Vector3(-9.1, s * 2.45, 6.2), Vector3(-2.1, s * 2.45, 6.2), 0.04, L.rp(STEEL), 3)   # handrail
		for i in 5:
			L.rod(gt, T, Vector3(-9.1 + i * 1.75, s * 2.45, 5.3), Vector3(-9.1 + i * 1.75, s * 2.45, 6.2), 0.04, L.rp(STEEL), 3)
	L.bx(gt, T, -8.2, -6.2, -1.8, 0.2, 1.5, 3.4, L.rp(DARK))                                # transformer
	L.cylf(gt, T, -5.6, -2.6, 0.75, 2.4, L.rp(PIPE_B), 10, {}, -1.0, 1.2)                   # slurry pump tank
	L.cylf(gt, T, -5.6, -2.6, 0.75, 2.4, L.rp(RUST), 10, {}, -1.0, -1.0)
	L.rod(gt, T, Vector3(-9.6, 2.1, 1.9), Vector3(-0.2, 3.3, 2.6), 0.2, L.rp(PIPE_B), 6)    # slurry feed line
	L.rod(gt, T, Vector3(-9.6, 2.1, 2.5), Vector3(-0.2, 3.3, 3.3), 0.2, L.rp(RUST), 6)      # slurry return line
	var up := M.part(S, 2)
	L.bx(up, T, -5.0, -2.4, 0.1, 2.3, 5.3, 6.9, L.rp(HULL), Vector3(0.4, 0.1, 0.12))        # control cabin
	L.glass(up, T, Vector3(-4.7, 2.32, 5.9), Vector3(-2.9, 2.32, 5.9), Vector3(-3.0, 2.26, 6.6), Vector3(-4.7, 2.26, 6.6), Vector3(0, 1, 0))
	M.dpoly(up, T, [Vector3(-2.38, 0.3, 5.9), Vector3(-2.38, 2.1, 5.9), Vector3(-2.7, 2.0, 6.65), Vector3(-2.7, 0.4, 6.65)], Color8(70, 120, 140), Vector3(1, 0, 0.4))
	L.cylf(up, T, -9.6, -2.2, 0.7, 6.1, L.rp(Color8(206, 176, 70)), 10, {}, -1.0, -1.3)     # ventilation duct
	for i in 6:
		L.ring(up, T, -9.0 + i * 1.3, 6.1, 0.7, Color8(150, 126, 50), 12, -1.3)
	if POSE.has("fan"):   # posed: the ventilation fan turning in the open end of the duct
		for j in 3:
			var t := (_p("fan") + j / 3.0) * TAU
			M.dline(up, T, Vector3(-9.63, -1.3, 6.1), L.ring_pt(-9.63, 6.1, 0.62, t, -1.3), STEEL, Vector3(-1, 0, 0))
			M.dline(up, T, L.ring_pt(-9.63, 6.1, 0.2, t + 0.5, -1.3), L.ring_pt(-9.63, 6.1, 0.6, t + 0.35, -1.3), STEEL_D, Vector3(-1, 0, 0))
	L.bx(up, T, -9.0, -6.4, 0.3, 2.2, 5.3, 6.2, L.rp(DARK))                                 # power pack
	L.rod(up, T, Vector3(-8.4, 1.3, 6.2), Vector3(-8.4, 1.3, 7.6), 0.14, L.rp(DARK), 5)
	M.dpx(up, T, Vector3(-2.4, 1.2, 7.0), HOT_L if _p("lens") <= 0.0 else Color8(255, 255, 236), Vector3(1, 0, 0))
	if _p("lens") > 0.0:   # posed: the beacon lit, a second lamp beside it
		M.dpx(up, T, Vector3(-2.4, 1.0, 7.0), HOT, Vector3(1, 0, 0))
	_puffs(S, T, Vector3(-8.4, 1.3, 7.5), 0.0)   # posed: the stack's exhaust blown aft along the deck
	if HD:   # HD12: shield and tail-skin plating, cutterhead bolt ring and teeth, gantry deck seams, transformer and
		# power-pack louvres, cabin roof hatch, hazard chevrons on the deck edges
		_hd_skin(pt, T, 0.6, 4.55, zc, R, 18, 0.0, 21)
		_hd_skin(tl, T, -1.6, 0.6, zc - 0.3, 3.5, 16, 0.0, 22)
		_hd_bolts(pt, T, 5.2, zc, R + 0.1, 40)
		_hd_bolts(pt, T, 0.62, zc, R, 36)
		_hd_cutter(pt, T, 6.0, zc, R + 0.1, 8, PI / 8.0)
		_hd_box(gt, T, -9.2, -2.0, -2.5, 2.5, 5.0, 5.3, 23)
		_hd_box(gt, T, -9.2, -2.0, -2.4, 2.4, 1.0, 1.5, 24)
		_hd_box(gt, T, -8.2, -6.2, -1.8, 0.2, 1.5, 3.4, 25)
		_hd_vent(gt, T, Vector3(-8.0, 0.21, 1.8), Vector3(1.6, 0, 0), Vector3(0, 0, 1.2), 9, Vector3(0, 1, 0))
		_hd_box(up, T, -9.0, -6.4, 0.3, 2.2, 5.3, 6.2, 26)
		_hd_vent(up, T, Vector3(-8.8, 2.21, 5.45), Vector3(2.2, 0, 0), Vector3(0, 0, 0.6), 6, Vector3(0, 1, 0))
		_hd_hatch(up, T, Vector3(-4.6, 0.4, 6.91), Vector3(0.9, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			_hd_stripes(gt, T, Vector3(-9.1, s * 2.505, 5.02), Vector3(7.0, 0, 0), Vector3(0, 0, 0.26), 28, Vector3(0, s, 0))


## Team panel on a flat top at height z, centred rc off the centre line.
static func _teamflat_at(pt: Dictionary, T: Dictionary, f0: float, f1: float, rc: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, rc - hw, z + 0.02), Vector3(f1, rc - hw, z + 0.02), Vector3(f1, rc + hw, z + 0.02), Vector3(f0, rc + hw, z + 0.02)], TEAMG,
		Vector3(0, 0, 1), true)


static func _hexsec(s: float) -> PackedVector2Array:
	var half := [Vector2(0.55, 0.12), Vector2(1.5, 0.78), Vector2(0.98, 1.78), Vector2(0.34, 1.98)]
	var out := PackedVector2Array()
	for i in range(half.size() - 1, -1, -1):
		out.append(Vector2(-(half[i] as Vector2).x * s, 0.4 + ((half[i] as Vector2).y - 0.4) * s))
	for q in half:
		out.append(Vector2((q as Vector2).x * s, 0.4 + ((q as Vector2).y - 0.4) * s))
	return out


## MB-11 Phantom: porpoising borer after the Boring Company's Prufrock, which launches from the surface, mines and
## re-emerges with no pit. A slim silent machine whose whole front half pitches up on a knuckle to climb out of the
## ground where it is told to: a probe spike breaks surface first, and the portal collar round its neck stays behind
## as the frame of the exit.
static func mb11(S: Array, T: Dictionary) -> void:
	# A rigid machine. The only thing that moves is the head, on its knuckle and two rams (L.HEAD, degrees): lowered
	# to drive, flat to cut level, tilted up 32 degrees (the design pose) to climb to the surface.
	var fy := 0.0
	var fp := deg_to_rad(32.0 if L.HEAD < 0.0 else L.HEAD)
	_trk(S, T, -4.3, -0.5, 0.82, 0.5, 0.45)
	var pt := M.part(S, 1)
	var zc := 1.32
	var sk: Array = L.rp(MATTE_V)
	L.cylf(pt, T, -4.7, -0.7, 1.0, zc, sk, 14)                                              # rear body, level
	L.cylf(pt, T, -5.5, -4.7, 0.45, zc, sk, 12, {}, 1.0)
	for i in 5:   # sound-damping tiles
		L.ring(pt, T, -4.5 + i * 0.86, zc, 1.0, sk[0])
	for k in 5:
		var t := PI * (0.05 + 0.2 * k)
		M.dline(pt, T, L.ring_pt(-4.7, zc, 1.02, t), L.ring_pt(-0.7, zc, 1.02, t), sk[0], Vector3(0, cos(t), sin(t)))
	L.band(pt, T, -3.9, -3.2, zc, 1.0, PI * 0.25, PI * 0.75, TEAMG, true)
	L.bx(pt, T, -3.0, -1.2, -0.4, 0.4, zc + 0.9, zc + 1.22, L.rp(DARK), Vector3(0.3, 0.3, 0.08))   # battery blister
	M.dpx(pt, T, Vector3(-1.5, 0.0, zc + 1.26), _lens(), Vector3(0, 0, 1))
	L.rod(pt, T, Vector3(-5.5, 0.0, zc), Vector3(-6.6, 0.3, 0.3), 0.12, L.rp(DARK), 5)      # power umbilical
	L.cylf(pt, T, -0.9, -0.15, 0.86, zc, L.rp(DARK), 12)                                    # pitch knuckle
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.6, 2.0, s * 0.82 - 0.22, s * 0.82 + 0.22, 0.0, 0.2, L.rp(STEEL_D), Vector3(0.0, 0.3, 0.0))   # front skid
		var top := Vector3(-0.4 + 2.2 * cos(fp) + 0.9 * sin(fp), s * 0.62, 1.32 + 2.2 * sin(fp) - 0.9 * cos(fp))
		L.rod(pt, T, Vector3(1.2, s * 0.82, 0.2), top, 0.13, L.rp(STEEL), 6)                                  # pitch ram
		L.cylz(pt, T, 1.2, s * 0.82, 0.2, 0.42, 0.2, L.rp(OCHRE), 6)
	var T2 := M.sub(T, Vector3(-0.4, 0.0, zc), fy, fp)
	var fr := M.part(S, 2)
	L.cylf(fr, T2, 0.1, 3.5, 1.0, 0.0, sk, 14)                                              # front body, pitched up
	for i in 3:
		L.ring(fr, T2, 0.5 + i * 0.86, 0.0, 1.0, sk[0])
	for k in 5:
		var t := PI * (0.05 + 0.2 * k)
		M.dline(fr, T2, L.ring_pt(0.1, 0.0, 1.02, t), L.ring_pt(3.2, 0.0, 1.02, t), sk[0], Vector3(0, cos(t), sin(t)))
	L.cylf(fr, T2, 1.0, 1.45, 1.3, 0.0, L.rp(STEEL_D), 14)                                  # portal collar left in the exit
	for j in 10:
		M.dpx(fr, T2, L.ring_pt(1.47, 0.0, 1.16, TAU * j / 10.0), Color8(210, 206, 190), Vector3(1, 0, 0))
	L.hazard(fr, T2, 3.2, 3.5, 0.0, 1.0)
	L.cylf(fr, T2, 3.5, 3.8, 1.03, 0.0, L.rp(STEEL_D), 14)
	L.cutter_face(fr, T2, 3.8, 0.0, 1.03, 5, "spoke", 0.3)
	_spin12(S, fr, T2, 3.8, 0.0, 1.03, 5, 0.3)
	L.rod(fr, T2, Vector3(3.8, 0.0, 0.0), Vector3(5.6, 0.0, 0.0), 0.09, L.rp(Color8(190, 190, 180)), 4)     # surface probe spike
	M.dpx(fr, T2, Vector3(5.65, 0.0, 0.0), _lens())
	M.dpx(fr, T2, Vector3(5.5, 0.0, 0.1), _lens())
	if HD:   # HD12: tile seams and rivets, knuckle and collar bolt rings, cutter teeth, blister louvres, spike bands
		_hd_skin(pt, T, -4.7, -0.7, zc, 1.0, 6, 0.0, 27)
		_hd_skin(fr, T2, 0.1, 3.2, 0.0, 1.0, 6, 0.0, 28)
		_hd_bolts(pt, T, -0.9, zc, 0.86, 14)
		_hd_bolts(fr, T2, 1.0, 0.0, 1.3, 20)
		_hd_bolts(fr, T2, 3.5, 0.0, 1.03, 16)
		_hd_cutter(fr, T2, 3.8, 0.0, 1.03, 5, 0.3)
		_hd_vent(pt, T, Vector3(-2.65, -0.3, zc + 1.23), Vector3(1.0, 0, 0), Vector3(0, 0.6, 0), 6, Vector3(0, 0, 1))
		for j in 5:
			var x := 4.0 + j * 0.3
			L.ring(fr, T2, x, 0.0, 0.08, HAZ_K if j % 2 == 0 else HAZ_Y, 6)


## MB-12 Atlas: shield that leaves finished tunnel behind it. The machine sits in the mouth of a short pale lining
## tube wider than its own shield, pushes off it with a ring of rams, and feeds segments along a crown rail.
static func mb12(S: Array, T: Dictionary) -> void:
	_trk(S, T, 2.6, 5.2, 1.1, 0.55, 0.5)
	var pt := M.part(S, 1)
	var zc := 2.05
	var lin: Array = L.rp(CONC)
	L.cylf(pt, T, -5.2, 1.2, 2.0, zc, lin, 18)                                             # lining already built
	var sh := _p("thrust")   # posed: the machine shoves itself on, so the finished rings slide aft past it (two-ring loop)
	for i in range(0, 8 if POSE.has("thrust") else 6):
		var f := -5.2 + i * 1.07 - sh
		if POSE.has("thrust") and (f + 1.07 < -5.2 or f > 1.2):
			continue
		var posed := POSE.has("thrust")
		if not posed or f + 1.07 <= 1.2:
			L.ring(pt, T, f + 1.07, zc, 2.0, Color8(128, 124, 112))
		var fa := maxf(f, -5.2) if posed else f
		var fb := minf(f + 1.07, 1.2) if posed else f + 1.07
		for k in 5:
			var t := PI * (0.02 + 0.2 * k + (0.1 if i % 2 == 0 and not posed else 0.0))
			M.dline(pt, T, L.ring_pt(fa, zc, 2.02, t), L.ring_pt(fb, zc, 2.02, t), Color8(128, 124, 112), Vector3(0, cos(t), sin(t)))
	L.cylf(pt, T, 1.2, 2.3, 1.15, zc, L.rp(DARK), 12)                                      # thrust gap
	for j in 10:
		var t := TAU * j / 10.0
		L.rod(pt, T, L.ring_pt(1.2, zc, 1.62, t), L.ring_pt(2.3, zc, 1.5, t), 0.11, L.rp(STEEL), 5)   # thrust rams
	L.cylf(pt, T, 2.3, 5.0, 1.7, zc, L.rp(HULL), 16)                                       # shield
	L.hazard(pt, T, 4.7, 5.0, zc, 1.7)
	_team(pt, T, 3.0, 3.9, zc, 1.7)
	L.cylf(pt, T, 5.0, 5.3, 1.72, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 5.3, zc, 1.72, 6, "spoke", PI / 2.0)
	_spin12(S, pt, T, 5.3, zc, 1.72, 6, PI / 2.0)
	if HD:   # HD12: shield skin and bolt rings, cutter teeth, grout holes in the finished lining, hopper hatch
		_hd_skin(pt, T, 2.3, 4.7, zc, 1.7, 12, 0.0, 29)
		_hd_bolts(pt, T, 5.0, zc, 1.72, 24)
		_hd_bolts(pt, T, 2.32, zc, 1.7, 24)
		_hd_cutter(pt, T, 5.3, zc, 1.72, 6, PI / 2.0)
		var shh := _p("thrust")
		for i in range(-1, 8):
			for k in 6:
				var f := -5.2 + (i + 0.5) * 1.07 - shh
				if f < -5.05 or f > 1.05:
					continue
				var t := PI * (0.08 + 0.17 * k)
				_fpx(pt, T, L.ring_pt(f, zc, 2.03, t), Color8(96, 92, 84), Vector3(0, cos(t), sin(t)))   # grout / bolt pocket
				_fpx(pt, T, L.ring_pt(f + 0.06, zc, 2.03, t), Color8(210, 206, 192), Vector3(0, cos(t), sin(t)))
	var top := M.part(S, 2)
	L.beam(top, T, Vector3(-6.6, 0.0, zc + 2.75), Vector3(2.0, 0.0, zc + 2.75), 0.3, 0.36, L.rp(OCHRE))   # segment feed rail
	for f: float in [-4.4, -1.6, 0.8]:
		L.bx(top, T, f - 0.15, f + 0.15, -0.5, 0.5, zc + 1.95, zc + 2.6, L.rp(OCHRE))
	var segs: Array = [-5.9, -2.9]
	if POSE.has("feed"):   # posed: the segments travel forward along the rail to the erector; a new one is set on at the back
		segs = []
		for f0: float in [-8.9, -5.9, -2.9]:
			if f0 + _p("feed") >= -6.5 and f0 + _p("feed") <= 0.3:
				segs.append(f0 + _p("feed"))
	for f: float in segs:   # lining segments riding the rail
		var arc: Array = []
		for k in 5:
			arc.append(Vector3(f, -0.9 + k * 0.45, zc + 2.1 + sin(PI * k / 4.0) * 0.32))
		M.prism(top, T, arc, Vector3(1.1, 0.0, 0.0), lin)
		M.dline(top, T, Vector3(f + 0.55, 0.0, zc + 2.45), Vector3(f + 0.55, 0.0, zc + 2.6), Color8(28, 28, 28))
	L.bx(top, T, 2.4, 3.3, -0.55, 0.55, zc + 1.6, zc + 2.5, L.rp(HULL_D), Vector3(0.15, 0.15, 0.2))   # grout hopper
	L.rod(top, T, Vector3(2.4, 0.3, zc + 1.9), Vector3(1.3, 1.0, zc + 1.75), 0.09, L.rp(RUST), 5)
	M.dpx(top, T, Vector3(1.25, 1.05, zc + 1.7), HOT_L)
	_hd_hatch(top, T, Vector3(2.6, -0.3, zc + 2.51), Vector3(0.5, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 1))
	_puffs(S, T, Vector3(2.85, -0.3, zc + 2.55), 0.2)
	if _p("lens") > 0.0:   # posed: work lamp at the front of the feed rail lit
		M.dpx(top, T, Vector3(2.02, 0.0, zc + 2.8), HOT_L)
		M.dpx(top, T, Vector3(2.02, 0.12, zc + 2.8), Color8(255, 250, 220))
		M.dpx(top, T, Vector3(-6.62, 0.0, zc + 2.8), HOT_L)   # and the tail lamp at the back of the rail
		M.dpx(top, T, Vector3(-6.62, 0.12, zc + 2.8), HOT)   # posed: hydraulic power-pack vent on the hopper


## Flat-oval (stadium) hull section: two half circles of radius r whose centres are hs either side of the centre line.
static func _stadium(hs: float, r: float, zc: float, n := 6) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		o.append(Vector2(hs + cos(a) * r, zc + sin(a) * r))
	for i in n + 1:
		var a := PI * 0.5 + PI * i / n
		o.append(Vector2(-hs + cos(a) * r, zc + sin(a) * r))
	return o
