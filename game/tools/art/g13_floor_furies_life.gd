extends "res://tools/art/g13_floor_furies_store.gd"
## G13 air wing, UA-05 FURIES: the life of ONE drone of one type, from its robot cell to the launch (owner: "need to
## see a gif animation of the actual furies launching in full (each type: from production -> storage -> loading ->
## launch)"). Shared base of g13_floor_furies_strix / _harpy / _halo.gd, which only choose the type and its cell.
## The floor is the live Furies floor with the canister store opened at its roll door (g13_floor_furies_store.gd);
## each of the 48 frames is that floor at a chosen floor time, so the featured canister (serial FEAT_G, glowing cap)
## is always where the floor's own machines have put it. The steps skip floor time between them (a canister waits in
## the store and rides the chain for minutes); inside a step the floor runs on its own clock:
##   frames  0- 6  production: its cell builds it, the cart collects it         (floor t .72 - 1.10)
##           7-13  canistering: onto the intake, into a clean shell, capped      (1.20 - 1.68)
##          14-19  store: cart through the roll door, stacker racks it          (1.93 - 2.55)
##          20-23  order: stacker pulls it, cart takes it to the load station   (3.05 - 3.62)
##          24-26  load station robot pushes it into an empty chain carrier
##          27-29  the chain brings it down to the pickup
##          30-34  transfer gantry: pull out, turn, lay on revolver A's feed tray
##          35-37  rammer pushes it into the bottom chamber
##          38-40  the drum indexes it up, chamber by chamber, to the top
##          41-42  pawl and breech lock, FIRE
##          43-47  out of the barrel into the central tube, opening into flight pose
## views (for the GIF and strip) are written to .plan/g13/vtol/floors/tmp/fl-furies-5/views_<type>.json.
const MAINF = preload("res://tools/art/g13_floor_furies.gd")
const STO = preload("res://tools/art/g13_floor_furies_store.gd")

static var _seq: Array = []
static var _mapped := -99.0
static var _cell_x := 7.2
static var _ltype := "harpy"


static func life_spec(kind: String, cell_x: float, title: String) -> Dictionary:
	var sp: Dictionary = STO.spec()
	STO.STORE_MARKS = false
	MAINF.FEAT_KIND = kind
	MAINF.FEAT_MODE = 0
	MAINF.PROD_KIND = kind
	MAINF.PROD_X = cell_x
	_ltype = kind
	_cell_x = cell_x
	_build_seq()
	sp.name = title
	sp.file = "floor_furies_" + kind
	sp.sub = "ONE %s FOLLOWED FROM ITS ROBOT CELL TO THE LAUNCH - TRUE SCALE - 4 M TILE - A 1.8 M SOLDIER IS 18 PX" % kind.to_upper()
	sp.frames = 48
	sp.key = 42
	var tubes: Array = sp.tubes
	for t in tubes:
		var td: Dictionary = t
		if td.has("build"):
			var b: Callable = td.build
			td.build = func(S: Array, tt: Dictionary) -> void:
				_remap()
				b.call(S, tt)
		if td.has("cross"):
			var c: Callable = td.cross
			td.cross = func(S: Array) -> void:
				_remap()
				c.call(S)
	var h: Callable = sp.hall
	sp.hall = func(S: Array) -> void:
		_remap()
		h.call(S)
		_life_marks()
	sp.closeups = [
		{"at": [cell_x, 10.2, 1.0], "size": [430, 260], "frame": 2, "title": "ITS ROBOT CELL BUILDS IT - TYPE SIGN AND FIXTURE"},
		{"at": [16.6, -4.6, 1.8], "size": [430, 260], "frame": 17, "title": "THE STORE - THE STACKER RACKS IT"},
		{"at": [2.4, 6.6, 4.4], "size": [430, 260], "frame": 41, "title": "REVOLVER A - BREECH LOCKED ON IT - COLD-GAS SHOT"},
		{"at": [-2.4, 6.1, 7.0], "size": [430, 260], "frame": 44, "title": "OUT OF THE BARREL INTO THE CENTRAL TUBE - OPENING"},
	]
	var st: Array = []
	var picks := [[3, "1 ITS ROBOT CELL BUILDS IT - THE CART COLLECTS IT"], [11, "2 CANISTERING - INTO A CLEAN SHELL - CAPPED IN ITS TYPE COLOUR"],
		[17, "3 THROUGH THE ROLL DOOR - THE STACKER RACKS IT IN THE STORE"], [23, "4 ORDERED OUT - THE CART TAKES IT TO THE MAGAZINE LOAD STATION"],
		[25, "5 THE LOAD ROBOT PUSHES IT INTO AN EMPTY CHAIN CARRIER"], [32, "6 THE CHAIN BRINGS IT DOWN - THE GANTRY LAYS IT ON THE FEED TRAY"],
		[39, "7 RAMMED IN - THE DRUM INDEXES IT UP TO THE TOP CHAMBER"], [45, "8 BREECH LOCKS - COLD-GAS SHOT - IT LEAVES THE BARREL AND OPENS"]]
	for p in picks:
		var v: Array = (_seq[int(p[0])] as Array)[2]
		st.append({"frame": int(p[0]), "text": String(p[1]), "at": [v[0], v[1], v[2]], "size": [434, 280]})
	sp.strip = st
	_write_views()
	return sp


static func _remap() -> void:
	if absf(PH - _mapped) < 0.0000001:
		return
	var k := clampi(int(round(PH * 48.0)), 0, 47)
	var e: Array = _seq[k]
	var F := float(e[0])
	PH = fposmod(F, 1.0) + 0.000002   # never exactly a raw k/48, so a mapped time is never taken for the next raw one
	_mapped = PH
	var g := int(e[1])
	MAINF.FEAT_G = STORE_G if g < 0 else g - 8 * int(floor(F))


static func _add(F: float, g: int, v: Array) -> void:
	_seq.append([F, g, v])


static func _build_seq() -> void:
	_seq = []
	var nl := n_load()
	var lx := chain_pt(a_pick() + nl * pitch()).x
	var vp := [_cell_x, 9.7, 1.0]
	var vc := [14.1, 7.8, 1.2]
	var vs := [16.4, -4.4, 1.8]
	var vl := [13.0, 4.2, 1.8]
	var vk := [lx - 0.6, 6.0, 2.8]
	var vt := [4.8, 7.0, 3.4]
	var vr := [2.4, 6.6, 4.2]
	var vf := [-2.7, 6.1, 7.3]
	for F: float in [0.72, 0.8, 0.86, 0.92, 0.97, 1.03, 1.1]:
		_add(F, -1, vp)
	for F: float in [1.2, 1.3, 1.38, 1.45, 1.53, 1.6, 1.68, 1.93]:
		_add(F, -1, vc)
	for F: float in [2.08, 2.18, 2.27, 2.42, 2.55, 3.05, 3.3]:
		_add(F, -1, vs)
	for F: float in [3.5, 3.62]:
		_add(F, -1, vl)
	var gmin := (3.72 - TW0) / 0.125 - 0.92 + NCAR - nl + 1.0
	var g := int(ceil(gmin))
	if g % 2 != 0:
		g += 1
	var J0 := g - NCAR + nl - 1
	for x: float in [0.92, 1.0, 1.1]:
		_add(TW0 + 0.125 * (J0 + x), g, vk)
	for x: float in [-3.0 + 0.55, -2.0 + 0.55, -1.0 + 0.95]:
		_add(TW0 + 0.125 * (g + x), g, vt)
	for v: float in [0.08, 0.2, 0.33, 0.47, 0.6]:
		_add(TW0 + 0.125 * (g + v), g, vt)
	var c := g / 2 + 1
	for u: float in [0.4, 0.55, 0.7]:
		_add((c + u) * BEAT, g, vr)
	for b: float in [2.12, 4.12, 6.12, 6.375, 6.5]:
		_add((c + b) * BEAT, g, vr)
	for d: float in [0.125, 0.25, 0.375, 0.5, 0.625]:
		_add((c + 6.5 + d) * BEAT, g, vf)


static func _write_views() -> void:
	var vs: Array = []
	for e in _seq:
		vs.append((e as Array)[2])
	var f := FileAccess.open(ProjectSettings.globalize_path("res://.plan/g13/vtol/floors/tmp/fl-furies-5/views_%s.json" % _ltype), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"views": vs}))


static func _life_marks() -> void:
	var lx := chain_pt(a_pick() + n_load() * pitch()).x
	mark(1, _cell_x, PCY, 2.9, "ITS ROBOT CELL - THE CART TAKES THE FINISHED DRONE TO CANISTERING")
	mark(2, 14.0, YL, 2.6, "CANISTERING - INTO A CLEAN SHELL - CAPPED IN ITS TYPE COLOUR")
	mark(3, 17.0, -4.5, 5.0, "CANISTER STORE BEHIND THE ROLL DOOR - THE STACKER RACKS IT AND LATER PULLS IT AS AN ORDER")
	mark(4, lx, YL - 1.15, 2.4, "MAGAZINE LOAD STATION - PUSHED INTO AN EMPTY CHAIN CARRIER")
	mark(5, 8.6, YL, 7.3, "CHAIN MAGAZINE - CARRIES IT DOWN TO THE PICKUP")
	mark(6, 4.45, 8.75, 5.8, "TRANSFER GANTRY - LAYS IT ON THE FEED TRAY OF REVOLVER A")
	mark(7, DXM, YA, 6.2, "REVOLVER A - RAMMED IN - INDEXED UP - LOCKED - FIRED")
	mark(8, -4.0, YA, 9.0, "CENTRAL TUBE - IT LEAVES THE BARREL AND OPENS INTO FLIGHT")
