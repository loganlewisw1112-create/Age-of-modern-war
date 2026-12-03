extends SceneTree
## G12 no pop-cap skirmish: how the sim tick time grows with army size in an uncapped match.
##   godot --headless --path . -s tools/perf/supply12_probe.gd -- [--sizes=200,400,800] [--ticks=600]
## For each size: an uncapped match with a live AI opponent, that many player units (a mix of infantry and tanks)
## ordered to attack-move on the enemy HQ, then the mean and worst tick time over the run.

func _init() -> void:
	var sizes := [200, 400, 800]
	var ticks := 600
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--sizes="):
			sizes = Array(String(a).substr(8).split(",")).map(func(x): return int(x))
		elif String(a).begins_with("--ticks="):
			ticks = int(String(a).substr(8))
	for n in sizes:
		var c := SimWorld.default_config()
		c.supply = "uncapped"
		var w := SimWorld.new_match(c)
		var hq: Dictionary = w.buildings_of(0, "hq")[0]
		var foe: Dictionary = w.buildings_of(1, "hq")[0]
		var ids: Array = []
		var k := 0
		var ring := 3
		while ids.size() < n and ring < 60:
			for cell in SimWorld.Construction.ring_cells(hq.cell, int(hq.size), ring):
				if ids.size() >= n:
					break
				var def := "mbt" if k % 5 == 0 else "rifleman"
				if w.in_bounds(cell) and SimWorld.Movement.is_passable(w, cell, String(Content.unit(def).move_class)):
					ids.append(w.spawn_unit(def, 0, Vector2(cell) + Vector2(0.5, 0.5)))
					k += 1
			ring += 1
		w.step()
		var r := w.submit({"type": "attack_move", "issuer": 0, "unit_ids": ids, "target": Vector2(foe.pos)})
		var total := 0
		var worst := 0
		for i in ticks:
			var t0 := Time.get_ticks_usec()
			w.step()
			var dt := Time.get_ticks_usec() - t0
			total += dt
			worst = maxi(worst, dt)
		print("SUPPLY12_PROBE units=%d placed=%d order_ok=%s pop=%d cap=%d ai_pop=%d mean_ms=%.2f worst_ms=%.1f ticks=%d" % [n, ids.size(), str(r.ok),
			int(w.factions[0].pop), int(w.factions[0].pop_cap), int(w.factions[1].pop), total / 1000.0 / ticks, worst / 1000.0, ticks])
	quit(0)
