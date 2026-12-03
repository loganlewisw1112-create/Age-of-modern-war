extends RefCounted
## G12 ART-02: design models for the 10 vehicles and 7 aircraft of assets/art/shared_roster.json that borrow another
## definition's sprite today. Metre-scale models on the project kit (tools/art/g12_lib.gd); one builder per definition,
## each with its own hull and outline. Design proposals for the owner's review: nothing here is wired into the game.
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


static func build(id: String, S: Array, T: Dictionary) -> void:
	match id:
		"a_cg_apc": apc(S, T)
		"a_cg_exo_mule": mule(S, T)
		"a_cg_ghost_runner": runner(S, T)
		"a_cg_net_ugv": net_ugv(S, T)
		"a_cg_seismic_crawler": seismic(S, T)
		"a_cg_suit_cage_truck": cage_truck(S, T)
		"a_cg_tracker": dog(S, T)
		"a_cg_ward_coach": coach(S, T)
		"a_g71_heavy_mech": heavy_mech(S, T)
		"a_g71_light_mech": light_mech(S, T)
		"a_cg_cap_knife": knife(S, M.sub(T, Vector3(0, 0, ALT)))
		"a_cg_decoy_flare": decoy(S, M.sub(T, Vector3(0, 0, 2.0)))
		"a_cg_medevac_hook": hook(S, M.sub(T, Vector3(0, 0, ALT)))
		"a_cg_qrf_vtol": vtol(S, M.sub(T, Vector3(0, 0, ALT)))
		"a_cg_sensor_drone": sensor_drone(S, M.sub(T, Vector3(0, 0, 2.0)))
		"a_cg_shade_dart": dart(S, M.sub(T, Vector3(0, 0, ALT)))
		"a_cg_watch_rotor": watch(S, M.sub(T, Vector3(0, 0, ALT)))


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float, rc := 0.0) -> void:
	M.dpoly(pt, T, [Vector3(f0, rc - hw, z), Vector3(f1, rc - hw, z), Vector3(f1, rc + hw, z), Vector3(f0, rc + hw, z)], TEAMG,
		Vector3(0, 0, 1), true)


static func _ell(rw: float, zc: float, rh: float, n := 8) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * (i + 0.5) / n
		o.append(Vector2(cos(a) * rw, zc + sin(a) * rh))
	return o


static func _rotor(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph := 0.4) -> void:
	var pts: Array = []
	for i in 16:
		pts.append(c + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * r)
	M.dpoly(pt, T, pts, DISC)
	for i in 2:
		var a := ph + PI * 0.5 * i
		M.dline(pt, T, c - Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(a), sin(a), 0) * r, BLADE)


static func _circle(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 12) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r)
	M.dpoly(pt, T, pts, col, Vector3(0, 0, 1))


# ------------------------------------------------------------------ vehicles
## Bulwark APC: tracked carrier that plants a folding armoured wall, wider than the hull, in front of itself.
static func apc(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.2, 2.9, 1.2, 0.56, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.4, 3.0, -1.48, 1.48, 0.6, 1.9, L.rp(CGH), Vector3(1.4, 0.2, 0.25))
	L.bx(pt, T, -3.2, 0.3, -1.3, 1.3, 1.9, 2.35, L.rp(CGH), Vector3(0.5, 0.1, 0.2))
	_team(pt, T, -2.8, -1.9, 0.8, 2.37)
	for i in 3:
		M.dpx(pt, T, Vector3(-2.4 + i * 0.9, 1.31, 2.1), GLASS, Vector3(0, 1, 0))
	var bw := M.part(S, 2)
	L.bx(bw, T, 3.35, 3.55, -2.25, 2.25, 0.2, 2.45, L.rp(CGD))                              # the bulwark wall
	M.dpoly(bw, T, [Vector3(3.57, -0.9, 1.75), Vector3(3.57, 0.9, 1.75), Vector3(3.57, 0.9, 1.95), Vector3(3.57, -0.9, 1.95)],
		Color8(24, 26, 26), Vector3(1, 0, 0))
	for i in 9:
		M.dpoly(bw, T, [Vector3(3.57, -2.25 + i * 0.5, 0.2), Vector3(3.57, -2.0 + i * 0.5, 0.2), Vector3(3.57, -2.0 + i * 0.5, 0.5),
			Vector3(3.57, -2.25 + i * 0.5, 0.5)], OCHRE if i % 2 == 0 else Color8(36, 36, 34), Vector3(1, 0, 0))
	for s in [-1.0, 1.0]:
		L.rod(bw, T, Vector3(2.2, s * 1.2, 1.3), Vector3(3.35, s * 1.9, 1.5), 0.09, L.rp(STEEL))
		L.bx(bw, T, 2.7, 3.35, s * 2.25 - 0.08, s * 2.25 + 0.08, 0.2, 2.2, L.rp(CGD))        # folded wing plates
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.7, 0.0, 2.35, 2.55, 0.62, L.rp(CGD), 8)
	L.bx(tu, T, -1.25, -0.15, -0.48, 0.48, 2.55, 2.98, L.rp(CGH), Vector3(0.25, 0.1, 0.1))
	L.rod(tu, T, Vector3(-0.15, 0.0, 2.8), Vector3(2.3, 0.0, 2.84), 0.07, L.rp(DARK), 4)


## Exo Mule: four-legged walking load carrier. A flat cargo back on legs, no cab and no head.
static func mule(S: Array, T: Dictionary) -> void:
	for sf in [-1.0, 1.0]:
		for sr in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 0.85, sr * 0.45, 1.15)
			var knee := Vector3(sf * 0.85 - 0.3, sr * 0.62, 0.62)
			var foot := Vector3(sf * 0.85 + 0.05, sr * 0.6, 0.06)
			L.beam(lg, T, hip, knee, 0.2, 0.2, L.rp(CGD))
			L.rod(lg, T, knee, foot, 0.08, L.rp(STEEL))
			L.cylz(lg, T, foot.x, foot.y, 0.0, 0.08, 0.16, L.rp(DARK), 6)
	var pt := M.part(S, 2)
	L.bx(pt, T, -1.25, 1.25, -0.5, 0.5, 1.05, 1.4, L.rp(CGH), Vector3(0.1, 0.1, 0.0))
	L.bx(pt, T, 1.25, 1.5, -0.22, 0.22, 1.1, 1.36, L.rp(DARK))
	M.dpx(pt, T, Vector3(1.52, 0.0, 1.25), LENS)
	L.bx(pt, T, -1.1, -0.1, -0.46, 0.46, 1.4, 2.05, L.rp(WOOD))                             # crate
	L.bx(pt, T, 0.05, 0.9, -0.42, 0.42, 1.4, 1.8, L.rp(DARK))                               # battery case
	L.bx(pt, T, -0.9, -0.3, -0.3, 0.3, 2.05, 2.35, L.rp(CGD))                               # bedroll box
	M.dline(pt, T, Vector3(-0.6, 0.47, 1.4), Vector3(-0.6, 0.47, 2.05), DARK, Vector3(0, 1, 0))
	_team(pt, T, 0.2, 0.75, 0.3, 1.82)
	for s in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-1.2, s * 0.5, 1.4), Vector3(-1.2, s * 0.5, 1.85), 0.03, L.rp(STEEL), 3)
		L.rod(pt, T, Vector3(1.2, s * 0.5, 1.4), Vector3(1.2, s * 0.5, 1.85), 0.03, L.rp(STEEL), 3)


## QRF Ghost-Runner: reverse trike. Two front wheels on wide arms, one fat drive wheel behind, a tandem canopy,
## a dorsal fin aerial and a launcher tube on each flank.
static func runner(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		L.wheel(S, T, 1.6, s * 1.45, 0.55, 0.4)
	var rw := M.part(S, 0)
	L.cylr(rw, T, -2.0, 0.72, -0.42, 0.42, 0.72, L.rp(Color8(40, 40, 38)), 12, {"cap_t": 1, "edge": false})
	L.cylr(rw, T, -2.0, 0.72, 0.42, 0.46, 0.36, L.rp(Color8(96, 100, 92)), 8, {"cap_t": 2, "edge": false})
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-2.5, _ell(0.42, 1.25, 0.3)], [-1.1, _ell(0.62, 1.1, 0.55)], [0.7, _ell(0.72, 1.0, 0.6)], [2.4, _ell(0.46, 0.75, 0.32)],
		[3.2, _ell(0.14, 0.62, 0.12)]], sk)
	M.dpoly(pt, T, [Vector3(1.5, -0.36, 1.42), Vector3(1.5, 0.36, 1.42), Vector3(-0.7, 0.42, 1.66), Vector3(-0.7, -0.42, 1.66)], GLASS, Vector3(0.2, 0, 1))
	M.dline(pt, T, Vector3(0.4, -0.4, 1.56), Vector3(0.4, 0.4, 1.56), CGD, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(1.5, 0.38, 1.4), Vector3(-0.7, 0.44, 1.64), Vector3(-0.7, 0.66, 1.25), Vector3(1.5, 0.6, 1.1)], GLASS, Vector3(0, 1, 0.5))
	_team(pt, T, 1.9, 2.6, 0.26, 1.02)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(1.3, s * 0.5, 0.85), Vector3(1.6, s * 1.25, 0.6), 0.08, L.rp(STEEL_D), 4)     # wishbones
		L.rod(pt, T, Vector3(1.9, s * 0.45, 0.8), Vector3(1.6, s * 1.25, 0.5), 0.08, L.rp(STEEL_D), 4)
		L.bx(pt, T, 1.0, 2.2, s * 1.45 - 0.28, s * 1.45 + 0.28, 1.14, 1.24, L.rp(CGD), Vector3(0.3, 0.3, 0.0))   # mudguard
		L.cylf(pt, T, -1.2, 0.5, 0.2, 0.95, L.rp(DARK), 8, {}, -1.0, s * 0.92)               # launcher tube
		M.dpx(pt, T, Vector3(0.52, s * 0.92, 0.95), AMBER, Vector3(1, 0, 0))
		L.beam(pt, T, Vector3(-1.2, s * 0.5, 1.0), Vector3(-2.0, s * 0.52, 0.75), 0.16, 0.3, L.rp(CGD))   # swing arm
	M.prism(pt, T, [Vector3(-0.9, 0.05, 1.6), Vector3(-2.5, 0.05, 1.5), Vector3(-2.9, 0.05, 2.7), Vector3(-2.4, 0.05, 2.7)], Vector3(0, -0.1, 0), sk)
	M.dpx(pt, T, Vector3(-2.65, 0.0, 2.78), RED)


## Net Launcher UGV: small unmanned four-wheeler carrying a cluster of four fat net mortars.
static func net_ugv(S: Array, T: Dictionary) -> void:
	for f in [0.72, -0.72]:
		for s in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.62, 0.36, 0.3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.15, 1.15, -0.48, 0.48, 0.35, 0.82, L.rp(CGH), Vector3(0.25, 0.1, 0.05))
	_team(pt, T, 0.55, 0.95, 0.3, 0.84)
	var ln := M.part(S, 2)
	L.cylz(ln, T, -0.1, 0.0, 0.82, 0.95, 0.42, L.rp(CGD), 8)
	var ax := Vector3(0.62, 0.0, 0.78)
	for i in 2:
		for j in 2:
			var c := Vector3(-0.1 + i * 0.3, -0.2 + j * 0.4, 1.45 + i * 0.1)
			M.cyl(ln, T, c, ax, 0.19, 0.55, 8, L.rp(DARK), {"cap_t": 0})
			M.dpx(ln, T, c + ax.normalized() * 0.57, OCHRE)
	L.rod(ln, T, Vector3(-0.95, 0.0, 0.82), Vector3(-0.95, 0.0, 1.9), 0.04, L.rp(STEEL_D), 3)
	L.bx(ln, T, -1.05, -0.8, -0.14, 0.14, 1.9, 2.1, L.rp(DARK))
	M.dpx(ln, T, Vector3(-0.78, 0.0, 2.0), LENS)


## Seismic Crawler: tracked sensor carrier. A thumper tower hangs off the tail over a ground plate; cable drum amidships.
static func seismic(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -2.4, 2.6, 1.05, 0.5, 0.7)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.6, 2.8, -1.25, 1.25, 0.55, 1.35, L.rp(CGH), Vector3(0.6, 0.15, 0.15))
	L.bx(pt, T, 0.9, 2.2, -1.1, 1.1, 1.35, 2.0, L.rp(CGH), Vector3(0.45, 0.1, 0.12))
	L.glass(pt, T, Vector3(1.05, 1.0, 1.55), Vector3(1.75, 1.0, 1.55), Vector3(1.65, 0.98, 1.85), Vector3(1.05, 0.98, 1.85), Vector3(0, 1, 0))
	_team(pt, T, 1.0, 1.6, 0.6, 2.02)
	L.cylr(pt, T, -0.5, 1.95, -0.55, 0.55, 0.55, L.rp(DARK), 10)                            # geophone cable drum
	for s in [-1.0, 1.0]:
		L.cylr(pt, T, -0.5, 1.95, s * 0.55, s * 0.63, 0.66, L.rp(OCHRE), 10)
	var tw := M.part(S, 2)
	for s in [-1.0, 1.0]:
		L.bx(tw, T, -3.7, -2.5, s * 0.6 - 0.1, s * 0.6 + 0.1, 1.0, 1.25, L.rp(CGD))          # tail arms
		L.rod(tw, T, Vector3(-3.5, s * 0.6, 1.25), Vector3(-3.5, s * 0.6, 4.4), 0.09, L.rp(STEEL_D))
	L.bx(tw, T, -3.75, -3.25, -0.75, 0.75, 4.4, 4.7, L.rp(OCHRE))                           # crosshead
	L.bx(tw, T, -3.85, -3.15, -0.45, 0.45, 2.7, 3.6, L.rp(STEEL_D))                         # drop mass
	L.rod(tw, T, Vector3(-3.5, 0.0, 2.7), Vector3(-3.5, 0.0, 0.2), 0.12, L.rp(STEEL))
	L.cylz(tw, T, -3.5, 0.0, 0.0, 0.2, 0.75, L.rp(STEEL_D), 10)                             # ground plate
	for i in 6:
		L.rod(pt, T, Vector3(-2.2 + i * 0.3, 1.27, 1.35), Vector3(-2.2 + i * 0.3, 1.27, 1.75), 0.03, L.rp(STEEL), 3)   # geophone stakes


## Suit Cage Truck: straddle carrier. A tall four-legged portal on wheel bogies that drives over a sealed containment
## capsule and carries it slung between its legs; the cab rides on top.
static func cage_truck(S: Array, T: Dictionary) -> void:
	for f: float in [-2.7, 2.7]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f - 0.45, s * 1.55, 0.5, 0.45)
			L.wheel(S, T, f + 0.45, s * 1.55, 0.5, 0.45)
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
	for f: float in [-1.3, 1.3]:
		for s: float in [-1.0, 1.0]:
			L.rod(cap, T, Vector3(f, s * 0.6, 3.0), Vector3(f, s * 1.2, 4.3), 0.07, L.rp(STEEL_D), 4)   # sling
	var cb := M.part(S, 2)
	L.bx(cb, T, 1.7, 3.2, 0.1, 1.75, 4.72, 5.9, L.rp(CGH), Vector3(0.4, 0.1, 0.1))         # cab on the top frame
	M.dpoly(cb, T, [Vector3(3.2, 0.25, 5.2), Vector3(3.2, 1.6, 5.2), Vector3(2.95, 1.55, 5.8), Vector3(2.95, 0.3, 5.8)], GLASS, Vector3(1, 0, 0.3))
	L.glass(cb, T, Vector3(1.9, 1.77, 5.2), Vector3(3.0, 1.77, 5.2), Vector3(2.8, 1.7, 5.8), Vector3(1.9, 1.7, 5.8), Vector3(0, 1, 0))
	_team(cb, T, 1.9, 2.7, 0.55, 5.92, 0.92)
	L.bx(cb, T, -2.9, -1.6, -1.2, 1.2, 4.72, 5.4, L.rp(CGD))                               # power pack
	L.rod(cb, T, Vector3(-2.6, -0.8, 5.4), Vector3(-2.6, -0.8, 6.3), 0.1, L.rp(DARK), 5)
	M.dpx(cb, T, Vector3(3.22, 0.9, 4.9), AMBER, Vector3(1, 0, 0))


## CG Tracker Dog: a working dog in a sensor vest (shown here as a real dog; see the open question in the design notes).
static func dog(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var fur: Array = L.rp(TAN)
	for sf in [-0.32, 0.28]:
		for s in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(sf, s * 0.12, 0.42), Vector3(sf + 0.04, s * 0.12, 0.0), 0.05, fur, 4)
	L.bx(pt, T, -0.45, 0.38, -0.15, 0.15, 0.38, 0.66, fur)
	L.bx(pt, T, -0.25, 0.22, -0.17, 0.17, 0.4, 0.69, L.rp(CGD))                             # vest
	_team(pt, T, -0.2, 0.15, 0.12, 0.7)
	L.beam(pt, T, Vector3(0.32, 0.0, 0.6), Vector3(0.56, 0.0, 0.84), 0.16, 0.16, fur)
	L.bx(pt, T, 0.48, 0.72, -0.1, 0.1, 0.78, 0.98, fur)
	L.bx(pt, T, 0.72, 0.9, -0.05, 0.05, 0.78, 0.88, L.rp(DARK))
	for s in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.52, s * 0.07, 0.98), Vector3(0.5, s * 0.09, 1.12), 0.03, L.rp(DARK), 3)
	L.rod(pt, T, Vector3(-0.45, 0.0, 0.6), Vector3(-0.78, 0.0, 0.78), 0.04, fur, 3)
	L.rod(pt, T, Vector3(-0.1, 0.0, 0.69), Vector3(-0.1, 0.0, 0.95), 0.025, L.rp(DARK), 3)
	M.dpx(pt, T, Vector3(-0.1, 0.0, 0.97), AMBER)


## Ward Coach: eight-wheel protection carriage. Low driver pod in front of a tall saloon cabin, running boards and
## grab rails for the escort, and a ward emitter halo held above the roof on four stalks.
static func coach(S: Array, T: Dictionary) -> void:
	for f: float in [-2.9, -1.7, 1.0, 2.4]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.2, 0.5, 0.4)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(SLATE)
	L.bx(pt, T, -3.6, 3.5, -1.15, 1.15, 0.45, 1.3, sk, Vector3(0.5, 0.2, 0.0))
	L.bx(pt, T, 1.5, 3.1, -0.95, 0.95, 1.3, 1.95, sk, Vector3(0.7, 0.1, 0.15))             # driver pod
	M.dpoly(pt, T, [Vector3(2.95, -0.7, 1.45), Vector3(2.95, 0.7, 1.45), Vector3(2.55, 0.65, 1.85), Vector3(2.55, -0.65, 1.85)], GLASS, Vector3(1, 0, 0.6))
	L.bx(pt, T, -3.5, 1.3, -1.15, 1.15, 1.3, 3.0, sk, Vector3(0.3, 0.3, 0.22))             # saloon
	var gold := Color8(196, 164, 84)
	M.dline(pt, T, Vector3(-3.5, 1.17, 1.32), Vector3(3.3, 1.17, 1.32), gold, Vector3(0, 1, 0))
	M.dline(pt, T, Vector3(1.32, -1.0, 1.32), Vector3(1.32, 1.0, 1.32), gold, Vector3(1, 0, 0))
	for i in 3:
		var f0 := -2.9 + i * 1.35
		M.dpoly(pt, T, [Vector3(f0, 1.1, 1.95), Vector3(f0 + 0.8, 1.1, 1.95), Vector3(f0 + 0.8, 1.0, 2.6), Vector3(f0, 1.0, 2.6)], GLASS, Vector3(0, 1, 0.15))
		M.dline(pt, T, Vector3(f0, 1.0, 2.62), Vector3(f0 + 0.8, 1.0, 2.62), gold, Vector3(0, 1, 0.15))
	M.dpoly(pt, T, [Vector3(1.02, -0.7, 2.0), Vector3(1.02, 0.7, 2.0), Vector3(0.95, 0.65, 2.7), Vector3(0.95, -0.65, 2.7)], GLASS, Vector3(1, 0, 0.1))
	_team(pt, T, -3.0, -2.2, 0.6, 3.02)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.2, 1.2, s * 1.33 - 0.18, s * 1.33 + 0.18, 0.78, 0.88, L.rp(STEEL_D))   # running board
		L.rod(pt, T, Vector3(-3.0, s * 1.2, 2.85), Vector3(1.0, s * 1.2, 2.85), 0.05, L.rp(STEEL), 4)   # grab rail
		M.dpx(pt, T, Vector3(3.5, s * 0.8, 0.95), HOT, Vector3(1, 0, 0))
	var hl := M.part(S, 2)
	var c := Vector3(-1.2, 0.0, 4.0)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		L.rod(hl, T, Vector3(c.x + cos(a) * 1.0, sin(a) * 0.9, 3.0), c + Vector3(cos(a) * 1.55, sin(a) * 1.55, 0.0), 0.06, L.rp(STEEL_D), 4)
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		L.rod(hl, T, c + Vector3(cos(a), sin(a), 0) * 1.6, c + Vector3(cos(b), sin(b), 0) * 1.6, 0.13, L.rp(Color8(190, 198, 208)), 5)
		if i % 2 == 0:
			M.dpx(hl, T, c + Vector3(cos(a), sin(a), 0) * 1.75, LENS)
	L.cylz(hl, T, c.x, 0.0, 3.0, 3.35, 0.45, L.rp(CGD), 8)
	M.dpx(hl, T, Vector3(c.x, 0.0, 3.42), LENS)


## Heavy Battle Mech: four-legged gun walker. A low hull slung between four splayed legs carries a turret with one
## long cannon and a missile box on each cheek. Two crew, wider than it is tall.
static func heavy_mech(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 1.3, sr * 1.5, 3.0)
			var knee := Vector3(sf * 2.9, sr * 3.0, 4.4)
			var foot := Vector3(sf * 3.5, sr * 3.6, 0.0)
			L.beam(lg, T, hip, knee, 0.85, 0.85, L.rp(CGH))
			L.bx(lg, T, knee.x - 0.6, knee.x + 0.6, knee.y - 0.6, knee.y + 0.6, knee.z - 0.55, knee.z + 0.55, L.rp(CGD), Vector3(0.15, 0.15, 0.15))
			L.beam(lg, T, knee + Vector3(0, 0, -0.4), foot + Vector3(0, 0, 0.5), 0.7, 0.7, L.rp(CGH))
			L.rod(lg, T, hip + Vector3(0, 0, -0.5), knee + Vector3(sf * 0.2, sr * 0.2, -1.6), 0.12, L.rp(STEEL), 5)   # ram
			L.cylz(lg, T, foot.x, foot.y, 0.0, 0.5, 0.85, L.rp(CGD), 8, {}, 0.55)
	var pt := M.part(S, 2)
	L.bx(pt, T, -2.1, 2.3, -1.7, 1.7, 2.2, 3.8, L.rp(CGH), Vector3(0.6, 0.4, 0.35))
	M.dpoly(pt, T, [Vector3(2.15, -0.9, 2.9), Vector3(2.15, 0.9, 2.9), Vector3(1.85, 0.8, 3.5), Vector3(1.85, -0.8, 3.5)], GLASS, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(-1.6, 1.72, 2.7), Vector3(1.9, 1.72, 2.7), CGD, Vector3(0, 1, 0))
	var tu := M.part(S, 3)
	L.cylz(tu, T, -0.2, 0.0, 3.8, 4.1, 1.35, L.rp(STEEL_D), 10)
	L.bx(tu, T, -1.7, 1.3, -1.25, 1.25, 4.1, 5.2, L.rp(CGD), Vector3(0.7, 0.35, 0.25))
	_team(tu, T, -1.1, -0.2, 0.7, 5.22)
	L.bx(tu, T, 0.9, 1.7, -0.45, 0.45, 4.3, 5.0, L.rp(CGH))                                # mantlet
	L.cylf(tu, T, 1.6, 5.6, 0.2, 4.65, L.rp(DARK), 8)                                      # cannon
	L.cylf(tu, T, 5.6, 6.2, 0.32, 4.65, L.rp(STEEL_D), 8)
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
static func light_mech(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		L.bx(lg, T, -0.35, 0.85, s * 0.7 - 0.28, s * 0.7 + 0.28, 0.0, 0.25, L.rp(CGD), Vector3(0.3, 0.1, 0.05))
		L.beam(lg, T, Vector3(0.15, s * 0.7, 0.25), Vector3(0.55, s * 0.7, 1.35), 0.3, 0.3, L.rp(STEEL_D))
		L.cylr(lg, T, 0.55, 1.35, s * 0.7 - 0.24, s * 0.7 + 0.24, 0.26, L.rp(OCHRE), 8)
		L.beam(lg, T, Vector3(0.55, s * 0.7, 1.35), Vector3(-0.15, s * 0.62, 2.35), 0.42, 0.42, L.rp(CGH))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.6, 0.35, -0.85, 0.85, 2.2, 2.65, L.rp(CGD))                              # pelvis
	L.bx(pt, T, -1.0, -0.4, -0.7, 0.7, 2.65, 4.2, L.rp(CGH))                                # power pack
	_team(pt, T, -0.95, -0.45, 0.5, 4.22)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.8, s * 0.4, 4.2), Vector3(-1.0, s * 0.4, 5.0), 0.1, L.rp(DARK), 5)   # stacks
		L.rod(pt, T, Vector3(-0.4, s * 0.75, 4.2), Vector3(0.75, s * 0.75, 4.45), 0.07, L.rp(OCHRE), 4)   # roll cage
		L.rod(pt, T, Vector3(0.75, s * 0.75, 4.45), Vector3(0.95, s * 0.75, 2.65), 0.07, L.rp(OCHRE), 4)
	L.rod(pt, T, Vector3(0.75, -0.75, 4.45), Vector3(0.75, 0.75, 4.45), 0.07, L.rp(OCHRE), 4)
	L.bx(pt, T, -0.1, 0.35, -0.28, 0.28, 2.65, 3.5, L.rp(Color8(104, 112, 84)))             # pilot
	L.bx(pt, T, 0.0, 0.36, -0.2, 0.2, 3.5, 3.88, L.rp(Color8(60, 66, 60)))
	M.dpx(pt, T, Vector3(0.38, 0.0, 3.7), LENS, Vector3(1, 0, 0))
	L.bx(pt, T, 0.3, 0.8, -0.3, 0.3, 2.65, 2.9, L.rp(Color8(104, 112, 84)))
	var ar := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		L.bx(ar, T, -0.4, 0.3, s * 1.15 - 0.3, s * 1.15 + 0.3, 3.55, 4.2, L.rp(CGH))         # shoulder
		L.beam(ar, T, Vector3(0.0, s * 1.15, 3.6), Vector3(0.9, s * 1.2, 2.95), 0.3, 0.3, L.rp(STEEL_D))
	L.cylf(ar, T, 0.8, 1.5, 0.3, 2.9, L.rp(CGD), 8, {}, -1.0, 1.2)                          # rotary gun
	L.cylf(ar, T, 1.5, 2.9, 0.17, 2.9, L.rp(DARK), 6, {}, -1.0, 1.2)
	M.dpx(ar, T, Vector3(2.92, 1.2, 2.9), AMBER, Vector3(1, 0, 0))
	for z: float in [-0.3, 0.3]:
		L.rod(ar, T, Vector3(0.9, -1.2, 2.95), Vector3(1.7, -1.2, 2.95 + z), 0.08, L.rp(OCHRE), 4)   # claw
		L.rod(ar, T, Vector3(1.7, -1.2, 2.95 + z), Vector3(2.1, -1.2, 2.95 + z * 0.3), 0.07, L.rp(OCHRE), 4)


# ------------------------------------------------------------------ aircraft
## CAP Knife: ring-wing pad interceptor. A needle fuselage runs through one big annular wing at the tail; small
## canards at the nose, missiles on the ring's flanks. It stands on the ring to launch.
static func knife(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	var zc := 1.2
	L.cylf(pt, T, -3.6, -1.7, 1.75, zc, sk, 16)                                            # ring wing
	var hole: Array = []
	for i in 16:
		hole.append(L.ring_pt(-1.68, zc, 1.55, TAU * i / 16.0))
	M.dpoly(pt, T, hole, Color8(30, 32, 34), Vector3(1, 0, 0))
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		M.dline(pt, T, L.ring_pt(-1.66, zc, 0.5, a), L.ring_pt(-1.66, zc, 1.55, a), CGD, Vector3(1, 0, 0))   # struts
	L.band(pt, T, -3.1, -2.2, zc, 1.75, PI * 0.3, PI * 0.7, TEAMG, true)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-3.3, s * 1.95, zc), Vector3(-1.3, s * 1.95, zc), 0.1, L.rp(WHITE), 5)   # missiles
		M.dpx(pt, T, Vector3(-1.25, s * 1.95, zc), RED)
	var fu := M.part(S, 2)
	M.loft(fu, T, [[-2.2, _ell(0.5, zc, 0.5)], [0.2, _ell(0.6, zc, 0.6)], [2.8, _ell(0.42, zc - 0.05, 0.42)], [4.9, _ell(0.05, zc - 0.15, 0.05)]], sk)
	M.dpoly(fu, T, [Vector3(1.4, -0.26, zc + 0.54), Vector3(2.6, -0.2, zc + 0.36), Vector3(2.6, 0.2, zc + 0.36), Vector3(1.4, 0.26, zc + 0.54)], GLASS,
		Vector3(0.2, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.prism(fu, T, [Vector3(3.4, s * 0.3, zc), Vector3(2.6, s * 0.35, zc), Vector3(2.3, s * 1.6, zc), Vector3(2.7, s * 1.6, zc)], Vector3(0, 0, -0.1), sk)
		M.dpx(fu, T, Vector3(0.6, s * 0.62, zc - 0.1), DARK)                                 # intake
	M.dpx(fu, T, Vector3(-1.9, 0.0, zc), HOT)
	M.dpx(fu, T, Vector3(-1.9, 0.2, zc + 0.1), AMBER)


## Decoy Flare Drone: a ring-frame quadcopter with a cluster of burning flare canisters slung underneath.
static func decoy(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.5, 0.62, 0.5, L.rp(DARK), 10)
	_circle(pt, T, Vector3(0, 0, 0.63), 0.34, Color8(96, 104, 96))
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		_rotor(pt, T, Vector3(cos(a) * 0.62, sin(a) * 0.62, 0.7), 0.3, a)
	for i in 3:
		var a := TAU * i / 3.0
		L.cylz(pt, T, cos(a) * 0.14, sin(a) * 0.14, 0.12, 0.5, 0.08, L.rp(OCHRE), 5)
		M.dpx(pt, T, Vector3(cos(a) * 0.14, sin(a) * 0.14, 0.08), HOT)
		M.dpx(pt, T, Vector3(cos(a) * 0.14, sin(a) * 0.14, 0.0), Color8(255, 150, 58))


## Medevac Hook: flying crane. Two intermeshing rotors on a bare spine, a glazed nose pod, stalky gear, and a white
## casualty pod slung underneath that it sets down and picks up whole. No tail rotor; twin fins.
static func hook(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.beam(pt, T, Vector3(-4.8, 0.0, 2.6), Vector3(1.6, 0.0, 2.6), 0.7, 0.7, sk)           # spine
	L.bx(pt, T, 1.3, 3.2, -0.75, 0.75, 1.6, 3.0, sk, Vector3(0.9, 0.2, 0.25))              # nose pod
	M.dpoly(pt, T, [Vector3(3.15, -0.6, 1.9), Vector3(3.15, 0.6, 1.9), Vector3(2.4, 0.5, 2.9), Vector3(2.4, -0.5, 2.9)], GLASS, Vector3(1, 0, 0.7))
	L.glass(pt, T, Vector3(1.6, 0.77, 2.0), Vector3(3.0, 0.77, 2.0), Vector3(2.4, 0.6, 2.9), Vector3(1.6, 0.6, 2.9), Vector3(0, 1, 0.2))
	L.bx(pt, T, -1.0, 0.6, -0.8, 0.8, 2.95, 3.7, L.rp(CGD), Vector3(0.3, 0.3, 0.15))       # gearbox
	_team(pt, T, -3.6, -2.4, 0.3, 2.97)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.2, s * 0.45, 3.7), Vector3(-0.2, s * 1.0, 4.6), 0.1, L.rp(DARK), 5)   # canted masts
		L.rod(pt, T, Vector3(0.9, s * 0.35, 2.3), Vector3(1.0, s * 1.8, 0.35), 0.08, L.rp(STEEL_D), 4)   # main gear
		L.cylr(pt, T, 1.0, 0.3, s * 1.8 - 0.12, s * 1.8 + 0.12, 0.3, L.rp(DARK), 8)
		L.rod(pt, T, Vector3(-3.2, s * 0.3, 2.3), Vector3(-3.3, s * 1.2, 0.3), 0.07, L.rp(STEEL_D), 4)
		L.cylr(pt, T, -3.3, 0.25, s * 1.2 - 0.1, s * 1.2 + 0.1, 0.25, L.rp(DARK), 8)
		M.prism(pt, T, [Vector3(-4.2, s * 1.1, 2.3), Vector3(-5.1, s * 1.1, 2.3), Vector3(-5.4, s * 1.1, 4.3), Vector3(-4.8, s * 1.1, 4.3)],
			Vector3(0, 0.1, 0), sk)                                                          # fin
	M.prism(pt, T, [Vector3(-4.3, -1.1, 2.9), Vector3(-4.3, 1.1, 2.9), Vector3(-5.0, 1.1, 2.9), Vector3(-5.0, -1.1, 2.9)], Vector3(0, 0, -0.12), sk)
	var pod := M.part(S, 1)
	L.bx(pod, T, -2.6, 0.7, -0.85, 0.85, 0.35, 1.8, L.rp(WHITE), Vector3(0.35, 0.35, 0.18))   # casualty pod
	M.dpoly(pod, T, [Vector3(-1.7, 0.88, 0.95), Vector3(-0.3, 0.88, 0.95), Vector3(-0.3, 0.84, 1.25), Vector3(-1.7, 0.84, 1.25)], RED, Vector3(0, 1, 0.1))
	M.dpoly(pod, T, [Vector3(-1.15, 0.9, 0.6), Vector3(-0.85, 0.9, 0.6), Vector3(-0.85, 0.8, 1.6), Vector3(-1.15, 0.8, 1.6)], RED, Vector3(0, 1, 0.1))
	M.dpoly(pod, T, [Vector3(-1.3, -0.15, 1.82), Vector3(-0.7, -0.15, 1.82), Vector3(-0.7, 0.15, 1.82), Vector3(-1.3, 0.15, 1.82)], RED, Vector3(0, 0, 1))
	M.dpoly(pod, T, [Vector3(-1.15, -0.3, 1.82), Vector3(-0.85, -0.3, 1.82), Vector3(-0.85, 0.3, 1.82), Vector3(-1.15, 0.3, 1.82)], RED, Vector3(0, 0, 1))
	for f: float in [-2.1, 0.2]:
		for s: float in [-1.0, 1.0]:
			L.rod(pod, T, Vector3(f, s * 0.6, 1.8), Vector3(f * 0.8, s * 0.3, 2.3), 0.05, L.rp(DARK), 3)
	M.dpx(pod, T, Vector3(0.72, 0.0, 1.2), AMBER, Vector3(1, 0, 0))
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(-0.2, 1.0, 4.65), 3.3, 0.3)
	_rotor(rt, T, Vector3(-0.2, -1.0, 4.65), 3.3, 1.1)


## QRF Insert VTOL: tilt-wing. The whole wing, with four propellers along it, swings upright to hover; a stubby
## cabin with an open side door and fast-rope, an upswept tail with a T-fin.
static func vtol(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.bx(pt, T, -3.6, 3.3, -1.05, 1.05, 0.5, 2.35, sk, Vector3(1.2, 0.3, 0.25))
	M.dpoly(pt, T, [Vector3(3.2, -0.8, 1.2), Vector3(3.2, 0.8, 1.2), Vector3(2.3, 0.7, 2.25), Vector3(2.3, -0.7, 2.25)], GLASS, Vector3(1, 0, 0.7))
	M.dpoly(pt, T, [Vector3(-1.6, 1.02, 0.8), Vector3(-0.2, 1.02, 0.8), Vector3(-0.2, 0.95, 2.0), Vector3(-1.6, 0.95, 2.0)], Color8(28, 30, 30), Vector3(0, 1, 0))
	L.rod(pt, T, Vector3(-0.9, 0.95, 2.1), Vector3(-0.9, 1.9, 2.2), 0.05, L.rp(DARK), 3)    # rope boom
	M.dline(pt, T, Vector3(-0.9, 1.85, 2.15), Vector3(-0.9, 1.85, -2.4), Color8(40, 40, 36))
	_team(pt, T, -2.9, -1.9, 0.6, 2.37)
	L.beam(pt, T, Vector3(-3.4, 0.0, 1.7), Vector3(-6.0, 0.0, 2.7), 0.7, 0.6, sk)          # upswept tail
	M.prism(pt, T, [Vector3(-5.0, 0.06, 2.8), Vector3(-6.2, 0.06, 2.9), Vector3(-6.7, 0.06, 4.6), Vector3(-6.0, 0.06, 4.6)], Vector3(0, -0.12, 0), sk)
	M.prism(pt, T, [Vector3(-5.9, -1.5, 4.65), Vector3(-5.9, 1.5, 4.65), Vector3(-6.7, 1.5, 4.65), Vector3(-6.7, -1.5, 4.65)], Vector3(0, 0, -0.1), sk)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(1.5, s * 0.8, 0.6), Vector3(1.6, s * 1.0, 0.05), 0.07, L.rp(STEEL_D), 4)   # skids
		L.rod(pt, T, Vector3(-2.0, s * 0.8, 0.6), Vector3(-2.1, s * 1.0, 0.05), 0.07, L.rp(STEEL_D), 4)
		L.rod(pt, T, Vector3(-2.5, s * 1.0, 0.05), Vector3(2.0, s * 1.0, 0.05), 0.06, L.rp(STEEL_D), 4)
	var wg := M.part(S, 2)
	L.bx(wg, T, 0.3, 1.1, -0.5, 0.5, 2.35, 2.7, L.rp(CGD))                                  # wing pivot
	L.bx(wg, T, 0.45, 0.9, -5.4, 5.4, 2.6, 3.7, sk, Vector3(0.0, 0.0, 0.6))                                         # the wing, standing upright
	M.dpoly(wg, T, [Vector3(0.45, 2.6, 3.72), Vector3(0.9, 2.6, 3.72), Vector3(0.9, 3.8, 3.72), Vector3(0.45, 3.8, 3.72)], TEAMG, Vector3(0, 0, 1), true)
	for r: float in [-4.6, -2.2, 2.2, 4.6]:
		L.cylz(wg, T, 0.68, r, 3.3, 4.7, 0.34, L.rp(CGD), 8, {}, 0.18)                        # nacelles, pointing up
	var rt := M.part(S, 3)
	var ph := 0.2
	for r: float in [-4.6, -2.2, 2.2, 4.6]:
		_rotor(rt, T, Vector3(0.68, r, 4.75), 1.6, ph)
		ph += 0.5


## CG Sensor Drone: a hovering eye. Coaxial rotor over a pod, large sensor ball beneath, three splayed legs.
static func sensor_drone(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.62, 1.0, 0.3, L.rp(CGH), 8)
	L.cylz(pt, T, 0.0, 0.0, 1.0, 1.15, 0.3, L.rp(CGH), 8, {}, 0.1)
	L.cylz(pt, T, 0.0, 0.0, 0.2, 0.62, 0.4, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(0.4, 0.05, 0.42), AMBER)
	M.dpx(pt, T, Vector3(0.38, 0.2, 0.42), LENS)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		L.rod(pt, T, Vector3(cos(a) * 0.25, sin(a) * 0.25, 0.7), Vector3(cos(a) * 0.75, sin(a) * 0.75, 0.0), 0.03, L.rp(STEEL_D), 3)
	L.rod(pt, T, Vector3(0, 0, 1.15), Vector3(0, 0, 1.45), 0.04, L.rp(DARK), 3)
	L.rod(pt, T, Vector3(-0.2, 0.1, 1.0), Vector3(-0.35, 0.1, 1.9), 0.02, L.rp(DARK), 3)
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(0, 0, 1.3), 0.95, 0.2)
	_rotor(rt, T, Vector3(0, 0, 1.45), 0.95, 1.0)


## Shade Dart: twin-hull lift-fan craft. Two slim cabins joined by a deck that holds two buried fans in tandem;
## a canted fin on each hull joined by a tailplane. No rotor, no wing.
static func dart(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(78, 84, 92))
	M.prism(pt, T, [Vector3(2.2, -1.7, 1.15), Vector3(2.2, 1.7, 1.15), Vector3(-2.8, 1.7, 1.15), Vector3(-2.8, -1.7, 1.15)], Vector3(0, 0, -0.35), sk)
	for f: float in [0.95, -1.55]:
		_circle(pt, T, Vector3(f, 0.0, 1.17), 1.12, STEEL_D, 14)
		_circle(pt, T, Vector3(f, 0.0, 1.18), 0.98, Color8(24, 26, 28), 14)
		for i in 3:
			var a := PI * i / 3.0
			M.dline(pt, T, Vector3(f - cos(a) * 0.95, -sin(a) * 0.95, 1.19), Vector3(f + cos(a) * 0.95, sin(a) * 0.95, 1.19), Color8(70, 74, 78),
				Vector3(0, 0, 1))
		M.dpx(pt, T, Vector3(f, 0.0, 1.2), STEEL)
	for s: float in [-1.0, 1.0]:
		M.loft(pt, T, [[-3.8, _ello(0.2, 1.0, 0.22, s * 2.1)], [-2.2, _ello(0.6, 1.0, 0.55, s * 2.1)], [1.6, _ello(0.64, 1.0, 0.6, s * 2.1)],
			[3.3, _ello(0.4, 0.9, 0.36, s * 2.1)], [4.1, _ello(0.08, 0.82, 0.08, s * 2.1)]], sk)
		M.dpoly(pt, T, [Vector3(1.4, s * 2.1 - 0.3, 1.56), Vector3(3.0, s * 2.1 - 0.2, 1.24), Vector3(3.0, s * 2.1 + 0.2, 1.24), Vector3(1.4, s * 2.1 + 0.3, 1.56)],
			GLASS, Vector3(0.2, 0, 1))
		M.dpoly(pt, T, [Vector3(-1.4, s * 2.1 - 0.25, 1.57), Vector3(-0.4, s * 2.1 - 0.25, 1.6), Vector3(-0.4, s * 2.1 + 0.25, 1.6), Vector3(-1.4, s * 2.1 + 0.25, 1.57)],
			TEAMG, Vector3(0, 0, 1), true)
		M.prism(pt, T, [Vector3(-2.4, s * 2.1, 1.4), Vector3(-3.7, s * 2.1, 1.2), Vector3(-4.2, s * 2.7, 2.7), Vector3(-3.5, s * 2.7, 2.7)],
			Vector3(0, s * 0.12, 0), sk)                                                     # canted fin
		M.dpx(pt, T, Vector3(1.0, s * 2.76, 0.95), LENS, Vector3(0, s, 0))
	M.prism(pt, T, [Vector3(-3.5, -2.7, 2.7), Vector3(-3.5, 2.7, 2.7), Vector3(-4.2, 2.7, 2.7), Vector3(-4.2, -2.7, 2.7)], Vector3(0, 0, -0.1), sk)


## Watch Rotor: light observation helicopter. Glass bubble, skids, thin boom with a ducted tail fan, mast sight, chin spotlight.
static func watch(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-1.5, _ell(0.4, 1.5, 0.45)], [-0.4, _ell(0.9, 1.4, 0.9)], [0.9, _ell(0.88, 1.35, 0.86)]], sk)
	M.loft(pt, T, [[0.9, _ell(0.88, 1.35, 0.86)], [1.6, _ell(0.6, 1.25, 0.6)], [2.0, _ell(0.2, 1.15, 0.22)]], L.rp(GLASS), {"glass": true})
	_team(pt, T, -0.9, -0.3, 0.45, 2.28)
	L.beam(pt, T, Vector3(-1.4, 0.0, 1.7), Vector3(-5.2, 0.0, 2.05), 0.3, 0.3, sk)
	L.cylr(pt, T, -5.5, 2.15, -0.14, 0.14, 0.6, L.rp(CGD), 10)                              # ducted tail fan
	L.cylr(pt, T, -5.5, 2.15, 0.14, 0.16, 0.42, L.rp(DARK), 10)
	M.prism(pt, T, [Vector3(-5.2, 0.06, 2.6), Vector3(-5.9, 0.06, 2.6), Vector3(-6.2, 0.06, 3.5), Vector3(-5.8, 0.06, 3.5)], Vector3(0, -0.12, 0), sk)
	for s in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-1.2, s * 0.95, 0.12), Vector3(1.6, s * 0.95, 0.12), 0.06, L.rp(DARK), 4)
		L.rod(pt, T, Vector3(-0.6, s * 0.6, 0.7), Vector3(-0.6, s * 0.95, 0.12), 0.04, L.rp(DARK), 3)
		L.rod(pt, T, Vector3(0.8, s * 0.6, 0.7), Vector3(0.8, s * 0.95, 0.12), 0.04, L.rp(DARK), 3)
	L.cylz(pt, T, 1.5, 0.0, 0.35, 0.62, 0.24, L.rp(DARK), 8)                                # chin spotlight
	M.dpx(pt, T, Vector3(1.74, 0.0, 0.45), HOT)
	L.rod(pt, T, Vector3(0.2, 0.9, 1.2), Vector3(1.0, 1.5, 1.1), 0.04, L.rp(DARK), 3)       # door gun
	L.rod(pt, T, Vector3(-0.2, 0.0, 2.3), Vector3(-0.2, 0.0, 3.1), 0.07, L.rp(DARK), 4)
	L.cylz(pt, T, -0.2, 0.0, 3.1, 3.55, 0.28, L.rp(DARK), 8)                                # mast-mounted sight
	M.dpx(pt, T, Vector3(0.08, 0.0, 3.35), LENS)
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(-0.2, 0.0, 2.95), 3.6, 0.5)


## Offset ellipse section (as _ell, centred rc off the centre line).
static func _ello(rw: float, zc: float, rh: float, rc: float, n := 8) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var a := TAU * (i + 0.5) / n
		o.append(Vector2(rc + cos(a) * rw, zc + sin(a) * rh))
	return o
