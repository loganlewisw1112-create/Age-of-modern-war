extends SceneTree
## PERF7H: path-queue drain census of the gate scene (both trees): requests served per tick and drain ms.
const Bench = preload("res://tools/scale_bench.gd")


func _init() -> void:
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	var Mv = load("res://sim/systems/movement.gd")
	Mv.profile = true
	Mv.prof = {}
	var served := 0
	var flowq := 0
	var maxq := 0
	var by_order := {}
	var fkeys := {}
	var spikes := []
	for i in 600:
		Bench.pre_tick(st, i)
		var ms = w.sys_state.get("movement")
		var q0 := 0
		if ms != null and ms.has("queue"):
			q0 = (ms.queue as Array).size()
			for r in ms.queue:
				if r.has("fx"):
					flowq += 1
					var e0 = w.entities.get(int(r.id))
					if e0 != null:
						fkeys["%d,%d,%s,%d" % [int(r.fx), int(r.fy), Mv.move_class(e0), int(e0.owner)]] = true
				var e = w.entities.get(int(r.id))
				var ot := "gone" if e == null else String(e.order.get("type", "?"))
				by_order[ot] = int(by_order.get(ot, 0)) + 1
		maxq = maxi(maxq, q0)
		var d0 := int(Mv.prof.get("drain", 0))
		w.step()
		var dd := int(Mv.prof.get("drain", 0)) - d0
		if dd > 3000:
			spikes.append("t%d:%dus" % [w.tick, dd])
		ms = w.sys_state.get("movement")
		if ms != null and int(ms.get("budget_tick", -1)) == w.tick:
			served += int(ms.budget_used)
	print("DRAIN served=%d per_tick=%.2f drain_ms=%.3f max_queue=%d queued_seen=%d flow_reqs=%d hash=%s" % [served, served / 600.0, float(Mv.prof.get("drain", 0)) / 1000.0 / 600.0, maxq, by_order.values().reduce(func(a, b): return a + b, 0), flowq, String(w.state_hash()).left(16)])
	print("DRAIN by_order %s distinct_flow_goals=%d" % [str(by_order), fkeys.size()])
	print("DRAIN spikes(>3ms) n=%d %s" % [spikes.size(), " ".join(spikes.slice(0, 40))])
	quit(0)
