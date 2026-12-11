extends RefCounted
## G13 slice 8 LOG-05-R: UNDERSTRIKE maglev design proposals (owner interview 2026-12-10, brief "UNDERSTRIKE maglev
## design brief (G13 LOG-05)"). Metre-scale models on the project kit (tools/art/g12_lib.gd: 4 m per tile, 9.8 px per
## metre of height, light from the upper left). Local f = forward, r = right, z = up; z = 0 is the trough floor.
## Design proposals for the owner's review only: nothing here is wired into the game.
##
## Owner decisions this draws:
##   - one hybrid train: runs in a U-shaped concrete trough, cruises on superconducting side-wall coils (SCMaglev EDS),
##     hovers at stations on wraparound beam magnets round a centre steel rail (Transrapid EMS); no wheels, steel skids;
##   - unarmed logistics; nose car + supply (pallets), bulk hopper, tanker, vehicle-carrier and troop/resident cars,
##     assembled per order (no shipping containers: the game has none);
##   - faceted military armour, bunker grey-green with team patches, deep red coils (the Gryphon / Seraph pod colour);
##     signature: the whole train visibly lifts off its skids and red light floods the trough under it.
## Pose dictionary a (every key optional):
##   lift  0 (sitting on its skids, coils dark) .. 1 (hovering, gap open, trough lit red)
##   glow  coil glow 0..1 (defaults to lift)
##   run   0..1 cruise: the station beam clamps fold up, the coil glow streaks along the walls
##   ph    animation phase 0..1 for the travelling coil pulse
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const UH := A.UH            # UNDERSTRIKE hull: bunker grey-green (the air wing's)
const UD := A.UD
const UP := A.UP
const DARK := A.DARK
const STEEL := A.STEEL
const STEEL_D := A.STEEL_D
const GLASS := A.GLASS
const LENS := A.LENS
const AMBER := A.AMBER
const WHITE := A.WHITE
const HAZ_Y := A.HAZ_Y
const HAZ_K := A.HAZ_K
const TEAMG := A.TEAMG
const CONC := Color8(132, 132, 122)       # trough concrete
const CONC_D := Color8(104, 104, 96)
const COIL_OFF := Color8(86, 34, 34)       # coil, unpowered: deep red
const COIL_ON := Color8(236, 62, 52)       # coil, powered
const COIL_HOT := Color8(255, 150, 120)
const GLOW := Color(1.0, 0.18, 0.12, 0.42) # red light flooding the trough
const GLOW_SOFT := Color(1.0, 0.25, 0.18, 0.22)
const OCHRE := Color8(150, 120, 66)
const SLATE := Color8(78, 88, 104)
const OLIVE := Color8(96, 98, 64)

const LIFT_M := 0.32        # hover gap at full lift (drawn ~2x the real 100-150 mm so it reads at game scale)
const DECK := 1.25          # car body floor above the trough floor (= platform height)
const TW := 1.9             # trough outer half-width (lane 3.8 m in the 8 m Leviathan gallery)
const TI := 1.55            # trough inner half-width
const TH := 1.1             # trough wall height
const RW := 1.7             # car body half-width (3.4 m)
const PITCH := 18.6         # car length incl. gangway (18 m body)
const NOSE_L := 20.0

## id -> [designation, name, role, sub]
const CARS := [
	["nose", "UM-1", "STILETTO NOSE CAR", "CREW CAB - SENSOR HEAD - CRYO PLANT"],
	["supply", "UM-2", "SUPPLY CAR", "26 PALLETS - AMMO FOOD MEDICINE TIMBER - ROLLER FLOOR"],
	["bulk", "UM-6", "BULK HOPPER CAR", "ORE SALVAGE RARE METALS - 3 POCKETS - BOTTOM GATES"],
	["tank", "UM-3", "TANKER CAR", "FUEL OR WATER - 60 M3 SADDLE TANK"],
	["vehc", "UM-4", "VEHICLE CARRIER", "2 SLIDING VEHICLE TRAYS - SIDE TRANSFER"],
	["troop", "UM-5", "TROOP / RESIDENT CAR", "48 SEATS OR 72 EVACUEES - 4 PLUG DOORS"],
	["air_w", "UM-7", "AIRFRAME CAR - WYVERN", "1 WYVERN WINGS OFF - PANELS IN THE WELL - SIDE CRADLE"],
	["air_b", "UM-7B", "AIRFRAME CAR - BASILISK", "2 BASILISKS WINGS OFF - PANELS IN THE WELL - SIDE CRADLE"],
	["drone", "UM-7D", "DRONE CANISTER CAR", "48 FURIES CANISTERS IN 4 CASSETTES - 1 CHAIN MAGAZINE"],
	["mag", "UM-8", "AIR MAGAZINE CAR", "4 VENTED CELLS - BAY RACKS PODS BELTS NOSES FLARES"]]


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	match id:
		"nose": nose(S, T, a)
		"supply": supply_car(S, T, a)
		"bulk": bulk_car(S, T, a)
		"tank": tanker(S, T, a)
		"vehc": carrier(S, T, a)
		"troop": troop(S, T, a)
		"air_w": airframe_car(S, T, a, "ua01")
		"air_b": airframe_car(S, T, a, "ua03")
		"drone": drone_car(S, T, a)
		"mag": magazine_car(S, T, a)


static func _lift(a: Dictionary) -> float:
	return clampf(float(a.get("lift", 1.0)), 0.0, 1.0)


static func _glow(a: Dictionary) -> float:
	return clampf(float(a.get("glow", _lift(a))), 0.0, 1.0)


static func _coil_col(g: float) -> Color:
	return COIL_OFF.lerp(COIL_ON, g)


## Faceted body section (6 points): flat roof, chine, flat belly. Same family as the air wing's stealth hulls.
static func _sec(rw: float, z0: float, z1: float, tw := 0.6, bw := 0.82, chine := 0.42) -> PackedVector2Array:
	var zc := lerpf(z0, z1, chine)
	return PackedVector2Array([Vector2(rw * tw, z1), Vector2(rw, zc), Vector2(rw * bw, z0),
		Vector2(-rw * bw, z0), Vector2(-rw, zc), Vector2(-rw * tw, z1)])


static func _haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		M.dline(pt, T, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), HAZ_Y if i % 2 == 0 else HAZ_K, nl)


## Car number stencil: a white block-letter code on a side face (n marks), as painted on rolling stock.
static func _stencil(pt: Dictionary, T: Dictionary, f: float, x: float, z: float, s: float, n := 5) -> void:
	var nl := Vector3(0, s, 0)
	for i in n:
		var ff := f + i * 0.2
		var tall := i % 3 != 1
		M.dline(pt, T, Vector3(ff, x, z), Vector3(ff, x, z + (0.22 if tall else 0.12)), WHITE, nl)
	M.dline(pt, T, Vector3(f, x, z - 0.08), Vector3(f + (n - 1) * 0.2, x, z - 0.08), Color8(190, 190, 180), nl)


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, -hw, z), Vector3(f1, -hw, z), Vector3(f1, hw, z), Vector3(f0, hw, z)], TEAMG,
		Vector3(0, 0, 1), true)


# ------------------------------------------------------------------ guideway
## Straight U-trough from f0 to f1. opt: beam (station centre rail for the hover clamps), glow 0..1 with glow_f
## [f0, f1] (where the red light floods the floor: under a hovering car), pulse (phase of a coil pulse running along
## the walls, < 0 = none), cut (draw only the far wall: cutaway for close views), plain (no coil panels).
static func guideway(S: Array, T: Dictionary, f0: float, f1: float, opt := {}) -> void:
	var pt := M.part(S, -1.0)
	var steel := bool(opt.get("steel", false))
	var cr: Array = L.rp(Color8(92, 96, 100) if steel else CONC)
	L.bx(pt, T, f0, f1, -TW, TW, -0.45, 0.0, L.rp(Color8(66, 70, 74) if steel else CONC_D))   # floor slab
	for s: float in [-1.0, 1.0]:
		if bool(opt.get("cut", false)) and s > 0.0:
			continue
		L.bx(pt, T, f0, f1, minf(s * TI, s * TW), maxf(s * TI, s * TW), 0.0, TH, cr, Vector3(0, 0, 0.04))
		var n := int(floor((f1 - f0) / 2.0))
		var g := float(opt.get("glow", 0.0))
		var gf: Array = opt.get("glow_f", [f0, f1])
		var pulse := float(opt.get("pulse", -1.0))
		if not bool(opt.get("plain", false)):
			for i in n:   # coil panels on the inner wall face: levitation/guidance (upper) and propulsion (lower)
				var fa := f0 + 0.2 + i * 2.0
				var fb := fa + 1.6
				var fm := (fa + fb) * 0.5
				var lit := g if fm >= float(gf[0]) - 1.0 and fm <= float(gf[1]) + 1.0 else 0.0
				if pulse >= 0.0:
					var d := fposmod((fm - f0) / maxf(1.0, f1 - f0) - pulse, 1.0)
					lit = maxf(lit, clampf(1.0 - d * 6.0, 0.0, 1.0))
				var x := s * TI
				var nl := Vector3(0, -s, 0)
				M.dpoly(pt, T, [Vector3(fa, x, 0.25), Vector3(fb, x, 0.25), Vector3(fb, x, 0.95), Vector3(fa, x, 0.95)],
					DARK, nl)
				M.dline(pt, T, Vector3(fa + 0.1, x, 0.78), Vector3(fb - 0.1, x, 0.78), _coil_col(lit), nl)   # figure-8 coil
				M.dline(pt, T, Vector3(fa + 0.1, x, 0.48), Vector3(fb - 0.1, x, 0.48), _coil_col(lit * 0.8), nl)
				if lit > 0.6:
					M.dline(pt, T, Vector3(fa + 0.3, x, 0.63), Vector3(fb - 0.3, x, 0.63), COIL_HOT, nl)
		M.dline(pt, T, Vector3(f0, s * TW, TH), Vector3(f1, s * TW, TH), CONC_D, Vector3(0, s, 0))
	if bool(opt.get("beam", false)):   # station centre rail the hover clamps wrap (EMS)
		var bp := M.part(S, -0.9)
		L.bx(bp, T, f0, f1, -0.22, 0.22, 0.0, 0.42, L.rp(STEEL_D))
		L.bx(bp, T, f0, f1, -0.5, 0.5, 0.42, 0.6, L.rp(STEEL))
	var g2 := float(opt.get("glow", 0.0))
	if g2 > 0.01:   # red light flooding the trough floor under the hovering car
		var gf2: Array = opt.get("glow_f", [f0, f1])
		var c := Color(GLOW.r, GLOW.g, GLOW.b, GLOW.a * g2)
		M.dpoly(pt, T, [Vector3(gf2[0], -TI, 0.01), Vector3(gf2[1], -TI, 0.01), Vector3(gf2[1], TI, 0.01),
			Vector3(gf2[0], TI, 0.01)], c, Vector3(0, 0, 1))
		var c2 := Color(GLOW_SOFT.r, GLOW_SOFT.g, GLOW_SOFT.b, GLOW_SOFT.a * g2)
		M.dpoly(pt, T, [Vector3(float(gf2[0]) - 2.0, -TI, 0.012), Vector3(float(gf2[1]) + 2.0, -TI, 0.012),
			Vector3(float(gf2[1]) + 2.0, TI, 0.012), Vector3(float(gf2[0]) - 2.0, TI, 0.012)], c2, Vector3(0, 0, 1))


# ------------------------------------------------------------------ running gear (shared by every car)
## Two bogies per car at fb[]: skirts that hang into the trough either side, each holding a superconducting magnet
## cryostat that faces the side-wall coils, a steel skid underneath, and a centre clamp that wraps the station rail.
static func _bogies(S: Array, T: Dictionary, fb: Array, a: Dictionary) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	var run := clampf(float(a.get("run", 0.0)), 0.0, 1.0)
	var pt := M.part(S, 0.0)
	for fc: float in fb:
		for s: float in [-1.0, 1.0]:
			var r0 := s * 1.02
			var r1 := s * 1.42
			L.bx(pt, T, fc - 1.6, fc + 1.6, minf(r0, r1), maxf(r0, r1), 0.2 + lz, DECK + lz, L.rp(UD), Vector3(0.25, 0.25, 0.0))
			var x := s * 1.425
			var nl := Vector3(0, s, 0)
			M.dpoly(pt, T, [Vector3(fc - 1.2, x, 0.45 + lz), Vector3(fc + 1.2, x, 0.45 + lz), Vector3(fc + 1.2, x, 0.95 + lz),
				Vector3(fc - 1.2, x, 0.95 + lz)], DARK, nl)                                  # cryostat face
			for k in 3:
				var cc := _coil_col(g)
				M.dline(pt, T, Vector3(fc - 1.0 + k * 0.8, x, 0.52 + lz), Vector3(fc - 0.5 + k * 0.8, x, 0.52 + lz), cc, nl)
				M.dline(pt, T, Vector3(fc - 1.0 + k * 0.8, x, 0.88 + lz), Vector3(fc - 0.5 + k * 0.8, x, 0.88 + lz), cc, nl)
				M.dline(pt, T, Vector3(fc - 1.0 + k * 0.8, x, 0.52 + lz), Vector3(fc - 1.0 + k * 0.8, x, 0.88 + lz), cc, nl)
				M.dline(pt, T, Vector3(fc - 0.5 + k * 0.8, x, 0.52 + lz), Vector3(fc - 0.5 + k * 0.8, x, 0.88 + lz), cc, nl)
			L.bx(pt, T, fc - 1.4, fc + 1.4, minf(s * 0.98, s * 1.36), maxf(s * 0.98, s * 1.36), lz, 0.2 + lz, L.rp(STEEL))   # skid shoe
			_haz(pt, T, Vector3(fc - 1.6, x, 0.25 + lz), Vector3(fc + 1.6, x, 0.25 + lz), 8, nl)
		# centre clamp: two C-jaws that wrap the station rail; folded up in cruise
		var cz := lerpf(0.3, 0.75, run) + lz
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, fc - 1.0, fc + 1.0, minf(s * 0.55, s * 0.8), maxf(s * 0.55, s * 0.8), cz, DECK + lz, L.rp(STEEL_D))
			L.bx(pt, T, fc - 1.0, fc + 1.0, minf(s * 0.3, s * 0.8), maxf(s * 0.3, s * 0.8), cz, cz + 0.12, L.rp(STEEL_D))
		L.bx(pt, T, fc - 0.8, fc + 0.8, -0.55, 0.55, cz + 0.62, DECK + lz, L.rp(DARK))
	# red light in the gap under the body
	if g > 0.05 and lz > 0.02:
		var gp := M.part(S, 0.05)
		for fc: float in fb:
			for s: float in [-1.0, 1.0]:
				M.dline(gp, T, Vector3(fc - 1.5, s * 1.44, 0.2 + lz * 0.5), Vector3(fc + 1.5, s * 1.44, 0.2 + lz * 0.5),
					Color(COIL_HOT.r, COIL_HOT.g, COIL_HOT.b, g), Vector3(0, s, 0))


## Underframe + skirt that spans the car between the bogies, and the gangway bellows at the car ends.
static func _frame(pt: Dictionary, T: Dictionary, f0: float, f1: float, lz: float, g: float) -> void:
	L.bx(pt, T, f0, f1, -RW * 0.9, RW * 0.9, DECK - 0.15 + lz, DECK + 0.05 + lz, L.rp(STEEL_D))
	for s: float in [-1.0, 1.0]:   # red coil line along the skirt edge: the family mark
		M.dline(pt, T, Vector3(f0 + 0.4, s * RW * 0.92, DECK - 0.05 + lz), Vector3(f1 - 0.4, s * RW * 0.92, DECK - 0.05 + lz),
			_coil_col(maxf(g, 0.25)), Vector3(0, s, 0))


static func _gangway(pt: Dictionary, T: Dictionary, f: float, dirn: float, lz: float) -> void:
	var fa := f
	var fb := f + dirn * 0.32
	L.bx(pt, T, minf(fa, fb), maxf(fa, fb), -0.75, 0.75, DECK + 0.1 + lz, DECK + 2.3 + lz, L.rp(DARK))
	for k in 3:
		var ff := lerpf(fa, fb, (k + 0.5) / 3.0)
		M.dline(pt, T, Vector3(ff, 0.76, DECK + 0.15 + lz), Vector3(ff, 0.76, DECK + 2.25 + lz), Color8(28, 28, 28), Vector3(0, 1, 0))
	L.bx(pt, T, minf(fa, fb), maxf(fa, fb), -0.3, 0.3, DECK + lz - 0.1, DECK + 0.2 + lz, L.rp(STEEL))   # coupler
	for s: float in [-1.0, 1.0]:   # power / data jumpers between cars (the train line)
		L.rod(pt, T, Vector3(fa, s * 1.05, DECK + lz + 0.55), Vector3(fb, s * 1.05, DECK + lz + 0.45), 0.07, L.rp(COIL_OFF), 4)


## Armoured faceted end bulkhead for the open cars (supply, bulk, tanker, carrier): a plate with a chamfered top.
static func _bulkhead(pt: Dictionary, T: Dictionary, f: float, dirn: float, lz: float, ztop: float) -> void:
	var fa := f
	var fb := f - dirn * 0.55
	var z0 := DECK + lz
	var z1 := z0 + ztop
	var secs := [[minf(fa, fb), _sec(RW, z0, z1, 0.55, 0.92, 0.7)], [maxf(fa, fb), _sec(RW, z0, z1, 0.55, 0.92, 0.7)]]
	M.loft(pt, T, secs, L.rp(UH))
	var fo := fa + dirn * 0.01
	var nl := Vector3(dirn, 0, 0)
	_haz(pt, T, Vector3(fo, -RW * 0.9, z0 + 0.25), Vector3(fo, RW * 0.9, z0 + 0.25), 10, nl)
	M.dpoly(pt, T, [Vector3(fo, -0.35, z1 - 0.5), Vector3(fo, 0.35, z1 - 0.5), Vector3(fo, 0.35, z1 - 0.25),
		Vector3(fo, -0.35, z1 - 0.25)], AMBER, nl)                                           # end marker lamp


# ------------------------------------------------------------------ cars
## UM-1 Stiletto nose car, 20 m: a long, low faceted wedge with flared chines (the air wing's stealth family), a
## raked V windscreen, a ventral debris plough blade, chine sensor fins, a sensor head at the tip, amber "eye" running
## lights along the chines, a red coil vein that lights with the lift, a cryogenic plant on the roof (it keeps the
## superconducting magnets cold) and a flush antenna blade.
const NOSE_SECS := [   # f, half-width, bottom, top (above the body floor), roof share tw, chine height share
	[-10.0, 0.97, 0.05, 2.9, 0.6, 0.42], [-9.7, 1.0, 0.0, 3.0, 0.6, 0.42], [-1.0, 1.0, 0.0, 3.0, 0.6, 0.42],
	[3.5, 1.0, 0.0, 2.3, 0.46, 0.45], [7.0, 0.88, 0.0, 1.35, 0.34, 0.5], [9.6, 0.5, 0.15, 0.72, 0.28, 0.55],
	[10.8, 0.12, 0.4, 0.5, 0.3, 0.5]]


static func _ns(f: float) -> Array:
	for i in NOSE_SECS.size() - 1:
		var p: Array = NOSE_SECS[i]
		var q: Array = NOSE_SECS[i + 1]
		if f <= float(q[0]):
			var t := clampf((f - float(p[0])) / (float(q[0]) - float(p[0])), 0.0, 1.0)
			var o: Array = []
			for k in 6:
				o.append(lerpf(float(p[k]), float(q[k]), t))
			return o
	return NOSE_SECS[NOSE_SECS.size() - 1]


## Point on the nose skin at f: facet "roof" (u = -1..1 across), "upper" (u = 0 roof edge .. 1 chine), side s.
static func _np(f: float, facet: String, u: float, s: float, z0: float) -> Vector3:
	var n := _ns(f)
	var rw := RW * float(n[1])
	var zb := z0 + float(n[2])
	var zt := z0 + float(n[3])
	var zc := lerpf(zb, zt, float(n[5]))
	if facet == "roof":
		return Vector3(f, u * rw * float(n[4]), zt + 0.01)
	var a := Vector3(f, s * rw * float(n[4]), zt)
	var b := Vector3(f, s * rw, zc)
	return a.lerp(b, u) + Vector3(0, s * 0.01, 0.005)


static func nose(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-6.4, 5.0], a)
	var pt := M.part(S, 1.0)
	var z0 := DECK + lz
	var secs: Array = []
	for n: Array in NOSE_SECS:
		secs.append([float(n[0]), _sec(RW * float(n[1]), z0 + float(n[2]), z0 + float(n[3]), float(n[4]), 0.84, float(n[5]))])
	M.loft(pt, T, secs, L.rp(UH))
	_frame(pt, T, -9.6, 8.6, lz, g)
	var z1 := z0 + 3.0
	# raked V windscreen on the roof slope and side glass on the upper facets
	M.dpoly(pt, T, [_np(3.7, "roof", -0.95, 1, z0), _np(3.7, "roof", 0.95, 1, z0), _np(5.4, "roof", 0.2, 1, z0),
		_np(6.1, "roof", 0.0, 1, z0), _np(5.4, "roof", -0.2, 1, z0)], GLASS, Vector3(0.6, 0, 0.8))
	M.dline(pt, T, _np(3.7, "roof", -0.95, 1, z0), _np(3.7, "roof", 0.95, 1, z0), Color8(150, 200, 214), Vector3(0.6, 0, 0.8))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0.2, s, 0.7)
		M.dpoly(pt, T, [_np(0.2, "upper", 0.12, s, z0), _np(3.9, "upper", 0.12, s, z0), _np(5.2, "upper", 0.4, s, z0),
			_np(3.6, "upper", 0.55, s, z0), _np(0.2, "upper", 0.5, s, z0)], GLASS, nl)
		M.dline(pt, T, _np(0.2, "upper", 0.12, s, z0), _np(3.9, "upper", 0.12, s, z0), Color8(150, 200, 214), nl)
		# amber eye lights and the red coil vein along the chine
		var nc := Vector3(0.3, s, 0.0)
		M.dline(pt, T, _np(6.4, "upper", 0.97, s, z0), _np(10.3, "upper", 0.97, s, z0), AMBER, nc)
		M.dline(pt, T, _np(8.6, "upper", 0.9, s, z0), _np(10.0, "upper", 0.9, s, z0), Color8(255, 226, 150), nc)
		M.dline(pt, T, _np(-9.4, "upper", 0.99, s, z0), _np(6.2, "upper", 0.99, s, z0), _coil_col(maxf(g, 0.3)), nc)
		for f: float in [-6.0, -2.0, 1.6]:   # armour panel seams
			M.dline(pt, T, _np(f, "upper", 1.0, s, z0) - Vector3(0, 0, 1.1), _np(f, "upper", 0.0, s, z0), Color8(70, 76, 74), Vector3(0, s, 0.5))
		M.dpoly(pt, T, [Vector3(-1.4, s * RW * 0.99, z0 + 0.3), Vector3(0.0, s * RW * 0.99, z0 + 0.3),
			Vector3(0.0, s * RW * 0.99, z0 + 1.1), Vector3(-1.4, s * RW * 0.99, z0 + 1.1)], Color8(60, 66, 64), Vector3(0, s, 0))   # crew door
		_haz(pt, T, Vector3(-1.45, s * RW * 0.995, z0 + 0.25), Vector3(-1.45, s * RW * 0.995, z0 + 1.15), 4, Vector3(0, s, 0))
		for k in 4:   # cooling louvres behind the cab
			var f := -4.6 + k * 0.45
			M.dline(pt, T, _np(f, "upper", 0.3, s, z0), _np(f, "upper", 0.75, s, z0), DARK, Vector3(0, s, 0.6))
		# chine sensor fins: small swept plates on the chine
		var fp := M.part(S, 1.05)
		var c0 := _np(6.6, "upper", 1.0, s, z0)
		A._plate(fp, T, [c0, c0 + Vector3(1.6, s * -0.2, -0.05), c0 + Vector3(0.2, s * 0.42, -0.05)], 0.05, L.rp(UD))
	# ventral debris plough blade
	var bp := M.part(S, 1.02)
	A._plate(bp, T, [Vector3(7.6, -RW * 0.84, z0 + 0.06), Vector3(7.6, RW * 0.84, z0 + 0.06), Vector3(11.3, 0.3, z0 + 0.06),
		Vector3(11.3, -0.3, z0 + 0.06)], 0.12, L.rp(STEEL_D))
	_haz(bp, T, Vector3(11.3, -0.3, z0 + 0.07), Vector3(7.7, -RW * 0.84, z0 + 0.07), 8, Vector3(0, -1, 1))
	_haz(bp, T, Vector3(11.3, 0.3, z0 + 0.07), Vector3(7.7, RW * 0.84, z0 + 0.07), 8, Vector3(0, 1, 1))
	# sensor head at the tip
	M.dpoly(pt, T, [_np(10.2, "upper", 0.3, -1, z0), _np(10.2, "upper", 0.3, 1, z0), _np(10.75, "upper", 0.5, 1, z0),
		_np(10.75, "upper", 0.5, -1, z0)], LENS, Vector3(1, 0, 0.4))
	_team(pt, T, -5.2, -1.4, RW * 0.5, z1 + 0.005)
	for s: float in [-1.0, 1.0]:
		# twin headlamps in the chine just behind the tip, and their beam when running
		var hl0 := _np(9.0, "upper", 0.95, s, z0)
		M.dpoly(pt, T, [hl0, hl0 + Vector3(0.6, -s * 0.12, 0.02), hl0 + Vector3(0.6, -s * 0.12, -0.12), hl0 + Vector3(0.0, 0.0, -0.12)],
			Color8(255, 250, 225), Vector3(0.4, s, 0))
		if float(a.get("run", 0.0)) > 0.5:
			M.dpoly(pt, T, [hl0 + Vector3(0.6, 0, 0), hl0 + Vector3(9.0, s * 1.2, -0.9), hl0 + Vector3(9.0, -s * 0.6, -0.9)],
				Color(1.0, 0.96, 0.8, 0.18), Vector3(0, 0, 1))
		# cab camera pods (the mirrors of an automated train) and a boarding step under the crew door
		var cam := Vector3(3.2, s * (RW + 0.05), z0 + 1.7)
		L.bx(pt, T, cam.x - 0.25, cam.x + 0.25, minf(cam.y, cam.y + s * 0.25), maxf(cam.y, cam.y + s * 0.25), cam.z, cam.z + 0.2, L.rp(DARK))
		M.dpx(pt, T, cam + Vector3(0.26, s * 0.12, 0.1), LENS, Vector3(1, 0, 0))
		L.bx(pt, T, -1.4, 0.0, minf(s * RW * 0.95, s * (RW + 0.25)), maxf(s * RW * 0.95, s * (RW + 0.25)), z0 - 0.12, z0 - 0.04, L.rp(STEEL))
		_stencil(pt, T, -7.6, s * RW * 0.995, z0 + 0.55, s, 6)
	# roof escape hatch
	M.dpoly(pt, T, [Vector3(-3.6, -0.45, z1 + 0.006), Vector3(-2.6, -0.45, z1 + 0.006), Vector3(-2.6, 0.45, z1 + 0.006),
		Vector3(-3.6, 0.45, z1 + 0.006)], Color8(70, 76, 74), Vector3(0, 0, 1))
	_haz(pt, T, Vector3(-3.65, -0.5, z1 + 0.007), Vector3(-3.65, 0.5, z1 + 0.007), 4, Vector3(0, 0, 1))
	# roof: cryo plant (radiator box with fins) and antenna blade
	var rp2 := M.part(S, 1.2)
	L.bx(rp2, T, -9.0, -5.8, -0.85, 0.85, z1, z1 + 0.45, L.rp(UD), Vector3(0.2, 0.2, 0.15))
	for k in 7:
		M.dline(rp2, T, Vector3(-8.7 + k * 0.42, -0.62, z1 + 0.46), Vector3(-8.7 + k * 0.42, 0.62, z1 + 0.46), DARK, Vector3(0, 0, 1))
	A._plate(rp2, T, [Vector3(-0.2, 0.0, z1 + 0.6), Vector3(2.0, 0.0, z1 - 0.2), Vector3(0.4, 0.0, z1 + 0.01)], 0.06, L.rp(UD))
	_gangway(pt, T, -10.0, -1.0, lz)


## Common box body for the closed troop car (and the open cars' end plates).
static func _body(pt: Dictionary, T: Dictionary, f0: float, f1: float, lz: float, h := 3.0) -> float:
	var z0 := DECK + lz
	var z1 := z0 + h
	var secs := [[f0, _sec(RW * 0.96, z0 + 0.05, z1 - 0.12)], [f0 + 0.3, _sec(RW, z0, z1)], [f1 - 0.3, _sec(RW, z0, z1)],
		[f1, _sec(RW * 0.96, z0 + 0.05, z1 - 0.12)]]
	M.loft(pt, T, secs, L.rp(UH))
	return z1


## UM-2 supply car, 18 m: the game's crated goods (no shipping containers): an armoured box with full-length roller
## shutters on both sides over a powered roller floor carrying 13 rows of 2 pallets (ammo crates, food, medicine,
## strapped timber packs). At the supply bay the shutter rolls up and the roller floor pushes whole pallet rows
## sideways onto the platform's dock conveyor (after automatic truck-loading roller beds). Pose keys:
##   shutters 0..1 (rolled up), shutter_side 0 = both / -1 / 1
##   gone     row indices already unloaded; moving [[row, offset_m]] rows being pushed out toward shutter_side
const PALLET_ROWS := 13
const PALLET_KINDS := [   # [load colour, band colour, height]
	[Color8(96, 104, 66), Color8(214, 168, 58), 1.1],     # ammo crates: olive, yellow band
	[Color8(170, 140, 96), Color8(120, 96, 60), 1.3],     # food: tan cartons
	[Color8(220, 220, 212), Color8(196, 52, 48), 1.2],    # medicine: white, red cross band
	[Color8(150, 112, 72), Color8(110, 80, 50), 0.9]]     # timber: strapped lumber pack


static func pallet(S: Array, T: Dictionary, f: float, r: float, z: float, kind: int) -> void:
	var k: Array = PALLET_KINDS[kind % PALLET_KINDS.size()]
	var pt := M.part(S, 1.08)
	L.bx(pt, T, f - 0.55, f + 0.55, r - 0.48, r + 0.48, z, z + 0.14, L.rp(Color8(132, 104, 70)))
	var h: float = k[2]
	L.bx(pt, T, f - 0.52, f + 0.52, r - 0.45, r + 0.45, z + 0.14, z + 0.14 + h, L.rp(k[0]))
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(f - 0.52, r + s * 0.455, z + 0.14 + h * 0.55), Vector3(f + 0.52, r + s * 0.455, z + 0.14 + h * 0.55), k[1], Vector3(0, s, 0))
		M.dline(pt, T, Vector3(f + s * 0.525, r - 0.45, z + 0.14 + h * 0.55), Vector3(f + s * 0.525, r + 0.45, z + 0.14 + h * 0.55), k[1], Vector3(s, 0, 0))
	M.dline(pt, T, Vector3(f, r - 0.45, z + 0.15 + h), Vector3(f, r + 0.45, z + 0.15 + h), k[1], Vector3(0, 0, 1))   # strap


static func supply_car(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-5.8, 5.8], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	var zr := z0 + 2.75
	L.bx(pt, T, -8.6, 8.6, -RW, RW, z0 - 0.05, z0 + 0.12, L.rp(UD))                     # floor
	for k in 28:   # powered rollers across the floor
		M.dline(pt, T, Vector3(-8.2 + k * 0.6, -1.45, z0 + 0.125), Vector3(-8.2 + k * 0.6, 1.45, z0 + 0.125), STEEL, Vector3(0, 0, 1))
	_bulkhead(pt, T, 9.0, 1.0, lz, 3.15)
	_bulkhead(pt, T, -9.0, -1.0, lz, 3.15)
	var rp2 := M.part(S, 1.2)   # faceted roof on the end posts and a centre post
	M.loft(rp2, T, [[-8.5, _sec(RW, zr, zr + 0.4, 0.62, 1.0, 0.2)], [8.5, _sec(RW, zr, zr + 0.4, 0.62, 1.0, 0.2)]], L.rp(UH))
	_team(rp2, T, -2.0, 2.0, RW * 0.4, zr + 0.405)
	var ss := float(a.get("shutter_side", 0.0))
	var sh := clampf(float(a.get("shutters", 0.0)), 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		var x := s * RW
		var nl := Vector3(0, s, 0)
		L.bx(pt, T, -0.15, 0.15, minf(x, x - s * 0.15), maxf(x, x - s * 0.15), z0, zr, L.rp(UH))   # centre post
		L.cylf(rp2, T, -8.4, 8.4, 0.2, zr - 0.18, L.rp(UD), 8, {}, -1.0, s * (RW - 0.05))   # shutter roll housing
		var open := sh if (ss == 0.0 or ss == s) else 0.0
		var zb := lerpf(z0 + 0.15, zr - 0.3, open)   # shutter bottom edge rises as it rolls up
		for e: float in [-1.0, 1.0]:
			var fa := 0.15 if e > 0 else -8.5
			var fb := 8.5 if e > 0 else -0.15
			if zr - 0.3 - zb > 0.05:
				L.bx(pt, T, fa, fb, minf(x, x - s * 0.06), maxf(x, x - s * 0.06), zb, zr - 0.3, L.rp(Color8(104, 110, 106)))
				var n := int((zr - 0.3 - zb) / 0.18)
				for k in n:
					M.dline(pt, T, Vector3(fa, x + s * 0.005, zb + k * 0.18), Vector3(fb, x + s * 0.005, zb + k * 0.18), Color8(80, 86, 84), nl)
				_haz(pt, T, Vector3(fa, x + s * 0.006, zb + 0.02), Vector3(fb, x + s * 0.006, zb + 0.02), 16, nl)
		_stencil(pt, T, -7.6, s * RW * 1.003, zr - 0.15, s, 6)
	if sh > 0.05:   # interior: dark back wall where a side is open, then the pallets
		var gone: Array = a.get("gone", [])
		var moving: Dictionary = {}
		for m in a.get("moving", []):
			moving[int(m[0])] = float(m[1])
		var push := float(a.get("push", ss if ss != 0.0 else 1.0))   # which side the rows are pushed out to
		for i in PALLET_ROWS:
			if gone.has(i):
				continue
			var f := -7.8 + i * 1.3
			var off := float(moving.get(i, 0.0)) * push
			for q in 2:
				var r := (-0.55 if q == 0 else 0.55) + off
				pallet(S, T, f, r, z0 + 0.12, (i * 2 + q) % 4)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


## UM-6 bulk hopper car, 18 m: ore, salvage and rare metals (and spoil once it is a resource). Three hopper pockets
## with steep slope sheets, a covered roof with three loading hatches, and a pair of rack-driven bottom gates under
## each pocket that drop the load through the station's floor grates into the pit conveyor. Pose keys:
##   hatches 0..1 roof hatches open; gates 0..1 bottom gates open; flow = phase of falling material (< 0 = none);
##   fill 0..1 load level (shows when hatches are open); cargo = "ore" / "salvage" / "rare"
const BULK_COL := {"ore": Color8(104, 88, 76), "salvage": Color8(120, 116, 104), "rare": Color8(90, 108, 120)}


static func bulk_car(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-6.2, 6.2], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	var zt := z0 + 2.55
	var hb: Array = L.rp(UH)
	var pocket := func(fa: float, fb: float) -> void:
		# hopper section: vertical upper sides, then slope sheets down to a narrow discharge throat
		var sec := PackedVector2Array([Vector2(RW * 0.98, zt), Vector2(RW, z0 + 1.2), Vector2(0.55, z0 + 0.35),
			Vector2(-0.55, z0 + 0.35), Vector2(-RW, z0 + 1.2), Vector2(-RW * 0.98, zt)])
		var sec_e := PackedVector2Array([Vector2(RW * 0.62, zt - 0.35), Vector2(RW * 0.8, z0 + 1.25), Vector2(0.45, z0 + 0.45),
			Vector2(-0.45, z0 + 0.45), Vector2(-RW * 0.8, z0 + 1.25), Vector2(-RW * 0.62, zt - 0.35)])
		M.loft(pt, T, [[fa, sec_e], [fa + 0.6, sec], [fb - 0.6, sec], [fb, sec_e]], hb)
	for i in 3:
		var fc := -5.6 + i * 5.6
		pocket.call(fc - 2.35, fc + 2.35)
	L.bx(pt, T, -8.6, 8.6, -0.45, 0.45, z0 - 0.05, z0 + 0.5, L.rp(STEEL_D))           # centre sill under the throats
	_bulkhead(pt, T, 9.0, 1.0, lz, 1.4)
	_bulkhead(pt, T, -9.0, -1.0, lz, 1.4)
	for f: float in [-2.8, 2.8]:   # exposed frame posts between the pockets
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, f - 0.12, f + 0.12, minf(s * 1.2, s * 1.55), maxf(s * 1.2, s * 1.55), z0, z0 + 1.6, L.rp(STEEL_D))
	var gates := clampf(float(a.get("gates", 0.0)), 0.0, 1.0)
	var hatch := clampf(float(a.get("hatches", 0.0)), 0.0, 1.0)
	var col: Color = BULK_COL.get(String(a.get("cargo", "ore")), BULK_COL["ore"])
	var rp2 := M.part(S, 1.2)
	for i in 3:
		var fc := -5.6 + i * 5.6
		for s: float in [-1.0, 1.0]:
			var nl := Vector3(0, s, 0)
			for k in 5:   # side stiffener ribs
				var f := fc - 1.8 + k * 0.9
				M.dline(pt, T, Vector3(f, s * RW * 1.002, z0 + 1.25), Vector3(f, s * RW * 0.99, zt - 0.05), Color8(70, 76, 74), nl)
		# roof hatch: a hinged lid over a loading opening (shows the load when open)
		var Th := A._pv(T, Vector3(fc - 1.2, 0.0, zt + 0.05), Vector3.ZERO, 0.0, PI * 0.6 * hatch)
		var hp := M.part(S, 1.25)
		L.bx(hp, Th, fc - 1.2, fc + 1.2, -0.75, 0.75, zt, zt + 0.14, L.rp(UD))
		if hatch > 0.3:
			M.dpoly(rp2, T, [Vector3(fc - 1.1, -0.65, zt + 0.01), Vector3(fc + 1.1, -0.65, zt + 0.01), Vector3(fc + 1.1, 0.65, zt + 0.01),
				Vector3(fc - 1.1, 0.65, zt + 0.01)], col if float(a.get("fill", 1.0)) > 0.3 else Color8(30, 32, 30), Vector3(0, 0, 1))
		# bottom gates: two leaves that slide apart on racks under the throat, and the falling load
		var gp := M.part(S, 0.9)
		for e: float in [-1.0, 1.0]:
			var off := e * 0.5 * gates
			L.bx(gp, T, fc - 1.4, fc + 1.4, minf(e * 0.02 + off, e * 0.6 + off), maxf(e * 0.02 + off, e * 0.6 + off), z0 + 0.2, z0 + 0.33, L.rp(STEEL))
			L.bx(gp, T, fc - 1.5, fc - 1.2, minf(e * 0.5, e * 1.1), maxf(e * 0.5, e * 1.1), z0 + 0.22, z0 + 0.42, L.rp(HAZ_Y))   # rack drive
		var fl := float(a.get("flow", -1.0))
		if gates > 0.3 and fl >= 0.0:
			var fp := M.part(S, 0.95)
			for k in 18:
				var t := fposmod(fl + k * 0.137, 1.0)
				var q := Vector3(fc - 1.2 + fposmod(k * 0.53, 2.4), -0.4 + fposmod(k * 0.29, 0.8), lerpf(z0 + 0.2, -0.3, t))
				L.bx(fp, T, q.x - 0.08, q.x + 0.08, q.y - 0.08, q.y + 0.08, q.z - 0.08, q.z + 0.08, L.rp(col), Vector3.ZERO, {"edge": false})
	var catwalk := M.part(S, 1.22)
	L.bx(catwalk, T, -8.4, 8.4, RW * 0.55, RW * 0.85, zt + 0.02, zt + 0.08, L.rp(STEEL_D))
	_team(rp2, T, -8.8, -8.4, RW * 0.4, z0 + 1.4)
	for s: float in [-1.0, 1.0]:
		_stencil(pt, T, -7.4, s * RW * 0.99, z0 + 2.0, s, 5)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


## UM-3 tanker car, 18 m: one long saddle tank in a faceted cradle, a top catwalk with rails, two filler domes,
## a hazard collar and a product band (amber = fuel; the water car would carry a blue band).
static func tanker(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-5.8, 5.8], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	L.bx(pt, T, -8.5, 8.5, -RW, RW, z0, z0 + 0.3, L.rp(UD))
	_bulkhead(pt, T, 9.0, 1.0, lz, 1.2)
	_bulkhead(pt, T, -9.0, -1.0, lz, 1.2)
	var tp := M.part(S, 1.1)
	var zc := z0 + 0.3 + 1.42
	var tr: Array = L.rp(Color8(112, 118, 112))
	L.cylf(tp, T, -7.4, 7.4, 1.42, zc, tr, 14)
	L.cylf(tp, T, 7.4, 8.1, 1.42, zc, tr, 14, {}, 0.7)
	L.cylf(tp, T, -8.1, -7.4, 0.7, zc, tr, 14, {}, 1.42)
	L.band(tp, T, -1.4, 1.4, zc, 1.43, -0.4, PI + 0.4, Color8(70, 130, 200) if bool(a.get("water", false)) else AMBER)
	L.hazard(tp, T, 6.6, 7.0, zc, 1.43, 16)
	L.hazard(tp, T, -7.0, -6.6, zc, 1.43, 16)
	for f: float in [-4.6, -2.0, 2.0, 4.6]:
		L.ring(tp, T, f, zc, 1.43, Color8(80, 86, 82), 18)
	for s: float in [-1.0, 1.0]:   # cradle saddles
		for f: float in [-5.5, 0.0, 5.5]:
			L.bx(pt, T, f - 0.4, f + 0.4, minf(s * 0.9, s * RW), maxf(s * 0.9, s * RW), z0 + 0.3, z0 + 1.25, L.rp(UH), Vector3(0.1, 0.1, 0.25))
	var top := zc + 1.42
	L.bx(tp, T, -6.0, 6.0, -0.42, 0.42, top - 0.02, top + 0.06, L.rp(STEEL_D))      # catwalk
	for s: float in [-1.0, 1.0]:
		L.rod(tp, T, Vector3(-6.0, s * 0.42, top + 0.65), Vector3(6.0, s * 0.42, top + 0.65), 0.03, L.rp(HAZ_Y), 3)
		for k in 7:
			L.rod(tp, T, Vector3(-6.0 + k * 2.0, s * 0.42, top + 0.05), Vector3(-6.0 + k * 2.0, s * 0.42, top + 0.65), 0.025, L.rp(STEEL), 3)
	var lid := clampf(float(a.get("dome", 0.0)), 0.0, 1.0)
	for f: float in [-3.0, 3.0]:   # filler domes with hinged lids (opened for top loading)
		L.cylz(tp, T, f, 0.0, top - 0.1, top + 0.38, 0.38, L.rp(STEEL_D), 10)
		var Tl := A._pv(T, Vector3(f - 0.42, 0.0, top + 0.42), Vector3.ZERO, 0.0, PI * 0.55 * lid)
		var lp := M.part(S, 1.15)
		L.cylz(lp, Tl, f, 0.0, top + 0.38, top + 0.46, 0.42, L.rp(STEEL), 10)
		if lid > 0.3:
			A._disc(tp, T, Vector3(f, 0.0, top + 0.385), Vector3(0, 0, 1), 0.3, DARK, 10)
	var prod := Color8(70, 130, 200) if bool(a.get("water", false)) else AMBER
	for s: float in [-1.0, 1.0]:
		var xs := s * 1.43
		var nl := Vector3(0, s, 0)
		for f: float in [-5.4, 4.4]:   # orange hazard placards (product number), one each end and side
			M.dpoly(tp, T, [Vector3(f, xs, zc + 0.1), Vector3(f + 0.8, xs, zc + 0.1), Vector3(f + 0.8, xs, zc + 0.55),
				Vector3(f, xs, zc + 0.55)], Color8(232, 120, 40), nl)
			M.dline(tp, T, Vector3(f + 0.05, xs, zc + 0.33), Vector3(f + 0.75, xs, zc + 0.33), DARK, nl)
		# bottom outlet valve with its hand wheel, and the earth (anti-static) lug on the cradle
		L.bx(pt, T, -0.5, 0.5, minf(s * 0.9, s * 1.3), maxf(s * 0.9, s * 1.3), z0 + 0.3, z0 + 0.75, L.rp(STEEL_D))
		L.cylr(pt, T, 0.0, z0 + 0.55, s * 1.3, s * 1.38, 0.2, L.rp(Color8(196, 52, 48)), 8)
		L.bx(pt, T, 7.0, 7.3, minf(s * 1.6, s * 1.72), maxf(s * 1.6, s * 1.72), z0 + 0.4, z0 + 0.7, L.rp(HAZ_Y))
		M.dline(pt, T, Vector3(7.02, s * 1.73, z0 + 0.45), Vector3(7.28, s * 1.73, z0 + 0.65), Color8(80, 170, 80), nl)
		_stencil(pt, T, -7.8, s * RW * 0.99, z0 + 0.4, s, 5)
	_team(pt, T, -8.95, -8.5, RW * 0.4, z0 + 1.2)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


## UM-4 vehicle carrier, 18 m: a flat armoured deck carrying two vehicle trays (steel cassettes with low side rails,
## wheel chocks and fold-up end lips) on cross guide rails, after the CargoBeamer side-transfer system. At the
## vehicle bay the side armour plates fold down as bridge plates, pullers in the apron draw both trays sideways at
## once onto the staging lane, and the vehicles (loaded facing the road out, -f) simply drive off forward. Loading is
## the same in reverse: vehicles drive onto empty trays waiting in the lane and the trays slide back aboard.
## Pose keys:
##   plates 0..1 side plates folded down (pside side); slide 0..1 trays out (TRAY_D metres toward pside);
##   slides [a, b] per-tray override (the front tray goes back aboard once its vehicle has left, clearing the lane)
##   trays  [[present, veh_off_f], ...] per tray: whether its vehicle is aboard and how far it has driven (-f)
##   chains 0..1 tie-downs on
const TRAY_D := 4.4
const TRAY_F := [-4.45, 4.45]


static func tray(S: Array, T: Dictionary, f: float, r: float, z: float) -> void:
	var tp := M.part(S, 1.03)
	L.bx(tp, T, f - 4.25, f + 4.25, r - 1.8, r + 1.8, z, z + 0.16, L.rp(Color8(92, 98, 96)))
	for s: float in [-1.0, 1.0]:
		L.bx(tp, T, f - 4.25, f + 4.25, minf(r + s * 1.65, r + s * 1.8), maxf(r + s * 1.65, r + s * 1.8), z + 0.16, z + 0.36, L.rp(STEEL_D))
		_haz(tp, T, Vector3(f - 4.2, r + s * 1.81, z + 0.3), Vector3(f + 4.2, r + s * 1.81, z + 0.3), 14, Vector3(0, s, 0))
	for e: float in [-1.0, 1.0]:   # end lips (fold flat to drive on/off)
		L.bx(tp, T, f + e * 4.25 - 0.1, f + e * 4.25 + 0.1, r - 1.5, r + 1.5, z + 0.16, z + 0.26, L.rp(HAZ_Y))
	for k in 8:
		M.dline(tp, T, Vector3(f - 3.6 + k * 1.0, r - 1.5, z + 0.165), Vector3(f - 3.6 + k * 1.0, r + 1.5, z + 0.165), Color8(66, 70, 68), Vector3(0, 0, 1))


static func carrier(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	var ps := float(a.get("pside", 1.0))
	var plates := clampf(float(a.get("plates", 0.0)), 0.0, 1.0)
	var slide := clampf(float(a.get("slide", 0.0)), 0.0, 1.0)
	var chains := clampf(float(a.get("chains", 1.0)), 0.0, 1.0)
	_bogies(S, T, [-6.0, 6.0], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	L.bx(pt, T, -8.8, 8.8, -1.9, 1.9, z0 - 0.1, z0 + 0.12, L.rp(UD))                 # flat deck, 3.8 m wide
	for fc: float in TRAY_F:   # cross guide rails the trays slide on
		for q: float in [-2.6, 2.6]:
			L.bx(pt, T, fc + q - 0.12, fc + q + 0.12, -1.85, 1.85, z0 + 0.12, z0 + 0.16, L.rp(STEEL))
	_bulkhead(pt, T, 9.0, 1.0, lz, 1.4)
	_bulkhead(pt, T, -9.0, -1.0, lz, 1.4)
	var both := bool(a.get("both", false))   # double-sided swap bay: both sides' plates fold down
	for s: float in [-1.0, 1.0]:   # side armour plates; on the transfer side they fold down flat as bridge plates
		var fold := _ease01(plates) if (s == ps or both) else 0.0
		var hinge := Vector3(0.0, s * 1.9, z0 + 0.12)
		var Th := A._pv(T, hinge, Vector3.ZERO, 0.0, 0.0, s * PI * 0.5 * fold)
		var sp := M.part(S, 1.04)
		L.bx(sp, Th, -8.4, 8.4, minf(s * 1.78, s * 1.92), maxf(s * 1.78, s * 1.92), z0 + 0.12, z0 + 1.1, L.rp(UH), Vector3(0, 0, 0.04))
		_haz(sp, Th, Vector3(-8.4, s * 1.93, z0 + 1.05), Vector3(8.4, s * 1.93, z0 + 1.05), 22, Vector3(0, s, 0))
		_stencil(sp, Th, 6.4, s * 1.93, z0 + 0.4, s, 5)
	var trays: Array = a.get("trays", [[true, 0.0], [true, 0.0]])
	var slides: Array = a.get("slides", [slide, slide])   # each tray slides on its own pullers
	var zt := z0 + 0.16
	for i in (0 if bool(a.get("no_trays", false)) else 2):   # no_trays: the scene draws the trays (swap bays)
		var dy := ps * TRAY_D * _ease01(float(slides[i]))
		var fc: float = TRAY_F[i]
		tray(S, T, fc, dy, zt)
		var tv: Array = trays[i]
		if bool(tv[0]):   # the vehicle rides its tray facing the road out (-f); veh_off drives it off forward
			var S2: Array = []
			V.apc(S2, M.sub(T, Vector3(fc - float(tv[1]), dy, zt + 0.16), PI), {})
			M.merge(S, S2, 2.0 + i * 0.01, 0.0, 10 + i)
			if chains > 0.05 and float(tv[1]) == 0.0:
				var cp := M.part(S, 1.06)
				for e: float in [-1.0, 1.0]:
					for s: float in [-1.0, 1.0]:
						M.dline(cp, T, Vector3(fc + e * 3.2, dy + s * 1.55, zt + 0.2 + 0.8 * chains), Vector3(fc + e * 3.9, dy + s * 1.6, zt + 0.17),
							HAZ_Y, Vector3(0, 0, 1))
	_team(pt, T, -8.7, -8.2, RW * 0.35, z0 + 0.13)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


static func _seg01(v: float, a: float, b: float) -> float:
	return clampf((v - a) / (b - a), 0.0, 1.0)


static func _ease01(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## UM-5 troop / resident car, 18 m: double-deck. A full-width armoured lower deck (doors, window slits) under a
## narrower, shorter faceted upper deck with its own window band, so its stepped outline reads apart from every other
## car. Four plug doors, roof vents, amber evacuation beacons at both ends of the upper deck.
static func troop(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-5.8, 5.8], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	var zm := z0 + 2.3
	var z1 := z0 + 4.15
	var lo := func(f: float, k: float) -> PackedVector2Array: return _sec(RW * k, z0 + (1.0 - k) * 2.0, zm, 0.94, 0.84, 0.5)
	M.loft(pt, T, [[-9.0, lo.call(-9.0, 0.94)], [-8.7, lo.call(-8.7, 1.0)], [8.7, lo.call(8.7, 1.0)], [9.0, lo.call(9.0, 0.94)]], L.rp(UH))
	var up := M.part(S, 1.1)
	var us := func(k: float) -> PackedVector2Array: return _sec(RW * 0.84 * k, zm - 0.01, z1 - (1.0 - k) * 3.0, 0.6, 0.97, 0.38)
	M.loft(up, T, [[-7.9, us.call(0.9)], [-7.3, us.call(1.0)], [7.3, us.call(1.0)], [7.9, us.call(0.9)]], L.rp(UH))
	for s: float in [-1.0, 1.0]:
		var x := s * RW * 0.995
		var nl := Vector3(0, s, 0)
		for k in 8:   # lower deck window slits
			var f := -7.6 + k * 2.0 + (0.4 if k >= 4 else 0.0)
			if absf(f + 4.2) < 1.0 or absf(f - 4.4) < 1.0:
				continue
			M.dpoly(pt, T, [Vector3(f, x, z0 + 1.35), Vector3(f + 1.2, x, z0 + 1.35), Vector3(f + 1.2, x, z0 + 1.6),
				Vector3(f, x, z0 + 1.6)], GLASS, nl)
		var xu := s * RW * 0.84 * 0.995
		for k in 10:   # upper deck window band
			var f := -6.6 + k * 1.42
			M.dpoly(up, T, [Vector3(f, xu, zm + 0.62), Vector3(f + 1.0, xu, zm + 0.62), Vector3(f + 1.0, xu, zm + 0.86),
				Vector3(f, xu, zm + 0.86)], GLASS, nl)
		M.dline(up, T, Vector3(-7.3, xu, zm + 0.04), Vector3(7.3, xu, zm + 0.04), _coil_col(maxf(g, 0.3)), nl)   # red vein at the deck step
		var dside := float(a.get("door_side", 0.0))
		var op := clampf(float(a.get("doors", 0.0)), 0.0, 1.0) if (dside == 0.0 or dside == s) else 0.0
		for fd: float in [-4.2, 4.4]:   # plug doors: the leaf pushes out, then slides aside along the body
			if op > 0.02:
				M.dpoly(pt, T, [Vector3(fd - 0.75, x, z0 + 0.15), Vector3(fd + 0.75, x, z0 + 0.15), Vector3(fd + 0.75, x, z0 + 2.1),
					Vector3(fd - 0.75, x, z0 + 2.1)], Color8(30, 32, 30), nl)                    # doorway
				M.dline(pt, T, Vector3(fd - 0.6, x, z0 + 2.0), Vector3(fd + 0.6, x, z0 + 2.0), Color8(255, 236, 190), nl)   # vestibule light
			var out := s * 0.14 * minf(1.0, op * 3.0)
			var sl := 1.55 * clampf(op * 1.5 - 0.5, 0.0, 1.0)
			var dp := M.part(S, 1.05)
			L.bx(dp, T, fd - 0.75 + sl, fd + 0.75 + sl, minf(x, x + out) - 0.02, maxf(x, x + out) + 0.02, z0 + 0.15, z0 + 2.1,
				L.rp(Color8(70, 76, 74)))
			M.dpoly(dp, T, [Vector3(fd - 0.25 + sl, x + out + s * 0.03, z0 + 1.4), Vector3(fd + 0.25 + sl, x + out + s * 0.03, z0 + 1.4),
				Vector3(fd + 0.25 + sl, x + out + s * 0.03, z0 + 1.8), Vector3(fd - 0.25 + sl, x + out + s * 0.03, z0 + 1.8)], GLASS, nl)
			_haz(pt, T, Vector3(fd - 0.8, x, z0 + 0.12), Vector3(fd - 0.8, x, z0 + 2.14), 6, nl)
			_haz(pt, T, Vector3(fd + 0.8, x, z0 + 0.12), Vector3(fd + 0.8, x, z0 + 2.14), 6, nl)
			for e: float in [-1.0, 1.0]:   # grab rails beside the doorway
				L.rod(pt, T, Vector3(fd + e * 0.95, x + s * 0.06, z0 + 0.4), Vector3(fd + e * 0.95, x + s * 0.06, z0 + 1.6), 0.03, L.rp(STEEL), 3)
			var stp := 0.38 * op   # retractable gap-bridging step
			L.bx(pt, T, fd - 0.8, fd + 0.8, minf(x, x + s * stp), maxf(x, x + s * stp) + 0.001, z0 - 0.08, z0 - 0.01, L.rp(STEEL))
			if stp > 0.05:
				_haz(pt, T, Vector3(fd - 0.8, x + s * stp, z0 - 0.005), Vector3(fd + 0.8, x + s * stp, z0 - 0.005), 6, Vector3(0, 0, 1))
		_stencil(pt, T, -1.6, x, z0 + 0.5, s, 6)
		for f: float in [-6.4, 0.0, 6.4]:
			M.dline(pt, T, Vector3(f, x, z0 + 0.1), Vector3(f, x, zm - 0.05), Color8(70, 76, 74), nl)
	var rp2 := M.part(S, 1.2)
	for f: float in [-4.6, -1.5, 1.5, 4.6]:   # roof vents
		L.bx(rp2, T, f - 0.6, f + 0.6, -0.5, 0.5, z1, z1 + 0.2, L.rp(UD), Vector3(0.15, 0.15, 0.1))
		for k in 4:
			M.dline(rp2, T, Vector3(f - 0.45 + k * 0.3, -0.38, z1 + 0.21), Vector3(f - 0.45 + k * 0.3, 0.38, z1 + 0.21), DARK, Vector3(0, 0, 1))
	for e: float in [-1.0, 1.0]:   # evacuation beacons on the upper deck ends
		L.cylz(rp2, T, e * 6.9, 0.0, z1, z1 + 0.28, 0.18, L.rp(AMBER), 8)
	_team(pt, T, -8.95, -7.9, RW * 0.5, zm + 0.005)
	_team(up, T, -2.4, 2.4, RW * 0.38, z1 + 0.005)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


# ------------------------------------------------------------------ trains
## A whole train in the trough: nose leading toward +f, then cars. cars = list of car ids after the nose. f_head is
## the nose tip's f. Draws the guideway under it from g0 to g1 (if g1 > g0).
static func train(S: Array, T: Dictionary, cars: Array, f_head: float, a := {}, g0 := 0.0, g1 := 0.0, gopt := {}) -> void:
	var lift := _lift(a)
	var f := f_head - NOSE_L * 0.5
	var spans: Array = [[f - 10.0, f + 10.0]]
	var placed: Array = [["nose", f]]
	f -= NOSE_L * 0.5 + 0.32 + 9.0
	for c in cars:
		placed.append([c, f])
		spans.append([f - 9.0, f + 9.0])
		f -= PITCH
	if g1 > g0:
		var go: Dictionary = gopt.duplicate()
		var gf0 := maxf(g0 + 2.0, float(spans[spans.size() - 1][0]))
		var gf1 := minf(g1 - 2.0, float(spans[0][1]))
		go["glow"] = _glow(a) if lift > 0.01 and gf1 > gf0 + 1.0 else 0.0
		go["glow_f"] = [gf0, gf1]
		guideway(S, T, g0, g1, go)
	var k := 0
	for p in placed:
		var S2: Array = []
		build(String(p[0]), S2, M.sub(T, Vector3(float(p[1]), 0.0, 0.0)), a)
		M.merge(S, S2, 1.0 + k * 0.001, 0.0, 20 + k)
		k += 1



# ------------------------------------------------------------------ air wing cars (owner 2026-12-10)
## The air floors' aircraft and their munitions move between bunkers by maglev; the two biggest airframes (Gryphon,
## Seraph) do not. Every load stays inside the 3.8 m trough gauge, so the link's road lane stays open beside the
## train: the Wyvern and the Basilisk travel wings off (outer wing panels, and the Wyvern's tailplanes, unbolted at
## their roots), as fighters are moved overland, and are re-winged in their floor's assembly bay.

## Builds an air-wing model stowed (fly = false) and keeps only the faces whose every point lies within |r| <= keep
## (the parts bolted on outboard come off), then places it at T. Returns nothing; merges into S at layer base.
static func _wings_off(S: Array, T: Dictionary, id: String, keep: float, base := 2.0, obj := -1) -> void:
	var T0 := {"o": T.o, "yaw": 0.0, "pos": Vector3.ZERO, "pitch": 0.0, "roll": 0.0, "par": null}
	var S2: Array = []
	match id:
		"ua01": A.wyvern(S2, T0, false)
		"ua03": A.basilisk(S2, T0, false)
	var o := M.wm(T, Vector3.ZERO)
	for p in S2:
		if p.has("draw"):
			continue
		var nf: Array = []
		var sum := Vector3.ZERO
		for fc in p.f:
			var ok := true
			for q: Vector3 in fc.w:
				if absf(q.y) > keep:
					ok = false
					break
			if not ok:
				continue
			var w2 := PackedVector3Array()
			for q: Vector3 in fc.w:
				w2.append(M.wm(T, q))
			fc.w = w2
			fc.c = M.wm(T, fc.c)
			fc.n = (M.wm(T, fc.n) - o).normalized()
			nf.append(fc)
			sum += fc.c
		p.f = nf
		var nd: Array = []
		for d in p.dec:
			var pts: Array = []
			if d.has("w"):
				pts = Array(d.w)
			else:
				pts = [d.a] if not d.has("b") else [d.a, d.b]
			var ok := true
			for q: Vector3 in pts:
				if absf(q.y) > keep:
					ok = false
			if not ok:
				continue
			if d.has("w"):
				var w2 := PackedVector3Array()
				for q: Vector3 in d.w:
					w2.append(M.wm(T, q))
				d.w = w2
			if d.has("a"):
				d.a = M.wm(T, d.a)
			if d.has("b"):
				d.b = M.wm(T, d.b)
			if d.has("n"):
				d.n = (M.wm(T, d.n) - o).normalized()
			nd.append(d)
		p.dec = nd
		p.n = nf.size()
		p.sum = sum
	var keepS: Array = []
	for p in S2:
		if not p.has("draw") and (p.n > 0 or p.dec.size() > 0):
			if p.n == 0:   # decal-only part: anchor its depth on its first decal
				var d0 = p.dec[0]
				p.sum = d0.w[0] if d0.has("w") else d0.a
				p.n = 1
			keepS.append(p)
	M.merge(S, keepS, base, 0.0, obj)


## A removed wing panel lying flat in the well: planform polygon (f, r) at height z, plate th thick; an optional
## swivel nacelle along its outer edge (the Wyvern's wingtip jets travel on the panel).
static func _panel(S: Array, T: Dictionary, poly: Array, z: float, th: float, nac := Vector3.INF) -> void:
	var pt := M.part(S, 0.9)
	var pts: Array = []
	for q: Vector2 in poly:
		pts.append(Vector3(q.x, q.y, z))
	A._plate(pt, T, pts, th, L.rp(UH))
	_haz(pt, T, pts[0] + Vector3(0, 0, th + 0.01), pts[pts.size() - 1] + Vector3(0, 0, th + 0.01), 4, Vector3(0, 0, 1))   # root lug
	if nac != Vector3.INF:
		L.cylf(pt, T, nac.x - 1.4, nac.x + 1.3, 0.36, nac.z, L.rp(UD), 10, {}, -1.0, nac.y)
		A._disc(pt, T, Vector3(nac.x + 1.31, nac.y, nac.z), Vector3(1, 0, 0), 0.24, DARK)


## UM-7 airframe car, 18 m: a well car. Between the bogies the deck drops into a padded well that holds the removed
## wing panels in a forkable rack; above it a side-transfer cradle carries gear runways the airframe stands on, with
## chocks and tie-down chains. Armoured side plates fold down as bridge plates (as the UM-4); the cradle slides out
## sideways onto the staging lane, and a tug takes the airframe to the main lift. The airframe rides nose to -f, so
## the tug pulls it off nose first toward the road. a: plates, slide, pside, craft (false = cradle empty), rack
## (false = panel rack gone), chains, tow (metres the airframe has been pulled along -f).
static func airframe_car(S: Array, T: Dictionary, a: Dictionary, id: String) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	var ps := float(a.get("pside", 1.0))
	var plates := clampf(float(a.get("plates", 0.0)), 0.0, 1.0)
	var dy := ps * 4.4 * _ease01(float(a.get("slide", 0.0)))
	var chains := clampf(float(a.get("chains", 1.0)), 0.0, 1.0)
	_bogies(S, T, [-6.6, 6.6], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	var zw := z0 - 0.55                     # well floor
	L.bx(pt, T, -8.8, -4.8, -1.9, 1.9, z0 - 0.1, z0 + 0.12, L.rp(UD))
	L.bx(pt, T, 4.8, 8.8, -1.9, 1.9, z0 - 0.1, z0 + 0.12, L.rp(UD))
	L.bx(pt, T, -4.8, 4.8, -1.6, 1.6, zw - 0.15, zw, L.rp(STEEL_D))                     # well floor between the bogies
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -4.8, 4.8, minf(s * 1.6, s * 1.9), maxf(s * 1.6, s * 1.9), zw - 0.15, z0 + 0.12, L.rp(UD))   # well sides
	_bulkhead(pt, T, 9.0, 1.0, lz, 1.6)
	_bulkhead(pt, T, -9.0, -1.0, lz, 1.6)
	for s: float in [-1.0, 1.0]:   # side armour plates; on the transfer side they fold down flat
		var fold := _ease01(plates) if s == ps else 0.0
		var Th := A._pv(T, Vector3(0.0, s * 1.9, z0 + 0.12), Vector3.ZERO, 0.0, 0.0, s * PI * 0.5 * fold)
		var sp := M.part(S, 1.04)
		L.bx(sp, Th, -8.4, 8.4, minf(s * 1.78, s * 1.92), maxf(s * 1.78, s * 1.92), z0 + 0.12, z0 + 0.9, L.rp(UH), Vector3(0, 0, 0.04))
		_haz(sp, Th, Vector3(-8.4, s * 1.93, z0 + 0.85), Vector3(8.4, s * 1.93, z0 + 0.85), 22, Vector3(0, s, 0))
		_stencil(sp, Th, 6.4, s * 1.93, z0 + 0.35, s, 5)
	# the cradle: an open steel frame (slides out on cross rails), its forkable panel rack, its gear runways
	var Tc := M.sub(T, Vector3(0.0, dy, 0.0))
	var cp := M.part(S, 1.2)
	for s: float in [-1.0, 1.0]:
		L.bx(cp, Tc, -8.6, 8.6, minf(s * 1.45, s * 1.75), maxf(s * 1.45, s * 1.75), z0 + 0.12, z0 + 0.42, L.rp(STEEL))   # cradle side beams
	for f: float in [-8.3, -4.6, 4.6, 8.3]:
		L.bx(cp, Tc, f - 0.15, f + 0.15, -1.75, 1.75, z0 + 0.12, z0 + 0.42, L.rp(STEEL))
	var runs: Array = [[-8.4, 8.4, 0.0]] if id == "ua01" else [[-8.6, -0.3, -4.5], [0.3, 8.6, 4.5]]
	var rack := bool(a.get("rack", true))
	if rack:   # panel rack in the well: a fork-pocketed frame, panels flat in padded slots
		var rp := M.part(S, 0.85)
		L.bx(rp, Tc, -4.6, 4.6, -1.45, 1.45, zw, zw + 0.12, L.rp(Color8(70, 72, 66)))
		for f: float in [-3.0, 3.0]:
			M.dpoly(rp, Tc, [Vector3(f - 0.5, 1.46, zw + 0.02), Vector3(f + 0.5, 1.46, zw + 0.02), Vector3(f + 0.5, 1.46, zw + 0.1),
				Vector3(f - 0.5, 1.46, zw + 0.1)], DARK, Vector3(0, 1, 0))                      # fork pockets
		if id == "ua01":   # two outer wing panels (with their nacelles) and the two tailplanes
			_panel(S, Tc, [Vector2(4.4, -0.3), Vector2(1.4, 1.2), Vector2(-0.2, 1.2), Vector2(0.4, -0.3)], zw + 0.14, 0.14, Vector3(0.4, -0.95, zw + 0.55))
			_panel(S, Tc, [Vector2(-0.4, 0.3), Vector2(-3.4, -1.2), Vector2(-4.4, -1.2), Vector2(-4.0, 0.3)], zw + 0.14, 0.14)
			_panel(S, Tc, [Vector2(-0.6, 1.25), Vector2(-1.6, 0.45), Vector2(-2.3, 0.45), Vector2(-2.2, 1.25)], zw + 0.3, 0.1)
			_panel(S, Tc, [Vector2(-2.6, 1.25), Vector2(-3.6, 0.45), Vector2(-4.3, 0.45), Vector2(-4.2, 1.25)], zw + 0.3, 0.1)
		else:              # four Basilisk wing panels
			for k in 4:
				var f0 := -4.4 + k * 2.25
				_panel(S, Tc, [Vector2(f0 + 1.5, -1.2), Vector2(f0 + 0.2, 0.4), Vector2(f0 - 0.1, 0.4), Vector2(f0, -1.2)], zw + 0.14 + (k % 2) * 0.12, 0.1)
	var zr := z0 + 0.42
	for rn in runs:   # gear runways: a centre track for the nose wheel, two for the mains
		for rr: float in ([0.0, -1.05, 1.05] if id == "ua01" else [0.0, -0.55, 0.55]):
			L.bx(cp, Tc, float(rn[0]), float(rn[1]), rr - 0.25, rr + 0.25, zr - 0.06, zr, L.rp(STEEL_D))
			_haz(cp, Tc, Vector3(float(rn[0]), rr - 0.26, zr - 0.01), Vector3(float(rn[0]), rr + 0.26, zr - 0.01), 2, Vector3(0, 0, 1))
	if bool(a.get("craft", true)):
		var tow := float(a.get("tow", 0.0))
		for rn in runs:
			var fc := float(rn[2]) - tow
			_wings_off(S, M.sub(Tc, Vector3(fc, 0.0, zr), PI), id, 1.98, 2.0, 20)   # nose toward -f: it leaves nose first
			if chains > 0.05 and tow == 0.0:   # chocks and four tie-down chains to the cradle beams
				var chp := M.part(S, 2.1)
				var gf: Array = [5.0, -2.2] if id == "ua01" else [2.4, -1.0]
				for e: float in gf:   # chocks ahead of each wheel (the airframe is turned nose to -f)
					L.bx(chp, Tc, fc - e - 0.5, fc - e - 0.3, -1.2, 1.2, zr, zr + 0.18, L.rp(HAZ_Y))
				for e: float in [-1.0, 1.0]:
					for s: float in [-1.0, 1.0]:
						var ea := Vector3(fc + e * (2.2 if id == "ua01" else 1.4), s * 0.6, zr + 0.3 + 0.6 * chains)
						M.dline(chp, Tc, ea, Vector3(fc + e * (3.4 if id == "ua01" else 2.3), s * 1.6, zr + 0.02), HAZ_Y, Vector3(0, 0, 1))
	_team(pt, T, -8.7, -8.2, RW * 0.35, z0 + 0.13)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


## UM-7D drone canister car, 18 m: a flat car with four cassettes of twelve sealed Furies launch canisters (six across,
## two high), so one car refills a bunker's chain magazine (about 48, AIR_WING_DESIGNS item 15). Cassettes have lift
## lugs and slide out sideways on the same cradle rails as the UM-7. a: cassettes (0..4 aboard), slide, plates, pside.
static func drone_car(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	var ps := float(a.get("pside", 1.0))
	var plates := clampf(float(a.get("plates", 0.0)), 0.0, 1.0)
	var dy := ps * 4.4 * _ease01(float(a.get("slide", 0.0)))
	var n := int(a.get("cassettes", 4))
	_bogies(S, T, [-6.0, 6.0], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	L.bx(pt, T, -8.8, 8.8, -1.9, 1.9, z0 - 0.1, z0 + 0.12, L.rp(UD))
	_bulkhead(pt, T, 9.0, 1.0, lz, 1.8)
	_bulkhead(pt, T, -9.0, -1.0, lz, 1.8)
	for s: float in [-1.0, 1.0]:
		var fold := _ease01(plates) if s == ps else 0.0
		var Th := A._pv(T, Vector3(0.0, s * 1.9, z0 + 0.12), Vector3.ZERO, 0.0, 0.0, s * PI * 0.5 * fold)
		var sp := M.part(S, 1.04)
		L.bx(sp, Th, -8.4, 8.4, minf(s * 1.78, s * 1.92), maxf(s * 1.78, s * 1.92), z0 + 0.12, z0 + 0.9, L.rp(UH), Vector3(0, 0, 0.04))
		_haz(sp, Th, Vector3(-8.4, s * 1.93, z0 + 0.85), Vector3(8.4, s * 1.93, z0 + 0.85), 22, Vector3(0, s, 0))
	for k in n:
		var fc := -6.3 + k * 4.2
		var Tk := M.sub(T, Vector3(fc, dy, z0 + 0.12))
		var cp := M.part(S, 1.3)
		for e: float in [-1.45, 1.45]:   # cassette end frames with lift lugs
			L.bx(cp, Tk, e - 0.1, e + 0.1, -1.72, 1.72, 0.0, 1.32, L.rp(UD))
			for s: float in [-1.0, 1.0]:
				L.bx(cp, Tk, e - 0.12, e + 0.12, s * 1.55 - 0.12, s * 1.55 + 0.12, 1.32, 1.5, L.rp(HAZ_Y))
		for row in 2:
			for col in 6:
				var r := -1.4 + col * 0.56
				var zc := 0.36 + row * 0.6
				L.cylf(cp, Tk, -1.35, 1.35, 0.26, zc, L.rp(STEEL_D), 10, {}, -1.0, r)
				A._disc(cp, Tk, Vector3(1.36, r, zc), Vector3(1, 0, 0), 0.2, Color8(150, 40, 36), 8)   # red muzzle cover
		M.dpoly(cp, Tk, [Vector3(-1.56, -0.5, 0.5), Vector3(-1.56, 0.5, 0.5), Vector3(-1.56, 0.5, 0.9), Vector3(-1.56, -0.5, 0.9)],
			Color8(236, 120, 30), Vector3(-1, 0, 0))                                                   # explosives placard
	_team(pt, T, -8.7, -8.2, RW * 0.35, z0 + 0.13)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)


## Pre-packed air munition loads (AIR_WING_DESIGNS item 10: bay racks, sealed launcher pods, belt boxes, swapped whole),
## drawn lying along f at (f, r, z). Sizes PROVISIONAL. kinds: wrack = Wyvern bay rack (2 missiles), pod = Gryphon
## sealed 4-tube launcher pod, brack = Basilisk trapeze rack (2 missiles), belt = cannon / minigun belt boxes, cm = flare
## and chaff cartridge cases, nose_s / nose_b / nose_j = Furies nose crates (seeker, bomblets, jammer), ammo = plain pallet.
static func munition(S: Array, T: Dictionary, f: float, r: float, z: float, kind: String) -> void:
	var pt := M.part(S, 1.3)
	var Tm := M.sub(T, Vector3(f, r, z))
	match kind:
		"wrack", "brack":
			var ln := 1.8 if kind == "wrack" else 1.45
			var mr := 0.17 if kind == "wrack" else 0.13
			L.bx(pt, Tm, -ln - 0.1, ln + 0.1, -0.5, 0.5, 0.0, 0.12, L.rp(STEEL_D))
			for k in 3:
				L.bx(pt, Tm, -ln + k * ln - 0.08, -ln + k * ln + 0.08, -0.5, 0.5, 0.12, 0.5, L.rp(STEEL_D))
			for s: float in [-0.24, 0.24]:
				var zc := 0.32 + mr
				L.cylf(pt, Tm, -ln, ln - 0.3, mr, zc, L.rp(Color8(196, 198, 190)), 10, {}, -1.0, s)
				L.cylf(pt, Tm, ln - 0.3, ln, mr, zc, L.rp(Color8(196, 198, 190)), 10, {}, 0.03, s)
				L.ring(pt, Tm, ln - 0.7, zc, mr + 0.005, Color8(232, 196, 40), 10, s)          # yellow band: live HE
				for q in [Vector3(0, 0, 1), Vector3(0, 1, 0)]:
					M.dline(pt, Tm, Vector3(-ln, s, zc) + q * (mr + 0.12), Vector3(-ln + 0.35, s, zc) + q * mr, STEEL_D, Vector3(0, 0, 1))
		"pod":
			L.bx(pt, Tm, -1.2, 1.2, -0.62, 0.62, 0.0, 1.0, L.rp(OLIVE), Vector3(0.05, 0.05, 0.05))
			for k in 4:
				A._disc(pt, Tm, Vector3(1.21, -0.25 + (k % 2) * 0.5, 0.27 + (k / 2) * 0.48), Vector3(1, 0, 0), 0.18, Color8(64, 66, 56), 8)
			_haz(pt, Tm, Vector3(-1.2, 0.63, 0.9), Vector3(1.2, 0.63, 0.9), 8, Vector3(0, 1, 0))
		"belt", "cm":
			L.bx(pt, Tm, -0.6, 0.6, -0.5, 0.5, 0.0, 0.12, L.rp(Color8(132, 104, 70)))
			for k in 6:
				var bf := -0.3 + (k % 2) * 0.6
				var br := -0.3 + (k / 2 % 3) * 0.3
				var col := OLIVE if kind == "belt" else Color8(150, 150, 142)
				L.bx(pt, Tm, bf - 0.27, bf + 0.27, br - 0.13, br + 0.13, 0.12, 0.62, L.rp(col))
				M.dline(pt, Tm, Vector3(bf - 0.27, br + 0.135, 0.5), Vector3(bf + 0.27, br + 0.135, 0.5),
					Color8(232, 196, 40) if kind == "belt" else WHITE, Vector3(0, 1, 0))
		"nose_s", "nose_b", "nose_j":
			var band: Color = {"nose_s": Color8(196, 52, 48), "nose_b": Color8(232, 196, 40), "nose_j": Color8(70, 110, 170)}[kind]
			L.bx(pt, Tm, -0.6, 0.6, -0.5, 0.5, 0.0, 0.8, L.rp(Color8(104, 106, 86)), Vector3(0.04, 0.04, 0.04))
			for s: float in [-1.0, 1.0]:
				M.dpoly(pt, Tm, [Vector3(-0.6, s * 0.505, 0.55), Vector3(0.6, s * 0.505, 0.55), Vector3(0.6, s * 0.505, 0.68), Vector3(-0.6, s * 0.505, 0.68)],
					band, Vector3(0, s, 0))
		_:
			pallet(S, Tm, 0.0, 0.0, 0.0, 0)


## UM-8 air magazine car, 18 m: an armoured faceted box in four magazine cells split by blast bulkheads; each cell has
## a blow-out vent panel in the roof (a cell that cooks off vents up, not into the next cell) and an armoured
## roll-up door on each side over a roller floor, so its loads run straight onto the supply bay's dock spurs and the
## ammo conveyor to the weapons lift. a: doors (0..1), door_side, cells [[kind, kind], ...] (4 cells, 2 loads each,
## "" = empty), lights.
const MAG_CELLS := [["wrack", "wrack"], ["pod", "pod"], ["brack", "belt"], ["nose_s", "cm"]]
static func magazine_car(S: Array, T: Dictionary, a := {}) -> void:
	var lz := LIFT_M * _lift(a)
	var g := _glow(a)
	_bogies(S, T, [-6.0, 6.0], a)
	var pt := M.part(S, 1.0)
	_frame(pt, T, -9.0, 9.0, lz, g)
	var z0 := DECK + lz
	var z1 := z0 + 2.7
	var zd := z0 + 2.15                     # door head
	var bc: Array = L.rp(Color8(98, 104, 92))
	L.bx(pt, T, -8.9, 8.9, -RW, RW, z0, z0 + 0.15, bc)                                  # sill and floor
	var sec := func(k: float) -> PackedVector2Array: return _sec(RW * k, zd, z1 - (1.0 - k) * 0.4, 0.62, 0.9, 0.5)
	M.loft(pt, T, [[-9.0, sec.call(0.92)], [-8.7, sec.call(1.0)], [8.7, sec.call(1.0)], [9.0, sec.call(0.92)]], bc)   # faceted roof
	for f: float in [-8.9, -4.55, -0.15, 4.25, 8.65]:   # end walls and blast bulkheads between the cells (pillars outside)
		L.bx(pt, T, f, f + 0.3, -RW, RW, z0 + 0.15, zd, bc)
	var op := clampf(float(a.get("doors", 0.0)), 0.0, 1.0)
	var dside := float(a.get("door_side", 1.0))
	var cells: Array = a.get("cells", MAG_CELLS)
	var ip := M.part(S, 0.98)
	for k in 4:
		var fc := -6.6 + k * 4.4
		L.bx(ip, T, fc - 2.05, fc + 2.05, -0.06, 0.06, z0 + 0.15, z0 + 0.45, L.rp(Color8(44, 46, 42)))   # low divider between the two lanes
		for j in 8:   # roller floor
			M.dline(ip, T, Vector3(fc - 1.9 + j * 0.54, -RW + 0.1, z0 + 0.155), Vector3(fc - 1.9 + j * 0.54, RW - 0.1, z0 + 0.155), STEEL, Vector3(0, 0, 1))
		# roof vent panel: red frame, hazard edge
		M.dpoly(pt, T, [Vector3(fc - 1.6, -0.75, z1 + 0.01), Vector3(fc + 1.6, -0.75, z1 + 0.01), Vector3(fc + 1.6, 0.75, z1 + 0.01),
			Vector3(fc - 1.6, 0.75, z1 + 0.01)], Color8(84, 86, 78), Vector3(0, 0, 1))
		for q in [[-0.75, -0.75, 0.75, -0.75], [0.75, -0.75, 0.75, 0.75], [0.75, 0.75, -0.75, 0.75], [-0.75, 0.75, -0.75, -0.75]]:
			M.dline(pt, T, Vector3(fc + q[0] * 2.13, q[1], z1 + 0.012), Vector3(fc + q[2] * 2.13, q[3], z1 + 0.012), Color8(196, 52, 48), Vector3(0, 0, 1))
		_haz(pt, T, Vector3(fc - 1.5, -0.6, z1 + 0.013), Vector3(fc + 1.5, -0.6, z1 + 0.013), 8, Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			var x := s * RW
			var nl := Vector3(0, s, 0)
			var o := op if s == dside else 0.0
			var dz := 2.0 * _ease01(o)
			var dp := M.part(S, 1.02)
			if dz < 1.98:   # armoured roll-up door: rises into the head as it opens
				L.bx(dp, T, fc - 2.05, fc + 2.05, minf(x, x - s * 0.08), maxf(x, x - s * 0.08), z0 + 0.15 + dz, zd, L.rp(Color8(118, 124, 112)))
				for j in 4:
					var zz := z0 + 0.15 + dz + (zd - z0 - 0.15 - dz) * (j + 1) / 5.0
					M.dline(dp, T, Vector3(fc - 2.0, x + s * 0.005, zz), Vector3(fc + 2.0, x + s * 0.005, zz), Color8(90, 96, 86), nl)
			else:
				M.dline(dp, T, Vector3(fc - 1.9, x - s * 0.1, zd - 0.06), Vector3(fc + 1.9, x - s * 0.1, zd - 0.06), Color8(255, 236, 190), nl)   # cell light
			M.dpoly(dp, T, [Vector3(fc + 2.06 + 0.12, x + s * 0.01, zd - 0.9), Vector3(fc + 2.06 + 0.12, x + s * 0.01, zd - 0.6),
				Vector3(fc + 2.06 + 0.12, x + s * 0.01, zd - 0.3), Vector3(fc + 2.06 + 0.12, x + s * 0.01, zd - 0.6)], Color8(236, 120, 30), nl)
		var c: Array = cells[k]
		for j in 2:
			var kind := String(c[j])
			if kind == "":
				continue
			var long := kind == "wrack" or kind == "brack" or kind == "pod"
			if long:   # long loads lie along the cell, one each side of the spine
				munition(S, T, fc, -0.85 + j * 1.7, z0 + 0.16, kind)
			else:
				munition(S, T, fc - 1.0 + j * 2.0, 0.85 * (1.0 if j == 0 else -1.0), z0 + 0.16, kind)
		for e in [[fc - 0.4, "orange"]]:   # explosives diamond on the pillar side, both sides
			for s: float in [-1.0, 1.0]:
				var x := s * (RW + 0.01)
				M.dpoly(pt, T, [Vector3(fc + 2.33, x, zd - 1.2), Vector3(fc + 2.33, x, zd - 1.2)], Color8(236, 120, 30), Vector3(0, s, 0))
	_stencil(pt, T, 7.6, RW * 0.995, z0 + 0.4, 1.0, 5)
	_team(pt, T, -8.7, -8.2, RW * 0.35, z0 + 0.13)
	_gangway(pt, T, 9.0, 1.0, lz)
	_gangway(pt, T, -9.0, -1.0, lz)
