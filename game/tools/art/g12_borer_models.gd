extends RefCounted
## G12 "Tunnel Fleet": the twelve MB borers as metre-scale models (docs/g12/MB_BORER_DESIGNS.md). Each builder adds
## its parts to scene S under pose T (f = forward toward the cutter, r = right, z = up, metres) through the project
## model kit, so one model renders in every facing. Used by tools/art/g12_borer_designs.gd for the design contact
## sheet (BOR-01); the full sheets of BOR-02 will be drawn from the same builders once the designs are approved.
## Family marks shared by all twelve: hazard collar behind the cutter, worn-steel cutting gear, team band on the hull.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const HULL := Color8(106, 112, 90)
const HULL_D := Color8(84, 90, 74)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(46, 48, 50)
const OCHRE := Color8(168, 138, 70)
const MATTE := Color8(64, 70, 78)
const MATTE_V := Color8(66, 64, 80)
const CONC := Color8(178, 174, 160)
const PIPE_B := Color8(84, 110, 128)
const RUST := Color8(132, 84, 54)
const HOT := Color8(255, 150, 58)
const HOT_L := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const TEAMG := Color8(152, 152, 152)

## id -> [designation, name, function word, length m]
const LIST := [
	["mb01", "MB-01", "WRAITH", "SCOUT"], ["mb02", "MB-02", "NEEDLE", "EARLY WARNING"],
	["mb03", "MB-03", "VIPER", "FAST INFANTRY EXIT"], ["mb04", "MB-04", "DELVER", "DIG-PLAN WORKHORSE"],
	["mb05", "MB-05", "BADGER", "ARMOURED CARRIER"], ["mb06", "MB-06", "STRIKER", "FASTEST BREAKTHROUGH"],
	["mb07", "MB-07", "WATCHDOG", "COUNTER-TUNNELLING"], ["mb08", "MB-08", "IRONCLAD", "HEAVY LIFT"],
	["mb09", "MB-09", "TITAN", "DEEPENING"], ["mb10", "MB-10", "LEVIATHAN", "VEHICLE GALLERIES"],
	["mb11", "MB-11", "PHANTOM", "CHOSEN EXIT"], ["mb12", "MB-12", "ATLAS", "FINISHED ROUTES"]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	match id:
		"mb01": mb01(S, T)
		"mb02": mb02(S, T)
		"mb03": mb03(S, T)
		"mb04": mb04(S, T)
		"mb05": mb05(S, T)
		"mb06": mb06(S, T)
		"mb07": mb07(S, T)
		"mb08": mb08(S, T)
		"mb09": mb09(S, T)
		"mb10": mb10(S, T)
		"mb11": mb11(S, T)
		"mb12": mb12(S, T)


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, zc: float, r: float) -> void:
	L.band(pt, T, f0, f1, zc, r, PI * 0.18, PI * 0.82, TEAMG, true)


## MB-01 Wraith: microtunnelling (pipe-jacking) machine. One slim sealed tube, crushing cone, no cab, low track pods.
static func mb01(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.7, 2.0, 0.66, 0.36, 0.42)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(MATTE)
	L.cylf(pt, T, -3.3, 2.5, 0.85, 1.02, sk)
	L.cylf(pt, T, 2.5, 3.25, 0.85, 1.02, L.rp(STEEL_D), 14, {}, 0.42)
	L.cylf(pt, T, 3.25, 3.42, 0.42, 1.02, L.rp(STEEL), 10)
	L.cutter_face(pt, T, 3.42, 1.02, 0.42, 3, "spoke")
	L.cylf(pt, T, -3.65, -3.3, 0.96, 1.02, L.rp(HULL_D))
	L.cylf(pt, T, -4.15, -3.65, 0.5, 1.02, L.rp(DARK), 12, {}, 0.96)
	for i in 6:
		L.ring(pt, T, -2.6 + i * 0.95, 1.02, 0.85, sk[1])
	L.hazard(pt, T, 2.28, 2.5, 1.02, 0.85)
	_team(pt, T, -1.5, -0.9, 1.02, 0.85)
	L.bx(pt, T, 1.1, 1.8, -0.22, 0.22, 1.82, 2.0, L.rp(DARK), Vector3(0.12, 0.12, 0.04))
	M.dpx(pt, T, Vector3(1.82, 0.0, 1.92), LENS)
	L.rod(pt, T, Vector3(-3.0, 0.3, 1.8), Vector3(-3.2, 0.3, 2.9), 0.03, L.rp(DARK), 3)


## MB-02 Needle: directional drilling rig. Small unmanned crawler under a long inclined drill mast, rod rack, cable reel.
static func mb02(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -1.7, 1.7, 0.62, 0.36, 0.58)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.6, 1.5, -0.52, 0.52, 0.45, 1.0, L.rp(HULL), Vector3(0.25, 0.0, 0.0))
	L.bx(pt, T, -1.6, -0.5, -0.52, 0.52, 1.0, 1.45, L.rp(HULL_D), Vector3(0.0, 0.1, 0.06))
	var a := Vector3(-2.3, -0.1, 3.3)
	var b := Vector3(2.7, -0.1, 0.8)
	var d := (b - a).normalized()
	var m := M.part(S, 2)
	L.beam(m, T, a, b, 0.34, 0.3, L.rp(OCHRE))
	for i in 12:   # rack teeth along the mast
		var q := a.lerp(b, 0.05 + 0.9 * i / 11.0)
		M.dpx(m, T, q + Vector3(0, 0.18, 0.05), Color8(60, 52, 34), Vector3(0, 1, 0))
	L.beam(m, T, a.lerp(b, 0.2), a.lerp(b, 0.36), 0.54, 0.54, L.rp(STEEL_D))               # rotary carriage
	L.rod(m, T, a.lerp(b, 0.36) + Vector3(0, 0, 0.24), b + d * 1.7 + Vector3(0, 0, 0.24), 0.07, L.rp(STEEL))   # drill string
	for i in 5:   # joint marks that travel down the turning drill string
		M.dpx(m, T, a.lerp(b, 0.4 + 0.15 * (i + L.SPIN)) + d * 0.2 + Vector3(0, 0, 0.32), DARK, Vector3(0, 0, 1))
	L.rod(m, T, Vector3(-0.3, -0.1, 1.0), a.lerp(b, 0.42), 0.08, L.rp(STEEL_D))            # mast prop
	L.rod(m, T, Vector3(0.9, -0.1, 1.0), a.lerp(b, 0.66), 0.07, L.rp(STEEL_D))
	for i in 3:   # rod rack on the right side
		L.rod(pt, T, Vector3(-1.3, 0.62, 1.12 + i * 0.17), Vector3(1.3, 0.62, 1.12 + i * 0.17), 0.07, L.rp(STEEL))
	L.cylr(pt, T, -1.15, 1.95, -0.3, 0.3, 0.5, L.rp(DARK), 10)                             # sensor-string reel
	L.cylr(pt, T, -1.15, 1.95, 0.3, 0.36, 0.58, L.rp(OCHRE), 10)
	L.cylr(pt, T, -1.15, 1.95, -0.36, -0.3, 0.58, L.rp(OCHRE), 10)
	L.bx(pt, T, 1.0, 1.4, -0.2, 0.2, 1.0, 1.3, L.rp(DARK))                                 # camera head (no cab: unmanned)
	M.dpx(pt, T, Vector3(1.42, 0.0, 1.18), LENS)
	L.rod(pt, T, Vector3(-1.5, 0.4, 1.45), Vector3(-1.6, 0.4, 2.7), 0.03, L.rp(DARK), 3)


## MB-03 Viper: auger boring machine. Long open screw out front, narrow hull, crew cab at the back.
static func mb03(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.0, 0.5, 0.56, 0.34, 0.5)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.1, 0.7, -0.74, 0.74, 0.38, 1.22, L.rp(HULL), Vector3(0.3, 0.0, 0.1))
	L.bx(pt, T, -3.1, -1.5, -0.62, 0.62, 1.22, 1.98, L.rp(HULL), Vector3(0.4, 0.1, 0.1))
	L.glass(pt, T, Vector3(-2.9, 0.58, 1.45), Vector3(-1.95, 0.58, 1.45), Vector3(-2.05, 0.55, 1.8), Vector3(-2.85, 0.55, 1.8), Vector3(0, 1, 0))
	_teamflat(pt, T, -1.3, -0.5, 0.5, 1.24)
	L.cylf(pt, T, 0.1, 0.9, 0.52, 0.86, L.rp(STEEL_D), 10)                                 # drive head
	L.cylf(pt, T, 0.9, 1.1, 0.72, 0.86, L.rp(OCHRE), 12)                                   # casing collar
	L.hazard(pt, T, 0.92, 1.08, 0.86, 0.72, 12)
	var au := M.part(S, 1)
	L.cylf(au, T, 1.1, 3.5, 0.2, 0.86, L.rp(STEEL_D), 8)                                   # auger shaft
	for i in 6:                                                                            # flights
		L.cylf(au, T, 1.3 + (i + L.SPIN) * 0.38, 1.38 + (i + L.SPIN) * 0.38, 0.6, 0.86, L.rp(STEEL), 10, {"cap_t": 2})
	L.cylf(au, T, 3.5, 3.95, 0.42, 0.86, L.rp(STEEL), 8, {}, 0.06)                         # pilot bit
	M.dpx(au, T, Vector3(3.96, 0.0, 0.86), Color8(230, 226, 200))


static func _teamflat(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], TEAMG, Vector3(0, 0, 1), true)


## MB-04 Delver: articulated three-segment shield that bends through tight turns, with a fold-out side-gallery cutter.
static func mb04(S: Array, T: Dictionary) -> void:
	var zc := 1.45
	var rad := 1.22
	var yaws := [0.0, 0.3, 0.62]
	var hl := [1.35, 1.3, 1.25]
	# The body is a chain: each segment follows the one ahead. Still, it holds the bent design pose. Moving, a wave
	# runs from the head to the tail (L.WAVE): side to side on the level, up and down when it climbs or dives.
	var still := L.WAVE < 0.0
	var poses: Array = []
	var head := Vector3(3.0, 0.5, zc) if still else Vector3(3.6, 0.0, zc)
	var mean := Vector3.ZERO
	for i in 3:
		var a: float = yaws[i] if still else (0.0 if L.WAVE_V else 0.44 * L.wave(i))
		var p: float = 0.0 if still or not L.WAVE_V else 0.3 * L.wave(i)
		var h: float = hl[i]
		var d := Vector3(cos(p) * cos(a), cos(p) * sin(a), sin(p))
		var ca := head - d * h                                                                # segment centre, on its axis
		head = ca - d * (h + 0.22)
		poses.append([ca - Vector3(-sin(p) * cos(a), -sin(p) * sin(a), cos(p)) * zc, a, p])
		mean += ca / 3.0
	var shift := Vector3.ZERO if still else Vector3(0.0, -mean.y, 0.3 - (mean.z - zc) if L.WAVE_V else 0.0)
	for i in 3:
		var a: float = poses[i][1]
		var h: float = hl[i]
		var Ti := M.sub(T, (poses[i][0] as Vector3) + shift, a, float(poses[i][2]))
		L.tracks(S, Ti, -h + 0.25, h - 0.25, 0.82, 0.45, 0.42)
		var pt := M.part(S, 1)
		L.cylf(pt, Ti, -h, h, rad, zc, L.rp(HULL if i != 1 else HULL_D), 14)
		L.cylf(pt, Ti, -h - 0.24, -h, rad * 0.8, zc, L.rp(DARK), 12)                      # bellows joint
		L.ring(pt, Ti, -h + 0.3, zc, rad, HULL_D if i != 1 else HULL)
		L.bx(pt, Ti, -0.5, 0.5, rad - 0.05, rad + 0.16, zc - 0.5, zc + 0.5, L.rp(STEEL_D))   # gripper pad
		M.dline(pt, Ti, Vector3(-0.5, rad + 0.18, zc), Vector3(0.5, rad + 0.18, zc), STEEL, Vector3(0, 1, 0))
		if i == 1:
			_team(pt, Ti, -0.7, 0.7, zc, rad)
		if i == 2:
			L.rod(pt, Ti, Vector3(-h - 0.2, 0.0, zc - 0.5), Vector3(-h - 1.6, 0.3, 0.25), 0.2, L.rp(RUST), 6)   # spoil hose
		if i == 0:
			L.hazard(pt, Ti, h - 0.3, h, zc, rad)
			L.cylf(pt, Ti, h, h + 0.3, rad + 0.03, zc, L.rp(STEEL_D), 14)
			L.cylf(pt, Ti, h + 0.3, h + 1.0, rad + 0.03, zc, L.rp(STEEL), 14, {}, 0.3)       # dome cutterhead
			for k in 3:
				for j in 8:
					M.dpx(pt, Ti, L.ring_pt(h + 0.42 + k * 0.2, zc, rad * (0.92 - k * 0.24), TAU * (j + k * 0.5 + L.SPIN) / 8.0), Color8(226, 222, 200))
			M.dline(pt, Ti, Vector3(0.2, 0.5, zc + rad * 0.86), Vector3(0.9, 0.5, zc + rad * 0.86), LENS, Vector3(0, 0.5, 0.86))
			var ar := M.part(S, 2)
			L.cylz(ar, Ti, -0.6, rad + 0.1, zc + 0.3, zc + 0.75, 0.3, L.rp(OCHRE), 8)        # side-cutter pivot
			L.beam(ar, Ti, Vector3(-0.6, rad + 0.1, zc + 0.55), Vector3(0.9, rad + 1.1, zc + 0.35), 0.3, 0.3, L.rp(OCHRE))
			M.cyl(ar, Ti, Vector3(1.05, rad + 1.25, zc + 0.3), Vector3(0.55, 0.83, 0.0), 0.55, 0.28, 10, L.rp(STEEL), {})   # gallery cutter drum
			for j in 8:
				var t := TAU * (j + L.SPIN) / 8.0
				M.dpx(ar, Ti, Vector3(1.22 + cos(t) * 0.1, rad + 1.5, zc + 0.3 + sin(t) * 0.42), Color8(226, 222, 200))


## MB-05 Badger: single-shield TBM scaled to an APC. Short fat armoured drum, full-face cutterhead, rear ramp, roof MG.
static func mb05(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.4, 2.0, 1.12, 0.62, 0.72)
	var pt := M.part(S, 1)
	var zc := 1.68
	L.cylf(pt, T, -2.3, 2.25, 1.45, zc, L.rp(HULL), 16)
	L.cylf(pt, T, -1.0, -0.75, 1.53, zc, L.rp(HULL_D), 16)
	L.cylf(pt, T, 0.85, 1.1, 1.53, zc, L.rp(HULL_D), 16)
	L.hazard(pt, T, 1.95, 2.25, zc, 1.45)
	_team(pt, T, -0.5, 0.5, zc, 1.45)
	L.cylf(pt, T, 2.25, 2.55, 1.47, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 2.55, zc, 1.47, 4, "spoke", PI / 4.0)
	var rm := M.part(S, 1)
	L.beam(rm, T, Vector3(-2.3, 0.0, 1.0), Vector3(-3.7, 0.0, 0.1), 1.9, 0.12, L.rp(STEEL_D))   # troop ramp, lowered
	var g := M.part(S, 2)
	L.cylz(g, T, 0.3, 0.0, 3.1, 3.3, 0.36, L.rp(STEEL_D), 8)                               # remote weapon station
	L.bx(g, T, 0.05, 0.7, -0.18, 0.18, 3.3, 3.62, L.rp(HULL_D))
	L.rod(g, T, Vector3(0.7, 0.0, 3.48), Vector3(1.9, 0.0, 3.5), 0.05, L.rp(DARK), 4)
	L.bx(g, T, 0.2, 0.5, 0.18, 0.42, 3.3, 3.52, L.rp(DARK))


## MB-06 Striker: hard-rock dome with a thermal spallation torch ring. Faceted hull, cooling-fin comb and stacks aft.
static func mb06(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.2, 1.6, 1.0, 0.5, 0.62)
	var pt := M.part(S, 1)
	var zc := 1.45
	M.cyl(pt, T, Vector3(0.4, 0, zc), Vector3(1, 0, 0), 1.18, 1.8, 6, L.rp(HULL), {}, 0.0)   # hex pressure hull
	_teamflat(pt, T, -0.6, 0.4, 0.45, zc + 1.03)
	L.cylf(pt, T, 2.2, 2.5, 1.3, zc, L.rp(STEEL_D), 14)                                    # torch ring
	for i in 14:
		var t := TAU * i / 14.0
		M.dpx(pt, T, L.ring_pt(2.53, zc, 1.18, t), HOT if i % 2 == 0 else HOT_L, Vector3(1, 0, 0))
	L.ring(pt, T, 2.35, zc, 1.3, HOT, 14)
	L.cylf(pt, T, 2.5, 3.4, 1.08, zc, L.rp(STEEL), 14, {}, 0.62)                           # dome
	L.cylf(pt, T, 3.4, 4.0, 0.62, zc, L.rp(STEEL), 12, {}, 0.2)
	L.cutter_face(pt, T, 4.0, zc, 0.2, 3, "spoke")
	for i in 10:   # disc cutters on the dome
		var t := TAU * i / 10.0
		M.dpx(pt, T, L.ring_pt(2.95, zc, 0.88, t), Color8(226, 222, 200), Vector3(0.6, cos(t), sin(t)))
		M.dpx(pt, T, L.ring_pt(3.65, zc, 0.46, t + 0.3), Color8(226, 222, 200), Vector3(0.6, cos(t), sin(t)))
	var rd := M.part(S, 1)
	L.bx(rd, T, -3.5, -1.4, -1.28, 1.28, 0.62, 2.0, L.rp(HULL_D))                          # heat exchanger
	for i in 7:   # cooling fins
		L.bx(rd, T, -3.4 + i * 0.29, -3.3 + i * 0.29, -1.15, 1.15, 2.0, 3.3, L.rp(STEEL_D), Vector3.ZERO, {"edge": false})
	M.dline(rd, T, Vector3(-3.4, 1.29, 1.2), Vector3(-1.5, 1.29, 1.2), HOT, Vector3(0, 1, 0))
	M.dline(rd, T, Vector3(-3.4, 1.29, 1.5), Vector3(-1.5, 1.29, 1.5), Color8(170, 80, 40), Vector3(0, 1, 0))
	for s in [-1.0, 1.0]:
		L.cylz(pt, T, -1.0, s * 0.7, 2.4, 4.1, 0.17, L.rp(DARK), 6)                       # exhaust stacks


## MB-07 Watchdog: seismic listening carrier. Low hull on four spread outriggers, array mast, autocannon station, probe drill.
static func mb07(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.3, 2.1, 1.05, 0.5, 0.6)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.4, 2.2, -1.3, 1.3, 0.45, 1.3, L.rp(HULL), Vector3(0.7, 0.3, 0.25))
	_teamflat(pt, T, -0.4, 0.3, 0.7, 1.32)
	for sf in [-1.0, 1.0]:
		for sr in [-1.0, 1.0]:
			var og := M.part(S, 1)
			var a := Vector3(sf * 1.5, sr * 1.0, 1.05)
			var b := Vector3(sf * 2.7, sr * 2.8, 0.55)
			L.beam(og, T, a, b, 0.2, 0.2, L.rp(OCHRE))
			L.rod(og, T, b, Vector3(b.x, b.y, 0.12), 0.09, L.rp(STEEL))
			L.cylz(og, T, b.x, b.y, 0.0, 0.14, 0.42, L.rp(STEEL_D), 8)                      # geophone pad
	var ms := M.part(S, 2)
	L.rod(ms, T, Vector3(-1.1, 0.0, 1.3), Vector3(-1.1, 0.0, 4.4), 0.1, L.rp(STEEL_D))     # listening mast
	L.bx(ms, T, -1.2, -1.06, -0.8, 0.8, 3.4, 4.4, L.rp(DARK))                              # array panel
	for i in 4:
		for j in 3:
			M.dpx(ms, T, Vector3(-1.04, -0.6 + i * 0.4, 3.6 + j * 0.3), LENS, Vector3(1, 0, 0))
	L.rod(ms, T, Vector3(-1.1, 0.0, 2.4), Vector3(-0.3, 0.0, 1.3), 0.05, L.rp(STEEL_D), 3)
	var g := M.part(S, 2)
	L.cylz(g, T, 0.7, 0.0, 1.3, 1.5, 0.45, L.rp(STEEL_D), 8)                               # remote weapon station
	L.bx(g, T, 0.35, 1.15, -0.28, 0.28, 1.5, 1.9, L.rp(HULL_D), Vector3(0.15, 0.05, 0.05))
	L.rod(g, T, Vector3(1.15, 0.0, 1.72), Vector3(3.0, 0.0, 1.76), 0.06, L.rp(DARK), 4)
	var dr := M.part(S, 1)
	L.bx(dr, T, 1.9, 2.3, 0.75, 1.15, 0.9, 1.5, L.rp(STEEL_D))                             # probe drill
	L.rod(dr, T, Vector3(2.1, 0.95, 1.5), Vector3(2.1, 0.95, 2.5), 0.06, L.rp(STEEL))
	L.rod(dr, T, Vector3(2.1, 0.95, 0.9), Vector3(2.1, 0.95, 0.0), 0.09, L.rp(STEEL))
	for i in 2:   # flutes on the turning probe drill
		M.dpx(dr, T, Vector3(2.2, 0.95, 0.15 + 0.35 * (i + L.SPIN)), DARK, Vector3(1, 0, 0))


## MB-08 Ironclad: double-shield TBM. Two drums on a telescopic joint, troop cabin, flat vehicle deck, upright tail ramp.
static func mb08(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 1.2, 5.0, 1.12, 0.56, 0.6)
	L.tracks(S, T, -5.5, -0.9, 1.12, 0.56, 0.6)
	var pt := M.part(S, 1)
	var zc := 1.62
	L.cylf(pt, T, 2.9, 5.1, 1.42, zc, L.rp(HULL), 16)
	L.hazard(pt, T, 4.8, 5.1, zc, 1.42)
	L.cylf(pt, T, 5.1, 5.4, 1.44, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 5.4, zc, 1.44, 6, "disc")
	L.cylf(pt, T, 2.2, 2.9, 1.15, zc, L.rp(DARK), 14)                                      # telescopic joint
	L.ring(pt, T, 2.45, zc, 1.15, STEEL_D)
	L.ring(pt, T, 2.7, zc, 1.15, STEEL_D)
	L.cylf(pt, T, -0.2, 2.2, 1.42, zc, L.rp(HULL), 16)                                     # gripper shield
	_team(pt, T, 0.6, 1.4, zc, 1.42)
	for s in [-1.0, 1.0]:
		L.bx(pt, T, 0.3, 1.7, s * 1.47 - 0.1, s * 1.47 + 0.1, 0.95, 2.3, L.rp(STEEL_D))    # gripper shoes
	var dk := M.part(S, 1)
	L.bx(dk, T, -5.7, -0.2, -1.42, 1.42, 0.58, 0.92, L.rp(HULL_D))                         # vehicle deck
	L.bx(dk, T, -1.9, -0.2, -1.32, 1.32, 0.92, 2.35, L.rp(HULL), Vector3(0.0, 0.45, 0.15)) # troop cabin
	L.glass(dk, T, Vector3(-1.5, 1.3, 1.6), Vector3(-0.5, 1.3, 1.6), Vector3(-0.5, 1.24, 1.95), Vector3(-1.4, 1.24, 1.95), Vector3(0, 1, 0))
	for i in 3:   # tie-down chevrons on the deck
		var f := -5.0 + i * 1.0
		M.dline(dk, T, Vector3(f, -0.9, 0.93), Vector3(f + 0.4, 0.0, 0.93), OCHRE, Vector3(0, 0, 1))
		M.dline(dk, T, Vector3(f, 0.9, 0.93), Vector3(f + 0.4, 0.0, 0.93), OCHRE, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		L.rod(dk, T, Vector3(-5.6, s * 1.38, 1.4), Vector3(-2.0, s * 1.38, 1.4), 0.04, L.rp(STEEL), 3)
		for i in 4:
			L.rod(dk, T, Vector3(-5.6 + i * 1.2, s * 1.38, 0.92), Vector3(-5.6 + i * 1.2, s * 1.38, 1.4), 0.04, L.rp(STEEL), 3)
	L.beam(dk, T, Vector3(-5.7, 0.0, 0.9), Vector3(-6.1, 0.0, 2.6), 2.7, 0.12, L.rp(STEEL_D))   # tail ramp, raised


## MB-09 Titan: main-beam gripper machine. Big disc cutterhead on an open girder, side gripper shoes, two bolting rigs.
static func mb09(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 1.5, 3.7, 0.9, 0.5, 0.55)
	L.tracks(S, T, -4.5, -2.5, 0.9, 0.5, 0.55)
	var pt := M.part(S, 1)
	var zc := 2.0
	L.cylf(pt, T, 3.1, 4.3, 1.75, zc, L.rp(HULL), 16)
	L.hazard(pt, T, 4.0, 4.3, zc, 1.75)
	_team(pt, T, 3.3, 3.8, zc, 1.75)
	L.cylf(pt, T, 4.3, 4.8, 1.88, zc, L.rp(STEEL_D), 18)
	L.cutter_face(pt, T, 4.8, zc, 1.88, 8, "disc")
	var bm := M.part(S, 1)
	L.bx(bm, T, -4.7, 3.1, -0.45, 0.45, 1.5, 2.4, L.rp(OCHRE))                             # main beam
	for i in 9:   # lattice on the beam side
		var f := -4.5 + i * 0.82
		M.dline(bm, T, Vector3(f, 0.46, 1.55), Vector3(f + 0.82, 0.46, 2.35), Color8(108, 86, 44), Vector3(0, 1, 0))
	L.bx(bm, T, -5.0, 3.0, -0.26, 0.26, 2.4, 2.56, L.rp(DARK))                             # muck conveyor
	for f in [-4.2, 2.1]:
		for s in [-1.0, 1.0]:
			L.bx(bm, T, f - 0.2, f + 0.2, s * 0.7 - 0.2, s * 0.7 + 0.2, 0.5, 1.5, L.rp(STEEL_D))   # support legs
	for s in [-1.0, 1.0]:
		var gp := M.part(S, 1)
		L.rod(gp, T, Vector3(-0.2, s * 0.45, 1.95), Vector3(-0.2, s * 1.8, 1.95), 0.18, L.rp(STEEL), 6)   # gripper ram
		L.bx(gp, T, -1.1, 0.7, s * 1.95 - 0.16, s * 1.95 + 0.16, 1.15, 2.75, L.rp(STEEL_D))               # gripper shoe
		var rg := M.part(S, 2)
		var a := Vector3(2.5, s * 0.6, 2.4)
		var b := Vector3(2.9, s * 1.5, 4.3)
		L.beam(rg, T, a, b, 0.2, 0.2, L.rp(OCHRE))                                         # rock-bolting rig
		L.rod(rg, T, b, b + (b - a).normalized() * 0.9, 0.05, L.rp(STEEL), 3)
	var cb := M.part(S, 1)
	L.bx(cb, T, -4.5, -3.3, -0.62, 0.62, 2.56, 3.35, L.rp(HULL), Vector3(0.1, 0.1, 0.06))  # operator cabin
	L.glass(cb, T, Vector3(-4.3, 0.63, 2.8), Vector3(-3.5, 0.63, 2.8), Vector3(-3.5, 0.6, 3.15), Vector3(-4.3, 0.6, 3.15), Vector3(0, 1, 0))


## MB-10 Leviathan: mega-shield on crawlers. The giant of the fleet, after the 17.6 m Mixshield class of record
## machines: one cutterhead as tall as a house on a short thick shield, carried on four crawler units, with a tail
## skin and a two-deck backup gantry (control cabin, ventilation duct, slurry lines) coupled behind it.
static func mb10(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 0.6, 4.9, 3.2, 1.4, 1.2)
	L.tracks(S, T, -8.6, -2.6, 2.6, 1.2, 1.0)
	var zc := 4.6
	var R := 4.0
	var pt := M.part(S, 1)
	L.bx(pt, T, 0.4, 5.0, -3.6, 3.6, 1.0, 2.2, L.rp(HULL_D), Vector3(0.3, 0.3, 0.5))        # crawler cradle
	L.cylf(pt, T, 0.6, 5.2, R, zc, L.rp(HULL), 22)                                          # shield
	for f: float in [1.6, 2.8, 4.0]:
		L.ring(pt, T, f, zc, R, HULL_D, 28)
	L.hazard(pt, T, 4.55, 5.2, zc, R, 22)
	_team(pt, T, 2.0, 3.4, zc, R)
	L.cylf(pt, T, 5.2, 6.0, R + 0.1, zc, L.rp(STEEL_D), 24)                                 # cutterhead
	L.cutter_face(pt, T, 6.0, zc, R + 0.1, 8, "disc", PI / 8.0)
	for i in 8:                                                                             # muck openings between the spokes
		var a := TAU * (i + 0.5 + L.SPIN) / 8.0 + PI / 8.0
		M.dpoly(pt, T, [L.ring_pt(6.04, zc, 1.3, a - 0.14), L.ring_pt(6.04, zc, 3.5, a - 0.09), L.ring_pt(6.04, zc, 3.5, a + 0.09), L.ring_pt(6.04, zc, 1.3, a + 0.14)],
			Color8(24, 24, 22), Vector3(1, 0, 0))
	for i in 16:                                                                            # gauge cutters round the rim
		M.dpx(pt, T, L.ring_pt(6.05, zc, R - 0.1, TAU * i / 16.0), Color8(226, 222, 200), Vector3(1, 0, 0))
	L.cylf(pt, T, 6.0, 6.3, 0.75, zc, L.rp(STEEL), 10, {}, 0.4)                             # centre nose
	var tl := M.part(S, 1)
	L.cylf(tl, T, -1.6, 0.6, 3.5, zc - 0.3, L.rp(HULL_D), 20)                               # tail skin
	L.ring(tl, T, -0.5, zc - 0.3, 3.5, DARK, 24)
	L.ring(tl, T, -0.42, zc - 0.3, 3.5, DARK, 24)
	L.cylf(tl, T, -2.2, -1.6, 2.6, zc - 0.5, L.rp(DARK), 16)                                # coupling
	var gt := M.part(S, 1)
	var fr: Array = L.rp(OCHRE)
	L.bx(gt, T, -9.2, -2.0, -2.4, 2.4, 1.0, 1.5, L.rp(HULL_D))                              # lower deck
	for f: float in [-8.8, -5.6, -2.4]:
		for s: float in [-1.0, 1.0]:
			L.beam(gt, T, Vector3(f, s * 2.2, 1.5), Vector3(f, s * 2.2, 5.0), 0.28, 0.28, fr)   # gantry legs
	L.bx(gt, T, -9.2, -2.0, -2.5, 2.5, 5.0, 5.3, L.rp(HULL_D))                              # upper deck
	for s: float in [-1.0, 1.0]:
		L.rod(gt, T, Vector3(-9.1, s * 2.45, 6.2), Vector3(-2.1, s * 2.45, 6.2), 0.04, L.rp(STEEL), 3)   # handrail
		for i in 5:
			L.rod(gt, T, Vector3(-9.1 + i * 1.75, s * 2.45, 5.3), Vector3(-9.1 + i * 1.75, s * 2.45, 6.2), 0.04, L.rp(STEEL), 3)
	L.bx(gt, T, -8.2, -6.2, -1.8, 0.2, 1.5, 3.4, L.rp(DARK))                                # transformer
	L.cylf(gt, T, -5.6, -2.6, 0.75, 2.4, L.rp(PIPE_B), 10, {}, -1.0, 1.2)                   # slurry pump tank
	L.cylf(gt, T, -5.6, -2.6, 0.75, 2.4, L.rp(RUST), 10, {}, -1.0, -1.0)
	L.rod(gt, T, Vector3(-9.6, 2.1, 1.9), Vector3(-0.2, 3.3, 2.6), 0.2, L.rp(PIPE_B), 6)    # slurry feed line
	L.rod(gt, T, Vector3(-9.6, 2.1, 2.5), Vector3(-0.2, 3.3, 3.3), 0.2, L.rp(RUST), 6)      # slurry return line
	var up := M.part(S, 2)
	L.bx(up, T, -5.0, -2.4, 0.1, 2.3, 5.3, 6.9, L.rp(HULL), Vector3(0.4, 0.1, 0.12))        # control cabin
	L.glass(up, T, Vector3(-4.7, 2.32, 5.9), Vector3(-2.9, 2.32, 5.9), Vector3(-3.0, 2.26, 6.6), Vector3(-4.7, 2.26, 6.6), Vector3(0, 1, 0))
	M.dpoly(up, T, [Vector3(-2.38, 0.3, 5.9), Vector3(-2.38, 2.1, 5.9), Vector3(-2.7, 2.0, 6.65), Vector3(-2.7, 0.4, 6.65)], Color8(70, 120, 140), Vector3(1, 0, 0.4))
	L.cylf(up, T, -9.6, -2.2, 0.7, 6.1, L.rp(Color8(206, 176, 70)), 10, {}, -1.0, -1.3)     # ventilation duct
	for i in 6:
		L.ring(up, T, -9.0 + i * 1.3, 6.1, 0.7, Color8(150, 126, 50), 12, -1.3)
	L.bx(up, T, -9.0, -6.4, 0.3, 2.2, 5.3, 6.2, L.rp(DARK))                                 # power pack
	L.rod(up, T, Vector3(-8.4, 1.3, 6.2), Vector3(-8.4, 1.3, 7.6), 0.14, L.rp(DARK), 5)
	M.dpx(up, T, Vector3(-2.4, 1.2, 7.0), HOT_L, Vector3(1, 0, 0))


## Team panel on a flat top at height z, centred rc off the centre line.
static func _teamflat_at(pt: Dictionary, T: Dictionary, f0: float, f1: float, rc: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, rc - hw, z + 0.02), Vector3(f1, rc - hw, z + 0.02), Vector3(f1, rc + hw, z + 0.02), Vector3(f0, rc + hw, z + 0.02)], TEAMG,
		Vector3(0, 0, 1), true)


static func _hexsec(s: float) -> PackedVector2Array:
	var half := [Vector2(0.55, 0.12), Vector2(1.5, 0.78), Vector2(0.98, 1.78), Vector2(0.34, 1.98)]
	var out := PackedVector2Array()
	for i in range(half.size() - 1, -1, -1):
		out.append(Vector2(-(half[i] as Vector2).x * s, 0.4 + ((half[i] as Vector2).y - 0.4) * s))
	for q in half:
		out.append(Vector2((q as Vector2).x * s, 0.4 + ((q as Vector2).y - 0.4) * s))
	return out


## MB-11 Phantom: porpoising borer after the Boring Company's Prufrock, which launches from the surface, mines and
## re-emerges with no pit. A slim silent machine whose whole front half pitches up on a knuckle to climb out of the
## ground where it is told to: a probe spike breaks surface first, and the portal collar round its neck stays behind
## as the frame of the exit.
static func mb11(S: Array, T: Dictionary) -> void:
	# Still, the head holds the pitched-up design pose. Moving, a wave runs from the head into the tail (L.WAVE):
	# side to side on the level, up and down (porpoising) when it climbs or dives.
	var still := L.WAVE < 0.0
	var fy := 0.0
	var fp := deg_to_rad(32.0)
	if not still and L.WAVE_V:
		T = M.sub(T, Vector3(0.0, 0.0, 0.45 + 0.4 * L.wave(0.5)), 0.0, 0.16 * L.wave(1.0))
		fp = deg_to_rad(12.0) + 0.42 * L.wave(0.0)
	elif not still:
		T = M.sub(T, Vector3(0.0, 0.75 * L.wave(0.5), 0.0), 0.3 * L.wave(1.0))
		fy = 0.5 * L.wave(0.0)
		fp = deg_to_rad(8.0)
	L.tracks(S, T, -4.3, -0.5, 0.82, 0.5, 0.45)
	var pt := M.part(S, 1)
	var zc := 1.32
	var sk: Array = L.rp(MATTE_V)
	L.cylf(pt, T, -4.7, -0.7, 1.0, zc, sk, 14)                                              # rear body, level
	L.cylf(pt, T, -5.5, -4.7, 0.45, zc, sk, 12, {}, 1.0)
	for i in 5:   # sound-damping tiles
		L.ring(pt, T, -4.5 + i * 0.86, zc, 1.0, sk[0])
	for k in 5:
		var t := PI * (0.05 + 0.2 * k)
		M.dline(pt, T, L.ring_pt(-4.7, zc, 1.02, t), L.ring_pt(-0.7, zc, 1.02, t), sk[0], Vector3(0, cos(t), sin(t)))
	L.band(pt, T, -3.9, -3.2, zc, 1.0, PI * 0.25, PI * 0.75, TEAMG, true)
	L.bx(pt, T, -3.0, -1.2, -0.4, 0.4, zc + 0.9, zc + 1.22, L.rp(DARK), Vector3(0.3, 0.3, 0.08))   # battery blister
	M.dpx(pt, T, Vector3(-1.5, 0.0, zc + 1.26), LENS, Vector3(0, 0, 1))
	L.rod(pt, T, Vector3(-5.5, 0.0, zc), Vector3(-6.6, 0.3, 0.3), 0.12, L.rp(DARK), 5)      # power umbilical
	L.cylf(pt, T, -0.9, -0.15, 0.86, zc, L.rp(DARK), 12)                                    # pitch knuckle
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.6, 2.0, s * 0.82 - 0.22, s * 0.82 + 0.22, 0.0, 0.2, L.rp(STEEL_D), Vector3(0.0, 0.3, 0.0))   # front skid
		if still:
			L.rod(pt, T, Vector3(1.2, s * 0.82, 0.2), Vector3(1.77, s * 0.62, 1.6), 0.13, L.rp(STEEL), 6)         # pitch ram
		L.cylz(pt, T, 1.2, s * 0.82, 0.2, 0.42, 0.2, L.rp(OCHRE), 6)
	var T2 := M.sub(T, Vector3(-0.4, 0.0, zc), fy, fp)
	var fr := M.part(S, 2)
	L.cylf(fr, T2, 0.1, 3.5, 1.0, 0.0, sk, 14)                                              # front body, pitched up
	for i in 3:
		L.ring(fr, T2, 0.5 + i * 0.86, 0.0, 1.0, sk[0])
	for k in 5:
		var t := PI * (0.05 + 0.2 * k)
		M.dline(fr, T2, L.ring_pt(0.1, 0.0, 1.02, t), L.ring_pt(3.2, 0.0, 1.02, t), sk[0], Vector3(0, cos(t), sin(t)))
	L.cylf(fr, T2, 1.0, 1.45, 1.3, 0.0, L.rp(STEEL_D), 14)                                  # portal collar left in the exit
	for j in 10:
		M.dpx(fr, T2, L.ring_pt(1.47, 0.0, 1.16, TAU * j / 10.0), Color8(210, 206, 190), Vector3(1, 0, 0))
	L.hazard(fr, T2, 3.2, 3.5, 0.0, 1.0)
	L.cylf(fr, T2, 3.5, 3.8, 1.03, 0.0, L.rp(STEEL_D), 14)
	L.cutter_face(fr, T2, 3.8, 0.0, 1.03, 5, "spoke", 0.3)
	L.rod(fr, T2, Vector3(3.8, 0.0, 0.0), Vector3(5.6, 0.0, 0.0), 0.09, L.rp(Color8(190, 190, 180)), 4)     # surface probe spike
	M.dpx(fr, T2, Vector3(5.65, 0.0, 0.0), LENS)
	M.dpx(fr, T2, Vector3(5.5, 0.0, 0.1), LENS)


## MB-12 Atlas: shield that leaves finished tunnel behind it. The machine sits in the mouth of a short pale lining
## tube wider than its own shield, pushes off it with a ring of rams, and feeds segments along a crown rail.
static func mb12(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 2.6, 5.2, 1.1, 0.55, 0.5)
	var pt := M.part(S, 1)
	var zc := 2.05
	var lin: Array = L.rp(CONC)
	L.cylf(pt, T, -5.2, 1.2, 2.0, zc, lin, 18)                                             # lining already built
	for i in 6:
		var f := -5.2 + i * 1.07
		L.ring(pt, T, f + 1.07, zc, 2.0, Color8(128, 124, 112))
		for k in 5:
			var t := PI * (0.02 + 0.2 * k + (0.1 if i % 2 == 0 else 0.0))
			M.dline(pt, T, L.ring_pt(f, zc, 2.02, t), L.ring_pt(f + 1.07, zc, 2.02, t), Color8(128, 124, 112), Vector3(0, cos(t), sin(t)))
	L.cylf(pt, T, 1.2, 2.3, 1.15, zc, L.rp(DARK), 12)                                      # thrust gap
	for j in 10:
		var t := TAU * j / 10.0
		L.rod(pt, T, L.ring_pt(1.2, zc, 1.62, t), L.ring_pt(2.3, zc, 1.5, t), 0.11, L.rp(STEEL), 5)   # thrust rams
	L.cylf(pt, T, 2.3, 5.0, 1.7, zc, L.rp(HULL), 16)                                       # shield
	L.hazard(pt, T, 4.7, 5.0, zc, 1.7)
	_team(pt, T, 3.0, 3.9, zc, 1.7)
	L.cylf(pt, T, 5.0, 5.3, 1.72, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 5.3, zc, 1.72, 6, "spoke", PI / 2.0)
	var top := M.part(S, 2)
	L.beam(top, T, Vector3(-6.6, 0.0, zc + 2.75), Vector3(2.0, 0.0, zc + 2.75), 0.3, 0.36, L.rp(OCHRE))   # segment feed rail
	for f: float in [-4.4, -1.6, 0.8]:
		L.bx(top, T, f - 0.15, f + 0.15, -0.5, 0.5, zc + 1.95, zc + 2.6, L.rp(OCHRE))
	for f: float in [-5.9, -2.9]:   # lining segments riding the rail
		var arc: Array = []
		for k in 5:
			arc.append(Vector3(f, -0.9 + k * 0.45, zc + 2.1 + sin(PI * k / 4.0) * 0.32))
		M.prism(top, T, arc, Vector3(1.1, 0.0, 0.0), lin)
		M.dline(top, T, Vector3(f + 0.55, 0.0, zc + 2.45), Vector3(f + 0.55, 0.0, zc + 2.6), Color8(28, 28, 28))
	L.bx(top, T, 2.4, 3.3, -0.55, 0.55, zc + 1.6, zc + 2.5, L.rp(HULL_D), Vector3(0.15, 0.15, 0.2))   # grout hopper
	L.rod(top, T, Vector3(2.4, 0.3, zc + 1.9), Vector3(1.3, 1.0, zc + 1.75), 0.09, L.rp(RUST), 5)
	M.dpx(top, T, Vector3(1.25, 1.05, zc + 1.7), HOT_L)


## Flat-oval (stadium) hull section: two half circles of radius r whose centres are hs either side of the centre line.
static func _stadium(hs: float, r: float, zc: float, n := 6) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		o.append(Vector2(hs + cos(a) * r, zc + sin(a) * r))
	for i in n + 1:
		var a := PI * 0.5 + PI * i / n
		o.append(Vector2(-hs + cos(a) * r, zc + sin(a) * r))
	return o
