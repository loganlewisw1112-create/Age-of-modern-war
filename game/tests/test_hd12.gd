extends "res://tests/test_base.gd"
## G12 slice 12 (HD12, docs/g12/HD12_CONTRACT.md): runtime of hi-def unit sheets, proved on synthetic normal and 2x sheets
## built in memory. The hi-def cell is chosen, drawn at half size at the same ground point (source rect, draw size and
## offset), ART_HD=0 gives the normal sheet, a unit without `hd` is unchanged, packed hi-def images stay within 2046 px
## and keep a clear gutter round every cell, and the non-batch path (ArtCatalog.entity_sprite) does the same.

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")

const VEH := "t_hd12_veh"      # anim61 `v` path (split, ANIMB61 columns), 120 px cell -> 240 px hi-def cell
const INF := "t_hd12_inf"      # anim61 `base` path (foot soldier set), team mask
const PLAIN := "t_hd12_plain"  # same art as VEH, no `hd` key
const VFW := 120
const VFH := 70
const IFW := 24
const IFH := 32
const TEAM := Color(0.2, 0.5, 0.9)


static func _veh_frames() -> Array:
	var f: Array = ["idle", "move", "fire", "track_1", "track_2", "recoil", "damaged"]
	for i in 33:
		f.append("x_%d" % i)
	return f


static func _inf_frames() -> Array:
	var f: Array = ["idle", "walk_a", "walk_b", "fire"]
	for k in ["walk", "run"]:
		for i in 6:
			f.append("%s_%d" % [k, i])
	for k in [["crawl", 2], ["reload", 2], ["throw", 2], ["die", 3], ["idle", 2]]:
		for i in int(k[1]):
			f.append("%s_%d" % [k[0], i])
	f.append_array(["crouch", "prone", "fire_s", "fire_c", "fire_p", "wounded"])
	return f


## Cell (c, r) holds one block; on the k-times sheet the same block at k times the position and size (so it stands on
## the same ground point) in another blue (50 normal, 200 hi-def).
static func _sheet(n: int, fw: int, fh: int, k: int, mask: bool) -> Image:
	var img := Image.create(fw * n * k, fh * 8 * k, false, Image.FORMAT_RGBA8)
	for c in n:
		for r in 8:
			var w := fw / 3 + (c * 7 + r * 5) % (fw / 2)
			var h := fh / 3 + (c * 5 + r * 3) % (fh / 2)
			var rc := Rect2i((c * fw + 3 + r) * k, (r * fh + fh - h - 2) * k, w * k, h * k)
			if mask:
				img.fill_rect(Rect2i(rc.position, Vector2i(rc.size.x, rc.size.y / 2)), Color.WHITE)
			else:
				img.fill_rect(rc, Color8((c * 8) % 256, r * 30, 50 if k == 1 else 200, 255))
	return img


func _install() -> void:
	AC.load_all()
	var vf := _veh_frames()
	var an := {"track": ["move", "track_1", "track_2"], "recoil": "recoil", "damaged": "damaged"}
	var vs := {"file": "t_hd12_veh.png", "mask": "", "fw": VFW, "fh": VFH, "pivot": [60, 52], "frames": vf, "anim61": an,
		"hd": {"k": 2, "file": "t_hd12_veh@2x.png"}}
	var ps := vs.duplicate(true)
	ps.erase("hd")
	var inf := _inf_frames()
	var is_ := {"file": "t_hd12_inf.png", "mask": "t_hd12_inf_mask.png", "fw": IFW, "fh": IFH, "pivot": [12, 28], "frames": inf,
		"anim61": {"base": 4}, "hd": {"k": 2, "file": "t_hd12_inf@2x.png", "mask": "t_hd12_inf@2x_mask.png"}}
	(AC._man["vehicles"] as Dictionary)[VEH] = vs
	(AC._man["vehicles"] as Dictionary)[PLAIN] = ps
	(AC._man["infantry"] as Dictionary)[INF] = is_
	AC._imgs["t_hd12_veh.png"] = _sheet(vf.size(), VFW, VFH, 1, false)
	AC._imgs["t_hd12_veh@2x.png"] = _sheet(vf.size(), VFW, VFH, 2, false)
	AC._imgs["t_hd12_inf.png"] = _sheet(inf.size(), IFW, IFH, 1, false)
	AC._imgs["t_hd12_inf_mask.png"] = _sheet(inf.size(), IFW, IFH, 1, true)
	AC._imgs["t_hd12_inf@2x.png"] = _sheet(inf.size(), IFW, IFH, 2, false)
	AC._imgs["t_hd12_inf@2x_mask.png"] = _sheet(inf.size(), IFW, IFH, 2, true)


func _uninstall() -> void:
	for d in [VEH, PLAIN]:
		(AC._man["vehicles"] as Dictionary).erase(d)
	(AC._man["infantry"] as Dictionary).erase(INF)
	for f in ["t_hd12_veh.png", "t_hd12_veh@2x.png", "t_hd12_inf.png", "t_hd12_inf_mask.png", "t_hd12_inf@2x.png", "t_hd12_inf@2x_mask.png"]:
		AC._imgs.erase(f)
	for k in AC._hdf.keys():   # hi-def frame textures of the synthetic sheets (static cache)
		if String(k).begins_with("t_hd12_"):
			AC._hdf.erase(k)
	for k in AC._frames.keys():
		if String(k).begins_with("t_hd12_"):
			AC._frames.erase(k)
	for k in AC._sheets.keys():
		if String(k).begins_with("t_hd12_"):
			AC._sheets.erase(k)


func _art(hd: bool):
	var ba = BatchArt.new()
	ba.hd = hd
	return ba


static func _ent(id: int, def: String) -> Dictionary:
	return {"id": id, "def": def, "owner": 0, "kind": "unit"}


## Opaque content of the drawn cell in world pixels (ground point = origin): draw offset + used rect / density.
func _world_content(ba, c: Array, col: int, row: int) -> Rect2:
	ba.frame_src(c, col, row)
	var page: int = ba.out_page
	var src := BatchArt.page_src(page, ba.out_src)
	var img: Image = (ba.hd_atlas.pages[page - BatchArt.HD_BASE].img if page >= BatchArt.HD_BASE else ba.atlas.pages[page].img) as Image
	var reg := img.get_region(Rect2i(src))
	var ur := reg.get_used_rect()
	var kd := src.size.x / maxf(1.0, ba.out_src.size.x)
	var flip: bool = ba.out_dsz.x < 0.0
	if flip:   # mirrored draw: the region's x runs backwards from the draw origin
		return Rect2(ba.out_doff.x - (float(ur.position.x) + float(ur.size.x)) / kd, ba.out_doff.y + float(ur.position.y) / kd, float(ur.size.x) / kd, float(ur.size.y) / kd)
	return Rect2(ba.out_doff + Vector2(ur.position) / kd, Vector2(ur.size) / kd)


func test_hd_cell_chosen_half_size_same_ground_point() -> void:
	_install()
	for def in [VEH, INF]:
		var on = _art(true)
		var off = _art(false)
		var con: Array = on.cache_unit(_ent(1, def), TEAM, "t0")
		var cof: Array = off.cache_unit(_ent(1, def), TEAM, "t0")
		check_eq(int(con[44]), 2, def + ": hi-def sheet packed (c[44] = 2)")
		check(int(con[2]) >= BatchArt.HD_BASE and int(con[33]) >= BatchArt.HD_BASE, def + ": hi-def atlas page")
		check_eq(int(con[35]), 0, def + ": every hi-def column is a cell")
		check(int(con[4]) == int(cof[4]) and int(con[5]) == int(cof[5]) and con[6] == cof[6], def + ": cell size and pivot in normal pixels")
		var n := (_veh_frames() if def == VEH else _inf_frames()).size()
		var bad_pos := 0
		var bad_size := 0
		var bad_blue := 0
		var bad_src := 0
		for col in n:
			for row in 8:
				on.frame_src(con, col, row)
				if on.out_page < BatchArt.HD_BASE:
					bad_src += 1
					continue
				var s_log: Rect2 = on.out_src
				var s_px := BatchArt.page_src(on.out_page, s_log)
				if s_px.size != s_log.size * 2.0 or s_px.position != s_log.position * 2.0 or absf(on.out_dsz.x) != s_log.size.x or on.out_dsz.y != s_log.size.y:
					bad_size += 1   # texture rect is twice the drawn rect: half-size draw
				var img: Image = on.hd_atlas.pages[on.out_page - BatchArt.HD_BASE].img
				var reg := img.get_region(Rect2i(s_px))
				var ur := reg.get_used_rect()
				var p := reg.get_pixel(ur.position.x + ur.size.x / 2, ur.position.y + ur.size.y - 1)
				if p.a < 0.5 or absf(p.b8 - 200) > 1:
					bad_blue += 1
				var w_on := _world_content(on, con, col, row)
				var w_off := _world_content(off, cof, col, row)
				if w_on != w_off:
					bad_pos += 1
					if bad_pos <= 2:
						print("  HD12 %s col %d row %d hd %s normal %s" % [def, col, row, str(w_on), str(w_off)])
		check_eq(bad_src, 0, def + ": every cell drawn from the hi-def page")
		check_eq(bad_size, 0, def + ": texture rect = 2 x drawn rect, drawn rect = normal-pixel cell size")
		check_eq(bad_blue, 0, def + ": the hi-def pixels (blue 200) are the ones sampled")
		check_eq(bad_pos, 0, def + ": unit content at the same ground point and size as the normal sheet")
		# resolve_unit (the general path) lands on the hi-def page too
		on.resolve_unit({"id": 1, "def": def, "owner": 0, "kind": "unit", "facing": 0.0}, TEAM, "t0", 0.0)
		check(on.out_page >= BatchArt.HD_BASE, def + ": resolve_unit uses the hi-def page")
	# the team mask tints the hi-def sheet (top half of every block)
	var ti = _art(true)
	var ct: Array = ti.cache_unit(_ent(2, INF), TEAM, "t0")
	ti.frame_src(ct, 0, 0)
	var sp := BatchArt.page_src(ti.out_page, ti.out_src)
	var reg2: Image = (ti.hd_atlas.pages[ti.out_page - BatchArt.HD_BASE].img as Image).get_region(Rect2i(sp))
	var u2 := reg2.get_used_rect()
	var top := reg2.get_pixel(u2.position.x + 1, u2.position.y + 1)
	check(absf(top.b - TEAM.b * (0.45 + 0.0 * 0.9)) < 0.02 and top.a > 0.99, "hi-def mask tints the team colour (%s)" % str(top))
	_uninstall()


func test_art_hd_0_and_unit_without_hd_unchanged() -> void:
	_install()
	var prev := OS.get_environment("ART_HD")
	OS.set_environment("ART_HD", "0")
	check(not BatchArt.hd_default(), "ART_HD=0 turns hi-def off")
	var env_off = BatchArt.new()
	check(not env_off.hd, "new BatchArt reads ART_HD=0")
	OS.set_environment("ART_HD", "1")
	check(BatchArt.hd_default(), "hi-def on otherwise")
	if prev == "":
		OS.unset_environment("ART_HD")
	else:
		OS.set_environment("ART_HD", prev)
	# hi-def off: the entry with `hd` packs exactly like the same entry without it (today's behaviour)
	var a = _art(false)
	var b = _art(true)
	var ca: Array = a.cache_unit(_ent(3, VEH), TEAM, "t0")
	var cb: Array = b.cache_unit(_ent(3, PLAIN), TEAM, "t0")   # hi-def on, unit without `hd`
	var cc: Array = env_off.cache_unit(_ent(3, PLAIN), TEAM, "t0")
	check_eq(int(ca[44]), 1, "ART_HD off: normal density")
	check_eq(int(cb[44]), 1, "no `hd`: normal density")
	check(int(ca[2]) < BatchArt.HD_BASE and int(cb[2]) < BatchArt.HD_BASE, "normal atlas pages")
	check(b.hd_atlas.pages.is_empty() and a.hd_atlas.pages.is_empty(), "no hi-def page made")
	var same := true
	for i in [3, 4, 5, 6, 35, 38, 39, 40, 43]:
		same = same and ca[i] == cb[i] and cb[i] == cc[i]
	check(same, "cache entries identical (origin, cell, pivot, block A end, cell tables)")
	var diff := 0
	for col in _veh_frames().size():
		for row in 8:
			a.frame_src(ca, col, row)
			var r1 := [a.out_page, a.out_src, a.out_doff, a.out_dsz]
			b.frame_src(cb, col, row)
			if r1 != [b.out_page, b.out_src, b.out_doff, b.out_dsz]:
				diff += 1
	check_eq(diff, 0, "every frame: same page, source, offset and size")
	# the non-batch path
	AC.hd_on = false
	var s0: Dictionary = AC.entity_sprite({"id": 3, "def": VEH, "kind": "unit", "facing": 0.0}, TEAM, 0.0)
	AC.hd_on = true
	check(not s0.has("hd") and (s0.texture as Texture2D).get_size() == Vector2(VFW, VFH), "non-batch, hi-def off: normal frame")
	var s1: Dictionary = AC.entity_sprite({"id": 3, "def": PLAIN, "kind": "unit", "facing": 0.0}, TEAM, 0.0)
	check(not s1.has("hd"), "non-batch, no `hd`: normal frame")
	_uninstall()


func test_non_batch_path_hd() -> void:
	_install()
	AC.hd_on = true
	var s: Dictionary = AC.entity_sprite({"id": 4, "def": VEH, "kind": "unit", "facing": 0.0, "firing": 1}, TEAM, 0.0)
	var n: Dictionary = AC._sheet_sprite((AC._man["vehicles"] as Dictionary)[VEH], TEAM, 2, 0)
	check_eq(int(s.get("hd", 0)), 2, "entity_sprite returns the hi-def frame")
	check_eq((s.texture as Texture2D).get_size(), Vector2(VFW, VFH), "drawn at the normal cell size")
	check_eq(s.offset, n.offset, "same offset (ground point)")
	check(s.texture is CanvasTexture and (s.texture as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "linear + mipmaps")
	var it: ImageTexture = (s.texture as CanvasTexture).diffuse_texture
	check(it != null, "hi-def frame texture")
	_uninstall()


func test_packing_width_gutter_and_mipmaps() -> void:
	_install()
	var ba = _art(true)
	for def in [VEH, INF]:
		ba.cache_unit(_ent(5, def), TEAM, "t1")
		var hs: Dictionary = BatchArt.hd_spec(ba._unit_spec(def))
		var lay: Dictionary = (hs.lay as Dictionary)[String(hs.file)]
		var wide := 0
		for w in lay.ws:
			wide = maxi(wide, int(w))
		check(wide <= BatchArt.IMG_W, def + ": packed hi-def images <= 2046 px wide (%s)" % str(lay.ws))
		if def == VEH:
			check((lay.ws as Array).size() >= 2, "a 240 px x 40 column hi-def sheet spills onto a second image")
		# every cell keeps HD_GAP clear pixels to its neighbours and to the image edge; even rects
		var cells: Array = []
		for key in lay.at:
			var a: Array = lay.at[key]
			cells.append([int(a[6]), Rect2i(int(a[0]), int(a[1]), int(a[4]), int(a[5]))])
		var close := 0
		var odd := 0
		var edge := 0
		for i in cells.size():
			var ri: Rect2i = cells[i][1]
			if ri.position.x % 2 != 0 or ri.position.y % 2 != 0 or ri.size.x % 2 != 0 or ri.size.y % 2 != 0:
				odd += 1
			if ri.position.x < BatchArt.HD_GAP or ri.position.y < BatchArt.HD_GAP or ri.end.y + BatchArt.HD_GAP > int(lay.h) \
					or ri.end.x + BatchArt.HD_GAP > int(lay.ws[int(cells[i][0])]):
				edge += 1
			for j in range(i + 1, cells.size()):
				if int(cells[i][0]) == int(cells[j][0]) and ri.grow(BatchArt.HD_GAP - 1).intersects(cells[j][1]):
					close += 1
		check_eq(close, 0, def + ": >= %d px between packed cells" % BatchArt.HD_GAP)
		check_eq(odd, 0, def + ": even cell rects (whole normal pixels)")
		check_eq(edge, 0, def + ": clear border at the image edge")
	for p in ba.hd_atlas.pages:
		check((p.img as Image).get_width() % 2 == 0, "hi-def page even")
	for key in ba.hd_atlas._slots:
		var r: Rect2 = ba.hd_atlas.rect_of(key)
		check(int(r.position.x) % 2 == 0 and int(r.position.y) % 2 == 0 and int(r.size.x) % 2 == 0 and int(r.size.y) % 2 == 0,
			"hi-def slot on even pixels: " + String(key))
	ba.hd_flush()
	check_eq(ba.hd_tex.size(), ba.hd_atlas.pages.size(), "every hi-def page uploaded")
	var ok := true
	for t in ba.hd_tex:
		ok = ok and t is CanvasTexture and (t as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	check(ok, "hi-def pages drawn with linear filtering and mipmaps")
	check(ba.page_texture(BatchArt.HD_BASE) == ba.hd_tex[0], "page_texture maps HD_BASE + n")
	# lazy: building a spec does not load the hi-def file; caching the unit does
	AC._imgs.erase("t_hd12_inf@2x.png")
	var lazy = _art(true)
	lazy._unit_spec(INF)
	check(not AC._imgs.has("t_hd12_inf@2x.png"), "hi-def sheet not loaded before the unit is drawn")
	_uninstall()
