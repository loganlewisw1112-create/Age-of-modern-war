extends SceneTree
## G13 slice 5 AIR-03..07: design contact sheet for the five UNDERSTRIKE aircraft (docs/g13/AIR_WING_DESIGNS.md).
## One row per aircraft: flying (wings out, lift working) and stowed (wings folded, as it sits in its bay and rides
## the tube), one facing, soldier for scale, on the tile lattice. Design proposals for the owner's review only:
## nothing is written under assets/ and no definitions change.
##   godot --headless --path . -s tools/art/g13_air_designs.gd                # writes docs/g13/contact/
##   godot --headless --path . -s tools/art/g13_air_designs.gd -- --out=<dir>
## Writes air_aircraft.png and air_aircraft_outlines.png (flying outlines at one scale). Prints
## "G13_AIR_DESIGNS n=5 max_overlap=<pair> <value>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var cells: Array = []
	var outl: Array = []
	var sil: Array = []
	var sub_fly := {"ua01": "FLYING: LIFT FAN + TAIL NOZZLE + 2 TIP NACELLES", "ua02": "FLYING: 4 CORNER PODS UP - LAUNCHERS OUT",
		"ua03": "HOVERING HOME: TURBINES DOWN - WINGS OUT", "ua04": "FLYING: 6 BELLY LIFT JETS + 2 CRUISE JETS",
		"ua05": "FLYING: KAMIKAZE / GRENADE / JAMMER"}
	var sub_st := {"ua01": "STOWED: WINGS SWUNG BACK - ABOUT 6 M WIDE", "ua02": "STOWED: OUTER WINGS FOLDED UP - 9 M WIDE",
		"ua03": "STOWED: WINGS TELESCOPED IN - 4.5 M WIDE", "ua04": "STOWED: WING TURNED ON ITS RING - 5 M WIDE",
		"ua05": "STOWED: WINGS BACK - BESIDE ITS 0.5 M TUBE"}
	for e in A.LIST:
		var id: String = e[0]
		for fly: bool in [true, false]:
			var r := L.render(func(S, T): A.build(id, S, T, fly), 0.0, 640, 480, Vector2(320, 300), 30 + cells.size())
			cells.append({"img": r.img, "pivot": r.pivot, "label": "%s %s - %s" % [e[1], e[2], e[3]],
				"sub": String(sub_fly[id] if fly else sub_st[id]), "figure": true})
			if fly:
				var s := L.silhouette(r.img)
				sil.append(s)
				outl.append({"img": s, "label": "%s %s" % [e[1], e[2]]})
	L.sheet(cells, 2, 2, "G13 UNDERGROUND AIR WING - THE FIVE AIRCRAFT (PROPOSAL - FLYING AND STOWED - SOLDIER FOR SCALE)",
		dir.path_join("air_aircraft.png"), {"grid": true})
	L.sheet(outl, 5, 1, "G13 AIR WING - FLYING OUTLINES AT ONE SCALE", dir.path_join("air_aircraft_outlines.png"))
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [A.LIST[i][2], A.LIST[j][2]]
	print("G13_AIR_DESIGNS n=%d max_overlap=%s %.2f" % [sil.size(), pair, worst])
	quit()
