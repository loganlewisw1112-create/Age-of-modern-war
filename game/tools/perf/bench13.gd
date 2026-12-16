extends SceneTree
## PERF-01 (G13): the one shared sim bench. Headless, SIM time only. Runs unchanged on the frozen G12 tree and on G13 trees.
##   godot --headless --path <tree> -s res://tools/perf/bench13.gd -- --scenes=2k,10k,lp_peak,bunkers2,bunkers10
##       [--ticks=N] [--native=on|off] [--persys=1|0] [--sub=1] [--label=text] [--floors=5] [--vehicles=4] [--infantry=8]
##       [--g13-key=<cfg key from CONTRACTS.md>]   (hook, off by default; see _g13_hook)
## Scenes (each is built fresh, fixed seeds, fixed tick counts, no AI, endless victory):
##   2k        river_crossing_s, 2000 units, "fight" scenario (tools/scale_bench.gd AB "2k_fight"), 600 ticks (the G6 method)
##   10k       valley_conquest_l, 10000 units, "fight" scenario (AB "10k_fight"), 160 ticks
##   lp_peak   Last Protocol match seed 7, 1000 Machine + 150 robot stand-ins (scale_bench build_lp_peak), 600 ticks
##   bunkers<N> the 2k scene plus N ordinary G12 Understrike entrances beside the player HQ, each with floors, rooms, parked
##             vehicles and stationed infantry built directly in the sim (bunkers2, bunkers5, bunkers10 ...), 600 ticks
## Passes per scene (each on a fresh world, so each gives its own state hash and they must agree):
##   timed   real w.step(): mean / p50 / p95 / max ms per tick, final state hash   (the numbers to quote)
##   persys  bench-local copy of SimWorld.step timing every system (hash must equal timed; else PERSYS_DIVERGED and the
##           per-system table is not trustworthy: update _step_timed to the tree's step)
##   sub     (--sub=1) SimIndex.pt labels with profiling on (adds overhead; hash must equal timed)
## Output: BENCH13_JSON <one json line per scene>, a table, BENCH13_DONE. Timings taken on a busy machine are meaningless.

const Movement = preload("res://sim/systems/movement.gd")
const NativeCore = preload("res://sim/native_core.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")

const FIGHT_GAP := 26.0
const ROLES := ["infantry", "infantry", "infantry", "antitank", "infantry", "heavy", "recon", "antitank", "infantry", "artillery"]
const LP_ROBOTS := ["g7_sent_warden", "g7_sent_marksman", "g7_sent_gunner", "g7_sent_bulwark", "g7_sent_lancer",
	"g7_sent_arc", "g7_sent_mender", "g7_sent_bearer", "a_ugv", "g7_a_strike_drone", "g7_a_fpv"]
const FLOOR_ROOMS := ["barracks", "workshop", "workshop", "storage", "power", "air"]
const VEHICLE_DEFS := ["mbt", "ifv"]

var scenes: Array = ["2k", "10k", "lp_peak", "bunkers2", "bunkers10"]
var ticks_override := -1
var native_on := true
var persys := true
var sub := false
var label := ""
var g13_key := ""
var n_floors := 5
var n_vehicles := 4
var n_infantry := 8
var rows: Array = []


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scenes="):
			scenes = Array(a.substr(9).split(","))
		elif a.begins_with("--ticks="):
			ticks_override = int(a.substr(8))
		elif a.begins_with("--native="):
			native_on = a.substr(9) != "off"
		elif a.begins_with("--persys="):
			persys = a.substr(9) != "0"
		elif a.begins_with("--sub="):
			sub = a.substr(6) != "0"
		elif a.begins_with("--label="):
			label = a.substr(8)
		elif a.begins_with("--g13-key="):
			g13_key = a.substr(10)
		elif a.begins_with("--floors="):
			n_floors = clampi(int(a.substr(9)), 1, Understrike.MAX_FLOORS)
		elif a.begins_with("--vehicles="):
			n_vehicles = int(a.substr(11))
		elif a.begins_with("--infantry="):
			n_infantry = int(a.substr(11))
	NativeCore.force_off = not (native_on and NativeCore.available())
	var sb := FileAccess.get_sha256("res://sim/world.gd")
	print("BENCH13 start label=%s godot=%s native_available=%s native=%s (%s) cpu=%s world.gd sha256=%s g13_key=%s" % [label,
		Engine.get_version_info().string, str(NativeCore.available()), "off" if NativeCore.force_off else "on",
		NativeCore.version(), OS.get_processor_name(), sb.left(12), g13_key if g13_key != "" else "(off)"])
	var failed := false
	for s in scenes:
		var r := _run_scene(String(s))
		if r.is_empty():
			failed = true
			continue
		rows.append(r)
		print("BENCH13_JSON " + JSON.stringify(r))
	_print_table()
	print("BENCH13_DONE scenes=%d failed=%s" % [rows.size(), str(failed)])
	NativeCore.force_off = false
	quit(1 if failed else 0)


# ---------------------------------------------------------------- scene table

func _spec(name: String) -> Dictionary:
	if name == "2k":
		return {"kind": "fight", "map": "river_crossing_s", "units": 2000, "ticks": 600, "bunkers": 0}
	if name == "10k":
		return {"kind": "fight", "map": "valley_conquest_l", "units": 10000, "ticks": 160, "bunkers": 0}
	if name == "lp_peak":
		return {"kind": "lp", "ticks": 600, "bunkers": 0}
	if name.begins_with("bunkers") and name.substr(7).is_valid_int():
		return {"kind": "fight", "map": "river_crossing_s", "units": 2000, "ticks": 600, "bunkers": int(name.substr(7))}
	return {}


func _run_scene(name: String) -> Dictionary:
	var spec := _spec(name)
	if spec.is_empty():
		print("BENCH13 unknown scene ", name)
		return {}
	var n: int = ticks_override if ticks_override > 0 else int(spec.ticks)
	var rec := {"tool": "bench13", "v": 1, "label": label, "scene": name, "ticks": n, "native": not NativeCore.force_off,
		"cpu": OS.get_processor_name(), "g13_key": g13_key}
	# pass 1: real step, timed
	var t_build := Time.get_ticks_msec()
	var st := _build(spec)
	if st.is_empty():
		return {}
	var w: SimWorld = st.w
	rec.build_ms = Time.get_ticks_msec() - t_build
	rec.seed = int(w.seed_value)
	rec.entities_start = w.entities.size()
	rec.bunkers = (st.bunkers as Array).size()
	rec.parked_vehicles = int(st.get("parked", 0))
	rec.stationed_infantry = int(st.get("stationed", 0))
	rec.g13_hook = _g13_hook(w)
	var times := PackedFloat64Array()
	for i in n:
		_pre_tick(st, i)
		var t0 := Time.get_ticks_usec()
		w.step()
		times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	var h := String(w.state_hash())
	var units := 0
	for id in w.entities:
		if String(w.entities[id].kind) == "unit":
			units += 1
	rec.entities_end = w.entities.size()
	rec.units_end = units
	rec.hash = h
	rec.hash16 = h.left(16)
	var srt := times.duplicate()
	srt.sort()
	var tot := 0.0
	for v in times:
		tot += v
	rec.mean = tot / maxf(1.0, float(n))
	rec.p50 = srt[n / 2]
	rec.p95 = srt[mini(n - 1, int(float(n) * 0.95))]
	rec.max = srt[n - 1]
	# pass 2: per-system copy of step, must reach the same hash
	if persys:
		var st2 := _build(spec)
		var w2: SimWorld = st2.w
		var labels := _system_labels()
		var cmap: Dictionary = w2.get_script().get_script_constant_map()
		var acc := {}
		for i in n:
			_pre_tick(st2, i)
			_step_timed(w2, cmap, labels, acc)
		var h2 := String(w2.state_hash())
		rec.persys_ok = h2 == h
		var ps := {}
		for k in acc:
			ps[k] = snappedf(float(acc[k]) / maxf(1.0, float(n)), 0.0001)
		rec.persys = ps
		if h2 != h:
			print("BENCH13 PERSYS_DIVERGED scene=%s timed=%s replica=%s: per-system table NOT trustworthy" % [name, h.left(12), h2.left(12)])
	# pass 3: SimIndex.pt labels
	if sub:
		var st3 := _build(spec)
		var w3: SimWorld = st3.w
		SimIndex.prof = {}
		SimIndex.profiling = true
		for i in n:
			_pre_tick(st3, i)
			w3.step()
		SimIndex.profiling = false
		var sp := {}
		for k in SimIndex.prof:
			sp[k] = snappedf(float(SimIndex.prof[k][0]) / 1000.0 / maxf(1.0, float(n)), 0.0001)
		SimIndex.prof = {}
		rec.sub_ok = String(w3.state_hash()) == h
		rec.sub = sp
	return rec


# ---------------------------------------------------------------- builders

func _config(map_id: String, facs: Array) -> Dictionary:
	var c := SimWorld.default_config()
	c.map = map_id
	c.dev_map = true
	c.victory = "endless"
	var sides := []
	for i in facs.size():
		sides.append({"faction": facs[i], "stage": 8, "credits": 5000, "ai": false, "name": "S%d" % i, "team": i})
	c.sides = sides
	if g13_key != "":
		c[g13_key] = true   # HOOK (off by default): the G13 network switch named in CONTRACTS.md
	return c


func _build(spec: Dictionary) -> Dictionary:
	var st: Dictionary
	if String(spec.kind) == "lp":
		st = _build_lp(1000, 150, 7, 5)
	else:
		st = _build_fight(String(spec.map), int(spec.units), ["human_a", "human_b"])
	st.bunkers = []
	if int(spec.bunkers) > 0:
		_add_bunkers(st, int(spec.bunkers))
	return st


## Same units, cells and orders as tools/scale_bench.gd build(map, n, facs, "fight"): its AB "2k_fight" / "10k_fight".
func _build_fight(map_id: String, n: int, facs: Array) -> Dictionary:
	var w := SimWorld.new_match(_config(map_id, facs))
	w.ai_state = {}
	for fid in w.factions:
		for e in w.units_of(fid):
			w.destroy(int(e.id), "bench_clear")
	var centre := Vector2(float(w.map.w) * 0.5, float(w.map.h) * 0.5)
	var used := {}
	var per_side := n / facs.size()
	var fight := {}
	for fid in w.factions:
		var fdef := String(w.factions[fid].faction_def)
		var spawn: Vector2i = w.factions[fid].spawn
		var dc := (Vector2(spawn) - centre).normalized()
		var start := Vector2i(centre + dc * FIGHT_GAP)
		var defs := []
		for k in per_side:
			var d := _unit_def(fdef, ROLES[k % ROLES.size()])
			if d == "":
				d = _unit_def(fdef, "infantry")
			defs.append(d)
		var by_mc := {}
		for d in defs:
			var mc: String = Movement.udef(d).mc
			by_mc[mc] = int(by_mc.get(mc, 0)) + 1
		var cells := {}
		for mc in by_mc:
			cells[mc] = _cells_near(w, start, mc, int(by_mc[mc]), used)
		fight[fid] = []
		for d in defs:
			var mc: String = Movement.udef(d).mc
			var arr: Array = cells[mc]
			if arr.is_empty():
				continue
			var cell: Vector2i = arr.pop_front()
			fight[fid].append(w.spawn_unit(d, fid, Vector2(cell) + Vector2(0.5, 0.5)))
	for fid in w.factions:
		w.submit({"type": "attack_move", "issuer": fid, "unit_ids": fight[fid], "target": centre})
	return {"w": w}


func _build_lp(n_machine: int, n_robots: int, seed: int, warm: int) -> Dictionary:
	var LP = load("res://sim/systems/last_protocol.gd")
	var cfg: Dictionary = LP.make_config(seed)
	if g13_key != "":
		cfg[g13_key] = true
	var w := SimWorld.new_match(cfg)
	for i in warm:
		w.step()
	var hfid := -1
	var mfid := -1
	var fids: Array = w.factions.keys()
	fids.sort()
	for fid in fids:
		if String(w.factions[fid].faction_def) == "machine":
			mfid = int(fid)
		elif hfid < 0:
			hfid = int(fid)
	var sp := Vector2(w.factions[hfid].spawn) + Vector2(0.5, 0.5)
	var rdefs := LP_ROBOTS.filter(func(d): return not Content.unit(d).is_empty())
	var robots := _spiral_spawn(w, hfid, rdefs, n_robots, sp, 6.0, 14.0, 0.0, TAU)
	var mdefs := []
	for role in ["infantry", "infantry", "antitank", "recon", "light", "heavy"]:
		var d := _unit_def("machine", role)
		if d != "":
			mdefs.append(d)
	var machines := []
	for q in 4:
		var a0 := float(q) * PI * 0.5 - PI / 6.0
		machines.append_array(_spiral_spawn(w, mfid, mdefs, n_machine / 4 + (1 if q < n_machine % 4 else 0), sp, 30.0, 55.0, a0, PI / 3.0))
	if not robots.is_empty():
		w.submit({"type": "hold", "issuer": hfid, "unit_ids": robots})
	if not machines.is_empty():
		w.submit({"type": "attack_move", "issuer": mfid, "unit_ids": machines, "target": sp})
	return {"w": w}


func _pre_tick(_st: Dictionary, _i: int) -> void:
	pass   # the fight and LP scenes need no re-ordering; kept as the single place a later scene may add orders


func _unit_def(fdef: String, role: String) -> String:
	var d := String(Content.role(fdef, role))
	if d == "":
		return ""
	if Content.table("units").has(d):
		return d
	if Content.table("production").has(d):
		var sp: Array = Content.production(d).get("spawns", [])
		if not sp.is_empty() and Content.table("units").has(String(sp[0])):
			return String(sp[0])
	return ""


func _clamp_in(w: SimWorld, p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 2.5, float(w.map.w) - 2.5), clampf(p.y, 2.5, float(w.map.h) - 2.5))


func _cells_near(w: SimWorld, from: Vector2i, mc: String, count: int, used: Dictionary) -> Array:
	var out := []
	var seen := {from: true}
	var q := [from]
	var qi := 0
	while qi < q.size() and out.size() < count:
		var c: Vector2i = q[qi]
		qi += 1
		if Movement.is_passable(w, c, mc) and not used.has(c):
			out.append(c)
			used[c] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = c + d
			if w.in_bounds(nb) and not seen.has(nb) and (Movement.is_passable(w, nb, mc) or Movement.is_passable(w, nb, "foot")):
				seen[nb] = true
				q.append(nb)
	return out


func _spiral_spawn(w: SimWorld, fid: int, defs: Array, n: int, c: Vector2, r0: float, r1: float, a0: float, span: float) -> Array:
	var ids := []
	if defs.is_empty() or fid < 0:
		return ids
	var k := 0
	while ids.size() < n and k < n * 30:
		var ang := a0 + span * fmod(float(k) * 0.618034, 1.0)
		var r := r0 + (r1 - r0) * fmod(float(k) * 0.754878, 1.0)
		k += 1
		var p := _clamp_in(w, c + Vector2(cos(ang), sin(ang)) * r)
		var def: String = defs[ids.size() % defs.size()]
		var mc := String(Content.unit(def).get("move_class", "foot"))
		var cell := Vector2i(floori(p.x), floori(p.y))
		if not w.in_bounds(cell) or not Movement.is_passable(w, cell, mc if mc != "air" else "foot"):
			continue
		ids.append(w.spawn_unit(def, fid, p))
	return ids


# ---------------------------------------------------------------- bunkers (G12 entrances built directly in the sim)

## N ordinary G12 entrances beside the player-0 HQ (human_a, stage 8): n_floors floors, a room on each of the first
## floors (FLOOR_ROOMS), n_vehicles vehicles parked on workshop floors, n_infantry riflemen stationed per bunker, and one
## deepen order each. Entrances are placed on growing rings round the HQ in ascending cell order (deterministic).
func _add_bunkers(st: Dictionary, count: int) -> void:
	var w: SimWorld = st.w
	var fid := 0
	w.factions[fid].stage = 8
	w.credit(fid, {"credits": 50000, "salvage": 5000, "ore": 5000}, "bench13")
	var hqs: Array = w.buildings_of(fid, "hq")
	if hqs.is_empty():
		print("BENCH13 no HQ for player 0: no bunkers placed")
		return
	var hq: Dictionary = hqs[0]
	var ids: Array = st.bunkers
	var margin := 3
	while ids.size() < count and margin < 60:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), margin):
			if ids.size() >= count:
				break
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell) != "":
				continue
			var id := w.spawn_building(Understrike.ENTRANCE, fid, cell, true)
			if id >= 0:
				ids.append(id)
		margin += 3
	var parked := 0
	var stationed := 0
	for id in ids:
		var ent: Dictionary = w.entities[id]
		var floors: Array = ent.understrike_floors
		for depth in range(2, n_floors + 1):
			floors.append((Understrike as Script).call("_new_floor", w, ent, depth, "soft rock"))
		for i in floors.size():
			if i < FLOOR_ROOMS.size():
				floors[i].room = {"id": w._new_id(), "type": FLOOR_ROOMS[i], "remaining_ticks": 0}
		var barracks_id := int(floors[0].id)
		for k in n_vehicles:
			var def: String = VEHICLE_DEFS[k % VEHICLE_DEFS.size()]
			if Understrike.borer_workshop(ent, int(Content.unit(def).get("understrike_bays", 1))).is_empty():
				break
			var vid := w.spawn_unit(def, fid, ent.pos)
			Understrike.park_borer(w, ent, vid)
			parked += 1
		var squad := []
		for k in n_infantry:
			var uid := w.spawn_unit("rifleman", fid, Vector2(ent.pos) + Vector2(0.5 + 0.1 * k, 0.5))
			squad.append(uid)
		Understrike.quarter_squad(w, ent, squad)
		for k in ent.understrike_infantry.size():
			if k % 2 == 0:
				ent.understrike_infantry[k].understrike_floor_id = barracks_id
			stationed += 1
		if floors.size() < Understrike.MAX_FLOORS:
			w.submit({"type": "understrike_expand_floor", "building_id": id, "issuer": fid})
	st.parked = parked
	st.stationed = stationed
	if ids.size() < count:
		print("BENCH13 WARNING placed %d of %d bunkers" % [ids.size(), count])


## HOOK, off by default (--g13-key unset): reports whether the G13 switch named on the command line reached the world.
## The key name comes from .plan/g13/run/CONTRACTS.md; absence in a tree (G12) is fine, nothing here requires it.
func _g13_hook(w: SimWorld) -> Dictionary:
	if g13_key == "":
		return {"on": false}
	return {"on": true, "key": g13_key, "cfg_has_key": w.cfg.has(g13_key), "cfg_value": str(w.cfg.get(g13_key)),
		"sys_state_keys": w.sys_state.size()}


# ---------------------------------------------------------------- per-system copy of SimWorld.step

func _system_labels() -> Array:
	var out := []
	for sys in SimWorld.SYSTEM_ORDER:
		out.append("sys." + String(sys.resource_path.get_file().get_basename()))
	return out


func _lap(acc: Dictionary, key: String, t0: int) -> int:
	var t := Time.get_ticks_usec()
	acc[key] = float(acc.get(key, 0.0)) + float(t - t0) / 1000.0
	return t


## Bench-local copy of SimWorld.step() (G12 shape, no replay / render snapshot) timing each part. Its end state must
## hash the same as the real step (checked in _run_scene); if a tree's step() differs the check reports it.
func _step_timed(w: SimWorld, C: Dictionary, labels: Array, acc: Dictionary) -> void:
	if w.match_state.ended:
		w.events = []
		return
	w.tick += 1
	w.events = []
	w._stepping = true
	var t := Time.get_ticks_usec()
	w._apply_due_commands()
	t = _lap(acc, "cmd.apply", t)
	for nm in ["Understrike11", "UnderstrikeFloor11"]:
		if C.has(nm):
			C[nm].tick(w)
			t = _lap(acc, "sys." + nm.to_lower(), t)
	if w.sys_state.has("network13") and C.has("Network13"):
		C.Network13.tick(w)   # G13 slice 1
		t = _lap(acc, "sys.network13", t)
	var systems: Array = SimWorld.SYSTEM_ORDER
	for i in systems.size():
		systems[i].tick(w)
		t = _lap(acc, String(labels[i]), t)
	if w.sys_state.has("food12") and C.has("Food12"):
		C.Food12.hold_ceiling(w)
	if C.has("Ops"):
		C.Ops.prune(w)
	t = _lap(acc, "end.food_ops", t)
	for fid in w.ai_state:
		if w.factions[fid].alive:
			C.AiController.think(w, fid)
	t = _lap(acc, "ai.think", t)
	var fl: Array = w.factions.keys()
	fl.sort()
	for fid in fl:
		if w.factions[fid].alive and not w.ai_state.has(fid):
			C.Commanders.think_player(w, fid)
	t = _lap(acc, "ai.commanders", t)
	if C.has("MatchWorld12") and C.MatchWorld12.on(w):
		C.MatchWorld12.tick(w)
	t = _lap(acc, "sys.match_world12", t)
	for ev in w.events:
		w.event_log.append(ev)
	if w.event_log.size() > SimWorld.EVENT_LOG_MAX:
		w.event_log = w.event_log.slice(w.event_log.size() - SimWorld.EVENT_LOG_MAX)
	w._stepping = false
	_lap(acc, "end.event_log", t)


# ---------------------------------------------------------------- report

func _print_table() -> void:
	print("")
	print("BENCH13 label=%s native=%s" % [label, "off" if NativeCore.force_off else "on"])
	print("| scene | ticks | mean ms | p50 | p95 | max | units end | bunkers | hash16 | persys | sub |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for r in rows:
		print("| %s | %d | %.2f | %.2f | %.2f | %.2f | %d | %d | %s | %s | %s |" % [r.scene, int(r.ticks), r.mean, r.p50, r.p95, r.max,
			int(r.units_end), int(r.bunkers), r.hash16, str(r.get("persys_ok", "-")), str(r.get("sub_ok", "-"))])
	for r in rows:
		if not r.has("persys"):
			continue
		var ps: Dictionary = r.persys
		var keys: Array = ps.keys()
		keys.sort_custom(func(a, b): return float(ps[a]) > float(ps[b]))
		var parts := []
		for k in keys.slice(0, 14):
			parts.append("%s %.3f" % [k, float(ps[k])])
		print("PERSYS %s (ms/tick, top 14): %s" % [r.scene, ", ".join(parts)])
