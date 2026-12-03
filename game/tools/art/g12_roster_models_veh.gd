extends RefCounted
## G12 ART-02: design models for the 10 vehicles and 7 aircraft of assets/art/shared_roster.json that borrow another
## definition's sprite today, plus one new unit proposal (the drone bomber, two load-outs). Metre-scale models on the project kit (tools/art/g12_lib.gd); one builder per definition,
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
## New unit proposals that are not in shared_roster.json (no definition yet): [key, label, note]
const NEW_AIRCRAFT := [
	["new_drone_bomber_bombs", "DRONE BOMBER: BOMB LOAD", "NEW UNIT (PROPOSAL)"],
	["new_drone_bomber_swarm", "DRONE BOMBER: SWARM LOAD", "NEW UNIT (PROPOSAL)"]]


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
		"new_drone_bomber_bombs": bomber(S, M.sub(T, Vector3(0, 0, ALT + 1.6)), 0)
		"new_drone_bomber_swarm": bomber(S, M.sub(T, Vector3(0, 0, ALT + 1.6)), 1)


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


## QRF Ghost-Runner: light squad carrier after the GM Defense Infantry Squad Vehicle. Pickup chassis, no doors, no
## skin above the sills: an open tube roll cage with nine seats, the last two facing out over the tail, a swing-arm
## machine gun and a spare wheel on the cage. Our addition: a silent hybrid drive pack in the bed.
static func runner(S: Array, T: Dictionary) -> void:
	for f: float in [1.75, -1.6]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.0, 0.48, 0.36)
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
	L.bx(pt, T, -2.55, -1.2, -0.7, 0.7, 0.98, 1.3, L.rp(CGD))                               # drive pack in the bed
	M.dpx(pt, T, Vector3(-1.9, 0.72, 1.15), LENS, Vector3(0, 1, 0))
	var olive: Array = L.rp(Color8(104, 112, 84))
	var helm: Array = L.rp(Color8(60, 66, 60))
	for e: Array in [[0.55, -0.45], [0.55, 0.45], [-0.45, -0.5], [-0.45, 0.0], [-0.45, 0.5]]:   # seated squad
		L.bx(pt, T, e[0] - 0.18, e[0] + 0.18, e[1] - 0.2, e[1] + 0.2, 0.98, 1.62, olive)
		L.bx(pt, T, e[0] - 0.14, e[0] + 0.16, e[1] - 0.14, e[1] + 0.14, 1.62, 1.9, helm)
	for s: float in [-1.0, 1.0]:                                                            # two outward-facing tail seats
		L.bx(pt, T, -2.3, -1.9, s * 0.62 - 0.18, s * 0.62 + 0.18, 1.3, 1.92, olive)
		L.bx(pt, T, -2.24, -1.96, s * 0.66 - 0.14, s * 0.66 + 0.14, 1.92, 2.2, helm)
	var cg := M.part(S, 2)
	var tb: Array = L.rp(STEEL_D)
	for s: float in [-1.0, 1.0]:
		L.rod(cg, T, Vector3(1.15, s * 0.86, 1.3), Vector3(0.85, s * 0.84, 2.3), 0.07, tb, 4)   # A pillar
		L.rod(cg, T, Vector3(0.85, s * 0.84, 2.3), Vector3(-1.3, s * 0.84, 2.38), 0.07, tb, 4)  # roof rail
		L.rod(cg, T, Vector3(-0.1, s * 0.88, 0.98), Vector3(-0.1, s * 0.84, 2.34), 0.07, tb, 4) # B hoop
		L.rod(cg, T, Vector3(-1.3, s * 0.84, 2.38), Vector3(-1.25, s * 0.88, 0.98), 0.07, tb, 4) # C hoop
		L.rod(cg, T, Vector3(-1.3, s * 0.84, 2.38), Vector3(-2.55, s * 0.84, 1.3), 0.06, tb, 4)  # tail brace
		L.rod(cg, T, Vector3(1.15, s * 0.9, 1.05), Vector3(-1.25, s * 0.9, 1.05), 0.05, tb, 3)   # side bar instead of a door
	for f: float in [0.85, -0.1, -1.3]:
		L.rod(cg, T, Vector3(f, -0.84, 2.34), Vector3(f, 0.84, 2.34), 0.07, tb, 4)
	L.rod(cg, T, Vector3(0.85, -0.84, 2.3), Vector3(-0.1, 0.84, 2.34), 0.05, tb, 3)
	L.rod(cg, T, Vector3(0.85, 0.84, 2.3), Vector3(1.0, 1.25, 2.0), 0.05, L.rp(DARK), 3)    # swing arm
	L.rod(cg, T, Vector3(0.6, 1.25, 2.02), Vector3(1.95, 1.25, 2.02), 0.05, L.rp(DARK), 3)  # machine gun
	L.bx(cg, T, 0.7, 1.0, 1.15, 1.4, 1.85, 2.0, L.rp(OCHRE))
	L.cylz(cg, T, -0.75, 0.0, 2.4, 2.62, 0.48, L.rp(Color8(40, 40, 38)), 10)                # spare on the cage roof
	L.cylz(cg, T, -0.75, 0.0, 2.62, 2.65, 0.22, L.rp(Color8(96, 100, 92)), 8)
	L.rod(cg, T, Vector3(-1.3, -0.84, 2.38), Vector3(-1.5, -0.84, 3.7), 0.03, L.rp(DARK), 3)   # whip aerial
	M.dpx(cg, T, Vector3(-1.5, -0.84, 3.75), RED)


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


## Ward Coach: six-wheel mine-resistant personnel carrier after the M-ATV / Cougar class of MRAP. Long bonnet, tall
## V-bottomed crew capsule with small armoured windows and gun ports, side steps, a remote weapon station and two
## tall jammer aerials on the roof. Our addition: flat ward emitter panels at the four roof corners.
static func coach(S: Array, T: Dictionary) -> void:
	for f: float in [2.75, -0.95, -2.45]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.22, 0.66, 0.46)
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
	var rf := M.part(S, 2)
	L.cylz(rf, T, -0.5, 0.0, 3.2, 3.36, 0.5, L.rp(CGD), 8)                                  # remote weapon station
	L.bx(rf, T, -0.85, -0.2, -0.3, 0.3, 3.36, 3.9, L.rp(CGD), Vector3(0.08, 0.08, 0.05))
	L.rod(rf, T, Vector3(-0.2, 0.12, 3.68), Vector3(1.3, 0.12, 3.72), 0.06, L.rp(DARK), 4)
	L.bx(rf, T, -0.65, -0.35, -0.6, -0.3, 3.5, 3.85, L.rp(DARK))
	M.dpx(rf, T, Vector3(-0.33, -0.45, 3.7), LENS, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.rod(rf, T, Vector3(-3.3, s * 0.8, 3.2), Vector3(-3.3, s * 0.8, 5.3), 0.05, L.rp(DARK), 3)   # jammer aerials
		L.cylz(rf, T, -3.3, s * 0.8, 3.2, 3.6, 0.1, L.rp(STEEL_D), 5)
		for f: float in [0.75, -2.55]:                                                        # ward emitter panels
			L.bx(rf, T, f - 0.3, f + 0.3, s * 1.02 - 0.08, s * 1.02 + 0.08, 3.2, 3.62, L.rp(Color8(190, 198, 208)))
			M.dpx(rf, T, Vector3(f, s * 1.02 + s * 0.1, 3.42), LENS, Vector3(0, s, 0))
	L.bx(rf, T, -2.2, -1.5, -0.45, 0.45, 3.2, 3.3, L.rp(CGD))                               # roof escape hatch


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
## CAP Knife: twin-jet tail-sitter interceptor after the Anduril Roadrunner. A slim body with a seeker nose, two
## podded turbojets carried on short clipped wings, a cruciform tail and four landing legs folded back along the pods;
## it takes off and lands upright from its box (see CAP Strip) and flies like this.
static func knife(S: Array, T: Dictionary) -> void:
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
		for q: float in [-1.0, 1.0]:                                                          # folded landing legs
			L.rod(pt, T, Vector3(-1.2, s * 1.25 + q * 0.3, zc - 0.05 + q * 0.12), Vector3(-3.1, s * 1.25 + q * 0.42, zc - 0.05 + q * 0.18), 0.04, L.rp(STEEL_D), 3)
		M.prism(pt, T, [Vector3(-1.7, s * 0.2, zc + 0.3), Vector3(-2.6, s * 0.2, zc + 0.25), Vector3(-2.9, s * 0.85, zc + 1.15), Vector3(-2.45, s * 0.85, zc + 1.15)],
			Vector3(0, s * 0.08, 0), sk)                                                     # upper tail fins
		M.prism(pt, T, [Vector3(1.9, s * 0.28, zc), Vector3(1.4, s * 0.3, zc), Vector3(1.25, s * 0.8, zc), Vector3(1.5, s * 0.8, zc)], Vector3(0, 0, -0.06), sk)
	M.dline(pt, T, Vector3(-1.5, 0.0, zc + 0.43), Vector3(1.3, 0.0, zc + 0.43), CGD, Vector3(0, 0, 1))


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


## Medevac Hook: medium rescue helicopter after the HH-60M medevac Black Hawk. Long cabin with the sliding door open,
## twin engines in a roof doghouse, four-blade rotor, thin tail boom with a canted tail rotor and a stabilator, wheels,
## a nose sensor turret, and the rescue hoist over the door with a litter on the cable.
static func hook(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-3.4, _ell(0.42, 2.05, 0.5)], [-2.0, _ell(1.0, 1.6, 0.95)], [1.9, _ell(1.0, 1.6, 0.95)], [3.0, _ell(0.85, 1.4, 0.72)],
		[3.9, _ell(0.4, 1.15, 0.36)]], sk)
	L.beam(pt, T, Vector3(-3.3, 0.0, 2.1), Vector3(-6.9, 0.0, 2.45), 0.42, 0.5, sk)        # tail boom
	M.prism(pt, T, [Vector3(-6.3, 0.07, 2.5), Vector3(-7.2, 0.07, 2.5), Vector3(-7.9, 0.07, 4.3), Vector3(-7.3, 0.07, 4.3)], Vector3(0, -0.14, 0), sk)
	M.prism(pt, T, [Vector3(-6.6, -1.5, 2.6), Vector3(-6.6, 1.5, 2.6), Vector3(-7.3, 1.5, 2.6), Vector3(-7.3, -1.5, 2.6)], Vector3(0, 0, -0.1), sk)   # stabilator
	var tr: Array = []
	for i in 12:
		tr.append(Vector3(-7.6 + cos(TAU * i / 12.0) * 1.0, 0.2, 4.1 + sin(TAU * i / 12.0) * 1.0))
	M.dpoly(pt, T, tr, DISC, Vector3(0, 1, 0))                                               # tail rotor
	M.dline(pt, T, Vector3(-8.3, 0.2, 3.4), Vector3(-6.9, 0.2, 4.8), BLADE, Vector3(0, 1, 0))
	M.dline(pt, T, Vector3(-8.3, 0.2, 4.8), Vector3(-6.9, 0.2, 3.4), BLADE, Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(3.55, -0.45, 1.5), Vector3(3.55, 0.45, 1.5), Vector3(2.75, 0.62, 2.12), Vector3(2.75, -0.62, 2.12)], GLASS, Vector3(1, 0, 0.9))
	M.dline(pt, T, Vector3(3.15, 0.0, 1.5), Vector3(3.15, 0.0, 2.12), CGD, Vector3(1, 0, 0.9))
	M.dpoly(pt, T, [Vector3(1.9, 0.98, 1.6), Vector3(2.8, 0.86, 1.5), Vector3(2.7, 0.7, 2.15), Vector3(1.9, 0.78, 2.3)], GLASS, Vector3(0, 1, 0.4))   # cockpit door glass
	M.dpoly(pt, T, [Vector3(-0.9, 1.0, 0.95), Vector3(0.9, 1.0, 0.95), Vector3(0.9, 0.82, 2.3), Vector3(-0.9, 0.82, 2.3)], Color8(26, 28, 28), Vector3(0, 1, 0.2))   # open door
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
	L.bx(dh, T, 0.7, 1.2, 0.8, 1.55, 2.5, 2.72, L.rp(STEEL_D))                              # hoist arm over the door
	L.cylr(dh, T, 0.95, 2.48, 1.3, 1.6, 0.14, L.rp(OCHRE), 6)
	var cab := M.part(S, 2)
	M.dline(cab, T, Vector3(0.95, 1.45, 2.4), Vector3(0.95, 1.45, -0.55), Color8(34, 34, 32))
	L.bx(cab, T, 0.1, 1.9, 1.2, 1.7, -0.95, -0.6, L.rp(Color8(214, 120, 50)))               # litter basket
	L.bx(cab, T, 0.25, 1.75, 1.28, 1.62, -0.6, -0.5, L.rp(WHITE))
	M.dline(cab, T, Vector3(0.95, 1.45, -0.55), Vector3(0.2, 1.45, -0.6), Color8(34, 34, 32))
	M.dline(cab, T, Vector3(0.95, 1.45, -0.55), Vector3(1.8, 1.45, -0.6), Color8(34, 34, 32))
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(0.0, 0.0, 3.8), 4.3, 0.35)


## QRF Insert VTOL: assault tiltrotor after the Bell V-280 Valor. A high straight wing with a proprotor on each tip,
## shown tilted up for the hover; the engines themselves stay level so the big side doors are clear, a V tail, and a
## fast-rope hanging from the open door.
static func vtol(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-5.6, _ell(0.28, 2.0, 0.3)], [-2.4, _ell(1.0, 1.45, 0.95)], [2.2, _ell(1.0, 1.45, 0.95)], [3.3, _ell(0.82, 1.3, 0.7)],
		[4.2, _ell(0.3, 1.1, 0.28)]], sk)
	M.dpoly(pt, T, [Vector3(3.85, -0.4, 1.38), Vector3(3.85, 0.4, 1.38), Vector3(3.0, 0.62, 2.0), Vector3(3.0, -0.62, 2.0)], GLASS, Vector3(1, 0, 0.9))
	M.dpoly(pt, T, [Vector3(2.2, 0.98, 1.5), Vector3(3.1, 0.84, 1.4), Vector3(3.0, 0.66, 2.02), Vector3(2.2, 0.76, 2.2)], GLASS, Vector3(0, 1, 0.4))
	M.dpoly(pt, T, [Vector3(-1.5, 1.0, 0.8), Vector3(1.3, 1.0, 0.8), Vector3(1.3, 0.8, 2.2), Vector3(-1.5, 0.8, 2.2)], Color8(26, 28, 28), Vector3(0, 1, 0.2))   # 1.8 m side door
	M.dpoly(pt, T, [Vector3(-2.9, 0.86, 0.9), Vector3(-1.6, 1.0, 0.9), Vector3(-1.6, 0.82, 2.15), Vector3(-2.9, 0.7, 2.15)], CGD, Vector3(0, 1, 0.2))             # slid-back door leaf
	for i in 3:                                                                             # troops in the doorway
		L.bx(pt, T, -1.0 + i * 0.8, -0.7 + i * 0.8, 0.82, 1.08, 1.0, 1.6, L.rp(Color8(104, 112, 84)))
		L.bx(pt, T, -0.97 + i * 0.8, -0.73 + i * 0.8, 0.85, 1.07, 1.6, 1.84, L.rp(Color8(60, 66, 60)))
	L.rod(pt, T, Vector3(0.2, 0.85, 2.25), Vector3(0.2, 1.55, 2.3), 0.05, L.rp(DARK), 3)    # rope bar
	M.dline(pt, T, Vector3(0.2, 1.5, 2.28), Vector3(0.2, 1.5, -2.6), Color8(40, 40, 36))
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
		L.cylz(wg, T, 0.5, s * 5.35, 2.7, 3.85, 0.36, L.rp(CGH), 8, {}, 0.2)                  # tilted rotor pylon
	var rt := M.part(S, 3)
	_rotor3(rt, T, Vector3(0.5, 5.35, 3.9), 3.3, 0.3)
	_rotor3(rt, T, Vector3(0.5, -5.35, 3.9), 3.3, 1.2)


## CG Sensor Drone: ducted-fan tail-sitter after the Shield AI V-BAT. It hovers on its tail: a slim body standing
## upright on a fan duct, one straight wing across it, a sensor ball under the nose and four fin feet below the duct.
static func sensor_drone(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.cylz(pt, T, 0.0, 0.0, 0.1, 0.62, 0.55, L.rp(CGD), 12)                                 # fan duct
	_circle(pt, T, Vector3(0, 0, 0.64), 0.46, Color8(26, 28, 30), 12)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		M.dline(pt, T, Vector3(cos(a) * 0.14, sin(a) * 0.14, 0.65), Vector3(cos(a) * 0.46, sin(a) * 0.46, 0.65), STEEL, Vector3(0, 0, 1))
		L.rod(pt, T, Vector3(cos(a) * 0.5, sin(a) * 0.5, 0.2), Vector3(cos(a) * 0.72, sin(a) * 0.72, -0.25), 0.04, L.rp(DARK), 3)   # fin feet
	L.cylz(pt, T, 0.0, 0.0, 0.5, 2.7, 0.17, sk, 8)                                          # body, nose up
	L.cylz(pt, T, 0.0, 0.0, 2.7, 3.15, 0.17, sk, 8, {}, 0.03)
	M.prism(pt, T, [Vector3(0.0, -1.6, 1.62), Vector3(0.0, 1.6, 1.62), Vector3(0.0, 1.6, 1.95), Vector3(0.0, 0.0, 2.15), Vector3(0.0, -1.6, 1.95)],
		Vector3(0.07, 0, 0), sk)                                                             # the wing, edge-on to the ground
	M.dpoly(pt, T, [Vector3(0.08, 0.5, 1.68), Vector3(0.08, 1.3, 1.68), Vector3(0.08, 1.3, 1.9), Vector3(0.08, 0.5, 1.94)], TEAMG, Vector3(1, 0, 0), true)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 1.6, 1.55), Vector3(0.0, s * 1.6, 2.1), 0.04, L.rp(CGD), 3)   # winglets
	L.cylz(pt, T, 0.22, 0.0, 2.3, 2.6, 0.16, L.rp(DARK), 8)                                 # sensor ball
	M.dpx(pt, T, Vector3(0.4, 0.0, 2.45), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.36, 0.1, 2.38), AMBER, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(-0.15, 0.0, 2.2), Vector3(-0.5, 0.0, 2.9), 0.02, L.rp(DARK), 3)    # data-link blade


## Shade Dart: fan-in-wing jet after the Aurora SPRINT X-plane. One blended body and a broad swept wing with two
## lift fans buried in each side under split covers (drawn open, as in the hover); dorsal intake, V tail. No rotor.
static func dart(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(78, 84, 92))
	var zc := 1.05
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(2.2, s * 0.5, zc + 0.12), Vector3(-2.3, s * 0.5, zc + 0.12), Vector3(-2.7, s * 4.4, zc + 0.12), Vector3(-1.6, s * 4.4, zc + 0.12)],
			Vector3(0, 0, -0.3), sk)                                                         # wing
		for e: Array in [[-0.55, 1.75, 0.82], [-1.5, 3.2, 0.6]]:                              # two lift fans a side
			var c := Vector3(e[0], s * e[1], zc + 0.14)
			_circle(pt, T, c, e[2] + 0.1, STEEL_D, 14)
			_circle(pt, T, c + Vector3(0, 0, 0.01), e[2], Color8(22, 24, 26), 14)
			for i in 3:
				var a := PI * i / 3.0 + 0.3
				M.dline(pt, T, c + Vector3(-cos(a) * e[2], -sin(a) * e[2], 0.02), c + Vector3(cos(a) * e[2], sin(a) * e[2], 0.02), Color8(72, 76, 82), Vector3(0, 0, 1))
			M.dpx(pt, T, c + Vector3(0, 0, 0.03), STEEL)
			for q: float in [-1.0, 1.0]:                                                       # split covers standing open
				M.prism(pt, T, [c + Vector3(q * (e[2] + 0.1), -e[2] * 0.8, 0.0), c + Vector3(q * (e[2] + 0.1), e[2] * 0.8, 0.0),
					c + Vector3(q * (e[2] + 0.25), e[2] * 0.8, 0.55), c + Vector3(q * (e[2] + 0.25), -e[2] * 0.8, 0.55)], Vector3(q * 0.05, 0, 0), sk)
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


## Drone Bomber (new unit, proposal): long-endurance flying-wing bomber drone after the B-21 Raider and the GJ-11 /
## S-70 class of flying-wing combat drones. No tail, no cockpit: a cranked-kite wing with a blended centre body,
## intakes and slit exhausts on top, two internal bays. load 0 = a stick of bombs falling from the bays (carpet
## bombing); load 1 = a dispenser spilling small swarm drones (after the DARPA Gremlins air-launch idea).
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
	for s: float in [-1.0, 1.0]:                                                            # open bay doors under the body
		L.bx(ld, T, -1.6, 1.2, s * 1.3 - 0.04, s * 1.3 + 0.04, zc - 0.95, zc - 0.2, L.rp(Color8(60, 64, 68)))
	if load == 0:
		for i in 9:
			var c := Vector3(-1.2 - i * 0.85, (0.55 if i % 2 == 0 else -0.55), zc - 0.7 - i * 0.42)
			L.cylf(ld, T, c.x - 0.5, c.x + 0.25, 0.16, c.z, L.rp(Color8(74, 82, 62)), 6, {}, -1.0, c.y)
			L.cylf(ld, T, c.x + 0.25, c.x + 0.55, 0.16, c.z, L.rp(Color8(74, 82, 62)), 6, {}, 0.03, c.y)
			M.dline(ld, T, Vector3(c.x - 0.5, c.y - 0.22, c.z), Vector3(c.x - 0.5, c.y + 0.22, c.z), DARK)
			M.dline(ld, T, Vector3(c.x - 0.5, c.y, c.z - 0.22), Vector3(c.x - 0.5, c.y, c.z + 0.22), DARK)
			M.dpx(ld, T, Vector3(c.x + 0.1, c.y, c.z + 0.17), OCHRE, Vector3(0, 0, 1))
	else:
		for e: Array in [[-2.0, 0.5, -0.9], [-3.0, -0.9, -1.3], [-3.6, 1.6, -1.6], [-4.6, -0.2, -2.0], [-4.9, 2.9, -2.2], [-5.6, -2.2, -2.4],
				[-6.2, 1.0, -2.9], [-6.9, -1.0, -3.2], [-7.2, 3.4, -3.3], [-7.9, 0.2, -3.7], [-5.2, -3.9, -2.8], [-8.4, 2.0, -4.0]]:
			var c := Vector3(e[0], e[1], zc + e[2])
			L.bx(ld, T, c.x - 0.28, c.x + 0.34, c.y - 0.09, c.y + 0.09, c.z - 0.08, c.z + 0.08, L.rp(Color8(50, 54, 58)))
			M.prism(ld, T, [c + Vector3(0.12, -0.55, 0.09), c + Vector3(0.12, 0.55, 0.09), c + Vector3(-0.12, 0.55, 0.09), c + Vector3(-0.12, -0.55, 0.09)],
				Vector3(0, 0, -0.04), L.rp(Color8(96, 102, 108)))                              # pop-out wing
			M.dpx(ld, T, c + Vector3(0.36, 0.0, 0.0), LENS, Vector3(1, 0, 0))
			M.dpx(ld, T, c + Vector3(-0.3, 0.0, 0.0), AMBER)


## Three-blade proprotor disc.
static func _rotor3(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph := 0.4) -> void:
	var pts: Array = []
	for i in 16:
		pts.append(c + Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * r)
	M.dpoly(pt, T, pts, DISC)
	for i in 3:
		var a := ph + TAU * i / 3.0
		M.dline(pt, T, c, c + Vector3(cos(a), sin(a), 0) * r, BLADE)
