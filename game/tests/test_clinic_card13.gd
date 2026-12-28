extends "res://tests/test_base.gd"
## G13 slice 3 B-355 / B-356: the clinic's card says what is true in every state, a click on the floor screen picks the clinic, and its card
## gives its orders (switch off and on, clear, repair), each with a reason when refused.

const HudTests = preload("res://tests/test_hud13s3.gd")
const Orders = preload("res://tests/test_orders13s2.gd")
const Page = preload("res://presentation/hud/civil_page13.gd")
const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")


class PickView extends Orders.StubFloorView:
	var picked_work := -1


## The practice civil match (its B1 has a finished clinic wing). {w, civil, floor, work}
func _match() -> Dictionary:
	var m: Dictionary = HudTests.new()._match()
	m.floor = m.civil.understrike_floors[0]
	m.work = (m.floor.works as Array).filter(func(k): return String(k.get("template", "")) == "clinic")[0]
	_medics(m, 2)
	_medicine(m, 6)
	return m


func _medics(m: Dictionary, n: int) -> void:
	var a: Array = []
	a.resize(n)
	a.fill(1)
	People13.record(m.w, int(m.civil.id)).cohorts[Xeno.cohort("adult", "medic")] = a


func _medicine(m: Dictionary, n: int) -> void:
	Life13._put_stock(m.w, m.civil, "medicine", n - Life13.level(m.w, m.civil, "medicine"))


func _line(m: Dictionary) -> String:
	var out: Array = Page.wing_lines(m.w, m.civil, m.floor)
	return String(out[0]) if not out.is_empty() else ""


func _says(m: Dictionary, want: String, what: String) -> void:
	check_eq(_line(m), "Clinic: " + want, what)
	var lines: Array = Page.clinic_lines(m.w, m.civil, m.floor, m.work)
	check_eq(String(lines[0]), "Clinic: " + want, what + " (its own card)")


func test_the_card_says_what_is_true_in_every_state() -> void:
	var m := _match()
	_says(m, "working  ·  medics 2 of 2", "working")
	check("Patients in treatment recover twice as fast." in Page.clinic_lines(m.w, m.civil, m.floor, m.work), "a working clinic says what it does")
	_medicine(m, 0)
	_says(m, "working, no medicine  ·  medics 2 of 2", "an empty store is said")
	check("No new patient can be treated until medicine comes in." in Page.clinic_lines(m.w, m.civil, m.floor, m.work), "and what follows from it")
	_medicine(m, 6)
	m.work.enabled = false
	_says(m, "switched off  ·  medics 2 of 2 standing by", "off: the medics exist")
	check("This clinic is not helping anyone now." in Page.clinic_lines(m.w, m.civil, m.floor, m.work), "off: it helps no one")
	m.work.erase("enabled")
	m.floor.raid = {"strength": 1}
	_says(m, "damaged  ·  medics 2 of 2 standing by", "damaged")
	m.floor.erase("raid")
	m.work.cut13 = true
	_says(m, "no power  ·  medics 2 of 2 standing by", "no power")
	m.work.erase("cut13")
	_medics(m, 1)
	_says(m, "short of medics  ·  medics 1 of 2  ·  missing Medic", "one medic short")
	m.work.enabled = false
	_says(m, "switched off  ·  medics 1 of 2 standing by  ·  missing Medic", "off and short")
	m.work.erase("enabled")
	_medics(m, 0)
	_says(m, "no medics  ·  medics 0 of 2  ·  missing Medic x2", "no medics")
	m.work.cut13 = true
	_says(m, "no power  ·  medics 0 of 2  ·  missing Medic x2", "no power and no medics")


func test_a_floor_being_restored_names_no_missing_medic() -> void:
	var m := _match()
	m.floor.repair_ticks = 100
	People13.tick(m.w)
	_says(m, "damaged  ·  medics stood down", "the sim moved them to other work")


func test_the_residents_page_says_it_too() -> void:
	var m := _match()
	_medicine(m, 0)
	var d: Dictionary = Page.data(m.w, 0, m.civil, "jobs", {})
	check(HudTests.new()._all_text(d).contains("working, no medicine"), "the floors table of the Jobs tab")


func _view(m: Dictionary) -> Node2D:
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": m.w}
	v.entrance_id = int(m.civil.id)
	v.floor_index = 0
	v.content_rect = Rect2(0, 60, 1500, 640)
	v._update_dig()
	return v


func _click(v: Node2D, cell: Vector2) -> void:
	var at: Vector2 = v.to_screen(cell)
	v._drag_from = at
	v._finish_select(at, false)


func test_a_click_on_the_clinic_picks_it() -> void:
	var m := _match()
	var v := _view(m)
	var r: Rect2i = Works.rect_of(m.work)
	_click(v, Vector2(r.position) + Vector2(0.5, 0.5))
	check_eq(v.picked_work, int(m.work.id), "its first tile")
	_click(v, Vector2(r.end) - Vector2(0.5, 0.5))
	check_eq(v.picked_work, int(m.work.id), "its last tile")
	_click(v, Vector2(r.end) + Vector2(0.5, 0.5))
	check_eq(v.picked_work, -1, "a click beside it puts it away")
	v.free()


## The real HUD on a stub view with the clinic picked.
func _hud(m: Dictionary) -> Object:
	var hud: Object = Orders.new()._hud(m.w, m.civil, "floor", [], 0, 0)
	var fv := PickView.new()
	fv.e = m.civil
	fv.w = m.w
	fv.picked_work = int(m.work.id)
	hud.bunker.switch.floor_view = fv
	_redo(hud, m)
	return hud


func _redo(hud: Object, m: Dictionary) -> void:
	Orders.new()._redo(hud, m.civil)
	hud.bunker.inspect(hud, m.w)


func _btn(hud: Object, title: String) -> Dictionary:
	return Orders.new()._find(hud, title)


func _press(hud: Object, m: Dictionary, title: String) -> void:
	var rec := _btn(hud, title)
	if not check(not rec.is_empty(), "button '%s' is on the card: %s" % [title, str(Orders.new()._titles(hud))]):
		return
	check(not rec.btn.disabled, "'%s' is live: %s" % [title, rec.btn.tooltip_text])
	var mv = hud.get_meta("stub_mv")
	var n: int = mv.issued.size()
	rec.btn.pressed.emit()
	if not check(mv.issued.size() == n + 1, "'%s' issues one order" % title):
		return
	var cmd: Dictionary = mv.issued.back().duplicate(true)
	check_eq(rejected_reason(do_cmd(m.w, int(cmd.issuer), cmd)), "", "the sim accepts '%s'" % title)
	_redo(hud, m)


## The reason a button gives for refusing, "" when it would act.
func _why(hud: Object, m: Dictionary, title: String) -> String:
	var rec := _btn(hud, title)
	if not check(not rec.is_empty(), "button '%s' is on the card" % title):
		return ""
	if rec.has("why"):
		return String(rec.why)
	return String(m.w.preview_command(rec.cmd))


func test_the_picked_clinic_has_its_own_card() -> void:
	var m := _match()
	var hud := _hud(m)
	check_eq(hud._insp_name.text, "B1  ·  Clinic", "the inspector names it")
	check(hud._insp_info.text.begins_with("Clinic: working  ·  medics 2 of 2\nSick in this bunker"), hud._insp_info.text)
	for title in ["Switch Off", "Clear Clinic", "Repair", "Residents"]:
		check(not _btn(hud, title).is_empty(), "%s on the card: %s" % [title, str(Orders.new()._titles(hud))])
	check(_btn(hud, "Dig Plans").is_empty(), "the floor's orders are not on the clinic's card")
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	Orders.new()._free(hud)


func test_switch_off_and_on() -> void:
	var m := _match()
	var hud := _hud(m)
	var loads := func(): return Power13.consumers(m.civil).filter(func(c): return c.type == "clinic wing").size()
	check_eq(loads.call(), 1, "a clinic that is on draws power")
	_press(hud, m, "Switch Off")
	check_eq(bool(m.work.get("enabled", true)), false, "off")
	check_eq(loads.call(), 0, "a clinic that is off draws none")
	People13.tick(m.w)   # the residents' own step must not turn them into missing medics
	_says(m, "switched off  ·  medics 2 of 2 standing by", "off, a population step later")
	check(hud._insp_info.text.begins_with("Clinic: switched off"), hud._insp_info.text)
	_press(hud, m, "Switch On")
	check_eq([bool(m.work.enabled), loads.call()], [true, 1], "on again")
	Orders.new()._free(hud)


func test_repair_says_why_or_secures_the_floor() -> void:
	var m := _match()
	var hud := _hud(m)
	check_eq(_why(hud, m, "Repair"), "The clinic is not damaged.", "nothing to repair")
	m.floor.repair_ticks = 100
	_redo(hud, m)
	check_eq(_why(hud, m, "Repair"), "Crews are already restoring this floor: %d s left." % ceili(100 * SimWorld.DT), "crews at it")
	m.floor.erase("repair_ticks")
	m.floor.raid = {"strength": 1}
	_redo(hud, m)
	var rec := _btn(hud, "Repair")
	check_eq(String(rec.get("cmd", {}).get("type", "")), "understrike_secure_sector", "a raided floor: retake it")
	check_eq(_why(hud, m, "Repair"), "Station infantry on this floor first.", "the sim's own reason")
	Orders.new()._free(hud)


func test_clear_and_the_refusals() -> void:
	var m := _match()
	var cmd := {"type": "understrike_toggle_utility", "building_id": int(m.civil.id), "floor_id": int(m.floor.id), "work_id": int(m.work.id), "issuer": 0}
	check_eq(m.w.preview_command(cmd.merged({"work_id": 999999}, true)), "Select a clinic.", "no such wing")
	m.work.state = "fitting"
	check_eq(m.w.preview_command(cmd), "The clinic is not finished.", "not finished")
	m.work.state = "done"
	var hud := _hud(m)
	_press(hud, m, "Clear Clinic")
	check(not (m.floor.works as Array).has(m.work), "the wing is filled in")
	check(_btn(hud, "Clear Clinic").is_empty(), "the floor's own card is back")
	Orders.new()._free(hud)
