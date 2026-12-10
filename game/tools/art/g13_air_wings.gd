extends SceneTree
## G13 slice 5, design round 3: six wing + fold concepts on the Gryphon A body and nose (O.WINGS in
## tools/art/g13_air_option_models.gd), flying and stowed, soldier for scale.
##   godot --headless --path . -s tools/art/g13_air_wings.gd                  # writes docs/g13/contact/air_wings_gryphon.png
## Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var cells: Array = []
	for e in O.WINGS:
		var id: String = e[0]
		for fly: bool in [true, false]:
			var r := L.render(func(S, T): O.build(id, S, T, fly), 0.0, 720, 520, Vector2(360, 330), 90 + cells.size())
			cells.append({"img": r.img, "pivot": r.pivot, "label": "%s - %s" % [e[1], e[2]],
				"sub": ("FLYING: " + String(e[3]) if fly else "STOWED: " + String(e[4])), "figure": true})
	L.sheet(cells, 2, 2, "UA-02 GRYPHON - OPTION A NOSE - 6 WINGS + FOLDS (THE PICK IS REUSED ON THE SERAPH)",
		dir.path_join("air_wings_gryphon.png"), {"grid": true})
	print("G13_AIR_WINGS n=%d" % cells.size())
	quit()
