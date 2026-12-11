extends "res://tools/art/g13_floor_kit.gd"
## G13 LOG-05 MAGLEV TERMINAL FLOOR, detailed art (owner approved wireframe v7.1 on 2026-12-10).
## Drawn the way the bunker view draws every floor (the game's g11_bunker tiles, back walls, lift and stairs, 4 m tile,
## 18 px soldier), on a 48 x 29 tile hall. This floor pans (owner decision B), so it renders on a wide canvas.
## Layout numbers come from docs/g13/maglev/layout_v7.json (made by tools/art/g13_maglev_v7_wireframe.py).
## Machinery reuses the maglev kit (g13_maglev_v6.gd / _models / _station / _service) drawn on the floor kit's
## transform: v6 deck level (G.DECK + 0.16 m above the trough floor) = this floor's z 0.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=maglev --frames=0-47 --out=<abs dir>
const V6 = preload("res://tools/art/g13_maglev_v6.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")
const VEH = preload("res://tools/art/g12_roster_models_veh.gd")
const LIB = preload("res://tools/art/g12_lib.gd")

const LAYOUT := "res://docs/g13/maglev/layout_v7.json"
const DZ := 1.41                  # v6 deck (car floor) above the trough floor: this floor's z 0
const B0 := 30.0                  # first bay (layout bays.f[0][0])
const BSH := B0 - 25.4            # v6 bay helpers start at 25.4 m: shift them this far east
const A1 := 33.1
const A2 := 78.9
const BY := 110.4
const H1 := 22.5
const H2 := 89.5
const HEAD := 138.42 + BSH        # nose tip with every car centre on its bay centre
static var LAY: Dictionary = {}


static func lay() -> Dictionary:
	if LAY.is_empty():
		LAY = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	return LAY


static func item(id: String) -> Array:   # [f0, f1, r0, r1] metres
	for i in lay().items:
		if String(i.id) == id:
			return [float(i.f[0]), float(i.f[1]), float(i.r[0]), float(i.r[1])]
	push_error("no layout item " + id)
	return [0, 0, 0, 0]


static func tiles(r: Array) -> Array:
	return [float(r[0]) / 4.0, float(r[1]) / 4.0, float(r[2]) / 4.0, float(r[3]) / 4.0]


static func bay(i: int) -> Vector2:
	return Vector2(B0 + i * G.PITCH, B0 + (i + 1) * G.PITCH)


static func Td() -> Dictionary:   # v6 helpers: deck level -> z 0
	return M.sub(_T, Vector3(0, 0, -DZ))


# ================================================================== spec
static func spec() -> Dictionary:
	var trough := func(r: float) -> Array: return [-0.5, 48.0, (r - G.TW) / 4.0, (r + G.TW) / 4.0]
	var tubes: Array = []
	for q in [[A1, "A1"], [A2, "A2"], [BY, "BY"]]:
		tubes.append({"kind": "pit", "rect": trough.call(float(q[0])), "depth": DZ, "build": _guideway.bind(float(q[0])),
			"cross": _train.bind(String(q[1]))})
	for q in [[H1, "H1"], [H2, "H2"]]:
		tubes.append({"kind": "pit", "rect": [38.0, 47.5, (float(q[0]) - G.TW) / 4.0, (float(q[0]) + G.TW) / 4.0], "depth": DZ,
			"build": _siding.bind(float(q[0])), "cross": _train.bind(String(q[1]))})
	for nm in ["T1 transfer table", "T2 transfer table"]:
		tubes.append({"kind": "pit", "rect": tiles(item(nm)), "depth": DZ, "cross": _table.bind(nm)})
	for nm in ["W ramp N", "W ramp island", "W ramp S", "E ramp N", "E ramp island", "E ramp S"]:
		tubes.append({"kind": "pit", "rect": tiles(item(nm)), "depth": 6.5, "build": _ramp.bind(nm), "cross": _ramp_traffic.bind(nm)})
	tubes.append({"kind": "pit", "rect": tiles(item("terminal lift")), "depth": 6.0, "cross": _terminal_lift})
	# rooms behind the north wall, seen through their doors (laid-open views come with the module sheets)
	var wr := tiles(item("weapons lift room"))
	tubes.append({"kind": "room", "axis": "n", "rect": wr, "gate": [5, 7], "hd": 4.5, "build": _weapons_room})
	var sm := tiles(item("storage module"))
	tubes.append({"kind": "room", "axis": "n", "rect": [sm[0], (sm[0] + sm[1]) * 0.5, sm[2], 0.0], "gate": [12, 15], "hd": 6.0, "build": _stacker})
	tubes.append({"kind": "room", "axis": "n", "rect": [(sm[0] + sm[1]) * 0.5, sm[1], sm[2], 0.0], "gate": [17, 20], "hd": 6.0, "build": _highbay})
	var hg := tiles(item("air transfer hangar"))
	tubes.append({"kind": "room", "axis": "n", "rect": hg, "gate": [33, 37], "hd": 9.0, "build": _hangar})
	# link portals in the west wall: each track runs on into its link tunnel (the throat is out in the tunnel)
	for q in [[A1, [7, 10]], [A2, [19, 21]], [BY, [27, 29]]]:
		tubes.append({"kind": "room", "axis": "w", "rect": [-6.0, 0.0, float(q[1][0]), float(q[1][1])], "gate": q[1], "hd": 7.0,
			"build": _link.bind(float(q[0]))})
	return {
		"name": "LOG-05 MAGLEV TERMINAL FLOOR", "file": "floor_maglev", "frames": 48, "key": 10,
		"hall_tiles": [48, 29], "canvas_w": 3160, "canvas_h": 1760, "org": [1180, 420],
		"sub": "48 X 29 TILES (192 X 116 M) - THIS FLOOR PANS - 4 M TILE - SOLDIER 18 PX - WIREFRAME V7.1 APPROVED 2026-12-10",
		"paint": paint_segs(), "hall": _hall_build, "tubes": tubes,
		"closeups": [
			{"at": [9.0, 7.0, 2.0], "size": [700, 420], "frame": 10, "title": "B1 VEHICLE SWAP - DOUBLE-SIDED TRAYS BOTH TRACKS - B2 SUPPLY CROSS-DOCK - AMRS"},
			{"at": [28.5, 5.0, 5.0], "size": [700, 420], "frame": 12, "title": "B5 AIRCRAFT GANTRY OVER A1 - WINGS-OFF WYVERN TO AN AIR-FLOOR CART - PIVOT PAD - HANGAR DOOR"},
			{"at": [41.0, 12.0, 2.0], "size": [700, 420], "frame": 0, "title": "YARD - TRANSFER TABLES AND HOLDING SIDINGS - TERMINAL LIFT"},
			{"at": [21.0, 14.0, -2.0], "size": [700, 420], "frame": 20, "title": "UNDERPASS RAMPS 1:6 - VEHICLES GO UNDER EVERY TRACK - TRAINS NEVER WAIT"},
		],
		"strip_size": [760, 380],
		"strip": [
			{"frame": 4, "text": "THE SERVICE TRAIN STANDS IN ITS STOP ON A1 - EVERY CAR ON ITS BAY", "at": [18.0, 9.0, 2.0]},
			{"frame": 10, "text": "B1 - VEHICLES ROLL OFF ONTO THE TRAYS ON ONE SIDE WHILE THE NEXT ROLL ON FROM THE OTHER", "at": [9.0, 7.5, 1.5]},
			{"frame": 18, "text": "B4 - TROOPS LEAVE THROUGH THE SCREEN DOORS AND WALK THE ISLAND TO THE MAIN STAIRS", "at": [16.0, 10.5, 1.5]},
			{"frame": 12, "text": "B5 - THE GANTRY LIFTS THE WINGS-OFF AIRFRAME OFF ITS CAR AND SETS IT ON A CART", "at": [28.5, 5.0, 5.0]},
			{"frame": 24, "text": "THE CART TURNS ON THE PIVOT PAD AND RUNS INTO THE AIR TRANSFER HANGAR", "at": [34.5, 3.5, 3.0]},
			{"frame": 30, "text": "A THROUGH TRAIN RUNS NON-STOP ON THE BYPASS", "at": [28.0, 27.0, 2.0]},
			{"frame": 36, "text": "THE TRANSFER TABLE MOVES A CAR FROM A1 TO ITS HOLDING SIDING", "at": [40.0, 7.0, 2.0]},
			{"frame": 42, "text": "TRAFFIC GOES DOWN THE RAMPS AND UNDER THE TRACKS - BOTH WAYS, NON-STOP", "at": [21.0, 14.0, -2.0]},
		],
	}


# ================================================================== floor paint
static func paint_segs() -> Array:
	var p: Array = []
	var white := Color(0.92, 0.92, 0.88, 0.85)
	var yel := Color(0.95, 0.78, 0.2, 0.9)
	for s in lay().strips:
		var r0 := float(s.r[0]) / 4.0
		var r1 := float(s.r[1]) / 4.0
		match String(s.kind):
			"road":   # two-way lane: white edges, yellow dashed centre
				p += [[Vector2(0.2, r0 + 0.08), Vector2(47.8, r0 + 0.08), white], [Vector2(0.2, r1 - 0.08), Vector2(47.8, r1 - 0.08), white]]
				var rc := (r0 + r1) * 0.5
				var x := 0.4
				while x < 47.5:
					p.append([Vector2(x, rc), Vector2(x + 0.5, rc), yel])
					x += 1.0
			"zone":
				p += rect_segs(B0 / 4.0, r0 + 0.05, 123.0 / 4.0, r1 - 0.05, Color(0.95, 0.78, 0.2, 0.55), 0.4)
			"walk":
				p += [[Vector2(0.2, r0 + 0.05), Vector2(47.8, r0 + 0.05), Color(0.6, 0.75, 0.6, 0.6)]]
	for i in 6:   # bay boundaries across every zone
		var f := (B0 + i * G.PITCH) / 4.0
		for q in [[6.5, 10.05], [17.95, 21.5]]:
			p.append([Vector2(f, q[0]), Vector2(f, q[1]), yel])
	for c in lay().crossovers:   # crossovers over the ramp lines: hatched
		for q in [[11.5, 19.0], [53.0, 60.5], [93.0, 100.5]]:
			p += hatch_segs(float(c.f[0]) / 4.0, q[0] / 4.0, float(c.f[1]) / 4.0, q[1] / 4.0, Color(0.95, 0.95, 0.9, 0.45), 0.6)
	var pad := item("aircraft pivot pad")   # pivot pad circle
	var c2 := Vector2((pad[0] + pad[1]) / 8.0, (pad[2] + pad[3]) / 8.0)
	var rad: float = (pad[1] - pad[0]) / 8.0
	for k in 40:
		var a0 := TAU * k / 40.0
		var a1 := TAU * (k + 1) / 40.0
		p.append([c2 + Vector2(cos(a0), sin(a0)) * rad, c2 + Vector2(cos(a1), sin(a1)) * rad, Color(0.35, 0.85, 0.95, 0.9)])
	p += hatch_segs(105.0 / 4.0, 0.1, 124.0 / 4.0, 1.1, Color(0.95, 0.6, 0.15, 0.6), 0.4)   # gantry leg runways
	p += hatch_segs(105.0 / 4.0, 8.9, 124.0 / 4.0, 9.85, Color(0.95, 0.6, 0.15, 0.6), 0.4)
	return p


# ================================================================== troughs, trains, yard
static func _guideway(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, -0.0)), -2.0, 194.0, {"beam": true, "glow": 0.35})


static func _siding(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), 152.0, 190.0, {"beam": true})


## Trains: A1 a service train in its stop (air car at B5), A2 a vehicle and supply train, BY a through freight on the
## move, H1 one parked magazine car.
static func trains(ph: float) -> Dictionary:
	return {
		"A1": {"cars": V6.SERVICE, "head": HEAD, "a": {"lift": 0.0},
			"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": -1.0},
				"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "both": true, "no_trays": true}, "air_w": {"craft": false}}},
		"A2": {"cars": ["vehc", "supply", "tank", "troop", "vehc"], "head": HEAD, "a": {"lift": 0.0},
			"per": {"supply": {"shutters": 1.0, "shutter_side": 1.0}, "troop": {"doors": 1.0, "door_side": -1.0},
				"vehc": {"plates": 1.0, "both": true, "no_trays": true}}},
		"BY": {"cars": ["supply", "mag", "supply", "mag"], "head": lerpf(-20.0, 280.0, ph), "a": {"lift": 1.0, "run": 1.0}},
		"H1": {"cars": ["mag"], "head": 152.0 + G.PITCH + 0.6, "a": {"lift": 0.0}},
		"H2": {"cars": [], "head": 0.0, "a": {}},
	}


static func _train(S: Array, key: String) -> void:
	var t: Dictionary = trains(PH)[key]
	if (t.cars as Array).is_empty():
		return
	var r := {"A1": A1, "A2": A2, "BY": BY, "H1": H1, "H2": H2}[key] as float
	ST.train_between(S, M.sub(Td(), Vector3(0, r, 0)), t.cars, float(t.head), t.a, 0.0, 192.0, t.get("per", {}))


## Transfer table: a deck the size of one car slot that runs across on rails between a platform track and its siding.
static func _table(S: Array, nm: String) -> void:
	var r := item(nm)
	var pt := M.part(S, 0.2)
	var T0 := _T
	var lo: float = r[2] + 0.8
	var hi: float = r[3] - 0.8
	for e in [r[0] + 2.0, r[1] - 2.0]:   # the cross rails in the pit
		LIB.bx(pt, T0, e - 0.15, e + 0.15, lo, hi, -DZ, -DZ + 0.15, LIB.rp(STEEL_L))
	var tk := 0.5 - 0.5 * cos(TAU * PH)
	var at: float = lerpf(A1, H1, tk) if nm.begins_with("T1") else A2
	LIB.bx(pt, T0, r[0] + 0.3, r[1] - 0.3, at - 2.4, at + 2.4, -DZ + 0.15, -0.1, LIB.rp(Color8(70, 74, 76)))
	G._haz(pt, T0, Vector3(r[0] + 0.3, at + 2.41, -0.15), Vector3(r[1] - 0.3, at + 2.41, -0.15), 24, Vector3(0, 1, 0))
	if nm.begins_with("T1"):   # a magazine car rides the table across
		var S2: Array = []
		G.build("mag", S2, M.sub(Td(), Vector3((r[0] + r[1]) * 0.5, at, 0.0)), {"lift": 0.0})
		M.merge(S, S2, 1.0)
	mark(9 if nm.begins_with("T1") else 10, (r[0] + r[1]) / 8.0, at / 4.0, 1.0,
		"TRANSFER TABLE - MOVES ONE CAR SIDEWAYS BETWEEN THE PLATFORM TRACK AND ITS HOLDING SIDING - TRAINS ARE RE-ORDERED HERE")


# ================================================================== underpass ramps
static func _ramp(S: Array, _t: Dictionary, nm: String) -> void:
	var r := item(nm)
	var west := nm.begins_with("W")
	var pt := M.part(S, -0.2)
	var T0 := _T
	var top: float = r[1] if west else r[0]    # the end at floor level
	var low: float = r[0] if west else r[1]    # the end at the underpass, 6.5 m down
	LIB.bx(pt, T0, minf(top, low), maxf(top, low), r[2], r[3], -6.6, -6.5, LIB.rp(Color8(60, 62, 62)))
	M.dpoly(pt, T0, [Vector3(top, r[2], 0.0), Vector3(top, r[3], 0.0), Vector3(low, r[3], -6.5), Vector3(low, r[2], -6.5)],
		Color8(104, 108, 108), Vector3(0, 0, 1))
	for k in 9:   # lane arrows and edge lines down the slope
		var u := (k + 0.5) / 9.0
		var f := lerpf(top, low, u)
		M.dline(pt, T0, Vector3(f, (r[2] + r[3]) * 0.5, -6.5 * u + 0.02), Vector3(f + (0.8 if west else -0.8), (r[2] + r[3]) * 0.5, -6.5 * (u + 0.05) + 0.02),
			Color8(230, 200, 80), Vector3(0, 0, 1))
	for e in [r[2] + 0.25, r[3] - 0.25]:
		M.dline(pt, T0, Vector3(top, e, 0.02), Vector3(low, e, -6.48), Color8(230, 230, 220), Vector3(0, 0, 1))
	# the underpass mouth at the low end: a dark opening with a portal frame and lamps
	var mf: float = low + (0.05 if west else -0.05)
	M.dpoly(pt, T0, [Vector3(mf, r[2], -6.5), Vector3(mf, r[3], -6.5), Vector3(mf, r[3], -1.5), Vector3(mf, r[2], -1.5)], Color8(14, 16, 18), Vector3(1 if west else -1, 0, 0))
	LIB.bx(pt, T0, mf - 0.3, mf + 0.3, r[2], r[3], -1.6, -1.0, LIB.rp(YEL))
	for e in [r[2] + 0.6, r[3] - 0.6]:
		LIB.cylz(pt, T0, mf + (0.5 if west else -0.5), e, -1.9, -1.7, 0.15, LIB.rp(Color8(255, 230, 160)), 8)
	if nm == "W ramp N":
		mark(5, (r[0] + r[1]) / 8.0, (r[2] + r[3]) / 8.0, 0.5, "UNDERPASS RAMP 1:6 - 40 M - DOWN 6.5 M TO THE TUNNEL UNDER EVERY TRACK - TRAINS NEVER WAIT FOR TRAFFIC")


## APCs on the ramps (going down or coming up), drawn in the pit layer and clipped at the floor.
static func _ramp_traffic(S: Array, nm: String) -> void:
	var r := item(nm)
	var west := nm.begins_with("W")
	var top: float = r[1] if west else r[0]
	var low: float = r[0] if west else r[1]
	var pitch := atan2(6.5, 40.0)
	for i in 2:   # two vehicles per ramp, half a ramp apart: each moves half a ramp per loop, so the loop is seamless
		var u := (float(i) + PH) * 0.5
		var f := lerpf(top, low, u)
		var S2: Array = []
		VEH.apc(S2, M.sub(_T, Vector3(f, (r[2] + r[3]) * 0.5, -6.5 * u + 0.1), PI if west else 0.0, pitch if west else -pitch), {})
		M.merge(S, S2, 2.0)


# ================================================================== lifts
static func _terminal_lift(S: Array) -> void:
	var r := item("terminal lift")
	V6.bunker_lift(S, _T, r[0], r[1], r[2], r[3], 0.0, {"load": [[5.0, 7.0, PI], [5.0, 16.0, PI]], "slab": false})
	mark(8, (r[0] + r[1]) / 8.0, (r[2] + r[3]) / 8.0, 2.0, "TERMINAL LIFT 16 X 24 M - THE MAIN LIFT'S DESIGN - TWO HEAVY VEHICLES A TRIP - TO THE SURFACE")


# ================================================================== rooms behind the north wall (seen through doors)
static func _weapons_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0.0)
	var r := tiles(item("weapons lift room"))
	bx(pt, r[0], r[1], r[2], 0.0, -0.05, 0.0, Color8(84, 86, 84))
	lift_platform(S, 5.1, 6.9, -2.35, -0.15, 0.0)
	mark(11, 6.0, -1.2, 4.5, "WEAPONS LIFT ROOM 22 X 18 M - THE AIR WING'S SHARED WEAPONS LIFT RUNS DOWN TO HERE - FULL RACKS UP, SPENT RACKS DOWN")


static func _stacker(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0.0)
	bx(pt, 11.0, 16.25, -9.0, 0.0, -0.05, 0.0, Color8(84, 86, 84))
	for k in 3:
		rack(pt, 11.4, 16.0, -8.6 + k * 2.4, -7.2 + k * 2.4, 5.5, [Color8(92, 104, 70), Color8(120, 120, 110)], 3 + k)
	mark(12, 13.6, -2.0, 4.0, "STORAGE - VEHICLE STACKER - PARKED VEHICLES IN LIFT RACKS, BROUGHT TO THE DOOR ON DEMAND")


static func _highbay(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0.0)
	bx(pt, 16.25, 21.5, -9.0, 0.0, -0.05, 0.0, Color8(84, 86, 84))
	for k in 3:
		rack(pt, 16.6, 21.2, -8.6 + k * 2.4, -7.2 + k * 2.4, 6.0, [Color8(150, 120, 60), Color8(90, 110, 140), Color8(120, 60, 50)], 7 + k)
	mark(13, 18.6, -2.0, 4.0, "STORAGE - PALLET HIGH-BAY - SUPPLIES AND MUNITIONS FOR SHIPMENTS - SHUTTLES ON THE SHARED AISLE")


static func _hangar(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0.0)
	var r := tiles(item("air transfer hangar"))
	bx(pt, r[0], r[1], r[2], 0.0, -0.05, 0.0, Color8(80, 84, 86))
	var T0 := _T
	for k in 3:   # stalls with wings-off Wyverns on airframe carts
		V6.airframe_cart(S, T0, 134.0 - k * 9.0, -20.0, 0.0, PI * 0.5, true, 1.0)
		_T = T0
	mark(14, 35.0, -2.5, 6.0, "AIR TRANSFER HANGAR - STALLS - RE-WING STATION - SMALL LAUNCH TUBE INSIDE - SIDE TUNNEL TO THE AIR FLOORS")


static func _link(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -26.0, 0.0, {"beam": true, "glow": 0.2})


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var T0 := _T
	var Tb := M.sub(Td(), Vector3(BSH, 0, 0))   # v6 bay helpers, shifted onto this floor's bays
	# B1 vehicle swap, both tracks, double-sided
	V6.swap_bay(S, M.sub(Td(), Vector3(BSH, 0, 0)), A1, 1.0, {"out": [[4.4, true, 0.0], [4.4, false, 0.0]], "in": [[-1.2, true], [-4.4, true]]})
	V6.swap_bay(S, M.sub(Td(), Vector3(BSH, 0, 0)), A2, -1.0, {"out": [[-4.4, true, 0.0], [-4.4, true, 2.0]], "in": [[4.4, true], [4.4, false]]})
	# B2 supply cross-dock lines both sides of both tracks, pallets, AMRs
	var b2 := bay(1)
	for q in [[A1, -1.0, [[b2.x + 3.0, "ammo"], [b2.x + 6.0, "belt"], [b2.x + 10.0, "nose_s"]]], [A1, 1.0, [[b2.x + 4.0, "ammo"], [b2.x + 8.0, "cm"]]],
			[A2, 1.0, [[b2.x + 5.0, "ammo"], [b2.x + 12.0, "belt"]]], [A2, -1.0, [[b2.x + 3.0, "cm"]]]]:
		V6.dock_line(S, Td(), q[0], q[1], b2.x + 0.3, b2.y - 0.3, q[2], fposmod(PH * 3.0, 1.0))
	for m in [[b2.x + 6.0, 22.5, PI * 0.5, "ammo"], [b2.x + 13.0, 23.0, PI, "belt"], [26.0, 8.0, -PI * 0.5, "nose_s"], [b2.x + 9.0, 89.0, 0.0, "ammo"]]:
		V6.amr(S, T0, float(m[0]), float(m[1]), float(m[2]), String(m[3]))
		_T = T0
	# B3 fuel racks on the island side
	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A1, 0)), bay(2).x + G.PITCH * 0.5, 1.0, 1.0, 1.0, 1.0, true, fposmod(PH * 2.0, 1.0))
	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A2, 0)), bay(2).x + G.PITCH * 0.5, -1.0, 0.0, 0.0, 0.0, false, -1.0, true)
	# B4 troop platforms with screen doors on the island side
	var b4 := bay(3)
	var df := [b4.x + G.PITCH * 0.5 - 4.2, b4.x + G.PITCH * 0.5 + 4.4]
	ST.platform(S, M.sub(Td(), Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {"doors": 1.0, "door_f": df, "canopy": false})
	ST.platform(S, M.sub(Td(), Vector3(0, A2, 0)), b4.x + 0.3, b4.y - 0.3, -G.TW, -G.TW - 4.0, {"doors": 1.0, "door_f": df, "canopy": false})
	for k in 18:   # a file of troops from the A1 troop car doors to the main stairs, 5 m apart, one spacing per loop
		var fk := b4.x + G.PITCH * 0.5 - (float(k) + PH) * 5.0
		if fk > 12.5:
			SV.fig(S, Td(), Vector3(fk, 42.2 + (k % 2) * 0.9, DZ), Vector3(-1, 0, 0), "walk_%d" % ((k + int(PH * 48.0)) % 4))
	# B5: the aircraft gantry over A1 lifts a wings-off Wyvern onto an airframe cart on the bay lane
	var c5 := bay(4).x + G.PITCH * 0.5
	var lift := clampf(sin(PH * TAU) * 0.5 + 0.5, 0.0, 1.0)
	var tr := lerpf(A1, 22.5, lift)
	var zh := 5.5 + 1.5 * lift
	V6.rtg(S, _T, c5, 2.5, 37.5, 9.0, tr, zh,
		func(S2, Tl): G._wings_off(S2, M.sub(Tl, Vector3(0, 0, 0.0), PI), "ua01", 1.98, 2.0, 22))
	V6.airframe_cart(S, T0, c5, 22.5, 0.0, 0.0, false, 1.0)
	_T = T0
	mark(6, c5 / 4.0, 1.0, 11.0, "B5 AIRCRAFT GANTRY - RAIL-MOUNTED - 34 M SPAN - LIFTS A WINGS-OFF AIRFRAME OFF ITS CAR ONTO AN AIR-FLOOR CART")
	# a loaded cart turning on the pivot pad in front of the hangar door
	var pad := item("aircraft pivot pad")
	V6.airframe_cart(S, T0, (pad[0] + pad[1]) * 0.5, (pad[2] + pad[3]) * 0.5, 0.0, PI * 0.25 * (1.0 - cos(TAU * PH)), true, 1.0)
	_T = T0
	mark(7, (pad[0] + pad[1]) / 8.0, (pad[2] + pad[3]) / 8.0, 4.0, "PIVOT PAD 19 M - THE CART TURNS A STOWED WYVERN IN PLACE AND DRIVES INTO THE HANGAR")
	# traffic on the lanes (two-way)
	for ln in [[8.0, 20.0, 1.0, 0.0], [8.0, 20.0, -1.0, 0.3], [49.5, 24.0, 1.0, 0.6], [64.0, 24.0, -1.0, 0.2], [104.0, 24.0, 1.0, 0.5], [104.0, 24.0, -1.0, 0.8]]:
		var rr: float = float(ln[0]) - 1.6 * float(ln[2])
		for i in 4:   # four vehicles per lane direction, 48 m apart; each moves 48 m per loop (seamless)
			var f := fposmod((float(i) + PH + float(ln[3])) * 48.0, 192.0)
			if float(ln[2]) < 0.0:
				f = 192.0 - f
			if (ln[0] == 8.0 and f < 22.0) or (ln[0] == 64.0 and f > 168.0):
				continue   # main lift / terminal lift ends
			var S2: Array = []
			VEH.apc(S2, M.sub(_T, Vector3(f, rr, 0.0), 0.0 if float(ln[2]) > 0.0 else PI), {})
			M.merge(S, S2, 2.0)
	# labels
	mark(1, A1 / 4.0 * 0 + 2.0, A1 / 4.0, 1.5, "A1 PLATFORM TRACK - SERVICE TRAIN IN ITS STOP: AIR CAR AT B5, TROOPS AT B4, FUEL AT B3, SUPPLY AT B2, VEHICLES AT B1")
	mark(2, 2.0, A2 / 4.0, 1.5, "A2 PLATFORM TRACK - DOUBLE-SIDED BAYS - AIRCRAFT NEVER UNLOAD HERE (A2-B5 IS A SECOND VEHICLE SWAP)")
	mark(3, 30.0, BY / 4.0, 3.0, "BYPASS - THROUGH TRAINS RUN NON-STOP PAST THE STATION")
	mark(4, (bay(0).x + 9.3) / 4.0, 6.4, 1.2, "B1 VEHICLE SWAP - DOUBLE-SIDED: VEHICLES ROLL OFF ONE SIDE ONTO TRAYS WHILE THE NEXT ROLL ON FROM THE OTHER")
	mark(15, 1.5, 4.5, 3.0, "MAIN LIFT AND MAIN STAIRS - THE BUNKER'S OWN, AT THE SAME SPOT ON EVERY FLOOR")
	mark(16, bay(1).x / 4.0 + 2.0, 6.0, 1.2, "B2 SUPPLY CROSS-DOCK - PALLETS OUT ONE SIDE, IN THE OTHER - AMRS TO THE LIFTS, STORAGE AND THE WEAPONS LIFT")
	mark(17, bay(3).x / 4.0 + 2.0, 10.7, 1.2, "B4 TROOPS - SCREEN DOORS - SQUADS WALK THE ISLAND TO THE MAIN STAIRS")
	_T = T0
