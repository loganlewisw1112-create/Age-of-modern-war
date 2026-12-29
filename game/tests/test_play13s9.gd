extends "res://tests/hud13s4_base.gd"
## G13 slice 9 PLAY-09: docs/g13/SLICE9_PLAY.md walked step by step on the match that PLAY_G13_S9.bat opens, with the real HUD: every order goes in by the button the guide
## names, in turn by its key (a real key event) and by a click on it. What the guide says must happen is looked for in the match, not in the orders.

const F = preload("res://tests/test_fct13s9.gd")
const Page = preload("res://presentation/hud/maglev_page13.gd")
const GridPage = preload("res://presentation/hud/grid_page13.gd")
const Practice = preload("res://sim/systems/practice13_s9.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const GUIDE := "res://docs/g13/SLICE9_PLAY.md"

var Mag: GDScript = Network13.Maglev13
var w: SimWorld = null
var hud = null
var presses := 0
var seen: Array = []       # every event of the slice so far


func _bat() -> String:
	return FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../PLAY_G13_S9.bat"))


# ---------------------------------------------------------------- hands and eyes
## The bunker screen on the bottom floor of this bunker, then Shift+V.
func _maglev(which: String) -> void:
	var e := F.b(w, which)
	hud.bunker.switch.floor_view.e = e
	hud.bunker.switch.floor_view.floor_index = e.understrike_floors.size() - 1
	hud.bunker.set_page(hud, "floor")
	_redo(hud, e)
	_press_key("SHIFT+V")


func _press_key(key: String) -> void:
	var k := InputEventKey.new()
	k.shift_pressed = key.begins_with("SHIFT+")
	k.keycode = OS.find_keycode_from_string(key.trim_prefix("SHIFT+").to_pascal_case())
	k.pressed = true
	hud._unhandled_input(k)


## Presses the buttons with these words one after the other: in turn by key and by click.
func _go(titles: Array) -> bool:
	for title in titles:
		_redo(hud, hud.bunker.switch.floor_view.e)
		var btn := _real(hud, String(title))
		if not check(btn != null, "a button \"%s\" (there are: %s)" % [title, hud._card_buttons.map(func(r): return String(r.btn.text).get_slice("\n", 0))]):
			return false
		if not check(not btn.disabled, "\"%s\" can be pressed: %s" % [title, btn.tooltip_text.left(200)]):
			return false
		var key := ""
		for k in hud._hotkeys:
			if hud._hotkeys[k] == btn:
				key = String(k)
		presses += 1
		if presses % 2 == 0 and key.length() == 1 and key >= "A" and key <= "Z":
			_press_key(key)
		else:
			btn.pressed.emit()
	return true


## The order the last press gave was taken.
func _taken(what: String) -> void:
	_step(1)
	check_eq(F.of(w.events, "CommandRejected"), [], "%s: the order is taken" % what)


func _step(n: int) -> void:
	for i in n:
		w.step()
		for ev in w.events:
			if F.EVENTS.any(func(p): return String(ev.type).begins_with(p)):
				seen.append(ev.merged({"tick": w.tick}, true))
		if w.tick % 100 == 0:
			_check_books(w)


func _wait(what: String, n: int, done: Callable) -> void:
	var from := w.tick
	while w.tick < from + n and not done.call():
		_step(1)
	if check(done.call(), "%s within %d ticks" % [what, n]):
		print("  %s: after %d s (tick %d)" % [what, (w.tick - from) / 20, w.tick])


func _ready(title: String) -> bool:
	_redo(hud, hud.bunker.switch.floor_view.e)
	var btn := _real(hud, title)
	return btn != null and not btn.disabled


func _text() -> String:
	_redo(hud, hud.bunker.switch.floor_view.e)
	return str(Page.now(hud, w, Page.state_of(hud)))


func _at(e: Dictionary, unit: int) -> bool:
	return e.understrike_floors.any(func(f): return f.get("vehicles", []).any(func(u): return int(u.id) == unit)) or e.get("understrike_infantry", []).any(func(u): return int(u.id) == unit)


func _stock(which: String, key: String) -> int:
	return Stock13.stock_of(w, F.b(w, which), key)


# ---------------------------------------------------------------- the launcher and the guide
func test_the_launcher_opens_this_match() -> void:
	var bat := _bat()
	if not check(bat != "", "PLAY_G13_S9.bat stands beside the game folder"):
		return
	for part in ["--autostart ", "--autostart-factions=human_a,machine", "--autostart-stages=10,10", "--autostart-map=" + F.MAP, "--autostart-victory=endless", "docs\\g13\\SLICE9_PLAY.md"]:
		check(bat.contains(part), "the launcher says %s" % part)
	var options := bat.get_slice("--autostart-options=", 1).get_slice("\r", 0).strip_edges()
	check_eq(Array(options.split(",")), F.FLAGS, "the launcher turns on what the tests play")
	check(FileAccess.file_exists(GUIDE), "the guide is there")


func test_the_guide_says_the_two_things_a_player_would_take_for_faults() -> void:
	var text := FileAccess.get_file_as_string(GUIDE).replace("**", "").replace("\n", " ")
	while text.contains("  "):
		text = text.replace("  ", " ")
	check(text.contains("The Main Battle Tank cannot") and text.contains("does not fit a maglev car"), "the tank does not fit")
	check(text.contains("A repaired substation cools for 60 seconds too"), "a repaired substation cools for a minute")
	for n in range(1, 19):
		check(FileAccess.get_file_as_string(GUIDE).contains("\n%d. **" % n), "step %d" % n)


func test_the_match_is_complete_on_many_maps() -> void:
	for n in range(0, 11):   # 0: the seed the launcher plays
		var m := F.practice({"seed": n} if n > 0 else {})
		check_eq(m.sys_state.network13.practice.s9.missing, [], "seed %d: nothing is missing" % n)
		check_eq(m.sys_state.network13.bunkers.size(), 10, "seed %d: ten bunkers" % n)
		check_eq(m.sys_state.maglev13.terminals.size(), 9, "seed %d: nine terminals" % n)
		check_eq(Network13.count_check(m) + Stock13.check(m) + Mag.check(m) + Network13.Grid13.check(m), [], "seed %d: the books" % n)
		var field: Dictionary = m.buildings_of(0, "a_airfield")[0]
		var lo: Dictionary = SimWorld.Airfield.layout(m, int(field.id))
		var paved: Array = [lo.apron] + lo.runways.map(func(l): return Rect2(l[0], Vector2.ZERO).expand(l[1]).grow(0.9))
		check(paved.size() >= 2 and paved.all(func(r): return r.has_area()), "seed %d: an apron and a runway" % n)
		check_eq(m.buildings_of(0).filter(func(x): return paved.any(func(r): return (r as Rect2).intersects(F.S8.Foot13.rectf(x)))).map(func(x): return [x.def, x.cell]), [], "seed %d: nothing stands on the airfield's paving" % n)
		m.run_ticks(40)
		var line: Dictionary = m.sys_state.network13.links.get(F.link(m, "a", "c"), {"route": []})
		check(line.route.size() > 0 and Practice._way(m, 0, line.route, Practice.GUNS).size() == 3, "seed %d: the scouts find a way to the line of Bunker 4, out of reach of the guns" % n)


# ---------------------------------------------------------------- the guide, step by step
func test_the_guide_step_by_step() -> void:
	w = F.practice()
	first_error = ""
	var a := F.b(w, "a")
	hud = _hud(w, a, "floor")
	_step(2)
	print("step 3 and 4: Bunker 10")
	_maglev("j")
	_taken("build the terminal")
	_maglev("a")
	_go(["Tracks", "Track 1 - 10", "Take Up Rail"])
	if _real(hud, "Sure?") != null:
		_go(["Sure?"])
	_taken("take up the rail")
	check(not w.sys_state.rail13.tracks.has(F.link(w, "a", "j")), "the rail is out")
	print("step 7: vehicles, and the tank that does not fit")
	var ifv := F.parked(a, "ifv")
	_maglev("a")
	_go(["Send a Train", "To:", "Bunker 3", "Vehicles"])
	_redo(hud, a)
	var tank := _real(hud, "Main Battle Tank")
	check(tank != null and tank.disabled and tank.tooltip_text.contains("too wide"), "the tank cannot be chosen, and the button says why")
	_go(["IFV"])
	_press_key("L")
	print("step 8: soldiers on the same train")
	_go(["Soldiers", "Everyone"])
	var men: Array = a.understrike_infantry.map(func(u): return int(u.id))
	_press_key("L")
	_go(["Send"])
	_taken("a vehicle and soldiers to Bunker 3")
	print("step 5: a train")
	_maglev("d")
	_go(["Trains", "New Train", "Add Troop car", "Build Train"])
	_taken("a new train")
	print("step 14: a module")
	_maglev("d")
	_go(["Modules", "Storage module", "Build Storage module"])
	_taken("a module at Bunker 5")
	print("step 1: the first train")
	var two := int(F.b(w, "b").id)
	_wait("Bunker 2's first train leaves", 2400, func(): return seen.any(func(ev): return String(ev.type) == "Mag13Left" and int(ev.building_id) == two))
	_wait("and arrives in Bunker 1", 600, func(): return seen.any(func(ev): return String(ev.type) == "Mag13Arrived" and int(ev.building_id) == int(a.id)))
	_wait("the IFV of step 7 is in Bunker 3", 3000, func(): return _at(F.b(w, "e"), ifv))
	_wait("and all the soldiers of step 8", 1200, func(): return men.all(func(id): return _at(F.b(w, "e"), id)))
	_wait("the train of step 5 stands in Bunker 5", 1200, func(): return Mag.MagTrains13.rows(w, 0).any(func(t): return int(t.home) == int(F.b(w, "d").id)))
	_wait("the module of step 14 works", 2400, func(): return Mag.terminal(w, int(F.b(w, "d").id)).mods.has("storage"))
	print("step 6: goods")
	var ore := _stock("b", "ore")
	_maglev("b")
	_go(["Send a Train", "To:", "Bunker 6", "Goods", "Ore", "+100"])
	_press_key("L")
	_press_key("L")
	_go(["Send"])
	_taken("100 ore to Bunker 6")
	_wait("the ore has left the Storage of Bunker 2", 1200, func(): return _stock("b", "ore") <= ore - 100)
	print("step 4: maglev where the rail was")
	_wait("the terminal of Bunker 10 stands", 4000, func(): return not Mag.terminal(w, int(F.b(w, "j").id)).is_empty())
	_maglev("a")
	_go(["Tracks", "Track 1 - 10", "Lay Maglev"])
	_taken("lay maglev")
	var laid: Dictionary = w.sys_state.rail13.tracks.get(F.link(w, "a", "j"), {})
	_wait("the new track and its line are whole", 2400, func(): return not laid.is_empty() and int(laid.done) == int(laid.length) and int(laid.line.done) == int(laid.length))
	print("step 12: the big ships")
	var jugg: int = w.entities.values().filter(func(u): return String(u.def) == "a_juggernaut").map(func(u): return int(u.id))[0]
	_maglev("a")
	_go(["Modules", "Heavy strip", "Juggernaut", "Go Below"])
	_taken("the Juggernaut goes below")
	print("step 13: a bay, a table")
	_maglev("a")
	_go(["Hall and Bays", "Bay 1"])
	_taken("shut a bay")
	check(not bool(Mag.terminal(w, int(a.id)).bays["A1:0"].open), "bay 1 is shut")
	_go(["Bay 1"])
	_taken("open it again")
	check(bool(Mag.terminal(w, int(a.id)).bays["A1:0"].open), "bay 1 is open")
	if int(Mag.terminal(w, int(a.id)).berths.A2) >= 0:
		_go(["Track A2", "Table T2", "Car 1 to Siding"])
		_taken("a car to the siding")
		_wait("the car stands on the siding", 1200, func(): return Mag.terminal(w, int(a.id)).siding.H2.size() == 1)
		_maglev("a")
		_go(["Hall and Bays", "Track A2", "Table T2"])
		_wait("the table stands again", 1200, func(): return _ready("Siding 1 to Track"))
		_go(["Siding 1 to Track"])
		_taken("and back")
	_wait("the Juggernaut is below", 3000, func(): return not w.entities.has(jugg))
	_maglev("a")
	_go(["Modules", "Heavy strip", "Juggernaut", "Come Up"])
	_taken("the Juggernaut comes up")
	_wait("the Juggernaut stands outside", 3000, func(): return w.entities.has(jugg))
	print("step 11: a Wyvern by train")
	var bird: int = AirWing13.list(w, 0).filter(func(c): return int(c.building_id) == int(F.b(w, "e").id)).map(func(c): return int(c.id))[0]
	_maglev("e")
	_go(["Send a Train", "To:", "Bunker 1", "Aircraft", "Wyvern"])
	_press_key("L")
	_go(["Send"])
	_taken("a Wyvern to Bunker 1")
	print("step 16 and 17: the cut line")
	var lid := F.link(w, "a", "c")
	_wait("the scouts set out", maxi(1, Practice.CUT_AT - w.tick + 2), func(): return String(w.sys_state.network13.practice.s9.raid) != "armed")
	check_eq([String(w.sys_state.network13.practice.s9.raid), w.sys_state.network13.practice.s9.ids.size()], ["sent", 4], "four scouts, not the script alone")
	_wait("the line of Bunker 4 is cut", 3500, func(): return not Mag.MagAttacks13.cuts(w.sys_state.rail13.tracks[lid]).is_empty())
	_step(60)
	_maglev("c")
	print("  the page of Bunker 4: ", _text().left(900))
	_go(["Tracks"])
	check(_text().contains("power line cut"), "the page of Bunker 4 says that its line is cut: %s" % _text().left(900))
	check(int(w.sys_state.grid13.bunkers[int(F.b(w, "c").id)].short.values().reduce(func(x, y): return int(x) + int(y))) > 0, "Bunker 4 is short of power")
	_wait("the crews have mended the line", 4000, func(): return Mag.MagAttacks13.cuts(w.sys_state.rail13.tracks[lid]).is_empty())
	var mended := w.tick
	check(not bool(w.sys_state.grid13.lines[lid].live), "mended, but still cold")
	_wait("the line carries power again", 1400, func(): return bool(w.sys_state.grid13.lines[lid].live))
	check((w.tick - mended) / 20 >= 59 and (w.tick - mended) / 20 <= 62, "it cooled for 60 seconds: %d ticks" % (w.tick - mended))
	_step(60)
	check(int(w.sys_state.grid13.bunkers[int(F.b(w, "c").id)]["in"]) > 0, "Bunker 4 lives on its neighbours again")
	print("step 18: the substation")
	var E9 := int(F.b(w, "e").id)
	_wait("the substation of Bunker 3 burns out", 4000, func(): return int(Mag.terminal(w, E9).sub.hp) == 0)
	_step(5)
	_maglev("e")
	_go(["Power", "Repair Substation"])
	_taken("repair it")
	_wait("it is repaired", 900, func(): return int(Mag.terminal(w, E9).sub.hp) >= C9.SUB_HP)
	var whole := w.tick
	var near := F.link(w, "a", "e")
	check(not bool(w.sys_state.grid13.lines[near].live), "repaired, but its lines are cold")
	_wait("its lines carry power again", 1400, func(): return bool(w.sys_state.grid13.lines[near].live))
	check((w.tick - whole) / 20 >= 58, "after 60 seconds: %d ticks" % (w.tick - whole))
	_wait("the Wyvern of step 11 stands in the hangar of Bunker 1", 2400, func(): return AirWing13.list(w, 0).any(func(c): return int(c.id) == bird and int(c.building_id) == int(a.id) and a.understrike_floors.any(func(f): return int(f.id) == int(c.floor_id) and String(f.room.type) == "air_wyvern")))
	print("step 15: shared power")
	_maglev("d")
	_go(["Power", "Sharing: on"])
	_taken("Bunker 5 gives nothing")
	_step(40)
	check_eq(int(w.sys_state.grid13.bunkers[int(F.b(w, "d").id)].out), 0, "Bunker 5 gives nothing")
	_go(["Sharing: off"])
	_taken("Bunker 5 gives again")
	print("step 10: Bunker 4 to Bunker 3")
	_maglev("c")
	_go(["Evacuate"])
	for i in 9:
		_redo(hud, F.b(w, "c"))
		if _real(hud, "To: Bunker 3") == null:
			_go(["To:"])
	check(_real(hud, "To: Bunker 3") != null, "Bunker 3 is chosen")
	_go(["Start"])
	_taken("the evacuation")
	_wait("the residents move", 3000, func(): return int(SimWorld.Evac13.page(w, 0, int(F.b(w, "c").id)).get("moved", 0)) >= 48)
	check_eq(first_error, "", "the books balanced all along")
	_free(hud)
