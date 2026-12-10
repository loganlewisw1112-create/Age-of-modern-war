extends SceneTree
func _case(T, Combat, act: bool, d: float, ticks: int) -> Array:
	Combat.native_act = act
	var w = T.make_world()
	w.ai_state = {}
	var base := Vector2.ZERO
	for id in w.entities:
		if int(w.entities[id].owner) == 0 and String(w.entities[id].get("kind", "")) == "building":
			base = Vector2(w.entities[id].pos)
			break
	var mover = w.spawn_unit("mbt", 0, base + Vector2(10, 18))
	w.spawn_unit("mbt", 1, base + Vector2(10 + d, 18))
	w.submit({"type": "attack_move", "issuer": 0, "unit_ids": [mover], "target": base + Vector2(10 + d + 8, 18)})
	var first := -1
	for k in ticks:
		w.run_ticks(1)
		if first < 0 and w.entities.has(mover) and (w.entities[mover].order as Dictionary).has("engaged"):
			first = k + 1
	Combat.native_act = true
	var kt := ""
	if w.entities.has(mover):
		for k in (w.entities[mover].order as Dictionary).keys():
			if str(k) == "engaged":
				kt = type_string(typeof(k))
	return [w.state_hash(), first, kt]
func _init() -> void:
	var Combat = load("res://sim/systems/combat.gd")
	var T = load("res://tests/test_perfsim71.gd").new()
	for d in [7.0, 10.0, 13.0, 16.0, 20.0, 25.0]:
		var a = _case(T, Combat, true, d, 60)
		var b = _case(T, Combat, false, d, 60)
		print("ENG d=%d same=%s first_on=%d first_off=%d keytype_on=%s off=%s" % [d, str(a[0] == b[0]), a[1], b[1], a[2], b[2]])
	quit()
