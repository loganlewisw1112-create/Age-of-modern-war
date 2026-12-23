extends RefCounted
## G18 Vhessar v2, Hierarch (builder b4-armour). Hero-commander, 3.3 m. SPEC_v2 row: "Hero-commander in serpent-forged
## power armour with a torn dark mantle over it. Beam glaive with a fang head. Its hood flare is an aura: nearby Vhessar
## strike marked prey harder." Q1 A apex predator, Q2 A 3.3 m, Q4 power armour + mantle, Q10 A huge hood with a bronze
## circlet on its rim, NO horns, Q11 A + C bite + beam weapon. Same character as the seated Hierarch on the Throne Sled
## (b2-machines): same predator params, alloy breastplate + bronze gorget + spiked alloy pauldrons + dark mantle.
## v1 sets kept: idle, walk, lance_beam, melammu_aura (now the hood-flare aura), guard, death; sheet adds fang_cleave.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Hierarch"
const SIZE_M := 3.3
const CELL := Vector2i(240, 132)
const PIV := Vector2(120, 88)
const SP := {"h": 3.65, "bulk": 1.15, "hood_w": 1.55, "hood_h": 0.95, "rim": K.BRONZE_L, "tail": 0.9, "hunch": 0.0, "head_k": 1.25, "bands": 6.0}


## a: predator pose keys + gd / gs (glaive direction / fang side, body-yaw frame), plant (butt on the ground), beam,
## aura (hood-flare aura rings), ward (guard arc), slash (cleave trail).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(AL.UPZ, yaw)
	var sdv := Vector3(0, 1, 0).rotated(AL.UPZ, yaw)
	var gl := float(a.get("glow", 1.0))
	AL.armour(S, r, SP, Tw, yaw, {"wt": 1.0, "seed": 5000, "glow": gl})
	AL.mantle(S, r, SP, Tw, yaw, 4100, 0.3)
	# ---- beam glaive in the right hand
	var gd: Vector3 = a.get("gd", Vector3(0.1, 0.05, 1.0))
	var gs: Vector3 = a.get("gs", Vector3(1, 0, 0))
	var wd := gd.normalized().rotated(AL.UPZ, yaw)
	var ws := gs.rotated(AL.UPZ, yaw)
	var g: Vector3 = r.rh
	var lo := 0.95
	if a.has("plant"):
		lo = maxf(0.3, (g.z - base.z) / maxf(0.2, wd.z) / k - 0.3)
	r["glaive"] = AL.beam_glaive(S, Tw, g, wd, ws, k, float(a.get("beam", 0.0)), lo, gl)
	# ---- hood-flare aura (signature): acid glass arcs fanned behind the hood, pulse rings over the ground
	var au := float(a.get("aura", 0.0))
	if au > 0.0:
		var hc := M.wm(r.Tn, Vector3(-0.2 * k, 0, 0.25 * k))
		for i in 3:
			var R := (0.95 + 0.38 * i) * k * au
			var e1 := sdv.rotated(AL.UPZ, (i - 1) * 0.55)   # fanned planes: the arcs read as a dome from every facing
			AL.arc(S, Tw, hc, e1, AL.UPZ, R, -0.12 - 0.1 * i, PI + 0.12 + 0.1 * i, 0.035, K.ACID if i != 1 else K.CRYSTAL)
		for i in 3:
			AL.ground_ring(S, Tw, base, (1.6 + 0.9 * i) * au, 0.05, K.ACID if i != 1 else K.CRYSTAL, 0.18 if i > 0 else 0.0, 8 if i == 1 else 0, 7400 + i, 0.4 * i)
	# ---- guard: a ward arc of venom light in front, a ground ring at the feet
	var wa := float(a.get("ward", 0.0))
	if wa > 0.0:
		var c := base + fwd * 0.85 * k + Vector3(0, 0, 0.05)
		for i in 2:
			AL.arc(S, Tw, c + fwd * 0.12 * i, sdv, (AL.UPZ + fwd * 0.25).normalized(), (1.3 + 0.18 * i) * k * wa, 0.0, PI, 0.025, K.ACID if i == 0 else K.CRYSTAL)
		AL.ground_ring(S, Tw, base, 1.3 * k * wa, 0.04, K.ACID, 0.3, 6, 7450)
	# ---- cleave: a slash trail sweeping down the front, burst where the fang lands
	var sl := float(a.get("slash", 0.0))
	if sl > 0.0:
		var c2: Vector3 = M.wm(r.Tsr, Vector3.ZERO)
		for i in 3:
			AL.arc(S, Tw, c2, fwd, AL.UPZ, (1.9 + 0.22 * i) * k, 1.45, -0.55 + 0.05 * i, 0.03 - 0.008 * i, K.ACID if i != 1 else K.CRYSTAL)
		AL.burst(S, Tw, r.glaive.tip, 0.8, 7500)
	return r


## M4 sprite sets (shot list ids). Poses are the approved concept poses (poses()) as key frames with motion built round
## them: the hood flares to full in every wind-up, the glaive head drives each action, the glow dies with the body.
static func _mix(p0: Dictionary, p1: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p0.keys() + p1.keys():
		if o.has(key):
			continue
		var v0 = p0.get(key, p1.get(key))
		var v1 = p1.get(key, p0.get(key))
		if v0 is float or v0 is int:
			o[key] = lerpf(float(v0), float(v1), t)
		elif v0 is Vector3:
			o[key] = (v0 as Vector3).lerp(v1, t)
		elif v0 is Array:
			var arr: Array = []
			for i in (v0 as Array).size():
				arr.append(lerpf(float(v0[i]), float(v1[i]), t))
			o[key] = arr
		else:
			o[key] = v1 if t >= 0.5 else v0
	return o


static func _with(p: Dictionary, extra: Dictionary) -> Dictionary:
	var o := p.duplicate(true)
	for key in extra:
		o[key] = extra[key]
	return o


static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # breathing, the hood breathes, a tongue flick, the head scans
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(_with(nt, {"bob": 0.015 * sin(t), "flare": 0.42 + 0.06 * sin(t), "tongue": [0.2, 0.9, 0.3, 0.0][j], "hy": 0.12 * sin(t),
			"tail": 0.35 * sin(t), "la": [0.15 + 0.05 * sin(t), 0.32, 0.55], "gd": Vector3(0.12 + 0.02 * sin(t), 0.06, 1.0)}))
	var walk: Array = []   # gait phase loop, the glaive carried upright, free arm swinging, tail counter-swaying
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(_with(nt, {"ph": j / 8.0, "stride": 0.9, "bob": 0.035 * cos(2.0 * t), "lean": 0.1, "tail": 0.5 * sin(t), "hy": 0.06 * sin(t),
			"flare": 0.42, "tongue": 0.4 if j == 3 else 0.0, "la": [0.15 - 0.45 * sin(t), 0.3, 0.55], "ra": [0.55 + 0.08 * sin(t), 0.22, 0.85],
			"gd": Vector3(0.22 + 0.06 * sin(t), 0.06, 1.0)}))
	# lance beam: hood flares and the glaive is drawn back (wind-up), levels, fires the beam, recoils, recovers
	var lb: Dictionary = P.lance_beam
	var wind := _with(nt, {"flare": 1.0, "jaw": 0.45, "crouch": 0.3, "lean": -0.06, "hp": -0.1, "ra": [0.2, 0.3, 1.45], "la": [0.6, 0.15, 0.7],
		"gd": Vector3(-0.35, 0.05, 1.0), "tail": 0.3})
	var atk: Array = [_with(nt, {"flare": 0.75, "jaw": 0.2}), wind, _with(lb, {"beam": 0.0, "lean": 0.12}), _with(lb, {"beam": 0.7}),
		_with(lb, {"beam": 0.4, "lean": 0.06, "crouch": 0.22, "ra": [1.1, 0.2, 0.4], "jaw": 0.5}), _mix(lb, nt, 0.6)]
	atk[5]["beam"] = 0.0
	atk[5]["flare"] = 0.75
	# hood-flare aura: rears up, hood spreads full, glaive raised, the arcs and ground rings swell and pulse, then settle
	var ma: Dictionary = P.melammu_aura
	var aura: Array = []
	var up := [0.0, 0.45, 0.85, 1.0, 1.0, 1.0, 0.65, 0.3]
	var au := [0.0, 0.0, 0.3, 0.6, 0.85, 1.0, 0.7, 0.35]
	for j in 8:
		var f := _mix(nt, ma, up[j])
		f["aura"] = au[j]
		f["flare"] = 1.0 if j in [1, 2, 3, 4, 5] else lerpf(0.45, 1.0, up[j])
		f["tongue"] = [0.2, 0.0, 0.8, 1.0, 0.3, 0.9, 0.4, 0.1][j]
		f["jaw"] = 0.55 * up[j]
		aura.append(f)
	# guard: plants the glaive butt, crouches behind the ward arc; plays once and holds
	var gp: Dictionary = P.guard
	var guard: Array = [_mix(nt, gp, 0.35), _mix(nt, gp, 0.75), gp.duplicate(), _with(gp, {"ward": 0.92, "jaw": 0.45})]
	guard[0].erase("plant")
	guard[0]["ward"] = 0.3
	guard[1]["ward"] = 0.75
	# death: knees buckle, topples forward, the glaive falls flat; the hood folds and the glow dies; armour stays on
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var fl := clampf((t - 0.15) * 1.3, 0.0, 1.0)
		death.append(_with(nt, {"crouch": minf(1.0, t * 2.5) * 0.55, "fall": fl, "fall_dir": -1.0, "glow": 1.0 - t, "flare": 0.65 * (1.0 - t),
			"hp": 0.35 * t, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t), "tail": 0.5 * t, "lean": 0.1 * t,
			"ra": [0.5 + 0.8 * t, 0.22 + 0.3 * t, 0.8 - 0.4 * t], "la": [0.15 + 1.2 * t, 0.32 + 0.3 * t, 0.55],
			"gd": Vector3(0.12, 0.06, 1.0).lerp(Vector3(1.0, 0.35, -0.02), fl).normalized()}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"lance_beam": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"melammu_aura": {"kind": "signature", "fps": 8, "loop": false, "frames": aura},
		"guard": {"kind": "defense", "fps": 8, "loop": false, "frames": guard},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Concept-sheet poses: neutral first (turnaround + sprite), then the four key actions.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.65, "tongue": 0.6, "lean": 0.02, "crouch": 0.1, "hp": 0.05, "ra": [0.5, 0.22, 0.8], "la": [0.15, 0.32, 0.55],
			"gd": Vector3(0.12, 0.06, 1.0), "gs": Vector3(1, 0, 0)},
		"lance_beam": {"flare": 1.0, "jaw": 0.7, "lean": 0.18, "crouch": 0.3, "ph": 0.3, "stride": 1.0, "hp": -0.05,
			"ra": [1.2, 0.18, 0.25], "la": [1.0, 0.05, 0.55], "gd": Vector3(1.0, -0.06, 0.06), "gs": Vector3(0, 0, 1), "beam": 0.7},
		"melammu_aura": {"flare": 1.0, "jaw": 0.55, "tongue": 1.0, "lean": -0.22, "hp": -0.3, "ra": [2.5, 0.3, 0.2], "la": [1.0, 1.15, 0.4],
			"gd": Vector3(0.18, 0.0, 1.0), "gs": Vector3(1, 0, 0), "aura": 1.0},
		"guard": {"flare": 0.9, "jaw": 0.35, "crouch": 0.45, "lean": 0.12, "hp": 0.1, "ra": [0.85, 0.12, 0.9], "la": [0.9, 0.45, 1.3],
			"gd": Vector3(0.15, -0.05, 1.0), "gs": Vector3(1, 0, 0), "plant": true, "ward": 1.0},
		"fang_cleave": {"flare": 1.0, "jaw": 1.0, "neck": 0.45, "lean": 0.3, "crouch": 0.35, "ph": 0.35, "stride": 1.3,
			"ra": [1.25, 0.28, 0.1], "la": [0.7, 0.6, 0.8], "gd": Vector3(1.0, 0.05, -0.6), "gs": Vector3(0.5, 0, 1), "slash": 1.0},
	}


## Weapon close-up for the kit panel.
static func kit() -> Dictionary:
	return {
		"glaive": func(S: Array) -> void:
			AL.beam_glaive(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.25), Vector3(0, 0, 1), Vector3(0, 1, 0), 3.65 / 2.8, 0.0),
	}
