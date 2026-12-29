extends "res://tests/test_base.gd"
## G12 close-out, lane view12: one shadow per aircraft, APC gun recoil along the barrel, spin sheet gutters, the hi-def
## setting, the byte-table team tint and the hi-def build off the main thread, crew12's two batch_art changes, and the
## army level of detail (motion layer off and effects at their mid level above ARMY_LOD1 drawn units; above ARMY_LOD2
## the unit list is rebuilt every second frame).

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const G3View = preload("res://presentation/view/g3_view.gd")
const ApcGun7 = preload("res://presentation/view/apc_gun7.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const Settings = preload("res://presentation/menu/settings.gd")
const EL = preload("res://presentation/view/entity_layer.gd")
const Fx12 = preload("res://presentation/view/fx12.gd")
const TFx12 = preload("res://tests/test_fx12.gd")
const RenderSnap = preload("res://sim/render_snap.gd")

const TEAM := Color(0.85, 0.25, 0.2)


static func _noise(w: int, h: int, seed_v: int, mask: bool) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for y in h:
		for x in w:
			if mask:
				img.set_pixel(x, y, Color8(255, 255, 255, 255 if rng.randi() % 3 == 0 else 0))
			else:
				img.set_pixel(x, y, Color8(rng.randi() % 256, rng.randi() % 256, rng.randi() % 256, rng.randi() % 256))
	return img


# ------------------------------------------------------------------ tint
func test_byte_tint_matches_per_pixel_tint() -> void:
	var base := _noise(97, 41, 12, false)
	var m := _noise(97, 41, 13, true)
	for col in [TEAM, Color(0.1, 0.6, 0.95), Color(1, 1, 1), Color(0.02, 0.9, 0.3, 1)]:
		var a := base.duplicate()
		var b := base.duplicate()
		BatchArt._tint_px(a, m, col)
		BatchArt._tint(b, m, col)
		check(a.get_data() == b.get_data(), "byte tint == per-pixel tint for %s" % col.to_html())
	var lut := AC.tint_lut(TEAM)
	check_eq(lut.size(), 768, "table: r, g, b per base red")
	var c := base.duplicate()
	AC.tint_bytes(c, null, lut)
	check(c.get_data() == base.get_data(), "no mask: untouched")


# ------------------------------------------------------------------ shadow
func test_one_shadow_per_aircraft() -> void:
	AC.load_all()
	var us: Array = [{"id": 5, "def": "a_attack_heli"}, {"id": 6, "def": "a_strike_jet"}, {"id": 7, "def": "x"}, {"id": 8, "def": "a_uav"}]
	var el := {"vis_units": us, "vis_air": PackedInt32Array([0, 1, 3]), "air_shadowed": {5: true, 8: true}}
	check_eq(Array(G3View.shadow_idx(el)), [1], "only the air unit the entity layer did not shadow gets the overlay shadow")
	el.erase("air_shadowed")
	check_eq(Array(G3View.shadow_idx(el)), [0, 1, 3], "older layers without the list: every air unit, as before")
	# the overlay's own shadow file now resolves for art-group units (the bad path drew two dark circles instead)
	check(G3View._spec("a_attack_heli").shadow != null, "group shadow file found (res://assets/art path)")
	check(BatchArt.new().resolve_shadow("a_attack_heli", 2), "entity layer facing shadow still resolves")


# ------------------------------------------------------------------ APC gun recoil
## The entity layer as the gun layer uses it (G13 slice 7: the redrawn guns ask it for their hi-def pictures, Turret13.part).
class _ElStub12:
	extends RefCounted
	const BatchArt = preload("res://presentation/view/batch_art.gd")
	var art = BatchArt.new()
	var mv = null
	var _k12m: Dictionary = {}
	func _proxy(id: int, dname: String, ow: int, facing: float, _fl: int) -> Dictionary:
		return {"id": id, "kind": "unit", "def": dname, "owner": ow, "facing": facing}


func test_apc_gun_recoils_along_barrel_with_hull_spring() -> void:
	AC.load_all()
	var ag = ApcGun7.new()
	var dn := "g7_cn_strike_apc"
	check(ag.has_guns(dn), "strike APC has gun overlays")
	var d: Dictionary = ag.def_of(dn)
	var km := 0.05
	var hz := VA.kick_hz(km)
	for j in [0, 3, 4, 9]:
		var tip: Vector2 = (d.tips[j] as Array)[0]
		var r0: Vector2 = ApcGun7.recoil_px(d, j, 0, 0.0, km)
		check(absf(r0.length() - ApcGun7.GUN_KICK_M * VA.PX_PER_M) < 0.001, "full travel at the shot (step %d)" % j)
		check(r0.normalized().dot(tip.normalized()) < -0.999, "straight back along the barrel (step %d)" % j)
	for age in [0.02, 0.05, 0.09, 0.2, 0.4]:
		var r: Vector2 = ApcGun7.recoil_px(d, 2, 0, age, km)
		check(absf(r.length() / (ApcGun7.GUN_KICK_M * VA.PX_PER_M) - maxf(0.0, -VA.spring(age, hz))) < 0.001, "same spring as the hull at %.2f s" % age)
	check_eq(ApcGun7.recoil_px(d, 2, 0, VA.KICK12_S + 0.01, km), Vector2.ZERO, "back in battery after the kick window")
	check_eq(ApcGun7.recoil_px(d, 2, 0, -0.1, km), Vector2.ZERO, "nothing before the shot")
	# drawn: a stub layer (no world): the gun sprite offset moves by the recoil at the shot, not later
	var el := _ElStub12.new()
	el._k12m = {dn: km}
	var t := 10.0
	var a0: Array = ag.sprites(el, 77, dn, 0, 0.0, t, TEAM, "t", Vector2.ZERO)
	check(not a0.is_empty(), "gun sprites drawn")
	var sh: Array = ag.on_shot(77, dn, 0.0, t + 0.016)
	check(not sh.is_empty(), "shot taken by a gun")
	var g := int(ag.last_shot[1])
	var a1: Array = ag.sprites(el, 77, dn, 0, 0.0, t + 0.016, TEAM, "t", Vector2.ZERO)
	var a2: Array = ag.sprites(el, 77, dn, 0, 0.0, t + 1.5, TEAM, "t", Vector2.ZERO)
	var dv: Vector2 = (a1[g][2] as Vector2) - (a2[g][2] as Vector2)
	check(absf(dv.length() - ApcGun7.GUN_KICK_M * VA.PX_PER_M) < 0.01, "drawn gun back by the full travel at the shot (%s)" % str(dv))
	check(ag.counts.recoil == 0, "settled 1.5 s later")


# ------------------------------------------------------------------ spin sheet gutters
func test_spin_cells_have_a_clear_gutter() -> void:
	AC.load_all()
	var fw := 30
	var fh := 20
	for hd in [false, true]:
		var k := 2 if hd else 1
		var img := Image.create(4 * fw * k, 8 * fh * k, false, Image.FORMAT_RGBA8)
		for c in 4:
			for r in 8:
				img.fill_rect(Rect2i(c * fw * k, r * fh * k, fw * k, fh * k), Color8(40 * c + 10, 25 * r + 5, 200, 255))   # cells fill to the edge
		var f := "t_view12_spin%s.png" % ("@2x" if hd else "")
		AC._imgs[f] = img
		var sp12 := {"file": "t_view12_spin.png", "hd_file": "t_view12_spin@2x.png", "n": 4, "fw": fw, "fh": fh, "pivot": Vector2(15, 16), "facings": 8}
		if not hd:
			AC._imgs["t_view12_spin.png"] = img
		var ba = BatchArt.new()
		check(ba.resolve_spin(sp12, 2, 5, hd), "spin cell resolves (hd=%s)" % str(hd))
		var src := BatchArt.page_src(ba.out_page, ba.out_src)
		var page: Image = (ba.hd_atlas.pages[ba.out_page - BatchArt.HD_BASE].img if hd else ba.atlas.pages[ba.out_page].img) as Image
		var cell := page.get_region(Rect2i(src))
		check(cell.get_data() == img.get_region(Rect2i(2 * fw * k, 5 * fh * k, fw * k, fh * k)).get_data(), "cell content unchanged (hd=%s)" % str(hd))
		var gp := BatchArt.HD_GAP if hd else BatchArt.SPIN_GAP
		var clear := true
		for x in range(int(src.position.x) - gp, int(src.end.x) + gp):
			for y in [int(src.position.y) - 1, int(src.end.y)]:
				clear = clear and page.get_pixel(x, y).a == 0.0
		for y in range(int(src.position.y), int(src.end.y)):
			for x in [int(src.position.x) - 1, int(src.end.x)]:
				clear = clear and page.get_pixel(x, y).a == 0.0
		check(clear, "clear pixels all round the cell (hd=%s)" % str(hd))
		for ff in ["t_view12_spin.png", "t_view12_spin@2x.png"]:
			AC._imgs.erase(ff)


# ------------------------------------------------------------------ hi-def setting
func test_hd_setting_saved_and_env_overrides() -> void:
	var tmp := "user://test_view12_settings.cfg"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var prev := OS.get_environment("ART_HD")
	Settings.use_path(tmp)
	OS.unset_environment("ART_HD")
	check(Settings.hd_art(), "default on")
	Settings.set_value("graphics", "hd_art", false)
	Settings.save()
	Settings.reload()
	check(not Settings.hd_art(), "saved off, read back after a reload")
	check(not BatchArt.hd_default(), "a new layer reads the setting")
	check(not BatchArt.new().hd, "a new BatchArt starts with hi-def off")
	var mvst := {}
	Settings.apply_to_match(mvst)
	check(not AC.hd_on, "match start applies it to the non-batch path")
	OS.set_environment("ART_HD", "1")
	check(Settings.hd_art() and BatchArt.hd_default(), "ART_HD=1 overrides the setting")
	OS.set_environment("ART_HD", "0")
	Settings.set_value("graphics", "hd_art", true)
	check(not Settings.hd_art() and not BatchArt.hd_default(), "ART_HD=0 overrides the setting")
	OS.unset_environment("ART_HD")
	var menu = Settings.new()
	var tab: Control = menu._graphics_tab()
	var opt = tab.find_child("OptHdArt", true, false)
	check(opt is CheckButton and (opt as CheckButton).button_pressed, "menu shows the hi-def switch")
	(opt as CheckButton).button_pressed = false
	check(not bool(Settings.get_value("graphics", "hd_art")), "toggling it stores the setting")
	tab.free()
	menu.free()
	Settings.use_path(Settings.DEFAULT_PATH)
	if prev != "":
		OS.set_environment("ART_HD", prev)
	AC.hd_on = BatchArt.hd_default()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


# ------------------------------------------------------------------ hi-def build off the main thread
static func _frames_v() -> Array:
	var f: Array = ["idle", "move", "fire", "track_1", "track_2", "recoil", "damaged"]
	for i in 12:
		f.append("x_%d" % i)
	return f


static func _sheet(n: int, fw: int, fh: int, k: int, mask: bool) -> Image:
	var img := Image.create(fw * n * k, fh * 8 * k, false, Image.FORMAT_RGBA8)
	for c in n:
		for r in 8:
			var rc := Rect2i((c * fw + 3 + r) * k, (r * fh + 6) * k, (fw / 2 + c % 5) * k, (fh / 2) * k)
			img.fill_rect(rc, Color.WHITE if mask else Color8((c * 11) % 256, r * 30, 120, 255))
	return img


func test_hd_build_on_worker_thread_matches_inline() -> void:
	AC.load_all()
	var fr := _frames_v()
	var vs := {"file": "t_v12_veh.png", "mask": "t_v12_veh_mask.png", "fw": 60, "fh": 40, "pivot": [30, 30], "frames": fr,
		"anim61": {"track": ["move", "track_1", "track_2"], "recoil": "recoil", "damaged": "damaged"},
		"hd": {"k": 2, "file": "t_v12_veh@2x.png", "mask": "t_v12_veh@2x_mask.png"}}
	(AC._man["vehicles"] as Dictionary)["t_v12_veh"] = vs
	AC._imgs["t_v12_veh.png"] = _sheet(fr.size(), 60, 40, 1, false)
	AC._imgs["t_v12_veh_mask.png"] = _sheet(fr.size(), 60, 40, 1, true)
	AC._imgs["t_v12_veh@2x.png"] = _sheet(fr.size(), 60, 40, 2, false)
	AC._imgs["t_v12_veh@2x_mask.png"] = _sheet(fr.size(), 60, 40, 2, true)
	var e := {"id": 3, "def": "t_v12_veh", "owner": 0, "kind": "unit"}
	var inl = BatchArt.new()
	inl.hd = true
	var ci: Array = inl.cache_unit(e, TEAM, "t0")
	check_eq(int(ci[44]), 2, "in-line build: hi-def at once")
	var asy = BatchArt.new()
	asy.hd = true
	asy.hd_async = true
	var c0: Array = asy.cache_unit(e, TEAM, "t0")
	check_eq(int(c0[44]), 1, "background build: the normal sheet meanwhile")
	check(int(c0[2]) >= 0 and int(c0[2]) < BatchArt.HD_BASE, "normal page drawn meanwhile")
	var t0 := Time.get_ticks_msec()
	while asy.hd_built < 1 and Time.get_ticks_msec() - t0 < 20000:
		asy.hd_flush()
		OS.delay_msec(5)
	check_eq(asy.hd_built, 1, "build finished")
	check(not asy._ec.has(3), "the unit's normal entry dropped once the hi-def pages are in")
	var c1: Array = asy.cache_unit(e, TEAM, "t0")
	check_eq(int(c1[44]), 2, "re-cached on the hi-def sheet")
	for col in [0, 3, 9]:
		for row in [0, 5]:
			inl.frame_src(ci, col, row)
			var ri: Image = (inl.hd_atlas.pages[inl.out_page - BatchArt.HD_BASE].img as Image).get_region(Rect2i(BatchArt.page_src(inl.out_page, inl.out_src)))
			asy.frame_src(c1, col, row)
			var ra: Image = (asy.hd_atlas.pages[asy.out_page - BatchArt.HD_BASE].img as Image).get_region(Rect2i(BatchArt.page_src(asy.out_page, asy.out_src)))
			check(ri.get_data() == ra.get_data(), "same tinted cell as the in-line build (%d, %d)" % [col, row])
	(AC._man["vehicles"] as Dictionary).erase("t_v12_veh")
	for f in ["t_v12_veh.png", "t_v12_veh_mask.png", "t_v12_veh@2x.png", "t_v12_veh@2x_mask.png"]:
		AC._imgs.erase(f)


# ------------------------------------------------------------------ view12e: normal sheets off the main thread
func test_normal_sheet_on_worker_thread_matches_inline() -> void:
	AC.load_all()
	var def := "rifleman"
	var spec: Dictionary = (AC.manifest().get("infantry", {}) as Dictionary).get(def, {})
	check(not spec.is_empty(), "rifleman has a sheet")
	if spec.is_empty():
		return
	var file := String(spec.file)
	var mask := String(spec.get("mask", ""))
	var e := {"id": 41, "def": def, "owner": 1, "kind": "unit"}
	var inl = BatchArt.new()
	inl.hd = false
	var ci: Array = inl.cache_unit(e, TEAM, "t1")
	check(int(ci[2]) >= 0, "in-line build: a page at once")
	# the worker decodes the files itself (the G8 side sheet joined as in ArtCatalog._image)
	if AC._k8.has(file):
		check(AC.decode(file, AC._k8[file]).get_data() == (AC._image(file) as Image).get_data(), "worker decode = cached decode, side sheet joined")
	AC._imgs.erase(file)
	AC._imgs.erase(mask)
	var asy = BatchArt.new()
	asy.hd = false
	asy.norm_async = true
	var c0: Array = asy.cache_unit(e, TEAM, "t1")
	check(int(c0[2]) == -2 and int(c0[16]) == BatchArt.PENDING, "first call: a stand-in entry at once")
	asy.cache_unit(e, TEAM, "t1")
	check_eq(asy._nm_jobs.size(), 1, "one build per sheet and colour, however often it is asked for")
	check_eq(int(asy.steps.inline), 0, "nothing built on the main thread")
	var t0 := Time.get_ticks_msec()
	while asy.norm_built < 1 and Time.get_ticks_msec() - t0 < 20000:
		asy.flush_frame()
		OS.delay_msec(5)
	check_eq(asy.norm_built, 1, "built on a worker thread and landed")
	check(AC._imgs.get(file) is Image, "the decoded sheet went into the shared cache")
	check(not asy.busy(), "nothing left to do")
	var c1: Array = asy.cache_unit(e, TEAM, "t1")
	check(int(c1[2]) >= 0 and int(c1[16]) == 0, "re-cached on its own sheet")
	check_eq(int(c1[35]), int(ci[35]), "same block-A width")
	var same := true
	var n := 0
	for col in (spec.frames as Array).size():
		for row in [0, 3, 6]:
			inl.frame_src(ci, col, row)
			asy.frame_src(c1, col, row)
			if inl.out_src.size.x <= 0.0 or asy.out_src.size.x <= 0.0:
				same = same and inl.out_src.size == asy.out_src.size
				continue
			var ri: Image = (inl.atlas.pages[inl.out_page].img as Image).get_region(Rect2i(inl.out_src))
			var ra: Image = (asy.atlas.pages[asy.out_page].img as Image).get_region(Rect2i(asy.out_src))
			same = same and ri.get_data() == ra.get_data() and inl.out_flip == asy.out_flip
			n += 1
	check(same and n > 0, "same tinted cells as the in-line build (%d cells)" % n)


## Two synthetic split sheets (pre-decoded), the first with a two-man alive sheet drawn in another colour.
static func _v12e_defs() -> void:
	var fr := _frames_v()
	for d in ["t_v12e_a", "t_v12e_b"]:
		var vs := {"file": d + ".png", "mask": d + "_m.png", "fw": 60, "fh": 40, "pivot": [30, 30], "frames": fr,
			"anim61": {"track": ["move", "track_1", "track_2"], "recoil": "recoil", "damaged": "damaged"},
			"alive_sheets": {"2": {"file": d + "_2.png", "mask": d + "_m.png"}}}
		(AC._man["vehicles"] as Dictionary)[d] = vs
		AC._imgs[d + ".png"] = _sheet(fr.size(), 60, 40, 1, false)
		AC._imgs[d + "_m.png"] = _sheet(fr.size(), 60, 40, 1, true)
		var a2 := _sheet(fr.size(), 60, 40, 1, false)
		a2.adjust_bcs(0.5, 1.0, 1.0)
		AC._imgs[d + "_2.png"] = a2


static func _v12e_clear() -> void:
	for d in ["t_v12e_a", "t_v12e_b"]:
		(AC._man["vehicles"] as Dictionary).erase(d)
		for f in [d + ".png", d + "_m.png", d + "_2.png"]:
			AC._imgs.erase(f)
			for k in AC._sheets.keys():
				if String(k).begins_with(f + "|"):
					AC._sheets.erase(k)


static func _jobs_finished(ba) -> bool:
	for k in ba._nm_jobs:
		var id := int(ba._nm_jobs[k].id)
		if not (id == -2 or (id >= 0 and WorkerThreadPool.is_task_completed(id))):
			return false
	return true


func test_stand_in_rules_and_one_landing_per_frame() -> void:
	AC.load_all()
	_v12e_defs()
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	var e := {"id": 51, "def": "t_v12e_a", "owner": 0, "kind": "unit"}
	var eb := {"id": 52, "def": "t_v12e_b", "owner": 0, "kind": "unit"}
	ba.cache_unit(e, TEAM, "t0")
	ba.cache_unit(eb, TEAM, "t0")
	var t0 := Time.get_ticks_msec()
	while not _jobs_finished(ba) and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(5)
	check(_jobs_finished(ba), "both builds finished on worker threads")
	var up0: int = ba.atlas.uploads
	ba.flush_frame()
	check_eq(ba.norm_built, 1, "two finished builds: one lands this frame")
	check(ba.atlas.uploads - up0 <= 1, "one page upload this frame")
	ba.flush_frame()
	check_eq(ba.norm_built, 2, "the other one the next frame")
	var c1: Array = ba.cache_unit(e, TEAM, "t0")
	check(int(c1[2]) >= 0 and int(c1[16]) == 0, "drawn from its sheet")
	var e2 := e.duplicate()
	e2["squad_alive"] = 2
	var c2: Array = ba.cache_unit(e2, TEAM, "t0")
	check(is_same(c2, c1), "a man down: the previous picture of the same unit until the smaller squad's sheet lands")
	var e3 := e.duplicate()
	e3["owner"] = 1
	var c3: Array = ba.cache_unit(e3, Color(0.1, 0.5, 0.9), "t1")
	check(int(c3[2]) == -2 and int(c3[16]) == BatchArt.PENDING, "another side: the stand-in, never the other side's colour")
	t0 = Time.get_ticks_msec()
	while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	var c4: Array = ba.cache_unit(e2, TEAM, "t0")
	check(int(c4[2]) >= 0 and int(c4[16]) == 2, "then the two-man sheet")
	# cell (5, 3): its base red is 55; the tint shades by red only, so a red-0 cell tints alike on both sheets
	ba.frame_src(c4, 5, 3)
	var r4: Image = (ba.atlas.pages[ba.out_page].img as Image).get_region(Rect2i(ba.out_src))
	ba.frame_src(c1, 5, 3)
	var r1: Image = (ba.atlas.pages[ba.out_page].img as Image).get_region(Rect2i(ba.out_src))
	check(r4.get_data() != r1.get_data(), "the two-man sheet is its own picture")
	var c5: Array = ba.cache_unit(e3, Color(0.1, 0.5, 0.9), "t1")
	check(int(c5[2]) >= 0 and int(c5[16]) == 0, "and the other side's sheet in its colour")
	check_eq(int(ba.steps.inline), 0, "no sheet built on the main thread")
	_v12e_clear()


func test_hd_sheet_drawn_only_after_its_page_upload() -> void:
	AC.load_all()
	var fr := _frames_v()
	var vs := {"file": "t_v12h.png", "mask": "t_v12h_m.png", "fw": 60, "fh": 40, "pivot": [30, 30], "frames": fr,
		"anim61": {"track": ["move", "track_1", "track_2"], "recoil": "recoil", "damaged": "damaged"},
		"hd": {"k": 2, "file": "t_v12h@2x.png", "mask": "t_v12h@2x_m.png"}}
	(AC._man["vehicles"] as Dictionary)["t_v12h"] = vs
	AC._imgs["t_v12h.png"] = _sheet(fr.size(), 60, 40, 1, false)
	AC._imgs["t_v12h_m.png"] = _sheet(fr.size(), 60, 40, 1, true)
	AC._imgs["t_v12h@2x.png"] = _sheet(fr.size(), 60, 40, 2, false)
	AC._imgs["t_v12h@2x_m.png"] = _sheet(fr.size(), 60, 40, 2, true)
	var e := {"id": 61, "def": "t_v12h", "owner": 0, "kind": "unit"}
	var ba = BatchArt.new()
	ba.hd = true
	ba.hd_async = true
	check_eq(int(ba.cache_unit(e, TEAM, "t0")[44]), 1, "normal sheet while the hi-def one builds")
	var key := "hd|t_v12h@2x.png|t0"
	var t0 := Time.get_ticks_msec()
	while ba.hd_atlas.page_of(key) < 0 and Time.get_ticks_msec() - t0 < 20000:
		ba.hd_flush()
		OS.delay_msec(5)
	check(ba.hd_atlas.page_of(key) >= 0 and not ba._hd_live(key), "landed in the hi-def atlas, its page not uploaded yet")
	check_eq(int(ba.cache_unit(e, TEAM, "t0")[44]), 1, "so the unit keeps its normal sheet")
	var most := 0
	while ba.hd_built < 1 and Time.get_ticks_msec() - t0 < 20000:
		var u0: int = ba.hd_atlas.uploads
		ba.hd_flush()
		most = maxi(most, ba.hd_atlas.uploads - u0)
		OS.delay_msec(5)
	check_eq(ba.hd_built, 1, "drawable once the page with its mipmaps is uploaded")
	check_eq(most, 1, "one hi-def page upload per frame")
	var page: Dictionary = ba.hd_atlas.pages[ba.hd_atlas.page_of(key)]
	check((page.tex as ImageTexture).get_image().has_mipmaps(), "uploaded with mipmaps (made on a worker thread)")
	check_eq(int(ba.cache_unit(e, TEAM, "t0")[44]), 2, "then the hi-def sheet")
	(AC._man["vehicles"] as Dictionary).erase("t_v12h")
	for f in ["t_v12h.png", "t_v12h_m.png", "t_v12h@2x.png", "t_v12h@2x_m.png"]:
		AC._imgs.erase(f)


# ------------------------------------------------------------------ crew12's two changes
func test_rebuilt_sheet_keeps_own_columns_and_alive_hd_spec() -> void:
	var fr: Array = ["idle", "walk_a", "walk_b", "fire"]
	for k in ["walk", "run"]:
		for i in 6:
			fr.append("%s_%d" % [k, i])
	for k in [["crawl", 2], ["reload", 2], ["throw", 2], ["die", 3], ["idle", 2]]:
		for i in int(k[1]):
			fr.append("%s_%d" % [k[0], i])
	fr.append_array(["crouch", "prone", "fire_s", "fire_c", "fire_p", "wounded"])
	for rb in [false, true]:
		var spec := {"anim61": {"base": 4}, "frames": fr}
		if rb:
			spec["rebuilt12"] = {"how": "model"}
		var s := {"a61": BatchArt.inf_cols(fr), "wnd": fr.find("wounded")}
		BatchArt._a61_block(s, spec, fr)
		if rb:
			check_eq(int(s.a61.fire_s), fr.find("fire_s"), "rebuilt12: fire_s is its own column")
			check_eq(int((s.a61.walk as Array)[0]), fr.find("walk_0"), "rebuilt12: walk_0 its own column")
		else:
			check_eq(int(s.a61.fire_s), fr.find("fire"), "older sheet: fire_s points at fire (identity copy)")
	var full := {"fw": 24, "fh": 32, "pivot": Vector2(12, 28), "n": fr.size(), "file": "t_sq.png", "mask": "t_sq_m.png",
		"spec": {"hd": {"k": 2, "file": "t_sq@2x.png", "mask": "t_sq@2x_m.png"}, "facings": 8}, "blk": {}}
	var none := BatchArt.hd_alive_spec(full, {"file": "t_sq_2.png"})
	check(none.is_empty(), "no alive hi-def sheet: none")
	var a2 := BatchArt.hd_alive_spec(full, {"file": "t_sq_2.png", "mask": "t_sq_2_m.png", "hd": {"k": 2, "file": "t_sq_2@2x.png", "mask": "t_sq_2@2x_m.png"}})
	check_eq(String(a2.get("file", "")), "t_sq_2@2x.png", "alive hi-def file")
	check_eq(String(a2.get("nfile", "")), "t_sq_2.png", "joined columns come from the alive normal sheet")
	check(int(a2.fw) == 48 and int(a2.fh) == 64, "same doubled cell as the full sheet")
	check(not a2.has("lay") and not a2.has("img"), "own per-file caches")


# ------------------------------------------------------------------ army level of detail
func test_army_lod_steps_up_and_down_with_a_margin() -> void:
	var n := EL.ARMY_LOD1
	check_eq(EL.army_level(n, 0), 0, "at the line: still full detail")
	check_eq(EL.army_level(n + 1, 0), 1, "above the line: level 1")
	check_eq(EL.army_level(n, 1), 1, "back at the line: stays at level 1 (no flip every frame)")
	check_eq(EL.army_level(int(n * 0.8), 1), 1, "at 80 %: stays")
	check_eq(EL.army_level(int(n * 0.8) - 1, 1), 0, "below 80 %: full detail again")
	var m := EL.ARMY_LOD2
	check_eq(EL.army_level(m, 1), 1, "at the second line: level 1")
	check_eq(EL.army_level(m + 1, 1), 2, "above it: level 2")
	check_eq(EL.army_level(5000, 0), 2, "a huge crowd from full detail: straight to level 2")
	check_eq(EL.army_level(int(m * 0.8), 2), 2, "level 2 holds down to 80 %")
	check_eq(EL.army_level(int(m * 0.8) - 1, 2), 1, "below 80 %: level 1")
	check_eq(EL.army_level(10, 2), 0, "a few units: full detail at once")
	# level 2: every second frame keeps the last unit list, only while the zoom and window size are unchanged
	check(EL.army_reuse(2, 7, true) and not EL.army_reuse(2, 8, true), "level 2: odd frames keep the list, even frames rebuild")
	check(not EL.army_reuse(2, 7, false), "zoom or window size changed: rebuild")
	check(not EL.army_reuse(1, 7, true) and not EL.army_reuse(0, 7, true), "levels 0 and 1 rebuild every frame")
	check(EL.MOTION_CAP > EL.ARMY_LOD1, "the army level drops the motion layer before the old 700-unit cap does")


func test_army_lod_off_headless_and_env_overrides() -> void:
	var old := OS.get_environment("ARMY_LOD")
	OS.set_environment("ARMY_LOD", "")
	check(not EL.army_lod_default(), "headless (tests, tools): off by default, the full path stays")
	OS.set_environment("ARMY_LOD", "1")
	check(EL.army_lod_default(), "ARMY_LOD=1: on")
	OS.set_environment("ARMY_LOD", "0")
	check(not EL.army_lod_default(), "ARMY_LOD=0: off")
	OS.set_environment("ARMY_LOD", old)
	var el = EL.new()
	check(not bool(el.army_lod_on) and int(el.army_lod) == 0, "a new layer starts at full detail")
	el.free()


func test_fx12_mid_level_keeps_shots_and_drops_per_unit_dust() -> void:
	var tf = TFx12.new()
	var v = TFx12.View12.new()
	var fx = Fx12.new()
	fx.setup(v)
	fx.set_quality("high")
	v.snap = tf._snap(1, true, 0)
	fx._scan(v.snap)
	var n0: int = fx._act.size()
	check(n0 > 0, "full detail: moving units feed the dust / exhaust emitters (%d)" % n0)
	fx.lod = 1   # what the entity layer's army level sets (match_view copies entity_layer.lod)
	var made0: Dictionary = fx.made.duplicate()
	v.snap = tf._snap(2, true, 1)   # the first unit fires: no shot drawn for it lately, so the flag fallback fires
	fx._scan(v.snap)
	check_eq(fx._act.size(), 0, "mid level: no per-unit emitters scanned")
	check(int(fx.made.get("fire_flag", 0)) > int(made0.get("fire_flag", 0)), "a firing unit still gets its shot effect")
	var dust0 := int(fx.made.get("track_dust", 0)) + int(fx.made.get("footfall", 0)) + int(fx.made.get("exhaust", 0))
	for f in 60:
		if f % 3 == 0:
			v.snap = tf._snap(f / 3 + 3, true, 0)
		fx.tick(1.0 / 60.0)
	var dust1 := int(fx.made.get("track_dust", 0)) + int(fx.made.get("footfall", 0)) + int(fx.made.get("exhaust", 0))
	check_eq(dust1, dust0, "mid level: no dust, footfalls or exhaust made in a second of movement")
	fx.free()
