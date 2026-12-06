## REBUILD12 models of lane rb_xwheel (docs/g12/REBUILD12_CONTRACT.md): the ten Shadow Coalition wheeled vehicles.
## Metres; x forward, y right, z up. The pipeline (tools/art/g12_rb.gd) applies the body keys (lift, pitch, roll,
## yaw); these models read the part keys: D (metres travelled: wheels turn by D / r), steer / turn (front wheels
## steer, body rolls on its springs), bump (each wheel on its own suspension travel), rec / flash / smoke / fire,
## ld / elev (reload), scan / sway / exh / t (idle), bay (unload), damaged, hk (2 = hi-def detail).
##   Pickup technicals (five fits): Toyota Land Cruiser 79 single-cab pickup, the commonest technical.
##   Ghost runner: Polaris DAGOR-type ultra-light strike vehicle with a sensor mast and a pintle HMG.
##   Stealth APC: Pandur I 6x6 layout under faceted low-observable panels and wheel skirts, rear troop ramp.
##   Shock / recovery / drone-carrier trucks: Ural-4320 6x6 chassis (drawn at 0.84, see scale_note).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const R_LC79 := "Toyota Land Cruiser 79 single cab: 5235 x 1800 x 1970 mm, 3180 mm wheelbase, 235 mm clearance - https://toyotarwanda.com/en/range/toyota-rwanda/land-cruiser-79"
const R_LC70 := "Toyota Land Cruiser 70 series as a technical (bed-mounted weapons, ZU-23-2 on a 70-series) - https://en.wikipedia.org/wiki/Toyota_Land_Cruiser_70"
const R_TECH := "Technical: pickup with a machine gun, AA gun, recoilless rifle or rocket launcher on the bed - https://www.globalsecurity.org/military/world/para/technical.htm"
const R_GWOT := "Land Cruisers of the GWOT: DShK on a rear-bed mount, ring mounts, gun shields - https://www.recoilweb.com/land-cruisers-of-gwot-a-look-at-the-iconic-vehicles-of-americas-forever-wars-185680.html"
const R_DAGOR := "Polaris DAGOR ultra-light combat vehicle: 4.52 x 1.88 x 1.84 m, roll cage, pintle weapon - https://www.army-technology.com/projects/polaris-dagor-ultra-light-combat-vehicle/"
const R_DAGOR2 := "Polaris DAGOR specifications (178 in long, 74 in wide) - https://military.polaris.com/en-us/dagor-military-tan/specs/"
const R_PANDUR := "Pandur I 6x6 APC: 5.7 x 2.5 x 1.82 m, 2 + 8 troops, rear access - https://en.wikipedia.org/wiki/Pandur_I_(6%C3%976)"
const R_URAL := "Ural-4320 6x6: 7366 mm long, 2500 mm wide, bonneted cab, single tyres on a rear tandem - https://en.wikipedia.org/wiki/Ural-4320"
const R_KTL := "Ural-375E KET-L recovery vehicle: front and rear winches and a jib crane on a 6x6 - https://en.wikipedia.org/wiki/Ural-375"
const R_SWARM := "6x6 Dongfeng Mengshi drone-swarm launcher (CAEIT, 48 tubes) and canister launchers - https://www.twz.com/drone-swarm-launcher-truck-displayed-at-chinas-big-arms-expo"
const R_RHM := "Rheinmetall FV-014 loitering munitions launched from a moving HX truck - https://www.twz.com/land/rheinmetall-launches-new-containerized-loitering-munition-from-moving-truck"

const TRUCK_NOTE := "Ural-4320 is 7.37 x 2.5 m: at true scale it spans 83 px on the screen-horizontal heading (11.3 px per metre of length), more than the 74 px the 80 px cell leaves inside a 3 px margin. Modelled at true size and drawn at 0.78 (5.7 m)."

const UNITS := {
	"x_technical_mg": {"cell": "auto", "fn": "technical_mg", "kind": "wheel", "weapon": "mg", "muzzle": Vector3(-0.02, 0.0, 2.24), "rec_m": 0.05,
		"wheel_r": 0.39, "wheel_sym": 3, "kick12": 0.03, "off": [-1, -7],
		"refs": [R_LC79, R_GWOT, R_TECH], "scale_note": "True size (Land Cruiser 79 pickup, 5.2 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the cell is larger than the old 80x64 so no frame is cut at its edge."},
	"x_technical_aa": {"cell": "auto", "fn": "technical_aa", "off": [-1, -7], "kind": "wheel", "weapon": "ac", "muzzle": Vector3(0.22, 0.0, 2.6), "rec_m": 0.08,
		"wheel_r": 0.39, "wheel_sym": 3,
		"refs": [R_LC70, R_LC79, R_TECH], "scale_note": "True size (Land Cruiser 79 pickup, 5.2 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the cell is larger than the old 80x64 so no frame is cut at its edge."},
	"x_technical_mortar": {"cell": "auto", "fn": "technical_mortar", "off": [-1, -7], "kind": "wheel", "weapon": "mortar", "muzzle": Vector3(-0.92, 0.0, 2.2), "rec_m": 0.1,
		"own_fx": true, "wheel_r": 0.39, "wheel_sym": 3,
		"refs": [R_LC79, R_TECH], "scale_note": "True size (Land Cruiser 79 pickup, 5.2 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the cell is larger than the old 80x64 so no frame is cut at its edge."},
	"x_technical_recoilless": {"cell": "auto", "fn": "technical_recoilless", "off": [-1, -7], "kind": "wheel", "weapon": "recoilless", "muzzle": Vector3(0.08, 0.0, 2.27), "rec_m": 0.04,
		"own_fx": true, "wheel_r": 0.39, "wheel_sym": 3,
		"refs": [R_LC79, R_TECH, R_GWOT], "scale_note": "True size (Land Cruiser 79 pickup, 5.2 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the cell is larger than the old 80x64 so no frame is cut at its edge."},
	"x_technical_rocket": {"cell": "auto", "fn": "technical_rocket", "off": [-1, -7], "kind": "wheel", "weapon": "rocket", "muzzle": Vector3(-0.92, 0.0, 1.95), "rec_m": 0.0,
		"own_fx": true, "wheel_r": 0.39, "wheel_sym": 3,
		"refs": [R_LC79, R_TECH], "scale_note": "True size (Land Cruiser 79 pickup, 5.2 m). Owner decision 2026-12-05 (\"Yes, larger cells\"): the cell is larger than the old 80x64 so no frame is cut at its edge."},
	"x_ghost_runner": {"fn": "ghost_runner", "off": [1, -6], "kind": "wheel", "weapon": "mg", "muzzle": Vector3(0.82, 0.0, 2.0), "rec_m": 0.05,
		"wheel_r": 0.42, "wheel_sym": 3,
		"refs": [R_DAGOR, R_DAGOR2], "scale_note": ""},
	"x_stealth_apc": {"cell": "auto", "fn": "stealth_apc", "off": [-1, -7], "scale": 1.0, "kind": "wheel", "weapon": "mg", "muzzle": Vector3(1.62, 0.0, 2.03), "rec_m": 0.05,
		"wheel_r": 0.55, "wheel_sym": 3,
		"refs": [R_PANDUR], "scale_note": "True size: Pandur I, 5.7 x 2.5 m. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell touched its near end on the head-on rows and held the rebuild to 0.94; the cell is now sized to the vehicle."},
	"x_shock_truck": {"cell": "auto", "fn": "shock_truck", "off": [-1, -7], "kind": "wheel", "weapon": "mg", "muzzle": Vector3(0.05, 0.0, 3.2), "rec_m": 0.05,
		"wheel_r": 0.6, "wheel_sym": 3, "scale": 0.82,
		"refs": [R_URAL, R_TECH], "scale_note": "Drawn at 0.82 of a Ural-4320 (7.4 m), the size the other factions' tanks are drawn at. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell held the rebuild to 0.78; the cell is now sized to the truck."},
	"x_recovery_truck": {"cell": "auto", "fn": "recovery_truck", "off": [-1, -7], "kind": "wheel", "weapon": "none",
		"wheel_r": 0.6, "wheel_sym": 3, "scale": 0.82,
		"frames": {"fire": {"work": 1.0}, "recoil": {"work": 0.6}},
		"refs": [R_URAL, R_KTL], "scale_note": "Drawn at 0.82 of a Ural-4320 (7.4 m), the size the other factions' tanks are drawn at. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell held the rebuild to 0.78; the cell is now sized to the truck."},
	"x_ghost_drone_carrier": {"cell": "auto", "fn": "drone_carrier", "off": [-1, -7], "kind": "wheel", "weapon": "rocket", "muzzle": Vector3(-1.9, 0.0, 2.75), "rec_m": 0.0,
		"own_fx": true, "kick12": 0.02, "kick_pitch": 0.004, "wheel_r": 0.6, "wheel_sym": 3, "scale": 0.82,
		"frames": {"fire": {"fire": 0.3, "flash": 1.0}},
		"refs": [R_URAL, R_SWARM, R_RHM], "scale_note": "Drawn at 0.82 of a Ural-4320 (7.4 m), the size the other factions' tanks are drawn at. Owner decision 2026-12-05 (\"Yes, larger cells\"): the old 80x64 cell held the rebuild to 0.78; the cell is now sized to the truck."},
}

# palettes sampled from the old pictures (lit / shade)
const TAN := Color8(129, 121, 97)
const TAN_D := Color8(80, 77, 54)
const GRY := Color8(76, 82, 82)
const GRY_D := Color8(43, 49, 50)
const BLK := Color8(39, 42, 43)
const BLK_D := Color8(22, 24, 26)
const RUBBER := Color8(28, 28, 27)
const STEEL := Color8(128, 132, 130)
const STEEL_D := Color8(70, 74, 72)
const GUN := Color8(40, 42, 42)
const CYAN := Color8(96, 186, 196)
const LAMP := Color8(234, 222, 160)
const AMBER := Color8(226, 150, 58)
const RED := Color8(170, 40, 34)
const CLOTH := Color8(70, 68, 56)
const VEST := Color8(50, 52, 44)
const SKIN := Color8(146, 108, 80)
const SCARF := Color8(118, 106, 84)
const CAN := Color8(78, 86, 58)
const WOOD := Color8(112, 88, 58)
const HOT := Color8(255, 196, 90)
const WHITE := Color8(255, 246, 220)
const FIRE := Color8(240, 130, 40)
const SOOT := Color8(26, 24, 22)
const TEAMC := Color8(200, 40, 40)


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func _hd(a: Dictionary) -> bool:
	return _f(a, "hk", 1.0) >= 2.0


static func _moving(a: Dictionary) -> bool:
	return a.has("D") or a.has("move")


static func _piv(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0, lift := 0.0) -> Dictionary:
	if yaw == 0.0 and pitch == 0.0 and roll == 0.0 and lift == 0.0:
		return T
	return M.sub(M.sub(T, c + Vector3(0, 0, lift), yaw, pitch, roll), -c)


## Sprung body on its axles: heave and pitch over the bumps while moving, roll toward the outside of a turn.
static func _body(T: Dictionary, a: Dictionary, zc: float) -> Dictionary:
	var D := _f(a, "D")
	var mv := _moving(a)
	var heave := 0.018 * sin(D * 2.9 + 0.7) if mv else 0.0
	var pit := 0.012 * sin(D * 2.3) if mv else 0.0
	var rl := 0.04 * _f(a, "turn") + (0.008 * sin(D * 3.3) if mv else 0.0)
	return _piv(T, Vector3(0, 0, zc), 0.0, pit, rl, heave)


# ------------------------------------------------------------------ wheels
## One off-road tyre on its rim at hub (x, y, r + bz), steered by st (rad); tread lugs, rim holes and lug nuts turn
## by spin = -D / r (6-fold and 18 lugs: the wheel looks the same every third of a turn, wheel_sym 3).
static func _wheel(S: Array, T: Dictionary, x: float, y: float, r: float, ww: float, st: float, spin: float, bz: float,
		rim: Color, hd: bool) -> void:
	var s := signf(y)
	var Tw := M.sub(T, Vector3(x, y, r + bz), st)
	var pt := M.part(S, 0)
	L.cylr(pt, Tw, 0.0, 0.0, -ww * 0.5, ww * 0.5, r, L.rp(RUBBER), 18, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * ww * 0.5, s * (ww * 0.5 + 0.015), r * 0.64, L.rp(rim), 12, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * (ww * 0.5 + 0.015), s * (ww * 0.5 + 0.07), r * 0.22, L.rp(rim.lightened(0.18)), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := s * (ww * 0.5 + 0.02)
	for i in 6:
		var t := spin + TAU * i / 6.0
		M.dpx(pt, Tw, Vector3(cos(t) * r * 0.48, yy, sin(t) * r * 0.48), rim.darkened(0.55), nl)          # rim holes
		M.dpx(pt, Tw, Vector3(cos(t + 0.52) * r * 0.3, s * (ww * 0.5 + 0.072), sin(t + 0.52) * r * 0.3), STEEL.lightened(0.2), nl)
	for i in 3:
		var t := spin + TAU * i / 3.0 + 0.2
		M.dline(pt, Tw, Vector3(cos(t) * r * 0.24, yy, sin(t) * r * 0.24), Vector3(cos(t) * r * 0.6, yy, sin(t) * r * 0.6), rim.darkened(0.3), nl)
	if hd:
		L.ring(pt, M.sub(Tw, Vector3.ZERO, PI * 0.5), 0.0 + s * (ww * 0.5 + 0.005), 0.0, r * 0.86, Color8(48, 48, 46), 16)
	for i in 18:   # tread blocks over the crown and on the shoulder, alternating
		var t := spin + TAU * i / 18.0
		var n3 := Vector3(cos(t), 0, sin(t))
		var p := n3 * r * 1.01
		var w0 := -ww * 0.48 if i % 2 == 0 else -ww * 0.1
		var w1 := ww * 0.1 if i % 2 == 0 else ww * 0.48
		M.dline(pt, Tw, p + Vector3(0, w0, 0), p + Vector3(0, w1, 0), Color8(64, 64, 60), n3)
		M.dline(pt, Tw, Vector3(cos(t) * r * 0.98, s * ww * 0.5, sin(t) * r * 0.98), Vector3(cos(t) * r * 0.86, s * ww * 0.5, sin(t) * r * 0.86), Color8(52, 52, 50), nl)


## All wheels: axles at xs, half track y, the first nst axles steer. In a turn the outer wheels run further.
## Each wheel rides its own suspension travel (bump), drawn with its axle / arm to the frame at height zf.
static func _wheels(S: Array, T: Dictionary, a: Dictionary, xs: Array, y: float, r: float, ww: float, nst: int, rim: Color, zf: float) -> void:
	var D := _f(a, "D")
	var mv := _moving(a)
	var tn := _f(a, "turn")
	var hd := _hd(a)
	for j in xs.size():
		var x := float(xs[j])
		for s: float in [-1.0, 1.0]:
			var bz := 0.0
			if mv:
				bz = _f(a, "bump", 0.03) * sin(x * 2.3 + D * 2.9 + s * 1.1)
			var st := _f(a, "steer") * 0.55 if j < nst else 0.0
			var spin := -(D * (1.0 - 0.12 * tn * s)) / r
			_wheel(S, T, x, s * y, r, ww, st, spin, bz, rim, hd)
			var am := M.part(S, 0)
			L.rod(am, T, Vector3(x, s * (y - ww * 0.5), r + bz), Vector3(x, s * 0.35, zf), 0.05, L.rp(STEEL_D), 4)   # half-shaft / arm
			if hd:
				L.rod(am, T, Vector3(x + 0.12, s * (y - ww * 0.6), r + bz + 0.06), Vector3(x + 0.08, s * 0.45, zf + 0.25), 0.035, L.rp(Color8(96, 70, 40)), 4)   # damper


# ------------------------------------------------------------------ effects
static func _flash(pt: Dictionary, T: Dictionary, m: Vector3, d: Vector3, sz: float) -> void:
	if sz <= 0.0:
		return
	d = d.normalized()
	var sd := d.cross(Vector3(0, 0, 1))
	if sd.length() < 0.1:
		sd = Vector3(0, 1, 0)
	sd = sd.normalized()
	var up := sd.cross(d).normalized()
	for e: Array in [[1.0, FIRE], [0.62, HOT], [0.3, WHITE]]:
		var k: float = e[0]
		for w: Vector3 in [up, sd]:
			M.dpoly(pt, T, [m, m + d * sz * 0.45 * k + w * sz * 0.32 * k, m + d * sz * k, m + d * sz * 0.45 * k - w * sz * 0.32 * k], e[1])


static func _smoke(pt: Dictionary, T: Dictionary, m: Vector3, k: float, sc := 1.0) -> void:
	if k <= 0.0:
		return
	var g := Color8(156, 152, 142).lerp(Color8(112, 112, 106), k)
	for j in 3:
		var c := m + Vector3(0.2 * k - 0.22 * j, 0.12 * (j - 1), 0.08 + 0.25 * k + 0.08 * j) * sc
		L.cylz(pt, T, c.x, c.y, c.z - 0.07 * sc, c.z + (0.07 + 0.1 * k) * sc, (0.1 + 0.15 * k) * sc * (1.0 - 0.2 * j), L.rp(g), 7, {"edge": false}, (0.13 + 0.18 * k) * sc * (1.0 - 0.2 * j))


static func _puff(pt: Dictionary, T: Dictionary, c: Vector3, k: float) -> void:
	var g := Color8(66, 66, 62).lerp(Color8(118, 116, 110), k)
	var z := c.z + 0.02 + 0.25 * k
	L.cylz(pt, T, c.x - 0.12 * k, c.y, z, z + 0.08, 0.04 + 0.06 * k, L.rp(g), 6, {"edge": false}, 0.07 + 0.1 * k)


## Battle damage: scorch with a shot hole for each [point, normal, size], cracked glass lines in `glass`, smoke and a
## small fire at the engine `eng`.
static func _dmg(S: Array, T: Dictionary, a: Dictionary, spots: Array, eng: Vector3, glass: Array) -> void:
	var dm := _f(a, "damaged")
	if dm <= 0.0:
		return
	var pt := M.part(S, 3)
	for e: Array in spots:
		var c: Vector3 = e[0]
		var n: Vector3 = e[1]
		var r: float = float(e[2]) * (0.6 + 0.4 * dm)
		var u := n.cross(Vector3(0, 0, 1))
		if u.length() < 0.1:
			u = Vector3(1, 0, 0)
		u = u.normalized()
		var v := n.cross(u).normalized()
		var sc: Array = []
		var ho: Array = []
		for i in 9:
			var t := TAU * i / 9.0
			var j := 1.0 if i % 2 == 0 else 0.65
			sc.append(c + (u * cos(t) + v * sin(t) * 0.8) * r * j + n * 0.01)
			ho.append(c + (u * cos(t) + v * sin(t)) * r * 0.3 * (1.0 if i % 3 else 0.6) + n * 0.02)
		M.dpoly(pt, T, sc, SOOT, n)
		M.dpoly(pt, T, ho, Color8(12, 12, 10), n)
		M.dline(pt, T, c + u * r * 0.3 + n * 0.02, c + u * r * 0.38 + v * r * 0.1 + n * 0.02, Color8(200, 150, 90), n)
	for e: Array in glass:   # crazed glass: star of cracks
		var c: Vector3 = e[0]
		var n: Vector3 = e[1]
		for i in 4:
			var t := TAU * i / 4.0 + 0.4
			var u := n.cross(Vector3(0, 0, 1)).normalized() if absf(n.z) < 0.9 else Vector3(1, 0, 0)
			var v := n.cross(u).normalized()
			M.dline(pt, T, c + n * 0.015, c + (u * cos(t) + v * sin(t)) * 0.22 + n * 0.015, Color8(200, 214, 214), n)
	for j in 3:
		var k := float(j) / 2.0
		var cc := eng + Vector3(-0.4 * k, 0.08 * k, 0.12 + 0.28 * k)
		L.cylz(pt, T, cc.x, cc.y, cc.z, cc.z + 0.16, 0.14 + 0.14 * k, L.rp(Color8(58, 56, 52).lerp(Color8(104, 102, 96), k)), 7, {"edge": false}, 0.18 + 0.16 * k)
	if dm > 0.3:
		L.cylz(pt, T, eng.x + 0.1, eng.y, eng.z, eng.z + 0.16, 0.09, L.rp(FIRE), 6, {"edge": false}, 0.03)


# ------------------------------------------------------------------ crew
## A crewman with jointed legs (hip, knee, foot), torso in a chest rig, head with a helmet or a head scarf, arms
## (shoulder, elbow, hand) reaching the given hand points. p = feet (or seat when sit). All points in T's frame.
static func _man(S: Array, T: Dictionary, p: Vector3, yaw: float, o := {}) -> void:
	var pt := M.part(S, 2)
	var f := Vector3(cos(yaw), sin(yaw), 0)
	var sd := Vector3(-sin(yaw), cos(yaw), 0)
	var up := Vector3(0, 0, 1)
	var cr := float(o.get("crouch", 0.0))
	var ln := float(o.get("lean", 0.0))
	var sit := bool(o.get("sit", false))
	var cloth: Color = o.get("col", CLOTH)
	var hip := p + up * (0.92 * (1.0 - 0.42 * cr))
	if sit:
		hip = p + up * 0.05
	var chest := hip + up * 0.5 * cos(ln) + f * 0.5 * sin(ln)
	var neck := chest + up * 0.06
	if not bool(o.get("nolegs", false)):
		for s: float in [-1.0, 1.0]:
			var h := hip + sd * 0.1 * s
			var ft := p + sd * 0.13 * s + (f * 0.5 - up * 0.42 if sit else f * 0.08 * s * cr)
			var kn := (h + ft) * 0.5 + f * (0.1 + 0.25 * cr) + (up * 0.22 if sit else Vector3.ZERO)
			L.rod(pt, T, h, kn, 0.075, L.rp(cloth.darkened(0.12)), 5)
			L.rod(pt, T, kn, ft, 0.065, L.rp(cloth.darkened(0.12)), 5)
			M.dpx(pt, T, ft + f * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hip, chest + up * 0.03, 0.16, L.rp(cloth), 6)
	L.rod(pt, T, hip + up * 0.18 + f * 0.02, chest - up * 0.02, 0.18, L.rp(VEST), 6)          # chest rig
	var hc := neck + up * 0.15 + f * 0.04 * sin(ln)
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.1, 0.095, L.rp(SKIN), 7)
	if bool(o.get("helmet", false)):
		L.cylz(pt, T, hc.x, hc.y, hc.z + 0.02, hc.z + 0.15, 0.125, L.rp(Color8(58, 60, 50)), 8, {}, 0.07)
	else:
		L.cylz(pt, T, hc.x - f.x * 0.01, hc.y - f.y * 0.01, hc.z - 0.02, hc.z + 0.13, 0.115, L.rp(o.get("scarf", SCARF)), 8, {}, 0.09)
		L.rod(pt, T, hc - f * 0.08 + up * 0.02, hc - f * 0.2 - up * 0.12, 0.04, L.rp(o.get("scarf", SCARF)), 4)   # scarf tail
	var hands: Array = o.get("hands", [chest + f * 0.3 - up * 0.15 - sd * 0.15, chest + f * 0.3 - up * 0.15 + sd * 0.15])
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := neck - up * 0.06 + sd * 0.2 * s
		var hd: Vector3 = hands[i]
		var el := (sh + hd) * 0.5 - up * 0.1 + sd * 0.07 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, SKIN)


# ------------------------------------------------------------------ pickup (Land Cruiser 79 single cab)
## The common pickup: ladder frame on two live axles (front steers), bonnet with a bull bar, snorkel, single cab
## with raked screen, doors, mirrors and a whip aerial, the steel tray with a tailgate that drops for unload.
## Returns the body pose (weapons are bolted to the tray floor at z 1.0).
static func _pickup(S: Array, T: Dictionary, a: Dictionary, c: Color, cd: Color) -> Dictionary:
	var hd := _hd(a)
	_wheels(S, T, a, [1.45, -1.6], 0.76, 0.39, 0.25, 1, cd.darkened(0.15), 0.55)
	var Tb := _body(T, a, 0.9)
	var pt := M.part(S, 1)
	var rc := L.rp(c)
	var rd := L.rp(cd)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -2.5, 2.4, s * 0.42 - 0.05, s * 0.42 + 0.05, 0.45, 0.6, L.rp(BLK_D))             # ladder frame rails
	L.bx(pt, Tb, 0.98, 2.5, -0.88, 0.88, 0.82, 1.28, rc, Vector3(0.1, 0.0, 0.05))                    # bonnet and wings
	L.bx(pt, Tb, 2.3, 2.5, -0.8, 0.8, 0.5, 0.82, rd)                                                   # front apron
	L.bx(pt, Tb, 2.5, 2.62, -0.9, 0.9, 0.48, 0.7, L.rp(STEEL_D))                                       # steel bumper
	var gn := Vector3(1, 0, 0)
	M.dpoly(pt, Tb, [Vector3(2.505, -0.52, 0.86), Vector3(2.505, 0.52, 0.86), Vector3(2.505, 0.52, 1.2), Vector3(2.505, -0.52, 1.2)], Color8(26, 28, 26), gn)
	for i in (6 if hd else 3):
		var z := lerpf(0.9, 1.16, float(i) / (5.0 if hd else 2.0))
		M.dline(pt, Tb, Vector3(2.51, -0.5, z), Vector3(2.51, 0.5, z), cd, gn)
	for s: float in [-1.0, 1.0]:
		var hl: Array = []
		for i in 6:
			var t := TAU * i / 6.0
			hl.append(Vector3(2.51, s * 0.7 + cos(t) * 0.09, 1.02 + sin(t) * 0.09))
		M.dpoly(pt, Tb, hl, LAMP, gn)
		M.dpx(pt, Tb, Vector3(2.51, s * 0.82, 0.86), AMBER, gn)
		# bull bar uprights and top rail
		L.rod(pt, Tb, Vector3(2.6, s * 0.5, 0.7), Vector3(2.56, s * 0.45, 1.18), 0.035, L.rp(STEEL_D), 4)
		# wheel-arch flares
		for xa: float in [1.45, -1.6]:
			var q := Vector3.ZERO
			for i in 7:
				var t := lerpf(0.15, PI - 0.15, float(i) / 6.0)
				var pp := Vector3(xa + cos(t) * 0.52, s * 0.91, 0.39 + sin(t) * 0.5)
				if i > 0:
					M.dline(pt, Tb, q, pp, BLK_D, Vector3(0, s, 0))
				q = pp
	L.rod(pt, Tb, Vector3(2.56, -0.45, 1.18), Vector3(2.56, 0.45, 1.18), 0.035, L.rp(STEEL_D), 4)
	# cab
	L.bx(pt, Tb, -0.32, 0.98, -0.88, 0.88, 0.55, 1.3, rc)
	L.bx(pt, Tb, -0.32, 0.98, -0.86, 0.86, 1.3, 1.97, rc, Vector3(0.32, 0.02, 0.08))
	L.glass(pt, Tb, Vector3(0.985, -0.76, 1.33), Vector3(0.985, 0.76, 1.33), Vector3(0.675, 0.7, 1.93), Vector3(0.675, -0.7, 1.93), Vector3(0.9, 0, 0.43))
	M.dpoly(pt, Tb, [Vector3(-0.325, -0.55, 1.42), Vector3(-0.325, 0.55, 1.42), Vector3(-0.325, 0.5, 1.86), Vector3(-0.325, -0.5, 1.86)], Color8(44, 64, 72), Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.12)
		L.glass(pt, Tb, Vector3(-0.2, s * 0.87, 1.36), Vector3(0.9, s * 0.87, 1.36), Vector3(0.66, s * 0.806, 1.9), Vector3(-0.2, s * 0.806, 1.9), nl)
		var sn := Vector3(0, s, 0)
		M.dline(pt, Tb, Vector3(-0.26, s * 0.885, 0.58), Vector3(-0.26, s * 0.885, 1.3), cd, sn)                # door seams
		M.dline(pt, Tb, Vector3(0.96, s * 0.885, 0.58), Vector3(0.96, s * 0.885, 1.3), cd, sn)
		M.dpx(pt, Tb, Vector3(-0.05, s * 0.89, 1.2), STEEL, sn)                                                 # handle
		M.dpoly(pt, Tb, [Vector3(0.1, s * 0.887, 0.72), Vector3(0.7, s * 0.887, 0.72), Vector3(0.7, s * 0.887, 1.0), Vector3(0.1, s * 0.887, 1.0)], TEAMC, sn, true)
		L.rod(pt, Tb, Vector3(0.92, s * 0.86, 1.34), Vector3(0.96, s * 1.02, 1.42), 0.02, L.rp(GUN), 3)       # mirror arm
		L.bx(pt, Tb, 0.9, 1.0, s * 0.99 - 0.04, s * 0.99 + 0.04, 1.36, 1.52, L.rp(GUN))                          # mirror
		L.bx(pt, Tb, -0.3, 0.95, s * 0.88, s * 0.95, 0.5, 0.56, L.rp(BLK_D))                                    # side step
		if hd:
			M.dline(pt, Tb, Vector3(0.95, s * 0.885, 1.31), Vector3(-0.3, s * 0.885, 1.31), cd.lightened(0.1), sn)   # belt line
			for i in 5:
				M.dpx(pt, Tb, Vector3(0.15 + 0.13 * i, s * 0.888, 1.08), STEEL, sn)                               # bolted plate
	# snorkel up the right A-pillar
	L.rod(pt, Tb, Vector3(1.05, 0.9, 1.0), Vector3(0.95, 0.92, 1.3), 0.05, L.rp(GUN), 5)
	L.rod(pt, Tb, Vector3(0.95, 0.92, 1.3), Vector3(0.7, 0.88, 2.02), 0.05, L.rp(GUN), 5)
	L.bx(pt, Tb, 0.62, 0.8, 0.82, 0.96, 1.98, 2.1, L.rp(GUN))
	# whip aerial on the rear cab corner, lagging the motion
	var sw := _f(a, "sway") + (0.5 * sin(_f(a, "D") * 4.0) if _moving(a) else 0.0)
	var ab := Vector3(-0.28, -0.8, 1.97)
	var am := ab + Vector3(-0.06 - 0.05 * sw, 0.02, 0.55)
	M.dline(pt, Tb, ab, am, Color8(30, 32, 32))
	M.dline(pt, Tb, am, am + Vector3(-0.12 - 0.12 * sw, 0.03, 0.5), Color8(30, 32, 32))
	# tray
	L.bx(pt, Tb, -2.62, -0.36, -0.9, 0.9, 0.82, 0.98, rc)
	L.bx(pt, Tb, -2.56, -0.42, -0.83, 0.83, 0.98, 1.0, L.rp(cd.darkened(0.25)))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -2.62, -0.36, s * 0.865 - 0.035, s * 0.865 + 0.035, 0.98, 1.42, rc)
		M.dpoly(pt, Tb, [Vector3(-2.63, s * 0.72, 1.12), Vector3(-2.63, s * 0.86, 1.12), Vector3(-2.63, s * 0.86, 1.34), Vector3(-2.63, s * 0.72, 1.34)], RED, Vector3(-1, 0, 0))
		if hd:
			for i in 3:
				M.dline(pt, Tb, Vector3(-2.5 + 0.7 * i, s * 0.9, 1.0), Vector3(-2.5 + 0.7 * i, s * 0.9, 1.4), cd, Vector3(0, s, 0))   # stake pockets
	L.bx(pt, Tb, -0.42, -0.36, -0.83, 0.83, 0.98, 1.42, rc)
	var bay := _f(a, "bay")
	var ph := bay * PI * 0.5
	var b0 := Vector3(-2.6, -0.83, 0.98)
	var b1 := Vector3(-2.6, 0.83, 0.98)
	var e := Vector3(-sin(ph), 0, cos(ph)) * 0.44
	M.prism(pt, Tb, [b0, b1, b1 + e, b0 + e], Vector3(cos(ph), 0, sin(ph)) * 0.05, rc)               # tailgate, drops on unload
	L.bx(pt, Tb, -2.7, -2.6, -0.85, 0.85, 0.48, 0.62, L.rp(STEEL_D))                                    # rear bumper
	L.bx(pt, Tb, -2.82, -2.7, -0.05, 0.05, 0.5, 0.56, L.rp(STEEL))                                       # tow hitch
	if hd:   # jerrycans in the tray's rear corners
		for s: float in [-1.0, 1.0]:
			L.bx(pt, Tb, -2.52, -2.18, s * 0.68 - 0.09, s * 0.68 + 0.09, 1.0, 1.46, L.rp(CAN))
			M.dline(pt, Tb, Vector3(-2.5, s * 0.68, 1.465), Vector3(-2.2, s * 0.68, 1.465), CAN.darkened(0.4), Vector3(0, 0, 1))
	if bay > 0.5:   # a crewman down off the tray
		_man(S, Tb, Vector3(-2.3, 1.3, 0.0), PI * 0.5, {"lean": 0.1})
	if a.has("exh"):
		_puff(M.part(S, 2), Tb, Vector3(-2.66, 0.55, 0.4), _f(a, "exh"))
	_dmg(S, Tb, a, [[Vector3(1.8, 0.89, 1.05), Vector3(0, 1, 0), 0.22], [Vector3(-1.4, -0.9, 1.2), Vector3(0, -1, 0), 0.2]],
		Vector3(1.8, 0.2, 1.3), [[Vector3(0.85, 0.3, 1.6), Vector3(0.9, 0, 0.43)]])
	return Tb


## Roll bar behind the cab (MG and AA fits).
static func _rollbar(S: Array, Tb: Dictionary) -> void:
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Tb, Vector3(-0.55, s * 0.82, 1.42), Vector3(-0.55, s * 0.7, 2.02), 0.04, L.rp(GUN), 5)
	L.rod(pt, Tb, Vector3(-0.55, -0.7, 2.02), Vector3(-0.55, 0.7, 2.02), 0.04, L.rp(GUN), 5)


# ------------------------------------------------------------------ x_technical_mg
## DShK 12.7 mm on a pedestal in the tray behind an improvised shield, ammunition can on the left, the gunner on the
## spade grips. Traverses by scan, recoils 5 cm, gunner rocks back with each shot; reload: feed cover up, can swapped.
static func technical_mg(S: Array, T: Dictionary, a := {}) -> void:
	var Tb := _pickup(S, T, a, TAN, TAN_D)
	_rollbar(S, Tb)
	_dshk(S, Tb, a, Vector3(-1.35, 0, 1.0), 1.22, true)


static func _dshk(S: Array, Tb: Dictionary, a: Dictionary, base: Vector3, post: float, shield: bool) -> void:
	var hd := _hd(a)
	var Tw := M.sub(Tb, base, _f(a, "scan"))
	var pt := M.part(S, 2)
	L.rod(pt, Tw, Vector3.ZERO, Vector3(0, 0, post), 0.05, L.rp(GUN), 6)
	for i in 3:
		var t := TAU * i / 3.0 + 0.5
		L.rod(pt, Tw, Vector3(0, 0, post * 0.45), Vector3(cos(t) * 0.38, sin(t) * 0.38, 0.0), 0.025, L.rp(GUN), 4)
	if shield:
		var sp := L.rp(STEEL_D)
		L.bx(pt, Tw, 0.26, 0.31, -0.4, 0.4, post - 0.25, post - 0.06, sp)
		for s: float in [-1.0, 1.0]:
			L.bx(pt, Tw, 0.26, 0.31, s * 0.13 if s > 0 else -0.4, 0.4 if s > 0 else -0.13, post - 0.06, post + 0.3, sp)
		if hd:
			for s: float in [-1.0, 1.0]:
				M.dpx(pt, Tw, Vector3(0.315, s * 0.33, post + 0.22), STEEL, Vector3(1, 0, 0))
				M.dpx(pt, Tw, Vector3(0.315, s * 0.33, post - 0.2), STEEL, Vector3(1, 0, 0))
	var Tg := M.sub(Tw, Vector3(0, 0, post), 0.0, _f(a, "elev"))
	var k := _f(a, "rec") * 0.05
	var gp := M.part(S, 2)
	L.bx(gp, Tg, -0.45 - k, 0.2 - k, -0.07, 0.07, -0.05, 0.09, L.rp(GUN))                    # receiver
	L.cylf(gp, Tg, 0.2 - k, 0.62 - k, 0.045, 0.02, L.rp(Color8(56, 58, 56)), 8)               # finned barrel jacket
	L.cylf(gp, Tg, 0.62 - k, 1.25 - k, 0.025, 0.02, L.rp(GUN), 6)
	L.cylf(gp, Tg, 1.18 - k, 1.34 - k, 0.045, 0.02, L.rp(GUN), 6)                            # muzzle brake
	for s: float in [-1.0, 1.0]:
		L.rod(gp, Tg, Vector3(-0.45 - k, s * 0.06, 0.0), Vector3(-0.55 - k, s * 0.1, 0.0), 0.02, L.rp(GUN), 3)   # spade grips
	if hd:
		for i in 4:
			M.dline(gp, Tg, Vector3(0.24 + 0.09 * i - k, -0.05, 0.065), Vector3(0.24 + 0.09 * i - k, 0.05, 0.065), STEEL_D, Vector3(0, 0, 1))
	var ld := _f(a, "ld")
	var can_up := 0.35 * sin(PI * clampf(ld, 0.0, 1.0))
	L.bx(gp, Tg, -0.28, 0.02, -0.24, -0.08, -0.16 + can_up, 0.06 + can_up, L.rp(CAN))         # ammunition can
	M.dline(gp, Tg, Vector3(-0.12, -0.08, 0.06 + can_up), Vector3(-0.12, -0.02, 0.09), Color8(190, 160, 70), Vector3(0, 0, 1))
	if ld > 0.0:   # feed cover up
		var op := sin(PI * clampf(ld, 0.0, 1.0)) * 1.2
		M.dpoly(gp, Tg, [Vector3(-0.4 - k, -0.07, 0.09), Vector3(-0.05 - k, -0.07, 0.09), Vector3(-0.05 - k, -0.07 + 0.14 * cos(op), 0.09 + 0.14 * sin(op)),
			Vector3(-0.4 - k, -0.07 + 0.14 * cos(op), 0.09 + 0.14 * sin(op))], Color8(60, 62, 60), Vector3(0, 0, 1))
	# gunner on the grips (rocks back with the recoil), or loading
	var gr := _f(a, "rec")
	var feet := Vector3(-0.95 - 0.05 * gr, 0, 0.0)
	var hz := post + 0.0
	var hands: Array = [Vector3(-0.56 - k, -0.1, hz), Vector3(-0.56 - k, 0.1, hz)]
	if ld > 0.0:
		hands = [Vector3(-0.3, -0.18, hz + 0.08 + can_up), Vector3(-0.15, -0.18, hz + 0.08 + can_up)]


# ------------------------------------------------------------------ x_technical_aa
## ZU-23-2 twin 23 mm on its carriage in the tray (elevated 26 deg, the gunner in the left seat at the hand wheels,
## ammunition boxes on both sides) and a small rotating air-search antenna on a cab-roof mast. Barrels recoil 8 cm.
static func technical_aa(S: Array, T: Dictionary, a := {}) -> void:
	var Tb := _pickup(S, T, a, GRY, GRY_D)
	var hd := _hd(a)
	var Tw := M.sub(Tb, Vector3(-1.5, 0, 1.0), _f(a, "scan"))
	var pt := M.part(S, 2)
	L.cylz(pt, Tw, 0.0, 0.0, 0.0, 0.12, 0.55, L.rp(GUN), 12)                                 # turntable
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tw, -0.45, 0.25, s * 0.3 - 0.04, s * 0.3 + 0.04, 0.12, 0.78, L.rp(GRY_D))    # carriage cheeks
	L.bx(pt, Tw, -0.75, -0.45, -0.75, -0.4, 0.12, 0.45, L.rp(GUN))                            # gunner's seat
	var el := 0.45 + _f(a, "elev")
	var Tg := M.sub(Tw, Vector3(0, 0, 0.75), 0.0, el)
	var k := _f(a, "rec") * 0.08
	var gp := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		var rc := s * 0.13
		L.bx(gp, Tg, -0.6 - k, 0.15 - k, rc - 0.07, rc + 0.07, -0.08, 0.1, L.rp(GUN))         # receivers
		L.cylf(gp, Tg, 0.15 - k, 1.85 - k, 0.034, 0.02, L.rp(Color8(72, 98, 100)), 6, {}, -1.0, rc)   # barrels (blued steel, the old picture's teal)
		L.cylf(gp, Tg, 1.78 - k, 1.98 - k, 0.045, 0.02, L.rp(GUN), 6, {}, -1.0, rc)            # flash hiders
		var ld := _f(a, "ld")
		var lift := 0.3 * sin(PI * clampf(ld, 0.0, 1.0)) if s < 0.0 else 0.0
		L.bx(gp, Tg, -0.45, 0.1, s * 0.22, s * 0.42, -0.1 + lift, 0.2 + lift, L.rp(CAN.darkened(0.2)))   # 50-round boxes
		if hd:
			M.dline(gp, Tg, Vector3(-0.4, s * 0.43, 0.05 + lift), Vector3(0.05, s * 0.43, 0.05 + lift), CAN.lightened(0.2), Vector3(0, s, 0))
	L.bx(gp, Tg, -0.3, -0.05, -0.32, -0.2, 0.1, 0.32, L.rp(GUN))                               # sight column
	M.dpx(gp, Tg, Vector3(-0.04, -0.26, 0.26), CYAN, Vector3(1, 0, 0))
	var ld2 := _f(a, "ld")
	var hands: Array = [Vector3(-0.42, -0.42, 0.55), Vector3(-0.32, -0.34, 0.7)]
	if ld2 > 0.0:
		hands = [Vector3(-0.3, -0.38, 0.7 + 0.3 * sin(PI * ld2)), Vector3(-0.1, -0.38, 0.75 + 0.3 * sin(PI * ld2))]
	# air-search antenna on a mast from the cab roof, turning
	var mp := M.part(S, 2)
	L.rod(mp, Tb, Vector3(0.1, 0.0, 1.97), Vector3(0.1, 0.0, 2.3), 0.03, L.rp(GUN), 4)
	var Tr := M.sub(Tb, Vector3(0.1, 0.0, 2.32), TAU * _f(a, "t") + _f(a, "D") * 0.8 + _f(a, "scan") * 3.0)
	L.bx(mp, Tr, -0.04, 0.04, -0.34, 0.34, -0.02, 0.12, L.rp(GRY_D))
	M.dline(mp, Tr, Vector3(0.045, -0.3, 0.05), Vector3(0.045, 0.3, 0.05), CYAN, Vector3(1, 0, 0))


# ------------------------------------------------------------------ x_technical_mortar
## 82 mm mortar on its base plate in the tray firing over the cab (60 deg), bipod and sight, round crates; a loader
## at the right. Reload: the loader lifts a round from the crate and holds it over the muzzle. Fire: the tube
## shoves into the base plate, blast and smoke up out of the muzzle, the loader turns away crouched.
static func technical_mortar(S: Array, T: Dictionary, a := {}) -> void:
	var Tb := _pickup(S, T, a, TAN, TAN_D)
	var hd := _hd(a)
	var pt := M.part(S, 2)
	var base := Vector3(-1.55, 0, 1.0)
	L.bx(pt, Tb, base.x - 0.25, base.x + 0.25, -0.25, 0.25, 1.0, 1.06, L.rp(GUN))              # base plate
	var el := 1.05 + _f(a, "elev")
	var k := _f(a, "rec") * 0.1
	var sc := _f(a, "scan") * 0.8   # traverse on the base plate (the bipod feet stay put)
	var dir := Vector3(cos(el) * cos(sc), cos(el) * sin(sc), sin(el))
	var t0 := base + Vector3(0, 0, 0.06) - dir * k
	var t1 := t0 + dir * 1.3
	L.rod(pt, Tb, t0, t1, 0.06, L.rp(Color8(58, 62, 54)), 8)                                     # tube
	L.rod(pt, Tb, t1 - dir * 0.06, t1, 0.072, L.rp(GUN), 8)                                      # muzzle ring
	var bp := t0 + dir * 0.75
	for s: float in [-1.0, 1.0]:
		L.rod(pt, Tb, bp, Vector3(base.x + 0.62, s * 0.32, 1.0), 0.022, L.rp(GUN), 4)              # bipod legs
	L.bx(pt, Tb, bp.x - 0.06, bp.x + 0.06, -0.2, -0.08, bp.z - 0.04, bp.z + 0.1, L.rp(GUN))       # sight
	M.dpx(pt, Tb, Vector3(bp.x + 0.07, -0.14, bp.z + 0.06), CYAN, Vector3(1, 0, 0))
	for i in 2:   # round crates along the tray sides
		L.bx(pt, Tb, -2.5 + 0.55 * i, -2.05 + 0.55 * i, 0.38, 0.8, 1.0, 1.28, L.rp(WOOD))
		M.dline(pt, Tb, Vector3(-2.5 + 0.55 * i, 0.38, 1.285), Vector3(-2.05 + 0.55 * i, 0.38, 1.285), WOOD.darkened(0.35), Vector3(0, 0, 1))
		if hd:
			M.dline(pt, Tb, Vector3(-2.27 + 0.55 * i, 0.81, 1.0), Vector3(-2.27 + 0.55 * i, 0.81, 1.28), WOOD.darkened(0.35), Vector3(0, 1, 0))
	var ld := _f(a, "ld")
	var fr := _f(a, "fire") if a.has("fire") else 0.0
	var rnd := Vector3.ZERO
	var hands: Array = []
	if ld > 0.0:   # crate -> over the muzzle
		var u := clampf(ld * 1.6, 0.0, 1.0)
		rnd = Vector3(-2.1, 0.55, 1.35).lerp(t1 + Vector3(0, 0.05, 0.22), u)
		hands = [rnd + Vector3(0, -0.08, 0.02), rnd + Vector3(0, 0.08, 0.02)]
		L.rod(pt, Tb, rnd - Vector3(0, 0, 0.16), rnd + Vector3(0, 0, 0.16), 0.045, L.rp(Color8(80, 86, 60)), 6)
		M.dpx(pt, Tb, rnd - Vector3(0, 0, 0.18), GUN)
		_man(S, Tb, Vector3(-1.2, 0.5, 1.0), PI * 0.9, {"lean": 0.2, "hands": hands})
	var fx := M.part(S, 3)
	_flash(fx, Tb, t1, dir, 0.55 * clampf(_f(a, "flash"), 0.0, 1.6))
	_smoke(fx, Tb, t1 + dir * 0.1, _f(a, "smoke"))


# ------------------------------------------------------------------ x_technical_recoilless
## SPG-9 73 mm recoilless gun on its tripod in the tray, the long tube riding over the cab roof; the gunner kneels at
## the left at the sight. Fire: muzzle flash ahead and the back-blast out of the venturi behind the tray. Reload:
## the breech swings open and the loader at the rear pushes the round in.
static func technical_recoilless(S: Array, T: Dictionary, a := {}) -> void:
	var Tb := _pickup(S, T, a, GRY, GRY_D)
	var hd := _hd(a)
	var pt := M.part(S, 2)
	var pv := Vector3(-0.9, 0, 2.25)
	for i in 3:
		var t := TAU * i / 3.0 + 0.2
		L.rod(pt, Tb, pv - Vector3(0, 0, 0.1), Vector3(pv.x + cos(t) * 0.45, sin(t) * 0.45, 1.0), 0.025, L.rp(GUN), 4)
	L.rod(pt, Tb, pv - Vector3(0, 0, 0.12), pv, 0.04, L.rp(GUN), 5)
	var Tg := M.sub(Tb, pv, _f(a, "scan"), 0.03 + _f(a, "elev"))
	var k := _f(a, "rec") * 0.04
	var gp := M.part(S, 2)
	L.cylf(gp, Tg, -1.05 - k, 0.98 - k, 0.055, 0.0, L.rp(Color8(70, 76, 66)), 8)               # tube
	L.cylf(gp, Tg, 0.9 - k, 0.98 - k, 0.07, 0.0, L.rp(GUN), 8)
	var ld := _f(a, "ld")
	var bo := sin(PI * clampf(ld, 0.0, 1.0)) * 1.3                                            # breech swing
	var Tbr := M.sub(Tg, Vector3(-1.05 - k, 0.08, 0.0), bo)
	L.cylf(gp, Tbr, -0.3, 0.0, 0.095, 0.0, L.rp(GUN), 8, {}, 0.06, -0.08)                      # venturi / breech
	L.bx(gp, Tg, -0.35 - k, 0.0 - k, -0.18, -0.06, 0.02, 0.16, L.rp(GUN))                      # PGO-9 sight
	M.dpx(gp, Tg, Vector3(0.005 - k, -0.12, 0.12), CYAN, Vector3(1, 0, 0))
	L.rod(gp, Tg, Vector3(-0.2 - k, 0, -0.05), Vector3(-0.2 - k, 0, -0.2), 0.02, L.rp(GUN), 3)  # trigger grip
	if hd:
		L.ring(gp, Tg, -0.5 - k, 0.0, 0.055, STEEL_D, 10)
		L.ring(gp, Tg, 0.3 - k, 0.0, 0.055, STEEL_D, 10)
	for i in 2:   # rounds in a rack on the right
		L.bx(pt, Tb, -2.45 + 0.02 * i, -1.6, 0.45 + 0.16 * i, 0.58 + 0.16 * i, 1.0, 1.13, L.rp(Color8(90, 96, 70)))
	if ld > 0.0:
		var rp := Vector3(-2.3 + 0.35 * ld, 0.2, 2.15)
		L.rod(pt, Tb, rp, rp + Vector3(0.6, 0, 0.02), 0.05, L.rp(Color8(90, 96, 70)), 6)
		_man(S, Tb, Vector3(-2.35, 0.35, 1.0), 0.0, {"lean": 0.25, "hands": [rp + Vector3(0.05, -0.06, 0.0), rp + Vector3(0.25, 0.06, 0.0)]})
	var fx := M.part(S, 3)
	var fl := clampf(_f(a, "flash"), 0.0, 1.6)
	var dir := M.wdir(Tg, Vector3(1, 0, 0))
	_flash(fx, Tb, Vector3(0.08, 0, 2.27), Vector3(1, 0, 0.03), 0.45 * fl)
	if fl > 0.0:   # back-blast
		var bb := Vector3(-2.3, 0, 2.18)
		_flash(fx, Tb, bb + Vector3(0.25, 0, 0.0), Vector3(-1, 0, -0.05), 0.35 * fl)
		_smoke(fx, Tb, bb, 0.3 + 0.2 * fl, 0.9)
	_smoke(fx, Tb, Vector3(0.08, 0, 2.27) + dir * 0.0, _f(a, "smoke"))
	if _f(a, "smoke") > 0.0:
		_smoke(fx, Tb, Vector3(-2.3, 0, 2.18), _f(a, "smoke") * 0.8, 0.9)


# ------------------------------------------------------------------ x_technical_rocket
## Type 63 107 mm twelve-tube launcher on a turntable in the tray, elevated over the cab. Fire: a ripple, tubes
## empty one by one, the rocket leaves with a flame and the back-blast smokes the tray. Reload: the pack lowers
## level and the loader slides a rocket into a tube.
static func technical_rocket(S: Array, T: Dictionary, a := {}) -> void:
	var Tb := _pickup(S, T, a, TAN, TAN_D)
	var hd := _hd(a)
	var ld := _f(a, "ld")
	var Tw := M.sub(Tb, Vector3(-1.5, 0, 1.0), _f(a, "scan"))
	var pt := M.part(S, 2)
	L.cylz(pt, Tw, 0.0, 0.0, 0.0, 0.1, 0.42, L.rp(GUN), 10)
	L.bx(pt, Tw, -0.15, 0.15, -0.12, 0.12, 0.1, 0.55, L.rp(TAN_D))                             # pedestal
	var el := (0.3 + _f(a, "elev")) * (1.0 - sin(PI * clampf(ld, 0.0, 1.0)))
	var Tg := M.sub(Tw, Vector3(0, 0, 0.55), 0.0, el)
	var gp := M.part(S, 2)
	var fr := _f(a, "fire") if a.has("fire") else 0.0
	var nf := 0
	if _f(a, "flash") > 0.0 or fr > 0.0:
		nf = clampi(int(ceil((fr + 0.05) * 12.0)), 1, 12)
	var i := 0
	for row in 3:
		for col in 4:
			var z := 0.09 + 0.13 * row
			var y := -0.21 + 0.14 * col
			L.cylf(gp, Tg, -0.6, 0.6, 0.062, z, L.rp(Color8(62, 64, 58)), 8, {}, -1.0, y)
			if i >= nf:
				M.dpx(gp, Tg, Vector3(0.605, y, z), Color8(150, 60, 40), Vector3(1, 0, 0))        # loaded rocket nose
			else:
				M.dpx(gp, Tg, Vector3(0.605, y, z), Color8(10, 10, 10), Vector3(1, 0, 0))
			i += 1
	for s: float in [-1.0, 1.0]:
		L.bx(gp, Tg, -0.56, 0.56, s * 0.3 - 0.02, s * 0.3 + 0.02, 0.0, 0.4, L.rp(TAN_D))      # side frames
	if hd:
		for x: float in [-0.3, 0.0, 0.3]:
			M.dline(gp, Tg, Vector3(x, -0.28, 0.405), Vector3(x, 0.28, 0.405), STEEL_D, Vector3(0, 0, 1))
	var mz := Vector3(-0.92, 0, 1.95)
	if ld > 0.0:   # loader slides a rocket into the top-left tube
		var u := clampf(ld, 0.0, 1.0)
		var tip := M.wm(Tg, Vector3(0.45, -0.18, 0.3)) - M.wm(Tb, Vector3.ZERO)
		var tipl := Vector3(-1.5 + 0.6, -0.21, 1.0 + 0.55 + 0.35)
		var rp0 := tipl + Vector3(0.75 * (1.0 - u) + 0.05, 0, 0)
		L.cylf(pt, Tb, rp0.x - 0.4, rp0.x + 0.35, 0.05, rp0.z, L.rp(Color8(90, 94, 80)), 6, {}, -1.0, rp0.y)
		_man(S, Tb, Vector3(-0.7 + 0.2 * (1.0 - u), -0.45, 1.0), PI * 0.9, {"lean": 0.2, "hands": [rp0 + Vector3(0.25, -0.05, 0), rp0 + Vector3(0.0, 0.05, 0)]})
	var fx := M.part(S, 3)
	if nf > 0:
		var dirw := Vector3(cos(el), 0, sin(el))
		var fl := clampf(_f(a, "flash"), 0.3, 1.4)
		var rk := mz + dirw * (0.25 + 0.6 * fl)
		L.rod(fx, Tb, rk - dirw * 0.35, rk, 0.045, L.rp(Color8(90, 94, 80)), 6)                  # rocket in flight
		_flash(fx, Tb, rk - dirw * 0.35, -dirw, 0.3 * fl)
		_flash(fx, Tb, mz, dirw, 0.2 * fl)
		_smoke(fx, Tb, Vector3(-2.05, 0, 1.85), 0.25 + 0.3 * fl, 0.8)                            # back-blast in the tray
	_smoke(fx, Tb, mz, _f(a, "smoke"))


# ------------------------------------------------------------------ x_ghost_runner (DAGOR-type)
## Ultra-light strike vehicle: tube chassis on long-travel independent suspension (A-arms and coil-overs), big
## off-road tyres, roll cage, two crew seated, pintle M2 on the cage with a standing gunner, telescopic sensor mast
## with an EO ball at the rear right, spare wheel, jerrycans, sand ladders, whips. Matte black.
static func ghost_runner(S: Array, T: Dictionary, a := {}) -> void:
	var hd := _hd(a)
	_wheels(S, T, a, [1.42, -1.35], 0.8, 0.42, 0.3, 1, Color8(52, 56, 56), 0.7)
	var Tb := _body(T, a, 0.8)
	var pt := M.part(S, 1)
	var rc := L.rp(BLK)
	var rd := L.rp(BLK_D)
	L.bx(pt, Tb, -2.0, 1.9, -0.62, 0.62, 0.48, 0.82, rd)                                       # belly / tub
	L.bx(pt, Tb, 1.35, 2.26, -0.66, 0.66, 0.55, 1.08, rc, Vector3(0.42, 0.0, 0.06))            # nose bonnet
	L.bx(pt, Tb, -2.26, -0.75, -0.78, 0.78, 0.82, 0.96, rc)                                    # rear cargo deck
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -0.7, 1.35, s * 0.7 - 0.06, s * 0.7 + 0.06, 0.7, 0.9, rc)                   # side sills
		M.dpoly(pt, Tb, [Vector3(1.55, s * 0.665, 0.62), Vector3(2.05, s * 0.665, 0.62), Vector3(1.8, s * 0.64, 0.98), Vector3(1.55, s * 0.64, 0.98)],
			TEAMC, Vector3(0, s, 0), true)
		M.dpx(pt, Tb, Vector3(2.27, s * 0.48, 0.9), LAMP, Vector3(1, 0, 0))
		M.dpx(pt, Tb, Vector3(-2.27, s * 0.6, 0.9), RED, Vector3(-1, 0, 0))
	# roll cage
	var cg := M.part(S, 2)
	var rr := L.rp(GUN)
	for s: float in [-1.0, 1.0]:
		L.rod(cg, Tb, Vector3(1.15, s * 0.68, 0.95), Vector3(0.45, s * 0.64, 1.8), 0.035, rr, 4)
		L.rod(cg, Tb, Vector3(-0.45, s * 0.7, 0.9), Vector3(-0.45, s * 0.64, 1.82), 0.035, rr, 4)
		L.rod(cg, Tb, Vector3(0.45, s * 0.64, 1.8), Vector3(-0.45, s * 0.64, 1.82), 0.035, rr, 4)
		L.rod(cg, Tb, Vector3(-0.45, s * 0.64, 1.82), Vector3(-1.9, s * 0.7, 1.15), 0.03, rr, 4)
	L.rod(cg, Tb, Vector3(0.45, -0.64, 1.8), Vector3(0.45, 0.64, 1.8), 0.035, rr, 4)
	L.rod(cg, Tb, Vector3(-0.45, -0.64, 1.82), Vector3(-0.45, 0.64, 1.82), 0.035, rr, 4)
	L.bx(cg, Tb, 0.4, 0.5, -0.5, 0.5, 1.82, 1.88, rd)                                          # LED light bar
	for i in 5:
		M.dpx(cg, Tb, Vector3(0.505, -0.4 + 0.2 * i, 1.85), LAMP if i % 2 == 0 else CYAN, Vector3(1, 0, 0))
	# seats and crew
	var bay := _f(a, "bay")
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -0.35, 0.05, s * 0.35 - 0.2, s * 0.35 + 0.2, 0.82, 0.95, rd)
		L.bx(pt, Tb, -0.42, -0.3, s * 0.35 - 0.2, s * 0.35 + 0.2, 0.95, 1.45, rd)
	if bay < 0.5:
		_man(S, Tb, Vector3(-0.15, -0.35, 0.95), 0.0, {"sit": true, "helmet": true, "col": VEST, "hands": [Vector3(0.4, -0.45, 1.2), Vector3(0.4, -0.25, 1.2)]})
	else:
		_man(S, Tb, Vector3(0.0, -1.35, 0.0), -PI * 0.5, {"helmet": true, "col": VEST})
	_man(S, Tb, Vector3(-0.15, 0.35, 0.95), 0.0, {"sit": true, "helmet": true, "col": VEST})
	# pintle M2 on the cage rear cross bar, gunner standing on the deck
	var Tw := M.sub(Tb, Vector3(-0.45, 0, 1.9), _f(a, "scan"))
	var gp := M.part(S, 2)
	L.rod(gp, Tw, Vector3(0, 0, -0.08), Vector3(0, 0, 0.06), 0.03, rr, 4)
	var Tg := M.sub(Tw, Vector3(0, 0, 0.08), 0.0, _f(a, "elev"))
	var k := _f(a, "rec") * 0.05
	L.bx(gp, Tg, -0.6 - k, 0.15 - k, -0.07, 0.07, -0.06, 0.08, L.rp(GUN))
	L.cylf(gp, Tg, 0.15 - k, 1.27 - k, 0.03, 0.01, L.rp(GUN), 6)
	L.cylf(gp, Tg, 0.15 - k, 0.45 - k, 0.045, 0.01, L.rp(Color8(56, 58, 56)), 6)
	L.bx(gp, Tg, -0.35, -0.05, -0.22, -0.08, -0.14, 0.04, L.rp(CAN))
	var ld := _f(a, "ld")
	if ld > 0.0:
		var op := sin(PI * clampf(ld, 0.0, 1.0)) * 1.2
		M.dpoly(gp, Tg, [Vector3(-0.55 - k, -0.07, 0.08), Vector3(-0.15 - k, -0.07, 0.08), Vector3(-0.15 - k, -0.07 + 0.14 * cos(op), 0.08 + 0.14 * sin(op)),
			Vector3(-0.55 - k, -0.07 + 0.14 * cos(op), 0.08 + 0.14 * sin(op))], Color8(60, 62, 60), Vector3(0, 0, 1))
	var gh: Array = [Vector3(-0.66 - k, -0.09, 0.0), Vector3(-0.66 - k, 0.09, 0.0)]
	if ld > 0.0:
		gh = [Vector3(-0.3, -0.16, 0.12 + 0.2 * sin(PI * ld)), Vector3(-0.2, -0.05, 0.1)]
	# telescopic sensor mast with an EO ball (pans with scan)
	var sp := M.part(S, 2)
	var mb := Vector3(-2.0, 0.55, 0.96)
	L.rod(sp, Tb, mb, mb + Vector3(0, 0, 0.9), 0.04, rr, 5)
	L.rod(sp, Tb, mb + Vector3(0, 0, 0.9), mb + Vector3(0, 0, 1.45), 0.028, L.rp(STEEL_D), 5)
	var Te := M.sub(Tb, mb + Vector3(0, 0, 1.55), _f(a, "scan") * 2.0 + _f(a, "t") * 0.6)
	L.cylz(sp, Te, 0.0, 0.0, -0.1, 0.1, 0.11, L.rp(BLK), 8)
	M.dpx(sp, Te, Vector3(0.115, 0.0, 0.02), CYAN, Vector3(1, 0, 0))
	M.dpx(sp, Te, Vector3(0.115, 0.04, -0.03), Color8(60, 100, 110), Vector3(1, 0, 0))
	# stowage: spare wheel, jerrycans, sand ladders; whips
	L.cylf(pt, Tb, -2.4, -2.26, 0.38, 1.2, L.rp(RUBBER), 14, {"edge": false}, -1.0, -0.25)
	L.cylf(pt, Tb, -2.43, -2.38, 0.2, 1.2, L.rp(Color8(52, 56, 56)), 10, {"edge": false}, -1.0, -0.25)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -1.6, -1.25, s * 0.6 - 0.09, s * 0.6 + 0.09, 0.96, 1.4, L.rp(CAN.darkened(0.3)))
		if hd:
			L.bx(pt, Tb, -2.1, -0.8, s * 0.8, s * 0.84, 0.92, 1.18, L.rp(Color8(60, 64, 54)))      # sand ladders
			for i in 6:
				M.dline(pt, Tb, Vector3(-2.05 + 0.22 * i, s * 0.845, 0.94), Vector3(-2.05 + 0.22 * i, s * 0.845, 1.16), Color8(40, 42, 36), Vector3(0, s, 0))
	var sw := _f(a, "sway") + (0.6 * sin(_f(a, "D") * 4.0) if _moving(a) else 0.0)
	for s: float in [-1.0, 1.0]:
		var b := Vector3(-1.85, s * 0.72, 1.15)
		var m := b + Vector3(-0.05 - 0.06 * sw, 0, 0.6)
		M.dline(cg, Tb, b, m, Color8(30, 32, 32))
		M.dline(cg, Tb, m, m + Vector3(-0.15 - 0.12 * sw, 0, 0.45), Color8(30, 32, 32))
	if a.has("exh"):
		_puff(M.part(S, 2), Tb, Vector3(-2.2, -0.5, 0.7), _f(a, "exh"))
	_dmg(S, Tb, a, [[Vector3(1.8, 0.62, 0.8), Vector3(0, 1, 0), 0.2], [Vector3(-1.5, -0.2, 0.97), Vector3(0, 0, 1), 0.25]],
		Vector3(1.7, 0.1, 1.05), [])


# ------------------------------------------------------------------ x_stealth_apc (Pandur I 6x6 layout)
## Low-observable 6x6 APC: Pandur I proportions (5.7 x 2.5 m, axles front, rear pair) under faceted signature panels:
## long glacis, sides sloped in 22 deg, side skirts over the upper half of the wheels, a shrouded low remote weapon
## station with a 12.7 mm, hatches, periscopes, smoke dischargers, louvred exhaust. Unload: the two rear doors swing
## open along the hull sides (as on the Pandur I) and two troops step out.
static func stealth_apc(S: Array, T: Dictionary, a := {}) -> void:
	var hd := _hd(a)
	_wheels(S, T, a, [1.7, -0.75, -1.95], 1.0, 0.55, 0.36, 1, Color8(48, 52, 52), 0.75)
	var Tb := _body(T, a, 1.0)
	var pt := M.part(S, 1)
	var rc := L.rp(BLK)
	var rd := L.rp(BLK_D)
	L.bx(pt, Tb, -2.7, 2.2, -0.9, 0.9, 0.45, 0.62, rd)                                         # belly
	L.bx(pt, Tb, -2.78, 2.2, -1.15, 1.15, 0.62, 1.15, rc)                                      # lower hull
	L.bx(pt, Tb, -2.78, 2.2, -1.25, 1.25, 1.15, 1.82, rc, Vector3(1.0, 0.12, 0.3))             # upper hull: glacis, sloped sides
	L.bx(pt, Tb, 2.2, 2.75, -1.1, 1.1, 0.55, 1.15, rc, Vector3(0.45, 0.0, 0.12))               # wedge bow
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -2.5, 2.3, s * 1.17 - 0.035, s * 1.17 + 0.035, 0.74, 1.15, rd)            # wheel skirts
		M.dpoly(pt, Tb, [Vector3(1.9, s * 1.21, 0.82), Vector3(2.3, s * 1.21, 0.82), Vector3(2.3, s * 1.21, 1.08), Vector3(1.9, s * 1.21, 1.08)],
			TEAMC, Vector3(0, s, 0), true)
		M.dpx(pt, Tb, Vector3(2.62, s * 0.8, 1.0), LAMP, Vector3(1, 0, 0.3))
		M.dpx(pt, Tb, Vector3(-2.79, s * 1.0, 1.4), RED, Vector3(-1, 0, 0))
		var sn := Vector3(0, s, 0.4)
		M.dline(pt, Tb, Vector3(-2.6, s * 1.2, 1.2), Vector3(1.0, s * 1.2, 1.2), CYAN.darkened(0.5), sn)   # signature-panel seam
		if hd:
			for xx: float in [-1.6, -0.4, 0.8]:
				M.dline(pt, Tb, Vector3(xx, s * 1.24, 1.17), Vector3(xx, s * 0.97, 1.8), BLK_D, sn)
			for i in 8:
				M.dpx(pt, Tb, Vector3(-2.4 + 0.6 * i, s * 1.21, 0.76), STEEL_D, Vector3(0, s, 0))
			for i in 4:   # smoke dischargers
				L.cylf(pt, Tb, 0.75, 0.95, 0.035, 1.7, L.rp(GUN), 6, {}, -1.0, s * (0.78 + 0.07 * i))
	# louvred exhaust on the right rear deck
	for i in 4:
		M.dline(pt, Tb, Vector3(-1.9 + 0.12 * i, 0.55, 1.825), Vector3(-1.9 + 0.12 * i, 0.9, 1.825), BLK_D, Vector3(0, 0, 1))
	if a.has("exh"):
		_puff(M.part(S, 2), Tb, Vector3(-1.75, 0.72, 1.83), _f(a, "exh"))
	# driver's periscopes and hatches
	for i in 3:
		M.dpx(pt, Tb, Vector3(1.22, -0.65 + 0.12 * i, 1.83), CYAN, Vector3(0.5, 0, 1))
	var bay := _f(a, "bay")
	_hatch(pt, Tb, Vector3(0.95, -0.55, 1.82), 0.22, 0.0, BLK)
	_hatch(pt, Tb, Vector3(-1.5, -0.5, 1.82), 0.25, bay, BLK)
	_hatch(pt, Tb, Vector3(-1.5, 0.45, 1.82), 0.25, bay * 0.8, BLK)
	# rear ramp: hinged low on the rear plate, lowers to the ground
	# two rear doors (Pandur I), hinged at the rear corners, swing out and back along the hull sides on unload
	if bay > 0.0:
		M.dpoly(pt, Tb, [Vector3(-2.795, -0.7, 0.62), Vector3(-2.795, 0.7, 0.62), Vector3(-2.795, 0.7, 1.6), Vector3(-2.795, -0.7, 1.6)], Color8(14, 16, 16), Vector3(-1, 0, 0))
		M.dpoly(pt, Tb, [Vector3(-2.797, -0.6, 0.62), Vector3(-2.797, 0.6, 0.62), Vector3(-2.797, 0.6, 0.66), Vector3(-2.797, -0.6, 0.66)], Color8(60, 62, 60), Vector3(-1, 0, 0))   # floor sill
	for s: float in [-1.0, 1.0]:
		var an := bay * 2.6
		var hg := Vector3(-2.8, s * 0.76, 0.0)
		var dv := Vector3(-sin(an), -s * cos(an), 0.0) * 0.74
		var nv := Vector3(-cos(an), s * sin(an), 0.0) * 0.06
		M.prism(pt, Tb, [hg + Vector3(0, 0, 0.5), hg + dv + Vector3(0, 0, 0.5), hg + dv + Vector3(0, 0, 1.62), hg + Vector3(0, 0, 1.62)], nv, L.rp(BLK.lightened(0.04)))
		if hd:
			M.dpx(pt, Tb, hg + dv * 0.8 + Vector3(0, 0, 1.0) - nv * 0.2, STEEL_D)   # door handle
			M.dpx(pt, Tb, hg + dv * 0.5 + Vector3(0, 0, 1.4) - nv * 0.2, CYAN)       # vision block
	if bay > 0.5:   # dismounted troops beside the open doors
		_man(S, Tb, Vector3(-2.2, -1.65, 0.0), PI * 0.8, {"helmet": true, "col": VEST, "lean": 0.15})
		_man(S, Tb, Vector3(-1.4, 1.65, 0.0), -PI * 0.6, {"helmet": true, "col": VEST, "crouch": 0.3})
	# shrouded RWS
	var Tt := M.sub(Tb, Vector3(0.2, 0, 1.82), _f(a, "scan"))
	var tu := M.part(S, 2)
	L.bx(tu, Tt, -0.45, 0.42, -0.4, 0.4, 0.0, 0.34, rc, Vector3(0.2, 0.1, 0.12))
	L.bx(tu, Tt, -0.1, 0.25, 0.4, 0.58, 0.05, 0.36, rd)                                         # sight head
	M.dpx(tu, Tt, Vector3(0.26, 0.49, 0.25), CYAN, Vector3(1, 0, 0))
	M.dpx(tu, Tt, Vector3(0.26, 0.45, 0.16), Color8(60, 100, 110), Vector3(1, 0, 0))
	var ld := _f(a, "ld")
	var lid := (0.35 + 0.95 * clampf(ld, 0.0, 1.0)) if ld > 0.0 else 0.0   # lid opens through the reload
	var Tl := M.sub(Tt, Vector3(-0.42, -0.4, 0.34), 0.0, 0.0, -lid)
	L.bx(tu, Tl, 0.0, 0.5, 0.0, 0.3, -0.03, 0.02, rd)                                          # ammunition bay lid
	if ld > 0.0:
		L.bx(tu, Tt, -0.38, 0.0, -0.36, -0.12, 0.2, 0.3 + 0.35 * ld, L.rp(CAN))       # new can
	var Tg := M.sub(Tt, Vector3(0.3, 0, 0.2), 0.0, _f(a, "elev"))
	var k := _f(a, "rec") * 0.05
	L.cylf(tu, Tg, 0.0 - k, 1.32 - k, 0.03, 0.0, L.rp(GUN), 6)
	L.cylf(tu, Tg, 0.0 - k, 0.3 - k, 0.07, 0.0, L.rp(BLK_D), 6)                                 # barrel sleeve (shroud)
	L.cylf(tu, Tg, 1.2 - k, 1.32 - k, 0.045, 0.0, L.rp(GUN), 6)
	if hd:
		M.dline(tu, Tt, Vector3(-0.3, -0.38, 0.345), Vector3(0.2, -0.38, 0.345), BLK_D, Vector3(0, 0, 1))
		L.rod(tu, Tt, Vector3(-0.4, 0.2, 0.34), Vector3(-0.45, 0.2, 0.62), 0.015, L.rp(GUN), 3)   # stub antenna
	_dmg(S, Tb, a, [[Vector3(0.5, 1.21, 0.95), Vector3(0, 1, 0), 0.3], [Vector3(-1.0, -0.4, 1.83), Vector3(0, 0, 1), 0.35]],
		Vector3(1.4, 0.4, 1.7), [])


## Roof hatch at c (half size h), hinged at its rear edge, opened by op.
static func _hatch(pt: Dictionary, T: Dictionary, c: Vector3, h: float, op: float, col: Color) -> void:
	var up := Vector3(0, 0, 1)
	if op <= 0.0:
		for i in 4:
			var p0 := c + Vector3(-h if i == 0 or i == 3 else h, -h if i < 2 else h, 0.01)
			var j := (i + 1) % 4
			var p1 := c + Vector3(-h if j == 0 or j == 3 else h, -h if j < 2 else h, 0.01)
			M.dline(pt, T, p0, p1, col.darkened(0.5), up)
		M.dpx(pt, T, c + Vector3(h * 0.5, 0, 0.02), col.lightened(0.3), up)
		return
	M.dpoly(pt, T, [c + Vector3(-h, -h, 0.01), c + Vector3(h, -h, 0.01), c + Vector3(h, h, 0.01), c + Vector3(-h, h, 0.01)], Color8(12, 12, 12), up)
	var an := op * PI * 0.5
	var e := Vector3(-cos(an), 0, sin(an)) * h * 2.0
	var b0 := c + Vector3(-h, -h, 0.01)
	var b1 := c + Vector3(-h, h, 0.01)
	M.prism(pt, T, [b0, b1, b1 - e, b0 - e], Vector3(0, 0, 0.05), L.rp(col))


# ------------------------------------------------------------------ Ural-4320 6x6 chassis
## Bonneted Ural-4320: ladder frame on three axles (front steers, rear tandem), wide front wings with headlamps,
## grille, two-door cab with a split flat windscreen, mirrors, fuel tanks between the axles, the spare wheel behind
## the cab. armoured: plate cab with vision slits (shock truck). Returns the body pose; the rear module starts at
## x 0.15 going back to -3.75 on a deck at z 1.45.
static func _ural(S: Array, T: Dictionary, a: Dictionary, c: Color, cd: Color, armoured: bool) -> Dictionary:
	var hd := _hd(a)
	_wheels(S, T, a, [2.3, -1.225, -2.625], 1.05, 0.6, 0.4, 1, cd.darkened(0.1), 1.0)
	var Tb := _body(T, a, 1.3)
	var pt := M.part(S, 1)
	var rc := L.rp(c)
	var rd := L.rp(cd)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -3.75, 3.4, s * 0.48 - 0.07, s * 0.48 + 0.07, 0.95, 1.2, L.rp(BLK_D))      # frame rails
	L.bx(pt, Tb, 3.4, 3.62, -1.18, 1.18, 0.75, 1.05, L.rp(STEEL_D))                            # bumper
	if armoured:   # ram plough
		L.bx(pt, Tb, 3.52, 3.68, -1.2, 1.2, 0.6, 1.45, rd, Vector3(0.12, 0.0, 0.0))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Tb, Vector3(3.69, s * 1.0, 0.65), Vector3(3.69, s * 0.3, 1.4), Color8(170, 150, 60), Vector3(1, 0, 0))
	L.bx(pt, Tb, 1.6, 3.4, -0.72, 0.72, 1.2, 2.08, rc, Vector3(0.22, 0.0, 0.1))                 # bonnet
	var gn := Vector3(1, 0, 0)
	M.dpoly(pt, Tb, [Vector3(3.405, -0.6, 1.25), Vector3(3.405, 0.6, 1.25), Vector3(3.405, 0.55, 1.95), Vector3(3.405, -0.55, 1.95)], Color8(24, 26, 26), gn)
	for i in (11 if hd else 6):
		var y := lerpf(-0.5, 0.5, float(i) / (10.0 if hd else 5.0))
		M.dline(pt, Tb, Vector3(3.41, y, 1.3), Vector3(3.41, y, 1.9), cd, gn)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, 1.65, 3.25, s * 0.72, s * 1.22, 1.3, 1.46, rc, Vector3(0.25, 0.05, 0.0))     # front wings
		M.dpoly(pt, Tb, [Vector3(3.26, s * 0.88, 1.33), Vector3(3.26, s * 1.08, 1.33), Vector3(3.26, s * 1.08, 1.52), Vector3(3.26, s * 0.88, 1.52)], LAMP, gn)
		M.dpx(pt, Tb, Vector3(3.6, s * 1.05, 1.06), AMBER, gn)
		L.cylf(pt, Tb, -0.65, 0.2, 0.28, 1.05, L.rp(cd.darkened(0.2)), 10, {}, -1.0, s * 0.95)   # fuel tanks
		if hd:
			L.ring(pt, Tb, -0.4, 1.05, 0.28, BLK_D, 10, s * 0.95)
			L.ring(pt, Tb, 0.0, 1.05, 0.28, BLK_D, 10, s * 0.95)
	# cab
	L.bx(pt, Tb, 0.3, 1.6, -1.15, 1.15, 1.2, 2.87, rc, Vector3(0.1, 0.02, 0.08))
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.05)
		if armoured:
			M.dpoly(pt, Tb, [Vector3(1.585, s * 0.15, 2.38), Vector3(1.585, s * 0.95, 2.38), Vector3(1.585, s * 0.95, 2.46), Vector3(1.585, s * 0.15, 2.46)], Color8(14, 16, 16), Vector3(1, 0, 0.1))
			M.dpoly(pt, Tb, [Vector3(0.6, s * 1.152, 2.3), Vector3(1.3, s * 1.152, 2.3), Vector3(1.3, s * 1.152, 2.37), Vector3(0.6, s * 1.152, 2.37)], Color8(14, 16, 16), sn)
			for i in 6:
				M.dpx(pt, Tb, Vector3(0.4 + 0.22 * i, s * 1.155, 2.65), STEEL, sn)   # plate bolts
		else:
			L.glass(pt, Tb, Vector3(1.595, s * 0.08, 2.15), Vector3(1.595, s * 1.0, 2.15), Vector3(1.53, s * 0.98, 2.72), Vector3(1.53, s * 0.08, 2.72), Vector3(1, 0, 0.12))
			L.glass(pt, Tb, Vector3(0.75, s * 1.152, 2.15), Vector3(1.45, s * 1.152, 2.15), Vector3(1.4, s * 1.1, 2.72), Vector3(0.75, s * 1.1, 2.72), sn)
		M.dline(pt, Tb, Vector3(0.62, s * 1.155, 1.25), Vector3(0.62, s * 1.155, 2.8), cd, sn)   # door seam
		M.dpx(pt, Tb, Vector3(0.75, s * 1.16, 2.05), STEEL, sn)
		M.dpoly(pt, Tb, [Vector3(0.8, s * 1.156, 1.45), Vector3(1.45, s * 1.156, 1.45), Vector3(1.45, s * 1.156, 1.9), Vector3(0.8, s * 1.156, 1.9)], TEAMC, Vector3(0, s, 0), true)
		L.rod(pt, Tb, Vector3(1.5, s * 1.12, 2.4), Vector3(1.62, s * 1.38, 2.45), 0.025, L.rp(GUN), 3)
		L.bx(pt, Tb, 1.56, 1.66, s * 1.38 - 0.05, s * 1.38 + 0.05, 2.3, 2.58, L.rp(GUN))         # mirror
		L.bx(pt, Tb, 0.35, 1.2, s * 1.15, s * 1.25, 1.05, 1.12, L.rp(BLK_D))                     # step
	if a.has("exh"):   # vertical stack behind the cab, right
		var ep := M.part(S, 2)
		L.rod(ep, Tb, Vector3(0.22, 0.95, 1.4), Vector3(0.22, 0.95, 2.95), 0.06, L.rp(GUN), 5)
		_puff(ep, Tb, Vector3(0.22, 0.95, 2.95), _f(a, "exh"))
	else:
		L.rod(pt, Tb, Vector3(0.22, 0.95, 1.4), Vector3(0.22, 0.95, 2.95), 0.06, L.rp(GUN), 5)
	var sw := _f(a, "sway") + (0.5 * sin(_f(a, "D") * 3.0) if _moving(a) else 0.0)
	var ab := Vector3(0.4, -1.05, 2.87)
	var am := ab + Vector3(-0.08 - 0.06 * sw, 0, 0.7)
	L.rod(pt, Tb, ab, am, 0.014, L.rp(GUN), 3)
	M.dline(pt, Tb, am, am + Vector3(-0.15 - 0.15 * sw, 0, 0.55), Color8(30, 32, 32))
	L.bx(pt, Tb, -3.8, -3.65, -1.0, 1.0, 0.85, 1.1, L.rp(STEEL_D))                             # rear bumper
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, Tb, Vector3(-3.81, s * 0.85, 1.0), RED, Vector3(-1, 0, 0))
		for xa: float in [-1.225, -2.625]:   # rear mudguards
			L.bx(pt, Tb, xa - 0.68, xa + 0.68, s * 0.85, s * 1.27, 1.3, 1.36, rd)
	return Tb


# ------------------------------------------------------------------ x_shock_truck
## Shock (assault) truck: armoured Ural-4320 gun truck after the improvised gun trucks: plate cab with slits, ram
## plough, an armoured box on the bed (riveted plates, firing ports, slat panels) with a twin 14.5 mm on a ring
## pedestal over the cab and its gunner; unload: the rear box door drops and an assault man jumps down.
static func shock_truck(S: Array, T: Dictionary, a := {}) -> void:
	var hd := _hd(a)
	var Tb := _ural(S, T, a, GRY, GRY_D, true)
	var pt := M.part(S, 1)
	var rc := L.rp(GRY)
	L.bx(pt, Tb, -3.75, 0.15, -1.2, 1.2, 1.2, 1.45, L.rp(GRY_D))                                # bed floor
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -3.75, 0.15, s * 1.15 - 0.06, s * 1.15 + 0.06, 1.45, 2.55, rc)               # box walls
		var sn := Vector3(0, s, 0)
		for i in 4:
			M.dpoly(pt, Tb, [Vector3(-3.3 + 0.9 * i, s * 1.215, 2.2), Vector3(-3.05 + 0.9 * i, s * 1.215, 2.2), Vector3(-3.05 + 0.9 * i, s * 1.215, 2.28), Vector3(-3.3 + 0.9 * i, s * 1.215, 2.28)],
				Color8(14, 16, 16), sn)   # firing ports
		if hd:
			for i in 12:
				M.dpx(pt, Tb, Vector3(-3.6 + 0.32 * i, s * 1.215, 2.48), STEEL, sn)
				M.dpx(pt, Tb, Vector3(-3.6 + 0.32 * i, s * 1.215, 1.52), STEEL, sn)
			for i in 9:   # slat armour bars standing off the box
				var x := -3.5 + 0.42 * i
				M.dline(pt, Tb, Vector3(x, s * 1.28, 1.55), Vector3(x, s * 1.28, 2.1), STEEL_D, sn)
			M.dline(pt, Tb, Vector3(-3.6, s * 1.28, 1.8), Vector3(0.0, s * 1.28, 1.8), STEEL_D, sn)
	L.bx(pt, Tb, 0.05, 0.15, -1.15, 1.15, 1.45, 2.55, rc)
	var bay := _f(a, "bay")
	var ph := bay * PI
	var b0 := Vector3(-3.75, -1.1, 1.45)
	var b1 := Vector3(-3.75, 1.1, 1.45)
	var e := Vector3(-sin(ph), 0, cos(ph)) * 1.05
	M.prism(pt, Tb, [b0, b1, b1 + e, b0 + e], Vector3(cos(ph), 0, sin(ph)) * 0.06, rc)         # rear door
	if bay > 0.5:
		_man(S, Tb, Vector3(-1.9, 1.65, 0.0), PI * 0.6, {"helmet": true, "lean": 0.2, "col": VEST})
	# ring pedestal and twin heavy MG
	var Tw := M.sub(Tb, Vector3(-1.4, 0, 1.45), _f(a, "scan"))
	var gp := M.part(S, 2)
	L.cylz(gp, Tw, 0.0, 0.0, 0.0, 1.55, 0.1, L.rp(GUN), 8)
	L.cylz(gp, Tw, 0.0, 0.0, 1.0, 1.08, 0.75, L.rp(GRY_D), 14)                                  # ring
	var Tg := M.sub(Tw, Vector3(0, 0, 1.75), 0.0, _f(a, "elev"))
	var k := _f(a, "rec") * 0.05
	L.bx(gp, Tw, 0.3, 0.38, -0.55, 0.55, 1.4, 1.62, L.rp(STEEL_D))                              # shield, low
	for s: float in [-1.0, 1.0]:
		L.bx(gp, Tw, 0.3, 0.38, s * 0.2 if s > 0 else -0.55, 0.55 if s > 0 else -0.2, 1.62, 2.05, L.rp(STEEL_D))
		var y := s * 0.12
		L.bx(gp, Tg, -0.55 - k, 0.2 - k, y - 0.07, y + 0.07, -0.07, 0.08, L.rp(GUN))
		L.cylf(gp, Tg, 0.2 - k, 1.4 - k, 0.03, 0.0, L.rp(GUN), 6, {}, -1.0, y)
		L.cylf(gp, Tg, 0.2 - k, 0.55 - k, 0.05, 0.0, L.rp(Color8(56, 58, 56)), 6, {}, -1.0, y)
		L.cylf(gp, Tg, 1.3 - k, 1.45 - k, 0.045, 0.0, L.rp(GUN), 6, {}, -1.0, y)
	var ld := _f(a, "ld")
	var cu := (0.12 + 0.4 * clampf(ld, 0.0, 1.0)) if ld > 0.0 else 0.0   # can lifted up to the feed
	L.bx(gp, Tg, -0.4, -0.05, -0.42, -0.22, -0.18 + cu, 0.07 + cu, L.rp(CAN))
	L.bx(gp, Tg, -0.4, -0.05, 0.22, 0.42, -0.18, 0.07, L.rp(CAN))
	M.dpx(gp, Tg, Vector3(-0.1, 0.0, 0.14), CYAN, Vector3(0, 0, 1))                              # sight glass
	if ld > 0.0:   # both feed covers swing up as the belts go in
		var fo := 0.3 + 1.0 * clampf(ld, 0.0, 1.0)
		for s: float in [-1.0, 1.0]:
			var y := s * 0.12
			M.dpoly(gp, Tg, [Vector3(-0.5 - k, y - 0.07, 0.08), Vector3(-0.1 - k, y - 0.07, 0.08), Vector3(-0.1 - k, y - 0.07 + 0.16 * cos(fo), 0.08 + 0.16 * sin(fo)),
				Vector3(-0.5 - k, y - 0.07 + 0.16 * cos(fo), 0.08 + 0.16 * sin(fo))], Color8(60, 64, 64), Vector3(0, 0, 1))
	var gh: Array = [Vector3(-0.62 - k, -0.12, 1.75), Vector3(-0.62 - k, 0.12, 1.75)]
	if ld > 0.0:
		gh = [Vector3(-0.3, -0.35, 1.85 + cu), Vector3(-0.1, -0.3, 1.85 + cu)]
	_dmg(S, Tb, a, [[Vector3(-1.5, 1.21, 2.0), Vector3(0, 1, 0), 0.35], [Vector3(2.5, 0.73, 1.7), Vector3(0, 1, 0), 0.3]],
		Vector3(2.6, 0.2, 2.1), [])


# ------------------------------------------------------------------ x_recovery_truck
## Recovery truck on the Ural-4320 after the KET-L: flat rear deck with a slewing jib crane at the rear (luffing ram,
## wire rope, hook block), stabiliser legs, an underlift tow fork, front winch, tool lockers, spare wheel, amber
## beacons. Work (fire / unload frames): the jib slews out and luffs down, the hook drops, the legs go down.
static func recovery_truck(S: Array, T: Dictionary, a := {}) -> void:
	var hd := _hd(a)
	var Tb := _ural(S, T, a, TAN, TAN_D, false)
	var pt := M.part(S, 1)
	var wk := maxf(_f(a, "work"), _f(a, "bay"))
	L.bx(pt, Tb, -3.75, 0.15, -1.2, 1.2, 1.2, 1.45, L.rp(TAN_D))                                # deck
	if hd:
		for i in 10:
			M.dline(pt, Tb, Vector3(-3.7 + 0.38 * i, -1.18, 1.455), Vector3(-3.7 + 0.38 * i, 1.18, 1.455), TAN_D.darkened(0.25), Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, Tb, -1.0, -0.1, s * 0.8, s * 1.2, 1.45, 2.05, L.rp(TAN))                         # tool lockers
		M.dline(pt, Tb, Vector3(-0.55, s * 1.205, 1.5), Vector3(-0.55, s * 1.205, 2.0), TAN_D, Vector3(0, s, 0))
		M.dpx(pt, Tb, Vector3(-0.65, s * 1.21, 1.8), STEEL, Vector3(0, s, 0))
		var lg := 0.55 * wk                                                                      # stabiliser legs
		L.bx(pt, Tb, -3.5, -3.3, s * 1.2, s * 1.32, 0.95 - lg, 1.45, L.rp(Color8(200, 160, 60)))
		L.bx(pt, Tb, -3.55, -3.25, s * 1.14, s * 1.38, 0.9 - lg, 0.97 - lg, L.rp(STEEL_D))
	L.cylf(pt, Tb, -0.05, 0.12, 0.5, 2.45, L.rp(RUBBER), 14, {"edge": false})                    # spare wheel behind the cab
	L.cylf(pt, Tb, 0.12, 0.15, 0.27, 2.45, L.rp(TAN_D), 10, {"edge": false})
	# front winch drum on the bumper
	L.cylr(pt, Tb, 3.66, 1.12, -0.35, 0.35, 0.12, L.rp(GUN), 8)
	M.dline(pt, Tb, Vector3(3.78, -0.3, 1.12), Vector3(3.78, 0.3, 1.12), STEEL, Vector3(1, 0, 0))
	# underlift tow fork at the rear
	L.beam(pt, Tb, Vector3(-3.75, 0, 0.9), Vector3(-3.92, 0, 0.75 - 0.2 * wk), 0.16, 0.12, L.rp(GUN))
	L.bx(pt, Tb, -3.98, -3.86, -0.5, 0.5, 0.68 - 0.2 * wk, 0.78 - 0.2 * wk, L.rp(Color8(200, 160, 60)))
	# beacons on the cab roof
	var bl := 0.5 + 0.5 * sin(TAU * _f(a, "t") * 2.0) if wk > 0.0 or a.has("idle") else 0.0
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, Tb, 1.2, s * 0.8, 2.87, 2.99, 0.07, L.rp(AMBER.lerp(Color8(255, 220, 120), bl)), 6)
	# slewing jib crane
	var cr := M.part(S, 2)
	var Tc := M.sub(Tb, Vector3(-2.7, 0, 1.45), _f(a, "scan") * 0.5 + 0.55 * wk)
	L.cylz(cr, Tc, 0.0, 0.0, 0.0, 0.25, 0.55, L.rp(GUN), 12)                                   # slewing ring
	L.bx(cr, Tc, -0.45, 0.35, -0.35, 0.35, 0.25, 0.85, L.rp(TAN), Vector3(0.12, 0.05, 0.05))    # crane house
	L.bx(cr, Tc, -0.2, 0.2, -0.32, -0.2, 0.55, 1.05, L.rp(TAN_D))
	var el := 0.78 - 0.4 * wk
	var bp := Vector3(0.1, 0, 0.75)
	var bl2 := 3.3
	var tip := bp + Vector3(cos(el), 0, sin(el)) * bl2
	L.beam(cr, Tc, bp, tip, 0.22, 0.26, L.rp(TAN))                                              # jib
	L.beam(cr, Tc, bp + Vector3(cos(el), 0, sin(el)) * 1.2, tip, 0.15, 0.18, L.rp(TAN.lightened(0.05)))   # telescopic section
	var ra := Vector3(0.3, 0, 0.3)
	var rb := bp + Vector3(cos(el), 0, sin(el)) * 1.3 - Vector3(-sin(el), 0, cos(el)) * 0.12
	L.rod(cr, Tc, ra, rb, 0.07, L.rp(GUN), 6)                                                    # luffing ram
	L.rod(cr, Tc, ra + (rb - ra) * 0.55, rb, 0.04, L.rp(STEEL), 5)
	if hd:
		for i in 5:
			var q := bp + Vector3(cos(el), 0, sin(el)) * (0.4 + 0.55 * i)
			M.dpx(cr, Tc, q + Vector3(-sin(el), 0.12, cos(el)) * 0.0 + Vector3(0, 0.115, 0), Color8(40, 38, 30), Vector3(0, 1, 0))
		L.ring(cr, M.sub(Tc, Vector3.ZERO, PI * 0.5), 0.0, 0.0, 0.55, STEEL_D, 14)
	# wire rope and hook block, swinging with the sway
	var hang := 0.6 + 1.6 * wk
	var swg := 0.08 * _f(a, "sway") + (0.06 * sin(_f(a, "D") * 2.0) if _moving(a) else 0.0)
	var hk := tip + Vector3(-swg, 0, -hang)
	M.dline(cr, Tc, tip, hk, Color8(40, 40, 36), Vector3(0, 1, 0))
	M.dline(cr, Tc, tip + Vector3(0, 0.03, 0), hk + Vector3(0, 0.03, 0), Color8(40, 40, 36), Vector3(0, -1, 0))
	L.bx(cr, Tc, hk.x - 0.1, hk.x + 0.1, -0.08, 0.08, hk.z - 0.22, hk.z, L.rp(Color8(200, 160, 60)))
	M.dline(cr, Tc, hk + Vector3(0, 0, -0.22), hk + Vector3(0.08, 0, -0.34), STEEL, Vector3(0, 1, 0))
	_dmg(S, Tb, a, [[Vector3(-0.5, 1.21, 1.8), Vector3(0, 1, 0), 0.3], [Vector3(2.4, 0.73, 1.75), Vector3(0, 1, 0), 0.3]],
		Vector3(2.6, 0.2, 2.1), [[Vector3(1.59, 0.5, 2.4), Vector3(1, 0, 0.1)]])


# ------------------------------------------------------------------ x_ghost_drone_carrier
## Drone carrier on the Ural-4320: a faceted low-observable launch box on the bed with two roof hatches over four
## quad-rotor drones on cradles, a datalink mast and an RF dome on the cab. Fire: the hatches open and a drone lifts
## off its cradle with its rotors spinning. Reload / unload: the hatches open and the cradle lift raises a fresh drone.
static func drone_carrier(S: Array, T: Dictionary, a := {}) -> void:
	var hd := _hd(a)
	var Tb := _ural(S, T, a, BLK, BLK_D, false)
	var pt := M.part(S, 1)
	var rc := L.rp(BLK)
	L.bx(pt, Tb, -3.75, 0.15, -1.2, 1.2, 1.2, 1.45, L.rp(BLK_D))
	L.bx(pt, Tb, -3.7, 0.1, -1.2, 1.2, 1.45, 2.55, rc, Vector3(0.1, 0.1, 0.25))                  # launch box, sides raked
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.25)
		M.dline(pt, Tb, Vector3(-3.6, s * 1.08, 2.0), Vector3(0.0, s * 1.08, 2.0), CYAN.darkened(0.5), sn)
		if hd:
			for xx: float in [-2.8, -1.8, -0.8]:
				M.dline(pt, Tb, Vector3(xx, s * 1.2, 1.46), Vector3(xx, s * 0.95, 2.54), BLK_D, sn)
			L.bx(pt, Tb, -3.4, -2.9, s * 1.12, s * 1.22, 1.55, 1.75, L.rp(GUN))                  # cable box
	var fr := _f(a, "fire") if a.has("fire") else 0.0
	var firing := a.has("fire") and (fr > 0.0 or _f(a, "flash") > 0.0)
	var ld := _f(a, "ld")
	var op := maxf(_f(a, "bay"), (0.35 + 0.65 * clampf(ld, 0.0, 1.0)) if ld > 0.0 else 0.0)
	if firing:   # open, launch, close again by the end of the burst
		op = 1.0 if fr < 0.5 else maxf(0.0, 1.0 - (fr - 0.5) * 4.0)
	var dk := M.part(S, 2)
	for h in 2:
		var xc := -2.8 + 1.85 * h
		var o2 := op if h == 0 else op * 0.85
		for s: float in [-1.0, 1.0]:   # two leaves per hatch, hinged at the sides
			var hy := s * 0.95
			var an := o2 * 1.75
			var w := Vector3(0, -s * cos(an), sin(an)) * 0.9
			var p0 := Vector3(xc - 0.75, hy, 2.555)
			var p1 := Vector3(xc + 0.75, hy, 2.555)
			M.prism(dk, Tb, [p0, p1, p1 + w, p0 + w], Vector3(0, 0, -0.04) if o2 <= 0.0 else Vector3(0, s * 0.04, 0), rc)
		if o2 > 0.0:
			M.dpoly(dk, Tb, [Vector3(xc - 0.75, -0.9, 2.552), Vector3(xc + 0.75, -0.9, 2.552), Vector3(xc + 0.75, 0.9, 2.552), Vector3(xc - 0.75, 0.9, 2.552)], Color8(12, 14, 14), Vector3(0, 0, 1))
			for q in 2:   # drones on their cradles
				var c := Vector3(xc - 0.35 + 0.7 * q, 0.0, 2.6)
				var up := 0.0
				var spin := false
				if h == 0 and q == 1 and firing and fr >= 0.5:
					continue   # launched
				if h == 0 and q == 1 and firing:
					up = 0.15 + 0.3 * clampf(fr + 0.2 * _f(a, "flash"), 0.0, 1.0)
					spin = true
				if h == 1 and q == 0 and ld > 0.0:
					up = 0.45 * ld
				_drone(S, Tb, c + Vector3(0, 0, up), spin, _f(a, "t") + fr, hd)
		else:
			M.dline(dk, Tb, Vector3(xc, -0.9, 2.56), Vector3(xc, 0.9, 2.56), BLK_D, Vector3(0, 0, 1))
	# datalink mast (folded) and RF dome
	L.cylz(pt, Tb, 0.9, 0.0, 2.87, 3.05, 0.32, L.rp(GRY_D), 10, {}, 0.18)
	M.dpx(pt, Tb, Vector3(1.2, 0.0, 2.98), CYAN, Vector3(1, 0, 0.3))
	L.beam(pt, Tb, Vector3(-0.1, -0.9, 2.6), Vector3(-3.4, -0.9, 2.66), 0.08, 0.08, L.rp(GUN))
	L.bx(pt, Tb, -3.55, -3.3, -1.0, -0.8, 2.6, 2.75, L.rp(GRY_D))
	_dmg(S, Tb, a, [[Vector3(-1.5, 1.1, 2.0), Vector3(0, 1, 0.25), 0.35], [Vector3(2.5, 0.73, 1.7), Vector3(0, 1, 0), 0.3]],
		Vector3(2.6, 0.2, 2.1), [])


## Quad-rotor drone: body pod with a camera, four arms with motors; rotors stopped (two-blade) or spinning (disc).
static func _drone(S: Array, T: Dictionary, c: Vector3, spin: bool, ph: float, hd: bool) -> void:
	var pt := M.part(S, 3)
	L.bx(pt, T, c.x - 0.18, c.x + 0.18, c.y - 0.09, c.y + 0.09, c.z, c.z + 0.1, L.rp(GRY_D))
	M.dpx(pt, T, c + Vector3(0.19, 0, 0.04), CYAN, Vector3(1, 0, 0))
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var m := c + Vector3(cos(t) * 0.3, sin(t) * 0.3, 0.08)
		M.dline(pt, T, c + Vector3(0, 0, 0.07), m, GUN, Vector3(0, 0, 1))
		L.cylz(pt, T, m.x, m.y, m.z, m.z + 0.05, 0.035, L.rp(GUN), 6)
		if spin:
			L.cylz(pt, T, m.x, m.y, m.z + 0.05, m.z + 0.055, 0.17, L.rp(Color(0.55, 0.6, 0.6, 0.35)), 10, {"edge": false})
			var ra := TAU * ph * 3.0 + i
			M.dline(pt, T, m + Vector3(cos(ra) * 0.16, sin(ra) * 0.16, 0.06), m + Vector3(-cos(ra) * 0.16, -sin(ra) * 0.16, 0.06), Color8(150, 156, 156), Vector3(0, 0, 1))
		else:
			var ra := t + 0.6
			M.dline(pt, T, m + Vector3(cos(ra) * 0.15, sin(ra) * 0.15, 0.06), m + Vector3(-cos(ra) * 0.15, -sin(ra) * 0.15, 0.06), Color8(20, 20, 20), Vector3(0, 0, 1))
	if hd:
		M.dpx(pt, T, c + Vector3(-0.18, 0, 0.11), Color8(200, 60, 50), Vector3(0, 0, 1))
