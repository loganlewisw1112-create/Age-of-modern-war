extends RefCounted
## G13 slice 5: the approved UA-04 Seraph as a posable model for its full animated sheet (owner 2026-12-08: "approved,
## start the seraph"). Same airframe as O.seraph_cell() / O.ser_w6(kind 4) in tools/art/g13_air_option_models.gd
## (S1 Lifeline: 24 m wide-body cabin for 16 litters, the Gryphon's tandem armoured cockpits scaled 1.25x, tandem stub
## wings with 4 maglev air-lift pods on their tips, split side doors, rear ramp, rescue hoists, small tail, dark
## gunmetal, no team colours). It is unarmed. Every moving part is driven by one pose dictionary `a`:
##   alt     height of the body origin above the ground pivot (m; 0 = standing on its wheels or on the cradle)
##   yaw, pitch, roll   body attitude about the body origin (rad)
##   pods    [front-left, front-right, rear-left, rear-right] tilt: 1 = axis up (hover), 0 = along f (cruise)
##   side    per pod sideways tilt about f (rad, + pushes the air to +r): all one way to slide, front against rear to pivot
##   thr     pod thrust 0..1 (length of the downwash); fan / ph = blade and air phase 0..1; bcn = roof beacon phase 0 / 1
##   gear    0 (up) .. 1 (down); ramp 0 (shut) .. 1 (down to the ground when landed)
##   door    split side doors, both sides: 0 shut .. 1 top half up as a shelter, bottom half down as a litter ramp
##   hdoor   working-side (left) door top half only, for the hoist, 0..1
##   hoist   {} or {"l": cable paid out (m), "spin": litter turn (rad), "load": casualty in the litter, "rider": medic on it}
##   people  [{"p": body point (m), "yaw": facing rad (body frame), "fr": figure frame, "kit": "medic"|"guard"|"hurt"}]
##   litters [{"p": body point of the litter centre, "yaw": rad, "load": bool}]   carried litters (3D)
##   dmg     0..3 damage stage; crash {"wreck": bool, "broken": bool}; broken_pod hides the rear right pod
##   fx      list of world effects (as the Gryphon: fireball, smoke, dust)
## Effects (air, smoke, fire) are drawn only when O.air is on (see O.render_air). Puffs, fireballs and flames are the
## Gryphon's (tools/art/g13_gryphon_anim.gd), so both aircraft burn and smoke the same way.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_gryphon_anim.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")

const UD := A.UD
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const WHITE := A.WHITE
const RED := A.RED
const GLASS := A.GLASS
const OLIVE := A.OLIVE
const HAZ_Y := A.HAZ_Y
const MAG := O.MAG
const MAG_D := O.MAG_D
const WRECK := G.WRECK
const BASKET := Color8(214, 120, 50)     # rescue litter basket (as the G12 roster hoist litter)
const ALT := 3.4
const HOIST_ALT := 6.0
const POD_R := 0.78
const POD_HL := 1.8
const PODS := [Vector3(6.9, -4.6, 4.35), Vector3(6.9, 4.6, 4.35), Vector3(-6.4, -4.6, 4.35), Vector3(-6.4, 4.6, 4.35)]
const SIDE := -1.0                     # the working side (left: hoist and litter ramp used in the sequences)
const HOOK := Vector3(2.6, SIDE * 3.15, 5.15)  # its hoist head (body)
## Human A kits (as L.scale_figure): medics in a pale vest, security in the trooper kit, the casualty in field kit.
const KIT_MEDIC := {"role": "scale", "weapon": "carbine", "wlen": 0.6, "pack": "small", "suit": Color8(104, 112, 84),
	"plate": Color8(196, 196, 186), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "nvg", "bulk": 2.4, "web": Color8(150, 40, 36)}
const KIT_HURT := {"role": "scale", "weapon": "carbine", "wlen": 0.6, "pack": "small", "suit": Color8(104, 112, 84),
	"plate": Color8(78, 84, 66), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "nvg", "bulk": 2.4, "web": Color8(72, 68, 52)}


static func hover() -> Dictionary:
	return {"alt": ALT, "pods": [1.0, 1.0, 1.0, 1.0], "side": [0.0, 0.0, 0.0, 0.0], "thr": 1.0, "fan": 0.0, "ph": 0.0,
		"bcn": 0, "gear": 0.0, "ramp": 0.0, "door": 0.0, "hdoor": 0.0, "hoist": {}, "people": [], "litters": [],
		"dmg": 0, "crash": {}, "fx": []}


## The whole scene for one frame. T = ground pose at the pivot (facing yaw already in it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var Tb := body(T, a)
	var cr: Dictionary = a.get("crash", {})
	var wreck := bool(cr.get("wreck", false))
	var pt := M.part(S, 1)
	var h: Array = L.rp(WRECK if wreck else UD)
	_hull(S, pt, Tb, a, h, wreck)
	_doors(S, pt, Tb, a, h)
	_gear(S, pt, Tb, float(a.gear))
	_ramp(S, pt, Tb, float(a.ramp), h)
	_hoist(S, pt, Tb, a)
	for lt: Dictionary in a.get("litters", []):
		_litter(S, Tb, lt.p, float(lt.yaw), bool(lt.load), OLIVE)
	_damage(pt, Tb, a)
	if bool(cr.get("broken", false)):
		# the rear right pod, torn off with the outer half of its stub wing, lies on the ground close beside the wreck
		# (aft of the right sponson, turned 40 deg), so the hull hides it from the left and it never seems to float
		var Ty := M.sub(T, Vector3.ZERO, float(a.get("yaw", 0.0)))
		var Tg := M.sub(Ty, Vector3(-8.4, 5.6, 0.0), 0.7)
		_pod(pt, Tg, Vector3(0.0, 0.0, POD_R), 0.0, 0.0, a, true)
		A._plate(pt, Tg, [Vector3(0.8, -0.7, 0.62), Vector3(0.8, -1.7, 0.6), Vector3(-0.8, -1.6, 0.6), Vector3(-1.0, -0.7, 0.62)], 0.3, h)
	for e: Dictionary in a.get("fx", []):
		var Te: Dictionary = T if bool(e.get("ground", false)) else Tb
		G._fx(pt, Te, e)


static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(T, Vector3(0, 0, float(a.alt)), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))


## People (2D figure sprites) for frame a, for a render scaled hk about the ground origin with screen origin o.
static func people(S: Array, T: Dictionary, a: Dictionary, hk: float, o: Vector2) -> void:
	var Tb := body(T, a)
	var all: Array = a.get("people", []).duplicate()
	var ho: Dictionary = a.get("hoist", {})
	if bool(ho.get("rider", false)):   # the hoist medic rides on the litter's head end, holding the cable
		var e := HOOK - Vector3(0, 0, float(ho.l))
		all.append({"p": e + Vector3(0.75, 0.0, -1.12), "yaw": -SIDE * PI * 0.5, "fr": "idle", "kit": "medic"})
	for tr: Dictionary in all:
		var w: Vector3 = M.wm(Tb, tr.p) * hk
		var yaw := float(T.yaw) + float(a.get("yaw", 0.0)) + float(tr.yaw)
		var kk := posmod(int(round(yaw / (PI / 4.0))), 8)
		var fr := String(tr.fr)
		var kit: Dictionary = G.KIT
		match String(tr.get("kit", "guard")):
			"medic":
				kit = KIT_MEDIC
			"hurt":
				kit = KIT_HURT
		M.sprite(S, w, func(cv): FIG.draw(cv, kit, kk, fr, M.scr_w(o, w).floor(), hk), 1.0, 0.0)


# ------------------------------------------------------------------ airframe (as O.ser_w6 kind 4)
static func _hull(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, wreck: bool) -> void:
	var cab := A._oct(2.4, 3.0, 2.3)
	M.loft(pt, T, [[-12.0, A._oct(0.6, 4.5, 0.5)], [-9.0, A._oct(1.9, 3.7, 1.8)], [-6.0, cab], [7.5, cab]], h, {"cap1": false})
	M.loft(pt, T, [[7.5, cab], [7.7, A._oct(2.44, 3.0, 2.19)]], h, {"cap0": false, "cap1": false})
	var gl: Array = L.rp(Color8(60, 64, 62) if wreck else GLASS)
	A._x(func(S2: Array, T2: Dictionary) -> void: _nose(M.part(S2, 1), T2, h, gl), S, M.sub(T, Vector3(-1.3, 0, -0.06)), 1.25)
	var pods: Array = a.pods
	var side: Array = a.side
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0)
		for i in 6:   # cabin windows
			var f := -1.0 - i * 1.0
			M.dpoly(pt, T, [Vector3(f, s * 2.41, 3.5), Vector3(f + 0.45, s * 2.41, 3.5), Vector3(f + 0.45, s * 2.41, 3.92), Vector3(f, s * 2.41, 3.92)],
				Color8(50, 54, 54) if wreck else GLASS, sn)
		O._cross(pt, T, Vector3(-4.2, s * 2.42, 2.3), Vector3(0.75, 0, 0), Vector3(0, 0, 0.75), sn)
		# rescue hoist on a davit over the door
		L.rod(pt, T, Vector3(2.6, s * 2.0, 5.25), Vector3(2.6, s * 3.2, 5.45), 0.07, L.rp(STEEL), 4)
		L.bx(pt, T, 2.4, 2.8, s * 3.1 - 0.15, s * 3.1 + 0.15, 5.15, 5.55, L.rp(HAZ_Y))
		# gear sponson
		A._bxs(pt, T, -5.6, -1.4, s * 2.3, s * 2.9, 0.5, 1.5, h, Vector3(0.4, 0.4, 0.0))
		# stub wings fore and aft with the lift pods on their tips
		for fi in 2:
			var f: float = [6.9, -6.4][fi]
			var j := fi * 2 + (0 if s < 0.0 else 1)
			if bool(a.get("broken_pod", false)) and j == 3:
				A._plate(pt, T, [Vector3(f + 1.1, s * 2.3, 4.6), Vector3(f + 0.9, s * 3.3, 4.58), Vector3(f - 0.9, s * 3.1, 4.58), Vector3(f - 1.0, s * 2.3, 4.6)], 0.34, h)
				continue
			A._plate(pt, T, [Vector3(f + 1.1, s * 2.3, 4.6), Vector3(f + 0.8, s * 4.15, 4.55), Vector3(f - 0.8, s * 4.15, 4.55),
				Vector3(f - 1.0, s * 2.3, 4.6)], 0.34, h)
			A._haz(pt, T, Vector3(f + 0.8, s * 4.1, 4.56), Vector3(f - 0.8, s * 4.1, 4.56), 4, Vector3(0, 0, 1))
			_pod(pt, T, PODS[j], float(pods[j]), float(side[j]), a, wreck)
		# small tail
		A._plate(pt, T, [Vector3(-10.6, 0.0, 7.22), Vector3(-11.3, s * 3.0, 7.22), Vector3(-11.9, s * 3.0, 7.22), Vector3(-12.05, 0.0, 7.22)], 0.14, h)
	M.prism(pt, T, [Vector3(-8.9, -0.11, 5.0), Vector3(-11.4, -0.11, 4.85), Vector3(-11.95, -0.11, 7.1), Vector3(-10.8, -0.11, 7.1)], Vector3(0, 0.22, 0), h)
	M.dpx(pt, T, Vector3(-11.3, 0.0, 7.25), RED, Vector3(0, 0, 1))
	# roof: red cross, light bar (flashes red / white in turn while it flies), laser jammer
	O._cross(pt, T, Vector3(3.2, 0.0, 5.31), Vector3(1.0, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1))
	L.bx(pt, T, 5.4, 5.7, -0.9, 0.9, 5.3, 5.45, L.rp(DARK))
	var bc := int(a.get("bcn", 0))
	for k in 6:
		var on := not wreck and float(a.thr) > 0.05 and (k % 2) == bc
		var col: Color = (RED if k % 2 == 0 else WHITE) if on else Color8(70, 40, 40) if k % 2 == 0 else Color8(110, 110, 104)
		M.dpx(pt, T, Vector3(5.71, -0.75 + k * 0.3, 5.38), col, Vector3(1, 0, 0))
	L.cylz(pt, T, -6.4, 0.0, 5.2, 5.5, 0.34, L.rp(STEEL_D), 10, {}, 0.24)


## The Gryphon's tandem armoured cockpits (O.nose_a), in colours h and gl; scaled 1.25x by the caller.
static func _nose(pt: Dictionary, T: Dictionary, h: Array, gl: Array) -> void:
	M.loft(pt, T, [[7.2, A._oct(1.95, 2.45, 1.75)], [8.8, A._oct(1.5, 2.1, 1.35, 0.4)], [10.2, A._oct(0.7, 1.7, 0.65, 0.45)],
		[10.9, A._oct(0.15, 1.6, 0.12)]], h, {"cap0": false})
	M.loft(pt, T, [[8.5, A._sec(0.5, 3.0, 0.22)], [9.2, A._sec(0.62, 3.0, 0.42)], [9.9, A._sec(0.5, 2.6, 0.3)], [10.45, A._sec(0.1, 2.3, 0.05)]], gl)
	M.loft(pt, T, [[6.4, A._sec(0.6, 4.25, 0.2)], [7.2, A._sec(0.72, 4.3, 0.48)], [8.3, A._sec(0.64, 4.0, 0.44)], [8.9, A._sec(0.2, 3.6, 0.1)]], gl)
	for f: float in [9.55, 7.75]:
		var z := 3.42 if f > 9.0 else 4.78
		M.dline(pt, T, Vector3(f, -0.55, z - 0.12), Vector3(f, 0.55, z - 0.12), DARK, Vector3(0, 0, 1))
	A._bxs(pt, T, 6.6, 8.6, -0.9, 0.9, 3.9, 4.2, h, Vector3(0.0, 0.3, 0.2))


## Maglev air-lift pod at c (as O._magpod): tilt hv (1 axis up, 0 along f), sideways tilt side about f. Rim-driven fan
## on maglev bearings turned by the deep red coils, cold air only: the downwash leaves the exit duct whenever it has thrust.
static func _pod(pt: Dictionary, T: Dictionary, c: Vector3, hv: float, side: float, a: Dictionary, wreck: bool) -> void:
	var r := POD_R
	var hl := POD_HL
	var Ts := A._pv(T, c, Vector3.ZERO, 0.0, 0.0, side)
	var Tp := A._pv(Ts, c, Vector3.ZERO, 0.0, PI * 0.5 * hv)
	L.cylf(pt, Tp, c.x - hl, c.x + hl, r, c.z, L.rp(WRECK if wreck else UD), 16, {}, -1.0, c.y)
	L.cylf(pt, Tp, c.x + hl, c.x + hl + 0.16, r * 0.94, c.z, L.rp(STEEL_D), 16, {}, -1.0, c.y)   # intake lip
	var fi := Vector3(c.x + hl + 0.17, c.y, c.z)
	A._disc(pt, Tp, fi, Vector3(1, 0, 0), r * 0.8, Color8(30, 34, 38), 14)                       # fan face
	var fp := float(a.fan) * TAU / 9.0
	for k in 9:   # rim-driven fan blades
		var t := TAU * k / 9.0 + fp
		M.dline(pt, Tp, fi + Vector3(0.01, cos(t) * r * 0.2, sin(t) * r * 0.2), fi + Vector3(0.01, cos(t + 0.45) * r * 0.78, sin(t + 0.45) * r * 0.78), STEEL, Vector3(1, 0, 0))
	var lit := float(a.thr) > 0.05 and not wreck
	L.ring(pt, Tp, fi.x + 0.005, c.z, r * 0.8, MAG if lit else MAG_D, 16, c.y)                   # rotor ring
	A._disc(pt, Tp, fi + Vector3(0.02, 0, 0), Vector3(1, 0, 0), r * 0.18, STEEL, 8)
	for k in 3:   # electromagnet coil bands
		var f := c.x + hl * 0.55 - k * hl * 0.5
		L.ring(pt, Tp, f, c.z, r * 1.005, MAG if lit else MAG_D, 18, c.y)
		L.ring(pt, Tp, f - 0.08, c.z, r * 1.005, MAG_D, 18, c.y)
	L.cylf(pt, Tp, c.x - hl - 0.25, c.x - hl, r * 0.96, c.z, L.rp(STEEL_D), 16, {}, r, c.y)       # wide exit duct
	var fo := Vector3(c.x - hl - 0.26, c.y, c.z)
	A._disc(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.86, Color8(44, 48, 52), 14)
	for k in 6:   # stator vanes
		var t := TAU * k / 6.0
		M.dline(pt, Tp, fo + Vector3(-0.01, 0, 0), fo + Vector3(-0.01, cos(t) * r * 0.86, sin(t) * r * 0.86), STEEL_D, Vector3(-1, 0, 0))
	if lit:
		O._downwash(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.85, 2.2 * float(a.thr), 4, float(a.ph))


## Split side doors, f 1.0 to 4.2 on both sides: shut in flight; opening, the top half swings up on its top hinge as a
## rain shelter and the bottom half drops on its sill hinge into a litter ramp that reaches the ground (door 1). hdoor
## opens only the working side's top half, for the hoist.
static func _doors(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array) -> void:
	var dr := float(a.get("door", 0.0))
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0)
		var top := dr
		if s == SIDE:
			top = maxf(top, float(a.get("hdoor", 0.0)))
		var bot := dr
		var d0 := Vector3(1.0, s * 2.41, 0.8)
		if top <= 0.0 and bot <= 0.0:
			var q := [d0, Vector3(4.2, d0.y, 0.8), Vector3(4.2, d0.y, 3.6), Vector3(1.0, d0.y, 3.6)]
			for i in 4:
				M.dline(pt, T, q[i], q[(i + 1) % 4], DARK, sn)
			M.dline(pt, T, Vector3(1.0, s * 2.41, 2.2), Vector3(4.2, s * 2.41, 2.2), DARK, sn)
			continue
		var z0 := 2.2 if bot <= 0.0 else 0.8
		var z1 := 2.2 if top <= 0.0 else 3.6
		M.dpoly(pt, T, [Vector3(1.0, d0.y, z0), Vector3(4.2, d0.y, z0), Vector3(4.2, d0.y, z1), Vector3(1.0, d0.y, z1)], Color8(34, 36, 36), sn)
		if bot > 0.0:
			for z: float in [1.3, 2.1, 2.9]:   # litter racks inside
				M.dline(pt, T, Vector3(1.2, s * 2.415, z), Vector3(4.0, s * 2.415, z), OLIVE, sn)
		var pr := M.part(S, 1)
		if top > 0.0:
			var Tu := A._pv(T, Vector3(0.0, s * 2.42, 3.6), Vector3.ZERO, 0.0, 0.0, s * 1.75 * top)
			M.prism(pr, Tu, [Vector3(1.0, s * 2.42, 3.6), Vector3(4.2, s * 2.42, 3.6), Vector3(4.2, s * 2.42, 2.2), Vector3(1.0, s * 2.42, 2.2)], Vector3(0, -s * 0.1, 0), h)
		else:
			M.dline(pt, T, Vector3(1.0, s * 2.41, 2.2), Vector3(4.2, s * 2.41, 2.2), DARK, sn)
		if bot > 0.0:
			var Tl := A._pv(T, Vector3(0.0, s * 2.42, 0.8), Vector3.ZERO, 0.0, 0.0, -s * 2.18 * bot)
			M.prism(pr, Tl, [Vector3(1.0, s * 2.42, 0.8), Vector3(4.2, s * 2.42, 0.8), Vector3(4.2, s * 2.42, 2.2), Vector3(1.0, s * 2.42, 2.2)], Vector3(0, -s * 0.1, 0), h)
			A._haz(pr, Tl, Vector3(1.0, s * 2.5, 2.2), Vector3(4.2, s * 2.5, 2.2), 6, sn)


## Main wheels under the sponsons and the nose leg; gear 0 = up inside, 1 = down.
static func _gear(S: Array, pt: Dictionary, T: Dictionary, g: float) -> void:
	if g <= 0.02:
		return
	var up := (1.0 - g) * 0.9
	var Tg := M.sub(T, Vector3(0, 0, up))
	for s: float in [-1.0, 1.0]:
		for f: float in [-4.8, -2.2]:
			L.rod(pt, T, Vector3(f, s * 2.6, 0.9), Vector3(f, s * 2.6, 0.48 + up), 0.07, L.rp(STEEL_D), 4)
			L.wheel(S, Tg, f, s * 2.6, 0.48, 0.38)
	L.rod(pt, T, Vector3(9.6, 0.0, 1.0), Vector3(9.6, 0.0, 0.42 + up), 0.06, L.rp(STEEL_D), 4)
	L.wheel(S, Tg, 9.6, 0.0, 0.42, 0.32)


## Rear ramp hinged at the cabin floor (f -6.3, z 0.75): shut along the upswept tail, open (1) on the ground.
static func _ramp(S: Array, pt: Dictionary, T: Dictionary, rp: float, h: Array) -> void:
	if rp <= 0.0:
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(-6.3, s * 1.75, 0.75), Vector3(-9.0, s * 1.2, 2.2), DARK, Vector3(0, s, -0.3))
		return
	var ang := lerpf(0.493, -0.21, rp)
	var dir := Vector3(-cos(ang), 0.0, sin(ang))
	var hg := Vector3(-6.3, 0.0, 0.75)
	var e := hg + dir * 3.37
	var pr := M.part(S, 1)
	M.dpoly(pt, T, [Vector3(-6.4, -1.55, 0.77), Vector3(-6.4, 1.55, 0.77), Vector3(-8.9, 1.15, 2.1), Vector3(-8.9, -1.15, 2.1)], Color8(18, 20, 20), Vector3(-0.3, 0, -1))
	M.dpoly(pt, T, [Vector3(-8.95, -1.15, 2.1), Vector3(-8.95, 1.15, 2.1), Vector3(-8.95, 1.15, 3.4), Vector3(-8.95, -1.15, 3.4)], Color8(18, 20, 20), Vector3(-1, 0, 0))
	A._plate(pr, T, [hg + Vector3(0, -1.6, 0), hg + Vector3(0, 1.6, 0), e + Vector3(0, 1.6, 0), e + Vector3(0, -1.6, 0)], 0.12, h)
	var nl := Vector3(sin(ang), 0.0, cos(ang))
	for i in 6:
		var q := hg + dir * (0.4 + i * 0.5) + nl * 0.01
		M.dline(pr, T, q + Vector3(0, -1.4, 0), q + Vector3(0, 1.4, 0), Color8(40, 44, 44), nl)
	A._haz(pr, T, e + nl * 0.01 + Vector3(0, -1.6, 0), e + nl * 0.01 + Vector3(0, 1.6, 0), 8, nl)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-7.2, s * 1.5, 2.3), hg + dir * 2.0 + Vector3(0, s * 1.45, 0.05), 0.05, L.rp(STEEL_D), 4)


## Rescue hoist (working side): the cable runs straight down from the hoist head; on it a rescue litter basket on a
## four-leg bridle, slowly turning (spin), empty or with a casualty strapped in.
static func _hoist(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var ho: Dictionary = a.get("hoist", {})
	if ho.is_empty():
		return
	var l := float(ho.l)
	var hk := HOOK - Vector3(0, 0, l)
	M.dline(pt, T, HOOK, hk, Color8(40, 40, 38))
	M.dpx(pt, T, hk, HAZ_Y)
	if l < 0.6:
		return
	_litter(S, T, hk + Vector3(0, 0, -1.25), float(ho.get("spin", 0.0)), bool(ho.get("load", false)), BASKET, hk)


## A litter centred at c (body point), long axis turned yaw from f: a rescue basket or a field litter (2.0 x 0.6 m),
## a casualty strapped in when loaded; with a bridle up to point br when hung on the hoist.
static func _litter(S: Array, T: Dictionary, c: Vector3, yaw: float, load: bool, col: Color, br := Vector3.INF) -> void:
	var pt := M.part(S, 1)
	var Tl := A._pv(T, c, Vector3.ZERO, yaw)
	L.bx(pt, Tl, c.x - 1.0, c.x + 1.0, c.y - 0.3, c.y + 0.3, c.z - 0.12, c.z + 0.08, L.rp(col))
	if col == BASKET:   # basket rails
		for s: float in [-1.0, 1.0]:
			L.rod(pt, Tl, Vector3(c.x - 1.0, c.y + s * 0.3, c.z + 0.2), Vector3(c.x + 1.0, c.y + s * 0.3, c.z + 0.2), 0.03, L.rp(Color8(150, 80, 36)), 3)
	else:   # carry poles
		for s: float in [-1.0, 1.0]:
			L.rod(pt, Tl, Vector3(c.x - 1.25, c.y + s * 0.3, c.z), Vector3(c.x + 1.25, c.y + s * 0.3, c.z), 0.03, L.rp(STEEL_D), 3)
	if load:   # casualty: legs, torso, head, a white blanket strap
		L.bx(pt, Tl, c.x - 0.85, c.x + 0.45, c.y - 0.2, c.y + 0.2, c.z + 0.08, c.z + 0.3, L.rp(Color8(104, 112, 84)))
		L.bx(pt, Tl, c.x + 0.5, c.x + 0.78, c.y - 0.12, c.y + 0.12, c.z + 0.08, c.z + 0.32, L.rp(Color8(176, 140, 110)))
		L.bx(pt, Tl, c.x - 0.25, c.x + 0.05, c.y - 0.24, c.y + 0.24, c.z + 0.08, c.z + 0.34, L.rp(WHITE))
	if br != Vector3.INF:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var q := c + Vector3(sx * 0.9 * cos(yaw) - sy * 0.28 * sin(yaw), sx * 0.9 * sin(yaw) + sy * 0.28 * cos(yaw), 0.2)
				M.dline(pt, T, q, br, Color8(60, 60, 56))


## Damage stages: 1 = grey smoke from the rear right pod; 2 = thick black smoke, sparks and soot; 3 = fire at that
## stub wing's root as well.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var dg := int(a.dmg)
	var cr: Dictionary = a.get("crash", {})
	if dg <= 0 and cr.is_empty():
		return
	if dg >= 2 or bool(cr.get("wreck", false)):
		for p: Vector3 in [Vector3(-5.0, 2.45, 3.4), Vector3(-1.2, 2.45, 1.6), Vector3(4.6, 2.45, 2.8), Vector3(-6.0, 2.9, 4.95), Vector3(0.5, 1.2, 5.32)]:
			A._disc(pt, T, p, Vector3(0, 1, 0.5), 0.5, Color8(28, 26, 24), 8)
			M.dpx(pt, T, p, Color8(12, 12, 12), Vector3(0, 1, 0))
	if not O.air:
		return
	var ph := float(a.ph)
	var src := Vector3(-6.4, 4.6, 3.6)
	if dg >= 1:
		var col := G.C_SMOKE_L if dg == 1 else G.C_SMOKE
		var n := 5 if dg == 1 else 8
		for i in n:
			var u := (float(i) + ph) / n
			var p := src + Vector3(-u * (6.0 if dg == 1 else 9.0), 0.4 * u, 0.6 + u * (2.0 if dg == 1 else 3.6))
			G._puff(pt, T, p, 0.35 + u * (1.1 if dg == 1 else 2.0), Color(col.r, col.g, col.b, col.a * (1.0 - u * 0.7)))
	if dg >= 2:
		for i in 3:
			M.dpx(pt, T, src + Vector3(-0.4 - i * 0.3 - ph * 0.4, 0.2 + i * 0.1, 0.4 + i * 0.25), Color(1.0, 0.85, 0.4, 0.95))
	if dg >= 3:
		var fs := Vector3(-6.4, 2.6, 4.75)
		G._flames(pt, T, fs, 1.0, ph)
		for i in 6:
			var u := (float(i) + ph) / 6.0
			G._puff(pt, T, fs + Vector3(-u * 7.0, 0.3 * u, 1.0 + u * 4.0), 0.55 + u * 2.2, Color(0.12, 0.12, 0.11, 0.6 * (1.0 - u * 0.6)))


# ------------------------------------------------------------------ sequences
## Every sheet in order: {sheet: [[frame name, pose], ...]}.
static func sheets() -> Dictionary:
	var out := {}
	# hover: idle loop, side-slide, pivot on the spot, banks
	var fr: Array = []
	for i in 6:
		var u := i / 6.0
		var a := hover()
		a.alt = ALT + 0.12 * sin(TAU * u)
		a.pitch = 0.01 * sin(TAU * u + 1.0)
		a.roll = 0.008 * sin(TAU * u * 2.0 + 0.5)
		a.pods = [1.0 - 0.04 * sin(TAU * u), 1.0 - 0.04 * sin(TAU * u + 1.6), 1.0 - 0.04 * sin(TAU * u + 3.1), 1.0 - 0.04 * sin(TAU * u + 4.7)]
		_tick(a, u, i)
		fr.append(["idle_%d" % i, a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.side = [sg * 0.38, sg * 0.38, sg * 0.38, sg * 0.38]   # all four push the air one way, the craft slides the other
			a.roll = sg * 0.06
			_tick(a, i * 0.5, i)
			fr.append(["slide_%s_%d" % [sd, i], a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.side = [sg * 0.34, sg * 0.34, -sg * 0.34, -sg * 0.34]   # front pair against rear pair: turns on the spot
			_tick(a, i * 0.5, i)
			fr.append(["pivot_%s_%d" % [sd, i], a])
	for sd: String in ["l", "r"]:
		var a := cruise(0.0)
		a.roll = 0.16 if sd == "l" else -0.16   # + roll = left side down
		fr.append(["bank_" + sd, a])
	out["hover"] = fr
	# cruise: pods along f, hover-to-cruise swivel (front pair leads), corkscrew descent (4C)
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.alt = ALT + 0.05 * sin(TAU * i / 4.0)
		_tick(a, i / 4.0, i)
		fr.append(["move_%d" % i, a])
	for i in 6:
		var x := (i + 1) / 6.0
		var a := hover()
		var fx := G._sm(clampf(x * 1.25, 0.0, 1.0))
		var rx := G._sm(clampf(x * 1.25 - 0.25, 0.0, 1.0))
		a.pods = [1.0 - fx, 1.0 - fx, 1.0 - rx, 1.0 - rx]
		a.pitch = -0.04 * sin(PI * x)
		_tick(a, x, i)
		fr.append(["tocruise_%d" % i, a])
	for i in 2:
		var a := hover()
		a.pods = [0.55, 0.55, 0.65, 0.65]
		a.roll = 0.2
		a.pitch = -0.06
		a.side = [0.15, 0.15, 0.15, 0.15]
		_tick(a, i * 0.5, i)
		fr.append(["spiral_%d" % i, a])
	out["cruise"] = fr
	# cradle: on the padded cradle at the top of its tube (gear up, pods idle), spool, lift off, climb to hover
	fr = []
	var cd := hover()
	cd.alt = 0.0
	cd.thr = 0.0
	fr.append(["cradle", cd])
	for i in 2:
		var a := cd.duplicate(true)
		a.thr = 0.35 + 0.35 * i
		_tick(a, i * 0.5, i)
		fr.append(["spool_%d" % i, a])
	for i in 3:
		var a := hover()
		a.alt = [0.5, 1.4, 2.4][i]
		_tick(a, i / 3.0, i)
		fr.append(["lift_%d" % i, a])
	var cl := hover()
	cl.alt = ALT
	fr.append(["climb", cl])
	out["cradle"] = fr
	# land: glide and flare (4B) to the wounded, gear down, touch down, pods swivel level, doors and ramp open
	fr = []
	for i in 4:
		var x := i / 3.0
		var a := hover()
		a.alt = lerpf(7.0, 4.2, x)
		a.pods = [lerpf(0.35, 0.95, x), lerpf(0.35, 0.95, x), lerpf(0.25, 0.9, x), lerpf(0.25, 0.9, x)]
		a.pitch = [-0.02, 0.05, 0.11, 0.06][i]   # nose comes up to bleed speed (the flare)
		_tick(a, x, i)
		fr.append(["glide_%d" % i, a])
	for i in 3:
		var a := hover()
		a.alt = [3.0, 1.8, 0.8][i]
		a.gear = [0.4, 0.8, 1.0][i]
		a.pitch = 0.015
		_tick(a, i / 3.0, i)
		fr.append(["descend_%d" % i, a])
	var td := hover()
	td.alt = 0.0
	td.gear = 1.0
	td.thr = 0.45
	fr.append(["touch", td])
	for i in 3:
		var a := td.duplicate(true)
		var x := (i + 1) / 3.0
		a.pods = [1.0 - x, 1.0 - x, 1.0 - x, 1.0 - x]
		a.thr = 0.3 * (1.0 - x)
		a.door = x
		a.ramp = x
		_tick(a, x, i)
		fr.append(["open_%d" % i, a])
	out["land"] = fr
	# load: landed, doors and ramp open, two litter teams carry casualties up the side-door ramp, security on guard
	fr = []
	for i in 6:
		var a := td.duplicate(true)
		a.pods = [0.0, 0.0, 0.0, 0.0]
		a.thr = 0.0
		a.door = 1.0
		a.ramp = 1.0
		a.fan = 0.0
		var ld := _load(i)
		a.people = ld[0]
		a.litters = ld[1]
		fr.append(["load_%d" % i, a])
	out["load"] = fr
	# hoist: hovers 6 m up where it cannot land, working-side top door up, litter lowered, casualty strapped in, winched up
	fr = []
	var hs: Array = [
		{"l": 0.3, "hd": 0.5},
		{"l": 1.2, "hd": 1.0, "rider": true, "spin": 0.0},
		{"l": 5.0, "hd": 1.0, "rider": true, "spin": 0.15},
		{"l": 8.8, "hd": 1.0, "rider": true, "spin": 0.3},
		{"l": 9.78, "hd": 1.0, "spin": 0.35, "ground": 1},
		{"l": 9.78, "hd": 1.0, "spin": 0.35, "load": true, "ground": 2},
		{"l": 7.0, "hd": 1.0, "rider": true, "load": true, "spin": 0.5},
		{"l": 3.4, "hd": 1.0, "rider": true, "load": true, "spin": 0.6},
		{"l": 1.0, "hd": 1.0, "load": true, "spin": 0.0, "in": true},
		{"l": 0.3, "hd": 0.45},
	]
	for i in hs.size():
		var c: Dictionary = hs[i]
		var a := hover()
		a.alt = HOIST_ALT + 0.06 * sin(TAU * i / 10.0)
		a.hdoor = float(c.hd)
		a.hoist = {"l": float(c.l) + (a.alt - HOIST_ALT), "spin": float(c.get("spin", 0.0)), "load": bool(c.get("load", false)),
			"rider": bool(c.get("rider", false))}
		_tick(a, i / 10.0, i)
		var gz := -float(a.alt)
		var hp := Vector3(HOOK.x, HOOK.y, gz)
		var g := int(c.get("ground", 0))
		if i < 4:   # the casualty waits on the ground below
			a.people = [{"p": hp + Vector3(0.4, SIDE * 1.6, 0.0), "yaw": -SIDE * PI * 0.5, "fr": "wounded", "kit": "hurt"}]
		elif g == 1:   # medic beside the litter helps the casualty in
			a.people = [{"p": hp + Vector3(0.2, SIDE * 1.1, 0.0), "yaw": -SIDE * PI * 0.5, "fr": "wounded", "kit": "hurt"},
				{"p": hp + Vector3(1.4, SIDE * 0.7, 0.0), "yaw": PI, "fr": "crouch", "kit": "medic"}]
		elif g == 2:
			a.people = [{"p": hp + Vector3(1.5, SIDE * 0.7, 0.0), "yaw": PI, "fr": "idle", "kit": "medic"}]
		if bool(c.get("in", false)):   # swung in to the door by the crewman
			a.hoist.l = float(c.l)
		fr.append(["hoist_%d" % i, a])
	out["hoist"] = fr
	# damage stages and the crash
	fr = []
	for dgi in 3:
		for i in 2:
			var a := hover()
			a.dmg = dgi + 1
			_tick(a, i * 0.5, i)
			fr.append(["dmg%d_%d" % [dgi + 1, i], a])
	var pod: Vector3 = PODS[3]
	var cr: Array = [
		{"alt": ALT, "roll": 0.0, "pitch": 0.0, "yaw": 0.0, "fx": [{"k": "fireball", "p": pod, "r": 2.0, "t": 0.1}]},
		{"alt": 3.0, "roll": -0.12, "pitch": -0.05, "yaw": 0.08, "bp": true, "fx": [{"k": "fireball", "p": pod, "r": 2.2, "t": 0.45}]},
		{"alt": 2.2, "roll": -0.24, "pitch": -0.1, "yaw": 0.25, "bp": true, "thr": 0.5},
		{"alt": 1.1, "roll": -0.34, "pitch": -0.14, "yaw": 0.45, "bp": true, "thr": 0.3},
		{"alt": -0.25, "roll": -0.16, "pitch": -0.05, "yaw": 0.6, "bp": true, "thr": 0.0, "fx": [{"k": "fireball", "p": Vector3(-2.0, 2.0, 0.6), "r": 5.5, "t": 0.06, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 10.0, "t": 0.1, "ground": true}]},
		{"alt": -0.4, "roll": -0.1, "pitch": -0.03, "yaw": 0.65, "bp": true, "thr": 0.0, "fx": [{"k": "fireball", "p": Vector3(-2.0, 2.0, 0.6), "r": 6.5, "t": 0.35, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 10.0, "t": 0.5, "ground": true}]},
		{"alt": -0.4, "roll": -0.1, "pitch": -0.03, "yaw": 0.65, "bp": true, "thr": 0.0, "wreck": true, "fx": [{"k": "fireball", "p": Vector3(-2.0, 2.0, 0.6), "r": 6.5, "t": 0.7, "ground": true}]},
		{"alt": -0.4, "roll": -0.1, "pitch": -0.03, "yaw": 0.65, "bp": true, "thr": 0.0, "wreck": true, "fx": [{"k": "smoke", "p": Vector3(-3.0, 1.0, 5.2), "r": 2.6, "t": 0.5}]},
	]
	for i in 8:
		var c: Dictionary = cr[i]
		var a := hover()
		a.dmg = 3 if i < 4 else 0
		for key: String in ["alt", "roll", "pitch", "yaw", "thr", "fx"]:
			if c.has(key):
				a[key] = c[key]
		a.broken_pod = bool(c.get("bp", false))
		_tick(a, i / 8.0, i)
		if bool(c.get("wreck", false)):
			a.crash = {"wreck": true, "broken": true}
			a.thr = 0.0
		fr.append(["crash_%d" % i, a])
	out["damage"] = fr
	return out


## Sequences for the manifest and the previews: [name, sheet, first frame, count, fps, loop, note].
static func seqs() -> Array:
	return [
		["idle", "hover", "idle_0", 6, 8, true, "hover idle: bob, pod trim, air, beacon flashing"],
		["slide_l", "hover", "slide_l_0", 2, 8, true, "side-slide to the left: all four pods tilt, air pushed right"],
		["slide_r", "hover", "slide_r_0", 2, 8, true, "side-slide to the right"],
		["pivot_l", "hover", "pivot_l_0", 2, 8, true, "pivot left on the spot: front pods push one way, rear pods the other (step the facing while it plays)"],
		["pivot_r", "hover", "pivot_r_0", 2, 8, true, "pivot right on the spot"],
		["bank_l", "hover", "bank_l", 1, 1, true, "banked turn left (cruise)"],
		["bank_r", "hover", "bank_r", 1, 1, true, "banked turn right (cruise)"],
		["move", "cruise", "move_0", 4, 8, true, "cruise, pods along f pushing air back"],
		["to_cruise", "cruise", "tocruise_0", 6, 8, false, "hover to cruise: front pods swivel first, rear pods follow; reversed = cruise to hover"],
		["spiral", "cruise", "spiral_0", 2, 8, true, "corkscrew descent (4C) when anti-air is near: banked, pods half down (step the facing and lower alt)"],
		["launch", "cradle", "cradle", 7, 8, false, "on the cradle at the top of its tube, spool, lift off, climb to hover; recovery = reversed"],
		["land", "land", "glide_0", 11, 8, false, "glide and flare (4B), gear down, touch down, pods swivel level, side doors split and ramp drops; take-off = reversed"],
		["load", "load", "load_0", 6, 8, true, "landed: two litter teams carry casualties up the side-door ramp, security on guard (loop while loading)"],
		["hoist", "hoist", "hoist_0", 10, 6, false, "hover 6 m up, right top door up, litter and medic lowered, casualty strapped in, winched up and swung in"],
		["dmg1", "damage", "dmg1_0", 2, 6, true, "light damage: grey smoke"],
		["dmg2", "damage", "dmg2_0", 2, 6, true, "heavy damage: black smoke, sparks, soot"],
		["dmg3", "damage", "dmg3_0", 2, 6, true, "critical: fire at the rear right stub wing"],
		["crash", "damage", "crash_0", 8, 8, false, "rear right pod blows, it rolls in, impact fireball, burnt wreck with the pod torn off"],
	]


static func cruise(u: float) -> Dictionary:
	var a := hover()
	a.pods = [0.0, 0.0, 0.0, 0.0]
	a.pitch = 0.015
	a.thr = 0.8
	a.ph = u
	a.fan = u * 2.0
	return a


## Air and fan phase u, beacon on alternate frames.
static func _tick(a: Dictionary, u: float, i: int) -> void:
	a.ph = fposmod(u, 1.0)
	a.fan = u * 2.0
	a.bcn = i % 2


## Two litter teams walking in from the working side, up the side-door ramp and in (6-frame loop, half a cycle apart),
## and two security troopers kneeling on guard. Returns [people, litters].
static func _load(i: int) -> Array:
	var pp: Array = []
	var lt: Array = []
	for k in 2:
		var u := fposmod(i / 6.0 + k * 0.5, 1.0)
		var x := 2.6 + (0.5 if k == 0 else -0.5)
		var yf := lerpf(12.0, 1.4, u)   # front bearer
		var yr := yf + 2.4
		for y: float in [yf, yr]:
			if y > 2.35:
				pp.append({"p": Vector3(x, SIDE * y, _deck(y)), "yaw": -SIDE * PI * 0.5, "fr": "walk_%d" % ((i + k * 3 + (0 if y == yf else 3)) % 6), "kit": "medic"})
		var yc := (yf + yr) * 0.5
		lt.append({"p": Vector3(x, SIDE * yc, _deck(yc) + 0.85), "yaw": PI * 0.5, "load": true})
	pp.append({"p": Vector3(12.5, SIDE * 6.0, 0.0), "yaw": SIDE * 0.4, "fr": "crouch", "kit": "guard"})
	pp.append({"p": Vector3(-14.5, SIDE * 5.0, 0.0), "yaw": PI - SIDE * 0.4, "fr": "crouch", "kit": "guard"})
	return [pp, lt]


## Height of the walking surface (body frame, landed) at distance y out from the centre line: ground, then up the door ramp, then the sill.
static func _deck(y: float) -> float:
	var e := 2.42 + 1.4 * cos(2.18 - PI * 0.5)
	if y >= e:
		return 0.0
	if y <= 2.42:
		return 0.8
	return lerpf(0.8, 0.0, (y - 2.42) / (e - 2.42))
