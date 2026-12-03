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
	["new_m01_wasp", "M-01 WASP (3X)", "01B TACTICAL QUADROTOR"], ["new_m02_hornet", "M-02 HORNET", "01C TWIN-ENGINE ATTACK DRONE"],
	["new_m03_reaper", "M-03 REAPER", "02A AUTONOMOUS GUNSHIP"], ["new_m04_dreadwing", "M-04 DREADWING", "02D HUNTER-KILLER"],
	["new_m05_wraith", "M-05 WRAITH (2X)", "03D COVERT INFILTRATION DRONE"], ["new_m06_raptor", "M-06 RAPTOR", "04D DELTA-WING INTERCEPTOR"],
	["new_m07_watcher", "M-07 WATCHER (4X)", "05A COMPACT OPTICAL SCOUT"], ["new_m08_oracle", "M-08 ORACLE (3X)", "05C SPHERICAL OBSERVATION DRONE"],
	["new_m17_eclipse", "M-17 ECLIPSE (2X)", "19B ADVANCED SPHERICAL DRONE"], ["new_m18_nemesis", "M-18 NEMESIS", "19D NEXT-GEN COMBAT PLATFORM"]]
const MACHINE_GROUND := [
	["new_m09_mauler", "M-09 MAULER", "08D HEAVY PREDATORY MACHINE"], ["new_m10_jackal", "M-10 JACKAL (2X)", "09B WHEELED COMBAT DRONE"],
	["new_m11_leviathan", "M-11 LEVIATHAN", "09C HEAVY AUTONOMOUS TANK"], ["new_m12_crawler", "M-12 CRAWLER", "09D ALL-TERRAIN COMBAT ROVER"],
	["new_m13_arachnid", "M-13 ARACHNID", "10A ARMORED SPIDER TANK"], ["new_m14_enforcer", "M-14 ENFORCER (3X)", "11C HUMANOID COMBAT UNIT"],
	["new_m15_colossus", "M-15 COLOSSUS", "11D HEAVY BIPEDAL WALKER"], ["new_m16_harvester", "M-16 HARVESTER", "13B GROUND LOGISTICS ROVER"]]
const HUMAN := [
	["new_ah01_sentinel", "AH-01 SENTINEL (3X)", "01B TACTICAL QUADROTOR"], ["new_ah02_overlord", "AH-02 OVERLORD", "02B HEAVY VTOL GUNSHIP"],
	["new_ah03_falcon", "AH-03 FALCON", "04A SUPERSONIC INTERCEPTOR"], ["new_ah04_tempest", "AH-04 TEMPEST", "04D DELTA-WING INTERCEPTOR"],
	["new_ah05_panthera", "AH-05 PANTHERA (3X)", "08C MECHANICAL PANTHER"], ["new_ah06_bastion", "AH-06 BASTION (2X)", "09B WHEELED COMBAT DRONE"],
	["new_ah07_aegis", "AH-07 AEGIS (3X)", "11C HUMANOID COMBAT UNIT"], ["new_ah08_mule", "AH-08 MULE (2X)", "13B GROUND LOGISTICS ROVER"],
	["new_ah09_lifeline", "AH-09 LIFELINE", "14A FLYING MEDICAL ASSISTANT"], ["new_ah10_guardian", "AH-10 GUARDIAN (2X)", "15B MOBILE SHIELD DRONE"]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	var Ta := M.sub(T, Vector3(0, 0, ALT))
	match id:
		"new_m01_wasp": _x2(wasp, S, M.sub(T, Vector3(0, 0, 0.8)), 3.0)
		"new_m02_hornet": hornet(S, Ta)
		"new_m03_reaper": reaper(S, Ta)
		"new_m04_dreadwing": dreadwing(S, M.sub(T, Vector3(0, 0, ALT + 1.0)))
		"new_m05_wraith": _x2(wraith, S, M.sub(T, Vector3(0, 0, 1.5)), 2.0)
		"new_m06_raptor": raptor(S, Ta)
		"new_m07_watcher": _x2(watcher, S, M.sub(T, Vector3(0, 0, 0.6)), 4.0)
		"new_m08_oracle": _x2(oracle, S, M.sub(T, Vector3(0, 0, 0.9)), 3.0)
		"new_m17_eclipse": _x2(eclipse, S, M.sub(T, Vector3(0, 0, 1.2)))
		"new_m18_nemesis": nemesis(S, Ta)
		"new_m09_mauler": mauler(S, T)
		"new_m10_jackal": _x2(jackal, S, T, 2.0)
		"new_m11_leviathan": leviathan(S, T)
		"new_m12_crawler": crawler(S, T)
		"new_m13_arachnid": arachnid(S, T)
		"new_m14_enforcer": _x2(enforcer, S, T, 3.0)
		"new_m15_colossus": colossus(S, T)
		"new_m16_harvester": harvester(S, T)
		"new_ah01_sentinel": _x2(sentinel, S, M.sub(T, Vector3(0, 0, 0.9)), 3.0)
		"new_ah02_overlord": overlord(S, M.sub(T, Vector3(0, 0, ALT + 0.6)))
		"new_ah03_falcon": falcon(S, Ta)
		"new_ah04_tempest": tempest(S, Ta)
		"new_ah05_panthera": _x2(panthera, S, T, 3.0)
		"new_ah06_bastion": _x2(bastion, S, T, 2.0)
		"new_ah07_aegis": _x2(aegis, S, T, 3.0)
		"new_ah08_mule": _x2(mule_rover, S, T, 2.0)
		"new_ah09_lifeline": lifeline(S, Ta)
		"new_ah10_guardian": _x2(guardian, S, M.sub(T, Vector3(0, 0, 1.4)))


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
		M.dline(pt, T, Vector3(0.3, s * 1.87, 0.0), Vector3(-0.6, s * 2.56, -2.1), Color8(70, 110, 140))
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
		M.prism(pt, T, [Vector3(-0.3, s * 0.1, 0.1), Vector3(-0.5, s * 0.08, 0.08), Vector3(-0.95, s * 0.5, 0.42), Vector3(-0.8, s * 0.5, 0.42)], Vector3(0, 0, -0.03), L.rp(MP))
		M.prism(pt, T, [Vector3(-0.3, s * 0.1, -0.08), Vector3(-0.5, s * 0.08, -0.06), Vector3(-0.9, s * 0.38, -0.3), Vector3(-0.76, s * 0.38, -0.3)], Vector3(0, 0, -0.03), L.rp(MP))
	M.prism(pt, T, [Vector3(-0.25, 0.0, 0.2), Vector3(-0.5, 0.0, 0.12), Vector3(-0.9, 0.0, 0.62), Vector3(-0.72, 0.0, 0.62)], Vector3(0, 0.03, 0), L.rp(MP))
	L.cylz(pt, T, 0.12, 0.0, -0.36, -0.22, 0.09, L.rp(DARK), 6)
	L.rod(pt, T, Vector3(-0.1, 0.0, -0.22), Vector3(0.15, 0.0, -0.55), 0.025, L.rp(MD), 4)
	L.rod(pt, T, Vector3(0.15, 0.0, -0.55), Vector3(0.55, 0.0, -0.42), 0.022, L.rp(MD), 4)
	for z: float in [-0.06, 0.06]:
		L.rod(pt, T, Vector3(0.55, 0.0, -0.42), Vector3(0.7, 0.0, -0.4 + z), 0.014, L.rp(STEEL), 3)
	V._team(pt, T, -0.12, 0.12, 0.09, 0.25)


## M-08 Oracle: long-watch sphere. An armoured ball about a metre across, split by a dark band of lenses that looks
## every way at once (the idea of a ship's all-round camera mast), with a lift-and-steer thruster pod on each side, a
## second sensor ball underneath for looking straight down, and a cluster of aerials on top to send what it sees.
static func oracle(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	L.cylz(pt, T, 0.0, 0.0, -0.55, -0.38, 0.28, h, 12, {}, 0.46)
	L.cylz(pt, T, 0.0, 0.0, -0.38, -0.1, 0.46, h, 12, {}, 0.55)
	L.cylz(pt, T, 0.0, 0.0, -0.1, 0.1, 0.56, L.rp(Color8(24, 26, 32)), 14)
	L.cylz(pt, T, 0.0, 0.0, 0.1, 0.38, 0.55, L.rp(MP), 12, {}, 0.46)
	L.cylz(pt, T, 0.0, 0.0, 0.38, 0.55, 0.46, L.rp(MP), 12, {}, 0.26)
	for k in 12:
		var a := TAU * k / 12.0 + 0.15
		M.dpx(pt, T, Vector3(cos(a) * 0.57, sin(a) * 0.57, 0.0), EYE, Vector3(cos(a), sin(a), 0))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 0.5, 0.0), Vector3(0.0, s * 0.72, 0.0), 0.07, L.rp(MD), 5)
		L.cylz(pt, T, 0.0, s * 0.86, -0.26, 0.2, 0.2, L.rp(MD), 8)
		M.dpx(pt, T, Vector3(0.0, s * 0.86, -0.28), CYAN)
		M.dpx(pt, T, Vector3(0.08, s * 0.86, -0.28), CYAN)
	L.cylz(pt, T, 0.12, 0.0, -0.76, -0.55, 0.14, L.rp(DARK), 8, {}, 0.1)
	M.dpx(pt, T, Vector3(0.27, 0.0, -0.66), EYE, Vector3(1, 0, 0))
	for e: Array in [[-0.1, 0.1, 0.5], [0.05, -0.12, 0.35], [-0.15, -0.05, 0.28]]:
		L.rod(pt, T, Vector3(e[0], e[1], 0.55), Vector3(e[0], e[1], 0.55 + float(e[2])), 0.012, L.rp(STEEL), 3)
	V._team(pt, T, -0.12, 0.12, 0.12, 0.56)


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


## M-18 Nemesis: the Machine's top unit. Two hulls joined by a bridge, a lift-and-thrust pod on each of the four
## corners that swivels for hover or speed, and between the hulls an electric rail gun as long as the craft (real
## rail guns need that length: the shot is driven down two rails by current). Capacitor banks glow along the bridge.
static func nemesis(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	for s: float in [-1.0, 1.0]:
		M.loft(pt, T, [[-5.6, V._ello(0.4, 0.2, 0.4, s * 2.6)], [-2.0, V._ello(0.8, 0.2, 0.75, s * 2.6)], [2.5, V._ello(0.75, 0.1, 0.7, s * 2.6)], [5.4, V._ello(0.3, -0.1, 0.3, s * 2.6)],
			[6.4, V._ello(0.04, -0.15, 0.04, s * 2.6)]], h)
		for f: float in [-4.6, 3.6]:
			L.rod(pt, T, Vector3(f, s * 3.2, 0.2), Vector3(f, s * 4.3, 0.2), 0.14, L.rp(MD), 5)
			L.cylz(pt, T, f, s * 4.6, -0.35, 0.6, 0.85, L.rp(MD), 12)
			V._circle(pt, T, Vector3(f, s * 4.6, 0.61), 0.72, Color8(24, 26, 32), 12)
			V._rotor(pt, T, Vector3(f, s * 4.6, 0.62), 0.7)
		M.prism(pt, T, [Vector3(-3.6, s * 2.7, 0.9), Vector3(-5.4, s * 2.7, 0.9), Vector3(-6.2, s * 3.5, 2.6), Vector3(-5.3, s * 3.5, 2.6)], Vector3(0, s * 0.1, 0), h)
		_eye(pt, T, Vector3(5.5, s * 2.6, 0.12), Vector3(1, 0, 0.5), 3)
		V._team(pt, T, -1.2, 0.6, 0.4, 0.96, s * 2.6)
		L.bx(pt, T, -1.5, 6.6, s * 0.38 - 0.1, s * 0.38 + 0.1, -0.35, 0.05, L.rp(STEEL_D))   # rails
	L.bx(pt, T, -3.2, 1.6, -2.2, 2.2, 0.2, 0.7, L.rp(MP), Vector3(0.5, 0.4, 0.1))           # bridge
	L.bx(pt, T, -2.6, -1.0, -0.9, 0.9, -0.5, 0.2, L.rp(MD))                                 # breech
	for i in 5:
		M.dpx(pt, T, Vector3(-2.6 + i * 0.9, 0.0, 0.72), CYAN, Vector3(0, 0, 1))
		M.dpx(pt, T, Vector3(0.2 + i * 1.5, 0.0, -0.15), CYAN)
	M.dline(pt, T, Vector3(-1.0, 0.0, -0.15), Vector3(6.6, 0.0, -0.15), Color8(70, 130, 160))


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
	V._team(pt, T, -1.5, -0.8, 0.3, 1.11)


## M-11 Leviathan: heavy unmanned tank. Taken from the tanks with an unmanned turret (T-14 class) one step further:
## no crew anywhere, so the hull is lower than any manned tank and the turret is all gun, loader and magazine.
## Long gun with a muzzle brake, a rotary cannon pod on each side of the turret, hard-kill launchers on the turret
## corners, a mast sight, deep side skirts.
static func leviathan(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -4.6, 4.5, 1.55, 0.75, 1.0)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.6, 4.8, -1.95, 1.95, 0.6, 1.45, L.rp(MH), Vector3(1.6, 0.4, 0.1))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.3, 3.6, s * 1.95 - 0.04, s * 1.95 + 0.06, 0.45, 1.2, L.rp(MP))           # skirts
		for i in 6:
			M.dline(pt, T, Vector3(-3.6 + i * 1.3, s * 2.02, 0.45), Vector3(-3.6 + i * 1.3, s * 2.02, 1.2), MD, Vector3(0, s, 0))
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.6, 0.0, 1.45, 1.6, 1.4, L.rp(MD), 10)
	L.bx(tu, T, -3.0, 1.6, -1.45, 1.45, 1.6, 2.4, L.rp(MP), Vector3(1.1, 0.5, 0.35))
	L.bx(tu, T, 1.0, 2.0, -0.4, 0.4, 1.75, 2.25, L.rp(MH))
	L.cylf(tu, T, 1.9, 7.6, 0.15, 2.0, L.rp(DARK), 8)
	L.cylf(tu, T, 3.4, 4.6, 0.2, 2.0, L.rp(MD), 8)
	L.cylf(tu, T, 7.6, 8.3, 0.24, 2.0, L.rp(MD), 8)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, T, 0.2, 0.8, s * 1.3 - 0.2, s * 1.3 + 0.2, 2.4, 2.7, L.rp(MD))               # hard-kill launchers
		L.bx(tu, T, -2.8, -2.2, s * 1.2 - 0.2, s * 1.2 + 0.2, 2.4, 2.7, L.rp(MD))
		L.bx(tu, T, -1.6, -0.2, s * 1.75 - 0.3, s * 1.75 + 0.3, 1.75, 2.35, L.rp(MH))            # side gun pods
		L.cylf(tu, T, -0.2, 1.9, 0.13, 2.05, L.rp(DARK), 6, {}, -1.0, s * 1.75)
		L.ring(tu, T, 1.5, 2.05, 0.13, STEEL, 8, s * 1.75)
		M.dline(pt, T, Vector3(-4.0, s * 2.03, 1.3), Vector3(3.4, s * 2.03, 1.3), CYAN, Vector3(0, s, 0))
	L.rod(tu, T, Vector3(-1.2, 0.5, 2.4), Vector3(-1.2, 0.5, 3.3), 0.07, L.rp(MD), 4)
	L.bx(tu, T, -1.4, -1.0, 0.3, 0.7, 3.3, 3.65, L.rp(MD))
	_eye(tu, T, Vector3(-0.98, 0.5, 3.48), Vector3(1, 0, 0), 2)
	_eye(pt, T, Vector3(4.2, 0.0, 1.2), Vector3(1, 0, 0.5), 4)
	V._team(tu, T, -2.4, -1.5, 0.7, 2.42)


## M-12 Crawler: six-wheel all-terrain gun rover. Six big airless wheels, each on its own long-travel arm with its
## own motor (the running gear of planetary rovers, scaled up and armoured), under a faceted hull with lit sensor
## panels in place of windows. A low unmanned turret with a medium gun.
static func crawler(S: Array, T: Dictionary) -> void:
	for f: float in [-2.0, 0.0, 2.0]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.4, 0.68, 0.5)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.9, 3.0, -1.0, 1.0, 0.7, 1.7, L.rp(MH), Vector3(1.0, 0.5, 0.25))
	for s: float in [-1.0, 1.0]:
		for f: float in [-2.0, 0.0, 2.0]:
			L.beam(pt, T, Vector3(f * 0.8, s * 0.95, 1.1), Vector3(f, s * 1.15, 0.72), 0.22, 0.24, L.rp(MD))
		M.dpoly(pt, T, [Vector3(-1.6, s * 1.02, 1.05), Vector3(-0.2, s * 1.02, 1.05), Vector3(-0.4, s * 0.98, 1.4), Vector3(-1.4, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
		M.dpoly(pt, T, [Vector3(0.3, s * 1.02, 1.05), Vector3(1.5, s * 1.02, 1.05), Vector3(1.2, s * 0.98, 1.4), Vector3(0.5, s * 0.98, 1.4)], CYAN, Vector3(0, s, 0.2))
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.3, 0.0, 1.7, 1.85, 0.8, L.rp(MD), 8)
	L.bx(tu, T, -1.5, 0.8, -0.8, 0.8, 1.85, 2.5, L.rp(MP), Vector3(0.5, 0.3, 0.2))
	L.cylf(tu, T, 0.7, 4.0, 0.1, 2.15, L.rp(DARK), 6)
	L.cylf(tu, T, 4.0, 4.4, 0.16, 2.15, L.rp(MD), 6)
	L.bx(tu, T, -1.3, -0.5, 0.8, 1.15, 1.95, 2.45, L.rp(MD))
	L.rod(tu, T, Vector3(-1.0, -0.4, 2.5), Vector3(-1.0, -0.4, 3.1), 0.05, L.rp(MD), 4)
	L.bx(tu, T, -1.12, -0.88, -0.52, -0.28, 3.1, 3.32, L.rp(MD))
	_eye(tu, T, Vector3(-0.86, -0.4, 3.22), Vector3(1, 0, 0), 1)
	_eye(pt, T, Vector3(2.5, 0.0, 1.35), Vector3(1, 0, 0.6), 4)
	V._team(tu, T, -1.2, -0.5, 0.4, 2.52)


## M-13 Arachnid: six-legged gun carrier after the walking machines that exist (the two-tonne Mantis hexapod, forestry
## walkers): six legs keep three feet down at every step, so it stays level on slopes and rubble no track can cross.
## Low armoured hull slung between the legs, a turret with a medium gun, a cluster of eyes on the nose.
static func arachnid(S: Array, T: Dictionary) -> void:
	for i in 6:
		var s := 1.0 if i < 3 else -1.0
		var f := [-1.6, 0.0, 1.6][i % 3] as float
		var lg := M.part(S, 1)
		var hip := Vector3(f, s * 1.0, 1.7)
		var knee := Vector3(f * 1.5, s * 2.6, 2.9)
		var foot := Vector3(f * 1.9, s * 3.7, 0.0)
		L.beam(lg, T, hip, knee, 0.34, 0.34, L.rp(MP))
		L.beam(lg, T, knee, foot, 0.26, 0.3, L.rp(MH))
		L.cylr(lg, T, knee.x, knee.z, knee.y - 0.2, knee.y + 0.2, 0.26, L.rp(MD), 8)
		L.cylz(lg, T, foot.x, foot.y, 0.0, 0.15, 0.3, L.rp(MD), 6)
	var pt := M.part(S, 2)
	L.bx(pt, T, -2.4, 2.5, -1.1, 1.1, 1.2, 2.1, L.rp(MH), Vector3(0.8, 0.5, 0.25))
	L.cylz(pt, T, -0.2, 0.0, 2.1, 2.25, 0.85, L.rp(MD), 8)
	L.bx(pt, T, -1.1, 0.7, -0.75, 0.75, 2.25, 2.9, L.rp(MP), Vector3(0.4, 0.2, 0.15))
	L.cylf(pt, T, 0.6, 4.2, 0.1, 2.6, L.rp(DARK), 6)
	L.cylf(pt, T, 4.2, 4.6, 0.15, 2.6, L.rp(MD), 6)
	_eye(pt, T, Vector3(2.2, 0.0, 1.75), Vector3(1, 0, 0.5), 4)
	_eye(pt, T, Vector3(2.35, 0.0, 1.5), Vector3(1, 0, 0), 2)
	V._team(pt, T, -2.0, -1.3, 0.6, 2.12)


## M-14 Enforcer: robot rifleman after the electric humanoids now being built (Atlas class): joints that turn further
## than a person's, no face, one sensor bar. Lean frame, armour only on chest and shins, a battery pack with a cooling
## fin on its back, a rifle built into the right forearm.
static func enforcer(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(MH)
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(0.0, s * 0.16, 1.0), Vector3(0.1, s * 0.18, 0.52), 0.13, 0.13, L.rp(MD))
		L.beam(pt, T, Vector3(0.1, s * 0.18, 0.52), Vector3(-0.02, s * 0.18, 0.08), 0.15, 0.17, L.rp(MP))
		L.bx(pt, T, -0.1, 0.2, s * 0.18 - 0.07, s * 0.18 + 0.07, 0.0, 0.09, L.rp(MD))
		L.bx(pt, T, -0.1, 0.1, s * 0.34 - 0.08, s * 0.34 + 0.08, 1.42, 1.62, L.rp(MP))
	L.bx(pt, T, -0.12, 0.12, -0.2, 0.2, 0.95, 1.12, L.rp(MD))
	L.bx(pt, T, -0.15, 0.17, -0.25, 0.25, 1.12, 1.62, h, Vector3(0.03, 0.03, 0.0))
	L.bx(pt, T, -0.3, -0.15, -0.18, 0.18, 1.15, 1.65, L.rp(MD))
	L.bx(pt, T, -0.27, -0.2, -0.02, 0.02, 1.65, 1.95, L.rp(MP))
	L.bx(pt, T, -0.09, 0.11, -0.1, 0.1, 1.66, 1.88, h)
	_eye(pt, T, Vector3(0.12, 0.0, 1.78), Vector3(1, 0, 0), 2)
	L.beam(pt, T, Vector3(0.0, 0.34, 1.45), Vector3(0.05, 0.36, 1.0), 0.1, 0.1, L.rp(MD))
	L.beam(pt, T, Vector3(0.0, -0.34, 1.45), Vector3(0.3, -0.3, 1.2), 0.1, 0.1, L.rp(MD))
	L.bx(pt, T, 0.25, 0.6, -0.36, -0.24, 1.14, 1.28, L.rp(MP))
	L.cylf(pt, T, 0.6, 1.05, 0.025, 1.21, L.rp(DARK), 4, {}, -1.0, -0.3)
	V._team(pt, T, -0.05, 0.12, 0.12, 1.63)


## M-15 Colossus: two-legged heavy gun. A tank turret carried on legs: a hip ring lets the turret turn all the way
## round while the legs keep walking. Backward-bending knees as on a bird, which fold to lower the hull behind cover.
## One long gun, a side cannon, a missile rack on the roof, a sensor bar.
static func colossus(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var hip := Vector3(0.0, s * 1.5, 4.0)
		var knee := Vector3(-1.5, s * 1.6, 2.6)
		var ank := Vector3(0.2, s * 1.6, 0.9)
		L.beam(lg, T, hip, knee, 0.8, 0.9, L.rp(MP))
		L.beam(lg, T, knee, ank, 0.55, 0.6, L.rp(MH))
		L.cylr(lg, T, knee.x, knee.z, knee.y - 0.4, knee.y + 0.4, 0.5, L.rp(MD), 8)
		L.cylr(lg, T, hip.x, hip.z, hip.y - 0.45, hip.y + 0.45, 0.6, L.rp(MD), 8)
		L.bx(lg, T, -0.9, 1.6, s * 1.6 - 0.6, s * 1.6 + 0.6, 0.0, 0.5, L.rp(MD), Vector3(0.5, 0.2, 0.1))
		L.beam(lg, T, ank, Vector3(0.3, s * 1.6, 0.45), 0.45, 0.45, L.rp(MD))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.8, 0.8, -1.1, 1.1, 3.6, 4.4, L.rp(MD))
	L.cylz(pt, T, 0.0, 0.0, 4.4, 4.65, 1.2, L.rp(STEEL_D), 10)
	var tu := M.part(S, 3)
	L.bx(tu, T, -2.2, 1.8, -1.6, 1.6, 4.65, 6.0, L.rp(MH), Vector3(0.9, 0.5, 0.35))
	L.bx(tu, T, 1.3, 2.1, -0.45, 0.45, 4.95, 5.6, L.rp(MP))
	L.cylf(tu, T, 2.0, 6.6, 0.17, 5.3, L.rp(DARK), 8)
	L.cylf(tu, T, 6.6, 7.2, 0.26, 5.3, L.rp(MD), 8)
	L.bx(tu, T, -0.4, 1.0, 1.6, 2.1, 4.9, 5.5, L.rp(MP))
	L.cylf(tu, T, 1.0, 3.2, 0.08, 5.2, L.rp(DARK), 5, {}, -1.0, 1.85)
	L.bx(tu, T, -1.9, -0.4, -1.0, 1.0, 6.0, 6.6, L.rp(MD))
	for i in 4:
		for j in 2:
			M.dpx(tu, T, Vector3(-0.38, -0.6 + i * 0.4, 6.15 + j * 0.25), Color8(20, 20, 24), Vector3(1, 0, 0))
	_eye(tu, T, Vector3(1.55, 0.0, 5.82), Vector3(1, 0, 0.6), 5)
	V._team(tu, T, -1.5, -0.6, 0.8, 6.62)


## M-16 Harvester: driverless eight-wheel hauler after the Army's self-driving load-handling trucks (PLS trucks fitted
## with a driverless kit and run in convoys). With no cab, the whole length is load bed: two cargo boxes, and a
## knuckle-boom crane with a grab on the front so it can load itself. A sensor bar across the nose.
static func harvester(S: Array, T: Dictionary) -> void:
	for f: float in [-3.0, -1.6, 1.4, 2.8]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.15, 0.6, 0.45)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.0, 4.0, -0.9, 0.9, 0.7, 1.15, L.rp(MD))
	L.bx(pt, T, 3.3, 4.2, -1.2, 1.2, 0.6, 1.5, L.rp(MH), Vector3(0.4, 0.0, 0.1))
	_eye(pt, T, Vector3(4.05, 0.0, 1.25), Vector3(1, 0, 0.4), 6)
	for f0: float in [-3.9, -1.3]:
		L.bx(pt, T, f0, f0 + 2.45, -1.2, 1.2, 1.15, 2.75, L.rp(MP))
		for i in 5:
			M.dline(pt, T, Vector3(f0 + 0.2 + i * 0.5, 1.22, 1.25), Vector3(f0 + 0.2 + i * 0.5, 1.22, 2.65), MH, Vector3(0, 1, 0))
		V._team(pt, T, f0 + 0.6, f0 + 1.8, 0.6, 2.77)
	var cr := M.part(S, 2)
	var oc: Array = L.rp(OCHRE)
	L.cylz(cr, T, 2.2, 0.0, 1.15, 1.7, 0.4, L.rp(MD), 8)
	L.beam(cr, T, Vector3(2.2, 0.0, 1.7), Vector3(1.8, 0.0, 4.2), 0.3, 0.3, oc)
	L.beam(cr, T, Vector3(1.8, 0.0, 4.2), Vector3(4.6, 0.6, 3.6), 0.24, 0.24, oc)
	M.dline(cr, T, Vector3(4.6, 0.6, 3.5), Vector3(4.6, 0.6, 2.6), DARK)
	for s: float in [-1.0, 1.0]:
		L.rod(cr, T, Vector3(4.6, 0.6, 2.6), Vector3(4.6 + s * 0.45, 0.6, 2.1), 0.06, L.rp(STEEL_D), 4)
		L.rod(cr, T, Vector3(4.6 + s * 0.45, 0.6, 2.1), Vector3(4.6 + s * 0.15, 0.6, 1.7), 0.06, L.rp(STEEL_D), 4)


# ------------------------------------------------------------------ Modern Human
## AH-01 Sentinel: the human quadrotor, built to be carried and fixed in the field. Open propellers on an H frame of
## two booms, folding arms, a camera ball under the nose, two launch tubes under the body and a control aerial:
## a soldier flies it, where the Wasp flies itself.
static func sentinel(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.3, 0.38, -0.14, 0.14, -0.06, 0.12, L.rp(HH), Vector3(0.1, 0.04, 0.03))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.55, s * 0.42, 0.06), Vector3(0.6, s * 0.42, 0.06), 0.035, L.rp(HD), 4)
		L.rod(pt, T, Vector3(0.0, s * 0.14, 0.04), Vector3(0.0, s * 0.42, 0.06), 0.04, L.rp(HD), 4)
		for f: float in [-0.55, 0.6]:
			L.cylz(pt, T, f, s * 0.42, 0.06, 0.16, 0.05, L.rp(DARK), 5)
			V._rotor(pt, T, Vector3(f, s * 0.42, 0.17), 0.3)
		L.cylf(pt, T, -0.2, 0.3, 0.045, -0.12, L.rp(HP), 5, {}, -1.0, s * 0.1)
		L.rod(pt, T, Vector3(-0.15, s * 0.14, -0.06), Vector3(-0.2, s * 0.3, -0.36), 0.018, L.rp(DARK), 3)
		L.rod(pt, T, Vector3(0.2, s * 0.14, -0.06), Vector3(0.25, s * 0.3, -0.36), 0.018, L.rp(DARK), 3)
	L.cylz(pt, T, 0.34, 0.0, -0.2, -0.04, 0.09, L.rp(DARK), 6)
	M.dpx(pt, T, Vector3(0.44, 0.0, -0.12), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(-0.25, 0.0, 0.12), Vector3(-0.32, 0.0, 0.6), 0.012, L.rp(STEEL), 3)
	V._team(pt, T, -0.2, 0.1, 0.1, 0.13)


## AH-02 Overlord: heavy gunship. The AC-130's idea, guns that fire out of one side while the aircraft circles its
## target, put in an airframe that needs no runway: four tilting ducted fans on two short wings (after the quad
## tiltrotor studies). Flight deck up front, a howitzer and two cannon out of the left side, a sensor ball under
## the nose.
static func overlord(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HH)
	M.loft(pt, T, [[-6.5, V._ell(0.5, 0.9, 0.5)], [-4.0, V._ell(1.3, 0.3, 1.2)], [3.5, V._ell(1.35, 0.2, 1.25)], [5.6, V._ell(0.9, -0.1, 0.8)], [6.6, V._ell(0.2, -0.3, 0.2)]], h)
	M.dpoly(pt, T, [Vector3(5.9, -0.6, 0.35), Vector3(5.9, 0.6, 0.35), Vector3(5.0, 0.8, 1.0), Vector3(5.0, -0.8, 1.0)], GLASS, Vector3(1, 0, 0.8))
	for f: float in [-4.2, 3.0]:
		_plate(pt, T, [Vector3(f + 0.8, -5.2, 1.5), Vector3(f + 0.8, 5.2, 1.5), Vector3(f - 0.8, 5.2, 1.5), Vector3(f - 0.8, -5.2, 1.5)], 0.2, L.rp(HP))
		for s: float in [-1.0, 1.0]:
			L.cylz(pt, T, f, s * 6.3, 0.9, 1.9, 1.35, L.rp(HD), 12)
			V._circle(pt, T, Vector3(f, s * 6.3, 1.91), 1.2, Color8(30, 32, 32), 12)
			V._rotor(pt, T, Vector3(f, s * 6.3, 1.92), 1.18)
	M.prism(pt, T, [Vector3(-4.6, 0.0, 1.4), Vector3(-6.6, 0.0, 1.4), Vector3(-7.2, 0.0, 3.6), Vector3(-6.2, 0.0, 3.6)], Vector3(0, 0.14, 0), h)
	L.cylr(pt, T, -0.8, 0.2, 1.3, 2.9, 0.14, L.rp(DARK), 6)                                 # howitzer, out of the left side
	L.cylr(pt, T, -0.8, 0.2, 1.3, 1.7, 0.3, L.rp(HD), 8)
	for f: float in [1.0, 1.9]:
		L.cylr(pt, T, f, 0.3, 1.3, 2.3, 0.06, L.rp(DARK), 5)
	L.cylz(pt, T, 4.6, 0.0, -1.35, -0.95, 0.32, L.rp(DARK), 8, {}, 0.22)
	M.dpx(pt, T, Vector3(4.9, 0.0, -1.15), LENS, Vector3(1, 0, 0))
	V._team(pt, T, -2.6, -1.2, 0.6, 1.46)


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


## AH-05 Panthera: scout robot built like a big cat, after the running robots (MIT Cheetah, WildCat): a spine that
## flexes for a long stride, light legs with the motors up at the shoulder, and a tail swung for balance in fast
## turns. Cameras for a face, a handler's link aerial.
static func panthera(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HH)
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var hip := Vector3(sf * 0.5, s * 0.17, 0.62)
			var knee := Vector3(sf * 0.5 - 0.16, s * 0.2, 0.32)
			var foot := Vector3(sf * 0.5 + 0.06, s * 0.2, 0.0)
			L.beam(pt, T, hip, knee, 0.09, 0.12, L.rp(HD))
			L.rod(pt, T, knee, foot, 0.03, L.rp(STEEL), 4)
			L.cylr(pt, T, hip.x, hip.z, hip.y - 0.06, hip.y + 0.06, 0.1, L.rp(HP), 6)
	L.bx(pt, T, 0.15, 0.7, -0.17, 0.17, 0.52, 0.8, h, Vector3(0.06, 0.04, 0.03))
	L.bx(pt, T, -0.7, -0.2, -0.15, 0.15, 0.52, 0.76, h, Vector3(0.04, 0.06, 0.03))
	L.rod(pt, T, Vector3(-0.2, 0.0, 0.66), Vector3(0.15, 0.0, 0.68), 0.07, L.rp(DARK), 5)
	L.beam(pt, T, Vector3(0.66, 0.0, 0.72), Vector3(0.9, 0.0, 0.86), 0.13, 0.13, h)
	L.bx(pt, T, 0.84, 1.12, -0.1, 0.1, 0.78, 0.96, L.rp(HP), Vector3(0.1, 0.0, 0.03))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(1.08, s * 0.06, 0.9), LENS, Vector3(1, 0, 0.5))
		M.dpx(pt, T, Vector3(0.88, s * 0.09, 0.99), HD)
	L.rod(pt, T, Vector3(-0.7, 0.0, 0.68), Vector3(-1.05, 0.0, 0.6), 0.03, L.rp(HD), 4)
	L.rod(pt, T, Vector3(-1.05, 0.0, 0.6), Vector3(-1.35, 0.0, 0.78), 0.025, L.rp(HD), 4)
	L.rod(pt, T, Vector3(-0.4, 0.0, 0.76), Vector3(-0.45, 0.0, 1.1), 0.01, L.rp(STEEL), 3)
	V._team(pt, T, 0.25, 0.6, 0.1, 0.81)


## AH-06 Bastion: squad support robot after the eight-wheel infantry robots (Mission Master class, used as mule,
## ambulance or gun carrier). A machine gun on a remote mount, and what gives it the name: an armour plate along each
## side that swings up to give the squad walking cover.
static func bastion(S: Array, T: Dictionary) -> void:
	for f: float in [-1.2, -0.4, 0.4, 1.2]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.75, 0.34, 0.3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.6, 1.7, -0.58, 0.58, 0.3, 0.85, L.rp(HH), Vector3(0.3, 0.15, 0.05))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -1.5, 1.5, s * 0.98 - 0.04, s * 0.98 + 0.04, 0.5, 1.75, L.rp(HP))         # armour plates, raised
		M.dpoly(pt, T, [Vector3(0.5, s * 1.03, 1.3), Vector3(0.9, s * 1.03, 1.3), Vector3(0.9, s * 1.03, 1.5), Vector3(0.5, s * 1.03, 1.5)], Color8(40, 62, 74), Vector3(0, s, 0))
		for f: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f, s * 0.58, 0.8), Vector3(f, s * 0.95, 1.0), 0.03, L.rp(STEEL_D), 3)
	M.dpoly(pt, T, [Vector3(-1.2, 1.03, 0.75), Vector3(-0.2, 1.03, 0.75), Vector3(-0.2, 1.03, 1.15), Vector3(-1.2, 1.03, 1.15)], TEAMG, Vector3(0, 1, 0), true)
	L.cylz(pt, T, 0.5, 0.0, 0.85, 1.5, 0.1, L.rp(HD), 6)
	L.bx(pt, T, 0.3, 0.75, -0.18, 0.18, 1.5, 1.8, L.rp(HD))
	L.cylf(pt, T, 0.7, 1.75, 0.03, 1.66, L.rp(DARK), 4)
	L.bx(pt, T, 0.35, 0.6, 0.18, 0.4, 1.5, 1.75, L.rp(OCHRE))
	M.dpx(pt, T, Vector3(0.77, -0.1, 1.72), LENS, Vector3(1, 0, 0))
	L.bx(pt, T, -1.4, -0.5, -0.45, 0.45, 0.85, 1.3, L.rp(HD))
	L.rod(pt, T, Vector3(-1.5, 0.4, 0.85), Vector3(-1.55, 0.4, 2.3), 0.012, L.rp(STEEL), 3)


## AH-07 Aegis: the human robot soldier. The same class of electric humanoid as the Enforcer but built to stand in
## front of people: heavier limbs, a full-height shield on the left arm, a carbine in the right hand, a visor of
## cameras and a lamp on the shoulder.
static func aegis(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(HH)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.1, 0.1, s * 0.18 - 0.1, s * 0.18 + 0.1, 0.08, 1.0, L.rp(HD))
		L.bx(pt, T, -0.02, 0.14, s * 0.18 - 0.11, s * 0.18 + 0.11, 0.42, 0.6, L.rp(HP))
		L.bx(pt, T, -0.12, 0.22, s * 0.18 - 0.1, s * 0.18 + 0.1, 0.0, 0.1, L.rp(DARK))
		L.bx(pt, T, -0.13, 0.13, s * 0.4 - 0.11, s * 0.4 + 0.11, 1.4, 1.66, L.rp(HP))
	L.bx(pt, T, -0.14, 0.14, -0.24, 0.24, 0.95, 1.14, L.rp(HD))
	L.bx(pt, T, -0.18, 0.2, -0.3, 0.3, 1.14, 1.66, h, Vector3(0.03, 0.03, 0.0))
	L.bx(pt, T, -0.34, -0.18, -0.22, 0.22, 1.1, 1.6, L.rp(HD))
	L.bx(pt, T, -0.1, 0.13, -0.12, 0.12, 1.68, 1.92, L.rp(HD))
	M.dline(pt, T, Vector3(0.14, -0.1, 1.82), Vector3(0.14, 0.1, 1.82), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.14, -0.4, 1.7), HOT, Vector3(1, 0, 0))
	L.beam(pt, T, Vector3(0.0, -0.4, 1.45), Vector3(0.3, -0.36, 1.2), 0.12, 0.12, L.rp(HD))
	L.bx(pt, T, 0.25, 0.7, -0.4, -0.3, 1.14, 1.3, L.rp(DARK))
	L.cylf(pt, T, 0.7, 1.0, 0.025, 1.24, L.rp(DARK), 4, {}, -1.0, -0.35)
	L.beam(pt, T, Vector3(0.0, 0.4, 1.45), Vector3(0.28, 0.42, 1.15), 0.12, 0.12, L.rp(HD))
	var sh := M.part(S, 2)
	L.bx(sh, T, 0.36, 0.42, 0.12, 0.74, 0.25, 1.75, L.rp(HP), Vector3(0.0, 0.0, 0.06))      # shield
	M.dpoly(sh, T, [Vector3(0.43, 0.3, 1.4), Vector3(0.43, 0.6, 1.4), Vector3(0.43, 0.6, 1.58), Vector3(0.43, 0.3, 1.58)], Color8(40, 62, 74), Vector3(1, 0, 0))
	M.dpoly(sh, T, [Vector3(0.43, 0.2, 0.6), Vector3(0.43, 0.66, 0.6), Vector3(0.43, 0.66, 1.0), Vector3(0.43, 0.2, 1.0)], TEAMG, Vector3(1, 0, 0), true)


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


## AH-09 Lifeline: casualty-evacuation drone after the Cormorant, a pilotless aircraft with its lift fans inside the
## body so it can land between walls and has no open blades near the stretcher party. One lift fan in the nose and one
## in the tail, two ducted thrusters at the back, a closed stretcher pod along each side.
static func lifeline(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var w: Array = L.rp(WHITE)
	L.bx(pt, T, -3.0, 3.2, -1.0, 1.0, -0.3, 0.6, w, Vector3(0.5, 0.3, 0.12))
	for f: float in [-1.7, 1.9]:
		V._circle(pt, T, Vector3(f, 0.0, 0.61), 0.85, Color8(40, 42, 44), 14)
		V._rotor(pt, T, Vector3(f, 0.0, 0.62), 0.8)
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, -1.6, 1.6, 0.45, 0.0, w, 10, {}, -1.0, s * 1.4)                          # stretcher pods
		L.cylf(pt, T, 1.6, 2.1, 0.45, 0.0, w, 10, {}, 0.15, s * 1.4)
		M.dpoly(pt, T, [Vector3(0.5, s * 1.4 - 0.25, 0.45), Vector3(1.4, s * 1.4 - 0.25, 0.45), Vector3(1.4, s * 1.4 + 0.25, 0.45), Vector3(0.5, s * 1.4 + 0.25, 0.45)],
			Color8(40, 62, 74), Vector3(0, 0, 1))
		L.cylf(pt, T, -3.9, -3.0, 0.5, 0.35, L.rp(HD), 10, {}, -1.0, s * 0.8)                  # thrusters
		_prop(pt, T, Vector3(-3.92, s * 0.8, 0.35), 0.44)
		L.rod(pt, T, Vector3(-1.5, s * 1.2, -0.4), Vector3(1.5, s * 1.2, -0.4), 0.04, L.rp(DARK), 3)   # skids
		for f: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f, s * 1.0, -0.2), Vector3(f, s * 1.2, -0.4), 0.03, L.rp(DARK), 3)
	M.dpoly(pt, T, [Vector3(-0.15, -0.5, 0.61), Vector3(0.25, -0.5, 0.61), Vector3(0.25, 0.5, 0.61), Vector3(-0.15, 0.5, 0.61)], RED, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(-0.45, -0.2, 0.61), Vector3(0.55, -0.2, 0.61), Vector3(0.55, 0.2, 0.61), Vector3(-0.45, 0.2, 0.61)], RED, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(-0.9, 1.87, -0.15), Vector3(-0.2, 1.87, -0.15), Vector3(-0.2, 1.87, 0.15), Vector3(-0.9, 1.87, 0.15)], TEAMG, Vector3(0, 1, 0), true)
	M.dpx(pt, T, Vector3(3.1, 0.0, 0.1), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(-2.9, 0.0, 0.7), RED)


## AH-10 Guardian: shield drone. A six-rotor carrier with the emitter slung under it: a ring of flat panels like the
## radar faces of a tank's hard-kill system, which here throw the protective field (drawn as a faint curved wall in
## front of it). The field is the game's own technology; the carrier and panels are ordinary hardware.
static func guardian(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 0.16, 0.22, L.rp(HH), 8)
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var c := Vector3(cos(a), sin(a), 0) * 0.62 + Vector3(0, 0, 0.1)
		L.rod(pt, T, Vector3(0, 0, 0.08), c, 0.03, L.rp(HD), 4)
		L.cylz(pt, T, c.x, c.y, 0.08, 0.2, 0.045, L.rp(DARK), 5)
		V._rotor(pt, T, c + Vector3(0, 0, 0.11), 0.26, a)
	L.rod(pt, T, Vector3(0, 0, 0.0), Vector3(0, 0, -0.25), 0.05, L.rp(HD), 4)
	L.cylz(pt, T, 0.0, 0.0, -0.5, -0.25, 0.3, L.rp(HP), 6)
	for k in 6:
		var a := TAU * k / 6.0
		M.dpx(pt, T, Vector3(cos(a) * 0.31, sin(a) * 0.31, -0.38), CYAN, Vector3(cos(a), sin(a), 0))
	V._team(pt, T, -0.12, 0.12, 0.12, 0.17)
	var fd := M.part(S, 2)
	for k in 8:
		var a := -0.9 + k * 0.225
		var b := a + 0.225
		M.dpoly(fd, T, [Vector3(cos(a) * 1.7, sin(a) * 1.7, -1.3), Vector3(cos(b) * 1.7, sin(b) * 1.7, -1.3), Vector3(cos(b) * 1.7, sin(b) * 1.7, 0.6), Vector3(cos(a) * 1.7, sin(a) * 1.7, 0.6)],
			Color(0.47, 0.86, 1.0, 0.2))
		M.dline(fd, T, Vector3(cos(a) * 1.7, sin(a) * 1.7, 0.6), Vector3(cos(b) * 1.7, sin(b) * 1.7, 0.6), Color(0.6, 0.9, 1.0, 0.7))
		M.dline(fd, T, Vector3(cos(a) * 1.7, sin(a) * 1.7, -1.3), Vector3(cos(b) * 1.7, sin(b) * 1.7, -1.3), Color(0.6, 0.9, 1.0, 0.5))


## Filled circle facing forward at c (intakes, lenses, nozzles).
static func _fdisc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 10, back := false) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(0, cos(TAU * i / n), sin(TAU * i / n)) * r)
	M.dpoly(pt, T, pts, col, Vector3(-1.0 if back else 1.0, 0, 0))
