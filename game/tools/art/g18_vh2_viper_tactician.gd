extends RefCounted
## G18 Vhessar v2 M8, Viper Tactician (builder b7): the caste-setting unit of the Viper special-forces warriors.
## Owner M8 interview: WQ0 (a specialised warrior class: "tactical, some melee"), WQ1 a + b + c (special-forces power
## armour, hunter camo cloak + bone blades, ornate bronze-black war-guard finish), WQ2 (armoured blade-hood, no horns;
## "some of them actually need advanced guns"), WQ3 (every warrior carries a bone glaive or blade). Shot list: plasma
## carbine, forearm bone blade, grenades; 3.0 m. Body: the shared predator kit (Q1 Q2 Q9: green scaled digitigrade
## serpent-predator, tail, forked tongue, fangs), read-only; caste look from g18_vh2_viper_lib.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const NAME := "Viper Tactician"
const SIZE_M := 3.0
const CELL := Vector2i(120, 94)   # s11: was 96 x 86; the carbine bolt and the grenade burst clipped the cell border
const PIV := Vector2(60, 62)

const SPRITE_CANVAS := Vector2i(96, 64)
## predator params; hood_w / hood_h hide the kit hood (the blade-hood vh_w x vh_h replaces it)
const SP := {"h": 3.45, "bulk": 1.15, "hood_w": 0.24, "hood_h": 0.3, "vh_w": 1.25, "vh_h": 0.82, "tail": 1.1, "hunch": 0.1, "head_k": 1.3, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)


## a: predator pose keys + two (1 = carbine in both hands, barrel toward the left hand; 0 = right hand only along cd),
## cd (carbine direction, body-yaw frame), ext (forearm blade 0 folded .. 1 out), gnd (grenade in the left hand),
## FX: fire 0..1 (flash + bolt), bolt (bolt distance m), arc [a0, a1, "h"/"v", radius, height], hit, throw (grenade in
## flight, body-yaw frame offset), blast [distance, radius], dust.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	if a.has("air"):
		T = M.pose(T.o, float(T.yaw), Vector3(0, 0, float(a.air)))
	var n0 := S.size()
	var r := VL.body(S, T, SP, a, {"wt": 1.05, "seed": 7300})
	if a.has("tail_el"):   # s11g (r8f F1): carry the tail low by pitch (VL.tail_carry), sprite sets only
		r["tail_carry"] = VL.tail_carry(S, n0, r, SP, float(a.tail_el))
	var k: float = r.k
	var Tw: Dictionary = r.Tw
	var yaw := float(T.yaw)
	var gl: float = r.gl
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	VL.cloak(S, r, SP, {"len": 0.22, "side": 0.5, "a0": 1.2, "cols": 9, "seed": 7350, "tear": 0.3})
	var gnd := float(a.get("gnd", 0.0))
	VL.grenade_rig(S, r, SP, 2 if gnd > 0.5 else 3, PI * 1.3, gl)
	# forearm bone blade on the left forearm (WQ3)
	r["blade_tip"] = VL.forearm_blade(S, r.Tel, k, float(a.get("ext", 0.0)), gl)
	# plasma carbine (shot list): right hand on the grip; two-handed it points at the left hand on the foregrip
	var rh: Vector3 = r.rh
	var lh: Vector3 = r.lh
	var d: Vector3 = r.rf   # pistol grip: the barrel follows the right forearm (wrist straight), nudged by cd
	if a.has("cd"):
		var cd: Vector3 = a.cd
		d = (d + cd.normalized().rotated(UPZ, yaw) * float(a.get("cdw", 0.6))).normalized()
	if float(a.get("two", 0.0)) > 0.5 and rh.distance_to(lh) > 0.2 * k:   # both hands: the support hand sits on the fore-grip
		d = (lh - rh + UPZ * 0.059 * 0.8 * k).normalized()                  # (0.36 m ahead, 0.06 m under the bore line)
		if a.has("tilt"):   # s11: sprite sets lift the muzzle a few degrees (else it projected down to the shins in the facings toward the camera)
			d = (d + UPZ * float(a.tilt)).normalized()
	var cb := VL.carbine2(S, Tw, rh, d, UPZ, k, {"glow": gl})   # MK2 carbine (owner 03:32: better guns)
	r["carbine"] = cb
	if gnd > 0.5:   # a grenade in the left claw
		VL.grenade(M.part(S, 1, 0.05), Tw, lh + Vector3(0, 0, 0.02 * k), 0.065 * k, gl)
	# ---- FX
	if K.FX:
		if a.has("fire"):
			var mz: Vector3 = cb.muzzle
			var md: Vector3 = cb.dir
			VL.flash(S, Tw, mz, md, 0.35 * float(a.fire), 7400)
			VL.bolt(S, Tw, mz + md * float(a.get("bolt", 0.8)), md, 0.9, 0.05)
		if a.has("arc"):
			var ar: Array = a.arc
			var c := M.wm(Tw, base + Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
			var e2 := Vector3(0, 1, 0).rotated(UPZ, yaw) if String(ar[2]) == "h" else UPZ
			for i in 2:
				HL.arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)
		if a.has("hit"):
			AL.burst(S, Tw, r.blade_tip, float(a.hit), 7450)
		if a.has("throw"):
			var tv: Vector3 = a.throw
			var gp := base + tv.rotated(UPZ, yaw)
			VL.grenade(M.part(S, 1, 0.06), Tw, gp, 0.1 * k, 1.0)
			for i in 4:   # venom trail back toward the hand
				HL.gblob(M.part(S, 1, 0.07), Tw, gp - fwd * (0.18 + 0.16 * i) * k + Vector3(0, 0, -0.04 * i * k), Vector3(0.03, 0.03, 0.03) * k * (1.0 - 0.2 * i), K.ACID, true, 5)
		if a.has("blast"):
			var bl: Array = a.blast
			HL.blast(S, Tw, base + fwd * float(bl[0]), float(bl[1]), 7500)
		if a.has("dust"):
			HL.grit(S, Tw, base, k, float(a.dust), 7550)
	return r


## Concept-sheet poses: turnaround (neutral) and the four key sets. Arm angles solved so the carbine sits in both hands.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.45, "tongue": 0.7, "lean": 0.12, "crouch": 0.15, "hp": 0.1, "twist": 0.25, "hy": -0.2, "ra": [-0.23, -0.8, 1.47], "la": [0.51, -0.5, 0.55], "two": 1.0, "ext": 0.0},
		"carbine_burst": {"flare": 0.85, "jaw": 0.45, "tongue": 0.0, "hp": 0.05, "twist": 0.5, "hy": -0.45, "lean": 0.2, "crouch": 0.3, "ph": 0.3, "stride": 0.8,
			"ra": [0.37, -1.07, 1.18], "la": [0.88, -0.36, 0.94], "two": 1.0, "fire": 1.0, "bolt": 1.1},
		"blade_strike": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "neck": 0.4, "hp": -0.05, "lean": 0.3, "crouch": 0.35, "twist": -0.45, "ph": 0.35, "stride": 1.2,
			"ra": [0.25, 0.3, 0.7], "la": [1.45, 0.55, 0.15], "cd": Vector3(0.7, 0.2, -0.6), "ext": 1.0, "arc": [-1.6, 0.7, "h", 1.55, 1.25], "hit": 0.35},
		"grenade_lunge": {"flare": 0.95, "jaw": 0.9, "tongue": 0.0, "hp": -0.1, "lean": 0.55, "crouch": 0.6, "twist": -0.35, "ph": 0.3, "stride": 1.7, "lift": 0.2, "tail": -0.4,
			"ra": [-0.3, 0.45, 0.9], "la": [1.7, 0.2, 0.15], "cd": Vector3(0.7, 0.1, -0.7), "throw": Vector3(2.6, -0.4, 2.5), "dust": 0.5},
		"cover": {"flare": 1.0, "jaw": 0.3, "tongue": 0.0, "hp": 0.25, "lean": 0.3, "crouch": 0.55, "kneel": 1.0, "twist": 0.5, "hy": -0.45, "ra": [0.37, -1.09, 1.16], "la": [0.86, -0.34, 0.99], "two": 1.0, "tail": 0.5},
	}


## In-game animated sets (shot list viper_tactician): idle, walk, carbine_burst, blade_strike, grenade_lunge, cover, death.
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = AL.with(P.neutral, {"tilt": 0.15})   # s11: two-handed carry tilted up 0.15 (support hand within 0.07 m of the fore-grip)
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nu, {"bob": 0.012 * sin(t), "flare": 0.42 + 0.06 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.3 * sin(t), "hy": 0.15 * sin(t)}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.3, "bob": 0.03 * cos(2.0 * t), "lean": 0.18, "crouch": 0.1, "tail": 0.4 * sin(t),
			"hy": -0.2 + 0.08 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "twist": 0.25 + 0.06 * sin(t)}))
	# carbine burst: shoulders the carbine (hood flares, sights glow = wind-up), three bolts, recover
	var bu: Dictionary = P.carbine_burst
	var aim := AL.with(bu, {"fire": null, "bolt": null})
	var burst: Array = [
		AL.mix(nu, aim, 0.5),
		aim,
		AL.with(bu, {"fire": 1.0, "bolt": 0.45, "lean": 0.18}),   # s11: 0.6 -> 0.45 m, the bolt streak cleared the hood in the facing away
		AL.with(bu, {"fire": 0.7, "bolt": 1.2, "lean": 0.2}),   # s11: bolt 1.6 -> 1.2 m (clipped the side cells)
		AL.with(bu, {"fire": 1.0, "bolt": 0.45, "lean": 0.18}),
		AL.mix(aim, nu, 0.5),
	]
	# blade strike: carbine drops to one hand, the forearm blade flicks out, arm cocked across the chest (wind-up),
	# horizontal slash with a venom trail, impact, follow-through, recover
	# s11 (M8 sprite sweep): one-handed, the carbine is angled up-forward (high ready) instead of hanging muzzle-down;
	# hanging it read as a third leg / strut in the facings toward the camera (scratch/s11_sweep.gd). Concept poses untouched.
	# The tail sways aside in the leaning frames: straight behind, it rose above the blade-hood on screen in the facings
	# toward the camera (screen-space horn read, scratch/s11_sweep.gd).
	var hi := {"cd": Vector3(0.75, 0.1, 0.6), "cdw": 3.0}
	var st: Dictionary = AL.with(P.blade_strike, AL.with(hi, {"tail": -0.4}))   # s11g: sway -1.0 -> -0.4, the tail is carried low by pitch (TEL)
	# s11i (gap2, board seq 560): cocked arm raise 0.75 -> 0.6: the forearm blade (part 16) stood +0.13 m over the hood at a
	# 45 deg slant in facing 5 (frame 1); now +0.10 (slant, not FAIL; scratch/s11i/t1). 0.45 made it a screen-horn FAIL
	# (+0.08 m facing 5, scratch/s11i/final_045/), so the raise stops at 0.6
	var cock := AL.with(st, {"la": [0.5, 0.6, 1.9], "twist": 0.4, "arc": null, "hit": null, "ext": 1.0, "ph": 0.2, "stride": 0.9, "neck": 0.25})   # s11g: neck 0.4 -> 0.25 (gap2: a back plate rose over the lowered hood, facing 0)
	var blade: Array = [
		AL.with(AL.mix(nu, cock, 0.4), {"ext": 0.0, "two": 0.0, "cd": st.cd, "cdw": 3.0, "tail": -0.5}),   # s11: blade still folded (half-out it pointed at the ground)
		cock,
		AL.with(st, {"hit": null, "arc": [-1.6, 0.2, "h", 1.55, 1.05], "la": [1.2, 0.4, 0.6], "twist": 0.0, "neck": 0.25, "ra": [0.05, 0.3, 0.7]}),   # s11g (gap2): la raise 0.75 -> 0.4, ra lower, neck 0.25: blade and claws stood over the hood in facings 5-6
		AL.with(st, {"arc": [-1.6, 0.7, "h", 1.55, 1.05], "neck": 0.2}),   # s11g: tail sway -2.0 removed (r8f F1: aside in facing 1 = upright beside the hood in facing 0), pitch TEL instead   # s11: swing trail 1.25 -> 1.05 (its far side rose over the hood on screen); s11f (s11d plan, probe scratch/s11d_t2.log): tail -1.0 -> -2.0, neck 0.2 (the tail rose over the hood on screen in facing 1, ORCH seq 340 rule)
		AL.with(AL.mix(st, nu, 0.35), {"ext": 0.3, "arc": null, "hit": null, "two": 0.0, "cd": st.cd, "cdw": 3.0, "tail": -0.5, "neck": 0.1}),   # s11f (s11d_t2.log): neck 0.1, the body rose over the hood on screen
		AL.with(AL.mix(st, nu, 0.75), {"ext": 0.3, "two": 1.0, "arc": null, "hit": null, "neck": 0.1}),   # s11f (s11d_t2.log): neck 0.1, the body rose over the hood on screen; s11: the mixed arc lost its "h" (String() error) and the hit burst lingered
	]
	# grenade lunge: plucks a grenade, coils back low (wind-up, arm swung behind), lunges and hurls it underarm, the
	# grenade flies, bursts 3.4 m ahead (s11: was 5 m, outside the cell), the burst spreads, recover
	var gl: Dictionary = AL.with(P.grenade_lunge, {"cd": Vector3(0.6, 0.1, 0.8), "cdw": 3.0})   # s11g: tail sway -1.2 -> concept -0.4, carried low by pitch (TEL)   # steeper: the lunge leans the forearm down
	var coil := AL.with(gl, {"la": [-0.9, 0.35, 0.6], "lean": 0.3, "crouch": 0.6, "twist": 0.35, "stride": 0.9, "throw": null, "gnd": 1.0, "dust": null})
	var lunge: Array = [
		AL.with(nu, {"gnd": 1.0, "la": [0.4, 0.3, 1.2], "two": 0.0, "cd": gl.cd, "cdw": 2.0, "ra": gl.ra, "twist": 0.0}),
		coil,
		AL.with(gl, {"throw": null, "gnd": 1.0, "la": [0.9, 0.3, 0.5], "lean": 0.4, "ra": [-0.5, 0.3, 0.7]}),   # s11g (gap2): right claw lowered, it stood over the hood in facings 5-6   # s11g: tail sway -2.0 removed (r8f F1), pitch TEL   # s11f (s11d plan, scratch/s11d_t2.log): tail -2.0, lean 0.4 in frames 2-4 (the tail rose over the hood on screen in facing 1)
		AL.with(gl, {"throw": Vector3(3.2, -0.4, 2.45), "lean": 0.4, "ra": [-0.5, 0.3, 0.7]}),   # s11: release a step further out, the venom trail clears the head (horn check)
		AL.with(gl, {"throw": Vector3(3.4, -0.4, 1.3), "dust": null, "lean": 0.4, "ra": [-0.5, 0.3, 0.7]}),   # s11: arc comes down short of the cell edge
		AL.with(gl, {"throw": null, "dust": null, "blast": [3.4, 0.5], "lean": 0.35, "ra": [-0.5, 0.3, 0.7]}),
		AL.with(AL.mix(gl, nu, 0.4), {"throw": null, "dust": null, "blast": [3.4, 0.6], "two": 0.0, "cd": gl.cd, "cdw": 3.0}),
		AL.with(AL.mix(gl, nu, 0.85), {"throw": null, "dust": null}),   # s11: the mix kept the grenade in flight in the recover frame
	]
	# s11g (r8f F1, ORCH sweep.gap2): both attack sets carry the tail LOW and level behind the body like the approved BLADE
	# STRIKE / GRENADE LUNGE panels: VL.tail_carry pitches the kit tail about its root to chord elevation TEL (rad).
	var TEL := -0.2
	blade = blade.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	lunge = lunge.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	# s11i (ORCH sweep.gap2, board seq 560): the tail stood upright +0.06 m beside the hood in carbine_burst 1 / 3 (facing 0,
	# 21-31 deg): the burst carries it low by pitch too
	burst = burst.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	# cover: drops to one knee behind the fully flared blade-hood, carbine levelled; holds
	var cv: Dictionary = AL.with(P.cover, {"tilt": 0.15})
	var cover: Array = []
	for j in 4:
		cover.append(AL.mix(nu, cv, [0.0, 0.55, 0.9, 1.0][j]))
	# death: hit recoil (hood snaps wide), stagger, knees buckle, falls back; carbine slips to one hand; runes fade
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(AL.with(nu, {"crouch": [0.1, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [1.0, 0.7, 0.45, 0.3, 0.2, 0.15][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.12 - 0.1 * f,
			"two": 1.0 if j == 0 else 0.0, "cd": Vector3(1, 0, -0.2).lerp(Vector3(0.3, 1.0, -0.5), f), "cdw": 0.6 + 0.9 * f, "twist": 0.25 * (1.0 - f),
			# s11i (gap2, board seq 560): the slipped carbine ends angled down to the ground (cd end z 0.0 -> -0.5): in frame 5
			# it stood +0.06..+0.08 m over the fallen hood in facing 4
			# s11: the arms flop out to the ground beside the body (they used to swing forward, which pointed both arms and
			# the carbine at the sky once the body lay on its back: an upright gun beside the head read as a horn/antenna)
			"ra": [-0.23 - 0.02 * f, -0.8 + 1.7 * f, 1.47 - 1.17 * f], "la": [0.51 - 0.76 * f, -0.5 + 1.4 * f, 0.55 - 0.25 * f]}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"carbine_burst": {"kind": "attack", "fps": 10, "loop": false, "frames": burst},
		"blade_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": blade},
		"grenade_lunge": {"kind": "signature", "fps": 9, "loop": false, "frames": lunge},
		"cover": {"kind": "defense", "fps": 8, "loop": false, "frames": cover},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit pieces alone for the sheet's close-up panels.
static func kit() -> Dictionary:
	return {
		"carbine": func(S: Array) -> void:
			VL.carbine2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, 3.45 / 2.8),
		"hood": func(S: Array) -> void:
			var Tn := M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), 0.0, 0.0)
			VL.blade_hood(S, Tn, 3.45 / 2.8, 1.25 * 3.45 / 2.8, 0.82 * 3.45 / 2.8, 0.8, 1.0, 7800),
		"blade": func(S: Array) -> void:
			var Te := M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 1.0), 0.0, 1.5708)
			VL.forearm_blade(S, Te, 3.45 / 2.8, 1.0, 1.0)
			VL.grenade(M.part(S, 1), M.pose(Vector2.ZERO, 0.0), Vector3(0.62, 0.0, 0.55), 0.09, 1.0),
	}
