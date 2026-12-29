extends RefCounted
## G13 slice 6 DISC-01 / DISC-02: what lies in the rock behind a bunker floor or on a bored link, and how the player learns of it:
## survey or strike -> sample -> research (lab13) -> open -> extraction. CONTRACTS_S6 sections 2 to 5 and 8.
## sys_state.finds13 exists only when cfg.finds13 is set (setup). With it absent every hook is one `has` check.
##   {ver, rare (finds of a rare kind rolled so far), places {key: true} (rolled already), surveyed {key: {fid: true}},
##    surveys {key: {owner, left, total, from}} (running), finds {find_id: F}}; key "f:<floor id>" or "l:<link id>"
##   F {id, kind, where "floor" | "link", bunker (on a link: the end that works it), floor_id, link_id (-1 = none),
##    at (floor: chamber origin, link: index in link.route), amount, left, cut (tiles of it dug away by other works),
##    known {fid: tick}, identity {fid: 0..2}, sample {fid: "" | "taking" | "stored" | "spent"}, sample_left,
##    state "closed" | "digging" | "open" | "worked_out" | "filled" | "lost", work_id, job {} | {unit, owner, left, total (ticks of the cycle), phase
##    "drive" | "work", pause}, ask {} | {owner, by "work" | "upgrade", id}, yes {fid: true}}
## A place is rolled once, from its own stream (match seed + place), so nothing built elsewhere moves a find. One find at most a place.
## SECRECY: kind and origin stay in here. A read function, event or refusal gives the look only (C6.KINDS look, art) and what the side found out:
##   name, kind name, material and finding from identity 2 on. A side without the find gets nothing, and a refusal never tells of an unknown find.
## G12 files reach this file only through SimWorld.Finds13.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Script13 = preload("res://sim/systems/script13.gd")
const Forge = preload("res://sim/forge12.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "finds13"
const HOME_WAIT := "home_wait13"   # on a machine whose work is over and whose home has no free bay
const COMMANDS := ["find13_survey", "find13_sample", "find13_open", "find13_work", "find13_stop", "find13_decide"]
const NOWHERE := Vector2i(99, 99)
const UNKNOWN := "Nothing is known there."
const GONE := "Nothing is left there."
const SECURE := "Secure this sector first."
const IN_THE_WAY := "Something stands where the chamber goes: fill it in first."
const CONFIRM := "Confirm: cutting into it cannot be undone."
const HOLD := "Paused: something in the rock needs your decision."
const NEEDS_LAB := "Its material is not supported yet: research a sample in the Geology + materials lab."
const NO_WAY := "No way for a vehicle leads there."
const PAUSE_SECURE := "Paused: secure this sector."
const PAUSE_WAY := "Paused: no way for a vehicle leads there."
const MOVED := "Stopped: the machine was moved to other work."
const LOST := "Stopped: the machine that worked here is gone."
const LINK_CUT := "Stopped: the link is cut, the machine drives back."


## new_match, after Life13.setup.
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("finds13", false)) and w.sys_state.has("network13") and w.sys_state.has("life13"):
		w.sys_state[KEY] = {"ver": 1, "rare": 0, "places": {}, "surveyed": {}, "surveys": {}, "finds": {}}


## A save from before a part of the slice was built (world.gd from_dict): what is missing starts empty.
static func complete(w: SimWorld) -> void:
	if on(w):
		for sys in [SimWorld.Lab13, SimWorld.Refine13, SimWorld.Spoil13, SimWorld.Cave13]:
			if not w.sys_state.has(sys.KEY):
				sys.setup(w)
		if not w.sys_state.has(SimWorld.Refine13.BOOKS):
			w.sys_state[SimWorld.Refine13.BOOKS] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## A place's own random stream: never the match's source, and never an entity id in the key.
static func stream(w: SimWorld, key: String, salt := 0) -> SimRng:
	return Forge._stream(w.seed_value, key, salt)


# ---------------------------------------------------------------- where a find lies
static func rect_of(find: Dictionary) -> Rect2i:
	return Rect2i(find.at, C6.size_of(String(find.kind))) if String(find.where) == "floor" else Rect2i()


static func place_of(find: Dictionary) -> String:
	return "f:%d" % int(find.floor_id) if String(find.where) == "floor" else "l:%d" % int(find.link_id)


## The find of a place key, or {}.
static func at_place(w: SimWorld, key: String) -> Dictionary:
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:   # one a place: the order does not matter
		if place_of(finds[id]) == key:
			return finds[id]
	return {}


static func _link(w: SimWorld, link_id: int) -> Dictionary:
	return w.sys_state.network13.links.get(link_id, {})


## The find's floor in this bunker, or {} (a link has none).
static func floor_of(entrance: Dictionary, find: Dictionary) -> Dictionary:
	return U._floor(entrance, int(find.floor_id)) if String(find.where) == "floor" and not entrance.is_empty() else {}


## True when a chamber cell falls into a back room of this full-floor type.
static func _under_rooms(type: String, rect: Rect2i) -> bool:
	if type == "":
		return false
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if FloorTypes13.back_room_at(type, Vector2i(x, y)) != "":
				return true
	return false


## "" or why no chamber of this shape can stand there now: other works, or the back rooms of a full floor (also one being built).
static func place_error(floor: Dictionary, rect: Rect2i) -> String:
	if Works._footprint_error(Works.cells_state(floor), rect) != "":
		return IN_THE_WAY
	var room: Dictionary = floor.get("room", {})
	if _under_rooms(String(room.get("full13", room.get("up13", {}).get("type", ""))), rect):
		return "The back rooms of this floor stand where the chamber goes."
	return ""


static func _free_place(floor: Dictionary, kind: String) -> Vector2i:
	var size := C6.size_of(kind)
	for x in C6.PLACES[C6.KINDS[kind].template]:
		if place_error(floor, Rect2i(Vector2i(int(x), -size.y), size)) == "":
			return Vector2i(int(x), -size.y)
	return NOWHERE


# ---------------------------------------------------------------- seeding (contract section 3)
## Rolls every place not seen yet: bunkers in ascending id with their floors, then links. The order decides who meets the rare cap.
static func roll_all(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var net: Dictionary = w.sys_state.network13
	for id in _sorted(net.bunkers):
		for floor in w.entities.get(id, {}).get("understrike_floors", []):   # B1 down: ascending ids
			var key := "f:%d" % int(floor.id)
			if not st.places.has(key):
				st.places[key] = true
				_roll(w, {"where": "floor", "bunker": int(id), "floor_id": int(floor.id), "link_id": -1}, floor, {})
	for id in _sorted(net.links):
		var key := "l:%d" % int(id)
		if not st.places.has(key):
			st.places[key] = true
			var link: Dictionary = net.links[id]
			_roll(w, {"where": "link", "bunker": int(net.portals.get(int(link.a), {}).get("bunker", -1)), "floor_id": -1, "link_id": int(id)}, {}, link)


## One roll in 100, then a kind by weight; a rare kind over the cap is rolled again among the natural ones.
static func _roll(w: SimWorld, find: Dictionary, floor: Dictionary, link: Dictionary) -> void:
	var on_link := String(find.where) == "link"
	if on_link and int(link.length) < C6.LINK_MIN:
		return
	var st: Dictionary = w.sys_state[KEY]
	var rng := stream(w, "find:" + Script13.place_key(w, find))
	var kind := _draw(rng, on_link)
	if kind == "":
		return
	if C6.rare(kind) and int(st.rare) >= C6.RARE_MAX:
		kind = _pick(rng, on_link, false)
	var at = NOWHERE
	if on_link:
		var from_lesser := rng.randi_range(int(link.length) / 4, int(link.length) * 3 / 4)   # counted from the lesser end cell, as Links13.route draws it
		at = from_lesser if not Vector2i(link.route[-1]) < Vector2i(link.route[0]) else int(link.length) - from_lesser
	else:
		at = _free_place(floor, kind)
		if at == NOWHERE:
			return
	if C6.rare(kind):
		st.rare = int(st.rare) + 1
	make(w, find, kind, at)


## The two draws every place begins with: is there anything, and what. "" = nothing.
static func _draw(rng: SimRng, on_link: bool) -> String:
	return "" if rng.randi_range(0, 99) >= (C6.LINK_PCT if on_link else C6.FLOOR_PCT) else _pick(rng, on_link, true)


## What the roll will put behind a floor of a bunker whose entrance stands on `cell` ("" = nothing), before the rare cap and if there is room. For the practice
## setup alone (practice13_s6 chooses its bunker's place by it): no page, event or refusal may ever ask this.
static func peek(w: SimWorld, cell: Vector2i, depth: int) -> String:
	return _draw(stream(w, "find:" + Script13.floor_key(cell, depth)), false)


## The record of a new find. `find`: {where, bunker, floor_id, link_id}. For the roll and for tests: a match never sets one by hand.
static func make(w: SimWorld, find: Dictionary, kind: String, at: Variant) -> Dictionary:
	var amount := int(C6.KINDS[kind].amount)
	find.merge({"id": w._new_id(), "kind": kind, "at": at, "amount": amount, "left": amount, "cut": 0, "known": {}, "identity": {}, "sample": {},
		"sample_left": 0, "state": "closed", "work_id": -1, "job": {}, "ask": {}, "yes": {}})
	w.sys_state[KEY].finds[int(find.id)] = find
	return find


static func _pick(rng: SimRng, on_link: bool, with_rare: bool) -> String:
	var kinds: Array = C6.KINDS.keys().filter(func(k): return (with_rare or not C6.rare(k)) and (not on_link or bool(C6.KINDS[k].link)))
	var total := 0
	for k in kinds:
		total += int(C6.KINDS[k].weight)
	var r := rng.randi_range(0, total - 1)
	for k in kinds:
		r -= int(C6.KINDS[k].weight)
		if r < 0:
			return k
	return kinds[-1]


# ---------------------------------------------------------------- knowing
static func _owners(fid: int, find: Dictionary) -> Dictionary:
	return {"owners": [fid], "building_id": int(find.bunker), "floor_id": int(find.floor_id), "link_id": int(find.link_id), "find_id": int(find.id)}


## The side learns that something is there. A later find of a natural kind it has supported before starts at tentative.
static func _know(w: SimWorld, fid: int, find: Dictionary) -> void:
	if find.known.has(fid):
		return
	find.known[fid] = w.tick
	find.identity[fid] = 1 if not C6.rare(String(find.kind)) and _supports(w, fid, String(find.kind)) else 0
	find.sample[fid] = ""
	if String(find.where) == "link" and String(find.state) == "closed":
		find.state = "open"   # the tunnel runs past it: there is no chamber to cut


static func _supports(w: SimWorld, fid: int, kind: String) -> bool:
	var finds: Dictionary = w.sys_state[KEY].finds
	return finds.keys().any(func(id): return String(finds[id].kind) == kind and int(finds[id].identity.get(fid, 0)) == 2)


## Lab13: research moves the find to `level` for this side. A supported natural kind makes the side's other finds of it tentative.
static func set_identity(w: SimWorld, fid: int, find_id: int, level: int) -> void:
	var finds: Dictionary = w.sys_state[KEY].finds
	var find: Dictionary = finds.get(find_id, {})
	if find.is_empty() or not find.known.has(fid) or int(find.identity[fid]) >= level:
		return
	find.identity[fid] = clampi(level, 0, 2)
	w.emit("Find13Identity", _owners(fid, find).merged({"level": int(find.identity[fid])}))
	if level < 2 or C6.rare(String(find.kind)):
		return
	for id in _sorted(finds):
		if String(finds[id].kind) == String(find.kind) and int(finds[id].identity.get(fid, 2)) == 0:
			set_identity(w, fid, int(id), 1)


static func _strike(w: SimWorld, fid: int, find: Dictionary, by: String) -> void:
	if not find.known.has(fid):
		_know(w, fid, find)
		w.emit("Find13Struck", _owners(fid, find).merged({"by": by}))


## `n` tiles of a closed find are dug away by something else: the same share of what lies there is lost.
static func _cut(w: SimWorld, find: Dictionary, n: int) -> void:
	var size := C6.size_of(String(find.kind))
	var tiles := size.x * size.y
	find.cut = mini(tiles, int(find.cut) + n)
	find.left = mini(int(find.left), int(find.amount) * (tiles - int(find.cut)) / tiles)
	if int(find.amount) > 0 and int(find.left) == 0:
		find.state = "lost"
	if String(find.kind) == "cavern":
		SimWorld.Cave13.harm(w, find, "dig", n)


## Only a rare find stops the crews, and only until the side has said yes once.
static func _must_ask(w: SimWorld, fid: int, find: Dictionary, by: String, id: int) -> bool:
	if not C6.rare(String(find.kind)) or bool(find.yes.get(fid, false)):
		return false
	if find.ask.is_empty():
		find.ask = {"owner": fid, "by": by, "id": id}
		w.emit("Find13Asks", _owners(fid, find))
	return true


# ---------------------------------------------------------------- hooks
## Works._dig, when crews start tile `c` of a work: true = they wait for the player's decision and the tile is not started.
static func hit(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary, c: Vector2i) -> bool:
	var fid := int(entrance.owner)
	var key := "f:%d" % int(floor.id)
	if not w.sys_state[KEY].places.has(key):
		roll_all(w)   # a floor dug since the last scan ("Instant build"): the same order of rolls
	var find := at_place(w, key)
	if find.is_empty() or String(find.state) != "closed" or not rect_of(find).has_point(c):
		return false
	if SimWorld.Network13.plays(w, fid):   # another side that holds the bunker digs on: nobody tells it, nobody asks it
		_strike(w, fid, find, "work")
		if _must_ask(w, fid, find, "work", int(work.id)):
			return true
	_cut(w, find, 1)
	return false


## Links13._tick_bore, after a finished tile. Natural kinds only lie on links, so a bore never waits.
static func on_tile(w: SimWorld, link: Dictionary, done: int) -> void:
	var key := "l:%d" % int(link.id)
	if not w.sys_state[KEY].places.has(key):
		roll_all(w)
	var find := at_place(w, key)
	var fid := int(link.bore.get("owner", -1))
	if find.is_empty() or find.known.has(fid) or String(find.state) in ["filled", "lost"]:
		return
	var at := done if link.bore.has("span") or int(link.bore.from) == int(link.a) else int(link.length) - done
	if at == int(find.at):
		_cut(w, find, 1)
		_strike(w, fid, find, "bore")


## FullFloor13._tick_upgrade at the end of the dig, every tick until the fit-out starts: "" or why it waits. New back rooms go
## through a closed find: a natural one is lost, a rare one waits for the player.
static func struck_floor(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var fid := int(entrance.owner)
	var key := "f:%d" % int(floor.id)
	if not w.sys_state[KEY].places.has(key):
		roll_all(w)
	var find := at_place(w, key)
	if find.is_empty() or String(find.state) != "closed" or not _under_rooms(String(floor.room.up13.type), rect_of(find)):
		return ""
	_strike(w, fid, find, "upgrade")
	if _must_ask(w, fid, find, "upgrade", -1):
		return HOLD
	find.left = 0
	find.state = "lost"
	if String(find.kind) == "cavern":
		SimWorld.Cave13.harm(w, find, "fill", 0)
	return ""


## Works.validate_command: a dig order may not name this wing: a find's chamber (find13_open digs it) or a slice 6 wing in a match without finds.
static func not_a_plan(w: SimWorld, template: String) -> bool:
	return C6.WINGS.has(template) and (C6.FIND_WINGS.has(template) or not on(w))


static func _by_work(w: SimWorld, work_id: int) -> Dictionary:
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:
		if int(finds[id].work_id) == work_id:
			return finds[id]
	return {}


## Works._finished: a find's chamber stands.
static func on_work_done(w: SimWorld, entrance: Dictionary, work: Dictionary) -> void:
	var find := _by_work(w, int(work.id))
	if find.is_empty() or String(find.state) != "digging":
		return
	find.state = "open"
	w.emit("Find13Opened", _owners(int(entrance.owner), find))
	if String(find.kind) == "cavern":
		SimWorld.Cave13.on_open(w, find)


## Works._cancel: the chamber was given up half dug. What is dug stays as a passage, the find is closed rock again.
static func on_work_cancelled(w: SimWorld, work: Dictionary) -> void:
	var find := _by_work(w, int(work.id))
	if not find.is_empty() and String(find.state) == "digging":
		find.state = "closed"
		find.work_id = -1


## Works.fill_in: a chamber filled in takes what is left with it.
static func on_work_filled(w: SimWorld, work: Dictionary) -> void:
	var find := _by_work(w, int(work.id))
	if find.is_empty():
		return
	find.state = "filled"
	find.left = 0
	_halt(w, find)
	SimWorld.Network13.Spoil13.on_filled(w, find)
	if String(find.kind) == "cavern":
		SimWorld.Cave13.harm(w, find, "fill", 0)


## Network13.on_entrance_destroyed, before its portals go: the floors and what lay behind them are gone; a link's find stays with the link.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var id := int(entrance.id)
	for floor in entrance.get("understrike_floors", []):
		for part in ["places", "surveyed", "surveys"]:
			st[part].erase("f:%d" % int(floor.id))
	for find_id in _sorted(st.finds):
		var find: Dictionary = st.finds[find_id]
		if int(find.bunker) != id:
			continue
		if String(find.where) == "floor":
			st.finds.erase(find_id)
			continue
		find.job = {}   # its machine goes with the floors
		_drop_sample(find)
		for end in [int(_link(w, int(find.link_id)).get("a", -1)), int(_link(w, int(find.link_id)).get("b", -1))]:
			var other := int(w.sys_state.network13.portals.get(end, {}).get("bunker", -1))
			if other >= 0 and other != id:
				find.bunker = other
	for key in _sorted(st.surveys):
		if int(st.surveys[key].from) == id:
			st.surveys.erase(key)


## Power13.sources (lab job): grid units from opened hot ground in this bunker.
static func heat(w: SimWorld, entrance: Dictionary) -> int:
	if not on(w):
		return 0
	var n := 0
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:
		if String(finds[id].kind) == "hot_ground" and String(finds[id].state) == "open" and String(finds[id].where) == "floor" \
				and int(finds[id].bunker) == int(entrance.id) and U.sector_operational(floor_of(entrance, finds[id])):
			n += C6.HEAT_OUTPUT
	return n


# ---------------------------------------------------------------- orders (contract section 4)
## The find a side can give orders about from this bunker: known to it, on a floor here or on a link that ends here.
static func here(w: SimWorld, fid: int, entrance: Dictionary, find_id: int) -> Dictionary:
	var find: Dictionary = w.sys_state[KEY].finds.get(find_id, {})
	if find.is_empty() or not find.known.has(fid):
		return {}
	if String(find.where) == "floor":
		return find if int(find.bunker) == int(entrance.id) else {}
	var link := _link(w, int(find.link_id))
	return find if not link.is_empty() and SimWorld.Network13.Links13._end_here(w, link, entrance) >= 0 else {}


## "" or why nobody can work at this floor or link now.
static func _secure(w: SimWorld, floor: Dictionary, link_id: int) -> String:
	if link_id < 0:
		return "" if not floor.is_empty() and U.sector_operational(floor) and not floor.has("raid") else SECURE
	var raided: bool = w.sys_state.network13.get("link_raids", {}).has(link_id)
	return SECURE if raided or not SimWorld.Network13.Links13.usable(w, _link(w, link_id)) else ""


static func idle_workers(w: SimWorld, entrance: Dictionary) -> int:
	return (w.sys_state.get("people13", {}).get(int(entrance.id), {}).get("cohorts", {}).get("adult:idle", []) as Array).size()


static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if String(cmd.type) == "find13_survey":
		return _survey_error(w, cmd, entrance)
	var fid := int(cmd.issuer)
	var find := here(w, fid, entrance, int(cmd.get("find_id", -1)))
	if String(cmd.type) == "find13_decide":
		return "" if not find.is_empty() and int(find.ask.get("owner", -1)) == fid and typeof(cmd.get("dig")) == TYPE_BOOL \
			else "There is nothing to decide here."
	if find.is_empty():
		return UNKNOWN
	match String(cmd.type):
		"find13_sample":
			if String(find.sample[fid]) != "":
				return "A sample has already been taken."
			if String(find.state) in ["filled", "lost"]:
				return GONE
			if _secure(w, floor_of(entrance, find), int(find.link_id)) != "":
				return SECURE
			return "" if idle_workers(w, entrance) > 0 else "No worker is free to take it."
		"find13_open":
			return _open_error(w, cmd, entrance, find)
		"find13_work":
			return _work_error(w, cmd, entrance, find)
		"find13_stop":
			return "" if not find.job.is_empty() and int(find.bunker) == int(entrance.id) else "No machine works here."
	return "Unknown network order."


static func _survey_key(cmd: Dictionary) -> String:
	return "l:%d" % int(cmd.link_id) if int(cmd.get("link_id", -1)) >= 0 else "f:%d" % int(cmd.get("floor_id", -1))


static func _survey_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var link_id := int(cmd.get("link_id", -1))
	var floor := U._floor(entrance, int(cmd.get("floor_id", -1)))
	var link := _link(w, link_id) if link_id >= 0 else {}
	if link_id >= 0:
		if link.is_empty() or String(link.state) != "open" or SimWorld.Network13.Links13._end_here(w, link, entrance) < 0:
			return "Select an excavated floor or an open link."
	elif floor.is_empty():
		return "Select an excavated floor or an open link."
	var st: Dictionary = w.sys_state[KEY]
	var key := _survey_key(cmd)
	var find := at_place(w, key)
	if st.surveyed.get(key, {}).has(fid) or (not find.is_empty() and find.known.has(fid)):
		return "This place has already been surveyed."
	if st.surveys.has(key):
		return "A survey is already running here."
	if not U.bunker_has_power(w, entrance):
		return "Restore power to the sensors."
	if _secure(w, floor, link_id) != "":
		return SECURE
	return Stock13.can_spend_at(w, entrance, C6.SURVEY_COST)


static func _open_plan(w: SimWorld, entrance: Dictionary, find: Dictionary) -> Dictionary:
	return Works.plan(w, entrance, floor_of(entrance, find), {"kind": "wing", "template": String(C6.KINDS[find.kind].template),
		"x": int(find.at.x), "y": int(find.at.y)})


static func _open_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary, find: Dictionary) -> String:
	if String(find.state) == "digging":
		return "Crews are already opening it."
	if String(find.state) in ["open", "worked_out"]:
		return "It is already open."
	if String(find.state) != "closed":
		return GONE
	var floor := floor_of(entrance, find)
	var why := place_error(floor, rect_of(find))
	if why != "":
		return why
	if C6.rare(String(find.kind)) and not (typeof(cmd.get("yes")) == TYPE_BOOL and bool(cmd.yes)):
		return CONFIRM
	if bool(w.cfg.get("live_mode", false)):
		return "Excavation is unavailable in Live mode."
	if _secure(w, floor, -1) != "":
		return SECURE
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power before digging."
	var p := _open_plan(w, entrance, find)
	return String(p.error) if String(p.error) != "" else Stock13.can_spend_at(w, entrance, p.cost)


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	var fid := int(cmd.issuer)
	if String(cmd.type) == "find13_survey":
		if Stock13.spend_at(w, entrance, C6.SURVEY_COST, "find13_survey"):
			w.sys_state[KEY].surveys[_survey_key(cmd)] = {"owner": fid, "left": SimWorld.Lab13.survey_ticks(w, fid),
				"total": SimWorld.Lab13.survey_ticks(w, fid), "from": int(entrance.id)}
		return
	var find := here(w, fid, entrance, int(cmd.find_id))
	match String(cmd.type):
		"find13_sample":
			find.sample[fid] = "taking"
			find.sample_left = C6.SAMPLE_TICKS
			find.bunker = int(entrance.id)
		"find13_open":
			var p := _open_plan(w, entrance, find)
			if Stock13.spend_at(w, entrance, p.cost, "find13_open"):
				if C6.rare(String(find.kind)):
					find.yes[fid] = true
				find.state = "digging"
				find.work_id = Works._start(w, entrance, floor_of(entrance, find), p)
		"find13_decide":
			_decide(w, entrance, find, fid, bool(cmd.dig))
		"find13_work":
			find.bunker = int(entrance.id)
			var ticks := int(C6.CYCLES[C6.KINDS[find.kind].material][1])
			find.job = {"unit": int(cmd.vehicle_id), "owner": fid, "left": ticks, "total": ticks, "phase": "drive", "pause": ""}
			_send(w, entrance, find, Floor11.find_unit(entrance, int(cmd.vehicle_id)))
		"find13_stop":
			_halt(w, find)


## dig: the work goes on and what it cuts through is lost. Not dig: the work is withdrawn as Works._cancel does; an upgrade is stopped and
## its fit-out share comes back (its dig is done). Called from the order only, never from inside Works._dig.
static func _decide(w: SimWorld, entrance: Dictionary, find: Dictionary, fid: int, dig: bool) -> void:
	var ask: Dictionary = find.ask
	find.ask = {}
	if dig:
		find.yes[fid] = true
		return
	var floor := floor_of(entrance, find)
	if String(ask.by) == "work":
		var work := Works.find_work(floor, int(ask.id))
		if not work.is_empty() and String(work.state) != "done":
			Works._cancel(w, entrance, floor, work, fid)
	elif floor.get("room", {}).has("up13"):
		var refund := {}
		for k in floor.room.up13.paid:
			refund[k] = int(floor.room.up13.paid[k]) * C6.FIT_LEFT_PCT / 100
		SimWorld.FullFloor13.withdraw(w, entrance, floor, refund)


# ---------------------------------------------------------------- tick
## Network13.tick, after Raids13, only with finds13 on.
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if w.tick % C6.SCAN_TICKS == 0:
		roll_all(w)
		_tidy(w)
	if not st.surveys.is_empty():
		_tick_surveys(w)
	for id in _sorted(st.finds):
		if int(st.finds[id].sample_left) > 0:
			_tick_sample(w, st.finds[id])
		if not st.finds[id].job.is_empty():
			_tick_job(w, st.finds[id])


## Every SCAN_TICKS: a find whose link is gone goes too, and a question whose work, upgrade or owner is gone is no question any more.
static func _tidy(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	for id in _sorted(st.finds):
		var find: Dictionary = st.finds[id]
		if String(find.where) == "link" and _link(w, int(find.link_id)).is_empty():
			for part in ["places", "surveyed", "surveys"]:
				st[part].erase(place_of(find))
			_halt(w, find)
			st.finds.erase(id)
		elif not find.ask.is_empty() and not _ask_stands(w, find):
			find.ask = {}
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(int(id), {})
		for floor in entrance.get("understrike_floors", []):
			for unit in floor.get("vehicles", []):
				if unit.has(HOME_WAIT) and (home_floor(entrance, unit) < 0 or go_home(w, entrance, unit)):
					unit.erase(HOME_WAIT)


static func _ask_stands(w: SimWorld, find: Dictionary) -> bool:
	var entrance: Dictionary = w.entities.get(int(find.bunker), {})
	var floor := floor_of(entrance, find)
	if floor.is_empty() or int(entrance.owner) != int(find.ask.owner):
		return false
	if String(find.ask.by) == "work":
		return String(Works.find_work(floor, int(find.ask.id)).get("state", "done")) != "done"
	return floor.get("room", {}).has("up13")


## "" or why a running survey stands still.
static func _survey_pause(w: SimWorld, key: String, survey: Dictionary) -> String:
	var entrance: Dictionary = w.entities[int(survey.from)]
	if not U.bunker_has_power(w, entrance):
		return "Paused: restore power to the sensors."
	var id := int(key.get_slice(":", 1))
	var why := _secure(w, U._floor(entrance, id), -1) if key.begins_with("f:") else _secure(w, {}, id)
	return "Paused: secure this sector." if why != "" else ""


static func _tick_surveys(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	for key in _sorted(st.surveys):
		var survey: Dictionary = st.surveys[key]
		var fid := int(survey.owner)
		var entrance: Dictionary = w.entities.get(int(survey.from), {})
		if entrance.is_empty() or int(entrance.owner) != fid or (String(key).begins_with("l:") and _link(w, int(String(key).get_slice(":", 1))).is_empty()):
			st.surveys.erase(key)   # the bunker changed hands, or the link is gone
			continue
		if _survey_pause(w, key, survey) != "":
			continue
		survey.left = int(survey.left) - 1
		if int(survey.left) > 0:
			continue
		st.surveys.erase(key)
		if not st.surveyed.has(key):
			st.surveyed[key] = {}
		st.surveyed[key][fid] = true
		if not st.places.has(key):
			roll_all(w)
		var find := at_place(w, key)
		var seen := not find.is_empty() and not String(find.state) in ["filled", "lost"]
		if seen:
			_know(w, fid, find)
		var id := int(String(key).get_slice(":", 1))
		w.emit("Find13Surveyed", {"owners": [fid], "building_id": int(survey.from), "floor_id": id if String(key).begins_with("f:") else -1,
			"link_id": id if String(key).begins_with("l:") else -1, "find_id": int(find.id) if seen else -1})


## A sample that was being taken is not taken: it can be ordered again.
static func _drop_sample(find: Dictionary) -> void:
	for side in find.sample:
		if String(find.sample[side]) == "taking":
			find.sample[side] = ""
	find.sample_left = 0


static func _tick_sample(w: SimWorld, find: Dictionary) -> void:
	var entrance: Dictionary = w.entities.get(int(find.bunker), {})
	var fid := int(entrance.get("owner", -1))
	if String(find.sample.get(fid, "")) != "taking" or String(find.state) in ["filled", "lost"]:   # the bunker changed hands, or nothing is left
		_drop_sample(find)
		return
	if _secure(w, floor_of(entrance, find), int(find.link_id)) != "":
		return
	find.sample_left = int(find.sample_left) - 1
	if int(find.sample_left) == 0:
		find.sample[fid] = "stored"
		w.emit("Find13Sampled", _owners(fid, find))
		SimWorld.Lab13.on_sample(w, entrance, fid, find)


# ---------------------------------------------------------------- extraction (DISC-03): a machine works an opened find, cycle by cycle
## The machine drives by an order written straight into it (uorder.find13), as Links13 sends a borer to the eye: full Storage and civil floors have no bay, so
## an ordinary order would be refused there (contract X8). It stops and turns in the hall before the door and drives straight in, works while it stands on its
## place, and what a cycle frees goes to the bunker when the cycle ends: until then it lies in the rock, so a stop never loses or makes anything.
## The player's next order to the machine ends its work (ordered); a raid, a dark bunker or a shut way only makes it wait, with its reason.

## Network13.busy: true for a machine that has a job at a find. Jam13 and the parking code leave it alone.
static func works(w: SimWorld, unit_id: int) -> bool:
	if not on(w):
		return false
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:
		if int(finds[id].job.get("unit", -1)) == unit_id:
			return true
	return false


## Trips13.player_command: an order of the player to this vehicle. Only a better place in the lift queue and a new home leave its job as it is.
static func ordered(w: SimWorld, cmd: Dictionary, unit_id: int) -> void:
	if String(cmd.type) in ["understrike_prioritize_lift", "network13_set_home"]:
		return
	Floor11.find_unit(w.entities.get(int(cmd.get("building_id", -1)), {}), unit_id).erase(HOME_WAIT)
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:
		if int(finds[id].job.get("unit", -1)) == unit_id:
			finds[id].job = {}


## Where the find is worked: {floor, goal, pid (the portal whose eye it is, or -1)}, {} when that place is gone. `find.bunker` is the end that works it.
static func _place(w: SimWorld, entrance: Dictionary, find: Dictionary) -> Dictionary:
	if String(find.where) == "floor":
		var floor := floor_of(entrance, find)
		return {} if floor.is_empty() else {"floor": floor, "pid": -1, "goal": Vector2(find.at) + C6.work_point(String(find.kind))}
	var link := _link(w, int(find.link_id))
	var pid: int = -1 if link.is_empty() else SimWorld.Network13.Links13._end_here(w, link, entrance)
	var hall: Dictionary = {} if pid < 0 else SimWorld.Network13.Links13._portal_floor(w, pid)
	return {} if hall.is_empty() else {"floor": hall, "pid": pid, "goal": SimWorld.Network13.Links13.eye(w, pid)}


## True when a vehicle can drive straight from hall point `a` up through the door to `b` (same column).
static func _straight(floor: Dictionary, a: Vector2, b: Vector2) -> bool:
	var g := Floor11._grid(floor)
	var c := Vector2i(floori(a.x), floori(a.y))
	if not Floor11._enter(g, c, true):
		return false
	while c.y > floori(b.y):
		var n := c + Vector2i(0, -1)
		if not Floor11._enter(g, n, true) or not Floor11._cross(g, c, n, Floor11.locked(floor)):
			return false
		c = n
	return true


## The way of `unit` from `from` on the find's floor: to a point where it stops and turns, on the axis of the door, then straight in. [] when there is none.
static func _lane(w: SimWorld, place: Dictionary, unit: Dictionary, from: Vector2) -> Array:
	var goal: Vector2 = place.goal
	var stops: Array = C6.STAGE_Y.map(func(y): return Vector2(goal.x, y)) if int(place.pid) < 0 else [SimWorld.Network13.Trips13.approach_point(w, int(place.pid), unit)]
	for stop in stops:
		if int(place.pid) < 0 and not _straight(place.floor, stop, goal):
			continue
		var path: Array = [stop] if from.distance_to(stop) < 0.05 else SimWorld.Network13.Trips13.floor_way(place.floor, unit, from, stop, w)
		if not path.is_empty() and (path.back() as Vector2).is_equal_approx(stop):
			return path + [goal]
	return []


## The floor a vehicle of this bunker is counted on, by its id.
static func _stands_on(entrance: Dictionary, unit_id: int) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		for v in floor.get("vehicles", []):
			if int(v.id) == unit_id:
				return floor
	return {}


## True when `unit` can drive to the find now: on its floor, or through the lift.
static func _reaches(w: SimWorld, entrance: Dictionary, place: Dictionary, unit: Dictionary) -> bool:
	var here := _stands_on(entrance, int(unit.id))
	if place.is_empty() or here.is_empty() or not unit.has("ufp"):
		return false
	if Floor11.in_cabin(entrance, int(unit.id)):
		return not _lane(w, place, unit, Floor11.lift_at(place.floor)).is_empty()
	if int(here.id) == int(place.floor.id):
		return _on_place(entrance, place, unit) or not _lane(w, place, unit, unit.ufp).is_empty()
	return SimWorld.Network13.Trips13._lift_ok(unit) and not Floor11.find_path(here, unit.ufp, Floor11.lift_at(here), true).is_empty() \
		and not _lane(w, place, unit, Floor11.lift_at(place.floor)).is_empty()


static func _work_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary, find: Dictionary) -> String:
	var state := String(find.state)
	if state in ["closed", "digging"]:
		return "Open the find first."
	if state in ["filled", "lost"]:
		return GONE
	if int(find.identity[int(cmd.issuer)]) < 2:
		return NEEDS_LAB
	var machine := C6.machine_of(String(find.kind))
	if machine == "":
		return "There is nothing to mine here."
	var id := int(cmd.get("vehicle_id", -1))
	var unit := Floor11.find_unit(entrance, id)
	if unit.is_empty() or String(unit.def) != machine:
		return "This machine cannot work it: use a %s." % Content.unit(machine).name
	if int(find.job.get("unit", -1)) == id:
		return "This machine already works here."
	if not find.job.is_empty():
		return "Another machine works it."
	if not SimWorld.Network13.trip_of(w, id).is_empty():
		return "This machine is on its way to another bunker."
	if state == "open" and String(find.where) == "link" and _link(w, int(find.link_id)).has("lining"):
		return "The tunnel is being lined: wait until the borer has left the portal."
	if state == "open" and not _reaches(w, entrance, _place(w, entrance, find), unit):
		return NO_WAY
	if C6.rare(String(find.kind)) and not (typeof(cmd.get("yes")) == TYPE_BOOL and bool(cmd.yes)):
		return CONFIRM
	return "" if state == "open" else "It is worked out."


## True when the machine stands where it works.
static func _on_place(entrance: Dictionary, place: Dictionary, unit: Dictionary) -> bool:
	return int(_stands_on(entrance, int(unit.id)).get("id", -1)) == int(place.floor.id) and not Floor11.in_cabin(entrance, int(unit.id)) \
		and (unit.ufp as Vector2).distance_to(place.goal) <= C6.WORK_REACH


## The order that brings the machine to its place; none when it stands there already. On another floor it takes the lift first; on the find's floor its way is laid at once.
static func _send(w: SimWorld, entrance: Dictionary, find: Dictionary, unit: Dictionary) -> void:
	var place := _place(w, entrance, find)
	Floor11._dequeue(entrance, int(unit.id))
	if _on_place(entrance, place, unit):
		unit.erase("uorder")
		U._track(w, entrance)
		return
	unit.uorder = {"type": "move", "floor_id": int(place.floor.id), "target": place.goal, "path": [],
		"phase": "lift" if Floor11.in_cabin(entrance, int(unit.id)) else "plan", "find13": int(find.id)}
	unit.erase(SimWorld.Network13.Trips13.PARK_WHY)
	unit.erase(SimWorld.Network13.Trips13.CABIN_WHY)
	if int(_stands_on(entrance, int(unit.id)).id) == int(place.floor.id) and String(unit.uorder.phase) == "plan":
		_lay(w, place, unit)
	U._track(w, entrance)


## Lays the way of a machine that stands on the find's floor, once an order (lane13): Floor11 alone would send it through the door aslant.
static func _lay(w: SimWorld, place: Dictionary, unit: Dictionary) -> void:
	unit.uorder.lane13 = true
	var path := _lane(w, place, unit, unit.ufp)
	if not path.is_empty():
		unit.uorder.path = path
		unit.uorder.phase = "final"


## The job at this find ends: its machine drives to its home floor (go_home), or stops where it is when it has none or no bay is free there.
## One at a portal's eye drives off in any case: it would shut the tunnel.
static func _halt(w: SimWorld, find: Dictionary) -> void:
	if find.job.is_empty():
		return
	var entrance: Dictionary = w.entities.get(int(find.bunker), {})
	var id := int(find.job.unit)
	find.job = {}
	var floor := _stands_on(entrance, id)
	if floor.is_empty():
		return
	var unit := Floor11.find_unit(entrance, id)
	var way: bool = unit.get("uorder", {}).has("find13")
	if way:
		Floor11._dequeue(entrance, id)
		unit.erase("uorder")
	if go_home(w, entrance, unit):
		return
	if home_floor(entrance, unit) >= 0:
		unit[HOME_WAIT] = true   # review R3-2: no bay is free there now, _tidy tries again
	if String(find.where) == "link" and not Floor11.in_cabin(entrance, id) and not unit.has("uorder"):
		var Trips13 = SimWorld.Network13.Trips13
		Trips13._park_order(int(floor.id), unit, Trips13._park_spot(entrance, floor, unit, w))
	U._track(w, entrance)


## The splitter, cask carrier or ejector truck `id` where it stands parked in this bunker, {} for anything else.
static func machine_here(entrance: Dictionary, id: int) -> Dictionary:
	var unit := Floor11.find_unit(entrance, id)
	return unit if not unit.is_empty() and C6.units().has(String(unit.def)) and not _stands_on(entrance, id).is_empty() and not Floor11.in_cabin(entrance, id) else {}


## network13_set_home for a machine: the floor it stands on becomes its home. A carrier's home is a bunker (home13); a machine works inside
## one, so it keeps the floor as well.
static func home_error(entrance: Dictionary, unit: Dictionary) -> String:
	var here := _stands_on(entrance, int(unit.id))
	if home_floor(entrance, unit) == int(here.id):
		return "This is already its home."
	if Floor11.vehicle_capacity(here) <= 0:   # go_home would never find it a bay there
		return "B%d has no parking bays: drive the machine to the floor that will be its home first." % (Floor11.floor_index(entrance, int(here.id)) + 1)
	return ""


static func set_home(entrance: Dictionary, unit: Dictionary) -> void:
	unit.home13 = int(entrance.id)
	unit.home13_floor = int(_stands_on(entrance, int(unit.id)).id)


## The home floor of a machine in this bunker, -1 without one.
static func home_floor(entrance: Dictionary, unit: Dictionary) -> int:
	return int(unit.get("home13_floor", -1)) if int(unit.get("home13", -1)) == int(entrance.id) else -1


## A machine whose work is over drives to a free bay on its home floor. False: it has none, or no bay is free there now.
static func go_home(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> bool:
	var home := U._floor(entrance, home_floor(entrance, unit))
	var here := _stands_on(entrance, int(unit.id))
	if home.is_empty() or here.is_empty() or unit.has("uorder") or Floor11.in_cabin(entrance, int(unit.id)) or not U.sector_operational(home) or home.has("raid"):
		return false
	if not is_same(home, here) and SimWorld.FullFloor13._free_bays(entrance, home) <= 0:
		return false
	var Trips13 = SimWorld.Network13.Trips13
	var spot: Vector2 = SimWorld.FullFloor13._move_spot(entrance, home, unit)
	if spot == Vector2.INF or not Trips13._spot_clear(home, unit, spot, w):
		return false
	var cmd := {"type": "understrike_order", "issuer": int(entrance.owner), "building_id": int(entrance.id), "floor_id": int(home.id), "order": "move",
		"bunker_unit_ids": [int(unit.id)], "target_x": spot.x, "target_y": spot.y}
	if Floor11.validate_command(w, cmd) != "":
		return false
	Floor11.apply_order(w, cmd)
	if unit.has("uorder"):
		unit.uorder[Trips13.PARK_KEY] = true
	return unit.has("uorder")


static func _pause(w: SimWorld, find: Dictionary, reason: String) -> void:
	if String(find.job.pause) == reason:
		return
	find.job.pause = reason
	if reason != "":
		w.emit("Find13Paused", _owners(int(find.job.owner), find).merged({"reason": reason}))


static func _end(w: SimWorld, find: Dictionary, reason: String) -> void:
	w.emit("Find13Paused", _owners(int(find.job.owner), find).merged({"reason": reason}))
	_halt(w, find)


## "" or why a machine on its place does not work now.
static func _work_pause(w: SimWorld, entrance: Dictionary, find: Dictionary, floor: Dictionary) -> String:
	if _secure(w, floor, int(find.link_id)) != "" or _secure(w, floor, -1) != "":
		return PAUSE_SECURE
	if not U.bunker_has_power(w, entrance):
		return "Paused: no power in %s." % SimWorld.Network13.bunker_name(w, int(entrance.id))
	return ""


## A machine on its way is looked at every tick, one at work every C6.WORK_STEP ticks.
static func _tick_job(w: SimWorld, find: Dictionary) -> void:
	var job: Dictionary = find.job
	if String(job.phase) == "work" and (w.tick + int(find.id)) % C6.WORK_STEP != 0:
		return
	var entrance: Dictionary = w.entities.get(int(find.bunker), {})
	var id := int(job.unit)
	var here := _stands_on(entrance, id)
	if here.is_empty() or int(entrance.owner) != int(job.owner):   # destroyed, up on the surface, or the bunker changed hands
		_end(w, find, LOST)
		return
	if String(find.where) == "link" and String(_link(w, int(find.link_id)).get("state", "")) != "open":
		_end(w, find, LINK_CUT)
		return
	var place := _place(w, entrance, find)
	if place.is_empty():
		_end(w, find, LOST)
		return
	var unit := Floor11.find_unit(entrance, id)
	var order: Dictionary = unit.get("uorder", {})
	if not order.is_empty() and not order.has("find13"):   # G13 itself moved it: off a floor in fit-out, to a repair bay
		_end(w, find, MOVED)
		return
	var on_floor := int(here.id) == int(place.floor.id) and not Floor11.in_cabin(entrance, id)
	if _on_place(entrance, place, unit):
		if String(job.phase) == "drive":
			job.phase = "work"
			return   # its first look at work comes on the find's own tick
		var why := _work_pause(w, entrance, find, place.floor)
		_pause(w, find, why)
		if why == "":
			job.left = int(job.left) - C6.WORK_STEP
			if int(job.left) <= 0:
				_cycle(w, entrance, find)
		return
	job.phase = "drive"
	if not order.is_empty():
		if on_floor and not order.has("lane13") and String(order.get("phase", "")) != "lift":   # off the lift
			_lay(w, place, unit)
		_pause(w, find, "")   # what holds it on its way stands in its own order (wait13)
		return
	if _secure(w, place.floor, -1) != "":   # it has no order: raiders drew it off, or its way was shut
		_pause(w, find, PAUSE_SECURE)
	elif (w.tick + int(find.id)) % C6.WORK_RETRY == 0:
		if _reaches(w, entrance, place, unit):
			_pause(w, find, "")
			_send(w, entrance, find, unit)
		else:
			_pause(w, find, PAUSE_WAY)


## A cycle is done: its goods leave the rock and are in the bunker in the same tick.
static func _cycle(w: SimWorld, entrance: Dictionary, find: Dictionary) -> void:
	var material := String(C6.KINDS[find.kind].material)
	var n := mini(int(C6.CYCLES[material][0]), int(find.left))
	find.left = int(find.left) - n
	if SimWorld.Refine13.KEYS.has(material):
		SimWorld.Refine13.add_raw(w, entrance, material, n)
	else:   # ore and rare metals are today's goods: no refining, and what Storage cannot take goes up to the surface
		w.credit(int(entrance.owner), {material: n}, "find13_" + material)
		Stock13.put(w, entrance, material, n)
	find.job.left = int(find.job.total)
	if int(find.left) == 0:
		find.state = "worked_out"
		w.emit("Find13WorkedOut", _owners(int(entrance.owner), find))
		_halt(w, find)


## The slice 6 machines of a bunker: [{id, def, name, floor_id, find_id (the find it works, -1: free)}], by id. For the pages.
static func machines(w: SimWorld, entrance: Dictionary) -> Array:
	var out: Array = []
	var jobs := {}
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in finds:
		if not finds[id].job.is_empty():
			jobs[int(finds[id].job.unit)] = int(id)
	for floor in entrance.get("understrike_floors", []):
		for v in floor.get("vehicles", []):
			if C6.units().has(String(v.def)):
				out.append({"id": int(v.id), "def": String(v.def), "name": String(C6.units()[v.def].name), "floor_id": int(floor.id), "find_id": int(jobs.get(int(v.id), -1))})
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## The page's row of the job at a find, {} when nobody works it: {unit, name, phase, percent and seconds of the cycle (-1 while it stands), pause}.
static func _job_row(entrance: Dictionary, find: Dictionary) -> Dictionary:
	if find.job.is_empty() or int(find.bunker) != int(entrance.id):
		return {}
	var job: Dictionary = find.job
	var unit := Floor11.find_unit(entrance, int(job.unit))
	var why := String(job.pause) if String(job.pause) != "" else String(unit.get("uorder", {}).get("wait13", ""))
	var runs := String(job.phase) == "work" and why == ""
	return {"unit": int(job.unit), "name": String(Content.unit(C6.machine_of(String(find.kind))).name), "phase": String(job.phase), "pause": why,
		"percent": (int(job.total) - int(job.left)) * 100 / int(job.total), "seconds": ceili(int(job.left) * SimWorld.DT) if runs else -1}


# ---------------------------------------------------------------- read functions (contract section 10): pure, nothing for a side that may not see
static func _bunker_for(w: SimWorld, fid: int, bunker_id: int) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	return entrance if on(w) and SimWorld.Network13.plays(w, fid) and int(entrance.get("owner", -1)) == fid else {}


## The finds this side knows at one of its bunkers, by id. Until identity 2: name, kind_name, material and finding are "".
## art: opaque picture key (C6.art_file), "" until the chamber stands open or the find is tentative. percent_left -1: nothing to mine.
static func page(w: SimWorld, fid: int, bunker_id: int) -> Array:
	var out: Array = []
	var entrance := _bunker_for(w, fid, bunker_id)
	if entrance.is_empty():
		return out
	var finds: Dictionary = w.sys_state[KEY].finds
	var fleet := machines(w, entrance)
	for id in _sorted(finds):
		var find := here(w, fid, entrance, int(id))
		if find.is_empty():
			continue
		var def: Dictionary = C6.KINDS[find.kind]
		var level := int(find.identity[fid])
		var known := level == 2
		var row := {"id": int(id), "kind_look": String(def.look), "art": String(def.art) if _seen(find) or level >= 1 else "", "where": String(find.where),
			"floor_id": int(find.floor_id), "link_id": int(find.link_id), "at": find.at, "identity": level, "identity_word": C6.IDENTITY_WORDS[level],
			"sample": String(find.sample[fid]), "sample_left": int(find.sample_left) if String(find.sample[fid]) == "taking" else 0,
			"state": String(find.state), "percent_left": int(find.left) * 100 / int(find.amount) if int(find.amount) > 0 else -1,
			"name": Script13.site_name(w, find) if known else "", "kind_name": String(def.name) if known else "",
			"material": String(C6.MATERIAL_WORDS.get(def.material, "")) if known else "", "finding": String(def.finding) if known else "",
			"script_seed": Script13.script_seed(w, find), "signs": Script13.signs(w, fid, find),
			"job": _job_row(entrance, find), "machine": String(Content.unit(C6.machine_of(String(find.kind))).get("name", "")) if known else "", "machines": [],
			"asks": int(find.ask.get("owner", -1)) == fid, "confirm": CONFIRM if C6.rare(String(find.kind)) else "", "orders": {}}
		var cmd := {"issuer": fid, "building_id": bunker_id, "find_id": int(id), "yes": true, "dig": true}
		for order in ["find13_sample", "find13_open", "find13_decide", "find13_stop"]:
			row.orders[order] = validate(w, cmd.merged({"type": order}), entrance)
		var free := ""   # find13_work as such: "" when one of the bunker's machines can take it, else the first reason
		for m in fleet if known else []:
			if String(m.def) == C6.machine_of(String(find.kind)):
				var why := validate(w, cmd.merged({"type": "find13_work", "vehicle_id": int(m.id)}), entrance)
				row.machines.append(m.merged({"order": why}))
				free = why if free == "" else free
		var can: bool = row.machines.any(func(m): return String(m.order) == "")
		row.orders.find13_work = "" if can else free if free != "" else validate(w, cmd.merged({"type": "find13_work"}), entrance)
		out.append(row)
	return out


static func _seen(find: Dictionary) -> bool:
	return String(find.state) in ["open", "worked_out"]


## The survey state of each floor and link end of one bunker: [{floor_id, link_id, state "none" | "running" | "done", left, total, why, order}].
static func survey_rows(w: SimWorld, fid: int, bunker_id: int) -> Array:
	var out: Array = []
	var entrance := _bunker_for(w, fid, bunker_id)
	if entrance.is_empty():
		return out
	var places: Array = (entrance.understrike_floors as Array).map(func(floor): return {"floor_id": int(floor.id), "link_id": -1})
	var links: Dictionary = w.sys_state.network13.links
	for id in _sorted(links):
		if SimWorld.Network13.Links13._end_here(w, links[id], entrance) >= 0 and String(links[id].state) == "open":
			places.append({"floor_id": -1, "link_id": int(id)})
	var st: Dictionary = w.sys_state[KEY]
	for row in places:
		var cmd: Dictionary = {"type": "find13_survey", "issuer": fid, "building_id": bunker_id}.merged(row)
		var key := _survey_key(cmd)
		var survey: Dictionary = st.surveys.get(key, {})
		var find := at_place(w, key)
		var done: bool = st.surveyed.get(key, {}).has(fid) or (not find.is_empty() and find.known.has(fid))
		out.append(row.merged({"state": "running" if not survey.is_empty() else "done" if done else "none", "left": int(survey.get("left", 0)),
			"total": int(survey.get("total", SimWorld.Lab13.survey_ticks(w, fid))), "why": _survey_pause(w, key, survey) if not survey.is_empty() else "",
			"order": _survey_error(w, cmd, entrance)}))
	return out


## The mark of this floor's find on the floor map: [{find_id, at (centre, floor tiles), identity, art ("" until tentative), state}].
static func marks(w: SimWorld, fid: int, floor_id: int) -> Array:
	var find := at_place(w, "f:%d" % floor_id) if on(w) else {}
	if find.is_empty() or not find.known.has(fid) or _bunker_for(w, fid, int(find.bunker)).is_empty():
		return []
	var rect := rect_of(find)
	var level := int(find.identity[fid])
	return [{"find_id": int(find.id), "at": Vector2(rect.position) + Vector2(rect.size) * 0.5, "identity": level,
		"art": String(C6.KINDS[find.kind].art) if level >= 1 else "", "state": String(find.state)}]


## The find's chamber on this floor, or {} while it is closed: {find_id, art ("" until it stands open), state, rect,
## job_phase ("" | "drive" | "work"), pause (why the machine stands), work_at (floor tiles, facing north; Vector2.INF until the find is supported)}.
static func chamber(w: SimWorld, fid: int, floor_id: int) -> Dictionary:
	var find := at_place(w, "f:%d" % floor_id) if on(w) else {}
	if find.is_empty() or String(find.state) == "closed" or not find.known.has(fid) or _bunker_for(w, fid, int(find.bunker)).is_empty():
		return {}
	return {"find_id": int(find.id), "art": String(C6.KINDS[find.kind].art) if String(find.state) != "digging" else "", "state": String(find.state),
		"rect": rect_of(find), "job_phase": String(find.job.get("phase", "")), "pause": String(find.job.get("pause", "")),
		"work_at": Vector2(find.at) + C6.work_point(String(find.kind)) if int(find.identity[fid]) == 2 and C6.machine_of(String(find.kind)) != "" else Vector2.INF}


## Signs on the surface above the finds a side knows: [{find_id, cell, art}]. On a link: its cell. Behind a floor: a cell near the entrance.
static func signs(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return out
	var finds: Dictionary = w.sys_state[KEY].finds
	for id in _sorted(finds):
		var find: Dictionary = finds[id]
		var entrance: Dictionary = w.entities.get(int(find.bunker), {})
		if not find.known.has(fid) or int(entrance.get("owner", -1)) != fid:
			continue
		var cell := Vector2i(-1, -1)
		if String(find.where) == "link":
			cell = Vector2i(_link(w, int(find.link_id)).get("route", [entrance.cell])[int(find.at)]) if not _link(w, int(find.link_id)).is_empty() else cell
		else:
			var rng := stream(w, "find_sign:" + Script13.place_key(w, find))
			var side: Vector2i = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)][rng.randi_range(0, 3)]
			cell = Vector2i(entrance.cell) + Vector2i(1, 1) + side * rng.randi_range(4, 6) + Vector2i(side.y, side.x) * rng.randi_range(-2, 2)
		if w.in_bounds(cell):
			out.append({"find_id": int(id), "cell": cell, "art": String(C6.KINDS[find.kind].art)})
	return out
