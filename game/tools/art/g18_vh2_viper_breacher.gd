extends RefCounted
## G18 Vhessar v2 M8, Viper Breacher (builder b9): the Viper caste's assault warrior. Owner M8 interview: WQ1 ("a, b, c +
## an assault one"), WQ1 a + b + c (special-forces power armour, hunter camo cloak + bone blades, bronze-black war-guard
## finish), WQ2 (armoured blade-hood, NO horns; advanced guns), WQ3 ("b and c": a bone glaive for every warrior; the
## assault warrior uses a plasma shotgun and breaching charges). Owner 03:32: "the guns could be wayyyy better designed"
## -> the MK3 plasma shotgun (VL.plasma_shotgun3). Shot list: plasma shotgun, breaching charges, bone glaive; 3.0 m, heavy
## assault build. Body: shared predator kit (Q1 Q2 Q9), read-only; caste look from g18_vh2_viper_lib.gd.
## Two-handed hold: poses give a grip point (metres from the shoulder centre, body-yaw frame) and an aim direction; the
## right arm is solved onto the grip and the left onto the shotgun's pump (same arm chain as K.predator), cached.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const NAME := "Viper Breacher"
const SIZE_M := 3.0
const CELL := Vector2i(116, 90)   # s12b: was 100 x 86, pivot (46, 60); the shotgun_blast 3 pellets (facing 3) and the breach_charge 5 blast
const PIV := Vector2(54, 60)      # (facings 2-4 and 7) touched the left / right cell border (verify run 1, s12b)

const SPRITE_CANVAS := Vector2i(96, 64)
## predator params: heavy assault build; hood_w / hood_h hide the kit hood (the blade-hood vh_w x vh_h replaces it)
const SP := {"h": 3.42, "bulk": 1.25, "hood_w": 0.24, "hood_h": 0.3, "vh_w": 1.28, "vh_h": 0.82, "tail": 1.05, "hunch": 0.12, "head_k": 1.3, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)
const AIMN := Vector3(1, -0.12, 0.1)   # s12b: neutral carry aim (sprite sets; poses() keep the approved -0.32)
const AIMB := Vector3(1, -0.15, 0.25)   # s12b: breach charge-through aim (sprite sets)
const BC2 := {"kneel": 0.35, "la": [1.3, 0.4, 0.6]}   # s12b: breach plant frame 2 (charge set higher; deep-kneeling, the charge and slung glaive reached the ground band in facings 1-2 and 7)
const GSC := 0.76   # shotgun scale
const WOOD := Color8(70, 46, 30)   # breached gate planks (concept prop only)

static var _IKC := {}


static func _arm_hand(Tb: Dictionary, k: float, bu: float, s: float, lean: float, ap: Vector3) -> Vector3:
	var Ts := M.sub(Tb, Vector3(0.04 * k, s * 0.4 * k * bu, 0.8 * k), 0.0, ap.x + lean * 0.85, s * ap.y)
	var Te := M.sub(Ts, Vector3(0, 0, -0.42 * k), 0.0, ap.z)
	return M.wm(Te, Vector3(0, 0, -0.45 * k))


static func _solve(Tb: Dictionary, k: float, bu: float, s: float, lean: float, tgt: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var be := 1.0e9
	var lo := Vector3(-1.0, -1.6, 0.0)
	var hi := Vector3(3.0, 1.2, 2.5)
	var st := 0.2
	for it in 4:
		var x := lo.x
		while x <= hi.x + 1e-6:
			var y := lo.y
			while y <= hi.y + 1e-6:
				var z := lo.z
				while z <= hi.z + 1e-6:
					var ap := Vector3(x, y, z)
					var e := _arm_hand(Tb, k, bu, s, lean, ap).distance_to(tgt) + 0.01 * absf(y) + 0.004 * z
					if e < be:
						be = e
						best = ap
					z += st
				y += st
			x += st
		lo = best - Vector3(st, st, st) * 1.5
		hi = best + Vector3(st, st, st) * 1.5
		lo.z = maxf(lo.z, 0.0)
		st /= 4.0
	return best


## Two-handed shotgun hold: a.grip (m from the shoulder centre, body-yaw frame) + a.aim -> ra / la solved (local frame,
## valid for any yaw). Returns a copy of a with ra, la and ik_err.
static func _hold(a: Dictionary) -> Dictionary:
	var key := str([a.grip, a.aim, a.get("crouch", 0.0), a.get("kneel", 0.0), a.get("bob", 0.0), a.get("twist", 0.0), a.get("lean", 0.0), a.get("pump", 0.0)])
	if _IKC.has(key):
		return AL.with(a, _IKC[key])
	var k := float(SP.h) / 2.8
	var bu := float(SP.bulk)
	var hipz := 1.12 * k * (1.0 - 0.28 * float(a.get("crouch", 0.0)) - 0.35 * float(a.get("kneel", 0.0))) + float(a.get("bob", 0.0)) * k
	var lean := float(a.get("lean", 0.0)) + 0.42 + 0.3 * float(SP.hunch)
	var Tb := M.sub(M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, hipz), float(a.get("twist", 0.0)), -lean)
	var C := M.wm(Tb, Vector3(0.04 * k, 0, 0.8 * k))
	var gv: Vector3 = a.grip
	var ra := _solve(Tb, k, bu, 1.0, lean, C + gv)
	var rh := _arm_hand(Tb, k, bu, 1.0, lean, ra)
	var fore := VL.shotgun3_fore(VL.gframe(rh, a.aim, UPZ), k, {"sc": GSC, "pump": float(a.get("pump", 0.0))})
	var la := _solve(Tb, k, bu, -1.0, lean, fore)
	var err := _arm_hand(Tb, k, bu, -1.0, lean, la).distance_to(fore)
	var res := {"ra": [ra.x, ra.y, ra.z], "la": [la.x, la.y, la.z], "ik_err": err, "ik_rerr": rh.distance_to(C + gv)}
	_IKC[key] = res
	return AL.with(a, res)


## a: predator pose keys + grip / aim (two-handed shotgun, solved arms) or cd / cdw (one-handed: nudge the forearm line),
## pump 0..1, gl_hand (1: glaive in the left claw, gd = its direction in the body-yaw frame, gside = blade side), else
## slung across the lower back; charge_hand (1: a breaching charge in the left claw), charges (number on the belt, 3).
## FX: fire 0..1 + spread (flash + a cone of plasma pellets), arc, hit, blast [distance, radius], dust, gate (concept
## prop: a bronze-banded plank gate at that distance; with plant = charge set on it), burst 0..1 (gate blown apart).
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var two := a.has("grip") and a.has("aim") and float(a.get("fall", 0.0)) <= 0.0
	if two:
		a = _hold(a)
	var n0 := S.size()
	var r := VL.body(S, T, SP, a, {"wt": 1.25, "seed": 8800})
	if a.has("tail_el"):   # s12b (as s11g Tactician / s12 Shade): carry the tail low by pitch (VL.tail_carry), sprite sets only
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
	var sv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	var pidx := {"cloak": S.size()}   # s12b: part index map (diagnostics only)
	r["pidx"] = pidx
	VL.cloak(S, r, SP, {"len": 0.14, "side": 0.45, "a0": 1.05, "cols": 8, "seed": 8850, "tear": 0.3})
	# breaching charges (shot list) on the war-belt, front-left round to the left flank
	pidx["rig"] = S.size()
	VL.charge_rig(S, r, SP, int(a.get("charges", 3)), -2.75, gl)
	# ---- MK3 plasma shotgun (shot list; owner 03:32): right claw on the grip, left on the pump when two-handed
	var rh: Vector3 = r.rh
	var lh: Vector3 = r.lh
	var d: Vector3 = r.rf
	if two:
		var av: Vector3 = a.aim
		d = av.normalized().rotated(UPZ, yaw)
	elif a.has("cd"):
		var cd: Vector3 = a.cd
		d = (d + cd.normalized().rotated(UPZ, yaw) * float(a.get("cdw", 0.6))).normalized()
	if a.has("tilt") and not two:   # s12b (as s11 Tactician / s12 Shade `tilt`): lift the one-handed muzzle (sprite sets only)
		d = (d + UPZ * float(a.tilt)).normalized()
	pidx["shotgun"] = S.size()
	var sg := VL.plasma_shotgun3(S, Tw, rh, d, UPZ, k, {"sc": GSC, "glow": gl, "pump": float(a.get("pump", 0.0))})
	r["shotgun"] = sg
	if two:
		r["ik_err"] = lh.distance_to(sg.fore)
	# ---- bone glaive (WQ3): short-hafted breaching glaive with the pry-hook; in the left claw, or slung low across the back
	pidx["glaive"] = S.size()
	if float(a.get("gl_hand", 0.0)) > 0.5:
		var gd: Vector3 = (r.lf as Vector3) * 0.3 + fwd * 0.85 + UPZ * 0.15
		if a.has("gd"):
			gd = (a.gd as Vector3).rotated(UPZ, yaw)
		if a.has("gdir"):   # s12b (as s11f Heavy): glaive head direction in the body frame (x forward, y = sv right, z up), sprite sets only
			var gv3: Vector3 = a.gdir
			gd = fwd * gv3.x + sv * gv3.y + UPZ * gv3.z
		var gs: Vector3 = -UPZ
		if a.has("gside"):
			gs = (a.gside as Vector3).rotated(UPZ, yaw)
		r["glaive"] = VL.bone_glaive(S, Tw, lh, gd.normalized(), gs, k, 0.45, 0.6, gl)
	else:
		var gg := M.wm(Tb, K.torso_pt(k, bu, 0.3, 0.0, 1.45))
		var sd: Vector3 = sv - fwd * 0.25 - UPZ * 0.4
		if a.has("sling"):   # s12b (as s11b Heavy): sprite sets sling it level-ish across the lower back (head rise "sling"); hanging, its head read as a strut
			sd = sv - fwd * 0.25 + UPZ * float(a.sling)
		r["glaive"] = VL.bone_glaive(S, Tw, gg, sd.normalized(), -UPZ - fwd * 0.3, k, 0.45, 0.5, gl)
	pidx["charge"] = S.size()
	if float(a.get("charge_hand", 0.0)) > 0.5 or a.has("plant"):
		var cf: Vector3 = fwd
		if a.has("plant"):
			cf = -fwd
		r["charge"] = VL.breach_charge(M.part(S, 1, 0.05), Tw, lh + fwd * 0.09 * k + UPZ * 0.02 * k, cf, UPZ, 0.9 * k, gl, float(a.get("armed", 1.0 if a.has("plant") else 0.0)))
	pidx["fx"] = S.size()
	# ---- FX
	if K.FX:
		var mz: Vector3 = sg.muzzle
		var md: Vector3 = sg.dir
		if a.has("fire"):
			VL.flash(S, Tw, mz, md, 0.5 * float(a.fire), 8900)
			var e1 := md.cross(UPZ).normalized()
			var e2 := e1.cross(md).normalized()
			var spr := float(a.get("spread", 1.0))
			for i in 6:   # pellet cone
				var an := TAU * i / 6.0 + 0.3
				var pd := (md + (e1 * cos(an) + e2 * sin(an)) * 0.09 * spr).normalized()
				VL.bolt(S, Tw, mz + pd * (0.9 + 0.5 * H.rnd(8910 + i)) * spr, pd, 0.45, 0.035)
			VL.bolt(S, Tw, mz + md * 1.2 * spr, md, 0.6, 0.05)
		if a.has("arc"):
			var ar: Array = a.arc
			var c := M.wm(Tw, base + Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
			var e2a := sv if String(ar[2]) == "h" else UPZ
			for i in 2:
				HL.arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2a, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)
		if a.has("hit"):
			AL.burst(S, Tw, (r.glaive as Dictionary).tip, float(a.hit), 8920)
		if a.has("gate"):
			var gd0 := float(a.gate)
			if a.has("plant"):
				gd0 = (lh - base).dot(fwd) + 0.2 * k
			_gate(S, Tw, base + fwd * gd0, fwd, sv, k, float(a.get("burst", 0.0)), false, gl)
		if a.has("blast"):
			var bl: Array = a.blast
			HL.blast(S, Tw, base + fwd * float(bl[0]) + UPZ * 0.9 * k, float(bl[1]), 8930)
		if a.has("dust"):
			HL.grit(S, Tw, base, k, float(a.dust), 8940)
	return r


## Concept prop (FX pass): a bronze-banded plank gate 2.3 m tall at c, facing -fwd. burst 0..1 blows the planks inward
## (tumbling, splintered); plant = a breaching charge set on its face at chest height, armed.
static func _gate(S: Array, Tw: Dictionary, c: Vector3, fwd: Vector3, sv: Vector3, k: float, burst: float, plant: bool, gl: float) -> void:
	var pt := M.part(S, 1, 0.0)
	var hh := 2.3
	for i in 6:
		var y := (-0.75 + 0.3 * i)
		var tw := burst * (H.rnd(8950 + i) - 0.5) * 2.2
		var fly := fwd * burst * (0.6 + 0.9 * H.rnd(8960 + i)) + sv * burst * y * 0.8 + UPZ * burst * 0.4 * H.rnd(8970 + i)
		var up := (UPZ * cos(tw) + fwd * sin(tw) * 0.7 + sv * sin(tw) * 0.3).normalized()
		var p := c + sv * y + up * hh * 0.5 * (1.0 - 0.35 * burst) + fly
		var ln := hh * (1.0 - 0.45 * burst * H.rnd(8980 + i))
		H.shard_n(pt, Tw, p, -fwd, up, H.blade(0.27, ln, 0.4 * burst, 8990 + i) if burst > 0.0 else [Vector2(-0.14, -ln * 0.5), Vector2(0.14, -ln * 0.5), Vector2(0.14, ln * 0.5 - 0.06 * (i % 2)), Vector2(-0.14, ln * 0.5)], 0.09, K.rp(WOOD))
		if burst < 0.5:
			for zb: float in [0.5, 1.75]:
				VL.strip(pt, Tw, c + sv * (y - 0.15) + UPZ * zb - fwd * 0.05, c + sv * (y + 0.15) + UPZ * zb - fwd * 0.05, -fwd, 0.12, K.rp(K.BRONZE))
	if plant and burst < 0.5:
		VL.breach_charge(pt, Tw, c - fwd * 0.1 + sv * 0.05 + UPZ * 1.35 * k / 1.22, -fwd, UPZ, 0.9 * k, gl, 1.0)
	if burst > 0.0:   # splinters
		for i in 10:
			var dr := (fwd * (0.4 + H.rnd(9000 + i)) + sv * (H.rnd(9010 + i) - 0.5) * 1.6 + UPZ * (H.rnd(9020 + i) - 0.3)).normalized()
			H.shard_n(pt, Tw, c + UPZ * (0.6 + 1.4 * H.rnd(9030 + i)) + dr * burst * (0.6 + 1.2 * H.rnd(9040 + i)), dr.cross(UPZ) + Vector3(0.01, 0.01, 0), dr, H.blade(0.06, 0.3, 0.8, 9050 + i), 0.02, K.rp(WOOD))


## Concept-sheet poses: turnaround (neutral) and five key sets (breach shown in two beats). Arms solved onto the shotgun.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.4, "tongue": 0.6, "lean": 0.1, "crouch": 0.2, "hp": 0.1, "twist": 0.6, "hy": -0.5,
			"grip": Vector3(0.28, 0.12, -0.6), "aim": Vector3(1, -0.12, -0.32)},
		"shotgun_blast": {"flare": 0.9, "jaw": 0.7, "tongue": 0.0, "hp": 0.0, "lean": 0.22, "crouch": 0.35, "twist": 0.6, "hy": -0.55, "ph": 0.3, "stride": 1.1,
			"grip": Vector3(0.32, 0.14, -0.38), "aim": Vector3(1, -0.15, -0.04), "fire": 1.0, "spread": 1.0},
		"glaive_strike": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "neck": 0.4, "hp": -0.05, "lean": 0.3, "crouch": 0.4, "twist": -0.4, "ph": 0.35, "stride": 1.2,
			"ra": [0.2, 0.3, 0.7], "cd": Vector3(1, 0.2, -0.6), "cdw": 1.2, "la": [1.45, 0.55, 0.15], "gl_hand": 1.0, "arc": [-1.7, 0.7, "h", 1.9, 1.15], "hit": 0.45},
		"breach_plant": {"flare": 0.7, "jaw": 0.3, "tongue": 0.5, "hp": 0.15, "lean": 0.3, "crouch": 0.45, "kneel": 0.7, "twist": -0.15, "hy": 0.1,
			"ra": [0.15, 0.25, 1.0], "cd": Vector3(1, 0.3, -0.7), "cdw": 1.0, "la": [1.3, 0.5, 0.3], "charges": 2, "gate": 1.55, "plant": true},
		"breach_charge": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "hp": -0.1, "lean": 0.55, "crouch": 0.45, "twist": 0.6, "hy": -0.5, "ph": 0.3, "stride": 1.6, "lift": 0.25,
			"grip": Vector3(0.3, 0.12, -0.45), "aim": Vector3(1, -0.15, -0.12), "charges": 2, "gate": 1.7, "burst": 1.0, "blast": [2.3, 0.6], "dust": 0.7},
		"glaive_guard": {"flare": 1.0, "jaw": 0.45, "tongue": 0.0, "hp": 0.1, "lean": 0.18, "crouch": 0.45, "twist": 0.25, "hy": -0.2, "ph": 0.5, "stride": 0.8,
			"ra": [0.3, 0.15, 1.15], "cd": Vector3(1, 0.1, -0.15), "cdw": 0.8, "la": [0.95, -0.15, 1.2], "gl_hand": 1.0, "gd": Vector3(0.25, 1.0, 0.28), "gside": Vector3(1, 0, 0.3)},
	}


## In-game animated sets (shot list viper_breacher): idle, walk, shotgun_blast, glaive_strike, breach_charge, glaive_guard,
## death. (The gate prop is concept-only; in game the charge goes on whatever is targeted.)
static func sets() -> Dictionary:
	var P := poses()
	var nu: Dictionary = AL.with(P.neutral, {"aim": AIMN})   # s12b: neutral carry aimed 0.1 up (was -0.32: the muzzle projected onto the ground line in facings 0-1, strut)
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nu, {"bob": 0.012 * sin(t), "flare": 0.38 + 0.06 * sin(t), "tongue": [0.7, 0.0, 0.85, 0.15][j], "tail": 0.3 * sin(t), "hy": -0.5 + 0.12 * sin(t)}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nu, {"ph": j / 8.0, "stride": 0.95, "lift": 0.28, "bob": 0.03 * cos(2.0 * t), "lean": 0.15, "crouch": 0.15, "tail": 0.4 * sin(t),
			"hy": -0.5 + 0.08 * sin(t), "tongue": 0.6 if j % 4 < 2 else 0.0}))
	# shotgun blast: shoulders it (hood flares, drum glows = wind-up), blast, recoil, rack the pump, second blast, recover
	var sb: Dictionary = P.shotgun_blast
	var aim := AL.with(sb, {"fire": null, "spread": null})
	var blast: Array = [AL.mix(nu, aim, 0.5), aim, sb, AL.with(sb, {"fire": 0.4, "spread": 1.8, "lean": 0.1, "hp": 0.1}), AL.with(aim, {"pump": 1.0}), AL.mix(aim, nu, 0.5)]
	# glaive strike: glaive drawn into the left claw, cocked back across the chest (wind-up), horizontal sweep, impact
	var gs: Dictionary = P.glaive_strike
	var cock := AL.with(gs, {"la": [0.5, 0.75, 1.6], "twist": 0.4, "arc": null, "hit": null, "ph": 0.2, "stride": 0.9})
	var strike: Array = [AL.with(AL.mix(nu, cock, 0.4), {"grip": null, "aim": null, "ra": gs.ra, "cd": gs.cd, "gl_hand": 1.0}), cock,
		AL.with(gs, {"hit": null, "arc": [-1.7, 0.2, "h", 1.9, 1.15], "la": [1.2, 0.75, 0.6], "twist": 0.0}), gs,
		AL.with(AL.mix(gs, nu, 0.35), {"arc": null, "hit": null, "grip": null, "aim": null}), AL.with(AL.mix(gs, nu, 0.8), {"arc": null, "hit": null, "gl_hand": null})]
	# breach charge (signature): pulls a charge, kneels and slams it on the target (arming eye glows), steps back,
	# blast, charges through the breach shotgun-first
	var bp: Dictionary = P.breach_plant
	var bc: Dictionary = P.breach_charge
	var plant := AL.with(bp, {"gate": null, "plant": null, "charge_hand": 1.0, "armed": 1.0})
	var breach: Array = [
		AL.with(nu, {"grip": null, "aim": null, "ra": bp.ra, "cd": bp.cd, "la": [0.4, -0.3, 1.3], "charge_hand": 1.0, "charges": 2}),
		AL.with(plant, {"kneel": 0.3, "la": [0.9, 0.05, 0.8]}),
		plant,
		AL.with(nu, {"crouch": 0.5, "lean": 0.0, "charges": 2, "hp": 0.2}),
		AL.with(bc, {"burst": null, "gate": null, "blast": [2.0, 0.6], "dust": null, "lean": 0.2, "stride": 0.8}),
		AL.with(bc, {"gate": null, "burst": null, "blast": [2.0, 1.1]}),
		AL.with(bc, {"gate": null, "burst": null, "blast": null, "ph": 0.8}),
		AL.with(AL.mix(bc, nu, 0.6), {"gate": null, "burst": null, "blast": null, "dust": null, "charges": 2}),
	]
	# glaive guard: glaive across the body as a parry bar, shotgun braced at the hip; holds
	var gd: Dictionary = P.glaive_guard
	var guard: Array = []
	for j in 4:
		guard.append(AL.with(AL.mix(AL.with(nu, {"grip": null, "aim": null, "ra": gd.ra, "cd": gd.cd, "la": [0.4, -0.2, 1.0], "gl_hand": 1.0, "gd": gd.gd, "gside": gd.gside}), gd, [0.0, 0.55, 0.9, 1.0][j]), {}))
	# death: blown back, knees buckle, falls; the shotgun slips to one claw; runes fade
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		var ra0: Array = (_hold(nu).ra as Array)
		var la0: Array = (_hold(nu).la as Array)
		death.append(AL.with(nu, {"grip": null, "aim": null, "crouch": [0.2, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [1.0, 0.7, 0.45, 0.3, 0.2, 0.15][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.1 - 0.1 * f,
			"cd": Vector3(1, -0.1, -0.3).lerp(Vector3(0.2, 1.0, -0.2), f), "twist": 0.6 * (1.0 - f),
			"ra": [float(ra0[0]) + 1.0 * f, float(ra0[1]) + 1.2 * f, float(ra0[2]) * (1.0 - 0.5 * f)], "la": [float(la0[0]) + 0.5 * f, float(la0[1]) + 1.2 * f, float(la0[2]) * (1.0 - 0.6 * f)]}))
	# ---- s12b (M8 sprite stage; probes scratch/s12b_v1..v5.log, tool scratch/s12b_sweep.gd): move / angle fixes only.
	# TEL: the kit tail is carried low by pitch (VL.tail_carry, as the s11g Tactician / s12 Shade): leaning, it stood up beside
	# the blade-hood (upright-near-head, facings 0-1). SL*: the slung glaive lies near level across the lower back (hanging,
	# its tip read as a strut in facings 5-7; raised further it rose over the hood seen from the front-right, facing 1).
	# Glaive strike (as the s11f Heavy): the glaive sweeps LEVEL at chest height round the right side (gdir; raised and
	# forward it stood over the hood seen from behind, facings 5-6), the one-handed shotgun is held low across the body,
	# muzzle to the left (LO; hanging forward-down it reached below the ground line in facings 0-1), neck and lean 0 (with
	# the head low, body part 7 rose over the hood seen from the front, facings 0-1). Breach: the one-handed shotgun is held across the body
	# (LO / LO2), the charge is set higher (it reached the ground band in facings 1-2), the carry aims up (AIMB). Guard: the
	# parry bar is turned 0.25 back, near level (gd z 0.05; rising to the right it stood over the hood seen from behind,
	# facing 4; dead level, frame 0 put its tip in the ground band in facings 0 and 7),
	# the hip shotgun lifted (tilt 0.4). Death: the arms flop out to the ground (the Tactician / Heavy / Shade fix), the
	# shotgun slips out low to the right, muzzle lifted while the Breacher still stands (tilt).
	const TEL := -0.2
	var LO := {"cd": Vector3(-0.3, -1.0, 0.3), "cdw": 4.0}
	var LO2 := {"cd": Vector3(-0.3, -1.0, 0.5), "cdw": 4.0}
	var LAC := [0.5, 0.75, 1.9]
	var GDIR := [Vector3(-0.707, 0.707, 0.2), Vector3(-0.707, 0.707, 0.15), Vector3(0.0, 1.0, 0.1), Vector3(0.5, 0.866, 0.1), Vector3(0.342, 0.94, 0.1)]
	idle = idle.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "sling": 0.25}))
	walk = walk.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "sling": 0.25}))
	blast = blast.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "sling": 0.25}))
	for j in 5:
		strike[j] = AL.with(strike[j], AL.with(LO, {"tail_el": TEL, "la": LAC, "gdir": GDIR[j], "neck": 0.0, "lean": 0.0}))
	strike[2] = AL.with(strike[2], {"arc": [1.5, 2.4, "h", 1.9, 1.15]})
	strike[3] = AL.with(strike[3], {"arc": [1.0, 2.4, "h", 1.9, 1.15]})
	strike[5] = AL.with(strike[5], {"tail_el": TEL, "sling": 0.1, "neck": 0.0, "lean": 0.0})
	breach[0] = AL.with(breach[0], AL.with(LO, {"tail_el": TEL, "sling": 0.0}))
	breach[1] = AL.with(breach[1], AL.with(LO2, {"tail_el": TEL, "sling": 0.0, "la": [0.9, 0.05, 1.2]}))
	breach[2] = AL.with(breach[2], AL.with(LO2, {"tail_el": TEL, "sling": 0.0}.merged(BC2)))
	breach[3] = AL.with(breach[3], {"tail_el": TEL, "sling": 0.0})
	for j in [4, 5, 6]:
		breach[j] = AL.with(breach[j], {"tail_el": TEL, "sling": -0.1, "aim": AIMB})
	breach[7] = AL.with(breach[7], {"tail_el": TEL, "sling": 0.0})
	guard = guard.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL, "gd": Vector3(-0.25, 1.0, 0.05), "tilt": 0.4}))
	var ra0: Array = (_hold(nu).ra as Array)
	var la0: Array = (_hold(nu).la as Array)
	for j in death.size():
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		var flop := Vector3(-0.25, 0.9, 0.3)
		var ra: Vector3 = Vector3(ra0[0], ra0[1], ra0[2]).lerp(flop, f)
		var la: Vector3 = Vector3(la0[0], la0[1], la0[2]).lerp(flop, f)
		death[j] = AL.with(death[j], {"ra": [ra.x, ra.y, ra.z], "la": [la.x, la.y, la.z], "sling": 0.25, "cd": Vector3(1, -0.1, -0.3).lerp(Vector3(0.2, 1.0, -0.6), f), "tilt": [0.6, 0.6, 0.6, 0.0, 0.0, 0.0][j]})
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"shotgun_blast": {"kind": "attack", "fps": 10, "loop": false, "frames": blast},
		"glaive_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": strike},
		"breach_charge": {"kind": "signature", "fps": 9, "loop": false, "frames": breach},
		"glaive_guard": {"kind": "defense", "fps": 8, "loop": false, "frames": guard},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit pieces alone for the sheet's close-up panels (and b7's MK2 shotgun for the before / after check).
static func kit() -> Dictionary:
	var kk := 3.42 / 2.8
	return {
		"shotgun": func(S: Array) -> void:
			VL.plasma_shotgun3(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"sc": GSC}),
		"shotgun_mk2": func(S: Array) -> void:
			VL.plasma_shotgun2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"sc": GSC}),
		"charges": func(S: Array) -> void:
			var Tw := M.pose(Vector2.ZERO, 0.0)
			var pt := M.part(S, 1)
			VL.breach_charge(pt, Tw, Vector3(-0.5, 0.0, 0.6), Vector3(0.25, 1, 0).normalized(), UPZ, kk * 2.2, 1.0, 0.0)
			VL.breach_charge(pt, Tw, Vector3(-1.0, 0.0, 0.6), Vector3(0.25, 1, 0).normalized(), UPZ, kk * 2.2, 1.0, 1.0)
			VL.bone_glaive(S, Tw, Vector3(0.9, 0.0, 0.6), Vector3(1, 0, 0.02).normalized(), Vector3(0, 0, -1), kk, 0.45, 0.6, 1.0),
	}
