extends RefCounted
## G13 slice 5: the approved UA-02 Gryphon as a posable model for its full animated sheet (owner 2026-12-08: "start
## Gryphon"). Same airframe as O.gryphon() in tools/art/g13_air_option_models.gd (option A nose, 25.2 m W1 swing wing,
## small tail, tilting 4-tube launchers, 4 maglev air-lift pods, dark gunmetal, no team colours), with every moving
## part driven by one pose dictionary `a`:
##   alt     height of the body origin above the ground pivot (m; 0 = standing on its wheels)
##   yaw, pitch, roll   body attitude about the body origin (rad)
##   sweep   wing sweep 0 (straight out) .. 0.5 (high-speed dash) .. 1 (77 deg oversweep to stow)
##   pods    [front-left, front-right, rear-left, rear-right] tilt: 1 = axis up (hover), 0 = along f (cruise)
##   side    sideways tilt of the pods for the side-slide (rad, + pushes the air to +r so the craft slides to -r)
##   thr     pod thrust 0..1 (length of the downwash); fan / ph = blade and air phase 0..1
##   launch  launcher 0 (stowed, bay shut) .. 0.4 (slid out) .. 1 (tilted 34 deg up, 10 deg out)
##   msl     per tube k (0..3, both sides fire together): distance flown along the launcher axis (m), < 0 = in the tube,
##           > 60 = gone; mfl = per tube launch flash 0..1
##   gun     chin minigun flash 0..1, gun_ph barrel turn; chaff phase 0..1 (< 0 = none)
##   gear    0 (up) .. 1 (down); ramp 0 (shut) .. 1 (down to the ground when landed)
##   troops  [{"p": body point (m), "yaw": facing rad (body frame), "fr": figure frame, "ground": bool}]
##   dmg     0..3 damage stage; crash dict {"fire": 0..1, "smoke": 0..1, "wreck": bool, "broken": bool}
##   fx      list of world effects [{"k": "fireball"|"smoke"|"dust", "p": body or ground point, "r": m, "t": 0..1}]
## Effects (air, smoke, fire, flashes, chaff) are drawn only when O.air is on, so O.render_air lays them over the
## outlined craft and the outline pass never edges them in black.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")

const UD := A.UD
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const WHITE := A.WHITE
const RED := A.RED
const LENS := A.LENS
const HAZ_K := A.HAZ_K
const MAG := O.MAG
const MAG_D := O.MAG_D
const WRECK := Color8(46, 44, 42)
const ALT := 3.4
const PODS := [Vector3(6.0, -3.32, 2.0), Vector3(6.0, 3.32, 2.0), Vector3(-4.5, -3.32, 2.0), Vector3(-4.5, 3.32, 2.0)]
## Human A trooper kit (as L.scale_figure).
const KIT := {"role": "scale", "weapon": "carbine", "wlen": 6.5, "pack": "small", "suit": Color8(104, 112, 84),
	"plate": Color8(78, 84, 66), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
	"head": "nvg", "bulk": 2.4, "web": Color8(72, 68, 52)}

const C_FIRE := Color(1.0, 0.55, 0.12, 0.92)
const C_FIRE_D := Color(0.78, 0.22, 0.06, 0.85)
const C_CORE := Color(1.0, 0.95, 0.7, 0.96)
const C_SMOKE := Color(0.24, 0.24, 0.23, 0.55)
const C_SMOKE_L := Color(0.55, 0.55, 0.52, 0.4)
const C_DUST := Color(0.55, 0.48, 0.36, 0.45)


static func hover() -> Dictionary:
	return {"alt": ALT, "sweep": 0.0, "pods": [1.0, 1.0, 1.0, 1.0], "side": 0.0, "thr": 1.0, "fan": 0.0, "ph": 0.0,
		"launch": 0.0, "msl": [-1.0, -1.0, -1.0, -1.0], "mfl": [0.0, 0.0, 0.0, 0.0], "gun": 0.0, "gun_ph": 0.0,
		"chaff": -1.0, "gear": 0.0, "ramp": 0.0, "troops": [], "dmg": 0, "crash": {}, "fx": []}


## The whole scene for one frame. T = ground pose at the pivot (facing yaw already in it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var Tb := M.sub(T, Vector3(0, 0, float(a.alt)), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))
	var cr: Dictionary = a.get("crash", {})
	var wreck := bool(cr.get("wreck", false))
	var pt := M.part(S, 1)
	var h: Array = L.rp(WRECK if wreck else UD)
	_hull(S, pt, Tb, a, h, wreck)
	_nose(pt, Tb, h, wreck)
	_wings(S, pt, Tb, a, h, wreck)
	_gear(S, pt, Tb, float(a.gear))
	_ramp(S, pt, Tb, a, h)
	_damage(pt, Tb, a)
	if bool(cr.get("broken", false)):
		# the snapped outer half of the right wing lies flat on the ground beside the wreck, turned a little
		var Ty := M.sub(T, Vector3.ZERO, float(a.get("yaw", 0.0)))
		var Tg := A._pv(Ty, Vector3(-2.2, 10.1, 0.0), Vector3(-1.2, 1.8, 0.0), 0.45)
		A._plate(pt, Tg, [Vector3(-0.4, 7.6, 0.3), Vector3(-2.0, 12.6, 0.3), Vector3(-3.8, 12.6, 0.3), Vector3(-2.8, 7.6, 0.3)], 0.26, h)
		M.dline(pt, Tg, Vector3(-0.4, 7.6, 0.31), Vector3(-2.8, 7.6, 0.31), Color8(20, 18, 16), Vector3(0, 0, 1))
	for e: Dictionary in a.get("fx", []):
		var Te: Dictionary = T if bool(e.get("ground", false)) else Tb
		_fx(pt, Te, e)


## Soldier figures (2D sprites) for frame a, for a render scaled hk about the ground origin with screen origin o.
static func troops(S: Array, T: Dictionary, a: Dictionary, hk: float, o: Vector2) -> void:
	var Tb := M.sub(T, Vector3(0, 0, float(a.alt)), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)), float(a.get("roll", 0.0)))
	for tr: Dictionary in a.get("troops", []):
		var Tt: Dictionary = T if bool(tr.get("ground", false)) else Tb
		var w: Vector3 = M.wm(Tt, tr.p) * hk
		var yaw := float(T.yaw) + float(a.get("yaw", 0.0)) + float(tr.yaw)
		var kk := posmod(int(round(yaw / (PI / 4.0))), 8)
		var fr := String(tr.fr)
		M.sprite(S, w, func(cv): FIG.draw(cv, KIT, kk, fr, M.scr_w(o, w).floor(), hk), 1.0, 0.0)


# ------------------------------------------------------------------ airframe
static func _hull(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, wreck: bool) -> void:
	var hd: Array = h
	M.loft(pt, T, [[-10.0, A._oct(0.45, 3.8, 0.4)], [-7.5, A._oct(1.55, 3.1, 1.25)], [-4.5, A._oct(2.0, 2.5, 1.85)],
		[7.2, A._oct(1.95, 2.45, 1.75)]], h, {"cap1": false})
	var pods: Array = a.pods
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(4.6, s * 2.01, 1.1), Vector3(5.9, s * 2.0, 1.1), Vector3(5.9, s * 2.0, 3.0), Vector3(4.6, s * 2.01, 3.0)], DARK, Vector3(0, s, 0))
		L.rod(pt, T, Vector3(5.25, s * 1.9, 2.15), Vector3(6.2, s * 2.7, 2.05), 0.05, L.rp(DARK), 4)       # door gun
		A._bxs(pt, T, -2.6, 2.6, s * 1.85, s * 2.4, 0.6, 1.5, hd, Vector3(0.4, 0.4, 0.0))                     # gear sponson
		for i in 5:
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.4), HAZ_K, Vector3(0, s, 0))
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.62), HAZ_K, Vector3(0, s, 0))
		_launcher(S, pt, T, a, s, hd)
		for k in 2:
			var j := (0 if k == 0 else 2) + (0 if s < 0.0 else 1)
			var c: Vector3 = PODS[j]
			A._bxs(pt, T, c.x - 0.45, c.x + 0.45, s * 1.8, s * 3.0, c.z - 0.15, c.z + 0.15, hd)               # spindle
			if bool(a.get("broken_pod", false)) and j == 3:
				continue
			_pod(pt, T, c, float(pods[j]), float(a.side), a, wreck)
		M.dline(pt, T, Vector3(-7.4, s * 1.5, 1.95), Vector3(-9.9, s * 0.45, 3.45), DARK, Vector3(0, s, -0.3))
	M.prism(pt, T, [Vector3(-7.7, -0.11, 4.15), Vector3(-10.1, -0.11, 4.05), Vector3(-10.75, -0.11, 6.3), Vector3(-9.55, -0.11, 6.3)], Vector3(0, 0.22, 0), h)
	M.dpx(pt, T, Vector3(-10.1, 0.0, 6.45), RED, Vector3(0, 0, 1))
	A._plate(pt, T, [Vector3(-9.35, 0.0, 6.42), Vector3(-10.15, 2.8, 6.42), Vector3(-10.75, 2.8, 6.42), Vector3(-10.9, 0.0, 6.42),
		Vector3(-10.75, -2.8, 6.42), Vector3(-10.15, -2.8, 6.42)], 0.14, h)
	L.cylz(pt, T, -6.2, 0.0, 4.2, 4.55, 0.36, L.rp(STEEL_D), 10, {}, 0.24)
	M.dpx(pt, T, Vector3(-6.0, 0.18, 4.5), LENS, Vector3(1, 1, 0.5))
	L.cylz(pt, T, -5.4, 0.0, 0.42, 0.68, 0.32, L.rp(STEEL_D), 10, {}, 0.36)
	_gun(pt, T, a)


## Chin minigun: three barrels that turn (gun_ph) and a muzzle flash (gun 0..1) with spent cases dropping.
static func _gun(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var g := Vector3(10.2, 0, 1.15)
	L.cylz(pt, T, g.x, 0.0, g.z - 0.18, g.z + 0.15, 0.3, L.rp(DARK), 10, {}, 0.34)
	var ph := float(a.gun_ph) * TAU / 3.0
	for k in 3:
		var t := ph + TAU * k / 3.0
		var off := Vector3(0, cos(t) * 0.07, sin(t) * 0.07)
		L.rod(pt, T, Vector3(g.x + 0.15, 0, g.z - 0.05) + off, Vector3(g.x + 1.2, 0, g.z - 0.08) + off, 0.03, L.rp(STEEL_D), 3)
	var fl := float(a.gun)
	if fl > 0.0 and O.air:
		var mz := Vector3(g.x + 1.3, 0, g.z - 0.08)
		_puff(pt, T, mz + Vector3(0.25 + 0.25 * fl, 0, 0), 0.22 + 0.22 * fl, C_FIRE)
		_puff(pt, T, mz + Vector3(0.18, 0, 0), 0.12 + 0.1 * fl, C_CORE)
		for k in 3:   # spent cases falling from the ejector
			M.dpx(pt, T, Vector3(g.x - 0.1 - k * 0.05, 0.25 + k * 0.08, g.z - 0.4 - k * 0.35 * fl), Color8(200, 160, 70))
	if float(a.get("gun_smoke", 0.0)) > 0.0 and O.air:
		var sm := float(a.gun_smoke)
		for k in 3:
			_puff(pt, T, Vector3(g.x + 1.6 + k * 0.5, 0, g.z + 0.1 + k * 0.25 * sm), 0.18 + 0.12 * k, Color(0.7, 0.7, 0.68, 0.35 * sm))


## Pop-out launcher on side s: slides out of its bay (launch 0..0.4), then tilts 34 deg up and 10 deg out on a hinge at
## its rear foot (0.4..1), so the missiles clear the front pods and the wing. Missiles fly out along its axis.
static func _launcher(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, s: float, hd: Array) -> void:
	var bay := [Vector3(-1.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 2.65), Vector3(-1.5, s * 2.01, 2.65)]
	var ln := float(a.launch)
	if ln <= 0.0:
		for i in 4:
			M.dline(pt, T, bay[i], bay[(i + 1) % 4], DARK, Vector3(0, s, 0))
		return
	M.dpoly(pt, T, bay, DARK, Vector3(0, s, 0))
	var sl := clampf(ln / 0.4, 0.0, 1.0)
	var tl := clampf((ln - 0.4) / 0.6, 0.0, 1.0)
	tl = tl * tl * (3.0 - 2.0 * tl)
	var dr := -(1.0 - sl) * 0.75 * s
	var Tl := M.part(S, 1)
	var Tlp := A._pv(T, Vector3(-1.4, s * 2.75, 1.9), Vector3(0, dr, 0), s * 0.17 * tl, 0.6 * tl)
	L.rod(Tl, T, Vector3(-1.2, s * 1.9, 2.0), Vector3(-1.2, s * 2.6 + dr, 2.0), 0.07, L.rp(STEEL), 4)          # slide rail
	if tl > 0.0:
		L.rod(Tl, T, Vector3(0.1, s * 1.95 + dr, 1.95), Vector3(0.1, s * 1.95 + dr, 1.95).lerp(Vector3(-0.26, s * 2.94 + dr, 2.69), tl), 0.08, L.rp(STEEL), 4)
	A._bxs(Tl, Tlp, -1.4, 0.45, s * 2.4, s * 3.1, 1.9, 2.6, hd)
	A._haz(Tl, Tlp, Vector3(-1.4, s * 3.11, 2.6), Vector3(0.45, s * 3.11, 2.6), 6, Vector3(0, s, 0))
	var msl: Array = a.msl
	var mfl: Array = a.mfl
	for k in 4:
		var tc := Vector3(0.46, s * (2.6 + (k % 2) * 0.32), 2.08 + floori(k / 2.0) * 0.33)
		var d := float(msl[k])
		A._disc(Tl, Tlp, tc, Vector3(1, 0, 0), 0.12, DARK, 8)
		if d < 0.0:
			M.dpx(Tl, Tlp, tc + Vector3(0.01, 0, 0), WHITE, Vector3(1, 0, 0))   # missile nose in the tube
		elif d < 60.0:
			L.cylf(Tl, Tlp, tc.x + d - 1.3, tc.x + d, 0.09, tc.z, L.rp(WHITE), 8, {}, 0.02, tc.y)
			if O.air:
				A._plume(Tl, Tlp, Vector3(tc.x + d - 1.3, tc.y, tc.z), Vector3(-1, 0, 0), 0.1, 1.4 + minf(d, 8.0) * 0.1)
				var n := int(clampf(d / 2.5, 0.0, 6.0))
				for i in n:   # smoke trail back to the launcher, thinning with age
					var q := d - 1.8 - i * 2.4
					if q < 0.2:
						break
					_puff(Tl, Tlp, Vector3(tc.x + q, tc.y, tc.z + i * 0.06), 0.16 + i * 0.06, Color(0.82, 0.82, 0.8, 0.42 - i * 0.06))
		var f := float(mfl[k])
		if f > 0.0 and O.air:   # back-blast and flash at the tube mouth
			_puff(Tl, Tlp, tc + Vector3(0.3, 0, 0), 0.25 * f + 0.1, C_FIRE)
			_puff(Tl, Tlp, tc + Vector3(-2.0, 0, 0), 0.5 * f + 0.2, C_SMOKE_L)


## Maglev air-lift pod at c: tilt hv (1 axis up, 0 along f), sideways tilt side about f. Rim-driven fan on maglev
## bearings, deep red drive coils, cold air only: the downwash leaves the exit duct whenever it has thrust.
static func _pod(pt: Dictionary, T: Dictionary, c: Vector3, hv: float, side: float, a: Dictionary, wreck: bool) -> void:
	var r := 0.6
	var hl := 1.5
	var Ts := A._pv(T, c, Vector3.ZERO, 0.0, 0.0, side)
	var Tp := A._pv(Ts, c, Vector3.ZERO, 0.0, PI * 0.5 * hv)
	var col := WRECK if wreck else UD
	L.cylf(pt, Tp, c.x - hl, c.x + hl, r, c.z, L.rp(col), 16, {}, -1.0, c.y)
	L.cylf(pt, Tp, c.x + hl, c.x + hl + 0.16, r * 0.94, c.z, L.rp(STEEL_D), 16, {}, -1.0, c.y)
	var fi := Vector3(c.x + hl + 0.17, c.y, c.z)
	A._disc(pt, Tp, fi, Vector3(1, 0, 0), r * 0.8, Color8(30, 34, 38), 14)
	var fp := float(a.fan) * TAU / 9.0
	for k in 9:
		var t := TAU * k / 9.0 + fp
		M.dline(pt, Tp, fi + Vector3(0.01, cos(t) * r * 0.2, sin(t) * r * 0.2), fi + Vector3(0.01, cos(t + 0.45) * r * 0.78, sin(t + 0.45) * r * 0.78), STEEL, Vector3(1, 0, 0))
	var lit := float(a.thr) > 0.05 and not wreck
	L.ring(pt, Tp, fi.x + 0.005, c.z, r * 0.8, MAG if lit else MAG_D, 16, c.y)
	A._disc(pt, Tp, fi + Vector3(0.02, 0, 0), Vector3(1, 0, 0), r * 0.18, STEEL, 8)
	for k in 3:
		var f := c.x + hl * 0.55 - k * hl * 0.5
		L.ring(pt, Tp, f, c.z, r * 1.005, MAG if lit else MAG_D, 18, c.y)
		L.ring(pt, Tp, f - 0.08, c.z, r * 1.005, MAG_D, 18, c.y)
	L.cylf(pt, Tp, c.x - hl - 0.25, c.x - hl, r * 0.96, c.z, L.rp(STEEL_D), 16, {}, r, c.y)
	var fo := Vector3(c.x - hl - 0.26, c.y, c.z)
	A._disc(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.86, Color8(44, 48, 52), 14)
	for k in 6:
		var t := TAU * k / 6.0
		M.dline(pt, Tp, fo + Vector3(-0.01, 0, 0), fo + Vector3(-0.01, cos(t) * r * 0.86, sin(t) * r * 0.86), STEEL_D, Vector3(-1, 0, 0))
	if lit:
		O._downwash(pt, Tp, fo, Vector3(-1, 0, 0), r * 0.85, 2.2 * float(a.thr), 4, float(a.ph))


static func _nose(pt: Dictionary, T: Dictionary, h: Array, wreck: bool) -> void:
	var gl: Array = L.rp(Color8(60, 64, 62) if wreck else A.GLASS)
	M.loft(pt, T, [[7.2, A._oct(1.95, 2.45, 1.75)], [8.8, A._oct(1.5, 2.1, 1.35, 0.4)], [10.2, A._oct(0.7, 1.7, 0.65, 0.45)],
		[10.9, A._oct(0.15, 1.6, 0.12)]], h, {"cap0": false})
	M.loft(pt, T, [[8.5, A._sec(0.5, 3.0, 0.22)], [9.2, A._sec(0.62, 3.0, 0.42)], [9.9, A._sec(0.5, 2.6, 0.3)], [10.45, A._sec(0.1, 2.3, 0.05)]], gl)
	M.loft(pt, T, [[6.4, A._sec(0.6, 4.25, 0.2)], [7.2, A._sec(0.72, 4.3, 0.48)], [8.3, A._sec(0.64, 4.0, 0.44)], [8.9, A._sec(0.2, 3.6, 0.1)]], gl)
	for f: float in [9.55, 7.75]:
		var z := 3.42 if f > 9.0 else 4.78
		M.dline(pt, T, Vector3(f, -0.55, z - 0.12), Vector3(f, 0.55, z - 0.12), DARK, Vector3(0, 0, 1))
	A._bxs(pt, T, 6.6, 8.6, -0.9, 0.9, 3.9, 4.2, h, Vector3(0.0, 0.3, 0.2))


## W1 swing wing on the roof glove; chaff strips near the tips fire flares and chaff (a.chaff 0..1).
static func _wings(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array, wreck: bool) -> void:
	var sweep := float(a.sweep)
	L.bx(pt, T, -2.8, 3.2, -1.4, 1.4, 4.0, 4.6, h, Vector3(0.9, 0.6, 0.2))
	var cr: Dictionary = a.get("crash", {})
	for s: float in [-1.0, 1.0]:
		A._plate(pt, T, [Vector3(3.0, s * 1.0, 4.75), Vector3(1.4, s * 2.8, 4.75), Vector3(-2.6, s * 2.8, 4.75), Vector3(-2.6, s * 1.0, 4.75)], 0.28, h)
		A._disc(pt, T, Vector3(0.2, s * 2.6, 5.02), Vector3(0, 0, 1), 0.4, STEEL_D, 12)
		var Tw := A._pv(T, Vector3(0.2, s * 2.6, 5.0), Vector3.ZERO, s * 1.35 * sweep)
		if bool(cr.get("broken", false)) and s > 0.0:
			# the right panel has snapped at mid-span and its outer half lies on the ground beside the wreck
			A._plate(pt, Tw, [Vector3(1.4, s * 2.8, 5.0), Vector3(-0.4, s * 7.6, 4.94), Vector3(-2.8, s * 7.6, 4.94), Vector3(-2.2, s * 2.8, 5.0)], 0.26, h)
			continue
		A._plate(pt, Tw, [Vector3(1.4, s * 2.8, 5.0), Vector3(-2.0, s * 12.6, 4.88), Vector3(-3.8, s * 12.6, 4.88), Vector3(-2.2, s * 2.8, 5.0)], 0.26, h)
		A._haz(pt, Tw, Vector3(1.4, s * 2.85, 5.01), Vector3(-2.2, s * 2.85, 5.01), 10, Vector3(0, 0, 1))
		var ln := Color8(40, 44, 44)
		M.dline(pt, Tw, Vector3(-1.55, s * 2.9, 5.01), Vector3(-3.25, s * 9.0, 4.92), ln, Vector3(0, 0, 1))
		M.dline(pt, Tw, Vector3(-3.25, s * 9.0, 4.92), Vector3(-3.35, s * 12.4, 4.89), ln, Vector3(0, 0, 1))
		M.dline(pt, Tw, Vector3(-3.25, s * 9.0, 4.92), Vector3(-3.6, s * 9.0, 4.92), ln, Vector3(0, 0, 1))
		M.dline(pt, Tw, Vector3(1.0, s * 3.2, 5.01), Vector3(-1.75, s * 12.4, 4.89), ln, Vector3(0, 0, 1))
		M.dpx(pt, Tw, Vector3(-2.9, s * 12.6, 4.8), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		for i in 6:
			for j in 2:
				M.dpx(pt, Tw, Vector3(-2.05 - j * 0.22 - i * 0.04, s * (9.6 + i * 0.34), 4.91), DARK, Vector3(0, 0, 1))
		var ch := float(a.chaff)
		if ch >= 0.0 and O.air:
			_chaff(pt, Tw, s, ch)


## Flares and chaff from a wing-tip strip: 4 flares arc out and down, each a white-hot point with a smoke trail,
## inside a glittering chaff cloud that blooms and drifts back.
static func _chaff(pt: Dictionary, Tw: Dictionary, s: float, ch: float) -> void:
	var o := Vector3(-2.2, s * 10.4, 5.0)
	for k in 4:
		var t := ch * 1.3 - k * 0.12
		if t <= 0.0:
			continue
		var dir := Vector3(-0.6 - 0.25 * k, s * (0.8 + 0.2 * k), 0.5)
		var p := o + dir * (t * 9.0) + Vector3(0, 0, -t * t * 6.0)
		var prev := o
		for i in 5:
			var u := t * float(i + 1) / 5.0
			var q := o + dir * (u * 9.0) + Vector3(0, 0, -u * u * 6.0)
			_puff(pt, Tw, q, 0.12 + 0.2 * (t - u), Color(0.86, 0.86, 0.84, 0.3 * (u / t)))
			prev = q
		_puff(pt, Tw, p, 0.22, Color(1.0, 0.78, 0.4, 0.9))
		_puff(pt, Tw, p, 0.11, Color(1.0, 1.0, 0.92, 0.98))
	if ch < 0.95:
		var rr := 0.6 + ch * 2.6
		for i in 14:   # chaff cloud: a ring of bright foil flecks
			var q := TAU * i / 14.0
			var p := o + Vector3(-ch * 3.0 + cos(q) * rr * 0.7, s * (ch * 1.5) + sin(q) * rr * 0.7, sin(q * 2.0) * rr * 0.3 - ch * 1.2)
			M.dpx(pt, Tw, p, Color(0.88, 0.9, 0.92, 0.9 - ch * 0.7))


## Main gear in the sponsons and the nose leg; gear 0 = up inside, 1 = down.
static func _gear(S: Array, pt: Dictionary, T: Dictionary, g: float) -> void:
	if g <= 0.02:
		return
	var up := (1.0 - g) * 0.95
	var Tg := M.sub(T, Vector3(0, 0, up))
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.4, 1.4]:
			L.rod(pt, T, Vector3(f, s * 2.15, 1.0), Vector3(f, s * 2.15, 0.45 + up), 0.07, L.rp(STEEL_D), 4)
			L.wheel(S, Tg, f, s * 2.15, 0.45, 0.36)
	L.rod(pt, T, Vector3(9.4, 0.0, 1.0), Vector3(9.4, 0.0, 0.4 + up), 0.06, L.rp(STEEL_D), 4)
	L.wheel(S, Tg, 9.4, 0.0, 0.4, 0.3)


## Rear loading ramp (C-17 style) hinged at the foot of the cabin floor (f -4.5, z 0.7). Shut, it lies along the
## upswept tail (21 deg up); fully open (ramp 1) it reaches the ground behind the landed aircraft (12.6 deg down).
static func _ramp(S: Array, pt: Dictionary, T: Dictionary, a: Dictionary, h: Array) -> void:
	var rp := float(a.ramp)
	if rp <= 0.0:
		return
	var ang := lerpf(0.367, -0.22, rp)            # + = up toward the tail
	var dir := Vector3(-cos(ang), 0.0, sin(ang))
	var hg := Vector3(-4.5, 0.0, 0.7)
	var e := hg + dir * 3.2
	var pr := M.part(S, 1)
	# the dark cabin opening it leaves (seen from behind and below)
	M.dpoly(pt, T, [Vector3(-4.6, -1.35, 0.72), Vector3(-4.6, 1.35, 0.72), Vector3(-7.4, 1.05, 2.0), Vector3(-7.4, -1.05, 2.0)], Color8(18, 20, 20), Vector3(-0.3, 0, -1))
	M.dpoly(pt, T, [Vector3(-7.45, -1.05, 2.0), Vector3(-7.45, 1.05, 2.0), Vector3(-7.45, 1.05, 3.3), Vector3(-7.45, -1.05, 3.3)], Color8(18, 20, 20), Vector3(-1, 0, 0))
	A._plate(pr, T, [hg + Vector3(0, -1.35, 0), hg + Vector3(0, 1.35, 0), e + Vector3(0, 1.1, 0), e + Vector3(0, -1.1, 0)], 0.16, h)
	var nl := Vector3(sin(ang), 0.0, cos(ang))
	for i in 6:   # anti-slip ribs on the walking face
		var q := hg + dir * (0.35 + i * 0.5) + nl * 0.01
		M.dline(pr, T, q + Vector3(0, -1.15, 0), q + Vector3(0, 1.15, 0), Color8(40, 44, 44), nl)
	var q0 := hg + dir * 3.0 + nl * 0.01
	M.dpoly(pr, T, [q0 + Vector3(0, -1.1, 0), e + nl * 0.01 + Vector3(0, -1.1, 0), e + nl * 0.01 + Vector3(0, 1.1, 0), q0 + Vector3(0, 1.1, 0)], A.HAZ_Y, nl)
	for s: float in [-1.0, 1.0]:   # hydraulic struts from the cabin wall to mid-ramp
		L.rod(pt, T, Vector3(-5.4, s * 1.3, 2.1), hg + dir * 1.9 + Vector3(0, s * 1.2, 0.05), 0.05, L.rp(STEEL_D), 4)


## The far end of the ramp in body coordinates (troops jump from here).
static func ramp_end(rp: float) -> Vector3:
	var ang := lerpf(0.367, -0.22, rp)
	return Vector3(-4.5, 0.0, 0.7) + Vector3(-cos(ang), 0.0, sin(ang)) * 3.2


## Damage stages: 1 = a grey smoke streak from the rear right pod; 2 = thick black smoke, sparks and soot;
## 3 = fire at the right wing root as well.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var dg := int(a.dmg)
	var cr: Dictionary = a.get("crash", {})
	if dg <= 0 and cr.is_empty():
		return
	if dg >= 2 or bool(cr.get("wreck", false)):
		for p: Vector3 in [Vector3(-3.6, 1.9, 2.6), Vector3(-1.0, 2.0, 1.4), Vector3(2.4, 1.98, 2.2), Vector3(-1.5, 2.2, 4.76)]:
			A._disc(pt, T, p, Vector3(0, 1, 0.4), 0.45, Color8(28, 26, 24), 8)   # soot / scorch
			M.dpx(pt, T, p, Color8(12, 12, 12), Vector3(0, 1, 0))
	if not O.air:
		return
	var ph := float(a.ph)
	var src := Vector3(-4.5, 3.32, 2.0)
	if dg >= 1:
		var col := C_SMOKE_L if dg == 1 else C_SMOKE
		var n := 5 if dg == 1 else 8
		for i in n:
			var u := (float(i) + ph) / n
			var p := src + Vector3(-u * (6.0 if dg == 1 else 9.0), 0.4 * u, 0.6 + u * (2.0 if dg == 1 else 3.6))
			_puff(pt, T, p, 0.3 + u * (1.0 if dg == 1 else 1.8), Color(col.r, col.g, col.b, col.a * (1.0 - u * 0.7)))
	if dg >= 2:
		for i in 3:
			M.dpx(pt, T, src + Vector3(-0.4 - i * 0.3 - ph * 0.4, 0.2 + i * 0.1, 0.4 + i * 0.25), Color(1.0, 0.85, 0.4, 0.95))
	if dg >= 3:
		var fs := Vector3(-0.8, 2.4, 4.9)
		_flames(pt, T, fs, 0.9, ph)
		for i in 6:
			var u := (float(i) + ph) / 6.0
			_puff(pt, T, fs + Vector3(-u * 7.0, 0.3 * u, 1.0 + u * 4.0), 0.5 + u * 2.0, Color(0.12, 0.12, 0.11, 0.6 * (1.0 - u * 0.6)))


## Licking flames at p: three tongues that flicker with ph.
static func _flames(pt: Dictionary, T: Dictionary, p: Vector3, sz: float, ph: float) -> void:
	for k in 3:
		var w := sz * (0.55 + 0.25 * sin(ph * TAU + k * 2.1))
		var c := p + Vector3(-0.3 * k, 0.25 * (k - 1), 0.0)
		M.dpoly(pt, T, [c + Vector3(0.3 * w, -0.35 * w, 0), c + Vector3(-0.2 * w, 0.05 * (k - 1), 1.6 * w), c + Vector3(-0.3 * w, 0.35 * w, 0)], C_FIRE_D)
		M.dpoly(pt, T, [c + Vector3(0.18 * w, -0.2 * w, 0), c + Vector3(-0.15 * w, 0.0, 1.0 * w), c + Vector3(-0.2 * w, 0.2 * w, 0)], C_FIRE)
		M.dpoly(pt, T, [c + Vector3(0.08 * w, -0.1 * w, 0), c + Vector3(-0.05 * w, 0.0, 0.5 * w), c + Vector3(-0.1 * w, 0.1 * w, 0)], C_CORE)


## A round puff (smoke, flash, fireball layer) facing the camera at p.
static func _puff(pt: Dictionary, T: Dictionary, p: Vector3, r: float, col: Color) -> void:
	var w := M.wm(T, p)
	var Tw := M.pose(T.o, 0.0)
	var vw := M.VIEW.normalized()
	var u := vw.cross(Vector3(0, 0, 1)).normalized()
	var v := vw.cross(u).normalized()
	var pts: Array = []
	for i in 10:
		var t := TAU * i / 10.0
		pts.append(w + (u * cos(t) + v * sin(t)) * r)
	M.dpoly(pt, Tw, pts, col)


## World effects: an explosion fireball growing and darkening with t, a smoke column, or a dust burst on the ground.
static func _fx(pt: Dictionary, T: Dictionary, e: Dictionary) -> void:
	if not O.air:
		return
	var p: Vector3 = e.p
	var r := float(e.get("r", 2.0))
	var t := float(e.get("t", 0.0))
	match String(e.k):
		"fireball":
			fireball(pt, T, p, r, t)
		"smoke":
			for i in 6:
				var u := (float(i) + t) / 6.0
				_puff(pt, T, p + Vector3(-u * 2.0, u * 0.8, u * r * 2.4), r * (0.35 + 0.6 * u), Color(0.16, 0.16, 0.15, 0.62 * (1.0 - u * 0.65)))
		"dust":
			for i in 12:
				var q := TAU * i / 12.0
				var rr := r * (0.4 + t)
				_puff(pt, T, p + Vector3(cos(q) * rr, sin(q) * rr, 0.3 + t * 0.6), r * 0.25 * (1.2 - t * 0.5), Color(C_DUST.r, C_DUST.g, C_DUST.b, C_DUST.a * (1.0 - t * 0.8)))


## Fireball of radius r at time t (0 flash .. 1 smoke): white-hot core, orange and red shells, debris flecks, then a
## rising dark cloud.
static func fireball(pt: Dictionary, T: Dictionary, p: Vector3, r: float, t: float) -> void:
	var g := r * (0.35 + 0.75 * sqrt(clampf(t, 0.0, 1.0)))
	var up := Vector3(0, 0, t * r * 0.9)
	if t > 0.25:   # smoke cap rising out of it
		for i in 5:
			var q := TAU * i / 5.0 + t
			_puff(pt, T, p + up * 1.4 + Vector3(cos(q) * g * 0.5, sin(q) * g * 0.5, g * 0.5), g * 0.7, Color(0.18, 0.17, 0.16, 0.7 * clampf((t - 0.25) * 2.0, 0.0, 1.0)))
	var heat := 1.0 - clampf((t - 0.35) / 0.65, 0.0, 1.0)
	if heat > 0.0:
		for i in 6:
			var q := TAU * i / 6.0 + 0.5
			_puff(pt, T, p + up + Vector3(cos(q) * g * 0.45, sin(q) * g * 0.45, sin(q * 3.0) * g * 0.2), g * 0.55, Color(C_FIRE_D.r, C_FIRE_D.g, C_FIRE_D.b, 0.85 * heat))
		_puff(pt, T, p + up, g * 0.7, Color(C_FIRE.r, C_FIRE.g, C_FIRE.b, 0.92 * heat))
		if t < 0.5:
			_puff(pt, T, p + up, g * 0.42 * (1.0 - t), C_CORE)
	if t < 0.8:   # debris flecks thrown out
		for i in 10:
			var q := TAU * i / 10.0 + 0.3 * i
			var d := r * (0.4 + t * 2.2) * (0.7 + 0.3 * sin(i * 1.7))
			M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, p + Vector3(cos(q) * d, sin(q) * d, r * (0.3 + 1.6 * t - 1.8 * t * t) * (1.0 + 0.4 * cos(i * 2.3)))), Color8(30, 28, 24))


# ------------------------------------------------------------------ sequences
## Every sheet in order: {sheet: [[frame name, pose], ...]}. A sheet holds one or more sequences (SEQ).
static func sheets() -> Dictionary:
	var out := {}
	# hover: idle loop, side-slide, banks
	var fr: Array = []
	for i in 6:
		var u := i / 6.0
		var a := hover()
		a.alt = ALT + 0.12 * sin(TAU * u)
		a.pitch = 0.012 * sin(TAU * u + 1.0)
		a.roll = 0.008 * sin(TAU * u * 2.0 + 0.5)
		a.pods = [1.0 - 0.04 * sin(TAU * u), 1.0 - 0.04 * sin(TAU * u + 1.6), 1.0 - 0.04 * sin(TAU * u + 3.1), 1.0 - 0.04 * sin(TAU * u + 4.7)]
		a.ph = u
		a.fan = u * 2.0
		fr.append(["idle_%d" % i, a])
	for sd: String in ["l", "r"]:
		var sg := 1.0 if sd == "l" else -1.0
		for i in 2:
			var a := hover()
			a.side = sg * 0.38
			a.roll = sg * 0.07   # + roll lifts the right side: lean into the slide
			a.ph = i * 0.5
			a.fan = i * 0.5
			fr.append(["slide_%s_%d" % [sd, i], a])
	for sd: String in ["l", "r"]:
		var a := cruise(0.0)
		a.roll = 0.2 if sd == "l" else -0.2   # + roll = left wing down
		fr.append(["bank_" + sd, a])
	out["hover"] = fr
	# cruise: wing-borne flight, hover-to-cruise pod swivel, dash sweep
	fr = []
	for i in 4:
		var a := cruise(i / 4.0)
		a.alt = ALT + 0.05 * sin(TAU * i / 4.0)
		fr.append(["move_%d" % i, a])
	for i in 6:
		var x := (i + 1) / 6.0
		var a := hover()
		var fx := _sm(clampf(x * 1.25, 0.0, 1.0))
		var rx := _sm(clampf(x * 1.25 - 0.25, 0.0, 1.0))
		a.pods = [1.0 - fx, 1.0 - fx, 1.0 - rx, 1.0 - rx]   # front pair leads, rear pair follows: each pod on its own
		a.pitch = -0.05 * sin(PI * x)
		a.ph = x
		a.fan = x
		fr.append(["tocruise_%d" % i, a])
	for i in 5:
		var a := cruise(i / 5.0)
		a.sweep = 0.5 * _sm((i + 1) / 5.0)
		fr.append(["dash_%d" % i, a])
	out["cruise"] = fr
	# tube: on the slide-out deck, spool up, lift off with the gear coming up, climb out wings stowed, swing them out
	fr = []
	var dk := hover()
	dk.alt = 0.0
	dk.sweep = 1.0
	dk.gear = 1.0
	dk.thr = 0.0
	fr.append(["deck", dk])
	for i in 2:
		var a := dk.duplicate(true)
		a.thr = 0.35 + 0.35 * i
		a.ph = i * 0.5
		a.fan = i * 0.5
		fr.append(["spool_%d" % i, a])
	for i in 3:
		var a := hover()
		a.sweep = 1.0
		a.alt = [0.6, 1.5, 2.5][i]
		a.gear = [0.8, 0.45, 0.1][i]
		a.ph = i / 3.0
		a.fan = i / 3.0
		fr.append(["lift_%d" % i, a])
	var cl := hover()
	cl.sweep = 1.0
	fr.append(["climb", cl])
	for i in 6:
		var a := hover()
		a.sweep = 1.0 - _sm((i + 1) / 6.0)
		a.ph = i / 6.0
		a.fan = i / 6.0
		fr.append(["unfold_%d" % i, a])
	out["tube"] = fr
	# salvo: launchers out and up, four pairs away one after another, fold away
	fr = []
	var lt := [0.2, 0.4, 0.75, 1.0, 1.0, 1.0, 1.0, 1.0, 0.6, 0.25]
	var shot := [3, 4, 5, 6]
	for i in 10:
		var a := hover()
		a.launch = lt[i]
		a.ph = fposmod(i / 6.0, 1.0)
		a.fan = i / 6.0
		var msl := [-1.0, -1.0, -1.0, -1.0]
		var mfl := [0.0, 0.0, 0.0, 0.0]
		for k in 4:
			var age: int = i - int(shot[k])
			if age < 0:
				continue
			msl[k] = [0.6, 8.0, 16.0][age] if age < 3 else 99.0
			if age == 0:
				mfl[k] = 1.0
				a.pitch = 0.012
		a.msl = msl
		a.mfl = mfl
		fr.append(["salvo_%d" % i, a])
	out["salvo"] = fr
	# guns: chin minigun burst, flares and chaff
	fr = []
	for i in 4:
		var a := hover()
		a.gun = [1.0, 0.6, 1.0, 0.0][i]
		a.gun_ph = i / 4.0
		a.gun_smoke = 0.25 * (i + 1)
		a.pitch = -0.004 if i < 3 else 0.0
		a.ph = i / 4.0
		a.fan = i / 4.0
		fr.append(["gun_%d" % i, a])
	for i in 4:
		var a := hover()
		a.chaff = i * 0.3
		a.ph = i / 4.0
		a.fan = i / 4.0
		fr.append(["chaff_%d" % i, a])
	out["guns"] = fr
	# land: descend with the gear coming down, touch down, ramp down, troops run off
	fr = []
	for i in 4:
		var a := hover()
		a.alt = [2.6, 1.8, 1.1, 0.5][i]
		a.gear = [0.3, 0.65, 0.9, 1.0][i]
		a.pitch = 0.02
		a.ph = i / 4.0
		a.fan = i / 4.0
		fr.append(["descend_%d" % i, a])
	var td := hover()
	td.alt = 0.0
	td.gear = 1.0
	td.thr = 0.45
	fr.append(["touch", td])
	for i in 4:
		var a := td.duplicate(true)
		a.ramp = (i + 1) / 4.0
		a.thr = 0.3
		a.ph = i / 4.0
		fr.append(["ramp_%d" % i, a])
	for i in 6:
		var a := td.duplicate(true)
		a.ramp = 1.0
		a.thr = 0.3
		a.ph = i / 6.0
		a.troops = _unload(i)
		fr.append(["unload_%d" % i, a])
	out["land"] = fr
	# drop: low hover about 1 m up, ramp level, troops jump off (it never touches down)
	fr = []
	for i in 6:
		var a := hover()
		a.alt = 1.0
		a.ramp = 0.55
		a.ph = i / 6.0
		a.fan = i / 6.0
		a.troops = _jump(i, 1.0, ramp_end(0.55))
		fr.append(["drop_%d" % i, a])
	out["drop"] = fr
	# damage stages and the crash
	fr = []
	for dgi in 3:
		for i in 2:
			var a := hover()
			a.dmg = dgi + 1
			a.ph = i * 0.5
			a.fan = i * 0.5
			fr.append(["dmg%d_%d" % [dgi + 1, i], a])
	var pod := Vector3(-4.5, 3.32, 2.0)
	var cr: Array = [
		{"alt": ALT, "roll": 0.0, "pitch": 0.0, "yaw": 0.0, "fx": [{"k": "fireball", "p": pod, "r": 1.8, "t": 0.1}]},
		{"alt": 2.9, "roll": 0.15, "pitch": -0.04, "yaw": 0.1, "bp": true, "fx": [{"k": "fireball", "p": pod, "r": 2.0, "t": 0.45}]},
		{"alt": 2.0, "roll": 0.3, "pitch": -0.1, "yaw": 0.3, "bp": true, "thr": 0.5},
		{"alt": 1.0, "roll": 0.42, "pitch": -0.16, "yaw": 0.55, "bp": true, "thr": 0.3},
		{"alt": -0.2, "roll": 0.22, "pitch": -0.06, "yaw": 0.7, "bp": true, "thr": 0.0, "fx": [{"k": "fireball", "p": Vector3(0, 0, 0.6), "r": 5.0, "t": 0.06, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 9.0, "t": 0.1, "ground": true}]},
		{"alt": -0.35, "roll": 0.16, "pitch": -0.04, "yaw": 0.75, "bp": true, "thr": 0.0, "fx": [{"k": "fireball", "p": Vector3(0, 0, 0.6), "r": 6.0, "t": 0.35, "ground": true}, {"k": "dust", "p": Vector3(0, 0, 0), "r": 9.0, "t": 0.5, "ground": true}]},
		{"alt": -0.35, "roll": 0.16, "pitch": -0.04, "yaw": 0.75, "bp": true, "thr": 0.0, "wreck": true, "fx": [{"k": "fireball", "p": Vector3(0, 0, 0.6), "r": 6.0, "t": 0.7, "ground": true}]},
		{"alt": -0.35, "roll": 0.16, "pitch": -0.04, "yaw": 0.75, "bp": true, "thr": 0.0, "wreck": true, "fx": [{"k": "smoke", "p": Vector3(-0.5, 1.0, 4.0), "r": 2.4, "t": 0.5}]},
	]
	for i in 8:
		var c: Dictionary = cr[i]
		var a := hover()
		a.dmg = 3 if i < 4 else 0
		for key: String in ["alt", "roll", "pitch", "yaw", "thr", "fx"]:
			if c.has(key):
				a[key] = c[key]
		a.broken_pod = bool(c.get("bp", false))
		a.ph = i / 8.0
		a.fan = i / 8.0
		if bool(c.get("wreck", false)):
			a.crash = {"wreck": true, "broken": true}
			a.thr = 0.0
		fr.append(["crash_%d" % i, a])
	out["damage"] = fr
	return out


## Sequences for the manifest and the previews: name -> [sheet, first frame, count, fps, loop, note].
static func seqs() -> Array:
	return [
		["idle", "hover", "idle_0", 6, 8, true, "hover idle: bob, pod trim, air"],
		["slide_l", "hover", "slide_l_0", 2, 8, true, "side-slide to the left (5A): pods tilt, air pushed right"],
		["slide_r", "hover", "slide_r_0", 2, 8, true, "side-slide to the right"],
		["bank_l", "hover", "bank_l", 1, 1, true, "banked turn left (cruise)"],
		["bank_r", "hover", "bank_r", 1, 1, true, "banked turn right (cruise)"],
		["move", "cruise", "move_0", 4, 8, true, "wing-borne cruise, wings out, pods along f pushing air back"],
		["to_cruise", "cruise", "tocruise_0", 6, 8, false, "hover to cruise: front pods swivel first, rear pods follow; play reversed for cruise to hover"],
		["dash", "cruise", "dash_0", 5, 8, false, "half sweep for the high-speed dash; reversed to swing back out"],
		["launch", "tube", "deck", 13, 8, false, "on the slide-out deck wings stowed, spool, lift off (gear up), climb, swing wings out; recovery = reversed"],
		["salvo", "salvo", "salvo_0", 10, 10, false, "launchers out and up 34 deg, 4 pairs fired, fold away"],
		["gun", "guns", "gun_0", 4, 12, false, "chin minigun burst (loop frames 0-2 while firing)"],
		["chaff", "guns", "chaff_0", 4, 8, false, "flares and chaff from both wing-tip strips"],
		["land", "land", "descend_0", 9, 8, false, "descend, gear down, touch down, ramp down; take-off = reversed"],
		["unload", "land", "unload_0", 6, 8, true, "landed, ramp down, troops run off (loop while unloading)"],
		["drop", "drop", "drop_0", 6, 8, true, "low hover 1 m, ramp level, troops jump off (default troop drop)"],
		["dmg1", "damage", "dmg1_0", 2, 6, true, "light damage: grey smoke"],
		["dmg2", "damage", "dmg2_0", 2, 6, true, "heavy damage: black smoke, sparks, soot"],
		["dmg3", "damage", "dmg3_0", 2, 6, true, "critical: wing-root fire"],
		["crash", "damage", "crash_0", 8, 8, false, "pod blows, rolls in, impact fireball, burnt wreck"],
	]


static func cruise(u: float) -> Dictionary:
	var a := hover()
	a.pods = [0.0, 0.0, 0.0, 0.0]
	a.pitch = 0.02
	a.thr = 0.8
	a.ph = u
	a.fan = u * 2.0
	return a


static func _sm(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## Troops running off the landed ramp: 4 at a time, evenly spaced along the path, so the 6 frames loop.
static func _unload(i: int) -> Array:
	var tr: Array = []
	var e := ramp_end(1.0)
	for k in 4:
		var u := fposmod(i / 6.0 + k / 4.0, 1.0)
		var y := 0.55 if k % 2 == 0 else -0.55
		var p: Vector3
		var yaw := PI
		if u < 0.45:
			p = Vector3(-4.5, y, 0.72).lerp(e + Vector3(0, y, 0.02), u / 0.45)
		else:
			var v := (u - 0.45) / 0.55
			p = (e + Vector3(0, y, 0.0)).lerp(Vector3(-12.5, y * 7.0, 0.0), v)
			yaw = PI - signf(y) * 0.45
		tr.append({"p": p, "yaw": yaw, "fr": "run_%d" % ((i + k * 2) % 6)})
	return tr


## Troops jumping off the level ramp of a craft hovering alt m up: run to the end, jump, land in a crouch, run off.
static func _jump(i: int, alt: float, e: Vector3) -> Array:
	var tr: Array = []
	for k in 3:
		var u := fposmod(i / 6.0 + k / 3.0, 1.0)
		var y: float = [0.5, -0.5, 0.0][k]
		var p: Vector3
		var fr := "run_%d" % ((i + k * 2) % 6)
		var yaw := PI
		if u < 0.3:
			p = Vector3(-4.5, y, 0.75).lerp(e + Vector3(0, y, 0.05), u / 0.3)
		elif u < 0.55:
			var v := (u - 0.3) / 0.25
			p = (e + Vector3(0, y, 0.05)).lerp(e + Vector3(-1.4, y, -alt - e.z), v) + Vector3(0, 0, sin(PI * v) * 0.5)
			fr = "run_1"
		elif u < 0.7:
			p = e + Vector3(-1.4, y, -alt - e.z)
			fr = "crouch"
		else:
			var v := (u - 0.7) / 0.3
			p = (e + Vector3(-1.4, y, -alt - e.z)).lerp(Vector3(-11.0, y * 8.0 + (2.0 if k == 2 else 0.0), -alt), v)
			yaw = PI - (0.5 if y >= 0.0 else -0.5)
		tr.append({"p": p, "yaw": yaw, "fr": fr})
	return tr
