extends SceneTree
## PERF7I: early-tick order / movement census of the gate scene, per owner: order types, moving, slot (order.target)
## centroid and bbox, mean unit -> slot distance, unit centroid. Args: [--set=res://path.gd:var=value ...] [--at=1,2,5,20,50,100]
const Bench = preload("res://tools/scale_bench.gd")


func _val(s: String) -> Variant:
	if s == "true":
		return true
	if s == "false":
		return false
	if s.is_valid_int():
		return int(s)
	if s.is_valid_float():
		return float(s)
	return s


func _init() -> void:
	var at := [1, 2, 5, 20, 50, 100]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			var spec: String = a.substr(6)
			var colon := spec.rfind(":")
			var kv := spec.substr(colon + 1).split("=")
			var scr: Script = load(spec.left(colon))
			scr.set(kv[0], _val(kv[1]))
		if a.begins_with("--at="):
			at = []
			for s in a.substr(5).split(","):
				at.append(int(s))
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	var last: int = at.max()
	for i in last:
		Bench.pre_tick(st, i)
		w.step()
		if not at.has(i + 1):
			continue
		var by := {}
		for e in w.entities.values():
			if String(e.kind) != "unit":
				continue
			var o := int(e.owner)
			if not by.has(o):
				by[o] = {"n": 0, "types": {}, "moving": 0, "sl": Vector2.ZERO, "ns": 0, "lo": Vector2(INF, INF), "hi": Vector2(-INF, -INF), "d": 0.0, "cen": Vector2.ZERO, "eng": 0}
			var b: Dictionary = by[o]
			b.n += 1
			b.cen += Vector2(e.pos)
			var ot := String(e.order.get("type", "idle"))
			b.types[ot] = int(b.types.get(ot, 0)) + 1
			if e.moving:
				b.moving += 1
			if e.order.get("engaged", false):
				b.eng += 1
			if e.order.has("target") and typeof(e.order.target) == TYPE_VECTOR2:
				var t: Vector2 = e.order.target
				b.sl += t
				b.ns += 1
				b.lo = Vector2(minf(b.lo.x, t.x), minf(b.lo.y, t.y))
				b.hi = Vector2(maxf(b.hi.x, t.x), maxf(b.hi.y, t.y))
				b.d += Vector2(e.pos).distance_to(t)
		var line := "DIAG t=%d" % w.tick
		for o in by:
			var b: Dictionary = by[o]
			var ns := maxi(int(b.ns), 1)
			line += " | o%d n=%d %s moving=%d eng=%d cen=(%.0f,%.0f) slotcen=(%.0f,%.0f) slotbox=(%.0f,%.0f)-(%.0f,%.0f) d_to_slot=%.1f" % [o, b.n, str(b.types), b.moving, b.eng, b.cen.x / b.n, b.cen.y / b.n, b.sl.x / ns, b.sl.y / ns, b.lo.x, b.lo.y, b.hi.x, b.hi.y, b.d / ns]
		print(line)
	quit(0)
