extends SceneTree
## REGRESS7-4 debug: test_gen61::test_infil_exfil_returns_by_a_different_route (not a test).
const U = preload("res://sim/ai/ai_util.gd")
func _init() -> void:
	var T = load("res://tests/test_gen61.gd").new()
	var w: SimWorld = T._world()
	var ids: Array = T._squad(w, 0, 4, Vector2(40.5, 12.5))
	var art := ""
	for d in Content.ids("units"):
		if U.is_artillery(String(d)) and U.available(w, 1, String(d)) and not U.is_air(String(d)):
			art = String(d)
			break
	var tgt := w.spawn_unit(art, 1, Vector2(54.5, 12.5))
	var en: Array = T._squad(w, 1, 2, Vector2(55.5, 14.5))
	print("art=%s map=%dx%d" % [art, int(w.map.w), int(w.map.h)])
	var evs: Array = T._auto(w, 0, {"units": ids}, "specops")
	var lastph := ""
	for i in 8000:
		w.step()
		for ev in w.events:
			var ty := String(ev.type)
			if ty == "AiGeneralOp" or ty == "Wound" or ty == "EntityDestroyed" or ty == "Unconscious":
				print("t=%d %s %s" % [w.tick, ty, str(ev).substr(0, 260)])
		var g: Dictionary = T._gen(w)
		var op: Dictionary = g.get("op", {})
		var ph := "%s/%s" % [String(op.get("type", "")), String(op.get("phase", ""))]
		if ph != lastph or w.tick % 400 == 0:
			lastph = ph
			var ps := []
			for id in ids:
				if w.entities.has(int(id)):
					var e: Dictionary = w.entities[int(id)]
					ps.append("%d@(%.0f,%.0f)%s hp%.0f o=%s" % [int(id), e.pos.x, e.pos.y, "M" if bool(e.get("moving", false)) else "", float(e.hp), String(e.order.get("type", ""))])
			print("t=%d phase=%s wp_in=%s wp_out=%s rally=%s units=%s" % [w.tick, ph, str(op.get("wp_in")), str(op.get("wp_out")), str(op.get("rally")), str(ps)])
		if not (g.get("hist", []) as Array).is_empty() and String(g.hist.back().type) == "infil":
			print("END hist=%s" % str(g.hist.back()))
			print("log=%s" % str((g.get("log", []) as Array).slice(-8)))
			break
	quit()
