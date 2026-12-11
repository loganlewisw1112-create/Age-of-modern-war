extends SceneTree
## G13 slice 8 LOG-05-R: design contact sheets for the UNDERSTRIKE maglev (brief "UNDERSTRIKE maglev design brief
## (G13 LOG-05)", owner interview 2026-12-10). Design proposals for the owner's review only: nothing is written under
## assets/ and no definitions change.
##   godot --headless --path . -s tools/art/g13_maglev_designs.gd                # writes docs/g13/contact/
##   godot --headless --path . -s tools/art/g13_maglev_designs.gd -- --out=<dir>
## Writes:
##   maglev_cars.png          the six cars, each on its trough: hovering (lift on) and settled on its skids (power off)
##   maglev_cars_outlines.png the six hovering outlines at one scale (unique-outline check)
##   maglev_train.png         a full train (nose + 3 cars, the 80 m platform's limit) hovering, two facings
## Prints "G13_MAGLEV_DESIGNS n=5 max_overlap=<pair> <value>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")

const YAW := -0.42


func _car(id: String, a: Dictionary) -> Callable:
	return func(S, T):
		var f0 := -10.6 if id == "nose" else -9.6
		var f1 := 10.6 if id == "nose" else 9.6
		var lift := float(a.get("lift", 1.0))
		G.guideway(S, T, f0 - 1.0, f1 + 1.0, {"glow": lift, "glow_f": [f0, f1], "beam": true})
		G.build(id, S, T, a)


## The air wing cars opened up: cradles slid out with the plates down, the magazine car's doors up, and every
## pre-packed munition load laid out.
func _air_sheet(dir: String) -> void:
	var cells: Array = []
	var spec := [
		["air_w", {"lift": 0.0, "plates": 1.0, "slide": 1.0}, "UM-7 AIRFRAME CAR - WYVERN - CRADLE SLID OUT ON THE BRIDGE PLATES",
			"WINGS OFF: OUTER PANELS + NACELLES AND TAILPLANES RIDE IN THE FORKABLE RACK IN THE WELL - 3.9 M WIDE"],
		["air_b", {"lift": 0.0, "plates": 1.0, "slide": 1.0}, "UM-7B AIRFRAME CAR - 2 BASILISKS - CRADLE SLID OUT",
			"FOUR WING PANELS IN THE WELL RACK - CHOCKED AND CHAINED ON GEAR RUNWAYS"],
		["drone", {"lift": 0.0, "plates": 1.0, "slide": 0.6}, "UM-7D DRONE CANISTER CAR - CASSETTES SLIDING OUT",
			"4 X 12 SEALED FURIES CANISTERS - RED MUZZLE COVERS - LIFT LUGS - 1 CHAIN MAGAZINE REFILL"],
		["mag", {"lift": 0.0, "doors": 1.0, "door_side": 1.0}, "UM-8 AIR MAGAZINE CAR - DOORS UP AT THE SUPPLY BAY",
			"4 BLAST CELLS - ROOF BLOW-OUT VENTS - ROLLER FLOORS - LOADS RUN ONTO THE DOCK SPURS"]]
	var i := 0
	for e in spec:
		var a: Dictionary = e[1]
		var r := L.render(func(S, T):
			G.guideway(S, T, -10.6, 10.6, {"beam": true})
			G.build(String(e[0]), S, T, a), YAW, 760, 440, Vector2(380, 250), 300 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": e[2], "sub": e[3], "figure": true})
		i += 1
	var kinds := [["wrack", "WYVERN BAY RACK - 2 MISSILES"], ["pod", "GRYPHON SEALED 4-TUBE POD"], ["brack", "BASILISK TRAPEZE RACK"],
		["belt", "CANNON + MINIGUN BELT BOXES"], ["cm", "FLARE + CHAFF CASES"], ["nose_s", "FURIES NOSE - SEEKER"],
		["nose_b", "FURIES NOSE - BOMBLETS"], ["nose_j", "FURIES NOSE - JAMMER"]]
	for k in kinds:
		var r := L.render(func(S, T): G.munition(S, T, 0.0, 0.0, 0.0, String(k[0])), YAW, 380, 260, Vector2(190, 160), 400 + i)
		cells.append({"img": r.img, "pivot": r.pivot, "label": k[1], "sub": "PRE-PACKED LOAD - SIZE PROVISIONAL", "figure": true})
		i += 1
	L.sheet(cells, 2, 6, "G13 MAGLEV - AIR WING CARS AND THEIR LOADS (PROPOSAL - NO GRYPHON OR SERAPH: TOO BIG)",
		dir.path_join("maglev_air_cars.png"), {"grid": true})


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--out="):
			dir = String(x).substr(6)
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	for e in G.CARS:
		var id: String = e[0]
		for lift: float in [1.0, 0.0]:
			var a := {"lift": lift, "ramp": 0.0}
			var r := L.render(_car(id, a), YAW, 760, 420, Vector2(380, 250), 40 + cells.size())
			var sub := ("HOVERING AT THE PLATFORM - TROUGH LIT RED" if lift > 0.5 else "POWER OFF - SETTLED ON ITS STEEL SKIDS")
			cells.append({"img": r.img, "pivot": r.pivot, "label": "%s %s - %s" % [e[1], e[2], e[3]], "sub": sub, "figure": true})
			if lift > 0.5:
				var r2 := L.render(func(S, T): G.build(id, S, T, {"lift": 1.0}), YAW, 760, 420, Vector2(380, 250), 7, false)
				var s := L.silhouette(r2.img)
				sil.append(s)
				outl.append({"img": s, "label": "%s %s" % [e[1], e[2]]})
	L.sheet(cells, 2, 2, "G13 UNDERSTRIKE MAGLEV - THE TEN CARS (PROPOSAL - HOVERING AND POWERED DOWN - SOLDIER FOR SCALE)",
		dir.path_join("maglev_cars.png"), {"grid": true})
	L.sheet(outl, 5, 2, "G13 MAGLEV - HOVERING OUTLINES AT ONE SCALE (NO TROUGH)", dir.path_join("maglev_cars_outlines.png"))
	# a full train: nose + supply + carrier + troop = 74.5 m, fits the 80 m platform
	var tcells: Array = []
	for y: float in [YAW, PI + 0.42]:
		var rt := L.render(func(S, T): G.train(S, T, ["supply", "vehc", "troop"], 38.0, {"lift": 1.0}, -40.0, 41.0, {"beam": true}),
			y, 1500, 760, Vector2(750, 400), 90)
		tcells.append({"img": rt.img, "pivot": rt.pivot, "label": "FULL TRAIN - UM-1 + UM-2 + UM-4 + UM-5 - 74.5 M - HOVERING",
			"sub": "NOSE + 3 CARS FIT THE 80 M PLATFORM - UP TO NOSE + 11 WITH MOVE-UPS", "figure": true})
	L.sheet(tcells, 1, 1, "G13 UNDERSTRIKE MAGLEV - ONE TRAIN AS THE LOGISTICS SYSTEM ASSEMBLES IT (PROPOSAL)",
		dir.path_join("maglev_train.png"), {"grid": true})
	_air_sheet(dir)
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [G.CARS[i][2], G.CARS[j][2]]
	print("G13_MAGLEV_DESIGNS n=%d max_overlap=%s %.2f" % [sil.size(), pair, worst])
	quit()
