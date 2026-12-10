extends SceneTree
const Movement = preload("res://sim/systems/movement.gd")
const General = preload("res://sim/ai/general.gd")
## REGRESS7-7 probe: test_gen61 infil scenario per seed (R77_SEEDS="1,2,3"), logs op phases, shots at / by the
## raid team (shooter def, pos, dist), raid posture. R77_V=1 adds per-200-tick posture lines. Not a test.
func _init() -> void:
	var seeds := String(OS.get_environment("R77_SEEDS")) if OS.get_environment("R77_SEEDS") != "" else "1"
	var verbose := OS.get_environment("R77_V") == "1"
	for sv in seeds.split(","):
		_one(int(sv), verbose)
	quit()

func _one(seed: int, verbose: bool) -> void:
	var T = load("res://tests/test_gen61.gd").new()
	var w: SimWorld = T.make_world({"seed": seed})
	w.ai_state = {}
	var t: PackedByteArray = w.map.terrain
	for y in range(0, 26):
		for x in range(22, 74):
			t[y * int(w.map.w) + x] = Terrain.GRASS
	w.map.terrain = t
	Movement.rebuild_nav(w)
	for fid in [0, 1]:
		var f: Dictionary = w.factions[fid]
		f.stage = 8
		f.credits = T.BIG
		f.stock.salvage = T.BIG
		f.stock.ore = T.BIG
	for e in w.units_of(1):
		T._face_away(w, int(e.id))
	var ids: Array = T._squad(w, 0, 4, Vector2(40.5, 12.5))
	var art := ""
	for d in Content.ids("units"):
		if T.U.is_artillery(String(d)) and T.U.available(w, 1, String(d)) and not T.U.is_air(String(d)):
			art = String(d)
			break
	var tgt := w.spawn_unit(art, 1, Vector2(54.5, 12.5))
	T._face_away(w, tgt)
	T._squad(w, 1, 2, Vector2(55.5, 14.5))
	T._auto(w, 0, {"units": ids}, "specops")
	var last := ""
	var idset := {}
	for id in ids:
		idset[int(id)] = true
	var shots_at := 0
	var by_ph := {}
	var shots_by := 0
	print("=== seed %d map %dx%d" % [seed, int(w.map.w), int(w.map.h)])
	var res := "running"
	for i in 8400:
		w.step()
		for ev in w.events:
			if String(ev.type) == "ShotFired":
				if idset.has(int(ev.target)):
					shots_at += 1
					var phn := String(T._gen(w).get("op", {}).get("phase", "-")) if String(T._gen(w).get("op", {}).get("type", "")) == "infil" else "other"
					by_ph[phn] = int(by_ph.get(phn, 0)) + 1
					var sh = w.entities.get(int(ev.shooter))
					if shots_at <= 6 or ["in", "hit", "out", "home"].has(String(T._gen(w).get("op", {}).get("phase", ""))):
						var tt = w.entities.get(int(ev.target))
						print("  t=%d SHOT AT %d by %d %s at %s facing %.0f dist %.1f hit=%s" % [w.tick, int(ev.target), int(ev.shooter),
							String(sh.def) if sh != null else "?", str(sh.pos) if sh != null else "?", rad_to_deg(float(sh.get("facing", 0.0))) if sh != null else 0.0,
							Vector2(sh.pos).distance_to(Vector2(tt.pos)) if sh != null and tt != null else -1.0, str(ev.hit)])
				elif idset.has(int(ev.shooter)):
					shots_by += 1
					if shots_by <= 3:
						var tg = w.entities.get(int(ev.target))
						print("  t=%d SHOT BY %d at %d %s" % [w.tick, int(ev.shooter), int(ev.target), String(tg.def) if tg != null else "?"])
		var g: Dictionary = T._gen(w)
		var op: Dictionary = g.get("op", {})
		var s := "%s/%s hist=%s" % [String(op.get("type", "-")), String(op.get("phase", "-")), str((g.get("hist", []) as Array).map(func(h): return "%s:%s" % [h.type, str(h.ok)]))]
		if verbose and w.tick % 200 == 0:
			var pq := []
			for id in ids:
				var e = w.entities.get(int(id))
				if e != null:
					pq.append("%d(%.0f,%.0f g%d p%s m%s hf%s)" % [int(id), e.pos.x, e.pos.y, int(e.get("gait", 0)), str(bool(e.get("prone", false))), str(bool(e.get("moving", false))), str(e.get("stance", ""))])
			print("    t=%d %s" % [w.tick, str(pq)])
		if s != last:
			var pp := []
			for id in ids:
				var e = w.entities.get(int(id))
				pp.append("%d(%.0f,%.0f)" % [int(id), e.pos.x, e.pos.y] if e != null else "x")
			print("t=%d %s own=%s path_in=%s wp_in=%s wp_out=%s tgt=%s log=%s" % [w.tick, s, str(pp), str(op.get("path_in", "")), str(op.get("wp_in", "")), str(op.get("wp_out", "")), str(op.get("tgt", "")), str((T._slot(w, 0).get("log", []) as Array).slice(-1))])
			last = s
			if String(op.get("phase", "")) == "in" or String(op.get("phase", "")) == "form":
				var en := []
				for e in w.units_of(1):
					en.append("%d %s (%.0f,%.0f) f%.0f sight%s" % [int(e.id), String(e.def), e.pos.x, e.pos.y, rad_to_deg(float(e.get("facing", 0.0))), str(Content.unit(String(e.def)).get("sight", "?"))])
				print("    enemy: %s p0=%s bel=%s" % [str(en), str(op.get("p0", "")), str(General.belief(w, 0).map(func(b): return "%d %s %s" % [int(b.id), String(b.def), str(b.pos)]))])
		var hist: Array = g.get("hist", [])
		if not hist.is_empty() and String(hist.back().type) == "infil":
			res = "infil ok=%s" % str(hist.back().ok)
			break
	var surv := 0
	for id in ids:
		if w.entities.has(int(id)):
			surv += 1
	print("RESULT seed %d: %s at t=%d survivors %d/4 shots_at=%d shots_by=%d shots_at_by_phase=%s" % [seed, res, w.tick, surv, shots_at, shots_by, str(by_ph)])
