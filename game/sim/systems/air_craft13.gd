extends RefCounted
## G13 slice 5, the aircraft core (AIR-03 to AIR-09; board fact s5.aircraft): one record an aircraft, from its hangar bay up the tube, out, and home again.
## Every type uses it (content13/air/aircraft.json `types`); what a type does outside is its module's (air_attack13.gd: missions and weapons). Floors,
## orders and hooks: air_wing13.gd. sys_state.air_wing13.crafts {id: craft}; the id is the unit's own entity id for its whole life.
##   craft {id, type, owner, bunker, floor (floor id), unit {} (the unit's record while it is below; outside it is in w.entities), state, t (ticks left in it),
##     place (hangar place, 0 .. bays - 1 the hangar, then the lower store, then added hangar wings), to ("deck" | "bay" | "repair" of a tow), level (stowed | ready | alert), lock,
##     armed (its pack is in), go (launch when ready), asked (tick), mission {}, again {} (resume after service), turn ("" | service | repair | pit), way ("" | tube | pad),
##     book, lane, k (place in its deck's booking), n, am {pack part: rounds}, fuel (thousandths), setup, act, v, alt (decimetres), orbit, leg, why ...}
## States below: stowed, service (in its place), repair (in the repair bay), tow, deck (t: being armed, then spooling), launch (booked, up the tube), sink (booked, down it),
##   lift_up, lift_down (booked on the pad lift). Outside: out (flying: act rise | mission | home | land), pad (standing on the pad), field (landed).
## Nothing is lost or stuck for want of a way home (AIR-09): its own way, else the other, else standing on the pad, else another bunker's pad, else open
##   ground; it goes on by itself when a way opens. Only what flies in a tube when that tube is lost is lost with it.
## Integer ticks and fuel, floats snapped to the saved quantum, no random source, ascending ids.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const Bank13 = preload("res://sim/systems/air_bank13.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")
const Lift13 = preload("res://sim/systems/air_lift13.gd")
const Basilisk13 = preload("res://sim/systems/air_basilisk13.gd")
const Seraph13 = preload("res://sim/systems/air_seraph13.gd")

const KEY := "air_wing13"
const Q := 1.0 / 1024.0
const DT := 1.0 / 20.0
const ASIDE := 5.5   # tiles from its door within which an aircraft waits its turn (the ring of a hover is 3 tiles out, an orbit 4)
const AFTER := "Another aircraft goes in before it."
const COME_IN := 60   # ticks before its time that it leaves the ring for the door: three tiles at a hover
const BELOW := ["stowed", "service", "repair", "tow", "deck", "launch", "sink", "lift_up", "lift_down", "car"]   # car: slice 9, in a maglev car or on its way to one
const ALTS := {"air_high": 600, "air_mid": 300, "air_low": 100}   # decimetres it cruises at
const BUSY := ["down", "out", "up", "board", "jump"]   # legs near the ground: low fuel waits
const MODULES := {"attack": Attack13, "lift": Lift13, "hunt": Basilisk13, "medic": Seraph13}   # each: mission_error, begin, tick, guns, docked, page; the medic's stow, unstow and gone move the wounded aboard


# ---------------------------------------------------------------- records
static func state(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY] if w.sys_state.has(KEY) else {"crafts": {}, "floors": {}, "shots": []}


static func craft(w: SimWorld, id: int) -> Dictionary:
	return state(w).crafts.get(id, {})


static func kind(c: Dictionary) -> Dictionary:
	return C5._types[c.type]


static func module(c: Dictionary) -> GDScript:
	return MODULES[C5._types[c.type].module]


static func factory(w: SimWorld, c: Dictionary) -> Dictionary:
	return state(w).floors.get(int(c.floor), {})


static func below(c: Dictionary) -> bool:
	return not (c.unit as Dictionary).is_empty()


## The unit's record, wherever it is; {} when it is gone.
static func unit_of(w: SimWorld, c: Dictionary) -> Dictionary:
	return c.unit if below(c) else w.entities.get(int(c.id), {})


static func _emit(w: SimWorld, type: String, c: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(c.owner)], "id": int(c.id), "craft": String(c.type), "building_id": int(c.bunker), "floor_id": int(c.floor)}.merged(data, true))


## SimWorld.spawn_unit: an aircraft put into the world by itself (editor, scenario). Without a hangar it is nobody's ambulance, transport or gunship: it flies
## where it is sent and does nothing else. Medical, Transport and Wounds ask for `wing13`; its weapons are fired by its module only. `add` gives it a home.
static func plain(e: Dictionary) -> void:
	e.wing13 = {"type": "", "act": "", "alt": 0, "open": false, "cap": {}, "bank": 0, "sweep": 2}
	e.cd_ticks = 1 << 30   # its weapons are never ready: Combat does not fire them


## A new aircraft in a hangar place of floor `f`, serviced and armed.
static func add(w: SimWorld, f: Dictionary, type: String, place: int) -> Dictionary:
	var T := C5.craft(type)
	var id := w.spawn_unit(String(T.unit), int(f.owner), w.entities[int(f.bunker)].pos)
	var unit: Dictionary = w.entities[id]
	w.entities.erase(id)
	Transport._invalidate(w)
	var c := {"id": id, "type": type, "owner": int(f.owner), "bunker": int(f.bunker), "floor": int(f.id), "unit": unit, "state": "stowed", "t": 0, "place": place, "to": "", "level": "stowed", "lock": false,
		"armed": false, "go": false, "asked": 0, "mission": {}, "again": {}, "turn": "", "way": "", "book": -1, "lane": "", "k": 0, "n": 1, "am": {}, "fuel": int(T.fuel) * 1000, "setup": "", "act": "",
		"v": 0.0, "alt": 0, "orbit": false, "leg": "", "why": "", "wait": 0}
	for part in T.get("pack", {}):
		c.am[part] = int(T.pack[part].n)
	unit.air_landed = true
	unit.erase("cd_ticks")
	unit.wing13 = {"type": type, "act": "", "alt": 0, "open": false, "cap": {}, "bank": 0, "sweep": 2}
	if T.has("caps"):
		c.setup = "troops"
		unit.wing13.cap = (T.caps.troops as Dictionary).duplicate()
	state(w).crafts[id] = c
	return c


static func portal_pos(w: SimWorld, bunker: int) -> Vector2:
	var tube := AirTube13.tube_of(w, bunker)
	return w.entities.get(int(tube.get("portal", -1)), w.entities[bunker]).pos


## Where this aircraft leaves and enters the ground: the central portal, or its own.
static func door_pos(w: SimWorld, c: Dictionary) -> Vector2:
	return Basilisk13.door(w, int(c.floor), int(c.bunker)) if String(kind(c).lane) != AirTube13.CENTRAL else portal_pos(w, int(c.bunker))


static func floor_index(w: SimWorld, c: Dictionary) -> int:
	return Floor11.floor_index(w.entities[int(c.bunker)], int(c.floor))


## True while the aircraft's home floor stands and its side holds the bunker.
static func has_home(w: SimWorld, c: Dictionary) -> bool:
	return w.entities.has(int(c.bunker)) and int(w.entities[int(c.bunker)].owner) == int(c.owner) and state(w).floors.has(int(c.floor))


## Out of the ground into the world, under its old id.
static func emerge(w: SimWorld, c: Dictionary, pos: Vector2, landed: bool) -> void:
	var e: Dictionary = c.unit
	c.unit = {}
	e.pos = pos
	e.air_landed = landed
	e.order = {"type": "idle", "air13": true}
	e.target = -1
	e.moving = false
	e.path = []
	c.v = 0.0
	c.alt = 0
	if module(c).has_method("unstow"):
		module(c).unstow(w, c, e)
	Transport._reinsert(w, [e])
	w.cache.erase("transport")
	Transport._cache(w)   # its cargo is known at once: an aircraft shot down this very tick takes it along
	SimWorld.HotState.touch(w, int(c.id))


static func submerge(w: SimWorld, c: Dictionary) -> void:
	var e: Dictionary = w.entities[int(c.id)]
	if module(c).has_method("stow"):
		module(c).stow(w, c, e)
	Movement.stop_path(e)
	e.order = {"type": "idle"}
	e.target = -1
	e.air_landed = true
	e.erase("band13")
	w.entities.erase(int(c.id))
	c.unit = e
	c.v = 0.0
	Transport._invalidate(w)
	w.cache.erase("transport")


## The aircraft is destroyed, wherever it is, with all aboard.
static func lose(w: SimWorld, c: Dictionary, cause: String, killer := SimWorld.NEUTRAL) -> void:
	var e := unit_of(w, c)
	if below(c):
		e.pos = w.entities[int(c.bunker)].pos if w.entities.has(int(c.bunker)) else e.pos
		w.entities[int(c.id)] = e
		c.unit = {}
		w.destroy(int(c.id), cause, killer)
		Transport.on_carrier_destroyed(w, e, killer)
		Transport._invalidate(w)
	elif not e.is_empty():
		w.destroy(int(c.id), cause, killer)   # Transport.sweep takes its cargo at the end of the tick
	forget(w, c, cause)


static func forget(w: SimWorld, c: Dictionary, cause: String) -> void:
	_unbook(w, c)
	if module(c).has_method("gone"):
		module(c).gone(w, c)
	AirTube13.pad_free(w, int(c.get("stand", c.bunker)), int(c.id))
	leave_deck(w, c)
	var f := factory(w, c)
	if not f.is_empty():
		for part in ["cart", "repair"]:
			if int(f[part]) == int(c.id):
				f[part] = -1
	state(w).crafts.erase(int(c.id))
	_emit(w, "AirCraftLost", c, {"cause": cause, "state": String(c.state)})


static func leave_deck(w: SimWorld, c: Dictionary) -> void:
	var f := factory(w, c)
	if not f.is_empty() and (f.deck as Array).has(int(c.id)):
		f.deck[(f.deck as Array).find(int(c.id))] = -1


static func take_deck(f: Dictionary, id: int) -> bool:
	var deck: Array = f.deck
	if deck.has(id):
		return true
	if not deck.has(-1):
		return false
	deck[deck.find(-1)] = id
	return true


# ---------------------------------------------------------------- launch control
## "" when the aircraft's own tube serves its floor now.
static func tube_error(w: SimWorld, c: Dictionary) -> String:
	var lane := String(kind(c).lane)
	var index := floor_index(w, c)
	if lane == AirTube13.CENTRAL:
		return AirTube13.tube_error(w, int(c.bunker), index)
	var tube := AirTube13.tube_of(w, int(c.bunker))
	if not tube.get("lanes", {}).has(lane):
		return AirTube13.NO_TUBE
	if Basilisk13.door_error(w, int(c.floor)) != "":
		return Basilisk13.door_error(w, int(c.floor))
	return String(tube.shut.get(index, Plan.block(tube.lanes[lane], {"rel": Plan.launch(index)})))


## "" when the pad lift can carry it between the pad and its floor now.
static func lift_error(w: SimWorld, c: Dictionary) -> String:
	var err := AirTube13.lift_error(w, int(c.bunker))
	if err != "":
		return err
	var tube := AirTube13.tube_of(w, int(c.bunker))
	if int(tube.on) >= 0 and int(tube.on) != int(c.id):
		return "Another aircraft stands on the pad."
	return String(tube.shut.get(floor_index(w, c), ""))


static func _unbook(w: SimWorld, c: Dictionary) -> void:
	if String(c.state) == "out" and w.entities.has(int(c.id)):
		w.entities[int(c.id)].air_landed = false   # called away in the last second of its touchdown: it flies again
	if int(c.book) >= 0:
		var id := int(c.book)
		c.book = -1
		for other in state(w).crafts.values():
			if int(other.book) == id and other != c:
				return   # the other jet of this deck still uses it
		AirTube13.cancel(w, int(c.bunker), id)


static func _booking(w: SimWorld, c: Dictionary) -> Dictionary:
	return AirTube13.booking(w, int(c.bunker), int(c.book))


## Its bare row in the timetable: state, start, end, floor, why. In the tube nobody asks for more in every tick.
static func _row(w: SimWorld, c: Dictionary) -> Dictionary:
	return AirTube13.row_of(w, int(c.bunker), int(c.book))


## Everyone on the deck of floor `f` who shall go and is ready, in one booking: a Wyvern deck lets two go, one a floor behind the other.
static func launch_deck(w: SimWorld, f: Dictionary) -> void:
	if (f.deck as Array).max() < 0:
		return
	var group: Array = []
	for id in f.deck:
		var c := craft(w, id)
		if not c.is_empty() and c.state == "deck" and bool(c.go) and bool(c.armed) and int(c.t) == 0 and int(c.get("hold", 0)) == 0 and not c.has("leave"):
			group.append(c)
	if group.is_empty():
		return
	group.sort_custom(func(a, b): return a.id < b.id if a.asked == b.asked else a.asked < b.asked)
	var why := launch_error(w, group[0])
	if why != "":
		for c in group:
			c.why = why
		return
	var by_pad := String(group[0].way) == "pad" or tube_error(w, group[0]) != ""
	var T := kind(group[0])
	if by_pad or T.has("catapult"):
		group = [group[0]]   # one platform, one sled
	else:
		group = group.filter(func(c): return String(c.way) != "pad")
	var index := floor_index(w, group[0])
	var got: Dictionary
	var surge: int = 0 if by_pad else Bank13.rule("catapult" if T.has("catapult") else "launch") * group.size()   # the pad lift needs none
	why = "" if surge == 0 else Bank13.surge_error(w, int(f.bunker), surge)
	if why != "":
		for c in group:
			c.why = why
		return
	if by_pad:
		got = AirTube13.book(w, int(f.owner), int(f.bunker), "pad", Plan.pad_move(index), {"who": int(group[0].id), "floor": index, "up": true})
	else:
		var rel := Basilisk13.launch_rel(index) if T.has("catapult") else Plan.launch_n(index, group.size(), int(T.get("deck", -1)), int(T.get("climb", -1)))
		got = AirTube13.book(w, int(f.owner), int(f.bunker), "launch", rel,
			{"who": int(group[0].id), "floor": index, "lane": String(T.lane)})
	if surge > 0 and int(got.id) >= 0:
		Bank13.pay(w, int(f.bunker), surge)
	for k in group.size():
		var c: Dictionary = group[k]
		c.why = String(got.error)
		if int(got.id) < 0:
			continue
		c.book = int(got.id)
		c.k = k
		c.n = group.size()
		c.state = "lift_up" if by_pad else "launch"
		_emit(w, "AirLaunchBooked", c, {"booking": int(got.id), "start": int(got.start), "way": "pad" if by_pad else "tube"})


## Why it cannot leave now, or "": neither its tube nor, where it may use it, the pad lift is open.
static func launch_error(w: SimWorld, c: Dictionary) -> String:
	if SimWorld.Env12.storm(w):
		return "Grounded by the storm."
	var tube := tube_error(w, c)
	if String(c.way) == "pad":
		return lift_error(w, c)
	return "" if tube == "" or lift_error(w, c) == "" else tube


## Where it is between its floor and the top, in floors below ground (B1 = 0, the portal -1).
static func depth(w: SimWorld, c: Dictionary) -> float:
	if not below(c):
		return -1.0
	var b := _booking(w, c)
	if b.is_empty() or not w.entities.has(int(c.bunker)):
		return float(floor_index(w, c)) if w.entities.has(int(c.bunker)) else 0.0
	return minf(float(b.floor), float(b.depth) + 2.0 * int(c.k))   # the second jet of a deck: a whole floor between them


static func _tick_launch(w: SimWorld, c: Dictionary) -> void:
	var b := _row(w, c)
	if b.is_empty() or b.state == "wait" and String(b.why) != "":
		if b.is_empty() and bool(c.get("moved", false)):
			lose(w, c, "launch_tube_lost")
			return
		_unbook(w, c)
		c.book = -1
		c.state = "deck"   # not begun yet: it stays on its deck and asks again
		c.erase("moved")
		return
	if b.state == "wait":
		return
	c.moved = true
	if w.tick >= int(Plan.cross(b)[1]) - (int(c.n) - 1 - int(c.k)) * Plan.deck_gap(int(kind(c).get("climb", C5.ticks("climb")))):
		c.erase("moved")
		leave_deck(w, c)
		emerge(w, c, door_pos(w, c), false)
		_rise(w, c)


static func _tick_lift_up(w: SimWorld, c: Dictionary) -> void:
	var b := _row(w, c)
	if below(c):
		if b.is_empty() and bool(c.get("moved", false)):
			lose(w, c, "pad_lift_lost")
		elif b.is_empty() or b.state == "wait" and String(b.why) != "":
			_unbook(w, c)
			c.book = -1
			c.state = "deck"
		elif b.state != "wait":
			c.moved = true
			if w.tick >= int(b.end) - C5.ticks("pad_touch"):
				leave_deck(w, c)
				emerge(w, c, w.entities[int(AirTube13.tube_of(w, int(c.bunker)).pad)].pos, true)
		return
	if b.is_empty() or w.tick >= int(b.end):
		c.erase("moved")
		if String((c.mission as Dictionary).get("kind", "")) == "pad" and AirTube13.pad_take(w, int(c.bunker), int(c.id)):
			c.book = -1
			c.stand = int(c.bunker)
			c.state = "pad"   # it was only wanted on the pad
			c.go = false
			c.way = ""
			w.entities[int(c.id)].wing13.open = true
			_emit(w, "AirLanded", c, {"where": "pad", "pos": w.entities[int(c.id)].pos})
			return
		_rise(w, c)


## The jump from lift to flight: wings out, engines over, up to its height.
static func _rise(w: SimWorld, c: Dictionary) -> void:
	c.book = -1
	c.state = "out"
	c.act = "rise"
	c.t = int(kind(c).rise)
	c.go = false
	c.way = ""
	c.why = ""
	w.entities[int(c.id)].air_landed = false
	_emit(w, "AirLaunched", c)


# ---------------------------------------------------------------- below: tow, deck, service, repair
## Ticks one move of the cart takes between the deck and its hangar place.
static func tow_ticks(c: Dictionary, F: Dictionary) -> int:
	return int(F.tow) + (int(F.store_tow) if int(c.place) >= int(F.bays) and int(c.place) < int(F.bays) + int(F.store) else 0)


static func tow(w: SimWorld, c: Dictionary, to: String) -> void:
	var f := factory(w, c)
	c.state = "tow"
	c.to = to
	c.t = tow_ticks(c, C5.factory(String(f.type)))
	f.cart = int(c.id)


static func _tick_tow(w: SimWorld, c: Dictionary) -> void:
	var f := factory(w, c)
	if int(c.t) > 0:
		return
	f.cart = -1
	match String(c.to):
		"deck":
			c.state = "deck"
			c.armed = false
			c.t = int(kind(c).prep)
			_emit(w, "AirOnDeck", c)
		"repair":
			c.state = "repair"
			_emit(w, "AirRepairBegan", c)
		_:
			c.state = "stowed" if full(c) else "service"
			c.t = 0 if full(c) else int(kind(c).service)
	c.to = ""


## Fuel and every part of its pack are full.
static func full(c: Dictionary) -> bool:
	var T := kind(c)
	return int(c.fuel) >= int(T.fuel) * 1000 and T.get("pack", {}).keys().all(func(p): return int(c.am.get(p, 0)) >= int(T.pack[p].n))


## Pre-packed loads and the fuel arm: what is missing comes out of the bunker's stock, as much as there is. "" or what ran out.
static func fill(w: SimWorld, c: Dictionary) -> String:
	var T := kind(c)
	var entrance: Dictionary = w.entities[int(c.bunker)]
	var why := ""
	for p in T.get("pack", {}):
		var P: Dictionary = T.pack[p]
		var miss := int(P.n) - int(c.am.get(p, 0))
		if miss <= 0:
			continue
		var err: String = SimWorld.Network13.AirWing13.Stores13.draw(w, int(c.bunker), int(c.floor), (miss * int(P.ammo) + int(P.n) - 1) / int(P.n))
		if err == "":
			c.am[p] = int(P.n)
		else:
			why = err
	var miss_fuel := (int(T.fuel) * 1000 - int(c.fuel) + 999) / 1000
	if bool(T.get("electric", false)):
		if miss_fuel > 0:
			Bank13.pay(w, int(c.bunker), Bank13.rule("top_up") * miss_fuel / int(T.fuel))
		c.fuel = int(T.fuel) * 1000
	elif miss_fuel > 0:
		var piped := Bank13.draw_fuel(w, int(c.bunker), miss_fuel)
		c.fuel = mini(int(T.fuel) * 1000, int(c.fuel) + piped * 1000)
		miss_fuel -= piped
		var got := mini(miss_fuel, maxi(0, w._balance(w.factions[int(c.owner)], "fuel")))
		if w.factions[int(c.owner)].has("unlimited"):
			got = miss_fuel
		if got > 0 and SimWorld.Network13.Stock13.spend_at(w, entrance, {"fuel": got}, "air_service"):
			c.fuel = mini(int(T.fuel) * 1000, int(c.fuel) + got * 1000)
		if int(c.fuel) < int(T.fuel) * 500:
			why = "Not enough fuel in stock to fly."
	return why


static func can_fly(c: Dictionary) -> bool:
	var T := kind(c)
	return int(c.fuel) >= int(T.fuel) * 500 and (T.get("pack", {}).is_empty() or c.am.values().any(func(n): return int(n) > 0))


static func _tick_deck(w: SimWorld, c: Dictionary) -> void:
	if int(c.t) > 0 or c.has("leave") or bool(c.go) and bool(c.armed):
		return
	if not bool(c.armed):
		c.why = fill(w, c)
		if can_fly(c):
			c.armed = true
			c.t = 0 if String(c.level) == "alert" else int(kind(c).spool) if bool(c.go) else 0
			_emit(w, "AirReady", c)
		else:
			c.t = C5.wing_rule("field_retry")   # nothing to arm it with: it asks again
	elif String(c.level) == "alert":   # engines idle on the hydrant
		c.t = C5.wing_rule("alert_every")
		if bool(kind(c).get("electric", false)):
			Bank13.pay(w, int(c.bunker), Bank13.rule("alert"))
		elif not SimWorld.Network13.Stock13.spend_at(w, w.entities[int(c.bunker)], {"fuel": C5.wing_rule("alert_fuel")}, "air_alert"):
			c.level = "ready"


## On its floor again, by the deck or by the pad lift: engines-running pit stop, repair bay or hangar, chosen by itself (owner), or by the player's `turn`.
static func dock(w: SimWorld, c: Dictionary, by_pad: bool) -> void:
	c.book = -1
	c.act = ""
	c.erase("moved")
	c.erase("stand")
	module(c).docked(w, c)
	var e: Dictionary = c.unit
	var hurt := int(float(e.hp) * 100.0 / float(e.max_hp)) < C5.wing_rule("repair_below")
	var turn := String(c.turn)
	c.turn = ""
	_emit(w, "AirDocked", c, {"by_pad": by_pad, "hurt": hurt})
	if not (c.again as Dictionary).is_empty() and String(c.act) == "":
		c.mission = c.again
		c.again = {}
		c.go = true
		c.asked = w.tick
	if float(e.hp) < float(e.max_hp) and (turn == "repair" or hurt and turn != "pit"):
		c.repair = true
	c.state = "deck"
	c.armed = false
	if c.has("repair") or not bool(c.go) or turn == "service":
		c.leave = true   # off the deck as soon as the cart is free
		c.t = 0
	else:
		c.t = int(kind(c).pit)
	if by_pad:
		leave_deck(w, c)
		c.state = "stowed"   # it stands at the hangar door: the cart takes it from there
		c.erase("leave")


static func _tick_repair(w: SimWorld, c: Dictionary) -> void:
	var e: Dictionary = c.unit
	e.hp = minf(float(e.max_hp), float(e.hp) + 0.05 * C5.wing_rule("repair_hp"))
	if float(e.hp) < float(e.max_hp):
		return
	c.erase("repair")
	c.state = "stowed"
	factory(w, c).repair = -1
	_emit(w, "AirRepaired", c)


# ---------------------------------------------------------------- outside
static func dist(e: Dictionary, p: Vector2) -> float:
	return Vector2(e.pos).distance_to(p)


## One tick of flight toward `goal`. A jet banks round in a wide arc; what stands on its lift turns on the spot. `stop`: come to a hover there.
## True when it is there (`stop`), or has reached it in passing.
static func steer(w: SimWorld, c: Dictionary, e: Dictionary, goal: Vector2, stop: bool, speed := -1.0) -> bool:
	var T := kind(c)
	var to := goal - Vector2(e.pos)
	var d := to.length()
	var v := float(c.v)
	if stop and d <= maxf(0.3, v * DT) and v <= 1.6:
		e.pos = goal
		c.v = 0.0
		c.bank = 0
		return true
	var slow := v < float(T.slow)
	var turn := deg_to_rad(float(T.pivot if slow else T.turn))
	var facing := float(e.facing)
	var diff := wrapf(to.angle() - facing, -PI, PI)
	var step := clampf(diff, -turn * DT, turn * DT)
	var top := float(T.speed) if speed < 0.0 else speed
	if stop:
		top = minf(top, sqrt(2.0 * float(T.accel) * 0.8 * d) + 0.3)
	if absf(diff) > 0.35 and d < 2.2 * top / turn:
		top = minf(top, 1.2)   # inside its own turning circle: slow onto the lift and turn there
	v = move_toward(v, top, float(T.accel) * DT)
	facing = snappedf(wrapf(facing + step, -PI, PI), Q)
	e.facing = facing
	e.pos = clamp_in(w, Vector2(e.pos) + Vector2.from_angle(facing) * v * DT)
	c.v = snappedf(v, Q)
	c.bank = 0 if v < float(T.slow) or absf(step) < turn * DT * 0.9 else (35 if step > 0.0 else -35)
	return not stop and d <= maxf(0.6, v * DT)


static func clamp_in(w: SimWorld, p: Vector2) -> Vector2:
	return Vector2(snappedf(clampf(p.x, 0.5, float(w.map.w) - 0.51), Q), snappedf(clampf(p.y, 0.5, float(w.map.h) - 0.51), Q))


## Toward a facing on the spot; true when it looks there.
static func turn_to(c: Dictionary, e: Dictionary, a: float) -> bool:
	var step := deg_to_rad(float(kind(c).pivot)) * DT
	var diff := wrapf(a - float(e.facing), -PI, PI)
	e.facing = snappedf(wrapf(float(e.facing) + clampf(diff, -step, step), -PI, PI), Q)
	return absf(diff) <= step + 0.01


## Keeps station at a point (owner): a hover saves power, an orbit only while enemy anti-air reaches it.
static func hold(w: SimWorld, c: Dictionary, e: Dictionary, at: Vector2) -> void:
	if w.tick % 20 == 7:   # all of them in the same tick: aa_covers goes through every unit once a tick and side
		c.orbit = dist(e, at) < 12.0 and SimWorld.Network13.AirWing13.aa_covers(w, int(c.owner), Vector2(e.pos))
	if not bool(c.orbit):
		if dist(e, at) >= 12.0:
			steer(w, c, e, at, true)
			return
		if not c.has("station") or c.station[0] != at or w.tick - int(c.station[1]) > 20:
			c.station = [at, w.tick, hover_place(w, c, at)]
		c.station[1] = w.tick
		steer(w, c, e, c.station[2], true)
		return
	var r := 4.0 if String(kind(c).body) == "jet" else 2.5
	var a := (Vector2(e.pos) - at).angle() + 0.6
	steer(w, c, e, clamp_in(w, at + Vector2.from_angle(a) * r), false, maxf(float(kind(c).slow) + 1.0, float(kind(c).speed) * 0.5))


## Its place on a station: who holds the same point hangs round it in rings, the first free place from the middle, and keeps it. All on one point, Movement pushes them apart, they pull back in, and none
## ever comes to rest. The air over the doors of its bunker stays free: somebody hanging there would keep out everybody who comes home.
static func hover_place(w: SimWorld, c: Dictionary, at: Vector2) -> Vector2:
	var taken := _doors(w, c)
	for o in state(w).crafts.values():
		if o.id != c.id and o.owner == c.owner and o.has("station") and o.station[0] == at and w.tick - int(o.station[1]) <= 20 and not below(o):
			taken.append(o.station[2])
	var gap := C5.wing_rule("station_gap")
	for n in 100:
		var p := at
		var ring := 0
		var i := n
		while i > 0:   # ring 1 has six places, ring 2 twelve ...
			ring += 1
			if i <= 6 * ring:
				p = at + Vector2.from_angle(TAU * float(i) / float(6 * ring)) * float(ring * gap)
				break
			i -= 6 * ring
		p = clamp_in(w, p)
		if not taken.any(func(q): return p.distance_to(q) < float(gap) / 2.0):
			return p
	return at


## The portals and the pad of its bunker.
static func _doors(w: SimWorld, c: Dictionary) -> Array:
	var tube := AirTube13.tube_of(w, int(c.bunker))
	var ids: Array = [int(tube.get("portal", -1)), int(tube.get("pad", -1))]
	for ways in [w.sys_state[Basilisk13.KEY].ramps, w.sys_state[Basilisk13.KEY].cradles]:
		for r in ways.values():
			if int(r.bunker) == int(c.bunker):
				ids.append(int(r.portal))
	return ids.filter(func(id): return w.entities.has(id)).map(func(id): return w.entities[id].pos)


## Climbs or sinks by at most 3 decimetres a tick; true at that height.
static func climb(c: Dictionary, alt: int, step := 6) -> bool:
	c.alt = mini(alt, int(c.alt) + step) if int(c.alt) < alt else maxi(alt, int(c.alt) - step)
	return int(c.alt) == alt


static func cruise_alt(c: Dictionary) -> int:
	return ALTS[kind(c).band]


## Fuel it needs to fly home from here, in thousandths, with its reserve.
static func bingo(w: SimWorld, c: Dictionary, e: Dictionary) -> int:
	var T := kind(c)
	var at := door_pos(w, c) if w.entities.has(int(c.bunker)) else Vector2(e.pos)
	return int(dist(e, at) / float(T.speed) * 20.0 * 1.3) * int(T.burn) + int(T.reserve) * 1000


static func _tick_out(w: SimWorld, c: Dictionary) -> void:
	var id := int(c.id)
	var e: Dictionary = w.entities[id]
	var T := kind(c)
	c.fuel = maxi(0, int(c.fuel) - int(T.hover_burn if float(c.v) < float(T.slow) else T.burn))
	if not bool(e.order.get("air13", false)):
		_orders(w, c, e)
	if (w.tick + id) % 10 == 0 and c.act == "mission" and not BUSY.has(c.leg) and int(c.fuel) <= bingo(w, c, e):
		send_home(w, c, true)
		_emit(w, "AirLowFuel", c)
	match String(c.act):
		"rise":
			c.t = int(c.t) - 1
			climb(c, cruise_alt(c), maxi(1, cruise_alt(c) / int(T.rise)))
			if T.has("catapult"):
				Basilisk13.shot_out(w, c, e)
			if int(c.t) <= 0:
				c.act = "mission" if not (c.mission as Dictionary).is_empty() else "home"
				if c.act == "mission":
					module(c).begin(w, c, e)
		"mission":
			module(c).tick(w, c, e)
		"home":
			_tick_home(w, c, e)
		"land":
			_tick_land(w, c, e)
	if c.state != "out" or not w.entities.has(id):
		return
	if int(c.fuel) == 0 and c.act != "land":
		if not _set_down(w, c, e):
			lose(w, c, "crashed")
			return
	_show(c, e)


## A plain move, attack or stop order given to it as to any unit becomes its own mission (as Air does with a parked jet).
static func _orders(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var o: Dictionary = e.order
	if bool(o.get("air13", false)):
		return
	var m := {}
	match String(o.get("type", "idle")):
		"attack":
			m = module(c).attack_order(w, c, int(o.get("target_id", -1)))
		"move", "attack_move":
			var at: Vector2 = o.get("target", e.path[-1] if not (e.path as Array).is_empty() else e.pos)
			m = {"kind": "patrol" if o.type == "attack_move" and (kind(c).missions as Array).has("patrol") else "move", "target": at}
		"idle", "hold":
			if String(c.act) in ["mission", "home"] and String(c.state) != "pad":
				m = {"kind": "move", "target": Vector2(e.pos)}
	Movement.stop_path(e)
	e.order = {"type": "idle", "air13": true}
	e.target = -1
	if not m.is_empty() and String(c.act) != "rise":
		start_mission(w, c, m)
	elif not m.is_empty():
		c.mission = m


## Outside: a new mission now, from the air, the pad or open ground.
static func start_mission(w: SimWorld, c: Dictionary, m: Dictionary) -> void:
	c.mission = m
	c.again = {}
	c.leg = ""
	c.erase("rest")
	if String(c.state) != "out":
		take_off(w, c)
	elif String(c.act) != "rise":
		_unbook(w, c)
		leave_deck(w, c)
		c.act = "mission"
		module(c).begin(w, c, w.entities[int(c.id)])


static func take_off(w: SimWorld, c: Dictionary) -> void:
	AirTube13.pad_free(w, int(c.get("stand", c.bunker)), int(c.id))
	c.erase("stand")
	w.entities[int(c.id)].wing13.open = false
	_rise(w, c)


static func send_home(w: SimWorld, c: Dictionary, resume := false) -> void:
	c.again = c.mission if resume and module(c).unfinished(w, c) else {}
	c.mission = {}
	c.leg = ""
	c.erase("rest")
	c.wait = 0
	if String(c.state) in ["pad", "field"]:
		take_off(w, c)
	elif String(c.act) != "rise":
		c.act = "home"


# ---------------------------------------------------------------- coming home (AIR-09)
## The way home that is open now: {way "tube" | "lift" | "stand" | "", bunker, at, why}. Its default first, then the other, then any pad to stand on.
static func way_home(w: SimWorld, c: Dictionary) -> Dictionary:
	var why := "Its hangar is lost: it looks for another."
	if has_home(w, c):
		var home := int(c.bunker)
		var order: Array = ["tube", "lift"] if String(c.way) == "tube" or String(c.way) == "" and String(kind(c).home) == "tube" else ["lift", "tube"]
		for way in order:
			var err := lift_error(w, c) if way == "lift" else tube_error(w, c)
			if err == "" and way == "tube":
				var f := factory(w, c)
				if not (f.deck as Array).has(-1) and not (f.deck as Array).has(int(c.id)):
					err = "Its launch deck is taken."
			if err == "":
				return {"way": way, "bunker": home, "at": door_pos(w, c) if way == "tube" else pad_pos(w, home), "why": ""}
			why = err
	var best := {"way": "", "bunker": -1, "at": Vector2.ZERO, "why": why}
	var near := INF
	for id in AirTube13._sorted(w.sys_state[AirTube13.KEY].tubes):
		var tube: Dictionary = AirTube13.tube_of(w, id)
		if int(tube.owner) != int(c.owner) or AirTube13.pad_error(w, id) != "" or int(tube.on) >= 0 and int(tube.on) != int(c.id) or not (tube.lanes[AirTube13.PAD_LANE].rows as Dictionary).is_empty():
			continue
		var d := -1.0 if id == int(c.bunker) else dist(w.entities[int(c.id)], pad_pos(w, id))
		if d < near:
			near = d
			best = {"way": "stand", "bunker": id, "at": pad_pos(w, id), "why": why}
	return best


static func pad_pos(w: SimWorld, bunker: int) -> Vector2:
	return w.entities[int(AirTube13.tube_of(w, bunker).pad)].pos


static func _tick_home(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	if int(c.book) >= 0:
		_tick_arrival(w, c, e)
		return
	if not has_home(w, c) and w.tick % 20 == 0:
		SimWorld.Network13.AirWing13.find_home(w, c)
	if (w.tick + int(c.id)) % 10 == 0 or not c.has("aim"):
		var way := way_home(w, c)
		c.aim = way
		c.why = String(way.why)
	var aim: Dictionary = c.aim
	if String(aim.way) == "":
		_no_way(w, c, e)
		return
	climb(c, cruise_alt(c))
	var behind := dist(e, aim.at) <= ASIDE and _behind(w, c, aim.at)
	if behind:
		hold(w, c, e, aim.at)
		if String(c.why) == "":
			c.why = AFTER
	if not behind and not steer(w, c, e, aim.at, true) or (w.tick + int(c.id)) % 10 != 0 or behind and String(aim.way) == "stand":
		return
	c.wait = int(c.wait) + 10
	match String(aim.way):
		"tube":
			_ask_tube(w, c)
		"lift":
			_ask_lift(w, c)
		"stand":
			if AirTube13.pad_take(w, int(aim.bunker), int(c.id)):
				c.stand = int(aim.bunker)
				c.why = ""
				_begin_land(c, "pad")


## Another one of its side is before it at this door: booked for an earlier time, or longer overhead. It waits in the ring round the door (hold): two on one point
## push each other off it for ever, and neither would ever be there.
static func _behind(w: SimWorld, c: Dictionary, at: Vector2) -> bool:
	var mine := _turn(w, c)
	for o in state(w).crafts.values():
		if int(o.id) != int(c.id) and int(o.owner) == int(c.owner) and o.state == "out" and o.act == "home" and w.entities.has(int(o.id)) and o.has("aim") and o.aim.at == at \
				and dist(w.entities[int(o.id)], at) <= ASIDE and _turn(w, o) < mine:
			return true
	return false


## The order in which those over one door go in: [no booking yet, start, less time overhead, id].
static func _turn(w: SimWorld, c: Dictionary) -> Array:
	var row := _row(w, c) if int(c.book) >= 0 else {}
	var start := int(row.get("start", -1))
	return [int(row.is_empty()), start if start >= 0 else 1 << 30, -int(c.wait), int(c.id)]


static func _ask_tube(w: SimWorld, c: Dictionary) -> void:
	var f := factory(w, c)
	if not take_deck(f, int(c.id)):
		return
	var T := kind(c)
	var index := floor_index(w, c)
	var opts := {"who": int(c.id), "floor": index, "lane": String(T.lane), "gap": int(c.wait) < C5.wing_rule("gap_wait")}   # after half a minute overhead it takes its turn among the launches
	var got: Dictionary = AirTube13.book(w, int(c.owner), int(c.bunker), "return", Basilisk13.return_rel(index) if T.has("catapult") else Plan.descend(index, int(T.get("deck", -1)), int(T.get("sink", -1))), opts)
	if int(got.id) >= 0 and String(got.error) == "":
		c.book = int(got.id)
		c.why = ""
		return
	c.why = String(got.error)
	if int(got.id) >= 0:
		c.book = int(got.id)
		_unbook(w, c)
	leave_deck(w, c)
	if lift_error(w, c) == "" and String(c.way) != "tube":
		c.aim = {"way": "lift", "bunker": int(c.bunker), "at": pad_pos(w, int(c.bunker)), "why": c.why}   # a launch is booked: the pad (owner's fall-back)
		c.way = "pad"


static func _ask_lift(w: SimWorld, c: Dictionary) -> void:
	var index := floor_index(w, c)
	var got: Dictionary = AirTube13.book(w, int(c.owner), int(c.bunker), "pad", Plan.pad_move(index), {"who": int(c.id), "floor": index})
	c.why = String(got.error)
	if int(got.id) >= 0:
		c.book = int(got.id)


## Overhead with a booking: straight down when its time comes (owner, 4A).
static func _tick_arrival(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var b := _row(w, c)
	var pad: bool = b.get("kind", "") == "pad"
	if b.is_empty() or b.state == "wait" and (String(b.why) != "" or pad and int(b.start) - w.tick > C5.wing_rule("gap_wait")):
		_unbook(w, c)
		c.book = -1
		leave_deck(w, c)
		c.way = ""
		c.erase("aim")   # its way shut before it went in: choose again
		e.air_landed = false
		return
	var from := int(b.start) if pad else int(Plan.cross(b)[0])
	var at := pad_pos(w, int(c.bunker)) if pad else door_pos(w, c)
	if from - w.tick > COME_IN and _behind(w, c, at):
		hold(w, c, e, at)
	else:
		steer(w, c, e, at, true)
	climb(c, 0 if w.tick >= from - 20 and b.state != "wait" else 150, 8)
	if b.state == "wait" or w.tick < from:
		return
	e.pos = at
	c.v = 0.0
	if pad and w.tick < from + C5.ticks("pad_touch"):
		if w.tick >= from + C5.ticks("pad_touch") / 2:
			e.air_landed = true
			c.alt = 0
		return
	submerge(w, c)
	c.state = "lift_down" if pad else "sink"


static func _tick_sink(w: SimWorld, c: Dictionary) -> void:
	var b := _row(w, c)
	if b.is_empty():
		lose(w, c, "launch_tube_lost" if c.state == "sink" else "pad_lift_lost")
		return
	var ride := C5.ticks("pad_floor") * (int(b.floor) + 1)
	if w.tick >= int(b.end) - (ride if c.state == "lift_down" else 0):
		c.way = ""
		c.erase("aim")
		dock(w, c, c.state == "lift_down")


## No way in and no pad anywhere: it hovers over its base, and sets down on open ground near it before its fuel is gone.
static func _no_way(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var at := door_pos(w, c) if w.entities.has(int(c.bunker)) else SimWorld.Network13.AirWing13.rally(w, int(c.owner), Vector2(e.pos))
	climb(c, cruise_alt(c))
	if dist(e, at) > 6.0:
		steer(w, c, e, at, true)
		return
	hold(w, c, e, at)
	c.wait = int(c.wait) + 1
	if (w.tick + int(c.id)) % 10 == 0 and (int(c.fuel) < int(kind(c).reserve) * 1000 or int(c.wait) > C5.wing_rule("gap_wait")):
		_set_down(w, c, e)


static func _set_down(w: SimWorld, c: Dictionary, e: Dictionary) -> bool:
	var spot := landing_spot(w, c, w.cell_of(e.pos), 8)
	if spot.x < 0:
		spot = landing_spot(w, c, w.cell_of(e.pos), 24, false)   # its fuel is going: uneven ground is better than none
	if spot.x < 0 or int(c.fuel) == 0 and Vector2(spot).distance_to(e.pos) > 8.0:
		return false
	c.spot = Vector2(spot)
	_begin_land(c, "field")
	return true


static func _begin_land(c: Dictionary, what: String) -> void:
	c.act = "land"
	c.leg = what
	c.t = 60


## The open cell nearest to `near` on which it fits, or (-1, -1); level under the whole aircraft (owner's design, point 6: clear and flat).
static func landing_spot(w: SimWorld, c: Dictionary, near: Vector2i, reach: int, level := true) -> Vector2i:
	var def := {"lz_size": int(Content.unit(String(kind(c).unit)).get("lz_size", 3))}
	for r in reach + 1:
		for cell in SimWorld.Construction.ring_cells(near, 1, r) if r > 0 else [near]:
			if SimWorld.Air.landing_ok(w, cell, def, int(c.id)) and (not level or _level(w, c, cell)) and not _someone_at(w, c, cell):
				return cell
	return Vector2i(-1, -1)


## One height and no slope from nose to tail, whichever way it stands.
static func _level(w: SimWorld, c: Dictionary, cell: Vector2i) -> bool:
	if not w.map.has("height"):
		return true
	var half := float(kind(c).get("length", Content.unit(String(kind(c).unit)).get("lz_size", 3))) / 2.0
	var r := floori(half + 0.5)
	var high := SimWorld.Elevation.height_at(w, cell)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var at := cell + Vector2i(dx, dy)
			if SimWorld.Elevation.height_at(w, at) != high or SimWorld.Elevation.ramp_at(w, at):
				return false
	return true


static func _someone_at(w: SimWorld, c: Dictionary, cell: Vector2i) -> bool:
	for id in state(w).crafts:
		var other: Dictionary = state(w).crafts[id]
		if id != int(c.id) and (other.state == "field" and w.entities.has(id) and dist(w.entities[id], Vector2(cell)) < 6.0 or other.has("spot") and Vector2(other.spot).distance_to(Vector2(cell)) < 6.0):
			return true
	return false


static func _tick_land(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var on_pad: bool = c.leg == "pad"
	if on_pad and AirTube13.pad_error(w, int(c.stand)) != "":
		AirTube13.pad_free(w, int(c.stand), int(c.id))
		c.erase("stand")
		c.act = "home"
		return
	var at: Vector2 = pad_pos(w, int(c.stand)) if on_pad else Vector2(c.spot) + Vector2(0.5, 0.5)
	if not steer(w, c, e, at, true):
		return
	c.t = int(c.t) - 1
	climb(c, 0, maxi(1, int(c.alt) / maxi(1, int(c.t))))
	if int(c.t) > 0:
		return
	c.alt = 0
	c.state = "pad" if on_pad else "field"
	c.act = ""
	c.erase("spot")
	c.erase("aim")
	c.t = C5.wing_rule("field_retry")
	e.air_landed = true
	e.wing13.open = module(c).opens(c)
	_show(c, e)
	_emit(w, "AirLanded", c, {"where": String(c.state), "pos": e.pos})


## On the ground it is brought twice its reserve, out of the side's fuel as far as there is any: an empty tank must never keep it from getting home.
static func _ground_fuel(w: SimWorld, c: Dictionary) -> void:
	var T := kind(c)
	var miss := (2 * int(T.reserve) * 1000 - int(c.fuel) + 999) / 1000
	if miss <= 0:
		return
	if not bool(T.get("electric", false)):
		var got := mini(miss, maxi(0, w._balance(w.factions[int(c.owner)], "fuel")))
		if got > 0:
			w.spend(int(c.owner), {"fuel": got}, "air_service")
	c.fuel = int(c.fuel) + miss * 1000


## Standing on a pad or in the field: it goes home by itself when a way opens (unless the player had it land there), and leaves a pad that breaks up.
static func _tick_ground(w: SimWorld, c: Dictionary) -> void:
	var e: Dictionary = w.entities[int(c.id)]
	if String(c.state) == "pad" and not w.entities.has(int(AirTube13.tube_of(w, int(c.stand)).get("pad", -1))):
		take_off(w, c)
		return
	_orders(w, c, e)
	if String(c.state) == "out" or int(c.t) > 0:
		return
	c.t = C5.wing_rule("field_retry")
	_ground_fuel(w, c)
	if not has_home(w, c):
		SimWorld.Network13.AirWing13.find_home(w, c)
	if String((c.mission as Dictionary).get("kind", "")) in ["land", "pad"]:
		return
	c.way = ""
	var home := has_home(w, c)
	if home and String(c.state) == "pad" and int(c.stand) == int(c.bunker) and lift_error(w, c) == "":
		AirTube13.pad_free(w, int(c.bunker), int(c.id))
		c.erase("stand")
		c.state = "out"
		c.act = "home"
		c.aim = way_home(w, c)
		_ask_lift(w, c)   # it stands where the lift comes up: straight down
	elif home and tube_error(w, c) == "" and (factory(w, c).deck as Array).has(-1) or home and lift_error(w, c) == "":
		take_off(w, c)


## What the views and target rules read on the unit itself.
static func _show(c: Dictionary, e: Dictionary) -> void:
	if bool(e.air_landed):
		e.erase("band13")
	else:
		e.band13 = "air_low" if int(c.alt) < 150 else "air_mid" if int(c.alt) < 450 else "air_high"
	var act := String(c.act)
	var show: Dictionary = e.wing13
	show.act = act if act != "mission" else String(c.leg)
	show.alt = int(c.alt)
	show.bank = int(c.bank) if c.has("bank") else 0
	show.sweep = 1 if float(c.v) > float(kind(c).speed) + 0.5 else 0
	e.moving = false
	e.cd_ticks = 5   # its module fires its weapons, never Combat
	e.cooldown = 0.25


# ---------------------------------------------------------------- tick
## At rest in its place over its station, with nobody to shoot at: from here on only its fuel runs (c.rest a tick), until it looks round again.
static func _settled(c: Dictionary, e: Dictionary) -> bool:
	return c.leg == "hold" and c.state == "out" and c.act == "mission" and c.v == 0.0 and not bool(c.orbit) and (c.mission.kind == "move" or c.mission.kind == "patrol") and int(c.alt) == cruise_alt(c) \
			and not c.has("salvo") and not (c.has("list") and not (c.list as Array).is_empty()) and c.has("station") and dist(e, c.station[2]) < 0.6 and int(c.fuel) > 0


## It looks round when its module does: every tenth tick, a Basilisk every fifth while anything enemy flies. Anti-air that reaches it (asked with all the others, as
## in hold) and an order wake it at once.
static func _on_station(w: SimWorld, c: Dictionary, e: Dictionary) -> bool:
	if not c.has("rest") or c.leg != "hold" or c.act != "mission" or c.has("salvo") or not e.order.has("air13"):
		return false
	var now := w.tick
	if now % 20 == 7 and SimWorld.Network13.AirWing13.aa_covers(w, int(c.owner), Vector2(e.pos)):
		return false
	var n := (now + int(c.id)) % 10
	if n == 0 or n == 5 and c.type == "basilisk" and not Basilisk13.quiet(w, int(c.owner)):
		return false
	var fuel := maxi(0, int(c.fuel) - int(c.rest))
	c.fuel = fuel
	e.cd_ticks = 5
	e.cooldown = 0.25
	return fuel > 0


static func tick_one(w: SimWorld, c: Dictionary, work: bool) -> void:
	if (c.unit as Dictionary).is_empty():   # below(c)
		var id := int(c.id)
		if not w.entities.has(id):
			forget(w, c, "shot_down")
			return
		var e: Dictionary = w.entities[id]
		if _on_station(w, c, e):
			return
		SimWorld.HotState.touch(w, id)
		if c.state == "lift_up":
			_tick_lift_up(w, c)
			return
		if c.state == "out":
			_tick_out(w, c)
		else:
			c.t = int(c.t) - 1
			_tick_ground(w, c)
			if w.entities.has(id) and c.state != "out" and not below(c):
				_show(c, w.entities[id])
		if w.entities.has(id) and not below(c):
			e = w.entities[id]
			module(c).guns(w, c, e)
			if _settled(c, e):
				c.rest = int(kind(c).hover_burn)
			else:
				c.erase("rest")
		return
	if c.state == "stowed" and int(c.t) == 0 and int(c.get("hold", 0)) == 0:
		return   # most of those below
	match String(c.state):
		"launch":
			_tick_launch(w, c)
			return
		"lift_up":
			_tick_lift_up(w, c)
			return
		"sink", "lift_down":
			_tick_sink(w, c)
			return
	if not work or not has_home(w, c):
		return   # held by raiders, or by another side: everything stands still; without power, half pace
	if int(c.t) > 0:
		c.t = int(c.t) - 1
	if int(c.get("hold", 0)) > 0:
		c.hold = int(c.hold) - 1   # troops climbing in, or its cabin being changed over
	match String(c.state):
		"tow":
			_tick_tow(w, c)
		"deck":
			_tick_deck(w, c)
		"repair":
			_tick_repair(w, c)
		"service":
			if int(c.t) <= 0:
				c.why = fill(w, c)
				c.state = "stowed"
