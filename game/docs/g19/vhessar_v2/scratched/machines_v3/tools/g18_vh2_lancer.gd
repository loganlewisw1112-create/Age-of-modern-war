extends RefCounted
## G18 Vhessar v2, LANCER, machine redesign 3 (builder b1, M7). Owner interview 2026-12-10 21:02-22:14 (SPEC_v2
## "Machine redesign 3 interview"): MQ1 a hovering AI construct (no ground contact, ground shadow only); MQ2 a
## crystal-lattice mind at the centre; MQ3 separated scale-plate shards floating round it, held by fields, spreading
## open to fire and closing to defend; MQ4 role kept: main battle; MQ5 mounted military hardware (ORCH default: heavy
## ion cannon plus missile tubes; builder: a rear ion turret); MQ6 worn black-green alloy, bronze edges, venom-green
## lattice and ion light; MQ7/MQ8 Vhessar identity from colour, the coiled-serpent sigil and invented runes on the
## plates. Still banned: legs, boxes, a single eye, Machine grey/orange. The silhouette is a floating spear-head: a
## prow of mandible plates round a 5 m ion cannon (the lance), a star of flank shards round the lattice, a trailing
## spine of shrinking tail shards. Sets (v1 ids kept): idle, move, beam_fire, overcharge_lance, shield_tilt,
## disrupted, death. Shared parts: tools/art/g18_vh2_ai_lib.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")

const SPRITE_CANVAS := Vector2i(150, 110)
# sprite-tool contract (g18_vh2_sheet.gd): NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX
const NAME := "Lancer"
const SIZE_M := 12.6
const CELL := Vector2i(324, 168)
const PIV := Vector2(162, 118)
const LC := Vector3(0.3, 0.0, 3.2)   # lattice centre at rest (ground frame): the hover height
const LS := 1.3                      # lattice cage radius


## The plate set in the body frame (origin = lattice centre, x forward, y left, z up).
## g: motion group; sd: side (+1 left); vs: upper (+1) / lower (-1); k: tail index.
static func plates() -> Array:
	var P: Array = []
	P.append({"id": "prow_top", "c": Vector3(3.1, 0, -0.02), "n": Vector3(0.14, 0, 1), "v": Vector3(1, 0, -0.1), "w": 1.45, "l": 3.4, "th": 0.17,
		"k": "blade", "r": 3, "team": true, "lit": true, "g": "prow"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "cheek", "c": Vector3(3.05, sd * 0.85, -0.6), "n": Vector3(0.1, sd, 0.1), "v": Vector3(1, -sd * 0.06, 0.0), "w": 1.5, "l": 3.3,
			"th": 0.14, "k": "fang", "r": 2, "g": "cheek", "sd": sd})
	P.append({"id": "chin", "c": Vector3(2.6, 0, -1.12), "n": Vector3(0.15, 0, -1), "v": Vector3(1, 0, 0.1), "w": 0.95, "l": 2.4, "th": 0.13,
		"k": "kite", "r": 0, "g": "chin"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "flank_up", "c": Vector3(-1.7, sd * 1.75, 0.75), "n": Vector3(0.25, sd * 0.55, 1), "v": Vector3(-1, sd * 0.62, 0.22), "w": 1.5, "l": 3.5,
			"th": 0.18, "k": "scale", "r": 2, "sigil": true, "g": "flank", "sd": sd, "vs": 1.0})
		P.append({"id": "flank_lo", "c": Vector3(-1.45, sd * 1.55, -0.6), "n": Vector3(-0.35, sd * 0.45, -1), "v": Vector3(-1, sd * 0.75, -0.18), "w": 1.2, "l": 2.9,
			"th": 0.16, "k": "fang", "r": 2, "team": true, "g": "flank", "sd": sd, "vs": -1.0})
	P.append({"id": "sh_l", "c": Vector3(0.55, 1.0, 1.55), "n": Vector3(0.15, 0.5, 1), "v": Vector3(1, -0.12, -0.12), "w": 1.3, "l": 2.2, "th": 0.14,
		"k": "slab", "r": 1, "g": "dorsal", "sd": 1.0})
	P.append({"id": "sh_r", "c": Vector3(0.45, -1.0, 1.6), "n": Vector3(0.15, -0.5, 1), "v": Vector3(1, 0.12, -0.12), "w": 1.05, "l": 2.3, "th": 0.14,
		"k": "blade", "r": 1, "g": "dorsal", "sd": -1.0})
	P.append({"id": "fin", "c": Vector3(-2.3, 0.0, 1.65), "n": Vector3(0, 1, 0.1), "v": Vector3(-1, 0, 0.62), "w": 1.1, "l": 2.9, "th": 0.14,
		"k": "blade", "r": 3, "team": true, "lit": true, "g": "fin"})
	P.append({"id": "keel", "c": Vector3(-0.9, 0, -1.55), "n": Vector3(0, 0, -1), "v": Vector3(-1, 0, 0), "w": 1.5, "l": 2.3, "th": 0.15,
		"k": "kite", "r": 0, "g": "keel"})
	# weapon mount: an ion turret on the rear right (the missile battery rides the left shoulder, sh_l)
	P.append({"id": "sh_turret", "c": Vector3(-2.75, -0.95, 0.75), "n": Vector3(0, -0.35, 1), "v": Vector3(-1, 0, 0.05), "w": 1.0, "l": 1.6, "th": 0.13,
		"k": "slab", "r": 1, "g": "dorsal", "sd": -1.0})
	for k in 3:   # tail: a trailing spine of separated chevron pairs
		for sd: float in [1.0, -1.0]:
			P.append({"id": "tail", "c": Vector3(-2.95 - 0.68 * k, sd * 0.42 * (1.0 - 0.15 * k), 0.0 - 0.13 * k), "n": Vector3(0, sd * 0.75, 1),
				"v": Vector3(-1, 0, -0.06), "w": 1.0 - 0.12 * k, "l": 1.2 - 0.08 * k, "th": 0.12, "k": "scale", "r": 1, "team": k == 0,
				"g": "tail", "sd": sd, "ti": k})
	P.append({"id": "tail", "c": Vector3(-5.0, 0, -0.42), "n": Vector3(0, 0, 1), "v": Vector3(-1, 0, -0.04), "w": 0.75, "l": 1.0, "th": 0.11,
		"k": "scale", "r": 1, "g": "tail", "ti": 3})
	P.append({"id": "sting", "c": Vector3(-5.8, 0, -0.5), "n": Vector3(0, 0.2, 1), "v": Vector3(-1, 0, 0.1), "w": 0.75, "l": 1.9, "th": 0.11,
		"k": "fang", "r": 0, "g": "tail", "ti": 4})
	return P


## Pose of one plate in the body frame for the state a: [c, n, v].
static func _pose(p: Dictionary, a: Dictionary, i: int) -> Array:
	var c: Vector3 = p.c
	var n: Vector3 = (p.n as Vector3).normalized()
	var v: Vector3 = (p.v as Vector3).normalized()
	var l: float = p.l
	var g: String = p.g
	var sd := float(p.get("sd", 0.0))
	var vs := float(p.get("vs", 0.0))
	var Z := Vector3(0, 0, 1)
	# spread (MQ3: plates spread open to fire; negative = tucked for speed)
	var sp := float(a.get("spread", 0.0))
	if sp != 0.0 and g != "cheek":
		var rd := Vector3(0.2 * c.x, c.y, c.z).normalized()
		c += rd * sp * (0.25 if g == "tail" else 0.45)
	# lock (wind-up / fire): mandibles open, prow lifts, flanks brace their tips outward, tail straightens
	var lk := float(a.get("lock", 0.0))
	if lk > 0.0:
		if g == "cheek":
			var rear := c - v * l * 0.5
			v = v.rotated(Z, sd * 0.38 * lk)
			n = n.rotated(Z, sd * 0.38 * lk)
			# s7 (M7 sweep): the opened mandibles also roll their faces up, so from the near-diagonal facing they never
			# stand edge-on as a vertical bronze line under the body (it read as a leg at 1x)
			n = n.rotated(v, sd * 0.45 * lk)
			c = rear + v * l * 0.5
		elif g == "prow":
			c += Vector3(0.15, 0, 0.18) * lk
			n = n.rotated(Vector3(0, 1, 0), -0.08 * lk)
		elif g == "chin":
			c += Vector3(0.1, 0, -0.16) * lk
		elif g == "flank":
			v = v.rotated(Z, -sd * 0.3 * lk)
			n = n.rotated(Z, -sd * 0.3 * lk)
			c += Vector3(0.25, sd * 0.25, 0.0) * lk
		elif g == "fin":
			v = v.rotated(Vector3(0, 1, 0), -0.25 * lk)
	# corona (overcharge signature): the flank shards swing round into a star of blades facing forward
	var co := float(a.get("corona", 0.0))
	if co > 0.0 and g == "flank":
		# s7 (M7 sweep): the lower corona blades fan out flatter (z -0.3 not -0.53) and sit higher, so in the side
		# facings their tips stay well clear of the ground ring instead of reaching it like struts
		var rdir := Vector3(0, sd * 0.85, vs * 0.53).normalized() if vs > 0.0 else Vector3(0, sd * 0.95, -0.3).normalized()
		# s7 (M7 sweep): the lower corona blades sweep back (not straight down), so from the side they read as a star fin,
		# not as a pole to the ground
		var sw := -0.15 if vs > 0.0 else -0.7
		var q := [Vector3(-0.55 + (0.0 if vs > 0.0 else -0.35), 0, 0.0 if vs > 0.0 else 0.25) + rdir * (1.05 + l * 0.45), (Vector3(1, 0, 0) + rdir * 0.25).normalized(), (rdir + Vector3(sw, 0, 0)).normalized()]
		var r := AL.lerp_pose([c, n, v], q, co)
		c = r[0]
		n = r[1]
		v = r[2]
	elif co > 0.0 and g == "fin":
		var r := AL.lerp_pose([c, n, v], [Vector3(-0.7, 0, 1.9), Vector3(0, 1, 0), Vector3(-0.1, 0, 1).normalized()], co)
		c = r[0]
		n = r[1]
		v = r[2]
	# shield (defense): the four flank shards close into an X shield wall in front of the lattice, the shoulders and
	# prow fold down over it, the tail curls in
	var sh := float(a.get("shield", 0.0))
	if sh > 0.0:
		if g == "flank":
			var rdir := Vector3(0, sd * 0.8, vs * 0.55).normalized()
			var q := [Vector3(1.35, 0, 0) + rdir * 0.95, (Vector3(1, 0, 0) - rdir * 0.25).normalized(), (rdir + Vector3(0.18, 0, 0)).normalized()]
			var r := AL.lerp_pose([c, n, v], q, sh)
			c = r[0]
			n = r[1]
			v = r[2]
		elif g == "cheek":
			var rear := c - v * l * 0.5
			v = v.rotated(Z, -sd * 0.1 * sh)
			n = n.rotated(Z, -sd * 0.1 * sh)
			c = rear + v * l * 0.5 - Vector3(0.6, 0, 0) * sh
		elif g == "prow" or g == "chin":
			c -= Vector3(0.6, 0, 0) * sh
		elif g == "dorsal":
			c += Vector3(0.5, -sd * 0.25, -0.1) * sh
			n = n.rotated(Vector3(1, 0, 0), sd * 0.35 * sh)
		elif g == "tail":
			c += Vector3(0.5 + 0.15 * float(p.get("ti", 0)), 0, 0.1) * sh
	# move: the tail spine streams and sways behind
	var tr := float(a.get("trail", 0.0))
	if tr > 0.0 and g == "tail":
		var ti := float(p.get("ti", 0))
		var ph := float(a.get("ph", 0.0))
		c += Vector3(-0.12 * ti, 0.32 * sin(ph - ti * 0.9) * (ti + 1.0) / 4.0, 0.08 * ti) * tr
	# idle sway: the shards breathe on their fields
	var br := float(a.get("breath", 0.0))
	if br != 0.0:
		# s7 (M7 sprites): each shard drifts on its own phase round the loop phase bt (seamless: bt runs 0..TAU)
		var bph := float(a.get("bt", 0.0)) + i * 1.7
		c += Vector3(0.06 * sin(bph + 1.3), 0.06 * cos(bph + 0.4 * i), 0.13 * sin(bph)) * br
	# disrupted: plates drift apart and sag, tilting off true
	var sg := float(a.get("sag", 0.0))
	if sg > 0.0:
		var rd := Vector3(0.2 * c.x, c.y, c.z).normalized()
		c += (rd * 0.28 + Vector3(0, 0, -(0.1 + 0.2 * H.rnd(i + 70)))) * sg
		var ax := Vector3(H.rnd(i + 80) - 0.5, H.rnd(i + 90) - 0.5, H.rnd(i + 100) - 0.5).normalized()
		var an := (0.08 + 0.17 * H.rnd(i + 110)) * sg
		n = n.rotated(ax, an)
		v = v.rotated(ax, an)
	return [c, n, v]


static func _body(a: Dictionary) -> Array:   # [Basis, origin] of the body frame in T
	var B := Basis(Vector3(1, 0, 0), float(a.get("roll", 0.0))) * Basis(Vector3(0, 1, 0), -float(a.get("pitch", 0.0)))
	var o := Vector3(LC.x, 0.0, LC.z + float(a.get("bob", 0.0)) - 0.35 * float(a.get("sag", 0.0)))
	return [B, o]


static func _w(bo: Array, q: Array) -> Array:   # body pose -> T pose
	var B: Basis = bo[0]
	var o: Vector3 = bo[1]
	return [o + B * (q[0] as Vector3), B * (q[1] as Vector3), B * (q[2] as Vector3)]


## death: plate i falls from its posed place to its scattered rest on the ground (staggered, accelerating)
static func _fall(q: Array, p: Dictionary, i: int, fall: float) -> Array:
	if fall <= 0.0:
		return q
	var d := 0.3 * H.rnd(i + 200)
	var t := clampf((fall - d) / (1.0 - d), 0.0, 1.0)
	t = t * t
	var g := AL.fallen(q[0], float(p.l), float(p.th), LC, i, 7, 1.6)
	if p.id == "sh_l":   # the missile battery's breech cap hangs below its plate
		g[0] = (g[0] as Vector3) + Vector3(0, 0, 0.14)
	return AL.lerp_pose(q, g, t)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.6))
	var pulse := float(a.get("pulse", 0.4))
	var fall := float(a.get("fall", 0.0))
	var aseed := int(a.get("aseed", 0))
	var bo := _body(a)
	var B: Basis = bo[0]
	var lc: Vector3 = bo[1]
	if fall > 0.0:   # the lattice drops and comes to rest on the ground
		var tf := fall * fall
		lc = lc.lerp(Vector3(LC.x - 0.3, 0.2, LS * 0.62), tf)
	AL.hover_shadow(S, T, lc + Vector3(0.4, 0, 0), Vector2(6.9, 2.7) * (1.0 - 0.4 * fall), glow * (1.0 - fall))
	# ---- the crystal-lattice mind (MQ2)
	var lat := AL.lattice(S, T, LS * (1.0 + 0.08 * float(a.get("flare", 0.0))), pulse, glow,
		{"c": lc, "spin": float(a.get("spin", 0.0)), "crack": fall, "flick": int(a.get("flick", -1)), "up": B * Vector3(0, 0, 1), "floor": 0.22})
	# ---- the plates (MQ3), with their hardware (MQ5)
	var P := plates()
	var info: Array = []
	var lit_all := glow > 0.85
	for i in P.size():
		var p: Dictionary = P[i]
		var q := _fall(_w(bo, _pose(p, a, i)), p, i, fall)
		var col: Color = K.ALLOY if (p.id == "flank_up" or p.id == "prow_top" or (i % 5 == 3)) else K.ALLOY_K
		var r := AL.plate(S, T, q[0], q[1], q[2], float(p.w), float(p.l), float(p.th), String(p.k), int(p.r), bool(p.get("sigil", false)),
			bool(p.get("team", false)), {"seed": 11 + i * 3, "glow": glow, "lit": lit_all or bool(p.get("lit", false)), "emit": lat.c, "col": col})
		info.append(r)
		var id: String = p.id
		if id == "sh_l":
			var fr := [r.u, r.v, r.n]
			var fwd := AL.from_pf(fr, AL.to_pf(AL.pframe(p.n, p.v), Vector3(1, 0, 0.16)))
			var base: Vector3 = (r.c as Vector3) + (r.n as Vector3) * 0.02 + AL.from_pf(fr, Vector3(0, 0.05, 0))
			var fired: Array = []
			for k in int(float(a.get("msl", 0.0)) * 4.0 + 0.5):
				fired.append([3, 0, 2, 1][k])
			var mt := AL.missile_tubes(S, T, base, fwd, r.n, 1, 4, 1.5, 0.13, {"glow": glow, "fired": fired, "cheeks": false, "back": true})
			var ms := float(a.get("msl", 0.0))
			if ms > 0.0:
				for k in mini(3, fired.size()):
					var tip: Vector3 = mt.tips[fired[k]]
					var dd: Vector3 = ((mt.dir as Vector3) + Vector3(0, 0.05 * (k - 1), 0.35 + 0.1 * k)).normalized()
					AL.missile(S, T, tip + dd * (1.5 + 2.2 * ms * (1.0 + 0.4 * k)), dd, 0.9, 1.6 + 1.5 * ms)
		elif id == "sh_turret":
			var fr := [r.u, r.v, r.n]
			var fwd := AL.from_pf(fr, AL.to_pf(AL.pframe(p.n, p.v), Vector3(1, 0, 0)))
			var tu := AL.ion_turret(S, T, (r.c as Vector3) + (r.n as Vector3) * 0.14, fwd, r.n, 1.0, {"glow": glow, "elev": float(a.get("telev", 0.12))})
			if float(a.get("tflash", 0.0)) > 0.0:
				for mz: Vector3 in tu.muzzles:
					AL.muzzle_flash(S, T, mz, tu.dir, 0.45)
	# ---- the heavy ion cannon (MQ5, ORCH default): the lance, carried between the mandible plates
	var cq := _w(bo, [Vector3(1.0 - 0.7 * float(a.get("shield", 0.0)), 0, -0.6), Vector3(0, 0, 1), Vector3(1, 0, 0)])
	if fall > 0.0:
		var t := clampf(fall * 1.2, 0.0, 1.0)
		cq = AL.lerp_pose(cq, [Vector3(LC.x + 1.2, -0.9, 0.66), Vector3(0.0, -0.35, 1.0).normalized(), Vector3(0.96, 0.28, 0.0).normalized()], t * t)
	var cn := AL.ion_cannon(S, T, cq[0], cq[2], cq[1], 4.5, 0.21, {"glow": glow, "recoil": float(a.get("recoil", 0.0))})
	# ---- fields (MQ3): venom arcs from the lattice to the plate emitters and down the tail spine
	var nodes: Array = lat.nodes
	var sel := [0, 4, 7, 8, 9, 10, 11, 12]
	for k in sel.size():
		var ii: int = sel[k]
		if ii >= info.size():
			continue
		var nd: Vector3 = nodes[(k * 5 + aseed) % nodes.size()]
		AL.field_arc(S, nd, info[ii].emit, T, glow * (1.0 - fall), aseed * 31 + k, {"r": 0.03, "amp": 0.14})
	for k in range(13, info.size() - 1):
		AL.field_arc(S, info[k].emit, info[k + 1].emit, T, glow * (1.0 - fall), aseed * 37 + k, {"r": 0.025, "amp": 0.2, "n": 4})
	# ---- effects
	var cd: Vector3 = cn.dir
	var mz: Vector3 = cn.muzzle
	var chg := float(a.get("charge", 0.0))
	if chg > 0.0:
		AL.charge(S, T, mz + cd * 0.6, 0.55, chg, aseed)
	var bm := float(a.get("beam", 0.0))
	if bm > 0.0:
		AL.beam(S, T, mz + cd * 0.3, cd, float(a.get("bl", 9.0)) * bm, float(a.get("br", 0.15)), {"step": 1.5})
	var spk := float(a.get("spark", 0.0))
	if spk > 0.0:
		var pts: Array = []
		for r: Dictionary in info:
			pts.append(r.emit)
		AL.sparks(S, T, pts, int(a.get("sseed", 0)), spk)
	return {"T": T, "focus": mz - cd * 2.6}


## Close-up pieces for the concept sheet: one sigil flank plate alone (sigil, runes, bronze lip, emitter).
static func kit() -> Dictionary:
	return {"sigil_plate": func(S: Array) -> void:
		AL.plate(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.5, 3.3, 0.18, "scale", 2, true, false,
			{"seed": 11 + 4 * 3, "glow": 0.6, "col": K.ALLOY, "emit": Vector3(-1, 0, 1.0)})}


static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.6, "pulse": 0.4, "telev": 0.12},
		"glide": {"pitch": -0.1, "roll": 0.1, "trail": 1.0, "ph": 0.9, "spread": -0.3, "bob": -0.2, "glow": 0.6, "pulse": 0.3},
		"beam_fire": {"lock": 1.0, "spread": 0.55, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 9.0, "msl": 0.5, "pitch": 0.04, "recoil": 0.5, "aseed": 3},
		"overcharge": {"bob": 0.6, "lock": 1.0, "corona": 1.0, "spread": 0.3, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 0.7, "beam": 1.0, "bl": 11.0, "br": 0.26, "aseed": 5},
		"shield": {"shield": 1.0, "glow": 0.55, "pulse": 0.2, "pitch": 0.04, "aseed": 7},
	}


## ---- sprite sets (sheet tool contract); key frames = the concept poses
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
		idle.append(_p({"bob": 0.12 * sin(t), "breath": 1.0, "bt": t, "roll": 0.025 * sin(t + 1.0), "pitch": 0.015 * cos(t), "pulse": 0.4 + 0.25 * sin(t), "glow": 0.6 + 0.1 * sin(t), "spin": TAU / 6.0 * j / 6.0, "aseed": j}))
	var mv: Array = []   # fast glide: nose down, shards tucked, the tail spine streams and sways
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(_p({"pitch": -0.1, "roll": 0.08 * sin(t), "trail": 1.0, "ph": t, "breath": 0.5, "bt": t, "spread": -0.3, "bob": -0.2 + 0.05 * sin(2.0 * t), "aseed": j}))
	var bf_k := [   # beam_fire: wind-up (plates lock, lattice flares), fire, recoil, recover
		{"lock": 0.5, "spread": 0.3, "flare": 0.5, "pulse": 0.7, "glow": 0.8},
		{"lock": 1.0, "spread": 0.55, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 0.35},
		{"lock": 1.0, "spread": 0.55, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 0.6, "bl": 7.0, "recoil": 1.0, "msl": 0.34},
		{"lock": 1.0, "spread": 0.55, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 7.0, "recoil": 0.6, "msl": 0.67},
		{"lock": 0.9, "spread": 0.45, "flare": 0.8, "pulse": 0.8, "glow": 0.9, "beam": 0.4, "bl": 7.0, "recoil": 0.2, "msl": 1.0},
		{"lock": 0.4, "spread": 0.2, "flare": 0.3, "pulse": 0.5, "glow": 0.7}]
	var bf: Array = []
	for j in bf_k.size():
		var d: Dictionary = bf_k[j]
		d["aseed"] = 10 + j
		bf.append(_p(d))
	var oc_k := [   # overcharge_lance: plates lock, the flank shards swing into the corona, the charge gathers, huge beam
		{"bob": 0.15, "lock": 0.6, "corona": 0.25, "flare": 0.5, "pulse": 0.7, "glow": 0.8},
		{"bob": 0.36, "lock": 1.0, "corona": 0.6, "flare": 0.8, "pulse": 0.9, "glow": 0.95, "charge": 0.3},
		{"bob": 0.6, "lock": 1.0, "corona": 1.0, "spread": 0.3, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 0.65},
		{"bob": 0.6, "lock": 1.0, "corona": 1.0, "spread": 0.3, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 1.0},
		{"bob": 0.6, "lock": 1.0, "corona": 1.0, "spread": 0.3, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 8.0, "br": 0.26, "recoil": 1.0},
		{"bob": 0.6, "lock": 1.0, "corona": 1.0, "spread": 0.3, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "beam": 1.0, "bl": 8.0, "br": 0.26, "recoil": 0.6},
		{"bob": 0.42, "lock": 0.9, "corona": 0.7, "spread": 0.2, "flare": 0.7, "pulse": 0.8, "glow": 0.9, "beam": 0.45, "bl": 8.0, "br": 0.2},
		{"bob": 0.15, "lock": 0.4, "corona": 0.25, "flare": 0.3, "pulse": 0.5, "glow": 0.7}]
	var oc: Array = []
	for j in oc_k.size():
		var d: Dictionary = oc_k[j]
		d["aseed"] = 20 + j
		oc.append(_p(d))
	var guard: Dictionary = poses().shield
	var sh: Array = []   # shield_tilt: the flank shards close into the X shield wall; plays once and holds
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		sh.append(_mix(N, guard, t))
	var dis: Array = []   # disrupted: fields flicker, plates drift apart and sag, the lattice dims and stutters, sparks
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.14]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(_p({"sag": t, "glow": gl[j], "pulse": 0.0, "flick": j, "spark": sk[j], "sseed": j, "aseed": 30 + j}))
	var dth: Array = []   # death: the fields fail, plates fall and scatter, the lattice drops, cracks and goes dark
	var dg := [0.3, 0.15, 0.05, 0.0, 0.0, 0.0]
	for j in 6:
		var t := minf(1.0, j / 4.0)
		dth.append(_p({"sag": minf(1.0, j / 2.0), "fall": t, "glow": dg[j], "pulse": 0.0, "flick": j, "spark": 0.5 if j < 2 else 0.0, "sseed": 40 + j}))
	return {
		"idle": {"kind": "idle", "fps": 6, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"beam_fire": {"kind": "attack", "fps": 10, "loop": false, "frames": bf},
		"overcharge_lance": {"kind": "signature", "fps": 8, "loop": false, "frames": oc},
		"shield_tilt": {"kind": "defense", "fps": 6, "loop": false, "frames": sh},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
