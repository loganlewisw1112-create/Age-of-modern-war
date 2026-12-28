extends "res://tests/test_base.gd"
## G13 PLAY-03: the slice 3 practice match exactly as PLAY_G13_S3.bat starts it (Human A against a live Machine side, endless,
## the civilian bunker cut off for 30 in-game days): every step of docs/g13/SLICE3_PLAY.md works as a real order, and the
## 30-day run ends with both bunkers standing, people alive, and the link back for an evacuation.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Xeno = preload("res://sim/xeno12.gd")
const SaveSystem = preload("res://sim/save_system.gd")


## [world, civilian bunker, military bunker]; `ai` = the Machine plays.
func _match(ai: bool, extra: Dictionary = {}) -> Array:
	var c := SimWorld.default_config()
	for i in 2:
		c.sides[i].faction = ["human_a", "machine"][i]
		c.sides[i].stage = 10
	c.sides[1].ai = ai
	c.victory = "endless"
	for k in ["land", "network13", "practice13", "practice13_s3", "practice13_s3_cut", "civil13"]:
		c[k] = true
	c.merge(extra, true)
	var w := SimWorld.new_match(c)
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	return [w, w.entities[ids[1]], w.entities[ids[0]]]


func _floor(e: Dictionary, type: String) -> Dictionary:
	for floor in e.understrike_floors:
		if String(floor.get("room", {}).get("type", "")) == type:
			return floor
	return {}


func _order(w: SimWorld, cmd: Dictionary, what: String) -> void:
	cmd.issuer = 0
	check_eq(w.preview_command(cmd), "", what + " is allowed")
	check_eq(rejected_reason(do_cmd(w, 0, cmd)), "", what + " is applied")


func _toggle(w: SimWorld, e: Dictionary, type: String) -> void:
	_order(w, {"type": "understrike_toggle_utility", "building_id": int(e.id), "floor_id": int(_floor(e, type).id)}, "switch " + type)


func test_the_practice_scene() -> void:
	var m := _match(true)
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	for type in ["power", "residential", "life_support", "water_plant", "medicine_lab", "hydroponics", "commons"]:
		check(not _floor(b, type).is_empty(), type + " floor")
	check_eq(Power13.power_rooms(b), 3, "Power rooms for the days without the surface feed")
	w.run_ticks(400)
	var grid := Power13.page(w, 0, int(b.id))
	for cls in C3.CLASSES:
		check_eq(int(grid.served[cls]), int(grid.want[cls]), "all the %s load is served" % cls)
	check((b.understrike_floors[0].get("works", []) as Array).any(func(x): return x.get("template", "") == "clinic"), "clinic wing")
	check(Supply13.cut_off(w, int(b.id)) and not Supply13.cut_off(w, int(m[2].id)), "only the civilian bunker is cut off")
	check_eq(String(w.sys_state.network13.practice.cave_in), "done", "no scripted cave-in in this practice")
	check(Xeno.place_total(People13.record(w, int(b.id))) >= 60, "residents live there")


func test_every_step_of_the_play_list_orders_and_works() -> void:
	var m := _match(true)
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var a: Dictionary = m[2]
	var id := int(b.id)
	w.run_ticks(C3.DAY_TICKS / 2)
	# residents walking and on a card (steps 3 and 4)
	var seen := Day13.floor_view(w, 0, id, int(_floor(b, "hydroponics").id))
	check(not seen.residents.is_empty() and not People13.resident(w, 0, id, int(seen.residents[0].id)).is_empty(), "a resident to click")
	# stores and supplies pages (step 5)
	var page := Life13.page(w, 0, id)
	for s in page.supplies:
		if s.supply in ["food", "water", "medicine"]:
			check(bool(s.tracked) and int(s.reserve) > 0, "%s store to watch: %d" % [s.supply, s.reserve])
	# a policy (step 6)
	_order(w, {"type": "gov13_set", "scope": "bunker", "bunker_id": id, "policy": "rations", "value": "short"}, "short rations")
	# evacuation is refused while cut off (step 10)
	check(w.preview_command({"type": "evac13_start", "issuer": 0, "from": id, "to": int(a.id), "count": 20}) != "", "no way out yet")
	# save and load (step 12)
	var path := "user://play13s3.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	# a floor off, then what follows: one grouped alert that names every good, gone after Switch On (steps 7 to 9)
	_toggle(w, b, "life_support")
	var raised := {}
	for i in 4 * C3.DAY_TICKS:   # the full air tanks last about three days
		w.step()
		for ev in w.events:
			if ev.type == "supply13" and int(ev.bunker_id) == id and not bool(ev.cleared) and not bool(ev.get("update", false)):
				raised[String(ev.cause)] = int(raised.get(String(ev.cause), 0)) + 1
		if not raised.is_empty() and i % 200 == 0:
			break
	var open := Supply13.page(w, 0, id)
	check(not open.is_empty(), "a shortage is explained: %s" % str(raised))
	for cause in raised:
		check_eq(raised[cause], 1, "%s raised once" % cause)
	_toggle(w, b, "life_support")
	w.run_ticks((C3.ALERT_CLEAR_STEPS + 6) * C3.PEOPLE_TICKS)   # it is called over two days after its cause
	check(not Supply13.page(w, 0, id).any(func(x): return x.cause == "off"), "the alert clears: %s" % str(Supply13.page(w, 0, id)))


func test_the_machine_holds_its_base_in_this_practice() -> void:
	var m := _match(true)
	var w: SimWorld = m[0]
	var had := w.entities.values().filter(func(e): return int(e.get("owner", -1)) == 1).size()
	w.run_ticks(C3.DAY_TICKS)
	# unheld, the Machine builds and trains within the first day, then razes the bunkers (army by day 4, raids by day 10)
	check_eq(w.entities.values().filter(func(e): return int(e.get("owner", -1)) == 1).size(), had, "the Machine orders nothing")
	for e in [m[1], m[2]]:
		check(w.entities.has(int(e.id)) and float(e.hp) == float(e.max_hp), "bunker %d is untouched" % int(e.id))


func test_thirty_days_end_with_the_link_back_and_an_evacuation() -> void:
	var m := _match(false)
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var a: Dictionary = m[2]
	var id := int(b.id)
	var worst := 100
	for day in 30:
		w.run_ticks(C3.DAY_TICKS)
		worst = mini(worst, int(w.sys_state.people13[id].health))
	var people := Xeno.place_total(People13.record(w, id))
	print("    play-03: worst health=%d residents=%d open=%s" % [worst, people, str(Supply13.page(w, 0, id).map(func(x): return x.cause))])
	check(worst >= 60 and people >= 60, "the bunker held: worst health %d, %d residents" % [worst, people])
	w.run_ticks(200)
	check(not Supply13.cut_off(w, id), "the link is back after 30 days")
	_order(w, {"type": "evac13_start", "from": id, "to": int(a.id), "count": 20}, "evacuate 20")
	var before := people
	w.run_ticks(3 * C3.DAY_TICKS)
	check(Xeno.place_total(People13.record(w, id)) < before and int(Evac13.page(w, 0, id).get("left", 0)) == 0, "20 moved")
	check(not bool(w.match_state.ended), "the match goes on")
