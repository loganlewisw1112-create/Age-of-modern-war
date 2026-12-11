extends SceneTree
## G13 slice 8 LOG-05-R: contact sheets for maglev terminal floor V6 (owner round 3, 2026-12-10). Proposals only.
##   godot --headless --path . -s tools/art/g13_maglev_v6_designs.gd [-- --out=<dir>] [--only=floor,lifts,bays,modules]
## Writes maglev_v6_floor.png, maglev_v6_lifts.png (+ maglev_v6_lift_vs_game.png raw cell for the comparison),
## maglev_v6_bays.png, maglev_v6_modules.png. Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const V6 = preload("res://tools/art/g13_maglev_v6.gd")


static func state() -> Dictionary:
	var b2 := V6.bay_f(1)
	return {"t1": {"cars": V6.SERVICE, "head": V6.HEAD, "a": {"lift": 0.0},
			"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": 0.0, "gone": [0, 1, 2, 3, 4]},
				"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "both": true, "no_trays": true, "chains": 0.0}, "air_w": {"craft": false}}},
		"t2": {"cars": ["troop", "mag", "air_w"], "head": 116.0, "a": {"lift": 1.0, "run": 1.0}},
		"sw1": {"out": [[4.4, true, 0.0], [4.4, false, 0.0]], "in": [[-1.2, true], [-4.4, true]]},
		"dock1o": [[b2.x + 3.0, "ammo"], [b2.x + 6.0, "belt"], [b2.x + 10.0, "nose_s"], [b2.x + 14.0, "ammo"]],
		"dock1i": [[b2.x + 4.0, "ammo"], [b2.x + 8.0, "cm"]], "dock_run": 0.3,
		"amrs": [[b2.x + 5.0, 14.0, PI * 0.5, "ammo"], [b2.x + 12.0, 9.0, PI, "belt"], [52.0, 3.0, -PI * 0.5, "nose_s"], [66.0, 5.0, -PI * 0.5, "ammo"]],
		"bridge": [[8.0, "ammo"], [20.0, "belt"], [34.0, "ammo"], [47.0, "cm"]],
		"rtg1": [V6.bay_c(4), V6.ORW, 4.5, true], "carts": [[V6.bay_c(4) - 14.0, V6.ORW, 0.0, false], [100.5, 6.0, PI * 0.5, true]],
		"troop_doors": 1.0,
		"road": [[60.0, V6.RC - 2.5, PI], [80.0, V6.RC + 2.5, 0.0], [40.0, V6.ORW + 2.5, 0.0]],
		"tl": {"load": [[5.0, 7.0, PI], [5.0, 16.0, PI]]}, "ml": {"carts": [[8.0, 8.0, 0.0, true]]},
		"people": [[V6.bay_c(3) - 4.2, V6.A1 + 2.6, 0.0, 1.0, "walk_1"], [V6.bay_c(3) + 4.4, V6.A1 + 3.4, 1.0, 0.0, "walk_3"]],
		"wr_ph": 0.45, "store_ph": 0.3, "hangar": {"deck": 0.0}, "heavy": {}}


func _init() -> void:
	var dir := "res://docs/g13/contact"
	var only := ["floor", "lifts", "bays", "modules"]
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			dir = String(x).substr(6)
		elif String(x).begins_with("--only="):
			only = Array(String(x).substr(7).split(","))
	var st := state()
	if only.has("floor"):
		var fl := L.render(func(S, T): V6.floor_v6(S, T, st), 0.0, 3700, 2300, Vector2(1800, 900), 300)
		L.sheet([{"img": fl.img, "pivot": fl.pivot, "label": "MAGLEV TERMINAL FLOOR V6 - 120 X 80 M (30 X 20 TILES) - TRACKS OFF THE WALLS - DOUBLE-SIDED BAYS - GANTRY CRANES",
			"sub": "LIFT END: MAIN LIFT (FIXED) + TERMINAL LIFT + PERSONNEL LIFT - BAYS: VEHICLE SWAP - SUPPLY CROSS-DOCK - FUEL+BULK - TROOPS - CRANE - WEST WALL: WEAPONS LIFT ROOM - HIGH-BAY STORE - AIR TRANSFER HANGAR - HEAVY LAUNCH TUBE",
			"figure": true}], 1, 1, "G13 UNDERSTRIKE MAGLEV - TERMINAL FLOOR V6 (PROPOSAL)", dir.path_join("maglev_v6_floor.png"), {"grid": true})
	if only.has("lifts"):
		var cells: Array = []
		var r1 := L.render(func(S, T): V6.bunker_lift(S, T, 0.0, 16.0, 0.0, 16.0, 0.0, {"slab": true}), 0.0, 700, 520, Vector2(330, 140), 310)
		r1.img.save_png(dir.path_join("maglev_v6_lift_vs_game.png"))
		cells.append({"img": r1.img, "pivot": r1.pivot, "label": "MAIN LIFT 16 X 16 M IN THE BUNKER DESIGN (MESH)", "sub": "COMPARE: THE GAME'S LIFT_PIT + LIFT_CABIN + LIFT_RIM SPRITES", "figure": true})
		var r2 := L.render(func(S, T): V6.bunker_lift(S, T, 0.0, 16.0, 0.0, 24.0, 0.0, {"load": [[5.0, 7.0, PI], [5.0, 16.0, PI]], "carts": [], "slab": true}), 0.0, 900, 620, Vector2(470, 150), 311)
		cells.append({"img": r2.img, "pivot": r2.pivot, "label": "TERMINAL LIFT 16 X 24 M - SAME DESIGN - TWO HEAVY VEHICLES", "sub": "OPEN PIT - DIAMOND-PLATE CABIN RAILED ON ITS FAR SIDES - PEDESTAL - FOUR CORNER BOLLARDS", "figure": true})
		var r3 := L.render(func(S, T): V6.bunker_lift(S, T, 0.0, 16.0, 0.0, 24.0, 0.0, {"carts": [[8.0, 12.0, 0.0, true]], "slab": true}), 0.0, 900, 620, Vector2(470, 150), 312)
		cells.append({"img": r3.img, "pivot": r3.pivot, "label": "TERMINAL LIFT - A WINGS-OFF WYVERN ON THE AIR FLOORS' AIRFRAME CART", "sub": "THE CART IS THE WYVERN FLOOR'S OWN (G13_FLOOR_WYVERN.GD CART)", "figure": true})
		var r4 := L.render(func(S, T): V6.weapons_room(S, M.sub(T, Vector3(-30.0, 30.0, 0)), 0.45), -0.42, 1300, 860, Vector2(560, 470), 313)
		cells.append({"img": r4.img, "pivot": r4.pivot, "label": "WEAPONS LIFT ROOM - THE EXISTING WYVERN-FLOOR WEAPONS LIFT, DRAWN AS IS", "sub": "SERVES EVERY FLOOR: DOWN THROUGH THE FLOOR HATCH TO THE MAGAZINES - UP THROUGH THE ROOF HATCH TO THE FLOORS ABOVE", "figure": true})
		L.sheet(cells, 2, 2, "G13 MAGLEV V6 - LIFTS IN THE BUNKER'S OWN DESIGNS (PROPOSAL)", dir.path_join("maglev_v6_lifts.png"), {"grid": true})
	if only.has("bays") or only.has("modules"):
		var stb := state()
		stb["mods"] = ["weapons", "store", "hangar"]
		var cells2: Array = []
		var views := [["bays", V6.bay_c(0), "B1 VEHICLE SWAP BAY - DOUBLE-SIDED", "OUTBOUND TRAYS SLIDE OUT TO THE ISLAND WHILE PRE-STAGED TRAYS SLIDE IN FROM THE WEST STRIP - ONE MOVE"],
			["bays", V6.bay_c(1), "B2 SUPPLY CROSS-DOCK - DOUBLE-SIDED", "INBOUND PALLETS ROLL OUT WEST TO THE AMR CARTS - OUTBOUND ROLL IN FROM THE ISLAND - CONVEYOR BRIDGE OVER BOTH TRACKS"],
			["bays", V6.bay_c(4), "B5 CRANE BAY - RUBBER-TYRED GANTRY CRANE", "LIFTS THE WINGS-OFF WYVERN OFF ITS CAR ONTO AN AIRFRAME CART ON THE WEST ROAD - TO THE HANGAR"]]
		for v in views:
			if only.has(String(v[0])):
				var fc: float = v[1]
				var rc := 20.0 if String(v[2]).begins_with("B1") else 14.0
				var rr := L.render(func(S, T): V6.floor_v6(S, M.sub(T, Vector3(-fc, -rc, 0)), stb), -0.42, 980, 620, Vector2(480, 330), 320)
				cells2.append({"img": rr.img, "pivot": rr.pivot, "label": v[2], "sub": v[3], "figure": true})
		if only.has("bays"):
			L.sheet(cells2, 1, cells2.size(), "G13 MAGLEV V6 - THE BAYS (PROPOSAL - SOLDIER FOR SCALE)", dir.path_join("maglev_v6_bays.png"), {"grid": true})
		if only.has("modules"):
			var cells3: Array = []
			var ms := [[func(S, T): V6.hangar_module(S, M.sub(T, Vector3(-118.0, 22.0, 0)), {}), "AIR TRANSFER HANGAR (UNLOCKABLE MODULE)", "STALLS - RE-WING STATION - SIDE TUNNEL - FORWARD LAUNCH TUBE"],
				[func(S, T): V6.heavy_module(S, M.sub(T, Vector3(-118.0, 74.0, 0)), {}), "HEAVY LAUNCH TUBE (UNLOCKABLE MODULE) - THE ANVIL ON THE PAD", "30 X 22 M TUBE - HEAVY LIFT PAD - BLAST VENTS - SERPENT LINE PORTAL FOR LATER"],
				[func(S, T): V6.store_module(S, M.sub(T, Vector3(-77.0, 20.0, 0)), 0.3), "HIGH-BAY STORE (UNLOCKABLE MODULE)", "3 RACK BLOCKS - 2 STACKER CRANES - IN/OUT-FEED CONVEYORS AT THE DOOR"]]
			for m in ms:
				var rr := L.render(m[0], -0.42, 1400, 900, Vector2(640, 470), 330)
				cells3.append({"img": rr.img, "pivot": rr.pivot, "label": m[1], "sub": m[2], "figure": true})
			L.sheet(cells3, 1, 3, "G13 MAGLEV V6 - THE WEST-WALL MODULES (PROPOSAL)", dir.path_join("maglev_v6_modules.png"), {"grid": true})
	print("G13_MAGLEV_V6_DESIGNS ok")
	quit()
