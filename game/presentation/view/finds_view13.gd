extends RefCounted
## G13 slice 6: how what lies in the rock is drawn in the bunker view: the marks over a closed find, the opened chambers in every state, the signs on their
## walls, the Refinery wing with its piles, the three machines at work, and the life of a cavern. The art is job 2's (assets/art/g13_finds, g13_refinery,
## g13_splitter, g13_cask, g13_ejector; format as life_view13.gd). lab_view13.gd draws the add-on labs with the same loader.
##   pulse       between two sim steps only (`free`): copies what the page and chamber functions say into _facts. Drawing reads _facts, never the sim (B-328)
##   pictures    a look is decoded on a worker thread, its textures come one a frame; the picture shown before stands until then. Looks nobody wants go
##   the look    is all a chamber shows: no origin word is known here, `art` is an opaque key (content13_s6.gd art_file)

const Life = preload("res://presentation/view/life_view13.gd")
const Clinic13 = preload("res://presentation/view/clinic_view13.gd")
const Glyphs13 = preload("res://presentation/view/glyphs13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const U = preload("res://sim/systems/understrike11.gd")

const ART := "res://assets/art/"
const CHAMBERS := ["find_chamber", "find_cavern"]
const REFINERY := "refinery"
const PAGE_TICKS := 10            # the refinery's page is asked twice a second, as often as a refinery steps
const WH := 72.0                  # height of the rock over the floor (under_floor_view.gd)
const LIMIT := 48 * 1024 * 1024   # bytes of textures this loader may hold: the strip with four labs at work, a chamber and a refinery fit in half

static var threaded := true       # tests: false loads at once
static var _facts := {}           # "bunker/floor" -> {mark, chamber, plants {work id: row}, piles, trips}
static var _asked := {}           # "bunker/floor" -> tick of the last question
static var _paged := {}           # "bunker/floor" -> tick the refinery page was read


# ================================================================ pictures
## A look's id is "<group>/<room>/<look>": "g13_finds/ore_body/open", "g13_refinery//running", "g13_geolab/2/fit1", "g13_geolab/corridor/stub".
static var _man := {}             # group -> manifest
static var _looks := {}           # id -> {state "load" | "take" | "ready" | "missing", job, rec, sheet, ground, layers}
static var _sheets := {}          # atlas file -> {state, job, pages, images}: the four bays share one
static var _keeps := {}           # who -> [ids]: what each view wants now
static var _done := {}            # what the workers built
static var _lock := Mutex.new()


static func manifest(group: String) -> Dictionary:
	if not _man.has(group):
		var path := ART + group + "/manifest.json"
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_man[group] = parsed if parsed is Dictionary else {}
	return _man[group]


## The room a look belongs to: its origin (the pixel of tile 0, 0) and its looks.
static func room_of(group: String, room: String) -> Dictionary:
	var m := manifest(group)
	if room == "":
		return m
	if m.has("chambers"):
		return m.chambers.get(room, {})
	if room == "corridor" or room == "strip":
		return m.get(room, {})
	return m.slots[int(room)] if m.has("slots") and int(room) < (m.slots as Array).size() else {}


static func _record(id: String) -> Dictionary:
	var room := room_of(id.get_slice("/", 0), id.get_slice("/", 1))
	if id.get_slice("/", 1) == "strip":
		return room
	return room.get("looks", {}).get(id.get_slice("/", 2), {})


static func _want(id: String) -> void:
	if _looks.has(id):
		return
	var rec := _record(id)
	if rec.is_empty():
		_looks[id] = {"state": "missing", "job": -1}
		return
	var dir := ART + id.get_slice("/", 0) + "/"
	var sheet := dir + String(rec.atlas) if rec.has("atlas") else ""
	var o: Array = room_of(id.get_slice("/", 0), id.get_slice("/", 1)).origin
	var origin := Vector2(float(o[0]), float(o[1]))
	_looks[id] = {"state": "load", "job": -1, "sheet": sheet, "origin": origin}
	if sheet != "" and not _sheets.has(sheet):
		_sheets[sheet] = {"state": "load", "job": -1, "pages": []}
		_sheets[sheet].job = _start(_decode_sheet.bind(sheet))
	_looks[id].job = _start(_build.bind(id, dir, rec, origin))
	if not threaded:
		while String(_looks[id].state) != "ready":
			_step(_looks[id], id)
		while sheet != "" and String(_sheets[sheet].state) != "ready":
			_step(_sheets[sheet], sheet)


static func _start(job: Callable) -> int:
	if threaded:
		return WorkerThreadPool.add_task(job, false, "finds art")
	job.call()
	return -1


## Worker thread: the atlas, cut into pages of life_view13's size.
static func _decode_sheet(path: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	var out: Array = []
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
		for y in range(0, img.get_height(), Life.PAGE_H):
			out.append(img.get_region(Rect2i(0, y, img.get_width(), mini(Life.PAGE_H, img.get_height() - y))))
	_put(path, {"images": out})


## Worker thread: the ground picture and the quads of every layer.
static func _build(id: String, dir: String, rec: Dictionary, origin: Vector2) -> void:
	var ground := Image.load_from_file(ProjectSettings.globalize_path(dir + String(rec.ground)))
	var layers := {}
	if rec.has("quads"):
		var sizes: Array = [null]      # life_view13 reads the pages' sizes off images; the pixels themselves are not needed here
		var h := _png_height(dir + String(rec.atlas))
		for y in range(0, h, Life.PAGE_H):
			sizes.append(Image.create_empty(Life.ATLAS_W, mini(Life.PAGE_H, h - y), false, Image.FORMAT_R8))
		var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(dir + String(rec.quads)).decompress(int(rec.bytes), FileAccess.COMPRESSION_ZSTD))
		for name in raw:
			var bands := {}
			for b in raw[name].bands:
				bands[int(b)] = (raw[name].bands[b] as Array).map(func(q): return Life._quads(q, origin, sizes))
			layers[name] = {"frames": int(raw[name].frames), "hz": float(raw[name].hz), "bands": bands}
	_put(id, {"images": [ground] if ground != null else [], "layers": layers})


static func _png_height(path: String) -> int:
	var b := FileAccess.get_file_as_bytes(path).slice(20, 24)
	return b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3]


static func _put(key: String, d: Dictionary) -> void:
	_lock.lock()
	_done[key] = d
	_lock.unlock()


## One step of a picture on its way: the worker's result, then one texture a call. True when it did something.
static func _step(l: Dictionary, key: String) -> bool:
	if String(l.state) == "load":
		if int(l.job) >= 0:
			if not WorkerThreadPool.is_task_completed(int(l.job)):
				return false
			WorkerThreadPool.wait_for_task_completion(int(l.job))
			l.job = -1
		_lock.lock()
		var d: Dictionary = _done.get(key, {"images": []})
		_done.erase(key)
		_lock.unlock()
		l.merge(d, true)
		l["pages"] = []
		l.state = "take"
		return true
	if String(l.state) == "take":
		if (l.pages as Array).size() < (l.images as Array).size():
			l.pages.append(ImageTexture.create_from_image(l.images[l.pages.size()]))
		if (l.pages as Array).size() == (l.images as Array).size():
			l.erase("images")
			l.state = "ready"
		return true
	return false


## What `who` ("finds", "lab") shows or waits for now; everything nobody names is dropped at the next pump.
static func keep(who: String, ids: Array) -> void:
	_keeps[who] = ids
	for id in ids:
		_want(id)


## Once a frame: the next texture of one picture, then what is no longer wanted goes.
static func pump() -> void:
	var moved := false
	for d in [_looks, _sheets]:
		for key in d:
			moved = moved or _step(d[key], key)
			if moved:
				break
	_drop()


static func _drop() -> void:
	var wanted := {}
	for who in _keeps:
		for id in _keeps[who]:
			wanted[id] = true
	var sheets := {}
	for id in _looks.keys():
		if not wanted.has(id) and int(_looks[id].job) < 0:
			_looks.erase(id)
		else:
			sheets[String(_looks[id].get("sheet", ""))] = true
	for path in _sheets.keys():
		if not sheets.has(path) and int(_sheets[path].job) < 0:
			_sheets.erase(path)


static func ready(id: String) -> bool:
	var l: Dictionary = _looks.get(id, {})
	return String(l.get("state", "")) == "ready" and not (l.pages as Array).is_empty() \
			and (String(l.sheet) == "" or String(_sheets.get(l.sheet, {}).get("state", "")) == "ready")


## {pages: [ground, atlas pages], layers, origin} of a ready look, {} until then. Reads only.
static func pic(id: String) -> Dictionary:
	if not ready(id):
		return {}
	var l: Dictionary = _looks[id]
	return {"id": id, "pages": l.pages + (_sheets[l.sheet].pages if String(l.sheet) != "" else []), "layers": l.layers, "origin": l.origin}


## Bytes of textures held.
static func memory() -> int:
	var n := 0
	for d in [_looks, _sheets]:
		for l in d.values():
			for p in l.get("pages", []):
				n += (p as Texture2D).get_width() * (p as Texture2D).get_height() * 4
	for t in _small.values() + _frames.values():
		if t != null:
			n += int((t as Texture2D).get_width() * (t as Texture2D).get_height() * 4)
	return n


## The view closed (or, with an id, shows another bunker): forget the facts and pictures, no worker left behind.
static func leave(bunker := -1) -> void:
	for d in [_facts, _asked, _paged, _shown, _job_at]:
		for k in d.keys():
			if bunker < 0 or not String(k).begins_with("%d/" % bunker):
				d.erase(k)
	if bunker >= 0:
		return
	for d in [_looks, _sheets]:
		for l in d.values():
			if int(l.job) >= 0:
				WorkerThreadPool.wait_for_task_completion(int(l.job))
	for id in _cells_jobs.values():
		WorkerThreadPool.wait_for_task_completion(int(id))
	for d in [_looks, _sheets, _keeps, _done, _small, _signs, _frames, _cells, _cells_jobs]:
		d.clear()


## The small pictures (marks, piles): [texture, the pixel that stands on the place]; null when there is none.
static var _small := {}


static func small(group: String, table: String, name: String) -> Array:
	var rec: Dictionary = manifest(group).get(table, {}).get(name, {})
	if rec.is_empty():
		return []
	var key := group + "/" + table + "/" + name
	if not _small.has(key):
		var sub := "props/" if table == "props" else ""
		var img := Image.load_from_file(ProjectSettings.globalize_path(ART + group + "/" + sub + String(rec.file)))
		_small[key] = null if img == null else ImageTexture.create_from_image(img)
	return [] if _small[key] == null else [_small[key], Vector2(float(rec.at[0]), float(rec.at[1]))]


# ================================================================ reading the simulation
static func on(w) -> bool:
	return w != null and Finds13.on(w)


static func _key(e: Dictionary, floor: Dictionary) -> String:
	return "%d/%d" % [int(e.get("id", -1)), int(floor.get("id", -1))]


static func facts(e: Dictionary, floor: Dictionary) -> Dictionary:
	return _facts.get(_key(e, floor), {})


## Once a frame and at every hand-over of the sim: asks once a tick while no step runs, and says which pictures this floor needs.
static func pulse(w, fid: int, e: Dictionary, floor: Dictionary, free: bool) -> void:
	if not on(w) or e.is_empty() or floor.is_empty():
		if not _keeps.is_empty():
			keep("finds", [])
			pump()
		return
	var k := _key(e, floor)
	if free and int(_asked.get(k, -1)) != int(w.tick):
		_asked[k] = int(w.tick)
		read(w, fid, e, floor)
	keep("finds", _ids(e, floor))
	pump()


static func read(w, fid: int, e: Dictionary, floor: Dictionary) -> void:
	var k := _key(e, floor)
	var old: Dictionary = _facts.get(k, {})
	var f := {"mark": {}, "chamber": {}, "plants": old.get("plants", {}), "piles": old.get("piles", {}), "trips": {}}
	var id := int(floor.id)
	for m in Finds13.marks(w, fid, id):
		f.mark = m
	var ch: Dictionary = Finds13.chamber(w, fid, id)
	var find: Dictionary = Finds13.here(w, fid, e, int(f.mark.find_id)) if not (f.mark as Dictionary).is_empty() else {}
	if not find.is_empty():      # copies of single values, taken while no step runs
		f.mark["asks"] = int(find.ask.get("owner", -1)) == fid
	if not ch.is_empty():
		ch["untouched"] = int(find.left) == int(find.amount) and String(find.sample[fid]) == ""
		ch["signs"] = SimWorld.Script13.signs(w, fid, find)
		ch["job"] = _job(k, w, find)
		ch["cave"] = _cave(w, fid, int(ch.find_id))
		f.chamber = ch
	if _has_refinery(floor):
		if int(w.tick) - int(_paged.get(k, -PAGE_TICKS)) >= PAGE_TICKS or int(_paged.get(k, 0)) > int(w.tick):
			_paged[k] = int(w.tick)
			var page: Dictionary = SimWorld.Refine13.page(w, fid, int(e.id))
			f.plants = {}
			for row in page.get("plants", []):
				f.plants[int(row.work_id)] = {"line": row.line, "batch": row.batch, "percent": row.percent, "pause": row.pause, "filled": row.filled, "on": row.on}
			f.piles = {"raw": page.get("raw", {}), "stock": page.get("stock", {}), "room": page.get("room", {})}
		f["power"] = U.bunker_has_power(w, e)
	f.trips = SimWorld.Spoil13.page(w, fid, int(e.id)).get("trips", {})
	_facts[k] = f


static var _job_at := {}      # "bunker/floor" -> [work left, tick it was first seen]: a machine is stepped every C6.WORK_STEP ticks, its picture every tick


## The machine at this find: {unit, runs, done (ticks of the cycle that lie behind it), total, art}. {} without one.
static func _job(k: String, w, find: Dictionary) -> Dictionary:
	var job: Dictionary = find.job
	if job.is_empty():
		_job_at.erase(k)
		return {}
	if not _job_at.has(k) or int(_job_at[k][0]) != int(job.left):
		_job_at[k] = [int(job.left), int(w.tick)]
	var runs := String(job.phase) == "work" and String(job.pause) == ""
	var since := mini(int(w.tick) - int(_job_at[k][1]), C6.WORK_STEP) if runs else 0
	return {"unit": int(job.unit), "at": String(job.phase) == "work", "runs": runs, "done": mini(int(job.total) - int(job.left) + since, int(job.total)), "total": int(job.total)}


## The cavern's life from Cave13.page: habitats [{find_id, look 0 whole | 1 harmed | 2 dead, animals {species: number}}]. {} = nothing is known to live there.
static func _cave(w, fid: int, find_id: int) -> Dictionary:
	for row in SimWorld.Cave13.page(w, fid).get("habitats", []):
		if int(row.get("find_id", -1)) == find_id:
			return {"look": int(row.get("look", 0)), "animals": (row.get("animals", {}) as Dictionary).duplicate()}
	return {}


# ================================================================ which picture
static func _has_refinery(floor: Dictionary) -> bool:
	return floor.get("works", []).any(func(work): return _is(work, [REFINERY]))


static func _is(work: Dictionary, templates: Array) -> bool:
	return String(work.get("kind", "")) == "wing" and String(work.get("template", "")) in templates


## The chamber's look: fresh until somebody has touched it, open, worked once nothing is left, lost; a cavern shows how its life is.
static func chamber_look(ch: Dictionary) -> String:
	if String(ch.get("art", "")) == "":
		return ""
	var want := ""
	match String(ch.state):
		"open": want = "fresh" if bool(ch.get("untouched", false)) else "open"
		"worked_out": want = "worked"
		"lost": want = "lost"
		_: return ""
	var room := C6.art_file(String(ch.art), "x").trim_prefix("x_")
	var cave := int(ch.get("cave", {}).get("look", 0))
	if room == "cavern" and want != "lost" and cave > 0:
		want = "harmed" if cave == 1 else "dead"
	var use: Dictionary = room_of("g13_finds", room).get("use", {})
	return "g13_finds/%s/%s" % [room, use[want]] if use.has(want) else ""


## The refinery's look: dug, fit1, fit2 while it is built; damaged while raiders hold the floor or crews repair it, shutdown without power or switched off, else running.
static func plant_look(floor: Dictionary, work: Dictionary, f: Dictionary) -> String:
	if String(work.state) == "fitting":
		var total := maxi(1, int(C6.WINGS.refinery.fit_ticks))
		return "g13_refinery//" + ["dug", "fit1", "fit2"][clampi((total - int(work.get("fit_ticks", total))) * 3 / total, 0, 2)]
	if floor.has("occupied_by") or int(floor.get("repair_ticks", 0)) > 0:
		return "g13_refinery//damaged"
	if not bool(f.get("power", true)) or work.has("cut13") or not bool(work.get("enabled", true)):
		return "g13_refinery//shutdown"
	return "g13_refinery//running"


## The id of the look a wing asks for now, "" when the plain dig is drawn.
static func look_of(e: Dictionary, floor: Dictionary, work: Dictionary) -> String:
	var f := facts(e, floor)
	if f.is_empty() or not String(work.get("state", "")) in ["fitting", "done"]:
		return ""
	if _is(work, [REFINERY]):
		return plant_look(floor, work, f)
	if _is(work, CHAMBERS) and String(work.state) == "done":
		return chamber_look(f.chamber)
	return ""


static var _shown := {}       # "bunker/floor#work" -> the look drawn last


static func _work_key(e: Dictionary, floor: Dictionary, work: Dictionary) -> String:
	return "%s#%d" % [_key(e, floor), int(work.get("id", -1))]


## The picture that stands on a wing: the look asked for once it is whole, else the one before. {} = none yet: the plain dig stands.
static func picture(e: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	var id := look_of(e, floor, work)
	if id == "":
		return {}
	var k := _work_key(e, floor, work)
	if ready(id):
		_shown[k] = id
	return pic(String(_shown.get(k, "")))


## True when a wing stands as a picture of this file; the view leaves out its own walls, fittings, bay marks and lamps there.
static func uses(e: Dictionary, floor: Dictionary, work: Dictionary) -> bool:
	return not picture(e, floor, work).is_empty()


static func _ids(e: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	for work in floor.get("works", []):
		var id := look_of(e, floor, work)
		if id == "":
			continue
		out.append(id)
		var was := String(_shown.get(_work_key(e, floor, work), ""))
		if was != "" and not ready(id):
			out.append(was)
	return out


# ================================================================ drawing
const ORDER := ["wallx", "wally", "still", "store", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "fish", "bats"]


## [[band, layer, frame, order]] of a picture: `show` {layer: false} leaves a layer out, `store` is its step, `at` the picture of the loop.
static func parts(layers: Dictionary, show: Dictionary, store: int, at: int) -> Array:
	var out: Array = []
	for n in ORDER.size():
		var name: String = ORDER[n]
		if not layers.has(name) or not bool(show.get(name, true)):
			continue
		var l: Dictionary = layers[name]
		var k := clampi(store, 0, int(l.frames) - 1) if name == "store" else posmod(at, int(l.frames))
		for b in l.bands:
			if not (l.bands[b][k] as Array).is_empty():
				out.append([int(b), name, k, n])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[3] < b[3]))
	return out


## The tile (0, 0) of the picture on the floor: the seventh row of a cavern lies north of what is dug.
static func corner(work: Dictionary, p: Dictionary) -> Vector2i:
	var dig: Array = room_of(String(p.id).get_slice("/", 0), String(p.id).get_slice("/", 1)).get("dig", [0, 0])
	return (work.origin as Vector2i) - Vector2i(int(dig[0]), int(dig[1]))


## Which layers show: the walls the view draws in full, people at the posts that are filled, motion only while the works run, animals only where some live.
static func layers_shown(v, work: Dictionary, p: Dictionary, f: Dictionary) -> Dictionary:
	var walls := Clinic13.full_walls(v, work)
	var out := {"wallx": walls.has("x"), "wally": walls.has("y")}
	if _is(work, [REFINERY]):
		var row: Dictionary = f.plants.get(int(work.get("id", -1)), {})
		var runs: bool = works_now(row) and not v.current_floor().has("raid")
		if String(p.id).ends_with("/running"):
			out["motion"] = runs
			for i in 6:
				out["crew%d" % i] = runs and i < int(row.get("filled", 0))
	else:
		var animals: Dictionary = f.chamber.get("cave", {}).get("animals", {})
		out["fish"] = int(animals.get("cave_salamander", 0)) > 0
		out["bats"] = int(animals.get("horseshoe_bat", 0)) > 0
	return out


## A refinery works while a batch is in it and nothing holds it up.
static func works_now(row: Dictionary) -> bool:
	return int(row.get("batch", 0)) > 0 and String(row.get("pause", "")) == ""


static func _parts_of(v, e: Dictionary, floor: Dictionary, work: Dictionary, p: Dictionary, t: float) -> Array:
	var f := facts(e, floor)
	var stock: Dictionary = f.get("piles", {})
	var store := Life.step(int(stock.get("stock", {}).get("quartz", 0)), int(stock.get("room", {}).get("quartz", 0)))
	var hz := float(room_hz(p))
	return parts(p.layers, layers_shown(v, work, p, f), store, int(t * hz))


static func room_hz(p: Dictionary) -> float:
	for name in ["motion", "fish", "bats"]:
		if p.layers.has(name):
			return float(p.layers[name].hz)
	return 1.0


## The floor pass: the marks over closed finds, then the chambers' and the refinery's floors, below every unit.
static func draw_ground(ci: CanvasItem, v, floor: Dictionary, e: Dictionary, t: float) -> void:
	var f := facts(e, floor)
	if f.is_empty():
		return
	_draw_mark(ci, v, f.mark, t)
	for work in floor.get("works", []):
		var p := picture(e, floor, work)
		if p.is_empty():
			continue
		var o := corner(work, p)
		var mod := tint(v, floor, work)
		ci.draw_set_transform(v.iso(o.x, o.y))
		ci.draw_texture(p.pages[0], -(p.origin as Vector2), mod)
		for part in _parts_of(v, e, floor, work, p, t):
			if part[0] < 0:
				Life._draw_part(ci, p, part, mod)
		ci.draw_set_transform(Vector2.ZERO)
		if int(work.get("id", -1)) == int(v.picked_plant) or (_is(work, CHAMBERS) and int(v.picked_find) >= 0 and int(v.picked_find) == int(f.chamber.get("find_id", -2))):
			Clinic13._outline(ci, v, work)


## The refinery's looks carry their own darkness; a chamber is dimmed like the hall round it.
static func tint(v, floor: Dictionary, work: Dictionary) -> Color:
	return Life._tint(floor) if _is(work, [REFINERY]) else v._dim(floor)


## The mark over a find the crews know of and nobody has opened: on top of the rock, or on the floor plan where the rock is cut away.
static func _draw_mark(ci: CanvasItem, v, mark: Dictionary, t: float) -> void:
	if mark.is_empty() or String(mark.state) != "closed":
		return
	var pict := small("g13_finds", "marks", mark_name(mark))
	if pict.is_empty():
		return
	var at := mark_at(v, mark)
	var alpha := 0.55 + 0.45 * absf(sin(t * 3.2)) if bool(mark.get("asks", false)) else 1.0      # the crew waits for an answer
	ci.draw_texture(pict[0], at - (pict[1] as Vector2), Color(1, 1, 1, alpha))


static func mark_name(mark: Dictionary) -> String:
	var level := int(mark.identity)
	return "unknown" if level == 0 or String(mark.art) == "" else C6.art_file(String(mark.art), "tentative" if level == 1 else "supported")


## Local px of the mark's middle.
static func mark_at(v, mark: Dictionary) -> Vector2:
	var c: Vector2 = mark.at
	var tile := Vector2i(floori(c.x), floori(c.y))
	return v.iso(c.x, c.y, 0.0 if v._seen(tile) or v._dig.cut.has(tile) else WH)


## The sorted pass of one wing, [] while the plain dig stands: one item a band, keyed as the units are, the signs on the wall, and the piles in the refinery.
static func items(ci: CanvasItem, v, floor: Dictionary, e: Dictionary, work: Dictionary, t: float) -> Array:
	var out: Array = []
	var p := picture(e, floor, work)
	if p.is_empty():
		return out
	var o := corner(work, p)
	var mod := tint(v, floor, work)
	for part in _parts_of(v, e, floor, work, p, t):
		if part[0] >= 0:
			var at := -0.55 if String(part[1]).begins_with("wall") else 0.5
			out.append([float(o.x + o.y + int(part[0])) + at + 0.001 * float(part[3]), Clinic13._part_at.bind(ci, v.iso(o.x, o.y), p, part, mod)])
	out.append_array(_sign_items(ci, v, facts(e, floor).chamber if not _is(work, [REFINERY]) else {}, o, p, mod))
	if _is(work, [REFINERY]) and String(work.state) == "done":
		out.append_array(_pile_items(ci, v, facts(e, floor), o, mod))
	for c in Clinic13.front(work):
		if not (c + (Vector2i(-1, 0) if Clinic13.side(work) == "w" else Vector2i(0, -1)) in work.doors):
			out.append([float(c.x + c.y) + 0.6, v._sprite.bind("part_y" if Clinic13.side(work) == "w" else "part_x", Vector2(c), 0.0, v._dim(floor))])
	return out


# ---------------------------------------------------------------- signs on the wall (XG-02)
## Where the signs stand in a chamber: tiles along the north wall, px over the floor of their upper edge, width in px, and whether the ground is dark.
const SIGN_AT := {"cut_stone": [Vector2(2.35, 0.36), 58.0, 78, false], "ribs": [Vector2(0.9, 0.02), 44.0, 40, true], "plates": [Vector2(0.7, 0.02), 40.0, 44, true]}
static var _signs := {}       # "ids:room" -> ImageTexture


static func _sign_items(ci: CanvasItem, v, ch: Dictionary, o: Vector2i, p: Dictionary, mod: Color) -> Array:
	var text: Dictionary = ch.get("signs", {})
	var room := String(p.id).get_slice("/", 1)
	if text.is_empty() or String(p.id).ends_with("/lost"):
		return []
	var spot: Array = SIGN_AT.get(room, SIGN_AT.plates)
	var key := "%s:%s" % [str(text.ids), room]
	if not _signs.has(key):
		if _signs.size() > 16:
			_signs.clear()
		var img := Glyphs13.picture(text, Glyphs13.SMALL, int(spot[2]), bool(spot[3]))
		_signs[key] = null if img == null else ImageTexture.create_from_image(Glyphs13.wall(img))
	if _signs[key] == null:
		return []
	var c: Vector2 = Vector2(o) + (spot[0] as Vector2)
	return [[c.x + c.y + 1.2, ci.draw_texture.bind(_signs[key], v.iso(c.x, c.y, float(spot[1])), mod)]]


# ---------------------------------------------------------------- piles in the refinery
const TUB_AT := [Vector2(0.75, 2.35), Vector2(1.85, 2.35)]     # raw quartz waits in tubs on the free row in front of the tip hopper
const CASK_AT := [Vector2(2.75, 3.45)]                          # full casks beside the sealed cell
const TUB_HOLDS := 40                                           # raw quartz a tub shows as full: five hoppers (PROVISIONAL, view only)
const CASKS_SHOWN := 4


## {tubs: [0..4 each], casks 0..4} for what lies on the bunker's raw pile; empty places are not drawn.
static func piles(f: Dictionary) -> Dictionary:
	var raw: Dictionary = f.get("piles", {}).get("raw", {})
	var left := int(raw.get("quartz", 0))
	var tubs: Array = []
	for i in TUB_AT.size():
		if left > 0:
			tubs.append(clampi(ceili(4.0 * mini(left, TUB_HOLDS) / TUB_HOLDS), 1, 4))
		left -= TUB_HOLDS
	return {"tubs": tubs, "casks": mini(int(raw.get("exotics", 0)), CASKS_SHOWN)}


static func _pile_items(ci: CanvasItem, v, f: Dictionary, o: Vector2i, mod: Color) -> Array:
	var out: Array = []
	var now := piles(f)
	for i in now.tubs.size():
		out.append(_prop(ci, v, "g13_finds", "tub_quartz_vein_%d" % int(now.tubs[i]), Vector2(o) + TUB_AT[i], mod))
	if int(now.casks) > 0:
		out.append(_prop(ci, v, "g13_finds", "pallet_exotics_%d" % int(now.casks), Vector2(o) + CASK_AT[0], mod))
	return out.filter(func(i): return not i.is_empty())


static func _prop(ci: CanvasItem, v, group: String, name: String, at: Vector2, mod: Color) -> Array:
	var pict := small(group, "props", name)
	return [] if pict.is_empty() else [at.x + at.y + 0.3, ci.draw_texture.bind(pict[0], v.iso(at.x, at.y) - (pict[1] as Vector2), mod)]


# ================================================================ the machines
const NORTH := 6                  # the facing row of the work sheets
const CLIP_HZ := 5.0              # the cask carrier's own clips
const UNLOAD_FROM := 0.85         # share of the splitter's cycle after which it gives its hopper off
const MACHINES := {"a_g13_splitter": "g13_splitter", "a_g13_cask": "g13_cask", "a_g13_ejector": "g13_ejector"}
static var _frames := {}          # one composed picture each, at most FRAMES_MAX
static var _cells := {}           # sheet file -> Image (hi-def), decoded on a worker
static var _cells_jobs := {}
const FRAMES_MAX := 96


## Gives the three machines' pictures and icons to the catalogue (match_view, at the start of a match with the finds rule). Without it a machine that
## is not at work shows as the catalogue's plain marker, on the surface too.
static func open_art() -> void:
	for def in MACHINES:
		ArtCatalog.merge_group(MACHINES[def])


static func spec_of(def: String) -> Dictionary:
	return manifest(MACHINES.get(def, "-")).get("vehicles", {}).get(def, {}) if MACHINES.has(def) else {}


## What the splitter shows `done` ticks into a cycle of `total`: {sheet, frame, layers: [[sheet, frame]]}.
static func splitter_frame(room: String, done: int, total: int) -> Dictionary:
	var s := float(done) * SimWorld.DT
	var q := float(done) / maxf(1.0, float(total))
	if q >= UNLOAD_FROM:
		return {"sheet": "states", "frame": "unload_%d" % (int(s * 8.0) % 8), "layers": []}
	var k := int(s * 8.0) % 24
	return {"sheet": "work", "frame": "work_%d" % k, "layers": [["flow", "flow_%s_%d" % [room, k]], ["fill", "fill_%s_%d" % [room, clampi(1 + int(q / UNLOAD_FROM * 3.0), 1, 3)]]]}


## The cask carrier's cycle: robot down, out to the block, the long saw cut, block back, lifted into the cask, lid shut, robot aboard.
static func cask_frame(room: String, done: int, total: int) -> Dictionary:
	var s := float(done) * SimWorld.DT
	var tail := [["back_" + room, 10], ["lift_" + room, 14], ["shut", 6], ["set", 10]]
	var end := float(total) * SimWorld.DT - 40.0 / CLIP_HZ
	if s < 2.0:
		return _cask("set", int(s * CLIP_HZ), "marked_" + room)
	if s < 4.0:
		return _cask("out", int((s - 2.0) * CLIP_HZ), "marked_" + room)
	if s < end:
		return _cask("saw", int((s - 4.0) * 8.0) % 8, "held_" + room)
	var k := int((s - end) * CLIP_HZ)
	for i in tail.size():
		var n := int(tail[i][1])
		if k < n or i == tail.size() - 1:
			return _cask(String(tail[i][0]), 9 - mini(k, 9) if i == 3 else mini(k, n - 1), "")
		k -= n
	return {}


static func _cask(clip: String, k: int, block: String) -> Dictionary:
	return {"sheet": "work", "frame": "%s_%d" % [clip, k], "layers": [["block", block]] if block != "" else []}


## The ejector truck on a trip (Spoil13.page trips {unit id: {phase "load" | "drive" | "dump" | "back", part 0..1000 of the phase, load, full}}): its bed fills in quarters,
## drives full, opens the gate, pushes the load out and shuts. {} = the ordinary picture (empty).
static func truck_frame(trip: Dictionary, moving: bool, t: float) -> Dictionary:
	var share := clampf(float(trip.get("load", 0)) / maxf(1.0, float(trip.get("full", 1))), 0.0, 1.0)
	var part := clampf(float(trip.get("part", 0)) / 1000.0, 0.0, 0.999)
	var frame := ""
	match String(trip.get("phase", "")):
		"load":
			frame = ["", "fill_1", "fill_2", "fill_3"][int(part * 4.0)]
		"dump":
			var clip: Array = ["full", "gate_0", "gate_1", "gate_2"] + range(10).map(func(i): return "dump_%d" % i) + range(5).map(func(i): return "back_%d" % i)
			frame = clip[int(part * clip.size())]
		_:
			if share >= 0.999:
				frame = "move12_full_%d" % (int(t * 8.0) % 8) if moving else "full"
			elif share > 0.0:
				frame = "fill_%d" % clampi(int(share * 4.0), 1, 3)
	return {} if frame == "" else {"sheet": "states", "frame": frame, "layers": []}


## The unit's body picture (ArtCatalog.entity_sprite's dict) with what it is doing at a find or on a spoil trip; any other unit gets its own back.
static func work_sprite(spr: Dictionary, proxy: Dictionary, e: Dictionary, floor: Dictionary, col: Color, t: float) -> Dictionary:
	if not MACHINES.has(String(proxy.def)) or spr.get("texture") == null:
		return spr
	var f := facts(e, floor)
	var row := ArtCatalog.facing_index(float(proxy.facing))
	var what := {}
	var job: Dictionary = f.get("chamber", {}).get("job", {})
	if int(job.get("unit", -1)) == int(proxy.id) and bool(job.at) and int(job.done) > 0 and posmod(roundi(float(proxy.facing) / (PI * 0.25)), 8) == NORTH:
		what = cycle_frame(String(proxy.def), String(f.chamber.art), job)
	elif f.get("trips", {}).has(int(proxy.id)):
		what = truck_frame(f.trips[int(proxy.id)], bool(proxy.moving), t)
	return spr if what.is_empty() else _composed(spr, String(proxy.def), what, row, col)


static func cycle_frame(def: String, art: String, job: Dictionary) -> Dictionary:
	var room := C6.art_file(art, "x").trim_prefix("x_")
	return cask_frame(room, int(job.done), int(job.total)) if def == "a_g13_cask" else splitter_frame(room, int(job.done), int(job.total))


## `spr` with the frame and its layers laid on one another in the hi-def sheets, in the side's colour. The plain picture stands while a sheet still decodes.
static func _composed(spr: Dictionary, def: String, what: Dictionary, row: int, col: Color) -> Dictionary:
	var spec := spec_of(def)
	var key := "%s|%s|%s|%d|%s" % [def, what.frame, str(what.layers), row, col.to_html()]
	var body := _cell_rect(spec, what.sheet, what.frame, row)
	if not _frames.has(key):
		var img := _cell_image(def, spec, String(what.sheet), body, col)
		for l in what.layers:
			var r := _cell_rect(spec, l[0], l[1], row)
			var over := _cell_image(def, spec, String(l[0]), r, col)
			if img == null or over == null:
				return spr
			img.blend_rect(over, Rect2i(Vector2i.ZERO, over.get_size()), (body.pivot - r.pivot) * 2)
		if img == null:
			return spr
		if _frames.size() >= FRAMES_MAX:
			_frames.clear()
		img.generate_mipmaps()
		_frames[key] = ArtCatalog.hd_texture(img, img.get_width() / 2, img.get_height() / 2)
	var out := spr.duplicate()
	out["texture"] = _frames[key]
	out["offset"] = -Vector2(body.pivot)
	out["flip_h"] = false
	out["hd"] = true
	return out


## Where a frame lies in its hi-def sheet: {rect, pivot (1x px)}. A sheet with `grid` holds one heading in rows of `cols`, the others a row a heading.
static func _cell_rect(spec: Dictionary, sheet: String, frame: String, row: int) -> Dictionary:
	var s: Dictionary = spec.sheets[sheet]
	var i := (s.frames as Array).find(frame)
	var size := Vector2i(int(s.get("fw", spec.fw)), int(s.get("fh", spec.fh)))
	var pivot: Array = s.get("pivot", spec.pivot)
	var at := Vector2i(i % int(s.cols), i / int(s.cols)) if bool(s.get("grid", false)) else Vector2i(i, row)
	return {"rect": Rect2i(at * size * 2, size * 2), "pivot": Vector2i(int(pivot[0]), int(pivot[1]))}


static func _cell_image(def: String, spec: Dictionary, sheet: String, at: Dictionary, col: Color) -> Image:
	var hd: Dictionary = spec.sheets[sheet].hd
	var dir := ART + String(MACHINES[def]) + "/"
	var img := _cell_sheet(dir + String(hd.file))
	var mask := _cell_sheet(dir + String(hd.mask)) if hd.has("mask") else null
	if img == null or (hd.has("mask") and mask == null):
		return null
	return ArtCatalog.hd_frame_image(img, mask, at.rect, col, ArtCatalog.hd_tint_lut(col)) if mask != null else img.get_region(at.rect)


## A hi-def sheet, null while a worker decodes it.
static func _cell_sheet(path: String) -> Image:
	if _cells.has(path):
		return _cells[path]
	if threaded:
		if not _cells_jobs.has(path):
			_cells_jobs[path] = _start(_decode_cells.bind(path))
			return null
		if not WorkerThreadPool.is_task_completed(int(_cells_jobs[path])):
			return null
		WorkerThreadPool.wait_for_task_completion(int(_cells_jobs[path]))
		_cells_jobs.erase(path)
	else:
		_decode_cells(path)
	_lock.lock()
	_cells[path] = _done.get(path, {}).get("image")
	_done.erase(path)
	_lock.unlock()
	return _cells[path]


static func _decode_cells(path: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	_put(path, {"image": img})


# ================================================================ for the view's input and the HUD
## What lies under `at` (a point of the floor view, iso px): {find_id, work_id} of a chamber or a mark, {work_id} of a refinery, {} for nothing.
static func pick(v, at: Vector2) -> Dictionary:
	var f := facts(v.entrance(), v.current_floor())
	if f.is_empty():
		return {}
	var c: Vector2 = v.cell_of(at)
	for work in v.current_floor().get("works", []):
		if (_is(work, CHAMBERS) or _is(work, [REFINERY])) and Works.rect_of(work).has_point(Vector2i(floori(c.x), floori(c.y))):
			var out := {"work_id": int(work.id)}
			if _is(work, CHAMBERS) and not (f.chamber as Dictionary).is_empty():
				out["find_id"] = int(f.chamber.find_id)
			return out
	if not (f.mark as Dictionary).is_empty() and String(f.mark.state) == "closed":
		var d: Vector2 = (at - mark_at(v, f.mark)) / Vector2(56.0, 29.0)      # the ring itself
		if d.length() <= 1.0:
			return {"find_id": int(f.mark.find_id)}
	return {}


## The words beside a wing's name on the floor, "" for none.
static func words(e: Dictionary, floor: Dictionary, work: Dictionary) -> String:
	var f := facts(e, floor)
	if f.is_empty() or String(work.get("state", "")) != "done":
		return ""
	if _is(work, [REFINERY]):
		var row: Dictionary = f.plants.get(int(work.id), {})
		if row.is_empty():
			return ""
		if String(row.pause) != "":
			return "stopped"      # why: the refinery's card
		return "%s  %d%%" % [String(C6.LINES[row.line].name), int(row.percent)] if int(row.batch) > 0 else ""
	if _is(work, CHAMBERS) and not (f.chamber as Dictionary).is_empty():
		return {"worked_out": "worked out", "lost": "lost"}.get(String(f.chamber.state), "")
	return ""


# ================================================================ the signs on the surface
## What network_surface13.gd keeps while the world is free: [{find_id, cell, art}] of the finds this side knows, [] in a match without finds.
static func surface_rows(w, fid: int) -> Array:
	return Finds13.signs(w, fid) if on(w) else []


## Changes whenever a sign shown has another picture (steam over hot ground): the map is drawn again only then.
static func sign_beat(rows: Array, t: float) -> int:
	for row in rows:
		var rec: Dictionary = manifest("g13_finds").signs[C6.art_file(String(row.art), "x").trim_prefix("x_")]
		if int(rec.get("frames", 1)) > 1:
			return int(t * float(rec.hz)) % int(rec.frames)
	return 0


## The stakes and boards over the finds a side knows (`rows`: surface_rows). `to_px` turns a cell into the ground point of `ci`.
static func draw_signs(ci: CanvasItem, rows: Array, to_px: Callable, t: float) -> void:
	for row in rows:
		var p := sign_pic(String(row.art), t)
		if not p.is_empty():
			ci.draw_texture_rect_region(p.texture, Rect2((to_px.call(row.cell) as Vector2) - p.at, p.src.size), p.src)


## {texture, src, at (the pixel that stands on the cell's middle)} of a find's sign.
static func sign_pic(art: String, t: float) -> Dictionary:
	var room := C6.art_file(art, "x").trim_prefix("x_")
	var pict := small("g13_finds", "signs", room)
	if pict.is_empty():
		return {}
	var rec: Dictionary = manifest("g13_finds").signs[room]
	var size := Vector2(float(rec.size[0]), float(rec.size[1]))
	var k := int(t * float(rec.get("hz", 1.0))) % int(rec.get("frames", 1))
	var cols := int(rec.get("cols", 1))
	return {"texture": pict[0], "src": Rect2(Vector2(k % cols, k / cols) * size, size), "at": pict[1]}
