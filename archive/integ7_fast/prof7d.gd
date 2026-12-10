extends SceneTree
## Split Movement.apply_command (attack_move) into stages, first 2 commands of the 2k fight bench.
const Bench = preload("res://tools/scale_bench.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Fortify = preload("res://sim/systems/fortify.gd")
func _init() -> void:
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	for i in 600:
		Bench.pre_tick(st, i)
		var due := []
		for c in w.pending:
			if int(c.tick) <= w.tick + 1: due.append(c)
		if due.size() > 0:
			for cmd in due:
				var units := []
				for id in cmd.get("unit_ids", []):
					var e = w.entities.get(int(id))
					if e != null and e.kind == "unit": units.append(e)
				var target: Vector2 = Movement._cmd_target(cmd)
				var t := Time.get_ticks_usec()
				Movement._player_default_form(w, units, target, cmd)
				var t1 := Time.get_ticks_usec()
				var slots = Movement.formation_slots(w, units, target)
				var t2 := Time.get_ticks_usec()
				var breach: bool = not w.ai_state.has(int(cmd.get("issuer", -1)))
				var cr := 0
				for e in units:
					if breach and not Movement.can_reach(w, e, target): cr += 1
				var t3 := Time.get_ticks_usec()
				print("PROF7D tick=%d units=%d breach=%s default_form=%.1fms slots=%.1fms can_reach_loop=%.1fms unreachable=%d" % [i, units.size(), str(breach), (t1 - t) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, cr])
			break
		w.step()
	quit(0)
