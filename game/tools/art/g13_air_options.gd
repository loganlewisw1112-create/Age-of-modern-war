extends SceneTree
## G13 slice 5, design round 2: option sheets for the owner to pick from (tools/art/g13_air_option_models.gd). One
## sheet per aircraft (Gryphon, Seraph, Furies), one row per option: flying and stowed, soldier for scale.
##   godot --headless --path . -s tools/art/g13_air_options.gd                # writes docs/g13/contact/
## Writes air_options_gryphon.png, air_options_seraph.png, air_options_furies.png (--only=<name> for one). Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var sets := [["gryphon", "UA-02 GRYPHON - ASSAULT TRANSPORT - NEW WING + FOLD + NOSE: 3 OPTIONS", O.GRYPHON],
		["seraph", "UA-04 SERAPH - HEAVY MEDEVAC - FULL REDESIGN: 3 OPTIONS", O.SERAPH],
		["furies", "UA-05 FURIES - DRONE SWARM - FULL REDESIGN: 3 OPTIONS (3X REAL SIZE)", O.FURIES]]
	var only := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--only="):
			only = String(a).substr(7)
	for st in sets:
		if only != "" and st[0] != only:
			continue
		var cells: Array = []
		for e in st[2]:
			var id: String = e[0]
			for fly: bool in [true, false]:
				var r := O.render_air(func(S, T): O.build(id, S, T, fly), 0.0, 720, 520, Vector2(360, 330), 60 + cells.size())
				cells.append({"img": r.img, "pivot": r.pivot, "label": "OPTION %s - %s" % [e[1], e[2]],
					"sub": ("FLYING: " + String(e[3]) if fly else "STOWED: " + String(e[4])), "figure": true})
		L.sheet(cells, 2, 2, String(st[1]), dir.path_join("air_options_%s.png" % st[0]), {"grid": true})
		print("G13_AIR_OPTIONS %s n=%d" % [st[0], cells.size()])
	quit()
