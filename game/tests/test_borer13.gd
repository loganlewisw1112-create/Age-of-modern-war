extends "res://tests/rail13_base.gd"
## G13 slice 4 DEF-05 and DEF-06: a borer's parts wear where it is hit, a broken part takes its use away until a workshop has made it whole, and a borer at
## work is heard as far as its class and its mode say. Every order with its refusals; with the slice 4 rule off nothing of it exists.

const Parts = preload("res://sim/systems/borer_parts13.gd")
const Signature13 = preload("res://sim/systems/signature13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Damage = preload("res://sim/systems/damage.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")

const ALL := ["a_mb_wraith", "a_mb_needle", "a_mb_viper", "a_mb_delver", "a_mb_badger", "a_mb_striker", "a_mb_watchdog", "a_mb_ironclad", "a_mb_titan",
	"a_mb_leviathan", "a_mb_phantom", "a_mb_atlas"]


func _enemy(faction := "human_b") -> SimWorld:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = faction
	sides[1].ai = true
	var w := _world({"sides": sides})
	w.ai_state[1].next_think_tick = 1 << 40
	return w


func _break(w: SimWorld, unit: Dictionary, part: String, amount := 100000) -> void:
	Parts.wear(w, unit, part, amount)


## A Leviathan at the face of a new link from a to b, bored for real: {a, b, lev, lid, link}.
func _bore(w: SimWorld, shop := false) -> Dictionary:
	var bs := _bunkers(w, 2)
	var net: Dictionary = w.sys_state.network13
	if not shop:
		bs[0].understrike_floors[0].erase("room")   # the portal's floor is the Vehicle Workshop
	var pa := _portal(w, bs[0])
	var pb := _portal(w, bs[1])
	var lev := _park(w, bs[0], "a_mb_leviathan", Floor11.floor_index(bs[0], int(net.portals[pa].floor_id)))
	_ok(w, _cmd("network13_connect", bs[0], {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)}), "connect")
	w.run_ticks(1)
	var lid := int(net.portals[pa].link)
	var link: Dictionary = net.links.get(lid, {})
	link.route = range(41).map(func(i): return Vector2i(8 + i, 34))   # the two bunkers stand close: a longer way between them
	link.length = 40
	_run(w, 1500, func(): return int(link.bore.done) >= 1)
	check_eq(int(link.bore.done), 1, "the Leviathan has bored a tile")
	return {"a": bs[0], "b": bs[1], "lev": lev, "lid": lid, "link": link, "pa": pa, "pb": pb}


func _face(link: Dictionary) -> int:
	return int(link.bore.done) if int(link.bore.from) == int(link.a) else int(link.length) - int(link.bore.done)


func _ticks_for_tile(w: SimWorld, link: Dictionary) -> int:
	var at := int(link.bore.done)
	_run(w, 400, func(): return int(link.bore.done) > at)
	at = int(link.bore.done)
	var from := w.tick
	_run(w, 400, func(): return int(link.bore.done) > at)
	return w.tick - from


# ---------------------------------------------------------------- DEF-05: damage
func test_which_parts_a_borer_has() -> void:
	Content.load_all()
	for def in ALL:
		var parts := Parts.parts_of(def)
		for part in ["power", "cutter", "drive", "sensors", "armour"]:
			check(parts.has(part), "%s has its %s" % [def, part])
		check_eq(parts.has("bay"), def in ["a_mb_wraith", "a_mb_viper", "a_mb_badger", "a_mb_ironclad", "a_mb_phantom"], "%s: a troop bay on carriers only" % def)
		check_eq(parts.has("weapon"), def in ["a_mb_badger", "a_mb_watchdog"], "%s: a weapon on armed ones only" % def)


func test_a_hit_wears_a_part_on_the_side_it_comes_from() -> void:
	for side in Parts.SIDES:
		var w := _world()
		var id := w.spawn_unit("a_mb_badger", 0, Vector2(20.5, 20.5))
		var b: Dictionary = w.entities[id]
		var worn := {}
		for i in Parts.SIDES[side].size():
			b.hp = b.max_hp
			Parts.hit(w, b, float(b.max_hp) / 100.0, side)
			for part in b.parts13.lost:
				worn[part] = true
		for part in Parts.NAMES:
			check_eq(worn.has(part), Parts.SIDES[side].has(part), "%s hits: %s" % [side, part])
	var w := _world()
	var tank: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(20.5, 20.5))]
	Parts.hit(w, tank, 50.0, "front")
	check(not tank.has("parts13"), "a tank keeps its own components")


## A hit through the game's own damage: three times its share of the hull comes off one part; torn armour lets more through.
func test_real_hits_and_torn_armour() -> void:
	var w := _world()
	var b: Dictionary = w.entities[w.spawn_unit("a_mb_titan", 0, Vector2(30.5, 30.5))]
	var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(33.5, 30.5))]
	var hull := func(dmg_fn: Callable) -> float:
		b.hp = b.max_hp
		dmg_fn.call()
		return float(b.max_hp) - float(b.hp)
	var direct := func(): Damage.apply_hit(w, foe, b, {"damage": 40.0, "cls": "at", "weapon": ""}, true)
	var splash := func(): Damage.wound_hit(w, foe, b, 40.0)
	for kind in [["direct", direct], ["splash", splash]]:
		b.erase("parts13")
		var took: float = hull.call(kind[1])
		check(took > 0.0, "%s: it is hurt" % kind[0])
		var lost := 0
		for part in b.parts13.lost:
			lost += int(b.parts13.lost[part])
		check(absi(lost - int(round(took * 300000.0 / float(b.max_hp)))) <= 1, "%s: %d off a part for %.1f hull points" % [kind[0], lost, took])
		b.parts13 = {"n": 0, "lost": {"armour": 60000}}
		check(absf(hull.call(kind[1]) - took * 1.25) < 0.01, "%s: a quarter more through worn armour" % kind[0])
		b.parts13 = {"n": 0, "lost": {"armour": 100000}}
		check(absf(hull.call(kind[1]) - took * 1.5) < 0.01, "%s: half more through broken armour" % kind[0])


func test_a_part_breaks_once_and_the_owner_is_told_once() -> void:
	var w := _world()
	var b: Dictionary = w.entities[w.spawn_unit("a_mb_delver", 0, Vector2(20.5, 20.5))]
	w.events = []
	_break(w, b, "cutter", 60000)
	check_eq([Parts.percent(b, "cutter"), Parts.condition(b, "cutter"), w.events.size()], [40, "worn", 0], "worn: no report")
	_break(w, b, "cutter", 39999)
	check_eq([Parts.percent(b, "cutter"), Parts.condition(b, "cutter")], [1, "worn"], "a thread is left")
	_break(w, b, "cutter", 60000)
	_break(w, b, "cutter", 60000)
	check_eq([Parts.percent(b, "cutter"), Parts.condition(b, "cutter"), int(b.parts13.lost.cutter)], [0, "broken", 100000], "broken, and no further")
	check_eq(w.events.map(func(ev): return [ev.type, ev.owners, ev.part]), [["Borer13PartBroken", [0], "cutter"]], "one report")


func test_a_damaged_drive_slows_it_on_the_surface() -> void:
	var gone := {}
	for state in {"whole": 0, "worn": 60000, "broken": 100000}:
		var w := _world()
		var b: Dictionary = w.entities[w.spawn_unit("a_mb_viper", 0, Vector2(10.5, 40.5))]
		if state != "whole":
			_break(w, b, "drive", 60000 if state == "worn" else 100000)
		w.run_ticks(20)
		do_cmd(w, 0, {"type": "move", "unit_ids": [int(b.id)], "target": Vector2(44.5, 40.5)})
		w.run_ticks(15)
		var from: Vector2 = b.pos
		w.run_ticks(20)
		gone[state] = (b.pos as Vector2).distance_to(from)
	check(float(gone.whole) > 3.0, "it drives: %s" % [gone])
	check(absf(float(gone.worn) / float(gone.whole) - 0.6) < 0.08, "60 %% of its speed when worn: %s" % [gone])
	check(absf(float(gone.broken) / float(gone.whole) - 0.25) < 0.08, "it crawls when broken: %s" % [gone])


# ---------------------------------------------------------------- DEF-05: what stops working
func test_a_broken_borer_gives_its_floor_nothing() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	for row in [["a_mb_delver", "dig_work", "cutter"], ["a_mb_delver", "hard_rock_work", "power"], ["a_mb_titan", "excavation_work", "cutter"], ["a_mb_titan", "deep_rock_work", "cutter"],
			["a_mb_leviathan", "vehicle_gallery", "cutter"], ["a_mb_atlas", "pre_shored", "power"], ["a_mb_atlas", "exit_clearance", "cutter"], ["a_mb_needle", "raid_warning", "sensors"],
			["a_mb_wraith", "survey_ticks", "sensors"], ["a_mb_wraith", "reveal_geology", "power"], ["a_mb_watchdog", "raid_defence", "sensors"],
			["a_mb_watchdog", "raid_guns", "weapon"], ["a_mb_watchdog", "raid_guns", "power"]]:
		floor.vehicles = []
		var b := _park(w, e, row[0], 1)
		for fn in ["_borer_support", "_parked_support"]:
			b.erase("parts13")
			var whole: int = Callable(Understrike, fn).call(floor, row[1])
			check(whole > 0, "%s helps with %s" % [row[0], row[1]])
			_break(w, b, row[2], 99999)
			check_eq(Callable(Understrike, fn).call(floor, row[1]), whole, "%s: worn %s, still %s" % [row[0], row[2], row[1]])
			_break(w, b, row[2])
			check_eq(Callable(Understrike, fn).call(floor, row[1]), 0, "%s: broken %s, no %s" % [row[0], row[2], row[1]])
			for part in Parts.NAMES:
				if part != row[2] and not Parts.lost({"parts13": {"lost": {part: 100000}}}, row[1]):
					b.parts13 = {"n": 0, "lost": {part: 100000}}
					check_eq(Callable(Understrike, fn).call(floor, row[1]), whole, "%s: a broken %s leaves %s alone" % [row[0], part, row[1]])
	floor.vehicles = []
	var lev := _park(w, e, "a_mb_leviathan", 1)
	_break(w, lev, "cutter")
	var plan := {"type": "understrike_plan", "issuer": 0, "building_id": int(e.id), "floor_id": int(floor.id), "kind": "gallery", "x": -4, "y": 5, "to_x": -4, "to_y": 5}
	check(w.preview_command(plan).contains("cutter head is broken"), "the gallery's refusal names the part: %s" % w.preview_command(plan))


func test_a_broken_borer_cannot_bore_an_exit() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var phantom := _park(w, e, "a_mb_phantom", 1)
	var plain := _cmd("understrike_bore_exit", e, {"floor_id": int(floor.id), "vehicle_id": int(phantom.id)})
	var site: Vector2i = Understrike._breakthrough_site(w, e)
	var chosen := _cmd("understrike_bore_exit", e, {"floor_id": int(floor.id), "cell": site})
	for part in ["cutter", "power", "sensors"]:
		phantom.erase("parts13")
		check_eq([w.preview_command(plain), w.preview_command(chosen)], ["", ""], "whole: both orders stand")
		_break(w, phantom, part)
		var why := w.preview_command(chosen)
		check(why.contains("MB-11 Phantom") and why.contains(Parts.NAMES[part]) and why.contains("Workshop"), "chosen spot: %s" % why)
		check_eq(w.preview_command(plain) == "", part == "sensors", "without sensors it still bores at the usual place: %s" % w.preview_command(plain))
	var viper := _park(w, e, "a_mb_viper", 1)
	phantom.erase("parts13")
	_break(w, viper, "cutter")
	do_cmd(w, 0, _cmd("understrike_bore_exit", e, {"floor_id": int(floor.id)}))
	check_eq(int(floor.boring.borer), int(phantom.id), "with none named, the faster but broken Viper is passed over")


func test_a_broken_leviathan_pauses_its_link() -> void:
	var w := _world()
	var r := _bore(w)
	_break(w, r.lev, "power")
	var done := int(r.link.bore.done)
	var evs := _run(w, 100)
	check(String(r.link.bore.pause).begins_with("Paused: MB-10 Leviathan: its power pack is broken"), "why it stands: %s" % r.link.bore.pause)
	check_eq([int(r.link.bore.done) - done, _count(evs, "Network13BorePaused")], [0, 1], "no tile, one report")
	r.lev.erase("parts13")
	_run(w, 100)
	check(int(r.link.bore.done) > done and String(r.link.bore.pause) == "", "repaired, it goes on")
	_break(w, r.lev, "cutter")
	r.link.bore.borer = -1
	var again := _cmd("network13_connect", r.a, {"portal_id": int(r.pa), "to_portal_id": int(r.pb), "vehicle_id": int(r.lev.id)})
	check(w.preview_command(again).contains("cutter head is broken"), "connect: %s" % w.preview_command(again))
	r.link.erase("bore")
	r.link.state = "collapsed"
	r.link.cut = {"at": 2, "span": [1, 3], "cause": "test"}
	var reopen := _cmd("network13_reopen_link", r.a, {"link_id": int(r.lid), "vehicle_id": int(r.lev.id)})
	check(w.preview_command(reopen).contains("cutter head is broken"), "reopen: %s" % w.preview_command(reopen))
	r.link.state = "open"
	r.a.understrike_floors[0].vehicles = []
	for floor in r.a.understrike_floors:
		floor.vehicles = []
	var atlas := _park(w, r.a, "a_mb_atlas", Floor11.floor_index(r.a, int(w.sys_state.network13.portals[int(r.pa)].floor_id)))
	var line := _cmd("network13_line_link", r.a, {"link_id": int(r.lid), "vehicle_id": int(atlas.id)})
	check_eq(w.preview_command(line), "", "a whole Atlas lines it")
	_break(w, atlas, "cutter")
	check(w.preview_command(line).contains("cutter head is broken"), "line: %s" % w.preview_command(line))


func test_a_worn_cutter_or_power_pack_halves_the_boring() -> void:
	var w := _world()
	var r := _bore(w)
	check_eq(_ticks_for_tile(w, r.link), 40, "whole: 40 ticks a tile, as before")
	for part in ["cutter", "power"]:
		r.lev.parts13 = {"n": 0, "lost": {part: 50000}}
		check_eq(_ticks_for_tile(w, r.link), 40, "half gone: not yet slower")
		r.lev.parts13 = {"n": 0, "lost": {part: 50001}}
		check_eq(_ticks_for_tile(w, r.link), 80, "%s worn: 80 ticks a tile" % part)
	_books_ok()


func test_a_broken_bay_and_a_broken_weapon() -> void:
	var w := _world()
	var b: Dictionary = w.entities[w.spawn_unit("a_mb_badger", 0, Vector2(20.5, 20.5))]
	var man: Dictionary = w.entities[w.spawn_unit("rifleman", 0, Vector2(21.5, 20.5))]
	check_eq([SimWorld.Transport.can_carry(b, man), SimWorld.Combat.Status.can_fire(w, b)], ["", ""], "whole: it carries and fires")
	_break(w, b, "bay")
	check(SimWorld.Transport.can_carry(b, man).contains("troop bay is broken"), "nobody boards")
	check_eq(SimWorld.Combat.Status.can_fire(w, b), "", "it still fires")
	for part in ["weapon", "power"]:
		b.parts13 = {"n": 0, "lost": {part: 100000}}
		check_eq([SimWorld.Transport.can_carry(b, man), SimWorld.Combat.Status.can_fire(w, b)], ["", "WEAPON_DISABLED"], "broken %s: it carries, and does not fire" % part)
	var foe: Dictionary = w.entities[w.spawn_unit("ifv", 1, Vector2(24.5, 20.5))]
	foe.hp = 100000.0
	foe.max_hp = 100000.0
	b.hp = 100000.0
	b.max_hp = 100000.0
	var shots := _run(w, 100).filter(func(ev): return String(ev.type) == "Damage" and int(ev.shooter) == int(b.id))
	check_eq(shots.size(), 0, "in a fight it is silent")
	b.erase("parts13")
	shots = _run(w, 100).filter(func(ev): return String(ev.type) == "Damage" and int(ev.shooter) == int(b.id))
	check(shots.size() > 0, "whole again it shoots")


# ---------------------------------------------------------------- DEF-05: repair
func test_a_workshop_makes_the_parts_whole() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var b := _park(w, e, "a_mb_delver", 0)
	b.parts13 = {"n": 3, "lost": {"drive": 100000, "armour": 100000, "sensors": 20000}}
	check(Parts.hurt(b) and FullFloor13.repair_target(e, b).get("id", -1) == e.understrike_floors[0].id, "a whole hull with broken parts still wants the workshop")
	check_eq(Parts.next_part(b), "drive", "broken parts first")
	check_eq(Parts.next_part({"parts13": {"n": 2, "lost": {"cutter": 60000, "armour": 100000}}}), "armour", "a broken part before a worn one that is earlier in the list")
	var order := {"type": "borer13_repair", "issuer": 0, "vehicle_id": int(b.id), "part": "sensors"}
	_ok(w, order, "sensors first")
	check_eq(w.preview_command(order), "The workshop already does this part first.", "once is enough")
	e.understrike_floors[0].room.priority_vehicle = int(b.id)
	var seen: Array = []
	for i in 6000:
		w.step()
		var now := Parts.next_part(b)
		if now != "" and (seen.is_empty() or seen[-1] != now):
			seen.append(now)
		if not b.has("parts13"):
			break
		check(int(e.understrike_floors[0].room.get("priority_vehicle", -1)) == int(b.id), "it keeps its priority until the last part is whole")
	check_eq(seen, ["sensors", "drive", "armour"], "the one named, then the broken ones in order")
	check(not b.has("parts13") and not b.has("b13mv"), "all whole, nothing left on the unit")
	w.step()
	check(not e.understrike_floors[0].room.has("priority_vehicle"), "and the priority is given back")


func _hurt(unit: Dictionary, part: String, lost := 30000) -> void:
	unit.hp = float(unit.max_hp) * 0.5
	unit.parts13 = {"n": 1, "lost": {part: lost}}


## Full power on a workshop floor must cost its wear: nothing is repaired before the job is done.
func test_no_workshop_repairs_a_borer_at_work() -> void:
	var w := _world()
	var r := _bore(w, true)
	var floor: Dictionary = r.a.understrike_floors[0]
	check_eq(String(floor.room.type), "workshop", "the face is on the workshop's floor")
	_hurt(r.lev, "drive")
	_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(r.lev.id), "mode": "fast"}, "full power")
	var hp := float(r.lev.hp)
	_run(w, 120)
	check_eq([float(r.lev.hp), int(r.lev.parts13.lost.drive)], [hp, 30000], "neither hull nor drive is repaired while it bores")
	check(int(r.lev.parts13.lost.get("cutter", 0)) >= 2000, "and the cutter wears: %s" % r.lev.parts13)
	check_eq([Understrike.repair_why(w, r.a, floor, r.lev), Signature13.card(w, r.lev).repair], [Signature13.HOLD, Signature13.HOLD], "both cards say why")
	check_eq(Parts.card(w, r.lev).map(func(row): return row.hold), ["", Signature13.HOLD, "", "", ""], "at the part that is next")
	r.link.length = int(r.link.bore.done) + 1
	_run(w, 200, func(): return String(r.link.state) == "open")
	check_eq([String(r.link.state), Signature13.repair_hold(w, r.lev), Signature13.card(w, r.lev).repair], ["open", "", ""], "the link is through: nothing holds the repair")
	_run(w, 60)
	check(float(r.lev.hp) > hp and int(r.lev.parts13.lost.cutter) < 30000 and String(r.lev.parts13.now) == "cutter", "it is repaired now: %s" % r.lev.parts13)
	hp = float(r.lev.hp)
	r.link.lining = {"from": int(r.pa), "atlas": int(r.lev.id)}
	check_eq(Signature13.repair_hold(w, r.lev), Signature13.HOLD, "lining is work too")
	r.link.erase("lining")
	r.lev.mode13 = "fast"
	check_eq(Signature13.repair_hold(w, r.lev), "", "set to full power but idle: repaired")


func test_an_exit_and_a_workshop_wing_wait_too() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var b := _park(w, e, "a_mb_delver", 1)
	var floor: Dictionary = e.understrike_floors[1]
	floor.works = [{"id": 9100, "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4), "state": "done"}]
	_run(w, 2)
	b.ufp = Vector2(8.5, -1.5)
	_hurt(b, "drive")
	var hp := float(b.hp)
	floor.boring = {"cell": Understrike._breakthrough_site(w, e), "ticks": 5000, "total": 5000, "borer": int(b.id)}
	_run(w, 20)
	check_eq([float(b.hp), int(b.parts13.lost.drive)], [hp, 30000], "the wing waits for the exit")
	floor.erase("boring")
	b.ufp = Vector2(8.5, -1.5)
	b.erase("uorder")
	_run(w, 20)
	check(float(b.hp) > hp and int(b.parts13.lost.drive) < 30000, "then it repairs hull and part")
	var tank := _park(w, e, "mbt", 0)
	tank.hp = 10.0
	check_eq(Signature13.repair_hold(w, tank), "", "a tank waits for nothing")


## A cutter that breaks at the face: the job waits, the workshop repairs it although it has a job, and at full speed the bore goes on.
func test_a_job_waits_for_its_broken_borer() -> void:
	var w := _world()
	var r := _bore(w, true)
	var room: Dictionary = r.a.understrike_floors[0].room
	_break(w, r.lev, "cutter")
	var done := int(r.link.bore.done)
	var evs := _run(w, 100)
	check_eq(String(r.link.bore.pause), "Paused: MB-10 Leviathan is being repaired in the Vehicle Workshop.", "why it stands")
	check(_count(evs, "Network13BorePaused") <= 2 and int(r.link.bore.done) == done, "told, not repeated, and no tile")
	_run(w, 6000, func(): return String(r.link.bore.pause) == "")
	check(Parts.rate(r.lev) == 100 and Parts.percent(r.lev, "cutter") in [50, 51], "it goes on once the cutter is good for full speed: %s" % r.lev.get("parts13"))
	var lost := int(r.lev.parts13.lost.cutter)
	_run(w, 100)
	check(int(r.link.bore.done) > done and int(r.lev.parts13.lost.cutter) == lost, "it bores, and the rest of the repair waits")
	_break(w, r.lev, "cutter")
	_run(w, 100)
	room.off13 = true
	_run(w, 10)
	check(String(r.link.bore.pause) == "" and not Parts.waits(r.lev) and Parts.rate(r.lev) == 50, "with the workshop off nobody waits for it: %s, half speed" % r.link.bore.pause)


## The work on the parts keeps pace with the hull: a machine hurt by one row of hits has both whole at about the same time.
func test_parts_and_hull_are_repaired_side_by_side() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var b := _park(w, e, "a_mb_delver", 0)
	for i in 20:
		b.hp = float(b.hp) - float(b.max_hp) / 100.0
		Parts.hit(w, b, float(b.max_hp) / 100.0, "")
	var hull := -1
	var parts := -1
	for i in 4000:
		w.step()
		if hull < 0 and float(b.hp) >= float(b.max_hp):
			hull = i
		if parts < 0 and not b.has("parts13"):
			parts = i
	check(hull > 50 and parts > 50 and absi(hull - parts) <= 20, "hull after %d ticks, parts after %d" % [hull, parts])


func test_repair_orders_and_their_refusals() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var b := _park(w, e, "a_mb_delver", 1)
	var cmd := {"type": "borer13_repair", "issuer": 0, "vehicle_id": int(b.id), "part": "cutter"}
	check_eq(w.preview_command(cmd), "MB-04 Delver has no damaged part.", "nothing to repair")
	_break(w, b, "cutter")
	check_eq(w.preview_command(cmd), "", "now there is")
	check_eq(w.preview_command(cmd.merged({"part": "sensors"}, true)), "Its sensors are whole.", "a whole part")
	check_eq(w.preview_command(cmd.merged({"part": "drive"}, true)), "Its drive is whole.", "a whole part")
	check_eq(w.preview_command(cmd.merged({"part": "bay"}, true)), "MB-04 Delver has no troop bay.", "a part it has not")
	check_eq(w.preview_command(cmd.merged({"part": "wings"}, true)), "MB-04 Delver has no such part.", "no part at all")
	for bad in [{"part": 3}, {"vehicle_id": "x"}, {"vehicle_id": null}, {"issuer": 0, "part": null}]:
		check_eq(w.preview_command(cmd.merged(bad, true)), Parts.NOT_VALID, "%s" % [bad])
	var tank := _park(w, e, "mbt", 1)
	check_eq(w.preview_command(cmd.merged({"vehicle_id": int(tank.id)}, true)), Parts.NO_BORER, "a tank")
	var out: Dictionary = w.entities[w.spawn_unit("a_mb_delver", 0, Vector2(20.5, 20.5))]
	_break(w, out, "cutter")
	check_eq(w.preview_command(cmd.merged({"vehicle_id": int(out.id)}, true)), "It is on the surface: bring it to a Vehicle Workshop first.", "on the surface")
	out.owner = 1
	check_eq(w.preview_command(cmd.merged({"vehicle_id": int(out.id)}, true)), Parts.NO_BORER, "another side's")
	var card := Parts.card(w, b)
	check_eq(card.map(func(row): return row.part), ["power", "cutter", "drive", "sensors", "armour"], "the card's rows")
	check_eq(card[1], {"part": "cutter", "name": "Cutter Head", "percent": 0, "state": "broken", "effect": "Cannot bore or help with digging.", "next": true, "hold": "", "error": ""}, "the broken one")
	check_eq([card[0].state, card[0].effect, card[0].next, card[0].error], ["whole", "", false, "Its power pack is whole."], "a whole one")
	check_eq(Parts.card(w, tank), [], "no card for a tank")


# ---------------------------------------------------------------- DEF-06: how far it is heard
func test_reach_by_class_and_mode() -> void:
	check_eq(Signature13.reach("a_mb_leviathan", "normal"), 600, "a Leviathan at normal power: 6 tiles, as every bore before")
	check_eq(Signature13.reach("a_mb_atlas", "normal"), 600, "so an Atlas")
	for def in ALL:
		var r: Array = Signature13.ORDER.map(func(mode): return Signature13.reach(def, mode))
		check(r[0] < r[1] and r[1] < r[2] and r[2] < r[3], "%s: louder with every mode %s" % [def, r])
	check(Signature13.reach("a_mb_striker", "normal") > 600 and Signature13.reach("a_mb_titan", "normal") > 600, "Striker and Titan are loud")
	check(Signature13.reach("a_mb_phantom", "normal") < 300 and Signature13.reach("a_mb_wraith", "normal") < 600, "Phantom and Wraith are quiet")


## Raiders stand so far from the working face of a real bore: they find the link in the modes that carry that far, and only then.
func test_raiders_hear_a_bore_as_far_as_its_mode_carries() -> void:
	for row in [[2.0, ["quiet", "normal", "fast"]], [5.0, ["normal", "fast"]], [8.0, ["fast"]], [10.0, []]]:
		for mode in ["quiet", "normal", "fast"]:
			var w := _enemy()
			var r := _bore(w)
			if mode != "normal":
				_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(r.lev.id), "mode": mode}, mode)
			var eyes := w.spawn_unit("rifleman", 1, Vector2(r.link.route[_face(r.link)]) + Vector2(0.5, 1.5))   # the side sees the ground; this unit itself is not asked
			w.run_ticks(21)
			var face := _face(r.link)
			var at := Vector2(r.link.route[face]) + Vector2(0.5, 0.5)
			var units := [{"pos": at + Vector2(0, float(row[0])), "owner": 1}]
			if not check(w.is_visible(1, at), "side 1 sees the face"):
				continue
			w.entities.erase(eyes)
			check_eq(Raids13._hears(w, 1, units, r.link, [face]), mode in row[1], "%s at %.0f tiles" % [mode, row[0]])


func test_a_trip_beside_a_quiet_face_is_heard_as_ever() -> void:
	var w := _world()
	var r := _bore(w)
	r.lev.mode13 = "quiet"
	var face := _face(r.link)
	check_eq(Signature13.reaches(w, r.link, [face]), [9.0], "the quiet face alone: 3 tiles")
	r.link.clear = {"ticks": 100}
	r.link.cut = {"at": face, "span": [face, face], "cause": "test"}
	check_eq(Signature13.reaches(w, r.link, [face]), [36.0], "a clearing crew at the same tile is heard at 6")
	r.link.erase("bore")
	check_eq(Signature13.reaches(w, r.link, [face]), [36.0], "no borer: 6")


func test_each_mode_has_its_speed_and_pays_the_same_ore() -> void:
	var w := _world()
	var r := _bore(w)
	for row in [["quiet", 80, 80], ["normal", 40, 40], ["fast", 26, 27]]:
		r.lev.erase("parts13")
		if Signature13.mode_of(r.lev) != row[0]:
			_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(r.lev.id), "mode": row[0]}, row[0])
		var ore := func() -> int: return int(w.factions[0].stock.ore)
		_run(w, 200, func(): return int(r.link.bore.ticks) == 40)
		var from: int = ore.call()
		var done := int(r.link.bore.done)
		var ticks := _ticks_for_tile(w, r.link)
		check(ticks >= int(row[1]) and ticks <= int(row[2]), "%s: %d ticks a tile" % [row[0], ticks])
		check_eq(from - int(ore.call()), 8 * (int(r.link.bore.done) - done), "%s: 8 ore a tile" % row[0])
	check(not r.lev.has("mode13") or String(r.lev.mode13) == "fast", "the last order holds")
	_books_ok()


func test_full_power_wears_the_cutter_and_ends_by_itself() -> void:
	var w := _world()
	var r := _bore(w)
	_run(w, 80)
	check(not r.lev.has("parts13"), "normal boring wears nothing")
	_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(r.lev.id), "mode": "fast"}, "full power")
	var done := int(r.link.bore.done)
	_run(w, 200, func(): return int(r.link.bore.done) >= done + 3)
	check(Parts.percent(r.lev, "cutter") in [96, 97], "about 1 %% a tile: %d" % Parts.percent(r.lev, "cutter"))
	r.lev.parts13.lost.cutter = 49990
	var evs := _run(w, 10)
	check_eq([Signature13.mode_of(r.lev), _count(evs, "Borer13Eased")], ["normal", 1], "worn: back to normal, one report")
	check(int(r.lev.parts13.lost.cutter) < 50100, "and no further wear")
	check_eq(w.preview_command({"type": "borer13_mode", "issuer": 0, "vehicle_id": int(r.lev.id), "mode": "fast"}),
		"Its cutter head or power pack is worn: repair it in a Vehicle Workshop first.", "not again before a repair")


# ---------------------------------------------------------------- DEF-06: a bore to the surface
func test_an_exit_that_was_heard_is_raided_sooner() -> void:
	var opens := {}
	for mode in ["normal", "silent"]:
		var w := _enemy()
		var e: Dictionary = _bunkers(w, 1)[0]
		var floor: Dictionary = e.understrike_floors[2]
		var wraith := _park(w, e, "a_mb_wraith", 2)
		if mode != "normal":
			_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(wraith.id), "mode": mode}, mode)
		var from := w.tick
		_ok(w, _cmd("understrike_bore_exit", e, {"floor_id": int(floor.id), "vehicle_id": int(wraith.id)}), "bore")
		var cell: Vector2i = floor.boring.cell
		var at := Vector2(cell) + Vector2(0.5, 0.5)
		for k in 3:
			w.spawn_unit("rifleman", 1, at + Vector2(1.5 + k * 0.4, 1.0))
		for u in w.units_of(1):
			u.hp = 1.0e7
		_run(w, 2000, func(): return floor.has("surface_exit"))
		check(absi(w.tick - from - (171 if mode == "normal" else 681)) <= 4, "%s: bored in %d ticks" % [mode, w.tick - from])
		check_eq(Signature13.heard_exit(w, 1, int(floor.id)), mode == "normal", "%s: heard at two tiles" % mode)
		floor.exit_ready_at = w.tick
		w.tick = maxi(w.tick, 700)
		for u in w.units_of(1):
			if (u.pos as Vector2).distance_to(at) < 12.0:
				u.pos = at + Vector2(1.5, 1.0)
		_run(w, 60, func(): return floor.has("raid"))
		if check(floor.has("raid"), "%s: they raid through it" % mode):
			opens[mode] = int(floor.raid.opens_at) - w.tick
		floor.erase("surface_exit")
		floor.erase("raid")
		w.run_ticks(20)
		check(not w.sys_state.has("signature13"), "%s: the exit gone, nothing is kept" % mode)
	check_eq(int(opens.get("silent", 0)) - int(opens.get("normal", 0)), 20, "a second sooner when heard: %s" % [opens])


func test_who_hears_an_exit() -> void:
	var w := _enemy()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[2]
	var site: Vector2i = Understrike._breakthrough_site(w, e)
	var at := Vector2(site) + Vector2(0.5, 0.5)
	floor.boring = {"cell": site, "ticks": 100000, "total": 100000}
	w.run_ticks(40)
	check(not w.sys_state.has("signature13"), "nobody near: no record")
	var u: Dictionary = w.entities[w.spawn_unit("rifleman", 1, at + Vector2(5.0, 0.0))]
	u.hp = 1.0e7
	var hear := func() -> bool:
		w.sys_state.erase("signature13")
		w.tick = w.tick - w.tick % 20
		Signature13.tick(w)
		return Signature13.heard_exit(w, 1, int(floor.id))
	w.run_ticks(21)
	u.pos = at + Vector2(5.0, 0.0)
	check(w.is_visible(1, at), "it sees the place")
	check(hear.call(), "a plain drilling crew is heard at 5 tiles")
	var wraith := _park(w, e, "a_mb_wraith", 2)
	floor.boring.borer = int(wraith.id)
	check(not hear.call(), "a Wraith is not")
	floor.boring.borer = -1
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "opens_at": 1 << 40}
	check(not hear.call(), "a raided floor does not bore")
	floor.erase("raid")
	u.owner = 0
	w.cache.erase("sim_index")
	check(not hear.call(), "the owner's own men tell nobody")


# ---------------------------------------------------------------- DEF-06: orders
func test_mode_orders_and_their_refusals() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var delver := _park(w, e, "a_mb_delver", 1)
	var cmd := {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(delver.id), "mode": "quiet"}
	_ok(w, cmd, "quiet")
	check_eq([String(delver.mode13), w.preview_command(cmd)], ["quiet", "It already bores that way."], "set once")
	check_eq(w.preview_command(cmd.merged({"mode": "silent"}, true)), "Only the Wraith and the Phantom can bore silently.", "silent")
	_ok(w, cmd.merged({"mode": "normal"}, true), "normal")
	check(not delver.has("mode13"), "normal leaves nothing on the unit")
	for def in ["a_mb_needle", "a_mb_watchdog"]:
		var u: Dictionary = w.entities[w.spawn_unit(def, 0, Vector2(20.5, 20.5))]
		check(w.preview_command(cmd.merged({"vehicle_id": int(u.id)}, true)).ends_with(" does not bore."), "%s: %s" % [def, w.preview_command(cmd.merged({"vehicle_id": int(u.id)}, true))])
		check_eq(Signature13.card(w, u), {}, "%s has no such card" % def)
	for def in Signature13.SILENT:
		var u: Dictionary = w.entities[w.spawn_unit(def, 0, Vector2(22.5, 20.5))]
		_ok(w, cmd.merged({"vehicle_id": int(u.id), "mode": "silent"}, true), "%s on the surface" % def)
	for bad in [{"mode": 3}, {"mode": "loud"}, {"vehicle_id": []}, {"mode": null}]:
		check_eq(w.preview_command(cmd.merged(bad, true)), Parts.NOT_VALID, "%s" % [bad])
	var before := w.state_hash()
	var card := Signature13.card(w, delver)
	check_eq(Parts.card(w, delver).size(), 5, "")
	check_eq(w.state_hash(), before, "reading the cards changes nothing")
	check_eq([card.mode, card.working], ["normal", false], "the card")
	check_eq(card.modes.map(func(m): return [m.mode, m.speed, m.reach, m.on, m.error == ""]),
		[["silent", 25, 1.5, false, false], ["quiet", 50, 3.0, false, true], ["normal", 100, 6.0, true, false], ["fast", 150, 9.0, false, true]], "its rows")
	e.understrike_floors[1].boring = {"cell": Vector2i(3, 3), "ticks": 50, "total": 130, "borer": int(delver.id)}
	check(Signature13.card(w, delver).working, "at work")
	delver.parts13 = {"n": 0, "lost": {"power": 70000}}
	check_eq(Signature13.card(w, delver).modes.map(func(m): return m.speed), [12, 25, 50, 75], "worn: half of everything")


# ---------------------------------------------------------------- off
func test_with_the_rule_off_a_borer_is_as_before() -> void:
	var w := _world({"rail13": false})
	var b: Dictionary = w.entities[w.spawn_unit("a_mb_delver", 0, Vector2(20.5, 20.5))]
	var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(23.5, 20.5))]
	Damage.apply_hit(w, foe, b, {"damage": 40.0, "cls": "at", "weapon": ""}, true)
	Damage.wound_hit(w, foe, b, 40.0)
	check(float(b.hp) < float(b.max_hp) and not b.has("parts13"), "a hull hit is a hull hit")
	Parts.hit(w, b, 40.0, "front")
	check(not b.has("parts13"), "whoever asks for it")
	check_eq(w.preview_command({"type": "borer13_mode", "issuer": 0, "vehicle_id": int(b.id), "mode": "quiet"}), Parts.NOT_ON, "no modes")
	check_eq(w.preview_command({"type": "borer13_repair", "issuer": 0, "vehicle_id": int(b.id), "part": "drive"}), Parts.NOT_ON, "no part orders")
	check_eq([Parts.card(w, b), Signature13.card(w, b)], [[], {}], "no cards")
	b.mode13 = "quiet"
	check_eq(Signature13.work(w, {}, {"borer": int(b.id), "ticks": 40}), 1, "one step a tick")
	check_eq(Signature13.reaches(w, {"bore": {"from": 1, "borer": int(b.id)}}, [3, 4]), [36.0, 36.0], "six tiles for every noise")
