extends RefCounted
## G13 slice 8: the pictures of the three very large unit sheets (both Anvils, the Juggernaut), one animation frame at a time.
##
## An Anvil's hi-def sheet is 23368 x 3616 px, 322 MB once decoded, and its team mask is as large. Read whole (BatchArt), the three
## sheets took 2.9 GB at the start of a match and kept 0.7 GB, although an Anvil on its pad shows none of its 46 frames.
## tools/art/cut_units13.gd cuts each approved sheet, pixel for pixel, into one file <sheet>.cut: for every frame (a sheet column) the
## eight headings, cropped, in one small picture. A match reads the frames it draws, keeps them as textures up to CACHE_BYTES and
## drops the ones not drawn for the longest time. The sheets themselves stay the source; test_unit_frames13 compares every pixel.
##
## BatchArt.cache_unit takes the tables from fill() (they name a page for every frame, loaded or not), pick() then gives the frame
## to draw: the wanted one, or the last one shown while a worker thread reads it (about 0.1 s). A frame brings the rest of its
## sequence (gear12_0 .. gear12_3) along.
##
## File: "CUT1", u32 length of the index, index (JSON), then the blobs. Index: {src: {file: md5}, k: {"1" | "2": {cols: [...]}}}; a column is
## {same: column} or {w, h, cells: [[x, y, width (negative = mirrored), height, dx, dy] per heading], pic: [at, length] (lossless WebP),
## team: [at, length, bytes when unpacked]}. team = the pixels the mask marks, as u32 indices (Zstandard), so no mask is read.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")

const DEFS := {"a_anvil_dropship": true, "a_anvil_dropship_2": true, "a_juggernaut": true}
const PAGE := 1 << 16                   # above Composite13.PAGE; page = PAGE + set * COLS + column
const COLS := 256
const CACHE_BYTES := 128 * 1024 * 1024  # PROVISIONAL: texture bytes kept, with their mipmaps
const KEEP_FRAMES := 90                 # a frame drawn this recently is never dropped
const MAX_JOBS := 3
const GAP := 8                          # clear pixels round every cell (BatchArt.HD_GAP)
const FIRST := ["idle", "landed"]       # read as soon as such a unit is on the map

static var _files := {}                 # def -> index, or {} when the file is missing or older than its sheet

var sets: Array = []                    # {def, k, lut, idx, recs: [record or null per column], groups, first}
var _set_ids := {}                       # "def|k|colour" -> set number
var _want: Array = []                   # [set, column] to read: what is on the screen first
var _jobs: Array = []                   # records being read
var bytes := 0
var peak_bytes := 0
var frame := 0
var dropped := 0
var built := 0
var holds := 0                          # an older picture stood in for a frame that was not read yet
var blanks := 0                         # nothing at all to show


## Has def a cut file that fits its sheet?
static func has(def: String) -> bool:
	return DEFS.has(def) and not index(def).is_empty()


static func path_of(file: String) -> String:
	return file.get_basename() + ".cut"


static func index(def: String) -> Dictionary:
	if _files.has(def):
		return _files[def]
	_files[def] = {}
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(def, {})
	if spec.is_empty():
		_files.erase(def)      # the strike group's art is not open
		return {}
	var p := path_of(String(spec.file))
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "CUT1":
		push_warning("Cut13: %s is missing; the whole sheet is read instead" % p)
		return {}
	var n := f.get_32()
	var d = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	if not (d is Dictionary) or (d.k["1"].cols as Array).size() != (spec.frames as Array).size():
		push_warning("Cut13: %s does not fit its sheet; run tools/art/cut_units13.gd" % p)
		return {}
	d["path"] = p
	d["blob"] = 8 + n
	_files[def] = d
	return d


func set_of(def: String, k: int, team: Color, ck: String) -> int:
	var key := "%s|%d|%s" % [def, k, ck]
	if not _set_ids.has(key):
		var frames: Array = ArtCatalog.manifest().vehicles[def].frames
		var recs := []
		recs.resize(frames.size())
		var groups := {}
		for i in frames.size():
			var g := String(frames[i]).rstrip("0123456789")
			groups[g] = groups.get(g, []) + [i]
		var first := []
		for n in FIRST:
			if frames.has(n):
				first.append(frames.find(n))
		var idx := index(def)
		_set_ids[key] = sets.size()
		sets.append({"def": def, "k": k, "lut": ArtCatalog.tint_lut(team), "idx": idx, "cols": idx.k[str(k)].cols, "recs": recs, "frames": frames, "groups": groups, "first": first})
	return _set_ids[key]


## Fills the frame tables of a BatchArt.cache_unit entry. Returns the page of frame 0. k = 2 hi-def, 1 normal.
func fill(c: Array, def: String, team: Color, ck: String, k: int) -> int:
	var si := set_of(def, k, team, ck)
	var s: Dictionary = sets[si]
	if not s.has("tb"):
		_tables(s, PAGE + si * COLS)
	c[33] = PAGE + si * COLS
	c[34] = Vector2.ZERO
	c[35] = 0            # no whole columns: every picture is a cropped cell
	c[36] = PackedInt32Array()
	c[37] = 0
	c[38] = s.tb
	c[39] = s.sz
	c[40] = s.off
	c[43] = s.pg
	c[44] = 2            # as a hi-def entry: the fast paths for whole normal sheets do not fit
	c.append(si)         # 46: set
	c.append(-1)         # 47: the last frame shown
	first(si)
	return int(c[33])


static func _tables(s: Dictionary, base: int) -> void:
	var cols: Array = s.cols
	var tb := PackedVector2Array()
	tb.resize(cols.size() * 8)
	var sz := tb.duplicate()
	var off := tb.duplicate()
	var pg := PackedInt32Array()
	pg.resize(cols.size() * 8)
	var k := float(s.k)
	for i in cols.size():
		var j := _own(cols, i)
		for r in 8:
			var a: Array = cols[j].cells[r]
			tb[i * 8 + r] = Vector2(a[0], a[1]) / k
			sz[i * 8 + r] = Vector2(a[2], a[3]) / k
			off[i * 8 + r] = Vector2(a[4], a[5]) / k
			pg[i * 8 + r] = base + j
	s["tb"] = tb
	s["sz"] = sz
	s["off"] = off
	s["pg"] = pg


static func _own(cols: Array, i: int) -> int:
	return int(cols[i].get("same", i))


## Asks for the pictures a unit of this kind shows first.
func first(si: int) -> void:
	for i in sets[si].first:
		_ask(si, i, false)


## The frame to draw for frame fi of entry c: fi itself, the last one shown while fi is read, or -1 (nothing read yet).
func pick(c: Array, fi: int) -> int:
	var si := int(c[46])
	var s: Dictionary = sets[si]
	if fi < 0 or fi >= (s.recs as Array).size():
		fi = 0
	var r = s.recs[_own(s.cols, fi)]
	if r == null or r.tex == null:
		_ask(si, fi, true)
		r = s.recs[_own(s.cols, fi)]
	if r != null and r.tex != null:
		if int(c[47]) != fi:
			_ask_group(si, fi)
		r.used = frame
		c[47] = fi
		return fi
	_ask_group(si, fi)
	for i in [int(c[47])] + s.first:
		if i >= 0:
			r = s.recs[_own(s.cols, i)]
			if r != null and r.tex != null:
				r.used = frame
				holds += 1
				return i
	blanks += 1
	return -1


func _ask_group(si: int, fi: int) -> void:
	var s: Dictionary = sets[si]
	for i in s.groups[String(s.frames[fi]).rstrip("0123456789")]:
		_ask(si, i, false)


## Reads frame i on a worker thread; seen = something on the screen waits for it. Without threads (headless) at once.
var sync := false
func _ask(si: int, i: int, seen: bool) -> void:
	var s: Dictionary = sets[si]
	var j := _own(s.cols, i)
	if s.recs[j] != null:
		return
	if sync:
		if seen:
			var r := _rec(si, j)
			_read(r, s.idx, s.lut)
			_land(r)
		return
	var w := [si, j]
	var at := _want.find(w)
	if at >= 0:
		if not seen or at == 0:
			return
		_want.remove_at(at)
	if seen:
		_want.push_front(w)
	else:
		_want.append(w)


func _rec(si: int, j: int) -> Dictionary:
	var r := {"set": si, "col": j, "c": sets[si].cols[j], "k": sets[si].k, "tex": null, "img": null, "used": frame, "bytes": 0}
	sets[si].recs[j] = r
	return r


## Once per frame (BatchArt.flush_frame): one finished picture becomes a texture, waiting ones start, old ones go.
func pump() -> void:
	frame += 1
	for r in _jobs:
		if WorkerThreadPool.is_task_completed(int(r.task)):
			WorkerThreadPool.wait_for_task_completion(int(r.task))
			r.erase("task")
			_jobs.erase(r)
			_land(r)
			break
	while _jobs.size() < MAX_JOBS and not _want.is_empty():
		var w: Array = _want.pop_front()
		var s: Dictionary = sets[w[0]]
		if s.recs[w[1]] != null:
			continue
		var r := _rec(w[0], w[1])
		r["task"] = WorkerThreadPool.add_task(_read.bind(r, s.idx, s.lut), true, "Cut13")
		_jobs.append(r)
	if bytes > CACHE_BYTES:
		_trim()


func busy() -> bool:
	return not (_jobs.is_empty() and _want.is_empty())


## Worker thread: the picture of record r, in its team colour, with mipmaps when it is hi-def. Writes r.img only.
static func _read(r: Dictionary, idx: Dictionary, lut: PackedByteArray) -> void:
	var f := FileAccess.open(idx.path, FileAccess.READ)
	if f == null:
		return
	var c: Dictionary = r.c
	f.seek(int(idx.blob) + int(c.pic[0]))
	var img := Image.new()
	if img.load_webp_from_buffer(f.get_buffer(int(c.pic[1]))) != OK:
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if int(c.team[2]) > 0:
		f.seek(int(idx.blob) + int(c.team[0]))
		var at := f.get_buffer(int(c.team[1])).decompress(int(c.team[2]), FileAccess.COMPRESSION_ZSTD).to_int32_array()
		var d := img.get_data()
		for p in at:      # as ArtCatalog.tint_bytes, on the marked pixels only
			var i := p * 4
			var q := d[i] * 3
			d[i] = lut[q]
			d[i + 1] = lut[q + 1]
			d[i + 2] = lut[q + 2]
		img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)
	if int(r.k) > 1:
		img.fix_alpha_edges()
		img.generate_mipmaps()
	r.img = img


func _land(r: Dictionary) -> void:
	if r.img == null:
		push_warning("Cut13: cannot read frame %d of %s" % [r.col, sets[r.set].def])
		r.img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	r.bytes = (r.img as Image).get_data_size()
	var tex := ImageTexture.create_from_image(r.img)
	if int(r.k) > 1:
		var ct := CanvasTexture.new()
		ct.diffuse_texture = tex
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.tex = ct
	else:
		r.tex = tex
	r.img = null
	r.used = frame
	bytes += int(r.bytes)
	peak_bytes = maxi(peak_bytes, bytes)
	built += 1


func _trim() -> void:
	var old: Array = []
	for s in sets:
		for r in s.recs:
			if r != null and r.tex != null and int(r.used) < frame - KEEP_FRAMES and not (s.first as Array).has(int(r.col)):
				old.append(r)
	old.sort_custom(func(a, b): return int(a.used) < int(b.used))
	for r in old:
		if bytes <= CACHE_BYTES:
			return
		bytes -= int(r.bytes)
		sets[r.set].recs[r.col] = null
		dropped += 1


## entity_layer's draw loop: one item whose page is one of ours. src in normal pixels.
func draw(ci: CanvasItem, page: int, dst: Rect2, src: Rect2, mod: Color) -> void:
	var s: Dictionary = sets[(page - PAGE) / COLS]
	var r = s.recs[(page - PAGE) % COLS]
	if r != null and r.tex != null:
		ci.draw_texture_rect_region(r.tex, dst, Rect2(src.position * float(s.k), src.size * float(s.k)), mod)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in _jobs:
			WorkerThreadPool.wait_for_task_completion(int(r.task))
