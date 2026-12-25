extends RefCounted
## G18 Vhessar v2 (M3, builder b6-harness): Thrall, the expendable labour caste. SPEC_v2 row: ragged frill, no hood,
## 2.3 m hunched; labourer in scraps of harness with a bone mattock and a basket; build signature (Q2 Q4 Q10).
## Owner answers used: Q1 A apex predator (still a predator: slit acid eyes, fangs, forked tongue, long talons),
## Q2 A Thralls 2.3 m, Q4 war-harness in scraps (ORCH mapping), Q7 A palette, Q9 A biped + heavy tail, Q10 "a - NO
## horns": Thralls have a ragged frill and no hood. v1 sets kept: tool_swing (attack), build (signature), cower (defense).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const NAME := "Thrall"
const SIZE_M := 2.3
const CELL := Vector2i(72, 72)
const PIV := Vector2(36, 45)
const SPRITE_CANVAS := Vector2i(96, 64)
## hood_w / hood_h tiny: the kit hood collapses to a sliver inside the neck (Q10: Thralls have no hood); the frill
## is built by the harness lib instead.
const SP := {"h": 3.1, "bulk": 0.86, "hood_w": 0.24, "hood_h": 0.02, "tail": 1.05, "bands": 7.0, "head_k": 1.32, "hunch": 0.6}


## a: predator pose keys (flare stays 0) + bristle 0..1 (frill), md / ms (mattock direction / pick side, body-yaw
## frame), block 0..1 (build: the stepped block rising ahead), chips (impact).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	HL.thrall_kit(S, r, SP, Tw, a, {"seed": 7000})
	HL.basket(S, r, SP)
	var yaw := float(T.yaw)
	var md: Vector3 = a.get("md", Vector3(0.35, 0.15, -1.0))
	var ms: Vector3 = a.get("ms", Vector3(1, 0, 0))
	var mt := HL.mattock(S, Tw, r.rh, md.rotated(Vector3(0, 0, 1), yaw), ms.rotated(Vector3(0, 0, 1), yaw), k)
	if a.has("chips"):
		var tp: Vector3 = mt.tip
		HL.chips(S, Tw, Vector3(tp.x, tp.y, 0.02), k, 7100)
		HL.burst(S, Tw, Vector3(tp.x, tp.y, 0.05), 0.35, 7150, true)
	if a.has("block"):
		var bc: Vector3 = a.get("bc", Vector3(1.35, 0.0, 0.0))
		HL.stepped_block(S, Tw, M.wm(Tw, bc.rotated(Vector3(0, 0, 1), yaw)), k, float(a.block), 7200, int(a.get("ntier", 3)))
	if a.has("arc"):   # M4: venom-light trail of the swing (FX pass only)
		HL.swing_arc(S, Tw, yaw, k, a.arc)
	if a.has("grit"):
		HL.grit(S, Tw, M.wm(Tw, Vector3.ZERO), k, float(a.grit), 7300)
	return r


## Concept-sheet poses: neutral (turnaround), tool swing wind-up, tool swing impact, build (signature), cower.
static func poses() -> Dictionary:
	return {
		"neutral": {"crouch": 0.2, "lean": 0.1, "hp": 0.15, "tongue": 0.5, "flare": 0.0, "bristle": 0.25,
			"ra": [0.15, 0.25, 0.3], "la": [0.3, 0.3, 0.8], "md": Vector3(0.62, 0.12, -0.72), "ms": Vector3(1, 0, 0.4)},
		"windup": {"crouch": 0.3, "lean": -0.1, "hp": -0.2, "jaw": 0.55, "flare": 0.0, "bristle": 0.7, "tail": 0.3,
			"ra": [2.6, 0.15, 0.6], "la": [2.5, 0.2, 0.7], "md": Vector3(-0.5, 0.0, 0.85), "ms": Vector3(-1, 0, -0.3)},
		"impact": {"crouch": 0.5, "lean": 0.45, "hp": 0.05, "jaw": 0.9, "flare": 0.0, "bristle": 1.0, "tail": 0.5, "ph": 0.2, "stride": 1.0,
			"ra": [1.1, 0.1, 0.15], "la": [1.05, 0.15, 0.25], "md": Vector3(1.0, 0.0, -0.55), "ms": Vector3(0, 0, -1), "chips": true},
		"build": {"crouch": 0.35, "lean": 0.2, "hp": 0.15, "jaw": 0.3, "flare": 0.0, "bristle": 0.6, "tail": -0.3,
			"ra": [1.6, 0.1, 0.3], "la": [1.5, 0.15, 0.4], "md": Vector3(1.0, 0.0, -0.2), "ms": Vector3(0, 0, 1), "block": 0.85},
		"cower": {"crouch": 0.95, "lean": 0.55, "hp": 0.7, "jaw": 0.2, "flare": 0.0, "bristle": 0.0, "tail": 0.9, "glow": 0.75,
			"ra": [2.3, 0.5, 2.3], "la": [2.3, 0.5, 2.3], "md": Vector3(-0.6, 0.3, -0.7), "ms": Vector3(0, 1, 0)},
	}


## In-game animated sets (M4). Key frames are the approved concept poses (neutral, windup, impact, build, cower).
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(HL.with(nu, {"bob": 0.015 * sin(t), "bristle": 0.25 + 0.12 * sin(t), "tongue": [0.6, 0.0, 0.85, 0.1][j], "tail": 0.3 * sin(t),
			"hy": 0.15 * sin(t), "hp": 0.15 - 0.04 * sin(t), "la": [0.3 + 0.05 * sin(t), 0.3, 0.8 + 0.08 * sin(t)]}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(HL.with(nu, {"ph": j / 8.0, "stride": 0.8, "lift": 0.28, "bob": 0.03 * cos(2.0 * t), "lean": 0.15, "tail": 0.4 * sin(t),
			"hy": 0.1 * sin(t), "tongue": 0.6 if j % 4 < 2 else 0.0, "bristle": 0.25,
			"la": [0.3 - 0.35 * sin(t), 0.3, 0.8], "ra": [0.15 + 0.08 * sin(t), 0.25, 0.3], "md": Vector3(0.62, 0.12, -0.72 + 0.05 * sin(t))}))
	# tool swing: ready, wind-up (mattock overhead, frill bristling, hissing: concept 1), the downswing with a trail,
	# impact (pick bites the ground, chips fly: concept 2), follow-through, recover
	var wu: Dictionary = P.windup
	var im: Dictionary = P.impact
	var swing: Array = [
		HL.with(HL.mix(nu, wu, 0.3), {"bristle": 0.5}),
		wu,
		HL.with(HL.mix(wu, im, 0.5), {"chips": null, "arc": [2.0, 0.2, "v", 1.25, 0.9]}),
		HL.with(im, {"grit": 0.6}),
		HL.with(HL.mix(im, nu, 0.3), {"chips": null, "bristle": 0.8}),
		HL.with(HL.mix(nu, im, 0.15), {"chips": null, "bristle": 0.4}),
	]
	# build: raises the mattock, hammers, and a stepped block of bone and stone rises tier by tier with venom light
	# (concept 3 is the third blow); steps back
	var bd: Dictionary = P.build
	var up := HL.with(HL.mix(bd, wu, 0.65), {"block": null, "bristle": 0.5})
	var bld: Array = [
		HL.with(nu, {"bristle": 0.35}),
		up,
		HL.with(bd, {"ntier": 1, "chips": true}),
		HL.with(up, {"block": 0.85, "ntier": 1}),
		HL.with(bd, {"ntier": 2, "chips": true}),
		HL.with(up, {"block": 0.85, "ntier": 2}),
		bd,
		HL.with(HL.mix(bd, nu, 0.55), {"block": 1.0, "bristle": 0.4}),
	]
	# cower: drops small, arms over the head, mattock kept; holds
	var cw: Dictionary = P.cower
	var cow: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		cow.append(HL.mix(nu, cw, t))
	# death: struck (head thrown back, frill flares), sags, knees buckle, pitches forward under the basket and lies
	# still; eyes fade, frill flattens
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(HL.with(nu, {"crouch": [0.2, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": -1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.2, 0.0, 0.2, 0.3, 0.3][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"bristle": [1.0, 0.6, 0.3, 0.1, 0.0, 0.0][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.1 - 0.2 * f,
			"ra": [0.15 + 0.9 * f, 0.25 + 0.5 * f, 0.3], "la": [0.3 + 1.1 * f, 0.3 + 0.5 * f, 0.8 - 0.4 * f],
			"md": Vector3(0.62, 0.12, -0.72).lerp(Vector3(0.4, 1.0, -0.15), f)}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 9, "loop": true, "frames": walk},
		"tool_swing": {"kind": "attack", "fps": 10, "loop": false, "frames": swing},
		"build": {"kind": "signature", "fps": 8, "loop": false, "frames": bld},
		"cower": {"kind": "defense", "fps": 8, "loop": false, "frames": cow},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit close-ups: the mattock alone, and the bone-slat basket on a bare frame is shown from the turnaround instead.
static func kit() -> Dictionary:
	return {
		"mattock": func(S: Array) -> void:
			HL.mattock(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.4), Vector3(0, 0, 1), Vector3(1, 0, 0), 3.1 / 2.8),
	}
