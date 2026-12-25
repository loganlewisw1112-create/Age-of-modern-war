extends RefCounted
## G18 Vhessar v2, Mender (builder b5-robes). Planter-caste healer priest, 2.8 m. SPEC_v2 row: "Healer priest in a dark
## robe with a living staff. Sap lash; relink tether to beasts; regrow." Q1 A apex predator, Q2 A 2.8 m, Q4 dark robe +
## torn mantle (Planter caste), Q10 A narrow priest hood, NO horns, Q11 A every unit bites.
## Living staff (ORCH brief): twisted living root-wood with acid sap veins, thorns, bone bindings, a bronze serpent coil
## and a glowing seed pod in a cradle of bone petals. Sap lash = a whip of acid glass from the pod.
## v1 sets kept: idle, walk, sap_lash, relink, regrow, death; the sheet adds venom_bite (Q11 A).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const R = preload("res://tools/art/g18_vh2_robes_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Mender"
const SIZE_M := 2.84
const CELL := Vector2i(174, 100)
const PIV := Vector2(87, 57)
const SP := {"h": 3.2, "bulk": 0.95, "hood_w": 0.72, "hood_h": 1.25, "tail": 1.2, "hunch": 0.3, "head_k": 1.3, "bands": 7.0}
const UPZ := Vector3(0, 0, 1)
const WOOD := Color8(38, 44, 26)     # living root-wood (green-black)
const WOOD_L := Color8(70, 74, 42)


## a: predator pose keys + sd (staff direction, body-yaw frame), plant (butt on the ground), pod (glow 0..1),
## lash (sap whip 0..1), link (relink tether), regrow (knitting glow 0..1), bite (venom spray).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sdv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	R.robe_body(S, r, SP, {"v": 0.5})
	R.skirt(S, r, SP, Tw, base, {"hem": 0.42, "hem_in": 0.24, "seed": 1310, "flare": 0.3, "ph": float(a.get("ph", -1.0)), "stride": float(a.get("stride", 0.9))})
	R.mantle(S, r, SP, Tw, base, 4600, {"back_drop": 0.8, "front_z": 0.42})
	R.stole(S, r, SP, Tw, base, {"hem": 0.5, "back_hem": 0.7})
	R.cords(S, r, SP, Tw, {"strings": [PI - 0.95, PI + 0.95, PI * 0.5 + 0.2, -PI * 0.5 - 0.2, 0.6, -0.6]})
	gourds(S, r, SP, Tw)
	R.claws(S, r, 0.22)
	R.armlets(S, r, SP)
	var g := float(a.get("glow", 1.0))
	R.eyes(S, r, SP, g)
	R.cowl(S, r, SP, Tw, {"front": 0.06, "peak": 0.1, "tail": 0.45})
	# ---- living staff in the right hand
	var sd: Vector3 = a.get("sd", Vector3(0.12, 0.05, 1.0))
	var wd := sd.normalized().rotated(UPZ, yaw)
	var gp: Vector3 = r.rh
	var lo := 1.05
	if a.has("plant"):   # butt ferrule on the ground
		lo = maxf(0.3, (gp.z - base.z) / maxf(0.2, wd.z) / k - 0.16)
	elif wd.z > 0.2:      # carried: never through the ground
		lo = minf(lo, (gp.z - base.z - 0.08) / wd.z / k - 0.16)
	var st := staff(S, Tw, gp, wd, k, float(a.get("pod", 0.6)), lo, 1.45)
	r["pod"] = st.pod
	var pod: Vector3 = st.pod
	# ---- sap lash: a whip of acid glass cracks out of the pod, curls and spatters
	if a.has("lash") and K.FX and float(a.lash) > 0.0:   # the whip is sap-light: effect pass
		var L := 3.2 * float(a.lash)
		var nodes: Array = []
		var radii: Array = []
		var n := 22
		var end := Vector3.ZERO
		for i in n + 1:
			var t := float(i) / n
			var p := pod + fwd * L * t + sdv * 0.55 * sin(t * PI * 1.6) * t + UPZ * (0.55 * sin(t * PI) - (pod.z - base.z - 0.35) * t * float(a.lash))
			nodes.append(p)
			radii.append(Vector2(0.075, 0.075) * (1.0 - 0.75 * t))
			end = p
		var wp := M.part(S, 1, 0.1)
		K.tube(wp, Tw, nodes, radii, UPZ, func(t, _a): return K.rp(K.ACID if fposmod(t * 9.0, 1.0) < 0.6 else K.CRYSTAL), 6, 2, {"glass": true})
		for i in 9:   # thorn barbs along the lash
			var t := 0.12 + 0.09 * i
			var c: Vector3 = nodes[int(t * n)]
			var nx: Vector3 = nodes[mini(int(t * n) + 1, n)]
			var dd := (nx - c).normalized()
			var side := dd.cross(UPZ).normalized() * (1.0 if i % 2 else -1.0)
			H.shard_n(wp, Tw, c + side * 0.05, UPZ, side - dd * 0.6, H.blade(0.04, 0.14 * (1.0 - t * 0.5), 0.0, 1200 + i), 0.01, K.rp(K.ACID), {"glass": true})
		var cr := float(a.get("crack", 1.0))
		if cr > 0.0:
			R.burst(S, Tw, end, 0.6 * cr, 1250, 11)
		for i in (8 if cr > 0.0 else 0):   # spatter drops
			var an := TAU * i / 8.0
			var p := Vector3(end.x, end.y, base.z) + Vector3(cos(an), sin(an), 0) * (0.35 + 0.3 * H.rnd(1270 + i))
			K.blob(wp, Tw, p + Vector3(0, 0, 0.03), Vector3(0.06, 0.04, 0.015), K.rp(K.ACID_D), an, 0.0, 0.0, 6)
	# ---- relink: pod blazes, a venom-light tether runs ~6 m to a beast, a glyph ring settles on it
	# M4: the tether ends on an in-cell link marker (a glyph ring ~2 m out) that stands for the beast; the game draws
	# the real line to the target (ORCH default, builder). reach 0..1 grows it out, pulse 0..1 runs a bead along it.
	if a.has("link") and K.FX:
		var reach := float(a.get("reach", 1.0))
		var tgt0: Vector3 = base + (a.link as Vector3).rotated(UPZ, yaw)
		var tgt := pod.lerp(tgt0, reach)
		var nodes := R.tether(S, Tw, pod, tgt, 0.3 * reach, 0.035, 0, 1300)
		if a.has("pulse") and nodes.size() > 2:
			var pi_ := clampf(float(a.pulse), 0.0, 1.0) * (nodes.size() - 1)
			var pc: Vector3 = (nodes[int(pi_)] as Vector3).lerp(nodes[mini(int(pi_) + 1, nodes.size() - 1)], pi_ - int(pi_))
			K.blob(M.part(S, 1, 0.12), Tw, pc, Vector3(0.12, 0.12, 0.12), K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
			R.burst(S, Tw, pc, 0.28, 1360, 6)
		var e1 := (tgt0 - pod)
		e1.z = 0.0
		e1 = e1.normalized().cross(UPZ)
		var rg := float(a.get("rings", 1.0 if reach >= 1.0 else 0.0))
		if rg > 0.0:
			for i in 2:
				R.arc(S, Tw, tgt, e1, UPZ, (0.38 + 0.16 * i) * rg, 0.0, TAU, 0.03, K.ACID if i == 0 else K.CRYSTAL, 24)
			for i in 4:
				R.glyph(S, Tw, tgt + (e1 * cos(TAU * i / 4.0 + 0.4 + float(a.get("pulse", 0.0)) * 1.2) + UPZ * sin(TAU * i / 4.0 + 0.4 + float(a.get("pulse", 0.0)) * 1.2)) * 0.68 * rg, e1, UPZ, 0.17, i)
			R.ground_ring(S, Tw, Vector3(tgt.x, tgt.y, base.z), 0.65 * rg, 0.04, K.ACID, 0.25, 6, 1330)
		R.ground_ring(S, Tw, base, 0.8, 0.04, K.CRYSTAL, 0.0, 0, 1340)
		if reach < 0.5 or float(a.get("pod", 0.6)) > 0.9:
			R.burst(S, Tw, pod, 0.4, 1350)
	# ---- regrow: kneels, skin glows and knits (venom veins, rings of knitting light rising, motes)
	if a.has("regrow"):
		var rg := float(a.regrow)
		R.veins(S, r, SP, rg)
		var c := base + fwd * 0.05 * k
		for i in 4:
			var z := (0.35 + 0.42 * i) * k
			if i < int(ceil(rg * 4.0)):   # the rings of knitting light rise one by one
				R.arc(S, Tw, c + Vector3(0, 0, z), fwd, sdv, (0.75 - 0.08 * i) * k, 0.4 * i + rg, 0.4 * i + rg + PI * 1.4, 0.022, K.ACID if i % 2 else K.CRYSTAL, 20)
		var mp := M.part(S, 1, 0.09)
		for i in (int(16 * rg) if K.FX else 0):   # motes (effect pass)
			var an := TAU * H.rnd(1400 + i)
			var rr := (0.4 + 0.5 * H.rnd(1420 + i)) * k
			var p := c + Vector3(cos(an) * rr, sin(an) * rr, (0.3 + 1.9 * H.rnd(1440 + i)) * k)
			H.shard_n(mp, Tw, p, Vector3(cos(an), sin(an), 0), UPZ, H.blade(0.05, 0.13, 0.0, 1460 + i), 0.01, K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})
		R.ground_ring(S, Tw, c, (0.6 + 0.4 * rg) * k, 0.045, K.ACID, 0.0, 10, 1480)
	# ---- venom bite
	if a.has("bite") and K.FX:
		_spray(S, Tw, r.mouth, (fwd + Vector3(0, 0, -0.25)).normalized(), 1.0 * k, 1500)
	return r


## A row of seed-pod gourds (glass-lit, bone-capped) hung on the cord belt at the left hip.
static func gourds(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var pt := M.part(S, 1, 0.05)
	for i in 3:
		var a := -PI * 0.5 - 0.35 + 0.35 * i
		var top := M.wm(r.T, K.torso_pt(k, bu, 0.13, a, 1.36))
		var c := top + Vector3(0, 0, -(0.13 + 0.03 * i) * k)
		M.dline(pt, Tw, top, c, K.LEATHER)
		K.blob(pt, Tw, c, Vector3(0.05, 0.05, 0.075) * k, K.rp(K.GREEN_D), 0.0, -PI * 0.5, 0.0, 8)
		H.shard_n(pt, Tw, c + Vector3(0, 0, -0.06 * k), R.outw(r.T, k, bu, 0.13, a), UPZ, H.blade(0.05 * k, 0.07 * k, 0.0, 1600 + i), 0.01 * k, K.rp(K.ACID), {"glass": true})
		K.cone(pt, Tw, c + Vector3(0, 0, 0.06 * k), c + Vector3(0, 0, 0.11 * k), 0.03 * k, K.rp(K.BONE), 5)


## The living staff: grip g, shaft along d (lo below the grip, hi above, body-scale k). Two twisted root strands with
## acid sap veins, thorns, bone-bead bindings, a bronze serpent coil, a fang ferrule and the seed pod in a cradle of
## four bone petals. Returns pod / butt / top (world).
static func staff(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, k: float, glow := 0.6, lo := 1.05, hi := 1.45) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	var e1 := d.cross(UPZ if absf(d.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(d).normalized()
	var a := g - d * lo * k
	var b := g + d * hi * k
	var L := a.distance_to(b)
	for s in 2:   # two twisted living strands
		var nodes: Array = []
		var radii: Array = []
		var n := 18
		for i in n + 1:
			var t := float(i) / n
			var tw := t * 13.0 + s * PI
			var rr := 0.022 * k * (1.0 + 0.4 * absf(sin(t * 7.0 + s)))
			nodes.append(a.lerp(b, t) + (e1 * cos(tw) + e2 * sin(tw)) * 0.024 * k)
			radii.append(Vector2(rr, rr * 0.9) * (1.15 - 0.3 * t))
		K.tube(pt, Tw, nodes, radii, e2, func(t, a2): return K.rp(WOOD_L) if fposmod(a2 * 0.9 + t * 11.0, 1.0) < 0.2 else K.rp(WOOD), 6, 2)
	# acid sap vein winding up the shaft (glass)
	var vn: Array = []
	var vr: Array = []
	for i in 25:
		var t := 0.1 + 0.85 * float(i) / 24.0
		var tw := t * 9.0 + 1.0
		vn.append(a.lerp(b, t) + (e1 * cos(tw) + e2 * sin(tw)) * 0.045 * k)
		vr.append(Vector2(0.006, 0.006) * k)
	K.tube(pt, Tw, vn, vr, e2, func(_t, _a): return K.rp(K.ACID), 4, 1, {"glass": true, "caps": false})
	# thorns (@2x: speckle at 1x)
	for i in (9 if K.HD else 0):
		var t := 0.12 + 0.08 * i
		var an := i * 2.3
		var rd := e1 * cos(an) + e2 * sin(an)
		var p := a.lerp(b, t) + rd * 0.04 * k
		H.spike(pt, Tw, p, p + (rd + d * 0.5).normalized() * 0.09 * k, 0.014 * k, K.rp(K.BONE_Y))
	# bone-bead bindings at the grip and under the cradle, a bronze serpent coil between
	for zc: float in ([lo / (lo + hi) - 0.06, lo / (lo + hi) + 0.06, 0.9] if K.HD else []):
		for j in 8:
			var an := TAU * j / 8.0
			K.blob(pt, Tw, a.lerp(b, zc) + (e1 * cos(an) + e2 * sin(an)) * 0.05 * k, Vector3(0.02, 0.02, 0.02) * k, K.rp(K.BONE if j % 2 else K.BONE_S), 0.0, 0.0, 0.0, 5)
	var cn: Array = []
	var cr: Array = []
	for i in 29:
		var t := float(i) / 28.0
		var an := t * TAU * 3.0
		cn.append(a.lerp(b, lerpf(0.66, 0.84, t)) + (e1 * cos(an) + e2 * sin(an)) * 0.055 * k)
		cr.append(Vector2(0.016, 0.016) * k * (1.0 - 0.5 * t))
	K.tube(pt, Tw, cn, cr, d, func(_t, _a): return K.rp(K.BRONZE_L), 5, 1)
	H.shard_n(pt, Tw, cn[0] - d * 0.03 * k, e1, -d, H.blade(0.04 * k, 0.08 * k, 0.0, 1700), 0.018 * k, K.rp(K.BRONZE_L))   # coil's head
	K.cone(pt, Tw, a + d * 0.04 * k, a - d * 0.16 * k, 0.04 * k, K.rp(K.BRONZE), 6)   # fang ferrule
	# cradle of four bone petals curving up and out round the pod
	var pc := b + d * 0.16 * k
	for j in 4:
		var an := TAU * j / 4.0 + 0.4
		var rd := e1 * cos(an) + e2 * sin(an)
		var p0 := b + rd * 0.03 * k
		var p1 := b + d * 0.14 * k + rd * 0.12 * k
		var p2 := b + d * 0.3 * k + rd * 0.07 * k
		H.shard_n(pt, Tw, p0.lerp(p1, 0.5), rd, p1 - p0, H.blade(0.07 * k, p0.distance_to(p1) * 1.1, 0.0, 1710 + j), 0.012 * k, K.rp(K.BONE))
		H.shard_n(pt, Tw, p1.lerp(p2, 0.5), rd - d * 0.4, p2 - p1, H.blade(0.06 * k, p1.distance_to(p2) * 1.2, 0.6, 1720 + j), 0.012 * k, K.rp(K.BONE_Y))
	# the seed pod: a faceted glass pod, brighter with use
	var py := atan2(d.y, d.x)
	var pp := asin(clampf(d.z, -1.0, 1.0))
	K.blob(pt, Tw, pc, Vector3(0.12, 0.08, 0.08) * k, K.rp(K.GREEN_D), py, pp, 0.0, 6)
	for j in 6:
		var an := TAU * j / 6.0
		var rd := e1 * cos(an) + e2 * sin(an)
		H.shard_n(pt, Tw, pc + rd * 0.075 * k, rd, d, H.blade(0.06 * k, 0.2 * k, 0.0, 1730 + j), 0.012 * k, K.rp(K.CRYSTAL if j % 2 else K.ACID), {"glass": glow > 0.2})
	if glow > 0.7:
		R.burst(S, Tw, pc + d * 0.05 * k, 0.3 * glow, 1740, 7)
	return {"pod": pc + d * 0.12 * k, "butt": a - d * 0.16 * k, "top": b, "len": L}


static func _spray(S: Array, Tw: Dictionary, p0: Vector3, dir: Vector3, L: float, seed: int) -> void:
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
	for i in 3:
		var p := p0 + e1 * (float(i) - 1.0) * 0.05
		K.tube(sp, Tw, [p, p + Vector3(0, 0, -0.12), p + Vector3(0.02, 0, -0.24 - 0.06 * i)], [Vector2(0.01, 0.01), Vector2(0.006, 0.006), Vector2(0.012, 0.012)], Vector3(1, 0, 0),
			func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
	R.burst(S, Tw, p0 + dir * L, 0.45, seed + 90)


## M4 sprite sets (shot-list ids). The approved concept poses are the key frames; motion is built round them: the hood
## flares in every wind-up, the robe swings with the gait, the pod brightens with use and dies with the body.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # leaning on the planted staff: breathing, the hood breathes, tongue flick, the pod pulses
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(R.with(nt, {"bob": 0.015 * sin(t), "flare": 0.3 + 0.07 * sin(t), "tongue": [0.2, 0.9, 0.3, 0.0][j], "hy": 0.1 * sin(t),
			"tail": 0.3 * sin(t), "pod": 0.55 + 0.15 * sin(t), "la": [0.3 + 0.05 * sin(t), 0.35, 0.9]}))
	var walk: Array = []   # gait loop; the staff is carried and swings with the stride, free arm swings, tail counter-sways
	var wk := R.without(nt, ["plant"])
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(R.with(wk, {"ph": j / 8.0, "stride": 0.9, "bob": 0.035 * cos(2.0 * t), "lean": 0.12, "tail": 0.5 * sin(t), "hy": 0.06 * sin(t),
			"flare": 0.3, "tongue": 0.5 if j == 5 else 0.0, "la": [0.3 - 0.35 * sin(t), 0.35, 0.9], "ra": [0.5 + 0.2 * sin(t), 0.28, 0.85],
			"sd": Vector3(0.15 + 0.2 * sin(t), 0.08, 1.0)}))
	# sap lash: hood flares, the staff is swung back over the shoulder (wind-up), whips forward; the sap whip cracks out
	# of the pod, reaches full length and spatters, recoils, recover
	var sl: Dictionary = P.sap_lash
	var wind := R.with(wk, {"flare": 1.0, "jaw": 0.45, "crouch": 0.3, "lean": -0.08, "twist": 0.35, "hp": -0.1, "ra": [2.5, 0.35, 0.45], "la": [0.4, 0.5, 0.8],
		"sd": Vector3(-0.7, 0.1, 1.0), "pod": 1.0, "tail": 0.35})
	var atk: Array = [R.with(wk, {"flare": 0.7, "jaw": 0.2, "crouch": 0.2, "pod": 0.8, "ra": [1.2, 0.3, 0.8], "sd": Vector3(-0.2, 0.05, 1.0)}), wind,
		R.with(R.mix(wind, sl, 0.6), {"lash": 0.45, "crack": 0.0}), R.with(sl, {"lash": 1.0}),
		R.with(sl, {"lash": 0.7, "crack": 0.4, "lean": 0.3, "crouch": 0.42, "jaw": 0.5, "sd": Vector3(0.9, -0.15, 0.2)}), R.without(R.mix(sl, nt, 0.6), ["lash"])]
	atk[5]["flare"] = 0.6
	atk[5]["pod"] = 0.7
	# relink: raises the staff, plants it, the pod blazes; the venom-light tether reaches out to the link marker, the
	# glyph rings bind, a pulse of light runs down the tether, then a second; holds the link
	var rl: Dictionary = R.with(P.relink, {"link": Vector3(1.9, -0.7, 1.0)})   # in-cell link marker (concept: 4.6 m off-panel)
	var raise := R.with(R.without(rl, ["link", "plant"]), {"sd": Vector3(0.3, 0.0, 1.0), "ra": [1.6, 0.15, 0.6], "crouch": 0.1, "lean": -0.15, "pod": 0.9, "tongue": 0.3})
	var relink: Array = [R.mix(R.without(nt, ["plant"]), raise, 0.6), raise, R.with(rl, {"reach": 0.12, "pod": 1.0}), R.with(rl, {"reach": 0.5}),
		R.with(rl, {"reach": 1.0, "rings": 0.6, "pulse": 0.15}), R.with(rl, {"rings": 1.0, "pulse": 0.5, "tongue": 0.3}),
		R.with(rl, {"rings": 1.0, "pulse": 0.88, "jaw": 0.5}), R.with(rl, {"rings": 1.0, "pulse": 0.3, "flare": 0.65, "tongue": 0.7})]
	# regrow: kneels on the planted staff; venom veins knit over the skin, the rings of knitting light rise; holds
	var rg: Dictionary = P.regrow
	var regrow: Array = [R.with(R.mix(nt, rg, 0.4), {"regrow": 0.25}), R.with(R.mix(nt, rg, 0.75), {"regrow": 0.5}), R.with(rg, {"regrow": 0.8}), rg.duplicate()]
	# death: knees buckle, sags onto its knees and slumps forward into a heap; the staff falls, pod and eyes die
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var e := 1.0 - pow(1.0 - t, 2.0)
		death.append(R.with(wk, {"crouch": minf(1.0, t * 1.6), "kneel": e, "fall": 0.3 * e, "fall_dir": -1.0, "glow": 1.0 - t, "pod": 0.6 * (1.0 - t),
			"flare": 0.5 * (1.0 - t), "hp": 0.1 + 0.85 * e, "lean": 0.05 - 0.12 * e, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t),
			"tail": 0.4 * t, "ra": [0.45 + 0.5 * e, 0.28 + 0.2 * e, 0.75 - 0.5 * e], "la": [0.3 + 0.7 * e, 0.35 + 0.15 * e, 0.9 - 0.6 * e],
			"sd": Vector3(0.15, 0.08, 1.0).lerp(Vector3(1.0, 0.6, 0.12), e).normalized()}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"sap_lash": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"relink": {"kind": "signature", "fps": 8, "loop": false, "frames": relink},
		"regrow": {"kind": "defense", "fps": 8, "loop": false, "frames": regrow},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.3, "tongue": 0.6, "lean": 0.05, "crouch": 0.15, "hp": 0.1, "ra": [0.45, 0.28, 0.75], "la": [0.3, 0.35, 0.9], "sd": Vector3(0.15, 0.08, 1.0), "plant": true},
		"sap_lash": {"flare": 0.9, "jaw": 0.7, "lean": 0.25, "crouch": 0.35, "ph": 0.3, "stride": 1.1, "twist": -0.3,
			"ra": [1.5, 0.3, 0.1], "la": [0.2, 0.6, 0.8], "sd": Vector3(0.9, -0.15, 0.55), "lash": 1.0, "pod": 1.0},
		"venom_bite": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.15, "crouch": 0.35, "ph": 0.35, "stride": 1.2,
			"ra": [0.3, 0.35, 0.6], "la": [-0.2, 0.55, 0.7], "sd": Vector3(0.25, 0.15, 1.0), "bite": true},
		"relink": {"flare": 0.8, "jaw": 0.4, "tongue": 1.0, "lean": -0.1, "crouch": 0.25, "hp": -0.15, "ra": [0.75, 0.1, 0.9], "la": [0.85, -0.15, 1.0],
			"sd": Vector3(0.18, 0.0, 1.0), "plant": true, "pod": 1.0, "link": Vector3(1.6, -4.3, 1.4)},
		"regrow": {"flare": 0.2, "lean": 0.2, "crouch": 0.5, "kneel": 1.0, "hp": 0.25, "ra": [0.6, 0.12, 0.8], "la": [0.4, 0.3, 1.2],
			"sd": Vector3(0.25, 0.0, 1.0), "plant": true, "pod": 1.0, "regrow": 1.0},
	}


static func kit() -> Dictionary:
	return {
		"staff": func(S: Array) -> void:
			staff(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.2), Vector3(0, 0, 1), 3.2 / 2.8, 1.0, 1.05, 1.45),
	}
