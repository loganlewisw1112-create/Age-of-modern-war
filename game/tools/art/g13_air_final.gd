extends SceneTree
## G13 slice 5, round 4 (owner 2026-12-08): the approved Gryphon (option A nose, W1 swing wing, realistic tail) in its
## three wing positions, and three Seraphs on the W6 layout (O.SERAPH_W6 in tools/art/g13_air_option_models.gd).
##   godot --headless --path . -s tools/art/g13_air_final.gd                  # writes docs/g13/contact/
## Writes air_gryphon_swing.png, air_seraph_final.png and air_options_seraph_w6.png. Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")


func _init() -> void:
	var dir := "res://docs/g13/contact"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	# [fly, sweep, yaw, fire, line]
	var gry := [[true, 0.0, 0.0, false, "HOVER: 25.2 M WING OUT - 4 MAGLEV AIR PODS - NO FLAME"],
		[true, 0.0, 0.0, true, "FIRING: LAUNCHERS TILT UP 34 DEG - MISSILES CLEAR THE PODS"],
		[true, 0.0, 2.5, true, "FIRING SIDE VIEW: OVER THE FRONT POD + AHEAD OF THE WING"],
		[true, 0.5, 0.0, false, "HIGH-SPEED DASH: WINGS HALF SWEPT (CRUISE IS WINGS OUT)"],
		[false, 1.0, 0.0, false, "STOWED: WINGS OVERSWEPT 77 DEG OVER THE ROOF - 7.9 M"],
		[true, 0.0, 2.5, false, "SIDE VIEW: SMALLER TAIL - FIN 2.2 M + 5.6 M TAILPLANE"]]
	var cells: Array = []
	for g in gry:
		var r := O.render_air(func(S, T): O.gryphon_cell(S, T, g[0], g[1], g[3]), g[2], 720, 520, Vector2(360, 330), 120 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": "UA-02 GRYPHON - SWING WING", "sub": g[4], "figure": true})
	L.sheet(cells, 2, 2, "UA-02 GRYPHON - APPROVED: OPTION A NOSE + 25 M SWING WING + SMALL TAIL + TILTING LAUNCHERS + MAGLEV PODS",
		dir.path_join("air_gryphon_swing.png"), {"grid": true})
	var ser := [[true, 0.0, "FLYING: 4 MAGLEV AIR-LIFT PODS - COLD AIR ONLY - NO FLAME"], [false, 0.0, "LANDED: SIDE DOOR SPLITS + REAR RAMP DOWN"],
		[true, 2.5, "FLYING SIDE VIEW: DEEP RED COILS DRIVE THE FANS - 16 LITTERS"], [false, 2.5, "LANDED SIDE VIEW: REAR RAMP + LITTER RACKS"]]
	cells = []
	for g in ser:
		var r := O.render_air(func(S, T): O.seraph_cell(S, T, g[0]), g[1], 720, 520, Vector2(360, 330), 160 + cells.size())
		cells.append({"img": r.img, "pivot": r.pivot, "label": "UA-04 SERAPH - S1 LIFELINE + GRYPHON COCKPITS", "sub": g[2], "figure": true})
	L.sheet(cells, 2, 2, "UA-04 SERAPH - APPROVED: S1 LIFELINE + GRYPHON COCKPITS + MAGLEV AIR-LIFT PODS (NO FLAME)", dir.path_join("air_seraph_final.png"), {"grid": true})
	cells = []
	for e in O.SERAPH_W6:
		var id: String = e[0]
		for fly: bool in [true, false]:
			var r := O.render_air(func(S, T): O.build(id, S, T, fly), 0.0, 720, 520, Vector2(360, 330), 140 + cells.size())
			cells.append({"img": r.img, "pivot": r.pivot, "label": "%s - %s" % [e[1], e[2]],
				"sub": ("FLYING: " + String(e[3]) if fly else "LANDED: " + String(e[4])), "figure": true})
	L.sheet(cells, 2, 2, "UA-04 SERAPH - HEAVY MEDEVAC ON THE W6 LAYOUT: 3 OPTIONS", dir.path_join("air_options_seraph_w6.png"), {"grid": true})
	print("G13_AIR_FINAL ok")
	quit()
