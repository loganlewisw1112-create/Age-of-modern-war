extends SceneTree
## JUGGERNAUT design sheets for the owner's review (proposal, 2026-12-09). Nothing under assets/ is written.
##   godot --headless --path . -s tools/art/g13_juggernaut_designs.gd -- --out=<dir>
const L = preload("res://tools/art/g12_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const J = preload("res://tools/art/g13_juggernaut_model.gd")
const A = preload("res://tools/art/g13_anvil_dropship_model.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

var _dir := "res://docs/g13/juggernaut"
const W := 520
const H := 440
const PIV := Vector2(260, 330)


func _init() -> void:
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			_dir = String(x).substr(6)
	_facings()
	_walk()
	_modes()
	_weapons()
	_board()
	_scale()
	_detail()
	quit()


func _r(build: Callable, yaw := 0.0, seed := 1, w := W, h := H, piv := PIV) -> Dictionary:
	return L.render(build, yaw, w, h, piv, seed)


func _cells(list: Array, base: int) -> Array:
	var cells: Array = []
	for i in list.size():
		var e: Array = list[i]
		var a: Dictionary = e[0]
		var r := _r(func(S, T): J.juggernaut(S, T, a), float(e[3]), base + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": e[1], "sub": e[2], "figure": true})
	return cells


func _facings() -> void:
	var l: Array = []
	for i in 8:
		l.append([{}, "FACING %d" % (i + 1), "HEXAPOD SIEGE WALKER, 2 CREW", TAU * i / 8.0])
	L.sheet(_cells(l, 10), 4, 2, "JUGGERNAUT - HUMAN A HEXAPOD SIEGE WALKER - 8 FACINGS (PROPOSAL)", _dir.path_join("juggernaut_facings.png"), {"grid": true})
	print("JUGG facings")


func _walk() -> void:
	var side := TAU * 2.0 / 8.0
	var l: Array = []
	for k in 4:
		var g := k * 0.25
		l.append([{"gait": g}, "WALK %d OF 4" % (k + 1), "TRIPOD %s SWINGING, 3 FEET DOWN" % ("A" if g < 0.5 else "B"), side])
	for k in 4:
		var g := k * 0.25
		l.append([{"gait": g}, "WALK %d, FRONT" % (k + 1), "LF+RM+LR / RF+LM+RR", TAU * 1.0 / 8.0])
	L.sheet(_cells(l, 30), 4, 2, "JUGGERNAUT - ALTERNATING TRIPOD WALK (PROPOSAL)", _dir.path_join("juggernaut_walk.png"), {"grid": true})
	print("JUGG walk")


func _modes() -> void:
	var q := 0.0
	var side := TAU * 2.0 / 8.0
	var l := [
		[{}, "1 STANDING", "BODY 2.7 M OFF THE GROUND", side],
		[{"brace": 1.0}, "2 SIEGE BRACE", "BODY DOWN, LEGS SPREAD, SPIKES IN", side],
		[{"brace": 1.0, "fire": 1.0, "barrel": 2}, "3 BRACED SALVO", "BOTH CANNONS, NO BODY ROCK", q],
		[{"crouch": 1.0}, "4 CROUCH FOR ANVIL", "LEGS FOLDED IN, CLAMP POINTS UP", side],
		[{"stomp": 0.5}, "5 CRUSH, FOOT UP", "FRONT-RIGHT FOOT OVER A JEEP", q],
		[{"stomp": 1.0}, "6 CRUSH, FOOT DOWN", "JEEP FLATTENED", q],
		[{"dmg": 1.0}, "7 DAMAGED", "HOLES, SCORCH, SMOKE", q],
		[{"dmg": 2.0}, "8 CRITICAL", "POWER PACK ON FIRE", TAU * 5.0 / 8.0],
		[{"wreck": 1.0}, "9 WRECK", "BELLY DOWN, ONE LEG SHEARED", q],
	]
	L.sheet(_cells(l, 50), 3, 2, "JUGGERNAUT - SIEGE BRACE, ANVIL CROUCH, CRUSH, DAMAGE (PROPOSAL)", _dir.path_join("juggernaut_modes.png"), {"grid": true})
	print("JUGG modes")


func _weapons() -> void:
	var q := 0.0
	var l := [
		[{"fire": 1.0, "barrel": 0}, "TWIN CANNONS, LEFT", "ALTERNATE FIRE, BARREL RECOILS", q],
		[{"fire": 1.0, "barrel": 1, "scan": 0.6}, "TWIN CANNONS, RIGHT", "TURRET TRAVERSED", q],
		[{"ciws": 1.0}, "CIWS", "WHITE DOME, ROTARY GUN, TRACERS", TAU * 7.0 / 8.0],
		[{"pods": 1.0}, "MISSILE PODS UP", "2 X 8 CELLS, POP-UP", q],
		[{"pods": 1.0, "pod_fire": 0.6}, "MISSILE PODS FIRING", "2 OF 8 AWAY EACH SIDE", q],
		[{"mg": 1.0}, "LEG MACHINE GUNS", "BOTH FRONT LEGS, ANTI-INFANTRY", q],
		[{"smoke": 0.7}, "SMOKE DISCHARGERS", "8 GRENADES, ARC OUT", q],
		[{"era": 1.0}, "REACTIVE ARMOUR", "A TILE FIRES AGAINST A HIT", TAU * 2.0 / 8.0],
		[{"lights": 1.0}, "HEAD LIGHTS", "NIGHT", q],
		[{}, "TURRET LAUNCHERS READY", "2 X 4 TUBES, SPLAYED OUT, GREEN", q],
		[{"ml_fire": 0.4}, "LAUNCHERS SALVO", "ROUNDS AWAY, BACK-BLAST", q],
		[{"ml_load": 0.6}, "LAUNCHERS AUTO-RELOAD", "FEED TRAY UP, AMBER UNTIL FULL", q],
	]
	L.sheet(_cells(l, 80), 3, 2, "JUGGERNAUT - WEAPONS AND DEFENCES (PROPOSAL)", _dir.path_join("juggernaut_weapons.png"), {"grid": true})
	print("JUGG weapons")


func _board() -> void:
	var rear := TAU * 4.0 / 8.0
	var rq := TAU * 5.0 / 8.0
	var l := [
		[{}, "1 STANDING", "HATCH SHUT IN THE REAR BELLY", rq],
		[{"board": 0.5}, "2 SQUATTING", "KNEES RISE, BODY SINKS, HATCH CRACKS", rq],
		[{"board": 1.0}, "3 HATCH DOWN", "AIRSTAIR ON THE GROUND, RAILS UP", rq],
		[{"board": 1.0}, "4 FROM BEHIND", "CREW OF 2 BOARD UP THE STAIR", rear],
		[{"board": 1.0}, "5 SIDE", "BELLY 0.95 M OFF THE GROUND", TAU * 2.0 / 8.0],
		[{"board": 1.0}, "6 FROM THE FRONT", "LEGS SPLAYED, KNEES HIGH", 0.0],
	]
	L.sheet(_cells(l, 100), 3, 2, "JUGGERNAUT - CREW BOARDING: SQUAT + REAR DROP-DOWN HATCH WITH AIRSTAIR (PROPOSAL)", _dir.path_join("juggernaut_boarding.png"), {"grid": true})
	var pv := Vector2(1100, 1350)
	var k := 5.0
	var cl: Array = []
	for e: Array in [[rq, {"board": 1.0}, Vector3(-3.0, 0.0, 0.8), Vector2i(520, 420), "HATCH + AIRSTAIR, 5X", "TREADS, HANDRAILS, STRUTS, DOME LIGHT, CLEAR LIGHT"],
			[TAU * 2.0 / 8.0, {}, Vector3(2.6, -3.2, 4.3), Vector2i(420, 400), "KNEE JOINT, 5X", "BOLT CIRCLES, GUSSETS, CAP, HOSE LOOP, BELLOWS"],
			[TAU * 2.0 / 8.0, {}, Vector3(1.45, -1.8, 3.4), Vector2i(420, 380), "HIP JOINT, 5X", "YAW BEARING, PITCH DRUM, HOSES OFF THE HULL, LIFT RAM"],
			[TAU * 2.0 / 8.0, {}, Vector3(3.15, -3.35, 0.8), Vector2i(380, 380), "SHIN + ANKLE, 5X", "SHOCK, WIRE LOOM, ANKLE RAMS, TOES"]]:
		var yaw: float = e[0]
		var r := _r(_big(e[1], k), yaw, 110 + cl.size(), 2200, 1800, pv)
		var c: Vector2 = M.scr(M.pose(pv, yaw), (e[2] as Vector3) * k)
		var sz: Vector2i = e[3]
		var rect := Rect2i(Vector2i(c) - sz / 2, sz).intersection(Rect2i(0, 0, 2200, 1800))
		cl.append({"img": (r.img as Image).get_region(rect), "label": e[4], "sub": e[5]})
	L.sheet(cl, 2, 2, "JUGGERNAUT - HATCH AND LEG JOINT CLOSE-UPS (PROPOSAL, 5X MODEL SCALE, 2X ZOOM)", _dir.path_join("juggernaut_joints_hatch.png"))
	print("JUGG board")


func _scale() -> void:
	var items := [
		["HUNTER TANK", "EXISTING", func(S, T): AR.hunter_tank(S, T, {}), 0.0],
		["HEAVY BATTLE MECH", "EXISTING, BEING REPLACED", func(S, T): V.build("a_g71_heavy_mech", S, T), 0.0],
		["JUGGERNAUT", "NEW, SAME FOOTPRINT", func(S, T): J.juggernaut(S, T, {}), 0.0],
		["ANVIL CARRYING JUGGERNAUT", "CROUCHED, BODY IN THE MECH CLAMPS", func(S, T):
			J.juggernaut(S, M.sub(T, Vector3(0, 0, A.ALT)), {"crouch": 1.0})
			A.anvil(S, T, {"cargo": "mech", "hide_cargo": 1.0}), TAU * 2.0 / 8.0],
	]
	var cells: Array = []
	for i in items.size():
		var r := _r(items[i][2], float(items[i][3]), 120 + i, 620, 560, Vector2(310, 440))
		cells.append({"img": r.img, "pivot": r.pivot, "label": items[i][0], "sub": items[i][1], "figure": true})
	L.sheet(cells, 4, 2, "JUGGERNAUT - SCALE CHECK AND ANVIL FIT (SAME PIXELS PER METRE, SOLDIER = 1.8 M)", _dir.path_join("juggernaut_scale.png"), {"grid": true})
	print("JUGG scale")


func _big(a: Dictionary, k: float) -> Callable:
	return func(S, T): CM._place(func(S2, T2): J.juggernaut(S2, T2, a), S, T, k, Vector3.ZERO)


func _detail() -> void:
	var k := 3.0
	var hero: Array = []
	for e: Array in [[0.0, {}, "FACING 1, 3X MODEL SCALE", "DESIGN READ: CARAPACE, HEAD, TURRET, LEGS"],
			[TAU * 5.0 / 8.0, {}, "FACING 6 (REAR QUARTER), 3X", "POWER PACK, EXHAUSTS, CIWS, RADAR"]]:
		var r := _r(_big(e[1], k), float(e[0]), 150 + hero.size(), 1300, 1050, Vector2(650, 800))
		hero.append({"img": r.img, "pivot": r.pivot, "label": e[2], "sub": e[3]})
	for e: Array in [[{"scan": 0.5}, "LAUNCHERS READY, 3X", "TURRET TRAVERSED: LAUNCHERS TURN WITH IT"], [{"ml_fire": 0.4}, "LAUNCHERS FIRING, 3X", "SALVO, TRAILS, BACK-BLAST"],
			[{"ml_load": 0.6}, "LAUNCHERS RELOADING, 3X", "ROUND RISING FROM THE MAGAZINE, AMBER LAMP"]]:
		var r2 := _r(_big(e[0], k), 0.0, 155 + hero.size(), 1300, 1050, Vector2(650, 800))
		hero.append({"img": r2.img, "pivot": r2.pivot, "label": e[1], "sub": e[2]})
	L.sheet(hero, 2, 1, "JUGGERNAUT - 3X MODEL SCALE (PROPOSAL)", _dir.path_join("juggernaut_hero.png"))
	var cells: Array = []
	var pv := Vector2(650, 800)
	for e: Array in [[0.0, Vector3(2.7, 0.0, 3.6), Vector2i(330, 260), {}, "HEAD POD", "VISOR, OPTICS, MANDIBLES, 2 CREW"],
			[TAU * 7.0 / 8.0, Vector3(0.2, 0.0, 5.0), Vector2i(420, 300), {"ciws": 1.0}, "TURRET + CIWS", "TWIN CANNONS, WHITE CIWS DOME, SIGHT, RADAR"],
			[TAU * 2.0 / 8.0, Vector3(2.4, -2.5, 2.4), Vector2i(330, 420), {"mg": 1.0}, "FRONT LEG", "HIP BEARING, RAMS, KNEE DRUM, MACHINE GUN"],
			[TAU * 2.0 / 8.0, Vector3(3.4, -3.8, 0.4), Vector2i(260, 180), {"brace": 1.0}, "FOOT, BRACED", "3 TOES SPREAD, SPIKE DRIVEN IN"],
			[0.0, Vector3(-0.9, 1.6, 4.3), Vector2i(360, 260), {"pods": 1.0, "pod_fire": 0.6}, "MISSILE POD", "POP-UP, 2 X 4 VISIBLE CELLS, FIRING"],
			[TAU * 3.0 / 8.0, Vector3(-0.3, 1.8, 3.5), Vector2i(380, 220), {"era": 1.0}, "REACTIVE ARMOUR", "FLANK TILES, ONE FIRING"]]:
		var yaw: float = e[0]
		var r := _r(_big(e[3], k), yaw, 160 + cells.size(), 1300, 1050, pv)
		var c: Vector2 = M.scr(M.pose(pv, yaw), (e[1] as Vector3) * k)
		var sz: Vector2i = e[2]
		var rect := Rect2i(Vector2i(c) - sz / 2, sz).intersection(Rect2i(0, 0, 1300, 1050))
		cells.append({"img": (r.img as Image).get_region(rect), "label": e[4], "sub": e[5]})
	L.sheet(cells, 2, 2, "JUGGERNAUT - DETAIL CLOSE-UPS (PROPOSAL, 3X MODEL SCALE, 2X ZOOM)", _dir.path_join("juggernaut_detail.png"))
	print("JUGG detail")
