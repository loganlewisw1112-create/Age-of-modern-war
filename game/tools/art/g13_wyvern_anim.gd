extends RefCounted
## G13 slice 5: the approved UA-01 Wyvern as a posable model for its full animated sheet (owner 2026-12-08: "approved,
## start the wyvern"). Same airframe as A.wyvern() in tools/art/g13_air_models.gd (approved as drawn in step 1): 16 m
## faceted strike VTOL, bubble canopy, twin canted fins, fold B swing-back wings with a jet nacelle on each tip (EWR VJ
## 101C), a lift fan under a spine door hinged at its rear edge and a three-bearing swivel tail nozzle (F-35B), internal
## missile bay, nose cannon, bunker grey-green with its team patches. Every moving part is driven by one pose `a`:
##   alt     height of the body origin above the ground pivot (m; 0 = standing on its wheels)
##   yaw, pitch, roll   body attitude about the body origin (rad)
##   fold    wing fold 0 (out) .. 1 (swung back 44 deg beside the rear fuselage, fold B)
##   nac     [left, right] nacelle tilt: 1 = exhaust straight down (hover), 0 = along f (cruise); past 1 tips the exhaust
##           forward (pushes the craft back), so opposite tilts turn it on the spot
##   door    spine lift-fan door 0 (flush) .. 1 (hinged up 60 deg at its rear edge); fan = lift-fan thrust 0..1
##   noz     tail nozzle 0 (aft) .. 1 (turned straight down, three-bearing swivel)
##   thr     jet thrust 0..1 (plume length), ab = afterburner 0..1; ph = air and flicker phase 0..1
##   gear    0 (up) .. 1 (down); bay = missile bay doors 0 (shut) .. 1 (open)
##   msl     [{"y": side offset, "drop": m below the rack, "d": m flown forward, "fl": launch flash 0..1}]
##   gun     nose cannon flash 0..1, gun_smoke 0..1, tracer phase
##   dmg     0..3; crash {"wreck": bool}; canopy_off; seat {} or {"z": m above the cockpit, "burn": rocket 0..1}
##   broken  the right nacelle is gone (blown off); fx = world effects (as the Gryphon: fireball, smoke, dust)
## Effects (jets, lift-fan air, flashes, smoke, fire) are drawn only when O.air is on (see O.render_air). Puffs,
## fireballs and flames are the Gryphon's (tools/art/g13_gryphon_anim.gd). Team patches are drawn as team decals,
## so the canvas mask gives the team-colour mask sheet.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_gryphon_anim.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")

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
const TOP := 2.29
const FOLD := 0.77
const NAC := Vector3(-3.15, 5.32, 1.42)       # right nacelle centre (left mirrored)
const COCKPIT := Vector3(4.3, 0.0, 1.9)
const PILOT := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "small", "suit": Color8(96, 104, 92),
	"plate": Color8(70, 76, 72), "helm": Color8(200, 200, 190), "visor": Color8(40, 50, 60), "boot": Color8(50, 46, 40),
	"head": "nvg", "bulk": 2.3, "web": Color8(80, 76, 60)}
const C_HOT := Color(1.0, 0.72, 0.3, 0.6)
const C_HOT_CORE := Color(1.0, 0.9, 0.55, 0.82)
const C_AB := Color(1.0, 0.5, 0.2, 0.5)
const C_DIAMOND := Color(1.0, 0.98, 0.85, 0.95)


static func hover() -> Dictionary:
	return {"alt": ALT, "fold": 0.0, "nac": [1.0, 1.0], "door": 1.0, "fan": 1.0, "noz": 1.0, "thr": 1.0, "ab": 0.0,
		"ph": 0.0, "gear": 0.0, "bay": 0.0, "msl": [], "gun": 0.0, "gun_smoke": 0.0, "dmg": 0, "crash": {},
		"canopy_off": false, "seat": {}, "broken": false, "fx": []}


static func cruise(u: float) -> Dictionary:
	var a := hover()
	a.nac = [0.0, 0.0]
	a.door = 0.0
	a.fan = 0.0
	a.noz = 0.0
	a.thr = 0.85
	a.pitch = 0.02
	a.ph = fposmod(u, 1.0)
	return a


static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(T, Vector3(0, 0, float(a.alt)), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))


## The whole scene for one frame. T = ground pose at the pivot (facing yaw already in it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var Tb := body(T, a)
	var cr: Dictionary = a.get("crash", {})
	var wreck := bool(cr.get("wreck", false))
	var pt := M.part(S, 1)
	var h: Array = L.rp(WRECK if wreck else UH)
	var hd: Array = L.rp(WRECK if wreck else UD)
	_body(S, pt, Tb, a, h, hd, wreck)
	_wings(S, pt, Tb, a, h, hd, wreck)
	_spine(S, pt, Tb, a, hd)
	_nozzle(pt, Tb, a)
	_bay(S, pt, Tb, a)
	_gun(pt, Tb, a)
	_gear(S, pt, Tb, float(a.gear))
	_damage(pt, Tb, a)
	_seat(S, pt, Tb, a)
	if wreck and bool(a.get("broken", false)):
		# the blown-off right nacelle, thrown clear as it rolled, lies on the ground behind the tail
		var Ty := M.sub(T, Vector3.ZERO, float(a.get("yaw", 0.0)))
		var Tg := M.sub(Ty, Vector3(-11.8, -2.6, 0.0), 2.3)
		_nacelle(pt, Tg, Vector3(0.0, 0.0, 0.42), 0.0, a, true, 1.0)
	for e: Dictionary in a.get("fx", []):
		var Te: Dictionary = T if bool(e.get("ground", false)) else Tb
		G._fx(pt, Te, e)


# ------------------------------------------------------------------ airframe (as A.wyvern)
static func _body(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, hd: Array, wreck: bool) -> void:
	M.loft(pt, T, [[-7.6, A._sec(0.5, 1.5, 0.42)], [-6.0, A._sec(0.85, 1.5, 0.55)], [-3.0, A._sec(1.25, 1.5, 0.72)],
		[1.0, A._sec(1.3, 1.5, 0.78)], [4.0, A._sec(0.85, 1.45, 0.68)], [6.5, A._sec(0.42, 1.38, 0.38)], [8.0, A._sec(0.04, 1.32, 0.04)]], h)
	if bool(a.get("canopy_off", false)):   # canopy jettisoned: the open cockpit tub and the empty seat rails
		M.dpoly(pt, T, [Vector3(3.0, -0.36, 2.13), Vector3(5.6, -0.3, 2.07), Vector3(5.6, 0.3, 2.07), Vector3(3.0, 0.36, 2.13)], Color8(24, 26, 26), Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(4.6, -0.3, 2.1), Vector3(5.2, -0.28, 2.08), DARK if wreck else STEEL_D, Vector3(0, 0, 1))
	else:
		M.loft(pt, T, [[2.9, V._ell(0.08, 2.05, 0.06, 6)], [3.7, V._ell(0.4, 2.12, 0.3, 6)], [5.0, V._ell(0.36, 2.06, 0.27, 6)],
			[5.9, V._ell(0.05, 1.96, 0.04, 6)]], L.rp(Color8(60, 64, 62) if wreck else GLASS))
		M.dline(pt, T, Vector3(4.3, -0.38, 2.2), Vector3(4.3, 0.38, 2.2), DARK, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(2.0, s * 1.06, 1.3), Vector3(3.3, s * 0.95, 1.36), Vector3(3.3, s * 0.95, 1.72), Vector3(2.0, s * 1.06, 1.68)],
			DARK, Vector3(0, s, 0))
		A._plate(pt, T, [Vector3(-6.0, s * 0.8, 1.5), Vector3(-7.0, s * 2.6, 1.5), Vector3(-7.7, s * 2.6, 1.5), Vector3(-7.6, s * 0.6, 1.5)], 0.1, h)
		M.prism(pt, T, [Vector3(-5.1, s * 0.62, 1.82), Vector3(-7.3, s * 0.62, 1.82), Vector3(-7.9, s * 1.55, 3.3), Vector3(-6.8, s * 1.55, 3.3)],
			Vector3(0, s * 0.08, 0), h)
	if not wreck:
		M.dpoly(pt, T, [Vector3(-2.0, -0.35, 2.235), Vector3(-0.6, -0.35, 2.27), Vector3(-0.6, 0.35, 2.27), Vector3(-2.0, 0.35, 2.235)], A.TEAMG, Vector3(0, 0, 1), true)


## Fixed gloves and the fold B outer wings (swing back about the root leading edge), each with its tip nacelle, which
## turns the other way as the wing folds so it keeps pointing forward.
static func _wings(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, hd: Array, wreck: bool) -> void:
	var fold := float(a.fold)
	var nac: Array = a.nac
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(2.2, s * 1.1, 1.52), Vector3(0.0, s * 1.95, 1.52), Vector3(-3.4, s * 1.95, 1.52), Vector3(-4.3, s * 1.1, 1.52)], 0.16, h)
		A._haz(pt, T, Vector3(0.0, s * 1.96, 1.53), Vector3(-3.4, s * 1.96, 1.53), 8, Vector3(0, 0, 1))
		var fy := s * FOLD * fold
		var Tw := A._pv(T, Vector3(0.0, s * 1.95, 1.5), Vector3.ZERO, fy)
		A._plate(pt, Tw, [Vector3(0.0, s * 1.95, 1.5), Vector3(-2.4, s * 5.0, 1.5), Vector3(-3.9, s * 5.0, 1.5), Vector3(-3.4, s * 1.95, 1.5)], 0.14, h)
		if not wreck:
			M.dpoly(pt, Tw, [Vector3(-1.9, s * 3.9, 1.51), Vector3(-2.3, s * 4.6, 1.51), Vector3(-3.6, s * 4.6, 1.51), Vector3(-3.3, s * 3.9, 1.51)], A.TEAMG, Vector3(0, 0, 1), true)
		if s > 0.0 and bool(a.get("broken", false)):
			M.dpoly(pt, Tw, [Vector3(-2.4, s * 4.98, 1.52), Vector3(-3.9, s * 4.98, 1.52), Vector3(-3.6, s * 4.4, 1.52), Vector3(-2.7, s * 4.5, 1.52)], Color8(20, 18, 16), Vector3(0, 0, 1))
			continue
		var c := Vector3(NAC.x, s * NAC.y, NAC.z)
		var Tn := A._pv(Tw, c, Vector3.ZERO, -fy)
		_nacelle(pt, Tn, c, float(nac[0 if s < 0.0 else 1]), a, wreck, s)


## Wingtip swivel nacelle (two jets in one pod) at c, tilted t (1 exhaust down, 0 along f). Hot jet when running.
static func _nacelle(pt: Dictionary, T: Dictionary, c: Vector3, t: float, a: Dictionary, wreck: bool, s: float) -> void:
	var Tn := A._pv(T, c, Vector3.ZERO, 0.0, PI * 0.5 * t)
	L.cylf(pt, Tn, c.x - 1.4, c.x + 1.3, 0.4, c.z, L.rp(WRECK if wreck else UD), 12, {}, -1.0, c.y)
	L.cylf(pt, Tn, c.x + 1.3, c.x + 1.6, 0.3, c.z, L.rp(STEEL_D), 12, {}, 0.36, c.y)
	A._disc(pt, Tn, Vector3(c.x + 1.61, c.y, c.z), Vector3(1, 0, 0), 0.26, DARK)
	L.cylf(pt, Tn, c.x - 1.75, c.x - 1.4, 0.26, c.z, L.rp(DARK), 12, {}, 0.34, c.y)
	A._haz(pt, Tn, Vector3(c.x - 0.2, c.y, c.z + 0.41), Vector3(c.x + 0.4, c.y, c.z + 0.41), 4, Vector3(0, 0, 1))
	if not wreck:
		M.dpx(pt, Tn, Vector3(c.x + 1.0, c.y + s * 0.4, c.z), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		_jet(pt, Tn, Vector3(c.x - 1.75, c.y, c.z), Vector3(-1, 0, 0), 0.26, 3.0, a)


## Hot jet from m along dir: orange sheath and yellow core that flicker with ph; with afterburner a longer, paler
## outer flame and three bright shock diamonds.
static func _jet(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float, a: Dictionary) -> void:
	var th := float(a.thr)
	if not O.air or th <= 0.02:
		return
	var ph := float(a.ph)
	var ab := float(a.get("ab", 0.0))
	var k := th * (0.9 + 0.1 * sin(ph * TAU * 3.0 + m.y))
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	if ab > 0.0:
		for q: Vector3 in [sd, uz]:
			M.dpoly(pt, T, [m + q * r * 1.1, m + d * ln * (1.0 + 0.9 * ab) * k, m - q * r * 1.1], C_AB)
		for i in 3:
			G._puff(pt, T, m + d * ln * (0.22 + 0.2 * i) * k, r * (0.45 - 0.08 * i), C_DIAMOND)
	for q: Vector3 in [sd, uz]:
		M.dpoly(pt, T, [m + q * r, m + d * ln * k, m - q * r], C_HOT)
		M.dpoly(pt, T, [m + q * r * 0.45, m + d * ln * 0.55 * k, m - q * r * 0.45], C_HOT_CORE)
	G._puff(pt, T, m + d * 0.05, r * 0.85, Color(1.0, 0.85, 0.5, 0.7 * th))   # glowing nozzle mouth


## Spine lift-fan door, hinged at its rear edge (60 deg open to hover), and the cold lift-fan air under the belly.
static func _spine(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, hd: Array) -> void:
	var dr := float(a.door)
	if dr <= 0.02:
		M.dline(pt, T, Vector3(0.6, -0.57, TOP + 0.01), Vector3(2.6, -0.57, TOP + 0.01), DARK, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(0.6, 0.57, TOP + 0.01), Vector3(2.6, 0.57, TOP + 0.01), DARK, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(2.6, -0.57, TOP + 0.01), Vector3(2.6, 0.57, TOP + 0.01), DARK, Vector3(0, 0, 1))
		return
	M.dpoly(pt, T, [Vector3(0.7, -0.55, TOP), Vector3(2.5, -0.55, TOP), Vector3(2.5, 0.55, TOP), Vector3(0.7, 0.55, TOP)], DARK, Vector3(0, 0, 1))
	for i in 5:   # fan inlet guide vanes
		var f := 0.9 + i * 0.36
		M.dline(pt, T, Vector3(f, -0.48, TOP + 0.01), Vector3(f, 0.48, TOP + 0.01), STEEL_D, Vector3(0, 0, 1))
	var pr := M.part(S, 1)
	var Td := A._pv(T, Vector3(0.6, 0, TOP), Vector3.ZERO, 0.0, 1.05 * dr)
	A._plate(pr, Td, [Vector3(0.6, -0.58, TOP + 0.06), Vector3(2.6, -0.58, TOP + 0.06), Vector3(2.6, 0.58, TOP + 0.06), Vector3(0.6, 0.58, TOP + 0.06)], 0.06, hd)
	A._haz(pr, Td, Vector3(2.55, -0.55, TOP + 0.07), Vector3(2.55, 0.55, TOP + 0.07), 6, Vector3(0, 0, 1))
	var fn := float(a.fan)
	if fn > 0.05 and O.air:
		O._downwash(pt, T, Vector3(1.6, 0.0, 0.74), Vector3(0, 0, -1), 0.55, 2.4 * fn, 4, float(a.ph))


## Three-bearing swivel nozzle at the tail: aft (noz 0) to straight down (noz 1), hot jet out of it.
static func _nozzle(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var t := float(a.noz)
	var p0 := Vector3(-7.6, 0.0, 1.5)
	var Tz := A._pv(T, p0, Vector3.ZERO, 0.0, PI * 0.5 * t)
	var dark: Array = L.rp(DARK)
	L.cylf(pt, Tz, p0.x - 0.35, p0.x, 0.37, p0.z, L.rp(STEEL_D), 10, {}, 0.4, 0.0)
	L.cylf(pt, Tz, p0.x - 0.75, p0.x - 0.35, 0.34, p0.z, dark, 10, {}, 0.37, 0.0)
	for k in 2:   # the bearing joints
		L.ring(pt, Tz, p0.x - 0.35 - k * 0.2, p0.z, 0.36, STEEL, 12, 0.0)
	if not bool(a.get("crash", {}).get("wreck", false)):
		_jet(pt, Tz, Vector3(p0.x - 0.76, 0.0, p0.z), Vector3(-1, 0, 0), 0.3, 2.8, a)


## Internal missile bay: two doors hinged at the belly edges swing down; each missile drops on its ejector, falls
## clear, lights its motor and flies on along f with a smoke trail.
static func _bay(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var b := float(a.bay)
	if b <= 0.02:
		M.dline(pt, T, Vector3(-2.6, 0.85, 0.73), Vector3(1.6, 0.85, 0.73), DARK, Vector3(0, 0.3, -1))
		M.dline(pt, T, Vector3(-2.6, -0.85, 0.73), Vector3(1.6, -0.85, 0.73), DARK, Vector3(0, -0.3, -1))
		M.dline(pt, T, Vector3(-2.6, 0.0, 0.72), Vector3(1.6, 0.0, 0.72), DARK, Vector3(0, 0, -1))
	else:
		M.dpoly(pt, T, [Vector3(-2.6, -0.85, 0.725), Vector3(1.6, -0.85, 0.725), Vector3(1.6, 0.85, 0.725), Vector3(-2.6, 0.85, 0.725)], Color8(22, 24, 24), Vector3(0, 0, -1))
		var pr := M.part(S, 1)
		for s: float in [-1.0, 1.0]:
			var Td := A._pv(T, Vector3(0.0, s * 0.85, 0.72), Vector3.ZERO, 0.0, 0.0, s * PI * 0.5 * b)
			A._plate(pr, Td, [Vector3(1.6, s * 0.85, 0.72), Vector3(1.6, s * 0.02, 0.72), Vector3(-2.6, s * 0.02, 0.72), Vector3(-2.6, s * 0.85, 0.72)], -0.05, L.rp(UD))
	for m: Dictionary in a.get("msl", []):
		var d := float(m.get("d", 0.0))
		if d > 60.0:
			continue
		var y := float(m.y)
		var z := 0.95 - float(m.get("drop", 0.0))
		var x0 := -1.6 + d
		var mp := M.part(S, 1)
		L.cylf(mp, T, x0, x0 + 1.9, 0.1, z, L.rp(WHITE), 8, {}, 0.02, y)
		for fs: float in [-1.0, 1.0]:   # tail fins
			M.dline(mp, T, Vector3(x0 + 0.05, y + fs * 0.24, z), Vector3(x0 + 0.35, y, z), Color8(140, 140, 132))
			M.dline(mp, T, Vector3(x0 + 0.05, y, z + fs * 0.24), Vector3(x0 + 0.35, y, z), Color8(140, 140, 132))
		if float(m.get("drop", 0.0)) > 0.0 and d < 0.3:   # ejector arm pushing it out
			L.rod(mp, T, Vector3(x0 + 0.9, y, 0.95), Vector3(x0 + 0.9, y, z + 0.1), 0.03, L.rp(STEEL_D), 3)
		if d >= 0.8 and O.air:
			A._plume(mp, T, Vector3(x0, y, z), Vector3(-1, 0, 0), 0.1, 1.2 + minf(d, 10.0) * 0.1)
			var n := int(clampf(d / 2.5, 0.0, 6.0))
			for i in n:   # smoke trail, thinning
				var q := d - 2.0 - i * 2.6
				if q < 0.0:
					break
				G._puff(mp, T, Vector3(-1.6 + q, y, z - 0.05 * i), 0.18 + i * 0.07, Color(0.82, 0.82, 0.8, 0.42 - i * 0.06))
		var fl := float(m.get("fl", 0.0))
		if fl > 0.0 and O.air:   # motor ignition flash
			G._puff(mp, T, Vector3(x0 - 0.2, y, z), 0.35 * fl + 0.15, G.C_FIRE)
			G._puff(mp, T, Vector3(x0 - 1.6, y, z + 0.1), 0.5 * fl + 0.2, G.C_SMOKE_L)


## Nose cannon: muzzle flash, tracers going out ahead, gun smoke drifting back.
static func _gun(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	L.rod(pt, T, Vector3(5.2, 0.5, 1.5), Vector3(6.9, 0.46, 1.44), 0.05, L.rp(DARK), 4)
	if not O.air:
		return
	var mz := Vector3(7.0, 0.46, 1.44)
	var fl := float(a.gun)
	if fl > 0.0:
		G._puff(pt, T, mz + Vector3(0.3 + 0.3 * fl, 0, 0), 0.25 + 0.25 * fl, G.C_FIRE)
		G._puff(pt, T, mz + Vector3(0.2, 0, 0), 0.13 + 0.1 * fl, G.C_CORE)
		var tp := float(a.get("tr", 0.0))
		for k in 3:   # tracers: bright dashes ahead, spaced along the stream
			var x := 3.0 + fposmod(tp + k / 3.0, 1.0) * 18.0
			M.dline(pt, T, mz + Vector3(x, 0, -x * 0.015), mz + Vector3(x + 1.6, 0, -(x + 1.6) * 0.015), Color(1.0, 0.9, 0.5, 0.95))
	var sm := float(a.get("gun_smoke", 0.0))
	if sm > 0.0:
		for k in 3:
			G._puff(pt, T, mz + Vector3(-0.6 - k * 0.9, 0.1 * k, 0.1 + k * 0.15), 0.18 + 0.12 * k, Color(0.72, 0.72, 0.7, 0.35 * sm))


## Nose leg and the two main legs; gear 0 = up inside, 1 = down.
static func _gear(S: Array, pt: Dictionary, T: Dictionary, g: float) -> void:
	if g <= 0.02:
		return
	var up := (1.0 - g) * 0.7
	var Tg := M.sub(T, Vector3(0, 0, up))
	L.rod(pt, T, Vector3(5.0, 0.0, 1.0), Vector3(5.0, 0.0, 0.3 + up), 0.06, L.rp(STEEL_D), 4)
	L.wheel(S, Tg, 5.0, 0.0, 0.3, 0.22)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-2.2, s * 1.05, 0.9), Vector3(-2.2, s * 1.05, 0.36 + up), 0.06, L.rp(STEEL_D), 4)
		L.wheel(S, Tg, -2.2, s * 1.05, 0.36, 0.3)


## Damage stages: 1 = grey smoke from the right nacelle; 2 = thick black smoke, sparks and soot; 3 = fire at the
## right wing root as well.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var dg := int(a.dmg)
	var cr: Dictionary = a.get("crash", {})
	if dg <= 0 and cr.is_empty():
		return
	if dg >= 2 or bool(cr.get("wreck", false)):
		for p: Vector3 in [Vector3(-1.5, 1.6, 1.68), Vector3(1.5, 0.9, 1.9), Vector3(-4.5, 0.7, 1.95), Vector3(-2.6, 3.4, 1.65)]:
			A._disc(pt, T, p, Vector3(0, 0.3, 1), 0.35, Color8(28, 26, 24), 8)
			M.dpx(pt, T, p, Color8(12, 12, 12), Vector3(0, 0, 1))
	if not O.air:
		return
	var ph := float(a.ph)
	var src := Vector3(NAC.x - 1.0, NAC.y, NAC.z + 0.3)
	if dg >= 1:
		var col := G.C_SMOKE_L if dg == 1 else G.C_SMOKE
		var n := 5 if dg == 1 else 8
		for i in n:
			var u := (float(i) + ph) / n
			var p := src + Vector3(-u * (6.0 if dg == 1 else 9.0), 0.3 * u, 0.4 + u * (1.6 if dg == 1 else 3.0))
			G._puff(pt, T, p, 0.25 + u * (0.9 if dg == 1 else 1.6), Color(col.r, col.g, col.b, col.a * (1.0 - u * 0.7)))
	if dg >= 2:
		for i in 3:
			M.dpx(pt, T, src + Vector3(-0.4 - i * 0.3 - ph * 0.4, 0.15 + i * 0.1, 0.2 + i * 0.2), Color(1.0, 0.85, 0.4, 0.95))
	if dg >= 3:
		var fs := Vector3(-1.6, 2.0, 1.7)
		G._flames(pt, T, fs, 0.7, ph)
		for i in 6:
			var u := (float(i) + ph) / 6.0
			G._puff(pt, T, fs + Vector3(-u * 6.0, 0.2 * u, 0.8 + u * 3.2), 0.4 + u * 1.7, Color(0.12, 0.12, 0.11, 0.6 * (1.0 - u * 0.6)))


## Ejection seat (Martin-Baker style) on its way out: the seat and the pilot on a rocket burning down through the
## open cockpit. a.seat = {"z": height above the cockpit, "burn": 0..1}.
static func _seat(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var st: Dictionary = a.get("seat", {})
	if st.is_empty():
		return
	var p := COCKPIT + Vector3(-0.3 * float(st.z) * 0.2, 0.0, float(st.z))
	var sp := M.part(S, 1)
	L.bx(sp, T, p.x - 0.35, p.x + 0.25, -0.28, 0.28, p.z, p.z + 0.25, L.rp(Color8(70, 72, 66)))
	L.bx(sp, T, p.x - 0.4, p.x - 0.25, -0.28, 0.28, p.z, p.z + 1.05, L.rp(Color8(70, 72, 66)))
	if float(st.get("burn", 0.0)) > 0.0 and O.air:
		A._plume(sp, T, p + Vector3(-0.1, 0, -0.05), Vector3(0, 0, -1), 0.16, 1.6 * float(st.burn))
		for i in 3:
			G._puff(sp, T, p + Vector3(-0.15 * i, 0.05 * i, -0.8 - i * 0.9), 0.22 + i * 0.12, Color(0.78, 0.78, 0.76, 0.45 - i * 0.1))


## The pilot in the ejection seat (a 2D figure sprite), for a render scaled hk about the ground origin.
static func people(S: Array, T: Dictionary, a: Dictionary, hk: float, o: Vector2) -> void:
	var st: Dictionary = a.get("seat", {})
	if st.is_empty():
		return
	var Tb := body(T, a)
	var p := COCKPIT + Vector3(-0.3 * float(st.z) * 0.2 + 0.05, 0.0, float(st.z) + 0.1)
	var w: Vector3 = M.wm(Tb, p) * hk
	var yaw := float(T.yaw) + float(a.get("yaw", 0.0))
	var kk := posmod(int(round(yaw / (PI / 4.0))), 8)
	M.sprite(S, w, func(cv): FIG.draw(cv, PILOT, kk, "crouch", M.scr_w(o, w).floor(), hk), 1.0, 0.0)


# ------------------------------------------------------------------ sequences
static func sheets() -> Dictionary:
	var out := {}
	# hover: idle loop, side-slide (roll into it), pivot on the spot (nacelles tilted against each other)
	var fr: Array = []
	for i in 6:
		var u := i / 6.0
		var a := hover()
		a.alt = ALT + 0.1 * sin(TAU * u)
		a.pitch = 0.012 * sin(TAU * u + 1.0)
		a.roll = 0.01 * sin(TAU * u * 2.0 + 0.5)
		a.nac = [1.0 - 0.03 * sin(TAU * u), 1.0 - 0.03 * sin(TAU * u + 2.0)]
		a.ph = u
		fr.append(["idle_%d" % i, a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.roll = sg * 0.1   # + roll lifts the right side: lean into the slide, the lift tilts with it
			a.ph = i * 0.5
			fr.append(["slide_%s_%d" % [sd, i], a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.nac = [1.0 + sg * 0.22, 1.0 - sg * 0.22]   # left pushes back and right pushes forward: nose swings left
			a.ph = i * 0.5
			fr.append(["pivot_%s_%d" % [sd, i], a])
	out["hover"] = fr
	# cruise: jet-borne flight, hover to cruise conversion, afterburner, banks, dive and pull-up
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.alt = ALT + 0.04 * sin(TAU * i / 4.0)
		fr.append(["move_%d" % i, a])
	for i in 6:
		var x := (i + 1) / 6.0
		var a := hover()
		a.nac = [1.0 - G._sm(clampf(x * 1.3, 0.0, 1.0)), 1.0 - G._sm(clampf(x * 1.3, 0.0, 1.0))]
		a.noz = 1.0 - G._sm(clampf(x * 1.3 - 0.15, 0.0, 1.0))
		a.door = 1.0 - G._sm(clampf(x * 1.6 - 0.6, 0.0, 1.0))
		a.fan = a.door
		a.pitch = -0.04 * sin(PI * x)
		a.thr = lerpf(1.0, 0.85, x)
		a.ph = x
		fr.append(["tocruise_%d" % i, a])
	for i in 2:
		var a := cruise(i * 0.5)
		a.ab = 1.0
		a.thr = 1.0
		fr.append(["ab_%d" % i, a])
	for sd: String in ["l", "r"]:
		var a := cruise(0.0)
		a.roll = 0.6 if sd == "l" else -0.6   # wide fast-jet bank, 35 deg (+ roll = left wing down)
		fr.append(["bank_" + sd, a])
	var dv := cruise(0.25)
	dv.pitch = -0.38
	dv.thr = 0.6
	fr.append(["dive", dv])
	var pu := cruise(0.5)
	pu.pitch = 0.42
	pu.thr = 1.0
	pu.ab = 0.7
	fr.append(["pullup", pu])
	out["cruise"] = fr
	# deck: on the slide-out deck wings folded; wings swing out, converts to lift (nacelles up, nozzle down, fan door
	# open), spools, lifts off with the gear coming up, climbs. Recovery = reversed (arrives overhead, straight down)
	fr = []
	var dk := hover()
	dk.alt = 0.0
	dk.fold = 1.0
	dk.nac = [0.0, 0.0]
	dk.door = 0.0
	dk.fan = 0.0
	dk.noz = 0.0
	dk.thr = 0.0
	dk.gear = 1.0
	fr.append(["deck", dk])
	for i in 4:
		var a := dk.duplicate(true)
		a.fold = 1.0 - G._sm((i + 1) / 4.0)
		fr.append(["unfold_%d" % i, a])
	for i in 3:
		var a := dk.duplicate(true)
		var x := (i + 1) / 3.0
		a.fold = 0.0
		a.nac = [G._sm(x), G._sm(x)]
		a.noz = G._sm(x)
		a.door = G._sm(clampf(x * 1.5, 0.0, 1.0))
		fr.append(["convert_%d" % i, a])
	for i in 2:
		var a := dk.duplicate(true)
		a.fold = 0.0
		a.nac = [1.0, 1.0]
		a.noz = 1.0
		a.door = 1.0
		a.thr = 0.35 + 0.35 * i
		a.fan = a.thr
		a.ph = i * 0.5
		fr.append(["spool_%d" % i, a])
	for i in 3:
		var a := hover()
		a.alt = [0.6, 1.5, 2.5][i]
		a.gear = [0.8, 0.45, 0.1][i]
		a.ph = i / 3.0
		fr.append(["lift_%d" % i, a])
	var cl := hover()
	fr.append(["climb", cl])
	out["deck"] = fr
	# strike: missile run in cruise (strafing run) and from a hover station at standoff range
	fr = []
	for mode in 2:
		var bays := [0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 0.55, 0.0]
		var drop := [0.0, 0.25, 0.7, 0.8, 0.8, 0.8, 0.8, 0.8]
		var dist := [0.0, 0.0, 0.0, 1.2, 7.0, 15.0, 99.0, 99.0]
		for i in 8:
			var a := cruise(i / 8.0) if mode == 0 else hover()
			if mode == 1:
				a.ph = i / 8.0
			a.bay = bays[i]
			var ms: Array = []
			if i >= 1:
				for y: float in [-0.4, 0.4]:
					ms.append({"y": y, "drop": drop[i], "d": dist[i], "fl": 1.0 if i == 3 else 0.0})
			a.msl = ms
			fr.append(["%s_%d" % ["run" if mode == 0 else "station", i], a])
	out["strike"] = fr
	# gun: nose cannon burst on a strafing run
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.gun = [1.0, 0.55, 1.0, 0.0][i]
		a.tr = i / 4.0
		a.gun_smoke = 0.25 * (i + 1)
		a.pitch = 0.012 if i < 3 else 0.02
		fr.append(["gun_%d" % i, a])
	out["gun"] = fr
	# damage stages and the crash: the right nacelle blows, the pilot ejects, it rolls in and hits
	fr = []
	for dgi in 3:
		for i in 2:
			var a := cruise(i * 0.5)
			a.dmg = dgi + 1
			fr.append(["dmg%d_%d" % [dgi + 1, i], a])
	var nac := Vector3(NAC.x, NAC.y, NAC.z)
	var cr: Array = [
		{"alt": ALT, "roll": 0.0, "pitch": 0.0, "yaw": 0.0, "fx": [{"k": "fireball", "p": nac, "r": 1.6, "t": 0.1}]},
		{"alt": 3.3, "roll": -0.25, "pitch": -0.04, "yaw": 0.08, "br": true, "canopy": true, "seat": {"z": 0.6, "burn": 0.6}, "fx": [{"k": "fireball", "p": nac, "r": 1.8, "t": 0.45}]},
		{"alt": 3.0, "roll": -0.55, "pitch": -0.1, "yaw": 0.2, "br": true, "canopy": true, "seat": {"z": 3.2, "burn": 1.0}},
		{"alt": 2.4, "roll": -0.9, "pitch": -0.22, "yaw": 0.35, "br": true, "canopy": true, "seat": {"z": 7.0, "burn": 0.4}},
		{"alt": 1.3, "roll": -1.15, "pitch": -0.35, "yaw": 0.5, "br": true, "canopy": true},
		{"alt": -0.2, "roll": -0.35, "pitch": -0.08, "yaw": 0.65, "br": true, "canopy": true, "fx": [{"k": "fireball", "p": Vector3(1.0, 0.5, 0.5), "r": 4.4, "t": 0.06, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 7.5, "t": 0.1, "ground": true}]},
		{"alt": -0.3, "roll": -0.2, "pitch": -0.05, "yaw": 0.7, "br": true, "canopy": true, "wreck": true, "fx": [{"k": "fireball", "p": Vector3(1.0, 0.5, 0.5), "r": 5.2, "t": 0.4, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 7.5, "t": 0.55, "ground": true}]},
		{"alt": -0.3, "roll": -0.2, "pitch": -0.05, "yaw": 0.7, "br": true, "canopy": true, "wreck": true, "fx": [{"k": "smoke", "p": Vector3(-1.0, 0.5, 1.8), "r": 2.0, "t": 0.5}]},
	]
	for i in 8:
		var c: Dictionary = cr[i]
		var a := cruise(i / 8.0)
		a.dmg = 3 if i < 5 else 0
		for key: String in ["alt", "roll", "pitch", "yaw", "fx"]:
			if c.has(key):
				a[key] = c[key]
		a.broken = bool(c.get("br", false))
		a.canopy_off = bool(c.get("canopy", false))
		a.seat = c.get("seat", {})
		a.thr = [0.85, 0.6, 0.4, 0.2, 0.1, 0.0, 0.0, 0.0][i]
		if bool(c.get("wreck", false)):
			a.crash = {"wreck": true}
		fr.append(["crash_%d" % i, a])
	out["damage"] = fr
	return out


## Sequences for the manifest and the previews: [name, sheet, first frame, count, fps, loop, note].
static func seqs() -> Array:
	return [
		["idle", "hover", "idle_0", 6, 8, true, "hover on four-point lift: lift fan (cold air), tail nozzle down and both tip nacelles down (hot jets); slight bob"],
		["slide_l", "hover", "slide_l_0", 2, 8, true, "side-slide left: rolls 6 deg into it so the lift tilts"],
		["slide_r", "hover", "slide_r_0", 2, 8, true, "side-slide right"],
		["pivot_l", "hover", "pivot_l_0", 2, 8, true, "pivot left on the spot: left nacelle tipped back, right tipped forward (step the facing while it plays)"],
		["pivot_r", "hover", "pivot_r_0", 2, 8, true, "pivot right on the spot"],
		["move", "cruise", "move_0", 4, 8, true, "jet-borne cruise: fan door shut, nozzle aft, nacelles forward"],
		["to_cruise", "cruise", "tocruise_0", 6, 8, false, "hover to cruise: nacelles swivel forward, nozzle swings aft, fan door closes last; reversed = cruise to hover"],
		["ab", "cruise", "ab_0", 2, 10, true, "afterburner for the strafing run and the overshoot"],
		["bank_l", "cruise", "bank_l", 1, 1, true, "wide fast-jet bank left, 35 deg"],
		["bank_r", "cruise", "bank_r", 1, 1, true, "wide fast-jet bank right"],
		["dive", "cruise", "dive", 1, 1, true, "diving from the high band into an attack"],
		["pullup", "cruise", "pullup", 1, 1, true, "pulling up and away after the pass (afterburner)"],
		["launch", "deck", "deck", 14, 8, false, "on the slide-out deck wings folded; wings swing out, converts to lift, spools, lifts off (gear up), climbs; recovery = reversed"],
		["run", "strike", "run_0", 8, 10, false, "missile run in cruise: bay doors open, a pair drop on their ejectors, motors light, they fly on, doors close"],
		["station", "strike", "station_0", 8, 10, false, "missile shot from a hover station at standoff range"],
		["gun", "gun", "gun_0", 4, 12, false, "nose cannon burst on a strafing run (loop frames 0-2 while firing)"],
		["dmg1", "damage", "dmg1_0", 2, 6, true, "light damage: grey smoke from the right nacelle"],
		["dmg2", "damage", "dmg2_0", 2, 6, true, "heavy damage: black smoke, sparks, soot"],
		["dmg3", "damage", "dmg3_0", 2, 6, true, "critical: fire at the right wing root"],
		["crash", "damage", "crash_0", 8, 8, false, "right nacelle blows off, canopy goes, the pilot ejects, it rolls in and hits; burnt wreck (the pilot's parachute is fx_eject)"],
	]
