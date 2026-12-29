extends RefCounted
## G13 slice 9 (LOG-05i-R): the reader of the power grid's pictures, assets/art/g13_grid (made by tools/art/g13_grid_sheet.gd). Only the manifest is held until a picture
## is asked for; a sheet is decoded on a worker thread and is let go when it was not drawn for IDLE_MS. Nothing in here runs by itself: the caller gives the frame,
## counted from the event it shows (a line trips, a substation is switched off, a repair step is done).
##
## USE
##   var art = GridArt13.shared();  art.tick()                                      # once a frame, before drawing
##   art.draw(self, "sub", "tripped", frame, spot, scale)                           # spot: the screen place of metre (181, 15.25) of the terminal floor, art.sub_spot
##   art.draw(self, "line", "carry", frame, place, scale)                           # place: the module's west end, the middle of the cable trough; the next one is
##                                                                                  #   line_step further; "cut" and "repair" stand for 4 modules
##   art.draw(self, "icons", "line_cut", frame, middle, scale)
##   art.frame_at("sub", "trip", seconds)                                           # a loop goes round, a clip stays at its last frame
## What is not decoded yet is left out and draw() says false; art.want(group, key) asks for it before it is needed.
## Budget: hand the Pool of the other bunker art (mag_art13.gd) to _init and this reader joins it.
const DIR := "res://assets/art/g13_grid/"
const FORMAT := "g13 grid 1"
const IDLE_MS := 1500         # PROVISIONAL
const LAYERS := ["still", "move", "fx"]

static var _shared = null

var dir := DIR
var hz := 12.0
var sub_spot := Vector2.ZERO
var line_step := Vector2.ZERO
var line_r := 0.0
var line_box_every := 0
var threaded := true          # false: decode in line (tests, tools)
var clock_test := -1
var loads := 0
var _man := {}
var _live := {}               # file -> {tex, bytes, seen}
var _jobs := {}               # file -> {id, out}
var _bad := {}
var _later := {}              # file -> the time from which it may be asked for again (the pool was full)
var _pool = null


static func shared(pool = null):
	if _shared == null:
		_shared = new(pool)
		var why: String = _shared.open()
		if why != "":
			push_warning("grid art refused: " + why)
	return _shared


func _init(pool = null) -> void:
	_pool = pool
	if _pool != null:
		_pool.join(bytes, give)


## Reads the manifest. "" when it is good, or what is wrong with it.
func open(where := DIR) -> String:
	dir = where
	var m = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json")) if FileAccess.file_exists(dir + "manifest.json") else null
	if not (m is Dictionary) or String(m.get("format", "")) != FORMAT:
		return "no manifest of this format in " + dir
	_man = m
	hz = float(m.hz)
	sub_spot = Vector2(m.sub_spot[0], m.sub_spot[1])
	line_step = Vector2(m.line_step[0], m.line_step[1])
	line_r = float(m.line_r)
	line_box_every = int(m.line_box_every)
	return ""


# ================================================================== what there is
func keys(group: String) -> Array:
	return _man.get(group, {}).keys()


## The picture a clip starts from and the one it ends on: {"from", "to"}; {} for a loop.
func ends(group: String, key: String) -> Dictionary:
	var e: Dictionary = _man[group][key]
	return {"from": e.from, "to": e.to} if e.has("to") else {}


func frames(group: String, key: String) -> int:
	var n := 1
	for l in _layers(group, key):
		n = maxi(n, int(l.get("frames", 1)))
	return n


func frame_at(group: String, key: String, seconds: float) -> int:
	var n := frames(group, key)
	var f := maxi(0, int(floor(seconds * hz)))
	return f % n if bool(_man[group][key].get("loop", true)) else mini(f, n - 1)


func _entry(group: String, key: String) -> Dictionary:
	var e: Dictionary = _man.get(group, {}).get(key, {})
	return _man[group].get(String(e.reverse_of), {}) if e.has("reverse_of") else e


func _layers(group: String, key: String) -> Array:
	var e := _entry(group, key)
	if e.has("file"):
		return [e]
	return LAYERS.filter(func(l): return e.has(l)).map(func(l): return e[l])


## [[file, the part of the sheet, the picture's place from the anchor], ...] in the order they are laid on each other.
func parts(group: String, key: String, frame: int) -> Array:
	if _man.get(group, {}).get(key, {}).has("reverse_of"):
		frame = frames(group, key) - 1 - frame
	var out: Array = []
	for l in _layers(group, key):
		var i := 0
		if l.has("seq"):
			i = int(l.seq[posmod(frame, l.seq.size())])
		var size := Vector2i(int(l.size[0]), int(l.size[1]))
		var cols := int(l.get("cols", 1))
		out.append([String(l.file), Rect2i(Vector2i(i % cols, i / cols) * size, size), -Vector2i(int(l.at[0]), int(l.at[1]))])
	return out


# ================================================================== loading
func _now() -> int:
	return clock_test if clock_test >= 0 else Time.get_ticks_msec()


func bytes() -> int:
	var n := 0
	for f in _live:
		n += int(_live[f].bytes)
	return n


## The pool asks for room: what is not being drawn goes. Returns the bytes let go.
func give(size: int) -> int:
	var got := 0
	for f in _live.keys():
		if got < size and _now() - int(_live[f].seen) > 100:
			got += int(_live[f].bytes)
			_live.erase(f)
	return got


## Asks for every sheet of a picture. True when all are there.
func want(group: String, key: String) -> bool:
	var all := true
	for p in parts(group, key, 0):
		all = _want(p[0]) and all
	return all


func _want(file: String) -> bool:
	if _live.has(file):
		_live[file].seen = _now()
		return true
	if _bad.has(file) or _jobs.has(file) or int(_later.get(file, 0)) > _now():
		return false
	var out := []
	if threaded:
		_jobs[file] = {"id": WorkerThreadPool.add_task(_decode.bind(dir + file, out)), "out": out}
		return false
	_decode(dir + file, out)
	return _land(file, out)


static func _decode(path: String, out: Array) -> void:
	var im: Image = null
	if FileAccess.file_exists(path):
		im = Image.new()
		if im.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			im = null
	elif ResourceLoader.exists(path):      # an exported game holds the imported texture
		im = (load(path) as Texture2D).get_image()
		if im != null and im.is_compressed():
			im.decompress()
	out.append(im)


func _land(file: String, out: Array) -> bool:
	var im: Image = out[0] if out.size() > 0 else null
	if im == null or im.is_empty():
		_bad[file] = true
		push_warning("grid art: %s does not open" % file)
		return false
	var size := im.get_width() * im.get_height() * 4
	if _pool != null and not _pool.room(size, give):
		_later[file] = _now() + 500
		return false
	loads += 1
	_live[file] = {"tex": ImageTexture.create_from_image(im), "bytes": size, "seen": _now()}
	return true


## Once a frame: takes in what the workers have done, one sheet a frame, and lets go of what was not drawn for a while.
func tick() -> void:
	for f in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[f].id):
			WorkerThreadPool.wait_for_task_completion(_jobs[f].id)
			var out: Array = _jobs[f].out
			_jobs.erase(f)
			_land(f, out)
			break
	for f in _live.keys():
		if _now() - int(_live[f].seen) > IDLE_MS:
			_live.erase(f)


func draw(ci: CanvasItem, group: String, key: String, frame: int, at: Vector2, scale := 1.0, tint := Color.WHITE) -> bool:
	if not want(group, key):
		return false
	for p in parts(group, key, frame):
		ci.draw_texture_rect_region(_live[p[0]].tex, Rect2(at + Vector2(p[2]) * scale, Vector2(p[1].size) * scale), Rect2(p[1]), tint)
	return true


## The sheet of a loaded file, for tests and for a Control that wants an AtlasTexture; null while it is not there.
func sheet(file: String) -> Texture2D:
	return _live[file].tex if _want(file) else null
