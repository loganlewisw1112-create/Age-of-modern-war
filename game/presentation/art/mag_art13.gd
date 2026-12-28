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
## Actors at the same frame of the film are put together exactly as approved: where two of them hide each other a small joint picture is laid on top. It is drawn only
## while all the actors it belongs to are there, at that frame. Actors at different frames go on each other by their place in the hall.
## The approved art shows one view of the bunker, from the south-east (camera turn 0): has_turn() says so, and there is no picture for turns 1 to 3.
##
## MEMORY. Until a floor is asked for only the manifest is held. A chunk (the empty terminal, or up to 16 or 48 frames of one actor) is read and decoded on a worker
## thread and made into textures in pieces of 1 MB, for LAND_US in a frame. What was not drawn for IDLE_MS goes. Pool is the budget: hand the same one to every reader
## that shares it. The main thread never waits for a worker (a worker that needs the main thread would lock the game, as it did in slice 5's exported build).
const DIR := "res://assets/art/g13_maglev/floors/"
const FORMAT := "g13 maglev floor 1"
const BUDGET := 128 * 1024 * 1024     # bytes of texture; PROVISIONAL
const IDLE_MS := 1500                 # PROVISIONAL
const STILL_MS := 4000                # the empty terminal stays a little longer; PROVISIONAL
const JOBS := 3                       # chunks decoded at the same time
const LAND_US := 1000                 # time for textures in one frame (at least one picture)
const PIECE := 1024 * 1024            # bytes of one texture
const LATER := 30                     # ticks until a chunk that found no room is tried again
const TURNS := [0]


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
	return _shared


func _init(budget: Pool = null) -> void:
	pool = budget if budget != null else Pool.new()
	pool.join(_held, _give)


## Reads the manifest. "" when it is good, or what is wrong with it.
func open(dir := DIR) -> String:
	_views = {}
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
			"frames": int(v.frames), "key": int(v.key), "still": PackedInt64Array(v.still), "names": PackedStringArray(names), "actors": {}, "rest": [], "films": {}}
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
	_views = out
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
		if not a.begins_with("rest_") and _views[view].actors[a].frames.has(frame):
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
	var m: Vector3 = _views[view].metre
	return _views[view].origin + Vector2((f - r) * m.x, (f + r) * m.y - up * m.z)


## The middle of an actor in px of the floor picture; Vector2.INF when it is not in that frame.
func anchor(view: String, actor: String, frame: int) -> Vector2:
	var a: Dictionary = _views[view].actors.get(actor, {})
	var i: int = -1 if a.is_empty() else a.frames.find(frame)
	return Vector2.INF if i < 0 else a.at[i]


# ================================================================== drawing
## Draws the empty terminal and the actors of `on` ([[actor, frame], ...]). False while something of it is still being loaded: that is left out.
func draw(ci: CanvasItem, view: String, on: Array, at := Vector2.ZERO, s := 1.0, mod := Color.WHITE) -> bool:
	var got := pieces(view, on)
	for p in got.pieces:
		ci.draw_texture_rect_region(p[0], Rect2(at + Vector2(p[1]) * s, Vector2(p[2].size) * s), Rect2(p[2]), mod)
	return got.ready


## {ready, pieces: [[texture, place in the floor picture, part of the texture], ...]} back to front.
func pieces(view: String, on: Array) -> Dictionary:
	var v: Dictionary = _views.get(view, {})
	if v.is_empty():
		return {"ready": false, "pieces": []}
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
	var todo: Array = []
	var there := {}                        # frame -> {number of an actor: true}
	for q in on:
		var a: Dictionary = v.actors.get(q[0], {})
		var k := int(q[1])
		var i: int = -1 if a.is_empty() else a.frames.find(k)
		if i < 0:
			continue
		if not a.segs.is_empty():
			c = _chunk(view, q[0], k / a.seg, a.segs[k / a.seg], a.tile)
			if c.is_empty():
				ready = false
				continue
			todo.append([a.z[i], a.n, c, k % a.seg, a.tile])
		if not there.has(k):
			there[k] = {}
		there[k][a.n] = true
	todo.sort_custom(func(x, y): return x[0] < y[0] or x[0] == y[0] and x[1] < y[1])
	for l in 2:                            # all shadows, then all bodies
		for q in todo:
			_runs(out, q[2], q[3], l, q[4])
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
	var all_of_it := {"ready": ready, "pieces": out}
	if ready:
		_memo[view] = {"on": on.duplicate(true), "drops": drops, "keys": _used.keys(), "out": all_of_it}
	return all_of_it


static func _runs(out: Array, c: Dictionary, frame: int, layer: int, t: int) -> void:
	var tab: PackedInt32Array = c.tab
	var i: int = frame * c.n_layers + layer
	for r in range(tab[i], tab[i + 1]):
		var o: int = c.base + r * 2
		var tile := tab[o] >> 8
		var row: int = tile / c.cols
		out.append([c.layers[row / c.rows][0], Vector2i(tab[o + 1] & 0xffff, tab[o + 1] >> 16), Rect2i(tile % c.cols * t, row % c.rows * t, (tab[o] & 0xff) * t, t)])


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
