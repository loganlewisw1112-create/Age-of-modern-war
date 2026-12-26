extends "res://tests/test_base.gd"
## G13 slice 3 screens (LIFE-01b and the HUD part of PWR-01, POP-01..05, LIFE-01a/c): the civilian page, its orders, the civil
## floor cards, the clinic tool and the shortage alerts. The real Hud on stub views (test_orders13s2 helpers).

const Orders = preload("res://tests/test_orders13s2.gd")
const Page = preload("res://presentation/hud/civil_page13.gd")
const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const U = preload("res://sim/systems/understrike11.gd")

const ON := {"network13": true, "civil13": true, "land": true}


class JumpSwitch extends Orders.StubSwitch:
	var jumps: Array = []
	func jump_to(id: int, floor_id: int) -> void:
		jumps.append([id, floor_id])


## The practice civil match, stepped once through the population step. {w, civil, other}
func _match(extra: Dictionary = {}) -> Dictionary:
	var w := make_world(ON.merged({"practice13": true, "practice13_s3": true}).merged(extra, true))
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var civil: Dictionary = w.entities[ids[1]]
	w.factions[0].stage = 10
	for k in ["credits", "ore", "timber"]:
		w.factions[0].stock[k] = 99999
	w.factions[0].credits = 99999
	w.sys_state.food12.sides[0].food = 100000
	w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
	Power13.tick(w)
	People13.tick(w)
	return {"w": w, "civil": civil, "other": w.entities[ids[0]]}


func _hud(m: Dictionary, page: String = "civil", tab: String = "residents", floor_index: int = 0, pf: int = 0) -> Object:
	var o = Orders.new()
	var hud: Object = o._hud(m.w, m.civil, page, [], floor_index, pf)
	hud.set_meta("civ13_tab", tab)
	o._redo(hud, m.civil)
	return hud


func _redo(hud: Object, m: Dictionary) -> void:
	Orders.new()._redo(hud, m.civil)


func _free(hud: Object) -> void:
	Orders.new()._free(hud)


func _btn(hud: Object, title: String) -> Dictionary:
	return Orders.new()._find(hud, title)


func _titles(hud: Object) -> Array:
	return Orders.new()._titles(hud)


## Press a button, take the order the HUD issued and give it to the sim: "" when accepted.
func _press(hud: Object, m: Dictionary, title: String) -> Dictionary:
	var rec := _btn(hud, title)
	if not check(not rec.is_empty(), "button '%s' is on the card: %s" % [title, str(_titles(hud))]):
		return {}
	check(not rec.btn.disabled, "'%s' is live: %s" % [title, rec.btn.tooltip_text])
	var mv = hud.get_meta("stub_mv")
	var n: int = mv.issued.size()
	rec.btn.pressed.emit()
	if not rec.has("cmd"):
		_redo(hud, m)
		return {}
	if not check(mv.issued.size() == n + 1, "'%s' issues one order" % title):
		return {}
	var cmd: Dictionary = mv.issued.back().duplicate(true)
	check_eq(rejected_reason(do_cmd(m.w, int(cmd.issuer), cmd)), "", "the sim accepts '%s'" % title)
	_redo(hud, m)
	return cmd


func _free_floor(m: Dictionary) -> int:
	var floors: Array = m.civil.understrike_floors
	floors.append(U._new_floor(m.w, m.civil, floors.size() + 1, "soft rock"))
	return floors.size() - 1


func _all_text(d: Dictionary) -> String:
	var out: Array = [String(d.title)]
	for side in ["left", "right"]:
		for block in d[side]:
			out.append(String(block.head))
			for row in block.rows:
				out.append(" | ".join((row as Array).map(func(c): return String(c))))
	return "\n".join(out)


func _row(d: Dictionary, first: String) -> Array:
	for side in ["left", "right"]:
		for block in d[side]:
			for row in block.rows:
				if String(row[0]) == first:
					return row
	return []


func _data(m: Dictionary, tab: String, pick: Dictionary = {}) -> Dictionary:
	return Page.data(m.w, 0, m.civil, tab, pick)


func test_the_floor_card_has_one_button_and_one_key_to_the_page() -> void:
	var m := _match()
	var hud := _hud(m, "floor")
	check(not _btn(hud, "Residents").is_empty(), "Residents button: %s" % str(_titles(hud)))
	check(_btn(hud, "Civil Floors").is_empty() == m.civil.understrike_floors[0].has("room"), "Civil Floors only on an unfitted floor")
	check_eq(hud.hotkey_clashes, [], "no key claimed twice on the floor card")
	hud._unhandled_input(Orders.new()._key(KEY_I))
	check_eq(hud.bunker.page, "civil", "key I opens the page")
	_redo(hud, m)
	hud._unhandled_input(Orders.new()._key(KEY_I))
	check_eq(hud.bunker.page, "floor", "key I goes back")
	_free(hud)
	var i := _free_floor(m)
	hud = _hud(m, "floor", "residents", i)
	_press(hud, m, "Civil Floors")
	check_eq([hud.bunker.page, Page.tab_of(hud)], ["civil", "build"], "Civil Floors opens the build tab")
	_free(hud)


func test_every_tab_builds_with_no_key_clash_and_every_greyed_button_says_why() -> void:
	var m := _match()
	var greyed := 0
	for tab in Page.TABS:
		var hud := _hud(m, "civil", String(tab[0]))
		check_eq(hud.hotkey_clashes, [], "no key claimed twice on %s: %s" % [tab[0], str(hud.hotkey_clashes)])
		check(hud._card_buttons.size() >= 8, "tabs, next bunker and back on %s" % tab[0])
		for rec in hud._card_buttons:
			if rec.btn.disabled:
				greyed += 1
				check(String(rec.btn.tooltip_text).contains("Unavailable: ") and not String(rec.btn.tooltip_text).ends_with("Unavailable: "),
					"greyed '%s' says why: %s" % [rec.btn.text, rec.btn.tooltip_text])
		_free(hud)
	check(greyed > 0, "the walk met greyed buttons: %d" % greyed)


func test_the_tab_buttons_and_keys_change_the_page() -> void:
	var m := _match()
	var hud := _hud(m)
	for tab in Page.TABS:
		hud._unhandled_input(Orders.new()._key(OS.find_keycode_from_string(String(tab[2]))))
		check_eq(Page.tab_of(hud), String(tab[0]), "key %s shows %s" % [tab[2], tab[0]])
		_redo(hud, m)
		check(_btn(hud, String(tab[1])).btn.button_pressed, "%s is marked" % tab[1])
	_press(hud, m, "Next Bunker")
	check_eq(hud.mv.under_switch.entered, [int(m.other.id)], "Next Bunker shows the other one")
	_free(hud)


func test_civil_and_job_orders_are_accepted() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var hud := _hud(m)
	var cmd := _press(hud, m, "Set Military")
	check_eq([cmd.get("type"), cmd.get("on")], ["civil13_set", false], "the order")
	check(not Gov13.civilian(w, m.civil), "no longer civilian")
	_press(hud, m, "Set Civilian")
	check(Gov13.civilian(w, m.civil), "civilian again")
	_free(hud)
	hud = _hud(m, "civil", "jobs")
	check(_btn(hud, "Auto Again").btn.disabled, "nothing to give back yet")
	var who := Page.adults(w, 0, id)
	var first := String(People13.resident(w, 0, id, int(who[0])).name)
	check(not _btn(hud, first).is_empty(), "the picked resident is named")
	_press(hud, m, first)
	var second := int(who[1])
	check_eq(int(hud.get_meta("civ13_resident")), second, "the next resident")
	var jobs := Page.job_choices(w, 0, id)
	_press(hud, m, "Job: " + Page.job_words(String(jobs[0])))
	check_eq(String(hud.get_meta("civ13_job")), String(jobs[1]), "the next job")
	cmd = _press(hud, m, "Give Job")
	check_eq([cmd.get("type"), int(cmd.get("resident_id", -1)), cmd.get("job")], ["civil13_job", second, String(jobs[1])], "the order")
	check_eq(String(People13.resident(w, 0, id, second).job), String(jobs[1]), "the resident has the job")
	check(_all_text(_data(m, "jobs", {"resident": second})).contains("set by you"), "the page says so")
	cmd = _press(hud, m, "Auto Again")
	check_eq(cmd.get("job"), "", "given back")
	check(not Life13.record(w, id).manual.has(second), "the bunker chooses again")
	_free(hud)


func test_every_policy_order_at_both_scopes_is_accepted() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var hud := _hud(m, "civil", "policies")
	var follow := _btn(hud, "Follow All")
	check(follow.btn.disabled, "no own setting yet")
	for policy in C3.POLICIES:
		var values: Array = C3.POLICIES[policy].values
		for i in range(values.size() - 1, -1, -1):
			var v := String(values[i].value)
			if Gov13.value(w, id, policy) == v:
				continue
			var title := String(Page.POLICY_TITLES["%s:%s" % [policy, v]])
			var tip := String(_btn(hud, title).btn.tooltip_text)
			check(tip.contains("Gives: " + String(values[i].gives)) and tip.contains("Costs: " + String(values[i].costs)), "gives and costs: " + tip)
			var cmd := _press(hud, m, title)
			check_eq([cmd.get("type"), cmd.get("scope"), int(cmd.get("bunker_id", -1)), cmd.get("policy"), cmd.get("value")],
				["gov13_set", "bunker", id, policy, v], "the order of " + title)
			check_eq(Gov13.value(w, id, policy), v, "in force: " + title)
	var text := _all_text(_data(m, "policies"))
	for policy in C3.POLICIES:
		for o in C3.POLICIES[policy].values:
			check(text.contains(String(o.gives)) and text.contains(String(o.costs)), "the page says what %s %s gives and costs" % [policy, o.value])
	_press(hud, m, "Follow All")
	check_eq(Gov13.value(w, id, "rations"), "normal", "the bunker's own rations setting is dropped")
	_press(hud, m, "For: This Bunker")
	var cmd := _press(hud, m, "Short Rations")
	check_eq(cmd.get("scope"), "network", "network scope")
	check_eq(Gov13.value(w, int(m.other.id), "rations"), "short", "every bunker")
	_free(hud)


func test_evacuation_orders_are_accepted_with_target_and_size() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var hud := _hud(m, "civil", "evac")
	var to := "To: " + SimWorld.Network13.bunker_name(w, int(m.other.id))
	check(not _btn(hud, to).is_empty(), "the target is named: %s" % str(_titles(hud)))
	check(_btn(hud, "Stop Moving").btn.disabled, "nothing to stop")
	_press(hud, m, "Send: All")
	check_eq(int(hud.get_meta("civ13_count")), 20, "group size")
	var cmd := _press(hud, m, "Evacuate")
	check_eq([cmd.get("type"), int(cmd.get("from", -1)), int(cmd.get("to", -1)), int(cmd.get("count", -1))],
		["evac13_start", id, int(m.other.id), 20], "the order")
	var page := Evac13.page(w, 0, id)
	check_eq(_row(_data(m, "evac"), "Still to move")[1], str(int(page.left)), "the page's count")
	check(_btn(hud, "Evacuate").btn.disabled, "one at a time")
	cmd = _press(hud, m, "Stop Moving")
	check_eq(cmd.get("type"), "evac13_stop", "stopped")
	check(Evac13.page(w, 0, id).is_empty(), "nothing running")
	_press(hud, m, "Send: 20")
	_press(hud, m, "Send: 50")
	_press(hud, m, "Send: 100")
	cmd = _press(hud, m, "Evacuate")
	check_eq(cmd.get("count"), "all", "everybody")
	_free(hud)


func test_each_civil_floor_is_ordered_from_the_build_tab() -> void:
	var titles := {"life_support": "Life Support", "water_plant": "Water Plant", "medicine_lab": "Medicine Lab",
		"hydroponics": "Hydroponics", "residential": "Homes", "commons": "Commons"}
	for type in C3.FLOORS:
		var m := _match()
		var i := _free_floor(m)
		var hud := _hud(m, "civil", "build", i)
		check_eq(hud.hotkey_clashes, [], "no clash on the build tab")
		var cmd := _press(hud, m, String(titles[type]))
		check_eq([cmd.get("type"), cmd.get("room")], ["understrike_build_room", type], "the order")
		check_eq(String(m.civil.understrike_floors[i].get("room", {}).get("type", "")), type, "built")
		check_eq(hud.bunker.page, "floor", "back to the floor to watch it")
		_free(hud)


func test_the_build_tab_says_cost_gift_power_crew_and_the_reason() -> void:
	var m := _match()
	var i := _free_floor(m)
	var floor_id := int(m.civil.understrike_floors[i].id)
	var text := _all_text(_data(m, "build", {"floor_id": floor_id, "floor": i + 1}))
	var rows := Page.build_rows(m.w, 0, m.civil, floor_id)
	check_eq(rows.size(), C3.FLOORS.size() + 1, "six floors and the clinic")
	for r in rows:
		check(text.contains(String(r.gives)) and text.contains(Page.cost_words(r.cost)), "gift and cost of %s" % r.name)
		check(int(r.power) > 0, "power need of %s" % r.name)
	check_eq(rows[1].crew, 5, "water plant crew")
	m.w.factions[0].stage = 1
	var hud := _hud(m, "civil", "build", i)
	check(_btn(hud, "Water Plant").btn.disabled, "greyed below the stage")
	var why := String(m.w.preview_command(_btn(hud, "Water Plant").cmd))
	check(why.contains("Stage 8"), "the sim's reason: " + why)
	check(_btn(hud, "Water Plant").btn.tooltip_text.contains("Unavailable: " + why), _btn(hud, "Water Plant").btn.tooltip_text)
	check(_all_text(_data(m, "build", {"floor_id": floor_id})).contains("Not here: " + why), "the page says it too")
	_free(hud)


func test_the_clinic_is_a_dig_tool() -> void:
	var m := _match()
	var i := _free_floor(m)
	var hud := _hud(m, "civil", "build", i)
	_press(hud, m, "Clinic Wing")
	check_eq(hud.bunker.page, "dig", "to Dig Plans")
	check_eq(hud.bunker.floor_view().plan_mode, {"kind": "wing", "template": "clinic"}, "the clinic is armed")
	_redo(hud, m)
	check(not _btn(hud, "Clinic").is_empty(), "Clinic on the dig card: %s" % str(_titles(hud)))
	check_eq(hud.hotkey_clashes, [], "no clash on the dig card")
	_free(hud)


func test_resident_and_supply_numbers_are_the_sims() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var pop := People13.page(w, 0, id)
	var s := Life13.services(w, 0, id)
	var d := _data(m, "residents")
	check_eq(_row(d, "Living here")[1], "%d  (%d beds)" % [pop.total, pop.capacity], "count and housing")
	check_eq(_row(d, "Health")[1], "%d of 100" % pop.health, "health")
	check_eq(_row(d, "Morale")[1], "%d of 100" % s.morale, "morale")
	for k in s.parts:
		check(not _row(d, Page.PART_WORDS[k]).is_empty(), "cause %s shown" % k)
	check_eq(_row(d, "Canteen, recreation, classroom")[1], "serves %d" % s.canteen_serves, "services")
	var p := Life13.page(w, 0, id)
	var sup := _data(m, "supplies")
	for row in p.supplies:
		var line := _row(sup, Page.SUPPLY_NAMES[row.supply])
		check_eq([line[1], line[2]], [str(int(row.made)), str(int(row.used))], "made and used of %s" % row.supply)
		check(String(line[4]).begins_with(str(int(row.reserve))), "stored of %s: %s" % [row.supply, line[4]])
		check_eq(line[5], Page._days(int(row.days_tenths)), "days left of %s" % row.supply)
	var pow := Power13.page(w, 0, id)
	check_eq(_row(sup, "1st: life support")[1], "%d of %d served" % [pow.served.life, pow.want.life], "power priority")
	var jobs := _data(m, "jobs")
	for j in pop.jobs:
		check(_all_text(jobs).contains("%s %d/%d" % [Page.job_words(j.job), j.filled, j.wanted]), "job %s" % j.job)
	for f in pop.floors:
		check(_all_text(jobs).contains("B%d" % f.floor), "floor B%d listed" % f.floor)


func test_each_civil_floor_has_its_card() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var seen: Array = []
	var floors: Array = m.civil.understrike_floors
	for i in floors.size():
		var type := Life13.floor_type(floors[i])
		if type == "":
			continue
		seen.append(type)
		var hud := _hud(m, "floor", "residents", i)
		hud.bunker.inspect(hud, w)
		var text: String = hud._insp_info.text
		check(text.begins_with("State: "), "%s card: %s" % [type, text])
		check(text.split("\n").size() <= 6, "%s card is short: %s" % [type, text])
		if C3.room_jobs(type).size() > 0:
			check(text.contains("Workers "), "%s crew: %s" % [type, text])
		var want: String = {"life_support": "Air ", "water_plant": "Water stored ", "medicine_lab": "Medicine stored ",
			"hydroponics": "Food stored ", "residential": "residents live here", "commons": "Serves "}[type]
		check(text.contains(want), "%s store: %s" % [type, text])
		_redo(hud, m)
		var rec := _btn(hud, "Switch Off")
		if check(not rec.is_empty(), "%s has Switch Off: %s" % [type, str(_titles(hud))]):
			var order: Dictionary = hud._understrike_command(rec.cmd, m.civil)
			check_eq(order.type, "understrike_toggle_utility", "the order behind Switch Off")
			check_eq(rec.btn.disabled, w.preview_command(order) != "", "%s: greyed exactly when the sim refuses" % type)
			check(not rec.btn.disabled, "%s can be switched off: %s" % [type, rec.btn.tooltip_text])
		check(not Orders.new()._starts(hud, "Clear Module").is_empty(), "%s keeps the floor orders" % type)
		check(not _btn(hud, "Residents").is_empty(), "%s: the page is one press away" % type)
		_free(hud)
	check_eq(seen.size(), C3.FLOORS.size(), "all six civil floors: %s" % str(seen))
	# a missing worker is named
	var people: Dictionary = w.sys_state.people13[int(m.civil.id)]
	for k in people.cohorts.keys():
		if String(k) == "adult:grower":
			people.cohorts.erase(k)
	for f in floors:
		if Life13.floor_type(f) == "hydroponics":
			check("\n".join(Page.floor_lines(w, m.civil, f)).contains("Missing: Grower"), "\n".join(Page.floor_lines(w, m.civil, f)))
	var clinic := "\n".join(Page.wing_lines(w, m.civil, floors[0]))
	check(clinic.begins_with("Clinic: ") and clinic.contains("medics "), "the clinic's line: " + clinic)


func test_the_stock_page_has_nine_goods_and_a_medicine_keep_that_works() -> void:
	var m := _match()
	var w: SimWorld = m.w
	m.civil.understrike_floors[0].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	var hud := _hud(m, "stock")
	check_eq(hud.hotkey_clashes, [], "no key clash on the stock page")
	check(not Orders.new()._starts(hud, "Water ").is_empty() and not Orders.new()._starts(hud, "Medicine ").is_empty(), str(_titles(hud)))
	hud._unhandled_input(Orders.new()._key(KEY_O))
	check_eq(String(hud.get_meta("stock13_key", "")), "medicine", "key O")
	_redo(hud, m)
	var cmd := _press(hud, m, "Keep +10")
	check_eq([cmd.get("key"), int(cmd.get("amount", 0))], ["medicine", 10], "a medicine keep level the sim takes")
	hud._unhandled_input(Orders.new()._key(KEY_I))
	check_eq(String(hud.get_meta("stock13_key", "")), "water", "key I picks water on the stock page")
	_redo(hud, m)
	cmd = _press(hud, m, "Keep +100")
	check_eq([cmd.get("key"), int(cmd.get("amount", 0))], ["water", 100], "water keep")
	_free(hud)


func test_the_civilian_block_code_has_words() -> void:
	var m := _match()
	var hud := _hud(m)
	check_eq(hud._status_text("CIVILIAN"), "civilian bunker: no military training here", "the label")
	_free(hud)


func _supply_event(m: Dictionary, cause: String, cleared: bool = false) -> Dictionary:
	var ev := {"type": "supply13", "owner": 0, "building_id": int(m.civil.id), "bunker_id": int(m.civil.id), "cause": cause,
		"supplies": ["water"], "cleared": cleared, "name": "Bunker 2"}
	ev.merge(Supply13.line(cause, ["water"]))
	return ev


func _lines(hud: Object) -> Array:
	return hud._alerts.filter(func(a): return String(a.get("key", "")).begins_with("supply13:")).map(func(a): return String(a.text))


func test_one_alert_line_per_cause_with_what_why_and_next() -> void:
	var m := _match()
	var hud := _hud(m, "floor")
	hud._alerts = []
	var ev := _supply_event(m, "no_power")
	hud._on_events([ev])
	hud._on_events([ev])
	check_eq(_lines(hud).size(), 1, "one line however often it is said: %s" % str(_lines(hud)))
	var text := String(_lines(hud)[0])
	check(text.contains(ev.what) and text.contains(ev.why) and text.contains("Next: " + ev.next_step) and text.contains("Bunker 2"), text)
	hud._on_events([_supply_event(m, "no_input")])
	check_eq(_lines(hud).size(), 2, "a second cause, a second line")
	hud._on_events([_supply_event(m, "no_power", true)])
	check_eq(_lines(hud).size(), 1, "the cleared cause's line goes")
	var theirs := _supply_event(m, "crowded")
	theirs.owner = 1
	hud._on_events([theirs])
	check_eq(_lines(hud).size(), 1, "another side's shortage is not shown")
	_free(hud)


func test_a_click_on_a_shortage_line_leads_to_the_floor_or_page() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var key := func(cause): return "supply13:%d:%s" % [id, cause]
	check_eq(Page.target(w, 0, key.call("evac_cut")).tab, "evac", "evacuation")
	check_eq(Page.target(w, 0, key.call("no_input")).tab, "supplies", "feedstock")
	check_eq(Page.target(w, 0, key.call("crowded")).tab, "build", "homes")
	check_eq(Page.target(w, 1, key.call("crowded")), {}, "nothing for another side")
	var floor: Dictionary = {}
	for f in m.civil.understrike_floors:
		if Life13.floor_type(f) == "water_plant":
			floor = f
	floor.room.cut13 = true
	check_eq(Page.target(w, 0, key.call("no_power")).floor_id, int(floor.id), "the floor without power")
	var lab: Dictionary = {}
	for f in m.civil.understrike_floors:
		if Life13.floor_type(f) == "medicine_lab":
			lab = f
	lab.room.cut13 = true
	w.sys_state.supply13 = {"open": {id: {"no_power": {"supplies": ["medicine"], "owner": 0, "quiet": 0}}}, "cut": {}}
	check_eq(Page.target(w, 0, key.call("no_power")).floor_id, int(lab.id), "the floor that makes what is short comes first")
	w.sys_state.erase("supply13")
	lab.room.erase("cut13")
	var hud := _hud(m, "floor")
	var sw := JumpSwitch.new()
	sw.floor_view = hud.mv.under_switch.floor_view
	hud.mv.under_switch = sw
	hud._alerts = []
	hud._on_events([_supply_event(m, "no_power")])
	hud._update_alerts()
	var label: Label = null
	for l in hud._alert_box.get_children():
		if l is Label and String(l.get_meta("civ13_key", "")) == key.call("no_power"):
			label = l
	if not check(label != null and label.mouse_filter == Control.MOUSE_FILTER_STOP, "the line takes the mouse"):
		_free(hud)
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	label.gui_input.emit(click)
	check_eq(sw.jumps, [[id, int(floor.id)]], "to the floor")
	hud._alerts = [{"text": "plain line", "color": hud.HT.RED, "born": Time.get_ticks_msec() / 1000.0, "key": ""}]
	hud._update_alerts()
	check_eq(label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a plain line lets the mouse through")
	Page.follow(hud, key.call("evac_cut"))
	check_eq([hud.bunker.page, Page.tab_of(hud), sw.entered], ["civil", "evac", [id]], "to the page")
	_free(hud)


func test_an_evacuation_that_ends_is_said_once() -> void:
	var m := _match()
	var hud := _hud(m, "floor")
	hud._alerts = []
	var ev := {"type": "Evac13", "owner": 0, "building_id": int(m.civil.id), "to_bunker": int(m.other.id), "moved": 12, "state": "done"}
	hud._on_events([ev])
	hud._on_events([ev])
	check_eq(hud._alerts.map(func(a): return String(a.text)), ["Evacuation done: 12 residents moved to %s." % SimWorld.Network13.bunker_name(m.w, int(m.other.id))], "one line")
	_free(hud)


func test_other_sides_and_g13_off_see_none_of_it() -> void:
	var m := _match()
	var hud := _hud(m, "floor", "residents", 0, 1)
	check(_btn(hud, "Residents").is_empty() and _btn(hud, "Civil Floors").is_empty(), "no button for side 1")
	hud.bunker.page = "civil"
	_redo(hud, m)
	check_eq(hud.bunker.page, "floor", "no page for side 1")
	_free(hud)
	for f in m.civil.understrike_floors:
		check_eq(Page.floor_lines(m.w, m.civil, f).is_empty(), Life13.floor_type(f) == "", "the owner's lines")
	m.w.factions[0].faction_def = "human_b"
	for f in m.civil.understrike_floors:
		check_eq(Page.floor_lines(m.w, m.civil, f) + Page.wing_lines(m.w, m.civil, f), [], "not Human A: no lines")
	check(not Page.plays(m.w, 0, m.civil), "not Human A: no page")
	m.w.factions[0].faction_def = "human_a"
	var off := _match({"civil13": false, "practice13_s3": false})
	hud = _hud(off, "floor")
	check(_btn(hud, "Residents").is_empty() and _btn(hud, "Civil Floors").is_empty(), "civil13 off: no button")
	hud.bunker.set_page(hud, "dig")
	_redo(hud, off)
	check(_btn(hud, "Clinic").is_empty(), "civil13 off: no clinic")
	Page.sync(hud)
	check(Page.panel(hud) == null, "civil13 off: no panel")
	_free(hud)


func test_the_screens_never_write_sim_state() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var before := var_to_str([w.sys_state, w.entities, w.factions])
	for tab in Page.TABS:
		var hud := _hud(m, "civil", String(tab[0]))
		Page.sync(hud)
		for i in (m.civil.understrike_floors as Array).size():
			hud.bunker.floor_view().floor_index = i
			hud.bunker.inspect(hud, w)
		Page.target(w, 0, "supply13:%d:no_power" % int(m.civil.id))
		_free(hud)
	check(var_to_str([w.sys_state, w.entities, w.factions]) == before, "drawing every screen changed nothing in the sim")


func test_the_page_is_a_side_column_and_its_buttons_fit() -> void:
	var m := _match()
	var i := _free_floor(m)
	for tab in Page.TABS:
		var hud := _hud(m, "civil", String(tab[0]), i)
		hud.layer.root.size = Vector2(1600, 900)   # the canvas at 1280x720 and 1920x1080
		Page.sync(hud)
		var p := Page.panel(hud)
		if check(p != null and p.visible, "panel on %s" % tab[0]):
			var body: Control = p.get_node("Scroll/Body")
			var need: Vector2 = body.get_combined_minimum_size()
			check(need.x <= 500.0, "%s is a narrow column (headless font): %s" % [tab[0], str(need)])
			check(p.position.x >= 1600.0 * 0.66 and p.position.x + p.size.x <= 1600.0, "%s: the floor stays in view beside it: %s %s" % [tab[0], str(p.position), str(p.size)])
			check(p.position.y >= hud.TOP_H and p.position.y + p.size.y <= 900.0 - hud.BOTTOM_H, "%s stays between the bar and the card" % tab[0])
			check(body.get_node("Columns").get_child_count() == 2, "what matters on top, details under it")
			for l in body.find_children("*", "Label", true, false):
				check(l.get_theme_font_size("font_size") >= 14, "%s: no small text (%s)" % [tab[0], l.text])
		for rec in hud._card_buttons:
			var font: Font = rec.btn.get_theme_font("font")
			for line in String(rec.btn.text).split("\n"):
				var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				check(wide <= 118.0, "'%s' on %s fits a button (%d px)" % [line, tab[0], int(wide)])
		hud.bunker.page = "floor"
		Page.sync(hud)
		check(Page.panel(hud) == null or not Page.panel(hud).visible, "hidden off the page")
		_free(hud)


func test_every_number_that_can_be_misread_says_why() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var s := Life13.services(w, 0, id)
	var target := Page.morale_target(s.parts)
	var sum := 0
	for k in s.parts:
		sum += int(s.parts[k])
	check_eq(target, clampi(sum, 0, 100), "morale heads for the sum of its causes")
	check(target > int(s.morale), "the practice bunker is still climbing: %d of %d" % [s.morale, target])
	var text := _all_text(_data(m, "residents"))
	check(text.contains("Rising to %d, the sum of its causes (2 per 10 s)." % target), text)
	check(Page.morale_words(80, 40).begins_with("Falling to 40"), "down")
	check(Page.morale_words(60, 60).begins_with("Morale is steady"), "steady")
	var food := _row(_data(m, "residents"), "Food")
	check(String(food[1]).begins_with(str(int(Life13.page(w, 0, id).supplies.filter(func(r): return r.supply == "food")[0].reserve))) and String(food[1]).contains("99+ days") and String(food[1]).contains("whole side"), "the side's one store: %s" % str(food))
	check(_all_text(_data(m, "supplies")).contains(Page.FOOD_NOTE), "the supplies page says it too")
	check_eq(Page.job_words("qc_analyst"), "QC Analyst", "the job's name")
	check(_all_text(_data(m, "residents")).contains("Nothing is short."), "first thing on the page")
	w.sys_state.supply13 = {"open": {id: {"no_power": {"supplies": ["water"], "owner": 0, "quiet": 0}}}, "cut": {}}
	var d := _data(m, "residents")
	var line := Supply13.line("no_power", ["water"])
	check_eq(d.left[0].head, "What is short", "shortages come first")
	check(String(d.left[0].rows[0][0]).contains(line.what) and String(d.left[0].rows[1][0]) == "Next: " + line.next_step, str(d.left[0].rows))


func test_switch_off_and_on_through_the_button() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var i := -1
	for k in (m.civil.understrike_floors as Array).size():
		if Life13.floor_type(m.civil.understrike_floors[k]) == "water_plant":
			i = k
	var floor: Dictionary = m.civil.understrike_floors[i]
	var hud := _hud(m, "floor", "residents", i)
	var rec := _btn(hud, "Switch Off")
	var order: Dictionary = hud._understrike_command(rec.cmd, m.civil)
	check_eq(rejected_reason(do_cmd(w, 0, order)), "", "accepted")
	check(not bool(floor.room.enabled), "off")
	check("\n".join(Page.floor_lines(w, m.civil, floor)).contains("State: switched off"), "the card says off")
	check(not "\n".join(Page.floor_lines(w, m.civil, floor)).contains("Missing:"), "a floor that is off misses nobody")
	_redo(hud, m)
	rec = _btn(hud, "Switch On")
	if check(not rec.is_empty() and not rec.btn.disabled, "Switch On: %s" % str(_titles(hud))):
		check_eq(rejected_reason(do_cmd(w, 0, hud._understrike_command(rec.cmd, m.civil))), "", "accepted")
		check(bool(floor.room.enabled), "on again")
	check_eq(String(Page.CAUSE_SHORT.off), "floor switched off", "the cause has words")
	_free(hud)


func test_an_updated_alert_rewrites_the_open_line() -> void:
	var m := _match()
	var hud := _hud(m, "floor")
	hud._alerts = []
	hud._on_events([_supply_event(m, "no_power")])
	var ev := _supply_event(m, "no_power")
	ev.merge(Supply13.line("no_power", ["water", "medicine"]), true)
	ev.update = true
	hud._on_events([ev])
	check_eq(_lines(hud).size(), 1, "still one line: %s" % str(_lines(hud)))
	check(String(_lines(hud)[0]).contains(ev.what), "with every good: " + str(_lines(hud)))
	_free(hud)


func test_a_click_opens_the_floor_of_the_good_that_is_short() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var lab := -1
	for f in m.civil.understrike_floors:
		if Life13.floor_type(f) == "medicine_lab":
			lab = int(f.id)
	for cause in ["no_input", "store_full", "off"]:
		w.sys_state.supply13 = {"open": {id: {cause: {"supplies": ["medicine"], "owner": 0, "quiet": 0}}}, "cut": {}}
		check_eq(int(Page.target(w, 0, "supply13:%d:%s" % [id, cause]).floor_id), lab, "%s: the medicine floor" % cause)


class DrawnView extends Orders.StubFloorView:
	var drawn: Array = []
	var hover_id := -1
	var attack_armed := false
	func residents_drawn() -> Array:
		return drawn


func test_a_click_on_a_resident_opens_a_read_only_card() -> void:
	var m := _match()
	var w: SimWorld = m.w
	var id := int(m.civil.id)
	var at := -1
	var seen: Array = []
	for k in (m.civil.understrike_floors as Array).size():
		seen = \
			preload("res://sim/systems/day13.gd").floor_view(w, 0, id, int(m.civil.understrike_floors[k].id)).residents
		if seen.size() >= 2:
			at = k
			break
	if not check(at >= 0, "residents on a floor"):
		return
	var hud := _hud(m, "floor", "residents", at)
	var view := DrawnView.new()
	var old = hud.mv.under_switch.floor_view
	view.e = m.civil
	view.floor_index = at
	view.w = w
	hud.mv.under_switch.floor_view = view
	var a := int(seen[0].id)
	var b := int(seen[1].id)
	view.drawn = [{"id": a, "rect": Rect2(100, 100, 20, 40)}, {"id": b, "rect": Rect2(110, 100, 20, 40)}]
	check_eq(Page.pick_resident(view.drawn, Vector2(105, 110)), a, "under the point")
	check_eq(Page.pick_resident(view.drawn, Vector2(115, 110)), b, "the one in front")
	check_eq(Page.pick_resident(view.drawn, Vector2(400, 110)), -1, "nobody")
	var before := var_to_str([w.sys_state, w.entities, w.factions])
	check(not Page.click(hud, Vector2(400, 110)), "a click on the floor is the view's")
	view.hover_id = 5
	check(not Page.click(hud, Vector2(105, 110)), "a unit under the mouse wins")
	view.hover_id = -1
	check(Page.click(hud, Vector2(105, 110)), "the click is the card's")
	hud.bunker.inspect(hud, w)
	var r := People13.resident(w, 0, id, a)
	var text: String = hud._insp_info.text
	check_eq(hud._insp_name.text, r.name, "name")
	check(text.contains("Home: B%d" % int(r.floor)) and text.contains(Page.job_words(r.job)), text)
	check(text.contains("Health: %d of 100" % People13.page(w, 0, id).health) and text.contains("Now: "), text)
	check(var_to_str([w.sys_state, w.entities, w.factions]) == before, "read only")
	check(not Page.click(hud, Vector2(400, 110)), "a click elsewhere")
	hud.bunker.inspect(hud, w)
	check(hud._insp_name.text != r.name and hud._insp_info.text.begins_with("State: ") == (Life13.floor_type(m.civil.understrike_floors[at]) != ""),
		"closes the card: " + hud._insp_info.text)
	check_eq(Page.resident_card(w, 1, m.civil, int(m.civil.understrike_floors[at].id), a), {}, "nothing for another side")
	hud.mv.under_switch.floor_view = old
	_free(hud)


func test_the_civil_icons_are_their_own_and_32_px() -> void:
	var cat = load("res://presentation/art/art_catalog.gd")
	var ids: Array = Page.ICONS.values() + Page.GOOD_ICONS.values()
	check_eq(ids.size(), 9, "nine icons")
	for i in ids:
		check(String(i).begins_with("civ_"), "not a borrowed icon: %s" % i)
		var t: Texture2D = cat.icon(String(i))
		check(t != null and t.get_size() == Vector2(32, 32) and t != cat._ph(), "%s is drawn" % i)


func test_a_reason_only_one_floor_has_stands_under_that_floor() -> void:
	var m := _match()
	var i := _free_floor(m)
	var floor_id := int(m.civil.understrike_floors[i].id)
	m.w.factions[0].credits = 1050   # only the medicine lab costs more
	m.w.factions[0].stock.credits = 1050
	var rows := Page.build_rows(m.w, 0, m.civil, floor_id)
	var short: Array = rows.filter(func(r): return String(r.why) != "")
	if not check_eq(short.map(func(r): return r.type), ["medicine_lab"], "one floor is out of reach"):
		return
	var lines: Array = _data(m, "build", {"floor_id": floor_id}).left[0].rows.map(func(r): return String(r[0]))
	var at := lines.find("%s: %s" % [short[0].name, short[0].gives])
	check_eq(lines.find("Not here: " + String(short[0].why)), at + 2, "under its own name and cost: %s" % str(lines))
