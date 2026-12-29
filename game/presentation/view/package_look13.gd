extends RefCounted
## G13 slice 7: the visible packages of a vehicle (armour plates, slat cage, sensor mast, roof cage, nose armour, borer branch) as pictures
## laid over the vehicle's own. One place for the map (entity_layer, through push), everything that draws ArtCatalog.entity_sprite (bunker
## floors, lifts, trains: its "kit" entry comes from over) and cards (card, icon). The kits stand in the folders of DIRS: manifest section
## packs13 "<vehicle>|<package>" (docs/g13/packages/README.md). Which kits a vehicle carries comes from the snapshot (snap.kits13, a "kits13"
## key on lift and train records) or from a unit's own design13; both hold only what is seen on the hull (RenderSnap.look13).
## Nothing here is kept per vehicle but the mast's height, so a refit shows with the next picture. The finished pushes are kept per type, kits,
## density and frame (book), beside the pages they name (BatchArt.kit_books); one with a picture still missing is not.
## In a windowed game the manifest and the sheets are read on worker threads (B-083 rule: a worker writes only its pre-filled result, each
## task is waited on once, on the main thread); a kit is not drawn until its sheet is read. PRESENTATION ONLY.
const RenderSnap = preload("res://sim/render_snap.gd")
const DIRS := ["res://assets/art/g13_packages/", "res://assets/art/g13_branches/"]
const PAD := 4               # clear hi-def pixels round a cropped kit picture (2 at normal size)
const UP_BYTES := 1 << 18    # PROVISIONAL: new kit textures handed to the renderer in one frame (at least one)
const JOBS_MAX := 3          # PROVISIONAL: sheets read at the same time
const IMG_MAX := 16 << 20    # PROVISIONAL: bytes of cropped pictures kept ready; those of the sheets read longest ago are kept packed only
const WAIT_MS := 100         # a frame whose sheet is still being read is looked at again after this long (and up to 63 ms more: not all at once)
const GUNS := {"g7_cn_strike_apc": true, "g7_op_tactical_apc": true}   # apc_gun7.gd draws their roof guns: the roof cage goes over them
const LATE := "cage"

static var async := DisplayServer.get_name() != "headless"
static var _man = null       # "def|pid" -> {"hull": part, "tur": part} (either may be missing); null = not read yet
static var _man_job := {}
static var _plans := {}      # def -> {kits: {hull, late, tur: [parts in drawing order]}}
static var _sheets := {}     # sheet path -> Array per col * 8 + row: [Image or null, off, size, Texture2D or null, packed or null];
                             # [] = no such sheet. packed: the picture with its smaller ones (image); null = nothing painted
static var _img := {}        # sheet path -> bytes of its Images, in the order they were read
static var _img_bytes := 0
static var _gen := 0         # goes up when the pictures are forgotten: kept pushes name their textures
static var _jobs := {}       # sheet path -> {id, out}
const OVERS_MAX := 2048
static var _overs := {}      # key of over() -> {texture, offset}
static var _same := {}       # _sig -> the same dictionary
static var _icons := {}
static var _up_frame := -1
static var _up_bytes := 0
static var made := 0         # kit textures made (probe)
static var made_bytes := 0   # their pixels at level 0


# ---------------------------------------------------------------- which kits
## The kits seen on a unit, a snapshot record or a picture proxy, in drawing order ("plates|mast"); "" = none.
static func of(u: Dictionary) -> String:
	return String(u["kits13"]) if u.has("kits13") else RenderSnap.look13(u)


## The same for a design that is not on a vehicle yet {slot: package}.
static func of_packs(packs: Dictionary) -> String:
	return RenderSnap.look13({"design13": {"packs": packs}})


## Has vehicle def a picture of package pid?
static func has(def: String, pid: String) -> bool:
	return man(true).has(def + "|" + pid)


# ---------------------------------------------------------------- the manifests
static func man(wait := false) -> Dictionary:
	if _man != null:
		return _man
	if async and not wait:
		if _man_job.is_empty():
			var out := {"man": null}
			_man_job = {"out": out, "id": WorkerThreadPool.add_task(_man_work.bind(DIRS, out), false, "kit list")}
			return {}
		if not WorkerThreadPool.is_task_completed(int(_man_job.id)):
			return {}
	if not _man_job.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_man_job.id))
		_man = _man_job.out.man
		_man_job = {}
	else:
		var out := {"man": null}
		_man_work(DIRS, out)
		_man = out.man
	return _man


static func _man_work(dirs: Array, out: Dictionary) -> void:
	var m := {}
	for d in dirs:
		if FileAccess.file_exists(d + "manifest.json"):
			var j = JSON.parse_string(FileAccess.get_file_as_string(d + "manifest.json"))
			if j is Dictionary:
				m.merge(read(d, j.get("packs13", {})), true)
	out["man"] = m


## The entries of a manifest section whose pictures stand in dir.
static func read(dir: String, section: Dictionary) -> Dictionary:
	var m := {}
	for key in section:
		var e: Dictionary = section[key]
		var one := {}
		if e.has("file"):
			one["hull"] = _part(dir, String(key), e)
		if e.has("turret"):
			one["tur"] = _part(dir, String(key), e.turret)
		m[String(key)] = one
	return m


static func _part(dir: String, key: String, e: Dictionary) -> Dictionary:
	var nf := int(e.nf)
	var col := PackedInt32Array()
	for c in e.col:
		col.append(int(c))
	var off := PackedVector2Array()
	var off2 := PackedVector2Array()
	off.resize(nf * 8)
	off2.resize(nf * 8)
	for r in 8:
		for i in nf:
			off[i * 8 + r] = Vector2(float(e.off[r][i][0]), float(e.off[r][i][1]))
			off2[i * 8 + r] = Vector2(float(e.off2[r][i][0]), float(e.off2[r][i][1])) * 0.5
	var up := PackedInt32Array()
	if e.has("raise"):
		for n in ["up_1", "up_2", "up_3"]:
			up.append(int(e.raise[n]))
	return {"key": key, "of": String(e.of), "file": [dir + String(e.file), dir + String(e.hd_file)], "fw": int(e.fw), "fh": int(e.fh),
		"pivot": Vector2i(int(e.pivot[0]), int(e.pivot[1])), "cols": int(e.cols), "nf": nf, "col": col, "off": [off, off2], "up": up, "skip": e.get("skip", [])}


## The parts of these kits on vehicle def: hull (over the body), late (over the roof guns too), tur (on the turret of mbt / ifv). A kit without
## a picture for this vehicle, or one made for another sheet, has no part.
static func plan(def: String, kits: String) -> Dictionary:
	var of_def = _plans.get(def)
	if of_def != null and of_def.has(kits):
		return of_def[kits]
	var m := man()
	if _man == null:
		return {"hull": [], "late": [], "tur": []}
	var p := {"hull": [], "late": [], "tur": []}
	for pid in kits.split("|", false):
		var one: Dictionary = m.get(def + "|" + pid, {})
		for k in one:
			if _fit(one[k]):
				p["tur" if k == "tur" else ("late" if pid == LATE and GUNS.has(def) else "hull")].append(one[k])
	if of_def == null:
		of_def = {}
		_plans[def] = of_def
	of_def[kits] = p
	return p


## Once per part, on the main thread: do its frame numbers belong to the sheet in use? Frames without a kit picture get column -1.
static func _fit(part: Dictionary) -> bool:
	if part.has("fit"):
		return part.fit
	var frames: Array = ArtCatalog.manifest().get("vehicles", {}).get(part.of, {}).get("frames", [])
	part["fit"] = frames.size() == int(part.nf) and (part.col as PackedInt32Array).size() == int(part.nf)
	if not part.fit:
		push_warning("PackageLook13: the kit %s is not made for the sheet of %s in use" % [part.key, part.of])
		return false
	var col: PackedInt32Array = part.col
	for nm in part.skip:
		if frames.has(String(nm)):
			col[frames.find(String(nm))] = -1
	var still := true
	for i in frames.size():
		if String(frames[i]).begins_with("idle12") and col[i] != col[0]:
			still = false
	part["col"] = col
	part["still"] = still   # its mast may go up: the vehicle's standing frames do not swing it about
	return true


# ---------------------------------------------------------------- the sheets
## Are all sheets of these kits read at density k? When not, they are being read from now on.
static func ready(def: String, kits: String, k: int) -> bool:
	var p := plan(def, kits)
	if _man == null:
		return false
	var all := true
	for g in p:
		for part in p[g]:
			all = _sheet(part, k) != null and all
	return all


static func _sheet(part: Dictionary, k: int):
	var path: String = part.file[k - 1]
	var s = _sheets.get(path)
	if s != null:
		return s
	var j = _jobs.get(path)
	if j == null:
		if async and _jobs.size() >= JOBS_MAX and not _room():
			return null
		var out := {"cells": null}
		if not async:
			_sheet_work(path, int(part.cols), Vector2i(part.fw, part.fh), part.pivot, k, out)
			_keep(path, out.cells)
			return out.cells
		_jobs[path] = {"out": out, "id": WorkerThreadPool.add_task(_sheet_work.bind(path, int(part.cols), Vector2i(part.fw, part.fh), part.pivot, k, out), false, "kit sheet")}
		return null
	if async and not WorkerThreadPool.is_task_completed(int(j.id)):
		return null
	return _land(path)


## Is a place free for one more sheet? Takes in what has been read, also what nobody asked for again.
static func _room() -> bool:
	for path in _jobs.keys():
		if WorkerThreadPool.is_task_completed(int(_jobs[path].id)):
			_land(path)
	return _jobs.size() < JOBS_MAX


static func _land(path: String):
	WorkerThreadPool.wait_for_task_completion(int(_jobs[path].id))
	_keep(path, _jobs[path].out.cells)
	_jobs.erase(path)
	return _sheets[path]


static func _keep(path: String, cells: Array) -> void:
	_sheets[path] = cells
	_img[path] = 0
	for c in cells:
		if c[0] != null:
			_count(path, c[0])
	_drop(path)


static func _count(path: String, im: Image) -> void:
	var n := im.get_width() * im.get_height() * 4
	_img[path] = int(_img.get(path, 0)) + n
	_img_bytes += n


## Over IMG_MAX: the sheets read longest ago keep their packed pictures only (never the sheet just asked for).
static func _drop(but: String) -> void:
	for path in _img.keys():
		if _img_bytes <= IMG_MAX:
			return
		if path != but:
			for c in _sheets[path]:
				c[0] = null
			_img_bytes -= int(_img[path])
			_img.erase(path)


## The picture of a cell, from its packed form when it is not kept ready; with its smaller ones (mipmaps) when mip.
static func image(c: Array, mip := false) -> Image:
	if c[0] != null and not mip:
		return c[0]
	var p: Array = c[4]
	var im := Image.create_from_data(p[1], p[2], p[3], Image.FORMAT_RGBA8, (p[0] as PackedByteArray).decompress(p[4], FileAccess.COMPRESSION_ZSTD))
	if not mip:
		im.clear_mipmaps()
	return im


## Any thread: every cell of the sheet cropped to what is painted, its clear border in the colour of its edge (filtered drawing).
static func _sheet_work(path: String, cols: int, cell: Vector2i, pivot: Vector2i, k: int, out: Dictionary) -> void:
	var cells := []
	var img := ArtCatalog.decode(path)
	if img != null and img.get_width() >= cols * cell.x * k and img.get_height() >= 8 * cell.y * k:
		for c in cols:
			for r in 8:
				var one := img.get_region(Rect2i(Vector2i(c, r) * cell * k, cell * k))
				var u := one.get_used_rect()
				if not u.has_area():
					cells.append([null, Vector2.ZERO, Vector2.ZERO, null, null])
					continue
				var pad := PAD * k / 2
				var a := Vector2i((u.position.x - pad) & ~1, (u.position.y - pad) & ~1)
				var b := Vector2i((u.end.x + pad + 1) & ~1, (u.end.y + pad + 1) & ~1)
				var im := Image.create(b.x - a.x, b.y - a.y, false, Image.FORMAT_RGBA8)
				im.blit_rect(one, u, u.position - a)
				var mip := im
				if k == 2:
					im.fix_alpha_edges()
					mip = im.duplicate()
					mip.generate_mipmaps()
				var raw := mip.get_data()
				cells.append([im, Vector2(a - pivot * k) / float(k), Vector2(b - a) / float(k), null,
					[raw.compress(FileAccess.COMPRESSION_ZSTD), im.get_width(), im.get_height(), k == 2, raw.size()]])
	out["cells"] = cells


## Everything that is being read, waited for (tests, tools).
static func flush() -> void:
	man(true)
	for path in _jobs.keys():
		_land(path)


## Forgets every picture (tests; the next draw reads them again).
static func clear() -> void:
	flush()
	_gen += 1
	_sheets.clear()
	_img.clear()
	_img_bytes = 0
	_overs.clear()
	_same.clear()
	_icons.clear()
	_plans.clear()
	_man = null


## Kit picture of part for the vehicle's frame fi in sheet row row at density k (1 normal, 2 hi-def): [Image, offset from the drawing point,
## size in normal pixels, texture], null = nothing to draw. up: 0 = the mast lowered, 1 to 3 = going up.
static func cell(part: Dictionary, fi: int, row: int, k: int, up := 0):
	var c = _cell(part, fi, row, k, up)
	if c != null and c[0] == null:
		c[0] = image(c)
		_count(part.file[k - 1], c[0])
		_drop(part.file[k - 1])
	return c


## The same without unpacking: its Image may be null.
static func _cell(part: Dictionary, fi: int, row: int, k: int, up := 0):
	if fi < 0 or fi >= int(part.nf):
		return null
	var c: int = part.col[fi]
	if c < 0:
		return null
	if up > 0 and (part.up as PackedInt32Array).size() == 3:
		c = part.up[up - 1]
	var s = _sheet(part, k)
	if s == null or c * 8 + row >= (s as Array).size() or s[c * 8 + row][4] == null:
		return null
	return s[c * 8 + row]


## Has the renderer got enough new textures in this frame?
static func _full() -> bool:
	if not async:
		return false
	var f := Engine.get_process_frames()
	if f != _up_frame:
		_up_frame = f
		_up_bytes = 0
	return _up_bytes > UP_BYTES


## The texture of a cell; null when this frame has handed the renderer enough new ones (it comes with the next).
static func texture(c: Array, k: int) -> Texture2D:
	if c[3] != null:
		return c[3]
	var bytes: int = int(c[4][1]) * int(c[4][2]) * 4
	if async:
		if _full():
			return null
		_up_bytes += bytes
	c[3] = ArtCatalog.hd_texture(image(c, true), int(c[2].x), int(c[2].y)) if k == 2 else ImageTexture.create_from_image(image(c))
	made += 1
	made_bytes += bytes
	return c[3]


# ---------------------------------------------------------------- the map
## The kept pushes of vehicle def with these kits at density k, for one BatchArt (its pages): {hull, late, tur: {frame key: list}, mast: has it a
## sensor mast, ...}. A refit asks for another book, another density too; the colour of a push is never kept.
static func book(art, def: String, kits: String, k: int) -> Dictionary:
	if art.kit_gen != _gen:
		art.kit_books.clear()
		art.kit_gen = _gen
	var of_def = art.kit_books.get(def)
	if of_def == null:
		of_def = {}
		art.kit_books[def] = of_def
	var two = of_def.get(kits)
	if two == null:
		two = [null, null]
		of_def[kits] = two
	if two[k - 1] == null:
		two[k - 1] = {"hull": {}, "late": {}, "tur": {}, "wait": {}, "mast": kits.contains("mast"), "def": def, "kits": kits, "k": k}
	return two[k - 1]


## Pushes the kits of one vehicle over the picture entity_layer just pushed: frame fi, sheet row, drawing point sp. group: "hull" (over the
## body), "late" (over its roof guns), "tur" (fi, row, sp = the turret's column, row and ring).
static func push(el, bk: Dictionary, group: String, fi: int, row: int, sp: Vector2, layer: int, y: float, mod: Color, up := 0) -> void:
	var l = bk[group].get((fi * 8 + row) * 4 + up)
	if l == null:
		l = _work(el.art, bk, group, fi, row, up)
	for q in l:
		el._push(layer, y, q[0], q[1], sp + (q[2] as Vector2), q[3], mod)


## Works out one list of pushes [[page, source, offset, size], ...] and keeps it when every picture is there; until then it is worked out again
## while and what is there is drawn.
static func _work(art, bk: Dictionary, group: String, fi: int, row: int, up: int) -> Array:
	var key := (fi * 8 + row) * 4 + up
	var wk := "%s%d" % [group, key]
	var held = bk.wait.get(wk)
	var now := Time.get_ticks_msec()
	if held != null and (now < held[1] or _full()):
		return held[0]
	var k: int = bk.k
	var l := []
	var parts: Array = plan(bk.def, bk.kits)[group]
	var all := _man != null
	var wait := 0 if all else WAIT_MS
	for part in parts:
		var c = _cell(part, fi, row, k, up if up > 0 and part.still and part.col[fi] == part.col[0] else 0)
		if c == null:
			if fi >= 0 and fi < int(part.nf) and part.col[fi] >= 0 and not _sheets.has(part.file[k - 1]):
				all = false
				wait = WAIT_MS + (key * 7 & 63)
			continue
		var tex := texture(c, k)
		if tex == null:
			all = false
			continue
		l.append([art.kit_page(tex), Rect2(Vector2.ZERO, c[2]), (c[1] as Vector2) + (part.off[k - 1] as PackedVector2Array)[fi * 8 + row], c[2]])
	if all:
		bk[group][key] = l
		bk.wait.erase(wk)
	else:
		bk.wait[wk] = [l, now + wait]
	return l


const RISE_AFTER := 1.5      # seconds a vehicle stands before its mast goes up (PROVISIONAL)
const RISE_STEP := 0.25
const LOWER_STEP := 0.08
static var _mast := {}       # unit id -> [height 0..3, time of the last change or of the last drive]


## How far up the sensor mast of unit id is: it goes up once the vehicle has stood for a moment and comes down as it drives off.
static func mast(id: int, moving: bool, t: float) -> int:
	var s = _mast.get(id)
	if s == null or t < s[1]:
		s = [0, t]
		_mast[id] = s
	if moving:
		if s[0] == 0:
			s[1] = t
		elif t - s[1] >= LOWER_STEP:
			s = [s[0] - 1, t]
			_mast[id] = s
	elif s[0] < 3 and t - s[1] >= (RISE_AFTER if s[0] == 0 else RISE_STEP):
		s = [s[0] + 1, t]
		_mast[id] = s
	return s[0]


static func forget(id: int) -> void:
	_mast.erase(id)


# ---------------------------------------------------------------- single pictures (floors, lifts, trains, cards)
## Frame columns of a vehicle with kits: [body, turret]. The turret of mbt and ifv is laid over the hull's kits, so the body is drawn without it;
## turret -1 = part of the body, as on every other vehicle.
static func columns(def: String, spec: Dictionary, fi: int, moving: bool, id: int, hp: float, t: float) -> Vector2i:
	var T13 = load("res://presentation/view/turret13.gd")
	var d: Dictionary = T13.of(def)
	if d.is_empty() or not d.own:
		return Vector2i(fi, -1)
	return T13.split(d, ArtCatalog.anim12_cols(def, spec, spec.frames), fi, moving, null, id, hp, t)


## What lies over the body picture (frame cols.x, sheet row): every kit, and between them the turret. {texture, offset} like a spin layer: the
## size of the body's cell (wider where a kit stands out of it), drawn at the same anchor. {} while a sheet is still being read, or nothing to draw.
static func over(def: String, spec: Dictionary, kits: String, cols: Vector2i, row: int, team: Color, k: int) -> Dictionary:
	if not ready(def, kits, k):
		return {}
	var key := "%s|%s|%d|%d|%d|%d|%s" % [def, kits, cols.x, cols.y, row, k, team.to_html() if cols.y >= 0 else ""]
	if not _overs.has(key):
		if _overs.size() >= OVERS_MAX:
			_overs.clear()
			_same.clear()
		var sig := _sig(def, kits, cols, row, k) + key.get_slice("|", key.get_slice_count("|") - 1)   # most frames of a vehicle share one picture
		if _same.has(sig):
			_overs[key] = _same[sig]
			return _overs[key]
		var o := over_image(def, spec, kits, cols, row, team, k)
		_overs[key] = {}
		if not o.is_empty():
			var im: Image = o.image
			var tex: Texture2D
			if k == 2:
				im.generate_mipmaps()
				tex = ArtCatalog.hd_texture(im, im.get_width() / 2, im.get_height() / 2)
			else:
				tex = ImageTexture.create_from_image(im)
			_overs[key] = {"texture": tex, "offset": o.offset}
		_same[sig] = _overs[key]
	return _overs[key]


## What decides the picture of over(): the columns and places of its parts in these frames.
static func _sig(def: String, kits: String, cols: Vector2i, row: int, k: int) -> String:
	var p := plan(def, kits)
	var out := "%s|%s|%d|%d|" % [def, kits, row, k]
	for g in ["hull", "late"]:
		for part in p[g]:
			out += "%d%s|" % [part.col[cols.x] if cols.x < int(part.nf) else -1, part.off[k - 1][cols.x * 8 + row] if cols.x < int(part.nf) else ""]
	if cols.y >= 0:
		var ring: PackedVector2Array = load("res://presentation/view/turret13.gd").of(def).ring[cols.x]
		out += "t%d%s|" % [cols.y, ring[row] if ring.size() == 8 else ""]
	return out


## The picture of over(), {image, offset}; {} when nothing is seen in this frame.
static func over_image(def: String, spec: Dictionary, kits: String, cols: Vector2i, row: int, team: Color, k: int) -> Dictionary:
	var p := plan(def, kits)
	var laid := []      # [Image, place of its corner from the drawing point, in pixels of density k]
	for g in ["hull", "late"]:
		for part in p[g]:
			_lay(laid, part, cols.x, row, k, Vector2.ZERO)
	if cols.y >= 0:
		var d: Dictionary = load("res://presentation/view/turret13.gd").of(def)
		var ring: PackedVector2Array = d.ring[cols.x]
		var ts: Dictionary = ArtCatalog.manifest().vehicles[d.sheet]
		var im := body_image(ts, cols.y, row, team, k)
		if ring.size() == 8 and im != null:
			laid.append([im, Vector2i((ring[row] * k).round()) - Vector2i(int(ts.pivot[0]), int(ts.pivot[1])) * k])
			for part in p.tur:
				_lay(laid, part, cols.y, row, k, ring[row])
	if laid.is_empty():
		return {}
	var size := Vector2i(int(spec.fw), int(spec.fh)) * k
	var pivot := Vector2i(int(spec.pivot[0]), int(spec.pivot[1])) * k
	var m := 0
	for l in laid:
		var u := Rect2i((l[0] as Image).get_used_rect())
		u.position += (l[1] as Vector2i) + pivot
		m = maxi(m, maxi(maxi(-u.position.x, -u.position.y), maxi(u.end.x - size.x, u.end.y - size.y)))
	m = (m + 7) & ~7
	var out := Image.create(size.x + 2 * m, size.y + 2 * m, false, Image.FORMAT_RGBA8)
	for l in laid:
		out.blend_rect(l[0], Rect2i(Vector2i.ZERO, (l[0] as Image).get_size()), (l[1] as Vector2i) + pivot + Vector2i(m, m))
	if k == 2:
		out.fix_alpha_edges()
	return {"image": out, "offset": -Vector2(pivot + Vector2i(m, m)) / float(k)}


static func _lay(laid: Array, part: Dictionary, fi: int, row: int, k: int, at: Vector2) -> void:
	var c = _cell(part, fi, row, k)
	if c != null:
		laid.append([image(c), Vector2i(((at * k).round() + ((c[1] as Vector2) + (part.off[k - 1] as PackedVector2Array)[fi * 8 + row]) * k).round())])


## One frame of a vehicle's (or turret's) own sheet in the team's colour, at density k; null when there is none.
static func body_image(spec: Dictionary, fi: int, row: int, team: Color, k: int) -> Image:
	if k == 2:
		var hd: Image = ArtCatalog.hd_frame(spec, team, fi, row)
		if hd != null:
			hd.clear_mipmaps()
		return hd
	if bool(spec.get("cut", false)):
		var one: Image = ArtCatalog._cut13().cell_image(spec, ArtCatalog.tint_lut(team), fi, row, 1)
		if one != null:
			return one
	var img := ArtCatalog._sheet(String(spec.file), String(spec.get("mask", "")), team)
	return img.get_region(Rect2i(fi * int(spec.fw), row * int(spec.fh), int(spec.fw), int(spec.fh))) if img != null else null


## A standing vehicle of type def with these kits, body and all: {image, pivot (its drawing point, pixels of density k)}. Reads what it needs at once.
static func whole(def: String, kits: String, row: int, team: Color, k: int, fi := 0, moving := false) -> Dictionary:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(def, {})
	if spec.is_empty():
		return {}
	var was := async
	async = false
	man()
	var cols := columns(def, spec, fi, moving, 0, 1.0, 0.0) if kits != "" else Vector2i(fi, -1)
	var im := body_image(spec, cols.x, row, team, k)
	var sp12 := ArtCatalog.spin12_cols(def, spec, spec.frames)
	if im != null and not sp12.is_empty() and not (sp12.skip_cols as Array).has(cols.x):   # a borer's cutter, over its body and under its branch
		var cut: Texture2D = ArtCatalog.spin_texture(sp12, 0, row, k == 2)
		if cut != null:
			var ci: Image = ((cut as CanvasTexture).diffuse_texture if cut is CanvasTexture else cut).get_image()
			ci.clear_mipmaps()
			ci.convert(Image.FORMAT_RGBA8)
			im.blend_rect(ci, Rect2i(Vector2i.ZERO, ci.get_size()), Vector2i.ZERO)
	var o := over_image(def, spec, kits, cols, row, team, k) if kits != "" and im != null else {}
	async = was
	var pivot := Vector2i(int(spec.pivot[0]), int(spec.pivot[1])) * k
	if o.is_empty():
		return {} if im == null else {"image": im, "pivot": pivot}
	var at := Vector2i(-(o.offset as Vector2) * k) - pivot
	var out := Image.create((o.image as Image).get_width(), (o.image as Image).get_height(), false, Image.FORMAT_RGBA8)
	out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), at)
	out.blend_rect(o.image, Rect2i(Vector2i.ZERO, out.get_size()), Vector2i.ZERO)
	return {"image": out, "pivot": pivot + at}


## For cards: the vehicle def with packages packs {slot: package}, hi-def, cropped to what is painted, facing sheet row row (1 = towards the lower
## right). null when def has no picture, and for the few frames its sheets are being read (ask again with the next). Kept: asking again costs nothing.
static func card(def: String, packs: Dictionary, team: Color, row := 1) -> Texture2D:
	var kits := of_packs(packs)
	var key := "card|%s|%s|%d|%s|%s" % [def, kits, row, team.to_html(), ArtCatalog.hd_on]
	if not _icons.has(key):
		var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(def, {})
		var k := ArtCatalog._density13(spec)
		if async and not (ArtCatalog.sheets_ready(ArtCatalog.unit_files(def)) and (kits == "" or ready(def, kits, k))):
			return null
		var w := whole(def, kits, row, team, k)
		_icons[key] = null if w.is_empty() else ImageTexture.create_from_image((w.image as Image).get_region((w.image as Image).get_used_rect()))
	return _icons[key]


## The 32 px list icon of a unit (its kits on it), a design's packages {slot: package}, or a kits string. Without kits: the plain icon.
static func icon(def: String, what: Variant = "") -> Texture2D:
	var kits: String = what if what is String else (of(what) if (what as Dictionary).has("def") else of_packs(what))
	if kits == "":
		return ArtCatalog.icon(def)
	var key := "icon|%s|%s" % [def, kits]
	if not _icons.has(key):
		if async and not ready(def, kits, 1):   # the plain icon until the kits are read: the card asks again with every refresh
			return ArtCatalog.icon(def)
		var p := plan(def, kits) if man(true) != null else {}
		var w := {} if (p.hull as Array).is_empty() and (p.late as Array).is_empty() and (p.tur as Array).is_empty() else whole(def, kits, 0, Color.WHITE, 1)
		_icons[key] = ArtCatalog.icon(def) if w.is_empty() else ArtCatalog._fit_icon(w.image)
	return _icons[key]
