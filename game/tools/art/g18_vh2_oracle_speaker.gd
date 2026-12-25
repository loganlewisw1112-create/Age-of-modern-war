extends RefCounted
## G18 Vhessar v2, Oracle-speaker (builder b5-robes). Hierarch-caste speaker to the machine minds, 3.2 m. SPEC_v2 row:
## "Speaks to the machine minds. Dark robe and torn mantle. A crystal mind-shard is grown into its palm, and its eyes
## glow. Script bolt; AI link (a venom-light tether boosts a machine); veil." Q1 A apex predator, Q2 A ~3.2 m (elite
## caste), Q3 A machine minds (mind-core crystal glass), Q4 dark robe + torn mantle, Q10 A huge hood, veiled, NO horns.
## Script light is abstract venom-light glyph marks (ORCH direction): no cuneiform, no letters.
## v1 sets kept: idle, walk, script_bolt, ai_link, veil, death; the sheet adds venom_bite (Q11 A).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const R = preload("res://tools/art/g18_vh2_robes_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Oracle-speaker"
const SIZE_M := 3.27
const CELL := Vector2i(156, 88)
const PIV := Vector2(78, 64)
const SP := {"h": 3.6, "bulk": 1.05, "hood_w": 1.75, "hood_h": 1.15, "tail": 1.15, "hunch": 0.2, "head_k": 1.3, "bands": 7.0}
const UPZ := Vector3(0, 0, 1)


## a: predator pose keys + orbit (glyph rings round the shard hand 0..1), bolt (script bolt 0..1), link (AI-link target,
## body-yaw frame), veil (glyph dome 0..1), bite, shard (mind-shard scale).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sdv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	R.robe_body(S, r, SP, {"v": 0.45, "z1": 0.82})
	R.skirt(S, r, SP, Tw, base, {"hem": 0.36, "hem_in": 0.2, "seed": 2910, "flare": 0.32, "ph": float(a.get("ph", -1.0)), "stride": float(a.get("stride", 0.9))})
	R.mantle(S, r, SP, Tw, base, 5600, {"back_drop": 0.55, "front_z": 0.4})
	R.stole(S, r, SP, Tw, base, {"hem": 0.45, "back_hem": 0.6})
	R.cords(S, r, SP, Tw, {"strings": [PI * 0.5 + 0.1, -PI * 0.5 - 0.1, 0.7, -0.7]})
	pectoral(S, r, SP, Tw, float(a.get("glow", 1.0)))
	R.claws(S, r, 0.24)
	R.armlets(S, r, SP)
	R.eyes(S, r, SP, float(a.get("glow", 1.0)))
	R.hood_veil(S, r, SP, a, Tw)
	R.cowl(S, r, SP, Tw, {"front": 0.07, "peak": 0.08, "tail": 0.35, "veil": true, "wide": 1.05})
	var tip := R.mind_shard(S, r, "Tel", float(a.get("shard", 1.0)))
	r["shard"] = tip
	# ---- glyph rings orbiting the mind-shard hand (idle and AI link)
	var orb := float(a.get("orbit", 0.0))
	if orb > 0.0:
		var hd := (tip - (M.wm(r.Tel, Vector3.ZERO))).normalized()
		var e1 := hd.cross(UPZ).normalized()
		if e1.length() < 0.1:
			e1 = sdv
		var e2 := e1.cross(hd).normalized()
		var ro := float(a.get("orot", 0.0))   # M4: the rings turn (counter-rotating) through the idle and the link
		R.glyph_ring(S, Tw, tip, e1, e2, 0.28 * orb, 5, 0.09, 0.3 + ro)
		R.glyph_ring(S, Tw, tip - hd * 0.08, (e1 + e2 * 0.6).normalized(), hd, 0.4 * orb, 6, 0.1, 1.1 - ro * 0.8, K.CRYSTAL)
	# ---- script bolt: a bolt of venom light wound with glyph marks, impact burst
	if a.has("bolt") and K.FX:   # the bolt is light: effect pass. M4: drawn 3.6 m (concept 5.5 m), see unit doc
		var L := 3.6 * float(a.bolt)
		var dir := (fwd + Vector3(0, 0, -0.06)).normalized()
		var p1 := tip + dir * L
		var bp := M.part(S, 1, 0.1)
		var spent := bool(a.get("spent", false))
		if not spent:
			K.tube(bp, Tw, [tip, tip.lerp(p1, 0.5), p1], [Vector2(0.06, 0.06), Vector2(0.05, 0.05), Vector2(0.03, 0.03)], UPZ, func(_t, _a): return K.rp(K.CRYSTAL), 8, 2, {"glass": true})
		var e1 := dir.cross(UPZ).normalized()
		var e2 := e1.cross(dir).normalized()
		for i in (0 if spent else 7):   # glyph marks spiralling along the bolt
			var t := 0.12 + 0.12 * i
			var an := t * 14.0
			var c := tip.lerp(p1, t) + (e1 * cos(an) + e2 * sin(an)) * 0.2
			R.glyph(S, Tw, c, dir, (e1 * cos(an) + e2 * sin(an)), 0.18 - 0.01 * i, i)
		for i in (0 if spent else 3):
			R.arc(S, Tw, tip.lerp(p1, 0.15 + 0.3 * i), e1, e2, 0.22 - 0.04 * i, 0.0, TAU, 0.018, K.ACID, 18)
		if float(a.bolt) >= 0.99:
			R.burst(S, Tw, p1, 0.5 if spent else 0.8, 5700, 11)
			R.glyph_ring(S, Tw, p1, e1, e2, 0.75 if spent else 0.5, 4, 0.16, 0.5 + (0.6 if spent else 0.0))
	# ---- AI link: a venom-light tether runs to a machine and boosts it; glyph rings settle on the far end
	# M4: the tether ends on an in-cell link marker (glyph rings ~2 m out) standing for the machine; the game draws the
	# real line to the target (ORCH default, builder). reach 0..1 grows it out, pulse 0..1 runs a bead along it.
	if a.has("link") and K.FX:
		var reach := float(a.get("reach", 1.0))
		var tgt0: Vector3 = base + (a.link as Vector3).rotated(UPZ, yaw)
		var tgt := tip.lerp(tgt0, reach)
		var nodes := R.tether(S, Tw, tip, tgt, 0.2 * reach, 0.04, 0, 5800)
		if a.has("pulse") and nodes.size() > 2:
			var pi_ := clampf(float(a.pulse), 0.0, 1.0) * (nodes.size() - 1)
			var pc: Vector3 = (nodes[int(pi_)] as Vector3).lerp(nodes[mini(int(pi_) + 1, nodes.size() - 1)], pi_ - int(pi_))
			K.blob(M.part(S, 1, 0.12), Tw, pc, Vector3(0.13, 0.13, 0.13), K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
			R.burst(S, Tw, pc, 0.3, 5860, 6)
		var e1 := (tgt0 - tip)
		e1.z = 0.0
		e1 = e1.normalized().cross(UPZ)
		var rg := float(a.get("rings", 1.0 if reach >= 1.0 else 0.0))
		if rg > 0.0:
			var ro := float(a.get("orot", 0.0))
			R.glyph_ring(S, Tw, tgt, e1, UPZ, 0.42 * rg, 6, 0.14, 0.2 + ro)
			R.glyph_ring(S, Tw, tgt, e1, (tgt0 - tip).normalized().cross(e1).normalized() * -1.0, 0.6 * rg, 8, 0.11, 0.6 - ro, K.CRYSTAL)
			R.ground_ring(S, Tw, Vector3(tgt.x, tgt.y, base.z), 0.75 * rg, 0.045, K.ACID, 0.22, 8, 5830)
		R.ground_ring(S, Tw, base, 0.95, 0.04, K.CRYSTAL, 0.0, 0, 5840)
		R.burst(S, Tw, tip, 0.35, 5850, 7)
	# ---- veil: crouches behind a dome of glyph light (meridians, rings, glyph marks, ground ring)
	if a.has("veil"):
		var vl := float(a.veil)
		var c := base + fwd * 0.1 * k
		var RR := 1.6 * k * vl
		for i in 6:
			var an := PI * i / 6.0
			var e1 := fwd * cos(an) + sdv * sin(an)
			R.arc(S, Tw, c, e1, UPZ, RR, 0.0, PI, 0.022, K.ACID if i % 2 else K.CRYSTAL, 24)
		for i in 3:
			var el := 0.35 + 0.42 * i
			R.arc(S, Tw, c + Vector3(0, 0, sin(el) * RR), fwd, sdv, cos(el) * RR, 0.0, TAU, 0.018, K.CRYSTAL if i % 2 else K.ACID, 28)
		var n := 22
		for i in n:
			var an := TAU * H.rnd(5900 + i)
			var el := lerpf(0.15, 1.25, H.rnd(5930 + i))
			var dr := Vector3(cos(an) * cos(el), sin(an) * cos(el), sin(el)).rotated(UPZ, yaw)
			var tg := Vector3(-sin(an), cos(an), 0.0).rotated(UPZ, yaw)
			R.glyph(S, Tw, c + dr * RR * 1.01, tg, dr.cross(tg).normalized() * -1.0, 0.2, i)
		R.ground_ring(S, Tw, c, RR * 1.02, 0.05, K.ACID, 0.0, 12, 5960)
		R.ground_ring(S, Tw, c, RR * 0.6, 0.03, K.CRYSTAL, 0.3, 0, 5970)
	if a.has("bite") and K.FX:
		_spray(S, Tw, r.mouth, (fwd + Vector3(0, 0, -0.25)).normalized(), 1.0 * k, 6000)
	return r


## Carved bone pectoral on a bronze chain: a large notched bone plaque with incised glowing glyph marks (abstract).
static func pectoral(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, g := 1.0) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.06)
	var c := K.torso_pt(k, bu, 0.6, PI, 1.32)
	var nrm := (K.torso_pt(k, bu, 0.6, PI, 1.8) - K.torso_pt(k, bu, 0.6, PI, 1.0)).normalized()
	var o: Array = [Vector2(-0.16, 0.1), Vector2(-0.05, 0.13), Vector2(0.0, 0.1), Vector2(0.05, 0.13), Vector2(0.16, 0.1), Vector2(0.13, -0.04), Vector2(0.0, -0.17), Vector2(-0.13, -0.04)]
	var os: Array = []
	for q: Vector2 in o:
		os.append(q * k)
	H.shard_n(pt, Tb, c, nrm, UPZ, os, 0.03 * k, K.rp(K.BONE_Y))
	var os2: Array = []
	for q: Vector2 in o:
		os2.append(q * k * 1.14)
	H.shard_n(pt, Tb, c - nrm * 0.015 * k, nrm, UPZ, os2, 0.015 * k, K.rp(K.BRONZE))
	var e1 := Vector3(0, 1, 0)
	var e2 := nrm.cross(e1).normalized() * -1.0
	R.glyph(S, Tb, c + nrm * 0.035 * k, e1, e2, 0.11 * k, 3, K.ACID if g > 0.3 else K.ACID_D)
	for s: float in [-1.0, 1.0]:   # chain up round the neck
		H.chain(pt, Tb, c + Vector3(0, s * 0.14 * k, 0.09 * k), K.torso_pt(k, bu, 0.92, PI + s * 1.1, 1.1), 0.02, 0.022 * k, K.rp(K.BRONZE))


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


## M4 sprite sets (shot-list ids). The approved concept poses are the key frames; motion is built round them: the huge
## veiled hood flares in every wind-up, the glyph rings turn round the shard hand, the robe swings with the gait, the
## eyes and glyph light die with the body.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # breathing, the hood breathes, tongue flick, the glyph rings turn round the raised shard hand
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(R.with(nt, {"bob": 0.015 * sin(t), "flare": 0.75 + 0.06 * sin(t), "tongue": [0.2, 0.8, 0.3, 0.0][j], "hy": 0.08 * sin(t),
			"tail": 0.3 * sin(t), "orot": j * TAU / 20.0, "la": [0.95 + 0.04 * sin(t), 0.35, 1.5]}))
	var walk: Array = []   # gait loop; the shard hand stays raised with the rings turning, the other arm swings
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(R.with(nt, {"ph": j / 8.0, "stride": 0.85, "bob": 0.035 * cos(2.0 * t), "lean": 0.1, "tail": 0.5 * sin(t), "hy": 0.05 * sin(t),
			"flare": 0.75, "tongue": 0.5 if j == 5 else 0.0, "orbit": 0.85, "orot": j * TAU / 40.0, "ra": [0.25 - 0.35 * sin(t), 0.3, 0.5],
			"la": [0.95 + 0.06 * sin(t), 0.35, 1.5]}))
	# script bolt: hood flares, the shard hand is drawn back with the rings blazing (wind-up), thrust; the bolt of glyph
	# light shoots out and bursts; the burst spreads and fades; recover
	var sb: Dictionary = P.script_bolt
	var wind := R.with(nt, {"flare": 1.0, "jaw": 0.4, "crouch": 0.28, "lean": -0.1, "twist": -0.3, "hp": -0.1, "la": [0.3, 0.45, 2.0], "orbit": 1.4, "shard": 1.35, "tail": 0.3})
	var atk: Array = [R.with(nt, {"flare": 0.85, "jaw": 0.2, "crouch": 0.2, "orbit": 1.1}), wind, R.with(R.mix(wind, sb, 0.7), {"bolt": 0.45, "orbit": 0.0}),
		R.with(sb, {"bolt": 1.0}), R.with(sb, {"bolt": 1.0, "spent": true, "lean": 0.25, "crouch": 0.35, "jaw": 0.4}), R.without(R.mix(sb, nt, 0.6), ["bolt"])]
	# AI link: rears, the hand rises and the glyph rings expand; the tether reaches out to the link marker, the rings
	# settle on it, a pulse of light runs down the tether, then a second; holds the link
	var al: Dictionary = R.with(P.ai_link, {"link": Vector3(2.0, -0.8, 1.2)})   # in-cell link marker (concept: ~5 m off-panel)
	var rise := R.with(R.without(al, ["link"]), {"orbit": 1.15, "tongue": 0.3})
	var link: Array = [R.with(R.mix(nt, rise, 0.5), {"orot": 0.3}), R.with(rise, {"orbit": 1.6, "orot": 0.6}), R.with(al, {"reach": 0.15, "orot": 0.9}), R.with(al, {"reach": 0.55, "orot": 1.2}),
		R.with(al, {"reach": 1.0, "rings": 0.6, "pulse": 0.15, "orot": 1.5}), R.with(al, {"rings": 1.0, "pulse": 0.5, "orot": 1.8, "tongue": 0.3}),
		R.with(al, {"rings": 1.0, "pulse": 0.88, "orot": 2.1, "jaw": 0.5}), R.with(al, {"rings": 1.0, "pulse": 0.3, "orot": 2.4, "flare": 0.9, "tongue": 0.7})]
	# veil: crouches while the dome of glyph light rises round it; holds
	var vl: Dictionary = P.veil
	var veil: Array = [R.with(R.mix(nt, vl, 0.4), {"veil": 0.3, "orbit": 0.6}), R.with(R.mix(nt, vl, 0.75), {"veil": 0.6, "orbit": 0.3}), R.with(vl, {"veil": 0.85}), vl.duplicate()]
	# death: knees buckle, sags onto its knees and slumps forward into a heap under the hood; the rings scatter and die
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var e := 1.0 - pow(1.0 - t, 2.0)
		death.append(R.with(nt, {"crouch": minf(1.0, t * 1.6), "kneel": e, "fall": 0.3 * e, "fall_dir": -1.0, "glow": 1.0 - t, "orbit": maxf(0.0, 1.0 - t * 2.5) * (1.0 + t),
			"flare": 0.75 * (1.0 - t), "hp": 0.1 + 0.85 * e, "lean": 0.05 - 0.12 * e, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t),
			"tail": 0.4 * t, "ra": [0.25 + 0.6 * e, 0.3 + 0.2 * e, 0.5 - 0.3 * e], "la": [0.95 - 0.1 * e, 0.35 + 0.15 * e, 1.5 - 1.2 * e]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"script_bolt": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"ai_link": {"kind": "signature", "fps": 8, "loop": false, "frames": link},
		"veil": {"kind": "defense", "fps": 8, "loop": false, "frames": veil},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.75, "tongue": 0.5, "lean": 0.0, "crouch": 0.12, "hp": 0.05, "ra": [0.25, 0.3, 0.5], "la": [0.95, 0.35, 1.5], "orbit": 1.0, "shard": 1.25},
		"script_bolt": {"flare": 1.0, "jaw": 0.6, "lean": 0.2, "crouch": 0.3, "ph": 0.3, "stride": 1.0, "twist": 0.3, "hp": -0.05,
			"ra": [0.4, 0.6, 0.9], "la": [1.55, 0.05, 0.05], "bolt": 1.0, "shard": 1.2},
		"venom_bite": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.15, "crouch": 0.35, "ph": 0.35, "stride": 1.2,
			"ra": [-0.3, 0.6, 0.8], "la": [0.4, 0.5, 1.2], "bite": true},
		"ai_link": {"flare": 1.0, "jaw": 0.3, "tongue": 1.0, "lean": -0.2, "crouch": 0.1, "hp": -0.25, "ra": [2.2, 0.5, 0.4], "la": [2.0, 0.35, 0.3],
			"orbit": 1.3, "shard": 1.3, "link": Vector3(2.2, -4.4, 1.6)},
		"veil": {"flare": 0.9, "jaw": 0.35, "lean": 0.25, "crouch": 0.55, "hp": 0.1, "ra": [1.4, 0.2, 1.3], "la": [1.5, 0.25, 1.2], "veil": 1.0},
	}


static func kit() -> Dictionary:
	return {
		"shard_hand": func(S: Array) -> void:
			shard_hand_kit(S),
	}


## Kit close-up: the left forearm and hand alone (the kit body's left-arm parts) with claws, armlets and the mind-shard.
static func shard_hand_kit(S: Array) -> void:
	var S0: Array = []
	var r0 := K.predator(S0, M.pose(Vector2.ZERO, 0.0), SP, poses()["neutral"])
	var off: Vector3 = Vector3(0, 0, 1.0) - (r0.lh as Vector3)   # the shard hand sits at (0, 0, 1.0)
	var S2: Array = []
	var r2 := K.predator(S2, M.pose(Vector2.ZERO, 0.0, off), SP, poses()["neutral"])
	var arm = null
	for p2 in S2:   # the left arm is the LAST part with bias -0.02 (the hood, built earlier, shares the bias)
		if absf(float(p2.bias) + 0.02) < 0.001:
			arm = p2
	if arm != null:
		S.append(arm)
	R.claws(S, r2, 0.24)
	R.armlets(S, r2, SP)
	R.mind_shard(S, r2, "Tel", 1.25)
