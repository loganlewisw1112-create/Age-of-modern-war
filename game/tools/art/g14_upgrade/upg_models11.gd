## Art upgrade batch 9 (2026-12-11): Light Mech, MB-02 Needle, MB-03 Viper, UA-03 Basilisk, Pinpoint.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")
const U5 = preload("upg_models5.gd")
const U6 = preload("upg_models6.gd")
const U10 = preload("upg_models10.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const TANY := Color8(204, 160, 72)
const OLIVE := Color8(86, 92, 74)
const DRAB := Color8(128, 130, 104)
const JET := Color8(112, 118, 120)
const NAVY := Color8(58, 66, 78)
const LASER := Color8(90, 230, 160)
const AMBER := Color8(236, 176, 84)


static func _joint(pt: Dictionary, T: Dictionary, c: Vector3, r: float, w: float) -> void:
	L.cylr(pt, T, c.x, c.z, c.y - w, c.y + w, r, L.rp(U.STEEL_D), 10, {"edge": false})
	L.cylr(pt, T, c.x, c.z, c.y - w - 0.03, c.y + w + 0.03, r * 0.45, L.rp(U.STEEL), 6, {"edge": false})


# ====================================================================== LIGHT MECH
## Two-legged walker after industrial loader exoskeletons and reverse-joint walker concepts: box cab on a hip turntable,
## reverse-joint legs with hydraulic rams, tan roll cage, loader claw on the right arm, gun pod on the left, twin exhausts.
static func light_mech(S: Array, T: Dictionary, a := {}) -> void:
	var lg := M.part(S, 0.5)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:
		var y := s * 0.95
		var st := 0.25 * s      # stride offset so the legs are not mirror copies
		var up := 0.0           # foot lift during the swing
		if a.has("gait") or a.has("tstep"):
			# walking: each foot goes back on the ground for half the cycle, then lifts and swings forward
			var ph := fposmod(float(a.get("gait", a.get("tstep", 0.0))) + (0.0 if s < 0.0 else 0.5), 1.0)
			st = (0.45 if a.has("gait") else 0.2) * cos(TAU * ph)
			up = 0.32 * maxf(0.0, -sin(TAU * ph))
		var Tf := M.sub(T, Vector3(0.0, 0.0, up), 0.0)
		var hip := Vector3(0.0, y, 2.75)
		var knee := Vector3(0.95 + st * 0.55, y, 1.75 + up * 0.6)
		var ank := Vector3(-0.2 + st, y, 0.55 + up)
		L.beam(lg, T, hip, knee, 0.42, 0.5, sk)
		L.beam(lg, T, knee, ank, 0.34, 0.4, dk)
		_joint(lg, T, hip, 0.32, 0.3)
		_joint(lg, T, knee, 0.26, 0.24)
		_joint(lg, T, ank, 0.2, 0.2)
		# thigh armour plate with team mark, shin guard in tan, ram behind the knee, hose
		L.bx(lg, T, 0.2 + st * 0.5, 0.75 + st * 0.5, minf(y + s * 0.2, y + s * 0.3), maxf(y + s * 0.2, y + s * 0.3), 1.95, 2.65, sk)
		M.dpoly(lg, T, [Vector3(0.3 + st * 0.5, y + s * 0.312, 2.55), Vector3(0.65 + st * 0.5, y + s * 0.312, 2.55), Vector3(0.65 + st * 0.5, y + s * 0.312, 2.25), Vector3(0.3 + st * 0.5, y + s * 0.312, 2.25)], U.TEAMG, Vector3(0, s, 0), true)
		L.bx(lg, Tf, 0.15 + st, 0.5 + st, minf(y + s * 0.15, y + s * 0.24), maxf(y + s * 0.15, y + s * 0.24), 0.85, 1.4, L.rp(TANY))
		L.rod(lg, T, hip + Vector3(-0.35, 0, -0.1), knee.lerp(ank, 0.45) + Vector3(-0.2, 0, 0), 0.07, L.rp(U.STEEL), 5)
		L.rod(lg, T, hip + Vector3(-0.35, 0, -0.1), hip.lerp(knee.lerp(ank, 0.45), 0.5) + Vector3(-0.28, 0, -0.05), 0.11, L.rp(U.DARK), 6)
		U6.cable(lg, T, hip + Vector3(0.1, s * 0.32, 0.1), knee + Vector3(0.0, s * 0.26, 0.1), 0.2, U.DARK, 5)
		# foot: sole plate, toe, heel spur, two toe claws
		L.bx(lg, Tf, -0.7 + st, 0.75 + st, y - 0.36, y + 0.36, 0.0, 0.28, dk, Vector3(0.25, 0.1, 0.06))
		L.bx(lg, Tf, -0.45 + st, 0.3 + st, y - 0.26, y + 0.26, 0.28, 0.5, sk, Vector3(0.15, 0.1, 0.05))
		for e: float in [-0.2, 0.2]:
			L.bx(lg, Tf, 0.7 + st, 1.0 + st, y + e - 0.1, y + e + 0.1, 0.0, 0.16, L.rp(U.STEEL_D))
		M.dline(lg, Tf, Vector3(-0.6 + st, y + s * 0.372, 0.12), Vector3(0.6 + st, y + s * 0.372, 0.12), U.HAZ, Vector3(0, s, 0))
	# pelvis and hip turntable
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.5, 0.5, -0.7, 0.7, 2.45, 3.05, dk)
	L.cylz(pt, T, 0.0, 0.0, 3.05, 3.25, 0.62, L.rp(U.STEEL_D), 14, {"edge": false})
	# cab
	var Tc := M.sub(T, Vector3(0.0, 0.0, 3.25), float(a.get("turret", 0.0)))
	var cb := M.part(S, 2)
	var CZ := 1.75
	L.bx(cb, Tc, -1.0, 0.9, -1.0, 1.0, 0.0, 0.8, sk, Vector3(0.0, 0.0, 0.0))
	L.bx(cb, Tc, -1.0, 0.9, -1.0, 1.0, 0.8, CZ, sk, Vector3(0.45, 0.1, 0.15))
	var wf := func(y: float, t: float) -> Vector3: return Vector3(0.91 - 0.45 * t, y * (1.0 - 0.15 * t), 0.8 + (CZ - 0.8) * t)
	for i in 2:
		var y0 := -0.85 + i * 0.9
		U._pane(cb, Tc, [wf.call(y0, 0.9), wf.call(y0 + 0.8, 0.9), wf.call(y0 + 0.8, 0.12), wf.call(y0, 0.12)], Vector3(0, 0, 1.0), false)
		M.dline(cb, Tc, wf.call(y0 + 0.15, 0.75) + Vector3(0.04, 0, 0.02), wf.call(y0 + 0.3, 0.3) + Vector3(0.04, 0, 0.02), U.GL_GLARE, FWD)
	for s: float in [-1.0, 1.0]:
		U._pane(cb, Tc, [Vector3(0.35, s * 0.87, CZ - 0.12), Vector3(-0.4, s * 0.87, CZ - 0.12), Vector3(-0.4, s * 0.98, 0.95), Vector3(0.6, s * 0.98, 0.95)], Vector3(0, 0, 1.0), false)
		M.dpoly(cb, Tc, [Vector3(0.7, s * 1.012, 0.6), Vector3(-0.8, s * 1.012, 0.6), Vector3(-0.8, s * 1.012, 0.42), Vector3(0.7, s * 1.012, 0.42)], U.TEAMG, Vector3(0, s, 0), true)
		U._rivets(cb, Tc, Vector3(0.85, s * 1.012, 0.1), Vector3(-0.95, s * 1.012, 0.1), 8, Vector3(0, s, 0))
		for i in 3:
			M.dline(cb, Tc, Vector3(0.5 - i * 0.12, s * 1.012, 0.14), Vector3(0.5 - i * 0.12, s * 1.012, 0.34), U.STENCIL, Vector3(0, s, 0))
		G._headlight(cb, Tc, Vector3(0.92, s * 0.75, 0.55))
		# tan roll cage: hoop over the roof and a brace down the front
		L.rod(cb, Tc, Vector3(-0.3, s * 1.1, 0.7), Vector3(-0.3, s * 1.02, CZ + 0.22), 0.045, L.rp(TANY), 5)
		L.rod(cb, Tc, Vector3(-0.3, s * 1.02, CZ + 0.22), Vector3(0.75, s * 0.9, CZ + 0.05), 0.045, L.rp(TANY), 5)
		L.rod(cb, Tc, Vector3(0.75, s * 0.9, CZ + 0.05), Vector3(1.05, s * 0.95, 0.75), 0.045, L.rp(TANY), 5)
		# exhaust stack with heat shield
		L.cylz(cb, Tc, -0.8, s * 0.55, CZ, CZ + 0.75, 0.1, L.rp(U.DARK), 8, {"edge": false})
		L.cylz(cb, Tc, -0.8, s * 0.55, CZ + 0.1, CZ + 0.5, 0.13, L.rp(U.STEEL_D), 8, {"edge": false})
		M.dpx(cb, Tc, Vector3(-0.8, s * 0.55, CZ + 0.77), U.STAIN, UP)
	L.rod(cb, Tc, Vector3(-0.3, -1.02, CZ + 0.22), Vector3(-0.3, 1.02, CZ + 0.22), 0.045, L.rp(TANY), 5)
	M.dpoly(cb, Tc, [Vector3(0.2, -0.45, CZ + 0.02), Vector3(-0.2, -0.45, CZ + 0.02), Vector3(-0.2, 0.45, CZ + 0.02), Vector3(0.2, 0.45, CZ + 0.02)], U.TEAMG, UP, true)
	U5._grille(cb, Tc, -0.95, -0.5, -0.4, 0.4, CZ + 0.02)
	M.dpx(cb, Tc, Vector3(0.3, 0.0, CZ + 0.05), LASER, UP)
	G._whip(cb, Tc, Vector3(-0.9, -0.9, CZ), 1.0)
	U._rect(cb, Tc, [Vector3(-1.012, -0.6, 1.4), Vector3(-1.012, 0.6, 1.4), Vector3(-1.012, 0.6, 0.2), Vector3(-1.012, -0.6, 0.2)], U.DARK, BACK)       # rear access door
	M.dpx(cb, Tc, Vector3(-1.02, 0.45, 0.8), U.STEEL, BACK)
	# right arm: loader arm with ram and a yellow two-finger claw
	var ar := M.part(S, 2.2)
	var sh := Vector3(0.1, -1.25, 1.2)
	var el := Vector3(1.2, -1.35, 0.35)
	var wr := Vector3(2.35, -1.35, 0.3)
	_joint(ar, Tc, sh, 0.26, 0.2)
	L.beam(ar, Tc, sh, el, 0.3, 0.34, dk)
	_joint(ar, Tc, el, 0.2, 0.18)
	L.beam(ar, Tc, el, wr, 0.24, 0.26, sk)
	L.rod(ar, Tc, sh + Vector3(0.1, 0, 0.3), el.lerp(wr, 0.4) + Vector3(0, 0, 0.16), 0.055, L.rp(U.STEEL), 5)
	U6.cable(ar, Tc, sh + Vector3(0, -0.18, 0), wr + Vector3(-0.2, -0.14, 0), 0.2, U.DARK, 6)
	L.bx(ar, Tc, wr.x - 0.1, wr.x + 0.2, wr.y - 0.2, wr.y + 0.2, wr.z - 0.2, wr.z + 0.2, L.rp(U.STEEL_D))
	for e: float in [-1.0, 1.0]:
		L.beam(ar, Tc, wr + Vector3(0.15, e * 0.16, 0), wr + Vector3(0.65, e * 0.36, 0), 0.09, 0.18, L.rp(TANY))
		L.beam(ar, Tc, wr + Vector3(0.65, e * 0.36, 0), wr + Vector3(1.05, e * 0.1, 0), 0.09, 0.18, L.rp(TANY))
	# left arm: short gun pod (rotary cannon) with ammunition chute to the cab
	var sh2 := Vector3(0.1, 1.25, 1.2)
	_joint(ar, Tc, sh2, 0.26, 0.2)
	L.bx(ar, Tc, -0.3, 0.9, 1.2, 1.7, 0.75, 1.3, dk)
	L.rod(ar, P.rT(Tc, 0.1), Vector3(0.9, 1.45, 1.02), Vector3(1.9, 1.45, 1.02), 0.1, L.rp(U.DARK), 8)
	L.rod(ar, P.rT(Tc, 0.1), Vector3(1.85, 1.45, 1.02), Vector3(2.0, 1.45, 1.02), 0.12, L.rp(U.STEEL_D), 8)
	U6.cable(ar, Tc, Vector3(-0.2, 1.3, 1.3), Vector3(-0.6, 1.0, 1.5), 0.05, TANY.darkened(0.3), 4)
	M.dpx(ar, Tc, Vector3(0.91, 1.3, 1.2), U.GL_SKY, FWD)


# ====================================================================== MB-02 NEEDLE
## Tracked inclined drilling rig after horizontal directional drills and blast-hole rigs: low tracked carrier, tan mast
## raked forward to the ground, rotary head on the mast, drill string, pipe rack, cab, rams, hazard-striped foot.
static func mb_needle(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -2.5, 2.3, 1.1, 0.5, 0.8, 6, 0.26, true)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(DRAB)
	var dk: Array = L.rp(U.HULL_D)
	L.bx(pt, T, -2.5, 2.3, -0.85, 0.85, 0.4, 0.95, dk)
	L.bx(pt, T, -2.6, 2.4, -1.25, 1.25, 0.9, 1.25, sk)                                         # deck
	for s: float in [-1.0, 1.0]:
		var yy := s * 1.262
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(1.3, yy, 1.2), Vector3(-0.4, yy, 1.2), Vector3(-0.4, yy, 0.98), Vector3(1.3, yy, 0.98)], U.TEAMG, nl, true)
		U._rivets(pt, T, Vector3(2.3, yy, 0.94), Vector3(-2.5, yy, 0.94), 14, nl)
		for i in 3:
			M.dline(pt, T, Vector3(-1.0 - i * 0.12, yy, 0.98), Vector3(-1.0 - i * 0.12, yy, 1.2), U.STENCIL, nl)
		# stabiliser jack at the front corner
		L.bx(pt, T, 2.1, 2.35, minf(s * 1.25, s * 1.5), maxf(s * 1.25, s * 1.5), 0.5, 1.2, dk)
		L.cylz(pt, T, 2.22, s * 1.38, 0.05, 0.5, 0.07, L.rp(U.STEEL), 6, {"edge": false})
		L.bx(pt, T, 2.02, 2.42, s * 1.38 - 0.2, s * 1.38 + 0.2, 0.0, 0.07, L.rp(U.STEEL_D))
	# hazard-striped front apron
	for i in 6:
		var y := -1.2 + i * 0.4
		M.dpoly(pt, T, [Vector3(2.412, y, 0.95), Vector3(2.412, y + 0.2, 0.95), Vector3(2.412, y + 0.3, 1.22), Vector3(2.412, y + 0.1, 1.22)], U.HAZ, FWD)
	# power pack at the rear with grille, exhaust, fuel and hydraulic tanks
	L.bx(pt, T, -2.5, -1.2, -1.15, 1.15, 1.25, 2.05, sk, Vector3(0.0, 0.15, 0.08))
	U5._grille(pt, T, -2.3, -1.4, -0.9, 0.9, 2.07)
	L.cylz(pt, T, -1.5, 0.95, 2.05, 2.6, 0.07, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(pt, T, Vector3(-1.5, 0.95, 2.62), U.STAIN, UP)
	for i in 4:
		M.dline(pt, T, Vector3(-2.3, -1.162, 1.45 + i * 0.13), Vector3(-1.4, -1.162, 1.45 + i * 0.13), U.HOLE, Vector3(0, -1, 0))
	L.cylf(pt, T, -1.1, -0.2, 0.22, 1.47, L.rp(U.HULL_D), 10, {"edge": false}, 0.22, 0.95)
	# operator cab on the left front with windows
	L.bx(pt, T, 0.0, 1.3, -1.2, -0.3, 1.25, 2.5, sk, Vector3(0.25, 0.05, 0.06))
	U._pane(pt, T, [Vector3(1.18, -1.1, 2.42), Vector3(1.18, -0.38, 2.42), Vector3(1.31, -0.38, 1.7), Vector3(1.31, -1.1, 1.7)], Vector3(0.6, -0.75, 1.9), false)
	U._pane(pt, T, [Vector3(1.0, -1.212, 2.4), Vector3(0.2, -1.212, 2.4), Vector3(0.2, -1.212, 1.75), Vector3(1.1, -1.212, 1.75)], Vector3(0.6, -0.75, 1.9), false)
	M.dpoly(pt, T, [Vector3(0.95, -1.05, 2.52), Vector3(0.3, -1.05, 2.52), Vector3(0.3, -0.45, 2.52), Vector3(0.95, -0.45, 2.52)], U.TEAMG, UP, true)
	L.cylz(pt, T, 0.15, -0.45, 2.5, 2.64, 0.08, L.rp(U.HAZ), 6, {"edge": false})
	G._whip(pt, T, Vector3(0.1, -1.1, 2.5), 1.0)
	# mast: tan lattice beam raked forward, pivot trunnion, two lift rams, foot clamp on the ground
	var ms := M.part(S, 1.6)
	var top := Vector3(-2.3, 0.35, 5.2)
	var foot := Vector3(3.7, 0.35, 0.25)
	var dir := (foot - top).normalized()
	L.beam(ms, T, top, foot, 0.5, 0.36, L.rp(TANY))
	for i in 9:      # lattice windows along the mast side
		var p := top.lerp(foot, 0.08 + i * 0.1)
		M.dline(ms, T, p + Vector3(0, -0.262, 0.1), p + dir * 0.35 + Vector3(0, -0.262, -0.1), TANY.darkened(0.45), Vector3(0, -1, 0))
		M.dline(ms, T, p + Vector3(0, 0.262, 0.1), p + dir * 0.35 + Vector3(0, 0.262, -0.1), TANY.darkened(0.45), Vector3(0, 1, 0))
	var up2 := Vector3(-dir.z, 0, dir.x)      # normal to the mast in the x-z plane (pointing up-forward)
	L.rod(ms, T, top + up2 * 0.32 + dir * 0.3, foot + up2 * 0.32 - dir * 0.2, 0.055, L.rp(U.STEEL), 6)       # drill string
	var hd := top.lerp(foot, 0.3 + 0.36 * float(a.get("stroke", 0.0))) + up2 * 0.32
	L.beam(ms, T, hd - dir * 0.35, hd + dir * 0.35, 0.5, 0.42, L.rp(U.DARK))                               # rotary head
	L.rod(ms, T, hd + dir * 0.35, hd + dir * 0.6, 0.11, L.rp(U.STEEL_D), 6)
	U6.cable(ms, T, hd - dir * 0.3 + Vector3(0, -0.25, 0), Vector3(-1.3, -0.4, 2.1), 0.5, U.DARK, 8)        # hydraulic hoses
	U6.cable(ms, T, hd - dir * 0.3 + Vector3(0, 0.25, 0), Vector3(-1.3, 0.6, 2.1), 0.6, U.DARK, 8)
	for i in 10:      # feed chain marks on the top face
		var p := top.lerp(foot, 0.05 + i * 0.095) + up2 * 0.185
		M.dpx(ms, T, p, U.STEEL_D, up2)
	L.beam(ms, T, foot - dir * 0.5, foot, 0.8, 0.5, L.rp(U.STEEL_D))                                         # foot clamp
	M.dline(ms, T, foot + Vector3(0, -0.4, 0.26), foot + Vector3(0, 0.4, 0.26), U.HAZ, UP)
	L.cylz(ms, T, top.x, top.y, top.z + 0.1, top.z + 0.4, 0.2, L.rp(U.STEEL_D), 8, {"edge": false})        # crown sheave
	M.dpx(ms, T, top + Vector3(0, 0, 0.45), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		var piv := Vector3(0.6, 0.35 + s * 0.45, 1.3)
		var at := top.lerp(foot, 0.5) + Vector3(0, s * 0.3, 0)
		L.rod(ms, T, piv, at, 0.06, L.rp(U.STEEL), 5)
		L.rod(ms, T, piv, piv.lerp(at, 0.55), 0.1, L.rp(U.DARK), 6)
		L.bx(ms, T, 1.4, 1.75, 0.35 + s * 0.45 - 0.08, 0.35 + s * 0.45 + 0.08, 1.25, 2.1, L.rp(U.HULL_D))  # trunnion cheeks
	# pipe rack on the right side: six drill rods in a cradle
	var rk := M.part(S, 1.3)
	for i in 3:
		for j in 2:
			L.rod(rk, T, Vector3(-0.9, 0.95 + i * 0.13 - 0.13, 1.33 + j * 0.13), Vector3(2.2, 0.95 + i * 0.13 - 0.13, 1.33 + j * 0.13), 0.06, L.rp(U.STEEL), 6)
	for x: float in [-0.6, 0.6, 1.9]:
		L.bx(rk, T, x - 0.04, x + 0.04, 0.72, 1.2, 1.25, 1.62, L.rp(U.HULL_D))


# ====================================================================== MB-03 VIPER
## Tracked auger borer after pipe-jacking auger machines: low hull with a cab at the rear, thrust collar and a large
## tapered auger with spiral flights and carbide picks at the front, spoil chute, side cooling louvres.
static func mb_viper(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.2, 1.0, 1.05, 0.5, 0.8, 6, 0.26, false)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(DRAB)
	var dk: Array = L.rp(U.HULL_D)
	L.bx(pt, T, -3.2, 1.0, -0.8, 0.8, 0.4, 0.95, dk)
	L.bx(pt, T, -3.3, 1.2, -1.2, 1.2, 0.9, 1.95, sk, Vector3(0.0, 0.0, 0.14))                 # hull
	# cab at the rear with wrap windows and roof hatch
	var CZ := 2.9
	L.bx(pt, T, -3.3, -1.5, -1.05, 1.05, 1.95, CZ, sk, Vector3(0.45, 0.1, 0.12))
	var wf := func(y: float, t: float) -> Vector3: return Vector3(-1.49 - 0.45 * t, y * (1.0 - 0.11 * t), 1.95 + (CZ - 1.95) * t)
	U._pane(pt, T, [wf.call(-0.9, 0.88), wf.call(0.9, 0.88), wf.call(0.9, 0.2), wf.call(-0.9, 0.2)], Vector3(-2.4, 0, 2.4), true)
	for s: float in [-1.0, 1.0]:
		U._pane(pt, T, [Vector3(-2.1, s * 0.95, CZ - 0.1), Vector3(-3.0, s * 0.95, CZ - 0.1), Vector3(-3.0, s * 1.045, 2.25), Vector3(-1.8, s * 1.045, 2.25)], Vector3(-2.4, 0, 2.4), false)
		var yy := s * 1.212
		var nl := Vector3(0, s, 0.1)
		for i in 5:      # cooling louvres
			M.dline(pt, T, Vector3(-0.9, yy - s * 0.02 * i, 1.15 + i * 0.13), Vector3(0.7, yy - s * 0.02 * i, 1.15 + i * 0.13), U.HOLE, nl)
		U._rect(pt, T, [Vector3(-1.3, yy - s * 0.02, 1.8), Vector3(-2.6, yy - s * 0.02, 1.8), Vector3(-2.6, yy, 1.05), Vector3(-1.3, yy, 1.05)], U.SEAM, nl)       # service door
		M.dpx(pt, T, Vector3(-1.45, yy, 1.45), U.STEEL, nl)
		for i in 3:
			M.dline(pt, T, Vector3(-2.9 - i * 0.1, yy, 1.1), Vector3(-2.9 - i * 0.1, yy, 1.3), U.STENCIL, nl)
		U._rivets(pt, T, Vector3(1.1, yy, 0.96), Vector3(-3.2, yy, 0.96), 14, nl)
		L.rod(pt, T, Vector3(0.2, s * 0.95, 1.5), Vector3(1.6, s * 0.75, 1.45), 0.08, L.rp(U.STEEL), 5)        # thrust ram to the collar
		L.rod(pt, T, Vector3(0.2, s * 0.95, 1.5), Vector3(0.9, s * 0.85, 1.47), 0.13, L.rp(U.DARK), 6)
		M.dpx(pt, T, Vector3(-3.312, s * 0.95, 1.2), U.RED, BACK)
	M.dpoly(pt, T, [Vector3(0.6, -0.6, 1.97), Vector3(-0.7, -0.6, 1.97), Vector3(-0.7, 0.6, 1.97), Vector3(0.6, 0.6, 1.97)], U.TEAMG, UP, true)
	U6.hatchc(pt, T, Vector3(-2.5, 0.0, CZ), 0.3, 0.28)
	L.cylz(pt, T, -3.0, 0.7, CZ, CZ + 0.14, 0.09, L.rp(U.HAZ), 6, {"edge": false})
	G._whip(pt, T, Vector3(-3.1, -0.8, CZ), 1.0)
	U5._grille(pt, T, -1.3, -0.85, -0.9, 0.9, 1.97)
	L.cylz(pt, T, -1.1, 1.0, 1.95, 2.5, 0.07, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(pt, T, Vector3(-1.1, 1.0, 2.52), U.STAIN, UP)
	# spoil chute out of the right side with a hazard lip
	L.bx(pt, T, 0.6, 1.1, 1.2, 1.7, 0.6, 1.0, dk)
	M.dline(pt, T, Vector3(0.6, 1.712, 0.98), Vector3(1.1, 1.712, 0.98), U.HAZ, Vector3(0, 1, 0))
	# drive collar: dark gearbox, tan thrust ring with bolts
	var ag := M.part(S, 1.4)
	var AZ := 1.3
	L.cylf(ag, T, 1.2, 1.7, 0.95, AZ, L.rp(U.DARK), 16, {"edge": false}, 0.95)
	L.cylf(ag, T, 1.7, 2.0, 1.08, AZ, L.rp(TANY), 16, {"edge": false}, 1.08)
	for k in 12:
		var an := TAU * k / 12.0
		M.dpx(ag, T, Vector3(1.85, cos(an) * 1.09, AZ + sin(an) * 1.09), U.DARK, Vector3(0, cos(an), sin(an)))
	# auger: tapered core with nine raised flights, picks on each flight, pilot bit
	if P.off():
		return
	ag = P.rpt(M.part(S, 1.4))
	var tph := P.ph(6)
	var x := 2.0
	var r := 0.92
	for i in 9:
		var r2 := r - 0.085
		L.cylf(ag, T, x, x + 0.14, r, AZ, L.rp(Color8(176, 176, 170)), 14, {"edge": false}, r - 0.02)          # flight
		L.cylf(ag, T, x + 0.14, x + 0.36, r - 0.16, AZ, L.rp(Color8(104, 104, 100)), 14, {"edge": false}, r2 - 0.16)   # root
		for k in 6:
			var an := TAU * k / 6.0 + i * 0.5 + tph
			M.dpx(ag, T, Vector3(x + 0.07, cos(an) * (r + 0.01), AZ + sin(an) * (r + 0.01)), U.WHITE, Vector3(0, cos(an), sin(an)))
		x += 0.36
		r = r2
	L.cylf(ag, T, x, x + 0.5, r - 0.05, AZ, L.rp(Color8(150, 150, 144)), 12, {"edge": false}, 0.04)


# ====================================================================== UA-03 BASILISK
## Small unmanned strike jet: chined body, dorsal intake, cropped swept wing with team-colour tips, single fin, tail
## sting with a sensor, closed lift-fan doors for bunker launch, sensor window in the nose.
static func basilisk(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, JET, [[4.6, 0.04, 0.03], [3.2, 0.42, 0.26], [1.0, 0.72, 0.4], [-1.8, 0.7, 0.38], [-3.4, 0.45, 0.26]])
	# wings: inner panel then cropped outer panel
	U10._wings(pt, T, 1.6, 3.4, 1.5, 0.6, 4.4, 2.6, 0.0, 0.0, 0.12, JET, 0.0, true)
	for s: float in [-1.0, 1.0]:
		var tp := func(u: float, c: float) -> Vector3:
			var rl := Vector3(1.6, s * 0.6, 0.0)
			var rt := Vector3(-1.8, s * 0.6, 0.0)
			var tl := Vector3(-1.0, s * 4.4, 0.0)
			var tt := Vector3(-2.5, s * 4.4, 0.0)
			return rl.lerp(tl, u).lerp(rt.lerp(tt, u), c) + Vector3(0, 0, lerpf(0.08, 0.045, u))
		M.dpoly(pt, T, [tp.call(0.74, 0.03), tp.call(1.0, 0.03), tp.call(1.0, 0.97), tp.call(0.74, 0.97)], U.TEAMG, UP, true)
		M.dline(pt, T, tp.call(0.0, 0.3), tp.call(0.72, 0.3), JET.darkened(0.35), UP)                          # spar seam
		M.dline(pt, T, tp.call(0.3, 0.02), tp.call(0.3, 0.7), JET.darkened(0.35), UP)
		M.dline(pt, T, tp.call(0.08, 0.72), tp.call(0.7, 0.72), U.DARK, UP)                                    # flap hinge
		M.dline(pt, T, tp.call(0.4, 0.72), tp.call(0.4, 1.0), U.DARK, UP)
		M.dline(pt, T, tp.call(0.74, 0.5), tp.call(1.0, 0.5), TANY, UP)                                         # formation strip
		# tailplane
		var q := [Vector3(-2.2, s * 0.5, 0.05), Vector3(-3.3, s * 1.9, 0.05), Vector3(-3.9, s * 1.9, 0.05), Vector3(-3.5, s * 0.5, 0.05)]
		M.prism(pt, T, q, Vector3(0, 0, -0.07), L.rp(JET))
		# wing-root missile rail with a missile
		L.bx(pt, T, -0.8, 0.9, s * 2.2 - 0.04, s * 2.2 + 0.04, -0.2, -0.05, L.rp(U.DARK))
		U10._fus(pt, T, [[1.5, 0.02], [1.3, 0.08], [-0.9, 0.08]], -0.28, U.WHITE.darkened(0.12), 6, s * 2.2)
		# closed lift-fan door outline and body seam
		U._rect(pt, T, [Vector3(1.2, s * 0.12, 0.4), Vector3(0.2, s * 0.12, 0.4), Vector3(0.2, s * 0.55, 0.3), Vector3(1.2, s * 0.55, 0.3)], JET.darkened(0.4), Vector3(0, s * 0.3, 1))
		M.dline(pt, T, Vector3(3.0, s * 0.44, 0.02), Vector3(-3.2, s * 0.6, 0.02), JET.darkened(0.35), Vector3(0, s, 0.2))
	# dorsal intake, fin with team cap, tail sting
	M.loft(pt, T, [[0.1, PackedVector2Array([Vector2(-0.34, 0.34), Vector2(-0.24, 0.66), Vector2(0.24, 0.66), Vector2(0.34, 0.34)])], [-2.4, PackedVector2Array([Vector2(-0.36, 0.3), Vector2(-0.22, 0.55), Vector2(0.22, 0.55), Vector2(0.36, 0.3)])]], L.rp(JET), {"edge": false})
	M.dpoly(pt, T, [Vector3(0.11, -0.3, 0.38), Vector3(0.11, -0.22, 0.63), Vector3(0.11, 0.22, 0.63), Vector3(0.11, 0.3, 0.38)], U.HOLE, FWD)
	U10._fin(pt, T, -1.4, -3.3, 0.5, 2.3, 1.3, 0.0, JET, 0.1)
	M.dpoly(pt, T, [Vector3(-2.75, -0.06, 2.3), Vector3(-2.55, -0.06, 2.0), Vector3(-3.6, -0.06, 2.0), Vector3(-3.84, -0.06, 2.3)], U.TEAMG, Vector3(0, -1, 0), true)
	M.dpoly(pt, T, [Vector3(-2.75, 0.06, 2.3), Vector3(-2.55, 0.06, 2.0), Vector3(-3.6, 0.06, 2.0), Vector3(-3.84, 0.06, 2.3)], U.TEAMG, Vector3(0, 1, 0), true)
	M.dline(pt, T, Vector3(-2.9, -0.06, 0.6), Vector3(-3.7, -0.06, 1.9), U.DARK, Vector3(0, -1, 0))                 # rudder hinge
	L.rod(pt, T, Vector3(-3.3, 0.0, 0.25), Vector3(-5.2, 0.0, 0.3), 0.07, L.rp(U.HULL_D), 6)                       # tail sting
	M.dpx(pt, T, Vector3(-5.22, 0.0, 0.3), TANY, BACK)
	# exhaust nozzle with a short plume, nose sensor window, pitot, anti-collision lamp
	var en := M.part(S, 1.2)
	L.cylf(en, T, -3.9, -3.3, 0.3, 0.0, L.rp(Color8(70, 62, 58)), 12, {"edge": false}, 0.38)
	if float(a.get("burn", 1.0)) > 0.0:
		var fl := M.part(S, 1.25)
		for e: Array in [[0.0, 0.5, 0.26, 0.2, Color8(240, 248, 255)], [0.5, 1.3, 0.2, 0.04, Color8(140, 196, 250)]]:
			var c: Color = e[4]
			L.cylf(fl, T, -3.9 - float(e[1]), -3.9 - float(e[0]), float(e[3]), 0.0, [c, c, c, c, c], 10, {"edge": false}, float(e[2]))
	M.dpoly(pt, T, [Vector3(3.9, -0.12, 0.13), Vector3(3.3, -0.26, 0.26), Vector3(3.3, 0.26, 0.26), Vector3(3.9, 0.12, 0.13)], U.GL_DEEP, UP)
	M.dline(pt, T, Vector3(3.8, -0.06, 0.15), Vector3(3.5, -0.12, 0.23), U.GL_GLARE, UP)
	L.rod(pt, T, Vector3(4.6, 0.0, 0.0), Vector3(5.1, 0.0, 0.0), 0.02, L.rp(U.STEEL), 3)
	M.dpx(pt, T, Vector3(-0.8, 0.0, 0.62), U.RED, UP)


# ====================================================================== PINPOINT
## Target-designation aircraft: dark delta with team-colour upper wings, three sensor masts carrying domes joined by a
## green ranging triangle, four amber sensor pods on the leading edges, green designator turret under the nose.
static func pinpoint(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, NAVY, [[4.2, 0.05, 0.04], [2.8, 0.5, 0.3], [0.6, 0.8, 0.46], [-2.0, 0.8, 0.42], [-3.2, 0.55, 0.28]])
	U10._wings(pt, T, 2.2, 4.6, 1.2, 0.6, 4.0, 3.4, 0.0, 0.0, 0.13, NAVY, 0.0, true)
	var dome := func(p: Vector3, r: float) -> void:
		L.cylz(pt, T, p.x, p.y, p.z, p.z + r * 0.5, r, L.rp(Color8(150, 154, 152)), 10, {"edge": false})
		L.cylz(pt, T, p.x, p.y, p.z + r * 0.5, p.z + r * 0.95, r, L.rp(Color8(176, 180, 178)), 10, {"edge": false}, r * 0.45)
	var tops: Array = []
	for s: float in [-1.0, 1.0]:
		var rl := Vector3(2.2, s * 0.6, 0.0)
		var rt := Vector3(-2.4, s * 0.6, 0.0)
		var tl := Vector3(-1.2, s * 4.0, 0.0)
		var tt := Vector3(-2.4, s * 4.0, 0.0)
		var tp := func(u: float, c: float) -> Vector3: return rl.lerp(tl, u).lerp(rt.lerp(tt, u), c) + Vector3(0, 0, lerpf(0.085, 0.05, u))
		M.dpoly(pt, T, [tp.call(0.05, 0.12), tp.call(0.95, 0.12), tp.call(0.95, 0.68), tp.call(0.05, 0.68)], U.TEAMG, UP, true)
		M.dline(pt, T, tp.call(0.05, 0.4), tp.call(0.95, 0.4), NAVY, UP)
		M.dline(pt, T, tp.call(0.5, 0.12), tp.call(0.5, 0.68), NAVY, UP)
		M.dline(pt, T, tp.call(0.1, 0.75), tp.call(0.95, 0.75), U.DARK, UP)
		for i in 4:      # vent slots near the root
			M.dline(pt, T, tp.call(0.1, 0.8 + i * 0.045), tp.call(0.3, 0.8 + i * 0.045), U.HOLE, UP)
		# two amber sensor pods on the leading edge
		for u: float in [0.35, 0.75]:
			var p := rl.lerp(tl, u)
			U10._fus(pt, T, [[p.x + 0.5, 0.06], [p.x + 0.3, 0.2], [p.x - 0.3, 0.2]], 0.0, AMBER, 8, p.y)
			L.cylf(pt, T, p.x - 0.5, p.x - 0.3, 0.14, 0.0, L.rp(U.DARK), 8, {"edge": false}, 0.2, p.y)
		# canted fin
		var q := [Vector3(-1.2, s * 0.75, 0.3), Vector3(-2.5, s * 1.5, 1.9), Vector3(-3.3, s * 1.5, 1.9), Vector3(-3.1, s * 0.75, 0.3)]
		var nrm := Vector3(0, s * 0.9, -0.42)
		var qq: Array = []
		for v: Vector3 in q:
			qq.append(v + nrm * 0.05)
		M.prism(pt, T, qq, nrm * -0.1, L.rp(NAVY.darkened(0.1)))
		# rear mast on the wing with a dome
		var mb: Vector3 = tp.call(0.7, 0.6)
		var mt: Vector3 = mb + Vector3(-0.2, 0, 1.9)
		L.rod(pt, T, mb, mt, 0.09, L.rp(U.HULL_D), 6)
		L.bx(pt, T, mb.x - 0.2, mb.x + 0.2, mb.y - 0.18, mb.y + 0.18, mb.z, mb.z + 0.2, L.rp(U.DARK))
		dome.call(mt, 0.3)
		tops.append(mt + Vector3(0, 0, 0.15))
		M.dpx(pt, T, tl + Vector3(-0.5, s * 0.02, 0.05), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		# engine nozzle each side of the tail
		L.cylf(pt, T, -3.7, -3.1, 0.22, 0.05, L.rp(Color8(70, 62, 58)), 10, {"edge": false}, 0.3, s * 0.38)
		for e: Array in [[0.0, 0.4, 0.2, 0.15, Color8(240, 248, 255)], [0.4, 1.0, 0.15, 0.03, Color8(140, 196, 250)]]:
			var c: Color = e[4]
			L.cylf(pt, T, -3.7 - float(e[1]), -3.7 - float(e[0]), float(e[3]), 0.05, [c, c, c, c, c], 8, {"edge": false}, float(e[2]), s * 0.38)
	# centre mast (tallest) with dome, braced
	var cm := Vector3(-0.4, 0.0, 0.5)
	var ct := cm + Vector3(-0.3, 0, 3.1)
	L.rod(pt, T, cm, ct, 0.12, L.rp(U.HULL_D), 6)
	L.bx(pt, T, cm.x - 0.35, cm.x + 0.35, -0.3, 0.3, 0.42, 0.7, L.rp(U.DARK))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, cm + Vector3(0.8, s * 0.5, -0.05), cm.lerp(ct, 0.55), 0.035, L.rp(U.STEEL_D), 4)
	dome.call(ct, 0.36)
	tops.append(ct + Vector3(0, 0, 0.18))
	# ranging triangle between the three domes
	var bm := M.part(S, 1.6)
	for i in 3:
		M.dline(bm, T, tops[i], tops[(i + 1) % 3], LASER)
		M.dpx(bm, T, tops[i], Color8(200, 255, 230))
	# cockpit glazing, spine equipment, hatches
	M.dpoly(pt, T, [Vector3(3.2, -0.16, 0.24), Vector3(2.3, -0.36, 0.36), Vector3(2.3, 0.36, 0.36), Vector3(3.2, 0.16, 0.24)], U.GL_DEEP, Vector3(0.15, 0, 1))
	M.dline(pt, T, Vector3(3.2, 0.0, 0.25), Vector3(2.3, 0.0, 0.37), U.FRAME, UP)
	M.dline(pt, T, Vector3(3.0, -0.1, 0.27), Vector3(2.6, -0.2, 0.33), U.GL_GLARE, UP)
	L.bx(pt, T, 0.6, 1.8, -0.3, 0.3, 0.44, 0.62, L.rp(NAVY.darkened(0.15)), Vector3(0.3, 0.2, 0.08))
	for i in 4:
		M.dline(pt, T, Vector3(0.8 + i * 0.22, -0.2, 0.635), Vector3(0.8 + i * 0.22, 0.2, 0.635), U.HOLE, UP)
	U6.hatchc(pt, T, Vector3(-1.4, 0.0, 0.42), 0.25, 0.22)
	L.rod(pt, T, Vector3(4.2, 0.0, 0.0), Vector3(4.9, 0.0, 0.0), 0.02, L.rp(U.STEEL), 3)
	# green designator turret under the nose
	L.cylz(pt, T, 2.9, 0.0, -0.5, -0.2, 0.26, L.rp(U.DARK), 10, {"edge": false}, 0.2)
	M.dpoly(pt, T, [Vector3(3.17, -0.12, -0.42), Vector3(3.17, 0.12, -0.42), Vector3(3.17, 0.12, -0.24), Vector3(3.17, -0.12, -0.24)], LASER, FWD)
