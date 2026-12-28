## JUGGERNAUT - Human A hexapod siege walker (proposal, 2026-12-09). Replaces the four-legged Heavy Battle Mech
## (a_g71_heavy_mech) in the same slot and the same footprint, so the Anvil Dropship still carries it on its mech clamps.
##
## Look: grounded military plating and hydraulics + a sleek near-future silhouette with sensor strips + a crab-like
## carapace. Six crab legs arch up above the body and down to splayed three-toe pads with a ground spike; they walk
## in an alternating tripod (three feet always down). Two crew sit in the armoured head pod at the front.
## Weapons: twin heavy cannon turret, CIWS point defence, pop-up flank missile pods, a machine gun on each front leg,
## smoke dischargers and reactive armour tiles. Modes: siege brace (body drops, legs spread, spikes driven in), crouch
## for Anvil pickup (legs folded in tight, body grabbed at the same height as the old mech), crush (stomp).
##
## Pose keys (all optional): gait 0..1 (walk phase), brace 0..1, crouch 0..1, scan (turret yaw), elev, fire 0..1,
## barrel 0/1/2 (left/right/both), ciws 0..1, pods 0..1, pod_fire 0..1, mg 0..1, smoke 0..1, era 0..1 (a tile fires),
## stomp 0..1 (front-right foot crushing), dmg 1/2, lights 0..1, wreck 1, board 0..1 (squat + rear airstair),
## ml_fire 0..1, ml_load 0..1 (the two turret-side launchers: salvo / auto-reload progress, default full).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const HULL := Color8(104, 112, 102)     # Human A grey-green, a touch lighter than the Anvil for the big carapace
const HULL_D := Color8(74, 80, 78)
const PLATE := Color8(118, 124, 114)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const HOLE := Color8(24, 26, 26)
const SEAM := Color8(60, 66, 64)
const RIVET := Color8(140, 146, 134)
const HAZ := Color8(214, 168, 58)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const RED := Color8(196, 52, 48)
const WHITE := Color8(226, 226, 216)
const STENCIL := Color8(206, 206, 194)
const GLOW := Color8(128, 222, 255)     # near-future sensor strips
const GLOW_D := Color8(70, 150, 190)
const VISOR := Color8(58, 104, 124)
const VISOR_HI := Color8(176, 220, 230)
const RAM := Color8(170, 172, 164)      # polished hydraulic rods
const CABLE := Color8(36, 38, 38)
const DIRT := Color8(112, 94, 66)
const TEAMG := Color8(152, 152, 152)

const C := Vector3(0.0, 0.0, 3.3)       # body pivot
const ZB := 2.7                         # standing: carapace underside
const L1 := 2.55                        # femur (hip to knee)
const L2 := 3.25                        # tibia (knee to ankle)
const ANK := 0.55                       # ankle joint height above the pad
## Legs: [hip f, hip r, foot f, foot r]; r is for the left side (+), mirrored on the right.
const LEGS := [[1.45, 1.5, 3.15, 3.35], [0.0, 1.62, 0.25, 3.85], [-1.45, 1.5, -2.95, 3.35]]
const STRIDE := 1.25
const SWING := 0.75


static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


## The body pose for pose a: lift / roll / pitch about C.
static func body_pose(a: Dictionary) -> Dictionary:
	var g := f(a, "gait", -1.0)
	var b := {"lift": 0.25, "roll": 0.0, "pitch": 0.0}   # standing: belly 2.95 m up
	if g >= 0.0:   # tripod walk: the body rides highest mid-stance and leans onto the tripod that is down
		b.lift = 0.07 * cos(TAU * 2.0 * g)
		b.roll = 0.025 * sin(TAU * g)
		b.pitch = 0.012 * sin(TAU * 2.0 * g)
	b.lift += -0.75 * f(a, "brace") - 0.75 * f(a, "crouch") - 2.0 * f(a, "board")   # crouch: belly 2.2 m (old mech's clamp line); board: belly 0.95 m, hatch reaches the ground
	b.pitch += -0.025 * f(a, "fire") * (1.0 - f(a, "brace"))   # recoil rocks the body back unless braced
	if f(a, "wreck") > 0.0:
		b.lift = -2.15
		b.roll = 0.12
		b.pitch = -0.08
	return b


## Foot (pad centre on the ground) for leg i on side s.
static func foot(a: Dictionary, i: int, s: float) -> Vector3:
	var lg: Array = LEGS[i]
	var p := Vector3(float(lg[2]), s * float(lg[3]), 0.0)
	var br := f(a, "brace")
	if br > 0.0:   # spread wider and plant
		p += Vector3(signf(p.x) * 0.35 if absf(p.x) > 0.5 else 0.0, s * 0.45, 0.0) * br
	var cr := f(a, "crouch")
	if cr > 0.0:   # fold in tight under the body for the Anvil's clamps
		p = p.lerp(Vector3(float(lg[0]) * 1.15, s * 2.05, 0.0), cr)
	var bd := f(a, "board")
	if bd > 0.0:   # squat: feet slide out a little so the knees rise high and the body sinks between them
		p += Vector3(signf(p.x) * 0.25 if absf(p.x) > 0.5 else 0.0, s * 0.35, 0.0) * bd
	var g := f(a, "gait", -1.0)
	if g >= 0.0:
		var grp := (i + (0 if s > 0.0 else 1)) % 2   # alternating tripod: L-front, R-mid, L-rear vs the other three
		p += V._step(g + 0.5 * grp, 0.5, STRIDE, SWING)
	if f(a, "stomp") > 0.0 and i == 0 and s < 0.0:
		p.z += 1.7 * sin(PI * clampf(f(a, "stomp"), 0.0, 1.0)) + (1.2 - 0.95 * clampf(f(a, "stomp") * 2.0 - 1.0, 0.0, 1.0)) * float(f(a, "stomp") > 0.5)
	if f(a, "wreck") > 0.0:
		p = Vector3(p.x * 1.08, p.y * (1.25 if i != 1 or s > 0.0 else 0.8), 0.0)
	return p


static func juggernaut(S: Array, T: Dictionary, a := {}) -> void:
	var b := body_pose(a)
	var Tb: Dictionary = V._piv(T, C, 0.0, float(b.pitch), float(b.roll), float(b.lift))
	var asm := int(f(a, "asm", 9.0))   # R&D hangar assembly: 1 hull only, 2 + front / middle legs, 3 + all legs, 4+ complete
	for i in 3:
		for s: float in [-1.0, 1.0]:
			if asm >= 3 or (asm == 2 and i < 2):
				_leg(S, T, a, b, i, s)
	_carapace(S, Tb, a)
	_head(S, Tb, a)
	if asm < 4:
		return
	_pods(S, Tb, a)
	_turret(S, Tb, a)
	_hatch(S, Tb, a, b)
	if f(a, "dmg") > 0.0 or f(a, "wreck") > 0.0:
		_damage(S, Tb, a)
	if f(a, "brace") > 0.5 or f(a, "stomp") > 0.0:
		_ground_fx(S, T, a)


# ------------------------------------------------------------------ legs
static func _leg(S: Array, T: Dictionary, a: Dictionary, b: Dictionary, i: int, s: float) -> void:
	var lg: Array = LEGS[i]
	var hip_l := Vector3(float(lg[0]), s * float(lg[1]), 3.05)
	var hip: Vector3 = V._hp(b, C, hip_l)
	var ft := foot(a, i, s)
	var ank := ft + Vector3(0, 0, ANK)
	var out := Vector3(signf(ft.x - hip.x) * 0.25 if i != 1 else 0.0, s, 0.0)
	var knee: Vector3 = V._ik(hip, ank, L1, L2, (out.normalized() * 0.9 + Vector3(0, 0, 1.0)))
	var wr := f(a, "wreck") > 0.0
	if wr and i == 1 and s < 0.0:   # one leg sheared off at the knee
		knee = hip + (knee - hip) * 0.6
	var pt := M.part(S, 1.0 + 0.02 * i)
	var sk: Array = L.rp(HULL)
	var dk: Array = L.rp(HULL_D)
	# coxa: the yaw bearing on the carapace side and the hip clevis
	var cx := hip + Vector3(0, s * 0.28, 0)
	L.cylz(pt, T, hip.x, hip.y + s * 0.05, hip.z - 0.42, hip.z + 0.34, 0.46, L.rp(STEEL_D), 10)
	L.cylz(pt, T, hip.x, hip.y + s * 0.05, hip.z + 0.34, hip.z + 0.44, 0.36, dk, 10)
	M.dline(pt, T, hip + Vector3(-0.42, s * 0.5, -0.1), hip + Vector3(0.42, s * 0.5, -0.1), HAZ, Vector3(0, s, 0))
	# femur: twin side plates (an open girder) round a dark core, armour cap on top, an exposed ram outboard
	var fd := (knee - cx).normalized()
	var fl := cx.distance_to(knee)
	var fs := fd.cross(Vector3(0, 0, 1)).normalized()   # sideways across the leg
	if fs.length() < 0.1:
		fs = Vector3(0, 1, 0)
	var fu := fs.cross(fd).normalized()                 # up off the femur
	if fu.z < 0.0:
		fu = -fu
	M.cyl(pt, T, (cx + knee) * 0.5, fd, 0.3, fl * 0.5, 6, L.rp(DARK), {}, PI / 6)   # core spar
	for sp: float in [-1.0, 1.0]:   # the two side plates, deeper at the hip
		var o := fs * sp * 0.3
		L.beam(pt, T, cx + o, knee + o, 0.1, 0.8, sk)
		M.dline(pt, T, cx.lerp(knee, 0.15) + o * 1.18 + fu * 0.28, cx.lerp(knee, 0.85) + o * 1.18 + fu * 0.24, SEAM, fs * sp)
		for k in 4:   # lightening holes
			M.dpx(pt, T, cx.lerp(knee, 0.22 + k * 0.17) + o * 1.18, HOLE, fs * sp)
	L.beam(pt, T, cx.lerp(knee, 0.1) + fu * 0.42, cx.lerp(knee, 0.82) + fu * 0.4, 0.74, 0.14, L.rp(PLATE))   # top armour cap
	for k in 5:
		M.dpx(pt, T, cx.lerp(knee, 0.16 + k * 0.15) + fu * 0.5, RIVET, fu)
	M.dline(pt, T, cx.lerp(knee, 0.2) + fu * 0.5 + fs * 0.3, cx.lerp(knee, 0.7) + fu * 0.49 + fs * 0.3, GLOW_D, fu)   # sensor strip on the cap
	var side := Vector3(0, s, 0)
	var ro := side * 0.55   # the lift ram rides outboard of the femur, so it reads from every facing
	var r0 := cx + ro + Vector3(0, 0, -0.35)
	var r1 := cx.lerp(knee, 0.58) + ro + Vector3(0, 0, -0.1)
	var r2 := knee + ro * 0.75 + Vector3(0, 0, -0.15)
	L.rod(pt, T, r0, r1, 0.16, L.rp(STEEL_D), 6)   # ram barrel
	L.rod(pt, T, r1, r2, 0.085, L.rp(RAM), 6)      # polished rod
	L.cylz(pt, T, r1.x, r1.y, r1.z - 0.08, r1.z + 0.08, 0.2, L.rp(DARK), 6)   # gland
	L.rod(pt, T, cx - ro * 0.4 + Vector3(0, 0, -0.42), knee - ro * 0.4 + Vector3(0, 0, -0.42), 0.05, L.rp(CABLE), 4)   # cable loom underneath
	for k in 3:
		var cp := cx.lerp(knee, 0.25 + k * 0.25) - ro * 0.4 + Vector3(0, 0, -0.42)
		L.cylz(pt, T, cp.x, cp.y, cp.z - 0.07, cp.z + 0.07, 0.09, L.rp(STEEL_D), 5)   # cable clamps
	# knee: a hinge drum with side plates and a bearing cap
	var kax := fs
	M.cyl(pt, T, knee, kax, 0.52, 0.46, 12, L.rp(STEEL_D), {}, PI / 12)
	M.cyl(pt, T, knee, kax, 0.3, 0.54, 8, L.rp(DARK), {}, PI / 8)
	M.cyl(pt, T, knee + kax * 0.56, kax, 0.16, 0.04, 6, L.rp(RAM), {}, 0.0)
	M.cyl(pt, T, knee - kax * 0.56, kax, 0.16, 0.04, 6, L.rp(RAM), {}, 0.0)
	M.dpx(pt, T, knee + Vector3(0, 0, 0.54), AMBER, Vector3(0, 0, 1))   # knee position light
	if wr and i == 1 and s < 0.0:
		M.dline(pt, T, knee, knee + Vector3(0.2, s * 0.3, -0.5), HOT, side)
		return
	# tibia: a tapered hex column, shin armour plate in front, an exposed shock piston low down
	var td := (ank - knee).normalized()
	var tl := knee.distance_to(ank)
	M.cyl(pt, T, knee.lerp(ank, 0.36), td, 0.4, tl * 0.36, 6, sk, {}, PI / 6, 0.32)
	M.cyl(pt, T, knee.lerp(ank, 0.82), td, 0.24, tl * 0.18, 6, L.rp(HULL_D), {}, PI / 6, 0.2)
	var so := (side + Vector3(signf(ank.x - knee.x) * 0.3, 0, 0)).normalized()
	L.beam(pt, T, knee.lerp(ank, 0.1) + so * 0.36, knee.lerp(ank, 0.6) + so * 0.32, 0.62, 0.12, L.rp(PLATE))   # shin plate
	for k in 3:
		M.dpx(pt, T, knee.lerp(ank, 0.18 + k * 0.17) + so * 0.44, RIVET, so)
	M.dline(pt, T, knee.lerp(ank, 0.16) + so * 0.44 + Vector3(0, 0, 0.1), knee.lerp(ank, 0.52) + so * 0.42 + Vector3(0, 0, 0.1), GLOW, so)
	var p0 := knee.lerp(ank, 0.62) - so * 0.34
	var p1 := knee.lerp(ank, 0.97) - so * 0.26
	L.rod(pt, T, p0, p0.lerp(p1, 0.55), 0.11, L.rp(STEEL_D), 6)   # shock body
	L.rod(pt, T, p0.lerp(p1, 0.55), p1, 0.06, L.rp(RAM), 5)
	for k in 4:   # coil spring rings
		var q := p0.lerp(p1, 0.12 + k * 0.1)
		M.dline(pt, T, q + fs * 0.14, q - fs * 0.14, HAZ if k % 2 == 0 else DARK, -so)
	for k in 3:   # hazard band above the ankle
		var q2 := knee.lerp(ank, 0.74 + k * 0.05)
		M.dline(pt, T, q2 + so * 0.3 + fs * 0.18, q2 + so * 0.3 - fs * 0.18, HAZ if k % 2 == 0 else DARK, so)
	_plumb(pt, T, cx, knee, ank, fs, fu, side, td)
	# front legs: an anti-infantry machine gun under the femur
	if i == 0:
		_leg_mg(pt, T, a, cx.lerp(knee, 0.45) + Vector3(0, 0, -0.5), s)
	_foot(S, T, a, ank, ft, td, s, i)


static func _leg_mg(pt: Dictionary, T: Dictionary, a: Dictionary, c: Vector3, s: float) -> void:
	L.bx(pt, T, c.x - 0.3, c.x + 0.25, c.y - 0.18, c.y + 0.18, c.z - 0.22, c.z + 0.12, L.rp(HULL_D))
	L.cylf(pt, T, c.x + 0.25, c.x + 0.95, 0.05, c.z - 0.05, L.rp(DARK), 6, {}, -1.0, c.y)
	L.cylf(pt, T, c.x + 0.85, c.x + 1.0, 0.08, c.z - 0.05, L.rp(DARK), 6, {}, -1.0, c.y)
	L.bx(pt, T, c.x - 0.25, c.x + 0.05, c.y - s * 0.32, c.y - s * 0.16, c.z - 0.3, c.z - 0.05, L.rp(Color8(96, 92, 66)))   # ammo can
	M.dpx(pt, T, c + Vector3(0.28, 0, 0.14), RED, Vector3(1, 0, 0))
	var mg := f(a, "mg")
	if mg > 0.0:
		V._flash(pt, T, Vector3(c.x + 1.0, c.y, c.z - 0.05), Vector3(1, 0, -0.1), 0.35 * mg)


## Splayed three-toe pad on an ankle drum, with the siege spike in its sleeve.
static func _foot(S: Array, T: Dictionary, a: Dictionary, ank: Vector3, ft: Vector3, td: Vector3, s: float, i: int) -> void:
	var pt := M.part(S, 0.2)
	var br := f(a, "brace")
	L.cylr(pt, T, ank.x, ank.z, ank.y - 0.34, ank.y + 0.34, 0.3, L.rp(STEEL_D), 10)
	L.cylz(pt, T, ft.x, ft.y, ft.z + 0.16, ank.z - 0.05, 0.28, L.rp(HULL_D), 8)   # ankle shock column
	L.cylz(pt, T, ft.x, ft.y, ft.z + 0.05, ft.z + 0.28, 0.62, L.rp(DARK), 10, {}, 0.5)   # pad hub
	var toes := [Vector3(1, 0, 0), Vector3(-0.5, 0.866, 0), Vector3(-0.5, -0.866, 0)]
	var yaw := atan2(ft.y, ft.x)   # toes splay outward from the body
	for tv: Vector3 in toes:
		var d := Vector3(tv.x * cos(yaw) - tv.y * sin(yaw), tv.x * sin(yaw) + tv.y * cos(yaw), 0)
		var spread := 1.0 + 0.2 * br
		var t0 := ft + d * 0.3 + Vector3(0, 0, 0.18)
		var t1 := ft + d * 1.0 * spread + Vector3(0, 0, 0.06)
		L.beam(pt, T, t0, t1, 0.32, 0.2, L.rp(HULL))
		L.bx(pt, T, t1.x - 0.16, t1.x + 0.16, t1.y - 0.16, t1.y + 0.16, ft.z, ft.z + 0.12, L.rp(DARK))   # toe tip
		M.dpx(pt, T, t1 + Vector3(0, 0, 0.13), HAZ, Vector3(0, 0, 1))
	if br > 0.0:   # spike driven into the ground through the pad, dirt thrown up round it
		L.rod(pt, T, ft + Vector3(0, 0, 0.3), ft + Vector3(0, 0, -0.1 + 0.2 * (1.0 - br)), 0.12, L.rp(RAM), 6)
		L.cylz(pt, T, ft.x, ft.y, ft.z + 0.28, ft.z + 0.52, 0.18, L.rp(HAZ), 8)
	else:
		L.cylz(pt, T, ft.x, ft.y, ft.z + 0.28, ft.z + 0.45, 0.16, L.rp(STEEL_D), 8)   # spike sleeve, retracted
	if i == 0:
		M.dpx(pt, T, ank + Vector3(0.32, 0, 0.0), Color8(240, 240, 220), Vector3(1, 0, 0))   # toe-down floodlight


# ------------------------------------------------------------------ carapace
static func _sec(hw: float, zb: float, zt: float) -> PackedVector2Array:
	var zm := zb + (zt - zb) * 0.42
	return PackedVector2Array([Vector2(-hw * 0.78, zb), Vector2(hw * 0.78, zb), Vector2(hw, zm), Vector2(hw * 0.82, zt - 0.28),
		Vector2(hw * 0.4, zt), Vector2(-hw * 0.4, zt), Vector2(-hw * 0.82, zt - 0.28), Vector2(-hw, zm)])


static func _carapace(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2.0)
	var sk: Array = L.rp(HULL)
	M.loft(pt, T, [[-2.75, _sec(1.15, 2.95, 3.75)], [-2.3, _sec(1.62, 2.72, 4.02)], [1.25, _sec(1.78, 2.7, 4.08)], [2.05, _sec(1.45, 2.82, 3.88)]], sk)
	# rear power pack: louvred, with twin exhausts and a heat-glow slot
	L.bx(pt, T, -3.35, -2.6, -0.95, 0.95, 3.0, 3.72, L.rp(HULL_D), Vector3(0.0, 0.25, 0.15))
	for k in 5:
		M.dline(pt, T, Vector3(-3.36, -0.8, 3.12 + k * 0.11), Vector3(-3.36, 0.8, 3.12 + k * 0.11), DARK, Vector3(-1, 0, 0))
	for sd: float in [-1.0, 1.0]:
		L.cylz(pt, T, -2.95, sd * 0.62, 3.6, 4.15, 0.16, L.rp(DARK), 8)
		M.dpx(pt, T, Vector3(-2.95, sd * 0.62, 4.16), Color8(90, 70, 60), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(-3.37, -0.5, 3.05), Vector3(-3.37, 0.5, 3.05), Color8(220, 110, 60), Vector3(-1, 0, 0))
	# belly: keel, under-armour ribs, clamp points the Anvil grabs (hazard marked)
	L.bx(pt, T, -0.55, 1.8, -0.55, 0.55, 2.5, 2.72, L.rp(DARK))   # keel (stops short of the crew hatch)
	for sd: float in [-1.0, 1.0]:
		for fx: float in [-0.55, 0.55]:
			L.bx(pt, T, fx - 0.25, fx + 0.25, sd * 1.25, sd * 1.45, 2.55, 2.72, L.rp(HAZ))
	# segmented dorsal plates (insect carapace rhythm) + plate seams + rivets
	for k in 5:
		var fx := -2.2 + k * 0.82
		M.dline(pt, T, Vector3(fx, -0.72, 4.09), Vector3(fx, 0.72, 4.09), SEAM, Vector3(0, 0, 1))
		for sd: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(fx, sd * 0.72, 4.07), Vector3(fx, sd * 1.45, 3.8), SEAM, Vector3(0, sd, 0.6))
			M.dpx(pt, T, Vector3(fx + 0.12, sd * 0.6, 4.1), RIVET, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-2.3, sd * 1.63, 3.27), Vector3(1.3, sd * 1.79, 3.27), GLOW, Vector3(0, sd, 0))   # flank light strip
		M.dline(pt, T, Vector3(-2.3, sd * 1.36, 3.86), Vector3(1.3, sd * 1.48, 3.86), SEAM, Vector3(0, sd, 0.5))
		_era(pt, T, a, sd)
		# smoke dischargers on the front shoulders, 4 tubes each, angled up and out
		for k in 4:
			var p := Vector3(1.55 - k * 0.22, sd * 1.5, 3.95)
			L.cylz(pt, T, p.x, p.y, p.z, p.z + 0.32, 0.09, L.rp(DARK), 6)
			M.dpx(pt, T, p + Vector3(0, 0, 0.33), Color8(30, 30, 30), Vector3(0, 0, 1))
		if f(a, "smoke") > 0.0:
			var k2 := f(a, "smoke")
			for k in 4:
				var p2 := Vector3(1.55 - k * 0.22 + 0.6 * k2, sd * (1.5 + 1.6 * k2), 4.3 + 1.2 * k2 - 0.6 * k2 * k2)
				L.cylz(pt, T, p2.x, p2.y, p2.z - 0.2, p2.z + 0.25, 0.22 + 0.25 * k2, L.rp(Color8(208, 208, 200)), 8, {"edge": false}, 0.5)
	for sd: float in [-1.0, 1.0]:   # dorsal cooling louvres either side of the turret ring
		for k in 6:
			M.dline(pt, T, Vector3(-2.15 + k * 0.12, sd * 0.85, 4.05), Vector3(-2.15 + k * 0.12, sd * 1.25, 3.95), DARK, Vector3(0, sd * 0.3, 1))
		L.cylr(pt, T, 1.95, 2.95, sd * 0.85, sd * 1.05, 0.12, L.rp(STEEL_D), 6)   # front tow eyes
		L.cylr(pt, T, -3.38, 3.05, sd * 0.75, sd * 0.95, 0.12, L.rp(STEEL_D), 6)  # rear tow eyes
	# stencils + team stripe
	V._team(pt, T, -1.9, -1.1, 0.55, 4.1)
	for k in 3:
		M.dpx(pt, T, Vector3(-0.4 + k * 0.12, 1.66, 3.55), STENCIL, Vector3(0, 1, 0))
		M.dpx(pt, T, Vector3(-0.4 + k * 0.12, -1.66, 3.55), STENCIL, Vector3(0, -1, 0))
	# the hand rails and a crew ladder hoop on the left side
	L.rod(pt, T, Vector3(-1.8, 1.25, 4.2), Vector3(-0.4, 1.3, 4.2), 0.03, L.rp(STEEL), 3)
	for fx: float in [-1.8, -1.1, -0.4]:
		L.rod(pt, T, Vector3(fx, 1.25, 3.98), Vector3(fx, 1.27, 4.2), 0.03, L.rp(STEEL), 3)


## Reactive armour tiles on the flanks; with era > 0 one tile has just fired.
static func _era(pt: Dictionary, T: Dictionary, a: Dictionary, sd: float) -> void:
	var fired := f(a, "era") > 0.0 and sd > 0.0
	for row in 2:
		for k in 5:
			var fx := -1.95 + k * 0.62
			var z0 := 3.35 + row * 0.25
			if fired and row == 0 and k == 2:
				M.dpoly(pt, T, [Vector3(fx, sd * 1.8, z0), Vector3(fx + 0.5, sd * 1.82, z0), Vector3(fx + 0.5, sd * 1.82, z0 + 0.22), Vector3(fx, sd * 1.8, z0 + 0.22)], HOLE, Vector3(0, sd, 0))
				var e := f(a, "era")
				V._flash(pt, T, Vector3(fx + 0.25, sd * 2.0, z0 + 0.1), Vector3(0, sd, 0.2), 0.6 * e)
				L.bx(pt, T, fx + 0.1, fx + 0.4, sd * (2.1 + 0.6 * e), sd * (2.16 + 0.6 * e), z0 + 0.3 * e, z0 + 0.2 + 0.3 * e, L.rp(STEEL_D))
				continue
			var y0 := sd * (1.72 + row * -0.07)
			L.bx(pt, T, fx, fx + 0.52, minf(y0, y0 + sd * 0.1), maxf(y0, y0 + sd * 0.1), z0, z0 + 0.21, L.rp(PLATE))
			M.dpx(pt, T, Vector3(fx + 0.26, y0 + sd * 0.11, z0 + 0.1), HAZ if (row + k) % 3 == 0 else RIVET, Vector3(0, sd, 0))


# ------------------------------------------------------------------ head pod: crew of two, visor, sensor cluster, mandibles
static func _head(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2.2)
	var sk: Array = L.rp(HULL)
	M.loft(pt, T, [[1.85, _sec(1.08, 2.86, 3.86)], [2.75, _sec(0.98, 2.92, 3.7)], [3.35, _sec(0.62, 3.05, 3.42)]], sk)
	# visor: a narrow wrap-around slit with a glare line and frame bars
	var vz0 := 3.36
	var vz1 := 3.6
	M.dpoly(pt, T, [Vector3(3.36, -0.4, 3.12), Vector3(3.36, 0.4, 3.12), Vector3(3.0, 0.72, vz1), Vector3(3.0, -0.72, vz1)], VISOR, Vector3(1, 0, 0.8))
	M.dline(pt, T, Vector3(3.25, -0.5, 3.28), Vector3(3.05, -0.66, 3.52), VISOR_HI, Vector3(1, 0, 0.8))
	for yy: float in [-0.25, 0.25]:
		M.dline(pt, T, Vector3(3.36, yy * 1.4, 3.12), Vector3(3.0, yy * 2.4, vz1), DARK, Vector3(1, 0, 0.8))
	for sd: float in [-1.0, 1.0]:   # side vision blocks
		M.dpoly(pt, T, [Vector3(2.35, sd * 1.0, 3.42), Vector3(2.9, sd * 0.95, 3.4), Vector3(2.9, sd * 0.9, 3.55), Vector3(2.35, sd * 0.95, 3.58)], VISOR, Vector3(0, sd, 0.3))
	# sensor cluster: main optic ball, laser rangefinder, IR, radar puck
	L.cylf(pt, T, 3.1, 3.5, 0.16, 3.0, L.rp(DARK), 8, {}, -1.0, 0.0)
	M.dpx(pt, T, Vector3(3.51, 0.0, 3.0), Color8(255, 90, 60), Vector3(1, 0, 0))
	for sd: float in [-1.0, 1.0]:
		L.cylf(pt, T, 2.9, 3.25, 0.1, 3.72, L.rp(STEEL_D), 6, {}, -1.0, sd * 0.42)
		M.dpx(pt, T, Vector3(3.26, sd * 0.42, 3.72), GLOW, Vector3(1, 0, 0))
	L.cylz(pt, T, 2.2, 0.0, 3.86, 4.02, 0.3, L.rp(HULL_D), 10)
	L.cylz(pt, T, 2.2, 0.0, 4.02, 4.08, 0.2, L.rp(DARK), 10)
	L.rod(pt, T, Vector3(2.0, -0.6, 3.85), Vector3(1.85, -0.6, 4.75), 0.025, L.rp(DARK), 3)   # whip antenna
	# mandibles: two armoured jaw plates under the head (insect read; they carry the wire cutters)
	for sd: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(2.8, sd * 0.55, 2.95), Vector3(3.75, sd * 0.32, 2.72), 0.24, 0.22, L.rp(HULL_D))
		L.beam(pt, T, Vector3(3.7, sd * 0.32, 2.72), Vector3(3.95, sd * 0.12, 2.55), 0.16, 0.16, L.rp(STEEL_D))
		M.dpx(pt, T, Vector3(3.96, sd * 0.12, 2.55), HAZ, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(1.86, -1.0, 3.4), Vector3(2.7, -0.95, 3.34), SEAM, Vector3(0, -1, 0))
	M.dline(pt, T, Vector3(1.86, 1.0, 3.4), Vector3(2.7, 0.95, 3.34), SEAM, Vector3(0, 1, 0))
	# crew hatch with its number
	L.bx(pt, T, 2.25, 2.65, -0.32, 0.32, 3.84, 3.9, L.rp(HULL_D))
	if f(a, "lights") > 0.0:
		for sd: float in [-1.0, 1.0]:
			L.cylf(pt, T, 3.25, 3.45, 0.11, 2.95, L.rp(WHITE), 6, {}, -1.0, sd * 0.62)


# ------------------------------------------------------------------ flank missile pods (pop up, 2 x 8 cells)
static func _pods(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2.4)
	var up := clampf(f(a, "pods"), 0.0, 1.0)
	for sd: float in [-1.0, 1.0]:
		var hinge := Vector3(-1.55, sd * 1.35, 4.0)
		var Tp: Dictionary = V._piv(T, hinge, 0.0, -0.55 * up, 0.0, 0.35 * up)
		L.bx(pt, Tp, -1.6, -0.2, minf(sd * 1.05, sd * 1.6), maxf(sd * 1.05, sd * 1.6), 3.98, 4.38, L.rp(HULL_D), Vector3(0.0, 0.0, 0.05))
		for r in 2:
			for c in 4:
				var p := Vector3(-0.18, sd * (1.15 + c * 0.12), 4.07 + r * 0.17)
				var fired := f(a, "pod_fire") > 0.0 and r == 1 and c < 2
				M.dpx(pt, Tp, p, HOLE if fired else Color8(170, 58, 50), Vector3(1, 0, 0))
		M.dline(pt, Tp, Vector3(-1.6, sd * 1.61, 4.2), Vector3(-0.2, sd * 1.61, 4.2), HAZ, Vector3(0, sd, 0))
		if up > 0.0:
			L.rod(pt, T, hinge + Vector3(0.6, 0, -0.05), hinge + Vector3(1.0, 0, 0.3 * up), 0.06, L.rp(RAM), 4)
		if f(a, "pod_fire") > 0.0:
			var k := f(a, "pod_fire")
			var d := Vector3(cos(0.55 * up), 0, sin(0.55 * up))
			var mz := Vector3(-0.1, sd * 1.25, 4.25 + 0.35 * up)
			L.cylf(pt, T, mz.x + 0.3 + 1.5 * k, mz.x + 0.8 + 1.5 * k, 0.07, mz.z + 0.9 * k, L.rp(WHITE), 6, {}, -1.0, mz.y)
			L.cylf(pt, T, mz.x, mz.x + 0.3 + 1.5 * k, 0.12, mz.z + 0.45 * k, L.rp(Color8(200, 200, 194)), 6, {"edge": false}, 0.05, mz.y)
			V._flash(pt, T, mz + Vector3(0.3 + 1.5 * k - 0.1, 0, 0.9 * k), -d, 0.35)


# ------------------------------------------------------------------ turret: twin heavy cannons, CIWS, sensor mast
static func _turret(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 3.0)
	L.cylz(pt, T, -0.25, 0.0, 4.0, 4.22, 1.22, L.rp(STEEL_D), 14)   # ring
	var Tt: Dictionary = V._piv(T, Vector3(-0.25, 0.0, 4.2), f(a, "scan"))
	var sk: Array = L.rp(HULL)
	# angular turret: wedge front, flat roof, bustle
	M.loft(pt, Tt, [[-1.9, _sec(0.95, 4.22, 4.92)], [-0.9, _sec(1.15, 4.2, 5.02)], [0.55, _sec(1.2, 4.2, 5.02)], [1.25, _sec(0.82, 4.28, 4.72)]], sk)
	V._team(pt, Tt, -1.3, -0.4, 0.42, 5.03)
	for k in 4:   # roof seams + rivets
		M.dline(pt, Tt, Vector3(-1.6 + k * 0.6, -0.46, 5.03), Vector3(-1.6 + k * 0.6, 0.46, 5.03), SEAM, Vector3(0, 0, 1))
	for sd: float in [-1.0, 1.0]:
		M.dline(pt, Tt, Vector3(-1.8, sd * 1.1, 4.5), Vector3(1.1, sd * 1.06, 4.5), GLOW_D, Vector3(0, sd, 0))
		L.bx(pt, Tt, -1.85, -0.95, minf(sd * 0.98, sd * 1.22), maxf(sd * 0.98, sd * 1.22), 4.3, 4.75, L.rp(HULL_D))   # stowage bins
	# twin cannons in a shared mantlet, independent recoil
	var Tg: Dictionary = V._piv(Tt, Vector3(1.05, 0.0, 4.6), 0.0, -f(a, "elev") * 0.2)
	L.bx(pt, Tg, 0.95, 1.55, -0.82, 0.82, 4.32, 4.88, L.rp(HULL_D), Vector3(0.12, 0.0, 0.1))   # mantlet
	var fire := f(a, "fire")
	var bar := int(f(a, "barrel", 2.0))
	for sd: float in [-1.0, 1.0]:
		var on := bar == 2 or (bar == 0 and sd < 0.0) or (bar == 1 and sd > 0.0)
		var k := fire * 0.38 if on else 0.0
		var y := sd * 0.46
		L.cylf(pt, Tg, 1.5 - k, 2.2 - k, 0.2, 4.6, L.rp(STEEL_D), 10, {}, -1.0, y)       # thermal sleeve
		L.cylf(pt, Tg, 2.2 - k, 4.6 - k, 0.15, 4.6, L.rp(DARK), 10, {}, -1.0, y)         # barrel
		L.cylf(pt, Tg, 3.2 - k, 3.55 - k, 0.21, 4.6, L.rp(HULL_D), 10, {}, -1.0, y)      # fume extractor
		L.cylf(pt, Tg, 4.6 - k, 5.0 - k, 0.22, 4.6, L.rp(STEEL_D), 8, {}, -1.0, y)       # muzzle brake
		for j in 2:
			M.dpx(pt, Tg, Vector3(4.72 - k + j * 0.16, y + sd * 0.22, 4.6), HOLE, Vector3(0, sd, 0))
		if on and fire > 0.0:
			V._flash(pt, Tg, Vector3(5.0 - k, y, 4.6), Vector3(1, 0, 0), 0.75 * fire)
			V._smoke(pt, Tg, Vector3(4.6, y, 4.6), fire * 0.7, 1.1)
		elif not a.is_empty():
			MZ_tip(Tg, Vector3(5.0, y, 4.6))
	for k in 3:   # driver/gunner periscopes along the roof front
		L.bx(pt, Tt, 0.62, 0.78, -0.35 + k * 0.35 - 0.1, -0.35 + k * 0.35 + 0.1, 4.98, 5.08, L.rp(DARK))
		M.dpx(pt, Tt, Vector3(0.79, -0.35 + k * 0.35, 5.04), VISOR_HI, Vector3(1, 0, 0))
	for c: Vector3 in [Vector3(0.9, 0.95, 4.92), Vector3(0.9, -0.95, 4.92), Vector3(-1.75, 0.8, 4.95), Vector3(-1.75, -0.8, 4.95)]:   # lifting eyes
		L.cylz(pt, Tt, c.x, c.y, c.z, c.z + 0.14, 0.07, L.rp(STEEL), 5)
	for k in 4:   # bustle basket
		L.rod(pt, Tt, Vector3(-2.3, -0.8 + k * 0.53, 4.35), Vector3(-2.3, -0.8 + k * 0.53, 4.85), 0.025, L.rp(STEEL_D), 3)
	L.rod(pt, Tt, Vector3(-2.3, -0.8, 4.85), Vector3(-2.3, 0.8, 4.85), 0.025, L.rp(STEEL_D), 3)
	L.rod(pt, Tt, Vector3(-1.9, -0.8, 4.85), Vector3(-2.3, -0.8, 4.85), 0.025, L.rp(STEEL_D), 3)
	L.rod(pt, Tt, Vector3(-1.9, 0.8, 4.85), Vector3(-2.3, 0.8, 4.85), 0.025, L.rp(STEEL_D), 3)
	L.bx(pt, Tt, -2.25, -1.95, -0.6, -0.1, 4.4, 4.7, L.rp(Color8(92, 96, 70)))   # stowed kit bag
	# commander's sight + sensor mast
	L.cylz(pt, Tt, 0.25, -0.55, 5.02, 5.32, 0.22, L.rp(HULL_D), 8)
	L.bx(pt, Tt, 0.3, 0.52, -0.7, -0.4, 5.12, 5.3, L.rp(DARK))
	M.dpx(pt, Tt, Vector3(0.53, -0.55, 5.22), GLOW, Vector3(1, 0, 0))
	var mt := lerpf(5.75, 5.12, clampf(f(a, "crouch"), 0.0, 1.0))   # the radar mast telescopes down for air transport
	L.rod(pt, Tt, Vector3(-1.5, -0.55, 5.0), Vector3(-1.5, -0.55, mt), 0.05, L.rp(STEEL_D), 4)
	L.bx(pt, Tt, -1.65, -1.35, -0.75, -0.35, mt - 0.05, mt + 0.07, L.rp(HULL_D))   # radar paddle
	M.dpx(pt, Tt, Vector3(-1.5, -0.55, mt + 0.1), RED, Vector3(0, 0, 1))
	_ciws(pt, Tt, a, Vector3(-0.9, 0.55, 5.02))
	_launchers(S, Tt, a)


static func MZ_tip(T: Dictionary, m: Vector3) -> void:
	V._flash({"f": [], "d": [], "sum": Vector3.ZERO, "n": 0}, T, m, Vector3(1, 0, 0), 0.0)


static func _ciws(pt: Dictionary, T: Dictionary, a: Dictionary, c: Vector3) -> void:
	var ci := f(a, "ciws")
	var Tc: Dictionary = V._piv(T, c, 0.9 * ci, -0.5 * ci)
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.18, 0.32, L.rp(STEEL_D), 10)
	L.cylz(pt, Tc, c.x, c.y, c.z + 0.18, c.z + 0.62, 0.3, L.rp(WHITE), 10, {}, 0.24)   # radar dome, white like the real Phalanx
	L.bx(pt, Tc, c.x - 0.05, c.x + 0.35, c.y - 0.2, c.y + 0.2, c.z + 0.2, c.z + 0.42, L.rp(HULL_D))
	for j in 3:   # rotary barrel cluster
		var yy := c.y + (j - 1) * 0.06
		L.cylf(pt, Tc, c.x + 0.35, c.x + 1.05, 0.03, c.z + 0.3, L.rp(DARK), 5, {}, -1.0, yy)
	if ci > 0.0:
		V._flash(pt, Tc, Vector3(c.x + 1.05, c.y, c.z + 0.3), Vector3(1, 0, 0), 0.3 * ci)
		for j in 4:   # tracer line toward an incoming round
			M.dpx(pt, Tc, Vector3(c.x + 1.3 + j * 0.5, c.y, c.z + 0.3 + j * 0.05), HOT, Vector3(0, 0, 1))
	else:
		MZ_tip(Tc, Vector3(c.x + 1.05, c.y, c.z + 0.3))


# ------------------------------------------------------------------ damage, wreck, ground effects
static func _damage(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 3.2)
	var lvl := f(a, "dmg", 2.0)
	for sd: float in [-1.0, 1.0]:
		for k in 9:
			M.dpx(pt, T, Vector3(-2.0 + k * 0.42, sd * 1.8, 3.2 + 0.25 * sin(k * 1.9 + sd)), HOLE, Vector3(0, sd, 0))
		var pts: Array = []
		for i in 8:
			var an := TAU * i / 8.0
			pts.append(Vector3(0.3 + cos(an) * 0.55, sd * 1.55 + sin(an) * 0.2, 3.95 + sin(an) * 0.18))
		M.dpoly(pt, T, pts, Color8(40, 38, 36), Vector3(0, sd * 0.5, 1))
	if lvl >= 2.0 or f(a, "wreck") > 0.0:   # fire in the power pack and black smoke
		for j in 3:
			L.cylz(pt, T, -2.9 + j * 0.2, 0.2 * j - 0.2, 3.8 + j * 0.35, 4.2 + j * 0.5, 0.25 + 0.12 * j, L.rp(Color8(240, 140, 50) if j == 0 else Color8(60, 58, 56)), 8, {"edge": false}, 0.4)
	else:
		L.cylz(pt, T, -2.95, 0.6, 4.2, 4.8, 0.2, L.rp(Color8(150, 148, 142)), 8, {"edge": false}, 0.5)


static func _ground_fx(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 0.05)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var ft := foot(a, i, s)
			if f(a, "brace") > 0.5:
				for k in 6:   # dirt kicked up round the spike
					var an := TAU * k / 6.0 + i
					M.dpx(pt, T, ft + Vector3(cos(an) * 0.85, sin(an) * 0.85, 0.02), DIRT, Vector3(0, 0, 1))
	if f(a, "stomp") > 0.0 and f(a, "no_prop") <= 0.0:   # a crushed light vehicle under the front-right foot (design sheets only: in game it is its own unit)
		var ft := foot(a, 0, -1.0)
		var sq := clampf(f(a, "stomp") * 2.0 - 1.0, 0.0, 1.0)
		var h := 1.0 - 0.75 * sq
		var jc := Vector3(ft.x, ft.y, 0.0)
		var jeep: Array = L.rp(Color8(122, 108, 76))
		for wf: float in [-0.75, 0.75]:   # wheels splay as it flattens
			for ws: float in [-1.0, 1.0]:
				L.cylr(pt, T, jc.x + wf, 0.3, jc.y + ws * (0.72 + 0.2 * sq), jc.y + ws * (0.98 + 0.2 * sq), 0.3, L.rp(Color8(40, 40, 38)), 8)
		L.bx(pt, T, jc.x - 1.15, jc.x + 1.15, jc.y - 0.72, jc.y + 0.72, 0.3, 0.3 + h * 0.55, jeep, Vector3(0.25, 0.1, 0.05))
		L.bx(pt, T, jc.x - 0.7, jc.x + 0.25, jc.y - 0.65, jc.y + 0.65, 0.3 + h * 0.55, 0.3 + h, jeep, Vector3(0.15, 0.1, 0.1))   # cab
		M.dpoly(pt, T, [Vector3(jc.x + 0.26, jc.y - 0.55, 0.3 + h * 0.6), Vector3(jc.x + 0.26, jc.y + 0.55, 0.3 + h * 0.6),
			Vector3(jc.x + 0.12, jc.y + 0.5, 0.25 + h), Vector3(jc.x + 0.12, jc.y - 0.5, 0.25 + h)], Color8(70, 100, 110) if sq < 0.5 else HOLE, Vector3(1, 0, 0.5))
		if sq > 0.0:
			for k in 5:
				M.dpx(pt, T, ft + Vector3(cos(k) * 1.4, sin(k) * 1.2, 0.05), DARK, Vector3(0, 0, 1))


# ------------------------------------------------------------------ joints, hoses, wire looms, bellows (every leg)
static func _bolts(pt: Dictionary, T: Dictionary, c: Vector3, ax: Vector3, r: float, n: int, col: Color) -> void:
	var u := ax.cross(Vector3(0, 0, 1))
	if u.length() < 0.1:
		u = ax.cross(Vector3(1, 0, 0))
	u = u.normalized()
	var v := ax.cross(u).normalized()
	for k in n:
		var t := TAU * k / n
		M.dpx(pt, T, c + (u * cos(t) + v * sin(t)) * r, col, ax)


static func _hose(pt: Dictionary, T: Dictionary, pts: Array, r: float, col: Color) -> void:
	for k in pts.size() - 1:
		L.rod(pt, T, pts[k], pts[k + 1], r, L.rp(col), 5)


static func _plumb(pt: Dictionary, T: Dictionary, cx: Vector3, knee: Vector3, ank: Vector3, fs: Vector3, fu: Vector3, side: Vector3, td: Vector3) -> void:
	# hip: a pitch drum across the femur root with a bolt circle and a bearing cap, plus the hip lift ram from the hull
	M.cyl(pt, T, cx, fs, 0.46, 0.42, 12, L.rp(STEEL_D), {}, PI / 12)
	M.cyl(pt, T, cx + fs * 0.44, fs, 0.2, 0.04, 8, L.rp(RAM), {}, 0.0)
	M.cyl(pt, T, cx - fs * 0.44, fs, 0.2, 0.04, 8, L.rp(RAM), {}, 0.0)
	_bolts(pt, T, cx + fs * 0.45, fs, 0.34, 8, RIVET)
	_bolts(pt, T, cx - fs * 0.45, -fs, 0.34, 8, RIVET)
	# knee: bolt circles, a cast gusset to each limb, an armoured cap with a position light
	_bolts(pt, T, knee + fs * 0.47, fs, 0.4, 10, RIVET)
	_bolts(pt, T, knee - fs * 0.47, -fs, 0.4, 10, RIVET)
	for sp: float in [-1.0, 1.0]:
		var o := fs * sp * 0.38
		L.beam(pt, T, knee + o, knee.lerp(cx, 0.18) + o + fu * 0.1, 0.08, 0.5, L.rp(HULL_D))
		L.beam(pt, T, knee + o, knee + td * 0.6 + o, 0.08, 0.5, L.rp(HULL_D))
	L.beam(pt, T, knee + fu * 0.45 - (knee - cx).normalized() * 0.3, knee + fu * 0.42 + td * 0.25, 0.7, 0.12, L.rp(PLATE))   # knee cap
	# rubber bellows over the knee rod end
	for k in 4:
		var q := knee + td * (0.42 + k * 0.1)
		M.cyl(pt, T, q, td, 0.33 if k % 2 == 0 else 0.27, 0.05, 8, L.rp(Color8(38, 40, 38)), {}, PI / 8)
	# two hydraulic hoses: off the hull, along the femur top, looping over the knee, down the shin
	for sp: float in [-1.0, 1.0]:
		var o2 := fs * sp * 0.2
		var pts := [cx + Vector3(0, 0, 0.55) - side * 0.25 + o2, cx.lerp(knee, 0.3) + fu * 0.6 + o2, cx.lerp(knee, 0.75) + fu * 0.62 + o2,
			knee + fu * 0.78 + o2, knee + td * 0.5 + fu * 0.55 + o2, knee.lerp(ank, 0.45) + fu * 0.42 + o2]
		_hose(pt, T, pts, 0.055, Color8(52, 56, 50) if sp > 0.0 else Color8(40, 42, 40))
		for k in [1, 2, 5]:   # clamp blocks + fittings
			var c: Vector3 = pts[k]
			L.cylz(pt, T, c.x, c.y, c.z - 0.06, c.z + 0.06, 0.09, L.rp(RAM), 6)
		M.dpx(pt, T, pts[4], RED if sp > 0.0 else Color8(70, 130, 200), fu)   # colour-coded feed / return
	# wire loom down the back of the shin with clips
	var wl := [knee - fu * 0.3 + side * 0.25, knee.lerp(ank, 0.4) - fu * 0.34 + side * 0.25, knee.lerp(ank, 0.85) - fu * 0.28 + side * 0.2]
	_hose(pt, T, wl, 0.035, CABLE)
	for k in 2:
		var c2: Vector3 = (wl[k] as Vector3).lerp(wl[k + 1], 0.5)
		L.cylz(pt, T, c2.x, c2.y, c2.z - 0.04, c2.z + 0.04, 0.06, L.rp(HAZ), 5)
	# ankle: twin small rams from the shin to the pad hub, bolt circle on the drum
	_bolts(pt, T, ank + Vector3(0, 0.36, 0), Vector3(0, 1, 0), 0.22, 6, RIVET)
	_bolts(pt, T, ank - Vector3(0, 0.36, 0), Vector3(0, -1, 0), 0.22, 6, RIVET)
	for sp: float in [-1.0, 1.0]:
		var a0 := knee.lerp(ank, 0.82) + fs * sp * 0.26
		var a1 := ank + Vector3(0, 0, -0.35) + fs * sp * 0.36
		L.rod(pt, T, a0, a0.lerp(a1, 0.55), 0.07, L.rp(STEEL_D), 5)
		L.rod(pt, T, a0.lerp(a1, 0.55), a1, 0.04, L.rp(RAM), 4)


# ------------------------------------------------------------------ crew hatch + airstair in the rear belly
const HATCH_F0 := -2.2   # hinge (aft edge of the opening)
const HATCH_L := 1.55
const HATCH_W := 0.5     # half width


static func _hatch(S: Array, T: Dictionary, a: Dictionary, b: Dictionary) -> void:
	var pt := M.part(S, 0.6)
	var bd := clampf(f(a, "board"), 0.0, 1.0)
	var z := 2.7
	var h0 := Vector3(HATCH_F0, 0.0, z - 0.01)
	if bd <= 0.0:   # closed: seam, hinge and hazard corners on the belly
		var q := [Vector3(HATCH_F0, -HATCH_W, z - 0.02), Vector3(HATCH_F0 + HATCH_L, -HATCH_W, z - 0.02), Vector3(HATCH_F0 + HATCH_L, HATCH_W, z - 0.02), Vector3(HATCH_F0, HATCH_W, z - 0.02)]
		for k in 4:
			M.dline(pt, T, q[k], q[(k + 1) % 4], SEAM, Vector3(0, 0, -1))
		M.dpx(pt, T, q[1], HAZ, Vector3(0, 0, -1))
		M.dpx(pt, T, q[2], HAZ, Vector3(0, 0, -1))
		return
	# the opening: dark well with a lit amber dome light and the cabin floor edge
	M.dpoly(pt, T, [Vector3(HATCH_F0, -HATCH_W, z - 0.02), Vector3(HATCH_F0 + HATCH_L, -HATCH_W, z - 0.02), Vector3(HATCH_F0 + HATCH_L, HATCH_W, z - 0.02), Vector3(HATCH_F0, HATCH_W, z - 0.02)], HOLE, Vector3(0, 0, -1))
	M.dpx(pt, T, Vector3(HATCH_F0 + HATCH_L * 0.5, 0.0, z - 0.03), AMBER, Vector3(0, 0, -1))
	# door swings down about its aft hinge; its outer face becomes the stair. Fully open it rests on the ground.
	var hw := 2.7 + float(b.lift)   # belly height above the ground at this pose
	var phi := asin(clampf(hw / HATCH_L, 0.0, 1.0))
	var al := lerpf(0.0, PI - phi, bd)
	var d := Vector3(cos(al), 0.0, -sin(al))           # along the door, hinge -> free end
	var n := Vector3(-sin(al), 0.0, -cos(al))          # outer face normal (up and aft when open)
	var e := h0 + d * HATCH_L
	var dr: Array = L.rp(HULL_D)
	M.face(pt, T, [h0 + Vector3(0, -HATCH_W, 0), e + Vector3(0, -HATCH_W, 0), e + Vector3(0, HATCH_W, 0), h0 + Vector3(0, HATCH_W, 0)], h0 + d * 0.7 - n * 0.3, dr)
	for k in 6:   # treads
		var t := 0.12 + k * 0.155
		var c := h0 + d * HATCH_L * t + n * 0.03
		L.bx(pt, T, c.x - 0.08, c.x + 0.08, -HATCH_W + 0.06, HATCH_W - 0.06, c.z, c.z + 0.07, L.rp(STEEL))
		M.dline(pt, T, c + Vector3(0, -HATCH_W + 0.08, 0.08), c + Vector3(0, HATCH_W - 0.08, 0.08), HAZ if k == 5 else Color8(90, 92, 88), Vector3(0, 0, 1))
	if bd > 0.6:   # fold-out handrails with posts, airliner style
		var up := Vector3(0, 0, 0.75) * clampf((bd - 0.6) / 0.4, 0.0, 1.0)
		for sd: float in [-1.0, 1.0]:
			var r0 := h0 + Vector3(0, sd * (HATCH_W + 0.02), 0)
			var r1 := e + Vector3(0, sd * (HATCH_W + 0.02), 0)
			L.rod(pt, T, r0 + up, r1 + up, 0.03, L.rp(HAZ), 4)
			for t2: float in [0.0, 0.5, 1.0]:
				L.rod(pt, T, r0.lerp(r1, t2), r0.lerp(r1, t2) + up, 0.025, L.rp(STEEL), 3)
		L.bx(pt, T, e.x - 0.25, e.x + 0.05, -HATCH_W, HATCH_W, e.z - 0.02, e.z + 0.06, L.rp(DARK))   # foot pad on the ground
		M.dpx(pt, T, e + Vector3(-0.1, HATCH_W + 0.05, 0.4), Color8(120, 255, 140), Vector3(0, 1, 0))   # green "clear" light
	# hydraulic door struts
	for sd: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(HATCH_F0 + 0.5, sd * (HATCH_W - 0.05), z - 0.05), h0 + d * 0.75 + Vector3(0, sd * (HATCH_W - 0.05), 0), 0.04, L.rp(RAM), 4)


# ------------------------------------------------------------------ 2 sleek 4-tube launchers on the turret cheeks
## Fixed to either side of the turret (no pop-up, no own swivel): they turn with the turret and splay outward so a
## salvo fans across the target. Each holds 4 rounds; the magazine in the bracket feeds them back one by one
## (ml_load 0..1) and the lamp runs amber until all four are home, then green. The reload time is a code rule.
const ML_F := -0.35     # pod centre along the turret
const ML_R := 1.42      # out from the turret centre line (turret cheek at 1.2)
const ML_Z := 4.55
const ML_SPLAY := 0.28  # outward yaw (rad)
const ML_K := 0.8       # pod scale (slightly smaller than the first pass)


static func _launchers(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 3.1)
	var fire := clampf(f(a, "ml_fire"), 0.0, 1.0)
	var load := clampf(f(a, "ml_load", 1.0), 0.0, 1.0)
	var n_loaded := int(round(load * 4.0)) if fire <= 0.0 else 4 - int(ceil(fire * 4.0))
	for sd: float in [-1.0, 1.0]:
		var c := Vector3(ML_F, sd * ML_R, ML_Z)
		# bracket bolted to the turret cheek, with the feed magazine under the pod
		L.bx(pt, T, c.x - 0.3, c.x + 0.2, minf(sd * 1.15, sd * (ML_R - 0.12)), maxf(sd * 1.15, sd * (ML_R - 0.12)), c.z - 0.05, c.z + 0.22, L.rp(HULL_D))
		_bolts(pt, T, Vector3(c.x - 0.05, sd * 1.21, c.z + 0.09), Vector3(0, sd, 0), 0.08, 4, RIVET)
		var Tm: Dictionary = V._piv(T, c, sd * ML_SPLAY, -0.06)
		var k := ML_K
		var hw := 0.22 * k
		var z0 := c.z - 0.2 * k
		var f0 := c.x - 0.5 * k
		var f1 := c.x + 0.3 * k
		var f2 := c.x + 0.45 * k
		M.loft(pt, Tm, [[f0, PackedVector2Array([Vector2(c.y - hw, z0), Vector2(c.y + hw, z0), Vector2(c.y + hw * 0.8, z0 + 0.34 * k), Vector2(c.y - hw * 0.8, z0 + 0.34 * k)])],
			[f1, PackedVector2Array([Vector2(c.y - hw, z0), Vector2(c.y + hw, z0), Vector2(c.y + hw, z0 + 0.4 * k), Vector2(c.y - hw, z0 + 0.4 * k)])],
			[f2, PackedVector2Array([Vector2(c.y - hw * 0.9, z0 + 0.02), Vector2(c.y + hw * 0.9, z0 + 0.02), Vector2(c.y + hw * 0.9, z0 + 0.38 * k), Vector2(c.y - hw * 0.9, z0 + 0.38 * k)])]],
			L.rp(DARK))   # dark launcher shell so the pods read against the turret
		M.dline(pt, Tm, Vector3(f0 + 0.05, c.y, z0 + 0.36 * k), Vector3(f1, c.y, z0 + 0.41 * k), GLOW, Vector3(0, 0, 1))   # sensor strip
		L.bx(pt, Tm, f0 + 0.08, f1 - 0.1, c.y - 0.02, c.y + 0.02, z0 + 0.4 * k, z0 + 0.47 * k, L.rp(HULL_D))   # fin rail
		M.dline(pt, Tm, Vector3(f0, c.y + sd * hw, z0 + 0.05), Vector3(f2, c.y + sd * hw, z0 + 0.05), HAZ, Vector3(0, sd, 0))
		M.dline(pt, Tm, Vector3(f2 - 0.06, c.y - hw, z0 + 0.38 * k), Vector3(f2 - 0.06, c.y + hw, z0 + 0.38 * k), HAZ, Vector3(0, 0, 1))   # muzzle-end hazard band
		var n := 0
		for row in 2:
			for col in 2:
				var tp := Vector3(f2 + 0.01, c.y + (col - 0.5) * 0.17, z0 + 0.1 + row * 0.15)
				M.dpx(pt, Tm, tp, HOLE, Vector3(1, 0, 0))
				if n < n_loaded:   # warhead tip seated in the tube
					L.cylf(pt, Tm, tp.x - 0.02, tp.x + 0.05, 0.05, tp.z, L.rp(Color8(206, 92, 70)), 6, {}, 0.01, tp.y)
				n += 1
		var lamp := Color8(120, 255, 140) if n_loaded >= 4 and fire <= 0.0 else AMBER
		M.dpx(pt, Tm, Vector3(f0 + 0.15, c.y + sd * (hw + 0.01), z0 + 0.22), lamp, Vector3(0, sd, 0))
		M.dpx(pt, Tm, Vector3(f0 - 0.01, c.y, z0 + 0.18), lamp, Vector3(-1, 0, 0))
		if fire > 0.0:   # a round away with a short white trail, back-blast behind the pod
			var tz := z0 + 0.1 + 0.15 * float(int(fire * 4.0) % 2)
			var dx := 0.6 + 2.2 * fire
			L.cylf(pt, Tm, f2 + dx, f2 + 0.3 + dx, 0.045, tz, L.rp(WHITE), 6, {}, 0.02, c.y)
			L.cylf(pt, Tm, f2 + 0.02, f2 + dx, 0.03, tz, L.rp(Color8(214, 214, 206)), 5, {"edge": false}, 0.08, c.y)
			V._flash(pt, Tm, Vector3(f2 + 0.02, c.y, tz), Vector3(1, 0, 0), 0.22)
			L.cylz(pt, Tm, f0 - 0.2, c.y, z0 + 0.05, z0 + 0.3, 0.14, L.rp(Color8(200, 200, 192)), 7, {"edge": false}, 0.25)
		elif load < 1.0:   # reload: the next round rising out of the bracket magazine on the feed tray
			L.cylz(pt, T, c.x + 0.05, c.y, c.z + 0.22, c.z + 0.22 + 0.25 * fmod(load * 4.0, 1.0), 0.045, L.rp(Color8(206, 92, 70)), 6)
