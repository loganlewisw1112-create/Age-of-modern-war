extends SceneTree
## PERF7H: per-step cost of the drain's path pieces on the queued requests at tick N (both trees, pure calls).
const Bench = preload("res://tools/scale_bench.gd")


func _init() -> void:
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	var Mv = load("res://sim/systems/movement.gd")
	for i in 5:
		Bench.pre_tick(st, i)
		w.step()
	var q: Array = w.sys_state.movement.queue
	var acc := {"resolve": 0, "line": 0, "flow": 0, "fpath": 0, "compute": 0}
	var n := {"resolve": 0, "line": 0, "flow": 0, "fpath": 0, "compute": 0, "fp_empty": 0, "plen": 0}
	var native = Mv._native(w)
	var fx := {"fp": 0, "npts": 0, "far": 0, "loop": 0, "lc_calls": 0, "tails": 0, "astar": 0, "tail_len": 0}
	for req in q.slice(0, 400):
		var e = w.entities.get(int(req.id))
		if e == null:
			continue
		var a := Time.get_ticks_usec()
		var r: Dictionary = Mv._resolve(w, e, req.goal)
		acc.resolve += Time.get_ticks_usec() - a; n.resolve += 1
		if not r.ok:
			continue
		var mc: String = Mv.move_class(e)
		var tm: int = Mv._qteam(w, e)
		a = Time.get_ticks_usec()
		var lc: bool = r.cell == r.start or Mv._line_clear(w, mc, e.pos, r.pos, tm)
		acc.line += Time.get_ticks_usec() - a; n.line += 1
		if lc:
			continue
		if native != null and req.has("fx"):
			a = Time.get_ticks_usec()
			var h: int = native.flow(Vector2i(int(req.fx), int(req.fy)), Mv._key(mc, tm))
			acc.flow += Time.get_ticks_usec() - a; n.flow += 1
			a = Time.get_ticks_usec()
			var fp: Array = Mv._flow_path(w, mc, h, r.start, r.cell, r.pos, tm)
			acc.fpath += Time.get_ticks_usec() - a; n.fpath += 1
			n.plen += fp.size()
			# inline replica of _flow_path pieces
			a = Time.get_ticks_usec()
			var pts: PackedVector2Array = native.flow_path(h, r.start)
			fx.fp += Time.get_ticks_usec() - a
			fx.npts += pts.size()
			var idx: int = Mv._key(mc, tm)
			var prev: Vector2 = Vector2(r.start) + Vector2(0.5, 0.5)
			var cut := false
			var last: Vector2 = prev
			a = Time.get_ticks_usec()
			for p in pts:
				if Mv.flow_skip and Mv._seg_far(prev, p, r.pos):
					fx.far += 1
					last = p
					prev = p
					continue
				var seg: Vector2 = p - prev
				var steps := maxi(int(ceil(seg.length())), 1)
				for k in range(1, steps + 1):
					var smp: Vector2 = prev + seg * (float(k) / float(steps))
					if smp.distance_to(r.pos) <= Mv.LOS_MAX:
						fx.lc_calls += 1
						if native.line_clear(idx, smp, r.pos, Mv.LOS_MAX):
							cut = true
							break
				if cut:
					break
				last = p
				prev = p
			fx.loop += Time.get_ticks_usec() - a
			if not cut:
				fx.tails += 1
				a = Time.get_ticks_usec()
				var tail: PackedVector2Array = native.find_path(w.cell_of(last), r.cell, idx)
				var dt := Time.get_ticks_usec() - a
				fx.astar += dt
				if fx.tails <= 6 or dt > 400:
					print("TAIL %s -> %s idx=%d len=%d us=%d goal=(%d,%d) slot=%s epos=%s" % [str(w.cell_of(last)), str(r.cell), idx, tail.size(), dt, int(req.fx), int(req.fy), str(r.pos), str(e.pos)])
				fx.tail_len += tail.size()
			if fp.is_empty():
				n.fp_empty += 1
				a = Time.get_ticks_usec()
				Mv._compute(w, mc, r.start, r.cell, r.pos, tm)
				acc.compute += Time.get_ticks_usec() - a; n.compute += 1
	var s := ""
	for k in acc:
		s += " %s=%.1fus(n=%d)" % [k, float(acc[k]) / maxf(1, n[k]), n[k]]
	print("DRAIN2 queue=%d%s fp_empty=%d avg_plen=%.1f" % [q.size(), s, n.fp_empty, float(n.plen) / maxf(1, n.fpath)])
	print("DRAIN2X %s" % str(fx))
	# fixed queries, identical in both trees
	var fq := [[Vector2i(48, 48), Vector2i(52, 50)], [Vector2i(48, 48), Vector2i(44, 46)], [Vector2i(40, 48), Vector2i(56, 48)], [Vector2i(20, 20), Vector2i(70, 70)]]
	for qq in fq:
		var a2 := Time.get_ticks_usec()
		var pth: PackedVector2Array = native.find_path(qq[0], qq[1], 0)
		print("FIXQ %s->%s len=%d us=%d terr_a=%d terr_b=%d" % [str(qq[0]), str(qq[1]), pth.size(), Time.get_ticks_usec() - a2, w.terrain_at(qq[0]), w.terrain_at(qq[1])])
	print("MAP %dx%d" % [int(w.map.w), int(w.map.h)])
	quit(0)
