extends SceneTree
## PERF7I: engagement census of the gate scene (sim_ab7 setup: river_crossing_s 2k fight, 600 ticks), same script in
## the G7 and G6.1 trees. Every --every ticks (default 100), per owner: alive units, down (medical.wounded), destroyed
## and shots in the window, distinct shooters in the window, units within --r tiles (default 8) of an enemy, centroid
## (and its distance to the map centre), mean spread from the centroid. Also first ShotFired / first destroy tick.
## Args: --ticks=600 --every=100 --r=8 [--set=res://path.gd:var=value ...] [--hash]
const Bench = preload("res://tools/scale_bench.gd")


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
	return d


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
	var ticks := int(_arg("ticks", "600"))
	var every := int(_arg("every", "100"))
	var r := float(_arg("r", "8"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			var spec: String = a.substr(6)
			var colon := spec.rfind(":")
			var kv := spec.substr(colon + 1).split("=")
			var scr: Script = load(spec.left(colon))
			scr.set(kv[0], _val(kv[1]))
			print("ENG set %s %s=%s" % [spec.left(colon).get_file(), kv[0], str(scr.get(kv[0]))])
	var st = Bench.build("river_crossing_s", 2000, ["human_a", "human_b"], "fight")
	var w = st.w
	var centre := Vector2(float(w.map.w) * 0.5, float(w.map.h) * 0.5)
	var first_shot := -1
	var first_kill := -1
	var shots := {}
	var kills := {}
	var shooters := {}
	var dmg := {}
	var tot_shots := 0
	var tot_kills := 0
	for i in ticks:
		Bench.pre_tick(st, i)
		w.step()
		for ev in w.events:
			var ty := String(ev.type)
			if ty == "ShotFired":
				var s = w.entities.get(int(ev.shooter))
				var o := int(s.owner) if s != null else -1
				shots[o] = int(shots.get(o, 0)) + 1
				shooters[int(ev.shooter)] = o
				tot_shots += 1
				if first_shot < 0:
					first_shot = w.tick
			elif ty == "Damage":
				var tg = w.entities.get(int(ev.get("target", -1)))
				var o2 := int(tg.owner) if tg != null else -1
				dmg[o2] = int(dmg.get(o2, 0)) + 1
			elif ty == "EntityDestroyed" and String(ev.get("kind", "")) == "unit":
				var o3 := int(ev.owner)
				kills[o3] = int(kills.get(o3, 0)) + 1
				tot_kills += 1
				if first_kill < 0:
					first_kill = w.tick
		if (i + 1) % every == 0:
			var down := {}
			var med = w.sys_state.get("medical", {})
			var wl = med.get("wounded", {}) if typeof(med) == TYPE_DICTIONARY else {}
			var grid := {}
			var by := {}
			for e in w.entities.values():
				if String(e.kind) != "unit":
					continue
				var o := int(e.owner)
				if not by.has(o):
					by[o] = []
				by[o].append(e)
				var c := Vector2i(int(e.pos.x / r), int(e.pos.y / r))
				if not grid.has(c):
					grid[c] = []
				grid[c].append(e)
				if typeof(wl) == TYPE_DICTIONARY and wl.has(int(e.id)):
					down[o] = int(down.get(o, 0)) + 1
				elif typeof(wl) == TYPE_DICTIONARY and wl.has(str(int(e.id))):
					down[o] = int(down.get(o, 0)) + 1
			var nsh := {}
			for sid in shooters:
				nsh[shooters[sid]] = int(nsh.get(shooters[sid], 0)) + 1
			var line := "ENG t=%d" % w.tick
			var owners := by.keys()
			owners.sort()
			for o in owners:
				var arr: Array = by[o]
				var cen := Vector2.ZERO
				for e in arr:
					cen += Vector2(e.pos)
				cen /= float(maxi(arr.size(), 1))
				var spread := 0.0
				var contact := 0
				for e in arr:
					var p := Vector2(e.pos)
					spread += p.distance_to(cen)
					var c0 := Vector2i(int(p.x / r), int(p.y / r))
					var hit := false
					for dx in range(-1, 2):
						for dy in range(-1, 2):
							for f in grid.get(c0 + Vector2i(dx, dy), []):
								if int(f.owner) != o and int(f.owner) >= 0 and Vector2(f.pos).distance_to(p) <= r:
									hit = true
									break
							if hit:
								break
						if hit:
							break
					if hit:
						contact += 1
				spread /= float(maxi(arr.size(), 1))
				line += " | o%d alive=%d down=%d lost=%d shots=%d shooters=%d dmg_taken=%d contact=%d cen=(%.0f,%.0f) cen_d=%.1f spread=%.1f" % [o, arr.size(), int(down.get(o, 0)), int(kills.get(o, 0)), int(shots.get(o, 0)), int(nsh.get(o, 0)), int(dmg.get(o, 0)), contact, cen.x, cen.y, cen.distance_to(centre), spread]
			print(line)
			shots = {}
			kills = {}
			shooters = {}
			dmg = {}
	var hs := ""
	if OS.get_cmdline_user_args().has("--hash"):
		hs = " hash=" + String(w.state_hash()).left(16)
	print("ENGSUM first_shot=%d first_kill=%d shots=%d kills=%d%s" % [first_shot, first_kill, tot_shots, tot_kills, hs])
	quit(0)
