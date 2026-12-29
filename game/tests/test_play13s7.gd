extends "res://tests/test_base.gd"
## G13 PLAY-07: the slice 7 practice match (practice13_s7) as PLAY_G13_S7.bat starts it, and every step of docs/g13/SLICE7_PLAY.md by the buttons, rows, clicks and
## keys the guide names, on the real Hud over stub views. Every order goes through the match; at every tick the books balance. The Machine side plays too.

const H = preload("res://tests/test_hud13s7b.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const T := preload("res://sim/systems/template13.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Practice = preload("res://sim/systems/practice13_s7.gd")
const Design = preload("res://presentation/hud/design_page13.gd")
const Tpl = preload("res://presentation/hud/template_page13.gd")
const Glue = preload("res://presentation/hud/s7_hud13.gd")

const OPTIONS := ["network13", "practice13", "rail13", "design13", "practice13_s7"]   # the launcher's own list (test_the_launcher)
const HEAVY := {"armour": "plates", "top": "mast", "front": "nose", "drive": "engine"}

var h := H.new()
var evs: Array = []
var marks: Array = []


static func match_of(seed_value := -1, extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	for i in 2:
		c.sides[i].faction = ["human_a", "machine"][i]
		c.sides[i].stage = 10
	c.sides[1].ai = true
	for k in OPTIONS:
		c[k] = true
	if seed_value >= 0:
		c.seed = seed_value
	return SimWorld.new_match(c.merged(extra, true))


## Bunker "a", "b" or "c" of the practice (Bunker 1, 2, 3).
static func bunker(w: SimWorld, which: String) -> Dictionary:
	return w.entities.get(int(w.sys_state.network13.practice.s7[which]), {})


static func units(w: SimWorld, def: String) -> Array:
	return w.entities.values().filter(func(e): return String(e.kind) == "unit" and String(e.def) == def and int(e.owner) == 0)


## A place in view between 15 and 20 tiles from `b` where the Phantom may open an exit, nearest first.
static func far_site(w: SimWorld, b: Dictionary, floor: Dictionary, phantom: Dictionary) -> Vector2i:
	for r in range(8, 21):
		for c in preload("res://sim/systems/practice13.gd")._ring(b.cell, r * 2):
			var far := Vector2(c).distance_to(Vector2(b.cell))
			if far > 15.0 and far <= 20.0 and w.preview_command({"type": "understrike_bore_exit", "issuer": 0, "building_id": int(b.id), "floor_id": int(floor.id),
					"vehicle_id": int(phantom.id), "cell": c}) == "":
				return c
	return Vector2i(-1, -1)


static func company(w: SimWorld) -> Dictionary:
	var all: Dictionary = w.sys_state.companies.companies
	return all[all.keys().min()]


func _setup_ok(w: SimWorld, what: String) -> bool:
	if not check(w.sys_state.network13.practice.has("s7"), "%s: two bunkers stand" % what):
		return false
	w.run_ticks(21)
	var a := bunker(w, "a")
	var b := bunker(w, "b")
	var c := bunker(w, "c")
	if not check(not c.is_empty(), "%s: a third bunker" % what):
		return false
	var rooms := func(e): return e.understrike_floors.map(func(f): return String(f.get("room", {}).get("type", "")))
	var ok := check_eq([rooms.call(a), rooms.call(b), rooms.call(c)], [["workshop", "barracks", "", "storage"], ["workshop", "storage", "barracks"], [""]], "%s: the floors" % what)
	ok = check_eq([a.understrike_floors[0].room.has("full13"), String(b.understrike_floors[0].room.get("full13", ""))], [false, "workshop"], "%s: a small and a full Workshop" % what) and ok
	ok = check_eq(b.understrike_floors[0].vehicles.map(func(v): return v.def), ["mbt", "mbt"], "%s: two tanks in the full one" % what) and ok
	ok = check_eq(U.infantry_on_floor(b, int(b.understrike_floors[0].id)).size(), 8, "%s: two squads guard it" % what) and ok
	ok = check(a.understrike_floors[3].vehicles.any(func(v): return v.def == "a_g13_carrier"), "%s: the carrier" % what) and ok
	ok = check(w.sys_state.network13.links.values().any(func(l): return l.state == "open"), "%s: an open link" % what) and ok
	ok = check_eq(units(w, "engineer").filter(func(e): return e.pos.distance_to(b.pos) < 9.0).size(), 4, "%s: four crews beside Bunker 2" % what) and ok
	for def in Practice.BASE:
		ok = check_eq(w.buildings_of(0, def).size(), 1, "%s: a %s" % [what, def]) and ok
	ok = check_eq(G.page(w, int(company(w).id), 0).platoons.size(), 2, "%s: a company of two platoons" % what) and ok
	var free: Array = T.sites(w, 0, Practice.YARD, b.cell + Vector2i.ONE).filter(func(s): return int(s.blocked) == 0)
	ok = check(not free.is_empty(), "%s: free ground for the Works Yard" % what) and ok
	return check_eq(Network13.count_check(w) + Stock13.check(w), [], "%s: the books balance" % what) and ok


func test_the_setup_on_many_maps() -> void:
	for s in [-1, 1, 2, 3, 4, 5, 6, 7, 8, 9]:
		_setup_ok(match_of(s), "seed %d" % s)


# ---------------------------------------------------------------- the guide, step by step
func _mark(w: SimWorld, what: String) -> void:
	marks.append("%s %d s" % [what, w.tick / 20])


func _tick(hud, w: SimWorld) -> bool:
	w.step()
	if hud != null:
		h._tell(hud, w)
	for ev in w.events:
		if String(ev.type) in ["Template13Done", "Blueprint13Done", "Blueprint13Waits", "Reorg13RefitDone"]:
			_mark(w, "%s %s" % [ev.type, String(ev.get("why", "")).left(60)])
	evs.append_array(w.events.filter(func(ev): return ["Design13", "Retrofit13", "Blueprint13", "Template13", "Reorg13", "UnderstrikeSector", "UnderstrikeRaid"].any(func(p): return String(ev.type).begins_with(p))))
	var bad: Array = Network13.count_check(w) + Stock13.check(w)
	return bad.is_empty() or check(false, "the books broke at tick %d: %s" % [w.tick, str(bad.slice(0, 4))])


func _until(hud, w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			break
		if not _tick(hud, w):
			return false
	if hud != null:
		h._again(hud, w)
	return check(done.call(), "%s: not after %d ticks, at %d" % [why, limit, w.tick])


func _saw(type: String, fields := {}) -> bool:
	return evs.any(func(ev): return String(ev.type) == type and fields.keys().all(func(k): return ev.get(k) == fields[k]))


## Bunker screen on a floor (0 = B1) with these vehicles clicked.
func _below(w: SimWorld, which: String, floor := 0, picked: Array = [], page := "floor") -> Object:
	var hud = h._open(w, [], bunker(w, which), page)
	hud.bunker.switch.floor_view.floor_index = floor
	hud.bunker.switch.floor_view.picked = picked
	h._again(hud, w)
	return hud


func _pick(hud, w: SimWorld, floor: int, picked: Array) -> void:
	hud.bunker.switch.floor_view.floor_index = floor
	hud.bunker.switch.floor_view.picked = picked
	h._again(hud, w)


func _close(hud) -> bool:
	h._end(hud)
	failures.append_array(h.failures)
	var ok: bool = h.failures.is_empty()
	h.failures.clear()
	return ok


func _design(hud, w: SimWorld, tab: int, base: String, packs: Array, name: String) -> bool:
	h._press_key(hud, w, tab)
	for row in ["Base_" + base] + packs.map(func(p): return "Pack_" + p):
		h._row(hud, w, Design.PANEL, row)
	var edit: LineEdit = h._node(hud, Design.PANEL, "NameEdit")
	edit.text = name
	edit.text_changed.emit(name)
	h._again(hud, w)
	var cmd: Dictionary = h._press_key(hud, w, KEY_S)
	return check_eq([cmd.get("type"), cmd.get("name"), cmd.get("base")], ["design13_save", name, base], "%s is saved" % name)


func _did(w: SimWorld, name: String) -> int:
	for d in D.designs(w, 0).values():
		if String(d.name) == name:
			return int(d.id)
	return -1


func test_the_whole_guide() -> void:
	var w := match_of()
	evs = []
	marks = []
	w.run_ticks(21)
	for step in [_step_1_designs, _step_2_build, _step_3_small_workshop, _step_4_full_workshop, _step_5_raid, _step_6_send, _step_7_borer, _step_8_blueprint, _step_9_yard, _step_10_company, _step_11_end]:
		if not step.call(w):
			check(false, "stopped in %s" % step.get_method())
			break
	print("    play-07: %s" % ", ".join(marks))


func _step_1_designs(w: SimWorld) -> bool:
	var hud = _below(w, "b")
	h._press_key(hud, w, KEY_Q, true)
	check_eq(String(hud.bunker.page), "design", "Shift+Q opens the Designs page")
	_design(hud, w, KEY_W, "mbt", HEAVY.values(), "Heavy Tank")
	_design(hud, w, KEY_W, "ifv", ["plates"], "Plated IFV")
	_design(hud, w, KEY_T, "a_mb_phantom", ["far_reach"], "Long Phantom")
	check_eq(D.designs(w, 0).size(), 3, "three designs on the list")
	check_eq(D.designs(w, 0)[_did(w, "Heavy Tank")].packs, HEAVY, "with the packages that were clicked")
	return _close(hud)


func _step_2_build(w: SimWorld) -> bool:
	var pool: Dictionary = w.buildings_of(0, "motor_pool")[0]
	var hud = h._open(w, [int(pool.id)])
	check(h._find(hud, "Plated IFV") != null and h._find(hud, "Heavy Tank") != null and h._find(hud, "Long Phantom") == null, "the designs of the Motor Pool's vehicles stand on its card")
	var money := [int(w.factions[0].credits), int(w.factions[0].stock.salvage)]
	var cmd: Dictionary = h._hit(hud, w, "Plated IFV")
	check_eq([cmd.get("type"), cmd.get("item"), cmd.get("design_id")], ["queue_unit", "ifv", _did(w, "Plated IFV")], "the order")
	check_eq(money[1] - int(w.factions[0].stock.salvage), 210, "150 salvage for the vehicle and 60 for its plates")
	return _close(hud)


## Bunker 1: the damaged IFV gets its plates in the small Workshop; a second vehicle has to wait.
func _step_3_small_workshop(w: SimWorld) -> bool:
	var a := bunker(w, "a")
	var ifv: Dictionary = a.understrike_floors[0].vehicles[0]
	var hud = _below(w, "a", 0, [ifv])
	h._press_key(hud, w, KEY_I, true)
	var cmd: Dictionary = h._hit(hud, w, "Plated IFV")
	check_eq([cmd.get("type"), cmd.get("vehicle_id")], ["retrofit13_order", int(ifv.id)], "the order")
	check(h._find(hud, "Heavy Tank") == null, "a tank's design is not offered to it")
	if not _until(hud, w, func(): return _saw("Retrofit13Started", {"building_id": int(a.id)}), 60, "the small Workshop begins"):
		return _close(hud)
	_mark(w, "IFV refit")
	return _close(hud)


func _step_4_full_workshop(w: SimWorld) -> bool:
	var b := bunker(w, "b")
	var tanks: Array = b.understrike_floors[0].vehicles.duplicate()
	var hud = _below(w, "b", 0, [tanks[0]])
	for tank in tanks:
		_pick(hud, w, 0, [tank])
		h._press_key(hud, w, KEY_I, true)
		h._press_key(hud, w, KEY_Q)
	_pick(hud, w, 0, [])
	if not _until(hud, w, func(): return tanks.all(func(t): return String(R.job_of(w, int(t.id)).get("phase", "")) == "work"), 60, "both tanks at work side by side"):
		return _close(hud)
	h._press_key(hud, w, KEY_I, true)
	check(h._titles(hud).any(func(t): return t.begins_with("Cancel ")), "the Workshop's list: %s" % str(h._titles(hud)))
	_mark(w, "tanks at work")
	return _close(hud)


func _step_5_raid(w: SimWorld) -> bool:
	var b := bunker(w, "b")
	var b1: Dictionary = b.understrike_floors[0]
	var tank: Dictionary = b1.vehicles[0]
	var s7: Dictionary = w.sys_state.network13.practice.s7
	var hud = _below(w, "b")
	if not _until(hud, w, func(): return String(s7.raid) == "storm", 60, "the party sets out") or not _until(hud, w, func(): return b1.has("raid"), 1200, "the raid on the Workshop's floor"):
		return _close(hud)
	_mark(w, "raid")
	_until(hud, w, func(): return _saw("Retrofit13Paused"), 20, "the refit stands still")
	var job: Dictionary = R.job_of(w, int(tank.id))
	check_eq(String(job.get("why", "")), "No repairs: this floor is not secure", "and says why")
	var left := int(job.get("left", 0))
	for i in 200:
		_tick(hud, w)
	check(b1.has("raid") and not b1.has("occupied_by"), "the guards hold the floor without an order")
	check_eq(int(R.job_of(w, int(tank.id)).get("left", 0)), left, "nothing of the work is lost")
	h._again(hud, w)
	h._hit(hud, w, "Secure Sector")
	if not _until(hud, w, func(): return U.sector_operational(b1), 1200, "the floor is ours again"):
		return _close(hud)
	_mark(w, "raid beaten")
	if not _until(hud, w, func(): return b1.vehicles.all(func(v): return D.packs_of(v) == HEAVY), 1500, "both tanks have their packages"):
		return _close(hud)
	_mark(w, "tanks done")
	check_eq(D.packs_of(bunker(w, "a").understrike_floors[0].vehicles[0]), {"armour": "plates"}, "and so has the IFV in Bunker 1")
	_until(hud, w, func(): return String(s7.raid) == "done", 1500, "the party is gone")
	return _close(hud)


## The new IFV drives to Bunker 1, goes down, and through the link to Bunker 2.
func _step_6_send(w: SimWorld) -> bool:
	var a := bunker(w, "a")
	var b := bunker(w, "b")
	var fresh := func(): return units(w, "ifv").filter(func(e): return not D.packs_of(e).is_empty())
	if not _until(null, w, func(): return not fresh.call().is_empty(), 2400, "the IFV with plates leaves the Motor Pool"):
		return false
	_mark(w, "IFV built")
	var ifv: Dictionary = fresh.call()[0]
	do_cmd(w, 0, {"type": "move", "unit_ids": [int(ifv.id)], "target": a.pos + Vector2(0, 3)})
	check_eq(rejected_reason(w.events), "", "the right click beside Bunker 1")
	if not _until(null, w, func(): return ifv.pos.distance_to(a.pos) < 5.0 and String(ifv.order.type) == "idle", 1200, "it stands beside Bunker 1"):
		return false
	var hud = h._open(w, [int(a.id)])
	h._hit(hud, w, "Lower Nearby Vehicles")
	if not _until(hud, w, func(): return a.understrike_floors.any(func(f): return f.get("vehicles", []).any(func(v): return int(v.id) == int(ifv.id))), 1200, "it is down"):
		return _close(hud)
	_close(hud)
	var at: int = range(a.understrike_floors.size()).filter(func(i): return a.understrike_floors[i].get("vehicles", []).any(func(v): return int(v.id) == int(ifv.id)))[0]
	hud = _below(w, "a", at, [G.unit_of(w, int(ifv.id))])
	_until(hud, w, func(): return not G.unit_of(w, int(ifv.id)).has("uorder") and not Floor11.in_cabin(a, int(ifv.id)), 1200, "it stands in its bay")
	_pick(hud, w, at, [G.unit_of(w, int(ifv.id))])
	h._again(hud, w)
	var cmd: Dictionary = h._press_key(hud, w, KEY_U)   # Send to Bunker 2
	check_eq([cmd.get("type"), cmd.get("vehicle_id"), cmd.get("to_bunker")], ["network13_send_vehicle", int(ifv.id), int(b.id)], "the order: %s" % str(h._titles(hud)).left(500))
	if not _until(hud, w, func(): return b.understrike_floors.any(func(f): return f.get("vehicles", []).any(func(v): return int(v.id) == int(ifv.id))), 4000, "it arrives in Bunker 2"):
		return _close(hud)
	_mark(w, "IFV in Bunker 2")
	check_eq(D.packs_of(G.unit_of(w, int(ifv.id))), {"armour": "plates"}, "with its plates")
	return _close(hud)


func _step_7_borer(w: SimWorld) -> bool:
	var b := bunker(w, "b")
	var phantom: Dictionary = b.understrike_floors[2].vehicles.filter(func(v): return v.def == Practice.PHANTOM)[0]
	var hud = _below(w, "b", 2, [phantom])
	check_eq(U.exit_range(phantom), 14, "14 tiles without the branch")
	h._press_key(hud, w, KEY_I, true)
	h._hit(hud, w, "Long Phantom")
	_pick(hud, w, 2, [])
	if not _until(hud, w, func(): return not D.packs_of(phantom).is_empty() and R.job_of(w, int(phantom.id)).is_empty(), 4000, "the Phantom has its branch"):
		return _close(hud)
	_mark(w, "Phantom done")
	check_eq(U.exit_range(phantom), 20, "20 tiles with it")
	_until(hud, w, func(): return not phantom.has("uorder"), 600, "it stands still")
	var at: int = range(b.understrike_floors.size()).filter(func(i): return b.understrike_floors[i].get("vehicles", []).has(phantom))[0]
	print("    the Phantom stands on B%d" % (at + 1))
	var floor: Dictionary = b.understrike_floors[at]
	var site := far_site(w, b, floor, phantom)
	if not check(site.x >= 0, "a place in view farther than 14 tiles"):
		return _close(hud)
	do_cmd(w, 0, {"type": "understrike_bore_exit", "issuer": 0, "building_id": int(b.id), "floor_id": int(floor.id), "vehicle_id": int(phantom.id), "cell": site})
	check_eq(rejected_reason(w.events), "", "Pick Site and a click there")
	_until(hud, w, func(): return floor.has("surface_exit"), 1200, "the exit is open")
	check_eq(floor.get("surface_exit"), site, "where the player clicked")
	_mark(w, "exit %d tiles away" % int(Vector2(site).distance_to(Vector2(b.cell))))
	return _close(hud)


func _step_8_blueprint(w: SimWorld) -> bool:
	var hud = _below(w, "a")
	h._press_key(hud, w, KEY_V, true)
	var mine: Array = B.list(w, 0).filter(func(p): return not p.get("built_in", false))
	check_eq(mine.map(func(p): return p.name), ["Bunker 1"], "a copy under the name of the bunker")
	_close(hud)
	hud = _below(w, "c")
	h._press_key(hud, w, KEY_B, true)
	var id = mine[0].id
	h._row(hud, w, h.Plan.PANEL, "Print_%s" % str(id))
	var c := bunker(w, "c")
	var last: Dictionary = B.check(w, c, B.blueprint(w, 0, id), []).parts.back()
	check_eq(String(last.words), "B4: Storage", "the last part")
	h._row(hud, w, h.Plan.PANEL, "Part_%d" % int(last.n))
	var cmd: Dictionary = h._press_key(hud, w, KEY_S)
	check_eq([cmd.get("type"), cmd.get("skip"), cmd.get("now")], ["blueprint13_go", [int(last.n)], true], "Build Now without the Storage")
	_mark(w, "plan begins")
	return _close(hud)


func _step_9_yard(w: SimWorld) -> bool:
	var b := bunker(w, "b")
	var crew: Array = units(w, "engineer").filter(func(e): return e.pos.distance_to(b.pos) < 9.0).map(func(e): return int(e.id))
	check_eq(crew.size(), 4, "the crews still wait there")
	var hud = h._open(w, crew)
	h._press_key(hud, w, KEY_Q, true)
	h._press_key(hud, w, KEY_Q)
	var first: int = hud.get_meta(Tpl.META).rot
	h._press_key(hud, w, KEY_R)
	check_eq(int(hud.get_meta(Tpl.META).rot), (first + 1) % 4, "R turns it")
	for i in 3:   # to a suggested place that lies another way
		var st: Dictionary = hud.get_meta(Tpl.META)
		if int(st.rot) != first and int(st.seen.blocked) == 0 and String(st.seen.why) == "":
			break
		h._press_key(hud, w, KEY_G)
	var st: Dictionary = hud.get_meta(Tpl.META)
	check(int(st.rot) != first and int(st.seen.blocked) == 0, "turned, and every building has its place: %s %s" % [st.rot, st.seen.why])
	h._mouse(hud, w, Vector2(st.mid) + Vector2(0.5, 0.5))
	var cmd: Dictionary = h._press_key(hud, w, KEY_C)
	check_eq([cmd.get("type"), cmd.get("template"), cmd.get("skip")], ["template13_place", "works_yard", []], "Confirm")
	_mark(w, "yard begins")
	return _close(hud)


func _step_10_company(w: SimWorld) -> bool:
	var b := bunker(w, "b")
	var top = _below(w, "b")   # the tanks in the bays go up first: the company needs the room
	h._hit(top, w, "Return All Vehicles")
	_close(top)
	var c := company(w)
	var before: Array = h._ids(w, c)
	var hud = h._open(w, before)
	h._press_key(hud, w, KEY_Q, true)
	var pl: Array = G.page(w, int(c.id), 0).platoons
	h._row(hud, w, h.Reorg.PANEL, "Platoon_%d" % int(pl[1].id))
	h._press_key(hud, w, KEY_S)
	var all: Dictionary = w.sys_state.companies.companies
	if not check_eq(all.size(), 2, "two companies now"):
		return _close(hud)
	var half: Dictionary = all[all.keys().max()]
	_close(hud)
	hud = h._open(w, h._ids(w, half))
	h._press_key(hud, w, KEY_Q, true)
	h._press_key(hud, w, KEY_F)
	h._hit(hud, w, "Heavy Tank")
	for i in 3:
		if int(hud.get_meta(h.Reorg.META).bunker) == int(bunker(w, "b").id):
			break
		h._press_key(hud, w, KEY_B)
	var cmd: Dictionary = h._press_key(hud, w, KEY_S)
	if not check_eq([cmd.get("type"), cmd.get("building_id"), cmd.get("back")], ["reorg13_refit", int(bunker(w, "b").id), true], "the order: %s" % str(h._titles(hud))):
		return _close(hud)
	_mark(w, "company refit begins")
	print("    ", G.refit_of(w, int(half.id)).text)
	if not _until(hud, w, func(): return _saw("Reorg13RefitDone"), 9000, "the company is refitted: %s" % str(G.refit_of(w, int(half.id)).get("text"))):
		print("    ", G.refit_of(w, int(half.id)))
		return _close(hud)
	_mark(w, "company refitted")
	print("    ", evs.filter(func(ev): return ev.type == "Reorg13RefitDone"))
	_close(hud)
	hud = h._open(w, h._ids(w, half))
	h._press_key(hud, w, KEY_Q, true)
	h._press_key(hud, w, KEY_M)
	cmd = h._press_key(hud, w, KEY_Q)
	check_eq([cmd.get("type"), cmd.get("to_company")], ["reorg13_merge", int(c.id)], "merged back")
	check_eq(all.size(), 1, "one company again")
	var after: Array = h._ids(w, company(w))
	before.sort()
	after.sort()
	check_eq(after, before, "the same men and vehicles as before")
	return _close(hud)


## What was begun in steps 8 and 9 comes to its end. The plan asks when the rock turns out harder than it looked: Build Now once more accepts the price.
func _step_11_end(w: SimWorld) -> bool:
	var c := bunker(w, "c")
	var asked := 0
	for i in 12:
		_until(null, w, func(): return _saw("Blueprint13Done") or String(B.job_of(w, int(c.id)).get("why", "")).contains("now costs"), 6000, "the plan goes on or asks: %s" % str(B.job_of(w, int(c.id)).get("why")))
		if _saw("Blueprint13Done"):
			break
		var hud = _below(w, "c", 0, [], h.Plan.PAGE)
		var cmd: Dictionary = h._press_key(hud, w, KEY_S)
		check_eq([cmd.get("type"), cmd.get("now")], ["blueprint13_change", true], "Build Now accepts the new price")
		asked += 1
		if not _close(hud):
			return false
	print("    asked %d times" % asked)
	_until(null, w, func(): return _saw("Template13Done"), 6000, "the Works Yard stands: %s" % str(T.jobs(w, 0)))
	_mark(w, "yard done")
	print("    ", evs.filter(func(ev): return String(ev.type).begins_with("Template13")).map(func(ev): return [ev.type, ev.get("why"), ev.get("built"), ev.get("lost")]))
	_until(null, w, func(): return _saw("Blueprint13Done"), 10, "Bunker 3 is a copy of Bunker 1: %s" % str(B.job_of(w, int(bunker(w, "c").id))))
	_mark(w, "plan done")
	print("    ", evs.filter(func(ev): return String(ev.type).begins_with("Blueprint13")).map(func(ev): return [ev.type, ev.get("why"), ev.get("n")]))
	check_eq(bunker(w, "c").understrike_floors.map(func(f): return String(f.get("room", {}).get("type", ""))), ["workshop", "barracks", "", ""], "without the Storage that was left out")
	print("    lost %s, money %s %s" % [w.factions[0].stats.get("lost", 0), w.factions[0].credits, w.factions[0].stock])
	return true


func test_the_launcher_starts_this_match() -> void:
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var bat := FileAccess.get_file_as_string(root.path_join("PLAY_G13_S7.bat"))
	if not check(bat != "", "PLAY_G13_S7.bat lies beside the game folder"):
		return
	check(bat.contains("--autostart-options=%s\r\n" % ",".join(OPTIONS)), "it starts with the options of this test")
	check(bat.contains("--autostart-factions=human_a,machine --autostart-stages=10,10"), "and its sides")
	check(bat.contains("docs\\g13\\SLICE7_PLAY.md") and FileAccess.file_exists("res://docs/g13/SLICE7_PLAY.md"), "and names the guide")


func _refit(w: SimWorld, packs: Dictionary) -> void:
	var b := bunker(w, "b")
	do_cmd(w, 0, {"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(b.understrike_floors[0].vehicles[0].id), "packs": packs})
	check_eq(rejected_reason(w.events), "", "the refit is ordered")


## The raiders come for the long refit only, three times at most; until then the Machine side holds, after that it plays.
func test_the_party_comes_three_times_and_then_the_machine_wakes() -> void:
	var w := match_of()
	w.run_ticks(21)
	var b := bunker(w, "b")
	var s7: Dictionary = w.sys_state.network13.practice.s7
	var enemy := func(): return w.entities.values().filter(func(e): return int(e.owner) == 1).size()
	var stood := int(enemy.call())
	w.run_ticks(600)
	check_eq(String(s7.raid), "armed", "nobody comes before a refit")
	_refit(w, {"armour": "plates"})
	w.run_ticks(900)
	check_eq([String(s7.raid), D.packs_of(b.understrike_floors[0].vehicles[0])], ["armed", {"armour": "plates"}], "one package is done and calls nobody")
	w.cfg.unlimited = true
	_refit(w, HEAVY)
	var tank: Dictionary = b.understrike_floors[0].vehicles[0]
	_refit_b(w, b)
	for party in Practice.S6.TRIES:
		for i in Practice.S6.RESEND + 200:
			if String(s7.raid) == "storm":
				break
			w.step()
		if not check_eq([String(s7.raid), int(s7.tries), s7.ids.size()], ["storm", party + 1, 4], "party %d is on its way" % (party + 1)):
			return
		check(s7.ids.all(func(id): return Vector2(w.entities[int(id)].pos).distance_to(b.pos) > 15.0), "it starts far from the bunker")
		check(Practice.quiet(w), "the rest of the Machine holds")
		check_eq(int(enemy.call()) - 4, stood, "and has built nothing")
		for id in s7.ids.duplicate():
			w.destroy(int(id), "test", 0)
		w.step()
		check_eq(String(s7.raid), "lost" if party + 1 < Practice.S6.TRIES else "done", "party %d is dead" % (party + 1))
	check(not tank.is_empty() and not Practice.quiet(w), "the Machine side plays")
	var built := false
	for i in 2400:
		w.step()
		built = built or int(enemy.call()) != stood
	check(built, "it builds or trains within two minutes")


## The second tank too, so that a long job is at work whatever the first one still needed.
func _refit_b(w: SimWorld, b: Dictionary) -> void:
	do_cmd(w, 0, {"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(b.understrike_floors[0].vehicles[1].id), "packs": HEAVY})


func test_the_same_match_runs_the_same_way() -> void:
	var a := match_of()
	var twin := match_of()
	check_eq(a.state_hash(), twin.state_hash(), "equal at the start")
	for w in [a, twin]:
		w.run_ticks(21)
		_refit(w, HEAVY)
		w.run_ticks(700)
	check_eq(a.state_hash(), twin.state_hash(), "equal 700 ticks after the refit")
	check_eq(Network13.count_check(a) + Stock13.check(a), [], "the books balance")


func test_without_its_option_there_is_nothing() -> void:
	var w := match_of(-1, {"practice13_s7": false})
	w.run_ticks(100)
	check(not w.sys_state.network13.practice.has("s7"), "no practice of this slice")
	check(not Practice.quiet(w), "the Machine plays")
	check(w.buildings_of(0, "a_company_hq").is_empty(), "none of its things")
