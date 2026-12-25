extends "res://tests/test_base.gd"
## G13 slice 2 FLR-02 (g1-g8, g11-g13; U3-35, U3-36): the full-floor upgrade and its orders (s2-contracts D7, D8, D10).
## Practice bunker: B1 small Workshop with a damaged IFV, B2 Barracks with a squad, B3 empty (tests add a Storage there).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FT = preload("res://sim/systems/floor_types13.gd")
const Links13 = preload("res://sim/systems/links13.gd")

const TYPES := ["network13_upgrade_floor", "network13_cancel_upgrade", "network13_clear_module", "network13_fill_work",
	"network13_floor_switch"]


# ---------------------------------------------------------------- helpers
func _entrance(w: SimWorld, fid := 0) -> Dictionary:
	w.factions[fid].stage = 8
	w.factions[fid].credits = 20000
	for k in ["ore", "timber", "salvage"]:
		w.factions[fid].stock[k] = 5000
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
				Understrike.setup_practice(w, e)
				return e
	return {}


func _world() -> SimWorld:
	return make_world({"network13": true})


func _room(w: SimWorld, floor: Dictionary, type: String) -> Dictionary:
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
	return floor


func _park(w: SimWorld, entrance: Dictionary, floor: Dictionary, def := "ifv") -> Dictionary:
	var vid := w.spawn_unit(def, int(entrance.owner), entrance.pos)
	var unit: Dictionary = w.entities[vid]
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	w.entities.erase(vid)
	Transport._invalidate(w)
	Understrike._track(w, entrance)
	return unit


func _cmd(e: Dictionary, type: String, floor: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": int(e.owner), "building_id": int(e.id), "floor_id": int(floor.id)}.merged(extra, true)


func _up(e: Dictionary, floor: Dictionary) -> Dictionary:
	return _cmd(e, "network13_upgrade_floor", floor)


func _ledger(w: SimWorld, fid := 0) -> Dictionary:
	var f: Dictionary = w.factions[fid]
	return {"credits": int(f.credits), "ore": int(f.stock.get("ore", 0)), "timber": int(f.stock.get("timber", 0)),
		"salvage": int(f.stock.get("salvage", 0))}


func _events(w: SimWorld, type: String) -> Array:
	return w.events.filter(func(ev): return String(ev.type) == type)


## A done Utility Wing in the west zone at (-6, 1): it stands in Storage's "belt + spares store".
func _wing(w: SimWorld, floor: Dictionary) -> Dictionary:
	var cells: Array = []
	for y in range(1, 4):
		for x in range(-6, -2):
			cells.append(Vector2i(x, y))
	var work := {"id": w._new_id(), "kind": "wing", "template": "utility", "origin": Vector2i(-6, 1), "size": Vector2i(4, 3),
		"cells": cells, "doors": [Vector2i(-1, 2)], "done": cells.size(), "state": "done", "shored": []}
	if not floor.has("works"):
		floor.works = []
	floor.works.append(work)
	return work


## Runs until `pred` holds (at most `limit` ticks); count_check and invariant L are read every tick. Returns the ticks used or -1.
func _run_until(w: SimWorld, pred: Callable, limit: int) -> int:
	for i in limit:
		if pred.call():
			return i
		w.step()
		var errs := Stock13.check(w) + Network13.count_check(w)
		if not errs.is_empty():
			check_eq(errs, [], "invariant L and count_check at tick %d" % w.tick)
			return -1
	return -1 if not pred.call() else limit


# ---------------------------------------------------------------- refusals (g4-g7), each alone
func test_upgrade_refusals_each_alone() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b2: Dictionary = e.understrike_floors[1]
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	check_eq(w.preview_command(_up(e, b3)), "", "a small Storage can be upgraded")
	check_eq(w.preview_command(_up(e, b1)), "", "a small Workshop with a parked IFV can be upgraded (free bays elsewhere)")
	check_eq(w.preview_command(_up(e, b2)), "Choose a floor with a small Storage or Workshop.", "a Barracks cannot")
	w.factions[0].stage = 7
	check_eq(w.preview_command(_up(e, b3)), "Reach Stage 8 first.", "stage")
	w.factions[0].stage = 8
	b3.raid = {"since": w.tick}
	check_eq(w.preview_command(_up(e, b3)), "Secure this sector first: it is raided or held.", "raid")
	b3.erase("raid")
	b3.occupied_by = 1
	check_eq(w.preview_command(_up(e, b3)), "Secure this sector first: it is raided or held.", "occupied")
	b3.erase("occupied_by")
	b3.repair_ticks = 40
	check_eq(w.preview_command(_up(e, b3)), "Let crews repair this floor first.", "damaged")
	b3.erase("repair_ticks")
	var prod := int(w.factions[0].power_prod)
	w.factions[0].power_use = prod + 1000
	check_eq(w.preview_command(_up(e, b3)), "Restore bunker power.", "no power")
	w.factions[0].power_use = 0
	_park(w, e, b2)
	_park(w, e, b2)
	_park(w, e, b3)
	_park(w, e, b3)
	check_eq(w.preview_command(_up(e, b1)), "Parked vehicles here have nowhere to go: free 1 bay(s) on another floor.", "no room for vehicles")
	b2.vehicles.clear()
	b3.vehicles.clear()
	var wing := _wing(w, b3)
	check_eq(w.preview_command(_up(e, b3)), "The Utility Wing stands where the new rooms go: fill it in first (half its price back).",
		"a wing in the way, named")
	b3.works.erase(wing)
	b3.rear_stair = {"remaining_ticks": 0}
	check_eq(w.preview_command(_up(e, b3)), "The rear stairway stands where the metal recovery + picking line goes.", "rear stairway")
	b1.rear_stair = {"remaining_ticks": 0}
	check_eq(w.preview_command(_up(e, b1)), "The rear stairway stands where the repair bay 3 goes.", "rear stairway on a workshop")
	b3.erase("rear_stair")
	b1.erase("rear_stair")
	var rec: Dictionary = w.sys_state.network13.bunkers[int(e.id)]
	rec.shafts = [FT.new_shaft("central_tube", 0, 5)]
	check_eq(w.preview_command(_up(e, b3)), "This floor's belt + spares store would cut the central launch tube.", "shaft clash, storage")
	check_eq(w.preview_command(_up(e, b1)), "This floor's compressor room would cut the central launch tube.", "shaft clash, workshop")
	rec.erase("shafts")
	w.factions[0].credits = 10
	check_eq(w.preview_command(_up(e, b3)), "Need 690 more credits.", "price (Stock13.can_spend_at)")
	w.factions[0].credits = 20000
	check_eq(w.preview_command(_up(e, b3)), "", "every refusal lifted again")
	b3.room.full13 = "storage"
	check_eq(w.preview_command(_up(e, b3)), "This floor is already a full floor.", "already full")
	b3.room.erase("full13")
	b3.room.up13 = {"type": "storage", "phase": "dig", "ticks": 5, "total": 1200, "paid": {}, "owner": 0, "reason": ""}
	check_eq(w.preview_command(_up(e, b3)), "This floor is being upgraded.", "already upgrading")


## U3-36: the clash runs both ways through the bunker view built from the match.
func test_shaft_clash_both_orders_through_the_bunker_view() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	b3.room.full13 = "storage"
	var b1: Dictionary = e.understrike_floors[0]
	b1.room.up13 = {"type": "workshop", "phase": "dig", "ticks": 5, "total": 1600, "paid": {}, "owner": 0, "reason": ""}
	var view := FT.bunker_view(w, e)
	check_eq(view.floor_types, {0: "workshop", 2: "storage"}, "floor types from full13 and up13")
	check_eq(FT.shaft_clash(FT.TYPES, view, FT.new_shaft("basilisk_ramp", 0, 5)), "The Basilisk ramp would cut Vehicle workshop's wash water plant.",
		"a ramp ordered after the floors is refused")
	check_eq(FT.shaft_clash(FT.TYPES, view, FT.new_shaft("central_tube", 0, 5)), "The central launch tube would cut Vehicle workshop's compressor room.",
		"a tube ordered after the floors is refused")
	check_eq(FT.shaft_clash(FT.TYPES, view, FT.new_shaft("central_tube", 0, 5, [0, 2])), "", "a tube the two floors own passes")


# ---------------------------------------------------------------- price (g11), cancel
func test_cost_is_paid_once_through_spend_at() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	check_eq(Stock13.put(w, e, "timber", 100), 100, "100 timber stored in the bunker")
	var before := _ledger(w)
	do_cmd(w, 0, _up(e, b3))
	check_eq(_events(w, "Network13UpgradeStarted").size(), 1, "one start event")
	var after := _ledger(w)
	check_eq([before.credits - after.credits, before.ore - after.ore, before.timber - after.timber], [700, 150, 175], "storage: 700 / 150 / 175")
	check_eq(Stock13.stock_of(w, e, "timber"), 0, "the bunker's own timber paid first")
	check_eq(String(b3.room.up13.phase), "dig", "digging")
	check_eq([int(b3.room.up13.ticks), int(b3.room.up13.total)], [799, 1200], "dig is 2/3 of 1200 ticks (one dug in the order's own tick)")
	var mid := _ledger(w)
	do_cmd(w, 0, _up(e, b1))
	var paid := _ledger(w)
	check_eq(mid.timber - paid.timber, 275, "workshop: 275 timber")
	check_eq(mid.credits - paid.credits, 1100, "workshop: 1100 credits")
	var more := 0
	for i in 60:
		w.step()
		more += w.events.filter(func(ev): return String(ev.type) == "LedgerChanged" and String(ev.cause) == "network13_upgrade").size()
	check_eq(more, 0, "paid once: nothing more taken while digging")
	check_eq([_ledger(w).ore, _ledger(w).timber], [paid.ore, paid.timber], "ore and timber unchanged while digging")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_cancel_in_dig_refunds_the_undug_part() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	var cancel := _cmd(e, "network13_cancel_upgrade", b3)
	check_eq(w.preview_command(cancel), "This floor is not being upgraded.", "nothing to cancel")
	do_cmd(w, 0, _up(e, b3))
	w.run_ticks(150)
	var left := int(b3.room.up13.ticks)
	check(left < 800 and left > 0, "part of the dig done (%d left)" % left)
	var before := _ledger(w)
	do_cmd(w, 0, cancel)
	var after := _ledger(w)
	check_eq([after.credits - before.credits, after.ore - before.ore, after.timber - before.timber],
		[700 * left / 800, 150 * left / 800, 175 * left / 800], "refund = paid x undug / dig (integer)")
	check(not b3.room.has("up13"), "upgrade gone")
	check_eq(String(b3.room.type), "storage", "the small module stays")
	check_eq(_events(w, "Network13UpgradeCancelled").size(), 1, "one cancel event")
	do_cmd(w, 0, _up(e, b3))
	b3.room.up13.phase = "fit"
	check_eq(w.preview_command(cancel), "The fit-out has started: it cannot be cancelled now.", "no cancel in the fit-out")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


# ---------------------------------------------------------------- dig, fit, done (g2, g3, g11)
func test_small_module_works_through_the_dig() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	do_cmd(w, 0, _up(e, b1))
	do_cmd(w, 0, _up(e, b3))
	var ifv: Dictionary = b1.vehicles[0]
	var hp := float(ifv.hp)
	w.run_ticks(200)
	check(String(b1.room.up13.phase) == "dig" and String(b3.room.up13.phase) == "dig", "both still digging")
	check(Understrike.room_online(e, "workshop") and Understrike.room_online(e, "storage"), "both small modules online")
	check(float(ifv.hp) > hp, "the small workshop repairs during the dig (%s -> %s)" % [hp, ifv.hp])
	check_eq(Stock13.capacity(w, e, "salvage"), Stock13.CAP_SMALL, "the small storage holds goods")
	var salvage := int(w.factions[0].stock.salvage)
	FullFloor13.on_floor_dug(w, e, 4)
	check(int(w.factions[0].stock.salvage) > salvage, "salvage recovered from digging during the upgrade")
	check_eq(FullFloor13.stage(b3), 0, "stage 0 = dig")
	check_eq(FullFloor13.stage_name(b3), "dig", "stage name")
	check(FullFloor13.progress(b3) > 0 and FullFloor13.progress(b3) < 67, "progress in percent (%d)" % FullFloor13.progress(b3))


func test_fit_waits_until_the_vehicles_moved_then_module_offline() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var squad := Understrike.bunked_infantry(e).size()
	do_cmd(w, 0, _up(e, b1))
	var ifv_id := int(b1.vehicles[0].id)
	b1.room.up13.ticks = 1   # skip the dig
	w.run_ticks(3)
	check_eq(String(b1.room.up13.phase), "dig", "waits in the dig while a vehicle is parked")
	check_eq(String(b1.room.up13.reason), "Waiting: moving 1 vehicle(s) off this floor.", "reason")
	check(Understrike.room_online(e, "workshop"), "still online while waiting")
	var used := _run_until(w, func(): return String(b1.room.get("up13", {}).get("phase", "")) == "fit", 3000)
	check(used >= 0, "the fit-out starts once the IFV left")
	check((b1.get("vehicles", []) as Array).is_empty(), "no vehicle on the floor")
	check(not Floor11.find_unit(e, ifv_id).is_empty(), "the IFV is on another floor of the bunker")
	check(not Understrike.room_online(e, "workshop"), "room_online false in the fit-out")
	check_eq(Understrike.bunked_infantry(e).size(), squad, "infantry stay")
	check_eq(FullFloor13.stage(b1), 1, "stage 1 = fit")


func test_done_sets_full13_once() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	do_cmd(w, 0, _up(e, b3))
	b3.room.up13.ticks = 1
	var n := 0
	var stages := 0
	for i in 30:
		w.step()
		n += _events(w, "Network13FloorUpgraded").size()
		stages += _events(w, "Network13UpgradeStage").size()
		if b3.room.has("up13") and String(b3.room.up13.phase) == "fit":
			b3.room.up13.ticks = mini(int(b3.room.up13.ticks), 2)
	check_eq(n, 1, "one FloorUpgraded event")
	check_eq(stages, 1, "one stage event (fit)")
	check_eq(String(b3.room.get("full13", "")), "storage", "full13 set")
	check_eq(String(b3.room.type), "storage", "room.type never changes")
	check(not b3.room.has("up13"), "up13 erased")
	check_eq(Floor11.bay_points(b3), [], "a full Storage has no vehicle bays (ORCH Q2)")
	check_eq(Floor11.vehicle_capacity(b3), 0, "vehicle capacity 0")
	check_eq(Stock13.capacity(w, e, "ore"), Stock13.CAP_FULL, "full capacity")
	check(Understrike.room_online(e, "storage"), "online again")
	check_eq(FullFloor13.look_state(b3, w, e), "running", "running")
	check_eq(FullFloor13.stage(b3), -1, "no stage")


# ---------------------------------------------------------------- clear module (g8), fill in, switch
func test_clear_module_half_back() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b2: Dictionary = e.understrike_floors[1]
	var b3: Dictionary = e.understrike_floors[2]
	check_eq(w.preview_command(_cmd(e, "network13_clear_module", b3)), "This floor has no module.", "no module")
	check_eq(w.preview_command(_cmd(e, "network13_clear_module", b1)), "Move the vehicles off this floor first.", "vehicles")
	check_eq(w.preview_command(_cmd(e, "network13_clear_module", b2)), "Move the squads out of the Barracks first.", "squads")
	_room(w, b3, "storage")
	Stock13.put(w, e, "ore", 300)
	var before := _ledger(w)
	do_cmd(w, 0, _cmd(e, "network13_clear_module", b3))
	var after := _ledger(w)
	check_eq([after.credits - before.credits, after.ore - before.ore], [50, 7], "small Storage: half of 100 / 15")
	check(not b3.has("room"), "module gone")
	check_eq(Stock13.stock_of(w, e, "ore"), 0, "stored goods go back up the lift")
	check_eq(_events(w, "Network13ModuleCleared").size(), 1, "one event")
	_room(w, b3, "storage")
	b3.room.full13 = "storage"
	b3.room.up13 = {"type": "storage", "phase": "dig", "ticks": 5, "total": 1200, "paid": {}, "owner": 0, "reason": ""}
	check_eq(w.preview_command(_cmd(e, "network13_clear_module", b3)), "Finish or cancel the upgrade first.", "upgrading")
	b3.room.erase("up13")
	before = _ledger(w)
	do_cmd(w, 0, _cmd(e, "network13_clear_module", b3))
	after = _ledger(w)
	check_eq([after.credits - before.credits, after.ore - before.ore, after.timber - before.timber], [400, 82, 87],
		"full Storage: half of (100 + 700) / (15 + 150) / 175")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_fill_in_half_back() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	var wing := _wing(w, b3)
	var fill := _cmd(e, "network13_fill_work", b3, {"work_id": int(wing.id)})
	check_eq(w.preview_command(_cmd(e, "network13_fill_work", b3, {"work_id": 999999})), "Choose a dug wing or corridor on this floor.", "no such work")
	var guard: Dictionary = Understrike.bunked_infantry(e)[0]
	var home_floor := int(guard.understrike_floor_id)
	guard.understrike_floor_id = int(b3.id)
	guard.ufp = Vector2(-4.5, 2.5)
	guard.ufloor = int(b3.id)
	check_eq(w.preview_command(fill), "Move everyone out of it first.", "someone inside")
	guard.understrike_floor_id = home_floor
	guard.erase("ufp")
	guard.erase("ufloor")
	var before := _ledger(w)
	do_cmd(w, 0, fill)
	var after := _ledger(w)
	check_eq([after.credits - before.credits, after.ore - before.ore], [60, 10], "half the Utility Wing's 120 / 20")
	check(Works.find_work(b3, int(wing.id)).is_empty(), "the wing is gone")
	check_eq(_events(w, "Network13WorkFilled").size(), 1, "one event")
	check_eq(w.preview_command(_up(e, b3)), "", "the upgrade is no longer blocked")
	var b1: Dictionary = e.understrike_floors[0]
	var pid := Links13.build_portal_now(w, e, b1, 7)
	if not check(pid >= 0, "a portal"):
		return
	w.sys_state.network13.portals[pid].link = 4242
	var fill_portal := _cmd(e, "network13_fill_work", b1, {"work_id": pid})
	check_eq(w.preview_command(fill_portal), "This portal has a link: it cannot be filled in.", "never a portal with a link")
	w.sys_state.network13.portals[pid].link = -1
	before = _ledger(w)
	do_cmd(w, 0, fill_portal)
	after = _ledger(w)
	check_eq([after.credits - before.credits, after.ore - before.ore, after.timber - before.timber], [200, 45, 50], "half the portal's price")
	check(not w.sys_state.network13.portals.has(pid), "the portal record goes with it")


func test_switch_off_and_on() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	var off := _cmd(e, "network13_floor_switch", b3, {"on": false})
	var on := _cmd(e, "network13_floor_switch", b3, {"on": true})
	check_eq(w.preview_command(off), "Only a full floor can be switched off.", "small floor")
	b3.room.full13 = "storage"
	check_eq(w.preview_command(on), "This floor is already on.", "already on")
	do_cmd(w, 0, off)
	check(bool(b3.room.get("off13", false)), "off13 set")
	check(not bool(b3.room.get("enabled", true)), "G12 enabled flag mirrors it for storage")
	check(not Understrike.room_online(e, "storage"), "offline")
	check_eq(Stock13.capacity(w, e, "ore"), 0, "no capacity while off")
	check_eq(FullFloor13.look_state(b3, w, e), "shutdown", "shutdown look")
	check_eq(w.preview_command(off), "This floor is already off.", "already off")
	do_cmd(w, 0, on)
	check(not b3.room.has("off13") and bool(b3.room.get("enabled", true)), "on again")
	check(Understrike.room_online(e, "storage"), "online")
	check_eq(_events(w, "Network13FloorSwitched").size(), 1, "an event for the switch on")


# ---------------------------------------------------------------- decision 56, U3-35, look, malformed
func test_two_full_workshops_in_one_bunker() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b3: Dictionary = _room(w, e.understrike_floors[2], "workshop")
	b1.room.full13 = "workshop"
	b1.vehicles.clear()
	check_eq(w.preview_command(_up(e, b3)), "", "a second full workshop is allowed")
	do_cmd(w, 0, _up(e, b3))
	b3.room.up13.ticks = 1
	_run_until(w, func(): return String(b3.room.get("full13", "")) == "workshop" or (b3.room.has("up13") and String(b3.room.up13.phase) == "fit"), 20)
	if b3.room.has("up13"):
		b3.room.up13.ticks = 1
	_run_until(w, func(): return String(b3.room.get("full13", "")) == "workshop", 20)
	check_eq([String(b1.room.get("full13", "")), String(b3.room.get("full13", ""))], ["workshop", "workshop"], "two full workshops")
	check_eq(Floor11.bay_points(b3).size(), 4, "four repair bays (D11)")


func test_nothing_lost_through_an_upgrade() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b1: Dictionary = e.understrike_floors[0]
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	_park(w, e, b1, "ifv")
	Stock13.put(w, e, "ore", 200)
	Stock13.put(w, e, "salvage", 100)
	var units := Floor11.bunker_units(e).size()
	var squad := Understrike.bunked_infantry(e).size()
	var ids: Array = []
	for u in Floor11.bunker_units(e):
		ids.append(int(u.id))
	var before := _ledger(w)
	var located := Stock13.located(w, 0, "ore") + Stock13.located(w, 0, "salvage")
	check_eq(Network13.count_check(w), [] as Array[String], "count_check before")
	var spends := do_cmd(w, 0, _up(e, b1)).filter(func(ev): return String(ev.type) == "LedgerChanged" and String(ev.cause) == "network13_upgrade")
	check_eq(spends.size(), 1, "one spend")
	if spends.size() == 1:
		check_eq(spends[0].delta, {"credits": -1100, "ore": -260, "timber": -275}, "the price, once")
	b1.room.up13.ticks = 1
	var used := _run_until(w, func(): return String(b1.room.get("up13", {}).get("phase", "")) == "fit", 3000)
	check(used >= 0, "both vehicles moved and the fit-out started")
	if b1.room.has("up13"):
		b1.room.up13.ticks = 1
	_run_until(w, func(): return String(b1.room.get("full13", "")) == "workshop", 30)
	check_eq(String(b1.room.get("full13", "")), "workshop", "done")
	check_eq(Floor11.bunker_units(e).size(), units, "no vehicle or soldier lost")
	check_eq(Understrike.bunked_infantry(e).size(), squad, "squad kept")
	for id in ids:
		check(not Floor11.find_unit(e, int(id)).is_empty(), "unit %d still in the bunker" % id)
	var after := _ledger(w)
	check_eq([before.ore - after.ore, before.timber - after.timber, before.salvage - after.salvage],
		[260, 275, 0], "goods moved by the price only (credits also earn income meanwhile)")
	check_eq(Stock13.located(w, 0, "ore") + Stock13.located(w, 0, "salvage"), located - mini(260, 200),
		"located stock kept, less the ore the price took from this bunker")
	check_eq(Network13.count_check(w), [] as Array[String], "count_check after")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L after")


func test_look_state_and_stage() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	b3.room.full13 = "storage"
	check_eq(FullFloor13.look_state(b3, w, e), "running", "running")
	b3.raid = {"since": 0}
	check_eq(FullFloor13.look_state(b3, w, e), "emergency", "raid")
	b3.room.off13 = true
	check_eq(FullFloor13.look_state(b3, w, e), "emergency", "emergency wins over shutdown")
	b3.erase("raid")
	check_eq(FullFloor13.look_state(b3, w, e), "shutdown", "switched off")
	b3.room.erase("off13")
	b3.occupied_by = 1
	check_eq(FullFloor13.look_state(b3), "emergency", "held")
	b3.erase("occupied_by")
	b3.repair_ticks = 9
	check_eq(FullFloor13.look_state(b3), "emergency", "damaged")
	b3.erase("repair_ticks")
	w.factions[0].power_use = int(w.factions[0].power_prod) + 1000
	check_eq(FullFloor13.look_state(b3, w, e), "shutdown", "no power")
	check_eq(FullFloor13.stage(b3), -1, "not upgrading")
	check_eq(FullFloor13.progress(b3), 0, "0 %")
	b3.room.up13 = {"type": "storage", "phase": "fit", "ticks": 200, "total": 1200, "paid": {}, "owner": 0, "reason": ""}
	check_eq([FullFloor13.stage(b3), FullFloor13.stage_name(b3), FullFloor13.progress(b3)], [1, "fit", 83], "fit: 1000 of 1200 ticks")


func test_malformed_fields() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	for type in TYPES:
		var cmd := _cmd(e, type, b3, {"work_id": 1, "on": true})
		cmd.floor_id = "B3"
		check_eq(w.preview_command(cmd), "This order is not valid.", "%s floor_id as text" % type)
		var r := w.submit(cmd)
		w.step()
		check(not r.ok or rejected_reason(w.events) != "", "%s malformed is not applied" % type)
	check_eq(w.preview_command(_cmd(e, "network13_fill_work", b3, {"work_id": "x"})), "This order is not valid.", "work_id as text")
	check_eq(w.preview_command(_cmd(e, "network13_floor_switch", b3, {"on": "yes"})), "This order is not valid.", "on as text")
	check_eq(w.preview_command(_cmd(e, "network13_floor_switch", b3)), "This order is not valid.", "on missing")
	var no_floor := {"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(e.id)}
	check_eq(w.preview_command(no_floor), "Choose a floor with a small Storage or Workshop.", "no floor_id")
	check(not b3.room.has("up13"), "nothing applied")


# ---------------------------------------------------------------- A39: the portal's price through spend_at
func test_portal_cost_paid_through_spend_at() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_room(w, e.understrike_floors[2], "storage")
	check_eq(Stock13.put(w, e, "timber", 60), 60, "60 timber in the bunker")
	var b1: Dictionary = e.understrike_floors[0]
	var cmd := {"type": "understrike_plan", "issuer": 0, "building_id": int(e.id), "floor_id": int(b1.id), "kind": "wing",
		"template": "portal", "x": 7, "y": -6}
	var before := _ledger(w)
	check_eq(w.preview_command(cmd), "", "portal accepted")
	do_cmd(w, 0, cmd)
	check_eq(before.timber - _ledger(w).timber, 100, "100 timber off the ledger once")
	check_eq(Stock13.stock_of(w, e, "timber"), 0, "the bunker's 60 paid first")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


## B-232 (A54): on a full floor the G12 `room.enabled = false` counts as switched off, like off13; a small room keeps G12 behaviour.
func test_g12_disabled_full_floor_is_off() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var b3: Dictionary = _room(w, e.understrike_floors[2], "storage")
	check(Stock13.capacity(w, e, "ore") > 0, "small Storage on: capacity")
	b3.room.enabled = false
	check(not Stock13.floor_off(b3.room), "a small room is never off through floor_off (G12 unchanged)")
	b3.room.enabled = true
	b3.room.full13 = "storage"
	var on_cap := Stock13.capacity(w, e, "ore")
	check(on_cap > 0 and Stock13.staged(w, e), "full Storage on: capacity and staging")
	b3.room.enabled = false
	check(Stock13.floor_off(b3.room), "enabled=false is off on a full floor")
	check_eq(Stock13.capacity(w, e, "ore"), 0, "B-232: no capacity")
	check(not Stock13.staged(w, e), "B-232: no staging")
	check_eq(FullFloor13.look_state(b3, w, e), "shutdown", "B-232: shutdown look")
	var off := _cmd(e, "network13_floor_switch", b3, {"on": false})
	var on := _cmd(e, "network13_floor_switch", b3, {"on": true})
	check_eq(w.preview_command(off), "This floor is already off.", "B-232: already off")
	check_eq(w.preview_command(on), "", "B-232: switch on accepted")
	do_cmd(w, 0, on)
	check(not b3.room.has("enabled") and not b3.room.has("off13"), "switched on: both flags clear")
	check_eq(Stock13.capacity(w, e, "ore"), on_cap, "capacity back")
	b3.room.type = "workshop"
	b3.room.full13 = "workshop"
	check_eq(FullFloor13.repair_mult(b3), FullFloor13.REPAIR_FULL, "full workshop on: repair multiplier")
	b3.room.enabled = false
	check_eq(FullFloor13.repair_mult(b3), 100, "B-232: a disabled full workshop has no bonus")
	b3.room.erase("full13")
	b3.room.enabled = true
	check_eq(FullFloor13.repair_mult(b3), 100, "a small workshop: 100")


## B-294 (revc22 part r): a full Workshop repairs a vehicle only once it is parked in a repair bay (FullFloor13.in_repair_bay), never while it
## drives there; any other floor answers as G12 (every vehicle on a workshop floor).
func test_b294_a_full_workshop_repairs_only_a_vehicle_parked_in_a_repair_bay() -> void:
	var shop := {"id": 1, "room": {"type": "workshop", "full13": "workshop"}}
	var points: Array = FullFloor13.bay_points(shop)
	if not check(not points.is_empty(), "fixture: a full workshop has bays"):
		return
	var tank := {"id": 7, "def": "ifv", "ufp": points[0]}
	check(FullFloor13.in_repair_bay(shop, tank), "parked in a bay: repaired")
	tank.uorder = {"type": "move", "floor_id": 1, "target": points[0], "path": [], "phase": "move"}
	check(not FullFloor13.in_repair_bay(shop, tank), "driving to its bay: not yet")
	tank.erase("uorder")
	tank.ufp = (points[0] as Vector2) + Vector2(0.0, 3.0)
	check(not FullFloor13.in_repair_bay(shop, tank), "standing off the bays: not repaired")
	var g12 := {"id": 2, "room": {"type": "workshop"}}
	tank.uorder = {"type": "move", "floor_id": 2, "target": Vector2(10, 6), "path": [], "phase": "move"}
	check(FullFloor13.in_repair_bay(g12, tank), "a G12 workshop floor: as G12, every vehicle there")


## B-294 (orch B-294.repair_gate): in a match, a full Workshop gives no hp to a vehicle standing off its repair bays or driving to one; it
## repairs it once it is parked in a bay.
func test_b294_a_vehicle_driving_to_its_bay_gains_no_hp_until_parked() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var shop: Dictionary = _room(w, e.understrike_floors[2], "workshop")
	shop.room.full13 = "workshop"
	var points: Array = FullFloor13.bay_points(shop)
	if not check(not points.is_empty(), "fixture: a full workshop has bays"):
		return
	var tank := _park(w, e, shop)
	tank.ufloor = int(shop.id)
	tank.ufp = (points[0] as Vector2) + Vector2(0.0, 3.0)
	tank.erase("uorder")
	tank.hp = float(tank.max_hp) * 0.5
	var hp := float(tank.hp)
	w.run_ticks(30)
	check_eq(float(tank.hp), hp, "standing off the repair bays: no hp")
	tank.uorder = {"type": "move", "floor_id": int(shop.id), "target": points[0], "path": [], "phase": "plan"}
	var gained_moving := false
	var parked := false
	for i in 400:
		var before := float(tank.hp)
		var moving := SimWorld.Network13.Trips13._moving(tank)
		w.step()
		if moving and float(tank.hp) > before:
			gained_moving = true
		if not SimWorld.Network13.Trips13._moving(tank) and (tank.ufp as Vector2).distance_to(points[0]) <= FullFloor13.AT_SPOT:
			parked = true
			break
	check(not gained_moving, "driving to its bay: no hp")
	if check(parked, "it parked in the bay"):
		var at := float(tank.hp)
		w.run_ticks(30)
		check(float(tank.hp) > at, "parked in the bay: repaired (%s -> %s)" % [at, tank.hp])


## B-307 (dbg39): a vehicle in a full Workshop's repair queue drives into the bay that frees onto that bay itself (not the move order's group
## offset, 1.2 tiles off): parked, it stands in a repair bay (AT_SPOT) and the Workshop repairs it.
func test_b307_a_queued_vehicle_parks_in_the_freed_bay_itself_and_is_repaired() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var shop: Dictionary = e.understrike_floors[0]
	shop.vehicles = []
	shop.room.full13 = "workshop"
	var four: Array = []
	for i in 4:
		four.append(_park(w, e, shop))
	w.run_ticks(2)
	var b3: Dictionary = e.understrike_floors[2]
	var fifth := _park(w, e, b3)
	fifth.hp = float(fifth.max_hp) * 0.5
	w.run_ticks(2)
	if not check(not FullFloor13.fits(shop, 1, e), "fixture: four bays taken"):
		return
	check_eq(FullFloor13.queue_repair(w, e, shop, fifth), 0, "fixture: the fifth queues, nobody ahead")
	shop.vehicles.erase(four[1])
	Understrike._track(w, e)
	var used := _run_until(w, func(): return shop.vehicles.has(fifth) and not SimWorld.Network13.Trips13._moving(fifth), 4000)
	if not check(used >= 0, "the fifth moves in and parks when bay 2 frees"):
		return
	var pts: Array = FullFloor13.bay_points(shop)
	check(FullFloor13.in_repair_bay(shop, fifth), "it stands in a repair bay (at %s; bay 2 at %s)" % [str(fifth.ufp), str(pts[1] if pts.size() > 1 else "-")])
	var at := float(fifth.hp)
	w.run_ticks(30)
	check(float(fifth.hp) > at, "parked there it is repaired (%s -> %s)" % [at, fifth.hp])


## dbg41 (determinism review S2-fix23, B-303 ruling): a floor order the sim gives itself (FullFloor13 moving a vehicle off a floor or out of
## its queue: Floor11.apply_order) is no player command: it never ends a park wait. A player's order (Floor11.apply_command) does.
func test_dbg41_a_sim_floor_order_is_not_a_player_command() -> void:
	var T13 = load("res://sim/systems/trips13.gd")
	var F11 = load("res://sim/systems/understrike_floor11.gd")
	for player in [false, true]:
		var o = load("res://tests/test_orders13s2.gd").new()
		var s: Dictionary = o._scene()
		var w: SimWorld = s.w
		var a: Dictionary = s.bunkers[0]
		var car: Dictionary = o._park(w, a, load("res://sim/systems/freight13.gd").CARRIER)
		w.step()   # it stands on its floor
		var floor: Dictionary = F11.floor_of(a, car)
		var pv := {"id": 990001, T13.PARK_WHY: "Waiting: no free bay on B1.", "uorder": {"type": "move", "floor_id": int(floor.id), "target": Vector2(1, 1), T13.PARK_KEY: true}}
		car.cargo = {"vehicle": pv}
		var cmd := {"type": "understrike_order", "issuer": int(a.owner), "building_id": int(a.id), "floor_id": int(floor.id), "order": "move",
			"bunker_unit_ids": [int(car.id)], "target_x": float(car.ufp.x) + 0.5, "target_y": float(car.ufp.y)}
		if not check_eq(F11.validate_command(w, cmd), "", "fixture: the move is valid (player %s)" % str(player)):
			return
		if player:
			F11.apply_command(w, cmd)
		else:
			F11.apply_order(w, cmd)
		check_eq(pv.has(T13.PARK_WHY), not player, "the passenger's park wait ends only for a player's order (player %s)" % str(player))
		check_eq((pv.uorder as Dictionary).has(T13.PARK_LOCK), player, "its park order is locked only by a player's order (player %s)" % str(player))


## B-326 (orch round26): the fit-out waits for a vehicle on Hold, names it and says what to do; the card says it before the player pays; off Hold it goes
## on by itself. Several on Hold: the first by id and the count.
func test_b326_an_upgrade_names_the_vehicle_on_hold() -> void:
	for n in [1, 2]:
		var w := _world()
		w.factions[0].stage = 10
		w.credit(0, {"credits": 90000, "ore": 90000, "timber": 90000}, "x")
		var e := _entrance(w)
		if not check(not e.is_empty(), "fixture"):
			return
		Understrike.setup_practice(w, e)
		for floor in e.understrike_floors:
			floor.vehicles = []
		var b1: Dictionary = e.understrike_floors[0]
		b1.room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
		var cars: Array = []
		for i in n:
			cars.append(Understrike.park_practice_vehicle(w, e, b1, "ifv"))
		w.step()
		check_eq(FullFloor13.hold_note(b1.vehicles), "", "nothing on Hold: the card says nothing")
		for u in cars:
			w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(u.id)], "order": "hold",
				"floor_id": int(b1.id), "target_x": 0.0, "target_y": 0.0})
		w.step()
		var name := String(Content.unit("ifv").name)
		var note := "the %s is on Hold on this floor. Take it off Hold or move it." % name if n == 1 \
			else "the %s and 1 more vehicle(s) are on Hold on this floor. Take them off Hold or move them." % name
		check_eq(FullFloor13.hold_note(b1.vehicles), note, "said before the player pays")
		check("The upgrade will wait: " + note in (load("res://presentation/hud/freight_page13.gd") as GDScript).hold_tip(b1), "on the Upgrade Floor card")
		var cmd := {"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(e.id), "floor_id": int(b1.id)}
		if not check_eq(w.preview_command(cmd), "", "the order is still taken"):
			return
		w.submit(cmd)
		var at := _run_until(w, func(): return "on Hold" in String(b1.room.get("up13", {}).get("reason", "")), 3000)
		check(at >= 0, "the dig ends and it waits")
		var bad := {}
		for i in 1500:
			w.step()
			if String(b1.room.get("up13", {}).get("reason", "")) != "Waiting: " + note:
				bad[String(b1.room.get("up13", {}).get("reason", ""))] = true
		check_eq(bad.keys(), [], "the reason stays true for as long as it waits")
		check((b1.vehicles as Array).size() == n and cars.all(func(u): return String(u.get("uorder", {}).get("type", "")) == "hold"), "none on Hold was moved")
		for u in cars:
			u.erase("uorder")
		check(_run_until(w, func(): return b1.room.has("full13"), 6000) >= 0, "off Hold it carries on by itself and the full floor is finished")


## B-326: the endless wait itself, by the reason text alone (RED before the fix: "Waiting: moving 1 vehicle(s) off this floor." for ever).
func test_b326_the_reason_says_that_hold_keeps_the_upgrade_waiting() -> void:
	var w := _world()
	w.factions[0].stage = 10
	w.credit(0, {"credits": 90000, "ore": 90000, "timber": 90000}, "x")
	var e := _entrance(w)
	if not check(not e.is_empty(), "fixture"):
		return
	Understrike.setup_practice(w, e)
	for floor in e.understrike_floors:
		floor.vehicles = []
	var b1: Dictionary = e.understrike_floors[0]
	b1.room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
	var u := Understrike.park_practice_vehicle(w, e, b1, "ifv")
	w.step()
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(u.id)], "order": "hold", "floor_id": int(b1.id),
		"target_x": 0.0, "target_y": 0.0})
	w.step()
	w.submit({"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(e.id), "floor_id": int(b1.id)})
	check(_run_until(w, func(): return String(b1.room.get("up13", {}).get("reason", "")).begins_with("Waiting: "), 3000) >= 0, "the dig ends and it waits")
	w.run_ticks(600)
	check_eq(String(b1.room.get("up13", {}).get("reason", "")), "Waiting: the %s is on Hold on this floor. Take it off Hold or move it." % String(Content.unit("ifv").name),
		"the wait says why")


## B-326: a vehicle no bay elsewhere is clear for is named too, not counted as moving.
func test_b326_a_vehicle_with_no_clear_bay_is_named() -> void:
	var w := _world()
	var e := _entrance(w)
	if not check(not e.is_empty(), "fixture"):
		return
	Understrike.setup_practice(w, e)
	for floor in e.understrike_floors:
		floor.vehicles = []
	var b1: Dictionary = e.understrike_floors[0]
	var u := Understrike.park_practice_vehicle(w, e, b1, "ifv")
	w.step()
	for floor in e.understrike_floors.slice(1):   # a Leviathan-sized hull across the bays of each other floor
		floor.vehicles = []
		var lev := u.duplicate(true)
		lev.id = w._new_id()
		lev.def = "a_mb_leviathan"
		lev.ufloor = int(floor.id)
		lev.ufp = (Floor11.bay_points(floor)[0] + Floor11.bay_points(floor)[1]) * 0.5
		lev.uorder = {"type": "hold"}
		floor.vehicles.append(lev)
	var stuck: int = FullFloor13._move_off(w, e, b1)
	check_eq(stuck, int(u.id), "the vehicle that finds no bay is told")
	check_eq(FullFloor13._move_words(w, e, b1.vehicles, stuck), "Waiting: the %s finds no clear bay on another floor. Move a vehicle there out of the way." % String(Content.unit("ifv").name), "and named")
