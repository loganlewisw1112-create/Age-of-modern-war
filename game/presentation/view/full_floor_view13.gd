extends RefCounted
## G13 slice 2 WP11b: how a full floor (Storage, Workshop) is drawn in the bunker view. The art is ART2's layers
## (assets/art/g13_floor_<type>/manifest.json, s2-contracts D16): per view (hall / rooms) and state a ground, a ground loop, a shadow loop and
## sorted prop bands, all in the view's own projection (4 m a tile, 64 x 32 px tiles), so a layer lands at crop origin + pos - view origin in the
## view's local pixels. The view only reads (A27): the state drawn is FullFloor13.look_state, the stage is drawn only when the manifest says its art is
## approved (else the G12 `_building` props stand). Also the carrier's passenger layers (A42): bed under, passenger, lash over, chains.

const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")

const DIR := "res://assets/art/g13_floor_%s/"
const W := 20
const D := 14
const TW := 32.0
const TH := 16.0
const WH := 72.0
const LIP := 44.0
const MODES := ["hall", "rooms"]

## A46: the approved Workshop art bakes dismantled hulls and the bay-4 borer into its prop sheets; the bays hold the real sim vehicles, so those
## pixels are cleared when a sheet loads. One flag, easy to swap back. Table: type -> "state/sheet" -> [x, y, w, h, keep_yellow] in cell px
## (the same rect in every frame; keep_yellow leaves the crane's yellow beams). Hulls baked behind a shelf (props_4 emergency and shutdown) stay: open art item.
static var bay_standins := true
const STANDINS := {"workshop": {
	"running/props_0.png": [[618, 226, 130, 60, 0], [690, 208, 56, 18, 0]],
	"running/props_1.png": [[400, 25, 78, 62, 0], [518, 40, 71, 70, 0]],
	"running/props_3.png": [[545, 150, 150, 155, 1]],
	"emergency/props_1.png": [[285, 0, 70, 55, 0]],
	"emergency/props_2.png": [[530, 175, 192, 118, 0]],
	"emergency/props_3.png": [[655, 155, 95, 122, 1]],
	"shutdown/props_1.png": [[528, 172, 190, 112, 0]],
	"shutdown/props_3.png": [[520, 0, 120, 150, 0]]}}

static var _man := {}      # type -> manifest (a test may replace one)
static var _tex := {}      # file -> Texture2D of the layers in use; layers no longer in use are dropped (a prop sheet is about 50 MB)


## The ART2 manifest of a full floor type, {} when it has none.
static func manifest(type: String) -> Dictionary:
	if _man.has(type):
		return _man[type]
	var path := (DIR % type) + "manifest.json"
	var m := {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			m = parsed
	_man[type] = m
	return m


## Test hook: replace (or with {} reload) the manifest of a type.
static func set_manifest(type: String, m: Dictionary) -> void:
	if m.is_empty():
		_man.erase(type)
	else:
		_man[type] = m


static func _approved(m: Dictionary, mode: String, state: String) -> bool:
	return bool(m.get("draws", {}).get(mode, {}).get(state, {}).get("approved", false))


## "dig" | "fit" when the floor is being upgraded and its stage art is approved in the manifest, else "".
static func stage_art(floor: Dictionary, mode: String) -> String:
	var up: Dictionary = floor.get("room", {}).get("up13", {})
	var phase := String(up.get("phase", ""))
	if phase == "" or not FloorTypes13.TYPES.has(String(up.get("type", ""))):
		return ""
	return phase if _approved(manifest(String(up.type)), mode, phase) else ""


## The full floor type the view draws from the manifest: a finished full floor, or the type being dug / fitted when that stage's art is approved.
static func type_of(floor: Dictionary, mode: String) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.has("full13") and FloorTypes13.TYPES.has(String(room.full13)):
		return String(room.full13)
	if stage_art(floor, mode) != "":
		return String(room.up13.type)
	return ""


static func uses(floor: Dictionary, mode: String) -> bool:
	return type_of(floor, mode) != ""


## What is drawn: {type, mode, state, file (the ground's), approved}. The look state is the sim's (D10); a stage replaces it while approved.
static func drawn(floor: Dictionary, mode: String, w = null, e: Dictionary = {}) -> Dictionary:
	var type := type_of(floor, mode)
	if type == "":
		return {}
	var state := stage_art(floor, mode)
	if state == "":
		state = FullFloor13.look_state(floor, w, e)
	var man := manifest(type)
	var d: Dictionary = man.get("draws", {}).get(mode, {}).get(state, {})
	return {"type": type, "mode": mode, "state": state, "file": String(d.get("ground", {}).get("file", "")), "approved": bool(d.get("approved", false))}


## The hall's frame in local px (the view's own bounds: both walls, the front lips, the west dig zone's 6 tiles are kept by the caller).
static func hall_bounds() -> Rect2:
	return Rect2(-D * TW - 20.0, -WH - 40.0, (W + D) * TW + 40.0, (W + D) * TH + WH + LIP + 64.0)


## The fixed frame of the Back Rooms view: the hall, every back room of the type (walls up, a lip below) and the approved rooms picture's own crop.
## Computed from the data only, so it never moves (no pan, no zoom).
static func rooms_bounds(type: String) -> Rect2:
	var r := hall_bounds()
	var rooms: Array = FloorTypes13.TYPES.get(type, {}).get("back_rooms", [])
	for room in rooms:
		var rc: Array = room.rect
		for k in 4:
			var x: float = float(rc[0]) + (float(rc[2]) if k % 2 == 1 else 0.0)
			var y: float = float(rc[1]) + (float(rc[3]) if k >= 2 else 0.0)
			var p := Vector2((x - y) * TW, (x + y) * TH)
			r = r.expand(p + Vector2(0.0, LIP)).expand(p + Vector2(0.0, -WH - 8.0)).expand(p + Vector2(-24.0, 0.0)).expand(p + Vector2(24.0, 0.0))
	var v: Dictionary = manifest(type).get("views", {}).get("rooms", {})
	if v.has("crop") and v.has("origin"):
		var c: Array = v.crop
		var o: Array = v.origin
		r = r.merge(Rect2(float(c[0]) - float(o[0]), float(c[1]) - float(o[1]), float(c[2]), float(c[3])))
	return r


# ---------------------------------------------------------------- layers
static func _layer_files(d: Dictionary) -> Array:
	var out: Array = []
	for key in ["ground", "ground_anim", "shadow"]:
		if d.get(key, {}).has("file"):
			out.append(String(d[key].file))
	for p in d.get("props", []):
		out.append(String(p.file))
	return out


## The stand-in rects of a layer file ("hall_running/props_1.png" -> the "running/props_1.png" entry), [] when none or the flag is off.
static func standin_rects(type: String, file: String) -> Array:
	if not bay_standins:
		return []
	var parts := file.split("/")
	if parts.size() != 2:
		return []
	var state := String(parts[0]).get_slice("_", 1)
	return STANDINS.get(type, {}).get(state + "/" + String(parts[1]), [])


## Clear `rects` in every frame cell of a sheet (cell w x h, `cols` per row, `frames` frames).
static func clear_standins(img: Image, rects: Array, cell: Vector2i, cols: int, frames: int) -> void:
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	for k in frames:
		var o := Vector2i((k % cols) * cell.x, (k / cols) * cell.y)
		for r in rects:
			var rc := Rect2i(o.x + int(r[0]), o.y + int(r[1]), mini(int(r[2]), cell.x - int(r[0])), mini(int(r[3]), cell.y - int(r[1])))
			if int(r[4]) == 0:
				img.fill_rect(rc, Color(0, 0, 0, 0))
				continue
			for y in range(rc.position.y, rc.end.y):
				for x in range(rc.position.x, rc.end.x):
					var c := img.get_pixel(x, y)
					if c.a > 0.0 and not (c.r > 0.65 and c.g > 0.45 and c.b < 0.4):
						img.set_pixel(x, y, Color(0, 0, 0, 0))


## Layer sheets decode on worker threads (about 0.8 s for a floor picture's 7 PNGs, measured wp11e-hitch.log); a texture is made on the main thread once
## its image is ready (about 9 ms). `threaded` false loads synchronously (tests).
static var threaded := true
static var _imgs := {}     # path -> decoded Image, waiting for its texture
static var _jobs := {}     # path -> worker task id
static var _lock := Mutex.new()


static func _decode(path: String, type: String, file: String, layer: Dictionary) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	var rects := standin_rects(type, file)
	if not rects.is_empty() and layer.has("cell"):
		var cl: Array = layer.cell
		clear_standins(img, rects, Vector2i(int(cl[0]), int(cl[1])), maxi(1, int(layer.get("cols", 1))), maxi(1, int(layer.get("frames", 1))))
	return img


static func _job(path: String, type: String, file: String, layer: Dictionary) -> void:
	var img := _decode(path, type, file, layer)
	_lock.lock()
	_imgs[path] = img
	_lock.unlock()


## The layer's texture, null while its image is still decoding (the job starts on the first ask) or when the file is missing.
static func _texture(type: String, file: String, layer := {}) -> Texture2D:
	var path := (DIR % type) + file
	if _tex.has(path):
		return _tex[path]
	if threaded:
		if not _jobs.has(path):
			_jobs[path] = WorkerThreadPool.add_task(_job.bind(path, type, file, layer.duplicate()))
			return null
		if not WorkerThreadPool.is_task_completed(int(_jobs[path])):
			return null
		WorkerThreadPool.wait_for_task_completion(int(_jobs[path]))
		_jobs.erase(path)
		_lock.lock()
		var done: Image = _imgs.get(path)
		_imgs.erase(path)
		_lock.unlock()
		_tex[path] = null if done == null else ImageTexture.create_from_image(done)
		return _tex[path]
	var img := _decode(path, type, file, layer)
	_tex[path] = null if img == null else ImageTexture.create_from_image(img)
	return _tex[path]


## True once every layer of the picture has its texture (or is known missing); asking starts the missing ones, all in parallel.
static func ready(type: String, d: Dictionary) -> bool:
	var all := true
	var layers: Array = []
	for key in ["ground", "ground_anim", "shadow"]:
		if d.get(key, {}).has("file"):
			layers.append(d[key])
	layers.append_array(d.get("props", []))
	for l in layers:
		_texture(type, String(l.file), l)
		if not _tex.has((DIR % type) + String(l.file)):
			all = false
	return all


## Keep only the layers of the picture being drawn.
static func _keep(type: String, d: Dictionary) -> void:
	var keep := {}
	for f in _layer_files(d):
		keep[(DIR % type) + f] = true
	for path in _tex.keys():
		if not keep.has(path):
			_tex.erase(path)


## The loop's frame at time t: every layer of a picture shares it (32 frames at the manifest's hz).
static func frame_at(d: Dictionary, t: float) -> int:
	var loop: Dictionary = d.get("loop", {})
	var n := maxi(1, int(loop.get("frames", 1)))
	return int(floor(t * float(loop.get("hz", 1.0)))) % n


static func _origin_shift(man: Dictionary, mode: String) -> Vector2:
	var v: Dictionary = man.get("views", {}).get(mode, {})
	var c: Array = v.get("crop", [0, 0, 0, 0])
	var o: Array = v.get("origin", [0, 0])
	return Vector2(float(c[0]) - float(o[0]), float(c[1]) - float(o[1]))


static func _draw_one(ci: CanvasItem, type: String, man: Dictionary, mode: String, layer: Dictionary, k: int, mod: Color) -> void:
	if layer.is_empty():
		return
	var tex := _texture(type, String(layer.file), layer)
	if tex == null:
		return
	var cell: Array = layer.cell
	var cols := maxi(1, int(layer.get("cols", 1)))
	var frame := k % maxi(1, int(layer.get("frames", 1)))
	var src := Rect2(float((frame % cols) * int(cell[0])), float((frame / cols) * int(cell[1])), float(cell[0]), float(cell[1]))
	var pos: Array = layer.get("pos", [0, 0])
	var at := _origin_shift(man, mode) + Vector2(float(pos[0]), float(pos[1]))
	ci.draw_texture_rect_region(tex, Rect2(at, src.size), src, mod)


## The floor layer: ground, its loop and the shadows (below every unit).
static func draw_ground(ci: CanvasItem, floor: Dictionary, mode: String, w, e: Dictionary, t: float, mod: Color) -> void:
	var d := drawn(floor, mode, w, e)
	if d.is_empty():
		return
	var man := manifest(String(d.type))
	var lay: Dictionary = man.draws[mode][String(d.state)]
	_keep(String(d.type), lay)
	if not ready(String(d.type), lay):
		return
	var k := frame_at(lay, t)
	_draw_one(ci, String(d.type), man, mode, lay.get("ground", {}), 0, mod)
	_draw_one(ci, String(d.type), man, mode, lay.get("ground_anim", {}), k, mod)
	_draw_one(ci, String(d.type), man, mode, lay.get("shadow", {}), k, mod)


## The prop bands as [sort key, Callable] items for the view's sorted pass: the key is the band's depth in tiles (x + y), the unit key's scale.
static func prop_items(ci: CanvasItem, floor: Dictionary, mode: String, w, e: Dictionary, t: float, mod: Color) -> Array:
	var d := drawn(floor, mode, w, e)
	var out: Array = []
	if d.is_empty():
		return out
	var type := String(d.type)
	var man := manifest(type)
	var lay: Dictionary = man.draws[mode][String(d.state)]
	if not ready(type, lay):
		return out
	var k := frame_at(lay, t)
	for p in lay.get("props", []):
		out.append([float(p.get("sort_key", {}).get("depth_tiles", 0.0)), _draw_one.bind(ci, type, man, mode, p, k, mod)])
	return out


# ---------------------------------------------------------------- carrier with a passenger (A42)
## Draw list of the layers around a passenger vehicle on a carrier deck, in order: bed (under), passenger, lash (over), then one chain per tie point.
## `entry` is the carrier's manifest entry, `row` its facing row, `stage` the arms stage 0-3. Empty without a passenger. Cell px, top-left origin.
## Chains run from each `passenger_layers.tie_points.stages[stage][row]` entry to the lower hull corners of the passenger cell (the nearer of the left and right corner).
static func carrier_parts(entry: Dictionary, row: int, stage: int, passenger: bool, pass_size := Vector2(64.0, 48.0), pass_pivot := Vector2(32.0, 36.0)) -> Array:
	if not passenger:
		return []
	var out: Array = []
	var anchors: Array = entry.get("deck_anchor", {}).get("travel", [])
	var a: Array = anchors[row] if row < anchors.size() else [0.0, 0.0]
	var anchor := Vector2(float(a[0]), float(a[1]))
	out.append({"kind": "bed", "frame": "bed_%d" % stage, "row": row})
	out.append({"kind": "passenger", "row": (row + 4) % 8, "anchor": anchor})
	out.append({"kind": "lash", "frame": "lash_%d" % stage, "row": row})
	var stages: Array = entry.get("passenger_layers", {}).get("tie_points", {}).get("stages", [])   # [stage][row] = four deck rings, cell px
	var ties: Array = []
	if stage < stages.size() and row < (stages[stage] as Array).size():
		ties = stages[stage][row]
	var left := anchor + Vector2(-pass_size.x * 0.5, pass_size.y - pass_pivot.y)    # lower hull corners of the passenger cell
	var right := anchor + Vector2(pass_size.x * 0.5, pass_size.y - pass_pivot.y)
	for i in ties.size():
		var p := Vector2(float(ties[i][0]), float(ties[i][1]))
		out.append({"kind": "chain", "from": p, "to": left if p.distance_squared_to(left) <= p.distance_squared_to(right) else right})
	return out


## The carrier's manifest entry (assets/art/g13_carrier/manifest.json), {} when missing.
static var _carrier := {}


static func carrier_entry() -> Dictionary:
	if _carrier.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_carrier/manifest.json"))
		if parsed is Dictionary:
			_carrier = parsed.get("vehicles", {}).get("a_g13_carrier", {})
	return _carrier


static var _layers: Texture2D = null


## The layers sheet (bed_n / lash_n for every facing row): 8 columns of cells, rows are facings.
static func carrier_layers() -> Texture2D:
	if _layers == null:
		var f: String = String(carrier_entry().get("sheets", {}).get("layers", {}).get("file", ""))
		if f != "":
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_carrier/" + f))
			if img != null and not img.is_empty():
				_layers = ImageTexture.create_from_image(img)
	return _layers


## One layer frame (bed_n or lash_n) of a facing row, drawn at the carrier cell's top-left `origin`, scaled by k.
static func draw_layer(ci: CanvasItem, tex: Texture2D, entry: Dictionary, frame: String, row: int, origin: Vector2, k: float, mod: Color) -> void:
	if tex == null:
		return
	var names: Array = entry.get("sheets", {}).get("layers", {}).get("frames", [])
	var i := names.find(frame)
	if i < 0:
		return
	var fw := float(entry.get("fw", 185))
	var fh := float(entry.get("fh", 148))
	ci.draw_texture_rect_region(tex, Rect2(origin, Vector2(fw, fh) * k), Rect2(float(i) * fw, float(row) * fh, fw, fh), mod)
