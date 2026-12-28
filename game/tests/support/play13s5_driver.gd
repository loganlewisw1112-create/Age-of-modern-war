extends SceneTree
## Driver of tests/test_play13s5.gd: the real main scene with the launcher's own arguments. Prints which match came up: tick, hash, the rules that are on.
var main
var n := 0


func _initialize() -> void:
	main = load("res://presentation/main.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	n += 1
	if main.match_view == null or main.hud == null:
		if n > 2000:
			print("PLAY {}")
			quit(1)
		return false
	main.match_view.paused = true   # no match time passes: no replay is kept
	if n < 60:
		return false
	var w = main.match_view._world
	print("PLAY ", JSON.stringify({"tick": w.tick, "hash": w.state_hash(), "human": String(w.factions[0].faction_def), "machine": String(w.factions[1].faction_def), "ai": bool(w.cfg.sides[1].ai), "cfg": w.cfg}))
	quit()
	return true
