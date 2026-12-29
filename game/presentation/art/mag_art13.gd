extends RefCounted
## G13 slice 9 (s9-art1): the reader of the approved maglev floors, assets/art/g13_maglev/floors (made by tools/art/g13_maglev_layers.gd and g13_maglev_pack.py).
## A floor is the empty terminal and its actors: every train, vehicle, table, lift, crane, cart, gate and person of the approved film is a layer of its own, and is
## drawn only when the caller says so. Movement is shown for a real event of the simulation: nothing in here runs by itself.
##
## USE
##   var art = MagArt13.shared();  art.tick()                                    # once a frame, before drawing
##   var on := art.rest("maglev")                                                # [[actor, frame], ...]: the machines of the terminal at rest
##   on.append(["train_a1", art.frame_at(seconds)])                              # an actor at a picture of the film; art.frames_of(view, actor): which it has
##   art.draw(self, "maglev", on, origin, scale)                                 # what is not loaded yet is left out and asked for
##   art.film_at("maglev", "swap", seconds)                                      # one vehicle's whole way: [actor, frame], or [] when it is over
##   art.spot("maglev", 77.0, 9.0) / art.anchor("maglev", "train_a1", 14)        # px of the floor picture
## More than the two floors (shared() has them all; a reader of one's own: open(), then add(dir) for each of MORE):
##   maglev_heavy, maglev_throat: floors like the first two, their metres begin at HALL
##   link: the empty link, its light, a train, a road vehicle, rest_front (the tunnel mouths: they hide what drives in; it is in rest())
##   the approved clips (clips()): one actor, film; art.film_at(clip, "all", seconds) or a part of it (films(clip)); a clip has no floor, it lies on what is there
##   cars_hall, cars_throat, cars_link: the train cars, put into the picture of a floor as guests:
##     on += art.train("maglev", "a1", [["nose", "set"], ["supply", "south", "half"], ["vehicle", "run", "2"]], head, east)     # head: metres to the tip of the nose
##     on += art.train("maglev_throat", "by", cars, head, east);  on += art.train("link", "", cars, head, east)
##   Kinds: car_kinds(); state: run (hovering), set (on its skids), open, north, south (opened to that side of the hall); load: see looks().
## Actors at the same frame of the film are put together exactly as approved: where two of them hide each other a small joint picture is laid on top. It is drawn only
## while all the actors it belongs to are there, at that frame. Actors at different frames go on each other by their place in the hall.
## The approved art shows one view of the bunker, from the south-east (camera turn 0): has_turn() says so, and there is no picture for turns 1 to 3.
##
## MEMORY. Until a floor is asked for only the manifest is held. A chunk (the empty terminal, or up to 16 or 48 frames of one actor) is read and decoded on a worker
## thread and made into textures in pieces of 1 MB, for LAND_US in a frame. What was not drawn for IDLE_MS goes. Pool is the budget: hand the same one to every reader
## that shares it. The main thread never waits for a worker (a worker that needs the main thread would lock the game, as it did in slice 5's exported build).
const DIR := "res://assets/art/g13_maglev/floors/"
const MORE := ["res://assets/art/g13_maglev/heavy/", "res://assets/art/g13_maglev/throat/", "res://assets/art/g13_maglev/clips/", "res://assets/art/g13_maglev/cars/"]
const FORMAT := "g13 maglev floor 1"
const BUDGET := 128 * 1024 * 1024     # bytes of texture; PROVISIONAL
const IDLE_MS := 1500                 # PROVISIONAL
const STILL_MS := 4000                # the empty terminal stays a little longer; PROVISIONAL
const JOBS := 3                       # chunks decoded at the same time
const LAND_US := 1000                 # time for textures in one frame (at least one picture)
const PIECE := 1024 * 1024            # bytes of one texture
const LATER := 30                     # ticks until a chunk that found no room is tried again
const TURNS := [0]
const HALL := {"maglev_rooms": Vector2(12, -64), "maglev_heavy": Vector2(0, 116), "maglev_throat": Vector2(-200, 24)}      # f and r of the hall where a view begins
const CAR_VIEW := {"maglev": "cars_hall", "maglev_rooms": "cars_hall", "maglev_throat": "cars_throat", "link": "cars_link"}
const TRACKS := {"a1": 33.1, "a2": 78.9, "by": 110.4, "h1": 22.5, "h2": 89.5}      # r of a track's middle, metres of the hall (docs/g13/maglev/layout_v7.json)
const NOSE := 20.0                    # metres: the nose car, the gap behind it, a car with its gangway, half a car (tools/art/g13_maglev_models.gd)
const GAP := 0.32
const PITCH := 18.6
const HALF := 9.0
const LIGHT := 8.4                    # metres the light of a running nose reaches beyond its tip
const FRONT := {"maglev": "front_maglev", "maglev_throat": "front_maglev_throat"}      # what of the floor hides a train on a track
const TOP := {"maglev": 2.6, "maglev_throat": 4.0}      # metres from the floor to the upper edge of a car's side
const SIDE := 1.9
const UNCUT := [-100000, 100000, -100000]
const JOINT := "+"                    # "+a,b": a guest that is the joint picture of these actors, for guests that are moved together
const FLOOR := "floor"                # a guest that is the empty terminal once more, within the Rect2i of its sixth field: what of it stands before the guests
const LINK_ENDS := 26.0               # the link's picture ends here on both sides of its middle
const LINK_TRACK := -1.95             # r of the train's lane in the link


## Bytes of texture shared by several readers. A reader joins with two callables: bytes() -> int it holds, and give(size) -> int bytes it let go of (only what it does
## not draw right now). Nothing is taken from a reader that draws.
class Pool:
	var limit: int
	var peak := 0
	var _of: Array = []

	func _init(bytes := BUDGET) -> void:
		limit = bytes

	func join(bytes: Callable, give: Callable) -> void:
		_of.append([bytes, give])

	func used() -> int:
		var n := 0
		for u in _of:
			if u[0].is_valid():
				n += int(u[0].call())
		return n

	## Room for `size` more bytes: the one who asks gives first, then the others. False: there is none.
	func room(size: int, asks: Callable) -> bool:
		var over := used() + size - limit
		if over > 0:
			over -= int(asks.call(over))
		for u in _of:
			if over > 0 and u[1].is_valid() and u[1] != asks:
				over -= int(u[1].call(over))
		if over <= 0:
			peak = maxi(peak, used() + size)
		return over <= 0


static var _shared = null

var pool: Pool
var threaded := true          # false: decode in line (tests, tools)
var problems: Array = []
var fps := 12.0
var clock_test := -1          # tests set the time
var as_images := false        # tests: the pieces hold pictures, not textures
var loads := 0
var drops := 0
var slow_us := 0              # the longest time spent on textures in one tick, and the longest single texture
var slow_one_us := 0
var _views := {}              # name -> {file, size, origin, metre, frames, still, joints, names, actors, rest, films}
var _live := {}               # key -> chunk
var _jobs := {}               # key -> {id, job, out, todo}
var _queue: Array = []
var _bad := {}
var _later := {}              # key -> the tick from which it may be asked for again
var _memo := {}               # view -> the last whole picture that was asked for
var _used := {}               # keys the picture being put together needs
var _bytes := 0
var _ticks := 0


static func shared():
	if _shared == null:
		_shared = new()
		var why: String = _shared.open()
		if why != "":
			push_warning("maglev art refused: " + why)
		for dir in MORE:
			why = _shared.add(dir)
			if why != "":
				push_warning("maglev art refused: " + why)
	return _shared


func _init(budget: Pool = null) -> void:
	pool = budget if budget != null else Pool.new()
	pool.join(_held, _give)


## Reads the manifest. "" when it is good, or what is wrong with it.
func open(dir := DIR) -> String:
	_views = {}
	return add(dir)


## Reads one more manifest beside what is there. When something is wrong with it, nothing of it is taken.
func add(dir: String) -> String:
	_memo.clear()
	var j := JSON.new()
	var m = j.data if j.parse(FileAccess.get_file_as_string(dir + "manifest.json")) == OK else null
	if not (m is Dictionary) or String(m.get("format", "")) != FORMAT:
		return "no manifest of this format in " + dir
	fps = float(m.fps)
	var out := {}
	for name in m.views:
		var v: Dictionary = m.views[name]
		var f := FileAccess.open(dir + String(v.file), FileAccess.READ)
		if f == null:
			return "%s: %s is missing" % [name, v.file]
		var size := f.get_length()
		var names: Array = v.actors.keys()
		names.sort()
		var d := {"path": dir + String(v.file), "size": Vector2i(int(v.size[0]), int(v.size[1])), "origin": Vector2(v.origin[0], v.origin[1]), "metre": Vector3(v.metre[0], v.metre[1], v.metre[2]),
			"axes": v.get("axes", []), "angles": v.get("angles", []), "routes": v.get("routes", {}), "mouths": v.get("mouths", {}), "provisional": bool(v.get("provisional", false)), "frames": int(v.frames), "key": int(v.key), "still": PackedInt64Array(v.still), "names": PackedStringArray(names), "actors": {}, "rest": [], "films": {}}
		for a in names:
			var s: Dictionary = v.actors[a]
			var at := PackedVector2Array()
			for p in s.at:
				at.append(Vector2(p[0], p[1]))
			d.actors[a] = {"n": d.actors.size(), "frames": PackedInt32Array(s.frames), "z": PackedInt32Array(s.z), "at": at, "tile": int(s.tile), "seg": int(s.seg), "segs": _segs(s.segs)}
			if s.frames.size() != s.z.size() or s.frames.size() != at.size():
				return "%s: %s has not one place for each frame" % [name, a]
		var sets: Array = []
		for part in v.joints.sets:
			if part.any(func(q): return q.is_empty()):
				return "%s: a joint picture belongs to nobody" % name
			sets.append(part.map(func(q): return PackedInt32Array(q)))
		d["joints"] = {"tile": int(v.joints.tile), "seg": int(v.joints.seg), "segs": _segs(v.joints.segs), "sets": sets}
		for c in [d.still] + d.joints.segs + d.actors.values().reduce(func(all, q): return all + q.segs, []):
			if c.size() != 3 or c[0] < 0 or c[1] <= 0 or c[0] + c[1] > size:
				return "%s: %s is shorter than the manifest says" % [name, v.file]
		for r in v.rest:
			d.rest.append([String(r[0]), int(r[1])])
		for q in v.films:
			d.films[q] = v.films[q].map(func(l): return [String(l[0]), int(l[1]), int(l[2])])
		for r in d.rest + d.films.values().reduce(func(all, q): return all + q, []):
			if not d.actors.has(r[0]):
				return "%s: there is no actor %s" % [name, r[0]]
		out[name] = d
	for name in out:
		if _views.has(name):
			return "%s is there twice" % name
	_views.merge(out)
	return ""


static func _segs(a: Array) -> Array:
	return a.map(func(c): return PackedInt64Array(c))


# ================================================================== what there is
func views() -> Array:
	return _views.keys()


## The approved art is one view of the bunker; for the other camera turns there is no picture.
func has_turn(turn: int) -> bool:
	return TURNS.has(posmod(turn, 4))


func size_of(view: String) -> Vector2i:
	return _views[view].size


func frames(view: String) -> int:
	return _views[view].frames


## The frame the approved still pictures show.
func key_frame(view: String) -> int:
	return _views[view].key


func actors(view: String) -> PackedStringArray:
	return _views[view].names


## The frames of the film an actor is in.
func frames_of(view: String, actor: String) -> PackedInt32Array:
	return _views[view].actors[actor].frames if _views[view].actors.has(actor) else PackedInt32Array()


## [[actor, frame], ...]: the machines of the terminal at rest.
func rest(view: String) -> Array:
	return _views[view].rest.duplicate(true)


## [[actor, frame], ...]: every actor of the approved film at one frame.
func whole(view: String, frame: int) -> Array:
	var out: Array = []
	for a in _views[view].names:
		if not a.begins_with("rest_") and not a.begins_with("bare_") and _views[view].actors[a].frames.has(frame):
			out.append([a, frame])
	return out


## The frame of the film at a time; once: it stays at the last one.
func frame_at(seconds: float, count := 48, once := false) -> int:
	var i := int(floor(seconds * fps + 0.0001))
	return clampi(i, 0, count - 1) if once else posmod(i, count)


func films(view: String) -> Array:
	return _views[view].films.keys()


func film_seconds(view: String, film: String) -> float:
	var n := 0
	for l in _views[view].films[film]:
		n += int(l[2]) - int(l[1]) + 1
	return n / fps


## [actor, frame] of one vehicle's way at a time since it began; []: before it, or when it is over. The approved film has single pictures without the vehicle, where it
## passes onto a ramp: frames_of() does not have them, and nothing is drawn.
func film_at(view: String, film: String, seconds: float) -> Array:
	var i := int(floor(seconds * fps + 0.0001))
	if i < 0:
		return []
	for l in _views[view].films[film]:
		var n := int(l[2]) - int(l[1]) + 1
		if i < n:
			return [l[0], int(l[1]) + i]
		i -= n
	return []


## Metres along the hall (f), across it (r) and up -> px of the floor picture.
func spot(view: String, f: float, r: float, up := 0.0) -> Vector2:
	var x: Array = _views[view].axes
	if not x.is_empty():
		return _views[view].origin + Vector2(x[0][0], x[0][1]) * f + Vector2(x[1][0], x[1][1]) * r + Vector2(x[2][0], x[2][1]) * up
	var m: Vector3 = _views[view].metre
	return _views[view].origin + Vector2((f - r) * m.x, (f + r) * m.y - up * m.z)


## The middle of an actor in px of the floor picture; Vector2.INF when it is not in that frame.
func anchor(view: String, actor: String, frame: int) -> Vector2:
	var a: Dictionary = _views[view].actors.get(actor, {})
	var i: int = -1 if a.is_empty() else a.frames.find(frame)
	return Vector2.INF if i < 0 else a.at[i]


## How far to the front an actor of that frame stands (draw: the higher number lies on top); 0 when it is not in it.
func depth(view: String, actor: String, frame: int) -> int:
	var a: Dictionary = _views[view].actors.get(actor, {})
	var i: int = -1 if a.is_empty() else a.frames.find(frame)
	return 0 if i < 0 else int(a.z[i])


## The same for a place given in the hall's metres, as docs/g13/maglev/layout_v7.json and the yard have them.
func hall_spot(view: String, f: float, r: float, up := 0.0) -> Vector2:
	var o: Vector2 = HALL.get(view, Vector2.ZERO)
	return spot(view, f - o.x, r - o.y, up)


# ================================================================== clips and cars
## The approved clips that are played as they are.
func clips() -> Array:
	return _views.keys().filter(func(v): return _views[v].actors.has("film"))


## True where the approved art has no picture of its own and the approved models were drawn for the game.
func provisional(view: String) -> bool:
	return _views[view].provisional


## Every look of a car: "<kind>_<state>" or "<kind>_<load>_<state>".
func looks(view := "cars_hall") -> PackedStringArray:
	return _views[view].names


static func car_kinds() -> Array:
	return ["nose", "supply", "fuel", "vehicle", "troop", "bulk", "wyvern", "basilisk", "furies", "air_ammo"]


## The look that shows a car best: with its load if it can be seen, else without; else on its way.
func look(view: String, kind: String, state := "run", load := "") -> String:
	var all: Dictionary = _views[view].actors
	for q in [[load, state], ["", state], [load, "run"], ["", "run"], ["0", state], ["0", "run"]]:
		var n: String = kind + ("_" + q[0] if q[0] != "" else "") + "_" + q[1]
		if all.has(n):
			return n
	return ""


## One car as a guest in the picture of a floor, for draw(): [look, frame, px of its middle, depth, car view, cut]. cut: [first px, last px at the
## height of its near side, px down to which its near side reaches up]: what of it is drawn, where a wall cuts it (_place); or places, [Rect2i, ...]: only what lies in them. f and r: metres of the hall (of
## the link: along it and across it); degrees: where its nose points, 0 east, 90 south.
func car(view: String, name: String, f: float, r: float, degrees := 0.0, up := 0.0, cut := UNCUT) -> Array:
	var from: String = CAR_VIEW[view]
	var best := 0
	var off := 999.0
	var ways: Array = _views[from].angles
	for i in ways.size():
		var d := absf(fposmod(degrees - float(ways[i]) + 180.0, 360.0) - 180.0)
		if d < off:
			off = d
			best = i
	return [name, best, Vector2i(hall_spot(view, f, r, up).round()), roundi(100.0 * (1.2248 * (r - (HALL.get(view, Vector2.ZERO) as Vector2).y) + 0.75 + 0.5 * up)), from, cut]


## A whole train as guests. cars: [[kind, state, load], ...] from the nose on. head: metres of the hall (in the throat along the track, 0 where it enters the hall and less to the west; in
## the link from its middle) to the tip of the nose. A car that is wholly outside the picture is left out, one that is partly in the tunnel is cut at the wall.
## The last guest is what of the floor hides the train (pillars, lamps, shelters).
func train(view: String, track: String, cars: Array, head: float, east := true) -> Array:
	var out: Array = []
	var on := 1.0 if east else -1.0
	var ends := Vector2(-LINK_ENDS, LINK_ENDS) if view == "link" else (Vector2(-200, 0) if view == "maglev_throat" else Vector2(0, 192))
	var at := NOSE * 0.5
	for i in cars.size():
		var c: Array = cars[i]
		var half := NOSE * 0.5 if i == 0 else HALF
		var name := look(CAR_VIEW[view], c[0], c[1] if c.size() > 1 else "run", String(c[2]) if c.size() > 2 else "")
		var q := [head - on * at, LINK_TRACK if view == "link" else TRACKS.get(track, 0.0), 0.0]
		if view == "maglev_throat":
			q = throat(track, q[0])
		at += (NOSE * 0.5 + GAP + HALF) if i == 0 else PITCH
		if name == "" or q[0] + half <= ends.x or q[0] - half >= ends.y:
			continue
		var cut: Array = UNCUT.duplicate()
		if view != "link":        # there rest_front hides it
			var far := LIGHT if i == 0 else 0.0
			if q[0] - half - (0.0 if east else far) < ends.x:
				cut[0] = int(_views[FRONT[view]].mouths.get(track, UNCUT[0]))
			if q[0] + half + (far if east else 0.0) > ends.y:
				var p := hall_spot(view, ends.y, q[1] + SIDE, TOP[view])
				cut[1] = roundi(p.x)
				cut[2] = roundi(p.y)
		var one := car(view, name, q[0], q[1], q[2] + (0.0 if east else 180.0), 0.0, cut)
		one.append(q[0] + q[1])
		out.append(one)
	if out.is_empty():
		return out
	# of two cars the one nearer to the viewer lies on top, also where the track runs aslant: the depths go to the cars in that order
	var deep := out.map(func(c): return c[3])
	deep.sort()
	var near := out.duplicate()
	near.sort_custom(func(a, b): return a[6] < b[6])
	var x := Vector2i(UNCUT[1], UNCUT[0])
	for i in near.size():
		near[i][3] = deep[i] + i
		near[i].resize(6)
		x = Vector2i(mini(x.x, near[i][2].x), maxi(x.y, near[i][2].x))
	if FRONT.has(view) and _views.get(FRONT[view], {}).get("actors", {}).has(track):
		var f: Dictionary = _views[FRONT[view]]
		out.append([track, 0, Vector2i(f.origin), near.back()[3] + 1, FRONT[view], [x.x - int(size_of(CAR_VIEW[view]).x * 0.5), x.y + int(size_of(CAR_VIEW[view]).x * 0.5), UNCUT[2]]])
	return out


## [f, r, degrees] in the hall's metres of a place on a way through the throat ("a1", "a2", "by"): 0 is the hall's wall, less is west of it, along the track.
func throat(way: String, metres: float) -> Array:
	var p: Array = _views.cars_throat.routes[way]
	var i := (float(p.size() - 1) - 6.0) + metres * 0.5      # a place every 2 m; the last lie 12 m inside the hall
	var o: Vector2 = HALL.maglev_throat
	if i < 0.0:                                             # further west the link runs straight
		return [float(p[0][0]) + o.x + i * 2.0, float(p[0][1]) + o.y, 0.0]
	var a: Array = p[mini(int(i), p.size() - 1)]
	var b: Array = p[mini(int(i) + 1, p.size() - 1)]
	var u := i - int(i)
	return [lerpf(a[0], b[0], u) + o.x + maxf(0.0, i - (p.size() - 1)) * 2.0, lerpf(a[1], b[1], u) + o.y, lerpf(a[2], b[2], u)]


# ================================================================== drawing
## Draws the empty terminal and the actors of `on` ([[actor, frame], ...]). False while something of it is still being loaded: that is left out.
func draw(ci: CanvasItem, view: String, on: Array, at := Vector2.ZERO, s := 1.0, mod := Color.WHITE) -> bool:
	var got := pieces(view, on)
	for p in got.pieces:
		ci.draw_texture_rect_region(p[0], Rect2(at + Vector2(p[1]) * s, Vector2(p[2].size) * s), Rect2(p[2]), mod)
	return got.ready


## {ready, pieces: [[texture, place in the floor picture, part of the texture], ...], empty: how many of them are the empty floor, spans: [[whose, first piece, one after the last], ...]
## of the bodies: an actor's name, or what a guest was marked with as its seventh field} back to front. With the spans a caller lays what stands before a unit over it again.
func pieces(view: String, on: Array) -> Dictionary:
	var v: Dictionary = _views.get(view, {})
	if v.is_empty():
		return {"ready": false, "pieces": [], "empty": 0}
	var was: Dictionary = _memo.get(view, {})
	if not was.is_empty() and was.drops == drops and was.on == on:       # the same picture again: the film has 12 a second, the game more
		for key in was.keys:
			_live[key].used = _clock()
			_live[key].seen = _ticks
		return was.out
	_used.clear()
	var out: Array = []
	var c := _chunk(view, "still", 0, v.still, 0)
	var ready := not c.is_empty()
	for q in c.get("layers", []):
		out.append([q[0], q[1], Rect2i(Vector2i.ZERO, q[2])])
	for b in v.names:                      # what of the link an actor brings itself when it is there
		if b.begins_with("bare_") and not on.any(func(q): return q.size() == 2 and q[0] == b.trim_prefix("bare_") and v.actors[q[0]].frames.has(int(q[1]))):
			c = _chunk(view, b, 0, v.actors[b].segs[0], v.actors[b].tile)
			ready = ready and not c.is_empty()
			if not c.is_empty():
				_runs(out, c, 0, 1, v.actors[b].tile)
	var empty := out.size()
	var todo: Array = []
	var there := {}                        # frame -> {number of an actor: true}
	for q in on:
		var guest: bool = q.size() > 2
		if String(q[0]) == FLOOR:
			todo.append([q[3], 0, {}, 0, 0, null, [], String(q[6]), q[5]])
			continue
		var from: String = q[4] if guest else view
		if String(q[0]).begins_with(JOINT):
			var g: Dictionary = _views[from].joints
			var its: int = _joint(from, String(q[0]).trim_prefix(JOINT).split(","), int(q[1]) / g.seg)
			c = _chunk(from, "joints", int(q[1]) / g.seg, g.segs[int(q[1]) / g.seg], g.tile) if its >= 0 else {}
			if not c.is_empty():
				todo.append([q[3], 1000, c, int(q[1]) % g.seg, g.tile, q[2] - Vector2i(_views[from].origin), q[5], String(q[6]), its])
			ready = ready and (its < 0 or not c.is_empty())
			continue
		var a: Dictionary = _views.get(from, {}).get("actors", {}).get(q[0], {})
		var k := int(q[1])
		var i: int = -1 if a.is_empty() else a.frames.find(k)
		if i < 0:
			continue
		if not a.segs.is_empty():
			c = _chunk(from, q[0], k / a.seg, a.segs[k / a.seg], a.tile)
			if c.is_empty():
				ready = false
				continue
			todo.append([q[3], a.n, c, k % a.seg, a.tile, q[2] - Vector2i(_views[from].origin), q[5], String(q[6]) if q.size() > 6 else String(q[0])] if guest else [a.z[i], a.n, c, k % a.seg, a.tile, null, [], String(q[0])])
		if guest:
			continue
		if not there.has(k):
			there[k] = {}
		there[k][a.n] = true
	todo.sort_custom(func(x, y): return x[0] < y[0] or x[0] == y[0] and x[1] < y[1])
	var spans: Array = []
	for l in 2:                            # all shadows, then all bodies
		for q in todo:
			var n := out.size()
			if q[2].is_empty():
				if l == 1:
					_floor_again(out, empty, q[8])
			elif q.size() < 9 or l == 1:
				_runs(out, q[2], q[3], l if q.size() < 9 else q[8], q[4])
			if q[5] != null:
				_place(out, n, q[5], q[6] if q[6][0] is int else UNCUT)
				if q[6][0] is Rect2i:
					_only(out, n, q[6])
			if l == 1 and out.size() > n:
				spans.append([q[7], n, out.size()])
	var j: Dictionary = v.joints
	var order := there.keys()
	order.sort()
	for k in order:
		var part: int = k / j.seg
		var want: Array = []
		for i in j.sets[part].size():
			var all := true
			for n in j.sets[part][i]:
				if not there[k].has(n):
					all = false
					break
			if all:
				want.append(i)
		if want.is_empty():
			continue
		c = _chunk(view, "joints", part, j.segs[part], j.tile)
		if c.is_empty():
			ready = false
			continue
		for i in want:
			_runs(out, c, k % j.seg, i, j.tile)
	var all_of_it := {"ready": ready, "pieces": out, "empty": empty, "spans": spans}
	if ready:
		_memo[view] = {"on": on.duplicate(true), "drops": drops, "keys": _used.keys(), "out": all_of_it}
	return all_of_it


## Which joint picture belongs to just these actors, -1: none.
func _joint(view: String, names: PackedStringArray, part: int) -> int:
	var want := PackedInt32Array(Array(names).map(func(n): return int(_views[view].actors[n].n)))
	var sets: Array = _views[view].joints.sets[part]
	for i in sets.size():
		if Array(sets[i]).all(func(n): return want.has(n)) and sets[i].size() == want.size():
			return i
	return -1


## Of the pieces from n on only what lies within these places.
static func _only(out: Array, n: int, places: Array) -> void:
	var mine := out.slice(n)
	out.resize(n)
	_within(out, mine, places)


static func _within(out: Array, from: Array, places: Array) -> void:
	var near: Rect2i = places.reduce(func(all, r): return all.merge(r), places[0])
	for p in from:
		var all := Rect2i(p[1], p[2].size)
		if not all.intersects(near):
			continue
		for r in places:
			var part: Rect2i = all.intersection(r)
			if part.has_area():
				out.append([p[0], part.position, Rect2i(p[2].position + part.position - all.position, part.size)])


## The first `empty` pieces of a picture, the empty terminal, once more, but only within these places of it.
static func _floor_again(out: Array, empty: int, places: Array) -> void:
	_within(out, out.slice(0, empty), places)


static func _runs(out: Array, c: Dictionary, frame: int, layer: int, t: int) -> void:
	var tab: PackedInt32Array = c.tab
	var i: int = frame * c.n_layers + layer
	for r in range(tab[i], tab[i + 1]):
		var o: int = c.base + r * 2
		var tile := tab[o] >> 8
		var row: int = tile / c.cols
		out.append([c.layers[row / c.rows][0], Vector2i(tab[o + 1] & 0xffff, tab[o + 1] >> 16), Rect2i(tile % c.cols * t, row % c.rows * t, (tab[o] & 0xff) * t, t)])


## A guest's pieces from n on go to their place, and what lies left of x[0] or beyond the wall at x[1] is cut off. The wall stands across the track: over the near side of a car
## its edge is upright, over the roof it runs up to the right, two px for each px of height.
static func _place(out: Array, n: int, by: Vector2i, x: Array) -> void:
	var mine := out.slice(n)
	out.resize(n)
	for p in mine:
		p[1] += by
		var to: Vector2i = p[1] + p[2].size
		if p[1].x >= x[0] and to.x <= x[1]:
			out.append(p)
			continue
		var step: int = 2 if to.x > x[1] and p[1].y < x[2] else p[2].size.y
		for y in range(0, p[2].size.y, step):
			var a := maxi(0, x[0] - p[1].x)
			var b := mini(p[2].size.x, x[1] + clampi((x[2] - p[1].y - y) * 2, 0, int(SIDE * 16.0)) - p[1].x)
			if b > a:
				out.append([p[0], p[1] + Vector2i(a, y), Rect2i(p[2].position + Vector2i(a, y), Vector2i(b - a, mini(step, p[2].size.y - y)))])


## Asks for what `on` needs without drawing it, for example the first frames of a film that is about to start. True when all of it is loaded.
func want(view: String, on: Array) -> bool:
	return pieces(view, on).ready


# ================================================================== loading
func _held() -> int:
	return _bytes


## Lets go of chunks that were not drawn in this frame or the one before, the longest unused first.
func _give(size: int) -> int:
	var keys := _live.keys().filter(func(k): return _ticks - int(_live[k].seen) > 1)
	keys.sort_custom(func(a, b): return int(_live[a].used) < int(_live[b].used))
	var n := 0
	for k in keys:
		if n >= size:
			break
		n += int(_live[k].bytes)
		_drop(k)
	return n


## The other way round: a reader with a budget of its own (air_art13) is about to fill the screen. What nobody draws here makes room for it at once, and while pictures of the
## terminal are still held the other one's budget is what they leave of the common one: together never more than the pool's limit. -> bytes held afterwards.
func make_room(other) -> int:
	if other != null:
		if other.busy() and _held() > 0:
			_give(_held())
		other.budget = pool.limit - _held()
	return _held()


func _drop(key: String) -> void:
	_bytes -= int(_live[key].bytes)
	_live.erase(key)
	drops += 1
	_memo.clear()                 # it holds textures of the chunk


func _chunk(view: String, what: String, part: int, place: PackedInt64Array, tile: int) -> Dictionary:
	var key := "%s/%s/%d" % [view, what, part]
	_used[key] = true
	if _live.has(key):
		_live[key].used = _clock()
		_live[key].seen = _ticks
		return _live[key]
	if _bad.has(key) or _ticks < int(_later.get(key, 0)):
		return {}
	if not _jobs.has(key):
		_jobs[key] = {"id": -1, "seen": _ticks, "out": {}, "job": {"path": _views[view].path, "at": place[0], "len": place[1], "size": place[2], "tile": tile}}
		if threaded:
			_queue.append(key)
			_start()
		else:
			_work(_jobs[key].job, _jobs[key].out)
			_begin(key)
			if _jobs.has(key):
				_make(key, 1 << 40)
			return _live.get(key, {})
	_jobs[key].seen = _ticks
	return {}


func _start() -> void:
	var run := 0
	for key in _jobs:
		run += int(int(_jobs[key].id) >= 0 and not _jobs[key].has("todo"))
	while run < JOBS and not _queue.is_empty():
		var j: Dictionary = _jobs[_queue.pop_front()]
		j.id = WorkerThreadPool.add_task(_work.bind(j.job, j.out), false, "maglev art")
		run += 1


## Worker thread: reads one chunk, decodes it and cuts it into pictures of at most PIECE. It touches nothing but its own job, and nothing of the engine's that is the
## main thread's (no texture, no resource loader, no node).
static func _work(job: Dictionary, out: Dictionary) -> void:
	var f := FileAccess.open(job.path, FileAccess.READ)
	if f == null:
		return
	f.seek(job.at)
	var b := f.get_buffer(job.len)
	if b.size() != int(job.len) or b.size() < 4:
		return
	var pics: Array = []           # [picture, its place]
	if int(job.tile) == 0:
		var n := b.decode_u32(0)
		var p := 4 + n * 20
		for i in n:
			var o := 4 + i * 20
			var len := b.decode_s32(o + 16)
			var im := _webp(b, p, len)
			if im == null or im.get_size() != Vector2i(b.decode_s32(o + 8), b.decode_s32(o + 12)):
				return
			pics.append([im, Vector2i(b.decode_s32(o), b.decode_s32(o + 4))])
			p += len
	else:
		if b.size() < 20:
			return
		var n := b.decode_u32(12)
		out["n_layers"] = b.decode_u32(0)
		out["cols"] = b.decode_u32(4)
		out["base"] = b.decode_u32(8)
		out["tab"] = b.slice(20, 20 + n * 4).to_int32_array()
		if out.tab.size() != n:
			return
		var size := b.decode_u32(16)
		if size > 0:
			var im := _webp(b, 20 + n * 4, size)
			if im == null or im.get_width() != int(out.cols) * int(job.tile):
				return
			var rows := maxi(1, PIECE / (im.get_width() * int(job.tile) * 4))
			out["rows"] = rows
			for y in range(0, im.get_height(), rows * int(job.tile)):
				var r := Rect2i(0, y, im.get_width(), mini(rows * int(job.tile), im.get_height() - y))
				pics.append([im if r.size == im.get_size() else im.get_region(r), r.position])
	out["pics"] = pics


static func _webp(b: PackedByteArray, at: int, size: int) -> Image:
	var im := Image.new()
	if size <= 0 or im.load_webp_from_buffer(b.slice(at, at + size)) != OK or im.is_empty():
		return null
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	return im


## A decoded chunk comes in: is there room for it?
func _begin(key: String) -> void:
	var j: Dictionary = _jobs[key]
	var size := 0
	for p in j.out.get("pics", []):
		size += (p[0] as Image).get_data_size()
	if not j.out.has("pics") or size != int(j.job.size):
		_bad[key] = true
		_jobs.erase(key)
		problems.append("%s could not be read from %s" % [key, j.job.path])
		push_warning("maglev art refused: " + problems.back())
		return
	if _ticks - int(j.seen) > 2 and threaded:     # nobody wants it any more
		_jobs.erase(key)
		return
	if not pool.room(size, _give):                # the budget is full of what is being drawn: tried again a little later
		_jobs.erase(key)
		_later[key] = _ticks + LATER
		return
	_later.erase(key)
	_bytes += size
	j["chunk"] = {"layers": [], "bytes": size, "used": _clock(), "seen": _ticks, "keep": STILL_MS if int(j.job.tile) == 0 else IDLE_MS, "tab": j.out.get("tab", PackedInt32Array()), "cols": int(j.out.get("cols", 1)), "rows": int(j.out.get("rows", 1)),
		"n_layers": int(j.out.get("n_layers", 1)), "base": int(j.out.get("base", 0))}
	j["todo"] = j.out.pics
	j.out = {}


## Makes textures of a chunk until the time is over, at least one. Returns what is left of the time.
func _make(key: String, us: int) -> int:
	var j: Dictionary = _jobs[key]
	while us > 0 and not j.todo.is_empty():
		var t := Time.get_ticks_usec()
		var p: Array = j.todo.pop_front()
		j.chunk.layers.append([p[0] if as_images else ImageTexture.create_from_image(p[0]), p[1], (p[0] as Image).get_size()])
		t = Time.get_ticks_usec() - t
		slow_one_us = maxi(slow_one_us, t)
		us -= t
	if j.todo.is_empty():
		j.chunk.used = _clock()
		j.chunk.seen = _ticks
		_live[key] = j.chunk
		_jobs.erase(key)
		loads += 1
	return us


## Once a frame, before drawing: takes in what the workers finished and lets go of what is no longer drawn. It never waits.
func tick() -> void:
	_ticks += 1
	var now := _clock()
	for key in _live.keys():
		if now - int(_live[key].used) > int(_live[key].keep) and _ticks - int(_live[key].seen) > 1:
			_drop(key)
	var t := Time.get_ticks_usec()
	var left := LAND_US
	for key in _jobs.keys():
		var j: Dictionary = _jobs[key]
		if left <= 0:
			break
		if not j.has("todo"):
			if int(j.id) < 0 or not WorkerThreadPool.is_task_completed(int(j.id)):
				continue
			WorkerThreadPool.wait_for_task_completion(int(j.id))      # it is over: this only takes it off the list
			_begin(key)
			if not _jobs.has(key):
				continue
		left = _make(key, left)
	slow_us = maxi(slow_us, Time.get_ticks_usec() - t)
	_start()


func busy() -> bool:
	return not _jobs.is_empty()


## Lets go of everything; what a worker still reads is thrown away when it is done.
func clear() -> void:
	for key in _live.keys():
		_drop(key)
	_queue.clear()
	for key in _jobs.keys():
		var j: Dictionary = _jobs[key]
		if j.has("todo"):
			_bytes -= int(j.chunk.bytes)
			_jobs.erase(key)
		elif int(j.id) < 0:
			_jobs.erase(key)
		else:
			j.seen = -1000


func _clock() -> int:
	return clock_test if clock_test >= 0 else Time.get_ticks_msec()


func stats() -> Dictionary:
	return {"bytes": _bytes, "chunks": _live.size(), "jobs": _jobs.size(), "loads": loads, "drops": drops, "peak": pool.peak, "slow_us": slow_us, "slow_one_us": slow_one_us}
