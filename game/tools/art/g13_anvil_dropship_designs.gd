extends SceneTree
## ANVIL DROPSHIP design sheets for the owner's review (proposal, 2026-12-09). Nothing under assets/ is written and no
## definition changes. Same renderer, mesh kit, palette and sheet layout as the G12 roster design sheets.
##   godot --headless --path . -s tools/art/g13_anvil_dropship_designs.gd -- --out=<dir>
## Writes anvil_dropship_facings / _states / _scale / _roof_bay / _cockpit.png, anvil_drop_facility.png,
## anvil_fuel_robot.png and anvil_fuel_station.png.
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const A = preload("res://tools/art/g13_anvil_dropship_model.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")

var _dir := "res://docs/g13/anvil_dropship"
const W := 560
const H := 520
const PIV := Vector2(280, 400)


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			_dir = String(x).substr(6)
	_facings()
	_states()
	_scale()
	_pad()
	_detail()
	_ops()
	quit()


func _r(build: Callable, yaw := 0.0, seed := 1, w := W, h := H, piv := PIV) -> Dictionary:
	return L.render(build, yaw, w, h, piv, seed)


func _facings() -> void:
	var cells: Array = []
	for i in 8:
		var r := _r(func(S, T): A.anvil(S, T, {}), TAU * i / 8.0, 70 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": "FACING %d" % (i + 1), "sub": "MAX LOAD: HEAVY BATTLE MECH", "figure": true})
	L.sheet(cells, 4, 2, "ANVIL DROPSHIP - HEAVY FORWARD-DEPLOY DROPSHIP - 8 FACINGS (PROPOSAL, DRAWN IN FLIGHT)",
		_dir.path_join("anvil_dropship_facings.png"), {"grid": true})
	print("ANVIL facings=8")


func _states() -> void:
	var y := 0.0
	var side := TAU * 3.0 / 8.0
	var back := TAU * 5.0 / 8.0
	var st := [
		[{"move": 1.0}, "1 CRUISE, MAX LOAD", "MECH CLAMPED, THRUSTERS TILTED", y],
		[{"zs": 1.5 + float(A.LOAD.mech.hang), "tz": 1.5}, "2 LOW HOVER", "THRUSTERS DOWN, CLAMPS SHUT", y],
		[{"zs": 1.5 + float(A.LOAD.mech.hang), "tz": 0.5, "rel": 1.0, "doors": 1.0}, "3 DROP", "CLAMPS OPEN, MECH FALLS", y],
		[{"zs": 9.6, "tz": 0.0, "rel": 1.0, "rope": 1.0, "dust": 1.0}, "4 DEPLOYED", "SQUAD FAST-ROPES OUT", y],
		[{"fire": 1.0, "flare": 1.0, "move": 0.6, "rg": 0.5}, "5 COMBAT, FROM BEHIND", "REAR TURRETS TURNED OUT, FLARES", back],
		[{"aa": 1.0, "aa_fire": 1.0, "mrot": 0.9, "move": 0.4}, "6 AIR DEFENCE", "ROOF BAY UP, 2 OF 6 AWAY", y],
		[{"cargo": "tank", "move": 1.0}, "7 CRUISE, TANK LOAD", "SAME CLAMPS, ARMS SHORT", side],
		[{"cargo": "tank", "zs": 4.3, "tz": 0.4, "rel": 1.0, "doors": 1.0}, "8 TANK DROP", "LOW HOVER, CLAMPS OPEN", side],
		[{"cargo": "", "zs": 3.2, "legs": 1.0}, "9 LANDED, GEAR DOWN", "EMPTY, THRUSTERS COLD", y],
	]
	var cells: Array = []
	for i in st.size():
		var a: Dictionary = st[i][0]
		var r := _r(func(S, T): A.anvil(S, T, a), float(st[i][3]), 90 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": st[i][1], "sub": st[i][2], "figure": true})
	L.sheet(cells, 3, 2, "ANVIL DROPSHIP - STATES, LOW-HOVER DROP AND DEFENCES (PROPOSAL)", _dir.path_join("anvil_dropship_states.png"), {"grid": true})
	print("ANVIL states=%d" % st.size())


func _scale() -> void:
	var items := [
		["QRF INSERT VTOL", "EXISTING, IN FLIGHT", func(S, T): V.build("a_cg_qrf_vtol", S, T)],
		["HUNTER TANK", "EXISTING", func(S, T): AR.hunter_tank(S, T, {})],
		["HEAVY BATTLE MECH", "EXISTING, HEAVIEST HUMAN A", func(S, T): V.build("a_g71_heavy_mech", S, T)],
		["ANVIL DROPSHIP", "NEW, EMPTY", func(S, T): A.anvil(S, T, {"cargo": ""})],
	]
	var cells: Array = []
	for i in items.size():
		var r := _r(items[i][2], 0.0, 120 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": items[i][0], "sub": items[i][1], "figure": true})
	L.sheet(cells, 4, 2, "ANVIL DROPSHIP - SCALE CHECK AGAINST EXISTING UNITS (SAME PIXELS PER METRE, SOLDIER = 1.8 M)",
		_dir.path_join("anvil_dropship_scale.png"), {"grid": true})
	print("ANVIL scale=%d" % items.size())


func _pad() -> void:
	var views := [
		[{"ships": ["parked", "parked"], "robots": ["dock", "dock"], "park": [["mech", 0], ["mech", 2], ["tank", 4], ["mlrs", 5], ["laser", 6]]},
			"BOTH ANVILS HOME", "GANTRIES AND REPAIR MITES PARKED IN THE MAINTENANCE BAYS, PADS CLEAR"],
		[{"ships": ["loading", "repair"], "robots": ["dock", "dock"], "park": [["tank", 0], ["mlrs", 1], ["laser", 2], ["apc", 3]]},
			"PAD 1 LOADING, PAD 2 UNDER REPAIR", "AUTOMATED GANTRY OUT OVER ANVIL 2: ARMS, PODS, DRONE, UMBILICAL; MITES WELDING"],
		[{"ships": ["liftoff", "parked"], "robots": ["dock", "fuel"], "park": [["tank", 4], ["mlrs", 5]]},
			"PAD 1 LIFTING OFF, PAD 2 REFUELLING", "GEAR FOLDING, CLEAR PAD ON EVERY SIDE"],
	]
	var cells: Array = []
	for i in views.size():
		var cfg: Dictionary = views[i][0]
		var r := _r(func(S, T): A.complex(S, T, cfg), 0.0, 140 + i, 1900, 1200, Vector2(950, 580))
		cells.append({"img": r.img, "pivot": r.pivot, "label": views[i][1], "sub": views[i][2], "figure": true})
	L.sheet(cells, 1, 2, "ANVIL DROP FACILITY - 16 X 11 TILES: TWO 24 M PADS + MAINTENANCE BAYS, BLAST WALL, APRON, TWIN FUEL STATION (PROPOSAL)",
		_dir.path_join("anvil_drop_facility.png"), {"grid": true})
	print("ANVIL facility=%d" % views.size())


func _ops() -> void:
	var y := 0.0
	var side := TAU * 3.0 / 8.0
	var st := [
		[{"dmg": 1.0, "move": 0.6, "cargo": ""}, "1 DAMAGED", "SCORCHING, HOLES, TORN PANEL, SMOKING THRUSTER"],
		[{"dmg": 2.0, "move": 0.4, "cargo": "", "roll": 0.07}, "2 CRITICAL", "FRONT-LEFT THRUSTER OUT AND BURNING"],
		[{"zs": 1.5 + float(A.LOAD.mech.hang), "tz": 1.5, "smoke": 1.0}, "3 SMOKE SCREEN", "DISCHARGERS FIRED OVER THE DROP ZONE"],
		[{"zs": 1.5 + float(A.LOAD.mech.hang), "tz": 0.5, "rel": 1.0, "lights": 1.0}, "4 NIGHT DROP", "BELLY FLOODLIGHTS ON THE DROP ZONE"],
		[{"cargo": "wreck", "move": 0.8, "yaw": 1.0}, "5 RECOVERY", "KNOCKED-OUT TANK CHAINED UNDER, BEACON ON"],
		[{"cargo": "", "move": 1.0, "ship": 2}, "6 ANVIL 2", "CHEQUER NOSE, TWO TAIL BANDS"],
	]
	var cells: Array = []
	for i in st.size():
		var a: Dictionary = st[i][0]
		var r := _r(func(S, T):
			var T2: Dictionary = M.sub(T, Vector3.ZERO, 0.0, 0.0, float(a.get("roll", 0.0)))
			A.anvil(S, T2, a), side if a.has("yaw") else y, 210 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": st[i][1], "sub": st[i][2], "figure": true})
	L.sheet(cells, 3, 2, "ANVIL DROPSHIP - DAMAGE, SMOKE SCREEN, NIGHT FLOODLIGHTS, RECOVERY (PROPOSAL)", _dir.path_join("anvil_dropship_ops.png"), {"grid": true})
	var mk: Array = []
	for e: Array in [[1, TAU * 7.0 / 8.0, "ANVIL 1", "SHARK MOUTH, ONE TAIL BAND, NUMBER 1"], [2, TAU * 7.0 / 8.0, "ANVIL 2", "CHEQUER NOSE BAND, TWO TAIL BANDS, NUMBER 2"]]:
		var a := {"cargo": "", "zs": 3.2, "legs": 1.0, "ship": e[0]}
		var r := _r(func(S, T): A.anvil(S, T, a), float(e[1]), 230 + mk.size())
		mk.append({"img": r.img, "pivot": r.pivot, "label": e[2], "sub": e[3], "figure": true})
	for e: Array in [[1, "ANVIL 1 NOSE ART"], [2, "ANVIL 2 NOSE ART"]]:
		var yaw := TAU * 7.0 / 8.0
		var pv := Vector2(360, 500)
		var a := {"cargo": "", "zs": 3.2, "legs": 1.0, "ship": e[0]}
		var r := _r(func(S, T): A.anvil(S, T, a), yaw, 240 + mk.size(), 720, 640, pv)
		var c: Vector2 = M.scr(M.pose(pv, yaw), Vector3(7.6, 0.0, 3.4))
		mk.append({"img": (r.img as Image).get_region(Rect2i(Vector2i(c) - Vector2i(60, 35), Vector2i(120, 70))), "label": e[1], "sub": "4X CLOSE-UP"})
	L.sheet(mk.slice(0, 2), 2, 2, "ANVIL DROPSHIP - SQUADRON MARKINGS, ANVIL 1 AND ANVIL 2 (PROPOSAL)", _dir.path_join("anvil_dropship_markings.png"), {"grid": true})
	L.sheet(mk.slice(2, 4), 2, 4, "ANVIL DROPSHIP - NOSE ART CLOSE-UP (PROPOSAL, 4X)", _dir.path_join("anvil_dropship_nose_art.png"))
	var md: Array = []
	var m1 := _r(func(S, T):
		A._mite_plate(S, T)
		A.repair_mite(S, T, {}), 0.0, 260, 200, 160, Vector2(100, 110))
	md.append({"img": m1.img, "pivot": m1.pivot, "label": "REPAIR MITE", "sub": "ON ITS CHARGE PLATE", "figure": true})
	var m2 := _r(func(S, T): A.repair_mite(S, T, {"work": Vector3(0.6, 0.0, 2.0)}), TAU / 8.0, 261, 200, 200, Vector2(100, 150))
	md.append({"img": m2.img, "pivot": m2.pivot, "label": "REPAIR MITE", "sub": "WELDING", "figure": true})
	L.sheet(md, 2, 5, "ANVIL DROP FACILITY - REPAIR MITE DRONE, 2 PER PAD (PROPOSAL, 5X)", _dir.path_join("anvil_repair_mite.png"), {"grid": true})
	var gc: Array = []
	var g1 := _r(func(S, T): A.gantry(S, T, {"half": A.GHALF}), 0.0, 270, 820, 680, Vector2(410, 520))
	gc.append({"img": g1.img, "pivot": g1.pivot, "label": "SERVICE GANTRY, PARKED", "sub": "UNMANNED: ARMS FOLDED, SERVICE PODS UP, DRONE IN ITS CRADLE", "figure": true})
	var work := func(S, T):
		A.anvil(S, M.sub(T, Vector3(4.9, 0, 0.0)), {"cargo": "", "zs": 3.2, "legs": 1.0, "dmg": 1.0, "ship": 2})
		A.gantry(S, T, {"half": A.GHALF, "work": 1.0, "hook": 0.55})
	var g2 := _r(work, 0.0, 271, 900, 720, Vector2(450, 540))
	gc.append({"img": g2.img, "pivot": g2.pivot, "label": "SERVICE GANTRY, WORKING ON ANVIL 2", "sub": "ALL ROBOTIC: ARMS, 2 SERVICE PODS, DRONE, UMBILICAL, SPARE NOZZLE", "figure": true})
	L.sheet(gc, 2, 2, "ANVIL DROP FACILITY - ANVIL SERVICE GANTRY, FULLY AUTOMATED (PROPOSAL)", _dir.path_join("anvil_repair_gantry.png"), {"grid": true})
	var g3 := _r(work, TAU * 5.0 / 8.0, 272, 900, 720, Vector2(450, 540))
	var pv := Vector2(450, 540)
	var cc: Vector2 = M.scr(M.pose(pv, TAU * 5.0 / 8.0), Vector3(0.0, 0.0, 6.8))
	var gcrop: Image = (g3.img as Image).get_region(Rect2i(Vector2i(cc) - Vector2i(150, 95), Vector2i(300, 190)).intersection(Rect2i(0, 0, 900, 720)))
	L.sheet([{"img": gcrop, "label": "AT WORK, CLOSE-UP FROM BEHIND", "sub": "ROBOT ARMS ON THE THRUSTERS, SERVICE POD ON THE SPINE, NO CREW"}], 1, 4,
		"ANVIL SERVICE GANTRY - WORK CLOSE-UP (PROPOSAL, 4X)", _dir.path_join("anvil_repair_gantry_closeup.png"))
	print("ANVIL ops=6 markings=4 facility_parts=4")


func _detail() -> void:
	var cells: Array = []
	var r1 := _r(func(S, T): A.fuel_robot(S, T, {"charging": 1.0}), 0.0, 160, 240, 200, Vector2(120, 130))
	cells.append({"img": r1.img, "pivot": r1.pivot, "label": "FUEL ROBOT", "sub": "ARM STOWED", "figure": true})
	var r1b := _r(func(S, T): A.fuel_robot(S, T, {"charging": 1.0}), TAU * 1.0 / 8.0, 163, 240, 200, Vector2(120, 130))
	cells.append({"img": r1b.img, "pivot": r1b.pivot, "label": "FUEL ROBOT", "sub": "FRONT QUARTER", "figure": true})
	var r2 := _r(func(S, T): A.fuel_robot(S, T, {"hose": Vector3(-0.4, 3.6, 3.9)}), 0.0, 161, 300, 260, Vector2(150, 190))
	cells.append({"img": r2.img, "pivot": r2.pivot, "label": "FUEL ROBOT", "sub": "HOSE ARM UP", "figure": true})
	L.sheet(cells, 3, 4, "FUEL ROBOT - DETAIL PASS (PROPOSAL, 4X)", _dir.path_join("anvil_fuel_robot.png"), {"grid": true})
	var sy := TAU * 1.0 / 8.0
	var sp := Vector2(120, 130)
	var rs := _r(func(S, T): A.fuel_robot(S, T, {"charging": 1.0}), sy, 164, 240, 200, sp)
	var sc: Vector2 = M.scr(M.pose(sp, sy), Vector3(1.6, 0.0, 1.2))
	var scrop: Image = (rs.img as Image).get_region(Rect2i(Vector2i(sc) - Vector2i(22, 18), Vector2i(44, 36)))
	L.sheet([{"img": scrop, "label": "MAIN SENSOR", "sub": "BEZEL, ORANGE IRIS, IR RING, LIDAR, VISOR"}], 1, 10, "FUEL ROBOT - MAIN SENSOR (10X)",
		_dir.path_join("anvil_fuel_robot_sensor.png"))
	var stc: Array = []
	for e: Array in [[0.0, "FRONT VIEW"], [PI, "FROM THE LANE SIDE"]]:
		var st := _r(func(S, T):
			A._station(S, T)
			for d: Vector3 in A.DOCK:
				A.fuel_robot(S, M.sub(T, d, -PI * 0.5), {"charging": 1.0}), float(e[0]), 162 + stc.size(), 700, 560, Vector2(350, 300))
		stc.append({"img": st.img, "pivot": st.pivot, "label": "TWIN FUEL STATION, " + String(e[1]), "sub": "2-BAY CARPORT, SHARED TANK, POWER ROOM, ARRAY; BOTH ROBOTS CHARGING", "figure": true})
	L.sheet(stc, 1, 3, "ANVIL DROP FACILITY - JOINED TWIN FUEL ROBOT STATION (PROPOSAL, 3X ZOOM)", _dir.path_join("anvil_fuel_station.png"), {"grid": true})
	var bays: Array = []
	for e: Array in [[{"cargo": ""}, "HIDDEN", "FLUSH DOORS, RELOADING"], [{"cargo": "", "aa": 1.0, "mrot": 0.0}, "RAISED", "FACING FORWARD"],
			[{"cargo": "", "aa": 1.0, "mrot": 2.4, "aa_fire": 1.0}, "FIRING", "TURNED 140 DEG, 2 OF 6 AWAY"]]:
		var a: Dictionary = e[0]
		var r := _r(func(S, T): A.anvil(S, T, a), TAU * 5.0 / 8.0, 170 + bays.size())
		bays.append({"img": r.img, "pivot": r.pivot, "label": "ROOF MISSILE BAY: " + String(e[1]), "sub": e[2], "figure": true})
	L.sheet(bays, 3, 2, "ANVIL DROPSHIP - COMPACT POP-OUT 6-TUBE ROOF MISSILE BAY, 360 DEG (PROPOSAL)", _dir.path_join("anvil_dropship_roof_bay.png"), {"grid": true})
	var ck: Array = []
	for e: Array in [[0.0, "COCKPIT, FACING 1"], [TAU / 8.0, "COCKPIT, FACING 2"], [TAU * 7.0 / 8.0, "COCKPIT, FACING 8"]]:
		var r := _r(func(S, T): A.anvil(S, M.sub(T, Vector3(-8.0, 0, 0)), {"cargo": "", "zs": 2.5}), float(e[0]), 180 + ck.size(), 420, 360, Vector2(210, 260))
		var crop: Image = (r.img as Image).get_region(Rect2i(140, 150, 140, 110))   # the nose only
		ck.append({"img": crop, "label": e[1], "sub": "FRAMED PANES, CHIN WINDOWS, CREW"})
	L.sheet(ck, 3, 5, "ANVIL DROPSHIP - COCKPIT GLAZING CLOSE-UP (PROPOSAL, 5X ZOOM)", _dir.path_join("anvil_dropship_cockpit.png"), {"grid": false})
	var gt: Array = []
	var land := func(S, T): A.anvil(S, T, {"cargo": "", "zs": 3.2, "legs": 1.0})
	var pv := Vector2(360, 500)
	for e: Array in [[0.0, Vector3(4.8, 2.4, 1.3), Vector2i(120, 110), "FRONT LEG", "OLEO STRUT, TORQUE LINK, SIDE BRACE, PAD"],
			[TAU * 4.0 / 8.0, Vector3(-5.0, 0.0, 1.4), Vector2i(200, 120), "REAR LEGS", "SAME GEAR UNDER THE REAR WINGS"],
			[TAU * 1.0 / 8.0, Vector3(9.1, 0.0, 1.9), Vector2i(90, 70), "NOSE BALL TURRET", "SMALL BARREL, SENSOR WINDOW"],
			[TAU * 1.0 / 8.0, Vector3(-5.6, 0.0, 4.9), Vector2i(190, 80), "REAR TURRETS (BEHIND THE REAR THRUSTERS)", "LOW ROTATING MOUNTS ON PEDESTALS, SLIM BARRELS, AFT ARC"]]:
		var yaw: float = e[0]
		var r := _r(land, yaw, 190 + gt.size(), 720, 640, pv)
		var c: Vector2 = M.scr(M.pose(pv, yaw), e[1])   # screen point of the part, so the crop is centred on it
		var sz: Vector2i = e[2]
		var rect := Rect2i(Vector2i(c) - sz / 2, sz).intersection(Rect2i(0, 0, 720, 640))
		gt.append({"img": (r.img as Image).get_region(rect), "label": e[3], "sub": e[4]})
	L.sheet(gt, 2, 4, "ANVIL DROPSHIP - LANDING GEAR AND TURRETS CLOSE-UP (PROPOSAL, 4X ZOOM)", _dir.path_join("anvil_dropship_gear_turrets.png"))
	var seq: Array = []
	for e: Array in [[1.0, 3.2, "1 LANDED", "GEAR DOWN"], [0.55, 4.2, "2 LIFT-OFF", "LEGS FOLDING FORWARD"], [0.15, 5.4, "3 CLIMBING", "LEGS IN, DOORS CLOSING"],
			[0.0, 6.2, "4 IN FLIGHT", "GEAR STOWED, FLUSH DOORS"]]:
		for yaw: float in [TAU * 3.0 / 8.0, TAU * 1.0 / 8.0]:
			var a := {"cargo": "", "zs": e[1], "gear": e[0], "legs": 1.0 if float(e[0]) >= 1.0 else 0.0}
			var r := _r(func(S, T): A.anvil(S, T, a), yaw, 200 + seq.size())
			seq.append({"img": r.img, "pivot": r.pivot, "label": e[2], "sub": e[3], "figure": true})
	var ordered: Array = []
	for row in 2:
		for k in 4:
			ordered.append(seq[k * 2 + row])
	L.sheet(ordered, 4, 2, "ANVIL DROPSHIP - LANDING GEAR RETRACTION, SIDE AND FRONT (PROPOSAL)", _dir.path_join("anvil_dropship_gear_retract.png"), {"grid": true})
	print("ANVIL detail=21")
