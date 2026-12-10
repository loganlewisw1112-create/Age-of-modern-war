extends SceneTree
# ORCH: same two-world A/B, no per-tick hashing (that flushes HotState and hides the split). Binary-search the first tick N
# where hash(A after N) != hash(B after N), then dump the entity fields that differ at N.
var T
var C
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
func _pair(n: int) -> Array:
	C.native_mirror = true
	var a = _setup()
	a.run_ticks(n)
	C.native_mirror = false
	var b = _setup()
	b.run_ticks(n)
	C.native_mirror = true
	return [a, b]
func _init() -> void:
	C = load("res://sim/systems/combat.gd")
	T = load("res://tests/test_airfield.gd").new()
	var p = _pair(900)
	print("AT900 differ=%s" % str(p[0].state_hash() != p[1].state_hash()))
	var lo := 0
	var hi := 900
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		p = _pair(mid)
		if p[0].state_hash() != p[1].state_hash():
			hi = mid
		else:
			lo = mid
	print("FIRST DIFF at N=%d" % hi)
	p = _pair(hi)
	var a = p[0]
	var b = p[1]
	a.state_hash()
	b.state_hash()
	for id in a.entities:
		var ea = a.entities[id]
		var eb = b.entities.get(id)
		if eb == null:
			print("DIV only in A: %s" % id)
			continue
		for f in ea:
			if var_to_str(ea[f]) != var_to_str(eb.get(f)):
				print("DIV id=%s def=%s field=%s A=%s B=%s" % [id, ea.get("def_id", ""), f, var_to_str(ea[f]).left(200), var_to_str(eb.get(f)).left(200)])
	for id in b.entities:
		if not a.entities.has(id):
			print("DIV only in B: %s" % id)
	quit()
