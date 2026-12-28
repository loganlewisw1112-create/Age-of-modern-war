extends RefCounted
## G18 Vhessar v2 M8, Viper Marksman (builder b7): the Viper caste's long-range warrior. Owner M8 interview: WQ0 ("one
## long range"), WQ1 a + b + c (special-forces power armour, hunter camo cloak + bone blades, bronze-black war-guard
## finish), WQ2 (armoured blade-hood, no horns; advanced guns), WQ3 (bone glaive or blade for every warrior). Shot
## list: rail-plasma sniper rifle, camo cloak, bone blade; 2.95 m. Body: shared predator kit (Q1 Q2 Q9), read-only;
## caste look from g18_vh2_viper_lib.gd (frozen API).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const NAME := "Viper Marksman"
const SIZE_M := 2.95
const CELL := Vector2i(140, 100)   # s11b: was 100 x 86; the rail beams (7 m / 11 m) ran far past the cell border
const PIV := Vector2(70, 66)

const SPRITE_CANVAS := Vector2i(96, 64)
## predator params: leaner than the Tactician; hood_w / hood_h hide the kit hood (the blade-hood vh_w x vh_h replaces it)
const SP := {"h": 3.36, "bulk": 1.05, "hood_w": 0.24, "hood_h": 0.3, "vh_w": 1.2, "vh_h": 0.8, "tail": 1.15, "hunch": 0.12, "head_k": 1.3, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)
const BDV23 := Vector3(-0.3, 0, 0.3)   # s11j: blade_strike 2-3 drawn blade in reverse grip (with bdlf -1: back along the left forearm, tip 0.3 up and back)


## a: predator pose keys + two (1: rifle from the right hand toward the left hand), cd / cdw (one-handed: nudge the
## forearm line toward cd, body-yaw frame), bip 0..1 (bipod), rock (bipod braced on a broken stone block), bl (1: bone
## blade drawn in the left hand, else sheathed at the left hip), dim 0..1 (cloak crouch: scales darken to camouflage),
## FX: charge 0..1 (venom motes and arcs gather at the rails), fire 0..1 (flash + rail beam), beam (m), dust, arc, hit.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var n0 := S.size()
	var r := VL.body(S, T, SP, a, {"wt": 0.95, "seed": 7600})
	if a.has("tail_el"):   # s11h (as the Tactician's s11g F1 fix): carry the tail low by pitch (VL.tail_carry), sprite sets only
		r["tail_carry"] = VL.tail_carry(S, n0, r, SP, float(a.tail_el))
	var k: float = r.k
	var bu := float(SP.bulk)
	var Tw: Dictionary = r.Tw
	var Tb: Dictionary = r.T
	var yaw := float(T.yaw)
	var gl: float = r.gl
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	# long hunter camo cloak with ghillie tatters (shot list: camo cloak; WQ1 b)
	VL.cloak(S, r, SP, {"len": 0.55, "side": 1.0, "a0": 1.35, "cols": 11, "seed": 7650, "tear": 0.4, "ghillie": 16})
	# rail-cell bandolier across the chest: a leather strap with glass cells in bronze clips
	var bp := M.part(S, 1, 0.04)
	var G := preload("res://tools/art/g18_vh2_gear.gd")
	G.strap(bp, Tb, k, bu, 0.5, 0.32, 0.022 * k, K.rp(K.LEATHER), 1.12)
	for i in 5:
		var an := PI * (0.78 + 0.11 * i)
		var zc := 0.5 + 0.32 * sin(an) * 0.5 / 0.5 * 0.5
		var c := K.torso_pt(k, bu, zc, an, 1.2)
		var nr := K.torso_pt(k, bu, zc, an, 1.6) - K.torso_pt(k, bu, zc, an, 1.0)
		H.shard_n(bp, Tb, c, nr, UPZ, [Vector2(-0.03 * k, -0.05 * k), Vector2(0.03 * k, -0.05 * k), Vector2(0.03 * k, 0.05 * k), Vector2(-0.03 * k, 0.05 * k)], 0.02 * k, K.rp(K.BRONZE))
		HL.gblob(bp, Tb, c + nr.normalized() * 0.035 * k, Vector3(0.018, 0.018, 0.045) * k, AL.glow_col(K.CRYSTAL, gl), gl > 0.35, 6)
	# rail-plasma sniper rifle (shot list): right hand on the grip
	var rh: Vector3 = r.rh
	var lh: Vector3 = r.lh
	var d: Vector3 = r.rf
	if a.has("cd"):
		var cd: Vector3 = a.cd
		d = (d + cd.normalized().rotated(UPZ, yaw) * float(a.get("cdw", 0.6))).normalized()
	if float(a.get("two", 0.0)) > 0.5 and rh.distance_to(lh) > 0.15 * k:   # both hands: support hand on the fore-grip
		d = (lh - rh + UPZ * 0.06 * 0.8 * k).normalized()
	if a.has("tilt"):   # s11b: sprite sets lift the muzzle (else the long rifle projected down to the feet in the facings toward the camera)
		d = (d + UPZ * float(a.tilt)).normalized()
	var bip := float(a.get("bip", 0.0))
	var rf := VL.rail_rifle2(S, Tw, rh, d, UPZ, k, {"glow": gl, "bip": bip})   # MK2 rifle (owner 03:32: better guns)
	r["rifle"] = rf
	if a.has("rock"):   # a broken stone block under the deployed bipod feet (overwatch from cover)
		var ft: Array = rf.feet
		var foot: Vector3 = ((ft[0] as Vector3) + (ft[1] as Vector3)) * 0.5
		var rp := M.part(S, 1, 0.0)
		var hz := maxf(0.1, foot.z * 0.5)
		if a.has("rock_hz"):   # s11h: sprite sets cap the block height (it grew with the rising bipod feet, frame 7)
			hz = minf(hz, float(a.rock_hz))
		HL.rock(rp, Tw, Vector3(foot.x, foot.y, hz - 0.03), Vector3(0.4 * k, 0.55 * k, hz), 7700, HL.STONE, yaw + 0.3)
		HL.rock(rp, Tw, Vector3(foot.x + 0.3 * k, foot.y - 0.5 * k, 0.15 * k), Vector3(0.25 * k, 0.3 * k, 0.15 * k), 7710, HL.STONE_D, yaw)
	# bone blade (WQ3): drawn in the left claw, or sheathed at the left hip, blade down and back
	if float(a.get("bl", 0.0)) > 0.5:
		var bd: Vector3 = (r.lf as Vector3) * 0.35 + fwd * 0.8 + Vector3(0, 0, 0.1 + float(a.get("blift", 0.0)))   # s11b: blift (sprite sets) raises the drawn blade
		if a.has("bdv"):   # s11j: sprite sets may set the drawn-blade direction outright (body-yaw frame) plus bdlf x the left forearm line
			bd = (a.bdv as Vector3).rotated(UPZ, yaw) + (r.lf as Vector3) * float(a.get("bdlf", 0.0))
		r["blade"] = VL.bone_blade(S, Tw, lh, bd.normalized(), Vector3(0, 0, -1), k, 0.62, gl)
	else:
		var hg := M.wm(Tb, K.torso_pt(k, bu, 0.06, PI * 1.38, 1.32))
		var hd := (-fwd * 0.45 + Vector3(0, 0, -1)).normalized()
		if a.has("sheath"):   # s11b: sprite sets angle the sheathed blade back (radians above level); hanging down it read as a strut
			hd = (-fwd * cos(float(a.sheath)) + UPZ * sin(float(a.sheath))).normalized()
		r["blade"] = VL.bone_blade(S, Tw, hg, hd, fwd, k, 0.62, gl)
	# ---- FX
	if K.FX:
		var mz: Vector3 = rf.muzzle
		var md: Vector3 = rf.dir
		if a.has("charge"):
			var ch := float(a.charge)
			HL.motes(S, Tw, mz - md * 0.6 * k, 0.35 * k, 0.25 * k, int(4 + 6 * ch), 7720)
			for i in 2:
				HL.arc(S, Tw, mz - md * (0.3 + 0.35 * i) * k, md.cross(UPZ).normalized(), UPZ, (0.12 + 0.05 * ch) * k, 0.0, TAU * 0.8 * ch, 0.015, K.ACID)
		if a.has("fire"):
			VL.flash(S, Tw, mz, md, 0.45 * float(a.fire), 7730)
			AL.beam_fx(S, Tw, mz + md * 0.1, md, float(a.get("beam", 7.0)), 0.06, 3)
		if a.has("arc"):
			var ar: Array = a.arc
			var c := M.wm(Tw, base + Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
			var e2 := Vector3(0, 1, 0).rotated(UPZ, yaw) if String(ar[2]) == "h" else UPZ
			for i in 2:
				HL.arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)
		if a.has("hit"):
			AL.burst(S, Tw, (r.blade as Dictionary).tip, float(a.hit), 7740)
		if a.has("dust"):
			HL.grit(S, Tw, base, k, float(a.dust), 7750)
	if a.has("dim"):   # cloak crouch: the scales darken toward the camo (own colours; the kit is untouched)
		HL.dim(S, 0, float(a.dim))
	return r


## Concept-sheet poses: turnaround (neutral) and the four key sets. Aim arm angles solved so the rifle sits in both hands.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.4, "tongue": 0.6, "lean": 0.12, "crouch": 0.15, "hp": 0.1, "twist": 0.25, "hy": -0.2, "ra": [-0.2, -0.7, 1.5], "la": [0.79, -0.39, 0.05], "two": 1.0},
		"rail_shot": {"flare": 0.75, "jaw": 0.2, "tongue": 0.0, "hp": 0.0, "hy": -0.45, "twist": 0.5, "lean": 0.15, "crouch": 0.25, "ph": 0.3, "stride": 0.9,
			"ra": [0.38, -1.04, 1.26], "la": [1.02, -0.23, 0.74], "two": 1.0, "fire": 1.0, "beam": 7.0},
		"blade_strike": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "neck": 0.5, "hp": -0.05, "lean": 0.3, "crouch": 0.35, "twist": -0.4, "ph": 0.35, "stride": 1.2,
			"ra": [0.25, 0.3, 0.7], "la": [1.45, 0.55, 0.15], "cd": Vector3(1, 0.15, -0.2), "cdw": 1.4, "bl": 1.0, "arc": [-1.6, 0.7, "h", 1.6, 1.25], "hit": 0.35},
		"overwatch_shot": {"flare": 0.9, "jaw": 0.0, "tongue": 0.4, "hp": 0.1, "hy": -0.45, "twist": 0.5, "lean": 0.3, "crouch": 0.55, "kneel": 1.0, "tail": 0.5,
			"ra": [0.38, -1.07, 1.25], "la": [1.01, -0.21, 0.8], "two": 1.0, "bip": 1.0, "rock": 1.0, "fire": 1.0, "beam": 11.0},
		"cloak_crouch": {"flare": 0.15, "jaw": 0.0, "tongue": 0.8, "hp": 0.45, "lean": 0.5, "crouch": 0.95, "kneel": 0.6, "tail": 0.6,
			"ra": [0.3, 0.2, 0.9], "la": [0.5, 0.2, 1.4], "cd": Vector3(1, 0.1, 0.1), "cdw": 1.6, "dim": 0.65},
	}


## In-game animated sets (shot list viper_marksman): idle, walk, rail_shot, blade_strike, overwatch_shot, cloak_crouch, death.
static func sets() -> Dictionary:
	var P := poses()
	# s11b (M8 sprite sweep, scratch/s11b_sweep.gd): the sprite sets carry the rifle higher and the sheathed blade angled
	# back. Low-ready, the 2 m rifle projected down past the feet in the facings toward the camera, and the sheathed blade
	# hung straight down the leg; both read as struts / extra legs. LA2 raises the support arm (the rifle follows the
	# two-hand solve, the claw stays on the fore-grip); "sheath" angles the hip blade back and up (0.55 rad). Concept poses
	# in poses() are untouched.
	var LA2 := [1.08, -0.6, 0.05]
	var nu: Dictionary = AL.with(P.neutral, {"la": LA2, "sheath": 0.55})
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nu, {"bob": 0.012 * sin(t), "flare": 0.38 + 0.06 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.3 * sin(t), "hy": 0.15 * sin(t)}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.3, "bob": 0.03 * cos(2.0 * t), "lean": 0.18, "crouch": 0.12, "tail": 0.4 * sin(t),
			"hy": -0.2 + 0.08 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "twist": 0.25 + 0.06 * sin(t)}))
	# rail shot: raises the rifle, the rails charge (wind-up: venom motes and arcs gather), fires, recoil, recover
	# s11b: upright stance (lean 0.15 -> -0.05) and aim 0.1 lower: leaning, the aimed barrel projected onto the shins in
	# facing 1 and the muzzle and the charge motes rose over the hood on screen in facing 5 (seen from behind)
	var sh: Dictionary = AL.with(P.rail_shot, {"sheath": 0.55, "lean": -0.05, "tilt": -0.1, "beam": 2.4})
	var aim := AL.with(sh, {"fire": null, "beam": null})
	var rail: Array = [
		AL.mix(nu, aim, 0.5),
		AL.with(aim, {"charge": 0.5}),
		AL.with(aim, {"charge": 1.0, "flare": 0.9}),
		sh,
		AL.with(sh, {"fire": 0.5, "beam": 1.6, "lean": -0.12, "hp": -0.08}),
		AL.mix(aim, nu, 0.5),
	]
	# blade strike: draws the bone blade, cocks it across the chest (wind-up, hood flares), flat slash, impact, recover
	# s11b: one-handed, the rifle is held up and out to the right (it hung muzzle-down: a strut); the drawn blade is
	# lifted (blift) so it does not point at the shins; the slash starts lower (its tip rose over the hood in facing 7)
	var hiA := {"cd": Vector3(0.6, 0.8, 0.8), "cdw": 3.0}
	var hiB := {"cd": Vector3(0.3, 1.0, 0.75), "cdw": 4.0}
	var st: Dictionary = AL.with(P.blade_strike, AL.with(hiB, {"sheath": 0.55, "blift": 0.5, "arc": [-1.6, 0.7, "h", 1.6, 1.05]}))
	var cock := AL.with(st, {"la": [0.5, 0.75, 1.9], "twist": 0.4, "arc": null, "hit": null, "ph": 0.2, "stride": 0.9})
	var blade: Array = [
		AL.with(AL.mix(nu, cock, 0.4), AL.with(hiA, {"bl": 1.0, "two": 0.0, "blift": 0.8})),
		cock,
		AL.with(st, {"hit": null, "arc": [-1.6, 0.2, "h", 1.6, 1.05], "la": [1.05, 0.75, 0.6], "twist": 0.0}),
		st,
		AL.with(AL.mix(st, nu, 0.35), hiB.merged({"bl": 1.0, "arc": null, "hit": null, "two": 0.0, "blift": 0.8})),
		AL.with(AL.mix(st, nu, 0.8), {"arc": null, "hit": null, "ra": nu.ra, "la": LA2, "neck": null}),   # s11: the mixed arc lost its "h" (String() error) and the hit burst lingered; s11b: arms back on the two-hand carry and the neck back from the strike (the extended neck dropped the head below the right pauldron on screen, facing 1)
	]
	# s11e (ORCH seq 338 / 340 screen-horn rule; probes scratch/s11e_m1..m3.log, tool scratch/s11e_probe.gd): held up and
	# out to the right, the one-handed rifle stood as a stick behind / through the head seen from the right-rear (facing 3,
	# up to 0.51 m over the hood-top line). It is now held LOW ACROSS THE BODY, muzzle to the left and back, rising 0.3-0.35
	# (as the Heavy's s11f cannon): in every facing its highest point stays 0.18 m or more below the body-only hood-top line
	# and it never lands in the shin zone. Same rifle, same hand. Also: frame 0 / 1 / 4 the drawn blade is lifted less or
	# the slash arm angled (its tip rose over the hood seen from behind, facings 5-6); frame 3 the tail sways out (-2.5,
	# as the Tactician's s11f fix: it stood over the hood in facing 1); frame 4 the neck reaches less (0.1: a body part
	# rose over the hood in facing 1); frame 5 the two-hand carry is tilted down 0.2 (muzzle over the hood in facing 5).
	var lowX := {"cd": Vector3(-0.6, -1.0, 0.35), "cdw": 4.0}
	blade[0] = AL.with(blade[0], {"cd": Vector3(-0.6, -1.0, 0.3), "cdw": 4.0, "blift": 0.6})
	blade[1] = AL.with(blade[1], AL.with(lowX, {"blift": 0.0}))
	blade[2] = AL.with(blade[2], lowX)
	blade[3] = AL.with(blade[3], AL.with(lowX, {"tail": -2.5}))
	blade[4] = AL.with(blade[4], AL.with(lowX, {"neck": 0.1, "la": [0.8, 0.75, 0.6]}))
	blade[5] = AL.with(blade[5], {"tilt": -0.2})
	# s11h (residue of s11e; the Tactician's s11g F1 fix): the frame-3 tail sway (-2.5) swung the tail out sideways, and
	# swung aside it curled up beside the body to about hood height in facing 0. The sway is removed and every
	# blade_strike frame carries the tail low by pitch instead (VL.tail_carry about the tail root, chord elevation TEL rad).
	blade[3] = AL.with(blade[3], {"tail": null})
	# s11h (gap2 upright check, scratch/s11h_sw2): frames 1-3 the strike neck lifted the armour (body part 7) over the hood in
	# facings 0-2 (+0.07..+0.08 m): neck 0.5 -> 0.3; frames 2-3 the right claw on the low rifle stood over the hood in
	# facings 6-7 (+0.08..+0.10 m): ra lowered; the slashing bone blade rose over the hood seen from behind (facing 5,
	# +0.36 / +0.20 m): blift 0.5 -> 0.0 (as frame 1) and in frame 2 the slash arm lower.
	blade[1] = AL.with(blade[1], {"neck": 0.3})
	blade[2] = AL.with(blade[2], {"neck": 0.3, "ra": [0.05, 0.3, 0.7], "la": [1.05, 0.5, 0.6]})
	blade[3] = AL.with(blade[3], {"neck": 0.3, "ra": [0.05, 0.3, 0.7]})
	# s11j (probe scratch/s11j_p1.log, tool scratch/s11j_probe.gd): no drawn-blade lift clears both checks in frames 2-3
	# (s11h chain scratch/s11h_gate.out: blift 0.15 / 0.25 / 0.35 / 0.4 = upright 0 / 1 / 1 / 2 set frames, strut 10 / 10 / 10 / 9;
	# forward and lifted the blade stood over the hood seen from behind, facing 5; forward and level its tip landed on the
	# shin line, facings 1-2; swept level across the chest it still landed there, facings 1-3). The slash and impact now
	# carry the blade in REVERSE GRIP, back along the left forearm (as the Shade), tip 0.3 up and back: strut 0, upright 0.
	blade[2] = AL.with(blade[2], {"bdv": BDV23, "bdlf": -1.0})
	blade[3] = AL.with(blade[3], {"bdv": BDV23, "bdlf": -1.0})
	var TEL := -0.3   # s11h: -0.2 left the tail top +0.08 m over the blade-hood-alone line in facing 1, frame 3 (scratch/s11h_p1g.log)
	blade = blade.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	# overwatch shot: kneels behind a stone block, sets the bipod, sights (charge), long charged rail shot, the beam
	# fades, the coils cool, rises. s11b: aim 0.12 lower (the far barrel and the charge motes rose over the hood on screen
	# seen from behind, facing 5). Beams 11 / 5 m -> 2.4 / 1.6 m and rail_shot 7 / 3 m -> 2.4 / 1.6 m: the beam now ends
	# inside the 140 x 100 cell (a 7-11 m beam would need a 250+ px cell)
	var ow: Dictionary = AL.with(P.overwatch_shot, {"sheath": 0.55, "tilt": -0.12, "beam": 2.4})
	var ready := AL.with(ow, {"fire": null, "beam": null})
	var over: Array = [
		AL.with(AL.mix(nu, ready, 0.45), {"rock": 1.0, "bip": 0.3}),
		AL.with(ready, {"bip": 0.7}),
		AL.with(ready, {"charge": 0.4}),
		AL.with(ready, {"charge": 1.0, "flare": 1.0}),
		ow,
		AL.with(ow, {"fire": 0.4, "beam": 1.6, "lean": 0.24}),
		AL.with(ready, {"charge": 0.2}),
		AL.with(AL.mix(ready, nu, 0.6), {"rock": 1.0, "bip": 0.2, "rock_hz": 0.285}),   # s11h: block held at frame 6's height (hz 0.285 m, scratch/s11h_p1.log; it grew to 0.616 with the rising bipod feet and stood +0.14 m over the hood seen from behind, facing 5)
	]
	# cloak crouch: drops low, the hood folds, the cloak closes and the scales dim to the camo; holds
	# s11b: once one-handed the rifle is held up at the right side (level, crouched this low, it ran past the feet)
	var cc: Dictionary = AL.with(P.cloak_crouch, {"sheath": 0.55})
	var crouch: Array = []
	for j in 4:
		var t: float = [0.0, 0.55, 0.9, 1.0][j]
		var fr := AL.with(AL.mix(nu, cc, t), {"dim": 0.65 * t, "two": 1.0 if t < 0.5 else 0.0})
		if t >= 0.5:
			fr = AL.with(fr, {"tail_el": -0.3})   # s11h (s11g gap2 upright check): crouched and leaning, the tail rose upright beside the hood in facing 1 (+0.64..+1.12 m); carried low by pitch
			fr = AL.with(fr, {"cd": Vector3(-0.6, -1.0, 0.35), "cdw": 4.0})   # s11e: low across the body (held up at the right side it rose behind the head to the hood top, facings 3-4; was cd (-0.3, 1.0, 0.7))
		crouch.append(fr)
	# s11h (s11g gap2 upright-near-head check, scratch/s11g_final sweep of this file): the two-hand muzzle-up carry put the
	# muzzle pieces upright over the hood seen from behind (facings 4-5, +0.07..+0.28 m) in idle, walk, cloak_crouch 0 and
	# the carry-mixed frames. The carry is tilted down (tilt; probe scratch/s11h_p1e.log: idle 0 tilt -0.25 -> rifle top
	# 0.13 m under the hood-top line in facing 5, support claw 0.10 m from the fore-grip, no strut FAIL); the transition
	# frames that mix the carry get the same tilt.
	var CT := -0.25
	idle = idle.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tilt": CT}))
	walk = walk.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tilt": CT + 0.05}))
	crouch[0] = (idle[0] as Dictionary).duplicate(true)   # s11h: the crouch starts from the idle pose (the nu/cc mix at t 0 took cc's kneel: tilted -0.2 the rifle hit the shin zone in facings 0-1, untilted its muzzle stood over the hood, scratch/s11h_sw2 / sw3)
	rail[0] = AL.with(rail[0], {"tilt": CT + 0.05})   # -0.25 put the muzzle in the shin zone in facing 1 (strut, scratch/s11h_sw2)
	rail[5] = AL.with(rail[5], {"tilt": CT + 0.05})
	over[0] = AL.with(over[0], {"tilt": CT})
	over[7] = AL.with(over[7], {"tilt": CT})
	# death: hit recoil (hood snaps wide), stagger, knees buckle, falls back; rifle slips; runes fade
	# s11b: the arms flop out to the ground (as the Tactician's s11 fix) instead of pointing at the sky after the back-fall
	var la0: Array = LA2
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(AL.with(nu, {"crouch": [0.1, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [1.0, 0.7, 0.45, 0.3, 0.2, 0.15][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.12 - 0.1 * f,
			"two": 1.0 if j == 0 else 0.0, "twist": 0.25 * (1.0 - f), "cd": Vector3(-0.3, 1.0, 0.7) if j == 1 else Vector3(1, 0, -0.05).lerp(Vector3(0.3, 1.0, 0.0), f), "cdw": 4.0 if j == 1 else 0.6 + 0.9 * f,   # s11b: frame 1 the rifle is flung up and out to the right with the stagger (hanging forward it reached the ground line)
			
			"ra": [-0.2 - 0.05 * f, -0.7 + 1.6 * f, 1.5 - 1.2 * f], "la": [float(la0[0]) + (-0.25 - float(la0[0])) * f, float(la0[1]) + (0.9 - float(la0[1])) * f, float(la0[2]) + (0.3 - float(la0[2])) * f]}))
	# s11h: frame 1 the flung rifle stood upright beside the hood in facing 3 (+0.38 m): it is held low across the body as
	# in blade_strike (probe d1c: top 0.28 m under the hood-top line, no strut FAIL); frames 4-5 lying, the muzzle rose
	# over the hood in facing 4 (+0.15 / +0.36 m): tilted down 0.3 (probe d4a / d5a: -0.44 / -0.18 m, no strut FAIL).
	death[1] = AL.with(death[1], {"cd": Vector3(-0.6, -1.0, 0.35)})
	death[4] = AL.with(death[4], {"tilt": -0.3})
	death[5] = AL.with(death[5], {"tilt": -0.3})
	# s11k (review r8m F1, reviews/m8/viper_marksman-rr.md): the low-across-the-body hold (cd (-0.6, -1, 0.35)) pointed the
	# rifle STOCK forward-right-down at the camera; crouched it ran 1.13 m (screen) under the ground contact line in facing 0
	# (cloak_crouch 1-3, frame 3 held), a thin third leg. The sweep tested grip -> muzzle only; scratch/s11k_sweep.gd adds the
	# stock (grip -> butt) and also flagged blade_strike 0-4 and death 1 (same hold). Fix (move / angle only, same rifle,
	# same hand): the rifle is pulled back along the body, butt forward-up at the chest, barrel trailing back-left and down
	# under the cloak toward the tail (rifle direction set outright: cdw 60 makes d follow cd). Crouch: the right arm folds
	# the grip up to the chest (ra [2.6, 0.2, 2.8]: grip 0.55 m ahead of the pivot at 1.36 m instead of 1.15 m ahead at
	# 0.47 m, where in facing 0 the grip itself sat under the ground line). Strike: the right arm tucks in (ra [0.4, 0.2, 1.8]);
	# death 1: direction only. Probes scratch/s11k_p6.log (search), s11k_p9.log / s11k_p10.log (full checks, all 0 fail).
	var BK := func(az: float, el: float) -> Vector3: return Vector3(cos(deg_to_rad(az)) * cos(deg_to_rad(el)), sin(deg_to_rad(az)) * cos(deg_to_rad(el)), sin(deg_to_rad(el)))
	for j in [1, 2, 3]:
		crouch[j] = AL.with(crouch[j], {"ra": [2.6, 0.2, 2.8], "cd": BK.call(195.0, -20.0), "cdw": 60.0})
	for j in 5:
		blade[j] = AL.with(blade[j], {"ra": [0.4, 0.2, 1.8], "cd": BK.call(180.0 if j < 3 else 200.0, -15.0), "cdw": 60.0})
	death[1] = AL.with(death[1], {"cd": BK.call(190.0, -20.0), "cdw": 60.0})
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"rail_shot": {"kind": "attack", "fps": 9, "loop": false, "frames": rail},
		"blade_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": blade},
		"overwatch_shot": {"kind": "signature", "fps": 8, "loop": false, "frames": over},
		"cloak_crouch": {"kind": "defense", "fps": 8, "loop": false, "frames": crouch},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit pieces alone for the sheet's close-up panels.
static func kit() -> Dictionary:
	var kk := 3.36 / 2.8
	return {
		"rifle": func(S: Array) -> void:
			VL.rail_rifle2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"bip": 0.0}),
		"blade": func(S: Array) -> void:
			VL.bone_blade(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), Vector3(0, 0, -1), kk, 0.62, 1.0),
	}
