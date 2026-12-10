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
func _cmp(pa, a, b, out: Array) -> void:
	if out.size() > 25:
		return
	if typeof(a) != typeof(b):
		out.append("%s TYPE A=%s(%s) B=%s(%s)" % [pa, type_string(typeof(a)), var_to_str(a).left(80), type_string(typeof(b)), var_to_str(b).left(80)])
		return
	if a is Dictionary:
		var ka = a.keys()
		var kb = b.keys()
		if ka != kb:
			var sa = ka.duplicate(); sa.sort()
			var sb = kb.duplicate(); sb.sort()
			if sa == sb:
				out.append("%s KEY ORDER A=%s B=%s" % [pa, str(ka).left(300), str(kb).left(300)])
			else:
				out.append("%s KEYS A-only=%s B-only=%s" % [pa, str(ka.filter(func(x): return not b.has(x))), str(kb.filter(func(x): return not a.has(x)))])
		for k in ka:
			if b.has(k):
				_cmp("%s.%s" % [pa, str(k)], a[k], b[k], out)
	elif a is Array:
		if a.size() != b.size():
			out.append("%s SIZE A=%d B=%d" % [pa, a.size(), b.size()])
		for i in mini(a.size(), b.size()):
			_cmp("%s[%d]" % [pa, i], a[i], b[i], out)
	elif var_to_bytes(a) != var_to_bytes(b):
		out.append("%s VALUE A=%s B=%s" % [pa, var_to_str(a).left(120), var_to_str(b).left(120)])
func _init() -> void:
	C = load("res://sim/systems/combat.gd")
	T = load("res://tests/test_airfield.gd").new()
	var p = _pair(1)
	var da = p[0].to_dict()
	var db = p[1].to_dict()
	var out := []
	_cmp("w", da, db, out)
	for s in out:
		print("CMP " + s)
	for id in [42, 44]:
		for nm in ["A", "B"]:
			var e = (da if nm == "A" else db).entities.get(id, (da if nm == "A" else db).entities.get(str(id)))
			var ks := []
			for k in e.keys():
				if typeof(k) != TYPE_STRING:
					ks.append("%s:%s" % [str(k), type_string(typeof(k))])
			print("KEYS %d %s def=%s %s" % [id, nm, str(e.get("def_id", "")), " ".join(ks)])
	print("CMP done n=%d" % out.size())
	quit()
