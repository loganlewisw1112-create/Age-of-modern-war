extends RefCounted
## G13 slice 2 WP11b: how a full floor (Storage, Workshop) is drawn in the bunker view. The art is ART2's layers
## (assets/art/g13_floor_<type>/manifest.json, s2-contracts D16): per view (hall / rooms) and state a ground, a ground loop, a shadow loop and
## sorted prop bands, all in the view's own projection (4 m a tile, 64 x 32 px tiles), so a layer lands at pos - view origin in the view's local
## pixels (`origin` = where tile (0, 0) lies in the crop image the layers are cut to). The view only reads (A27): the state drawn is FullFloor13.look_state, the stage is drawn only when the manifest says its art is
## approved (else the G12 `_building` props stand). Also the carrier's passenger layers (A42): bed under, passenger, lash over, chains.

const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const Lab13View = preload("res://presentation/view/lab_view13.gd")   # slice 6
const Life = preload("res://presentation/view/life_view13.gd")   # slice 3: the life floors draw themselves

const AirFloor13 = preload("res://presentation/view/air_floor13.gd")  # slice 5: the air floors' own pictures
const MaglevFloor13 = preload("res://presentation/view/maglev_floor13.gd")  # slice 9: the maglev terminal

const DIR := "res://assets/art/g13_floor_%s/"
const W := 20
const D := 14
const TW := 32.0
const TH := 16.0
const WH := 72.0
const LIP := 44.0
const MODES := ["hall", "rooms"]

## A46 / B-128: the approved Workshop art bakes the repair-bay vehicles into the hall. The exporter (tools/art/g13_fullfloor_sprites.gd) writes them as their
## own props (`standin: true`, drawn last), so the view just skips them: the bays hold the real sim vehicles. One flag, easy to swap back.
static var show_standins := false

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


## A52 / B-145: the dig and fit-out stage loops (assets/art/g13_floor_stages/manifest.json, tools/art/g13_fullfloor_sprites.gd --stages). `ad_pass[type][phase]`
## is the art director's verdict: true draws the stage art (OWNER REVIEW PENDING), false leaves G12's `_building` props. Flipping the flag is the only switch.
const STAGE_KEY := "stages"        # the layer key of the stage directory (DIR % STAGE_KEY)
static var _stage_man := {}
static var _stage_loaded := false


static func stage_manifest() -> Dictionary:
	if not _stage_loaded:
		_stage_loaded = true
		var path := (DIR % STAGE_KEY) + "manifest.json"
		if FileAccess.file_exists(path):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_stage_man = parsed
	return _stage_man


## Test hook: replace (or with {} reload from the file) the stage manifest.
static func set_stage_manifest(m: Dictionary) -> void:
	_stage_man = m
	_stage_loaded = not m.is_empty()


## The loop the sim's progress picks: "dig1" | "dig2" | "fit1" | "fit2" (the first half of the phase shows the first), "" without art.
static func stage_sub(floor: Dictionary, mode: String) -> String:
	var up: Dictionary = floor.get("room", {}).get("up13", {})
	var phase := String(up.get("phase", ""))
	var type := String(up.get("type", ""))
	if phase == "" or not FloorTypes13.TYPES.has(type):
		return ""
	var man := stage_manifest()
	if not bool(man.get("ad_pass", {}).get(type, {}).get(phase, false)):
		return ""
	# B-221: `ticks` is what is left of THIS phase, so the phase's own length is the divisor (dig = 2/3 of `total`, fit = the rest; the sim's _dig_total).
	var total := int(up.get("total", 1))
	var dig_len := total * 2 / 3 if total > 2 else 1
	var plen := maxf(1.0, float(dig_len if phase == "dig" else total - dig_len))
	var done := clampf(1.0 - float(up.get("ticks", 0)) / plen, 0.0, 1.0)
	var sub := phase + ("1" if done < 0.5 else "2")
	return sub if man.get("draws", {}).get(type, {}).get(mode, {}).has(sub) else ""


## "dig" | "fit" when the floor is being upgraded and its stage art has the art director's pass, else "".
static func stage_art(floor: Dictionary, mode: String) -> String:
	return String(floor.get("room", {}).get("up13", {}).get("phase", "")) if stage_sub(floor, mode) != "" else ""


## The full floor type the view draws from the manifest: a finished full floor, or the type being dug / fitted when that stage's art has the pass.
static func type_of(floor: Dictionary, mode: String) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.has("full13") and FloorTypes13.TYPES.has(String(room.full13)) and not manifest(String(room.full13)).is_empty():   # no picture yet (slice 4 hub): the plain hall
		return String(room.full13)
	if stage_art(floor, mode) != "":
		return String(room.up13.type)
	return ""


static func uses(floor: Dictionary, mode: String) -> bool:
	return type_of(floor, mode) != "" or Life.uses(floor) or AirFloor13.uses(floor) or MaglevFloor13.uses(floor)


## What is drawn: {type, mode, state, file (the ground's), approved}. The look state is the sim's (D10); a stage replaces it. A stage also has `stage` (its loop).
static func drawn(floor: Dictionary, mode: String, w = null, e: Dictionary = {}) -> Dictionary:
	var type := type_of(floor, mode)
	if type == "":
		return {}
	var sub := stage_sub(floor, mode) if not floor.get("room", {}).has("full13") else ""
	if sub != "":
		var sd: Dictionary = stage_manifest().draws[type][mode][sub]
		return {"type": type, "mode": mode, "state": stage_art(floor, mode), "stage": sub, "file": String(sd.get("ground", {}).get("file", "")), "approved": true}
	var state := Lab13View.hall_state(e, floor, FullFloor13.look_state(floor, w, e))   # slice 6: a lab nobody works in is empty and dark
	var man := manifest(type)
	var d: Dictionary = man.get("draws", {}).get(mode, {}).get(state, {})
	return {"type": type, "mode": mode, "state": state, "file": String(d.get("ground", {}).get("file", "")), "approved": bool(d.get("approved", false))}


## The manifest and layer set a drawn picture reads: {key (texture directory key), man, lay}. A stage reads the stage manifest's per-type views.
static func _source(d: Dictionary) -> Dictionary:
	var type := String(d.type)
	var mode := String(d.mode)
	if d.has("stage"):
		var sm := stage_manifest()
		return {"key": STAGE_KEY, "man": {"views": sm.views[type]}, "lay": sm.draws[type][mode][String(d.stage)]}
	var man := manifest(type)
	return {"key": type, "man": man, "lay": man.draws[mode][String(d.state)]}


## The hall's frame in local px (the view's own bounds: both walls, the front lips, the west dig zone's 6 tiles are kept by the caller).
static func hall_bounds() -> Rect2:
	return Rect2(-D * TW - 20.0, -WH - 40.0, (W + D) * TW + 40.0, (W + D) * TH + WH + LIP + 64.0)


## The fixed frame of the Back Rooms view: the hall and every back room of the type (walls up, a lip below). The approved picture's canvas crop is NOT
## part of it (B-129: its empty margins held the fit one 0.25 step down; the opaque picture is 1488 x 778 px). Computed from the data only, so it never moves (no pan, no zoom).
static func rooms_bounds(type: String) -> Rect2:
	var r := hall_bounds()
	var rooms: Array = FloorTypes13.TYPES.get(type, {}).get("back_rooms", [])
	for room in rooms:
		var rc: Array = room.rect
		if float(rc[0]) >= W:
			continue   # slice 6: the add-on strip has its own mode and frame (lab_view13.gd); no other type has a room east of the hall
		for k in 4:
			var x: float = float(rc[0]) + (float(rc[2]) if k % 2 == 1 else 0.0)
			var y: float = float(rc[1]) + (float(rc[3]) if k >= 2 else 0.0)
			var p := Vector2((x - y) * TW, (x + y) * TH)
			r = r.expand(p + Vector2(0.0, LIP)).expand(p + Vector2(0.0, -WH - 8.0)).expand(p + Vector2(-24.0, 0.0)).expand(p + Vector2(24.0, 0.0))
	return r


# ---------------------------------------------------------------- the scaffold of bay 4 (B-346)
## The approved Workshop has a cutter scaffold on bay 4, for the Leviathan's cutterhead. A layer it stands in carries it as its own sheet (`scaffold`, drawn right
## after the layer) and the few pixels that show only without it (`scaffold_off`). While a smaller vehicle has bay 4 the scaffold is rolled away.
const SCAFFOLD_PARTS := ["scaffold", "scaffold_off"]
const SCAFFOLD_FOR := ["a_mb_leviathan"]                # who is worked on from it
const SCAFFOLD_ROOM := Rect2(17.0, 0.8, 3.0, 4.8)       # tiles: a hull whose centre is here has bay 4 (bays 3 + 4: x 17.25) or is still leaving it
const SCAFFOLD_TIME := 0.6                              # seconds it takes to come or go


## True while the scaffold stands in bay 4 of `floor`: always, but while a vehicle that does not need it is in the bay or has the order to drive there, from this
## floor or from another one of the bunker `e`. Reads only.
static func scaffold_stands(floor: Dictionary, e: Dictionary) -> bool:
	if String(floor.get("room", {}).get("full13", "")) != "workshop":
		return true
	var fid := int(floor.get("id", -1))
	var floors: Array = e.get("understrike_floors", [])
	for level in (floors if not floors.is_empty() else [floor]):
		var here := int(level.get("id", -1)) == fid
		for unit in level.get("vehicles", []):
			if SCAFFOLD_FOR.has(String(unit.get("def", ""))):
				continue
			var order: Dictionary = unit.get("uorder", {})
			if String(order.get("type", "")) in Trips13.MOVING_ORDERS and int(order.get("floor_id", fid if here else -1)) == fid \
					and order.get("target") is Vector2 and SCAFFOLD_ROOM.has_point(order.target):
				return false
			if here and SCAFFOLD_ROOM.has_point(unit.ufp if unit.get("ufp") is Vector2 else FullFloor13.bay_spot(floor, unit)):
				return false
	return true


# ---------------------------------------------------------------- layers
static func _layer_files(d: Dictionary) -> Array:
	var out: Array = []
	for key in ["ground", "ground_anim", "shadow"]:
		if d.get(key, {}).has("file"):
			out.append(String(d[key].file))
	for p in d.get("props", []):
		if not skipped(p):
			out.append(String(p.file))
	return out


## The scaffold sheets of a picture (B-346), [] on a floor without one.
static func _scaffold_layers(d: Dictionary) -> Array:
	var out: Array = []
	for l in [d.get("shadow", {})] + (d.get("props", []) as Array):
		for part in SCAFFOLD_PARTS:
			if l.has(part):
				out.append(l[part])
	return out


## True for a layer the view does not draw: a vehicle stand-in (see show_standins).
static func skipped(layer: Dictionary) -> bool:
	return bool(layer.get("standin", false)) and not show_standins


## Layer sheets decode on worker threads (about 0.8 s for a floor picture's 7 PNGs, measured wp11e-hitch.log); a texture is made on the main thread once
## its image is ready (about 9 ms). `threaded` false loads synchronously (tests).
static var threaded := true
static var _imgs := {}     # path -> decoded Image, waiting for its texture
static var _jobs := {}     # path -> worker task id
static var _lock := Mutex.new()


static func _decode(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	return img


static func _job(path: String) -> void:
	var img := _decode(path)
	_lock.lock()
	_imgs[path] = img
	_lock.unlock()


## Waits for the sheets still decoding (under a second) and drops them. Slice 4: a game left while a floor's picture was loading did not end: the engine
## hung in its shutdown with our tasks in the pool, as in B-095 and B-101.
static func finish_jobs() -> void:
	for id in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(int(id))
	_jobs.clear()
	_imgs.clear()


## The layer's texture, null while its image is still decoding (the job starts on the first ask) or when the file is missing.
static func _texture(type: String, file: String, layer := {}) -> Texture2D:
	var path := (DIR % type) + file
	if _tex.has(path):
		return _tex[path]
	if threaded:
		if not _jobs.has(path):
			_jobs[path] = WorkerThreadPool.add_task(_job.bind(path))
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
	var img := _decode(path)
	_tex[path] = null if img == null else ImageTexture.create_from_image(img)
	return _tex[path]


## True once every layer of the picture has its texture (or is known missing); asking starts the missing ones, all in parallel.
static func ready(type: String, d: Dictionary) -> bool:
	var all := true
	var layers: Array = []
	for key in ["ground", "ground_anim", "shadow"]:
		if d.get(key, {}).has("file"):
			layers.append(d[key])
	for p in d.get("props", []):
		if not skipped(p):
			layers.append(p)
	layers.append_array(_scaffold_layers(d))
	for l in layers:
		_texture(type, String(l.file), l)
		if not _tex.has((DIR % type) + String(l.file)):
			all = false
	return all


static var _whole := {}   # the last whole picture that stood: {floor: its id, d: what drawn() said}


## G13 slice 4: the picture that stands on this floor now, in drawn()'s shape: the one the floor asks for once all its layers are there, until then the last
## whole one of the same floor. A raid, a lockdown or a power cut changes the look, and the floor went bare, walls and all, while the new layers decoded.
## {} while a floor just opened has no picture yet.
static func standing(floor: Dictionary, mode: String, w = null, e: Dictionary = {}) -> Dictionary:
	var d := drawn(floor, mode, w, e)
	if d.is_empty():
		return d
	var id := int(floor.get("id", -1))
	var src := _source(d)
	if ready(String(src.key), src.lay):
		_whole = {"floor": id, "d": d}
	elif not _whole.is_empty() and (int(_whole.floor) != id or String(_whole.d.type) != String(d.type) or not _loaded(_whole.d)):
		_whole = {}
	_keep([d] if _whole.is_empty() else [d, _whole.d])
	return _whole.get("d", {})


## Every layer of a picture is in _tex (asking starts nothing).
static func _loaded(d: Dictionary) -> bool:
	var src := _source(d)
	return (_layer_files(src.lay) + _scaffold_layers(src.lay).map(func(l): return String(l.file))).all(func(f): return _tex.has((DIR % String(src.key)) + String(f)))


## Keep only the layers of these pictures: the one asked for and the one that stands.
static func _keep(pictures: Array) -> void:
	var keep := {}
	for d in pictures:
		var src := _source(d)
		for f in _layer_files(src.lay):
			keep[(DIR % String(src.key)) + f] = true
		for l in _scaffold_layers(src.lay):
			keep[(DIR % String(src.key)) + String(l.file)] = true
	for path in _tex.keys():
		if not keep.has(path):
			_tex.erase(path)


## The loop's frame at time t: every layer of a picture shares it (32 frames at the manifest's hz).
static func frame_at(d: Dictionary, t: float) -> int:
	var loop: Dictionary = d.get("loop", {})
	var n := maxi(1, int(loop.get("frames", 1)))
	var hz := float(loop.get("hz", 1000.0 / float(loop.ms) if loop.has("ms") else 1.0))
	return int(floor(t * hz)) % n


## B-337: the exporter's `origin` already has the crop's corner taken off (it lies in the crop image, as `pos` does). Taking the crop off here again drew
## every full floor 20 px right and 30 px down of the hall: the bays stood beside the vehicles and the hall's front lips covered the floor's edge.
static func _origin_shift(man: Dictionary, mode: String) -> Vector2:
	var o: Array = man.get("views", {}).get(mode, {}).get("origin", [0, 0])
	return -Vector2(float(o[0]), float(o[1]))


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


## A layer with its share of the scaffold: `scaffold` 1 stands (the approved picture), 0 rolled away, between them on its way (B-346).
static func _draw_layer(ci: CanvasItem, type: String, man: Dictionary, mode: String, layer: Dictionary, k: int, mod: Color, scaffold: float) -> void:
	for part in layer_parts(layer, scaffold):
		_draw_one(ci, type, man, mode, part[0], k, Color(mod, mod.a * float(part[1])))


## What _draw_layer draws, in order: [record, how much of it shows].
static func layer_parts(layer: Dictionary, scaffold: float) -> Array:
	var out: Array = [[layer, 1.0]]
	if scaffold > 0.0 and layer.has("scaffold"):
		out.append([layer.scaffold, scaffold])
	if scaffold < 1.0 and layer.has("scaffold_off"):
		out.append([layer.scaffold_off, 1.0 - scaffold])
	return out


## The floor layer: ground, its loop and the shadows (below every unit).
## `look` is the picture the view settled on for this frame (standing()); without it the loader is asked here.
static func draw_ground(ci: CanvasItem, floor: Dictionary, mode: String, w, e: Dictionary, t: float, mod: Color, scaffold := 1.0, look = null) -> void:
	if Life.uses(floor):
		Life.draw_ground(ci, floor, e, t)
		return
	if AirFloor13.uses(floor):
		AirFloor13.draw_ground(ci, floor, w, e, t, mod)
		return
	if MaglevFloor13.uses(floor):
		MaglevFloor13.draw_ground(ci, floor, w, e, t, mod)
		return
	for item in ground_items(ci, floor, mode, w, e, t, mod, scaffold, look):
		item.call()


## What draw_ground() draws, from below to above.
static func ground_items(ci: CanvasItem, floor: Dictionary, mode: String, w, e: Dictionary, t: float, mod: Color, scaffold := 1.0, look = null) -> Array:
	var d: Dictionary = standing(floor, mode, w, e) if look == null else look
	if d.is_empty():
		return []
	mode = String(d.mode)
	mod *= Lab13View.light(d)
	var src := _source(d)
	var key := String(src.key)
	var lay: Dictionary = src.lay
	var k := frame_at(lay, Lab13View.hall_time(e, floor, lay, t))
	if d.has("stage"):   # one picture a frame: the whole hall (walls, lift, equipment) as the stage generator draws it
		return [_draw_one.bind(ci, key, src.man, mode, lay.get("ground", {}), k, mod)]
	return [_draw_one.bind(ci, key, src.man, mode, lay.get("ground", {}), 0, mod),
		_draw_one.bind(ci, key, src.man, mode, lay.get("ground_anim", {}), k, mod),
		_draw_layer.bind(ci, key, src.man, mode, lay.get("shadow", {}), k, mod, scaffold)]


## The prop bands as [sort key, Callable] items for the view's sorted pass: the key is the band's depth in tiles (x + y), the unit key's scale.
static func prop_items(ci: CanvasItem, floor: Dictionary, mode: String, w, e: Dictionary, t: float, mod: Color, scaffold := 1.0, look = null) -> Array:
	if Life.uses(floor):
		return Life.prop_items(ci, floor, e, t)
	if AirFloor13.uses(floor):
		return AirFloor13.prop_items(ci, floor, w, e, t, mod)
	if MaglevFloor13.uses(floor):
		return MaglevFloor13.prop_items(ci, floor, w, e, t, mod)
	var d: Dictionary = standing(floor, mode, w, e) if look == null else look
	var out: Array = []
	if d.is_empty() or d.has("stage"):   # a stage picture holds its props
		return out
	mode = String(d.mode)
	mod *= Lab13View.light(d)
	var type := String(d.type)
	var man := manifest(type)
	var lay: Dictionary = man.draws[mode][String(d.state)]
	var k := frame_at(lay, Lab13View.hall_time(e, floor, lay, t))
	for p in lay.get("props", []):
		if skipped(p):
			continue
		out.append([float(p.get("sort_key", {}).get("depth_tiles", 0.0)), _draw_layer.bind(ci, type, man, mode, p, k, mod, scaffold)])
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


## One layer cell as its own texture (cut once and kept), for the ring, which cuts whole pictures (B-334). null for an unknown frame.
static var _layer_pics := {}


static func layer_pic(frame: String, row: int) -> Texture2D:
	var key := "%s/%d" % [frame, row]
	if not _layer_pics.has(key):
		var e := carrier_entry()
		var i: int = (e.get("sheets", {}).get("layers", {}).get("frames", []) as Array).find(frame)
		var sheet := carrier_layers()
		var size := Vector2i(int(e.get("fw", 185)), int(e.get("fh", 148)))
		_layer_pics[key] = ImageTexture.create_from_image(sheet.get_image().get_region(Rect2i(Vector2i(i, row) * size, size))) if sheet != null and i >= 0 else null
	return _layer_pics[key]


# ---------------------------------------------------------------- carrier deck at the portal (A53, B-144)
## The carrier's states sheet holds whole carrier frames: kneel_0..3 and pallets_1..6 (manifest clips `kneel`, `rise`, `pallets`).
static var _states: Image = null
static var _state_pics := {}


static func carrier_states() -> Image:
	if _states == null:
		var f: String = String(carrier_entry().get("sheets", {}).get("states", {}).get("file", ""))
		if f != "":
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_carrier/" + f))
			if img != null and not img.is_empty():
				_states = img
	return _states


## A53 (ORCH ruling): the pallets step the view shows is ceil(6 * cargo / capacity), 1..6 whenever any cargo is aboard; the bed is empty only at cargo 0.
static func pallet_step_of(cargo: int, capacity: int) -> int:
	if cargo <= 0:
		return 0
	if capacity <= 0:
		return 6
	return clampi(int(ceil(6.0 * float(cargo) / float(capacity))), 1, 6)


## The whole-carrier frame to draw in place of the body, from the sim's view fields (Trips13.portal_view `v`, {} off the portal; `cargo` = goods aboard).
## At the portal: kneel / rise play the manifest clips over the stage's progress; the work stage shows the sim's own pallet_step (1..6 of the `pallets`
## clip, the ramp down; 0 = the empty bed); a deck that holds goods in kneel / rise plays kneel_goods_<p> / rise_goods_<p> (B-163). Off the portal a full
## deck (or one of unknown capacity) is the strapped one, a partly loaded deck the loaded frame of its pallet step (B-200). "" leaves the body alone. Never writes anything.
static func deck_frame(v: Dictionary, cargo := 0, capacity := 0) -> String:
	var clips: Dictionary = carrier_entry().get("clips", {})
	if v.is_empty():
		if cargo <= 0:
			return ""
		# B-200: a partly loaded deck off the portal is the standing loaded frame of its pallet step (the same frame its kneel / rise ends on), so the
		# deck never changes at the portal edge; a full load (or an unknown capacity) is the strapped goods_travel, as before.
		if capacity > 0 and cargo < capacity:
			var stand: Array = clips.get("kneel_goods_%d" % pallet_step_of(cargo, capacity), {}).get("frames", [])
			if not stand.is_empty():
				return String(stand[0])
		return "goods_travel"
	var stage := String(v.get("stage", ""))
	var shown := int(v.get("shown", 0))
	if stage == "work" and int(v.get("span", 0)) > 0 and int(v.get("moved", 0)) > 0:
		var timed := _work_frame(v, clips, capacity)
		if timed != "":
			return timed
	if stage == "work":
		var pal: Array = clips.get("pallets", {}).get("frames", [])
		# the pallets show the goods `shown` now (a load ramps up, an unload ramps down: the sim moves the goods in the first tick of the work stage, so
		# its `cargo` is already the end figure); the step is ceil(6*n/capacity). Goods aboard (`cargo`) never leave a bare bed: at least step 1.
		var aboard := int(v.get("cargo", cargo))
		var step := pallet_step_of(int(v.get("shown", aboard)), int(v.get("capacity", 0)))
		if step == 0 and aboard > 0:
			step = 1
		if step > 0 and step <= pal.size():
			return String(pal[step - 1])
		return "kneel_3"
	var names: Array = clips.get(stage, {}).get("frames", [])
	var goods := shown if shown > 0 else int(v.get("cargo", cargo))
	if goods > 0:   # B-163: kneeling or rising with goods aboard: the loaded clip of the deck's pallet step (the same body motion as kneel / rise)
		var p := pallet_step_of(goods, int(v.get("capacity", 0)))
		names = clips.get("%s_goods_%d" % [stage, p], {}).get("frames", [])
		if names.is_empty():   # a manifest without loaded kneel frames: the strapped deck, never a bare bed (A56: not faked)
			return "goods_travel"
	if names.is_empty():
		return ""
	var t := clampf(float(v.get("progress", 0)) / 1000.0, 0.0, 1.0)
	return String(names[clampi(int(floor(t * float(names.size()))), 0, names.size() - 1)])


## B-201: the work stage of a kneel that moves goods (v.span = its ticks, v.moved = the goods it moves; both from view_fields). On an EMPTY deck the manifest
## towers_down + ramp_a_down clips play first (a load) and ramp_a_up + towers_up last (an unload), at the clip's own rate (frames / hz in sim ticks;
## squeezed to 35% of the stage each only when the stage is shorter). The pallets frames ramp over the rest of the stage, from `moved`, so they reach
## the same step the kneel / rise frames hold at both ends. B-203: with goods aboard the doors move over the loaded deck too: an unload opens with
## towers_down_goods_<p> + ramp_a_down_goods_<p> before its pallets ramp, a load closes with ramp_a_up_goods_<p> + towers_up_goods_<p> after it, p = the
## step of `moved` (the step the pallets ramp holds at that end). A manifest without those clips keeps the pallets frame at that end, as before.
static func _work_frame(v: Dictionary, clips: Dictionary, capacity: int) -> String:
	var down: Array = (clips.get("towers_down", {}).get("frames", []) as Array) + (clips.get("ramp_a_down", {}).get("frames", []) as Array)
	var up: Array = (clips.get("ramp_a_up", {}).get("frames", []) as Array) + (clips.get("towers_up", {}).get("frames", []) as Array)
	var pal: Array = clips.get("pallets", {}).get("frames", [])
	if down.is_empty() or up.is_empty() or pal.is_empty():
		return ""
	var load := String(v.get("op", "")) == "load"
	var span := float(int(v.span))
	var moved := float(int(v.moved))
	var hz := maxf(0.001, float(clips.get("towers_down", {}).get("hz", 6.0)))
	var door := minf(float(down.size()) / hz * float(SimWorld.TICK_RATE), span * 0.35)
	var t := clampf(float(v.get("progress", 0)) / 1000.0, 0.0, 1.0) * span
	var cap := int(v.get("capacity", capacity))
	var p := _goods_step(moved, cap)
	var gdown: Array = (clips.get("towers_down_goods_%d" % p, {}).get("frames", []) as Array) + (clips.get("ramp_a_down_goods_%d" % p, {}).get("frames", []) as Array)
	var gup: Array = (clips.get("ramp_a_up_goods_%d" % p, {}).get("frames", []) as Array) + (clips.get("towers_up_goods_%d" % p, {}).get("frames", []) as Array)
	var loaded := p > 0 and gdown.size() == down.size() and gup.size() == up.size()
	var opens: Array = down if load else gdown
	var closes: Array = gup if load else up
	var open_t := door if load or loaded else 0.0
	var close_t := door if not load or loaded else 0.0
	if t < open_t:
		return String(opens[mini(int(floor(t / open_t * float(opens.size()))), opens.size() - 1)])
	if close_t > 0.0 and t >= span - close_t:
		return String(closes[mini(int(floor((t - (span - close_t)) / close_t * float(closes.size()))), closes.size() - 1)])
	var q := clampf((t - open_t) / maxf(0.001, span - open_t - close_t), 0.0, 1.0)
	var goods := moved * q if load else moved * (1.0 - q)
	var step := _goods_step(goods, cap)
	if step == 0:
		return String(down[down.size() - 1] if load else up[0])
	return String(pal[step - 1])


## The pallets step of `goods` (a float part-way through the work stage) on a deck of capacity `cap`: 0 bare, 6 when the capacity is unknown.
static func _goods_step(goods: float, cap: int) -> int:
	return 0 if goods <= 0.0 else (6 if cap <= 0 else clampi(int(ceil(6.0 * goods / float(cap) - 0.000001)), 1, 6))


## What deck_frame reads at a kneeling carrier: the sim's portal_view plus the stage's length in ticks and the goods it moves (read-only; B-201).
static func view_fields(w: SimWorld, trip: Dictionary) -> Dictionary:
	var v: Dictionary = Trips13.portal_view(w, trip)
	if not v.is_empty():
		var k: Dictionary = trip.kneel
		v["span"] = maxi(0, int(k.until) - int(k.at))
		v["moved"] = int(k.get("moved", 0))
	return v


## One state frame of a facing row, drawn at the carrier cell's top-left `origin`, scaled by k.
static func draw_state(ci: CanvasItem, frame: String, row: int, origin: Vector2, k: float, mod: Color) -> void:
	var pic := state_pic(frame, row)
	if pic != null:
		ci.draw_texture_rect(pic, Rect2(origin, pic.get_size() * k), false, mod)


## One whole-carrier frame of a facing row as its own texture (cropped once from the states sheet and kept), null for an unknown frame.
## B-330: "<frame>~light" / "<frame>~heavy" (hurt_frame) is the same frame with that damage layer on it.
static func state_pic(frame: String, row: int) -> Texture2D:
	var key := "%s/%d" % [frame, row]
	if _state_pics.has(key):
		return _state_pics[key]
	var img := carrier_states()
	var entry := carrier_entry()
	var level := frame.get_slice("~", 1) if frame.contains("~") else ""
	var name := frame.get_slice("~", 0)
	var i: int = (entry.get("sheets", {}).get("states", {}).get("frames", []) as Array).find(name)
	var pic: Texture2D = null
	if img != null and i >= 0:
		var fw := int(entry.get("fw", 185))
		var fh := int(entry.get("fh", 148))
		var cell := img.get_region(Rect2i(i * fw, row * fh, fw, fh))
		if level != "":
			hurt_cell(cell, null, name, level, row, 1)
		pic = ImageTexture.create_from_image(cell)
	_state_pics[key] = pic
	return pic


# ---------------------------------------------------------------- a damaged carrier (B-330)
## The damage layer (tools/art/g13_carrier_sprites.gd --damage): per level and facing, the pixels where the approved model's damaged render differs from
## each whole frame. Laid over the frame that would be drawn anyway, so the pose, the turning wheels, the pallets and the deck height stay the frame's
## own. Light under half hp (G12's limit, BatchArt._damaged / VehAnim61.pick12), heavy under a quarter (the red hp bar). Steady, not G12's one second in
## two: the damaged hull lists, and a hull that dips and rises on the spot would read as a jump.
const HURT_LEVELS := ["", "light", "heavy"]
const HURT_DIR := "res://assets/art/g13_carrier/"
const HURT_HZ := 8.0              # pictures a second of the moving fire and smoke
const HURT_DECK_ROW := 4          # from this pallet step on goods stand on the deck fire
const HURT_FLAME := 9             # px of the disabled_smoke loop above its foot that are flames
static var _hurt := {}
static var _hurt_files := {}      # k -> [file, Image]: the last damage file read at 1x and at @2x
static var _hurt_pics := {}
static var _hurt_fires := {}
static var _hurt_smoke: Image = null


## 0 whole, 1 light, 2 heavy; always 0 for a unit that is not a carrier. Reads the unit's hp only, so a repair takes the damage off again.
static func hurt_level(unit: Dictionary) -> int:
	if not Trips13.is_carrier(unit):
		return 0
	return hurt_at(float(unit.get("hp", 1)) / maxf(1.0, float(unit.get("max_hp", 1))))


## The damage level at a share of full hp (the surface knows a unit's share only: RenderSnap "hp").
static func hurt_at(share: float) -> int:
	return 2 if share < 0.25 else (1 if share < 0.5 else 0)


## The deck frame of a carrier with its damage: "" stays "" (the body is drawn, hurt_sprite damages it).
static func hurt_frame(frame: String, unit: Dictionary) -> String:
	var lvl := hurt_level(unit)
	return frame if frame == "" or lvl == 0 else "%s~%s" % [frame, HURT_LEVELS[lvl]]


static func hurt_entry() -> Dictionary:
	if _hurt.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(HURT_DIR + String(carrier_entry().get("damage", ""))))
		if parsed is Dictionary:
			_hurt = parsed
	return _hurt


## The damage of `level` laid on `cell` (one whole frame, k = 1 or 2 times the cell size) and on its team mask when given. Changes the images in place;
## false when the layer has no such frame.
static func hurt_cell(cell: Image, mask: Image, frame: String, level: String, row: int, k: int) -> bool:
	var h := hurt_entry()
	var names: Array = h.get("frames", [])
	var nmain := int(h.get("main", 0))
	var i := names.find(frame)
	var file := String(h.get("file", "")).replace("<level>", level).replace("<row>", str(row)).replace("<k>", "@2x" if k == 2 else "")
	if i < 0 or (k == 2 and i >= nmain):
		return false
	if (_hurt_files.get(k, [""]) as Array)[0] != file:
		_hurt_files[k] = [file, ArtCatalog.decode(HURT_DIR + file)]
	var img: Image = _hurt_files[k][1]
	if img == null or img.is_empty():
		return false
	var cols := int(h.cols)
	var size := cell.get_size()
	var rows := int(ceil(float(names.size() if k == 1 else nmain) / float(cols)))
	var at := Vector2i(i % cols * size.x, i / cols * size.y)
	var full := Rect2i(Vector2i.ZERO, size)
	var cut := img.get_region(Rect2i(at + Vector2i(0, rows * size.y), size))
	cell.blit_rect_mask(img.get_region(Rect2i(at, size)), cut, full, Vector2i.ZERO)
	if mask != null and i < nmain:
		mask.blit_rect_mask(img.get_region(Rect2i(at + Vector2i(0, rows * 2 * size.y), size)), cut, full, Vector2i.ZERO)
	return true


## The carrier's body picture (ArtCatalog.entity_sprite's dict for the proxy `e`) with its damage: the same frame, offset and team colour. Any other unit,
## or a whole carrier, gets its own dict back.
static func hurt_sprite(spr: Dictionary, e: Dictionary, unit: Dictionary, col: Color, t: float) -> Dictionary:
	var lvl := hurt_level(unit)
	if lvl == 0 or spr.get("texture") == null:
		return spr
	var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get(String(e.def), {})
	if spec.is_empty():
		return spr
	var fi := maxi(0, ArtCatalog.unit_frame(e, spec, t))
	var row := ArtCatalog.facing_index(float(e.get("facing", 0.0)))
	var k := 2 if spr.has("hd") else 1
	var key := "%d|%d|%d|%d|%s" % [lvl, fi, row, k, col.to_html()]
	if not _hurt_pics.has(key):
		_hurt_pics[key] = _hurt_body(spec, String(spec.frames[fi]), fi, row, k, HURT_LEVELS[lvl], col)
	if _hurt_pics[key] == null:
		return spr
	var out := spr.duplicate()
	out["texture"] = _hurt_pics[key]
	return out


static func _hurt_body(spec: Dictionary, frame: String, fi: int, row: int, k: int, level: String, col: Color) -> Texture2D:
	var src: Dictionary = spec.hd if k == 2 else spec
	var img := ArtCatalog._image(String(src.file))
	var team := ArtCatalog._image(String(src.mask))
	if img == null or team == null:
		return null
	var size := Vector2i(int(spec.fw), int(spec.fh)) * k
	var r := Rect2i(Vector2i(fi, row) * size, size)
	var cell := img.get_region(r)
	var mask := team.get_region(r)
	if not hurt_cell(cell, mask, frame, level, row, k):
		return null
	if k == 2:
		return ArtCatalog.hd_texture(ArtCatalog.hd_frame_image(cell, mask, Rect2i(Vector2i.ZERO, size), col, ArtCatalog.hd_tint_lut(col)), int(spec.fw), int(spec.fh))
	ArtCatalog.tint_bytes(cell, mask, ArtCatalog.tint_lut(col))
	return ImageTexture.create_from_image(cell)


## The moving fires of a heavily damaged carrier, drawn over its body: [] when it has none, else per fire {tex, at, size (in carrier cell px: the
## smoke rises out of the carrier's cell, so it has its own), f (metres ahead of the carrier's middle)}. The approved picture's two fires: the blown
## battery bay and the deck. The deck fire is left out while goods or a passenger stand on it.
static func hurt_fires(unit: Dictionary, deck: String, row: int, t: float) -> Array:
	if hurt_level(unit) < 2:
		return []
	return fire_pics(row, t, int(unit.get("id", 0)), goods_of_frame(deck) < HURT_DECK_ROW and Trips13.passenger_of(unit).is_empty())


## The fires' pictures for sheet row `row` at `t`. The smoke is the approved model's own, rising in a loop (the layer's smoke sheet); the flames are the
## foot of the game's burning-vehicle loop (disabled_smoke).
static func fire_pics(row: int, t: float, id: int, open: bool) -> Array:
	var flame: Dictionary = ArtCatalog._man.get("effects", {}).get("disabled_smoke", {})
	var smoke: Dictionary = hurt_entry().get("smoke", {})
	var fires: Array = hurt_entry().get("fires", [])
	if flame.is_empty() or smoke.is_empty() or row >= fires.size():
		return []
	var n := int(smoke.frames)
	var f := posmod(int(floor(t * HURT_HZ)) + id, n)
	var cell := Rect2i(int(smoke.cell[0]), int(smoke.cell[1]), int(smoke.cell[2]), int(smoke.cell[3]))
	var out: Array = []
	for i in (2 if open else 1):
		var key := "%d|%d|%d" % [row, f, i]
		if not _hurt_fires.has(key):
			if _hurt_smoke == null:
				_hurt_smoke = ArtCatalog.decode(HURT_DIR + String(smoke.file))
			if _hurt_smoke == null:
				return []
			var a: Array = fires[row][i]
			var img := _hurt_smoke.get_region(Rect2i(Vector2i(i * n + f, row) * cell.size, cell.size))
			if bool(a[2]):      # a fire on the near side shows its flames; on the far side only its smoke rises over the hull
				var foot := int(flame.pivot[1]) - HURT_FLAME
				var r := Rect2i(posmod(f + i * 3, int(flame.frames)) * int(flame.fw), foot, int(flame.fw), int(flame.fh) - foot)
				img.blend_rect(ArtCatalog._image(String(flame.file)), r, Vector2i(roundi(float(a[0])) - int(flame.pivot[0]), roundi(float(a[1])) - HURT_FLAME) - cell.position)
			_hurt_fires[key] = ImageTexture.create_from_image(img)
		out.append({"tex": _hurt_fires[key], "at": Vector2(cell.position), "size": Vector2(cell.size), "f": float(smoke.f[i]), "far": not bool(fires[row][i][2])})
	return out


## Draws the fires over a carrier whose cell is drawn at `at` with `size`. At a tunnel mouth (`ring`: the cut record _draw_in_ring takes) the smoke of a
## fire still out in the room rises in front of the ring and the wall, whole; behind the wall it shows only through the opening, darkening with the hull.
static func draw_fires(view, fires: Array, at: Vector2, size: Vector2, mod: Color, ring := {}, facing := 0.0) -> void:
	for q in fire_plan(fires, at, size, mod, ring, facing):
		if bool(q.cut):
			view._draw_in_ring(q.tex, (q.rect as Rect2).position, false, q.mod, ring, (q.rect as Rect2).size)
		else:
			view.draw_texture_rect(q.tex, q.rect, false, q.mod)


## What draw_fires draws, in order: {tex, rect, mod, cut (through the ring's opening, else whole)}. At a tunnel mouth the plume of a fire on the far side
## is left out: its source is behind the near rail, so it would stand loose by the arch (b330.review3).
static func fire_plan(fires: Array, at: Vector2, size: Vector2, mod: Color, ring := {}, facing := 0.0) -> Array:
	var out_: Array = []
	var k := size.x / float(carrier_entry().get("fw", 185))
	for q in fires:
		if not ring.is_empty() and bool(q.far):
			continue
		var r := Rect2(at + (q.at as Vector2) * k, (q.size as Vector2) * k)
		var out := 1.0 if ring.is_empty() else PortalView13.out_share(ring, facing, float(q.f) / 4.0)
		if out < 1.0:
			out_.append({"tex": q.tex, "rect": r, "mod": Color(mod, mod.a * (1.0 - out)), "cut": true})
		if out > 0.0:
			out_.append({"tex": q.tex, "rect": r, "mod": Color(mod, mod.a * out), "cut": false})
	return out_


## The pallet step a deck frame shows (0 for an empty deck): goods_travel is a full one.
static func goods_of_frame(frame: String) -> int:
	var f := frame.get_slice("~", 0)
	if f == "goods_travel":
		return 6
	if f.begins_with("pallets_"):
		return int(f.get_slice("_", 1))
	return int(f.get_slice("_goods_", 1)) if f.contains("_goods_") else 0
