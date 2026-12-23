extends RefCounted
## G18 Vhessar v2, THRONE SLED, machine redesign 3 (builder b2, M7). Owner interview 2026-12-10 21:02-22:14 (SPEC_v2
## "Machine redesign 3 interview"): MQ1 a hovering AI construct (no ground contact, ground shadow only); MQ2 a
## crystal-lattice mind; MQ3 separated scale-plate shards held by fields, spreading open to act and closing to defend;
## MQ4 role kept: command (Hierarch rider, aura; ORCH default); MQ5 mounted ion turrets for self-defence; MQ6 worn
## black-green alloy, bronze edges, venom-green light; MQ7/MQ8 the coiled-serpent sigil and invented runes on the plates.
## The silhouette: a floating dais of separated deck plates; the command lattice floats in an open well at the front of
## the deck, in front of the seated Hierarch (Q2/Q4/Q10 look of the current Hierarch: power armour, torn dark mantle,
## huge hood with a bronze circlet rim); a segmented vault of four broad, short lames arches over the throne (a hood
## seen from the side; broad lames, not radiating fronds). Sets (v1 ids kept): idle, move, sun_disc, ritual_stage,
## aura_ward, disrupted, death. Shared parts: tools/art/g18_vh2_ai_lib.gd; Hierarch armour: g18_vh2_armour_lib.gd (read-only use).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const AR = preload("res://tools/art/g18_vh2_armour_lib.gd")

const SPRITE_CANVAS := Vector2i(110, 96)
# sprite-tool contract (g18_vh2_sheet.gd): NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX
const NAME := "Throne Sled"
const SIZE_M := 7.1
const CELL := Vector2i(204, 128)
const PIV := Vector2(102, 92)
const DZ := 2.15                      # deck plane: hover height of the dais (body-frame origin)
const LCB := Vector3(1.75, 0.0, 1.2)  # lattice centre in the body frame: floats risen above the open well at the front of the deck
const LS := 0.92                      # lattice cage radius
# f5 (M7 fix): the lattice was 1.15 m fwd, 0.1 m up, r 0.7; from behind (facing 5) the seated Hierarch hid it (3-8 px at 1x).
# Raised 1.1 m over the deck rim, 0.6 m further forward and 31 % larger, so it shows above/beside the rider from the back.
const THX := -1.0                     # throne x in the body frame
const P0 := Vector3(-1.15, 0.0, 2.25)  # canopy vault pivot (body frame)
const CR := 2.0                       # canopy vault radius
const CTH := [26.0, 58.0, 89.0, 118.0]   # canopy lame angles (deg from the rear horizontal, over the top to the front)
const CWARD := [10.0, 44.0, 84.0, 136.0]  # aura ward: the vault closes down
# the seated Hierarch: the same predator params as tools/art/g18_vh2_hierarch.gd (current v2 look)
const SP := {"h": 3.65, "bulk": 1.15, "hood_w": 1.55, "hood_h": 0.95, "rim": K.BRONZE_L, "tail": 0.6, "hunch": 0.0, "head_k": 1.25, "bands": 6.0}


## The plate set in the body frame (origin = deck centre, x forward, y left, z up).
## g: motion group; sd: side (+1 left); ci: canopy lame index.
static func plates() -> Array:
	var P: Array = []
	P.append({"id": "throne_deck", "c": Vector3(-1.0, 0, 0.0), "n": Vector3(0, 0, 1), "v": Vector3(-1, 0, 0), "w": 1.9, "l": 2.4, "th": 0.18,
		"k": "kite", "r": 2, "g": "deck"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "deck_side", "c": Vector3(0.85, sd * 1.42, -0.06), "n": Vector3(0.05, sd * 0.42, 1), "v": Vector3(1, sd * 0.28, -0.04), "w": 1.25, "l": 2.8,
			"th": 0.17, "k": "blade", "r": 2, "team": true, "g": "deck", "sd": sd, "mirror": sd < 0.0})
	P.append({"id": "prow", "c": Vector3(2.65, 0, -0.14), "n": Vector3(0.22, 0, 1), "v": Vector3(1, 0, -0.1), "w": 1.3, "l": 1.9, "th": 0.16,
		"k": "blade", "r": 3, "team": true, "lit": true, "g": "prow"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "rear_q", "c": Vector3(-1.75, sd * 1.38, -0.14), "n": Vector3(-0.15, sd * 0.45, 1), "v": Vector3(-1, sd * 0.75, -0.05), "w": 1.05, "l": 2.15,
			"th": 0.15, "k": "scale", "r": 1, "g": "deck", "sd": sd, "mirror": sd < 0.0})
	P.append({"id": "keel", "c": Vector3(0.75, 0, -0.86), "n": Vector3(0.1, 0, -1), "v": Vector3(1, 0, 0.06), "w": 1.2, "l": 2.6, "th": 0.15,
		"k": "kite", "r": 0, "g": "keel"})
	P.append({"id": "keel_r", "c": Vector3(-1.35, 0, -0.58), "n": Vector3(-0.12, 0, -1), "v": Vector3(-1, 0, 0.22), "w": 0.95, "l": 1.9, "th": 0.13,
		"k": "blade", "r": 0, "g": "keel"})
	# the throne: a seat slab, a backrest shard (sigil to the rear), two blade armrests
	P.append({"id": "seat", "c": Vector3(THX, 0, 0.66), "n": Vector3(0, 0, 1), "v": Vector3(1, 0, 0), "w": 1.15, "l": 1.05, "th": 0.2,
		"k": "slab", "r": 0, "g": "throne"})
	P.append({"id": "backrest", "c": Vector3(THX - 0.62, 0, 1.4), "n": Vector3(-1, 0, 0.18), "v": Vector3(0.1, 0, 1), "w": 1.3, "l": 1.95, "th": 0.15,
		"k": "scale", "r": 1, "sigil": true, "g": "throne"})
	for sd: float in [1.0, -1.0]:
		P.append({"id": "arm", "c": Vector3(THX + 0.2, sd * 0.74, 0.62), "n": Vector3(0, sd * 0.45, 1), "v": Vector3(1, 0, 0.06), "w": 0.4, "l": 1.25, "th": 0.1,
			"k": "blade", "r": 0, "g": "throne", "sd": sd, "mirror": sd < 0.0})
	# the canopy vault: four broad, short lames across the throne (wider than long: a segmented hood, not fronds)
	var cl := [2.0, 2.7, 3.1, 2.5]
	var ck := ["slab", "slab", "kite", "slab"]
	for ci in 4:
		P.append({"id": "lame", "c": Vector3.ZERO, "n": Vector3(0, 0, 1), "v": Vector3(0, 1, 0), "w": 1.25 if ci != 2 else 1.35, "l": cl[ci], "th": 0.16,
			"k": ck[ci], "r": 2 if ci != 2 else 1, "team": ci == 0 or ci == 3, "sigil": ci == 2, "lit": ci == 3, "g": "canopy", "ci": ci})
	return P


## Canopy lame pose on the vault: angle th (deg), radius r.
static func _lame(th: float, r: float) -> Array:
	var t := deg_to_rad(th)
	var rd := Vector3(-cos(t), 0, sin(t))
	return [P0 + rd * r, rd, Vector3(0, 1, 0)]


## Pose of one plate in the body frame for the state a: [c, n, v].
static func _pose(p: Dictionary, a: Dictionary, i: int) -> Array:
	var c: Vector3 = p.c
	var n: Vector3 = (p.n as Vector3).normalized()
	var v: Vector3 = (p.v as Vector3).normalized()
	var g: String = p.g
	var sd := float(p.get("sd", 0.0))
	var X := Vector3(1, 0, 0)
	var lk := float(a.get("lock", 0.0))
	var wd := float(a.get("ward", 0.0))
	var ar := float(a.get("arena", 0.0))
	var tr := float(a.get("trail", 0.0))
	if g == "canopy":   # the vault: lock fans it open and up (wind-up), ward closes it down, move tucks it back
		var ci := int(p.ci)
		var th: float = CTH[ci]
		var wth: float = CWARD[ci]
		th = lerpf(th, wth, wd) + (6.0 * ci - 4.0) * lk - 5.0 * tr * (ci - 1.0)
		var r := CR * (1.0 - 0.12 * wd) + 0.18 * lk + 0.25 * ar + (0.0 if K.HD else 0.2)   # s8: 1x lifts the vault 0.2 m off the hood
		var q := _lame(th, r)
		c = q[0]
		n = q[1]
		v = q[2]
		c.z += 0.35 * ar
	# spread (MQ3: plates open to act)
	var sp := float(a.get("spread", 0.0))
	if sp != 0.0 and (g == "deck" or g == "prow"):
		var rd := Vector3(0.6 * c.x, c.y, 0.0).normalized()
		c += rd * sp * 0.45
	# lock (wind-up / fire): prow lifts forward, side decks brace outward, keel drops a little
	if lk > 0.0:
		if g == "prow":
			c += Vector3(0.3, 0, 0.14) * lk
			n = n.rotated(Vector3(0, 1, 0), -0.12 * lk)
		elif p.id == "deck_side":
			c += Vector3(0.2, sd * 0.22, 0.05) * lk
			n = n.rotated(X, -sd * 0.18 * lk)
			v = v.rotated(X, -sd * 0.18 * lk)
		elif g == "keel":
			c += Vector3(0, 0, -0.1) * lk
	# aura ward (defense): the deck rims tilt up into a bowl round the throne
	if wd > 0.0 and (p.id == "deck_side" or p.id == "rear_q"):
		n = n.rotated(X, sd * 0.55 * wd)
		v = v.rotated(X, sd * 0.55 * wd)
		c += Vector3(0, -sd * 0.12, 0.28) * wd
	# ritual stage (signature): the deck plates float out into a ring arena round the throne, flat
	if ar > 0.0 and (p.id == "deck_side" or p.id == "rear_q" or g == "prow"):
		var rd := Vector3(c.x, c.y, 0.0).normalized()
		c += rd * 1.55 * ar
		c.z = lerpf(c.z, -0.2, ar)
		n = n.lerp(Vector3(0, 0, 1), ar).normalized()
		v = (v - n * v.dot(n)).normalized()
	# move: the rear plates stream behind
	if tr > 0.0 and (p.id == "rear_q" or p.id == "keel_r"):
		var ph := float(a.get("ph", 0.0))
		c += Vector3(-0.3, 0.06 * sin(ph + sd), 0.1 + 0.05 * sin(ph * 2.0 + i)) * tr
	# idle sway: the shards breathe on their fields
	var br := float(a.get("breath", 0.0))
	if br != 0.0 and g != "throne":   # idle (s8): each shard drifts on its own phase (bob + a slow sideways drift)
		var bph := float(a.get("bph", 0.0))
		c += Vector3(0.03 * cos(bph + i * 2.3), 0.025 * sin(bph * 1.0 + i * 1.1), 0.06 * sin(bph + i * 1.7)) * br
	# disrupted: plates drift apart and sag, tilting off true
	var sg := float(a.get("sag", 0.0))
	if sg > 0.0:
		var rd := Vector3(0.4 * c.x, c.y, 0.3).normalized()
		var kk := 0.3 if g == "throne" else 1.0
		c += (rd * 0.24 + Vector3(0, 0, -(0.08 + 0.2 * H.rnd(i + 70)))) * sg * kk
		var ax := Vector3(H.rnd(i + 80) - 0.5, H.rnd(i + 90) - 0.5, H.rnd(i + 100) - 0.5).normalized()
		var an := (0.08 + 0.17 * H.rnd(i + 110)) * sg * kk
		n = n.rotated(ax, an)
		v = v.rotated(ax, an)
	return [c, n, v]


static func _body(a: Dictionary) -> Array:   # [Basis, origin] of the body frame in T
	var B := Basis(Vector3(1, 0, 0), float(a.get("roll", 0.0))) * Basis(Vector3(0, 1, 0), -float(a.get("pitch", 0.0)))
	var o := Vector3(0.0, 0.0, DZ + float(a.get("bob", 0.0)) - 0.3 * float(a.get("sag", 0.0)) - 0.15 * float(a.get("arena", 0.0)))
	return [B, o]


static func _w(bo: Array, q: Array) -> Array:   # body pose -> T pose
	var B: Basis = bo[0]
	var o: Vector3 = bo[1]
	return [o + B * (q[0] as Vector3), B * (q[1] as Vector3), B * (q[2] as Vector3)]


static func _bp(bo: Array, p: Vector3) -> Vector3:   # body point -> T point
	var B: Basis = bo[0]
	return (bo[1] as Vector3) + B * p


## death: plate i falls from its posed place to its scattered rest on the ground (staggered, accelerating)
static func _fall(q: Array, p: Dictionary, i: int, fall: float) -> Array:
	if fall <= 0.0:
		return q
	var d := 0.3 * H.rnd(i + 200)
	var t := clampf((fall - d) / (1.0 - d), 0.0, 1.0)
	t = t * t
	var g := AL.fallen(q[0], float(p.l), float(p.th), Vector3(-0.3, 0, 0), i, 9, 1.4)
	if p.id == "seat":   # the seat comes down under the Hierarch, in place
		g = [Vector3(THX + 0.2, 0.0, 0.12), Vector3(0.1, 0.05, 1).normalized(), Vector3(1, 0, 0)]
	return AL.lerp_pose(q, g, t)


## A glass ring / arc of venom light (effect): centre c, plane axes e1 e2, radius R, from angle a0 to a1.
static func _ring(pt: Dictionary, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R: float, a0: float, a1: float, w: float, col: Color, nseg := 24) -> void:
	var pts: Array = []
	var rr: Array = []
	for j in nseg + 1:
		var an := lerpf(a0, a1, j / float(nseg))
		pts.append(c + (e1 * cos(an) + e2 * sin(an)) * R)
		rr.append(Vector2(w, w))
	K.tube(pt, T, pts, rr, e1.cross(e2).normalized(), func(_t, _a): return K.rp(col), 5, 1, {"glass": true})


static func _wd(T: Dictionary, d: Vector3) -> Vector3:   # T-local direction -> world (unnormalised)
	return M.wm(T, d) - M.wm(T, Vector3.ZERO)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.6))
	var pulse := float(a.get("pulse", 0.4))
	var fall := float(a.get("fall", 0.0))
	var aseed := int(a.get("aseed", 0))
	var ar := float(a.get("arena", 0.0))
	var bo := _body(a)
	var B: Basis = bo[0]
	var Z := Vector3(0, 0, 1)
	var lc := _bp(bo, LCB + Vector3(0, 0, 1.0 * ar))
	if fall > 0.0:   # the lattice drops and comes to rest on the ground
		var tf := fall * fall
		lc = lc.lerp(Vector3(LCB.x + 0.3, 0.25, LS * 0.62), tf)
	# f5 (M7 fix): a live frame always keeps at least a dim field ring (disrupted k0/k2/k4 had none: no hover reference)
	AL.hover_shadow(S, T, Vector3(-0.1, 0, 0), Vector2(5.6, 3.9) * (1.0 - 0.3 * fall), glow * (1.0 - fall) if fall > 0.0 else maxf(glow, 0.2))
	# ---- the command lattice (MQ2): floats in the open well at the front of the deck
	var n0 := S.size()
	var lat := AL.lattice(S, T, LS * (1.0 + 0.1 * float(a.get("flare", 0.0)) + 0.15 * ar), pulse, glow,
		{"c": lc, "spin": float(a.get("spin", 0.0)), "crack": fall, "flick": int(a.get("flick", -1)), "up": B * Z, "floor": 0.22})
	if OS.get_environment("F5_LATDIAG") == "1":   # f5 (M7 fix) diagnostic only: paint the lattice flat magenta to count its visible px
		for j in range(n0, S.size()):
			for f: Dictionary in S[j].f:
				f["rp"] = K.rp(Color(1, 0, 1))
				f["glass"] = false
	# ---- the plates (MQ3), with the ion turrets (MQ5)
	var P := plates()
	var info: Array = []
	var qs: Array = []
	var lit_all := glow > 0.85
	for i in P.size():
		var p: Dictionary = P[i]
		var q := _fall(_w(bo, _pose(p, a, i)), p, i, fall)
		qs.append(q)
		var col: Color = K.ALLOY if (p.id == "prow" or p.id == "backrest" or (p.g == "canopy" and int(p.ci) == 2) or (i % 5 == 3)) else K.ALLOY_K
		var em: Vector3 = lat.c
		if p.g == "canopy" or p.g == "throne":
			em = _bp(bo, Vector3(THX - 0.3, 0, 1.2))
		var r := AL.plate(S, T, q[0], q[1], q[2], float(p.w), float(p.l), float(p.th), String(p.k), int(p.r), bool(p.get("sigil", false)),
			bool(p.get("team", false)), {"seed": 31 + i * 3, "glow": glow, "lit": lit_all or bool(p.get("lit", false)), "emit": em, "col": col,
			"mirror": bool(p.get("mirror", false))})
		info.append(r)
		if p.g == "canopy" and int(p.ci) == 3:   # the vault's front lip: two hooked fang shards hang forward (a hood's fangs)
			var td: Vector3 = (r.v as Vector3).cross(r.n as Vector3).normalized()
			for fs: float in [1.0, -1.0]:
				var fc: Vector3 = (r.c as Vector3) + (r.v as Vector3) * fs * 0.85 + td * 1.15
				AL.plate(S, T, fc, r.n, (td - (r.v as Vector3) * fs * 0.18).normalized(), 0.5, 1.25, 0.11, "fang", 0, false, false,
					{"seed": 90 + int(fs), "glow": glow, "col": K.ALLOY_K, "emit": r.c, "mirror": fs < 0.0, "rim": 0.06})
		# self-defence ion turrets (MQ5): front-left on the side deck, rear-right on the quarter plate (asymmetric)
		var tsd := float(p.get("sd", 0.0))
		if (p.id == "deck_side" and tsd > 0.0) or (p.id == "rear_q" and tsd < 0.0):
			var fwd: Vector3 = B * (Vector3(1, 0, 0) if tsd > 0.0 else Vector3(0.6, -1, 0).normalized())
			if fall > 0.0:
				fwd = fwd.lerp(r.v, clampf(fall * 2.0, 0.0, 1.0)).normalized()
			var up: Vector3 = r.n
			fwd = (fwd - up * fwd.dot(up)).normalized()
			var tu := AL.ion_turret(S, T, (r.c as Vector3) + up * 0.12, fwd, up, 0.85, {"glow": glow, "elev": float(a.get("telev", 0.1))})
			if float(a.get("tflash", 0.0)) > 0.0:
				for mz: Vector3 in tu.muzzles:
					AL.muzzle_flash(S, T, mz, tu.dir, 0.4)
					AL.beam(S, T, mz + (tu.dir as Vector3) * 0.2, tu.dir, 2.2 * float(a.tflash), 0.05, {})
	# ---- the seated Hierarch (current v2 look: K.predator + armour_lib power armour + a torn dark mantle)
	_hierarch(S, T, a, bo, qs, fall)
	# ---- fields (MQ3): venom arcs from the lattice to the deck emitters, and up the throne into the vault
	var gl := glow * (1.0 - fall)
	var nodes: Array = lat.nodes
	for k in 7:
		var ii: int = [0, 1, 2, 3, 4, 5, 6][k]
		var nd: Vector3 = nodes[(k * 5 + aseed) % nodes.size()]
		AL.field_arc(S, nd, info[ii].emit, T, gl, aseed * 31 + k, {"r": 0.03, "amp": 0.14})
	var chain := [9, 12, 13, 14, 15]   # backrest -> lame 0..3
	for k in chain.size() - 1:
		AL.field_arc(S, info[chain[k]].emit, info[chain[k + 1]].emit, T, gl, aseed * 37 + k, {"r": 0.025, "amp": 0.18, "n": 5})
	AL.field_arc(S, info[0].emit, info[8].emit, T, gl, aseed * 41, {"r": 0.025, "amp": 0.15, "n": 4})
	# ---- effects
	var fx := M.part(S, 1, 0.04)
	var au := float(a.get("aura", 0.0))   # the command aura: a broad rune ring on the ground (Hierarch's aura)
	if K.FX and au > 0.0 and gl > 0.12:
		AR.ground_ring(S, T, Vector3(-0.1, 0, 0.03), 3.5 + 1.0 * ar, 0.07, AL.gc(gl * au, K.ACID, K.ACID_D), 0.25, 12, 7400 + aseed, 0.2 * aseed)
	if K.FX and ar > 0.0 and gl > 0.12:   # ritual stage: inner arena ring + a light column from the risen lattice
		AR.ground_ring(S, T, Vector3(-0.1, 0, 0.03), 3.0 * ar, 0.1, K.ACID, 0.1, 8, 7450, 0.4)
		_ring(fx, T, lc + Vector3(0, 0, 0.9), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.9 * ar, 0.0, TAU, 0.04, K.CRYSTAL)
		_ring(fx, T, lc + Vector3(0, 0, 1.4), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.55 * ar, 0.0, TAU, 0.035, K.ACID)
	var wd := float(a.get("ward", 0.0))
	if K.FX and wd > 0.0 and gl > 0.12:   # aura ward: a dome cage of venom-light meridians round the dais
		var dc := _bp(bo, Vector3(-0.3, 0, -0.4))
		var R := 3.3 * (0.6 + 0.4 * wd)
		for j in 8:
			var an := TAU * (j + 0.5) / 8.0
			_ring(fx, T, dc, Vector3(cos(an), sin(an), 0), Z, R, 0.0, PI * 0.5, 0.035, K.ACID, 10)
		for k in 2:
			var el := 0.35 + 0.5 * k
			_ring(fx, T, dc + Z * (R * sin(el)), Vector3(1, 0, 0), Vector3(0, 1, 0), R * cos(el), 0.0, TAU, 0.03, K.CRYSTAL, 28)
	var ld: Vector3 = B * Vector3(1, 0, -0.04)
	var lm: Vector3 = lc + ld * (LS * 1.1)
	var chg := float(a.get("charge", 0.0))
	if chg > 0.0:
		AL.charge(S, T, lm + ld * 0.35, 0.5, chg, aseed)
	var bm := float(a.get("beam", 0.0))
	if bm > 0.0:
		AL.beam(S, T, lm + ld * 0.2, ld, float(a.get("bl", 9.0)) * bm, float(a.get("br", 0.14)), {"step": 1.5})
	var spk := float(a.get("spark", 0.0))
	if spk > 0.0:
		var pts: Array = []
		for r: Dictionary in info:
			pts.append(r.emit)
		AL.sparks(S, T, pts, int(a.get("sseed", 0)), spk)
	return {"T": T, "focus": lc}


## The seated Hierarch on the throne: kit predator crouched onto the seat (pose of the old v2 Throne Sled), armour from
## g18_vh2_armour_lib (same as the Hierarch unit), torn dark mantle down the back and over the lap.
static func _hierarch(S: Array, T: Dictionary, a: Dictionary, bo: Array, qs: Array, fall: float) -> void:
	var hp: Dictionary = a.get("hier", {})
	var ha := {"crouch": 1.0, "lean": -0.36 + 0.5 * fall, "flare": float(a.get("hflare", 0.65)), "glow": float(a.get("glow", 0.6)) * 0.6 + 0.4 * (1.0 - fall),
		"jaw": float(hp.get("jaw", 0.0)), "la": hp.get("la", [0.75, 0.32, 1.0]), "ra": hp.get("ra", [0.75, 0.32, 1.0]),
		"hp": float(hp.get("hp", -0.1)) + 0.5 * fall, "tail": 0.6, "bob": float(hp.get("bob", 0.0))}
	# s8 (M7 death): the dead Hierarch topples forward off the falling seat (kit predator fall), not just a lean
	var hf := clampf((fall - 0.2) / 0.8, 0.0, 1.0)
	if hf > 0.0:
		ha["fall"] = hf * hf * (3.0 - 2.0 * hf)
		ha["fall_dir"] = -1.0
		ha["lean"] = -0.36 + 0.2 * hf
		ha["hp"] = 0.35 * hf
	var B: Basis = bo[0]
	var seat_q: Array = qs[8]
	var at: Vector3 = (seat_q[0] as Vector3) + B * Vector3(0.12, 0, -0.72)
	if fall > 0.0:
		at.z = maxf(at.z, -0.3 * fall)
		at += B * Vector3(0.7 * hf, 0.15 * hf, 0.0)   # spills off the seat front
	var pitch := float(a.get("pitch", 0.0))
	var roll := float(a.get("roll", 0.0))
	var Tq := M.sub(T, at, 0.0, pitch, roll)
	var sp: Dictionary = SP
	if not K.HD:   # s8 (M7 sprites): brighter circlet at 1x. f5 (M7 fix): s8's 1.18x hood width / 0.9 flare floor dropped to
		# 1.0x / 0.65: the wide hood hid the lattice from behind; the hood back is darkened in _hood_1x (single-eye read)
		sp = SP.duplicate()
		sp["rim"] = Color8(236, 190, 104)
		if fall <= 0.0:
			ha["flare"] = maxf(float(ha.flare), 0.65)
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	if hf > 0.0:   # s8: the toppled body rests on the ground (a dry build measures its lowest solid point, then lifts it)
		var St: Array = []
		var pr0 := K.predator(St, Tq, sp, ha)
		AR.armour(St, pr0, sp, Tw, yaw, {"wt": 1.0, "seed": 5000, "glow": float(ha.glow)})
		var mz := 99.0
		for pp: Dictionary in St:
			if pp.has("f"):
				for f: Dictionary in pp.f:
					for w: Vector3 in f.w:
						mz = minf(mz, w.z)
		if mz < 0.04:
			Tq = M.sub(T, at + Vector3(0, 0, 0.04 - mz), 0.0, pitch, roll)
	var nh := S.size()
	var pr := K.predator(S, Tq, sp, ha)
	if not K.HD:
		_hood_1x(S, nh)
	AR.armour(S, pr, sp, Tw, yaw, {"wt": 1.0, "seed": 5000, "glow": float(ha.glow)})
	var Tb: Dictionary = pr.T
	var kq: float = pr.k
	var mp := M.part(S, 1, 0.0)
	var robe: Array = K.rp(K.ROBE)
	for i in 6:   # torn dark mantle: from the shoulders down the back over the seat
		var y := lerpf(-0.45, 0.45, i / 5.0) * kq
		var top := M.wm(Tb, Vector3(-0.12 * kq, y, 0.86 * kq))
		var bot := M.wm(T, (seat_q[0] as Vector3) + B * Vector3(-0.42 - 0.1 * absf(y), y * 1.5, -0.1 - 0.1 * float(i % 2)))
		if fall > 0.0:   # s8: on the ground in death the mantle hem lies on the ground, never through it
			bot.z = maxf(bot.z, 0.05)
			top.z = maxf(top.z, 0.08)
		H.shard_n(mp, Tw, top.lerp(bot, 0.5), _wd(T, B * Vector3(-1, y * 0.6, 0.15)).normalized().lerp(Vector3(0, 0, 1), clampf(fall * 1.5, 0.0, 1.0)), bot - top, H.blade(0.32 * kq, top.distance_to(bot) if fall <= 0.0 else minf(top.distance_to(bot), 1.6), 0.9, 2400 + i), 0.03,
			robe if i % 3 else K.rp(K.CLOTH), {"team": i % 3 == 0})
	for row in (2 if fall < 0.5 else 0):   # lap drape (s8: gone once the Hierarch has toppled off the seat): two layers of torn mantle strips over the knees, hanging off the seat front
		for i in 5:
			var y := lerpf(-0.42, 0.42, i / 4.0) * kq
			var top := M.wm(Tb, Vector3((0.15 + 0.12 * row) * kq, y * (1.0 - 0.2 * row), (0.1 + 0.08 * row) * kq))
			var bot := M.wm(T, (seat_q[0] as Vector3) + B * Vector3(0.95 + 0.1 * float((i + row) % 2), y * 1.2, -0.55 + 0.1 * row))
			if fall > 0.0:
				bot.z = maxf(bot.z, 0.05)
				top.z = maxf(top.z, 0.08)
			var mid := top.lerp(bot, 0.5) + _wd(T, B * Vector3(0.1, 0, 0.12))
			H.shard_n(mp, Tw, mid, _wd(T, B * Vector3(1, y * 0.4, 0.5)).normalized(), bot - top, H.blade(0.4 * kq, top.distance_to(bot) * 1.1 if fall <= 0.0 else minf(top.distance_to(bot), 1.2), 0.9, 2450 + i + 10 * row), 0.03,
				robe if (i + row) % 4 else K.rp(K.ROBE_L))


## f5 (M7 fix), 1x only: the kit hood's bright green back with its two false eye-marks merged at 1x into one dark oval on a
## green blob (a one-eyed head at facings 4/6). In the hood part just built (found by its pale front ramp): darken the back
## to a dark cowl and drop the eye-mark decals, so the green snake head reads inside a dark hood. The kit is not changed.
static func _hood_1x(S: Array, n0: int) -> void:
	var front: Array = K.rp(K.BELLY.darkened(0.12))
	var back: Array = K.rp(K.GREEN)
	var cowl: Array = K.rp(K.GREEN.darkened(0.55).lerp(K.ROBE, 0.35))
	for j in range(n0, S.size()):
		var pt: Dictionary = S[j]
		var hood := false
		for f: Dictionary in pt.f:
			if f.rp == front:
				hood = true
				break
		if not hood:
			continue
		for f: Dictionary in pt.f:
			if f.rp == back:
				f["rp"] = cowl
		pt["dec"] = (pt.dec as Array).filter(func(d): return String(d.k) != "poly")


## Close-up piece for the concept sheet: the top canopy lame alone (sigil, runes, bronze lip, emitter).
static func kit() -> Dictionary:
	return {"sigil_plate": func(S: Array) -> void:
		AL.plate(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.6, 3.1, 0.18, "kite", 1, true, false,
			{"seed": 31 + 14 * 3, "glow": 0.6, "col": K.ALLOY, "emit": Vector3(-1, 0, 1.0)})}


static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.6, "pulse": 0.4, "aura": 0.5, "telev": 0.1, "hier": {}},
		"glide": {"pitch": -0.07, "roll": 0.06, "trail": 1.0, "ph": 0.9, "spread": -0.25, "bob": -0.1, "glow": 0.6, "pulse": 0.3, "aura": 0.3,
			"hier": {"hp": 0.05}},
		"sun_disc": {"lock": 1.0, "spread": 0.35, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "charge": 0.45, "beam": 1.0, "bl": 9.0, "tflash": 1.0, "telev": 0.2,
			"aura": 0.6, "aseed": 3, "hflare": 1.0, "hier": {"ra": [1.9, 0.25, 0.15], "la": [0.75, 0.32, 1.0], "jaw": 0.6, "hp": -0.15}},
		"ritual_stage": {"arena": 1.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "spin": 0.5, "aura": 1.0, "aseed": 5, "hflare": 1.0,
			"hier": {"la": [2.7, 0.5, 0.3], "ra": [2.7, 0.5, 0.3], "jaw": 0.7, "hp": -0.3}},
		"aura_ward": {"ward": 1.0, "glow": 0.8, "pulse": 0.6, "aura": 0.8, "aseed": 7, "hflare": 0.9,
			"hier": {"la": [0.9, 1.25, 0.3], "ra": [0.9, 1.25, 0.3], "jaw": 0.4}},
	}


## ---- sprite sets (sheet tool contract); key frames = the concept poses
static func _mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := p.duplicate(true)
	for k in q:
		var b = q[k]
		var x = p.get(k, null)
		if b is Dictionary:
			o[k] = _mix(x if x is Dictionary else {}, b, t)
		elif b is Array:
			var xa: Array = x if (x is Array and (x as Array).size() == (b as Array).size()) else [0.75, 0.32, 1.0]
			var r: Array = []
			for j in (b as Array).size():
				r.append(lerpf(float(xa[j]), float(b[j]), t))
			o[k] = r
		elif b is float or b is int:
			o[k] = lerpf(float(x if x != null else 0.0), float(b), t)
		else:
			o[k] = b
	return o


static func _p(over: Dictionary) -> Dictionary:
	return _mix(poses().neutral, over, 1.0)


static func sets() -> Dictionary:
	var N: Dictionary = poses().neutral
	var idle: Array = []   # hover bob, plates breathe, the lattice pulses and turns, the Hierarch's head turns
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(_p({"bob": 0.08 * sin(t), "breath": 1.0, "bph": t, "pulse": 0.4 + 0.25 * sin(t), "glow": 0.6 + 0.1 * sin(t), "spin": 0.2 * j, "aseed": j,
			"hflare": 0.65 + 0.08 * sin(t), "hier": {"hp": -0.1 + 0.08 * cos(t), "bob": 0.03 * sin(t)}}))
	var mv: Array = []   # glide: nose down, vault tucked, rear plates stream
	var G: Dictionary = poses().glide
	for j in 8:
		var t := TAU * j / 8.0
		var d := G.duplicate(true)
		d["ph"] = t
		d["roll"] = 0.06 * sin(t)
		d["bob"] = -0.1 + 0.04 * sin(2.0 * t)
		d["aseed"] = j
		d["pitch"] = -0.17   # f5 (M7 fix): move read as idle at 1x: a deeper nose-down tuck (glide pose -0.07) and
		d["trail"] = 1.8     # rear plates streaming further back, vault lames tucked harder (concept pose itself unchanged)
		mv.append(_p(d))
	var sd: Array = []   # sun_disc: wind-up (vault fans open, plates lock, lattice flares, Hierarch points), charge, ion lance + turrets, recover
	var L1 := {"lock": 1.0, "spread": 0.35, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "hflare": 1.0, "telev": 0.2, "hier": {"ra": [1.9, 0.25, 0.15], "jaw": 0.4, "hp": -0.15}}
	var sd_k := [
		{"lock": 0.5, "spread": 0.2, "flare": 0.5, "pulse": 0.7, "glow": 0.8, "hflare": 0.85, "hier": {"ra": [1.3, 0.28, 0.5]}},
		_mix(L1, {"charge": 0.6}, 1.0),
		_mix(L1, {"charge": 0.2, "beam": 0.7, "bl": 5.5, "tflash": 1.0, "hier": {"jaw": 0.6}}, 1.0),
		_mix(L1, {"beam": 1.0, "bl": 5.3, "tflash": 0.6, "hier": {"jaw": 0.6}}, 1.0),   # f5: 6.0 -> 5.3 (lattice 0.6 m fwd; f3/f7 clipped)
		{"lock": 0.8, "spread": 0.3, "flare": 0.6, "pulse": 0.8, "glow": 0.9, "beam": 0.4, "bl": 6.0, "hier": {"ra": [1.9, 0.25, 0.15]}},
		{"lock": 0.3, "spread": 0.1, "flare": 0.2, "pulse": 0.5, "glow": 0.7, "hier": {"ra": [1.0, 0.3, 0.8]}}]
	for j in sd_k.size():
		var d := _p(sd_k[j])
		d["aseed"] = 10 + j
		sd.append(d)
	var RS: Dictionary = poses().ritual_stage
	var rs: Array = []   # ritual_stage: the deck plates float out into a ring arena, the lattice rises, arms raised, holds, returns
	for t: float in [0.15, 0.35, 0.6, 0.85, 1.0, 1.0, 0.7, 0.35]:
		var d := _mix(N, RS, t)
		d["aseed"] = 20 + rs.size()
		d["spin"] = 0.15 * rs.size()
		rs.append(d)
	var AW: Dictionary = poses().aura_ward
	var aw: Array = []   # aura_ward: the vault closes down, the deck rims tilt up, the dome cage rises; plays once and holds
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		aw.append(_mix(N, AW, t))
	var dis: Array = []   # disrupted: fields flicker, plates drift apart and sag, the lattice dims and stutters, sparks
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.14]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(_p({"sag": t, "glow": gl[j], "pulse": 0.0, "aura": 0.0, "flick": j, "spark": sk[j], "sseed": j, "aseed": 30 + j,
			"hier": {"hp": 0.15 * t, "la": [0.5, 0.4, 0.9], "ra": [0.5, 0.4, 0.9]}}))
	var dth: Array = []   # death: the fields fail, plates fall and scatter, the lattice cracks and goes dark, the Hierarch slumps
	var dg := [0.3, 0.15, 0.05, 0.0, 0.0, 0.0]
	for j in 6:
		var t := minf(1.0, j / 4.0)
		dth.append(_p({"sag": minf(1.0, j / 2.0), "fall": t, "glow": dg[j], "pulse": 0.0, "aura": 0.0, "flick": j, "spark": 0.5 if j < 2 else 0.0,
			"sseed": 40 + j, "hflare": 0.3, "hier": {"la": [0.2, 0.5, 0.3], "ra": [0.2, 0.5, 0.3]}}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"sun_disc": {"kind": "attack", "fps": 10, "loop": false, "frames": sd},
		"ritual_stage": {"kind": "signature", "fps": 8, "loop": false, "frames": rs},
		"aura_ward": {"kind": "defense", "fps": 6, "loop": false, "frames": aw},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
