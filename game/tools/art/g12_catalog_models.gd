extends RefCounted
## G12 ART-02: design models for the 28 faction variants of the owner's approved design catalog (18 Machine AI,
## 10 Modern Human). The catalog gives each entry a role and a type; every shape here is our own, worked up from
## real hardware, and none copies a catalog picture. Metre-scale models on the project kit (tools/art/g12_lib.gd);
## +f is the nose. Design proposals for the owner's review: nothing here is wired into the game.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const MH := Color8(64, 68, 80)        # Machine hull: blue-black gunmetal
const MD := Color8(38, 40, 48)
const MP := Color8(104, 108, 120)     # Machine light plate
const EYE := Color8(255, 96, 60)      # Machine sensor glow
const HH := Color8(100, 108, 98)      # Human hull: grey-green
const HD := Color8(72, 78, 76)
const HP := Color8(156, 158, 144)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const OCHRE := Color8(168, 138, 70)
const WOOD := Color8(132, 104, 70)
const PALE := Color8(176, 176, 160)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const CYAN := Color8(120, 220, 255)
const GLASS := Color8(70, 120, 140)
const TEAMG := Color8(152, 152, 152)
const ALT := 3.2

## [key, label, catalog id and role]. "2X" = drawn at twice real size so a small unit can be judged.
const MACHINE_AIR := [
	["new_m01_wasp", "M-01 STINGER (3X + TRUE SIZE)", "01B TACTICAL QUADROTOR, 1.6 M"], ["new_m02_hornet", "M-02 HORNET", "01C TWIN-ENGINE ATTACK DRONE"],
	["new_m03_reaper", "M-03 HARRIER", "02A AUTONOMOUS GUNSHIP"], ["new_m04_dreadwing", "M-04 DREADWING", "02D HUNTER-KILLER"],
	["new_m05_wraith", "M-05 PHANTOM (10X + TRUE SIZE)", "03D COVERT INFILTRATION DRONE, 1 M"], ["new_m06_raptor", "M-06 RAPTOR", "04D DELTA-WING INTERCEPTOR"],
	["new_m07_watcher", "M-07 WATCHER (13X + TRUE SIZE)", "05A COMPACT OPTICAL SCOUT, 0.4 M"],
	["new_m17_eclipse", "M-17 ECLIPSE (4X + TRUE SIZE)", "19B ADVANCED SPHERICAL DRONE, 1.2 M"]]
const MACHINE_GROUND := [
	["new_m09_mauler", "M-09 MAULER (2.6X + TRUE SIZE)", "08D HEAVY PREDATORY MACHINE, BEAR SIZE"], ["new_m10_jackal", "M-10 JACKAL (2.6X + TRUE SIZE)", "09B WHEELED COMBAT DRONE, 2.6 M"],
	["new_m11_leviathan", "M-11 JUGGERNAUT", "09C HEAVY AUTONOMOUS TANK"], ["new_m12_crawler", "M-12 ROVER", "09D ALL-TERRAIN COMBAT ROVER"],
	["new_m13_arachnid", "M-13 ARACHNID", "10A ARMORED SPIDER TANK"], ["new_m14_enforcer", "M-14 ENFORCER (3.2X + TRUE SIZE)", "11C HUMANOID COMBAT UNIT, 2.1 M"],
	["new_m15_colossus", "M-15 GOLIATH", "11D HEAVY BIPEDAL WALKER"], ["new_m16_harvester", "M-16 SALVOR", "13B SALVAGE COLLECTOR"]]
const HUMAN := [
	["new_ah01_sentinel", "AH-01 OUTRIDER (2X + TRUE SIZE)", "01B TACTICAL QUADROTOR, 2.4 M"], ["new_ah02_overlord", "AH-02 OVERLORD", "02B HEAVY VTOL GUNSHIP"],
	["new_ah03_falcon", "AH-03 FALCON", "04A SUPERSONIC INTERCEPTOR"], ["new_ah04_tempest", "AH-04 STORMWING", "04D DELTA-WING INTERCEPTOR"],
	["new_ah05_panthera", "AH-05 PANTHERA (2.5X + TRUE SIZE)", "08C MECHANICAL PANTHER, 2.4 M"], ["new_ah06_bastion", "AH-06 RAMPART (2.5X + TRUE SIZE)", "09B WHEELED COMBAT DRONE, 1.9 M"],
	["new_ah07_aegis", "AH-07 VANGUARD (3.2X)", "HUMANOID ASSAULT ROBOT, 1.93 M, ROUND 8"], ["new_ah08_mule", "AH-08 PACKHORSE (2X)", "13B GROUND LOGISTICS ROVER"],
	["new_ah09_lifeline", "AH-09 LIFELINE", "14A FLYING MEDICAL ASSISTANT"], ["new_ah10_guardian", "AH-10 PALADIN (6X + IN USE AT TRUE SIZE)", "15B SHIELD PROJECTOR, 0.3 M, FRONT WALL COVERS A SOLDIER"]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	var Ta := M.sub(T, Vector3(0, 0, ALT))
	match id:
		"new_m01_wasp": _dual(wasp, S, T, 0.9, 3.0, 6.5, 1.3, 2.4)
		"new_m02_hornet": hornet(S, Ta)
		"new_m03_reaper": reaper(S, Ta)
		"new_m04_dreadwing": dreadwing(S, M.sub(T, Vector3(0, 0, ALT + 1.0)))
		"new_m05_wraith": _dual(wraith, S, T, 0.2, 10.0, 6.5, 1.4, 6.0)
		"new_m06_raptor": raptor(S, Ta)
		"new_m07_watcher": _dual(watcher, S, T, 0.3, 13.0, 5.5, 1.6, 3.0)
		"new_m17_eclipse": _dual(eclipse, S, T, 0.5, 4.0, 6.0, 1.3, 2.6)
		"new_m09_mauler": _dual(mauler, S, T, 0.38, 2.6, 8.0)
		"new_m10_jackal": _dual(jackal, S, T, 0.75, 2.6, 9.0)
		"new_m11_leviathan": leviathan(S, T)
		"new_m12_crawler": crawler(S, T)
		"new_m13_arachnid": arachnid(S, T)
		"new_m14_enforcer": _dual(enforcer, S, T, 1.0, 3.2, 6.0)
		"new_m15_colossus": colossus(S, T)
		"new_m16_harvester": harvester(S, T)
		"new_ah01_sentinel": _dual(sentinel, S, T, 4.0, 2.0, 8.0, 1.8, 2.4)
		"new_ah02_overlord": overlord(S, M.sub(T, Vector3(0, 0, ALT + 0.8)))
		"new_ah03_falcon": falcon(S, Ta)
		"new_ah04_tempest": _place(tempest, S, Ta, 0.7, Vector3.ZERO)
		"new_ah05_panthera": _dual(panthera, S, T, 1.0, 2.5, 7.0)
		"new_ah06_bastion": _dual(bastion, S, T, 1.0, 2.5, 6.0)
		"new_ah07_aegis":
			_place(aegis, S, T, 3.2, Vector3.ZERO)
			_place(aegis_small, S, T, 1.0, Vector3(6.5, -6.5, 0))
		"new_ah08_mule": _x2(mule_rover, S, T, 2.0)
		"new_ah09_lifeline": lifeline(S, Ta)
		"new_ah10_guardian":
			_place(guardian, S, T, 6.0, Vector3(-2.5, 2.5, 0))
			_place(guardian_field, S, T, 1.0, Vector3(3.5, -3.5, 0))


## Builds a small unit and enlarges it k times about the ground point under it, so it can be read on the sheet.
static func _x2(fn: Callable, S: Array, T: Dictionary, k := 2.0) -> void:
	var S2: Array = []
	fn.call(S2, T)
	for p in S2:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw
		S.append(p)


static func _eye(pt: Dictionary, T: Dictionary, p: Vector3, nl := Vector3(1, 0, 0), n := 2) -> void:
	for i in n:
		M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * 0.12, 0), EYE, nl)


## Flat plate from a plan outline (points at the top surface), th thick.
static func _plate(pt: Dictionary, T: Dictionary, pts: Array, th: float, rp: Array, opt := {}) -> void:
	M.prism(pt, T, pts, Vector3(0, 0, -th), rp, opt)


## Propeller disc facing forward at c.
static func _prop(pt: Dictionary, T: Dictionary, c: Vector3, r: float) -> void:
	var pts: Array = []
	for i in 14:
		pts.append(c + Vector3(0, cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * r)
	M.dpoly(pt, T, pts, V.DISC)
	M.dline(pt, T, c + Vector3(0, r * 0.7, r * 0.7), c - Vector3(0, r * 0.7, r * 0.7), V.BLADE)
	M.dline(pt, T, c + Vector3(0, -r * 0.7, r * 0.7), c - Vector3(0, -r * 0.7, r * 0.7), V.BLADE)


# ------------------------------------------------------------------ Machine AI, air
## M-01 Wasp: armed quadrotor after the gun-carrying quadcopters now in service (Songar class). Four shrouded rotors
## tilted outward on a faceted armoured body, so it can bump walls and keep flying; a stabilised rotary gun on a belly
## gimbal with its ammunition drum behind it; a sensor strip across the nose and a lit spine.
static func wasp(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	M.loft(pt, T, [[-0.5, V._ell(0.12, 0.05, 0.08, 6)], [-0.15, V._ell(0.24, 0.04, 0.15, 6)], [0.3, V._ell(0.22, 0.02, 0.14, 6)], [0.62, V._ell(0.06, -0.03, 0.04, 6)]], L.rp(MH))
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var c := Vector3(sf * 0.5, sr * 0.6, 0.08)
			L.beam(pt, T, Vector3(sf * 0.16, sr * 0.16, 0.05), Vector3(sf * 0.38, sr * 0.42, 0.08), 0.07, 0.05, L.rp(MP))
			L.cylz(pt, T, c.x, c.y, -0.04, 0.16, 0.3, L.rp(MD), 10, {}, 0.33)
			V._circle(pt, T, c + Vector3(0, 0, 0.165), 0.27, Color8(16, 16, 20), 10)
			V._rotor(pt, T, c + Vector3(0, 0, 0.17), 0.25)
	L.cylz(pt, T, 0.1, 0.0, -0.3, -0.1, 0.11, L.rp(MD), 6)
	L.cylf(pt, T, -0.05, 0.3, 0.07, -0.3, L.rp(MP), 6)
	L.cylf(pt, T, 0.3, 0.95, 0.04, -0.3, L.rp(DARK), 5)
	L.cylf(pt, T, -0.3, -0.05, 0.1, -0.26, L.rp(MD), 6)
	M.dline(pt, T, Vector3(0.5, -0.1, 0.03), Vector3(0.5, 0.1, 0.03), EYE, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(-0.4, 0.0, 0.15), Vector3(0.25, 0.0, 0.17), CYAN, Vector3(0, 0, 1))
	for sr: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.2, sr * 0.2, -0.08), Vector3(-0.3, sr * 0.34, -0.44), 0.02, L.rp(MD), 3)


## M-02 Hornet: twin-engine tilt-jet attack drone. The layout of the unmanned tiltrotor (Bell V-247: built to carry
## missiles and keep up with troop tiltrotors) with the proprotors swapped for two swivelling jet lift engines, so it
## hovers, then turns the pods level and flies as a jet. A faceted wedge body, short swept wings with an engine pod on
## each tip, a swept V tail, a rotary gun under the chin and four missiles.
static func hornet(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-3.6, V._ell(0.2, 0.25, 0.16, 6)], [-1.4, V._ell(0.7, 0.15, 0.42, 6)], [1.0, V._ell(0.75, 0.1, 0.45, 6)], [2.8, V._ell(0.4, -0.05, 0.28, 6)], [3.9, V._ell(0.05, -0.15, 0.05, 6)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(1.0, s * 0.5, 0.42), Vector3(-0.2, s * 2.5, 0.42), Vector3(-1.2, s * 2.5, 0.42), Vector3(-1.0, s * 0.5, 0.42)], 0.16, L.rp(MP))
		var Tn := M.sub(T, Vector3(-0.6, s * 3.15, 0.4), 0.0, 0.3)                               # engine pod, part tilted
		L.cylf(pt, Tn, -1.2, 1.1, 0.66, 0.0, L.rp(MD), 10)
		L.cylf(pt, Tn, -1.6, -1.2, 0.66, 0.0, L.rp(MH), 10, {}, 0.48)
		_fdisc(pt, Tn, Vector3(1.11, 0, 0), 0.54, Color8(18, 18, 22))
		_fdisc(pt, Tn, Vector3(-1.61, 0, 0), 0.4, AMBER, 10, true)
		L.ring(pt, Tn, 0.2, 0.0, 0.66, MP, 14)
		L.cylr(pt, T, -0.6, 0.4, s * 2.4, s * 2.6, 0.24, L.rp(MP), 8)                            # tilt collar
		M.prism(pt, T, [Vector3(-2.4, s * 0.15, 0.3), Vector3(-3.4, s * 0.15, 0.3), Vector3(-4.3, s * 1.5, 1.25), Vector3(-3.6, s * 1.5, 1.25)], Vector3(0, 0, -0.08), h)
		for k: float in [1.1, 1.8]:
			L.cylf(pt, T, -0.5, 0.9, 0.08, 0.18, L.rp(PALE), 5, {}, 0.02, s * k)
		M.dline(pt, T, Vector3(1.6, s * 0.52, 0.2), Vector3(-1.2, s * 0.72, 0.3), CYAN)
	L.cylz(pt, T, 2.3, 0.0, -0.5, -0.28, 0.2, L.rp(MD), 6)
	L.cylf(pt, T, 2.3, 3.5, 0.08, -0.42, L.rp(DARK), 6)
	_eye(pt, T, Vector3(3.4, 0.0, 0.0), Vector3(1, 0, 0.4), 3)
	V._team(pt, T, -1.2, -0.3, 0.4, 0.58)


## M-03 Reaper: unmanned compound gunship after the Sikorsky S-97 Raider: two stiff rotors turning opposite ways on one
## mast and a pusher propeller in the tail, which is what lets that type fly twice as fast as a normal helicopter. No
## cockpit: a sensor band where the canopy would be. Chin cannon, stub wings with rocket pods and missiles.
static func reaper(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-5.0, V._ell(0.2, 0.5, 0.25)], [-2.0, V._ell(0.55, 0.3, 0.6)], [0.5, V._ell(0.85, 0.2, 0.95)], [2.6, V._ell(0.75, 0.0, 0.75)], [4.0, V._ell(0.3, -0.25, 0.3)], [4.5, V._ell(0.05, -0.3, 0.05)]], h)
	L.bx(pt, T, -1.0, 1.2, -0.6, 0.6, 1.0, 1.5, L.rp(MD), Vector3(0.4, 0.3, 0.1))
	L.cylz(pt, T, 0.1, 0.0, 1.5, 2.6, 0.14, L.rp(STEEL_D), 6)
	for s: float in [-1.0, 1.0]:                                                            # cyan light lines
		M.dline(pt, T, Vector3(-0.8, s * 0.62, 1.25), Vector3(1.0, s * 0.62, 1.25), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(0.4, s * 0.85, 0.36), Vector3(0.4, s * 2.2, 0.27), CYAN, Vector3(0, 0, 1))
	V._rotor3(pt, T, Vector3(0.1, 0.0, 2.05), 4.6, 0.3)
	V._rotor3(pt, T, Vector3(0.1, 0.0, 2.6), 4.6, 0.9)
	_prop(pt, T, Vector3(-5.2, 0.0, 0.5), 1.1)
	_plate(pt, T, [Vector3(-4.0, -1.5, 0.6), Vector3(-4.0, 1.5, 0.6), Vector3(-4.7, 1.5, 0.6), Vector3(-4.7, -1.5, 0.6)], 0.1, h)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.8, -3.9, s * 1.5 - 0.05, s * 1.5 + 0.05, 0.1, 1.3, h)
		_plate(pt, T, [Vector3(0.9, s * 0.7, 0.2), Vector3(0.9, s * 2.3, 0.1), Vector3(0.0, s * 2.3, 0.1), Vector3(-0.2, s * 0.7, 0.2)], 0.14, L.rp(MP))
		L.cylf(pt, T, -0.3, 1.2, 0.26, -0.25, L.rp(MD), 8, {}, -1.0, s * 1.5)
		L.cylf(pt, T, -0.2, 1.0, 0.09, -0.12, L.rp(PALE), 5, {}, 0.02, s * 2.2)
		M.dpx(pt, T, Vector3(1.22, s * 1.5, -0.25), DARK, Vector3(1, 0, 0))
	L.cylz(pt, T, 3.2, 0.0, -1.05, -0.7, 0.24, L.rp(MD), 6)
	L.cylf(pt, T, 3.2, 4.9, 0.06, -0.92, L.rp(DARK), 5)
	M.dpoly(pt, T, [Vector3(3.3, -0.5, 0.45), Vector3(3.3, 0.5, 0.45), Vector3(2.4, 0.6, 0.85), Vector3(2.4, -0.6, 0.85)], Color8(24, 24, 28), Vector3(1, 0, 1))
	_eye(pt, T, Vector3(3.0, 0.0, 0.6), Vector3(1, 0, 1), 4)
	V._team(pt, T, -2.6, -1.4, 0.3, 0.92)


## M-04 Dreadwing: heavy hunter-killer. An arrowhead lifting body, the shape studied for the next armed drones after
## the propeller-driven ones (the catalog had no picture for this unit): two engines buried in the body with flat
## exhaust slots, wing tips turned down for stability without a tail, two small canted fins, a gun turret under the
## nose and six weapons carried half sunk into the underside.
static func dreadwing(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(6.4, 0.0, 0.3), Vector3(1.2, s * 2.3, 0.3), Vector3(-3.6, s * 6.8, 0.3), Vector3(-4.8, s * 6.6, 0.3), Vector3(-3.6, s * 2.4, 0.3), Vector3(-4.6, 0.0, 0.3)], 0.4,
			L.rp(MP))
		M.prism(pt, T, [Vector3(-3.5, s * 6.75, 0.3), Vector3(-4.8, s * 6.6, 0.3), Vector3(-5.2, s * 7.3, -0.9), Vector3(-4.4, s * 7.4, -0.9)], Vector3(0, s * 0.1, 0), h)   # tip turned down
		M.prism(pt, T, [Vector3(-2.6, s * 1.4, 0.6), Vector3(-4.0, s * 1.4, 0.6), Vector3(-4.6, s * 2.1, 1.9), Vector3(-3.9, s * 2.1, 1.9)], Vector3(0, s * 0.08, 0), h)
		M.dpoly(pt, T, [Vector3(-3.7, s * 0.4, 0.34), Vector3(-3.5, s * 1.5, 0.34), Vector3(-3.8, s * 1.5, 0.34), Vector3(-4.2, s * 0.4, 0.34)], AMBER, Vector3(0, 0, 1))   # exhaust slot
		M.dpoly(pt, T, [Vector3(2.0, s * 0.7, 0.62), Vector3(1.6, s * 1.5, 0.45), Vector3(1.1, s * 1.5, 0.47), Vector3(1.3, s * 0.7, 0.68)], Color8(18, 18, 22), Vector3(0.5, 0, 1))
		for k: float in [2.6, 3.6, 4.6]:
			L.cylf(pt, T, -2.4 + (4.6 - k) * 0.9, -0.8 + (4.6 - k) * 0.9, 0.11, -0.12, L.rp(PALE), 5, {}, 0.03, s * k)
		M.dline(pt, T, Vector3(5.6, s * 0.36, 0.32), Vector3(-3.2, s * 6.3, 0.32), CYAN, Vector3(0, 0, 1))
		V._team(pt, T, -3.0, -2.2, 0.5, 0.32, s * 4.4)
	M.loft(pt, T, [[-4.0, V._ell(1.0, 0.35, 0.3, 6)], [-0.5, V._ell(1.5, 0.4, 0.55, 6)], [3.0, V._ell(0.9, 0.3, 0.4, 6)], [5.6, V._ell(0.2, 0.2, 0.12, 6)]], h)
	L.cylz(pt, T, 3.4, 0.0, -0.6, -0.1, 0.36, L.rp(MD), 8, {}, 0.26)
	L.cylf(pt, T, 3.5, 5.0, 0.07, -0.45, L.rp(DARK), 5)
	_eye(pt, T, Vector3(5.4, 0.0, 0.3), Vector3(1, 0, 1), 4)


## M-05 Wraith: silent hovering infiltrator. A small faceted core with one cold sensor eye, a shrouded lift fan on each
## shoulder, and three long blades: two hang from the shoulders and one from the tail. In flight they are its control
## surfaces; folded in they let it slip through a doorway; spread they are the legs it perches on. Matt black, unarmed.
static func wraith(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(Color8(40, 42, 52))
	var d: Array = L.rp(Color8(28, 30, 38))
	M.loft(pt, T, [[-1.1, V._ell(0.3, 0.1, 0.25, 6)], [-0.2, V._ell(0.62, 0.05, 0.5, 6)], [0.7, V._ell(0.55, 0.0, 0.45, 6)], [1.3, V._ell(0.25, -0.1, 0.2, 6)]], h)
	_fdisc(pt, T, Vector3(1.26, 0.0, -0.08), 0.2, Color8(16, 18, 26), 8)
	_fdisc(pt, T, Vector3(1.28, 0.0, -0.08), 0.11, CYAN, 8)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.1, s * 0.5, 0.2), Vector3(0.1, s * 1.05, 0.3), 0.1, d, 5)
		L.cylz(pt, T, 0.1, s * 1.35, 0.14, 0.44, 0.52, d, 12)
		V._circle(pt, T, Vector3(0.1, s * 1.35, 0.45), 0.42, Color8(16, 16, 20), 12)
		V._rotor(pt, T, Vector3(0.1, s * 1.35, 0.46), 0.4)
		M.prism(pt, T, [Vector3(0.5, s * 1.75, 0.2), Vector3(-0.3, s * 1.75, 0.2), Vector3(-0.9, s * 2.5, -2.3), Vector3(-0.5, s * 2.5, -2.3), Vector3(0.3, s * 2.05, -0.9)], Vector3(0, s * 0.1, 0), h)
		M.dline(pt, T, Vector3(0.3, s * 1.87, 0.0), Vector3(-0.6, s * 2.56, -2.1), CYAN)
	M.prism(pt, T, [Vector3(-0.9, 0.0, 0.3), Vector3(-1.4, 0.0, 0.3), Vector3(-2.3, 0.0, -2.1), Vector3(-2.0, 0.0, -2.1), Vector3(-1.2, 0.0, -0.6)], Vector3(0, 0.1, 0), h)
	V._team(pt, T, -0.5, 0.2, 0.22, 0.56)


## M-06 Raptor: unmanned fighter after the Kizilelma class: a tailless delta with small foreplanes for tight turning,
## two canted fins, one engine and a chin intake. No canopy; a sensor strip instead.
static func raptor(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-4.6, V._ell(0.5, 0.15, 0.45)], [-1.5, V._ell(0.75, 0.1, 0.6)], [1.5, V._ell(0.6, 0.05, 0.55)], [4.2, V._ell(0.3, 0.0, 0.3)], [5.6, V._ell(0.04, -0.05, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(1.6, s * 0.5, 0.15), Vector3(-3.2, s * 3.9, 0.15), Vector3(-4.2, s * 3.9, 0.15), Vector3(-4.0, s * 0.5, 0.15)], 0.18, L.rp(MP))
		_plate(pt, T, [Vector3(3.2, s * 0.4, 0.3), Vector3(2.3, s * 1.7, 0.3), Vector3(1.9, s * 1.7, 0.3), Vector3(2.2, s * 0.4, 0.3)], 0.1, h)
		M.prism(pt, T, [Vector3(-2.6, s * 0.5, 0.55), Vector3(-4.2, s * 0.5, 0.55), Vector3(-4.7, s * 1.3, 1.9), Vector3(-4.0, s * 1.3, 1.9)], Vector3(0, s * 0.08, 0), h)
		V._team(pt, T, -3.4, -2.6, 0.35, 0.17, s * 2.6)
		M.dline(pt, T, Vector3(1.3, s * 0.75, 0.36), Vector3(-3.0, s * 3.75, 0.36), CYAN, Vector3(0, 0, 1))   # cyan light line along the leading edge
	M.dpoly(pt, T, [Vector3(2.9, -0.4, -0.35), Vector3(2.9, 0.4, -0.35), Vector3(2.9, 0.3, -0.05), Vector3(2.9, -0.3, -0.05)], Color8(18, 18, 22), Vector3(1, 0, 0))
	L.cylf(pt, T, -5.1, -4.6, 0.42, 0.15, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(-5.12, 0.0, 0.15), AMBER, Vector3(-1, 0, 0))
	_eye(pt, T, Vector3(4.3, 0.0, 0.3), Vector3(1, 0, 1), 3)


## M-07 Watcher: small optical scout. Most of it is one big stabilised lens behind a glass nose, the way a targeting
## pod is built; two little shrouded fans hold it up, a spray of thin fins at the back keeps it steady in wind, and a
## folding probe arm underneath lets it lift a latch or plant a sensor.
static func watcher(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-0.5, V._ell(0.1, 0.02, 0.1, 6)], [-0.15, V._ell(0.22, 0.0, 0.22, 6)], [0.3, V._ell(0.24, 0.0, 0.24, 8)], [0.42, V._ell(0.2, 0.0, 0.2, 8)]], h)
	_fdisc(pt, T, Vector3(0.43, 0.0, 0.0), 0.2, Color8(60, 30, 22), 10)
	_fdisc(pt, T, Vector3(0.44, 0.0, 0.0), 0.12, EYE, 8)
	_fdisc(pt, T, Vector3(0.45, 0.0, 0.0), 0.05, HOT, 6)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 0.2, 0.08), Vector3(0.0, s * 0.36, 0.12), 0.03, L.rp(MD), 4)
		L.cylz(pt, T, 0.0, s * 0.48, 0.04, 0.2, 0.19, L.rp(MD), 10)
		V._rotor(pt, T, Vector3(0.0, s * 0.48, 0.21), 0.16)
		for k in 10:                                                                         # cyan lit rim
			var ra := TAU * k / 10.0
			var rb := TAU * (k + 1) / 10.0
			M.dline(pt, T, Vector3(cos(ra) * 0.19, s * 0.48 + sin(ra) * 0.19, 0.215), Vector3(cos(rb) * 0.19, s * 0.48 + sin(rb) * 0.19, 0.215), CYAN, Vector3(0, 0, 1))
		M.prism(pt, T, [Vector3(-0.3, s * 0.1, 0.1), Vector3(-0.5, s * 0.08, 0.08), Vector3(-0.95, s * 0.5, 0.42), Vector3(-0.8, s * 0.5, 0.42)], Vector3(0, 0, -0.03), L.rp(MP))
		M.prism(pt, T, [Vector3(-0.3, s * 0.1, -0.08), Vector3(-0.5, s * 0.08, -0.06), Vector3(-0.9, s * 0.38, -0.3), Vector3(-0.76, s * 0.38, -0.3)], Vector3(0, 0, -0.03), L.rp(MP))
	M.prism(pt, T, [Vector3(-0.25, 0.0, 0.2), Vector3(-0.5, 0.0, 0.12), Vector3(-0.9, 0.0, 0.62), Vector3(-0.72, 0.0, 0.62)], Vector3(0, 0.03, 0), L.rp(MP))
	L.cylz(pt, T, 0.12, 0.0, -0.36, -0.22, 0.09, L.rp(DARK), 6)
	L.rod(pt, T, Vector3(-0.1, 0.0, -0.22), Vector3(0.15, 0.0, -0.55), 0.025, L.rp(MD), 4)
	L.rod(pt, T, Vector3(0.15, 0.0, -0.55), Vector3(0.55, 0.0, -0.42), 0.022, L.rp(MD), 4)
	for z: float in [-0.06, 0.06]:
		L.rod(pt, T, Vector3(0.55, 0.0, -0.42), Vector3(0.7, 0.0, -0.4 + z), 0.014, L.rp(STEEL), 3)
	V._team(pt, T, -0.12, 0.12, 0.09, 0.25)


## M-17 Eclipse: hovering gun platform. An armoured ball of sensors and magazines set through a flat ring; the ring
## is the lift fan shroud (one big fan round the core, like a ducted-fan drone turned inside out) and carries a gun
## pod on each side. A slit of sensors round the core.
static func eclipse(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, -0.55, -0.3, 0.25, L.rp(MH), 12, {}, 0.5)
	L.cylz(pt, T, 0.0, 0.0, -0.3, 0.0, 0.5, L.rp(MH), 12)
	L.cylz(pt, T, 0.0, 0.0, -0.08, 0.08, 0.95, L.rp(MD), 16)
	V._circle(pt, T, Vector3(0, 0, 0.085), 0.86, Color8(26, 28, 34), 16)
	V._rotor(pt, T, Vector3(0, 0, 0.09), 0.84)
	for k in 16:                                                                            # cyan lit rim
		var ra := TAU * k / 16.0
		var rb := TAU * (k + 1) / 16.0
		M.dline(pt, T, Vector3(cos(ra) * 0.91, sin(ra) * 0.91, 0.09), Vector3(cos(rb) * 0.91, sin(rb) * 0.91, 0.09), CYAN, Vector3(0, 0, 1))
	var top := M.part(S, 2)
	L.cylz(top, T, 0.0, 0.0, 0.0, 0.3, 0.5, L.rp(MH), 12)
	L.cylz(top, T, 0.0, 0.0, 0.3, 0.55, 0.5, L.rp(MP), 12, {}, 0.22)
	for k in 7:
		var a := -0.9 + k * 0.3
		M.dpx(top, T, Vector3(cos(a) * 0.51, sin(a) * 0.51, 0.18), EYE, Vector3(cos(a), sin(a), 0))
	for s: float in [-1.0, 1.0]:
		L.bx(top, T, -0.3, 0.35, s * 0.95, s * 1.25, -0.2, 0.12, L.rp(MP), Vector3(0.06, 0.06, 0.04))
		L.cylf(top, T, 0.35, 1.15, 0.05, 0.0, L.rp(DARK), 5, {}, -1.0, s * 1.03)
		L.cylf(top, T, 0.35, 1.15, 0.05, -0.1, L.rp(DARK), 5, {}, -1.0, s * 1.17)
		M.dpx(top, T, Vector3(-0.32, s * 1.1, -0.05), AMBER, Vector3(-1, 0, 0))
	V._team(top, T, -0.2, 0.2, 0.16, 0.56)


# ------------------------------------------------------------------ Machine AI, ground
## M-09 Mauler: heavy four-legged assault machine. Legged robots already carry rifles (Vision 60 with the SPUR gun);
## this is that idea at the weight of a rhino. An arched armoured back that is highest over the shoulders, a low
## wedge head with a ram jaw and a sensor strip, armour plates over shoulders and hips, a counterweight tail, and a
## twin-gun turret with a missile pack riding on the shoulders.
static func mauler(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hz := 2.2 if sf > 0 else 1.9
			var hip := Vector3(sf * 1.5, s * 0.95, hz)
			var knee := Vector3(sf * 1.5 + (0.45 if sf > 0 else -0.7), s * 1.15, 1.1)
			var foot := Vector3(sf * 1.6 + (0.2 if sf > 0 else 0.1), s * 1.15, 0.0)
			L.beam(lg, T, hip, knee, 0.6, 0.6, L.rp(MH))
			L.beam(lg, T, knee, foot + Vector3(0, 0, 0.2), 0.36, 0.36, L.rp(MD))
			L.cylr(lg, T, knee.x, knee.z, knee.y - 0.24, knee.y + 0.24, 0.26, L.rp(MP), 8)
			L.bx(lg, T, foot.x - 0.3, foot.x + 0.55, foot.y - 0.3, foot.y + 0.3, 0.0, 0.24, L.rp(MD), Vector3(0.2, 0.05, 0.03))
			M.prism(lg, T, [Vector3(hip.x - 0.7, s * 1.3, hz - 0.6), Vector3(hip.x + 0.7, s * 1.3, hz - 0.6), Vector3(hip.x + 0.5, s * 1.2, hz + 0.6), Vector3(hip.x - 0.5, s * 1.2, hz + 0.6)],
				Vector3(0, -s * 0.16, 0), L.rp(MP))
	var pt := M.part(S, 2)
	var h: Array = L.rp(MH)
	M.loft(pt, T, [[-2.6, V._ell(0.45, 1.9, 0.4, 6)], [-1.5, V._ell(0.85, 2.0, 0.6, 6)], [0.3, V._ell(0.9, 2.15, 0.65, 6)], [1.5, V._ell(1.0, 2.4, 0.75, 6)], [2.3, V._ell(0.7, 2.1, 0.55, 6)]], h)
	M.loft(pt, T, [[2.2, V._ell(0.6, 2.0, 0.5, 6)], [3.0, V._ell(0.55, 1.6, 0.42, 6)], [3.9, V._ell(0.3, 1.3, 0.2, 6)]], L.rp(MP))                 # neck and head
	L.bx(pt, T, 3.3, 4.05, -0.5, 0.5, 0.95, 1.2, L.rp(STEEL_D), Vector3(0.2, 0.1, 0.0))                                                          # ram jaw
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(3.2, s * 0.5, 1.6), Vector3(3.75, s * 0.3, 1.4), EYE, Vector3(0.4, s, 0.4))
		M.dline(pt, T, Vector3(-1.6, s * 0.86, 2.2), Vector3(1.4, s * 1.0, 2.6), CYAN, Vector3(0, s, 0.3))
	for i in 4:
		L.bx(pt, T, -1.6 + i * 0.75, -1.1 + i * 0.75, -0.3, 0.3, 2.55 + i * 0.05, 2.8 + i * 0.06, L.rp(MP))                                     # spine plates
	M.loft(pt, T, [[-4.0, V._ell(0.12, 1.5, 0.12, 5)], [-3.2, V._ell(0.22, 1.75, 0.2, 5)], [-2.5, V._ell(0.4, 1.9, 0.32, 5)]], L.rp(MD))        # tail
	var tu := M.part(S, 3)
	L.cylz(tu, T, 0.9, 0.0, 3.0, 3.2, 0.6, L.rp(MD), 8)
	L.bx(tu, T, 0.2, 1.5, -0.6, 0.6, 3.2, 3.75, L.rp(MP), Vector3(0.3, 0.15, 0.1))
	for s: float in [-1.0, 1.0]:
		L.cylf(tu, T, 1.4, 3.6, 0.09, 3.45, L.rp(DARK), 6, {}, -1.0, s * 0.3)
	L.bx(tu, T, -0.6, 0.2, -0.75, 0.75, 3.2, 3.9, L.rp(MD))
	for i in 4:
		for j in 2:
			M.dpx(tu, T, Vector3(0.21, -0.5 + i * 0.33, 3.4 + j * 0.3), Color8(20, 20, 24), Vector3(1, 0, 0))
	_eye(tu, T, Vector3(1.52, 0.0, 3.62), Vector3(1, 0, 0), 2)
	V._team(tu, T, -0.5, 0.1, 0.5, 3.92)


## M-10 Jackal: four-wheel gun buggy. A narrow spine with a wheel on a swing arm at each corner and a hub motor in
## every wheel, the layout of the small robotic combat vehicles; no deck and no cab. A sensor head in the middle and
## a weapon pod on each side that aims on its own: twin cannon on the right, missiles on the left.
static func jackal(S: Array, T: Dictionary) -> void:
	for f: float in [-1.25, 1.25]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.15, 0.58, 0.45)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.7, 1.8, -0.45, 0.45, 0.5, 1.1, L.rp(MH), Vector3(0.6, 0.3, 0.1))
	for f: float in [-1.25, 1.25]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(f * 0.6, s * 0.45, 0.8), Vector3(f, s * 0.9, 0.6), 0.2, 0.22, L.rp(MD))
	L.cylz(pt, T, 0.3, 0.0, 1.1, 1.3, 0.3, L.rp(MD), 8)
	L.bx(pt, T, 0.0, 0.7, -0.3, 0.3, 1.3, 1.75, L.rp(MP), Vector3(0.15, 0.05, 0.08))
	_fdisc(pt, T, Vector3(0.71, 0.0, 1.52), 0.16, Color8(40, 20, 18), 8)
	_fdisc(pt, T, Vector3(0.72, 0.0, 1.52), 0.09, EYE, 6)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.4, s * 0.4, 1.0), Vector3(-0.4, s * 0.95, 1.45), 0.08, L.rp(MD), 5)
		L.bx(pt, T, -0.95, 0.25, s * 1.0 - 0.28, s * 1.0 + 0.28, 1.3, 1.8, L.rp(MP), Vector3(0.1, 0.1, 0.06))
		if s > 0.0:
			for z: float in [1.45, 1.65]:
				L.cylf(pt, T, 0.25, 1.7, 0.05, z, L.rp(DARK), 5, {}, -1.0, s * 1.0)
		else:
			for i in 2:
				for j in 2:
					_fdisc(pt, T, Vector3(0.26, s * 1.0 - 0.13 + i * 0.26, 1.43 + j * 0.24), 0.09, Color8(18, 18, 22), 6)
	L.rod(pt, T, Vector3(-1.5, 0.0, 1.1), Vector3(-1.7, 0.0, 2.3), 0.015, L.rp(STEEL), 3)
	M.dline(pt, T, Vector3(0.1, -0.25, 1.77), Vector3(0.1, 0.25, 1.77), CYAN, Vector3(0, 0, 1))        # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-0.85, s * 1.29, 1.55), Vector3(0.15, s * 1.29, 1.55), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-0.85, s * 1.0, 1.82), Vector3(0.15, s * 1.0, 1.82), CYAN, Vector3(0, 0, 1))
	V._team(pt, T, -1.5, -0.8, 0.3, 1.11)


## M-11 Leviathan: heavy unmanned tank on four separate track units (if one is shot off it drives on three), each
## under its own armour shell. A low hull with no crew space, a flat turret with a long gun, a rotary cannon on an
## arm either side of the turret that aims on its own, a missile rack on the back deck, hard-kill launchers, a mast
## sight and a lit strip along each shell.
static func leviathan(S: Array, T: Dictionary) -> void:
	var tk := M.part(S, 0)
	var sh := M.part(S, 1)
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var f0 := sf * 2.3 - 1.75
			var f1 := sf * 2.3 + 1.75
			L.bx(tk, T, f0, f1, s * 1.55 - 0.5, s * 1.55 + 0.5, 0.0, 1.0, L.rp(Color8(40, 40, 38)), Vector3(0.6, 0.0, 0.0), {"edge": false})
			for i in 8:
				var ff := lerpf(f0 + 0.3, f1 - 0.3, i / 7.0)
				M.dline(tk, T, Vector3(ff, s * 1.55 - 0.48, 1.01), Vector3(ff, s * 1.55 + 0.48, 1.01), Color8(70, 70, 66), Vector3(0, 0, 1))
			L.bx(sh, T, f0 + 0.25, f1 - 0.25, s * 2.02, s * 2.14, 0.4, 1.35, L.rp(MP), Vector3(0.35, 0.0, 0.12))    # armour shell
			L.bx(sh, T, f0 + 0.4, f1 - 0.4, s * 1.1, s * 2.14, 1.0, 1.35, L.rp(MP), Vector3(0.3, 0.05, 0.1))
			M.dline(sh, T, Vector3(f0 + 0.6, s * 2.15, 0.75), Vector3(f1 - 0.6, s * 2.15, 0.75), CYAN, Vector3(0, s, 0))
			M.dpoly(sh, T, [Vector3(f0 + 0.9, s * 2.15, 0.9), Vector3(f0 + 1.6, s * 2.15, 0.9), Vector3(f0 + 1.45, s * 2.15, 1.2), Vector3(f0 + 0.9, s * 2.15, 1.2)],
				MD, Vector3(0, s, 0))
	var pt := M.part(S, 2)
	L.bx(pt, T, -3.9, 4.0, -1.1, 1.1, 0.55, 1.5, L.rp(MH), Vector3(1.0, 0.15, 0.25))
	_eye(pt, T, Vector3(3.5, 0.0, 1.3), Vector3(1, 0, 0.8), 4)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-3.7, s * 0.3, 1.52), Vector3(-2.9, s * 0.3, 1.52), Vector3(-2.9, s * 0.9, 1.52), Vector3(-3.7, s * 0.9, 1.52)],
			Color8(22, 22, 26), Vector3(0, 0, 1))                                                           # exhaust grilles
		L.bx(pt, T, 2.4, 3.0, s * 0.6, s * 1.0, 1.5, 1.72, L.rp(MD))                                        # hard-kill launchers
	var tu := M.part(S, 3)
	L.cylz(tu, T, 0.0, 0.0, 1.5, 1.62, 1.05, L.rp(MD), 10)
	L.bx(tu, T, -1.7, 1.5, -1.0, 1.0, 1.62, 2.25, L.rp(MP), Vector3(0.7, 0.3, 0.2))
	L.bx(tu, T, 1.3, 1.9, -0.35, 0.35, 1.7, 2.15, L.rp(MD))
	L.cylf(tu, T, 1.9, 3.6, 0.22, 1.93, L.rp(MP), 8)
	L.cylf(tu, T, 3.6, 5.9, 0.14, 1.93, L.rp(DARK), 8)
	L.cylf(tu, T, 5.9, 6.4, 0.22, 1.93, L.rp(MD), 8)
	L.ring(tu, T, 2.8, 1.93, 0.22, MD, 10)
	for s: float in [-1.0, 1.0]:
		L.cylz(tu, T, -0.5, s * 1.25, 2.0, 2.55, 0.2, L.rp(MD), 6)                                          # gun arm post
		L.bx(tu, T, -1.0, 0.1, s * 1.3 - 0.25, s * 1.3 + 0.25, 2.5, 2.95, L.rp(MH), Vector3(0.1, 0.05, 0.05))
		L.cylf(tu, T, 0.1, 1.9, 0.16, 2.72, L.rp(DARK), 8, {}, -1.0, s * 1.3)                               # rotary cannon
		L.ring(tu, T, 0.7, 2.72, 0.16, STEEL, 8, s * 1.3)
		L.ring(tu, T, 1.5, 2.72, 0.16, STEEL, 8, s * 1.3)
		L.rod(tu, T, Vector3(-0.9, s * 1.3, 2.5), Vector3(-1.3, s * 0.8, 2.25), 0.07, L.rp(STEEL_D), 5)      # ammunition chute
		M.dpx(tu, T, Vector3(0.11, s * 1.3, 2.9), EYE, Vector3(1, 0, 0))
	L.bx(tu, T, -2.6, -1.5, -0.8, 0.8, 1.7, 2.5, L.rp(MD), Vector3(0.0, 0.0, 0.0))                           # missile rack
	for i in 4:
		for j in 2:
			M.dpoly(tu, T, [Vector3(-2.45 + j * 0.5, -0.62 + i * 0.36, 2.51), Vector3(-2.15 + j * 0.5, -0.62 + i * 0.36, 2.51),
				Vector3(-2.15 + j * 0.5, -0.36 + i * 0.36, 2.51), Vector3(-2.45 + j * 0.5, -0.36 + i * 0.36, 2.51)], Color8(18, 18, 22), Vector3(0, 0, 1))
	L.rod(tu, T, Vector3(-0.9, 0.4, 2.25), Vector3(-0.9, 0.4, 3.4), 0.06, L.rp(MD), 4)                       # mast sight
	L.bx(tu, T, -1.08, -0.72, 0.22, 0.58, 3.4, 3.75, L.rp(MD))
	_eye(tu, T, Vector3(-0.71, 0.4, 3.58), Vector3(1, 0, 0), 2)
	L.rod(tu, T, Vector3(-1.5, -0.8, 2.25), Vector3(-1.6, -0.8, 4.0), 0.02, L.rp(STEEL), 3)
	V._team(tu, T, -0.6, 0.6, 0.45, 2.27)


## M-12 Crawler: six-wheel all-terrain gun rover. Six big airless wheels with deep tread, each on its own long-travel
## arm with its own motor (the running gear of planetary rovers, scaled up and armoured), under a faceted hull with
## lit sensor panels in place of windows. A low unmanned turret with a heavy gun, a missile box on each turret
## cheek and a gun blister on each side of the hull.
static func crawler(S: Array, T: Dictionary) -> void:
	for f: float in [-2.0, 0.0, 2.0]:
		for s: float in [-1.0, 1.0]:
			_twheel(S, T, f, s * 1.4, 0.72, 0.55, 14)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.9, 3.0, -1.0, 1.0, 0.7, 1.7, L.rp(MH), Vector3(1.0, 0.5, 0.25))
	for s: float in [-1.0, 1.0]:
		for f: float in [-2.0, 0.0, 2.0]:
			L.beam(pt, T, Vector3(f * 0.8, s * 0.95, 1.1), Vector3(f, s * 1.15, 0.72), 0.22, 0.24, L.rp(MD))
		M.dpoly(pt, T, [Vector3(-1.6, s * 1.02, 1.05), Vector3(-0.2, s * 1.02, 1.05), Vector3(-0.4, s * 0.98, 1.4), Vector3(-1.4, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
		M.dpoly(pt, T, [Vector3(0.3, s * 1.02, 1.05), Vector3(1.5, s * 1.02, 1.05), Vector3(1.2, s * 0.98, 1.4), Vector3(0.5, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
		L.cylz(pt, T, 1.9, s * 0.85, 1.45, 1.75, 0.28, L.rp(MD), 8)                                         # hull gun blister
		L.cylf(pt, T, 1.9, 3.3, 0.06, 1.62, L.rp(DARK), 5, {}, -1.0, s * 0.85)
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.3, 0.0, 1.7, 1.85, 0.8, L.rp(MD), 8)
	L.bx(tu, T, -1.5, 0.8, -0.8, 0.8, 1.85, 2.5, L.rp(MP), Vector3(0.5, 0.3, 0.2))
	L.bx(tu, T, 0.6, 1.2, -0.3, 0.3, 1.95, 2.4, L.rp(MD))
	L.cylf(tu, T, 1.2, 2.6, 0.2, 2.17, L.rp(MP), 8)                                                         # sleeve
	L.cylf(tu, T, 2.6, 4.6, 0.13, 2.17, L.rp(DARK), 8)
	L.cylf(tu, T, 4.6, 5.1, 0.2, 2.17, L.rp(MD), 8)                                                         # muzzle brake
	L.ring(tu, T, 2.0, 2.17, 0.2, MD, 10)
	L.cylf(tu, T, 1.2, 2.4, 0.05, 2.3, L.rp(DARK), 5, {}, -1.0, 0.42)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, T, -1.2, 0.2, s * 0.8, s * 1.3, 1.95, 2.55, L.rp(MD), Vector3(0.0, 0.0, 0.05))               # missile boxes
		for i in 2:
			for j in 2:
				_fdisc(tu, T, Vector3(0.21, s * 1.05 - 0.12 + i * 0.24, 2.12 + j * 0.26), 0.09, Color8(16, 16, 20), 6)
	L.rod(tu, T, Vector3(-1.0, -0.4, 2.5), Vector3(-1.0, -0.4, 3.1), 0.05, L.rp(MD), 4)
	L.bx(tu, T, -1.12, -0.88, -0.52, -0.28, 3.1, 3.32, L.rp(MD))
	_eye(tu, T, Vector3(-0.86, -0.4, 3.22), Vector3(1, 0, 0), 1)
	_eye(pt, T, Vector3(2.5, 0.0, 1.35), Vector3(1, 0, 0.6), 4)
	V._team(tu, T, -1.2, -0.5, 0.4, 2.52)


## M-13 Arachnid: six-legged gun platform. A wide faceted hull carried low between six legs; each leg is a short
## upper arm on a hip turntable and a long armoured blade that tapers to the foot, so the hull can squat behind
## cover, straddle a trench or stand up to fire over a wall. A full tank turret on top with a heavy gun, a sensor
## block and two gun pods under the nose, lit side panels.
static func arachnid(S: Array, T: Dictionary) -> void:
	var lg := M.part(S, 1)
	for a: float in [0.6, 1.57, 2.55, -0.6, -1.57, -2.55]:
		var rad := Vector3(cos(a), sin(a), 0)
		var tan := Vector3(-sin(a), cos(a), 0)
		var hip := rad * 2.0 + Vector3(0, 0, 1.75)
		var knee := rad * 3.7 + Vector3(0, 0, 2.75)
		var foot := rad * 4.9
		L.cylz(lg, T, hip.x, hip.y, 1.45, 2.05, 0.42, L.rp(MD), 8)                                          # hip turntable
		L.beam(lg, T, hip, knee, 0.5, 0.55, L.rp(MH))
		L.rod(lg, T, hip + Vector3(0, 0, 0.5), knee - rad * 0.5 + Vector3(0, 0, 0.35), 0.07, L.rp(STEEL), 5)  # actuator
		var k0 := knee - tan * 0.22
		M.prism(lg, T, [k0 + Vector3(0, 0, 0.45) - rad * 0.3, k0 + rad * 0.55 + Vector3(0, 0, 0.1), k0 + rad * 0.75 - Vector3(0, 0, 1.2),
			foot - tan * 0.22 + Vector3(0, 0, 0.0), k0 - rad * 0.25 - Vector3(0, 0, 0.7)], tan * 0.44, L.rp(MP))  # leg blade
		M.dline(lg, T, knee + rad * 0.6 + tan * 0.23, foot + tan * 0.23 + Vector3(0, 0, 0.3), MD, tan)
		L.cylz(lg, T, knee.x, knee.y, 2.45, 3.05, 0.32, L.rp(MD), 8)
		L.bx(lg, T, foot.x - 0.3, foot.x + 0.3, foot.y - 0.3, foot.y + 0.3, 0.0, 0.14, L.rp(MD))
	var pt := M.part(S, 2)
	L.cylz(pt, T, 0.0, 0.0, 1.1, 1.5, 1.5, L.rp(MD), 8, {}, 2.3)                                            # belly
	L.cylz(pt, T, 0.0, 0.0, 1.5, 2.1, 2.3, L.rp(MH), 8, {}, 2.4)                                            # skirt
	L.cylz(pt, T, 0.0, 0.0, 2.1, 2.75, 2.4, L.rp(MP), 8, {}, 1.5)                                           # shoulder slope
	L.bx(pt, T, 2.0, 3.1, -0.75, 0.75, 1.35, 2.15, L.rp(MH), Vector3(0.35, 0.15, 0.2))                       # sensor block
	_fdisc(pt, T, Vector3(3.11, 0.0, 1.75), 0.24, Color8(20, 22, 28), 8)
	_fdisc(pt, T, Vector3(3.12, 0.0, 1.75), 0.13, EYE, 6)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(3.11, s * 0.5, 1.75), EYE, Vector3(1, 0, 0))
		L.bx(pt, T, 1.9, 2.7, s * 1.25 - 0.22, s * 1.25 + 0.22, 1.15, 1.6, L.rp(MD))                        # gun pods
		L.cylf(pt, T, 2.7, 3.9, 0.07, 1.38, L.rp(DARK), 5, {}, -1.0, s * 1.25)
		var a0 := s * 1.0
		var a1 := s * 1.5
		M.dpoly(pt, T, [Vector3(cos(a0) * 2.42, sin(a0) * 2.42, 1.65), Vector3(cos(a1) * 2.42, sin(a1) * 2.42, 1.65),
			Vector3(cos(a1) * 2.42, sin(a1) * 2.42, 1.95), Vector3(cos(a0) * 2.42, sin(a0) * 2.42, 1.95)], CYAN, Vector3(cos(a0), sin(a0), 0))
		for k in 3:
			L.cylz(pt, T, -1.2 - k * 0.3, s * 1.5, 2.6, 2.95, 0.09, L.rp(DARK), 5)                          # smoke tubes
	var tu := M.part(S, 3)
	L.cylz(tu, T, -0.1, 0.0, 2.75, 2.9, 1.25, L.rp(MD), 10)
	L.bx(tu, T, -1.7, 1.2, -1.1, 1.1, 2.9, 3.6, L.rp(MH), Vector3(0.6, 0.35, 0.22))
	L.bx(tu, T, -2.3, -1.6, -0.9, 0.9, 2.95, 3.5, L.rp(MD))                                                 # bustle
	L.bx(tu, T, 1.0, 1.7, -0.4, 0.4, 2.95, 3.5, L.rp(MD), Vector3(0.1, 0.05, 0.05))                          # mantlet
	L.cylf(tu, T, 1.7, 3.6, 0.26, 3.22, L.rp(MP), 8)                                                        # sleeve
	L.cylf(tu, T, 3.6, 5.6, 0.17, 3.22, L.rp(DARK), 8)
	L.cylf(tu, T, 5.6, 6.1, 0.26, 3.22, L.rp(MD), 8)                                                        # muzzle brake
	L.ring(tu, T, 2.6, 3.22, 0.26, MD, 10)
	L.cylf(tu, T, 1.7, 2.9, 0.06, 3.3, L.rp(DARK), 5, {}, -1.0, 0.62)                                       # coax
	L.bx(tu, T, -0.5, 0.3, 0.5, 1.0, 3.6, 3.95, L.rp(MD))                                                   # sight
	_eye(tu, T, Vector3(0.31, 0.75, 3.8), Vector3(1, 0, 0), 2)
	L.cylz(tu, T, -0.9, -0.5, 3.6, 3.8, 0.3, L.rp(MD), 8)                                                   # roof gun
	L.cylf(tu, T, -0.9, 0.5, 0.05, 3.88, L.rp(DARK), 5, {}, -1.0, -0.5)
	L.rod(tu, T, Vector3(-2.0, 0.7, 3.5), Vector3(-2.2, 0.7, 5.2), 0.025, L.rp(STEEL), 3)
	M.dline(tu, T, Vector3(-1.6, 1.11, 3.2), Vector3(1.0, 1.11, 3.2), CYAN, Vector3(0, 1, 0))
	V._team(tu, T, -1.4, -0.4, 0.5, 3.62)


## M-14 Enforcer: the Machine's line soldier. See _humanoid. Black frame, gunmetal plate, one red eye, a two-tube
## launcher on the left shoulder and a data aerial.
static func enforcer(S: Array, T: Dictionary) -> void:
	_humanoid(S, T, [Color8(72, 76, 90), Color8(42, 44, 54), Color8(124, 128, 142), Color8(84, 88, 104), Color8(110, 114, 128), Color8(60, 62, 72), EYE], true)


## M-15 Colossus: two-legged heavy weapons walker. The body is a gun house on a hip ring, so it can turn all the way
## round while the legs keep walking. Each leg is a hip drive, an armoured thigh, a knee that bends backward (it
## folds to squat the hull behind cover) and a wide two-toed foot, with a hydraulic ram behind each joint. Twin
## cannon on the right, a missile pod on the left, a point-defence gun and radiator on top.
static func colossus(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var hip := Vector3(0.2, s * 1.55, 3.3)
		var knee := Vector3(-0.9, s * 1.6, 2.0)
		var ank := Vector3(0.1, s * 1.6, 0.6)
		L.bx(lg, T, -0.9, 1.3, s * 1.6 - 0.7, s * 1.6 + 0.7, 0.0, 0.5, L.rp(MD), Vector3(0.3, 0.1, 0.1))     # foot
		for q: float in [-0.36, 0.36]:
			L.bx(lg, T, 1.2, 1.9, s * 1.6 + q - 0.28, s * 1.6 + q + 0.28, 0.0, 0.38, L.rp(MH), Vector3(0.25, 0.0, 0.1))   # toes
		L.bx(lg, T, -1.3, -0.8, s * 1.6 - 0.3, s * 1.6 + 0.3, 0.0, 0.3, L.rp(MH))                           # heel spur
		L.cylr(lg, T, ank.x, ank.z, s * 1.6 - 0.5, s * 1.6 + 0.5, 0.36, L.rp(MH), 8)                        # ankle
		L.beam(lg, T, ank, knee, 0.7, 0.75, L.rp(MD))                                                       # shin
		L.beam(lg, T, ank + Vector3(0.42, 0, 0.15), knee + Vector3(0.5, 0, -0.1), 0.86, 0.2, L.rp(MP))      # shin plate
		L.rod(lg, T, ank + Vector3(-0.55, 0, 0.1), knee + Vector3(-0.2, 0, -0.5), 0.09, L.rp(STEEL), 5)     # ram
		L.cylr(lg, T, knee.x, knee.z, s * 1.6 - 0.56, s * 1.6 + 0.56, 0.48, L.rp(MH), 10)                   # knee
		L.beam(lg, T, knee, hip, 0.9, 0.95, L.rp(MD))                                                       # thigh
		L.bx(lg, T, -0.9, 0.5, s * 2.12, s * 2.26, 2.1, 3.5, L.rp(MP), Vector3(0.2, 0.0, 0.2))               # thigh plate
		M.dline(lg, T, Vector3(-0.6, s * 2.27, 2.5), Vector3(0.2, s * 2.27, 3.2), CYAN, Vector3(0, s, 0))
		L.rod(lg, T, knee + Vector3(0.6, 0, 0.2), hip + Vector3(0.7, 0, -0.1), 0.1, L.rp(STEEL), 5)
		L.cylr(lg, T, hip.x, hip.z, s * 1.0, s * 2.2, 0.62, L.rp(MH), 10)                                   # hip drive
		M.dpx(lg, T, Vector3(hip.x, s * 2.22, hip.z), EYE, Vector3(0, s, 0))
	var pt := M.part(S, 2)
	L.bx(pt, T, -1.0, 1.1, -1.0, 1.0, 2.9, 3.7, L.rp(MD), Vector3(0.2, 0.1, 0.1))                            # pelvis
	L.cylz(pt, T, 0.0, 0.0, 3.7, 3.95, 0.95, L.rp(STEEL_D), 12)                                             # hip ring
	var bd := M.part(S, 3)
	L.bx(bd, T, -2.3, 1.7, -1.6, 1.6, 3.95, 5.5, L.rp(MH), Vector3(0.5, 0.25, 0.3))                          # gun house
	L.bx(bd, T, 1.5, 2.5, -1.1, 1.1, 4.1, 5.0, L.rp(MP), Vector3(0.5, 0.2, 0.25))                            # nose
	M.dpoly(bd, T, [Vector3(2.51, -0.7, 4.5), Vector3(2.51, 0.7, 4.5), Vector3(2.4, 0.7, 4.75), Vector3(2.4, -0.7, 4.75)], Color8(18, 20, 26), Vector3(1, 0, 0.3))
	_eye(bd, T, Vector3(2.5, 0.0, 4.62), Vector3(1, 0, 0.3), 5)
	L.bx(bd, T, -2.9, -2.2, -1.2, 1.2, 4.2, 5.3, L.rp(MD))                                                  # engine pack
	for i in 5:
		M.dline(bd, T, Vector3(-2.91, -1.0, 4.35 + i * 0.2), Vector3(-2.91, 1.0, 4.35 + i * 0.2), Color8(90, 94, 104), Vector3(-1, 0, 0))
	M.dpoly(bd, T, [Vector3(-1.9, -0.9, 5.51), Vector3(-0.6, -0.9, 5.51), Vector3(-0.6, 0.9, 5.51), Vector3(-1.9, 0.9, 5.51)], Color8(22, 24, 30), Vector3(0, 0, 1))   # radiator
	for i in 4:
		M.dline(bd, T, Vector3(-1.75 + i * 0.35, -0.85, 5.52), Vector3(-1.75 + i * 0.35, 0.85, 5.52), MP, Vector3(0, 0, 1))
	# right side: twin cannon
	L.bx(bd, T, -1.2, 1.2, -2.35, -1.6, 4.25, 5.15, L.rp(MP), Vector3(0.2, 0.05, 0.1))
	for z: float in [4.5, 4.9]:
		L.cylf(bd, T, 1.2, 2.6, 0.2, z, L.rp(MP), 8, {}, -1.0, -1.98)
		L.cylf(bd, T, 2.6, 4.9, 0.12, z, L.rp(DARK), 6, {}, -1.0, -1.98)
		L.cylf(bd, T, 4.9, 5.3, 0.18, z, L.rp(MD), 6, {}, -1.0, -1.98)
	# left side: missile pod
	L.bx(bd, T, -1.0, 1.0, 1.6, 2.45, 4.3, 5.3, L.rp(MD), Vector3(0.0, 0.05, 0.05))
	for i in 3:
		for j in 3:
			_fdisc(bd, T, Vector3(1.01, 1.76 + i * 0.27, 4.48 + j * 0.3), 0.1, Color8(16, 16, 20), 6)
	M.dline(bd, T, Vector3(-0.9, 2.46, 4.8), Vector3(0.9, 2.46, 4.8), CYAN, Vector3(0, 1, 0))
	# roof: point-defence gun, sensor mast, smoke
	L.cylz(bd, T, 0.6, 0.0, 5.5, 5.75, 0.45, L.rp(MD), 8)
	L.bx(bd, T, 0.3, 0.9, -0.3, 0.3, 5.75, 6.1, L.rp(MP))
	L.cylf(bd, T, 0.9, 2.0, 0.07, 5.92, L.rp(DARK), 5)
	L.rod(bd, T, Vector3(-0.3, 1.0, 5.5), Vector3(-0.3, 1.0, 6.6), 0.05, L.rp(MD), 4)
	L.bx(bd, T, -0.45, -0.15, 0.85, 1.15, 6.6, 6.9, L.rp(MD))
	_eye(bd, T, Vector3(-0.14, 1.0, 6.75), Vector3(1, 0, 0), 2)
	for k in 3:
		L.cylz(bd, T, 1.3, -1.2 + k * 0.25, 5.3, 5.65, 0.09, L.rp(DARK), 5)
	V._team(bd, T, -0.5, 0.1, 0.45, 5.52)


## M-16 Harvester: salvage collector. It drives onto a battlefield after the fight, cuts wrecks apart and hauls the
## metal home. Front half: a wedge drive unit with no cab, a sensor band, and a toothed push blade that doubles as a
## shear. Middle: a knuckle-boom crane with a grapple claw (the arm of a scrap-yard loader) on a turntable. Rear half:
## an open armoured hopper that tips, shown part full of cut scrap. Six deep-tread hub-motor wheels, two axles under
## the load.
static func harvester(S: Array, T: Dictionary) -> void:
	for f: float in [-2.9, -1.1, 2.6]:
		for s: float in [-1.0, 1.0]:
			_twheel(S, T, f, s * 1.3, 0.75, 0.55, 12)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.0, 3.9, -1.05, 1.05, 0.7, 1.6, L.rp(MD), Vector3(0.3, 0.1, 0.0))                           # chassis
	# hopper
	L.bx(pt, T, -4.2, 0.5, -1.5, 1.5, 1.5, 1.7, L.rp(MD))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.2, 0.5, s * 1.5 - 0.1, s * 1.5 + 0.1, 1.7, 2.9, L.rp(MH), Vector3(0.0, 0.0, 0.0))
		for i in 5:
			L.bx(pt, T, -4.0 + i * 1.05, -3.85 + i * 1.05, s * 1.62 - 0.05, s * 1.62 + 0.05, 1.6, 2.95, L.rp(MP))  # ribs
		for i in 7:
			M.dline(pt, T, Vector3(-4.1 + i * 0.65, s * 1.68, 1.62), Vector3(-3.8 + i * 0.65, s * 1.68, 1.62), OCHRE, Vector3(0, s, 0))
	L.bx(pt, T, -4.3, -4.1, -1.5, 1.5, 1.7, 2.75, L.rp(MP))                                                 # tailgate
	L.bx(pt, T, 0.4, 0.6, -1.5, 1.5, 1.7, 3.1, L.rp(MH))                                                    # bulkhead
	L.rod(pt, T, Vector3(0.3, 0.0, 1.5), Vector3(-1.2, 0.0, 1.0), 0.1, L.rp(STEEL), 5)                      # tip ram
	# scrap load
	var sc := M.part(S, 2)
	var cols := [Color8(120, 84, 60), Color8(96, 98, 96), Color8(140, 110, 70), Color8(70, 74, 80), Color8(150, 150, 142)]
	var k := 0
	for f: float in [-3.6, -2.7, -1.8, -0.9, -0.1]:
		for r: float in [-0.9, 0.0, 0.9]:
			var h := 0.25 + 0.2 * float((k * 7) % 4)
			L.bx(sc, T, f - 0.4, f + 0.35, r - 0.4, r + 0.38, 1.7, 2.2 + h, L.rp(cols[k % 5]), Vector3(0.05 * (k % 3), 0.04 * (k % 2), 0.05))
			k += 1
	L.beam(sc, T, Vector3(-3.4, -0.6, 2.7), Vector3(-1.2, 0.5, 3.1), 0.12, 0.12, L.rp(Color8(96, 98, 96)))   # bent girder
	L.cylf(sc, T, -2.6, -1.4, 0.2, 3.0, L.rp(Color8(70, 74, 80)), 6, {}, -1.0, -0.5)                         # gun tube
	L.beam(sc, T, Vector3(-0.8, 0.9, 2.6), Vector3(-2.6, 0.2, 2.95), 0.5, 0.06, L.rp(Color8(120, 84, 60)))  # plate
	# drive unit
	var cb := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		M.prism(cb, T, [Vector3(0.6, s * 1.5, 1.5), Vector3(3.7, s * 1.5, 1.5), Vector3(4.3, s * 1.2, 1.9), Vector3(3.5, s * 1.2, 2.8),
			Vector3(0.6, s * 1.3, 3.0)], Vector3(0, -s * 1.3, 0), L.rp(MH))
		M.dpoly(cb, T, [Vector3(1.0, s * 1.5, 1.75), Vector3(2.6, s * 1.5, 1.75), Vector3(3.1, s * 1.32, 2.55), Vector3(1.1, s * 1.36, 2.7)], Color8(48, 52, 62), Vector3(0, s, 0.2))
		M.dline(cb, T, Vector3(1.1, s * 1.5, 1.9), Vector3(2.7, s * 1.5, 1.9), CYAN, Vector3(0, s, 0))
	M.dpoly(cb, T, [Vector3(4.2, -0.9, 2.0), Vector3(4.2, 0.9, 2.0), Vector3(3.7, 0.9, 2.6), Vector3(3.7, -0.9, 2.6)], Color8(18, 20, 26), Vector3(1, 0, 0.6))
	_eye(cb, T, Vector3(3.97, 0.0, 2.3), Vector3(1, 0, 0.6), 6)
	# push blade and shear
	L.rod(cb, T, Vector3(3.6, -0.9, 1.0), Vector3(4.7, -0.9, 0.8), 0.1, L.rp(STEEL_D), 5)
	L.rod(cb, T, Vector3(3.6, 0.9, 1.0), Vector3(4.7, 0.9, 0.8), 0.1, L.rp(STEEL_D), 5)
	L.bx(cb, T, 4.6, 4.9, -1.7, 1.7, 0.25, 1.45, L.rp(STEEL_D), Vector3(0.1, 0.0, 0.1))
	for i in 8:
		L.bx(cb, T, 4.9, 5.15, -1.6 + i * 0.44, -1.4 + i * 0.44, 0.25, 0.5, L.rp(STEEL))                    # teeth
	for i in 6:
		M.dline(cb, T, Vector3(4.91, -1.6 + i * 0.6, 1.3), Vector3(4.91, -1.3 + i * 0.6, 1.3), OCHRE, Vector3(1, 0, 0))
	# crane
	var arm := M.part(S, 3)
	L.cylz(arm, T, 1.6, 0.0, 2.95, 3.3, 0.55, L.rp(MD), 10)
	L.bx(arm, T, 1.2, 2.0, -0.35, 0.35, 3.3, 3.8, L.rp(MP))
	L.beam(arm, T, Vector3(1.6, 0.0, 3.7), Vector3(-0.4, -0.6, 5.6), 0.34, 0.4, L.rp(OCHRE))                 # main boom
	L.rod(arm, T, Vector3(1.9, 0.0, 3.6), Vector3(0.5, -0.4, 4.9), 0.08, L.rp(STEEL), 5)
	L.cylr(arm, T, -0.4, 5.6, -0.85, -0.35, 0.24, L.rp(MD), 8)
	L.beam(arm, T, Vector3(-0.4, -0.6, 5.6), Vector3(-2.2, -1.2, 4.6), 0.26, 0.3, L.rp(OCHRE))               # stick
	L.rod(arm, T, Vector3(-2.2, -1.2, 4.6), Vector3(-2.2, -1.2, 4.1), 0.06, L.rp(STEEL), 4)
	L.cylz(arm, T, -2.2, -1.2, 3.95, 4.15, 0.2, L.rp(MD), 6)
	for a: float in [0.0, 1.57, 3.14, 4.71]:
		L.rod(arm, T, Vector3(-2.2, -1.2, 4.0), Vector3(-2.2 + cos(a) * 0.5, -1.2 + sin(a) * 0.5, 3.75), 0.04, L.rp(STEEL_D), 4)
		L.rod(arm, T, Vector3(-2.2 + cos(a) * 0.5, -1.2 + sin(a) * 0.5, 3.75), Vector3(-2.2 + cos(a) * 0.25, -1.2 + sin(a) * 0.25, 3.35), 0.04, L.rp(STEEL_D), 4)
	L.bx(arm, T, -2.5, -1.9, -1.45, -0.95, 3.4, 3.7, L.rp(Color8(120, 84, 60)))                             # chunk in the grapple
	M.dpx(arm, T, Vector3(2.01, 0.0, 3.6), EYE, Vector3(1, 0, 0))
	L.rod(arm, T, Vector3(0.9, 1.2, 3.0), Vector3(0.8, 1.2, 4.8), 0.02, L.rp(STEEL), 3)


# ------------------------------------------------------------------ Modern Human
## AH-01 Sentinel: squad gun drone, 2.4 m across the rotors (drawn here at a quarter of that and scaled up). A flat wedge body,
## four folding arms with open two-blade propellers and a pointed motor cap, a light gun and its drum slung under
## the body, a camera in the nose and drop legs on the front arms.
static func sentinel(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	M.loft(pt, T, [[-0.2, V._ell(0.05, 0.02, 0.03, 6)], [-0.05, V._ell(0.08, 0.02, 0.045, 6)], [0.12, V._ell(0.07, 0.01, 0.04, 6)], [0.2, V._ell(0.03, 0.0, 0.02, 6)]], L.rp(HD))
	M.dpx(pt, T, Vector3(0.2, 0.0, 0.0), Color8(255, 80, 70), Vector3(1, 0, 0))
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var c := Vector3(sf * 0.17, sr * 0.24, 0.04)
			L.beam(pt, T, Vector3(sf * 0.06, sr * 0.06, 0.02), c, 0.035, 0.025, L.rp(HH))
			L.cylz(pt, T, c.x, c.y, 0.03, 0.09, 0.03, L.rp(DARK), 6, {}, 0.012)
			V._rotor(pt, T, c + Vector3(0, 0, 0.07), 0.13)
			if sf > 0.0:
				L.rod(pt, T, c + Vector3(0, sr * 0.04, 0.0), c + Vector3(0, sr * 0.05, -0.14), 0.01, L.rp(DARK), 3)
	L.bx(pt, T, -0.06, 0.06, -0.035, 0.035, -0.1, -0.03, L.rp(DARK))                                         # gun cradle
	L.cylf(pt, T, 0.06, 0.26, 0.016, -0.065, L.rp(DARK), 5)
	L.cylf(pt, T, 0.06, 0.2, 0.01, -0.095, L.rp(DARK), 4)
	L.cylz(pt, T, -0.04, 0.05, -0.12, -0.04, 0.04, L.rp(Color8(50, 52, 54)), 6)                              # drum
	V._team(pt, T, -0.1, 0.02, 0.04, 0.066)


## AH-02 Overlord: heavy gunship built the way a real one would be: a tiltrotor. A deep armoured fuselage with a
## glazed flight deck, a high wing with a big tilting proprotor on each tip (up to hover and land anywhere, forward
## to cruise), a twin-fin tail over a loading ramp, and wheeled gear in the sponsons. Weapons: a rotary cannon in a
## chin turret, a howitzer and two autocannon firing out of the left side as it circles (the AC-130's method), and
## missiles on stub pylons. A sensor ball under the nose and a refuelling probe.
static func overlord(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HH)
	M.loft(pt, T, [[-7.4, V._ell(0.3, 1.5, 0.3, 6)], [-4.6, V._ell(1.05, 0.9, 0.95, 6)], [-1.0, V._ell(1.45, 0.5, 1.3, 6)], [3.2, V._ell(1.45, 0.45, 1.25, 6)],
		[5.4, V._ell(1.1, 0.25, 0.9, 6)], [6.8, V._ell(0.35, -0.05, 0.3, 6)]], h)
	for s: float in [-1.0, 1.0]:
		L.glass(pt, T, Vector3(4.2, s * 0.08, 1.6), Vector3(5.5, s * 0.08, 1.12), Vector3(5.7, s * 0.75, 0.85), Vector3(4.3, s * 0.95, 1.3), Vector3(0.4, s * 0.3, 1))
		L.glass(pt, T, Vector3(4.3, s * 1.0, 1.25), Vector3(5.7, s * 0.8, 0.8), Vector3(5.8, s * 1.02, 0.35), Vector3(4.4, s * 1.3, 0.7), Vector3(0.2, s, 0.4))
		# sponson with gear and a stub pylon
		L.bx(pt, T, -2.4, 1.6, s * 1.3, s * 2.1, -0.85, 0.05, L.rp(HD), Vector3(0.4, 0.1, 0.1))
		_plate(pt, T, [Vector3(1.0, s * 2.0, -0.2), Vector3(-0.6, s * 2.0, -0.2), Vector3(-0.4, s * 3.6, -0.2), Vector3(0.6, s * 3.6, -0.2)], 0.14, L.rp(HP))
		for q: float in [2.5, 3.0, 3.5]:
			L.cylf(pt, T, -0.7, 1.0, 0.09, -0.48, L.rp(PALE), 5, {}, 0.03, s * q)                           # missiles
		# high wing, nacelle and proprotor
		_plate(pt, T, [Vector3(1.5, s * 0.6, 1.95), Vector3(-0.7, s * 0.6, 1.95), Vector3(-0.2, s * 6.6, 1.95), Vector3(1.1, s * 6.6, 1.95)], 0.26, L.rp(HP))
		L.cylz(pt, T, 0.45, s * 6.9, 1.2, 3.1, 0.6, L.rp(HD), 10, {}, 0.45)                                 # nacelle, tilted up
		L.cylz(pt, T, 0.45, s * 6.9, 3.1, 3.5, 0.3, L.rp(DARK), 8, {}, 0.12)                                # spinner
		L.cylr(pt, T, 0.45, 1.85, s * 6.3, s * 6.6, 0.4, L.rp(HP), 8)                                       # tilt collar
		M.dpoly(pt, T, [Vector3(1.06, s * 6.7, 1.5), Vector3(1.06, s * 7.1, 1.5), Vector3(1.06, s * 7.1, 2.0), Vector3(1.06, s * 6.7, 2.0)], Color8(18, 18, 22), Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(0.45, s * 6.9, 1.18), AMBER, Vector3(0, 0, -1))
		V._rotor3(pt, T, Vector3(0.45, s * 6.9, 3.4), 3.6, s * 0.4)
		# tail: tailplane and fin
		_plate(pt, T, [Vector3(-6.0, s * 0.2, 1.75), Vector3(-7.3, s * 0.2, 1.75), Vector3(-7.5, s * 2.5, 1.75), Vector3(-6.6, s * 2.5, 1.75)], 0.14, L.rp(HP))
		M.prism(pt, T, [Vector3(-6.5, s * 2.45, 1.2), Vector3(-7.6, s * 2.45, 1.2), Vector3(-8.1, s * 2.45, 3.1), Vector3(-7.4, s * 2.45, 3.1)], Vector3(0, s * 0.12, 0), h)
		for i in 5:
			M.dpx(pt, T, Vector3(2.6 - i * 0.9, s * 1.47, 0.9), Color8(40, 62, 74), Vector3(0, s, 0.2))     # cabin windows
	# left-side guns
	M.dpoly(pt, T, [Vector3(-2.6, 1.47, 0.0), Vector3(-0.9, 1.47, 0.0), Vector3(-0.9, 1.47, 1.0), Vector3(-2.6, 1.47, 1.0)], Color8(20, 22, 24), Vector3(0, 1, 0))
	L.cylr(pt, T, -1.75, 0.5, 1.4, 2.4, 0.26, L.rp(HD), 8)
	L.cylr(pt, T, -1.75, 0.5, 2.4, 4.2, 0.15, L.rp(DARK), 8)                                                # howitzer
	L.cylr(pt, T, -1.75, 0.5, 4.2, 4.5, 0.22, L.rp(HD), 8)
	for f: float in [1.9, 3.0]:
		M.dpoly(pt, T, [Vector3(f - 0.3, 1.47, 0.2), Vector3(f + 0.3, 1.47, 0.2), Vector3(f + 0.3, 1.47, 0.7), Vector3(f - 0.3, 1.47, 0.7)], Color8(20, 22, 24), Vector3(0, 1, 0))
		L.cylr(pt, T, f, 0.45, 1.4, 3.0, 0.08, L.rp(DARK), 6)                                               # autocannon
	# chin turret, sensor ball, probe
	L.cylz(pt, T, 4.4, 0.0, -1.15, -0.6, 0.45, L.rp(HD), 8)
	L.cylf(pt, T, 4.4, 6.6, 0.11, -0.95, L.rp(DARK), 6)
	L.ring(pt, T, 5.6, -0.95, 0.11, STEEL, 8)
	L.cylz(pt, T, 6.0, 0.0, -0.75, -0.35, 0.26, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(6.27, 0.0, -0.55), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(5.6, -0.9, 0.3), Vector3(8.2, -0.9, 0.2), 0.05, L.rp(STEEL_D), 4)
	# engines' exhaust on the wing root, aerials, ramp seam
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.6, 1.2, s * 0.5, s * 1.1, 1.95, 2.3, L.rp(HD), Vector3(0.3, 0.1, 0.1))
		M.dpx(pt, T, Vector3(-0.62, s * 0.8, 2.1), AMBER, Vector3(-1, 0, 0))
	L.rod(pt, T, Vector3(2.4, 0.0, 1.75), Vector3(2.2, 0.0, 2.5), 0.03, L.rp(STEEL), 3)
	M.dline(pt, T, Vector3(-4.6, -0.9, 0.3), Vector3(-4.6, 0.9, 0.3), HD, Vector3(-0.3, 0, -1))
	V._team(pt, T, -3.6, -2.4, 0.6, 1.72)
	for s: float in [-1.0, 1.0]:
		V._team(pt, T, 0.0, 0.9, 0.5, 1.96, s * 4.2)


## AH-03 Falcon: crewed air-superiority fighter in the F-22 line: trapezoid wings and tailplanes with matching edge
## angles, two outward-leaning fins, side intakes, two engines with flat nozzles, one pilot under a bubble canopy.
static func falcon(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HP)
	M.loft(pt, T, [[-6.2, V._ell(0.9, 0.2, 0.45)], [-2.0, V._ell(1.3, 0.2, 0.6)], [2.0, V._ell(1.0, 0.15, 0.6)], [5.2, V._ell(0.45, 0.05, 0.4)], [7.2, V._ell(0.04, 0.0, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(2.4, s * 1.0, 0.3), Vector3(-1.6, s * 4.9, 0.3), Vector3(-3.2, s * 4.9, 0.3), Vector3(-3.6, s * 1.0, 0.3)], 0.2, L.rp(HH))
		_plate(pt, T, [Vector3(-4.2, s * 1.0, 0.3), Vector3(-6.0, s * 3.2, 0.3), Vector3(-7.0, s * 3.2, 0.3), Vector3(-6.4, s * 1.0, 0.3)], 0.14, L.rp(HH))
		M.prism(pt, T, [Vector3(-3.4, s * 1.0, 0.6), Vector3(-5.6, s * 1.0, 0.6), Vector3(-6.4, s * 1.9, 2.5), Vector3(-5.4, s * 1.9, 2.5)], Vector3(0, s * 0.1, 0), h)
		M.dpoly(pt, T, [Vector3(2.6, s * 0.75, -0.2), Vector3(2.6, s * 1.25, -0.2), Vector3(2.6, s * 1.2, 0.35), Vector3(2.6, s * 0.8, 0.35)], Color8(22, 22, 24), Vector3(1, 0, 0))
		L.bx(pt, T, -6.8, -6.1, s * 0.5 - 0.35, s * 0.5 + 0.35, -0.05, 0.4, L.rp(DARK))
		M.dpx(pt, T, Vector3(-6.82, s * 0.5, 0.18), AMBER, Vector3(-1, 0, 0))
		V._team(pt, T, -2.4, -1.4, 0.4, 0.32, s * 3.4)
	M.loft(pt, T, [[2.6, V._ell(0.3, 0.6, 0.2)], [3.8, V._ell(0.42, 0.72, 0.36)], [5.0, V._ell(0.2, 0.5, 0.15)]], L.rp(GLASS), {"edge": false})


## AH-04 Tempest: crewed delta interceptor after the tailless deltas (Mirage line) and the big-delta shape shown for
## the GCAP fighter: one large cropped delta wing for speed and fuel, no tailplane, two wide-set V fins, two engines,
## a pilot. Bigger and smoother than the Machine's Raptor, and no foreplanes.
static func tempest(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HP)
	M.loft(pt, T, [[-6.6, V._ell(1.2, 0.2, 0.5)], [-2.0, V._ell(1.4, 0.2, 0.65)], [2.5, V._ell(0.9, 0.15, 0.6)], [5.6, V._ell(0.4, 0.05, 0.36)], [7.4, V._ell(0.04, 0.0, 0.04)]], h)
	for s: float in [-1.0, 1.0]:
		_plate(pt, T, [Vector3(4.0, s * 0.7, 0.3), Vector3(-4.6, s * 5.8, 0.3), Vector3(-6.2, s * 5.8, 0.3), Vector3(-6.4, s * 0.7, 0.3)], 0.22, L.rp(HH))
		M.dline(pt, T, Vector3(-5.3, s * 1.4, 0.32), Vector3(-5.2, s * 5.4, 0.32), HD, Vector3(0, 0, 1))
		M.prism(pt, T, [Vector3(-4.2, s * 1.5, 0.4), Vector3(-6.2, s * 1.5, 0.4), Vector3(-7.0, s * 3.0, 2.2), Vector3(-6.1, s * 3.0, 2.2)], Vector3(0, s * 0.1, 0), h)
		L.cylf(pt, T, -7.1, -6.5, 0.4, 0.2, L.rp(DARK), 8, {}, -1.0, s * 0.55)
		M.dpx(pt, T, Vector3(-7.12, s * 0.55, 0.2), AMBER, Vector3(-1, 0, 0))
		V._team(pt, T, -3.2, -2.0, 0.5, 0.32, s * 3.2)
	M.dpoly(pt, T, [Vector3(3.0, -0.5, -0.4), Vector3(3.0, 0.5, -0.4), Vector3(3.0, 0.4, -0.1), Vector3(3.0, -0.4, -0.1)], Color8(22, 22, 24), Vector3(1, 0, 0))
	M.loft(pt, T, [[3.0, V._ell(0.28, 0.6, 0.18)], [4.2, V._ell(0.4, 0.7, 0.34)], [5.4, V._ell(0.18, 0.48, 0.14)]], L.rp(GLASS), {"edge": false})


## AH-05 Panthera: hunting robot built as a big cat, after the owner's 08C picture: a crouched, long-bodied machine
## with a deep chest and narrow waist, a round drive unit at each shoulder and hip with an amber sensor in its hub,
## legs folded under it ready to spring, a broad flat head with ears and amber eyes, and a long segmented tail that
## arches up over its back for balance, with a sensor on the tip. Black body, bright steel plates.
static func panthera(S: Array, T: Dictionary) -> void:
	var BK := Color8(34, 36, 42)
	var SV := Color8(150, 156, 164)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		# hind leg: hip, stifle forward, hock back, paw
		var hip := Vector3(-0.62, s * 0.24, 0.74)
		var stf := Vector3(-0.3, s * 0.3, 0.4)
		var hock := Vector3(-0.78, s * 0.3, 0.22)
		var paw := Vector3(-0.62, s * 0.3, 0.05)
		L.beam(pt, T, hip, stf, 0.15, 0.2, L.rp(BK))
		L.beam(pt, T, stf, hock, 0.1, 0.11, L.rp(SV))
		L.beam(pt, T, hock, paw, 0.08, 0.09, L.rp(BK))
		L.bx(pt, T, paw.x - 0.08, paw.x + 0.2, paw.y - 0.07, paw.y + 0.07, 0.0, 0.08, L.rp(SV), Vector3(0.05, 0.0, 0.02))
		L.cylr(pt, T, stf.x, stf.z, stf.y - 0.07, stf.y + 0.07, 0.07, L.rp(SV), 6)
		# fore leg: shoulder, elbow back, wrist forward, paw reaching
		var shd := Vector3(0.5, s * 0.25, 0.64)
		var elb := Vector3(0.28, s * 0.3, 0.34)
		var wri := Vector3(0.66, s * 0.3, 0.14)
		var fp := Vector3(0.82, s * 0.3, 0.05)
		L.beam(pt, T, shd, elb, 0.14, 0.18, L.rp(BK))
		L.beam(pt, T, elb, wri, 0.09, 0.1, L.rp(SV))
		L.beam(pt, T, wri, fp, 0.08, 0.08, L.rp(BK))
		L.bx(pt, T, fp.x - 0.06, fp.x + 0.22, fp.y - 0.07, fp.y + 0.07, 0.0, 0.08, L.rp(SV), Vector3(0.05, 0.0, 0.02))
		L.cylr(pt, T, elb.x, elb.z, elb.y - 0.07, elb.y + 0.07, 0.07, L.rp(SV), 6)
	var bd := M.part(S, 2)
	M.loft(bd, T, [[-0.95, V._ell(0.12, 0.76, 0.12, 6)], [-0.6, V._ell(0.23, 0.76, 0.24, 6)], [-0.1, V._ell(0.16, 0.7, 0.17, 6)], [0.45, V._ell(0.25, 0.66, 0.27, 6)],
		[0.8, V._ell(0.17, 0.62, 0.17, 6)]], L.rp(BK))
	for i in 5:
		L.bx(bd, T, -0.5 + i * 0.2, -0.36 + i * 0.2, -0.07, 0.07, 0.9 - i * 0.012, 0.95 - i * 0.012, L.rp(SV))  # spine plates
	for s: float in [-1.0, 1.0]:
		for e: Array in [[-0.62, 0.74, 0.2], [0.5, 0.64, 0.21]]:
			var ff: float = e[0]
			var zz: float = e[1]
			var rr: float = e[2]
			L.cylr(bd, T, ff, zz, s * 0.2, s * 0.34, rr, L.rp(SV), 10)                                      # drive unit
			var pts: Array = []
			for k in 8:
				pts.append(Vector3(ff + cos(TAU * k / 8.0) * rr * 0.55, s * 0.345, zz + sin(TAU * k / 8.0) * rr * 0.55))
			M.dpoly(bd, T, pts, BK, Vector3(0, s, 0))
			M.dpx(bd, T, Vector3(ff, s * 0.35, zz), AMBER, Vector3(0, s, 0))
		M.dline(bd, T, Vector3(-0.4, s * 0.2, 0.74), Vector3(0.3, s * 0.24, 0.7), SV, Vector3(0, s, 0.3))
	# neck and head, carried low and forward
	M.loft(bd, T, [[0.75, V._ell(0.14, 0.62, 0.14, 6)], [1.0, V._ell(0.13, 0.55, 0.12, 6)]], L.rp(BK))
	var hd := M.part(S, 3)
	M.loft(hd, T, [[0.95, V._ell(0.17, 0.54, 0.15, 6)], [1.2, V._ell(0.17, 0.5, 0.13, 6)], [1.4, V._ell(0.1, 0.45, 0.08, 6)], [1.48, V._ell(0.06, 0.43, 0.05, 6)]], L.rp(SV))
	L.bx(hd, T, 1.2, 1.46, -0.07, 0.07, 0.34, 0.4, L.rp(BK))                                                # jaw
	for s: float in [-1.0, 1.0]:
		M.prism(hd, T, [Vector3(1.0, s * 0.1, 0.66), Vector3(1.1, s * 0.1, 0.66), Vector3(1.02, s * 0.17, 0.8)], Vector3(0, s * 0.03, 0), L.rp(BK))   # ear
		M.dline(hd, T, Vector3(1.27, s * 0.13, 0.54), Vector3(1.35, s * 0.1, 0.52), AMBER, Vector3(0.5, s, 0.6))
		M.dpx(hd, T, Vector3(1.32, s * 0.11, 0.53), HOT, Vector3(0.5, s, 0.6))
	# tail: segmented, arching up and back over the hips
	var tl := M.part(S, 2)
	var tp: Array = [Vector3(-0.95, 0, 0.8), Vector3(-1.3, 0, 0.98), Vector3(-1.62, 0, 1.25), Vector3(-1.82, 0, 1.58), Vector3(-1.86, 0, 1.92), Vector3(-1.7, 0, 2.18), Vector3(-1.45, 0, 2.26)]
	for i in tp.size() - 1:
		L.rod(tl, T, tp[i], tp[i + 1], 0.05 - i * 0.005, L.rp(SV if i % 2 == 0 else BK), 5)
	L.bx(tl, T, -1.5, -1.36, -0.03, 0.03, 2.2, 2.3, L.rp(BK))
	M.dpx(tl, T, Vector3(-1.35, 0.0, 2.25), AMBER, Vector3(1, 0, 0))


## AH-06 Bastion: squad gun robot, the low four-wheel machine of the owner's 09B picture. A flat armoured tub between
## four wide knobbly wheels on swing arms, angled guards over each wheel, a sensor ball in the middle, and two gun
## rails over the body: a machine gun on one and a grenade launcher on the other, fed from boxes at the back.
static func bastion(S: Array, T: Dictionary) -> void:
	for f: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			_twheel(S, T, f, s * 0.58, 0.3, 0.3, 10)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.85, 0.9, -0.36, 0.36, 0.2, 0.52, L.rp(HD), Vector3(0.2, 0.06, 0.05))                       # tub
	L.bx(pt, T, 0.6, 1.0, -0.3, 0.3, 0.22, 0.42, L.rp(Color8(50, 54, 54)), Vector3(0.15, 0.0, 0.06))          # nose plate
	for f: float in [-0.62, 0.62]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(f * 0.6, s * 0.34, 0.36), Vector3(f, s * 0.44, 0.3), 0.1, 0.1, L.rp(DARK))
			var sg := signf(f)
			M.prism(pt, T, [Vector3(f - 0.3, s * 0.42, 0.62), Vector3(f + 0.3, s * 0.42, 0.62), Vector3(f + sg * 0.46, s * 0.42, 0.4), Vector3(f + sg * 0.1, s * 0.42, 0.7)],
				Vector3(0, s * 0.3, 0), L.rp(HH))                                                           # wheel guard
	L.cylz(pt, T, 0.05, 0.0, 0.52, 0.6, 0.2, L.rp(DARK), 8)
	L.cylz(pt, T, 0.05, 0.0, 0.6, 0.82, 0.15, L.rp(Color8(44, 46, 48)), 10, {}, 0.09)                        # sensor ball
	_fdisc(pt, T, Vector3(0.2, 0.0, 0.7), 0.07, Color8(200, 60, 50), 6)
	var gn := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		L.rod(gn, T, Vector3(-0.45, s * 0.22, 0.52), Vector3(-0.4, s * 0.26, 0.82), 0.03, L.rp(DARK), 4)
		L.bx(gn, T, -0.7, 0.35, s * 0.27 - 0.07, s * 0.27 + 0.07, 0.8, 0.96, L.rp(HH), Vector3(0.05, 0.0, 0.03))  # gun rail
		if s > 0.0:
			L.cylf(gn, T, 0.35, 1.25, 0.03, 0.88, L.rp(DARK), 5, {}, -1.0, s * 0.27)                         # machine gun
			L.cylf(gn, T, 0.35, 0.8, 0.05, 0.88, L.rp(Color8(50, 52, 52)), 6, {}, -1.0, s * 0.27)
		else:
			L.cylf(gn, T, 0.35, 0.85, 0.07, 0.88, L.rp(DARK), 6, {}, -1.0, s * 0.27)                         # grenade launcher
		L.bx(gn, T, -0.85, -0.5, s * 0.27 - 0.12, s * 0.27 + 0.12, 0.56, 0.86, L.rp(Color8(86, 92, 76)))      # ammunition box
	L.rod(gn, T, Vector3(-0.8, 0.0, 0.52), Vector3(-0.86, 0.0, 1.5), 0.01, L.rp(STEEL), 3)
	V._team(gn, T, -0.3, 0.0, 0.1, 0.53)


## AH-07 Aegis: the human assault robot, modelled on the owner's second picture (2026-12-03, round 7) in the same
## stance: tall, feet wide apart, near leg a little forward, torso square, head turned along the rifle. Charcoal frame,
## grey armour slabs with light edges, orange lights. Parts, top to bottom: a small flat head (brow slab, camera
## block on its right, one orange eye on its left) on a thin cabled neck; a blocky chest with a three-slat lit vent
## and a mesh grille; big layered shoulder guards with a mesh top and a lit side panel over ringed shoulder drives;
## bulky plated forearms; a narrow waist of ribbed drives and orange cable; kit pouches and a case on the right hip;
## armoured thighs; ringed knee drives with a knee guard; shins that lean back under a tapering plate with a light
## strip; twin calf actuators; ankle drives; three-toed clawed feet with a heel spur. An aerial stands behind the
## right shoulder. The rifle is heavy and long: skeleton stock, deep receiver, box magazine, slotted hand guard, top
## rail, a red-lens optic and a slotted muzzle brake. fire = false carries it across the body at the low ready as in
## the picture; fire = true brings it up into the right shoulder to shoot the way a rifleman does.
static func aegis(S: Array, T: Dictionary, fire := false) -> void:
	var UN := Color8(28, 29, 33)          # charcoal frame
	var G0 := Color8(54, 56, 61)          # dark plate
	var G1 := Color8(98, 100, 105)        # armour slab
	var G2 := Color8(150, 152, 155)       # light edge plate
	var OR := Color8(255, 118, 36)        # lights
	var OD := Color8(196, 78, 24)         # cable
	var un: Array = L.rp(UN)
	var g0: Array = L.rp(G0)
	var g1: Array = L.rp(G1)
	var g2: Array = L.rp(G2)
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.17, 1.18)
		var knee := Vector3(0.1 + s * 0.09, s * 0.27, 0.7)
		var ank := Vector3(-0.03 + s * 0.12, s * 0.36, 0.2)
		_drive(pt, T, hip, s, 0.105, 0.085, UN, G0, OR)
		L.beam(pt, T, hip, knee, 0.12, 0.14, un)                                                             # thigh frame
		L.beam(pt, T, hip + Vector3(0.075, s * 0.02, -0.06), hip.lerp(knee, 0.6) + Vector3(0.085, s * 0.02, 0.0), 0.17, 0.05, g1)   # thigh slab, upper
		L.beam(pt, T, hip.lerp(knee, 0.58) + Vector3(0.085, s * 0.02, 0.0), knee + Vector3(0.075, s * 0.01, 0.12), 0.13, 0.05, g2)  # thigh slab, lower
		L.beam(pt, T, hip + Vector3(-0.01, s * 0.085, -0.1), knee + Vector3(0.0, s * 0.075, 0.14), 0.045, 0.13, g0)                 # thigh side plate
		_lit(pt, T, hip.lerp(knee, 0.45) + Vector3(0.0, s * 0.105, 0.0), Vector3(0.025, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, s, 0))
		M.dline(pt, T, hip + Vector3(-0.07, -s * 0.04, -0.06), knee + Vector3(-0.07, -s * 0.03, 0.1), OD)   # cable down the back of the thigh
		_drive(pt, T, knee, s, 0.09, 0.095, UN, G0, OR)
		M.prism(pt, T, [knee + Vector3(0.1, -0.085, 0.07), knee + Vector3(0.1, 0.085, 0.07), knee + Vector3(0.13, 0.07, -0.06),
			knee + Vector3(0.11, 0.0, -0.16), knee + Vector3(0.13, -0.07, -0.06)], Vector3(-0.04, 0, 0), g1)   # knee guard
		L.beam(pt, T, knee, ank, 0.085, 0.1, un)                                                             # shin frame
		L.beam(pt, T, knee + Vector3(0.075, 0, -0.14), knee.lerp(ank, 0.6) + Vector3(0.085, 0, 0.0), 0.15, 0.05, g1)               # shin plate, upper
		L.beam(pt, T, knee.lerp(ank, 0.58) + Vector3(0.085, 0, 0.0), ank + Vector3(0.08, 0, 0.07), 0.1, 0.05, g2)                  # shin plate, lower
		var sa := knee.lerp(ank, 0.42) + Vector3(0.115, 0, 0)
		var sb := knee.lerp(ank, 0.8) + Vector3(0.112, 0, 0)
		M.dpoly(pt, T, [sa + Vector3(0, -0.012, 0), sa + Vector3(0, 0.012, 0), sb + Vector3(0, 0.012, 0), sb + Vector3(0, -0.012, 0)], OR, Vector3(1, 0, 0))   # light strip
		for q: float in [0.3, 0.62]:
			L.cylr(pt, T, knee.lerp(ank, q).x - 0.08, knee.lerp(ank, q).z, knee.y - 0.04, knee.y + 0.04, 0.045, g0, 8)            # calf actuators
		L.rod(pt, T, knee + Vector3(-0.09, 0, -0.03), ank + Vector3(-0.07, 0, 0.05), 0.018, g0, 4)
		M.dline(pt, T, knee + Vector3(-0.05, s * 0.05, -0.1), ank + Vector3(-0.04, s * 0.05, 0.08), OD)
		_drive(pt, T, ank, s, 0.07, 0.085, UN, G0, OR)
		L.bx(pt, T, ank.x - 0.06, ank.x + 0.12, ank.y - 0.09, ank.y + 0.09, 0.07, 0.17, g1, Vector3(0.03, 0.02, 0.03))   # foot block
		for q: float in [-0.07, 0.0, 0.07]:
			var t0 := Vector3(ank.x + 0.1, ank.y + q, 0.11)
			var t1 := Vector3(ank.x + 0.2, ank.y + q * 1.25, 0.06)
			var t2 := Vector3(ank.x + 0.28, ank.y + q * 1.35, 0.025)
			L.beam(pt, T, t0, t1, 0.05, 0.07, g1)                                                           # toe, first joint
			L.beam(pt, T, t1, t2, 0.045, 0.045, g2)                                                             # toe, claw
			L.cylr(pt, T, t1.x, t1.z, t1.y - 0.03, t1.y + 0.03, 0.028, un, 6)
		L.beam(pt, T, Vector3(ank.x - 0.05, ank.y, 0.11), Vector3(ank.x - 0.2, ank.y, 0.03), 0.07, 0.06, g0)  # heel spur
	L.bx(pt, T, -0.1, 0.1, -0.13, 0.13, 1.1, 1.26, un)                                                       # pelvis
	L.bx(pt, T, 0.08, 0.15, -0.075, 0.075, 1.02, 1.22, g1, Vector3(0.02, 0.015, 0.04))                        # groin plate
	L.bx(pt, T, -0.16, -0.08, -0.1, 0.1, 1.08, 1.24, g0)                                                      # rear plate
	for q: float in [-0.11, 0.11]:
		M.dline(pt, T, Vector3(0.09, q, 1.08), Vector3(0.05, q * 1.6, 0.96), OD)
	L.bx(pt, T, -0.1, 0.03, 0.27, 0.35, 0.94, 1.12, g0, Vector3(0.01, 0.01, 0.01))                            # hip pouch
	L.bx(pt, T, 0.04, 0.16, 0.27, 0.34, 0.96, 1.1, g0, Vector3(0.01, 0.01, 0.01))                             # hip pouch
	M.dline(pt, T, Vector3(-0.035, 0.352, 0.94), Vector3(-0.035, 0.352, 1.12), UN, Vector3(0, 1, 0))
	M.dline(pt, T, Vector3(0.1, 0.342, 0.96), Vector3(0.1, 0.342, 1.1), UN, Vector3(0, 1, 0))
	L.bx(pt, T, -0.06, 0.07, 0.35, 0.41, 0.72, 0.95, un, Vector3(0.01, 0.0, 0.01))                            # long case on the thigh
	_lit(pt, T, Vector3(0.005, 0.412, 0.9), Vector3(0.03, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, 1, 0))
	var up := M.part(S, 2)
	for k in 4:
		L.cylz(up, T, 0.0, 0.0, 1.24 + k * 0.04, 1.28 + k * 0.04, 0.12 if k % 2 == 0 else 0.1, un if k % 2 == 0 else g0, 10)   # ribbed waist
	for q: float in [-0.09, 0.09]:
		M.dline(up, T, Vector3(0.1, q, 1.26), Vector3(0.12, q * 0.6, 1.4), OD, Vector3(1, 0, 0))
	L.bx(up, T, -0.15, 0.15, -0.24, 0.24, 1.4, 1.8, g0, Vector3(0.03, 0.03, 0.05))                            # chest block
	L.bx(up, T, 0.13, 0.215, -0.2, 0.2, 1.46, 1.76, g1, Vector3(0.03, 0.03, 0.04))                            # chest plate
	L.bx(up, T, 0.1, 0.19, -0.12, 0.12, 1.38, 1.47, g2, Vector3(0.02, 0.03, 0.0))                             # belly plate
	L.bx(up, T, 0.2, 0.235, 0.03, 0.17, 1.55, 1.71, un)                                                      # vent frame
	for k in 3:
		_lit(up, T, Vector3(0.237, 0.1, 1.675 - k * 0.045), Vector3(0, 0.055, 0), Vector3(0, 0, 0.012), OR, Vector3(1, 0, 0))   # lit slats
	_lit(up, T, Vector3(0.217, -0.085, 1.61), Vector3(0, 0.07, 0), Vector3(0, 0, 0.1), UN, Vector3(1, 0, 0))   # mesh grille
	for k in 5:
		for j in 3:
			M.dpx(up, T, Vector3(0.218, -0.135 + j * 0.05, 1.53 + k * 0.04), G0, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(up, T, -0.1, 0.12, s * 0.24 - 0.02, s * 0.24 + 0.02, 1.46, 1.74, g1)                             # rib plate
		_lit(up, T, Vector3(0.02, s * 0.262, 1.58), Vector3(0.05, 0, 0), Vector3(0, 0, 0.03), OR, Vector3(0, s, 0))
	L.bx(up, T, -0.27, -0.14, -0.19, 0.19, 1.44, 1.82, g0, Vector3(0.03, 0.02, 0.04))                         # power pack
	L.bx(up, T, -0.3, -0.27, -0.12, 0.12, 1.5, 1.74, un)
	for k in 4:
		M.dline(up, T, Vector3(-0.302, -0.1, 1.54 + k * 0.05), Vector3(-0.302, 0.1, 1.54 + k * 0.05), G1, Vector3(-1, 0, 0))
	L.bx(up, T, -0.24, -0.18, 0.1, 0.17, 1.82, 1.9, un)                                                      # aerial base
	L.rod(up, T, Vector3(-0.21, 0.135, 1.9), Vector3(-0.22, 0.135, 2.36), 0.012, un, 4)
	L.cylz(up, T, -0.22, 0.135, 2.36, 2.46, 0.022, g0, 5)
	L.bx(up, T, -0.09, 0.11, -0.13, 0.13, 1.8, 1.86, g1, Vector3(0.02, 0.02, 0.0))                            # collar
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.0, s * 0.35, 1.7)
		L.cylr(up, T, sh.x, sh.z, s * 0.24, s * 0.36, 0.1, un, 12)                                           # shoulder drive
		L.cylf(up, T, 0.08, 0.13, 0.085, 1.66, g0, 12, {}, -1.0, s * 0.33)                                   # ringed drive face
		L.cylf(up, T, 0.13, 0.15, 0.045, 1.66, un, 10, {}, -1.0, s * 0.33)
		M.prism(up, T, [Vector3(-0.13, s * 0.27, 1.9), Vector3(0.11, s * 0.27, 1.9), Vector3(0.15, s * 0.46, 1.86), Vector3(0.13, s * 0.52, 1.8),
			Vector3(-0.15, s * 0.52, 1.8), Vector3(-0.17, s * 0.46, 1.86)], Vector3(0, 0, -0.05), g1)           # guard, top slab
		_lit(up, T, Vector3(-0.02, s * 0.37, 1.885), Vector3(0.07, 0, 0), Vector3(0, s * 0.05, -0.012), UN, Vector3(0, 0, 1))   # mesh in the top slab
		M.prism(up, T, [Vector3(-0.15, s * 0.52, 1.8), Vector3(0.13, s * 0.52, 1.8), Vector3(0.15, s * 0.535, 1.66), Vector3(0.08, s * 0.52, 1.56),
			Vector3(-0.1, s * 0.52, 1.56), Vector3(-0.17, s * 0.535, 1.66)], Vector3(0, -s * 0.045, 0), g2)      # guard, side slab
		_lit(up, T, Vector3(-0.01, s * 0.54, 1.69), Vector3(0.05, 0, 0), Vector3(0, 0, 0.04), OR, Vector3(0, s, 0))   # lit panel
		M.dline(up, T, Vector3(-0.07, s * 0.538, 1.62), Vector3(0.05, s * 0.538, 1.62), OD, Vector3(0, s, 0))
		L.bx(up, T, 0.11, 0.15, s * 0.3, s * 0.48, 1.78, 1.87, g2, Vector3(0.03, 0.0, 0.03))                    # guard, front lip
	# rifle axis: stock end ga to muzzle gb
	var ga := Vector3(0.02, 0.27, 1.62) if fire else Vector3(0.1, 0.27, 1.44)
	var gb := Vector3(1.24, 0.21, 1.6) if fire else Vector3(0.78, -0.72, 1.22)
	var gd := gb - ga
	var gz := Vector3(0, 0, 1)
	var gs := gd.cross(gz).normalized()                                                                       # across the rifle
	var grip := ga + gd * 0.3 - gz * 0.1
	var fore := ga + gd * 0.64 - gz * 0.07
	var el_r := Vector3(0.02, 0.5, 1.4) if fire else Vector3(-0.06, 0.52, 1.38)
	var el_l := Vector3(0.36, -0.36, 1.42) if fire else Vector3(0.26, -0.5, 1.4)
	for e: Array in [[1.0, el_r, grip], [-1.0, el_l, fore]]:
		var s: float = e[0]
		var el: Vector3 = e[1]
		var hn: Vector3 = e[2]
		var sh := Vector3(0.0, s * 0.37, 1.68)
		L.beam(up, T, sh, el, 0.1, 0.11, un)                                                                  # upper arm
		L.beam(up, T, sh.lerp(el, 0.25) + Vector3(0, s * 0.05, 0), sh.lerp(el, 0.85) + Vector3(0, s * 0.05, 0), 0.05, 0.12, g1)   # upper arm plate
		_drive(up, T, el, s, 0.075, 0.07, UN, G0, OR)
		L.beam(up, T, el, el.lerp(hn, 0.82), 0.13, 0.14, g1)                                                  # forearm
		L.beam(up, T, el.lerp(hn, 0.15) + gz * 0.075, el.lerp(hn, 0.7) + gz * 0.075, 0.1, 0.03, g2)           # forearm top plate
		M.dline(up, T, el.lerp(hn, 0.3) + Vector3(0, s * 0.067, 0), el.lerp(hn, 0.7) + Vector3(0, s * 0.067, 0), UN, Vector3(0, s, 0))
		_lit(up, T, el.lerp(hn, 0.5) + Vector3(0, s * 0.068, 0.03), Vector3(0.02, 0, 0), Vector3(0, 0, 0.012), OR, Vector3(0, s, 0))
		L.beam(up, T, el.lerp(hn, 0.82), hn, 0.085, 0.09, un)                                                 # wrist
		L.bx(up, T, hn.x - 0.055, hn.x + 0.055, hn.y - 0.05, hn.y + 0.05, hn.z - 0.045, hn.z + 0.06, g0)       # hand
		for k in 3:
			M.dline(up, T, hn + Vector3(-0.03 + k * 0.03, s * 0.052, -0.04), hn + Vector3(-0.03 + k * 0.03, s * 0.052, 0.05), UN, Vector3(0, s, 0))   # fingers
	var gun := M.part(S, 3)
	L.beam(gun, T, ga + gz * 0.03, ga + gd * 0.19 + gz * 0.03, 0.05, 0.04, g1)                                # stock, top bar
	L.beam(gun, T, ga - gz * 0.07, ga + gd * 0.19 - gz * 0.04, 0.045, 0.035, g1)                              # stock, lower bar
	L.beam(gun, T, ga - gz * 0.02 - gd * 0.01, ga + gd * 0.02 - gz * 0.02, 0.06, 0.15, g0)                    # butt plate
	L.beam(gun, T, ga + gd * 0.19, ga + gd * 0.56, 0.08, 0.16, g0)                                            # receiver
	L.beam(gun, T, ga + gd * 0.22 + gz * 0.02, ga + gd * 0.52 + gz * 0.02, 0.086, 0.07, g1)                   # receiver side plate
	_lit(gun, T, ga + gd * 0.36 + gs * 0.045, gd * 0.05, gz * 0.012, OR, gs)
	_lit(gun, T, ga + gd * 0.36 - gs * 0.045, gd * 0.05, gz * 0.012, OR, -gs)
	L.beam(gun, T, ga + gd * 0.29 - gz * 0.07, ga + gd * 0.27 - gz * 0.2, 0.05, 0.06, un)                     # pistol grip
	L.beam(gun, T, ga + gd * 0.43 - gz * 0.07, ga + gd * 0.46 - gz * 0.32, 0.06, 0.11, g1)                    # magazine
	for k in 3:
		M.dline(gun, T, ga + gd * (0.415 + k * 0.012) - gz * (0.14 + k * 0.05) + gs * 0.032, ga + gd * (0.47 + k * 0.012) - gz * (0.14 + k * 0.05) + gs * 0.032, UN, gs)
	_lit(gun, T, ga + gd * 0.455 - gz * 0.3 + gs * 0.032, gd * 0.035, gz * 0.01, OR, gs)
	L.beam(gun, T, ga + gd * 0.56, ga + gd * 0.86, 0.07, 0.11, g2)                                            # hand guard
	for k in 5:
		_lit(gun, T, ga + gd * (0.6 + k * 0.055) + gs * 0.037, gd * 0.017, gz * 0.018, UN, gs)               # hand guard slots
		_lit(gun, T, ga + gd * (0.6 + k * 0.055) - gs * 0.037, gd * 0.017, gz * 0.018, UN, -gs)
	L.beam(gun, T, ga + gd * 0.2 + gz * 0.09, ga + gd * 0.86 + gz * 0.065, 0.035, 0.02, un)                   # top rail
	for k in 14:
		M.dpx(gun, T, ga + gd * (0.22 + k * 0.045) + gz * 0.095, G1)
	L.beam(gun, T, ga + gd * 0.3 + gz * 0.14, ga + gd * 0.5 + gz * 0.14, 0.07, 0.08, g0)                      # optic body
	L.rod(gun, T, ga + gd * 0.27 + gz * 0.14, ga + gd * 0.53 + gz * 0.14, 0.03, un, 8)
	_lit(gun, T, ga + gd * 0.532 + gz * 0.14, gs * 0.022, gz * 0.022, EYE, gd.normalized())                  # red lens
	L.rod(gun, T, ga + gd * 0.86, ga + gd * 0.97, 0.024, un, 6)                                               # barrel
	L.rod(gun, T, ga + gd * 0.62 - gz * 0.05, ga + gd * 0.9 - gz * 0.04, 0.014, g0, 4)                        # gas tube
	L.beam(gun, T, ga + gd * 0.955, ga + gd * 1.04, 0.065, 0.065, g0)                                         # muzzle brake
	for k in 3:
		_lit(gun, T, ga + gd * (0.975 + k * 0.022) + gs * 0.034, gd * 0.006, gz * 0.02, UN, gs)
	if fire:
		M.dpoly(gun, T, [ga + gd * 1.04 + gz * 0.03, ga + gd * 1.22, ga + gd * 1.04 - gz * 0.03], HOT, Vector3.ZERO)
		M.dpoly(gun, T, [ga + gd * 1.04 + gs * 0.09 + gz * 0.02, ga + gd * 1.12, ga + gd * 1.04 - gs * 0.09 + gz * 0.02], OR, Vector3.ZERO)
	var hd := M.part(S, 4)
	var Th := M.sub(T, Vector3(0.02, 0.0, 0.0), 0.0 if fire else -0.55)                                       # head turned along the rifle
	L.cylz(hd, Th, 0.0, 0.0, 1.84, 1.97, 0.045, un, 8)                                                        # neck
	for q: float in [-0.05, 0.05]:
		M.dline(hd, Th, Vector3(0.03, q, 1.86), Vector3(0.05, q * 1.4, 1.97), OD)
	L.bx(hd, Th, -0.11, 0.13, -0.15, 0.15, 1.96, 2.1, g0, Vector3(0.03, 0.02, 0.02))                          # head block
	L.bx(hd, Th, -0.13, 0.17, -0.165, 0.165, 2.1, 2.145, g1, Vector3(0.06, 0.03, 0.02))                       # brow slab
	L.bx(hd, Th, -0.14, -0.1, -0.1, 0.1, 1.99, 2.09, un)                                                     # rear vent
	L.bx(hd, Th, 0.1, 0.21, 0.035, 0.155, 1.985, 2.085, un, Vector3(0.01, 0.01, 0.01))                        # camera block
	_lit(hd, Th, Vector3(0.212, 0.095, 2.035), Vector3(0, 0.035, 0), Vector3(0, 0, 0.025), Color8(132, 140, 146), Vector3(1, 0, 0))
	_lit(hd, Th, Vector3(0.213, 0.095, 2.035), Vector3(0, 0.012, 0), Vector3(0, 0, 0.012), UN, Vector3(1, 0, 0))
	L.cylf(hd, Th, 0.1, 0.19, 0.055, 2.03, g0, 10, {}, -1.0, -0.085)                                         # eye barrel
	L.cylf(hd, Th, 0.19, 0.2, 0.038, 2.03, L.rp(OR), 8, {}, -1.0, -0.085)                                     # orange eye
	_lit(hd, Th, Vector3(0.202, -0.085, 2.03), Vector3(0, 0.014, 0), Vector3(0, 0, 0.014), HOT, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(hd, Th, -0.06, 0.06, s * 0.15, s * 0.175, 1.99, 2.08, g1)                                        # ear plate
		_lit(hd, Th, Vector3(0.0, s * 0.177, 2.035), Vector3(0.025, 0, 0), Vector3(0, 0, 0.01), OR, Vector3(0, s, 0))


## AH-08 Mule: squad cargo robot after the Army's S-MET (an eight-wheel robot that follows a rifle squad carrying
## 1,000 lb of its kit). A flat deck with tie-down rails, strapped cases and water cans, a stretcher rack down one
## side, a follow-me lamp and a whip aerial.
static func mule_rover(S: Array, T: Dictionary) -> void:
	for f: float in [-1.05, -0.35, 0.35, 1.05]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.68, 0.3, 0.28)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.45, 1.5, -0.5, 0.5, 0.28, 0.7, L.rp(HH), Vector3(0.2, 0.1, 0.03))
	L.bx(pt, T, -1.5, 1.5, -0.82, 0.82, 0.7, 0.78, L.rp(HD))
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.45, 0.0, 1.45]:
			L.rod(pt, T, Vector3(f, s * 0.8, 0.78), Vector3(f, s * 0.8, 1.15), 0.025, L.rp(STEEL_D), 3)
		L.rod(pt, T, Vector3(-1.45, s * 0.8, 1.15), Vector3(1.45, s * 0.8, 1.15), 0.025, L.rp(STEEL_D), 3)
	L.bx(pt, T, -1.3, -0.3, -0.6, 0.3, 0.78, 1.3, L.rp(HD))
	L.bx(pt, T, -0.2, 0.6, -0.6, 0.1, 0.78, 1.15, L.rp(WOOD))
	L.bx(pt, T, -1.1, -0.4, -0.5, 0.2, 1.3, 1.6, L.rp(OCHRE))
	M.dline(pt, T, Vector3(-0.8, -0.6, 0.78), Vector3(-0.8, -0.6, 1.3), DARK)
	for i in 3:
		L.bx(pt, T, 0.7 + i * 0.24, 0.9 + i * 0.24, -0.6, -0.25, 0.78, 1.2, L.rp(Color8(96, 104, 84)))
	L.cylf(pt, T, -1.3, 0.9, 0.11, 0.92, L.rp(Color8(110, 116, 96)), 6, {}, -1.0, 0.55)      # rolled stretcher
	M.dpoly(pt, T, [Vector3(-0.4, 0.83, 0.36), Vector3(0.4, 0.83, 0.36), Vector3(0.4, 0.83, 0.62), Vector3(-0.4, 0.83, 0.62)], TEAMG, Vector3(0, 1, 0), true)
	L.rod(pt, T, Vector3(1.4, 0.0, 0.78), Vector3(1.4, 0.0, 1.35), 0.03, L.rp(HD), 3)
	M.dpx(pt, T, Vector3(1.4, 0.0, 1.42), AMBER)
	M.dpx(pt, T, Vector3(1.52, 0.0, 0.55), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(-1.4, -0.7, 0.78), Vector3(-1.45, -0.7, 2.2), 0.012, L.rp(STEEL), 3)


## AH-09 Lifeline: casualty-evacuation aircraft, the layout of the owner's 14A picture. A long white fuselage with
## red flanks and tail, a glazed roof over the treatment bay, and four big shrouded lift fans: two on swept arms
## beside the nose and two on a wing at the tail. The shrouds keep the blades away from the stretcher party; the
## rear door drops as a ramp. Red cross on each side and the roof.
static func lifeline(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var wh: Array = L.rp(WHITE)
	M.loft(pt, T, [[-5.2, V._ell(0.35, 0.55, 0.3, 6)], [-3.0, V._ell(0.95, 0.4, 0.62, 6)], [1.0, V._ell(1.1, 0.35, 0.7, 6)], [3.6, V._ell(0.9, 0.2, 0.55, 6)],
		[5.2, V._ell(0.35, 0.0, 0.22, 6)]], wh)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-4.6, s * 0.62, 0.2), Vector3(0.6, s * 1.06, 0.0), Vector3(1.6, s * 1.08, 0.3), Vector3(-0.6, s * 1.08, 0.55), Vector3(-4.2, s * 0.7, 0.6)],
			RED, Vector3(0, s, -0.2))                                                                       # red flank
		M.dpoly(pt, T, [Vector3(1.9, s * 1.06, 0.3), Vector3(2.3, s * 1.03, 0.3), Vector3(2.3, s * 1.03, 0.7), Vector3(1.9, s * 1.06, 0.7)], WHITE, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(1.95, s * 1.07, 0.5), Vector3(2.25, s * 1.04, 0.5), RED, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(2.1, s * 1.06, 0.36), Vector3(2.1, s * 1.06, 0.64), RED, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(-2.6, s * 0.15, 1.02), Vector3(2.6, s * 0.15, 1.0), Vector3(2.8, s * 0.7, 0.86), Vector3(-2.4, s * 0.7, 0.9)], Color8(96, 190, 200), Vector3(0, s * 0.3, 1))   # glazed roof
		M.dline(pt, T, Vector3(-2.6, s * 0.15, 1.03), Vector3(2.6, s * 0.15, 1.01), CYAN, Vector3(0, 0, 1))
		# front fan on a swept arm
		_plate(pt, T, [Vector3(3.4, s * 0.8, 0.5), Vector3(2.2, s * 0.9, 0.5), Vector3(2.6, s * 2.4, 0.5), Vector3(4.0, s * 2.2, 0.5)], 0.22, L.rp(Color8(190, 192, 186)))
		# rear fan on the tail wing
		_plate(pt, T, [Vector3(-2.6, s * 0.8, 0.7), Vector3(-4.4, s * 0.6, 0.7), Vector3(-5.0, s * 2.3, 0.7), Vector3(-3.4, s * 2.6, 0.7)], 0.22, L.rp(Color8(190, 192, 186)))
		for e: Array in [[3.3, 3.3, 0.5, 1.3], [-4.3, 3.5, 0.7, 1.45]]:
			var ff: float = e[0]
			var ry: float = float(e[1]) * s
			var zz: float = e[2]
			var rr: float = e[3]
			L.cylz(pt, T, ff, ry, zz - 0.3, zz + 0.12, rr, L.rp(Color8(60, 62, 66)), 14)                    # fan shroud
			L.cylz(pt, T, ff, ry, zz + 0.12, zz + 0.2, rr, wh, 14, {}, rr * 0.9)
			V._circle(pt, T, Vector3(ff, ry, zz + 0.205), rr * 0.86, Color8(20, 22, 26), 14)
			V._rotor(pt, T, Vector3(ff, ry, zz + 0.21), rr * 0.84, ff)
			L.cylz(pt, T, ff, ry, zz + 0.2, zz + 0.3, rr * 0.22, L.rp(Color8(60, 62, 66)), 8)
			M.dline(pt, T, Vector3(ff + rr * 0.7, ry + s * rr * 0.72, zz + 0.0), Vector3(ff - rr * 0.7, ry + s * rr * 0.72, zz + 0.0), CYAN, Vector3(0, s, 0))
	M.prism(pt, T, [Vector3(-3.0, 0.0, 0.95), Vector3(-4.6, 0.0, 0.8), Vector3(-5.4, 0.0, 2.3), Vector3(-4.7, 0.0, 2.3)], Vector3(0, 0.12, 0), L.rp(RED))   # tail fin
	M.prism(pt, T, [Vector3(-3.0, -0.12, 0.95), Vector3(-4.6, -0.12, 0.8), Vector3(-5.4, -0.12, 2.3), Vector3(-4.7, -0.12, 2.3)], Vector3(0, 0.12, 0), L.rp(RED))
	M.dpoly(pt, T, [Vector3(-0.6, -0.12, 1.04), Vector3(0.6, -0.12, 1.04), Vector3(0.6, 0.12, 1.04), Vector3(-0.6, 0.12, 1.04)], RED, Vector3(0, 0, 1))      # roof cross
	M.dpoly(pt, T, [Vector3(-0.12, -0.5, 1.04), Vector3(0.12, -0.5, 1.04), Vector3(0.12, 0.5, 1.04), Vector3(-0.12, 0.5, 1.04)], RED, Vector3(0, 0, 1))
	L.glass(pt, T, Vector3(3.7, -0.5, 0.74), Vector3(3.7, 0.5, 0.74), Vector3(4.8, 0.3, 0.3), Vector3(4.8, -0.3, 0.3), Vector3(1, 0, 1))
	L.cylz(pt, T, 4.2, 0.0, -0.45, -0.2, 0.2, L.rp(DARK), 8)                                                # sensor ball
	L.beam(pt, T, Vector3(-5.0, 0.0, 0.3), Vector3(-6.2, 0.0, -0.5), 1.3, 0.1, L.rp(Color8(190, 192, 186)))  # ramp down
	V._team(pt, T, 1.2, 2.2, 0.3, 1.02)


## AH-10 Guardian: hand-carried shield projector, the faceted ball of the owner's 15B picture. No rotors: a soldier
## carries it in two hands, sets it down or throws it, and it rights itself on three stub feet. Twelve armoured
## panels with emitter plates behind them and an amber sensor that finds the threat side.
static func guardian(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var wh: Array = L.rp(WHITE)
	L.cylz(pt, T, 0.0, 0.0, 0.03, 0.1, 0.07, wh, 5, {}, 0.145)
	L.cylz(pt, T, 0.0, 0.0, 0.1, 0.22, 0.15, wh, 10)
	L.cylz(pt, T, 0.0, 0.0, 0.22, 0.3, 0.145, wh, 5, {}, 0.07)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var b := TAU * 0.035
		var col: Color = AMBER if k == 9 else Color8(44, 48, 54)
		M.dpoly(pt, T, [Vector3(cos(a - b) * 0.152, sin(a - b) * 0.152, 0.115), Vector3(cos(a + b) * 0.152, sin(a + b) * 0.152, 0.115),
			Vector3(cos(a + b) * 0.152, sin(a + b) * 0.152, 0.205), Vector3(cos(a - b) * 0.152, sin(a - b) * 0.152, 0.205)], col, Vector3(cos(a), sin(a), 0))
	var top: Array = []
	for k in 5:
		top.append(Vector3(cos(TAU * k / 5.0) * 0.06, sin(TAU * k / 5.0) * 0.06, 0.302))
	M.dpoly(pt, T, top, Color8(44, 48, 54), Vector3(0, 0, 1))
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		M.dline(pt, T, Vector3(cos(a) * 0.14, sin(a) * 0.14, 0.225), Vector3(cos(a) * 0.075, sin(a) * 0.075, 0.298), RED, Vector3(cos(a), sin(a), 1))
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		L.rod(pt, T, Vector3(cos(a) * 0.06, sin(a) * 0.06, 0.05), Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.0), 0.012, L.rp(DARK), 3)


## Filled circle facing forward at c (intakes, lenses, nozzles).
static func _fdisc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 10, back := false) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(0, cos(TAU * i / n), sin(TAU * i / n)) * r)
	M.dpoly(pt, T, pts, col, Vector3(-1.0 if back else 1.0, 0, 0))


## Builds fn, scales it k times about the ground point and moves it by off (world metres: forward, right, up).
static func _place(fn: Callable, S: Array, T: Dictionary, k: float, off: Vector3) -> void:
	var S2: Array = []
	fn.call(S2, T)
	for p in S2:
		p.sum = p.sum * k + off * float(p.n)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k + off
			fc.w = w
			fc.c = fc.c * k + off
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k + off
			if d.has("b"):
				d.b = d.b * k + off
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k + off
				d.w = dw
		S.append(p)


## A small unit drawn twice: enlarged kd times in the middle of the cell so the design can be read, and at true
## size (ts = scale of the model to real metres) on the right, where the sheet stands the soldier beside it.
static func _dual(fn: Callable, S: Array, T: Dictionary, ts: float, kd: float, d: float, alt := 0.0, alt_d := 0.0) -> void:
	_place(fn, S, T, ts * kd, Vector3(0, 0, alt_d))
	_place(fn, S, T, ts, Vector3(d, -d, alt))


## Off-road wheel: tyre and hub with raised tread lugs round the rim.
static func _twheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, lugs := 12) -> void:
	L.wheel(S, T, f, r, wr, ww)
	var pt := M.part(S, 0)
	var lg: Array = L.rp(Color8(66, 66, 62))
	for i in lugs:
		var a := TAU * i / lugs
		var c := Vector3(f + cos(a) * wr, r, wr + sin(a) * wr)
		var e := wr * 0.11
		L.bx(pt, T, c.x - e, c.x + e, r - ww * 0.5 - 0.02, r + ww * 0.5 + 0.02, c.z - e, c.z + e, lg, Vector3.ZERO, {"edge": false})


## Heavy industrial combat humanoid, the build of the owner's 11C picture: a small sensor head tucked under a flat
## armoured hood, big drum joints at the shoulders, a deep chest, a narrow exposed waist, open-frame legs with
## plate over thigh and shin, and a long rifle carried across the body in both hands. pal: [frame, dark, plate,
## hood, drum, rifle, eye].
static func _humanoid(S: Array, T: Dictionary, pal: Array, machine: bool) -> void:
	var fr: Array = L.rp(pal[0])
	var dk: Array = L.rp(pal[1])
	var pl: Array = L.rp(pal[2])
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.2, 1.02)
		var knee := Vector3(0.1, s * 0.22, 0.56)
		var ank := Vector3(-0.04, s * 0.22, 0.12)
		L.bx(pt, T, -0.16, 0.26, s * 0.22 - 0.1, s * 0.22 + 0.1, 0.0, 0.12, dk, Vector3(0.06, 0.0, 0.03))      # foot
		L.bx(pt, T, 0.2, 0.32, s * 0.22 - 0.08, s * 0.22 + 0.08, 0.0, 0.07, dk)                             # toe
		L.beam(pt, T, ank, knee, 0.12, 0.14, dk)                                                            # shin frame
		L.rod(pt, T, ank + Vector3(-0.1, 0, 0.02), knee + Vector3(-0.12, 0, -0.04), 0.03, L.rp(STEEL_D), 4) # calf strut
		L.bx(pt, T, 0.06, 0.16, s * 0.22 - 0.1, s * 0.22 + 0.1, 0.16, 0.5, pl, Vector3(0.0, 0.02, 0.04))     # shin plate
		L.cylr(pt, T, knee.x, knee.z, s * 0.22 - 0.12, s * 0.22 + 0.12, 0.09, fr, 8)                        # knee joint
		L.beam(pt, T, knee, hip, 0.16, 0.18, dk)                                                            # thigh frame
		L.bx(pt, T, -0.1, 0.14, s * 0.34 - 0.03, s * 0.34 + 0.03, 0.62, 1.0, pl, Vector3(0.02, 0.0, 0.03))    # thigh plate
		L.bx(pt, T, 0.07, 0.15, s * 0.2 - 0.09, s * 0.2 + 0.09, 0.66, 0.94, fr)
		L.cylr(pt, T, 0.0, 1.02, s * 0.2 - 0.13, s * 0.2 + 0.13, 0.11, fr, 8)                               # hip joint
	L.bx(pt, T, -0.14, 0.16, -0.08, 0.08, 0.3, 0.36, dk)
	L.bx(pt, T, -0.2, -0.06, 0.3, 0.42, 0.7, 0.98, dk)                                                      # thigh pouch
	L.bx(pt, T, -0.15, 0.17, -0.24, 0.24, 0.98, 1.16, dk, Vector3(0.02, 0.03, 0.0))                          # pelvis
	L.bx(pt, T, 0.17, 0.2, -0.1, 0.1, 0.96, 1.14, pl)                                                       # groin plate
	L.cylz(pt, T, 0.0, 0.0, 1.16, 1.3, 0.13, L.rp(STEEL_D), 8)                                              # waist
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.05, s * 0.17, 1.16), Vector3(-0.02, s * 0.2, 1.32), 0.025, L.rp(STEEL), 4)   # waist struts
	var up := M.part(S, 2)
	L.bx(up, T, -0.2, 0.24, -0.3, 0.3, 1.3, 1.78, fr, Vector3(0.04, 0.03, 0.03))                             # chest
	L.bx(up, T, 0.24, 0.28, -0.22, 0.22, 1.4, 1.72, pl, Vector3(0.0, 0.03, 0.03))                            # chest plate
	M.dline(up, T, Vector3(0.29, -0.18, 1.5), Vector3(0.29, 0.18, 1.5), pal[1], Vector3(1, 0, 0))
	M.dline(up, T, Vector3(0.29, 0.0, 1.42), Vector3(0.29, 0.0, 1.7), pal[1], Vector3(1, 0, 0))
	L.bx(up, T, -0.42, -0.2, -0.24, 0.24, 1.26, 1.8, dk, Vector3(0.03, 0.02, 0.03))                          # power pack
	for i in 3:
		M.dline(up, T, Vector3(-0.43, -0.16, 1.4 + i * 0.12), Vector3(-0.43, 0.16, 1.4 + i * 0.12), pal[2], Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.cylr(up, T, 0.0, 1.66, s * 0.3, s * 0.58, 0.17, L.rp(pal[4]), 10)                                 # shoulder drum
		M.dpoly(up, T, [Vector3(-0.05, s * 0.36, 1.84), Vector3(0.07, s * 0.36, 1.84), Vector3(0.07, s * 0.52, 1.84), Vector3(-0.05, s * 0.52, 1.84)],
			OCHRE if s > 0.0 else pal[1], Vector3(0, 0, 1))
		M.dline(up, T, Vector3(0.18, s * 0.34, 1.66), Vector3(0.18, s * 0.56, 1.66), pal[1], Vector3(1, 0, 0))
	# left arm reaches across to hold the fore-end
	L.beam(up, T, Vector3(0.0, 0.5, 1.56), Vector3(0.2, 0.46, 1.22), 0.13, 0.15, dk)
	L.cylr(up, T, 0.2, 1.22, 0.38, 0.54, 0.08, fr, 8)
	L.beam(up, T, Vector3(0.2, 0.46, 1.22), Vector3(0.82, -0.12, 1.2), 0.12, 0.13, fr)
	L.bx(up, T, 0.3, 0.6, 0.2, 0.3, 1.26, 1.34, pl)
	# right arm on the rifle grip, left hand under the fore-end is implied by the carry angle
	L.beam(up, T, Vector3(0.0, -0.5, 1.56), Vector3(0.14, -0.46, 1.2), 0.13, 0.15, dk)
	L.cylr(up, T, 0.14, 1.2, -0.56, -0.38, 0.08, fr, 8)
	L.beam(up, T, Vector3(0.14, -0.46, 1.2), Vector3(0.42, -0.32, 1.2), 0.12, 0.13, fr)
	var gun := M.part(S, 3)
	var gr: Array = L.rp(pal[5])
	L.bx(gun, T, 0.16, 0.8, -0.3, -0.18, 1.14, 1.36, gr, Vector3(0.04, 0.0, 0.03))                          # receiver
	L.bx(gun, T, 0.8, 1.05, -0.28, -0.2, 1.2, 1.32, gr)                                                     # fore-end
	L.cylf(gun, T, 1.05, 1.45, 0.03, 1.27, L.rp(DARK), 5, {}, -1.0, -0.24)                                  # barrel
	L.bx(gun, T, -0.12, 0.16, -0.29, -0.19, 1.2, 1.38, L.rp(DARK))                                          # stock
	L.bx(gun, T, 0.42, 0.56, -0.28, -0.2, 0.92, 1.14, L.rp(DARK))                                           # magazine
	L.bx(gun, T, 0.3, 0.6, -0.27, -0.21, 1.36, 1.44, L.rp(DARK))                                            # sight
	M.dline(gun, T, Vector3(0.2, -0.305, 1.25), Vector3(0.78, -0.305, 1.25), pal[1], Vector3(0, -1, 0))
	# head: sensor pod under a flat hood
	var hd := M.part(S, 4)
	L.bx(hd, T, -0.2, -0.02, -0.16, 0.16, 1.78, 2.0, dk)                                                    # neck block
	L.cylz(hd, T, 0.08, 0.0, 1.8, 1.96, 0.1, dk, 8)
	_fdisc(hd, T, Vector3(0.185, 0.0, 1.88), 0.07, Color8(22, 24, 28), 8)
	_fdisc(hd, T, Vector3(0.19, 0.0, 1.88), 0.04, pal[6], 6)
	L.bx(hd, T, -0.24, 0.3, -0.25, 0.25, 1.98, 2.07, L.rp(pal[3]), Vector3(0.1, 0.05, 0.04))                 # hood
	M.dline(hd, T, Vector3(-0.1, -0.2, 2.08), Vector3(-0.1, 0.2, 2.08), pal[1], Vector3(0, 0, 1))
	L.bx(hd, T, -0.16, 0.0, 0.26, 0.4, 1.86, 2.04, dk)                                                      # shoulder sensor box
	M.dpx(hd, T, Vector3(0.01, 0.33, 1.95), pal[6], Vector3(1, 0, 0))
	if machine:
		L.rod(hd, T, Vector3(-0.2, -0.2, 2.0), Vector3(-0.26, -0.2, 2.5), 0.012, L.rp(STEEL), 3)
		M.dline(up, T, Vector3(0.29, -0.2, 1.36), Vector3(0.29, 0.2, 1.36), CYAN, Vector3(1, 0, 0))
		L.bx(up, T, -0.3, 0.1, 0.34, 0.5, 1.84, 2.0, L.rp(DARK))                                            # shoulder launcher
		for q in 2:
			_fdisc(up, T, Vector3(0.11, 0.38 + q * 0.08, 1.92), 0.03, Color8(14, 14, 18), 5)
	else:
		M.dpx(hd, T, Vector3(0.3, -0.18, 2.0), HOT, Vector3(1, 0, 0))
		V._team(hd, T, -0.14, 0.14, 0.14, 2.075)


## The Guardian in use, at true size: the ball on the ground in front of a standing soldier (a plain stand-in
## figure, 1.8 m), and the field it throws: one curved wall in front of the soldier, 2.2 m high and about 2 m
## across, wrapping a little round each side. It covers the front only; flanks and back are open.
static func guardian_field(S: Array, T: Dictionary) -> void:
	guardian(S, T)
	var mn := M.part(S, 1)
	var sd: Array = L.rp(Color8(104, 112, 84))
	for s: float in [-1.0, 1.0]:
		L.bx(mn, T, -0.67, -0.53, 0.5 + s * 0.1 - 0.07, 0.5 + s * 0.1 + 0.07, 0.0, 0.9, L.rp(Color8(78, 84, 66)))
		L.bx(mn, T, -0.66, -0.54, 0.5 + s * 0.26 - 0.05, 0.5 + s * 0.26 + 0.05, 0.85, 1.45, sd)
	L.bx(mn, T, -0.7, -0.5, 0.32, 0.68, 0.9, 1.5, sd)
	L.cylz(mn, T, -0.6, 0.5, 1.52, 1.8, 0.12, L.rp(Color8(92, 98, 76)), 8)
	var fd := M.part(S, 5)
	var n := 10
	var m := 4
	var R := 1.15
	for i in m:
		var z0 := 2.2 * i / m
		var z1 := 2.2 * (i + 1) / m
		for k in n:
			var a := -1.05 + 2.1 * k / n
			var b := -1.05 + 2.1 * (k + 1) / n
			var p0 := Vector3(cos(a) * R - 0.55, sin(a) * R + 0.5, z0)
			var p1 := Vector3(cos(b) * R - 0.55, sin(b) * R + 0.5, z0)
			var p2 := Vector3(cos(b) * R - 0.55, sin(b) * R + 0.5, z1)
			var p3 := Vector3(cos(a) * R - 0.55, sin(a) * R + 0.5, z1)
			M.dpoly(fd, T, [p0, p1, p2, p3], Color(0.47, 0.86, 1.0, 0.2))
			if i == 0:
				M.dline(fd, T, p0, p1, Color(0.6, 0.9, 1.0, 0.5))
			if i == m - 1:
				M.dline(fd, T, p3, p2, Color(0.6, 0.9, 1.0, 0.7))
			if k == 0:
				M.dline(fd, T, p0, p3, Color(0.6, 0.9, 1.0, 0.6))
			if k == n - 1:
				M.dline(fd, T, p1, p2, Color(0.6, 0.9, 1.0, 0.6))


## Lit or painted rectangle: centre c, half-extent vectors hu and hv, facing nl.
static func _lit(pt: Dictionary, T: Dictionary, c: Vector3, hu: Vector3, hv: Vector3, col: Color, nl: Vector3) -> void:
	M.dpoly(pt, T, [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv], col, nl)


## Round joint drive lying across the body (axis along r): dark drum, lighter hub cap on the outer side s, lit centre.
static func _drive(pt: Dictionary, T: Dictionary, c: Vector3, s: float, rad: float, hw: float, drum: Color, hub: Color, lamp: Color) -> void:
	L.cylr(pt, T, c.x, c.z, c.y - hw, c.y + hw, rad, L.rp(drum), 12)
	L.cylr(pt, T, c.x, c.z, c.y + s * hw, c.y + s * (hw + 0.025), rad * 0.62, L.rp(hub), 10)
	_lit(pt, T, c + Vector3(0, s * (hw + 0.027), 0), Vector3(rad * 0.2, 0, 0), Vector3(0, 0, rad * 0.2), lamp, Vector3(0, s, 0))


## AH-07 Aegis with the rifle in the shoulder, firing.
static func aegis_fire(S: Array, T: Dictionary) -> void:
	aegis(S, T, true)


## AH-07 at game size, 1.93 m (half a head taller than a soldier). The detailed model turns to noise at 19 pixels,
## so this is the same robot built from a few big parts with strong contrast, the way the game's soldiers are
## drawn: dark frame, light grey head, shoulder guards, shin plates and feet, one orange eye, an orange chest vent,
## an orange strip down each shin and a light rifle with a dark muzzle. Same stance and the same two rifle poses.
static func aegis_small(S: Array, T: Dictionary, fire := false) -> void:
	var un: Array = L.rp(Color8(34, 35, 40))
	var g0: Array = L.rp(Color8(70, 72, 78))
	var g1: Array = L.rp(Color8(118, 120, 126))
	var g2: Array = L.rp(Color8(172, 174, 178))
	var OR := Color8(255, 122, 36)
	var E := {"edge": false}
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, s * 0.15, 1.06)
		var knee := Vector3(0.08 + s * 0.08, s * 0.22, 0.62)
		var ank := Vector3(-0.02 + s * 0.1, s * 0.28, 0.14)
		L.beam(pt, T, hip, knee, 0.15, 0.16, g0, E)                                                 # thigh
		L.beam(pt, T, hip + Vector3(0.08, 0, -0.08), knee + Vector3(0.08, 0, 0.1), 0.15, 0.05, g1, E)   # thigh plate
		L.beam(pt, T, knee, ank, 0.12, 0.13, g0, E)                                                 # shin frame
		L.beam(pt, T, knee + Vector3(0.07, 0, -0.04), ank + Vector3(0.08, 0, 0.08), 0.15, 0.06, g2, E)   # shin plate
		M.dline(pt, T, knee + Vector3(0.105, 0, -0.14), ank + Vector3(0.115, 0, 0.12), OR, Vector3(1, 0, 0))
		L.bx(pt, T, ank.x - 0.12, ank.x + 0.26, ank.y - 0.1, ank.y + 0.1, 0.0, 0.13, g1, Vector3(0.04, 0.0, 0.03), E)   # foot
	L.bx(pt, T, -0.11, 0.11, -0.16, 0.16, 0.98, 1.18, un, Vector3.ZERO, E)                          # pelvis
	var up := M.part(S, 2)
	L.bx(up, T, -0.1, 0.1, -0.13, 0.13, 1.16, 1.3, un, Vector3.ZERO, E)                             # waist
	L.bx(up, T, -0.19, 0.17, -0.22, 0.22, 1.28, 1.62, un, Vector3(0.02, 0.02, 0.03), E)             # chest
	L.bx(up, T, -0.26, -0.19, -0.15, 0.15, 1.32, 1.62, g0, Vector3.ZERO, E)                          # pack
	_lit(up, T, Vector3(-0.262, 0.0, 1.47), Vector3(0, 0.09, 0), Vector3(0, 0, 0.03), OR, Vector3(-1, 0, 0))
	L.bx(up, T, 0.15, 0.2, -0.17, 0.17, 1.36, 1.6, g0, Vector3.ZERO, E)                             # chest plate
	_lit(up, T, Vector3(0.203, 0.07, 1.5), Vector3(0, 0.06, 0), Vector3(0, 0, 0.07), OR, Vector3(1, 0, 0))   # vent
	L.rod(up, T, Vector3(-0.17, 0.12, 1.64), Vector3(-0.18, 0.12, 2.16), 0.012, un, 3)              # aerial
	for s: float in [-1.0, 1.0]:
		L.bx(up, T, -0.15, 0.15, s * 0.27, s * 0.45, 1.46, 1.7, g1, Vector3(0.03, 0.02, 0.04), E)  # shoulder guard
		_lit(up, T, Vector3(0.0, s * 0.452, 1.6), Vector3(0.05, 0, 0), Vector3(0, 0, 0.05), OR, Vector3(0, s, 0))
	var ga := Vector3(0.02, 0.24, 1.5) if fire else Vector3(0.1, 0.24, 1.3)
	var gb := Vector3(1.12, 0.18, 1.48) if fire else Vector3(0.72, -0.66, 1.12)
	var gd := gb - ga
	var el_r := Vector3(0.02, 0.44, 1.28) if fire else Vector3(-0.05, 0.46, 1.24)
	var el_l := Vector3(0.32, -0.34, 1.3) if fire else Vector3(0.22, -0.44, 1.26)
	for e: Array in [[1.0, el_r, ga + gd * 0.3], [-1.0, el_l, ga + gd * 0.62]]:
		var s: float = e[0]
		var el: Vector3 = e[1]
		var hn: Vector3 = e[2]
		L.beam(up, T, Vector3(0.0, s * 0.34, 1.52), el, 0.11, 0.12, un, E)                          # upper arm
		L.beam(up, T, el, hn, 0.12, 0.13, g1, E)                                                    # forearm
	var gun := M.part(S, 3)
	L.beam(gun, T, ga, ga + gd * 0.84, 0.07, 0.12, g2, E)                                           # rifle
	L.beam(gun, T, ga + gd * 0.84, gb, 0.045, 0.05, un, E)                                          # barrel and muzzle
	L.beam(gun, T, ga + gd * 0.42 - Vector3(0, 0, 0.06), ga + gd * 0.45 - Vector3(0, 0, 0.24), 0.06, 0.09, g0, E)   # magazine
	if fire:
		M.dpoly(gun, T, [gb + Vector3(0, 0, 0.05), gb + gd.normalized() * 0.22, gb - Vector3(0, 0, 0.05)], HOT, Vector3.ZERO)
	var hd := M.part(S, 4)
	var Th := M.sub(T, Vector3(0.02, 0.0, 0.0), 0.0 if fire else -0.55)
	L.cylz(hd, Th, 0.0, 0.0, 1.6, 1.72, 0.06, un, 6, E)                                            # neck
	L.bx(hd, Th, -0.12, 0.14, -0.15, 0.15, 1.72, 1.86, g0, Vector3.ZERO, E)                         # head
	L.bx(hd, Th, -0.14, 0.17, -0.17, 0.17, 1.86, 1.93, g2, Vector3(0.04, 0.02, 0.02), E)             # brow slab
	_lit(hd, Th, Vector3(0.142, 0.02, 1.79), Vector3(0, 0.12, 0), Vector3(0, 0, 0.05), Color8(34, 35, 40), Vector3(1, 0, 0))   # face band
	_lit(hd, Th, Vector3(0.144, -0.08, 1.79), Vector3(0, 0.05, 0), Vector3(0, 0, 0.05), OR, Vector3(1, 0, 0))                 # eye


static func aegis_small_fire(S: Array, T: Dictionary) -> void:
	aegis_small(S, T, true)
