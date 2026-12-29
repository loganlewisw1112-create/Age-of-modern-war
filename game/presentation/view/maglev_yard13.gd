extends RefCounted
## G13 slice 9 (job V2), what moves in the maglev terminal: trains, cars, tables, cranes, lifts, vehicles, soldiers and the substation. The picture is the state: read() copies what
## the simulation says while the world is at rest, step() moves the shown places on towards it once a frame, movers() names the approved pictures of it for maglev_floor13, and
## items() are the units and the substation, sorted with everything else that stands there. Nothing is written back, and nothing runs that has no cause in the simulation.
##
## A train is `x` metres from its stand, on its track, to the west or the east: in the hall, through the throat and on in the link at one scale (4 m a tile), so it never jumps between
## the link and its berth. The simulation gives its throats no length (contract G10): a train that may not run in yet therefore stands before the first switch of the picture and
## catches up when it may, one that comes over a short line runs in from there too, and one that has left runs on until it is out of the picture. The approved art has no picture of the east throat: there a train goes into the hall's east wall and is gone.
## The nose of a train points to the hall's east end in every terminal, as the bays are ordered.
##
## Phases: every film runs from the start of its own work (a bay's job, a table's way, a craft's phase), counted in ticks of the simulation; opening the view starts nothing anew.

const C9 = preload("res://sim/systems/content13_s9.gd")
const Plan = preload("res://sim/systems/yard_plan13.gd")
const MagArt13 = preload("res://presentation/art/mag_art13.gd")
const GridArt13 = preload("res://presentation/art/grid_art13.gd")

const M := 4.0                      # metres a tile
const HEAD := 143.02                # metres of the hall to the tip of the nose of a train whose first car stands at bay 6
const CAR := 18.6
const THROAT := 2.52                # tiles between a berth and the end of the link (mag_trains13.THROAT)
const STOP := 356.0                 # metres from the stand to a train that waits before switch S1 of the picture
const WALL := 152.0                 # the same to one that waits in the throat before the hall's west wall
const SPLIT := {"W": 350.0, "E": 0.0}      # from here on all tracks are one: a train changes tracks there. East: when the whole train is beyond the wall
const EAST := 49.0                  # metres from the stand to the hall's east end
const SEE := 500.0                  # a train further off than this is not looked at
const FASTEST := 110.0              # metres a second a shown train catches up with (its own speed on a line: 77); PROVISIONAL
const BRAKE := 30.0                 # and how it slows down; PROVISIONAL
const GONE := {"W": 420.0, "E": 220.0}      # from here on nothing of a train is in a picture
const JUMP := 6.0                   # tiles: a unit that is further from where it was shown did not drive there
const HZ := 12.0 / 20.0             # pictures of an approved film a tick
const KINDS := {"mag_nose": "nose", "mag_supply": "supply", "mag_fuel": "fuel", "mag_vehicle": "vehicle", "mag_troop": "troop", "mag_bulk": "bulk", "mag_wyvern": "wyvern",
	"mag_basilisk": "basilisk", "mag_furies": "furies", "mag_air_ammo": "air_ammo"}
const DECK_UP := 1.5                # metres from the floor to the deck of a vehicle car, and to the upper edge of its side
const SIDE_UP := 2.5
const LANE := [85.0, 172.0, 148.0]      # the transporter's lane: its picture under the gantry, in the tube, and waiting empty before the tube
const EMPTY := 12.0                 # metres a second the empty transporter backs out of the tube; PROVISIONAL
## A picture of the film is without what stood before it there (a gantry leg, a post): moved along the lane it would carry those gaps with it. So a craft on its way has the pictures of the
## open lane, 2 for the whole deck and 25 for the aircraft on it (in the tube, where no shadow falls: 33, and in its gaps 32, which has them elsewhere), and what stands before it now is laid over it again out of the empty hall: these boxes of the approved floor
## (tools/art/g13_floor_maglev_heavy.gd), metres of the hall [f, f, r, r, up, up].
const OPEN := [2, 25]
const INNER := [32, 33]
const GAPS := [Rect2i(-150, -180, 246, 145), Rect2i(40, -35, 56, 125)]      # where picture 33 has gaps: the light round the tube and the post; px from the transporter's middle
const TUBE_F := 150.0
const SCRAP := 96                   # px east of the transporter's middle: beyond this the aircraft's layer has only bits of the track's edge in its shadow
const LINES := [[60.0, 149.5, 6.6, 61.44, 148.42, 6.9, 1.6], [140.0, 149.5, 6.6, 141.8, 148.42, 6.9, 1.6]]      # the foam monitors' barrels, [from, to, half as wide in px]; and the light round the tube:
const RING := [172.0, 142.0, 13.0, 8.0, 15.0]
const BEFORE := {"maglev_heavy": [[80.05, 80.95, 145.05, 145.95, 1.2, 15.6], [89.05, 89.95, 145.05, 145.95, 1.2, 15.6], [79.1, 81.9, 145.1, 145.9, 0.6, 1.2], [88.1, 90.9, 145.1, 145.9, 0.6, 1.2],
	[80.0, 90.0, 145.1, 145.9, 2.6, 3.3], [80.0, 90.0, 145.05, 145.95, 15.6, 16.4], [82.0, 82.8, 117.0, 146.0, 14.0, 15.6], [87.2, 88.0, 117.0, 146.0, 14.0, 15.6],
	[100.15, 100.65, 148.15, 148.65, 0.0, 4.0], [109.35, 109.85, 148.15, 148.65, 0.0, 4.0], [100.0, 110.0, 148.0, 154.0, 4.0, 4.4], [100.2, 109.8, 148.2, 153.8, 4.4, 7.0],
	[99.9, 110.1, 147.9, 154.1, 7.0, 7.3], [59.65, 60.35, 149.15, 149.85, 0.0, 6.0], [59.5, 60.5, 149.0, 150.0, 6.0, 6.4], [139.65, 140.35, 149.15, 149.85, 0.0, 6.0],
	[139.5, 140.5, 149.0, 150.0, 6.0, 6.4], [27.2, 28.0, 151.2, 152.0, 0.0, 7.3], [28.4, 28.9, 143.15, 143.65, 0.0, 1.3], [156.6, 157.4, 150.6, 151.4, 0.0, 15.0], [186.6, 187.4, 150.6, 151.4, 0.0, 15.0]]}
const LIFT_POST := Rect2i(-30, 41, 8, 77)       # px from the middle of the terminal lift: the post at its near corner, a gap in its picture
const RACK := Vector2(32, 16)       # px from one column of the storage racks to the next
const RISE := 9.0                   # metres over which the terminal lift goes out of sight
const TABLE_F := 161.3              # f of a car on a transfer table, and of the one beyond it on the siding
const SIDING_F := 179.9
const RAMPS := [["REN", 1], ["REI", 1], ["RES", 1], ["RWN", -1], ["RWI", -1], ["RWS", -1]]      # rect in yard.json; 1: down to the east
const RAIL_UP := 1.1                # metres: the railing round a ramp

## What of the approved pictures stands before a unit: [actor or track, the f west of which and the r north of which a unit is behind it, from r, to r]. INF: no matter.
const FRONTS := [["a1", INF, 33.1], ["rest_fuel_a1", INF, 37.5], ["fuel_a1", INF, 37.5], ["rest_doors_a1", INF, 36.0], ["doors_a1", INF, 36.0], ["scan_module", 76.0, 8.0], ["crane", 113.5, 38.0], ["crane_load", 113.5, 38.0],
	["scan_south", 77.0, 89.5], ["doors_a2", INF, 76.0], ["a2", INF, 78.9], ["by", INF, 110.4]]
const BRIDGE := [64.0, 68.0, 0.0, 85.6, 6.6, 9.4]      # the module bridge, a part of the empty floor: f, r, metres up

static var seen := {}               # the last copy; {}: no terminal of the viewer is open
static var clock_test := -1.0       # tests set the time, in seconds
static var _trains := {}            # train id -> {x, v, track, side, ..}: what is shown
static var _off := {}               # train id -> its last row: it is gone from here in the simulation, and still on its way out of the picture
static var _units := {}             # unit id -> {from, to, at, dur, face}
static var _where := -1             # the terminal floor they belong to
static var _step_at := -1.0
static var _spmt := NAN             # where the empty transporter is shown; NAN: where it belongs
static var _read_at := 0.0
static var _pace := 1.0             # ticks a second, by 20


# ---------------------------------------------------------------- the state (with the world at rest)
static func read(w, e: Dictionary) -> void:
	if w == null or e.is_empty():
		seen = {}
		return
	var T: Dictionary = SimWorld.Network13.Maglev13.terminal(w, int(e.id))
	if T.is_empty():
		seen = {}
		return
	if not seen.is_empty() and int(seen.tick) == int(w.tick) and int(seen.floor_id) == int(T.floor_id):
		return
	var now := _now()
	if _where != int(T.floor_id):      # another terminal: as it is, no easing from the last one's places
		_where = int(T.floor_id)
		_trains.clear()
		_units.clear()
		_off.clear()
		_spmt = NAN
		seen = {}
	if not seen.is_empty() and now > _read_at:
		_pace = clampf(float(int(w.tick) - int(seen.tick)) / (now - _read_at) / 20.0, 1.0, 32.0)
	var old: Array = seen.get("trains", [])
	var first := seen.is_empty()
	seen = look(w, T)
	_read_at = now
	_take(old, first)


## Everything the hall shows, as fresh rows: no reference into the world.
static func look(w, T: Dictionary) -> Dictionary:
	var Mag = SimWorld.Network13.Maglev13
	var out := {"tick": int(w.tick), "bunker": int(T.bunker), "floor_id": int(T.floor_id), "owner": int(T.owner), "trains": [], "units": [], "siding": {}, "machines": Mag.Yard13.machines(w, T), "mods": {},
		"throat": {"s1": "main", "s2": "A1", "t": 0, "train": -1}, "sub": sub_look(w, T), "dark": Mag.shut(w, T) != "" or Mag.power_error(w, T) != ""}
	for h in T.siding:
		out.siding[h] = (T.siding[h] as Array).map(func(c): return _car(c))
	for t in out.machines.tables:
		var c: Dictionary = T.tables[t.id].car
		t["load"] = {} if c.is_empty() else _car(c)
	if T.get("throats", {}).has("W"):
		out.throat = {"s1": String(T.throats.W.s1), "s2": String(T.throats.W.s2), "t": int(T.throats.W.t), "train": int(T.throats.W.train)}
	var trains: Dictionary = w.sys_state.rail13.trains
	for id in Mag.sorted(trains):
		if Mag.is_maglev(trains[id]) and int(trains[id].owner) == int(T.owner):
			var one := train_at(w, T, trains[id])
			if not one.is_empty():
				out.trains.append(one)
	for x in Mag.Yard13.rows(w, T):
		if bool(x.riding):
			continue
		var A: Dictionary = T.actors[x.id]
		out.units.append({"id": int(x.id), "units": [_unit(A.unit)] if not (A.unit as Dictionary).is_empty() else (A.get("units", []) as Array).map(func(u): return _unit(u)),
			"at": Vector3(x.at[0], x.at[1], x.at[2]) / 1000.0, "dir": Vector2(x.dir[0], x.dir[1]), "raised": int(x.raised), "place": String(x.place), "since": int(A.get("since", 0))})
	for row in Mag.MagModules13.rows(w, T):
		if bool(row.built):
			row.erase("cost")
			out.mods[String(row.module)] = row.duplicate(true)
	if out.mods.has("air"):
		for c in out.mods.air.crafts:
			c["stall"] = (T.mods.air.stalls as Array).find(int(c.id))
	return out


static func _unit(u: Dictionary) -> Dictionary:
	return {"id": int(u.get("id", -1)), "def": String(u.get("def", "")), "hp": float(u.get("hp", 1)), "max_hp": float(u.get("max_hp", 1))}


## A car: its kind in the pictures, the goods, vehicles and aircraft in it.
static func _car(c: Dictionary) -> Dictionary:
	var n := 0
	var most := ""
	for k in c.goods:
		n += int(c.goods[k])
		if most == "" or int(c.goods[k]) > int(c.goods[most]):
			most = String(k)
	return {"kind": String(KINDS.get(String(c.type), "")), "n": n, "key": most, "units": (c.units as Array).map(func(u): return _unit(u)), "crafts": SimWorld.Network13.Maglev13.MagModules13.car_crafts(c).size(),
		"people": (c.squad as Array).size() + int(SimWorld.Network13.Maglev13.Squads13.seats_taken(c)), "job": {}}


## A train of this terminal's owner as seen from here, {} when it is far away: side, track, goal (metres from its stand), stand (does it stand at the platform), wait (it may not run in).
static func train_at(w, T: Dictionary, t: Dictionary) -> Dictionary:
	var b := int(T.bunker)
	var m: Dictionary = t.mag
	var out := {"id": int(t.id), "state": String(t.state), "track": "BY", "side": "W", "goal": 0.0, "first": 5, "stand": false, "wait": false, "set": int(m.get("v", 0)) == 0, "cars": []}
	if int(t.lk) < 0:
		if int(t.at) != b:
			return {}
		out.track = String(t.berth)
		out.goal = float(int(m.get("way", 0))) / 1000.0 * M
		if String(m.get("phase", "")) != "":
			for q in m.get("block", []):
				if int(q[0]) == b:
					out.side = String(q[1])
			if m.has("to"):      # it changes tracks: out to where they are one, and back
				out.goal = INF if String(m.phase) == "out" and int(m.way) > 0 else 0.0
		else:
			out.stand = true
			var stops: Array = m.get("stops", [])
			if String(t.state) in ["loading", "unloading"] and int(m.get("stop", 0)) < stops.size():
				out.first = int(stops[int(m.stop)].first)
	else:
		var track: Dictionary = w.sys_state.rail13.tracks.get(int(t.lk), {})
		if track.is_empty() or not b in [int(track.a), int(track.b)]:
			return {}
		var left: float = (float(t.pos) / 1000.0 if int(track.a) == b else float(track.length) - float(t.pos) / 1000.0) * M
		out.side = SimWorld.Network13.Maglev13.throat(track, b)
		out.track = String((m.get("reserve", {}) as Dictionary).get(b, "BY"))
		var coming: bool = (int(t.dir) > 0) == (int(track.b) == b)
		out.goal = left + (0.0 if out.track == "BY" else THROAT * M)
		out.wait = coming and refused(w, T, t, out.side, out.track)
		if out.goal > SEE:
			return {}
	var jobs := {}
	for id in T.bays:
		var job: Dictionary = T.bays[id].job
		if not job.is_empty() and int(job.train) == int(t.id):
			jobs[int(job.car)] = {"bay": String(id), "what": String(job.what), "dir": String(job.dir), "gone": int(job.total) - int(job.left), "total": int(job.total), "done": int(job.done), "n": int(job.n), "per": int(job.per), "pause": String(job.pause)}
	for i in (t.cars as Array).size():
		var c := _car(t.cars[i])
		c.job = jobs.get(i - 1, {}) if i > 0 else {}
		out.cars.append(c)
	return out


## Would the simulation keep this train out of the terminal now? The same questions as mag_trains13._run_in, asked early, so that it stops before the first switch of the picture.
static func refused(w, T: Dictionary, t: Dictionary, side: String, track: String) -> bool:
	var Mag = SimWorld.Network13.Maglev13
	var holder := int(T.get("throats", {}).get(side, {}).get("train", -1))
	if holder == int(t.id):
		return false
	return holder >= 0 or Mag.shut(w, T) != "" or Mag.MagAttacks13.throat_error(w, T, side) != "" or Mag.Yard13.track_shut(T, track) \
		or Mag.MagTrains13.standing(w, int(T.bunker)).any(func(o): return int(o.id) != int(t.id) and String(o.berth) == track)


## The substation for its picture: {st: "" (in order) | off | tripped | wrecked | cooling, hp (percent), since (tick the state began, -1 unknown), mending, in, out (units a second)}.
static func sub_look(w, T: Dictionary) -> Dictionary:
	var sub: Dictionary = T.sub
	var out := {"st": "", "hp": int(sub.get("hp", 0)) * 100 / C9.SUB_HP, "since": -1, "mending": false, "in": 0, "out": 0, "grid": w.sys_state.has("grid13")}
	var floor: Dictionary = SimWorld.Network13.Maglev13.floor_of(w, T)
	out.mending = int(sub.get("hp", 0)) > 0 and int(sub.get("hp", 0)) < C9.SUB_HP and not floor.has("raid") and not floor.has("occupied_by") and int(T.get("held_by", -1)) < 0      # Grid13.mend
	if int(sub.get("hp", 0)) <= 0 or sub.has("wreck"):
		out.st = "wrecked"
	elif int(sub.get("trip_until", 0)) > int(w.tick):
		out.st = "tripped"
		out.since = int(sub.trip_until) - int(SimWorld.Network13.Maglev13.MagAttacks13.TRIP_TICKS)
	elif not bool(sub.get("on", true)):
		out.st = "off"
	if w.sys_state.has("grid13"):
		var g: Dictionary = w.sys_state.grid13.bunkers.get(int(T.bunker), {})
		out["in"] = int(g.get("in", 0))
		out.out = int(g.get("out", 0))
		for id in w.sys_state.grid13.lines:
			var l: Dictionary = w.sys_state.grid13.lines[id]
			if int(T.bunker) in [int(l.a), int(l.b)] and out.st == "" and not bool(l.live) and bool(l.on) and int(l.cool_until) >= 0:
				out.st = "cooling"
	return out


# ---------------------------------------------------------------- the shown places
static func _now() -> float:
	return clock_test if clock_test >= 0.0 else Time.get_ticks_msec() / 1000.0


## Ticks of the simulation now, between two copies too: what a film's place is counted from.
static func ticks(t := -1.0) -> float:
	var now := _now() if t < 0.0 else t
	return float(seen.get("tick", 0)) + clampf((now - _read_at) * 20.0 * _pace, 0.0, _pace)


## A new copy came: the units drive from where they are shown to where they are.
static func _take(old: Array, first: bool) -> void:
	var now := _now()
	var live := {}
	for u in seen.units:
		live[u.id] = true
		var m: Dictionary = _units.get(u.id, {})
		var dir: Vector2 = u.dir
		if m.is_empty() or (m.to as Vector3).distance_to(u.at) > JUMP:
			m = {"from": u.at, "to": u.at, "at": now, "dur": 0.05, "face": 0.0}
			_units[u.id] = m
		else:
			m.from = unit_at(u.id, now)
			m.dur = clampf(now - float(m.at), 0.016, 0.25)
			m.at = now
			m.to = u.at
		if dir != Vector2.ZERO:
			m.face = dir.angle()
	for id in _units.keys():
		if not live.has(id):
			_units.erase(id)
	live.clear()
	for t in seen.trains:
		live[t.id] = true
		if not first and not _trains.has(t.id) and not t.stand:      # it came in sight now: from beyond the first switch, however short the line is
			t["fresh"] = true
	for t in old:
		if not live.has(t.id) and _trains.has(t.id) and not t.stand and float(_trains[t.id].x) > 0.5:
			_off[t.id] = t
	for id in _trains.keys():
		if live.has(id):
			_off.erase(id)
		elif not _off.has(id):
			_trains.erase(id)


static func unit_at(id: int, now: float) -> Vector3:
	var m: Dictionary = _units[id]
	return (m.from as Vector3).lerp(m.to, clampf((now - float(m.at)) / float(m.dur), 0.0, 1.0))


## Once a frame, before anything is drawn (maglev_floor13.pump): the shown trains follow.
static func step(view_t := -1.0) -> void:
	var now := _now()
	_view_t = view_t
	var dt := clampf(now - _step_at, 0.0, 0.25) if _step_at >= 0.0 else 0.0
	_step_at = now
	if seen.is_empty():
		return
	for t in seen.trains:
		_follow(t, dt)
	for q in seen.mods.get("heavy", {}).get("machines", []):
		if q.machine == "spmt":
			var goal := spmt_goal(q, _done(q))
			_spmt = goal if is_nan(_spmt) or int(q.unit_id) >= 0 or q.st == "drive" and absf(_spmt - goal) < 2.0 else move_toward(_spmt, goal, EMPTY * _pace * dt)
	for id in _off.keys():
		var m: Dictionary = _trains[id]
		m.v = minf(FASTEST * _pace, maxf(float(m.v), 10.0) + BRAKE * dt * _pace)
		m.x = float(m.x) + float(m.v) * dt
		m.goal = m.x
		if float(m.x) > GONE[m.side]:
			_off.erase(id)
			_trains.erase(id)


## Every train there is to draw: those of the last copy, and those on their way out.
static func shown() -> Array:
	return (seen.trains as Array).filter(func(t): return _trains.has(int(t.id))) + _off.values()


static func split(side: String, cars: int) -> float:
	return SPLIT.W if side == "W" else EAST + 21.0 + CAR * maxi(0, cars - 1) + 2.0


static func _follow(t: Dictionary, dt: float) -> void:
	var goal := float(t.goal)
	var real := goal
	var far := split(String(t.side), (t.cars as Array).size())
	if goal == INF:
		goal = far
	var m: Dictionary = _trains.get(int(t.id), {})
	if m.is_empty():
		if bool(t.wait) and goal < STOP and t.side == "W":
			goal = STOP
		if t.has("fresh"):
			goal = maxf(goal, GONE[t.side] if t.side == "E" else STOP)
		_trains[int(t.id)] = {"x": goal, "v": 0.0, "track": t.track, "side": t.side, "first": float(t.first), "goal": goal, "true": far if real == INF else real, "speed": 0.0}
		return
	if float(m["true"]) != goal:      # the copy moved on: its own speed, metres a second
		m.speed = absf(goal - float(m["true"])) * 20.0 / maxf(1.0, float(int(seen.tick) - int(m.get("tick", int(seen.tick) - 1)))) * _pace
		m["true"] = goal
		m.tick = int(seen.tick)
	elif int(seen.tick) != int(m.get("tick", -1)):
		m.speed = 0.0
		m.tick = int(seen.tick)
	if String(m.track) != String(t.track) or String(m.side) != String(t.side):      # out to where the tracks are one, then in on the other
		var out := split(String(m.side), (t.cars as Array).size())
		if float(m.x) >= out - 1.0 or float(m.x) < 0.5 and String(m.track) == String(t.track):
			m.track = t.track
			m.side = t.side
		else:
			goal = maxf(out, float(m.x))
	elif bool(t.wait) and t.side == "W":
		goal = maxf(goal, STOP if float(m.x) >= STOP - 1.0 else maxf(WALL, minf(float(m.x), STOP)))
	m.goal = goal
	var way := goal - float(m.x)
	var most: float = maxf(FASTEST * _pace, float(m.speed) * 1.25)
	var v: float = minf(most, sqrt(2.0 * BRAKE * absf(way)) * _pace + float(m.speed)) * dt + (0.05 if dt > 0.0 else 0.0)
	var was := float(m.x)
	m.x = move_toward(was, goal, v)
	m.v = (float(m.x) - was) / dt if dt > 0.0 else 0.0
	m.first = move_toward(float(m.first), float(t.first), dt * _pace * 20.0 / C9.BAY_OPEN * maxf(1.0, absf(float(t.first) - float(m.first))))


## Is the train where the simulation has it? Only then its bays work in the picture.
static func there(id: int) -> bool:
	return _trains.has(id) and absf(float(_trains[id]["true"]) - float(_trains[id].x)) < 0.6


## Metres of the hall to the tip of the nose; in the throat the same number is metres along the track before the hall's wall.
static func head(id: int, later := 0.0) -> float:
	var m: Dictionary = _trains[id]
	var x := maxf(0.0, float(m.x) + float(m.v) * later)
	return HEAD - CAR * (5.0 - float(m.first)) + (x if String(m.side) == "E" else -x)


# ---------------------------------------------------------------- the approved pictures of it
## maglev_floor13.movers: what is not at rest on a picture, as MagArt13.draw takes it. t: seconds of the view, later than those of this frame when it asks ahead.
static func movers(view: String, t: float) -> Array:
	if seen.is_empty() or MagArt13._shared == null:
		return []
	var art = MagArt13._shared
	var later: float = clampf(t - _view_t, 0.0, 0.2) if _view_t >= 0.0 else 0.0
	var out: Array = []
	match view:
		"maglev":
			_hall_machines(art, out, later)
		"maglev_throat":
			_throat_machines(out)
		"maglev_rooms":
			_room_machines(art, out, later)
		"maglev_heavy":
			_heavy_machines(art, out, later)
	if view in ["maglev", "maglev_throat"]:
		for t2 in shown():
			out.append_array(_train(art, view, t2, later))
	return out


static var _before := {}             # view -> the rows of px of its BEFORE
static var _view_t := -1.0           # maglev_floor13.pump: the view's own seconds of this frame


static func _train(art, view: String, t: Dictionary, later: float) -> Array:
	var m: Dictionary = _trains[int(t.id)]
	if view == "maglev_throat" and String(m.side) == "E":
		return []
	var key := String(m.track).to_lower()
	var got: Array = art.train(view, key, looks_of(t, there(int(t.id)), absf(float(m.v)) < 0.05 and bool(t.set)), snappedf(head(int(t.id), later), 0.125), true)
	for q in got:
		q.append(key)
	return got


## [[kind, state, load], ...] for MagArt13.train: what lies on a car is what is on board.
static func looks_of(t: Dictionary, at_place: bool, down: bool) -> Array:
	var out: Array = []
	for c in t.cars:
		out.append(car_look(c, String(t.track), at_place, "set" if down else "run"))
	return out


static func car_look(c: Dictionary, track: String, at_place: bool, st: String) -> Array:
	var job: Dictionary = c.job if at_place else {}
	var fill := 1.0 if int(c.n) > 0 else 0.0
	if not job.is_empty() and int(job.n) > 0 and job.what == "goods":
		fill = float(job.done) / float(job.n)
		if job.dir == "out":
			fill = 1.0 - fill
	var open: bool = not job.is_empty() and int(job.gone) >= C9.BAY_OPEN / 2 and int(job.total) - int(job.gone) >= C9.BAY_OPEN / 2
	match String(c.kind):
		"supply":
			return ["supply", "south" if open else st, "" if not open else "empty" if fill <= 0.02 else "half" if fill < 0.6 else "full"]
		"air_ammo":
			return ["air_ammo", "south" if open else st, "empty" if open and fill <= 0.02 else ""]
		"bulk":
			return ["bulk", "open" if open else st, "" if not open else "empty" if fill <= 0.02 else {"ore": "ore", "salvage": "salvage"}.get(String(c.key), "rare")]
		"fuel":
			return ["fuel", "open" if open else st, "water" if String(c.key) == "water" else ""]
		"troop":
			return ["troop", ("north" if track == "A2" else "south") if open else st, ""]
		"vehicle":
			return ["vehicle", "open" if open else st, "" if open else "0"]      # the vehicles on it are the units themselves (items)
		"wyvern", "basilisk", "furies":
			var hangs: bool = not job.is_empty() and job.what == "craft" and job.dir == "out" and int(c.crafts) == 1 and float(crane_at(job, float(job.gone))[1]) > 0.0      # the last one is on the crane
			return [c.kind, st, "" if int(c.crafts) > 0 and not hangs or c.kind == "furies" and int(c.n) > 0 else "empty"]
	return [String(c.kind), st, ""]


## A picture of an actor at another place: the guest of its own view. by: px.
static func moved(art, view: String, actor: String, frame: int, by: Vector2, tag := "", z := -(1 << 30)) -> Array:
	var a: Dictionary = art._views[view].actors[actor]
	var i: int = a.frames.find(frame)
	if i < 0:
		return []
	return [actor, frame, Vector2i((art._views[view].origin as Vector2) + by.round()), a.z[i] if z == -(1 << 30) else z, view, MagArt13.UNCUT, tag if tag != "" else actor]


## The boxes of BEFORE that touch a part of a view, as a guest that lays the empty hall there once more. [] when there are none.
static func before(art, view: String, area: Rect2i, z: int) -> Array:
	if not _before.has(view):
		var all: Array = BEFORE[view].map(func(b): return _rows(_box(art, view, b), 0.0))
		if view == "maglev_heavy":
			for l in LINES:
				all.append(_rows([art.hall_spot(view, l[0], l[1], l[2]), art.hall_spot(view, l[3], l[4], l[5])], l[6]))
			for i in 32:
				var ends := [i, i + 1].map(func(k): return art.hall_spot(view, RING[0] + cos(TAU * k / 32.0) * RING[2], RING[1] + sin(TAU * k / 32.0) * RING[3], RING[4]))
				all.append(_rows(ends, 0.5))
		_before[view] = all
	var out: Array = []
	for rows in _before[view]:
		if (rows[0] as Rect2i).intersects(area):
			for r in rows[1]:
				if (r as Rect2i).intersects(area):
					out.append((r as Rect2i).intersection(area))
	return [] if out.is_empty() else [MagArt13.FLOOR, 0, Vector2i.ZERO, z, view, out, "before"]


static func _box(art, view: String, b: Array) -> Array:
	return range(8).map(func(i): return art.hall_spot(view, b[i & 1], b[2 + (i >> 1 & 1)], b[4 + (i >> 2)]))


## The outline of a solid in the picture (px, `wide` px wider all round) as rows of px, equal rows as one: [all of it, [Rect2i, ...]].
static func _rows(corners: Array, wide: float) -> Array:
	var p := PackedVector2Array()
	for c in corners:
		for by in ([Vector2.ZERO] if wide <= 0.0 else [Vector2(-wide, -wide), Vector2(wide, -wide), Vector2(wide, wide), Vector2(-wide, wide)]):
			p.append(c + by)
	p = Geometry2D.convex_hull(p)
	var out: Array = []
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	for y in range(floori(box.position.y), ceili(box.end.y) + 1):
		var x := Vector2(INF, -INF)
		for i in p.size() - 1:
			var a := p[i]
			var c := p[i + 1]
			if minf(a.y, c.y) <= y + 0.5 and y + 0.5 <= maxf(a.y, c.y) and a.y != c.y:
				var t := lerpf(a.x, c.x, (y + 0.5 - a.y) / (c.y - a.y))
				x = Vector2(minf(x.x, t), maxf(x.y, t))
		if x.x > x.y:
			continue
		var r := Rect2i(ceili(x.x - 0.5), y, 0, 1)
		r.size.x = ceili(x.y - 0.5) - r.position.x
		if r.size.x <= 0:
			continue
		if not out.is_empty() and out.back().position.x == r.position.x and out.back().size.x == r.size.x and out.back().end.y == y:
			out[-1] = Rect2i(r.position.x, out.back().position.y, r.size.x, out.back().size.y + 1)
		else:
			out.append(r)
	return [Rect2i(box.grow(2.0)), out]


## The part of the picture that the transporter and what it carries take up.
static func _round(spot: Vector2) -> Rect2i:
	return Rect2i(Vector2i(spot.round()) - Vector2i(128, 150), Vector2i(256, 222))


## The transporter at a place of its lane, with or without its Anvil. Where the film stops it, it is the film's own picture.
static func _transport(art, out: Array, spot: Vector2, ship: bool, walker := Vector2.INF) -> void:
	var view := "maglev_heavy"
	var k := nearest(art, view, "spmt", spot, 23, 36)      # 20 to 22 are whole only with the crane of the same frame
	var deep: int = art.depth(view, "spmt", k)
	if spot.round() == art.anchor(view, "spmt", k).round():
		out.append(["spmt", k])
		if ship:
			out.append(["spmt_anvil", k])
		if walker != Vector2.INF:
			_put(out, moved(art, view, "jugg", 0, walker))
			_put(out, before(art, view, _round(spot), art.depth(view, "jugg", 0) + 1))
		_board(art, out, art.depth(view, "jugg", 0) + 2 if walker != Vector2.INF else maxi(deep, art.depth(view, "spmt_anvil", k)) + 2)
		return
	out.append(["spmt", -1])
	var z := 0
	for a in ["spmt", "spmt_anvil"]:
		z = maxi(z, art.depth(view, a, k))
	var pics: Array = OPEN if spot.x < spmt_px(art, TUBE_F).x else INNER
	if ship and pics == OPEN or not ship:
		_put(out, moved(art, view, "spmt", OPEN[0], spot - art.anchor(view, "spmt", OPEN[0]), "spmt", deep))
	for p in ([] if not ship else [OPEN[1]] if pics == OPEN else INNER):
		var by: Vector2 = spot - art.anchor(view, "spmt", p)
		var cut: Array = [MagArt13.UNCUT[0], roundi(spot.x) + SCRAP, MagArt13.UNCUT[2]] if p != INNER[0] else GAPS.map(func(r): return Rect2i(r.position + Vector2i(spot.round()), r.size))
		z += 1
		var under := moved(art, view, "spmt", p, by, "spmt", deep)
		if p == INNER[0]:
			under[5] = cut
		out.append(under)
		var up := moved(art, view, "spmt_anvil", p, by, "spmt_anvil", z)
		up[5] = cut
		out.append(up)
		out.append([MagArt13.JOINT + "spmt,spmt_anvil", p, up[2], z, view, cut, "spmt_anvil"])
	if walker != Vector2.INF:
		_put(out, moved(art, view, "jugg", 0, walker, "jugg", z))
	_put(out, before(art, view, _round(spot), z + 1))
	_board(art, out, z + 2)


## The board on the cabin, before what rides on the transporter.
static func _board(art, out: Array, top: int) -> void:
	out.append_array([["board_phase", -1], moved(art, "maglev_heavy", "board_phase", 0, Vector2.ZERO, "board_phase", top)])


## The picture of an actor whose middle lies nearest to a place (px of the view), of the frames from..to.
static func nearest(art, view: String, actor: String, at: Vector2, from := 0, to := 47) -> int:
	var a: Dictionary = art._views[view].actors[actor]
	var best := -1
	var off := INF
	for i in a.frames.size():
		if int(a.frames[i]) >= from and int(a.frames[i]) <= to and at.distance_squared_to(a.at[i]) < off:
			off = at.distance_squared_to(a.at[i])
			best = int(a.frames[i])
	return best


static func _put(out: Array, row: Array) -> void:
	if not row.is_empty():
		out.append(row)


## The picture of a loop of n pictures so many ticks after its work began.
static func loop(gone: float, n := 48) -> int:
	return posmod(int(floor(maxf(0.0, gone) * HZ)), n)


static func _bay(id: String) -> Dictionary:
	for b in seen.machines.bays:
		if b.id == id:
			return b
	return {}


## The ticks a bay has worked, -1 when it does not work in the picture.
static func bay_gone(id: String, what: Array, later := 0.0) -> float:
	for t in seen.trains:
		if t.stand and there(int(t.id)):
			for c in t.cars:
				if String(c.job.get("bay", "")) == id and what.has(String(c.job.what)):
					return minf(float(c.job.gone) + (0.0 if String(c.job.pause) != "" or seen.dark else ticks() - float(seen.tick) + later * 20.0 * _pace), float(c.job.total))
	return -1.0


static func bay_job(id: String) -> Dictionary:
	for t in seen.trains:
		for c in t.cars:
			if String(c.job.get("bay", "")) == id:
				return c.job
	return {}


static func _hall_machines(art, out: Array, later: float) -> void:
	# the module bridge: its hoists carry the pallets of the supply bays, down to a car or up from it
	for q in [["A1:2", 0, 1], ["A2:2", 2, 3]]:
		var gone := bay_gone(q[0], ["goods"], later)
		if gone >= C9.BAY_OPEN and gone <= float(bay_job(q[0]).total) - C9.BAY_OPEN:
			for i in [q[1], q[2]]:
				var k := loop(gone - C9.BAY_OPEN)
				k = 47 - k if bay_job(q[0]).dir == "in" else k      # the film lifts them off: loading runs it the other way
				out.append(["hoist_%d" % i, k])
				if art.frames_of("maglev", "hoist_load_%d" % i).has(k):
					out.append(["hoist_load_%d" % i, k])
	var fuel := bay_gone("A1:3", ["goods"], later)
	if fuel >= 0.0 and _bay_kind("A1:3") == "fuel":
		out.append(["fuel_a1", loop(fuel)])
	# the platforms' doors
	for q in [["A1:4", Vector2.ZERO], ["A2:4", art.anchor("maglev", "doors_a2", 0) - art.anchor("maglev", "doors_a1", 0)]]:
		var gone := bay_gone(q[0], ["squad", "people"], later)
		if gone >= C9.BAY_OPEN / 2 and gone <= float(bay_job(q[0]).total) - C9.BAY_OPEN / 2:
			if q[0] == "A1:4":
				out.append(["doors_a1", 0])
			else:
				out.append(["doors_a2", -1])      # its picture is always shut: the open ones of A1 stand there
				_put(out, moved(art, "maglev", "doors_a1", 0, q[1], "doors_a2"))
	# the aircraft crane: an airframe between the crossing and the car
	var lift := bay_gone("A1:5", ["craft"], later)
	if lift >= 0.0:
		var how := crane_at(bay_job("A1:5"), lift)
		out.append(["crane", int(how[0])])
		if float(how[1]) > 0.0 and art.frames_of("maglev", "crane_load").has(int(how[0])):
			out.append(["crane_load", int(how[0])])
	# the transfer tables, and the cars on them and on the sidings
	for tab in seen.machines.tables:
		var id := String(tab.id)
		var a1 := id == "T1"
		var r0: float = MagArt13.TRACKS["a1" if a1 else "a2"]
		var r1: float = MagArt13.TRACKS["h1" if a1 else "h2"]
		var way := float(tab.way)
		if tab.st in ["to_siding", "fetch"] and not seen.dark:
			way += ticks() - float(seen.tick)
		elif tab.st in ["to_track", "back"] and not seen.dark:
			way -= ticks() - float(seen.tick)
		var r := lerpf(r0, r1, clampf(way / float(C9.TABLE_TICKS), 0.0, 1.0))
		if String(tab.st) != "idle":
			if a1:
				var at: Vector2 = art.anchor("maglev", "table_t1", 0) + Vector2(-8, 4) * (r - r0)
				var k := nearest(art, "maglev", "table_t1", at, 0, 24)
				out.append(["table_t1", -1])
				_put(out, moved(art, "maglev", "table_t1", k, at - art.anchor("maglev", "table_t1", k)))
			else:
				out.append(["table_t2", -1])
				var at: Vector2 = art.anchor("maglev", "table_t2", 14) + Vector2(-8, 4) * (r - r0)      # T1's picture: they are one model, and T2's has the gaps of what stands before its place
				_put(out, moved(art, "maglev", "table_t1", 11, at - art.anchor("maglev", "table_t1", 11), "table_t2", art.depth("maglev", "table_t2", 14)))
		if not (tab.load as Dictionary).is_empty():
			_put(out, _lone(art, tab.load, TABLE_F, r, "a1" if a1 else "a2"))
	for h in seen.siding:
		for i in (seen.siding[h] as Array).size():
			_put(out, _lone(art, seen.siding[h][i], SIDING_F if i == 0 else TABLE_F, MagArt13.TRACKS[String(h).to_lower()], "a1" if h == "H1" else "a2"))
	# the terminal lift goes up with its load and comes back
	var up := lift_up()
	if up > 0.0:
		out.append(["lift", -1])
		if up < RISE:
			_raised(art, out, Vector2(0, -9.8 * up))
	# service point: a vehicle stands on its lifts
	if seen.mods.has("service"):
		for b in seen.mods.service.get("bays", []):
			if int(b.unit_id) >= 0 and not seen.dark and bool(seen.mods.service.on):
				var k := loop(ticks() - _since(int(b.unit_id)))
				for a in (["srv_lifts", "srv_hose", "srv_dolly", "srv_wheel"] if b.does == "repair" else ["srv_panto", "srv_arch"]):
					out.append([a, k])
	if seen.mods.has("air"):
		_cart(art, out, "maglev")


## The aircraft crane so many ticks into the work of its bay: [its picture, how far a lift is, -1 when nothing hangs on it]. In the film 25 to 53 are one lift, from the crossing down onto
## the car, 5 to 13 the way to its rest and on to 25 the way back to the crossing; unloading runs all of it the other way. Loading, an aircraft hangs on it only while its own phase
## says so: until then the crane waits at the crossing.
static func crane_at(job: Dictionary, gone: float) -> Array:
	var into: bool = job.dir == "in"
	var since := maxf(0.0, gone - C9.BAY_OPEN - float(job.done) * float(job.per))
	if gone < C9.BAY_OPEN:
		return [int(minf(13.0 + gone * HZ, 25.0)) if into else int(maxf(13.0 - gone * HZ, 5.0)), -1.0]
	if int(job.done) >= int(job.n):
		return [int(minf(5.0 + since * HZ, 13.0)) if into else int(maxf(25.0 - since * HZ, 13.0)), -1.0]
	if into:
		for c in seen.mods.get("air", {}).get("crafts", []):
			if String(c.phase) == "crane" and float(c.t) < float(job.per):
				var on := 0.0 if String(job.pause) == "" or seen.dark else ticks() - float(seen.tick)      # its work says "The crane lifts .." as long as it lifts
				var u := clampf((float(job.per) - float(c.t) + on) / float(job.per), 0.01, 1.0)
				return [posmod(25 + int(u * 28.0), 48), u]
		return [int(minf(5.0 + since * HZ, 25.0)) if int(job.done) > 0 else 25, -1.0]
	var u := clampf(since / maxf(1.0, float(job.per)), 0.0, 1.0)
	if int(job.done) > 0:      # back to the car for the next one
		if u < 0.35:
			return [int(25.0 - u / 0.35 * 20.0), -1.0]
		u = (u - 0.35) / 0.65
	return [posmod(25 + int((1.0 - u) * 28.0), 48), u if u > 0.0 else -1.0]


static func _since(unit_id: int) -> float:
	for u in seen.units:
		if (u.units as Array).any(func(q): return int(q.id) == unit_id):
			return float(u.since)
	return ticks()


static func _bay_kind(id: String) -> String:
	for t in seen.trains:
		for c in t.cars:
			if String(c.job.get("bay", "")) == id:
				return String(c.kind)
	return ""


## Metres the terminal lift is above the hall.
static func lift_up() -> float:
	var L: Dictionary = seen.machines.lift
	return float(L.t) / maxf(1.0, float(L.rise)) * maxf(RISE, float(L.rise) * 0.12)


## The lift on its way, before the service point's shadows: where the post stood before it in the film its deck is taken from beside the gap, and the post stays where it is.
static func _raised(art, out: Array, by: Vector2) -> void:
	var post := Rect2i(LIFT_POST.position + Vector2i(art.anchor("maglev", "lift", 14)), LIFT_POST.size)
	var z: int = art.depth("maglev", "srv_arch", 0) + 1
	_put(out, moved(art, "maglev", "lift", 14, by, "lift", z))
	var half := Vector2i(post.size.x / 2 + 1, post.size.y)
	for q in [[Vector2(16, 8), -1], [Vector2(-16, 8), half.x - 1]]:      # along the deck's two near edges
		var fill := moved(art, "maglev", "lift", 14, by + q[0], "lift", z + 1)
		fill[5] = [Rect2i(post.position + Vector2i(by.round()) + Vector2i(q[1], 0), half)]
		out.append(fill)
	out.append([MagArt13.FLOOR, 0, Vector2i.ZERO, z + 2, "maglev", [post], "before"])


static func _lone(art, c: Dictionary, f: float, r: float, tag: String) -> Array:
	var l := car_look(c, "A1", false, "set")
	var name: String = art.look("cars_hall", l[0], l[1], l[2])
	if name == "":
		return []
	var q: Array = art.car("maglev", name, f, r)
	q.append(tag)
	return q


static func _throat_machines(out: Array) -> void:
	var T: Dictionary = seen.throat
	var u := 1.0 - clampf((float(T.t) - (ticks() - float(seen.tick))) / float(C9.SWITCH_TICKS), 0.0, 1.0)
	var part := int(u * 4.0) if int(T.t) > 0 else 4
	var by := String(T.s1) != "main"
	out.append(["switch_1", 33 + part if by else 0 if part >= 2 else 47])
	out.append(["route_1", 37 if by else 0])
	if not by:
		out.append(["switch_2", 14 + part if String(T.s2) == "A1" else 33 + part])
		out.append(["route_2", 18 if String(T.s2) == "A1" else 37])


## The airframe cart, in the hall or in the room: the picture of it nearest to where it is.
static func _cart(art, out: Array, view: String) -> void:
	var cart: Dictionary = seen.mods.air.cart
	var at := Vector2(cart.pose[0], cart.pose[1]) / 1000.0 * M
	if (at.y < 0.0) != (view == "maglev_rooms"):
		return
	var p: Vector2 = art.hall_spot(view, at.x, at.y)
	var lies: bool = int(cart.load) >= 0 and not (seen.mods.air.crafts as Array).any(func(c): return int(c.id) == int(cart.load) and String(c.phase) == "crane" and int(c.t) < C9.VEHICLE_TICKS)      # not on the crane yet
	var k := nearest(art, view, "cart_load" if lies else "cart", p)
	_put(out, moved(art, view, "cart", k, p - art.anchor(view, "cart", k)))
	if lies:
		_put(out, moved(art, view, "cart_load", k, p - art.anchor(view, "cart", k)))


static func _room_machines(art, out: Array, later: float) -> void:
	var now := ticks() + later * 20.0 * _pace
	if seen.mods.has("storage"):
		var S: Dictionary = seen.mods.storage
		for s in S.stored:
			_put(out, stored(art, s.place))
		if String(S.crane.st) != "idle" and int(S.crane.total) > 0:
			var k := loop(float(S.crane.total) - float(S.crane.t) + now - float(seen.tick))
			out.append(["stk_crane", k])
			if int(S.crane.unit_id) >= 0 and art.frames_of("maglev_rooms", "stk_load").has(k):
				out.append(["stk_load", k])
	if not seen.mods.has("air"):
		return
	var A: Dictionary = seen.mods.air
	_cart(art, out, "maglev_rooms")
	if int(A.cart.turn) > 0:
		out.append(["turntable", clampi(18 + int((1.0 - float(A.cart.turn) / maxf(1.0, float(A.cart.turn_total))) * 11.0), 0, 47)])
	for c in A.crafts:
		var gone := float(A.wing_ticks) - float(c.t) + (now - float(seen.tick) if c.why == "" else 0.0)
		match String(c.phase):
			"wings_off", "wings_on":
				var u := clampf(gone / maxf(1.0, float(A.wing_ticks)), 0.0, 0.999)
				out.append(["rewing_craft", 36])
				out.append(["rewing_crane", loop(gone)])
				if (u < 0.5) == (c.phase == "wings_on"):      # the wings lie on their rack until they are on, or once they are off
					out.append(["rewing_wings", 0])
				out.append(["crew_rewing", loop(gone)])
			"stall":
				out.append(["stall_%d" % maxi(0, int(c.stall)), 0])
	for c in A.crafts:
		if int(A.cradle) == int(c.id) and String(c.phase) in ["down", "up"]:
			out.append(["cradle", 0])
			out.append(["cradle_craft", 0])


## A vehicle in its cell of the racks. The approved room has some cells empty: there stands the picture of the next cell of that shelf.
static func stored(art, place: Array) -> Array:
	var name := "stored_%s_%d_%d"
	if not art.frames_of("maglev_rooms", name % place).is_empty():
		return [name % place, 0]
	for by in [1, -1, 2, -2]:
		var other: String = name % [place[0], int(place[1]) + by, place[2]]
		if not art.frames_of("maglev_rooms", other).is_empty():
			return moved(art, "maglev_rooms", other, 0, RACK * -by, name % place)
	return []


static func _heavy_machines(art, out: Array, later: float) -> void:
	if not seen.mods.has("heavy"):
		return
	var H := {}
	for q in seen.mods.heavy.machines:
		H[q.machine] = q
	var u := _done.bind(later)
	var frame := func(from: int, n: int, at: float) -> int: return posmod(from + int(at * float(n) * 0.9999), 48)
	var S: Dictionary = H.spmt
	var ship := _ship(S)
	var at := spmt_goal(S, u.call(S)) if int(S.unit_id) >= 0 or is_nan(_spmt) else _spmt
	match String(H.trough.st):
		"in":
			out.append(["train_anvil", frame.call(39, 14, u.call(H.trough))])
		"stand":
			out.append(["train_anvil", 4])
		"out":
			out.append(["train", frame.call(22, 7, u.call(H.trough))])
	var fitted := false
	if H.gantry.st == "lift":
		var k: int = frame.call(5, 15, u.call(H.gantry))
		if k >= 14 and absf(at - LANE[0]) < 0.5:      # the film's picture of it that belongs to the one of the crane: only those two are fitted to each other
			out.append_array([["spmt", k], ["board_phase", k]])
			fitted = true
		out.append_array([["crane", k], ["crane_load", k], ["train", mini(k, 28)]])
	var spot := spmt_px(art, at)
	if absf(at - LANE[0]) > 0.5 or int(S.unit_id) >= 0:      # else it stands where the approved floor has it
		_transport(art, out, spot, ship, Vector2.INF if ship or int(S.unit_id) < 0 or int(H.lift.unit_id) >= 0
			else spot - spmt_px(art, LANE[0]) + art.hall_spot("maglev_heavy", LANE[0], 138.0) - art.hall_spot("maglev_heavy", 16.0, 142.0))
	elif not fitted:
		_board(art, out, art.depth("maglev_heavy", "spmt", 15) + 2)
	match String(H.tube.st):
		"wait":
			out.append(["cradle_anvil", 37])
		"up":
			var k: int = frame.call(37, 9, u.call(H.tube))
			out.append(["cradle_anvil", k])
			out.append(["cradle", k])
	if int(H.lift.unit_id) >= 0:
		var up := jugg_up(H.lift)
		if up < RISE * 2.0:
			_put(out, moved(art, "maglev_heavy", "jugg", 0, Vector2(0, -9.8 * up)))


## How far the work of a machine of the strip is, 0 to 1; a ride that is not booked yet has no length.
static func _done(q: Dictionary, later := 0.0) -> float:
	if String(q.st) == "up" and int(q.total) == 0:
		return 0.0
	return clampf((float(q.total) - float(q.t) + (0.0 if q.why != "" or seen.dark else ticks() - float(seen.tick) + later * 20.0)) / float(q.total), 0.0, 1.0) if int(q.total) > 0 else 1.0


static func _ship(S: Dictionary) -> bool:
	return String(S.get("def", "")) != "" and not String(S.def).contains("juggernaut")


## Where the transporter belongs in the film's lane: the picture of its stop at the tube lies further in than the simulation's stop when it hands an Anvil over; empty it waits outside.
static func spmt_goal(S: Dictionary, u: float) -> float:
	var f := spmt_f(S, u)
	return f if f <= LANE[0] else LANE[0] + (f - LANE[0]) / 71.0 * ((LANE[1] if _ship(S) else LANE[2]) - LANE[0])


## The middle of the transporter's picture, px of the view, at a place of that lane: to the west the plan's own metres, to the east along the film's pictures 20 to 36.
static func spmt_px(art, f: float) -> Vector2:
	var from: Vector2 = art.anchor("maglev_heavy", "spmt", 20)
	if f <= LANE[0]:
		return from + Vector2(8, 4) * (f - LANE[0])
	return from.lerp(art.anchor("maglev_heavy", "spmt", 36), (f - LANE[0]) / (LANE[1] - LANE[0]))


## Metres of the hall along the transporter's lane.
static func spmt_f(S: Dictionary, u: float) -> float:
	var stops: Dictionary = C9.HEAVY.stops
	var a := float(stops.get(String(S.get("at", "gantry")), stops.gantry)) / 1000.0 * M
	var b := float(stops.get(String(S.get("to", "")), stops.get(String(S.get("at", "gantry")), stops.gantry))) / 1000.0 * M
	return lerpf(a, b, u) if String(S.st) == "drive" else a


## Metres the heavy lift is above the strip: its `t` counts them in ticks.
static func jugg_up(L: Dictionary) -> float:
	return 0.0 if int(L.t) <= 0 else INF if int(L.total) <= 0 else 60.0 * float(L.t) / float(L.total)


# ---------------------------------------------------------------- units and the substation
## Sorted items of the view: [depth in tiles, Callable]. Vehicles and soldiers of the hall, vehicles on the cars, the substation.
static func items(ci: CanvasItem, _t: float, mod: Color) -> Array:
	var out: Array = []
	if seen.is_empty() or MagArt13._shared == null:
		return out
	for p in placed():
		out.append([(p.f + p.r) / M, _draw_unit.bind(ci, p, mod)])
	var key := sub_key(seen.sub)
	if key != "":
		out.append([(181.0 + 15.25) / M, _draw_sub.bind(ci, key, mod)])
	return out


## Every unit there is to draw: {unit, f, r, up (metres), face, car (its side hides the wheels), fade}.
static func placed() -> Array:
	var out: Array = []
	var now := _now()
	for u in seen.units:
		var at := unit_at(u.id, now) * M
		var up := at.z
		if int(u.raised) > 0:
			up = lift_up()
			if up >= RISE:
				continue
		var face := float(_units[u.id].face)
		if (u.units as Array).size() == 1:
			out.append({"unit": u.units[0], "f": at.x, "r": at.y, "up": up, "face": face, "car": false, "moving": (u.dir as Vector2) != Vector2.ZERO})
			continue
		var on := Vector2.from_angle(face)
		for i in (u.units as Array).size():      # a file of two
			var by := on * (-1.6 * float(i / 2)) + on.orthogonal() * (0.7 if i % 2 == 0 else -0.7)
			out.append({"unit": u.units[i], "f": at.x + by.x, "r": at.y + by.y, "up": up, "face": face, "car": false, "moving": (u.dir as Vector2) != Vector2.ZERO})
	for t in shown():
		var h := head(int(t.id))
		var r: float = MagArt13.TRACKS[String(_trains[int(t.id)].track).to_lower()]
		for i in range(1, (t.cars as Array).size()):
			var f := h - MagArt13.NOSE - MagArt13.GAP - MagArt13.HALF - CAR * float(i - 1)
			_riders(out, t.cars[i], f, r)
	for tab in seen.machines.tables:
		if not (tab.load as Dictionary).is_empty():
			var a1: bool = tab.id == "T1"
			_riders(out, tab.load, TABLE_F, lerpf(MagArt13.TRACKS["a1" if a1 else "a2"], MagArt13.TRACKS["h1" if a1 else "h2"], float(tab.way) / float(C9.TABLE_TICKS)))
	return out


static func _riders(out: Array, c: Dictionary, f: float, r: float) -> void:
	var n: int = (c.units as Array).size()
	if String(c.kind) != "vehicle" or f < 1.0 or f > 191.0:
		return
	for k in n:
		out.append({"unit": c.units[k], "f": f + (0.0 if n == 1 else 4.4 if k == 0 else -4.4), "r": r, "up": DECK_UP, "face": 0.0, "car": true, "moving": false})


static func _view(ci: CanvasItem):
	return ci if ci.has_method("current_floor") else ci.get_parent()


static func _floor():
	return load("res://presentation/view/maglev_floor13.gd")


static func _draw_unit(ci: CanvasItem, p: Dictionary, mod: Color) -> void:
	var view = _view(ci)
	var cell := Vector2(p.f, p.r) / M
	var pics: Dictionary = view.unit_pictures({"unit": p.unit, "cell": cell, "facing": p.face, "side": int(seen.owner), "z": float(p.up) * 9.8, "moving": bool(p.moving)}, true)
	if pics.is_empty():
		return
	var shape := clip(p, Rect2(pics.at, pics.size))
	for one in ([pics, pics.spin] if pics.has("spin") else [pics]):
		blit(ci, one, mod, shape)
	_draw_fronts(ci, p, Rect2(pics.at, pics.size), mod)
	var hp := float(p.unit.hp) / maxf(1.0, float(p.unit.max_hp))
	if hp < 0.999 and float(p.up) > -2.0:
		var bar: Vector2 = pics.anchor + Vector2(-11.0, (pics.sprite.offset as Vector2).y - 5.0)
		ci.draw_rect(Rect2(bar, Vector2(22, 3)), Color(0, 0, 0, 0.7))
		ci.draw_rect(Rect2(bar, Vector2(22.0 * hp, 3)), view.GREEN if hp > 0.5 else view.AMBER if hp > 0.25 else view.RED)


## The part of the plan in which a unit can be seen: [] everywhere; [Vector2.INF] nowhere (it is in an underpass). On a ramp only through the opening in the floor, on a car above its side.
static func clip(p: Dictionary, box: Rect2) -> PackedVector2Array:
	var F = _floor()
	if bool(p.car):
		var edge: Vector2 = F.px(Vector2(p.f, p.r + MagArt13.SIDE), SIDE_UP)
		var a := Vector2(box.position.x - 2.0, 0.0)
		var b := Vector2(box.end.x + 2.0, 0.0)
		a.y = edge.y + (a.x - edge.x) * 0.5
		b.y = edge.y + (b.x - edge.x) * 0.5
		return PackedVector2Array([Vector2(a.x, box.position.y - 40.0), Vector2(b.x, box.position.y - 40.0), b, a])
	if float(p.up) >= -0.05:
		return PackedVector2Array()
	for q in RAMPS:
		var R: Array = Plan._d().ramps[q[0]]
		var r := Rect2(R[0], R[1], R[2] - R[0], R[3] - R[1])
		r = Rect2(r.position / 1000.0 * M, r.size / 1000.0 * M)
		if p.f < r.position.x or p.f > r.end.x or p.r < r.position.y or p.r > r.end.y:
			continue
		var out := PackedVector2Array()
		var tall := maxf(0.0, 4.0 + float(p.up))      # what of it already stands above the floor
		for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]:
			out.append(F.px(c, RAIL_UP if c.y == r.end.y else 0.0))
			out.append(F.px(c, tall + 1.0))
		return Geometry2D.convex_hull(out)
	return PackedVector2Array([Vector2.INF])


static func blit(ci: CanvasItem, pic: Dictionary, mod: Color, shape: PackedVector2Array) -> void:
	var box := Rect2(pic.at, pic.size)
	if shape.is_empty():
		var sz: Vector2 = pic.size
		ci.draw_texture_rect(pic.texture, Rect2(pic.at + Vector2(sz.x, 0.0), Vector2(-sz.x, sz.y)) if bool(pic.flip) else box, false, mod)
		return
	if shape.size() < 3:
		return
	for poly in Geometry2D.intersect_polygons(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), shape):
		var uv := PackedVector2Array()
		for q in poly:
			var u: Vector2 = (q - box.position) / box.size
			uv.append(Vector2(1.0 - u.x, u.y) if bool(pic.flip) else u)
		if poly.size() >= 3:
			ci.draw_colored_polygon(poly, mod, uv, pic.texture)


## What stands before the unit is laid over it again: the crane, a train between it and the viewer, an arch, the module bridge.
static func fronts(p: Dictionary) -> Array:
	return FRONTS.filter(func(q): return p.f < q[1] and p.r < q[2] - (0.5 if q[1] == INF else 0.0)).map(func(q): return q[0])


static func _draw_fronts(ci: CanvasItem, p: Dictionary, box: Rect2, mod: Color) -> void:
	var F = _floor()
	var got: Dictionary = MagArt13._shared._memo.get("maglev", {}).get("out", {})
	if got.is_empty() or float(p.up) > RISE:
		return
	var at: Vector2 = F.corner("hall")
	var names := fronts(p)
	for s in got.get("spans", []):
		if names.has(s[0]):
			for i in range(int(s[1]), int(s[2])):
				_over(ci, got.pieces[i], at, box, mod, PackedVector2Array())
	if p.f < BRIDGE[1] and p.r < BRIDGE[3]:
		var beam := PackedVector2Array()
		for c in [[BRIDGE[0], BRIDGE[2]], [BRIDGE[1], BRIDGE[2]], [BRIDGE[1], BRIDGE[3]], [BRIDGE[0], BRIDGE[3]]]:
			beam.append(F.px(Vector2(c[0], c[1]), BRIDGE[4]))
			beam.append(F.px(Vector2(c[0], c[1]), BRIDGE[5]))
		beam = Geometry2D.convex_hull(beam)
		for i in int(got.empty):
			_over(ci, got.pieces[i], at, box, mod, beam)


static func _over(ci: CanvasItem, p: Array, at: Vector2, box: Rect2, mod: Color, shape: PackedVector2Array) -> void:
	var r := Rect2(at + Vector2(p[1]), Vector2(p[2].size))
	if not r.intersects(box):
		return
	var q := r.intersection(box)
	q = Rect2(q.position.floor(), (q.end.ceil() - q.position.floor())).intersection(r)
	var part := Rect2(Vector2(p[2].position) + q.position - r.position, q.size)
	if shape.is_empty():
		ci.draw_texture_rect_region(p[0], q, part, mod)
	else:
		var size: Vector2 = p[0].get_size()
		for poly in Geometry2D.intersect_polygons(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), shape):
			var uv := PackedVector2Array()
			for v in poly:
				uv.append((v - q.position + part.position) / size)
			if poly.size() >= 3:
				ci.draw_colored_polygon(poly, mod, uv, p[0])


# ---------------------------------------------------------------- the substation
## The picture of grid_art13 for a state of the substation; "" = in order in a match without the power grid: the approved floor shows it so.
static func sub_key(S: Dictionary) -> String:
	var hurt := "_hurt" if int(S.hp) < 50 else ""
	match String(S.st):
		"wrecked":
			return "repair_wreck" if bool(S.mending) else "wrecked"
		"tripped":
			return "trip" if hurt == "" and int(S.since) >= 0 and ticks() - float(S.since) < 24.0 else "tripped" + hurt
		"off":
			return "off" + hurt
		"cooling":
			return "cooling" + hurt
	if bool(S.mending):
		return "repair_%d" % clampi(int(S.hp) / 34, 0, 2)
	return "in" + hurt if int(S["in"]) > 0 else "out" + hurt if int(S.out) > 0 else "idle" + hurt if bool(S.grid) or int(S.hp) < 100 else ""


static func grid_art():
	return GridArt13.shared(MagArt13._shared.pool) if MagArt13._shared != null else null


## Once a frame, also while no terminal is open: takes in the substation's sheets that a worker has read, and lets go of those nobody draws.
static func tick_grid() -> void:
	if GridArt13._shared != null:
		GridArt13._shared.tick()


static func _draw_sub(ci: CanvasItem, key: String, mod: Color) -> void:
	var art = grid_art()
	if art == null or not art.keys("sub").has(key):
		return
	var since := float(seen.sub.since)
	art.draw(ci, "sub", key, art.frame_at("sub", key, (ticks() - maxf(0.0, since)) / 20.0), _floor().px(Vector2(181.0, 15.25)), 1.0, mod)
