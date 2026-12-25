extends RefCounted
## G18 Vhessar v2 (M3, builder b6-harness): Saboteur, the sneaking Thrall. SPEC_v2 row: ragged frill, 2.3 m, hooded
## wraps, bone knife, seed charges; its scales dim to camouflage (Q2 Q4 Q10). Owner answers used: Q1 A predator,
## Q2 A Thralls 2.3 m, Q4 harness in scraps (+ dark rag wraps), Q7 A palette (dimmed in hiding: own colours, the kit is
## untouched), Q8 A ambush hunter, Q9 A biped + tail, Q10 "a - NO horns" (ragged frill, here under a rag cowl), Q11 A.
## v1 sets kept: knife (attack), plant_charge (signature), crouch_hide (defense).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")

const NAME := "Saboteur"
const SIZE_M := 2.27
const CELL := Vector2i(78, 58)
const PIV := Vector2(39, 36)
const SPRITE_CANVAS := Vector2i(96, 64)
const SP := {"h": 3.25, "bulk": 0.82, "hood_w": 0.24, "hood_h": 0.02, "tail": 1.1, "bands": 7.0, "head_k": 1.3, "hunch": 0.6}


## a: predator pose keys + kd / ks (knife direction / curve side, body-yaw frame), kh ("rh" / "lh" knife hand),
## fx "slash" / "plant" / "blast", mant (mantle length), dim 0..1 (scale camouflage).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var yaw := float(T.yaw)
	if a.has("bx"):   # M4: the body backs away from the planted charge (metres along the facing; the charge stays put)
		T = M.pose(T.o, yaw, Vector3(1, 0, 0).rotated(Vector3(0, 0, 1), yaw) * float(a.bx))
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var kh := k * float(SP.head_k)
	# M5 fix 2: "fold" (hide pose) folds the frill away under the closed cowl; its flat tips poked through the hump
	# as pale crown dots (Q10)
	HL.thrall_kit(S, r, SP, Tw, a, {"frill": float(a.get("fold", 0.0)) < 0.5, "seed": 9000, "collar": false, "skull": false, "plate": false, "rag": 0.4, "scars": 4, "frill_flat": true})   # M5 fix: no frill spine pokes UP through the cowl (Q10)
	HL.cowl(S, r.Th, kh, 9100)
	HL.mantle(S, r, SP, Tw, float(a.get("mant", 0.85)), 9200, float(a.get("close", 0.0)))
	HL.satchel(S, r, SP, Tw, int(a.get("charges", 3)))
	for key in ["Tel", "Ter"]:
		HL.wraps(S, r[key], -0.04 * k, -0.36 * k, 0.085 * k * float(SP.bulk), 3, k)
	var kd: Vector3 = a.get("kd", Vector3(1, 0, -0.3))
	var ks: Vector3 = a.get("ks", Vector3(0, 0, 1))
	var hand: Vector3 = r[a.get("kh", "rh")]
	if a.has("kdrop"):   # M5 fix 3: the knife has fallen from the hand and lies flat on the ground at kdrop (body-yaw frame)
		hand = M.wm(Tw, (a.kdrop as Vector3).rotated(Vector3(0, 0, 1), yaw))
	var tip := HL.knife(S, Tw, hand, kd.rotated(Vector3(0, 0, 1), yaw), ks.rotated(Vector3(0, 0, 1), yaw), k)
	var fx: String = a.get("fx", "")
	var fwd := Vector3(1, 0, 0).rotated(Vector3(0, 0, 1), yaw)
	var sd := fwd.cross(Vector3(0, 0, 1)).normalized()
	if not K.FX and fx == "slash":   # M4: the slash arc is an effect only
		fx = ""
	if a.has("cp"):   # M4: a charge planted on the ground at cp (body-yaw frame, from the ground pivot), pulse cpulse
		var cp: Vector3 = (a.cp as Vector3).rotated(Vector3(0, 0, 1), yaw)
		HL.seed_charge(S, Tw, M.wm(Tw, cp), k, float(a.get("cpulse", 1.0)), 1.5)
	if fx == "slash":   # three-line arc across the body
		var c := M.wm(Tw, Vector3(0.3, 0, 1.15).rotated(Vector3(0, 0, 1), yaw))   # M4: turns with the facing
		for i in 3:
			HL.arc(S, Tw, c + Vector3(0, 0, -0.06 * i), fwd, -sd, 0.85 + 0.1 * i, -0.9, 1.1, 0.02 - 0.004 * i, K.ACID if i == 0 else K.BONE)
	elif fx == "plant":   # the charge set on the ground ahead, armed and pulsing
		var rh: Vector3 = r.rh
		HL.seed_charge(S, Tw, Vector3(rh.x + 0.12 * fwd.x, rh.y + 0.12 * fwd.y, 0.0), k, 1.0, 1.5)
	elif fx == "blast":   # it shields its head as the charge bursts ahead (M4: bp / bR keys, turned with the facing)
		var bp: Vector3 = a.get("bp", Vector3(2.4, 0.15, 0.0))
		HL.blast(S, Tw, M.wm(Tw, bp.rotated(Vector3(0, 0, 1), yaw)), float(a.get("bR", 0.55)), 9300)
	elif fx == "after":   # M4: the blast dying away: a wide faint ring and drifting motes at bp
		var bp: Vector3 = (a.get("bp", Vector3(2.4, 0.15, 0.0)) as Vector3).rotated(Vector3(0, 0, 1), yaw)
		HL.ground_ring(S, Tw, M.wm(Tw, bp), 1.1, 0.02, K.ACID_D, 0.35, 0, 9400)
		HL.motes(S, Tw, M.wm(Tw, bp), 0.7, 0.9, 8, 9410)
	HL.dim(S, 0, float(a.get("dim", 0.0)))
	r["tip"] = tip
	return r


## Concept-sheet poses: neutral (turnaround), knife slash, plant charge (signature), charge blast, crouch hide.
static func poses() -> Dictionary:
	return {
		"neutral": {"crouch": 0.18, "lean": 0.2, "hp": 0.1, "tongue": 0.6, "flare": 0.0, "bristle": 0.1,
			"ra": [0.55, 0.3, 1.25], "la": [0.35, 0.35, 1.0], "kd": Vector3(1, 0.1, -0.35), "ks": Vector3(0, 0, 1)},
		"slash": {"crouch": 0.45, "lean": 0.35, "twist": -0.4, "hp": -0.05, "jaw": 0.75, "flare": 0.0, "bristle": 0.5, "ph": 0.2, "stride": 1.2, "tail": 0.5,
			"ra": [1.3, 0.75, 0.25], "la": [0.6, 0.5, 1.3], "kd": Vector3(0.35, -1.0, 0.1), "ks": Vector3(1, 0, 0), "fx": "slash"},
		"plant": {"kneel": 1.0, "crouch": 0.35, "lean": 0.5, "hp": 0.45, "flare": 0.0, "bristle": 0.1, "tongue": 0.8, "tail": -0.4,
			"ra": [1.25, 0.12, 0.35], "la": [0.3, 0.45, 1.5], "kh": "lh", "kd": Vector3(0.2, 0.1, -1.0), "ks": Vector3(1, 0, 0), "fx": "plant", "charges": 2},
		"blast": {"crouch": 0.75, "lean": -0.05, "hp": 0.55, "jaw": 0.5, "flare": 0.0, "bristle": 0.6, "tail": 0.8, "glow": 0.6, "ph": 0.6, "stride": 0.8,
			"ra": [2.3, 0.55, 2.1], "la": [2.3, 0.55, 2.1], "kd": Vector3(0.8, 0.2, -0.8), "ks": Vector3(0, 0, -1), "fx": "blast", "charges": 2},   # M5 fix: knife held in front of the head, blade forward-down (was straight up: read as a horn)
		"hide": {"crouch": 0.95, "lean": 0.55, "hp": 0.65, "flare": 0.0, "bristle": 0.0, "tail": 0.9, "glow": 0.1, "dim": 1.0, "mant": 1.15, "close": 1.0, "fold": 1.0,
			"ra": [0.25, 0.15, 1.5], "la": [0.8, 0.2, 2.1], "kd": Vector3(0.3, -0.5, -1.0), "ks": Vector3(-1, 0, 0)},   # M5 fix 3: blade down and out, ring pommel tipped in against the thigh (it floated free at 1x); M5 fix 2: knife tucked low by the knee, blade down (was up over the cowl: read as a horn)
	}


## In-game animated sets (M4). Key frames are the approved concept poses (neutral, slash, plant, blast, hide).
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(HL.with(nu, {"bob": 0.012 * sin(t), "bristle": 0.1 + 0.08 * sin(t), "tongue": [0.6, 0.0, 0.85, 0.1][j], "tail": 0.3 * sin(t),
			"hy": 0.2 * sin(t), "hp": 0.1 - 0.04 * sin(t), "la": [0.35 + 0.05 * sin(t), 0.35, 1.0 + 0.08 * sin(t)]}))
	# sneak: a low stalking creep, head down, knife low, tail level
	var sneak: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		sneak.append(HL.with(nu, {"ph": j / 8.0, "stride": 0.7, "lift": 0.2, "bob": 0.02 * cos(2.0 * t), "crouch": 0.45, "lean": 0.35, "tail": 0.25 * sin(t),
			"hy": 0.12 * sin(t), "hp": 0.25, "tongue": 0.7 if j % 4 < 2 else 0.0, "bristle": 0.05,
			"la": [0.5 - 0.3 * sin(t), 0.35, 1.1], "ra": [0.6 + 0.12 * sin(t), 0.3, 1.2]}))
	# knife: ready, coils (wind-up: twisted away, knife drawn back high, jaws parting), slashes across with a three-line
	# arc (concept 1), follow-through, recover
	var sl: Dictionary = P.slash
	var knife: Array = [
		HL.with(HL.mix(nu, sl, 0.25), {"fx": null}),
		HL.with(HL.mix(nu, sl, 0.5), {"fx": null, "twist": 0.45, "ra": [0.4, 0.85, 1.5], "kd": Vector3(-0.3, 0.6, -0.75), "ks": Vector3(1, 0, 0), "jaw": 0.6, "bristle": 0.4}),   # M5 fix: drawn back beside the body, blade down (was up behind the skull)
		sl,
		HL.with(sl, {"fx": null, "twist": -0.65, "ra": [1.1, -0.15, 0.4], "kd": Vector3(-0.2, -1.0, 0.0)}),
		HL.with(HL.mix(sl, nu, 0.5), {"fx": null}),
		HL.with(HL.mix(nu, sl, 0.15), {"fx": null}),
	]
	# plant charge: ready, kneels, sets the glowing seed charge (concept 2), arms it (pulse), backs away rising, shields
	# its head, the emerald blast (concept 2b), the blast dies away
	var pl: Dictionary = P.plant
	var bl: Dictionary = P.blast
	var cp := Vector3(1.9, 0.5, 0.0)   # the plant pose's charge point (right hand over the ground)
	var plant: Array = [
		HL.with(nu, {"bristle": 0.2}),
		HL.with(HL.mix(nu, pl, 0.6), {"fx": null, "charges": 3}),
		pl,
		HL.with(pl, {"fx": null, "cp": cp, "cpulse": 1.7, "tongue": 0.0, "bristle": 0.3}),
		HL.with(HL.mix(pl, nu, 0.6), {"fx": null, "cp": cp, "cpulse": 1.0, "bx": -0.35, "kh": "rh", "kd": Vector3(1, 0.1, -0.35), "ks": Vector3(0, 0, 1)}),
		HL.with(HL.mix(nu, bl, 0.6), {"fx": null, "cp": cp, "cpulse": 1.7, "bx": -0.7}),
		HL.with(bl, {"bx": -0.8, "bp": cp, "bR": 0.42}),
		HL.with(HL.mix(bl, nu, 0.5), {"bx": -0.8, "fx": "after", "bp": cp}),
	]
	# crouch hide: crouches, the mantle closes and the scales dim to the near-black camouflage, eyes to 0.1 (concept 3);
	# the team hem stays on the mantle; holds
	var hd: Dictionary = P.hide
	var hide: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		hide.append(HL.mix(HL.with(nu, {"dim": 0.0, "mant": 0.85, "close": 0.0, "fold": 0.0, "glow": 1.0}), hd, t))
		if j > 0:   # M5 fix 3: the knife turns blade-down at once (mid-turn its ring pommel floated free of the hand at 1x)
			hide[j] = HL.with(hide[j], {"kd": hd.kd, "ks": hd.ks})
	# death: struck (head thrown back, frill flares under the cowl), stagger, knees buckle, topples back; lies still
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(HL.with(nu, {"crouch": [0.2, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.4, 0.2, 0.15][j],
			"bristle": [0.8, 0.5, 0.3, 0.1, 0.0, 0.0][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.2 - 0.15 * f,
			"ra": [0.55 - 0.45 * f, 0.3 + 0.1 * f, 1.25 - 1.0 * f], "la": [0.35 - 0.25 * f, 0.35 + 0.05 * f, 1.0 - 0.75 * f],   # M5 fix 4: arms go slack along the flanks toward the feet (fix 3 spread them sideways: one forearm stood end-on beside the head at facings 3/4/6/7, a two-point "ears" read); jaw falls nearly shut
			"kd": Vector3(1, 0.1, -0.35)}))
		if j >= 2:   # M5 fix 3: the knife drops as it staggers and lies flat beside the body, blade toward the feet (it stood
			# up off the crown in the held corpse frame, facing 3: a horn read, Q10); was kd -> (0.2, 1, -0.1) in the hand
			death[j] = HL.with(death[j], {"kdrop": Vector3(-0.5, -0.3, 0.03), "kd": Vector3(1, -0.6, 0), "ks": Vector3(0, -1, 0)})
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"sneak": {"kind": "move", "fps": 8, "loop": true, "frames": sneak},
		"knife": {"kind": "attack", "fps": 11, "loop": false, "frames": knife},
		"plant_charge": {"kind": "signature", "fps": 8, "loop": false, "frames": plant},
		"crouch_hide": {"kind": "defense", "fps": 6, "loop": false, "frames": hide},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit close-ups: the bone knife and a seed charge.
static func kit() -> Dictionary:
	return {
		"knife": func(S: Array) -> void:
			HL.knife(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 3.25 / 2.8),
		"charge": func(S: Array) -> void:
			HL.seed_charge(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.3), 3.25 / 2.8, 1.0, 1.6),
	}
