extends RefCounted
## G18 Vhessar v2, Planter (builder b5-robes). Planter-caste priest, 2.8 m. SPEC_v2 row: "Priest in a dark robe and torn
## mantle, carrying a bronze seed vessel and cone. Plants beachhead seeds. Bites with venom when cornered." Q1 A apex
## predator, Q2 A 2.8 m, Q4 dark robe + torn mantle (Planters), Q10 A narrow tall priest hood, NO horns, Q11 A bites.
## The Mesopotamian bucket-and-cone motif is rebuilt as serpent-forged bronze: a bronze seed vessel with coiled-serpent
## ridges and bone plaques, and a cone of overlapping fang-scales with a seed-lit tip.
## v1 sets kept: idle, walk, cone_strike, plant_seed, shroud, death; the sheet adds venom_bite (SPEC row).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const R = preload("res://tools/art/g18_vh2_robes_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Planter"
const SIZE_M := 2.85
const CELL := Vector2i(118, 78)
const PIV := Vector2(59, 47)
const SP := {"h": 3.2, "bulk": 1.0, "hood_w": 0.78, "hood_h": 1.3, "tail": 1.15, "hunch": 0.35, "head_k": 1.3, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)


## a: predator pose keys + cd (cone direction, body-yaw frame), plant (cone pressed to the ground: sprout + seed ring),
## strike (cone-strike trail + impact), bite (venom spray from the fangs), shroud (seed-light cocoon 0..1).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sdv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	R.robe_body(S, r, SP)
	R.skirt(S, r, SP, Tw, base, {"hem": 0.5, "hem_in": 0.3, "seed": 910, "ph": float(a.get("ph", -1.0)), "stride": float(a.get("stride", 0.9))})
	R.mantle(S, r, SP, Tw, base, 4200, {"back_drop": 0.95})
	R.stole(S, r, SP, Tw, base, {"hem": 0.6})
	R.cords(S, r, SP, Tw)
	R.claws(S, r, 0.2)
	R.armlets(S, r, SP)
	R.eyes(S, r, SP, float(a.get("glow", 1.0)))
	R.cowl(S, r, SP, Tw, {"front": 0.07, "peak": 0.13})
	# ---- bronze seed vessel hanging from the left hand on its bail
	vessel(M.part(S, 1, 0.04), Tw, r.lh, k, float(a.get("seedglow", 0.6)), base.z)
	# ---- the cone in the right hand
	var cd: Vector3 = a.get("cd", Vector3(0.3, 0.0, 1.0))
	var wd := cd.normalized().rotated(UPZ, yaw)
	if a.has("plant"):   # aim so the seed-lit tip is pressed into the ground, not through it
		var hz: float = (r.rh as Vector3).z - base.z
		var dz := -clampf(hz / (0.64 * k), 0.0, 1.0)
		var hd := Vector3(wd.x, wd.y, 0.0).normalized()
		wd = hd * sqrt(1.0 - dz * dz) + Vector3(0, 0, dz)
	var tip := cone(M.part(S, 1, 0.045), Tw, r.rh, wd, k, float(a.get("seedglow", 0.6)))
	r["cone_tip"] = tip
	# ---- plant: the tip pressed to the ground, a sprout, the acid ring of seed-ground spreading
	if a.has("plant"):
		var pp := Vector3(tip.x, tip.y, base.z)
		var sg := float(a.get("sprout", 1.0))
		if sg > 0.02:
			R.sprout(S, Tw, pp + fwd * 0.05, 0.75 * k * sg, 9310)
		var spr := float(a.plant)
		for i in (3 if spr > 0.05 else 0):
			R.ground_ring(S, Tw, pp, (0.6 + 0.75 * i) * spr, 0.05 - 0.01 * i, K.ACID if i != 1 else K.CRYSTAL, 0.0 if i == 0 else 0.22, 0 if i != 2 else 10, 9400 + i, 0.5 * i)
		var gp := M.part(S, 1, 0.03)
		for i in (26 if K.FX and spr > 0.05 else 0):   # young blades of seed-ground inside the ring (effect pass)
			var an := TAU * H.rnd(9500 + i)
			var rr := (0.35 + 1.6 * H.rnd(9530 + i)) * spr
			var p := pp + Vector3(cos(an) * rr, sin(an) * rr, 0.0)
			var hh := 0.12 + 0.16 * H.rnd(9560 + i)
			H.shard_n(gp, Tw, p + Vector3(0, 0, hh * 0.5), Vector3(-sin(an), cos(an), 0), UPZ + Vector3(cos(an), sin(an), 0) * 0.3, H.blade(0.04, hh, 0.5, 9600 + i), 0.006,
				K.rp(K.ACID_D if i % 3 else K.GREEN_L))
	# ---- cone strike: a seed-green arc trail down the front, impact burst at the tip, dust
	if a.has("strike") and float(a.strike) > 0.0:
		var st := float(a.strike)
		var c2: Vector3 = M.wm(r.Tsr, Vector3.ZERO)
		for i in 3:
			R.arc(S, Tw, c2, fwd, UPZ, (1.05 + 0.12 * i) * k, 1.6, lerpf(1.2, -0.45 + 0.06 * i, minf(st, 1.0)), (0.03 - 0.007 * i) * minf(1.0, st + 0.3), K.ACID if i != 1 else K.CRYSTAL)
		if float(a.get("impact", 1.0)) > 0.0:
			R.burst(S, Tw, tip, 0.65 * float(a.get("impact", 1.0)), 9700)
			R.ground_ring(S, Tw, Vector3(tip.x, tip.y, base.z), 0.55 + 0.4 * (1.0 - float(a.get("impact", 1.0))), 0.035, K.ACID, 0.3, 7, 9720)
	# ---- venom bite: neck lunges, venom strings and spray from the fangs
	if a.has("bite") and K.FX:
		var mo: Vector3 = r.mouth
		var dir := (fwd + Vector3(0, 0, -0.25)).normalized()
		spray(S, Tw, mo, dir, 1.1 * k, 9800)
	# ---- shroud: hunkers under the mantle while a cocoon of seed-light leaf arcs closes round it
	if a.has("shroud") and K.FX:
		var sh := float(a.shroud)
		var c := base + fwd * 0.1 * k
		for i in 7:
			var an := PI * i / 7.0 + 0.2
			var e1 := (fwd * cos(an) + sdv * sin(an)).normalized()
			R.arc(S, Tw, c, e1, UPZ, 1.25 * k, 0.12, PI * (0.18 + 0.32 * sh) , 0.022, K.ACID if i % 2 else K.CRYSTAL)
			R.arc(S, Tw, c, -e1, UPZ, 1.25 * k, 0.12, PI * (0.18 + 0.32 * sh), 0.022, K.CRYSTAL if i % 2 else K.ACID)
		var lp := M.part(S, 1, 0.08)
		for i in 18:   # leaf shards riding the cocoon surface
			var an := TAU * i / 18.0 + 0.3 * H.rnd(9900 + i)
			var el := lerpf(0.2, 1.25, H.rnd(9930 + i)) * sh
			var dr := Vector3(cos(an) * cos(el), sin(an) * cos(el), sin(el))
			var p := c + dr * 1.25 * k
			var tg := Vector3(-sin(an), cos(an), 0.0)
			H.shard_n(lp, Tw, p, dr, tg.lerp(UPZ, 0.5), H.blade(0.12, 0.38, 0.8, 9960 + i), 0.01, K.rp(K.ACID if i % 3 else K.CRYSTAL), {"glass": true})
		R.ground_ring(S, Tw, c, 1.3 * k * (0.6 + 0.4 * sh), 0.045, K.ACID, 0.0, 12, 9990)
	r["focus"] = M.wm(r.Th, Vector3(0.15, 0, 0))
	return r


## Serpent-forged bronze seed vessel (the Mesopotamian bucket): bail from the hand hw, a ribbed bronze body with coiled
## serpent ridges, bone plaques, fang feet, a bone-tooth rim and the seed-light inside.
static func vessel(pt: Dictionary, Tw: Dictionary, hw: Vector3, k: float, glow := 0.6, gz := -100.0) -> void:
	var top := hw + Vector3(0, 0, -0.17 * k)
	top.z = maxf(top.z, gz + 0.43 * k)   # set down on the ground rather than through it
	var hgt := 0.34 * k
	var rad := 0.13 * k
	var brz: Array = K.rp(K.BRONZE)
	var brl: Array = K.rp(K.BRONZE_L)
	var ver: Array = K.rp(K.VERD)
	# body: flared rim, waisted belly, flared foot (an eight-sided forged pail)
	var prof := [[0.0, 1.05], [0.06, 0.92], [0.4, 0.86], [0.75, 0.95], [0.92, 0.82], [1.0, 0.98]]
	var nodes: Array = []
	var radii: Array = []
	for e: Array in prof:
		nodes.append(top + Vector3(0, 0, -hgt * float(e[0])))
		radii.append(Vector2(rad, rad) * float(e[1]))
	K.tube(pt, Tw, nodes, radii, Vector3(1, 0, 0), func(t, a): return ver if fposmod(a * 1.27 + t * 3.0, 1.0) < 0.12 else brz, 8, 2)
	# coiled serpent ridges round the body (a raised bronze coil)
	var cn: Array = []
	var cr: Array = []
	for i in 33:
		var t := float(i) / 32.0
		var an := t * TAU * 2.0
		var zz := -hgt * lerpf(0.2, 0.78, t)
		var rr := rad * lerpf(0.9, 0.94, t) + 0.012 * k
		cn.append(top + Vector3(cos(an) * rr, sin(an) * rr, zz))
		cr.append(Vector2(0.016, 0.016) * k * (1.0 - 0.6 * t))
	K.tube(pt, Tw, cn, cr, UPZ, func(_t, _a): return brl, 5, 1)
	# serpent head where the coil starts (faceted wedge)
	var c0: Vector3 = cn[0]
	H.shard_n(pt, Tw, c0 + Vector3(0.0, 0.03 * k, 0.01 * k), Vector3(1, 0, 0), Vector3(0, 1, 0.3), H.blade(0.04 * k, 0.07 * k, 0.0, 41), 0.02 * k, brl)
	# bone-tooth rim (@2x; speckle at 1x)
	for i in (10 if K.HD else 0):
		var an := TAU * i / 10.0
		var p := top + Vector3(cos(an) * rad * 1.05, sin(an) * rad * 1.05, 0.0)
		H.spike(pt, Tw, p, p + Vector3(cos(an) * 0.02 * k, sin(an) * 0.02 * k, 0.06 * k), 0.012 * k, K.rp(K.BONE))
	# carved bone plaques on the front and back (@2x)
	for s: float in ([-1.0, 1.0] if K.HD else []):
		var n := Vector3(s, 0, 0)
		var pc := top + Vector3(s * rad * 0.9, 0, -hgt * 0.5)
		H.shard_n(pt, Tw, pc, n, UPZ, [Vector2(-0.04, 0.07), Vector2(0.04, 0.07), Vector2(0.05, -0.04), Vector2(0.0, -0.09), Vector2(-0.05, -0.04)].map(func(v): return v * k), 0.012 * k, K.rp(K.BONE_Y))
		M.dline(pt, Tw, pc + n * 0.012 * k + Vector3(0, -0.025, 0.04) * k, pc + n * 0.012 * k + Vector3(0, 0, -0.05) * k, K.BONE_S, n)
		M.dline(pt, Tw, pc + n * 0.012 * k + Vector3(0, 0.025, 0.04) * k, pc + n * 0.012 * k + Vector3(0, 0, -0.05) * k, K.BONE_S, n)
	# fang feet
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		var p := top + Vector3(cos(an) * rad * 0.85, sin(an) * rad * 0.85, -hgt * 0.98)
		K.cone(pt, Tw, p, p + Vector3(cos(an) * 0.03 * k, sin(an) * 0.03 * k, -0.07 * k), 0.018 * k, K.rp(K.FANG), 5)
	# bail: a bronze arc from the rim to the hand
	for s: float in [-1.0, 1.0]:
		var p0 := top + Vector3(0, s * rad * 1.05, 0.0)
		K.tube(pt, Tw, [p0, p0.lerp(hw, 0.5) + Vector3(0, s * 0.03 * k, 0.0), hw], [Vector2(0.012, 0.012) * k, Vector2(0.012, 0.012) * k, Vector2(0.012, 0.012) * k],
			Vector3(1, 0, 0), func(_t, _a): return brl, 5, 2, {"caps": false})
	# seed-light inside: glowing seeds heaped above the rim
	if glow > 0.0:
		for i in 5:
			var an := TAU * i / 5.0
			K.blob(pt, Tw, top + Vector3(cos(an) * rad * 0.45, sin(an) * rad * 0.45, 0.015 * k), Vector3(0.035, 0.03, 0.03) * k, K.rp(K.ACID), an, 0.0, 0.0, 6)
		H.shard_n(pt, Tw, top + Vector3(0, 0, 0.02 * k), UPZ, Vector3(1, 0, 0), [Vector2(-0.09, 0.0), Vector2(0.0, 0.09), Vector2(0.09, 0.0), Vector2(0.0, -0.09)].map(func(v): return v * k),
			0.01 * k, K.rp(K.CRYSTAL), {"glass": true})


## The cone (Mesopotamian purifier cone, serpent-forged): a bone grip in the hand hw, a cone of overlapping bronze
## fang-scales along d, a seed-lit acid tip. Returns the tip (world).
static func cone(pt: Dictionary, Tw: Dictionary, hw: Vector3, d: Vector3, k: float, glow := 0.6) -> Vector3:
	d = d.normalized()
	var e1 := d.cross(UPZ if absf(d.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(d).normalized()
	var g0 := hw - d * 0.08 * k
	var b := hw + d * 0.1 * k
	K.tube(pt, Tw, [g0, hw, b], [Vector2(0.03, 0.03) * k, Vector2(0.032, 0.032) * k, Vector2(0.03, 0.03) * k], e2, func(t, _a): return K.rp(K.BONE) if fposmod(t * 4.0, 1.0) < 0.5 else K.rp(K.BONE_S), 6, 1)
	K.blob(pt, Tw, g0, Vector3(0.04, 0.04, 0.04) * k, K.rp(K.BRONZE_L), 0.0, 0.0, 0.0, 6)   # pommel
	var L := 0.42 * k
	var tip := b + d * L
	K.cone(pt, Tw, b, tip, 0.1 * k, K.rp(K.BRONZE), 8)
	# overlapping fang-scales, spiralled, pointing back toward the grip (pine-cone read, but hard)
	var rows := 5
	for i in rows:
		var t := 0.08 + 0.78 * float(i) / (rows - 1)
		var rr := 0.1 * k * (1.0 - t) + 0.02 * k
		for j in 7:
			var an := TAU * j / 7.0 + i * 0.45
			var rd := e1 * cos(an) + e2 * sin(an)
			var c := b + d * L * t + rd * rr
			H.shard_n(pt, Tw, c, rd + d * 0.35, -d + rd * 0.25, H.blade(0.06 * k * (1.0 - 0.6 * t), 0.09 * k * (1.0 - 0.5 * t), 0.0, 700 + i * 7 + j), 0.012 * k,
				K.rp(K.BRONZE_L if (i + j) % 2 else K.BRONZE))
	# seed-lit tip
	if glow > 0.0:
		H.spike(pt, Tw, tip - d * 0.1 * k, tip + d * 0.06 * k, 0.03 * k, K.rp(K.ACID))
		H.shard_n(pt, Tw, tip, e1, d, H.blade(0.05 * k, 0.16 * k, 0.0, 777), 0.01 * k, K.rp(K.ACID), {"glass": true})
	return tip + d * 0.06 * k


## Venom bite spray: glass strings and droplets from the fangs along dir.
static func spray(S: Array, Tw: Dictionary, p0: Vector3, dir: Vector3, L: float, seed: int) -> void:
	var sp := M.part(S, 1, 0.1)
	var e1 := dir.cross(UPZ).normalized()
	for s in 3:
		var nodes: Array = []
		var radii: Array = []
		var off := e1 * (float(s) - 1.0) * 0.08
		for i in 7:
			var t := float(i) / 6.0
			nodes.append(p0 + dir * L * t + off * t + Vector3(0, 0, -0.35 * t * t))
			radii.append(Vector2(0.022, 0.022) * (1.0 - 0.7 * t))
		K.tube(sp, Tw, nodes, radii, e1.cross(dir), func(_t, _a): return K.rp(K.ACID), 6, 2, {"glass": true})
	for i in 10:
		var t := 0.3 + 0.8 * H.rnd(seed + i)
		var p := p0 + dir * L * t + e1 * (H.rnd(seed + 20 + i) - 0.5) * 0.35 + Vector3(0, 0, -0.35 * t * t - 0.1 * H.rnd(seed + 40 + i))
		H.shard_n(sp, Tw, p, e1, dir, H.blade(0.03, 0.08, 0.0, seed + 60 + i), 0.01, K.rp(K.ACID), {"glass": true})
	for i in 3:   # venom strings hanging from the fangs
		var p := p0 + e1 * (float(i) - 1.0) * 0.05
		K.tube(sp, Tw, [p, p + Vector3(0, 0, -0.12), p + Vector3(0.02, 0, -0.24 - 0.06 * i)], [Vector2(0.01, 0.01), Vector2(0.006, 0.006), Vector2(0.012, 0.012)], Vector3(1, 0, 0),
			func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
	R.burst(S, Tw, p0 + dir * L, 0.45, seed + 90)


## M4 sprite sets (shot-list ids). The approved concept poses are the key frames; motion is built round them: the hood
## flares in every wind-up, the robe swings with the gait, the seed-light dies with the body.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # breathing, the hood breathes, a tongue flick, the seed-light pulses, the cone bobs
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(R.with(nt, {"bob": 0.015 * sin(t), "flare": 0.3 + 0.07 * sin(t), "tongue": [0.2, 0.9, 0.3, 0.0][j], "hy": 0.1 * sin(t),
			"tail": 0.3 * sin(t), "seedglow": 0.6 + 0.3 * sin(t), "ra": [0.7 + 0.04 * sin(t), 0.3, 1.5], "la": [0.15 + 0.04 * sin(t), 0.3, 0.35]}))
	var walk: Array = []   # gait loop; the vessel swings on its bail arm, the cone is carried high, tail counter-sways
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(R.with(nt, {"ph": j / 8.0, "stride": 0.9, "bob": 0.035 * cos(2.0 * t), "lean": 0.12, "tail": 0.5 * sin(t), "hy": 0.06 * sin(t),
			"flare": 0.3, "tongue": 0.5 if j == 5 else 0.0, "la": [0.15 - 0.3 * sin(t), 0.3, 0.35], "ra": [0.7 + 0.1 * sin(t), 0.3, 1.5],
			"cd": Vector3(0.25 + 0.1 * sin(t), 0.1, 1.0)}))
	# cone strike: hood flares, the cone is hauled up and back (wind-up), hauled down in the seed-light arc, impact,
	# follow-through, recover
	var cs: Dictionary = P.cone_strike
	var wind := R.with(nt, {"flare": 1.0, "jaw": 0.4, "crouch": 0.3, "lean": -0.08, "hp": -0.15, "ra": [2.7, 0.3, 0.5], "la": [0.1, 0.5, 0.5],
		"cd": Vector3(-0.6, 0.0, 1.0), "tail": 0.3, "seedglow": 1.0})
	var atk: Array = [R.with(nt, {"flare": 0.7, "jaw": 0.2, "crouch": 0.2, "ra": [1.4, 0.3, 1.0], "cd": Vector3(-0.1, 0.0, 1.0)}), wind,
		R.with(R.mix(wind, cs, 0.55), {"strike": 0.5, "impact": 0.0, "cd": Vector3(0.6, 0.0, 0.5)}), R.with(cs, {"strike": 1.0, "impact": 1.0}),
		R.with(cs, {"strike": 1.0, "impact": 0.45, "lean": 0.36, "crouch": 0.45, "jaw": 0.5}), R.without(R.mix(cs, nt, 0.6), ["strike"])]
	atk[5]["flare"] = 0.6
	# plant seed: raises the cone, kneels, dips, presses it into the ground; the seed sprouts and the seed-ground ring
	# spreads out, then holds the press while the ring settles
	var ps: Dictionary = P.plant_seed
	var raise := R.with(nt, {"flare": 0.6, "tongue": 0.4, "crouch": 0.25, "lean": 0.0, "hp": -0.1, "ra": [2.4, 0.2, 0.4], "cd": Vector3(0.2, 0.0, 1.0), "seedglow": 1.0})
	var dip := R.with(R.mix(raise, R.without(ps, ["plant", "cd"]), 0.55), {"cd": Vector3(0.7, 0.0, 0.3)})
	var plant: Array = [R.mix(nt, raise, 0.5), raise, dip]
	var pl := [0.0, 0.2, 0.5, 0.8, 1.0]
	var sg := [0.1, 0.4, 0.75, 1.0, 1.0]
	for i in 5:
		plant.append(R.with(ps, {"plant": pl[i], "sprout": sg[i], "tongue": [0.0, 0.8, 0.3, 1.0, 0.4][i], "flare": 0.6 + 0.15 * sin(PI * i / 4.0)}))
	# shroud: hunkers under the mantle while the cocoon closes; plays once and holds
	var sp: Dictionary = P.shroud
	var shroud: Array = [R.with(R.mix(nt, sp, 0.35), {"shroud": 0.25}), R.with(R.mix(nt, sp, 0.7), {"shroud": 0.6}), R.with(sp, {"shroud": 0.85}), sp.duplicate()]
	# death: knees buckle, it sags onto its knees and slumps forward into a heap under the robe, head down on the
	# ground; the cone drops, the hood folds, eyes and seed-light die. (A full forward topple stands the tail straight
	# up on this rig, so the body ends slumped, the tail lying behind: ORCH default (builder).)
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var e := 1.0 - pow(1.0 - t, 2.0)
		death.append(R.with(nt, {"crouch": minf(1.0, t * 1.6), "kneel": e, "fall": 0.3 * e, "fall_dir": -1.0, "glow": 1.0 - t, "seedglow": 0.8 * (1.0 - t),
			"flare": 0.5 * (1.0 - t), "hp": 0.1 + 0.85 * e, "lean": 0.05 - 0.12 * e, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t),
			"tail": 0.4 * t, "ra": [0.7 + 0.3 * e, 0.3 + 0.15 * e, 1.5 - 1.3 * e], "la": [0.15 + 0.8 * e, 0.3 + 0.2 * e, 0.35 - 0.15 * e],
			"cd": Vector3(0.25, 0.1, 1.0).lerp(Vector3(1.0, 0.5, -0.2), e).normalized()}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"cone_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"plant_seed": {"kind": "signature", "fps": 8, "loop": false, "frames": plant},
		"shroud": {"kind": "defense", "fps": 8, "loop": false, "frames": shroud},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.3, "tongue": 0.6, "lean": 0.05, "crouch": 0.15, "hp": 0.1, "ra": [0.7, 0.3, 1.5], "la": [0.15, 0.3, 0.35], "cd": Vector3(0.25, 0.1, 1.0)},
		"cone_strike": {"flare": 0.9, "jaw": 0.7, "lean": 0.3, "crouch": 0.4, "ph": 0.3, "stride": 1.1, "hp": 0.0,
			"ra": [1.1, 0.25, 0.2], "la": [0.2, 0.55, 0.5], "cd": Vector3(0.9, 0.0, -0.45), "strike": true, "seedglow": 1.0},
		"venom_bite": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.15, "crouch": 0.35, "ph": 0.35, "stride": 1.2,
			"ra": [-0.3, 0.6, 0.9], "la": [-0.2, 0.5, 0.6], "cd": Vector3(-0.3, 0.3, 1.0), "bite": true},
		"plant_seed": {"flare": 0.6, "tongue": 0.8, "lean": 0.75, "crouch": 0.85, "kneel": 0.6, "hp": 0.1, "ra": [1.0, 0.15, 0.1], "la": [-0.3, 0.5, 1.1],
			"cd": Vector3(0.45, 0.0, -1.0), "plant": 1.0, "seedglow": 1.0},
		"shroud": {"flare": 0.15, "lean": 0.35, "crouch": 0.8, "hp": 0.4, "ra": [1.2, -0.2, 1.9], "la": [1.2, -0.2, 1.9], "cd": Vector3(0.3, -0.6, 0.6), "shroud": 1.0},
	}


static func kit() -> Dictionary:
	return {
		"vessel": func(S: Array) -> void:
			vessel(M.part(S, 1), M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.75), 3.2 / 2.8, 1.0),
		"cone": func(S: Array) -> void:
			cone(M.part(S, 1), M.pose(Vector2.ZERO, 0.0), Vector3(0, -0.36, 0.25), Vector3(0, 1, 0), 3.2 / 2.8, 1.0),
	}
