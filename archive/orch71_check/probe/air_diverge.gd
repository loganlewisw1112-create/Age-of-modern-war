extends SceneTree
# ORCH: run test_airfield's air scenario in two worlds, prep_mirror on (A) vs off (B), find the first tick + entity + field that differ
var T
func _setup():
	var w = T._w()
	var fb = T._field(w)
	var j = T._jet(w, "a_strike_jet", T._hangar(w, fb))
	var i = T._jet(w, "a_interceptor", T._hangar(w, fb))
	var pad = T._field(w, "a_helipad", Vector2i(8, 8))
	var hc = T._jet(w, "a_attack_heli", pad)
	var t = w.spawn_unit("mbt", 1, Vector2(w.entities[fb].pos) + Vector2(10, 30))
	w.submit({"type": "sortie", "issuer": 0, "unit_ids": [j], "target_id": t})
	w.submit({"type": "take_off", "issuer": 0, "unit_ids": [i]})
	w.submit({"type": "move", "issuer": 0, "unit_ids": [hc], "target": Vector2(w.entities[pad].pos) + Vector2(15, 5)})
	return w
func _init() -> void:
	var C = load("res://sim/systems/combat.gd")
	T = load("res://tests/test_airfield.gd").new()
	var a = _setup()
	var b = _setup()
	for k in 900:
		C.native_mirror = true
		a.run_ticks(1)
		C.native_mirror = false
		b.run_ticks(1)
		C.native_mirror = true
		if a.state_hash() != b.state_hash():
			print("DIVERGE tick %d (a.tick=%d)" % [k + 1, int(a.tick)])
			for id in a.entities:
				var ea = a.entities[id]
				var eb = b.entities.get(id)
				if eb == null:
					print("DIV only in A: %s %s" % [id, ea.get("def_id", "")])
					continue
				for f in ea:
					if var_to_str(ea[f]) != var_to_str(eb.get(f)):
						print("DIV id=%s def=%s field=%s A=%s B=%s" % [id, ea.get("def_id", ""), f, var_to_str(ea[f]).left(160), var_to_str(eb.get(f)).left(160)])
				for f in eb:
					if not ea.has(f):
						print("DIV id=%s field=%s only in B=%s" % [id, f, var_to_str(eb[f]).left(160)])
			for id in b.entities:
				if not a.entities.has(id):
					print("DIV only in B: %s" % id)
			quit()
			return
	print("NO DIVERGENCE in 900 ticks")
	quit()
