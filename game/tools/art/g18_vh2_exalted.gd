extends RefCounted
## G18 Vhessar v2, Exalted (builder b4-armour). Duel champion, 3.3 m, the most muscular caste. SPEC_v2 row: "Duel
## champion in serpent-forged armour with a two-handed sickle fang-glaive. Spits venom from the hood. Duel challenge:
## plants the glaive, flares the hood, tongue out." Q2 A 3.3 m, Q4 power armour (lighter than the Hierarch's), Q10 A huge
## hood with the war mark (no rim), NO horns, Q11 A + C bite, glaive, elites spit venom.
## v1 sets kept: idle, walk, glaive_strike, duel_challenge, parry, death; the sheet adds venom_spit.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Exalted"
const SIZE_M := 3.29
const CELL := Vector2i(104, 100)
const PIV := Vector2(52, 72)
const SP := {"h": 3.79, "bulk": 1.25, "hood_w": 1.6, "hood_h": 0.95, "tail": 1.05, "hunch": 0.1, "head_k": 1.3, "bands": 7.0}


## a: predator pose keys + gs (blade side, body-yaw frame); two-handed by default (haft through both hands);
## one: true -> right hand only along gd; plant (butt on the ground), spit, duel (ground circle), slash, spark.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(AL.UPZ, yaw)
	var gl := float(a.get("glow", 1.0))
	AL.armour(S, r, SP, Tw, yaw, {"wt": 0.8, "seed": 6000, "scutes": 5, "lames": 2, "spikes": false, "glow": gl})
	# ---- sickle fang-glaive
	var gs: Vector3 = a.get("gs", Vector3(1, 0, 0))
	var ws := gs.rotated(AL.UPZ, yaw)
	var g: Vector3 = r.rh
	var d: Vector3
	var lo := 0.75
	if a.has("one"):
		lo = 1.0
		var gd: Vector3 = a.get("gd", Vector3(0, 0, 1))
		d = gd.normalized().rotated(AL.UPZ, yaw)
	else:
		var th: Array = AL.two_hand(r)
		d = th[1]
		lo = maxf(0.75, float(th[2]) / k + 0.3)
	if a.has("plant"):
		lo = maxf(0.3, (g.z - base.z) / maxf(0.2, d.z) / k - 0.22)
	r["glaive"] = AL.sickle_glaive(S, Tw, g, d, ws, k, lo, 0.55, gl)
	# ---- venom spit from the hood: a spitting-cobra spray from the fangs
	var sp := float(a.get("spit", 0.0))
	if sp > 0.0:
		var hd := M.wdir(r.Th, Vector3(1, 0, -0.15))
		AL.venom_spray(S, Tw, r.mouth, hd, 3.2 * sp, 7600)
		for i in 2:   # glands on the hood light up
			AL.arc(S, Tw, M.wm(r.Tn, Vector3(-0.15 * k, 0, 0.2 * k)), Vector3(0, 1, 0).rotated(AL.UPZ, yaw), AL.UPZ, (0.75 + 0.22 * i) * k, 0.1, PI - 0.1, 0.022, K.ACID)
	# ---- duel challenge: a ring of venom light marks the circle on the ground
	var du := float(a.get("duel", 0.0))
	if du > 0.0:
		AL.ground_ring(S, Tw, base, 2.7 * du, 0.06, K.ACID, 0.0, 12, 7700)
		AL.ground_ring(S, Tw, base, 3.05 * du, 0.035, K.CRYSTAL, 0.12, 0, 7710, 0.3)
		if du < 0.75:   # the plant: the butt strikes sparks only as it lands
			AL.burst(S, Tw, (r.glaive.butt as Vector3) - d * 0.2 * k, 0.5, 7720)
	# ---- glaive strike: crescent slash trail; parry: sparks glancing off the blade
	var sl := float(a.get("slash", 0.0))
	if sl > 0.0:   # horizontal sweep trail round the body at blade height, from behind the right side to the front-left
		var c2: Vector3 = M.wm(r.Tsr, Vector3.ZERO)
		c2.z = (r.glaive.tip as Vector3).z
		var sdv := Vector3(0, 1, 0).rotated(AL.UPZ, yaw)
		for i in 3:   # slash < 1: the trail shortens toward the blade (follow-through)
			var a1 := -0.95 + 0.08 * i
			AL.arc(S, Tw, c2 + Vector3(0, 0, 0.12 * i), fwd, sdv, (2.0 + 0.15 * i) * k * 0.9, lerpf(a1, 1.9, minf(sl, 1.0)), a1, 0.03 - 0.008 * i, K.ACID if i != 1 else K.CRYSTAL)
		if sl >= 0.9:
			AL.burst(S, Tw, r.glaive.tip, 0.45, 7810)
	if a.has("spark"):
		AL.burst(S, Tw, (r.glaive.base as Vector3).lerp(r.glaive.tip, 0.45) + fwd * 0.2, 0.55, 7800)
	return r


## M4 sprite sets (shot list ids): concept poses as key frames, the hood flares to full in every wind-up.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # ready crouch, breathing, hood breathing, tongue tasting, tail sway
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nt, {"bob": 0.015 * sin(t), "flare": 0.42 + 0.06 * sin(t), "tongue": [0.3, 1.0, 0.4, 0.0][j], "hy": 0.12 * sin(t),
			"tail": 0.35 * sin(t), "la": [0.75 + 0.05 * sin(t), -0.25, 0.75]}))
	var walk: Array = []   # gait loop, glaive slanted at the ready, free arm swinging
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nt, {"ph": j / 8.0, "stride": 0.95, "bob": 0.035 * cos(2.0 * t), "lean": 0.12, "tail": 0.5 * sin(t), "hy": 0.06 * sin(t),
			"flare": 0.42, "tongue": 0.5 if j == 5 else 0.0, "la": [0.35 - 0.5 * sin(t), 0.25, 0.7], "ra": [1.05 + 0.08 * sin(t), 0.1, 1.0]}))
	# glaive strike: hood flares, body coils right with the glaive cocked back (wind-up), full sweep with the crescent
	# trail (impact), follow-through across the body, recover
	var gs_: Dictionary = P.glaive_strike
	var atk: Array = [
		AL.with(nt, {"flare": 0.75, "jaw": 0.25}),
		AL.with(nt, {"flare": 1.0, "jaw": 0.5, "crouch": 0.35, "lean": 0.05, "twist": 0.4, "ph": 0.15, "stride": 0.9, "ra": [0.2, 0.75, 1.3], "la": [0.6, 0.2, 0.9],
			"gd": Vector3(-0.55, 0.9, 0.75), "gs": Vector3(0.6, 0, 1)}),
		AL.with(gs_, {"slash": 1.0}),
		AL.with(gs_, {"slash": 0.55, "twist": -0.5, "lean": 0.34, "jaw": 0.6, "ra": [1.15, -0.05, 0.25], "gd": Vector3(0.1, -1.0, -0.12)}),
		AL.mix(gs_, nt, 0.55),
		AL.with(nt, {"flare": 0.65}),
	]
	atk[2]["jaw"] = 1.0
	atk[4].erase("slash")
	# duel challenge: lifts the glaive, slams the butt down (plant), raises a fist, hood flared, tongue out; the duel
	# ring of venom light spreads and holds
	var dc: Dictionary = P.duel_challenge
	var duel: Array = [
		AL.with(nt, {"flare": 0.7}),
		AL.with(nt, {"flare": 0.95, "jaw": 0.3, "lean": -0.1, "hp": -0.1, "ra": [1.5, 0.25, 0.9], "gd": Vector3(0.1, 0.0, 1.0), "gs": Vector3(0.5, 1, 0), "crouch": 0.05}),
		AL.with(dc, {"la": [0.9, 0.3, 1.0], "crouch": 0.35, "lean": 0.08, "hp": 0.05, "jaw": 0.3, "tongue": 0.0, "duel": 0.3}),
		AL.with(dc, {"la": [1.8, 0.5, 1.1], "crouch": 0.2, "duel": 0.65, "tongue": 0.6}),
		AL.with(dc, {"duel": 0.9}),
		AL.with(dc, {"duel": 1.0, "jaw": 0.9, "tongue": 0.5, "hp": -0.3}),
		AL.with(dc, {"duel": 1.0, "tongue": 1.0, "la": [2.4, 0.6, 1.05]}),
		AL.with(dc, {"duel": 1.0, "flare": 0.85, "jaw": 0.3, "tongue": 0.3, "la": [1.6, 0.4, 1.0], "lean": -0.1}),
	]
	# parry: drops into the crouch, glaive braced two-handed across the body, a blow glances off in sparks; holds
	var pr: Dictionary = P.parry
	var parry: Array = [
		AL.mix(nt, pr, 0.3),
		AL.with(AL.mix(nt, pr, 0.7), {"one": null, "spark": null}),
		pr.duplicate(true),
		AL.with(pr, {"spark": null, "jaw": 0.5, "crouch": 0.5}),
	]
	parry[0].erase("spark")
	# death: rocks back, topples backward, the glaive falls aside; hood folds, glow dies; armour stays on
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var fl := clampf((t - 0.15) * 1.3, 0.0, 1.0)
		death.append(AL.with(nt, {"crouch": 0.2 + 0.3 * minf(1.0, t * 2.0), "fall": fl, "fall_dir": 1.0, "glow": 1.0 - t, "flare": 0.65 * (1.0 - t),
			"hp": -0.3 * t, "jaw": [0.7, 1.0, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.7 * (1.0 - t), "tail": 0.4 * t, "lean": -0.1 * t,
			"ra": [1.1 - 0.4 * t, 0.1 + 0.5 * t, 1.0 - 0.5 * t], "la": [0.75 - 0.3 * t, -0.25 + 0.6 * t, 0.75],
			"gd": Vector3(0.3, -0.32, 1.0).lerp(Vector3(-0.2, -1.0, -0.05), fl).normalized()}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"glaive_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"duel_challenge": {"kind": "signature", "fps": 8, "loop": false, "frames": duel},
		"parry": {"kind": "defense", "fps": 8, "loop": false, "frames": parry},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.65, "tongue": 0.7, "lean": 0.05, "crouch": 0.2, "hp": 0.05, "ra": [1.1, 0.1, 1.0], "la": [0.75, -0.25, 0.75], "one": true, "gd": Vector3(0.3, -0.32, 1.0), "gs": Vector3(0.5, 1, 0)},
		"glaive_strike": {"flare": 1.0, "jaw": 0.8, "lean": 0.3, "crouch": 0.4, "ph": 0.3, "stride": 1.3, "twist": -0.25,
			"ra": [1.45, 0.35, 0.1], "la": [0.9, 0.3, 0.9], "one": true, "gd": Vector3(0.75, -1.0, 0.08), "gs": Vector3(1, 0, 0.8), "slash": 1.0},
		"venom_spit": {"flare": 1.0, "jaw": 1.0, "neck": 0.6, "lean": -0.05, "hp": -0.15, "crouch": 0.25, "ph": 0.1, "stride": 0.9,
			"ra": [0.9, 0.2, 1.0], "la": [0.2, 0.1, 0.6], "gs": Vector3(0.4, 1, 0.3), "spit": 1.0},
		"duel_challenge": {"flare": 1.0, "jaw": 0.55, "tongue": 1.0, "lean": -0.2, "hp": -0.2, "crouch": 0.1,
			"ra": [0.55, 0.3, 0.5], "la": [2.5, 0.6, 1.1], "one": true, "gd": Vector3(0.12, 0.05, 1.0), "gs": Vector3(0.5, 1, 0), "plant": true, "duel": 1.0},
		"parry": {"flare": 0.85, "jaw": 0.4, "crouch": 0.55, "lean": 0.1, "hp": 0.15,
			"ra": [1.35, 0.65, 1.0], "la": [0.55, -0.15, 1.2], "gs": Vector3(0.6, 0.3, 1), "spark": true},
	}


static func kit() -> Dictionary:
	return {
		"glaive": func(S: Array) -> void:
			AL.sickle_glaive(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.3), Vector3(0, 0, 1), Vector3(0, 1, 0), 3.79 / 2.8, 1.0, 0.55),
	}
