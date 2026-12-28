extends "res://tests/test_base.gd"
## B-082 / B-091: ArtCatalog.hd_sprite built each hi-def frame on its first draw on the main thread with a get_pixel / set_pixel team tint
## (mean 7 ms in play, 100 ms frames when ten vehicles first turn on a bunker floor). The build now tints the byte arrays from a table and fixes
## alpha edges on the used part only, and the rows a drawn unit turns to are built ahead on worker threads. The pictures must not change:
## every frame is compared byte for byte (pixels, mipmaps, format) with G12's build, kept below as the reference.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const DEFS := ["a_mb_leviathan", "a_mb_atlas", "a_timber_harwarder", "m_goliath"]
const COLS := [Color(0.5, 0.7, 0.9), Color(0.85, 0.18, 0.15), Color(0.95, 0.8, 0.1), Color(0.123, 0.987, 0.5)]


## The catalog script; HD_BUILD_CATALOG names another copy (the fail-first run on the G12 one in a scratch folder).
func _ac():
	var p := OS.get_environment("HD_BUILD_CATALOG")
	return load(p) if p != "" else ArtCatalog


## G12's build (art_catalog.gd at f09a8a6a, hd_sprite before B-082) up to the image it made the texture from. Test-only reference.
func _old_frame(ac, spec: Dictionary, col: Color, frame: int, row: int) -> Image:
	var h = spec.get("hd")
	var k := 2
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var img: Image = ac._image(String(h.file))
	var nrows := int(spec.get("facings", 8))
	if img != null and img.get_height() >= fh * k * nrows and img.get_width() >= (frame + 1) * fw * k:
		var r := Rect2i(frame * fw * k, row * fh * k, fw * k, fh * k)
		var fr := img.get_region(r)
		var m: Image = ac._image(String(h.get("mask", ""))) if String(h.get("mask", "")) != "" else null
		if m != null and m.get_size() == img.get_size():
			_old_tint(fr, m.get_region(r), col)
		fr.fix_alpha_edges()
		fr.generate_mipmaps()
		return fr
	return null


func _old_tint(fr: Image, mr: Image, col: Color) -> void:
	for y in fr.get_height():
		for x in fr.get_width():
			if mr.get_pixel(x, y).a > 0.0:
				var b := fr.get_pixel(x, y)
				var kk := 0.45 + b.r * 0.9
				fr.set_pixel(x, y, Color(col.r * kk, col.g * kk, col.b * kk, b.a).clamp())


func _has(ac, fn: String) -> bool:
	for m in ac.get_script_method_list():
		if String(m.name) == fn:
			return true
	return false


func _same(a: Image, b: Image) -> bool:
	if a == null or b == null:
		return a == b
	return a.get_format() == b.get_format() and a.get_size() == b.get_size() and a.get_mipmap_count() == b.get_mipmap_count() \
			and a.get_data() == b.get_data()


## Hi-def unit specs: the four named defs and every 12th other one (by group and name), eight facings.
func _specs(ac) -> Array:
	ac.load_all()
	var all: Array = []
	var named: Array = []
	var groups: Array = ac._man.keys()
	groups.sort()
	for g in groups:
		var grp = ac._man[g]
		if not (grp is Dictionary):
			continue
		var defs: Array = (grp as Dictionary).keys()
		defs.sort()
		for def in defs:
			var sp = grp[def]
			if sp is Dictionary and sp.get("hd") is Dictionary and int(sp.hd.get("k", 0)) == 2 and String(sp.hd.get("file", "")) != "" \
					and int(sp.get("facings", 8)) == 8:
				if String(def) in DEFS and g == "vehicles":
					named.append([String(def), sp])
				else:
					all.append([String(def), sp])
	var out: Array = named
	for i in range(0, all.size(), 12):
		out.append(all[i])
	return out


func test_a_hi_def_frames_are_g12_s_byte_for_byte() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_frame") and _has(ac, "hd_frame_image"), "the catalog builds frames with hd_frame / hd_frame_image"):
		return
	var specs := _specs(ac)
	check(specs.size() >= 16, "at least 16 hi-def defs sampled (%d)" % specs.size())
	var n := 0
	var bad := 0
	for si in specs.size():
		var sp: Dictionary = specs[si][1]
		var nf := (sp.frames as Array).size()
		for ci in COLS.size():
			var col: Color = COLS[ci]
			var rows: Array = [0, 1, 2, 3, 4, 5, 6, 7] if ci == si % COLS.size() else [(si + ci) % 8]
			for fi in ([0, nf / 2, nf - 1] if ci == si % COLS.size() else [(si * 3 + ci) % nf]):
				for row in rows:
					n += 1
					if not _same(ac.hd_frame(sp, col, fi, row), _old_frame(ac, sp, col, fi, row)):
						bad += 1
						check(false, "%s %s frame %d row %d: same bytes as G12's build" % [specs[si][0], col.to_html(), fi, row])
	print("    hd frames compared with G12's build: %d, differ %d" % [n, bad])
	check(n >= 300 and bad == 0, "%d frames compared, %d differ" % [n, bad])


## Every base red and alpha byte, a random green and blue, a fully set mask with clear holes and a clear border (fix_alpha_edges' crop), for
## four colours: the table tint is the per-texel loop.
func test_b_the_tint_table_covers_every_red_and_alpha_byte() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_frame_image"), "the catalog has hd_frame_image"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 13082
	var d := PackedByteArray()
	var md := PackedByteArray()
	d.resize(264 * 264 * 4)
	md.resize(264 * 264 * 4)
	for y in 256:
		for x in 256:
			var i := ((y + 4) * 264 + x + 4) * 4
			d[i] = x
			d[i + 1] = rng.randi_range(0, 255)
			d[i + 2] = rng.randi_range(0, 255)
			d[i + 3] = y
			md[i + 3] = 0 if (x * 7 + y * 3) % 11 == 0 else rng.randi_range(1, 255)
	var img := Image.create_from_data(264, 264, false, Image.FORMAT_RGBA8, d)
	var m := Image.create_from_data(264, 264, false, Image.FORMAT_RGBA8, md)
	for col in COLS:
		var r := Rect2i(2, 2, 262, 262)
		var old := img.get_region(r)
		_old_tint(old, m.get_region(r), col)
		old.fix_alpha_edges()
		old.generate_mipmaps()
		check(_same(ac.hd_frame_image(img, m, r, col, ac.hd_tint_lut(col)), old), "%s: every red / alpha byte tinted as G12" % col.to_html())


## One build, sheets already loaded (their first load is not the build): a generous budget, measured here.
func test_c_one_build_stays_under_its_time_budget() -> void:
	var ac = _ac()
	var specs := _specs(ac)
	var times: Array = []
	var was = ac.hd_ahead_on if _has(ac, "hd_pump") else null
	if was != null:
		ac.hd_ahead_on = false
	var col := Color(0.31, 0.62, 0.27)
	for e in specs:
		var sp: Dictionary = e[1]
		if bool(sp.get("cut", false)):   # slice 7: read from its .cut file, not from the sheet: that file open and its index read stand for the sheet
			var cut = load("res://presentation/art/cut13.gd")
			cut._open(String(cut.index(String(sp.file).get_file().get_basename()).path))
		else:
			ac._image(String(sp.hd.file))
			ac._image(String(sp.hd.get("mask", "")))
		var nf := (sp.frames as Array).size()
		for fi in [0, nf - 1]:
			for row in [1, 6]:
				var key := "%s|%s|%d|%d" % [String(sp.hd.file), col.to_html(), fi, row]
				ac._hdf.erase(key)
				var t := Time.get_ticks_usec()
				var s: Dictionary = ac.hd_sprite(sp, col, fi, row)
				times.append(Time.get_ticks_usec() - t)
				check(not s.is_empty(), "%s frame %d row %d has a picture" % [e[0], fi, row])
				ac._hdf.erase(key)
	if was != null:
		ac.hd_ahead_on = was
	times.sort()
	var sum := 0
	for t in times:
		sum += t
	var mean := sum / 1000.0 / maxi(1, times.size())
	var med: float = times[times.size() / 2] / 1000.0
	print("    one hi-def build (%d): mean %.2f ms, median %.2f ms, worst %.2f ms" % [times.size(), mean, med, times[-1] / 1000.0])
	check(mean < 2.0, "mean build %.2f ms < 2 ms" % mean)
	check(med < 1.5, "median build %.2f ms < 1.5 ms" % med)
	check(times[-1] / 1000.0 < 40.0, "worst build %.2f ms < 40 ms" % (times[-1] / 1000.0))


## The rows a drawn frame turns to are built ahead: the queue and the running builds stay bounded, a frame drawn while queued or running is
## built at once (never blank), and a landed frame is the synchronous build's picture.
func test_d_build_ahead_is_bounded_and_lands_the_same_frame() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_pump"), "the catalog builds rows ahead (hd_ahead_on, hd_pump)"):
		return
	var specs := _specs(ac)
	var col := Color(0.66, 0.21, 0.83)
	ac.hd_flush()
	var most_q := 0
	var most_r := 0
	for e in specs:
		var sp: Dictionary = e[1]
		for fi in (sp.frames as Array).size():
			ac._hd_pumped = -1   # a new process frame each draw
			check(not ac.hd_sprite(sp, col, fi, 0).is_empty(), "%s frame %d row 0 drawn" % [e[0], fi])
			most_q = maxi(most_q, ac._hd_queue.size())
			most_r = maxi(most_r, ac._hd_jobs.size())
	print("    build ahead: queue at most %d (cap %d), running at most %d (cap %d)" % [most_q, ac.HD_QUEUE, most_r, ac.HD_RUNNING])
	check(most_q <= ac.HD_QUEUE and most_q > 0, "queue bounded: %d <= %d" % [most_q, ac.HD_QUEUE])
	check(most_r <= ac.HD_RUNNING and most_r > 0, "running bounded: %d <= %d" % [most_r, ac.HD_RUNNING])
	# a frame whose build is running is drawn at once (synchronous, as before). The builds of the loop land first: a draw pumps before it
	# queues, so its neighbours start with the next frame's pump. Until slice 7 the check passed only while four older builds happened to run.
	var sp0: Dictionary = specs[0][1]
	ac._hd_queue.clear()
	ac._hd_queued.clear()
	ac.hd_flush()
	ac._hd_pumped = -1
	var before: int = ac.hd_ahead_built
	ac.hd_sprite(sp0, col, 0, 7)   # queues rows 6, 1, 5 of frame 0 (0 is built)
	var started: Array = []
	for i in 4:                    # four frames: a pump starts builds for one millisecond, at least one
		ac._hd_pumped = -1
		ac.hd_pump()
		for r in [6, 1, 5]:
			if ac._hd_jobs.has("%s|%s|%d|%d" % [String(sp0.hd.file), col.to_html(), 0, r]):
				started.append(r)
		if not started.is_empty():
			break
	check(not started.is_empty(), "a neighbour row's build started")
	if not started.is_empty():
		var s: Dictionary = ac.hd_sprite(sp0, col, 0, started[0])
		check(not s.is_empty() and s.texture is Texture2D, "a row drawn while its build runs is drawn at once")
	ac._hd_pumped = -1
	ac.hd_pump()   # the rest of the queue starts
	var pending: Array = ac._hd_jobs.keys()   # running now; each lands in the cache unless it was drawn (built) meanwhile
	var drawn_key := "%s|%s|%d|%d" % [String(sp0.hd.file), col.to_html(), 0, started[0]] if not started.is_empty() else ""
	pending.erase(drawn_key)
	ac.hd_flush()
	ac._hd_pumped = -1
	ac.hd_pump()
	ac.hd_flush()
	check(ac._hd_jobs.is_empty(), "no build left running")
	check(not pending.is_empty(), "builds were running to land")
	var landed_n := 0
	for k in pending:
		if ac._hdf.get(k) is CanvasTexture:
			landed_n += 1
	check(landed_n == pending.size(), "every running build landed as a texture in the cache (%d of %d)" % [landed_n, pending.size()])
	check(ac.hd_ahead_built - before >= pending.size(), "the landing counter rose by the builds that landed (%d >= %d)" % [ac.hd_ahead_built - before, pending.size()])
	# what a worker makes is the synchronous build's image, and its texture is set up the same way
	var out := {"img": null}
	var h: Dictionary = sp0.hd
	var fw := int(sp0.fw)
	var fh := int(sp0.fh)
	var rr := Rect2i(0, 3 * fh * 2, fw * 2, fh * 2)
	var m: Image = ac._image(String(h.mask)) if String(h.get("mask", "")) != "" else null
	var id := WorkerThreadPool.add_task(ac._hd_work.bind(ac._image(String(h.file)), m, rr, col, ac.hd_tint_lut(col), out))
	WorkerThreadPool.wait_for_task_completion(id)
	check(_same(out.img, _old_frame(ac, sp0, col, 0, 3)), "a worker's frame is G12's bytes")
	var landed = ac._hdf.get("%s|%s|%d|%d" % [String(h.file), col.to_html(), 0, 6])
	if check(landed is CanvasTexture, "row 6 landed as a CanvasTexture"):
		check(landed.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "landed frame: linear filtering with mipmaps")
		check(landed.get_size() == Vector2(fw, fh), "landed frame reports the cell size")


## Starts build-ahead jobs by drawing frames of the specs until some run; returns their task ids.
func _start_jobs(ac, col: Color) -> Array:
	var ids: Array = []
	for e in _specs(ac):
		var sp: Dictionary = e[1]
		ac._hd_pumped = -1
		ac.hd_sprite(sp, col, 0, 0)
		ac._hd_pumped = -1
		ac.hd_pump()
		for k in ac._hd_jobs.keys():
			ids.append(int(ac._hd_jobs[k].id))
		if not ids.is_empty():
			return ids
	return ids


## B-101: hd_flush leaves nothing running, and every task it waited for is finished (the pool never holds one the catalog forgot).
func test_e_flush_leaves_nothing_running_and_every_task_waited() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_clear"), "the catalog can drop its build ahead (hd_clear)"):
		return
	ac.hd_clear()
	var ids := _start_jobs(ac, Color(0.12, 0.44, 0.71))
	check(not ids.is_empty(), "builds are running before the flush (%d)" % ids.size())
	var before: int = ac.hd_ahead_built
	ac.hd_flush()
	check(ac._hd_jobs.is_empty(), "nothing running after the flush")
	# a task id the pool has waited for is gone (asking it again is an engine error), so the count is the check: each task landed once
	check(ac.hd_ahead_built - before == ids.size(), "every task was waited and landed once (%d landed of %d)" % [ac.hd_ahead_built - before, ids.size()])
	ac.hd_flush()
	check(ac.hd_ahead_built - before == ids.size(), "a second flush waits for nothing more")
	ac.hd_clear()


## B-101: clearing the cache drops the build ahead with it: no drawn key, no queued or running build, nothing stale lands, and the next draw
## queues its neighbours again. A bare _hdf.clear() (as test_hd12 / test_motion12 do) is also followed by a fresh queue on the redraw.
func test_f_cache_clear_drops_stale_builds_and_redraw_builds_ahead_again() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_clear"), "the catalog can drop its build ahead (hd_clear)"):
		return
	ac.hd_clear()
	var col := Color(0.71, 0.33, 0.12)
	var ids := _start_jobs(ac, col)
	if not check(not ids.is_empty(), "builds are running before the clear"):
		return
	var running: Array = ac._hd_jobs.keys()
	var built: int = ac.hd_ahead_built
	ac.hd_clear()
	check(ac._hd_drawn.is_empty(), "no drawn key after the clear")
	check(ac._hd_jobs.is_empty() and ac._hd_queue.is_empty() and ac._hd_queued.is_empty(), "no queued or running build after the clear")
	ac.hd_pump()
	ac.hd_flush()
	check(ac.hd_ahead_built == built, "no stale build landed after the clear")
	for k in running:
		check(not ac._hdf.has(k), "%s not in the cleared cache" % k)
	var sp: Dictionary = _specs(ac)[0][1]
	ac._hd_pumped = -1
	ac.hd_sprite(sp, col, 0, 0)
	check(ac._hd_queue.size() + ac._hd_jobs.size() > 0, "a redraw after the clear queues build ahead again (queue %d)" % ac._hd_queue.size())
	ac.hd_clear()
	# a bare clear of the cache only (the other tests' way): the same frame drawn again queues its neighbours again
	ac._hd_pumped = -1
	ac.hd_sprite(sp, col, 0, 0)
	ac._hd_queue.clear()
	ac._hd_queued.clear()
	ac._hdf.clear()
	ac._hd_pumped = -1
	ac.hd_sprite(sp, col, 0, 0)
	check(ac._hd_queue.size() + ac._hd_jobs.size() > 0, "a redraw after a bare _hdf.clear() queues build ahead again")
	ac.hd_flush()
	ac.hd_clear()


## B-101: the drawn set is bounded (HD_DRAWN keys): drawing more distinct keys than the cap never grows it past the cap.
func test_g_drawn_keys_stay_bounded() -> void:
	var ac = _ac()
	if not check(_has(ac, "hd_clear") and "HD_DRAWN" in ac.get_script_constant_map(), "the drawn set has a cap (HD_DRAWN)"):
		return
	ac.hd_clear()
	var sp: Dictionary = _specs(ac)[0][1]
	var cap: int = ac.HD_DRAWN
	var most := 0
	for i in cap + 300:
		ac._hd_pumped = Engine.get_process_frames()   # no pumping: only the drawn set is under test
		ac._hd_ahead("t_hd13_bound|%d" % i, sp, Color(0.2, 0.2, 0.2), 0, 0)
		most = maxi(most, ac._hd_drawn.size())
	check(most <= cap, "drawn set at most %d (cap %d)" % [most, cap])
	check(ac._hd_queue.size() <= ac.HD_QUEUE, "queue still bounded (%d)" % ac._hd_queue.size())
	ac.hd_clear()


# ---------------------------------------------------------------- B-095: sheet and mask loads off the frame
## Files (sheet, mask) of the first few hi-def specs that no earlier test or the surface art loaded yet; they are dropped from the cache first.
func _pf_files(ac, n: int) -> Array:
	var out: Array = []
	for e in _specs(ac):
		var h: Dictionary = e[1].hd
		for rel in [String(h.file), String(h.get("mask", ""))]:
			if rel != "" and not out.has(rel):
				out.append(rel)
		if out.size() >= n:
			break
	return out.slice(0, n)


func _pf_drop(ac, rels: Array) -> void:
	for rel in rels:
		ac._imgs.erase(rel)


## B-095: a requested sheet lands in the cache with the bytes a synchronous load makes, and a later _image needs no synchronous decode.
func test_h_prefetched_sheets_land_and_need_no_synchronous_load() -> void:
	var ac = _ac()
	if not check(_has(ac, "prefetch_sheets"), "the catalog can prefetch sheets (prefetch_sheets)"):
		return
	ac.hd_clear()
	var rels := _pf_files(ac, 4)
	_pf_drop(ac, rels)
	var ref: Array = []
	for rel in rels:
		ref.append(ac.decode(rel, ac._k8.get(rel) if not ac.anim8_off else null))
	ac.prefetch_sheets(rels)
	check(ac._pf_jobs.size() == rels.size(), "every file is requested (%d of %d)" % [ac._pf_jobs.size(), rels.size()])
	for rel in rels:
		check(not ac._imgs.has(rel), "%s is not on the main thread's cache yet" % rel.get_file())
	ac.hd_flush()
	check(ac._pf_jobs.is_empty(), "nothing still running after the flush")
	var decodes: int = ac.main_decodes
	for i in rels.size():
		var img: Image = ac._image(rels[i])
		check(_same(img, ref[i]), "%s: the prefetched image is the synchronous decode, byte for byte" % rels[i].get_file())
	check(ac.main_decodes == decodes, "no synchronous decode was needed (%d more)" % (ac.main_decodes - decodes))
	_pf_drop(ac, rels)


## B-095: a draw before the request lands still gets the right bytes: a frame drawn while the sheets are in flight equals the one drawn with the
## sheets loaded the old way.
func test_i_a_draw_before_the_land_draws_the_same_bytes() -> void:
	var ac = _ac()
	if not check(_has(ac, "prefetch_sheets"), "the catalog can prefetch sheets (prefetch_sheets)"):
		return
	ac.hd_clear()
	var col := Color(0.31, 0.62, 0.2)
	var sp: Dictionary = _specs(ac)[0][1]
	var h: Dictionary = sp.hd
	var rels := [String(h.file), String(h.get("mask", ""))]
	_pf_drop(ac, rels)
	var want: Image = _old_frame(ac, sp, col, 0, 3)
	_pf_drop(ac, rels)
	ac.prefetch_sheets(rels)
	check(ac._pf_jobs.size() > 0, "the sheets are in flight")
	var fr: Image = ac.hd_frame(sp, col, 0, 3)   # drawn straight away: needs the sheet before any pump
	check(fr != null and _same(fr, want), "the frame drawn before the land is the old build's, byte for byte")
	ac.hd_flush()
	check(ac._pf_jobs.is_empty(), "no request left after the draw and the flush")
	ac.hd_clear()
	_pf_drop(ac, rels)


## B-095: every request is waited exactly once, whoever gets there first (a draw, the pump, flush, clear); none stays on the pool.
func test_j_every_request_is_waited_once_and_flush_and_clear_leave_nothing() -> void:
	var ac = _ac()
	if not check(_has(ac, "prefetch_sheets"), "the catalog can prefetch sheets (prefetch_sheets)"):
		return
	ac.hd_clear()
	var rels := _pf_files(ac, 8)
	_pf_drop(ac, rels)
	var req0: int = ac.pf_requested
	var land0: int = ac.pf_landed
	ac.prefetch_sheets(rels)
	check(ac.pf_requested - req0 == rels.size(), "each file is one request (%d)" % (ac.pf_requested - req0))
	var ids: Array = []
	for rel in ac._pf_jobs:
		ids.append(int(ac._pf_jobs[rel].id))
	ac._image(rels[0])                  # a draw takes the first
	check(not ac._pf_jobs.has(rels[0]), "the draw waited its request")
	ac.hd_pump()                        # the pump may take finished ones
	ac.hd_flush()                       # flush takes the rest
	check(ac._pf_jobs.is_empty(), "flush leaves nothing running")
	check(ac.pf_landed - land0 == rels.size(), "each request landed exactly once (%d of %d)" % [ac.pf_landed - land0, rels.size()])
	check(ac._pf_jobs.is_empty() and rels.all(func(r): return ac._imgs.has(r)), "all files are in the cache")
	ac.hd_flush()
	check(ac.pf_landed - land0 == rels.size(), "a second flush waits for nothing more")
	# clear: the running requests are waited and dropped, none lands
	_pf_drop(ac, rels)
	land0 = ac.pf_landed
	ac.prefetch_sheets(rels)
	ac.hd_clear()
	check(ac._pf_jobs.is_empty(), "clear leaves nothing running")
	check(ac.pf_landed == land0, "no request landed after the clear")
	_pf_drop(ac, rels)


## B-095: the request list is bounded (PF_MAX); files past it are not requested and load synchronously when drawn.
func test_k_the_request_list_is_bounded() -> void:
	var ac = _ac()
	if not check(_has(ac, "prefetch_sheets") and "PF_MAX" in ac.get_script_constant_map(), "the request list has a cap (PF_MAX)"):
		return
	ac.hd_clear()
	var fake: Array = []
	for i in int(ac.PF_MAX) + 40:
		fake.append("t_hd13_missing_%d.png" % i)   # no such files: the decode returns null, the bookkeeping is what is under test
	ac.prefetch_sheets(fake)
	check(ac._pf_jobs.size() <= ac.PF_MAX, "at most %d outstanding (%d)" % [ac.PF_MAX, ac._pf_jobs.size()])
	ac.prefetch_sheets(fake)
	check(ac._pf_jobs.size() <= ac.PF_MAX, "asking again does not grow it (%d)" % ac._pf_jobs.size())
	ac.hd_clear()
	check(ac._pf_jobs.is_empty(), "clear empties it")
	for rel in fake:
		ac._imgs.erase(rel)
