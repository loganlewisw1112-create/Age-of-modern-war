extends RefCounted
## G13 slice 5 (AIR-R1, AIR-R2, s5-contracts): the reader of the air wing's approved art. Two kinds of picture:
##   aircraft  assets/art/g13_air/<name>/manifest.json, made by tools/art/g13_air_import.py from any manifest of the air wing format (8 or 16 facings, a shadow
##             for every frame, team pixels, 1x and @2x). G14 reads its aircraft here too: open("skyhook", "res://assets/art/<dir>/").
##   floors    assets/art/g13_air/floors/manifest.json, made by tools/art/g13_air_floor_pack.py: the seven approved floors with every attached room.
##
## MEMORY. Nothing is loaded before it is asked for. The unit of loading is a chunk: one sequence in one facing row at one density, or 16 frames of a floor.
## It is read and decoded on a worker thread; the decoded picture is let go as soon as its texture is made, so nothing is held twice. Team colour is painted in
## while decoding, no mask stays. A chunk is let go when it was not drawn for IDLE_MS, when the camera has turned away from its row (TURN_MS), or when
## the budget needs its room (least recently used first). The budget is never passed: see _room_for; from GOAL on everything nobody draws right now goes first.
## One floor is shown at a time: as another one's picture comes in, what is left of the last goes. Textures are made in small steps, LAND_BYTES in a frame.
##
## USE, once per aircraft drawn (all lengths in 1x art px, 10 px a metre; `ground` is the point on the ground under the craft):
##   var art = AirArt13.shared();  art.tick()                                   # once a frame, before drawing
##   var row = art.row_of("wyvern", yaw, view_facing)
##   var f = art.frame_at("wyvern", "idle", seconds)                            # {sheet, frame}; backwards: art.frame_at(id, seq, t, true)
##   last = art.piece("wyvern", f.sheet, f.frame, row, k, team_color, last)     # {} until the first chunk is there, then never empty
##   AirArt13.draw_shadow(ci, last, ground, scale); ...; AirArt13.draw_body(ci, last, ground - lift, scale)
## k: 2 where a 1x art px is drawn on more than one screen px, else 1 (density_for). The frame's own height (alt_m) is already in the picture.

const DIR := "res://assets/art/g13_air/"
const SETS := ["wyvern", "gryphon", "basilisk", "seraph", "furies"]
const BUDGET := 128 * 1024 * 1024     # bytes of texture; PROVISIONAL
const GOAL := 96 * 1024 * 1024        # over this, with the portals' pictures (others), only what is drawn now is kept; PROVISIONAL
const IDLE_MS := 12000                # a chunk nobody drew for so long goes
const FLOOR_MS := 300                 # the same for a floor picture: 10 to 20 MB a chunk and one floor on the screen; the part after the one shown is asked for early
const LOOP_MS := 2600                 # a loop of up to three parts stays whole while its floor is shown (a part runs 2.2 s)
const AWAY := 2                       # frames a floor chunk is not drawn: it was the last floor's, or a part of the loop that is over
const TURN_MS := 1500                 # after a camera turn: rows the new view does not draw go
const BUSY_MS := 300                  # drawn this lately: in use
const JOBS := 3                       # chunks decoded at the same time
const LAND_BYTES := 4 * 1024 * 1024   # textures made in one tick (at least one)
const BAND := 64                      # rows of tiles of a floor part in one texture, at most: 2 to 4 MB
const PX_PER_M := 10.0
const SEG := 16                       # frames of a floor in one chunk
const TILE := 32

static var _shared = null

var budget := BUDGET
var others := 0   # bytes of the portal, pad and litter pictures (air_surface13.gd): the goal is for all of the air wing together
var threaded := true          # false: decode in line (tests, tools)
var problems: Array = []      # plain reasons why a set or chunk was refused
var _sets := {}               # id -> {man, dir, at}
var _live := {}               # key -> chunk {tex, sh, tab, bytes, used, turn, k} or a floor chunk
var _jobs := {}               # key -> {job, id, out}
var _queue: Array = []        # keys waiting for a worker
var _bad := {}                # key -> true: could not be read, not tried again
var _bytes := 0
var _ticks := 0
var slow_us := 0              # the longest tick so far (measuring)
var _turn := 0
var _turned := -1000000
var loads := 0
var drops := 0
var peak := 0


static func shared():
	if _shared == null:
		_shared = new()
	return _shared


# ================================================================== a set and its manifest
## Opens a set once. Returns "" or the plain reason it is refused; the reason is also kept in `problems`.
func open(id: String, dir := "") -> String:
	if _sets.has(id):
		return String(_sets[id].get("why", ""))
	var d := (DIR + id + "/") if dir == "" else dir
	var man := read_manifest(d + "manifest.json")
	var why := "%s: %s" % [id, "no readable manifest.json in " + d] if man.is_empty() else ""
	if why == "":
		var bad := check(man, d)
		if not bad.is_empty():
			why = "%s: %s" % [id, "; ".join(bad.slice(0, 4))]
	if why != "":
		problems.append(why)
		push_warning("air art refused: " + why)
		_sets[id] = {"why": why}
		return why
	var at := {}
	for s in man.sheets:
		var i := 0
		for g in man.sheets[s].groups:
			for j in int(g[1]):
				at[s + "/" + String(man.sheets[s].frames[i])] = [String(g[0]), j]
				i += 1
	_sets[id] = {"man": man, "dir": d, "at": at}
	return ""


static func read_manifest(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var js = JSON.parse_string(FileAccess.get_file_as_string(path))
	return js if js is Dictionary else {}


func manifest(id: String) -> Dictionary:
	return _sets[id].man if open(id) == "" else {}


## Everything that is wrong with a set's manifest, in plain words. Empty: it can be drawn whole.
static func check(m: Dictionary, dir: String) -> Array:
	var out: Array = []
	if not m.has("packs"):
		return ["the art is not packed yet (run tools/art/g13_air_import.py --manifest=... --name=...)"]
	var rows := int(m.get("facings", 0))
	if rows < 4 or rows % 4 != 0 or not is_equal_approx(float(m.get("row_yaw_deg", 0.0)) * rows, 360.0):
		out.append("%d facings of %s degrees do not make a full turn in four camera views" % [rows, str(m.get("row_yaw_deg", 0.0))])
	if not (m.get("sheets") is Dictionary) or (m.sheets as Dictionary).is_empty():
		return out + ["no sheets"]
	var has := {}
	for s in m.sheets:
		var d: Dictionary = m.sheets[s]
		var frames: Array = d.get("frames", [])
		var seen := {}
		for f in frames:
			seen[f] = true
			if not (d.get("alt_m", {}) as Dictionary).has(f):
				out.append("%s: frame %s has no height" % [s, f])
		if frames.is_empty() or seen.size() != frames.size():
			out.append("%s: no frames, or two with one name" % s)
		if int(d.get("rows", 0)) != rows:
			out.append("%s: %d rows for %d facings" % [s, int(d.get("rows", 0)), rows])
		if not _cell_ok(d):
			out.append("%s: the ground point is not in the cell" % s)
		var i := 0
		var g_ok := true
		for g in d.get("groups", []):
			g_ok = g_ok and i < frames.size() and String(frames[i]) == String(g[0]) and int(g[1]) > 0
			i += int(g[1])
		if not g_ok or i != frames.size():
			out.append("%s: its groups do not cover its frames" % s)
		has[s] = [(d.get("groups", []) as Array).map(func(g): return String(g[0])), rows]
	for q in m.get("sequences", {}):
		var d: Dictionary = m.sequences[q]
		var frames: Array = m.sheets.get(String(d.get("sheet", "")), {}).get("frames", [])
		var a := frames.find(d.get("first", ""))
		if a < 0 or int(d.get("n", 0)) < 1 or a + int(d.n) > frames.size() or float(d.get("fps", 0.0)) <= 0.0:
			out.append("sequence %s: its frames are not in sheet %s" % [q, str(d.get("sheet", "?"))])
	for f in m.get("fx", {}):
		var d: Dictionary = m.fx[f]
		if int(d.get("n", 0)) < 1 or (d.get("rows", []) as Array).is_empty() or not _cell_ok(d):
			out.append("effect %s: no frames, or its point is not in the cell" % f)
		has["fx/" + String(f)] = [["0"], (d.get("rows", []) as Array).size()]
	for k in ["1", "2"]:
		var p: Dictionary = m.packs.get(k, {})
		var path := dir + String(p.get("file", ""))
		var size := _file_size(path)
		if size < 0 or size != int(p.get("bytes", -1)):
			out.append("%s: %s" % [String(p.get("file", "density %s" % k)), "is missing" if size < 0 else "has %d bytes, not %d" % [size, int(p.get("bytes", -1))]])
			continue
		for s in has:
			for g in has[s][0]:
				var l: Array = p.get("index", {}).get(s, {}).get(g, [])
				if l.size() != int(has[s][1]) or not l.all(func(c): return int(c[0]) >= 0 and int(c[1]) > 32 and int(c[0]) + int(c[1]) <= size):
					out.append("%s: %s %s is not whole in it" % [p.file, s, g])
	return out


static func _cell_ok(d: Dictionary) -> bool:
	var p: Array = d.get("pivot", [])
	return p.size() == 2 and float(p[0]) >= 0.0 and float(p[1]) >= 0.0 and float(p[0]) <= float(d.get("fw", 0)) and float(p[1]) <= float(d.get("fh", 0)) and int(d.get("fw", 0)) > 0


static func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return -1 if f == null else f.get_length()


# ================================================================== what to draw
## The facing row for a world yaw (radians, 0 = +x, +PI/2 = +y) under a camera turn (view_facing 0..3).
func row_of(id: String, yaw: float, turn := 0) -> int:
	var n := int(manifest(id).get("facings", 16))
	return posmod(roundi(yaw / TAU * n) - posmod(turn, 4) * n / 4, n)


## The frame of a sequence at t seconds: {sheet, frame, i, done}. A loop goes round, any other stops at its last frame. `back` plays it backwards (a homecoming is
## the launch played backwards, a return to hover is to_cruise played backwards).
func frame_at(id: String, seq: String, t: float, back := false) -> Dictionary:
	var m := manifest(id)
	var q: Dictionary = m.get("sequences", {}).get(seq, {})
	if q.is_empty():
		return {}
	var n := int(q.n)
	var at := maxi(0, floori(t * float(q.fps)))
	var done := not bool(q.get("loop", false)) and at >= n
	at = mini(at, n - 1) if not bool(q.get("loop", false)) else at % n
	var frames: Array = m.sheets[q.sheet].frames
	return {"sheet": String(q.sheet), "frame": String(frames[frames.find(q.first) + (n - 1 - at if back else at)]), "i": at, "done": done}


func seconds_of(id: String, seq: String) -> float:
	var q: Dictionary = manifest(id).get("sequences", {}).get(seq, {})
	return 0.0 if q.is_empty() else float(q.n) / float(q.fps)


## Height of the craft in the picture above its ground point, metres.
func alt_of(id: String, sheet: String, frame: String) -> float:
	return float(manifest(id).get("sheets", {}).get(sheet, {}).get("alt_m", {}).get(frame, 0.0))


## 2 where one 1x art px covers more than one screen px (the @2x art is then shown at most 1:2), else 1.
static func density_for(screen_scale: float) -> int:
	return 2 if screen_scale > 1.0 else 1


## One frame, ready to draw: {tex, src, at, size, sh, sh_src, sh_at, sh_size, sh_col, k, alt_m}. `last` is what this unit drew before: it comes back while
## the wanted chunk is still loading, so a craft never blinks. In that time the other density is taken when it is there.
func piece(id: String, sheet: String, frame: String, row: int, k := 1, team := Color.TRANSPARENT, last := {}) -> Dictionary:
	if open(id) != "":
		return {}
	var s: Dictionary = _sets[id]
	var at = s.at.get(sheet + "/" + frame)
	if at == null:
		return last
	if not bool(s.man.sheets[sheet].get("team", false)):
		team = Color.TRANSPARENT
	var c := _chunk(id, sheet, at[0], row, k, team)
	if c.is_empty():
		c = _touch(_key(id, sheet, at[0], row, 3 - k, team))
	if c.is_empty():
		return last
	var out := _cut(c, int(at[1]), s.man)
	out["alt_m"] = float(s.man.sheets[sheet].alt_m[frame])
	return out


## One frame of an effect. `row` is its terrain (fx_row), 0 for an effect with one row.
func fx_piece(id: String, fx: String, i: int, row := 0, k := 1, last := {}) -> Dictionary:
	if open(id) != "" or not _sets[id].man.fx.has(fx):
		return {}
	var c := _chunk(id, "fx/" + fx, "0", row, k, Color.TRANSPARENT)
	return last if c.is_empty() else _cut(c, clampi(i, 0, int(_sets[id].man.fx[fx].n) - 1), _sets[id].man)


func fx_row(id: String, fx: String, terrain: String) -> int:
	return maxi(0, (manifest(id).get("fx", {}).get(fx, {}).get("rows", []) as Array).find(terrain))


## Loads what a craft will need next (the launch before the deck runs out). True once it is there.
func want(id: String, seq: String, row: int, k := 1, team := Color.TRANSPARENT) -> bool:
	var q: Dictionary = manifest(id).get("sequences", {}).get(seq, {})
	if q.is_empty():
		return false
	if not bool(_sets[id].man.sheets[q.sheet].get("team", false)):
		team = Color.TRANSPARENT
	var frames: Array = _sets[id].man.sheets[q.sheet].frames
	var a := frames.find(q.first)
	var all := true
	for i in range(a, a + int(q.n)):
		var g = _sets[id].at[String(q.sheet) + "/" + String(frames[i])]
		if int(g[1]) == 0 or i == a:
			all = not _chunk(id, q.sheet, g[0], row, k, team).is_empty() and all
	return all


static func _cut(c: Dictionary, i: int, man: Dictionary) -> Dictionary:
	var t: PackedInt32Array = c.tab
	var o := i * 12
	var k := float(c.k)
	return {"tex": c.tex, "src": Rect2(t[o], t[o + 1], t[o + 2], t[o + 3]), "at": Vector2(t[o + 4], t[o + 5]) / k, "size": Vector2(t[o + 2], t[o + 3]) / k,
		"sh": c.sh, "sh_src": Rect2(t[o + 6], t[o + 7], t[o + 8], t[o + 9]), "sh_at": Vector2(t[o + 10], t[o + 11]) / k, "sh_size": Vector2(t[o + 8], t[o + 9]) / k,
		"sh_col": _shade(man), "k": c.k}


static func _shade(man: Dictionary) -> Color:
	var c: Array = man.get("shadow_color", [0, 0, 0, 0])
	return Color8(int(c[0]), int(c[1]), int(c[2]), int(c[3]))


static func draw_body(ci: CanvasItem, p: Dictionary, ground: Vector2, s := 1.0, mod := Color.WHITE) -> void:
	if not p.is_empty() and p.src.size.x > 0.0:
		ci.draw_texture_rect_region(p.tex, Rect2(ground + p.at * s, p.size * s), p.src, mod)


static func draw_shadow(ci: CanvasItem, p: Dictionary, ground: Vector2, s := 1.0, mod := Color.WHITE) -> void:
	if not p.is_empty() and p.sh != null and p.sh_src.size.x > 0.0:
		ci.draw_texture_rect_region(p.sh, Rect2(ground + p.sh_at * s, p.sh_size * s), p.sh_src, p.sh_col * mod)


# ================================================================== floors
## The pictures of a floor type (air_wyvern ...): the first is the one to show, {} without art. The names are in the floors manifest.
func floor_views(type: String) -> Array:
	return _floors().get("types", {}).get(type, [])


func floor_view(view: String) -> Dictionary:
	return _floors().get("views", {}).get(view, {})


func _floors() -> Dictionary:
	if not _sets.has("floors"):
		var man := read_manifest(DIR + "floors/manifest.json")
		var bad := check_floors(man, DIR + "floors/")
		if not bad.is_empty():
			problems.append("floors: " + "; ".join(bad.slice(0, 4)))
			push_warning("air art refused: " + problems.back())
		_sets["floors"] = {"man": man if bad.is_empty() else {}, "why": "; ".join(bad)}
	return _sets.floors.man


static func check_floors(m: Dictionary, dir: String) -> Array:
	if not (m.get("views") is Dictionary) or (m.get("views", {}) as Dictionary).is_empty():
		return ["no readable manifest.json in " + dir]
	var out: Array = []
	for t in m.get("types", {}):
		for v in m.types[t]:
			if not m.views.has(v):
				out.append("%s: no view %s" % [t, v])
	for v in m.views:
		var d: Dictionary = m.views[v]
		var size := _file_size(dir + String(d.get("file", "")))
		if size < 0 or size != int(d.get("bytes", -1)):
			out.append("%s: %s" % [v, "its pack is missing" if size < 0 else "its pack has %d bytes, not %d" % [size, int(d.get("bytes", -1))]])
		var segs: Array = d.get("segs", [])
		if int(d.get("frames", 0)) < 1 or segs.size() != ceili(float(d.get("frames", 0)) / SEG) or not (segs + [d.get("still", [0, 0])]).all(func(c): return int(c[1]) > 0 and int(c[0]) + int(c[1]) <= size):
			out.append("%s: its loop is not whole" % v)
		if (d.get("layers", []) as Array).size() < 2 or String(d.layers[0].name) != "ground":
			out.append("%s: no ground layer" % v)
	return out


func floor_frame_at(view: String, t: float) -> int:
	var n := int(floor_view(view).get("frames", 1))
	return posmod(floori(t * 1000.0 / float(_floors().get("ms", 140))), n)


## Loads a floor picture for a frame, and the part of the loop after it (not when the loop ends here: `last`). True when the frame can be drawn.
func floor_ready(view: String, frame: int, last := false) -> bool:
	var d := floor_view(view)
	if d.is_empty():
		return false
	var ok := not _floor_chunk(view, -1).is_empty()
	ok = not _floor_chunk(view, frame / SEG).is_empty() and ok
	if ok and int(d.frames) > SEG and not last:
		_floor_chunk(view, (frame / SEG + 1) % (d.segs as Array).size())
	return ok


## The rectangles of one layer in one frame, back to front: [texture, target Rect2 in the picture's px, source Rect2]. Layer 0 is the ground, 1 what lies flat on it
## (shadows, painted marks, lifts and pits level with the floor), then the bands of what stands, from the back; `layers[i].depth_tiles` says where a vehicle goes
## between them, as in full_floor_view13. `origin` of the view is where tile (0, 0) lies in the picture.
func floor_rects(view: String, layer: int, frame: int) -> Array:
	var out: Array = []
	var still := _floor_chunk(view, -1)
	var seg := _floor_chunk(view, frame / SEG)
	if still.is_empty() or seg.is_empty():
		return out
	var s: Dictionary = still.layers[layer]
	if s.tex != null:
		out.append([s.tex, Rect2(s.at, s.size), Rect2(Vector2.ZERO, s.size)])
	var t: PackedInt32Array = seg.tab
	var bands: Array = seg.get("bands", [])
	var at := (frame % SEG) * int(seg.n_layers) + layer
	for i in range(t[at], t[at + 1], 2):
		var a := t[i]
		var b := t[i + 1]
		var size := Vector2((a & 255) * TILE, TILE)
		var idx := a >> 8
		var row: int = idx / seg.cols
		var tex = seg.tex
		if not bands.is_empty():
			tex = bands[row / int(seg.band)]
			row %= int(seg.band)
		out.append([tex, Rect2(Vector2((b & 65535) * TILE, (b >> 16) * TILE), size), Rect2(Vector2((idx % seg.cols) * TILE, row * TILE), size)])
	return out


func draw_floor_layer(ci: CanvasItem, view: String, layer: int, frame: int, at := Vector2.ZERO, s := 1.0, mod := Color.WHITE) -> void:
	for r in floor_rects(view, layer, frame):
		ci.draw_texture_rect_region(r[0], Rect2(at + r[1].position * s, r[1].size * s), r[2], mod)


# ================================================================== chunks
func _key(id: String, sheet: String, group: String, row: int, k: int, team: Color) -> String:
	return "%s|%s|%s|%d|%d|%s" % [id, sheet, group, row, k, "" if team.a <= 0.0 else team.to_html(false)]


## The chunk when it is there; else it is asked for and {} comes back.
func _chunk(id: String, sheet: String, group: String, row: int, k: int, team: Color) -> Dictionary:
	var key := _key(id, sheet, group, row, k, team)
	var c := _touch(key)
	if not c.is_empty() or _jobs.has(key) or _bad.has(key):
		return c
	var s: Dictionary = _sets[id]
	var p: Dictionary = s.man.packs[str(k)]
	var l: Array = p.index[sheet][group]
	if row < 0 or row >= l.size():
		return {}
	return _ask(key, {"kind": "air", "path": s.dir + String(p.file), "at": int(l[row][0]), "len": int(l[row][1]), "k": k, "lut": _lut(team)})


func _floor_chunk(view: String, seg: int) -> Dictionary:
	var key := "floor|%s|%d" % [view, seg]
	var c := _touch(key)
	if not c.is_empty() or _jobs.has(key) or _bad.has(key):
		return c
	var d := floor_view(view)
	if d.is_empty():
		return {}
	var l: Array = d.still if seg < 0 else d.segs[seg]
	return _ask(key, {"kind": "still" if seg < 0 else "seg", "path": DIR + "floors/" + String(d.file), "at": int(l[0]), "len": int(l[1]), "k": 1, "band": BAND, "floor": view, "part": seg,
		"keep": LOOP_MS if seg >= 0 and (d.segs as Array).size() <= 3 else FLOOR_MS})


func _touch(key: String) -> Dictionary:
	var c: Dictionary = _live.get(key, {})
	if not c.is_empty():
		c.used = _clock()
		c.turn = _turn
		c.seen = _ticks
	return c


func _ask(key: String, job: Dictionary) -> Dictionary:
	if not threaded:
		var out := {}
		_work(job, out)
		return _land(key, job, out)
	_jobs[key] = {"job": job, "id": -1, "out": {}, "asked": _clock()}
	_queue.append(key)
	_start()
	return {}


func _start() -> void:
	var run := 0
	for key in _jobs:
		run += 1 if int(_jobs[key].id) >= 0 else 0
	while run < JOBS and not _queue.is_empty():
		var j: Dictionary = _jobs[_queue.pop_front()]
		j.id = WorkerThreadPool.add_task(_work.bind(j.job, j.out), false, "air art")
		run += 1


static func _lut(team: Color) -> PackedByteArray:
	return PackedByteArray() if team.a <= 0.0 else preload("res://presentation/art/art_catalog.gd").tint_lut(team)


## Worker thread: reads one chunk and decodes it. Touches nothing but its own job.
static func _work(job: Dictionary, out: Dictionary) -> void:
	var f := FileAccess.open(job.path, FileAccess.READ)
	if f == null:
		return
	f.seek(job.at)
	var b := f.get_buffer(job.len)
	if b.size() != int(job.len):
		return
	match String(job.kind):
		"air":
			_work_air(b, job, out)
		"still":
			var n := b.decode_u32(0)
			var p := 4 + n * 20
			var layers: Array = []
			for i in n:
				var o := 4 + i * 20
				var size := b.decode_s32(o + 16)
				layers.append({"at": Vector2(b.decode_s32(o), b.decode_s32(o + 4)), "size": Vector2(b.decode_s32(o + 8), b.decode_s32(o + 12)), "img": _webp(b, p, size)})
				p += size
			out["layers"] = layers
		"seg":
			var ints := b.decode_u32(8)
			out["tab"] = b.slice(16, 16 + ints * 4).to_int32_array()
			out["n_layers"] = b.decode_u32(0)
			out["cols"] = b.decode_u32(4)
			out["img"] = _webp(b, 16 + ints * 4, b.decode_u32(12))
			if int(job.get("band", 0)) > 0 and out.img != null:   # in pieces, so that no frame makes a large texture
				var im: Image = out.img
				var rows := clampi(LAND_BYTES / 2 / (im.get_width() * TILE * 4), 1, int(job.band))
				out["band"] = rows
				out["bands"] = range(0, im.get_height(), rows * TILE).map(func(y): return im.get_region(Rect2i(0, y, im.get_width(), mini(rows * TILE, im.get_height() - y))))
				out["img"] = null


static func _work_air(b: PackedByteArray, job: Dictionary, out: Dictionary) -> void:
	var n := b.decode_u32(0)
	var p := 32 + n * 48
	var cl := b.decode_u32(20)
	var sl := b.decode_u32(24)
	var tl := b.decode_u32(28)
	var img := _webp(b, p, cl)
	if img == null or img.get_width() != b.decode_u32(4) or img.get_height() != b.decode_u32(8):
		return
	var lut: PackedByteArray = job.lut
	if lut.size() == 768 and tl > 0:
		var d := img.get_data()
		for i in b.slice(p + cl + sl, p + cl + sl + tl).to_int32_array():
			var o := i * 4
			var j := d[o] * 3
			d[o] = lut[j]
			d[o + 1] = lut[j + 1]
			d[o + 2] = lut[j + 2]
		img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)
	out["tab"] = b.slice(32, p).to_int32_array()
	out["sh"] = null
	if sl > 0:
		var sh := _webp(b, p + cl, sl)
		if sh == null:
			return
		sh.convert(Image.FORMAT_LA8)     # white with the shadow's shape: half the bytes, drawn in the set's shadow colour
		out["sh"] = sh
	out["img"] = img


static func _webp(b: PackedByteArray, at: int, size: int) -> Image:
	if size <= 0:
		return null
	var img := Image.new()
	if img.load_webp_from_buffer(b.slice(at, at + size)) != OK or img.is_empty():
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


## Makes the textures of a decoded chunk, when there is room for them.
func _land(key: String, job: Dictionary, out: Dictionary) -> Dictionary:
	var c := _begin(key, job, out)
	if not c.is_empty():
		_step(c, 1 << 40)
		_live[key] = c
	return c


## The pictures of a decoded chunk, and what it will be when their textures are made: `todo` holds [where it goes, its key there, picture]. {}: no room, or unreadable.
func _begin(key: String, job: Dictionary, out: Dictionary) -> Dictionary:
	var pics: Array = [out.get("img"), out.get("sh")] if String(job.kind) == "air" else (out.get("bands", [out.get("img")]) if String(job.kind) == "seg" else out.get("layers", []).map(func(l): return l.img))
	if (pics.is_empty() or pics[0] == null):
		_bad[key] = true
		problems.append("%s: could not be read from %s" % [key, job.path])
		push_warning("air art refused: " + problems.back())
		return {}
	var size := 0
	for im in pics:
		size += 0 if im == null else (im as Image).get_data_size()
	if job.has("floor"):
		_leave(String(job.floor), int(job.part))
	if not _room_for(size, int(job.k) == 1):
		return {}
	var c := {"bytes": size, "used": _clock(), "turn": _turn, "seen": _ticks, "k": int(job.k), "keep": int(job.get("keep", IDLE_MS)), "floor": String(job.get("floor", "")), "part": int(job.get("part", -1))}
	var todo: Array = []
	if String(job.kind) == "still":
		c["layers"] = []
		for l in out.layers:
			c.layers.append({"at": l.at, "size": l.size, "tex": null})
			todo.append([c.layers.back(), "tex", l.img])
	else:
		c["tab"] = out.tab
		c["tex"] = null
		c["sh"] = null
		c["cols"] = out.get("cols", 0)
		c["n_layers"] = out.get("n_layers", 0)
		todo.append([c, "tex", out.get("img")])
		todo.append([c, "sh", out.get("sh")])
		if out.has("bands"):
			c["band"] = out.band
			c["bands"] = range(out.bands.size()).map(func(_i): return null)
			for i in out.bands.size():
				todo.append([c.bands, i, out.bands[i]])
	c["todo"] = todo.filter(func(q): return q[2] != null)
	_bytes += size
	peak = maxi(peak, _bytes)
	loads += 1
	return c


## Makes textures of a chunk until `left` bytes are used up, at least one. Returns what is left.
func _step(c: Dictionary, left: int) -> int:
	while left > 0 and not (c.todo as Array).is_empty():
		var q: Array = c.todo.pop_front()
		q[0][q[1]] = ImageTexture.create_from_image(q[2])
		left -= (q[2] as Image).get_data_size()
	return left


## Part `part` of floor `view` comes in: pictures of other floors nobody draws any more go, and of its own loop, when it is a long one, all but the part before it.
func _leave(view: String, part: int) -> void:
	for key in _live.keys():
		var c: Dictionary = _live[key]
		if String(c.get("floor", "")) == "" or _ticks - int(c.seen) < AWAY:
			continue
		var n: int = floor_view(view).segs.size()
		if String(c.floor) != view or part >= 0 and int(c.part) >= 0 and n > 3 and int(c.part) != posmod(part - 1, n):
			_drop(key)


## Lets chunks go, least recently used first, until `size` more bytes fit. What is being drawn stays, unless a 1x or floor picture needs the room (`must`): then the @2x
## pictures go first and their crafts are drawn from the 1x art. False: no room, the caller goes without. The budget is never passed.
func _room_for(size: int, must: bool) -> bool:
	if size > budget:
		return false
	if _bytes + size <= mini(budget, GOAL - others):
		return true
	var now := _clock()
	var order := _live.keys()
	var rank := func(c: Dictionary) -> int: return 0 if now - int(c.used) > BUSY_MS else (1 if int(c.k) == 2 else 2)
	order.sort_custom(func(a, b):
		var ra: int = rank.call(_live[a])
		var rb: int = rank.call(_live[b])
		return ra < rb if ra != rb else int(_live[a].used) < int(_live[b].used))
	for key in order:   # over the goal: what nobody draws right now
		if _bytes + size <= mini(budget, GOAL - others) or int(rank.call(_live[key])) > 0:
			break
		_drop(key)
	if _bytes + size <= budget:
		return true
	order = order.filter(func(key): return _live.has(key))
	var can := 0
	for key in order:
		if must or int(rank.call(_live[key])) == 0:
			can += int(_live[key].bytes)
	if _bytes - can + size > budget:
		return false
	for key in order:
		if _bytes + size <= budget:
			break
		_drop(key)
	return true


func _drop(key: String) -> void:
	_bytes -= int(_live[key].bytes)
	_live.erase(key)
	drops += 1


## Once a frame: takes in what the workers finished, and lets go of what is no longer drawn. `turn` is the camera's view facing.
func tick(turn := 0) -> void:
	var t0 := Time.get_ticks_usec()
	var now := _clock()
	_ticks += 1
	if turn != _turn:
		_turn = turn
		_turned = now
	for key in _live.keys():
		var c: Dictionary = _live[key]
		var idle := now - int(c.used)
		if idle > int(c.keep) and (idle > IDLE_MS or _ticks - int(c.get("seen", 0)) >= AWAY) or (int(c.turn) != _turn and now - _turned > TURN_MS):   # drawn in the frame before: kept, however long that took
			_drop(key)
	var left := LAND_BYTES
	for key in _jobs.keys():
		var j: Dictionary = _jobs[key]
		if left <= 0:
			break
		if not j.has("chunk"):
			if int(j.id) < 0 or not WorkerThreadPool.is_task_completed(int(j.id)):
				continue
			WorkerThreadPool.wait_for_task_completion(int(j.id))
			j["chunk"] = _begin(key, j.job, j.out)
			j.out = {}
		if not (j.chunk as Dictionary).is_empty():
			left = _step(j.chunk, left)
			if not (j.chunk.todo as Array).is_empty():
				break   # the rest in the next frame
			j.chunk.merge({"used": now, "seen": _ticks, "turn": _turn}, true)
			_live[key] = j.chunk
		_jobs.erase(key)
	_start()
	slow_us = maxi(slow_us, Time.get_ticks_usec() - t0)


## True while something asked for is not there yet (tests, tools, a loading screen).
func busy() -> bool:
	return not _jobs.is_empty()


## Waits for every job (tests, tools).
func finish() -> void:
	while busy():
		for key in _jobs:
			if not _jobs[key].has("chunk") and int(_jobs[key].id) >= 0 and not WorkerThreadPool.is_task_completed(int(_jobs[key].id)):
				OS.delay_msec(1)
		tick(_turn)


func clear() -> void:
	finish()
	for key in _live.keys():
		_drop(key)
	_sets.clear()
	_bad.clear()
	problems.clear()


func _clock() -> int:
	return clock_test if clock_test >= 0 else Time.get_ticks_msec()


var clock_test := -1          # tests set the time


## {bytes, budget, peak, chunks, jobs, loads, drops, by: bytes per set or floor view}
func stats() -> Dictionary:
	var by := {}
	for key in _live:
		var id := String(key).get_slice("|", 0)
		id = String(key).get_slice("|", 1) if id == "floor" else id
		by[id] = int(by.get(id, 0)) + int(_live[key].bytes)
	return {"bytes": _bytes, "budget": budget, "peak": peak, "chunks": _live.size(), "jobs": _jobs.size(), "loads": loads, "drops": drops, "by": by}
