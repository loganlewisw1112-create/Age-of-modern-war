extends "res://tests/test_base.gd"
## G13 PLAY-06: the slice 6 practice match (practice13_s6) as PLAY_G13_S6.bat starts it, and every step of docs/g13/SLICE6_PLAY.md by the player's own orders.
## At every tick all books balance: goods, casks, spoil, and what each find gave. The Machine side plays too: its party raids the lab floor.

const S = preload("res://tests/test_finds13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Raids13S6 = preload("res://sim/systems/raids13_s6.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Practice = preload("res://sim/systems/practice13_s6.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const OPTIONS := ["network13", "practice13", "civil13", "finds13", "practice13_s6"]   # the launcher's own list (test_the_launcher)

var evs: Array = []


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


static func base(w: SimWorld) -> Dictionary:
	return w.entities[int(w.sys_state.network13.practice.s6.b)]


static func floor_with(b: Dictionary, type: String) -> Dictionary:
	for floor in b.understrike_floors:
		if String(floor.get("room", {}).get("type", "")) == type:
			return floor
	return {}


static func find_of(w: SimWorld, b: Dictionary, kind: String) -> Dictionary:
	for id in w.sys_state.finds13.finds:
		var find: Dictionary = w.sys_state.finds13.finds[id]
		if String(find.kind) == kind and int(find.bunker) == int(b.id) and String(find.where) == "floor":
			return find
	return {}


func _setup_ok(w: SimWorld, what: String) -> bool:
	if not check(w.sys_state.network13.practice.has("s6"), "%s: two bunkers stand" % what):
		return false
	var b := base(w)
	w.run_ticks(21)
	var ok := check_eq(b.understrike_floors.size(), Practice.FLOORS, "%s: nine floors" % what)
	ok = check(not b.understrike_floors[0].has("room"), "%s: B1 is empty" % what) and ok
	for kind in Practice.WANT:
		var find := find_of(w, b, kind)
		ok = check(not find.is_empty(), "%s: the match rolled a %s" % [what, kind]) and ok
		if not find.is_empty():
			ok = check(not Finds13.floor_of(b, find).has("room") and find.known.is_empty(), "%s: on an empty floor, and nobody knows it" % what) and ok
	ok = check_eq(b.understrike_floors.filter(func(f): return f.get("room", {}).get("type") == "power").size(), 3, "%s: power for two refineries" % what) and ok
	for type in ["workshop", "storage", "barracks"]:
		ok = check(not floor_with(b, type).is_empty(), "%s: a %s" % [what, type]) and ok
	ok = check_eq(w.preview_command(S.cmd(b, "lab13_build", {"floor_id": int(b.understrike_floors[0].id)})), "", "%s: the main lab fits on B1" % what) and ok
	ok = check_eq(SimWorld.CnFacility.facilities(w, 0).size(), 1, "%s: a facility for the packages" % what) and ok
	return ok


func test_the_setup_on_many_maps() -> void:
	var t0 := Time.get_ticks_msec()
	for s in [-1, 1, 2, 3, 4, 5, 6, 7]:
		var w := match_of(s)
		_setup_ok(w, "seed %d" % s)
		var p: Dictionary = w.sys_state.network13.practice
		if p.has("s6"):
			print("    seed %d: %d ms, bunker 2 at %s, finds %s, workers %s, cr %d stock %s" % [s, Time.get_ticks_msec() - t0, base(w).cell, w.sys_state.finds13.finds.values().map(func(f): return [f.kind, f.where, U._floor(base(w), int(f.floor_id)).get("origin", "-")]),
				w.sys_state.people13[int(base(w).id)].cohorts.keys().map(func(k): return "%s %d" % [k, w.sys_state.people13[int(base(w).id)].cohorts[k].size()]), w.factions[0].credits, w.factions[0].stock])
		t0 = Time.get_ticks_msec()


# ---------------------------------------------------------------- the play list, driven by orders
var last := {}          # credits after the last tick
var busy := false       # an order was given for the next tick
var taken := {}         # {find id: what its rock has given}
var do_props := 0       # cracks shored up
var marks: Array = []   # [tick, what], printed at the end


func _mark(w: SimWorld, what: String) -> void:
	marks.append("%s %d s" % [what, w.tick / 20])


## Everything that must add up, now.
func _books(w: SimWorld) -> Array:
	var bad: Array = Network13.count_check(w)
	bad.append_array(Stock13.check(w))
	bad.append_array(Spoil13.check(w))
	for key in Refine13.KEYS:   # what left the rock lies on a pile, is in the works, or was refined
		var out := 0
		for find in w.sys_state.finds13.finds.values():
			if String(C6.KINDS[find.kind].material) == key:
				if not String(find.state) in ["filled", "lost"]:   # there the rest is given up: what came out before stays the sum
					taken[int(find.id)] = int(find.amount) * (_tiles(find) - int(find.cut)) / _tiles(find) - int(find.left)
				out += int(taken.get(int(find.id), 0))
		var step := int(C6.LINES["quartz" if key == "quartz" else "cell"].step)
		var got := step * Refine13.booked(w, 0, "made", key)
		for rec in w.sys_state.refine13.values():
			got += int(rec.raw[key])
			for plant in rec.plants.values():
				if String(C6.LINES[plant.line].raw) == key:
					got += int(plant.batch)
		if got != out:
			bad.append("%s: %d left the rock, %d accounted for" % [key, out, got])
	return bad


static func _tiles(find: Dictionary) -> int:
	var size := C6.size_of(String(find.kind))
	return size.x * size.y


func _step(w: SimWorld) -> bool:
	var had := int(w.factions[0].credits)
	w.step()
	evs.append_array(w.events.filter(func(ev): return String(ev.type).contains("13") or String(ev.type).begins_with("Understrike")))
	var bad := _books(w)
	if not busy and int(w.factions[0].credits) < had:
		bad.append("credits fell from %d to %d without an order" % [had, int(w.factions[0].credits)])
	busy = false
	return bad.is_empty() or check(false, "the books broke at tick %d: %s" % [w.tick, str(bad.slice(0, 4))])


## One order of the player: allowed, carried out, and paid exactly (`cost`: ore and timber to the unit, credits less the tick's income).
func _do(w: SimWorld, cmd: Dictionary, why: String, cost := {}) -> bool:
	cmd.issuer = 0
	if not check_eq(w.preview_command(cmd), "", "%s is allowed" % why) or not check(bool(w.submit(cmd).ok), "%s is queued" % why):
		return false
	var had := S.money(w)
	busy = true
	if not _step(w):
		return false
	var now := S.money(w)
	for k in ["ore", "timber"]:
		check_eq(int(had[k]) - int(now[k]), int(cost.get(k, 0)), "%s: %s paid" % [why, k])
	check(int(cost.get("credits", 0)) - (int(had.credits) - int(now.credits)) in range(0, 20), "%s: %d credits of %d" % [why, int(had.credits) - int(now.credits), int(cost.get("credits", 0))])
	return check_eq(rejected_reason(w.events), "", "%s is carried out" % why)


## A crack in the rock stops the crews until the player pays for props ("Approve Shoring").
func _shore(w: SimWorld) -> void:
	var b := base(w)
	for floor in b.understrike_floors:
		for work in floor.get("works", []):
			if String(work.state) == "fault":
				do_props += 1
				_do(w, S.cmd(b, "understrike_work_decision", {"floor_id": int(floor.id), "work_id": int(work.id), "choice": "approve"}), "props", Works.shoring_cost(floor))


func _until(w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		if w.tick % 40 == 0:
			_shore(w)
		if not _step(w):
			return false
	if not done.call():
		var b := base(w)
		print("    stuck: %s | lab %s | finds %s | refineries %s | party %s | works %s" % [why, str(w.sys_state.lab13.labs.get(int(b.id))),
			str(Finds13.page(w, 0, int(b.id)).map(func(r): return [r.kind_look, r.state, r.get("percent_left"), r.machines])), str(Refine13.page(w, 0, int(b.id))),
			str(w.sys_state.network13.practice.s6), str(b.understrike_floors.map(func(f): return f.get("works", []).filter(func(k): return k.state != "done")))])
	return check(done.call(), "%s: not after %d ticks" % [why, limit])


func _saw(type: String, fields := {}) -> bool:
	return evs.any(func(ev): return String(ev.type) == type and fields.keys().all(func(k): return ev.get(k) == fields[k]))


func _machine(w: SimWorld, b: Dictionary, def: String) -> int:
	for m in Finds13.machines(w, b):
		if String(m.def) == def:
			return int(m.id)
	return -1


## The order for a refinery at the first place of this bunker where one fits.
func _refinery_order(w: SimWorld, b: Dictionary) -> Dictionary:
	for floor in b.understrike_floors:
		if String(floor.get("room", {}).get("type", "")) in ["power", "barracks"]:
			for y in [-5, -6]:
				for x in range(2, 8):
					var cmd := S.cmd(b, "understrike_plan", {"floor_id": int(floor.id), "kind": "wing", "template": "refinery", "x": x, "y": y})
					if w.preview_command(cmd) == "":
						return cmd
	return {}


func _wings(b: Dictionary) -> Array:
	return Refine13._wings(b)


func _geo(w: SimWorld, b: Dictionary) -> Dictionary:
	var addons: Array = w.sys_state.lab13.labs.get(int(b.id), {}).get("addons", [])
	return {} if addons.is_empty() else addons[0]


func _research(w: SimWorld, b: Dictionary, slot: String, project: String, cost: Dictionary) -> bool:
	return _do(w, S.cmd(b, "lab13_research", {"slot": slot, "project": project}), "research " + project, cost)


func _prove(w: SimWorld, b: Dictionary, find: Dictionary) -> bool:
	var slot := str(int(_geo(w, b).id))
	for level in [1, 2]:
		if not _research(w, b, slot, "sample:%d:%d" % [int(find.id), level], C6.SAMPLE_TESTS["first" if level == 1 else "full"].cost) \
				or not _until(w, func(): return int(find.identity[0]) == level, 3000, "test %d of the %s" % [level, find.kind]):
			return false
	_mark(w, "%s proved" % find.kind)
	return true


func test_the_whole_play_list() -> void:
	var w := match_of()
	evs = []
	marks = []
	taken = {}
	_walk(w)
	print("    play-06: %s" % ", ".join(marks))
	print("    lost at the end: %s" % str(w.factions[0].stats.get("lost", 0)))


func _walk(w: SimWorld) -> void:
	var b := base(w)
	var id := int(b.id)
	w.run_ticks(21)
	var quartz := find_of(w, b, "quartz_vein")
	var stone := find_of(w, b, "cut_stone")
	var b1: Dictionary = b.understrike_floors[0]
	# 1. survey, the main lab, the machines
	for find in [quartz, stone]:
		if not _do(w, S.cmd(b, "find13_survey", {"floor_id": int(find.floor_id)}), "a survey", C6.SURVEY_COST):
			return
	if not _do(w, S.cmd(b, "lab13_build", {"floor_id": int(b1.id)}), "the main lab", {"credits": 1600, "ore": 300, "timber": 400}):
		return
	for def in ["a_g13_ejector", "a_g13_splitter", "a_g13_cask"]:
		if not _do(w, S.cmd(b, "queue_unit", {"item": def}), def, Content.production(def).cost):
			return
	if not _until(w, func(): return quartz.known.has(0) and stone.known.has(0), 400, "both surveys"):
		return
	_mark(w, "finds seen")
	# 2. samples, the chamber
	for find in [quartz, stone]:
		if not _do(w, S.cmd(b, "find13_sample", {"find_id": int(find.id)}), "a sample"):
			return
	if not _do(w, S.cmd(b, "find13_open", {"find_id": int(quartz.id)}), "open the vein", C6.WINGS.find_chamber.cost):
		return
	if not _until(w, func(): return not w.sys_state.spoil13[id].trips.is_empty(), 1200, "the ejector truck hauls by itself"):
		return
	_mark(w, "truck hauls")
	if not _until(w, func(): return quartz.state == "open", 1800, "the chamber"):
		return
	_mark(w, "chamber open")
	check(w.tick < 2400, "surveys, truck and chamber within the first two minutes: tick %d" % w.tick)
	# 3. two refineries, the add-on lab, Counter-Nanite in the main slot
	for i in 2:
		var plan := _refinery_order(w, b)
		if not check(not plan.is_empty(), "a place for refinery %d" % (i + 1)) or not _do(w, plan, "refinery %d" % (i + 1), C6.WINGS.refinery.cost):
			return
	if not _until(w, func(): return w.preview_command(S.cmd(b, "lab13_addon", {"addon_type": "geology"})) == "", 3000, "the main lab stands and works"):
		return
	_mark(w, "main lab")
	if not _do(w, S.cmd(b, "lab13_addon", {"addon_type": "geology"}), "the geology lab", C6.ADDONS.geology.first) \
			or not _research(w, b, "main", "g7_counter_nanite", {"credits": 6000, "ore": 1500}):
		return
	if not _until(w, func(): return _geo(w, b).phase == "done", 1600, "the geology lab"):
		return
	_mark(w, "geology lab")
	if not _do(w, S.cmd(b, "understrike_move_infantry", {"floor_id": int(b1.id)}), "guards for the lab floor"):
		return
	# 4. what it is, and the splitter at work
	if not _prove(w, b, quartz):
		return
	var splitter := _machine(w, b, "a_g13_splitter")   # with a home it leaves the chamber when it is stopped, and the chamber can be filled
	if not _do(w, S.cmd(b, "network13_set_home", {"carrier_id": splitter}), "a home for the splitter") \
			or not _do(w, S.cmd(b, "find13_work", {"find_id": int(quartz.id), "vehicle_id": splitter}), "the splitter"):
		return
	# 5. the raid
	var s6: Dictionary = w.sys_state.network13.practice.s6
	if not _until(w, func(): return s6.raid in ["storm", "done"], 60, "the party sets out") or not check_eq(String(s6.raid), "storm", "and has a way"):
		return
	_mark(w, "party sent")
	if not _research(w, b, str(int(_geo(w, b).id)), "sample:%d:1" % int(stone.id), C6.SAMPLE_TESTS.first.cost):
		return
	if not _until(w, func(): return b1.has("raid"), 3000, "the raid on the lab floor"):
		return
	_mark(w, "raid on B1")
	check_eq(Lab13.page(w, 0, id).reason, "Raiders are on this floor.", "the lab says why it stands still")
	check(U.infantry_on_floor(b, int(b1.id)).size() >= 4, "the guards stand on B1")
	w_run(w, 200)
	if not check(b1.has("raid"), "guards alone hold the lock") or not _do(w, S.cmd(b, "understrike_secure_sector", {"floor_id": int(b1.id)}), "secure the lab floor"):
		return
	if not _until(w, func(): return not b1.has("raid") and not b1.has("occupied_by") and U.sector_operational(b1), 1200, "the lab floor is ours"):
		return
	_mark(w, "raid beaten")
	if not _until(w, func(): return s6.raid == "done", 3000, "the party goes home"):
		return
	_mark(w, "party gone")
	check(not _saw("Raid13LabHeld"), "no work was lost")
	_second_half(w, b, quartz, stone)
	print("    raid: %s" % str(evs.filter(func(ev): return String(ev.type).begins_with("UnderstrikeSector") or String(ev.type).begins_with("UnderstrikeRaid") or String(ev.type).begins_with("Raid13")).map(func(ev): return ev.type)))


func w_run(w: SimWorld, n: int) -> void:
	var to := w.tick + n
	_until(w, func(): return w.tick >= to, n, "%d ticks" % n)


## 6. to 10.: the ancient site, the casks, the projects, the packages, the filled chamber.
func _second_half(w: SimWorld, b: Dictionary, quartz: Dictionary, stone: Dictionary) -> void:
	var id := int(b.id)
	var geo := str(int(_geo(w, b).id))
	if not _until(w, func(): return int(stone.identity[0]) == 1, 1500, "the first test of the ancient site"):
		return
	if not _research(w, b, geo, "sample:%d:2" % int(stone.id), C6.SAMPLE_TESTS.full.cost):
		return
	var open := S.cmd(b, "find13_open", {"find_id": int(stone.id)})
	check_eq(w.preview_command(open), Finds13.CONFIRM, "a rare find asks first")
	if not _do(w, open.merged({"yes": true}), "open the ancient site", C6.WINGS.find_chamber.cost):
		return
	if not _until(w, func(): return stone.state == "open" and int(stone.identity[0]) == 2, 3000, "the ancient site stands open and is proved"):
		return
	_mark(w, "ancient site open")
	if not _do(w, S.cmd(b, "find13_work", {"find_id": int(stone.id), "vehicle_id": _machine(w, b, "a_g13_cask"), "yes": true}), "the cask carrier"):
		return
	var plants := _wings(b)
	if not check_eq(plants.size(), 2, "two refineries stand") or not _do(w, S.cmd(b, "refine13_set", {"work_id": int(plants[1].work.id), "line": "cell"}), "one opens casks"):
		return
	if not _until(w, func(): return Refine13.booked(w, 0, "made", "quartz") >= 40, 8000, "40 refined quartz"):
		return
	_mark(w, "40 quartz")
	if not _research(w, b, geo, "s6_ground_sensors", {"credits": 600}):
		return
	check_eq(Refine13.booked(w, 0, "used", "quartz"), 40, "the project took its quartz")
	if not _until(w, func(): return w.factions[0].research.done.has("g7_counter_nanite"), 6000, "Counter-Nanite"):
		return
	_mark(w, "Counter-Nanite")
	var kind: String = C6.packages().keys()[0]
	if not _do(w, S.cmd(b, "lab13_package", {"kind": kind}), "a package", C6.packages()[kind].cost) \
			or not _until(w, func(): return int(Lab13.page(w, 0, id).packages.kinds.filter(func(k): return k.kind == kind)[0].stock) == 1, 2000, "the package"):
		return
	if not _do(w, S.cmd(b, "lab13_send", {"kind": kind, "count": 1}), "send it up") or not _until(w, func(): return _saw("Lab13Arrived"), 400, "it arrives"):
		return
	var fac: int = SimWorld.CnFacility.facilities(w, 0)[0]
	check_eq(int(SimWorld.CnFacility.fac(w, fac).stock.get(kind, 0)), 1, "the facility has it")
	_mark(w, "package up")
	if not _until(w, func(): return Refine13.booked(w, 0, "made", "exotics") >= 3, 6000, "three casks opened"):
		return
	_mark(w, "3 casks")
	if not _until(w, func(): return (w.sys_state.lab13.done.get(0, []) as Array).has("s6_ground_sensors"), 2000, "the sensors") \
			or not _research(w, b, geo, "s6_long_tests", {"credits": 1200}):
		return
	if not _do(w, S.cmd(b, "find13_stop", {"find_id": int(quartz.id)}), "the splitter stops"):
		return
	# the chamber is filled with what the trucks brought
	var truck := _machine(w, b, "a_g13_ejector")
	if not _until(w, func(): return w.preview_command(S.cmd(b, "haul13_order", {"vehicle_id": truck, "find_id": int(quartz.id), "on": true})) == "", 1500, "the truck is free"):
		return
	_mark(w, "fill begins")
	if not _do(w, S.cmd(b, "haul13_order", {"vehicle_id": truck, "find_id": int(quartz.id), "on": true}), "fill the chamber") \
			or not _until(w, func(): return quartz.state == "filled", 4000, "the chamber is filled"):
		return
	_mark(w, "chamber filled")
	if _until(w, func(): return (w.sys_state.lab13.done.get(0, []) as Array).has("s6_long_tests"), 4000, "the long tests"):
		_mark(w, "long tests")


func test_the_launcher_starts_this_match() -> void:
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var bat := FileAccess.get_file_as_string(root.path_join("PLAY_G13_S6.bat"))
	if not check(bat != "", "PLAY_G13_S6.bat lies beside the game folder"):
		return
	check(bat.contains("--autostart-options=%s\r\n" % ",".join(OPTIONS)), "it starts with the options of this test")
	check(bat.contains("--autostart-factions=human_a,machine --autostart-stages=10,10"), "and its sides")
	check(bat.contains("docs\\g13\\SLICE6_PLAY.md") and FileAccess.file_exists("res://docs/g13/SLICE6_PLAY.md"), "and names the guide")


## B1 holds the lab and the vein is proved, without the wait.
func _to_the_party(w: SimWorld) -> Dictionary:
	w.run_ticks(21)
	var b := base(w)
	w.cfg.instant_build = true
	do_cmd(w, 0, S.cmd(b, "lab13_build", {"floor_id": int(b.understrike_floors[0].id)}))
	w.run_ticks(13)
	w.cfg.erase("instant_build")
	return b


func test_the_party_comes_three_times_and_then_the_machine_wakes() -> void:
	var w := match_of()
	var b := _to_the_party(w)
	var s6: Dictionary = w.sys_state.network13.practice.s6
	var enemy := func(): return w.entities.values().filter(func(e): return int(e.owner) == 1).size()
	w.run_ticks(1200)
	check_eq(String(s6.raid), "armed", "nobody comes before a find is proved")
	var stood := int(enemy.call())
	var find := find_of(w, b, "quartz_vein")
	Finds13._know(w, 0, find)
	Finds13.set_identity(w, 0, int(find.id), 1)
	w.run_ticks(60)
	check_eq(String(s6.raid), "armed", "a first test alone does not call them")
	Finds13.set_identity(w, 0, int(find.id), 2)
	for party in Practice.TRIES:
		for i in Practice.RESEND + 60:
			if String(s6.raid) == "storm":
				break
			w.step()
		if not check_eq([String(s6.raid), int(s6.tries), s6.ids.size()], ["storm", party + 1, 4], "party %d is on its way" % (party + 1)):
			return
		for id in s6.ids:
			check(Vector2(w.entities[int(id)].pos).distance_to(b.pos) > 15.0, "it starts far from the bunker")
		check(Practice.quiet(w), "the rest of the Machine holds")
		check_eq(int(enemy.call()) - 4, stood, "and has built nothing")
		for id in s6.ids.duplicate():
			w.destroy(int(id), "test", 0)
		w.step()
		check_eq(String(s6.raid), "lost" if party + 1 < Practice.TRIES else "done", "party %d is dead" % (party + 1))
	w.run_ticks(Practice.RESEND + 60)
	check_eq(s6.ids.size(), 0, "no fourth party")
	check(not Practice.quiet(w), "the Machine side plays")
	var orders := 0
	for i in 2400:
		w.step()
		orders += 1 if int(enemy.call()) != stood else 0
	check(orders > 0, "it builds or trains within two minutes")


## What the guide warns of: without guards the raiders keep B1, whose stairs fall in with it, and everything of the lab goes by the clock of the contract.
func test_a_lab_left_alone_is_lost_by_the_clock() -> void:
	var w := match_of()
	var b := _to_the_party(w)
	var b1: Dictionary = b.understrike_floors[0]
	var find := find_of(w, b, "quartz_vein")
	Finds13._know(w, 0, find)
	Finds13.set_identity(w, 0, int(find.id), 2)
	evs = []
	for i in 3000:
		if b1.has("lab_held13"):
			break
		w.step()
	if not check(b1.has("lab_held13"), "with nobody on B1 the raiders hold the lab"):
		return
	check(w.tick < 2400, "within two minutes of the proof")
	check_eq(Raids13S6.page(w, 0, int(b.id)).size(), 1, "and the page counts it down")
	for i in C6.RAID_WRECK_TICKS + 20:
		w.step()
		evs.append_array(w.events)
	check(_saw("Raid13LabHeld") and _saw("Raid13LabWrecked"), "the work is lost, then the lab")
	check(not b1.has("room") and Lab13.page(w, 0, int(b.id)).get("state", "") != "ready", "the hall is empty")
	check(not Practice.quiet(w), "and the Machine side plays on")


func test_the_same_match_runs_the_same_way() -> void:
	var a := match_of()
	var twin := match_of()
	for w in [a, twin]:
		var b := _to_the_party(w)
		var find := find_of(w, b, "quartz_vein")
		Finds13._know(w, 0, find)
		Finds13.set_identity(w, 0, int(find.id), 2)
		w.run_ticks(900)
	check_eq(a.state_hash(), twin.state_hash(), "party and all")


func test_without_its_option_nothing_of_this_practice_is_there() -> void:
	var w := match_of(-1, {"practice13_s6": false})
	check(not w.sys_state.network13.practice.has("s6"), "no party")
	check(not Practice.on(w) and not Practice.quiet(w), "and the Machine side plays from the start")
