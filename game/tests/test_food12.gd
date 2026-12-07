extends "res://tests/test_base.gd"
## G12 close-out (food12): food as a side stock (sim/systems/food12.gd, land use on). Start stock, the farmstead's
## food, eating by population, hunger (morale ceiling, no new infantry, warning), sell_food12, the computer player's
## food choices, Unlimited, the map editor start stock, save and load, the HUD readout.

const F = preload("res://sim/systems/food12.gd")
const L = preload("res://sim/systems/land12.gd")
const Tac = preload("res://sim/ai/tactical12.gd")
const FH = preload("res://presentation/hud/food12_hud.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_food12.sav"
const T := 20


func _match(sides: Array = [], extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	if not sides.is_empty():
		c.sides = sides
	c.sides[1].ai = bool(c.sides[1].get("ai", false))
	c.land = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _hb() -> Array:
	return [{"faction": "human_a", "credits": 5000, "team": 0}, {"faction": "human_b", "credits": 5000, "ai": false, "team": 1}]


func _secs(w: SimWorld, s: float) -> void:
	for i in int(s * T):
		w.step()


## Commands go through the world when sell_food12 is registered (need world.food12), else straight to Food12.
func _registered() -> bool:
	return SimWorld.COMMANDS.has("sell_food12")


func _sell(w: SimWorld, fid: int, n: int) -> String:
	var cmd := {"type": "sell_food12", "issuer": fid, "amount": n}
	if _registered():
		var why := w.preview_command(cmd)
		if why == "":
			w.submit(cmd)
			w.step()
		return why
	var why2 := F.validate_command(w, cmd)
	if why2 == "":
		F.apply_command(w, cmd)
	return why2


func _depot(w: SimWorld, fid: int) -> int:
	for b in w.buildings_of(fid):
		if L.is_supply(w, b) and bool(b.get("built", false)):
			return int(b.id)
	var hq: Dictionary = w.buildings_of(fid)[0]
	var def := String(Content.faction(String(w.factions[fid].faction_def)).get("roles", {}).get("depot", "depot"))
	return w.spawn_building(def, fid, Vector2i(hq.cell) + Vector2i(int(hq.size) + 3, 0), true)


func _side(w: SimWorld, fid: int) -> Dictionary:
	return w.sys_state.food12.sides[fid]


func test_off_keeps_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	_secs(w, 2)
	check(not w.sys_state.has("food12"), "no food state without land use")
	check(not F.has_food(w, 0) and F.stock(w, 0) == 0 and not F.hungry(w, 0), "no food, never hungry")
	check_eq(F.can_produce(w, 0, "rifle_squad"), "", "training is never gated")
	F.add(w, 0, 50)
	check(not w.sys_state.has("food12"), "add() does nothing with land use off")
	if _registered():
		check(w.preview_command({"type": "sell_food12", "issuer": 0, "amount": 10}).contains("off"), "selling is refused")


func test_start_stock_and_machine() -> void:
	var w := _match([{"faction": "human_a", "credits": 5000, "team": 0}, {"faction": "machine", "ai": false, "credits": 5000, "team": 1}])
	check_eq(F.stock(w, 0), 200, "Human A starts with 200 food")
	check(not F.has_food(w, 1), "Machine has no food")
	F.add(w, 1, 100, "farm")
	check(not F.has_food(w, 1) and F.stock(w, 1) == 0, "Machine never gets food")
	_secs(w, 21)
	check(not F.hungry(w, 1), "Machine never eats or goes hungry")
	var w2 := _match([{"faction": "shadow_coalition", "credits": 5000, "team": 0}, {"faction": "human_b", "ai": false, "credits": 5000, "team": 1}])
	check_eq(F.stock(w2, 0), 200, "the Shadow Coalition starts with 200 food")
	check_eq(F.stock(w2, 1), 200, "Human B starts with 200 food")


func test_meal_size() -> void:
	var w := _match(_hb())
	var keep := int(w.factions[0].pop)
	for pair in [[0, 0], [1, 1], [10, 1], [11, 2], [15, 2], [100, 10], [101, 11]]:
		w.factions[0].pop = int(pair[0])
		check_eq(F.meal(w, 0), int(pair[1]), "pop %d eats %d" % [int(pair[0]), int(pair[1])])
	w.factions[0].pop = keep


func test_eating_follows_population() -> void:
	var w := _match(_hb())
	for i in 12:
		w.spawn_unit("rifleman", 0, (w.buildings_of(0)[0].pos as Vector2) + Vector2(3 + i % 4, 3 + i / 4))
	_secs(w, 1)
	var pop := int(w.factions[0].pop)
	check(pop >= 12, "the side uses population (%d)" % pop)
	var f0 := F.stock(w, 0)
	_secs(w, 10)
	var ate: int = int((_side(w, 0).eaten as Array).back())
	check_eq(ate, int(ceil(pop * 0.1)), "one meal is ceil(pop x 0.1) = %d" % ate)
	check_eq(f0 - F.stock(w, 0), ate, "the meal came off the stock")
	_secs(w, 50)
	var r := F.rates(w, 0)
	check_eq(int(r.eaten), 6 * ate, "six meals a minute: %s" % str(r))
	check(F.info_line(w, 0).contains("a minute"), "the info line: %s" % F.info_line(w, 0))


func test_hunger() -> void:
	var w := _match(_hb())
	var home: Vector2 = w.buildings_of(0)[0].pos
	var rid := w.spawn_unit("rifleman", 0, home + Vector2(3, 3))
	for i in 9:
		w.spawn_unit("rifleman", 0, home + Vector2(4 + i % 3, 4 + i / 3))
	_secs(w, 1)
	_side(w, 0).food = 1
	var saw_short := false
	for i in 11 * T:
		w.step()
		for ev in w.events:
			if String(ev.get("type", "")) == "FoodShort" and int(ev.get("owner", -1)) == 0:
				saw_short = true
	check(F.hungry(w, 0), "a stock that cannot cover the meal: hungry")
	check_eq(F.stock(w, 0), 0, "it ate what was there")
	check(saw_short, "a FoodShort event was sent")
	check_eq(F.can_produce(w, 0, "rifle_squad"), F.NO_FOOD, "no new infantry")
	check_eq(F.can_produce(w, 0, "__none__"), "", "an unknown item is not refused by food")
	# the morale ceiling falls 0.5 a second
	w.entities[rid].morale = 100.0
	var hs0 := int(_side(w, 0).hs)
	_secs(w, 20)
	var hs := int(_side(w, 0).hs)
	check(hs >= hs0 + 19, "hungry seconds count up (%d)" % hs)
	check(float(w.entities[rid].morale) <= 100.0 - 0.5 * float(hs) + 1.0, "morale is held under 100 - 0.5 x %d (%.1f)" % [hs, float(w.entities[rid].morale)])
	_side(w, 0).hs = 1000
	_secs(w, 1.05)
	var floor_m := float(Content.rules().morale.rally_at) + F.FLOOR_OVER_RALLY
	check(absf(float(w.entities[rid].morale) - floor_m) <= 1.0, "never below the rally line + 5 (%.1f)" % float(w.entities[rid].morale))
	check(FH.bar_text(w, 0).contains("HUNGRY"), "the HUD warns: %s" % FH.bar_text(w, 0))
	check_eq(FH.bar_color(w, 0), FH.C_HUNGRY, "in red")
	if FileAccess.get_file_as_string("res://sim/systems/production.gd").contains("Food12.can_produce"):
		var bid := -1
		for b in w.buildings_of(0):
			if Content.building(String(b.def)).get("produces", []).has("rifle_squad") and bool(b.built):
				bid = int(b.id)
		if bid >= 0:
			check(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": bid, "item": "rifle_squad"}).contains("No food"), "the train button says No food")
	# fed again
	F.add(w, 0, 500, "test")
	var saw_fed := false
	for i in T + 1:
		w.step()
		for ev in w.events:
			if String(ev.get("type", "")) == "FoodFed":
				saw_fed = true
	check(not F.hungry(w, 0), "food came in: no longer hungry")
	check(saw_fed, "a FoodFed event was sent")
	check_eq(F.can_produce(w, 0, "rifle_squad"), "", "infantry can be trained again")


func test_workers_still_train() -> void:
	var w := _match(_hb())
	_side(w, 0).hungry = true
	check_eq(F.can_produce(w, 0, "rifle_squad"), F.NO_FOOD, "a rifle squad is refused when hungry")
	check_eq(F.can_produce(w, 0, "engineer"), "", "a Work Crew (a farm worker) still trains when hungry")
	check_eq(F.can_produce(w, 0, "b_crew"), "", "so does Human B's crew")


func test_sell() -> void:
	var w := _match(_hb())
	_depot(w, 0)
	_side(w, 0).food = 300
	var cr := int(w.factions[0].credits)
	check_eq(_sell(w, 0, 50), "", "sell 50")
	check_eq(int(w.factions[0].credits) - cr, 50, "50 credits for 50 food")
	check(F.stock(w, 0) <= 250 and F.stock(w, 0) >= 240, "the food is gone (%d left, a meal may have been eaten)" % F.stock(w, 0))
	check(_sell(w, 0, 0).contains("at least"), "nothing to sell")
	check(_sell(w, 0, 100000).contains("Only"), "not more than the stock")
	var w2 := _match(_hb())
	for b in w2.buildings_of(0):
		if L.is_supply(w2, b):
			w2.entities.erase(int(b.id))
	w2.cache.erase("sim_index")
	check(F.validate_command(w2, {"type": "sell_food12", "issuer": 0, "amount": 10}).contains("supply depot"), "food is sold at a supply depot")
	# surplus: everything above 3 minutes of meals
	_side(w, 0).food = 1000
	check_eq(F.surplus(w, 0), 1000 - 18 * F.meal(w, 0), "surplus keeps 18 meals")
	check_eq(int(_side(w, 0).sold), 50, "the sale is counted")


func test_farmstead_makes_food() -> void:
	var w := _match(_hb())
	var depot := _depot(w, 0)
	w.sys_state.land12.fert[L.region_of(w, w.entities[depot].pos)] = 0.8
	w.factions[0].credits = 5000
	w.submit({"type": "farm12", "issuer": 0, "building_id": depot})
	w.step()
	check(L.is_farm(w, w.entities[depot]), "the depot is a farmstead")
	var made0 := int(_side(w, 0).total_made)
	_secs(w, 31)
	check_eq(int(_side(w, 0).total_made) - made0, int(L.earned(w, 0).crops), "every crop is food")
	check(int(L.earned(w, 0).crops) >= 30, "the farmstead made food (%d)" % int(L.earned(w, 0).crops))
	var paid := 0
	for j in w.factions[0].journal:
		if String(j.get("cause", "")) == "land12_crops":
			paid += 1
	check_eq(paid, 0, "and no credits")
	check(String(L.info(w, w.entities[depot])[0]).contains("food every 10 s"), "info: %s" % String(L.info(w, w.entities[depot])[0]))
	check(String(L.report_lines(w, 0)[0]).contains("food"), "report: %s" % String(L.report_lines(w, 0)[0]))


func test_unlimited() -> void:
	var sides := _hb()
	sides[0].unlimited = true
	var w := _match(sides)
	check(F.stock(w, 0) >= SimWorld.UNLIMITED_FLOOR, "an Unlimited side starts full of food")
	_side(w, 0).food = 0
	_secs(w, 11)
	check(not F.hungry(w, 0) and F.stock(w, 0) >= SimWorld.UNLIMITED_FLOOR, "and is never hungry")
	check_eq(F.surplus(w, 0), 0, "Unlimited has no surplus to sell")


func test_editor_start_stock() -> void:
	var sides := _hb()
	sides[0].stock = {"food": 750}
	var w := _match(sides)
	check_eq(F.stock(w, 0), 750, "the map editor start stock")
	check_eq(F.stock(w, 1), 200, "the default for the other side")
	var pt = load("res://presentation/editor/ed2_tab_players.gd")
	check(pt.STOCK_KEYS.has("food"), "food is a Players tab start stock key")
	check(String(pt.UNLIMITED_TIP).contains("food"), "Unlimited covers food")


func test_ai_food_choices() -> void:
	var sides := _hb()
	sides[1].ai = true
	var w := _match(sides)
	_depot(w, 1)
	_side(w, 1).food = 5000
	Tac.food_choices(w, 1)
	var sells := 0
	for c in w.pending:
		if String(c.type) == "sell_food12" and int(c.issuer) == 1:
			sells += 1
			check_eq(int(c.amount), F.surplus(w, 1), "it sells its surplus")
	check_eq(sells, 1 if _registered() else 0, "one sale ordered")
	w.pending.clear()
	_side(w, 1).food = 0
	_side(w, 1).hungry = true
	var d := _depot(w, 1)
	w.sys_state.land12.fert[L.region_of(w, w.entities[d].pos)] = 0.9
	Tac.food_choices(w, 1)
	var farms := 0
	for c in w.pending:
		if String(c.type) == "farm12" and int(c.issuer) == 1:
			farms += 1
	check_eq(farms, 1, "short of food: it turns a depot into a farmstead")
	w.pending.clear()
	Tac.food_choices(w, 1)
	check(w.pending.is_empty(), "not again within 30 s")
	if _registered():
		var w3 := _match(sides)
		_depot(w3, 1)
		_side(w3, 1).food = 5000
		_secs(w3, 12)
		check(int(_side(w3, 1).sold) > 0, "a computer side sells its surplus on its own (%d sold)" % int(_side(w3, 1).sold))


func test_save_and_load() -> void:
	var w := _match(_hb())
	_depot(w, 0)
	_secs(w, 12)
	_side(w, 0).food = 77
	_side(w, 1).hungry = true
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and w2.sys_state.has("food12"), "the food state is in the save")
	if w2 == null:
		return
	check_eq(F.stock(w2, 0), 77, "the stock is kept")
	check(F.hungry(w2, 1), "hunger is kept")
	check_eq(F.rates(w2, 0), F.rates(w, 0), "the rates are kept")
	_secs(w, 15)
	_secs(w2, 15)
	check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")


func test_same_run_same_hash() -> void:
	var a := _match(_hb())
	var b := _match(_hb())
	_secs(a, 25)
	_secs(b, 25)
	check_eq(a.state_hash(), b.state_hash(), "food is deterministic")


class FakeHud:
	extends RefCounted
	var w
	var sent: Array = []
	func _world():
		return w
	func _pf() -> int:
		return 0
	func _issue(cmd: Dictionary) -> void:
		sent.append(cmd)


func test_hud() -> void:
	var w := _match(_hb())
	_depot(w, 0)
	var hud := FakeHud.new()
	hud.w = w
	var rb := HBoxContainer.new()
	var ui := FH.build(hud, rb)
	check(not (ui.box as Control).visible, "hidden until refreshed")
	FH.refresh(hud, ui, w, 0)
	check((ui.box as Control).visible, "shown for a side with food")
	check(String((ui.lbl as Label).text).begins_with("FOOD 200"), "the stock: %s" % String((ui.lbl as Label).text))
	check(String((ui.lbl as Label).text).contains("a min"), "made and eaten a minute")
	_side(w, 0).food = 1000
	FH.refresh(hud, ui, w, 0)
	var sur := F.surplus(w, 0)
	check(String((ui.bs as Button).text).contains(str(sur)), "Sell surplus shows the amount: %s" % String((ui.bs as Button).text))
	if _registered():
		check(not (ui.b50 as Button).disabled, "Sell 50 can be pressed")
		(ui.b50 as Button).pressed.emit()
		(ui.bs as Button).pressed.emit()
		check_eq(hud.sent.size(), 2, "both buttons send an order")
		check_eq(int(hud.sent[0].amount), 50, "Sell 50 sells 50")
		check_eq(int(hud.sent[1].amount), sur, "Sell surplus sells the surplus")
		check_eq(String(hud.sent[0].type), "sell_food12", "as sell_food12")
	_side(w, 0).food = 0
	FH.refresh(hud, ui, w, 0)
	check((ui.b50 as Button).disabled and (ui.bs as Button).disabled, "nothing to sell: both greyed")
	var wm := _match([{"faction": "machine", "credits": 5000, "team": 0}, {"faction": "human_a", "ai": false, "credits": 5000, "team": 1}])
	FH.refresh(hud, ui, wm, 0)
	check(not (ui.box as Control).visible, "hidden for Machine")
	rb.free()
