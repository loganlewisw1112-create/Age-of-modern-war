extends SceneTree
## G13 slice 5: three Gryphon under-wing options (O.UNDERWING in tools/art/g13_air_option_models.gd), each in hover with
## the wings out, fast cruise half swept (pylons swivel to keep pointing forward) and stowed (stores retracted flush).
##   godot --headless --path . -s tools/art/g13_air_underwing.gd              # writes docs/g13/contact/air_options_gryphon_underwing.png
## Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var states := [[true, 0.0, "HOVER: WINGS OUT - STORES DROPPED"], [true, 0.5, "CRUISE HALF SWEPT: PYLONS SWIVEL TO KEEP POINTING FORWARD"],
		[false, 1.0, "STOWED: STORES RETRACT FLUSH INTO THE WINGS"]]
	var cells: Array = []
	for e in O.UNDERWING:
		for st in states:
			var r := L.render(func(S, T): O.gryphon_cell(S, T, st[0], st[1], false, e[0]), 0.0, 720, 520, Vector2(360, 330), 200 + cells.size())
			cells.append({"img": r.img, "pivot": r.pivot, "label": "%s - %s" % [e[1], e[2]], "sub": st[2], "figure": true})
	L.sheet(cells, 3, 2, "UA-02 GRYPHON - UNDER-WING OPTIONS: ENGINES / MISSILES + CHAFF / BOTH", dir.path_join("air_options_gryphon_underwing.png"), {"grid": true})
	print("G13_AIR_UNDERWING n=%d" % cells.size())
	quit()
