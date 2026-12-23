extends RefCounted
## G18 Vhessar v2, Bulwark (builder b4-armour). The bulkiest caste soldier, about 3.0 m. SPEC_v2 row: "Serpent-forged
## power armour and a hood-shaped tower shield of overlapping scale plates. Wall plant: the shield flares wider."
## Q2 A, Q4 heavy power armour, Q10 A wide war-hood with the eye-mark (Ritual soldier caste), NO horns, Q11 A + C bite +
## short heavy fang-blade. v1 sets kept: idle, walk, shield_bash, wall_plant, block, death; the sheet adds fang_stab.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Bulwark"
const SIZE_M := 3.0
const CELL := Vector2i(92, 84)
const PIV := Vector2(45, 58)
const SP := {"h": 3.54, "bulk": 1.35, "hood_w": 1.5, "hood_h": 0.8, "tail": 1.05, "hunch": 0.15, "head_k": 1.25, "bands": 6.0}


## a: predator pose keys + gd / gs (blade direction / curve side, body-yaw frame), sn / su (shield facing / up, body-yaw
## frame), sc (explicit shield centre, body-yaw frame: planted), sf (shield flare 0..1), wall, bash, spark, stab.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(AL.UPZ, yaw)
	var gl := float(a.get("glow", 1.0))
	AL.armour(S, r, SP, Tw, yaw, {"wt": 1.3, "seed": 7000, "scutes": 6, "lames": 3, "spikes": true, "glow": gl})
	# ---- cobra-hood tower shield on the left arm
	var sn: Vector3 = a.get("sn", Vector3(1, 0.15, 0))
	var su: Vector3 = a.get("su", Vector3(0, 0, 1))
	var nw := sn.normalized().rotated(AL.UPZ, yaw)
	var uw := su.normalized().rotated(AL.UPZ, yaw)
	var c: Vector3 = (r.lh as Vector3) + nw * 0.2 + uw * (0.05 + float(a.get("sz", 0.0)))
	if a.has("sc"):
		var sc: Vector3 = a.sc
		c = base + sc.rotated(AL.UPZ, yaw)
	var sh := AL.cobra_shield(S, Tw, c, nw, uw, float(a.get("sf", 0.0)), 8000, gl)
	r["shield"] = sh
	# ---- short heavy fang-blade in the right hand
	var gd: Vector3 = a.get("gd", Vector3(0.9, 0.15, -0.5))
	var gs: Vector3 = a.get("gs", Vector3(0, 0, 1))
	r["blade"] = AL.fang_blade(S, Tw, r.rh, gd.normalized().rotated(AL.UPZ, yaw), gs.rotated(AL.UPZ, yaw), k, gl)
	# ---- FX
	var wl := float(a.get("wall", 0.0))
	if wl > 0.0:   # the barrier rises from the planted edge (wall 0..1 grows it); the slam bursts while it rises
		AL.barrier(S, Tw, sh, 3.4 * minf(1.0, 0.45 + 0.55 * wl), 2.7 * wl)
		if wl < 0.75:
			AL.burst(S, Tw, sh.bottom, 0.55, 8600)
	if a.has("bash") and K.FX:   # impact on the shield face, speed streaks trailing behind (FX pass only)
		AL.burst(S, Tw, c + nw * 0.45, 0.75, 8700)
		var sdv := Vector3(0, 1, 0).rotated(AL.UPZ, yaw)
		for i in 4:
			var p := c - nw * 0.4 + sdv * (-0.5 + 0.33 * i) + Vector3(0, 0, -0.5 + 0.35 * i)
			AL.conduit(S[S.size() - 1], Tw, p - fwd * 0.2, p - fwd * (1.1 + 0.3 * H.rnd(8710 + i)), Vector3(0, 0, 1), 0.04)
	if a.has("spark"):
		AL.burst(S, Tw, c + nw * 0.4 + uw * 0.5, 0.45, 8800)
	if a.has("stab"):
		AL.burst(S, Tw, r.blade.tip, 0.5, 8900)
	return r


## M4 sprite sets (shot list ids): concept poses as key frames, the hood flares to full in every wind-up.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # behind the shield, breathing, hood breathing, tongue tasting, tail sway
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nt, {"bob": 0.012 * sin(t), "flare": 0.4 + 0.06 * sin(t), "tongue": [0.2, 0.9, 0.3, 0.0][j], "hy": 0.1 * sin(t),
			"tail": 0.3 * sin(t), "ra": [0.3 + 0.04 * sin(t), 0.3, 0.6]}))
	var walk: Array = []   # heavy gait loop, shield carried forward, blade arm swinging low
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nt, {"ph": j / 8.0, "stride": 0.8, "lift": 0.25, "bob": 0.03 * cos(2.0 * t), "lean": 0.1, "tail": 0.45 * sin(t),
			"hy": 0.05 * sin(t), "flare": 0.4, "tongue": 0.4 if j == 2 else 0.0, "ra": [0.3 - 0.35 * sin(t), 0.3, 0.6],
			"la": [0.95 + 0.06 * sin(t), 0.05, 1.1], "sz": 0.03 * cos(2.0 * t)}))
	# shield bash: hood flares, steps back with the shield drawn in (wind-up), lunges shield-first, the boss hits
	# (burst + speed streaks), drives through, recovers
	var sb: Dictionary = P.shield_bash
	var wind := AL.with(nt, {"flare": 1.0, "jaw": 0.4, "crouch": 0.45, "lean": -0.05, "ph": 0.1, "stride": 0.8, "la": [0.55, 0.15, 1.45],
		"ra": [-0.2, 0.4, 0.8], "sn": Vector3(1, 0.35, 0.05), "tail": 0.3})
	var bash: Array = [AL.with(nt, {"flare": 0.75, "jaw": 0.2}), wind, AL.with(AL.mix(wind, sb, 0.6), {"bash": null}), sb.duplicate(true),
		AL.with(sb, {"bash": null, "lean": 0.3, "jaw": 0.5, "sz": 0.35}), AL.with(AL.mix(sb, nt, 0.6), {"bash": null})]
	# wall plant: raises the shield high (wind-up), slams it down, the plates fan wider and the barrier rises; holds
	var wp: Dictionary = P.wall_plant
	var wall: Array = [
		AL.with(nt, {"flare": 0.7}),
		AL.with(nt, {"flare": 1.0, "jaw": 0.5, "crouch": 0.1, "lean": -0.08, "hp": -0.1, "la": [1.35, 0.1, 0.55], "sz": 0.4, "sn": Vector3(1, 0.1, 0.2)}),
		AL.with(wp, {"sf": 0.3, "wall": 0.15, "jaw": 0.8, "crouch": 0.7}),
		AL.with(wp, {"sf": 0.7, "wall": 0.55}),
		AL.with(wp, {"sf": 1.0, "wall": 1.0, "tongue": 0.8}),
		AL.with(wp, {"sf": 1.0, "wall": 1.0, "jaw": 0.3, "tongue": 0.3, "crouch": 0.55}),
	]
	# block: crouches behind the raised shield, head tucked, a blow sparks off the rim; holds
	var bl: Dictionary = P.block
	var block: Array = [AL.with(AL.mix(nt, bl, 0.4), {"spark": null}), AL.with(AL.mix(nt, bl, 0.8), {"spark": null}), bl.duplicate(true),
		AL.with(bl, {"spark": null, "hp": 0.35})]
	# death: staggers, topples backward, the shield falls away face-up, the blade drops; hood folds, glow dies
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var fl := clampf((t - 0.15) * 1.3, 0.0, 1.0)
		var f := AL.with(nt, {"crouch": 0.2 + 0.3 * minf(1.0, t * 2.0), "fall": fl, "fall_dir": 1.0, "glow": 1.0 - t, "flare": 0.5 * (1.0 - t),
			"hp": -0.25 * t, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t), "tail": 0.4 * t, "lean": -0.1 * t,
			"la": [0.95 - 0.5 * t, 0.05 + 0.6 * t, 1.1 - 0.5 * t], "ra": [0.3 + 0.3 * t, 0.3 + 0.4 * t, 0.6],
			"gd": Vector3(0.9, 0.15, -0.5).lerp(Vector3(0.2, -1.0, -0.15), fl).normalized(),
			"sn": Vector3(1, 0.2, 0).lerp(Vector3(0.35, 0.3, 1.0), fl)})
		if j >= 3:   # the shield has fallen free and lies face-up beside the body
			f["sc"] = Vector3(0.75, 1.05, 0.14 + 0.06 * (5 - j))
			f["sn"] = Vector3(0.1, 0.15, 1.0)
			f["su"] = Vector3(1, -0.2, 0)
		death.append(f)
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 9, "loop": true, "frames": walk},
		"shield_bash": {"kind": "attack", "fps": 10, "loop": false, "frames": bash},
		"wall_plant": {"kind": "signature", "fps": 8, "loop": false, "frames": wall},
		"block": {"kind": "defense", "fps": 8, "loop": false, "frames": block},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.5, "tongue": 0.6, "crouch": 0.2, "lean": 0.05, "hp": 0.05, "la": [0.95, 0.05, 1.1], "ra": [0.3, 0.3, 0.6],
			"gd": Vector3(0.9, 0.15, -0.5), "gs": Vector3(0, 0, 1), "sn": Vector3(1, 0.2, 0)},
		"shield_bash": {"flare": 1.0, "jaw": 0.8, "lean": 0.35, "crouch": 0.35, "ph": 0.3, "stride": 1.4, "hp": 0.1,
			"la": [1.4, 0.0, 0.3], "ra": [-0.3, 0.35, 0.7], "gd": Vector3(-0.3, 0.3, -1), "gs": Vector3(1, 0, 0), "sn": Vector3(1, 0, 0.1), "sz": 0.45, "bash": true},
		"wall_plant": {"flare": 1.0, "jaw": 0.6, "tongue": 0.0, "crouch": 0.6, "lean": 0.2, "hp": -0.05, "la": [1.0, 0.1, 0.9], "ra": [1.6, 0.4, 1.2],
			"gd": Vector3(1, -0.1, 0.35), "gs": Vector3(0, 0, 1), "sn": Vector3(1, 0, 0.05), "sc": Vector3(1.05, 0.15, 0.95), "sf": 1.0, "wall": 1.0},
		"block": {"flare": 0.35, "jaw": 0.2, "crouch": 0.6, "lean": 0.15, "hp": 0.4, "la": [1.15, 0.0, 1.3], "ra": [0.5, 0.35, 1.2],
			"gd": Vector3(0.6, 0.3, 0.8), "gs": Vector3(1, 0, 0), "sn": Vector3(1, 0, 0.05), "spark": true},
		"fang_stab": {"flare": 1.0, "jaw": 1.0, "neck": 0.4, "lean": 0.25, "crouch": 0.35, "ph": 0.35, "stride": 1.2,
			"la": [0.9, 0.1, 1.1], "ra": [1.55, 0.25, 0.05], "gd": Vector3(1, 0, 0.05), "gs": Vector3(0, 0, 1), "sn": Vector3(1, 0.3, 0), "stab": true},
	}


static func kit() -> Dictionary:
	return {
		"shield": func(S: Array) -> void:
			AL.cobra_shield(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.0, 8000),
		"blade": func(S: Array) -> void:
			AL.fang_blade(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.3), Vector3(0, 1, 0), Vector3(0, 0, 1), 3.54 / 2.8),
	}
