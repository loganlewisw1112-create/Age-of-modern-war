extends RefCounted
## G13 UGV fleet (docs/g13/ugv/UGV_FLEET_SPEC.md, owner-approved 2026-12-10): the 9 tracked drones of the Human A
## UGV Works. Metres; x forward, y right, z up (the house mesh kit tools/art/g7_cn_mesh.gd, 4 m per 64x32 tile).
## Owner 2026-12-10: "none of these tracked drones should be tank size - must be smaller". Three hulls sized from
## real small robots (research brief R2b): L = Lyut / TerMIT class 1.6 m (330 kg), M = THeMIS class 2.4 m (1.6 t),
## H = Mission Master CXT/XT class 3.5 m (2.6-3 t); all well under the game's own MBT. Each hull is designed in "design
## units" (HULL below) and built at true size by the uniform factor SIZE (size_k), so detail keeps its proportions. Three payload families: picket (anti-infantry), skyward (anti-air),
## breaker (anti-armor). Look (owner I10): realistic near-future hull + Juggernaut-style plating + sharp sci-fi optics.
##
## build(S, T, id, a) - a (animation keys, all optional):
##   D     metres travelled (track links, wheels)        bob    hull bob 0..1
##   rec   recoil 0..1           flash  muzzle flash 0..2       shot  which weapon fires ("main" / "aux")
##   brace deploy 0..1           jam    autonomous / jammed (optic amber, antenna flicker phase 0..1)
##   tyaw  turret yaw (rad)      elev   gun elevation (rad)     scan   radar / mast scan phase 0..1
##   dust  launch dust 0..1      burn   destroyed burn 0..1     wreck  wreck still
##   hatch service hatch 0..1    spark  repair spark phase 0..1
##   ow    weapon tier-3 kit     oa     armor tier-3 kit (the overlay layers are rendered as the difference)
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const IDS := ["a_ugv_l_picket", "a_ugv_m_picket", "a_ugv_h_picket", "a_ugv_l_skyward", "a_ugv_m_skyward",
	"a_ugv_h_skyward", "a_ugv_l_breaker", "a_ugv_m_breaker", "a_ugv_h_breaker"]
const NAMES := {"a_ugv_l_picket": "UGV-L Picket", "a_ugv_m_picket": "UGV-M Picket", "a_ugv_h_picket": "UGV-H Picket",
	"a_ugv_l_skyward": "UGV-L Skyward", "a_ugv_m_skyward": "UGV-M Skyward", "a_ugv_h_skyward": "UGV-H Skyward",
	"a_ugv_l_breaker": "UGV-L Breaker", "a_ugv_m_breaker": "UGV-M Breaker", "a_ugv_h_breaker": "UGV-H Breaker"}

## Hull geometry (metres). len = half length, hg = half gauge (track centre), tw/th = track width/height,
## top = hull roof, mount = weapon ring point (f, z), nw = road wheels per side.
const HULL := {
	"L": {"len": 1.25, "hg": 0.72, "tw": 0.5, "th": 0.78, "top": 1.02, "mount": Vector2(-0.05, 1.02), "nw": 4, "wr": 0.13, "bw": 0.46},
	"M": {"len": 1.95, "hg": 1.06, "tw": 0.56, "th": 0.98, "top": 1.32, "mount": Vector2(0.35, 1.32), "nw": 5, "wr": 0.24, "bw": 0.78},
	"H": {"len": 3.0, "hg": 1.32, "tw": 0.62, "th": 0.92, "top": 1.86, "mount": Vector2(0.25, 1.86), "nw": 6, "wr": 0.27, "bw": 0.86},
}

## Design units -> metres: L 2.5 -> 1.6 m, M 3.9 -> 2.4 m, H 6.0 -> 3.5 m.
const SIZE := {"L": 0.64, "M": 0.62, "H": 0.58}

const BODY := Color8(88, 96, 78)        # olive graphite (Human A field green, cooled)
const BODY_D := Color8(62, 68, 56)
const PLATE := Color8(76, 82, 86)       # gunmetal add-on plates (Juggernaut family)
const PLATE_D := Color8(52, 56, 60)
const RUBBER := Color8(34, 34, 32)
const STEEL := Color8(138, 142, 140)
const DARK := Color8(26, 28, 28)
const WHEEL := Color8(70, 72, 68)
const OPT_OK := Color8(96, 228, 242)    # link OK: cyan optic
const OPT_AUTO := Color8(246, 172, 60)  # autonomous / jammed: amber optic
const TEAM := Color8(200, 40, 40)
const GLOW := Color8(120, 236, 250)
const LAMP := Color8(234, 222, 160)

## Render scale of the scene being built (1 = sheet, 2 = @2x). The sheet tool scales faces/decals after build();
## screen-space effects (flash, fire, dust, sparks, laser) read K so they land on the scaled model.
static var K := 1.0


static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func hull_of(id: String) -> String:
	return id.substr(6, 1).to_upper()


static func role_of(id: String) -> String:
	return id.substr(8)


static func size_k(id: String) -> float:
	return float(SIZE[hull_of(id)])


static func hull(id: String) -> Dictionary:
	return HULL[hull_of(id)]


## Muzzle point (local metres, turret frame applied) of the main weapon for flash placement and the manifest.
static func muzzle(id: String) -> Vector3:
	var h: Dictionary = hull(id)
	var m: Vector2 = h.mount
	var k := {"L": 1.4, "M": 1.6, "H": 1.9}[hull_of(id)] as float
	match role_of(id):
		"picket":
			return Vector3(m.x + 0.95 * k, 0.0, m.y + 0.32 * k)
		"skyward":
			return Vector3(m.x + 0.2 * k, 0.0, m.y + 0.75 * k)
		_:
			return Vector3(m.x + 1.15 * k, 0.0, m.y + 0.3 * k)


# ------------------------------------------------------------------ entry
static func build(S: Array, T: Dictionary, id: String, a: Dictionary) -> void:
	var h: Dictionary = hull(id)
	var hk := hull_of(id)
	var burn := f(a, "burn")
	var wreck := bool(a.get("wreck", false))
	var bob := sin(f(a, "bob") * TAU) * 0.015 * (1.0 if hk == "L" else 0.6)
	var brace := f(a, "brace")
	var sink := brace * (0.08 if role_of(id) == "breaker" else 0.03)
	var B := M.sub(T, Vector3(0, 0, bob - sink), 0.0, -0.01 * brace if role_of(id) == "breaker" else 0.0)
	if bool(a.get("fire_only", false)):
		_fire(S, B, h, burn, wreck)
		return
	if wreck or burn > 0.0:
		a = a.duplicate()
		a["damaged"] = 1.0
	var parts: Array = a.get("parts", ["tracks", "hull", "payload", "mast"])
	if parts.has("tracks"):
		_tracks(S, T, h, a)
	if parts.has("hull"):
		match hk:
			"L":
				_hull_l(S, B, h, a)
			"M":
				_hull_m(S, B, h, a)
			_:
				_hull_h(S, B, h, a)
	var m: Vector2 = h.mount
	var tyaw := f(a, "tyaw")
	if wreck:
		tyaw += 0.55
	var TT := M.sub(B, Vector3(m.x, 0.0, m.y), tyaw, -0.08 if wreck else 0.0, 0.1 if wreck else 0.0)
	if parts.has("payload"):
		match role_of(id):
			"picket":
				_picket(S, TT, hk, a)
			"skyward":
				_skyward(S, TT, hk, a)
			_:
				_breaker(S, TT, hk, a)
	if parts.has("mast"):
		_mast(S, B, h, hk, id, a)
	if bool(a.get("oa", false)):
		_armor_kit(S, B, h, hk)
	if bool(a.get("ow", false)):
		_weapon_kit(S, B, TT, h, hk, role_of(id), a)
	if (burn > 0.0 or wreck) and not bool(a.get("nofire", false)):
		_fire(S, B, h, burn, wreck)
	if role_of(id) == "picket" and parts.has("hull"):
		_stabilizers(S, B, h, brace)
	if f(a, "dust") > 0.0:
		_dust(S, T, h, f(a, "dust"))
	if f(a, "hatch") > 0.0:
		_service(S, B, h, a)


# ------------------------------------------------------------------ running gear
## Both band tracks: rubber belt with sloped ends, road wheels + drive sprocket (rear, high) + idler (front)
## turning with D, grousers on the top run moving with the hull and tread lugs fixed on the ground.
static func _tracks(S: Array, T: Dictionary, h: Dictionary, a: Dictionary) -> void:
	var D := f(a, "D")
	var ln: float = h.len
	var th: float = h.th
	var tw: float = h.tw
	var wr: float = h.wr
	for s: float in [-1.0, 1.0]:
		var rc: float = s * float(h.hg)
		var pt := M.part(S, 0)
		var f0 := -ln + 0.02
		var f1 := ln - 0.02
		L.bx(pt, T, f0, f1, rc - tw * 0.5, rc + tw * 0.5, 0.0, th, L.rp(RUBBER), Vector3(th * 0.55, th * 0.42, 0.0), {"edge": false})
		var po := rc + s * (tw * 0.5 + 0.006)
		# inner wheel bay face (dark) so the wheels read
		M.dpoly(pt, T, [Vector3(f0 + th * 0.5, po, wr * 0.4), Vector3(f1 - th * 0.55, po, wr * 0.4),
			Vector3(f1 - th * 0.45, po, th * 0.78), Vector3(f0 + th * 0.4, po, th * 0.78)], Color8(44, 46, 42), Vector3(0, s, 0))
		var whs: Array = [[f1 - th * 0.42, th * 0.58, wr * 1.05], [f0 + th * 0.36, th * 0.62, wr * 1.2]]
		var nw: int = h.nw
		for i in nw:
			whs.append([lerpf(f0 + th * 0.62, f1 - th * 0.7, float(i) / float(nw - 1)), wr + 0.02, wr])
		for wv in whs:
			var wf := float(wv[0])
			var wz := float(wv[1])
			var r := float(wv[2])
			L.cylr(pt, T, wf, wz, po, po + s * 0.06, r, L.rp(WHEEL), 12, {"edge": false})
			M.dpx(pt, T, Vector3(wf, po + s * 0.065, wz), STEEL, Vector3(0, s, 0))
			var an := -D / r
			for b in 3:
				var t := an + TAU * b / 3.0
				M.dpx(pt, T, Vector3(wf + cos(t) * r * 0.62, po + s * 0.066, wz + sin(t) * r * 0.62), Color8(24, 24, 22), Vector3(0, s, 0))
		# grousers: top run travels with the hull, bottom lugs stay on the ground
		var pitch := 0.16 if ln < 2.0 else 0.24
		var o := fposmod(D, pitch)
		var g := f0 + th * 0.5 - pitch + o
		while g < f1 - th * 0.45:
			if g > f0 + th * 0.5:
				M.dline(pt, T, Vector3(g, rc - tw * 0.5, th + 0.005), Vector3(g, rc + tw * 0.5, th + 0.005), Color8(62, 62, 58), Vector3(0, 0, 1))
			g += pitch
		g = f1 - th * 0.5 + pitch - o
		while g > f0 + th * 0.5:
			if g < f1 - th * 0.5:
				M.dline(pt, T, Vector3(g, po + s * 0.01, 0.0), Vector3(g, po + s * 0.01, 0.07), Color8(66, 66, 62), Vector3(0, s, 0))
			g -= pitch


## Angled armour skirt over the upper track run (Juggernaut-style plating), with a team band and a glow strip.
static func _skirt(S: Array, T: Dictionary, h: Dictionary, z0: float, z1: float, f0: float, f1: float, damaged: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var pt := M.part(S, 1)
		var y: float = s * (float(h.hg) + float(h.tw) * 0.5 + 0.04)
		var yi: float = s * (float(h.hg) - float(h.tw) * 0.5)
		# outer plate leans in toward the top
		M.face(pt, T, [Vector3(f0, y, z0), Vector3(f1, y, z0), Vector3(f1 - 0.12, y - s * 0.08, z1), Vector3(f0 + 0.12, y - s * 0.08, z1)],
			Vector3(f0 * 0.5 + f1 * 0.5, 0.0, (z0 + z1) * 0.5), L.rp(PLATE))
		M.face(pt, T, [Vector3(f0 + 0.12, y - s * 0.08, z1), Vector3(f1 - 0.12, y - s * 0.08, z1), Vector3(f1 - 0.12, yi, z1), Vector3(f0 + 0.12, yi, z1)],
			Vector3((f0 + f1) * 0.5, 0.0, z0), L.rp(PLATE))
		M.face(pt, T, [Vector3(f1, y, z0), Vector3(f1 - 0.12, y - s * 0.08, z1), Vector3(f1 - 0.12, yi, z1), Vector3(f1, yi, z0)],
			Vector3(f0, 0.0, z0), L.rp(PLATE_D))
		var mz := (z0 + z1) * 0.5
		var nl := Vector3(0, s, 0.3)
		M.dpoly(pt, T, [Vector3(f0 + 0.25, y + s * 0.004, mz - 0.05), Vector3(f0 + (f1 - f0) * 0.42, y + s * 0.004, mz - 0.05),
			Vector3(f0 + (f1 - f0) * 0.42, y + s * 0.004, mz + 0.06), Vector3(f0 + 0.25, y + s * 0.004, mz + 0.06)], TEAM, nl, true)
		M.dline(pt, T, Vector3(f0 + (f1 - f0) * 0.5, y + s * 0.004, mz), Vector3(f1 - 0.3, y + s * 0.004, mz), GLOW, nl)
		var n := int((f1 - f0) / 0.45)
		for i in n:
			M.dpx(pt, T, Vector3(lerpf(f0 + 0.2, f1 - 0.2, float(i) / maxf(1.0, n - 1)), y + s * 0.004, z0 + 0.05), STEEL, nl)
		if damaged:
			M.dpoly(pt, T, [Vector3(-0.3, y + s * 0.005, z0), Vector3(0.4, y + s * 0.005, z0 + 0.04), Vector3(0.1, y + s * 0.005, z1)], Color8(22, 20, 18), nl)


# ------------------------------------------------------------------ hulls
## L: THeMIS-class (2.5 m) but its own silhouette - an armoured wedge body bridging the track pods, a sharp nose
## wedge with a sensor bar, rear battery bay, skirts over the pods.
static func _hull_l(S: Array, B: Dictionary, h: Dictionary, a: Dictionary) -> void:
	var dm := f(a, "damaged") > 0.0
	var pt := M.part(S, 1)
	var ln: float = h.len
	L.bx(pt, B, -ln + 0.12, ln - 0.32, -0.5, 0.5, 0.42, 0.9, L.rp(BODY), Vector3(0.05, 0.08, 0.08))
	# nose wedge
	M.face(pt, B, [Vector3(ln - 0.32, -0.5, 0.42), Vector3(ln + 0.02, -0.36, 0.5), Vector3(ln + 0.02, 0.36, 0.5), Vector3(ln - 0.32, 0.5, 0.42)], Vector3(0, 0, 0.6), L.rp(BODY_D))
	M.face(pt, B, [Vector3(ln + 0.02, -0.36, 0.5), Vector3(ln - 0.32, -0.42, 0.9), Vector3(ln - 0.32, 0.42, 0.9), Vector3(ln + 0.02, 0.36, 0.5)], Vector3(0, 0, 0.6), L.rp(PLATE))
	for s: float in [-1.0, 1.0]:
		M.face(pt, B, [Vector3(ln - 0.32, s * 0.5, 0.42), Vector3(ln + 0.02, s * 0.36, 0.5), Vector3(ln - 0.32, s * 0.42, 0.9)], Vector3(0, 0, 0.6), L.rp(PLATE_D))
	# sensor bar on the nose: lidar slit + two cyan eyes
	var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
	M.dline(pt, B, Vector3(ln - 0.1, -0.3, 0.68), Vector3(ln - 0.1, 0.3, 0.68), DARK, Vector3(1, 0, 0.6))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, B, Vector3(ln - 0.1, s * 0.2, 0.69), op, Vector3(1, 0, 0.6))
	M.dpx(pt, B, Vector3(ln, s_or(0.0), 0.5), LAMP, Vector3(1, 0, 0))
	# deck plates, rear battery bay with vents
	var tp := M.part(S, 1)
	L.bx(tp, B, -ln + 0.15, -0.2, -0.44, 0.44, 0.9, 0.98, L.rp(PLATE), Vector3(0.03, 0.03, 0.03))
	for i in 4:
		M.dline(tp, B, Vector3(-ln + 0.3 + i * 0.18, -0.3, 0.985), Vector3(-ln + 0.3 + i * 0.18, 0.3, 0.985), DARK, Vector3(0, 0, 1))
	M.dpoly(tp, B, [Vector3(-ln + 0.18, -0.12, 0.985), Vector3(-ln + 0.5, -0.12, 0.985), Vector3(-ln + 0.5, 0.12, 0.985), Vector3(-ln + 0.18, 0.12, 0.985)], TEAM, Vector3(0, 0, 1), true)
	_skirt(S, B, h, 0.5, 0.86, -ln + 0.08, ln - 0.06, dm)
	_rear_lights(S, B, -ln + 0.12, 0.38, 0.7)


## M: Ripsaw M5 class (5.9 m): low wedge hull riding between and over the band tracks, flat mission deck,
## sloped glacis with a sensor cluster, engine louvres aft, hybrid exhaust.
static func _hull_m(S: Array, B: Dictionary, h: Dictionary, a: Dictionary) -> void:
	var dm := f(a, "damaged") > 0.0
	var ln: float = h.len
	var top: float = h.top
	var pt := M.part(S, 1)
	var bw := 0.78
	# lower hull tub between the tracks
	L.bx(pt, B, -ln + 0.3, ln - 0.6, -bw, bw, 0.35, 1.0, L.rp(BODY_D))
	# upper hull: wide over the tracks, glacis + rear slope
	var y := float(h.hg) + float(h.tw) * 0.5 + 0.02
	var secs := [
		[-ln + 0.05, PackedVector2Array([Vector2(-y + 0.25, 1.0), Vector2(y - 0.25, 1.0), Vector2(y - 0.35, top - 0.2), Vector2(-y + 0.35, top - 0.2)])],
		[-ln + 0.45, PackedVector2Array([Vector2(-y, 0.95), Vector2(y, 0.95), Vector2(y - 0.42, top), Vector2(-y + 0.42, top)])],
		[ln - 1.2, PackedVector2Array([Vector2(-y, 0.95), Vector2(y, 0.95), Vector2(y - 0.42, top), Vector2(-y + 0.42, top)])],
		[ln - 0.05, PackedVector2Array([Vector2(-y + 0.2, 0.86), Vector2(y - 0.2, 0.86), Vector2(y - 0.3, 1.02), Vector2(-y + 0.3, 1.02)])],
	]
	M.loft(pt, B, secs, L.rp(BODY))
	# glacis plate (gunmetal) and sensor cluster
	var gp := M.part(S, 1, 0.01)
	M.face(gp, B, [Vector3(ln - 1.15, -y + 0.44, top + 0.005), Vector3(ln - 1.15, y - 0.44, top + 0.005), Vector3(ln - 0.12, y - 0.36, 1.05), Vector3(ln - 0.12, -y + 0.36, 1.05)],
		Vector3(0, 0, 0.5), L.rp(PLATE))
	var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
	L.bx(gp, B, ln - 0.75, ln - 0.45, -0.25, 0.25, top - 0.25, top - 0.05, L.rp(DARK), Vector3(0.08, 0.0, 0.02))
	for s: float in [-1.0, 0.0, 1.0]:
		M.dpx(gp, B, Vector3(ln - 0.44, s * 0.14, top - 0.15), op, Vector3(1, 0, 0.3))
	for s: float in [-1.0, 1.0]:
		M.dpx(gp, B, Vector3(ln - 0.1, s * (y - 0.45), 1.0), LAMP, Vector3(1, 0, 0))
		M.dline(gp, B, Vector3(ln - 1.1, s * (y - 0.3), top + 0.01), Vector3(ln - 0.2, s * (y - 0.42), 1.07), GLOW, Vector3(0.4, 0, 1))
	# deck: mission plates, team square, engine louvres aft
	var dp := M.part(S, 1, 0.02)
	for i in 6:
		M.dline(dp, B, Vector3(-ln + 0.6 + i * 0.14, -0.7, top + 0.004), Vector3(-ln + 0.6 + i * 0.14, 0.7, top + 0.004), DARK, Vector3(0, 0, 1))
	M.dpoly(dp, B, [Vector3(-ln + 1.6, -0.35, top + 0.004), Vector3(-ln + 2.1, -0.35, top + 0.004), Vector3(-ln + 2.1, 0.35, top + 0.004), Vector3(-ln + 1.6, 0.35, top + 0.004)], TEAM, Vector3(0, 0, 1), true)
	M.dline(dp, B, Vector3(-0.5, -y + 0.2, top + 0.004), Vector3(-0.5, y - 0.2, top + 0.004), BODY_D, Vector3(0, 0, 1))
	L.bx(dp, B, -ln + 0.3, -ln + 0.55, y - 0.55, y - 0.35, top, top + 0.22, L.rp(PLATE_D))      # exhaust stack
	_skirt(S, B, h, 0.55, 0.93, -ln + 0.35, ln - 0.45, dm)
	_rear_lights(S, B, -ln + 0.05, y - 0.4, 1.2)


## H: Type-X class (6.0 m, 2.2 m with turret): armoured IFV-like hull, steep glacis, full side skirts over the
## track, rear engine deck with grilles, turret ring.
static func _hull_h(S: Array, B: Dictionary, h: Dictionary, a: Dictionary) -> void:
	var dm := f(a, "damaged") > 0.0
	var ln: float = h.len
	var top: float = h.top
	var y := float(h.hg) + float(h.tw) * 0.5 + 0.03
	var pt := M.part(S, 1)
	var secs := [
		[-ln + 0.05, PackedVector2Array([Vector2(-y + 0.4, 0.5), Vector2(y - 0.4, 0.5), Vector2(y - 0.3, top - 0.15), Vector2(-y + 0.3, top - 0.15)])],
		[-ln + 0.25, PackedVector2Array([Vector2(-y + 0.3, 0.45), Vector2(y - 0.3, 0.45), Vector2(y - 0.12, top), Vector2(-y + 0.12, top)])],
		[ln - 1.5, PackedVector2Array([Vector2(-y + 0.3, 0.45), Vector2(y - 0.3, 0.45), Vector2(y - 0.12, top), Vector2(-y + 0.12, top)])],
		[ln - 0.02, PackedVector2Array([Vector2(-y + 0.4, 0.62), Vector2(y - 0.4, 0.62), Vector2(y - 0.25, 1.0), Vector2(-y + 0.25, 1.0)])],
	]
	M.loft(pt, B, secs, L.rp(BODY))
	var gp := M.part(S, 1, 0.01)
	# appliqué glacis plates (gunmetal, stepped) + driver-less sensor head
	M.face(gp, B, [Vector3(ln - 1.45, -y + 0.16, top + 0.006), Vector3(ln - 1.45, y - 0.16, top + 0.006), Vector3(ln - 0.1, y - 0.3, 1.03), Vector3(ln - 0.1, -y + 0.3, 1.03)],
		Vector3(0, 0, 0.5), L.rp(PLATE))
	for i in 3:
		var ff := lerpf(ln - 1.35, ln - 0.25, i / 2.0)
		var zz := lerpf(top - 0.02, 1.08, i / 2.0)
		M.dline(gp, B, Vector3(ff, -y + 0.25, zz + 0.01), Vector3(ff, y - 0.25, zz + 0.01), PLATE_D, Vector3(0.4, 0, 1))
	var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
	for s: float in [-1.0, 1.0]:
		L.bx(gp, B, ln - 0.75, ln - 0.45, s * (y - 0.42) - 0.14, s * (y - 0.42) + 0.14, 1.32, 1.5, L.rp(DARK), Vector3(0.06, 0, 0.02))
		M.dpx(gp, B, Vector3(ln - 0.44, s * (y - 0.42), 1.42), op, Vector3(1, 0, 0.3))
		M.dpx(gp, B, Vector3(ln - 0.06, s * (y - 0.36), 0.95), LAMP, Vector3(1, 0, 0))
	# engine deck: grilles, exhaust, team panel
	var dp := M.part(S, 1, 0.02)
	L.bx(dp, B, -ln + 0.3, -ln + 1.6, -y + 0.3, y - 0.3, top, top + 0.06, L.rp(PLATE_D))
	for i in 8:
		M.dline(dp, B, Vector3(-ln + 0.4 + i * 0.15, -y + 0.4, top + 0.065), Vector3(-ln + 0.4 + i * 0.15, y - 0.4, top + 0.065), DARK, Vector3(0, 0, 1))
	M.dpoly(dp, B, [Vector3(-ln + 1.7, -0.4, top + 0.004), Vector3(-ln + 2.2, -0.4, top + 0.004), Vector3(-ln + 2.2, 0.4, top + 0.004), Vector3(-ln + 1.7, 0.4, top + 0.004)], TEAM, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:
		M.dline(dp, B, Vector3(-ln + 1.7, s * (y - 0.13), top - 0.01), Vector3(ln - 1.5, s * (y - 0.13), top - 0.01), GLOW, Vector3(0, s, 1))
	_skirt(S, B, h, 0.3, 1.02, -ln + 0.15, ln - 0.25, dm)
	# appliqué armour blocks along the upper hull sides (heavy hull signature) and stowage bins aft
	var ap := M.part(S, 1, 0.03)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var f0 := lerpf(-ln + 1.7, ln - 1.7, i / 3.0)
			L.bx(ap, B, f0 - 0.36, f0 + 0.36, s * (y - 0.12) - 0.1, s * (y - 0.12) + 0.1, top - 0.55, top - 0.08, L.rp(PLATE), Vector3(0.03, 0.03, 0.02))
			M.dpx(ap, B, Vector3(f0, s * (y - 0.01), top - 0.3), STEEL, Vector3(0, s, 0))
		L.bx(ap, B, -ln + 0.2, -ln + 0.9, s * (y - 0.45) - 0.2, s * (y - 0.45) + 0.2, top, top + 0.24, L.rp(Color8(84, 90, 66)), Vector3(0.03, 0.03, 0.03))
	_rear_lights(S, B, -ln + 0.05, y - 0.45, 1.2)


static func s_or(v: float) -> float:
	return v


static func _rear_lights(S: Array, B: Dictionary, ff: float, y: float, z: float) -> void:
	var pt := M.part(S, 1, 0.03)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, B, Vector3(ff - 0.005, s * y, z), Color8(200, 60, 50), Vector3(-1, 0, 0))


## Sensor mast with the cyclops eye (rear-centre on L, rear-left on M/H) + two whip antennas that flicker when jammed.
static func _mast(S: Array, B: Dictionary, h: Dictionary, hk: String, id: String, a: Dictionary) -> void:
	var ln: float = h.len
	var top: float = h.top
	var k := {"L": 1.0, "M": 1.35, "H": 1.5}[hk] as float
	var mf := -ln + 0.35 * k
	var my := 0.0 if hk == "L" else -(float(h.hg) - 0.2)
	var jam := f(a, "jam")
	var pt := M.part(S, 2, 0.02)
	var mz := top + (0.3 if hk == "L" else 0.55 * k)
	L.rod(pt, B, Vector3(mf, my, top - 0.02), Vector3(mf, my, mz), 0.035 * k, L.rp(PLATE_D))
	var sc := f(a, "scan") * TAU
	var MT := M.sub(B, Vector3(mf, my, mz), sc * 0.15 if jam == 0.0 else sin(jam * TAU) * 0.4)
	L.bx(pt, MT, -0.09 * k, 0.11 * k, -0.08 * k, 0.08 * k, -0.06 * k, 0.07 * k, L.rp(DARK), Vector3(0.02, 0.0, 0.01))
	var op := OPT_AUTO if jam > 0.0 else OPT_OK
	M.dpx(pt, MT, Vector3(0.115 * k, 0.0, 0.0), op, Vector3(1, 0, 0))
	if hk != "L":
		M.dpx(pt, MT, Vector3(0.115 * k, 0.04 * k, 0.03), op, Vector3(1, 0, 0))
	M.dline(pt, MT, Vector3(-0.09 * k, -0.08 * k, 0.072 * k), Vector3(0.11 * k, -0.08 * k, 0.072 * k), GLOW, Vector3(0, 0, 1))
	# whips: lag with bob; bend and flicker while jammed; snapped off on a wreck
	if bool(a.get("wreck", false)) or f(a, "burn") > 0.5:
		for s: float in [-1.0, 1.0]:
			var b := Vector3(-ln + 0.12, s * (float(h.hg) * 0.7), top)
			M.dline(pt, B, b, b + Vector3(-0.15, s * 0.1, 0.25 * k), Color8(30, 30, 28), Vector3(1, 0, 0))
		return
	for s: float in [-1.0, 1.0]:
		var b := Vector3(-ln + 0.12, s * (float(h.hg) * 0.7), top)
		var bend := 0.05 * sin(f(a, "bob") * TAU + s) + (0.18 * sin(jam * TAU * 2.0 + s) if jam > 0.0 else 0.0)
		var tip := b + Vector3(-0.12 - bend, bend * 0.4 * s, (0.45 if hk == "L" else 0.9 * k))
		M.dline(pt, B, b, tip, Color8(40, 42, 40), Vector3(1, 0, 0))
		if jam > 0.0 and fmod(jam * 4.0 + (s + 1.0), 2.0) < 1.0:
			M.dpx(pt, B, tip, OPT_AUTO, Vector3.ZERO)


# ------------------------------------------------------------------ payloads (turret frame TT at the mount)
## Remote weapon station body common to the RWS payloads: low armoured box, sight head, ammo can.
static func _rws(S: Array, TT: Dictionary, k: float, a: Dictionary) -> Dictionary:
	var pt := M.part(S, 2)
	L.cylz(pt, TT, 0.0, 0.0, -0.02, 0.06 * k, 0.32 * k, L.rp(PLATE_D), 12)
	L.bx(pt, TT, -0.32 * k, 0.3 * k, -0.26 * k, 0.26 * k, 0.06 * k, 0.36 * k, L.rp(PLATE), Vector3(0.1 * k, 0.06 * k, 0.05 * k))
	var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
	L.bx(pt, TT, 0.02 * k, 0.24 * k, 0.16 * k, 0.32 * k, 0.36 * k, 0.5 * k, L.rp(DARK), Vector3(0.03 * k, 0, 0.01 * k))
	M.dpx(pt, TT, Vector3(0.245 * k, 0.24 * k, 0.44 * k), op, Vector3(1, 0, 0))
	M.dpx(pt, TT, Vector3(0.245 * k, 0.21 * k, 0.42 * k), op, Vector3(1, 0, 0))
	M.dline(pt, TT, Vector3(-0.3 * k, -0.27 * k, 0.3 * k), Vector3(0.25 * k, -0.27 * k, 0.3 * k), GLOW, Vector3(0, -1, 0.3))
	return pt


static func _barrel(S: Array, G: Dictionary, f0: float, f1: float, y: float, z: float, r: float, rec: float, muzzle := true) -> void:
	var pt := M.part(S, 2, 0.01)
	L.cylf(pt, G, f0 - rec, f1 - rec, r, z, L.rp(DARK), 8, {}, -1.0, y)
	if muzzle:
		L.cylf(pt, G, f1 - rec - r * 3.0, f1 - rec, r * 1.5, z, L.rp(Color8(44, 46, 46)), 8, {}, -1.0, y)


static func _flash(S: Array, G: Dictionary, p: Vector3, fl: float, big: float) -> void:
	if fl <= 0.0:
		return
	var w := M.wm(G, p)
	var o: Vector2 = G.o
	var sp := M.scr_w(o, w * K)
	var r := (0.9 + 1.1 * fl) * big * 0.8 * K
	M.sprite(S, w + Vector3(0, 0, 0.5), func(cv):
		_disc(cv, sp, r * 1.6, Color(1.0, 0.62, 0.2, 0.55))
		_disc(cv, sp, r, Color(1.0, 0.88, 0.5, 0.95))
		_disc(cv, sp, r * 0.45, Color(1, 1, 0.9, 1.0)), 5.0)


## Breech / gas puff above a gun (reads from every facing, even when the muzzle is hidden behind a pod).
static func _puff(S: Array, G: Dictionary, p: Vector3, k: float) -> void:
	if k <= 0.0:
		return
	var w := M.wm(G, p)
	var o: Vector2 = G.o
	var sp := M.scr_w(o, w * K)
	M.sprite(S, w + Vector3(0, 0, 0.6), func(cv):
		_disc(cv, sp + Vector2(0, -2.0 * (1.0 - k)) * K, (1.2 + 1.6 * (1.0 - k)) * K, Color(0.78, 0.78, 0.74, 0.35 + 0.45 * k)), 5.0)


static func _disc(cv, c: Vector2, r: float, col: Color) -> void:
	var ri := int(ceil(r))
	for yy in range(-ri, ri + 1):
		for xx in range(-ri, ri + 1):
			if xx * xx + yy * yy <= r * r:
				cv.px(int(c.x) + xx, int(c.y) + yy, col)


## Picket (anti-infantry): L 7.62 MG RWS; M 12.7 HMG + 40 mm AGL; H twin 12.7 + AGL in a bigger cupola.
static func _picket(S: Array, TT: Dictionary, hk: String, a: Dictionary) -> void:
	var k := {"L": 1.4, "M": 1.6, "H": 1.9}[hk] as float
	_rws(S, TT, k, a)
	var rec := f(a, "rec") * 0.05 * k
	var G := M.sub(TT, Vector3(0.1 * k, 0.0, 0.3 * k), 0.0, f(a, "elev"))
	var fl := f(a, "flash")
	var aux := String(a.get("shot", "main")) == "aux"
	match hk:
		"L":
			_barrel(S, G, -0.1 * k, 0.85 * k, 0.0, 0.02 * k, 0.03 * k, rec)
			_ammo(S, TT, k, -0.3 * k)
			_flash(S, G, Vector3(0.87 * k, 0, 0.02 * k), fl, 0.8)
		"M":
			_barrel(S, G, -0.05 * k, 0.85 * k, 0.06 * k, 0.02 * k, 0.035 * k, rec)
			_agl(S, G, k, -0.18 * k, rec)
			_ammo(S, TT, k, -0.33 * k)
			_flash(S, G, Vector3(0.6 * k, -0.18 * k, -0.02 * k) if aux else Vector3(0.87 * k, 0.06 * k, 0.02 * k), fl, 1.0)
		_:
			for y: float in [-0.1, 0.1]:
				_barrel(S, G, -0.05 * k, 0.85 * k, y * k, 0.03 * k, 0.03 * k, rec)
			_agl(S, G, k, 0.3 * k, rec)
			_ammo(S, TT, k, -0.33 * k)
			_flash(S, G, Vector3(0.6 * k, 0.3 * k, -0.02 * k) if aux else Vector3(0.87 * k, 0.0, 0.03 * k), fl, 1.2)


static func _agl(S: Array, G: Dictionary, k: float, y: float, rec: float) -> void:
	var pt := M.part(S, 2, 0.01)
	L.bx(pt, G, -0.15 * k, 0.32 * k, y - 0.07 * k, y + 0.07 * k, -0.12 * k, 0.04 * k, L.rp(PLATE_D))
	L.cylf(pt, G, 0.3 * k - rec, 0.58 * k - rec, 0.045 * k, -0.04 * k, L.rp(DARK), 8, {}, -1.0, y)
	L.cylz(pt, G, 0.02 * k, y, -0.28 * k, -0.12 * k, 0.09 * k, L.rp(Color8(80, 84, 60)), 10)       # ammo drum


static func _ammo(S: Array, TT: Dictionary, k: float, y: float) -> void:
	var pt := M.part(S, 2, 0.01)
	L.bx(pt, TT, -0.2 * k, 0.05 * k, y - 0.06 * k, y + 0.04 * k, 0.12 * k, 0.3 * k, L.rp(Color8(82, 88, 62)))


## Skyward (anti-air): L gun RWS + EW panel pod; M 4-cell interceptor pod that erects on brace + gun;
## H rotating radar panel + 8-cell long-range launcher + gun.
static func _skyward(S: Array, TT: Dictionary, hk: String, a: Dictionary) -> void:
	var k := {"L": 1.4, "M": 1.6, "H": 1.9}[hk] as float
	var brace := f(a, "brace")
	var fl := f(a, "flash")
	var aux := String(a.get("shot", "main")) == "aux"
	var rec := f(a, "rec") * 0.04 * k
	match hk:
		"L":
			# gun RWS + a big Dedrone-class EW panel array on a mast (the L Skyward's signature silhouette)
			_rws(S, TT, 1.2, a)
			var G := M.sub(TT, Vector3(0.12, 0.0, 0.36), 0.0, f(a, "elev") + 0.35 * brace)
			_barrel(S, G, -0.1, 0.95, 0.0, 0.02, 0.045, rec)
			_flash(S, G, Vector3(0.98, 0, 0.02), fl, 0.9)
			var pt := M.part(S, 2, 0.02)
			var ez := 0.75 + 0.3 * brace
			L.rod(pt, TT, Vector3(-0.3, -0.05, 0.4), Vector3(-0.3, -0.05, ez), 0.04, L.rp(PLATE_D))
			var E := M.sub(TT, Vector3(-0.3, -0.05, ez), f(a, "scan") * TAU)
			L.bx(pt, E, -0.06, 0.06, -0.42, 0.42, 0.0, 0.34, L.rp(Color8(206, 210, 200)))
			for i in 4:
				M.dline(pt, E, Vector3(0.062, -0.33 + i * 0.22, 0.04), Vector3(0.062, -0.33 + i * 0.22, 0.3), DARK, Vector3(1, 0, 0))
			M.dpx(pt, E, Vector3(0.063, 0.0, 0.17), OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK, Vector3(1, 0, 0))
		"M":
			_rws(S, TT, 1.2, a)
			var G := M.sub(TT, Vector3(0.12, 0.25, 0.36), 0.0, f(a, "elev") + 0.3 * brace)
			_barrel(S, G, -0.1, 0.9, 0.0, 0.0, 0.04, rec)
			# interceptor pod: 2x2 canisters on an arm; erects ~50 deg on brace
			var P0 := M.sub(TT, Vector3(-0.35, -0.2, 0.45), 0.0, 0.15 + 0.75 * brace)
			_pod(S, P0, 2, 2, 0.16, 1.15, Color8(168, 176, 158))
			_flash(S, G, Vector3(0.92, 0, 0), fl if aux else 0.0, 0.9)
			_flash(S, P0, Vector3(1.2, 0.0, 0.16), fl if not aux else 0.0, 1.5)
			_puff(S, G, Vector3(0.0, 0.0, 0.3), f(a, "rec") if aux else 0.0)
		_:
			_rws(S, TT, 1.4, a)
			var G := M.sub(TT, Vector3(0.15, 0.32, 0.4), 0.0, f(a, "elev") + 0.3 * brace)
			_barrel(S, G, -0.1, 1.1, 0.0, 0.0, 0.05, rec)
			var P0 := M.sub(TT, Vector3(-0.6, -0.15, 0.55), 0.0, 0.1 + 0.65 * brace)
			_pod(S, P0, 4, 2, 0.17, 1.55, Color8(168, 176, 158))
			# rotating AESA panel on a mast, rises on brace, turns with scan
			var pt := M.part(S, 3)
			var rz := 0.75 + 0.6 * brace
			L.rod(pt, TT, Vector3(-1.1, 0.35, 0.4), Vector3(-1.1, 0.35, rz), 0.05, L.rp(PLATE_D))
			var R := M.sub(TT, Vector3(-1.1, 0.35, rz), f(a, "scan") * TAU, 0.0)
			M.face(pt, R, [Vector3(0.06, -0.45, 0.0), Vector3(0.06, 0.45, 0.0), Vector3(0.02, 0.4, 0.55), Vector3(0.02, -0.4, 0.55)], Vector3(-1, 0, 0.2), L.rp(Color8(210, 214, 206)))
			M.face(pt, R, [Vector3(-0.04, -0.45, 0.0), Vector3(-0.04, 0.45, 0.0), Vector3(-0.08, 0.4, 0.55), Vector3(-0.08, -0.4, 0.55)], Vector3(1, 0, 0.2), L.rp(PLATE_D))
			for i in 4:
				M.dline(pt, R, Vector3(0.065, -0.36 + i * 0.24, 0.05), Vector3(0.025, -0.33 + i * 0.22, 0.5), Color8(150, 156, 150), Vector3(1, 0, 0.1))
			M.dpx(pt, R, Vector3(0.07, 0.0, 0.3), OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK, Vector3(1, 0, 0))
			_flash(S, G, Vector3(1.12, 0, 0), fl if aux else 0.0, 1.0)
			_flash(S, P0, Vector3(1.6, 0.0, 0.17), fl if not aux else 0.0, 1.8)
			_puff(S, G, Vector3(0.0, 0.0, 0.35), f(a, "rec") if aux else 0.0)


## Missile pod: cols x rows canisters of radius r, length ln, on its own frame P (front caps dark with a ring).
static func _pod(S: Array, P: Dictionary, cols: int, rows: int, r: float, ln: float, col: Color) -> void:
	var pt := M.part(S, 2, 0.03)
	var w := cols * r * 2.0
	var hh := rows * r * 2.0
	L.bx(pt, P, -0.05, ln, -w * 0.5 - 0.03, w * 0.5 + 0.03, -0.03, hh + 0.03, L.rp(col), Vector3(0.0, 0.0, 0.0))
	for c in cols:
		for rr in rows:
			var y := -w * 0.5 + r + c * r * 2.0
			var z := r + rr * r * 2.0
			M.dpoly(pt, P, _circ(ln + 0.004, y, z, r * 0.78, 8), DARK, Vector3(1, 0, 0))
			M.dpx(pt, P, Vector3(ln + 0.006, y, z), Color8(160, 60, 50), Vector3(1, 0, 0))
	M.dline(pt, P, Vector3(0.0, -w * 0.5 - 0.035, hh * 0.5), Vector3(ln, -w * 0.5 - 0.035, hh * 0.5), Color8(150, 154, 146), Vector3(0, -1, 0))
	M.dpoly(pt, P, [Vector3(0.1, w * 0.5 + 0.035, 0.05), Vector3(0.4, w * 0.5 + 0.035, 0.05), Vector3(0.4, w * 0.5 + 0.035, hh - 0.05), Vector3(0.1, w * 0.5 + 0.035, hh - 0.05)], TEAM, Vector3(0, 1, 0), true)


static func U_circ(ff: float, y: float, z: float, r: float, n: int) -> Array:
	return _circ(ff, y, z, r, n)


static func _circ(ff: float, y: float, z: float, r: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		var t := TAU * i / n
		out.append(Vector3(ff, y + cos(t) * r, z + sin(t) * r))
	return out


## Breaker (anti-armor): L twin ATGM launcher on an elevating arm (fires braced); M 30 mm turret + ATGM box;
## H 50 mm turret, long barrel with bore evacuator + twin ATGM pods.
static func _breaker(S: Array, TT: Dictionary, hk: String, a: Dictionary) -> void:
	var brace := f(a, "brace")
	var fl := f(a, "flash")
	var aux := String(a.get("shot", "main")) == "aux"
	match hk:
		"L":
			# twin ATGM tubes on an elevating arm (Javelin-on-THeMIS style); arm rises on brace
			var pt := M.part(S, 2)
			L.cylz(pt, TT, 0.0, 0.0, -0.02, 0.1, 0.38, L.rp(PLATE_D), 12)
			L.bx(pt, TT, -0.38, 0.2, -0.26, 0.26, 0.1, 0.34, L.rp(PLATE), Vector3(0.06, 0.06, 0.05))
			var A := M.sub(TT, Vector3(-0.12, 0.0, 0.34 + 0.34 * brace), 0.0, f(a, "elev") + 0.14 * brace)
			L.rod(pt, TT, Vector3(-0.12, 0.0, 0.26), Vector3(-0.12, 0.0, 0.34 + 0.34 * brace), 0.07, L.rp(PLATE_D))
			for s: float in [-1.0, 1.0]:
				var P0 := M.sub(A, Vector3(-0.5, s * 0.27, 0.0))
				_tube(S, P0, 1.55, 0.13, Color8(156, 152, 108))
			var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
			L.bx(pt, A, 0.05, 0.36, -0.08, 0.08, 0.08, 0.26, L.rp(DARK))
			M.dpx(pt, A, Vector3(0.365, 0.0, 0.17), op, Vector3(1, 0, 0))
			_flash(S, A, Vector3(1.1, 0.27, 0.0), fl, 1.4)
		"M":
			_turret(S, TT, 1.0, a)
			var G := M.sub(TT, Vector3(0.45, 0.0, 0.42), 0.0, f(a, "elev"))
			_barrel(S, G, 0.0, 1.95, 0.0, 0.0, 0.075, f(a, "rec") * 0.22)
			var P0 := M.sub(TT, Vector3(-0.4, 0.62, 0.35), 0.0, 0.05 + 0.25 * brace)
			_pod(S, P0, 1, 2, 0.13, 1.05, Color8(98, 104, 82))
			_flash(S, G, Vector3(1.98 - f(a, "rec") * 0.22, 0, 0), fl if aux else 0.0, 1.2)
			_flash(S, P0, Vector3(1.1, 0, 0.13), fl if not aux else 0.0, 1.5)
		_:
			_turret(S, TT, 1.2, a)
			var G := M.sub(TT, Vector3(0.6, 0.0, 0.5), 0.0, f(a, "elev"))
			# 30 mm (THeMIS R400S-class weight budget, research R2b) + twin 2-round ATGM pods; no tank gun
			var rec := f(a, "rec") * 0.22
			_barrel(S, G, 0.0, 2.0, 0.0, 0.0, 0.07, rec)
			var pt := M.part(S, 2, 0.02)
			L.cylf(pt, G, 1.0 - rec, 1.25 - rec, 0.095, 0.0, L.rp(Color8(44, 46, 46)), 10)     # muzzle brake housing
			for s: float in [-1.0, 1.0]:
				var P0 := M.sub(TT, Vector3(-0.55, s * 0.82, 0.4), 0.0, 0.05 + 0.3 * brace)
				_pod(S, P0, 1, 2, 0.15, 1.15, Color8(98, 104, 82))
			_flash(S, G, Vector3(2.02 - rec, 0, 0), fl if aux else 0.0, 1.3)
			_flash(S, M.sub(TT, Vector3(-0.55, 0.82, 0.4), 0.0, 0.05 + 0.3 * brace), Vector3(1.2, 0, 0.15), fl if not aux else 0.0, 1.7)


## Low angular unmanned turret (sloped faces, gunmetal plates, sight head, glow seam).
static func _turret(S: Array, TT: Dictionary, k: float, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	L.cylz(pt, TT, 0.0, 0.0, -0.02, 0.12, 0.75 * k, L.rp(PLATE_D), 14)
	var secs := [
		[-0.9 * k, PackedVector2Array([Vector2(-0.55 * k, 0.1), Vector2(0.55 * k, 0.1), Vector2(0.42 * k, 0.5 * k), Vector2(-0.42 * k, 0.5 * k)])],
		[-0.5 * k, PackedVector2Array([Vector2(-0.8 * k, 0.1), Vector2(0.8 * k, 0.1), Vector2(0.62 * k, 0.58 * k), Vector2(-0.62 * k, 0.58 * k)])],
		[0.55 * k, PackedVector2Array([Vector2(-0.72 * k, 0.1), Vector2(0.72 * k, 0.1), Vector2(0.5 * k, 0.55 * k), Vector2(-0.5 * k, 0.55 * k)])],
		[0.85 * k, PackedVector2Array([Vector2(-0.4 * k, 0.12), Vector2(0.4 * k, 0.12), Vector2(0.3 * k, 0.42 * k), Vector2(-0.3 * k, 0.42 * k)])],
	]
	M.loft(pt, TT, secs, L.rp(PLATE))
	var op := OPT_AUTO if f(a, "jam") > 0.0 else OPT_OK
	var sp := M.part(S, 2, 0.02)
	L.bx(sp, TT, 0.05 * k, 0.35 * k, -0.6 * k, -0.36 * k, 0.55 * k, 0.78 * k, L.rp(DARK), Vector3(0.04, 0, 0.01))
	M.dpx(sp, TT, Vector3(0.355 * k, -0.48 * k, 0.68 * k), op, Vector3(1, 0, 0))
	M.dpx(sp, TT, Vector3(0.355 * k, -0.42 * k, 0.66 * k), op, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.dline(sp, TT, Vector3(-0.85 * k, s * 0.56 * k, 0.35 * k), Vector3(0.5 * k, s * 0.66 * k, 0.35 * k), GLOW, Vector3(0, s, 0.3))
	M.dpoly(sp, TT, [Vector3(-0.8 * k, -0.25 * k, 0.505 * k), Vector3(-0.5 * k, -0.25 * k, 0.585 * k), Vector3(-0.5 * k, 0.25 * k, 0.585 * k), Vector3(-0.8 * k, 0.25 * k, 0.505 * k)], TEAM, Vector3(0, 0, 1), true)


static func _tube(S: Array, P: Dictionary, ln: float, r: float, col: Color) -> void:
	var pt := M.part(S, 2, 0.03)
	L.cylf(pt, P, 0.0, ln, r, 0.0, L.rp(col), 10)
	M.dpoly(pt, P, _circ(ln + 0.004, 0.0, 0.0, r * 0.8, 8), DARK, Vector3(1, 0, 0))
	L.cylf(pt, P, 0.15, 0.3, r * 1.12, 0.0, L.rp(PLATE_D), 10)


# ------------------------------------------------------------------ tier-3 kits (rendered as overlay layers)
## Armor T3: L - smoke/decoy launcher clusters on the bow corners; M/H - hard-kill APS (four AESA tiles on the
## hull corners + two launcher cubes on the turret flanks / deck).
static func _armor_kit(S: Array, B: Dictionary, h: Dictionary, hk: String) -> void:
	# Armor T3 (spec 3b): reads at game scale through colour as well as shape (re-review blocker #2).
	# All hulls: sand-coloured explosive-reactive tiles along the skirts and on the bow (ERA tiles are commonly a
	# different colour from the hull). M/H: hard-kill APS - four light-grey radar panels on the hull corners and two
	# sand launcher boxes on the deck (Trophy / Iron Fist layout, research R8). L: big sand smoke/decoy launcher
	# clusters on the bow corners + a decoy pod on the rear deck.
	var pt := M.part(S, 2, 0.05)
	var ln: float = h.len
	var top: float = h.top
	var y := float(h.hg) + float(h.tw) * 0.5 + 0.1
	var ERA := Color8(176, 160, 112)
	var ERA_D := Color8(120, 108, 74)
	var zs := {"L": [0.5, 0.86], "M": [0.55, 0.93], "H": [0.3, 1.02]}[hk] as Array
	var z0: float = float(zs[0]) + 0.08
	var z1: float = float(zs[1]) + 0.04
	var n := 4 if hk == "L" else 6
	for s: float in [-1.0, 1.0]:
		for i in n:
			var f0 := lerpf(-ln + 0.3, ln - 0.5, float(i) / n) + 0.04
			var f1 := lerpf(-ln + 0.3, ln - 0.5, float(i + 1) / n) - 0.04
			L.bx(pt, B, f0, f1, s * y - 0.07, s * y + 0.07, z0, z1, L.rp(ERA), Vector3(0.02, 0.02, 0.02))
			M.dline(pt, B, Vector3((f0 + f1) * 0.5, s * (y + 0.071), z0 + 0.05), Vector3((f0 + f1) * 0.5, s * (y + 0.071), z1 - 0.05), ERA_D, Vector3(0, s, 0))
	# bow tiles
	var bz := top - (0.15 if hk == "L" else 0.25)
	for i in 3:
		var yy := (i - 1) * (0.34 if hk == "L" else 0.6)
		L.bx(pt, B, ln - 0.45, ln - 0.12, yy - 0.15, yy + 0.15, bz - 0.12, bz + 0.06, L.rp(ERA), Vector3(0.05, 0.0, 0.02))
	if hk == "L":
		for s: float in [-1.0, 1.0]:
			var D0 := M.sub(B, Vector3(ln - 0.5, s * 0.52, 0.95), s * 0.55, 0.55)
			L.bx(pt, D0, -0.06, 0.06, -0.24, 0.24, -0.14, 0.14, L.rp(ERA))
			for i in 4:
				var yy := -0.14 + (i % 2) * 0.28
				var zz := -0.07 + (i / 2) * 0.14
				L.cylf(pt, D0, 0.0, 0.36, 0.07, zz, L.rp(ERA), 8, {}, -1.0, yy)
				M.dpoly(pt, D0, _circ(0.365, yy, zz, 0.05, 6), DARK, Vector3(1, 0, 0))
		L.bx(pt, B, -ln + 0.15, -ln + 0.8, -0.38, 0.38, top - 0.02, top + 0.3, L.rp(ERA), Vector3(0.04, 0.04, 0.03))
		for i in 3:
			M.dpoly(pt, B, _circ(-ln + 0.145, -0.22 + i * 0.22, top + 0.14, 0.075, 6).map(func(q): return Vector3(-ln + 0.145, q.y, q.z)), DARK, Vector3(-1, 0, 0))
		M.dpoly(pt, B, [Vector3(-ln + 0.2, -0.32, top + 0.305), Vector3(-ln + 0.75, -0.32, top + 0.305), Vector3(-ln + 0.75, 0.32, top + 0.305), Vector3(-ln + 0.2, 0.32, top + 0.305)], Color8(230, 140, 40), Vector3(0, 0, 1))
		return
	var k := 1.0 if hk == "M" else 1.25
	var PAN := Color8(200, 204, 196)
	for fs: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var ff := fs * (ln - 0.55)
			var yy := s * (y - 0.35)
			var P0 := M.sub(B, Vector3(ff, yy, top), atan2(s, fs))
			L.rod(pt, B, Vector3(ff, yy, top), Vector3(ff, yy, top + 0.3 * k), 0.04, L.rp(PLATE_D))
			L.bx(pt, P0, 0.0, 0.08, -0.28 * k, 0.28 * k, 0.3 * k, 0.72 * k, L.rp(PAN))
			M.dpoly(pt, P0, [Vector3(0.081, -0.22 * k, 0.36 * k), Vector3(0.081, 0.22 * k, 0.36 * k), Vector3(0.081, 0.22 * k, 0.66 * k), Vector3(0.081, -0.22 * k, 0.66 * k)], Color8(120, 150, 170), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, B, -0.75 * k, -0.15 * k, s * 0.6 * k - 0.2, s * 0.6 * k + 0.2, top, top + 0.42, L.rp(ERA), Vector3(0.05, 0.05, 0.05))
		for i in 2:
			M.dpoly(pt, B, _circ(-0.145 * k, s * 0.6 * k + (i - 0.5) * 0.18, top + 0.22, 0.07, 6).map(func(q): return Vector3(-0.145 * k, q.y, q.z)), DARK, Vector3(1, 0, 0))


## Weapon T3: picket - airburst AGL pod + fire-control laser box; skyward - compact laser turret on the deck
## [FUTURE]; breaker - 4-tube loitering munition canister pack on the rear deck.
static func _weapon_kit(S: Array, B: Dictionary, TT: Dictionary, h: Dictionary, hk: String, role: String, a: Dictionary) -> void:
	var ln: float = h.len
	var top: float = h.top
	var k := {"L": 1.45, "M": 1.5, "H": 1.75}[hk] as float
	match role:
		"picket":
			var G := M.sub(TT, Vector3(0.1 * k, 0.0, 0.3 * k), 0.0, f(a, "elev"))
			_agl(S, G, k * 1.05, -0.36 * k, f(a, "rec") * 0.04 * k)
			var pt := M.part(S, 2, 0.04)
			L.bx(pt, G, 0.0, 0.2 * k, 0.3 * k, 0.42 * k, 0.12 * k, 0.24 * k, L.rp(DARK))
			M.dpx(pt, G, Vector3(0.205 * k, 0.36 * k, 0.18 * k), Color8(240, 60, 60), Vector3(1, 0, 0))
			# airburst fire-control head on a short mast over the RWS (fuze-setting laser rangefinder): reads from every facing
			var mp := M.part(S, 3, 0.04)
			L.rod(mp, TT, Vector3(-0.05 * k, 0.0, 0.5 * k), Vector3(-0.05 * k, 0.0, 0.92 * k), 0.035 * k, L.rp(PLATE_D))
			L.bx(mp, TT, -0.24 * k, 0.14 * k, -0.17 * k, 0.17 * k, 0.92 * k, 1.12 * k, L.rp(Color8(214, 218, 208)), Vector3(0.02, 0.02, 0.02))
			L.cylf(mp, TT, 0.14 * k, 0.22 * k, 0.06 * k, 1.02 * k, L.rp(DARK), 10)
			M.dpx(mp, TT, Vector3(0.225 * k, 0.0, 1.02 * k), Color8(240, 60, 60), Vector3(1, 0, 0))
			M.dline(mp, TT, Vector3(-0.24 * k, -0.17 * k, 1.121 * k), Vector3(0.14 * k, -0.17 * k, 1.121 * k), Color8(80, 220, 240), Vector3(0, 0, 1))
		"skyward":
			var pt := M.part(S, 3, 0.04)
			var lf := -ln + 0.75 * k
			var ly := 0.0 if hk == "L" else (float(h.hg) - 0.35)
			L.cylz(pt, B, lf, ly, top, top + 0.36 * k, 0.26 * k, L.rp(PLATE_D), 12)
			var LT := M.sub(B, Vector3(lf, ly, top + 0.46 * k), f(a, "tyaw") * 0.7, f(a, "elev") + 0.25)
			L.bx(pt, LT, -0.28 * k, 0.26 * k, -0.22 * k, 0.22 * k, -0.12 * k, 0.2 * k, L.rp(Color8(222, 226, 218)), Vector3(0.04, 0.04, 0.03))
			for sy: float in [-0.23, 0.23]:      # radiator fins either side (high-energy laser cooling)
				L.bx(pt, LT, -0.24 * k, 0.1 * k, sy * k - 0.02 * k, sy * k + 0.02 * k, -0.08 * k, 0.16 * k, L.rp(Color8(80, 200, 230)))
			L.cylf(pt, LT, 0.26 * k, 0.4 * k, 0.13 * k, 0.04 * k, L.rp(DARK), 12)
			M.dpoly(pt, LT, _circ(0.405 * k, 0.0, 0.04 * k, 0.1 * k, 10), Color8(150, 230, 255), Vector3(1, 0, 0))
			if f(a, "flash") > 0.0:
				var w0 := M.wm(LT, Vector3(0.41 * k, 0, 0.04 * k))
				var w1 := M.wm(LT, Vector3(6.0, 0, 0.04 * k + 1.2))
				var o: Vector2 = B.o
				var p0 := M.scr_w(o, w0 * K)
				var p1 := M.scr_w(o, w1 * K)
				M.sprite(S, w0 + Vector3(0, 0, 1.0), func(cv):
					cv.line_v(p0, p1, Color(0.55, 0.95, 1.0, 0.9))
					cv.line_v(p0 + Vector2(0, 1), p1 + Vector2(0, 1), Color(0.3, 0.8, 1.0, 0.5))
					_disc(cv, p0, 2.0 * K, Color(0.8, 1.0, 1.0, 1.0)), 5.0)
		_:
			var P0 := M.sub(B, Vector3(-ln + 0.35 * k, 0.0, top + 0.05), 0.0, 0.55)
			_pod(S, P0, 2, 2, 0.12 * k, 0.75 * k, Color8(96, 102, 80))


# ------------------------------------------------------------------ effects
static func _fire(S: Array, B: Dictionary, h: Dictionary, burn: float, wreck: bool) -> void:
	var o: Vector2 = B.o
	var top: float = h.top
	var ln: float = h.len
	var pts: Array = [Vector3(-ln * 0.4, 0.1, top + 0.1), Vector3(ln * 0.2, -0.2, top + 0.05), Vector3(-ln * 0.1, 0.3, top + 0.2)]
	var ph := burn
	var k := ln / 1.25
	for i in pts.size():
		var w := M.wm(B, pts[i])
		var sp := M.scr_w(o, w * K)
		var amp := (0.4 + 0.6 * clampf(burn * 2.0 - i * 0.3, 0.0, 1.0)) if not wreck else 0.25
		var flick := 0.75 + 0.25 * sin(ph * TAU * 3.0 + i * 2.1)
		M.sprite(S, w + Vector3(0, 0, 0.6), func(cv):
			var r := (2.0 + 2.4 * amp * flick) * minf(2.2, 0.7 + k * 0.35) * K
			if not wreck:
				_disc(cv, sp + Vector2(0, -r * 0.8), r * 1.3, Color(0.2, 0.2, 0.2, 0.45))
				_disc(cv, sp, r, Color(1.0, 0.45, 0.12, 0.85))
				_disc(cv, sp + Vector2(0, r * 0.2), r * 0.55, Color(1.0, 0.85, 0.35, 0.95))
			else:
				_disc(cv, sp + Vector2(0, -r * 0.6), r * 1.1, Color(0.25, 0.25, 0.24, 0.35)), 5.0)
	# scorch: darken via decals over the hull roof
	var pt := M.part(S, 3, 0.1)
	M.dpoly(pt, B, [Vector3(-ln * 0.7, -0.5, top + 0.01), Vector3(ln * 0.5, -0.3, top + 0.01), Vector3(ln * 0.3, 0.5, top + 0.01), Vector3(-ln * 0.5, 0.45, top + 0.01)],
		Color(0.08, 0.07, 0.06, 0.55 + 0.35 * (1.0 if wreck else burn)), Vector3(0, 0, 1))


static func _dust(S: Array, T: Dictionary, h: Dictionary, d: float) -> void:
	var o: Vector2 = T.o
	var ln: float = h.len
	for i in 4:
		var back := -ln - 0.4 - i * 0.55 * (0.5 + d)
		for s: float in [-1.0, 1.0]:
			var w := M.wm(T, Vector3(back, s * float(h.hg), 0.25 + i * 0.12))
			var sp := M.scr_w(o, w * K)
			var r := (2.0 + i * 1.3) * (0.6 + d) * (ln / 1.25 * 0.4 + 0.6) * K
			var al := 0.5 * (1.0 - i / 4.0)
			M.sprite(S, w, func(cv):
				_disc(cv, sp, r, Color(0.62, 0.56, 0.44, al)), 0.5)
	# speed streaks
	var pt := M.part(S, 3)
	for s: float in [-1.0, 0.0, 1.0]:
		M.dline(pt, T, Vector3(-ln - 0.2, s * float(h.hg) * 0.8, float(h.top) * 0.7), Vector3(-ln - 0.2 - 1.6 * d, s * float(h.hg) * 0.8, float(h.top) * 0.7), Color(0.9, 0.96, 1.0, 0.5), Vector3.ZERO)


## Repair / rearm in bay: rear battery cassette slides out, ammo cassette lid open, sparks from the welder.
static func _service(S: Array, B: Dictionary, h: Dictionary, a: Dictionary) -> void:
	var ln: float = h.len
	var top: float = h.top
	var k := ln / 1.25
	var hx := f(a, "hatch")
	var pt := M.part(S, 2, 0.06)
	var cf := -ln - 0.05 - 0.5 * k * hx
	L.bx(pt, B, cf - 0.35 * k, cf, -0.28 * k, 0.28 * k, 0.5, 0.5 + 0.28 * k, L.rp(Color8(60, 64, 60)), Vector3(0.02, 0.02, 0.02))
	M.dline(pt, B, Vector3(cf - 0.3 * k, -0.2 * k, 0.5 + 0.285 * k), Vector3(cf - 0.05, -0.2 * k, 0.5 + 0.285 * k), Color8(240, 200, 60), Vector3(0, 0, 1))
	var lid := M.sub(B, Vector3(ln * 0.1, float(h.hg) * 0.6, top), 0.0, 0.0, -1.1 * hx)
	L.bx(pt, lid, -0.25 * k, 0.25 * k, 0.0, 0.3 * k, 0.0, 0.04, L.rp(PLATE))
	var sp := f(a, "spark")
	if sp > 0.0:
		var o: Vector2 = B.o
		var w := M.wm(B, Vector3(0.0, float(h.hg) + 0.4, top * 0.7))
		var c := M.scr_w(o, w * K)
		M.sprite(S, w, func(cv):
			for i in 7:
				var t := sp * TAU + i * 0.9
				var d := (2.0 + fmod(i * 1.7 + sp * 9.0, 5.0)) * K
				cv.px(int(c.x + cos(t) * d), int(c.y + sin(t) * d * 0.6 - 1), Color(1.0, 0.9, 0.5, 1.0))
			_disc(cv, c, 1.5 * K, Color(0.8, 0.95, 1.0, 1.0)), 5.0)


## Picket deploy: four outrigger legs fold down from the skirts to the ground (spec 5a "Picket: stabilizers drop").
static func _stabilizers(S: Array, B: Dictionary, h: Dictionary, brace: float) -> void:
	var pt := M.part(S, 1, 0.08)
	var ln: float = h.len
	var y := float(h.hg) + float(h.tw) * 0.5 + 0.06
	var z0: float = float(h.th) * 0.75
	var leg: float = float(h.th) * 0.95
	var an := brace * PI * 0.42
	for fs: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var root := Vector3(fs * (ln - 0.25), s * y, z0)
			var foot := root + Vector3(-fs * cos(an) * leg * 0.35, s * (0.12 + 0.25 * sin(an)), -sin(an) * leg)
			if brace <= 0.0:
				foot = root + Vector3(-fs * leg * 0.6, s * 0.02, 0.0)
			L.beam(pt, B, root, foot, 0.09, 0.09, L.rp(PLATE_D))
			if brace > 0.6:
				L.bx(pt, B, foot.x - 0.12, foot.x + 0.12, foot.y - 0.1, foot.y + 0.1, maxf(0.0, foot.z - 0.03), maxf(0.04, foot.z + 0.03), L.rp(Color8(150, 154, 146)))
			M.dpx(pt, B, root, BODY_D, Vector3(0, s, 0))
