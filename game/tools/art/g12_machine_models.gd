extends RefCounted
## G12 slice 5a (docs/G12_LATER_SLICES.md): design models for the 22 Machine definitions that share a picture with
## another definition (docs/g12/G12_ART_BACKLOG.md, Rank 1). One model each, built round what the unit does in the
## game, on the project kit (tools/art/g12_lib.gd): metres, +f is the nose. Design proposals for the owner's review:
## nothing here is wired into the game until the sheet is approved.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

const MH := Color8(64, 68, 80)        # Machine hull: blue-black gunmetal
const MD := Color8(38, 40, 48)
const MP := Color8(104, 108, 120)     # Machine light plate
const EYE := Color8(255, 96, 60)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const OCHRE := Color8(168, 138, 70)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const CYAN := Color8(120, 220, 255)
const ALT := 3.2

## [definition id, model, label, what it is, scale of the model to true size, enlargement on the sheet (0 = none),
##  kind for the sprite set: vehicle / walker / drone / jet / heli]
const LIST := [
	["g71_m_forge_node", "forge_node", "MOBILE FORGE NODE", "FIELD REPAIR AND REPLICATION", 1.0, 0.0, "vehicle"],
	["g71_m_gravity_mortar", "gravity_mortar", "GRAVITY MORTAR", "HEAVY INDIRECT FIRE", 1.0, 0.0, "vehicle"],
	["g71_m_nanite_ram", "nanite_ram", "NANITE RAM", "BREACHES FORTIFIED LINES", 1.0, 0.0, "vehicle"],
	["g71_m_reclaimer", "reclaimer", "RECLAIMER", "EATS WRECKS, PRINTS MACHINES", 1.0, 0.0, "vehicle"],
	["m_artillery_node", "artillery_node", "ARTILLERY NODE", "LIGHT TWIN MORTAR", 1.0, 0.0, "vehicle"],
	["m_ew_node", "ew_node", "EW NODE", "JAMMING AND SENSING MAST", 1.0, 0.0, "vehicle"],
	["m_hauler", "hauler", "CARGO HAULER", "GATHERS ORE AND SALVAGE", 1.0, 0.0, "vehicle"],
	["m_siege_crawler", "siege_crawler", "SIEGE CRAWLER", "CASEMATE SIEGE GUN", 1.0, 0.0, "vehicle"],
	["g71_m_brute", "brute", "GORILLA BRUTE", "POUNDS WALLS, HEAVY SHOTS", 1.0, 0.0, "walker"],
	["g71_m_vault_spider", "vault_spider", "VAULT SPIDER", "LINE-ASSAULT JUMPING WALKER", 1.0, 0.0, "walker"],
	["m_repair_bot", "repair_bot", "REPAIR BOT (2.5X + TRUE SIZE)", "BUILDER AND WELDER, 1.5 M", 1.0, 2.5, "walker"],
	["m_maint_swarm", "maint_swarm", "MAINTENANCE SWARM (2.5X + TRUE SIZE)", "DOCK CART AND THREE TOOL DRONES", 1.0, 2.5, "vehicle"],
	["m_munitions_drone", "munitions_drone", "MUNITIONS DRONE (2.5X + TRUE SIZE)", "CARRIES AMMUNITION, 1.8 M", 1.0, 2.5, "walker"],
	["m_breacher_crawler", "breacher_crawler", "BREACHER CRAWLER (2.5X + TRUE SIZE)", "CARRIES A SHAPED CHARGE, 2 M", 1.0, 2.5, "walker"],
	["m_captain", "captain", "CAPTAIN NODE (2.5X + TRUE SIZE)", "COMMAND UNIT, 2.3 M", 1.0, 2.5, "walker"],
	["g71_m_mega_walker", "mega_walker", "MEGA SIEGE WALKER", "FOUR-LEGGED SIEGE GUN", 1.0, 0.0, "walker"],
	["g71_m_ember_hound", "ember_hound", "EMBER HOUND (2.5X + TRUE SIZE)", "FAST PURSUIT, 2.6 M", 1.0, 2.5, "walker"],
	["g71_m_arc_skimmer", "arc_skimmer", "ARC SKIMMER", "TWIN-POD HOVER SKIRMISHER", 1.0, 0.0, "vehicle"],
	["m_interceptor_swarm", "interceptor_swarm", "INTERCEPTOR SWARM", "THREE DART INTERCEPTORS", 1.0, 0.0, "jet"],
	["m_mimic_drone", "mimic_drone", "MIMIC DRONE", "DUCTED DISC, DIVES ON ITS TARGET", 1.0, 0.0, "heli"],
	["g71_m_signal_wasp", "signal_wasp", "SIGNAL WASP (2X + TRUE SIZE)", "AIRBORNE SCOUT AND RELAY, 2.6 M", 1.0, 2.0, "drone"],
	["g71_m_reef_lurker", "reef_lurker", "REEF LURKER", "AWASH AMBUSH BOAT", 1.0, 0.0, "vehicle"]]


static func fn_of(name: String) -> Callable:
	match name:
		"forge_node": return forge_node
		"gravity_mortar": return gravity_mortar
		"nanite_ram": return nanite_ram
		"reclaimer": return reclaimer
		"artillery_node": return artillery_node
		"ew_node": return ew_node
		"hauler": return hauler
		"siege_crawler": return siege_crawler
		"brute": return brute
		"vault_spider": return vault_spider
		"repair_bot": return repair_bot
		"maint_swarm": return maint_swarm
		"munitions_drone": return munitions_drone
		"breacher_crawler": return breacher_crawler
		"captain": return captain
		"mega_walker": return mega_walker
		"ember_hound": return ember_hound
		"arc_skimmer": return arc_skimmer
		"interceptor_swarm": return interceptor_swarm
		"mimic_drone": return mimic_drone
		"signal_wasp": return signal_wasp
	return reef_lurker


## The design-sheet view of one entry: small units enlarged with a true-size copy beside them; aircraft lifted.
static func build(e: Array, S: Array, T: Dictionary) -> void:
	var fn := fn_of(String(e[1]))
	var air := String(e[6]) in ["drone", "jet", "heli"]
	if float(e[5]) > 0.0:
		CM._dual(fn, S, T, float(e[4]), float(e[5]), 6.0, 1.4 if air else 0.0, 2.6 if air else 0.0)
	else:
		CM._place(fn, S, T, float(e[4]), Vector3(0, 0, ALT if air else 0.0))


static func _eyes(pt: Dictionary, T: Dictionary, p: Vector3, n := 2, nl := Vector3(1, 0, 0)) -> void:
	for i in n:
		M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * 0.14, 0), EYE, nl)


## A jointed leg: hip to knee to foot, with a knee drum and a foot pad.
static func _leg(pt: Dictionary, T: Dictionary, hip: Vector3, knee: Vector3, foot: Vector3, w0: float, w1: float, pad := 0.0) -> void:
	L.beam(pt, T, hip, knee, w0, w0, L.rp(MH))
	L.beam(pt, T, knee, foot + Vector3(0, 0, w1 * 0.4), w1, w1, L.rp(MD))
	L.cylr(pt, T, knee.x, knee.z, knee.y - w0 * 0.45, knee.y + w0 * 0.45, w0 * 0.5, L.rp(MP), 7)
	if pad > 0.0:
		L.bx(pt, T, foot.x - pad, foot.x + pad, foot.y - pad * 0.8, foot.y + pad * 0.8, 0.0, pad * 0.45, L.rp(MD), Vector3(pad * 0.3, pad * 0.3, pad * 0.2))


# ------------------------------------------------------------------ vehicles
## Mobile Forge Node: a four-axle carrier built round an open printing bay. A gantry runs on rails over the bed and
## lays a new machine down layer by layer; feedstock drums stand at the back, a repair arm folds along one side,
## and the control block sits low at the nose so the gantry has the full length of the bed.
static func forge_node(S: Array, T: Dictionary) -> void:
	for f: float in [-3.0, -1.0, 1.0, 3.0]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 1.5, 0.62, 0.5)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.2, 4.2, -1.3, 1.3, 0.7, 1.3, L.rp(MD))
	L.bx(pt, T, 2.7, 4.3, -1.25, 1.25, 1.3, 2.1, L.rp(MP), Vector3(0.6, 0.1, 0.15))
	_eyes(pt, T, Vector3(4.05, 0.0, 1.75), 4, Vector3(1, 0, 0.5))
	for s: float in [-1.0, 1.0]:
		for f: float in [-2.7, 2.2]:
			L.rod(pt, T, Vector3(f, s * 1.2, 1.3), Vector3(f, s * 1.2, 3.5), 0.09, L.rp(STEEL_D), 5)
		L.beam(pt, T, Vector3(-2.7, s * 1.2, 3.5), Vector3(2.2, s * 1.2, 3.5), 0.16, 0.16, L.rp(STEEL))        # gantry rails
	L.beam(pt, T, Vector3(-0.5, -1.2, 3.62), Vector3(-0.5, 1.2, 3.62), 0.3, 0.26, L.rp(MP))                  # travelling beam
	L.bx(pt, T, -0.75, -0.25, -0.3, 0.3, 2.9, 3.5, L.rp(MD))                                                 # print head
	M.dpx(pt, T, Vector3(-0.5, 0.0, 2.88), HOT, Vector3(0, 0, -1))
	L.bx(pt, T, -1.7, 0.9, -0.7, 0.7, 1.3, 2.2, L.rp(STEEL), Vector3(0.5, 0.4, 0.2))                          # half-built hull on the bed
	for i in 5:
		M.dline(pt, T, Vector3(-1.5 + i * 0.5, -0.5, 2.22), Vector3(-1.5 + i * 0.5, 0.5, 2.22), AMBER, Vector3(0, 0, 1))
	for r: float in [-0.8, 0.0, 0.8]:
		L.cylz(pt, T, -3.6, r, 1.3, 2.5, 0.36, L.rp(STEEL), 8)                                                # feedstock drums
		L.ring(pt, T, -3.6, 0.0, 0.0, AMBER, 4)
	var arm := M.part(S, 2)
	L.beam(arm, T, Vector3(2.4, -1.25, 2.1), Vector3(1.2, -1.75, 3.2), 0.2, 0.2, L.rp(MH))
	L.beam(arm, T, Vector3(1.2, -1.75, 3.2), Vector3(-0.1, -1.5, 2.3), 0.16, 0.16, L.rp(MP))
	M.dpx(arm, T, Vector3(-0.15, -1.5, 2.25), HOT, Vector3(0, -1, 0))


## Gravity Mortar: tracked carrier for one very large short tube. The tube sits on a turntable at a steep angle
## with a recuperator either side; a spade drops at the back to take the recoil and a drum magazine feeds it.
static func gravity_mortar(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.0, 3.0, 1.25, 0.6, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.1, 3.2, -1.2, 1.2, 0.6, 1.5, L.rp(MH), Vector3(0.9, 0.3, 0.2))
	L.bx(pt, T, -3.9, -3.1, -1.0, 1.0, 0.15, 0.9, L.rp(MD), Vector3(0.0, 0.4, 0.0))                           # recoil spade
	L.cylz(pt, T, -2.0, 0.0, 1.5, 2.15, 0.7, L.rp(STEEL_D), 8)                                                # magazine
	_eyes(pt, T, Vector3(3.0, 0.0, 1.3), 3, Vector3(1, 0, 0.5))
	var tu := M.part(S, 2)
	L.cylz(tu, T, 0.2, 0.0, 1.5, 1.75, 1.1, L.rp(MD), 10)
	var ax := Vector3(0.5, 0.0, 0.87)
	M.cyl(tu, T, Vector3(0.2, 0.0, 1.9) + ax * 1.5, ax, 0.55, 1.5, 12, L.rp(MP), {}, PI / 12.0)
	M.cyl(tu, T, Vector3(0.2, 0.0, 1.9) + ax * 3.1, ax, 0.68, 0.16, 12, L.rp(MD), {}, PI / 12.0)             # muzzle band
	for s: float in [-1.0, 1.0]:
		M.cyl(tu, T, Vector3(0.2, s * 0.75, 1.9) + ax * 1.0, ax, 0.14, 1.0, 6, L.rp(STEEL), {}, PI / 6.0)        # recuperators
		L.bx(tu, T, -0.3, 0.7, s * 0.6, s * 0.95, 1.75, 2.5, L.rp(MH), Vector3(0.2, 0.2, 0.0))                  # trunnion cheeks
	M.dline(tu, T, Vector3(0.2, 0.0, 1.9) + ax * 2.0 + Vector3(0, 0.56, 0), Vector3(0.2, 0.0, 1.9) + ax * 2.9 + Vector3(0, 0.56, 0), CYAN, Vector3(0, 1, 0))


## Nanite Ram: a tracked wedge. The whole nose is a plough-shaped ram of thick plate that splits a wall and throws
## the rubble to either side; above it a boom carries the shaped charge that goes off against the wall first.
static func nanite_ram(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.4, 2.6, 1.4, 0.75, 0.9)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.5, 2.4, -1.35, 1.35, 0.7, 1.9, L.rp(MH), Vector3(0.3, 0.7, 0.3))
	M.prism(pt, T, [Vector3(2.0, -2.0, 2.3), Vector3(4.8, 0.0, 1.5), Vector3(2.0, 2.0, 2.3)], Vector3(0, 0, -2.0), L.rp(STEEL))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(2.1, s * 1.95, 2.32), Vector3(4.8, 0.0, 1.52), AMBER, Vector3(0.5, s, 0.6))
		L.cylz(pt, T, -2.9, s * 0.8, 1.9, 2.7, 0.2, L.rp(DARK), 6)                                              # exhaust stacks
	L.bx(pt, T, -1.6, 0.6, -0.8, 0.8, 1.9, 2.4, L.rp(MP), Vector3(0.3, 0.3, 0.2))
	_eyes(pt, T, Vector3(0.62, 0.0, 2.2), 4)
	var bm := M.part(S, 2)
	L.beam(bm, T, Vector3(0.2, 0.0, 2.4), Vector3(5.6, 0.0, 3.0), 0.22, 0.22, L.rp(MD))
	L.cylf(bm, T, 5.4, 6.1, 0.42, 3.02, L.rp(OCHRE), 10)
	L.hazard(bm, T, 5.45, 5.7, 3.02, 0.43, 10)
	CM._fdisc(bm, T, Vector3(6.11, 0.0, 3.02), 0.3, DARK, 8)


## Reclaimer: feeds on wrecks. A wide intake at the nose with two toothed rollers, a grab arm either side to drag
## scrap into it, and a tall printer stack at the back where the new machine comes out. Amber marks, as before.
static func reclaimer(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.0, 2.4, 1.3, 0.6, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.2, 2.0, -1.25, 1.25, 0.6, 1.7, L.rp(MH), Vector3(0.2, 0.4, 0.2))
	L.bx(pt, T, 2.0, 3.3, -1.55, 1.55, 1.5, 1.9, L.rp(MD), Vector3(0.3, 0.0, 0.1))                             # intake hood
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 2.0, 3.3, s * 1.4, s * 1.6, 0.25, 1.5, L.rp(MD))                                            # intake cheeks
		M.dline(pt, T, Vector3(-2.8, s * 1.27, 1.2), Vector3(1.6, s * 1.27, 1.2), AMBER, Vector3(0, s, 0))
	for z: float in [0.55, 1.15]:
		L.cylr(pt, T, 3.2, z, -1.38, 1.38, 0.3, L.rp(STEEL), 8)                                                 # shredder rollers
		for i in 7:
			M.dpx(pt, T, Vector3(3.51, -1.1 + i * 0.37, z), AMBER, Vector3(1, 0, 0))
	L.bx(pt, T, -3.0, -1.2, -0.9, 0.9, 1.7, 3.2, L.rp(MP), Vector3(0.15, 0.15, 0.15))                          # printer stack
	M.dpoly(pt, T, [Vector3(-3.01, -0.6, 2.0), Vector3(-3.01, 0.6, 2.0), Vector3(-3.01, 0.6, 2.9), Vector3(-3.01, -0.6, 2.9)], HOT, Vector3(-1, 0, 0))
	L.cylz(pt, T, -1.6, 0.6, 3.2, 3.9, 0.16, L.rp(DARK), 6)
	_eyes(pt, T, Vector3(1.9, 0.0, 1.75), 3, Vector3(0.5, 0, 1))
	for s: float in [-1.0, 1.0]:
		var arm := M.part(S, 2)
		L.beam(arm, T, Vector3(1.4, s * 1.3, 1.7), Vector3(3.0, s * 2.2, 2.4), 0.22, 0.22, L.rp(MH))
		L.beam(arm, T, Vector3(3.0, s * 2.2, 2.4), Vector3(4.3, s * 1.7, 1.2), 0.18, 0.18, L.rp(MP))
		for k: float in [-0.25, 0.25]:
			L.rod(arm, T, Vector3(4.3, s * 1.7 + k, 1.2), Vector3(4.6, s * 1.5 + k * 0.3, 0.6), 0.06, L.rp(STEEL), 4)


## Artillery Node: a light six-wheel carrier with two mortar tubes side by side on a base plate, and four outrigger
## feet that swing down before it fires.
static func artillery_node(S: Array, T: Dictionary) -> void:
	for f: float in [-1.5, 0.0, 1.5]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.95, 0.45, 0.36)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.1, 2.1, -0.75, 0.75, 0.5, 1.0, L.rp(MH), Vector3(0.4, 0.2, 0.1))
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(sf * 1.9, s * 0.7, 0.8), Vector3(sf * 2.5, s * 1.55, 0.12), 0.14, 0.14, L.rp(MD))
			L.bx(pt, T, sf * 2.5 - 0.22, sf * 2.5 + 0.22, s * 1.55 - 0.22, s * 1.55 + 0.22, 0.0, 0.1, L.rp(STEEL_D))
	_eyes(pt, T, Vector3(2.0, 0.0, 0.85), 2, Vector3(1, 0, 0.4))
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.3, 0.0, 1.0, 1.15, 0.7, L.rp(MD), 8)
	var ax := Vector3(0.45, 0.0, 0.9)
	for s: float in [-1.0, 1.0]:
		M.cyl(tu, T, Vector3(-0.3, s * 0.34, 1.2) + ax * 1.0, ax, 0.22, 1.0, 8, L.rp(MP), {}, PI / 8.0)
		M.cyl(tu, T, Vector3(-0.3, s * 0.34, 1.2) + ax * 2.05, ax, 0.27, 0.08, 8, L.rp(MD), {}, PI / 8.0)
	L.bx(tu, T, -0.7, 0.1, -0.6, 0.6, 1.15, 1.5, L.rp(MH), Vector3(0.1, 0.1, 0.0))


## EW Node: a small four-wheel carrier that is mostly mast. A telescopic mast with a flat array panel on each side,
## a dish at the top that it can point, and whip aerials off the equipment box at the back.
static func ew_node(S: Array, T: Dictionary) -> void:
	for f: float in [-1.2, 1.2]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.9, 0.5, 0.38)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.8, 1.8, -0.7, 0.7, 0.55, 1.3, L.rp(MH), Vector3(0.5, 0.2, 0.15))
	L.bx(pt, T, -1.7, -0.7, -0.6, 0.6, 1.3, 1.9, L.rp(MP), Vector3(0.05, 0.1, 0.05))
	M.dpoly(pt, T, [Vector3(-1.5, 0.61, 1.45), Vector3(-0.9, 0.61, 1.45), Vector3(-0.9, 0.61, 1.75), Vector3(-1.5, 0.61, 1.75)], CYAN, Vector3(0, 1, 0))
	for r: float in [-0.4, 0.0, 0.4]:
		L.rod(pt, T, Vector3(-1.5, r, 1.9), Vector3(-2.1, r * 1.6, 3.6), 0.02, L.rp(STEEL), 3)
	_eyes(pt, T, Vector3(1.6, 0.0, 1.1), 2, Vector3(1, 0, 0.5))
	var ms := M.part(S, 2)
	L.cylz(ms, T, 0.2, 0.0, 1.3, 3.0, 0.14, L.rp(STEEL_D), 6)
	L.cylz(ms, T, 0.2, 0.0, 3.0, 4.8, 0.08, L.rp(STEEL), 6)
	for s: float in [-1.0, 1.0]:
		L.bx(ms, T, 0.14, 0.26, s * 0.25, s * 1.15, 3.1, 4.2, L.rp(MP))                                          # array panels
		for i in 3:
			M.dline(ms, T, Vector3(0.27, s * 0.35, 3.3 + i * 0.35), Vector3(0.27, s * 1.05, 3.3 + i * 0.35), CYAN, Vector3(1, 0, 0))
	CM._fdisc(ms, T, Vector3(0.32, 0.0, 4.95), 0.5, MP, 10)
	CM._fdisc(ms, T, Vector3(0.34, 0.0, 4.95), 0.12, EYE, 6)


## Cargo Hauler: a six-wheel tipper. An open tub for ore and scrap, a loading scoop on a short arm at the nose, and
## a small sensor block ahead of the tub. No weapon.
static func hauler(S: Array, T: Dictionary) -> void:
	for f: float in [-1.3, 0.0, 1.3]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.85, 0.45, 0.36)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.9, 1.9, -0.6, 0.6, 0.5, 0.85, L.rp(MD))
	L.bx(pt, T, -1.85, 0.9, -0.82, 0.82, 0.85, 1.7, L.rp(STEEL_D), Vector3(-0.1, -0.2, -0.08))                # tub, flared
	L.bx(pt, T, -1.7, 0.75, -0.7, 0.7, 1.5, 1.74, L.rp(OCHRE), Vector3(0.3, 0.3, 0.2))                         # load of ore
	L.bx(pt, T, 1.0, 1.85, -0.55, 0.55, 0.85, 1.4, L.rp(MP), Vector3(0.3, 0.05, 0.08))
	_eyes(pt, T, Vector3(1.72, 0.0, 1.2), 2, Vector3(1, 0, 0.5))
	var arm := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		L.beam(arm, T, Vector3(1.6, s * 0.5, 1.0), Vector3(2.6, s * 0.5, 0.7), 0.1, 0.12, L.rp(MH))
	L.bx(arm, T, 2.5, 3.05, -0.65, 0.65, 0.2, 0.8, L.rp(STEEL), Vector3(0.25, 0.0, 0.0))


## Siege Crawler: an assault gun. No turret: one long heavy gun in a sloped casemate on wide tracks, with spades at
## the back that dig in when it fires and ammunition bins along both sides.
static func siege_crawler(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.6, 3.0, 1.45, 0.8, 0.95)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.7, 2.8, -1.4, 1.4, 0.7, 1.6, L.rp(MH), Vector3(0.7, 0.3, 0.2))
	L.bx(pt, T, -2.4, 1.7, -1.25, 1.25, 1.6, 2.7, L.rp(MP), Vector3(1.0, 0.3, 0.3))
	L.bx(pt, T, -4.6, -3.7, -1.2, 1.2, 0.1, 0.8, L.rp(MD), Vector3(0.0, 0.3, 0.0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -2.2, 0.4, s * 1.4, s * 1.75, 1.0, 1.55, L.rp(STEEL_D))
	L.bx(pt, T, 0.9, 1.9, -0.6, 0.6, 1.7, 2.5, L.rp(MD), Vector3(0.2, 0.0, 0.1))                               # mantlet
	L.cylf(pt, T, 1.6, 3.4, 0.34, 2.1, L.rp(MP), 10)
	L.cylf(pt, T, 3.4, 7.2, 0.2, 2.1, L.rp(DARK), 8)
	L.cylf(pt, T, 7.2, 7.9, 0.31, 2.1, L.rp(MD), 8)
	_eyes(pt, T, Vector3(0.75, 0.75, 2.5), 2, Vector3(1, 0, 0.6))
	L.rod(pt, T, Vector3(-2.0, -0.9, 2.7), Vector3(-2.0, -0.9, 3.6), 0.03, L.rp(STEEL), 3)


# ------------------------------------------------------------------ walkers
## Gorilla Brute: walks on its knuckles. Short back legs, a deep chest, and forearms as thick as its body ending in
## slab fists for pounding walls; the head is a small block sunk between the shoulders, and one cannon rides on the
## right shoulder.
static func brute(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		_leg(lg, T, Vector3(-1.1, s * 0.8, 1.7), Vector3(-0.7, s * 0.95, 0.95), Vector3(-1.1, s * 0.95, 0.0), 0.6, 0.5, 0.5)
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-1.7, V._ell(0.85, 1.8, 0.65, 6)], [-0.3, V._ell(1.25, 2.4, 0.95, 6)], [1.1, V._ell(1.5, 2.95, 1.0, 6)], [1.9, V._ell(0.9, 2.7, 0.6, 6)]], L.rp(MH))
	L.bx(pt, T, 1.7, 2.35, -0.38, 0.38, 2.55, 3.05, L.rp(MD), Vector3(0.1, 0.0, 0.08))
	_eyes(pt, T, Vector3(2.36, 0.0, 2.85), 3)
	for i in 3:
		L.bx(pt, T, -1.2 + i * 0.8, -0.7 + i * 0.8, -0.35, 0.35, 2.9 + i * 0.22, 3.15 + i * 0.22, L.rp(MP))       # back plates
	for s: float in [-1.0, 1.0]:
		var ar := M.part(S, 3)
		var sh := Vector3(1.1, s * 1.6, 3.0)
		var el := Vector3(1.7, s * 1.95, 1.7)
		var fist := Vector3(2.2, s * 1.8, 0.45)
		L.cylr(ar, T, sh.x, sh.z, sh.y - 0.45, sh.y + 0.45, 0.6, L.rp(MP), 8)
		L.beam(ar, T, sh, el, 0.7, 0.7, L.rp(MH))
		L.beam(ar, T, el, fist, 0.95, 0.95, L.rp(MP))
		L.bx(ar, T, fist.x - 0.6, fist.x + 0.6, fist.y - 0.55, fist.y + 0.55, 0.0, 0.9, L.rp(STEEL_D), Vector3(0.15, 0.15, 0.1))
	var gun := M.part(S, 4)
	L.bx(gun, T, 0.2, 1.3, 0.55, 1.25, 3.5, 4.1, L.rp(MD), Vector3(0.2, 0.1, 0.1))
	L.cylf(gun, T, 1.3, 3.4, 0.17, 3.8, L.rp(DARK), 6, {}, -1.0, 0.9)


## Vault Spider: four long spring legs that fold high above a small body, so it can crouch flat and then throw
## itself over a wall. Two guns under the chin, four eyes.
static func vault_spider(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 0.7, s * 0.6, 1.8)
			var knee := Vector3(sf * 1.6, s * 1.6, 3.1)
			var foot := Vector3(sf * 2.3, s * 2.1, 0.0)
			L.beam(lg, T, hip, knee, 0.3, 0.3, L.rp(MH))
			L.beam(lg, T, knee, foot, 0.18, 0.18, L.rp(MP))
			L.cylr(lg, T, knee.x, knee.z, knee.y - 0.18, knee.y + 0.18, 0.22, L.rp(MD), 7)
			M.dline(lg, T, knee + Vector3(0, s * 0.1, -0.3), knee.lerp(foot, 0.6) + Vector3(0, s * 0.1, 0), CYAN, Vector3(0, s, 0))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.9, 0.9, -0.6, 0.6, 1.5, 2.1, L.rp(MH), Vector3(0.4, 0.3, 0.15))
	L.bx(pt, T, 0.6, 1.2, -0.35, 0.35, 1.45, 1.9, L.rp(MP), Vector3(0.2, 0.0, 0.1))
	_eyes(pt, T, Vector3(1.21, 0.0, 1.75), 4)
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, 0.9, 2.0, 0.06, 1.5, L.rp(DARK), 5, {}, -1.0, s * 0.2)


## Repair Bot: a small four-legged tool carrier. A welding arm on top, a rack of tools on its back and a beacon so
## other machines do not drive over it.
static func repair_bot(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			L.beam(lg, T, Vector3(sf * 0.4, s * 0.3, 0.7), Vector3(sf * 0.65, s * 0.55, 0.45), 0.12, 0.12, L.rp(MH))
			L.beam(lg, T, Vector3(sf * 0.65, s * 0.55, 0.45), Vector3(sf * 0.7, s * 0.6, 0.0), 0.1, 0.1, L.rp(MD))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.55, 0.55, -0.35, 0.35, 0.55, 0.95, L.rp(MP), Vector3(0.1, 0.1, 0.05))
	L.bx(pt, T, -0.5, -0.1, -0.3, 0.3, 0.95, 1.2, L.rp(OCHRE))
	M.dpx(pt, T, Vector3(-0.3, 0.0, 1.24), AMBER, Vector3(0, 0, 1))
	_eyes(pt, T, Vector3(0.56, 0.0, 0.8), 2)
	var arm := M.part(S, 3)
	L.beam(arm, T, Vector3(0.2, 0.0, 0.95), Vector3(0.7, 0.0, 1.6), 0.1, 0.1, L.rp(MH))
	L.beam(arm, T, Vector3(0.7, 0.0, 1.6), Vector3(1.25, 0.0, 1.1), 0.08, 0.08, L.rp(STEEL))
	M.dpx(arm, T, Vector3(1.3, 0.0, 1.05), HOT, Vector3(1, 0, 0))


## One maintenance drone: a square body, four small rotors and a tool hanging under it.
static func _tool_drone(S: Array, T: Dictionary, c: Vector3) -> void:
	var pt := M.part(S, 3)
	L.bx(pt, T, c.x - 0.16, c.x + 0.16, c.y - 0.16, c.y + 0.16, c.z - 0.08, c.z + 0.08, L.rp(MP))
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			V._circle(pt, T, c + Vector3(sf * 0.26, s * 0.26, 0.09), 0.16, V.DISC, 8)
	L.rod(pt, T, c + Vector3(0, 0, -0.08), c + Vector3(0.1, 0, -0.4), 0.03, L.rp(STEEL), 3)
	M.dpx(pt, T, c + Vector3(0.12, 0, -0.42), HOT, Vector3(1, 0, 0))
	M.dpx(pt, T, c + Vector3(0.17, 0, 0.0), EYE, Vector3(1, 0, 0))


## Maintenance Swarm: a low dock cart with three tool drones working above it. The cart carries their power and
## spares; the drones do the repairs.
static func maint_swarm(S: Array, T: Dictionary) -> void:
	for f: float in [-0.6, 0.6]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.55, 0.26, 0.2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.95, 0.95, -0.5, 0.5, 0.28, 0.7, L.rp(MD), Vector3(0.2, 0.2, 0.1))
	for i in 3:
		V._circle(pt, T, Vector3(-0.55 + i * 0.55, 0.0, 0.71), 0.2, CYAN, 8)                                      # charging pads
	_tool_drone(S, T, Vector3(0.7, 0.55, 1.5))
	_tool_drone(S, T, Vector3(-0.5, -0.35, 1.85))
	_tool_drone(S, T, Vector3(0.15, -0.8, 1.25))


## Munitions Drone: a low six-legged pack carrier. Two rows of ammunition cans strapped along its back.
static func munitions_drone(S: Array, T: Dictionary) -> void:
	for f: float in [-0.6, 0.0, 0.6]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			L.beam(lg, T, Vector3(f, s * 0.4, 0.7), Vector3(f * 1.2, s * 0.95, 0.9), 0.1, 0.1, L.rp(MH))
			L.beam(lg, T, Vector3(f * 1.2, s * 0.95, 0.9), Vector3(f * 1.3, s * 1.05, 0.0), 0.08, 0.08, L.rp(MD))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.9, 0.9, -0.42, 0.42, 0.55, 0.9, L.rp(MH), Vector3(0.15, 0.15, 0.05))
	for i in 3:
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, -0.75 + i * 0.5, -0.3 + i * 0.5, s * 0.22 - 0.18, s * 0.22 + 0.18, 0.9, 1.3, L.rp(STEEL))
			M.dline(pt, T, Vector3(-0.75 + i * 0.5, s * 0.22 + s * 0.19, 1.1), Vector3(-0.3 + i * 0.5, s * 0.22 + s * 0.19, 1.1), AMBER, Vector3(0, s, 0))
	_eyes(pt, T, Vector3(0.91, 0.0, 0.75), 2)


## Breacher Crawler: a flat six-legged crawler that carries one shaped charge in two front arms, walks it up to a
## wall and sets it off.
static func breacher_crawler(S: Array, T: Dictionary) -> void:
	for f: float in [-0.7, -0.1, 0.5]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			L.beam(lg, T, Vector3(f, s * 0.45, 0.55), Vector3(f, s * 1.0, 0.75), 0.1, 0.1, L.rp(MH))
			L.beam(lg, T, Vector3(f, s * 1.0, 0.75), Vector3(f + 0.1, s * 1.15, 0.0), 0.08, 0.08, L.rp(MD))
	var pt := M.part(S, 2)
	L.bx(pt, T, -1.0, 0.8, -0.5, 0.5, 0.4, 0.75, L.rp(MH), Vector3(0.3, 0.1, 0.1))
	_eyes(pt, T, Vector3(0.6, 0.0, 0.78), 2, Vector3(0.5, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(0.6, s * 0.38, 0.65), Vector3(1.5, s * 0.5, 1.0), 0.1, 0.1, L.rp(MP))
	var ch := M.part(S, 3)
	L.cylf(ch, T, 1.4, 1.95, 0.45, 1.0, L.rp(OCHRE), 10)
	L.hazard(ch, T, 1.45, 1.65, 1.0, 0.46, 10)
	CM._fdisc(ch, T, Vector3(1.96, 0.0, 1.0), 0.34, DARK, 8)


## Captain Node: a slim two-legged command machine. A fan of aerials rises behind its head, a flat link panel covers
## its back, and it carries one light laser on the right arm.
static func captain(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		_leg(lg, T, Vector3(0.0, s * 0.3, 1.3), Vector3(0.28, s * 0.34, 0.7), Vector3(0.0, s * 0.34, 0.0), 0.2, 0.15, 0.18)
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.25, 0.25, -0.36, 0.36, 1.3, 2.0, L.rp(MP), Vector3(0.05, 0.05, 0.08))
	L.bx(pt, T, -0.45, -0.25, -0.42, 0.42, 1.2, 2.25, L.rp(MH))
	L.cylz(pt, T, 0.05, 0.0, 2.0, 2.3, 0.19, L.rp(MD), 8)
	_eyes(pt, T, Vector3(0.25, 0.0, 2.17), 3)
	for i in 5:
		var y := -0.3 + i * 0.15
		L.rod(pt, T, Vector3(-0.35, y, 2.25), Vector3(-0.6, y * 2.4, 3.2), 0.02, L.rp(STEEL), 3)
		M.dpx(pt, T, Vector3(-0.6, y * 2.4, 3.22), CYAN, Vector3(0, 0, 1))
	var arm := M.part(S, 3)
	L.beam(arm, T, Vector3(0.05, 0.45, 1.85), Vector3(0.6, 0.5, 1.5), 0.13, 0.13, L.rp(MH))
	L.cylf(arm, T, 0.5, 1.2, 0.05, 1.5, L.rp(DARK), 5, {}, -1.0, 0.5)
	L.beam(arm, T, Vector3(0.05, -0.45, 1.85), Vector3(0.15, -0.5, 1.15), 0.12, 0.12, L.rp(MH))


## Mega Siege Walker: a gun platform on four legs. The hull stands above a tank so the long siege gun clears walls
## and wreckage; each leg ends in a wide pad, and a counterweight at the back balances the barrel.
static func mega_walker(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			_leg(lg, T, Vector3(sf * 3.0, s * 2.3, 4.6), Vector3(sf * 4.6, s * 3.6, 5.7), Vector3(sf * 5.0, s * 3.9, 0.0), 1.0, 0.85, 1.1)
	var pt := M.part(S, 2)
	L.bx(pt, T, -4.0, 4.0, -2.2, 2.2, 4.2, 5.6, L.rp(MH), Vector3(1.0, 0.6, 0.4))
	L.bx(pt, T, -5.0, -3.6, -1.6, 1.6, 4.4, 5.4, L.rp(MD), Vector3(0.0, 0.4, 0.2))                             # counterweight
	_eyes(pt, T, Vector3(3.7, 0.0, 4.6), 5, Vector3(1, 0, -0.3))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-2.5, s * 2.21, 4.6), Vector3(2.0, s * 2.21, 4.6), Vector3(1.7, s * 2.1, 5.2), Vector3(-2.2, s * 2.1, 5.2)], CYAN, Vector3(0, s, 0.2))
	var tu := M.part(S, 3)
	L.cylz(tu, T, -0.3, 0.0, 5.6, 5.85, 1.7, L.rp(MD), 10)
	L.bx(tu, T, -2.0, 1.6, -1.5, 1.5, 5.85, 7.0, L.rp(MP), Vector3(0.7, 0.4, 0.3))
	L.cylf(tu, T, 1.4, 4.0, 0.5, 6.4, L.rp(MP), 10)
	L.cylf(tu, T, 4.0, 9.5, 0.32, 6.4, L.rp(DARK), 10)
	L.cylf(tu, T, 9.5, 10.4, 0.46, 6.4, L.rp(MD), 10)
	L.rod(tu, T, Vector3(-1.5, 1.0, 7.0), Vector3(-1.5, 1.0, 8.3), 0.05, L.rp(STEEL), 4)


## Ember Hound: a lean running machine, greyhound in outline. A row of glowing vents along the spine dumps the heat
## of its drive; a thin laser lies under the jaw and a whip aerial serves as a tail.
static func ember_hound(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 0.9, s * 0.35, 1.15)
			var knee := Vector3(sf * 0.9 + (0.3 if sf > 0 else -0.45), s * 0.4, 0.6)
			var foot := Vector3(sf * 1.0 + 0.15, s * 0.4, 0.0)
			L.beam(lg, T, hip, knee, 0.2, 0.2, L.rp(MH))
			L.beam(lg, T, knee, foot, 0.11, 0.11, L.rp(MD))
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-1.3, V._ell(0.2, 1.15, 0.2, 6)], [-0.6, V._ell(0.3, 1.2, 0.28, 6)], [0.6, V._ell(0.42, 1.3, 0.42, 6)], [1.2, V._ell(0.3, 1.35, 0.3, 6)]], L.rp(MH))
	M.loft(pt, T, [[1.1, V._ell(0.24, 1.4, 0.24, 6)], [1.7, V._ell(0.2, 1.62, 0.2, 6)], [2.3, V._ell(0.09, 1.52, 0.1, 6)]], L.rp(MP))
	for i in 6:
		M.dpx(pt, T, Vector3(-0.9 + i * 0.35, 0.0, 1.5 + i * 0.03), HOT, Vector3(0, 0, 1))
	_eyes(pt, T, Vector3(2.0, 0.0, 1.68), 2, Vector3(0.5, 0, 1))
	L.cylf(pt, T, 1.6, 2.6, 0.04, 1.36, L.rp(DARK), 4)
	L.rod(pt, T, Vector3(-1.3, 0.0, 1.2), Vector3(-2.3, 0.0, 1.7), 0.025, L.rp(STEEL), 3)


# ------------------------------------------------------------------ hover, air, sea
## Arc Skimmer: two narrow lift pods joined by a short bridge, so it rides like a catamaran and turns fast. One gun
## on the bridge; a pair of arc prongs at the nose of each pod.
static func arc_skimmer(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		M.loft(pt, T, [[-2.5, V._ello(0.22, 0.9, 0.22, s * 1.15, 6)], [-1.0, V._ello(0.48, 0.95, 0.4, s * 1.15, 6)], [1.2, V._ello(0.48, 0.95, 0.4, s * 1.15, 6)], [2.7, V._ello(0.14, 0.9, 0.14, s * 1.15, 6)]], L.rp(MH))
		M.dline(pt, T, Vector3(-1.6, s * 1.15, 0.5), Vector3(1.8, s * 1.15, 0.5), CYAN, Vector3(0, 0, -1))
		for k: float in [-0.12, 0.12]:
			L.rod(pt, T, Vector3(2.5, s * 1.15 + k, 0.92), Vector3(3.3, s * 1.15 + k * 2.0, 1.0), 0.025, L.rp(STEEL), 3)
			M.dpx(pt, T, Vector3(3.32, s * 1.15 + k * 2.0, 1.0), CYAN, Vector3(1, 0, 0))
	L.bx(pt, T, -0.9, 0.9, -0.9, 0.9, 0.95, 1.35, L.rp(MD), Vector3(0.3, 0.3, 0.05))
	_eyes(pt, T, Vector3(0.75, 0.0, 1.37), 3, Vector3(0.5, 0, 1))
	var tu := M.part(S, 2)
	L.cylz(tu, T, -0.1, 0.0, 1.35, 1.6, 0.42, L.rp(MP), 8)
	L.cylf(tu, T, 0.1, 2.7, 0.1, 1.62, L.rp(DARK), 6)
	L.bx(tu, T, -0.6, 0.2, -0.3, 0.3, 1.6, 1.9, L.rp(MP), Vector3(0.1, 0.1, 0.05))


## One dart interceptor: a flat delta with a spine, a fin and a single engine.
static func _dart(S: Array, T: Dictionary, at: Vector3) -> void:
	var pt := M.part(S, 2)
	var T2 := M.sub(T, at)
	M.prism(pt, T2, [Vector3(1.9, 0.0, 0.12), Vector3(-1.1, -1.05, 0.08), Vector3(-0.7, 0.0, 0.12), Vector3(-1.1, 1.05, 0.08)], Vector3(0, 0, -0.14), L.rp(MH))
	L.cylf(pt, T2, -0.9, 1.5, 0.17, 0.16, L.rp(MP), 6, {}, 0.05)
	M.prism(pt, T2, [Vector3(-0.2, 0.0, 0.7), Vector3(-1.0, 0.0, 0.7), Vector3(-1.0, 0.0, 0.2), Vector3(-0.4, 0.0, 0.2)], Vector3(0, 0.05, 0), L.rp(MD))
	M.dpx(pt, T2, Vector3(-0.95, 0.0, 0.16), HOT, Vector3(-1, 0, 0))
	M.dpx(pt, T2, Vector3(1.2, 0.0, 0.3), EYE, Vector3(0.5, 0, 1))


## Interceptor Swarm: three dart interceptors that fly and fight as one unit, the leader ahead and a wingman on
## each side.
static func interceptor_swarm(S: Array, T: Dictionary) -> void:
	_dart(S, T, Vector3(1.6, 0.0, 0.0))
	_dart(S, T, Vector3(-1.4, -2.0, 0.35))
	_dart(S, T, Vector3(-1.4, 2.0, 0.35))


## Mimic Drone: a ducted disc. One shrouded lift fan with the body in its hub; flat projector panels round the rim
## throw the false picture that makes it pass for something else, and a spike under the hub is what it dives with.
static func mimic_drone(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 2)
	L.cylz(pt, T, 0.0, 0.0, -0.25, 0.25, 1.15, L.rp(MH), 12)
	V._circle(pt, T, Vector3(0, 0, 0.26), 0.9, V.DISC, 14)
	L.cylz(pt, T, 0.0, 0.0, -0.6, 0.5, 0.34, L.rp(MP), 8)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var c := Vector3(cos(a), sin(a), 0.0) * 1.17
		var t := Vector3(-sin(a), cos(a), 0.0) * 0.3
		M.dpoly(pt, T, [c - t + Vector3(0, 0, -0.2), c + t + Vector3(0, 0, -0.2), c + t + Vector3(0, 0, 0.2), c - t + Vector3(0, 0, 0.2)], CYAN, Vector3(cos(a), sin(a), 0))
	L.rod(pt, T, Vector3(0.0, 0.0, -0.6), Vector3(0.55, 0.0, -1.35), 0.07, L.rp(STEEL), 5)
	_eyes(pt, T, Vector3(0.35, 0.0, 0.2), 2, Vector3(1, 0, 0.5))


## Signal Wasp: a thin scout built like a dragonfly. Four small rotors on two cross arms, a long tail boom with the
## relay dish at its end, and a sensor head at the nose.
static func signal_wasp(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 2)
	L.cylf(pt, T, -0.3, 0.9, 0.14, 0.0, L.rp(MP), 6)
	L.bx(pt, T, 0.9, 1.25, -0.17, 0.17, -0.15, 0.17, L.rp(MD), Vector3(0.1, 0.0, 0.05))
	_eyes(pt, T, Vector3(1.26, 0.0, 0.02), 2)
	L.rod(pt, T, Vector3(-0.3, 0.0, 0.0), Vector3(-2.4, 0.0, 0.15), 0.04, L.rp(STEEL_D), 4)
	CM._fdisc(pt, T, Vector3(-2.45, 0.0, 0.2), 0.26, MP, 8, true)
	M.dpx(pt, T, Vector3(-2.47, 0.0, 0.2), CYAN, Vector3(-1, 0, 0))
	for f: float in [0.55, -0.05]:
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f, 0.0, 0.08), Vector3(f, s * 0.75, 0.16), 0.03, L.rp(MH), 3)
			V._rotor(pt, T, Vector3(f, s * 0.75, 0.2), 0.38, 0.4 + f)


## Reef Lurker: an ambush boat that rides with its deck awash. A flat arrow hull that shows almost nothing above the
## water, a low spine, one laser mount forward and a thin mast for its sensors.
static func reef_lurker(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	M.prism(pt, T, [Vector3(3.8, 0.0, 0.3), Vector3(1.4, -1.35, 0.35), Vector3(-3.0, -1.55, 0.35), Vector3(-3.7, 0.0, 0.35), Vector3(-3.0, 1.55, 0.35), Vector3(1.4, 1.35, 0.35)],
		Vector3(0, 0, -0.5), L.rp(MH))
	L.bx(pt, T, -2.1, 1.2, -0.5, 0.5, 0.35, 0.8, L.rp(MD), Vector3(0.7, 0.5, 0.2))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-2.9, s * 1.5, 0.36), Vector3(1.4, s * 1.3, 0.36), CYAN, Vector3(0, s, 1))
		M.prism(pt, T, [Vector3(-2.6, s * 1.2, 0.9), Vector3(-3.4, s * 1.3, 0.9), Vector3(-3.4, s * 1.3, 0.35), Vector3(-2.3, s * 1.2, 0.35)], Vector3(0, s * 0.06, 0), L.rp(MP))
	var tu := M.part(S, 2)
	L.cylz(tu, T, 1.5, 0.0, 0.35, 0.72, 0.42, L.rp(MP), 8)
	L.cylf(tu, T, 1.6, 3.1, 0.07, 0.6, L.rp(DARK), 5)
	L.rod(tu, T, Vector3(-0.7, 0.0, 0.8), Vector3(-0.7, 0.0, 2.3), 0.05, L.rp(STEEL_D), 4)
	L.bx(tu, T, -0.82, -0.58, -0.12, 0.12, 2.3, 2.55, L.rp(MD))
	_eyes(tu, T, Vector3(-0.57, 0.0, 2.43), 1)
