extends SceneTree
## Driver of tests/test_card_rows13.gd: the real main scene of the slice 4 practice match in a 1280x720 window, the borer on the empty floor of Bunker 1 picked
## (the fullest card there is), then the same floor held by raiders with its stairs down. Prints for each: how many buttons show, where the lowest one ends, where
## the panel ends (canvas pixels), whether the card scrolls, and every button that is cut off or smaller than its text.
var main
var n := 0
var step := 0
var at := 0


func _initialize() -> void:
	main = load("res://presentation/main.tscn").instantiate()
	root.add_child(main)


func _rep(what: String) -> void:
	var h = main.hud
	var shown: Array = h._card_grid.get_children().filter(func(c): return c is Button and c.visible)
	var panel: Rect2 = h.layer.root.get_node("BottomPanel").get_global_rect()
	var room: Rect2 = h._card_scroll.get_global_rect()
	var low := 0.0
	var bad: Array = []
	for b in shown:
		var r: Rect2 = b.get_global_rect()
		low = maxf(low, r.end.y)
		if r.end.y > room.end.y + 0.5 or r.end.x > room.end.x + 0.5 or b.get_combined_minimum_size().y > b.size.y + 0.5:
			bad.append(String(b.text).replace("\n", "|"))
	print("ROWS ", JSON.stringify({"what": what, "window": [root.size.x, root.size.y], "shown": shown.size(), "columns": h._card_grid.columns, "low": low, "panel": panel.end.y,
		"canvas": h.layer.root.size.y, "scrolls": h._card_scroll.get_v_scroll_bar().visible, "bad": bad}))


func _process(_d: float) -> bool:
	n += 1
	if root.size != Vector2i(1280, 720): root.size = Vector2i(1280, 720)   # headless starts at 64 x 64
	if main.match_view == null or main.hud == null: return false
	var mv = main.match_view
	mv.paused = true   # no match time passes: no replay is kept
	if n < 60 or n < at + 40: return false
	var w = mv._world
	var a: Dictionary = w.entities[int(w.sys_state.network13.practice.s4.a)]
	var Under = load("res://sim/systems/understrike11.gd")
	for i in a.understrike_floors.size():
		var f: Dictionary = a.understrike_floors[i]
		var borers: Array = f.get("vehicles", []).filter(func(u): return Under.is_borer(String(u.def)))
		if borers.is_empty() or not (f.get("room", {}) as Dictionary).is_empty(): continue
		var view = mv.under_switch.floor_view
		at = n
		match step:
			0: mv.under_switch.enter(int(a.id), i)
			1:
				view.selection = [int(borers[0].id)]
				view.selection_changed.emit(view.selection.duplicate())
			2:
				_rep("picked")
				f.occupied_by = 1
				f.blockage = {"since": w.tick}
			3:
				_rep("held")
				quit()
		step += 1
		return false
	print("ROWS none: no borer on an empty floor of Bunker 1")
	quit()
	return false
