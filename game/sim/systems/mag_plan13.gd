extends RefCounted
## G13 slice 9 LOG-05b and c, pure rules of the maglev trains: how fast, through which switches, to which track, and with which cars. No state, no world, whole numbers.
## Lengths are milli-tiles, speeds milli-tiles a tick. The numbers come from content13_s9.gd as `n` {end 240, top 960, gain 12}: end = speed through the throats.

const BAY_USE := {"A1": ["vehicle", "vehicle", "supply", "bulk", "troop", "air"], "A2": ["vehicle", "vehicle", "supply", "bulk", "troop", "vehicle"]}   # as yard.json
const CAR_USE := {"mag_supply": "supply", "mag_fuel": "bulk", "mag_bulk": "bulk", "mag_vehicle": "vehicle", "mag_troop": "troop",
	"mag_wyvern": "air", "mag_basilisk": "air", "mag_furies": "air", "mag_air_ammo": "air"}
const CAR_ORDER := ["air", "troop", "bulk", "supply", "vehicle"]   # from the nose (east) to the west: the order of the bays
const SLOTS := 6
const RANKS := ["evacuation", "life", "people", "freight"]         # who goes first; "people": troops and vehicles


# ---------------------------------------------------------------- speed
## Milli-tiles a train at speed v still runs while it brakes to `target`, gaining nothing: v - gain, v - 2 gain ..., down to the target.
static func brake_way(v: int, target: int, n: Dictionary) -> int:
	var over := v - target
	if over <= 0:
		return 0
	var steps := (over + int(n.gain) - 1) / int(n.gain)            # ticks until it runs at the target speed
	return steps * v - int(n.gain) * steps * (steps + 1) / 2 + (steps * int(n.gain) - over)


## The speed of the next tick. `left`: way to the end of the link (target n.end) or to the berth (target 0). Never more than can still be braked away before the end,
## so a train never passes it. It comes out of a throat at n.end already. `held`: it brakes to a stand; an end that comes nearer than the normal braking way (a cut) stops it harder.
static func next_speed(v: int, left: int, held: bool, n: Dictionary, target := -1) -> int:
	if left <= 0:
		return 0
	var end: int = n.end if target < 0 else target
	var want := maxi(0, v - int(n.gain)) if held else mini(v + int(n.gain), int(n.top))
	if want <= 0:
		return 0
	if want <= end:
		return mini(want, left)
	if want + brake_way(want, end, n) > left:                      # the highest speed that still leaves the way to brake
		var lo := mini(end, left)
		var hi := want
		while lo < hi:
			var mid := (lo + hi + 1) >> 1
			if mid + brake_way(mid, end, n) <= left:
				lo = mid
			else:
				hi = mid - 1
		want = lo
	return mini(maxi(want, mini(1, left)), left)


## Ticks for a link of this length, throat to throat, with nobody in the way. For the choice of the quickest open way.
static func trip_ticks(length: int, n: Dictionary) -> int:
	var v: int = n.end
	var left := length
	var t := 0
	while left > 0:
		v = next_speed(v, left, false, n)
		left -= v
		t += 1
	return t


## Half of a train's power for each end of its link: [bunker with the lower id, the other]. An odd unit goes to the lower id.
static func power_halves(units: int) -> Array:
	return [units - units / 2, units / 2]


# ---------------------------------------------------------------- throat
## By which throat a link reaches the terminal: "W" or "E". Fixed when the track is laid. `equal`: ids of all links of this bunker whose other portal has the same x.
static func throat_side(our_x: int, other_x: int, link: int, equal: Array = []) -> String:
	if other_x != our_x:
		return "W" if other_x < our_x else "E"
	return "W" if equal.all(func(id): return int(id) >= link) else "E"


## The two switches for a berth: S1 "by" or "main", S2 "A1" or "A2" ("" = does not matter: a through train leaves it as it is). {} for a berth no train can run into.
static func switches(berth: String) -> Dictionary:
	match berth:
		"BY":
			return {"s1": "by", "s2": ""}
		"A1", "A2":
			return {"s1": "main", "s2": berth}
	return {}


## `now` {s1, s2} as they lie. Both switches throw side by side, so it takes `ticks` once, or nothing.
static func switch_wait(now: Dictionary, berth: String, ticks: int) -> int:
	var want := switches(berth)
	for key in ["s1", "s2"]:
		if String(want.get(key, "")) != "" and String(now.get(key, "")) != String(want[key]):
			return ticks
	return 0


static func switch_set(now: Dictionary, berth: String) -> Dictionary:   # how they lie afterwards
	var want := switches(berth)
	return {"s1": String(want.get("s1", now.get("s1", ""))), "s2": String(now.get("s2", "")) if String(want.get("s2", "")) == "" else String(want.s2)}


# ---------------------------------------------------------------- berths
## The track for a train with these cars, "" when it must wait before the switch. `berths` {"A1": -1 | train id, "A2", "BY", "H1", "H2"}. A berth the train already has
## (`train`) counts as free. H1 and H2 never take a train: single cars go there by table.
static func berth(cars: Array, through: bool, berths: Dictionary, train := -1) -> String:
	var order := ["A1", "A2"]
	if through:
		order = ["BY"]
	elif has_use(cars, "air"):
		order = ["A1"]                                             # only its bay 5 has the aircraft crane
	elif has_use(cars, "vehicle"):
		order = ["A2", "A1"]
	for b in order:
		var by := int(berths.get(b, -1))
		if by < 0 or by == train:
			return b
	return ""


static func has_use(cars: Array, use: String) -> bool:
	return cars.any(func(c): return String(CAR_USE.get(String(c), "")) == use)


## Waiting trains in the order in which they get a berth or a link: rank, then the lower id. rows [{id, rank}], rank one of RANKS. Returns ids.
static func queue(rows: Array) -> Array:
	var list := rows.map(func(r): return [_rank(String(r.rank)), int(r.id)])
	list.sort()
	return list.map(func(q): return q[1])


static func _rank(name: String) -> int:
	var i := RANKS.find(name)
	return RANKS.size() if i < 0 else i


# ---------------------------------------------------------------- make-up
## "" when these cars (without the nose) make a train, else "count", "type" or "air" (one aircraft car: there is one crane bay, and a train is never served twice there).
static func make_error(cars: Array, cars_max: int) -> String:
	if cars.is_empty() or cars.size() > cars_max:
		return "count"
	if cars.any(func(c): return typeof(c) != TYPE_STRING or not CAR_USE.has(c)):
		return "type"
	return "air" if cars.filter(func(c): return CAR_USE[c] == "air").size() > 1 else ""


## The cars from the nose backwards in the order of the bays. On A2 one of three vehicle cars goes to the front: bay 5 serves it there.
static func make_up(cars: Array, track: String) -> Array:
	var out: Array = []
	for use in CAR_ORDER:
		var same := cars.filter(func(c): return String(CAR_USE.get(String(c), "")) == use)
		same.sort()
		out.append_array(same)
	if track == "A2" and cars.filter(func(c): return String(CAR_USE.get(String(c), "")) == "vehicle").size() > 2:
		out.push_front(out.pop_back())
	return out


## Where the train must stand to have every car served: [{slot of the first car, serve [[car index, slot]]}]. A full train in the right order needs one stop.
static func stops(cars: Array, track: String) -> Array:
	var left := {}
	for i in cars.size():
		left[i] = true
	var out: Array = []
	while not left.is_empty():
		var best: Array = []
		var best_slot := -1
		for first in range(SLOTS + cars.size() - 2, -1, -1):
			var serve: Array = []
			for i in cars.size():
				var slot := first - i
				if left.has(i) and slot >= 0 and slot < SLOTS and BAY_USE[track][slot] == String(CAR_USE.get(String(cars[i]), "")):
					serve.append([i, slot])
			if serve.size() > best.size() or (serve.size() == best.size() and not serve.is_empty() and absi(first - SLOTS + 1) < absi(best_slot - SLOTS + 1)):
				best = serve
				best_slot = first
		if best.is_empty():
			break                                                  # an aircraft car on A2: no crane there
		for q in best:
			left.erase(q[0])
		out.append({"first": best_slot, "serve": best})
	return out


## The cars for a load, assembled per order. `load` {car type: units}, `room` {car type: units one car holds}. {cars, over {type: units that found no room}}.
## Types in the order of the bays; one car of each type before a second of any.
static func cars_for(load: Dictionary, room: Dictionary, cars_max: int) -> Dictionary:
	var over := {}
	var types: Array = []
	for use in CAR_ORDER:
		var same := load.keys().filter(func(t): return CAR_USE.get(t, "") == use and int(load[t]) > 0 and int(room.get(t, 0)) > 0)
		same.sort()
		types.append_array(same)
	for t in types:
		over[t] = int(load[t])
	var cars: Array = []
	var again := true
	while again and cars.size() < cars_max:
		again = false
		for t in types:
			if over[t] > 0 and cars.size() < cars_max and not (CAR_USE[t] == "air" and has_use(cars, "air")):
				cars.append(t)
				over[t] = maxi(0, over[t] - int(room[t]))
				again = true
	for t in types:
		if over[t] == 0:
			over.erase(t)
	return {"cars": cars, "over": over}


## How many of these vehicles one carrier takes from the front of the list. sizes [[length, width, height]] in millimetres,
## g {width, height, tray, deck}: a vehicle no longer than a tray leaves the other tray free; a longer one needs both; 0 = the first does not fit at all.
static func carrier_takes(sizes: Array, g: Dictionary) -> int:
	var n := 0
	for s in sizes:
		if int(s[1]) > int(g.width) or int(s[2]) > int(g.height) or int(s[0]) > int(g.deck):
			break
		if int(s[0]) > int(g.tray):
			return 1 if n == 0 else n
		n += 1
		if n == 2:
			break
	return n
