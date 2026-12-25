extends SceneTree
## JUGGERNAUT R&D HANGAR v2 design sheets for the owner's review (proposal, 2026-12-09). Nothing under assets/ is written.
##   godot --headless --path . -s tools/art/g13_juggernaut_hangar_designs.gd -- --out=<dir>
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const HG = preload("res://tools/art/g13_juggernaut_hangar_model.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

var _dir := "res://docs/g13/juggernaut"
const W := 1150
const H := 960
const PIV := Vector2(575, 600)


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			_dir = String(x).substr(6)
	_states()
	_tiers_night()
	_rotations()
	_close()
	quit()


static func render(a: Dictionary, yaw: float, seed: int, k := 1.0, w := W, h := H, piv := PIV) -> Dictionary:
	var r: Dictionary
	if k == 1.0:
		r = L.render(func(S, T): HG.hangar(S, T, a), yaw, w, h, piv, seed)
	else:
		r = L.render(func(S, T): CM._place(func(S2, T2): HG.hangar(S2, T2, a), S, T, k, Vector3.ZERO), yaw, w, h, piv, seed)
	if float(a.get("night", 0.0)) > 0.0:
		var T0 := M.pose(piv, yaw)
		var pp: Array = []
		for p: Array in HG.pools():
			pp.append([M.scr(T0, (p[0] as Vector3) * k), float(p[1]) * 11.3 * k, float(p[1]) * 5.7 * k])
		HG.night(r.img, pp)
	return r


func _sheet(l: Array, cols: int, title: String, file: String, base: int) -> void:
	var cells: Array = []
	for i in l.size():
		var r := render(l[i][0], float(l[i][3]) if (l[i] as Array).size() > 3 else 0.0, base + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": l[i][1], "sub": l[i][2], "figure": true})
	L.sheet(cells, cols, 1, title, _dir.path_join(file), {"grid": true})


func _states() -> void:
	_sheet([
		[{"ph": 0.0}, "1 IDLE", "ROOF + DOORS SHUT; STACKS, TOWERS, RADAR, WIND SOCK STILL BUSY"],
		[{"research": 1.0, "ph": 0.25}, "2 RESEARCHING", "TOWER SENSOR DOME SCANNING, SERVER BANK INSIDE"],
		[{"roof": 1.0, "asm": 1, "ph": 0.0}, "3 ASSEMBLY 1", "ROOF OPEN (CUTAWAY): HULL IN THE CRADLE; TRANSFER CRANE BRINGS A LEG"],
		[{"roof": 1.0, "asm": 2, "ph": 0.375}, "4 ASSEMBLY 2", "FOUR LEGS ON"],
		[{"roof": 1.0, "asm": 3, "ph": 0.5}, "5 ASSEMBLY 3", "GOLIATH CRANE LOWERS THE TURRET THROUGH THE OPEN ROOF"],
		[{"doors": 1.0, "jugg_out": 1.0, "ph": 0.0}, "6 WALK-OUT", "BLAST DOORS + EMBLEM SPLIT, BEACONS, LANE LIGHTS"],
		[{"roof": 1.0, "repair": 1.0, "ph": 0.125}, "7 REPAIR + REARM", "DAMAGED JUGGERNAUT, ARMS REPAIRING, CRANE LOWERING MISSILES"],
		[{"pickup": 1.0, "tier": 3.0, "ph": 0.0}, "8 ANVIL PICKUP", "ANVIL CROSSWISE OVER THE PAD, KEEP-CLEAR ZONE ALL ROUND"],
		[{"dmg": 1.0, "ph": 0.0}, "9 DAMAGED", "FOUNDRY + ROOF FIRES, BROKEN GLAZING, SAGGING CRANE, SPARKING CABLE"],
	], 3, "JUGGERNAUT R&D HANGAR v2 - 9 X 12 TILES - STATES (PROPOSAL, FULLY AUTOMATED, NO WEAPONS)", "hangar_states.png", 400)
	print("HANGAR states")


func _tiers_night() -> void:
	_sheet([
		[{"tier": 1.0}, "TIER 1", "BASE"],
		[{"tier": 2.0}, "TIER 2", "+ SECOND COOLING-TOWER PAIR, BIGGER RESEARCH DOME"],
		[{"tier": 3.0}, "TIER 3", "+ GOLIATH RAILS OUT OVER THE APRON, ARMOUR SKIRT, SECOND RADAR"],
		[{"night": 1.0, "tier": 1.0}, "NIGHT, IDLE", "LIT NORTH LIGHTS, WINDOWS, FURNACE, FLOOD POOLS, PAD LIGHTS"],
		[{"night": 1.0, "roof": 1.0, "asm": 3, "ph": 0.5}, "NIGHT, ASSEMBLY", "SPARKS + SCREENS IN THE OPEN BAY"],
		[{"night": 1.0, "dmg": 1.0}, "NIGHT, DAMAGED", "FIRES READ FROM ACROSS THE MAP"],
	], 3, "JUGGERNAUT R&D HANGAR v2 - UPGRADE TIERS + NIGHT (PROPOSAL)", "hangar_tiers_night.png", 430)
	var loop: Array = []
	for i in 8:
		loop.append([{"roof": 1.0, "asm": 2, "ph": i / 8.0}, "FRAME %d OF 8" % (i + 1), "ASSEMBLY LOOP"])
	_sheet(loop, 4, "JUGGERNAUT R&D HANGAR v2 - 8-FRAME LOOP: STACKER + TRANSFER CRANE, HIGH DOOR, ARMS, SPARKS, PRESS, MILL, LADLE, SMOKE, FANS, RADAR (PROPOSAL)", "hangar_loop.png", 450)
	print("HANGAR tiers/night/loop")


func _rotations() -> void:
	var l: Array = []
	for i in 4:
		l.append([{}, "ROTATION %d" % i, "12 X 9 TILES" if i % 2 == 0 else "9 X 12 TILES", PI * 0.5 * i])
	_sheet(l, 2, "JUGGERNAUT R&D HANGAR v2 - 4 ROTATIONS (PROPOSAL)", "hangar_rotations.png", 470)
	print("HANGAR rotations")


func _close() -> void:
	var cells: Array = []
	for e: Array in [[{"roof": 1.0, "asm": 3, "ph": 0.5}, 0.0, "ASSEMBLY BAY, 2X", "CRADLE, ARMS, GOLIATH CRANE + TURRET, RACKS -> TRANSFER CRANE -> CRADLE"],
			[{"ph": 0.25, "tier": 3.0}, PI, "REAR + FOUNDRY SIDE, 2X (TIER 3)", "STACKS, FOUNDRY, CONVEYOR BRIDGE INTO THE REAR WALL, DOCK, TRAILER, CRANE RAILS"]]:
		var r := render(e[0], float(e[1]), 490 + cells.size(), 2.0, 2300, 1900, Vector2(1150, 1200))
		cells.append({"img": r.img, "pivot": r.pivot, "label": e[2], "sub": e[3]})
	L.sheet(cells, 1, 1, "JUGGERNAUT R&D HANGAR v2 - CLOSE VIEWS (PROPOSAL, 2X MODEL SCALE)", _dir.path_join("hangar_bay.png"))
	print("HANGAR bay")
