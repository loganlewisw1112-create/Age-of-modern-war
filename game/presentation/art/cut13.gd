extends RefCounted
## G13 slice 8: the pictures of the three very large unit sheets (both Anvils, the Juggernaut), one animation frame at a time.
##
## An Anvil's hi-def sheet is 23368 x 3616 px, 322 MB once decoded, and its team mask is as large. Read whole (BatchArt), the three
## sheets took 2.9 GB at the start of a match and kept 0.7 GB, although an Anvil on its pad shows none of its 46 frames.
## tools/art/cut_units13.gd cuts each approved sheet, pixel for pixel, into one file <sheet>.cut: for every frame (a sheet column) the
## eight headings, cropped. A match reads the frames it draws, each heading on its own (slice 7: units marching together need one or two
## of the eight), keeps them as textures up to CACHE_BYTES and drops the ones not drawn for the longest time. The sheets themselves stay the source; test_unit_frames13 compares every pixel.
##
## BatchArt.cache_unit takes the tables from fill() (they name a page for every frame, loaded or not), pick() then gives the frame
## to draw: the wanted one, or the last one shown while a worker thread reads it (about 0.1 s). A frame brings the rest of its
## sequence (gear12_0 .. gear12_3) along.
##
## File: "CUT2", u32 length of the index, index (var_to_bytes), then the blobs. "CUT1", slice 8's first form, is the same with a JSON index:
## reading that text took 9.4 ms a unit on the main thread the first time one was drawn, the binary one takes 0.7 ms (49 units, 2026-12-28). Index: {src: {file: md5}, k: {"1" | "2": {cols: [...]}}}; a column is
## {same: column} or {w, h, cells: [[x, y, width (negative = mirrored), height, dx, dy, at, length, team length, team bytes] per heading]}. A blob
## is the heading's picture (lossless WebP), then its team list: the pixels the mask marks, as u32 indices (Zstandard), so no mask is read.
## With "edges" in the index the hi-def pictures are stored with their clear border filled (Image.fix_alpha_edges: the costliest step of a
## build, up to 40 ms on a transport aircraft): they are up to 4 px larger on each side, and a cell ends with that border [left, top].
## A unit with a turning layer (rotor, propeller, cutter: manifest spin12) has its cells beside cols, as k["1" | "2"].spin.
## Slice 8's files hold one picture for all headings of a column instead (pic: [at, length], team: [at, length, bytes]); both are read.
##
## A unit marked "cut" keeps no sheets in assets/ (147 MB of PNG beside the same pixels here): its file also holds fw, fh and pivot, and sheet()
## puts any of its sheets, masks and turning layers together again, pixel for pixel (ArtCatalog.decode asks it; for tests and tools, a match
## never does). tools/art/cut_units13.gd -- --sheets=<folder> writes them out as PNG files.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")

const DEFS := {"a_anvil_dropship": true, "a_anvil_dropship_2": true, "a_juggernaut": true}
const PAGE := 1 << 16                   # above Composite13.PAGE; page = PAGE + set * COLS + column
const COLS := 1024                      # pictures of one set: frames, or frames x 8 headings
# Texture bytes kept, with their mipmaps. Measured 2026-12-28 with an army of 24 units on the move (static plus texture memory): 1105 MB with the
# older pictures; with these 1032 MB and what is kept here. 112 MB keeps the match within 5 percent of before (at 160 it was 7 percent more),
# and is twice what the same army needs standing (53 MB). Pictures on the screen are kept even beyond it (KEEP_FRAMES).
const CACHE_BYTES := 112 * 1024 * 1024
const KEEP_FRAMES := 90                 # a frame drawn this recently is never dropped
const MAX_JOBS := 3
const LAND_BYTES := 1536 * 1024         # PROVISIONAL: finished pictures handed to the renderer in one frame (at least one)
const GAP := 8                          # clear pixels round every cell (BatchArt.HD_GAP)
const SPIN := "_spin"                   # name ending of a turning layer's sheet
const FIRST := ["idle", "landed", "turret"]       # read as soon as such a unit is on the map (turret: a turret's own sheet)

static var _spins := {}                 # def -> index of its turning layer
static var _files := {}                 # def -> index, or {} when the file is missing or older than its sheet

var sets: Array = []                    # {def, k, lut, idx, units: [picture per column * 8 + heading], recs: [record or null per picture], groups, first}
var _set_ids := {}                       # "def|k|colour" -> set number
var _want: Array = []                   # [set, picture] to read: what is on the screen first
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
	if _files.has(def):
		return not (_files[def] as Dictionary).is_empty()
	return takes(def) and not index(def).is_empty()


## Slice 7: beside DEFS every unit whose manifest entry says "cut" (tools/art/g14_upgrade/g14_up_install.gd marks the big sheets).
static func takes(def: String) -> bool:
	return DEFS.has(def) or bool((ArtCatalog.manifest().get("vehicles", {}).get(def, {}) as Dictionary).get("cut", false))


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
	var d := read_index(p)
	if d.is_empty():
		push_warning("Cut13: %s is missing; the whole sheet is read instead" % p)
		return {}
	if (d.k["1"].cols as Array).size() != (spec.frames as Array).size():
		push_warning("Cut13: %s does not fit its sheet; run tools/art/cut_units13.gd" % p)
		return {}
	_files[def] = d
	return d


## The index of the file at p, with its path and where its pictures start; {} when it is no such file. Touches nothing shared.
static func read_index(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	var mark := f.get_buffer(4).get_string_from_ascii() if f != null else ""
	if mark != "CUT1" and mark != "CUT2":
		return {}
	var n := f.get_32()
	var d = bytes_to_var(f.get_buffer(n)) if mark == "CUT2" else JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	if not (d is Dictionary):
		return {}
	d["path"] = p
	d["blob"] = 8 + n
	return d


## The whole sheet (or mask, or turning layer) at path, put together from its unit's file; null when no file holds it. Slow (up to a second).
## Any thread: touches nothing shared.
static func sheet(path: String) -> Image:
	var name := path.get_file().get_basename()
	var mask := name.ends_with("_mask")
	var hd := name.contains("@2x")
	var def := name.trim_suffix("_mask").trim_suffix("@2x")
	var spin := def.ends_with(SPIN) and not FileAccess.file_exists("%s/%s.cut" % [path.get_base_dir(), def])
	var idx := {}
	if FileAccess.file_exists("%s/%s.cut" % [path.get_base_dir(), def.trim_suffix(SPIN) if spin else def]):
		idx = read_index("%s/%s.cut" % [path.get_base_dir(), def.trim_suffix(SPIN) if spin else def])
	var part: Dictionary = (idx.get("k", {}) as Dictionary).get("2" if hd else "1", {})
	if not idx.has("fw") or (spin and not part.has("spin")):
		return null
	var cols: Array = part.spin if spin else part.cols
	var k := 2 if hd else 1
	var cell := Vector2i(int(idx.fw), int(idx.fh)) * k
	var out := Image.create(cell.x * cols.size(), cell.y * 8, false, Image.FORMAT_RGBA8)
	var f := FileAccess.open(idx.path, FileAccess.READ)
	for i in cols.size():
		var own: Dictionary = cols[_own(cols, i)]
		for r in 8:
			var a: Array = own.cells[r]
			var one := _unpack(f, int(idx.blob), a.slice(6), PackedByteArray())
			if one == null:
				return null
			var pad := _pad(a)
			var rc := Rect2i(pad, Vector2i(absi(int(a[2])), int(a[3])))      # without the border, whose colours are filled in
			var keep := one
			if mask:
				keep = Image.create(one.get_width(), one.get_height(), false, Image.FORMAT_RGBA8)
				if int(a[9]) > 0:
					var list := _team_list(f, int(idx.blob), a.slice(6))
					var d := keep.get_data()
					for p in list:
						d.encode_u32(p * 4, 0xffffffff)
					keep.set_data(one.get_width(), one.get_height(), false, Image.FORMAT_RGBA8, d)
			var to := Vector2i(i, r) * cell + Vector2i(int(idx.pivot[0]), int(idx.pivot[1])) * k + Vector2i(int(a[4]), int(a[5]))
			if int(a[2]) < 0:
				one.flip_x()
				if keep != one:
					keep.flip_x()
				rc.position.x = one.get_width() - rc.end.x
			out.blit_rect_mask(keep, one, rc, to)      # only where the picture is not clear
	return out


## The index of def's turning layer, in the same form (its cells are its columns); {} when the file has none.
static func spin_index(def: String) -> Dictionary:
	if not _spins.has(def):
		var d := index(def) if has(def) else {}
		_spins[def] = {}
		if not d.is_empty() and (d.k["1"] as Dictionary).has("spin"):
			_spins[def] = {"edges": edged(d), "path": d.path, "blob": d.blob, "k": {"1": {"cols": d.k["1"].spin}, "2": {"cols": d.k["2"].spin}}}
	return _spins[def]


## The set of def's turning layer: its phases are its frames; no team colour, nothing read before it turns.
func spin_set(def: String, k: int) -> int:
	var key := "%s|%d|spin" % [def, k]
	if not _set_ids.has(key):
		var idx := spin_index(def)
		var frames := []
		for i in (idx.k[str(k)].cols as Array).size():
			frames.append("spin%d" % i)
		_add_set(key, def, k, PackedByteArray(), idx, frames, [])
		_tables(sets[-1], PAGE + (sets.size() - 1) * COLS)
	return _set_ids[key]


func set_of(def: String, k: int, team: Color, ck: String) -> int:
	var key := "%s|%d|%s" % [def, k, ck]
	if not _set_ids.has(key):
		var frames: Array = ArtCatalog.manifest().vehicles[def].frames
		var first := []
		for n in FIRST:
			if frames.has(n):
				first.append(frames.find(n))
		_add_set(key, def, k, ArtCatalog.tint_lut(team), index(def), frames, first)
	return _set_ids[key]


func _add_set(key: String, def: String, k: int, lut: PackedByteArray, idx: Dictionary, frames: Array, first: Array) -> void:
	var nf := frames.size()
	var groups := {}
	for i in frames.size():
		var g := String(frames[i]).rstrip("0123456789")
		groups[g] = groups.get(g, []) + [i]
	var cols: Array = idx.k[str(k)].cols
	# a picture per heading, number heading * frames + column; slice 8's first files keep the eight headings of a column in one
	var split: bool = not (cols[_own(cols, 0)] as Dictionary).has("pic") and nf * 8 <= COLS
	var units := PackedInt32Array()
	units.resize(nf * 8)
	for i in nf:
		var j := _own(cols, i)
		for r in 8:
			units[i * 8 + r] = j
			if split:
				var q := 0
				while cols[j].cells[q][6] != cols[j].cells[r][6]:   # a mirrored heading shares its cell
					q += 1
				units[i * 8 + r] = q * nf + j
	var recs := []
	recs.resize(nf * 8 if split else nf)
	if split:
		first = first if DEFS.has(def) else first.slice(0, 1)      # the picture that stands in for any other: one frame in all eight headings
	_set_ids[key] = sets.size()
	sets.append({"def": def, "k": k, "lut": lut, "idx": idx, "cols": cols, "split": split, "units": units, "recs": recs, "frames": frames, "groups": groups, "first": first})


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
	c.append(-1)         # 47: the last frame shown * 8 + its heading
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
			tb[i * 8 + r] = Vector2(_spot(a) if s.split else Vector2i(int(a[0]), int(a[1]))) / k
			sz[i * 8 + r] = Vector2(a[2], a[3]) / k
			off[i * 8 + r] = Vector2(a[4], a[5]) / k
			pg[i * 8 + r] = base + int(s.units[i * 8 + r])
	s["tb"] = tb
	s["sz"] = sz
	s["off"] = off
	s["pg"] = pg


## Where cell a stands in its own picture: GAP from the edge, at its old place modulo 8, so the small mipmaps come out as in the sheet.
static func _spot(a: Array) -> Vector2i:
	return Vector2i(GAP + (int(a[0]) & 7), GAP + (int(a[1]) & 7))


static func _own(cols: Array, i: int) -> int:
	return int(cols[i].get("same", i))


## Asks for the pictures a unit of this kind shows first.
func first(si: int) -> void:
	for i in sets[si].first:
		for r in (8 if sets[si].split else 1):
			_ask(si, int(sets[si].units[i * 8 + r]), false)


## The heading pick() answered for: the one asked for, or with hold the one shown until the new heading is read.
var row_out := 0


## The frame to draw for frame fi of entry c in heading row: fi itself, the last one shown while fi is read, or -1 (nothing read yet).
## hold (a thing on the map, whose entry is its own): what turns keeps its last complete picture, heading and all (row_out), until the new heading
## is there: POSE = in the pose asked for when that is read in the old heading, LAST = exactly the picture shown last. other = the second layer
## of it (rotor, propeller) is read in the heading asked for. Before, an aircraft that turned stood without its rotor and in its standing picture
## for up to 19 frames (measured 2026-12-28).
const POSE := 1
const LAST := 2
func pick(c: Array, fi: int, row := 0, hold := 0, other := true) -> int:
	row_out = row
	var si := int(c[46])
	var s: Dictionary = sets[si]
	if fi < 0 or fi >= (s.frames as Array).size():
		fi = 0
	var u := int(s.units[fi * 8 + row])
	var r = s.recs[u]
	if r == null or r.tex == null:
		_ask(si, u, true)
		r = s.recs[u]
	var was := int(c[47])
	if hold > 0 and s.split and was >= 0 and (not other or ((was & 7) != row and (r == null or r.tex == null))):
		var old := was & 7
		for i in ([fi, was >> 3] if hold == POSE and old != row else [was >> 3]):
			var h = s.recs[int(s.units[i * 8 + old])]
			if h != null and h.tex != null:
				_ask_group(si, fi, row)
				h.used = frame
				holds += 1
				row_out = old
				return i
	if hold > 0 and s.split and was < 0 and not other:   # its first picture: body and second layer appear together
		_ask_group(si, fi, row)
		blanks += 1
		return -1
	if r != null and r.tex != null:
		if int(c[47]) != fi * 8 + row:
			_ask_group(si, fi, row)
		r.used = frame
		c[47] = fi * 8 + row
		return fi
	_ask_group(si, fi, row)
	for i in ([int(c[47]) >> 3] if int(c[47]) >= 0 else []) + s.first:
		r = s.recs[int(s.units[i * 8 + row])]
		if r != null and r.tex != null:
			r.used = frame
			holds += 1
			return i
	blanks += 1
	return -1


## A frame of set si that is read in heading row, the wanted one first; -1: none yet (then they are asked for).
func any_of(si: int, fi: int, row: int) -> int:
	var s: Dictionary = sets[si]
	var n: int = (s.frames as Array).size()
	for d in n:
		var i := (fi + d) % n
		var r = s.recs[int(s.units[i * 8 + row])]
		if r != null and r.tex != null:
			r.used = frame
			return i
	_ask(si, int(s.units[fi * 8 + row]), true)
	_ask_group(si, fi, row)
	return fi if sync else -1


## The picture behind a page is on the screen again (entity_layer's kept entries): it stays loaded, or is read again.
func touch(page: int) -> void:
	var si := (page - PAGE) / COLS
	var u := (page - PAGE) % COLS
	var r = sets[si].recs[u]
	if r == null:
		_ask(si, u, true)
	else:
		r.used = frame


func _ask_group(si: int, fi: int, row: int) -> void:
	var s: Dictionary = sets[si]
	for i in s.groups[String(s.frames[fi]).rstrip("0123456789")]:
		_ask(si, int(s.units[i * 8 + row]), false)


## Reads picture u of a set on a worker thread; seen = something on the screen waits for it. Without threads (headless) at once.
var sync := false
func _ask(si: int, u: int, seen: bool) -> void:
	var s: Dictionary = sets[si]
	if s.recs[u] != null:
		return
	if sync:
		if seen:
			var r := _rec(si, u)
			_read(r, s.idx, s.lut)
			_land(r)
		return
	var w := [si, u]
	var at := _want.find(w)
	if at >= 0:
		if not seen or at == 0:
			return
		_want.remove_at(at)
	if seen:
		_want.push_front(w)
	else:
		_want.append(w)


func _rec(si: int, u: int) -> Dictionary:
	var n: int = (sets[si].frames as Array).size()
	var r := {"set": si, "unit": u, "col": u % n, "c": sets[si].cols[u % n], "k": sets[si].k, "tex": null, "img": null, "used": frame, "bytes": 0}
	if sets[si].split:
		r["row"] = u / n
	sets[si].recs[u] = r
	return r


## One heading of one frame as ArtCatalog's single pictures need it (bunker floors, panels, the aiming overlay): the whole cell, k times
## fw x fh, in the team colour of lut (empty = as drawn), without mipmaps. null: this unit has no cut file. Main thread only.
static func cell_image(spec: Dictionary, lut: PackedByteArray, fi: int, row: int, k: int) -> Image:
	var def := String(spec.file).get_file().get_basename()
	if not has(def):
		return null
	var idx := index(def)
	if fi < 0 or fi >= (idx.k[str(k)].cols as Array).size():
		return null
	return cell_work(spec, idx, lut, fi, row, k, _open(String(idx.path)))


## The file at path, open: the last four stay open, opening one takes longer than reading a picture. Main thread only.
static var _handles: Array = []         # [path, FileAccess], last used first
static func _open(path: String) -> FileAccess:
	for i in _handles.size():
		if _handles[i][0] == path:
			_handles.push_front(_handles.pop_at(i))
			return _handles[0][1]
	var f := FileAccess.open(path, FileAccess.READ)
	if f != null:
		_handles.push_front([path, f])
		_handles.resize(mini(4, _handles.size()))
	return f


## Are the clear borders of this file's hi-def pictures filled already?
static func edged(idx: Dictionary) -> bool:
	return bool(idx.get("edges", false))


static func _pad(a: Array) -> Vector2i:
	return Vector2i(int(a[10]), int(a[11])) if a.size() > 11 else Vector2i.ZERO


## The same picture made on a worker thread (ArtCatalog's build ahead): reads the file itself and touches nothing shared. idx = index(def),
## taken on the main thread. Only this heading is read and unpacked (a file of slice 8's first form: the whole frame).
static func cell_work(spec: Dictionary, idx: Dictionary, lut: PackedByteArray, fi: int, row: int, k: int, f: FileAccess = null) -> Image:
	var cols: Array = idx.k[str(k)].cols
	var c: Dictionary = cols[_own(cols, fi)]
	var a: Array = c.cells[row]
	var part: Image = null
	if c.has("pic"):
		var r := {"c": c, "k": 1, "img": null}
		_read(r, idx, lut)
		if r.img != null:
			part = (r.img as Image).get_region(Rect2i(int(a[0]), int(a[1]), absi(int(a[2])), int(a[3])))
	else:
		if f == null:
			f = FileAccess.open(idx.path, FileAccess.READ)
		if f != null:
			part = _unpack(f, int(idx.blob), a.slice(6), lut)
	if part == null:
		return null
	var pad := _pad(a)
	if int(a[2]) < 0:
		part.flip_x()
		pad.x = part.get_width() + int(a[2]) - pad.x
	var out := Image.create(int(spec.fw) * k, int(spec.fh) * k, false, Image.FORMAT_RGBA8)
	out.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(int(spec.pivot[0]) * k + int(a[4]), int(spec.pivot[1]) * k + int(a[5])) - pad)
	return out


## Once per frame (BatchArt.flush_frame): finished pictures become textures (up to LAND_BYTES), waiting ones start, old ones go.
func pump() -> void:
	frame += 1
	var landed := 0
	for r in _jobs.duplicate():
		if landed < LAND_BYTES and WorkerThreadPool.is_task_completed(int(r.task)):
			WorkerThreadPool.wait_for_task_completion(int(r.task))
			r.erase("task")
			_jobs.erase(r)
			_land(r)
			landed += int(r.bytes)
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
	var base := int(idx.blob)
	var img: Image = null
	if c.has("pic"):
		img = _unpack(f, base, [c.pic[0], c.pic[1], c.team[1], c.team[2]], lut)
	elif r.has("row"):              # one heading
		var a: Array = c.cells[int(r.row)]
		var one := _unpack(f, base, a.slice(6), lut)
		if one == null:
			return
		var to := _spot(a)
		img = Image.create((to.x + absi(int(a[2])) + GAP + 7) & ~7, (to.y + int(a[3]) + GAP + 7) & ~7, false, Image.FORMAT_RGBA8)
		img.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), to - _pad(a))
	else:
		img = Image.create(int(c.w), int(c.h), false, Image.FORMAT_RGBA8)
		var done := {}
		for a in c.cells:
			if done.has(a[6]):      # a mirrored heading shares its cell
				continue
			done[a[6]] = true
			var one := _unpack(f, base, a.slice(6), lut)
			if one == null:
				return
			img.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i(int(a[0]), int(a[1])) - _pad(a))
	if img == null:
		return
	if int(r.k) > 1:
		if not edged(idx):
			img.fix_alpha_edges()
		img.generate_mipmaps()
	r.img = img


## One stored picture, tinted through lut (empty = as drawn). at = [place, bytes of the picture, bytes of its team list, those unpacked].
static func _unpack(f: FileAccess, base: int, at: Array, lut: PackedByteArray) -> Image:
	f.seek(base + int(at[0]))
	var img := Image.new()
	if img.load_webp_from_buffer(f.get_buffer(int(at[1]))) != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if int(at[3]) > 0 and not lut.is_empty():
		var list := _team_list(f, base, at)
		var d := img.get_data()
		for p in list:      # as ArtCatalog.tint_bytes, on the marked pixels only
			var i := p * 4
			var q := d[i] * 3
			d[i] = lut[q]
			d[i + 1] = lut[q + 1]
			d[i + 2] = lut[q + 2]
		img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)
	return img


## The marked pixels of a stored picture; at as in _unpack.
static func _team_list(f: FileAccess, base: int, at: Array) -> PackedInt32Array:
	f.seek(base + int(at[0]) + int(at[1]))
	return f.get_buffer(int(at[2])).decompress(int(at[3]), FileAccess.COMPRESSION_ZSTD).to_int32_array()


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
		sets[r.set].recs[r.unit] = null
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
