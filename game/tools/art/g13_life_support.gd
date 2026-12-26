extends "res://tools/art/g13_life_support_parts.gd"
## LIFE-01a life support, a whole floor: air and heat for 600 residents with its own reserve, three engineers. The air goes
## round once: stale air in by the west door -> scrubbers take the carbon dioxide out -> over the aisle into the air
## handler, where filtered outside air joins it -> filters, hot coil, fans -> along the back walls to the riser. Oxygen
## skids fill the bottle bank; heat pumps draw heat from the rock into two hot water tanks, the manifold sends it out.
## Machines: g13_life_support_parts.gd.

const BEAC := [Vector3(5.45, 4.95, 0), Vector3(12.75, 4.95, 0), Vector3(19.75, 4.9, 0), Vector3(11.6, 7.4, 0), Vector3(16.6, 7.35, 0), Vector3(11.4, 13.5, 0)]
const LOOK_AIR := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "hardhat", "hat": Color8(70, 150, 244), "boot": Color8(24, 24, 28), "glove": Color8(240, 130, 36)}

const A_SLOT := Vector2(15.12, 3.24)
const A_WASH := Vector2(14.12, 3.82)
const O_RACK := Vector2(14.85, 10.03)
const O_FILL := Vector2(16.1, 10.03)
const H_DESK := Vector2(6.95, 12.68)
const H_WHEEL := Vector2(8.15, 12.12)
const POSTN := [Vector2(15.12, 3.45), Vector2(15.45, 10.1), Vector2(6.95, 12.75)]

static var PAINTED: Array = []


static func spec() -> Dictionary:
	return {
		"name": "LIFE SUPPORT - AIR AND HEAT FOR 600 RESIDENTS", "file": "life_support", "key": 0.42,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M PERSON IS 18 PX - ALL NUMBERS PROVISIONAL - CIVILIAN WORKERS ONLY",
		"paint": PAINTED, "hall": _hall_life, "bunker_fixtures": true, "worker_s": WS,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -3.0, 0.0], "gate": [5, 7], "hd": 5.0, "build": _north_room},
			{"kind": "room", "axis": "w", "rect": [-2.5, 0.0, 7.0, 9.0], "gate": [7, 9], "hd": 5.0, "build": _riser_room},
		],
		"lamps": [[5.0, 5.0], [10.0, 5.0], [16.0, 6.5], [9.0, 11.0], [18.0, 3.0]],
		"machines": [
			{"title": "GAS FILTERS - FIVE STACKS UNDER THE OUTSIDE-AIR HEADER", "at": [9.2, 2.2, 2.0], "size": [230, 160]},
			{"title": "AIR HANDLER - FILTER WALL, HOT COIL, TWO FANS", "at": [16.4, 2.7, 2.0], "size": [250, 170]},
			{"title": "CARBON DIOXIDE SCRUBBERS - TWO TOWERS AND A STRIPPER", "at": [8.7, 9.2, 2.8], "size": [220, 170]},
			{"title": "OXYGEN SKIDS AND THE BOTTLE RESERVE", "at": [13.9, 9.0, 1.4], "size": [220, 150]},
			{"title": "HOT WATER TANKS - THE HEAT RESERVE", "at": [18.3, 8.7, 2.6], "size": [180, 160]},
			{"title": "HEAT PUMPS ON THE ROCK LOOP", "at": [15.6, 12.2, 1.2], "size": [260, 170]},
			{"title": "CONTROL POSITION AND HEATING MANIFOLD", "at": [7.8, 12.3, 1.6], "size": [250, 170]},
			{"title": "AIR WASHER FOR FILTER PANELS", "at": [14.6, 3.5, 1.4], "size": [100, 90]},
		],
		"posts": 3,
		"states": [
			["work", 4, "WORKING - AIR GOES ROUND, THE RESERVE FILLS"], ["idle", 4, "RESERVE FULL - TANKS AND BOTTLES LIT, PLANT AT LOW SPEED"],
			["power", 4, "NO POWER - FANS STOPPED, THE RESERVE RUNS DOWN"], ["nocrew", 4, "NO ENGINEERS - THREE EMPTY POSTS MARKED"],
			["damaged", 4, "DAMAGED - DUCT DOWN, HEAT PUMP ON FIRE"], ["build", 1, "BUILD STAGE 1"], ["build", 2, "BUILD STAGE 2"], ["build", 3, "BUILD STAGE 3"],
		],
		"cycles": [
			{"id": "air_engineer", "s": WS, "title": "AIR ENGINEER - PULLS A DIRTY FILTER PANEL, PUTS IT IN THE WASHER, FITS THE CLEAN ONE, LOGS THE PRESSURE", "at": [14.65, 3.6, 1.2], "size": [120, 96]},
			{"id": "oxygen_engineer", "s": WS, "title": "OXYGEN ENGINEER - TAKES A FULL BOTTLE FROM THE FILLING POST TO THE RESERVE, BRINGS THE EMPTY ONE BACK", "at": [15.45, 9.85, 1.0], "size": [126, 100]},
			{"id": "heat_engineer", "s": WS, "title": "HEAT ENGINEER - READS THE BOARD, WORKS THE KEYS, CALLS IN, OPENS A HEATING CIRCUIT BY HAND", "at": [7.5, 12.3, 1.2], "size": [130, 100]},
		],
		"steps": [
			"OUTSIDE AIR COMES DOWN THE SHAFT THROUGH A BLAST VALVE AND FIVE STACKS OF GAS FILTERS", "STALE AIR FROM ALL FLOORS (OCHRE BANDS) ENTERS THE TWO TOWERS; A FALLING SPRAY TAKES THE CARBON DIOXIDE OUT",
			"THE RED STRIPPER BOILS THE SPRAY LIQUID CLEAN AGAIN; THE CARBON DIOXIDE LEAVES BY THE THIN GREY PIPE", "THE AIR HANDLER MIXES, FILTERS, WARMS AND BLOWS THE AIR BACK ALONG THE WALLS (BLUE BANDS)",
			"THE OXYGEN SKIDS FILL 28 BOTTLES, THE HEAT PUMPS FILL TWO TANKS: THAT IS THE RESERVE", "THE HEAT ENGINEER WATCHES OXYGEN, CARBON DIOXIDE AND WARMTH ON THE BOARD AND SETS THE SIX CIRCUITS",
		],
	}


static func _lay_floor() -> void:
	PAINTED.clear()
	if BSTAGE >= 3:
		PAINTED.append_array(slab(6.85, 0.45, 13.0, 5.0, Color8(118, 128, 130), 0.05))
		PAINTED.append_array(slab(13.1, 0.45, 19.9, 5.0, Color8(128, 136, 134), 0.06))
		PAINTED.append_array(slab(6.3, 7.35, 11.35, 10.45, Color8(108, 122, 116), 0.05))
		PAINTED.append_array(slab(11.5, 7.35, 16.75, 10.55, Color8(116, 134, 126), 0.07))
		PAINTED.append_array(slab(16.85, 7.35, 19.9, 10.55, Color8(126, 112, 104), 0.05))
		PAINTED.append_array(slab(11.5, 10.95, 19.9, 13.85, Color8(130, 108, 98), 0.05))
		PAINTED.append_array(slab(4.1, 10.95, 11.2, 13.85, Color8(98, 114, 128), 0.07))
	PAINTED.append_array(lanes())


static func _north_room(S: Array, t: Dictionary) -> void:
	_lay_floor()
	intake_room(S, t)


static func _riser_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	# the riser to every floor: a cased shaft with two mouths, ochre for the air that comes, blue for the air that goes
	bx(pt, -2.3, -0.8, 7.1, 8.9, 0.0, 6.5, Color8(96, 104, 106))
	for m in [[7.42, 3.2, FRESH], [8.25, 3.25, STALE]]:
		cyh(pt, Vector3(-0.8, m[0], m[1]), Vector3(-0.72, m[0], m[1]), 0.66, m[2], 16)
	if BSTAGE >= 4:
		cyh(pt, Vector3(-0.8, 7.42, 3.2), Vector3(0.0, 7.42, 3.2), 0.5, ZINC, 14)
		cyh(pt, Vector3(-0.8, 8.25, 3.25), Vector3(0.0, 8.25, 3.25), 0.5, ZINC, 14)


# ------------------------------------------------------------------ the three engineers
static func carry_panel(S: Array, x: float, y: float, yaw: float, dirt: float) -> void:
	var a := face_k(yaw) * PI / 4.0
	var d := Vector2(cos(a), sin(a))
	var c := Vector3(x + d.x * 0.085, y + d.y * 0.085, 1.22)
	if PROBE or REC_ONLY:
		return
	fpanel(M.part(S, 1, 0.06 if d.x + d.y > 0.0 else -0.06), c, dirt, "y" if absf(d.y) > 0.6 else "x")


static func s_air(S: Array) -> Array:
	var pull := func(u, out: bool, dirt: float) -> void:   # hands on the panel's side rails, slide it out of (or into) the wall
		var k := ss(0.15, 0.95, u) if out else 1.0 - ss(0.05, 0.85, u)
		var py := lerpf(AHUF - 0.05, A_SLOT.y - 0.09, k)
		var pz := lerpf(1.84, 1.22, ss(0.4, 1.0, k))
		person(S, A_SLOT.x, A_SLOT.y, N, LOOK_AIR, p_reach(A_SLOT.x, A_SLOT.y, N, Vector3(A_SLOT.x - 0.1, py + 0.03, pz), Vector3(A_SLOT.x + 0.1, py + 0.03, pz), 0.0, 0.7 * (1.0 - k)))
		if not PROBE and not REC_ONLY and k > 0.02:
			fpanel(M.part(S, 1, 0.1), Vector3(PAN.x, py, pz), dirt)
	var hatch := func(u, put: bool) -> void:
		var z := 0.98 if put else 2.12
		var k := ss(0.1, 0.85, u) if put else 1.0 - ss(0.15, 0.9, u)
		var py := lerpf(A_WASH.y - 0.09, 3.42, k)
		var pz := lerpf(1.22, z, k)
		person(S, A_WASH.x, A_WASH.y, N, LOOK_AIR, p_reach(A_WASH.x, A_WASH.y, N, Vector3(A_WASH.x - 0.1, py + 0.03, pz), Vector3(A_WASH.x + 0.1, py + 0.03, pz), 0.35 * k if put else 0.0, 1.0 * k))
		if not PROBE and not REC_ONLY and k < 0.98:
			fpanel(M.part(S, 1, 0.1), Vector3(WASHX, py, pz), 1.0 if put else 0.0)
	return [
		{"id": "pull", "w": 1.5, "f": func(u): pull.call(u, true, 1.0)},
		{"id": "to_wash", "walk": [A_SLOT, Vector2(14.75, 3.62), A_WASH], "prop": "hold", "carry": func(x, y, yaw): carry_panel(S, x, y, yaw, 1.0)},
		{"id": "put", "w": 1.4, "f": func(u): hatch.call(u, true)},
		{"id": "take", "w": 1.4, "f": func(u): hatch.call(u, false)},
		{"id": "back", "walk": [A_WASH, Vector2(14.75, 3.62), A_SLOT], "prop": "hold", "carry": func(x, y, yaw): carry_panel(S, x, y, yaw, 0.0)},
		{"id": "push", "w": 1.5, "f": func(u): pull.call(u, false, 0.0)},
		{"id": "log", "w": 3.2, "f": func(u): person(S, A_SLOT.x, A_SLOT.y, PI * 0.25 if u > 0.15 and u < 0.85 else N, LOOK_AIR, p_hands(2.7, -1.1, 3.2, 2.7, 1.0, 3.4 + 0.45 * sin(TAU * 5.0 * u), 0.0, 0.1, "tablet"))},
	]


## Dirt of the panel in the wall (-1 = out) and what stands in the washer.
static func air_state() -> Dictionary:
	if not posted(0):
		return {"slot": 0.7, "wash": {"panels": [[2.12, 0.0]], "air": false}}
	var st := s_air([])
	var out := at_step(st, "pull")
	var inn := at_step(st, "push")
	var slot := -1.0
	if out <= 0.15:   # it greys while the air runs through it
		slot = 1.0
	elif inn >= 0.85:
		slot = at_step(st, "log")
	var panels: Array = []
	var ride := ss(0.0, 1.0, (at_step(st, "back") + at_step(st, "push") + at_step(st, "log")) / 3.0)
	if at_step(st, "take") <= 0.1:
		panels.append([2.12, 0.0])
	if at_step(st, "put") >= 0.85:
		panels.append([lerpf(0.98, 2.12, ride), 1.0 - ride])
	return {"slot": slot, "wash": {"panels": panels, "air": ride > 0.05 and ride < 0.95}}


## Two-wheeled bottle truck: red frame, two places side by side. f / e = the full and the empty bottle on it.
static func truck(S: Array, x: float, y: float, f: bool, e: bool) -> void:
	if PROBE or REC_ONLY:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.1, x + 0.1, y - 0.05, y + 0.05, 0.06, 0.1, RED)
	for d in [-0.095, 0.0, 0.095]:
		rod(pt, Vector3(x + d, y - 0.06, 0.08), Vector3(x + d, y - 0.06, 1.25), 0.04, RED)
	for z in [0.55, 1.2]:
		rod(pt, Vector3(x - 0.095, y - 0.06, z), Vector3(x + 0.095, y - 0.06, z), 0.04, RED)
	for d in [-0.1, 0.1]:
		cyh(pt, Vector3(x + d - 0.012, y - 0.05, 0.16), Vector3(x + d + 0.012, y - 0.05, 0.16), 0.17, HAZ_K, 10)
	if f:
		bottle(pt, x - 0.05, y, 0.1, true)
	if e:
		bottle(pt, x + 0.05, y, 0.1, false)


const TRUCK := -0.19     # the truck stands this far west of the engineer


static func s_oxy(S: Array) -> Array:
	var y := BANK_Y
	# lift a bottle from a to b, both hands on it; the truck stands beside with f / e on it
	var shift := func(p: Vector2, u, a: Vector2, b: Vector2, full: bool, f: bool, e: bool) -> void:
		var k := ss(0.2, 0.85, u)
		var q := a.lerp(b, k)
		var z := 0.1 + 0.12 * sin(PI * k)
		person(S, p.x, p.y, N, LOOK_TECH, p_reach(p.x, p.y, N, Vector3(q.x - 0.035, q.y + 0.03, z + 1.42), Vector3(q.x + 0.035, q.y + 0.04, z + 0.95), 0.0, 0.8))
		truck(S, p.x + TRUCK, p.y - 0.06, f, e)
		if not PROBE and not REC_ONLY:
			bottle(M.part(S, 1, 0.05), q.x, q.y, z, full)
	var port := Vector2(FILL_X, y + 0.02)
	var slot := Vector2(SLOT_X, y + 0.02)
	var tf := Vector2(O_FILL.x + TRUCK - 0.05, O_FILL.y - 0.06)
	var te := Vector2(O_FILL.x + TRUCK + 0.05, O_FILL.y - 0.06)
	var rf := Vector2(O_RACK.x + TRUCK - 0.05, O_RACK.y - 0.06)
	var re := Vector2(O_RACK.x + TRUCK + 0.05, O_RACK.y - 0.06)
	return [
		{"id": "load", "w": 1.4, "f": func(u): shift.call(O_FILL, u, port, tf, true, false, true)},
		{"id": "give", "w": 1.4, "f": func(u): shift.call(O_FILL, u, te, port, false, true, false)},
		{"id": "hose", "w": 1.3, "f": func(u):
			person(S, O_FILL.x, O_FILL.y, N, LOOK_TECH, p_reach(O_FILL.x, O_FILL.y, N, Vector3(FILL_X - 0.04, y + 0.06, 1.5), Vector3(FILL_X + 0.03 * cos(TAU * 2.0 * u), y + 0.08, 1.72 + 0.08 * sin(TAU * 2.0 * u)), 0.0, 0.7))
			truck(S, O_FILL.x + TRUCK, O_FILL.y - 0.06, true, false)},
		{"id": "out", "walk": [O_FILL, O_RACK], "prop": "hold", "carry": func(x, yy, _a): truck(S, x + TRUCK, yy - 0.06, true, false)},
		{"id": "lift", "w": 1.4, "f": func(u): shift.call(O_RACK, u, slot, re, false, true, false)},
		{"id": "stow", "w": 1.4, "f": func(u): shift.call(O_RACK, u, rf, slot, true, false, true)},
		{"id": "home", "walk": [O_RACK, O_FILL], "carry": func(x, yy, _a): truck(S, x + TRUCK, yy - 0.06, false, true)},
	]


static func oxy_state() -> Dictionary:
	if not posted(1):
		return {"slot": 2, "port": 1, "press": 0.6}
	var st := s_oxy([])
	var fill := (at_step(st, "hose") * 0.1 + at_step(st, "out") * 0.25 + at_step(st, "lift") * 0.2 + at_step(st, "stow") * 0.2 + at_step(st, "home") * 0.25)
	var port := 0
	if at_step(st, "load") <= 0.0:
		port = 2
	elif at_step(st, "give") >= 1.0:
		port = 1 if fill < 0.98 else 2
	var slot := 0
	if at_step(st, "lift") <= 0.0:   # the bottle set down last loop has been drawn empty meanwhile
		slot = 2 if at_step(st, "give") < 0.5 else 1
	elif at_step(st, "stow") >= 1.0:
		slot = 2
	return {"slot": slot, "port": port, "press": fill if port > 0 else 0.0}


static func s_heat(S: Array) -> Array:
	var d := H_DESK
	return [
		{"id": "read", "w": 2.4, "f": func(u): person(S, d.x, d.y, N, LOOK_OPS, p_reach(d.x, d.y, N, Vector3(d.x - 0.1 + 0.02 * sin(TAU * 4.0 * u), d.y - 0.15, 1.02 + 0.04 * sin(TAU * 8.0 * u)), Vector3(d.x + 0.06, d.y - 0.15, 1.02 + 0.04 * cos(TAU * 7.0 * u)), 0.0, 0.5))},
		{"id": "call", "w": 1.7, "f": func(u): person(S, d.x, d.y, PI * 0.25 if u > 0.1 and u < 0.92 else N, LOOK_OPS, p_hands(1.2 + 0.8 * sin(TAU * 1.5 * u), -3.0, 2.2, 0.9, 1.7, 7.6, 0.0, 0.0, "radio"))},
		{"id": "go", "walk": [d, H_WHEEL]},
		{"id": "wheel", "w": 3.2, "f": func(u):
			var t: float = TAU * 1.5 * ss(0.1, 0.9, u)
			var c := Vector3(MAN_X[0], MAN_Y + 0.05, 1.25)
			person(S, H_WHEEL.x, H_WHEEL.y, N, LOOK_OPS, p_reach(H_WHEEL.x, H_WHEEL.y, N, c + Vector3(-cos(t) * 0.055, 0.0, -sin(t) * 0.22), c + Vector3(cos(t) * 0.055, 0.0, sin(t) * 0.22), 0.0, 0.8))},
		{"id": "check", "w": 1.2, "f": func(u): person(S, H_WHEEL.x, H_WHEEL.y, N, LOOK_OPS, p_reach(H_WHEEL.x, H_WHEEL.y, N, Vector3(H_WHEEL.x - 0.12, H_WHEEL.y, 0.95), Vector3(MAN_X[0] + 0.03, MAN_Y + 0.08, 1.7 + 0.05 * sin(TAU * 3.0 * u)), 0.0, 0.5))},
		{"id": "back", "walk": [H_WHEEL, d]},
	]


static func heat_state() -> Dictionary:
	if not posted(2):
		return {"turn": 0.3, "val": 0.5}
	var st := s_heat([])
	var v := ss(0.15, 0.95, at_step(st, "wheel"))
	return {"turn": TAU * 1.5 * ss(0.1, 0.9, at_step(st, "wheel")), "val": 0.25 + 0.5 * v * (1.0 - ss(0.0, 1.0, at_step(st, "back")))}


static func engineers(S: Array) -> void:
	if BSTAGE < 4 or LSTATE == "nocrew":
		return
	var loops := [func(Sx): route(Sx, LOOK_AIR, s_air(Sx), WPH * WS, WS), func(Sx): route(Sx, LOOK_TECH, s_oxy(Sx), WPH * WS, WS), func(Sx): route(Sx, LOOK_OPS, s_heat(Sx), WPH * WS, WS)]
	var stand_by := [
		func(Sx): person(Sx, A_SLOT.x, 3.45, PI * 0.25, LOOK_AIR, p_hands(2.7, -1.1, 3.2, 2.7, 1.0, 3.4, 0.0, 0.1, "tablet")),
		func(Sx):
			person(Sx, O_FILL.x, 10.2, PI * 0.5, LOOK_TECH, {})
			truck(Sx, O_FILL.x - 0.4, 10.0, false, true),
		func(Sx): person(Sx, H_DESK.x, H_DESK.y, N, LOOK_OPS, p_reach(H_DESK.x, H_DESK.y, N, Vector3(H_DESK.x - 0.1, H_DESK.y - 0.15, 1.02), Vector3(H_DESK.x + 0.06, H_DESK.y - 0.15, 1.02), 0.0, 0.5))]
	if GAME:
		game_crew(S, loops, stand_by)
		return
	match LSTATE:
		"work":
			for l in loops:
				(l as Callable).call(S)
		"idle":
			for l in stand_by:
				(l as Callable).call(S)
		"power":   # one checks the bottle gauge by torch, one works the manifold by hand, one at the dead board
			torch(S, Vector3(12.28, 9.9, 1.35), Vector3(12.1, 9.72, 2.0), 3.6, func(Sx): person(Sx, 12.2, 10.0, N, LOOK_TECH, p_hands(2.6, -1.0, 4.4, 3.0, 1.0, 5.0, 0.0, 0.3)))
			torch(S, Vector3(8.22, 12.05, 1.95), Vector3(8.2, 11.95, 0.05), 5.0, func(Sx): person(Sx, H_WHEEL.x, H_WHEEL.y, N, LOOK_OPS, p_reach(H_WHEEL.x, H_WHEEL.y, N, Vector3(8.09, 11.8, 1.25), Vector3(8.21, 11.8, 1.25), 0.0, 0.8)))
			torch(S, Vector3(15.22, 3.72, 1.0), Vector3(15.35, 4.2, 0.05), 3.6, func(Sx): person(Sx, A_SLOT.x, 3.6, PI * 0.5, LOOK_AIR, p_hands(2.4, -1.4, 1.6, 0.9, 1.7, 7.4, 0.0, 0.0, "radio")))
		"damaged":
			person(S, 11.05, 10.75, -PI * 0.75, LOOK_TECH, p_hands(3.4, -1.2, 2.0, 3.6, 1.2, 2.4 + 0.5 * sin(TAU * PH * 4.0), 0.7, 0.8))
			person(S, 14.6, 11.0, PI * 0.5, LOOK_OPS, p_hands(3.4, -1.0, 2.6, 3.8, 0.8, 3.0, 0.1, 0.5))
			person(S, 15.4, 3.9, PI * 0.75, LOOK_AIR, p_hands(1.0, -3.0, 0.8, 0.9, 1.7, 7.4, 0.0, 0.0, "radio"))


# ------------------------------------------------------------------ the hall
static func _hall_life(S: Array) -> void:
	wall_services(S, [[5, 7]], [[7, 9]], false)
	site(S, [[7.0, 11.75, 1.0, 2.5], [13.7, 19.5, 1.0, 2.9], [6.45, 11.2, 7.65, 10.25], [11.8, 15.2, 7.6, 9.7], [17.0, 19.7, 7.8, 9.1], [12.0, 15.2, 11.4, 12.4], [15.85, 19.05, 11.4, 12.4], [7.7, 11.1, 11.5, 11.9], [4.3, 7.3, 11.2, 11.5]])
	pads(S, [A_SLOT + Vector2(0, 0.2), O_RACK + Vector2(0, 0.12), O_FILL + Vector2(0, 0.12), H_WHEEL + Vector2(0, 0.05), H_DESK, A_WASH], Color8(64, 74, 80))
	var ai := air_state()
	var ox := oxy_state()
	var he := heat_state()
	var full: float = {"work": 0.8, "idle": 1.0, "power": 0.45, "nocrew": 0.6, "damaged": 0.35}.get(LSTATE, 0.8)
	var heat: float = {"work": 0.72, "idle": 1.0, "power": 0.4, "nocrew": 0.55, "damaged": 0.3}.get(LSTATE, 0.72)
	if STORE >= 0.0:
		full = STORE
		heat = STORE_W if STORE_W >= 0.0 else STORE
	for part in [["gas filters and headers", filters], ["air handler, supply main, panel washer", func(Sx): air_handler(Sx, ai.slot, ai.wash)], ["scrubbers, stripper, pumps, ducts", scrubbers],
			["oxygen skids", func(Sx):
				psa(Sx, 11.9, 7.65, 0)
				psa(Sx, 13.5, 7.65, 1)],
			["bottle bank", func(Sx): bottle_bank(Sx, full, ox.slot)], ["filling post", func(Sx): filler(Sx, ox.port, ox.press)],
			["hot water tanks", func(Sx):
				for t in TANKS:
					heat_tank(Sx, t.x, t.y, heat)],
			["heat pumps", func(Sx):
				for h in HP:
					heat_pump(Sx, h.x, h.y)],
			["heating manifold", func(Sx): manifold(Sx, he.turn, he.val)], ["control position", func(Sx):
				board(Sx)
				console(Sx, 6.75, 12.38)],
			["pipework", _mains], ["stores", _stores], ["Workers", engineers]]:
		REC_SRC = part[0]
		(part[1] as Callable).call(S)
	REC_SRC = ""
	beacons(S, BEAC)
	_state(S)
	_labels_life()


static func _mains(S: Array) -> void:
	# oxygen: skids to the filling post and the bank, then into the supply air
	pipe(S, [Vector3(12.25, 7.95, 3.5), Vector3(12.25, 9.2, 3.5), Vector3(12.25, 9.32, 2.3)], OXY, 0.09, true, 4)
	pipe(S, [Vector3(13.85, 7.95, 3.5), Vector3(13.85, 9.2, 3.5), Vector3(13.85, 9.32, 2.3)], OXY, 0.09, true, 4)
	pipe(S, [Vector3(15.1, 9.33, 2.3), Vector3(15.95, 9.33, 2.3), Vector3(16.0, 9.33, 2.1)], OXY, 0.08, true, 4)
	pipe(S, [Vector3(15.3, 9.33, 2.3), Vector3(15.3, 7.45, 2.3), Vector3(15.3, 7.45, 6.7), Vector3(15.3, 1.75, 6.7), Vector3(18.78, 1.75, 6.7), Vector3(18.78, 1.75, 4.4)], OXY, 0.09, true, 5)
	if BSTAGE >= 4:   # the nozzle on the fan box, clear of the heating pipes
		var noz := M.part(S, 1)
		cz(noz, 18.78, 1.75, 3.95, 4.03, 0.3, SS_D, 12)
		cz(noz, 18.78, 1.75, 4.03, 4.45, 0.2, OXY, 12, 0.12)
	stand(S, 15.3, 7.45, 6.5)
	# rock loop: cooled water down, slightly warm water up, along the back of the two skids
	for y in [11.6, 12.1, 12.6]:
		rock_loop(S, 19.45, y)
	pipe(S, [Vector3(19.45, 11.6, 0.55), Vector3(19.45, 13.1, 0.55)], COOL, 0.14, false)
	pipe(S, [Vector3(19.3, 12.6, 0.5), Vector3(19.3, 12.85, 0.5), Vector3(12.2, 12.85, 0.5), Vector3(12.2, 12.3, 0.8)], COOL, 0.13, true, 5)
	pipe(S, [Vector3(16.05, 12.85, 0.5), Vector3(16.05, 12.3, 0.8)], COOL, 0.13, false)
	# hot water: condensers to the tank heads, up the gap between the tanks
	pipe(S, [Vector3(14.2, 11.65, 2.35), Vector3(14.32, 11.3, 2.35), Vector3(14.32, 11.12, 0.55), Vector3(18.38, 11.12, 0.55), Vector3(18.38, 9.15, 0.55), Vector3(18.38, 8.85, 5.0), Vector3(18.0, 8.65, 5.0)], HOT, 0.14, true, 5)
	pipe(S, [Vector3(18.05, 11.65, 2.35), Vector3(18.38, 11.3, 2.35), Vector3(18.38, 11.12, 0.55)], HOT, 0.14, false)
	pipe(S, [Vector3(18.38, 8.85, 5.0), Vector3(18.75, 8.7, 5.0)], HOT, 0.14, false)
	# out of the tanks: over the aisle and the roof to the coil, and along the floor to the manifold
	pipe(S, [Vector3(17.65, 8.45, 5.95), Vector3(17.65, 8.45, 6.6), Vector3(18.3, 8.0, 6.6), Vector3(18.3, 2.5, 6.6), Vector3(18.3, 2.5, 4.6), Vector3(16.5, 2.5, 4.6), Vector3(16.5, 2.5, 3.3)], HOT, 0.13, true, 5)
	pipe(S, [Vector3(16.1, 2.62, 3.3), Vector3(16.1, 2.62, 5.0), Vector3(18.6, 2.62, 5.0), Vector3(18.6, 2.62, 6.2), Vector3(18.6, 7.55, 6.2), Vector3(18.38, 7.6, 6.2), Vector3(18.38, 7.6, 0.7), Vector3(18.0, 8.1, 0.7)], COOL, 0.13, true, 5)
	stand(S, 18.45, 7.3, 6.1)
	stand(S, 18.45, 4.95, 6.1)
	if BSTAGE >= 4:   # both floor pipes go into the wall of tank 1 through a flange
		var fl := M.part(S, 1, 0.1)
		for q in [[Vector2(17.24, 8.86), 0.9, 0.14], [Vector2(17.35, 8.95), 0.5, 0.12]]:
			var out := ((q[0] as Vector2) - TANKS[0]).normalized()
			var wall := TANKS[0] + out * (TR + 0.03) / 4.0
			cyh(fl, Vector3(wall.x, wall.y, q[1]), Vector3(wall.x + out.x * 0.035, wall.y + out.y * 0.035, q[1]), float(q[2]) + 0.16, STEEL_D, 12)
			cyh(fl, Vector3(wall.x, wall.y, q[1]), Vector3(wall.x + out.x * 0.05, wall.y + out.y * 0.05, q[1]), float(q[2]) + 0.08, SS.lightened(0.2), 12)
	pipe(S, [Vector3(17.27, 8.83, 0.9), Vector3(17.12, 8.98, 0.9), Vector3(17.0, 9.2, 0.35), Vector3(17.0, 10.72, 0.35), Vector3(11.25, 10.72, 0.35), Vector3(11.25, 11.65, 0.35), Vector3(11.25, 11.65, 2.0), Vector3(11.05, 11.65, 2.0)], HOT, 0.14, true, 5)
	pipe(S, [Vector3(11.05, 11.65, 0.6), Vector3(11.4, 11.65, 0.6), Vector3(11.4, 10.88, 0.35), Vector3(17.15, 10.88, 0.35), Vector3(17.15, 9.3, 0.35), Vector3(17.24, 9.12, 0.5), Vector3(17.36, 8.92, 0.5)], COOL, 0.12, true, 5)
	# the pumps in front of the manifold and the heating main to the riser along the front and the west wall
	pipe(S, [Vector3(9.55, 12.75, 1.55), Vector3(9.55, 12.75, 2.0), Vector3(9.55, 11.75, 2.0)], HOT, 0.1, false)
	pipe(S, [Vector3(10.65, 12.75, 1.55), Vector3(10.65, 12.75, 2.0), Vector3(10.65, 11.75, 2.0)], HOT, 0.1, false)
	pipe(S, [Vector3(9.8, 12.75, 0.75), Vector3(9.92, 12.75, 0.75), Vector3(9.92, 13.62, 0.4), Vector3(0.3, 13.62, 0.4), Vector3(0.3, 13.62, 3.9), Vector3(0.3, 8.75, 3.9), Vector3(-0.5, 8.75, 3.9)], HOT, 0.13, true, 5)
	pipe(S, [Vector3(-0.5, 8.6, 4.35), Vector3(0.45, 8.6, 4.35), Vector3(0.45, 13.45, 4.35), Vector3(0.45, 13.45, 0.35), Vector3(11.1, 13.45, 0.35), Vector3(11.1, 11.75, 0.35), Vector3(11.1, 11.68, 0.6)], COOL, 0.13, true, 5)


static func _stores(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# totes and drums of scrubbing liquid beside the spill kerb; oxygen candles in the corner for the last resort
	tote(S, 5.0, 10.35, AMINE)
	tote(S, 5.4, 10.35, AMINE)
	drum(S, 5.85, 10.4, Color8(40, 128, 118), 1.0, 0.4)
	mcc(S, 1.1, 2.9, 13.1, 2.1)
	bx(pt, 3.25, 4.0, 12.55, 13.1, 0.0, 0.12, PALLET)
	for k in 3:
		for i in 3:
			bx(pt, 3.28 + 0.24 * i, 3.49 + 0.24 * i, 12.6, 13.05, 0.14 + 0.42 * k, 0.52 + 0.42 * k, Color8(196, 96, 40))
			ln(pt, Vector3(3.31 + 0.24 * i, 13.052, 0.33 + 0.42 * k), Vector3(3.46 + 0.24 * i, 13.052, 0.33 + 0.42 * k), CWHITE, Vector3(0, 1, 0))
	# tool wall and parts bench between the filters and the air handler
	bx(pt, 9.4, 11.2, 3.55, 3.95, 0.82, 0.92, SS)
	for x in [9.43, 11.1]:
		bx(pt, x, x + 0.05, 3.6, 3.9, 0.0, 0.82, SS_D)
	bx(pt, 9.45, 11.15, 3.6, 3.9, 0.28, 0.34, SS_D)
	for i in 3:   # a filter drum opened on the bench, clean cartridges, a red tool box
		cz(pt, 9.75, 3.75, 0.92 + 0.02 * i, 1.1, 0.5 - 0.1 * i, [DRUMG, HAZ_K, Color8(80, 84, 88)][i], 14)
	bx(pt, 10.2, 10.5, 3.65, 3.82, 0.92, 1.18, RED)
	for i in 3:
		cz(pt, 10.68 + 0.17 * i, 3.75, 0.92, 1.3, 0.25, [CWHITE, FRESH, CWHITE][i], 10)
	for i in 4:
		cz(pt, 9.65 + 0.4 * i, 3.75, 0.34, 0.68, 0.42, DRUMG, 12)
	for k in 3:   # crate of new pleated panels by the air handler
		fpanel(M.part(S, 1), Vector3(18.05 + 0.02 * k, 4.42 + 0.07 * k, 0.6), 0.0)
	bx(pt, 17.88, 18.24, 4.36, 4.66, 0.0, 0.2, PALLET)
	bx(pt, 18.6, 19.5, 4.2, 4.7, 0.0, 0.16, PALLET)
	for i in 3:
		bx(pt, 18.63 + 0.29 * i, 18.9 + 0.29 * i, 4.23, 4.67, 0.16, 0.95, Color8(196, 168, 120).darkened(0.06 * (i % 2)))
		ln(pt, Vector3(18.67 + 0.29 * i, 4.672, 0.6), Vector3(18.86 + 0.29 * i, 4.672, 0.6), FRESH, Vector3(0, 1, 0))
	for e in [[10.98, 11.22, 0.62], [10.88, 10.98, 0.32], [11.22, 11.32, 0.32]]:   # steps over the floor pipe between control and heat pumps
		bx(pt, e[0], e[1], 12.2, 12.5, e[2] - 0.06, e[2], HIVIS)
		for yy in [12.21, 12.47]:
			bx(pt, e[0], e[0] + 0.02, yy, yy + 0.02, 0.0, e[2] - 0.06, STEEL_D)
			bx(pt, e[1] - 0.02, e[1], yy, yy + 0.02, 0.0, e[2] - 0.06, STEEL_D)
	rod(pt, Vector3(10.98, 12.2, 0.62), Vector3(10.98, 12.2, 1.6), 0.04, HIVIS)
	rod(pt, Vector3(11.22, 12.2, 0.62), Vector3(11.22, 12.2, 1.6), 0.04, HIVIS)
	rod(pt, Vector3(10.98, 12.2, 1.6), Vector3(11.22, 12.2, 1.6), 0.04, HIVIS)
	hand_fan(S, 11.75, 4.35)
	hand_fan(S, 12.45, 4.35)
	spare_fan(S, 17.0, 4.45)
	for i in 3:   # used panels and drums in yellow bags on a roll cage, waiting for the lift
		bx(pt, 8.72 + 0.22 * i, 8.9 + 0.22 * i, 4.2, 4.5, 0.22, 0.75 + 0.12 * (i % 2), Color8(236, 196, 40), Vector3(0.06, 0.05, 0.0))
		bx(pt, 8.76 + 0.22 * i, 8.86 + 0.22 * i, 4.3, 4.4, 0.75 + 0.12 * (i % 2), 0.95 + 0.12 * (i % 2), HAZ_K)
	bx(pt, 8.68, 9.38, 4.15, 4.55, 0.14, 0.2, SS_D)
	for d in [Vector2(8.68, 4.15), Vector2(9.35, 4.15), Vector2(8.68, 4.52), Vector2(9.35, 4.52)]:
		bx(pt, d.x, d.x + 0.03, d.y, d.y + 0.03, 0.0, 1.5, SS)
	for e in [[8.7, 4.165, 9.36, 4.165], [8.7, 4.165, 8.7, 4.53], [9.36, 4.165, 9.36, 4.53]]:
		for z in [0.6, 1.05, 1.48]:
			ln(pt, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), SS)
	shower(S, 6.15, 7.3)
	tray_run(S, 7.4, 13.0, 0.22, [8.0, 10.4])
	grate(S, 7.0, 11.0, 10.27, 10.4)
	grate(S, 11.9, 19.1, 13.15, 13.3)
	# hoses and the service pump of the heat floor
	pump(S, 13.3, 13.5, COOL, 0.75)
	pump(S, 15.0, 13.5, COOL, 0.75)
	if BSTAGE >= 4:
		pipe(S, [Vector3(13.72, 13.5, 0.7), Vector3(14.2, 13.5, 0.7), Vector3(14.2, 12.85, 0.5)], COOL, 0.1, false)
		pipe(S, [Vector3(15.42, 13.5, 0.7), Vector3(15.8, 13.5, 0.7), Vector3(15.8, 12.85, 0.5)], COOL, 0.1, false)


static func _state(S: Array) -> void:
	match LSTATE:
		"nocrew":
			empty_posts(S, POSTN)
		"idle":
			for t in TANKS:
				full_mark(t.x, t.y, TR, TH)
			BRIGHT.append([13.5, 9.5, 1.2, 74.0])
			SIGNS.append(func(Sx: Array) -> void:   # a cyan frame round the full bottle bank
				var g := M.part(Sx, 3)
				var c := Color8(80, 214, 255)
				for z in [2.5, 2.58, 2.66]:
					for e in [[11.68, 9.25, 15.22, 9.25], [15.22, 9.25, 15.22, 9.75], [15.22, 9.75, 11.68, 9.75], [11.68, 9.75, 11.68, 9.25]]:
						ln(g, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), c))
		"damaged":
			scorch(S, 14.0, 12.7, 4.5)
			scorch(S, 10.8, 9.6, 3.0)
			puddle(S, 9.8, 10.7, 1.6, 0.45, Color(0.2, 0.6, 0.52, 0.7))
			puddle(S, 14.9, 13.0, 1.4, 0.5)
			spray(S, 10.95, 9.95, 2.3, AMINE, 0.3, 0.8)
			spray(S, 14.6, 11.3, 2.5, Color8(150, 200, 230), 0.4, 0.9)
			fire(S, 13.7, 12.3, 1.8, 1.2, Rect2(11.4, 10.8, 8.5, 3.1))
			fire(S, 14.6, 12.4, 0.4, 0.9, Rect2(11.4, 10.8, 8.5, 3.1))
			smoke(S, 13.7, 12.2, 3.0)
			smoke(S, 10.5, 8.7, 6.0)


static func _labels_life() -> void:
	if BSTAGE < 4:
		return
	mark(1, 6.0, -0.2, 5.2, "AIR SHAFT FROM THE SURFACE, BLAST VALVE")
	mark(2, 9.4, 1.2, 5.0, "GAS FILTER STACKS (5)")
	mark(3, 14.15, 1.5, 4.0, "AIR HANDLER: MIXING BOX")
	mark(4, 15.2, 2.5, 4.0, "FILTER WALL - PANELS CHANGED BY HAND")
	mark(5, 16.3, 2.3, 4.0, "HOT COIL")
	mark(6, 18.6, 2.4, 4.9, "TWO SUPPLY FANS")
	mark(7, 10.0, 0.6, 6.1, "SUPPLY MAIN TO THE RISER (BLUE)")
	mark(8, 3.2, 8.25, 4.3, "STALE AIR FROM ALL FLOORS (OCHRE)")
	mark(9, 7.3, 8.75, 6.9, "SCRUBBER TOWERS (2)")
	mark(10, 10.45, 8.6, 7.2, "STRIPPER: CARBON DIOXIDE BOILED OUT")
	mark(11, 13.2, 8.0, 4.0, "OXYGEN SKIDS (2)")
	mark(12, 13.2, 9.7, 0.4, "BOTTLE RESERVE (28)")
	mark(13, 16.45, 9.5, 3.3, "FILLING POST")
	mark(14, 18.4, 8.5, 6.7, "HOT WATER TANKS (2) - THE HEAT RESERVE")
	mark(15, 13.4, 11.9, 3.6, "HEAT PUMP 1")
	mark(16, 17.2, 11.9, 3.6, "HEAT PUMP 2")
	mark(17, 19.45, 12.1, 2.0, "ROCK LOOPS (3)")
	mark(18, 9.6, 11.7, 3.7, "HEATING MANIFOLD, SIX CIRCUITS")
	mark(19, 5.3, 11.4, 4.0, "CONTROL BOARD: OXYGEN, CARBON DIOXIDE, WARMTH")
	mark(20, 3.6, 12.8, 2.0, "OXYGEN CANDLES, SWITCHGEAR")
