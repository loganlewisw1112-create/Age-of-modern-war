extends RefCounted
## G12 ART-02: design models for the 10 vehicles and 7 aircraft of assets/art/shared_roster.json that borrow another
## definition's sprite today, plus one new unit proposal (the drone bomber, two load-outs). Metre-scale models on the project kit (tools/art/g12_lib.gd); one builder per definition,
## each with its own hull and outline. Design proposals for the owner's review: nothing here is wired into the game.
const MZ12 = preload("res://tools/art/muzzle12.gd")
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const CGH := Color8(100, 108, 98)     # Counter-Ghost hull: Human A grey-green
const CGD := Color8(72, 78, 76)
const SLATE := Color8(72, 80, 94)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const OCHRE := Color8(168, 138, 70)
const WOOD := Color8(132, 104, 70)
const TAN := Color8(150, 112, 72)
const PALE := Color8(176, 176, 160)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const GLASS := Color8(70, 120, 140)
const TEAMG := Color8(152, 152, 152)
const DISC := Color(0.78, 0.84, 0.78, 0.24)
const BLADE := Color(0.14, 0.15, 0.14, 0.7)
const ALT := 3.2   # metres above ground the aircraft are drawn at

## [definition id, label, borrowed-from label, class]
const VEHICLES := [
	["a_cg_apc", "BULWARK APC", "WAS: STRIKE APC"], ["a_cg_exo_mule", "EXO MULE", "WAS: MAINT DRONE"],
	["a_cg_ghost_runner", "QRF GHOST-RUNNER", "WAS: UGV"], ["a_cg_net_ugv", "NET LAUNCHER UGV", "WAS: COALITION RUNNER"],
	["a_cg_seismic_crawler", "SEISMIC CRAWLER", "WAS: APC"], ["a_cg_suit_cage_truck", "SUIT CAGE TRUCK", "WAS: B RECOVERY TRUCK"],
	["a_cg_tracker", "CG TRACKER DOG", "WAS: ROBOT DOG"], ["a_cg_ward_coach", "WARD COACH", "WAS: TACTICAL APC"],
	["a_g71_heavy_mech", "HEAVY BATTLE MECH", "WAS: EXO TROOPER"], ["a_g71_light_mech", "LIGHT MECH", "WAS: EXO RIFLE"]]
const AIRCRAFT := [
	["a_cg_cap_knife", "CAP KNIFE", "WAS: INTERCEPTOR"], ["a_cg_decoy_flare", "DECOY FLARE DRONE", "WAS: FPV DRONE"],
	["a_cg_medevac_hook", "MEDEVAC HOOK", "WAS: MEDEVAC HELI"], ["a_cg_qrf_vtol", "QRF INSERT VTOL", "WAS: VTOL DROPSHIP"],
	["a_cg_sensor_drone", "CG SENSOR DRONE", "WAS: RECON DRONE"], ["a_cg_shade_dart", "SHADE DART", "WAS: STRIKE DRONE"],
	["a_cg_watch_rotor", "WATCH ROTOR", "WAS: ATTACK HELI"]]
## New unit proposals that are not in shared_roster.json (no definition yet): [key, label, note]
const NEW_AIRCRAFT := [
	["new_drone_bomber_bombs", "DRONE BOMBER: BOMB LOAD", "NEW UNIT (PROPOSAL)"],
	["new_drone_bomber_swarm", "DRONE BOMBER: SWARM LOAD", "NEW UNIT (PROPOSAL)"]]


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	match id:
		"a_cg_apc": apc(S, T, a)
		"a_cg_exo_mule": mule(S, T, a)
		"a_cg_ghost_runner": runner(S, T, a)
		"a_cg_net_ugv": net_ugv(S, T, a)
		"a_cg_seismic_crawler": seismic(S, T, a)
		"a_cg_suit_cage_truck": cage_truck(S, T, a)
		"a_cg_tracker": dog(S, T, a)
		"a_cg_ward_coach": coach(S, T, a)
		"a_g71_heavy_mech": heavy_mech(S, T, a)
		"a_g71_light_mech": light_mech(S, T, a)
		"a_cg_cap_knife": knife(S, M.sub(T, Vector3(0, 0, ALT)), a)
		"a_cg_decoy_flare": decoy(S, M.sub(T, Vector3(0, 0, 2.0)), a)
		"a_cg_medevac_hook": hook(S, M.sub(T, Vector3(0, 0, ALT)), a)
		"a_cg_qrf_vtol": vtol(S, M.sub(T, Vector3(0, 0, ALT)), a)
		"a_cg_sensor_drone": sensor_drone(S, M.sub(T, Vector3(0, 0, 2.0)), a)
		"a_cg_shade_dart": dart(S, M.sub(T, Vector3(0, 0, ALT)), a)
		"a_cg_watch_rotor": watch(S, M.sub(T, Vector3(0, 0, ALT)), a)
		"new_drone_bomber_bombs": bomber(S, M.sub(T, Vector3(0, 0, ALT + 3.3)), 0)
		"new_drone_bomber_swarm": bomber(S, M.sub(T, Vector3(0, 0, ALT + 3.3)), 1)


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float, rc := 0.0) -> void:
	M.dpoly(pt, T, [Vector3(f0, rc - hw, z), Vector3(f1, rc - hw, z), Vector3(f1, rc + hw, z), Vector3(f0, rc + hw, z)], TEAMG,
		Vector3(0, 0, 1), true)


## Team marks on a helicopter tail: the stabilator top (f0..f1, half-span hw, at height z) and a band on each side
## of the fin (z0..z1, at +-y), so the colour shows from above and from either side.
static func _team_tail(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float, z0: float, z1: float, y: float) -> void:
	_team(pt, T, f0, f1, hw, z)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(f0, s * y, z0), Vector3(f1, s * y, z0), Vector3(f1 - 0.3, s * y, z1), Vector3(f0 - 0.3, s * y, z1)], TEAMG,
			Vector3(0, s, 0), true)


static func _ell(rw: float, zc: float, rh: float, n := 8) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * (i + 0.5) / n
		o.append(Vector2(cos(a) * rw, zc + sin(a) * rh))
	return o


## Close-out (CLOSE12, owner 2026-12-06: "finish everything else in g12"): set by tools/art/g12_roster.gd while it
## draws a body frame of an aircraft whose spin layer draws its rotors over that frame. The still blades are left
## out (the faint disc stays), so only the turning blades of the layer show. False everywhere else: every other
## caller draws exactly as before.
static var NOBLADE := false
## vtolfix12 (2026-12-08): the QRF VTOL's door gun stays on its pintle in every frame. Before, the body frames
## (idle, move, fire, landed, parked, idle12, move12) drew no gun; it appeared only in the fire12 and reload12
## frames. The muzzle table snaps each model tip to the drawn "fire" frame, so with no gun there the shot left a
## point on the hull (rows 1 and 5: 12.6 and 24 px from the gun tip). Owner approved 2026-12-08 ("Yes, draw it"):
## on, so every VTOL frame draws the gun. Tests may set it false to draw the old body frames.
static var DOOR_GUN12 := true


static func _rotor(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph := 0.4) -> void:
	var pts: Array = []
	for i in 16:
		pts.append(c + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * r)
	M.dpoly(pt, T, pts, DISC)
	if NOBLADE:
		return
	for i in 2:
		var a := ph + PI * 0.5 * i
		M.dline(pt, T, c - Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(a), sin(a), 0) * r, BLADE)


static func _circle(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 12) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r)
	M.dpoly(pt, T, pts, col, Vector3(0, 0, 1))


# ------------------------------------------------------------------ vehicles
## Bulwark APC: heavy tracked carrier after the Israeli Namer (a tank-chassis APC with a V belly, modular armour and
## Trophy active protection) in its combat-engineer fit with a dozer blade. Low sloped glacis, tall troop
## compartment, skirt armour, corner radar panels, a remote weapon station; our bulwark is the engineer blade grown
## into a three-panel armoured shield on push arms that the squad dismounts behind.
static func apc(S: Array, T: Dictionary, a := {}) -> void:
	_trk(S, T, -3.6, 3.2, 1.3, 0.62, 0.9, a)
	T = _hull(T, a, Vector3(0, 0, 1.3))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.bx(pt, T, -3.8, 3.5, -1.62, 1.62, 0.55, 1.75, sk, Vector3(1.7, 0.1, 0.06))             # hull with long glacis
	L.bx(pt, T, -3.8, 1.5, -1.5, 1.5, 1.75, 2.55, sk, Vector3(0.9, 0.12, 0.22))             # troop compartment
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.5, 2.6, s * 1.72 - 0.1, s * 1.72 + 0.1, 0.62, 1.62, L.rp(CGD))         # skirt armour
		L.bx(pt, T, 0.9, 1.3, s * 1.42 - 0.2, s * 1.42 + 0.2, 2.5, 2.95, L.rp(CGD), Vector3(0.1, 0.0, 0.0))   # APS radar panel
		M.dpoly(pt, T, [Vector3(1.31, s * 1.42 - 0.16, 2.56), Vector3(1.31, s * 1.42 + 0.16, 2.56), Vector3(1.22, s * 1.42 + 0.16, 2.9), Vector3(1.22, s * 1.42 - 0.16, 2.9)],
			PALE, Vector3(1, 0, 0.2))
		L.bx(pt, T, -1.9, -1.4, s * 1.5 - 0.22, s * 1.5 + 0.22, 2.55, 2.85, L.rp(DARK))       # APS launcher
		_whip(pt, T, Vector3(-3.5, s * 1.3, 2.45), Vector3(-3.5, s * 1.3, 4.0), 0.03, L.rp(DARK), 3, a)
	for i in 5:
		M.dline(pt, T, Vector3(-3.5 + (i + 1) * 1.0, 1.83, 0.62), Vector3(-3.5 + (i + 1) * 1.0, 1.83, 1.62), CGH, Vector3(0, 1, 0))
	for i in 4:
		M.dline(pt, T, Vector3(-3.0, 1.52, 1.95 + i * 0.12), Vector3(-1.8, 1.5, 1.95 + i * 0.12), Color8(34, 36, 36), Vector3(0, 1, 0.2))   # engine louvres
	M.dpoly(pt, T, [Vector3(2.35, -1.1, 1.52), Vector3(2.35, -0.3, 1.52), Vector3(1.95, -0.3, 1.72), Vector3(1.95, -1.1, 1.72)], Color8(40, 44, 44), Vector3(0.5, 0, 1))   # driver hatch
	M.dpx(pt, T, Vector3(2.2, -0.7, 1.62), GLASS, Vector3(0.5, 0, 1))
	_team(pt, T, -3.0, -1.9, 0.8, 2.57)
	L.cylz(pt, T, -0.9, -0.6, 2.55, 2.8, 0.42, L.rp(CGD), 8)                                # commander cupola
	M.dpx(pt, T, Vector3(-0.5, -0.6, 2.72), GLASS, Vector3(1, 0, 0))
	if a.has("exh"):                                                                        # engine exhaust over the louvres
		_puff(pt, T, Vector3(-2.4, 1.62, 2.0), _f(a, "exh"))
	var ld := _f(a, "ld")
	if ld > 0.0:                                                                            # reload: cupola hatch open, a fresh ammo can passed up
		_lid(pt, T, Vector3(-1.3, -0.95, 2.82), Vector3(-1.3, -0.25, 2.82), Vector3(1, 0, 0), 0.75, PI - 1.4 * _open(ld), CGD)
	var tu := M.part(S, 2)
	var Tt := _piv(T, Vector3(0.33, 0.55, 2.6), _f(a, "scan"))
	L.cylz(tu, Tt, 0.1, 0.55, 2.55, 2.7, 0.45, L.rp(CGD), 8)                                 # remote weapon station
	L.bx(tu, Tt, -0.25, 0.45, 0.3, 0.8, 2.7, 3.25, L.rp(CGD), Vector3(0.1, 0.05, 0.05))
	_gun(tu, _piv(Tt, Vector3(0.45, 0.55, 3.0), 0.0, _f(a, "elev")), Vector3(0.45, 0.55, 3.0), Vector3(2.2, 0.55, 3.05), 0.07, L.rp(DARK), 4, a, 0.22)
	L.bx(tu, Tt, -0.1, 0.3, 0.8, 1.1, 2.85, 3.2, L.rp(DARK))
	M.dpx(tu, Tt, Vector3(0.32, 0.95, 3.05), LENS, Vector3(1, 0, 0))
	if ld > 0.0:                                                                            # feed cover up, can travelling from the hatch into the feed
		_lid(tu, Tt, Vector3(-0.2, 0.32, 3.26), Vector3(-0.2, 0.78, 3.26), Vector3(1, 0, 0), 0.55, 1.25 * _open(ld), CGH)
		_can(tu, Tt, Vector3(-1.0, -0.45, 2.95).lerp(Vector3(-0.05, 0.12, 3.05), clampf(ld * 1.3, 0.0, 1.0)))
	var bw := M.part(S, 2)
	var arm: Array = L.rp(STEEL_D)
	for s: float in [-1.0, 1.0]:
		L.beam(bw, T, Vector3(2.2, s * 1.9, 1.0), Vector3(4.4, s * 1.9, 1.0), 0.22, 0.34, arm)   # push arm
		L.rod(bw, T, Vector3(2.9, s * 1.5, 1.7), Vector3(4.35, s * 1.6, 2.1), 0.1, L.rp(STEEL), 5)   # lift ram
		var an := Vector3(4.6, s * 1.55, 1.55)
		var b := Vector3(3.75, s * 2.95, 1.55)
		L.beam(bw, T, an, b, 0.2, 2.8, L.rp(CGD))                                              # raked wing panel
	L.bx(bw, T, 4.45, 4.7, -1.6, 1.6, 0.15, 2.95, L.rp(CGD))                                # centre panel
	M.dpoly(bw, T, [Vector3(4.72, -0.8, 2.2), Vector3(4.72, 0.8, 2.2), Vector3(4.72, 0.8, 2.42), Vector3(4.72, -0.8, 2.42)], Color8(22, 24, 24), Vector3(1, 0, 0))   # vision slot
	for i in 8:
		M.dpoly(bw, T, [Vector3(4.72, -1.6 + i * 0.4, 0.15), Vector3(4.72, -1.2 + i * 0.4, 0.15), Vector3(4.72, -1.2 + i * 0.4, 0.5),
			Vector3(4.72, -1.6 + i * 0.4, 0.5)], OCHRE if i % 2 == 0 else Color8(36, 36, 34), Vector3(1, 0, 0))
	M.dline(bw, T, Vector3(4.72, -1.6, 2.95), Vector3(4.72, 1.6, 2.95), STEEL, Vector3(1, 0, 0))
	for f: float in [-0.6, 0.6]:
		M.dpx(bw, T, Vector3(4.73, f, 1.4), STEEL, Vector3(1, 0, 0))


## Exo Mule: four-legged walking load carrier. A flat cargo back on legs, no cab and no head.
static func mule(S: Array, T: Dictionary, a := {}) -> void:
	for sf in [-1.0, 1.0]:
		for sr in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 0.85, sr * 0.45, 1.15)
			var knee := Vector3(sf * 0.85 - 0.3, sr * 0.62, 0.62)
			var foot := Vector3(sf * 0.85 + 0.05, sr * 0.6, 0.06)
			var pz := 0.0
			if not a.is_empty():                                  # MOTION12 lateral-sequence walk LH, LF, RH, RF (duty 0.75)
				var l := (0 if sr > 0.0 else 2) + (1 if sf > 0.0 else 0)
				var h2 := _hp(_body12(a, "mule", "trot"), Vector3(0, 0, 1.2), hip)
				var f2 := _foot12(a, "mule", l, foot)
				knee = _ik(h2, f2, hip.distance_to(knee), knee.distance_to(foot), knee - (hip + foot) * 0.5)
				hip = h2
				pz = f2.z - foot.z
				foot = f2
			L.beam(lg, T, hip, knee, 0.2, 0.2, L.rp(CGD))
			L.rod(lg, T, knee, foot, 0.08, L.rp(STEEL))
			L.cylz(lg, T, foot.x, foot.y, pz, 0.08 + pz, 0.16, L.rp(DARK), 6)
	T = _hull(T, _body12(a, "mule", "trot"), Vector3(0, 0, 1.2))
	var pt := M.part(S, 2)
	L.bx(pt, T, -1.25, 1.25, -0.5, 0.5, 1.05, 1.4, L.rp(CGH), Vector3(0.1, 0.1, 0.0))
	var Ts := _piv(T, Vector3(1.25, 0.0, 1.23), _f(a, "scan") * 1.5)                         # sensor head looks round
	L.bx(pt, Ts, 1.25, 1.5, -0.22, 0.22, 1.1, 1.36, L.rp(DARK))
	M.dpx(pt, Ts, Vector3(1.52, 0.0, 1.25), LENS)
	L.bx(pt, T, -1.1, -0.1, -0.46, 0.46, 1.4, 2.05, L.rp(WOOD))                             # crate
	L.bx(pt, T, 0.05, 0.9, -0.42, 0.42, 1.4, 1.8, L.rp(DARK))                               # battery case
	L.bx(pt, T, -0.9, -0.3, -0.3, 0.3, 2.05, 2.35, L.rp(CGD))                               # bedroll box
	M.dline(pt, T, Vector3(-0.6, 0.47, 1.4), Vector3(-0.6, 0.47, 2.05), DARK, Vector3(0, 1, 0))
	_team(pt, T, 0.2, 0.75, 0.3, 1.82)
	for s in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-1.2, s * 0.5, 1.4), Vector3(-1.2, s * 0.5, 1.85), 0.03, L.rp(STEEL), 3)
		L.rod(pt, T, Vector3(1.2, s * 0.5, 1.4), Vector3(1.2, s * 0.5, 1.85), 0.03, L.rp(STEEL), 3)


## QRF Ghost-Runner: light squad carrier after the GM Defense Infantry Squad Vehicle. Pickup chassis, no doors, no
## skin above the sills: an open tube roll cage over nine empty seats (two front, three mid, two rear, and two that
## face out over the tail), a swing-arm machine gun and a spare wheel on the cage. Our addition: a silent hybrid
## drive pack in the bed.
static func runner(S: Array, T: Dictionary, a := {}) -> void:
	for f: float in [1.75, -1.6]:
		for s: float in [-1.0, 1.0]:
			_wh(S, T, f, s * 1.0, 0.48, 0.36, a, f > 0.0)
	T = _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.bx(pt, T, -2.6, 2.7, -0.92, 0.92, 0.5, 0.98, sk, Vector3(0.25, 0.1, 0.04))           # tub / sills
	L.bx(pt, T, 1.15, 2.65, -0.9, 0.9, 0.98, 1.34, sk, Vector3(0.7, 0.0, 0.12))             # bonnet
	M.dpoly(pt, T, [Vector3(2.72, -0.6, 0.62), Vector3(2.72, 0.6, 0.62), Vector3(2.72, 0.6, 0.92), Vector3(2.72, -0.6, 0.92)], Color8(30, 32, 30),
		Vector3(1, 0, 0))                                                                    # grille
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(2.73, s * 0.76, 0.84), HOT, Vector3(1, 0, 0))
		L.rod(pt, T, Vector3(2.7, s * 0.7, 0.55), Vector3(2.95, s * 0.7, 0.55), 0.05, L.rp(DARK), 3)
	L.rod(pt, T, Vector3(2.95, -0.8, 0.55), Vector3(2.95, 0.8, 0.55), 0.06, L.rp(DARK), 4)   # bumper bar
	_team(pt, T, 1.5, 2.2, 0.55, 1.36)
	L.bx(pt, T, -2.55, -1.35, -0.3, 0.3, 0.98, 1.28, L.rp(CGD))                             # drive pack between the tail seats
	M.dpx(pt, T, Vector3(-1.33, 0.0, 1.15), LENS, Vector3(1, 0, 0))
	var web: Array = L.rp(Color8(58, 56, 48))
	for e: Array in [[0.55, -0.45], [0.55, 0.45], [-0.4, -0.55], [-0.4, 0.0], [-0.4, 0.55], [-1.15, -0.5], [-1.15, 0.5]]:   # empty seats, facing forward
		L.bx(pt, T, e[0] - 0.05, e[0] + 0.4, e[1] - 0.22, e[1] + 0.22, 0.98, 1.14, web)
		L.bx(pt, T, e[0] - 0.14, e[0] - 0.05, e[1] - 0.22, e[1] + 0.22, 1.0, 1.72, web)
		M.dline(pt, T, Vector3(e[0] - 0.04, e[1] - 0.12, 1.2), Vector3(e[0] - 0.04, e[1] + 0.12, 1.66), OCHRE, Vector3(1, 0, 0))   # harness
	for s: float in [-1.0, 1.0]:                                                            # two tail seats facing out
		L.bx(pt, T, -2.4, -1.9, s * 0.5, s * 0.92, 0.98, 1.14, web)
		L.bx(pt, T, -2.4, -1.9, s * 0.4 - 0.05, s * 0.4 + 0.05, 1.0, 1.72, web)
	var cg := M.part(S, 2)
	var tb: Array = L.rp(STEEL_D)
	for s: float in [-1.0, 1.0]:
		L.rod(cg, T, Vector3(1.15, s * 0.86, 1.3), Vector3(0.85, s * 0.84, 2.3), 0.07, tb, 4)   # A pillar
		L.rod(cg, T, Vector3(0.85, s * 0.84, 2.3), Vector3(-1.3, s * 0.84, 2.38), 0.07, tb, 4)  # roof rail
		L.rod(cg, T, Vector3(-0.1, s * 0.88, 0.98), Vector3(-0.1, s * 0.84, 2.34), 0.07, tb, 4) # B hoop
		L.rod(cg, T, Vector3(-1.3, s * 0.84, 2.38), Vector3(-1.5, s * 0.88, 0.98), 0.07, tb, 4) # C hoop
		L.rod(cg, T, Vector3(-1.3, s * 0.84, 2.38), Vector3(-2.55, s * 0.84, 1.3), 0.06, tb, 4)  # tail brace
		L.rod(cg, T, Vector3(1.15, s * 0.9, 1.05), Vector3(-1.5, s * 0.9, 1.05), 0.05, tb, 3)   # side bar instead of a door
	for f: float in [0.85, -0.1, -1.3]:
		L.rod(cg, T, Vector3(f, -0.84, 2.34), Vector3(f, 0.84, 2.34), 0.07, tb, 4)
	L.rod(cg, T, Vector3(0.85, 0.84, 2.3), Vector3(1.0, 1.25, 2.0), 0.05, L.rp(DARK), 3)    # swing arm
	var Tm := _piv(T, Vector3(1.0, 1.25, 2.0), _f(a, "scan"), _f(a, "elev"))
	_gun(cg, Tm, Vector3(0.6, 1.25, 2.02), Vector3(1.95, 1.25, 2.02), 0.05, L.rp(DARK), 3, a, 0.12)  # machine gun
	var bz := 0.0                                                                           # belt box unclipped, dropped, the new one lifted in
	var by := 0.0
	var rl := _f(a, "ld")
	if rl > 0.0:
		bz = -0.45 if rl < 0.35 else (-0.2 if rl < 0.65 else 0.0)
		by = 0.3 if rl < 0.65 else 0.0
	L.bx(cg, Tm, 0.7, 1.0, 1.15 + by, 1.4 + by, 1.85 + bz, 2.0 + bz, L.rp(OCHRE))
	L.cylz(cg, T, -0.7, 0.0, 2.4, 2.62, 0.46, L.rp(Color8(40, 40, 38)), 10)                 # spare on the cage roof
	L.cylz(cg, T, -0.7, 0.0, 2.62, 2.65, 0.22, L.rp(Color8(96, 100, 92)), 8)
	var tip := _whip(cg, T, Vector3(-1.3, -0.84, 2.38), Vector3(-1.5, -0.84, 3.7), 0.03, L.rp(DARK), 3, a)   # whip aerial
	M.dpx(cg, T, Vector3(-1.5, -0.84, 3.75) + (tip - Vector3(-1.5, -0.84, 3.7)), RED)
	if a.has("rec"):                                                                        # spent cases thrown out of the gun
		for j in 2:
			M.dpx(cg, Tm, Vector3(1.0 - 0.1 * j, 1.45 + 0.25 * _f(a, "rec") + 0.15 * j, 2.0 - 0.2 * j), OCHRE)


## Net Launcher UGV: small unmanned four-wheeler carrying a cluster of four fat net mortars.
static func net_ugv(S: Array, T: Dictionary, a := {}) -> void:
	for f in [0.72, -0.72]:
		for s in [-1.0, 1.0]:
			_wh(S, T, f, s * 0.62, 0.36, 0.3, a, f > 0.0)
	T = _hull(T, a, Vector3(0, 0, 0.6))
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.15, 1.15, -0.48, 0.48, 0.35, 0.82, L.rp(CGH), Vector3(0.25, 0.1, 0.05))
	_team(pt, T, 0.55, 0.95, 0.3, 0.84)
	var ln := M.part(S, 2)
	var ld := _f(a, "ld")
	var Tl := _piv(T, Vector3(-0.1, 0.0, 0.9), _f(a, "scan") + 0.35 * sin(PI * ld))           # launcher head turns to the loading side
	L.cylz(ln, Tl, -0.1, 0.0, 0.82, 0.95, 0.42, L.rp(CGD), 8)
	var ax := Vector3(0.62, 0.0, 0.78)
	var dn := ax.normalized()
	var k := _f(a, "rec") * 0.12                                                            # the tube pack kicks back along its axis
	var fired := a.has("rec") or (a.has("ld") and ld < 0.8)
	for i in 2:
		for j in 2:
			var c := Vector3(-0.1 + i * 0.3, -0.2 + j * 0.4, 1.45 + i * 0.1) - dn * k
			M.cyl(ln, Tl, c, ax, 0.19, 0.55, 8, L.rp(DARK), {"cap_t": 0})
			if not (fired and i == 1 and j == 0):
				M.dpx(ln, Tl, c + ax.normalized() * 0.57, OCHRE)
	L.rod(ln, T, Vector3(-0.95, 0.0, 0.82), Vector3(-0.95, 0.0, 1.9), 0.04, L.rp(STEEL_D), 3)
	L.bx(ln, T, -1.05, -0.8, -0.14, 0.14, 1.9, 2.1, L.rp(DARK))
	M.dpx(ln, T, Vector3(-0.78, 0.0, 2.0), LENS)
	var mz := Vector3(0.2, -0.2, 1.55) + dn * 0.57
	if a.has("rec"):                                                                        # the net leaves the upper tube and spreads
		var fp := _f(a, "fire")
		_flash(ln, Tl, mz, dn, _f(a, "flash") * 0.4)
		var nc := mz + dn * (0.15 + 0.2 * fp)
		var nr := 0.1 + 0.14 * fp
		var pts: Array = []
		for q in 8:
			pts.append(nc + Vector3(-sin(TAU * q / 8.0) * dn.z, cos(TAU * q / 8.0), sin(TAU * q / 8.0) * dn.x) * nr)
		M.dpoly(ln, Tl, pts, Color8(196, 186, 140))
		M.dline(ln, Tl, pts[0], pts[4], Color8(120, 110, 80))
		M.dline(ln, Tl, pts[2], pts[6], Color8(120, 110, 80))
		_smoke(ln, Tl, mz - dn * 0.2, _f(a, "smoke"), 0.45)
	if ld > 0.0:                                                                            # a fresh net canister slides into the empty tube
		var cc := mz + dn * (0.25 * (1.0 - ld))
		M.cyl(ln, Tl, cc + dn * 0.12, ax, 0.15, 0.14, 8, L.rp(OCHRE))


## Seismic Crawler: tracked sensor carrier. A thumper tower hangs off the tail over a ground plate; cable drum amidships.
static func seismic(S: Array, T: Dictionary, a := {}) -> void:
	_trk(S, T, -2.4, 2.6, 1.05, 0.5, 0.7, a)
	T = _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.6, 2.8, -1.25, 1.25, 0.55, 1.35, L.rp(CGH), Vector3(0.6, 0.15, 0.15))
	L.bx(pt, T, 0.9, 2.2, -1.1, 1.1, 1.35, 2.0, L.rp(CGH), Vector3(0.45, 0.1, 0.12))
	L.glass(pt, T, Vector3(1.05, 1.0, 1.55), Vector3(1.75, 1.0, 1.55), Vector3(1.65, 0.98, 1.85), Vector3(1.05, 0.98, 1.85), Vector3(0, 1, 0))
	_team(pt, T, 1.0, 1.6, 0.6, 2.02)
	L.cylr(pt, T, -0.5, 1.95, -0.55, 0.55, 0.55, L.rp(DARK), 10)                            # geophone cable drum
	for s in [-1.0, 1.0]:
		L.cylr(pt, T, -0.5, 1.95, s * 0.55, s * 0.63, 0.66, L.rp(OCHRE), 10)
	if not a.is_empty():                                                                    # drum spokes turn as cable pays out
		var dr := _f(a, "ph") / 0.55 + _f(a, "t") * PI
		for j in 3:
			var t := dr + TAU * j / 3.0
			M.dline(pt, T, Vector3(-0.5, 0.64, 1.95), Vector3(-0.5 + cos(t) * 0.6, 0.64, 1.95 + sin(t) * 0.6), STEEL, Vector3(0, 1, 0))
		if a.has("exh"):
			_puff(pt, T, Vector3(1.6, -0.9, 2.05), _f(a, "exh"))
	var tw := M.part(S, 2)
	var mz := 0.0                                                                           # thumper: the drop mass is winched up, then falls
	if a.has("idle"):
		mz = 0.75 * _f(a, "t") / 0.67
	elif a.has("ph") and not a.has("turn"):
		mz = 0.9
	for s in [-1.0, 1.0]:
		L.bx(tw, T, -3.7, -2.5, s * 0.6 - 0.1, s * 0.6 + 0.1, 1.0, 1.25, L.rp(CGD))          # tail arms
		L.rod(tw, T, Vector3(-3.5, s * 0.6, 1.25), Vector3(-3.5, s * 0.6, 4.4), 0.09, L.rp(STEEL_D))
	L.bx(tw, T, -3.75, -3.25, -0.75, 0.75, 4.4, 4.7, L.rp(OCHRE))                           # crosshead
	L.bx(tw, T, -3.85, -3.15, -0.45, 0.45, 2.7 + mz, 3.6 + mz, L.rp(STEEL_D))               # drop mass
	L.rod(tw, T, Vector3(-3.5, 0.0, 2.7 + mz), Vector3(-3.5, 0.0, 0.2 + mz * 0.3), 0.12, L.rp(STEEL))
	L.cylz(tw, T, -3.5, 0.0, mz * 0.3, 0.2 + mz * 0.3, 0.75, L.rp(STEEL_D), 10)             # ground plate (lifted to travel)
	for i in 6:
		L.rod(pt, T, Vector3(-2.2 + i * 0.3, 1.27, 1.35), Vector3(-2.2 + i * 0.3, 1.27, 1.75), 0.03, L.rp(STEEL), 3)   # geophone stakes


## Suit Cage Truck: straddle carrier. A tall four-legged portal on wheel bogies that drives over a sealed containment
## capsule and carries it slung between its legs; the cab rides on top.
static func cage_truck(S: Array, T: Dictionary, a := {}) -> void:
	for f: float in [-2.7, 2.7]:
		for s: float in [-1.0, 1.0]:
			_wh(S, T, f - 0.45, s * 1.55, 0.5, 0.45, a, f > 0.0)
			_wh(S, T, f + 0.45, s * 1.55, 0.5, 0.45, a, f > 0.0)
	T = _hull(T, a, Vector3(0, 0, 1.0))
	var pt := M.part(S, 1)
	var fr: Array = L.rp(OCHRE)
	for f: float in [-2.7, 2.7]:
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, f - 0.9, f + 0.9, s * 1.55 - 0.22, s * 1.55 + 0.22, 0.8, 1.15, L.rp(CGD))   # bogie
			L.beam(pt, T, Vector3(f, s * 1.55, 1.15), Vector3(f, s * 1.55, 4.3), 0.42, 0.42, fr)   # leg
		L.beam(pt, T, Vector3(f, -1.75, 4.5), Vector3(f, 1.75, 4.5), 0.45, 0.45, fr)
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(-3.0, s * 1.55, 4.5), Vector3(3.0, s * 1.55, 4.5), 0.45, 0.45, fr)
	var cap := M.part(S, 1)
	var T0 := T                                                                             # the capsule swings on its slings
	T = _piv(T, Vector3(0, 0, 4.3), 0.0, 0.03 * sin(TAU * _f(a, "t")) if a.has("ph") else 0.0, -0.06 * _f(a, "turn") + 0.02 * _f(a, "sway") * _f(a, "idle"))
	L.cylf(cap, T, -1.9, 1.9, 1.0, 2.2, L.rp(PALE), 14)                                    # containment capsule
	L.cylf(cap, T, 1.9, 2.35, 1.0, 2.2, L.rp(PALE), 14, {}, 0.55)
	L.cylf(cap, T, -2.35, -1.9, 0.55, 2.2, L.rp(PALE), 14, {}, 1.0)
	for f: float in [-1.3, 1.3]:
		L.ring(cap, T, f, 2.2, 1.0, DARK)
		L.ring(cap, T, f + 0.08, 2.2, 1.0, DARK)
	M.dpoly(cap, T, [Vector3(-0.6, 1.02, 2.1), Vector3(0.6, 1.02, 2.1), Vector3(0.6, 0.9, 2.65), Vector3(-0.6, 0.9, 2.65)], Color8(28, 30, 32),
		Vector3(0, 1, 0.3))
	for i in 5:
		M.dline(cap, T, Vector3(-0.5 + i * 0.25, 1.03, 2.1), Vector3(-0.5 + i * 0.25, 0.91, 2.65), STEEL, Vector3(0, 1, 0.3))   # barred port
	M.dpx(cap, T, Vector3(2.36, 0.0, 2.2), AMBER, Vector3(1, 0, 0))
	if a.has("idle") and int(round(_f(a, "t") * 3.0)) % 2 == 1:                             # containment beacon flashing
		L.cylz(cap, T, 0.0, 0.0, 2.2, 2.38, 0.14, L.rp(AMBER), 6)
		M.dpx(cap, T, Vector3(0.0, 0.0, 2.42), HOT)
	for f: float in [-1.3, 1.3]:
		for s: float in [-1.0, 1.0]:
			L.rod(cap, T, Vector3(f, s * 0.6, 3.0), Vector3(f, s * 1.2, 4.3), 0.07, L.rp(STEEL_D), 4)   # sling
	T = T0
	var cb := M.part(S, 2)
	L.bx(cb, T, 1.7, 3.2, 0.1, 1.75, 4.72, 5.9, L.rp(CGH), Vector3(0.4, 0.1, 0.1))         # cab on the top frame
	M.dpoly(cb, T, [Vector3(3.2, 0.25, 5.2), Vector3(3.2, 1.6, 5.2), Vector3(2.95, 1.55, 5.8), Vector3(2.95, 0.3, 5.8)], GLASS, Vector3(1, 0, 0.3))
	L.glass(cb, T, Vector3(1.9, 1.77, 5.2), Vector3(3.0, 1.77, 5.2), Vector3(2.8, 1.7, 5.8), Vector3(1.9, 1.7, 5.8), Vector3(0, 1, 0))
	_team(cb, T, 1.9, 2.7, 0.55, 5.92, 0.92)
	L.bx(cb, T, -2.9, -1.6, -1.2, 1.2, 4.72, 5.4, L.rp(CGD))                               # power pack
	L.rod(cb, T, Vector3(-2.6, -0.8, 5.4), Vector3(-2.6, -0.8, 6.3), 0.1, L.rp(DARK), 5)
	M.dpx(cb, T, Vector3(3.22, 0.9, 4.9), AMBER, Vector3(1, 0, 0))
	if a.has("exh"):
		_puff(cb, T, Vector3(-2.85 - 0.4 * _f(a, "exh"), -0.8, 5.85), _f(a, "exh"), 0.7, 0.0)


## CG Tracker Dog: a working dog in a sensor vest (shown here as a real dog; see the open question in the design notes).
static func dog(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var fur: Array = L.rp(TAN)
	var b := _body12(a, "dog", "dog")
	var c := Vector3(0, 0, 0.5)
	for sf in [-0.32, 0.28]:
		for s in [-1.0, 1.0]:
			if a.is_empty():
				L.rod(pt, T, Vector3(sf, s * 0.12, 0.42), Vector3(sf + 0.04, s * 0.12, 0.0), 0.05, fur, 4)
				continue
			# MOTION12 lateral-sequence walk LH, LF, RH, RF (duty 0.7)
			var l := (0 if s > 0.0 else 2) + (1 if sf > 0.0 else 0)
			var sh := _hp(b, c, Vector3(sf, s * 0.12, 0.42))
			var ft := _foot12(a, "dog", l, Vector3(sf + 0.04, s * 0.12, 0.0))
			var kn := _ik(sh, ft, 0.22, 0.22, Vector3(-1, 0, 0) if sf > 0.0 else Vector3(1, 0, 0))   # wrist bends back, stifle forward
			L.rod(pt, T, sh, kn, 0.05, fur, 4)
			L.rod(pt, T, kn, ft, 0.045, fur, 4)
	T = _hull(T, b, c)
	if b.has("fwd"):
		T = M.sub(T, Vector3(_f(b, "fwd"), 0, 0))
	L.bx(pt, T, -0.45, 0.38, -0.15, 0.15, 0.38, 0.66, fur)
	L.bx(pt, T, -0.25, 0.22, -0.17, 0.17, 0.4, 0.69, L.rp(CGD))                             # vest
	_team(pt, T, -0.2, 0.15, 0.12, 0.7)
	var hy := _f(a, "scan") * 2.5 + 0.7 * sin(4.0 * PI * _f(a, "ld"))                      # sniffing round; head shake after a bite
	var hp := -0.4 * maxf(0.0, _f(a, "kick")) - 0.3 * sin(PI * _f(a, "ld")) + 0.06 * sin(TAU * _f(a, "gait")) * float(a.has("gait"))
	var Th := _piv(T, Vector3(0.32, 0.0, 0.6), hy, hp)
	L.beam(pt, Th, Vector3(0.32, 0.0, 0.6), Vector3(0.56, 0.0, 0.84), 0.16, 0.16, fur)
	L.bx(pt, Th, 0.48, 0.72, -0.1, 0.1, 0.78, 0.98, fur)
	L.bx(pt, Th, 0.72, 0.9, -0.05, 0.05, 0.78, 0.88, L.rp(DARK))
	for s in [-1.0, 1.0]:
		L.rod(pt, Th, Vector3(0.52, s * 0.07, 0.98), Vector3(0.5 - 0.06 * float(a.has("gait")), s * 0.09, 1.12), 0.03, L.rp(DARK), 3)
	if _f(a, "flash") > 0.0:                                                                # jaws open on the bite
		L.bx(pt, Th, 0.7, 0.88, -0.05, 0.05, 0.66, 0.74, L.rp(DARK))
		M.dpx(pt, Th, Vector3(0.88, 0.0, 0.78), WHITE)
	var tw := _f(a, "sway") * 0.16 + 0.12 * sin(TAU * 2.0 * _f(a, "gait"))                  # tail wags
	L.rod(pt, T, Vector3(-0.45, 0.0, 0.6), Vector3(-0.78, 0.0 + tw, 0.78 - absf(tw) * 0.3), 0.04, fur, 3)
	L.rod(pt, T, Vector3(-0.1, 0.0, 0.69), Vector3(-0.1, 0.0, 0.95), 0.025, L.rp(DARK), 3)
	M.dpx(pt, T, Vector3(-0.1, 0.0, 0.97), AMBER)


## Ward Coach: six-wheel mine-resistant personnel carrier after the M-ATV / Cougar class of MRAP. Long bonnet, tall
## V-bottomed crew capsule with small armoured windows and gun ports, side steps, a remote weapon station and two
## tall jammer aerials on the roof. Our addition: flat ward emitter panels at the four roof corners.
static func coach(S: Array, T: Dictionary, a := {}) -> void:
	for f: float in [2.75, -0.95, -2.45]:
		for s: float in [-1.0, 1.0]:
			_wh(S, T, f, s * 1.22, 0.66, 0.46, a, f > 0.0)
	T = _hull(T, a, Vector3(0, 0, 1.6))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(SLATE)
	L.bx(pt, T, -3.5, 3.7, -0.6, 0.6, 0.75, 1.15, L.rp(DARK))                               # chassis rails
	var full := PackedVector2Array([Vector2(1.26, 1.55), Vector2(1.18, 3.0), Vector2(0.95, 3.2), Vector2(-0.95, 3.2), Vector2(-1.18, 3.0),
		Vector2(-1.26, 1.55), Vector2(-0.5, 0.8), Vector2(0.5, 0.8)])
	var scr := PackedVector2Array([Vector2(1.2, 1.55), Vector2(1.14, 2.15), Vector2(0.95, 2.2), Vector2(-0.95, 2.2), Vector2(-1.14, 2.15),
		Vector2(-1.2, 1.55), Vector2(-0.5, 0.8), Vector2(0.5, 0.8)])
	M.loft(pt, T, [[-3.7, full], [1.05, full], [1.75, scr]], sk)                            # V-hull capsule, raked screen
	M.dpoly(pt, T, [Vector3(1.72, -0.85, 2.28), Vector3(1.72, 0.85, 2.28), Vector3(1.14, 0.88, 3.02), Vector3(1.14, -0.88, 3.02)], GLASS, Vector3(1, 0, 0.8))
	M.dline(pt, T, Vector3(1.43, 0.0, 2.3), Vector3(1.43, 0.0, 3.0), DARK, Vector3(1, 0, 0.8))
	L.bx(pt, T, 1.7, 3.75, -1.0, 1.0, 1.15, 2.12, sk, Vector3(0.55, 0.0, 0.14))             # bonnet
	for i in 4:
		M.dline(pt, T, Vector3(3.6 - i * 0.1, -0.6, 1.3 + i * 0.2), Vector3(3.6 - i * 0.1, 0.6, 1.3 + i * 0.2), Color8(30, 32, 34), Vector3(1, 0, 0.5))
	L.bx(pt, T, 3.75, 4.0, -1.2, 1.2, 0.85, 1.25, L.rp(DARK))                               # bumper
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(3.6, s * 0.85, 1.5), HOT, Vector3(1, 0, 0))
		L.bx(pt, T, 2.0, 3.5, s * 1.22 - 0.3, s * 1.22 + 0.3, 1.5, 1.6, L.rp(CGD), Vector3(0.3, 0.3, 0.0))   # front mudguard
		L.bx(pt, T, -3.3, -0.1, s * 1.22 - 0.3, s * 1.22 + 0.3, 1.5, 1.6, L.rp(CGD), Vector3(0.3, 0.3, 0.0)) # rear mudguard
		L.bx(pt, T, 0.2, 1.7, s * 1.32 - 0.16, s * 1.32 + 0.16, 0.85, 0.95, L.rp(STEEL_D))    # crew step
	var frame := Color8(36, 40, 46)
	for i in 3:                                                                             # armoured windows and gun ports
		var f0 := -3.0 + i * 1.3
		M.dpoly(pt, T, [Vector3(f0 - 0.08, 1.23, 2.2), Vector3(f0 + 0.78, 1.23, 2.2), Vector3(f0 + 0.78, 1.2, 2.82), Vector3(f0 - 0.08, 1.2, 2.82)], frame,
			Vector3(0, 1, 0.06))
		M.dpoly(pt, T, [Vector3(f0, 1.24, 2.28), Vector3(f0 + 0.7, 1.24, 2.28), Vector3(f0 + 0.7, 1.21, 2.74), Vector3(f0, 1.21, 2.74)], GLASS, Vector3(0, 1, 0.06))
		M.dpx(pt, T, Vector3(f0 + 0.35, 1.26, 1.95), Color8(24, 26, 28), Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(0.25, 1.24, 2.28), Vector3(0.85, 1.24, 2.28), Vector3(0.85, 1.21, 2.74), Vector3(0.25, 1.21, 2.74)], GLASS, Vector3(0, 1, 0.06))
	M.dline(pt, T, Vector3(0.1, 1.27, 1.6), Vector3(0.1, 1.2, 3.0), frame, Vector3(0, 1, 0.06))   # cab door seams
	M.dline(pt, T, Vector3(1.0, 1.27, 1.6), Vector3(1.0, 1.2, 3.0), frame, Vector3(0, 1, 0.06))
	M.dline(pt, T, Vector3(-3.6, 1.28, 1.58), Vector3(1.0, 1.28, 1.58), Color8(196, 164, 84), Vector3(0, 1, 0))   # ward corps stripe
	L.bx(pt, T, -0.4, 0.15, 1.05, 1.42, 0.95, 1.5, L.rp(CGD))                               # stowage bin between the axles
	L.rod(pt, T, Vector3(1.1, -1.28, 1.6), Vector3(1.1, -1.28, 3.5), 0.08, L.rp(DARK), 4)   # exhaust stack
	_team(pt, T, -3.3, -2.3, 0.7, 3.22)
	if a.has("exh"):
		_puff(pt, T, Vector3(1.1, -1.28, 3.5), _f(a, "exh"))
	var rf := M.part(S, 2)
	var Tr := _piv(T, Vector3(-0.5, 0.0, 3.3), _f(a, "scan"))
	L.cylz(rf, Tr, -0.5, 0.0, 3.2, 3.36, 0.5, L.rp(CGD), 8)                                  # remote weapon station
	L.bx(rf, Tr, -0.85, -0.2, -0.3, 0.3, 3.36, 3.9, L.rp(CGD), Vector3(0.08, 0.08, 0.05))
	_gun(rf, _piv(Tr, Vector3(-0.2, 0.12, 3.68), 0.0, _f(a, "elev")), Vector3(-0.2, 0.12, 3.68), Vector3(1.3, 0.12, 3.72), 0.06, L.rp(DARK), 4, a, 0.12)
	L.bx(rf, Tr, -0.65, -0.35, -0.6, -0.3, 3.5, 3.85, L.rp(DARK))
	M.dpx(rf, Tr, Vector3(-0.33, -0.45, 3.7), LENS, Vector3(1, 0, 0))
	var ld := _f(a, "ld")
	if ld > 0.0:                                                                            # roof hatch up, belt can passed to the gun's feed
		_lid(rf, T, Vector3(-2.2, -0.45, 3.31), Vector3(-2.2, 0.45, 3.31), Vector3(1, 0, 0), 0.7, PI - 1.4 * _open(ld), CGD)
		_lid(rf, Tr, Vector3(-0.85, 0.3, 3.9), Vector3(-0.2, 0.3, 3.9), Vector3(0, 1, 0), 0.5, 1.2 * _open(ld), CGH)
		_can(rf, Tr, Vector3(-2.6, 0.0, 3.5).lerp(Vector3(-0.5, 0.45, 3.75), clampf(ld * 1.3, 0.0, 1.0)), 1.3)
	for s: float in [-1.0, 1.0]:
		_whip(rf, T, Vector3(-3.3, s * 0.8, 3.2), Vector3(-3.3, s * 0.8, 5.3), 0.05, L.rp(DARK), 3, a)   # jammer aerials
		L.cylz(rf, T, -3.3, s * 0.8, 3.2, 3.6, 0.1, L.rp(STEEL_D), 5)
		for f: float in [0.75, -2.55]:                                                        # ward emitter panels
			L.bx(rf, T, f - 0.3, f + 0.3, s * 1.02 - 0.08, s * 1.02 + 0.08, 3.2, 3.62, L.rp(Color8(190, 198, 208)))
			M.dpx(rf, T, Vector3(f, s * 1.02 + s * 0.1, 3.42), LENS, Vector3(0, s, 0))
	L.bx(rf, T, -2.2, -1.5, -0.45, 0.45, 3.2, 3.3, L.rp(CGD))                               # roof escape hatch


## Heavy Battle Mech: four-legged gun walker. A low hull slung between four splayed legs carries a turret with one
## long cannon and a missile box on each cheek. Two crew, wider than it is tall.
static func heavy_mech(S: Array, T: Dictionary, a := {}) -> void:
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 1.3, sr * 1.5, 3.0)
			var knee := Vector3(sf * 2.9, sr * 3.0, 4.4)
			var foot := Vector3(sf * 3.5, sr * 3.6, 0.0)
			if not a.is_empty():                                  # MOTION12 lateral-sequence walk LH, LF, RH, RF; three feet always down
				var l: int = {"-1,1": 0, "1,1": 1, "-1,-1": 2, "1,-1": 3}["%d,%d" % [int(sf), int(sr)]]
				var h2 := _hp(_body12(a, "heavy", "walk4"), Vector3(0, 0, 3.0), hip)
				var f2 := _foot12(a, "heavy", l, foot)
				knee = _ik(h2, f2, hip.distance_to(knee), knee.distance_to(foot), knee - (hip + foot) * 0.5)
				hip = h2
				foot = f2
			L.beam(lg, T, hip, knee, 0.85, 0.85, L.rp(CGH))
			L.bx(lg, T, knee.x - 0.6, knee.x + 0.6, knee.y - 0.6, knee.y + 0.6, knee.z - 0.55, knee.z + 0.55, L.rp(CGD), Vector3(0.15, 0.15, 0.15))
			L.beam(lg, T, knee + Vector3(0, 0, -0.4), foot + Vector3(0, 0, 0.5), 0.7, 0.7, L.rp(CGH))
			L.rod(lg, T, hip + Vector3(0, 0, -0.5), knee + Vector3(sf * 0.2, sr * 0.2, -1.6), 0.12, L.rp(STEEL), 5)   # ram
			L.cylz(lg, T, foot.x, foot.y, foot.z, foot.z + 0.5, 0.85, L.rp(CGD), 8, {}, 0.55)
	T = _hull(T, _body12(a, "heavy", "walk4"), Vector3(0, 0, 3.0))
	var pt := M.part(S, 2)
	L.bx(pt, T, -2.1, 2.3, -1.7, 1.7, 2.2, 3.8, L.rp(CGH), Vector3(0.6, 0.4, 0.35))
	M.dpoly(pt, T, [Vector3(2.15, -0.9, 2.9), Vector3(2.15, 0.9, 2.9), Vector3(1.85, 0.8, 3.5), Vector3(1.85, -0.8, 3.5)], GLASS, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(-1.6, 1.72, 2.7), Vector3(1.9, 1.72, 2.7), CGD, Vector3(0, 1, 0))
	var tu := M.part(S, 3)
	T = _piv(T, Vector3(-0.2, 0.0, 4.1), _f(a, "scan"))                                    # turret traverse
	L.cylz(tu, T, -0.2, 0.0, 3.8, 4.1, 1.35, L.rp(STEEL_D), 10)
	L.bx(tu, T, -1.7, 1.3, -1.25, 1.25, 4.1, 5.2, L.rp(CGD), Vector3(0.7, 0.35, 0.25))
	_team(tu, T, -1.1, -0.2, 0.7, 5.22)
	L.bx(tu, T, 0.9, 1.7, -0.45, 0.45, 4.3, 5.0, L.rp(CGH))                                # mantlet
	var Tg := _piv(T, Vector3(1.3, 0.0, 4.65), 0.0, -_f(a, "elev") * 0.2 + _lag12(a, "heavy"))   # autoloader indexes the gun down; on the walk the gun lags the hull
	var k := _f(a, "rec") * 0.31                                                            # the cannon runs back in its cradle (M256: 305 mm)
	L.cylf(tu, Tg, 1.6 - k, 5.6 - k, 0.2, 4.65, L.rp(DARK), 8)                              # cannon
	L.cylf(tu, Tg, 5.6 - k, 6.2 - k, 0.32, 4.65, L.rp(STEEL_D), 8)
	if not a.is_empty():
		_flash(tu, Tg, Vector3(6.2 - k, 0.0, 4.65), Vector3(1, 0, 0), _f(a, "flash") * 0.5)
		_smoke(tu, Tg, Vector3(5.6, 0.0, 4.6), _f(a, "smoke"), 1.0)
		var ld := _f(a, "ld")
		if ld > 0.0:                                                                        # stub case thrown from the bustle port; cell lids up
			L.cylf(tu, T, -2.0 - 0.4 * ld, -1.65 - 0.4 * ld, 0.16, 4.7 - 0.7 * ld * ld, L.rp(OCHRE), 6)
			for s: float in [-1.0, 1.0]:
				_lid(tu, T, Vector3(-0.3, s * 1.6 - 0.4, 5.3), Vector3(-0.3, s * 1.6 + 0.4, 5.3), Vector3(1, 0, 0), 0.75, 0.9 * _open(ld), CGD)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, T, -1.2, 0.5, s * 1.6 - 0.4, s * 1.6 + 0.4, 4.3, 5.3, L.rp(CGH))            # missile box
		for i in 2:
			for j in 3:
				M.dpx(tu, T, Vector3(0.52, s * 1.6 - 0.2 + i * 0.4, 4.5 + j * 0.3), Color8(24, 24, 24), Vector3(1, 0, 0))
	L.cylz(tu, T, -0.9, -0.5, 5.2, 5.5, 0.38, L.rp(CGH), 8)                                # cupola
	L.rod(tu, T, Vector3(-1.5, 0.9, 5.2), Vector3(-1.5, 0.9, 6.4), 0.05, L.rp(DARK), 3)
	M.dpx(tu, T, Vector3(1.32, 0.9, 4.9), LENS, Vector3(1, 0, 0))


## Light Mech: open-frame rig. The pilot sits in the open inside a roll cage between two long legs; a rotary gun
## on the right arm, a grab claw on the left, a power pack with twin stacks on the back.
static func light_mech(S: Array, T: Dictionary, a := {}) -> void:
	var c := Vector3(-0.15, 0.0, 2.35)
	var b := a
	var gt := _f(a, "gait")
	if a.has("gait") or a.has("tstep"):       # MOTION12 biped walk: sinks onto each landing foot, highest over the stance leg, rolled toward it
		b = _body12(a, "light", "")
	elif a.has("shift"):                      # standing: weight rocks from foot to foot
		b = a.duplicate()
		b["roll"] = 0.03 * _f(a, "shift")
		b["lift"] = -0.02 * absf(_f(a, "shift"))
	var D := float(a.get("D", 1.6))
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		if b.is_empty():
			L.bx(lg, T, -0.35, 0.85, s * 0.7 - 0.28, s * 0.7 + 0.28, 0.0, 0.25, L.rp(CGD), Vector3(0.3, 0.1, 0.05))
			L.beam(lg, T, Vector3(0.15, s * 0.7, 0.25), Vector3(0.55, s * 0.7, 1.35), 0.3, 0.3, L.rp(STEEL_D))
			L.cylr(lg, T, 0.55, 1.35, s * 0.7 - 0.24, s * 0.7 + 0.24, 0.26, L.rp(OCHRE), 8)
			L.beam(lg, T, Vector3(0.55, s * 0.7, 1.35), Vector3(-0.15, s * 0.62, 2.35), 0.42, 0.42, L.rp(CGH))
			continue
		var an0 := Vector3(0.15, s * 0.7, 0.25)
		var kn0 := Vector3(0.55, s * 0.7, 1.35)
		var hp0 := Vector3(-0.15, s * 0.62, 2.35)
		var an := _foot12(a, "light", 0 if s > 0.0 else 1, an0)
		var o := an - an0
		var hp := _hp(b, c, hp0)
		var kn := _ik(hp, an, hp0.distance_to(kn0), kn0.distance_to(an0), kn0 - (hp0 + an0) * 0.5)
		var Tf := _piv(T, an0, 0.0, -0.5 * o.z, 0.0) if o.z > 0.0 else T       # toe hangs a little in the swing
		L.bx(lg, Tf, -0.35 + o.x, 0.85 + o.x, s * 0.7 - 0.28 + o.y, s * 0.7 + 0.28 + o.y, o.z, 0.25 + o.z, L.rp(CGD), Vector3(0.3, 0.1, 0.05))
		L.beam(lg, T, an, kn, 0.3, 0.3, L.rp(STEEL_D))
		L.cylr(lg, T, kn.x, kn.z, kn.y - 0.24, kn.y + 0.24, 0.26, L.rp(OCHRE), 8)
		L.beam(lg, T, kn, hp, 0.42, 0.42, L.rp(CGH))
	T = _hull(T, b, c)
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.6, 0.35, -0.85, 0.85, 2.2, 2.65, L.rp(CGD))                              # pelvis
	L.bx(pt, T, -1.0, -0.4, -0.7, 0.7, 2.65, 4.2, L.rp(CGH))                                # power pack
	_team(pt, T, -0.95, -0.45, 0.5, 4.22)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.8, s * 0.4, 4.2), Vector3(-1.0, s * 0.4, 5.0), 0.1, L.rp(DARK), 5)   # stacks
		if a.has("exh"):
			_puff(pt, T, Vector3(-1.25 - 0.3 * fposmod(_f(a, "exh") + (0.5 if s > 0.0 else 0.0), 1.0), s * 0.4, 4.55), fposmod(_f(a, "exh") + (0.5 if s > 0.0 else 0.0), 1.0), 0.7, 0.0)   # exhaust blown back off the stacks
		L.rod(pt, T, Vector3(-0.4, s * 0.75, 4.2), Vector3(0.75, s * 0.75, 4.45), 0.07, L.rp(OCHRE), 4)   # roll cage
		L.rod(pt, T, Vector3(0.75, s * 0.75, 4.45), Vector3(0.95, s * 0.75, 2.65), 0.07, L.rp(OCHRE), 4)
	L.rod(pt, T, Vector3(0.75, -0.75, 4.45), Vector3(0.75, 0.75, 4.45), 0.07, L.rp(OCHRE), 4)
	L.bx(pt, T, -0.1, 0.35, -0.28, 0.28, 2.65, 3.5, L.rp(Color8(104, 112, 84)))             # pilot
	var Tp := _piv(T, Vector3(0.18, 0.0, 3.5), _f(a, "scan") * 2.0)                       # pilot's head turns to look
	L.bx(pt, Tp, 0.0, 0.36, -0.2, 0.2, 3.5, 3.88, L.rp(Color8(60, 66, 60)))
	M.dpx(pt, Tp, Vector3(0.38, 0.0, 3.7), LENS, Vector3(1, 0, 0))
	L.bx(pt, T, 0.3, 0.8, -0.3, 0.3, 2.65, 2.9, L.rp(Color8(104, 112, 84)))
	var ar := M.part(S, 2)
	var sw := 0.08 * sin(TAU * gt) if a.has("gait") else 0.0                              # arms swing against the legs
	var Tg := T
	var Tc := T
	for s: float in [-1.0, 1.0]:
		var Ta := _piv(T, Vector3(0.0, s * 1.15, 3.6), s * sw, -_f(a, "elev") * (1.0 if s > 0.0 else 0.0) + _lag12(a, "light"))
		L.bx(ar, T, -0.4, 0.3, s * 1.15 - 0.3, s * 1.15 + 0.3, 3.55, 4.2, L.rp(CGH))         # shoulder
		L.beam(ar, Ta, Vector3(0.0, s * 1.15, 3.6), Vector3(0.9, s * 1.2, 2.95), 0.3, 0.3, L.rp(STEEL_D))
		if s > 0.0:
			Tg = Ta
		else:
			Tc = Ta
	var k := _f(a, "rec") * 0.14                                                            # the gun recoils into the arm
	L.cylf(ar, Tg, 0.8 - k, 1.5 - k, 0.3, 2.9, L.rp(CGD), 8, {}, -1.0, 1.2)                  # rotary gun
	L.cylf(ar, Tg, 1.5 - k, 2.9 - k, 0.17, 2.9, L.rp(DARK), 6, {}, -1.0, 1.2)
	M.dpx(ar, Tg, Vector3(2.92 - k, 1.2, 2.9), AMBER, Vector3(1, 0, 0))
	if a.has("rec") or a.has("flash"):                                                      # the barrel cluster turning
		var sp := _f(a, "rec") * 2.1 + _f(a, "ld") * 0.7
		for j in 3:
			M.dline(ar, Tg, L.ring_pt(1.55 - k, 2.9, 0.15, sp + TAU * j / 3.0, 1.2), L.ring_pt(2.85 - k, 2.9, 0.15, sp + TAU * j / 3.0, 1.2), STEEL)
		_flash(ar, Tg, Vector3(2.92 - k, 1.2, 2.9), Vector3(1, 0, 0), _f(a, "flash") * 0.35)
		_smoke(ar, Tg, Vector3(2.6, 1.2, 2.95), _f(a, "smoke"), 0.7)
	var ld := _f(a, "ld")
	if ld > 0.0:                                                                            # feed cover up, belt box carried from the pack
		_lid(ar, Tg, Vector3(0.8, 0.92, 3.2), Vector3(1.5, 0.92, 3.2), Vector3(0, 1, 0), 0.55, 1.3 * _open(ld), CGD)
		_can(ar, T, Vector3(-0.75, 0.95, 4.35).lerp(Vector3(1.1, 1.2, 3.35), clampf(ld * 1.25, 0.0, 1.0)))
	for z: float in [-0.3, 0.3]:
		var zz := z * (1.0 + 0.6 * ld)                                                      # the claw works while the gun reloads
		L.rod(ar, Tc, Vector3(0.9, -1.2, 2.95), Vector3(1.7, -1.2, 2.95 + zz), 0.08, L.rp(OCHRE), 4)   # claw
		L.rod(ar, Tc, Vector3(1.7, -1.2, 2.95 + zz), Vector3(2.1, -1.2, 2.95 + zz * 0.3), 0.07, L.rp(OCHRE), 4)


# ------------------------------------------------------------------ aircraft
## CAP Knife: twin-jet tail-sitter interceptor after the Anduril Roadrunner. A slim body with a seeker nose, two
## podded turbojets carried on short clipped wings, a cruciform tail and four landing legs folded back along the pods;
## it takes off and lands upright from its box (see CAP Strip) and flies like this.
static func knife(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	var zc := 1.1
	M.loft(pt, T, [[-2.7, _ell(0.3, zc, 0.3)], [-1.6, _ell(0.42, zc, 0.42)], [1.4, _ell(0.42, zc, 0.42)], [2.3, _ell(0.3, zc, 0.3)]], sk)
	M.loft(pt, T, [[2.3, _ell(0.3, zc, 0.3)], [2.9, _ell(0.16, zc, 0.16)], [3.2, _ell(0.03, zc, 0.03)]], L.rp(PALE))   # seeker dome
	M.dpx(pt, T, Vector3(3.2, 0.0, zc), LENS, Vector3(1, 0, 0))
	L.ring(pt, T, 2.3, zc, 0.3, DARK, 12)
	L.band(pt, T, 0.3, 1.0, zc, 0.42, PI * 0.2, PI * 0.8, TEAMG, true)
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(0.9, s * 0.35, zc + 0.05), Vector3(-1.9, s * 0.35, zc + 0.05), Vector3(-1.9, s * 2.2, zc + 0.05), Vector3(-0.9, s * 2.2, zc + 0.05)],
			Vector3(0, 0, -0.12), sk)                                                        # clipped wing
		L.cylf(pt, T, -2.1, 0.1, 0.34, zc - 0.05, L.rp(CGD), 10, {}, -1.0, s * 1.25)          # jet pod
		L.cylf(pt, T, 0.1, 0.45, 0.34, zc - 0.05, L.rp(CGD), 10, {}, 0.26, s * 1.25)
		var lip: Array = []
		for i in 10:
			lip.append(L.ring_pt(0.47, zc - 0.05, 0.22, TAU * i / 10.0, s * 1.25))
		M.dpoly(pt, T, lip, Color8(22, 24, 26), Vector3(1, 0, 0))                             # intake
		L.cylf(pt, T, -2.45, -2.1, 0.22, zc - 0.05, L.rp(DARK), 8, {}, 0.3, s * 1.25)         # vectoring nozzle
		M.dpx(pt, T, Vector3(-2.5, s * 1.25, zc - 0.05), HOT)
		M.dpx(pt, T, Vector3(-2.65, s * 1.25, zc - 0.05), AMBER)
		if not a.is_empty():                                                                # exhaust flame flickering out of the nozzle
			var fl := (0.45 + 0.4 * (0.5 + 0.5 * sin(TAU * (_f(a, "t") * 2.0 + _f(a, "rot") + 0.3 * s)))) * (1.3 if a.has("move") else 0.8)
			L.cylf(pt, T, -2.45 - fl, -2.45, 0.04, zc - 0.05, L.rp(AMBER), 6, {"edge": false}, 0.17, s * 1.25)
			L.cylf(pt, T, -2.45 - fl * 0.55, -2.45, 0.03, zc - 0.05, L.rp(HOT), 6, {"edge": false}, 0.1, s * 1.25)
		for q: float in [-1.0, 1.0]:                                                          # folded landing legs
			L.rod(pt, T, Vector3(-1.2, s * 1.25 + q * 0.3, zc - 0.05 + q * 0.12), Vector3(-3.1, s * 1.25 + q * 0.42, zc - 0.05 + q * 0.18), 0.04, L.rp(STEEL_D), 3)
		M.prism(pt, T, [Vector3(-1.7, s * 0.2, zc + 0.3), Vector3(-2.6, s * 0.2, zc + 0.25), Vector3(-2.9, s * 0.85, zc + 1.15), Vector3(-2.45, s * 0.85, zc + 1.15)],
			Vector3(0, s * 0.08, 0), sk)                                                     # upper tail fins
		M.prism(pt, T, [Vector3(1.9, s * 0.28, zc), Vector3(1.4, s * 0.3, zc), Vector3(1.25, s * 0.8, zc), Vector3(1.5, s * 0.8, zc)], Vector3(0, 0, -0.06), sk)
	M.dline(pt, T, Vector3(-1.5, 0.0, zc + 0.43), Vector3(1.3, 0.0, zc + 0.43), CGD, Vector3(0, 0, 1))
	if a.has("rec") or a.has("ld"):                                                         # internal cannon in the right wing root
		_gun(pt, T, Vector3(0.6, -0.42, zc + 0.02), Vector3(1.3, -0.42, zc + 0.02), 0.04, L.rp(DARK), 4, a, 0.1)
		var ld := _f(a, "ld")
		if ld > 0.0:                                                                        # gun-bay vent door open, cooling vapour
			_lid(pt, T, Vector3(0.3, -0.3, zc + 0.42), Vector3(0.3, 0.3, zc + 0.42), Vector3(1, 0, 0), 0.6, 1.2 * _open(ld), CGD)
			_smoke(pt, T, Vector3(0.6, 0.0, zc + 0.5), 0.3 + 0.6 * ld, 0.8)


## Decoy Flare Drone: a ring-frame quadcopter with a cluster of burning flare canisters slung underneath.
static func decoy(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.5, 0.62, 0.5, L.rp(DARK), 10)
	_circle(pt, T, Vector3(0, 0, 0.63), 0.34, Color8(96, 104, 96))
	_team(pt, T, -0.22, 0.22, 0.22, 0.64)
	for i in 4:
		var an := PI * 0.25 + PI * 0.5 * i
		if a.has("spin"):                                                                   # MOTION12 spin layer: two-blade props, pairs counter-rotating
			_spin12(pt, T, Vector3(cos(an) * 0.62, sin(an) * 0.62, 0.7), Vector3(1, 0, 0), Vector3(0, 1.0 if i % 2 == 0 else -1.0, 0), 0.3, an + _f(a, "spin") * PI, 2)
		elif not a.has("spin_off"):
			_rotor(pt, T, Vector3(cos(an) * 0.62, sin(an) * 0.62, 0.7), 0.3, an + _f(a, "rot") * PI * 0.5 * (1.0 if i % 2 == 0 else -1.0))   # props counter-rotate in pairs
	for i in 3:
		var an := TAU * i / 3.0
		L.cylz(pt, T, cos(an) * 0.14, sin(an) * 0.14, 0.12, 0.5, 0.08, L.rp(OCHRE), 5)
		M.dpx(pt, T, Vector3(cos(an) * 0.14, sin(an) * 0.14, 0.08), HOT)
		M.dpx(pt, T, Vector3(cos(an) * 0.14, sin(an) * 0.14, 0.0), Color8(255, 150, 58))
		if not a.is_empty():                                                                # burning flares: flame and sparks flicker
			var fk := 0.5 + 0.5 * sin(TAU * (_f(a, "t") * 3.0 + i / 3.0))
			M.dpx(pt, T, Vector3(cos(an) * 0.14, sin(an) * 0.14, 0.08), HOT if fk > 0.5 else Color8(255, 150, 58))
			M.dpx(pt, T, Vector3(cos(an) * 0.14, sin(an) * 0.14, 0.0), WHITE if fk > 0.5 else HOT)
			M.dline(pt, T, Vector3(cos(an) * 0.14, sin(an) * 0.14, 0.04), Vector3(cos(an) * 0.14 - 0.12 * fk, sin(an) * 0.14, 0.02), AMBER)


## Medevac Hook: medium rescue helicopter after the HH-60M medevac Black Hawk. Long cabin, twin engines in a roof
## doghouse, four-blade rotor, thin tail boom with a canted tail rotor and a stabilator, wheels, a nose sensor turret,
## and the external rescue hoist on a boom over the right cabin door.
## hookhoist12 (owner 2026-12-09: "fix the medevac hook the same way"): in every base frame both cabin doors are shut,
## the hoist boom is folded aft along the roof edge and there is no cable and no litter. The hoist is drawn only in
## the hoist12 frames (pose keys below, see hook_hoist12):
##   dr   right door open 0..1 (the leaf slides 1.8 m aft along the outside)
##   arm  hoist boom 0 folded aft .. 1 straight out over the hoist foot (HOOK12_FOOT)
##   lit  litter on the cable 0 just under the hoist head .. 1 on the ground (GZ12 under the hover)
##   csw  rotor-wash sway of the cable and litter -1..1;  spn  litter turn (radians) as it is winched up
##   cas  1 = the casualty lies strapped in the litter;  inn  0..1 the litter is pulled in through the door
static func hook(S: Array, T: Dictionary, a := {}) -> void:
	if _f(a, "hz") != 0.0:   # hookhoist12: the hoist frames hover HOOK12_HZ higher; the litter still reaches the ground (GZ12)
		T = M.sub(T, Vector3(0, 0, _f(a, "hz")))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-3.4, _ell(0.42, 2.05, 0.5)], [-2.0, _ell(1.0, 1.6, 0.95)], [1.9, _ell(1.0, 1.6, 0.95)], [3.0, _ell(0.85, 1.4, 0.72)],
		[3.9, _ell(0.4, 1.15, 0.36)]], sk)
	L.beam(pt, T, Vector3(-3.3, 0.0, 2.1), Vector3(-6.9, 0.0, 2.45), 0.42, 0.5, sk)        # tail boom
	M.prism(pt, T, [Vector3(-6.3, 0.07, 2.5), Vector3(-7.2, 0.07, 2.5), Vector3(-7.9, 0.07, 4.3), Vector3(-7.3, 0.07, 4.3)], Vector3(0, -0.14, 0), sk)
	M.prism(pt, T, [Vector3(-6.6, -1.5, 2.6), Vector3(-6.6, 1.5, 2.6), Vector3(-7.3, 1.5, 2.6), Vector3(-7.3, -1.5, 2.6)], Vector3(0, 0, -0.1), sk)   # stabilator
	_team_tail(pt, T, -7.25, -6.65, 1.45, 2.61, 2.7, 3.5, 0.08)
	var tr: Array = []
	for i in 12:
		tr.append(Vector3(-7.6 + cos(TAU * i / 12.0) * 1.0, 0.2, 4.1 + sin(TAU * i / 12.0) * 1.0))
	if a.has("spin"):                                                                       # MOTION12 spin layer: the tail rotor turns 3 x as fast as the main
		_spin12(pt, T, Vector3(-7.6, 0.2, 4.1), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.0, PI * 0.25 + _f(a, "spin") * 3.0 * PI * 0.5, 4, Vector3(0, 1, 0))
	elif a.has("spin_off"):
		pass
	else:
		M.dpoly(pt, T, tr, DISC, Vector3(0, 1, 0))                                           # tail rotor
	if a.has("spin") or a.has("spin_off") or NOBLADE:
		pass
	elif a.is_empty():
		M.dline(pt, T, Vector3(-8.3, 0.2, 3.4), Vector3(-6.9, 0.2, 4.8), BLADE, Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(-8.3, 0.2, 4.8), Vector3(-6.9, 0.2, 3.4), BLADE, Vector3(0, 1, 0))
	else:
		_tail_blades(pt, T, Vector3(-7.6, 0.2, 4.1), 0.99, PI * 0.25 + _f(a, "rot") * PI * 0.5)
	M.dpoly(pt, T, [Vector3(3.55, -0.45, 1.5), Vector3(3.55, 0.45, 1.5), Vector3(2.75, 0.62, 2.12), Vector3(2.75, -0.62, 2.12)], GLASS, Vector3(1, 0, 0.9))
	M.dline(pt, T, Vector3(3.15, 0.0, 1.5), Vector3(3.15, 0.0, 2.12), CGD, Vector3(1, 0, 0.9))
	M.dpoly(pt, T, [Vector3(1.9, 0.98, 1.6), Vector3(2.8, 0.86, 1.5), Vector3(2.7, 0.7, 2.15), Vector3(1.9, 0.78, 2.3)], GLASS, Vector3(0, 1, 0.4))   # cockpit door glass
	var lf := Color8(92, 100, 90)                                                           # hookhoist12: left cabin door shut
	M.dpoly(pt, T, [Vector3(-0.9, 1.02, 0.95), Vector3(0.9, 1.02, 0.95), Vector3(0.9, 0.84, 2.3), Vector3(-0.9, 0.84, 2.3)], lf, Vector3(0, 1, 0.2))
	M.dline(pt, T, Vector3(-0.9, 1.03, 0.95), Vector3(-0.9, 0.85, 2.3), CGD, Vector3(0, 1, 0.2))
	M.dline(pt, T, Vector3(0.9, 1.03, 0.95), Vector3(0.9, 0.85, 2.3), CGD, Vector3(0, 1, 0.2))
	M.dpoly(pt, T, [Vector3(-0.5, 0.95, 1.7), Vector3(0.3, 0.95, 1.7), Vector3(0.3, 0.88, 2.05), Vector3(-0.5, 0.88, 2.05)], GLASS, Vector3(0, 1.01, 0.2))
	_hook_door(pt, T, a)                                                                    # right cabin door (the hoist door)
	M.dpoly(pt, T, [Vector3(-2.3, 0.86, 1.2), Vector3(-1.1, 1.02, 1.2), Vector3(-1.1, 0.86, 2.2), Vector3(-2.3, 0.72, 2.2)], WHITE, Vector3(0, 1, 0.2))   # red cross panel
	M.dpoly(pt, T, [Vector3(-1.85, 0.94, 1.3), Vector3(-1.55, 0.98, 1.3), Vector3(-1.55, 0.84, 2.1), Vector3(-1.85, 0.8, 2.1)], RED, Vector3(0, 1, 0.2))
	M.dpoly(pt, T, [Vector3(-2.15, 0.87, 1.55), Vector3(-1.25, 0.98, 1.55), Vector3(-1.25, 0.93, 1.85), Vector3(-2.15, 0.82, 1.85)], RED, Vector3(0, 1, 0.2))
	L.cylz(pt, T, 3.5, 0.0, 0.55, 0.9, 0.24, L.rp(DARK), 8)                                 # nose sensor turret
	M.dpx(pt, T, Vector3(3.75, 0.0, 0.7), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(3.9, 0.3, 1.15), Vector3(4.9, 0.3, 1.0), 0.04, L.rp(DARK), 3)      # refuelling probe
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(1.2, s * 0.9, 1.1), Vector3(1.3, s * 1.4, 0.35), 0.09, L.rp(STEEL_D), 4)   # main gear
		L.cylr(pt, T, 1.3, 0.32, s * 1.4 - 0.13, s * 1.4 + 0.13, 0.32, L.rp(DARK), 8)
	L.rod(pt, T, Vector3(-4.3, 0.0, 2.0), Vector3(-4.5, 0.0, 0.95), 0.07, L.rp(STEEL_D), 4)   # tail wheel
	L.cylr(pt, T, -4.5, 0.85, -0.1, 0.1, 0.2, L.rp(DARK), 8)
	var dh := M.part(S, 2)
	L.bx(dh, T, -2.2, 1.3, -0.8, 0.8, 2.45, 3.1, L.rp(CGD), Vector3(0.5, 0.6, 0.18))        # engine doghouse
	for s: float in [-1.0, 1.0]:
		M.dpx(dh, T, Vector3(1.05, s * 0.5, 2.8), Color8(22, 24, 26), Vector3(1, 0, 0))
		M.dpx(dh, T, Vector3(1.05, s * 0.5, 2.9), Color8(22, 24, 26), Vector3(1, 0, 0))
	L.rod(dh, T, Vector3(-1.9, 0.78, 2.8), Vector3(-2.7, 0.9, 2.8), 0.12, L.rp(DARK), 5)    # exhaust
	_team(dh, T, -1.5, -0.4, 0.45, 3.12)
	L.rod(dh, T, Vector3(0.0, 0.0, 3.1), Vector3(0.0, 0.0, 3.75), 0.12, L.rp(DARK), 5)      # mast
	_hook_hoist(dh, M.part(S, 2), T, a)                                                     # hookhoist12: hoist boom, cable, litter
	var rt := M.part(S, 3)
	if a.has("spin"):                                                                       # MOTION12 spin layer: four blades, a quarter turn per loop
		_spin12(rt, T, Vector3(0.0, 0.0, 3.8), Vector3(1, 0, 0), Vector3(0, 1, 0), 4.3, 0.35 + _f(a, "spin") * PI * 0.5, 4)
	elif not a.has("spin_off"):
		_rotor(rt, T, Vector3(0.0, 0.0, 3.8), 4.3, 0.35 + _f(a, "rot") * PI * 0.5)


## hookhoist12: the hoist foot in model metres (x along the nose, y to the left): under the end of the boom swung out
## over the right cabin door. The sim hovers the Hook so this point is on the casualty (sim/systems/hospital71.gd
## HOIST12 foot_u / foot_v = these / 4 m a tile).
const HOOK12_FOOT := Vector2(0.95, -1.9)
const HOOK12_PIV := Vector3(0.95, -0.82, 2.52)    # boom pivot on the roof edge over the door
const LITTER12 := Color8(214, 120, 50)
const HOOK12_WIRE := Color8(66, 69, 66)     # hookpic12 (P3): the hoist cable, a thin steel wire
## hookpic12 (P3): cable alpha. Two runs of the cable share their end pixel and blend there twice; 1 - (1 - 0.36)^2 =
## 0.59 stays under the outline pass's 0.6 (C.selout), so no joint turns solid and gets dark edges (that was the bead
## chain, and with an opaque wire the 3 px black rod).
const HOOK12_WIRE_A := 0.36
## hook12b (point 5): the hoist cable's light steel core (opaque; the outline pass adds the dark edges).
const HOOK12_CORE := Color8(206, 210, 200)
## The hoist frames draw the craft this much higher (metres) than the base frames, so the litter on the ground shows
## below the hull in the facings where the hoist door is the far side (at the base hover, 2 m, it is hidden under the
## hull in sheet rows 5, 6 and 7). The view climbs into it while the door opens and sinks back while it shuts
## (presentation/view/veh_anim61.gd hoist12_climb), as the VTOL's deploy frames do (HZ12).
const HOOK12_HZ := 1.5


## The hoist frames, in play order (g12_roster.gd draws them as the hoist12 set; presentation/view/veh_anim61.gd
## HOIST12_* picks them from the sim's phase ticks, snap.g7u[id].hoist12):
##   0 door sliding open   1 boom swung out, empty litter at the head   2-5 litter going down (lower)
##   6-7 litter on the ground, casualty strapped in (strap)   8-11 winched up, turning (up)
##   12 litter pulled in at the door   13 boom folded, door sliding shut (stow)
static func hook_hoist12() -> Array:
	var o: Array = []
	o.append({"dr": 0.5})
	o.append({"dr": 1.0, "arm": 1.0, "lit": 0.0, "csw": 0.1})
	for e: Array in [[0.22, 0.4], [0.46, -0.5], [0.7, 0.45], [0.9, -0.35]]:
		o.append({"dr": 1.0, "arm": 1.0, "lit": e[0], "csw": e[1]})
	o.append({"dr": 1.0, "arm": 1.0, "lit": 1.0, "csw": 0.6, "cas": 1.0})
	o.append({"dr": 1.0, "arm": 1.0, "lit": 1.0, "csw": -0.5, "cas": 1.0})
	for e: Array in [[0.8, 0.35, 0.5], [0.56, -0.45, 1.2], [0.32, 0.4, 1.9], [0.08, -0.2, 2.6]]:
		o.append({"dr": 1.0, "arm": 1.0, "lit": e[0], "csw": e[1], "spn": e[2], "cas": 1.0})
	o.append({"dr": 1.0, "arm": 1.0, "lit": 0.0, "inn": 0.7, "cas": 1.0, "spn": PI})
	o.append({"dr": 0.4})
	for p in o:
		p["hz"] = HOOK12_HZ
	return o


## hookhoist12: model (x, y) of the hoist foot under pose T: HOOK12_FOOT with the drawn row twist taken back out
## (rows 1 and 5 are drawn HEAD_TWIST past their facing, see foot12), so the litter lands where the sim puts it.
static func hook_foot12(T: Dictionary) -> Vector2:
	var d: Vector3 = M.wm(T, Vector3(1, 0, 0)) - M.wm(T, Vector3.ZERO)
	var yaw := atan2(d.y, d.x)
	var tw: float = yaw - roundf(yaw / (PI / 4.0)) * (PI / 4.0)
	return HOOK12_FOOT.rotated(-tw)


## The right cabin door (model -y): shut in the base frames; dr slides the leaf aft and shows the dark cabin.
static func _hook_door(pt: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var dr := clampf(_f(a, "dr"), 0.0, 1.0)
	var nd := Vector3(0, -1, 0.2)
	var sh := 1.8 * dr
	if dr > 0.0:
		M.dpoly(pt, T, [Vector3(0.9 - sh, -1.0, 0.95), Vector3(0.9, -1.0, 0.95), Vector3(0.9, -0.82, 2.3), Vector3(0.9 - sh, -0.82, 2.3)], Color8(26, 28, 28), nd)
	var lf := Color8(92, 100, 90)
	M.dpoly(pt, T, [Vector3(-0.9 - sh, -1.03, 0.95), Vector3(0.9 - sh, -1.03, 0.95), Vector3(0.9 - sh, -0.85, 2.3), Vector3(-0.9 - sh, -0.85, 2.3)], lf, nd)
	M.dline(pt, T, Vector3(-0.9 - sh, -1.04, 0.95), Vector3(-0.9 - sh, -0.86, 2.3), CGD, nd)
	M.dline(pt, T, Vector3(0.9 - sh, -1.04, 0.95), Vector3(0.9 - sh, -0.86, 2.3), CGD, nd)
	M.dpoly(pt, T, [Vector3(-0.5 - sh, -0.96, 1.7), Vector3(0.3 - sh, -0.96, 1.7), Vector3(0.3 - sh, -0.89, 2.05), Vector3(-0.5 - sh, -0.89, 2.05)], GLASS,
		nd + Vector3(0, -0.01, 0))


## Hoist boom (always: folded aft in the base frames), and in the hoist frames the cable and litter (and casualty).
static func _hook_hoist(dh: Dictionary, cab: Dictionary, T: Dictionary, a: Dictionary) -> void:
	var arm := clampf(_f(a, "arm"), 0.0, 1.0) * (1.0 - 0.6 * clampf(_f(a, "inn"), 0.0, 1.0))
	var fm := hook_foot12(T)
	var bo := fm - Vector2(HOOK12_PIV.x, HOOK12_PIV.y)
	var th := lerp_angle(PI, bo.angle(), arm)
	var ln := lerpf(0.95, bo.length(), arm)
	var be := HOOK12_PIV + Vector3(cos(th) * ln, sin(th) * ln, 0.0)
	L.rod(dh, T, HOOK12_PIV, be, 0.07, L.rp(STEEL_D), 4)                                  # boom
	L.bx(dh, T, HOOK12_PIV.x - 0.18, HOOK12_PIV.x + 0.18, HOOK12_PIV.y - 0.12, HOOK12_PIV.y + 0.12, 2.35, 2.62, L.rp(DARK))   # hoist base
	L.cylr(dh, T, be.x, be.z - 0.02, be.y - 0.16, be.y + 0.16, 0.13, L.rp(OCHRE), 6)        # hoist drum at the boom end
	if not a.has("lit") and not a.has("inn"):
		return
	var cc := Color8(34, 34, 32)
	var head := be + Vector3(0, 0, -0.2)
	var inn := clampf(_f(a, "inn"), 0.0, 1.0)
	if inn > 0.0:   # pulled in: the litter hangs just under the head, swung in to the door sill
		var lc := head.lerp(Vector3(0.1, -1.05, 1.1), inn) + Vector3(0, 0, -0.35 * (1.0 - inn))
		M.dline(cab, T, head, lc + Vector3(0, 0, 0.45), cc)
		_litter(cab, T, lc, _f(a, "spn"), _f(a, "cas") > 0.0)
		return
	var lit := clampf(_f(a, "lit"), 0.0, 1.0)
	var top_z := head.z - 0.6
	var gz := GZ12 - _f(a, "hz") + 0.12                                                     # the ground (T is lifted by hz)
	var sw := _f(a, "csw")
	var gp := Vector3(fm.x, fm.y, gz)
	var hang := Vector3(head.x, head.y, top_z)
	var lc := hang.lerp(gp, lit)
	if lit < 1.0:   # off the ground the wash swings the litter out sideways, most at mid-cable
		lc += Vector3(0.25 * sw, -0.35 * absf(sw), 0.0) * (4.0 * lit * (1.0 - lit) + 0.25 * lit)
	var hk := lc + Vector3(0, 0, 0.55)                                                     # the bridle ring above the litter
	var pts: Array = []
	var n := clampi(int(head.distance_to(hk) * 1.6), 1, 10)   # runs at least ~6 px long, so only two ever share a pixel
	for i in n + 1:
		var u := float(i) / float(n)
		var p := head.lerp(hk, u)
		# hookpic12 (P3): the cable bows in the wash with a slight S (a thin wire that sways, not a rod)
		var bw := (0.3 if lit >= 1.0 else 0.5) * sw * sin(PI * u) + 0.12 * sw * sin(TAU * u)
		pts.append(p + Vector3(bw, -0.5 * absf(bw), 0.0))
	# hookpic12 (P3): a thin wire, one pixel wide: the cable is drawn see-through (HOOK12_WIRE_A, so even where two
	# runs meet it stays under the outline's 0.6 threshold) and the sheet's outline pass does not wrap it in dark edges
	# (that made the 3 px black rod); one even steel grey, dark only at the hook
	# hook12b (point 5): the see-through wire vanished over dark ground. Now the cable is one opaque pixel of light steel
	# (HOOK12_CORE); the sheet's outline pass gives it a dark edge on each side, so it reads over dark ground (the light
	# core) and over light ground (the dark edge). Still one pixel of cable, still bowing in the wash; the last run,
	# at the hook, stays dark.
	for i in n:
		# a short cable (litter just leaving the head, one or two runs) is all core, so it reads over dark ground too
		var wc: Color = cc if (i == n - 1 and n > 2) else HOOK12_CORE
		M.dline(cab, T, pts[i], pts[i + 1], wc)
	_litter(cab, T, lc, _f(a, "spn"), _f(a, "cas") > 0.0, hk)


## A Stokes-style litter centred at c (bottom), turned by yaw sp, bridle to ring rg; the casualty strapped in if cas.
static func _litter(pt: Dictionary, T: Dictionary, c: Vector3, sp: float, cas: bool, rg = null) -> void:
	var ax := Vector2(1, 0).rotated(sp + PI * 0.5)    # long axis across the craft's x by default (fore-aft = turned)
	var ay := ax.orthogonal()
	var poly: Array = []
	for e: Vector2 in [Vector2(-0.95, -0.3), Vector2(0.95, -0.3), Vector2(0.95, 0.3), Vector2(-0.95, 0.3)]:
		var v := ax * e.x + ay * e.y
		poly.append(c + Vector3(v.x, v.y, 0.0))
	M.prism(pt, T, poly, Vector3(0, 0, 0.2), L.rp(LITTER12))
	if cas:   # the casualty: body under the straps, head at one end
		var body: Array = []
		for e: Vector2 in [Vector2(-0.55, -0.17), Vector2(0.65, -0.17), Vector2(0.65, 0.17), Vector2(-0.55, 0.17)]:
			var v := ax * e.x + ay * e.y
			body.append(c + Vector3(v.x, v.y, 0.2))
		M.prism(pt, T, body, Vector3(0, 0, 0.12), L.rp(TROOP12))
		var hv := ax * 0.78
		L.cylz(pt, T, c.x + hv.x, c.y + hv.y, c.z + 0.2, c.z + 0.36, 0.13, L.rp(HELM12), 6)
		for s in [-0.2, 0.25]:   # straps
			var p0: Vector2 = ax * float(s) + ay * -0.3
			var p1: Vector2 = ax * float(s) + ay * 0.3
			M.dline(pt, T, c + Vector3(p0.x, p0.y, 0.33), c + Vector3(p1.x, p1.y, 0.33), WHITE)
	if rg is Vector3:
		for e: Vector2 in [Vector2(-0.9, 0.0), Vector2(0.9, 0.0)]:
			var v := ax * e.x
			M.dline(pt, T, c + Vector3(v.x, v.y, 0.2), rg, Color8(34, 34, 32))


## QRF Insert VTOL: assault tiltrotor after the Bell V-280 Valor. A high straight wing with a proprotor on each tip,
## shown tilted up for the hover; the engines themselves stay level so the big side doors are clear, and a V tail.
## vtolrope12 (owner 2026-12-08: "make sure thats not baked into the base art"): in transit the side door is shut and
## nobody stands in it; the door gun looks out of a window in the fixed forward door panel. The fast-rope is drawn
## only in the deployment frames (pose keys below, see VTOL_DEPLOY12), never in a base frame.
##   dr   door open 0..1 (the aft leaf slides 1.6 m aft along the outside)
##   bar  rope bar swing 0..1 (folded inside along the cabin -> straight out of the door)
##   rope rope paid out 0..1 (1 = lying on the ground; GZ12 under the hover)
##   rsw  rotor-wash sway of the rope -1..1;  rel  rope let go 0..1 (its top falls, it piles on the ground)
##   men  troops on the left rope, 0 at the bar .. 1 hands low, feet on the ground (only men ON the rope are drawn:
##        a man on the ground is the real unit);  menr the same on the right rope
##   rswr / rbwr  sway and bow of the right rope (default: mirrored from rsw / rbw)
##   lout landed: troops stepping out of the open door, 0 on the sill .. 1 a metre and a half out on the ground
## vtoljoin12: a door, bar and rope on EACH side, as a UH-60 fast-ropes from both cabin doors at once (US Army FRIES:
## the bar slides out past both doors; DVIDS 5th SFG photo 6016789, two soldiers on ropes from opposite doors). Base
## frames show both doors shut. Each rope foot is BAR12_Y (2.5 m) out from the centre line: the same point the sim
## puts each man down at (sim/systems/transport.gd ROPE12 foot_v = 2.5 m / 4 m a tile).
## Door gun on its pintle: breech and muzzle (model metres). vtol12b: one in each side door, low at the forward edge of
## the door, ahead of the wing's leading edge (0.85 m) and angled a little down at the landing zone. Under the wing
## (x 0.35, where it was) the wing hid it from the camera in the two side-on rows 3 and 7. Static so a probe can try
## other mounts (.plan/s12/tmp/vtol12ba/gunvis3.gd).
static var VGUN12_B := Vector3(1.0, 0.9, 1.3)
static var VGUN12_T := Vector3(1.1, 2.0, 1.0)
## Probes and tests only: 1 draws the left door gun alone, -1 the right alone, 2 neither, 0 both (the shipped picture).
static var VGUN12_ONLY := 0


## vtol12b: true when the right door gun is the one that fires (flash, recoil, muzzle point) in the pose T: the gun on
## the side turned toward the camera (its door is lower on screen). That is the gun in view: measured, the camera-side
## gun's muzzle is drawn in all 8 rows, the far one's is hidden by the hull in rows 3, 4, 6 and 7.
static func vgun12_fire_right(T: Dictionary) -> bool:
	return M.scr(T, Vector3(VGUN12_B.x, -1.0, VGUN12_B.z)).y > M.scr(T, Vector3(VGUN12_B.x, 1.0, VGUN12_B.z)).y


static func vtol(S: Array, T: Dictionary, a := {}) -> void:
	if _f(a, "hz") != 0.0:   # vtoljoin12c: the deployment frames hover HZ12 higher; the ropes still reach the ground (GZ12)
		T = M.sub(T, Vector3(0, 0, _f(a, "hz")))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-5.6, _ell(0.28, 2.0, 0.3)], [-2.4, _ell(1.0, 1.45, 0.95)], [2.2, _ell(1.0, 1.45, 0.95)], [3.3, _ell(0.82, 1.3, 0.7)],
		[4.2, _ell(0.3, 1.1, 0.28)]], sk)
	M.dpoly(pt, T, [Vector3(3.85, -0.4, 1.38), Vector3(3.85, 0.4, 1.38), Vector3(3.0, 0.62, 2.0), Vector3(3.0, -0.62, 2.0)], GLASS, Vector3(1, 0, 0.9))
	M.dpoly(pt, T, [Vector3(2.2, 0.98, 1.5), Vector3(3.1, 0.84, 1.4), Vector3(3.0, 0.66, 2.02), Vector3(2.2, 0.76, 2.2)], GLASS, Vector3(0, 1, 0.4))
	_vtol_door(pt, T, a, 1.0)
	_vtol_door(pt, T, a, -1.0)
	if a.has("rec") or a.has("ld") or DOOR_GUN12:                                           # door gun on its pintle
		# vtol12b: a door gun in each side door, as on a UH-60 (a gun at each side; V-280 Valor: "door gunners" with
		# wide fields of fire from both 6 ft side doors). The one that fires is the camera-side gun (vgun12_fire_right).
		var fr := vgun12_fire_right(T)
		if VGUN12_ONLY == 0 or VGUN12_ONLY == 1:
			_gun(pt, T, VGUN12_B, VGUN12_T, 0.05, L.rp(DARK), 4, {} if fr else a, 0.06)   # 6 cm: a pintle gun's barrel barely moves; keeps the shot within 1 px of the drawn end
		if VGUN12_ONLY == 0 or VGUN12_ONLY == -1:
			_gun(pt, T, _sy(VGUN12_B, -1.0), _sy(VGUN12_T, -1.0), 0.05, L.rp(DARK), 4, a if fr else {}, 0.06)
		if _f(a, "ld") > 0.0:
			_can(pt, T, _sy(Vector3(-0.8, 0.7, 1.15).lerp(Vector3(0.85, 0.75, 1.2), clampf(_f(a, "ld") * 1.3, 0.0, 1.0)), -1.0 if fr else 1.0))   # to the firing gun's breech
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-4.3, s * 0.2, 2.1), Vector3(-5.4, s * 0.2, 2.15), Vector3(-6.3, s * 1.9, 3.7), Vector3(-5.6, s * 1.9, 3.7)],
			Vector3(0, 0, 0.12), sk)                                                         # V tail
		L.rod(pt, T, Vector3(1.6, s * 0.75, 0.8), Vector3(1.7, s * 1.05, 0.3), 0.08, L.rp(STEEL_D), 4)
		L.cylr(pt, T, 1.7, 0.28, s * 1.05 - 0.12, s * 1.05 + 0.12, 0.28, L.rp(DARK), 8)
	L.rod(pt, T, Vector3(-3.6, 0.0, 1.4), Vector3(-3.7, 0.0, 0.5), 0.07, L.rp(STEEL_D), 4)
	L.cylr(pt, T, -3.7, 0.45, -0.1, 0.1, 0.2, L.rp(DARK), 8)
	var wg := M.part(S, 2)
	L.bx(wg, T, -1.0, 1.3, -0.7, 0.7, 2.35, 2.75, L.rp(CGD), Vector3(0.5, 0.5, 0.15))       # wing fairing
	L.bx(wg, T, -0.55, 0.85, -5.1, 5.1, 2.5, 2.74, sk, Vector3(0.25, 0.1, 0.0))             # straight wing
	M.dpoly(wg, T, [Vector3(-0.3, 1.6, 2.76), Vector3(0.55, 1.6, 2.76), Vector3(0.55, 3.2, 2.76), Vector3(-0.3, 3.2, 2.76)], TEAMG, Vector3(0, 0, 1), true)
	M.dpoly(wg, T, [Vector3(-0.3, -3.2, 2.76), Vector3(0.55, -3.2, 2.76), Vector3(0.55, -1.6, 2.76), Vector3(-0.3, -1.6, 2.76)], TEAMG, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:
		L.cylf(wg, T, -1.5, 1.1, 0.42, 2.55, L.rp(CGD), 10, {}, -1.0, s * 5.35)               # level engine nacelle
		L.cylf(wg, T, 1.1, 1.5, 0.42, 2.55, L.rp(CGD), 10, {}, 0.3, s * 5.35)
		M.dpx(wg, T, Vector3(1.52, s * 5.35, 2.55), Color8(22, 24, 26), Vector3(1, 0, 0))
		M.dpx(wg, T, Vector3(-1.55, s * 5.35, 2.55), AMBER)
		L.cylz(wg, _piv(T, Vector3(0.5, s * 5.35, 2.6), 0.0, -0.3 * _f(a, "move")), 0.5, s * 5.35, 2.7, 3.85, 0.36, L.rp(CGH), 8, {}, 0.2)   # rotor pylon (tilts forward in transition)
	var rt := M.part(S, 3)
	var rr := _f(a, "rot") * TAU / 3.0
	if a.has("spin"):                                                                       # MOTION12 spin layer: three blades, counter-rotating, a third of a turn per loop
		var sr := _f(a, "spin") * TAU / 3.0
		_spin12(rt, T, Vector3(0.5, 5.35, 3.9), Vector3(1, 0, 0), Vector3(0, 1, 0), 3.3, 0.3 + sr, 3)
		_spin12(rt, T, Vector3(0.5, -5.35, 3.9), Vector3(1, 0, 0), Vector3(0, -1, 0), 3.3, 1.2 + sr, 3)
	elif not a.has("spin_off"):
		_rotor3(rt, _piv(T, Vector3(0.5, 5.35, 2.6), 0.0, -0.3 * _f(a, "move")), Vector3(0.5, 5.35, 3.9), 3.3, 0.3 + rr)
		_rotor3(rt, _piv(T, Vector3(0.5, -5.35, 2.6), 0.0, -0.3 * _f(a, "move")), Vector3(0.5, -5.35, 3.9), 3.3, 1.2 - rr)


## vtolrope12: model height of the ground under a hovering VTOL frame. The view lifts an airborne sheet by the
## manifest altitude (20 px) and the kit draws 9.8 px per metre of height, so the ground is 20 / 9.8 m below z 0.
const GZ12 := -2.04
const ROPE12 := Color8(40, 40, 36)
const TROOP12 := Color8(104, 112, 84)
const HELM12 := Color8(60, 66, 60)
const BAR12_X := -0.7     # the rope bar sits in the middle of the aft door opening
const BAR12_Y := 2.5      # vtoljoin12: rope foot 2.5 m out from the centre line (the bar reaches 1.65 m out of the door)
## vtoljoin12c: the deployment frames draw the craft this much higher (metres) than the base frames, so the ground
## under both ropes shows below the hull in all 8 facings (at the base hover, 2 m, the far rope's foot is hidden by
## the hull in sheet rows 0, 2, 3 and 7, and moving the foot further out only hides it more). The view climbs into
## it while the doors open and the bars swing out, and sinks back while the doors shut (VehAnim61.deploy12_climb, dy12).
const HZ12 := 1.5
## The deployment frames, in play order (g12_roster.gd draws them as the deploy12 set; presentation/view/veh_anim61.gd
## picks them). Fast-rope from the hover: doors opening, bars out with the ropes falling, two hold frames (the ropes
## swing in the rotor wash), ten slide frames (one man at most on each rope), the ropes let go. vtoljoin12c: the landed
## step-out frames are gone (the sim puts landed men on the ground in one tick; the view only opens and shuts the doors).
static func vtol_deploy12() -> Array:
	var o: Array = []
	o.append({"dr": 0.5})                                                                         # 0 doors sliding open (and shut)
	o.append({"dr": 1.0, "bar": 1.0, "rope": 0.5, "rsw": 0.3})                                    # 1 bars out, ropes thrown, falling
	o.append({"dr": 1.0, "bar": 1.0, "rope": 1.0, "rsw": 0.8, "rbw": 0.55})                       # 2 hold: ropes on the ground, bowed in the wash
	o.append({"dr": 1.0, "bar": 1.0, "rope": 1.0, "rsw": -0.6, "rbw": -0.45})                     # 3 hold, swung back, bowed the other way
	# 4-13 slide (presentation/view/veh_anim61.gd DEPLOY12_MEN): [left step, right step], -1 = that rope empty
	var men: Array = [[0, -1], [1, -1], [2, -1], [3, -1], [-1, 2], [-1, 3], [0, 2], [1, 3], [2, 0], [3, 1]]
	var sw: Array = [0.5, -0.4, 0.3, -0.5, 0.45, -0.3, 0.6, -0.35, 0.25, -0.55]
	for i in men.size():
		var p: Dictionary = {"dr": 1.0, "bar": 1.0, "rope": 1.0, "rsw": sw[i], "rbw": 0.6 * float(sw[i]),
			"rswr": -0.8 * float(sw[(i + 3) % sw.size()]), "rbwr": 0.5 * float(sw[(i + 5) % sw.size()])}
		if int(men[i][0]) >= 0:
			p["men"] = [man12_step(int(men[i][0]))]
		if int(men[i][1]) >= 0:
			p["menr"] = [man12_step(int(men[i][1]))]
		o.append(p)
	o.append({"dr": 1.0, "bar": 1.0, "rope": 1.0, "rsw": 0.2, "rel": 0.55})                      # 14 ropes let go: they fall away
	for p in o:
		p["hz"] = HZ12
	return o


## vtoljoin12c: model (x, y) of the rope foot on side sd (+1 left, -1 right) under pose T. It is the sim's point
## (BAR12_X, sd * BAR12_Y) at the sim's facing: rows 1 and 5 are drawn turned HEAD_TWIST past their 45 degree facing
## (g7_cn_vehicles.gd row_yaw), so that turn is taken back out here and the foot lands where the sim puts the man.
static func foot12(T: Dictionary, sd: float) -> Vector2:
	var d: Vector3 = M.wm(T, Vector3(1, 0, 0)) - M.wm(T, Vector3.ZERO)
	var yaw := atan2(d.y, d.x)
	var tw: float = yaw - roundf(yaw / (PI / 4.0)) * (PI / 4.0)
	return Vector2(BAR12_X, BAR12_Y * sd).rotated(-tw)


## vtol12b: the far rope in a side-on facing: its fore / aft swing (m, mid-rope) and its opacity.
const FAR12_BOW := 0.8
const FAR12_A := 0.62
## vtol12b: the two rope feet are this close across the screen (px) or closer: the facing is side-on.
const SIDE12_PX := 4.0


## vtol12b: true when the rope on side sd (+1 left, -1 right) is the far one in a side-on facing (both feet within
## SIDE12_PX across the screen; the far foot is the higher one on screen).
static func rope12_far(T: Dictionary, sd: float) -> bool:
	var a := foot12(T, 1.0)
	var b := foot12(T, -1.0)
	var pa := M.scr(T, Vector3(a.x, a.y, 0.0))
	var pb := M.scr(T, Vector3(b.x, b.y, 0.0))
	if absf(pa.x - pb.x) > SIDE12_PX:
		return false
	return (pa.y < pb.y) if sd > 0.0 else (pb.y < pa.y)


## Rope position (0 at the bar .. 1 feet on the ground) of a man at slide step k of 4.
static func man12_step(k: int) -> float:
	return (float(k) + 0.5) / 4.0


## One side door (sd +1 left, model +y; -1 right), its rope bar and rope. The door gun window is on the left only.
static func _vtol_door(pt0: Dictionary, T: Dictionary, a: Dictionary, sd := 1.0) -> void:
	var pt := pt0   # the right door (sd -1) is the left one mirrored across the centre line (_sy)
	var dr := clampf(_f(a, "dr"), 0.0, 1.0)
	var nd := Vector3(0, 1, 0.2)
	var dk := Color8(26, 28, 28)
	var sh := 1.6 * dr
	if dr > 0.0:                                                                                   # the dark cabin behind the opening
		_dpoly_s(sd, pt, T, [Vector3(0.1 - sh, 1.0, 0.8), Vector3(0.1, 1.0, 0.8), Vector3(0.1, 0.8, 2.2), Vector3(0.1 - sh, 0.8, 2.2)], dk, nd)
	var lf := Color8(92, 100, 90)                                                                  # aft leaf (slides aft along the outside)
	_dpoly_s(sd, pt, T, [Vector3(-1.5 - sh, 1.03, 0.8), Vector3(0.1 - sh, 1.03, 0.8), Vector3(0.1 - sh, 0.83, 2.2), Vector3(-1.5 - sh, 0.83, 2.2)], lf, nd)
	_dline_s(sd, pt, T, Vector3(0.1 - sh, 1.04, 0.8), Vector3(0.1 - sh, 0.84, 2.2), CGD, nd)
	_dline_s(sd, pt, T, Vector3(-1.5 - sh, 1.04, 0.8), Vector3(-1.5 - sh, 0.84, 2.2), CGD, nd)
	_dpoly_s(sd, pt, T, [Vector3(-1.1 - sh, 0.92, 1.65), Vector3(-0.4 - sh, 0.92, 1.65), Vector3(-0.4 - sh, 0.86, 1.95), Vector3(-1.1 - sh, 0.86, 1.95)], GLASS,
		nd + Vector3(0, 0.01, 0))                                                                  # leaf window
	_dpoly_s(sd, pt, T, [Vector3(0.1, 1.02, 0.8), Vector3(1.3, 1.02, 0.8), Vector3(1.3, 0.82, 2.2), Vector3(0.1, 0.82, 2.2)], lf, nd)   # fixed forward panel
	if sd > 0.0 or DOOR_GUN12:   # vtol12b: a door gun on each side, each looking out of its gunner's window
		_dpoly_s(sd, pt, T, [Vector3(0.68, 0.98, 1.0), Vector3(1.28, 0.98, 1.0), Vector3(1.28, 0.88, 1.72), Vector3(0.68, 0.88, 1.72)], dk,
			nd + Vector3(0, 0.01, 0))                                                              # gunner's window at the forward edge, the door gun looks out of it
	else:
		_dpoly_s(sd, pt, T, [Vector3(0.3, 0.92, 1.6), Vector3(0.9, 0.92, 1.6), Vector3(0.9, 0.86, 1.9), Vector3(0.3, 0.86, 1.9)], GLASS,
			nd + Vector3(0, 0.01, 0))                                                              # right forward panel: a plain window
	_dline_s(sd, pt, T, Vector3(1.3, 1.03, 0.8), Vector3(1.3, 0.83, 2.2), CGD, nd)
	var bar := clampf(_f(a, "bar"), 0.0, 1.0)
	if bar <= 0.0 or (a.has("only12") and float(a["only12"]) != sd):   # only12: tests draw one side's rope alone
		return
	var fm := foot12(T, sd)
	var fl := Vector2(fm.x, fm.y * sd)                                                             # the foot, in this door's (left) frame
	var bp := Vector3(BAR12_X, 0.85, 2.25)                                                         # rope bar: swings out of the door
	var bo := fl - Vector2(bp.x, bp.y)                                                              # folded aft along the cabin -> out over the foot
	var th := lerp_angle(PI, bo.angle(), bar)
	var be := bp + Vector3(cos(th) * bo.length(), sin(th) * bo.length(), 0.04)
	_rod_s(sd, pt, T, bp, be, 0.05, L.rp(DARK), 3)
	var gz := GZ12 - _f(a, "hz")                                                                    # the ground (T is lifted by hz)
	var rope := clampf(_f(a, "rope"), 0.0, 1.0)
	if rope <= 0.0:
		return
	var top := be + Vector3(0, 0, -0.04)
	var rel := clampf(_f(a, "rel"), 0.0, 1.0)
	var sw := _f(a, "rsw") if sd > 0.0 else (float(a["rswr"]) if a.has("rswr") else -0.8 * _f(a, "rsw"))
	var rbw := _f(a, "rbw") if sd > 0.0 else (float(a["rbwr"]) if a.has("rbwr") else -0.7 * _f(a, "rbw"))
	var span := top.z - gz
	var t0 := top + Vector3(0, 0, -rel * span)                                                     # let go: the top falls
	var rl := span * rope * (1.0 - rel)
	var pts: Array = []
	var n := 10
	var gnd := rope >= 1.0 and rel <= 0.0                                                           # the foot is on the ground: it stays there
	# vtol12b: side-on (sheet rows 3 and 7) the two ropes hang at the same station, one behind the other, so on screen
	# the far one only sits higher (its door and foot are further back). Each rope swings on its own in the rotor wash:
	# the far one is drawn swinging fore / aft the other way from the near one, so the two lines part, and a little
	# fainter (FAR12_A), as the further of two ropes reads through the dust.
	var far := rope12_far(T, sd)
	var nsg := 1.0
	if far:
		var nsw := _f(a, "rsw") if sd < 0.0 else (float(a["rswr"]) if a.has("rswr") else -0.8 * _f(a, "rsw"))
		var nbw := _f(a, "rbw") if sd < 0.0 else (float(a["rbwr"]) if a.has("rbwr") else -0.7 * _f(a, "rbw"))
		nsg = -1.0 if 0.3 * nsw + 0.45 * nbw < 0.0 else 1.0                                         # the near rope's fore / aft bow
	for i in n + 1:
		var u := float(i) / float(n)
		var p := t0 + Vector3(0, 0, -rl * u)
		# the wash swings the rope; vtoljoin12c: a grounded rope's foot holds still on the sim's foot point (u = 1)
		var w := 2.2 * u * (1.0 - u) if gnd else u * sqrt(u)
		var ke := 1.0 - u if gnd else 1.0
		var bw := rbw * sin(PI * u)                                                                # mid-rope bow (differs frame to frame)
		p += Vector3(0.55 * sw * w + 0.1 * sin(u * 5.0 + sw * 2.0) * u * ke + 0.45 * bw,
			0.3 * sw * w + 0.06 * sin(u * 4.0 - sw) * u * ke - 0.3 * bw, 0.0)
		if far:   # vtol12b: swung the other way from the near rope (fore / aft only; the top and the grounded foot stay put)
			p.x = t0.x + 0.1 * sin(u * 5.0 + sw * 2.0) * u * ke - nsg * FAR12_BOW * (sin(PI * u) if gnd else u * sqrt(u))
		if rope < 1.0 and u > 0.75:                                                                # thrown rope: the end still coiling
			var k := (u - 0.75) * 4.0
			p += Vector3(0.35 * sin(k * 4.0), 0.3 * (1.0 - cos(k * 4.0)), 0.25 * k)
		p.z = maxf(p.z, gz)
		pts.append(p)
	if rope >= 1.0 or rel > 0.0:                                                                   # the tail lies on the ground
		var e: Vector3 = pts[pts.size() - 1]
		pts.append(Vector3(e.x + 0.5 + 0.4 * rel, e.y + 0.45 + 0.6 * rel, gz))
		pts.append(Vector3(e.x + 0.75 + 0.4 * rel, e.y + 1.0 + 0.6 * rel, gz))                    # the slack foot lies along the ground
		if rel > 0.0:
			pts.append(Vector3(e.x - 0.3, e.y + 1.0 + 0.8 * rel, gz))
	var rc := Color(ROPE12, FAR12_A) if far else ROPE12
	for i in pts.size() - 1:
		_dline_s(sd, pt, T, pts[i], pts[i + 1], rc)
	for s in (a.get("men" if sd > 0.0 else "menr", []) as Array):                                  # troops on this rope (only men on it)
		var sv := clampf(float(s), 0.0, 1.0)
		var ue := clampf(1.0 - MAN12_ROPE / maxf(span, 0.1), 0.05, 1.0)                           # hands here: feet on the ground
		var u := clampf(0.02 + sv * 0.86, 0.0, ue)
		var hi := clampi(int(floor(u * n)), 0, n - 1)
		var hp: Vector3 = (pts[hi] as Vector3).lerp(pts[hi + 1], u * n - float(hi))                # hands on the rope
		if gnd and u >= ue:   # vtoljoin12c: last slide step: his feet are on the sim's foot point (he stands there next tick)
			hp = Vector3(fl.x, fl.y, hp.z)
		_rope_man12(pt, T, _sy(hp, sd), sd)


## vtoljoin12: the right door is drawn as the left one mirrored across the centre line (model y -> sd * y).
static func _sy(v: Vector3, sd: float) -> Vector3:
	return Vector3(v.x, v.y * sd, v.z)


static func _dpoly_s(sd: float, pt: Dictionary, T: Dictionary, pts: Array, col: Color, nl := Vector3.ZERO) -> void:
	var q: Array = []
	for v in pts:
		if sd < 0.0:
			q.push_front(_sy(v, sd))
		else:
			q.append(v)
	M.dpoly(pt, T, q, col, _sy(nl, sd))


static func _dline_s(sd: float, pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	M.dline(pt, T, _sy(a, sd), _sy(b, sd), col, _sy(nl, sd))


static func _rod_s(sd: float, pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, ramp: Array, n := 5) -> void:
	L.rod(pt, T, _sy(a, sd), _sy(b, sd), r, ramp, n)


## Hands-to-feet length of a man on the rope (knees drawn up, feet locked on it).
const MAN12_ROPE := 1.55
const PACK12 := Color8(72, 78, 60)


## A man fast-roping, hands at h on the rope: both arms up on it (one hand above the other), helmeted head between
## them, body leaning back out from the rope with the pack on his back, knees drawn up and both feet locked on the rope
## MAN12_ROPE below the hands.
static func _rope_man12(pt: Dictionary, T: Dictionary, h: Vector3, side := 1.0) -> void:
	var tr := L.rp(TROOP12)
	var o := Vector3(0.08, 0.3 * side, 0.0)                                                        # lean out, away from the rope (side +1 left, -1 right)
	var sh := h + Vector3(0.0, 0.0, -0.42) + o * 0.55                                              # shoulders
	var hip := h + Vector3(0.0, 0.0, -1.0) + o                                                     # hips
	var ft := h + Vector3(0.0, 0.0, -MAN12_ROPE) + o * 0.15                                        # feet locked on the rope
	L.rod(pt, T, sh + Vector3(-0.17, 0, 0), h + Vector3(-0.03, 0, 0.05), 0.06, tr, 3)               # arms up on the rope
	L.rod(pt, T, sh + Vector3(0.17, 0, 0), h + Vector3(0.03, 0, -0.22), 0.06, tr, 3)
	L.rod(pt, T, sh, hip, 0.18, tr, 5)                                                             # torso
	var pk := (sh + hip) * 0.5 + o.normalized() * 0.2                                               # pack on the back
	L.bx(pt, T, pk.x - 0.15, pk.x + 0.15, pk.y - 0.1, pk.y + 0.1, pk.z - 0.24, pk.z + 0.22, L.rp(PACK12))
	var hd := sh + Vector3(0.0, 0.03, 0.2)                                                         # helmeted head
	L.bx(pt, T, hd.x - 0.14, hd.x + 0.14, hd.y - 0.13, hd.y + 0.13, hd.z - 0.1, hd.z + 0.17, L.rp(HELM12))
	for sd: float in [-0.13, 0.13]:                                                                # thighs up, shins back to the rope
		var kn := hip + Vector3(sd, -0.25 * signf(o.y), -0.2)
		L.rod(pt, T, hip + Vector3(sd * 0.6, 0, 0), kn, 0.085, tr, 4)
		L.rod(pt, T, kn, ft + Vector3(sd * 0.3, 0, 0), 0.075, tr, 4)


## CG Sensor Drone: ducted-fan tail-sitter after the Shield AI V-BAT, drawn in level cruise (it stands on its tail
## only to take off and land): a slim body with one straight wing, the fan duct and four fins at the tail, a sensor
## ball under the nose.
static func sensor_drone(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	var zc := 1.0
	L.cylf(pt, T, -1.2, 1.3, 0.18, zc, sk, 8)                                               # body
	L.cylf(pt, T, 1.3, 1.85, 0.18, zc, sk, 8, {}, 0.03)
	L.cylf(pt, T, -1.85, -1.2, 0.55, zc, L.rp(CGD), 12)                                     # fan duct
	var lip: Array = []
	for i in 12:
		lip.append(L.ring_pt(-1.18, zc, 0.46, TAU * i / 12.0))
	M.dpoly(pt, T, lip, Color8(26, 28, 30), Vector3(1, 0, 0))
	for i in 4:
		var an := PI * 0.25 + PI * 0.5 * i
		M.dline(pt, T, L.ring_pt(-1.16, zc, 0.18, an), L.ring_pt(-1.16, zc, 0.46, an), STEEL, Vector3(1, 0, 0))
		L.rod(pt, T, L.ring_pt(-1.7, zc, 0.5, an), L.ring_pt(-2.2, zc, 0.78, an), 0.04, L.rp(DARK), 3)   # fin feet
	M.prism(pt, T, [Vector3(0.3, -1.6, zc + 0.2), Vector3(0.45, 0.0, zc + 0.2), Vector3(0.3, 1.6, zc + 0.2), Vector3(-0.08, 1.6, zc + 0.2), Vector3(-0.15, 0.0, zc + 0.2),
		Vector3(-0.08, -1.6, zc + 0.2)], Vector3(0, 0, -0.07), sk)                           # straight wing
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(0.25, s * 0.6, zc + 0.22), Vector3(0.25, s * 1.3, zc + 0.22), Vector3(-0.05, s * 1.3, zc + 0.22), Vector3(-0.05, s * 0.6, zc + 0.22)], TEAMG,
			Vector3(0, 0, 1), true)
		L.rod(pt, T, Vector3(0.1, s * 1.6, zc + 0.05), Vector3(0.0, s * 1.6, zc + 0.5), 0.04, L.rp(CGD), 3)   # winglets
	L.cylz(pt, T, 1.15, 0.0, zc - 0.42, zc - 0.15, 0.16, L.rp(DARK), 8)                     # sensor ball
	M.dpx(pt, T, Vector3(1.33, 0.0, zc - 0.3), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(1.3, 0.1, zc - 0.36), AMBER, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(-0.5, 0.0, zc + 0.18), Vector3(-0.8, 0.0, zc + 0.7), 0.02, L.rp(DARK), 3)   # data-link blade
	if a.has("spin"):                                                                       # MOTION12 spin layer: the pusher fan seen in the duct exit
		# One fan, seen from both ends of the duct: from behind in the duct exit, and from ahead through the
		# intake, in the ring between the body and the duct lip (the same turn, so the two faces stay in step).
		_spin12(pt, T, Vector3(-1.9, 0.0, zc), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.46, _f(a, "spin") * TAU / 3.0, 3, Vector3(-1, 0, 0),
			Color8(160, 164, 156))                                                              # bare metal fan blades, seen against the dark duct
		_spin12(pt, T, Vector3(-1.15, 0.0, zc), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.44, _f(a, "spin") * TAU / 3.0, 3, Vector3(1, 0, 0),
			Color8(160, 164, 156))
	elif a.has("spin_off"):
		pass
	elif not a.is_empty():                                                                  # fan turning in the duct; sensor ball slewing
		var fa := _f(a, "rot") * TAU / 3.0 + _f(a, "t") * 1.3
		for j in (0 if NOBLADE else 3):                                                     # CLOSE12: the spin layer draws the fan
			M.dline(pt, T, L.ring_pt(-1.15, zc, 0.07, fa + TAU * j / 3.0), L.ring_pt(-1.15, zc, 0.43, fa + TAU * j / 3.0 + 0.35), Color8(150, 154, 146), Vector3(1, 0, 0))
		var sc := _f(a, "scan") * 4.0 + _f(a, "t") * 2.0
		M.dpx(pt, T, Vector3(1.15 + 0.17 * cos(sc), 0.17 * sin(sc), zc - 0.3), LENS)


## Shade Dart: fan-in-wing jet after the Aurora SPRINT X-plane. One blended body and a broad swept wing with two
## lift fans buried flush in each side; dorsal intake, V tail. No rotor, nothing standing proud of the wing.
static func dart(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(78, 84, 92))
	var zc := 1.05
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(2.2, s * 0.5, zc + 0.12), Vector3(-2.3, s * 0.5, zc + 0.12), Vector3(-2.7, s * 4.4, zc + 0.12), Vector3(-1.6, s * 4.4, zc + 0.12)],
			Vector3(0, 0, -0.3), sk)                                                         # wing
		for e: Array in [[-0.55, 1.75, 0.82], [-1.5, 3.2, 0.6]]:                              # two lift fans a side, flush
			var c := Vector3(e[0], s * e[1], zc + 0.14)
			_circle(pt, T, c, e[2] + 0.1, STEEL_D, 14)
			_circle(pt, T, c + Vector3(0, 0, 0.01), e[2], Color8(22, 24, 26), 14)
			for i in 5:
				var o: float = -e[2] * 0.8 + i * e[2] * 0.4
				var hw: float = sqrt(maxf(0.0, e[2] * e[2] - o * o))
				M.dline(pt, T, c + Vector3(o, -hw, 0.02), c + Vector3(o, hw, 0.02), Color8(64, 68, 74), Vector3(0, 0, 1))   # louvres
			M.dpx(pt, T, c + Vector3(0, 0, 0.03), STEEL)
		M.dpoly(pt, T, [Vector3(-2.2, s * 3.6, zc + 0.14), Vector3(-1.9, s * 3.6, zc + 0.14), Vector3(-2.0, s * 4.3, zc + 0.14), Vector3(-2.4, s * 4.3, zc + 0.14)],
			TEAMG, Vector3(0, 0, 1), true)
		M.prism(pt, T, [Vector3(-2.6, s * 0.3, zc + 0.3), Vector3(-3.9, s * 0.3, zc + 0.25), Vector3(-4.6, s * 1.7, zc + 1.6), Vector3(-3.9, s * 1.7, zc + 1.6)],
			Vector3(0, 0, 0.1), sk)                                                          # V tail
		M.dpx(pt, T, Vector3(-1.6, s * 4.42, zc), LENS if s > 0 else RED, Vector3(0, s, 0))
	var fu := M.part(S, 2)
	M.loft(fu, T, [[-4.2, _ell(0.3, zc + 0.1, 0.25)], [-2.2, _ell(0.72, zc + 0.15, 0.55)], [1.6, _ell(0.78, zc + 0.1, 0.6)], [3.6, _ell(0.45, zc - 0.05, 0.34)],
		[4.9, _ell(0.05, zc - 0.15, 0.05)]], sk)
	M.dpoly(fu, T, [Vector3(2.2, -0.34, zc + 0.56), Vector3(3.5, -0.22, zc + 0.28), Vector3(3.5, 0.22, zc + 0.28), Vector3(2.2, 0.34, zc + 0.56)], GLASS,
		Vector3(0.2, 0, 1))
	M.dpoly(fu, T, [Vector3(0.9, -0.4, zc + 0.72), Vector3(0.9, 0.4, zc + 0.72), Vector3(0.2, 0.45, zc + 0.74), Vector3(0.2, -0.45, zc + 0.74)], Color8(22, 24, 26),
		Vector3(0.3, 0, 1))                                                                  # dorsal intake
	M.dline(fu, T, Vector3(0.2, 0.0, zc + 0.75), Vector3(-3.0, 0.0, zc + 0.68), Color8(56, 60, 66), Vector3(0, 0, 1))
	M.dpx(fu, T, Vector3(-4.25, 0.0, zc + 0.1), HOT)
	if a.has("spin"):                                                                       # MOTION12 spin layer: the four lift fans (hover), pairs counter-rotating
		for s: float in [-1.0, 1.0]:
			for e: Array in [[-0.55, 1.75, 0.82], [-1.5, 3.2, 0.6]]:
				_spin12(fu, T, Vector3(e[0], s * e[1], zc + 0.17), Vector3(1, 0, 0), Vector3(0, s, 0), float(e[2]) * 0.95, _f(a, "spin") * TAU / 3.0, 3,
					Vector3(0, 0, 1), Color8(150, 156, 160))                                    # metal fan blades over the dark fan well
	elif a.has("spin_off"):
		pass
	elif a.has("move"):                                                                     # cruise: fans shut, jet plume flickering
		var pl := 0.6 + 0.5 * (0.5 + 0.5 * sin(TAU * _f(a, "t") * 2.0))
		L.cylf(fu, T, -4.25 - pl, -4.2, 0.05, zc + 0.1, L.rp(AMBER), 6, {"edge": false}, 0.2)
		L.cylf(fu, T, -4.25 - pl * 0.5, -4.2, 0.04, zc + 0.1, L.rp(HOT), 6, {"edge": false}, 0.12)
	elif not a.is_empty() and not NOBLADE:                                                  # hover: lift fans spinning under the open louvres
		for s: float in [-1.0, 1.0]:
			for e: Array in [[-0.55, 1.75, 0.82], [-1.5, 3.2, 0.6]]:
				var c := Vector3(e[0], s * e[1], zc + 0.17)
				for j in 3:
					var t := _f(a, "rot") * TAU / 3.0 * s + TAU * j / 3.0
					M.dline(fu, T, c, c + Vector3(cos(t), sin(t), 0) * float(e[2]) * 0.95, Color8(150, 156, 160), Vector3(0, 0, 1))


## Watch Rotor: attack helicopter after the AH-64E Apache. Narrow fuselage with a stepped tandem canopy, an engine
## pod on each shoulder, stub wings carrying rocket pods and missile rails, a chain gun under the chin, a nose
## sensor turret, wheels, and the fire-control radar dome on top of the rotor mast that lets it watch from cover.
static func watch(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-3.3, _ell(0.28, 1.95, 0.36)], [-1.7, _ell(0.6, 1.5, 0.85)], [1.5, _ell(0.58, 1.4, 0.8)], [2.9, _ell(0.42, 1.1, 0.46)], [3.5, _ell(0.16, 0.95, 0.16)]], sk)
	L.beam(pt, T, Vector3(-3.2, 0.0, 2.0), Vector3(-7.0, 0.0, 2.3), 0.34, 0.42, sk)        # tail boom
	M.prism(pt, T, [Vector3(-6.3, 0.06, 2.4), Vector3(-7.2, 0.06, 2.4), Vector3(-7.9, 0.06, 4.1), Vector3(-7.3, 0.06, 4.1)], Vector3(0, -0.12, 0), sk)
	M.prism(pt, T, [Vector3(-6.9, -1.3, 2.15), Vector3(-6.9, 1.3, 2.15), Vector3(-7.5, 1.3, 2.15), Vector3(-7.5, -1.3, 2.15)], Vector3(0, 0, -0.1), sk)   # stabilator
	var tr: Array = []
	for i in 12:
		tr.append(Vector3(-7.5 + cos(TAU * i / 12.0) * 0.95, 0.2, 3.6 + sin(TAU * i / 12.0) * 0.95))
	if a.has("spin"):                                                                       # MOTION12 spin layer: tail rotor 3 x the main rotor's turn
		_spin12(pt, T, Vector3(-7.5, 0.2, 3.6), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.95, 0.4636 + _f(a, "spin") * 3.0 * PI * 0.5, 4, Vector3(0, 1, 0))
	elif not a.has("spin_off"):
		M.dpoly(pt, T, tr, DISC, Vector3(0, 1, 0))                                           # tail rotor
	if a.has("spin") or a.has("spin_off") or NOBLADE:
		pass
	elif a.is_empty():
		M.dline(pt, T, Vector3(-8.3, 0.2, 3.2), Vector3(-6.7, 0.2, 4.0), BLADE, Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(-7.9, 0.2, 4.4), Vector3(-7.1, 0.2, 2.8), BLADE, Vector3(0, 1, 0))
	else:
		_tail_blades(pt, T, Vector3(-7.5, 0.2, 3.6), 0.894, 0.4636 + _f(a, "rot") * PI * 0.5)
	_team_tail(pt, T, -7.45, -6.95, 1.25, 2.16, 2.6, 3.3, 0.07)
	L.cylz(pt, T, 3.25, 0.0, 0.55, 0.95, 0.24, L.rp(DARK), 8)                               # nose sensor turret
	M.dpx(pt, T, Vector3(3.5, 0.0, 0.75), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(3.46, 0.14, 0.8), AMBER, Vector3(1, 0, 0))
	L.bx(pt, T, 0.9, 1.5, -0.2, 0.2, 0.45, 0.72, L.rp(DARK))                                # chin gun mount
	var Tg := _piv(T, Vector3(1.2, 0.0, 0.55), _f(a, "scan") * 2.0, _f(a, "elev"))           # chin gun slews with the sight
	_gun(pt, Tg, Vector3(1.4, 0.0, 0.55), Vector3(3.1, 0.0, 0.42), 0.07, L.rp(DARK), 4, a, 0.12)
	if a.has("rec"):                                                                        # links and cases falling from the chin gun
		for j in 3:
			M.dpx(pt, T, Vector3(1.3 - 0.15 * j, 0.1 * (j - 1), 0.3 - 0.35 * j * (0.4 + _f(a, "fire"))), OCHRE)
	if not a.is_empty():
		var sc := _f(a, "scan") * 3.0
		M.dpx(pt, T, Vector3(3.25 + 0.25 * cos(sc), 0.25 * sin(sc), 0.78), LENS)
	if _f(a, "ld") > 0.0:                                                                   # ammo bay door on the fuselage side
		_lid(pt, T, Vector3(-0.4, -0.6, 0.85), Vector3(0.4, -0.6, 0.85), Vector3(0, -1, 0), 0.45, -0.3 - 1.1 * _open(_f(a, "ld")), CGD)
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, -1.9, 0.1, 0.4, 2.0, L.rp(CGD), 10, {}, -1.0, s * 0.9)                  # engine pod
		L.cylf(pt, T, 0.1, 0.4, 0.4, 2.0, L.rp(CGD), 10, {}, 0.28, s * 0.9)
		M.dpx(pt, T, Vector3(0.42, s * 0.9, 2.0), Color8(22, 24, 26), Vector3(1, 0, 0))
		L.cylf(pt, T, -2.4, -1.9, 0.3, 2.05, L.rp(DARK), 8, {}, -1.0, s * 1.0)                # exhaust
		M.prism(pt, T, [Vector3(0.35, s * 0.55, 1.4), Vector3(-0.75, s * 0.55, 1.4), Vector3(-0.6, s * 2.45, 1.35), Vector3(0.1, s * 2.45, 1.35)], Vector3(0, 0, -0.12), sk)   # stub wing
		L.cylf(pt, T, -0.9, 0.5, 0.26, 1.02, L.rp(DARK), 8, {}, -1.0, s * 1.45)               # rocket pod
		for q: int in [0, 1]:
			M.dpx(pt, T, Vector3(0.52, s * 1.45 - 0.1 + q * 0.2, 1.02), OCHRE, Vector3(1, 0, 0))
		for q: float in [-0.17, 0.17]:
			L.rod(pt, T, Vector3(-0.7, s * 2.2 + q, 1.05), Vector3(0.8, s * 2.2 + q, 1.05), 0.07, L.rp(WHITE), 4)   # missiles
			M.dpx(pt, T, Vector3(0.85, s * 2.2 + q, 1.05), RED)
		L.rod(pt, T, Vector3(0.9, s * 0.5, 0.9), Vector3(1.0, s * 1.05, 0.34), 0.08, L.rp(STEEL_D), 4)   # main gear
		L.cylr(pt, T, 1.0, 0.3, s * 1.05 - 0.12, s * 1.05 + 0.12, 0.3, L.rp(DARK), 8)
	L.rod(pt, T, Vector3(-6.4, 0.0, 2.1), Vector3(-6.6, 0.0, 1.3), 0.06, L.rp(STEEL_D), 4)  # tail wheel
	L.cylr(pt, T, -6.6, 1.2, -0.08, 0.08, 0.18, L.rp(DARK), 8)
	var cn := M.part(S, 2)
	M.loft(cn, T, [[-0.3, _ell(0.46, 2.1, 0.42)], [1.0, _ell(0.46, 2.02, 0.42)], [1.25, _ell(0.44, 1.82, 0.36)], [2.3, _ell(0.4, 1.7, 0.32)], [3.0, _ell(0.2, 1.3, 0.12)]],
		L.rp(GLASS), {"glass": true})                                                        # stepped tandem canopy
	M.dline(cn, T, Vector3(1.12, -0.42, 2.25), Vector3(1.12, 0.42, 2.25), CGD, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(-0.3, 0.0, 2.53), Vector3(2.9, 0.0, 1.5), CGD, Vector3(0, 0, 1))
	L.bx(cn, T, -1.6, -0.3, -0.5, 0.5, 2.2, 2.6, L.rp(CGD), Vector3(0.2, 0.3, 0.1))         # gearbox fairing
	L.rod(cn, T, Vector3(-0.9, 0.0, 2.6), Vector3(-0.9, 0.0, 3.5), 0.11, L.rp(DARK), 5)     # mast
	L.cylz(cn, T, -0.9, 0.0, 3.5, 3.95, 0.52, L.rp(Color8(60, 64, 60)), 10, {}, 0.34)      # fire-control radar dome
	var rt := M.part(S, 3)
	if a.has("spin"):                                                                       # MOTION12 spin layer: four blades, a quarter turn per loop
		_spin12(rt, T, Vector3(-0.9, 0.0, 3.35), Vector3(1, 0, 0), Vector3(0, 1, 0), 4.2, 0.5 + _f(a, "spin") * PI * 0.5, 4)
	elif not a.has("spin_off"):
		_rotor(rt, T, Vector3(-0.9, 0.0, 3.35), 4.2, 0.5 + _f(a, "rot") * PI * 0.5)


## Offset ellipse section (as _ell, centred rc off the centre line).
static func _ello(rw: float, zc: float, rh: float, rc: float, n := 8) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * (i + 0.5) / n
		o.append(Vector2(rc + cos(a) * rw, zc + sin(a) * rh))
	return o


## Drone Bomber (new unit, proposal): long-endurance flying-wing bomber drone after the B-21 Raider and the GJ-11 /
## S-70 class of flying-wing combat drones. No tail, no cockpit: a cranked-kite wing with a blended centre body,
## intakes and slit exhausts on top, two internal bays. load 0 = a stick of finned bombs falling from the bays, the
## first ones already bursting in a line on the ground (carpet bombing); load 1 = small pop-out-wing drones dropped
## from the bays and fanning out below and ahead of it (after the DARPA Gremlins air-launch idea).
static func bomber(S: Array, T: Dictionary, load := 0) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(84, 88, 92))
	var zc := 1.0
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(4.0, 0.0, zc + 0.12), Vector3(2.05, s * 2.8, zc + 0.12), Vector3(-1.5, s * 2.8, zc + 0.12), Vector3(-3.1, 0.0, zc + 0.12)],
			Vector3(0, 0, -0.34), sk, {"edge": false})                                       # centre section
		M.prism(pt, T, [Vector3(2.05, s * 2.8, zc + 0.12), Vector3(-1.9, s * 8.4, zc + 0.12), Vector3(-2.6, s * 8.4, zc + 0.12), Vector3(-1.5, s * 2.8, zc + 0.12)],
			Vector3(0, 0, -0.26), sk)                                                        # outer wing
		M.dline(pt, T, Vector3(-1.5, s * 2.8, zc + 0.14), Vector3(-2.35, s * 7.0, zc + 0.14), Color8(58, 62, 66), Vector3(0, 0, 1))   # elevon line
		M.dpoly(pt, T, [Vector3(-0.4, s * 4.6, zc + 0.14), Vector3(-0.95, s * 5.4, zc + 0.14), Vector3(-1.6, s * 5.4, zc + 0.14), Vector3(-1.3, s * 4.6, zc + 0.14)],
			TEAMG, Vector3(0, 0, 1), true)
		M.dpoly(pt, T, [Vector3(1.5, s * 0.75, zc + 0.5), Vector3(1.2, s * 1.55, zc + 0.3), Vector3(0.7, s * 1.55, zc + 0.32), Vector3(0.9, s * 0.75, zc + 0.56)],
			Color8(20, 22, 24), Vector3(0.5, 0, 1))                                          # buried intake
		M.dpoly(pt, T, [Vector3(-2.1, s * 0.5, zc + 0.16), Vector3(-1.75, s * 1.5, zc + 0.16), Vector3(-2.0, s * 1.5, zc + 0.16), Vector3(-2.5, s * 0.5, zc + 0.16)],
			Color8(34, 34, 36), Vector3(0, 0, 1))                                            # slit exhaust
		M.dpx(pt, T, Vector3(-2.2, s * 0.9, zc + 0.17), AMBER, Vector3(0, 0, 1))
		M.dpx(pt, T, Vector3(-2.2, s * 8.42, zc), LENS if s > 0 else RED, Vector3(0, s, 0))
	var bd := M.part(S, 2)
	M.loft(bd, T, [[-2.7, _ell(0.5, zc + 0.12, 0.2)], [-0.8, _ell(1.25, zc + 0.2, 0.5)], [1.3, _ell(1.2, zc + 0.2, 0.52)], [3.0, _ell(0.6, zc + 0.08, 0.3)],
		[3.9, _ell(0.1, zc, 0.08)]], sk)                                                     # blended centre body
	M.dpoly(bd, T, [Vector3(0.6, -0.3, zc + 0.73), Vector3(0.6, 0.3, zc + 0.73), Vector3(-0.3, 0.3, zc + 0.73), Vector3(-0.3, -0.3, zc + 0.73)], Color8(120, 126, 130),
		Vector3(0, 0, 1))                                                                    # satcom fairing
	M.dpx(bd, T, Vector3(3.6, 0.0, zc + 0.1), LENS, Vector3(1, 0, 0.5))
	M.dpx(bd, T, Vector3(3.4, 0.2, zc + 0.16), LENS, Vector3(1, 0, 0.5))
	M.dline(bd, T, Vector3(2.6, 0.0, zc + 0.4), Vector3(0.7, 0.0, zc + 0.73), Color8(58, 62, 66), Vector3(0, 0, 1))
	var ld := M.part(S, 0)
	for s: float in ([-1.0, 1.0] if load >= 0 else []):                                     # open bay doors under the body (in flight)
		L.bx(ld, T, -1.6, 1.2, s * 1.3 - 0.04, s * 1.3 + 0.04, zc - 0.95, zc - 0.2, L.rp(Color8(60, 64, 68)))
	if load == 0:
		var ob: Array = L.rp(Color8(78, 86, 64))
		for i in 9:                                                                           # the stick: each bomb lower and steeper
			var drop := 0.7 + 0.42 * i + 0.055 * i * i
			var Tb := M.sub(T, Vector3(0.6 - 0.32 * i, 0.7 if i % 2 == 0 else -0.7, zc - drop), 0.0, -deg_to_rad(6.0 + 7.0 * i))
			L.cylf(ld, Tb, -0.55, 0.35, 0.2, 0.0, ob, 8)
			L.cylf(ld, Tb, 0.35, 0.8, 0.2, 0.0, ob, 8, {}, 0.03)
			L.cylf(ld, Tb, -0.8, -0.55, 0.1, 0.0, ob, 6, {}, 0.2)
			M.prism(ld, Tb, [Vector3(-0.55, -0.34, 0.0), Vector3(-0.95, -0.34, 0.0), Vector3(-0.95, 0.34, 0.0), Vector3(-0.55, 0.34, 0.0)], Vector3(0, 0, 0.04), L.rp(DARK))
			M.prism(ld, Tb, [Vector3(-0.55, 0.0, -0.34), Vector3(-0.95, 0.0, -0.34), Vector3(-0.95, 0.0, 0.34), Vector3(-0.55, 0.0, 0.34)], Vector3(0, 0.04, 0), L.rp(DARK))
			L.ring(ld, Tb, 0.2, 0.0, 0.2, OCHRE, 10)
		var gz := -(ALT + 3.3)                                                               # the ground under it
		for k in 3:                                                                           # earlier bombs of the stick going off in a line
			var c := Vector3(-5.2 - k * 3.6, 0.5 if k % 2 == 0 else -0.6, gz)
			_circle(ld, T, c + Vector3(0, 0, 0.03), 1.0 + k * 0.15, Color8(46, 44, 36), 12)       # scorch
			var age := float(k)
			var smoke: Array = L.rp(Color8(74, 72, 66))
			for j in 2 + k:                                                                      # smoke puffs, drifting back and up with age
				L.cylz(ld, T, c.x - 0.35 * j, c.y + 0.15 * (j % 2), gz + 0.25 + 0.55 * j, gz + 0.85 + 0.55 * j, 0.42 + 0.06 * j, smoke, 7, {}, 0.3)
			if k < 2:
				L.cylz(ld, T, c.x, c.y, gz, gz + 0.55 - age * 0.15, 0.6 - age * 0.15, L.rp(Color8(246, 150, 50)), 7, {}, 0.25)   # fireball
				L.cylz(ld, T, c.x, c.y, gz + 0.3, gz + 0.9 - age * 0.2, 0.28, L.rp(HOT), 6, {}, 0.06)
				for j in 8:
					var a := TAU * j / 8.0 + k
					M.dline(ld, T, c + Vector3(0, 0, 0.2), c + Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.5 + 0.3 * (j % 2)), HOT)
	elif load == 1:
		var db: Array = L.rp(Color8(52, 56, 62))
		var dw: Array = L.rp(Color8(104, 110, 116))
		for i in 4:                                                                           # just released: wings still folded
			var Tf := M.sub(T, Vector3(0.5 - 0.5 * i, 0.7 if i % 2 == 0 else -0.7, zc - 0.9 - 0.5 * i), 0.0, -deg_to_rad(10.0 + 8.0 * i))
			L.cylf(ld, Tf, -0.5, 0.45, 0.13, 0.0, db, 6)
		for e: Array in [[1.2, 1.8, 3.0], [1.9, -1.7, 3.1], [2.6, 3.4, 3.6], [3.4, -3.3, 3.8], [3.2, 0.2, 3.4], [4.6, 1.9, 4.2], [4.9, -1.8, 4.3], [4.2, 5.0, 4.4],
				[5.2, -5.0, 4.8], [6.2, 0.1, 4.8], [6.4, 3.6, 5.2], [6.9, -3.5, 5.4], [0.2, 4.6, 3.3], [0.8, -4.8, 3.6]]:
			var c := Vector3(e[0], e[1], zc - e[2])                                             # flying: wings out, spreading into a fan
			L.cylf(ld, T, c.x - 0.5, c.x + 0.4, 0.13, c.z, db, 6, {}, -1.0, c.y)
			L.cylf(ld, T, c.x + 0.4, c.x + 0.65, 0.13, c.z, db, 6, {}, 0.03, c.y)
			M.prism(ld, T, [Vector3(c.x + 0.2, c.y - 0.85, c.z + 0.14), Vector3(c.x + 0.2, c.y + 0.85, c.z + 0.14), Vector3(c.x - 0.1, c.y + 0.85, c.z + 0.14),
				Vector3(c.x - 0.1, c.y - 0.85, c.z + 0.14)], Vector3(0, 0, -0.04), dw)             # pop-out wing
			M.prism(ld, T, [Vector3(c.x - 0.35, c.y - 0.3, c.z + 0.14), Vector3(c.x - 0.35, c.y + 0.3, c.z + 0.14), Vector3(c.x - 0.52, c.y + 0.3, c.z + 0.14),
				Vector3(c.x - 0.52, c.y - 0.3, c.z + 0.14)], Vector3(0, 0, -0.04), dw)             # tail
			M.dpx(ld, T, Vector3(c.x + 0.66, c.y, c.z), LENS, Vector3(1, 0, 0))
			M.dpx(ld, T, Vector3(c.x - 0.55, c.y, c.z), AMBER)
	else:                                                                                   # parked: bay shut, standing on its gear
		for e: Array in [[2.3, 0.0], [-0.9, 2.0], [-0.9, -2.0]]:
			L.rod(ld, T, Vector3(e[0], e[1], zc - 0.2), Vector3(e[0], e[1], 0.22), 0.07, L.rp(Color8(150, 152, 150)), 4)
			L.bx(ld, T, e[0] - 0.24, e[0] + 0.24, e[1] - 0.14, e[1] + 0.14, 0.0, 0.44, L.rp(Color8(34, 34, 36)), Vector3.ZERO, {"edge": false})



## Three-blade proprotor disc.
static func _rotor3(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph := 0.4) -> void:
	var pts: Array = []
	for i in 16:
		pts.append(c + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * r)
	M.dpoly(pt, T, pts, DISC)
	if NOBLADE:
		return
	for i in 3:
		var a := ph + TAU * i / 3.0
		M.dline(pt, T, c, c + Vector3(cos(a), sin(a), 0) * r, BLADE)


# ------------------------------------------------------------------ ANIM12 poses (G12 slice 12)
## Every builder takes an optional pose `a`. An empty pose draws the approved model exactly as before (same
## primitives, same order), so the idle column stays pixel-identical. Pose keys, all optional:
##   ph     metres travelled: track links and wheel tread / hub turn with it     D   metres per move cycle
##   steer  front-wheel yaw (rad, + toward +r)       bump   wheel suspension travel on rough ground (m)
##   pitch roll lift yaw   hull / body on its suspension or legs (rad, m), about the hull centre
##   rec    0..1 of the weapon's recoil travel along its own barrel axis       flash 0..2 muzzle flash
##   smoke  0..1 gun smoke drifting off the muzzle    scan   weapon / sensor yaw (rad)    elev  gun elevation (rad)
##   sway   -1..1 aerial whip    exh 0..1 exhaust puff rising    ld 0..1 reload progress (each model its own mechanism)
##   gait   0..1 walk cycle phase (planted feet: stance foot slides back at body speed)   shift -1..1 weight shift
##   rot    0..1 rotor turn    turn -1..1 turning
static func _f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))


## Child pose that rotates (yaw, pitch, roll) about local point c and lifts by `lift`, keeping local coordinates.
static func _piv(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, lift := 0.0) -> Dictionary:
	if yaw == 0.0 and pitch == 0.0 and roll == 0.0 and lift == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, lift), yaw, pitch, roll), -c)


## The hull pose for pose `a` (rock on the suspension about c).
static func _hull(T: Dictionary, a: Dictionary, c: Vector3) -> Dictionary:
	return _piv(T, c, _f(a, "yaw"), _f(a, "pitch"), _f(a, "roll"), _f(a, "lift"))


## Local point p of the hull pose expressed in the parent (ground) frame: for legs that join a moving body.
static func _hp(a: Dictionary, c: Vector3, p: Vector3) -> Vector3:
	var q := p - c
	var rl := _f(a, "roll")
	var r2 := q.y * cos(rl) - q.z * sin(rl)
	var z2 := q.y * sin(rl) + q.z * cos(rl)
	q = Vector3(q.x, r2, z2)
	var pt := _f(a, "pitch")
	var f2 := q.x * cos(pt) - q.z * sin(pt)
	z2 = q.x * sin(pt) + q.z * cos(pt)
	q = Vector3(f2, q.y, z2)
	var yw := _f(a, "yaw")
	q = Vector3(q.x * cos(yw) - q.y * sin(yw), q.x * sin(yw) + q.y * cos(yw), q.z)
	return q + c + Vector3(0, 0, _f(a, "lift"))


## Foot offset in a walk cycle: t = this leg's phase, duty = stance share, stride = foot travel in stance (m),
## lift = swing height. In stance the foot is planted on the ground (it slides back at body speed in the sprite).
static func _step(t: float, duty: float, stride: float, lift: float) -> Vector3:
	t = fposmod(t, 1.0)
	if t < duty:
		return Vector3(stride * (0.5 - t / duty), 0, 0)
	var u := (t - duty) / (1.0 - duty)
	var e := u * u * (3.0 - 2.0 * u)
	return Vector3(stride * (-0.5 + e), 0, lift * sin(PI * u))


## Two-bone knee: hip h, foot f, bone lengths l1 l2, bend toward `hint`.
static func _ik(h: Vector3, f: Vector3, l1: float, l2: float, hint: Vector3) -> Vector3:
	var d := f - h
	var dist := clampf(d.length(), 0.05, l1 + l2 - 0.001)
	var dn := d.normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var y := sqrt(maxf(0.0, l1 * l1 - x * x))
	var n := hint - dn * hint.dot(dn)
	n = n.normalized() if n.length() > 0.0001 else Vector3(0, 0, 1)
	return h + dn * x + n * y


## Muzzle flash at m along unit direction d: two crossed diamonds (white core, hot and amber petals).
static func _flash(pt: Dictionary, T: Dictionary, m: Vector3, d: Vector3, sz: float) -> void:
	MZ12.tip(T, m)   # art12z: the muzzle point is this barrel tip (tools/art/muzzle12.gd)
	if sz <= 0.0:
		return
	d = d.normalized()
	var up := Vector3(0, 0, 1)
	var sd := d.cross(up)
	if sd.length() < 0.1:
		sd = Vector3(0, 1, 0)
	sd = sd.normalized()
	up = sd.cross(d).normalized()
	var ln := 0.6 * sz
	for e: Array in [[1.0, AMBER], [0.62, HOT], [0.3, WHITE]]:
		var k: float = e[0]
		for w: Vector3 in [up, sd]:
			M.dpoly(pt, T, [m, m + d * ln * 0.45 * k + w * ln * 0.32 * k, m + d * ln * k, m + d * ln * 0.45 * k - w * ln * 0.32 * k], e[1])


## Gun smoke: grey puffs that grow, rise and drift back as k goes 0..1.
static func _smoke(pt: Dictionary, T: Dictionary, m: Vector3, k: float, sc := 1.0) -> void:
	if k <= 0.0:
		return
	var g := Color8(150, 148, 140).lerp(Color8(112, 112, 106), k)
	for j in 2:
		var c := m + Vector3(-0.25 * k - 0.2 * j, 0.1 * j, 0.15 + 0.35 * k + 0.12 * j) * sc
		L.cylz(pt, T, c.x, c.y, c.z - 0.08 * sc, c.z + 0.08 * sc + 0.1 * k * sc, (0.1 + 0.16 * k) * sc * (1.0 - 0.3 * j), L.rp(g), 7, {"edge": false}, 0.6)


## Exhaust puff over a stack outlet c: a dark blob that rises and spreads as k goes 0..1.
static func _puff(pt: Dictionary, T: Dictionary, c: Vector3, k: float, sc := 1.0, rise := 1.0) -> void:
	var g := Color8(70, 70, 66).lerp(Color8(116, 114, 108), k)
	var z := c.z + (0.1 + 0.45 * k) * sc * rise
	L.cylz(pt, T, c.x - 0.15 * k * sc, c.y, z, z + 0.14 * sc, (0.07 + 0.12 * k) * sc, L.rp(g), 6, {"edge": false}, 0.5)


## Whip aerial from b, length up, bending with sway (tip moves back / sideways; mid point a third of that).
static func _whip(pt: Dictionary, T: Dictionary, b: Vector3, top: Vector3, r: float, ramp: Array, n: int, a: Dictionary) -> Vector3:
	if a.is_empty():
		L.rod(pt, T, b, top, r, ramp, n)
		return top
	var sw := _f(a, "sway")
	var ln := b.distance_to(top)
	var off := Vector3(-0.16, 0.08, 0.0) * sw * ln
	var mid := b.lerp(top, 0.5) + off * 0.3
	var tip := top + off - Vector3(0, 0, absf(sw) * 0.02 * ln)
	L.rod(pt, T, b, mid, r, ramp, n)
	L.rod(pt, T, mid, tip, r, ramp, n)
	return tip


## Gun barrel from b0 to b1 with recoil along its own axis (travel m at rec = 1), flash and smoke.
static func _gun(pt: Dictionary, T: Dictionary, b0: Vector3, b1: Vector3, r: float, ramp: Array, n: int, a: Dictionary, travel: float) -> void:
	if a.is_empty():
		L.rod(pt, T, b0, b1, r, ramp, n)
		return
	var d := (b1 - b0).normalized()
	var k := _f(a, "rec") * travel
	L.rod(pt, T, b0 - d * k * 0.3, b1 - d * k, r, ramp, n)
	_flash(pt, T, b1 - d * k + d * 0.05, d, _f(a, "flash") * maxf(1.0, r * 12.0))
	_smoke(pt, T, b1 + d * 0.3, _f(a, "smoke"), maxf(0.8, r * 8.0))


## One crawler track with moving links: L.track, then grouser bars across the top run that travel forward and
## link joints on the lower run that travel back (the hull moves over a track laid still on the ground).
static func _trk(S: Array, T: Dictionary, f0: float, f1: float, hg: float, w: float, h: float, a: Dictionary) -> void:
	if not a.has("ph"):
		L.tracks(S, T, f0, f1, hg, w, h)
		return
	for rc0: float in [-hg, hg]:   # CLOSE12: on the move and turn frames the upper run hangs between its supports
		_belt12(S, T, f0, f1, rc0, w, h)
	var pt := M.part(S, 0)
	var D := float(a.get("D", 0.6))
	var a0 := f0 + h * 0.7
	var a1 := f1 - h * 0.7
	var o := fposmod(_f(a, "ph"), D)
	var lit := Color8(118, 116, 104)
	var drk := Color8(24, 24, 22)
	for rc: float in [-hg, hg]:
		var s := signf(rc)
		var i := -1
		while a0 + o + i * D <= a1 + D:
			var f := a0 + o + i * D
			if f >= a0 and f <= a1:
				var zf := _sag12(f, f0, f1, h) + 0.01
				M.dline(pt, T, Vector3(f, rc - w * 0.5, zf), Vector3(f, rc + w * 0.5, zf), lit, Vector3(0, 0, 1))
				if f + 0.08 <= a1:
					zf = _sag12(f + 0.08, f0, f1, h) + 0.01
					M.dline(pt, T, Vector3(f + 0.08, rc - w * 0.5, zf), Vector3(f + 0.08, rc + w * 0.5, zf), drk, Vector3(0, 0, 1))
			var g := a1 - o - i * D
			if g >= f0 + 0.1 and g <= f1 - 0.1:
				M.dline(pt, T, Vector3(g, rc + s * (w * 0.5 + 0.02), 0.02), Vector3(g, rc + s * (w * 0.5 + 0.02), h * 0.32), lit, Vector3(0, s, 0))
			i += 1
		# MOTION12: road-wheel hubs turning with the track (radius chosen so a move cycle is a quarter turn of the
		# four-spoke hub: rolling on the track without slip)
		var rr := D / (PI * 0.5)
		var nw := maxi(2, int((f1 - f0 - 2.0 * rr) / (2.15 * rr)) + 1)
		var yy := rc + s * (w * 0.5 + 0.035)
		for j in nw:
			var fc := lerpf(f0 + rr * 1.1, f1 - rr * 1.1, float(j) / float(nw - 1))
			for q in 2:
				var t := -_f(a, "ph") / rr + PI * 0.5 * q
				var d := Vector3(cos(t), 0, sin(t)) * rr * 0.62
				M.dline(pt, T, Vector3(fc, yy, rr) - d, Vector3(fc, yy, rr) + d, Color8(150, 150, 138) if q == 0 else Color8(96, 96, 88), Vector3(0, s, 0))


## CLOSE12 (owner 2026-12-06, "roster tracks: draw the sag"): height of the upper run at f. The run is carried by
## the sprocket and idler at its ends and by return rollers about every 1.6 m between them; between two supports
## it hangs in a shallow curve, deepest mid-span. Real runs sag a few centimetres; this one sags 5 % of the span
## (0.04 to 0.1 m) so the dip shows as a pixel at game size.
static func _sag12(f: float, f0: float, f1: float, h: float) -> float:
	var a := f0 + h * 0.7
	var b := f1 - h * 0.7
	if f <= a or f >= b:
		return h
	var spans := maxi(1, int(round((b - a) / 1.6)))
	var sl := (b - a) / float(spans)
	var u := fposmod(f - a, sl) / sl
	return h - clampf(0.05 * sl, 0.04, 0.1) * 4.0 * u * (1.0 - u)


## CLOSE12: one track belt as L.track draws it (sloped ends, road-wheel dots, a top line on the outer side), but
## lofted along its length so the upper run follows _sag12, with the return rollers marked on the outer side.
static func _belt12(S: Array, T: Dictionary, f0: float, f1: float, rc: float, w: float, h: float) -> void:
	var pt := M.part(S, 0)
	var tr: Array = L.rp(Color8(46, 46, 42))
	var e := h * 0.7
	var y0 := rc - w * 0.5
	var y1 := rc + w * 0.5
	var flat := PackedVector2Array([Vector2(y0, 0.0), Vector2(y1, 0.0), Vector2(y1, 0.001), Vector2(y0, 0.001)])
	var secs: Array = [[f0, flat]]
	var n := maxi(8, int((f1 - f0 - 2.0 * e) / 0.12))
	for i in n + 1:
		var f := lerpf(f0 + e, f1 - e, float(i) / float(n))
		var z := _sag12(f, f0, f1, h)
		secs.append([f, PackedVector2Array([Vector2(y0, 0.0), Vector2(y1, 0.0), Vector2(y1, z), Vector2(y0, z)])])
	secs.append([f1, flat])
	M.loft(pt, T, secs, tr, {"edge": false})
	var s := signf(rc) if rc != 0.0 else 1.0
	var yo := rc + s * (w * 0.5 + 0.02)
	var nw := maxi(2, int(round((f1 - f0 - h * 1.4) / 0.6)))
	for i in nw:
		var f := lerpf(f0 + h * 0.8, f1 - h * 0.8, float(i) / float(maxi(1, nw - 1)))
		M.dpx(pt, T, Vector3(f, yo, h * 0.45), tr[3], Vector3(0, s, 0))
	for i in n:
		var fa := lerpf(f0 + e, f1 - e, float(i) / float(n))
		var fb := lerpf(f0 + e, f1 - e, float(i + 1) / float(n))
		M.dline(pt, T, Vector3(fa, yo, _sag12(fa, f0, f1, h) - 0.02), Vector3(fb, yo, _sag12(fb, f0, f1, h) - 0.02), tr[3], Vector3(0, s, 0))
	var spans := maxi(1, int(round((f1 - f0 - 2.0 * e) / 1.6)))
	for j in range(1, spans):   # return rollers under the run
		var fr := lerpf(f0 + e, f1 - e, float(j) / float(spans))
		M.dpx(pt, T, Vector3(fr, yo, h - 0.1), Color8(112, 112, 102), Vector3(0, s, 0))


## Wheel with tread blocks and hub studs that turn with the distance travelled, steering and suspension travel.
static func _wh(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, a: Dictionary, steers := false) -> void:
	if a.is_empty():
		L.wheel(S, T, f, r, wr, ww)
		return
	var st := _f(a, "steer") if steers else 0.0
	var bz := _f(a, "bump") * sin(f * 2.3 + r * 1.1 + _f(a, "t") * TAU)
	var Tw := M.sub(T, Vector3(f, r, bz), st)
	var s := signf(r)
	L.wheel(S, Tw, 0.0, s * 0.001, wr, ww)
	# CLOSE12 (owner 2026-12-06): the tyre is 3 to 6 px across at game size, so fine tread blocks and thin studs only
	# flickered. On the move and turn frames the turn is carried by two bold marks (hub12); the other frames keep the
	# plain approved wheel, so the idle loop does not blink. Half a turn per move cycle, as before (roll sym 2).
	if not a.has("ph"):
		return
	hub12(M.part(S, 0), Tw, Vector3(0.0, s * (ww * 0.5 + 0.045), wr), wr, s, -_f(a, "ph") / wr, 2)


## CLOSE12: bold marks on the outer face of a small wheel that read as turning at game size: `nb` pale blocks on the
## tyre wall (bead-lock bolts / valve stem) joined by dark spokes across the grey hub. c = centre of the face (local),
## s = which side the face looks to (+1 / -1 along y), ang = roll angle (rad; rolling forward makes it fall, so the
## top of the wheel moves ahead). The picture repeats every TAU / nb.
const HUB12_PALE := Color8(232, 222, 180)
const HUB12_DARK := Color8(22, 22, 20)
static func hub12(pt: Dictionary, T: Dictionary, c: Vector3, wr: float, s: float, ang: float, nb := 2) -> void:
	var nl := Vector3(0, s, 0)
	for i in nb:
		var t := ang + TAU * i / nb
		var d := Vector3(cos(t), 0.0, sin(t))
		var q := Vector3(-sin(t), 0.0, cos(t))
		M.dpoly(pt, T, [c - q * wr * 0.12, c + d * wr * 0.52 - q * wr * 0.12, c + d * wr * 0.52 + q * wr * 0.12, c + q * wr * 0.12], HUB12_DARK, nl)
		M.dpoly(pt, T, [c + d * wr * 0.46 - q * wr * 0.2, c + d * wr * 0.98 - q * wr * 0.27, c + d * wr * 0.98 + q * wr * 0.27,
			c + d * wr * 0.46 + q * wr * 0.2], HUB12_PALE, nl)


## Ammo can (olive box with a yellow stencil band) at local centre c.
static func _can(pt: Dictionary, T: Dictionary, c: Vector3, sz := 1.0) -> void:
	L.bx(pt, T, c.x - 0.2 * sz, c.x + 0.2 * sz, c.y - 0.11 * sz, c.y + 0.11 * sz, c.z - 0.13 * sz, c.z + 0.13 * sz, L.rp(Color8(92, 98, 62)))
	M.dline(pt, T, c + Vector3(-0.2, -0.115, 0.04) * sz, c + Vector3(0.2, -0.115, 0.04) * sz, OCHRE, Vector3(0, -1, 0))
	M.dline(pt, T, c + Vector3(-0.2, 0.115, 0.04) * sz, c + Vector3(0.2, 0.115, 0.04) * sz, OCHRE, Vector3(0, 1, 0))


## Hinged lid: a flat plate of length ln hinged along the line h0-h1 (local), opened by angle ang toward dir.
static func _lid(pt: Dictionary, T: Dictionary, h0: Vector3, h1: Vector3, dir: Vector3, ln: float, ang: float, col: Color) -> void:
	var up := Vector3(0, 0, 1)
	var e := (dir * cos(ang) + up * sin(ang)).normalized() * ln
	M.dpoly(pt, T, [h0, h1, h1 + e, h0 + e], col)
	M.dline(pt, T, h0 + e, h1 + e, Color8(30, 32, 32))


## Rotor blades only (no disc) at angle ph, nb blades, radius r, with a faint trailing blade for the blur of the turn.
static func _blades(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph: float, nb: int) -> void:
	for i in nb:
		var t := ph + TAU * i / nb
		M.dline(pt, T, c, c + Vector3(cos(t), sin(t), 0) * r, BLADE)
		M.dline(pt, T, c, c + Vector3(cos(t - 0.22), sin(t - 0.22), 0) * r * 0.92, Color(0.14, 0.15, 0.14, 0.32))


## Spider-killer (the machine drawn by g12_roster_models_inf.gd `_spider`), redrawn here with a pose: the same parts,
## legs on a hexapod gait. With an empty pose it is that model exactly; the sheet's own columns still come from there.
const HIVIS := Color8(226, 120, 40)
const DARK_I := Color8(38, 40, 42)
static func spider(S: Array, T: Dictionary, a := {}) -> void:
	var c := Vector3(0, 0, 0.6)
	var b := _body12(a, "spider", "")
	var Tb := _hull(T, b, c)
	var pt := M.part(S, 1)
	L.bx(pt, Tb, -0.55, 0.55, -0.32, 0.32, 0.42, 0.72, L.rp(HIVIS), Vector3(0.12, 0.06, 0.0))
	L.bx(pt, Tb, -0.2, 0.2, -0.2, 0.2, 0.72, 0.8, L.rp(TEAMG))
	M.dpoly(pt, Tb, [Vector3(-0.2, -0.2, 0.81), Vector3(0.2, -0.2, 0.81), Vector3(0.2, 0.2, 0.81), Vector3(-0.2, 0.2, 0.81)], TEAMG, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, Tb, [Vector3(-0.4, s * 0.33, 0.48), Vector3(0.4, s * 0.33, 0.48), Vector3(0.4, s * 0.33, 0.66), Vector3(-0.4, s * 0.33, 0.66)], TEAMG, Vector3(0, s, 0), true)
	var D := float(a.get("D", 0.8))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var f := -0.42 + i * 0.42
			var hip := Vector3(f, s * 0.3, 0.6)
			var knee := Vector3(f * 1.5, s * 0.75, 0.86)
			var foot := Vector3(f * 1.9, s * 1.0, 0.02)
			if a.has("gait") or a.has("tstep") or a.has("shift") or a.has("pitch") or a.has("yaw"):
				# MOTION12 alternating tripod: front and rear on one side with the middle leg on the other
				var h2 := _hp(b, c, hip)
				var f2 := _foot12(a, "spider", (0 if s > 0.0 else 3) + i, foot)
				var l1 := hip.distance_to(knee)
				var l2 := knee.distance_to(foot)
				knee = _ik(h2, f2, l1, l2, knee - (hip + foot) * 0.5)
				hip = h2
				foot = f2
			L.rod(pt, T, hip, knee, 0.05, L.rp(DARK_I), 3)
			L.rod(pt, T, knee, foot, 0.05, L.rp(DARK_I), 3)
	var hd := M.part(S, 2)
	var Th := _piv(Tb, Vector3(0.3, 0.0, 0.72), _f(a, "scan"), _f(a, "elev") - 0.25 * maxf(0.0, _f(a, "kick")))
	var k := _f(a, "rec") * 0.08
	L.rod(hd, Th, Vector3(0.3, 0.0, 0.72), Vector3(0.45 - k, 0.0, 1.1), 0.06, L.rp(STEEL), 4)
	L.bx(hd, Th, 0.2 - k, 0.9 - k, -0.2, 0.2, 1.05, 1.32, L.rp(DARK_I))
	M.dpx(hd, Th, Vector3(0.92 - k, -0.1, 1.2), AMBER, Vector3(1, 0, 0))
	M.dpx(hd, Th, Vector3(0.92 - k, 0.1, 1.2), AMBER, Vector3(1, 0, 0))
	if a.has("flash") or a.has("smoke"):                                                    # flechette tube under the sensor head
		_flash(hd, Th, Vector3(0.92 - k, 0.0, 1.1), Vector3(1, 0, 0), _f(a, "flash") * 0.22)
		_smoke(hd, Th, Vector3(0.7, 0.0, 1.0), _f(a, "smoke"), 0.3)
	var ld := _f(a, "ld")
	if ld > 0.0:                                                                            # magazine drops out and the new one seats
		var m := Vector3(0.1, -0.45, 0.85).lerp(Vector3(0.45, -0.18, 1.05), clampf(ld * 1.3, 0.0, 1.0))   # carried up from the belly rack
		L.bx(hd, Th, m.x - 0.12, m.x + 0.12, m.y - 0.07, m.y + 0.07, m.z - 0.22, m.z, L.rp(OCHRE))


## Reload cover / hatch opening over reload progress ld: opens fast, stays open, closes at the end.
static func _open(ld: float) -> float:
	if ld <= 0.0:
		return 0.0
	return clampf(ld / 0.2, 0.0, 1.0) * clampf((0.95 - ld) / 0.3, 0.0, 1.0)


## Two-blade tail rotor (two crossed lines, period PI/2) about centre c in the side plane, at angle ang.
static func _tail_blades(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ang: float) -> void:
	for j in 2:
		var t := ang + PI * 0.5 * j
		var d := Vector3(cos(t), 0, sin(t)) * r
		M.dline(pt, T, c - d, c + d, BLADE, Vector3(0, 1, 0))


## Body pose of a legged unit for its gait (walk cycle, standing weight shift, or the shot / turn pose as given).
static func _body(a: Dictionary, kind: String) -> Dictionary:
	if a.is_empty():
		return a
	var b := a.duplicate()
	var t := _f(a, "gait")
	var amp: Array = {"trot": [0.04, 0.03], "dog": [0.03, 0.04], "walk4": [0.07, 0.02]}[kind]
	if a.has("gait"):
		if kind == "walk4":   # body rides lowest as each foot comes down, rolls away from the swinging leg
			b["lift"] = _f(a, "lift") + amp[0] * cos(4.0 * TAU * t) - amp[0]
			b["roll"] = _f(a, "roll") + amp[1] * sin(TAU * t)
			b["pitch"] = _f(a, "pitch") + 0.012 * sin(TAU * (t + 0.125))
		else:                 # trot: two bounces a cycle, slight pitch as each diagonal lands
			b["lift"] = _f(a, "lift") + amp[0] * cos(2.0 * TAU * t)
			b["pitch"] = _f(a, "pitch") + amp[1] * sin(2.0 * TAU * t)
	elif a.has("shift"):
		b["roll"] = 0.025 * _f(a, "shift")
		b["lift"] = -0.015 * absf(_f(a, "shift"))
	if a.has("kick"):
		b["pitch"] = _f(a, "pitch") * (-1.0 if kind == "dog" else 1.0)
		if kind == "dog":
			b["fwd"] = 0.09 * maxf(0.0, _f(a, "kick"))
			b["lift"] = -0.03 * maxf(0.0, _f(a, "kick"))
	return b


# ------------------------------------------------------------------ MOTION12 (G12 slice 12, third wave)
## One gait per walker (docs/g12/MOTION12_CONTRACT.md, docs/g12/anim12/m_roster.md). Legs in this order; `phase` is
## where each leg's swing starts in the cycle (0..1), `duty` the share of the cycle a foot is down, `lift` the swing
## height (m), `fx` the resting foot position along travel (m), `side` +1 left / -1 right, `fore` front legs,
## `turn` the sweep of a step-turn cycle (rad), `load` the body's answer to the legs [sink m, roll rad, pitch rad]
## and `win` the share of stance over which a landing foot takes the weight.
## Quadrupeds: lateral-sequence walk LH, LF, RH, RF a quarter cycle apart; duty 0.75 (heavy machines and the load
## carrier: a statically stable crawl, three feet always down) or 0.7 (the dog). Hexapod: alternating tripod.
## Biped: walk with double support (duty 0.6).
const GAIT12 := {
	"heavy": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75, "lift": 0.6, "fx": [-3.5, 3.5, -3.5, 3.5], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.2, "load": [0.07, 0.022, 0.012], "win": 0.3},
	"mule": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75, "lift": 0.22, "fx": [-0.8, 0.9, -0.8, 0.9], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.3, "load": [0.035, 0.03, 0.02], "win": 0.3},
	"dog": {"phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.7, "lift": 0.1, "fx": [-0.28, 0.32, -0.28, 0.32], "side": [1, 1, -1, -1],
		"fore": [false, true, false, true], "turn": 0.45, "load": [0.02, 0.05, 0.04], "win": 0.3},
	"spider": {"phase": [0.0, 0.5, 0.0, 0.5, 0.0, 0.5], "duty": 0.55, "lift": 0.16, "fx": [-0.798, 0.0, 0.798, -0.798, 0.0, 0.798],
		"side": [1, 1, 1, -1, -1, -1], "fore": [false, false, true, false, false, true], "turn": 0.4, "load": [0.02, 0.03, 0.02], "win": 0.25},
	"light": {"phase": [0.0, 0.5], "duty": 0.6, "lift": 0.32, "fx": [0.15, 0.15], "side": [1, -1], "fore": [true, true],
		"turn": 0.5, "load": [0.07, 0.045, 0.02], "win": 0.35}}


## Foot offset of one leg at cycle time t: swing starts at s and lasts 1 - duty (lifted on a smooth arc, carried
## forward over the stance length), then the foot is planted and goes back in the body frame at exactly body speed
## (stride = metres the body travels per cycle; stance length = stride * duty). Returns (along travel, 0, lift).
static func gait12(t: float, s: float, duty: float, stride: float, lift: float) -> Vector3:
	var tau := fposmod(t - s, 1.0)
	var sw := 1.0 - duty
	var ln := stride * duty
	if tau < sw:
		var u := tau / sw
		var e := u * u * (3.0 - 2.0 * u)
		return Vector3(ln * (-0.5 + e), 0, lift * sin(PI * u))
	return Vector3(ln * (0.5 - (tau - sw) / duty), 0, 0)


## Posed foot of leg l from its rest point f0: walking (a.gait, metres per cycle a.D) or stepping round on the spot
## (a.tstep, toward a.turn_s: planted feet turn back about the body centre while the body turns, the lifted foot
## swings round ahead). Otherwise f0.
static func _foot12(a: Dictionary, gk: String, l: int, f0: Vector3) -> Vector3:
	var g: Dictionary = GAIT12[gk]
	if a.has("tstep"):
		var o := gait12(_f(a, "tstep"), float(g.phase[l]), float(g.duty), float(g.turn) / float(g.duty), float(g.lift) * 0.8)
		var w := _f(a, "turn_s") * o.x
		return Vector3(f0.x * cos(w) - f0.y * sin(w), f0.x * sin(w) + f0.y * cos(w), f0.z + o.z)
	if a.has("gait"):
		return f0 + gait12(_f(a, "gait"), float(g.phase[l]), float(g.duty), float(a.get("D", 1.0)), float(g.lift))
	return f0


## Body pose of a walker from its own legs: it sinks as each landing foot takes the weight and rises again in
## mid-stance, rolls toward the side carrying it (away from a lifted leg), dips its nose a little on each fore-foot
## plant and lifts it on each hind-foot plant. Poses without a gait go to _body (old kinds) or stay as they are.
static func _body12(a: Dictionary, gk: String, old: String) -> Dictionary:
	var key := "gait" if a.has("gait") else ("tstep" if a.has("tstep") else "")
	if key == "":
		return _body(a, old) if old != "" else a
	var g: Dictionary = GAIT12[gk]
	var t := _f(a, key)
	var duty := float(g.duty)
	var sw := 1.0 - duty
	var win := float(g.win)
	var sink := 0.0
	var roll := 0.0
	var pitch := 0.0
	for l in (g.phase as Array).size():
		var tau := fposmod(t - float(g.phase[l]), 1.0)
		if tau < sw:
			roll += float(g.side[l]) * sin(PI * tau / sw)
		else:
			var v := (tau - sw) / duty
			if v < win:
				var im := sin(PI * v / win)
				sink += im
				pitch += (-1.0 if bool(g.fore[l]) else 0.5) * im
	var ld: Array = g.load
	var b := a.duplicate()
	b["lift"] = _f(a, "lift") - float(ld[0]) * sink
	b["roll"] = _f(a, "roll") + float(ld[1]) * roll
	b["pitch"] = _f(a, "pitch") + float(ld[2]) * pitch
	return b


## How far a carried gun lags the body's pitch (rad): it still points where the body pointed a moment ago.
static func _lag12(a: Dictionary, gk: String) -> float:
	var key := "gait" if a.has("gait") else ("tstep" if a.has("tstep") else "")
	if key == "":
		return 0.0
	var a2 := a.duplicate()
	a2[key] = _f(a, key) - 0.08
	return _f(_body12(a2, gk, ""), "pitch") - _f(_body12(a, gk, ""), "pitch")


## The gait record for the manifest (motion12.gait), from the same functions that pose the legs: n frames at the
## cycle times the generator draws ((i + 0.5) / n), stride D metres per cycle.
static func gait12_data(gk: String, n: int, D: float) -> Dictionary:
	var g: Dictionary = GAIT12[gk]
	var nl := (g.phase as Array).size()
	var fx: Array = []
	var fz: Array = []
	for i in n:
		var a := {"gait": (float(i) + 0.5) / float(n), "D": D}
		var rx: Array = []
		var rz: Array = []
		for l in nl:
			var p := _foot12(a, gk, l, Vector3(float(g.fx[l]), 0, 0))
			rx.append(snappedf(p.x, 0.0001))
			rz.append(snappedf(p.z, 0.0001))
		fx.append(rx)
		fz.append(rz)
	return {"legs": nl, "duty": float(g.duty), "stride_m": D, "phase": (g.phase as Array).duplicate(), "feet_x": fx, "feet_z": fz,
		"order": "LH, LF, RH, RF" if nl == 4 else ("left rear, mid, front; right rear, mid, front" if nl == 6 else "left, right")}


## A spinning part as the spin layer draws it: a faint disc with each blade as a dark streak and a fading blur
## fan behind it (the turn seen at a game frame rate). Plane of the disc: centre c, unit axes u and v (blade at
## angle t points along u cos t + v sin t), radius r, nb blades, blade angle ang.
static var SPIN_NODISC := false   # set by the generator: draw the blades without the disc (to tell them apart over the body)
static func _spin12(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, r: float, ang: float, nb: int, nrm := Vector3(0, 0, 1),
		bc := Color(0.14, 0.15, 0.14)) -> void:
	var pts: Array = []
	for i in 20:
		var t := TAU * i / 20.0
		pts.append(c + (u * cos(t) + v * sin(t)) * r)
	if not SPIN_NODISC:
		M.dpoly(pt, T, pts, Color(0.8, 0.85, 0.8, 0.16), nrm)
	for i in nb:
		var t := ang + TAU * i / nb
		for j in range(3, -1, -1):
			var tj := t - 0.16 * j * (4.0 / maxf(2.0, float(nb)))
			var col := Color(bc.r, bc.g, bc.b, 0.7) if j == 0 else Color(bc.r + 0.02, bc.g + 0.02, bc.b + 0.02, 0.5 - 0.13 * j)
			M.dline(pt, T, c + (u * cos(tj) + v * sin(tj)) * r * 0.08, c + (u * cos(tj) + v * sin(tj)) * r * (1.0 - 0.03 * j), col, nrm)


# ------------------------------------------------------------------ HD12 (G12 slice 12, second wave)
## Surface detail for the @2x sheet only (docs/g12/HD12_CONTRACT.md). It is added to the built model in its own
## metres, before tools/art/g12_roster.gd places the model at twice the size; build() never calls it, so every
## normal sheet is unchanged. Per unit: [plating, seam pitch (m), stowage on the main deck, wear 0..1,
## smallest face (m2) that gets detail]. Plating: "rivet" (riveted / bolted armour of the human vehicles),
## "lip" (machine plate with a lit lip on the edges toward the light), "skin" (aircraft skin: flush panel lines
## and soft rivet rows).
const HD_STYLE := {
	"a_cg_apc": ["rivet", 1.1, true, 1.0, 0.12], "a_cg_ghost_runner": ["rivet", 0.9, true, 0.9, 0.08],
	"a_cg_net_ugv": ["rivet", 0.5, false, 0.6, 0.03], "a_cg_seismic_crawler": ["rivet", 1.2, true, 1.0, 0.12],
	"a_cg_suit_cage_truck": ["rivet", 1.3, false, 0.9, 0.12], "a_cg_ward_coach": ["rivet", 1.1, true, 1.0, 0.12],
	"a_cg_exo_mule": ["lip", 0.6, true, 0.6, 0.04], "a_cg_tracker": ["lip", 0.4, false, 0.4, 0.02],
	"a_cg_spider_killer": ["lip", 0.4, false, 0.5, 0.02], "a_g71_heavy_mech": ["lip", 0.95, false, 1.0, 0.1],
	"a_g71_light_mech": ["lip", 0.8, false, 0.8, 0.06], "a_cg_cap_knife": ["skin", 1.0, false, 0.4, 0.1],
	"a_cg_decoy_flare": ["skin", 0.3, false, 0.3, 0.015], "a_cg_medevac_hook": ["skin", 1.0, false, 0.5, 0.1],
	"a_cg_qrf_vtol": ["skin", 1.0, false, 0.5, 0.1], "a_cg_sensor_drone": ["skin", 0.4, false, 0.3, 0.03],
	"a_cg_shade_dart": ["skin", 1.0, false, 0.4, 0.1], "a_cg_watch_rotor": ["skin", 1.0, false, 0.5, 0.1]}
const HD_GLINT := Color8(214, 236, 240)
const HD_LIGHT := Vector3(0.55, -0.35, 0.75)   # toward the light (upper left of the screen)
const HD_STOW := Color8(92, 96, 70)
const HD_STRAP := Color8(52, 50, 40)
static var HD_STATS := {}   # id -> what hd_detail added on the last call (for docs/g12/anim12/hd_roster.md)


static func hd_detail(S: Array, id: String, k := 2.0) -> void:
	var st: Array = HD_STYLE.get(id, ["rivet", 1.2, false, 0.6, 0.12])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + absi(id.hash()) % 997
	var cnt := {"seam": 0, "bolt": 0, "vent": 0, "wear": 0, "hatch": 0, "glint": 0, "stow": 0, "lip": 0}
	var deck: Dictionary = {}
	var deck_a := 0.0
	var deck_p: Dictionary = {}
	for p in S.duplicate():
		if p.has("draw"):
			continue
		var pre: Array = []
		var post: Array = []
		var best: Dictionary = {}
		var best_a := 0.0
		for fc in p.f:
			if not bool(fc.edge) or ((fc.rp as Array)[0] as Color).a < 0.99:
				continue   # smoke, flame, rotor discs: no surface
			_hd_tone(fc, k)
			var a := _hd_area(fc.w)
			if bool(fc.glass) or _hd_lens(fc):
				_hd_glint(post, fc, cnt)
				continue
			if bool(fc.team) or a < float(st[4]):
				continue
			_hd_face(pre, fc, a, st, rng, cnt)
			if (fc.n as Vector3).z > 0.8 and a > best_a:
				best_a = a
				best = fc
		for d in p.dec:   # painted points and glazing decals
			_hd_dec(post, d, cnt)
		if best_a > 1.4 or (best_a > float(st[4]) * 8.0 and best_a > 0.2):
			_hd_hatch(pre, best, cnt)
		if best_a > deck_a:
			deck_a = best_a
			deck = best
			deck_p = p
		p.dec = pre + (p.dec as Array) + post
	if bool(st[2]) and deck_a > 0.25:
		_hd_stow(S, deck_p, deck, cnt)
	HD_STATS[id] = cnt


## The renderer darkens faces low on the hull (0.05..0.95 m up). At twice the size that band would move, so the
## face's tone step is corrected to stay what it is on the normal sheet.
static func _hd_tone(fc: Dictionary, k: float) -> void:
	if int(fc.t) >= 0:
		return
	var z := (fc.c as Vector3).z
	fc.dt = int(fc.dt) + int(z * k < 0.95 and z * k > 0.05) - int(z < 0.95 and z > 0.05)


static func _hd_area(w: PackedVector3Array) -> float:
	var a := Vector3.ZERO
	for i in w.size():
		a += w[i].cross(w[(i + 1) % w.size()])
	return a.length() * 0.5


static func _hd_lens(fc: Dictionary) -> bool:   # glazing and sensor lenses: blue, cyan or green glass tones
	var rp: Array = fc.rp
	var c: Color = rp[rp.size() / 2]
	return (c.b - c.r > 0.12 and c.g > c.r) or (c.g - c.r > 0.2 and c.b > c.r + 0.05)


## [base, dark, light] of the face as the renderer will shade it.
static func _hd_cols(fc: Dictionary) -> Array:
	var rp: Array = fc.rp
	var t: int = fc.t if int(fc.t) >= 0 else M.tone(fc.n)
	if int(fc.t) < 0 and (fc.c as Vector3).z < 0.95 and (fc.c as Vector3).z > 0.05:
		t -= 1
	t = clampi(t + int(fc.dt), 0, rp.size() - 1)
	var base: Color = rp[t]
	var dk: Color = (rp[maxi(t - 1, 0)] as Color).darkened(0.22 if t > 0 else 0.35)
	var lt: Color = (rp[mini(t + 1, rp.size() - 1)] as Color).lightened(0.06 if t < rp.size() - 1 else 0.14)
	return [base, dk, lt]


static func _hd_l(out: Array, a: Vector3, b: Vector3, col: Color, n: Vector3) -> void:
	out.append({"k": "line", "a": a + n * 0.012, "b": b + n * 0.012, "col": col, "n": n})


static func _hd_p(out: Array, a: Vector3, col: Color, n: Vector3) -> void:
	out.append({"k": "px", "a": a + n * 0.012, "col": col, "team": false, "n": n})


## Face frame: [u (long edge), v, inset outline, u extent, v extent].
static func _hd_frame(fc: Dictionary, inset: float) -> Array:
	var w: PackedVector3Array = fc.w
	var n: Vector3 = fc.n
	var c: Vector3 = fc.c
	var u := Vector3.ZERO
	for i in w.size():
		var e := w[(i + 1) % w.size()] - w[i]
		if e.length() > u.length():
			u = e
	if u.length() < 0.02:
		return []
	u = u.normalized()
	var v := n.cross(u).normalized()
	var q := PackedVector3Array()
	for p in w:
		var r := (p - c).length()
		q.append(c + (p - c) * maxf(0.0, 1.0 - inset / maxf(r, 0.001)))
	var ux := Vector2(1e9, -1e9)
	var vx := Vector2(1e9, -1e9)
	for p in q:
		ux = Vector2(minf(ux.x, (p - c).dot(u)), maxf(ux.y, (p - c).dot(u)))
		vx = Vector2(minf(vx.x, (p - c).dot(v)), maxf(vx.y, (p - c).dot(v)))
	return [u, v, q, ux, vx]


## Seams, bolts / rivets or lit lips, vents and wear on one flat face (world metres).
static func _hd_face(out: Array, fc: Dictionary, area: float, st: Array, rng: RandomNumberGenerator, cnt: Dictionary) -> void:
	var sz := clampf(sqrt(float(st[4]) / 0.12), 0.35, 1.0)   # small units: everything closer together
	var fr := _hd_frame(fc, 0.09 * sz)
	if fr.is_empty():
		return
	var n: Vector3 = fc.n
	var c: Vector3 = fc.c
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var q: PackedVector3Array = fr[2]
	var ux: Vector2 = fr[3]
	var vx: Vector2 = fr[4]
	var cols := _hd_cols(fc)
	var dk: Color = cols[1]
	var lt: Color = cols[2]
	var kind := String(st[0])
	var pitch := float(st[1])
	# panel seams across the long axis every pitch metres, one along it on a wide face
	if area >= 0.8 * sz * sz and ux.y - ux.x > pitch * 1.4:
		var m := int(floor((ux.y - ux.x) / pitch))
		for j in range(1, m + 1):
			var seg := _hd_clip(q, c, u, v, ux.x + (ux.y - ux.x) * float(j) / float(m + 1), true, 0.3 * sz)
			if seg.size() == 2:
				_hd_l(out, seg[0], seg[1], dk, n)
				cnt.seam += 1
				if kind == "lip":
					_hd_l(out, seg[0] + u * 0.035 * sz, seg[1] + u * 0.035 * sz, lt, n)
	if area >= 1.2 * sz * sz and vx.y - vx.x > 1.3 * sz:
		var seg2 := _hd_clip(q, c, u, v, 0.0, false, 0.3 * sz)
		if seg2.size() == 2:
			_hd_l(out, seg2[0], seg2[1], dk, n)
			cnt.seam += 1
	# rivets / bolts round the plate, a lit lip on machine plate, flush rivet rows on aircraft skin
	if kind == "lip":
		if area >= 0.5 * sz * sz:
			for i in q.size():
				var a := q[i]
				var b := q[(i + 1) % q.size()]
				if a.distance_to(b) > 0.4 * sz and ((a + b) * 0.5 - c).dot(HD_LIGHT) > 0.0:
					_hd_l(out, a, b, lt, n)
					cnt.lip += 1
	else:
		var gap := (0.24 if kind == "rivet" else 0.18) * sz
		var rc: Color = dk if kind == "rivet" else (cols[0] as Color).lerp(dk, 0.55)
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			var nr := int(a.distance_to(b) / gap)
			for j in range(1, nr):
				var r := a.lerp(b, float(j) / float(nr))
				_hd_p(out, r, rc, n)
				cnt.bolt += 1
				if kind == "rivet" and (r - c).dot(HD_LIGHT) > 0.0 and j % 2 == 0:
					_hd_p(out, r + (HD_LIGHT - n * n.dot(HD_LIGHT)).normalized() * 0.03 * sz, lt, n)   # lit bolt head
		# a lit edge on the side toward the light
		if n.z > 0.5:
			for i in q.size():
				var a := q[i]
				var b := q[(i + 1) % q.size()]
				if a.distance_to(b) > 0.35 * sz and ((a + b) * 0.5 - c).dot(HD_LIGHT) > 0.05:
					_hd_l(out, a, b, lt, n)
					cnt.lip += 1
					break
	# louvred vents on side plates
	if absf(n.z) < 0.55 and area >= 0.45 * sz * sz and area < 4.0 and rng.randf() < (0.25 if kind == "skin" else 0.45):
		var gl := minf(0.42 * sz, (vx.y - vx.x) * 0.35)
		var gx := ux.x + (ux.y - ux.x) * (0.25 + 0.5 * rng.randf())
		for j in 4:
			var o := c + u * (gx + (j - 1.5) * 0.07 * sz)
			_hd_l(out, o - v * gl * 0.5, o + v * gl * 0.5, dk, n)
		_hd_l(out, c + u * (gx - 0.14 * sz) - v * gl * 0.5, c + u * (gx + 0.14 * sz) - v * gl * 0.5, lt, n)
		cnt.vent += 1
	# wear: chipped paint on upper faces, grime and mud low down
	var nw := mini(14, int(area / (sz * sz) * (3.0 if n.z > 0.5 else 1.5) * float(st[3])))
	for j in nw:
		var p := c + u * lerpf(ux.x, ux.y, rng.randf()) + v * lerpf(vx.x, vx.y, rng.randf())
		if n.z > 0.5:
			_hd_p(out, p, lt.lightened(0.12), n)
			if rng.randf() < 0.5:
				_hd_p(out, p + u * 0.04 * sz, lt, n)
			cnt.wear += 1
		elif c.z < 1.2:
			_hd_p(out, p, (cols[0] as Color).darkened(0.25).lerp(Color8(70, 58, 40), 0.3), n)
			cnt.wear += 1


## The part of the line (across: u = x0, else v = 0) inside the convex outline q.
static func _hd_clip(q: PackedVector3Array, c: Vector3, u: Vector3, v: Vector3, x0: float, across: bool, mn: float) -> Array:
	var ts: Array = []
	for i in q.size():
		var a := q[i] - c
		var b := q[(i + 1) % q.size()] - c
		var sa := (a.dot(u) - x0) if across else a.dot(v)
		var sb := (b.dot(u) - x0) if across else b.dot(v)
		if (sa <= 0.0 and sb > 0.0) or (sb <= 0.0 and sa > 0.0):
			var p := a.lerp(b, sa / (sa - sb))
			ts.append(p.dot(v) if across else p.dot(u))
	if ts.size() < 2:
		return []
	ts.sort()
	var t0: float = ts[0]
	var t1: float = ts[ts.size() - 1]
	if t1 - t0 < mn:
		return []
	if across:
		return [c + u * x0 + v * t0, c + u * x0 + v * t1]
	return [c + u * t0, c + u * t1]


## Optics and glazing: a glint on the corner toward the light and a dark rim on the far one.
static func _hd_glint(out: Array, fc: Dictionary, cnt: Dictionary) -> void:
	var w: PackedVector3Array = fc.w
	var c: Vector3 = fc.c
	var n: Vector3 = fc.n
	var bi := 0
	var lo := 0
	for i in w.size():
		if (w[i] - c).dot(HD_LIGHT) > (w[bi] - c).dot(HD_LIGHT):
			bi = i
		if (w[i] - c).dot(HD_LIGHT) < (w[lo] - c).dot(HD_LIGHT):
			lo = i
	_hd_p(out, c.lerp(w[bi], 0.45), HD_GLINT, n)
	_hd_p(out, c.lerp(w[bi], 0.25), HD_GLINT.darkened(0.2), n)
	_hd_p(out, c.lerp(w[lo], 0.7), DARK, n)
	cnt.glint += 1


## Decals at hi-def: a painted point (lamp, lens, sight, bolt head) is one normal pixel, which would shrink to one
## hi-def pixel; it gets a second pixel above it so it keeps its size, lit when it is glass. Glazing panels get a
## glint on the corner toward the light.
static func _hd_dec(out: Array, d: Dictionary, cnt: Dictionary) -> void:
	var col: Color = d.get("col", Color.BLACK)
	var glass := (col.b - col.r > 0.12 and col.g > col.r) or (col.g - col.r > 0.2 and col.b > col.r + 0.05)
	match String(d.k):
		"px":
			var e := d.duplicate()
			e.a = (d.a as Vector3) + Vector3(0, 0, 0.028)
			if glass:
				e.col = col.lightened(0.45)
				cnt.glint += 1
			out.append(e)
		"poly":
			if glass and not bool(d.get("team", false)):
				var w: PackedVector3Array = d.w
				var c := Vector3.ZERO
				for q in w:
					c += q
				c /= float(w.size())
				var bi := 0
				for i in w.size():
					if (w[i] - c).dot(HD_LIGHT) > (w[bi] - c).dot(HD_LIGHT):
						bi = i
				var n: Vector3 = d.get("n", Vector3.ZERO)
				out.append({"k": "px", "a": c.lerp(w[bi], 0.55) + n * 0.01, "col": HD_GLINT, "team": false, "n": n})
				out.append({"k": "px", "a": c.lerp(w[bi], 0.35) + n * 0.01, "col": col.lightened(0.3), "team": false, "n": n})
				out.append({"k": "line", "a": c.lerp(w[bi], 0.2) + n * 0.01, "b": c.lerp(w[(bi + 1) % w.size()], 0.5) + n * 0.01,
					"col": col.lightened(0.18), "n": n})
				cnt.glint += 1


## Access hatch on the largest deck of a part: frame, shadowed lower edges, lit upper edges, handle and hinges.
static func _hd_hatch(out: Array, fc: Dictionary, cnt: Dictionary) -> void:
	var a := _hd_area(fc.w)
	var fr := _hd_frame(fc, 0.0)
	if fr.is_empty():
		return
	var n: Vector3 = fc.n
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var ux: Vector2 = fr[3]
	var h := clampf(sqrt(a) * 0.22, 0.1, 0.34)
	var c: Vector3 = (fc.c as Vector3) + u * (ux.x * 0.35)   # toward the rear of the deck
	var cols := _hd_cols(fc)
	var dk: Color = cols[1]
	var lt: Color = cols[2]
	var p0 := c - u * h - v * h
	var p1 := c + u * h - v * h
	var p2 := c + u * h + v * h
	var p3 := c - u * h + v * h
	for e: Array in [[p0, p1], [p1, p2], [p2, p3], [p3, p0]]:
		var mid: Vector3 = ((e[0] as Vector3) + (e[1] as Vector3)) * 0.5 - c
		_hd_l(out, e[0], e[1], lt if mid.dot(HD_LIGHT) > 0.0 else dk, n)
	_hd_l(out, c - v * h * 0.4, c + v * h * 0.4, lt, n)               # handle
	_hd_p(out, p0.lerp(p3, 0.25) - u * 0.03, dk, n)                   # hinges
	_hd_p(out, p0.lerp(p3, 0.75) - u * 0.03, dk, n)
	cnt.hatch += 1


## Stowage on the main deck: a strapped kit box and a pair of jerrycans, as solid boxes with strap lines.
static func _hd_stow(S: Array, p: Dictionary, fc: Dictionary, cnt: Dictionary) -> void:
	var fr := _hd_frame(fc, 0.0)
	if fr.is_empty():
		return
	var n: Vector3 = fc.n
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var ux: Vector2 = fr[3]
	var vx: Vector2 = fr[4]
	var s := clampf(sqrt(_hd_area(fc.w)) * 0.16, 0.08, 0.3)
	var pt := M.part(S, float(p.layer), float(p.bias) + 0.01)
	var c0: Vector3 = (fc.c as Vector3) + u * (ux.y * 0.55) + v * (vx.x * 0.45)
	_hd_box(pt, c0 + n * s * 0.6, u * s * 1.4, v * s, n * s * 0.6, HD_STOW)
	for j in 3:   # straps
		var o := c0 + u * s * 1.4 * (float(j) - 1.0) * 0.6
		pt.dec.append({"k": "line", "a": o - v * s * 1.02 + n * s * 1.22, "b": o + v * s * 1.02 + n * s * 1.22, "col": HD_STRAP, "n": n})
	var c1: Vector3 = (fc.c as Vector3) + u * (ux.y * 0.55) + v * (vx.y * 0.5)
	for j in 2:   # jerrycans standing side by side
		var cj := c1 + u * s * 0.75 * (float(j) - 0.5) * 1.1
		_hd_box(pt, cj + n * s * 0.9, u * s * 0.36, v * s * 0.6, n * s * 0.9, Color8(84, 92, 62))
		pt.dec.append({"k": "px", "a": cj + n * s * 1.82 + v * s * 0.3, "col": STEEL, "team": false, "n": n})
	cnt.stow += 1


## A solid box in world metres: centre c, half axes a, b, h.
static func _hd_box(pt: Dictionary, c: Vector3, a: Vector3, b: Vector3, h: Vector3, col: Color) -> void:
	var rp: Array = L.rp(col)
	for ax: Array in [[a, b, h], [-a, b, h], [b, h, a], [-b, h, a], [h, a, b], [-h, a, b]]:
		var nn: Vector3 = ax[0]
		var e1: Vector3 = ax[1]
		var e2: Vector3 = ax[2]
		var fcn := c + nn
		var w := PackedVector3Array([fcn - e1 - e2, fcn + e1 - e2, fcn + e1 + e2, fcn - e1 + e2])
		pt.f.append({"w": w, "n": nn.normalized(), "c": fcn, "rp": rp, "team": false, "t": -1, "dt": 0, "edge": true,
			"glass": false})
		pt.sum += fcn
		pt.n += 1
