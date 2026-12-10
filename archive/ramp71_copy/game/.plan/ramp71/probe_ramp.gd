extends SceneTree
## RAMP71 probe (read-only): replays test_cnfac7::test_ramp_load_and_unload_sequence's loading half and traces the
## APC against the line-up point. Args: -- --nomult  (undo rules.g71_speed_mult in THIS process only)
const Transport = preload("res://sim/systems/transport.gd")


func _init() -> void:
	var nomult := OS.get_cmdline_user_args().has("--nomult")
	var scale := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scale="):
			scale = float(a.substr(8))
	Content.load_all()
	var m: float = float(Content._data.get("rules", {}).get("g71_speed_mult", 1.0))
	if nomult and m != 1.0:
		for id in Content._data.units:
			var d = Content._data.units[id]
			if typeof(d) == TYPE_DICTIONARY and d.has("speed"):
				d["speed"] = float(d["speed"]) / m
	if scale != 1.0:
		for id in Content._data.units:
			var d2 = Content._data.units[id]
			if typeof(d2) == TYPE_DICTIONARY and d2.has("speed"):
				d2["speed"] = float(d2["speed"]) * scale
	print("PROBE scale=%s" % scale)
	print("PROBE mult=%s nomult=%s a_apc.speed=%s" % [m, nomult, Content.unit("a_apc").get("speed")])
	var t = load("res://tests/test_cnfac7.gd").new()
	t.failures = []
	var s: Array = t._setup()
	var w: SimWorld = s[0]
	var o: Vector2 = Vector2(s[1]) + Vector2(30.5, 30.5)
	var k := 0
	for ddef in ["cn_stealth_dropship", "a_vtol_dropship"]:
		var f := PI * 0.5 * float(k)
		k += 1
		var sc: Dictionary = t._ramp_scene(w, ddef, o, f)
		var ds: Dictionary = sc.ds
		var apc: Dictionary = sc.apc
		var ids: Array = [int(apc.id)] + sc.sq
		t.do_cmd(w, 0, {"type": "load", "carrier": int(ds.id), "unit_ids": ids})
		var at: Vector2 = ds.pos
		var lineup := Transport.ramp_pt(at, f, -3.09)
		var hist := []
		var hid := -1
		for i in 2400:
			w.step()
			if w.entities.has(int(apc.id)):
				var u: Dictionary = w.entities[int(apc.id)]
				var sq = ds.get("bay_seq")
				hist.append("t%d pos=(%.3f,%.3f) d_lineup=%.3f moving=%s st=%s ph=%s spd=%s" % [w.tick, u.pos.x, u.pos.y,
					Vector2(u.pos).distance_to(lineup), u.get("moving"), (u.get("order", {}) as Dictionary).get("st"),
					"-" if sq == null else String(sq.ph), u.get("speed")])
			elif hid < 0:
				hid = w.tick
				break
		print("PROBE %s f=%.3f at=%s lineup=%s hidden_at_tick=%d" % [ddef, f, at, lineup, hid])
		for line in hist.slice(maxi(0, hist.size() - 8)):
			print("PROBE   ", line)
		var last := String(hist[hist.size() - 1]) if not hist.is_empty() else ""
		print("PROBE %s LAST %s" % [ddef, last])
		# finish the sequence, then unload (as the test does) so the next scene starts at the same tick
		for i in 2400:
			if not ds.has("bay_seq"):
				break
			w.step()
		t.do_cmd(w, 0, {"type": "unload_all", "carrier": int(ds.id)})
		var started := false
		for i in 2400:
			w.step()
			if ds.has("bay_seq"):
				started = true
			elif started:
				break
		for id in ids:
			if w.entities.has(int(id)):
				w.entities.erase(int(id))
		w.entities.erase(int(ds.id))
		w.cache.clear()
		o += Vector2(0, 14)
	quit()
