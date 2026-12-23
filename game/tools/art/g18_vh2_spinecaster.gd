extends RefCounted
## G18 Vhessar v2 (M3, builder b6-harness): Spinecaster, Ritual-soldier caste ranged soldier, the Fang's caste-mate.
## SPEC_v2 row: wide war-hood, 2.8 m, war-harness and a forearm venom launcher (bronze-and-alloy) that fires acid
## spines; barrage signature (Q4 Q11). Owner answers used: Q1 A apex predator, Q2 A line soldier ~2.8 m, Q4 war-harness
## (Ritual soldier), Q7 A palette, Q8 A hunt (hood flare, venom marks prey), Q9 A biped + heavy tail, Q10 A wide war-hood
## with the eye-mark, NO horns, Q11 A + C (bites; venom launcher). v1 sets kept: spine_volley (attack), spine_barrage
## (signature), kneel_cover (defense).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const NAME := "Spinecaster"
const SIZE_M := 2.77
const CELL := Vector2i(80, 83)
const PIV := Vector2(40, 61)
const SPRITE_CANVAS := Vector2i(96, 64)
const SP := {"h": 3.25, "bulk": 1.05, "hood_w": 1.5, "hood_h": 0.85, "tail": 1.2, "bands": 6.0, "head_k": 1.4}


## a: predator pose keys + ward 0..1 (launcher plates splayed), load 0..1 (magazine), fire "volley" / "barrage".
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, HL.hood1x(SP, a), a)
	var k: float = r.k
	var bu := float(SP.bulk)
	var Tw := K.W(T)
	HL.war_harness(S, r, SP, Tw, {"skulls": 3})
	HL.quiver(S, r, SP, Tw)
	var L := HL.launcher(S, r.Ter, k, bu, float(a.get("ward", 0.0)), float(a.get("load", 1.0)))
	var mu := M.wm(r.Ter, L.muzzle)
	var fd := (M.wm(r.Ter, Vector3(0, 0, -1)) - M.wm(r.Ter, Vector3.ZERO)).normalized()
	var fire: String = a.get("fire", "")
	var rc := float(a.get("reach", 1.0))   # M4: how far the spines have flown (1 = the concept frame)
	if fire == "volley":   # a salvo of five spines streaks out along the arm
		HL.burst(S, Tw, mu, 0.32, 6600)
		var sd := fd.cross(Vector3(0, 0, 1)).normalized()
		for i in 5:
			var dist := (0.6 + 0.36 * i) * rc
			var p := mu + fd * dist + sd * (float(i) - 2.0) * 0.1 * (1.0 + 0.4 * i) + Vector3(0, 0, (0.14 if i % 2 == 0 else -0.1) * (0.6 + 0.3 * i))
			HL.spine_shot(S, Tw, p, fd, 0.5 * k, 0.3 + 0.08 * i, k)
	elif fire == "barrage":   # feet planted, a fan of seven spines climbs into the sky in two layers
		HL.burst(S, Tw, mu, 0.4, 6700, true)
		for i in 7:
			var upper := i >= 4
			var j := float(i - 4) if upper else float(i)
			var nn := 3.0 if upper else 4.0
			var ph := lerpf(-0.62, 0.62, j / (nn - 1.0)) + (0.12 if upper else 0.0)
			var d := Vector3(0.28, sin(ph), cos(ph)).normalized()
			var dist := ((1.95 + 0.25 * H.rnd(6710 + i)) if upper else (0.95 + 0.25 * H.rnd(6720 + i))) * rc
			HL.spine_shot(S, Tw, mu + d * dist, d, 0.5 * k, 0.6 * minf(1.0, rc), k)
	if fire == "barrage" or a.has("ring"):   # the venom-light seed ring under the planted feet (ring 0..1 = spread)
		var rg := float(a.get("ring", 1.0))
		HL.ground_ring(S, Tw, M.wm(Tw, Vector3(0.05, 0, 0)), (0.45 + 0.5 * rg) * k, 0.03, K.ACID, 0.22, 6, 6730)
		HL.motes(S, Tw, M.wm(Tw, Vector3(0.05, 0, 0)), 0.9 * k, 0.5 * rg, 10, 6740)
	if a.has("puff"):   # muzzle flash / smoke after the shot
		HL.burst(S, Tw, mu, float(a.puff), 6750)
	r["muzzle"] = mu
	return r


## Concept-sheet poses: neutral (turnaround), spine volley, spine barrage (signature), kneel cover, strike-bite.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.45, "tongue": 0.7, "lean": 0.12, "crouch": 0.15, "hp": 0.1, "ra": [0.6, 0.3, 1.25], "la": [0.35, 0.35, 0.9]},
		"volley": {"flare": 0.85, "jaw": 0.35, "lean": 0.02, "crouch": 0.3, "ph": 0.15, "stride": 1.0, "hp": -0.05, "tail": 0.3,
			"ra": [1.78, 0.1, 0.0], "la": [1.1, 0.45, 1.3], "fire": "volley", "load": 0.2},
		"barrage": {"flare": 1.0, "jaw": 0.7, "lean": -0.28, "crouch": 0.4, "hp": -0.45, "tail": -0.3,
			"ra": [2.9, 0.18, 0.05], "la": [0.5, 0.95, 0.6], "fire": "barrage", "load": 0.0},
		"cover": {"kneel": 1.0, "crouch": 0.2, "flare": 0.6, "hp": 0.25, "tail": 0.5, "lean": 0.1,
			"ra": [1.25, -0.35, 1.45], "la": [0.3, 0.3, 1.5], "ward": 1.0},
		"bite": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.12, "crouch": 0.35, "ph": 0.35, "stride": 1.3,
			"ra": [-0.35, 0.45, 1.2], "la": [1.2, 0.5, 0.4]},
	}


## In-game animated sets (M4). Key frames are the approved concept poses (neutral, volley, barrage, cover, bite).
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(HL.with(nu, {"bob": 0.015 * sin(t), "flare": 0.45 + 0.1 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.3 * sin(t),
			"hy": 0.12 * sin(t), "hp": 0.1 - 0.04 * sin(t), "ra": [0.6 + 0.05 * sin(t), 0.3, 1.25 - 0.06 * sin(t)], "la": [0.35, 0.35, 0.9 + 0.08 * sin(t)]}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(HL.with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.32, "bob": 0.03 * cos(2.0 * t), "lean": 0.18, "tail": 0.4 * sin(t),
			"hy": 0.08 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "flare": 0.45,
			"la": [0.35 - 0.35 * sin(t), 0.3, 0.9], "ra": [0.6 + 0.1 * sin(t), 0.3, 1.25]}))
	# spine volley: ready, hood-flare wind-up (hiss, launcher cocked back), the salvo leaves the muzzle, the salvo
	# streaks out (concept frame), recoil, recover (magazine reloading)
	var vo: Dictionary = P.volley
	var vol: Array = [
		HL.with(HL.mix(nu, vo, 0.3), {"flare": 0.7, "fire": null, "load": 1.0}),
		HL.with(HL.mix(nu, vo, 0.5), {"flare": 1.0, "jaw": 0.9, "tongue": 0.0, "hp": -0.3, "lean": -0.08, "ra": [1.1, 0.2, 0.9], "fire": null, "load": 1.0}),
		HL.with(vo, {"reach": 0.4, "load": 0.6}),
		HL.with(vo, {"reach": 0.75}),
		HL.with(vo, {"fire": null, "puff": 0.25, "ra": [2.05, 0.12, 0.35], "flare": 0.8, "lean": -0.05}),
		HL.with(HL.mix(nu, vo, 0.2), {"fire": null, "flare": 0.55, "load": 0.6}),
	]
	# spine barrage: ready, plants the feet (seed ring kindles), rears with the launcher thrown up (wind-up, hood
	# flared), the fan leaves the muzzle, climbs (concept frame), the upper layer arcs away, smoke, recover
	var ba: Dictionary = P.barrage
	var bar: Array = [
		HL.with(nu, {"flare": 0.6}),
		HL.with(HL.mix(nu, ba, 0.35), {"fire": null, "ring": 0.2, "flare": 0.9, "load": 1.0, "ra": [1.6, 0.2, 0.6]}),
		HL.with(HL.mix(nu, ba, 0.85), {"fire": null, "ring": 0.5, "flare": 1.0, "jaw": 1.0, "load": 1.0}),
		HL.with(ba, {"reach": 0.35, "ring": 0.7, "load": 0.4}),
		HL.with(ba, {"reach": 0.7, "ring": 0.9}),
		ba,
		HL.with(ba, {"fire": null, "ring": 1.0, "puff": 0.3, "jaw": 0.5}),
		HL.with(HL.mix(ba, nu, 0.6), {"fire": null, "flare": 0.6, "load": 0.4}),
	]
	# kneel cover: drops to one knee, launcher plates splay into the ward; holds
	var cv: Dictionary = P.cover
	var cov: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		cov.append(HL.mix(HL.with(nu, {"kneel": 0.0, "ward": 0.0}), cv, t))
	# death: recoil, stagger, knees buckle, crumples back; eyes and the launcher magazine glow fade
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(HL.with(nu, {"crouch": [0.1, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "load": [1.0, 1.0, 0.6, 0.4, 0.2, 0.0][j], "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j],
			"jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j], "flare": [0.95, 0.6, 0.35, 0.2, 0.1, 0.05][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j],
			"tail": 0.3 * f, "lean": 0.12 - 0.1 * f, "ra": [0.6 + 0.8 * f, 0.3 + 0.5 * f, 1.25 - 0.6 * f], "la": [0.35 + 0.9 * f, 0.35 + 0.5 * f, 0.9 - 0.4 * f]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"spine_volley": {"kind": "attack", "fps": 10, "loop": false, "frames": vol},
		"spine_barrage": {"kind": "signature", "fps": 9, "loop": false, "frames": bar},
		"kneel_cover": {"kind": "defense", "fps": 8, "loop": false, "frames": cov},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## The venom launcher alone (kit close-up).
static func kit() -> Dictionary:
	return {
		"launcher": func(S: Array) -> void:
			var Te := M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), 0.0, -PI / 2.0)
			HL.launcher(S, Te, 3.25 / 2.8, 1.05, 0.0, 1.0),
	}
