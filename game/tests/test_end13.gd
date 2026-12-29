extends "res://tests/test_base.gd"
## End of G13: dead ends and wrong words met in normal play. A bunker that lost B1 with nobody left inside is won back from the surface; the refusal of
## Ship says why no carrier comes; Attack Move only for units with a weapon; Q and E do not turn the map behind the bunker screen.

const S = preload("res://tests/test_finds13.gd")
const St = preload("res://tests/test_stairs13.gd")
const H = preload("res://tests/test_hud13s6.gd")
const H5 = preload("res://tests/test_hud13s5.gd")
const F = preload("res://tests/test_freight13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const View = preload("res://presentation/view/under_floor_view.gd")

const NONE: Array[String] = []
const CALL := "Raiders hold B1 and no soldier is left in this bunker. Walk armed infantry up to its entrance on the surface, then order Secure Sector here."


## {w, b, fl}: B1 with the bunker's only Barracks taken by raiders, nobody left inside.
func _empty_bunker(barracks := 0) -> Dictionary:
	var s := S.scene()
	s.fl = s.b.understrike_floors
	s.fl[barracks].room = {"id": s.w._new_id(), "type": "barracks", "remaining_ticks": 0}
	S.run(s.w, 5)
	St.D.raid(s.w, s.b, s.fl[0])
	for k in 400:
		if s.fl[0].has("occupied_by"):
			break
		s.w.step()
	check(s.fl[0].has("occupied_by") and U.bunked_infantry(s.b).is_empty(), "raiders hold B1, nobody is left")
	return s


func _secure(s: Dictionary) -> Dictionary:
	return S.cmd(s.b, "understrike_secure_sector", {"floor_id": int(s.fl[0].id)})


func _outside(s: Dictionary, def: String, n: int, far := 3.0) -> Array:
	return range(n).map(func(i): return s.w.spawn_unit(def, 0, Vector2(s.b.pos) + Vector2(far, 0.4 * i - 1.4)))


func test_an_empty_bunker_is_won_back_from_the_surface() -> void:
	var s := _empty_bunker()
	var w: SimWorld = s.w
	check_eq(w.preview_command(_secure(s)), CALL, "nobody there: what to do")
	var far := _outside(s, "rifleman", 3, 8.0)
	_outside(s, "engineer", 2)
	S.run(w, 2)
	check_eq(w.preview_command(_secure(s)), CALL, "too far away, and engineers do not fight")
	var ids := _outside(s, "rifleman", 11)
	S.run(w, 2)
	check_eq(w.preview_command(_secure(s)), "", "soldiers at the entrance can go in")
	var pop := int(w.factions[0].pop)
	do_cmd(w, 0, _secure(s))
	check_eq(U.infantry_on_floor(s.b, int(s.fl[0].id)).map(func(u): return int(u.id)), ids.slice(0, 8), "eight go in, in order")
	check(ids.slice(0, 8).all(func(id): return not w.entities.has(id)) and (ids.slice(8) + far).all(func(id): return w.entities.has(id)), "the others stay outside")
	S.run(w, 2)
	check_eq(int(w.factions[0].pop), pop, "nobody is counted twice or lost")
	check(St.until(s, func(): return not s.fl[0].has("occupied_by"), 1200) >= 0, "B1 is free")
	check(St.at(s, 0) > 0, "%d stand there" % St.at(s, 0))
	check(St.until(s, func(): return U.sector_operational(s.fl[0]), 400) >= 0, "and is repaired: the Barracks can train again")
	check_eq(Stock13.check(w), NONE, "books")
	var again := S.reloaded(w)
	S.run(w, 50)
	S.run(again, 50)
	check_eq(again.state_hash(), w.state_hash(), "a save in between changes nothing")


## A soldier without a floor of his own counts for the Barracks: with a Barracks on B2 he must still stand on B1, where he went in.
func test_who_goes_in_stands_on_the_lost_floor() -> void:
	var s := _empty_bunker(1)
	var ids := _outside(s, "rifleman", 4)
	S.run(s.w, 2)
	do_cmd(s.w, 0, _secure(s))
	check_eq([0, 1].map(func(i): return U.infantry_on_floor(s.b, int(s.fl[i].id)).map(func(u): return int(u.id))), [ids, []], "on B1, not beside the Barracks on B2")


func test_who_is_not_called_in_from_the_surface() -> void:
	var s := _empty_bunker(1)
	var w: SimWorld = s.w
	check_eq(w.preview_command(_secure(s)), St.COLLAPSED, "a Barracks on B2 can still train: the way from below")
	St.soldiers(w, s.b, s.fl[1], 2)
	var ids := _outside(s, "rifleman", 4)
	S.run(w, 2)
	check_eq(w.preview_command(_secure(s)), St.COLLAPSED, "with soldiers inside nobody comes from the surface")
	check(ids.all(func(id): return w.entities.has(id)), "they stay outside")
	# a raid that is still being fought does not call anybody
	s = S.scene()
	s.fl = s.b.understrike_floors
	St.D.raid(s.w, s.b, s.fl[0])
	_outside(s, "rifleman", 4)
	check_eq(s.w.preview_command(_secure(s)), "Station infantry on this floor first.", "only a floor that is lost")
	# G13 off: as in G12
	s = _empty_bunker()
	_outside(s, "rifleman", 4)
	S.run(s.w, 2)
	check_eq(s.w.preview_command(_secure(s)), "", "with G13")
	s.w.sys_state.erase("network13")
	check_eq(s.w.preview_command(_secure(s)), "Station infantry on this floor first.", "without G13")


func test_no_free_carrier_says_why() -> void:
	var f = F.new()
	var s := S.scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.b
	var b := S.bunker(w, 0, 2)
	S.run(w, 5)
	for e in [a, b]:
		e.understrike_floors[1].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	S.run(w, 2)
	f._fill(w, a, "fuel", 50)
	var ship := {"type": "network13_ship", "issuer": 0, "building_id": int(a.id), "to_bunker": int(b.id), "key": "fuel", "pallets": 1}
	var said := func() -> String:
		var t := w.preview_command(ship)
		return t.get_slice(": ", 1) if t.begins_with("No free carrier in ") else t
	check_eq(said.call(), "build one in the workshop.", "none is built")
	var car := U.park_practice_vehicle(w, b, b.understrike_floors[0], Freight13.CARRIER)
	check(not car.is_empty(), "a carrier in the other bunker")
	check_eq(said.call(), "no open link leads here from where your free carriers stand.", "it cannot come")
	car.cargo = {"goods": {"fuel": 25}, "vehicle": {}}
	check_eq(said.call(), "they are all at work. Wait for one to come back, or build another.", "it is loaded")
	b.understrike_floors[0].vehicles.erase(car)
	check_eq(said.call(), "build one in the workshop.", "gone")
	w.sys_state.network13.trips[991] = {"owner": 1, "unit": car, "unit_id": int(car.id)}
	check_eq(said.call(), "build one in the workshop.", "a carrier of the other side is not ours")
	w.sys_state.network13.trips[991].owner = 0
	check_eq(said.call(), "they are all at work. Wait for one to come back, or build another.", "it is on the road")


func test_attack_move_only_with_a_weapon() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var fl: Array = s.b.understrike_floors
	var car := U.park_practice_vehicle(w, s.b, fl[0], Freight13.CARRIER)
	var tank := U.park_practice_vehicle(w, s.b, fl[1], "mbt")
	St.soldiers(w, s.b, fl[0], 1)
	S.run(w, 2)
	var man: Dictionary = U.bunked_infantry(s.b)[0]
	var h = H.new()
	for row in [[[car], false], [[tank], true], [[man], true], [[car, man], true]]:
		var hud: Object = h._hud(s, "floor", fl[0], row[0])
		var t: Array = h._titles(hud)
		check_eq(t.any(func(x): return String(x).begins_with("Attack Move")), row[1], "%s: Attack Move %s" % [row[0].map(func(u): return u.def), str(t)])
		check(t.any(func(x): return String(x).begins_with("Stop")) and t.any(func(x): return String(x).begins_with("Hold")), "Stop and Hold stay")
		h._free(hud)
		# and the key A on the floor
		var v = KeyView.new()
		v.units = row[0]
		v.selection = row[0].map(func(u): return int(u.id))
		v.visible = true
		var k := InputEventKey.new()
		k.keycode = KEY_A
		k.pressed = true
		v._unhandled_input(k)
		check_eq(v.attack_armed, row[1], "the key A does the same")
		v.free()


## Review R2-7: men and a tank sent to a floor that raiders hold: the men go, the tank stays and says why. It was refused as a whole.
func test_a_mixed_group_sends_who_can_go() -> void:
	var s := _empty_bunker(1)
	var w: SimWorld = s.w
	var tank := U.park_practice_vehicle(w, s.b, s.fl[2], "mbt")
	s.ids = St.soldiers(w, s.b, s.fl[1], 3)
	S.run(w, 2)
	s.fl[0].erase("blockage")
	s.fl[0].occupation_strength = 50
	var hud: Object = H.new()._hud(s, "floor", s.fl[0], [])
	var mv = hud.get_meta("stub_mv")
	hud.bunker.command(hud, St.go(s, 0, s.ids + [int(tank.id)]))
	check_eq(mv.issued.map(func(c): return c.bunker_unit_ids), [s.ids], "the three men")
	check(hud._hint.text.begins_with("1 of 4 stays: Raiders hold B1: the lift does not stop there."), "the tank says why: %s" % hud._hint.text)
	hud.bunker.command(hud, St.go(s, 0, [int(tank.id)]))
	check_eq([mv.issued.size(), hud._hint.text], [1, "Raiders hold B1: the lift does not stop there. Send infantry to take it back first."], "alone it is refused as before")
	# too few bays is a matter of the group: nobody is picked out
	var more: Array = range(3).map(func(_i): return U.park_practice_vehicle(w, s.b, s.fl[2], "ifv")).filter(func(v): return not v.is_empty())
	check(not more.is_empty(), "more vehicles")
	hud.bunker.command(hud, St.go(s, 1, more.map(func(v): return int(v.id)) + [999999], "move"))
	check_eq([mv.issued.size(), hud._hint.text], [1, "Those units are no longer in the bunker."], "any other reason stops the whole order")
	H.new()._free(hud)


## Review R3-3: a long line under its row wraps below itself, not at the left edge of the panel.
func test_an_indented_line_keeps_its_indent_when_it_wraps() -> void:
	var s := S.scene()
	var hud: Object = H.new()._hud(s, "floor", s.b.understrike_floors[0], [])
	var Civil = preload("res://presentation/hud/civil_page13.gd")
	var long := "Gives a stronger frame for every machine that works in a chamber of this bunker and of all the others."
	var box: Control = Civil._draw_block(hud, Civil._block("Head", [["A row"], ["     " + long]]), 200.0)
	hud.add_child(box)
	var plain: Label = box.get_child(1)
	var deep: Label = box.get_child(2)
	check_eq([plain.text, deep.text], ["A row", long], "the words without the spaces")
	var gap := deep.get_theme_stylebox("normal").get_margin(SIDE_LEFT) - plain.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	check(gap >= 10.0 and gap <= 30.0, "every line of it starts %.1f px further in" % gap)
	check(deep.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and is_equal_approx(deep.custom_minimum_size.x, 200.0), "wrapped to the block as before")
	H.new()._free(hud)


class KeyView extends View:
	var units: Array = []
	func selected_units() -> Array:
		return units


## An air floor has its own card; a collapsed stair is mended on the general one, one click behind Floor Controls.
func test_an_air_floor_reaches_reopen_stairs() -> void:
	var h = H5.new()
	var s: Dictionary = h._practice()
	var w: SimWorld = s.w
	var i: int = h.Page.Floor11.floor_index(s.e, int(s.floors.values()[0]))
	s.e.understrike_floors[i].blockage = {"since": w.tick}
	var hud: Object = h._hud(w, s.e, i)
	h._click(hud, "Floor Controls")
	hud._update_card_state("bunker", [s.e], w)
	var rec: Dictionary = h._find(hud, "Reopen Stairs")
	check(not rec.is_empty() and rec.btn.visible, "Reopen Stairs stands there: %s" % [h._shown(hud)])
	h._free_hud(hud)


## B-357: on the bunker screen Q and E are keys of the card; the map behind it does not turn.
func test_the_map_does_not_turn_behind_the_bunker() -> void:
	var mv = preload("res://presentation/match_view.gd").new()
	mv._world = S.scene().w
	mv.bunker_active = true
	var was: int = mv.view_facing
	for key in [KEY_Q, KEY_E, KEY_E]:
		var k := InputEventKey.new()
		k.keycode = key
		k.physical_keycode = key
		k.pressed = true
		mv._unhandled_input(k)
		check_eq(mv.view_facing, was, "%s does not turn the map" % OS.get_keycode_string(key))
	mv.free()


const Stopped13 = preload("res://presentation/view/stopped13.gd")
const V = preload("res://tests/test_vfx61.gd")


func _ev(from: Vector2, target: int, weapon := "at_rocket", indirect := false) -> Dictionary:
	return {"type": "ShotFired", "shooter": 1, "target": target, "weapon": weapon, "hit": true, "from": from, "to": Vector2(9, 5), "indirect": indirect}


## A shot the target's own protection stopped was drawn into the hull all the same.
func test_a_stopped_shot_ends_where_it_was_stopped() -> void:
	var a := Vector2(5, 5)
	var at := Vector2(9, 5)
	var other := _ev(Vector2(2, 2), 2)
	var evs := [other, _ev(a, 2), {"type": "UnitMoved"}]
	check(is_same(Stopped13.seen(evs), evs), "nothing stopped: the same events, nothing is copied")
	var was := evs.duplicate(true)
	for row in [["UgvApsIntercept", 0.6], ["JuggIntercept", 1.2]]:
		var stop := {"type": row[0], "id": 2, "owner": 1, "by": "aps", "pos": at, "from": a}
		for list in [[other, _ev(a, 2), stop], [other, stop, _ev(a, 2)]]:   # combat.gd reports the shot first, air_attack13.gd the stop
			var got: Array = Stopped13.seen(list)
			var s: Dictionary = got[list.find(stop) - 1] if list.find(stop) == 2 else got[2]
			check_eq([got.size(), s.stopped13, s.to], [3, "air", Vector2(9.0 - float(row[1]), 5)], "%s: short of the hull, on the shot's own way" % row[0])
			check_eq(got[0], other, "the shot of another stays")
			check(not list.any(func(e): return e.has("stopped13")), "the sim's own events are not changed")
	check_eq(evs, was, "nor these")
	var near: Dictionary = Stopped13.seen([_ev(Vector2(8.6, 5), 2), {"type": "JuggIntercept", "id": 2, "pos": at, "from": Vector2(8.6, 5)}])[0]
	check(near.to.is_equal_approx(Vector2(8.8, 5)), "fired from close by: half way, never behind the gun: %s" % near.to)
	var d: Dictionary = Stopped13.seen([_ev(a, 2), {"type": "UgvApsIntercept", "id": 2, "by": "decoy", "pos": at, "from": a}])[0]
	check(not d.hit and is_equal_approx((d.to as Vector2).distance_to(at), 0.9) and is_equal_approx(d.to.x, 9.0), "a decoy leads it past the hull: %s" % d.to)
	var two: Array = Stopped13.seen([_ev(a, 2), _ev(a, 2), {"type": "JuggTile", "id": 2, "pos": at}])
	check(not two[0].has("stopped13") and two[1].stopped13 == "tile" and two[1].to == at, "a tile stops the last shot, on the hull")
	var apart: Array = Stopped13.seen([_ev(a, 2), _ev(a, 3), {"type": "JuggTile", "id": 2, "pos": at}])
	check(apart[0].get("stopped13", "") == "tile" and not apart[1].has("stopped13"), "a shot at another target is left alone")


func test_a_stopped_shot_leaves_no_fire_on_the_hull() -> void:
	var tests := V.new()
	var a := Vector2(5, 5)
	var stop := {"type": "UgvApsIntercept", "id": 2, "owner": 1, "by": "aps", "pos": Vector2(9, 5), "from": a}
	var made := []
	var ends := []
	for list in [[_ev(a, 2)], [_ev(a, 2), stop], [_ev(a, 2), {"type": "JuggTile", "id": 2, "pos": Vector2(9, 5)}]]:
		var fx = tests._fx()
		fx.on_shot(Stopped13.seen(list)[0])
		made.append([tests._m(fx, "explosion"), tests._m(fx, "impact_armor")])
		ends.append(fx._fx.filter(func(f): return f.kind == "tracer")[0].b)
		fx.free()
	check_eq(made, [[1, 1], [1, 0], [0, 1]], "[bursts, sparks on the armour] of a hit, a stopped shot, a hit on a tile")
	check(ends[1].distance_to(ends[0]) > 12.0 and ends[1].distance_to(ends[2]) > 12.0, "the stopped one ends before the hull: %s" % str(ends))
	var fx2 = tests._fx()
	for list in [[_ev(a, 2, "howitzer", true)], [_ev(a, 2, "howitzer", true), stop]]:
		fx2.on_shot(Stopped13.seen(list)[0])
	var shells: Array = fx2._fx.filter(func(f): return f.kind == "shell")
	check(shells.size() == 2 and shells[1].b.y < shells[0].b.y - 19.0, "a stopped shell ends over the hull: %s" % [shells.map(func(f): return f.b)])   # 9.6 px of it is the way it fell short
	var n: int = fx2.fx61.decals.size()
	fx2._shell_landed(shells[1])
	check_eq(fx2.fx61.decals.size(), n, "and leaves no crater")
	fx2._shell_landed(shells[0])
	check(fx2.fx61.decals.size() > n, "another shell does")
	fx2.free()
	var src := FileAccess.get_file_as_string("res://presentation/match_view.gd")
	check(src.contains("for ev in Stopped13.seen(evs):"), "the map draws the events as they were stopped")


## The PROTOCOL card scans by itself; while a bunker floor is open it stays away, and it is back on the map.
func test_the_protocol_card_stays_off_the_bunker_screen() -> void:
	var ops = preload("res://tests/test_opsui7.gd").new()
	var w: SimWorld = S.scene().w
	const Fac := preload("res://sim/systems/cn_facility.gd")
	var off: Array = Fac.conf().core_offset
	var made := w.spawn_building("a_cn_facility", 0, Vector2i(12 + int(off[0]), 12 + int(off[1])), true)
	S.run(w, Fac.DISCOVER_EVERY + 1)   # it reports in on such a step
	check(made >= 0 and ops.OpsData.has_ops(w, 0), "a facility stands, so the card has something to show")
	var mv = preload("res://presentation/match_view.gd").new()
	mv._world = w
	var hub = ops.OpsPanel.new()
	hub.mv = mv
	hub._ready()
	var adv = ops.Advisor.new()
	adv.hub = hub
	adv._ready()
	adv.mode = "muted"
	for below in [false, true, false]:
		mv.bunker_active = below
		adv.refresh()
		check_eq(adv.visible, not below, "bunker screen open %s: the card is %s" % [below, "away" if below else "shown"])
	for n in [adv, hub, mv]:
		n.free()
