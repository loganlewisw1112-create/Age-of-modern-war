extends SceneTree
## PERF-01 (G13): the one shared sim bench. Headless, SIM time only. Runs unchanged on the frozen G12 tree and on G13 trees.
##   godot --headless --path <tree> -s res://tools/perf/bench13.gd -- --scenes=2k,10k,lp_peak,bunkers2,bunkers10
##       [--ticks=N] [--native=on|off] [--persys=1|0] [--sub=1] [--label=text] [--floors=5] [--vehicles=4] [--infantry=8]
##       [--check-every=N] [--break-replica=1 (negative test of the self-check)] [--g13-key=<cfg key from CONTRACTS.md>]   (hook, off by default; see _g13_hook)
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
## G13 slice 2 scenes (WP-P, U3-09; only on a G13 tree, they turn cfg.network13 on themselves; on G12 they print a skip line):
##   freight<N> the 2k scene plus N Human A bunkers in a ring round the HQ, links between neighbours + N/5 chords (state written
##             directly as the tests do, route = the straight surface line), one standing order per bunker (network13_keep), 6 N/10
##             carriers, N/5 raider squads of 3 (Human B, idle AI side), 2 full floors upgrading. freight2, freight10.
##   raids<N>   the 2k scene plus the N-bunker ring and chords, no orders / carriers / upgrades, a 6-unit enemy squad at the
##             middle of every link, every link already seen: times Raids13 with its candidate scan and force counts.
## Self-check (every scene, every G13 or G12 tree): the timed pass and the replica pass hash the state every --check-every
##   ticks (default 100) and at the end; the first tick where they differ prints PERSYS_DIVERGED and the run exits 1.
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
const G13_SPACING := 6   # Manhattan tiles between G13 bunker entrances (tests use 9; river_crossing_s has no room for 10 at 9)

var scenes: Array = ["2k", "10k", "lp_peak", "bunkers2", "bunkers10"]
var ticks_override := -1
var native_on := true
var persys := true
var sub := false
var label := ""
var g13_key := ""
var check_every := 100
var break_replica := false   # --break-replica=1: the replica skips Freight13.tick, to prove the self-check can fail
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
		elif a.begins_with("--break-replica="):
			break_replica = a.substr(16) != "0"
		elif a.begins_with("--check-every="):
			check_every = maxi(1, int(a.substr(14)))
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
		if r.get("persys_ok", true) == false:
			failed = true   # PERSYS_DIVERGED: the replica step is not the real step; the exit code says so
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
	if name.begins_with("freight") and name.substr(7).is_valid_int():
		var n := int(name.substr(7))
		return {"kind": "fight", "map": "river_crossing_s", "units": 2000, "ticks": 600, "bunkers": 0,
			"g13": {"mode": "freight", "n": n, "carriers": maxi(1, n * 6 / 10), "squads": maxi(1, n / 5), "floors": 2}}
	if name.begins_with("raids") and name.substr(5).is_valid_int():
		return {"kind": "fight", "map": "river_crossing_s", "units": 2000, "ticks": 600, "bunkers": 0,
			"g13": {"mode": "raids", "n": int(name.substr(5)), "carriers": 0, "squads": 0, "floors": 0}}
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
	rec.bunkers = (st.bunkers as Array).size() + int(st.get("g13", {}).get("bunkers", 0))
	rec.parked_vehicles = int(st.get("parked", 0))
	rec.stationed_infantry = int(st.get("stationed", 0))
	rec.g13_hook = _g13_hook(w)
	rec.g13_scene = st.get("g13", {})
	var times := PackedFloat64Array()
	var cps := {}   # tick count -> hash16, taken outside the timed part
	var act := {}
	for i in n:
		_pre_tick(st, i)
		var t0 := Time.get_ticks_usec()
		w.step()
		times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		_count_events(w, act)
		if (i + 1) % check_every == 0 and i + 1 < n:
			cps[i + 1] = String(w.state_hash()).left(16)
	rec.activity = act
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
		var diverged := -1
		for i in n:
			_pre_tick(st2, i)
			_step_timed(w2, cmap, labels, acc)
			if cps.has(i + 1) and String(w2.state_hash()).left(16) != String(cps[i + 1]):
				diverged = i + 1
				break
		var h2 := String(w2.state_hash())
		rec.persys_ok = diverged < 0 and h2 == h
		rec.persys_first_diff_tick = diverged
		rec.persys_checkpoints = cps.size() + 1
		var ps := {}
		for k in acc:
			ps[k] = snappedf(float(acc[k]) / maxf(1.0, float(n)), 0.0001)
		rec.persys = ps
		if h2 != h:
			print("BENCH13 PERSYS_DIVERGED scene=%s first_diff_tick=%d timed=%s replica=%s: per-system table NOT trustworthy; update _step_timed to SimWorld.step" % [name, diverged, h.left(12), h2.left(12)])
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

func _config(map_id: String, facs: Array, g13 := false) -> Dictionary:
	var c := SimWorld.default_config()
	c.map = map_id
	c.dev_map = true
	c.victory = "endless"
	var sides := []
	for i in facs.size():
		sides.append({"faction": facs[i], "stage": 8, "credits": 5000, "ai": g13 and i == 1, "name": "S%d" % i, "team": i})
	c.sides = sides
	if g13:
		c.network13 = true   # the G13 scenes switch the network on themselves; --g13-key is for the G12 scenes
	if g13_key != "":
		c[g13_key] = true   # HOOK (off by default): the G13 network switch named in CONTRACTS.md
	return c


func _build(spec: Dictionary) -> Dictionary:
	var st: Dictionary
	if spec.has("g13") and not _g13_ready():
		print("BENCH13 SKIP scene: this tree has no G13 slice 2 (Network13 / Freight13 / Raids13 missing)")
		return {}
	if String(spec.kind) == "lp":
		st = _build_lp(1000, 150, 7, 5)
	else:
		st = _build_fight(String(spec.map), int(spec.units), ["human_a", "human_b"], spec.has("g13"))
	st.bunkers = []
	if spec.has("g13"):
		st.g13 = _add_g13(st, spec.g13)
	if int(spec.bunkers) > 0:
		_add_bunkers(st, int(spec.bunkers))
	return st


## Same units, cells and orders as tools/scale_bench.gd build(map, n, facs, "fight"): its AB "2k_fight" / "10k_fight".
func _build_fight(map_id: String, n: int, facs: Array, g13 := false) -> Dictionary:
	var w := SimWorld.new_match(_config(map_id, facs, g13))
	if g13:
		w.ai_state[1].next_think_tick = 1 << 40   # side 1 is an AI side only so Raids13 counts it as a raider; it never thinks
	else:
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


# ---------------------------------------------------------------- G13 slice 2 scenes (freight<N>, raids<N>)

var _m := {}   # G13 script files by name; loaded only when the tree has them (the bench must still parse on the G12 tree)


func _mod(name: String):
	if not _m.has(name):
		var p := "res://sim/systems/%s.gd" % name
		_m[name] = load(p) if ResourceLoader.exists(p) else null
	return _m[name]


func _g13_ready() -> bool:
	for n in ["network13", "links13", "trips13", "stock13", "freight13", "fullfloor13", "raids13"]:
		if _mod(n) == null:
			return false
	return true


## Straight surface line of cells from a to b (the link's route for the scene; the real route is bored, the cost does not depend on it).
func _line(a: Vector2i, b: Vector2i) -> Array:
	var cells := []
	var steps := maxi(1, maxi(absi(b.x - a.x), absi(b.y - a.y)))
	for i in steps + 1:
		var c := Vector2i(roundi(lerpf(float(a.x), float(b.x), float(i) / float(steps))), roundi(lerpf(float(a.y), float(b.y), float(i) / float(steps))))
		if cells.is_empty() or cells[cells.size() - 1] != c:
			cells.append(c)
	return cells


## The first portal of e without a link, else a new one on B1, then B2 (as tests/test_freight13.gd _free_portal).
func _free_portal(w: SimWorld, e: Dictionary, portals: Dictionary) -> int:
	var net: Dictionary = w.sys_state.network13
	for pid in portals[int(e.id)]:
		if int(net.portals[pid].get("link", -1)) < 0:
			return int(pid)
	for fi in [0, 1]:   # two portals fit the north zone of a floor (5 wide, x <= 13): a third stands on B2
		for x in range(3, 9):
			var pid: int = _mod("links13").build_portal_now(w, e, e.understrike_floors[fi], x)
			if pid >= 0:
				portals[int(e.id)].append(pid)
				return pid
	return -1


## An open link between two bunkers, written as C3 writes one (as tests/test_freight13.gd _link).
func _make_link(w: SimWorld, a: Dictionary, b: Dictionary, portals: Dictionary) -> int:
	var net: Dictionary = w.sys_state.network13
	var pa := _free_portal(w, a, portals)
	var pb := _free_portal(w, b, portals)
	if pa < 0 or pb < 0:
		return -1
	var cells := _line(a.cell, b.cell)
	var lid := w._new_id()
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": cells.size() - 1, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


func _squad(w: SimWorld, at: Vector2, count: int) -> int:
	var def := _unit_def("human_b", "infantry")
	var made := 0
	for k in count:
		var p := _clamp_in(w, at + Vector2(0.4 * float(k % 3), 0.4 * float(k / 3)))
		w.spawn_unit(def, 1, p)
		made += 1
	return made


## G13 on: n Human A bunkers in a ring round the HQ (ascending angle), a link between neighbours and n/5 chords, then the
## mode's load: "freight" = one standing order per bunker, carriers, raider squads of 3 on the first links, 2 full floors
## upgrading; "raids" = a 6-unit enemy squad at every link's middle and every link already seen. Returns what was really built.
func _add_g13(st: Dictionary, g: Dictionary) -> Dictionary:
	var w: SimWorld = st.w
	var n := int(g.n)
	var out := {"mode": g.mode, "bunkers": 0, "links": 0, "chords": 0, "orders": 0, "orders_refused": 0, "carriers": 0, "raiders": 0,
		"upgrades": 0, "upgrades_refused": 0, "refusals": []}
	w.factions[0].stage = 10
	w.factions[0].credits = 400000
	for k in ["ore", "timber", "salvage", "fuel"]:
		w.factions[0].stock[k] = 20000
	var hqs: Array = w.buildings_of(0, "hq")
	if hqs.is_empty():
		print("BENCH13 no HQ for player 0: no G13 scene")
		return out
	var hq: Dictionary = hqs[0]
	var bs: Array = []
	for ring in range(4, 44, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bs.size() >= n:
				break
			if not Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				continue
			var ok := true
			for o in bs:
				ok = ok and absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) >= G13_SPACING
			if ok:
				bs.append(w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)])
	var c0 := Vector2(hq.cell)
	bs.sort_custom(func(a, b): return (Vector2(a.cell) - c0).angle() < (Vector2(b.cell) - c0).angle())
	var portals := {}
	for e in bs:
		Understrike.setup_practice(w, e)
		e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
		e.understrike_floors[0].vehicles = []
		e.portal = _mod("links13").build_portal_now(w, e, e.understrike_floors[0], 3)
		portals[int(e.id)] = [int(e.portal)]
	out.bunkers = bs.size()
	if bs.size() < n:
		print("BENCH13 WARNING placed %d of %d G13 bunkers" % [bs.size(), n])
	var pairs := []
	for i in bs.size():
		if bs.size() > 2 or i == 0:
			pairs.append([i, (i + 1) % bs.size()])
	for k in bs.size() / 5:
		pairs.append([2 * k, 2 * k + bs.size() / 2])
		out.chords += 1
	var lids := []
	for p in pairs:
		var lid := _make_link(w, bs[p[0]], bs[p[1]], portals)
		if lid >= 0:
			lids.append(lid)
	out.links = lids.size()
	if String(g.mode) == "raids":
		var net: Dictionary = w.sys_state.network13
		net["seen"] = {1: {}}
		for lid in lids:
			var route: Array = net.links[lid].route
			out.raiders += _squad(w, Vector2(route[route.size() / 2]) + Vector2(0.5, 0.5), 6)
			net.seen[1][lid] = 0
		return out
	# freight: even bunkers hold fuel, odd bunkers hold ore; bunker i keeps the other one from bunker i+1
	for i in bs.size():
		var key := "fuel" if i % 2 == 0 else "ore"
		_mod("stock13").put(w, bs[i], key, 600)
	for i in bs.size():
		var src: Dictionary = bs[(i + 1) % bs.size()]
		var key := "ore" if i % 2 == 0 else "fuel"
		var cmd := {"type": "network13_keep", "issuer": 0, "building_id": int(bs[i].id), "key": key, "amount": 300, "source": int(src.id)}
		var why: String = w.preview_command(cmd)
		if why == "":
			w.submit(cmd)
			out.orders += 1
		else:
			out.orders_refused += 1
			out.refusals.append("keep %s: %s" % [key, why])
	for k in int(g.carriers):
		var e: Dictionary = bs[(k * bs.size()) / int(g.carriers)]
		if not Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], String(_mod("freight13").CARRIER)).is_empty():
			out.carriers += 1
	for k in int(g.squads):   # raider squads of 3 at the middle of evenly spread links (they find the link by the rule of D12)
		if not lids.is_empty():
			var route: Array = w.sys_state.network13.links[lids[(k * lids.size()) / int(g.squads)]].route
			out.raiders += _squad(w, Vector2(route[route.size() / 2]) + Vector2(0.5, 0.5), 3)
	for k in mini(int(g.floors), bs.size()):   # the small Storage on B3 of the last bunkers (B1 has the portal: a Workshop there is refused)
		var e: Dictionary = bs[bs.size() - 1 - k]
		var fl: Dictionary = e.understrike_floors[2]
		var cmd := {"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(e.id), "floor_id": int(fl.id)}
		var why: String = w.preview_command(cmd)
		if why == "":
			w.submit(cmd)
			out.upgrades += 1
		else:
			out.upgrades_refused += 1
			out.refusals.append("upgrade: " + why)
	return out


## Network13* event counts of this tick, to show in the record what the scene really did.
func _count_events(w: SimWorld, acc: Dictionary) -> void:
	for ev in w.events:
		var t := String(ev.get("type", ""))
		if t.begins_with("Network13") or t.begins_with("Floor13") or t.begins_with("Raid13"):
			acc[t] = int(acc.get(t, 0)) + 1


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


## Bench-local copy of SimWorld.step() (sim/world.gd:687-736, no replay / live-mode / render snapshot) timing each part, including
## the G13 end-of-step Stock13.reconcile and a copy of Network13.tick split by part. Its state must hash the same as the real step
## (checked every --check-every ticks in _run_scene: PERSYS_DIVERGED); when SimWorld.step or Network13.tick change, change this.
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
	var net_on: bool = w.sys_state.has("network13") and C.has("Network13")
	if net_on:
		t = _net_timed(w, C, acc, t)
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
	if net_on and C.has("Stock13"):
		C.Stock13.reconcile(w)   # G13 slice 2 (D5): the real step's last system
		t = _lap(acc, "n13.reconcile_end", t)
	for ev in w.events:
		w.event_log.append(ev)
	if w.event_log.size() > SimWorld.EVENT_LOG_MAX:
		w.event_log = w.event_log.slice(w.event_log.size() - SimWorld.EVENT_LOG_MAX)
	w._stepping = false
	_lap(acc, "end.event_log", t)


## Copy of Network13.tick (sim/systems/network13.gd:306-325) with a lap per part: n13.reconcile (step 0), n13.intake, n13.owner_sync,
## n13.links, n13.trips, n13.practice, n13.freight, n13.fullfloor, n13.raids. Falls back to one lap when a part is missing.
func _net_timed(w: SimWorld, C: Dictionary, acc: Dictionary, t: int) -> int:
	var N: Dictionary = C.Network13.get_script_constant_map()
	for k in ["Stock13", "Links13", "Trips13", "Freight13", "FullFloor13", "Raids13", "OWNER_SYNC_TICKS", "KEY"]:
		if not N.has(k):
			C.Network13.tick(w)
			return _lap(acc, "sys.network13", t)
	var net: Dictionary = w.sys_state[N.KEY]
	N.Stock13.reconcile(w)
	t = _lap(acc, "n13.reconcile", t)
	if net.has("orders"):
		N.Stock13.intake(w)
	t = _lap(acc, "n13.intake", t)
	if w.tick % int(N.OWNER_SYNC_TICKS) == 0:
		var ids: Array = net.bunkers.keys()
		ids.sort()
		for id in ids:
			var entrance: Dictionary = w.entities.get(id, {})
			if not entrance.is_empty() and int(entrance.owner) != int(net.bunkers[id].owner):
				N.Stock13.on_capture(w, entrance, int(net.bunkers[id].owner), int(entrance.owner))
				net.bunkers[id].owner = int(entrance.owner)
	t = _lap(acc, "n13.owner_sync", t)
	if not net.links.is_empty():
		N.Links13.tick(w)
	t = _lap(acc, "n13.links", t)
	if not net.trips.is_empty() or net.has("loads"):
		N.Trips13.tick(w)
	t = _lap(acc, "n13.trips", t)
	if net.has("practice"):
		_mod("practice13").tick(w)
	t = _lap(acc, "n13.practice", t)
	if not break_replica:
		N.Freight13.tick(w)
	t = _lap(acc, "n13.freight", t)
	N.FullFloor13.tick(w)
	t = _lap(acc, "n13.fullfloor", t)
	N.Raids13.tick(w)
	return _lap(acc, "n13.raids", t)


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
