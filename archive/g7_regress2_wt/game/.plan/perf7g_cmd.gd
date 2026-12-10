extends SceneTree
## PERF7G: cost of the bench's tick-1 attack_move (2 x ~1000 units to the centre) in the sim_ab7 scene.
## Times the Movement.apply_command pieces on the exact pending commands, then the real apply (G7 tree; G6.1 skips F7).
const Bench = preload("res://tools/scale_bench.gd")


func _init() -> void:
	var Mv = load("res://sim/systems/movement.gd")
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	w.tick += 1
	var has_f7 := ResourceLoader.exists("res://sim/systems/formations7.gd")
	var F7 = load("res://sim/systems/formations7.gd") if has_f7 else null
	for c in w.pending.duplicate():
		var cmd: Dictionary = c.duplicate(true)
		var units := []
		for id in cmd.unit_ids:
			units.append(w.entities[int(id)])
		units.sort_custom(func(a, b) -> bool:
			var pa: Vector2 = a.pos
			var pb: Vector2 = b.pos
			if pa.y != pb.y:
				return pa.y < pb.y
			if pa.x != pb.x:
				return pa.x < pb.x
			return int(a.id) < int(b.id))
		var target: Vector2 = cmd.target
		var t := {}
		var a := Time.get_ticks_usec()
		if has_f7:
			Mv._player_default_form(w, units, target, cmd)
		t["default_form"] = Time.get_ticks_usec() - a
		if has_f7:
			var form: String = F7.canon(F7.form_of(units[0]))
			t["form=" + form] = 0
			var cen := Vector2.ZERO
			for e in units:
				cen += Vector2(e.pos)
			cen /= float(units.size())
			var fwd: Vector2 = (target - cen).normalized()
			var side := Vector2(-fwd.y, fwd.x)
			var team = Mv._qteam(w, units[0])
			var pass_fn := func(cc: Vector2i, veh: bool) -> bool: return Mv.is_passable(w, cc, "vehicle" if veh else "foot", team)
			var near_fn := func(cc: Vector2i, veh: bool) -> Vector2i: return Mv.nearest_free_cell(w, cc, "vehicle" if veh else "foot", team)
			a = Time.get_ticks_usec()
			var mult: float = F7.env_mult(w, units, target)
			t["env_mult"] = Time.get_ticks_usec() - a
			var cf: Dictionary = F7.cfg()
			var sp: float = maxf(F7.base_sp(form, false) * mult, float(cf.foot_min_sp))
			var stag := float(cf.stagger_foot) * maxf(mult, 1.0)
			a = Time.get_ticks_usec()
			var loc: Array = F7.local_slots(units.size(), form, sp, stag)
			t["local_slots"] = Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			var fits: bool = F7._fits(w, loc[0], target, side, false, pass_fn)
			t["fits=" + str(fits)] = Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			var tg: Vector2 = F7.fit_in_map(w, loc[0], target, fwd, side)
			var pts := []
			for q in loc[0]:
				pts.append(F7._clampv(w, tg + side * (q as Vector2).x + fwd * (q as Vector2).y))
			t["fit_in_map"] = Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			F7._pull_forward(w, pts, tg, fwd, false, pass_fn)
			t["pull_forward"] = Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			F7.fit(w, pts, false, fwd, pass_fn, near_fn, units.size() <= 24)
			t["fit"] = Time.get_ticks_usec() - a
			a = Time.get_ticks_usec()
			F7.assign(units, pts, loc[1])
			t["assign"] = Time.get_ticks_usec() - a
		a = Time.get_ticks_usec()
		var slots: Array = Mv.formation_slots(w, units, target)
		t["formation_slots_total"] = Time.get_ticks_usec() - a
		a = Time.get_ticks_usec()
		var gf = Mv._group_flows(w, units, target)
		t["group_flows"] = Time.get_ticks_usec() - a
		a = Time.get_ticks_usec()
		Mv.apply_command(w, c)
		t["apply_command_real"] = Time.get_ticks_usec() - a
		var s := ""
		for k in t:
			s += " %s=%.1fms" % [k, t[k] / 1000.0]
		print("PERF7G_CMD issuer=%d n=%d%s" % [int(cmd.issuer), units.size(), s])
	quit(0)
