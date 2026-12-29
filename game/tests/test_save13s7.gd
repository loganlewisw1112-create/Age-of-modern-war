extends "res://tests/test_base.gd"
## G13 slice 7: a match saved in every state of the slice goes on equal to the one that was not loaded, over the end of the job; and a save made
## with the rules of an earlier slice loads and runs without this one.

const S6 = preload("res://tests/test_save13s6.gd")
const P = preload("res://tests/test_play13s7.gd")
const FT = preload("res://tests/test_fct13s7.gd")
const S = preload("res://tests/test_finds13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const T := preload("res://sim/systems/template13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const KEYS := ["design13", "retrofit13", "blueprint13", "reorg13"]
const OLD := {
	"slice 3": ["network13", "practice13", "civil13", "practice13_s3"],
	"slice 4": ["network13", "practice13", "rail13", "practice13_s4"],
	"slice 5": ["network13", "practice13", "airwing13", "practice13_s5"],
	"slice 6": ["network13", "practice13", "civil13", "finds13", "practice13_s6"],
}

var _twins: Array = []   # [label, the match that was loaded]: each goes on beside the one that was not, to the end


func _books(w: SimWorld, what: String) -> void:
	check_eq(Network13.count_check(w) + Stock13.check(w), [], "%s: the books balance" % what)


## Saved to a file and loaded: equal now, and from here on it runs beside the match.
func _save(w: SimWorld, label: String) -> void:
	var path := "user://save13s7-%s.sav" % label.validate_filename().replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if check(loaded != null, "%s: loads" % label):
		check_eq(loaded.state_hash(), w.state_hash(), "%s: equal after load" % label)
		_books(loaded, label)
		_twins.append([label, loaded])


## Runs until `done`, saves in every new state that `key` names, then `on` ticks more; then every loaded match must equal this one.
func _through(w: SimWorld, what: String, key: Callable, want: Array, done: Callable, limit: int, on := 100) -> void:
	_twins = []
	var seen := {}
	for i in limit:
		var k := String(key.call())
		if k != "" and not seen.has(k):
			seen[k] = true
			_save(w, "%s %s" % [what, k])
		if done.call():
			break
		w.step()
		for t in _twins:
			t[1].step()
	check(done.call(), "%s: came to its end" % what)
	w.run_ticks(on)
	for t in _twins:
		t[1].run_ticks(on)
		check_eq(t[1].state_hash(), w.state_hash(), "%s: equal after the end" % t[0])
	_books(w, what)
	for k in want:
		check(seen.has(k), "%s: saved while %s (met: %s)" % [what, k, seen.keys()])


func _ok(w: SimWorld, cmd: Dictionary) -> void:
	do_cmd(w, 0, cmd)
	check_eq(rejected_reason(w.events), "", "%s is taken" % cmd.type)


func _design(w: SimWorld, name: String, base: String, packs: Dictionary) -> int:
	_ok(w, {"type": "design13_save", "name": name, "base": base, "packs": packs})
	return w.sys_state.design13.sides[0].keys().max()


## The practice without its raiders and with quiet ground, so that a job runs to its end undisturbed.
func _match(raiders := false) -> SimWorld:
	var w := P.match_of()
	w.run_ticks(21)
	if not raiders:
		w.sys_state.network13.practice.s7.raid = "done"
	return w


func test_a_list_of_designs() -> void:
	var w := _match()
	_save(w, "no design")
	for i in 3:
		var id := _design(w, "Design %d" % i, "mbt", {"armour": ["plates", "slat", "plates"][i]})
		_save(w, "design %d" % i)
		check_eq(D.designs(_twins.back()[1], 0), D.designs(w, 0), "the same list")
		if i == 1:
			_ok(w, {"type": "design13_rename", "design_id": id, "name": "Renamed"})
			_ok(w, {"type": "design13_delete", "design_id": 1})
			_save(w, "renamed and deleted")
	var last: SimWorld = _twins.back()[1]
	for one in [w, last]:
		do_cmd(one, 0, {"type": "design13_save", "name": "Next", "base": "ifv", "packs": {"armour": "plates"}})
	check_eq(last.state_hash(), w.state_hash(), "the next design has the same number")


func test_an_order_with_a_design_in_the_motor_pool() -> void:
	var w := _match()
	var id := _design(w, "Plated", "ifv", {"armour": "plates"})
	var pool: Dictionary = w.buildings_of(0, "motor_pool")[0]
	for i in 2:
		_ok(w, {"type": "queue_unit", "building_id": int(pool.id), "item": "ifv", "design_id": id})
	var had := P.units(w, "ifv").size()
	_through(w, "order", func(): return "%d in the line" % pool.queue.size(), ["2 in the line", "1 in the line", "0 in the line"], func(): return P.units(w, "ifv").size() == had + 2, 6000)
	check_eq(P.units(w, "ifv").filter(func(u): return D.packs_of(u) == {"armour": "plates"}).size(), 2, "both came with their plates")


func test_a_refit_in_every_state() -> void:
	var w := _match(true)
	var b := P.bunker(w, "b")
	var id := _design(w, "Heavy", "mbt", P.HEAVY)
	var tanks: Array = b.understrike_floors[0].vehicles.duplicate()
	for t in tanks:
		_ok(w, {"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(t.id), "design_id": id})
	var tank: Dictionary = tanks[0]
	var told := [false]
	var key := func() -> String:
		var job: Dictionary = R.job_of(w, int(tank.id))
		var why := String(job.get("why", ""))
		if why.begins_with("No repairs") and not told[0] and int(b.understrike_floors[0].get("raid", {}).get("tick", w.tick)) >= 0:
			told[0] = true
		return "" if job.is_empty() else String(job.phase) + (" paused" if why.begins_with("No repairs") else "")
	var secure := func() -> bool:   # the player secures the sector as soon as the refit stands still, in every match alike
		return tanks.all(func(t): return D.packs_of(t) == P.HEAVY)
	_twins = []
	var seen := {}
	var ordered := false
	for i in 3000:
		var k := String(key.call())
		if k != "" and not seen.has(k):
			seen[k] = true
			_save(w, "refit " + k)
		if secure.call():
			break
		if k.ends_with("paused") and not ordered:
			ordered = true
			for one in [w] + _twins.map(func(t): return t[1]):
				one.submit({"type": "understrike_secure_sector", "issuer": 0, "building_id": int(b.id), "floor_id": int(b.understrike_floors[0].id)})
		w.step()
		if ordered and i > 0 and not rejected_reason(w.events).is_empty():
			check(false, "secure: %s" % rejected_reason(w.events))
		for t in _twins:
			t[1].step()
	check(secure.call(), "both tanks are refitted")
	for t in _twins:
		check_eq(t[1].state_hash(), w.state_hash(), "%s: equal after the end" % t[0])
	check(seen.has("work") and seen.has("work paused"), "states met: %s" % str(seen.keys()))
	_books(w, "refit")


## A vehicle that has to wait for the only bay, comes in and is worked on; another is taken back.
func test_a_refit_that_waits() -> void:
	var w := _match()
	var b := P.bunker(w, "b")
	var id := _design(w, "Heavy", "mbt", P.HEAVY)
	var more := SimWorld.Understrike11.park_practice_vehicle(w, b, b.understrike_floors[1], "mbt")
	for t in b.understrike_floors[0].vehicles + [more]:
		_ok(w, {"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(t.id), "design_id": id})
	_through(w, "waiting", func(): return String(R.job_of(w, int(more.id)).get("phase", "")), ["wait", "work"], func(): return D.packs_of(more) == P.HEAVY, 4000)


func test_a_blueprint_at_work() -> void:
	var w := _match()
	var a := P.bunker(w, "a")
	var c := P.bunker(w, "c")
	_ok(w, {"type": "blueprint13_copy", "building_id": int(a.id), "name": "Home"})
	_save(w, "blueprint kept")
	_ok(w, {"type": "blueprint13_go", "building_id": int(c.id), "blueprint_id": 1, "skip": [5, 6], "now": true})
	var asked := [0]
	var key := func() -> String:
		var job: Dictionary = B.job_of(w, int(c.id))
		var asks := String(job.get("why", "")).contains("now costs")
		if asks:   # Build Now accepts the new price, in every match alike
			asked[0] += 1
			for one in [w] + _twins.map(func(t): return t[1]):
				one.submit({"type": "blueprint13_change", "issuer": 0, "building_id": int(c.id), "skip": [5, 6], "now": true})
		return "-".join(job.get("state", [])) + (" asks" if asks else "")
	_through(w, "plan", key, [], func(): return B.job_of(w, int(c.id)).is_empty(), 12000)
	check(asked[0] > 0, "saved while it asks")
	check_eq(c.understrike_floors.map(func(f): return String(f.get("room", {}).get("type", ""))), ["workshop", "barracks", ""], "the plan is built")
	check(_twins.size() >= 2, "saved in several states: %s" % str(_twins.map(func(t): return t[0])))


func test_a_template_at_work() -> void:
	var w := _match()
	var b := P.bunker(w, "b")
	var crew: Array = P.units(w, "engineer").filter(func(e): return e.pos.distance_to(b.pos) < 9.0).map(func(e): return int(e.id))
	var site: Dictionary = T.sites(w, 0, "works_yard", b.cell + Vector2i.ONE)[0]
	_ok(w, {"type": "template13_place", "template": "works_yard", "origin": site.origin, "rot": int(site.rot), "unit_ids": crew, "skip": []})
	var key := func() -> String:
		var jobs: Array = T.jobs(w, 0)
		return "" if jobs.is_empty() else "%d built" % w.buildings_of(0).size()
	_through(w, "template", key, [], func(): return T.jobs(w, 0).is_empty(), 6000)
	check(_twins.size() >= 3, "saved between its buildings: %s" % str(_twins.map(func(t): return t[0])))


func test_companies_split_moved_refitted_and_merged() -> void:
	var w := _match()
	var b := P.bunker(w, "b")
	var id := _design(w, "Heavy", "mbt", P.HEAVY)
	var co := P.company(w)
	_ok(w, {"type": "reorg13_split", "company_id": int(co.id), "platoons": [int(co.platoons[1])], "name": "Second"})
	_save(w, "split")
	var all: Dictionary = w.sys_state.companies.companies
	var second: Dictionary = all[all.keys().max()]
	_ok(w, {"type": "reorg13_refit", "company_id": int(second.id), "building_id": int(b.id), "design_id": id, "back": true})
	var key := func() -> String:
		var job: Dictionary = G.refit_of(w, int(second.id))
		return "" if job.is_empty() else "%s done of %s" % [job.get("done", "?"), job.get("all", "?")] + (" back" if String(job.text).contains("back") else "")
	_through(w, "company", key, [], func(): return G.refit_of(w, int(second.id)).is_empty(), 9000)
	check(_twins.size() >= 3, "saved on the way: %s" % str(_twins.map(func(t): return t[0])))
	_twins = []
	_ok(w, {"type": "reorg13_merge", "company_id": int(second.id), "to_company": int(co.id)})
	_save(w, "merged")
	w.run_ticks(200)
	_twins[0][1].run_ticks(200)
	check_eq(_twins[0][1].state_hash(), w.state_hash(), "merged: equal later")


## A platoon that goes from one company to another.
func test_a_platoon_moved() -> void:
	var h := preload("res://tests/test_reorg13.gd").new()
	var w: SimWorld = h._reorg_world()
	var e: Dictionary = h._shop(w)
	var big: Dictionary = h._company(w, [["mbt", 32]], h._near(e))
	var small: Dictionary = h._company(w, [["ifv", 4]], h._near(e, Vector2i(10, 8)))
	if not check(big.platoons.size() >= 2, "a company of several platoons"):
		return
	_save(w, "before the move")
	var had := [big.platoons.size(), small.platoons.size()]
	var gid := int(big.platoons[0])
	for one in [w, _twins[0][1]]:
		_ok(one, {"type": "reorg13_transfer", "platoon_id": gid, "to_company": int(small.id)})
	check_eq([big.platoons.size(), small.platoons.size()], [had[0] - 1, had[1] + 1], "moved")
	_save(w, "moved")
	w.run_ticks(300)
	for t in _twins:
		t[1].run_ticks(300)
		check_eq(t[1].state_hash(), w.state_hash(), "%s: equal 300 ticks on" % t[0])
	_books(w, "moved")


func test_a_borer_with_its_branch_at_work() -> void:
	var w := _match()
	var b := P.bunker(w, "b")
	var id := _design(w, "Long", P.Practice.PHANTOM, {"branch": "far_reach"})
	var phantom: Dictionary = b.understrike_floors[2].vehicles.filter(func(v): return v.def == P.Practice.PHANTOM)[0]
	_ok(w, {"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(phantom.id), "design_id": id})
	_through(w, "branch", func(): return String(R.job_of(w, int(phantom.id)).get("phase", "")), ["work"], func(): return R.job_of(w, int(phantom.id)).is_empty() and not phantom.has("uorder"), 5000)
	var floor: Dictionary = b.understrike_floors.filter(func(f): return f.get("vehicles", []).has(phantom))[0]
	var site := P.far_site(w, b, floor, phantom)
	if not check(site.x >= 0, "a far place"):
		return
	_ok(w, {"type": "understrike_bore_exit", "issuer": 0, "building_id": int(b.id), "floor_id": int(floor.id), "vehicle_id": int(phantom.id), "cell": site})
	_through(w, "far exit", func(): return "open" if floor.has("surface_exit") else "boring", ["boring", "open"], func(): return floor.has("surface_exit"), 2000)


# ---------------------------------------------------------------- saves of the slices before
func test_the_real_old_saves_load() -> void:
	for file in FT.FIXTURES:
		var w: SimWorld = SaveSystem.load("res://tests/fixtures/" + file)
		if check(w != null, "%s loads" % file):
			_old(w, file)


## Matches of the rules of slices 3 to 6: nothing of this slice is written into them, and their saves go on equal.
func test_saves_with_the_rules_of_slices_3_to_6() -> void:
	for name in OLD:
		var c := SimWorld.default_config()
		for i in 2:
			c.sides[i].faction = ["human_a", "machine"][i]
			c.sides[i].stage = 10
		for k in OLD[name]:
			c[k] = true
		var w := SimWorld.new_match(c)
		if check(w != null, "%s: a match" % name):
			_old(w, name)


func _old(w: SimWorld, name: String) -> void:
	w.run_ticks(200)
	_twins = []
	_save(w, name)
	w.run_ticks(300)
	_twins[0][1].run_ticks(300)
	check_eq(_twins[0][1].state_hash(), w.state_hash(), "%s: equal 300 ticks on" % name)
	for key in KEYS:
		check(not w.sys_state.has(key), "%s: no %s" % [name, key])
	check(not w.entities.values().any(func(e): return e.has("design13") or e.has("refit13")), "%s: no mark on a vehicle" % name)
	check(w.preview_command({"type": "design13_save", "issuer": 0, "name": "A", "base": "mbt", "packs": {"armour": "plates"}}) != "", "%s: no design" % name)
