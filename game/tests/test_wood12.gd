extends "res://tests/test_base.gd"
## G12 close-out timber (sim/systems/timber12.gd, docs/g12/WOOD_DESIGNS.md): timber costs, the three wood buildings and
## their gatherer vehicles, the two workers, the cut-haul-saw cycle, save and load. With land use off nothing changes.
## Also item 5: each side farms from its own main supply building; Machine does not farm.

const T12 = preload("res://sim/systems/timber12.gd")
const L = preload("res://sim/systems/land12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_wood12.sav"
const T := 20


func _match(fac := "human_a", extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = fac
	c.sides[1].ai = false
	c.land = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


## Top-left cell of free ground for an n x n building near side 0's headquarters (one free cell all round).
func _site(w: SimWorld, n: int) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var c0 := Vector2i(hq.cell) + Vector2i(int(hq.size) / 2, int(hq.size) / 2)
	for r in range(4, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if L.ground_free(w, o - Vector2i(1, 1), n + 2):
					return o
	return Vector2i(-1, -1)


## A finished wood building of side 0, registered (its vehicle parked).
func _yard(w: SimWorld) -> int:
	var def := T12.wood_building_for(w, 0)
	var o := _site(w, int(Content.building(def).size))
	var bid := w.spawn_building(def, 0, o, true)
	_steps(w, T + 5)
	return bid


func _workers(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for u in w.units_of(fid):
		if T12.is_worker_def(String(u.def)):
			out.append(int(u.id))
	out.sort()
	return out


func test_off_changes_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	_steps(w, 40)
	check(not w.sys_state.has("timber12"), "no timber state without land: true")
	check(not (w.factions[0].stock as Dictionary).has("timber"), "no timber stock")
	check_eq(T12.cost_of(w, 0, "barracks"), Content.building("barracks").cost, "costs are the def costs")
	check_eq(w.cost_of(0, "guard_tower"), Content.building("guard_tower").cost, "the world cost function too")
	var o := _site(w, 4)
	var eng := _workers(w, 0)
	check(w.preview_command({"type": "build", "issuer": 0, "unit_ids": eng, "def": "a_timber_yard", "origin": o}).contains("Land use"),
		"a wood building is refused")
	check(w.preview_command({"type": "assign12", "issuer": 0, "unit_ids": eng, "building_id": int(w.buildings_of(0)[0].id)}).contains("off"),
		"worker orders are refused")


func test_costs_and_stock() -> void:
	var w := _match("human_a", {"sides": [{"faction": "human_a", "credits": 5000}, {"faction": "machine", "ai": false, "credits": 5000}]})
	var start := int(T12.rules().start_stock)
	check_eq(T12.timber(w, 0), start, "Human A starts with timber")
	check(not (w.factions[1].stock as Dictionary).has("timber"), "Machine has no timber")
	check_eq(int(T12.cost_of(w, 0, "barracks").get("timber", 0)), 75, "a 300-credit barracks adds 75 timber")
	check_eq(int(T12.cost_of(w, 0, "barracks").credits), 300, "and keeps its credits")
	var gt := T12.cost_of(w, 0, "guard_tower")
	check(int(gt.timber) > int(gt.credits) and int(gt.credits) < int(Content.building("guard_tower").cost.credits), "a guard tower is mostly timber: %s" % str(gt))
	check(int(T12.cost_of(w, 0, "x_tunnel_entrance").get("timber", 0)) > 0, "tunnel shoring costs timber")
	check(not T12.cost_of(w, 0, "a_timber_yard").has("timber"), "the wood building costs no timber")
	check_eq(T12.cost_of(w, 1, "m_assembler"), Content.building("m_assembler").cost, "Machine costs stay as they are")
	check_eq(T12.cost_of(w, 1, "s_sandbags"), Content.building("s_sandbags").cost, "even for shared field works")
	check(not (Content.production("engineer").cost as Dictionary).has("timber"), "units never cost timber")
	# building spends timber and a cancelled foundation gives it back
	var eng := _workers(w, 0)
	var o := _site(w, 3)
	check_eq(_do(w, {"type": "build", "unit_ids": [eng[0]], "def": "barracks", "origin": o}), "", "a barracks is started")
	check_eq(T12.timber(w, 0), start - 75, "it took 75 timber")
	var bid := -1
	for b in w.buildings_of(0, "barracks"):
		bid = int(b.id)
	check_eq(int(w.entities[bid].paid.get("timber", 0)), 75, "the foundation records the timber paid")
	check_eq(_do(w, {"type": "cancel_building", "building_id": bid}), "", "cancelled")
	check_eq(T12.timber(w, 0), start, "and the timber came back")
	w.factions[0].stock.timber = 10
	check(w.preview_command({"type": "build", "issuer": 0, "unit_ids": [eng[0]], "def": "barracks", "origin": o}).contains("timber"),
		"short of timber, no barracks")


func test_field_work_line_pays_timber_and_refunds_it() -> void:
	var w := _match()
	var start := T12.timber(w, 0)
	var eng := _workers(w, 0)
	var o := _site(w, 1)
	var each := w.cost_of(0, "s_sandbags")
	check(int(each.timber) > int(each.credits), "a sandbag segment is mostly timber: %s" % str(each))
	check_eq(_do(w, {"type": "build_line", "unit_ids": [eng[0]], "def": "s_sandbags", "from": [o.x, o.y], "to": [o.x + 2, o.y]}), "", "a sandbag line is ordered")
	var sid := -1
	for i in 10 * T:
		for b in w.buildings_of(0, "s_sandbags"):
			sid = int(b.id)
		if sid >= 0:
			break
		w.step()
	check(sid >= 0, "the first segment is started")
	_do(w, {"type": "stop", "unit_ids": [eng[0]]})
	check_eq(int(w.entities[sid].paid.get("timber", 0)), int(each.timber), "the segment records the timber paid")
	check_eq(T12.timber(w, 0), start - int(each.timber), "the line paid timber for it")
	check_eq(_do(w, {"type": "cancel_building", "building_id": sid}), "", "the segment is cancelled")
	check_eq(T12.timber(w, 0), start, "and its timber came back")


func test_wood_building_gets_its_vehicle_parked() -> void:
	for fac in ["human_a", "human_b", "shadow_coalition"]:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var y := T12.yard(w, bid)
		check(int(y.vehicle) >= 0, "%s: the finished %s has its vehicle" % [fac, String(b.def)])
		var v: Dictionary = w.entities[int(y.vehicle)]
		check_eq(String(v.def), T12.vehicle_for(String(b.def)), "%s: the right vehicle" % fac)
		check((v.pos as Vector2).distance_to(T12.dock(w, b)) <= 0.5, "%s: parked in its lane: %s against %s" % [fac, str(v.pos), str(T12.dock(w, b))])
		check(Rect2(Vector2(b.cell), Vector2(int(b.size), int(b.size))).has_point(v.pos), "%s: the lane is inside the building" % fac)
		check_eq(float(v.facing), T12.dock_facing(b), "%s: nose to the open edge" % fac)
		check_eq((v.w12 as Dictionary).keys(), ["st", "load", "max", "driver", "home", "cp", "up"], "%s: vehicle w12 fields" % fac)
		check_eq(String(v.w12.st), "park", "%s: parked" % fac)
		check_eq(int(v.w12.driver), -1, "%s: no driver yet" % fac)
		check_eq((b.w12 as Dictionary).keys(), ["logs", "max", "driver", "yard", "saw", "sp", "xf", "src", "sawn", "bd"], "%s: building w12 fields" % fac)
		check_eq(T12.wood_building_for(w, 0), String(b.def), "%s: its wood building" % fac)


func test_two_workers_driver_then_yard() -> void:
	var w := _match()
	var bid := _yard(w)
	var eng := _workers(w, 0)
	var recon := -1
	for u in w.units_of(0):
		if String(u.def) == "recon":
			recon = int(u.id)
	check(_do(w, {"type": "assign12", "unit_ids": [recon], "building_id": bid}).contains("Only work crews"), "a soldier cannot work there")
	check_eq(_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1], eng[2]], "building_id": bid}), "", "three crews sent")
	check_eq(T12.worker_of(w, eng[0]).role, "driver", "the first is the driver")
	check_eq(T12.worker_of(w, eng[1]).role, "yard", "the second the yard worker")
	check(T12.worker_of(w, eng[2]).is_empty(), "the third is not taken")
	check(w.preview_command({"type": "assign12", "issuer": 0, "unit_ids": [eng[2]], "building_id": bid}).contains("Two workers"), "never more than two")
	_steps(w, 20 * T)
	var y := T12.yard(w, bid)
	check_eq(int(y.driver), eng[0], "the driver is in")
	check_eq(int(y.yard), eng[1], "the yard worker is in")
	check_eq(int(w.entities[eng[0]].get("garrisoned_in", -1)), bid, "inside the building, hidden like a garrison")
	check_eq(int(w.entities[eng[1]].get("garrisoned_in", -1)), bid, "both")
	check_eq(int(w.entities[int(y.vehicle)].w12.driver), eng[0], "the vehicle shows its driver")
	check_eq(_do(w, {"type": "unassign12", "building_id": bid, "role": "yard"}), "", "the yard worker is taken off")
	check(not w.entities[eng[1]].has("garrisoned_in"), "and steps out")
	check_eq(int(T12.yard(w, bid).yard), -1, "the yard has no yard worker")
	check_eq(_do(w, {"type": "unassign12", "building_id": bid, "role": "driver"}), "", "the driver is taken off")
	var v: Dictionary = w.entities[int(T12.yard(w, bid).vehicle)]
	check_eq(String(v.w12.st), "park", "the vehicle stays parked")
	check_eq(int(v.w12.driver), -1, "with no driver")
	check(w.preview_command({"type": "unassign12", "issuer": 0, "building_id": bid, "role": "driver"}).contains("no driver"), "nobody left to take off")
	# another order to a worker inside ends the job
	_do(w, {"type": "assign12", "unit_ids": [eng[2]], "building_id": bid})
	_steps(w, 20 * T)
	check_eq(int(T12.yard(w, bid).driver), eng[2], "a new driver")
	_do(w, {"type": "move", "unit_ids": [eng[2]], "target": Vector2(w.factions[0].spawn) + Vector2(2.5, 2.5)})
	_steps(w, 2 * T)
	check_eq(int(T12.yard(w, bid).driver), -1, "a move order takes the driver off the job")


func _wood_sum(w: SimWorld) -> float:
	var s := 0.0
	for x in w.sys_state.land12.wood:
		s += float(x)
	return s


func test_cycle_cuts_hauls_and_saws() -> void:
	var w := _match()
	var idle := _match()          # the same match with nobody at work: regrowth alone
	var bid := _yard(w)
	_yard(idle)
	var eng := _workers(w, 0)
	var t0 := T12.timber(w, 0)
	_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1]], "building_id": bid})
	idle.step()
	var seen := {}
	var vid := int(T12.yard(w, bid).vehicle)
	for s in 180:
		_steps(w, T)
		_steps(idle, T)
		seen[String(w.entities[vid].w12.st)] = true
	for st in ["drive", "cut", "haul", "unload"]:
		check(seen.has(st), "the vehicle went through '%s' (%s)" % [st, str(seen.keys())])
	var cut := _wood_sum(idle) - _wood_sum(w)
	check(cut >= 30.0, "the woodland was cut: %.0f less than in the same match with nobody at work" % cut)
	var got := int(L.earned(w, 0).timber)
	check(got >= 60, "timber was sawn: %d" % got)
	check_eq(T12.timber(w, 0) - t0, got, "and it reached the side's stock")
	check(String(L.report_lines(w, 0)[0]).contains("Timber sawn"), "the report counts it")
	check(String(L.info(w, w.entities[bid])[0]).begins_with("Log deck"), "the building card shows the deck")


func test_driver_alone_saws_slower_than_both() -> void:
	var got := {}
	for both in [false, true]:
		var w := _match()
		var bid := _yard(w)
		var eng := _workers(w, 0)
		for i in (w.sys_state.land12.wood as Array).size():
			w.sys_state.land12.wood[i] = 0.0          # no woodland left: the driver parks and saws
			w.sys_state.land12.cap[i] = 0.0
		var ids: Array = [eng[0], eng[1]] if both else [eng[0]]
		_do(w, {"type": "assign12", "unit_ids": ids, "building_id": bid})
		_steps(w, 20 * T)
		w.entities[bid].w12.logs = 30
		var t0 := T12.timber(w, 0)
		_steps(w, 10 * T)
		got[both] = T12.timber(w, 0) - t0
		check_eq(int(w.entities[bid].w12.saw), 2 if both else 1, "workers sawing: %d" % int(w.entities[bid].w12.saw))
		check_eq(String(w.entities[int(T12.yard(w, bid).vehicle)].w12.st), "saw", "the vehicle is parked, its driver sawing")
	check(int(got[false]) > 0, "the driver alone saws: %d timber in 10 s" % int(got[false]))
	check(int(got[true]) > 2 * int(got[false]), "both together saw much faster: %d against %d" % [int(got[true]), int(got[false])])


func test_lost_vehicle_is_rebuilt() -> void:
	var w := _match("human_a", {"sides": [{"faction": "human_a", "credits": 5000}, {"faction": "machine", "ai": false}]})
	var bid := _yard(w)
	var eng := _workers(w, 0)
	_do(w, {"type": "assign12", "unit_ids": [eng[0]], "building_id": bid})
	_steps(w, 20 * T)
	var vid := int(T12.yard(w, bid).vehicle)
	var b: Dictionary = w.entities[bid]
	check(T12.can_produce(w, b, "a_timber_harwarder") != "", "no second vehicle while it has one")
	w.destroy(vid, "test", 1)
	_steps(w, 2 * T)
	check_eq(int(T12.yard(w, bid).vehicle), -1, "the vehicle is lost")
	check_eq(int(T12.yard(w, bid).driver), eng[0], "the driver waits inside")
	check_eq(T12.can_produce(w, b, "a_timber_harwarder"), "", "now it can be rebuilt")
	check_eq(_do(w, {"type": "queue_unit", "building_id": bid, "item": "a_timber_harwarder"}), "", "rebuild ordered (credits)")
	_steps(w, 30 * T)
	var nv := int(T12.yard(w, bid).vehicle)
	check(nv >= 0 and nv != vid, "the new vehicle belongs to the building")
	check_eq(int(w.entities[nv].w12.home), bid, "and knows its home")


func test_save_and_load_mid_cycle() -> void:
	var w := _match()
	var bid := _yard(w)
	var eng := _workers(w, 0)
	_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1]], "building_id": bid})
	_steps(w, 45 * T)
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and w2.sys_state.has("timber12"), "the timber state is in the save")
	if w2 != null:
		check_eq(T12.yard(w2, bid), T12.yard(w, bid), "the yard is the same after loading")
		_steps(w, 40 * T)
		_steps(w2, 40 * T)
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")


## Item 5 (owner, 2026-12-06): each side farms from its main supply building; Machine does not farm.
func test_farms_from_each_sides_supply_building() -> void:
	var want := {"human_a": "depot", "human_b": "b_salvage_yard", "shadow_coalition": "x_black_market", "machine": "m_reprocessor"}
	for fac in want:
		var w := _match(fac)
		var o := _site(w, 2)
		var bid := w.spawn_building(String(want[fac]), 0, o, true)
		if fac == "machine":
			check(not L.is_supply(w, w.entities[bid]), "Machine's %s is not a farm site" % String(want[fac]))
			check(w.preview_command({"type": "farm12", "issuer": 0, "building_id": bid}).contains("supply"), "Machine cannot farm")
		else:
			check(L.is_supply(w, w.entities[bid]), "%s farms from its %s" % [fac, String(want[fac])])


func test_each_human_side_builds_staffs_and_earns() -> void:
	for fac in ["human_a", "human_b", "shadow_coalition"]:
		var w := _match(fac, {"sides": [{"faction": fac, "credits": 5000}, {"faction": "machine", "ai": false}]})
		var def := T12.wood_building_for(w, 0)
		var eng := _workers(w, 0)
		var o := _site(w, int(Content.building(def).size))
		check_eq(_do(w, {"type": "build", "unit_ids": [eng[0], eng[1], eng[2]], "def": def, "origin": o}), "", "%s: the %s is started" % [fac, def])
		var bid := -1
		for b in w.buildings_of(0, def):
			bid = int(b.id)
		for s in 90:
			_steps(w, T)
			if bool(w.entities[bid].built) and int(T12.yard(w, bid).get("vehicle", -1)) >= 0:
				break
		check(bool(w.entities[bid].built) and int(T12.yard(w, bid).vehicle) >= 0, "%s: built, with its vehicle" % fac)
		check_eq(_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1]], "building_id": bid}), "", "%s: two workers sent" % fac)
		_steps(w, 120 * T)
		check(int(L.earned(w, 0).timber) > 0, "%s: timber earned: %d" % [fac, int(L.earned(w, 0).timber)])


## Owner 2026-12-06: "i want 5-7 timber per log". Each log gives 5, 6 or 7 boards (one timber each), the same for the
## same building and log count, about 6 on average.
func test_yield_five_to_seven_per_log() -> void:
	var hist := {}
	var tot := 0
	var n := 0
	for bid in [3, 17, 140, 2203]:
		for k in 300:
			var g := T12.boards(bid, k)
			hist[g] = int(hist.get(g, 0)) + 1
			tot += g
			n += 1
			if g != T12.boards(bid, k):
				check(false, "the same building and log count give the same boards")
	check(hist.keys().all(func(x): return int(x) >= 5 and int(x) <= 7), "every log gives 5 to 7: %s" % str(hist))
	check(hist.size() == 3, "all of 5, 6 and 7 happen: %s" % str(hist))
	var mean := float(tot) / float(n)
	check(absf(mean - 6.0) < 0.15, "the long-run average is close to 6: %.3f" % mean)
	# in a match: every TimberSawn gives the log's boards, and the stock goes up one board at a time
	var w := _match()
	var bid2 := _yard(w)
	var eng := _workers(w, 0)
	for i in (w.sys_state.land12.wood as Array).size():
		w.sys_state.land12.wood[i] = 0.0
		w.sys_state.land12.cap[i] = 0.0
	_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1]], "building_id": bid2})
	_steps(w, 20 * T)
	w.entities[bid2].w12.logs = 12
	var t0 := T12.timber(w, 0)
	var jumps := 0
	var logs := 0
	var given := 0
	var last := t0
	for i in 40 * T:
		w.step()
		var now := T12.timber(w, 0)
		if now - last > 1:
			jumps += 1
		last = now
		for ev in w.events:
			if String(ev.type) == "TimberSawn" and int(ev.building) == bid2:
				logs += 1
				given += int(ev.timber)
				check(int(ev.timber) >= 5 and int(ev.timber) <= 7, "a sawn log gave %d" % int(ev.timber))
	check(logs >= 5, "logs were sawn: %d" % logs)
	check(T12.timber(w, 0) - t0 >= given, "every board reached the stock: %d >= %d" % [T12.timber(w, 0) - t0, given])
	check_eq(jumps, 0, "the stock went up one board at a time")


## wood12pb pacing: the contract fields move in small steps every tick, logs go one at a time, and the transfer
## device feeds the saw table from the parked vehicle (Human A) or the pile.
func test_flow_moves_in_small_steps() -> void:
	for fac in ["human_a", "human_b", "shadow_coalition"]:
		var w := _match(fac)
		var bid := _yard(w)
		var eng := _workers(w, 0)
		_do(w, {"type": "assign12", "unit_ids": [eng[0], eng[1]], "building_id": bid})
		var srcs := {}
		var big := 0.0
		var seen := {}
		var prev := {}
		var waited := 0
		for i in 240 * T:
			w.step()
			var bw: Dictionary = w.entities[bid].w12
			var y: Dictionary = w.sys_state.timber12.yards[bid]
			var v = w.entities.get(int(y.v))
			if String(bw.src) != "":
				srcs[String(bw.src)] = true
			var now := {"xf": float(bw.xf), "sp": float(bw.sp)}
			if v != null:
				now["cp"] = float(v.w12.cp)
				now["up"] = float(v.w12.up)
				seen[String(v.w12.st)] = true
				var ws := T12.wait_spot(w, w.entities[bid])
				if ws.x >= 0.0 and (v.pos as Vector2).distance_to(ws) <= 1.5:
					waited += 1
			for k in now:
				if prev.has(k) and float(now[k]) > float(prev[k]) and float(prev[k]) >= 0.0:
					big = maxf(big, float(now[k]) - float(prev[k]))
				if float(now[k]) > 1.0:
					check(false, "%s: %s above 1" % [fac, k])
			prev = now
		check(big <= 0.07, "%s: no progress field jumps more than 0.07 a tick: %.3f" % [fac, big])
		check(int(w.entities[bid].w12.sawn) >= 10, "%s: logs sawn: %d" % [fac, int(w.entities[bid].w12.sawn)])
		check(srcs.has("pile"), "%s: the device took logs from the pile: %s" % [fac, str(srcs.keys())])
		if fac == "human_a":
			check(srcs.has("truck"), "human_a: the yard crane took logs straight off the harwarder: %s" % str(srcs.keys()))
		if fac == "shadow_coalition":
			check(not srcs.has("truck"), "shadow: the gantry never reaches the truck")
		check(seen.has("unload"), "%s: the vehicle unloaded: %s" % [fac, str(seen.keys())])
