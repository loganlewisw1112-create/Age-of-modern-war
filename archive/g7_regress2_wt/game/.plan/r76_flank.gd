extends SceneTree
## REGRESS7-6 debug: test_gen61::test_deliberate_attack_flanks timeline (op type/phase/status, unit counts). Not a test.
func _init() -> void:
	var T = load("res://tests/test_gen61.gd").new()
	var w: SimWorld = T._world()
	var ids: Array = T._squad(w, 0, 9, Vector2(40.5, 11.5))
	var foes: Array = T._squad(w, 1, 2, Vector2(54.5, 12.5))
	w.spawn_building("depot", 1, Vector2i(56, 13), true)
	var evs: Array = T._auto(w, 0, {"units": ids}, "combined")
	var last := ""
	for i in 2500:
		w.step()
		var g: Dictionary = T._gen(w)
		var op: Dictionary = g.get("op", {})
		var s := "%s/%s flank=%s status=%s" % [String(op.get("type", "-")), String(op.get("phase", "-")), str(g.get("last_flank_deg", 0.0)), String(g.get("status", ""))]
		for e in w.events:
			if String(e.type) in ["EntityDestroyed", "Wound", "Down"]:
				print("  t=%d %s id=%s owner=%s %s" % [w.tick, String(e.type), str(e.get("id", e.get("target", "?"))), str(e.get("owner", "?")), str(e.get("cause", e.get("zone", "")))])
		if OS.has_environment("R76_BEL") and w.tick % 40 == 0 and w.tick >= 520 and w.tick <= 1100:
			var Gn = load("res://sim/ai/general.gd")
			var bl := []
			for b in Gn.belief(w, 0):
				bl.append("%d@(%.0f,%.0f)%s" % [int(b.id), b.pos.x, b.pos.y, "A" if bool(b.get("air", false)) else ""])
			var pp := []
			for id in ids:
				var e = w.entities.get(int(id))
				if e != null:
					pp.append("%d(%.0f,%.0f)%s%s" % [int(id), e.pos.x, e.pos.y, "D" if bool(e.get("wounded", false)) else "", "o" if int(e.get("wooa", 0)) > w.tick else ""])
			print("   t=%d bel=%s own=%s op_t0=%s tgt=%s" % [w.tick, str(bl), str(pp), str(op.get("t0", "-")), str(op.get("tgt", "-"))])
		if OS.has_environment("R76_STUCK") and (w.tick % 50 == 0 and w.tick <= 600 or w.tick == 3):
			for id in [ids[1], ids[4], ids[0]]:
				var e = w.entities.get(int(id))
				if e == null:
					continue
				var ks := []
				for k in ["pos", "order", "moving", "target", "stance", "mvm", "wz", "wooa", "facing", "sq_gait", "gait", "path_goal", "goal"]:
					if e.has(k):
						ks.append("%s=%s" % [k, str(e[k]).substr(0, 90)])
				print("   S t=%d id=%d %s pathn=%d" % [w.tick, int(id), " ".join(ks), (e.get("path", []) as Array).size()])
		if s != last:
			var a0 := 0
			var a1 := 0
			for id in ids:
				a0 += 1 if w.entities.has(int(id)) else 0
			for id in foes:
				a1 += 1 if w.entities.has(int(id)) else 0
			print("t=%d alive0=%d alive1=%d %s" % [w.tick, a0, a1, s])
			last = s
	quit()
