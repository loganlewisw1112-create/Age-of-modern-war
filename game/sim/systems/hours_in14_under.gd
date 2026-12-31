extends RefCounted
## "Hours In" (hours_in14.gd), below ground: the ten bunkers of base.json, dug, fitted out, lived in and linked by maglev, rail and road tunnels, with trains that
## keep them stocked by standing orders. The same steps practice13_s9 uses, with this match's own tables. What found no room is listed in `missing`.

const U = preload("res://sim/systems/understrike11.gd")
const S4 = preload("res://sim/systems/practice13_s4.gd")
const S9 = preload("res://sim/systems/practice13_s9.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const Script13 = preload("res://sim/systems/script13.gd")

const HALL := ""                 # a dug floor without a room: borers and machines stand there
## Rooms from B1 down. "maglev_terminal" is always the deepest; "air" stands for the seven floors of the air wing.
const ROOMS := {
	"1": ["workshop", "barracks", "power", "air", "storage", "power", "power", "power", "maglev_terminal"],
	"2": ["lab", HALL, "workshop", "storage", "barracks", "commons", "residential", "life_support", "water_plant", "power", "power", "power", "power", "power", "maglev_terminal"],
	"3": ["security", HALL, "residential", "residential", "residential", "life_support", "water_plant", "hydroponics", "medicine_lab", "commons", "storage", "power", "power", "maglev_terminal"],
	"4": ["workshop", "barracks", HALL, "barracks", "storage", "power", "power", "maglev_terminal"],
	"5": ["workshop", "barracks", HALL, "storage", "residential", "power", "power", "maglev_terminal"],
	"6": ["security", "barracks", "storage", "power"], "7": ["security", "barracks", "storage", "power"],
	"8": ["security", "barracks", "workshop", "storage", "power", "power"],
	"9": ["security", "barracks", "storage", "power"], "10": ["security", "barracks", "storage", "power"],
}
const FULL := {"1": ["storage"], "2": ["workshop", "storage", "lab"], "3": ["storage"], "4": ["workshop", "storage"], "5": ["storage"]}   # rooms that take a whole floor
const MODULES := {"1": ["storage", "weapons", "air", "service", "heavy"], "2": ["storage", "service"], "3": ["storage", "service"], "4": ["storage", "service"], "5": ["storage", "service"]}
const TRAINS := {
	"1": [["mag_vehicle", "mag_troop", "mag_supply", "mag_fuel"]],
	"2": [["mag_supply", "mag_supply", "mag_fuel", "mag_vehicle", "mag_troop", "mag_supply"], ["mag_supply", "mag_fuel", "mag_bulk", "mag_vehicle", "mag_vehicle", "mag_troop"]],
	"3": [["mag_troop", "mag_troop", "mag_supply"]],
	"4": [["mag_vehicle", "mag_vehicle", "mag_supply", "mag_troop"]],
	"5": [["mag_supply", "mag_fuel", "mag_troop"]],
}
const RAIL_TRAINS := {"4": ["engine", "armour", "freight", "freight"], "5": ["engine", "armour", "freight", "vehicle"], "8": ["engine", "freight", "freight"]}
const STATIONS := ["4", "5", "6", "7", "8"]
## [one end, other end, what lies in the tunnel]; "" is a road for carriers.
const LINES := [["1", "2", "maglev"], ["2", "3", "maglev"], ["1", "3", "maglev"], ["2", "4", "maglev"], ["2", "5", "maglev"], ["4", "8", "rail"], ["5", "8", "rail"], ["4", "6", "rail"],
	["5", "7", "rail"], ["6", "8", "rail"], ["7", "8", "rail"], ["1", "9", ""], ["9", "6", ""], ["3", "10", ""], ["10", "7", ""]]
const CRAFTS := {"air_wyvern": 2, "air_gryphon": 3, "air_basilisk": 4, "air_seraph": 1}
const DRONES := {"air_furies": {}}
const PARK := {"1": ["ifv", "a_apc", "a_mb_viper"], "2": ["a_mb_delver", "ifv", "a_recon_car", "a_g13_carrier"], "3": ["a_mb_phantom", "a_apc", "a_g13_carrier", "a_g13_carrier"],
	"4": ["mbt", "mbt", "a_mb_leviathan", "ifv"], "5": ["mbt", "ifv", "a_mb_titan", "a_apc"], "8": ["ifv", "mbt"], "9": ["a_g13_carrier", "a_g13_carrier"], "10": ["a_g13_carrier", "a_g13_carrier"],
	"6": ["ifv"], "7": ["ifv"]}
const HURT := ["ifv", "mbt"]     # vehicles that come in for repair stand here damaged
const SOLDIERS := {"1": 16, "2": 16, "3": 8, "4": 24, "5": 16, "6": 8, "7": 8, "8": 16, "9": 8, "10": 8}
const STOCK := {
	"1": {"ore": 900, "fuel": 1500, "ammo": 1500, "salvage": 500, "food": 500}, "2": {"ore": 1600, "fuel": 1500, "ammo": 1500, "salvage": 900, "timber": 900, "food": 900, "rare_metals": 160, "quartz": 140},
	"3": {"food": 1500, "ore": 400, "fuel": 700, "ammo": 440, "timber": 600}, "4": {"ore": 900, "fuel": 1500, "ammo": 1500, "salvage": 700, "food": 400}, "5": {"ore": 800, "fuel": 1300, "ammo": 1300, "food": 400},
	"6": {"ammo": 200, "fuel": 150, "food": 100}, "7": {"ammo": 200, "fuel": 150, "food": 100}, "8": {"ammo": 260, "fuel": 200, "food": 160, "ore": 200}, "9": {"ammo": 200, "fuel": 100}, "10": {"ammo": 200, "fuel": 100}}
## Standing orders: keep so much of a good there, brought from there. They keep the trains and carriers running.
const KEEP := [["8", "ammo", 380, "4"], ["8", "fuel", 360, "5"], ["6", "ammo", 360, "4"], ["7", "ammo", 360, "5"], ["9", "ammo", 340, "1"], ["10", "ammo", 340, "3"],
	["4", "ammo", 1250, "2"], ["5", "fuel", 1000, "2"], ["5", "ammo", 1000, "2"]]
## The supply rounds: what one train takes from one bunker to another, one row every ROUND_EVERY ticks, and back again later, so the lines are never still.
## "mag": by maglev; "rail": by whatever is free on rails or road. A row that cannot be done now (no train free, line cut, too little there) is left out.
const ROUND_EVERY := 900
const ROUNDS := [["mag", "2", "4", "ore", 100], ["rail", "4", "8", "fuel", 3], ["mag", "1", "2", "fuel", 100], ["rail", "5", "7", "ammo", 2], ["mag", "2", "5", "timber", 100], ["rail", "8", "6", "ore", 2],
	["mag", "3", "2", "food", 100], ["mag", "4", "2", "ore", 100], ["rail", "8", "4", "fuel", 3], ["mag", "2", "1", "fuel", 100], ["rail", "7", "5", "ammo", 2], ["mag", "5", "2", "timber", 100],
	["rail", "6", "8", "ore", 2], ["mag", "2", "3", "food", 100]]
const PEOPLE := {"2": {"adult": 150, "child": 30, "elder": 14}, "3": {"adult": 330, "child": 96, "elder": 40}, "5": {"adult": 70, "child": 14, "elder": 6}}
## What was found in the rock on the way down: [bunker, kind, how far the work is: "work" = open and a machine at it, "open" = open, "known" = found, not opened yet].
const FINDS := [["2", "quartz_vein", "work"], ["4", "ore_body", "work"], ["5", "crystal_body", "open"], ["1", "cavern", "known"], ["3", "cut_stone", "known"]]
const DESIGNS := [["Bulwark", "mbt", {"armour": "plates", "top": "cage"}], ["Pathfinder", "a_recon_car", {"drive": "engine", "systems": "optics"}], ["Gate Guard", "ifv", {"armour": "slat"}]]
const COPIES := [["4", "Forward Bunker"], ["8", "Rail Junction"]]
const LAB_WORK := [["main", "g7_counter_nanite"], ["geology", "s6_heat_wells"]]   # still running when the match opens


## Digs and fills them all. at: {key: entrance}. Returns what found no room.
static func setup(w: SimWorld, fid: int, at: Dictionary, project: String) -> Array:
	var out := {"missing": []}
	var keys: Array = at.keys()
	keys.sort_custom(func(a, b): return int(a) < int(b))
	for key in keys:
		_floors(w, at[key], key, out)
	S9._ramps(w, at["1"])
	for key in STATIONS:
		if not _station(w, at[key]):
			out.missing.append("station " + key)
	for l in LINES:
		if l[2] == "":
			_road(w, at[l[0]], at[l[1]], out)
		else:
			S9._join(w, at[l[0]], at[l[1]], l[2], out)
	for key in keys:
		_fill(w, fid, at[key], key, out)
	for key in PEOPLE:
		_people(w, at[key], PEOPLE[key])
	_lab(w, at["2"], project)
	_finds(w, fid, at, out)
	for key in keys:
		U._track(w, at[key])
	return out.missing


static func _floors(w: SimWorld, e: Dictionary, key: String, out: Dictionary) -> void:
	if e.get("understrike_floors", []).is_empty():
		U.open_first_floor(w, e)
	var rooms := []
	for r in ROOMS[key]:
		rooms.append_array(C5.ORDER if r == "air" else [r])
	var floors: Array = e.understrike_floors
	while floors.size() < rooms.size():
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, e, depth, U.rock_at(w, e.cell, depth)))
	var air := range(rooms.size()).filter(func(i): return C5.FLOORS.has(rooms[i]))
	if not air.is_empty() and not AirTube13.build_now(w, e, int(air.back()), true):
		out.missing.append("tube " + key)
	for i in rooms.size():
		var type := String(rooms[i])
		if C5.FLOORS.has(type):
			AirTube13.build_floor_now(w, e, floors[i], type)
		elif type == C9.TERMINAL:
			var Maglev13: GDScript = SimWorld.Network13.Maglev13
			var T: Dictionary = Maglev13.build_now(w, e, floors[i])
			for m in MODULES.get(key, []):
				Maglev13.MagModules13.finish(w, T, m)
		elif type != HALL:
			floors[i].room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
			if (FULL.get(key, []) as Array).has(type):
				floors[i].room.full13 = type


static func _station(w: SimWorld, e: Dictionary) -> bool:
	return (e.understrike_floors as Array).any(func(f): return SimWorld.Network13.Rail13.build_station_now(w, e, f))


static func _road(w: SimWorld, a: Dictionary, b: Dictionary, out: Dictionary) -> void:
	var pa := S9._portal(w, a)
	var pb := S9._portal(w, b)
	if pa < 0 or pb < 0:
		out.missing.append("road %d %d" % [int(a.id), int(b.id)])
		return
	var link: Dictionary = SimWorld.Network13.Links13._new_link(w, a, pa, pb)
	link.erase("bore")
	link.state = "open"
	link.lined = true


static func _fill(w: SimWorld, fid: int, e: Dictionary, key: String, out: Dictionary) -> void:
	for good in STOCK.get(key, {}):
		if SimWorld.Refine13.KEYS.has(good):
			SimWorld.Refine13.book(w, fid, "made", good, int(STOCK[key][good]))   # its own refinery made it
		SimWorld.Stock13.put(w, e, good, int(STOCK[key][good]))
	if key == "1":
		AirWing13._sync(w)
		for f in w.sys_state[AirWing13.KEY].floors.values():
			if int(f.bunker) != int(e.id):
				continue
			for i in int(CRAFTS.get(String(f.type), 0)):
				var place = AirWing13.free_place(w, f)
				AirWing13.Craft13.add(w, f, String(C5.factory(String(f.type)).craft), place)
			if f.has("owed"):
				f.owed = 0
		AirWing13.Stores13.fill_now(w, int(e.id))
		AirWing13.Hospital13.fill_now(w, int(e.id))
	for def in PARK.get(key, []):
		if not S9._park(w, e, def):
			out.missing.append("%s in %s" % [def, key])
	for floor in e.understrike_floors:
		if String(floor.get("room", {}).get("type", "")) == "workshop":
			for unit in floor.get("vehicles", []):
				if HURT.has(String(unit.def)):
					unit.hp = float(unit.max_hp) * 0.45
	U.quarter_squad(w, e, range(int(SOLDIERS[key])).map(func(_i): return w.spawn_unit("rifleman", fid, e.pos)))
	var homes: Array = e.understrike_floors.filter(func(f): return String(f.get("room", {}).get("type", "")) == "barracks")
	if not homes.is_empty():
		for i in e.understrike_infantry.size():
			e.understrike_infantry[i].understrike_floor_id = int(homes[i / 8 % homes.size()].id)
	for cars in TRAINS.get(key, []):
		if SimWorld.Network13.Maglev13.MagTrains13.add(w, int(e.id), cars) < 0:
			out.missing.append("maglev train " + key)
	if RAIL_TRAINS.has(key):
		var st: Dictionary = w.sys_state.rail13.stations.get(int(e.id), {})
		if st.is_empty():
			out.missing.append("rail train " + key)
		else:
			SimWorld.Network13.Rail13.Trains13.add(w, st, RAIL_TRAINS[key])


static func _people(w: SimWorld, b: Dictionary, count: Dictionary) -> void:
	var People13: GDScript = SimWorld.People13
	SimWorld.Life13.of(w, b).civilian = true
	var rec: Dictionary = People13._found(b)
	w.sys_state[People13.KEY][int(b.id)] = rec
	for band in count:
		People13.Xeno.place_arrive(rec, band, "idle" if band == "adult" else "none", int(count[band]))
	People13.assign(w, b, rec)
	People13._house(b, rec)
	for s in ["water", "medicine"]:
		SimWorld.Life13.book(w, int(b.owner), "made", s, 60)
		SimWorld.Life13._put_stock(w, b, s, 60)


## The main lab with one add-on lab, both at work, and a refinery wing on the hall floor.
static func _lab(w: SimWorld, b: Dictionary, project: String) -> void:
	var Lab13: GDScript = SimWorld.Lab13
	var floor: Dictionary = b.understrike_floors[0]
	var L := {"bunker": int(b.id), "floor_id": int(floor.id), "owner": int(b.owner), "ready": true, "slot": {}, "pkg": [], "stock": {}, "samples": [], "addons": []}
	L.addons.append({"id": w._new_id(), "type": "geology", "bay": 0, "phase": "done", "left": 0, "total": int(C6.ADDONS.geology.first_ticks), "paid": {}, "slot": {}, "door": "open", "held_by": -1,
		"held_since": 0, "damage": 0, "off": false})
	w.sys_state[Lab13.KEY].labs[int(b.id)] = L
	Lab13._mirror(L, floor)
	for floor2 in (b.understrike_floors as Array).slice(1):   # the first floor and place that has the room
		for x in range(1, 30):
			if _wing(w, b, floor2, "refinery", x):
				return
	push_warning("hours_in14: no room for a refinery")


static func _wing(w: SimWorld, e: Dictionary, floor: Dictionary, template: String, x: int) -> bool:
	var Works: GDScript = SimWorld.Finds13.Works
	var size: Vector2i = C6.WINGS[template].size
	var plan: Dictionary = Works.plan(w, e, floor, {"kind": "wing", "template": template, "x": x, "y": -size.y - 1})
	if String(plan.error) != "":
		return false
	if not floor.has("works"):
		floor.works = []
	floor.works.append({"id": w._new_id(), "kind": "wing", "template": template, "origin": plan.origin, "size": plan.size, "cells": plan.cells, "doors": plan.doors,
		"done": (plan.cells as Array).size(), "state": "done", "shored": []})
	if OS.get_cmdline_user_args().has("--hours-log"):
		print("CHK wing ", template, " floor ", e.understrike_floors.find(floor), " x ", x)
	return true


static func _finds(w: SimWorld, fid: int, at: Dictionary, out: Dictionary) -> void:
	var F: GDScript = SimWorld.Finds13
	var digs := []
	for row in FINDS:
		var e: Dictionary = at[row[0]]
		var kind: String = row[1]
		var done := false
		for floor in e.understrike_floors.slice(1):
			var key := "f:%d" % int(floor.id)
			var cell: Vector2i = F._free_place(floor, kind)
			if cell == F.NOWHERE or w.sys_state.finds13.places.has(key) and not F.at_place(w, key).is_empty():
				continue
			w.sys_state.finds13.places[key] = true
			var find: Dictionary = F.make(w, {"where": "floor", "bunker": int(e.id), "floor_id": int(floor.id), "link_id": -1}, kind, cell)
			F._know(w, fid, find)
			if String(row[2]) != "known":
				var plan: Dictionary = F._open_plan(w, e, find)
				if String(plan.error) != "":
					w.sys_state.finds13.finds.erase(int(find.id))
					continue
				F.set_identity(w, fid, int(find.id), 2)
				if not floor.has("works"):
					floor.works = []
				find.work_id = w._new_id()
				floor.works.append({"id": find.work_id, "kind": "wing", "template": String(C6.KINDS[kind].template), "origin": plan.origin, "size": plan.size, "cells": plan.cells, "doors": plan.doors,
					"done": (plan.cells as Array).size(), "state": "done", "shored": []})
				find.state = "open"
				find.left = int(find.amount) * 4 / 5
			if String(row[2]) == "work":
				if S9._park(w, e, C6.machine_of(kind)):
					digs.append([row[0], int(find.id), C6.machine_of(kind)])
				else:
					out.missing.append("machine for " + kind)
			done = true
			break
		if not done:
			out.missing.append("find " + kind)
	w.sys_state.hours_in14.digs = digs


## The standing orders, given as the player would.
static func orders(w: SimWorld, fid: int, at: Dictionary) -> Array:
	var bad := []
	for k in KEEP:
		var r := w.submit({"type": "network13_keep", "issuer": fid, "building_id": int(at[k[0]]), "key": k[1], "amount": k[2], "source": int(at[k[3]])})
		if not r.ok:
			bad.append([k, r.reason])
	for row in w.sys_state.hours_in14.get("digs", []):
		var id := int(at[row[0]])
		var cars: Array = SimWorld.UnderstrikeFloor11.bunker_units(w.entities[id]).filter(func(u): return String(u.def) == row[2])
		if not cars.is_empty():
			_order(w, bad, {"type": "find13_work", "issuer": fid, "building_id": id, "find_id": int(row[1]), "vehicle_id": int(cars[0].id)})
	for d in DESIGNS:
		_order(w, bad, {"type": "design13_save", "issuer": fid, "name": d[0], "base": d[1], "packs": d[2]})
	for c in COPIES:
		_order(w, bad, {"type": "blueprint13_copy", "issuer": fid, "building_id": int(at[c[0]]), "name": c[1]})
	var labs: Dictionary = w.sys_state.lab13.labs
	for p in LAB_WORK:
		var slot = p[0] if p[0] == "main" else labs[int(at["2"])].addons[0].id
		_order(w, bad, {"type": "lab13_research", "issuer": fid, "building_id": int(at["2"]), "slot": str(slot), "project": p[1]})
	return bad


## hours_in14.tick, every ROUND_EVERY ticks.
static func rounds(w: SimWorld, fid: int, at: Dictionary, n: int) -> void:
	var r: Array = ROUNDS[n % ROUNDS.size()]
	var from := int(at.get(r[1], -1))
	var to := int(at.get(r[2], -1))
	if not w.entities.has(from) or not w.entities.has(to) or int(w.entities[from].owner) != fid or int(w.entities[to].owner) != fid:
		return
	var left := int(SimWorld.Network13.Stock13.stock_of(w, w.entities[from], r[3])) - int(SimWorld.Network13.Freight13.keep_level(w, from, r[3]))
	if left < (int(r[4]) if r[0] == "mag" else int(r[4]) * int(C9.PALLET)):
		return
	var cmd := {"type": "maglev13_send", "issuer": fid, "building_id": from, "to": to, "load": {"goods": {r[3]: r[4]}}} if r[0] == "mag" \
		else {"type": "network13_ship", "issuer": fid, "building_id": from, "to_bunker": to, "key": r[3], "pallets": r[4]}
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
	if OS.get_cmdline_user_args().has("--hours-log"):
		print("CHK round ", w.tick, " ", r, " ", why)


static func _order(w: SimWorld, bad: Array, cmd: Dictionary) -> void:
	var r := w.submit(cmd)
	if not r.ok:
		bad.append([cmd, r.reason])
