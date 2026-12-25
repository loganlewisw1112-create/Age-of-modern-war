extends RefCounted
## G18 Vhessar v2 (M3, builder b6-harness): Levy, the Thrall-caste cheap swarm infantry. SPEC_v2 row: ragged frill,
## 2.3 m, harness scraps, bone spear and buckler, shrieking swarm rush (Q2 Q4 Q10). Owner answers used: Q1 A predator
## (acid eyes, fangs, tongue, talons), Q2 A Thralls 2.3 m, Q4 war-harness in scraps, Q7 A palette, Q8 A pack hunt
## (the swarm), Q9 A biped + tail, Q10 "a - NO horns" (ragged frill, no hood), Q11 A (every unit bites).
## v1 sets kept: spear_jab (attack), swarm_rush (signature), huddle (defense).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const NAME := "Levy"
const SIZE_M := 2.29
const CELL := Vector2i(84, 66)
const PIV := Vector2(42, 43)
const SPRITE_CANVAS := Vector2i(96, 64)
## Leaner and longer-tailed than the Thrall (fast swarm); hood collapsed (Q10: no hood), frill from the harness lib.
const SP := {"h": 3.05, "bulk": 0.8, "hood_w": 0.24, "hood_h": 0.02, "tail": 1.2, "bands": 8.0, "head_k": 1.3, "hunch": 0.5}


## a: predator pose keys + bristle (frill), sd (spear direction, body-yaw frame), bn (buckler facing, forearm frame),
## fx: "jab" / "rush" / "huddle".
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	HL.thrall_kit(S, r, SP, Tw, a, {"seed": 8000, "collar": false, "skull": false, "rag": 0.42, "scars": 5})
	var sd: Vector3 = a.get("sd", Vector3(0.15, 0.05, 1.0))
	var fw := sd.rotated(Vector3(0, 0, 1), yaw).normalized()
	var tip := HL.spear(S, Tw, r.rh, fw, k, float(a.get("slo", 0.75)), float(a.get("shi", 1.25)))
	var bn: Vector3 = a.get("bn", Vector3(1, -0.5, 0))
	var bc := HL.buckler(S, r.Tel, k, bn.rotated(Vector3(0, 0, 1), yaw), 0.3 * k)
	var fx: String = a.get("fx", "")
	var fwd := Vector3(1, 0, 0).rotated(Vector3(0, 0, 1), yaw)
	if not K.FX:   # M4: the jab streaks, shriek arcs, speed lines, grit and bursts are effects only
		fx = ""
	if fx == "jab":
		HL.burst(S, Tw, tip, 0.3, 8300)
		var pt := M.part(S, 1, 0.08)
		var sd2 := fw.cross(Vector3(0, 0, 1)).normalized()
		for i in 4:
			var o := sd2 * (float(i) - 1.5) * 0.07 + Vector3(0, 0, (0.05 if i % 2 == 0 else -0.05))
			M.dline(pt, Tw, tip - fw * 0.5 + o, tip - fw * (1.3 + 0.15 * i) + o, K.ACID_D)
	elif fx == "rush":
		var mo: Vector3 = r.mouth
		var e1 := fwd.cross(Vector3(0, 0, 1)).normalized()
		var sh := float(a.get("sh", 0.0))   # M4: the shriek arcs travel outward over the sprint cycle
		for i in 3:   # expanding shriek arcs
			HL.arc(S, Tw, mo + fwd * (0.25 + 0.3 * i + 0.3 * sh), e1, Vector3(0, 0, 1), 0.22 + 0.2 * i, -1.3, 1.3, 0.03 + 0.006 * i, K.ACID if i != 1 else K.CRYSTAL)
		HL.speed_lines(S, Tw, M.wm(Tw, Vector3(-0.4, 0, 1.0).rotated(Vector3(0, 0, 1), yaw)), fwd, 1.1, 9, 8400)   # M4: turns with the facing
		var dp := M.part(S, 1, 0.0)
		for i in 6:   # kicked-up grit
			var p := M.wm(Tw, Vector3(-0.5 - 0.35 * H.rnd(8500 + i), (H.rnd(8520 + i) - 0.5) * 0.7, 0.04 + 0.25 * H.rnd(8540 + i)).rotated(Vector3(0, 0, 1), yaw))
			HL.rock(dp, Tw, p, Vector3(0.03, 0.03, 0.03), 8560 + i, HL.STONE_D, float(i))
	elif fx == "huddle":
		HL.burst(S, Tw, bc + Vector3(0.12, 0, 0.1), 0.22, 8600)
	return r


## Concept-sheet poses: neutral (turnaround), spear jab, swarm rush (signature), huddle, pack bite.
static func poses() -> Dictionary:
	return {
		"neutral": {"crouch": 0.2, "lean": 0.1, "hp": 0.1, "tongue": 0.6, "flare": 0.0, "bristle": 0.3,
			"ra": [0.3, 0.2, 0.95], "la": [0.45, 0.35, 1.2], "sd": Vector3(0.12, 0.05, 1.0), "bn": Vector3(1, -0.6, 0)},
		"jab": {"crouch": 0.45, "lean": 0.35, "hp": -0.05, "jaw": 0.6, "flare": 0.0, "bristle": 0.8, "ph": 0.1, "stride": 1.5, "tail": -0.4,
			"ra": [1.55, 0.08, 0.0], "la": [0.5, 0.6, 1.4], "sd": Vector3(1, 0.02, 0.0), "slo": 1.2, "shi": 0.8, "bn": Vector3(1, -0.6, 0), "fx": "jab"},
		"rush": {"crouch": 0.5, "lean": 0.65, "hp": -0.35, "jaw": 1.0, "flare": 0.0, "bristle": 1.0, "ph": 0.3, "stride": 1.7, "lift": 0.55, "tail": 0.4,
			"ra": [1.35, 0.15, 0.3], "la": [0.9, 0.45, 1.3], "sd": Vector3(1, 0.0, -0.06), "slo": 1.0, "shi": 1.0, "bn": Vector3(1, -0.4, 0), "fx": "rush"},
		"huddle": {"crouch": 0.95, "lean": 0.4, "hp": 0.75, "jaw": 0.15, "flare": 0.0, "bristle": 0.0, "tail": 0.9, "glow": 0.8,
			"ra": [0.6, 0.2, 2.0], "la": [1.0, -0.5, 1.25], "sd": Vector3(-0.35, 0.15, 1.0), "bn": Vector3(1, 0.15, 0.15), "fx": "huddle"},
		"bite": {"crouch": 0.4, "lean": 0.2, "neck": 1.0, "hp": -0.1, "jaw": 1.0, "flare": 0.0, "bristle": 1.0, "ph": 0.35, "stride": 1.3,
			"ra": [-0.4, 0.5, 1.0], "la": [1.2, 0.5, 0.9], "sd": Vector3(-0.8, 0.1, 0.45), "bn": Vector3(1, -0.4, 0)},
	}


## In-game animated sets (M4). Key frames are the approved concept poses (neutral, jab, rush, huddle, bite).
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(HL.with(nu, {"bob": 0.015 * sin(t), "bristle": 0.3 + 0.12 * sin(t), "tongue": [0.6, 0.0, 0.85, 0.1][j], "tail": 0.35 * sin(t),
			"hy": 0.18 * sin(t), "hp": 0.1 - 0.04 * sin(t), "la": [0.45 + 0.04 * sin(t), 0.35, 1.2], "sd": Vector3(0.12, 0.05, 1.0 + 0.04 * sin(t))}))
	# run: a low fast lope, spear carried slanted forward, buckler arm pumping, frill half up
	var run: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		run.append(HL.with(nu, {"ph": j / 8.0, "stride": 1.35, "lift": 0.42, "bob": 0.05 * cos(2.0 * t), "lean": 0.4, "crouch": 0.3, "tail": 0.3 * sin(t),
			"hy": 0.06 * sin(t), "hp": -0.1, "tongue": 0.0, "jaw": 0.25, "bristle": 0.5,
			"la": [0.5 - 0.45 * sin(t), 0.35, 1.2], "ra": [0.55 + 0.2 * sin(t), 0.2, 0.9], "sd": Vector3(0.75, 0.05, 0.7), "bn": Vector3(1, -0.5, 0)}))
	# spear jab: ready, wind-up (spear drawn back, frill bristling, jaws open), the lunge at full extension with streaks
	# and a spark at the tip (concept 1), hold, pull back, recover
	var jb: Dictionary = P.jab
	var jab: Array = [
		HL.with(HL.mix(nu, jb, 0.25), {"fx": null, "bristle": 0.5}),
		HL.with(HL.mix(nu, jb, 0.55), {"fx": null, "ra": [0.75, 0.12, 1.5], "lean": 0.1, "hp": -0.25, "jaw": 0.8, "bristle": 1.0, "tail": 0.4}),
		jb,
		HL.with(jb, {"fx": null, "jaw": 0.8}),
		HL.with(HL.mix(jb, nu, 0.45), {"fx": null, "bristle": 0.7}),
		HL.with(HL.mix(nu, jb, 0.15), {"fx": null, "bristle": 0.45}),
	]
	# swarm rush: a shrieking sprint, spear levelled, frill fully up, shriek arcs travelling outward (concept 2); loops
	var ru: Dictionary = P.rush
	var rush: Array = []
	for j in 6:
		var t := TAU * j / 6.0
		rush.append(HL.with(ru, {"ph": j / 6.0, "bob": 0.05 * cos(2.0 * t), "tail": 0.4 + 0.25 * sin(t), "jaw": 0.85 + 0.15 * cos(t), "sh": float(j % 3) / 3.0,
			"la": [0.9 - 0.4 * sin(t), 0.45, 1.3], "ra": [1.35 + 0.08 * sin(t), 0.15, 0.3]}))
	# huddle: crouches small behind the buckler, spear tucked (concept 3); a burst as the guard comes up; holds
	var hu: Dictionary = P.huddle
	var hud: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		hud.append(HL.with(HL.mix(nu, hu, t), {"fx": "huddle" if j == 2 else null}))
	# death: struck (head thrown back, frill flares), stagger, knees buckle, topples back; lies still; eyes fade
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(HL.with(nu, {"crouch": [0.2, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"bristle": [1.0, 0.6, 0.3, 0.1, 0.0, 0.0][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.1 - 0.1 * f,
			"ra": [0.3 + 0.9 * f, 0.2 + 0.6 * f, 0.95 - 0.5 * f], "la": [0.45 + 0.9 * f, 0.35 + 0.5 * f, 1.2 - 0.6 * f],
			"sd": Vector3(0.12, 0.05, 1.0).lerp(Vector3(0.3, 1.0, -0.05), f)}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"run": {"kind": "move", "fps": 13, "loop": true, "frames": run},
		"spear_jab": {"kind": "attack", "fps": 11, "loop": false, "frames": jab},
		"swarm_rush": {"kind": "signature", "fps": 12, "loop": true, "frames": rush},
		"huddle": {"kind": "defense", "fps": 8, "loop": false, "frames": hud},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func kit() -> Dictionary:
	return {
		"spear": func(S: Array) -> void:
			HL.spear(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(0, 0, 1), 3.05 / 2.8),
		"buckler": func(S: Array) -> void:
			HL.buckler(S, M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.15), 0.0, 0.0), 3.05 / 2.8, Vector3(1, 0, 0), 0.3 * 3.05 / 2.8),
	}
