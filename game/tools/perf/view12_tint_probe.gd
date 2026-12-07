extends SceneTree
## G12 close-out (view12): main-thread cost of the first load of a large hi-def unit for three team colours.
##   godot --headless --path . -s tools/perf/view12_tint_probe.gd -- --mode=px|bytes|line|async|game [--def=a_mb_leviathan]
## (game: view12e, normal sheets on worker threads too, see _game_frame)
## Run each mode in its own process (every mode starts with nothing decoded).
##   px    : the build before view12, step by step: decode, layout, pack + the old per-pixel tint (BatchArt._tint_px),
##           atlas add + mipmaps (hd_flush). Prints one line per colour.
##   bytes : the same steps with the byte-table tint (ArtCatalog.tint_bytes), to show the tint step alone.
##   line  : the real code with the build in line (hd_async off): cache_unit + hd_flush per colour.
##   async : the real code as a windowed game runs it (hd_async on): cache_unit per colour (the unit gets its normal
##           sheet at once), then hd_flush once per frame until the three hi-def builds are in; prints the longest
##           single main-thread step and the wall time until the hi-def sheets are drawn.
## Lines: VIEW12_TINT mode=.. def=.. col=N decode_ms=.. layout_ms=.. pack_tint_ms=.. atlas_ms=.. total_ms=..
##        VIEW12_TINT_ASYNC def=.. cache_ms=[..] flush_max_ms=.. flush_sum_ms=.. frames=.. wall_ms=.. built=N
## Headless: texture upload to the GPU is not in these numbers (mipmap generation is).

const BatchArt = preload("res://presentation/view/batch_art.gd")
const COLS := [Color(0.25, 0.45, 0.95), Color(0.9, 0.22, 0.2), Color(0.25, 0.8, 0.3)]
var _mode := "line"
var _def := "a_mb_leviathan"
var _ba
var _f := 0
var _t0 := 0
var _flush_max := 0.0
var _flush_sum := 0.0
var _cache_ms: Array = []
var _load_ms := 0.0
var _content_ms := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--mode="):
			_mode = s.substr(7)
		elif s.begins_with("--def="):
			_def = s.substr(6)
	_ba = BatchArt.new()
	_ba.hd = true
	_ba.hd_async = _mode == "async" or _mode == "game"
	_ba.norm_async = _mode == "game"
	if _mode == "px" or _mode == "bytes":
		_steps()
		quit(0)
	elif _mode == "line":
		for i in COLS.size():
			var t := Time.get_ticks_usec()
			var c: Array = _ba.cache_unit(_ent(i), COLS[i], "t%d" % i)
			_ba.hd_flush()
			print("VIEW12_TINT mode=line def=%s col=%d total_ms=%.1f hd=%d" % [_def, i, (Time.get_ticks_usec() - t) / 1000.0, int(c[44])])
		quit(0)
	else:
		# view12f: the art list is read once before any unit (match_view does this at match start); timed apart
		var tl := Time.get_ticks_usec()
		ArtCatalog.load_all()
		_load_ms = (Time.get_ticks_usec() - tl) / 1000.0
		tl = Time.get_ticks_usec()
		Content.load_all()   # the unit list, read at boot in the game
		_content_ms = (Time.get_ticks_usec() - tl) / 1000.0
		_t0 = Time.get_ticks_usec()
		for i in COLS.size():
			var t := Time.get_ticks_usec()
			_ba.cache_unit(_ent(i), COLS[i], "t%d" % i)
			_cache_ms.append(snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1))


func _process(_d: float) -> bool:
	if _mode == "game":
		return _game_frame()
	if _mode != "async":
		return false
	_f += 1
	var t := Time.get_ticks_usec()
	_ba.hd_flush()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	_flush_max = maxf(_flush_max, ms)
	_flush_sum += ms
	if int(_ba.hd_built) >= COLS.size() or _f > 20000:
		var hd_ok := 0
		for i in COLS.size():   # the unit re-caches on its hi-def sheet (what the next draw does)
			var t2 := Time.get_ticks_usec()
			var c: Array = _ba.cache_unit(_ent(i), COLS[i], "t%d" % i)
			_flush_max = maxf(_flush_max, (Time.get_ticks_usec() - t2) / 1000.0)
			hd_ok += 1 if int(c[44]) > 1 else 0
		print("VIEW12_TINT_ASYNC def=%s cache_ms=%s flush_max_ms=%.1f flush_sum_ms=%.1f frames=%d wall_ms=%.0f built=%d hd_cached=%d art_list_ms=%.1f" % [_def,
			str(_cache_ms), _flush_max, _flush_sum, _f, (Time.get_ticks_usec() - _t0) / 1000.0, int(_ba.hd_built), hd_ok, _load_ms])
		quit(0)
	return false


## view12e, --mode=game: the code as a windowed game now runs it (normal and hi-def sheets on worker threads). Every
## frame the unit is cached in each colour (what the entity layer does for a stand-in) and flush_frame runs; prints the
## longest single main-thread call (cache or flush), the frames and ms until each colour has its normal sheet and its
## hi-def sheet, and how many frames drew the stand-in.
##   VIEW12_TINT_GAME def=.. cache_ms=[first calls] step_max_ms=.. flush_sum_ms=.. normal_ms=[..] hd_ms=[..] frames=.. standin_frames=..
var _nm_at: Array = [-1.0, -1.0, -1.0]
var _hd_at: Array = [-1.0, -1.0, -1.0]
var _stand := 0
func _game_frame() -> bool:
	_f += 1
	var all := true
	for i in COLS.size():
		var t := Time.get_ticks_usec()
		var c: Array = _ba.cache_unit(_ent(i), COLS[i], "t%d" % i)
		_flush_max = maxf(_flush_max, (Time.get_ticks_usec() - t) / 1000.0)
		var now := (Time.get_ticks_usec() - _t0) / 1000.0
		if int(c[16]) == BatchArt.PENDING:
			_stand += 1
		elif float(_nm_at[i]) < 0.0:
			_nm_at[i] = snappedf(now, 1.0)
		if int(c[44]) > 1 and float(_hd_at[i]) < 0.0:
			_hd_at[i] = snappedf(now, 1.0)
		all = all and float(_hd_at[i]) >= 0.0
	var t2 := Time.get_ticks_usec()
	_ba.flush_frame()
	var ms := (Time.get_ticks_usec() - t2) / 1000.0
	_flush_max = maxf(_flush_max, ms)
	_flush_sum += ms
	if all or _f > 20000:
		print("VIEW12_TINT_GAME def=%s cache_ms=%s step_max_ms=%.1f flush_sum_ms=%.1f normal_ms=%s hd_ms=%s frames=%d standin_frames=%d wall_ms=%.0f art_list_ms=%.1f unit_list_ms=%.1f" % [
			_def, str(_cache_ms), _flush_max, _flush_sum, str(_nm_at), str(_hd_at), _f, _stand, (Time.get_ticks_usec() - _t0) / 1000.0, _load_ms, _content_ms])
		quit(0)
	return false


func _ent(i: int) -> Dictionary:
	return {"id": 100 + i, "kind": "unit", "def": _def, "owner": i, "pos": Vector2.ZERO}


## px / bytes: the hi-def build of _cache_hd split into its steps.
func _steps() -> void:
	var hs: Dictionary = BatchArt.hd_spec(_ba._unit_spec(_def))
	if hs.is_empty():
		print("VIEW12_TINT mode=%s def=%s no hi-def sheet" % [_mode, _def])
		return
	for i in COLS.size():
		var key := "hd|" + String(hs.file) + "|t%d" % i
		var t0 := Time.get_ticks_usec()
		var raw: Image = BatchArt.hd_raw(hs, false)
		var m: Image = BatchArt.hd_raw(hs, true)
		var t1 := Time.get_ticks_usec()
		var lay: Dictionary = BatchArt.layout_of(String(hs.file), raw, hs, BatchArt.HD_GAP, 0)
		var t2 := Time.get_ticks_usec()
		var imgs: Array = _split(raw, m, COLS[i], hs, lay, BatchArt.HD_GAP)
		var t3 := Time.get_ticks_usec()
		_ba.hd_atlas.add(key, imgs[0])
		for si in range(1, imgs.size()):
			_ba.hd_atlas.add(key + "|s%d" % si, imgs[si])
		_ba.hd_flush()
		var t4 := Time.get_ticks_usec()
		print("VIEW12_TINT mode=%s def=%s col=%d decode_ms=%.1f layout_ms=%.1f pack_tint_ms=%.1f atlas_ms=%.1f total_ms=%.1f px=%d" % [_mode, _def, i,
			(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t4 - t0) / 1000.0, _pixels(imgs)])


## BatchArt.split_with with the tint chosen by mode (px: the old per-pixel loop).
func _split(raw: Image, m: Image, col: Color, s: Dictionary, lay: Dictionary, gap: int) -> Array:
	if _mode == "bytes":
		return BatchArt.split_with(raw, m, ArtCatalog.tint_lut(col), s, lay, gap)
	var fw := int(s.fw)
	var fh := int(s.fh)
	var b := int(lay.b)
	var ih := int(lay.get("h", fh * 8))
	var imgs: Array = []
	var mis: Array = []
	for w in lay.ws:
		var iw := maxi(1, int(w))
		iw += iw & 1
		imgs.append(Image.create(iw, ih, false, raw.get_format()))
		mis.append(Image.create(iw, ih, false, m.get_format()) if m != null else null)
	if b > 0:
		(imgs[0] as Image).blit_rect(raw, Rect2i(0, 0, b * fw, fh * 8), Vector2i(gap, gap))
		if m != null:
			(mis[0] as Image).blit_rect(m, Rect2i(0, 0, b * fw, fh * 8), Vector2i(gap, gap))
	var at: Dictionary = lay.at
	for key in at:
		var a: Array = at[key]
		var sr := Rect2i((int(key) / 8) * fw + int(a[2]), (int(key) % 8) * fh + int(a[3]), int(a[4]), int(a[5]))
		(imgs[int(a[6])] as Image).blit_rect(raw, sr, Vector2i(int(a[0]), int(a[1])))
		if m != null:
			(mis[int(a[6])] as Image).blit_rect(m, sr, Vector2i(int(a[0]), int(a[1])))
	for i in imgs.size():
		BatchArt._tint_px(imgs[i], mis[i], col)
		(imgs[i] as Image).fix_alpha_edges()
	return imgs


func _pixels(imgs: Array) -> int:
	var n := 0
	for im in imgs:
		n += (im as Image).get_width() * (im as Image).get_height()
	return n
