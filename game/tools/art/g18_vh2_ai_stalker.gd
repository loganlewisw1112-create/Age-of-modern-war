extends RefCounted
## G18 Vhessar v2, M8: FANG STALKER (ai_stalker), AI spider hunter about 5 m across (builder b8). Owner M8 interview
## (SPEC_v2 "M8 interview"): AQ1 grounded military mech style, super-advanced, carved serpent sigils, glowing runes,
## rivets and panels, glowing sensor array, "the spider one needs to have terrifying beast like melee attacks and a
## gatling plasma turret on its head next to the sensor array"; AQ2 black-green + bronze, green glow; AQ3 armoured
## lattice core glimpsed, flaring on attacks; AQ6 medium hunter, pounce + impale: 8 bladed legs, skitters, pounces,
## impales with the front legs, tears with fanged mandibles. Owner 03:32: guns at the rifle_v2 bar (ML.gatling_v2).
## ORCH defaults: no tail or cobra hood; Vhessar identity from runes, sigils, colour, sensor arrays and the lattice.
## Builder defaults (b8): NOT the Machine Vault Spider (tall thin straight legs, small box body, high knees): a low,
## wide, crouched hunter with a heavy segmented armoured abdomen, knees below the back line, every tibia a serrated
## blade, the front pair raised as long impaling lances (a threat pose), a wedge head slung low with an 8-lens cluster
## and big fanged mandibles, the gatling turret on the head's right shoulder beside the lens cluster.
## Vehicle contract (g18_vh2_sheet.gd: NAME, SIZE_M, CELL, PIV, sets(), build(S, T, a); effects gated by K.FX).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")
const ML = preload("res://tools/art/g18_vh2_mech_lib.gd")

const NAME := "Fang Stalker"
const SIZE_M := 5.0
const CELL := Vector2i(200, 150)
const PIV := Vector2(100, 112)
const SPRITE_CANVAS := Vector2i(200, 140)
const BZ := 1.55     # body origin height standing
const HIP := [Vector3(0.82, 0.6, -0.05), Vector3(0.38, 0.78, -0.1), Vector3(-0.06, 0.8, -0.12), Vector3(-0.5, 0.7, -0.1)]
const ANG := [0.5, 1.1, 1.78, 2.4]      # rest tip bearing from forward (rad)
const RAD := [2.8, 2.55, 2.5, 2.6]      # rest tip radius (m) from x = -0.15


## a keys: glow pulse flare bob crouch pitch yaw roll (body) ph stride (skitter) air air_pitch tuck (pounce) rear
## (rear_guard 0..1) fl fr (front lance tips, ground frame) jaw 0..1 hy hp (head) gyaw gp (turret) heat spin fire
## (gatling) abd (abdomen pitch) hit arc sag fall flick spark sseed.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var glow := float(a.get("glow", 0.75))
	var flare := float(a.get("flare", 0.0))
	var sag := float(a.get("sag", 0.0))
	var fall := float(a.get("fall", 0.0))
	var air := float(a.get("air", 0.0))
	var rear := float(a.get("rear", 0.0))
	var Tg := T
	if air > 0.0:
		Tg = M.sub(T, Vector3(0.0, 0.0, air), 0.0, float(a.get("air_pitch", 0.0)))
	var bz := BZ - 0.55 * float(a.get("crouch", 0.0)) - 0.45 * sag + float(a.get("bob", 0.0)) + 0.3 * rear
	bz = lerpf(bz, 0.66, fall)
	var Tb := M.sub(Tg, Vector3(0.0, 0.0, bz), float(a.get("yaw", 0.0)), float(a.get("pitch", 0.0)) + 0.42 * rear - 0.08 * sag,
		float(a.get("roll", 0.0)) + 0.2 * fall)
	# s10 M8 sweep tags (part index ranges only; no geometry). s10d M8: + inert head / head_c (skull, brow, cheek plates and
	# lens cluster; mandibles and turret excluded) for the sweep's horn and screen-horn checks, and groups ([name, i0, i1,
	# class], class prong / bulk / limb / fx). Tag data only: the sprites do not change.
	var tg := {"legs": [], "hull": [], "cand": [], "bores": [], "groups": []}
	_legs(S, Tg, Tb, a, glow, flare, sag, fall, tg["legs"])
	for lg: Array in tg["legs"]:
		(tg["groups"] as Array).append(["lances" if int(lg[2]) == 0 else "legs", lg[0], lg[1], "limb" if int(lg[2]) == 0 else "bulk"])
	var n1 := S.size()
	_thorax(S, Tb, a, glow, flare)
	var nab := S.size()
	_abdomen(S, Tb, a, glow, flare)
	var n2 := S.size()
	var r := _head(S, Tb, a, glow, flare)
	tg["hull"] = [[n1, n2], [n2, r["mand"][0]]]
	tg["head"] = [n2, r["mand"][0]]
	tg["head_c"] = M.wm(r["Thead"], Vector3.ZERO)
	(tg["groups"] as Array).append_array([["thorax", n1, nab, "bulk"], ["abdomen", nab, n2, "bulk"], ["mandibles", r["mand"][0], r["mand"][1], "prong"],
		["turret", r["gun"][0], r["gun"][1], "bulk"], ["turret_cables", r["gun"][1], r["gfx"][0], "bulk"], ["gun_fx", r["gfx"][0], r["gfx"][1], "fx"]])
	(tg["cand"] as Array).append(["mandibles", r["mand"][0], r["mand"][1]])
	(tg["cand"] as Array).append(["gatling", r["gun"][0], r["gun"][1]])
	tg["bores"] = r["bores"]
	var n4 := S.size()
	_fx(S, Tg, Tb, a)
	(tg["groups"] as Array).append(["fx", n4, S.size(), "fx"])
	r.erase("gfx")
	r["focus"] = M.wm(Tb, Vector3(1.8, 0.0, -0.2))
	r["tags"] = tg
	return r


## ---- legs (rule 3, AQ6): 8 bladed legs. Coxa drum, armoured femur (riveted top plate, side plates, rune groove,
## team on the middle pairs, sigil on the lance pair), knee actuator with a bronze spur, piston, cables; the tibia is an
## armoured shaft carrying a serrated blade fin (bronze edge, lit rune) ending in a bronze ground spike. Front pair:
## longer impaling lances with barbs.
static func _legs(S: Array, Tg: Dictionary, Tb: Dictionary, a: Dictionary, glow: float, flare: float, sag: float, fall: float, tgl: Array = []) -> void:
	var stride := float(a.get("stride", 0.0))
	var ph := float(a.get("ph", 0.0))
	var tuck := float(a.get("tuck", 0.0))
	for sd: float in [1.0, -1.0]:
		for i in 4:
			var hl: Vector3 = HIP[i]
			var hip: Vector3 = ML.sub_fwd(Tb, Vector3(hl.x, sd * hl.y, hl.z))
			var th: float = ANG[i]
			var R: float = RAD[i]
			var tip := Vector3(-0.15 + R * cos(th), sd * R * sin(th), 0.0)
			if i == 0:
				tip = a.get("fl" if sd > 0.0 else "fr", Vector3(2.75, sd * 1.15, 0.55))
			elif stride > 0.0:
				var g := K.gait(ph + (0.5 if (i % 2 == 1) != (sd < 0.0) else 0.0), stride, 0.5)
				tip += Vector3(g.x, 0.0, g.y)
			if sag > 0.0 and i > 0:
				tip += Vector3(cos(th), sd * sin(th), 0.0) * 0.3 * sag
			if tuck > 0.0 and i > 0:
				tip = tip.lerp(hip + Vector3(-0.5 - 0.3 * i, sd * 1.25, -1.3), tuck)
			if fall > 0.0:
				var ho := Vector3(cos(th), sd * sin(th), 0.0)
				tip = tip.lerp(Vector3(hip.x, hip.y, 0.0) + ho * 1.25, fall * 0.8)
			var n0 := S.size()
			_leg(S, Tg, hip, tip, i, sd, glow, flare)
			tgl.append([n0, S.size(), i, sd])


static func _leg(S: Array, T: Dictionary, hip: Vector3, tip: Vector3, i: int, sd: float, glow: float, flare: float) -> void:
	var front := i == 0
	var la := 1.85 if front else 1.55
	var lb := 2.35 if front else 1.95
	var r := 0.21 if front else 0.17
	var up := Vector3(0, 0, 1)
	var h2 := Vector3(tip.x - hip.x, tip.y - hip.y, 0.0)
	var out := h2.normalized() if h2.length() > 0.05 else Vector3(0, sd, 0)
	var knee := K.ik(hip, tip, la, lb, up + out * 0.3)
	var pn := out.cross(up).normalized()          # leg-plane normal
	var fg := (knee - hip).normalized()
	var fu := (up - fg * fg.dot(up))
	fu = fu.normalized() if fu.length() > 0.1 else out
	var team := i == 1 or i == 2
	var seed := i * 7 + (0 if sd > 0.0 else 40)
	# coxa
	ML.shell(S, T, hip - out * 0.32, hip + out * 0.05, up, Vector2(r * 1.2, r * 1.1), Vector2(r * 1.05, r * 1.0), {"col": K.ALLOY_K})
	ML.actuator(S, T, hip, pn, r * 1.05, r * 0.8, glow, {"bias": 0.01})
	# femur
	ML.shell(S, T, hip, knee, fu, Vector2(r, r * 0.95), Vector2(r * 0.8, r * 0.78), {"col": K.ALLOY, "keel": 0.45})
	var fm := hip.lerp(knee, 0.5)
	ML.panel(S, T, fm + fu * r * 1.15, fu, fg, r * 1.8, la * 0.78, r * 0.2, {"split": 2, "rivets": 3, "rim": r * 0.1, "kind": "wedge", "team": team, "team_k": Vector2(0.55, 0.55),
		"runes": 0 if team else 2, "glow": glow, "seed": seed, "bias": 0.012})
	for s2: float in [1.0, -1.0]:
		ML.panel(S, T, fm + pn * s2 * r * 0.95, pn * s2, fg, r * 1.5, la * 0.62, r * 0.14, {"kind": "trap", "rivets": 2, "team": team, "team_k": Vector2(0.5, 0.45),
			"sigil": front and not team, "sig_k": 0.4, "glow": glow, "bias": 0.008})
		ML.rune_line(S, T, hip.lerp(knee, 0.18) + pn * s2 * r * 1.12 - fu * r * 0.45, hip.lerp(knee, 0.82) + pn * s2 * r * 1.12 - fu * r * 0.45, pn * s2, r * 0.13,
			clampf(glow + 0.25 * flare, 0.0, 1.0), 3, seed + 3)
	ML.actuator(S, T, knee, pn, r * 0.9, r * 0.75, glow, {"bias": 0.012})
	var pt := M.part(S, 1, 0.015)
	H.spike(pt, T, knee + fu * r * 0.4, knee + fu * r * 2.6 - fg * r * 1.2, r * 0.42, K.rp(K.BRONZE_L))
	# tibia blade
	var tg := (tip - knee).normalized()
	var tl := knee.distance_to(tip)
	var bo := pn.cross(tg).normalized()
	if bo.dot(out + up) < 0.0:
		bo = -bo
	var ts := tip - tg * (0.55 if front else 0.42)
	ML.shell(S, T, knee, ts, bo, Vector2(r * 0.72, r * 0.7), Vector2(r * 0.48, r * 0.45), {"col": K.ALLOY_K, "keel": 0.35})
	ML.piston(S, T, hip.lerp(knee, 0.25) - fu * r * 0.85, knee + tg * 0.3 - bo * r * 0.6, r * 0.3, {"bias": 0.008})
	ML.cables(S, T, hip - out * 0.15 - up * r * 0.5, knee - fu * r * 0.6 + pn * r * 0.4, 2, r * 0.14, r * 0.6, up, {})
	for t: float in [0.12, 0.5]:
		M.cyl(pt, T, knee.lerp(ts, t), tg, r * 0.8, r * 0.13, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	var bw := (0.5 if front else 0.34)
	var bl := tl * (0.82 if front else 0.76)
	var bc := knee.lerp(tip, 0.5) + bo * (r * 0.5 + bw * 0.3)
	var ol: Array = fin(bw, bl, 7 if front else 6)
	var ob: Array = []
	for q: Vector2 in ol:
		ob.append(Vector2(q.x * 1.14, q.y * 1.04))
	var bp := M.part(S, 1, 0.018)
	H.shard_n(bp, T, bc - pn * 0.005, pn, tg, ob, 0.05, K.rp(K.BRONZE))
	AL.shard_x(bp, T, bc, pn, tg, ol, 0.07, K.rp(K.ALLOY_K))
	for s2: float in [1.0, -1.0]:
		ML.rune_line(S, T, bc - tg * bl * 0.34 + pn * s2 * 0.06, bc + tg * bl * 0.12 + pn * s2 * 0.06, pn * s2, 0.035, clampf(glow + 0.3 * flare, 0.0, 1.0), 0)
	H.spike(pt, T, ts - tg * 0.05, tip, r * 0.5, K.rp(K.BRONZE_L))
	if front:   # lance barbs
		for s2: float in [1.0, -1.0]:
			H.spike(pt, T, ts + tg * 0.12, ts - tg * 0.2 + (bo * 0.5 + pn * s2 * 0.6).normalized() * 0.3, r * 0.22, K.rp(K.BRONZE_L))


## ---- thorax: faceted shell, dorsal sigil plate, overlapping flank plates (team), vents, belly plate, the lattice core
## in a dorsal vented hump (AQ3), neck pistons.
static func _thorax(S: Array, Tb: Dictionary, a: Dictionary, glow: float, flare: float) -> void:
	var up := Vector3(0, 0, 1)
	ML.shell(S, Tb, Vector3(-0.75, 0, 0.0), Vector3(1.15, 0, -0.02), up, Vector2(0.86, 0.55), Vector2(0.72, 0.48), {"col": K.ALLOY_K, "keel": 0.35})
	ML.panel(S, Tb, Vector3(0.45, 0, 0.62), Vector3(0.15, 0, 1), Vector3(1, 0, -0.12), 1.0, 1.0, 0.1, {"split": 2, "rim": 0.04, "rivets": 3, "sigil": true, "sig_k": 0.5,
		"glow": glow, "kind": "fang", "bias": 0.02})
	for sd: float in [1.0, -1.0]:
		for j in 2:
			ML.panel(S, Tb, Vector3(0.62 - 0.72 * j, sd * 0.66, 0.36), Vector3(0.0, sd * 0.7, 1), Vector3(-1, 0, -0.08), 0.72, 0.85, 0.1, {"kind": "fang", "split": 2,
				"rim": 0.035, "rivets": 3, "team": j == 1, "team_k": Vector2(0.55, 0.5), "runes": 2 if j == 0 else 0, "glow": glow, "seed": 5 + j, "bias": 0.022 + 0.004 * j})
		ML.panel(S, Tb, Vector3(0.2, sd * 0.86, -0.08), Vector3(0, sd, -0.1), Vector3(1, 0, 0), 0.5, 1.5, 0.08, {"split": 3, "rivets": 3, "kind": "rect", "team": true,
			"team_k": Vector2(0.45, 0.25), "team_at": Vector2(0.0, 0.3), "bias": 0.015})
		ML.vent(S, Tb, Vector3(-0.15, sd * 0.9, -0.12), Vector3(0, sd, -0.05), Vector3(1, 0, 0), 0.32, 0.55, {"slats": 4, "glow": glow + 0.3 * flare, "open": flare, "bias": 0.02})
	ML.panel(S, Tb, Vector3(0.2, 0, -0.52), Vector3(0, 0, -1), Vector3(1, 0, 0), 1.0, 1.6, 0.08, {"split": 3, "rivets": 2, "lines": 1})
	ML.core(S, Tb, Vector3(-0.42, 0, 0.72), Vector3(0.3, 0, 1), Vector3(1, 0, -0.3), 0.27, {"glow": glow, "pulse": float(a.get("pulse", 0.4)), "flare": flare,
		"flick": int(a.get("flick", -1)), "crack": float(a.get("fall", 0.0)) * 0.7, "seed": 3})
	for sd: float in [1.0, -1.0]:
		ML.piston(S, Tb, Vector3(0.75, sd * 0.35, -0.3), Vector3(1.4, sd * 0.3, -0.38), 0.08)


## ---- abdomen: five overlapping armoured segments (slope plates with rivets, sigil, runes; team on segment 2 and the
## rear cap), bronze spine ridge, lit flank vents, a spiked rear cap (no tail).
static func _abdomen(S: Array, Tb: Dictionary, a: Dictionary, glow: float, flare: float) -> void:
	var Ta := M.sub(Tb, Vector3(-0.72, 0.0, 0.22), 0.0, float(a.get("abd", 0.1)))
	var W: Array = [0.8, 0.98, 0.95, 0.76, 0.5]
	var Hh: Array = [0.6, 0.74, 0.72, 0.58, 0.38]
	var up := Vector3(0, 0, 1)
	var rp := M.part(S, 1, 0.03)
	var xe := 0.0
	for i in 5:
		var w: float = W[i]
		var h: float = Hh[i]
		var x0 := 0.08 - 0.5 * i
		var x1 := x0 - 0.62
		xe = x1
		var xm := (x0 + x1) * 0.5
		ML.shell(S, Ta, Vector3(x0, 0, -0.03 * i), Vector3(x1, 0, -0.03 * i - 0.04), up, Vector2(w, h), Vector2(w * 0.88, h * 0.85), {"col": K.ALLOY_K if i % 2 == 0 else K.ALLOY,
			"keel": 0.3})
		for sd: float in [1.0, -1.0]:
			var nn := Vector3(0, sd * 0.92 * h, w).normalized()
			ML.panel(S, Ta, Vector3(xm - 0.04, sd * w * 0.5, h * 0.86 - 0.03 * i), nn, Vector3(-1, 0, -0.05), sqrt(w * w + 0.85 * h * h) * 1.02, 0.66, 0.08,
				{"kind": "fang", "split": 2, "rim": 0.03, "rivets": 3, "sigil": i == 1, "sig_k": 0.42, "team": i == 2, "team_k": Vector2(0.55, 0.5),
				"runes": 2 if (i == 0 or i == 3) else 0, "glow": glow, "seed": 20 + i, "bias": 0.02 + 0.004 * i})
			ML.panel(S, Ta, Vector3(xm - 0.02, sd * w * 0.97, -0.25 * h - 0.03 * i), Vector3(0, sd, -0.2), Vector3(-1, 0, 0), h * 0.95, 0.6, 0.07,
				{"kind": "trap", "rivets": 2, "lines": 1, "team": i == 1, "team_k": Vector2(0.5, 0.45), "bias": 0.015})
			if i == 1 or i == 2:
				ML.vent(S, Ta, Vector3(xm - 0.05, sd * w * 0.99, 0.25 * h), Vector3(0, sd, 0.15), Vector3(1, 0, 0), 0.22, 0.42, {"slats": 3, "glow": glow + 0.3 * flare,
					"open": flare, "bias": 0.025})
		H.shard_n(rp, Ta, Vector3(xm, 0, h * 1.3 - 0.03 * i), Vector3(0, 1, 0), Vector3(-1, 0, 0.55), [Vector2(-0.04, -0.2), Vector2(0.04, -0.2), Vector2(0.02, 0.18),
			Vector2(-0.01, 0.26)], 0.06, K.rp(K.BRONZE))
		M.cyl(rp, Ta, Vector3(x1 + 0.04, 0, -0.03 * i - 0.04), Vector3(1, 0, 0), w * 0.95, 0.03, 8, K.rp(K.BRONZE), {}, PI / 8.0)
		ML.rune_line(S, Ta, Vector3(x0 - 0.08, w * 0.0, h * 1.33 - 0.03 * i), Vector3(x1 + 0.1, 0.0, h * 1.33 - 0.03 * i - 0.03), up, 0.05, glow, 0)
	# rear cap: team plate and three bronze spikes raking back-down
	ML.panel(S, Ta, Vector3(xe - 0.05, 0, -0.17), Vector3(-1, 0, 0.15), Vector3(0, 0, 1), 0.62, 0.5, 0.08, {"team": true, "team_k": Vector2(0.6, 0.55), "rim": 0.03, "rivets": 2,
		"lines": 0, "bias": 0.02})
	for k in 3:
		var y := (k - 1) * 0.2
		H.spike(rp, Ta, Vector3(xe + 0.05, y, -0.3 + 0.06 * absf(k - 1)), Vector3(xe - 0.5, y * 1.6, -0.55), 0.07, K.rp(K.BRONZE_L))


## ---- head: wedge skull slung low, hex face plate with the 8-lens sensor cluster + slits (never one eye), brow and
## cheek plates, fanged mandibles (jaw 0..1 splays them), inner fangs; the gatling_v2 turret on the right shoulder of
## the head beside the cluster (AQ1, AQ6), on a yaw ring with a yoke, cables back into the thorax.
static func _head(S: Array, Tb: Dictionary, a: Dictionary, glow: float, flare: float) -> Dictionary:
	var Th := M.sub(Tb, Vector3(1.12, 0, -0.1), float(a.get("hy", 0.0)), float(a.get("hp", 0.0)) - 0.12)
	var gg := clampf(glow + 0.25 * flare, 0.0, 1.0)
	var up := Vector3(0, 0, 1)
	ML.shell(S, Th, Vector3(-0.35, 0, 0.05), Vector3(0.52, 0, -0.04), up, Vector2(0.56, 0.42), Vector2(0.46, 0.32), {"col": K.ALLOY_K, "keel": 0.3})
	ML.panel(S, Th, Vector3(0.55, 0, 0.0), Vector3(1, 0, 0.1), up, 0.86, 0.6, 0.07, {"kind": "hex", "rivets": 0, "lines": 0})
	ML.sensor_array(S, Th, Vector3(0.61, 0.04, 0.02), Vector3(1, 0, 0), up, 0.66, "cluster", {"glow": gg, "flick": int(a.get("flick", -1))})
	ML.panel(S, Th, Vector3(0.22, 0.2, 0.4), Vector3(0.3, 0.15, 1), Vector3(1, 0, -0.25), 0.5, 0.75, 0.08, {"kind": "wedge", "split": 2, "rim": 0.03, "rivets": 3, "runes": 2,
		"glow": glow, "seed": 31, "bias": 0.01})
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Th, Vector3(0.05, sd * 0.5, 0.0), Vector3(0, sd, 0.2), Vector3(-1, 0, 0), 0.5, 0.72, 0.07, {"kind": "trap", "rivets": 2, "runes": 1, "glow": glow, "seed": 34})
	ML.panel(S, Th, Vector3(0.22, 0, -0.38), Vector3(0.2, 0, -1), Vector3(1, 0, 0), 0.62, 0.7, 0.07, {"kind": "fang", "rivets": 2, "lines": 1})
	# mandibles
	var jaw := float(a.get("jaw", 0.15))
	var m0 := S.size()
	var fp := M.part(S, 1, 0.02)
	for sd: float in [1.0, -1.0]:
		var Tm := M.sub(Th, Vector3(0.42, sd * 0.24, -0.3), sd * (0.12 + 0.7 * jaw), -0.5 + 0.25 * jaw + float(a.get("mpit", 0.0)))   # s10: mpit (default 0)
		ML.shell(S, Tm, Vector3(-0.1, 0, 0), Vector3(0.8, 0, -0.08), up, Vector2(0.2, 0.23), Vector2(0.15, 0.16), {"col": K.ALLOY, "keel": 0.3, "bias": 0.01})
		ML.panel(S, Tm, Vector3(0.34, sd * 0.2, 0.05), Vector3(0, sd, 0.35), Vector3(1, 0, -0.1), 0.32, 0.76, 0.06, {"kind": "fang", "split": 2, "rivets": 2, "runes": 2,
			"glow": gg, "seed": 36, "bias": 0.015, "rim": 0.02})
		H.spike(fp, Tm, Vector3(0.7, 0, -0.07), Vector3(1.2, -sd * 0.14, -0.42), 0.12, K.rp(K.BRONZE_L))
		H.spike(fp, Tm, Vector3(1.17, -sd * 0.13, -0.4), Vector3(1.32, -sd * 0.42, -0.58), 0.07, K.rp(K.BRONZE_L))
		H.shard_n(fp, Tm, Vector3(0.42, -sd * 0.17, -0.08), Vector3(0, 0, 1), Vector3(1, 0, 0), fin(0.2, 0.72, 6), 0.045, K.rp(K.BRONZE))
		ML.actuator(S, Tm, Vector3(0.0, 0, 0), Vector3(0, 0, 1), 0.17, 0.15, gg, {"bias": 0.015})
		H.spike(fp, Th, Vector3(0.45, sd * 0.1, -0.36), Vector3(0.6, sd * 0.07, -0.62), 0.04, K.rp(K.BRONZE_L))
	var m1 := S.size()
	# gatling turret on the head's right shoulder
	var gy := float(a.get("gyaw", 0.0))
	var gp := float(a.get("gp", 0.0))
	ML.panel(S, Th, Vector3(0.0, -0.27, 0.42), up, Vector3(1, 0, 0), 0.5, 0.62, 0.07, {"rivets": 2, "lines": 0, "kind": "hex"})
	ML.actuator(S, Th, Vector3(0.0, -0.27, 0.52), up, 0.24, 0.06, glow, {"bias": 0.01})
	var Tt := M.sub(Th, Vector3(0.0, -0.27, 0.62), gy, gp)
	for sd: float in [1.0, -1.0]:
		ML.panel(S, Tt, Vector3(-0.08, sd * 0.24, 0.04), Vector3(0, sd, 0), Vector3(1, 0, 0.2), 0.3, 0.55, 0.05, {"kind": "trap", "rivets": 2, "lines": 0, "bias": 0.015})
	var heat := float(a.get("heat", 0.0))
	var gn := ML.gatling_v2(S, Tt, Vector3(-0.68, 0, 0.15), Vector3(1, 0, 0), up, 1.75, 0.15, {"heat": heat, "spin": float(a.get("spin", 0.0)), "glow": glow, "team": true,
		"bias": 0.02})
	var g1 := S.size()
	ML.cables(S, Tb, ML.sub_fwd(Th, Vector3(-0.35, -0.3, 0.45)), Vector3(0.55, -0.4, 0.4), 3, 0.045, 0.08, up)
	var g2 := S.size()   # s10d: sweep tag only
	var fire := float(a.get("fire", 0.0))
	if fire > 0.0 and K.FX:
		var md: Vector3 = gn.dir
		var mz: Vector3 = gn.muzzle
		AL.muzzle_flash(S, Tt, mz, md, 0.45 * fire)
		for k in 3:
			ML.bolt(S, Tt, mz + md * (1.2 + 1.5 * k + 0.6 * float(a.get("spin", 0.0))), md, 0.8, 0.08)
	return {"Thead": Th, "mand": [m0, m1], "gun": [m1, g1], "gfx": [g2, S.size()], "bores": [[M.wm(Tt, gn.muzzle), M.wdir(Tt, gn.dir), 0.15, false, "gatling"]]}


## Effects: venom impact rings, tear arcs, disrupted sparks.
static func _fx(S: Array, Tg: Dictionary, Tb: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	if a.has("hit"):
		var h := float(a.hit)
		AL.hover_shadow(S, Tg, Vector3(3.4, 0, 0), Vector2(0.8 + 1.8 * h, 0.8 + 1.8 * h), 1.0)
		AL.hover_shadow(S, Tg, Vector3(3.4, 0, 0), Vector2(0.4 + 1.1 * h, 0.4 + 1.1 * h), 0.6)
	if a.has("arc"):
		var ar: Array = a.arc
		var c := Vector3(1.9, 0, -0.45)
		ML.sweep_arc(S, Tb, c, Vector3(1, 0, 0), Vector3(0, 1, 0), 0.75, float(ar[0]), float(ar[1]), 0.16)
		ML.sweep_arc(S, Tb, c, Vector3(1, 0, 0), Vector3(0, -1, 0), 0.75, float(ar[0]), float(ar[1]), 0.16)
	if float(a.get("spark", 0.0)) > 0.0:
		var pts: Array = [M.wm(Tb, Vector3(-0.42, 0, 0.9)), M.wm(Tb, Vector3(1.6, -0.3, 0.6)), M.wm(Tb, Vector3(-0.2, 0.9, -0.1)), M.wm(Tb, Vector3(-0.2, -0.9, -0.1)),
			M.wm(Tb, Vector3(-1.6, 0.9, 0.3))]
		AL.sparks(S, M.pose(Tg.o, 0.0), pts, int(a.get("sseed", 0)), float(a.spark))


## Serrated blade-fin outline (u across, v along; -v = knee end, +v = tip): narrow at the root, widest at 30 %, tapering
## to a point, raked teeth on both edges (anti-toy: never a plank).
static func fin(w: float, l: float, teeth: int) -> Array:
	var rs: Array = []
	var ls: Array = []
	for k in teeth:
		for h in 2:
			var t := (k + 0.5 * h) / float(teeth)
			var hw := w * 0.5 * ((0.3 + 0.7 * t / 0.3) if t < 0.3 else (1.0 - t) / 0.7)
			if h == 1:
				hw *= 0.7
			var y := -l * 0.5 + l * minf(1.0, t + (0.05 if h == 0 else 0.0))
			rs.append(Vector2(hw, y))
			ls.append(Vector2(-hw, y))
	rs.append(Vector2(0.0, l * 0.5))
	ls.reverse()
	return rs + ls


static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p.keys() + q.keys():
		if o.has(key):
			continue
		if not (p.has(key) and q.has(key)):
			o[key] = p[key] if p.has(key) else q[key]
			continue
		var x = p[key]
		var y = q[key]
		if (x is float or x is int) and (y is float or y is int) and not (key in ["flick", "sseed"]):
			o[key] = lerpf(float(x), float(y), t)
		elif x is Vector3 and y is Vector3:
			o[key] = (x as Vector3).lerp(y, t)
		else:
			o[key] = x if t < 0.5 else y
	return o


static func with(p: Dictionary, o: Dictionary) -> Dictionary:
	var d := p.duplicate()
	for key in o:
		d[key] = o[key]
	return d


## Concept poses: neutral threat stance (lances raised), then the four key sets.
static func poses() -> Dictionary:
	return {
		"neutral": {"glow": 0.75, "pulse": 0.45, "crouch": 0.1, "jaw": 0.15, "fl": Vector3(2.75, 1.15, 0.55), "fr": Vector3(2.75, -1.15, 0.55)},
		"gatling_burst": {"glow": 1.0, "pulse": 0.9, "flare": 0.7, "heat": 1.0, "spin": 0.5, "fire": 1.0, "crouch": 0.3, "pitch": 0.05, "jaw": 0.35, "gp": 0.04,
			"fl": Vector3(2.55, 1.55, 0.0), "fr": Vector3(2.55, -1.55, 0.0)},
		"mandible_tear": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "jaw": 1.0, "crouch": 0.25, "pitch": -0.1, "hp": -0.2, "gyaw": 0.3,
			"fl": Vector3(2.9, 0.6, 0.35), "fr": Vector3(2.9, -0.6, 0.35), "arc": [-0.3, 0.9]},
		"pounce_impale": {"glow": 1.0, "pulse": 1.0, "flare": 1.0, "air": 1.5, "air_pitch": -0.12, "tuck": 1.0, "jaw": 0.7, "abd": 0.35,
			"fl": Vector3(1.7, 1.05, 3.4), "fr": Vector3(1.7, -1.05, 3.4)},
		"rear_guard": {"glow": 0.9, "pulse": 0.7, "flare": 0.5, "rear": 1.0, "jaw": 0.8, "abd": -0.35, "hp": 0.15,
			"fl": Vector3(2.05, -0.3, 3.1), "fr": Vector3(2.05, 0.3, 2.75)},
	}


## Kit pieces alone for close-up panels: the gatling_v2 turret gun and one impaling lance leg.
static func kit() -> Dictionary:
	return {
		"gatling": func(S: Array) -> void:
			ML.gatling_v2(S, M.pose(Vector2.ZERO, 0.0), Vector3(-0.85, 0, 1.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.75, 0.15, {"glow": 0.85, "heat": 0.6, "team": true}),
		"lance": func(S: Array) -> void:
			_leg(S, M.pose(Vector2.ZERO, 0.0), Vector3(-1.3, 0, 1.6), Vector3(1.9, 0, 0.0), 0, 1.0, 0.85, 0.3),
	}


## In-game sets (shot list ai_stalker). Key frames are the concept poses.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(with(nu, {"bob": 0.03 * sin(t), "pulse": 0.45 + 0.35 * sin(t), "hy": 0.12 * sin(t), "jaw": 0.15 + 0.1 * sin(t),
			"fl": Vector3(2.75, 1.15, 0.55 + 0.15 * sin(t)), "fr": Vector3(2.75, -1.15, 0.55 + 0.15 * sin(t + PI))}))
	var sk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		sk.append(with(nu, {"ph": j / 8.0, "stride": 1.3, "bob": 0.06 * cos(2.0 * t), "pitch": -0.04 + 0.03 * sin(2.0 * t), "yaw": 0.04 * sin(t),
			"fl": Vector3(2.75 + 0.35 * sin(t), 1.15, 0.45 + 0.25 * maxf(0.0, cos(t))), "fr": Vector3(2.75 - 0.35 * sin(t), -1.15, 0.45 + 0.25 * maxf(0.0, -cos(t)))}))
	var gb: Dictionary = P.gatling_burst
	var gbf: Array = [with(mix(nu, gb, 0.4), {"heat": 0.25, "spin": 0.3, "fire": 0.0}), with(gb, {"heat": 0.7, "spin": 0.7, "fire": 0.0}),
		with(gb, {"spin": 1.2, "fire": 0.6}), with(gb, {"spin": 1.9}), with(gb, {"spin": 2.6, "pitch": 0.08, "gyaw": 0.25}), with(mix(gb, nu, 0.5), {"heat": 0.5, "fire": 0.0, "spin": 3.1})]
	var mt: Dictionary = P.mandible_tear
	var mtf: Array = [with(mix(nu, mt, 0.5), {"jaw": 0.6}), with(mt, {"arc": [-0.1, 0.1]}), with(mt, {"jaw": 0.25, "hy": 0.25, "arc": [-0.3, 0.9]}),
		with(mt, {"jaw": 0.1, "hy": -0.3, "arc": [0.2, 1.4], "spark": 0.6, "sseed": 4}), with(mt, {"jaw": 0.15, "hy": 0.15, "hp": -0.05}), mix(mt, nu, 0.6)]
	var pi: Dictionary = P.pounce_impale
	var coil := with(nu, {"crouch": 0.9, "pitch": -0.08, "flare": 0.6, "fl": Vector3(1.8, 1.0, 2.3), "fr": Vector3(1.8, -1.0, 2.3)})
	# s10b M8: strike lance tips at z 0.2 (was -0.45): from behind (facing 5) the right lance hid behind the thorax (0.10
	# visible -> 0.30, scratch/s10b_st2.cand.json); the tips still fall 4.9 -> 1.1 -> -0.3 m over frames 2-4
	var strike := with(pi, {"air": 0.9, "air_pitch": -0.35, "tuck": 0.6, "fl": Vector3(4.0, 0.55, 0.2), "fr": Vector3(4.0, -0.55, 0.2)})
	var impale := with(nu, {"glow": 1.0, "flare": 1.0, "crouch": 0.45, "pitch": -0.18, "jaw": 0.8, "fl": Vector3(3.6, 0.45, -0.3), "fr": Vector3(3.6, -0.45, -0.3), "hit": 0.4})
	var pif: Array = [coil, with(mix(coil, pi, 0.5), {"air": 0.7, "air_pitch": 0.12, "tuck": 0.6}), pi, strike, impale, with(impale, {"hit": 0.9, "crouch": 0.55}),
		with(mix(impale, nu, 0.5), {"hit": 1.0}), mix(impale, nu, 0.85)]
	var rg: Dictionary = P.rear_guard
	var rgf: Array = []
	for t: float in [0.35, 0.7, 0.92, 1.0]:   # s10 M8: turret slewed aside (it aimed its bore at the camera, dot 0.95)
		# s10b M8: barrels pitched down past level (gp -0.45 t - 0.35): a level bore always faces the camera (dot >= 0.8) in
		# one of the 8 facings whatever the slew; pitched down, the max dot over all facings is 0.72 (scratch/s10b_st2.cand.json)
		rgf.append(with(mix(nu, rg, t), {"gp": -0.45 * t - 0.35, "gyaw": 0.5 * t}))
	var dis: Array = []
	for j in 6:
		dis.append(with(nu, {"sag": minf(1.0, (j + 1) / 4.0), "glow": [0.5, 0.15, 0.4, 0.1, 0.25, 0.12][j], "flick": j, "sseed": j, "spark": [1.0, 0.7, 1.0, 0.5, 0.4, 0.3][j],
			"hp": 0.3 * minf(1.0, j / 3.0), "fl": Vector3(2.6, 1.3, 0.1), "fr": Vector3(2.6, -1.3, 0.1), "gyaw": 0.6 * minf(1.0, j / 2.0),
			"gp": -0.45 * minf(1.0, j / 2.0)}))   # s10: turret slews aside; s10b: and droops (bore dot 0.89 -> max 0.61 over 8 facings)
	var dth: Array = []
	for j in 6:
		var t := j / 5.0
		dth.append(with(nu, {"sag": minf(1.0, t * 2.0), "fall": clampf((t - 0.15) * 1.2, 0.0, 1.0), "glow": maxf(0.0, 0.6 - t), "spark": 0.6 if j < 2 else 0.0,
			"sseed": 20 + j, "flick": j, "jaw": 0.15 + 0.5 * t}))
	# s10 M8 sweep: abdomen raised (abd 0.4) while skittering, tearing and impaling; the rear legs vanished behind it in the
	# rear-quarter facings (visible share down to 0.00)
	for j in sk.size():
		sk[j] = with(sk[j], {"abd": 0.4})
	for j in mtf.size():
		mtf[j] = with(mtf[j], {"abd": 0.4})
	for j in range(3, pif.size()):
		pif[j] = with(pif[j], {"abd": maxf(0.4, float(pif[j].get("abd", 0.0)))})
	return {
		"idle": {"kind": "idle", "fps": 6, "loop": true, "frames": idle},
		"skitter": {"kind": "move", "fps": 12, "loop": true, "frames": sk},
		"gatling_burst": {"kind": "attack", "fps": 10, "loop": false, "frames": gbf},
		"mandible_tear": {"kind": "attack", "fps": 9, "loop": false, "frames": mtf},
		"pounce_impale": {"kind": "signature", "fps": 10, "loop": false, "frames": pif},
		"rear_guard": {"kind": "defense", "fps": 8, "loop": false, "frames": rgf},
		"disrupted": {"kind": "disrupted", "fps": 8, "loop": false, "frames": dis},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": dth},
	}
