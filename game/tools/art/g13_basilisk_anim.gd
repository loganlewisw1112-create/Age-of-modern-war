extends RefCounted
## G13 slice 5: the approved UA-03 Basilisk as a posable model for its full animated sheet (owner 2026-12-08: "Approved,
## start Basilisk"). Same airframe as A.basilisk() in tools/art/g13_air_models.gd (approved as drawn in step 1): a 9 m
## autonomous air-defence interceptor after the XQ-58 Valkyrie (chined body, dorsal intake, slit exhaust, V-tail),
## telescoping wings (fold D: the outer panels slide out of the inner wings after the catapult shot), two drop-down
## lift turbines on arms under belly doors fore and aft, a catapult sled lug on the belly, a chin gun, bunker
## grey-green with its team patches. Added for the animation, from real mechanisms:
##   - two side weapon bays, one under each chine, with a trapeze that swings an air-to-air missile out into the air
##     stream before its motor lights and it leaves forward off the rail (F-22 side bays, LAU-141/A trapeze);
##   - the lift turbines vector: each turbine tilts sideways on its arms, so tilting both one way slides it and tilting
##     front and rear opposite ways turns it on the spot.
## Every moving part is driven by one pose `a`:
##   alt     height of the body origin above the ground pivot (m)
##   yaw, pitch, roll   body attitude about the body origin (rad)
##   tele    outer wing panels 0 (slid into the inner wings) .. 1 (out)
##   lift    lift turbines 0 (inside the belly, doors flush) .. 1 (doors open, turbines down on their arms)
##   lt      lift-turbine thrust 0..1; tv [front, rear] sideways tilt of each turbine (rad)
##   thr     main engine thrust 0..1 (flat slit-exhaust plume); boost 0..1 = full-power dash; ph = flicker phase
##   bay     [left, right] side bay door 0 (shut) .. 1 (open); trap [left, right] trapeze 0 (in) .. 1 (out)
##   msl     [{"s": side -1/1, "t": trapeze 0..1, "d": m flown forward, "fl": motor flash 0..1}]
##   gun     chin gun flash 0..1, gun_smoke 0..1, tr = tracer phase
##   dmg     0..3; crash {"wreck": bool}; broken = the right outer panel is gone; fx = world effects (as the Gryphon)
## It has no crew, so its crash has no ejection. Effects (jets, flashes, smoke, fire) are drawn only when O.air is on
## (see O.render_air). Team patches are drawn as team decals, so the canvas mask gives the team-colour mask sheet.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_gryphon_anim.gd")

const UH := A.UH
const UD := A.UD
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const WHITE := A.WHITE
const RED := A.RED
const LENS := A.LENS
const GLASS := A.GLASS
const WRECK := G.WRECK
const ALT := 3.4
const TELE := 1.75                          # outer panel travel (m)
const TURB := [2.0, -1.7]                   # lift turbine stations (front, rear)
const BAY_X := [-1.3, 1.3]
const C_HOT := Color(1.0, 0.72, 0.3, 0.6)
const C_HOT_CORE := Color(1.0, 0.9, 0.55, 0.82)
const C_BOOST := Color(1.0, 0.55, 0.22, 0.45)


static func hover() -> Dictionary:
	return {"alt": ALT, "tele": 1.0, "lift": 1.0, "lt": 1.0, "tv": [0.0, 0.0], "thr": 0.25, "boost": 0.0, "ph": 0.0,
		"bay": [0.0, 0.0], "trap": [0.0, 0.0], "msl": [], "gun": 0.0, "gun_smoke": 0.0, "dmg": 0, "crash": {},
		"broken": false, "fx": []}


static func cruise(u: float) -> Dictionary:
	var a := hover()
	a.lift = 0.0
	a.lt = 0.0
	a.thr = 0.85
	a.pitch = 0.02
	a.ph = fposmod(u, 1.0)
	return a


static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(T, Vector3(0, 0, float(a.alt)), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))


## The whole scene for one frame. T = ground pose at the pivot (facing yaw already in it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var Tb := body(T, a)
	var wreck := bool(a.get("crash", {}).get("wreck", false))
	var pt := M.part(S, 1)
	var h: Array = L.rp(WRECK if wreck else UH)
	var hd: Array = L.rp(WRECK if wreck else UD)
	_body(pt, Tb, a, h, wreck)
	_wings(S, pt, Tb, a, h, hd, wreck)
	_turbines(S, pt, Tb, a, hd, wreck)
	_bays(S, pt, Tb, a, hd)
	_gun(pt, Tb, a)
	_damage(pt, Tb, a)
	if wreck and bool(a.get("broken", false)):
		# the shot-off right outer panel, thrown clear as it rolled, lies on the ground behind the wreck
		var Ty := M.sub(T, Vector3.ZERO, float(a.get("yaw", 0.0)))
		var Tg := M.sub(Ty, Vector3(-5.0, 1.0, -0.94), 2.6)
		A._plate(pt, Tg, [Vector3(-0.62, 2.25, 1.0), Vector3(-1.45, 4.0, 1.0), Vector3(-1.95, 4.0, 1.0), Vector3(-1.9, 2.25, 1.0)], 0.07, L.rp(WRECK))
	for e: Dictionary in a.get("fx", []):
		var Te: Dictionary = T if bool(e.get("ground", false)) else Tb
		G._fx(pt, Te, e)


## Nothing to draw: the Basilisk is uncrewed (kept so the sheet script can call it as for the others).
static func people(_S: Array, _T: Dictionary, _a: Dictionary, _hk: float, _o: Vector2) -> void:
	pass


# ------------------------------------------------------------------ airframe (as A.basilisk)
static func _body(pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, wreck: bool) -> void:
	M.loft(pt, T, [[-4.3, A._sec(0.35, 0.95, 0.22)], [-2.5, A._sec(0.72, 0.95, 0.4)], [0.5, A._sec(0.75, 0.95, 0.42)],
		[3.0, A._sec(0.45, 0.9, 0.28)], [4.5, A._sec(0.03, 0.86, 0.03)]], h)
	M.dpoly(pt, T, [Vector3(3.2, -0.22, 1.17), Vector3(3.9, -0.08, 1.0), Vector3(3.9, 0.08, 1.0), Vector3(3.2, 0.22, 1.17)],
		Color8(50, 54, 54) if wreck else GLASS, Vector3(0.4, 0, 1))                                          # sensor strip
	L.bx(pt, T, -0.6, 1.8, -0.36, 0.36, 1.2, 1.6, h, Vector3(0.5, 0.7, 0.08))                                # dorsal intake hump
	M.dpoly(pt, T, [Vector3(1.81, -0.3, 1.26), Vector3(1.81, 0.3, 1.26), Vector3(1.81, 0.26, 1.5), Vector3(1.81, -0.26, 1.5)], DARK, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(-4.31, -0.25, 0.92), Vector3(-4.31, 0.25, 0.92), Vector3(-4.31, 0.2, 1.08), Vector3(-4.31, -0.2, 1.08)], DARK, Vector3(-1, 0, 0))
	L.bx(pt, T, 0.6, 1.2, -0.2, 0.2, 0.4, 0.55, L.rp(A.HAZ_Y))                                                # catapult sled lug
	A._haz(pt, T, Vector3(0.6, 0.21, 0.5), Vector3(1.2, 0.21, 0.5), 4, Vector3(0, 1, 0))
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-2.6, s * 0.36, 1.25), Vector3(-4.2, s * 0.36, 1.18), Vector3(-4.7, s * 1.5, 2.3), Vector3(-3.9, s * 1.5, 2.3)],
			Vector3(0, s * 0.06, 0), h)                                                                       # V-tail
	if not wreck and O.air:
		_slit(pt, T, a)


## Main engine: hot flat plume out of the slit exhaust (wide sideways, thin vertically), flickering with ph; at full
## power (boost) a longer outer flame.
static func _slit(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var th := float(a.thr)
	if th <= 0.02:
		return
	var ph := float(a.ph)
	var bo := float(a.get("boost", 0.0))
	var k := th * (0.9 + 0.1 * sin(ph * TAU * 3.0))
	var m := Vector3(-4.33, 0.0, 1.0)
	var ln := 2.6 * k
	if bo > 0.0:
		M.dpoly(pt, T, [m + Vector3(0, -0.3, 0), m + Vector3(-ln * (1.0 + 0.8 * bo), 0, 0), m + Vector3(0, 0.3, 0)], C_BOOST, Vector3(0, 0, 1))
		M.dpoly(pt, T, [m + Vector3(0, 0, -0.12), m + Vector3(-ln * (1.0 + 0.8 * bo), 0, 0), m + Vector3(0, 0, 0.12)], C_BOOST, Vector3(0, 1, 0))
	M.dpoly(pt, T, [m + Vector3(0, -0.25, 0), m + Vector3(-ln * 0.75, -0.08, 0), m + Vector3(-ln, 0, 0), m + Vector3(-ln * 0.75, 0.08, 0), m + Vector3(0, 0.25, 0)], C_HOT, Vector3(0, 0, 1))
	M.dpoly(pt, T, [m + Vector3(0, 0, -0.08), m + Vector3(-ln, 0, 0), m + Vector3(0, 0, 0.08)], C_HOT, Vector3(0, 1, 0))
	M.dpoly(pt, T, [m + Vector3(0, -0.13, 0.01), m + Vector3(-ln * 0.55, 0, 0.01), m + Vector3(0, 0.13, 0.01)], C_HOT_CORE, Vector3(0, 0, 1))
	M.dline(pt, T, m + Vector3(0, -0.24, 0), m + Vector3(0, 0.24, 0), Color(1.0, 0.85, 0.5, 0.8 * th))           # glowing slit


## Inner wings and the telescoping outer panels: each outer panel slides along r out of its inner wing (it is hidden
## inside it when in). Team patch on each outer panel; on the inner wings while the panels are in (as approved).
static func _wings(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, hd: Array, wreck: bool) -> void:
	var w := float(a.tele)
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(0.9, s * 0.65, 1.02), Vector3(-0.6, s * 2.25, 1.02), Vector3(-1.95, s * 2.25, 1.02), Vector3(-2.05, s * 0.65, 1.02)], 0.1, h)
		A._haz(pt, T, Vector3(-0.6, s * 2.26, 1.03), Vector3(-1.95, s * 2.26, 1.03), 4, Vector3(0, 0, 1))
		if not wreck and w < 0.5:
			A._team(pt, T, [Vector3(-0.3, s * 1.5, 1.03), Vector3(-0.6, s * 2.1, 1.03), Vector3(-1.9, s * 2.1, 1.03), Vector3(-1.9, s * 1.5, 1.03)])
		if w <= 0.02:
			continue
		if s > 0.0 and bool(a.get("broken", false)):   # shot away: a torn stub at the slot
			M.dpoly(pt, T, [Vector3(-0.6, 2.27, 1.03), Vector3(-1.95, 2.27, 1.03), Vector3(-1.9, 2.5, 1.0), Vector3(-1.2, 2.62, 1.0), Vector3(-0.8, 2.42, 1.0)], Color8(20, 18, 16), Vector3(0, 0, 1))
			continue
		var Tw := M.sub(T, Vector3(0, s * (w - 1.0) * TELE, 0))
		var pr := M.part(S, 1)
		A._plate(pr, Tw, [Vector3(-0.62, s * 2.25, 1.0), Vector3(-1.45, s * 4.0, 1.0), Vector3(-1.95, s * 4.0, 1.0), Vector3(-1.9, s * 2.25, 1.0)], 0.07, hd)
		if not wreck:
			M.dpoly(pr, Tw, [Vector3(-0.9, s * 2.9, 1.01), Vector3(-1.2, s * 3.6, 1.01), Vector3(-1.92, s * 3.6, 1.01), Vector3(-1.9, s * 2.9, 1.01)], A.TEAMG, Vector3(0, 0, 1), true)
			M.dpx(pr, Tw, Vector3(-1.7, s * 4.0, 0.98), RED if s < 0.0 else LENS, Vector3(0, s, 0))


## Drop-down lift turbines: belly doors hinged at their outer edges swing down, then each turbine drops out on its two
## arms and blows a hot jet straight down; tv tilts a turbine sideways on its arms (slide and pivot).
static func _turbines(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, hd: Array, wreck: bool) -> void:
	var lf := float(a.lift)
	var door := clampf(lf * 1.6, 0.0, 1.0)
	var drop := G._sm(clampf(lf * 1.6 - 0.6, 0.0, 1.0))
	var tv: Array = a.get("tv", [0.0, 0.0])
	for i in 2:
		var f: float = TURB[i]
		if door <= 0.02:
			for s: float in [-1.0, 1.0]:
				M.dline(pt, T, Vector3(f - 0.45, s * 0.42, 0.565), Vector3(f + 0.45, s * 0.42, 0.565), DARK, Vector3(0, s * 0.4, -1))
			M.dline(pt, T, Vector3(f - 0.45, 0.0, 0.56), Vector3(f + 0.45, 0.0, 0.56), DARK, Vector3(0, 0, -1))
			continue
		M.dpoly(pt, T, [Vector3(f - 0.45, -0.42, 0.555), Vector3(f + 0.45, -0.42, 0.555), Vector3(f + 0.45, 0.42, 0.555), Vector3(f - 0.45, 0.42, 0.555)],
			Color8(22, 24, 24), Vector3(0, 0, -1))
		var pr := M.part(S, 1)
		for s: float in [-1.0, 1.0]:
			var Td := A._pv(T, Vector3(f, s * 0.42, 0.56), Vector3.ZERO, 0.0, 0.0, s * PI * 0.5 * door)
			A._plate(pr, Td, [Vector3(f - 0.45, s * 0.42, 0.56), Vector3(f + 0.45, s * 0.42, 0.56), Vector3(f + 0.45, s * 0.01, 0.56), Vector3(f - 0.45, s * 0.01, 0.56)], -0.03, hd)
		if drop <= 0.02:
			continue
		var up := (1.0 - drop) * 0.8
		var top := Vector3(f, 0.0, 0.58)
		var Tt := A._pv(T, top, Vector3(0, 0, up), 0.0, 0.0, float(tv[i]) * drop)
		for s: float in [-1.0, 1.0]:
			L.rod(pr, Tt, Vector3(f, s * 0.3, 0.58), Vector3(f, s * 0.3, 0.12), 0.05, L.rp(STEEL), 4)
		L.cylz(pr, Tt, f, 0.0, -0.25, 0.2, 0.42, hd, 12)
		A._disc(pr, Tt, Vector3(f, 0.0, 0.21), Vector3(0, 0, 1), 0.34, DARK)
		A._disc(pr, Tt, Vector3(f, 0.0, -0.26), Vector3(0, 0, -1), 0.3, DARK)
		if not wreck and O.air and float(a.lt) > 0.02:
			_jet(pr, Tt, Vector3(f, 0.0, -0.27), Vector3(0, 0, -1), 0.3, 2.4, float(a.lt), float(a.ph) + i * 0.37)


## Round hot jet from m along dir (as the Wyvern's): orange sheath and yellow core flickering with ph, glowing mouth.
static func _jet(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float, th: float, ph: float) -> void:
	var k := th * (0.9 + 0.1 * sin(ph * TAU * 3.0))
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	for q: Vector3 in [sd, uz]:
		M.dpoly(pt, T, [m + q * r, m + d * ln * k, m - q * r], C_HOT)
		M.dpoly(pt, T, [m + q * r * 0.45, m + d * ln * 0.55 * k, m - q * r * 0.45], C_HOT_CORE)
	G._puff(pt, T, m + d * 0.05, r * 0.85, Color(1.0, 0.85, 0.5, 0.7 * th))


## Side weapon bays under the chines: the door, hinged along the chine, swings up and out; the trapeze swings the
## missile out and down into the air stream; the motor lights and it leaves forward off the rail with a smoke trail.
static func _bays(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, hd: Array) -> void:
	var bays: Array = a.get("bay", [0.0, 0.0])
	var traps: Array = a.get("trap", [0.0, 0.0])
	for si in 2:
		var s := -1.0 if si == 0 else 1.0
		var b := float(bays[si])
		var x0: float = BAY_X[0]
		var x1: float = BAY_X[1]
		var hinge := Vector3(0.0, s * 0.72, 0.98)
		if b <= 0.02:
			M.dline(pt, T, Vector3(x0, s * 0.715, 0.97), Vector3(x1, s * 0.69, 0.96), DARK, Vector3(0, s, -0.3))
			M.dline(pt, T, Vector3(x0, s * 0.53, 0.58), Vector3(x1, s * 0.5, 0.6), DARK, Vector3(0, s * 0.5, -1))
			M.dline(pt, T, Vector3(x1, s * 0.69, 0.96), Vector3(x1, s * 0.5, 0.6), DARK, Vector3(0, s, -0.3))
			continue
		M.dpoly(pt, T, [Vector3(x0, s * 0.72, 0.97), Vector3(x1, s * 0.7, 0.96), Vector3(x1, s * 0.51, 0.59), Vector3(x0, s * 0.535, 0.57)],
			Color8(22, 24, 24), Vector3(0, s, -0.45))
		var pr := M.part(S, 1)
		var Td := A._pv(T, hinge, Vector3.ZERO, 0.0, 0.0, s * 1.6 * b)
		A._plate(pr, Td, [Vector3(x0, s * 0.72, 0.98), Vector3(x1, s * 0.7, 0.97), Vector3(x1, s * 0.52, 0.56), Vector3(x0, s * 0.54, 0.55)], 0.03, hd)
		A._haz(pr, Td, Vector3(x0 + 0.1, s * 0.71, 0.985), Vector3(x1 - 0.1, s * 0.69, 0.975), 6, Vector3(0, s, 0.3))
		var tr := float(traps[si])
		if tr > 0.02:   # trapeze arms down to the rail
			var rp := _rail(s, tr)
			for xa: float in [-0.5, 0.5]:
				L.rod(pr, T, Vector3(xa, s * 0.5, 0.9), Vector3(xa, rp.y, rp.z + 0.1), 0.03, L.rp(STEEL_D), 3)
			L.bx(pr, T, -0.8, 0.8, rp.y - 0.04, rp.y + 0.04, rp.z + 0.09, rp.z + 0.14, L.rp(STEEL_D))
	for m: Dictionary in a.get("msl", []):
		var d := float(m.get("d", 0.0))
		if d > 60.0:
			continue
		var rp := _rail(float(m.s), float(m.get("t", 1.0)))
		var y := rp.y
		var z := rp.z
		var x0 := -1.2 + d
		var mp := M.part(S, 1)
		L.cylf(mp, T, x0, x0 + 2.4, 0.09, z, L.rp(WHITE), 8, {}, 0.02, y)
		for fs: float in [-1.0, 1.0]:   # tail fins and mid wings
			M.dline(mp, T, Vector3(x0 + 0.05, y + fs * 0.22, z), Vector3(x0 + 0.35, y, z), Color8(140, 140, 132))
			M.dline(mp, T, Vector3(x0 + 0.05, y, z + fs * 0.22), Vector3(x0 + 0.35, y, z), Color8(140, 140, 132))
			M.dline(mp, T, Vector3(x0 + 1.3, y + fs * 0.15, z), Vector3(x0 + 1.6, y, z), Color8(140, 140, 132))
		M.dpx(mp, T, Vector3(x0 + 2.42, y, z), Color8(70, 74, 70))
		if d >= 0.6 and O.air:
			A._plume(mp, T, Vector3(x0, y, z), Vector3(-1, 0, 0), 0.09, 1.1 + minf(d, 10.0) * 0.1)
			var n := int(clampf(d / 2.5, 0.0, 6.0))
			for i in n:   # smoke trail, thinning
				var q := d - 2.0 - i * 2.6
				if q < 0.0:
					break
				G._puff(mp, T, Vector3(-1.2 + q, y, z - 0.04 * i), 0.16 + i * 0.07, Color(0.82, 0.82, 0.8, 0.42 - i * 0.06))
		var fl := float(m.get("fl", 0.0))
		if fl > 0.0 and O.air:   # motor ignition on the rail
			G._puff(mp, T, Vector3(x0 - 0.2, y, z), 0.3 * fl + 0.15, G.C_FIRE)
			G._puff(mp, T, Vector3(x0 - 1.5, y, z + 0.1), 0.45 * fl + 0.2, G.C_SMOKE_L)


## Rail (missile axis) position for side s at trapeze t: inside the bay at t 0, out below the open door at t 1.
static func _rail(s: float, t: float) -> Vector3:
	var u := G._sm(clampf(t, 0.0, 1.0))
	return Vector3(0.0, s * lerpf(0.46, 1.12, u), lerpf(0.78, 0.4, u))


## Chin gun on the right of the nose: muzzle flash, tracers going out ahead, gun smoke drifting back.
static func _gun(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	L.rod(pt, T, Vector3(2.8, 0.36, 0.66), Vector3(3.9, 0.3, 0.64), 0.04, L.rp(DARK), 4)
	if not O.air:
		return
	var mz := Vector3(3.98, 0.3, 0.64)
	var fl := float(a.gun)
	if fl > 0.0:
		G._puff(pt, T, mz + Vector3(0.25 + 0.25 * fl, 0, 0), 0.2 + 0.2 * fl, G.C_FIRE)
		G._puff(pt, T, mz + Vector3(0.15, 0, 0), 0.1 + 0.08 * fl, G.C_CORE)
		var tp := float(a.get("tr", 0.0))
		for k in 3:
			var x := 2.5 + fposmod(tp + k / 3.0, 1.0) * 16.0
			M.dline(pt, T, mz + Vector3(x, 0, 0), mz + Vector3(x + 1.4, 0, 0), Color(1.0, 0.9, 0.5, 0.95))
	var sm := float(a.get("gun_smoke", 0.0))
	if sm > 0.0:
		for k in 3:
			G._puff(pt, T, mz + Vector3(-0.6 - k * 0.8, 0.1 * k, 0.05 + k * 0.12), 0.15 + 0.1 * k, Color(0.72, 0.72, 0.7, 0.35 * sm))


## Damage stages: 1 = grey smoke from the engine bay behind the intake; 2 = thick black smoke, sparks and soot;
## 3 = fire at the right wing root as well.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var dg := int(a.dmg)
	var cr: Dictionary = a.get("crash", {})
	if dg <= 0 and cr.is_empty():
		return
	if dg >= 2 or bool(cr.get("wreck", false)):
		for p: Vector3 in [Vector3(-1.2, 1.2, 1.04), Vector3(1.0, 0.0, 1.62), Vector3(-2.8, 0.3, 1.32), Vector3(-0.9, -1.6, 1.04)]:
			A._disc(pt, T, p, Vector3(0, 0.2, 1), 0.26, Color8(28, 26, 24), 8)
			M.dpx(pt, T, p, Color8(12, 12, 12), Vector3(0, 0, 1))
	if not O.air:
		return
	var ph := float(a.ph)
	var src := Vector3(-1.4, 0.3, 1.4)
	if dg >= 1:
		var col := G.C_SMOKE_L if dg == 1 else G.C_SMOKE
		var n := 5 if dg == 1 else 8
		for i in n:
			var u := (float(i) + ph) / n
			var p := src + Vector3(-u * (5.0 if dg == 1 else 7.5), 0.2 * u, 0.3 + u * (1.4 if dg == 1 else 2.6))
			G._puff(pt, T, p, 0.2 + u * (0.8 if dg == 1 else 1.4), Color(col.r, col.g, col.b, col.a * (1.0 - u * 0.7)))
	if dg >= 2:
		for i in 3:
			M.dpx(pt, T, src + Vector3(-0.3 - i * 0.3 - ph * 0.4, 0.1 + i * 0.1, 0.15 + i * 0.2), Color(1.0, 0.85, 0.4, 0.95))
	if dg >= 3:
		var fs := Vector3(-1.0, 1.1, 1.1)
		G._flames(pt, T, fs, 0.55, ph)
		for i in 6:
			var u := (float(i) + ph) / 6.0
			G._puff(pt, T, fs + Vector3(-u * 5.0, 0.2 * u, 0.6 + u * 2.6), 0.3 + u * 1.4, Color(0.12, 0.12, 0.11, 0.6 * (1.0 - u * 0.6)))


# ------------------------------------------------------------------ sequences
static func sheets() -> Dictionary:
	var out := {}
	# hover: idle on the two lift turbines (main engine idling), side-slide (both turbines tilt, body leans), pivot on
	# the spot (front and rear turbines tilted opposite ways)
	var fr: Array = []
	for i in 6:
		var u := i / 6.0
		var a := hover()
		a.alt = ALT + 0.1 * sin(TAU * u)
		a.pitch = 0.012 * sin(TAU * u + 1.0)
		a.roll = 0.01 * sin(TAU * u * 2.0 + 0.5)
		a.tv = [0.03 * sin(TAU * u), 0.03 * sin(TAU * u + 2.0)]
		a.ph = u
		fr.append(["idle_%d" % i, a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.roll = sg * 0.08            # + roll lifts the right side: lean into a slide to the left
			a.tv = [sg * 0.3, sg * 0.3]   # both jets blow to the right, pushing it left
			a.ph = i * 0.5
			fr.append(["slide_%s_%d" % [sd, i], a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.tv = [sg * 0.32, -sg * 0.32]   # front pushed left, rear pushed right: the nose swings left
			a.ph = i * 0.5
			fr.append(["pivot_%s_%d" % [sd, i], a])
	out["hover"] = fr
	# cruise: jet-borne flight, hover to cruise (turbines fold up and the doors shut), full-power dash, banks, hard
	# break turns, dive and climb (the interceptor tactics: head-on shot and break off, get behind, dive and climb)
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.alt = ALT + 0.04 * sin(TAU * i / 4.0)
		fr.append(["move_%d" % i, a])
	for i in 6:
		var x := (i + 1) / 6.0
		var a := hover()
		a.lift = 1.0 - G._sm(clampf(x * 1.25 - 0.1, 0.0, 1.0))
		a.lt = 1.0 - G._sm(clampf(x * 1.6 - 0.3, 0.0, 1.0))
		a.thr = lerpf(0.25, 0.9, G._sm(clampf(x * 1.8, 0.0, 1.0)))
		a.pitch = -0.05 * sin(PI * x)
		a.ph = x
		fr.append(["tocruise_%d" % i, a])
	for i in 2:
		var a := cruise(i * 0.5)
		a.thr = 1.0
		a.boost = 1.0
		fr.append(["dash_%d" % i, a])
	for sd: String in ["l", "r"]:
		var a := cruise(0.0)
		a.roll = 0.6 if sd == "l" else -0.6
		fr.append(["bank_" + sd, a])
	for sd: String in ["l", "r"]:
		var a := cruise(0.5)
		a.roll = 1.2 if sd == "l" else -1.2
		a.pitch = 0.08
		a.thr = 1.0
		a.boost = 0.6
		fr.append(["break_" + sd, a])
	var dv := cruise(0.25)
	dv.pitch = -0.4
	dv.thr = 0.6
	fr.append(["dive", dv])
	var cl := cruise(0.75)
	cl.pitch = 0.42
	cl.thr = 1.0
	cl.boost = 0.7
	fr.append(["climb", cl])
	out["cruise"] = fr
	# ramp: the sled catapult throws it out of its 60 deg ramp tube with the wings in and the engine at full power;
	# it pitches over, slides its wings out and climbs away. Then home: it hovers on its turbines over the portal,
	# slides its wings in and glides down into the ramp tube
	fr = []
	var ex := cruise(0.0)
	ex.tele = 0.0
	ex.thr = 1.0
	ex.boost = 0.8
	ex.pitch = 1.05
	for i in 3:
		var a := ex.duplicate(true)
		a.alt = 3.8
		a.ph = i / 3.0
		fr.append(["exit_%d" % i, a])
	for i in 3:
		var a := ex.duplicate(true)
		a.pitch = [0.8, 0.52, 0.28][i]
		a.alt = [3.75, 3.65, 3.55][i]
		a.ph = i / 3.0 + 0.1
		fr.append(["pitch_%d" % i, a])
	for i in 4:
		var a := ex.duplicate(true)
		a.pitch = [0.2, 0.15, 0.12, 0.1][i]
		a.alt = [3.5, 3.45, 3.4, 3.4][i]
		a.tele = G._sm((i + 1) / 4.0)
		a.boost = 0.5
		a.ph = i / 4.0
		fr.append(["extend_%d" % i, a])
	for i in 2:
		var a := cruise(i * 0.5)
		a.pitch = 0.1
		a.thr = 1.0
		fr.append(["away_%d" % i, a])
	for i in 3:
		var a := hover()
		a.tele = 1.0 - G._sm((i + 1) / 3.0)
		a.ph = i / 3.0
		fr.append(["retract_%d" % i, a])
	for i in 4:
		var a := hover()
		a.tele = 0.0
		a.alt = [2.9, 2.2, 1.5, 0.8][i]
		a.pitch = -0.1
		a.lt = 0.9
		a.thr = 0.15
		a.ph = i / 4.0
		fr.append(["sink_%d" % i, a])
	out["ramp"] = fr
	# shot: one missile from each side bay on its trapeze (head-on shot)
	fr = []
	var bay := [0.4, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5, 0.0]
	var trap := [0.0, 0.5, 1.0, 1.0, 1.0, 0.55, 0.0, 0.0]
	var dist := [0.0, 0.0, 0.0, 0.7, 6.0, 14.0, 99.0, 99.0]
	for i in 8:
		var a := cruise(i / 8.0)
		a.bay = [bay[i], bay[i]]
		a.trap = [trap[i], trap[i]]
		var ms: Array = []
		for s: float in [-1.0, 1.0]:
			ms.append({"s": s, "t": trap[i] if dist[i] <= 0.0 else 1.0, "d": dist[i], "fl": 1.0 if i == 3 else 0.0})
		a.msl = ms
		fr.append(["shot_%d" % i, a])
	out["shot"] = fr
	# gun: chin gun burst (behind slow targets)
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.gun = [1.0, 0.55, 1.0, 0.0][i]
		a.tr = i / 4.0
		a.gun_smoke = 0.25 * (i + 1)
		fr.append(["gun_%d" % i, a])
	out["gun"] = fr
	# damage stages and the crash: a hit shears the right outer panel, it rolls into a spiral and hits
	fr = []
	for dgi in 3:
		for i in 2:
			var a := cruise(i * 0.5)
			a.dmg = dgi + 1
			fr.append(["dmg%d_%d" % [dgi + 1, i], a])
	var hit := Vector3(-1.3, 3.0, 1.0)
	var cr: Array = [
		{"alt": ALT, "fx": [{"k": "fireball", "p": hit, "r": 1.3, "t": 0.1}]},
		{"alt": 3.3, "roll": -0.35, "pitch": -0.04, "yaw": 0.1, "br": true, "fx": [{"k": "fireball", "p": hit, "r": 1.5, "t": 0.45}]},
		{"alt": 3.0, "roll": -0.8, "pitch": -0.14, "yaw": 0.3, "br": true},
		{"alt": 2.3, "roll": -1.3, "pitch": -0.3, "yaw": 0.55, "br": true},
		{"alt": 1.3, "roll": -1.7, "pitch": -0.45, "yaw": 0.8, "br": true},
		{"alt": -0.1, "roll": -0.4, "pitch": -0.1, "yaw": 0.95, "br": true, "fx": [{"k": "fireball", "p": Vector3(0.6, 0.3, 0.4), "r": 3.4, "t": 0.06, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 5.5, "t": 0.1, "ground": true}]},
		{"alt": -0.2, "roll": -0.2, "pitch": -0.05, "yaw": 1.0, "br": true, "wreck": true, "fx": [{"k": "fireball", "p": Vector3(0.6, 0.3, 0.4), "r": 4.0, "t": 0.4, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 5.5, "t": 0.55, "ground": true}]},
		{"alt": -0.2, "roll": -0.2, "pitch": -0.05, "yaw": 1.0, "br": true, "wreck": true, "fx": [{"k": "smoke", "p": Vector3(-0.6, 0.3, 1.4), "r": 1.6, "t": 0.5}]},
	]
	for i in 8:
		var c: Dictionary = cr[i]
		var a := cruise(i / 8.0)
		a.dmg = 3 if i < 5 else 0
		for key: String in ["alt", "roll", "pitch", "yaw", "fx"]:
			if c.has(key):
				a[key] = c[key]
		a.broken = bool(c.get("br", false))
		a.thr = [0.85, 0.6, 0.4, 0.2, 0.1, 0.0, 0.0, 0.0][i]
		if bool(c.get("wreck", false)):
			a.crash = {"wreck": true}
		fr.append(["crash_%d" % i, a])
	out["damage"] = fr
	return out


## Sequences for the manifest and the previews: [name, sheet, first frame, count, fps, loop, note].
static func seqs() -> Array:
	return [
		["idle", "hover", "idle_0", 6, 8, true, "hover on the two drop-down lift turbines (hot jets straight down), main engine idling; slight bob"],
		["slide_l", "hover", "slide_l_0", 2, 8, true, "side-slide left: both turbines tilt to blow right, body leans 5 deg into it"],
		["slide_r", "hover", "slide_r_0", 2, 8, true, "side-slide right"],
		["pivot_l", "hover", "pivot_l_0", 2, 8, true, "pivot left on the spot: front turbine tilted one way, rear the other (step the facing while it plays)"],
		["pivot_r", "hover", "pivot_r_0", 2, 8, true, "pivot right on the spot"],
		["move", "cruise", "move_0", 4, 8, true, "jet-borne cruise: turbines folded in, belly doors shut"],
		["to_cruise", "cruise", "tocruise_0", 6, 8, false, "hover to cruise: main engine runs up, the turbines fold up into the belly and the doors shut; reversed = cruise to hover"],
		["dash", "cruise", "dash_0", 2, 10, true, "full-power dash to an intercept"],
		["bank_l", "cruise", "bank_l", 1, 1, true, "wide fast-jet bank left, 35 deg"],
		["bank_r", "cruise", "bank_r", 1, 1, true, "wide fast-jet bank right"],
		["break_l", "cruise", "break_l", 1, 1, true, "hard break left, 70 deg, after a head-on shot"],
		["break_r", "cruise", "break_r", 1, 1, true, "hard break right"],
		["dive", "cruise", "dive", 1, 1, true, "diving onto a target below"],
		["climb", "cruise", "climb", 1, 1, true, "climbing away after the pass"],
		["launch", "ramp", "exit_0", 12, 8, false, "thrown out of its 60 deg ramp tube by the sled catapult, wings in, engine at full power; pitches over, slides its wings out, flies away (the runtime moves it along the launch line)"],
		["home", "ramp", "retract_0", 7, 6, false, "over its portal on the lift turbines: slides the wings in, then glides nose-down into the ramp tube (the runtime moves it down the tube line)"],
		["shot", "shot", "shot_0", 8, 10, false, "head-on missile shot: side bay doors open, the trapezes swing the missiles out, motors light, they leave forward off the rails, the trapezes and doors close"],
		["gun", "gun", "gun_0", 4, 12, false, "chin gun burst (loop frames 0-2 while firing)"],
		["dmg1", "damage", "dmg1_0", 2, 6, true, "light damage: grey smoke from the engine bay"],
		["dmg2", "damage", "dmg2_0", 2, 6, true, "heavy damage: black smoke, sparks, soot"],
		["dmg3", "damage", "dmg3_0", 2, 6, true, "critical: fire at the right wing root"],
		["crash", "damage", "crash_0", 8, 8, false, "a hit shears the right outer wing panel; it rolls into a spiral and hits; burnt wreck with the panel lying behind it"],
	]
