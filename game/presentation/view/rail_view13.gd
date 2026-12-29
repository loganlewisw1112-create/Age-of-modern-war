extends RefCounted
## G13 slice 4 (LOG-03, LOG-04-R): the railway on the bunker screen. The station wing with its crane, signals, doors and freight lift, the hub floor with
## its yard, the lift's shaft on the floors between, and the trains standing in them and running in and out of their tunnel mouths.
## look() reads the world into plain data once a tick; everything drawn comes from that and from this object's own eased numbers. Nothing is written back.
##
## The simulation knows a train at a berth or somewhere in a link. The stretch between the two is a picture only: RUN_IN below.
## Art: assets/art/g13_rail (docs/g13/rail/IMPORT.md): a prop stands at iso(room origin) - pivot, its sort key is origin.x + origin.y + key.

const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Lift13 = preload("res://sim/systems/lift13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const ROOT := "res://assets/art/g13_rail/"
const PPM := 9.8                 # pixels a metre
const FLOOR_M := 7.35            # metres between two floors
const GAP := 3.5                 # tiles, middle to middle of two coupled cars
const ORIGIN := Vector2(-6, 3)   # the station wing on its floor
const RUN_IN := 16.0             # tiles of link over which a train slows down to its berth
const SEE := 34.0                # tiles before or after the berth in which a train can still show a car
const HUB_FRONT := 18.2          # x of the first car's middle at a stand
const SLOT := 6.25               # y (station) of the car under the crane and before the platform
const SLOT_UP := 2.75
const FADE := 1.7                # tiles over which a car is lost to sight in a tunnel
const GATE_S := 1.6              # seconds a gate, a car's sides or its deck takes
const HOLD_TICKS := 18           # the lift waits this long with its load before it moves (picture only)

static var _man: Dictionary = {}

var t := 0.0                     # seconds of the picture
var work_t := 0.0                # the same, standing still without power
var data: Dictionary = {}        # the last look()
var picks: Array = []            # [Rect2 in the view's own pixels, {kind, id}], back to front, filled while drawing
var _mem: Dictionary = {}        # "bunker/train" -> eased numbers of one train here
var _ride: Dictionary = {}       # unit id -> 0 on its car or deck .. 1 at the platform point
var _ease: Dictionary = {}       # name -> eased 0..1 (gates, door, blades)
var _lift := {}                  # {from, to, at, dur, tick}
var _seen_tick := -1
var _where := ""


# ---------------------------------------------------------------- art
static func man() -> Dictionary:
	if _man.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
		_man = parsed if parsed is Dictionary else {}
	return _man


static func prop(room: String, name: String) -> Dictionary:
	return man().get("rooms", {}).get(room, {}).get("props", {}).get(name, {})


static func car_spec(type: String) -> Dictionary:
	return man().get("vehicles", {}).get("a_g13_rail_" + type, {})


## Every sheet a train draws with, asked for ahead on the worker pool.
static func warm() -> void:
	var rels: Array = []
	for type in ["engine", "armour", "freight", "vehicle"]:
		var s := car_spec(type)
		if s.is_empty():
			continue
		for rec in [s] + (s.get("sheets", {}) as Dictionary).values():
			for k in ["file", "mask"]:
				if (rec as Dictionary).has(k) and not String(rec[k]).contains("_hull"):
					rels.append(ROOT + String(rec[k]))
	ArtCatalog.prefetch_sheets(rels)


## The frame `name` of a car for a row as its own texture, in the side's colour; null for a frame it does not have.
static func car_tex(type: String, name: String, row: int, col: Color) -> Texture2D:
	var s := car_spec(type)
	for rec in [s] + (s.get("sheets", {}) as Dictionary).values():
		var i: int = (rec.get("frames", []) as Array).find(name)
		if i >= 0:
			return ArtCatalog._frame(ROOT + String(rec.file), ROOT + String(rec.mask) if rec.has("mask") else "", col, int(s.fw), int(s.fh), i, row)
	return null


# ---------------------------------------------------------------- what the world says (pure: a copy, nothing kept of the world)
static func on(w) -> bool:
	return w != null and Rail13.on(w)


static func station_work(floor: Dictionary) -> Dictionary:
	for work in floor.get("works", []):
		if String(work.get("template", "")) == "station":
			return work
	return {}


## The station's own art stands there: the wing is dug out.
static func station_shown(floor: Dictionary) -> bool:
	return String(station_work(floor).get("state", "")) in ["fitting", "done"]


static func is_hub(floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("type", "")) == "hub"


## Hall wall pieces of the west wall that the rail art replaces on this floor (y).
static func wall_gap(floor: Dictionary) -> Array:
	if is_hub(floor):
		return [6, 7, 8]
	return range(3, 12) if station_shown(floor) else []


## The mouth a link leaves a bunker by: -1 the north (hub: west) one, +1 the south (hub: east) one. By link id, so it never changes under a train.
static func side_of(w, bunker: int, link_id: int) -> int:
	var tracks: Dictionary = w.sys_state.rail13.tracks
	var ids: Array = tracks.keys().filter(func(i): return int(tracks[i].a) == bunker or int(tracks[i].b) == bunker)
	ids.sort()
	return -1 if ids.find(link_id) % 2 == 0 else 1


## How far a train stands from its berth when it is `d` tiles inside the link: it brakes evenly over the last RUN_IN tiles (picture only).
static func run_in(d: float) -> float:
	return d * d / (2.0 * RUN_IN) if d < RUN_IN else d - RUN_IN * 0.5


static func _unit(u: Dictionary) -> Dictionary:
	var out := {"id": int(u.id), "def": String(u.def), "hp": int(u.get("hp", 1)), "max_hp": int(u.get("max_hp", 1)), "pos": u.get("pos", Vector2.ZERO)}
	if u.has("design13"):   # slice 7: the packages seen on it
		out["kits13"] = preload("res://sim/render_snap.gd").look13(u)
	return out


static func _train(w, t: Dictionary) -> Dictionary:
	var cars: Array = []
	for c in t.cars:
		cars.append({"type": String(c.type), "goods": Trains13.total(c.goods), "unit": {} if (c.vehicle as Dictionary).is_empty() else _unit(c.vehicle)})
	return {"id": int(t.id), "cars": cars, "state": String(t.state), "owner": int(t.owner), "ticks": int(t.ticks), "reason": String(t.get("reason", "")),
		"hurt": 1.0 - float(t.get("hp", 1)) / maxf(1.0, float(t.get("max_hp", 1))), "place": "", "d": 0.0, "side": 0, "out": false}


## Everything the railway shows on floor `index` of bunker `e`: {bunker, floor_id, tick, power, look, station, hub, lift, shaft, trains}.
static func look(w, e: Dictionary, index: int) -> Dictionary:
	var out := {"bunker": int(e.id), "floor_id": -1, "tick": int(w.tick), "power": U.bunker_has_power(w, e), "wear": "", "station": {}, "hub": {}, "lift": {}, "shaft": false, "trains": []}
	var floors: Array = e.get("understrike_floors", [])
	if index < 0 or index >= floors.size() or not on(w):
		return out
	var floor: Dictionary = floors[index]
	var rail: Dictionary = w.sys_state.rail13
	var b := int(e.id)
	out.floor_id = int(floor.id)
	var left := int(floor.get("repair_ticks", 0))
	if left * 2 > U.SECTOR_REPAIR_TICKS:
		out.wear = "ruin"
	elif left > 0 or float(e.get("hp", 1)) < 0.5 * float(e.get("max_hp", 1)):
		out.wear = "damaged"
	var work := station_work(floor)
	var st: Dictionary = rail.stations.get(b, {})
	var here := not st.is_empty() and int(st.floor_id) == int(floor.id)
	if not work.is_empty():
		var total := float(Works.template_def("station").fit_ticks)
		out.station = {"state": String(work.state), "done": 1.0 - float(work.get("fit_ticks", 0)) / maxf(1.0, total), "open": here and Rail13.station_shut(w, st) == ""}
	if is_hub(floor):
		var room: Dictionary = floor.room
		out.hub = {"done": 1.0 - clampf(float(room.get("remaining_ticks", 0)) / float(C4.HUB_FLOOR.ticks), 0.0, 1.0), "building": int(room.get("remaining_ticks", 0)) > 0, "open": Rail13.hub_open(w, b)}
	var lift: Dictionary = rail.lifts.get(b, {})
	if not lift.is_empty() and not st.is_empty():
		var bottom := 0
		for i in floors.size():
			if int(floors[i].id) == int(st.floor_id):
				bottom = i
		out.shaft = index < bottom
		out.lift = {"state": String(lift.state), "up": bool(lift.up), "depth": Lift13.depth(w, lift), "units": (lift.units as Array).map(_unit), "above": bottom - index,
			"height": (bottom + 1) * FLOOR_M, "ticks": (bottom + 1) * 60, "brake": int(lift.brake) > 0}
	if not here and out.hub.is_empty():
		return out
	for id in Rail13.sorted(rail.trains):
		var tr: Dictionary = rail.trains[id]
		if String(tr.get("kind", "")) == "maglev":   # slice 9: maglev_link13 and maglev_floor13 draw those
			continue
		var rec := _train(w, tr)
		if int(tr.lk) < 0:
			if int(tr.at) != b:
				continue
			rec.place = String(tr.berth)
		else:
			var track: Dictionary = rail.tracks.get(int(tr.lk), {})
			if track.is_empty() or (int(track.a) != b and int(track.b) != b):
				continue
			var at_a := int(track.a) == b
			rec.d = float(tr.pos) / 1000.0 if at_a else float(track.length) - float(tr.pos) / 1000.0
			rec.out = (int(tr.dir) > 0) == at_a
			rec.side = side_of(w, b, int(tr.lk))
			if rec.out:
				rec.place = "home" if int(tr.get("from_home", -1)) == b else "visitor" if int(tr.get("from_visit", -1)) == b else "hub"
			else:   # on its way here: to the platform it is bound for, else through the hub
				rec.place = "hub" if Trains13._target(tr) != b else "home" if int(tr.home) == b else "visitor"
		if rec.d > SEE + 8.0 or (String(rec.place) == "hub") != (not out.hub.is_empty()) or (String(rec.place) != "hub" and not here):
			continue
		out.trains.append(rec)
	return out


# ---------------------------------------------------------------- the eased picture
static func _to(from: float, goal: float, step: float) -> float:
	return move_toward(from, goal, step)


func _eased(name: String, goal: float, dt: float, seconds := GATE_S) -> float:
	_ease[name] = _to(float(_ease.get(name, goal)), goal, dt / seconds)
	return float(_ease[name])


## One look at the world, at most one a tick. Also called at every hand-over between two steps: at a high speed no whole frame is free.
func read(w, e: Dictionary, index: int) -> void:
	if w == null or e.is_empty():
		return
	var where := "%d/%d" % [int(e.id), index]
	if where == _where and int(w.tick) == _seen_tick:
		return
	data = look(w, e, index)
	_seen_tick = int(w.tick)
	if where != _where:   # another floor: as it is, no easing from the last one's numbers
		_where = where
		for d in [_mem, _ride, _ease, _lift]:
			(d as Dictionary).clear()


## Reads the world when it is free, then moves every eased number on by `dt` seconds. Call once a frame.
func step(w, e: Dictionary, index: int, free: bool, dt: float) -> void:
	t += dt
	if e.is_empty():
		data = {}
		return
	if free:
		read(w, e, index)
	if data.is_empty() or _where != "%d/%d" % [int(e.id), index]:   # nothing read of this floor yet
		data = {}
		return
	if bool(data.power):
		work_t += dt
	_step_lift(dt)
	var live := {}
	for tr in data.trains:
		live[int(tr.id)] = true
		_step_train(tr, dt)
	for id in _mem.keys():
		if not live.has(id):
			_mem.erase(id)
	var near := {-1: false, 1: false}
	for tr in data.trains:
		var m: Dictionary = _mem[int(tr.id)]
		if absf(float(m.off)) > 0.05 or float(m.off_goal) > 0.05:
			near[int(m.side)] = true
		for i in (tr.cars as Array).size():   # a car stands in the mouth: its gate stays up
			var p := car_at(tr, i)
			if String(tr.place) == "hub":
				near[-1] = near[-1] or p.x < 2.2
			else:
				near[-1] = near[-1] or p.y < 2.0
				near[1] = near[1] or p.y > 7.0
	for s in near:
		_eased("gate%d" % s, 1.0 if near[s] else 0.0, dt)


## Smooth between the simulation's ticks: a straight line from what is shown to what the last tick said, over the time a tick takes.
static func _follow(m: Dictionary, key: String, goal: float, tick: int, now: float, jump: float) -> float:
	var g := key + "_goal"
	if not m.has(key) or absf(goal - float(m[key])) > jump:
		m[key] = goal
		m[g] = goal
		m[key + "_from"] = goal
		m[key + "_at"] = now
		m[key + "_dur"] = 0.05
		m[key + "_tick"] = tick
		return goal
	if int(m[key + "_tick"]) != tick:
		m[key + "_from"] = m[key]
		m[key + "_dur"] = clampf(now - float(m[key + "_at"]), 0.016, 0.25)
		m[key + "_at"] = now
		m[key + "_tick"] = tick
		m[g] = goal
	m[key] = lerpf(float(m[key + "_from"]), float(m[g]), clampf((now - float(m[key + "_at"])) / float(m[key + "_dur"]), 0.0, 1.0))
	return float(m[key])


func _step_train(tr: Dictionary, dt: float) -> void:
	var m: Dictionary = _mem.get(int(tr.id), {})
	var fresh := m.is_empty()
	_mem[int(tr.id)] = m
	var hub := String(tr.place) == "hub"
	var goal := 0.0
	if hub:
		goal = float(tr.d) if tr.out else -float(tr.d)
	else:
		goal = run_in(float(tr.d))
	if fresh or (int(tr.side) != 0 and not tr.out):   # it comes in engine first: the engine stands away from the mouth it came by
		var s := int(tr.side) if int(tr.side) != 0 else -1
		m["eng"] = -s if not (tr.out and not hub) else s
		m["in_side"] = s
	if int(tr.side) != 0:
		m["side"] = int(tr.side)
	elif not m.has("side"):
		m["side"] = -1
	m["back"] = hub and tr.out and int(tr.side) == int(m.in_side)   # out by the mouth it came in by: it backs out
	if hub and tr.out and not fresh and int(m.get("road", -1)) < 0:
		m["road"] = 1
	var before := float(m.get("off", goal))
	_follow(m, "off", goal, int(data.tick), t, 6.0)
	var standing := float(tr.d) == 0.0
	# the car being worked draws up to the platform
	if not hub:
		var want := SLOT if int(m.eng) > 0 else SLOT_UP
		var i := _worked(tr)
		if i >= 0:
			want = SLOT + float(m.eng) * GAP * i
		if fresh or not m.has("ref"):
			m["ref"] = want
		elif standing:
			m["ref"] = _to(float(m.ref), want, 1.4 * dt)
	elif not m.has("road") or int(m.road) < 0:
		m["road"] = _free_road(int(tr.id))
	m["speed"] = 0.0 if dt <= 0.0 else (float(m.off) - before) / dt
	var works := standing and String(tr.state) in ["loading", "unloading", "boarding"]
	m["sides"] = _to(float(m.get("sides", 1.0 if works else 0.0)), 1.0 if works else 0.0, dt / GATE_S)
	var turns: bool = standing and (String(tr.state) == "boarding" or (String(tr.state) == "unloading" and (tr.cars as Array).any(func(c): return not (c.unit as Dictionary).is_empty())))
	m["swing"] = _to(float(m.get("swing", 0.0)), 1.0 if turns else 0.0, dt / GATE_S)
	var first := true
	for c in tr.cars:
		if (c.unit as Dictionary).is_empty():
			continue
		var id := int(c.unit.id)
		var off_soon: bool = first and String(tr.state) == "unloading" and int(tr.ticks) <= 24 and String(tr.reason) == ""
		first = false
		if not _ride.has(id):
			_ride[id] = 1.0 if not fresh and String(tr.state) in ["boarding", "loading"] else 0.0
		_ride[id] = _to(float(_ride[id]), 1.0 if off_soon else 0.0, dt / 1.2)


## The car the platform works on: the first one with goods or a vehicle to move, -1 for none.
static func _worked(tr: Dictionary) -> int:
	if not String(tr.state) in ["loading", "unloading", "boarding"]:
		return -1
	for i in (tr.cars as Array).size():
		var c: Dictionary = tr.cars[i]
		if String(tr.state) == "boarding" and String(c.type) == "vehicle" and (c.unit as Dictionary).is_empty():
			return i
		if String(tr.state) != "boarding" and (int(c.goods) > 0 or not (c.unit as Dictionary).is_empty()):
			return i
	for i in (tr.cars as Array).size():
		if String(tr.cars[i].type) in ["freight", "vehicle"]:
			return i
	return -1


func _free_road(id: int) -> int:
	var taken: Array = []
	for k in _mem:
		if int(k) != id and _mem[k].has("road"):
			taken.append(int(_mem[k].road))
	for r in [1, 0, 2, 3]:   # track 2 runs straight in from the mouth
		if not taken.has(r):
			return r
	return 1


## Middle of car `i` of a train: station tiles for a berth, hall tiles for the hub. z of the result: its heading.
func car_at(tr: Dictionary, i: int) -> Vector3:
	var m: Dictionary = _mem.get(int(tr.id), {})
	if m.is_empty():
		return Vector3.ZERO
	if String(tr.place) == "hub":
		var x := HUB_FRONT - GAP * i
		if bool(m.back):
			x -= float(m.off)
		else:
			x += float(m.off)
		var east: bool = int(m.in_side) > 0   # it came in by the east mouth: the same picture the other way round
		var hx := 20.0 - x if east else x
		var yy := road_at(int(m.road), hx)
		var ang := yy.y
		return Vector3(hx, yy.x, ang + PI if east else ang)
	var bx := float(man().rooms.station.track_x[String(tr.place)])
	return Vector3(bx, float(m.ref) - float(m.eng) * GAP * i + float(m.side) * float(m.off), PI * 0.5 * float(m.eng))


## Height (y) and heading of a hub road at x.
static func road_at(road: int, x: float) -> Vector2:
	var line: Array = man().rooms.hub.roads[clampi(road, 0, 3)]
	for k in range(1, line.size()):
		var a := Vector2(line[k - 1][0], line[k - 1][1])
		var b := Vector2(line[k][0], line[k][1])
		if x <= b.x or k == line.size() - 1:
			return Vector2(lerpf(a.y, b.y, clampf((x - a.x) / maxf(0.001, b.x - a.x), 0.0, 1.0)), (b - a).angle())
	return Vector2(8.4, 0.0)


## The lift's shown depth: it waits for its last vehicle, then leaves and arrives softly; never past what the simulation says at the ends.
static func lift_show(p: float, ticks: int) -> float:
	var hold := float(HOLD_TICKS) / maxf(1.0, float(ticks))
	return smoothstep(0.0, 1.0, clampf((p - hold) / (1.0 - hold), 0.0, 1.0))


func _step_lift(dt: float) -> void:
	var l: Dictionary = data.lift
	if l.is_empty():
		return
	var goal := float(l.depth)
	if String(l.state) in ["moving", "leaving"]:
		goal = 1.0 - lift_show(1.0 - goal, int(l.ticks)) if l.up else lift_show(goal, int(l.ticks))
	var was := float(_lift.get("z", goal))
	if String(l.state) == "boarding" and absf(goal - was) > 0.0:   # sent for from the other end: it runs there empty, it never jumps
		_lift["z"] = _to(was, goal, dt / (float(l.ticks) / 40.0))
		_lift["z_goal"] = _lift.z
		_lift["z_from"] = _lift.z
		_lift["z_tick"] = int(data.tick)
		_lift["z_at"] = t
		_lift["z_dur"] = 0.05
	else:
		_follow(_lift, "z", goal, int(data.tick), t, 2.0)
	_lift["moving"] = absf(float(_lift.z) - was) > 0.00001
	for i in (l.units as Array).size():
		var id := int(l.units[i].id)
		if not _ride.has(id):
			_ride[id] = 1.0 if String(l.state) in ["boarding", "moving"] and was == float(_lift.z) else 0.0
		_ride[id] = _to(float(_ride[id]), 0.0, dt / 0.9)


func lift_level() -> bool:
	return not bool(_lift.get("moving", false)) and absf(float(_lift.get("z", 0.0)) - 1.0) < 0.002


# ---------------------------------------------------------------- drawing helpers
static func iso(x: float, y: float, z := 0.0) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0 - z)


static func _strip(ci: CanvasItem, room: String, name: String, frame: int, origin: Vector2, mod: Color, lift := 0.0, cut := 0.0) -> void:
	var p := prop(room, name)
	if p.is_empty():
		return
	var tex: Texture2D = ArtCatalog._texture(ROOT + String(p.file))
	if tex == null:
		return
	var fw := float(p.w)
	var fh := float(p.h)
	var at := iso(origin.x, origin.y, lift) - Vector2(p.pivot[0], p.pivot[1])
	ci.draw_texture_rect_region(tex, Rect2(at, Vector2(fw, fh - cut)), Rect2(clampi(frame, 0, int(p.get("frames", 1)) - 1) * fw, 0, fw, fh - cut), mod)


## A picture cut by a polygon.
static func _cut(ci: CanvasItem, tex: Texture2D, src: Rect2, dst: Rect2, clip: PackedVector2Array, cols: Callable, flip := false) -> void:
	var q := PackedVector2Array([dst.position, Vector2(dst.end.x, dst.position.y), dst.end, Vector2(dst.position.x, dst.end.y)])
	var ts := tex.get_size()
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(q, clip):
		if poly.size() < 3 or Geometry2D.triangulate_polygon(poly).is_empty():
			continue
		var uv := PackedVector2Array()
		var col := PackedColorArray()
		for p in poly:
			var k := (p - dst.position) / dst.size
			if flip:
				k.x = 1.0 - k.x
			uv.append((src.position + k * src.size) / ts)
			col.append(cols.call(p))
		ci.draw_polygon(poly, col, uv, tex)


## The window through which a car on the track line shows, in pixels: `m` +1 for the north mouth (the tunnel lies to the right), -1 for the west one.
## `foot` is the track's middle in the plane of the mouth. All of the car before the wall, and the part behind it that shows through the arch.
static func mouth_window(foot: Vector2, m: int, inner: float, outer: float) -> PackedVector2Array:
	var big := 2000.0
	var out := PackedVector2Array([Vector2(-big, -big), Vector2(inner * 32.0, -big)])
	var mid := (inner + outer) * 0.5
	var half := (outer - inner) * 0.5
	for i in 11:
		var a := PI - PI * i / 10.0
		var u := mid + cos(a) * half
		out.append(Vector2(u * 32.0, u * 16.0 - (3.4 + sin(a) * 2.95) * PPM))
	out.append(Vector2(outer * 32.0, outer * 16.0))
	out.append(Vector2(big, big * 0.5))
	out.append(Vector2(big, big))
	out.append(Vector2(-big, big))
	for i in out.size():
		out[i] = foot + Vector2(out[i].x * m, out[i].y)
	return out


## One picture of a car or of what stands on it, lost to sight in the tunnels. `along`: the car's place on its track; near: the mouth in the wall, far: the open cut end.
func _in_tunnel(ci: CanvasItem, tex: Texture2D, dst: Rect2, tr_x: float, along: float, hub: bool, flip: bool, mod: Color) -> void:
	var far := 20.0 if hub else 9.0
	var src := Rect2(Vector2.ZERO, tex.get_size())
	if along > 2.6 and along < far - 2.0:
		if flip:
			ci.draw_texture_rect(tex, Rect2(dst.position + Vector2(dst.size.x, 0), Vector2(-dst.size.x, dst.size.y)), false, mod)
		else:
			ci.draw_texture_rect(tex, dst, false, mod)
		return
	if along <= 2.6:
		if along < -FADE - 2.0:
			return
		var foot := iso(0.0, tr_x) if hub else iso(ORIGIN.x + tr_x, ORIGIN.y)
		var m := -1 if hub else 1
		var lo := (6.2 if hub else 0.12) - tr_x
		var hi := (9.0 if hub else 2.9) - tr_x
		# depth behind the wall is linear across the screen: s = tiles behind the mouth along the track
		var win := mouth_window(foot, m, maxf(lo, -0.62), hi)
		for part in [[-99.0, 0.0], [0.0, FADE * 0.5], [FADE * 0.5, FADE]]:
			var x0: float = foot.x + float(part[0]) * 32.0 * m
			var x1: float = foot.x + float(part[1]) * 32.0 * m
			var band := Rect2(minf(x0, x1), dst.position.y, absf(x1 - x0), dst.size.y).intersection(dst)
			if band.size.x < 0.5:
				continue
			var k0 := (band.position - dst.position) / dst.size
			if flip:
				k0.x = 1.0 - k0.x - band.size.x / dst.size.x
			var bsrc := Rect2(k0 * src.size, band.size / dst.size * src.size)
			_cut(ci, tex, bsrc, band, win, func(p: Vector2) -> Color:
				var s := clampf((p.x - foot.x) * m / 32.0 / FADE, 0.0, 1.0)
				return Color(mod.r * (1.0 - s), mod.g * (1.0 - s), mod.b * (1.0 - s), mod.a), flip)
		return
	# the far end lies open in the cut rock: the car fades out along its track
	if along > far + FADE + 2.0:
		return
	var end := iso(20.0, tr_x) if hub else iso(ORIGIN.x + tr_x, ORIGIN.y + 9.0)
	var d := 1.0 if hub else -1.0
	for part in [[-99.0, -0.3], [-0.3, FADE - 0.3]]:
		var x0: float = end.x + float(part[0]) * 32.0 * d
		var x1: float = end.x + float(part[1]) * 32.0 * d
		var band := Rect2(minf(x0, x1), dst.position.y, absf(x1 - x0), dst.size.y).intersection(dst)
		if band.size.x < 0.5:
			continue
		var full := PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)])
		var k0 := (band.position - dst.position) / dst.size
		if flip:
			k0.x = 1.0 - k0.x - band.size.x / dst.size.x
		_cut(ci, tex, Rect2(k0 * src.size, band.size / dst.size * src.size), band, full, func(p: Vector2) -> Color:
			return Color(mod.r, mod.g, mod.b, mod.a * (1.0 - clampf(((p.x - end.x) * d / 32.0 + 0.3) / FADE, 0.0, 1.0))), flip)


## A car with its goods or its vehicle.
func _draw_car(v, tr: Dictionary, i: int, dark: Color) -> void:
	var p := car_at(tr, i)
	var hub := String(tr.place) == "hub"
	var at := Vector2(p.x, p.y) if hub else ORIGIN + Vector2(p.x, p.y)
	var along := p.x if hub else p.y
	var across := p.y if hub else p.x
	var far := 20.0 if hub else 9.0
	if along < -FADE - 2.0 or along > far + FADE + 2.0:
		return
	var m: Dictionary = _mem[int(tr.id)]
	var c: Dictionary = tr.cars[i]
	var type := String(c.type)
	var spec := car_spec(type)
	if spec.is_empty():
		return
	var row := posmod(roundi(p.z / (TAU / 16.0)), 16)
	var col: Color = v.mv.team_color(int(tr.owner)) if v.mv is Object and v.mv.has_method("team_color") else Color(0.5, 0.7, 0.9)
	var origin := iso(at.x, at.y) - Vector2(spec.pivot[0], spec.pivot[1])
	var dst := Rect2(origin, Vector2(float(spec.fw), float(spec.fh)))
	var name := "idle"
	var running := absf(float(m.speed)) > 0.05
	if running:   # wheels follow the way really shown
		var way := along * (1.0 if cos(p.z) + sin(p.z) > 0.0 else -1.0)
		var per: float = maxf(0.05, float(spec.get("anim61", {}).get("move12_tile", 0.4)))
		name = "move12_%d" % posmod(int(floor(way / per * 8.0)), 8)
	elif float(tr.hurt) > 0.66:
		name = "damaged_heavy"
	elif float(tr.hurt) > 0.33:
		name = "damaged_light"
	var open := type == "freight" and float(m.sides) > 0.05
	if open:
		name = "sides_%d" % clampi(int(float(m.sides) * 3.99), 0, 3)
	var swing := float(m.swing) if type == "vehicle" else 0.0
	if swing > 0.02:
		name = "swing_%d" % clampi(int(swing * 4.99), 0, 4)
	var pics: Array = [car_tex(type, name, row, col)]
	if type == "freight" and int(c.goods) > 0:
		pics.append(car_tex(type, ("loadopen_%02d" if float(m.sides) > 0.75 else "load_%02d") % clampi(ceili(float(c.goods) / 75.0) * 3, 3, 24), row, col))
	for tex in pics:
		if tex != null:
			_in_tunnel(v, tex, dst, across, along, hub, false, dark)
	if type == "engine" and int(tr.hurt * 100) < 66:
		var sp: Dictionary = spec.get("spin12", {})
		if not sp.is_empty():
			var fan := ArtCatalog._frame(ROOT + String(sp.file), "", Color.WHITE, int(spec.fw), int(spec.fh), int(t * (24.0 if running else 10.0)) % int(sp.n), row)
			_in_tunnel(v, fan, dst, across, along, hub, false, dark)
	picks.append([dst.grow(-20.0), {"kind": "train", "id": int(tr.id)}])
	if type != "vehicle" or (c.unit as Dictionary).is_empty():
		return
	var ride := float(_ride.get(int(c.unit.id), 0.0))
	var faces := p.z - swing * PI * 0.5 * (1.0 if sin(p.z) > 0.0 else -1.0)   # the turned deck points at the platform (+x)
	var cell := at.lerp(C4.TRAIN_POINT, ride)
	var pic: Dictionary = v.unit_pictures({"unit": c.unit, "cell": cell, "facing": faces, "side": int(tr.owner), "z": 9.0 * (1.0 - ride), "moving": ride > 0.0 and ride < 1.0}, true)
	if pic.is_empty():
		return
	_in_tunnel(v, pic.texture, Rect2(pic.at, pic.size), across, along, hub, bool(pic.flip), dark)
	if pic.has("spin"):
		_in_tunnel(v, pic.spin.texture, Rect2(pic.spin.at, pic.spin.size), across, along, hub, false, dark)
	if pic.has("kit"):
		_in_tunnel(v, pic.kit.texture, Rect2(pic.kit.at, pic.kit.size), across, along, hub, false, dark)
	if swing < 0.02 and ride <= 0.0:
		var lash := car_tex("vehicle", "lash_3", row, col)
		if lash != null:
			_in_tunnel(v, lash, dst, across, along, hub, false, dark)


# ---------------------------------------------------------------- the floor pass
func draw_ground(v, floor: Dictionary, dark: Color) -> void:
	if data.is_empty() or int(data.floor_id) != int(floor.get("id", -2)):
		return
	var ci: CanvasItem = v._ci
	var wear := String(data.wear)
	var light: Color = dark if wear != "" or floor.has("occupied_by") else Color.WHITE   # the dark pictures are dark already
	if not (data.station as Dictionary).is_empty() and String(data.station.state) in ["fitting", "done"]:
		var name := "ground"
		if String(data.station.state) == "fitting":
			name = "stage_dig" if float(data.station.done) < 0.33 else "stage_shell" if float(data.station.done) < 0.66 else "stage_fit"
			light = dark
		elif wear != "":
			name = "ground_" + wear
		elif not data.power:
			name = "ground_dark"
		_strip(ci, "station", name, 0, ORIGIN, light)
		if String(data.station.state) == "done" and wear != "ruin":
			_strip(ci, "station", "gate_n", int(float(_ease.get("gate-1", 0.0)) * 5.0 + 0.01), ORIGIN, dark)
	if not (data.hub as Dictionary).is_empty():
		var name := "ground"
		if data.hub.building:
			name = "stage_prep" if float(data.hub.done) < 0.5 else "stage_bed"
			light = dark
		elif wear != "":
			name = "ground_" + wear
		elif not data.power:
			name = "ground_dark"
		_strip(ci, "hub", name, 0, Vector2.ZERO, light)
		if not data.hub.building and wear != "ruin":
			for id in ["w1", "w2", "m1", "m2", "e1", "e2"]:
				_strip(ci, "hub", "blades_" + id, int(_blade(id) * 3.0 + 0.01), Vector2.ZERO, dark)


## 0 straight .. 1 set to the side: only for the train that runs over it.
func _blade(id: String) -> float:
	var goal := 0.0
	for tr in data.trains:
		var road := int(_mem.get(int(tr.id), {}).get("road", 1))
		if (id == "w1" and road >= 2) or (id == "w2" and road == 3):
			goal = 1.0
	return _eased("b" + id, goal, 0.016, 0.5)


# ---------------------------------------------------------------- the sorted pass
func add_items(v, floor: Dictionary, items: Array, dark: Color) -> void:
	picks.clear()
	if data.is_empty() or int(data.floor_id) != int(floor.get("id", -2)):
		return
	if String(data.station.get("state", "")) == "done":
		_station_items(v, items, dark)
	if not (data.hub as Dictionary).is_empty() and not data.hub.building:
		_hub_items(v, items, dark)
	if data.shaft and not (data.lift as Dictionary).is_empty():
		_shaft_items(v, items, dark)
	for tr in data.trains:
		var hub := String(tr.place) == "hub"
		for i in (tr.cars as Array).size():
			var p := car_at(tr, i)
			var key := 20.0 + (p.y - 6.0) + p.x * 0.01 if hub else ORIGIN.x + ORIGIN.y + p.x + p.y - (1.0 if String(tr.place) == "home" else 0.0)
			items.append([key, _draw_car.bind(v, tr, i, dark)])


func _put(items: Array, v, room: String, name: String, frame: int, origin: Vector2, mod: Color, lift := 0.0, cut := 0.0, shift := Vector2.ZERO, key := -1.0) -> void:
	var p := prop(room, name)
	if p.is_empty():
		return
	items.append([origin.x + origin.y + (key if key >= 0.0 else float(p.key)), _strip.bind(v, room, name, frame, origin + shift, mod, lift, cut)])


## A cycle's numbers at `at` 0..1 (keys [time, a, b, c, frame]; the frame holds until its next key).
static func cycle(keys: Array, at: float) -> Array:
	for k in range(1, keys.size()):
		if at <= float(keys[k][0]):
			var a: Array = keys[k - 1]
			var b: Array = keys[k]
			var s := smoothstep(0.0, 1.0, (at - float(a[0])) / maxf(0.0001, float(b[0]) - float(a[0])))
			return [lerpf(a[1], b[1], s), lerpf(a[2], b[2], s), lerpf(a[3], b[3], s), int(a[4])]
	var z: Array = keys[-1]
	return [z[1], z[2], z[3], int(z[4])]


func _station_items(v, items: Array, dark: Color) -> void:
	if String(data.wear) == "ruin":
		return
	var o := ORIGIN
	var power := bool(data.power)
	var lamp := 2 if not power else 1 if float(_ease.get("gate-1", 0.0)) > 0.9 else 0
	_put(items, v, "station", "signal_n", lamp, o, dark)
	_put(items, v, "station", "signal_s", 2 if not power else 1 if float(_ease.get("gate1", 0.0)) > 0.9 else 0, o, dark)
	_put(items, v, "station", "booth" if power else "booth_dark", int(work_t * 4.0) % 4, o, dark if power else Color.WHITE)
	_put(items, v, "station", "runway", 0, o, dark)
	_put(items, v, "station", "gate_s", int(float(_ease.get("gate1", 0.0)) * 5.0 + 0.01), o, dark)
	_put(items, v, "station", "near", 0, o, dark)
	# the crane: it works a goods car, else it waits over the lay-down place
	var spec: Dictionary = man().rooms.station
	var cyc: Dictionary = spec.crane_cycle
	var busy: Dictionary = {}
	for tr in data.trains:
		var i := _worked(tr)
		if i >= 0 and String(tr.state) in ["loading", "unloading"] and String(tr.cars[i].type) == "freight" and float(_mem[int(tr.id)].sides) >= 1.0:
			busy = tr
	var c: Array = cycle(cyc.keys, 0.0)
	if not busy.is_empty():
		var at := fmod(work_t, float(cyc.s)) / float(cyc.s)
		c = cycle(cyc.keys, at if String(busy.state) == "unloading" else 1.0 - at)
		_ease["cx"] = float(spec.track_x[String(busy.place)])
		if float(c[1]) < 2.6:   # over the car: the one of the train being worked
			c[1] = lerpf(float(_ease.cx), float(c[1]), clampf((float(c[1]) - 2.2) / 1.7, 0.0, 1.0))
	c[0] = _soft("cy", c[0])
	c[1] = _soft("ct", c[1])
	c[2] = _soft("cz", c[2])
	var bridge := prop("station", "crane_bridge")
	var trolley := prop("station", "crane_trolley")
	var grab := prop("station", "crane_grab")
	_put(items, v, "station", "crane_bridge", 0, o, dark, 0.0, 0.0, Vector2(0.0, float(c[0]) - float(bridge.at[1])))
	_put(items, v, "station", "crane_trolley", int(work_t * 10.0) % 4 if not busy.is_empty() else 0, o, dark, 0.0, 0.0, Vector2(float(c[1]) - float(trolley.at[0]), float(c[0]) - float(trolley.at[1])))
	var hook := Vector2(float(c[1]), float(c[0]))
	items.append([o.x + o.y + 13.95, func() -> void:
		for s in [-0.12, 0.12]:
			(v as CanvasItem).draw_line(iso(o.x + hook.x + s, o.y + hook.y, float(c[2]) * PPM + 8.0), iso(o.x + hook.x + s, o.y + hook.y, 6.6 * PPM), Color(0.09, 0.09, 0.1), 1.0)])
	_put(items, v, "station", "crane_grab", int(c[3]), o, dark, (float(c[2]) - float(grab.z_m)) * PPM, 0.0, hook - Vector2(grab.at[0], grab.at[1]))
	var stack := 6
	if not busy.is_empty():
		stack = 3 + int(work_t / float(cyc.s)) % 4
	for n in stack:
		_put(items, v, "station", "pallet", n % 4, o, dark, 0.0, 0.0, Vector2(0.34 * (n % 2), 0.26 * (n / 2)), 8.1 + 0.01 * n)
	# the doors to the hall open for a vehicle near them
	var near := false
	for u in v.current_floor().get("vehicles", []):
		var at: Vector2 = u.get("ufp", Vector2(9, 9))
		near = near or (absf(at.x) < 2.6 and at.y > 5.0 and at.y < 12.0)
	_put(items, v, "station", "door", int(_eased("door", 1.0 if near and power else 0.0, 0.016) * 5.0 + 0.01), o, dark)
	_lift_items(v, items, dark)


func _soft(name: String, goal: float) -> float:
	_ease[name] = lerpf(float(_ease.get(name, goal)), goal, 0.25)
	return float(_ease[name])


## Height of the deck over this floor, metres (below it: negative).
func deck_height() -> float:
	var l: Dictionary = data.lift
	return (1.0 - float(_lift.get("z", 1.0))) * float(l.height) - float(l.above) * FLOOR_M


func _lift_items(v, items: Array, dark: Color) -> void:
	var l: Dictionary = data.lift
	if l.is_empty():
		return
	var o := ORIGIN
	var h := deck_height()
	var level := lift_level()
	var moving := bool(_lift.get("moving", false))
	var fr := posmod(int(t * 12.0) * (-1 if l.up else 1), 6) if moving else 0
	_put(items, v, "station", "lift_sheaves", fr, o, dark)
	_put(items, v, "station", "lift_weight", 0, o, dark, maxf(0.2, 4.9 - 0.55 * h) * PPM)
	if h < FLOOR_M:
		var see := dark
		see.a *= clampf((FLOOR_M - h) / 1.0, 0.0, 1.0)
		_put(items, v, "station", "lift_deck", 1 if l.brake else 0, o, see, h * PPM)
		_put(items, v, "station", "lift_ropes", 0, o, dark, 0.0, clampf(h * PPM, 0.0, 130.0))
		for i in (l.units as Array).size():
			items.append([o.x + o.y + 5.6 + i * 0.1, _draw_rider.bind(v, i, h, PackedVector2Array(), see)])
	_put(items, v, "station", "lift_post_w", 0, o, dark)
	_put(items, v, "station", "lift_post_e", 0, o, dark)
	_put(items, v, "station", "lift_gate", int(_eased("lgate", 1.0 if level and data.power and String(l.state) in ["boarding", "leaving"] else 0.0, 0.016, 0.8) * 4.0 + 0.01), o, dark)


## A vehicle on the deck, `h` metres over this floor.
func _draw_rider(v, i: int, h: float, clip: PackedVector2Array, mod: Color) -> void:
	var units: Array = data.lift.units
	if i >= units.size():
		return
	var u: Dictionary = units[i]
	var ride := float(_ride.get(int(u.id), 0.0))
	var cell: Vector2 = C4.DECK[i % C4.DECK.size()]
	if data.lift.up:
		cell = cell.lerp(C4.LIFT_POINT, ride)
	var pic: Dictionary = v.unit_pictures({"unit": u, "cell": cell, "facing": -PI * 0.5 if data.lift.up else PI * 0.5, "side": int(v.fid), "z": h * PPM, "moving": ride > 0.0}, true)
	if pic.is_empty():
		return
	for p in [pic, pic.get("spin", {}), pic.get("kit", {})]:
		if (p as Dictionary).is_empty():
			continue
		if clip.is_empty():
			var r := Rect2(p.at, p.size)
			v.draw_texture_rect(p.texture, Rect2(r.position + Vector2(r.size.x, 0), Vector2(-r.size.x, r.size.y)) if p.flip else r, false, mod)
		else:
			_cut(v, p.texture, Rect2(Vector2.ZERO, (p.texture as Texture2D).get_size()), Rect2(p.at, p.size), clip, func(_q: Vector2) -> Color: return mod, bool(p.flip))


## The shaft's front in the west wall of a floor the lift passes. Where rock is cut away to show dug rooms behind the wall, only its place is marked.
func _shaft_items(v, items: Array, dark: Color) -> void:
	if v._hides_y(0, 4):
		items.append([-3.0, func() -> void:
			var pts := PackedVector2Array([iso(-3, 3), iso(0, 3), iso(0, 6), iso(-3, 6)])
			(v as CanvasItem).draw_colored_polygon(pts, Color(0.05, 0.05, 0.06, 0.85))
			pts.append(pts[0])
			(v as CanvasItem).draw_polyline(pts, Color(0.86, 0.68, 0.24, 0.8), 2.0)])
		return
	var o := Vector2.ZERO
	_put(items, v, "shaft", "inside" if data.power else "inside_dark", 0, o, dark)
	_put(items, v, "shaft", "front", 1 if bool(_lift.get("moving", false)) and data.power and int(t * 3.0) % 2 == 0 else 0, o, dark)
	var h := deck_height()
	if h < -4.0 or h > 7.0:
		return
	var win := PackedVector2Array()
	for p in man().rooms.shaft.opening:
		win.append(iso(0.0, float(p[0]), float(p[1]) * PPM))
	var deck := prop("station", "lift_deck")
	var at := iso(ORIGIN.x, ORIGIN.y, h * PPM) - Vector2(deck.pivot[0], deck.pivot[1])
	items.append([7.005, func() -> void:
		var tex: Texture2D = ArtCatalog._texture(ROOT + String(deck.file))
		_cut(v, tex, Rect2(0, 0, deck.w, deck.h), Rect2(at, Vector2(deck.w, deck.h)), win, func(_q: Vector2) -> Color: return dark * Color(0.8, 0.8, 0.8))])
	for i in (data.lift.units as Array).size():
		items.append([7.01 + i * 0.001, _draw_rider.bind(v, i, h, win, dark * Color(0.85, 0.85, 0.85))])


func _hub_items(v, items: Array, dark: Color) -> void:
	if String(data.wear) == "ruin":
		return
	var o := Vector2.ZERO
	var power := bool(data.power)
	for name in ["mouth", "rack", "rail_n", "rail_s", "rails_e", "rails_w", "reels", "shelves", "slabs_n", "slabs_n2", "slabs_s", "stop_a", "stop_b", "store"]:
		_put(items, v, "hub", name, 0, o, dark)
	_put(items, v, "hub", "cabin" if power else "cabin_dark", 0, o, dark if power else Color.WHITE)
	_put(items, v, "hub", "island" if power else "island_dark", 0, o, dark if power else Color.WHITE)
	_put(items, v, "hub", "gate_w", int(float(_ease.get("gate-1", 0.0)) * 5.0 + 0.01), o, dark)
	for id in ["w1", "w2", "m1", "m2", "e1", "e2"]:
		_put(items, v, "hub", "machine_" + id, int(float(_ease.get("b" + id, 0.0)) * 3.0 + 0.01), o, dark)
	var go := 1 if float(_ease.get("gate-1", 0.0)) > 0.9 else 0
	for id in ["w", "m", "e"]:
		_put(items, v, "hub", "signal_" + id, 2 if not power else go, o, dark)
	# the yard works while there is power
	var up := fmod(work_t * 0.8, 24.0)
	_put(items, v, "hub", "jacks", int(clampf(up if up < 12.0 else 24.0 - up, 0.0, 5.0)), o, dark)
	_put(items, v, "hub", "saw", int(work_t * 12.0) % 4, o, dark)
	var sh := prop("hub", "shunter")
	var s := pingpong(work_t * 0.35, 6.4)
	var sx := 8.2 + s
	_put(items, v, "hub", "shunter", posmod(int(floor(sx / float(sh.tile_per_frame))), 4), o, dark, 0.0, 0.0, Vector2(sx - float(sh.at[0]), 0.0))
	var cyc: Dictionary = man().rooms.hub.gantry_cycle
	var k := pingpong(work_t / float(cyc.s), 1.0)
	var c: Array = cycle(cyc.keys, k)
	var g := prop("hub", "gantry")
	var tr := prop("hub", "gantry_trolley")
	var hk := prop("hub", "gantry_hook")
	_put(items, v, "hub", "gantry", 0, o, dark, 0.0, 0.0, Vector2(float(c[0]) - float(g.at[0]), 0.0))
	_put(items, v, "hub", "gantry_trolley", 0, o, dark, 0.0, 0.0, Vector2(float(c[0]) - float(tr.at[0]), float(c[1]) - float(tr.at[1])))
	_put(items, v, "hub", "gantry_hook", int(c[3]), o, dark, (float(c[2]) - float(hk.z_m)) * PPM, 0.0, Vector2(float(c[0]) - float(hk.at[0]), float(c[1]) - float(hk.at[1])))
	items.append([16.64, func() -> void:
		for q in [-0.1, 0.1]:
			(v as CanvasItem).draw_line(iso(float(c[0]) + q, float(c[1]), float(c[2]) * PPM + 6.0), iso(float(c[0]) + q, float(c[1]), 5.6 * PPM), Color(0.09, 0.09, 0.1), 1.0)])


# ---------------------------------------------------------------- what a click hits
## {kind: train | station | lift | hub, id} under a floor-view pixel (local) and its floor cell, {} for nothing of the railway.
func pick(local: Vector2, cell: Vector2) -> Dictionary:
	for i in range(picks.size() - 1, -1, -1):
		if (picks[i][0] as Rect2).has_point(local):
			return picks[i][1]
	if data.is_empty():
		return {}
	var c := cell - ORIGIN
	if not (data.station as Dictionary).is_empty() and String(data.station.state) == "done" and Rect2(0, 0, 6, 9).has_point(c):
		return {"kind": "lift" if Rect2(3, 0, 3, 3).has_point(c) else "station", "id": int(data.bunker)}
	if data.shaft and Rect2(-3, 3, 3, 3).has_point(cell):
		return {"kind": "lift", "id": int(data.bunker)}
	if not (data.hub as Dictionary).is_empty() and Rect2(6, 6, 14, 8).has_point(cell):
		return {"kind": "hub", "id": int(data.bunker)}
	return {}
