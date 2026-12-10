extends RefCounted
## G13 slice 5: the UA-05 Furies drone family as posable models for their full animated sheets (owner 2026-12-08:
## "Approved, start the Furies"; true scale, 8 facings for the drones, impacts made with each one's own weapons). The
## three approved types (owner: "option a b and c we NEED") as drawn in tools/art/g13_air_option_models.gd (strix,
## harpy, halo), rebuilt about their own centre so they pitch, roll and tumble about it:
##   - UA-05A Strix: loitering munition (Switchblade 600, Coyote). Tandem wings fold flat on its back in the tube (front
##     pair forward, rear pair back) and spring open after the cold-gas shot; cruciform tail. Jet driven (owner
##     2026-12-08: "furies (the 2 rocket/drones) need realistic jet propulsion no air"): a micro turbojet in the tail
##     (Coyote Block 2, Kratos micro turbojets) fed by a ventral scoop intake, hot exhaust out of a tail nozzle. It
##     comes home the way jet target drones do (BQM-167, Banshee): engine cut, a recovery parachute from the bay
##     behind the nose, so it hangs nose-up and sinks tail-first into the feed.
##     The magazine fits its nose before launch: seeker warhead (kamikaze), bomblet dispenser (6 grenades, flies home)
##     or jammer / decoy (flies home).
##   - UA-05B Harpy: hover attack drone (SQUID ballistic-launch multirotor), the mass-produced bunker-defence swarm. A
##     folded dart in the tube; four arms swing out, each fan's segmented shroud fans open round a 3-blade prop. Loads
##     2 grenades, a dive charge (kamikaze) or a jammer. No perching (owner).
##   - UA-05C Halo: ring-wing drone hunter. A dart inside a closed ring wing; no folding. Jet driven (owner, as the
##     Strix): a micro turbojet in the body, fed by two cheek intakes, its nozzle at the ring's centre with four
##     jet vanes in the exhaust that steer it, so it can stand on its jet as a tail-sitter (Anduril Roadrunner,
##     jet-vane thrust vectoring). Hovers as a tail-sitter, darts flat out; proximity charge or jammer.
## All three come home by dropping tail-first into the magazine's reload feed, nose up, the way they sit in the drum
## (the warhead Strix only when called off before it strikes). Every moving part is driven by one pose `a`:
##   kind    "strix" | "harpy" | "halo";  mode = loadout (see VARIANTS)
##   alt     height of the drone's centre above the ground pivot (m); yaw, pitch, roll about that centre (rad)
##   thr     thrust 0..1 (Strix / Halo turbojet, Harpy unused); boost 0..1 full-power dash; ph = phase 0..1
##   lit     turbojet light-off 0..1 (flame torching out of the nozzle with a puff of dark smoke)
##   chute   Strix recovery parachute 0 (packed) .. 1 (open)
##   wing    Strix wings 0 (folded flat on the back) .. 1 (open)
##   arms    Harpy arms 0 (folded along the body) .. 1 (out, shrouds open); lt = fan thrust 0..1
##   load    Harpy grenades still on the belly (0..2)
##   fall    falling grenades / bomblets: [{"x", "y", "z"}] in metres from the drone's centre, level frame
##   jam     jammer emitting 0..1 (glow on the antennae; the pulse rings are the fx_jam sheet)
##   dmg     0..2; crash {"wreck": bool}; broken = the shot-off part is gone; fx = world effects; drift = smoke lean
## Effects (air, gas, smoke, fire) are drawn only when O.air is on (see O.render_air). Team patches are team decals.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_gryphon_anim.gd")

const UH := A.UH
const UD := A.UD
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const WHITE := A.WHITE
const RED := A.RED
const AMBER := A.AMBER
const LENS := A.LENS
const OLIVE := A.OLIVE
const HAZ_Y := A.HAZ_Y
const WRECK := G.WRECK
const ALT := 3.0
const C_JAM := Color(0.62, 0.96, 1.0, 1.0)
const C_GAS := Color(0.93, 0.95, 0.97, 0.55)
const C_HOT := Color(1.0, 0.68, 0.28, 0.62)
const C_HOT_CORE := Color(1.0, 0.9, 0.6, 0.85)
const C_BOOST := Color(1.0, 0.52, 0.2, 0.42)
const C_HAZE := Color(0.78, 0.76, 0.72, 0.16)
const CHUTE := Color8(150, 138, 100)
const CHUTE_D := Color8(112, 102, 72)

## Loadout variants, one sheet set each: [sheet prefix, drone, mode, label, fps].
const VARIANTS := [
	["strix_w", "strix", 0, "Strix - seeker warhead (kamikaze, one-way)", 10],
	["strix_b", "strix", 1, "Strix - bomblet dispenser (6 grenades, flies home)", 10],
	["strix_j", "strix", 2, "Strix - jammer / decoy (flies home)", 10],
	["harpy_g", "harpy", 0, "Harpy - 2 grenades", 8],
	["harpy_d", "harpy", 1, "Harpy - dive charge (kamikaze)", 8],
	["harpy_j", "harpy", 2, "Harpy - jammer", 8],
	["halo_h", "halo", 0, "Halo - proximity charge (drone hunter)", 10],
	["halo_j", "halo", 2, "Halo - jammer", 10],
]


static func base(kind: String, mode: int) -> Dictionary:
	return {"kind": kind, "mode": mode, "alt": ALT, "yaw": 0.0, "pitch": 0.0, "roll": 0.0, "thr": 0.8, "boost": 0.0,
		"ph": 0.0, "wing": 1.0, "arms": 1.0, "lt": 1.0, "load": 2, "fall": [], "jam": 0.0, "dmg": 0, "crash": {},
		"broken": false, "fx": [], "drift": 1.0, "lit": 0.0, "chute": 0.0}


static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(T, Vector3(0, 0, float(a.alt)), float(a.yaw), float(a.pitch), float(a.roll))


## The whole scene for one frame. T = ground pose at the pivot (facing yaw already in it).
static func build(S: Array, T: Dictionary, a: Dictionary) -> void:
	var Tb := body(T, a)
	var wreck := bool(a.get("crash", {}).get("wreck", false))
	var pt := M.part(S, 1)
	match String(a.kind):
		"strix":
			_strix(pt, Tb, a, wreck)
		"harpy":
			_harpy(pt, Tb, a, wreck)
		_:
			_halo(pt, Tb, a, wreck)
	var Ty := M.sub(T, Vector3(0, 0, float(a.alt)), float(a.yaw))
	for f: Dictionary in a.get("fall", []):   # grenades / bomblets falling away (level frame, so they drop straight)
		L.cylf(pt, Ty, float(f.x) - 0.08, float(f.x) + 0.08, 0.045, float(f.z), L.rp(OLIVE), 6, {}, -1.0, float(f.y))
	_damage(pt, T, a, wreck)
	if wreck:
		var Tg := M.sub(T, Vector3.ZERO, float(a.yaw))
		A._disc(pt, Tg, Vector3(0, 0, 0.01), Vector3(0, 0, 1), 0.8, Color8(34, 31, 27), 12)   # scorch
		if bool(a.get("broken", false)):   # the shot-off piece lying beside it
			A._plate(pt, Tg, [Vector3(-0.9, 0.7, 0.03), Vector3(-0.55, 0.95, 0.03), Vector3(-0.7, 1.2, 0.03), Vector3(-1.05, 0.95, 0.03)], 0.02, L.rp(WRECK))
	for e: Dictionary in a.get("fx", []):
		_fx(pt, T if bool(e.get("ground", false)) else Tb, e)


## Nothing to draw: the drones are uncrewed (kept so the sheet script can call it as for the others).
static func people(_S: Array, _T: Dictionary, _a: Dictionary, _hk: float, _o: Vector2) -> void:
	pass


## World effects: the cold-gas launch puff out of the portal (gas), else as the Gryphon (fireball, smoke, dust).
static func _fx(pt: Dictionary, T: Dictionary, e: Dictionary) -> void:
	if not O.air:
		return
	if String(e.k) == "gas":
		var t := float(e.get("t", 0.0))
		var r := float(e.get("r", 0.6))
		for i in 6:
			var q := TAU * i / 6.0 + 0.4
			var u := 0.3 + t
			G._puff(pt, T, Vector3(cos(q) * r * u, sin(q) * r * u, 0.15 + t * 0.9 + 0.2 * sin(q * 2.0)), r * (0.35 + 0.5 * t), Color(C_GAS.r, C_GAS.g, C_GAS.b, C_GAS.a * (1.0 - t * 0.7)))
		if t < 0.4:   # the plume shooting up out of the tube behind the drone
			G._puff(pt, T, Vector3(0, 0, 0.9), r * 0.45, Color(1, 1, 1, 0.55))
		return
	G._fx(pt, T, e)


# ------------------------------------------------------------------ UA-05A Strix
static func _strix(pt: Dictionary, T: Dictionary, a: Dictionary, wreck: bool) -> void:
	var h: Array = L.rp(WRECK if wreck else UH)
	var hd: Array = L.rp(WRECK if wreck else UD)
	var mode := int(a.mode)
	L.cylf(pt, T, -0.85, 0.55, 0.1, 0.0, h, 10)
	_snose(pt, T, mode, float(a.jam), wreck)
	L.ring(pt, T, 0.55, 0.0, 0.1, Color8(60, 56, 50) if wreck else HAZ_Y, 10)
	for k in 4:   # cruciform tail fins (inside the tube diameter, so they never fold)
		var t := TAU * (k + 0.5) / 4.0
		var u := Vector3(0, cos(t), sin(t))
		M.prism(pt, T, [Vector3(-0.55, 0, 0) + u * 0.09, Vector3(-0.85, 0, 0) + u * 0.09, Vector3(-0.9, 0, 0) + u * 0.24, Vector3(-0.75, 0, 0) + u * 0.24],
			u.cross(Vector3(1, 0, 0)) * 0.012, hd)
	# micro turbojet: ventral scoop intake under the belly, the engine section tapering to its nozzle at the tail
	L.bx(pt, T, -0.35, 0.05, -0.055, 0.055, -0.14, -0.06, hd, Vector3(0.0, 0.08, 0.0))
	M.dpoly(pt, T, [Vector3(0.051, -0.045, -0.135), Vector3(0.051, 0.045, -0.135), Vector3(0.051, 0.045, -0.075), Vector3(0.051, -0.045, -0.075)], DARK, Vector3(1, 0, 0))
	L.cylf(pt, T, -1.0, -0.85, 0.095, 0.0, L.rp(WRECK if wreck else STEEL_D), 10, {}, 0.07)
	A._disc(pt, T, Vector3(-1.005, 0, 0), Vector3(-1, 0, 0), 0.055, Color8(26, 24, 22), 10)
	if not wreck:
		_turbojet(pt, T, Vector3(-1.01, 0, 0), Vector3(-1, 0, 0), 0.07, 1.1, a)
	if float(a.chute) > 0.0:
		_chute(pt, T, a)
	# tandem wings on hinges at their roots: folded, the front pair points forward and the rear pair back, flat on the
	# back (stacked); wing 1 = sprung open
	var w := G._sm(clampf(float(a.wing), 0.0, 1.0))
	for s: float in [-1.0, 1.0]:
		var st := 0.014 if s > 0.0 else 0.0
		var Tf := A._pv(T, Vector3(0.33, s * 0.05, 0.11), Vector3.ZERO, -s * PI * 0.5 * (1.0 - w))
		A._plate(pt, Tf, [Vector3(0.42, s * 0.05, 0.12 + st), Vector3(0.36, s * 0.62, 0.12 + st), Vector3(0.24, s * 0.62, 0.12 + st), Vector3(0.24, s * 0.05, 0.12 + st)], 0.015, h)
		if s > 0.0 and bool(a.get("broken", false)):
			continue   # the right rear wing was shot away
		var Tr := A._pv(T, Vector3(-0.25, s * 0.05, 0.13), Vector3.ZERO, s * PI * 0.5 * (1.0 - w))
		A._plate(pt, Tr, [Vector3(-0.25, s * 0.05, 0.135 + st), Vector3(-0.32, s * 0.75, 0.135 + st), Vector3(-0.47, s * 0.75, 0.135 + st), Vector3(-0.42, s * 0.05, 0.135 + st)], 0.015, h)
		if not wreck:
			A._team(pt, Tr, [Vector3(-0.29, s * 0.5, 0.137 + st), Vector3(-0.31, s * 0.7, 0.137 + st), Vector3(-0.46, s * 0.7, 0.137 + st), Vector3(-0.44, s * 0.5, 0.137 + st)])


## Micro turbojet exhaust from m along dir (nozzle radius r, plume length ln at full thrust): a glowing nozzle, a short
## orange sheath and yellow core flickering with ph, a longer afterburning-style tongue at boost, and a faint grey heat
## haze trailing behind. lit = light-off: flame torching out with a puff of dark smoke as the engine catches.
static func _turbojet(pt: Dictionary, T: Dictionary, m: Vector3, dir: Vector3, r: float, ln: float, a: Dictionary) -> void:
	if not O.air:
		return
	var th := float(a.thr)
	var lit := float(a.get("lit", 0.0))
	var ph := float(a.ph)
	var d := dir.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	sd = Vector3(0, 1, 0) if sd.length() < 0.1 else sd.normalized()
	var uz := sd.cross(d).normalized()
	if lit > 0.0:
		G._puff(pt, T, m + d * 0.25, 0.12 + 0.16 * lit, Color(0.2, 0.19, 0.18, 0.6 * lit))
		G._puff(pt, T, m + d * 0.5, 0.16 + 0.2 * lit, Color(0.3, 0.29, 0.28, 0.4 * lit))
		G._puff(pt, T, m + d * 0.1, 0.07 + 0.06 * lit, Color(1.0, 0.6, 0.2, 0.9))
	if th <= 0.02:
		return
	var bo := float(a.get("boost", 0.0))
	var k := th * (0.88 + 0.12 * sin(ph * TAU * 3.0))
	var l := ln * k
	for i in 3:   # heat haze
		G._puff(pt, T, m + d * (l * (1.15 + 0.6 * i)), r * (2.2 + 1.4 * i), Color(C_HAZE.r, C_HAZE.g, C_HAZE.b, 0.09 * th * (1.0 - 0.25 * i)))
	var w := r * 1.5
	for q: Vector3 in [sd, uz]:   # sheath swelling a little past the nozzle, then the core
		if bo > 0.0:
			M.dpoly(pt, T, [m + q * w, m + d * l * 0.4 + q * w * 1.25, m + d * l * (1.0 + 0.9 * bo), m + d * l * 0.4 - q * w * 1.25, m - q * w], C_BOOST)
		M.dpoly(pt, T, [m + q * r * 1.1, m + d * l * 0.35 + q * w, m + d * l, m + d * l * 0.35 - q * w, m - q * r * 1.1], C_HOT)
		M.dpoly(pt, T, [m + q * r * 0.7, m + d * l * 0.25 + q * r * 0.8, m + d * l * 0.6, m + d * l * 0.25 - q * r * 0.8, m - q * r * 0.7], C_HOT_CORE)
	G._puff(pt, T, m + d * 0.02, r * 1.5, Color(1.0, 0.82, 0.45, 0.85 * th))


## Strix recovery parachute out of the bay behind the nose, its riser attached ahead of the wings, so the drone hangs
## nose-up under it. chute 0..1: the pack streams out, then the canopy fills. Drawn in the level frame above the drone.
static func _chute(pt: Dictionary, Tb: Dictionary, a: Dictionary) -> void:
	var c := clampf(float(a.chute), 0.0, 1.0)
	var att := Vector3(0.5, 0, 0.1)
	var top := M.wm(Tb, att)
	var Tw := M.pose(Tb.o, 0.0)
	var cr := lerpf(0.25, 1.05, c * c)               # canopy radius
	var hgt := lerpf(0.9, 0.55, c) * cr * 1.6        # canopy height (a streamer before it fills)
	var cc := top + Vector3(0, 0, 1.3 + 0.5 * c)     # canopy skirt centre, risers 1.3 to 1.8 m
	var n := 10
	var rim: Array = []
	for i in n:
		var q := TAU * i / n
		rim.append(cc + Vector3(cos(q) * cr, sin(q) * cr * 0.95, 0))
	var apex := cc + Vector3(0, 0, hgt)
	for i in n:   # gores: skirt to shoulder, shoulder to apex, alternate shades
		var j := (i + 1) % n
		var si: Vector3 = cc + (rim[i] - cc) * 0.72 + Vector3(0, 0, hgt * 0.65)
		var sj: Vector3 = cc + (rim[j] - cc) * 0.72 + Vector3(0, 0, hgt * 0.65)
		var col := CHUTE if i % 2 == 0 else CHUTE_D
		M.dpoly(pt, Tw, [rim[i], rim[j], sj, si], col)
		M.dpoly(pt, Tw, [si, sj, apex], col)
	for i in range(0, n, 2):   # rigging lines down to the riser
		M.dline(pt, Tw, rim[i], top + Vector3(0, 0, 0.45), Color8(70, 66, 56))
	M.dline(pt, Tw, top + Vector3(0, 0, 0.45), top, Color8(60, 56, 48))


## The nose module: 0 seeker warhead (red band, amber seeker), 1 bomblet dispenser (olive, belly ports), 2 jammer (white,
## two antennae; tips glow while it jams).
static func _snose(pt: Dictionary, T: Dictionary, mode: int, jam: float, wreck: bool) -> void:
	match mode:
		0:
			L.cylf(pt, T, 0.55, 0.85, 0.095, 0.0, L.rp(WRECK if wreck else UD), 10, {}, 0.05)
			L.cylf(pt, T, 0.85, 0.97, 0.05, 0.0, L.rp(WRECK if wreck else RED), 8, {}, 0.02)
			if not wreck:
				M.dpx(pt, T, Vector3(0.97, 0, 0), AMBER, Vector3(1, 0, 0))
		1:
			L.cylf(pt, T, 0.55, 0.92, 0.11, 0.0, L.rp(WRECK if wreck else OLIVE), 8, {}, 0.08)
			for k in 3:
				M.dpx(pt, T, Vector3(0.62 + k * 0.1, 0.0, -0.1), DARK, Vector3(0, 0, -1))
				M.dpx(pt, T, Vector3(0.62 + k * 0.1, 0.11, 0.0), DARK, Vector3(0, 1, 0))
		_:
			L.cylf(pt, T, 0.55, 0.92, 0.095, 0.0, L.rp(WRECK if wreck else WHITE), 10, {}, 0.06)
			for sz: float in [1.0, -1.0]:
				L.rod(pt, T, Vector3(0.7, 0.0, sz * 0.09), Vector3(0.8, 0.0, sz * 0.3), 0.01, L.rp(DARK), 3)
				if jam > 0.0 and O.air:
					G._puff(pt, T, Vector3(0.8, 0.0, sz * 0.31), 0.07 + 0.05 * jam, Color(C_JAM.r, C_JAM.g, C_JAM.b, 0.85))


# ------------------------------------------------------------------ UA-05B Harpy
static func _harpy(pt: Dictionary, T: Dictionary, a: Dictionary, wreck: bool) -> void:
	var h: Array = L.rp(WRECK if wreck else UH)
	var hd: Array = L.rp(WRECK if wreck else UD)
	var mode := int(a.mode)
	M.loft(pt, T, [[-0.6, V._ell(0.06, 0.0, 0.05)], [-0.45, V._ell(0.12, 0.0, 0.11)], [0.35, V._ell(0.13, 0.0, 0.12)], [0.6, V._ell(0.04, 0.0, 0.04)]], h)
	A._disc(pt, T, Vector3(0.55, 0, -0.02), Vector3(1, 0, -0.4), 0.05, Color8(20, 30, 34), 8)                  # camera ball
	if not wreck:
		M.dpx(pt, T, Vector3(0.58, 0, -0.02), LENS, Vector3(1, 0, 0))
	match mode:
		0:   # two grenades in release clips under the belly; the right one goes first
			for i in int(a.load):
				L.cylf(pt, T, -0.12, 0.08, 0.045, -0.13, L.rp(OLIVE), 6, {}, -1.0, -0.05 if i == 0 else 0.05)
		1:   # dive charge: the red-banded warhead body
			L.ring(pt, T, 0.42, 0.0, 0.11, Color8(60, 30, 26) if wreck else RED, 10)
			L.ring(pt, T, 0.3, 0.0, 0.12, Color8(60, 30, 26) if wreck else RED, 10)
		_:   # jammer antenna on the back
			L.rod(pt, T, Vector3(-0.3, 0, 0.1), Vector3(-0.45, 0, 0.42), 0.01, L.rp(DARK), 3)
			if float(a.jam) > 0.0 and O.air:
				G._puff(pt, T, Vector3(-0.45, 0, 0.43), 0.07 + 0.05 * float(a.jam), Color(C_JAM.r, C_JAM.g, C_JAM.b, 0.85))
	var o := G._sm(clampf(float(a.arms), 0.0, 1.0))
	var lt := float(a.lt)
	var ph := float(a.ph)
	for k in 4:
		var fs := 1.0 if k < 2 else -1.0
		var s := 1.0 if k % 2 == 0 else -1.0
		var root := Vector3(fs * 0.22, s * 0.1, 0.06)
		var ang := lerpf(atan2(0.02, 0.36), PI * 0.25, o)   # the arm swings out about its root
		var ln := lerpf(0.36, 0.537, o)
		var tip := root + Vector3(fs * cos(ang) * ln, s * sin(ang) * ln, lerpf(0.06, 0.04, o))
		if k == 0 and bool(a.get("broken", false)):   # front-right fan shot off: a torn stub
			L.beam(pt, T, root, root.lerp(tip, 0.4), 0.04, 0.03, hd)
			continue
		L.beam(pt, T, root, tip, 0.04, 0.03, hd)
		var c := tip + Vector3(0, 0, 0.02)
		if o < 0.2:   # folded: shroud segments closed round the motor pod
			L.cylf(pt, T, c.x - 0.08, c.x + 0.08, 0.05, c.z, hd, 8, {}, -1.0, c.y)
			continue
		var R := lerpf(0.06, 0.15, (o - 0.2) / 0.8)   # the segmented shroud fans open with the arm
		L.cylz(pt, T, c.x, c.y, c.z - 0.04, c.z + 0.04, R, hd, 14, {"caps": false})
		L.cylz(pt, T, c.x, c.y, c.z - 0.04, c.z + 0.04, R - 0.01, L.rp(DARK), 14, {"caps": false, "flip": true})
		A._disc(pt, T, c - Vector3(0, 0, 0.035), Vector3(0, 0, 1), R - 0.01, Color8(30, 32, 34), 12)            # duct floor
		# 3-blade prop on its motor hub just above the lip; counter-rotating pairs, turning with ph while powered
		var rz := c.z + 0.055
		var dirn := 1.0 if fs * s > 0.0 else -1.0
		var a0 := k * 0.95 + 0.4 + (dirn * ph * TAU * 1.37 if lt > 0.02 else 0.0)
		var bl := R * 0.87
		for b in 3:
			var t := a0 + TAU * b / 3.0
			var ax := Vector3(cos(t), sin(t), 0)
			var pp := Vector3(-sin(t), cos(t), 0) * dirn
			var hub := Vector3(c.x, c.y, rz)
			A._plate(pt, T, [hub + ax * 0.025 - pp * 0.018, hub + ax * bl - pp * 0.006, hub + ax * bl + pp * 0.014, hub + ax * 0.025 + pp * 0.02], 0.008, L.rp(Color8(70, 66, 60) if wreck else STEEL))
		A._disc(pt, T, Vector3(c.x, c.y, rz + 0.012), Vector3(0, 0, 1), 0.03, STEEL_D, 8)                       # motor hub
		if lt > 0.3 and not wreck:   # spinning: a faint blur disc over the blades
			A._disc(pt, T, Vector3(c.x, c.y, rz + 0.016), Vector3(0, 0, 1), bl, Color(0.85, 0.88, 0.9, 0.2 * lt), 16)
		if lt > 0.02 and not wreck:
			O._downwash(pt, T, c - Vector3(0, 0, 0.06), Vector3(0, 0, -1), bl, 0.6 * lt, 3, fposmod(ph + k * 0.25, 1.0))


# ------------------------------------------------------------------ UA-05C Halo
static func _halo(pt: Dictionary, T: Dictionary, a: Dictionary, wreck: bool) -> void:
	var h: Array = L.rp(WRECK if wreck else UH)
	var hd: Array = L.rp(WRECK if wreck else UD)
	var mode := int(a.mode)
	M.loft(pt, T, [[-0.9, V._ell(0.05, 0.0, 0.05)], [-0.6, V._ell(0.075, 0.0, 0.075)], [0.6, V._ell(0.07, 0.0, 0.07)], [0.95, V._ell(0.01, 0.0, 0.01)]], h)
	if not wreck:
		M.dpx(pt, T, Vector3(0.93, 0, 0), AMBER, Vector3(1, 0, 0))
	if mode == 0:   # proximity charge band
		L.ring(pt, T, 0.62, 0.0, 0.072, Color8(60, 30, 26) if wreck else RED, 10)
	else:           # jammer section
		L.cylf(pt, T, 0.3, 0.6, 0.075, 0.0, L.rp(WRECK if wreck else WHITE), 10)
		if float(a.jam) > 0.0 and O.air:
			for sz: float in [1.0, -1.0]:
				G._puff(pt, T, Vector3(0.45, 0.0, sz * 0.08), 0.06 + 0.05 * float(a.jam), Color(C_JAM.r, C_JAM.g, C_JAM.b, 0.85))
	for k in 4:   # canard fins inside the tube diameter
		var t := TAU * (k + 0.5) / 4.0
		var u := Vector3(0, cos(t), sin(t))
		M.prism(pt, T, [Vector3(0.55, 0, 0) + u * 0.06, Vector3(0.4, 0, 0) + u * 0.06, Vector3(0.43, 0, 0) + u * 0.15, Vector3(0.5, 0, 0) + u * 0.15],
			u.cross(Vector3(1, 0, 0)) * 0.01, hd)
	# the ring wing on four struts: outer skin, inner skin (seen through), fluidic slot lip
	L.cylf(pt, T, -0.85, -0.4, 0.23, 0.0, h, 18, {"caps": false})
	L.cylf(pt, T, -0.85, -0.4, 0.215, 0.0, L.rp(Color8(50, 54, 54)), 18, {"caps": false, "flip": true})
	L.ring(pt, T, -0.42, 0.0, 0.23, Color8(60, 56, 50) if wreck else HAZ_Y, 18)
	L.ring(pt, T, -0.6, 0.0, 0.23, Color8(52, 56, 56), 18)
	for k in 4:
		var t := TAU * k / 4.0
		L.rod(pt, T, Vector3(-0.6, 0, 0) + Vector3(0, cos(t), sin(t)) * 0.07, Vector3(-0.6, 0, 0) + Vector3(0, cos(t), sin(t)) * 0.215, 0.01, L.rp(DARK), 3)
	if bool(a.get("broken", false)):   # the ring holed by the hit
		M.dpoly(pt, T, [Vector3(-0.5, 0.18, 0.14), Vector3(-0.75, 0.2, 0.12), Vector3(-0.7, 0.1, 0.21), Vector3(-0.55, 0.08, 0.215)], Color8(20, 18, 16), Vector3(0, 0.6, 0.8))
	elif not wreck:
		A._team(pt, T, [Vector3(-0.45, -0.05, 0.232), Vector3(-0.8, -0.05, 0.232), Vector3(-0.8, 0.05, 0.232), Vector3(-0.45, 0.05, 0.232)])
	# micro turbojet: two cheek intakes ahead of the ring, nozzle at the ring's centre with four jet vanes in the exhaust
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.05, 0.22, s * 0.06, s * 0.105, -0.03, 0.04, hd, Vector3(0.0, 0.06, 0.0))
		M.dpoly(pt, T, [Vector3(0.221, s * 0.065, -0.025), Vector3(0.221, s * 0.1, -0.025), Vector3(0.221, s * 0.1, 0.035), Vector3(0.221, s * 0.065, 0.035)], DARK, Vector3(1, 0, 0))
	L.cylf(pt, T, -0.98, -0.85, 0.06, 0.0, L.rp(WRECK if wreck else STEEL_D), 10, {}, 0.05)
	A._disc(pt, T, Vector3(-0.985, 0, 0), Vector3(-1, 0, 0), 0.042, Color8(26, 24, 22), 10)
	for k in 4:   # jet vanes on struts at the nozzle exit, turned to steer the jet
		var t := TAU * k / 4.0
		var u := Vector3(0, cos(t), sin(t))
		M.prism(pt, T, [Vector3(-0.99, 0, 0) + u * 0.012, Vector3(-1.06, 0, 0) + u * 0.012, Vector3(-1.06, 0, 0) + u * 0.06, Vector3(-0.99, 0, 0) + u * 0.06],
			u.cross(Vector3(1, 0, 0)) * 0.008, L.rp(WRECK if wreck else DARK))
	if not wreck:
		_turbojet(pt, T, Vector3(-1.0, 0, 0), Vector3(-1, 0, 0), 0.06, 1.2, a)


# ------------------------------------------------------------------ damage
## 1 = grey smoke streaming from the hit; 2 = black smoke, sparks and a small fire. Smoke leans back (drift) as it flies.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary, wreck: bool) -> void:
	var dg := int(a.dmg)
	if wreck:
		var Tb := body(T, a)
		for p: Vector3 in [Vector3(-0.2, 0.05, 0.1), Vector3(0.3, -0.06, 0.09)]:
			A._disc(pt, Tb, p, Vector3(0, 0.2, 1), 0.07, Color8(22, 20, 18), 6)
	if dg <= 0 or not O.air:
		return
	var ph := float(a.ph)
	var dr := float(a.get("drift", 1.0))
	var Ty := M.sub(T, Vector3(0, 0, float(a.alt)), float(a.yaw))
	var src := Vector3(-0.2, 0.05, 0.08)
	var col := G.C_SMOKE_L if dg == 1 else G.C_SMOKE
	var n := 5 if dg == 1 else 7
	for i in n:
		var u := (float(i) + ph) / n
		var p := src + Vector3(-u * (1.6 if dg == 1 else 2.2) * dr, 0.05 * u, 0.1 + u * (0.6 if dg == 1 else 1.0) * (2.0 - dr))
		G._puff(pt, Ty, p, 0.08 + u * (0.25 if dg == 1 else 0.4), Color(col.r, col.g, col.b, col.a * (1.0 - u * 0.7)))
	if dg >= 2:
		var w := 0.16 * (0.75 + 0.25 * sin(ph * TAU))
		M.dpoly(pt, Ty, [src + Vector3(0.06, -0.06, 0), src + Vector3(-0.08 * dr, 0, w * 1.6), src + Vector3(-0.06, 0.06, 0)], G.C_FIRE_D)
		M.dpoly(pt, Ty, [src + Vector3(0.03, -0.03, 0.01), src + Vector3(-0.05 * dr, 0, w), src + Vector3(-0.03, 0.03, 0.01)], G.C_FIRE)
		for i in 2:
			M.dpx(pt, Ty, src + Vector3(-0.15 - i * 0.2 - ph * 0.2, 0.05 * i, 0.08 + i * 0.12), Color(1.0, 0.85, 0.4, 0.95))


# ------------------------------------------------------------------ sequences
## One full sheet per loadout variant (owner 2026-12-08: "need a full sheet for every variation of the furies"):
## {"<variant>": [[frame name, pose], ...]} with every part in order: launch, fly (Harpy: hover), attack, home, damage.
## PARTS gives the frames of each part.
const PARTS := ["launch", "fly", "hover", "attack", "home", "damage"]


static func sheets() -> Dictionary:
	var out := {}
	for v: Array in VARIANTS:
		var parts := {}
		match String(v[1]):
			"strix":
				_strix_sheets(parts, v[0], int(v[2]))
			"harpy":
				_harpy_sheets(parts, v[0], int(v[2]))
			_:
				_halo_sheets(parts, v[0], int(v[2]))
		var fr: Array = []
		for pn: String in PARTS:
			fr.append_array(parts.get(v[0] + "_" + pn, []))
		out[v[0]] = fr
	return out


static func _kv(a: Dictionary, kv: Dictionary) -> Dictionary:
	for k: String in kv:
		a[k] = kv[k]
	return a


## Falling grenades released at frames rel (one per entry) seen at frame i: level-frame offsets from the drone's centre.
## dt = seconds per frame; they keep the drone's speed, so they fall almost straight below it, lagging a little.
static func _falls(i: int, rel: Array, dt: float, x0: float, ys: Array, z0: float) -> Array:
	var out: Array = []
	for j in rel.size():
		var age := i - int(rel[j])
		if age < 0:
			continue
		var t := (age + 0.5) * dt
		out.append({"x": x0 - 0.9 * t, "y": float(ys[j % ys.size()]), "z": z0 - 4.9 * t * t})
	return out


## A crash: hit, falling and turning (per-frame keys), into the ground, burning wreck. boom = ground fireball size.
static func _crash(fr: Array, p: String, mk: Callable, keys: Array, boom: float) -> void:
	for i in keys.size():
		var c: Dictionary = keys[i]
		var a: Dictionary = mk.call(i)
		for key: String in c:
			if key in ["alt", "yaw", "pitch", "roll", "fx", "thr", "lt", "drift"]:
				a[key] = c[key]
		a.broken = i > 0
		a.dmg = 2 if i < keys.size() - 3 else 0
		if bool(c.get("wreck", false)):
			a.crash = {"wreck": true}
			a.thr = 0.0
			a.lt = 0.0
		fr.append(["crash_%d" % i, a])
	var n := fr.size()
	fr[n - 3][1].fx = [{"k": "fireball", "p": Vector3(0, 0, 0.2), "r": boom, "t": 0.08, "ground": true}, {"k": "dust", "p": Vector3.ZERO, "r": boom * 1.8, "t": 0.1, "ground": true}]
	fr[n - 2][1].fx = [{"k": "fireball", "p": Vector3(0, 0, 0.2), "r": boom * 1.15, "t": 0.45, "ground": true}, {"k": "dust", "p": Vector3.ZERO, "r": boom * 1.8, "t": 0.5, "ground": true}]
	fr[n - 1][1].fx = [{"k": "smoke", "p": Vector3(-0.1, 0.0, 0.3), "r": 0.45, "t": 0.5, "ground": true}]


static func _strix_sheets(out: Dictionary, p: String, mode: int) -> void:
	var mk := func(i: int) -> Dictionary:
		var a := base("strix", mode)
		a.ph = fposmod(i * 0.37, 1.0)
		a.drift = 1.4
		return a
	# launch: the cold-gas shot fires it up the tube and out of the portal nose-up with the wings folded flat on its back;
	# the spring-loaded wings snap open, the turbojet lights (a tongue of flame and a puff of smoke as it catches) and
	# it pitches over into level flight
	var fr: Array = []
	var alts := [1.2, 2.4, 3.4, 4.0, 4.4, 4.6, 4.5, 4.1, 3.6, 3.15]
	var pit := [PI * 0.5, 1.52, 1.45, 1.3, 1.1, 0.9, 0.62, 0.38, 0.18, 0.04]
	var wg := [0.0, 0.0, 0.0, 0.45, 0.85, 1.0, 1.0, 1.0, 1.0, 1.0]
	var th := [0.0, 0.0, 0.0, 0.0, 0.6, 1.0, 1.0, 1.0, 0.9, 0.8]
	var nm := ["eject_0", "eject_1", "eject_2", "unfold_0", "unfold_1", "unfold_2", "over_0", "over_1", "over_2", "over_3"]
	for i in 10:
		var a: Dictionary = _kv(mk.call(i), {"alt": alts[i], "pitch": pit[i], "wing": wg[i], "thr": th[i], "lit": [0.0, 0.0, 0.0, 1.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0][i]})
		if i < 3:
			a.fx = [{"k": "gas", "p": Vector3.ZERO, "t": i / 3.0, "r": 0.6, "ground": true}]
		fr.append([nm[i], a])
	out[p + "_launch"] = fr
	# fly: cruise (ring air flickering), wide banks while loitering, dive, climb
	fr = []
	for i in 4:
		fr.append(["move_%d" % i, _kv(mk.call(i), {"ph": i / 4.0, "alt": ALT + 0.03 * sin(TAU * i / 4.0)})])
	fr.append(["bank_l", _kv(mk.call(0), {"roll": 0.5})])
	fr.append(["bank_r", _kv(mk.call(1), {"roll": -0.5})])
	fr.append(["dive", _kv(mk.call(2), {"pitch": -0.45, "thr": 0.6})])
	fr.append(["climb", _kv(mk.call(3), {"pitch": 0.35, "thr": 1.0, "boost": 0.4})])
	out[p + "_fly"] = fr
	# attack, by nose
	fr = []
	match mode:
		0:   # terminal dive onto the target, full power; the warhead fires on contact (fx_warhead)
			for i in 3:
				fr.append(["term_%d" % i, _kv(mk.call(i), {"pitch": [-0.6, -0.85, -0.95][i], "alt": [3.0, 2.0, 1.0][i], "thr": 1.0, "boost": 1.0})])
		1:   # bomblet run: the dispenser drops one grenade per frame out of its belly ports, a stick of 6 along the track
			for i in 6:
				fr.append(["drop_%d" % i, _kv(mk.call(i), {"fall": _falls(i, [0, 1, 2, 3, 4, 5], 0.1, 0.72, [0.0], -0.12)})])
		_:   # jamming: antennae radiating (fx_jam rings around it)
			for i in 4:
				fr.append(["jam_%d" % i, _kv(mk.call(i), {"ph": i / 4.0, "jam": [1.0, 0.6, 0.9, 0.5][i], "roll": 0.35})])
	out[p + "_attack"] = fr
	# home (the warhead nose only when called off before it strikes, warhead safed), as jet target drones are
	# recovered: it zooms up over the reload feed to bleed off speed and cuts the engine; the recovery parachute streams out of the bay behind the nose and fills, so it hangs
	# nose-up; the wings swing back flat onto its back and it sinks tail-first into the feed, nose up as it sits in the
	# drum (the magazine repacks the chute)
	if true:
		fr = []
		var ha := [3.3, 3.8, 4.0, 3.8, 3.2, 2.3, 1.4]
		var hp := [0.35, 0.5, 0.9, 1.3, PI * 0.5, PI * 0.5, PI * 0.5]
		var hw := [1.0, 1.0, 1.0, 0.5, 0.0, 0.0, 0.0]
		var ht := [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var hc := [0.0, 0.15, 0.55, 1.0, 1.0, 1.0, 1.0]
		for i in 7:
			fr.append(["home_%d" % i, _kv(mk.call(i), {"alt": ha[i], "pitch": hp[i], "wing": hw[i], "thr": ht[i], "chute": hc[i]})])
		out[p + "_home"] = fr
	# damage: smoke, then fire; the crash: a hit takes off the right rear wing, it rolls over and dives in
	fr = []
	for dg in 2:
		for i in 2:
			fr.append(["dmg%d_%d" % [dg + 1, i], _kv(mk.call(i), {"dmg": dg + 1, "ph": i * 0.5, "roll": [0.0, 0.08][dg] * (1.0 if i == 0 else -1.0)})])
	var hit := [{"k": "fireball", "p": Vector3(-0.35, 0.45, 0.1), "r": 0.45, "t": 0.12}]
	_crash(fr, p, mk, [
		{"alt": 3.0, "fx": hit},
		{"alt": 2.7, "roll": 0.9, "pitch": -0.3, "yaw": 0.2, "thr": 0.6},
		{"alt": 2.0, "roll": 2.0, "pitch": -0.6, "yaw": 0.5, "thr": 0.3},
		{"alt": 1.1, "roll": 3.1, "pitch": -0.8, "yaw": 0.8, "thr": 0.0},
		{"alt": 0.12, "roll": 0.3, "pitch": -0.06, "yaw": 1.0, "wreck": true},
		{"alt": 0.12, "roll": 0.3, "pitch": -0.06, "yaw": 1.0, "wreck": true},
		{"alt": 0.12, "roll": 0.3, "pitch": -0.06, "yaw": 1.0, "wreck": true}], 1.5 if mode == 0 else 0.8)
	out[p + "_damage"] = fr


static func _harpy_sheets(out: Dictionary, p: String, mode: int) -> void:
	var mk := func(i: int) -> Dictionary:
		var a := base("harpy", mode)
		a.ph = fposmod(i * 0.37, 1.0)
		a.thr = 0.0
		a.drift = 0.5
		a.load = 2 if mode == 0 else 0
		return a
	# launch: fired up the tube as a folded dart, nose up; the arms swing out and the shrouds fan open, the props spin
	# up and it pitches level into a hover
	var fr: Array = []
	var alts := [1.0, 2.3, 3.2, 3.6, 3.7, 3.5, 3.2, 3.0]
	var pit := [PI * 0.5, 1.5, 1.3, 1.0, 0.6, 0.25, 0.05, 0.0]
	var arm := [0.0, 0.0, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0]
	var lt := [0.0, 0.0, 0.0, 0.5, 1.0, 1.0, 1.0, 1.0]
	var nm := ["eject_0", "eject_1", "open_0", "open_1", "level_0", "level_1", "level_2", "level_3"]
	for i in 8:
		var a: Dictionary = _kv(mk.call(i), {"alt": alts[i], "pitch": pit[i], "arms": arm[i], "lt": lt[i]})
		if i < 2:
			a.fx = [{"k": "gas", "p": Vector3.ZERO, "t": i / 2.0, "r": 0.6, "ground": true}]
		fr.append([nm[i], a])
	out[p + "_launch"] = fr
	# hover: idle with a slight bob, fly (tilted into the move), side-slide (rolled toward it)
	fr = []
	for i in 6:
		var u := i / 6.0
		fr.append(["idle_%d" % i, _kv(mk.call(i), {"alt": ALT + 0.06 * sin(TAU * u), "pitch": 0.02 * sin(TAU * u + 1.0), "roll": 0.02 * sin(TAU * u * 2.0), "ph": u})])
	for i in 4:
		fr.append(["move_%d" % i, _kv(mk.call(i), {"pitch": -0.24, "ph": i / 4.0, "alt": ALT + 0.03 * sin(TAU * i / 4.0)})])
	for sd: String in ["l", "r"]:
		for i in 2:
			fr.append(["slide_%s_%d" % [sd, i], _kv(mk.call(i), {"roll": 0.2 if sd == "l" else -0.2, "ph": i * 0.5})])
	out[p + "_hover"] = fr
	# attack, by load
	fr = []
	match mode:
		0:   # holds over the target and lets its two grenades go one after the other; it bobs up as each leaves
			var rel := [1, 3]
			for i in 6:
				var a: Dictionary = mk.call(i)
				a.load = 2 if i < 1 else (1 if i < 3 else 0)
				a.alt = ALT + (0.0 if i < 1 else (0.06 if i < 3 else 0.12))
				a.fall = _falls(i, rel, 0.125, -0.02, [0.05, -0.05], -0.13)
				fr.append(["drop_%d" % i, a])
		1:   # kamikaze dive: pitches over and drives into the target at full power (fx_dive on contact)
			for i in 4:
				fr.append(["dive_%d" % i, _kv(mk.call(i), {"pitch": [-0.35, -0.8, -1.05, -1.1][i], "alt": [3.2, 2.5, 1.5, 0.5][i]})])
		_:   # jamming in a hover: antenna radiating (fx_jam rings)
			for i in 4:
				fr.append(["jam_%d" % i, _kv(mk.call(i), {"ph": i / 4.0, "jam": [1.0, 0.6, 0.9, 0.5][i]})])
	out[p + "_attack"] = fr
	# home: comes down over the reload feed, pitches nose-up on its fans, cuts them, folds its arms and drops tail-first
	fr = []
	var ha := [2.4, 1.9, 1.6, 1.35, 1.1, 0.75]
	var hp := [0.0, 0.6, 1.2, 1.5, PI * 0.5, PI * 0.5]
	var hr := [1.0, 1.0, 1.0, 0.5, 0.0, 0.0]
	var hl := [0.9, 0.9, 0.7, 0.0, 0.0, 0.0]
	for i in 6:
		fr.append(["home_%d" % i, _kv(mk.call(i), {"alt": ha[i], "pitch": hp[i], "arms": hr[i], "lt": hl[i]})])
	out[p + "_home"] = fr
	# damage: smoke, then fire; the crash: a hit takes off the front-right fan, it spins and falls
	fr = []
	for dg in 2:
		for i in 2:
			fr.append(["dmg%d_%d" % [dg + 1, i], _kv(mk.call(i), {"dmg": dg + 1, "ph": i * 0.5, "roll": [0.0, 0.1][dg] * (1.0 if i == 0 else -1.0)})])
	var hit := [{"k": "fireball", "p": Vector3(0.48, 0.45, 0.1), "r": 0.35, "t": 0.12}]
	_crash(fr, p, mk, [
		{"alt": 3.0, "fx": hit},
		{"alt": 2.7, "yaw": 0.7, "roll": -0.3, "lt": 0.8},
		{"alt": 2.1, "yaw": 1.8, "roll": -0.45, "pitch": 0.2, "lt": 0.6},
		{"alt": 1.2, "yaw": 3.1, "roll": -0.55, "pitch": 0.3, "lt": 0.4},
		{"alt": 0.12, "yaw": 4.0, "roll": -0.15, "wreck": true},
		{"alt": 0.12, "yaw": 4.0, "roll": -0.15, "wreck": true},
		{"alt": 0.12, "yaw": 4.0, "roll": -0.15, "wreck": true}], [0.9, 1.2, 0.6][mode])
	out[p + "_damage"] = fr


static func _halo_sheets(out: Dictionary, p: String, mode: int) -> void:
	var mk := func(i: int) -> Dictionary:
		var a := base("halo", mode)
		a.ph = fposmod(i * 0.37, 1.0)
		a.drift = 1.3
		return a
	var hov := func(i: int) -> Dictionary:   # tail-sitter: standing on its jet
		var a: Dictionary = mk.call(i)
		a.pitch = PI * 0.5
		a.thr = 0.7
		a.drift = 0.3
		return a
	# launch: no folding, so it leaves the tube ready to fly: the turbojet lights as it clears the portal and it steadies
	# as a tail-sitter standing on its jet
	var fr: Array = []
	var alts := [1.0, 2.2, 3.0, 3.25, 3.1]
	var pit := [PI * 0.5, PI * 0.5, PI * 0.5 - 0.05, PI * 0.5 + 0.04, PI * 0.5]
	var th := [0.0, 0.3, 1.0, 0.9, 0.7]
	var nm := ["eject_0", "eject_1", "eject_2", "steady_0", "steady_1"]
	for i in 5:
		var a: Dictionary = _kv(hov.call(i), {"alt": alts[i], "pitch": pit[i], "thr": th[i], "lit": [0.0, 1.0, 0.4, 0.0, 0.0][i]})
		if i < 2:
			a.fx = [{"k": "gas", "p": Vector3.ZERO, "t": i / 2.0, "r": 0.55, "ground": true}]
		fr.append([nm[i], a])
	out[p + "_launch"] = fr
	# fly: tail-sitter hover, tipping over to fly flat, dart flight, banks, hard turns (it hunts drones), dive, climb
	fr = []
	for i in 4:
		var u := i / 4.0
		fr.append(["hover_%d" % i, _kv(hov.call(i), {"alt": ALT + 0.05 * sin(TAU * u), "pitch": PI * 0.5 + 0.03 * sin(TAU * u + 1.0), "ph": u})])
	for i in 4:
		fr.append(["toflat_%d" % i, _kv(mk.call(i), {"pitch": [1.2, 0.8, 0.42, 0.08][i], "thr": [0.8, 0.9, 1.0, 1.0][i]})])
	for i in 4:
		fr.append(["move_%d" % i, _kv(mk.call(i), {"pitch": 0.04, "ph": i / 4.0, "alt": ALT + 0.03 * sin(TAU * i / 4.0)})])
	fr.append(["bank_l", _kv(mk.call(0), {"roll": 0.7})])
	fr.append(["bank_r", _kv(mk.call(1), {"roll": -0.7})])
	fr.append(["hard_l", _kv(mk.call(2), {"roll": 1.3, "pitch": 0.12, "thr": 1.0, "boost": 0.7})])
	fr.append(["hard_r", _kv(mk.call(3), {"roll": -1.3, "pitch": 0.12, "thr": 1.0, "boost": 0.7})])
	fr.append(["dive", _kv(mk.call(0), {"pitch": -0.5, "thr": 0.6})])
	fr.append(["climb", _kv(mk.call(1), {"pitch": 0.45, "thr": 1.0, "boost": 0.5})])
	out[p + "_fly"] = fr
	# attack, by load
	fr = []
	if mode == 0:   # the run in on an air target at full power; the charge fires beside it (fx_prox)
		for i in 2:
			fr.append(["strike_%d" % i, _kv(mk.call(i), {"pitch": 0.06, "thr": 1.0, "boost": 1.0, "ph": i * 0.5})])
	else:           # jamming as a tail-sitter (fx_jam rings)
		for i in 4:
			fr.append(["jam_%d" % i, _kv(hov.call(i), {"ph": i / 4.0, "jam": [1.0, 0.6, 0.9, 0.5][i]})])
	out[p + "_attack"] = fr
	# home: pitches up into a tail-sitter over the reload feed and sinks tail-first into it
	fr = []
	var ha := [3.1, 3.2, 3.1, 2.3, 1.5, 0.9]
	var hp := [0.6, 1.2, PI * 0.5, PI * 0.5, PI * 0.5, PI * 0.5]
	var ht := [1.0, 0.9, 0.7, 0.55, 0.45, 0.3]
	for i in 6:
		fr.append(["home_%d" % i, _kv(mk.call(i), {"alt": ha[i], "pitch": hp[i], "thr": ht[i], "drift": 0.3})])
	out[p + "_home"] = fr
	# damage: smoke, then fire; the crash: a hit holes the ring, it tumbles end over end and falls
	fr = []
	for dg in 2:
		for i in 2:
			fr.append(["dmg%d_%d" % [dg + 1, i], _kv(mk.call(i), {"pitch": 0.04, "dmg": dg + 1, "ph": i * 0.5, "roll": [0.0, 0.1][dg] * (1.0 if i == 0 else -1.0)})])
	var hit := [{"k": "fireball", "p": Vector3(-0.6, 0.2, 0.15), "r": 0.4, "t": 0.12}]
	_crash(fr, p, mk, [
		{"alt": 3.0, "pitch": 0.04, "fx": hit},
		{"alt": 2.8, "pitch": 0.9, "yaw": 0.3, "thr": 0.5},
		{"alt": 2.2, "pitch": 2.1, "yaw": 0.5, "thr": 0.2},
		{"alt": 1.2, "pitch": 3.4, "yaw": 0.7, "thr": 0.0},
		{"alt": 0.1, "pitch": 0.15, "roll": 0.2, "yaw": 0.9, "wreck": true},
		{"alt": 0.1, "pitch": 0.15, "roll": 0.2, "yaw": 0.9, "wreck": true},
		{"alt": 0.1, "pitch": 0.15, "roll": 0.2, "yaw": 0.9, "wreck": true}], 0.8)
	out[p + "_damage"] = fr


## Sequences for the manifest and the previews: [name, sheet, first frame, count, fps, loop, note]. Names are
## "<variant>_<sequence>".
static func seqs() -> Array:
	var out: Array = []
	for v: Array in VARIANTS:
		var p: String = v[0]
		var f: int = v[4]
		var i0 := out.size()
		var mode: int = v[2]
		match String(v[1]):
			"strix":
				out.append_array([
					[p + "_launch", p + "_launch", "eject_0", 10, f, false, "cold-gas shot out of the portal nose-up, wings folded flat on its back; the sprung wings snap open, the turbojet lights, it pitches over (the runtime moves it out along the launch line)"],
					[p + "_move", p + "_fly", "move_0", 4, f, true, "cruise on its micro turbojet"],
					[p + "_bank_l", p + "_fly", "bank_l", 1, 1, true, "wide bank left (loiter circles)"],
					[p + "_bank_r", p + "_fly", "bank_r", 1, 1, true, "wide bank right"],
					[p + "_dive", p + "_fly", "dive", 1, 1, true, "diving"],
					[p + "_climb", p + "_fly", "climb", 1, 1, true, "climbing"]])
				match mode:
					0:
						out.append([p + "_terminal", p + "_attack", "term_0", 3, f, false, "terminal dive onto the target at full power; fx_warhead plays at the target on contact (one-way)"])
					1:
						out.append([p + "_bomblets", p + "_attack", "drop_0", 6, f, false, "bomblet run: one grenade per frame from the dispenser nose, a stick of 6 along its track; fx_grenade where each lands, then it flies home"])
					_:
						out.append([p + "_jam", p + "_attack", "jam_0", 4, f, true, "jamming / decoy while it circles; fx_jam rings around it"])
				if true:
					out.append([p + "_home", p + "_home", "home_0", 7, 8, false, "zooms up over the reload feed and cuts the engine; the recovery chute opens behind the nose so it hangs nose-up, wings swing back, it sinks tail-first into the feed"])
			"harpy":
				out.append_array([
					[p + "_launch", p + "_launch", "eject_0", 8, f, false, "fired out of the portal as a folded dart; arms swing out, shrouds fan open, props spin up, it pitches level into a hover"],
					[p + "_idle", p + "_hover", "idle_0", 6, f, true, "hover on four ducted props, slight bob"],
					[p + "_move", p + "_hover", "move_0", 4, f, true, "flying: tilted 14 deg into the move"],
					[p + "_slide_l", p + "_hover", "slide_l_0", 2, f, true, "side-slide left"],
					[p + "_slide_r", p + "_hover", "slide_r_0", 2, f, true, "side-slide right"]])
				match mode:
					0:
						out.append([p + "_drop", p + "_attack", "drop_0", 6, f, false, "holds over the target and drops its 2 grenades one after the other; fx_grenade where each lands"])
					1:
						out.append([p + "_dive", p + "_attack", "dive_0", 4, f, false, "kamikaze: pitches over and drives into the target; fx_dive on contact"])
					_:
						out.append([p + "_jam", p + "_attack", "jam_0", 4, f, true, "jamming in a hover; fx_jam rings around it"])
				out.append([p + "_home", p + "_home", "home_0", 6, f, false, "over the reload feed: nose up on its fans, fans cut, arms fold, drops tail-first into the feed"])
			_:
				out.append_array([
					[p + "_launch", p + "_launch", "eject_0", 5, f, false, "no folding: leaves the tube ready to fly, the turbojet lights as it clears the portal, it steadies as a tail-sitter on its jet"],
					[p + "_hover", p + "_fly", "hover_0", 4, f, true, "tail-sitter hover standing on its jet, steered by the jet vanes"],
					[p + "_to_flat", p + "_fly", "toflat_0", 4, f, false, "tips over from tail-sitter to flat dart flight; reversed = back to a hover"],
					[p + "_move", p + "_fly", "move_0", 4, f, true, "dart flight"],
					[p + "_bank_l", p + "_fly", "bank_l", 1, 1, true, "bank left, 40 deg"],
					[p + "_bank_r", p + "_fly", "bank_r", 1, 1, true, "bank right"],
					[p + "_hard_l", p + "_fly", "hard_l", 1, 1, true, "hard turn left, 75 deg (chasing a drone)"],
					[p + "_hard_r", p + "_fly", "hard_r", 1, 1, true, "hard turn right"],
					[p + "_dive", p + "_fly", "dive", 1, 1, true, "diving"],
					[p + "_climb", p + "_fly", "climb", 1, 1, true, "climbing"]])
				if mode == 0:
					out.append([p + "_strike", p + "_attack", "strike_0", 2, f, true, "the run in on an air target at full power; fx_prox plays where it meets the target (one-way)"])
				else:
					out.append([p + "_jam", p + "_attack", "jam_0", 4, f, true, "jamming as a tail-sitter; fx_jam rings around it"])
				out.append([p + "_home", p + "_home", "home_0", 6, 8, false, "pitches up into a tail-sitter over the reload feed and sinks tail-first into it on its jet"])
		out.append_array([
			[p + "_dmg1", p + "_damage", "dmg1_0", 2, 6, true, "light damage: grey smoke"],
			[p + "_dmg2", p + "_damage", "dmg2_0", 2, 6, true, "heavy damage: black smoke, sparks, small fire"],
			[p + "_crash", p + "_damage", "crash_0", 7, 8, false, "shot down: the hit takes a part off, it falls and hits, burning wreck with the part beside it"]])
		for j in range(i0, out.size()):   # every sequence lives on its variant's one full sheet
			out[j][1] = p
	return out
