extends "res://tests/test_base.gd"
## G13 slice 6, review F-2: raiders who hold a floor above the player's own can be driven out. Infantry on the floor below clears the collapsed stairs from there and
## goes up; an order that cannot be carried out is refused with what to do instead. G13 off: as in G12.

const S = preload("res://tests/test_finds13.gd")
const D = preload("res://tests/test_raid_lab13.gd")
const H = preload("res://tests/test_hud13s6.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const View = preload("res://presentation/view/under_floor_view.gd")

const NONE: Array[String] = []
const COLLAPSED := "The stairs from B2 up to B1 have collapsed: station infantry on B2 and order Reopen Stairs there."


# ---------------------------------------------------------------- helpers
static func soldiers(w: SimWorld, b: Dictionary, floor: Dictionary, n: int, def := "rifleman") -> Array:
	var ids := range(n).map(func(_i): return w.spawn_unit(def, int(b.owner), b.pos))
	U.quarter_squad(w, b, ids)
	for u in b.understrike_infantry:
		if ids.has(int(u.id)):
			u.understrike_floor_id = int(floor.id)
	return ids


## {w, b, fl, ids}: a bunker of three floors with a Barracks on B2 and `n` riflemen on floor `at`, B1 taken by raiders.
func _lost(n := 8, at := 1, extra := {}) -> Dictionary:
	var s := S.scene(extra)
	s.fl = s.b.understrike_floors
	s.fl[1].room = {"id": s.w._new_id(), "type": "barracks", "remaining_ticks": 0}
	s.ids = soldiers(s.w, s.b, s.fl[at], n)
	S.run(s.w, 5)
	_take(s, 0)
	return s


func _take(s: Dictionary, i: int) -> void:
	D.raid(s.w, s.b, s.fl[i])
	for k in 400:
		if s.fl[i].has("occupied_by"):
			break
		s.w.step()
	check(s.fl[i].has("occupied_by"), "raiders hold B%d" % (i + 1))


static func reopen(s: Dictionary, i := 0, choice := "reopen") -> Dictionary:
	return S.cmd(s.b, "understrike_blockage", {"floor_id": int(s.fl[i].id), "choice": choice})


static func go(s: Dictionary, to: int, ids: Array, order := "attack_move") -> Dictionary:
	return S.cmd(s.b, "understrike_order", {"floor_id": int(s.fl[to].id), "order": order, "bunker_unit_ids": ids, "target_x": 9.0, "target_y": 6.0})


static func at(s: Dictionary, i: int) -> int:
	return U.infantry_on_floor(s.b, int(s.fl[i].id)).size()


static func until(s: Dictionary, pred: Callable, limit: int) -> int:
	return _until(s.w, pred, limit)


static func _until(w: SimWorld, pred: Callable, limit: int) -> int:
	for i in limit:
		if pred.call():
			return i
		w.step()
	return limit if pred.call() else -1


func _say(s: Dictionary, c: Dictionary, want: String, what: String) -> void:
	check_eq(s.w.preview_command(c), want, what)


# ---------------------------------------------------------------- won back
func test_b1_is_won_back_from_the_floor_below() -> void:
	for order in ["attack_move", "move", "card"]:
		var s := _lost()
		var w: SimWorld = s.w
		check(s.fl[0].has("blockage"), "the stairs are down")
		_say(s, go(s, 0, s.ids), COLLAPSED, "the squad order says what to do")
		_say(s, S.cmd(s.b, "understrike_move_infantry", {"floor_id": int(s.fl[0].id)}), COLLAPSED, "so does Send a Squad Here")
		_say(s, S.cmd(s.b, "understrike_secure_sector", {"floor_id": int(s.fl[0].id)}), COLLAPSED, "and Secure Sector")
		_say(s, reopen(s, 0, "bypass"), "Raiders hold this end of the stairs: reopen the stairs from the floor below instead.", "a bypass starts at the upper end")
		var had := S.money(w)
		do_cmd(w, 0, reopen(s))
		var now := S.money(w)
		check_eq([int(had.credits) - int(now.credits), int(had.ore) - int(now.ore)], [60, 10], "the price of a reopening")
		check_eq(int(s.fl[0].blockage.get("clearing", -1)), Works.REOPEN_TICKS - 1, "in the same time")
		_say(s, reopen(s), "Infantry is already clearing the stairs.", "once")
		if order != "card":
			do_cmd(w, 0, go(s, 0, s.ids, order))   # they wait at the foot and go up by themselves
		var evs := S.run(w, Works.REOPEN_TICKS)
		check_eq([s.fl[0].has("blockage"), S.of_type(evs, "UnderstrikeStairsReopened").size()], [false, 1], "%s: open, told once" % order)
		if order == "card":
			do_cmd(w, 0, S.cmd(s.b, "understrike_move_infantry", {"floor_id": int(s.fl[0].id)}))
		var took := until(s, func(): return not s.fl[0].has("occupied_by"), 1200)
		check(took >= 0 and at(s, 0) > 0, "%s: B1 is free after %d ticks, %d of 8 stand there" % [order, took, at(s, 0)])
		print("    won back by %s: %d ticks after the stairs, %d of 8 on B1, %d alive" % [order, took, at(s, 0), s.b.understrike_infantry.size()])
		check(until(s, func(): return U.sector_operational(s.fl[0]), 400) >= 0 and not s.fl[0].has("secure_order"), "repaired, the order is done")
		check_eq(Stock13.check(w), NONE, "books")


## Nobody needs power for a shovel, and the squad need not stand right below: from B3 it walks to B2 and clears the stairs there.
func test_a_squad_from_deeper_down_without_power() -> void:
	var s := _lost(8, 2)
	var w: SimWorld = s.w
	_say(s, reopen(s), "Raiders hold B1: station infantry on B2 to clear the stairs from below.", "nobody on B2")
	do_cmd(w, 0, go(s, 1, s.ids, "move"))
	check(until(s, func(): return at(s, 1) == 8, 1200) >= 0, "all on B2")
	var dark := func(): w.sys_state.power13[int(s.b.id)].on = false
	dark.call()
	check(not U.bunker_has_power(w, s.b), "the bunker is dark")
	do_cmd(w, 0, reopen(s))
	for i in Works.REOPEN_TICKS:
		dark.call()
		w.step()
	check(not s.fl[0].has("blockage"), "cleared by hand")
	do_cmd(w, 0, go(s, 0, s.ids))
	check(until(s, func(): return not s.fl[0].has("occupied_by"), 2000) >= 0, "won back in the dark")


# ---------------------------------------------------------------- what stops it
func test_without_soldiers_the_refusal_says_why() -> void:
	var s := _lost(0)
	var w: SimWorld = s.w
	_say(s, reopen(s), "Raiders hold B1: station infantry on B2 to clear the stairs from below.", "reopen")
	_say(s, S.cmd(s.b, "understrike_secure_sector", {"floor_id": int(s.fl[0].id)}), COLLAPSED, "secure")
	var car := U.park_practice_vehicle(w, s.b, s.fl[2], "mbt")
	S.run(w, 5)
	_say(s, go(s, 0, [int(car.id)]), "Raiders hold B1: the lift does not stop there. Send infantry to take it back first.", "a vehicle")
	_say(s, go(s, 1, [int(car.id)], "move"), "", "to a floor of its own it goes")
	s.ids = soldiers(w, s.b, s.fl[1], 8)
	S.run(w, 2)
	do_cmd(w, 0, reopen(s))
	S.run(w, 100)
	var left := int(s.fl[0].blockage.clearing)
	do_cmd(w, 0, go(s, 2, s.ids, "move"))
	check(until(s, func(): return at(s, 1) == 0, 1200) >= 0, "all sent down again")
	var paused := int(s.fl[0].blockage.clearing)
	check(paused < left, "they dug until they left")
	S.run(w, 200)
	check_eq(int(s.fl[0].blockage.clearing), paused, "nobody there, nothing is cleared")
	_say(s, reopen(s), "Raiders hold B1: station infantry on B2 to clear the stairs from below.", "and the button says why")
	var had := int(w.factions[0].stock.ore)
	do_cmd(w, 0, go(s, 0, s.ids))
	check(until(s, func(): return not s.fl[0].has("occupied_by"), 3000) >= 0, "sent to B1 they stop at the stairs, clear the rest and go up")
	check_eq(int(w.factions[0].stock.ore), had, "paid once")


func test_raiders_come_again_while_the_stairs_are_cleared() -> void:
	var s := _lost()
	var w: SimWorld = s.w
	do_cmd(w, 0, reopen(s))
	S.run(w, 50)
	s.fl[1].raid = {"owner": 1, "strength": 1, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	var left := int(s.fl[0].blockage.clearing)
	S.run(w, 100)
	check_eq(int(s.fl[0].blockage.clearing), left, "raiders on B2: they fight first")
	_say(s, reopen(s), "Raiders are on B2 too: secure that floor first.", "the reason")
	s.fl[1].erase("raid")
	S.run(w, left)
	check(not s.fl[0].has("blockage"), "then the stairs are cleared")
	# the crews of a floor won back clear the stairs, and raiders take it again meanwhile
	s = _lost()
	w = s.w
	D.leave(s.fl[0])
	do_cmd(w, 0, reopen(s))
	S.run(w, 100)
	var ore := int(w.factions[0].stock.ore)
	_take(s, 0)
	left = int(s.fl[0].blockage.clearing)
	check(left < Works.REOPEN_TICKS - 100, "the crews' work counts: %d left" % left)
	S.run(w, left + 1)
	check_eq([s.fl[0].has("blockage"), int(w.factions[0].stock.ore)], [false, ore], "the infantry below finishes it, nothing is paid twice")
	do_cmd(w, 0, go(s, 0, s.ids))
	check(until(s, func(): return not s.fl[0].has("occupied_by"), 1200) >= 0, "and wins the floor")


func test_two_lost_floors_are_won_from_below_one_after_the_other() -> void:
	var s := _lost(8, 2)
	var w: SimWorld = s.w
	_take(s, 1)
	_say(s, go(s, 0, s.ids), "Raiders hold B2 on the way there: take that floor back first.", "B2 lies between")
	_say(s, reopen(s), "Raiders are on B2 too: secure that floor first.", "nobody can clear the stairs above it")
	s.ids = s.ids + soldiers(w, s.b, s.fl[2], 8)
	do_cmd(w, 0, go(s, 1, s.ids))
	check(until(s, func(): return not s.fl[1].has("occupied_by"), 1500) >= 0, "B2")
	do_cmd(w, 0, reopen(s))
	s.ids = s.b.understrike_infantry.map(func(u): return int(u.id))
	do_cmd(w, 0, go(s, 0, s.ids))
	check(until(s, func(): return not s.fl[0].has("occupied_by"), 2500) >= 0, "B1")


# ---------------------------------------------------------------- orders already given, automatic orders
func test_orders_under_way_end_when_the_floor_is_lost() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.fl = s.b.understrike_floors
	s.fl[1].room = {"id": w._new_id(), "type": "barracks", "remaining_ticks": 0}
	s.ids = soldiers(w, s.b, s.fl[1], 8)
	var car := U.park_practice_vehicle(w, s.b, s.fl[2], "mbt")
	S.run(w, 5)
	s.fl[0].raid = {"owner": 1, "strength": 8, "pressure": 16, "approach": s.b.cell, "opens_at": 0}
	for u in s.b.understrike_infantry.slice(0, 4):
		u.uorder = {"type": "attack_move", "floor_id": int(s.fl[0].id), "target": Vector2(9, 6), "path": [], "phase": "plan"}
	for u in s.b.understrike_infantry.slice(4):
		u.understrike_march = {"floor_id": int(s.fl[0].id), "step_at": w.tick + 100000}
	car.uorder = {"type": "move", "floor_id": int(s.fl[0].id), "target": Vector2(9, 6), "path": [], "phase": "plan"}
	U._resolve_sector(w, s.b, s.fl[0])
	check(s.fl[0].has("occupied_by"), "B1 is lost")
	check(not (s.b.understrike_infantry + [car]).any(func(u): return u.has("uorder") or u.has("understrike_march")), "nobody waits for ever")
	var told := S.of_type(w.events, "UnderstrikeOrdersEnded")
	if check_eq(told.size(), 1, "told once"):
		check_eq([int(told[0].count), int(told[0].floor_id)], [9, int(s.fl[0].id)], "nine units, one floor")
	S.run(w, 40)
	_say(s, go(s, 2, s.ids, "move"), "", "they take new orders")


func test_who_is_on_the_last_stairs_when_the_floor_falls_gets_there_and_fights() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.fl = s.b.understrike_floors
	s.fl[1].room = {"id": w._new_id(), "type": "barracks", "remaining_ticks": 0}
	s.ids = soldiers(w, s.b, s.fl[1], 8)
	S.run(w, 5)
	do_cmd(w, 0, go(s, 0, s.ids))
	check(until(s, func(): return s.b.understrike_infantry.any(func(u): return u.has("ustair")), 400) >= 0, "some are on the stairs")
	var late: Array = s.b.understrike_infantry.filter(func(u): return u.has("ustair")).map(func(u): return int(u.id))
	s.fl[0].raid = {"owner": 1, "strength": 8, "pressure": 16, "approach": s.b.cell, "opens_at": 0}
	U._resolve_sector(w, s.b, s.fl[0])
	check(s.fl[0].has("occupied_by"), "B1 is lost")
	for u in s.b.understrike_infantry:
		check_eq(u.has("uorder"), late.has(int(u.id)), "only who is on the stairs keeps the order")
	check(until(s, func(): return at(s, 0) > 0, 60) >= 0, "they arrive")
	check(bool(s.fl[0].get("secure_order", false)), "and start to retake the floor without another order (review R2-6)")


func test_a_squad_that_waits_at_closed_stairs_can_be_seen() -> void:
	var s := _lost()
	var w: SimWorld = s.w
	do_cmd(w, 0, reopen(s))
	var men: Array = s.b.understrike_infantry
	for u in men:   # sent from deeper down before the floor fell, they get here while the stairs are being cleared
		u.understrike_march = {"floor_id": int(s.fl[0].id), "step_at": w.tick + U.INFANTRY_STAIR_TICKS}
	check(not men.any(func(u): return View.waits_at_stairs(w, u)), "at first it walks up")
	S.run(w, 60)
	check(men.all(func(u): return View.waits_at_stairs(w, u)), "then it stands at the closed stairs (review R2-2)")
	check_eq(BunkerHud.activity(w, s.b, men[0]), "Waits at the closed stairs: goes to B1 when they open", "and says so")
	check(until(s, func(): return at(s, 0) > 0, 1500) >= 0, "and goes when they open")


func test_automatic_reinforcement_does_not_wait_at_closed_stairs_and_fights_when_they_open() -> void:
	var s := _lost()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "understrike_auto_reinforce"))
	S.run(w, 100)
	check(not s.b.understrike_infantry.any(func(u): return u.has("uorder")), "no order without a way")
	do_cmd(w, 0, reopen(s))
	check(until(s, func(): return not s.fl[0].has("occupied_by"), 2500) >= 0, "they go and win the floor by themselves")


# ---------------------------------------------------------------- loss of the bunker, saves
func test_the_bunker_is_lost_in_the_middle() -> void:
	for how in ["destroyed", "captured"]:
		var s := _lost()
		var w: SimWorld = s.w
		do_cmd(w, 0, reopen(s))
		do_cmd(w, 0, go(s, 0, s.ids))
		S.run(w, 100)
		if how == "destroyed":
			w.destroy(int(s.b.id), "test", 1)
		else:
			s.b.owner = 1
		S.run(w, 30)
		var twin := S.reloaded(w)
		for one in [w, twin]:
			S.run(one, 500)
		check_eq(twin.state_hash(), w.state_hash(), "%s: the save goes on the same" % how)
		check_eq(Stock13.check(w), NONE, "%s: books" % how)
		check_eq(w.preview_command(reopen(s)), "Not your building.", "%s: no order there" % how)


func test_a_save_in_the_middle_goes_on_exactly() -> void:
	var s := _lost()
	var w: SimWorld = s.w
	do_cmd(w, 0, reopen(s))
	do_cmd(w, 0, go(s, 0, s.ids))
	for part in [150, 270, 40, 600]:   # while they dig, on the stairs, in the fight, after it
		var twin := S.reloaded(w)
		check_eq(twin.state_hash(), w.state_hash(), "loaded")
		for one in [w, twin]:
			S.run(one, part)
		check_eq(twin.state_hash(), w.state_hash(), "the same %d ticks on" % part)
	check(not s.fl[0].has("occupied_by"), "and B1 is won back")


# ---------------------------------------------------------------- G13 off, the screen
func test_with_g13_off_everything_is_as_it_was() -> void:
	var w := make_world()
	w.factions[0].stage = 10
	w.factions[0].credits = 50000
	var s := {"w": w, "b": S.bunker(w, 0, 3)}
	s.fl = s.b.understrike_floors
	s.ids = soldiers(w, s.b, s.fl[1], 8)
	S.run(w, 5)
	_take(s, 0)
	_say(s, reopen(s), "Secure this sector before digging.", "no clearing from below")
	_say(s, go(s, 0, s.ids), "", "the order is taken")
	_say(s, S.cmd(s.b, "understrike_secure_sector", {"floor_id": int(s.fl[0].id)}), "Station infantry on this floor first.", "secure")
	do_cmd(w, 0, go(s, 0, s.ids))
	S.run(w, 600)
	check(s.fl[0].has("occupied_by") and s.b.understrike_infantry.all(func(u): return String(u.uorder.phase) == "blocked"), "and waits, as in G12")


func test_the_button_stands_where_the_player_looks() -> void:
	var s := _lost()
	var w: SimWorld = s.w
	var hands = H.new()
	for i in [1, 0]:
		var hud: Object = hands._hud(s, "floor", s.fl[i])
		var rec: Dictionary = hands._btn(hud, "Reopen Stairs")
		if check(not rec.is_empty(), "on the card of B%d: %s" % [i + 1, str(hands._titles(hud))]):
			check(rec.btn.visible and not rec.btn.disabled, "B%d: it can be pressed: %s" % [i + 1, rec.btn.tooltip_text])
			check(String(rec.btn.tooltip_text).contains("infantry on the floor below does it"), "and explains itself: %s" % rec.btn.tooltip_text)
			check_eq(int(hud._understrike_command(rec.cmd, s.b).floor_id), int(s.fl[0].id), "for the stairs of B1")
		hands._free(hud)
	var unit: Dictionary = s.b.understrike_infantry[0]
	unit.uorder = {"type": "move", "floor_id": int(s.fl[0].id), "phase": "blocked", "path": [], "target": Vector2(9, 6)}   # an order from an older save
	check_eq(BunkerHud.activity(w, s.b, unit), COLLAPSED, "a squad that waits says what for")
	check_eq(hands.failures, [], "the screen")
