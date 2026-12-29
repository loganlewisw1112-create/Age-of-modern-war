extends RefCounted
## G13 slice 3 LIFE-01a: how the life floors (water plant, medicine lab, hydroponics, life support, commons, residential quarters) are drawn in the bunker view. The art is cut by
## tools/art/g13_life_sprites.gd (assets/art/g13_life/<type>/): per look one floor picture at rest and an atlas of 16 px tiles with the quads of its layers,
## each cut into bands one tile of x + y deep, so vehicles and squads go behind and in front of the machines as on any other floor.
## The view only reads: `pulse` asks Life13 between two sim steps and keeps the answer; nothing the sim reads is held or written here.
##   look    the module's state from Life13.modules: run -> work, no_input -> input, store_full -> idle, no_crew, no_power (also: switched off), damaged; fit -> build1..3
##           the residential quarters show `idle`, their night picture, while the bunker's day plan says sleep (Day13.plan)
##   crewN   drawn only while post N is filled (a job with several workers fills that many drawn posts, the first ones first); motion only in the looks that have it (machines run in `work`, smoke in `damaged`; a damaged floor makes nothing: Life13._working)
##   store   5 steps: 0 = empty, 4 = full, between them thirds (medicine pallets, food crates, the clean-water tanks, oxygen bottles, hot water tanks)
## Pictures decode and their quads are built on worker threads; a texture page (at most 8 MB) goes to the graphics card a frame at a time, and the
## picture shown before stays until the next one is whole.

const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const ArtFile13 = preload("res://presentation/art/art_file13.gd")

const DIR := "res://assets/art/g13_life/%s/"
const TYPES := ["water_plant", "medicine_lab", "hydroponics", "life_support", "commons", "residential"]
const LOOK_OF := {"run": "work", "no_input": "input", "store_full": "idle", "no_crew": "nocrew", "no_power": "power", "off": "power", "damaged": "damaged"}
const TILE := 16
const ATLAS_W := 2048
const PAGE_H := 1024
const PAGE_TILES := (ATLAS_W / TILE) * (PAGE_H / TILE)
const LAYERS := ["still", "store", "storew", "motion"]      # then crew0.. : the order inside a band
const FOOD_FULL_DAYS := 5          # the hydroponics crates are full at this many days of its own harvest (PROVISIONAL, view only: food has no store limit)

static var _man := {}              # type -> manifest
static var _looks := {}            # "type/look" -> {state: "load" | "pages" | "ready", ...}
static var _facts := {}            # "entrance id/floor id" -> {type, look, posts [bool], store, storew}
static var _asked := {}            # entrance id -> tick of the last question
static var _shown := {}            # "entrance id/floor id" -> the look key drawn last
static var threaded := true        # tests: false loads at once
static var _lock := Mutex.new()
static var _done := {}             # look key -> what the worker built


static func manifest(type: String) -> Dictionary:
	if not _man.has(type):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR % type + "manifest.json")) if FileAccess.file_exists(DIR % type + "manifest.json") else null
		_man[type] = parsed if parsed is Dictionary else {}
	return _man[type]


## The life floor's type, "" for every other floor (all of G12's and slice 2's).
static func type_of(floor: Dictionary) -> String:
	var type := String(floor.get("room", {}).get("type", ""))
	return type if TYPES.has(type) else ""


static func uses(floor: Dictionary) -> bool:
	var type := type_of(floor)
	return type != "" and not manifest(type).is_empty()


# ---------------------------------------------------------------- reading the simulation
## Asks Life13 how the floors of this bunker stand, once a tick and only between two steps (`free`); starts loading their pictures.
static func pulse(w, e: Dictionary, free: bool) -> void:
	if w == null or e.is_empty():
		return
	var any := false
	for floor in e.get("understrike_floors", []):
		any = any or uses(floor)
	if any and free and Life13.on(w) and int(_asked.get(int(e.id), -1)) != int(w.tick):
		_asked[int(e.id)] = int(w.tick)
		read(w, e)
	if any:
		for floor in e.understrike_floors:
			if uses(floor) and _facts.has(_key(e, floor)):
				_want(_look_key(_facts[_key(e, floor)]))
	pump()


static func read(w, e: Dictionary) -> void:
	var mods: Array = Life13.modules(w, e, People13.record(w, int(e.id)))
	for m in mods:
		if not TYPES.has(String(m.type)):
			continue
		var floor: Dictionary = e.understrike_floors[int(m.floor) - 1]
		var f := {"type": String(m.type), "look": String(LOOK_OF.get(String(m.state), "nocrew")), "posts": [], "store": 0, "storew": 0}
		if String(m.state) == "fit":
			f.look = "build%d" % build_stage(floor.room)
		elif f.type == "residential" and f.look == "work" and Day13.plan(int(w.tick)).activity == "sleep":
			f.look = "idle"
		for p in m.posts:
			for i in int(p.crew):
				f.posts.append(i < int(p.filled))
		var water := step(Life13.level(w, e, "water"), Stock13.capacity(w, e, "water"))
		match f.type:
			"water_plant":
				f.store = water
			"medicine_lab":
				f.store = step(Life13.level(w, e, "medicine"), Stock13.capacity(w, e, "medicine"))
			"hydroponics":
				f.store = step(Food12.stock(w, int(e.owner)), C3.HYDRO_FOOD_PER_DAY * FOOD_FULL_DAYS)
				f.storew = water
			"life_support":   # the bunker's air and heat reserves
				f.store = step(Life13.level(w, e, "air"), Life13.capacity(e, "air", mods))
				f.storew = step(Life13.level(w, e, "heat"), Life13.capacity(e, "heat", mods))
		_facts[_key(e, floor)] = f


## 1..3: the build picture for the share of the work done.
static func build_stage(room: Dictionary) -> int:
	var total := maxi(1, int(room.get("total13", 0)))
	return clampi((total - int(room.get("remaining_ticks", 0))) * 3 / total + 1, 1, 3)


## A store's level as one of five pictures: 0 only when empty, 4 only when full.
static func step(level: int, cap: int) -> int:
	if level <= 0 or cap <= 0:
		return 0
	return 4 if level >= cap else 1 + level * 3 / cap


static func _key(e: Dictionary, floor: Dictionary) -> String:
	return "%d/%d" % [int(e.get("id", -1)), int(floor.get("id", -1))]


static func _look_key(f: Dictionary) -> String:
	return "%s/%s" % [f.type, f.look]


## What is known of a floor ({} before the first answer).
static func facts(e: Dictionary, floor: Dictionary) -> Dictionary:
	var f: Dictionary = _facts.get(_key(e, floor), {})
	return f if String(f.get("type", "")) == type_of(floor) else {}


# ---------------------------------------------------------------- loading
static func _want(key: String) -> void:
	if _looks.has(key):
		return
	var type := key.get_slice("/", 0)
	var l: Dictionary = manifest(type).get("looks", {}).get(key.get_slice("/", 1), {})
	if l.is_empty():
		_looks[key] = {"state": "missing"}
		return
	_looks[key] = {"state": "load", "job": -1}
	if threaded:
		_looks[key].job = WorkerThreadPool.add_task(_build.bind(key, type, l), false, "life floor")
	else:
		_build(key, type, l)
		while String(_looks[key].state) != "ready":
			_advance(key)


## Worker thread: decodes the two pictures, cuts the atlas into pages and turns the tile lists into triangle arrays.
static func _build(key: String, type: String, l: Dictionary) -> void:
	var dir: String = DIR % type
	var ground := ArtFile13.image(dir + String(l.ground))
	var atlas := ArtFile13.image(dir + String(l.atlas))
	atlas.convert(Image.FORMAT_RGBA8)
	var images: Array = [ground]
	for y in range(0, atlas.get_height(), PAGE_H):
		images.append(atlas.get_region(Rect2i(0, y, ATLAS_W, mini(PAGE_H, atlas.get_height() - y))))
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(dir + String(l.quads)).decompress(int(l.bytes), FileAccess.COMPRESSION_ZSTD))
	var o: Array = manifest(type).origin
	var org := Vector2(float(o[0]), float(o[1]))
	var layers := {}
	for name in raw:
		var bands := {}
		for b in raw[name].bands:
			var frames: Array = []
			for q in raw[name].bands[b]:
				frames.append(_quads(q, org, images))
			bands[int(b)] = frames
		layers[name] = {"frames": int(raw[name].frames), "hz": float(raw[name].hz), "bands": bands}
	_lock.lock()
	_done[key] = {"images": images, "layers": layers, "void": ground.get_pixel(0, ground.get_height() - 1)}
	_lock.unlock()


## [[page, points, uvs, indices]] of one tile list ([tile, x, y] ...), in the view's local pixels.
static func _quads(q: PackedInt32Array, org: Vector2, images: Array) -> Array:
	var per := {}
	for i in range(0, q.size(), 3):
		var page := q[i] / PAGE_TILES
		if not per.has(page):
			per[page] = PackedInt32Array()
		per[page].append(i)
	var out: Array = []
	for page in per:
		var at: PackedInt32Array = per[page]
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		pts.resize(at.size() * 4)
		uvs.resize(at.size() * 4)
		idx.resize(at.size() * 6)
		var size := Vector2((images[page + 1] as Image).get_size())
		for k in at.size():
			var i := at[k]
			var id: int = q[i] - int(page) * PAGE_TILES
			var p := Vector2(q[i + 1], q[i + 2]) * TILE - org
			var u := Vector2(id % (ATLAS_W / TILE), id / (ATLAS_W / TILE)) * TILE
			for c in 4:
				var d := Vector2(TILE if c == 1 or c == 2 else 0, TILE if c >= 2 else 0)
				pts[k * 4 + c] = p + d
				uvs[k * 4 + c] = (u + d) / size
			for c in 6:
				idx[k * 6 + c] = k * 4 + [0, 1, 2, 0, 2, 3][c]
		out.append([page, pts, uvs, idx])
	return out


## One step of a picture on its way: takes the worker's result, then one texture page a call.
static func _advance(key: String) -> void:
	var l: Dictionary = _looks[key]
	if String(l.state) == "load":
		if int(l.job) >= 0:
			if not WorkerThreadPool.is_task_completed(int(l.job)):
				return
			WorkerThreadPool.wait_for_task_completion(int(l.job))
			l.job = -1
		_lock.lock()
		var d: Dictionary = _done.get(key, {})
		_done.erase(key)
		_lock.unlock()
		l.merge(d, true)
		l["pages"] = []
		l.state = "pages"
	elif String(l.state) == "pages":
		l.pages.append(ImageTexture.create_from_image(l.images[l.pages.size()]))
		if l.pages.size() == l.images.size():
			l.erase("images")
			l.state = "ready"


## Once a frame: one step for one picture, then what is no longer needed is dropped.
static func pump() -> void:
	for key in _looks:
		if String(_looks[key].state) in ["load", "pages"]:
			var was := String(_looks[key].state)
			_advance(key)
			if was == "pages" or String(_looks[key].state) != was:
				break
	_drop()


## Lets go of the pictures no floor shows or waits for (one still on a worker thread goes when the worker is done).
static func _drop() -> void:
	var keep := {}
	for k in _facts:
		var key := _look_key(_facts[k])
		keep[key] = true
		if String(_looks.get(key, {}).get("state", "")) != "ready" and _shown.has(k):
			keep[_shown[k]] = true
	for key in _looks.keys():
		if not keep.has(key) and int(_looks[key].get("job", -1)) < 0:
			_looks.erase(key)


## The bunker view closed or shows another bunker: forget the other bunkers' floors and pictures.
static func leave(entrance_id: int = -1) -> void:
	for d in [_facts, _shown]:
		for k in d.keys():
			if entrance_id < 0 or not String(k).begins_with("%d/" % entrance_id):
				d.erase(k)
	_asked.clear()
	for key in _looks.keys():
		if entrance_id < 0 and int(_looks[key].get("job", -1)) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(_looks[key].job))
			_looks[key].job = -1
	if entrance_id < 0:
		_done.clear()
	_drop()


## Bytes of the pictures held: [textures, quads].
static func memory() -> Array:
	var t := 0
	var q := 0
	for key in _looks:
		for p in _looks[key].get("pages", []):
			t += (p as Texture2D).get_width() * (p as Texture2D).get_height() * 4
		for n in _looks[key].get("layers", {}):
			for b in _looks[key].layers[n].bands.values():
				for f in b:
					for r in f:
						q += r[1].size() * 16 + r[3].size() * 4
	return [t, q]


# ---------------------------------------------------------------- drawing
## The picture to draw now: the floor's look once it is whole, else the one it showed before. {} = none yet.
static func _picture(e: Dictionary, floor: Dictionary) -> Dictionary:
	var f := facts(e, floor)
	if f.is_empty():
		return {}
	var k := _key(e, floor)
	var key := _look_key(f)
	_want(key)
	if String(_looks[key].state) == "ready":
		_shown[k] = key
	elif not _shown.has(k) or not String(_shown[k]).begins_with(String(f.type) + "/") or String(_looks.get(_shown[k], {}).get("state", "")) != "ready":
		return {}
	return _looks[_shown[k]]


## The parts of a picture for these facts at time t: [[band, layer name, frame index]], in drawing order.
static func parts(layers: Dictionary, f: Dictionary, t: float) -> Array:
	var names: Array = LAYERS.duplicate()
	for i in f.posts.size():
		if f.posts[i]:
			names.append("crew%d" % i)
	var out: Array = []
	for n in names.size():
		var name: String = names[n]
		if not layers.has(name):
			continue
		var l: Dictionary = layers[name]
		var k := int(t * float(l.hz)) % int(l.frames)
		if name == "store" or name == "storew":
			k = int(f[name])
		for b in l.bands:
			if not (l.bands[b][k] as Array).is_empty():
				out.append([int(b), name, k, n])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[3] < b[3]))
	return out


static func _tint(floor: Dictionary) -> Color:
	return Color(0.80, 0.64, 0.62) if floor.has("occupied_by") else Color.WHITE


static func _draw_part(ci: CanvasItem, pic: Dictionary, part: Array, mod: Color) -> void:
	for r in pic.layers[part[1]].bands[part[0]][part[2]]:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), r[3], r[1], PackedColorArray([mod]), r[2], PackedInt32Array(),
			PackedFloat32Array(), (pic.pages[int(r[0]) + 1] as Texture2D).get_rid())


## The floor pass: the picture at rest, then what changes on the floor itself (band -1), below every unit.
static func draw_ground(ci: CanvasItem, floor: Dictionary, e: Dictionary, t: float) -> void:
	var pic := _picture(e, floor)
	if pic.is_empty():
		return
	var o: Array = manifest(type_of(floor)).origin
	var at := Rect2(-Vector2(float(o[0]), float(o[1])), (pic.pages[0] as Texture2D).get_size())
	var far := at.grow(4000.0)      # the look's own darkness goes on past the picture's edge
	var dark: Color = pic.void * _tint(floor)
	for r in [Rect2(far.position, Vector2(far.size.x, 4000.0)), Rect2(far.position.x, at.end.y, far.size.x, 4000.0),
			Rect2(far.position.x, at.position.y, 4000.0, at.size.y), Rect2(at.end.x, at.position.y, 4000.0, at.size.y)]:
		ci.draw_rect(r, dark)
	ci.draw_texture(pic.pages[0], at.position, _tint(floor))
	for part in parts(pic.layers, facts(e, floor), t):
		if part[0] < 0:
			_draw_part(ci, pic, part, _tint(floor))


## The sorted pass: one item a band, keyed by the middle of the band (x + y, the units' own key).
static func prop_items(ci: CanvasItem, floor: Dictionary, e: Dictionary, t: float) -> Array:
	var pic := _picture(e, floor)
	var out: Array = []
	if pic.is_empty():
		return out
	for part in parts(pic.layers, facts(e, floor), t):
		if part[0] >= 0:
			out.append([float(part[0]) + 0.5 + 0.001 * part[3], _draw_part.bind(ci, pic, part, _tint(floor))])
	return out
