extends RefCounted
## G13 slice 7: the twelve borer branches (CS7.BRANCHES) as models in metres (x forward, y to the side, z up; the same frame as the borers'
## own models). What each one does and which real equipment it follows stands in docs/g13/branches/RESEARCH.md. Bare steel, no team colour, no text.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const K0 = preload("res://tools/art/g13_packages_kits.gd")
const UP := Vector3(0, 0, 1)
const OBJ := K0.OBJ
const ST := Color8(136, 137, 133)                # bare plate, a shade under the kits': these parts are large
const ST2 := Color8(114, 116, 115)
const ST_D := Color8(80, 83, 86)
const BAR := Color8(172, 172, 164)
const BOLT := K0.BOLT
const DARK := Color8(52, 55, 58)                 # ram barrels, motors
const HOSE := Color8(34, 35, 37)
const GLASS := Color8(40, 84, 116)
const MUCK := Color8(112, 96, 72)
const CONC := Color8(172, 169, 156)              # precast lining segments
const CONC_D := Color8(120, 117, 106)
const DOME := Color8(168, 172, 170)
const COIL := Color8(134, 98, 66)                # bare copper winding

const OF := {"a_mb_wraith": "deep_echo", "a_mb_needle": "long_ear", "a_mb_viper": "quick_fang", "a_mb_delver": "hard_bite", "a_mb_badger": "full_squad",
	"a_mb_striker": "hot_swap", "a_mb_watchdog": "crossfire", "a_mb_ironclad": "ram_prow", "a_mb_titan": "roof_master",
	"a_mb_leviathan": "second_shift", "a_mb_phantom": "far_reach", "a_mb_atlas": "continuous_liner"}
## Branches that stand on a moving part of the borer (hull.turret_t) instead of its body.
const MOVING := ["hard_bite", "crossfire", "ram_prow"]


static func has(id: String, pack: String) -> bool:
	return OF.get(id, "") == pack


static func groups(_id: String, pack: String) -> Array:
	return ["t"] if MOVING.has(pack) else ["h"]


const ROOT := {"hard_bite": Vector3(1.45, 0.0, 1.55), "crossfire": Vector3(0.7, 0.0, 0.0)}       # axis of the drum, middle of the gun ring


## Same call as the package kits'. Th / Tt: transforms of the body and of the moving part.
static func build(S: Array, _id: String, pack: String, Th: Dictionary, Tt: Dictionary, _S0: Array, hk: float, _st := {}, only := "") -> void:
	var g := String(groups(_id, pack)[0])
	if only != "" and only != g:
		return
	var T := Tt if g == "t" else Th
	match pack:
		"deep_echo": _deep_echo(S, T, hk)
		"long_ear": _long_ear(S, T, hk)
		"quick_fang": _quick_fang(S, T, hk)
		"hard_bite": _hard_bite(S, M.sub(T, ROOT.hard_bite), hk)
		"full_squad": _full_squad(S, T, hk)
		"hot_swap": _hot_swap(S, T, hk)
		"crossfire": _crossfire(S, M.sub(T, ROOT.crossfire), hk)
		"ram_prow": _ram_prow(S, T, hk)
		"roof_master": _roof_master(S, T, hk)
		"second_shift": _second_shift(S, T, hk)
		"far_reach": _far_reach(S, T, hk)
		"continuous_liner": _continuous_liner(S, T, hk)
	for p in S:
		p["obj"] = OBJ


# ------------------------------------------------------------------ small parts
## Hydraulic ram from a (barrel end) to b (rod end): dark barrel over `share` of the way, bright rod, an eye at both ends.
static func _ram(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, share := 0.58) -> void:
	L.rod(pt, T, a, b, r * 0.6, L.rp(BAR), 6)
	L.rod(pt, T, a, a.lerp(b, share), r, L.rp(DARK), 6)
	M.dpx(pt, T, a, BOLT)
	M.dpx(pt, T, b, BOLT)


## Hose hanging (or standing, sag < 0) between two points.
static func _hose(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, sag: float, n := 7) -> void:
	var p := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var q := a.lerp(b, t) - UP * sag * 4.0 * t * (1.0 - t)
		L.rod(pt, T, p, q, 0.035, L.rp(HOSE), 4)
		p = q


static func _cn(t: float) -> Vector3:
	return Vector3(0, cos(t), sin(t))


## Curved plate on a drum of axis height zc: angles t0..t1, from x0 (outer radius r0) to x1 (outer radius r1), `th` thick.
static func _plate(pt: Dictionary, T: Dictionary, x0: float, x1: float, t0: float, t1: float, r0: float, r1: float, zc: float, th: float, col: Color, opt := {}) -> void:
	M.prism(pt, T, [L.ring_pt(x0, zc, r0, t0), L.ring_pt(x1, zc, r1, t0), L.ring_pt(x1, zc, r1, t1), L.ring_pt(x0, zc, r0, t1)], -_cn((t0 + t1) * 0.5) * th, L.rp(col), opt)


# ------------------------------------------------------------------ MB-01 Deep Echo
## Second sounding arm, folded along the back beside the crown: turntable on two straps, box boom, knuckle at the front, fore boom folded back
## over it, sounding head with a strike plate resting in a cradle.
static func _deep_echo(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 3.0)
	var y := -0.42
	for x: float in [-2.12, -1.62, 0.32]:           # straps round the tube that carry turntable and cradle
		for i in 7:
			var t := PI * (0.28 + 0.105 * i)
			L.rod(pt, T, L.ring_pt(x, 1.3, 0.98, t), L.ring_pt(x, 1.3, 0.98, t + PI * 0.105), 0.045, L.rp(ST_D), 4)
	L.bx(pt, T, -2.25, -1.5, y - 0.26, y + 0.26, 2.08, 2.28, L.rp(ST2))
	L.cylz(pt, T, -1.88, y, 2.28, 2.42, 0.25, L.rp(ST_D), 10)
	var a := Vector3(-1.88, y, 2.56)
	var b := Vector3(1.05, y, 2.62)
	L.bx(pt, T, -2.06, -1.7, y - 0.15, y + 0.15, 2.4, 2.72, L.rp(ST2))
	L.beam(pt, T, a, b, 0.2, 0.2, L.rp(ST_D))                                          # main boom
	_ram(pt, T, Vector3(-1.6, y + 0.17, 2.42), Vector3(-0.2, y + 0.17, 2.56), 0.06)     # lift ram
	L.cylr(pt, T, 1.08, 2.78, y - 0.19, y + 0.19, 0.24, L.rp(ST2), 10)                  # knuckle
	var c := Vector3(1.05, y, 2.94)
	var d := Vector3(-1.05, y, 2.94)
	L.beam(pt, T, c, d, 0.16, 0.16, L.rp(ST))                                          # fore boom, folded back
	for x: float in [0.6, -0.1, -0.8]:                                                 # clamps with the hose bundle
		L.bx(pt, T, x - 0.05, x + 0.05, y - 0.11, y + 0.11, 2.84, 3.05, L.rp(DARK))
	_ram(pt, T, Vector3(0.05, y - 0.15, 2.7), Vector3(0.92, y - 0.15, 2.86), 0.05)       # knuckle ram
	_hose(pt, T, Vector3(0.55, y + 0.12, 2.66), Vector3(0.75, y + 0.12, 2.92), -0.13, 6)
	L.bx(pt, T, 0.22, 0.42, y - 0.2, y + 0.2, 2.18, 2.5, L.rp(ST_D))                    # cradle under the boom
	L.cylz(pt, T, -1.2, y, 2.8, 3.1, 0.13, L.rp(DARK), 8)                             # sounding head: hammer cylinder on a strike plate
	L.cylf(pt, T, -1.62, -1.05, 0.17, 2.94, L.rp(DARK), 10, {}, 0.17, y)
	L.cylf(pt, T, -1.72, -1.6, 0.31, 2.94, L.rp(BAR), 12, {}, 0.31, y)
	_hose(pt, T, Vector3(-1.2, y, 3.02), Vector3(-0.5, y, 2.93), -0.05, 4)
	if hk >= 2.0:
		for i in 6:
			M.dpx(pt, T, Vector3(-1.5 + i * 0.45, y + 0.11, 2.6), BOLT, Vector3(0, 1, 0))
			M.dpx(pt, T, Vector3(-1.5 + i * 0.45, y - 0.11, 2.6), BOLT, Vector3(0, -1, 0))


# ------------------------------------------------------------------ MB-02 Long Ear
## Longer probe rack outside the right crawler: six rods with tool joints and listening tips in three cradles, two claws that lift a rod in.
static func _long_ear(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var y0 := 1.5
	for x: float in [-2.2, -0.1, 1.9]:                # brackets on the deck edge, cradle posts
		L.beam(pt, T, Vector3(x, 1.2, 1.2), Vector3(x, 1.95, 1.3), 0.12, 0.12, L.rp(ST_D))
		L.rod(pt, T, Vector3(x, 1.26, 0.95), Vector3(x, 1.8, 1.24), 0.04, L.rp(ST_D), 4)
		for yy: float in [1.36, 1.93]:
			L.bx(pt, T, x - 0.05, x + 0.05, yy - 0.04, yy + 0.04, 1.28, 1.98, L.rp(ST2))
		L.beam(pt, T, Vector3(x, 1.34, 1.99), Vector3(x, 1.95, 1.99), 0.07, 0.06, L.rp(ST2))
	for i in 2:
		for j in 3:
			var y := y0 + i * 0.29
			var z := 1.42 + j * 0.2
			var f := -3.25 + 0.12 * ((i + j) % 2)
			L.rod(pt, T, Vector3(f, y, z), Vector3(f + 5.9, y, z), 0.07, L.rp(ST if (i + j) % 2 == 0 else ST2), 6)
			for x: float in [f + 0.05, f + 2.95, f + 5.65]:                                   # tool joints
				L.rod(pt, T, Vector3(x, y, z), Vector3(x + 0.26, y, z), 0.1, L.rp(ST_D), 6)
			L.cylf(pt, T, f + 5.9, f + 6.25, 0.1, z, L.rp(DARK), 6, {}, 0.02, y)               # listening tip
			M.dpx(pt, T, Vector3(f + 6.0, y, z + 0.09), GLASS, UP)
	for x: float in [-1.2, 0.95]:                      # loading claws with their rams
		L.beam(pt, T, Vector3(x, 1.25, 1.3), Vector3(x, 1.3, 2.18), 0.1, 0.1, L.rp(ST_D))
		L.beam(pt, T, Vector3(x, 1.28, 2.18), Vector3(x, 1.74, 2.3), 0.1, 0.1, L.rp(ST))
		L.beam(pt, T, Vector3(x, 1.74, 2.3), Vector3(x, 1.98, 2.06), 0.08, 0.08, L.rp(ST))
		_ram(pt, T, Vector3(x + 0.1, 1.28, 1.6), Vector3(x + 0.1, 1.55, 2.22), 0.04)
	L.bx(pt, T, -2.75, -2.4, 1.32, 1.98, 1.26, 1.34, L.rp(ST_D))
	_hose(pt, T, Vector3(-1.1, 1.3, 1.7), Vector3(0.85, 1.3, 1.7), 0.1, 6)
	if hk >= 2.0:
		for x: float in [-2.2, -0.1, 1.9]:
			for z: float in [1.36, 1.6, 1.84]:
				M.dpx(pt, T, Vector3(x, 1.975, z), BOLT, Vector3(0, 1, 0))


# ------------------------------------------------------------------ MB-03 Quick Fang
## Cutting shoe clamped on the thrust ring: a second ring of conical picks behind the auger that trims the bore to full width while the screw
## cuts the core. Standing ring, pressed forward by the thrust rams; four clamp dogs, a water line for the picks.
static func _quick_fang(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zc := 1.3
	L.cylf(pt, T, 1.5, 1.94, 1.15, zc, L.rp(ST), 20, {}, 1.17)
	L.cylf(pt, T, 1.36, 1.5, 1.19, zc, L.rp(ST_D), 20, {}, 1.19)
	for k in 12:
		var t := TAU * (k + 0.5) / 12.0
		var u := _cn(t)
		var q := L.ring_pt(1.72, zc, 1.17, t)
		var out := 0.1 if sin(t) > -0.8 else 0.0      # the lowest picks stay flush: the machine stands on the ground
		M.cyl(pt, T, q + u * 0.02 + Vector3(0.08, 0, 0), Vector3(1, 0, 0), 0.12, 0.2, 6, L.rp(ST_D))         # holder
		var tip := Vector3(0.52, 0, 0) + u * out
		M.cyl(pt, T, q + Vector3(0.28, 0, 0) + tip * 0.45, tip, 0.12, tip.length() * 0.45, 6, L.rp(BAR), {}, 0.0, 0.02)   # pick
		M.dpx(pt, T, q + Vector3(0.28, 0, 0) + tip * 0.9, Color8(200, 198, 184), u)
		if hk >= 2.0:
			M.dpx(pt, T, L.ring_pt(1.43, zc, 1.205, t), BOLT, u)
	for k in 4:                                       # clamp dogs over the gearbox
		var t := PI * 0.25 + PI * 0.5 * k
		L.rod(pt, T, L.ring_pt(1.02, zc, 1.06, t), L.ring_pt(1.42, zc, 1.16, t), 0.075, L.rp(ST2), 5)
	for i in 8:                                       # water line round the back of the ring
		var t := PI * (0.05 + 0.11 * i)
		L.rod(pt, T, L.ring_pt(1.32, zc, 1.17, t), L.ring_pt(1.32, zc, 1.17, t + PI * 0.11), 0.035, L.rp(HOSE), 4)
	_hose(pt, T, L.ring_pt(1.32, zc, 1.17, PI * 0.72), Vector3(0.45, -0.75, 1.98), -0.08, 5)


# ------------------------------------------------------------------ MB-04 Hard Bite (origin on the axis of the front drum)
## Horseshoe collar with five heavy disc cutters. Their axles lie across the drum, so the discs roll forward along the wall as the drum is
## pushed ahead and split the rock at the rim before the drum has to pass; each saddle is pressed out by two short rams. Open below: the
## crawlers stand there.
static func _hard_bite(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var R := 1.2
	for i in 22:                                       # the collar, dark, in short plates
		var t := deg_to_rad(-34.0 + 248.0 * i / 22.0)
		_plate(pt, T, 1.5, 1.93, t, t + deg_to_rad(248.0 / 22.0), R + 0.08, R + 0.08, 0.0, 0.12, ST_D)
	for i in 5:
		var t := deg_to_rad(-18.0 + 54.0 * i)
		var u := _cn(t)
		var v := _cn(t + PI * 0.5)
		var c := Vector3(1.72, 0, 0) + u * (R + 0.12)
		for s: float in [-1.0, 1.0]:                  # cheeks of the saddle, axle cap, press rams
			var w := v * s * 0.27
			var q := v * s * 0.17
			M.prism(pt, T, [c + w + Vector3(-0.3, 0, 0) + u * 0.12, c + w + Vector3(0.3, 0, 0) + u * 0.12, c + q + Vector3(0.3, 0, 0) + u * 0.12, c + q + Vector3(-0.3, 0, 0) + u * 0.12],
				-u * 0.24, L.rp(ST2))
			M.cyl(pt, T, c + v * s * 0.3 + u * 0.02, v, 0.09, 0.04, 6, L.rp(DARK))
			M.cyl(pt, T, c + Vector3(s * 0.38, 0, 0) - u * 0.03, u, 0.07, 0.1, 6, L.rp(DARK))
		M.cyl(pt, T, c + u * 0.03, v, 0.33, 0.045, 14, L.rp(Color8(188, 188, 180)))          # the disc with its hub
		M.cyl(pt, T, c + u * 0.03, v, 0.17, 0.12, 8, L.rp(DARK))
	if hk >= 2.0:
		for i in 24:
			var t := deg_to_rad(-30.0 + 240.0 * i / 23.0)
			M.dpx(pt, T, L.ring_pt(1.54, 0.0, R + 0.095, t), BOLT, _cn(t))


# ------------------------------------------------------------------ MB-05 Full Squad Hold
## Raised troop roof behind the gun station: sloped armoured casemate bolted on the drum, two round hatches with periscopes, vision slits,
## grab rails, air filter at the rear.
static func _full_squad(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	L.bx(pt, T, -2.28, -0.5, -1.06, 1.06, 2.66, 2.8, L.rp(ST_D))                            # bolted flange
	L.bx(pt, T, -2.24, -0.54, -1.0, 1.0, 2.8, 3.62, L.rp(ST2), Vector3(0.34, 0.12, 0.26))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.32)
		for i in 3:
			var x := -2.0 + i * 0.5
			M.dline(pt, T, Vector3(x + 0.04, s * 0.865, 3.24), Vector3(x + 0.26, s * 0.865, 3.24), Color8(24, 28, 32), nl)
			M.dline(pt, T, Vector3(x, s * 0.835, 3.34), Vector3(x + 0.3, s * 0.835, 3.34), BAR, nl)
			M.dline(pt, T, Vector3(x - 0.12, s * 0.985, 2.86), Vector3(x - 0.12, s * 0.8, 3.46), ST_D, nl)
		L.rod(pt, T, Vector3(-2.05, s * 0.86, 3.6), Vector3(-1.0, s * 0.86, 3.6), 0.03, L.rp(BAR), 4)         # grab rail
		for x: float in [-2.05, -1.0]:
			L.rod(pt, T, Vector3(x, s * 0.78, 3.5), Vector3(x, s * 0.86, 3.6), 0.03, L.rp(ST_D), 4)
		for i in 6:
			M.dpx(pt, T, Vector3(-2.15 + i * 0.3, s * 1.07, 2.74), BOLT, Vector3(0, s, 0))
	for x: float in [-1.78, -1.12]:                                                       # the two hatches
		L.cylz(pt, T, x, 0.0, 3.6, 3.68, 0.31, L.rp(ST_D), 14)
		L.cylz(pt, T, x, 0.0, 3.68, 3.76, 0.25, L.rp(BAR), 14, {}, 0.2)
		L.rod(pt, T, Vector3(x - 0.08, 0.0, 3.8), Vector3(x + 0.08, 0.0, 3.8), 0.025, L.rp(DARK), 4)
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, x - 0.09, x + 0.09, s * 0.44 - 0.06, s * 0.44 + 0.06, 3.6, 3.74, L.rp(DARK))          # periscope
			M.dpx(pt, T, Vector3(x, s * 0.51, 3.69), GLASS, Vector3(0, s, 0))
	L.bx(pt, T, -2.52, -2.22, -0.5, 0.5, 2.86, 3.24, L.rp(ST2))                              # air filter box over the ramp
	for i in 3:
		M.dline(pt, T, Vector3(-2.53, -0.42, 2.95 + i * 0.1), Vector3(-2.53, 0.42, 2.95 + i * 0.1), BOLT, Vector3(-1, 0, 0))
	if hk >= 2.0:
		for x: float in [-1.78, -1.12]:
			for k in 10:
				M.dpx(pt, T, Vector3(x + cos(TAU * k / 10.0) * 0.28, sin(TAU * k / 10.0) * 0.28, 3.69), BOLT, UP)


# ------------------------------------------------------------------ MB-06 Hot Swap
## At the tail a carrier frame with a whole spare torch-ring cassette (ring, cold nozzles, ceramic dome) on two slide rails, held by four
## clamps, and over it a second cooling pack: upright fins between two header pipes, fed from the heat exchanger.
static func _hot_swap(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zc := 1.55
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(-3.45, s * 1.02, 0.7), Vector3(-4.45, s * 1.02, 0.7), 0.16, 0.16, L.rp(ST2))      # slide rails
		L.beam(pt, T, Vector3(-3.5, s * 1.02, 1.75), Vector3(-4.3, s * 1.02, 0.76), 0.09, 0.09, L.rp(ST_D))     # brace
		L.bx(pt, T, -4.02, -3.86, s * 1.02 - 0.08, s * 1.02 + 0.08, 0.7, 2.7, L.rp(ST_D))                       # upright
	L.cylf(pt, T, -4.1, -3.72, 0.94, zc, L.rp(ST), 18)                                       # the cassette
	L.cylf(pt, T, -4.16, -4.1, 0.9, zc, L.rp(ST_D), 18)
	L.cylf(pt, T, -4.55, -4.16, 0.26, zc, L.rp(DOME), 14, {}, 0.6)
	for k in 12:
		var t := TAU * k / 12.0
		M.cyl(pt, T, L.ring_pt(-4.2, zc, 0.77, t), Vector3(1, 0, 0), 0.06, 0.05, 5, L.rp(BAR))
		M.dpx(pt, T, L.ring_pt(-4.26, zc, 0.77, t), BOLT, Vector3(-1, 0, 0))
	for k in 4:                                       # clamps
		var t := PI * 0.25 + PI * 0.5 * k
		M.cyl(pt, T, L.ring_pt(-3.93, zc, 0.99, t), Vector3(1, 0, 0), 0.1, 0.16, 5, L.rp(DARK))
	for s: float in [-1.0, 1.0]:                       # cooling pack
		L.rod(pt, T, Vector3(-3.95, s * 1.12, 2.78), Vector3(-3.95, s * 1.12, 3.42), 0.11, L.rp(ST2), 8)
		_hose(pt, T, Vector3(-3.95, s * 1.14, 2.8), Vector3(-3.5, s * 1.2, 1.8), 0.05, 5)
	L.bx(pt, T, -4.36, -3.56, -1.1, 1.1, 2.66, 2.76, L.rp(ST_D))
	for i in 8:
		var y := -0.94 + i * 0.2686
		L.bx(pt, T, -4.34, -3.58, y - 0.035, y + 0.035, 2.76, 3.52, L.rp(BAR if i % 2 == 0 else ST), Vector3.ZERO, {"edge": false})
	for z: float in [2.95, 3.3]:
		L.rod(pt, T, Vector3(-3.95, -1.1, z), Vector3(-3.95, 1.1, z), 0.05, L.rp(COIL), 5)
	if hk >= 2.0:
		for k in 24:
			M.dpx(pt, T, L.ring_pt(-3.8, zc, 0.95, TAU * k / 24.0), BOLT, _cn(TAU * k / 24.0))


# ------------------------------------------------------------------ MB-07 Crossfire (origin on the ring of the gun station)
## Gun shield in five plates that turns with the station (slot for the barrel, room to elevate) and a large ammunition box on the right with an
## armoured feed chute into the receiver. The left side stays free: there the empties fly and the old magazine is changed.
static func _crossfire(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 3.0)
	var x := 0.62
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(x, s * 0.16, 1.42), Vector3(x, s * 0.62, 1.42), Vector3(x - 0.12, s * 0.62, 2.34), Vector3(x - 0.12, s * 0.16, 2.34)], Vector3(-0.07, 0, 0), L.rp(ST))
		M.prism(pt, T, [Vector3(x, s * 0.63, 1.42), Vector3(x - 0.42, s * 0.98, 1.5), Vector3(x - 0.5, s * 0.94, 2.2), Vector3(x - 0.12, s * 0.63, 2.34)], Vector3(-0.06, -s * 0.03, 0), L.rp(ST2))
		_strut(pt, T, Vector3(0.05, s * 0.38, 1.48), Vector3(x - 0.06, s * 0.45, 1.6))
		_strut(pt, T, Vector3(0.0, s * 0.42, 1.48), Vector3(x - 0.16, s * 0.5, 2.15))
		for z: float in [1.52, 2.2]:
			M.dpx(pt, T, Vector3(x - 0.12 * (z - 1.42) / 0.92 + 0.01, s * 0.52, z), BOLT, Vector3(1, 0, 0))
	M.prism(pt, T, [Vector3(x - 0.09, -0.17, 2.14), Vector3(x - 0.09, 0.17, 2.14), Vector3(x - 0.12, 0.17, 2.34), Vector3(x - 0.12, -0.17, 2.34)], Vector3(-0.07, 0, 0), L.rp(ST))
	M.dpoly(pt, T, [Vector3(x - 0.06, 0.28, 2.05), Vector3(x - 0.06, 0.5, 2.05), Vector3(x - 0.075, 0.5, 2.18), Vector3(x - 0.075, 0.28, 2.18)], GLASS, Vector3(1, 0, 0))
	# ammunition box on its tray, latched lid, feed chute
	L.beam(pt, T, Vector3(-0.1, 0.35, 1.44), Vector3(-0.1, 1.12, 1.44), 0.5, 0.07, L.rp(ST_D))
	L.bx(pt, T, -0.55, 0.22, 0.5, 1.14, 1.48, 2.12, L.rp(ST2))
	L.bx(pt, T, -0.59, 0.26, 0.46, 1.18, 2.12, 2.2, L.rp(BAR))
	for z: float in [1.66, 1.92]:
		M.dline(pt, T, Vector3(-0.5, 1.15, z), Vector3(0.17, 1.15, z), ST_D, Vector3(0, 1, 0))
	for xx: float in [-0.4, 0.05]:
		M.dline(pt, T, Vector3(xx, 1.19, 2.2), Vector3(xx, 1.15, 2.0), BOLT, Vector3(0, 1, 0))
	var p := Vector3(-0.1, 0.72, 2.2)
	for i in range(1, 6):
		var t := float(i) / 5.0
		var q := Vector3(-0.1 + 0.14 * t, 0.72 - 0.44 * t, 2.2 + 0.24 * sin(PI * t * 0.85) - 0.28 * t)
		L.beam(pt, T, p, q, 0.2, 0.1, L.rp(ST if i % 2 == 0 else ST_D))
		p = q
	if hk >= 2.0:
		for i in 5:
			M.dpx(pt, T, Vector3(-0.5 + i * 0.16, 1.15, 1.54), BOLT, Vector3(0, 1, 0))


static func _strut(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3) -> void:
	L.rod(pt, T, a, b, 0.04, L.rp(ST_D), 5)


# ------------------------------------------------------------------ MB-08 Ram Prow (moves with the front shield)
## Thick armoured collar behind the cutter: heavy plates bolted round the front shield, wedge-shaped toward the front edge, with a hardened
## block on each; sliding guard beams run back over the telescopic joint. Open below for the crawlers; as wide as the gripper shoes.
static func _ram_prow(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zc := 1.62
	var n := 9
	for i in n:
		var t0 := deg_to_rad(-32.0 + 244.0 * i / n + 1.6)
		var t1 := deg_to_rad(-32.0 + 244.0 * (i + 1) / n - 1.6)
		var tm := (t0 + t1) * 0.5
		var col := ST if i % 2 == 0 else ST2
		_plate(pt, T, 3.2, 4.1, t0, t1, 1.7, 1.7, zc, 0.26, col)
		_plate(pt, T, 4.1, 4.76, t0, t1, 1.7, 1.52, zc, 0.12, col)
		_plate(pt, T, 4.42, 4.86, tm - 0.1, tm + 0.1, 1.7, 1.56, zc, 0.14, BAR)               # hardened block
		for x: float in [3.32, 3.96]:
			for t: float in [t0 + 0.07, t1 - 0.07]:
				M.dpx(pt, T, L.ring_pt(x, zc, 1.72, t), BOLT, _cn(tm))
		if hk >= 2.0:
			M.dline(pt, T, L.ring_pt(3.64, zc, 1.715, t0 + 0.04), L.ring_pt(3.64, zc, 1.715, t1 - 0.04), ST_D, _cn(tm))
	for d: float in [12.0, 51.0, 90.0, 129.0, 168.0]:      # guard beams over the joint, their tails in guide shoes
		var t := deg_to_rad(d)
		_plate(pt, T, 1.72, 3.25, t - 0.12, t + 0.12, 1.6, 1.6, zc, 0.13, ST_D)
		_plate(pt, T, 1.62, 1.98, t - 0.19, t + 0.19, 1.63, 1.63, zc, 0.2, ST2)
		M.dpx(pt, T, L.ring_pt(1.8, zc, 1.65, t), BOLT, _cn(t))
	for s: float in [-1.0, 1.0]:                           # lifting eyes
		var t := PI * 0.5 + s * 0.3
		L.rod(pt, T, L.ring_pt(3.5, zc, 1.68, t), L.ring_pt(3.5, zc, 1.86, t), 0.05, L.rp(BAR), 5)


# ------------------------------------------------------------------ MB-09 Roof Master
## Behind the head a roof shield of five curved slats on two ribs, pressed against the roof by four rams from the beam; behind it a rack of rock
## bolts with their washer plates on both sides of the belt, which stays free for the muck.
static func _roof_master(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zc := 2.0
	var R := 1.78
	for i in 5:
		var t := deg_to_rad(52.0 + 15.8 * i)               # the tails end unevenly, like fingers
		_plate(pt, T, 0.0 if i % 2 == 0 else 0.4, 2.25, t, t + deg_to_rad(10.6), R, R, zc, 0.1, ST2 if i % 2 == 0 else ST)
	for x: float in [0.45, 1.85]:
		for i in 6:
			var t := deg_to_rad(50.0 + 80.0 * i / 6.0)
			L.beam(pt, T, L.ring_pt(x, zc, R - 0.16, t), L.ring_pt(x, zc, R - 0.16, t + deg_to_rad(80.0 / 6.0)), 0.14, 0.12, L.rp(ST_D))
		for s: float in [-1.0, 1.0]:
			_ram(pt, T, Vector3(x, s * 0.4, 2.42), L.ring_pt(x, zc, R - 0.18, PI * 0.5 - s * 0.5), 0.1, 0.5)
			L.bx(pt, T, x - 0.14, x + 0.14, s * 0.38 - 0.1, s * 0.38 + 0.1, 2.38, 2.5, L.rp(ST_D))
	for x: float in [-2.9, -1.7, -0.5]:                      # rack: posts beside the belt, trays, end plates
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, x - 0.06, x + 0.06, s * 0.38 - 0.05, s * 0.38 + 0.05, 2.38, 3.3, L.rp(ST_D))
			L.beam(pt, T, Vector3(x, s * 0.34, 2.82), Vector3(x, s * 0.98, 2.82), 0.1, 0.09, L.rp(ST2))
			L.bx(pt, T, x - 0.05, x + 0.05, s * 0.96 - 0.04, s * 0.96 + 0.04, 2.8, 3.24, L.rp(ST2))
	for s: float in [-1.0, 1.0]:
		for j in 3:
			for k in 2:
				var y := s * (0.52 + 0.17 * j)
				var z := 2.94 + 0.17 * k
				var f := -3.12 + 0.1 * ((j + k) % 2)
				L.rod(pt, T, Vector3(f, y, z), Vector3(f + 2.8, y, z), 0.055, L.rp(BAR if (j + k) % 2 == 0 else ST), 5)
				L.bx(pt, T, f + 0.05, f + 0.1, y - 0.085, y + 0.085, z - 0.085, z + 0.085, L.rp(ST_D))       # washer plate
	if hk >= 2.0:
		for i in 5:
			var t := deg_to_rad(57.3 + 15.8 * i)
			for x: float in [0.6, 1.85, 2.1]:
				M.dpx(pt, T, L.ring_pt(x, zc, R + 0.015, t), BOLT, _cn(t))


# ------------------------------------------------------------------ MB-10 Second Shift
## Second muck belt over the whole gantry between duct and cabin: takes over behind the tail skin, runs on posts of the upper deck and throws
## off behind the last segment over a boom with a drive drum, motor and chute.
static func _second_shift(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.6)
	var y := -0.28
	var a := Vector3(-1.75, y, 7.2)
	var b := Vector3(-9.2, y, 7.42)
	var c := Vector3(-11.6, y, 7.95)
	for x: float in [-3.1, -5.6, -7.6, -9.0]:
		var z := lerpf(a.z, b.z, (x - a.x) / (b.x - a.x))
		L.rod(pt, T, Vector3(x, y - 0.12, 5.3), Vector3(x, y - 0.12, z - 0.2), 0.09, L.rp(ST2), 6)
		L.beam(pt, T, Vector3(x, y - 0.6, z - 0.24), Vector3(x, y + 0.6, z - 0.24), 0.14, 0.12, L.rp(ST_D))
		L.bx(pt, T, x - 0.2, x + 0.2, y - 0.3, y + 0.06, 5.29, 5.36, L.rp(ST_D))
	for q: Array in [[a, b], [b, c]]:
		var p0: Vector3 = q[0]
		var p1: Vector3 = q[1]
		L.beam(pt, T, p0, p1, 0.82, 0.1, L.rp(HOSE))                                         # belt
		for s: float in [-1.0, 1.0]:                                                       # truss
			var o := Vector3(0, s * 0.5, 0)
			L.beam(pt, T, p0 + o + UP * 0.13, p1 + o + UP * 0.13, 0.09, 0.1, L.rp(BAR))
			L.beam(pt, T, p0 + o - UP * 0.28, p1 + o - UP * 0.28, 0.08, 0.08, L.rp(ST))
			var n := roundi(p0.distance_to(p1) / 0.75)
			for i in n:
				var u := p0.lerp(p1, float(i) / n) + o
				var w := p0.lerp(p1, float(i + 1) / n) + o
				L.rod(pt, T, u + UP * (0.12 if i % 2 == 0 else -0.27), w + UP * (-0.27 if i % 2 == 0 else 0.12), 0.035, L.rp(ST), 4)
		var m := roundi(p0.distance_to(p1) / 0.34)
		for i in m:                                                                         # muck on the belt
			var u := p0.lerp(p1, (i + 0.5) / m) + Vector3(0, 0.2 * (((i * 7) % 5) - 2) * 0.5, 0.07)
			M.dpx(pt, T, u, MUCK if i % 3 != 0 else MUCK.darkened(0.25), UP)
			M.dpx(pt, T, u + Vector3(0.1, 0.05, 0), MUCK.darkened(0.12), UP)
	L.bx(pt, T, -2.35, -1.62, y - 0.56, y + 0.56, 7.3, 7.62, L.rp(ST2), Vector3(-0.08, -0.08, -0.08))        # loading hopper
	for s: float in [-1.0, 1.0]:                                                            # stays of the boom
		L.rod(pt, T, Vector3(-9.1, y + s * 0.5, 5.35), Vector3(-10.9, y + s * 0.5, 7.5), 0.07, L.rp(ST_D), 5)
	L.cylr(pt, T, -11.6, 7.9, y - 0.45, y + 0.45, 0.27, L.rp(ST_D), 12)                       # drive drum, motor, chute
	L.cylr(pt, T, -11.6, 7.9, y + 0.5, y + 0.98, 0.21, L.rp(DARK), 10)
	L.bx(pt, T, -12.15, -11.72, y - 0.48, y + 0.48, 6.95, 8.05, L.rp(ST), Vector3(0.0, 0.16, 0.0))
	L.bx(pt, T, -12.1, -11.76, y - 0.36, y + 0.36, 6.55, 6.95, L.rp(HOSE))                   # rubber skirt
	_hose(pt, T, Vector3(-11.5, y + 0.8, 7.7), Vector3(-9.1, y + 0.56, 7.2), 0.12, 7)
	if hk >= 2.0:
		for i in 16:
			var u := a.lerp(b, (i + 0.5) / 16.0)
			for s: float in [-1.0, 1.0]:
				M.dpx(pt, T, u + Vector3(0, s * 0.55, 0.13), BOLT, Vector3(0, s, 0))


# ------------------------------------------------------------------ MB-11 Far Reach
## Navigation dome on a flanged pedestal over the tail, and round the tail cone a twin loop coil on four struts that finds the machine's place
## and course through the rock.
static func _far_reach(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zc := 1.32
	var x := -4.36
	L.cylz(pt, T, x, 0.0, 2.2, 2.34, 0.46, L.rp(ST_D), 14)
	L.cylz(pt, T, x, 0.0, 2.34, 2.52, 0.36, L.rp(ST2), 14)
	var pr := 0.44
	for i in 4:
		var a0 := PI * 0.5 * i / 4.0
		var a1 := PI * 0.5 * (i + 1) / 4.0
		L.cylz(pt, T, x, 0.0, 2.52 + 0.5 * sin(a0), 2.52 + 0.5 * sin(a1), pr, L.rp(DOME), 14, {"edge": false}, maxf(0.05, 0.44 * cos(a1)))
		pr = maxf(0.05, 0.44 * cos(a1))
	for k in 8:
		M.dpx(pt, T, Vector3(x + cos(TAU * k / 8.0) * 0.41, sin(TAU * k / 8.0) * 0.41, 2.35), BOLT, UP)
	_hose(pt, T, Vector3(x + 0.4, 0.12, 2.38), Vector3(-2.95, 0.12, 2.36), -0.02, 5)
	var n := 20
	for xx: float in [-5.32, -5.06]:
		for i in n:
			var t := TAU * i / n
			L.rod(pt, T, L.ring_pt(xx, zc, 1.13, t), L.ring_pt(xx, zc, 1.13, t + TAU / n), 0.085, L.rp(COIL if i % 5 != 0 else ST_D), 6)
	for k in 4:
		var t := PI * 0.25 + PI * 0.5 * k
		L.beam(pt, T, L.ring_pt(-4.62, zc, 0.98, t), L.ring_pt(-5.4, zc, 1.13, t), 0.12, 0.1, L.rp(ST))
		L.rod(pt, T, L.ring_pt(-5.4, zc, 0.5, t), L.ring_pt(-5.36, zc, 1.1, t), 0.045, L.rp(ST_D), 5)
	L.bx(pt, T, -5.4, -4.98, 0.92, 1.2, 1.12, 1.52, L.rp(ST2))                                # junction box and its cable
	_hose(pt, T, Vector3(-5.0, 1.08, 1.4), Vector3(-4.4, 0.92, 1.72), 0.06, 5)
	if hk >= 2.0:
		for i in n:
			for xx: float in [-5.32, -5.06]:
				M.dpx(pt, T, L.ring_pt(xx, zc, 1.22, TAU * (i + 0.5) / n), COIL.lightened(0.25), _cn(TAU * (i + 0.5) / n))


# ------------------------------------------------------------------ MB-12 Continuous Liner
## Second segment magazine on its own bogie behind the back-up deck: two stacks of precast segments between corner posts, over them a lifting
## portal whose rail runs on into the borer's segment rail, with a hoist trolley and its hook beam.
static func _continuous_liner(S: Array, T: Dictionary, hk: float) -> void:
	var pt := M.part(S, 2.4)
	var zr := 4.87
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(-9.45, s * 0.82, 0.62), Vector3(-6.75, s * 0.82, 0.62), 0.2, 0.2, L.rp(ST2))      # frame
		for x: float in [-9.0, -8.3, -7.6, -6.95]:
			L.cylr(pt, T, x, 0.3, s * 0.82 - 0.14, s * 0.82 + 0.14, 0.3, L.rp(DARK), 10)
			M.dpx(pt, T, Vector3(x, s * 0.97, 0.3), BAR, Vector3(0, s, 0))
	for x: float in [-9.4, -8.1, -6.8]:
		L.beam(pt, T, Vector3(x, -1.2, 0.72), Vector3(x, 1.2, 0.72), 0.16, 0.12, L.rp(ST_D))
	L.beam(pt, T, Vector3(-6.75, 0.0, 0.66), Vector3(-6.3, 0.0, 0.72), 0.2, 0.14, L.rp(ST_D))                  # drawbar
	for x: float in [-8.72, -7.42]:                                                            # the two stacks
		for j in 4:
			var z := 0.98 + j * 0.36
			for i in 4:
				var a0 := PI * 0.5 - 0.46 + i * 0.23
				var q := func(xx: float, t: float) -> Vector3: return Vector3(xx, cos(t) * 2.36, z + (sin(t) - 0.88) * 2.36)
				M.prism(pt, T, [q.call(x - 0.58, a0), q.call(x + 0.58, a0), q.call(x + 0.58, a0 + 0.23), q.call(x - 0.58, a0 + 0.23)], Vector3(0, 0, -0.25), L.rp(CONC if j % 2 == 0 else CONC.darkened(0.08)), {"edge": false})
			for s: float in [-1.0, 1.0]:
				M.dline(pt, T, Vector3(x - 0.58, s * 1.055, z - 0.03), Vector3(x + 0.58, s * 1.055, z - 0.03), CONC_D, Vector3(0, s, 0))
				L.bx(pt, T, x - 0.42, x - 0.3, s * 0.8 - 0.08, s * 0.8 + 0.08, z - 0.28, z - 0.18, L.rp(ST_D))       # timber between the layers
	for x: float in [-9.4, -6.8]:                                                              # portal
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(x, s * 1.22, 0.7), Vector3(x, s * 1.22, 3.35), 0.14, 0.14, L.rp(ST))
			L.beam(pt, T, Vector3(x, s * 1.22, 3.35), Vector3(x, s * 0.12, zr + 0.02), 0.13, 0.13, L.rp(ST))
			L.rod(pt, T, Vector3(x, s * 1.22, 2.7), Vector3(x + (0.7 if x < -8.0 else -0.7), s * 1.22, 3.3), 0.05, L.rp(ST_D), 4)
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(-9.4, s * 1.22, 3.32), Vector3(-6.8, s * 1.22, 3.32), 0.1, 0.12, L.rp(ST2))
	L.beam(pt, T, Vector3(-9.75, 0.0, zr + 0.1), Vector3(-6.12, 0.0, zr + 0.1), 0.22, 0.2, L.rp(BAR))           # rail
	L.bx(pt, T, -9.85, -9.75, -0.17, 0.17, zr - 0.06, zr + 0.26, L.rp(DARK))
	L.bx(pt, T, -7.8, -7.1, -0.24, 0.24, zr - 0.2, zr, L.rp(DARK))                              # hoist trolley, chains, hook beam
	for x: float in [-7.68, -7.2]:
		L.rod(pt, T, Vector3(x, 0.0, zr - 0.2), Vector3(x, 0.0, 2.78), 0.06, L.rp(ST_D), 4)
	L.beam(pt, T, Vector3(-7.95, 0.0, 2.72), Vector3(-6.92, 0.0, 2.72), 0.16, 0.14, L.rp(BAR))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-7.42, 0.0, 2.72), Vector3(-7.42, s * 0.62, 2.2), 0.04, L.rp(ST_D), 4)
	if hk >= 2.0:
		for x: float in [-9.4, -6.8]:
			for s: float in [-1.0, 1.0]:
				for z: float in [0.95, 1.7, 2.45, 3.2]:
					M.dpx(pt, T, Vector3(x, s * 1.3, z), BOLT, Vector3(0, s, 0))
