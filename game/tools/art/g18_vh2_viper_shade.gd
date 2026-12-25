extends RefCounted
## G18 Vhessar v2 M8, Viper Shade (builder b9): the Viper caste's agile assassin for deep infiltration and exfiltration.
## Owner M8 interview: WQ0 ("one an agile assasin for deep infil/exfil"), WQ1 a + b + c (special-forces power armour,
## hunter camo / stealth cloak + bone blades, bronze-black war-guard finish), WQ2 (armoured blade-hood, NO horns; "some of
## them actually need advanced guns"), WQ3 (a bone blade for every warrior). Owner 03:32: "the guns could be wayyyy better
## designed" -> the MK3 needle pistol (VL.needle_pistol3). Shot list: suppressed needle pistol, twin bone blades, stealth
## cloak, grapple line; 2.9 m, slimmer and faster than the others. Body: shared predator kit (Q1 Q2 Q9), read-only.
## HORN RULE (the Saboteur was rejected 4x for a knife or arm upright by the head): the blades ride in a REVERSE grip
## (they lie back along the forearms), the second blade sheathes across the lower back, the pistol holsters on the thigh,
## no hand is raised above the shoulders, and the grapple fires forward at <= 25 degrees from an outward-swung arm.
## s12c (r8g F1): in the sprite sets the launcher arm is held low and level and the line is fired forward at a shallow
## angle (11-22 deg climb), its plan direction midway between facing rows, so it never stands upright over the hood.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const NAME := "Viper Shade"
const SIZE_M := 2.9
const CELL := Vector2i(136, 112)   # s12: was 96 x 86, pivot (46, 60); the needle bolt (needle_shot 3) and the grapple hook / line (grapple_exfil 0, 3-5, 7) clipped the cell border (verify)
const PIV := Vector2(68, 80)

const SPRITE_CANVAS := Vector2i(96, 64)
## predator params: slim and long-tailed; hood_w / hood_h hide the kit hood (the blade-hood vh_w x vh_h replaces it)
const SP := {"h": 3.5, "bulk": 0.9, "hood_w": 0.24, "hood_h": 0.3, "vh_w": 1.12, "vh_h": 0.78, "tail": 1.25, "hunch": 0.22, "head_k": 1.22, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)
const PSC := 0.78   # pistol scale


## a: predator pose keys + cd / cdw (pistol: nudge the right forearm line, body-yaw frame), holster (1: pistol on the
## right thigh, both blades drawn), fg_l / fg_r (1: forward grip, blade along the forearm line; 0: reverse grip, blade
## back along the forearm), bd_l / bd_r (extra blade direction nudge, body-yaw frame), air (lift m).
## FX: fire 0..1 (suppressed flash + needle), bolt (needle distance m), arc / arc2 [a0, a1, "h"/"v", radius, height],
## hit (burst at the blade crossing), shimmer 0..1 (stealth-cloak shimmer: glass afterimage trail), dust,
## hook (grapple hook flying d m along the launcher), anchor [x, y, z] (hook set at that body-yaw-frame point, line taut).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var base0: Vector3 = T.pos
	if a.has("air"):
		T = M.pose(T.o, float(T.yaw), base0 + Vector3(0, 0, float(a.air)))
	var n0 := S.size()
	var r := VL.body(S, T, SP, a, {"wt": 0.85, "seed": 8600})
	if a.has("tail_el"):   # s12 (as s11g Tactician): carry the tail low by pitch (VL.tail_carry), sprite sets only
		r["tail_carry"] = VL.tail_carry(S, n0, r, SP, float(a.tail_el))
	r["n_body"] = S.size()
	var k: float = r.k
	var bu := float(SP.bulk)
	var Tw: Dictionary = r.Tw
	var Tb: Dictionary = r.T
	var yaw := float(T.yaw)
	var gl: float = r.gl
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sv := Vector3(0, 1, 0).rotated(UPZ, yaw)   # body right (+y = right arm side)
	var pidx := {"cloak": S.size()}   # s12: part index map (diagnostics only)
	r["pidx"] = pidx
	# stealth cloak (WQ1 b): long, ragged hunter strips, team band across the back
	VL.cloak(S, r, SP, {"len": 0.5, "side": 0.85, "a0": 1.25, "cols": 10, "seed": 8650, "tear": 0.45})
	# grapple launcher on the left forearm (shot list: grapple line)
	var firing := a.has("hook") or a.has("anchor")
	pidx["launcher"] = S.size()
	var gr := VL.grapple_launcher(S, r.Tel, k, -1.0, 0.0 if firing else 1.0, gl)
	r["grapple"] = gr
	var rh: Vector3 = r.rh
	var lh: Vector3 = r.lh
	var holster := float(a.get("holster", 0.0)) > 0.5
	# suppressed needle pistol MK3 (shot list): in the right claw along the forearm, or holstered on the right thigh
	var pis: Dictionary
	pidx["pistol"] = S.size()
	if not holster:
		var d: Vector3 = r.rf
		if a.has("cd"):
			var cd: Vector3 = a.cd
			d = (d + cd.normalized().rotated(UPZ, yaw) * float(a.get("cdw", 0.6))).normalized()
		if a.has("tilt"):   # s12 (as s11 Tactician `tilt`): lift the muzzle (sprite sets only)
			d = (d + UPZ * float(a.tilt)).normalized()
		pis = VL.needle_pistol3(S, Tw, rh, d, UPZ, k, {"sc": PSC, "glow": gl})
	else:
		var hp := M.wm(Tb, Vector3(0.02 * k, 0.33 * k * bu, (-0.16 + float(a.get("hz", 0.0))) * k))   # s12: hz lifts the holster (sprite sets only)
		var hd := M.wm(Tb, Vector3(0.12 + float(a.get("hx", 0.0)), 0.08, -1.0)) - M.wm(Tb, Vector3.ZERO)   # s12: hx angles the holstered pistol forward (sprite sets only)
		pis = VL.needle_pistol3(S, Tw, hp, hd, -fwd, k, {"sc": PSC, "glow": gl})
		var hpt := M.part(S, 1, 0.03)   # holster strap
		VL.strip(hpt, Tw, hp + hd.normalized() * 0.12 * k + sv * 0.05 * k, hp + hd.normalized() * 0.32 * k + sv * 0.05 * k, sv, 0.06 * k, K.rp(K.LEATHER))
	r["pistol"] = pis
	# twin bone blades (shot list, WQ3): left claw always; right claw when the pistol is holstered, else sheathed across the
	# lower back (blade to the left, edge down)
	pidx["blade_l"] = S.size()
	r["blade_l"] = _blade(S, Tw, lh, r.lf, -sv, yaw, k, float(a.get("fg_l", 0.0)), a.get("bd_l", Vector3.ZERO), gl)
	pidx["blade_r"] = S.size()
	if holster:
		r["blade_r"] = _blade(S, Tw, rh, r.rf, sv, yaw, k, float(a.get("fg_r", 0.0)), a.get("bd_r", Vector3.ZERO), gl)
	else:
		var sg := M.wm(Tb, K.torso_pt(k, bu, 0.22, 0.25, 1.45))
		r["blade_r"] = VL.bone_blade(S, Tw, sg, (-sv - UPZ * 0.3 - fwd * 0.2).normalized(), -UPZ, k, 0.5, gl)
		var spt := M.part(S, 1, 0.03)   # scabbard straps
		VL.strip(spt, Tw, sg - sv * 0.1 * k, sg - sv * 0.1 * k - UPZ * 0.12 * k, -fwd, 0.04 * k, K.rp(K.LEATHER))
	# ---- FX
	pidx["fx"] = S.size()
	if K.FX:
		if a.has("fire"):
			var mz: Vector3 = pis.muzzle
			var md: Vector3 = pis.dir
			VL.flash(S, Tw, mz, md, 0.16 * float(a.fire), 8700)
			VL.bolt(S, Tw, mz + md * float(a.get("bolt", 0.8)), md, 0.75, 0.022)
		for key in ["arc", "arc2"]:
			if a.has(key):
				var ar: Array = a[key]
				var c := M.wm(Tw, base + Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.2 * k
				var e2 := sv if String(ar[2]) == "h" else UPZ
				for i in 2:
					HL.arc(S, Tw, c + Vector3(0, 0, -0.06 * i), fwd, e2, (float(ar[3]) - 0.12 * i) * k, float(ar[0]), float(ar[1]), 0.03 - 0.01 * i, K.ACID if i == 0 else K.CRYSTAL)
		if a.has("hit"):
			var bl: Dictionary = r.blade_l
			var br: Dictionary = r.blade_r
			var hc: Vector3 = bl.tip
			if holster:
				hc = ((bl.tip as Vector3) + (br.tip as Vector3)) * 0.5
			AL.burst(S, Tw, hc, float(a.hit), 8750)
		if a.has("shimmer"):
			_shimmer(S, Tw, base, fwd, sv, k, float(a.shimmer), float(a.get("lean", 0.0)), float(a.get("shz", 1.0)))   # s12: shz scales the streak heights (sprite sets only)
		if a.has("dust"):
			HL.grit(S, Tw, base, k, float(a.dust), 8790)
		if firing:
			var m0: Vector3 = gr.mouth
			var hk: Vector3
			var hdir: Vector3 = gr.dir
			if a.has("anchor"):
				var av: Vector3 = a.anchor
				hk = base0 + av.rotated(UPZ, yaw)
				hdir = (hk - m0).normalized()
			else:
				hk = m0 + hdir * float(a.hook)
			VL.grapple_line(S, Tw, m0, hk, k, float(a.get("hsag", 0.0 if a.has("anchor") else 0.08)), gl)   # s12c: hsag (line sag in flight, sprite sets only)
			if a.has("hph"):   # s12c: claw ring phase (sprite sets only; r8g F1: no claw upright from behind)
				VL.grapple_hook_ph(M.part(S, 1, 0.05), Tw, hk, hdir, k * 1.5, float(a.get("hopen", 1.0)), float(a.hph))   # hopen: claw spread (sprite sets only)
			else:
				VL.grapple_hook(M.part(S, 1, 0.05), Tw, hk, hdir, k * 1.5, 1.0)
			if not a.has("anchor") and float(a.hook) < 1.2:
				VL.flash(S, Tw, m0, hdir, 0.18, 8795)
	return r


## Bone blade in a claw: reverse grip (fg 0: blade runs back along the forearm, edge out) or forward grip (fg 1).
static func _blade(S: Array, Tw: Dictionary, hand: Vector3, fdir: Vector3, outv: Vector3, yaw: float, k: float, fg: float, nudge, gl: float) -> Dictionary:
	var d: Vector3 = fdir if fg > 0.5 else -fdir
	d = (d + outv * 0.3).normalized()
	if nudge is Vector3 and (nudge as Vector3).length() > 0.01:
		d = (d + (nudge as Vector3).rotated(UPZ, yaw)).normalized()
	var side := (outv - UPZ * 0.4).normalized()
	return VL.bone_blade(S, Tw, hand, d, side, k, 0.55, gl)


## Stealth-cloak shimmer (FX): the cloak breaks into light. Horizontal venom-glass speed streaks peel off the silhouette
## backward (body height only, never upward) and faceted glass glints scatter over the body volume.
static func _shimmer(S: Array, Tw: Dictionary, base: Vector3, fwd: Vector3, sv: Vector3, k: float, amt: float, lean: float, shz := 1.0) -> void:
	var pt := M.part(S, 1, 0.09)
	for i in 12:
		var t := float(i) / 11.0
		var z := (0.45 + 1.55 * t) * k * (1.0 - 0.25 * clampf(lean, 0.0, 1.0)) * shz
		var y := (H.rnd(8800 + i) - 0.5) * 0.6 * k
		var x0 := (0.1 + 0.35 * t * (0.5 + lean) - 0.15 * H.rnd(8820 + i)) * k
		var ln := (0.5 + 0.9 * H.rnd(8840 + i)) * k * amt
		var p0 := base + fwd * x0 + sv * y + UPZ * z
		var nrm := sv if i % 2 == 0 else (sv + UPZ).normalized()
		VL.strip(pt, Tw, p0, p0 - fwd * ln, nrm, (0.025 + 0.03 * H.rnd(8860 + i)) * k, K.rp(K.CRYSTAL if i % 3 else K.ACID), {"glass": true})
	for i in 14:
		var p := base + fwd * (H.rnd(8880 + i) * 0.7 - 0.1) * k + sv * (H.rnd(8900 + i) - 0.5) * 0.7 * k + UPZ * (0.5 + 1.7 * H.rnd(8920 + i)) * k
		var nd := Vector3(H.rnd(8940 + i) - 0.5, H.rnd(8960 + i) - 0.5, 0.3).normalized()
		var g := 0.05 * k * amt * (0.6 + 0.8 * H.rnd(8980 + i))
		H.shard_n(pt, Tw, p, nd, nd.cross(UPZ) + Vector3(0.01, 0.01, 0), [Vector2(-g, 0.0), Vector2(0.0, -g * 1.6), Vector2(g, 0.0), Vector2(0.0, g * 1.6)], 0.004, K.rp(K.CRYSTAL), {"glass": true})


## Concept-sheet poses: turnaround (neutral) and the five key sets. No hand above the shoulders anywhere (horn rule).
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.45, "tongue": 0.7, "lean": 0.18, "crouch": 0.3, "hp": 0.1, "twist": 0.15, "hy": -0.12,
			"ra": [0.4, -0.2, 1.0], "cd": Vector3(1, 0.05, -0.3), "cdw": 0.5, "la": [0.5, -0.4, 1.45]},
		"needle_shot": {"flare": 0.8, "jaw": 0.35, "tongue": 0.0, "lean": 0.2, "crouch": 0.35, "twist": -0.35, "hy": 0.3, "hp": 0.05, "ph": 0.3, "stride": 0.9,
			"ra": [1.55, -0.15, 0.08], "la": [0.4, -0.35, 1.55], "fire": 1.0, "bolt": 1.3},
		"blade_flurry": {"flare": 1.0, "jaw": 0.8, "tongue": 0.0, "lean": 0.35, "crouch": 0.4, "twist": 0.4, "hy": -0.2, "hp": -0.05, "ph": 0.35, "stride": 1.3,
			"holster": 1.0, "ra": [1.2, -0.85, 0.45], "la": [-0.25, 0.35, 1.25], "arc": [-1.5, 0.9, "h", 1.35, 1.2], "hit": 0.25},
		"shadow_strike": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "neck": 0.35, "lean": 0.6, "crouch": 0.5, "hp": -0.1, "ph": 0.3, "stride": 1.8, "lift": 0.2, "tail": -0.3,
			"holster": 1.0, "fg_l": 1.0, "fg_r": 1.0, "ra": [1.2, -0.6, 0.35], "la": [1.2, -0.6, 0.35], "bd_l": Vector3(0, 0, -0.5), "bd_r": Vector3(0, 0, -0.5),
			"shimmer": 1.0, "hit": 0.4, "dust": 0.6},
		"grapple_exfil": {"flare": 0.6, "jaw": 0.3, "tongue": 0.0, "lean": 0.7, "crouch": 0.45, "hp": 0.25, "ph": 0.0, "stride": 0.6, "lift": 0.7, "tail": -0.5, "air": 0.8,
			"la": [1.95, 0.35, 0.1], "ra": [-0.35, 0.25, 0.7], "cd": Vector3(0.2, 0.3, -1.0), "cdw": 0.8, "anchor": Vector3(3.4, -1.2, 3.6), "shimmer": 0.35},
		"evade": {"flare": 0.9, "jaw": 0.4, "tongue": 0.0, "lean": 0.05, "crouch": 0.55, "twist": 0.5, "hy": -0.4, "hp": 0.15, "ph": 0.65, "stride": 1.4, "lift": 0.5, "air": 0.25, "tail": 0.6,
			"ra": [0.6, 0.45, 1.2], "la": [0.45, -0.2, 1.7], "cd": Vector3(1, 0.4, -0.4), "shimmer": 0.6},
	}


## In-game animated sets (shot list viper_shade): idle, sneak, needle_shot, blade_flurry, shadow_strike, grapple_exfil,
## evade, death.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = P.neutral
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nu, {"bob": 0.012 * sin(t), "flare": 0.42 + 0.06 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.35 * sin(t), "hy": -0.12 + 0.15 * sin(t)}))
	# sneak: low stalking crawl-walk, pistol forward, long strides
	var sneak: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		sneak.append(AL.with(nu, {"ph": j / 8.0, "stride": 0.8, "lift": 0.18, "bob": 0.02 * cos(2.0 * t), "lean": 0.3, "crouch": 0.5, "tail": 0.3 * sin(t),
			"hy": -0.12 + 0.06 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "twist": 0.15 + 0.05 * sin(t)}))
	# needle shot: arm levels (hood flares, optic glows = wind-up), two suppressed needles, recover
	var ns: Dictionary = P.needle_shot
	var aim := AL.with(ns, {"fire": null, "bolt": null})
	var shot: Array = [AL.mix(nu, aim, 0.5), aim, AL.with(ns, {"bolt": 0.6}), AL.with(ns, {"fire": 0.3, "bolt": 2.2}), AL.with(ns, {"bolt": 0.6, "lean": 0.18}), AL.mix(aim, nu, 0.5)]
	# blade flurry: pistol holstered, both blades drawn (wind-up: arms cocked across), slash right, slash left, cross-cut
	var bf: Dictionary = P.blade_flurry
	var cock := AL.with(bf, {"ra": [0.3, 0.6, 1.4], "la": [0.9, -0.7, 0.5], "twist": -0.3, "arc": null, "hit": null, "stride": 0.9})
	var flurry: Array = [
		AL.with(AL.mix(nu, cock, 0.5), {"holster": 1.0}),
		cock,
		AL.with(bf, {"hit": null}),
		AL.with(bf, {"twist": -0.35, "ra": [-0.2, 0.4, 1.2], "la": [1.2, -0.85, 0.45], "arc": [-0.9, 1.5, "h", 1.35, 1.1], "hit": null}),
		AL.with(bf, {"twist": 0.0, "ra": [1.15, -0.7, 0.4], "la": [1.15, -0.7, 0.4], "arc": null, "hit": 0.35}),
		AL.with(AL.mix(bf, nu, 0.6), {"holster": 1.0, "arc": null, "hit": null}),
	]
	# shadow strike (signature): cloak shimmers (wind-up crouch), dash in two shimmering bounds, twin-blade X kill
	var ss: Dictionary = P.shadow_strike
	var coil := AL.with(nu, {"crouch": 0.65, "lean": 0.4, "shimmer": 0.5, "flare": 0.9, "tongue": 0.0, "jaw": 0.4})
	var strike: Array = [
		AL.with(coil, {"shimmer": 0.3}),
		coil,
		AL.with(ss, {"hit": null, "ra": [0.6, -0.3, 0.9], "la": [0.6, -0.3, 0.9], "holster": 1.0, "stride": 1.6, "ph": 0.6}),
		AL.with(ss, {"hit": null, "ra": [0.3, 0.2, 1.3], "la": [0.3, 0.2, 1.3], "stride": 1.8, "ph": 0.1}),
		AL.with(ss, {"hit": null, "shimmer": 0.6}),
		AL.with(ss, {"shimmer": 0.3}),
		AL.with(ss, {"shimmer": null, "hit": null, "dust": null, "lean": 0.4}),
		AL.with(AL.mix(ss, nu, 0.6), {"holster": 1.0, "shimmer": null, "hit": null, "dust": null}),
	]
	# grapple exfil: arm swings out-forward (launcher glows = wind-up), fire, hook flies, line sets, pulled off the ground
	# s12c (r8g F1, board seq 571; sprite sets only, the concept pose is unchanged): the launcher arm is held lower and
	# level (la), its forearm and the line point forward-right of the snout (plan ~12 deg, the middle of the widest gap
	# between the facing rows, which are 45 deg apart plus V7.HEAD_TWIST on rows 1 and 5), the anchor is lower (the
	# line climbs 11-22 deg), the flying line has no sag and the claw ring phase lies flat (hph 0); scratch/s12c_sweep.gd
	# GRAP: line / hook / launcher >= 30 deg from screen-vertical in every facing, no arm point above the hood top.
	var ge: Dictionary = AL.with(P.grapple_exfil, {"la": [1.25, -0.3, 0.8], "anchor": Vector3(4.0, 0.22, 2.5), "hph": 0.0})
	var gaim := AL.with(ge, {"air": null, "anchor": null, "shimmer": null, "lean": 0.25, "crouch": 0.4, "stride": 0.9, "ph": 0.3, "lift": 0.3, "hp": 0.1})
	var grap: Array = [
		AL.mix(nu, gaim, 0.5),
		gaim,
		AL.with(gaim, {"hook": 0.9, "hsag": 0.0}),
		AL.with(gaim, {"hook": 2.4}),
		AL.with(ge, {"air": 0.15, "lean": 0.45, "shimmer": null}),
		AL.with(ge, {"air": 0.5}),
		ge,
		AL.with(ge, {"air": 1.2, "lean": 0.8, "shimmer": 0.7}),
	]
	# evade: shimmering sidestep hop, blade and pistol kept low
	var ev: Dictionary = P.evade
	var evade: Array = [AL.mix(nu, ev, 0.5), ev, AL.with(ev, {"air": 0.1, "shimmer": 0.3}), AL.mix(ev, nu, 0.6)]
	# death: hit recoil (hood snaps wide), stagger, knees buckle, falls back; runes fade
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(AL.with(nu, {"crouch": [0.3, 0.55, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [1.0, 0.7, 0.45, 0.3, 0.2, 0.15][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.18 - 0.15 * f,
			"cd": Vector3(1, 0, -0.3).lerp(Vector3(0.2, 1.0, -0.4), f), "twist": 0.15 * (1.0 - f),
			"ra": [0.4 + 0.8 * f, -0.2 + 1.0 * f, 1.0 - 0.6 * f], "la": [0.5 + 0.6 * f, -0.4 + 1.1 * f, 1.45 - 0.9 * f]}))
	# ---- s12 (M8 sprite stage; scratch/s12_v1.log, s12_v2.log probes, tool scratch/s12_sweep.gd): move / angle fixes only.
	# TEL: the kit tail is carried low by pitch (VL.tail_carry, as the s11g Tactician): with the body leaning it stood up beside
	# the blade-hood in facing 1 (upright-near-head + screen horn). TILT: the in-claw pistol is carried muzzle-up (low, it
	# projected onto the shins / ground line in facings 0-2: strut read). HZ: the holster rides at the hip (its muzzle reached
	# the ground band in facings 5-7). Shadow strike: the blades ride reverse grip, nudged up (forward grip pointed them at the
	# ground in facings 0-2; raised forward they stood up over the hood in facings 4-6). Death: the arms flop out to the ground.
	const TEL := -0.2
	idle = idle.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "tilt": 0.7}))
	sneak = sneak.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "tilt": 0.7}))
	for j in shot.size():
		shot[j] = AL.with(shot[j], {"tail_el": TEL, "tilt": 0.5 if j == 0 or j == 5 else 0.1})
	flurry = flurry.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "hz": 0.25}))
	for j in strike.size():
		if j < 2:
			strike[j] = AL.with(strike[j], {"tail_el": TEL, "tilt": 0.7, "shz": 0.8})
		else:
			strike[j] = AL.with(strike[j], {"tail_el": TEL, "hz": 0.25, "shz": 0.8, "fg_l": 0.0, "fg_r": 0.0, "bd_l": Vector3(0, 0, 0.3), "bd_r": Vector3(0, 0, 0.3)})
	for j in grap.size():
		grap[j] = AL.with(grap[j], {"tail_el": TEL, "cd": Vector3(0.3, 0.5, 0.8), "cdw": 3.0, "shz": 0.7})
	for j in death.size():
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		var flop := Vector3(-0.25, 0.9, 0.3)
		var ra: Vector3 = Vector3(0.4, -0.2, 1.0).lerp(flop, f)
		var la: Vector3 = Vector3(0.5, -0.4, 1.45).lerp(flop, f)
		death[j] = AL.with(death[j], {"ra": [ra.x, ra.y, ra.z], "la": [la.x, la.y, la.z], "tilt": [0.7, 0.7, 0.35, 0.0, 0.0, 0.0][j]})
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"sneak": {"kind": "move", "fps": 10, "loop": true, "frames": sneak},
		"needle_shot": {"kind": "attack", "fps": 10, "loop": false, "frames": shot},
		"blade_flurry": {"kind": "attack", "fps": 12, "loop": false, "frames": flurry},
		"shadow_strike": {"kind": "signature", "fps": 12, "loop": false, "frames": strike},
		"grapple_exfil": {"kind": "move", "fps": 10, "loop": false, "frames": grap},
		"evade": {"kind": "defense", "fps": 10, "loop": false, "frames": evade},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit pieces alone for the sheet's close-up panels (and b7's MK2 pistol for the before / after check).
static func kit() -> Dictionary:
	var kk := 3.5 / 2.8
	return {
		"pistol": func(S: Array) -> void:
			VL.needle_pistol3(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"sc": PSC}),
		"pistol_mk2": func(S: Array) -> void:
			VL.needle_pistol2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"sc": PSC}),
		"blades": func(S: Array) -> void:
			var Tw := M.pose(Vector2.ZERO, 0.0)
			VL.bone_blade(S, Tw, Vector3(0.15, -0.1, 0.74), Vector3(1, 0, 0.05), Vector3(0, 0, -1), kk, 0.55, 1.0)
			VL.bone_blade(S, Tw, Vector3(0.15, 0.1, 0.66), Vector3(1, 0, -0.05), Vector3(0, 0, -1), kk, 0.55, 1.0)
			var Te := M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(-0.75, -0.45, 0.98), 0.0, 1.5708)
			VL.grapple_launcher(S, Te, kk, -1.0, 0.0, 1.0)
			VL.grapple_hook(M.part(S, 1), Tw, Vector3(-0.05, -0.45, 0.98), Vector3(1, 0, 0), kk * 1.4, 1.0),
	}
