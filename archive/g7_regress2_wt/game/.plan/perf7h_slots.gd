extends SceneTree
## PERF7H: where the gate scene's tick-1 attack_move puts each unit's slot (queue goals after tick 1), both trees.
const Bench = preload("res://tools/scale_bench.gd")


func _init() -> void:
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	for i in 2:
		Bench.pre_tick(st, i)
		w.step()
	var mw := float(w.map.w)
	var mh := float(w.map.h)
	var by_owner := {}
	for req in w.sys_state.movement.queue:
		var e = w.entities.get(int(req.id))
		if e == null:
			continue
		var g: Vector2 = req.goal
		var o := int(e.owner)
		if not by_owner.has(o):
			by_owner[o] = {"n": 0, "corner": 0, "edge": 0, "far_from_goal": 0, "sumd": 0.0}
		var b: Dictionary = by_owner[o]
		b.n += 1
		if g.distance_to(Vector2(0.5, 0.5)) < 1.0 or g.distance_to(Vector2(mw - 0.5, mh - 0.5)) < 1.0 or g.distance_to(Vector2(0.5, mh - 0.5)) < 1.0 or g.distance_to(Vector2(mw - 0.5, 0.5)) < 1.0:
			b.corner += 1
		if g.x < 1.0 or g.y < 1.0 or g.x > mw - 1.0 or g.y > mh - 1.0:
			b.edge += 1
		var gd := Vector2(float(req.get("fx", 48)) + 0.5, float(req.get("fy", 48)) + 0.5).distance_to(g)
		b.sumd += gd
		if gd > 20.0:
			b.far_from_goal += 1
	for o in by_owner:
		var b: Dictionary = by_owner[o]
		print("SLOTS owner=%d n=%d corner=%d edge=%d slot>20_from_group_goal=%d mean_slot_dist=%.1f" % [o, b.n, b.corner, b.edge, b.far_from_goal, b.sumd / maxf(1, b.n)])
	quit(0)
