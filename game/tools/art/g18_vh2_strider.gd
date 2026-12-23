extends RefCounted
## G18 Vhessar v2, STRIDER, machine redesign 3 (builder b1, M7). Owner interview 2026-12-10 21:02-22:14 (SPEC_v2
## "Machine redesign 3 interview"): MQ1 a hovering AI construct (no ground contact); MQ2 a crystal-lattice mind at the
## centre; MQ3 separated floating scale-plate shards held by fields; MQ4 role kept: fast skirmisher with phase dash
## (ORCH default: fast ion skirmisher); MQ5 mounted hardware: a pulse lance (ion barrel) under the prow; MQ6 worn
## black-green alloy, bronze edges, venom-green light; MQ7/MQ8 serpent sigil and invented runes on the plates.
## Silhouette: a small sleek arrowhead dart; two long hooked edge-blades swept back like wings swing out as scythes
## (blade_cut), close over the lattice (light_guard). Sets (v1 ids kept): idle, stride, blade_cut, pulse_lance,
## phase_dash, light_guard, disrupted, death. Shared parts: tools/art/g18_vh2_ai_lib.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
# sprite-tool contract (g18_vh2_sheet.gd): NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX
const NAME := "Strider"
const SIZE_M := 7.3
const CELL := Vector2i(216, 108)
const PIV := Vector2(108, 74)
const LC := Vector3(0.0, 0.0, 2.25)   # lattice centre at rest: the hover height
const LS := 0.78                      # lattice cage radius


## Plates in the body frame (origin = lattice centre, x forward, y left, z up). g: motion group; sd: side.
static func plates() -> Array:
	var P: Array = []
	P.append({"id": "prow", "c": Vector3(1.75, 0, -0.1), "n": Vector3(0.12, 0, 1), "v": Vector3(1, 0, -0.1), "w": 0.75, "l": 2.3, "th": 0.11,
		"k": "blade", "r": 2, "team": true, "lit": true, "g": "prow"})
	for sd: float in [1.0, -1.0]:   # mandible fangs hugging the pulse lance
		P.append({"id": "mand", "c": Vector3(1.95, sd * 0.42, -0.42), "n": Vector3(0.1, sd, 0.2), "v": Vector3(1, -sd * 0.12, 0.0), "w": 0.62, "l": 1.8,
			"th": 0.09, "k": "fang", "r": 1, "g": "mand", "sd": sd, "mir": sd < 0.0})
	for sd: float in [1.0, -1.0]:   # the two edge-blades: long hooked fangs swept back like wings
		P.append({"id": "edge", "c": Vector3(-0.5, sd * 1.2, -0.3), "n": Vector3(0.1, sd * 0.3, 1), "v": Vector3(-1, sd * 0.62, -0.05), "w": 0.85, "l": 2.9,
			"th": 0.11, "k": "fang", "r": 2, "g": "edge", "sd": sd, "mir": sd > 0.0})
	for sd: float in [1.0, -1.0]:   # dorsal scales behind the lattice, carrying the sigil
		P.append({"id": "shoulder", "c": Vector3(-1.05, sd * 0.6, 0.3), "n": Vector3(-0.2, sd * 1.2, 0.8), "v": Vector3(-1, sd * 0.3, 0.25), "w": 0.75, "l": 1.45,
			"th": 0.1, "k": "scale", "r": 1, "sigil": true, "g": "shoulder", "sd": sd})
	P.append({"id": "fin", "c": Vector3(-1.55, 0, 0.72), "n": Vector3(0, 1, 0.1), "v": Vector3(-1, 0, 0.6), "w": 0.6, "l": 1.6, "th": 0.09,
		"k": "blade", "r": 2, "team": true, "lit": true, "g": "fin"})
	P.append({"id": "keel", "c": Vector3(-0.35, 0, -0.9), "n": Vector3(-0.1, 0, -1), "v": Vector3(-1, 0, -0.05), "w": 0.7, "l": 1.4, "th": 0.09,
		"k": "kite", "r": 0, "g": "keel"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "tail", "c": Vector3(-2.2, sd * 0.3, -0.15), "n": Vector3(0, sd * 0.6, 1), "v": Vector3(-1, sd * 0.12, -0.04), "w": 0.5, "l": 1.3,
			"th": 0.08, "k": "sliver", "r": 1, "team": sd > 0.0, "g": "tail", "sd": sd})
	return P


static func _pose(p: Dictionary, a: Dictionary, i: int) -> Array:
	var c: Vector3 = p.c
	var n: Vector3 = (p.n as Vector3).normalized()
	var v: Vector3 = (p.v as Vector3).normalized()
	var l: float = p.l
	var g: String = p.g
	var sd := float(p.get("sd", 0.0))
	var Z := Vector3(0, 0, 1)
	var sp := float(a.get("spread", 0.0))   # spread open (wind-up) / tucked (negative, speed)
	if sp != 0.0:
		c += Vector3(0.15 * c.x, c.y, c.z).normalized() * sp * 0.3
	# lock (pulse lance wind-up): prow lifts, edge-blades brace outward, tail straightens
	var lk := float(a.get("lock", 0.0))
	if lk > 0.0:
		if g == "prow":
			c += Vector3(0.1, 0, 0.12) * lk
		elif g == "mand":
			var rear := c - v * l * 0.5
			v = v.rotated(Z, sd * 0.35 * lk)
			n = n.rotated(Z, sd * 0.35 * lk)
			c = rear + v * l * 0.5
		elif g == "edge":
			var root := c - v * l * 0.5
			v = v.rotated(Z, sd * 0.25 * lk)
			n = n.rotated(Z, sd * 0.25 * lk)
			c = root + v * l * 0.5 + Vector3(0, 0, 0.1) * lk
	# blade (blade_cut): the edge-blades swing round on their roots until they point forward-out as scythes
	var bl := float(a.get("blade", 0.0))
	if bl > 0.0 and g == "edge":
		var root := Vector3(0.1, sd * 0.75, -0.05)
		# ORCH fix 2 (M7 re-review rev-i): the locked scythe pointed forward-out almost level (z 0.08); in the 2:1 sprite
		# projection a level blade pointing toward the camera draws DOWN the screen, onto the ground ring (a strut read,
		# blade_cut f1 facing 2). A blade never projects below its root when its rise is >= 0.51 x its level length, so
		# the scythes are raised (z 0.7 against a level length of 1.0-1.14).
		var tv: Vector3 = Vector3(1, sd * (0.55 - 0.5 * float(a.get("sweep", 0.0))), 0.7).normalized()
		var tn: Vector3 = Vector3(-0.1, sd * 0.2, 1)
		tn = (tn - tv * tn.dot(tv)).normalized()
		var r := AL.lerp_pose([c, n, v], [root + tv * l * 0.5, tn, tv], bl)
		c = r[0]
		n = r[1]
		v = r[2]
		# f4 (M7 review fix): mid-swing (wind-up f0, recover f5) the straight lerp passed through a flat sideways blade,
		# which in the side facings points at the camera and reads as a strut down to the ground ring. Lift the blade
		# on its root while it swings (sin bump: 0 at rest and at the locked scythe), so it rises out and up instead.
		var lift := sin(PI * bl) * 0.85
		if lift > 0.01:
			var broot := c - v * l * 0.5 + Vector3(0, 0, 0.12) * lift
			v = (v + Vector3(-0.35 * lift, 0, lift)).normalized()   # raked back too: a diagonal, never a mast or a strut
			n = (n - v * n.dot(v)).normalized()
			c = broot + v * l * 0.5
	# guard (light_guard): the edge-blades close forward over the lattice, crossing in front of it; shoulders tuck
	var gd := float(a.get("guard", 0.0))
	if gd > 0.0:
		if g == "edge":
			# f4 (M7 review fix): the blades cross ABOVE the front of the lattice, both rising and raked forward, so from
			# the side they are diagonals well above the hull bottom (the old cross was edge-on vertical: a strut read)
			var tv := Vector3(0.5, -sd * 0.8, 0.6).normalized()   # ORCH fix 2: rise >= 0.51 x level length (0.94), so no facing draws it below its root
			var gn := Vector3(1, 0, 0.7)
			var q := [Vector3(1.05, sd * 0.08, 0.72), (gn - tv * gn.dot(tv)).normalized(), tv]
			var r := AL.lerp_pose([c, n, v], q, gd)
			c = r[0]
			n = r[1]
			v = r[2]
		elif g == "shoulder":
			c += Vector3(0.3, -sd * 0.15, 0.05) * gd
			n = n.rotated(Vector3(1, 0, 0), sd * 0.4 * gd)
		elif g == "prow" or g == "mand":
			c -= Vector3(0.35, 0, 0) * gd
	var tr := float(a.get("trail", 0.0))   # stride: the tail slivers stream and flick
	if tr > 0.0 and g == "tail":
		c += Vector3(-0.2, 0.18 * sin(float(a.get("ph", 0.0)) + sd), 0.06) * tr
	var br := float(a.get("breath", 0.0))
	if br != 0.0:
		# s7 (M7 sprites): each shard drifts on its own phase round the loop phase bt (seamless: bt runs 0..TAU)
		var bph := float(a.get("bt", 0.0)) + i * 1.7
		c += Vector3(0.04 * sin(bph + 1.3), 0.04 * cos(bph + 0.4 * i), 0.09 * sin(bph)) * br
	var sg := float(a.get("sag", 0.0))   # disrupted: plates drift apart and sag
	if sg > 0.0:
		c += (Vector3(0.15 * c.x, c.y, c.z).normalized() * 0.2 + Vector3(0, 0, -(0.08 + 0.15 * H.rnd(i + 70)))) * sg
		var ax := Vector3(H.rnd(i + 80) - 0.5, H.rnd(i + 90) - 0.5, H.rnd(i + 100) - 0.5).normalized()
		var an := (0.08 + 0.17 * H.rnd(i + 110)) * sg
		n = n.rotated(ax, an)
		v = v.rotated(ax, an)
	return [c, n, v]


static func _body(a: Dictionary) -> Array:
	var B := Basis(Vector3(1, 0, 0), float(a.get("roll", 0.0))) * Basis(Vector3(0, 1, 0), -float(a.get("pitch", 0.0)))
	var o := Vector3(LC.x + float(a.get("fwd", 0.0)), 0.0, LC.z + float(a.get("bob", 0.0)) - 0.3 * float(a.get("sag", 0.0)))
	return [B, o]


static func _w(bo: Array, q: Array) -> Array:
	var B: Basis = bo[0]
	var o: Vector3 = bo[1]
	return [o + B * (q[0] as Vector3), B * (q[1] as Vector3), B * (q[2] as Vector3)]


static func _fall(q: Array, p: Dictionary, i: int, fall: float) -> Array:
	if fall <= 0.0:
		return q
	var d := 0.3 * H.rnd(i + 200)
	var t := clampf((fall - d) / (1.0 - d), 0.0, 1.0)
	return AL.lerp_pose(q, AL.fallen(q[0], float(p.l), float(p.th), LC, i, 9, 1.0), t * t)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.6))
	var pulse := float(a.get("pulse", 0.4))
	var fall := float(a.get("fall", 0.0))
	var aseed := int(a.get("aseed", 0))
	var bo := _body(a)
	var B: Basis = bo[0]
	var lc: Vector3 = bo[1]
	if fall > 0.0:
		lc = lc.lerp(Vector3(LC.x, 0.15, LS * 0.9), fall * fall)
	AL.hover_shadow(S, T, lc + Vector3(0.3, 0, 0), Vector2(3.9, 2.0) * (1.0 - 0.4 * fall), glow * (1.0 - fall))
	var lat := AL.lattice(S, T, LS * (1.0 + 0.1 * float(a.get("flare", 0.0))), pulse, glow,
		{"c": lc, "spin": float(a.get("spin", 0.0)), "crack": fall, "flick": int(a.get("flick", -1)), "up": B * Vector3(0, 0, 1), "floor": 0.18})
	var P := plates()
	var info: Array = []
	var lit_all := glow > 0.85
	var poses_w: Array = []
	for i in P.size():
		var p: Dictionary = P[i]
		var q := _fall(_w(bo, _pose(p, a, i)), p, i, fall)
		poses_w.append(q)
		var col: Color = K.ALLOY if (p.id == "shoulder" or p.id == "prow") else K.ALLOY_K
		info.append(AL.plate(S, T, q[0], q[1], q[2], float(p.w), float(p.l), float(p.th), String(p.k), int(p.r), bool(p.get("sigil", false)),
			bool(p.get("team", false)), {"seed": 31 + i * 3, "glow": glow, "lit": lit_all or bool(p.get("lit", false)), "emit": lat.c, "col": col, "mirror": bool(p.get("mir", false))}))
	# ---- pulse lance (MQ5): an ion barrel slung under the prow
	var cq := _w(bo, [Vector3(0.6 - 0.3 * float(a.get("guard", 0.0)), 0, -0.3), Vector3(0, 0, 1), Vector3(1, 0, 0)])
	if fall > 0.0:
		cq = AL.lerp_pose(cq, [Vector3(LC.x + 0.8, -0.7, 0.42), Vector3(0, -0.3, 1).normalized(), Vector3(0.95, 0.3, 0).normalized()], clampf(fall * 1.2, 0.0, 1.0))
	var ln := AL.ion_cannon(S, T, cq[0], cq[2], cq[1], 2.5, 0.11, {"glow": glow, "coils": 3, "recoil": float(a.get("recoil", 0.0))})
	# ---- fields: arcs from the lattice to the plate emitters, and between the tail slivers
	var nodes: Array = lat.nodes
	for k in info.size():
		if k >= 9:
			continue
		AL.field_arc(S, nodes[(k * 5 + aseed) % nodes.size()], info[k].emit, T, glow * (1.0 - fall), aseed * 31 + k, {"r": 0.022, "amp": 0.14})
	AL.field_arc(S, info[9].emit, info[10].emit, T, glow * (1.0 - fall), aseed * 7 + 3, {"r": 0.02, "amp": 0.2, "n": 4})
	# ---- effects
	var cd: Vector3 = ln.dir
	var mz: Vector3 = ln.muzzle
	var chg := float(a.get("charge", 0.0))
	if chg > 0.0:
		AL.charge(S, T, mz + cd * 0.3, 0.3, chg, aseed)
	var bm := float(a.get("beam", 0.0))
	if bm > 0.0:
		AL.beam(S, T, mz + cd * 0.15, cd, float(a.get("bl", 7.0)) * bm, 0.09, {})
		var pr := float(a.get("pring", 0.0))   # the pulse: a jagged shock ring travelling down the beam
		if pr > 0.0:
			var c0 := mz + cd * (1.0 + 5.0 * pr)
			var e1 := cd.cross(Vector3(0, 0, 1)).normalized()
			var e2 := cd.cross(e1).normalized()
			for k in 8:
				var a0 := TAU * k / 8.0
				var a1 := TAU * (k + 1) / 8.0
				AL.field_arc(S, c0 + (e1 * cos(a0) + e2 * sin(a0)) * 0.45, c0 + (e1 * cos(a1) + e2 * sin(a1)) * 0.45, T, 1.0, aseed * 13 + k, {"r": 0.035, "amp": 0.15, "n": 2})
	var sl := float(a.get("slash", 0.0))   # blade_cut: torn venom cut-arcs swept by the edge-blade tips
	if sl > 0.0 and K.FX:
		var spt := M.part(S, 1, 0.08)
		for k in 2:
			var q: Array = poses_w[3 + k]
			var sdk := 1.0 if k == 0 else -1.0
			var cc: Vector3 = lc + Vector3(0.3, 0, -0.1)
			var prev_o := Vector3.ZERO
			var prev_i := Vector3.ZERO
			for j in 15:
				var th := lerpf(-0.35, 1.5, j / 14.0) * sl + 0.6 * float(a.get("sweep", 0.0))
				var d := Vector3(cos(th), sdk * sin(th), 0.0)
				var rr := 2.6 + (0.12 if j % 4 == 0 else 0.0)
				var wdt := 0.05 + 0.36 * sin(PI * j / 14.0)
				var po := cc + d * rr + Vector3(0, 0, -0.25 * sin(PI * j / 14.0))
				var pi_ := cc + d * (rr - wdt) + Vector3(0, 0, -0.25 * sin(PI * j / 14.0))
				if j > 0:
					M.face(spt, T, [prev_o, po, pi_, prev_i], cc - Vector3(0, 0, 3), K.rp(K.ACID), {"glass": true, "edge": false})
					M.face(spt, T, [prev_o, prev_i, pi_, po], cc + Vector3(0, 0, 3), K.rp(K.ACID), {"glass": true, "edge": false})
				prev_o = po
				prev_i = pi_
	var ph := float(a.get("phase", 0.0))   # phase_dash: venom-glass afterimages of the shards strung out behind
	if ph > 0.0 and K.FX:
		for g in 3:
			var off := B * Vector3(-(1.3 + 1.2 * g) * ph, 0.12 * g * ph, 0)
			var gcol := K.ACID if g == 0 else (K.CRYSTAL if g == 1 else K.ACID_D)
			for i in P.size():
				if (i + g) % 2 == 1 and g > 0:
					continue   # each echo is thinner, torn
				var p: Dictionary = P[i]
				var q: Array = poses_w[i]
				var gp := M.part(S, 1, 0.07)
				H.shard_n(gp, T, (q[0] as Vector3) + off, q[1], q[2], AL.outline(String(p.k), float(p.w) * (1.0 - 0.15 * g), float(p.l), 31 + i * 3), 0.05,
					K.rp(gcol), {"glass": true, "edge": false})
	var spk := float(a.get("spark", 0.0))
	if spk > 0.0:
		var pts: Array = []
		for r: Dictionary in info:
			pts.append(r.emit)
		AL.sparks(S, T, pts, int(a.get("sseed", 0)), spk)
	return {"T": T, "focus": lc}


static func kit() -> Dictionary:
	return {"sigil_plate": func(S: Array) -> void:
		AL.plate(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.75, 1.45, 0.1, "scale", 1, true, false,
			{"seed": 31 + 5 * 3, "glow": 0.6, "col": K.ALLOY, "emit": Vector3(-1, 0, 1.0)})}


static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.6, "pulse": 0.4},
		"stride": {"pitch": -0.16, "roll": 0.14, "trail": 1.0, "ph": 0.8, "spread": -0.4, "bob": -0.12, "glow": 0.65, "pulse": 0.4},
		"blade_cut": {"blade": 1.0, "sweep": 0.6, "slash": 1.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "roll": -0.2, "pitch": -0.05, "aseed": 3},
		"pulse_lance": {"lock": 1.0, "spread": 0.4, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 7.0, "pring": 0.5, "recoil": 0.6, "aseed": 5},
		"phase_dash": {"pitch": -0.2, "spread": -0.4, "phase": 1.0, "flare": 0.6, "pulse": 0.8, "glow": 0.95, "bob": -0.25, "aseed": 7},
		"light_guard": {"guard": 1.0, "glow": 0.55, "pulse": 0.2, "aseed": 9},
	}


static func _p(over: Dictionary) -> Dictionary:
	var a: Dictionary = poses().neutral.duplicate()
	a.merge(over, true)
	return a


static func _mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := p.duplicate()
	for k in q:
		o[k] = lerpf(float(p.get(k, 0.0)), float(q[k]), t) if (q[k] is float or q[k] is int) else q[k]
	return o


static func sets() -> Dictionary:
	var N: Dictionary = poses().neutral
	var idle: Array = []   # s7: hover bob, each shard drifts on its own phase, slight sway, lattice pulses/turns, arcs flicker
	for j in 6:
		var t := TAU * j / 6.0
		idle.append(_p({"bob": 0.09 * sin(t), "breath": 1.0, "bt": t, "roll": 0.025 * sin(t + 1.0), "pitch": 0.015 * cos(t), "pulse": 0.4 + 0.25 * sin(t), "glow": 0.6 + 0.1 * sin(t), "spin": TAU / 6.0 * j / 6.0, "aseed": j}))
	var mv: Array = []   # stride: fast hover glide, nose down, banking, the tail slivers flick
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(_p({"pitch": -0.16, "roll": 0.14 * sin(t), "trail": 1.0, "ph": t, "breath": 0.5, "bt": t, "spread": -0.4, "bob": -0.12 + 0.05 * sin(2.0 * t), "aseed": j}))
	var bc_k := [   # blade_cut: wind-up (blades swing out and lock, lattice flares), the scissor sweep, recover
		{"blade": 0.5, "sweep": 0.0, "flare": 0.5, "pulse": 0.7, "glow": 0.8, "roll": 0.1},
		{"blade": 1.0, "sweep": 0.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "roll": 0.15},
		{"blade": 1.0, "sweep": 0.4, "slash": 0.6, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "roll": -0.05},
		{"blade": 1.0, "sweep": 0.8, "slash": 1.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "roll": -0.2},
		{"blade": 0.8, "sweep": 1.0, "slash": 0.5, "flare": 0.7, "pulse": 0.8, "glow": 0.9, "roll": -0.15},
		{"blade": 0.3, "sweep": 0.5, "flare": 0.3, "pulse": 0.5, "glow": 0.7, "roll": -0.05}]
	var bc: Array = []
	for j in bc_k.size():
		var d: Dictionary = bc_k[j]
		d["aseed"] = 10 + j
		bc.append(_p(d))
	var pl_k := [   # pulse_lance: plates lock, lattice flares, charge, the pulse fires down the lance, recover
		{"lock": 0.5, "spread": 0.2, "flare": 0.5, "pulse": 0.7, "glow": 0.8},
		{"lock": 1.0, "spread": 0.4, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 0.7},
		{"lock": 1.0, "spread": 0.4, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 6.0, "pring": 0.15, "recoil": 1.0},
		{"lock": 1.0, "spread": 0.4, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 6.0, "pring": 0.6, "recoil": 0.6},
		{"lock": 0.8, "spread": 0.3, "flare": 0.7, "pulse": 0.8, "glow": 0.9, "beam": 0.4, "bl": 6.0, "recoil": 0.2},
		{"lock": 0.3, "spread": 0.1, "flare": 0.3, "pulse": 0.5, "glow": 0.7}]
	var pl: Array = []
	for j in pl_k.size():
		var d: Dictionary = pl_k[j]
		d["aseed"] = 20 + j
		pl.append(_p(d))
	var pd_k := [   # phase_dash: tuck, flare, smear forward into venom afterimages, re-form
		{"pitch": -0.1, "spread": -0.3, "flare": 0.5, "pulse": 0.7, "glow": 0.85},
		{"pitch": -0.2, "spread": -0.4, "phase": 0.5, "flare": 0.8, "glow": 1.0, "bob": -0.2},
		{"pitch": -0.2, "spread": -0.4, "phase": 1.0, "flare": 0.6, "glow": 0.95, "bob": -0.25},
		{"pitch": -0.15, "spread": -0.3, "phase": 0.7, "flare": 0.5, "glow": 0.9, "bob": -0.2},
		{"pitch": -0.05, "spread": -0.1, "phase": 0.3, "glow": 0.8},
		{"pitch": 0.0, "glow": 0.7}]
	var pd: Array = []
	for j in pd_k.size():
		var d: Dictionary = pd_k[j]
		d["aseed"] = 30 + j
		pd.append(_p(d))
	var gdp: Dictionary = poses().light_guard
	var lg: Array = []
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		lg.append(_mix(N, gdp, t))
	var dis: Array = []
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.14]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		dis.append(_p({"sag": minf(1.0, (j + 1) / 4.0), "glow": gl[j], "pulse": 0.0, "flick": j, "spark": sk[j], "sseed": j, "aseed": 40 + j}))
	var dth: Array = []
	var dg := [0.3, 0.15, 0.05, 0.0, 0.0, 0.0]
	for j in 6:
		dth.append(_p({"sag": minf(1.0, j / 2.0), "fall": minf(1.0, j / 4.0), "glow": dg[j], "pulse": 0.0, "flick": j, "spark": 0.5 if j < 2 else 0.0, "sseed": 50 + j}))
	return {
		"idle": {"kind": "idle", "fps": 6, "loop": true, "frames": idle},
		"stride": {"kind": "move", "fps": 12, "loop": true, "frames": mv},
		"blade_cut": {"kind": "attack", "fps": 12, "loop": false, "frames": bc},
		"pulse_lance": {"kind": "attack", "fps": 10, "loop": false, "frames": pl},
		"phase_dash": {"kind": "signature", "fps": 12, "loop": false, "frames": pd},
		"light_guard": {"kind": "defense", "fps": 8, "loop": false, "frames": lg},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
