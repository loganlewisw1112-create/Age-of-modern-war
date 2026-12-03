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
		L.cylf(au, T, 1.3 + i * 0.38, 1.38 + i * 0.38, 0.6, 0.86, L.rp(STEEL), 10, {"cap_t": 2})
	L.cylf(au, T, 3.5, 3.95, 0.42, 0.86, L.rp(STEEL), 8, {}, 0.06)                         # pilot bit
	M.dpx(au, T, Vector3(3.96, 0.0, 0.86), Color8(230, 226, 200))


static func _teamflat(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], TEAMG, Vector3(0, 0, 1), true)


## MB-04 Delver: roadheader. Boom with a pick-studded cutting head, loading apron on the ground, conveyor tail.
static func mb04(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.6, 1.5, 0.98, 0.52, 0.7)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.7, 1.3, -1.18, 1.18, 0.5, 1.5, L.rp(HULL), Vector3(0.25, 0.15, 0.1))
	L.bx(pt, T, -1.7, -0.4, 0.2, 1.12, 1.5, 2.2, L.rp(HULL), Vector3(0.25, 0.1, 0.08))     # operator cab
	L.glass(pt, T, Vector3(-1.55, 1.07, 1.72), Vector3(-0.7, 1.07, 1.72), Vector3(-0.8, 1.05, 2.05), Vector3(-1.5, 1.05, 2.05), Vector3(0, 1, 0))
	_teamflat(pt, T, -2.5, -1.9, 0.9, 1.52)
	L.cylz(pt, T, 0.75, 0.0, 1.5, 1.95, 0.62, L.rp(STEEL_D))                               # boom turntable
	var ap := M.part(S, 1)
	L.bx(ap, T, 1.3, 2.8, -1.45, 1.45, 0.0, 0.5, L.rp(STEEL), Vector3(1.2, 0.0, 0.0))      # loading apron
	for s in [-1.0, 1.0]:                                                                  # gathering stars
		M.dpx(ap, T, Vector3(1.75, s * 0.7, 0.5), DARK, Vector3(0, 0, 1))
		M.dline(ap, T, Vector3(1.6, s * 0.5, 0.5), Vector3(1.9, s * 0.9, 0.48), DARK, Vector3(0, 0, 1))
	var bm := M.part(S, 2)
	var a := Vector3(0.8, 0.0, 1.95)
	var b := Vector3(3.5, 0.0, 2.75)
	L.beam(bm, T, a, b, 0.46, 0.46, L.rp(OCHRE))
	L.rod(bm, T, Vector3(1.1, 0.0, 1.6), a.lerp(b, 0.55) - Vector3(0, 0, 0.2), 0.09, L.rp(STEEL))   # lift ram
	var d := (b - a).normalized()
	M.cyl(bm, T, b + d * 0.5, d, 0.62, 0.5, 10, L.rp(STEEL_D), {}, 0.0, 0.3)               # cutting head
	for i in 14:   # picks
		var t := TAU * i / 7.0
		var q := b + d * (0.15 + 0.06 * i) + Vector3(0, cos(t), sin(t)) * (0.62 - 0.02 * i)
		M.dpx(bm, T, q, Color8(232, 224, 190))
	var cv := M.part(S, 1)
	var c0 := Vector3(-1.4, -0.3, 1.55)
	var c1 := Vector3(-4.6, -0.3, 2.7)
	L.beam(cv, T, c0, c1, 0.78, 0.2, L.rp(OCHRE))                                          # conveyor tail
	L.beam(cv, T, c0 + Vector3(0, 0, 0.12), c1 + Vector3(0, 0, 0.12), 0.56, 0.08, L.rp(DARK))   # belt
	for i in 6:
		var q := c0.lerp(c1, 0.1 + i * 0.16) + Vector3(0, 0, 0.17)
		M.dline(cv, T, q + Vector3(0, -0.2, 0), q + Vector3(0, 0.2, 0), Color8(96, 90, 80), Vector3(0, 0, 1))   # muck on the belt
	L.rod(cv, T, Vector3(-2.7, -0.3, 1.2), Vector3(-3.4, -0.3, 2.1), 0.07, L.rp(STEEL_D))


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


## MB-10 Leviathan: large-diameter slurry shield with two trailing gantry cars and slurry lines along the top.
static func mb10(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 3.4, 8.6, 1.5, 0.8, 0.5)
	var pt := M.part(S, 1)
	var zc := 2.85
	var r := 2.6
	L.cylf(pt, T, 3.0, 9.0, r, zc, L.rp(HULL), 20)
	L.cylf(pt, T, 5.0, 5.25, r + 0.08, zc, L.rp(HULL_D), 20)
	L.cylf(pt, T, 7.0, 7.25, r + 0.08, zc, L.rp(HULL_D), 20)
	L.hazard(pt, T, 8.6, 9.0, zc, r, 20)
	_team(pt, T, 5.6, 6.7, zc, r)
	L.cylf(pt, T, 9.0, 9.5, r, zc, L.rp(STEEL_D), 20, {}, 2.35)
	L.cutter_face(pt, T, 9.5, zc, 2.35, 6, "spoke", PI / 6.0)
	L.cylf(pt, T, 1.8, 3.0, 2.45, zc, L.rp(HULL_D), 18)                                    # tail skin
	var n := 0
	for base in [-3.4, -8.8]:
		for i in 3:
			for s in [-1.0, 1.0]:
				L.wheel(S, T, base + 0.7 + i * 1.6, s * 1.35, 0.45)
		var car := M.part(S, 1)
		L.bx(car, T, base, base + 4.6, -1.5, 1.5, 0.8, 1.1, L.rp(HULL_D))                  # lower deck
		for f in [base + 0.1, base + 2.3, base + 4.5]:
			for s in [-1.0, 1.0]:
				L.bx(car, T, f - 0.1, f + 0.1, s * 1.4 - 0.1, s * 1.4 + 0.1, 1.1, 3.6, L.rp(OCHRE), Vector3.ZERO, {"edge": false})
		L.bx(car, T, base, base + 4.6, -1.5, 1.5, 3.6, 3.82, L.rp(OCHRE))                  # upper deck
		if n == 0:
			for s in [-1.0, 1.0]:
				L.cylf(car, T, base + 0.5, base + 4.1, 0.72, 1.85, L.rp(CONC), 12, {}, -1.0, s * 0.74)   # slurry tanks
		else:
			L.bx(car, T, base + 0.3, base + 2.0, -1.1, 1.1, 1.1, 2.6, L.rp(HULL), Vector3(0.0, 0.0, 0.08))   # power unit
			L.bx(car, T, base + 2.6, base + 4.3, -1.2, 1.2, 1.1, 2.9, L.rp(HULL), Vector3(0.2, 0.1, 0.08))   # control cabin
			L.glass(car, T, Vector3(base + 2.8, 1.21, 2.0), Vector3(base + 4.0, 1.21, 2.0), Vector3(base + 4.0, 1.15, 2.6),
				Vector3(base + 2.8, 1.15, 2.6), Vector3(0, 1, 0))
		n += 1
	var pp := M.part(S, 2)
	L.rod(pp, T, Vector3(-8.6, 0.6, 4.05), Vector3(2.4, 0.6, 4.05), 0.16, L.rp(PIPE_B), 6)    # slurry feed
	L.rod(pp, T, Vector3(-8.6, -0.6, 4.05), Vector3(2.4, -0.6, 4.05), 0.16, L.rp(RUST), 6)    # slurry return
	L.rod(pp, T, Vector3(2.4, 0.6, 4.05), Vector3(3.2, 0.6, 5.0), 0.16, L.rp(PIPE_B), 6)
	L.rod(pp, T, Vector3(2.4, -0.6, 4.05), Vector3(3.2, -0.6, 5.0), 0.16, L.rp(RUST), 6)
	L.rod(pp, T, Vector3(-4.2, 0.0, 1.0), Vector3(-3.4, 0.0, 1.0), 0.1, L.rp(STEEL_D))        # drawbars
	L.rod(pp, T, Vector3(1.2, 0.0, 1.0), Vector3(1.9, 0.0, 1.0), 0.1, L.rp(STEEL_D))


static func _hexsec(s: float) -> PackedVector2Array:
	var half := [Vector2(0.55, 0.12), Vector2(1.5, 0.78), Vector2(0.98, 1.78), Vector2(0.34, 1.98)]
	var out := PackedVector2Array()
	for i in range(half.size() - 1, -1, -1):
		out.append(Vector2(-(half[i] as Vector2).x * s, 0.4 + ((half[i] as Vector2).y - 0.4) * s))
	for q in half:
		out.append(Vector2((q as Vector2).x * s, 0.4 + ((q as Vector2).y - 0.4) * s))
	return out


## MB-11 Phantom: convertible variable-density machine in a faceted low-signature shell. No round surface anywhere.
static func mb11(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.4, 2.9, 0.55, 0.4, 0.32)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(MATTE_V)
	M.loft(pt, T, [[-4.2, _hexsec(0.3)], [-2.2, _hexsec(0.72)], [1.6, _hexsec(0.86)], [2.5, _hexsec(1.22)], [3.5, _hexsec(1.22)], [3.75, _hexsec(1.0)]], sk)
	var mouth: Array = []
	for q in _hexsec(0.86):
		mouth.append(Vector3(3.77, q.x, q.y))
	M.dpoly(pt, T, mouth, Color8(24, 24, 28), Vector3(1, 0, 0))                           # recessed cutter well
	L.cutter_face(pt, T, 3.76, 1.02, 0.78, 6, "iris")
	M.dline(pt, T, Vector3(-2.1, 1.08, 0.68), Vector3(1.5, 1.29, 0.73), Color8(96, 96, 116), Vector3(0, 1, 0.2))   # chine
	M.dline(pt, T, Vector3(2.7, 1.2, 2.08), Vector3(3.4, 1.2, 2.08), LENS, Vector3(0, 0.6, 0.6))                 # sensor slit
	M.dpoly(pt, T, [Vector3(-1.6, -0.22, 1.56), Vector3(-0.8, -0.22, 1.6), Vector3(-0.8, 0.22, 1.6), Vector3(-1.6, 0.22, 1.56)], TEAMG,
		Vector3(0, 0, 1), true)
	for f in [-1.6, -0.2, 1.2]:
		M.dline(pt, T, Vector3(f, 1.2, 0.72), Vector3(f + 0.2, 0.8, 1.5), sk[0], Vector3(0, 1, 0.5))           # facet seams
	M.dline(pt, T, Vector3(2.6, 1.84, 0.87), Vector3(3.4, 1.84, 0.87), Color8(214, 168, 58), Vector3(0, 1, 0.2))   # low-vis hazard tick


## MB-12 Atlas: TBM with a segment erector hoop and lining printer. Drum, tall hoop, two material silos, segment stack.
static func mb12(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, 2.3, 5.0, 1.2, 0.6, 0.6)
	for f in [-0.6, -2.4, -4.2, -5.4]:
		for s in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.1, 0.5)
	var pt := M.part(S, 1)
	var zc := 1.85
	L.cylf(pt, T, 2.7, 5.2, 1.6, zc, L.rp(HULL), 16)
	L.hazard(pt, T, 4.9, 5.2, zc, 1.6)
	_team(pt, T, 3.3, 4.2, zc, 1.6)
	L.cylf(pt, T, 5.2, 5.5, 1.62, zc, L.rp(STEEL_D), 16)
	L.cutter_face(pt, T, 5.5, zc, 1.62, 5, "spoke", PI / 2.0)
	L.cylf(pt, T, 2.0, 2.7, 1.5, zc, L.rp(HULL_D), 16)                                     # tail shield
	var hp := M.part(S, 1)
	L.cylf(hp, T, 1.25, 1.55, 2.08, zc, L.rp(OCHRE), 18)                                   # segment erector hoop
	var inner: Array = []
	for i in 18:
		inner.append(L.ring_pt(1.57, zc, 1.72, TAU * i / 18.0))
	M.dpoly(hp, T, inner, Color8(30, 30, 28), Vector3(1, 0, 0))
	var seg: Array = []
	for i in 5:
		seg.append(L.ring_pt(1.59, zc, 1.7, PI * 0.1 + PI * 0.3 * i / 4.0))
	for i in 5:
		seg.append(L.ring_pt(1.59, zc, 1.38, PI * 0.4 - PI * 0.3 * i / 4.0))
	M.dpoly(hp, T, seg, CONC, Vector3(1, 0, 0))                                            # lining segment in the erector
	var gt := M.part(S, 1)
	L.bx(gt, T, -5.9, 1.25, -1.2, 1.2, 1.0, 1.3, L.rp(HULL_D))                             # gantry deck
	L.bx(gt, T, -5.9, 1.25, -0.5, 0.5, 1.3, 2.0, L.rp(OCHRE))                              # gantry beam
	for f in [-1.2, -3.1]:
		L.cylz(gt, T, f, 0.0, 2.0, 4.1, 0.86, L.rp(CONC), 12)                              # lining material silos
		L.cylz(gt, T, f, 0.0, 4.1, 4.5, 0.86, L.rp(CONC), 12, {}, 0.3)
		for z in [2.6, 3.4]:
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				M.dline(gt, T, Vector3(f + cos(a) * 0.88, sin(a) * 0.88, z), Vector3(f + cos(b) * 0.88, sin(b) * 0.88, z),
					Color8(120, 118, 108), Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0))
	for i in 3:
		L.bx(gt, T, -5.8, -4.4, -0.9, 0.9, 2.0 + i * 0.3, 2.24 + i * 0.3, L.rp(CONC))      # precast segment stack
	var ar := M.part(S, 2)
	L.rod(ar, T, Vector3(0.5, 0.4, 2.0), Vector3(0.7, 1.5, 3.0), 0.09, L.rp(STEEL))        # printer arm
	L.rod(ar, T, Vector3(0.7, 1.5, 3.0), Vector3(1.0, 2.1, 1.9), 0.08, L.rp(STEEL))
	M.dpx(ar, T, Vector3(1.0, 2.1, 1.85), HOT_L)
