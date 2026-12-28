extends RefCounted
## G18 Vhessar v2 pilot 1: Fang, Ritual-soldier caste line warrior (boarding + Duels). Owner v2 answers: Q1 A apex
## predator, Q2 A 2.8 m, Q4 war-harness (Ritual soldier), Q7 A palette, Q8 A hunt (tongue taste, hood flare before
## strikes), Q9 A biped + heavy tail, Q10 A wide war-hood with cobra marking, NO horns, Q11 A+C bite + fang-glaive
## with a venom channel. Signature (kept from v1 slot): board leap.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const NAME := "Fang"
const SIZE_M := 2.68
const CELL := Vector2i(100, 90)
const PIV := Vector2(50, 64)

const SPRITE_CANVAS := Vector2i(96, 64)
const SP := {"h": 3.15, "bulk": 1.1, "hood_w": 1.5, "hood_h": 0.85, "tail": 1.2, "bands": 6.0, "head_k": 1.4}


## a: predator pose keys + gd (glaive direction, body-yaw frame), gs (blade side), venom 0..1.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	if a.has("air"):   # airborne (board leap): the whole body leaves the ground, legs tuck
		T = M.pose(T.o, float(T.yaw), Vector3(0, 0, float(a.air)))
	var r := K.predator(S, T, HL.hood1x(SP, a), a)
	var k: float = r.k
	var bu := float(SP.bulk)
	var Tb: Dictionary = r.T
	var Tw := K.W(T)
	var gp := M.part(S, 1, 0.03)
	var lea: Array = K.rp(K.LEATHER)
	var brz: Array = K.rp(K.BRONZE)
	# war-harness: two crossed straps over chest and back, bronze studs, a heavy bronze-plated belt
	G.strap(gp, Tb, k, bu, 0.5, 0.3, 0.022 * k, lea)
	G.strap(gp, Tb, k, bu, 0.5, -0.3, 0.022 * k, lea)
	G.studs(gp, Tb, k, bu, 0.5, 0.3, [PI * 0.82, PI * 1.18, PI * 0.15], 0.05 * k, brz)
	G.strap(gp, Tb, k, bu, 0.07, 0.0, 0.05 * k, lea, 1.08)
	G.studs(gp, Tb, k, bu, 0.07, 0.0, [PI * 0.75, PI, PI * 1.25, PI * 0.5, PI * 1.5], 0.07 * k, brz)
	G.kilt(gp, Tb, Tw, k, bu, 0.04, 0.62, [PI, 0.0], 0.55)
	if not K.HD:   # M4, 1x only: short team hip flaps so the team colour reads in the side facings (SPRITE_BRIEF: team
		G.kilt(gp, Tb, Tw, k, bu, 0.04, 0.5, [PI * 0.5, -PI * 0.5], 0.45)   # cloth may be widened at 1x); @2x unchanged
	G.torc(gp, Tb, Vector3(0.12 * k, 0, 0.92 * k), 0.2 * k, 0.025 * k, K.rp(K.BRONZE_L))
	# trophy skulls on the belt: left hip and front-left
	for i in 3:
		var aa := PI * (1.25 + 0.14 * i)
		var top := M.wm(Tb, K.torso_pt(k, bu, 0.03, aa, 1.12))
		var face := (M.wm(Tb, K.torso_pt(k, bu, 0.03, aa, 1.5)) - top)
		face.z = 0.0
		G.skull(gp, Tw, top, top + face.normalized() * 0.04 * k + Vector3(0, 0, -(0.18 + 0.05 * i) * k), 0.07 * k, face.normalized())
	# bronze lamellar on the left (shield-side) shoulder, bone vambraces on both forearms
	G.pauldron(gp, r.Tsl, k, bu, -1.0, brz, 3)
	G.vambrace(gp, r.Tel, k, bu, 0.4 * k)
	G.vambrace(gp, r.Ter, k, bu, 0.4 * k)
	# the fang-glaive in the right hand
	var gd: Vector3 = a.get("gd", Vector3(0.25, 0.1, 1.0))
	var gs: Vector3 = a.get("gs", Vector3(1, 0, 0))
	var yaw := float(T.yaw)
	var wd := gd.rotated(Vector3(0, 0, 1), yaw)
	var ws := gs.rotated(Vector3(0, 0, 1), yaw)
	r["glaive"] = G.glaive(M.part(S, 1, 0.04), Tw, r.rh, wd, ws, k, float(a.get("venom", 1.0)))
	_fx(S, Tw, yaw, k, r, a)
	return r


## M4 effect keys (FX pass only, all off by default so the approved model is unchanged): arc [a0, a1, plane "h"/"v",
## radius, height] (venom-light swing trail), hit (burst radius at the glaive tip), ring 0..1 + fade (seed shockwave
## from the landing point ahead), dust 0..1.
static func _fx(S: Array, Tw: Dictionary, yaw: float, k: float, r: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var fwd := Vector3(1, 0, 0).rotated(Vector3(0, 0, 1), yaw)
	var sd := Vector3(0, 1, 0).rotated(Vector3(0, 0, 1), yaw)
	if a.has("arc"):
		var ar: Array = a.arc
		var c := M.wm(Tw, Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
		var e2 := sd if String(ar[2]) == "h" else Vector3(0, 0, 1)
		for i in 2:
			HL.arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)
	if a.has("hit"):
		HL.burst(S, Tw, (r.glaive as Dictionary).tip, float(a.hit), 3100)
	if a.has("ring"):
		var rg := float(a.ring)
		var c := M.wm(Tw, Vector3.ZERO) + fwd * 0.7 * k
		var fade := float(a.get("fade", 1.0))
		HL.ground_ring(S, Tw, c, (0.35 + 0.85 * rg) * k, 0.045 * fade, K.ACID, 0.0, 0, 3200)
		if rg > 0.3:
			HL.ground_ring(S, Tw, c, (0.2 + 0.7 * rg) * k, 0.03 * fade, K.ACID_D, 0.3, 6, 3210)
		HL.motes(S, Tw, c, (0.3 + 0.8 * rg) * k, 0.9 * rg * fade, 8, 3220)
	if a.has("dust"):
		var dp := M.part(S, 1, 0.0)
		for i in 6:
			var an := TAU * i / 6.0 + 0.4
			var p := M.wm(Tw, Vector3.ZERO) + Vector3(cos(an), sin(an), 0) * (0.45 + 0.3 * float(a.dust)) * k + Vector3(0, 0, 0.05 + 0.15 * float(a.dust))
			HL.rock(dp, Tw, p, Vector3(0.035, 0.035, 0.035), 3300 + i, HL.STONE_D, an)


## Lerp two pose dicts (floats, Vector3 and [a, b, c] arm arrays; other values switch at t = 0.5).
static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p.keys() + q.keys():
		if o.has(key):
			continue
		var has_p := p.has(key)
		var has_q := q.has(key)
		if not (has_p and has_q):
			o[key] = p[key] if has_p else q[key]
			continue
		var x = p[key]
		var y = q[key]
		if (x is float or x is int) and (y is float or y is int):
			o[key] = lerpf(float(x), float(y), t)
		elif x is Vector3 and y is Vector3:
			o[key] = (x as Vector3).lerp(y, t)
		elif x is Array and y is Array and (x as Array).size() == 3 and (x[0] is float or x[0] is int):
			o[key] = [lerpf(float(x[0]), float(y[0]), t), lerpf(float(x[1]), float(y[1]), t), lerpf(float(x[2]), float(y[2]), t)]
		else:
			o[key] = x if t < 0.5 else y
	return o


## Pose p with keys overridden.
static func with(p: Dictionary, o: Dictionary) -> Dictionary:
	var d := p.duplicate()
	for key in o:
		d[key] = o[key]
	return d


## In-game animated sets (M4). Key frames are the approved concept poses (neutral, hiss, sweep, strike, leap).
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(with(nu, {"bob": 0.015 * sin(t), "flare": 0.3 + 0.1 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.3 * sin(t),
			"hy": 0.12 * sin(t), "hp": 0.1 - 0.04 * sin(t), "la": [0.35 + 0.05 * sin(t), 0.35, 0.9 + 0.08 * sin(t)], "gd": Vector3(0.25, 0.05, 1.0 + 0.04 * sin(t))}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.32, "bob": 0.03 * cos(2.0 * t), "lean": 0.18, "tail": 0.4 * sin(t),
			"hy": 0.08 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "flare": 0.3,
			"la": [0.35 - 0.35 * sin(t), 0.3, 0.9], "ra": [0.35 + 0.12 * sin(t), 0.25, 0.7], "gd": Vector3(0.3 + 0.08 * sin(t), 0.05, 1.0)}))
	# glaive combo: ready, hood-flare wind-up (rears, hisses, glaive cocked back), sweep with a venom trail,
	# strike-bite (neck shoots forward) as the blade lands, follow-through, recover
	var hs: Dictionary = P.hiss
	var sw: Dictionary = P.sweep
	var stk: Dictionary = P.strike
	var atk: Array = [
		with(mix(nu, hs, 0.35), {"flare": 0.65}),
		hs,
		with(sw, {"arc": [-1.9, 0.9, "h", 1.75, 1.0]}),
		with(stk, {"hit": 0.4, "arc": [0.4, 1.6, "h", 1.7, 0.85]}),
		with(mix(stk, nu, 0.4), {"flare": 0.85, "jaw": 0.6}),
		with(mix(nu, stk, 0.15), {"flare": 0.5}),
	]
	# board leap: ready, deep crouch wind-up (hood flared), spring, soar with the glaive overhead (concept pose),
	# chop down, slam with a seed shockwave, shockwave spreads, rise
	var lp: Dictionary = P.leap
	var crouch := with(nu, {"crouch": 1.0, "lean": 0.45, "flare": 1.0, "jaw": 0.7, "tongue": 0.0, "hp": -0.2, "tail": 0.5,
		"ra": [-0.5, 0.3, 0.9], "la": [-0.4, 0.35, 0.8], "gd": Vector3(-0.6, 0.15, 0.75), "gs": Vector3(1, 0, 0), "dust": 0.2})
	var slam := with(nu, {"crouch": 1.0, "lean": 0.45, "flare": 1.0, "jaw": 1.0, "tongue": 0.0, "hp": -0.1, "tail": -0.4, "ph": 0.25, "stride": 1.2,
		"ra": [0.75, 0.2, 0.55], "la": [0.95, 0.4, 0.6], "gd": Vector3(1.0, 0.05, -0.62), "gs": Vector3(0, 0, 1)})
	var leap: Array = [
		with(nu, {"flare": 0.55}),
		crouch,
		with(mix(crouch, lp, 0.5), {"air": 0.45, "crouch": 0.3, "ph": 0.1, "stride": 1.0, "lift": 0.2, "dust": 0.8}),
		with(lp, {"air": 0.6, "gd": Vector3(-0.6, 0.55, 0.75)}),
		with(mix(lp, slam, 0.45), {"air": 0.45, "gd": Vector3(0.75, 0.15, 0.55), "arc": [1.5, 0.2, "v", 1.5, 1.3]}),
		with(slam, {"hit": 0.3, "ring": 0.15, "dust": 1.0, "arc": [0.6, -0.5, "v", 1.4, 1.1]}),
		with(slam, {"ring": 0.6, "crouch": 0.9, "flare": 0.85}),
		with(mix(slam, nu, 0.6), {"ring": 1.0, "fade": 0.45, "flare": 0.6}),
	]
	# brace: drops into a low guard, glaive across the front as a bar, hood spread as a threat; holds
	var guard := with(nu, {"crouch": 0.55, "lean": 0.28, "flare": 0.9, "jaw": 0.45, "tongue": 0.0, "hp": 0.05, "tail": 0.5, "ph": 0.6, "stride": 0.9,
		"ra": [0.95, 0.2, 0.75], "la": [1.15, 0.2, 0.95], "gd": Vector3(0.35, -1.0, 0.35), "gs": Vector3(0, 0, 1)})
	var brace: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		brace.append(mix(nu, guard, t))
	# death: hit recoil (head thrown back, hood snaps wide), stagger, knees buckle, falls back and lies still; eyes and
	# venom channel fade to dark
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(with(nu, {"crouch": [0.1, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0, "glow": 1.0 - minf(1.0, t * 1.2),
			"venom": 1.0 - t, "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [0.95, 0.6, 0.35, 0.2, 0.1, 0.05][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.12 - 0.1 * f,
			"ra": [0.35 + 1.0 * f, 0.25 + 0.6 * f, 0.7 - 0.3 * f], "la": [0.35 + 0.9 * f, 0.35 + 0.5 * f, 0.9 - 0.4 * f],
			"gd": Vector3(0.25, 0.05, 1.0).lerp(Vector3(0.2, 1.0, -0.08), f)}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"glaive_combo": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"board_leap": {"kind": "signature", "fps": 9, "loop": false, "frames": leap},
		"brace": {"kind": "defense", "fps": 8, "loop": false, "frames": brace},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Concept-sheet poses: turnaround (neutral), and the four key attacks.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.3, "tongue": 0.7, "lean": 0.12, "crouch": 0.15, "hp": 0.1, "ra": [0.35, 0.25, 0.7], "la": [0.35, 0.35, 0.9], "gd": Vector3(0.25, 0.05, 1.0), "gs": Vector3(0.35, 1, 0)},
		"hiss": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "hp": -0.35, "lean": -0.15, "crouch": 0.25,
			"ra": [-0.6, 0.55, 1.2], "la": [0.9, 0.55, 0.9], "gd": Vector3(-0.7, 0.2, 0.75), "gs": Vector3(0.3, 1, 0)},
		"sweep": {"flare": 0.9, "jaw": 0.55, "twist": -0.45, "lean": 0.1, "crouch": 0.3, "ph": 0.15, "stride": 1.1,
			"ra": [1.45, 0.35, 0.1], "la": [0.4, 0.7, 0.8], "gd": Vector3(0.6, -1.0, 0.15), "gs": Vector3(1, 0.3, 0)},
		"strike": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.12, "crouch": 0.35, "ph": 0.35, "stride": 1.3,
			"ra": [-0.2, 0.35, 0.9], "la": [1.2, 0.5, 0.4], "gd": Vector3(0.35, 0.45, 0.7), "gs": Vector3(1, 0, 0)},
		"leap": {"air": 1.1, "flare": 1.0, "jaw": 0.8, "hp": 0.15, "lean": 0.2, "crouch": 1.0, "ph": 0.25, "stride": 0.7, "lift": 0.5, "tail": 0.6,
			"ra": [2.6, 0.3, 0.3], "la": [2.4, 0.4, 0.5], "gd": Vector3(-0.25, 0.6, 1.0), "gs": Vector3(1, 0, 0)},
	}


## Weapon and kit pieces alone for the sheet's kit panel.
static func kit() -> Dictionary:
	return {
		"glaive": func(S: Array) -> void:
			G.glaive(M.part(S, 1), M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.9), Vector3(0, 0, 1), Vector3(0, 1, 0), 3.15 / 2.8),
		"skull": func(S: Array) -> void:
			G.skull(M.part(S, 1), M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.5), Vector3(0, 0, 0.3), 0.12, Vector3(1, 0, 0)),
	}
