extends SceneTree
## G13 slice 8 LOG-05-R: contact sheets for the maglev terminal floor (owner decision 7, 2026-12-10).
## Design proposals for the owner's review only: nothing is written under assets/ and no definitions change.
##   godot --headless --path . -s tools/art/g13_maglev_station_designs.gd [-- --out=<dir>]
## Writes:
##   maglev_station_parts.png  platform with screen doors, bending switch (straight / thrown), transfer table,
##                             vehicle dock + freight lift, concourse; soldier for scale
##   maglev_terminal_floor.png the whole terminal floor v5 (100 x 56 m, 25 x 14 tiles: owner's exception, 2026-12-10)
##   maglev_lift_connections.png the lift core and the weapons lift room close up
## Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const TM = preload("res://tools/art/g13_maglev_terminal.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")


## Floor v5 in service: train 1 on A1 at every bay at once, train 2 on A2 arriving, both lifts in use, the ammo lines
## running.
static func floor_state() -> Dictionary:
	return {"t1": {"cars": TM.SERVICE, "head": TM.HEAD, "a": {"lift": 0.0},
			"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": 1.0, "gone": [0, 1, 2], "moving": [[3, 1.4]]},
				"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "slide": 1.0, "pside": 1.0, "trays": [[true, 0.0], [false, 0.0]], "chains": 0.0}}},
		"t2": {"cars": ["troop", "mag", "air_w"], "head": 96.0, "a": {"lift": 1.0, "run": 1.0}},
		"troop_doors": 1.0, "dock_run": 0.3, "dock_moving": [[TM.BAY_S + 2.6, 2.3, 1], [TM.BAY_S + 7.8, 3.6, 2]],
		"gang": 1.0, "swing": 1.0, "drop": 1.0, "earth": true, "flow": 0.3,
		"people": [[TM.BAY_T - 4.2, TM.A1 + 2.6, 0.0, 1.0, "walk_1"], [TM.BAY_T - 3.8, TM.A1 + 3.6, 0.0, 1.0, "walk_4"],
			[TM.BAY_T + 4.4, TM.A1 + 2.8, -1.0, 0.0, "walk_2"], [22.0, 9.0, -1.0, 0.0, "walk_5"], [21.0, 26.5, -1.0, 0.3, "walk_3"]],
		"road_vehicles": [[40.0, TM.RC - 2.5, PI], [56.0, TM.RC + 2.5, 0.0], [28.0, TM.RC - 2.5, PI]],
		"crew": [[96.0, TM.A1 + G.TW + 8.0, 0.0, 1.0, "idle"]],
		"ml_plat": 0.0, "ml_doors": 1.0, "ml_load": [[8.0, 4.5, 0.0], [8.0, 11.5, 0.0]], "fr_plat": -3.0,
		"ammo_a2": [4.0, 9.0, 14.0, [22.0, "nose_s"], 27.0, [33.0, "belt"]], "ammo_a1": [3.0, 9.0, 16.0], "ammo_run": 0.3,
		"wr_door": 1.0, "cage_z": 0.0, "cage_load": 2}


## The lift connections close up: the lift core at the head of the island, and the weapons lift room behind its door.
func _lift_sheet(dir: String) -> void:
	var cells: Array = []
	var st := floor_state()
	st.erase("t1")
	st.erase("t2")
	st["ml_plat"] = 0.0
	st["fr_plat"] = 0.0
	st["fr_load"] = [[6.5, 3.3, PI]]
	st["pl_door"] = 1.0
	st["ml_people"] = [[13.0, 6.0, "idle"], [13.0, 10.0, "idle"]]
	var lc := L.render(func(S, T):
		TM.floor_v5(S, M.sub(T, Vector3(-12.0, -14.0, 0)), st), -0.42, 1500, 900, Vector2(700, 380), 200)
	cells.append({"img": lc.img, "pivot": lc.pivot, "label": "LIFT CORE - MAIN UNDERSTRIKE LIFT (16 X 16 M) + TERMINAL FREIGHT LIFT + PERSONNEL LIFT",
		"sub": "ONE PLAZA AT THE HEAD OF THE ISLAND - ROAD OUTBOUND LANE RUNS STRAIGHT INTO THE MAIN LIFT DOORS - TROOP BAY NEXT DOOR", "figure": true})
	var st2 := floor_state()
	st2.erase("t1")
	st2.erase("t2")
	st2["cage_z"] = -4.0
	st2["spent"] = 0
	var wc := L.render(func(S, T):
		TM.floor_v5(S, M.sub(T, Vector3(-100.0, -24.0, 0)), st2), -0.42, 1500, 900, Vector2(620, 380), 201)
	cells.append({"img": wc.img, "pivot": wc.pivot, "label": "WEAPONS LIFT ROOM - BEHIND ITS BLAST DOOR IN THE FAR END WALL",
		"sub": "AMMO CONVEYOR FROM BOTH SUPPLY BAYS - LINEAR-MOTOR LIFT IN ITS OWN SHAFT TO THE DEEP STORES LOADING STATION - SPENT RACKS COME BACK UP", "figure": true})
	L.sheet(cells, 1, 2, "G13 UNDERSTRIKE MAGLEV - HOW THE TERMINAL CONNECTS TO THE LIFTS (PROPOSAL)", dir.path_join("maglev_lift_connections.png"), {"grid": true})


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			dir = String(x).substr(6)
	var cells: Array = []
	# 1 platform with a train hovering and the screen doors open
	cells.append(_cell(func(S, T):
		G.train(S, T, ["troop"], 19.0, {"lift": 1.0}, -22.0, 22.0, {"beam": true})
		ST.platform(S, T, -21.0, 21.0, -G.TW, -G.TW - 5.0, {"doors": 1.0, "door_f": [-14.52, -5.92], "sign": 6.0}),
		-0.42, 1100, 620, Vector2(560, 330), "PLATFORM - SCREEN DOORS OPEN AT THE CAR DOORS", "FLOOR = BODY FLOOR HEIGHT 1.25 M - STEP-FREE"))
	# 2-3 bending switch straight and thrown
	cells.append(_cell(func(S, T): ST.switch_chamber(S, M.sub(T, Vector3(-18, -2.8, 0)), 0.0),
		-0.3, 1400, 720, Vector2(640, 360), "SWITCH CHAMBER IN THE LINK - SET FOR TRACK A", "OUTSIDE THE FLOOR - STEEL BEAM ON 6 SPANS (36 M) - DRIVES ON EVERY 2ND SUPPORT"))
	cells.append(_cell(func(S, T): ST.switch_chamber(S, M.sub(T, Vector3(-18, -2.8, 0)), 1.0),
		-0.3, 1400, 720, Vector2(640, 360), "SWITCH CHAMBER - THROWN TO TRACK B", "BEAM BENT INTO AN S - LOCKING PIN DOWN - SIGNAL GREEN"))
	# 4 transfer table mid-traverse with a carrier on it
	cells.append(_cell(func(S, T): ST.transfer_table(S, M.sub(T, Vector3(0, -5.6, 0)), 0.55, 3, {"car": "vehc", "lift": 0.0, "clamp": 0.0, "exits": 4.0}),
		-0.3, 1000, 640, Vector2(520, 300), "TRANSFER TABLE - CARRIER MID-TRAVERSE", "22 M DECK ROLLS ACROSS 3 TRACKS - SPLITS AND BUILDS TRAINS"))
	# 5 dock + freight lift with the carrier's ramp down and an APC on the lift
	cells.append(_cell(func(S, T):
		G.guideway(S, T, -19.6, 0.0, {"beam": true})
		G.build("vehc", S, M.sub(T, Vector3(-9.6, 0, 0)), {"lift": 0.0, "ramp": 1.0})
		ST.vehicle_dock(S, T, 0.0, 0.0)
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(11.5, 0, G.DECK)), {})
		M.merge(S, S2, 2.0, 0.0, 90),
		-0.42, 1100, 620, Vector2(560, 330), "VEHICLE DOCK + FREIGHT LIFT", "END RAMP DOWN - APC DRIVES ONTO THE 13 X 6.6 M LIFT"))
	# 6 concourse
	cells.append(_cell(func(S, T):
		ST.concourse(S, T, -14.0, 14.0, -7.6, 0.0)
		ST.platform(S, T, -14.0, 14.0, 4.5, 0.0, {"doors": 0.0, "canopy": false}),
		-0.42, 900, 520, Vector2(450, 260), "TROOP AND EVACUATION CONCOURSE", "GATE LINE - 3 PAINTED MUSTER BAYS - DEPARTURES BOARD"))
	L.sheet(cells, 2, 2, "G13 UNDERSTRIKE MAGLEV - TERMINAL FLOOR PARTS (PROPOSAL - SOLDIER FOR SCALE)",
		dir.path_join("maglev_station_parts.png"), {"grid": true})
	var st := floor_state()
	var fl := L.render(func(S, T): TM.floor_v5(S, T, st), 0.0, 1800, 1150, Vector2(820, 250), 120)
	L.sheet([{"img": fl.img, "pivot": fl.pivot, "label": "MAGLEV TERMINAL FLOOR V5 - 100 X 56 M (25 X 14 TILES) - LIFT CORE AT THE HEAD - TWO-WAY ROADS",
		"sub": "MAIN UNDERSTRIKE LIFT (FIXED TILES 1-4) + TERMINAL FREIGHT LIFT + PERSONNEL LIFT ON ONE PLAZA - BAYS: TROOPS - FUEL+BULK - SUPPLIES - VEHICLES - WEAPONS LIFT ROOM BEHIND THE FAR WALL",
		"figure": true}], 1, 1, "G13 UNDERSTRIKE MAGLEV - THE TERMINAL FLOOR (PROPOSAL V5)", dir.path_join("maglev_terminal_floor.png"), {"grid": true})
	_lift_sheet(dir)
	# loading in depth: one close-up per bay, mid-operation
	var lc: Array = []
	lc.append(_cell(func(S, T): TM.troop_scene(S, T, {"doors": 1.0, "people": [[-4.2, 2.3, 0.0, 1.0, "walk_1"], [-4.0, 3.4, 0.0, 1.0, "walk_4"],
		[-3.0, 5.0, 1.0, 0.3, "walk_2"], [4.4, 2.5, 0.0, 1.0, "walk_3"], [4.6, 3.8, 0.3, 1.0, "walk_0"], [6.5, 5.6, 1.0, 0.0, "walk_5"]]}),
		-0.42, 1000, 600, Vector2(440, 300), "TROOP BAY - PLUG DOORS + SCREEN DOORS OPEN - GAP FILLERS OUT",
		"SCREEN DOORS IN LINE WITH THE CAR DOORS - WALKWAY TO THE CROSSING AND THE PERSONNEL LIFT"))
	lc.append(_cell(func(S, T): TM.supply_scene(S, T, {"shutters": 1.0, "gone": [0, 1, 2, 3, 4], "moving": [[5, 1.2]], "dock_run": 0.4,
		"dock_moving": [[-1.6, 0.9, 1], [1.3, 2.6, 2], [7.8, 4.1, 3]], "movers": [[-6.0, 11.0, PI, 0], [3.0, 12.6, 0.0, -1]]}),
		-0.42, 1000, 640, Vector2(440, 320), "SUPPLY BAY - ROLLER FLOOR PUSHES PALLET ROWS ONTO THE DOCK CONVEYOR",
		"SPURS TO THE RACKING - PALLET MOVERS TO THE ROAD AND THE FREIGHT LIFT - NO CONTAINERS"))
	lc.append(_cell(func(S, T): TM.bulk_scene(S, T, {"hatches": 0.0, "gates": 1.0, "flow": 0.35, "pit_run": 0.2}),
		-0.42, 1000, 640, Vector2(440, 330), "BULK BAY - BOTTOM GATES OPEN OVER THE PIT GRATES",
		"ORE DROPS TO THE PIT BELT - BUCKET ELEVATOR LIFTS IT INTO THE STORAGE CHUTE"))
	lc.append(_cell(func(S, T): TM.fuel_scene(S, T, {"gang": 1.0, "swing": 1.0, "drop": 1.0, "earth": true, "flow": 0.25, "dome": 1.0,
		"crew": [[-0.5, 3.9, 0.0, -1.0, "idle", G.DECK + 3.4]]}), -0.42, 900, 600, Vector2(440, 360), "FUEL / WATER BAY - TOP LOADING",
		"GANGWAY DOWN - ARM + DROP TUBE IN THE DOME - EARTH CLAMP ON (GREEN) - PUMP RUNNING"))
	lc.append(_cell(func(S, T): TM.vehicle_scene(S, T, {"plates": 1.0, "slide": 1.0, "slides": [0.0, 1.0], "chains": 0.0, "trays": [[false, 0.0], [true, 6.0]],
		"road_vehicles": [[-12.0, G.TW + 7.95, PI]], "crew": [[-10.5, G.TW + 5.4, 1.0, 0.0, "idle"]]}),
		-0.42, 1100, 640, Vector2(520, 330), "VEHICLE BAY - FIRST APC ON THE ROAD - ITS TRAY BACK ABOARD - SECOND APC DRIVING OFF",
		"VEHICLES FACE THE ROAD OUT - DRIVE STRAIGHT OFF - NO TURNING - LOADING IS THE SAME IN REVERSE"))
	L.sheet(lc, 2, 2, "G13 UNDERSTRIKE MAGLEV - LOADING AND UNLOADING, ONE BAY PER LOAD (PROPOSAL - SOLDIER FOR SCALE)",
		dir.path_join("maglev_loading.png"), {"grid": true})
	print("G13_MAGLEV_STATION_DESIGNS ok")
	quit()


func _cell(build: Callable, yaw: float, w: int, h: int, piv: Vector2, label: String, sub: String) -> Dictionary:
	var r := L.render(build, yaw, w, h, piv, 50)
	return {"img": r.img, "pivot": r.pivot, "label": label, "sub": sub, "figure": true}
