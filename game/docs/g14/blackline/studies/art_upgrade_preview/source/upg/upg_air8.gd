extends RefCounted
## REBUILD12 lane rb_air8 (docs/g12/REBUILD12_CONTRACT.md): five aircraft rebuilt as metre-scale models.
## x forward, y right, z up, ground at z = 0. Pose keys: see the contract and tools/art/g12_roster.gd::_plan
## (air units: rot, move, bpitch, broll, blift, t, sway, rec, flash, smoke, fire, scan, ld) plus the state keys
## landed, bay, damaged, spin / spin_only / spin_off, and this lane's own: bank (-1 left .. 1 right), sling, hook,
## drop, dive, trail, work, gait (the maintenance drone's hover drift).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

const TEAMG := Color8(152, 152, 152)
const DARK := Color8(30, 33, 36)
const STEEL_D := Color8(78, 80, 78)
const STEEL := Color8(126, 126, 118)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const OCHRE := Color8(168, 138, 70)
const LENS := Color8(120, 214, 176)
const SOOT := Color(0.09, 0.08, 0.07, 0.85)
const HOLE := Color8(12, 12, 12)
const BLADE_C := Color(0.12, 0.13, 0.13)

# Hind-type transport gunship: light grey (sampled 131,139,143 / 162,170,174) with dark smoke-glass canopy.
const TG_SKIN := Color8(104, 112, 102)
const TG_DARK := Color8(74, 80, 78)
const TG_GLASS := Color8(50, 82, 98)
# CONDUCTOR: the same Human A grey, a little darker on the radar disc.
const CD_SKIN := Color8(104, 112, 102)
const CD_DARK := Color8(74, 80, 78)
const CD_GLASS := Color8(50, 82, 98)
# Vanta B: olive-sand / khaki-brown (sampled 100,91,75 / 122,110,87 / 69,64,54), blue canopy.
const VB_SKIN := Color8(104, 112, 102)
const VB_DARK := Color8(74, 80, 78)
const VB_LIGHT := Color8(118, 124, 114)
const VB_GLASS := Color8(50, 82, 98)
const VB_PAD := Color8(196, 170, 120)
# Strike drone: dark olive carbon (sampled 22,25,22 / 74,77,69 / 95,103,85).
const SD_BODY := Color8(70, 76, 64)
const SD_CARB := Color8(32, 35, 32)
const SD_FIN := Color8(97, 102, 99)
const SD_GUARD := Color8(168, 170, 160)
# Maintenance drone: dark grey shell, light cap, cyan duct light, green repair cross.
const MD_SHELL := Color8(64, 68, 72)
const MD_DARK := Color8(30, 33, 36)
const MD_CAP := Color8(178, 178, 178)
const MD_CYAN := Color8(86, 222, 216)
const MD_GREEN := Color8(90, 214, 96)

## Flying height of the body in metres (the old pictures draw the aircraft about on the pivot; the runtime adds the
## altitude), so the model sits where the old picture sat.
const ALT := {"tg": 0.4, "cd": 0.4, "vb": 0.0, "sd": 0.25, "md": 0.0}

const UNITS := {
	"a_transport_gunship": {"fn": "transport_gunship", "kind": "heli", "weapon": "mg", "muzzle": Vector3(4.55, 0.0, 0.52), "rec_m": 0.08, "own_fx": true,
		"kick12": 0.03, "scale": 0.56,
		"spin": {"part": "rotor", "blades": 5, "n": 8, "hz": {"idle": 18.0, "move": 20.0, "work": 18.0}, "ramp_s": 2.5, "skip": ["landed", "parked", "unload"]},
		"refs": [
			"Mil Mi-24 / Mi-35 Hind: five-blade main rotor, three-blade tail rotor on the port side, stepped tandem bubble canopies, stub wings with three stations a side, 8-troop cabin with split upper/lower side doors, retractable tricycle gear - https://en.wikipedia.com/wiki/Mi-24 , https://man.fas.org/dod-101/sys/ac/row/mi-24.htm , https://acr.mo.gov.cz/scripts/detail.php?id=6298"],
		"scale_note": "Drawn at 0.56 of true size: a Mi-24-class transport gunship is 17.5 m long (171 px) and its 17.3 m rotor would not fit the old 105x83 cell.",
		"frames": {"idle_b": {"rot": 0.5, "t": 0.5}, "sling": {"sling": 1.0, "rot": 0.25},
			"sling_b": {"sling": 1.0, "sway": 1.0, "move": 1.0, "rot": 0.75},
			"sling_hook": {"hook": 1.0, "rot": 0.5}, "unload": {"landed": 1.0, "bay": 1.0}}},
	"cn_vanta_b": {"fn": "vanta_b", "kind": "fan", "weapon": "ac", "muzzle": Vector3(8.0, 0.0, 0.55), "rec_m": 0.3, "own_fx": true, "kick12": 0.08,
		"scale": 0.93,
		"spin": {"part": "fan", "blades": 7, "n": 8, "hz": {"idle": 16.0, "move": 18.0, "work": 16.0}, "ramp_s": 2.0, "skip": ["landed"]},
		"refs": [
			"Bell X-22A: four tilting ducted fans, two at mid-body and two at the tail, nacelles tilt forward for transition - https://en.wikipedia.org/wiki/Bell_X-22 , https://aerospaceweb.org/aircraft/research/x22/",
			"Game definition AIRV7 (content/g7/defs_g7_vanta.json): 14 m faceted rotorless attack craft, four ducted lift/vector fans, 2 crew in tandem, 30 mm chin cannon; Human B olive-sand finish"],
		"scale_note": "HELI12 (G12 close-out 2026-12-06, owner pick): drawn at 0.93 so it fits the 15 x 7 m roof deck of its Sentinel barracks (was 16.0 m across landed, now about 14.9 m); same scale as cn_vanta_a in tools/art/g7_vanta.gd.",
		"frames": {"idle_b": {"rot": 0.5, "t": 0.5}}},
	"a_g71_conductor": {"cell": "auto", "fn": "conductor", "kind": "heli", "weapon": "ac", "muzzle": Vector3(4.3, 0.0, 0.42), "rec_m": 0.1, "own_fx": true, "kick12": 0.06,
		"scale": 0.6,
		"spin": {"part": "rotor", "blades": 4, "n": 8, "hz": {"idle": 18.0, "move": 20.0, "work": 18.0}, "ramp_s": 2.5, "skip": ["landed", "parked"]},
		"refs": [
			"Boeing AH-64E Apache Guardian / Longbow: four-blade main rotor, four-blade tail rotor, AN/APG-78 Longbow radar above the rotor, M230 chin gun, stub wings, fixed tail-wheel gear - https://www.army.mil/article/137579/ah_64e_apache_attack_helicopter , https://armyrecognition.com/military-products/air/helicopters/attack-helicopters/ah-64e-apache-guardian , https://www.army.mod.uk/learn-and-explore/equipment/aircraft/ah-64e-apache-attack-helicopter",
			"Game definition (content/g71/defs_g71_fires.json): command gunship, chin rotary railgun, side cannon, missile cells, laser CIWS, flares; old fitting RADAR DISC ABOVE THE ROTOR, AERIAL FARM"],
		"scale_note": "Drawn at 0.6 of true size: an AH-64-class gunship is 17.7 m long (173 px) with a 14.6 m rotor. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 97x79 cell cut the rotor disc by up to 18 px on one facing; the cell is now sized to the aircraft.",
		"frames": {"idle_b": {"rot": 0.5, "t": 0.5}}},
	"g7_a_strike_drone": {"fn": "strike_drone", "kind": "quad", "weapon": "none",
		"spin": {"part": "rotor", "blades": 2, "n": 8, "hz": {"idle": 20.0, "move": 22.0, "work": 20.0}, "ramp_s": 0.5, "skip": []},
		"refs": [
			"SkyFall Vampire heavy bomber multirotor: carbon arm frame, underslung release carrying several grenades dropped one per pass - https://mod.gov.ua/en/news/the-vampire-a-drone-that-terrifies-enemies-and-assists-ukrainians , https://euromaidanpress.com/2026/02/13/bomber-drones/",
			"Game definition (content/g7/defs_g7_drones.json): strike_drop drone, 4 grenade drops; old fitting TWIN TAIL FINS, UNDERSLUNG MUNITION"],
		"scale_note": "",
		"frames": {"release": {"drop": 0.35, "rot": 0.5, "move": 1.0}, "dive": {"move": 1.0, "rot": 0.25},
			"trail": {"drop": 1.0, "bay": 1.0, "rot": 0.75}}},
	"a_g71_maint_drone": {"cell": "auto", "fn": "maint_drone", "kind": "quad", "weapon": "beam", "muzzle": Vector3(1.35, 0.0, 0.1), "own_fx": true, "kick12": 0.02,
		"spin": {"part": "rotor", "blades": 2, "n": 8, "hz": {"idle": 20.0, "move": 22.0, "work": 20.0}, "ramp_s": 0.5, "skip": []},
		"refs": [
			"PRODRONE PD6B-AW-ARM: multirotor carrying two 5-axis robotic arms that grasp and carry - https://newatlas.com/prodrone-armed-drone/45351 , https://dronelife.com/2016/09/08/interdrone-update-prodrone-announces-drones-with-enhanced-capabilities-to-address-industrial-use/",
			"Game definition (content/g71/defs_g71_defences.json): turret maintenance drone (repairs / revives turrets); old picture: dome core with cyan band, four raised rotor pods, green repair cross"],
		"scale_note": "True size (a 1.5 m quadcopter). Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 54x46 cell cut the work frames by 2 px; the cell is now sized to the drone.",
		"frames": {"work": {"work": 1.0, "t": 0.5, "rot": 0.5}, "walk_a": {"move": 1.0, "rot": 0.25}, "walk_b": {"move": 1.0, "rot": 0.75},
			"fire": {"work": 1.0, "rot": 0.4}, "recoil": {"work": 0.6, "rot": 0.6}}},
}


# ------------------------------------------------------------------ shared helpers
static func _f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))


## Rotor phase 0..1 of one blade period: the spin layer's `spin`, else the body picture's `rot`.
static func _ph(a: Dictionary) -> float:
	return _f(a, "spin") if a.has("spin") else _f(a, "rot")


static func _so(a: Dictionary) -> bool:
	return bool(a.get("spin_only", false))


## Body pose: flying height (none when landed) and the hover drift the model makes itself (bpitch / broll / blift).
## The pipeline applies lift, pitch, roll and yaw to the whole model; they are not read here.
static func _bt(T: Dictionary, a: Dictionary, alt: float, c: Vector3) -> Dictionary:
	var ld := _f(a, "landed")
	var lift := (alt + _f(a, "blift")) * (1.0 - ld)
	var pitch := -_f(a, "bpitch")
	var roll := _f(a, "broll")
	if lift == 0.0 and pitch == 0.0 and roll == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, lift), 0.0, pitch, roll), -c)


static func _ell(rw: float, zc: float, rh: float, n := 10) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n:
		var t := TAU * (i + 0.5) / n
		o.append(Vector2(cos(t) * rw, zc + sin(t) * rh))
	return o


## Faceted (six-sided) hull section: chines at 0.2 h, flat top and flat belly.
static func _hex(w: float, zc: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(w, zc + 0.15 * h), Vector2(0.55 * w, zc + h), Vector2(-0.55 * w, zc + h), Vector2(-w, zc + 0.15 * h),
		Vector2(-0.62 * w, zc - h), Vector2(0.62 * w, zc - h)])


static func _disc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 12, team := false) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r)
	M.dpoly(pt, T, pts, col, Vector3(0, 0, 1), team)


static func _ringz(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 16) -> void:
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		M.dline(pt, T, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, col, Vector3(cos(a0), sin(a0), 0.3))


## Main rotor: in flight the turning disc with blurred blades; landed the blades stand still and droop.
static func _main_rotor(pt: Dictionary, T: Dictionary, c: Vector3, r: float, nb: int, base: float, a: Dictionary, col := BLADE_C) -> void:
	var ang := base + _ph(a) * TAU / nb
	if _f(a, "landed") > 0.5 and not a.has("spin"):
		for i in nb:
			var t := base + TAU * i / nb
			var d := Vector3(cos(t), sin(t), 0)
			var w := Vector3(-sin(t), cos(t), 0) * 0.13
			var tip := c + d * r - Vector3(0, 0, 0.22)
			M.dpoly(pt, T, [c + d * 0.3 + w, tip + w, tip - w, c + d * 0.3 - w], Color(col.r, col.g, col.b, 1.0), Vector3(0, 0, 1))
			M.dline(pt, T, tip + w, tip - w, Color8(200, 190, 80), Vector3(0, 0, 1))   # painted tip
		return
	RV._spin12(pt, T, c, Vector3(1, 0, 0), Vector3(0, 1, 0), r, ang, nb, Vector3(0, 0, 1), col)


## Tail rotor in the x-z plane at c, on side s (-1 port, 1 starboard): faster than the main rotor.
static func _tail_rotor(pt: Dictionary, T: Dictionary, c: Vector3, r: float, nb: int, s: float, a: Dictionary) -> void:
	if _f(a, "landed") > 0.5 and not a.has("spin"):
		for i in nb:
			var t := 0.5 + TAU * i / nb
			M.dline(pt, T, c, c + Vector3(cos(t), 0, sin(t)) * r, Color(BLADE_C.r, BLADE_C.g, BLADE_C.b, 1.0), Vector3(0, s, 0))
		return
	RV._spin12(pt, T, c, Vector3(1, 0, 0), Vector3(0, 0, 1), r, 0.5 + _ph(a) * 3.0 * TAU / nb, nb, Vector3(0, s, 0))


## Battle damage: soot scorches and shot holes at the given (point, outward normal) spots, smoke from an exhaust.
static func _damage(pt: Dictionary, T: Dictionary, a: Dictionary, spots: Array, smoke_at: Vector3, sc := 1.0) -> void:
	var d := _f(a, "damaged")
	if d <= 0.0:
		return
	for i in spots.size():
		var e: Array = spots[i]
		var p: Vector3 = e[0]
		var n: Vector3 = (e[1] as Vector3).normalized()
		var u := n.cross(Vector3(0, 0, 1))
		if u.length() < 0.1:
			u = Vector3(1, 0, 0)
		u = u.normalized()
		var v := n.cross(u).normalized()
		var r := 0.35 * sc * d
		M.dpoly(pt, T, [p + u * r + n * 0.02, p + v * r * 0.7 + n * 0.02, p - u * r * 0.8 + n * 0.02, p - v * r * 0.6 + n * 0.02], SOOT, n)
		M.dpx(pt, T, p + n * 0.03 + u * 0.08 * sc, HOLE, n)
		M.dpx(pt, T, p + n * 0.03 - v * 0.1 * sc, HOLE, n)
	for j in 3:
		RV._puff(pt, T, smoke_at + Vector3(-0.35 * j * sc, 0, 0.25 * j * sc), clampf(0.25 + 0.3 * j, 0.0, 1.0), sc * 1.6)


## Hi-def pass (a.hk == 2): the @2x sheet gets panel lines, rivet rows, glazing frames, grilles, staining and
## stencils that a 1x pixel cannot carry.
static func _hd(a: Dictionary) -> bool:
	return _f(a, "hk") >= 2.0


static func _dots(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, p0.lerp(p1, (float(i) + 0.5) / float(n)), col, nl)


## A rectangular access panel outline on a side face (corners p, p + u, p + u + v, p + v).
static func _panel(pt: Dictionary, T: Dictionary, p: Vector3, u: Vector3, v: Vector3, col: Color, nl: Vector3) -> void:
	M.dline(pt, T, p, p + u, col, nl)
	M.dline(pt, T, p + u, p + u + v, col, nl)
	M.dline(pt, T, p + u + v, p + v, col, nl)
	M.dline(pt, T, p + v, p, col, nl)


## Louvred grille: n slats across the face from p along u, each slat v long.
static func _grille(pt: Dictionary, T: Dictionary, p: Vector3, u: Vector3, v: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		var q := p + u * ((float(i) + 0.5) / float(n))
		M.dline(pt, T, q, q + v, col, nl)


const STAIN := Color(0.1, 0.09, 0.08, 0.45)
const RIVET_L := Color8(176, 182, 186)


# ------------------------------------------------------------------ transport gunship (Mi-24 / Mi-35 Hind type)
static func _tg(S: Array, T: Dictionary, a: Dictionary) -> void:
	var c := Vector3(0.0, 0.0, 1.3)
	var Tb := _bt(T, a, float(ALT.tg), c)
	var ld := _f(a, "landed")
	var so := _so(a)
	if not so:
		_tg_body(S, Tb, a, ld)
	if a.has("spin_off") and not a.has("spin"):
		return
	var rt := M.part(S, 3)
	_main_rotor(rt, Tb, Vector3(0.25, 0.0, 2.95), 3.8, 5, 0.3, a)
	var tp := M.part(S, 2)
	_tail_rotor(tp, Tb, Vector3(-6.55, -0.3, 3.0), 1.15, 3, -1.0, a)


static func _tg_body(S: Array, T: Dictionary, a: Dictionary, ld: float) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(TG_SKIN)
	var dk: Array = L.rp(TG_DARK)
	M.loft(pt, T, [[4.35, _ell(0.12, 0.95, 0.12)], [3.7, _ell(0.5, 1.0, 0.48)], [2.3, _ell(0.82, 1.2, 0.75)], [-1.5, _ell(0.86, 1.3, 0.85)],
		[-2.6, _ell(0.5, 1.6, 0.52)], [-3.0, _ell(0.3, 1.75, 0.3)]], sk)
	L.beam(pt, T, Vector3(-2.8, 0.0, 1.78), Vector3(-6.3, 0.0, 2.05), 0.34, 0.4, sk)                 # tail boom
	M.prism(pt, T, [Vector3(-5.6, 0.07, 1.95), Vector3(-6.55, 0.07, 1.95), Vector3(-7.0, 0.07, 3.45), Vector3(-6.45, 0.07, 3.45)], Vector3(0, -0.14, 0), sk)   # fin
	M.prism(pt, T, [Vector3(-4.85, -1.15, 1.98), Vector3(-4.85, 1.15, 1.98), Vector3(-5.35, 1.15, 1.98), Vector3(-5.35, -1.15, 1.98)], Vector3(0, 0, -0.08), sk)
	M.dpoly(pt, T, [Vector3(-4.88, -1.1, 1.99), Vector3(-4.88, 1.1, 1.99), Vector3(-5.32, 1.1, 1.99), Vector3(-5.32, -1.1, 1.99)], TEAMG, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:                                                                     # team band on the fin
		M.dpoly(pt, T, [Vector3(-5.9, s * 0.08, 2.35), Vector3(-6.6, s * 0.08, 2.35), Vector3(-6.75, s * 0.08, 2.9), Vector3(-6.1, s * 0.08, 2.9)], TEAMG,
			Vector3(0, s, 0), true)
	L.cylz(pt, T, -6.55, -0.22, 2.95, 3.05, 0.14, L.rp(DARK), 6)                                     # tail rotor hub (port side)
	# stepped tandem bubble canopies: gunner in the nose, pilot above and behind
	var cn := M.part(S, 2)
	M.loft(cn, T, [[4.1, _ell(0.1, 1.15, 0.08)], [3.75, _ell(0.4, 1.3, 0.3)], [3.1, _ell(0.46, 1.45, 0.36)], [2.9, _ell(0.3, 1.55, 0.2)]], L.rp(TG_GLASS), {"glass": true})
	M.loft(cn, T, [[2.95, _ell(0.18, 1.72, 0.12)], [2.65, _ell(0.46, 1.86, 0.34)], [1.95, _ell(0.5, 1.92, 0.38)], [1.7, _ell(0.36, 1.98, 0.24)]], L.rp(TG_GLASS), {"glass": true})
	for x: float in [3.45, 2.3]:                                                                       # canopy frames
		M.dline(cn, T, Vector3(x, -0.45, 1.45 + (2.3 - x) * 0.0 + (0.4 if x < 3.0 else 0.0)), Vector3(x, 0.45, 1.45 + (0.4 if x < 3.0 else 0.0)), TG_DARK, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(4.05, 0.0, 1.22), Vector3(2.95, 0.0, 1.8), TG_DARK, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(2.9, 0.0, 1.9), Vector3(1.75, 0.0, 2.2), TG_DARK, Vector3(0, 0, 1))
	# engines, dust filters, exhausts, gearbox fairing, mast
	var en := M.part(S, 2)
	L.bx(en, T, -0.7, 1.0, -0.32, 0.32, 1.95, 2.5, dk, Vector3(0.25, 0.08, 0.0))                     # main gearbox fairing
	for s: float in [-1.0, 1.0]:
		L.cylf(en, T, -1.1, 1.15, 0.33, 2.18, sk, 10, {}, -1.0, s * 0.5)                               # engine nacelle
		L.cylf(en, T, 1.15, 1.6, 0.33, 2.18, dk, 10, {}, 0.25, s * 0.5)                                # intake fairing
		L.bx(en, T, 1.35, 1.75, s * 0.5 - 0.2, s * 0.5 + 0.2, 2.0, 2.38, L.rp(Color8(70, 74, 72)))     # dust filter box
		M.dpx(en, T, Vector3(1.77, s * 0.5, 2.18), Color8(20, 22, 24), Vector3(1, 0, 0))
		L.rod(en, T, Vector3(-1.05, s * 0.55, 2.18), Vector3(-1.65, s * 0.98, 1.98), 0.19, L.rp(DARK), 6)   # exhaust, turned outboard
		M.dpx(en, T, Vector3(-1.7, s * 1.02, 1.96), Color8(120, 70, 40), Vector3(-1, s, 0))
		for x: float in [-0.5, 0.3]:                                                                     # cowling seams
			M.dline(en, T, Vector3(x, s * 0.5 + s * 0.33, 2.05), Vector3(x, s * 0.5 + s * 0.15, 2.48), TG_DARK, Vector3(0, s, 0.5))
	L.rod(en, T, Vector3(0.25, 0.0, 2.45), Vector3(0.25, 0.0, 2.88), 0.11, L.rp(DARK), 6)            # rotor mast
	L.cylz(en, T, 0.25, 0.0, 2.82, 3.0, 0.28, L.rp(Color8(56, 60, 62)), 10)                           # hub with blade grips
	# panel lines and rivet rows along both sides
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, s, 0.15)
		M.dline(pt, T, Vector3(-2.3, s * 0.87, 1.62), Vector3(2.4, s * 0.84, 1.6), TG_DARK, n)
		M.dline(pt, T, Vector3(-2.3, s * 0.82, 0.82), Vector3(2.4, s * 0.79, 0.78), TG_DARK, n)
		for x: float in [-2.0, -0.4, 1.7]:
			M.dline(pt, T, Vector3(x, s * 0.86, 0.7), Vector3(x, s * 0.86, 1.9), TG_DARK, n)
		for i in 6:
			M.dpx(pt, T, Vector3(-1.9 + 0.7 * i, s * 0.88, 1.7), Color8(170, 176, 180), n)
		# cabin side doors (split clamshell: upper leaf up, lower leaf down as a step)
		var bay := _f(a, "bay")
		var h0 := Vector3(0.2, s * 0.86, 1.92)
		var h1 := Vector3(1.4, s * 0.86, 1.92)
		var l0 := Vector3(0.2, s * 0.84, 0.62)
		var l1 := Vector3(1.4, s * 0.84, 0.62)
		if bay > 0.0:
			M.dpoly(pt, T, [l0, l1, h1, h0], Color8(24, 26, 28), Vector3(0, s, 0))
			for i in 2:                                                                                   # troops in the doorway / stepping down
				var q := clampf(bay * 1.4 - 0.4 * i, 0.0, 1.0)
				var p := Vector3(0.55 + 0.45 * i, s * (0.7 + 1.1 * q * ld), 0.62 * (1.0 - q * ld))
				L.bx(pt, T, p.x - 0.14, p.x + 0.14, p.y - 0.13, p.y + 0.13, p.z, p.z + 1.2, L.rp(Color8(104, 112, 84)))
				L.bx(pt, T, p.x - 0.11, p.x + 0.11, p.y - 0.11, p.y + 0.11, p.z + 1.2, p.z + 1.45, L.rp(Color8(66, 72, 58)))
		RV._lid(pt, T, h0, h1, Vector3(0, s, 0), 0.68, -PI * 0.5 + bay * (PI * 0.5 + 0.7), TG_SKIN)
		RV._lid(pt, T, l0, l1, Vector3(0, s, 0), 0.6, PI * 0.5 - bay * (PI * 0.5 + 0.45), TG_SKIN)
		if bay <= 0.0:
			M.dpoly(pt, T, [Vector3(0.45, s * 0.87, 1.4), Vector3(1.15, s * 0.87, 1.4), Vector3(1.15, s * 0.87, 1.72), Vector3(0.45, s * 0.87, 1.72)], TG_GLASS,
				Vector3(0, s, 0))                                                                         # door window
			if ld < 0.5:                                                                                  # door gun on its pintle in the window
				var Tg := T
				var b0 := Vector3(0.8, s * 0.88, 1.5)
				var b1 := Vector3(1.45, s * 1.35, 1.44)
				if s > 0.0:
					RV._gun(pt, Tg, b0, b1, 0.035, L.rp(DARK), 4, a, 0.06)
				else:
					L.rod(pt, Tg, b0, b1, 0.035, L.rp(DARK), 4)
	# stub wings (anhedral), rocket pods, wingtip missile rails
	var wg := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		M.prism(wg, T, [Vector3(0.0, s * 0.8, 1.35), Vector3(-1.0, s * 0.8, 1.35), Vector3(-0.85, s * 2.5, 1.08), Vector3(-0.25, s * 2.5, 1.08)],
			Vector3(0, 0, -0.1), sk)
		for y: float in [1.3, 1.9]:
			L.rod(wg, T, Vector3(-0.5, s * y, 1.2), Vector3(-0.5, s * y, 1.05), 0.05, dk, 4)
			L.cylf(wg, T, -1.15, 0.15, 0.2, 0.86, L.rp(Color8(84, 92, 80)), 10, {}, -1.0, s * y)          # 20-tube rocket pod
			L.cylf(wg, T, 0.15, 0.35, 0.2, 0.86, L.rp(Color8(84, 92, 80)), 10, {}, 0.12, s * y)
			for q: float in [-0.08, 0.08]:
				M.dpx(wg, T, Vector3(0.36, s * y + q, 0.86), OCHRE, Vector3(1, 0, 0))
		for q: float in [-0.12, 0.12]:
			L.rod(wg, T, Vector3(-1.0, s * 2.5 + q, 0.98), Vector3(0.45, s * 2.5 + q, 0.98), 0.07, L.rp(Color8(150, 150, 120)), 5)   # anti-tank missile tubes
			M.dpx(wg, T, Vector3(0.5, s * 2.5 + q, 0.98), RED, Vector3(1, 0, 0))
	# chin gun turret with a four-barrel machine gun
	var Tg2 := T
	if not a.is_empty():
		Tg2 = RV._piv(T, Vector3(3.7, 0.0, 0.62), _f(a, "scan") * 2.0, -_f(a, "elev") * 0.5)
	L.cylz(pt, T, 3.7, 0.0, 0.48, 0.72, 0.24, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(3.95, 0.12, 0.62), LENS, Vector3(1, 0, 0))
	RV._gun(pt, Tg2, Vector3(3.8, 0.0, 0.85 - 0.3), Vector3(4.55, 0.0, 0.52), 0.06, L.rp(Color8(40, 42, 44)), 5, a, 0.08)
	if _f(a, "rec") > 0.0:                                                                              # spent cases falling out
		for j in 3:
			M.dpx(pt, T, Vector3(3.6 - 0.1 * j, 0.15 * (j - 1), 0.4 - 0.3 * j * (0.4 + _f(a, "fire"))), OCHRE)
	# landing gear: retracted (wheels half out of the sponsons) in flight, down on the ground
	var gw: Array = L.rp(Color8(36, 38, 38))
	if ld > 0.5:
		L.rod(pt, T, Vector3(3.15, 0.0, 0.6), Vector3(3.2, 0.0, 0.22), 0.06, L.rp(STEEL_D), 4)
		for q: float in [-1.0, 1.0]:
			L.cylr(pt, T, 3.2, 0.2, q * 0.06, q * 0.2, 0.2, gw, 10)
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(-0.5, s * 0.72, 0.62), Vector3(-0.55, s * 1.05, 0.26), 0.07, L.rp(STEEL_D), 4)
			L.rod(pt, T, Vector3(-1.1, s * 0.75, 0.75), Vector3(-0.55, s * 1.05, 0.3), 0.05, L.rp(STEEL_D), 4)   # drag strut
			L.cylr(pt, T, -0.55, 0.26, s * 0.95, s * 1.18, 0.26, gw, 10)
		L.rod(pt, T, Vector3(-5.6, 0.0, 1.85), Vector3(-5.65, 0.0, 1.55), 0.04, L.rp(STEEL_D), 4)   # tail skid
	else:
		L.cylr(pt, T, 3.15, 0.42, -0.08, 0.08, 0.13, gw, 8)
		for s: float in [-1.0, 1.0]:
			L.cylr(pt, T, -0.6, 0.52, s * 0.78, s * 0.98, 0.18, gw, 8)
	# sling: cable from the belly hook to a cargo net load, or the bare hook
	var sl := _f(a, "sling")
	var hk := _f(a, "hook")
	if sl > 0.0 or hk > 0.0:
		var sw := 0.18 * _f(a, "sway") - 0.25 * _f(a, "move")
		var ln := 1.9 if sl > 0.0 else 1.4
		var top := Vector3(0.35, 0.0, 0.45)
		var lo := top + Vector3(sin(sw) * ln, 0.12 * _f(a, "sway"), -cos(sw) * ln)
		M.dline(pt, T, top, lo, Color8(30, 30, 28))
		L.bx(pt, T, lo.x - 0.07, lo.x + 0.07, lo.y - 0.05, lo.y + 0.05, lo.z - 0.16, lo.z, L.rp(OCHRE))   # swivel hook
		if sl > 0.0:
			var bt := lo - Vector3(0, 0, 0.75)
			for e: Vector2 in [Vector2(-0.7, -0.5), Vector2(0.7, -0.5), Vector2(0.7, 0.5), Vector2(-0.7, 0.5)]:
				M.dline(pt, T, lo, bt + Vector3(e.x, e.y, 0.0), Color8(40, 40, 36))
			L.bx(pt, T, bt.x - 0.75, bt.x + 0.75, bt.y - 0.55, bt.y + 0.55, bt.z - 0.85, bt.z, L.rp(Color8(150, 146, 120)), Vector3(0.04, 0.04, 0.0))
			for q: float in [-0.25, 0.25]:
				M.dline(pt, T, bt + Vector3(-0.76, q * 2.0, -0.1), bt + Vector3(-0.76, q * 2.0, -0.8), Color8(96, 92, 72), Vector3(-1, 0, 0))
				M.dline(pt, T, bt + Vector3(q * 2.8, -0.56, -0.1), bt + Vector3(q * 2.8, -0.56, -0.8), Color8(96, 92, 72), Vector3(0, -1, 0))
	if _hd(a):
		_tg_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(1.0, 0.85, 1.2), Vector3(0, 1, 0.2)], [Vector3(-1.6, -0.8, 1.4), Vector3(0, -1, 0.2)], [Vector3(-3.8, 0.2, 2.1), Vector3(0, 0.4, 1)]],
		Vector3(-1.7, 1.0, 2.1), 1.0)


static func _tg_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.15)
		_dots(pt, T, Vector3(-2.2, s * 0.9, 1.02), Vector3(2.3, s * 0.85, 0.98), 16, RIVET_L, nl)          # rivet rows
		_dots(pt, T, Vector3(-2.2, s * 0.9, 1.45), Vector3(0.1, s * 0.89, 1.45), 8, RIVET_L, nl)
		_dots(pt, T, Vector3(-3.0, s * 0.18, 1.83), Vector3(-6.2, s * 0.18, 2.1), 12, RIVET_L, Vector3(0, s, 0))   # boom rivets
		_panel(pt, T, Vector3(-1.9, s * 0.9, 0.85), Vector3(0.9, 0, 0), Vector3(0, 0, 0.45), TG_DARK, nl)   # avionics bay hatch
		_panel(pt, T, Vector3(2.0, s * 0.82, 0.85), Vector3(0.7, -s * 0.06, 0), Vector3(0, 0, 0.4), TG_DARK, nl)
		M.dline(pt, T, Vector3(3.3, s * 0.56, 0.85), Vector3(3.3, s * 0.5, 1.3), TG_DARK, nl)            # nose seam
		_dots(pt, T, Vector3(-4.0, s * 0.19, 1.86), Vector3(-4.0, s * 0.19, 2.15), 3, RIVET_L, Vector3(0, s, 0))
		_grille(pt, T, Vector3(1.77, s * 0.5 - 0.17, 2.06), Vector3(0, s * 0.34, 0), Vector3(0, 0, 0.26), 4, Color8(30, 33, 34), Vector3(1, 0, 0))   # dust filter grille
		_grille(pt, T, Vector3(-0.9, s * 0.84, 2.1), Vector3(0.5, 0, 0), Vector3(0, 0, 0.18), 4, TG_DARK, Vector3(0, s, 0.4))   # cooling louvres
		M.dpoly(pt, T, [Vector3(-1.75, s * 0.98, 1.95), Vector3(-3.0, s * 0.58, 1.9), Vector3(-3.0, s * 0.56, 1.76), Vector3(-1.75, s * 0.94, 1.84)], STAIN,
			Vector3(0, s, 0.5))                                                                          # exhaust staining
		M.dline(pt, T, Vector3(3.75, s * 0.42, 1.35), Vector3(3.75, s * 0.47, 1.5), TG_DARK, nl)         # glazing frames
		M.dline(pt, T, Vector3(2.65, s * 0.45, 1.85), Vector3(2.65, s * 0.5, 2.0), TG_DARK, nl)
		M.dline(pt, T, Vector3(1.95, s * 0.48, 1.88), Vector3(1.95, s * 0.5, 2.05), TG_DARK, nl)
		for i in 3:                                                                                         # white side number
			M.dline(pt, T, Vector3(-2.35 + 0.22 * i, s * 0.6, 1.55), Vector3(-2.35 + 0.22 * i, s * 0.6, 1.75), WHITE, nl)
		M.dline(pt, T, Vector3(-0.05, s * 2.3, 1.12), Vector3(-0.85, s * 2.3, 1.12), Color8(230, 190, 60), Vector3(0, 0, 1))   # wing walkway edge
	for i in 4:                                                                                             # tail rotor warning bands
		var x := -6.1 - 0.15 * i
		M.dline(pt, T, Vector3(x, -0.08, 2.4 + 0.3 * i), Vector3(x - 0.12, -0.08, 2.55 + 0.3 * i), RED if i % 2 == 0 else WHITE, Vector3(0, -1, 0))


# ------------------------------------------------------------------ CONDUCTOR command gunship (AH-64E type)
static func _cd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var c := Vector3(0.0, 0.0, 1.3)
	var Tb := _bt(T, a, float(ALT.cd), c)
	var ld := _f(a, "landed")
	if not _so(a):
		_cd_body(S, Tb, a, ld)
	if a.has("spin_off") and not a.has("spin"):
		return
	var rt := M.part(S, 3)
	_main_rotor(rt, Tb, Vector3(-0.6, 0.0, 3.2), 3.6, 4, 0.5, a)
	var tp := M.part(S, 2)
	_tail_rotor(tp, Tb, Vector3(-7.0, -0.26, 3.3), 0.95, 4, -1.0, a)


static func _cd_body(S: Array, T: Dictionary, a: Dictionary, ld: float) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(CD_SKIN)
	var dk: Array = L.rp(CD_DARK)
	M.loft(pt, T, [[3.6, _ell(0.14, 0.95, 0.14)], [2.9, _ell(0.42, 1.1, 0.46)], [1.5, _ell(0.58, 1.35, 0.8)], [-1.7, _ell(0.6, 1.45, 0.85)],
		[-3.3, _ell(0.28, 1.9, 0.34)]], sk)
	L.beam(pt, T, Vector3(-3.2, 0.0, 1.95), Vector3(-6.8, 0.0, 2.25), 0.32, 0.4, sk)                  # tail boom
	M.prism(pt, T, [Vector3(-6.1, 0.06, 2.35), Vector3(-7.0, 0.06, 2.35), Vector3(-7.6, 0.06, 3.9), Vector3(-7.05, 0.06, 3.9)], Vector3(0, -0.12, 0), sk)   # fin
	M.prism(pt, T, [Vector3(-6.7, -1.2, 2.1), Vector3(-6.7, 1.2, 2.1), Vector3(-7.25, 1.2, 2.1), Vector3(-7.25, -1.2, 2.1)], Vector3(0, 0, -0.08), sk)   # stabilator
	M.dpoly(pt, T, [Vector3(-6.73, -1.15, 2.11), Vector3(-6.73, 1.15, 2.11), Vector3(-7.22, 1.15, 2.11), Vector3(-7.22, -1.15, 2.11)], TEAMG, Vector3(0, 0, 1), true)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-6.4, s * 0.07, 2.6), Vector3(-7.1, s * 0.07, 2.6), Vector3(-7.3, s * 0.07, 3.3), Vector3(-6.65, s * 0.07, 3.3)], TEAMG,
			Vector3(0, s, 0), true)
		L.bx(pt, T, -5.2, -4.8, s * 0.16, s * 0.3, 2.0, 2.3, L.rp(Color8(60, 62, 64)))              # flare dispensers
	L.cylz(pt, T, -7.0, -0.2, 3.25, 3.35, 0.12, L.rp(DARK), 6)
	L.rod(pt, T, Vector3(-6.2, 0.0, 2.1), Vector3(-6.4, 0.0, 1.3), 0.05, L.rp(STEEL_D), 4)             # tail wheel
	L.cylr(pt, T, -6.4, 1.2 if ld < 0.5 else 1.2, -0.07, 0.07, 0.17, L.rp(DARK), 8)
	# stepped tandem canopy, frames
	var cn := M.part(S, 2)
	M.loft(cn, T, [[-0.3, _ell(0.44, 2.05, 0.4)], [1.0, _ell(0.44, 1.98, 0.4)], [1.25, _ell(0.42, 1.8, 0.34)], [2.3, _ell(0.38, 1.66, 0.3)], [2.95, _ell(0.18, 1.3, 0.12)]],
		L.rp(CD_GLASS), {"glass": true})
	M.dline(cn, T, Vector3(1.12, -0.42, 2.2), Vector3(1.12, 0.42, 2.2), CD_DARK, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(-0.3, 0.0, 2.46), Vector3(2.9, 0.0, 1.44), CD_DARK, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(2.2, -0.38, 1.7), Vector3(2.2, 0.38, 1.7), CD_DARK, Vector3(0, 0, 1))
	# nose sensor turret (TADS/PNVS) and the chin rotary railgun with its coil rings
	L.cylz(pt, T, 3.2, 0.0, 0.55, 0.95, 0.24, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(3.45, 0.0, 0.75), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(3.42, 0.14, 0.82), AMBER, Vector3(1, 0, 0))
	L.bx(pt, T, 0.9, 1.5, -0.22, 0.22, 0.42, 0.72, L.rp(DARK))
	var Tg := T
	if not a.is_empty():
		Tg = RV._piv(T, Vector3(1.2, 0.0, 0.5), _f(a, "scan") * 2.0, _f(a, "elev"))
	var bs := _f(a, "rec") * 0.8 + _f(a, "fire") * 2.0                                                  # barrel cluster turns as it fires
	for j in 3:
		var q := Vector3(0, cos(bs + TAU * j / 3.0), sin(bs + TAU * j / 3.0)) * 0.08
		RV._gun(pt, Tg, Vector3(1.45, 0.0, 0.48) + q, Vector3(4.3, 0.0, 0.42) + q, 0.035, L.rp(Color8(46, 48, 52)), 4, a if j == 0 else {}, 0.1)
	for x: float in [2.0, 2.7, 3.4]:
		L.cylf(pt, Tg, x, x + 0.12, 0.13, 0.45, L.rp(Color8(70, 120, 150)), 8)                        # rail coil rings
	# engines, gearbox, mast, radar disc, laser CIWS, aerial farm
	var en := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		L.cylf(en, T, -1.9, 0.1, 0.4, 2.0, dk, 10, {}, -1.0, s * 0.9)
		L.cylf(en, T, 0.1, 0.4, 0.4, 2.0, dk, 10, {}, 0.28, s * 0.9)
		M.dpx(en, T, Vector3(0.42, s * 0.9, 2.0), Color8(20, 22, 24), Vector3(1, 0, 0))
		L.cylf(en, T, -2.4, -1.9, 0.3, 2.05, L.rp(DARK), 8, {}, -1.0, s * 1.0)                         # black-hole exhaust suppressor
		M.dline(en, T, Vector3(-1.0, s * 1.3, 1.85), Vector3(-1.0, s * 1.22, 2.3), CD_SKIN.darkened(0.3), Vector3(0, s, 0.3))
	L.bx(en, T, -1.5, -0.2, -0.5, 0.5, 2.15, 2.55, dk, Vector3(0.2, 0.3, 0.1))                       # gearbox fairing
	L.rod(en, T, Vector3(-0.6, 0.0, 2.55), Vector3(-0.6, 0.0, 3.6), 0.11, L.rp(DARK), 6)              # mast through the hub
	L.cylz(en, T, -0.6, 0.0, 3.1, 3.28, 0.3, L.rp(Color8(56, 60, 62)), 10)                            # hub
	L.cylz(en, T, -0.6, 0.0, 3.55, 3.72, 1.15, L.rp(Color8(96, 102, 108)), 18, {}, 1.0)               # radar disc above the rotor
	_ringz(en, T, Vector3(-0.6, 0.0, 3.72), 0.75, Color8(70, 76, 82), 18)
	M.dpx(en, T, Vector3(-0.6, 0.0, 3.74), Color8(170, 220, 240))
	L.cylz(en, T, -2.3, 0.0, 2.2, 2.42, 0.2, L.rp(DARK), 8)                                           # laser CIWS turret behind the mast
	var la := _f(a, "scan") * 3.0 + _f(a, "t") * 2.0
	L.rod(en, T, Vector3(-2.3, 0.0, 2.4), Vector3(-2.3 + 0.35 * cos(la), 0.35 * sin(la), 2.46), 0.04, L.rp(Color8(60, 64, 68)), 4)
	M.dpx(en, T, Vector3(-2.3 + 0.38 * cos(la), 0.38 * sin(la), 2.46), Color8(255, 90, 80))
	for e: Array in [[-3.4, 0.0, 0.9], [-4.1, 0.12, 0.7], [-4.7, -0.12, 0.8], [-5.4, 0.0, 0.6], [1.6, 0.25, 0.4], [-2.8, -0.2, 0.5]]:   # aerial farm
		var b := Vector3(float(e[0]), float(e[1]), 2.1 + (0.2 if float(e[0]) > -3.0 else 0.08))
		RV._whip(en, T, b, b + Vector3(-0.15, 0.0, float(e[2])), 0.02, L.rp(Color8(40, 42, 40)), 3, a)
	for x: float in [-3.8, -4.4]:
		M.prism(en, T, [Vector3(x, -0.02, 2.2), Vector3(x - 0.3, -0.02, 2.2), Vector3(x - 0.4, -0.02, 2.5), Vector3(x - 0.2, -0.02, 2.5)], Vector3(0, 0.04, 0), dk)   # blade antennas
	# stub wings with missile cells and the side cannon
	var wg := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		M.prism(wg, T, [Vector3(0.35, s * 0.55, 1.4), Vector3(-0.75, s * 0.55, 1.4), Vector3(-0.6, s * 2.45, 1.35), Vector3(0.1, s * 2.45, 1.35)], Vector3(0, 0, -0.12), sk)
		L.bx(wg, T, -0.9, 0.5, s * 1.2 - 0.3, s * 1.2 + 0.3, 0.75, 1.2, dk, Vector3(0.05, 0.03, 0.0))      # missile cell launcher
		for i in 3:
			for j in 2:
				M.dpx(wg, T, Vector3(0.52, s * 1.2 - 0.18 + 0.18 * i, 0.86 + 0.2 * j), Color8(20, 22, 24) if _f(a, "ld") < 0.5 else OCHRE, Vector3(1, 0, 0))
		for q: float in [-0.17, 0.17]:
			L.rod(wg, T, Vector3(-0.7, s * 2.2 + q, 1.05), Vector3(0.8, s * 2.2 + q, 1.05), 0.07, L.rp(WHITE), 4)
			M.dpx(wg, T, Vector3(0.85, s * 2.2 + q, 1.05), RED, Vector3(1, 0, 0))
		L.rod(pt, T, Vector3(0.9, s * 0.5, 0.9), Vector3(1.0, s * 1.05, 0.34), 0.08, L.rp(STEEL_D), 4)   # fixed main gear
		L.cylr(pt, T, 1.0, 0.3, s * 0.93, s * 1.17, 0.3, L.rp(DARK), 8)
		M.dline(pt, T, Vector3(-1.6, s * 0.6, 1.5), Vector3(1.4, s * 0.58, 1.4), CD_DARK, Vector3(0, s, 0.1))   # panel lines
		for x: float in [-1.0, 0.2]:
			M.dline(pt, T, Vector3(x, s * 0.6, 0.75), Vector3(x, s * 0.6, 1.95), CD_DARK, Vector3(0, s, 0.1))
	L.cylf(wg, T, -0.4, 0.9, 0.1, 1.05, L.rp(DARK), 8, {}, -1.0, -2.55)                               # side cannon on the port tip
	if _f(a, "flash") > 0.0:
		RV._flash(wg, T, Vector3(0.95, -2.55, 1.05), Vector3(1, 0, 0), _f(a, "flash") * 0.6)
	if _hd(a):
		_cd_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(0.4, 0.6, 1.4), Vector3(0, 1, 0.2)], [Vector3(-1.2, -0.6, 1.6), Vector3(0, -1, 0.2)], [Vector3(-4.6, 0.15, 2.3), Vector3(0, 0.4, 1)]],
		Vector3(-2.5, 1.0, 2.1), 1.0)


static func _cd_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.1)
		_dots(pt, T, Vector3(-1.6, s * 0.63, 1.0), Vector3(1.4, s * 0.6, 0.95), 12, RIVET_L, nl)
		_dots(pt, T, Vector3(-1.6, s * 0.63, 1.8), Vector3(0.0, s * 0.62, 1.75), 7, RIVET_L, nl)
		_dots(pt, T, Vector3(-3.4, s * 0.17, 2.0), Vector3(-6.6, s * 0.17, 2.27), 12, RIVET_L, Vector3(0, s, 0))
		_panel(pt, T, Vector3(-1.5, s * 0.63, 0.8), Vector3(0.8, 0, 0), Vector3(0, 0, 0.4), CD_DARK, nl)    # FAB avionics bays
		_panel(pt, T, Vector3(0.3, s * 0.61, 0.8), Vector3(0.7, 0, 0), Vector3(0, 0, 0.4), CD_DARK, nl)
		_grille(pt, T, Vector3(0.43, s * 0.9 - 0.3, 1.8), Vector3(0, s * 0.6, 0), Vector3(0, 0, 0.36), 5, Color8(24, 26, 28), Vector3(1, 0, 0))   # intake grille
		_grille(pt, T, Vector3(-1.6, s * 1.31, 1.9), Vector3(1.4, 0, 0), Vector3(0, 0, 0.22), 6, CD_DARK, Vector3(0, s, 0.3))   # nacelle louvres
		M.dpoly(pt, T, [Vector3(-2.4, s * 1.05, 2.3), Vector3(-3.7, s * 0.5, 2.24), Vector3(-3.7, s * 0.35, 2.2), Vector3(-2.4, s * 0.8, 2.35)], STAIN,
			Vector3(0, s * 0.4, 1))                                                                      # suppressor soot on the boom
		M.dline(pt, T, Vector3(0.4, s * 0.43, 2.0), Vector3(0.4, s * 0.43, 2.25), CD_DARK, nl)           # glazing frames
		M.dline(pt, T, Vector3(1.8, s * 0.41, 1.75), Vector3(1.8, s * 0.41, 1.95), CD_DARK, nl)
		M.dline(pt, T, Vector3(-0.3, s * 0.45, 1.98), Vector3(2.9, s * 0.2, 1.38), CD_DARK, nl)          # canopy sill
		for i in 4:                                                                                         # tail code
			M.dline(pt, T, Vector3(-4.4 - 0.18 * i, s * 0.18, 2.05), Vector3(-4.4 - 0.18 * i, s * 0.18, 2.22), WHITE, Vector3(0, s, 0))
	for i in 12:                                                                                            # radome panel spokes
		var t := TAU * i / 12.0
		M.dline(pt, T, Vector3(-0.6 + cos(t) * 0.3, sin(t) * 0.3, 3.725), Vector3(-0.6 + cos(t) * 1.1, sin(t) * 1.1, 3.725), Color8(80, 86, 92), Vector3(0, 0, 1))
	_ringz(pt, T, Vector3(-0.6, 0.0, 3.725), 1.12, Color8(60, 64, 70), 24)


# ------------------------------------------------------------------ CN Vanta B (faceted four-duct attack craft, X-22 layout)
const VB_SIDE := Vector3(0.2, 2.65, 1.65)
const VB_TAIL := Vector3(-5.5, 2.05, 2.0)
static func _vb(S: Array, T: Dictionary, a: Dictionary) -> void:
	var c := Vector3(0.0, 0.0, 1.6)
	var Tb := _bt(T, a, float(ALT.vb), c)
	var ld := _f(a, "landed")
	var tilt := -0.45 * _f(a, "move")
	if not _so(a):
		_vb_body(S, Tb, a, ld, tilt)
	if a.has("spin_off") and not a.has("spin"):
		return
	var fp := M.part(S, 3)
	for s: float in [-1.0, 1.0]:
		for e: Array in [[VB_SIDE, 0.86], [VB_TAIL, 0.66]]:
			var dc: Vector3 = e[0]
			var cc := Vector3(dc.x, s * dc.y, dc.z)
			var Td := RV._piv(Tb, cc, 0.0, tilt)
			var r: float = e[1]
			if ld > 0.5 and not a.has("spin"):                                                      # fans spun down: still blades
				for i in 7:
					var t := TAU * i / 7.0 + 0.2
					M.dline(fp, Td, cc + Vector3(0, 0, 0.34) + Vector3(cos(t), sin(t), 0) * 0.18, cc + Vector3(0, 0, 0.34) + Vector3(cos(t + 0.3), sin(t + 0.3), 0) * r,
						Color8(150, 146, 130), Vector3(0, 0, 1))
			else:
				RV._spin12(fp, Td, cc + Vector3(0, 0, 0.34), Vector3(1, 0, 0), Vector3(0, s, 0), r, _ph(a) * TAU / 7.0 + 0.2, 7, Vector3(0, 0, 1), Color8(150, 146, 130))


static func _vb_duct(pt: Dictionary, T: Dictionary, cc: Vector3, r: float, sk: Array) -> void:
	L.cylz(pt, T, cc.x, cc.y, cc.z - 0.32, cc.z + 0.32, r + 0.22, sk, 16, {}, r + 0.16)
	_disc(pt, T, cc + Vector3(0, 0, 0.33), r, Color8(22, 22, 18), 16)
	for i in 4:                                                                                          # stator vanes
		var t := PI * 0.25 + PI * 0.5 * i
		M.dline(pt, T, cc + Vector3(0, 0, 0.335), cc + Vector3(cos(t), sin(t), 0) * r + Vector3(0, 0, 0.335), Color8(60, 58, 48), Vector3(0, 0, 1))
	L.cylz(pt, T, cc.x, cc.y, cc.z + 0.2, cc.z + 0.36, 0.17, L.rp(Color8(80, 76, 66)), 8)                # fan hub
	_ringz(pt, T, cc + Vector3(0, 0, 0.0), r + 0.23, VB_DARK, 16)                                        # duct seam


static func _vb_body(S: Array, T: Dictionary, a: Dictionary, ld: float, tilt: float) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(VB_SKIN)
	var dk: Array = L.rp(VB_DARK)
	M.loft(pt, T, [[7.4, _hex(0.12, 1.3, 0.12)], [6.2, _hex(0.7, 1.35, 0.55)], [3.5, _hex(1.1, 1.5, 0.85)], [-1.0, _hex(1.15, 1.6, 0.9)],
		[-4.5, _hex(0.8, 1.8, 0.62)], [-7.1, _hex(0.32, 2.0, 0.3)]], sk)
	# facet chine lines and panel seams
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(6.2, s * 0.7, 1.43), Vector3(-4.5, s * 0.8, 1.9), VB_LIGHT, Vector3(0, s, 0.4))
		M.dline(pt, T, Vector3(3.5, s * 0.6, 2.35), Vector3(-4.5, s * 0.44, 2.42), VB_LIGHT, Vector3(0, s * 0.3, 1))
		for x: float in [4.6, 1.8, -2.6, -5.4]:
			M.dline(pt, T, Vector3(x, s * 1.12, 1.65), Vector3(x, s * 0.6, 2.42), VB_DARK, Vector3(0, s, 0.5))
		for i in 7:
			M.dpx(pt, T, Vector3(4.0 - 1.2 * i, s * 1.08, 1.72), Color8(140, 128, 102), Vector3(0, s, 0.3))
		# twin canted fins
		M.prism(pt, T, [Vector3(-5.9, s * 0.25, 2.25), Vector3(-7.1, s * 0.2, 2.2), Vector3(-7.7, s * 0.85, 3.4), Vector3(-7.0, s * 0.85, 3.45)], Vector3(0, -s * 0.1, 0), sk)
		M.dpoly(pt, T, [Vector3(-6.3, s * 0.45, 2.75), Vector3(-7.25, s * 0.42, 2.72), Vector3(-7.55, s * 0.72, 3.2), Vector3(-6.95, s * 0.74, 3.22)], TEAMG,
			Vector3(0, s, 0.4), true)
		# exhaust stacks with hot rims
		L.cylz(pt, T, -1.6, s * 0.5, 2.3, 2.6, 0.24, dk, 8)
		_ringz(pt, T, Vector3(-1.6, s * 0.5, 2.61), 0.22, Color8(230, 110, 50), 8)
		_disc(pt, T, Vector3(-1.6, s * 0.5, 2.615), 0.16, Color8(40, 20, 14), 8)
		# duct pylons and the four ducts
		var sc := Vector3(VB_SIDE.x, s * VB_SIDE.y, VB_SIDE.z)
		var tc := Vector3(VB_TAIL.x, s * VB_TAIL.y, VB_TAIL.z)
		L.beam(pt, T, Vector3(0.2, s * 0.9, 1.65), Vector3(0.2, s * 1.65, 1.65), 0.9, 0.3, dk)
		L.beam(pt, T, Vector3(-5.5, s * 0.6, 2.0), Vector3(-5.5, s * 1.3, 2.0), 0.6, 0.24, dk)
		_vb_duct(pt, RV._piv(T, sc, 0.0, tilt), sc, 0.86, sk)
		_vb_duct(pt, RV._piv(T, tc, 0.0, tilt), tc, 0.66, sk)
		# missiles under the side pylons
		for q: float in [-0.2, 0.2]:
			L.rod(pt, T, Vector3(-0.6, s * (1.35 + q), 1.25), Vector3(1.0, s * (1.35 + q), 1.25), 0.08, L.rp(Color8(176, 170, 150)), 5)
			M.dpx(pt, T, Vector3(1.05, s * (1.35 + q), 1.25), RED, Vector3(1, 0, 0))
		# landing gear: legs down on the ground, pads tucked under the hull in flight
		for e: Array in [[2.6, 0.8, 0.75], [-3.4, 0.7, 1.15]]:
			var x: float = e[0]
			var y: float = e[1]
			var z0: float = e[2]
			if ld > 0.5:
				L.rod(pt, T, Vector3(x, s * y, z0), Vector3(x + 0.1, s * (y + 0.35), 0.12), 0.08, L.rp(STEEL_D), 5)
				L.bx(pt, T, x - 0.25, x + 0.45, s * (y + 0.35) - 0.2, s * (y + 0.35) + 0.2, 0.0, 0.12, L.rp(VB_PAD))
			else:
				L.bx(pt, T, x - 0.25, x + 0.45, s * y - 0.18, s * y + 0.18, z0 - 0.12, z0, L.rp(VB_PAD))
	# dorsal team stripe along the spine
	M.dpoly(pt, T, [Vector3(1.5, -0.25, 2.47), Vector3(1.5, 0.25, 2.47), Vector3(-4.0, 0.2, 2.44), Vector3(-4.0, -0.2, 2.44)], TEAMG, Vector3(0, 0, 1), true)
	# tandem canopy
	var cn := M.part(S, 2)
	M.loft(cn, T, [[6.1, _hex(0.22, 1.82, 0.1)], [5.0, _hex(0.55, 2.12, 0.26)], [3.0, _hex(0.6, 2.22, 0.3)], [2.2, _hex(0.42, 2.25, 0.2)]], L.rp(VB_GLASS), {"glass": true})
	M.dline(cn, T, Vector3(4.1, -0.6, 2.35), Vector3(4.1, 0.6, 2.35), VB_DARK, Vector3(0, 0, 1))
	M.dline(cn, T, Vector3(6.0, 0.0, 1.95), Vector3(2.2, 0.0, 2.46), VB_DARK, Vector3(0, 0, 1))
	# chin cannon turret, ventral searchlight, sensor
	L.cylz(pt, T, 5.8, 0.0, 0.5, 0.85, 0.32, dk, 10)
	var Tg := T
	if not a.is_empty():
		Tg = RV._piv(T, Vector3(5.8, 0.0, 0.62), _f(a, "scan") * 1.5, -_f(a, "elev") * 0.4)
	RV._gun(pt, Tg, Vector3(6.0, 0.0, 0.62), Vector3(8.0, 0.0, 0.55), 0.07, L.rp(Color8(40, 40, 36)), 5, a, 0.3)
	L.cylf(pt, Tg, 6.5, 6.9, 0.11, 0.6, L.rp(Color8(40, 40, 36)), 8)                                     # muzzle brake housing
	if _f(a, "smoke") > 0.0:
		RV._smoke(pt, Tg, Vector3(7.9, 0.0, 0.6), _f(a, "smoke"), 1.4)
	L.cylz(pt, T, 3.4, 0.0, 0.62, 0.8, 0.22, L.rp(DARK), 8)
	_disc(pt, T, Vector3(3.4, 0.0, 0.61), 0.14, Color8(250, 246, 214), 8)
	M.dpx(pt, T, Vector3(7.0, 0.0, 1.2), LENS, Vector3(1, 0, 0))
	if _hd(a):
		_vb_hd(S, T, a, tilt)
	_damage(pt, T, a, [[Vector3(2.0, 1.1, 1.7), Vector3(0, 1, 0.3)], [Vector3(-2.5, -1.0, 1.9), Vector3(0, -1, 0.3)], [Vector3(-0.5, 0.0, 2.48), Vector3(0, 0, 1)]],
		Vector3(-1.6, 0.5, 3.6), 1.6)


static func _vb_hd(S: Array, T: Dictionary, a: Dictionary, tilt: float) -> void:
	var pt := M.part(S, 2)
	var rv := Color8(150, 138, 110)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.4)
		_dots(pt, T, Vector3(5.6, s * 0.88, 2.0), Vector3(-4.2, s * 0.72, 2.3), 22, rv, Vector3(0, s, 0.7))   # upper facet rivets
		_dots(pt, T, Vector3(5.6, s * 0.95, 1.25), Vector3(-4.2, s * 0.88, 1.45), 22, rv, Vector3(0, s, -0.2))
		_panel(pt, T, Vector3(4.2, s * 1.1, 1.45), Vector3(1.0, 0, 0), Vector3(0, -s * 0.25, 0.55), VB_DARK, nl)   # crew access panel
		_panel(pt, T, Vector3(-3.6, s * 0.95, 1.6), Vector3(1.2, 0, 0), Vector3(0, -s * 0.2, 0.5), VB_DARK, nl)
		_grille(pt, T, Vector3(-0.6, s * 1.08, 1.75), Vector3(1.4, 0, 0), Vector3(0, -s * 0.2, 0.42), 7, Color8(40, 36, 30), nl)   # engine intake grille
		M.dpoly(pt, T, [Vector3(-1.8, s * 0.42, 2.47), Vector3(-1.8, s * 0.62, 2.46), Vector3(-4.2, s * 0.45, 2.44), Vector3(-4.2, s * 0.3, 2.44)], STAIN,
			Vector3(0, 0, 1))                                                                            # exhaust soot behind the stacks
		M.dpoly(pt, T, [Vector3(-1.35, s * 0.36, 2.36), Vector3(-1.35, s * 0.64, 2.36), Vector3(-1.35, s * 0.64, 2.56), Vector3(-1.35, s * 0.36, 2.56)],
			Color(0.06, 0.05, 0.04, 0.6), Vector3(1, 0, 0))                                             # stack heat discolouring
		M.dline(pt, T, Vector3(5.0, s * 0.55, 1.95), Vector3(5.0, s * 0.6, 2.25), VB_DARK, nl)           # glazing frames
		M.dline(pt, T, Vector3(3.0, s * 0.6, 2.05), Vector3(3.0, s * 0.62, 2.35), VB_DARK, nl)
		M.dline(pt, T, Vector3(6.0, s * 0.3, 1.85), Vector3(2.2, s * 0.62, 2.1), VB_DARK, nl)            # canopy sill
		for i in 3:                                                                                         # white hull number
			M.dline(pt, T, Vector3(5.4 - 0.22 * i, s * 1.0, 1.5), Vector3(5.4 - 0.22 * i, s * 0.95, 1.72), WHITE, nl)
		for e: Array in [[VB_SIDE, 0.86], [VB_TAIL, 0.66]]:                                                 # duct lip rivets and hazard marks
			var dc: Vector3 = e[0]
			var cc := Vector3(dc.x, s * dc.y, dc.z)
			var Td := RV._piv(T, cc, 0.0, tilt)
			var r: float = float(e[1]) + 0.2
			for i in 16:
				var t := TAU * i / 16.0
				M.dpx(pt, Td, cc + Vector3(cos(t) * r, sin(t) * r, 0.33), rv, Vector3(0, 0, 1))
			M.dpoly(pt, Td, [cc + Vector3(r + 0.02, -0.12, 0.1), cc + Vector3(r + 0.02, 0.12, 0.1), cc + Vector3(r + 0.02, 0.0, -0.12)], AMBER, Vector3(1, 0, 0))
	for x: float in [3.0, 0.6, -2.0, -3.3]:                                                                 # spine seams
		M.dline(pt, T, Vector3(x, -0.5, 2.47), Vector3(x, 0.5, 2.47), VB_DARK, Vector3(0, 0, 1))


# ------------------------------------------------------------------ strike drone (bomber multirotor with a tail)
## Long carbon fuselage carrying the drop rack, four rotors on an X frame, twin canted tail fins that weathervane
## it into the wind in forward flight (the old picture's silhouette).
const SD_ARMS := [Vector3(0.55, 0.62, 0.42), Vector3(0.55, -0.62, 0.42), Vector3(-0.5, 0.62, 0.42), Vector3(-0.5, -0.62, 0.42)]
static func _sd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var c := Vector3(0.0, 0.0, 0.35)
	var Tb := _bt(T, a, float(ALT.sd), c)
	if not _so(a):
		_sd_body(S, Tb, a)
	if a.has("spin_off") and not a.has("spin"):
		return
	var rp := M.part(S, 3)
	for i in 4:
		var m: Vector3 = SD_ARMS[i] + Vector3(0, 0, 0.16)
		var dirn := 1.0 if i == 0 or i == 3 else -1.0                                                   # diagonal pairs counter-rotate
		RV._spin12(rp, Tb, m, Vector3(1, 0, 0), Vector3(0, dirn, 0), 0.34, _ph(a) * PI + 0.4 * i, 2, Vector3(0, 0, 1))


static func _sd_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var bd: Array = L.rp(SD_BODY)
	var cb: Array = L.rp(SD_CARB)
	M.loft(pt, T, [[0.75, _ell(0.05, 0.33, 0.05, 8)], [0.5, _ell(0.15, 0.34, 0.12, 8)], [-0.3, _ell(0.16, 0.36, 0.13, 8)], [-0.95, _ell(0.07, 0.42, 0.06, 8)]], bd)
	L.bx(pt, T, -0.35, 0.15, -0.1, 0.1, 0.46, 0.53, cb)                                                 # battery pack
	M.dpoly(pt, T, [Vector3(-0.32, -0.08, 0.535), Vector3(0.12, -0.08, 0.535), Vector3(0.12, 0.08, 0.535), Vector3(-0.32, 0.08, 0.535)], TEAMG, Vector3(0, 0, 1), true)
	M.dline(pt, T, Vector3(0.5, 0.0, 0.47), Vector3(-0.9, 0.0, 0.49), Color8(50, 54, 46), Vector3(0, 0, 1))   # spine seam
	L.cylz(pt, T, 0.62, 0.0, 0.16, 0.28, 0.07, L.rp(DARK), 8)                                           # camera gimbal
	M.dpx(pt, T, Vector3(0.7, 0.0, 0.22), LENS, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(-0.2, 0.0, 0.52), Vector3(-0.3, 0.0, 0.72), 0.015, cb, 3)                      # data-link antenna
	for s: float in [-1.0, 1.0]:                                                                         # twin canted tail fins
		M.prism(pt, T, [Vector3(-0.55, s * 0.06, 0.45), Vector3(-0.95, s * 0.05, 0.45), Vector3(-1.12, s * 0.36, 1.0), Vector3(-0.82, s * 0.34, 1.02)],
			Vector3(0, -s * 0.03, 0), L.rp(SD_FIN))
		L.rod(pt, T, Vector3(0.2, s * 0.1, 0.26), Vector3(0.22, s * 0.3, 0.0), 0.015, cb, 3)            # landing legs
		L.rod(pt, T, Vector3(-0.3, s * 0.1, 0.26), Vector3(-0.32, s * 0.3, 0.0), 0.015, cb, 3)
		M.dline(pt, T, Vector3(0.3, s * 0.3, 0.0), Vector3(-0.4, s * 0.3, 0.0), Color8(40, 42, 40))
	for i in 4:                                                                                          # carbon arms, motors, prop guards
		var m: Vector3 = SD_ARMS[i]
		L.rod(pt, T, Vector3(m.x * 0.4, signf(m.y) * 0.1, 0.4), m, 0.035, cb, 4)
		L.cylz(pt, T, m.x, m.y, m.z, m.z + 0.14, 0.06, L.rp(Color8(60, 62, 60)), 8)
		_ringz(pt, T, m + Vector3(0, 0, 0.15), 0.38, SD_GUARD, 14)
		M.dpx(pt, T, m + Vector3(0.0, signf(m.y) * 0.08, 0.06), RED if m.y < 0.0 else Color8(90, 220, 110), Vector3(0, signf(m.y), 0))   # nav lights
	# drop rack with four grenades under the belly; release lets one go, trail follows it down
	var dp := _f(a, "drop")
	var gone := 1 if (dp > 0.0 or _f(a, "bay") > 0.0) else 0
	L.bx(pt, T, -0.2, 0.22, -0.16, 0.16, 0.2, 0.25, cb)
	var gc: Array = L.rp(Color8(104, 112, 78))
	for j in 4:
		var y := -0.12 + 0.08 * j
		if j < gone:
			M.dline(pt, T, Vector3(0.0, y, 0.2), Vector3(0.06, y + 0.02, 0.12), STEEL)                     # open release claw
			continue
		L.cylf(pt, T, -0.14, 0.1, 0.035, 0.15, gc, 6, {}, -1.0, y)
		L.cylf(pt, T, 0.1, 0.15, 0.035, 0.15, gc, 6, {}, 0.01, y)
	if dp > 0.0:
		var z := maxf(0.1 - 0.5 * dp, -0.2)
		var x := 0.3 * dp * _f(a, "move")
		L.cylf(pt, T, x - 0.12, x + 0.1, 0.045, z, gc, 6, {}, -1.0, -0.12)
		L.cylf(pt, T, x + 0.1, x + 0.16, 0.045, z, gc, 6, {}, 0.01, -0.12)
		M.dline(pt, T, Vector3(x - 0.15, -0.18, z), Vector3(x - 0.15, -0.06, z), STEEL)                  # tail fins
		if _f(a, "trail") > 0.0:
			M.dline(pt, T, Vector3(x - 0.05, -0.12, z + 0.08), Vector3(x * 0.3, -0.12, 0.1), Color(0.85, 0.85, 0.8, 0.4))
	if _f(a, "flash") > 0.0:
		RV._flash(pt, T, Vector3(0.0, 0.0, 0.12), Vector3(0, 0, -1), _f(a, "flash") * 0.3)
	if _hd(a):
		_sd_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(0.1, 0.15, 0.36), Vector3(0, 1, 0.3)]], Vector3(-0.2, 0.0, 0.5), 0.3)


static func _sd_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for i in 4:                                                                                             # carbon weave highlight on the arms
		var m: Vector3 = SD_ARMS[i]
		M.dline(pt, T, Vector3(m.x * 0.4, signf(m.y) * 0.1, 0.44), m + Vector3(0, 0, 0.035), Color8(70, 76, 72), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(0.45, s * 0.15, 0.38), Vector3(-0.3, s * 0.16, 0.4), Color8(46, 50, 42), Vector3(0, s, 0.2))   # hull seam
		_dots(pt, T, Vector3(0.4, s * 0.15, 0.32), Vector3(-0.3, s * 0.16, 0.34), 5, Color8(120, 126, 110), Vector3(0, s, 0.2))
	_grille(pt, T, Vector3(-0.3, -0.07, 0.536), Vector3(0.3, 0, 0), Vector3(0, 0.14, 0), 4, Color8(24, 26, 24), Vector3(0, 0, 1))   # battery vents
	M.dpx(pt, T, Vector3(0.72, 0.03, 0.24), Color8(230, 250, 240), Vector3(1, 0, 0))                          # lens glint


static func _md_hd(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	for i in 8:                                                                                             # dome panel seams and band rivets
		var t := TAU * (i + 0.5) / 8.0
		M.dline(pt, T, Vector3(cos(t) * 0.6, sin(t) * 0.6, 0.8), Vector3(cos(t) * 0.43, sin(t) * 0.43, 1.13), MD_DARK, Vector3(cos(t), sin(t), 0.5))
		M.dpx(pt, T, Vector3(cos(t) * 0.61, sin(t) * 0.61, 0.76), Color8(150, 156, 160), Vector3(cos(t), sin(t), 0))
	_grille(pt, T, Vector3(-0.61, -0.2, 0.55), Vector3(0, 0.4, 0), Vector3(0, 0, 0.1), 4, Color8(20, 22, 24), Vector3(-1, 0, 0))   # cooling vent
	for i in 4:                                                                                             # hazard stripes on the pod arms
		var t := PI * 0.25 + PI * 0.5 * i
		var p := Vector3(cos(t) * 0.72, sin(t) * 0.72, 1.33)
		M.dpx(pt, T, p, AMBER, Vector3(0, 0, 1))
		M.dpx(pt, T, p + Vector3(cos(t) * 0.08, sin(t) * 0.08, 0.06), MD_DARK, Vector3(0, 0, 1))


# ------------------------------------------------------------------ turret maintenance drone (quad rotor, dome core, two tool arms)
## Dome core with a cyan status band, four rotor pods raised on swept arms above it (the old picture), the green
## repair cross on the cap, and two folding tool arms underneath (welding torch, gripper) after the PRODRONE
## PD6B-AW-ARM: folded in flight, reaching down to the turret in work.
const MD_POD := 0.95
static func _md(S: Array, T: Dictionary, a: Dictionary) -> void:
	var g := _f(a, "gait")
	var c := Vector3(0.0, 0.0, 0.9)
	var a2 := a.duplicate()
	if a.has("gait"):                                                                                    # hover drift: bob and lean into the travel
		a2["blift"] = 0.08 * sin(TAU * g)
		a2["bpitch"] = 0.12 + 0.03 * cos(TAU * g)
		a2["broll"] = 0.05 * sin(TAU * g + 0.8)
	var Tb := _bt(T, a2, float(ALT.md), c)
	if not _so(a):
		_md_body(S, Tb, a)
	if a.has("spin_off") and not a.has("spin"):
		return
	var fp := M.part(S, 3)
	var rr := _ph(a) if (a.has("spin") or a.has("idle") or a.has("move") or a.has("work")) else 0.0   # a shot pose keeps the idle prop picture
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var dirn := 1.0 if i % 2 == 0 else -1.0
		RV._spin12(fp, Tb, Vector3(cos(t) * MD_POD, sin(t) * MD_POD, 1.72), Vector3(1, 0, 0), Vector3(0, dirn, 0), 0.34, rr * PI + 0.5 * i, 2,
			Vector3(0, 0, 1), Color8(40, 44, 48))


static func _md_body(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sh: Array = L.rp(MD_SHELL)
	var dk: Array = L.rp(MD_DARK)
	L.cylz(pt, T, 0.0, 0.0, 0.45, 0.62, 0.5, dk, 14, {}, 0.6)                                            # belly pan
	L.cylz(pt, T, 0.0, 0.0, 0.62, 0.78, 0.6, L.rp(Color8(40, 52, 56)), 16)                                # status band
	_ringz(pt, T, Vector3(0, 0, 0.7), 0.61, MD_CYAN, 18)
	_ringz(pt, T, Vector3(0, 0, 0.66), 0.61, Color(MD_CYAN.r, MD_CYAN.g, MD_CYAN.b, 0.55), 18)
	L.cylz(pt, T, 0.0, 0.0, 0.78, 1.15, 0.6, sh, 16, {}, 0.42)                                            # dome
	L.cylz(pt, T, 0.0, 0.0, 1.15, 1.28, 0.42, L.rp(MD_CAP), 14, {}, 0.3)                                  # light cap
	_disc(pt, T, Vector3(0, 0, 1.285), 0.3, TEAMG, 14, true)
	for e: Array in [[0.07, 0.22], [0.22, 0.07]]:                                                         # green repair cross on a mast light
		var hx: float = e[0]
		var hy: float = e[1]
		M.dpoly(pt, T, [Vector3(hx, -hy, 1.55), Vector3(hx, hy, 1.55), Vector3(-hx, hy, 1.55), Vector3(-hx, -hy, 1.55)], MD_GREEN, Vector3(0, 0, 1))
	L.rod(pt, T, Vector3(0, 0, 1.28), Vector3(0, 0, 1.54), 0.03, L.rp(MD_CAP), 4)
	L.cylf(pt, T, 0.45, 0.62, 0.1, 0.92, dk, 8)                                                           # sensor eye
	M.dpx(pt, T, Vector3(0.63, 0.0, 0.92), MD_CYAN, Vector3(1, 0, 0))
	for x: float in [-0.3, 0.3]:
		M.dline(pt, T, Vector3(x, -0.58, 0.8), Vector3(x * 0.7, -0.42, 1.12), Color8(46, 50, 54), Vector3(0, -1, 0.4))
		M.dline(pt, T, Vector3(x, 0.58, 0.8), Vector3(x * 0.7, 0.42, 1.12), Color8(46, 50, 54), Vector3(0, 1, 0.4))
	for i in 4:                                                                                           # swept arms up to the rotor pods
		var t := PI * 0.25 + PI * 0.5 * i
		var p0 := Vector3(cos(t) * 0.45, sin(t) * 0.45, 1.05)
		var p1 := Vector3(cos(t) * MD_POD, sin(t) * MD_POD, 1.55)
		L.rod(pt, T, p0, p1, 0.05, sh, 5)
		L.cylz(pt, T, p1.x, p1.y, 1.45, 1.68, 0.11, dk, 8, {}, 0.08)                                       # motor pod
		M.dpx(pt, T, p1 + Vector3(0, 0, -0.12), MD_CYAN if i < 2 else Color8(240, 80, 60))
		L.rod(pt, T, Vector3(cos(t) * 0.45, sin(t) * 0.45, 0.5), Vector3(cos(t) * 0.62, sin(t) * 0.62, 0.05), 0.025, dk, 3)   # landing legs
	# two tool arms under the core: starboard welding torch, port gripper
	# a shot (fire12) reaches out with the arms (rec 1 = full reach) and folds them back as the weld smoke rises;
	# reload12 opens the cap magazine and the torch arm swings up to take a fresh gas cartridge from it.
	var wk := clampf(maxf(_f(a, "work") - 0.15 * _f(a, "rec"), _f(a, "rec")), 0.0, 1.0)
	var rl := _f(a, "reload")
	var ldv := _f(a, "ld")
	var up := sin(PI * ldv) * rl                                                                         # torch arm raised to the magazine
	var ar: Array = L.rp(Color8(86, 91, 97))
	var tgt := Vector3(1.35, 0.0, 0.1)
	var tips: Array = []
	if rl > 0.0:                                                                                          # cap magazine hatch open, cartridge travels to the torch
		var hp := Vector3(0.0, 0.42, 1.2)
		M.dpoly(pt, T, [hp + Vector3(-0.2, 0, -0.12), hp + Vector3(0.2, 0, -0.12), hp + Vector3(0.2, 0.28, 0.12), hp + Vector3(-0.2, 0.28, 0.12)],
			AMBER, Vector3(0, 1, 0.6))
		M.dpoly(pt, T, [hp + Vector3(-0.14, -0.02, -0.08), hp + Vector3(0.14, -0.02, -0.08), hp + Vector3(0.14, -0.02, 0.06), hp + Vector3(-0.14, -0.02, 0.06)],
			HOLE, Vector3(0, 1, 0.3))
		var cp := hp.lerp(Vector3(0.9, 0.55, 0.75), ldv) + Vector3(0, 0, 0.35 * sin(PI * ldv))
		L.rod(pt, T, cp - Vector3(0.18, 0, 0), cp + Vector3(0.18, 0, 0), 0.1, L.rp(OCHRE), 8)
		M.dpx(pt, T, cp + Vector3(0.2, 0, 0), RED)
	for s: float in [-1.0, 1.0]:
		var sh0 := Vector3(0.25, s * 0.3, 0.5)
		var el := Vector3(0.1, s * 0.45, 0.25).lerp(Vector3(0.7, s * 0.4, 0.3), wk)
		var wr := Vector3(0.45, s * 0.35, 0.3).lerp(Vector3(1.15, s * 0.18, 0.05), wk)
		if s > 0.0 and up > 0.0:
			el = el.lerp(Vector3(0.45, 0.7, 0.75), up)
			wr = wr.lerp(Vector3(0.85, 0.6, 0.85), up)
		L.cylr(pt, T, sh0.x, sh0.z, s * 0.24, s * 0.36, 0.07, dk, 8)
		L.rod(pt, T, sh0, el, 0.045, ar, 5)
		L.cylz(pt, T, el.x, el.y, el.z - 0.05, el.z + 0.05, 0.06, dk, 6)
		L.rod(pt, T, el, wr, 0.04, ar, 5)
		var dirt := (wr - el).normalized()
		if s > 0.0:                                                                                       # welding torch with nozzle
			L.rod(pt, T, wr, wr + dirt * 0.2, 0.055, dk, 6)
			L.rod(pt, T, wr + dirt * 0.2, wr + dirt * 0.3, 0.025, L.rp(OCHRE), 4)
		else:                                                                                             # gripper: two fingers, open in work
			var sd := dirt.cross(Vector3(0, 0, 1)).normalized()
			var op := 0.04 + 0.06 * wk
			L.rod(pt, T, wr, wr + dirt * 0.18 + sd * op, 0.02, L.rp(MD_CAP), 3)
			L.rod(pt, T, wr, wr + dirt * 0.18 - sd * op, 0.02, L.rp(MD_CAP), 3)
		tips.append(wr + dirt * 0.3)
	var smk := _f(a, "smoke")
	if smk > 0.05:                                                                                        # weld smoke rising off the turret
		for j in 2:
			RV._puff(pt, T, tgt + Vector3(-0.1 * j, 0.08 * j, 0.05 + 0.2 * j), clampf(smk * (0.6 + 0.3 * j), 0.0, 1.0), 1.5)
	if wk > 0.5 or _f(a, "flash") > 0.3:                                                                  # repair beams onto the turret
		var bc := Color(MD_CYAN.r, MD_CYAN.g, MD_CYAN.b, 0.85)
		for tp: Vector3 in tips:
			M.dline(pt, T, tp, tgt, bc)
		var fl := 0.4 + 0.6 * absf(sin(TAU * (_f(a, "t") + _f(a, "flash") * 0.3)))
		_disc(pt, T, tgt + Vector3(0, 0, 0.02), 0.12 * fl + 0.05, Color(0.92, 1.0, 1.0, 0.9), 8)
		for j in 3:                                                                                       # sparks
			var t := TAU * j / 3.0 + _f(a, "t") * 5.0
			M.dpx(pt, T, tgt + Vector3(cos(t) * 0.25 * fl, sin(t) * 0.25 * fl, 0.15 + 0.1 * j), HOT)
	if _hd(a):
		_md_hd(S, T, a)
	_damage(pt, T, a, [[Vector3(0.2, 0.5, 0.95), Vector3(0, 1, 0.4)], [Vector3(-0.3, -0.55, 0.85), Vector3(0, -1, 0.3)]], Vector3(-0.2, 0.2, 1.3), 0.5)


# ------------------------------------------------------------------ entry points (scaled to the old picture's size)
## Model scale against true metres, so each unit fits its old cell at about the old picture's size (scale_note).
const SC := {"tg": 1.0, "cd": 1.0, "vb": 1.0, "sd": 1.0, "md": 1.0}


static func _scaled(S: Array, T: Dictionary, k: float, fn: Callable) -> void:
	if k == 1.0:
		fn.call(S, T)
		return
	CM._place(fn, S, T, k, Vector3.ZERO)


static func transport_gunship(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(S, T, float(SC.tg), func(S2: Array, T2: Dictionary) -> void: _tg(S2, T2, a))


static func conductor(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(S, T, float(SC.cd), func(S2: Array, T2: Dictionary) -> void: _cd(S2, T2, a))


static func vanta_b(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(S, T, float(SC.vb), func(S2: Array, T2: Dictionary) -> void: _vb(S2, T2, a))


static func strike_drone(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(S, T, float(SC.sd), func(S2: Array, T2: Dictionary) -> void: _sd(S2, T2, a))


static func maint_drone(S: Array, T: Dictionary, a := {}) -> void:
	_scaled(S, T, float(SC.md), func(S2: Array, T2: Dictionary) -> void: _md(S2, T2, a))
