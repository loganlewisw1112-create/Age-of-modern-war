extends SceneTree
## Driver of tests/test_card_width13.gd (B-030): the real main scene, a bunker floor open, UI scale 100 -> 150 -> 75 -> 100 %.
## Prints one FIT line per step: canvas width, bottom panel width, over=true when the panel runs off the screen.
var main
var n := 0
var step := 0
var at := 0
var tag := "x"
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--outdir="): out = a.trim_prefix("--outdir=")
	main = load("res://presentation/main.tscn").instantiate()
	root.add_child(main)
func rep(what: String) -> void:
	var h = main.hud
	var bp = h.layer.root.get_node_or_null("BottomPanel")
	print("FIT %s %s canvas=%s panel=%s pos=%s min=%s cols=%d over=%s" % [tag, what, h.layer.root.size.x, bp.size.x, bp.position.x, bp.get_combined_minimum_size().x, h._card_grid.columns, bp.position.x + bp.size.x > h.layer.root.size.x + 0.5])
func _process(_d: float) -> bool:
	n += 1
	if root.size != Vector2i(1600, 900): root.size = Vector2i(1600, 900)   # headless starts at 64 x 64
	if main.match_view == null or main.hud == null: return false
	var mv = main.match_view
	mv.paused = true   # no match time passes: no replay is kept
	if n < 60: return false
	var w = mv._world
	if step == 0:
		for id in w.entities:
			var e: Dictionary = w.entities[id]
			if int(e.get("owner", -1)) == 0 and e.has("understrike_floors") and not e.understrike_floors.is_empty():
				mv.under_switch.enter(int(id), 0)
				print("entered ", id, " floors ", e.understrike_floors.size())
				break
		step = 1; at = n
	elif step == 1 and n > at + 60:
		rep("open-1.0"); main._set_ui_scale(1.5); step = 2; at = n
	elif step == 2 and n > at + 60:
		rep("to-1.5"); if out != "": root.get_texture().get_image().save_png(out + "/scale-" + tag + "-15.png")
		main._set_ui_scale(0.75); step = 3; at = n
	elif step == 3 and n > at + 60:
		rep("to-0.75"); main._set_ui_scale(1.0); step = 4; at = n
	elif step == 4 and n > at + 60:
		rep("back-1.0"); quit()
	return false
