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


## QRF Ghost-Runner: open six-wheel fast attack car. Roll cage, exposed wheels, pedestal machine gun over the cage.
static func runner(S: Array, T: Dictionary) -> void:
	for f in [1.75, 0.0, -1.5]:
		for s in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.98, 0.5, 0.36)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.3, 2.4, -0.8, 0.8, 0.45, 0.95, L.rp(CGD))
	L.bx(pt, T, 1.3, 2.55, -0.72, 0.72, 0.95, 1.3, L.rp(CGH), Vector3(0.8, 0.0, 0.1))
	L.bx(pt, T, -2.3, -1.0, -0.78, 0.78, 0.95, 1.25, L.rp(CGH))
	_team(pt, T, 1.5, 2.0, 0.4, 1.31)
	var cg := M.part(S, 2)
	var tb: Array = L.rp(STEEL_D)
	for s in [-1.0, 1.0]:
		L.rod(cg, T, Vector3(1.25, s * 0.72, 1.3), Vector3(0.6, s * 0.72, 2.2), 0.05, tb, 4)
		L.rod(cg, T, Vector3(0.6, s * 0.72, 2.2), Vector3(-1.0, s * 0.72, 2.2), 0.05, tb, 4)
		L.rod(cg, T, Vector3(-1.0, s * 0.72, 2.2), Vector3(-1.5, s * 0.72, 1.25), 0.05, tb, 4)
		L.rod(cg, T, Vector3(-0.2, s * 0.72, 2.2), Vector3(-0.2, s * 0.72, 0.95), 0.05, tb, 4)
	L.rod(cg, T, Vector3(0.6, -0.72, 2.2), Vector3(0.6, 0.72, 2.2), 0.05, tb, 4)
	L.rod(cg, T, Vector3(-1.0, -0.72, 2.2), Vector3(-1.0, 0.72, 2.2), 0.05, tb, 4)
	L.rod(cg, T, Vector3(-1.6, 0.0, 1.25), Vector3(-1.6, 0.0, 2.55), 0.07, tb, 4)           # gun pedestal
	L.bx(cg, T, -1.85, -1.25, -0.12, 0.12, 2.5, 2.75, L.rp(DARK))
	L.rod(cg, T, Vector3(-1.25, 0.0, 2.64), Vector3(-0.05, 0.0, 2.68), 0.04, L.rp(DARK), 3)
	L.cylr(cg, T, -2.45, 1.1, -0.2, 0.2, 0.45, L.rp(DARK), 10)                              # spare wheel
	L.rod(cg, T, Vector3(-2.2, 0.7, 1.25), Vector3(-2.35, 0.7, 3.0), 0.025, L.rp(DARK), 3)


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


## Suit Cage Truck: six-wheel flatbed with a barred lock-up cage; one captured suit stands inside.
static func cage_truck(S: Array, T: Dictionary) -> void:
	for f in [2.4, -0.9, -2.2]:
		for s in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.05, 0.55, 0.4)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.3, 3.2, -0.9, 0.9, 0.6, 0.98, L.rp(CGD))
	L.bx(pt, T, 1.6, 3.3, -1.2, 1.2, 0.98, 2.5, L.rp(CGH), Vector3(0.4, 0.05, 0.1))
	L.glass(pt, T, Vector3(1.9, 1.16, 1.75), Vector3(2.8, 1.16, 1.75), Vector3(2.7, 1.12, 2.2), Vector3(1.9, 1.12, 2.2), Vector3(0, 1, 0))
	M.dpx(pt, T, Vector3(2.4, 0.0, 2.56), AMBER)
	_team(pt, T, 1.9, 2.6, 0.7, 2.52)
	L.bx(pt, T, -3.35, 1.45, -1.25, 1.25, 0.98, 1.16, L.rp(CGD))
	var st := M.part(S, 2)
	L.bx(st, T, -1.35, -0.75, -0.45, 0.45, 2.05, 2.95, L.rp(PALE))                          # the suit inside
	L.bx(st, T, -1.2, -0.9, -0.2, 0.2, 2.95, 3.25, L.rp(PALE))
	for s in [-1.0, 1.0]:
		L.bx(st, T, -1.25, -0.85, s * 0.28 - 0.14, s * 0.28 + 0.14, 1.16, 2.05, L.rp(PALE))
	M.dpx(st, T, Vector3(-0.88, 0.0, 3.1), AMBER)
	var cg := M.part(S, 3)
	var br: Array = L.rp(STEEL_D)
	for f in [-3.25, -2.1, -0.95, 0.2, 1.35]:
		for s in [-1.0, 1.0]:
			L.rod(cg, T, Vector3(f, s * 1.2, 1.16), Vector3(f, s * 1.2, 3.5), 0.05, br, 4)
	for z in [2.3, 3.5]:
		for s in [-1.0, 1.0]:
			L.rod(cg, T, Vector3(-3.25, s * 1.2, z), Vector3(1.35, s * 1.2, z), 0.05, br, 4)
		for f in [-3.25, 1.35]:
			L.rod(cg, T, Vector3(f, -1.2, z), Vector3(f, 1.2, z), 0.05, br, 4)
	L.bx(cg, T, -3.3, 1.4, -1.25, 1.25, 3.5, 3.6, L.rp(CGD))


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


## Ward Coach: armoured VIP car. Long bonnet, slab-sided cabin with small ports, roof cupola, light bar, pennant.
static func coach(S: Array, T: Dictionary) -> void:
	for f in [2.3, -2.0]:
		for s in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.1, 0.6, 0.42)
	var pt := M.part(S, 1)
	var sl: Array = L.rp(SLATE)
	L.bx(pt, T, -3.4, 3.5, -1.25, 1.25, 0.5, 1.45, sl, Vector3(0.25, 0.1, 0.08))
	L.bx(pt, T, -3.3, 1.5, -1.2, 1.2, 1.45, 2.3, sl, Vector3(0.95, 0.35, 0.16))
	for i in 4:
		L.glass(pt, T, Vector3(-2.7 + i * 0.85, 1.1, 1.7), Vector3(-2.25 + i * 0.85, 1.1, 1.7), Vector3(-2.25 + i * 0.85, 1.07, 2.0),
			Vector3(-2.7 + i * 0.85, 1.07, 2.0), Vector3(0, 1, 0))
	for i in 5:
		M.dline(pt, T, Vector3(3.52, -0.6 + i * 0.3, 0.8), Vector3(3.52, -0.6 + i * 0.3, 1.25), Color8(40, 44, 52), Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(-3.3, 1.27, 0.75), Vector3(3.4, 1.27, 0.75), WHITE, Vector3(0, 1, 0))
	_team(pt, T, 2.0, 3.0, 0.7, 1.47)
	var rf := M.part(S, 2)
	L.bx(rf, T, 0.35, 0.55, -0.8, 0.8, 2.3, 2.44, L.rp(DARK))
	M.dpx(rf, T, Vector3(0.57, -0.5, 2.38), AMBER)
	M.dpx(rf, T, Vector3(0.57, 0.5, 2.38), Color8(110, 180, 255))
	L.cylz(rf, T, -1.4, 0.0, 2.3, 2.5, 0.52, L.rp(DARK), 8)
	L.bx(rf, T, -1.2, -1.1, -0.5, 0.5, 2.5, 2.95, L.rp(SLATE))                              # gun shield
	L.rod(rf, T, Vector3(-1.1, 0.0, 2.72), Vector3(0.0, 0.0, 2.76), 0.04, L.rp(DARK), 3)
	L.rod(rf, T, Vector3(3.2, 1.1, 1.4), Vector3(3.2, 1.1, 2.5), 0.025, L.rp(STEEL), 3)     # pennant staff
	M.dpoly(rf, T, [Vector3(3.2, 1.1, 2.5), Vector3(2.6, 1.1, 2.38), Vector3(3.2, 1.1, 2.2)], TEAMG, Vector3.ZERO, true)


## Heavy Battle Mech: two-crew, three storeys. Humanoid: arm cannons, shoulder missile boxes, point-defence dome on top.
static func heavy_mech(S: Array, T: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		L.bx(lg, T, -0.9, 1.4, s * 1.3 - 0.6, s * 1.3 + 0.6, 0.0, 0.5, L.rp(CGD), Vector3(0.4, 0.2, 0.1))
		L.beam(lg, T, Vector3(0.1, s * 1.3, 0.5), Vector3(0.55, s * 1.3, 2.7), 0.75, 0.75, L.rp(CGH))
		L.cylr(lg, T, 0.55, 2.7, s * 1.3 - 0.5, s * 1.3 + 0.5, 0.5, L.rp(STEEL_D), 8)
		L.beam(lg, T, Vector3(0.55, s * 1.3, 2.7), Vector3(-0.1, s * 1.05, 4.5), 0.9, 0.85, L.rp(CGH))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.9, 0.9, -1.4, 1.4, 4.2, 5.0, L.rp(CGD))
	L.bx(pt, T, -1.4, 1.6, -1.9, 1.9, 5.0, 7.4, L.rp(CGH), Vector3(0.7, 0.3, 0.3))
	M.dpoly(pt, T, [Vector3(1.4, -0.7, 6.3), Vector3(1.4, 0.7, 6.3), Vector3(1.15, 0.6, 6.9), Vector3(1.15, -0.6, 6.9)], GLASS, Vector3(1, 0, 0.3))
	_team(pt, T, -1.0, -0.2, 0.7, 7.42)
	M.dline(pt, T, Vector3(-1.2, 1.78, 5.6), Vector3(1.1, 1.78, 5.6), CGD, Vector3(0, 1, 0))
	for s in [-1.0, 1.0]:
		var ar := M.part(S, 2)
		L.bx(ar, T, -0.7, 0.7, s * 2.35 - 0.45, s * 2.35 + 0.45, 6.0, 7.2, L.rp(CGD))        # shoulder
		L.bx(ar, T, -0.6, 0.4, s * 2.35 - 0.38, s * 2.35 + 0.38, 4.9, 6.0, L.rp(CGH))        # upper arm
		L.cylf(ar, T, -0.6, 3.1, 0.36, 4.75, L.rp(DARK), 8, {}, -1.0, s * 2.35)              # arm cannon
		L.cylf(ar, T, 3.1, 3.4, 0.44, 4.75, L.rp(STEEL_D), 8, {}, -1.0, s * 2.35)
		L.bx(ar, T, -1.0, 0.6, s * 1.9 - 0.75, s * 1.9 + 0.75, 7.4, 8.3, L.rp(CGH), Vector3(0.0, 0.3, 0.05))   # missile box
		for i in 3:
			for j in 2:
				M.dpx(ar, T, Vector3(0.62, s * 1.9 - 0.45 + i * 0.45, 7.65 + j * 0.4), Color8(24, 24, 24), Vector3(1, 0, 0))
	var cw := M.part(S, 3)
	L.cylz(cw, T, 0.1, 0.0, 7.4, 7.9, 0.55, L.rp(WHITE), 8)
	L.cylz(cw, T, 0.1, 0.0, 7.9, 8.5, 0.55, L.rp(WHITE), 8, {}, 0.2)
	L.rod(cw, T, Vector3(0.5, 0.0, 7.7), Vector3(1.5, 0.0, 7.75), 0.06, L.rp(DARK), 4)


## Light Mech: one pilot. Reverse-knee walker: a cockpit pod on two bird legs with a chin cannon, no arms.
static func light_mech(S: Array, T: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		L.bx(lg, T, -0.25, 0.95, s * 0.75 - 0.25, s * 0.75 + 0.25, 0.0, 0.2, L.rp(CGD), Vector3(0.3, 0.0, 0.05))
		L.beam(lg, T, Vector3(0.3, s * 0.75, 0.2), Vector3(-0.6, s * 0.75, 1.3), 0.24, 0.24, L.rp(STEEL_D))
		L.beam(lg, T, Vector3(-0.6, s * 0.75, 1.3), Vector3(0.3, s * 0.72, 2.25), 0.38, 0.38, L.rp(CGH))
		L.cylr(lg, T, -0.6, 1.3, s * 0.75 - 0.2, s * 0.75 + 0.2, 0.22, L.rp(DARK), 6)
	var pt := M.part(S, 2)
	L.bx(pt, T, -1.0, 1.25, -0.72, 0.72, 2.05, 3.3, L.rp(CGH), Vector3(0.6, 0.3, 0.15))
	M.dpoly(pt, T, [Vector3(1.12, -0.5, 2.5), Vector3(1.12, 0.5, 2.5), Vector3(0.8, 0.45, 3.15), Vector3(0.8, -0.45, 3.15)], GLASS, Vector3(1, 0, 0.4))
	L.glass(pt, T, Vector3(0.0, 0.66, 2.75), Vector3(0.7, 0.68, 2.75), Vector3(0.55, 0.6, 3.1), Vector3(0.0, 0.6, 3.1), Vector3(0, 1, 0))
	_team(pt, T, -0.6, 0.0, 0.4, 3.32)
	L.bx(pt, T, -1.5, -1.0, -0.55, 0.55, 2.2, 3.0, L.rp(CGD))                               # power pack
	L.rod(pt, T, Vector3(-1.35, 0.4, 3.0), Vector3(-1.35, 0.4, 3.6), 0.07, L.rp(DARK), 4)
	L.bx(pt, T, 0.3, 1.0, -0.2, 0.2, 1.8, 2.05, L.rp(CGD))                                  # chin mount
	L.cylf(pt, T, 0.9, 2.7, 0.11, 1.92, L.rp(DARK), 6)
	L.bx(pt, T, -0.2, 0.3, -1.0, -0.72, 2.9, 3.5, L.rp(DARK))                               # sensor ear
	M.dpx(pt, T, Vector3(0.32, -0.86, 3.3), LENS)


# ------------------------------------------------------------------ aircraft
## CAP Knife: single-seat pad interceptor. Slim blade fuselage, forward-swept wing, one tall fin, dorsal lift fan.
static func knife(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	M.loft(pt, T, [[-4.3, _ell(0.14, 0.95, 0.16)], [-2.5, _ell(0.48, 0.9, 0.52)], [0.0, _ell(0.62, 0.9, 0.66)], [2.4, _ell(0.48, 0.85, 0.48)],
		[4.4, _ell(0.07, 0.75, 0.07)]], sk)
	M.dpoly(pt, T, [Vector3(1.2, -0.25, 1.45), Vector3(2.3, -0.2, 1.28), Vector3(2.3, 0.2, 1.28), Vector3(1.2, 0.25, 1.45)], GLASS, Vector3(0.2, 0, 1))
	_circle(pt, T, Vector3(-0.5, 0.0, 1.57), 0.42, Color8(26, 28, 28))                      # lift fan
	for s in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(0.3, s * 0.5, 0.95), Vector3(-1.7, s * 0.5, 0.95), Vector3(0.3, s * 3.5, 1.05), Vector3(1.5, s * 3.5, 1.05)],
			Vector3(0, 0, -0.14), sk)
		M.prism(pt, T, [Vector3(3.0, s * 0.3, 0.85), Vector3(2.4, s * 0.3, 0.85), Vector3(2.5, s * 1.2, 0.85), Vector3(2.9, s * 1.2, 0.85)],
			Vector3(0, 0, -0.08), sk)
		M.dpoly(pt, T, [Vector3(0.5, s * 2.6, 1.07), Vector3(1.1, s * 2.6, 1.07), Vector3(1.2, s * 3.2, 1.07), Vector3(0.6, s * 3.2, 1.07)], TEAMG,
			Vector3(0, 0, 1), true)
	M.prism(pt, T, [Vector3(-2.2, 0.06, 1.35), Vector3(-4.0, 0.06, 1.1), Vector3(-4.5, 0.06, 3.1), Vector3(-3.8, 0.06, 3.1)], Vector3(0, -0.12, 0), sk)
	L.rod(pt, T, Vector3(2.4, 0.3, 0.5), Vector3(3.9, 0.3, 0.55), 0.06, L.rp(DARK), 4)
	M.dpx(pt, T, Vector3(-4.32, 0.0, 0.95), HOT)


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


## Medevac Hook: small tandem-rotor casualty lifter. Two rotors, tall aft pylon, red cross panel, rescue hoist.
static func hook(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.5, 3.9, -1.1, 1.1, 0.6, 2.5, L.rp(CGH), Vector3(1.0, 0.7, 0.28))
	L.bx(pt, T, 2.3, 3.5, -0.5, 0.5, 2.5, 3.25, L.rp(CGH), Vector3(0.3, 0.2, 0.1))
	L.bx(pt, T, -4.7, -3.2, -0.5, 0.5, 2.5, 4.0, L.rp(CGH), Vector3(0.3, 0.6, 0.12))
	M.dpoly(pt, T, [Vector3(3.3, -0.8, 1.6), Vector3(3.3, 0.8, 1.6), Vector3(2.95, 0.7, 2.3), Vector3(2.95, -0.7, 2.3)], GLASS, Vector3(1, 0, 0.5))
	M.dpoly(pt, T, [Vector3(-0.9, 1.04, 1.1), Vector3(0.5, 1.04, 1.1), Vector3(0.5, 0.92, 2.2), Vector3(-0.9, 0.92, 2.2)], WHITE, Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(-0.35, 1.05, 1.25), Vector3(-0.05, 1.05, 1.25), Vector3(-0.05, 0.94, 2.05), Vector3(-0.35, 0.94, 2.05)], RED, Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(-0.7, 1.04, 1.5), Vector3(0.3, 1.04, 1.5), Vector3(0.3, 1.0, 1.8), Vector3(-0.7, 1.0, 1.8)], RED, Vector3(0, 1, 0))
	_team(pt, T, -2.8, -1.8, 0.6, 2.52)
	for f in [2.2, -2.6]:
		for s in [-1.0, 1.0]:
			L.cylr(pt, T, f, 0.35, s * 1.15 - 0.12, s * 1.15 + 0.12, 0.32, L.rp(DARK), 8)
	L.rod(pt, T, Vector3(1.6, 0.9, 2.3), Vector3(1.6, 1.9, 2.5), 0.05, L.rp(STEEL), 3)      # hoist arm
	M.dline(pt, T, Vector3(1.6, 1.9, 2.5), Vector3(1.6, 1.9, 0.9), Color8(30, 30, 30))
	M.dpx(pt, T, Vector3(1.6, 1.9, 0.85), AMBER)
	L.rod(pt, T, Vector3(2.9, 0.0, 3.25), Vector3(2.9, 0.0, 3.6), 0.08, L.rp(DARK), 4)
	L.rod(pt, T, Vector3(-3.9, 0.0, 4.0), Vector3(-3.9, 0.0, 4.35), 0.08, L.rp(DARK), 4)
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(2.9, 0.0, 3.62), 3.3, 0.3)
	_rotor(rt, T, Vector3(-3.9, 0.0, 4.37), 3.3, 1.1)


## QRF Insert VTOL: six-seat tilt-rotor. High wing with a proprotor on each tip, boxy cabin, tail boom with twin fins.
static func vtol(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CGH)
	L.bx(pt, T, -3.6, 3.6, -1.15, 1.15, 0.5, 2.4, sk, Vector3(1.3, 0.5, 0.3))
	M.dpoly(pt, T, [Vector3(3.1, -0.8, 1.5), Vector3(3.1, 0.8, 1.5), Vector3(2.5, 0.7, 2.25), Vector3(2.5, -0.7, 2.25)], GLASS, Vector3(1, 0, 0.6))
	M.dpoly(pt, T, [Vector3(-0.6, 1.1, 0.9), Vector3(0.6, 1.1, 0.9), Vector3(0.6, 1.0, 2.0), Vector3(-0.6, 1.0, 2.0)], Color8(28, 30, 30), Vector3(0, 1, 0))
	L.rod(pt, T, Vector3(0.0, 1.0, 1.4), Vector3(0.5, 1.9, 1.3), 0.04, L.rp(DARK), 3)       # door gun
	M.prism(pt, T, [Vector3(1.8, -5.0, 2.65), Vector3(1.8, 5.0, 2.65), Vector3(0.3, 5.0, 2.65), Vector3(0.3, -5.0, 2.65)], Vector3(0, 0, -0.22), sk)
	for s in [-1.0, 1.0]:
		L.cylz(pt, T, 1.05, s * 5.0, 2.0, 3.7, 0.46, L.rp(CGD), 8)
		M.dpoly(pt, T, [Vector3(0.5, s * 3.0, 2.66), Vector3(1.6, s * 3.0, 2.66), Vector3(1.6, s * 4.2, 2.66), Vector3(0.5, s * 4.2, 2.66)], TEAMG,
			Vector3(0, 0, 1), true)
	L.beam(pt, T, Vector3(-3.4, 0.0, 2.0), Vector3(-6.2, 0.0, 2.7), 0.5, 0.5, sk)
	M.prism(pt, T, [Vector3(-5.5, -1.7, 2.95), Vector3(-5.5, 1.7, 2.95), Vector3(-6.4, 1.7, 2.95), Vector3(-6.4, -1.7, 2.95)], Vector3(0, 0, -0.12), sk)
	for s in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-5.5, s * 1.7, 2.6), Vector3(-6.5, s * 1.7, 2.6), Vector3(-6.7, s * 1.7, 3.9), Vector3(-6.0, s * 1.7, 3.9)],
			Vector3(0, 0.1, 0), sk)
	var rt := M.part(S, 3)
	_rotor(rt, T, Vector3(1.05, 5.0, 3.75), 2.5, 0.2)
	_rotor(rt, T, Vector3(1.05, -5.0, 3.75), 2.5, 1.0)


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


## Shade Dart: four-seat lift-fan insertion craft. Arrowhead lifting body, a fan buried in each wing, V-tail, no rotor.
static func dart(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(Color8(78, 86, 92))
	M.prism(pt, T, [Vector3(4.3, -0.15, 1.3), Vector3(4.3, 0.15, 1.3), Vector3(0.8, 1.3, 1.5), Vector3(-3.4, 1.0, 1.5), Vector3(-3.4, -1.0, 1.5),
		Vector3(0.8, -1.3, 1.5)], Vector3(0, 0, -0.85), sk)
	M.dpoly(pt, T, [Vector3(1.6, -0.5, 1.52), Vector3(3.2, -0.2, 1.42), Vector3(3.2, 0.2, 1.42), Vector3(1.6, 0.5, 1.52)], GLASS, Vector3(0.1, 0, 1))
	for s in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(0.7, s * 1.2, 1.25), Vector3(-2.3, s * 3.7, 1.25), Vector3(-3.3, s * 3.7, 1.25), Vector3(-3.1, s * 1.0, 1.25)],
			Vector3(0, 0, -0.26), sk)
		_circle(pt, T, Vector3(-1.75, s * 2.15, 1.27), 0.72, Color8(24, 26, 28))
		M.dline(pt, T, Vector3(-2.4, s * 2.15, 1.28), Vector3(-1.1, s * 2.15, 1.28), Color8(110, 116, 120), Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(-1.75, s * 1.5, 1.28), Vector3(-1.75, s * 2.8, 1.28), Color8(110, 116, 120), Vector3(0, 0, 1))
		var Tf := M.sub(T, Vector3(-3.0, s * 0.75, 1.5), 0.0, 0.0, s * 0.6)
		M.prism(pt, Tf, [Vector3(0.6, 0.05, 0.0), Vector3(-0.7, 0.05, 0.0), Vector3(-1.0, 0.05, 1.5), Vector3(-0.4, 0.05, 1.5)], Vector3(0, -0.1, 0), sk)
		M.dpoly(pt, T, [Vector3(-0.2, s * 1.4, 1.27), Vector3(0.3, s * 1.4, 1.27), Vector3(-0.1, s * 1.75, 1.27), Vector3(-0.5, s * 1.75, 1.27)], TEAMG,
			Vector3(0, 0, 1), true)
	M.dpx(pt, T, Vector3(-3.42, 0.5, 1.1), HOT)
	M.dpx(pt, T, Vector3(-3.42, -0.5, 1.1), HOT)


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
