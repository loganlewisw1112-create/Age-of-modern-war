extends SceneTree
## REGRESS7-6 debug: test_gen61::test_infil_exfil_returns_by_a_different_route op timeline. Not a test.
func _init() -> void:
	var T = load("res://tests/test_gen61.gd").new()
	var w: SimWorld = T._world()
	var ids: Array = T._squad(w, 0, 4, Vector2(40.5, 12.5))
	var art := ""
	for d in Content.ids("units"):
		if T.U.is_artillery(String(d)) and T.U.available(w, 1, String(d)) and not T.U.is_air(String(d)):
			art = String(d)
			break
	var tgt := w.spawn_unit(art, 1, Vector2(54.5, 12.5))
	pass
	T._squad(w, 1, 2, Vector2(55.5, 14.5))
	T._auto(w, 0, {"units": ids}, "specops")
	var last := ""
	for i in 8400:
		w.step()
		var g: Dictionary = T._gen(w)
		var op: Dictionary = g.get("op", {})
		var s := "%s/%s hist=%s" % [String(op.get("type", "-")), String(op.get("phase", "-")), str((g.get("hist", []) as Array).map(func(h): return "%s:%s" % [h.type, str(h.ok)]))]
		if s != last:
			var pp := []
			for id in ids:
				var e = w.entities.get(int(id))
				pp.append("%d(%.0f,%.0f)" % [int(id), e.pos.x, e.pos.y] if e != null else "x")
			print("t=%d %s own=%s log=%s" % [w.tick, s, str(pp), str((T._slot(w, 0).get("log", []) as Array).slice(-1))])
			last = s
	quit()
