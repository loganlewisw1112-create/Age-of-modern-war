extends RefCounted
## G18 Vhessar v2, SENTINEL OBELISK, machine redesign 3 (builder b2, M7). Owner interview 2026-12-10 21:02-22:14
## (SPEC_v2 "Machine redesign 3 interview"): MQ1 a hovering AI construct (no ground contact, ground shadow only); MQ2 a
## crystal-lattice mind at the centre; MQ3 separated scale-plate shards held by fields; MQ4 role kept: anti-air that
## roots in place (ORCH default: plates lock into a tall tower to root); MQ5 mounted military hardware (ORCH default:
## anti-air missile pods plus ion flak); MQ6 worn black-green alloy, bronze edges, venom-green light; MQ7/MQ8 the
## coiled-serpent sigil and invented runes on the plates. The silhouette: an obelisk of separated plates round a
## vertical lattice: four tall pylon shards on the diagonals carry the AA hardware (two missile pods, two ion flak pods,
## asymmetric), a three-shard capstone over the lattice, a three-shard collar under it. It hovers loose and low; to plant,
## the pylons lock upright into a tall tower and the collar fires field-spikes into the ground (crystal stakes on light
## tethers, never legs). Sets (v1 ids kept): idle, move, plant, aa_fire, uproot, bulwark_field, disrupted, death.
## Shared parts: tools/art/g18_vh2_ai_lib.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")

const SPRITE_CANVAS := Vector2i(100, 100)
# sprite-tool contract (g18_vh2_sheet.gd): NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX
const NAME := "Sentinel Obelisk"
const SIZE_M := 5.6
const CELL := Vector2i(124, 160)
const PIV := Vector2(62, 134)
const HZ := 2.62        # lattice centre height at rest: the hover height (body-frame origin)
const LS := 0.72        # lattice cage radius
const SPK_R := 2.5      # field-spike ring radius on the ground (plant)
const Z := Vector3(0, 0, 1)
const PYR := -22.5     # s8: pylon set rotation (deg) so the lattice sits in a gap from every facing


## The plate set: pylons (4, diagonals), cap (3), collar (3). az = azimuth of the plate round the vertical axis (deg).
## wpn: mounted hardware on a pylon.
static func plates() -> Array:
	var P: Array = []
	var pw := {45.0: "msl6", 315.0: "flak", 135.0: "flak", 225.0: "msl4"}
	for az: float in [45.0, 315.0, 135.0, 225.0]:   # s8 (M7 sprites): set turned -22.5 deg (row 1/5 yaw carries the 0.36 rad head twist) and pylons 1.2 -> 1.0 m wide so
		# the lattice shows through a gap from every one of the 8 facings (b2: hidden behind a diagonal pylon in half of them)
		P.append({"id": "pylon", "az": az + PYR, "ws": 1.0 if int(az) % 180 == 45 else -1.0, "w": 1.0, "l": 3.2, "th": 0.19, "k": "slab", "r": 2, "g": "pylon", "wpn": pw[az],
			"team": az == 45.0 or az == 225.0, "sigil": az == 315.0 or az == 135.0, "lit": false})
	for az: float in [0.0, 120.0, 240.0]:
		P.append({"id": "cap", "az": az, "w": 1.0, "l": 1.75, "th": 0.15, "k": "blade", "r": 1, "g": "cap", "team": az == 0.0, "lit": true})
	for az: float in [60.0, 180.0, 300.0]:
		# s8 (M7 sprites): the rear collar shard carries team enamel too (after the pylon turn, team was too thin through the move
		# cycle in facings 4 and 6; it streams behind in the glide, seen from the rear and sides)
		P.append({"id": "collar", "az": az, "w": 1.05, "l": 1.9, "th": 0.15, "k": "scale", "r": 1, "g": "collar", "team": az == 180.0})
	return P


static func _dir(az: float) -> Vector3:
	var t := deg_to_rad(az)
	return Vector3(cos(t), sin(t), 0)


## Pose of one plate in the body frame for the state a: [c, n, v].
static func _pose(p: Dictionary, a: Dictionary, i: int) -> Array:
	var d := _dir(float(p.az))
	var g: String = p.g
	var pl := float(a.get("plant", 0.0))
	var lk := float(a.get("lock", 0.0))
	var bw := float(a.get("bulwark", 0.0))
	var tr := float(a.get("trail", 0.0))
	var c := Vector3.ZERO
	var v := Z
	if g == "pylon":
		c = (d * 1.22 + Z * 0.12).lerp(d * 1.0 + Z * 1.05, pl)
		v = (Z + d * 0.22).lerp(Z - d * 0.09, pl)
		c += d * (0.18 * lk + 0.4 * bw - 0.12 * tr)
		v += d * (0.1 * lk + 0.12 * bw - 0.16 * tr)
	elif g == "cap":
		c = (d * 0.34 + Z * 2.05).lerp(d * 0.27 + Z * 3.3, pl)
		v = (Z - d * 0.5).lerp(Z - d * 0.3, pl)
		c += d * 0.3 * lk + Z * 0.15 * lk
		v += d * 0.25 * lk
	else:   # collar: an inverted crown under the lattice; flattens into a ring when planted
		c = (d * 0.9 - Z * 0.95).lerp(d * 1.3 - Z * 0.55, pl)
		v = (d - Z * 0.5).lerp(d - Z * 0.08, pl)
		c += d * 0.3 * bw
		if tr > 0.0:
			var ph := float(a.get("ph", 0.0))
			c += Vector3(-0.35, 0.05 * sin(ph + i), 0.3 + 0.08 * sin(2.0 * ph + i)) * tr
	v = v.normalized()
	var n := (d - v * d.dot(v)).normalized()
	if g == "collar":   # face up and out (runes seen from above); the emitter underneath faces the lattice
		n = (Z - v * Z.dot(v)).normalized()
	# idle sway: the shards breathe on their fields
	var br := float(a.get("breath", 0.0))
	if br != 0.0:   # idle (s8): each shard drifts on its own phase (bob + slight radial drift)
		var bph := float(a.get("bph", 0.0))
		c += Vector3(0, 0, 0.06 * sin(bph + i * 1.9)) * br + d * (0.035 * cos(bph + i * 2.6) * br)
	# disrupted: plates drift apart and sag, tilting off true
	var sg := float(a.get("sag", 0.0))
	if sg > 0.0:
		var rd := Vector3(d.x, d.y, 0.2).normalized()
		c += (rd * 0.3 + Vector3(0, 0, -(0.06 + 0.14 * H.rnd(i + 70)))) * sg
		var ax := Vector3(H.rnd(i + 80) - 0.5, H.rnd(i + 90) - 0.5, H.rnd(i + 100) - 0.5).normalized()
		var an := (0.1 + 0.2 * H.rnd(i + 110)) * sg
		n = n.rotated(ax, an)
		v = v.rotated(ax, an)
	return [c, n, v]


static func _body(a: Dictionary) -> Array:   # [Basis, origin] of the body frame in T
	var B := Basis(Vector3(1, 0, 0), float(a.get("roll", 0.0))) * Basis(Vector3(0, 1, 0), -float(a.get("pitch", 0.0)))
	var o := Vector3(0.0, 0.0, HZ + 0.2 * float(a.get("plant", 0.0)) + float(a.get("bob", 0.0)) - 0.2 * float(a.get("sag", 0.0)))   # s8: EMP sag 0.4 -> 0.2 m (keeps a hover gap)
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
	var g := AL.fallen(q[0], float(p.l), float(p.th), Vector3.ZERO, i, 13, 1.5)
	if p.g == "pylon":   # the weapon hardware rides on the face: rest a little higher
		g[0] = (g[0] as Vector3) + Vector3(0, 0, 0.12)
	return AL.lerp_pose(q, g, t)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.6))
	var pulse := float(a.get("pulse", 0.4))
	var fall := float(a.get("fall", 0.0))
	var aseed := int(a.get("aseed", 0))
	var pl := float(a.get("plant", 0.0))
	var bo := _body(a)
	var B: Basis = bo[0]
	var lc: Vector3 = (bo[1] as Vector3) + B * Vector3(0, 0, 0.3 * pl)
	if fall > 0.0:   # the lattice drops and comes to rest on the ground
		lc = lc.lerp(Vector3(0.3, 0.2, LS * 0.62), fall * fall)
	var gl := glow * (1.0 - fall)
	AL.hover_shadow(S, T, Vector3.ZERO, Vector2(3.0, 3.0) * (1.0 - 0.3 * fall), gl)
	# ---- the crystal-lattice mind (MQ2): upright in the obelisk's core
	var lat := AL.lattice(S, T, LS * (1.0 + 0.1 * float(a.get("flare", 0.0))), pulse, glow,
		{"c": lc, "spin": float(a.get("spin", 0.0)), "crack": fall, "flick": int(a.get("flick", -1)), "up": B * Z, "floor": 0.22})
	# ---- the plates (MQ3) with the anti-air hardware (MQ5)
	var P := plates()
	var info: Array = []
	var lit_all := glow > 0.85
	var aim := float(a.get("aim", 0.0))   # 0 = hardware along the pylon (forward-up), 1 = straight up (aa_fire)
	var fire := float(a.get("fire", 0.0))
	for i in P.size():
		var p: Dictionary = P[i]
		var q := _fall(_w(bo, _pose(p, a, i)), p, i, fall)
		var col: Color = K.ALLOY if (p.g == "cap" or i % 3 == 1) else K.ALLOY_K
		var r := AL.plate(S, T, q[0], q[1], q[2], float(p.w), float(p.l), float(p.th), String(p.k), int(p.r), bool(p.get("sigil", false)),
			bool(p.get("team", false)), {"seed": 51 + i * 3, "glow": glow, "lit": lit_all or bool(p.get("lit", false)), "emit": lc, "col": col})
		info.append(r)
		if p.g != "pylon":
			continue
		var wpn: String = p.wpn
		var pn: Vector3 = r.n
		var pv: Vector3 = r.v
		var base: Vector3 = (r.c as Vector3) + pv * float(p.l) * 0.2 + (r.u as Vector3) * 0.2 * float(p.ws) + pn * 0.12
		var up_d: Vector3 = (B * Z).lerp(Vector3(0, 0, 1), fall)
		var fwd: Vector3 = pv.lerp((up_d + pn * 0.25).normalized(), aim).normalized()
		fwd = (fwd - pn * fwd.dot(pn) * 0.7).normalized()
		if wpn.begins_with("msl"):
			var cols := 3 if wpn == "msl6" else 2
			var nf := int(round(float(a.get("msl", 0.0)) * 2.0 * cols))
			var fired: Array = []
			for k in nf:
				fired.append([0, 2 * cols - 1, cols, cols - 1, 1, 2 * cols - 2][k % 6])
			var mt := AL.missile_tubes(S, T, base, fwd, pn, 2, cols, 1.35, 0.13, {"glow": glow, "fired": fired, "open": float(a.get("open", 0.0)), "back": true})
			var ms := float(a.get("msl", 0.0))
			if ms > 0.0:
				for k in mini(3, fired.size()):
					var tip: Vector3 = mt.tips[fired[k]]
					var dd: Vector3 = ((mt.dir as Vector3) + Vector3(0.06 * (k - 1), 0.05 * k, 0.4)).normalized()
					AL.missile(S, T, tip + dd * (1.0 + 1.7 * ms * (1.0 + 0.3 * k)), dd, 0.8, 1.2 + 1.0 * ms)   # s8: shorter climb, fits the cell
		else:
			var fp := AL.flak_pod(S, T, base + pn * 0.08, fwd, pn, 0.8, {"glow": glow, "spin": float(a.get("fspin", 0.0)) + float(p.az) * 0.01})
			if fire > 0.0:
				for k in (fp.muzzles as Array).size():
					if k % 2 == 0:
						AL.muzzle_flash(S, T, fp.muzzles[k], fp.dir, 0.35 * fire)
				# ion flak: bolts streak up and burst high (venom stars)
				var fd: Vector3 = fp.dir
				for k in 3:
					var h := 1.6 + 1.3 * k + 0.8 * fire   # s8: bursts kept inside the sprite cell (was 2.2 + 2.0k + 1.2f)
					var bp: Vector3 = (fp.muzzles[0] as Vector3) + fd * h + Vector3(0.25 * (k - 1), 0.2 * sin(k * 2.1 + float(p.az)), 0)
					AL.beam(S, T, bp - fd * 1.1, fd, 0.9, 0.05, {})
					AL.muzzle_flash(S, T, bp + fd * 0.1, fd, 0.4 + (0.25 * fire if k == 2 else 0.0))
	# ---- fields (MQ3): venom arcs from the lattice to every plate emitter
	var nodes: Array = lat.nodes
	for k in info.size():
		var nd: Vector3 = nodes[(k * 5 + aseed) % nodes.size()]
		AL.field_arc(S, nd, info[k].emit, T, gl, aseed * 31 + k, {"r": 0.03, "amp": 0.14})
	# ---- plant: the collar fires field-spikes into the ground. They fly free (no tether to the body), embed as crystal
	# stakes in a broken venom ring on the ground and send short field sparks up; the tower keeps a clear hover gap.
	var sk := float(a.get("spikes", 0.0))
	if sk > 0.0 and gl > 0.12:
		var sp := M.part(S, 1, 0.03)
		var scol: Array = K.rp(AL.gc(gl, K.ACID, K.ACID_D))
		var tt := clampf(sk * 1.6, 0.0, 1.0)
		for j in 6:
			var ci := 7 + j / 2   # collar plates 7, 8, 9: two spikes each
			var r: Dictionary = info[ci]
			var off := (j % 2) * 2 - 1
			var dg := _dir(float(P[ci].az) + 19.0 * off)
			var src: Vector3 = (r.c as Vector3) + (r.v as Vector3) * 0.7 + (r.u as Vector3) * 0.22 * off
			var gp := dg * SPK_R
			if tt < 1.0:   # in flight: a short crystal dart with a fading light streak behind it
				var dd := (gp - src).normalized()
				var pos := src.lerp(gp, tt)
				AL.crystal(sp, T, pos + dd * 0.45, pos - dd * 0.45, 0.08, 4, scol, {"glass": true}, 0.35, 0.4 * j)
				AL.field_arc(S, pos - dd * 1.1, pos - dd * 0.45, T, gl, aseed * 17 + j, {"r": 0.025, "amp": 0.05, "n": 3})
			else:   # embedded: a leaning crystal stake, half sunk, with a short field spark rising off it
				# s8 (M7 sprites): stake shorter and leaning out, spark short, so at 1x the stake never lines up under the tower as a leg
				AL.crystal(sp, T, gp + dg * 0.3 + Vector3(0, 0, 0.5), gp - Vector3(0, 0, 0.35), 0.1, 4, scol, {"glass": true}, 0.3, 0.4 * j)
				AL.field_arc(S, gp + dg * 0.3 + Vector3(0, 0, 0.5), gp + dg * 0.45 + Vector3(0, 0, 0.75), T, gl, aseed * 19 + j, {"r": 0.02, "amp": 0.12, "n": 3})
			# the collar's emitter fang under each spike port
			AL.crystal(sp, T, src + Vector3(0, 0, 0.05), src - Vector3(0, 0, 0.45 + 0.2 * tt), 0.06, 4, scol, {"glass": true}, 0.25, 0.3 * j)
		if tt >= 1.0 and K.FX:   # the anchor ring: a broken venom ring through the stakes
			var gpp := M.part(S, 0, -0.35)
			for s in 48:
				if s % 8 == 7:
					continue
				var a0 := TAU * s / 48.0
				var a1 := TAU * (s + 1) / 48.0
				var q := [Vector3(cos(a0), sin(a0), 0) * (SPK_R - 0.06), Vector3(cos(a1), sin(a1), 0) * (SPK_R - 0.06),
					Vector3(cos(a1), sin(a1), 0) * (SPK_R + 0.06), Vector3(cos(a0), sin(a0), 0) * (SPK_R + 0.06)]
				for m in 4:
					q[m] = (q[m] as Vector3) + Vector3(0, 0, 0.03)
				M.face(gpp, T, q, -Z, scol, {"edge": false, "glass": true})
	# ---- bulwark field (defense): a hexagonal field wall round the planted tower
	var bw := float(a.get("bulwark", 0.0))
	if K.FX and bw > 0.0 and gl > 0.12:
		var fp := M.part(S, 1, 0.05)
		var R := 2.7 * (0.7 + 0.3 * bw)
		var ring := func(z: float, w: float, col: Color) -> void:
			var pts: Array = []
			var rr: Array = []
			for j in 7:
				var an := TAU * j / 6.0 + 0.26
				pts.append(Vector3(cos(an) * R, sin(an) * R, z))
				rr.append(Vector2(w, w))
			K.tube(fp, T, pts, rr, Z, func(_t, _a): return K.rp(col), 5, 1, {"glass": true})
		for k in 3:
			ring.call(0.5 + 2.1 * k * bw, 0.04, K.ACID if k != 1 else K.CRYSTAL)
		for j in 6:
			var an := TAU * j / 6.0 + 0.26
			var b0 := Vector3(cos(an) * R, sin(an) * R, 0.5)
			AL.field_arc(S, b0, b0 + Vector3(0, 0, 4.2 * bw), T, gl, 300 + j + aseed, {"r": 0.03, "amp": 0.06, "n": 8})
	# ---- effects
	var chg := float(a.get("charge", 0.0))
	if chg > 0.0:
		AL.charge(S, T, lc + B * Vector3(0, 0, LS * 1.6), 0.45, chg, aseed)
	var spk := float(a.get("spark", 0.0))
	if spk > 0.0:
		var pts: Array = []
		for r: Dictionary in info:
			pts.append(r.emit)
		AL.sparks(S, T, pts, int(a.get("sseed", 0)), spk)
	return {"T": T, "focus": lc}


## Close-up piece for the concept sheet: one sigil pylon shard with its ion flak pod.
static func kit() -> Dictionary:
	return {"sigil_plate": func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		var r := AL.plate(S, T, Vector3(0, 0, 1.6), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.2, 3.2, 0.19, "slab", 2, true, false,
			{"seed": 51 + 3, "glow": 0.6, "col": K.ALLOY, "emit": Vector3(-1, 0, 1.6)})
		AL.flak_pod(S, T, (r.c as Vector3) + (r.v as Vector3) * 0.64 - (r.u as Vector3) * 0.22 + (r.n as Vector3) * 0.2, Vector3(0, 0, 1), Vector3(1, 0, 0), 0.8, {"glow": 0.6})}


static func poses() -> Dictionary:
	var planted := {"plant": 1.0, "spikes": 1.0, "glow": 0.7, "pulse": 0.5}
	var o := {
		"neutral": {"glow": 0.6, "pulse": 0.4},
		"glide": {"pitch": -0.1, "roll": 0.05, "trail": 1.0, "ph": 0.9, "bob": 0.18, "glow": 0.6, "pulse": 0.3},
		"plant": planted,
		"aa_fire": {"plant": 1.0, "spikes": 1.0, "lock": 1.0, "aim": 1.0, "open": 1.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "msl": 0.5, "fire": 1.0,
			"charge": 0.35, "aseed": 3},
		"bulwark_field": {"plant": 1.0, "spikes": 1.0, "bulwark": 1.0, "glow": 0.85, "pulse": 0.7, "flare": 0.5, "aseed": 7},
	}
	return o


## ---- sprite sets (sheet tool contract); key frames = the concept poses
static func _mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := p.duplicate()
	for k in q:
		o[k] = lerpf(float(p.get(k, 0.0)), float(q[k]), t) if (q[k] is float or q[k] is int) else q[k]
	return o


static func _p(over: Dictionary) -> Dictionary:
	return _mix(poses().neutral, over, 1.0)


static func sets() -> Dictionary:
	var N: Dictionary = poses().neutral
	var PL: Dictionary = poses().plant
	var idle: Array = []   # hover bob, the shards breathe on their fields, the lattice pulses and turns
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(_p({"bob": 0.1 * sin(t), "breath": 1.0, "bph": t, "pulse": 0.4 + 0.25 * sin(t), "glow": 0.6 + 0.1 * sin(t), "spin": 0.2 * j, "aseed": j}))
	var mv: Array = []   # glide: nose down, pylons tucked, collar streams behind
	for j in 8:
		var t := TAU * j / 8.0
		mv.append(_p({"pitch": -0.1, "roll": 0.05 * sin(t), "trail": 1.0, "ph": t, "bob": 0.18 + 0.05 * sin(2.0 * t), "aseed": j}))
	var pl: Array = []   # plant: the pylons lock upright into the tower, the lattice rises, the collar fires the field-spikes
	for j in 8:
		var t := minf(1.0, (j + 1) / 6.0)
		var d := _mix(N, PL, t)
		d["spikes"] = clampf((j - 3) / 3.0, 0.0, 1.0)
		d["flare"] = 0.6 if j in [4, 5] else 0.0
		d["aseed"] = 10 + j
		pl.append(d)
	var up: Array = []   # uproot: the spikes retract, the tower unlocks and settles back into the loose hover
	for j in 6:
		var t := 1.0 - minf(1.0, j / 5.0)
		var d := _mix(N, PL, t)
		d["spikes"] = clampf(1.0 - j / 2.0, 0.0, 1.0)
		d["aseed"] = 20 + j
		up.append(d)
	var AA: Dictionary = poses().aa_fire
	var aa_k := [   # aa_fire (planted): wind-up (pylons lock, hardware swings skyward, lattice flares), fire, recover
		{"lock": 0.5, "aim": 0.6, "open": 0.5, "flare": 0.5, "pulse": 0.7, "glow": 0.8, "msl": 0.0, "fire": 0.0, "charge": 0.2},
		{"lock": 1.0, "aim": 1.0, "open": 1.0, "flare": 1.0, "pulse": 1.0, "glow": 1.0, "msl": 0.0, "fire": 0.0, "charge": 0.7},
		{"msl": 0.17, "fire": 1.0, "fspin": 0.5, "charge": 0.2},
		{"msl": 0.5, "fire": 0.7, "fspin": 1.0, "charge": 0.0},
		{"msl": 0.83, "fire": 1.0, "fspin": 1.5, "charge": 0.0},
		{"lock": 0.5, "aim": 0.5, "open": 0.3, "flare": 0.3, "pulse": 0.6, "glow": 0.8, "msl": 1.0, "fire": 0.0, "charge": 0.0}]
	var aa: Array = []
	for j in aa_k.size():
		var d := _mix(AA, aa_k[j], 1.0)
		d["aseed"] = 30 + j
		aa.append(d)
	var BW: Dictionary = poses().bulwark_field
	var bw: Array = []   # bulwark_field: the pylons step out, the field wall rises round the tower; holds
	for t: float in [0.35, 0.7, 0.92, 1.0]:
		var d := _mix(PL, BW, t)
		d["aseed"] = 40 + bw.size()
		bw.append(d)
	var dis: Array = []   # disrupted: fields flicker, plates drift apart and sag, the lattice dims and stutters, sparks
	var gl := [0.05, 0.4, 0.05, 0.22, 0.0, 0.14]
	var sk := [1.0, 0.6, 1.0, 0.5, 0.35, 0.25]
	for j in 6:
		var t := minf(1.0, (j + 1) / 4.0)
		dis.append(_p({"sag": t, "glow": gl[j], "pulse": 0.0, "flick": j, "spark": sk[j], "sseed": j, "aseed": 50 + j}))
	var dth: Array = []   # death: the fields fail, plates fall and scatter, the lattice drops, cracks and goes dark
	var dg := [0.3, 0.15, 0.05, 0.0, 0.0, 0.0]
	for j in 6:
		var t := minf(1.0, j / 4.0)
		dth.append(_p({"sag": minf(1.0, j / 2.0), "fall": t, "glow": dg[j], "pulse": 0.0, "flick": j, "spark": 0.5 if j < 2 else 0.0, "sseed": 60 + j}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"move": {"kind": "move", "fps": 10, "loop": true, "frames": mv},
		"plant": {"kind": "signature", "fps": 8, "loop": false, "frames": pl},
		"aa_fire": {"kind": "attack", "fps": 10, "loop": false, "frames": aa},
		"uproot": {"kind": "move", "fps": 8, "loop": false, "frames": up},
		"bulwark_field": {"kind": "defense", "fps": 6, "loop": false, "frames": bw},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
