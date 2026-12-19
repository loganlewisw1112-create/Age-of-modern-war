extends "res://tests/test_base.gd"
## G13 slice 2 fix (B-144, CONTRACTS A53): a freight carrier loads and unloads kneeling on the portal floor, never in its bay.
## Goods move between Storage and the deck only inside trip.kneel (kneel, work, rise); stock + cargo is constant on every tick through the
## run, a cut that holds and turns the carrier back, and the arrival. Trips13.portal_view is what the view reads.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")

const LENGTH := 20
const CARRIER := "a_g13_carrier"
const FUEL := 5000
const WANT := 250
const HAVE := 300


func _world() -> SimWorld:
	var w := make_world({"network13": true})
	w.factions[0].stock["fuel"] = FUEL
	return w


func _bunker(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := {}
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	return e


## Bunkers A and B joined by one open link; an empty carrier in A's bay; HAVE fuel in A's Storage and a job A -> B for WANT of it.
## `job` false (B-207): no job; WANT of the fuel is already aboard the carrier, as after a player's loading, and the caller sends it.
func _job(w: SimWorld, job := true) -> Dictionary:
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in LENGTH + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": LENGTH, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	if carrier.is_empty() or Stock13.put(w, a, "fuel", HAVE if job else HAVE - WANT) != (HAVE if job else HAVE - WANT):
		return {}
	if not job:
		carrier.cargo = {"goods": {"fuel": WANT}, "vehicle": {}}
		return {"a": a, "b": b, "lid": lid, "carrier": carrier, "ship": {"trip": -1}, "pa": pa, "pb": pb}
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(a.id), "to": int(b.id), "carrier": int(carrier.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": {"fuel": WANT}, "ticks": 0, "reason": ""}
	if Trips13.start_carrier(w, ship) != "":
		return {}
	net.shipments = {int(ship.id): ship}
	return {"a": a, "b": b, "lid": lid, "carrier": carrier, "ship": ship, "pa": pa, "pb": pb}


func _total(w: SimWorld, s: Dictionary) -> int:
	return Stock13.stock_of(w, s.a, "fuel") + Stock13.stock_of(w, s.b, "fuel") + int(Trips13.goods_of(s.carrier).get("fuel", 0))


func _trip(w: SimWorld, s: Dictionary) -> Dictionary:
	return w.sys_state.network13.trips.get(int(s.ship.trip), {})


## Steps until `done` (a Callable taking the trip) or the trip is over; every tick checks stock + cargo and count_check. Returns the log.
func _run(w: SimWorld, s: Dictionary, done: Callable, limit := 3000) -> Dictionary:
	var log := {"errors": [], "kneel": [], "moved_outside": [], "last": {}, "edges": []}
	for i in limit:
		w.step()
		for e in Network13.count_check(w):
			log.errors.append("tick %d: %s" % [w.tick, e])
		if _total(w, s) != HAVE:
			log.errors.append("tick %d: fuel %d != %d" % [w.tick, _total(w, s), HAVE])
		var t := _trip(w, s)
		var now := {"a": Stock13.stock_of(w, s.a, "fuel"), "b": Stock13.stock_of(w, s.b, "fuel"), "cargo": int(Trips13.goods_of(s.carrier).get("fuel", 0))}
		if t.is_empty():
			if log.last.has("now") and log.last.now != now:   # B-208: the tick the trip is removed moves nothing
				log.moved_outside.append("tick %d trip removed: %s -> %s" % [w.tick, str(log.last.now), str(now)])
			break
		var stage := String(t.kneel.stage) if t.has("kneel") else ""
		if stage == "rise" and String(log.last.get("stage", "")) == "work":   # B-208: where the goods stand at the work -> rise edge
			log.edges.append({"op": String(t.kneel.op), "tick": w.tick, "now": now})
		var at_rest := not t.has("kneel")
		var cargo := int(Trips13.goods_of(s.carrier).get("fuel", 0))
		var prev: Dictionary = log.last
		if at_rest and prev.has("cargo") and int(prev.cargo) != cargo and not bool(prev.get("kneel", false)):
			log.moved_outside.append("tick %d phase %s cargo %d -> %d" % [w.tick, String(t.phase), int(prev.cargo), cargo])
		if t.has("kneel"):
			var v := Trips13.portal_view(w, t)
			if log.kneel.is_empty() or String(log.kneel[-1].op) != String(v.op) or String(log.kneel[-1].stage) != String(v.stage):
				log.kneel.append(v)
		log.last = {"cargo": cargo, "kneel": t.has("kneel"), "phase": String(t.phase), "stage": stage, "now": now}
		if done.call(t):
			break
	return log


func test_goods_load_and_unload_only_while_kneeling_at_the_portal() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var log := _run(w, s, func(_t): return false)
	check(not Trips13.carrier_busy(w, int(s.carrier.id)), "the job ran to its end")
	check_eq(log.moved_outside, [], "cargo changes only while kneeling (A53)")
	check_eq(log.errors, [], "stock + cargo == %d and count_check == [] on every tick" % HAVE)
	var stages: Array = log.kneel.map(func(v): return "%s:%s" % [v.op, v.stage])
	check_eq(stages, ["load:kneel", "load:work", "load:rise", "unload:kneel", "unload:work", "unload:rise"], "kneel, work, rise at each end")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), HAVE - WANT, "Bunker 1 keeps 50")
	check_eq(Stock13.stock_of(w, s.b, "fuel"), WANT, "Bunker 2 has 250")
	check(Trips13.goods_of(s.carrier).is_empty(), "the deck is empty at the end")


func test_the_carrier_is_on_the_portal_floor_when_the_goods_move() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var t := {}
	for i in 3000:
		w.step()
		t = _trip(w, s)
		if t.is_empty() or (t.has("kneel") and String(t.kneel.stage) == "work"):
			break
	if not check(not t.is_empty(), "the trip reaches its load"):
		return
	check_eq(String(t.kneel.op), "load", "a load")
	check_eq(String(t.phase), "to_portal", "at the portal, still outside the link")
	var pfloor: Dictionary = Trips13._portal_floor(w, int(t.portal))
	check_eq(int(s.carrier.get("ufloor", -1)), int(pfloor.id), "on the portal floor, not its home bay floor")
	var eye := Links13.eye(w, int(t.portal))
	check((s.carrier.ufp as Vector2).distance_to(eye) <= Trips13.EYE_REACH + 0.01, "at the eye of the portal")
	check_eq(int(Trips13.goods_of(s.carrier).get("fuel", 0)), WANT, "the goods are aboard now, not before")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), HAVE - WANT, "and left Bunker 1's Storage in the same tick")


func test_the_view_fields_follow_the_stages() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var shown: Array = []
	var cap := 0
	for i in 3000:
		w.step()
		var t := _trip(w, s)
		if t.is_empty():
			break
		var v := Trips13.portal_view(w, t)
		if v.is_empty():
			continue
		cap = int(v.capacity)
		if String(v.op) == "load":
			shown.append([String(v.stage), int(v.progress), int(v.shown), int(v.pallet_step)])
	check_eq(cap, 450, "capacity is 18 pallets of 25")
	var first: Array = shown[0] if not shown.is_empty() else []
	check_eq(first.slice(0, 1) + first.slice(2, 4), ["kneel", 0, 0], "kneeling: the bed is still empty")
	var work: Array = shown.filter(func(r): return r[0] == "work")
	check(work.size() >= 2 and int(work[-1][2]) > int(work[0][2]), "the pallets ramp during the work stage")
	check(int(work[0][3]) >= 0 and int(work[-1][3]) <= 6, "pallet_step stays inside the manifest's 6 steps")
	var steps_ok := true   # B-158: one definition of the step (the view's ceil), for every sample
	for r in shown:
		steps_ok = steps_ok and int(r[3]) == FFV.pallet_step_of(int(r[2]), cap)
	check(steps_ok, "portal_view.pallet_step is FFV.pallet_step_of(shown, capacity) (ceil) in every sample")
	var rise: Array = shown.filter(func(r): return r[0] == "rise")
	check(not rise.is_empty() and int(rise[-1][2]) == WANT and int(rise[-1][3]) == 4, "rising: all %d aboard, step 4 of 6 (ceil of 250 / 450, A53 amendment)" % WANT)
	check(Trips13.portal_view(w, {}).is_empty(), "no view without a kneel")


func test_a_cut_after_loading_holds_and_returns_the_goods_to_stock() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var log := _run(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000 and int(t.pos) < LENGTH * 1000 - 2000)
	check_eq(log.errors, [], "conserved to the cut")
	var t := _trip(w, s)
	if not check(not t.is_empty() and String(t.phase) == "in_link", "in the link, mid-trip"):
		return
	check_eq(int(Trips13.goods_of(s.carrier).get("fuel", 0)), WANT, "loaded, mid-link")
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead")
	var log2 := _run(w, s, func(tt): return String(tt.phase) == "held", 50)
	check_eq(String(_trip(w, s).get("phase", "")), "held", "held at the cut")
	var log3 := _run(w, s, func(tt): return String(tt.phase) == "returning", 1500)
	check_eq(String(_trip(w, s).get("phase", "")), "returning", "then turns back")
	var log4 := _run(w, s, func(_t): return false, 4000)
	check_eq(log2.errors + log3.errors + log4.errors, [], "stock + cargo == %d on every tick of the hold and the turn-back" % HAVE)
	var turn_stages: Array = log4.kneel.map(func(v): return "%s:%s" % [v.op, v.stage])
	check_eq(turn_stages, ["unload:kneel", "unload:work", "unload:rise"], "B-157: the turned-back carrier unloads kneeling on the portal floor")
	check_eq(log4.moved_outside, [], "B-157: no goods move outside the kneel on the turn-back, nor on the tick the trip is removed")
	check_eq(log4.edges.size(), 1, "B-208: one work -> rise edge on the turn-back")
	if log4.edges.size() == 1:
		check_eq(log4.edges[0].op, "unload", "B-208: the edge is the turn-back's unload")
		check_eq(log4.edges[0].now, {"a": HAVE, "b": 0, "cargo": 0}, "B-208: at work -> rise the goods are already in Storage and the cargo is 0")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), HAVE, "all of it is back in Bunker 1")
	check_eq(Stock13.stock_of(w, s.b, "fuel"), 0, "none reached Bunker 2")
	check(Trips13.goods_of(s.carrier).is_empty(), "the deck is empty")


## B-207: a player's send has no job and leg13 "", so a turn-back reaches _unload_here only through its returned branch.
func test_a_turned_back_player_send_unloads_kneeling_into_stock() -> void:
	var w := _world()
	var s := _job(w, false)
	if not check(not s.is_empty(), "fixture"):
		return
	w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(s.a.id), "vehicle_id": int(s.carrier.id), "to_bunker": int(s.b.id)})
	w.step()
	var trips: Dictionary = w.sys_state.network13.trips
	if not check_eq(trips.size(), 1, "the send started one trip"):
		return
	var t: Dictionary = trips[trips.keys()[0]]
	s.ship.trip = int(t.id)
	check_eq([String(t.kind), int(t.job), String(t.leg13)], ["carrier", -1, ""], "a player's send: no job, no leg")
	var log := _run(w, s, func(tt): return String(tt.phase) == "in_link" and int(tt.pos) > 2000 and int(tt.pos) < LENGTH * 1000 - 2000)
	check_eq(int(Trips13.goods_of(s.carrier).get("fuel", 0)), WANT, "the goods ride with it")
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead")
	var log2 := _run(w, s, func(_t): return false, 6000)
	check_eq(log.errors + log2.errors, [], "stock + cargo == %d on every tick" % HAVE)
	var stages: Array = log2.kneel.map(func(v): return "%s:%s" % [v.op, v.stage])
	check_eq(stages, ["unload:kneel", "unload:work", "unload:rise"], "B-207: the turned-back player send unloads kneeling on the portal floor")
	check_eq(log2.moved_outside, [], "B-207: no goods move outside the kneel")
	check_eq(log2.edges.size(), 1, "one work -> rise edge")
	if log2.edges.size() == 1:
		check_eq(log2.edges[0].now, {"a": HAVE, "b": 0, "cargo": 0}, "the goods are in Storage at work -> rise")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), HAVE, "all of it is back in Bunker 1")
	check(Trips13.goods_of(s.carrier).is_empty(), "the deck is empty")


func test_the_unloaded_event_fires_once() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	Trips13.job_event_spy = []
	_run(w, s, func(_t): return false)
	var events: Array = Trips13.job_event_spy
	Trips13.job_event_spy = null
	check_eq(events.filter(func(e): return e == "unloaded").size(), 1, "B-152: one unloaded event per delivery (%s)" % str(events))


func test_a_turned_back_carrier_fails_the_job_without_an_unloaded_event() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	_run(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000 and int(t.pos) < LENGTH * 1000 - 2000)
	Links13.cut(w, int(s.lid), "cave_in")
	Trips13.job_event_spy = []
	_run(w, s, func(_t): return false, 6000)
	var events: Array = Trips13.job_event_spy
	Trips13.job_event_spy = null
	check_eq(events.filter(func(e): return e == "unloaded" or e == "arrived_dest").size(), 0, "B-157: nothing was delivered (%s)" % str(events))
	check_eq(events.filter(func(e): return e == "failed").size(), 1, "the job fails once")


func test_a_kneeling_carrier_refuses_a_move_order_until_it_has_risen() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var refused := ""
	var after := "unset"
	var kneeled := false
	var unload_knelt := false
	for i in 3000:
		w.step()
		var t := _trip(w, s)
		if t.is_empty():
			break
		var at_b := String(t.get("kneel", {}).get("op", "")) == "unload"
		var ent: Dictionary = s.b if at_b or unload_knelt else s.a
		var floor: Dictionary = ent.understrike_floors[0]
		var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(ent.id), "bunker_unit_ids": [int(s.carrier.id)], "floor_id": int(floor.id),
			"order": "move", "target_x": 10.0, "target_y": 6.0}
		if t.has("kneel"):
			kneeled = true
			unload_knelt = unload_knelt or at_b
			var r := w.preview_command(cmd)
			if r == "":
				refused = "accepted at tick %d stage %s" % [w.tick, String(t.kneel.stage)]
				break
			check(r.contains("kneeling"), "a plain reason: %s" % r)
		elif unload_knelt:   # risen at the far portal: the order is taken
			after = w.preview_command(cmd)
			break
	check(kneeled, "the carrier knelt")
	check_eq(refused, "", "B-154: every tick of the kneel refuses a move order")
	check_eq(after, "", "once it has risen the same order is accepted")


## B-171 (CONTRACTS A57d). G12 rule: validate_command refuses a group order as a whole, with one plain reason, when any picked unit cannot
## obey (world.gd `_apply_due_commands`: a non-empty reason -> CommandRejected, nothing applied). The kneel refusal follows it.
func _order(ent: Dictionary, ids: Array, order: String) -> Dictionary:
	var floor: Dictionary = ent.understrike_floors[0]
	return {"type": "understrike_order", "issuer": 0, "building_id": int(ent.id), "bunker_unit_ids": ids, "floor_id": int(floor.id),
		"order": order, "target_x": 10.0, "target_y": 6.0}


## Steps until the carrier has begun kneeling for its load at bunker A; returns the fixture, or {} if it never did.
func _until_kneeling(w: SimWorld) -> Dictionary:
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return {}
	for i in 3000:
		w.step()
		if _trip(w, s).has("kneel"):
			return s
	check(false, "the carrier knelt")
	return {}


## Steps from a kneel at the far portal until the carrier has risen again; true when it did.
func _until_risen_at_b(w: SimWorld, s: Dictionary) -> bool:
	var knelt_at_b := false
	for i in 4000:
		w.step()
		var t := _trip(w, s)
		if t.is_empty():
			return false
		if String(t.get("kneel", {}).get("op", "")) == "unload":
			knelt_at_b = true
		elif knelt_at_b and not t.has("kneel"):
			return true
	return false


func _kneel_refuses_then_accepts(order: String) -> void:
	var w := _world()
	var s := _until_kneeling(w)
	if s.is_empty():
		return
	var r := w.preview_command(_order(s.a, [int(s.carrier.id)], order))
	check(r.contains("kneeling"), "%s is refused for a kneeling carrier with a plain reason: '%s'" % [order, r])
	if not check(_until_risen_at_b(w, s), "the carrier rose at the far portal"):
		return
	check_eq(w.preview_command(_order(s.b, [int(s.carrier.id)], order)), "", "%s is accepted once it has risen" % order)


func test_a_kneeling_carrier_refuses_move_until_it_has_risen() -> void:
	_kneel_refuses_then_accepts("move")


func test_a_kneeling_carrier_refuses_attack_move_until_it_has_risen() -> void:
	_kneel_refuses_then_accepts("attack_move")


func test_a_kneeling_carrier_refuses_hold_until_it_has_risen() -> void:
	_kneel_refuses_then_accepts("hold")


func test_stop_is_accepted_for_a_kneeling_carrier_and_does_not_cancel_the_kneel() -> void:
	var w := _world()
	var s := _until_kneeling(w)
	if s.is_empty():
		return
	var stop := _order(s.a, [int(s.carrier.id)], "stop")
	check_eq(w.preview_command(stop), "", "stop is accepted while kneeling")
	var op := String(_trip(w, s).kneel.op)
	var res := w.submit(stop)
	check(bool(res.ok), "stop is submitted")
	w.step()
	var t := _trip(w, s)
	check(t.has("kneel") and String(t.kneel.op) == op, "the kneel runs on after stop")
	for i in 3000:   # the kneel still finishes by time, and the load is on the deck
		if not _trip(w, s).has("kneel"):
			break
		w.step()
	check(not _trip(w, s).has("kneel"), "the kneel ended by itself")
	check_eq(int(Trips13.goods_of(s.carrier).get("fuel", 0)), WANT, "the carrier rose with its full load")


func test_a_mixed_selection_with_a_kneeling_carrier_is_refused_as_a_whole() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var other := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], CARRIER)
	if not check(not other.is_empty(), "a second, free vehicle in the same bunker"):
		return
	var knelt := false
	for i in 3000:
		w.step()
		if _trip(w, s).has("kneel"):
			knelt = true
			break
	if not check(knelt, "the carrier knelt"):
		return
	var both := [int(s.carrier.id), int(other.id)]
	for order in ["move", "attack_move", "hold"]:
		var r := w.preview_command(_order(s.a, both, order))
		check(r.contains("kneeling"), "G12 rule: %s for carrier + free unit is refused as a whole: '%s'" % [order, r])
		check_eq(w.preview_command(_order(s.a, [int(other.id)], order)), "", "the free unit alone takes %s" % order)
	check_eq(w.preview_command(_order(s.a, both, "stop")), "", "stop for the mixed selection is accepted")
	var res := w.submit(_order(s.a, both, "hold"))
	w.step()
	check(not (w.entities[int(s.a.id)] as Dictionary).is_empty(), "entrance still there")
	var free: Dictionary = Floor11.find_unit(s.a, int(other.id))
	check(not free.has("uorder"), "the whole order was dropped: the free unit got no hold either")
	check(bool(res.ok), "the command was accepted into the queue and rejected on its tick, like every other G12 refusal")


## B-229 (A53, A56): on a turn-back the Storage gets the crates as they come off the deck, not all at the start of the work stage.
func test_turn_back_stock_and_deck_move_together() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	_run(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000 and int(t.pos) < LENGTH * 1000 - 2000)
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead")
	_run(w, s, func(t): return t.has("kneel") and String(t.kneel.op) == "unload" and String(t.kneel.stage) == "work", 6000)
	var work_ticks := 0
	var first_stock := -1
	var mismatches := []
	var stocks := []
	for i in 3000:
		var t := _trip(w, s)
		if t.is_empty() or not t.has("kneel") or String(t.kneel.stage) != "work":
			break
		var v := Trips13.portal_view(w, t)
		var stock := Stock13.stock_of(w, s.a, "fuel")
		if first_stock < 0:
			first_stock = stock
		stocks.append(stock)
		if int(v.cargo) != int(v.shown) or stock + int(v.cargo) != HAVE:
			mismatches.append("tick %d stock %d cargo %d shown %d" % [w.tick, stock, int(v.cargo), int(v.shown)])
		work_ticks += 1
		w.step()
	check(work_ticks > 10, "the work stage runs for a while (%d ticks)" % work_ticks)
	check_eq(mismatches.slice(0, 3), [], "B-229: cargo == shown and stock + cargo == %d on every work tick" % HAVE)
	check(first_stock < HAVE, "B-229: stock is not all back at the start of the work stage (%d)" % first_stock)
	var rising := true
	for i in range(1, stocks.size()):
		if int(stocks[i]) < int(stocks[i - 1]):
			rising = false
	check(rising and int(stocks[-1]) > int(stocks[0]), "B-229: stock climbs step by step")
	_run(w, s, func(_t): return false, 4000)
	check_eq(Stock13.stock_of(w, s.a, "fuel"), HAVE, "all of it is back in Bunker 1")
	check(Trips13.goods_of(s.carrier).is_empty(), "the deck is empty")


## B-233 (revc16 play-5): "the deck is empty on the whole outbound drive". By A53 / A56 that is right: no goods are aboard, and none have left
## Storage, until the carrier kneels at the portal floor. This pins the whole story: bare and untouched on the drive, the stock leaves in the tick
## the work stage starts, and from there to the end of the rise the view draws a goods frame (never the bare bed) on the portal floor.
func test_b233_bare_deck_until_the_portal_then_a_loaded_deck_on_the_portal_floor() -> void:
	var w := _world()
	var s := _job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var clips: Dictionary = FFV.carrier_entry().get("clips", {})
	var drive_ticks := 0
	var drive_dirty := []
	var bare_in_load := []
	var load_frames := 0
	var work_first_stock := -1
	var loaded := false   # the load has begun (its kneel seen)
	for i in 3000:
		w.step()
		var t := _trip(w, s)
		if t.is_empty():
			break
		var cargo := int(Trips13.goods_of(s.carrier).get("fuel", 0))
		if not t.has("kneel"):
			if not loaded and int(t.get("pos", 0)) == 0 and String(t.phase) == "to_portal":   # driving out to its load: empty (A53), drawn from the real cargo
				drive_ticks += 1
				var drawn := FFV.deck_frame(FFV.view_fields(w, t), cargo, 450)
				if Stock13.stock_of(w, s.a, "fuel") != HAVE or cargo != 0 or drawn != "":
					drive_dirty.append("tick %d stock %d cargo %d frame '%s' stage %s" % [w.tick, Stock13.stock_of(w, s.a, "fuel"), cargo, drawn,
						String(t.get("stage", ""))])
			continue
		loaded = true
		if String(t.kneel.op) != "load":
			break
		var v := FFV.view_fields(w, t)
		var frame := FFV.deck_frame(v, cargo, 450)
		if String(t.kneel.stage) == "work" and work_first_stock < 0:
			work_first_stock = Stock13.stock_of(w, s.a, "fuel")
		if cargo > 0 and String(t.kneel.stage) != "kneel":
			load_frames += 1
			var timed: bool = String(t.kneel.stage) == "work" and frame != ""
			if frame == "" or (not timed and frame == String((clips.get("pallets", {}).get("frames", []) as Array)[0]) and int(v.shown) > 150):
				bare_in_load.append("tick %d %s %s" % [w.tick, String(t.kneel.stage), frame])
			if String(t.kneel.stage) == "rise":
				var p := FFV.pallet_step_of(cargo, 450)
				check((clips.get("rise_goods_%d" % p, {}).get("frames", []) as Array).has(frame) or frame == "goods_travel",
					"rise draws the loaded clip of step %d, not a bare bed: %s" % [p, frame])
	check(drive_ticks > 20, "the carrier drove out for a while with nothing aboard (%d ticks)" % drive_ticks)
	check_eq(drive_dirty, [], "on the drive Storage is untouched and the view leaves the body alone (A53: the deck follows cargo)")
	check_eq(work_first_stock, HAVE - WANT, "the stock left in the tick the work stage started, at the portal (A56)")
	check(load_frames > 20, "goods were aboard on the portal floor for %d work / rise ticks" % load_frames)
	check_eq(bare_in_load.slice(0, 3), [], "no bare bed once the goods are aboard")
