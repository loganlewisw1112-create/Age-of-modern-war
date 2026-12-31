extends RefCounted
## Entity -> atlas-region resolver for the batched entity layer (owner: R4-render, G3b).
## Picks exactly the frame ArtCatalog.entity_sprite would (fire / walk_a+walk_b / move, facing
## row), but returns a region of the team-tinted SHEET inside a BatchAtlas page, so thousands of
## units draw from one texture. Missing art falls back to ViewUtil.fallback_sprite (same as the
## old Sprite2D path). Results are written to out_page / out_src / out_off (no allocations).
## No class_name: preload it.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const BatchAtlas = preload("res://presentation/view/batch_atlas.gd")
const G3View = preload("res://presentation/view/g3_view.gd")
const G5Art = preload("res://presentation/art/g5_art.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")   # G13 slice 8: very large sheets, read frame by frame
const Turret13 = preload("res://presentation/view/turret13.gd")

var atlas = BatchAtlas.new()
var cut = Cut13.new()
var out_page := -1
var out_src := Rect2()
var out_off := Vector2.ZERO
var out_flip := false            # G6.1: frame_src picked a mirrored row (draw with a negative width)
var out_doff := Vector2.ZERO     # G6.1 (ANIMC61): frame_src draw offset from the ground point (signed-size draw)
var out_dsz := Vector2.ZERO      # G6.1 (ANIMC61): frame_src draw size (negative x = mirrored)
const MIRROR_IOU := 0.7          # G6.1 (ANIMC61): vehicle sheets mirror rows 2/6/7 only when this left/right symmetric

const R5 := [0, 1, 0, 2, 3, 4, 3, 2]          # G6.1: sheet facing row -> block B row (rows 0,1,3,4,5 stored)
const RFLIP := [false, false, true, false, false, false, true, true]  # row r = mirror of row (2 - r) mod 8
const R5_ROWS := [0, 1, 3, 4, 5]
const NO_BLK := 1 << 30

var _uspec: Dictionary = {}   # def -> spec Dictionary ({} = no sheet art)
var _ec: Dictionary = {}      # entity id -> Array cache, see _cache_unit / resolve_static (read by entity_layer)
var _tex_keys: Dictionary = {} # texture rid id -> atlas key (fallbacks, decor)
var _shc: Dictionary = {}      # G5 (VIEW5-2): plain sub-sheets (wake / sink) file -> [page, origin, fw, fh, -pivot, cols, rows]


func forget(id: int) -> void:
	_ec.erase(id)


# ---------------------------------------------------------------- G12 slice 12 (HD12): hi-def unit sheets
## A unit entry with "hd": {"k": 2, "file", "mask"} has a sheet rendered at twice the pixel density. With hi-def on
## (default; ART_HD=0 in the environment turns it off) cache_unit packs that sheet instead, into a separate atlas whose
## pages are drawn with linear filtering and mipmaps. Every number the rest of the view sees (c[3], c[34], the tb / sz /
## off tables, out_src, out_off, out_dsz) stays in NORMAL sheet pixels: an HD page index is HD_BASE + page and its
## source rects are multiplied by HD_K at the one place that samples the texture (page_src), so the unit is drawn at
## half the hi-def size at the same ground point. Cells carry an HD_GAP px clear border (mip level 2, zoom 0.5 on a
## half-size sheet, still keeps a 2 px gutter). The hi-def file loads the first time a unit of that type is cached.
const HD_BASE := 1 << 12
## B-333: pages from here on are single pictures of a damaged carrier (hurt_tex), each its own texture, so the packed pages other units use never change.
const HURT_BASE := 1 << 14
const FFV = preload("res://presentation/view/full_floor_view13.gd")
var hurt_defs: Dictionary = {}   # def -> true: the drawn defs whose manifest entry has a damage layer
var hurt_tex: Array = []
var _hurt_page: Dictionary = {}
const HD_K := 2
const HD_GAP := 8
var hd := hd_default()
var hd_atlas = BatchAtlas.new()
var hd_tex: Array = []          # hd page index -> CanvasTexture (linear, mipmaps) once flushed


## Hi-def on or off for a new layer: ART_HD in the environment wins ("0" off, anything else on); otherwise the
## settings menu's "Hi-def unit art" (graphics.hd_art, default on; view12). Read when the entity layer is made, i.e.
## at match start.
static func hd_default() -> bool:
	var e := OS.get_environment("ART_HD")
	if e != "":
		return e != "0"
	var st = load("res://presentation/menu/settings.gd")
	return st == null or bool(st.hd_art())


# ---------------------------------------------------------------- view12: hi-def sheets built off the main thread
## Building a large hi-def sheet for one team colour (decode, crop and pack, tint, edge fix) took about 2 s on the main
## thread. With hd_async (set by the entity layer in a windowed game; tests and tools keep the in-line build) the
## build runs on a worker thread: the unit draws from its normal sheet meanwhile, and once the pages are in the atlas
## the cached entries of that unit type are dropped so they re-cache on the hi-def sheet. At most HD_JOBS at a time.
var hd_async := false
const HD_JOBS := 2
var _hd_jobs: Dictionary = {}   # atlas key -> {id: task id (-1 queued, -2 finished, not landed), out (the worker fills it), def, hs}
var hd_built := 0               # finished background builds now drawable (tests / probe)


# ---------------------------------------------------------------- view12e: normal sheets off the main thread too
## view12 left the normal sheet in line: the first time a unit type showed in a team colour, its sheet was decoded,
## packed and tinted on the main thread (0.2-0.65 s for a large unit; frames of 0.2-0.8 s early in a 400-unit fight,
## when units of a type the camera had not shown in that colour walked into view). With norm_async (the entity layer
## sets it with hd_async) that build runs on a worker thread as well. Until it lands cache_unit hands out a stand-in:
## the unit's previous entry when only its squad size changed (same type, same colour), else an entry with page -2 and
## squad field PENDING, which the entity layer draws as the unit's level-of-detail icon in its team colour and
## re-caches every frame. The main-thread steps that cannot move are spread over frames: at most one finished sheet
## lands in an atlas per frame (normal ones first); a hi-def page gets its mipmaps on a worker thread and is uploaded in
## a frame where no normal sheet landed, one page per frame; a hi-def sheet is drawn only once its pages are uploaded.
const PENDING := -1             # cache entry field 16 (squad size) of a stand-in entry
const JOBS := 4                 # normal sheet builds running at once (draw12z: hi-def ones have their own HD_JOBS and start
								# only when no normal sheet waits for a slot)
var norm_async := false
var _nm_jobs: Dictionary = {}   # atlas key -> {id (as _hd_jobs), out, spec, lut, file, mask, split, col, s, t0}
var _nm_failed: Dictionary = {} # keys whose background build failed: they take the in-line path (with its fallbacks)
var norm_built := 0             # normal sheets built in the background and landed (tests / probe)
var standins := 0               # stand-in entries handed out (tests / probe)
var wait_ms_max := 0.0          # longest time from a normal build's start to its landing (how long a stand-in can show)
var steps := {"inline": 0, "inline_us": 0, "land": 0, "land_us": 0, "up": 0, "up_us": 0, "hd_up": 0, "hd_up_us": 0}   # probe
var _landed := 0                # sheets landed since the last hd_flush (at most one per frame)
var _landed_nm := false         # one of them was a normal sheet (its page uploads this frame)
var _hd_land: Dictionary = {}   # landed hi-def job key -> [def, its atlas keys]; drawable once none of them waits
var _hd_wait: Dictionary = {}   # hi-def atlas keys whose page is not uploaded yet
var _mip: Dictionary = {}       # the running page mipmap job {id, page, img, keys}
var _hd_failed: Dictionary = {}


## Starts the background build of atlas key `key` (hi-def sheet hs, team colour) once. Nothing is decoded here: the
## worker decodes what the main thread has not decoded yet.
func _hd_job(key: String, hs: Dictionary, team: Color, def: String) -> void:
	if _hd_jobs.has(key) or hd_atlas.page_of(key) >= 0:
		return
	var nf := String(hs.get("nfile", ""))
	var nm := String(hs.get("nmask", ""))
	var spec := {"fw": hs.fw, "fh": hs.fh, "n": hs.n, "pivot": hs.pivot, "spec": hs.spec, "blk": (hs.blk as Dictionary).duplicate(true),
		"file": hs.file, "mask": hs.mask, "nfile": nf, "nmask": nm, "nfw": hs.nfw, "nfh": hs.nfh, "k": HD_K,
		"nimg": ArtCatalog._imgs.get(nf), "nimg_m": ArtCatalog._imgs.get(nm), "nk8": _k8_of(nf), "nk8_m": _k8_of(nm),
		"pimg": ArtCatalog._imgs.get(String(hs.file)), "pimg_m": ArtCatalog._imgs.get(String(hs.mask))}   # already decoded: reuse
	_hd_jobs[key] = {"id": -1, "out": {}, "def": def, "hs": hs, "spec": spec, "lut": ArtCatalog.tint_lut(team)}
	_start_jobs()


## Whether hi-def atlas key `key` may be drawn: in the atlas and, after a background build, its pages uploaded.
func _hd_live(key: String) -> bool:
	return hd_atlas.page_of(key) >= 0 and not _hd_land.has(key)


static func _k8_of(rel: String):
	return ArtCatalog._k8.get(rel) if rel != "" and not ArtCatalog.anim8_off else null


## Starts queued builds: small sheets (SH_JOBS at once), normal unit sheets (JOBS), hi-def ones (HD_JOBS, only while
## no normal sheet waits for a slot). draw12z: normal and small sheets run as high-priority tasks; on the low-priority
## threads (about a third of the pool) they queued behind the hi-def builds, so a unit waited longer for its picture.
func _start_jobs() -> void:
	var running := 0
	var hd_running := 0
	for key in _nm_jobs:
		if int(_nm_jobs[key].id) >= 0:
			running += 1
	for key in _hd_jobs:
		if int(_hd_jobs[key].id) >= 0:
			hd_running += 1
	var sh_running := 0
	for key in _sh_jobs:
		if int(_sh_jobs[key].id) >= 0:
			sh_running += 1
	var nm_waiting := false
	for pass_vis in [true, false]:   # sheets a unit on screen waits for first, then the prefetched ones
		for key in _sh_jobs:   # draw12z: turret, building, wreck and other small sheets in SH_JOBS slots of their own, so
			# they never wait behind a large unit sheet (they take a few ms each)
			if sh_running >= SH_JOBS:
				break
			var j: Dictionary = _sh_jobs[key]
			if int(j.id) == -1 and bool(j.vis) == pass_vis:
				j.id = WorkerThreadPool.add_task(_sh_build.bind(j.spec, j.lut, j.out), true, "draw12z sheet")
				sh_running += 1
		for key in _nm_jobs:
			var j: Dictionary = _nm_jobs[key]
			if int(j.id) != -1 or bool(j.vis) != pass_vis:
				continue
			if running >= JOBS:
				nm_waiting = true
				break
			j.id = WorkerThreadPool.add_task(_nm_build.bind(j.spec, j.lut, j.out), true, "view12e sheet")
			running += 1
	if not nm_waiting and not _lo.is_empty():
		_lo_start(running)
	if nm_waiting:
		return
	for key in _hd_jobs:
		if hd_running >= HD_JOBS:
			return
		var j: Dictionary = _hd_jobs[key]
		if int(j.id) == -1:
			j.id = WorkerThreadPool.add_task(_hd_build.bind(j.spec, j.lut, j.out), false, "hd12 sheet")
			running += 1
			hd_running += 1


## Marks finished builds, then lands at most one sheet since the last hd_flush (normal ones first) in its atlas.
func _pump_jobs() -> void:
	for jobs in [_nm_jobs, _hd_jobs]:
		for key in jobs:
			var j: Dictionary = jobs[key]
			if int(j.id) >= 0 and WorkerThreadPool.is_task_completed(int(j.id)):
				WorkerThreadPool.wait_for_task_completion(int(j.id))
				j.id = -2
	if _landed > 0:
		return
	for pass_vis in [true, false]:
		for key in _nm_jobs:
			if int(_nm_jobs[key].id) == -2 and bool(_nm_jobs[key].vis) == pass_vis:
				var t := Time.get_ticks_usec()
				_nm_land(key, _nm_jobs[key])
				_nm_jobs.erase(key)
				_landed += 1
				_landed_nm = true
				steps.land += 1
				steps.land_us += Time.get_ticks_usec() - t
				return
	for key in _hd_jobs:
		if int(_hd_jobs[key].id) == -2:
			var t := Time.get_ticks_usec()
			_hd_land_job(key, _hd_jobs[key])
			_hd_jobs.erase(key)
			_landed += 1
			steps.land += 1
			steps.land_us += Time.get_ticks_usec() - t
			return


## A finished hi-def build into the hi-def atlas; it is drawn once its pages are uploaded (_hd_mips, _hd_ready).
func _hd_land_job(key: String, j: Dictionary) -> void:
	var out: Dictionary = j.out
	var imgs: Array = out.get("imgs", [])
	if imgs.is_empty():
		push_warning("BatchArt: hi-def build failed for %s; the normal sheet stays" % key)
		_hd_failed[key] = true
		return
	var hs: Dictionary = j.hs
	if not hs.has("lay"):
		hs["lay"] = {}
	if not (hs.lay as Dictionary).has(String(hs.file)):
		hs.lay[String(hs.file)] = out.lay
	if out.has("joined"):
		hs["joined"] = out.joined
	var keys: Array = []
	for si in imgs.size():
		var k := key if si == 0 else key + "|s%d" % si
		var pi: int = hd_atlas.add(k, imgs[si])
		if pi < 0:
			continue
		keys.append(k)
		_hd_wait[k] = true
		var p: Dictionary = hd_atlas.pages[pi]
		if not p.has("wait"):
			p["wait"] = []
		(p.wait as Array).append(k)
	_hd_land[key] = [String(j.def), keys]


## One step of the hi-def page uploads: a finished mipmap job is uploaded (not when may_upload is false), else the next
## dirty page gets its mipmaps on a worker thread. At most one page upload per call.
func _hd_mips(may_upload: bool) -> void:
	if not _mip.is_empty():
		if not may_upload or not WorkerThreadPool.is_task_completed(int(_mip.id)):
			return
		WorkerThreadPool.wait_for_task_completion(int(_mip.id))
		var t := Time.get_ticks_usec()
		_hd_upload(int(_mip.page), _mip.img)
		for k in _mip.keys:
			_hd_wait.erase(k)
		_mip = {}
		_hd_ready()
		steps.hd_up += 1
		steps.hd_up_us += Time.get_ticks_usec() - t
		return
	for i in hd_atlas.pages.size():
		var p: Dictionary = hd_atlas.pages[i]
		if bool(p.dirty):
			p.dirty = false
			var keys: Array = p.get("wait", [])
			p["wait"] = []
			var im: Image = (p.img as Image).duplicate()   # shares the pixels until one side writes (copy on write)
			_mip = {"id": WorkerThreadPool.add_task(_mip_build.bind(im), false, "view12e mipmaps"), "page": i, "img": im, "keys": keys}
			return


static func _mip_build(im: Image) -> void:
	im.generate_mipmaps()


## Hi-def page i's texture from im (the page image with its mipmaps).
func _hd_upload(i: int, im: Image) -> void:
	var p: Dictionary = hd_atlas.pages[i]
	hd_atlas.uploads += 1
	if p.tex == null or (p.tex as ImageTexture).get_size() != Vector2(im.get_size()):
		p.tex = ImageTexture.create_from_image(im)
	else:
		(p.tex as ImageTexture).update(im)
	while hd_tex.size() <= i:
		hd_tex.append(null)
	var ct := CanvasTexture.new()
	ct.diffuse_texture = p.tex
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hd_tex[i] = ct


## Landed hi-def builds whose pages are all uploaded become drawable: the cached entries of that unit type re-cache.
func _hd_ready() -> void:
	for key in _hd_land.keys():
		var r: Array = _hd_land[key]
		var wait := false
		for k in r[1]:
			wait = wait or _hd_wait.has(k)
		if wait:
			continue
		_hd_land.erase(key)
		hd_built += 1
		for id in _ec.keys():   # re-cache this unit type on the hi-def sheet (other team colours wait for their own build)
			var c: Array = _ec[id]
			if c.size() > 44 and String(c[0]) == String(r[0]) and int(c[44]) == 1:
				_ec.erase(id)


## Starts the background build of a unit's sheets before it is drawn: the entity layer calls this for the units anywhere
## on the map, so a unit that walks into view or rolls out of a factory usually finds its sheet built. No-op when built,
## queued, building in line, or the unit has no sheet art. A unit on screen asking for the same sheet moves it ahead.
func prefetch(def: String, owner: int, alive: int, team: Color, ck: String) -> void:
	if not norm_async:
		return
	var s := _unit_spec(def)
	if s.is_empty():
		return
	if Cut13.has(def):
		cut.first(cut.set_of(def, HD_K if hd else 1, team, ck))
		var tur: Dictionary = Turret13.of(def)
		if not tur.is_empty() and tur.own:   # its turret is a sheet of its own (turret13.gd), read frame by frame (mbt) or whole (ifv)
			if Cut13.has(tur.sheet):
				cut.first(cut.set_of(tur.sheet, HD_K if hd else 1, team, ck))
			else:
				prefetch(tur.sheet, owner, alive, team, ck)
		_sh_prefetch_wreck(def)
		return
	_sh_prefetch_unit(s, def, team)   # draw12z: its turret and wreck sheets too
	var sh: Dictionary = G5Art.squad_sheet(s.spec, alive)
	if hd and hd_async:
		var hs := hd_spec(s) if String(sh.file) == String(s.file) else hd_alive_spec(s, sh)
		var hkey := "hd|" + String(hs.get("file", "")) + "|" + ck
		if not hs.is_empty() and not _hd_failed.has(hkey) and not _hd_live(hkey):
			_hd_job(hkey, hs, team, def)
	var key: String = String(sh.file) + "|" + ck
	if atlas.page_of(key) < 0 and not _nm_failed.has(key):
		_nm_job(key, sh, s, team, false)


## Starts the background build of normal atlas key `key` (sheet sh of unit spec s, team colour) once. vis: a unit on
## screen waits for it (started and landed before the prefetched ones).
func _nm_job(key: String, sh: Dictionary, s: Dictionary, team: Color, vis := true) -> void:
	if _nm_jobs.has(key):
		if vis and not bool(_nm_jobs[key].vis):
			_nm_jobs[key].vis = true
			_nm_jobs[key].t0 = Time.get_ticks_usec()   # a unit on screen waits from now (wait_ms_max)
		return
	_nm_jobs[key] = _nm_new(sh, s, team, vis)
	_start_jobs()


## The job record of a normal sheet build (not started: id -1). draw12b: split out of _nm_job for the spawn prefetch.
func _nm_new(sh: Dictionary, s: Dictionary, team: Color, vis: bool) -> Dictionary:
	var file := String(sh.file)
	var mask := String(sh.get("mask", ""))
	var split := not (s.get("blk", {}) as Dictionary).is_empty()
	var spec := {"fw": int(s.fw), "fh": int(s.fh), "n": int(s.n), "pivot": s.pivot, "spec": {"facings": int((s.spec as Dictionary).get("facings", 8)), "w12": (s.spec as Dictionary).has("w12")},
		"blk": (s.get("blk", {}) as Dictionary).duplicate(true), "split": split, "file": file, "mask": mask,
		"lay": (s.get("lay", {}) as Dictionary).get(file, {}),   # the packing depends on the untinted art only: reuse
		"img": ArtCatalog._imgs.get(file), "img_m": ArtCatalog._imgs.get(mask) if mask != "" else null,
		"dec": not ArtCatalog._imgs.has(file), "dec_m": mask != "" and not ArtCatalog._imgs.has(mask), "k8": _k8_of(file), "k8_m": _k8_of(mask)}
	return {"id": -1, "out": {}, "spec": spec, "lut": ArtCatalog.tint_lut(team), "file": file, "mask": mask, "split": split,
		"col": team, "s": s, "t0": Time.get_ticks_usec(), "vis": vis}


## Worker thread: the normal sheet of spec (a private copy of the unit spec) decoded (unless the main thread had it),
## packed (split sheets) and tinted into out {imgs, lay, raw, raw_m}, with the size checks of the in-line path (no
## imgs = failed). Touches nothing shared.
static func _nm_build(spec: Dictionary, lut: PackedByteArray, out: Dictionary) -> void:
	var raw = spec.img
	if bool(spec.dec):
		raw = ArtCatalog.decode(String(spec.file), spec.k8)
		out["raw"] = raw
	var m = spec.img_m
	if bool(spec.dec_m):
		m = ArtCatalog.decode(String(spec.mask), spec.k8_m)
		out["raw_m"] = m
	if not (raw is Image):
		return
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var fac := int(spec.spec.facings)
	if m is Image and (m as Image).get_size() != (raw as Image).get_size():
		m = null
	if bool(spec.split):   # as split_raw
		if (raw as Image).get_width() < fw * int(spec.n) or (raw as Image).get_height() < fh * (4 if fac == 4 else 8):
			return
		var lay: Dictionary = spec.lay if not (spec.lay as Dictionary).is_empty() else pack_layout(raw, spec, IMG_W, 0, -1)
		out["lay"] = lay
		out["imgs"] = split_with(raw, m, lut, spec, lay, 0)
	else:   # as ArtCatalog._sheet and the size check in cache_unit
		if (raw as Image).get_width() < fw * maxi(1, int(spec.n)) or (raw as Image).get_height() < fh * fac:
			return
		var img: Image = raw
		if m is Image:
			img = (raw as Image).duplicate()
			ArtCatalog.tint_bytes(img, m, lut)
		out["imgs"] = [img]


## A finished normal build into the atlas (main thread); the decoded files, the layout and the tinted sheet go into the
## shared caches as the in-line path would have put them.
func _nm_land(key: String, j: Dictionary) -> void:
	var out: Dictionary = j.out
	var file := String(j.file)
	var mask := String(j.mask)
	var keep := not bool(j.get("lo", false))   # draw12b: a spawn prefetch keeps only its atlas copy (memory)
	if keep and out.has("raw") and not ArtCatalog._imgs.has(file):
		ArtCatalog._imgs[file] = out.raw
	if keep and out.has("raw_m") and not ArtCatalog._imgs.has(mask):
		ArtCatalog._imgs[mask] = out.raw_m
	if not keep:
		lo_built += 1
	if bool(j.vis):
		wait_ms_max = maxf(wait_ms_max, (Time.get_ticks_usec() - int(j.t0)) / 1000.0)
	var imgs: Array = out.get("imgs", [])
	if imgs.is_empty():
		_nm_failed[key] = true   # the in-line path next time, with its own fallback
		return
	if bool(j.split):
		var s: Dictionary = j.s
		if not s.has("lay"):
			s["lay"] = {}
		if not (s.lay as Dictionary).has(file):
			s.lay[file] = out.lay
	else:
		var sk := "%s|%s" % [file, (j.col as Color).to_html()]
		if keep and not ArtCatalog._sheets.has(sk):
			ArtCatalog._sheets[sk] = imgs[0]
	atlas.add(key, imgs[0])
	for si in range(1, imgs.size()):
		atlas.add(key + "|s%d" % si, imgs[si])
	norm_built += 1


# ---------------------------------------------------------------- draw12b: sheets of units a side gets from its systems
## A unit that no production queue makes (CN facility crews and APCs, drone bay drones, Machine, Hive and Patron units,
## captains and other reinforcements, strikes, fleets) used to get its sheet only when it was already on the map, so it
## showed its stand-in icon until the sheet was built (about 0.3 to 0.5 s when 30 such types appeared at once). The entity
## layer now hands every unit type a side may get that way to prefetch_spawn at match start. Those builds wait in _lo and
## start only when no other normal sheet waits for a slot, at most LO_JOBS at once, on low-priority threads, so a unit on
## screen or a production prefetch never waits behind them. They land like any prefetch (one sheet per frame, after the
## ones something on screen waits for). Memory: they keep only their atlas copy (not the decoded file or the tinted sheet).
const LO_JOBS := 2
var _lo: Array = []             # [atlas key, sheet, unit spec, team colour] not started yet, in order
var _lo_keys: Dictionary = {}   # atlas keys in _lo
var lo_built := 0               # spawn prefetches landed (tests / probe)


## Queues the normal sheet (full squad) of unit def in team colour (key ck) behind every other normal build. No-op when
## the worker path is off, the unit has no sheet art, or the sheet is built, queued or building.
func prefetch_spawn(def: String, team: Color, ck: String) -> void:
	if not norm_async:
		return
	var s := _unit_spec(def)
	if s.is_empty() or Cut13.has(def):
		return
	var sh: Dictionary = G5Art.squad_sheet(s.spec, 0)
	var key: String = String(sh.file) + "|" + ck
	if atlas.page_of(key) >= 0 or _nm_failed.has(key) or _nm_jobs.has(key) or _lo_keys.has(key):
		return
	_lo_keys[key] = true
	_lo.append([key, sh, s, team])
	_start_jobs()


## Starts queued spawn prefetches while fewer than JOBS normal builds run (`running`) and fewer than LO_JOBS of them.
func _lo_start(running: int) -> void:
	var lo_run := 0
	for key in _nm_jobs:
		if bool(_nm_jobs[key].get("lo", false)) and int(_nm_jobs[key].id) >= 0:
			lo_run += 1
	while not _lo.is_empty() and running < JOBS and lo_run < LO_JOBS:
		var r: Array = _lo.pop_front()
		var key := String(r[0])
		_lo_keys.erase(key)
		if _nm_jobs.has(key) or atlas.page_of(key) >= 0 or _nm_failed.has(key):
			continue
		var j := _nm_new(r[1], r[2], r[3], false)
		j["lo"] = true
		j.id = WorkerThreadPool.add_task(_nm_build.bind(j.spec, j.lut, j.out), false, "draw12b spawn sheet")
		_nm_jobs[key] = j
		running += 1
		lo_run += 1


## view12e: once per frame before drawing (the entity layer): a finished build lands (at most one sheet), the dirty
## normal pages upload, then the hi-def step (hd_flush).
func flush_frame() -> void:
	_frame += 1
	_pump_jobs()
	if not _sh_jobs.is_empty():
		_sh_pump()
	var t := Time.get_ticks_usec()
	var n0: int = atlas.uploads
	atlas.flush()
	if atlas.uploads > n0:
		steps.up += atlas.uploads - n0
		steps.up_us += Time.get_ticks_usec() - t
	hd_flush()
	cut.pump()


## view12e: true while a background build, a landing or a hi-def page upload is still to come.
func busy() -> bool:
	return not (_nm_jobs.is_empty() and _hd_jobs.is_empty() and _hd_land.is_empty() and _mip.is_empty() and _sh_jobs.is_empty()) or cut.busy()


# ---------------------------------------------------------------- draw12z: the other sheets off the main thread too
## view12e moved the unit sheets to worker threads; turret, building, wreck, rubble, resource, wall and pad, effect,
## spin, timber layer and shadow sheets were still decoded and tinted on the main thread the first time they were drawn
## (a large building in a new team colour: tens of ms). With norm_async on (a windowed game; STATIC_ASYNC=0 in the
## environment keeps these in line) _img hands such a sheet to a worker thread and returns null with sh_wait set. The
## caller then draws its stand-in (a building or wreck its previous picture, or the fallback sprite when it has none; a
## turret, effect, spin or shadow layer nothing) and asks again next frame. A finished build only fills the shared
## ArtCatalog caches (the same entries the in-line path fills), at most SH_LAND per frame; the caller's next request
## finds it there and puts it into the atlas as before. Units on the map start their turret and wreck sheets early
## (prefetch), and a building seen for the first time starts the other states of its own family.
var static_async := OS.get_environment("STATIC_ASYNC") != "0"
var sh_wait := false            # the last _img call handed its sheet to a worker thread (null returned)
const SH_LAND := 4              # finished small-sheet builds landed per frame at most
const SH_JOBS := 2              # small-sheet builds running at once (on top of JOBS)
var _sh_jobs: Dictionary = {}   # cache key -> {id (as _nm_jobs), out, spec, lut, file, mask, vis, t0, f0}
var sh_built := 0               # small sheets built on a worker thread and landed (tests / probe)
var sh_waits := 0               # requests answered with "not yet" (tests / probe)
var sh_wait_ms_max := 0.0       # longest time from a request by something on screen to its landing
var sh_wait_frames_max := 0     # the same in frames (flush_frame calls)
var _frame := 0
var _gut: Dictionary = {}       # spin gutter sheets built on a worker thread: "file|hd" -> Image
var _st_pf: Dictionary = {}     # building def | colour key already prefetched; "" = rubble and resources done


## The image of sheet `file` (tinted through `mask` in team colour `team` when mask is not ""), from the shared caches.
## Not cached yet: in a windowed game a worker thread builds it (null, sh_wait true; vis false = a prefetch, started and
## landed after the ones something on screen waits for); else built here, counted in steps.sh_inline.
func _img(file: String, mask: String, team: Color, vis := true) -> Image:
	sh_wait = false
	if file == "":
		return null
	var key := "%s|%s" % [file, team.to_html()] if mask != "" else file
	if mask != "" and ArtCatalog._sheets.has(key):
		return ArtCatalog._sheets[key]
	if mask == "" and ArtCatalog._imgs.has(file):
		return ArtCatalog._imgs[file]
	if norm_async and static_async:
		_sh_job(key, file, mask, team, vis)
		if vis:
			sh_wait = true
			sh_waits += 1
		return null
	var t := Time.get_ticks_usec()
	var img: Image = ArtCatalog._sheet(file, mask, team) if mask != "" else ArtCatalog._image(file)
	steps.sh_inline = int(steps.get("sh_inline", 0)) + 1
	steps.sh_inline_us = int(steps.get("sh_inline_us", 0)) + Time.get_ticks_usec() - t
	return img


## Starts the background build of cache key `key` once (gut: spin gutter [cw, ch, rows, g, fix, out key]).
func _sh_job(key: String, file: String, mask: String, team: Color, vis: bool, gut: Array = []) -> void:
	if _sh_jobs.has(key):
		var j: Dictionary = _sh_jobs[key]
		if vis and not bool(j.vis):
			j.vis = true
			j.t0 = Time.get_ticks_usec()
			j.f0 = _frame
		return
	var spec := {"file": file, "mask": mask, "img": ArtCatalog._imgs.get(file), "img_m": ArtCatalog._imgs.get(mask) if mask != "" else null,
		"dec": not ArtCatalog._imgs.has(file), "dec_m": mask != "" and not ArtCatalog._imgs.has(mask), "k8": _k8_of(file),
		"k8_m": _k8_of(mask), "gut": gut}
	_sh_jobs[key] = {"id": -1, "out": {}, "spec": spec, "lut": ArtCatalog.tint_lut(team) if mask != "" else PackedByteArray(),
		"file": file, "mask": mask, "vis": vis, "t0": Time.get_ticks_usec(), "f0": _frame}
	_start_jobs()


## Worker thread: decode (unless the main thread had it), tint as ArtCatalog._sheet does, or re-lay a spin sheet with its
## gutter, into out {img, raw, raw_m}. Touches nothing shared.
static func _sh_build(spec: Dictionary, lut: PackedByteArray, out: Dictionary) -> void:
	var raw = spec.img
	if bool(spec.dec):
		raw = ArtCatalog.decode(String(spec.file), spec.k8)
		out["raw"] = raw
	var gut: Array = spec.gut
	if not gut.is_empty():
		if raw is Image and int(gut[0]) > 0 and (raw as Image).get_width() >= int(gut[0]) and (raw as Image).get_height() >= int(gut[1]) * int(gut[2]):
			out["img"] = gutter_sheet(raw, int(gut[0]), int(gut[1]), (raw as Image).get_width() / int(gut[0]), int(gut[2]), int(gut[3]), bool(gut[4]))
		return
	if String(spec.mask) == "":
		out["img"] = raw
		return
	var m = spec.img_m
	if bool(spec.dec_m):
		m = ArtCatalog.decode(String(spec.mask), spec.k8_m)
		out["raw_m"] = m
	var img = raw
	if raw is Image and m is Image and (m as Image).get_size() == (raw as Image).get_size():
		img = (raw as Image).duplicate()
		ArtCatalog.tint_bytes(img, m, lut)
	out["img"] = img


## A finished small-sheet build into the shared caches (main thread), as the in-line path would have filled them.
func _sh_land(key: String, j: Dictionary) -> void:
	var out: Dictionary = j.out
	var file := String(j.file)
	var mask := String(j.mask)
	if out.has("raw") and not ArtCatalog._imgs.has(file):
		ArtCatalog._imgs[file] = out.raw
	if out.has("raw_m") and not ArtCatalog._imgs.has(mask):
		ArtCatalog._imgs[mask] = out.raw_m
	var gut: Array = j.spec.gut
	if not gut.is_empty():
		_gut[String(gut[5])] = out.get("img")
	elif mask != "" and not ArtCatalog._sheets.has(key):
		ArtCatalog._sheets[key] = out.get("img")
	if bool(j.vis):
		sh_wait_ms_max = maxf(sh_wait_ms_max, (Time.get_ticks_usec() - int(j.t0)) / 1000.0)
		sh_wait_frames_max = maxi(sh_wait_frames_max, _frame - int(j.f0))
	sh_built += 1


## Lands up to SH_LAND finished small-sheet builds (the ones something on screen waits for first).
func _sh_pump() -> void:
	var n := 0
	for pass_vis in [true, false]:
		for key in _sh_jobs.keys():
			if n >= SH_LAND:
				return
			var j: Dictionary = _sh_jobs[key]
			if bool(j.vis) != pass_vis:
				continue
			if int(j.id) >= 0 and WorkerThreadPool.is_task_completed(int(j.id)):
				WorkerThreadPool.wait_for_task_completion(int(j.id))
				j.id = -2
			if int(j.id) == -2:
				var t := Time.get_ticks_usec()
				_sh_land(key, j)
				_sh_jobs.erase(key)
				n += 1
				steps.sh_land = int(steps.get("sh_land", 0)) + 1
				steps.sh_land_us = int(steps.get("sh_land_us", 0)) + Time.get_ticks_usec() - t


## Prefetch of the small sheets that belong to unit def (its turret, its wreck), as `prefetch` does for its body.
func _sh_prefetch_unit(s: Dictionary, def: String, team: Color) -> void:
	if not (norm_async and static_async):
		return
	var v61 = s.get("v61", {})
	if v61 is Dictionary and (v61 as Dictionary).get("turret") is Dictionary:
		var tt: Dictionary = v61.turret
		_img(String(tt.get("file", "")), String(tt.get("mask", "")), team, false)
	_sh_prefetch_wreck(def)


## The wreck def leaves, so that it is there on the frame the vehicle is destroyed.
func _sh_prefetch_wreck(def: String) -> void:
	if not (norm_async and static_async):
		return
	var vw: Dictionary = ArtCatalog.manifest().get("vehicle_wrecks", {}).get(def, {})
	if not vw.is_empty():
		_img(String(vw.file), "", Color.WHITE, false)


## A building of def in colour ck seen for the first time: start the states of the family of its current state st (its
## build stages, damaged and firing pictures, at most 8), and once the rubble and resource pictures.
func _sh_prefetch_bld(b: Dictionary, def: String, st: String, team: Color, ck: String) -> void:
	if not (norm_async and static_async):
		return
	if not _st_pf.has(""):
		_st_pf[""] = true
		var man: Dictionary = ArtCatalog.manifest()
		for k in man.get("rubble", {}):
			_img(String(man.rubble[k].get("file", "")), "", Color.WHITE, false)
		for k in man.get("resources", {}):
			_img(String(man.resources[k].get("file", "")), "", Color.WHITE, false)
	var pk := def + "|" + ck
	if _st_pf.has(pk):
		return
	_st_pf[pk] = true
	var base := bld_family(st)
	var fam: Array = []
	for name in b.get("states", {}):
		var n := String(name)
		if n == base or n.begins_with(base + "_") or (base == "built" and (n == "damaged" or n.begins_with("build_"))):
			fam.append(n)
	fam.sort_custom(func(a, c):
		var ra := _fam_rank(String(a), base)
		var rc := _fam_rank(String(c), base)
		return ra < rc or (ra == rc and String(a) < String(c)))
	for n in fam.slice(0, 8):
		var s: Dictionary = b.states[n]
		_img(String(s.get("file", "")), String(s.get("mask", "")), team, false)


## drawfix12: the family name of building state st: its pose without the damaged, firing, open or build-stage ending.
## "rot_1_build_0" -> "rot_1", "rot_1_damaged" -> "rot_1", "build_2" -> "built", "damaged" -> "built".
static func bld_family(st: String) -> String:
	var base := st
	for suf in ["_damaged", "_fire", "_open"]:
		if base.ends_with(suf):
			base = base.substr(0, base.length() - suf.length())
	var i := base.rfind("build_")
	if i >= 0 and (i == 0 or base[i - 1] == "_") and base.substr(i + 6).is_valid_int():
		base = base.substr(0, maxi(0, i - 1))
	elif base.ends_with("_build"):
		base = base.substr(0, base.length() - 6)
	if base == "" or base == "damaged":
		base = "built"
	return base


## drawfix12: the order a family's states are prefetched in (at most 8 are): the pose, its build stages, damaged, the
## rest (firing, aim heads...).
static func _fam_rank(n: String, base: String) -> int:
	if n == base:
		return 0
	if n.contains("build_"):
		return 1
	if n.ends_with("damaged"):
		return 2
	return 3


## Worker thread: the hi-def sheet of spec (a private copy of the hi-def spec) packed and tinted into out
## {imgs, lay, joined}. Touches nothing shared: it decodes its own files and reads the normal sheet images the main
## thread loaded before the task started.
static func _hd_build(spec: Dictionary, lut: PackedByteArray, out: Dictionary) -> void:
	var raw := _hd_raw_local(spec, false, out)
	if raw == null:
		return
	var m := _hd_raw_local(spec, true, out)
	if m != null and m.get_size() != raw.get_size():
		m = null
	var lay := pack_layout(raw, spec, IMG_W, HD_GAP, 0)
	out["lay"] = lay
	out["imgs"] = split_with(raw, m, lut, spec, lay, HD_GAP)


## hd_raw without the shared caches (worker thread): the decoded hi-def file, joined with the enlarged side columns of
## the normal sheet (spec.nimg / nimg_m, loaded on the main thread). null when missing or the wrong size.
static func _hd_raw_local(hs: Dictionary, is_mask: bool, out: Dictionary) -> Image:
	var rel := String(hs.mask if is_mask else hs.file)
	if rel == "":
		return null
	var p := rel if rel.begins_with("res://") else ArtCatalog.BASE + rel
	var img: Image = null
	var pre = hs.get("pimg_m" if is_mask else "pimg")
	if pre is Image:
		img = pre if (pre as Image).get_format() == Image.FORMAT_RGBA8 and not (pre as Image).is_compressed() else (pre as Image).duplicate()
	elif ArtCatalog.ArtFile13.exists(p):
		img = ArtCatalog._raw_image(p)
	elif ResourceLoader.exists(p):
		var tex = load(p)
		if tex is Texture2D:
			img = (tex as Texture2D).get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var fw := int(hs.fw)
	var fh := int(hs.fh)
	var nrows := 4 if int((hs.spec as Dictionary).get("facings", 8)) == 4 else 8
	if img.get_height() < fh * nrows or img.get_width() < fw:
		return null
	var have := img.get_width() / fw
	if have < int(hs.n):
		var nr = hs.get("nimg_m" if is_mask else "nimg")
		if not (nr is Image):   # view12e: the main thread had not decoded it: decode it here (no shared cache written)
			var nrel := String(hs.get("nmask" if is_mask else "nfile", ""))
			nr = ArtCatalog.decode(nrel, hs.get("nk8_m" if is_mask else "nk8")) if nrel != "" else null
		var nfw := int(hs.nfw)
		if not (nr is Image) or (nr as Image).get_width() < nfw * int(hs.n):
			return null
		var ex := (nr as Image).get_region(Rect2i(have * nfw, 0, (int(hs.n) - have) * nfw, int(hs.nfh) * nrows))
		ex.resize(ex.get_width() * HD_K, ex.get_height() * HD_K, Image.INTERPOLATE_NEAREST)
		var j := Image.create(fw * int(hs.n), fh * nrows, false, Image.FORMAT_RGBA8)
		j.blit_rect(img, Rect2i(0, 0, have * fw, fh * nrows), Vector2i.ZERO)
		j.blit_rect(ex, Rect2i(Vector2i.ZERO, ex.get_size()), Vector2i(have * fw, 0))
		img = j
		if not is_mask:
			out["joined"] = int(hs.n) - have
	return img


## Texture of atlas page `page` (normal or HD).
func page_texture(page: int) -> Texture2D:
	if page >= HURT_BASE:
		return hurt_tex[page - HURT_BASE]
	if page >= HD_BASE:
		return hd_tex[page - HD_BASE] if page - HD_BASE < hd_tex.size() else null
	return atlas.texture(page)


## Texture-pixel source rect of a normal-pixel rect on page `page`.
static func page_src(page: int, r: Rect2) -> Rect2:
	return Rect2(r.position * HD_K, r.size * HD_K) if page >= HD_BASE and page < HURT_BASE else r


## Uploads dirty hi-def pages with their mipmaps. Call once per frame before drawing (after atlas.flush(); the entity
## layer calls flush_frame, which does both). view12e: with hd_async, finished builds land first (at most one sheet per
## frame), a page's mipmaps are made on a worker thread and one page is uploaded per frame, not in a frame where a
## normal sheet landed (see _hd_mips).
func hd_flush() -> void:
	_pump_jobs()
	if hd_async:
		_hd_mips(not _landed_nm)
	_landed = 0
	_landed_nm = false
	_start_jobs()
	if hd_async:
		return
	for i in hd_atlas.pages.size():
		var p: Dictionary = hd_atlas.pages[i]
		if not bool(p.dirty):
			continue
		p.dirty = false
		hd_atlas.uploads += 1
		var im: Image = (p.img as Image).duplicate()
		im.generate_mipmaps()
		if p.tex == null or (p.tex as ImageTexture).get_size() != Vector2(im.get_size()):
			p.tex = ImageTexture.create_from_image(im)
		else:
			(p.tex as ImageTexture).update(im)
		while hd_tex.size() <= i:
			hd_tex.append(null)
		var ct := CanvasTexture.new()
		ct.diffuse_texture = p.tex
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hd_tex[i] = ct


## Hi-def spec of a unit spec ({} = none): the normal spec with the hi-def file, cell and pivot times HD_K and a packing
## block that stores every column as a cell (block A empty). Cached in s.hds; independent of the hd switch.
static func hd_spec(s: Dictionary) -> Dictionary:
	if s.is_empty():
		return {}
	if s.has("hds"):
		return s.hds
	var r := {}
	var h = (s.spec as Dictionary).get("hd")
	# Four-facing sheets (Shadow Coalition aircraft and drones) keep the normal sheet: tests/test_g10_content pins their
	# atlas region and frame size, and their @2x files are enlargements, not hi-def (docs/g12/HD12_CONTRACT.md).
	if h is Dictionary and int(h.get("k", 0)) == HD_K and String(h.get("file", "")) != "" 			and int((s.spec as Dictionary).get("facings", 8)) == 8:
		var blk: Dictionary = s.get("blk", {})
		var split := not blk.is_empty()
		r = {"file": String(h.file), "mask": String(h.get("mask", "")), "k": HD_K, "fw": int(s.fw) * HD_K, "fh": int(s.fh) * HD_K,
			"pivot": (s.pivot as Vector2) * HD_K, "n": int(s.n), "spec": s.spec,
			"nfile": String(s.file), "nmask": String(s.mask), "nfw": int(s.fw), "nfh": int(s.fh),   # (no back reference: s holds hs)
			"blk": {"b": int(blk.b) if split else int(s.n), "keep": blk.get("keep", []) if split else [],
				"mirror": int(blk.get("mirror", 1)) if split else 0, "swap": blk.get("swap", {}) if split else {},
				"lut": blk.get("lut", PackedInt32Array()), "nb": int(blk.get("nb", 0))}}
	s["hds"] = r
	return r


## G12 close-out (crew12): hi-def copy of a reduced-squad sheet (alive_sheets[n].hd), laid out as the full sheet's
## (same cell x2, same frames): the full sheet's hi-def spec with the files swapped and its per-file caches dropped.
static func hd_alive_spec(s: Dictionary, sh: Dictionary) -> Dictionary:
	var h = sh.get("hd")
	var base := hd_spec(s)
	if base.is_empty() or not (h is Dictionary) or int(h.get("k", 0)) != HD_K or String(h.get("file", "")) == "":
		return {}
	var al: Dictionary = s.get("hda", {})
	if not al.has(String(h.file)):
		var r := base.duplicate()
		for k2 in ["img", "img_m", "lay", "joined"]:   # per-file caches of hd_raw / split_raw
			r.erase(k2)
		r.file = String(h.file)
		r.mask = String(h.get("mask", ""))
		r.nfile = String(sh.file)
		r.nmask = String(sh.get("mask", ""))
		al[String(h.file)] = r
		s["hda"] = al
	return al[String(h.file)]


## The hi-def sheet (is_mask: its mask) at full width: a sheet with fewer columns than the frame list (the G8 side-sheet
## columns ArtCatalog joins onto soldier sheets at load) gets those columns from the normal sheet, enlarged HD_K times
## (nearest, so the mask stays aligned). null when the file is missing or not exactly HD_K times the cell height.
static func hd_raw(hs: Dictionary, is_mask: bool) -> Image:
	var ck := "img_m" if is_mask else "img"
	if hs.has(ck):
		return hs[ck]
	var rel := String(hs.mask if is_mask else hs.file)
	var img: Image = ArtCatalog._image(rel) if rel != "" else null
	var fw := int(hs.fw)
	var fh := int(hs.fh)
	var nrows := 4 if int((hs.spec as Dictionary).get("facings", 8)) == 4 else 8
	if img != null and (img.get_height() < fh * nrows or img.get_width() < fw):
		img = null
	var have := img.get_width() / fw if img != null else 0
	if img != null and have < int(hs.n):
		var nrel := String(hs.nmask if is_mask else hs.nfile)
		var nr: Image = ArtCatalog._image(nrel) if nrel != "" else null
		var nfw := int(hs.nfw)
		if nr == null or nr.get_width() < nfw * int(hs.n):
			img = null
		else:
			var ex := nr.get_region(Rect2i(have * nfw, 0, (int(hs.n) - have) * nfw, int(hs.nfh) * nrows))
			ex.resize(ex.get_width() * HD_K, ex.get_height() * HD_K, Image.INTERPOLATE_NEAREST)
			var j := Image.create(fw * int(hs.n), fh * nrows, false, Image.FORMAT_RGBA8)
			j.blit_rect(img, Rect2i(0, 0, have * fw, fh * nrows), Vector2i.ZERO)
			j.blit_rect(ex, Rect2i(Vector2i.ZERO, ex.get_size()), Vector2i(have * fw, 0))
			img = j
			if not is_mask:
				hs["joined"] = int(hs.n) - have
	hs[ck] = img
	return img


## Fills the split-block fields of cache entry c from the hi-def sheet of hs, team-tinted. Returns the HD page
## (HD_BASE + n) or -1 (no usable hi-def sheet: the caller uses the normal one).
func _cache_hd(c: Array, hs: Dictionary, team: Color, ck: String) -> int:
	var key := "hd|" + String(hs.file) + "|" + ck
	if hd_atlas.page_of(key) < 0 and _hd_failed.has(key):
		return -1
	if hd_async and not _hd_live(key):
		_hd_job(key, hs, team, String(c[0]))   # view12: building on a worker thread; the normal sheet meanwhile
		return -1
	if hd_atlas.page_of(key) < 0:
		var raw := hd_raw(hs, false)
		if raw == null:
			return -1
		var imgs := split_raw(String(hs.file), raw, hd_raw(hs, true), team, hs, HD_GAP, 0)
		if imgs.is_empty():
			return -1
		hd_atlas.add(key, imgs[0])
		for si in range(1, imgs.size()):
			hd_atlas.add(key + "|s%d" % si, imgs[si])
	var lay: Dictionary = (hs.get("lay", {}) as Dictionary).get(String(hs.file), {})
	if lay.is_empty():
		return -1
	var kk := float(HD_K)
	var nim := (lay.ws as Array).size()
	var orgs: Array = []
	var pgs: Array = []
	for si in nim:
		var kx := key if si == 0 else key + "|s%d" % si
		orgs.append(hd_atlas.rect_of(kx).position)
		pgs.append(HD_BASE + hd_atlas.page_of(kx))
	var tb: PackedVector2Array = (lay.tb as PackedVector2Array).duplicate()
	var sz: PackedVector2Array = (lay.sz as PackedVector2Array).duplicate()
	var off: PackedVector2Array = (lay.off as PackedVector2Array).duplicate()
	var lpg: PackedInt32Array = lay.get("pg", PackedInt32Array())
	var cpg := PackedInt32Array()
	if nim > 1:
		cpg.resize(tb.size())
	for k in tb.size():
		if tb[k].x >= 0.0:
			var ii := int(lpg[k]) if k < lpg.size() else 0
			tb[k] = (tb[k] + (orgs[ii] as Vector2)) / kk
			sz[k] = sz[k] / kk
			off[k] = off[k] / kk
			if nim > 1:
				cpg[k] = int(pgs[ii])
	c[33] = int(pgs[0])
	c[34] = (orgs[0] as Vector2) / kk
	c[35] = int(lay.b)
	c[36] = (hs.blk as Dictionary).get("lut", PackedInt32Array())
	c[37] = int((hs.blk as Dictionary).get("nb", 0))
	c[38] = tb
	c[39] = sz
	c[40] = off
	c[43] = cpg
	c[44] = HD_K
	return int(pgs[0])


func _unit_spec(def: String) -> Dictionary:
	if _uspec.has(def):
		return _uspec[def]
	var man: Dictionary = ArtCatalog.manifest()
	var spec: Dictionary = man.get("infantry", {}).get(def, man.get("vehicles", {}).get(def, {}))
	var s := {}
	if not spec.is_empty():
		var frames: Array = spec.get("frames", [])
		s = {"file": String(spec.file), "mask": String(spec.get("mask", "")), "fw": int(spec.fw), "fh": int(spec.fh),
			"pivot": Vector2(float(spec.pivot[0]), float(spec.pivot[1])), "n": frames.size(),
			"fire": frames.find("fire"), "walk": frames.has("walk_a"),
			"wa": frames.find("walk_a"), "wb": frames.find("walk_b"), "mv": frames.find("move"),
			"dep": frames.find("deployed"),  # G4b: mortar set-up frame (-1 = none yet)
			"work": frames.find("work"), "unl": frames.find("unload"),  # G4b (UI4B-3): engineer / carrier ramp
			# G5 (VIEW5, ART-U5 specials): wounded / tactical / carry (medic) or load (ambulance) / dive
			"wnd": G5Art.special_col(def, frames, "wounded"), "tac": G5Art.special_col(def, frames, "tactical"),
			"carry": maxi(G5Art.special_col(def, frames, "carry"), G5Art.special_col(def, frames, "load")),
			"dive": G5Art.special_col(def, frames, "dive"), "spec": spec,
			# G5 (ART-AIR): ground frames + rotor / prop animation pairs (manifest anim, anim_fps)
			"park": G5Art.special_col(def, frames, "parked"), "land": G5Art.special_col(def, frames, "landed"),
			"anim_air": G5Art.anim_cols(spec, frames, "air"), "anim_move": G5Art.anim_cols(spec, frames, "move"),
			"fps": float(spec.get("anim_fps", 8)),
			# G5 (VIEW5-2, ART-NAV): wake sheet, swim / swim_move (amphibians on water), ramp (half-down)
			"wake": spec.get("wake", {}) if spec.get("wake") is Dictionary else {},
			"swim": G5Art.special_col(def, frames, "swim"), "swim_mv": G5Art.special_col(def, frames, "swim_move"),
			"ramp": G5Art.special_col(def, frames, "ramp"),
			# G6 (VIEW6, ART-G6b s3.2): officers / Machine command nodes carry a `command` pose column
			"cmd": frames.find("command"),
			# G6.1 (ANIMA61): infantry animation set columns ({} = none) / ANIMB61 vehicle anim61 selectors
			"a61": inf_cols(frames), "v61": veh_cols(spec, frames),
			# G12 slice 12, third wave (MOTION12): the spin layer ({} = none), cache slot 45
			"spin12": spin12_of(spec, frames),
			# G12 timber (wood12v): the work-cycle columns of a timber gatherer ({} = none); read with w12_of(def)
			"w12": w12_cols(spec, frames)}
		if bool(spec.get("g10", {}).get("anim_board", false)):
			s.g10 = {"hit": frames.find("hit"), "flight": frames.find("flight"), "gunship": frames.find("gunship"), "run": [frames.find("run_0"), frames.find("run_3")],
				"die": [frames.find("die_0"), frames.find("die_1"), frames.find("die_2")], "nvg": int(spec.get("nvg_offset", 0))}
			# G12 slice 12 (ANIM12): a Shadow Coalition sheet that carries the six-phase walk and run, the idle pair and
			# the shouldered fire frame plays them; each set exists once plain and once with the goggles down
			for sfx in ["", "_nvg_down"]:
				var a12 := {}
				for k in [["walk", ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5"]], ["run", ["run_0", "run_1", "run_2", "run_3", "run_4", "run_5"]],
						["idle", ["idle", "idle_0", "idle_1"]], ["fire", ["fire", "fire_s"]]]:
					var cc: Array = []
					for nm in k[1]:
						cc.append(frames.find(String(nm) + sfx))
					if not cc.has(-1):
						a12[k[0]] = cc
				if a12.size() == 4:
					s.g10["a12n" if sfx != "" else "a12"] = a12
			s.wnd = s.g10.hit
		if (s.a61 as Dictionary).has("swalk"):   # EXO7-3 CR 6346: walk cadence matched to ground speed (cycles / s at full speed)
			var g7s = spec.get("g7", {})
			var stl := float(g7s.get("stride_tiles", 0.8)) if g7s is Dictionary else 0.8
			s.a61["swalk_hz"] = float(Content.unit(def).get("speed", 2.0)) / maxf(0.2, stl)
		if s.dep < 0:
			s.dep = G5Art.special_col(def, frames, "deployed")
		s["blk"] = _a61_block(s, spec, frames)
		if (s.blk as Dictionary).is_empty():
			s["blk"] = _v61_block(s, frames)  # G6.1 (ANIMC61): vehicle anim61 columns packed the same way
	_uspec[def] = s
	return s


## G6.1 (ANIMA61-2) atlas budget: an infantry sheet with the anim61 set uploads as ONE packed image (one atlas page,
## so a unit never switches texture between frames). Block A = the original columns [0, base) x 8 rows. Block B = the
## anim61 columns still needed, rows R5_ROWS only (rows 2 / 6 / 7 are drawn mirrored from 0 / 4 / 3), as frame cells
## packed 8 per column right of block A. walk_0 / walk_3 / fire_s / idle_0 are the original walk_a / walk_b / fire /
## idle (identity copies in tools/art/g61_anim.gd), so a61 points at those columns instead. Sheets marked rebuilt12
## (drawn from a model) are not identity copies (fire_s is the crew's second shot), so they keep their own columns.
## Returns {} (whole sheet uploaded, as before) or {b, lut, nb, keep}. Rewrites s.a61 in place.
static func _a61_block(s: Dictionary, spec: Dictionary, frames: Array) -> Dictionary:
	var a: Dictionary = s.a61
	var an = spec.get("anim61")
	if a.is_empty() or not (an is Dictionary) or not an.has("base"):
		return {}
	var b := int(an.base)
	if not spec.has("rebuilt12"):   # REBUILD12 sheets: every column is its own render of the model, there are no identity copies
		for al in [["walk", 0, "walk_a"], ["walk", 3, "walk_b"], ["idle", 0, "idle"]]:
			var src := frames.find(al[2])
			if src >= 0 and src < b:
				(a[al[0]] as Array)[al[1]] = src
		var fsrc := frames.find("fire")
		if fsrc >= 0 and fsrc < b:
			a["fire_s"] = fsrc
	var keep: Array = []
	for v in flat_cols(a):
		if int(v) >= b and not keep.has(int(v)):
			keep.append(int(v))
	if int(s.wnd) >= b and not keep.has(int(s.wnd)):
		keep.append(int(s.wnd))
	keep.sort()
	if keep.is_empty():
		return {}
	var lut := PackedInt32Array()
	lut.resize(frames.size())
	lut.fill(-1)
	for j in keep.size():
		lut[keep[j]] = j
	# block B = keep x 5 stored rows as frame cells, packed 8 cells per column right of block A (one image, one page)
	var nb := ceili(float(keep.size() * R5_ROWS.size()) / 8.0)
	return {"b": b, "lut": lut, "nb": nb, "keep": keep, "mirror": 1}


## G6.1 (ANIMC61): vehicle anim61 block: every column from the first ANIMB61 column on (track_1 / 2, recoil, damaged,
## bank, burner, pulse, walker cycle, hull-only) is packed; rows mirror only on a left/right symmetric sheet
## (mirror -1 = decided from the art, see _mirror_ok); bank_l / bank_r swap when mirrored (the roll flips too).
static func _v61_block(s: Dictionary, frames: Array) -> Dictionary:
	var v: Dictionary = s.v61
	if v.is_empty():
		return {}
	var cols: Array = []
	for k in v:
		if k == "turret" or v[k] is float:   # G12 slice 12: move12_tile / fire12_s / reload12_s / kick12 are numbers, not columns
			continue
		for c in (v[k] if v[k] is Array else [v[k]]):
			var ci := int(c)
			if ci >= 0 and ci < frames.size() and not ["idle", "move", "fire"].has(String(frames[ci])):
				cols.append(ci)
	if cols.is_empty():
		return {}
	var b: int = cols.min()
	var keep: Array = range(b, frames.size())
	var swap := {}
	if v.has("bank_l") and v.has("bank_r"):
		swap[int(v.bank_l)] = int(v.bank_r)
		swap[int(v.bank_r)] = int(v.bank_l)
	# G13 slice 7: "own_rows": the owner approved each heading of the redrawn units, so none is replaced by a mirrored one
	var own := s.get("spec") is Dictionary and bool((s.spec as Dictionary).get("own_rows", false))
	return {"b": b, "keep": keep, "mirror": 0 if own else -1, "swap": swap}


## G6.1 (ANIMC61): opaque-pixel overlap of flip(row r0) vs row r1 (column 0) for the three mirrored pairs.
static func mirror_iou(raw: Image, fw: int, fh: int) -> float:
	var both := 0
	var any := 0
	for pr in [[0, 2], [4, 6], [3, 7]]:
		var y0: int = int(pr[0]) * fh
		var y1: int = int(pr[1]) * fh
		for y in fh:
			for x in fw:
				var p := raw.get_pixel(fw - 1 - x, y0 + y).a > 0.0
				var q := raw.get_pixel(x, y1 + y).a > 0.0
				both += int(p and q)
				any += int(p or q)
	return float(both) / float(maxi(1, any))


## G6.1 (ANIMC61) atlas budget: layout of block B. Each stored (column, row) cell is cropped to its opaque rect and
## shelf-packed (columns of cells, widest first) right of block A inside the sheet height. Tables per col * 8 + row
## (all 8 rows; mirrored rows point at their stored source): tb = source position relative to the image origin
## (x < 0 = not stored), sz = draw size (negative x = draw mirrored), off = draw offset from the ground point.
## G12 slice 12 (ANIM12): sheets gain up to 17 columns, so no packed image is wider than max_w (IMG_W: one regular
## 2048 page with its 2 px pad). Block A keeps the first floor(max_w / fw) columns; its other columns become cropped
## cells too (all rows, never mirrored). Cells that would pass max_w spill onto further images (index 1, 2, ...),
## each fh * rows high. Extra results: b = block-A end column actually stored whole (<= blk.b), ws = image widths,
## pg = image index per col * 8 + row. max_w = 1 << 30 gives the pre-slice-12 single-image layout (memory reports).
const IMG_W := 2046
## G12 slice 12 (HD12): gap > 0 (hi-def sheets) leaves `gap` transparent pixels round every cell and the image edge,
## crops cells to even rects (so halved coordinates stay whole pixels) and ba_force = 0 stores every column as a cell,
## so filtered, mipmapped sampling never pulls in a neighbour. gap = 0 is the layout above, unchanged.
static func pack_layout(raw: Image, s: Dictionary, max_w: int = IMG_W, gap: int = 0, ba_force: int = -1) -> Dictionary:
	var blk: Dictionary = s.blk
	var fw := int(s.fw)
	var fh := int(s.fh)
	var b := int(blk.b)
	var ba := mini(b, maxi(1, max_w / maxi(1, fw))) if ba_force < 0 else mini(b, ba_force)
	var mm := int(blk.get("mirror", 1))
	# G12 slice 6: a four-facing sheet (Shadow Coalition) stores four rows; nothing is mirrored and heading row r
	# draws stored row ArtCatalog.unit_sheet_row(r, 4)
	var four: bool = s.get("spec") is Dictionary and int((s.spec as Dictionary).get("facings", 8)) == 4
	# G12 timber (wood12pv3): a sheet with w12 layers never mirrors (its layers are drawn unmirrored)
	# (orch: a Dictionary compared with false is a script error in Godot 4 and broke the timber vehicles' hi-def sheets)
	var w12v = (s.spec as Dictionary).get("w12") if s.get("spec") is Dictionary else null
	var w12: bool = w12v is Dictionary or (w12v is bool and bool(w12v))
	var mirror: bool = not four and not w12 and (mm == 1 or (mm < 0 and mirror_iou(raw, fw, fh) >= MIRROR_IOU))
	var rows: Array = [0, 1, 2, 3] if four else (R5_ROWS if mirror else [0, 1, 2, 3, 4, 5, 6, 7])
	var all_rows: Array = [0, 1, 2, 3] if four else [0, 1, 2, 3, 4, 5, 6, 7]
	var keep: Array = blk.keep
	var cells: Array = []
	for col in range(ba, b) + keep:
		for r in (all_rows if int(col) < b else rows):
			var ur := raw.get_region(Rect2i(int(col) * fw, int(r) * fh, fw, fh)).get_used_rect()
			if ur.size.x <= 0 or ur.size.y <= 0:
				ur = Rect2i(0, 0, 1, 1)
			if gap > 0:   # HD12: even crop rect inside the cell
				var ex0 := ur.position.x & ~1
				var ey0 := ur.position.y & ~1
				ur = Rect2i(ex0, ey0, mini(fw, (ur.end.x + 1) & ~1) - ex0, mini(fh, (ur.end.y + 1) & ~1) - ey0)
			cells.append([ur.size.x, ur.size.y, int(col), int(r), ur.position.x, ur.position.y])
	cells.sort_custom(func(p, q): return int(p[0]) > int(q[0]) or (int(p[0]) == int(q[0]) and int(p[2]) * 8 + int(p[3]) < int(q[2]) * 8 + int(q[3])))
	var hh := fh * (4 if four else 8) + 2 * gap
	var x := ba * fw + gap
	var y := gap
	var colw := 0
	var im := 0
	var ws: Array = []
	var at := {}
	for cl in cells:
		if y + int(cl[1]) + gap > hh:
			x += colw + gap
			y = gap
			colw = 0
		if y == gap and x > gap and x + int(cl[0]) + gap > max_w:   # spill: this column starts the next image
			ws.append(x)
			im += 1
			x = gap
			colw = 0
		at[int(cl[2]) * 8 + int(cl[3])] = [x, y, int(cl[4]), int(cl[5]), int(cl[0]), int(cl[1]), im]
		y += int(cl[1]) + gap
		colw = maxi(colw, int(cl[0]))
	ws.append(x + colw + gap)
	var n := int(s.n)
	var tb := PackedVector2Array()
	tb.resize(n * 8)
	tb.fill(Vector2(-1, -1))
	var sz := PackedVector2Array()
	sz.resize(n * 8)
	var off := PackedVector2Array()
	off.resize(n * 8)
	var pg := PackedInt32Array()
	pg.resize(n * 8)
	var pv: Vector2 = s.pivot
	var swap: Dictionary = blk.get("swap", {})
	for col in range(ba, b) + keep:
		for row in 8:
			var fl: bool = mirror and RFLIP[row] and int(col) >= b
			var sc: int = int(swap.get(int(col), int(col))) if fl else int(col)
			var sr: int = int(R5_ROWS[int(R5[row])]) if fl else (ArtCatalog.unit_sheet_row(row, 4) if four else row)
			var a = at.get(sc * 8 + sr)
			if a == null:
				continue
			var k := int(col) * 8 + row
			tb[k] = Vector2(a[0], a[1])
			pg[k] = int(a[6])
			if fl:
				sz[k] = Vector2(-float(a[4]), float(a[5]))
				off[k] = Vector2(pv.x - float(a[2]) - float(a[4]), -pv.y + float(a[3]))
			else:
				sz[k] = Vector2(float(a[4]), float(a[5]))
				off[k] = Vector2(-pv.x + float(a[2]), -pv.y + float(a[3]))
	return {"w": int(ws[0]), "ws": ws, "b": ba, "pg": pg, "at": at, "tb": tb, "sz": sz, "off": off, "mirror": mirror, "h": hh}


## G6.1 (ANIMC61): block-B layout of one sheet file (cached in the def spec; depends only on the untinted art).
static func layout_of(file: String, raw: Image, s: Dictionary, gap: int = 0, ba_force: int = -1) -> Dictionary:
	if not s.has("lay"):
		s["lay"] = {}
	var lc: Dictionary = s.lay
	if not lc.has(file):
		lc[file] = pack_layout(raw, s, IMG_W, gap, ba_force)
	return lc[file]


## G6.1: (column, row) cell of block B for kept index j and stored-row index r (block B starts at column b).
static func cell_of(b: int, j: int, r: int) -> Vector2i:
	var cell := j * 5 + r
	return Vector2i(b + cell / 8, cell % 8)


static func _tint(img: Image, m: Image, col: Color) -> void:
	# same formula as ArtCatalog._sheet (team colour on the mask, shaded by the base red channel); view12: byte table
	ArtCatalog.tint_bytes(img, m, ArtCatalog.tint_lut(col))


## The per-pixel tint _tint replaced (view12), kept as the reference tests/test_view12_close compares against.
static func _tint_px(img: Image, m: Image, col: Color) -> void:
	if m == null or m.get_size() != img.get_size():
		return
	for y in img.get_height():
		for x in img.get_width():
			if m.get_pixel(x, y).a > 0.0:
				var bc := img.get_pixel(x, y)
				var k := 0.45 + bc.r * 0.9
				img.set_pixel(x, y, Color(col.r * k, col.g * k, col.b * k, bc.a).clamp())


## G6.1: the packed atlas image of a split infantry sheet: block A (original columns, 8 rows) then block B cells
## (anim61 columns, 5 stored rows), tinted per team (only kept pixels; not cached in ArtCatalog's whole-sheet tint
## cache). null when the files are missing / too small.
static func split_image(file: String, mask: String, team: Color, s: Dictionary) -> Image:
	var imgs := split_images(file, mask, team, s)
	return imgs[0] if not imgs.is_empty() else null


## G12 slice 12: every packed image of a split sheet (index 0 = block A + the first block-B cells, then the spill
## images of pack_layout), tinted per team. [] when the files are missing / too small.
static func split_images(file: String, mask: String, team: Color, s: Dictionary) -> Array:
	return split_raw(file, ArtCatalog._image(file), ArtCatalog._image(mask) if mask != "" else null, team, s)


## split_images on images already in hand (HD12: the hi-def sheet, joined with any enlarged side-sheet columns).
## gap / ba_force as pack_layout; with gap > 0 every image is even-sized and its clear pixels take their neighbours'
## colour (Image.fix_alpha_edges), so filtering and mipmaps do not darken the edges.
static func split_raw(file: String, raw: Image, m: Image, team: Color, s: Dictionary, gap: int = 0, ba_force: int = -1) -> Array:
	var fw := int(s.fw)
	var fh := int(s.fh)
	var nrows := 4 if s.get("spec") is Dictionary and int((s.spec as Dictionary).get("facings", 8)) == 4 else 8   # G12 slice 6
	if raw == null or raw.get_width() < fw * int(s.n) or raw.get_height() < fh * nrows:
		return []
	if m != null and m.get_size() != raw.get_size():
		m = null
	var lay := layout_of(file, raw, s, gap, ba_force)  # G6.1 (ANIMC61): cropped, shelf-packed cells
	return split_with(raw, m, ArtCatalog.tint_lut(team), s, lay, gap)


## split_raw's packing and tint with the layout and tint table in hand (view12: also run on a worker thread, where
## nothing shared may be written: it reads s.fw / s.fh / s.spec only).
static func split_with(raw: Image, m: Image, lut: PackedByteArray, s: Dictionary, lay: Dictionary, gap: int) -> Array:
	var fw := int(s.fw)
	var fh := int(s.fh)
	var nrows := 4 if s.get("spec") is Dictionary and int((s.spec as Dictionary).get("facings", 8)) == 4 else 8
	var b := int(lay.b)
	var ih := int(lay.get("h", fh * nrows))
	var imgs: Array = []
	var mis: Array = []
	for w in lay.ws:
		var iw := maxi(1, int(w))
		if gap > 0:
			iw += iw & 1
		imgs.append(Image.create(iw, ih, false, raw.get_format()))
		mis.append(Image.create(iw, ih, false, m.get_format()) if m != null else null)
	if b > 0:
		(imgs[0] as Image).blit_rect(raw, Rect2i(0, 0, b * fw, fh * nrows), Vector2i(gap, gap))
		if m != null:
			(mis[0] as Image).blit_rect(m, Rect2i(0, 0, b * fw, fh * nrows), Vector2i(gap, gap))
	var at: Dictionary = lay.at
	for key in at:
		var a: Array = at[key]
		var sr := Rect2i((int(key) / 8) * fw + int(a[2]), (int(key) % 8) * fh + int(a[3]), int(a[4]), int(a[5]))
		(imgs[int(a[6])] as Image).blit_rect(raw, sr, Vector2i(int(a[0]), int(a[1])))
		if m != null:
			(mis[int(a[6])] as Image).blit_rect(m, sr, Vector2i(int(a[0]), int(a[1])))
	for i in imgs.size():
		ArtCatalog.tint_bytes(imgs[i], mis[i], lut)
		if gap > 0:
			(imgs[i] as Image).fix_alpha_edges()
	return imgs


## G6.1: atlas page / source rect / mirror flag of column fi, sheet row `row` for a cache_unit entry c
## (sets out_page, out_src, out_flip). Columns of block B map through the lut; rows 2/6/7 mirror rows 0/4/3.
## A thing that turns keeps its last picture until the one of the new row is read (Cut13.pick).
func frame_src(c: Array, fi: int, row: int) -> void:
	var fsz := Vector2(c[4], c[5])
	if c.size() > 46:   # G13 slice 8: a sheet read frame by frame
		fi = cut.pick(c, fi, row, Cut13.LAST)
		row = cut.row_out
		if fi < 0:
			out_page = -1
			return
	if fi >= int(c[35]):
		var tb: PackedVector2Array = c[38]
		var k := fi * 8 + row
		if k < tb.size() and tb[k].x >= 0.0:
			var dz: Vector2 = (c[39] as PackedVector2Array)[k]
			out_page = c[33] if c.size() <= 43 or (c[43] as PackedInt32Array).is_empty() else (c[43] as PackedInt32Array)[k]   # G12 slice 12: spill images
			out_src = Rect2(tb[k], Vector2(absf(dz.x), dz.y))
			out_flip = dz.x < 0.0
			out_doff = (c[40] as PackedVector2Array)[k]
			out_dsz = dz
			# unflipped offset of the same cell (callers that cannot draw mirrored)
			out_off = Vector2(-out_doff.x - out_src.size.x, out_doff.y) if out_flip else out_doff
			return
		if int(c[35]) == 0 and fi != 0:   # HD12: a hi-def sheet keeps no block A; fall back to column 0's cell
			frame_src(c, 0, row)
			return
		fi = 0
	out_page = c[2]
	out_src = Rect2((c[3] as Vector2) + Vector2(fi, ArtCatalog.unit_sheet_row(row, int(c[41]))) * fsz, fsz)
	out_flip = false
	out_off = c[6]
	out_doff = c[6]
	out_dsz = fsz


## G6.1 (ANIMA61): column of frame `name` in def's sheet (-1 = none). Frame-selection API for ANIMB61 / VFX61.
func frame_col(def: String, name: String) -> int:
	var s := _unit_spec(def)
	if s.is_empty():
		return -1
	return (s.spec.get("frames", []) as Array).find(name)


## G6.1: infantry set columns {walk[6], run[6], crouch, prone, crawl[2], fire_s, fire_c, fire_p, reload[2], throw[2],
## die[3], wounded, idle[2]}; {} unless every frame is present (tools/art/g61_anim.gd appends them).
static func inf_cols(frames: Array) -> Dictionary:
	var d := {}
	for k in ["walk", "run"]:
		var a: Array = []
		for i in 6:
			a.append(frames.find("%s_%d" % [k, i]))
		d[k] = a
	for k in [["crawl", 2], ["reload", 2], ["throw", 2], ["die", 3], ["idle", 2]]:
		var a: Array = []
		for i in int(k[1]):
			a.append(frames.find("%s_%d" % [k[0], i]))
		d[k[0]] = a
	for k in ["crouch", "prone", "fire_s", "fire_c", "fire_p", "wounded"]:
		d[k] = frames.find(k)
	for k in d:
		if d[k] is Array:
			if (d[k] as Array).has(-1):
				return {}
		elif int(d[k]) < 0:
			return {}
	# EXO7-3 CR 6346 (13.9c-20b): the CN suits' 12-frame walk; only sheets that carry swalk_0..11
	if frames.has("swalk_0"):
		var sw: Array = []
		for i in 12:
			sw.append(frames.find("swalk_%d" % i))
		if not sw.has(-1):
			d["swalk"] = sw
	var g7 := g7_cols(frames)
	for k in g7:
		d["g7_" + k] = g7[k]   # G7 (LOOK7): flat keys (values stay int / Array like the G6.1 set)
	var k8 := k8_cols(frames)
	for k in k8:
		d[k] = k8[k]   # G8 ANIM8: k8_* keys (packed into block B like every other a61 column)
	return d


## G8 (ANIM8, 13.9c-52): blast throw / knock-down / unconscious / wake-up columns (tools/art/g61_anim.gd SET8, joined by
## ArtCatalog from assets/art/g8_anim8/): {k8_launch[2], k8_tum[8], k8_imp[2], k8_bk / k8_fd / k8_sd [breath 0,
## breath 1, twitch], k8_buck[4], k8_wake[6]}; {} unless all present.
const K8_ARR := [["launch", 2], ["tum", 8], ["imp", 2], ["buck", 4], ["wake", 6]]
static func k8_cols(frames: Array) -> Dictionary:
	if not frames.has("k8_tum_0"):
		return {}
	var d := {}
	for k in K8_ARR:
		var a: Array = []
		for i in int(k[1]):
			var c := frames.find("k8_%s_%d" % [k[0], i])
			if c < 0:
				return {}
			a.append(c)
		d["k8_" + String(k[0])] = a
	for v in ["bk", "fd", "sd"]:
		var a: Array = [frames.find("k8_%s_0" % v), frames.find("k8_%s_1" % v), frames.find("k8_%s_t" % v)]
		if a.has(-1):
			return {}
		d["k8_" + v] = a
	return d


## G7 (LOOK7): pose columns appended by tools/art/g61_anim.gd build7 (human soldiers only): {cwalk[4], duck[4], back[2],
## stumble, limp[2], knock, kdown, unc, aid[2], drag[2], carry[2], peek_l, peek_r, cower, drop}; {} unless all present.
const G7_ARR := [["cwalk", 4], ["duck", 4], ["back", 2], ["limp", 2], ["aid", 2], ["drag", 2], ["carry", 2]]
const G7_ONE := ["stumble", "knock", "kdown", "unc", "peek_l", "peek_r", "cower", "drop"]
static func g7_cols(frames: Array) -> Dictionary:
	var d := {}
	for k in G7_ARR:
		var a: Array = []
		for i in int(k[1]):
			var c := frames.find("%s_%d" % [k[0], i])
			if c < 0:
				return {}
			a.append(c)
		d[k[0]] = a
	for k in G7_ONE:
		var c := frames.find(k)
		if c < 0:
			return {}
		d[k] = c
	for k in ["sa_aim", "sa_fire", "aim"]:   # G7 SENTART7 CR 4400: optional Sentinel columns (only sheets that carry them)
		var c := frames.find(k)
		if c >= 0:
			d[k] = c
	return d


## Every column index in an inf_cols dict (nested arrays and the g7 sub-dict included).
static func flat_cols(a: Dictionary) -> Array:
	var out: Array = []
	for k in a:
		var v = a[k]
		if v is Dictionary:
			out.append_array(flat_cols(v))
		elif v is Array:
			out.append_array(v)
		elif v is float:
			continue   # EXO7-3 CR 6346: swalk_hz is a cadence, not a column
		else:
			out.append(int(v))
	return out


## G6.1: ANIMB61 vehicle selectors from vehicles[def].anim61 {track:[names], move:[names], recoil, bank_l, bank_r,
## turret{...}} resolved to columns; unknown names are dropped. {} = none.
static func veh_cols(spec: Dictionary, frames: Array) -> Dictionary:
	var a = spec.get("anim61")
	if not (a is Dictionary) or a.has("base"):
		return {}
	var d := {}
	for k in ["track", "move"]:
		var cols: Array = []
		for n in a.get(k, []):
			if frames.has(n):
				cols.append(frames.find(n))
		if not cols.is_empty():
			d[k] = cols
	for k in ["recoil", "bank_l", "bank_r", "damaged", "burner", "pulse"]:  # G6.1 (ANIMC61): + damaged / burner / pulse
		if frames.has(a.get(k, "")):
			d[k] = frames.find(a[k])
	# G12 slice 12 (ANIM12): column lists idle12 / move12 / fire12 / reload12 (a list missing a name is dropped whole, so a
	# half-drawn set never plays), turn_l12 / turn_r12 (one column), timing floats move12_tile / fire12_s / reload12_s
	for k in ["idle12", "move12", "fire12", "reload12"]:
		var nl = a.get(k)
		if not (nl is Array) or (nl as Array).is_empty():
			continue
		var cols: Array = []
		for n in nl:
			cols.append(frames.find(String(n)))
		if not cols.has(-1):
			d[k] = cols
	var tl := frames.find(String(a.get("turn_l12", "")))
	var tr := frames.find(String(a.get("turn_r12", "")))
	if tl >= 0 and tr >= 0:
		d["turn_l12"] = tl
		d["turn_r12"] = tr
	if d.has("idle12") or d.has("move12") or d.has("fire12"):
		for k in ["move12_tile", "fire12_s", "reload12_s"]:
			if a.get(k) is float or a.get(k) is int:
				d[k] = maxf(0.01, float(a[k]))
	# G12 slice 12, third wave (MOTION12): walker turn-on-the-spot sets (column lists, dropped whole when a name is
	# missing) and the recoil kick (metres, a float like the timings). Every value here stays an int, a float or a list
	# of columns (tests/test_anim61 walks them as columns); the spin layer lives in its own cache slot (c[45]).
	var m12 = a.get("motion12")
	var m12d: Dictionary = m12 if m12 is Dictionary else {}
	for k in ["turnstep12_l", "turnstep12_r"]:
		var nl = a.get(k, m12d.get(k))
		if not (nl is Array) or (nl as Array).is_empty():
			continue
		var cols: Array = []
		for n in nl:
			cols.append(frames.find(String(n)))
		if not cols.has(-1):
			d[k] = cols
	var kk = a.get("kick12", m12d.get("kick12"))
	if kk is float or kk is int:
		d["kick12"] = clampf(float(kk), 0.01, 0.6)
	if a.get("turret") is Dictionary:
		d["turret"] = a.turret
		var hl: Dictionary = (a.turret as Dictionary).get("hull", {})  # G6.1 (ANIMC61): hull-only columns
		d["hull_idle"] = frames.find(String(hl.get("idle", "")))
		d["hull_move"] = frames.find(String(hl.get("move", "")))
	return d


## G12 timber (wood12v; table v2 by wood12pv3): the manifest's "w12" table of a timber gatherer vehicle resolved to
## columns ({} = none, an older table, or a frame name the sheet lacks). Manifest v2 (tools/art/g12_wood_units.gd):
## {v: 2, max, pick, drop, off, park, bare, idle: [names], haul: [names], haul_tile, cut / unload: [[name, lb, lofs, f,
## cb]], rest: [[name, lb, f]], layers: {pages, masks, hd_pages, hd_masks, cells: flat [page, x, y, w, h, ox, oy] per
## layer * 8 + row}, top, drop_at, unload_one}. Returned: the same with every name as its column, rest as {col: [lb, f]}
## and cells as a PackedInt32Array. Kept out of veh_cols (its values must stay columns or floats for tests/test_anim61).
static func w12_cols(spec: Dictionary, frames: Array) -> Dictionary:
	var a = spec.get("w12")
	if not (a is Dictionary) or int(a.get("v", 1)) < 2:
		return {}
	var d := {"max": int(a.get("max", 1)), "pick": float(a.get("pick", 0.35)), "drop": float(a.get("drop", 0.75)),
		"haul_tile": maxf(0.01, float(a.get("haul_tile", 1.5))), "unload_one": bool(a.get("unload_one", true))}
	for k in ["off", "park", "bare"]:
		d[k] = frames.find(String(a.get(k, "")))
		if int(d[k]) < 0:
			return {}
	for k in ["idle", "haul"]:
		var cl: Array = []
		for n in a.get(k, []):
			var ci := frames.find(String(n))
			if ci < 0:
				return {}
			cl.append(ci)
		d[k] = cl
	for k in ["cut", "unload"]:
		var es: Array = []
		for e in a.get(k, []):
			var ci := frames.find(String(e[0]))
			if ci < 0:
				return {}
			es.append([ci, int(e[1]), int(e[2]), int(e[3]), int(e[4])])
		d[k] = es
	var rest := {}
	for e in a.get("rest", []):
		var ci := frames.find(String(e[0]))
		if ci >= 0:
			rest[ci] = [int(e[1]), int(e[2])]
	d["rest"] = rest
	var ly = a.get("layers")
	if ly is Dictionary:
		d["layers"] = {"pages": ly.get("pages", []), "masks": ly.get("masks", []), "hd_pages": ly.get("hd_pages", []),
			"hd_masks": ly.get("hd_masks", []), "cells": PackedInt32Array(ly.get("cells", []))}
	return d


## G12 timber (wood12v): the resolved w12 columns of def ({} = none). See w12_cols; used by presentation/view/wood12_anim.gd.
func w12_of(def: String) -> Dictionary:
	return _unit_spec(def).get("w12", {})


## G12 timber (wood12pv3): layer lid, facing row of timber vehicle def (Wood12Anim.layers), team tinted like the unit
## sheet, its page packed into the atlas the first time (hi-def: the @2x page on the hi-def atlas; the source rect stays
## in normal pixels like every hi-def cell). The layers are drawn unmirrored, so w12 sheets never mirror rows (see
## pack_layout). Sets out_page / out_src / out_off; false when there is nothing to draw.
var _w12c: Dictionary = {}   # "def|page|hd|team" -> [page, origin (normal px)] or []
func resolve_w12(def: String, lid: int, row: int, use_hd: bool, team: Color = Color.WHITE, ck: String = "x") -> bool:
	out_page = -1
	var ly = w12_of(def).get("layers")
	if not (ly is Dictionary) or lid < 0:
		return false
	var cells: PackedInt32Array = ly.cells
	var q := (lid * 8 + clampi(row, 0, 7)) * 7
	if q + 6 >= cells.size() or cells[q] < 0:
		return false
	var pg := cells[q]
	if use_hd and pg >= (ly.hd_pages as Array).size():
		use_hd = false
	if pg >= (ly.pages as Array).size():
		return false
	var key := "%s|%d|%s|%s" % [def, pg, "hd" if use_hd else "n", ck]
	var c = _w12c.get(key)
	if c == null:
		c = []
		var file := String((ly.hd_pages if use_hd else ly.pages)[pg])
		var mask := String((ly.hd_masks if use_hd else ly.masks)[pg]) if pg < (ly.hd_masks if use_hd else ly.masks).size() else ""
		var img: Image = _img(file, mask, team)
		if sh_wait:   # draw12z: building on a worker thread; this layer is not drawn until it lands
			return false
		if img != null:
			var at = hd_atlas if use_hd else atlas
			var ak := "w12|" + key
			var pid: int = at.add(ak, img)
			if pid >= 0:
				var k := HD_K if use_hd else 1
				c = [(HD_BASE + pid) if use_hd else pid, (at.rect_of(ak) as Rect2).position / float(k)]
		_w12c[key] = c
	if (c as Array).is_empty():
		return false
	out_page = c[0]
	out_src = Rect2((c[1] as Vector2) + Vector2(cells[q + 1], cells[q + 2]), Vector2(cells[q + 3], cells[q + 4]))
	out_off = Vector2(cells[q + 5], cells[q + 6])
	return true


## G12 slice 12, third wave (MOTION12 section 3): the spin layer of a unit entry ({} = none). The manifest puts
## "spin12": {file, hd_file, n, part, hz: {idle, move, work}, ramp_s, skip: [frame names]} on the entry (also read from
## anim61.spin12 / anim61.motion12.spin12). Same cell, pivot and facing rows as the unit sheet. Normalised to
## {file, hd_file, n, part, hz: [idle, move, work], ramp_s, skip: [names], skip_cols: [columns], fw, fh, pivot, facings}.
static func spin12_of(spec: Dictionary, frames: Array) -> Dictionary:
	var a = spec.get("anim61")
	var src = spec.get("spin12")
	if not (src is Dictionary) and a is Dictionary:
		src = a.get("spin12")
		if not (src is Dictionary) and a.get("motion12") is Dictionary:
			src = (a.motion12 as Dictionary).get("spin12")
	if not (src is Dictionary) or String(src.get("file", "")) == "" or int(src.get("n", 0)) < 1:
		return {}
	var hz = src.get("hz", {})
	var hza: Array = [0.0, 0.0, 0.0]
	if hz is Dictionary:
		hza = [float(hz.get("idle", 0.0)), float(hz.get("move", hz.get("idle", 0.0))), float(hz.get("work", hz.get("move", hz.get("idle", 0.0))))]
	elif hz is Array and (hz as Array).size() >= 3:
		hza = [float(hz[0]), float(hz[1]), float(hz[2])]
	var skip: Array = src.get("skip", []) if src.get("skip") is Array else []
	var sc: Array = []
	for nm in skip:
		var ci := frames.find(String(nm))
		if ci >= 0:
			sc.append(ci)
	var pv: Array = spec.get("pivot", [0, 0])
	return {"file": String(src.file), "hd_file": String(src.get("hd_file", "")), "n": int(src.n), "part": String(src.get("part", "")),
		"def": String(spec.get("file", "")).get_file().get_basename() if bool(spec.get("cut", false)) else "",   # G13 slice 7: read cell by cell (Cut13)
		"hz": hza, "ramp_s": maxf(0.01, float(src.get("ramp_s", 0.6))), "skip": skip, "skip_cols": sc,
		"fw": int(spec.get("fw", 0)), "fh": int(spec.get("fh", 0)), "pivot": Vector2(float(pv[0]), float(pv[1])),
		"facings": int(spec.get("facings", 8))}


## MOTION12: frame (col, row) of a spin layer (sp12 = spin12_of): untinted (team tint off), packed into the atlas the
## first time. hd: the unit is drawn from its hi-def sheet, so use the layer's hd_file (2x cell) on the hi-def atlas;
## the source rect stays in normal pixels like every hi-def cell (page_src scales it). Sets out_page / out_src /
## out_off; false when the sheet is missing or not the cell size (then nothing is drawn).
var _spc: Dictionary = {}   # "file|hd" -> [page, origin (normal px), fw, fh, -pivot, cols, rows, gutter (normal px)] or []
const SPIN_GAP := 2         # view12: gutter round each spin cell on the normal atlas (nearest filtering; a safety margin)


## view12: a sheet of cols x rows cells (cw x ch px) re-laid with g clear pixels round every cell and the edge.
## fix: spread the edge colours into the clear pixels (filtered pages), as the hi-def unit sheets do.
static func gutter_sheet(img: Image, cw: int, ch: int, cols: int, rows: int, g: int, fix: bool) -> Image:
	var out := Image.create(cols * (cw + g) + g, rows * (ch + g) + g, false, Image.FORMAT_RGBA8)
	var src := img
	if src.get_format() != Image.FORMAT_RGBA8:
		src = img.duplicate()
		src.convert(Image.FORMAT_RGBA8)
	for r in rows:
		for cl in cols:
			out.blit_rect(src, Rect2i(cl * cw, r * ch, cw, ch), Vector2i(g + cl * (cw + g), g + r * (ch + g)))
	if fix:
		out.fix_alpha_edges()
	return out
func _spin_entry(cd: String, use_hd: bool) -> Array:
	var ck := "%s|cut%d" % [cd, HD_K if use_hd else 1]
	if not _spc.has(ck):
		var e := []
		e.resize(48)
		e[46] = cut.spin_set(cd, HD_K if use_hd else 1)
		e[47] = -1
		_spc[ck] = e
	cut.sync = not norm_async
	return _spc[ck]


## G13 slice 7: can the turning layer of sp12 (spin12_of) be drawn in this heading? When not, it is being read from now on.
func spin_ready(sp12: Dictionary, row: int, use_hd: bool) -> bool:
	var cd := String(sp12.get("def", ""))
	if cd == "" or Cut13.spin_index(cd).is_empty():
		return true
	return cut.any_of(int(_spin_entry(cd, use_hd)[46]), 0, row) >= 0


func resolve_spin(sp12: Dictionary, col: int, row: int, use_hd: bool) -> bool:
	var cd := String(sp12.get("def", ""))
	if cd != "" and not Cut13.spin_index(cd).is_empty():   # G13 slice 7: the cells on the screen, not the whole sheet
		var se := _spin_entry(cd, use_hd)
		var s: Dictionary = cut.sets[int(se[46])]
		var want := posmod(col, (s.frames as Array).size())
		var fi: int = cut.pick(se, want, row)
		if fi < 0:   # another phase of the turn until this one is read
			fi = cut.any_of(int(se[46]), want, row)
		out_page = -1
		if fi < 0:
			return false
		var q := fi * 8 + row
		out_page = s.pg[q]
		out_src = Rect2(s.tb[q], s.sz[q])
		out_off = s.off[q]
		return true
	var file := String(sp12.get("hd_file", "")) if use_hd else String(sp12.get("file", ""))
	if use_hd and file == "":
		file = String(sp12.get("file", ""))
		use_hd = false
	var key := file + ("|hd" if use_hd else "")
	var c = _spc.get(key)
	if c == null:
		c = []
		var k := HD_K if use_hd else 1
		var fw := int(sp12.get("fw", 0))
		var fh := int(sp12.get("fh", 0))
		var nrows := 4 if int(sp12.get("facings", 8)) == 4 else 8
		var gp := HD_GAP if use_hd else SPIN_GAP
		var gimg = null   # draw12z: the gutter sheet, built on a worker thread in a windowed game
		var img: Image = null
		if file != "" and norm_async and static_async and fw > 0 and not _gut.has(key):
			_sh_job("gut|" + key, file, "", Color.WHITE, true, [fw * k, fh * k, nrows, gp, use_hd, key])
			sh_waits += 1
			out_page = -1
			return false
		if _gut.has(key):
			gimg = _gut[key]
			img = ArtCatalog._imgs.get(file)
		elif file != "":
			var t := Time.get_ticks_usec()
			var had := ArtCatalog._imgs.has(file)
			img = ArtCatalog._image(file)
			if not had:
				steps.sh_inline = int(steps.get("sh_inline", 0)) + 1
				steps.sh_inline_us = int(steps.get("sh_inline_us", 0)) + Time.get_ticks_usec() - t
		if img != null and fw > 0 and fh > 0 and img.get_width() >= fw * k and img.get_height() >= fh * k * nrows:
			var ak := "spin|" + file
			var at = hd_atlas if use_hd else atlas
			# view12: cells re-laid with a clear gutter (hi-def: HD_GAP, edge colour spread; normal: SPIN_GAP), so
			# filtered, mipmapped sampling at far zoom never pulls in the next cell's colour
			var cols := img.get_width() / (fw * k)
			if not (gimg is Image):
				gimg = gutter_sheet(img, fw * k, fh * k, cols, nrows, gp, use_hd)
			var pg: int = at.add(ak, gimg)
			_gut.erase(key)
			if pg >= 0:
				var org: Vector2 = (at.rect_of(ak) as Rect2).position / float(k)
				c = [(HD_BASE + pg) if use_hd else pg, org, fw, fh, -(sp12.get("pivot", Vector2.ZERO) as Vector2),
					cols, nrows, gp / k]
		_spc[key] = c
	if (c as Array).is_empty():
		out_page = -1
		return false
	out_page = c[0]
	var r := ArtCatalog.unit_sheet_row(row, int(sp12.get("facings", 8)))
	var g := int(c[7])
	out_src = Rect2((c[1] as Vector2) + Vector2(g + posmod(col, maxi(1, mini(int(c[5]), int(sp12.get("n", 1))))) * (int(c[2]) + g),
		g + clampi(r, 0, int(c[6]) - 1) * (int(c[3]) + g)), Vector2(c[2], c[3]))
	out_off = c[4]
	return true


## G6.1 (ANIMC61): separate turret sheet (vehicles[def].anim61.turret: mbt / ifv) tinted per team, in the atlas.
## Returns [page, origin, fw, fh, -pivot] or [] when the sheet is missing. Cached per (file, team key).
var _tur: Dictionary = {}
func turret_src(tt: Dictionary, team: Color, ck: String) -> Array:
	var key := String(tt.get("file", "")) + "|" + ck
	var r = _tur.get(key)
	if r != null:
		return r
	r = []
	var pg := atlas.page_of(key)
	if pg < 0 and String(tt.get("file", "")) != "":
		var img: Image = _img(String(tt.file), String(tt.get("mask", "")), team)
		if sh_wait:   # draw12z: building on a worker thread; no turret drawn for these frames, asked again next frame
			return []
		if img != null and img.get_width() >= int(tt.fw) and img.get_height() >= int(tt.fh) * int(tt.get("facings", 8)):
			pg = atlas.add(key, img)
	if pg >= 0:
		var pv: Array = tt.get("pivot", [0, 0])
		r = [pg, atlas.rect_of(key).position, int(tt.fw), int(tt.fh), -Vector2(float(pv[0]), float(pv[1]))]
	_tur[key] = r
	return r


## B-333: the body of a carrier at damage level `lvl` (FFV.hurt_at), sheet column fi and row `row`: the frame the unit is drawn with, plus the same layer
## the bunker lays on it. Sets out_page / out_src / out_off like resolve_sheet; false when there is no such picture (the whole frame stays).
func resolve_hurt(def: String, fi: int, row: int, lvl: int, use_hd: bool, team: Color) -> bool:
	var spec: Dictionary = _unit_spec(def).get("spec", {})
	var k := HD_K if use_hd else 1
	var key := "%s|%d|%d|%d|%d|%s" % [def, lvl, fi, row, k, team.to_html()]
	if not _hurt_page.has(key):
		_hurt_page[key] = _hurt_add(FFV._hurt_body(spec, String(spec.frames[fi]), fi, row, k, FFV.HURT_LEVELS[lvl], team))
	if int(_hurt_page[key]) < 0:
		return false
	out_page = _hurt_page[key]
	out_src = Rect2(0, 0, int(spec.fw), int(spec.fh))
	out_off = -Vector2(float(spec.pivot[0]), float(spec.pivot[1]))
	return true


## The page of one of its fires (FFV.fire_pics), placed on the same pivot.
func resolve_fire(def: String, fire: Dictionary) -> void:
	var tex: Texture2D = fire.tex
	if not _hurt_page.has(tex):
		_hurt_page[tex] = _hurt_add(tex)
	var pv: Array = _unit_spec(def).spec.pivot
	out_page = _hurt_page[tex]
	out_src = Rect2(Vector2.ZERO, fire.size)
	out_off = (fire.at as Vector2) - Vector2(float(pv[0]), float(pv[1]))


var kit_books := {}   # G13 slice 7: package_look13.gd's kept pushes; they name pages of this object
var kit_gen := -1


## G13 slice 7: the page of a package kit's picture (package_look13.gd), drawn whole like the pictures above.
func kit_page(tex: Texture2D) -> int:
	var p = _hurt_page.get(tex)
	if p == null:
		p = _hurt_add(tex)
		_hurt_page[tex] = p
	return p


## G13 slice 7: is the picture of cache entry c the hi-def one (2) or the normal one (1)? c[44] alone does not say: Cut13 marks every entry as hi-def.
func density(c: Array) -> int:
	if c.size() > 46:
		return int(cut.sets[int(c[46])].k)
	return int(c[44]) if c.size() > 44 else 1


func _hurt_add(tex: Texture2D) -> int:
	if tex == null:
		return -1
	hurt_tex.append(tex)
	return HURT_BASE + hurt_tex.size() - 1


## Atlas key for a texture (fallback / decor textures); adds its image on first use.
func tex_slot(tex: Texture2D) -> String:
	var rid := tex.get_rid().get_id()
	var key = _tex_keys.get(rid)
	if key == null:
		key = "tex:%d" % rid
		atlas.add(key, tex.get_image())
		_tex_keys[rid] = key
	return key


func _fallback(e: Dictionary, team: Color) -> void:
	var d: Dictionary = ViewUtil.fallback_sprite(e, team)
	var tex = d.get("texture")
	if tex == null:
		out_page = -1
		return
	var key := tex_slot(tex)
	out_page = atlas.page_of(key)
	out_src = atlas.rect_of(key)
	out_off = d.get("offset", Vector2.ZERO)


## Unit: cache [def, owner, page, origin, fw, fh, pivot, fire, walk, wa, wb, mv, is_air, deployed, work, unload,
## squad_alive (0 = full sheet), wounded, tactical, carry, dive, parked, landed, air anim cols, move anim cols, anim fps,
## wake, swim, swim_move, ramp, command (G6 officer pose, index 30), G6.1 infantry set cols (31, {} = none),
## G6.1 vehicle anim61 cols (32, {} = none), G6.1 split block B: page (33, -1 = none), origin (34), base column (35,
## NO_BLK = none), column lut (36), block-B cell columns (37), block-B src table col * 8 + row (38), size table (39), offset table (40), sheet facings (41), G10 pose columns (42),
## spill page per cell (43), HD12 pixel density of the packed sheet (44: 1 normal, HD_K hi-def; pages >= HD_BASE),
## MOTION12 spin layer (45: spin12_of, {} = none)]
## (page -2 = fallback; frame index -1 = the sheet has no such column).
func cache_unit(e: Dictionary, team: Color, ck: String) -> Array:
	var def := String(e.def)
	var s := _unit_spec(def)
	var alive := int(e.get("squad_alive", 0))
	var c: Array = [def, int(e.owner), -2, Vector2.ZERO, 0, 0, Vector2.ZERO, 0, false, 0, 0, 0, G3View.is_air_entity(e), -1, -1, -1,
		alive, -1, -1, -1, -1, -1, -1, [], [], 8.0, {}, -1, -1, -1, -1, {}, {},
		-1, Vector2.ZERO, NO_BLK, PackedInt32Array(), 1, PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), 8, {},
		PackedInt32Array(), 1, {}]
	if not s.is_empty():
		c[41] = int(s.spec.get("facings", 8))
		if s.spec.has("damage"):
			hurt_defs[def] = true   # B-333
		var sh: Dictionary = G5Art.squad_sheet(s.spec, alive)  # G5: alive_sheets[n] for a reduced squad
		var key: String = String(sh.file) + "|" + ck
		var split := not (s.get("blk", {}) as Dictionary).is_empty()
		# G12 slice 12 (HD12): the hi-def sheet; a reduced squad uses its own alive_sheets[n].hd when the manifest has one
		# (crew12 close-out), else the normal sheet
		var hs := hd_spec(s) if String(sh.file) == String(s.file) else hd_alive_spec(s, sh)
		cut.sync = not norm_async
		var hpg: int = cut.fill(c, def, team, ck, HD_K if hd else 1) if Cut13.has(def) else (_cache_hd(c, hs, team, ck) if hd and not hs.is_empty() else -1)
		var pg := hpg if hpg >= 0 else atlas.page_of(key)
		if hpg < 0 and pg < 0 and norm_async and not _nm_failed.has(key):
			# view12e: the sheet builds on a worker thread. Meanwhile the unit's previous entry when only its squad size
			# changed (same type and colour, one picture late), else a stand-in entry (re-cached every frame)
			_nm_job(key, sh, s, team)
			var old = _ec.get(int(e.id))
			if old is Array and (old as Array).size() > 44 and String(old[0]) == def and int(old[1]) == int(e.owner) and int(old[2]) >= 0:
				return old
			c[16] = PENDING
			standins += 1
			_ec[int(e.id)] = c
			return c
		var t_in := Time.get_ticks_usec()
		if hpg >= 0:
			pass
		elif pg < 0 and split:
			# G6.1 (ANIMA61-2): block A under the usual key, block B (anim61 set, 5 rows, banded) under key|a61
			# G12 slice 12: spill images (sheets past IMG_W) under key|s1, key|s2, ...
			var simgs := split_images(String(sh.file), String(sh.get("mask", "")), team, s)
			if not simgs.is_empty():
				pg = atlas.add(key, simgs[0])
				for si in range(1, simgs.size()):
					atlas.add(key + "|s%d" % si, simgs[si])
			steps.inline += 1
			steps.inline_us += Time.get_ticks_usec() - t_in
		elif pg < 0:
			var img: Image = ArtCatalog._sheet(String(sh.file), String(sh.get("mask", "")), team)
			if img != null and img.get_width() >= int(s.fw) * maxi(1, int(s.n)) and img.get_height() >= int(s.fh) * int(c[41]):
				pg = atlas.add(key, img)
			steps.inline += 1
			steps.inline_us += Time.get_ticks_usec() - t_in
		if pg >= 0 and split and hpg < 0:
			# G6.1 (ANIMC61): block-B tables from the sheet's packed layout (cropped cells, mirrored rows)
			var blk: Dictionary = s.blk
			var lay: Dictionary = (s.get("lay", {}) as Dictionary).get(String(sh.file), {})
			if lay.is_empty() and ArtCatalog._image(String(sh.file)) != null:
				lay = layout_of(String(sh.file), ArtCatalog._image(String(sh.file)), s)
			if not lay.is_empty():
				var org: Vector2 = atlas.rect_of(key).position
				c[33] = pg
				c[34] = org
				c[35] = int(lay.get("b", blk.b))   # G12 slice 12: block A may end before blk.b (its other columns are cells)
				c[36] = blk.get("lut", PackedInt32Array())
				c[37] = int(blk.get("nb", 0))
				# owner bug 2026-10-26 (units flicker / vanish): packed arrays are SHARED on assignment, so adding org in
				# place shifted the cached per-sheet layout again on every later cache build (other team, squad size,
				# rebuild) and the frames drifted into empty atlas space. Copy before offsetting.
				var tb: PackedVector2Array = (lay.tb as PackedVector2Array).duplicate()
				var nim := (lay.get("ws", [0]) as Array).size()
				var orgs: Array = [org]
				var pgs: Array = [pg]
				for si in range(1, nim):   # G12 slice 12: spill images: own atlas slot (page, origin) each
					orgs.append(atlas.rect_of(key + "|s%d" % si).position)
					pgs.append(atlas.page_of(key + "|s%d" % si))
				var lpg: PackedInt32Array = lay.get("pg", PackedInt32Array())
				var cpg := PackedInt32Array()
				if nim > 1:
					cpg.resize(tb.size())
				for k in tb.size():
					if tb[k].x >= 0.0:
						var ii := int(lpg[k]) if k < lpg.size() else 0
						tb[k] += orgs[ii]
						if nim > 1:
							cpg[k] = int(pgs[ii])
				c[38] = tb
				c[43] = cpg
				c[39] = lay.sz
				c[40] = lay.off
		if pg >= 0:
			c[2] = pg
			c[3] = c[34] if hpg >= 0 else atlas.rect_of(key).position
			c[4] = int(s.fw)
			c[5] = int(s.fh)
			c[6] = -(s.pivot as Vector2)
			c[7] = int(s.fire)
			c[8] = bool(s.walk)
			c[9] = int(s.wa)
			c[10] = int(s.wb)
			c[11] = int(s.mv)
			c[13] = int(s.get("dep", -1))
			c[14] = int(s.get("work", -1))
			c[15] = int(s.get("unl", -1))
			c[17] = int(s.wnd)
			c[18] = int(s.tac)
			c[19] = int(s.carry)
			c[20] = int(s.dive)
			c[21] = int(s.park)
			c[22] = int(s.land)
			c[23] = s.anim_air
			c[24] = s.anim_move
			c[25] = float(s.fps)
			c[26] = s.wake
			c[27] = int(s.swim)
			c[28] = int(s.swim_mv)
			c[29] = int(s.ramp)
			c[30] = int(s.get("cmd", -1))
			c[31] = s.get("a61", {})
			c[32] = s.get("v61", {})
			c[42] = s.get("g10", {})
			c[45] = s.get("spin12", {})
	_ec[int(e.id)] = c
	return c


## G10 sheets use a short pose set. The snapshot supplies lighting, flight and damage state.
static func coalition_pose(c: Array, flags: int, nvg_down: bool, running: bool, t: float, id: int) -> int:
	var poses: Dictionary = c[42]
	var frame := 0
	var phase := int(t * (9.0 if running else 6.0) + id * 0.37) & 1
	if flags & (RenderSnap.FLAG_WOUNDED | RenderSnap.FLAG_RECENT_HIT):
		frame = int(poses.hit)
	elif flags & RenderSnap.FLAG_UNLOAD and flags & RenderSnap.FLAG_LANDED and int(c[15]) >= 0:
		frame = int(c[15])
	elif flags & RenderSnap.FLAG_FIRING:
		frame = int(c[7])
	elif flags & RenderSnap.FLAG_WEAPONS_OPEN and int(poses.gunship) >= 0:
		frame = int(poses.gunship)
	elif int(poses.flight) >= 0 and not (flags & RenderSnap.FLAG_LANDED):
		frame = int(poses.flight)
	elif flags & RenderSnap.FLAG_MOVING and bool(c[8]):
		var run_col := int(poses.run[phase])
		frame = run_col if running and run_col >= 0 else int(c[9 + phase])
	# G12 slice 12 (ANIM12): the full sets, when the sheet has them (plain and goggles-down copies are separate columns)
	var a12 = poses.get("a12n" if nvg_down else "a12")
	if a12 is Dictionary and not (flags & (RenderSnap.FLAG_WOUNDED | RenderSnap.FLAG_RECENT_HIT)) \
			and not (flags & RenderSnap.FLAG_WEAPONS_OPEN and int(poses.gunship) >= 0) and int(poses.flight) < 0:
		if flags & RenderSnap.FLAG_FIRING:
			return int(a12.fire[int(t * 8.0) & 1])   # shouldered, then the recoil frame
		if flags & RenderSnap.FLAG_MOVING and bool(c[8]):
			return int(a12.run[int(t * 12.0 + id * 0.37) % 6]) if running else int(a12.walk[int(t * 8.0 + id * 0.37) % 6])
		if not (flags & RenderSnap.FLAG_UNLOAD):
			return int(a12.idle[int(t * 2.0 + fmod(id * 0.37, 1.0)) % 3])   # breathes; every soldier starts on the rest frame
	return maxi(0, frame) + (int(poses.nvg) if nvg_down else 0)


## Resolves a unit's current frame. anim_t = MatchView.anim_time().
func resolve_unit(e: Dictionary, team: Color, ck: String, anim_t: float) -> void:
	var c = _ec.get(int(e.id))
	if c == null or c[0] != e.def or c[1] != int(e.owner) or c[16] != int(e.get("squad_alive", 0)):
		c = cache_unit(e, team, ck)
	if int(c[2]) == -2:
		_fallback(e, team)
		return
	var fi := 0
	if int(e.get("firing", 0)) > 0:
		fi = int(c[7])
	elif bool(e.get("deployed", false)) and int(c[13]) >= 0:
		fi = int(c[13])
	elif ArtCatalog.is_working(e) and int(c[14]) >= 0:
		fi = int(c[14])
	elif ArtCatalog.is_unloading(e) and int(c[15]) >= 0:
		fi = int(c[15])
	elif bool(e.get("moving", false)):
		var ph := int(floor(anim_t * 6.0 + int(e.id) * 0.37))
		if bool(c[8]):
			fi = int(c[9]) if ph % 2 == 0 else int(c[10])
		else:
			fi = int(c[11]) if ph % 2 == 0 else 0
	fi = maxi(0, fi)
	var row := ArtCatalog.facing_index(float(e.get("facing", 0.0)))
	frame_src(c, fi, row)
	if out_flip:  # G6.1: mirrored row; callers draw out_src unflipped, so fall back to the stored row 0/4/3 pose
		out_flip = false


## G5 (VIEW5-2): frame (col, row) of an untinted manifest sub-sheet {file, fw, fh, pivot} (ART-NAV
## vehicles[def].wake / .sink). Sets out_page / out_src / out_off; false when the sheet is missing.
func resolve_sheet(spec: Dictionary, col: int, row: int) -> bool:
	var file := String(spec.get("file", ""))
	var c = _shc.get(file)
	if c == null:
		c = []
		var img: Image = _img(file, "", Color.WHITE)
		if sh_wait:   # draw12z: building on a worker thread; asked again next frame
			out_page = -1
			return false
		var fw := int(spec.get("fw", 0))
		var fh := int(spec.get("fh", 0))
		if img != null and fw > 0 and fh > 0 and img.get_width() >= fw and img.get_height() >= fh:
			var pg := atlas.add("sheet|" + file, img)
			if pg >= 0:
				var piv: Array = spec.get("pivot", [fw / 2, fh / 2])
				c = [pg, atlas.rect_of("sheet|" + file).position, fw, fh, Vector2(-float(piv[0]), -float(piv[1])),
					img.get_width() / fw, img.get_height() / fh]
		_shc[file] = c
	if (c as Array).is_empty():
		out_page = -1
		return false
	out_page = c[0]
	out_src = Rect2((c[1] as Vector2) + Vector2(clampi(col, 0, int(c[5]) - 1) * int(c[2]), clampi(row, 0, int(c[6]) - 1) * int(c[3])),
		Vector2(c[2], c[3]))
	out_off = c[4]
	return true


## Buildings, resources, wrecks (and remembered-building ghosts). Cached per id + art state.
func resolve_static(e: Dictionary, team: Color, ck: String, appearance := "") -> void:
	var kind := String(e.kind)
	var stamp := "%s|%s|%d|%s" % [String(e.get("def", "")), ck, _state_code(e, kind), appearance]
	var c = _ec.get(int(e.id))
	if c == null or c[0] != stamp:
		var nc := [stamp, -2, Rect2(), Vector2.ZERO]
		_static_art(e, kind, team, ck, appearance)
		if _st_wait:
			# draw12z: its sheet builds on a worker thread: the previous picture of the same thing (a state change: damaged,
			# next build stage, turned head), else nothing for those few frames (G13 slice 7: a new building stood there as a
			# team-coloured block first); nothing is kept, so it asks again next frame
			static_waits += 1
			if c == null or int(c[1]) < 0 or String(c[0]).get_slice("|", 0) != String(e.get("def", "")) \
					or String(c[0]).get_slice("|", 1) != ck:   # never another side's colour
				static_standins += 1
				out_page = -1
				return
		else:
			if out_page >= 0:
				nc = [stamp, out_page, out_src, out_off]
			c = nc
			_ec[int(e.id)] = c
	if int(c[1]) == -2:
		_fallback(e, team)
		return
	out_page = c[1]
	out_src = c[2]
	out_off = c[3]


func _state_code(e: Dictionary, kind: String) -> int:
	if kind == "building":
		var g5v := _g5_variant(String(e.get("def", "")))
		if g5v != "":
			# G5 (VIEW5): ART-BLD variants (hangar level, field facing, shore side, damaged, build)
			var tb7 := 0 if e.get("tb") == null else (1 + posmod(roundi(float(e.tb) / (PI / 16.0)), 32)) * 1048576   # G7 TURRET7B CR 6354 (13.9c-30): turret head bearing in the stamp (CIWS7-5: 32 steps, the CIWS mount has 32 yaw frames)
			var el7 := clampi(int(e.get("facing_i", 0)) / 8, 0, 7) * 65536   # G7 CIWS7-5: CIWS elevation band (facing_i = band * 8 + phase)
			return -tb7 - el7 - 1000 - (int(e.get("level", 0)) * 64 + posmod(int(e.get("facing_i", 0)), 4) * 16
				+ posmod(int(e.get("water_d", 0)), 4) * 4 + (2 if _damaged(e) else 0)
				+ (1 if float(e.get("air_build", 0.0)) > 0.0 else 0)) - (4096 if not bool(e.get("built", true)) else 0) 				- 8192 * clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2) 				- (32768 if int(e.get("firing", 0)) > 0 else 0)  # G6 (VIEW6): rot_<f>_fire
		if bool(e.get("built", true)):
			if not e.has("conn"):
				return -1
			# G4: wall art conn_<mask>; G4b fort variants: +16 open (unlocked gate), +32 damaged
			return -100 - (int(e.conn) + (16 if _gate_open(e) else 0) + (32 if _damaged(e) else 0))
		return clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2)
	if kind == "wreck":
		return posmod(int(round(float(e.get("facing", 0.0)) / ArtCatalog.FACING_STEP)), 8) * 10 + int(e.get("size", 1))
	return 0


var _st_wait := false        # draw12z: the last _static_art handed its sheet to a worker thread
var static_waits := 0        # draw12z: static requests answered "not yet" (probe / tests)
var static_standins := 0     # draw12z: of those, not drawn yet (no earlier picture of the same thing)


func _static_art(e: Dictionary, kind: String, team: Color, ck: String, appearance: String) -> void:
	out_page = -1
	_st_wait = false
	var man: Dictionary = ArtCatalog.manifest()
	var def := String(e.get("def", ""))
	match kind:
		"building":
			var b: Dictionary = man.get("buildings", {}).get(def, {})
			if b.is_empty():
				return
			var st := "built"
			var g5v := G5Art.variant_of(b)
			if g5v != "":
				st = G5Art.building_state(b.states, e, g5v, appearance)  # G5 (VIEW5): ART-BLD state_rules
			elif not bool(e.get("built", true)):
				st = "build_%d" % clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2)
			elif e.has("conn"):
				st = _fort_state(b.states, e)  # G4 (FORT/ART-F): N1 E2 S4 W8 neighbour mask
			if appearance != "" and "@" in appearance and b.states.has(appearance):
				st = appearance   # G14 Blackline building: one picture per state and view side
			var s: Dictionary = b.states.get(st, b.states.built)
			var akey := String(s.file) + "|" + ck
			if atlas.page_of(akey) >= 0:   # in the atlas already: no image needed
				_whole(akey, Image.new(), s.get("pivot", b.pivot))
				return
			var img: Image = _img(String(s.file), String(s.mask), team)
			_st_wait = sh_wait
			_sh_prefetch_bld(b, def, st if b.states.has(st) else "built", team, ck)
			if not _st_wait:
				_whole(akey, img, s.get("pivot", b.pivot))   # G7 CIWS7-5: cropped states carry their own pivot
		"resource":
			var rs: Dictionary = man.get("resources", {})
			var r: Dictionary = rs.get(String(e.get("res", def)), rs.get(def, {}))
			if not r.is_empty():
				var img: Image = _img(String(r.file), "", Color.WHITE)
				_st_wait = sh_wait
				if not _st_wait:
					_whole(String(r.file), img, r.pivot)
		"wreck":
			var wb: Dictionary = (man.get("buildings", {}).get(def, {}) as Dictionary).get("states", {}).get(appearance, {}) if appearance.begins_with("wreck@") else {}
			if not wb.is_empty():   # G14: the Blackline building's own ruin
				var wi: Image = _img(String(wb.file), String(wb.mask), team)
				_st_wait = sh_wait
				if not _st_wait:
					_whole(String(wb.file) + "|" + ck, wi, wb.pivot)
				return
			var vw: Dictionary = man.get("vehicle_wrecks", {}).get(def, {})
			if not vw.is_empty():
				var img: Image = _img(String(vw.file), "", Color.WHITE)
				if sh_wait:
					_st_wait = true
					return
				var fw := int(vw.fw)
				var fh := int(vw.fh)
				var row := posmod(int(round(float(e.get("facing", 0.0)) / ArtCatalog.FACING_STEP)), 8)
				if img != null and img.get_width() >= fw and img.get_height() >= (row + 1) * fh:
					var key := String(vw.file)
					var pg := atlas.add(key, img)
					out_page = pg
					out_src = Rect2(atlas.rect_of(key).position + Vector2(0, row * fh), Vector2(fw, fh))
					out_off = Vector2(-float(vw.pivot[0]), -float(vw.pivot[1]))
				return
			var rb: Dictionary = man.get("rubble", {}).get(str(clampi(int(e.get("size", 1)), 1, 3)), {})
			if not rb.is_empty():
				var img: Image = _img(String(rb.file), "", Color.WHITE)
				_st_wait = sh_wait
				if not _st_wait:
					_whole(String(rb.file), img, rb.pivot)


func _whole(key: String, img: Image, pivot: Array) -> void:
	if img == null:
		out_page = -1
		return
	out_page = atlas.add(key, img)
	out_src = atlas.rect_of(key)
	out_off = Vector2(-float(pivot[0]), -float(pivot[1]))


## G4b fort art state (ART-F manifest: conn_<m> | conn_<m>_damaged | conn_<m>_open for gates).
## Unlocked gates show open, under 50% hp damaged (a damaged gate shows damaged, the art has no
## open+damaged frame). Falls back conn_<m>_x -> conn_<m> -> built.
func _fort_state(states: Dictionary, e: Dictionary) -> String:
	var base := "conn_%d" % int(e.conn)
	if _damaged(e) and states.has(base + "_damaged"):
		return base + "_damaged"
	if _gate_open(e) and states.has(base + "_open"):
		return base + "_open"
	return base if states.has(base) else "built"


static func _gate_open(e: Dictionary) -> bool:
	return e.has("locked") and not bool(e.locked)  # FORT: only gates carry e.locked


static func _damaged(e: Dictionary) -> bool:
	return float(e.get("hp", 1.0)) < 0.5  # snapshot statics carry hp as a fraction


# ---------------------------------------------------------------- G4b effects (UI4B-3)
var _fxc: Dictionary = {}  # "name|ck" -> [page, origin, fw, fh, off, n] ([] = no art)


## Frame `frame` (wrapped) of manifest effect `name`, team-tinted through effects[name].mask when
## it has one (same rule as unit sheets; untinted otherwise). Sets out_*; false when no art.
func resolve_fx(name: String, team: Color, ck: String, frame: int) -> bool:
	var key := name + "|" + ck
	var c = _fxc.get(key)
	if c == null:
		c = []
		var spec: Dictionary = ArtCatalog.manifest().get("effects", {}).get(name, {})
		if not spec.is_empty():
			var file := String(spec.file)
			var mask := String(spec.get("mask", ""))
			var img: Image = _img(file, mask, team)
			if sh_wait:   # draw12z: building on a worker thread; this effect is not drawn until it lands
				out_page = -1
				return false
			var fw := int(spec.fw)
			var n := int(spec.get("frames", 1))
			if img != null and img.get_width() >= fw * n:
				var akey := file + ("|" + ck if mask != "" else "")
				var pg := atlas.add(akey, img)
				if pg >= 0:
					var piv: Array = spec.get("pivot", [fw / 2, int(spec.fh) / 2])
					c = [pg, atlas.rect_of(akey).position, fw, int(spec.fh), Vector2(-float(piv[0]), -float(piv[1])), n]
		_fxc[key] = c
	if (c as Array).is_empty():
		out_page = -1
		return false
	out_page = c[0]
	out_src = Rect2((c[1] as Vector2) + Vector2(posmod(frame, int(c[5])) * int(c[2]), 0), Vector2(c[2], c[3]))
	out_off = c[4]
	return true


# ---------------------------------------------------------------- G5 (VIEW5)
var _g5v: Dictionary = {}    # building def -> ART-BLD variant family
var _shadow: Dictionary = {} # unit def -> [page, src origin, size, offset] ([] = none)


func _g5_variant(def: String) -> String:
	var v = _g5v.get(def)
	if v == null:
		v = G5Art.variant_of(ArtCatalog.manifest().get("buildings", {}).get(def, {}))
		_g5v[def] = v
	return v


## Ground shadow of an aircraft / drone: the manifest shadow sprite (ART-U5 drones) or a soft
## procedural ellipse sized from the sprite (aircraft until their art carries one). Sets out_*.
func resolve_shadow(def: String, row: int = 0) -> bool:
	var c = _shadow.get(def)
	if c == null:
		c = []
		var spec := G5Art.unit_spec(def)
		var sh = spec.get("shadow_sheet")  # ART-AIR: 8-facing shadow sheet (one column, row = facing)
		if sh is Dictionary and sh.has("file"):
			var si: Image = _img(String(sh.file), "", Color.WHITE)
			if sh_wait:   # draw12z: building on a worker thread; no shadow until it lands
				out_page = -1
				return false
			if si == null:
				sh = spec.get("shadow")
		else:
			sh = spec.get("shadow")
		var img: Image = null
		var piv := Vector2.ZERO
		var key := ""
		if sh is Dictionary and sh.has("file"):
			img = _img(String(sh.file), "", Color.WHITE)
			if sh_wait:
				out_page = -1
				return false
			var pv: Array = sh.get("pivot", [0, 0])
			piv = Vector2(float(pv[0]), float(pv[1]))
			key = String(sh.file)
		if img == null:
			var fw := int(spec.get("fw", 40))
			var w := clampi(int(fw * 0.6), 10, 60)
			var h := maxi(4, w / 3)
			img = Image.create(w, h, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			for y in h:
				for x in w:
					var dx := (x + 0.5 - w * 0.5) / (w * 0.5)
					var dy := (y + 0.5 - h * 0.5) / (h * 0.5)
					var d := dx * dx + dy * dy
					if d <= 1.0:
						img.set_pixel(x, y, Color(0, 0, 0, 0.38 * (1.0 - d * 0.5)))
			piv = Vector2(w, h) * 0.5
			key = "shadow:%d" % w
		var pg := atlas.add(key, img)
		if pg >= 0:
			var sz := atlas.rect_of(key).size
			var rows := 1
			if sh is Dictionary and int(sh.get("facings", 1)) > 1 and int(sh.get("fh", 0)) > 0:
				rows = int(sh.facings)
				sz = Vector2(float(sh.fw), float(sh.fh))
			c = [pg, atlas.rect_of(key).position, sz, -piv, rows]
		_shadow[def] = c
	if (c as Array).is_empty():
		out_page = -1
		return false
	out_page = c[0]
	out_src = Rect2((c[1] as Vector2) + Vector2(0, float(posmod(row, int(c[4]))) * (c[2] as Vector2).y), c[2])
	out_off = c[3]
	return true
