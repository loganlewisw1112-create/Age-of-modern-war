extends SceneTree
## Where _apply_due_commands spends its time (per command type and stage), 2k fight 600t.
const Bench = preload("res://tools/scale_bench.gd")
func _init() -> void:
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	var acc := {}
	var cnt := {}
	for i in 600:
		Bench.pre_tick(st, i)
		w.tick += 1
		w.events = []
		var due := []
		var later := []
		for c in w.pending:
			if int(c.tick) <= w.tick: due.append(c)
			else: later.append(c)
		w.pending = later
		due.sort_custom(func(a, b): return int(a.id) < int(b.id))
		for c in due:
			var ty := String(c.type)
			var a := Time.get_ticks_usec()
			var reason: String = w._common_validate(c)
			if reason == "": reason = w.COMMANDS[c.type].validate_command(w, c)
			acc[ty + ".validate"] = acc.get(ty + ".validate", 0) + Time.get_ticks_usec() - a
			if reason != "": continue
			a = Time.get_ticks_usec()
			w.COMMANDS[c.type].apply_command(w, c)
			acc[ty + ".apply"] = acc.get(ty + ".apply", 0) + Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			w.AiCommand.on_applied(w, c)
			acc[ty + ".aicmd"] = acc.get(ty + ".aicmd", 0) + Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			if w.DIRECT_ORDERS.has(ty):
				w.Ops.on_direct_order(w, c)
			acc[ty + ".ops"] = acc.get(ty + ".ops", 0) + Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			if w.DIRECT_ORDERS.has(ty) or ty == "set_formation":
				w.SquadAI.on_direct_order(w, c)
			acc[ty + ".squad"] = acc.get(ty + ".squad", 0) + Time.get_ticks_usec() - a
			cnt[ty] = cnt.get(ty, 0) + 1
		for sys in w.SYSTEM_ORDER:
			sys.tick(w)
		w.Ops.prune(w)
	var ks := acc.keys(); ks.sort_custom(func(x, y): return acc[x] > acc[y])
	print("PROF7C counts ", cnt)
	for k in ks:
		if acc[k] > 3000: print("PROF7C %-34s %.3f ms/tick" % [k, acc[k] / 600000.0])
	quit(0)
