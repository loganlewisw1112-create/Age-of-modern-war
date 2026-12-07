extends "res://tests/test_base.gd"
## G12 close-out wood12u: the computer player and the HUD for timber (sim/ai/timber_ai12.gd,
## presentation/hud/timber12_hud.gd, docs/g12/close12/wood12u.md). With land use on, each human computer player builds
## its wood building early, staffs it with two work crews it then leaves alone, and earns timber; it plans buildings
## with w.cost_of. With land use off, and for the Machine, it makes no timber state. The HUD shows timber costs, the
## wood building card and the right-click assign; the forage order is gone from the orders card.

const T12 = preload("res://sim/systems/timber12.gd")
const L12 = preload("res://sim/systems/land12.gd")
const TimberAI = preload("res://sim/ai/timber_ai12.gd")
const T12Hud = preload("res://presentation/hud/timber12_hud.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const AiTest = preload("res://tests/test_ai.gd")
const T := 20


class FakeView:
	var g2 = null
	var fx_layer = null
	var issued: Array = []

	func issue(cmd: Dictionary) -> Dictionary:
		issued.append(cmd.duplicate(true))
		return {"ok": true}


func _ai_match(fac: String, land: bool) -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 1
	c.sides[0].faction = fac
	c.sides[0].ai = true
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	if land:
		c.land = true
	return SimWorld.new_match(c)


func _run_ai(fac: String) -> void:
	var w := _ai_match(fac, true)
	var def := T12.wood_building_for(w, 0)
	var built_at := -1
	var staffed_at := -1
	for s in range(1, 121):
		w.run_ticks(T)
		var ys: Array = T12.yards_of(w, 0)
		if built_at < 0 and not ys.is_empty():
			built_at = s
		if staffed_at < 0 and not ys.is_empty():
			var y: Dictionary = T12.yard(w, int(ys[0]))
			if int(y.driver) >= 0 and int(y.yard) >= 0:
				staffed_at = s
	check(built_at > 0 and built_at <= 60, "%s: the computer player has its %s within a minute (at %d s)" % [fac, def, built_at])
	check(staffed_at > 0 and staffed_at <= 75, "%s: driver and yard worker in place (at %d s)" % [fac, staffed_at])
	var ys2: Array = T12.yards_of(w, 0)
	if ys2.is_empty():
		return
	var y2: Dictionary = T12.yard(w, int(ys2[0]))
	check(int(y2.driver) >= 0 and int(y2.yard) >= 0, "%s: both workers still there after two minutes (the AI leaves them alone)" % fac)
	check(int(L12.earned(w, 0).timber) > 0, "%s: timber earned (%d)" % [fac, int(L12.earned(w, 0).timber)])
	var t12: Dictionary = w.ai_state[0].get("t12", {})
	check_eq(int(t12.get("staffed", 0)), 2, "%s: two workers sent, no more" % fac)
	check(not (w.factions[1].stock as Dictionary).has("timber"), "%s: the Machine has no timber" % fac)
	check(not w.ai_state[1].has("t12"), "%s: the Machine computer player makes no timber state" % fac)


func test_human_a_ai_builds_staffs_earns() -> void:
	_run_ai("human_a")


func test_human_b_ai_builds_staffs_earns() -> void:
	_run_ai("human_b")


func test_shadow_ai_builds_staffs_earns() -> void:
	_run_ai("shadow_coalition")


func test_land_off_no_timber_ai() -> void:
	var w := _ai_match("human_a", false)
	w.run_ticks(60 * T)
	check(not w.ai_state[0].has("t12"), "land use off: no timber state in the computer player")
	check(T12.yards_of(w, 0).is_empty(), "land use off: no wood building")
	var ctx := {"have": {}}
	check_eq(TimberAI.want_building(w, 0, ctx), "", "land use off: the wood building is never wanted")
	check(TimberAI.busy_ids(w, 0).is_empty(), "land use off: no workers kept out of the AI's lists")


func test_costs_and_timber_only() -> void:
	var w := _ai_match("human_a", true)
	var c: Dictionary = w.cost_of(0, "barracks")
	check(int(c.get("timber", 0)) > 0, "a building costs timber with land use on: %s" % str(c))
	w.factions[0].stock["timber"] = 0
	w.factions[0].credits = 5000
	check(TimberAI.timber_only(w, 0, c), "short of timber only: no credits held back")
	w.factions[0].credits = 0
	check(not TimberAI.timber_only(w, 0, c), "short of credits too: saved for as before")
	check(TimberAI.short(w, 0), "no timber: the wood building comes first")
	check_eq(TimberAI.want_building(w, 0, {"have": {}}), "a_timber_yard", "the wood building is wanted while the side has none")
	check_eq(TimberAI.want_building(w, 0, {"have": {"a_timber_yard": 1}}), "", "not a second one")
	check_eq(TimberAI.want_building(w, 1, {"have": {}}), "", "the Machine never wants one")


func test_ai_fairness_scan_of_timber_ai() -> void:
	var path := "res://sim/ai/timber_ai12.gd"
	var bad: Array = AiTest.scan_source(path, FileAccess.get_file_as_string(path))
	check_eq(bad.size(), 0, "timber_ai12.gd passes the AI fairness scan: %s" % str(bad))


func test_hud_cost_text_shows_timber() -> void:
	check(HT.cost_text({"credits": 75, "timber": 19}).contains("19tb"), "short cost text shows timber")
	check(HT.cost_text_long({"credits": 75, "timber": 19}).contains("19 timber"), "long cost text shows timber")
	check(not HT.cost_text({"credits": 75}).contains("tb"), "no timber, no timber text")
	var off := _ai_match("human_a", false)
	var on := _ai_match("human_a", true)
	check(T12Hud.hide_build(off, "a_timber_yard"), "land use off: the wood building is not on the build card")
	check(not T12Hud.hide_build(on, "a_timber_yard"), "land use on: it is")
	check(not T12Hud.hide_build(off, "barracks"), "other buildings stay")
	check(T12Hud.shows(on, 0) and not T12Hud.shows(on, 1) and not T12Hud.shows(off, 0), "timber in the bar only for a side that uses it")
	check_eq(T12Hud.bar_text(on, 0), "TMB %d" % T12.timber(on, 0), "bar text")


func test_hud_card_and_right_click_assign() -> void:
	var c := SimWorld.default_config()
	c.sides[0].faction = "human_a"
	c.sides[1].ai = false
	c.land = true
	var w := SimWorld.new_match(c)
	var def := T12.wood_building_for(w, 0)
	var hq: Dictionary = w.buildings_of(0)[0]
	var o := Vector2i(-1, -1)
	for r in range(5, 14):
		for dx in range(-r, r + 1):
			var cand := Vector2i(hq.cell) + Vector2i(dx, r)
			if L12.ground_free(w, cand - Vector2i(1, 1), 6):
				o = cand
				break
		if o.x >= 0:
			break
	var bid := w.spawn_building(def, 0, o, true)
	for i in T + 5:
		w.step()
	var b: Dictionary = w.entities[bid]
	check(T12Hud.is_yard(w, b), "a finished wood building counts as a yard")
	var crews: Array = []
	for e in w.units_of(0):
		if T12.is_worker_def(String(e.def)):
			crews.append(int(e.id))
	check(crews.size() >= 2, "two work crews to assign (%d)" % crews.size())
	var mv := FakeView.new()
	check(T12Hud.smart(mv, w, 0, b, crews.slice(0, 2)), "right-click on an own wood building with work crews is taken")
	check_eq(mv.issued.size(), 1, "one order")
	if mv.issued.size() == 1:
		check_eq(String(mv.issued[0].type), "assign12", "it is assign12")
		w.submit(mv.issued[0])
	for i in 40 * T:
		w.step()
	var y: Dictionary = T12.yard(w, bid)
	check(int(y.driver) == int(crews[0]) or int(y.driver) == int(crews[1]), "a crew is the driver")
	var t := T12Hud.title(w, b)
	check(t.contains("Driver: ") and t.contains(str(int(y.driver))) and t.contains("Logs"), "card title names the driver and the deck: " + t)
	var mv2 := FakeView.new()
	check(not T12Hud.smart(mv2, w, 0, w.buildings_of(0)[0], crews), "a click on another building is left to the other orders")
	var rifle := w.spawn_unit("rifleman", 0, Vector2(b.pos) + Vector2(3, 3))
	check(not T12Hud.smart(mv2, w, 0, b, [rifle]), "no work crews selected: not taken")
	check(mv2.issued.is_empty(), "and nothing ordered")


func test_forage_order_gone_from_the_hud_and_lists() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/hud/g2_commands.gd")
	check(not src.contains("forage12") and not src.contains("\"Forage\""), "the orders card has no Forage button")
	var dep := FileAccess.get_file_as_string("res://sim/systems/depth12.gd")
	check(not dep.contains("forage12"), "depth12 no longer lists forage12")
