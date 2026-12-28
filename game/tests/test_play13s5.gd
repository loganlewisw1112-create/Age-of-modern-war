extends "res://tests/test_base.gd"
## G13 PLAY-05: the slice 5 practice match (practice13_s5, sim/systems/air_practice13.gd) exactly as PLAY_G13_S5.bat starts it: one bunker with all air floors, a
## Machine that sends flights of its own aircraft, and docs/g13/SLICE5_PLAY.md driven by real orders. On every tick the books are counted: units, goods, places
## (Network13.count_check, Stock13.check) and money (each change of a balance has its line in the ledger).

const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Practice5 = preload("res://sim/systems/air_practice13.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const U = preload("res://sim/systems/understrike11.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const DRIVER := "res://tests/support/play13s5_driver.gd"
const LAUNCHER := "res://../PLAY_G13_S5.bat"
const PLAY_LIST := "res://docs/g13/SLICE5_PLAY.md"
const TEN_MINUTES := 12000
const STILL := 1500   # ticks an aircraft outside may stay in one step at one place; one that was sent to a place to wait there (leg "hold") waits until its fuel is low

var evs: Array = []       # every event of the match so far, of the air wing or a refused order
var broken := ""          # the first tick the books did not add up
var purse := {}           # fid -> balances after the last tick
var still := {}           # craft id -> [state act leg, place, since when]
var stuck := {}           # craft id -> what it was stuck at


func _match(ai := true, extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	var sides: Array = []
	for i in 2:   # as main.gd reads --autostart-factions and --autostart-stages
		var s: Dictionary = c.sides[0].duplicate(true)
		s.merge({"faction": ["human_a", "machine"][i], "ai": i != 0 and ai, "team": i, "name": ["You", "Autonomous AI"][i], "stage": 10}, true)
		sides.append(s)
	c.sides = sides
	c.victory = "endless"
	for k in ["network13", "practice13", "airwing13", "practice13_s5"]:
		c[k] = true
	c.merge(extra, true)
	evs = []
	broken = ""
	purse = {}
	still = {}
	stuck = {}
	return SimWorld.new_match(c)


func _bunker(w: SimWorld) -> Dictionary:
	return w.entities[int(_wing(w)[0].bunker)]


## Every aircraft of the player's, by id.
func _wing(w: SimWorld) -> Array:
	var all: Dictionary = w.sys_state[AirWing13.KEY].crafts
	return AirWing13._ids(all).map(func(id): return all[id])


func _s5(w: SimWorld) -> Dictionary:
	return w.sys_state.network13.practice.s5


func _factory(w: SimWorld, type: String) -> Dictionary:
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if String(f.type) == type:
			return f
	return {}


func _balances(w: SimWorld) -> Dictionary:
	var out := {}
	for fid in w.factions:
		out[fid] = (w.factions[fid].stock as Dictionary).duplicate()
		out[fid].credits = w.factions[fid].credits
	return out


## One tick, then the books.
func _step(w: SimWorld) -> void:
	w.step()
	for ev in w.events:
		if String(ev.type).begins_with("Air") or ev.type == "CommandRejected":
			evs.append(ev)
	var now := _balances(w)
	if broken == "":
		var bad: Array = Network13.count_check(w)
		bad.append_array(Stock13.check(w))
		for ev in w.events:   # combat runs after the air wing: what was shot down in this tick leaves its books at the next
			if ev.type == "EntityDestroyed":
				bad = bad.filter(func(l): return not String(l).contains(" %d " % int(ev.id)))
		if not purse.is_empty():
			var due := purse
			for ev in w.events:
				if ev.type == "LedgerChanged":
					for key in ev.delta:
						due[ev.faction][key] = int(due[ev.faction].get(key, 0)) + int(ev.delta[key])
			for fid in now:
				for key in now[fid]:
					if int(now[fid][key]) != int(due[fid].get(key, 0)):
						bad.append("side %d: %s is %d, the ledger says %d" % [fid, key, int(now[fid][key]), int(due[fid].get(key, 0))])
		if not bad.is_empty():
			broken = "tick %d: %s" % [w.tick, bad[0]]
	purse = now
	for c in _wing(w):
		var id := int(c.id)
		if String(c.state) != "out" or not w.entities.has(id) or c.act == "mission" and c.leg == "hold":
			still.erase(id)
			continue
		var what := "%s %s" % [c.act, c.leg]
		var at := Vector2(w.entities[id].pos)
		if not still.has(id) or still[id][0] != what or at.distance_to(still[id][1]) > 1.0:
			still[id] = [what, at, w.tick]
		elif w.tick - int(still[id][2]) > STILL:
			stuck[id] = "%s: %s at %s since tick %d" % [c.type, what, at, still[id][2]]


func _until(w: SimWorld, n: int, what: String, done: Callable) -> bool:
	for i in n:
		if done.call():
			return true
		_step(w)
	return check(done.call(), "%s within %d ticks" % [what, n])


func _do(w: SimWorld, cmd: Dictionary, what: String) -> bool:
	cmd.issuer = 0
	if not check_eq(w.preview_command(cmd), "", "%s is allowed" % what) or not check(bool(w.submit(cmd).ok), "%s is given" % what):
		return false
	var n := evs.size()
	_step(w)
	return check(not evs.slice(n).any(func(ev): return ev.type == "CommandRejected" and int(ev.issuer) == 0), "%s is carried out" % what)


func _floor_order(w: SimWorld, type: String, order: String, extra := {}) -> Dictionary:
	var f := _factory(w, type)
	return {"type": order, "building_id": int(_bunker(w).id), "floor_id": int(f.id)}.merged(extra)


func _count(type: String, id := -1) -> int:
	return evs.filter(func(ev): return ev.type == type and (id < 0 or int(ev.get("id", -1)) == id)).size()


func _hp(w: SimWorld, fid: int) -> float:
	var sum := 0.0
	for b in w.buildings_of(fid):
		sum += float(b.hp)
	return sum


## In its hangar place with full tanks and racks, and not on the list for repair (scratches are left).
func _fit(w: SimWorld, c: Dictionary) -> bool:
	return int(c.owner) == 0 and w.sys_state[AirWing13.KEY].crafts.has(int(c.id)) and c.state == "stowed" and Craft13.full(c) and not c.has("repair")


func _launcher_args() -> Array:
	for l in FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../PLAY_G13_S5.bat")).split("\n"):
		if l.begins_with("start "):
			return Array(l.get_slice(" -- ", 1).strip_edges().split(" ", false))
	return []


# ----------------------------------------------------------------
func test_the_launcher_starts_this_match() -> void:
	var args := _launcher_args()
	if not check(args.has("--autostart"), "the launcher's line is there: %s" % [args]):
		return
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", DRIVER, "--"] + args, out, true)
	var got := {}
	for l in "".join(out).split("\n"):
		if l.begins_with("PLAY {"):
			got = JSON.parse_string(l.trim_prefix("PLAY ").strip_edges())
	if not check(got.has("hash"), "the game comes up: %s" % "".join(out).right(600)):
		return
	check_eq([got.human, got.machine, got.ai], ["human_a", "machine", true], "Human A against a live Machine")
	var w := _match()
	w.run_ticks(int(got.tick))
	check_eq(String(got.hash), w.state_hash(), "and it is the match the tests below play")


func test_the_scene() -> void:
	var w := _match()
	_step(w)
	var a := _bunker(w)
	var types: Array = a.understrike_floors.map(func(f): return String((f.get("room", {}) as Dictionary).get("type", "")))
	for type in C5.ORDER:
		check_eq(types.count(type), 1, "one %s floor" % type)
	var tube := AirTube13.tube_of(w, int(a.id))
	check(w.entities.has(int(tube.portal)) and w.entities.has(int(tube.pad)), "tube, portal and pad")
	for type in Practice5.CRAFTS:
		var f := _factory(w, type)
		check_eq(AirWing13.crafts_of(w, int(f.id)).size(), int(Practice5.CRAFTS[type]), "%s: its aircraft" % type)
		check_eq(AirWing13.floor_off(w, f), "", "%s works from the start" % type)
	for c in _wing(w):
		check(Craft13.full(c), "%s %d is fuelled and armed" % [c.type, c.id])
	check(AirWing13.Furies13.floor_of(w, int(_drone_floor(w).id)).stock.hash() == Practice5.DRONES.hash(), "the drones are in the store")
	var racks: Array = AirWing13.Stores13.page(w, int(a.id), 0).get("racks", [])
	check_eq(racks.size(), 4, "four weapons racks")
	for row in racks:
		check_eq(int(row.ammo), int(row.cap), "%s: a full weapons rack" % row.type)
	check_eq(w.buildings_of(0, "a_radar_station").size(), 1, "a radar station")
	check(not _s5(w).is_empty() and w.entities.has(int(_s5(w).rail)) and w.entities.has(int(_s5(w).cell)), "the Machine's launch rail and assembler")
	check(w.buildings_of(1, U.ENTRANCE).is_empty(), "the Machine has no bunker")
	check_eq(String(w.sys_state.network13.practice.cave_in), "done", "no cave-in in this practice")
	_until(w, 700, "an aircraft comes up the tube without an order of the player", func(): return evs.any(func(ev): return ev.type == "AirLaunched" and ev.craft == "wyvern"))
	check_eq(broken, "", "the books")
	var plain := _match(true, {"practice13_s5": false})
	check(not plain.sys_state.network13.practice.has("s5"), "without the rule there is no such opponent")


func _drone_floor(w: SimWorld) -> Dictionary:
	for floor in _bunker(w).understrike_floors:
		if String((floor.get("room", {}) as Dictionary).get("type", "")) == "air_furies":
			return floor
	return {}


## Runs the steps of several aircraft side by side. plans: {name: [[what, order or {}, done, limit], ...]}; an order may be a Callable that makes it.
func _play(w: SimWorld, plans: Dictionary, craft: Dictionary) -> void:
	var at := {}
	for name in plans:
		at[name] = [0, -1]   # step, tick it began
	var open := plans.size()
	while open > 0:
		open = 0
		for name in plans:
			var st: Array = at[name]
			if st[0] >= plans[name].size():
				continue
			open += 1
			var step: Array = plans[name][st[0]]
			if st[1] < 0:
				st[1] = w.tick
				var cmd: Dictionary = (step[1] as Callable).call() if step[1] is Callable else step[1]
				if not cmd.is_empty() and not _do(w, cmd, "%s: %s" % [name, step[0]]):
					st[0] = 99
					continue
			if (step[2] as Callable).call():
				st[0] += 1
				st[1] = -1
			elif w.tick - int(st[1]) > int(step[3]):
				var c: Dictionary = craft.get(name, {})
				check(false, "%s: %s within %d ticks. It is at: %s, hp %s, loads %s, fuel %s, %s" % [name, step[0], step[3], c.get("state"), Craft13.unit_of(w, c).get("hp") if not c.is_empty() else "", c.get("am"), c.get("fuel"), c.get("repair")])
				st[0] = 99
		_step(w)


## The play list: one aircraft of each type is built, loaded, sent up, fights, comes home, is refitted and goes up again, while the Machine raids. Then the
## match goes on by itself to ten minutes, and at the end all are called home.
func test_every_aircraft_goes_the_whole_way_and_ten_minutes_run_clean() -> void:
	var w := _match()
	_step(w)
	var a := _bunker(w)
	var old := {}
	for c in _wing(w):
		old[int(c.id)] = true
	for type in ["air_basilisk", "air_seraph"]:   # by themselves they would do the work before the new ones are there
		_do(w, _floor_order(w, type, "air_auto", {"on": false}), type + ": not by themselves")
	var new := {}
	_do(w, _floor_order(w, "air_seraph", "air_hangar"), "the Seraph's build-and-storage module")
	if not _until(w, 6000, "the module is built", func(): return int(_factory(w, "air_seraph").halls) > 0):
		return
	for type in Practice5.CRAFTS:
		var had := int(w.factions[0].credits)
		_do(w, _floor_order(w, type, "air_build", {"count": 1}), "build one: " + type)
		var price := int(C5.craft(String(C5.factory(type).craft)).cost.credits)
		check(had - int(w.factions[0].credits) >= price - 100, "%s is paid at the order (%d of %d)" % [type, had - int(w.factions[0].credits), price])
	for type in Practice5.CRAFTS:
		var fresh := func(): return AirWing13.crafts_of(w, int(_factory(w, type).id)).filter(func(c): return not old.has(int(c.id)))
		if not _until(w, 2500, type + ": the new one is built", func(): return not fresh.call().is_empty()):
			return
		new[type] = fresh.call()[0]
	var by: Dictionary = new.air_basilisk
	var se: Dictionary = new.air_seraph
	var gr: Dictionary = new.air_gryphon
	var wy: Dictionary = new.air_wyvern
	var fly := func(c: Dictionary, kind: String, extra := {}): return {"type": "air_mission", "craft_ids": [int(c.id)], "kind": kind}.merged(extra)
	var home := func(c: Dictionary): return {"type": "air_home", "craft_ids": [int(c.id)], "way": ""}
	var rail: Dictionary = w.entities[int(_s5(w).rail)]
	var mid := Vector2(w.map.w, w.map.h) / 2.0
	var zone := Vector2(a.pos) + (mid - Vector2(a.pos)).normalized() * 18.0
	var squad: Array = U.bunked_infantry(a).slice(0, 6).map(func(u): return int(u.id))
	var hurt: Array = []
	var F: Dictionary = AirWing13.Furies13.floor_of(w, int(_drone_floor(w).id))
	var harpies := int(F.stock.harpy)
	var foe_hp := [_hp(w, 1)]
	var drone := func(order: String, extra := {}): return {"type": order, "building_id": int(a.id), "floor_id": int(F.id), "drone": "harpy"}.merged(extra)
	var raider := func() -> Dictionary:
		for id in _s5(w).out:
			if w.entities.has(int(id)) and not bool(_s5(w).out[id].home) and w.preview_command(fly.call(by, "intercept", {"target_id": int(id), "issuer": 0})) == "":
				return w.entities[int(id)]
		return {}
	var launched := func(c: Dictionary, n: int): return func(): return c.state == "out" and _count("AirLaunched", int(c.id)) == n
	var refit := func(c: Dictionary): return func(): return _fit(w, c)
	_play(w, {
		"Furies": [
			["a salvo of six Harpies at the Machine's launch rail", drone.call("air_drone_launch", {"count": 6, "target": Vector2(rail.pos)}), func(): return _hp(w, 1) < foe_hp[0], 3000],
			["six more ordered", drone.call("air_drone_build", {"count": 1}), func(): return int(F.stock.harpy) >= harpies, 3000],
			["the next salvo", drone.call("air_drone_launch", {"count": 6, "target": Vector2(rail.pos)}), func(): return _count("AirDroneLaunched") >= 12, 1500]],
		"Wyvern": [
			["ready", {}, refit.call(wy), 1500],
			["up the tube at the Machine's base", fly.call(wy, "strike", {"target": Vector2(rail.pos)}), launched.call(wy, 1), 1500],
			["it fires its missiles", {}, func(): return int(wy.am.missiles) < 4, 1500],
			["home", home.bind(wy), refit.call(wy), 4000],
			["up again", fly.call(wy, "patrol", {"target": zone}), launched.call(wy, 2), 1500]],
		"Gryphon": [
			["ready", {}, refit.call(gr), 1500],
			["six of the squad board", {"type": "air_load", "craft_ids": [int(gr.id)], "troop_ids": squad}, func(): return (gr.unit.get("cargo", []) as Array).size() == 6, 600],
			["it sets them down in the field", fly.call(gr, "drop", {"target": zone, "mode": "land"}), func(): return squad.all(func(id): return w.entities.has(id)), 2500],
			["it picks up who still stands", func(): return fly.call(gr, "extract", {"target": zone, "unit_ids": squad.filter(func(id): return w.entities.has(id))}), func(): return not (Craft13.unit_of(w, gr).get("cargo", []) as Array).is_empty(), 2500],
			["home", home.bind(gr), refit.call(gr), 4000],
			["up again", fly.call(gr, "move", {"target": zone}), launched.call(gr, 2), 1500]],
		"Seraph": [
			["ready", {}, refit.call(se), 1500],
			["two soldiers are down in the field and it fetches them", func():
				for i in 2:
					hurt.append(w.spawn_unit("rifleman", 0, zone + Vector2(3 + i, 6)))
					w.entities[hurt[i]].hp = 0.0
					SimWorld.Medical.on_zero_hp(w, w.entities[hurt[i]])
				return fly.call(se, "medevac", {"target": Vector2(w.entities[hurt[0]].pos)}), func(): return not AirWing13.Seraph13.patients(w, se).is_empty(), 3000],
			["home to the hospital floor", home.bind(se), func(): return _fit(w, se) and AirWing13.Hospital13.units(w).size() > 0, 4000],
			["up again", fly.call(se, "move", {"target": zone}), launched.call(se, 2), 1500]],
		"Basilisk": [
			["ready", {}, refit.call(by), 1500],
			["a raider comes in sight", {}, func(): return not raider.call().is_empty(), 4000],
			["shot off its rail at the raider", func(): return fly.call(by, "intercept", {"target_id": int(raider.call().id)}), func(): return by.state == "out", 600],
			["it fires", {}, func(): return int(by.am.missiles) < 4 or int(by.am.gun) < 200, 1500],
			["home", home.bind(by), refit.call(by), 4000],
			["up again", fly.call(by, "patrol", {"target": Vector2(a.pos)}), func(): return by.state == "out", 1500]],
	}, {"Wyvern": wy, "Gryphon": gr, "Seraph": se, "Basilisk": by})
	check(w.tick < TEN_MINUTES, "all this within ten minutes (tick %d)" % w.tick)
	for type in ["air_basilisk", "air_seraph"]:
		_do(w, _floor_order(w, type, "air_auto", {"on": true}), type + ": by themselves again")
	while w.tick < TEN_MINUTES:
		_step(w)
	for type in ["air_basilisk", "air_seraph"]:
		_do(w, _floor_order(w, type, "air_auto", {"on": false}), type + ": stay in")
	var out: Array = _wing(w).filter(func(c): return w.preview_command(home.call(c).merged({"issuer": 0})) == "").map(func(c): return int(c.id))
	if not out.is_empty():
		_do(w, {"type": "air_home", "craft_ids": out, "way": ""}, "all home")
	_until(w, 4000, "all of them are back in the bunker", func(): return _wing(w).all(func(c): return Craft13.below(c)))
	check_eq(broken, "", "units, goods and money add up on every tick")
	check_eq(stuck, {}, "no aircraft got stuck")
	check_eq(evs.filter(func(ev): return ev.type == "AirCraftLost" and String(ev.cause) == "crashed").size(), 0, "none ran out of fuel on the way home")
	check(w.entities.has(int(a.id)), "the bunker stands")


## The Machine's flights: they come, hit something, lose aircraft, buy new ones for their own money, and aim only at what their side sees.
func test_the_opponent_flies_attacks_and_does_not_cheat() -> void:
	var w := _match()
	_step(w)
	var s := _s5(w)
	var sees := {}
	var aimed := {}
	var blind: Array = []
	var first := -1
	var nearest := INF
	var own := 0.0
	var harm := 0.0
	var start := _balances(w)
	var paid := 0
	var gained := 0
	var a := _bunker(w)
	var tube := AirTube13.tube_of(w, int(a.id))
	var base := Vector2(w.entities[int(s.rail)].pos)
	var works: int = w.buildings_of(1).size()
	var legs := {}       # flight -> the place it looks at first
	var back := false    # one of them came home
	var hurt := {}       # part of the bunker above the ground -> hit, mended
	var healed := 0
	while w.tick < 9000:
		_step(w)
		for ev in w.events:
			if ev.type == "LedgerChanged" and int(ev.faction) == 1:
				paid -= mini(0, int(ev.delta.get("credits", 0)))
				gained += maxi(0, int(ev.delta.get("credits", 0)))
		if w.tick % Practice5.LOOK == 0:
			sees = {}
			for t in w.visible_enemies(1):
				sees[int(t.id)] = true
		var hp := _hp(w, 0)
		harm += maxf(0.0, own - hp) if own > 0.0 else 0.0
		own = hp
		for part in [int(tube.portal), int(tube.pad)]:
			if w.entities.has(part):
				if w.entities[part].hp < w.entities[part].max_hp:
					hurt[part] = "hit"
				elif hurt.has(part):
					hurt[part] = "mended"
		healed = maxi(healed, AirWing13.Hospital13.units(w).size())
		for id in s.out:
			if not w.entities.has(int(id)):
				continue
			if w.tick - int(s.out[id].at) <= 1 and not bool(s.out[id].home):
				legs[int(s.sent)] = int(s.out[id].leg)
			back = back or bool(s.out[id].home) and Vector2(w.entities[int(id)].pos).distance_to(base) < 8.0
			if first < 0:
				first = w.tick
			for b in w.buildings_of(0):
				nearest = minf(nearest, Vector2(w.entities[int(id)].pos).distance_to(b.pos))
			var o: Dictionary = w.entities[int(id)].order
			if String(o.get("type", "")) == "attack" and int(aimed.get(id, -1)) != int(o.target_id):
				aimed[id] = int(o.target_id)
				if w.tick % Practice5.LOOK == 1 and not sees.has(int(o.target_id)):   # at other ticks it is the aircraft's own answer to a shot
					blind.append([w.tick, id, o.target_id])
	check(first >= Practice5.FIRST and first <= Practice5.FIRST + Practice5.LOOK, "the first flight sets out after 45 seconds (tick %d)" % first)
	check_eq(int(s.sent), 4, "one flight every 130 seconds")
	check(nearest < 8.0, "they come to the player's base (%.1f tiles)" % nearest)
	check(aimed.size() >= 4, "they attack (%d of them)" % aimed.size())
	check(harm > 100.0, "and do harm (%.0f)" % harm)
	check_eq(blind, [], "only what their side sees")
	check(not aimed.values().has(int(a.id)), "never the bunker's entrance: with that all is lost")
	check_eq(legs.size(), 4, "four flights seen off")
	check_eq({legs.get(1): 0, legs.get(2): 0, legs.get(3): 0, legs.get(4): 0}.size(), 4, "each looks at another place first %s" % [legs])
	check(back, "who is not shot down flies home")
	check_eq(w.buildings_of(1).size(), works, "the Machine's own AI holds still: it builds nothing")
	check(hurt.values().has("mended"), "portal or pad is hit and mended %s" % [hurt])
	check(_count("AirScramble") > 0, "the Basilisks go up by themselves")
	check(healed > 0, "wounded lie in the hospital (%d)" % healed)
	check(paid > 0, "they buy new ones (%d credits)" % paid)
	check_eq(int(w.factions[1].credits), int(start[1].credits) + gained - paid, "for their own money")
	var late := evs.filter(func(ev): return ev.type == "CommandRejected" and int(ev.issuer) == 1).size()
	check(late <= 8, "their orders are valid; only a few come too late, for a target that fell in the same tick (%d)" % late)
	check_eq(broken, "", "the books")


## Seen on the Furies floor: "Weapons rack 156/160 - It waits for the weapons lift", for good: a load is a whole frame, and less than one was missing.
func test_a_rack_that_lacks_less_than_a_frame_waits_for_nothing() -> void:
	var w := _match(false)
	_step(w)
	var S = AirWing13.Stores13
	var id := int(_drone_floor(w).id)
	var B: Dictionary = S.of(w, int(_bunker(w).id))
	var line := func(short: int) -> String:
		B.racks[id].ammo = int(C5.stores("racks").air_furies) - short
		for row in S.page(w, int(_bunker(w).id), 0).racks:
			if int(row.floor_id) == id:
				return String(row.wait)
		return "no row"
	check_eq(line.call(S.rule("frame") - 1), "", "less than one load is missing")
	check(line.call(S.rule("frame")) != "", "a whole one is missing: it says why it is not there")


## Seen on the Deep Stores: "B10" ran into the floor's name, which began where one digit ends.
func test_the_name_of_floor_ten_begins_beside_its_number() -> void:
	var View = load("res://presentation/view/under_floor_view.gd")
	var font: Font = load("res://presentation/ui5/kit/ui_kit.gd").font(true)
	for i in [0, 8, 9, 14]:
		check(View.name_x(i) >= font.get_string_size("B%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 8.0, "B%d: the name is clear of the number" % (i + 1))
	check_eq(View.name_x(3), 60.0, "a floor with one digit is drawn as before")


## Long enough for both sides to look anew.
func _look(w: SimWorld) -> void:
	for i in 10:
		_step(w)


## What a flight picks: only what its side sees, only near by, and never the bunker's entrance.
func test_what_a_raider_aims_at() -> void:
	var w := _match(false)
	_step(w)
	var s := _s5(w)
	var a := _bunker(w)
	var over: Dictionary = w.entities[w.spawn_unit("m_stinger", 1, a.pos)]
	over.hp = 5000.0   # it stays up for the test
	_look(w)
	var sight := float(Content.unit("m_stinger").sight)
	check(w.visible_enemies(1).any(func(t): return int(t.id) == int(a.id)), "it sees the entrance under it")
	check(Practice5._prey(w, s, over) != int(a.id), "and lets it be")
	var home: Dictionary = w.entities[w.spawn_unit("m_stinger", 1, Vector2(w.map.w, w.map.h) / 2.0)]
	_look(w)
	check(not w.visible_enemies(1).is_empty(), "the other one still sees the base")
	check_eq(Practice5._prey(w, s, home), -1, "one far away does not aim at that")
	w.destroy(int(over.id), "test")
	var man: Dictionary = w.entities[w.spawn_unit("rifleman", 0, Vector2(home.pos) + Vector2(sight + 1.7, 0))]
	_look(w)
	if check(not w.visible_enemies(1).any(func(t): return int(t.id) == int(man.id)), "a soldier just out of its sight"):
		check_eq(Practice5._prey(w, s, home), -1, "is not aimed at")
	man.pos = Vector2(home.pos) + Vector2(3, 0)
	_look(w)
	check_eq(Practice5._prey(w, s, home), int(man.id), "one it sees is")


func test_the_same_match_twice_and_saved_in_a_raid() -> void:
	var w := _match()
	var x := _match()
	for i in 6:
		w.run_ticks(200)
		x.run_ticks(200)
		check_eq(w.state_hash(), x.state_hash(), "the same at tick %d" % w.tick)
	check(not _s5(w).out.is_empty(), "a flight is out")
	var path := "user://test_play13s5.sav"
	check_eq(SaveSystem.save(w, path), "", "saved")
	var back: SimWorld = SaveSystem.load(path)
	if check(back != null, "loaded"):
		w.run_ticks(900)
		back.run_ticks(900)
		check_eq(back.state_hash(), w.state_hash(), "the loaded one goes on the same way")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Seen in the first match: five Basilisks over one portal pushed each other off the point where the lift is asked for, and circled until their tanks were empty.
func test_six_come_home_over_one_door() -> void:
	_all_home("air_basilisk", 6, "tube", 2400)


func test_four_gryphons_come_home_over_the_pad() -> void:
	_all_home("air_gryphon", 4, "pad", 3600)


func test_six_wyverns_come_home_over_the_tube() -> void:
	_all_home("air_wyvern", 6, "tube", 3600)


## `n` of one floor go out to one place and are called home at once: all are in within `limit` ticks, none is lost, and one that waits its turn says why.
func _all_home(type: String, n: int, way: String, limit: int) -> void:
	var w := _match(false)
	_step(w)
	_s5(w).next = 1 << 30
	var f := _factory(w, type)
	_do(w, _floor_order(w, type, "air_auto", {"on": false}), "not by themselves")
	while AirWing13.crafts_of(w, int(f.id)).size() < n:
		Craft13.add(w, f, String(C5.factory(type).craft), AirWing13.free_place(w, f))
	var all: Array = AirWing13.crafts_of(w, int(f.id))
	var ids: Array = all.map(func(c): return int(c.id))
	_do(w, {"type": "air_mission", "craft_ids": ids, "kind": "move", "target": Vector2(_bunker(w).pos) + Vector2(12, 12)}, "all go up")
	_until(w, 6000, "all %d are out" % n, func(): return all.all(func(c): return c.state == "out" and c.leg == "hold"))
	_do(w, {"type": "air_home", "craft_ids": ids, "way": way}, "all home")
	var began := w.tick
	var mute := {}   # craft id -> ticks it has waited without a word
	var most := 0
	var said := false
	while w.tick - began < limit and not all.all(func(c): return Craft13.below(c)):
		_step(w)
		for c in all:
			var id := int(c.id)
			var waits: bool = c.state == "out" and c.act == "home" and int(c.book) < 0 and c.has("aim") and Vector2(w.entities[id].pos).distance_to(c.aim.at) <= Craft13.ASIDE
			mute[id] = int(mute.get(id, 0)) + 1 if waits and String(c.why) == "" else 0
			most = maxi(most, int(mute[id]))
			said = said or waits and String(c.why) != ""
	check(all.all(func(c): return Craft13.below(c)), "all %d are in within %d ticks: %s" % [n, limit, all.map(func(c): return [c.state, c.act, c.why])])
	check(said, "one that waits says why")
	check(most <= Craft13.COME_IN, "without a word is only who flies the last tiles to the door (%d ticks)" % most)
	check_eq(_count("AirCraftLost"), 0, "none is lost")
	check_eq(broken, "", "the books")


## The Basilisks go up for whatever comes near the bunker, also on the side away from their own portal.
func test_the_basilisks_hunt_on_the_far_side_too() -> void:
	var w := _match(false)
	_step(w)
	_s5(w).next = 1 << 30
	var a := _bunker(w)
	var f := _factory(w, "air_basilisk")
	var ramp := Vector2(w.entities[int(AirWing13.Basilisk13.ramp(w, int(f.id)).portal)].pos)
	var far := Vector2(a.pos) + (Vector2(a.pos) - ramp).normalized() * 24.0
	check(far.distance_to(ramp) > float(C5.wing_rule("scramble")) + 6.0, "far from the portal (%.0f tiles)" % far.distance_to(ramp))
	var foe := w.spawn_unit("m_harrier", 1, far)
	w.entities[foe].max_hp = 5000.0
	w.entities[foe].hp = 5000.0
	_until(w, 2000, "a Basilisk fires at it", func(): return AirWing13.crafts_of(w, int(f.id)).any(func(c): return int(c.am.missiles) < 4))
