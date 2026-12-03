extends "res://tests/test_base.gd"
## G12 slice 8: after-action report (sim/systems/aar12.gd) and its place on the end screen.

const A = preload("res://sim/systems/aar12.gd")
const O = preload("res://sim/systems/ops12.gd")
const S12 = preload("res://sim/systems/soldiers12.gd")
const EndScreen = preload("res://presentation/menu/end_screen.gd")
const T := 20


func _titles(r: Dictionary) -> Array:
	var out := []
	for s in r.sections:
		out.append(String(s.title))
	return out


func test_plain_match_gets_a_short_report_and_is_not_changed() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	var twin := SimWorld.new_match(SimWorld.default_config())
	for i in 100:
		w.step()
		twin.step()
		if i % 10 == 0:
			A.report(w, 0)
	var r := A.report(w, 0)
	check_eq(_titles(r), ["FORCES"], "only the totals in a plain match")
	check_eq(String(r.clock), "0:05", "match time as minutes and seconds")
	check_eq(w.state_hash(), twin.state_hash(), "reading the report changes nothing")
	check(A.report(w, 99).sections.is_empty(), "no report for a side that is not in the match")
	check(A.text(w, 0).contains("FORCES"), "the text form has the section")


func test_report_has_roll_fallen_missions_training_conditions() -> void:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	c.careers = true
	c.ops = true
	c.depth = true
	c.env = {"season": "winter"}
	var w := SimWorld.new_match(c)
	var hq: Dictionary = w.buildings_of(0)[0]
	var at := (hq.pos as Vector2) + Vector2(10, 10)
	var a := w.spawn_unit("rifleman", 0, at)
	var b := w.spawn_unit("rifleman", 0, at + Vector2(1, 0))
	# a kill for a, by the same events the sim emits
	var foe := w.spawn_unit("rifleman", 1, at + Vector2(3, 0))
	w.step()
	w.emit("Damage", {"shooter": a, "target": foe, "amount": 999.0, "weapon": "test"})
	w.entities.erase(foe)
	S12.on_tick(w)
	check_eq(S12.kills(w, a), 1, "the kill is on the soldier's record")
	w.submit({"type": "ops12_start", "issuer": 0, "unit_ids": [a, b], "kind": "recon", "target": [int(at.x) + 6, int(at.y)]})
	for i in 60 * T:
		w.step()
		if not O.record(w, 0).is_empty():
			break
	var r := A.report(w, 0)
	var t := _titles(r)
	for want in ["FORCES", "SOLDIER ROLL", "SPECIAL OPERATIONS", "TRAINING", "CONDITIONS"]:
		check(t.has(want), "section %s is in the report" % want)
	var txt := A.text(w, 0)
	check(txt.contains("1 kill") and not txt.contains("1 kills"), "one kill reads as one kill")
	check(txt.contains("Reconnaissance 1, done"), "the finished mission is listed: %s" % txt.replace("\n", " | "))
	check(txt.contains("2 of 2 came back"), "with how many came back")
	check(txt.contains("Winter"), "the season is named")


func test_end_screen_shows_the_report() -> void:
	var rep := {"clock": "3:20", "sections": [{"title": "FORCES", "lines": ["x"]}, {"title": "SOLDIER ROLL", "lines": ["Sgt. Vale: 4 kills"]}]}
	var e = EndScreen.new()
	e.setup({"won": true, "clock": "3:20", "report": rep})
	var box = e.find_child("ReportBox", true, false)
	check(box != null, "the report box is on the screen")
	var found := false
	if box != null:
		for ch in box.get_children():
			if ch is Label and String(ch.text) == "Sgt. Vale: 4 kills":
				found = true
	check(found, "a soldier roll line is shown")
	e.free()
	var p = EndScreen.new()
	p.setup({"won": false, "clock": "1:00", "report": {"clock": "1:00", "sections": [{"title": "FORCES", "lines": ["x"]}]}})
	check(p.find_child("ReportBox", true, false) == null, "a report with only the totals adds nothing to the screen")
	p.free()
	var q = EndScreen.new()
	q.setup({"won": false, "clock": "1:00"})
	check(q.find_child("ReportBox", true, false) == null, "the old call without a report still works")
	q.free()
