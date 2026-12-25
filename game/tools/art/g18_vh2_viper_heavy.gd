extends RefCounted
## G18 Vhessar v2 M8, Viper Heavy (builder b7): the Viper caste's heavy-firepower warrior. Owner M8 interview: WQ0 ("one
## with heavy firepower"), WQ1 a + b + c (special-forces power armour, hunter camo cloak + bone blades, bronze-black
## war-guard finish), WQ2 (armoured blade-hood, no horns; advanced guns; owner 03:32 "guns wayyy better"), WQ3 (bone glaive
## or blade for every warrior). Shot list: rotary plasma cannon, shoulder missile pod, bone glaive; 3.1 m. Body: shared
## predator kit (Q1 Q2 Q9), read-only; caste look and MK2 guns from g18_vh2_viper_lib.gd.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_armour_lib.gd")
const HL = preload("res://tools/art/g18_vh2_harness_lib.gd")
const VL = preload("res://tools/art/g18_vh2_viper_lib.gd")

const NAME := "Viper Heavy"
const SIZE_M := 3.1
const CELL := Vector2i(152, 116)   # s11c: was 104 x 88 / (46, 62); the in-flight missiles (3.2-3.6 m) and the 2.6 m strikes need the room
const PIV := Vector2(76, 82)

const SPRITE_CANVAS := Vector2i(100, 66)
## predator params: the bulkiest Viper; hood_w / hood_h hide the kit hood (the blade-hood vh_w x vh_h replaces it)
const SP := {"h": 3.53, "bulk": 1.3, "hood_w": 0.24, "hood_h": 0.3, "vh_w": 1.3, "vh_h": 0.84, "tail": 1.05, "hunch": 0.15, "head_k": 1.3, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)


## a: predator pose keys + two (1: cannon in both hands, the left on the top carry handle), cd / cdw (one-handed: nudge
## the forearm line), spin (barrel angle), heat 0..1, open 0..1 (pod hatch), gl_hand (1: glaive in the left hand, else
## slung across the lower back). FX: fire 0..1 (flash + plasma bolts), launch [d, ...] (missiles at distance d m),
## blast [distance, radius], arc, hit, dust.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var n0 := S.size()
	var r := VL.body(S, T, SP, a, {"wt": 1.25, "seed": 8000})
	if a.has("tail_el"):   # s11i (ORCH sweep.gap2, board seq 560): carry the tail low by pitch (VL.tail_carry), sprite sets only
		r["tail_carry"] = VL.tail_carry(S, n0, r, SP, float(a.tail_el))
	var k: float = r.k
	var bu := float(SP.bulk)
	var Tw: Dictionary = r.Tw
	var Tb: Dictionary = r.T
	var yaw := float(T.yaw)
	var gl: float = r.gl
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	VL.cloak(S, r, SP, {"len": 0.12, "side": 0.4, "a0": 1.05, "cols": 8, "seed": 8050, "tear": 0.3})
	# ---- shoulder missile pod (shot list) on a bronze strut behind the right shoulder, clear of the hood
	var pc := M.wm(Tb, Vector3(-0.34 * k, 0.5 * k * bu, 1.0 * k) + (a.get("pod", Vector3.ZERO) as Vector3) * k)   # s11b: "pod" (sprite sets) lowers the mount
	var op := float(a.get("open", 0.0))
	var pf := (fwd + UPZ * 0.28 * op).normalized()
	var mouths := VL.missile_pod2(S, Tw, pc, pf, UPZ, 0.9 * k, {"glow": gl, "open": op})
	var sp := M.part(S, 1, 0.03)
	var sp0 := M.wm(Tb, K.torso_pt(k, bu, 0.78, 0.35, 1.2))
	VL.slab(sp, Tw, VL.gframe(sp0, pc - sp0, UPZ), 0.0, sp0.distance_to(pc) * 0.85, 0.0, 0.0, 0.05 * k, 0.07 * k, 0.02 * k, K.rp(K.BRONZE))
	r["mouths"] = mouths
	# ---- rotary plasma cannon (shot list): right hand on the rear grip, left on a top carry handle over the drum
	var rh: Vector3 = r.rh
	var lh: Vector3 = r.lh
	var sc := 0.8 * k
	var d: Vector3 = r.rf
	if a.has("cd"):
		var cd: Vector3 = a.cd
		d = (d + cd.normalized().rotated(UPZ, yaw) * float(a.get("cdw", 0.6))).normalized()
	if float(a.get("two", 0.0)) > 0.5 and rh.distance_to(lh) > 0.2 * k:
		d = (lh - rh - UPZ * 0.36 * sc).normalized()
	var feed := M.wm(Tb, K.torso_pt(k, bu, 0.55, 0.5, 1.25))
	var cn := VL.rotary_cannon2(S, Tw, rh, d, UPZ, k, {"glow": gl, "spin": float(a.get("spin", 0.0)), "heat": float(a.get("heat", 0.0)), "feed": feed})
	r["cannon"] = cn
	var F: Dictionary = cn.F
	var Fs := {"o": rh, "f": (F.f as Vector3) * sc, "s": (F.s as Vector3) * sc, "u": (F.u as Vector3) * sc}
	var hp := M.part(S, 1, 0.045)
	for x: float in [0.22, 0.42]:   # top carry handle posts + bar (the support hand's grip)
		VL.slab(hp, Tw, Fs, x - 0.02, x + 0.02, 0.0, 0.33, 0.02, 0.05, 0.008, K.rp(K.ALLOY_K))
	VL.slab(hp, Tw, Fs, 0.2, 0.44, 0.0, 0.38, 0.022, 0.022, 0.008, K.rp(K.BRONZE_L))
	# ---- bone glaive (WQ3): in the left claw, or slung across the lower back, blade down at the right hip
	if float(a.get("gl_hand", 0.0)) > 0.5:
		var gd: Vector3 = (r.lf as Vector3) * 0.3 + fwd * 0.85 + UPZ * (0.15 + float(a.get("glift", 0.0)))   # s11b: glift (sprite sets) raises the glaive head
		if a.has("gyaw"):   # s11d: gyaw (sprite sets) turns the glaive head out to the left (+); seen from behind, pointing forward-up it stood as a pole over the hood
			gd = gd.rotated(UPZ, -float(a.gyaw))
		if a.has("gdir"):   # s11f: gdir (sprite sets) sets the glaive head direction in the body frame (x forward, y = sv (the right-hand side), z up): carried level / low like the approved GLAIVE STRIKE panel (raised, it stood over the hood seen from behind)
			var gv3: Vector3 = a.gdir
			gd = fwd * gv3.x + sv * gv3.y + UPZ * gv3.z
		r["glaive"] = VL.bone_glaive(S, Tw, lh, gd.normalized(), -UPZ, k, 0.55, 0.75, gl)
	else:
		var gg := M.wm(Tb, K.torso_pt(k, bu, 0.32, 0.0, 1.45))
		var sd: Vector3 = sv - fwd * 0.25 - UPZ * 0.35
		if a.has("sling"):   # s11b: sprite sets sling it level-ish across the lower back (head rise "sling"); hanging, its head read as a strut
			sd = sv - fwd * 0.25 + UPZ * float(a.sling)
		r["glaive"] = VL.bone_glaive(S, Tw, gg, sd.normalized(), -UPZ - fwd * 0.3, k, 0.55, 0.5, gl)
	# ---- FX
	if K.FX:
		var mz: Vector3 = cn.muzzle
		var md: Vector3 = cn.dir
		if a.has("fire"):
			VL.flash(S, Tw, mz, md, 0.5 * float(a.fire), 8100)
			for i in 3:
				var jit := sv * (0.08 * (H.rnd(8110 + i) - 0.5)) + UPZ * (0.06 * (H.rnd(8120 + i) - 0.5))
				var rc := float(a.get("reach", 1.0))   # s11c: "reach" (sprite sets) pulls the bolts in (cell size; far bolts rose over the hood on screen)
				VL.bolt(S, Tw, mz + md * (0.6 + 1.1 * i) * rc + jit, md, 0.7 * minf(1.0, rc + 0.3), 0.06)
		if a.has("launch"):
			var dl := float(a.launch)
			for i in mouths.size():
				var m0: Vector3 = mouths[i]
				var t := dl * (0.85 + 0.3 * H.rnd(8130 + i))
				var ms := sv * float(a.get("mspl", 0.0))   # s11c: "mspl" (sprite sets) splays the flight path outward (right), off the head column on screen
				var dir := (pf + ms + UPZ * (0.35 - 0.06 * t) + sv * 0.05 * (H.rnd(8140 + i) - 0.5)).normalized()
				VL.missile(S, Tw, m0 + (pf + ms) * t + UPZ * (0.35 * t - 0.03 * t * t), dir, k)
			if dl < 1.0:
				VL.flash(S, Tw, pc + pf * 0.35 * k, -pf, 0.5, 8150)
		if a.has("blast"):
			var bl: Array = a.blast
			var bs := sv * float(a.get("bside", 0.0))   # s11c: "bside" (sprite sets) moves both blasts sideways (right), off the head column on screen
			HL.blast(S, Tw, base + fwd * float(bl[0]) + bs, float(bl[1]), 8160)
			HL.blast(S, Tw, base + fwd * (float(bl[0]) + 1.2) + sv * 1.0 + bs, float(bl[1]) * 0.8, 8170)
		if a.has("arc"):
			var ar: Array = a.arc
			var c := M.wm(Tw, base + Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
			var e2 := sv if String(ar[2]) == "h" else UPZ
			for i in 2:
				HL.arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)
		if a.has("hit"):
			AL.burst(S, Tw, (r.glaive as Dictionary).tip, float(a.hit), 8180)
		if a.has("dust"):
			HL.grit(S, Tw, base, k, float(a.dust), 8190)
	return r


## Concept-sheet poses: turnaround (neutral) and the four key sets. Arm angles solved so both hands sit on the cannon.
static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.4, "tongue": 0.6, "lean": 0.12, "crouch": 0.2, "hp": 0.1, "twist": 0.5, "hy": -0.4, "ra": [-0.02, -0.57, 1.02], "la": [0.56, -0.78, 0.79], "two": 1.0},
		"rotary_plasma": {"flare": 0.85, "jaw": 0.7, "tongue": 0.0, "hp": 0.0, "twist": 0.5, "hy": -0.45, "lean": 0.2, "crouch": 0.35, "ph": 0.3, "stride": 1.0,
			"ra": [0.04, -0.61, 1.04], "la": [0.67, -0.79, 0.79], "two": 1.0, "spin": 3.0, "heat": 0.8, "fire": 1.0},
		"glaive_strike": {"flare": 1.0, "jaw": 1.0, "tongue": 0.0, "neck": 0.4, "hp": -0.05, "lean": 0.3, "crouch": 0.4, "twist": -0.4, "ph": 0.35, "stride": 1.2,
			"ra": [0.2, 0.3, 0.7], "cd": Vector3(1, 0.2, -0.35), "cdw": 1.2, "la": [1.45, 0.55, 0.15], "gl_hand": 1.0, "arc": [-1.7, 0.7, "h", 2.0, 1.2], "hit": 0.45},
		"missile_pod": {"flare": 0.9, "jaw": 0.5, "tongue": 0.0, "hp": 0.1, "twist": 0.5, "hy": -0.45, "lean": 0.3, "crouch": 0.6, "ph": 0.35, "stride": 1.3,
			"ra": [-0.01, -0.67, 1.17], "la": [0.68, -0.83, 0.88], "two": 1.0, "open": 1.0, "launch": 2.2, "dust": 0.6},
		"brace": {"flare": 1.0, "jaw": 0.4, "tongue": 0.0, "hp": 0.2, "twist": 0.5, "hy": -0.45, "lean": 0.3, "crouch": 0.6, "ph": 0.6, "stride": 1.3, "tail": 0.5,
			"ra": [-0.01, -0.67, 1.17], "la": [0.68, -0.83, 0.88], "two": 1.0},
	}


## In-game animated sets (shot list viper_heavy): idle, walk, rotary_plasma, glaive_strike, missile_pod, brace, death.
static func sets() -> Dictionary:
	var P := poses()
	# s11c (M8 sprite sweep, scratch/s11c_sweep.gd): the sprite sets move or angle parts only; poses() (the approved
	# concept poses) is untouched. POD: the shoulder pod mount sits lower and further forward on its strut (it rose above
	# the blade-hood on screen in facing 1). LA2: the support arm is raised so the two-hand cannon (it follows the claw on
	# the carry handle) rides at a high port (level, it projected down past the feet in facings 0-1). sling: the slung
	# glaive lies near level across the lower back (hanging, its head read as a strut at the right hip, facings 6-7).
	var POD := Vector3(0.3, 0.1, -0.45)
	var LA2 := [0.76, -0.9, 0.79]
	var nu: Dictionary = AL.with(P.neutral, {"pod": POD, "sling": 0.25, "la": LA2})
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(AL.with(nu, {"bob": 0.012 * sin(t), "flare": 0.38 + 0.06 * sin(t), "tongue": [0.75, 0.0, 0.9, 0.15][j], "tail": 0.3 * sin(t), "hy": -0.4 + 0.12 * sin(t), "spin": 0.3 * j}))
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(AL.with(nu, {"ph": j / 8.0, "stride": 0.9, "lift": 0.28, "bob": 0.035 * cos(2.0 * t), "lean": 0.16, "crouch": 0.2, "tail": 0.4 * sin(t),
			"hy": -0.4 + 0.08 * sin(t), "tongue": 0.7 if j % 4 < 2 else 0.0, "twist": 0.5 + 0.06 * sin(t)}))
	# rotary plasma: levels the cannon, the barrels spin up and glow (wind-up), three bursts, spin-down
	# s11c: aim 0.18 up (level, the barrels projected onto the feet in facings 0-1); bolts pulled in ("reach" 0.45: the
	# far bolts rose over the hood on screen seen from behind, facing 5, and ran out of the cell)
	# s11i (ORCH sweep.gap2, board seq 560): sling 0.25 -> 0.17, the slung glaive head (part 19) stood +0.05 m over the hood
	# at a 43 deg slant beside it in facing 2 (frames 2 / 4); at 0.1 (as brace / missile pod) its tip dipped below its root
	# on screen in facings 5-7 (strut WARN, scratch/s11i/h1), so the angle is split
	var rp: Dictionary = AL.with(P.rotary_plasma, {"pod": POD, "sling": 0.17, "la": [0.72, -0.82, 0.79], "reach": 0.45})
	var aim := AL.with(rp, {"fire": null, "spin": 0.4, "heat": 0.0})
	var rot: Array = [
		AL.mix(nu, aim, 0.5),
		AL.with(aim, {"spin": 1.6, "heat": 0.35, "flare": 0.9}),
		AL.with(rp, {"spin": 3.0}),
		AL.with(rp, {"spin": 4.3, "heat": 1.0, "fire": 0.8, "lean": 0.16}),
		AL.with(rp, {"spin": 5.6, "heat": 1.0}),
		AL.with(AL.mix(aim, nu, 0.4), {"spin": 6.5, "heat": 0.5}),
	]
	# glaive strike: the cannon drops to the right hand, the glaive comes off the back, cocked (wind-up, hood flares),
	# flat sweep, impact, follow-through, recover
	# s11c: one-handed, the cannon is held forward and steeply up at the right (hanging muzzle-down it read as a strut;
	# pointed out to the right it rose over the hood on screen in facings 3-4: HI for the draw / cock / sweep, HI3 for the
	# impact / follow-through); the glaive head is lifted (glift 0.5: lower, its tip landed on the ground line in
	# facings 1-2); the sweep arc is smaller and lower and the impact burst smaller; the neck reaches less and the
	# body leans less (neck 0.4 -> 0.2, lean 0.3 -> 0.12) and the pod sits 0.13 lower: with the head that low, the pod and
	# the top of the back rose over the hood on screen in facings 1-2
	# s11d (probes scratch/s11d_g1..g4.log, s11d_probe.gd): frames 0-4 turn the glaive head out to the left ("gyaw" 1.3 /
	# 1.3 / 0.3 / 1.8 / 1.0, glift 0.2 / 0.1 / 0.4 / 0.3 / 0.5): pointing forward-up, seen from behind (facings 5-6) it
	# stood as a vertical pole over the hood. Each value has no screen-horn hit and no strut FAIL in the probe, and of
	# those the largest screen tilt of the glaive in facings 5-7 (frame 2: the only clean setting in the grid)
	# s11f (review r8c F1 / F2; probes scratch/s11f_p1..p3.log, s11f_probe.gd): raised and turned, the glaive still stood
	# as an upright spike over the hood seen from behind (facings 5-7), and the raised one-handed cannon framed the hood
	# with it (facing 5). Frames 0-4 now carry the glaive LEVEL at chest height like the approved GLAIVE STRIKE panel's
	# flat sweep ("gdir", body frame): drawn off the back (0), cocked back across the body to the right (1), swept round
	# through the right (2) to the front-right (3, impact; the swing trail follows it, arc 0.7..2.4 rad), follow-through
	# (4); the left claw stays at chest height (la [0.5, 0.75, 1.9]). Pointing forward or left, a level glaive either rose
	# over the hood seen from behind or reached the ground line seen from the front (strut), so the sweep runs on the
	# right. LO: the one-handed cannon is held low across the body, muzzle to the left (cd (-0.3, -1, 0.3)).
	var HI := {"cd": Vector3(0.8, 0.2, 0.8), "cdw": 4.0}
	var HI3 := {"cd": Vector3(0.6, 0.5, 0.8), "cdw": 4.0}
	var gs: Dictionary = AL.with(P.glaive_strike, AL.with(HI3, {"pod": POD + Vector3(0, 0, -0.13), "sling": 0.25, "glift": 0.5, "tail": 0.3, "neck": 0.2, "lean": 0.12, "arc": [-1.7, 0.7, "h", 1.4, 0.9], "hit": 0.2}))
	var cock := AL.with(gs, {"la": [0.5, 0.75, 1.9], "twist": 0.45, "arc": null, "hit": null, "ph": 0.2, "stride": 0.9})
	var LO := {"cd": Vector3(-0.3, -1.0, 0.3), "cdw": 4.0}
	var LAC := [0.5, 0.75, 1.9]
	var gla: Array = [
		AL.with(AL.mix(nu, cock, 0.4), LO.merged({"gl_hand": 1.0, "two": 0.0, "gdir": Vector3(-0.707, 0.707, 0.2)})),
		AL.with(cock, LO.merged({"gdir": Vector3(-0.707, 0.707, 0.15)})),
		AL.with(gs, LO.merged({"hit": null, "arc": [1.5, 2.4, "h", 1.4, 0.9], "la": LAC, "twist": 0.0, "gdir": Vector3(0.0, 1.0, 0.1)})),
		AL.with(gs, LO.merged({"la": LAC, "arc": [0.7, 2.4, "h", 1.4, 0.9], "gdir": Vector3(0.707, 0.707, 0.0)})),
		AL.with(AL.mix(gs, nu, 0.35), LO.merged({"gl_hand": 1.0, "arc": null, "hit": null, "two": 0.0, "la": LAC, "gdir": Vector3(0.342, 0.94, 0.1)})),   # merged() keeps the nulls (AL.with drops them)
		AL.with(AL.mix(gs, nu, 0.8), {"arc": null, "hit": null, "ra": nu.ra, "la": LA2, "neck": null, "two": 1.0, "gl_hand": 0.0, "sling": 0.1}),   # s11f: sling 0.25 -> 0.1 (the slung glaive head reached the hood-top line in facing 2, s11f_p4.log); s11: the mixed arc lost its "h" (String() error) and the hit burst lingered; s11c: back on the two-hand carry, glaive slung
	]
	# missile pod: braces, the hatch swings open (wind-up), six missiles launch, climb, strike, the hatch closes
	# s11c: the missiles fan out to the right ("mspl" 0.8) and fly 3.2 / 3.6 m in frames 3-4 (2.2 m put them over the
	# crown, 3D horn; straight ahead they rose through the head column on screen seen from behind); the strikes land
	# 2.6 m out (9-10 m needed a 300 px cell and rose far over the hood on screen in facing 5)
	var mp: Dictionary = AL.with(P.missile_pod, {"pod": POD, "sling": 0.1, "la": [0.8, -0.9, 0.88], "launch": 3.2, "mspl": 0.8})
	var pod: Array = [
		AL.with(AL.mix(nu, mp, 0.5), {"open": 0.3, "launch": null, "dust": null}),
		AL.with(mp, {"launch": null, "dust": null, "flare": 1.0}),
		AL.with(mp, {"launch": 0.4}),
		mp,
		AL.with(mp, {"launch": 3.6, "dust": null}),
		AL.with(mp, {"launch": null, "dust": null, "blast": [2.6, 0.55], "open": 0.8}),
		AL.with(mp, {"launch": null, "dust": null, "blast": [2.6, 0.7], "open": 0.4}),
		AL.with(AL.mix(mp, nu, 0.7), {"launch": null, "dust": null, "open": 0.0}),
	]
	# brace: plants wide and low behind the flared hood, cannon levelled; holds
	var bc: Dictionary = AL.with(P.brace, {"pod": POD, "sling": 0.1, "la": [0.8, -0.9, 0.88]})
	var brace: Array = []
	for j in 4:
		brace.append(AL.mix(nu, bc, [0.0, 0.55, 0.9, 1.0][j]))
	# death: hit recoil (hood snaps wide), stagger, knees buckle, falls back; the cannon slips; runes fade
	# s11c: the arms flop out to the ground (the Tactician / Marksman fix) instead of holding the cannon up after the
	# back-fall (it rose over the hood on screen, facing 4); frame 1 the cannon is flung up and out to the right
	# s11i (ORCH sweep.gap2, board seq 560): in frames 4-5 the flopped cannon (part 17) still stood +0.08..+0.29 m over the
	# fallen hood at 22-25 deg in facing 4: it now ends angled down to the ground (cd end z 0.0 -> -0.5)
	var la0: Array = LA2
	var ra0: Array = nu.ra
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var f := clampf((t - 0.2) * 1.5, 0.0, 1.0)
		death.append(AL.with(nu, {"crouch": [0.1, 0.5, 0.85, 1.0, 1.0, 1.0][j], "kneel": [0.0, 0.3, 0.8, 1.0, 1.0, 1.0][j], "fall": f, "fall_dir": 1.0,
			"glow": 1.0 - minf(1.0, t * 1.2), "hp": [-0.45, -0.25, -0.1, 0.0, 0.1, 0.15][j], "jaw": [1.0, 0.8, 0.6, 0.5, 0.45, 0.45][j],
			"flare": [1.0, 0.7, 0.45, 0.3, 0.2, 0.15][j], "tongue": [0.0, 0.0, 0.3, 0.5, 0.6, 0.6][j], "tail": 0.3 * f, "lean": 0.12 - 0.1 * f,
			"two": 1.0 if j == 0 else 0.0, "twist": 0.5 * (1.0 - f), "cd": Vector3(-0.3, 1.0, 0.7) if j == 1 else Vector3(1, 0, -0.05).lerp(Vector3(0.3, 1.0, -0.5), f), "cdw": 4.0 if j == 1 else 0.6 + 0.9 * f,
			"ra": [float(ra0[0]) + (-0.25 - float(ra0[0])) * f, float(ra0[1]) + (0.9 - float(ra0[1])) * f, float(ra0[2]) + (0.3 - float(ra0[2])) * f],
			"la": [float(la0[0]) + (-0.25 - float(la0[0])) * f, float(la0[1]) + (0.9 - float(la0[1])) * f, float(la0[2]) + (0.3 - float(la0[2])) * f]}))
	# s11i (ORCH sweep.gap2, board seq 560): the tail (part 2) stood upright +0.10..+0.34 m beside the hood in facing 0-1
	# (missile_pod 0-6, glaive_strike 3-4, 13-38 deg): both sets carry it LOW behind the body by pitch, as the Tactician /
	# Shade do (VL.tail_carry about its root to chord elevation TEL rad; sway unchanged)
	var TEL := -0.2
	gla = gla.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	pod = pod.map(func(f: Dictionary) -> Dictionary: return AL.with(f, {"tail_el": TEL}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 9, "loop": true, "frames": walk},
		"rotary_plasma": {"kind": "attack", "fps": 10, "loop": false, "frames": rot},
		"glaive_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": gla},
		"missile_pod": {"kind": "signature", "fps": 9, "loop": false, "frames": pod},
		"brace": {"kind": "defense", "fps": 8, "loop": false, "frames": brace},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


## Kit pieces alone for the sheet's close-up panels.
static func kit() -> Dictionary:
	var kk := 3.53 / 2.8
	return {
		"cannon": func(S: Array) -> void:
			VL.rotary_cannon2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, kk, {"spin": 0.3, "heat": 0.6}),
		"pod": func(S: Array) -> void:
			VL.missile_pod2(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), UPZ, 0.9 * kk, {"open": 0.8}),
		"glaive": func(S: Array) -> void:
			VL.bone_glaive(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0.6), Vector3(1, 0, 0), Vector3(0, 0, -1), kk, 0.6, 0.6, 1.0),
	}
