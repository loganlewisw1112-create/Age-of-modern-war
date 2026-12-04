extends RefCounted
## G12 slice 5a (docs/G12_LATER_SLICES.md): design models for the Machine definitions that shared a picture with
## another definition (docs/g12/G12_ART_BACKLOG.md, Rank 1). Second pass, 2026-12-03: the owner kept the Gorilla
## Brute (asked for more detail and working features), struck the Ember Hound and Reef Lurker from the roster, and
## rejected the rest. Every other design here was started again from real machines and reference pictures
## (docs/g12/MACHINE_REDRAW_DESIGNS.md lists what each one draws on). Built on the project kit
## (tools/art/g12_lib.gd): metres, +f is the nose. Proposals only: nothing is wired into the game until approved.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

const MH := Color8(64, 68, 80)        # Machine hull: blue-black gunmetal
const MD := Color8(38, 40, 48)
const MP := Color8(104, 108, 120)     # Machine light plate
const MX := Color8(84, 88, 100)       # mid plate
const EYE := Color8(255, 96, 60)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const OCHRE := Color8(168, 138, 70)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const CYAN := Color8(120, 220, 255)
const VIOLET := Color8(190, 140, 255)
const WING := Color(0.62, 0.86, 0.95, 0.34)
const ALT := 3.2

## [definition id, model, label, what it is, scale of the model to true size, enlargement on the sheet (0 = none),
##  kind for the sprite set: vehicle / walker / drone / jet / heli]
const LIST := [
	["g71_m_brute", "brute", "GORILLA BRUTE", "FISTS ONLY: REARS UP AND SLAMS", 1.0, 0.0, "walker"],
	["g71_m_forge_node", "forge_node", "MOBILE FORGE NODE", "TWO WELDING ARMS OVER A BUILD TABLE", 1.0, 0.0, "vehicle"],
	["g71_m_gravity_mortar", "gravity_mortar", "GRAVITY MORTAR", "REAR-HINGED TUBE ON A GROUND PLATE", 1.0, 0.0, "vehicle"],
	["g71_m_nanite_ram", "nanite_ram", "NANITE RAM", "PLOUGH, LINE CHARGES, SHEAR-JAW RIPPER BOOM", 1.0, 0.0, "vehicle"],
	["g71_m_reclaimer", "reclaimer", "RECLAIMER", "SHEAR CLAW, GRAB CLAW, SMELTER", 1.0, 0.0, "vehicle"],
	["m_artillery_node", "artillery_node", "ARTILLERY NODE", "SIX-TUBE REVOLVER MORTAR", 1.0, 0.0, "vehicle"],
	["m_ew_node", "ew_node", "EW NODE", "THREE-DISH JAMMER HEAD", 1.0, 0.0, "vehicle"],
	["m_hauler", "hauler", "CARGO HAULER", "CABLESS TIPPER WITH LOADING ARM", 1.0, 0.0, "vehicle"],
	["g71_m_vault_spider", "vault_spider", "VAULT SPIDER", "SPRING HIND LEGS, LEAPS WALLS", 1.0, 0.0, "walker"],
	["g71_m_mega_walker", "mega_walker", "MEGA SIEGE WALKER", "SPRAWLED LEGS, HULL SLUNG LOW", 1.0, 0.0, "walker"],
	["m_repair_bot", "repair_bot", "REPAIR BOT (2.5X + TRUE SIZE)", "DOG-LEGGED, ONE WORKING ARM", 1.0, 2.5, "walker"],
	["m_maint_swarm", "maint_swarm", "MAINTENANCE SWARM (2.5X + TRUE SIZE)", "SIX-CELL TENDER AND CAGE DRONES", 1.0, 2.5, "vehicle"],
	["m_munitions_drone", "munitions_drone", "MUNITIONS DRONE (2.5X + TRUE SIZE)", "TRACKED SLED, CASSETTES, FEED BOOM", 1.0, 2.5, "vehicle"],
	["m_breacher_crawler", "breacher_crawler", "BREACHER CRAWLER (2.5X + TRUE SIZE)", "DEMOLITION BOOM, SHAPED CHARGE, SHIELD", 1.0, 2.5, "vehicle"],
	["m_captain", "captain", "CAPTAIN NODE (2.5X + TRUE SIZE)", "ARMOURED COMMANDER, RAIL RIFLE, SHIELD", 1.0, 2.5, "walker"],
	["g71_m_arc_skimmer", "arc_skimmer", "ARC SKIMMER", "FORKED PROW, ARC BETWEEN THE TINES", 1.0, 0.0, "vehicle"],
	["m_interceptor_swarm", "interceptor_swarm", "INTERCEPTOR SWARM", "THREE CROSS-FINNED INTERCEPTORS", 1.0, 0.0, "jet"]]


static func fn_of(name: String) -> Callable:
	match name:
		"forge_node": return forge_node
		"gravity_mortar": return gravity_mortar
		"nanite_ram": return nanite_ram
		"reclaimer": return reclaimer
		"artillery_node": return artillery_node
		"ew_node": return ew_node
		"hauler": return hauler
		"brute": return brute
		"vault_spider": return vault_spider
		"repair_bot": return repair_bot
		"maint_swarm": return maint_swarm
		"munitions_drone": return munitions_drone
		"breacher_crawler": return breacher_crawler
		"captain": return captain
		"mega_walker": return mega_walker
		"arc_skimmer": return arc_skimmer
	return interceptor_swarm


## The design-sheet view of one entry: small units enlarged with a true-size copy beside them; aircraft lifted.
static func build(e: Array, S: Array, T: Dictionary) -> void:
	var fn := fn_of(String(e[1]))
	var air := String(e[6]) in ["drone", "jet", "heli"]
	if float(e[5]) > 0.0:
		CM._dual(fn, S, T, float(e[4]), float(e[5]), 6.0, 1.4 if air else 0.0, 2.6 if air else 0.0)
	else:
		CM._place(fn, S, T, float(e[4]), Vector3(0, 0, ALT if air else 0.0))


# ------------------------------------------------------------------ shared detail
static func _eyes(pt: Dictionary, T: Dictionary, p: Vector3, n := 2, nl := Vector3(1, 0, 0), gap := 0.14) -> void:
	for i in n:
		M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * gap, 0), EYE, nl)


## A hydraulic ram: fat dark cylinder, thin bright rod.
static func _ram(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r := 0.07) -> void:
	L.rod(pt, T, a, a.lerp(b, 0.55), r * 1.6, L.rp(DARK), 6)
	L.rod(pt, T, a.lerp(b, 0.5), b, r, L.rp(STEEL), 5)


## Cooling slots across a top face.
static func _vents(pt: Dictionary, T: Dictionary, f0: float, f1: float, y0: float, y1: float, z: float, n: int, col := DARK) -> void:
	for i in n:
		var f := lerpf(f0, f1, float(i) / maxf(1.0, n - 1.0))
		M.dline(pt, T, Vector3(f, y0, z), Vector3(f, y1, z), col, Vector3(0, 0, 1))


## A panel seam on a side face (y fixed).
static func _seam(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, s: float, col := MD) -> void:
	M.dline(pt, T, a, b, col, Vector3(0, s, 0))


## Four separate track pods (two each side) instead of one long track: the layout of current robot tanks.
static func _pods(S: Array, T: Dictionary, f0: float, f1: float, g: float, w: float, h: float, gap := 0.5) -> void:
	var mid := (f0 + f1) * 0.5
	L.tracks(S, T, f0, mid - gap * 0.5, g, w, h)
	L.tracks(S, T, mid + gap * 0.5, f1, g, w, h)


## A jointed leg: hip, knee drum, shin, foot pad, with an armour plate on the thigh.
static func _leg(pt: Dictionary, T: Dictionary, hip: Vector3, knee: Vector3, foot: Vector3, w0: float, w1: float, pad := 0.0) -> void:
	L.beam(pt, T, hip, knee, w0, w0, L.rp(MH))
	L.beam(pt, T, hip.lerp(knee, 0.15) + Vector3(0, 0, w0 * 0.3), hip.lerp(knee, 0.85) + Vector3(0, 0, w0 * 0.3), w0 * 0.7, w0 * 0.5, L.rp(MP))
	L.beam(pt, T, knee, foot + Vector3(0, 0, w1 * 0.4), w1, w1, L.rp(MD))
	L.cylr(pt, T, knee.x, knee.z, knee.y - w0 * 0.5, knee.y + w0 * 0.5, w0 * 0.55, L.rp(MP), 7)
	if pad > 0.0:
		L.bx(pt, T, foot.x - pad, foot.x + pad, foot.y - pad * 0.8, foot.y + pad * 0.8, 0.0, pad * 0.45, L.rp(MD), Vector3(pad * 0.3, pad * 0.3, pad * 0.2))


## A six-axis industrial arm from a base, through two elbows, to a tool tip.
static func _arm(pt: Dictionary, T: Dictionary, base: Vector3, e1: Vector3, e2: Vector3, tip: Vector3, w: float, tipc := HOT) -> void:
	L.cylz(pt, T, base.x, base.y, base.z - w * 0.6, base.z + w * 0.3, w * 0.9, L.rp(MD), 8)
	L.beam(pt, T, base, e1, w, w, L.rp(MP))
	L.cylr(pt, T, e1.x, e1.z, e1.y - w * 0.6, e1.y + w * 0.6, w * 0.6, L.rp(MD), 7)
	L.beam(pt, T, e1, e2, w * 0.8, w * 0.8, L.rp(MH))
	L.cylr(pt, T, e2.x, e2.z, e2.y - w * 0.45, e2.y + w * 0.45, w * 0.5, L.rp(MD), 7)
	L.beam(pt, T, e2, tip, w * 0.5, w * 0.5, L.rp(STEEL))
	_ram(pt, T, base.lerp(e1, 0.2) + Vector3(0, 0, -w * 0.2), base.lerp(e1, 0.8) + Vector3(0, 0, -w * 0.6), w * 0.16)
	M.dpx(pt, T, tip, tipc, (tip - e2).normalized())


# ------------------------------------------------------------------ the Brute (approved shape, more detail)
## Gorilla Brute. Shape as approved: knuckle-walker, deep chest, forearms as thick as the body. Added:
##   - each fist is a piston hammer: a ram plate on two rams that punches out of the fist housing, with a striped
##     wear face, so "pounds walls" is a visible mechanism;
##   - elbow and shoulder rams, layered shoulder pauldrons and a row of back plates over a spine cable run;
##   - no gun of any kind (owner, 2026-12-03): the fists are the weapon. Two hydraulic accumulator bottles on the
##     back store the pressure for each punch, with a hose down to each shoulder;
##   - chest: a reactor grille that glows; twin exhaust stacks;
##   - knee guards and toe claws on the short back legs; a jaw guard and sensor bar on the head.
## `rear` is the attack pose (owner, 2026-12-03): standing on the hind legs to slam a wall or the ground.
static func brute(S: Array, T: Dictionary, rear := false) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		_leg(lg, T, Vector3(-1.1, s * 0.8, 1.7), Vector3(-0.7, s * 0.95, 0.95), Vector3(-1.1, s * 0.95, 0.0), 0.6, 0.5, 0.5)
		L.bx(lg, T, -0.75, -0.25, s * 0.95 - 0.36, s * 0.95 + 0.36, 0.7, 1.25, L.rp(MP), Vector3(0.1, 0.05, 0.1))    # knee guard
		for k: float in [-0.25, 0.0, 0.25]:
			L.rod(lg, T, Vector3(-0.7, s * 0.95 + k, 0.18), Vector3(-0.3, s * 0.95 + k, 0.0), 0.05, L.rp(STEEL), 4)       # toe claws
	# Attack pose: it stands up on its hind legs, body and arms swung up about the hips, fists ready to come down.
	var TB := T
	if rear:
		var hipc := Vector3(-1.1, 0.0, 1.7)
		TB = M.sub(M.sub(T, hipc + Vector3(0.5, 0.0, 0.5), 0.0, 0.8), -hipc)
	var pt := M.part(S, 2)
	M.loft(pt, TB, [[-1.7, V._ell(0.85, 1.8, 0.65, 6)], [-0.3, V._ell(1.25, 2.4, 0.95, 6)], [1.1, V._ell(1.5, 2.95, 1.0, 6)], [1.9, V._ell(0.9, 2.7, 0.6, 6)]], L.rp(MH))
	L.bx(pt, TB, 1.7, 2.35, -0.38, 0.38, 2.55, 3.05, L.rp(MD), Vector3(0.1, 0.0, 0.08))                           # head
	L.bx(pt, TB, 2.1, 2.5, -0.42, 0.42, 2.4, 2.62, L.rp(STEEL_D), Vector3(0.1, 0.05, 0.0))                        # jaw guard
	M.dline(pt, TB, Vector3(2.36, -0.3, 2.88), Vector3(2.36, 0.3, 2.88), EYE, Vector3(1, 0, 0))                    # sensor bar
	_eyes(pt, TB, Vector3(2.37, 0.0, 2.74), 2, Vector3(1, 0, 0), 0.3)
	for i in 4:                                                                                                   # back plates
		L.bx(pt, TB, -1.4 + i * 0.7, -0.85 + i * 0.7, -0.42, 0.42, 2.75 + i * 0.2, 3.02 + i * 0.2, L.rp(MP), Vector3(0.05, 0.08, 0.04))
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light line along the back plates
		M.dline(pt, TB, Vector3(-1.3, s * 0.44, 2.88), Vector3(1.25, s * 0.44, 3.5), CYAN, Vector3(0, s, 0.3))
	L.rod(pt, TB, Vector3(-1.6, 0.0, 2.45), Vector3(1.3, 0.0, 3.5), 0.07, L.rp(DARK), 5)                           # spine cable run
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, TB, -1.35, s * 0.55, 2.3, 3.2, 0.14, L.rp(DARK), 6)                                              # exhaust stacks
		M.dpx(pt, TB, Vector3(-1.35, s * 0.55, 3.22), AMBER, Vector3(0, 0, 1))
	for i in 4:                                                                                                   # chest reactor grille
		M.dline(pt, TB, Vector3(1.75, -0.5, 2.05 + i * 0.12), Vector3(1.75, 0.5, 2.05 + i * 0.12), AMBER if i % 2 == 0 else DARK, Vector3(1, 0, -0.4))
	for s: float in [-1.0, 1.0]:                                                                                  # accumulator bottles and hoses
		L.cylf(pt, TB, -0.9, 0.6, 0.26, 3.55, L.rp(STEEL_D), 8, {}, -1.0, s * 0.42)
		L.cylf(pt, TB, 0.6, 0.72, 0.16, 3.55, L.rp(OCHRE), 8, {}, -1.0, s * 0.42)
		L.rod(pt, TB, Vector3(0.72, s * 0.42, 3.55), Vector3(1.05, s * 1.2, 3.35), 0.05, L.rp(DARK), 4)
		M.dline(pt, TB, Vector3(-0.4, s * 0.42, 3.82), Vector3(0.2, s * 0.42, 3.82), AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		var ar := M.part(S, 3)
		var sh := Vector3(1.1, s * 1.6, 3.0)
		var el := Vector3(1.7, s * 1.95, 1.7)
		var fist := Vector3(2.2, s * 1.8, 0.45)
		L.cylr(ar, TB, sh.x, sh.z, sh.y - 0.45, sh.y + 0.45, 0.6, L.rp(MP), 8)
		L.bx(ar, TB, sh.x - 0.75, sh.x + 0.6, sh.y - 0.55, sh.y + 0.55, sh.z + 0.35, sh.z + 0.6, L.rp(MX), Vector3(0.2, 0.1, 0.05))   # pauldron, two layers
		L.bx(ar, TB, sh.x - 0.55, sh.x + 0.4, sh.y - 0.45, sh.y + 0.45, sh.z + 0.6, sh.z + 0.78, L.rp(MP), Vector3(0.15, 0.1, 0.05))
		L.beam(ar, TB, sh, el, 0.7, 0.7, L.rp(MH))
		_ram(ar, TB, sh + Vector3(-0.35, s * 0.1, -0.2), el + Vector3(-0.35, s * 0.1, 0.25), 0.1)                    # elbow ram
		L.cylr(ar, TB, el.x, el.z, el.y - 0.5, el.y + 0.5, 0.48, L.rp(MD), 8)
		L.beam(ar, TB, el, fist, 0.95, 0.95, L.rp(MP))
		_seam(ar, TB, el.lerp(fist, 0.3) + Vector3(0, s * 0.49, 0.2), el.lerp(fist, 0.8) + Vector3(0, s * 0.49, 0.2), s)
		L.bx(ar, TB, fist.x - 0.6, fist.x + 0.6, fist.y - 0.55, fist.y + 0.55, 0.0, 0.9, L.rp(STEEL_D), Vector3(0.15, 0.15, 0.1))    # fist housing
		for k: float in [-0.25, 0.25]:
			_ram(ar, TB, Vector3(fist.x + 0.3, fist.y + k, 0.5), Vector3(fist.x + 0.95, fist.y + k, 0.5), 0.08)       # hammer rams
		L.bx(ar, TB, fist.x + 0.9, fist.x + 1.1, fist.y - 0.5, fist.y + 0.5, 0.1, 0.9, L.rp(STEEL))                  # ram plate
		for i in 3:
			M.dline(ar, TB, Vector3(fist.x + 1.11, fist.y - 0.4 + i * 0.3, 0.2), Vector3(fist.x + 1.11, fist.y - 0.2 + i * 0.3, 0.8), AMBER, Vector3(1, 0, 0))
		for i in 3:                                                                                                 # knuckle studs
			M.dpx(ar, TB, Vector3(fist.x - 0.3 + i * 0.3, fist.y, 0.92), STEEL, Vector3(0, 0, 1))


# ------------------------------------------------------------------ vehicles
## Mobile Forge Node. Draws on container workshops that build spare parts with a welding robot (wire-arc printing),
## and on car-plant robot arms. A low carrier on four track pods with a build table amidships; two six-axis arms
## arch over it from the corners like a scorpion's claws and weld a hull up layer by layer; wire spools feed them,
## a clamshell roof stands open either side, and a coolant radiator bank closes the back.
static func forge_node(S: Array, T: Dictionary) -> void:
	_pods(S, T, -4.0, 4.0, 1.45, 0.55, 0.75)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.2, 4.2, -1.35, 1.35, 0.55, 1.25, L.rp(MD), Vector3(0.5, 0.15, 0.1))
	L.bx(pt, T, 3.0, 4.3, -1.2, 1.2, 1.25, 1.75, L.rp(MX), Vector3(0.7, 0.2, 0.15))                              # sensor prow
	M.dline(pt, T, Vector3(4.0, -0.8, 1.5), Vector3(4.0, 0.8, 1.5), EYE, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(3.3, -1.0, 1.77), Vector3(3.3, 1.0, 1.77), CYAN, Vector3(0, 0, 1))                                # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-3.9, s * 1.37, 1.12), Vector3(3.9, s * 1.37, 1.12), CYAN, Vector3(0, s, 0))
	L.cylz(pt, T, 0.0, 0.0, 1.25, 1.5, 1.15, L.rp(STEEL_D), 12)                                                  # build table
	L.bx(pt, T, -0.9, 0.9, -0.55, 0.55, 1.5, 2.1, L.rp(STEEL), Vector3(0.5, 0.3, 0.25))                          # hull being built
	for i in 4:
		M.dline(pt, T, Vector3(-0.6 + i * 0.4, -0.4, 2.12), Vector3(-0.6 + i * 0.4, 0.4, 2.12), HOT if i == 3 else AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		var wing := M.part(S, 1)                                                                                    # clamshell roof, open
		L.beam(wing, T, Vector3(-2.2, s * 1.35, 1.25), Vector3(-2.2, s * 2.25, 2.35), 0.1, 0.1, L.rp(STEEL_D))
		L.beam(wing, T, Vector3(2.2, s * 1.35, 1.25), Vector3(2.2, s * 2.25, 2.35), 0.1, 0.1, L.rp(STEEL_D))
		M.dpoly(wing, T, [Vector3(-2.4, s * 1.4, 1.3), Vector3(2.4, s * 1.4, 1.3), Vector3(2.4, s * 2.3, 2.4), Vector3(-2.4, s * 2.3, 2.4)], MX, Vector3(0, -s, 0.7))
		L.cylr(pt, T, -3.0, 1.75, s * 0.25, s * 1.0, 0.5, L.rp(OCHRE), 10)                                          # wire spools
		L.cylr(pt, T, -3.0, 1.75, s * 0.2, s * 0.25, 0.62, L.rp(STEEL_D), 10)
	L.bx(pt, T, -4.2, -3.6, -1.1, 1.1, 1.25, 2.4, L.rp(MX))                                                      # radiator bank
	for i in 6:
		M.dline(pt, T, Vector3(-4.21, -0.95, 1.4 + i * 0.17), Vector3(-4.21, 0.95, 1.4 + i * 0.17), CYAN if i % 3 == 0 else DARK, Vector3(-1, 0, 0))
	var a1 := M.part(S, 2)
	_arm(a1, T, Vector3(2.3, -1.0, 1.6), Vector3(1.9, -1.2, 3.6), Vector3(0.6, -0.5, 3.9), Vector3(0.45, -0.2, 2.3), 0.34)
	var a2 := M.part(S, 2)
	_arm(a2, T, Vector3(-1.9, 1.0, 1.6), Vector3(-1.6, 1.2, 3.4), Vector3(-0.5, 0.6, 3.6), Vector3(-0.3, 0.25, 2.3), 0.34)


## Gravity Mortar. Draws on the heaviest self-propelled mortars, whose tube is too long for a turret: it rides flat
## along the hull, then swings back about a hinge at the stern until its base plate sits on the ground, so the
## earth takes the recoil and not the vehicle. Here the long tube carries five accelerator rings, two rams raise
## it, a carousel of shells sits ahead of the hinge and a loading tray lifts each one to the breech.
static func gravity_mortar(S: Array, T: Dictionary) -> void:
	_pods(S, T, -3.4, 3.2, 1.3, 0.6, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.5, 3.4, -1.25, 1.25, 0.6, 1.35, L.rp(MH), Vector3(1.0, 0.25, 0.2))
	L.bx(pt, T, 1.6, 3.0, -0.9, 0.9, 1.35, 1.7, L.rp(MX), Vector3(0.6, 0.2, 0.1))
	_eyes(pt, T, Vector3(2.95, 0.0, 1.55), 3, Vector3(1, 0, 0.5))
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light lines
		M.dline(pt, T, Vector3(-3.3, s * 1.27, 1.2), Vector3(3.1, s * 1.27, 1.2), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-3.2, s * 0.95, 1.37), Vector3(-1.6, s * 0.95, 1.37), CYAN, Vector3(0, 0, 1))
	_vents(pt, T, 1.8, 2.6, -0.6, 0.6, 1.71, 4)
	L.cylz(pt, T, -0.4, 0.0, 1.35, 2.0, 0.95, L.rp(STEEL_D), 10)                                                 # shell carousel
	for i in 8:
		var a := TAU * i / 8.0
		L.cylz(pt, T, -0.4 + cos(a) * 0.65, sin(a) * 0.65, 2.0, 2.25, 0.16, L.rp(OCHRE), 6)
	L.bx(pt, T, -4.6, -3.5, -1.5, 1.5, 0.0, 0.3, L.rp(STEEL_D), Vector3(0.1, 0.2, 0.05))                         # base plate, on the ground
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.9, -3.3, s * 0.75, s * 1.15, 0.3, 1.6, L.rp(MD), Vector3(0.1, 0.0, 0.0))                     # hinge cheeks
	var tu := M.part(S, 2)
	var base := Vector3(-3.9, 0.0, 0.9)
	var ax := Vector3(0.42, 0.0, 0.908)
	M.cyl(tu, T, base + ax * 3.0, ax, 0.4, 3.0, 12, L.rp(MP), {}, PI / 12.0)
	M.cyl(tu, T, base + ax * 0.5, ax, 0.6, 0.5, 12, L.rp(MD), {}, PI / 12.0)                                     # breech
	for i in 5:
		M.cyl(tu, T, base + ax * (1.6 + i * 0.95), ax, 0.56, 0.12, 12, L.rp(STEEL_D), {}, PI / 12.0)                # accelerator rings
		M.dline(tu, T, base + ax * (1.6 + i * 0.95) + Vector3(0.1, 0.58, 0), base + ax * (1.6 + i * 0.95) + Vector3(-0.1, 0.58, 0), VIOLET, Vector3(0, 1, 0))
		M.dline(tu, T, base + ax * (1.6 + i * 0.95) + Vector3(0.1, -0.58, 0), base + ax * (1.6 + i * 0.95) + Vector3(-0.1, -0.58, 0), VIOLET, Vector3(0, -1, 0))
	M.cyl(tu, T, base + ax * 6.1, ax, 0.5, 0.12, 12, L.rp(MD), {}, PI / 12.0)                                    # muzzle ring
	for s: float in [-1.0, 1.0]:
		_ram(tu, T, Vector3(-1.9, s * 0.8, 1.3), base + ax * 2.6 + Vector3(0, s * 0.5, 0), 0.11)                    # raising rams
	L.beam(tu, T, Vector3(-1.4, 0.0, 2.1), Vector3(-3.0, 0.0, 1.7), 0.5, 0.12, L.rp(STEEL))                      # loading tray
	L.cylf(tu, T, -2.5, -1.7, 0.2, 2.1, L.rp(OCHRE), 6)


## Nanite Ram. Draws on armoured breaching vehicles: a full-width V plough on push arms that turns obstacles out to
## both sides, two box launchers at the back that throw a line charge over the wall before the vehicle arrives,
## and a ripper boom on the roof: an excavator boom ending in a shear whose
## hooked jaw is driven into the wall and whose moving jaw tears the piece out. The Machine addition is the row of spray heads behind the plough that floods the
## cut with nanites.
static func nanite_ram(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.6, 2.6, 1.45, 0.75, 0.9)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.7, 2.7, -1.4, 1.4, 0.7, 1.8, L.rp(MH), Vector3(0.9, 0.3, 0.25))
	L.bx(pt, T, -1.8, 1.4, -1.0, 1.0, 1.8, 2.35, L.rp(MX), Vector3(0.5, 0.25, 0.15))
	_eyes(pt, T, Vector3(1.2, 0.0, 2.2), 4, Vector3(1, 0, 0.6))
	_vents(pt, T, -1.5, -0.4, -0.7, 0.7, 2.36, 5)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.0, 1.8, s * 1.4, s * 1.62, 1.0, 1.5, L.rp(MP), Vector3(0.2, 0.0, 0.1))                       # side skirts
		for i in 4:
			_seam(pt, T, Vector3(-2.6 + i * 1.1, s * 1.63, 1.02), Vector3(-2.6 + i * 1.1, s * 1.63, 1.48), s)
		L.beam(pt, T, Vector3(2.4, s * 1.1, 1.3), Vector3(4.0, s * 1.3, 0.7), 0.3, 0.3, L.rp(MD))                   # push arms
		_ram(pt, T, Vector3(2.2, s * 0.7, 1.75), Vector3(3.9, s * 0.9, 1.0), 0.1)
	# the plough: two blades meeting at a point, with digging tines below
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(5.6, 0.0, 1.5), Vector3(3.9, s * 2.5, 1.7), Vector3(3.7, s * 2.5, 1.7), Vector3(5.3, 0.0, 1.5)], Vector3(0, 0, -1.35), L.rp(STEEL))
		M.dline(pt, T, Vector3(5.6, 0.0, 1.52), Vector3(3.9, s * 2.5, 1.72), AMBER, Vector3(0.5, s, 0.6))
		for i in 5:
			var p := Vector3(5.5, 0.0, 0.3).lerp(Vector3(3.9, s * 2.4, 0.3), (i + 0.5) / 5.0)
			L.rod(pt, T, p, p + Vector3(0.35, 0, -0.3), 0.06, L.rp(DARK), 4)
		for i in 4:                                                                                                 # nanite spray heads
			var q := Vector3(4.6, 0.0, 1.85).lerp(Vector3(3.5, s * 2.0, 1.95), (i + 0.5) / 4.0)
			M.dpx(pt, T, q, CYAN, Vector3(0, 0, 1))
	# line-charge launchers, raised at the back
	for s: float in [-1.0, 1.0]:
		var lb := M.part(S, 2)
		var TL := M.sub(T, Vector3(-2.7, s * 0.75, 2.4), 0.0, 0.5)
		L.bx(lb, TL, -0.9, 0.9, -0.42, 0.42, -0.3, 0.3, L.rp(MP))
		CM._fdisc(lb, TL, Vector3(0.91, 0.0, 0.0), 0.24, DARK, 8)
		M.dline(lb, TL, Vector3(0.5, -0.43, -0.25), Vector3(0.7, -0.43, 0.25), AMBER, Vector3(0, -1, 0))
		M.dline(lb, TL, Vector3(0.5, 0.43, -0.25), Vector3(0.7, 0.43, 0.25), AMBER, Vector3(0, 1, 0))
		L.rod(lb, T, Vector3(-2.9, s * 0.75, 1.8), Vector3(-2.9, s * 0.75, 2.2), 0.12, L.rp(STEEL_D), 5)
	# Ripper boom: an excavator boom on a turntable, ending in a demolition shear. The fixed jaw is a hooked ripper
	# tooth that is driven into the wall; the moving jaw closes on its own ram and tears the piece out.
	var arm := M.part(S, 3)
	var b0 := Vector3(-0.3, 0.0, 3.0)
	var b1 := Vector3(1.4, 0.0, 5.3)
	var b2 := Vector3(4.3, 0.0, 5.05)
	L.cylz(arm, T, -0.3, 0.0, 2.35, 2.6, 0.62, L.rp(MD), 10)                                                     # turntable
	L.bx(arm, T, -0.8, 0.2, -0.42, 0.42, 2.6, 3.1, L.rp(MX), Vector3(0.1, 0.05, 0.05))                           # king post
	L.beam(arm, T, b0, b1, 0.48, 0.5, L.rp(MP))                                                                  # boom
	L.cylr(arm, T, b1.x, b1.z, -0.34, 0.34, 0.36, L.rp(MD), 8)
	L.beam(arm, T, b1, b2, 0.38, 0.42, L.rp(MH))                                                                 # stick
	for s: float in [-1.0, 1.0]:
		_ram(arm, T, Vector3(0.15, s * 0.32, 2.8), b0.lerp(b1, 0.62) + Vector3(0, s * 0.32, -0.1), 0.11)           # boom rams
		_seam(arm, T, b1.lerp(b2, 0.15) + Vector3(0, s * 0.2, 0), b1.lerp(b2, 0.85) + Vector3(0, s * 0.2, 0), s)
	_ram(arm, T, b0.lerp(b1, 0.5) + Vector3(0, 0, 0.4), b1.lerp(b2, 0.3) + Vector3(0, 0, 0.32), 0.1)             # stick ram
	L.cylr(arm, T, b2.x, b2.z, -0.3, 0.3, 0.3, L.rp(MD), 8)                                                      # wrist
	L.cylz(arm, T, 4.45, 0.0, 4.30, 4.80, 0.32, L.rp(STEEL_D), 8)                                                # rotator
	L.bx(arm, T, 4.1, 4.85, -0.32, 0.32, 3.70, 4.30, L.rp(MX), Vector3(0.05, 0.03, 0.0))                         # shear body
	M.dline(arm, T, Vector3(4.2, -0.33, 4), Vector3(4.75, -0.33, 4), AMBER, Vector3(0, -1, 0))
	M.dline(arm, T, Vector3(4.2, 0.33, 4), Vector3(4.75, 0.33, 4), AMBER, Vector3(0, 1, 0))
	M.prism(arm, T, [Vector3(4.12, -0.13, 3.75), Vector3(4.5, -0.13, 3.75), Vector3(4.45, -0.13, 2.75), Vector3(4.12, -0.13, 2.95)], Vector3(0, 0.26, 0), L.rp(STEEL))      # fixed jaw
	M.prism(arm, T, [Vector3(4.12, -0.13, 2.95), Vector3(4.45, -0.13, 2.75), Vector3(4.98, -0.13, 2.25), Vector3(4.4, -0.13, 2.45)], Vector3(0, 0.26, 0), L.rp(STEEL))      # ripper tooth
	M.prism(arm, T, [Vector3(4.62, -0.1, 3.75), Vector3(4.95, -0.1, 3.75), Vector3(5.5, -0.1, 3), Vector3(5.15, -0.1, 2.95)], Vector3(0, 0.2, 0), L.rp(STEEL_D))        # moving jaw
	M.prism(arm, T, [Vector3(5.15, -0.1, 2.95), Vector3(5.5, -0.1, 3), Vector3(5.3, -0.1, 2.35), Vector3(5.08, -0.1, 2.5)], Vector3(0, 0.2, 0), L.rp(STEEL_D))
	_ram(arm, T, Vector3(4.8, 0.0, 4.25), Vector3(5.35, 0.0, 3.3), 0.09)                                         # jaw ram
	for i in 4:                                                                                                   # teeth
		var t := (i + 0.5) / 4.0
		var q := Vector3(4.5, 0.0, 3.65).lerp(Vector3(4.6, 0.0, 2.7), t)
		L.rod(arm, T, q + Vector3(0, -0.1, 0), q + Vector3(0.12, -0.1, -0.06), 0.035, L.rp(AMBER), 3)
		L.rod(arm, T, q + Vector3(0, 0.1, 0), q + Vector3(0.12, 0.1, -0.06), 0.035, L.rp(AMBER), 3)
	M.dpx(arm, T, Vector3(4.86, 0.0, 4), EYE, Vector3(1, 0, 0))


## Reclaimer. Draws on scrap-yard machines (a shear, a grab, a shredder) and on crabs. Low and wide on tracks; a
## maw with two toothed drums in the nose; one arm ends in a shear that cuts wrecks apart, the other in a
## four-finger grab that feeds the pieces in; the hump on its back is the smelter, with a glowing pour slot and a
## stack, and the new machine is printed in the cradle behind it. Amber marks, as before.
static func reclaimer(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -3.2, 2.2, 1.5, 0.7, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.3, 2.0, -1.45, 1.45, 0.6, 1.6, L.rp(MH), Vector3(0.3, 0.4, 0.25))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 1.9, 3.4, s * 1.25, s * 1.6, 0.2, 1.7, L.rp(MX), Vector3(0.3, 0.0, 0.15))                       # maw cheeks
		M.dline(pt, T, Vector3(-3.0, s * 1.47, 1.15), Vector3(1.7, s * 1.47, 1.15), AMBER, Vector3(0, s, 0))
		for i in 4:
			M.dpx(pt, T, Vector3(3.41, s * 1.42, 0.5 + i * 0.3), STEEL, Vector3(1, 0, 0))                             # teeth
	L.bx(pt, T, 1.9, 3.3, -1.3, 1.3, 1.55, 1.9, L.rp(MD), Vector3(0.5, 0.0, 0.1))                                # maw hood
	for z: float in [0.55, 1.15]:
		L.cylr(pt, T, 3.05, z, -1.22, 1.22, 0.3, L.rp(STEEL), 8)                                                    # shredder drums
		for i in 7:
			M.dpx(pt, T, Vector3(3.36, -0.95 + i * 0.32, z), AMBER, Vector3(1, 0, 0))
	_eyes(pt, T, Vector3(2.4, 0.0, 1.92), 5, Vector3(0.4, 0, 1), 0.22)
	M.dline(pt, T, Vector3(2.05, -1.1, 1.92), Vector3(2.05, 1.1, 1.92), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-3.0, s * 1.47, 0.9), Vector3(1.7, s * 1.47, 0.9), CYAN, Vector3(0, s, 0))
	M.loft(pt, T, [[-2.2, V._ell(0.7, 1.9, 0.5, 8)], [-1.2, V._ell(1.1, 2.3, 0.85, 8)], [0.2, V._ell(1.15, 2.3, 0.85, 8)], [1.2, V._ell(0.7, 1.9, 0.5, 8)]], L.rp(MX))   # smelter hump
	M.dpoly(pt, T, [Vector3(-0.9, 1.16, 2.0), Vector3(0.1, 1.16, 2.0), Vector3(0.1, 1.12, 2.35), Vector3(-0.9, 1.12, 2.35)], HOT, Vector3(0, 1, 0.2))
	M.dpoly(pt, T, [Vector3(-0.9, -1.16, 2.0), Vector3(0.1, -1.16, 2.0), Vector3(0.1, -1.12, 2.35), Vector3(-0.9, -1.12, 2.35)], HOT, Vector3(0, -1, 0.2))
	L.cylz(pt, T, -1.4, 0.0, 3.0, 4.0, 0.22, L.rp(DARK), 7)
	L.cylz(pt, T, -1.4, 0.0, 3.9, 4.05, 0.3, L.rp(STEEL_D), 7)
	L.bx(pt, T, -3.9, -2.4, -1.0, 1.0, 1.0, 1.25, L.rp(STEEL_D))                                                 # print cradle
	L.bx(pt, T, -3.7, -2.6, -0.5, 0.5, 1.25, 1.75, L.rp(STEEL), Vector3(0.3, 0.2, 0.2))
	M.dline(pt, T, Vector3(-3.6, -0.4, 1.77), Vector3(-2.7, -0.4, 1.77), HOT, Vector3(0, 0, 1))
	# shear arm (right) and grab arm (left)
	var a1 := M.part(S, 2)
	_arm(a1, T, Vector3(1.0, -1.3, 1.7), Vector3(2.3, -2.4, 3.1), Vector3(4.2, -2.3, 2.7), Vector3(4.9, -2.0, 1.5), 0.42, STEEL)
	M.prism(a1, T, [Vector3(4.7, -2.0, 1.7), Vector3(6.0, -1.6, 1.1), Vector3(4.8, -2.0, 1.0)], Vector3(0, 0.16, 0), L.rp(STEEL))
	M.prism(a1, T, [Vector3(4.7, -2.0, 1.0), Vector3(5.9, -1.6, 0.6), Vector3(4.7, -2.0, 0.5)], Vector3(0, 0.16, 0), L.rp(STEEL_D))
	var a2 := M.part(S, 2)
	_arm(a2, T, Vector3(1.0, 1.3, 1.7), Vector3(2.0, 2.5, 3.3), Vector3(3.9, 2.4, 3.0), Vector3(4.5, 2.1, 1.9), 0.42, STEEL)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var o := Vector3(0.3, cos(a) * 0.45, sin(a) * 0.45)
		L.rod(a2, T, Vector3(4.5, 2.1, 1.9), Vector3(4.6, 2.1, 1.7) + o, 0.07, L.rp(STEEL), 4)
		L.rod(a2, T, Vector3(4.6, 2.1, 1.7) + o, Vector3(5.0, 2.1, 1.2) + o * 0.3, 0.06, L.rp(STEEL_D), 4)


## Artillery Node. Draws on rover suspension (rocker arms that keep six wheels on broken ground) and on revolver
## launchers. A small open frame carries six short mortar tubes in a ring that turns to bring each loaded tube to
## the top, so it fires six rounds in a few seconds and then drives off; a ground plate drops under the cluster
## to take the recoil.
static func artillery_node(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.6, 0.0, 1.6]:
			L.wheel(S, T, f, s * 1.05, 0.48, 0.34)
		var rk := M.part(S, 1)
		L.beam(rk, T, Vector3(-1.6, s * 0.85, 0.5), Vector3(-0.6, s * 0.85, 1.1), 0.14, 0.14, L.rp(STEEL_D))        # rocker
		L.beam(rk, T, Vector3(-0.6, s * 0.85, 1.1), Vector3(0.8, s * 0.85, 0.85), 0.14, 0.14, L.rp(STEEL_D))
		L.beam(rk, T, Vector3(0.8, s * 0.85, 0.85), Vector3(0.0, s * 0.85, 0.5), 0.12, 0.12, L.rp(STEEL_D))         # bogie
		L.beam(rk, T, Vector3(0.8, s * 0.85, 0.85), Vector3(1.6, s * 0.85, 0.5), 0.12, 0.12, L.rp(STEEL_D))
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.5, 1.7, -0.7, 0.7, 0.75, 1.2, L.rp(MH), Vector3(0.5, 0.2, 0.1))
	L.bx(pt, T, 1.0, 1.9, -0.5, 0.5, 1.2, 1.5, L.rp(MX), Vector3(0.4, 0.1, 0.1))
	_eyes(pt, T, Vector3(1.85, 0.0, 1.35), 2, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(1.15, -0.4, 1.52), Vector3(1.15, 0.4, 1.52), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-1.4, s * 0.72, 1.08), Vector3(1.5, s * 0.72, 1.08), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-1.3, s * 0.6, 1.22), Vector3(0.9, s * 0.6, 1.22), CYAN, Vector3(0, 0, 1))
	L.rod(pt, T, Vector3(1.2, 0.35, 1.5), Vector3(1.0, 0.35, 2.6), 0.025, L.rp(STEEL), 3)
	L.bx(pt, T, -1.3, -0.1, -0.55, 0.55, 0.15, 0.3, L.rp(STEEL_D))                                               # ground plate, lowered
	for s: float in [-1.0, 1.0]:
		_ram(pt, T, Vector3(-0.7, s * 0.45, 0.8), Vector3(-0.7, s * 0.45, 0.3), 0.06)
	var tu := M.part(S, 2)
	var TT := M.sub(T, Vector3(-0.7, 0.0, 1.45), 0.0, 1.05)
	L.cylf(tu, TT, -0.3, 0.1, 0.62, 0.0, L.rp(MD), 12)                                                           # breech drum
	for i in 6:
		var a := TAU * i / 6.0
		L.cylf(tu, TT, 0.1, 1.7, 0.17, sin(a) * 0.4, L.rp(MP), 7, {}, -1.0, cos(a) * 0.4)
		L.cylf(tu, TT, 1.7, 1.8, 0.21, sin(a) * 0.4, L.rp(MD), 7, {}, -1.0, cos(a) * 0.4)
	L.cylf(tu, TT, 0.1, 1.3, 0.14, 0.0, L.rp(STEEL_D), 6)                                                        # spindle
	L.cylf(tu, TT, 0.9, 1.0, 0.64, 0.0, L.rp(STEEL_D), 12)                                                       # clamp ring
	for s: float in [-1.0, 1.0]:
		L.bx(tu, T, -1.0, -0.4, s * 0.62, s * 0.78, 1.0, 1.75, L.rp(MX), Vector3(0.1, 0.0, 0.0))                    # trunnions


## EW Node. Draws on truck-mounted radar jammers: a turning head with a large dish on each side and a third on
## top, each pointed on its own, carried on a four-wheel chassis that braces on four outrigger jacks. A lattice
## mast with a ring array stands behind the head for listening.
static func ew_node(S: Array, T: Dictionary) -> void:
	for f: float in [-1.4, 1.4]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.95, 0.55, 0.4)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.1, 2.1, -0.8, 0.8, 0.6, 1.35, L.rp(MH), Vector3(0.6, 0.2, 0.15))
	L.bx(pt, T, 1.1, 2.0, -0.6, 0.6, 1.35, 1.65, L.rp(MX), Vector3(0.4, 0.1, 0.1))
	_eyes(pt, T, Vector3(1.95, 0.0, 1.5), 2, Vector3(1, 0, 0.5))
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(sf * 0.55, s * 0.8, 0.9), Vector3(sf * 0.55, s * 1.6, 0.8), 0.14, 0.14, L.rp(STEEL_D))   # outriggers
			_ram(pt, T, Vector3(sf * 0.55, s * 1.6, 0.85), Vector3(sf * 0.55, s * 1.6, 0.12), 0.07)
			L.cylz(pt, T, sf * 0.55, s * 1.6, 0.0, 0.1, 0.22, L.rp(STEEL_D), 8)
	L.bx(pt, T, -2.0, -1.2, -0.65, 0.65, 1.35, 2.0, L.rp(MX))                                                    # generator
	_vents(pt, T, -1.9, -1.3, -0.5, 0.5, 2.01, 4)
	M.dpoly(pt, T, [Vector3(-1.9, 0.66, 1.5), Vector3(-1.3, 0.66, 1.5), Vector3(-1.3, 0.66, 1.85), Vector3(-1.9, 0.66, 1.85)], CYAN, Vector3(0, 1, 0))
	# lattice mast with a ring array
	for k: float in [-0.12, 0.12]:
		L.rod(pt, T, Vector3(-1.6 + k, k, 2.0), Vector3(-1.6 + k * 0.4, k * 0.4, 5.2), 0.03, L.rp(STEEL), 3)
		L.rod(pt, T, Vector3(-1.6 + k, -k, 2.0), Vector3(-1.6 + k * 0.4, -k * 0.4, 5.2), 0.03, L.rp(STEEL), 3)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(-1.6 + cos(a) * 0.5, sin(a) * 0.5, 4.9)
		L.rod(pt, T, Vector3(-1.6, 0.0, 4.9), p, 0.015, L.rp(STEEL_D), 3)
		L.rod(pt, T, p + Vector3(0, 0, -0.25), p + Vector3(0, 0, 0.3), 0.025, L.rp(MP), 3)
	M.dpx(pt, T, Vector3(-1.6, 0.0, 5.25), EYE, Vector3(0, 0, 1))
	# the jammer head
	var hd := M.part(S, 2)
	L.cylz(hd, T, 0.1, 0.0, 1.35, 1.7, 0.6, L.rp(MD), 10)
	L.bx(hd, T, -0.45, 0.65, -0.5, 0.5, 1.7, 2.7, L.rp(MP), Vector3(0.15, 0.1, 0.1))
	M.dline(hd, T, Vector3(0.66, -0.3, 2.2), Vector3(0.66, 0.3, 2.2), CYAN, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.beam(hd, T, Vector3(0.1, s * 0.5, 2.2), Vector3(0.3, s * 1.0, 2.3), 0.16, 0.16, L.rp(STEEL_D))
		CM._fdisc(hd, T, Vector3(0.42, s * 1.45, 2.35), 0.72, MX, 12)
		CM._fdisc(hd, T, Vector3(0.44, s * 1.45, 2.35), 0.5, MP, 12)
		L.rod(hd, T, Vector3(0.44, s * 1.45, 2.35), Vector3(0.85, s * 1.45, 2.35), 0.03, L.rp(STEEL), 3)
		M.dpx(hd, T, Vector3(0.87, s * 1.45, 2.35), CYAN, Vector3(1, 0, 0))
	L.rod(hd, T, Vector3(0.0, 0.0, 2.7), Vector3(0.1, 0.0, 3.2), 0.08, L.rp(STEEL_D), 5)
	var TD := M.sub(T, Vector3(0.15, 0.0, 3.55), 0.0, 0.45)
	CM._fdisc(hd, TD, Vector3(0.0, 0.0, 0.0), 0.62, MX, 12)
	CM._fdisc(hd, TD, Vector3(0.02, 0.0, 0.0), 0.42, MP, 12)
	L.rod(hd, TD, Vector3(0.0, 0.0, 0.0), Vector3(0.4, 0.0, 0.0), 0.03, L.rp(STEEL), 3)
	M.dpx(hd, TD, Vector3(0.42, 0.0, 0.0), CYAN, Vector3(1, 0, 0))


## Cargo Hauler. Draws on the cabless quarry trucks now on trial: with no driver there is no cab, so the whole
## length is load. A wedge sensor module at the nose, a deep ribbed tub that tips on two rams, four big wheels
## that all steer, and a folding loader arm with a clam bucket so it fills itself. No weapon.
static func hauler(S: Array, T: Dictionary) -> void:
	for f: float in [-1.35, 1.35]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.95, 0.62, 0.45)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.1, 2.1, -0.6, 0.6, 0.55, 1.0, L.rp(MD))
	L.bx(pt, T, 1.5, 2.5, -0.85, 0.85, 0.7, 1.45, L.rp(MX), Vector3(0.6, 0.15, 0.2))                             # sensor wedge
	M.dline(pt, T, Vector3(2.38, -0.6, 1.1), Vector3(2.38, 0.6, 1.1), EYE, Vector3(1, 0, 0.3))
	M.dline(pt, T, Vector3(2.45, -0.7, 0.85), Vector3(2.45, 0.7, 0.85), DARK, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(1.85, -0.7, 1.47), Vector3(1.85, 0.7, 1.47), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(1.6, s * 0.87, 1.2), Vector3(2.3, s * 0.87, 1.2), CYAN, Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(2.46, s * 0.72, 0.95), HOT, Vector3(1, 0, 0))                                          # lamps
		_ram(pt, T, Vector3(-0.2, s * 0.45, 0.95), Vector3(0.9, s * 0.45, 1.5), 0.08)                               # tipping rams
	var tub := M.part(S, 2)
	L.bx(tub, T, -2.3, 1.4, -1.0, 1.0, 1.0, 2.0, L.rp(STEEL_D), Vector3(-0.15, -0.18, -0.1))                     # tub, flared
	L.bx(tub, T, -2.1, 1.2, -0.85, 0.85, 1.75, 2.08, L.rp(OCHRE), Vector3(0.4, 0.35, 0.25))                      # load
	for i in 3:
		M.dpx(tub, T, Vector3(-1.4 + i * 0.9, -0.2 + i * 0.2, 2.1), AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		for i in 5:
			L.beam(tub, T, Vector3(-2.0 + i * 0.75, s * 1.02, 1.05), Vector3(-2.0 + i * 0.75, s * 1.14, 1.98), 0.08, 0.06, L.rp(MP))   # ribs
	L.bx(tub, T, 1.3, 1.6, -1.05, 1.05, 1.9, 2.35, L.rp(MP), Vector3(-0.1, 0.0, 0.0))                            # spill guard
	M.dline(tub, T, Vector3(1.45, -0.95, 2.37), Vector3(1.45, 0.95, 2.37), CYAN, Vector3(0, 0, 1))
	var arm := M.part(S, 3)
	_arm(arm, T, Vector3(1.9, -0.6, 1.5), Vector3(2.2, -0.9, 2.6), Vector3(3.3, -0.9, 2.2), Vector3(3.5, -0.9, 1.3), 0.2, STEEL)
	for s: float in [-1.0, 1.0]:
		M.prism(arm, T, [Vector3(3.5 + s * 0.05, -1.2, 1.3), Vector3(3.5 + s * 0.45, -1.2, 0.95), Vector3(3.5 + s * 0.1, -1.2, 0.6)], Vector3(0, 0.6, 0), L.rp(STEEL_D))


# ------------------------------------------------------------------ walkers
## Vault Spider. Draws on jumping robots, which store energy in a spring linkage and release it in one kick, and on
## jumping spiders. The hind pair of legs are the jump legs: twice the size of the others, folded tight, each with
## a coil pack. The front two pairs only walk and land. Low two-part body, eye cluster, twin guns under the chin.
static func vault_spider(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var hl := M.part(S, 1)                                                                                      # jump legs
		var hip := Vector3(-0.9, s * 0.7, 1.5)
		var knee := Vector3(-2.3, s * 1.5, 3.4)
		var hock := Vector3(-1.2, s * 1.9, 1.3)
		var foot := Vector3(-2.6, s * 2.2, 0.0)
		L.beam(hl, T, hip, knee, 0.5, 0.5, L.rp(MH))
		L.beam(hl, T, hip.lerp(knee, 0.2) + Vector3(0, s * 0.25, 0), hip.lerp(knee, 0.85) + Vector3(0, s * 0.25, 0), 0.3, 0.6, L.rp(MP))
		L.cylr(hl, T, knee.x, knee.z, knee.y - 0.3, knee.y + 0.3, 0.36, L.rp(MD), 8)
		L.beam(hl, T, knee, hock, 0.3, 0.3, L.rp(MX))
		for i in 5:                                                                                                 # coil pack
			M.dline(hl, T, knee.lerp(hock, 0.2 + i * 0.12) + Vector3(0, s * 0.17, 0.1), knee.lerp(hock, 0.2 + i * 0.12) + Vector3(0, s * 0.17, -0.1), CYAN, Vector3(0, s, 0))
		L.beam(hl, T, hock, foot + Vector3(0, 0, 0.1), 0.2, 0.2, L.rp(MD))
		L.bx(hl, T, foot.x - 0.4, foot.x + 0.3, foot.y - 0.22, foot.y + 0.22, 0.0, 0.16, L.rp(STEEL_D))
		for f: float in [0.5, 1.4]:                                                                                 # walking legs
			var wl := M.part(S, 1)
			var h2 := Vector3(f, s * 0.55, 1.4)
			var k2 := Vector3(f + 0.5, s * 1.4, 2.1)
			var f2 := Vector3(f + 0.9, s * 1.9, 0.0)
			L.beam(wl, T, h2, k2, 0.2, 0.2, L.rp(MH))
			L.beam(wl, T, k2, f2, 0.13, 0.13, L.rp(MD))
			L.cylr(wl, T, k2.x, k2.z, k2.y - 0.13, k2.y + 0.13, 0.16, L.rp(MP), 6)
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-1.9, V._ell(0.3, 1.5, 0.3, 8)], [-1.2, V._ell(0.75, 1.65, 0.6, 8)], [-0.4, V._ell(0.6, 1.55, 0.45, 8)]], L.rp(MX))      # abdomen
	M.loft(pt, T, [[-0.5, V._ell(0.55, 1.5, 0.4, 8)], [0.6, V._ell(0.8, 1.5, 0.5, 8)], [1.7, V._ell(0.6, 1.4, 0.38, 8)], [2.2, V._ell(0.3, 1.3, 0.22, 8)]], L.rp(MH))
	_vents(pt, T, -1.5, -0.8, -0.4, 0.4, 2.24, 4, CYAN)
	_eyes(pt, T, Vector3(2.15, 0.0, 1.5), 4, Vector3(0.6, 0, 1), 0.16)
	_eyes(pt, T, Vector3(2.3, 0.0, 1.32), 2, Vector3(1, 0, 0), 0.3)
	L.bx(pt, T, 0.0, 1.2, -0.5, 0.5, 1.85, 2.02, L.rp(MP), Vector3(0.2, 0.1, 0.05))
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T, 1.6, 3.0, 0.07, 1.05, L.rp(DARK), 5, {}, -1.0, s * 0.25)
		L.bx(pt, T, 1.3, 1.9, s * 0.25 - 0.13, s * 0.25 + 0.13, 0.92, 1.18, L.rp(MD))


## Mega Siege Walker. Draws on heavy cranes (outrigger legs spread wide, load hung low between them) and on crabs.
## The hull hangs below the level of the knees, so it stands steady when the gun fires. Each leg has an armoured
## thigh, a ram, and a three-claw foot that grips the ground. Twin long guns on a turning mount, a rack of
## missiles behind them, radiators down the spine.
static func mega_walker(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 2.6, s * 2.0, 3.6)
			var knee := Vector3(sf * 4.4, s * 3.9, 6.2)
			var ank := Vector3(sf * 5.3, s * 4.6, 1.2)
			L.cylr(lg, T, hip.x, hip.z, hip.y - 0.7, hip.y + 0.7, 0.85, L.rp(MD), 10)
			L.beam(lg, T, hip, knee, 1.25, 1.25, L.rp(MH))
			L.beam(lg, T, hip.lerp(knee, 0.1) + Vector3(0, s * 0.5, 0.5), hip.lerp(knee, 0.95) + Vector3(0, s * 0.5, 0.5), 0.5, 1.5, L.rp(MP))   # thigh armour
			_seam(lg, T, hip.lerp(knee, 0.5) + Vector3(0, s * 0.77, 0.2), hip.lerp(knee, 0.5) + Vector3(0, s * 0.77, 1.1), s)
			L.cylr(lg, T, knee.x, knee.z, knee.y - 0.75, knee.y + 0.75, 0.8, L.rp(MX), 10)
			M.dpx(lg, T, Vector3(knee.x, knee.y + s * 0.77, knee.z), CYAN, Vector3(0, s, 0))
			L.beam(lg, T, knee, ank, 0.9, 0.9, L.rp(MD))
			L.beam(lg, T, knee.lerp(ank, 0.15) + Vector3(sf * 0.4, 0, 0), knee.lerp(ank, 0.7) + Vector3(sf * 0.4, 0, 0), 0.4, 0.8, L.rp(MX))     # shin plate
			_ram(lg, T, hip.lerp(knee, 0.4) + Vector3(0, 0, -0.7), knee.lerp(ank, 0.35) + Vector3(-sf * 0.3, 0, 0), 0.18)
			L.cylz(lg, T, ank.x, ank.y, 0.5, 1.4, 0.65, L.rp(STEEL_D), 8)                                             # ankle
			L.cylz(lg, T, ank.x, ank.y, 0.0, 0.5, 1.0, L.rp(MD), 8)
			for i in 3:                                                                                               # claws
				var a := atan2(s, sf) + (i - 1) * 0.9
				L.beam(lg, T, Vector3(ank.x + cos(a) * 0.8, ank.y + sin(a) * 0.8, 0.45), Vector3(ank.x + cos(a) * 1.9, ank.y + sin(a) * 1.9, 0.0), 0.4, 0.3, L.rp(STEEL_D))
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-4.4, V._ell(1.2, 3.6, 0.8, 8)], [-2.5, V._ell(2.2, 3.5, 1.3, 8)], [1.5, V._ell(2.3, 3.5, 1.35, 8)], [3.6, V._ell(1.6, 3.3, 1.0, 8)], [4.8, V._ell(0.7, 3.0, 0.5, 8)]], L.rp(MH))
	L.bx(pt, T, -3.0, 2.0, -1.6, 1.6, 4.6, 5.0, L.rp(MX), Vector3(0.6, 0.4, 0.1))                                # deck
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-2.2, s * 2.25, 3.3), Vector3(1.6, s * 2.3, 3.3), Vector3(1.4, s * 2.2, 3.9), Vector3(-2.0, s * 2.15, 3.9)], CYAN, Vector3(0, s, 0.2))
		for i in 4:
			_seam(pt, T, Vector3(-2.0 + i * 1.2, s * 2.3, 2.9), Vector3(-2.0 + i * 1.2, s * 2.3, 4.2), s)
	_eyes(pt, T, Vector3(4.75, 0.0, 3.1), 5, Vector3(1, 0, 0), 0.22)
	L.bx(pt, T, 4.0, 4.9, -0.5, 0.5, 2.2, 2.6, L.rp(MD))                                                         # chin turret
	L.cylf(pt, T, 4.9, 5.9, 0.08, 2.4, L.rp(DARK), 5)
	for i in 5:                                                                                                   # spine radiators
		L.bx(pt, T, -4.2 + i * 0.35, -4.05 + i * 0.35, -0.9, 0.9, 4.3, 5.2, L.rp(STEEL_D))
		M.dline(pt, T, Vector3(-4.12 + i * 0.35, -0.85, 5.22), Vector3(-4.12 + i * 0.35, 0.85, 5.22), AMBER, Vector3(0, 0, 1))
	var tu := M.part(S, 3)
	L.cylz(tu, T, -0.3, 0.0, 5.0, 5.3, 1.6, L.rp(MD), 12)
	L.bx(tu, T, -2.0, 1.4, -1.45, 1.45, 5.3, 6.5, L.rp(MP), Vector3(0.8, 0.35, 0.3))
	L.bx(tu, T, -2.6, -1.8, -1.1, 1.1, 5.5, 6.3, L.rp(MX))                                                       # bustle
	for s: float in [-1.0, 1.0]:
		L.cylf(tu, T, 1.2, 3.6, 0.42, 5.9, L.rp(MX), 10, {}, -1.0, s * 0.6)
		L.cylf(tu, T, 3.6, 9.2, 0.26, 5.9, L.rp(DARK), 8, {}, -1.0, s * 0.6)
		L.cylf(tu, T, 5.6, 6.2, 0.34, 5.9, L.rp(STEEL_D), 8, {}, -1.0, s * 0.6)
		L.cylf(tu, T, 9.2, 10.0, 0.4, 5.9, L.rp(MD), 8, {}, -1.0, s * 0.6)
	L.bx(tu, T, 0.6, 1.5, -1.0, 1.0, 5.45, 6.35, L.rp(MD), Vector3(0.2, 0.0, 0.1))                               # mantlet
	var TM := M.sub(T, Vector3(-1.2, 0.0, 6.9), 0.0, 0.35)
	L.bx(tu, TM, -0.9, 0.9, -1.2, 1.2, -0.3, 0.3, L.rp(MX))                                                      # missile rack
	for i in 4:
		for j in 2:
			CM._fdisc(tu, TM, Vector3(0.91, -0.9 + i * 0.6, -0.14 + j * 0.28), 0.12, OCHRE, 6)
	L.rod(tu, T, Vector3(-2.2, 1.0, 6.3), Vector3(-2.2, 1.0, 8.0), 0.05, L.rp(STEEL), 4)
	CM._fdisc(tu, T, Vector3(-2.1, -0.9, 6.9), 0.45, MX, 10)


## Repair Bot. Draws on the dog-sized inspection robots that walk factory floors with an arm on their back. Four
## legs with the knees bent back, a flat body, one working arm at the front shoulder with a welding head, a tool
## and parts pack behind it, and a beacon so other machines steer round it.
static func repair_bot(S: Array, T: Dictionary) -> void:
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var hip := Vector3(sf * 0.45, s * 0.28, 0.75)
			var knee := Vector3(sf * 0.45 - 0.22, s * 0.32, 0.4)
			var foot := Vector3(sf * 0.45 + 0.05, s * 0.32, 0.0)
			L.cylr(lg, T, hip.x, hip.z, hip.y - 0.07, hip.y + 0.07, 0.11, L.rp(MD), 6)
			L.beam(lg, T, hip, knee, 0.11, 0.11, L.rp(OCHRE))
			L.beam(lg, T, knee, foot, 0.07, 0.07, L.rp(DARK))
			L.cylz(lg, T, foot.x, foot.y, 0.0, 0.06, 0.07, L.rp(DARK), 5)
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.6, 0.6, -0.22, 0.22, 0.65, 0.9, L.rp(OCHRE), Vector3(0.08, 0.04, 0.04))
	L.bx(pt, T, 0.55, 0.72, -0.18, 0.18, 0.62, 0.86, L.rp(DARK))                                                 # sensor face
	_eyes(pt, T, Vector3(0.73, 0.0, 0.76), 2, Vector3(1, 0, 0), 0.16)
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light lines
		M.dline(pt, T, Vector3(-0.5, s * 0.235, 0.8), Vector3(0.5, s * 0.235, 0.8), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(0.0, s * 0.16, 0.92), Vector3(0.5, s * 0.16, 0.92), CYAN, Vector3(0, 0, 1))
	L.bx(pt, T, -0.55, -0.05, -0.24, 0.24, 0.9, 1.12, L.rp(MX))                                                  # tool pack
	for i in 3:
		L.rod(pt, T, Vector3(-0.45 + i * 0.16, 0.25, 0.95), Vector3(-0.45 + i * 0.16, 0.25, 1.25), 0.02, L.rp(STEEL), 3)
	L.rod(pt, T, Vector3(-0.5, 0.0, 1.12), Vector3(-0.5, 0.0, 1.4), 0.02, L.rp(STEEL_D), 3)
	M.dpx(pt, T, Vector3(-0.5, 0.0, 1.42), AMBER, Vector3(0, 0, 1))
	var arm := M.part(S, 3)
	_arm(arm, T, Vector3(0.3, 0.0, 0.95), Vector3(0.25, 0.0, 1.5), Vector3(0.85, 0.0, 1.55), Vector3(1.15, 0.0, 1.05), 0.09)
	for k: float in [-0.06, 0.06]:
		L.rod(arm, T, Vector3(1.15, k, 1.05), Vector3(1.28, k * 1.6, 0.92), 0.018, L.rp(STEEL), 3)


## One cage drone. Draws on the ball-cage inspection drones that can bump into walls and pipework without harm:
## one lift fan inside three hoops, a tool stinger hanging below.
static func _cage_drone(S: Array, T: Dictionary, c: Vector3, r := 0.24) -> void:
	var pt := M.part(S, 3)
	L.cylz(pt, T, c.x, c.y, c.z - 0.07, c.z + 0.07, r * 0.5, L.rp(MP), 8)
	M.dpx(pt, T, c + Vector3(0, 0, -0.08), CYAN, Vector3(0, 0, -1))
	V._circle(pt, T, c + Vector3(0, 0, 0.06), r * 0.85, V.DISC, 10)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		M.dline(pt, T, c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, STEEL, Vector3.ZERO)
		M.dline(pt, T, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, OCHRE, Vector3.ZERO)
	L.rod(pt, T, c + Vector3(0.05, 0, -0.05), c + Vector3(0.16, 0, -r - 0.12), 0.02, L.rp(STEEL), 3)
	M.dpx(pt, T, c + Vector3(0.17, 0, -r - 0.14), HOT, Vector3(1, 0, 0))
	M.dpx(pt, T, c + Vector3(r * 0.45, 0, 0.0), EYE, Vector3(1, 0, 0))


## Maintenance Swarm (third design). Draws on the small wheeled carriers that launch drones from a rack of cells,
## and on ball-cage inspection drones. A six-wheeled tender carries a rack of six cells tilted up at the back; each
## cell holds and charges one cage drone. A small arm at the front swaps the drones' tools from a spares bin, and a
## mast carries the beacon they home on. Three drones are out working.
static func maint_swarm(S: Array, T: Dictionary) -> void:
	for f: float in [-0.62, 0.0, 0.62]:
		for s: float in [-1.0, 1.0]:
			L.wheel(S, T, f, s * 0.44, 0.2, 0.16)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.92, 0.92, -0.36, 0.36, 0.2, 0.5, L.rp(MH), Vector3(0.14, 0.04, 0.03))
	L.bx(pt, T, 0.6, 0.95, -0.3, 0.3, 0.5, 0.68, L.rp(MX), Vector3(0.14, 0.05, 0.04))                           # sensor prow
	_eyes(pt, T, Vector3(0.9, 0.0, 0.6), 3, Vector3(1, 0, 0.4), 0.16)
	L.bx(pt, T, 0.1, 0.55, 0.02, 0.32, 0.5, 0.66, L.rp(OCHRE))                                                   # spares bin
	for i in 3:
		M.dpx(pt, T, Vector3(0.2 + i * 0.12, 0.17, 0.67), STEEL if i != 1 else HOT, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		_ram(pt, T, Vector3(-0.2, s * 0.3, 0.5), Vector3(-0.1, s * 0.3, 0.86), 0.03)                               # rack props
	L.rod(pt, T, Vector3(-0.88, 0.3, 0.5), Vector3(-0.88, 0.3, 1.6), 0.02, L.rp(STEEL_D), 3)                     # homing mast
	M.dpx(pt, T, Vector3(-0.88, 0.3, 1.62), AMBER, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(-0.88, 0.2, 1.4), Vector3(-0.88, 0.4, 1.4), STEEL, Vector3.ZERO)
	var rk := M.part(S, 2)
	var TR := M.sub(T, Vector3(-0.42, 0.0, 0.86), 0.0, 0.62)
	L.bx(rk, TR, -0.42, 0.42, -0.44, 0.44, -0.26, 0.26, L.rp(MP))
	for i in 3:
		for j in 2:
			var c := Vector3(0.43, -0.29 + i * 0.29, -0.12 + j * 0.24)
			var full := (i + j) % 2 == 0
			CM._fdisc(rk, TR, c, 0.115, CYAN if full else DARK, 6)
			if full:
				CM._fdisc(rk, TR, c + Vector3(0.005, 0, 0), 0.06, MP, 6)
	M.dline(rk, TR, Vector3(-0.3, -0.45, 0.2), Vector3(0.3, -0.45, 0.2), AMBER, Vector3(0, -1, 0))
	M.dline(rk, TR, Vector3(-0.3, 0.45, 0.2), Vector3(0.3, 0.45, 0.2), AMBER, Vector3(0, 1, 0))
	var arm := M.part(S, 3)
	_arm(arm, T, Vector3(0.3, -0.2, 0.56), Vector3(0.32, -0.24, 0.98), Vector3(0.7, -0.2, 1.05), Vector3(0.95, -0.1, 0.82), 0.07)
	_cage_drone(S, T, Vector3(1.25, 0.6, 1.25))
	_cage_drone(S, T, Vector3(-0.5, -0.9, 2.0))
	_cage_drone(S, T, Vector3(0.75, -0.45, 2.45))


## Munitions Drone (third design). Draws on tracked resupply robots and on the ammunition vehicles that feed a gun
## over a conveyor arm. A low tracked sled carries three ammunition cassettes standing in a cradle, shell noses
## showing; a tower at the stern holds a conveyor boom that reaches forward over the nose and passes rounds one
## at a time to whatever it has parked beside.
static func munitions_drone(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -0.88, 0.82, 0.38, 0.2, 0.3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.92, 0.92, -0.3, 0.3, 0.24, 0.52, L.rp(MH), Vector3(0.2, 0.05, 0.03))
	L.bx(pt, T, 0.52, 0.94, -0.26, 0.26, 0.52, 0.68, L.rp(MX), Vector3(0.16, 0.04, 0.03))
	_eyes(pt, T, Vector3(0.9, 0.0, 0.6), 2, Vector3(1, 0, 0.4), 0.2)
	for i in 3:
		var f := -0.56 + i * 0.36
		L.bx(pt, T, f - 0.15, f + 0.15, -0.3, 0.3, 0.52, 1.04, L.rp(MX if i == 1 else OCHRE), Vector3(0.02, 0.02, 0.0))
		for j in 4:
			L.cylz(pt, T, f, -0.21 + j * 0.14, 1.04, 1.13, 0.055, L.rp(STEEL), 6, {}, 0.02)
			M.dpx(pt, T, Vector3(f, -0.21 + j * 0.14, 1.14), AMBER, Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(f - 0.12, s * 0.31, 0.62), Vector3(f + 0.12, s * 0.31, 0.94), AMBER if i != 1 else CYAN, Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.8, s * 0.34, 0.78), Vector3(0.42, s * 0.34, 0.78), 0.025, L.rp(STEEL), 4)          # cradle rails
		L.rod(pt, T, Vector3(0.42, s * 0.34, 0.78), Vector3(0.42, s * 0.34, 0.5), 0.025, L.rp(STEEL), 4)
	var bm := M.part(S, 2)
	var p0 := Vector3(-0.82, 0.0, 1.3)
	var p1 := Vector3(1.5, 0.0, 1.8)
	var d := (p1 - p0).normalized()
	L.bx(bm, T, -0.98, -0.74, -0.2, 0.2, 0.52, 1.36, L.rp(MD), Vector3(0.03, 0.03, 0.0))                         # tower
	L.cylr(bm, T, p0.x, p0.z, -0.24, 0.24, 0.12, L.rp(STEEL_D), 7)
	L.beam(bm, T, p0, p1, 0.34, 0.05, L.rp(DARK))                                                                 # conveyor belt
	for i in 9:
		var bq := p0.lerp(p1, (i + 0.5) / 9.0) + Vector3(0, 0, 0.03)
		M.dline(bm, T, bq + Vector3(0, -0.15, 0), bq + Vector3(0, 0.15, 0), STEEL_D, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.rod(bm, T, p0 + Vector3(0, s * 0.19, 0.07), p1 + Vector3(0, s * 0.19, 0.07), 0.03, L.rp(MP), 4)
		_ram(bm, T, Vector3(-0.74, s * 0.24, 0.9), p0.lerp(p1, 0.3) + Vector3(0, s * 0.16, -0.04), 0.03)
	for i in 3:
		var q := p0.lerp(p1, 0.28 + i * 0.26) + Vector3(0, 0, 0.11)
		L.rod(bm, T, q - d * 0.13, q + d * 0.13, 0.075, L.rp(OCHRE), 6)
		M.dpx(bm, T, q + d * 0.15, AMBER, d)
	L.beam(bm, T, p1, p1 + Vector3(0.28, 0.0, -0.42), 0.3, 0.06, L.rp(STEEL_D))                                   # drop chute
	for s: float in [-1.0, 1.0]:
		L.rod(bm, T, p1 + Vector3(0, s * 0.17, 0.05), p1 + Vector3(0.28, s * 0.17, -0.37), 0.025, L.rp(MP), 3)
	M.dpx(bm, T, p1 + Vector3(0.3, 0.0, -0.44), CYAN, Vector3(1, 0, -1))


## Breacher Crawler (third design). Draws on remote demolition robots: a short tracked base that plants four
## outriggers, and a three-part boom far bigger than the machine that carries it. Here the boom holds a shaped
## charge against the wall on stand-off legs, a hydraulic breaker sits beside it for what the charge leaves, a
## split blast shield covers the body, and four spare charges ride on the back deck.
static func breacher_crawler(S: Array, T: Dictionary) -> void:
	L.tracks(S, T, -0.8, 0.62, 0.42, 0.22, 0.34)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.84, 0.62, -0.38, 0.38, 0.28, 0.62, L.rp(MH), Vector3(0.1, 0.04, 0.04))
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(sf * 0.55, s * 0.42, 0.45), Vector3(sf * 0.95, s * 0.82, 0.08), 0.09, 0.09, L.rp(OCHRE))   # outriggers
			L.cylz(pt, T, sf * 0.97, s * 0.84, 0.0, 0.06, 0.11, L.rp(DARK), 6)
	L.bx(pt, T, -0.82, -0.32, -0.34, 0.34, 0.62, 0.7, L.rp(STEEL_D))                                             # charge rack
	for i in 2:
		for j in 2:
			L.cylz(pt, T, -0.69 + i * 0.25, -0.17 + j * 0.34, 0.7, 0.96, 0.11, L.rp(OCHRE), 8, {}, 0.04)
			M.dpx(pt, T, Vector3(-0.69 + i * 0.25, -0.17 + j * 0.34, 0.97), AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:                                                                                  # blast shield, split for the boom
		L.bx(pt, T, 0.64, 0.72, minf(s * 0.14, s * 0.6), maxf(s * 0.14, s * 0.6), 0.22, 1.1, L.rp(MP), Vector3(0.0, 0.0, 0.05))
		M.dline(pt, T, Vector3(0.73, s * 0.2, 0.95), Vector3(0.73, s * 0.52, 0.95), DARK, Vector3(1, 0, 0))        # view slit
		for i in 3:
			M.dline(pt, T, Vector3(0.73, s * (0.2 + i * 0.13), 0.26), Vector3(0.73, s * (0.28 + i * 0.13), 0.44), AMBER, Vector3(1, 0, 0))
	L.cylz(pt, T, -0.05, 0.0, 0.62, 0.76, 0.26, L.rp(MD), 10)                                                    # turntable
	L.rod(pt, T, Vector3(-0.3, -0.3, 0.62), Vector3(-0.3, -0.3, 1.25), 0.02, L.rp(STEEL_D), 3)                   # camera mast
	L.bx(pt, T, -0.36, -0.22, -0.36, -0.24, 1.25, 1.36, L.rp(MX))
	M.dpx(pt, T, Vector3(-0.21, -0.3, 1.31), EYE, Vector3(1, 0, 0))
	var bm := M.part(S, 2)
	var tip := Vector3(1.3, 0.0, 1.0)
	_arm(bm, T, Vector3(-0.05, 0.0, 0.8), Vector3(-0.35, 0.0, 1.6), Vector3(0.8, 0.0, 1.75), tip, 0.18, EYE)
	_ram(bm, T, Vector3(-0.3, 0.0, 1.72), Vector3(0.45, 0.0, 1.92), 0.04)
	L.bx(bm, T, 1.18, 1.36, -0.34, 0.2, 0.84, 1.16, L.rp(MD))                                                    # tool plate
	L.cylf(bm, T, 1.36, 1.66, 0.19, 1.0, L.rp(OCHRE), 10, {}, -1.0, -0.14)                                       # shaped charge
	CM._fdisc(bm, T, Vector3(1.665, -0.14, 1.0), 0.16, AMBER, 10)                                                # copper liner
	CM._fdisc(bm, T, Vector3(1.67, -0.14, 1.0), 0.07, DARK, 8)
	for i in 3:                                                                                                   # stand-off legs
		var a := TAU * i / 3.0 + 0.5
		L.rod(bm, T, Vector3(1.6, -0.14 + cos(a) * 0.19, 1.0 + sin(a) * 0.19), Vector3(1.95, -0.14 + cos(a) * 0.22, 1.0 + sin(a) * 0.22), 0.015, L.rp(STEEL), 3)
	L.ring(bm, T, 1.95, 1.0, 0.2, STEEL, 12, -0.14)
	L.bx(bm, T, 1.3, 1.6, 0.08, 0.22, 0.9, 1.1, L.rp(STEEL_D))                                                   # breaker body
	L.rod(bm, T, Vector3(1.6, 0.15, 1.0), Vector3(2.0, 0.15, 1.0), 0.03, L.rp(STEEL), 4)                         # chisel


## Captain Node (third design): the Machines' field commander, built as their best fighter. Draws on heavy armoured
## infantry concept work in general (plated shoulders, a helmet with one slit) and on real plate armour (gorget,
## tassets, greaves). A two-legged armoured frame half as tall again as a soldier, with a man's proportions: long
## plated legs, a narrow waist, a deep chest plate with a lit chevron, a raised collar round a wedge helmet with a
## single red eye slit (no crest: owner, 2026-12-03), layered shoulder plates (the left one larger, with rank bars), a
## mantle of hanging armour slats down the back, a twin-rail rifle in the right hand, a forearm shield on the
## left. Nothing stands above the helmet: no crest and no aerials (owner, 2026-12-03).
static func captain(S: Array, T: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var fwd := -0.14 * s
		var hip := Vector3(0.0, s * 0.17, 1.55)
		var knee := Vector3(0.1 + fwd, s * 0.2, 0.86)
		var ank := Vector3(-0.03 + fwd, s * 0.21, 0.16)
		L.beam(lg, T, hip, knee, 0.24, 0.24, L.rp(MH))                                                             # thigh
		L.beam(lg, T, hip.lerp(knee, 0.1) + Vector3(0.1, s * 0.03, 0), hip.lerp(knee, 0.92) + Vector3(0.1, s * 0.03, 0), 0.2, 0.18, L.rp(MP))
		L.cylr(lg, T, knee.x + 0.06, knee.z, knee.y - 0.12, knee.y + 0.12, 0.12, L.rp(STEEL_D), 7)                 # knee cap
		L.beam(lg, T, knee, ank, 0.18, 0.19, L.rp(MD))                                                             # shin
		L.beam(lg, T, knee + Vector3(0.09, 0, -0.1), ank + Vector3(0.09, 0, 0.1), 0.22, 0.12, L.rp(MP))            # greave
		L.bx(lg, T, ank.x - 0.14, ank.x + 0.3, ank.y - 0.12, ank.y + 0.12, 0.0, 0.18, L.rp(MD), Vector3(0.12, 0.03, 0.05))    # boot
		L.bx(lg, T, -0.13, 0.15, minf(s * 0.26, s * 0.36), maxf(s * 0.26, s * 0.36), 1.25, 1.66, L.rp(MX), Vector3(0.03, 0.0, 0.0))   # tasset
		M.dline(lg, T, Vector3(-0.1, s * 0.37, 1.31), Vector3(0.12, s * 0.37, 1.31), AMBER, Vector3(0, s, 0))
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-0.2, V._ell(0.21, 1.62, 0.12, 6)], [0.0, V._ell(0.26, 1.62, 0.14, 6)], [0.18, V._ell(0.2, 1.62, 0.11, 6)]], L.rp(MD))   # pelvis
	L.bx(pt, T, -0.15, 0.17, -0.19, 0.19, 1.7, 2.02, L.rp(STEEL_D), Vector3(0.02, 0.02, 0.0))                    # waist
	for i in 3:
		M.dline(pt, T, Vector3(0.18, -0.16, 1.76 + i * 0.08), Vector3(0.18, 0.16, 1.76 + i * 0.08), DARK, Vector3(1, 0, 0))
	L.bx(pt, T, -0.25, 0.27, -0.37, 0.37, 1.98, 2.5, L.rp(MH), Vector3(0.05, 0.07, 0.06))                        # chest
	L.bx(pt, T, 0.25, 0.34, -0.29, 0.29, 2.08, 2.44, L.rp(MP), Vector3(0.0, 0.08, 0.03))                         # chest plate
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(0.35, 0.0, 2.14), Vector3(0.35, s * 0.22, 2.34), CYAN, Vector3(1, 0, 0))            # lit chevron
		M.dline(pt, T, Vector3(0.35, 0.0, 2.2), Vector3(0.35, s * 0.16, 2.36), CYAN, Vector3(1, 0, 0))
		L.bx(pt, T, -0.18, 0.12, minf(s * 0.16, s * 0.24), maxf(s * 0.16, s * 0.24), 2.48, 2.68, L.rp(MX), Vector3(0.04, 0.0, 0.0))   # collar
	L.bx(pt, T, -0.25, -0.16, -0.24, 0.24, 2.48, 2.74, L.rp(MX))
	L.bx(pt, T, -0.13, 0.2, -0.15, 0.15, 2.54, 2.9, L.rp(MD), Vector3(0.07, 0.03, 0.03))                         # helmet
	L.bx(pt, T, 0.17, 0.28, -0.13, 0.13, 2.56, 2.82, L.rp(STEEL_D), Vector3(0.05, 0.02, 0.0))                    # face plate
	M.dline(pt, T, Vector3(0.285, -0.12, 2.75), Vector3(0.285, 0.12, 2.75), EYE, Vector3(1, 0, 0))               # eye slit
	M.dline(pt, T, Vector3(0.285, -0.12, 2.73), Vector3(0.285, 0.12, 2.73), EYE, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:                                                                                  # shoulder plates, left one larger
		var big := 0.08 if s > 0.0 else 0.0
		L.bx(pt, T, -0.26 - big, 0.26 + big, minf(s * 0.34, s * (0.66 + big)), maxf(s * 0.34, s * (0.66 + big)), 2.36, 2.6, L.rp(MP), Vector3(0.09, 0.08, 0.06))
		L.bx(pt, T, -0.19 - big, 0.19 + big, minf(s * 0.38, s * (0.6 + big)), maxf(s * 0.38, s * (0.6 + big)), 2.6, 2.7, L.rp(MX), Vector3(0.07, 0.07, 0.04))
		L.bx(pt, T, -0.22, 0.22, minf(s * 0.52, s * (0.72 + big)), maxf(s * 0.52, s * (0.72 + big)), 2.2, 2.36, L.rp(MX), Vector3(0.05, 0.0, 0.0))
	for i in 3:                                                                                                   # rank bars
		M.dline(pt, T, Vector3(-0.15 + i * 0.14, 0.44, 2.71), Vector3(-0.15 + i * 0.14, 0.64, 2.71), AMBER, Vector3(0, 0, 1))
	L.bx(pt, T, -0.46, -0.25, -0.25, 0.25, 2.02, 2.56, L.rp(MX), Vector3(0.04, 0.04, 0.04))                      # power pack
	M.dline(pt, T, Vector3(-0.47, -0.15, 2.3), Vector3(-0.47, 0.15, 2.3), CYAN, Vector3(-1, 0, 0))
	for i in 6:                                                                                                   # mantle of armour slats
		var y0 := -0.38 + i * 0.127
		var drop := 1.1 if i < 2 else 0.85 + i * 0.02
		M.dpoly(pt, T, [Vector3(-0.47, y0, 2.04), Vector3(-0.47, y0 + 0.12, 2.04), Vector3(-0.68, y0 * 1.3 + 0.14, 2.04 - drop), Vector3(-0.68, y0 * 1.3, 2.04 - drop)],
			MD if i % 2 == 0 else MH, Vector3(-1, 0, 0.25))
		M.dline(pt, T, Vector3(-0.68, y0 * 1.3, 2.04 - drop), Vector3(-0.68, y0 * 1.3 + 0.14, 2.04 - drop), STEEL, Vector3(-1, 0, 0.25))
	var arm := M.part(S, 3)
	var rs := Vector3(0.0, -0.5, 2.42)                                                                            # right arm: rifle
	var re := Vector3(0.08, -0.56, 1.98)
	var rh := Vector3(0.46, -0.52, 1.92)
	L.beam(arm, T, rs, re, 0.18, 0.18, L.rp(MH))
	L.cylr(arm, T, re.x, re.z, re.y - 0.09, re.y + 0.09, 0.09, L.rp(MD), 6)
	L.beam(arm, T, re, rh, 0.16, 0.16, L.rp(MP))
	L.bx(arm, T, 0.4, 0.58, -0.61, -0.43, 1.82, 2.0, L.rp(MD))                                                    # fist
	L.bx(arm, T, 0.2, 1.0, -0.58, -0.46, 1.98, 2.16, L.rp(MX), Vector3(0.05, 0.0, 0.03))                          # rifle body
	L.bx(arm, T, -0.15, 0.2, -0.57, -0.47, 2.02, 2.14, L.rp(MD), Vector3(0.0, 0.0, 0.04))                         # stock
	L.bx(arm, T, 0.6, 0.76, -0.57, -0.47, 1.74, 1.98, L.rp(STEEL_D))                                              # power cell
	L.bx(arm, T, 1.0, 1.85, -0.56, -0.48, 2.11, 2.15, L.rp(DARK))                                                 # upper rail
	L.bx(arm, T, 1.0, 1.85, -0.56, -0.48, 1.99, 2.03, L.rp(DARK))                                                 # lower rail
	M.dline(arm, T, Vector3(1.03, -0.57, 2.07), Vector3(1.83, -0.57, 2.07), CYAN, Vector3(0, -1, 0))
	M.dline(arm, T, Vector3(1.03, -0.47, 2.07), Vector3(1.83, -0.47, 2.07), CYAN, Vector3(0, 1, 0))
	M.dpx(arm, T, Vector3(1.86, -0.52, 2.07), HOT, Vector3(1, 0, 0))
	L.bx(arm, T, 0.4, 0.68, -0.55, -0.49, 2.16, 2.23, L.rp(STEEL_D))                                              # sight
	M.dpx(arm, T, Vector3(0.69, -0.52, 2.2), EYE, Vector3(1, 0, 0))
	var ls := Vector3(0.0, 0.52, 2.42)                                                                            # left arm: shield
	var le := Vector3(0.1, 0.6, 1.96)
	var lh := Vector3(0.48, 0.55, 2.06)
	L.beam(arm, T, ls, le, 0.18, 0.18, L.rp(MH))
	L.cylr(arm, T, le.x, le.z, le.y - 0.09, le.y + 0.09, 0.09, L.rp(MD), 6)
	L.beam(arm, T, le, lh, 0.16, 0.16, L.rp(MP))
	L.bx(arm, T, 0.42, 0.6, 0.46, 0.64, 1.98, 2.16, L.rp(MD))                                                     # fist
	M.prism(arm, T, [Vector3(0.0, 0.66, 2.44), Vector3(0.74, 0.66, 2.36), Vector3(0.82, 0.66, 1.84), Vector3(0.44, 0.66, 1.44), Vector3(0.04, 0.66, 1.84)], Vector3(0, 0.06, 0), L.rp(MP))   # forearm shield
	for k: float in [0.0, 0.1]:
		M.dline(arm, T, Vector3(0.15, 0.73, 2.18 - k), Vector3(0.44, 0.73, 1.93 - k), AMBER, Vector3(0, 1, 0))
		M.dline(arm, T, Vector3(0.44, 0.73, 1.93 - k), Vector3(0.73, 0.73, 2.18 - k), AMBER, Vector3(0, 1, 0))


# ------------------------------------------------------------------ hover and air
## Arc Skimmer. Draws on tuning forks and on fast catamaran hulls. The hull is one manta-shaped plate that splits
## into two long tines at the nose; the arc that is its weapon jumps the gap between them, so the whole vehicle is
## the gun. Four lift rings glow underneath, two thrust fins stand at the back, and the brain sits in a low dome
## where the tines join.
static func arc_skimmer(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1)
	var z := 1.0
	M.prism(pt, T, [Vector3(0.6, 0.0, z + 0.25), Vector3(-0.6, -1.9, z), Vector3(-2.6, -1.3, z + 0.05), Vector3(-2.9, 0.0, z + 0.2), Vector3(-2.6, 1.3, z + 0.05), Vector3(-0.6, 1.9, z)],
		Vector3(0, 0, -0.45), L.rp(MH))
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-0.6, s * 1.9, z), Vector3(0.4, s * 0.55, z + 0.2), Vector3(3.9, s * 0.75, z + 0.05), Vector3(3.6, s * 1.15, z)], Vector3(0, 0, -0.4), L.rp(MX))   # tines
		M.dline(pt, T, Vector3(0.6, s * 0.62, z + 0.2), Vector3(3.8, s * 0.76, z + 0.07), CYAN, Vector3(0, -s, 1))
		for f: float in [-1.6, 2.2]:
			V._circle(pt, T, Vector3(f, s * (1.0 if f < 0 else 0.95), z - 0.47), 0.42, CYAN, 10)                      # lift rings
		for i in 4:                                                                                                 # emitter studs
			M.dpx(pt, T, Vector3(1.4 + i * 0.7, s * (0.66 + i * 0.03), z - 0.1), VIOLET, Vector3(0, -s, 0))
		M.prism(pt, T, [Vector3(-1.9, s * 1.0, z + 0.1), Vector3(-2.9, s * 1.15, z + 0.1), Vector3(-3.3, s * 1.25, z + 1.2), Vector3(-2.7, s * 1.15, z + 1.2)], Vector3(0, s * 0.08, 0), L.rp(MP))   # thrust fins
		M.dpx(pt, T, Vector3(-3.0, s * 1.2, z + 0.3), HOT, Vector3(-1, 0, 0))
		_seam(pt, T, Vector3(-2.4, s * 1.35, z - 0.2), Vector3(-0.8, s * 1.85, z - 0.2), s)
	# the arc between the tines
	var pa := Vector3(3.4, -0.72, z - 0.1)
	for i in 6:
		var pb := Vector3(3.4 - (i % 2) * 0.35 - 0.1, -0.72 + (i + 1) * 0.24, z - 0.1 + (0.18 if i % 2 == 0 else -0.12))
		M.dline(pt, T, pa, pb, HOT if i % 2 == 0 else CYAN, Vector3(0, 0, 1))
		pa = pb
	var dm := M.part(S, 2)
	L.cylz(dm, T, -0.6, 0.0, z + 0.2, z + 0.6, 0.75, L.rp(MP), 10, {}, 0.45)
	_eyes(dm, T, Vector3(-0.05, 0.0, z + 0.45), 3, Vector3(1, 0, 0.6), 0.2)
	_vents(dm, T, -2.3, -1.5, -0.6, 0.6, z + 0.22, 4)
	L.rod(dm, T, Vector3(-1.2, 0.0, z + 0.5), Vector3(-1.9, 0.0, z + 1.6), 0.025, L.rp(STEEL), 3)


## One interceptor: a short body with four fins in a cross, a seeker eye, twin engines.
static func _dart(S: Array, T: Dictionary, at: Vector3, roll := 0.0) -> void:
	var pt := M.part(S, 2)
	var T2 := M.sub(T, at, 0.0, 0.0, roll)
	M.loft(pt, T2, [[-1.1, V._ell(0.2, 0.0, 0.2, 8)], [-0.4, V._ell(0.27, 0.0, 0.27, 8)], [0.7, V._ell(0.25, 0.0, 0.25, 8)], [1.3, V._ell(0.12, 0.0, 0.12, 8)], [1.55, V._ell(0.03, 0.0, 0.03, 8)]], L.rp(MP))
	L.cylf(pt, T2, 0.55, 0.75, 0.27, 0.0, L.rp(DARK), 8)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		var d := Vector3(0, cos(a), sin(a))
		var n := Vector3(0, -sin(a), cos(a)) * 0.03
		M.prism(pt, T2, [Vector3(0.1, 0, 0) + d * 0.2, Vector3(-1.2, 0, 0) + d * 0.2, Vector3(-1.45, 0, 0) + d * 1.05, Vector3(-0.9, 0, 0) + d * 1.05], n, L.rp(MH))
		M.dpx(pt, T2, Vector3(-1.2, 0, 0) + d * 1.05, CYAN, d)
		M.prism(pt, T2, [Vector3(1.0, 0, 0) + d * 0.18, Vector3(0.7, 0, 0) + d * 0.2, Vector3(0.65, 0, 0) + d * 0.45], n, L.rp(MX))     # nose vanes
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T2, -1.3, -0.9, 0.11, 0.0, L.rp(DARK), 6, {}, -1.0, s * 0.13)
		M.dpx(pt, T2, Vector3(-1.32, s * 0.13, 0.0), HOT, Vector3(-1, 0, 0))
	M.dpx(pt, T2, Vector3(1.56, 0.0, 0.0), EYE, Vector3(1, 0, 0))


## Interceptor Swarm. Draws on the jet-powered interceptors built to run down drones: a body no bigger than it needs
## to be, four fins in a cross so it can turn hard in any direction, a seeker in the nose. Three fly as one unit,
## the leader ahead and above.
static func interceptor_swarm(S: Array, T: Dictionary) -> void:
	_dart(S, T, Vector3(1.7, 0.0, 0.5))
	_dart(S, T, Vector3(-1.3, -2.0, 0.0), 0.3)
	_dart(S, T, Vector3(-1.3, 2.0, 0.0), -0.3)


