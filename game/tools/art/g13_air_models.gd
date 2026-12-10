extends RefCounted
## G13 slice 5 "Underground air wing" (docs/g13/AIR_WING_DESIGNS.md): the five UNDERSTRIKE aircraft as metre-scale
## models on the project kit (tools/art/g12_lib.gd: 4 m per tile, 9.8 px per metre of height, light from the upper
## left). Local f = forward (nose), r = right, z = up; z = 0 is the deck. Each builder takes `fly`:
##   fly = true  : wings out, lift system working (hover), plumes on, gear up
##   fly = false : stowed for the bay and the tube: wings folded, lift system shut, gear down
## Design proposals for the owner's review (AIR-03..07 contact sheet): nothing here is wired into the game.
## Family marks shared by all five: yellow/black hazard marks on every fold hinge and launch lug, team colour on the
## wings, dark bunker grey-green paint.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const UH := Color8(92, 100, 94)        # UNDERSTRIKE hull: bunker grey-green
const UD := Color8(64, 70, 68)
const UP := Color8(146, 150, 138)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const GLASS := Color8(70, 120, 140)
const AMBER := Color8(246, 178, 60)
const RED := Color8(196, 52, 48)
const WHITE := Color8(226, 226, 216)
const OLIVE := Color8(96, 98, 64)
const LENS := Color8(120, 214, 176)
const HAZ_Y := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)
const TEAMG := Color8(152, 152, 152)
const PLUME := Color(1.0, 0.72, 0.3, 0.62)
const HOT := Color8(255, 226, 120)
const COLD := Color(0.84, 0.88, 0.9, 0.42)     # lift-fan / cold-gas air: pale, see-through
const COLD_CORE := Color(0.95, 0.97, 1.0, 0.5)
const ALT := 3.4

## id -> [designation, name, role]
const LIST := [
	["ua01", "UA-01", "WYVERN", "STRIKE VTOL FIGHTER"],
	["ua02", "UA-02", "GRYPHON", "ASSAULT TRANSPORT"],
	["ua03", "UA-03", "BASILISK", "AIR-DEFENCE INTERCEPTOR"],
	["ua04", "UA-04", "SERAPH", "HEAVY MEDEVAC"],
	["ua05", "UA-05", "FURIES", "DRONE SWARM (3X SIZE)"]]


static func build(id: String, S: Array, T: Dictionary, fly: bool) -> void:
	var Ta := M.sub(T, Vector3(0, 0, ALT)) if fly else T
	match id:
		"ua01": wyvern(S, Ta, fly)
		"ua02": gryphon(S, Ta, fly)
		"ua03": basilisk(S, Ta, fly)
		"ua04": seraph(S, Ta, fly)
		"ua05": furies(S, T, fly)


# ------------------------------------------------------------------ helpers
## Pose turned about a pivot given in the parent's own coordinates (children keep using parent coordinates).
static func _pv(T: Dictionary, pivot: Vector3, d := Vector3.ZERO, yaw := 0.0, pitch := 0.0, roll := 0.0) -> Dictionary:
	if d == Vector3.ZERO and yaw == 0.0 and pitch == 0.0 and roll == 0.0:
		return T
	var R := {"yaw": yaw, "pitch": pitch, "roll": roll, "pos": Vector3.ZERO}
	return M.sub(T, pivot + d - M._rot(R, pivot), yaw, pitch, roll)


## Faceted (stealth) section: flat top, chine line, flat belly.
static func _sec(rw: float, zc: float, rh: float, tw := 0.55, bw := 0.7) -> PackedVector2Array:
	return PackedVector2Array([Vector2(rw * tw, zc + rh), Vector2(rw, zc + rh * 0.1), Vector2(rw * bw, zc - rh),
		Vector2(-rw * bw, zc - rh), Vector2(-rw, zc + rh * 0.1), Vector2(-rw * tw, zc + rh)])


## Chamfered box section for the big cabins.
static func _oct(rw: float, zc: float, rh: float, c := 0.3) -> PackedVector2Array:
	return PackedVector2Array([Vector2(rw * (1 - c), zc + rh), Vector2(rw, zc + rh * (1 - c)), Vector2(rw, zc - rh * (1 - c)),
		Vector2(rw * (1 - c), zc - rh), Vector2(-rw * (1 - c), zc - rh), Vector2(-rw, zc - rh * (1 - c)),
		Vector2(-rw, zc + rh * (1 - c)), Vector2(-rw * (1 - c), zc + rh)])


## Box between two side offsets given in either order (mirrored parts).
static func _bxs(pt: Dictionary, T: Dictionary, f0: float, f1: float, ra: float, rb: float, z0: float, z1: float, rp: Array,
		ti := Vector3.ZERO) -> void:
	L.bx(pt, T, f0, f1, minf(ra, rb), maxf(ra, rb), z0, z1, rp, ti)


static func _plate(pt: Dictionary, T: Dictionary, pts: Array, th: float, rp: Array, opt := {}) -> void:
	M.prism(pt, T, pts, Vector3(0, 0, -th), rp, opt)


## Exhaust: hot jet (orange sheath, yellow core) or cold air (pale, see-through), from m along dir.
static func _plume(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float, cold := false) -> void:
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	for q: Vector3 in [sd, uz]:
		M.dpoly(pt, T, [m + q * r, m + d * ln, m - q * r], COLD if cold else PLUME)
		M.dpoly(pt, T, [m + q * r * 0.45, m + d * ln * 0.55, m - q * r * 0.45], COLD_CORE if cold else HOT)


## Yellow / black hazard dashes along a hinge line.
static func _haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		M.dline(pt, T, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), HAZ_Y if i % 2 == 0 else HAZ_K, nl)


## Team patch (flat quad on a top surface).
static func _team(pt: Dictionary, T: Dictionary, pts: Array) -> void:
	M.dpoly(pt, T, pts, TEAMG, Vector3(0, 0, 1), true)


## Disc decal (intake mouth, tube bore) facing along axis ax at c.
static func _disc(pt: Dictionary, T: Dictionary, c: Vector3, ax: Vector3, r: float, col: Color, n := 12) -> void:
	var a := ax.normalized()
	var u := a.cross(Vector3(0, 0, 1))
	if u.length() < 0.1:
		u = a.cross(Vector3(1, 0, 0))
	u = u.normalized()
	var v := a.cross(u).normalized()
	var pts: Array = []
	for i in n:
		var t := TAU * i / n
		pts.append(c + (u * cos(t) + v * sin(t)) * r)
	M.dpoly(pt, T, pts, col, a)


## Gear leg + tyre under the hull.
static func _gear(S: Array, pt: Dictionary, T: Dictionary, f: float, r: float, z_top: float, wr: float, ww := 0.3) -> void:
	L.rod(pt, T, Vector3(f, r, z_top), Vector3(f, r, wr), 0.06, L.rp(STEEL_D), 4)
	L.wheel(S, T, f, r, wr, ww)


## Swivelling jet pod (Gryphon corner pods): along f in cruise, turned nose-up (exhaust down) to hover.
static func _pod(pt: Dictionary, T: Dictionary, c: Vector3, r: float, hl: float, hover: bool) -> void:
	var Tp := _pv(T, c, Vector3.ZERO, 0.0, PI * 0.5 if hover else 0.0)
	L.cylf(pt, Tp, c.x - hl, c.x + hl, r, c.z, L.rp(UD), 12, {}, -1.0, c.y)
	L.cylf(pt, Tp, c.x + hl, c.x + hl + 0.14, r * 0.9, c.z, L.rp(STEEL_D), 12, {}, -1.0, c.y)   # armoured intake lip
	_disc(pt, Tp, Vector3(c.x + hl + 0.15, c.y, c.z), Vector3(1, 0, 0), r * 0.72, DARK)
	L.cylf(pt, Tp, c.x - hl - 0.4, c.x - hl, r * 0.62, c.z, L.rp(DARK), 12, {}, r * 0.82, c.y)   # nozzle
	for k in 3:   # armour plate bands
		L.ring(pt, Tp, c.x - hl * 0.6 + k * hl * 0.55, c.z, r, Color8(52, 56, 56), 16, c.y)
	if hover:
		_plume(pt, Tp, Vector3(c.x - hl - 0.4, c.y, c.z), Vector3(-1, 0, 0), r * 0.62, 2.8)


# ------------------------------------------------------------------ UA-01 Wyvern
## UA-01 Wyvern: crewed strike VTOL fighter, about 16 m long, 11 m span, 6 m folded (F-35B: 15.6 m, 10.7 m).
## Four-point lift after the F-35B LiftSystem and the EWR VJ 101C: a lift fan behind a spine door that hinges open at
## its rear edge, a three-bearing swivel nozzle at the tail, and a swivelling jet nacelle on each wingtip. Faceted
## stealth body, single-seat bubble canopy, twin canted fins, internal missile bay, nose cannon.
## Fold B: each outer wing swings back on a pivot at its root leading edge; the tip nacelles turn the other way so
## they stay pointing forward (they swivel anyway), and lie beside the rear fuselage.
static func wyvern(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-7.6, _sec(0.5, 1.5, 0.42)], [-6.0, _sec(0.85, 1.5, 0.55)], [-3.0, _sec(1.25, 1.5, 0.72)],
		[1.0, _sec(1.3, 1.5, 0.78)], [4.0, _sec(0.85, 1.45, 0.68)], [6.5, _sec(0.42, 1.38, 0.38)], [8.0, _sec(0.04, 1.32, 0.04)]], h)
	M.loft(pt, T, [[2.9, V._ell(0.08, 2.05, 0.06, 6)], [3.7, V._ell(0.4, 2.12, 0.3, 6)], [5.0, V._ell(0.36, 2.06, 0.27, 6)],
		[5.9, V._ell(0.05, 1.96, 0.04, 6)]], L.rp(GLASS))                                                  # bubble canopy
	M.dline(pt, T, Vector3(4.3, -0.38, 2.2), Vector3(4.3, 0.38, 2.2), DARK, Vector3(0, 0, 1))             # canopy bow
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(2.0, s * 1.06, 1.3), Vector3(3.3, s * 0.95, 1.36), Vector3(3.3, s * 0.95, 1.72), Vector3(2.0, s * 1.06, 1.68)],
			DARK, Vector3(0, s, 0))                                                                          # intakes
		# fixed glove (strake) the folding panel hinges on
		_plate(pt, T, [Vector3(2.2, s * 1.1, 1.52), Vector3(0.0, s * 1.95, 1.52), Vector3(-3.4, s * 1.95, 1.52), Vector3(-4.3, s * 1.1, 1.52)], 0.16, h)
		_haz(pt, T, Vector3(0.0, s * 1.96, 1.53), Vector3(-3.4, s * 1.96, 1.53), 8, Vector3(0, 0, 1))
		# folding outer wing (fold B: swings back about its root leading edge)
		var fold := 0.0 if fly else s * 0.77
		var Tw := _pv(T, Vector3(0.0, s * 1.95, 1.5), Vector3.ZERO, fold)
		_plate(pt, Tw, [Vector3(0.0, s * 1.95, 1.5), Vector3(-2.4, s * 5.0, 1.5), Vector3(-3.9, s * 5.0, 1.5), Vector3(-3.4, s * 1.95, 1.5)], 0.14, h)
		_team(pt, Tw, [Vector3(-1.9, s * 3.9, 1.51), Vector3(-2.3, s * 4.6, 1.51), Vector3(-3.6, s * 4.6, 1.51), Vector3(-3.3, s * 3.9, 1.51)])
		# wingtip swivel nacelle (two jets), kept pointing forward when the wing is folded
		var c := Vector3(-3.15, s * 5.32, 1.42)
		var Tn := _pv(Tw, c, Vector3.ZERO, -fold, PI * 0.5 if fly else 0.0)
		L.cylf(pt, Tn, c.x - 1.4, c.x + 1.3, 0.4, c.z, hd, 12, {}, -1.0, c.y)
		L.cylf(pt, Tn, c.x + 1.3, c.x + 1.6, 0.3, c.z, L.rp(STEEL_D), 12, {}, 0.36, c.y)
		_disc(pt, Tn, Vector3(c.x + 1.61, c.y, c.z), Vector3(1, 0, 0), 0.26, DARK)
		L.cylf(pt, Tn, c.x - 1.75, c.x - 1.4, 0.26, c.z, L.rp(DARK), 12, {}, 0.34, c.y)
		_haz(pt, Tn, Vector3(c.x - 0.2, c.y, c.z + 0.41), Vector3(c.x + 0.4, c.y, c.z + 0.41), 4, Vector3(0, 0, 1))
		M.dpx(pt, Tn, Vector3(c.x + 1.0, c.y + s * 0.4, c.z), RED if s < 0.0 else LENS, Vector3(0, s, 0))  # nav light
		if fly:
			_plume(pt, Tn, Vector3(c.x - 1.75, c.y, c.z), Vector3(-1, 0, 0), 0.26, 3.0)
		# tailplanes and canted fins
		_plate(pt, T, [Vector3(-6.0, s * 0.8, 1.5), Vector3(-7.0, s * 2.6, 1.5), Vector3(-7.7, s * 2.6, 1.5), Vector3(-7.6, s * 0.6, 1.5)], 0.1, h)
		M.prism(pt, T, [Vector3(-5.1, s * 0.62, 1.82), Vector3(-7.3, s * 0.62, 1.82), Vector3(-7.9, s * 1.55, 3.3), Vector3(-6.8, s * 1.55, 3.3)],
			Vector3(0, s * 0.08, 0), h)
	# spine lift-fan door: closed flush when stowed, hinged up at its rear edge to hover
	var top := 2.29
	if fly:
		M.dpoly(pt, T, [Vector3(0.7, -0.55, top), Vector3(2.5, -0.55, top), Vector3(2.5, 0.55, top), Vector3(0.7, 0.55, top)], DARK, Vector3(0, 0, 1))
		for i in 5:   # fan inlet guide vanes
			var f := 0.9 + i * 0.36
			M.dline(pt, T, Vector3(f, -0.48, top + 0.01), Vector3(f, 0.48, top + 0.01), STEEL_D, Vector3(0, 0, 1))
		var Td := _pv(T, Vector3(0.6, 0, top), Vector3.ZERO, 0.0, 1.05)
		_plate(pt, Td, [Vector3(0.6, -0.58, top + 0.06), Vector3(2.6, -0.58, top + 0.06), Vector3(2.6, 0.58, top + 0.06), Vector3(0.6, 0.58, top + 0.06)], 0.06, hd)
		_haz(pt, Td, Vector3(2.55, -0.55, top + 0.07), Vector3(2.55, 0.55, top + 0.07), 6, Vector3(0, 0, 1))
		_plume(pt, T, Vector3(1.6, 0.0, 0.74), Vector3(0, 0, -1), 0.62, 2.6, true)                     # lift fan: cold air
		L.cylz(pt, T, -7.75, 0.0, 0.6, 1.32, 0.34, L.rp(DARK), 10)                                       # tail nozzle turned down
		_plume(pt, T, Vector3(-7.75, 0.0, 0.6), Vector3(0, 0, -1), 0.3, 2.8)
	else:
		M.dline(pt, T, Vector3(0.6, -0.57, top + 0.01), Vector3(2.6, -0.57, top + 0.01), DARK, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(0.6, 0.57, top + 0.01), Vector3(2.6, 0.57, top + 0.01), DARK, Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(2.6, -0.57, top + 0.01), Vector3(2.6, 0.57, top + 0.01), DARK, Vector3(0, 0, 1))
		L.cylf(pt, T, -8.3, -7.6, 0.34, 1.5, L.rp(DARK), 10, {}, 0.4)                                      # tail nozzle aft
	_team(pt, T, [Vector3(-2.0, -0.35, 2.235), Vector3(-0.6, -0.35, 2.27), Vector3(-0.6, 0.35, 2.27), Vector3(-2.0, 0.35, 2.235)])
	L.rod(pt, T, Vector3(5.2, 0.5, 1.5), Vector3(6.9, 0.46, 1.44), 0.05, L.rp(DARK), 4)                    # nose cannon
	M.dline(pt, T, Vector3(-2.6, 0.9, 0.73), Vector3(1.6, 0.9, 0.73), DARK, Vector3(0, 0.3, -1))            # missile bay doors
	if not fly:
		_gear(S, pt, T, 5.0, 0.0, 1.0, 0.3, 0.22)
		for s: float in [-1.0, 1.0]:
			_gear(S, pt, T, -2.2, s * 1.05, 0.9, 0.36)


# ------------------------------------------------------------------ UA-02 Gryphon
## UA-02 Gryphon: assault transport, about 20 m long, 16 m span, 9 m folded. Carries 16 troops, or 8 troops and one
## light vehicle, through a rear ramp. Four armoured corner thrust pods on stub spindles swivel from cruise to lift
## (after the Bell X-22 and the Dornier Do 31's pods). High wing, outer panels fold up at mid-wing (fold A), T-tail.
## Defences (owner 2026-12-08), after the C-17 and VC-25: two laser-jammer turrets (top and belly) and flare / chaff
## dispensers fired by missile warning; a 4-tube missile launcher slides out of a flush bay on each side (out in
## flight here, shut when stowed); a chin minigun turret; two door gunners.
static func gryphon(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-10.0, _oct(0.45, 3.8, 0.4)], [-7.5, _oct(1.55, 3.1, 1.25)], [-4.5, _oct(2.0, 2.5, 1.85)],
		[7.5, _oct(1.9, 2.45, 1.75)], [9.2, _oct(1.2, 2.35, 1.1, 0.4)], [10.0, _oct(0.25, 2.3, 0.25)]], h)
	L.glass(pt, T, Vector3(9.25, -0.7, 3.28), Vector3(9.25, 0.7, 3.28), Vector3(9.8, 0.4, 2.7), Vector3(9.8, -0.4, 2.7), Vector3(1, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.glass(pt, T, Vector3(8.1, s * 1.95, 3.1), Vector3(9.0, s * 1.45, 3.1), Vector3(9.0, s * 1.45, 2.6), Vector3(8.1, s * 1.95, 2.6), Vector3(0, s, 0))
		# door gunner: open side door with a gun out of it
		M.dpoly(pt, T, [Vector3(4.6, s * 2.01, 1.1), Vector3(5.9, s * 2.0, 1.1), Vector3(5.9, s * 2.0, 3.0), Vector3(4.6, s * 2.01, 3.0)], DARK, Vector3(0, s, 0))
		L.rod(pt, T, Vector3(5.25, s * 1.9, 2.15), Vector3(6.2, s * 2.7, 2.05), 0.05, L.rp(DARK), 4)
		# gear sponson
		_bxs(pt, T, -2.6, 2.6, s * 1.85, s * 2.4, 0.6, 1.5, hd, Vector3(0.4, 0.4, 0.0))
		# flare / chaff dispensers (missile warning fires them by itself)
		for i in 5:
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.4), HAZ_K, Vector3(0, s, 0))
			M.dpx(pt, T, Vector3(-5.2 - i * 0.28, s * 1.98, 1.62), HAZ_K, Vector3(0, s, 0))
		# pop-out 4-tube missile launcher bay
		var bay := [Vector3(-1.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 1.85), Vector3(0.5, s * 2.01, 2.65), Vector3(-1.5, s * 2.01, 2.65)]
		if fly:
			M.dpoly(pt, T, bay, DARK, Vector3(0, s, 0))
			var Tl := M.part(S, 1)
			L.rod(Tl, T, Vector3(-1.1, s * 1.9, 2.25), Vector3(-1.1, s * 2.4, 2.25), 0.07, L.rp(STEEL), 4)
			L.rod(Tl, T, Vector3(0.1, s * 1.9, 2.25), Vector3(0.1, s * 2.4, 2.25), 0.07, L.rp(STEEL), 4)
			_bxs(Tl, T, -1.4, 0.45, s * 2.4, s * 3.1, 1.9, 2.6, hd)
			_haz(Tl, T, Vector3(-1.4, s * 3.11, 2.6), Vector3(0.45, s * 3.11, 2.6), 6, Vector3(0, s, 0))
			for k in 4:   # four tube mouths, missile seeker noses inside
				var tc := Vector3(0.46, s * (2.6 + (k % 2) * 0.32), 2.08 + floori(k / 2.0) * 0.33)
				_disc(Tl, T, tc, Vector3(1, 0, 0), 0.12, DARK, 8)
				M.dpx(Tl, T, tc + Vector3(0.01, 0, 0), WHITE, Vector3(1, 0, 0))
		else:
			for i in 4:
				M.dline(pt, T, bay[i], bay[(i + 1) % 4], DARK, Vector3(0, s, 0))
		# stub spindles and the four corner pods
		for f: float in [6.0, -4.5]:
			_bxs(pt, T, f - 0.45, f + 0.45, s * 1.8, s * 3.0, 1.85, 2.15, hd)
			_pod(pt, T, Vector3(f, s * 3.32, 2.0), 0.6, 1.5, fly)
		# outer wing: folds up at mid-wing (fold A)
		var Two := _pv(T, Vector3(0.0, s * 4.5, 4.5), Vector3.ZERO, 0.0, 0.0, 0.0 if fly else s * 1.75)
		_plate(pt, Two, [Vector3(1.8, s * 4.5, 4.65), Vector3(0.4, s * 8.0, 4.65), Vector3(-1.2, s * 8.0, 4.65), Vector3(-1.8, s * 4.5, 4.65)], 0.26, h)
		_team(pt, Two, [Vector3(0.9, s * 6.6, 4.66), Vector3(0.5, s * 7.6, 4.66), Vector3(-1.2, s * 7.6, 4.66), Vector3(-1.5, s * 6.6, 4.66)])
		M.dpx(pt, Two, Vector3(-0.4, s * 8.0, 4.55), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		_haz(pt, T, Vector3(1.8, s * 4.48, 4.66), Vector3(-1.8, s * 4.48, 4.66), 8, Vector3(0, 0, 1))
	# fixed centre wing over the cabin, root fairing
	L.bx(pt, T, -2.4, 2.4, -1.3, 1.3, 4.0, 4.45, h, Vector3(0.6, 0.6, 0.2))
	_plate(pt, T, [Vector3(1.8, -4.5, 4.65), Vector3(1.8, 4.5, 4.65), Vector3(-1.8, 4.5, 4.65), Vector3(-1.8, -4.5, 4.65)], 0.26, h)
	# T-tail
	M.prism(pt, T, [Vector3(-6.6, -0.12, 4.2), Vector3(-10.0, -0.12, 4.1), Vector3(-10.6, -0.12, 7.2), Vector3(-9.0, -0.12, 7.2)], Vector3(0, 0.24, 0), h)
	_plate(pt, T, [Vector3(-8.8, 0.0, 7.4), Vector3(-9.7, 3.6, 7.4), Vector3(-10.6, 3.6, 7.4), Vector3(-10.75, 0.0, 7.4),
		Vector3(-10.6, -3.6, 7.4), Vector3(-9.7, -3.6, 7.4)], 0.18, h)
	# rear ramp seams
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-7.4, s * 1.5, 1.95), Vector3(-9.9, s * 0.45, 3.45), DARK, Vector3(0, s, -0.3))
	# laser-jammer turrets (LAIRCM / DIRCM style), top and belly
	L.cylz(pt, T, -6.2, 0.0, 4.2, 4.55, 0.36, L.rp(STEEL_D), 10, {}, 0.24)
	M.dpx(pt, T, Vector3(-6.0, 0.18, 4.5), LENS, Vector3(1, 1, 0.5))
	L.cylz(pt, T, -5.4, 0.0, 0.42, 0.68, 0.32, L.rp(STEEL_D), 10, {}, 0.36)
	# chin minigun turret
	L.cylz(pt, T, 8.7, 0.0, 0.62, 0.95, 0.3, L.rp(DARK), 10, {}, 0.34)
	for k in 3:
		L.rod(pt, T, Vector3(8.85, -0.07 + k * 0.07, 0.75), Vector3(9.9, -0.07 + k * 0.07, 0.72), 0.03, L.rp(STEEL_D), 3)
	_team(pt, T, [Vector3(-3.0, -0.7, 4.355), Vector3(-1.4, -0.7, 4.355), Vector3(-1.4, 0.7, 4.355), Vector3(-3.0, 0.7, 4.355)])
	if not fly:
		_gear(S, pt, T, 8.0, 0.0, 1.0, 0.4, 0.3)
		for s: float in [-1.0, 1.0]:
			for f: float in [-1.4, 1.4]:
				L.wheel(S, T, f, s * 2.15, 0.45, 0.36)


# ------------------------------------------------------------------ UA-03 Basilisk
## UA-03 Basilisk: autonomous air-defence interceptor, about 9 m long, 8 m span, 4.5 m folded (XQ-58 Valkyrie: 9.1 m,
## 8.2 m; it too is rail-launched). Chined body with a dorsal intake, V-tail, no cockpit (sensor strip). Fired from a
## sled up its own angled ramp tube. Fold D: the outer wings telescope into the inner panels and slide out after the
## catapult shot. Two drop-down lift turbines swing out of the belly to hover home and land; flush in flight.
## Air-to-air missiles in an internal bay, a gun in the chin.
static func basilisk(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-4.3, _sec(0.35, 0.95, 0.22)], [-2.5, _sec(0.72, 0.95, 0.4)], [0.5, _sec(0.75, 0.95, 0.42)],
		[3.0, _sec(0.45, 0.9, 0.28)], [4.5, _sec(0.03, 0.86, 0.03)]], h)
	M.dpoly(pt, T, [Vector3(3.2, -0.22, 1.17), Vector3(3.9, -0.08, 1.0), Vector3(3.9, 0.08, 1.0), Vector3(3.2, 0.22, 1.17)], GLASS, Vector3(0.4, 0, 1))   # sensor strip
	L.bx(pt, T, -0.6, 1.8, -0.36, 0.36, 1.2, 1.6, h, Vector3(0.5, 0.7, 0.08))                               # dorsal intake hump
	M.dpoly(pt, T, [Vector3(1.81, -0.3, 1.26), Vector3(1.81, 0.3, 1.26), Vector3(1.81, 0.26, 1.5), Vector3(1.81, -0.26, 1.5)], DARK, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(-4.31, -0.25, 0.92), Vector3(-4.31, 0.25, 0.92), Vector3(-4.31, 0.2, 1.08), Vector3(-4.31, -0.2, 1.08)], DARK, Vector3(-1, 0, 0))  # slit exhaust
	L.rod(pt, T, Vector3(2.8, 0.36, 0.66), Vector3(3.9, 0.3, 0.64), 0.04, L.rp(DARK), 4)                     # chin gun
	L.bx(pt, T, 0.6, 1.2, -0.2, 0.2, 0.4, 0.55, L.rp(HAZ_Y))                                                  # catapult sled lug
	_haz(pt, T, Vector3(0.6, 0.21, 0.5), Vector3(1.2, 0.21, 0.5), 4, Vector3(0, 1, 0))
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(0.9, s * 0.65, 1.02), Vector3(-0.6, s * 2.25, 1.02), Vector3(-1.95, s * 2.25, 1.02), Vector3(-2.05, s * 0.65, 1.02)], 0.1, h)
		if fly:   # outer panel slid out
			_plate(pt, T, [Vector3(-0.62, s * 2.25, 1.0), Vector3(-1.45, s * 4.0, 1.0), Vector3(-1.95, s * 4.0, 1.0), Vector3(-1.9, s * 2.25, 1.0)], 0.07, hd)
			_team(pt, T, [Vector3(-0.9, s * 2.9, 1.01), Vector3(-1.2, s * 3.6, 1.01), Vector3(-1.92, s * 3.6, 1.01), Vector3(-1.9, s * 2.9, 1.01)])
			M.dpx(pt, T, Vector3(-1.7, s * 4.0, 0.98), RED if s < 0.0 else LENS, Vector3(0, s, 0))
		else:
			_team(pt, T, [Vector3(-0.3, s * 1.5, 1.03), Vector3(-0.6, s * 2.1, 1.03), Vector3(-1.9, s * 2.1, 1.03), Vector3(-1.9, s * 1.5, 1.03)])
		_haz(pt, T, Vector3(-0.6, s * 2.26, 1.03), Vector3(-1.95, s * 2.26, 1.03), 4, Vector3(0, 0, 1))
		M.prism(pt, T, [Vector3(-2.6, s * 0.36, 1.25), Vector3(-4.2, s * 0.36, 1.18), Vector3(-4.7, s * 1.5, 2.3), Vector3(-3.9, s * 1.5, 2.3)],
			Vector3(0, s * 0.06, 0), h)
	# drop-down lift turbines (forward and aft): out on arms to hover, flush belly doors in flight
	for f: float in [2.0, -1.7]:
		if fly:
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(f, s * 0.3, 0.58), Vector3(f, s * 0.3, 0.12), 0.05, L.rp(STEEL), 4)
				_plate(pt, T, [Vector3(f - 0.45, s * 0.42, 0.55), Vector3(f + 0.45, s * 0.42, 0.55), Vector3(f + 0.45, s * 0.46, 0.1),
					Vector3(f - 0.45, s * 0.46, 0.1)], 0.03, hd)                                         # opened belly doors
			L.cylz(pt, T, f, 0.0, -0.25, 0.2, 0.42, hd, 12)
			_disc(pt, T, Vector3(f, 0.0, 0.21), Vector3(0, 0, 1), 0.34, DARK)
			_plume(pt, T, Vector3(f, 0.0, -0.25), Vector3(0, 0, -1), 0.34, 2.4)
		else:
			M.dline(pt, T, Vector3(f - 0.45, 0.42, 0.56), Vector3(f + 0.45, 0.42, 0.56), DARK, Vector3(0, 0.4, -1))
	if not fly:
		_gear(S, pt, T, 2.4, 0.0, 0.6, 0.22, 0.16)
		for s: float in [-1.0, 1.0]:
			_gear(S, pt, T, -1.0, s * 0.55, 0.6, 0.24, 0.18)


# ------------------------------------------------------------------ UA-04 Seraph
## UA-04 Seraph: heavy medevac, about 24 m long, 20 m span, 5 m folded (CH-47 carries 24 stretchers). 16 stretchers,
## 6 medics, 4 crew, 2 security. Wide cabin with a big sliding side door; six lift jets in the belly under louvre doors
## (after the Do 31's lift-jet pods, buried in the hull) and two cruise jets on the tail. Fold C: the one-piece wing
## turns 90 degrees on a ring on the spine and lies along the cabin (the V-22's wing stow). Red cross on white panels;
## four yellow / black lugs where the padded cradle of its own lift tube takes it.
static func seraph(S: Array, T: Dictionary, fly: bool) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-12.0, _oct(0.45, 4.0, 0.4)], [-9.5, _oct(1.5, 3.4, 1.4)], [-6.0, _oct(2.3, 2.85, 2.0)],
		[8.5, _oct(2.3, 2.85, 2.0)], [10.8, _oct(1.7, 2.75, 1.5, 0.4)], [12.0, _oct(0.35, 2.7, 0.35)]], h)
	L.glass(pt, T, Vector3(10.85, -0.95, 4.1), Vector3(10.85, 0.95, 4.1), Vector3(11.6, 0.5, 3.35), Vector3(11.6, -0.5, 3.35), Vector3(1, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.glass(pt, T, Vector3(9.4, s * 2.31, 3.9), Vector3(10.6, s * 1.75, 3.9), Vector3(10.6, s * 1.75, 3.2), Vector3(9.4, s * 2.31, 3.2), Vector3(0, s, 0))
		for i in 6:   # cabin windows
			var f := 6.0 - i * 2.2
			M.dpoly(pt, T, [Vector3(f, s * 2.31, 3.25), Vector3(f + 0.5, s * 2.31, 3.25), Vector3(f + 0.5, s * 2.31, 3.6), Vector3(f, s * 2.31, 3.6)], GLASS, Vector3(0, s, 0))
		# red cross on a white panel, each side
		M.dpoly(pt, T, [Vector3(-2.9, s * 2.31, 1.6), Vector3(-1.1, s * 2.31, 1.6), Vector3(-1.1, s * 2.31, 3.0), Vector3(-2.9, s * 2.31, 3.0)], WHITE, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(-2.2, s * 2.32, 1.75), Vector3(-1.8, s * 2.32, 1.75), Vector3(-1.8, s * 2.32, 2.85), Vector3(-2.2, s * 2.32, 2.85)], RED, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(-2.7, s * 2.32, 2.1), Vector3(-1.3, s * 2.32, 2.1), Vector3(-1.3, s * 2.32, 2.5), Vector3(-2.7, s * 2.32, 2.5)], RED, Vector3(0, s, 0))
		# big sliding side door
		var dz := [Vector3(4.4, s * 2.31, 1.05), Vector3(7.0, s * 2.31, 1.05), Vector3(7.0, s * 2.31, 3.1), Vector3(4.4, s * 2.31, 3.1)]
		for i in 4:
			M.dline(pt, T, dz[i], dz[(i + 1) % 4], DARK, Vector3(0, s, 0))
		# belly lift-jet louvres on the lower flanks
		for i in 14:
			var f := 6.2 - i * 0.85
			M.dline(pt, T, Vector3(f, s * 1.95, 0.95), Vector3(f - 0.5, s * 1.95, 0.95), DARK, Vector3(0, s, -1))
		# cradle lugs
		for f: float in [6.5, -5.0]:
			_bxs(pt, T, f - 0.3, f + 0.3, s * 2.3, s * 2.5, 1.3, 1.7, L.rp(HAZ_Y))
			_haz(pt, T, Vector3(f - 0.3, s * 2.51, 1.5), Vector3(f + 0.3, s * 2.51, 1.5), 3, Vector3(0, s, 0))
		# tail cruise jets
		L.cylf(pt, T, -9.2, -5.6, 0.6, 3.95, hd, 12, {}, -1.0, s * 1.9)
		_disc(pt, T, Vector3(-5.59, s * 1.9, 3.95), Vector3(1, 0, 0), 0.46, DARK)
		L.cylf(pt, T, -9.6, -9.2, 0.42, 3.95, L.rp(DARK), 12, {}, 0.55, s * 1.9)
		if fly:
			_plume(pt, T, Vector3(-9.6, s * 1.9, 3.95), Vector3(-1, 0, 0), 0.4, 1.4)
		# butterfly tail
		M.prism(pt, T, [Vector3(-9.0, s * 0.7, 4.45), Vector3(-11.6, s * 0.7, 4.2), Vector3(-12.2, s * 2.3, 5.0), Vector3(-10.6, s * 2.3, 5.0)],
			Vector3(0, s * 0.1, 0), h)
		if fly:   # six belly lift jets, louvres open
			for f: float in [5.0, 0.0, -4.5]:
				_plume(pt, T, Vector3(f, s * 1.0, 0.85), Vector3(0, 0, -1), 0.5, 3.0)
	# wing ring and the one-piece wing (fold C: turns 90 degrees onto the spine)
	L.cylz(pt, T, 0.0, 0.0, 4.78, 5.15, 1.25, L.rp(STEEL_D), 16)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		M.dline(pt, T, Vector3(cos(a) * 1.26, sin(a) * 1.26, 5.0), Vector3(cos(b) * 1.26, sin(b) * 1.26, 5.0), HAZ_Y if i % 2 == 0 else HAZ_K,
			Vector3(cos(a), sin(a), 0))
	var Tw := _pv(T, Vector3(0, 0, 5.15), Vector3.ZERO, 0.0 if fly else PI * 0.5)
	_plate(pt, Tw, [Vector3(1.4, -9.0, 5.5), Vector3(1.4, 9.0, 5.5), Vector3(0.9, 10.0, 5.5), Vector3(-1.4, 10.0, 5.5),
		Vector3(-1.6, 9.0, 5.5), Vector3(-1.6, -9.0, 5.5), Vector3(-1.4, -10.0, 5.5), Vector3(0.9, -10.0, 5.5)], 0.35, h)
	for s: float in [-1.0, 1.0]:
		_team(pt, Tw, [Vector3(1.2, s * 7.2, 5.51), Vector3(1.2, s * 8.8, 5.51), Vector3(-1.4, s * 8.8, 5.51), Vector3(-1.4, s * 7.2, 5.51)])
		M.dpx(pt, Tw, Vector3(-0.2, s * 10.0, 5.35), RED if s < 0.0 else LENS, Vector3(0, s, 0))
	# red cross on top, ahead of the wing
	M.dpoly(pt, T, [Vector3(5.0, -1.0, 4.86), Vector3(7.0, -1.0, 4.86), Vector3(7.0, 1.0, 4.86), Vector3(5.0, 1.0, 4.86)], WHITE, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(5.8, -0.8, 4.87), Vector3(6.2, -0.8, 4.87), Vector3(6.2, 0.8, 4.87), Vector3(5.8, 0.8, 4.87)], RED, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(5.2, -0.2, 4.87), Vector3(6.8, -0.2, 4.87), Vector3(6.8, 0.2, 4.87), Vector3(5.2, 0.2, 4.87)], RED, Vector3(0, 0, 1))
	if not fly:
		_gear(S, pt, T, 9.5, 0.0, 1.0, 0.42, 0.3)
		for s: float in [-1.0, 1.0]:
			for f: float in [-2.0, 2.0]:
				L.wheel(S, T, f, s * 2.0, 0.5, 0.4)


# ------------------------------------------------------------------ UA-05 Furies
## UA-05 Furies: expendable / returning drone swarm, about 2 m long, 2.4 m span, folds to fit a 0.5 m tube. Fired
## from a 6-round revolver magazine by cold gas. Three bladeless ring thrusters (after Jetoptera's fluidic rings):
## a big shrouded ring round the tail and a small ring on each wingtip. Fold B: the wings swing back and snap open
## after ejection; the tip rings stay pointing forward. Variants by mode: kamikaze (red warhead band), grenade-drop
## (two grenades under the wings), jamming / decoy (whip antennas, white emitter panel).
## Drawn three times real size so it reads on the sheet (the label says so).
static func furies(S: Array, T: Dictionary, fly: bool) -> void:
	if fly:
		_x(func(S2, T2): fury(S2, M.sub(T2, Vector3(1.7, -1.5, 1.0), 0.1), true, 0), S, T, 3.0)
		_x(func(S2, T2): fury(S2, M.sub(T2, Vector3(-0.2, 0.0, 1.35), 0.0), true, 1), S, T, 3.0)
		_x(func(S2, T2): fury(S2, M.sub(T2, Vector3(-2.1, 1.5, 0.9), -0.1), true, 2), S, T, 3.0)
	else:
		_x(func(S2, T2): _canister(S2, M.sub(T2, Vector3(-0.2, 0.9, 0.0))), S, T, 3.0)
		_x(func(S2, T2): fury(S2, M.sub(T2, Vector3(0.0, -0.35, 0.0)), false, 0), S, T, 3.0)


static func fury(S: Array, T: Dictionary, fly: bool, mode: int) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(UH)
	var hd: Array = L.rp(UD)
	M.loft(pt, T, [[-0.95, V._ell(0.09, 0.3, 0.09)], [-0.8, V._ell(0.14, 0.3, 0.14)], [0.75, V._ell(0.12, 0.3, 0.12)],
		[1.0, V._ell(0.02, 0.3, 0.02)]], h)
	M.dpx(pt, T, Vector3(0.96, 0.0, 0.32), AMBER, Vector3(1, 0, 0.3))                                          # seeker
	if mode == 0:
		L.ring(pt, T, 0.62, 0.3, 0.12, RED, 10)
		L.ring(pt, T, 0.55, 0.3, 0.125, RED, 10)
	elif mode == 1:
		for s: float in [-1.0, 1.0]:
			L.cylf(pt, T, -0.15, 0.15, 0.05, 0.13, L.rp(OLIVE), 6, {}, -1.0, s * 0.3)
	else:
		L.rod(pt, T, Vector3(-0.3, 0.05, 0.42), Vector3(-0.5, 0.05, 0.85), 0.012, L.rp(DARK), 3)
		L.rod(pt, T, Vector3(-0.4, -0.05, 0.42), Vector3(-0.62, -0.05, 0.78), 0.012, L.rp(DARK), 3)
		M.dpoly(pt, T, [Vector3(0.1, -0.06, 0.43), Vector3(0.4, -0.06, 0.43), Vector3(0.4, 0.06, 0.43), Vector3(0.1, 0.06, 0.43)], WHITE, Vector3(0, 0, 1))
	# tail ring thruster on four struts
	L.cylf(pt, T, -1.12, -0.88, 0.2, 0.3, hd, 12, {"caps": false})
	_disc(pt, T, Vector3(-0.87, 0.0, 0.3), Vector3(1, 0, 0), 0.17, DARK)
	_disc(pt, T, Vector3(-1.13, 0.0, 0.3), Vector3(-1, 0, 0), 0.17, DARK)
	L.ring(pt, T, -1.0, 0.3, 0.2, HAZ_Y, 12)
	if fly:
		_plume(pt, T, Vector3(-1.12, 0.0, 0.3), Vector3(-1, 0, 0), 0.15, 0.4, true)
	for s: float in [-1.0, 1.0]:
		var fold := 0.0 if fly else s * 1.38
		var Tw := _pv(T, Vector3(0.25, s * 0.12, 0.36), Vector3.ZERO, fold)
		_plate(pt, Tw, [Vector3(0.25, s * 0.12, 0.38), Vector3(0.1, s * 1.1, 0.38), Vector3(-0.12, s * 1.1, 0.38), Vector3(0.0, s * 0.12, 0.38)], 0.03, h)
		_team(pt, Tw, [Vector3(0.16, s * 0.7, 0.385), Vector3(0.12, s * 0.95, 0.385), Vector3(-0.08, s * 0.95, 0.385), Vector3(-0.04, s * 0.7, 0.385)])
		var c := Vector3(-0.01, s * 1.16, 0.36)
		var Tr := _pv(Tw, c, Vector3.ZERO, -fold)
		L.cylf(pt, Tr, c.x - 0.08, c.x + 0.08, 0.09, c.z, hd, 10, {"caps": false}, -1.0, c.y)
		_disc(pt, Tr, Vector3(c.x + 0.09, c.y, c.z), Vector3(1, 0, 0), 0.07, DARK, 8)
		if fly:
			_plume(pt, Tr, Vector3(c.x - 0.08, c.y, c.z), Vector3(-1, 0, 0), 0.06, 0.22, true)
	if not fly:   # resting in its cradle shoe
		L.bx(pt, T, -0.6, 0.6, -0.16, 0.16, 0.0, 0.14, L.rp(STEEL_D))


## Launch canister of the revolver magazine: a 0.5 m tube with its cold-gas breech, open muzzle.
static func _canister(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.cylf(pt, T, -1.2, 1.1, 0.25, 0.27, L.rp(STEEL_D), 14)
	L.cylf(pt, T, -1.45, -1.2, 0.27, 0.27, L.rp(DARK), 14)
	_disc(pt, T, Vector3(1.11, 0.0, 0.27), Vector3(1, 0, 0), 0.21, DARK)
	L.hazard(pt, T, 0.85, 1.05, 0.27, 0.25)
	for f: float in [-0.9, 0.7]:
		L.bx(pt, T, f - 0.1, f + 0.1, -0.3, 0.3, 0.0, 0.08, L.rp(DARK))


## Builds a small model and enlarges it k times about the ground point under the cell origin.
static func _x(fn: Callable, S: Array, T: Dictionary, k: float) -> void:
	var S2: Array = []
	fn.call(S2, T)
	var o := M.wm(T, Vector3.ZERO)
	for p in S2:
		p.sum = (p.sum - o * p.n) * k + o * p.n if p.n > 0 else p.sum
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = (w[i] - o) * k + o
			fc.w = w
			fc.c = (fc.c - o) * k + o
		for d in p.dec:
			if d.has("a"):
				d.a = (d.a - o) * k + o
			if d.has("b"):
				d.b = (d.b - o) * k + o
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = (dw[i] - o) * k + o
				d.w = dw
		S.append(p)
