extends "res://tests/test_base.gd"
## G12 close-out, lane draw12z: turret, building, wreck and the other small sheets are built on worker threads in a
## windowed game (BatchArt._img / _sh_build), with the same pixels as the in-line build; a building keeps its earlier
## picture while its next state builds; and a bark follows its unit and stays where the unit died.

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const World12View = preload("res://presentation/hud/world12_view.gd")
const G5Art = preload("res://presentation/art/g5_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")

const TEAM := Color(0.85, 0.25, 0.2)


## A plain building (no G5 variant) whose built state has a team mask, and its build_1 state ("" when none).
static func _bld() -> Array:
	for def in AC.manifest().get("buildings", {}):
		var b: Dictionary = AC.manifest().buildings[def]
		var st: Dictionary = b.get("states", {})
		if G5Art.variant_of(b) != "" or not st.has("built") or not st.has("build_1"):
			continue
		var s: Dictionary = st.built
		if String(s.get("mask", "")) != "" and FileAccess.file_exists(AC.BASE + String(s.file)) and String(st.build_1.get("mask", "")) != "":
			return [String(def), String(s.file), String(s.mask), String(st.build_1.file), String(st.build_1.mask)]
	return []


static func _forget(files: Array) -> void:
	for f in files:
		AC._imgs.erase(f)
		for k in AC._sheets.keys():
			if String(k).begins_with(String(f) + "|"):
				AC._sheets.erase(k)


static func _wait(ba, n: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while ba.sh_built < n and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	return ba.sh_built >= n


static func _cells(ba) -> PackedByteArray:
	return (ba.atlas.pages[ba.out_page].img as Image).get_region(Rect2i(ba.out_src)).get_data()


func test_building_sheet_on_worker_thread_matches_inline() -> void:
	AC.load_all()
	var bd := _bld()
	if not check(not bd.is_empty(), "a plain building with a team mask and build stages"):
		return
	var e := {"id": 71, "def": bd[0], "owner": 1, "kind": "building", "built": true, "hp": 1.0, "size": 2}
	var inl = BatchArt.new()
	inl.hd = false
	inl.resolve_static(e, TEAM, "t1")
	check(inl.out_page >= 0, "in-line build: a page at once")
	var ref := _cells(inl)
	_forget([bd[1], bd[2]])
	var asy = BatchArt.new()
	asy.hd = false
	asy.norm_async = true
	asy.static_async = true
	asy._st_pf[""] = true   # no prefetch of rubble and resources in this test
	asy.resolve_static(e, TEAM, "t1")
	check_eq(asy.static_standins, 1, "first sight: not drawn yet while the sheet builds")
	check(asy.out_page < 0 and asy._tex_keys.is_empty(), "no team-coloured block in its place")
	check(not asy._ec.has(71), "nothing kept: it asks again next frame")
	check_eq(int(asy.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	check(asy._sh_jobs.has("%s|%s" % [bd[1], TEAM.to_html()]), "its sheet builds on a worker thread")
	check(asy._sh_jobs.size() >= 2, "the other states of its family start too (%d jobs)" % asy._sh_jobs.size())
	asy.resolve_static(e, TEAM, "t1")
	check(asy._sh_jobs.size() <= 9, "one build per sheet however often it is asked for")
	check(_wait(asy, asy._sh_jobs.size()), "built on worker threads and landed")
	check(not asy.busy(), "nothing left to do")
	asy.resolve_static(e, TEAM, "t1")
	check(asy.out_page >= 0, "drawn from its own sheet")
	check(_cells(asy) == ref, "same tinted pixels as the in-line build")
	check(asy.sh_wait_frames_max >= 1, "the wait is measured (%d frames, %.1f ms)" % [asy.sh_wait_frames_max, asy.sh_wait_ms_max])


func test_next_building_state_keeps_the_old_picture_until_it_lands() -> void:
	AC.load_all()
	var bd := _bld()
	if not check(not bd.is_empty(), "a plain building with build stages"):
		return
	_forget([bd[1], bd[2], bd[3], bd[4]])
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	ba._st_pf[""] = true
	ba._st_pf[bd[0] + "|t1"] = true   # no family prefetch: the next state is asked for only when shown
	var e := {"id": 72, "def": bd[0], "owner": 1, "kind": "building", "built": true, "hp": 1.0, "size": 2}
	ba.resolve_static(e, TEAM, "t1")
	check(_wait(ba, 1), "built state landed")
	ba.resolve_static(e, TEAM, "t1")
	var pg: int = ba.out_page
	var src: Rect2 = ba.out_src
	check(pg >= 0, "drawn from the built state")
	var e2 := e.duplicate()
	e2["built"] = false
	e2["progress"] = 0.5
	ba.resolve_static(e2, TEAM, "t1")
	check_eq(ba.static_standins, 1, "never missing again (only the first sight was)")
	check(ba.out_page == pg and ba.out_src == src, "the earlier picture while build_1 builds")
	var e3 := e2.duplicate()
	e3["owner"] = 2
	ba.resolve_static(e3, Color(0.2, 0.4, 0.9), "t2")
	check_eq(ba.static_standins, 2, "another colour: not drawn yet, never the old side's colour")
	check(_wait(ba, 2), "build_1 landed")
	ba.resolve_static(e2, TEAM, "t1")
	check(ba.out_page >= 0 and ba.out_src != src, "now drawn from build_1")


func test_turret_and_wreck_sheets_build_off_the_main_thread() -> void:
	AC.load_all()
	var def := ""
	var tt: Dictionary = {}
	for d in AC.manifest().get("vehicles", {}):
		var a = AC.manifest().vehicles[d].get("anim61")
		if a is Dictionary and a.get("turret") is Dictionary and String(a.turret.get("mask", "")) != "" \
				and AC.manifest().get("vehicle_wrecks", {}).has(d):
			def = String(d)
			tt = a.turret
			break
	if not check(def != "", "a vehicle with a turret sheet and a wreck"):
		return
	var inl = BatchArt.new()
	inl.hd = false
	var r0: Array = inl.turret_src(tt, TEAM, "t1")
	check(not r0.is_empty(), "in-line turret sheet")
	var ref := (inl.atlas.pages[int(r0[0])].img as Image).get_region(Rect2i(r0[1], Vector2(int(r0[2]), int(r0[3]) * 8))).get_data()
	var vw: Dictionary = AC.manifest().vehicle_wrecks[def]
	_forget([String(tt.file), String(tt.mask), String(vw.file)])
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	# G13 slice 7: every vehicle with such a turret and a wreck is an upgraded one now, whose prefetch reads other pictures (the next test)
	ba._sh_prefetch_unit(ba._unit_spec(def), def, TEAM)
	check(ba._sh_jobs.has("%s|%s" % [String(tt.file), TEAM.to_html()]), "prefetch starts the turret sheet")
	check(ba._sh_jobs.has(String(vw.file)), "prefetch starts the wreck sheet")
	check_eq(ba.sh_waits, 0, "a prefetch makes nothing wait")
	var r1: Array = ba.turret_src(tt, TEAM, "t1")
	check(r1.is_empty() and not ba._tur.has(String(tt.file) + "|t1"), "not built yet: no turret this frame, nothing kept")
	check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	var t0 := Time.get_ticks_msec()
	while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	check(not ba.busy(), "all landed")
	var r2: Array = ba.turret_src(tt, TEAM, "t1")
	check(not r2.is_empty(), "turret drawn from its sheet")
	if not r2.is_empty():
		var got := (ba.atlas.pages[int(r2[0])].img as Image).get_region(Rect2i(r2[1], Vector2(int(r2[2]), int(r2[3]) * 8))).get_data()
		check(got == ref, "same tinted turret pixels as the in-line build")
	var w := {"id": 73, "def": def, "owner": 1, "kind": "wreck", "facing": 0.0, "size": 2}
	ba.resolve_static(w, Color.WHITE, "-")
	check(ba.out_page >= 0 and ba.static_standins == 0, "the wreck is drawn from its sheet at once (prefetched)")


## G13 slice 7: the upgraded units (Cut13) are read frame by frame, but their wrecks are sheets like any other, and the main battle
## tank's turret has a file of its own: both are read as soon as the tank is on the map.
func test_an_upgraded_tank_has_its_turret_and_wreck_read_ahead() -> void:
	AC.load_all()
	var vw: Dictionary = AC.manifest().vehicle_wrecks.mbt
	check(Cut13.has("mbt") and Cut13.has("mbt_tur"), "the tank and its turret are read frame by frame")
	_forget([String(vw.file)])
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	ba.prefetch("mbt", 1, 0, TEAM, "t1")
	check(ba._sh_jobs.has(String(vw.file)), "prefetch starts the wreck sheet")
	check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	var t0 := Time.get_ticks_msec()
	while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	check(not ba.busy(), "all landed")
	var s: Dictionary = ba.cut.sets[ba.cut.set_of("mbt_tur", 1, TEAM, "t1")]
	var col := (s.frames as Array).find("turret")
	for r in 8:
		check(s.recs[int(s.units[col * 8 + r])] != null, "the turret in heading %d is read" % r)
	ba.resolve_static({"id": 75, "def": "mbt", "owner": 1, "kind": "wreck", "facing": 0.0, "size": 2}, Color.WHITE, "-")
	check(ba.out_page >= 0 and ba.static_standins == 0, "the wreck is drawn from its sheet at once (prefetched)")


## The IFV is read frame by frame, its small turret sheet whole: reading that one ahead must not go through Cut13.
func test_every_upgraded_unit_is_read_ahead_with_its_turret() -> void:
	AC.load_all()
	var veh: Dictionary = AC.manifest().vehicles
	var whole := 0
	for def in veh:
		var t13 = (veh[def].get("anim61", {}) as Dictionary).get("turret13") if veh[def].get("anim61", {}) is Dictionary else null
		if not t13 is Dictionary or not Cut13.has(def):
			continue
		var ba = BatchArt.new()
		ba.hd = false
		ba.norm_async = true
		ba.prefetch(def, 1, 1, TEAM, "t1")
		if Cut13.has(t13.sheet):
			check(ba.cut._set_ids.has("%s|1|t1" % t13.sheet), "%s: its turret is read frame by frame" % def)
		elif BatchArt.Turret13.of(def).own:
			whole += 1
			check(ba._nm_jobs.has(String(veh[t13.sheet].file) + "|t1"), "%s: its turret sheet is read ahead whole" % def)
		var t0 := Time.get_ticks_msec()
		while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
			ba.flush_frame()
			OS.delay_msec(5)
		check(not ba.busy(), "%s: all landed" % def)
	check(whole >= 1, "the IFV is such a one")


func test_in_line_when_static_async_off() -> void:
	AC.load_all()
	var bd := _bld()
	if bd.is_empty():
		return
	_forget([bd[1], bd[2]])
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	ba.static_async = false   # STATIC_ASYNC=0
	ba.resolve_static({"id": 74, "def": bd[0], "owner": 1, "kind": "building", "built": true, "hp": 1.0, "size": 2}, TEAM, "t1")
	check(ba.out_page >= 0 and ba._sh_jobs.is_empty(), "STATIC_ASYNC=0: built in line at once")
	check_eq(int(ba.steps.get("sh_inline", 0)), 1, "counted: one sheet built in line")


# ------------------------------------------------------------------ barks
class StubWorld:
	extends RefCounted
	var entities: Dictionary = {}
	var sys_state: Dictionary = {}


class StubEL:
	extends RefCounted
	var vis_units: Array = []
	var vis_sp := PackedVector2Array()


class StubMV:
	extends RefCounted
	var _world = StubWorld.new()
	var player_fid := 0
	var entity_layer = null
	var seen := true
	func world_readable() -> bool:
		return true
	func cell_visible(_c: Vector2i) -> bool:
		return seen
	func world_to_screen(p: Vector2) -> Vector2:
		return Vector2(p.x * 10.0, p.y * 5.0)


func test_bark_follows_its_unit_and_stays_where_it_died() -> void:
	var mv := StubMV.new()
	mv._world.entities[5] = {"id": 5, "kind": "unit", "owner": 0, "pos": Vector2(3, 3), "hp": 50.0}
	mv._world.entities[6] = {"id": 6, "kind": "unit", "owner": 1, "pos": Vector2(20, 3), "hp": 50.0}
	var v = World12View.new()
	v.mv = mv
	v._on_events([{"type": "ForgeBark", "owner": 0, "id": 5, "pos": Vector2(3, 3), "name": "Shedge", "native": "zunze", "subtitle": "Moving."},
		{"type": "ForgeBark", "owner": 1, "id": 6, "pos": Vector2(20, 3), "name": "Kor", "native": "ak", "subtitle": "Holding position."}])
	check_eq(v.barks.size(), 2, "two barks shown")
	var b0: Dictionary = v.barks[0]
	var b1: Dictionary = v.barks[1]
	mv._world.entities[5].pos = Vector2(8, 3)
	v.follow_barks()
	check_eq(v.bark_point(b0), mv.world_to_screen(Vector2(8, 3)), "own unit moved: the bark moved with it")
	mv.entity_layer = StubEL.new()
	mv.entity_layer.vis_units = [mv._world.entities[6], mv._world.entities[5]]
	mv.entity_layer.vis_sp = PackedVector2Array([Vector2(201, 14), Vector2(83, 16)])
	v.follow_barks()
	check_eq(v.bark_point(b0), Vector2(83, 16), "drawn this frame: over the point the unit was drawn at")
	mv.seen = false
	mv._world.entities[6].pos = Vector2(26, 3)
	mv.entity_layer.vis_units = [mv._world.entities[5]]
	mv.entity_layer.vis_sp = PackedVector2Array([Vector2(84, 16)])
	v.follow_barks()
	check_eq(v.bark_point(b1), mv.world_to_screen(Vector2(20, 3)), "enemy gone into the fog: stays where last seen")
	check_eq(v.bark_point(b0), Vector2(84, 16), "own unit followed in the fog too")
	mv._world.entities.erase(5)
	mv.entity_layer.vis_units = []
	mv.entity_layer.vis_sp = PackedVector2Array()
	v.follow_barks()
	check_eq(v.bark_point(b0), Vector2(84, 16), "unit died: the bark stays where it was last drawn")
	check_eq(int(b0.id), -1, "and no longer follows anything")
	mv._world.entities[5] = {"id": 5, "kind": "unit", "owner": 0, "pos": Vector2(40, 40), "hp": 50.0}
	v.follow_barks()
	check_eq(v.bark_point(b0), Vector2(84, 16), "a new unit with the same id does not move it")
	v._process(World12View.BARK_S + 0.1)
	check(v.barks.is_empty(), "gone after %.1f s" % World12View.BARK_S)
	v.free()


# ------------------------------------------------------------------ drawfix12: the other worker-thread paths
## A manifest entry (any section) of the given key that is a Dictionary with a "file" on disk: [def, entry[key]] or [].
static func _entry_with(key: String) -> Array:
	var man: Dictionary = AC.manifest()
	for sect in man:
		if not (man[sect] is Dictionary):
			continue
		for d in man[sect]:
			var v = man[sect][d]
			if v is Dictionary and v.get(key) is Dictionary and _exists(String(v[key].get("file", ""))):
				return [String(d), v[key]]
	return []


static func _exists(f: String) -> bool:
	return f != "" and FileAccess.file_exists(f if f.begins_with("res://") else AC.BASE + f)


static func _page_bytes(ba, page: int, src: Rect2) -> PackedByteArray:
	return (ba.atlas.pages[page].img as Image).get_region(Rect2i(src)).get_data()


## Keeps calling flush_frame until nothing is left (worker builds landed).
static func _drain(ba) -> bool:
	var t0 := Time.get_ticks_msec()
	while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	return not ba.busy()


static func _async_ba():
	var ba = BatchArt.new()
	ba.hd = false
	ba.norm_async = true
	ba.static_async = true
	return ba


func test_effect_sheet_on_worker_thread() -> void:
	AC.load_all()
	var name := ""
	var fx: Dictionary = AC.manifest().get("effects", {})
	for n in fx:   # a team-tinted effect when there is one (the tint runs on the worker too)
		if _exists(String(fx[n].get("file", ""))) and (name == "" or String(fx[n].get("mask", "")) != ""):
			name = String(n)
			if String(fx[n].get("mask", "")) != "":
				break
	if not check(name != "", "an effect with art"):
		return
	var sp: Dictionary = fx[name]
	var inl = BatchArt.new()
	inl.hd = false
	check(inl.resolve_fx(name, TEAM, "t1", 1), "in-line effect frame")
	var ref := _page_bytes(inl, inl.out_page, inl.out_src)
	_forget([String(sp.file), String(sp.get("mask", ""))])
	var ba = _async_ba()
	check(not ba.resolve_fx(name, TEAM, "t1", 1), "first ask: not drawn while it builds")
	check(not ba._fxc.has(name + "|t1"), "nothing kept: asked again next frame")
	check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	var key := "%s|%s" % [String(sp.file), TEAM.to_html()] if String(sp.get("mask", "")) != "" else String(sp.file)
	check(ba._sh_jobs.has(key), "its sheet builds on a worker thread")
	check(_drain(ba), "landed")
	check(ba.resolve_fx(name, TEAM, "t1", 1), "drawn once landed")
	check(_page_bytes(ba, ba.out_page, ba.out_src) == ref, "same pixels as the in-line build")


func test_shadow_sheet_on_worker_thread() -> void:
	AC.load_all()
	var def := ""
	var sh: Dictionary = {}
	var man: Dictionary = AC.manifest()
	for sect in man:
		if def != "" or not (man[sect] is Dictionary):
			continue
		for d in man[sect]:
			var s = G5Art.unit_spec(String(d)).get("shadow_sheet") if man[sect][d] is Dictionary and man[sect][d].has("shadow_sheet") else null
			if s is Dictionary and _exists(String(s.get("file", ""))):
				def = String(d)
				sh = s
				break
	if not check(def != "", "a unit with a shadow sheet"):
		return
	var inl = BatchArt.new()
	inl.hd = false
	check(inl.resolve_shadow(def, 3), "in-line shadow")
	var ref := _page_bytes(inl, inl.out_page, inl.out_src)
	_forget([String(sh.file)])
	var ba = _async_ba()
	check(not ba.resolve_shadow(def, 3), "first ask: no shadow while it builds")
	check(not ba._shadow.has(def), "nothing kept (no procedural ellipse cached in its place)")
	check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	check(ba._sh_jobs.has(String(sh.file)), "its sheet builds on a worker thread")
	check(_drain(ba), "landed")
	check(ba.resolve_shadow(def, 3), "drawn once landed")
	check(_page_bytes(ba, ba.out_page, ba.out_src) == ref, "same pixels as the in-line build")


func test_timber_layer_on_worker_thread() -> void:
	AC.load_all()
	var probe = BatchArt.new()
	probe.hd = false
	var def := ""
	var man: Dictionary = AC.manifest()
	for sect in man:
		if def != "" or not (man[sect] is Dictionary):
			continue
		for d in man[sect]:
			if man[sect][d] is Dictionary and man[sect][d].has("w12") and probe.w12_of(String(d)).get("layers") is Dictionary:
				def = String(d)
				break
	if not check(def != "", "a timber vehicle with layer sheets"):
		return
	var ly: Dictionary = probe.w12_of(def).layers
	var cells: PackedInt32Array = ly.cells
	var lid := -1
	var row := 0
	for q in range(0, cells.size(), 7):
		if cells[q] >= 0 and cells[q] < (ly.pages as Array).size():
			lid = (q / 7) / 8
			row = (q / 7) % 8
			break
	if not check(lid >= 0, "a drawn layer cell"):
		return
	var pg: int = cells[(lid * 8 + row) * 7]
	var file := String(ly.pages[pg])
	var mask := String(ly.masks[pg]) if pg < (ly.masks as Array).size() else ""
	var inl = BatchArt.new()
	inl.hd = false
	check(inl.resolve_w12(def, lid, row, false, TEAM, "t1"), "in-line layer")
	var ref := _page_bytes(inl, inl.out_page, inl.out_src)
	_forget([file, mask])
	var ba = _async_ba()
	ba.w12_of(def)   # its unit spec first (not part of this path)
	var n0 := int(ba.steps.get("sh_inline", 0))
	check(not ba.resolve_w12(def, lid, row, false, TEAM, "t1"), "first ask: layer not drawn while it builds")
	check(not ba._w12c.has("%s|%d|n|t1" % [def, pg]), "nothing kept: asked again next frame")
	check_eq(int(ba.steps.get("sh_inline", 0)), n0, "nothing built on the main thread")
	check(ba._sh_jobs.has("%s|%s" % [file, TEAM.to_html()] if mask != "" else file), "its sheet builds on a worker thread")
	check(_drain(ba), "landed")
	check(ba.resolve_w12(def, lid, row, false, TEAM, "t1"), "drawn once landed")
	check(_page_bytes(ba, ba.out_page, ba.out_src) == ref, "same pixels as the in-line build")


func test_spin_gutter_sheet_on_worker_thread() -> void:
	AC.load_all()
	var fw := 30
	var fh := 20
	for hd in [false, true]:
		var k := 2 if hd else 1
		var img := Image.create(4 * fw * k, 8 * fh * k, false, Image.FORMAT_RGBA8)
		for c in 4:
			for r in 8:
				img.fill_rect(Rect2i(c * fw * k, r * fh * k, fw * k, fh * k), Color8(40 * c + 10, 25 * r + 5, 200, 255))
		var f := "t_drawfix12_spin%s.png" % ("@2x" if hd else "")
		AC._imgs[f] = img
		var sp12 := {"file": "t_drawfix12_spin.png", "hd_file": "t_drawfix12_spin@2x.png", "n": 4, "fw": fw, "fh": fh, "pivot": Vector2(15, 16), "facings": 8}
		var ba = _async_ba()
		var key := f + ("|hd" if hd else "")
		check(not ba.resolve_spin(sp12, 2, 5, hd), "first ask: not drawn while its gutter sheet builds (hd=%s)" % str(hd))
		check(not ba._spc.has(key), "nothing kept (hd=%s)" % str(hd))
		check(ba._sh_jobs.has("gut|" + key), "the gutter sheet builds on a worker thread (hd=%s)" % str(hd))
		check(_drain(ba), "landed (hd=%s)" % str(hd))
		check(ba._gut.has(key), "the gutter sheet is waiting for its caller (hd=%s)" % str(hd))
		check(ba.resolve_spin(sp12, 2, 5, hd), "drawn once landed (hd=%s)" % str(hd))
		check(not ba._gut.has(key), "taken into the atlas (hd=%s)" % str(hd))
		var at = ba.hd_atlas if hd else ba.atlas
		var cols := 4
		var gp := BatchArt.HD_GAP if hd else BatchArt.SPIN_GAP
		var want := BatchArt.gutter_sheet(img, fw * k, fh * k, cols, 8, gp, hd)
		var got := (at.pages[at.page_of("spin|" + f)].img as Image).get_region(Rect2i(at.rect_of("spin|" + f))).get_data()
		check(got == want.get_data(), "the same layout as gutter_sheet in line (hd=%s)" % str(hd))
		check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread (hd=%s)" % str(hd))
		AC._imgs.erase(f)


func test_wake_or_wall_sheet_on_worker_thread() -> void:
	AC.load_all()
	var ent := _entry_with("wake")
	if ent.is_empty():
		ent = _entry_with("sink")
	if not check(not ent.is_empty(), "a sub-sheet (wake or sink) with art"):
		return
	var spec: Dictionary = ent[1]
	var inl = BatchArt.new()
	inl.hd = false
	check(inl.resolve_sheet(spec, 0, 1), "in-line sub-sheet")
	var ref := _page_bytes(inl, inl.out_page, inl.out_src)
	_forget([String(spec.file)])
	var ba = _async_ba()
	check(not ba.resolve_sheet(spec, 0, 1), "first ask: not drawn while it builds")
	check(not ba._shc.has(String(spec.file)), "nothing kept: asked again next frame")
	check_eq(int(ba.steps.get("sh_inline", 0)), 0, "nothing built on the main thread")
	check(ba._sh_jobs.has(String(spec.file)), "its sheet builds on a worker thread")
	check(_drain(ba), "landed")
	check(ba.resolve_sheet(spec, 0, 1), "drawn once landed")
	check(_page_bytes(ba, ba.out_page, ba.out_src) == ref, "same pixels as the in-line build")


# ------------------------------------------------------------------ drawfix12: rotated build stages
func test_rotated_build_stage_prefetches_its_family() -> void:
	AC.load_all()
	var def := ""
	var b: Dictionary = {}
	for d in AC.manifest().get("buildings", {}):
		var st: Dictionary = AC.manifest().buildings[d].get("states", {})
		if st.has("rot_1_build_0") and st.has("rot_1_build_1") and st.has("rot_1"):
			def = String(d)
			b = AC.manifest().buildings[d]
			break
	if not check(def != "", "a rotated building with build stages"):
		return
	var fs: Array = []
	for n in b.states:
		fs.append_array([String(b.states[n].get("file", "")), String(b.states[n].get("mask", ""))])
	_forget(fs)
	var ba = _async_ba()
	ba._st_pf[""] = true
	ba._sh_prefetch_bld(b, def, "rot_1_build_0", TEAM, "t1")
	for n in ["rot_1_build_1", "rot_1_build_2", "rot_1"]:
		if b.states.has(n):
			var s: Dictionary = b.states[n]
			var k := "%s|%s" % [String(s.file), TEAM.to_html()] if String(s.get("mask", "")) != "" else String(s.file)
			check(ba._sh_jobs.has(k), "%s prefetched with rot_1_build_0" % n)
	check(ba._sh_jobs.size() <= 8, "at most 8 states (%d)" % ba._sh_jobs.size())
	check_eq(ba.sh_waits, 0, "a prefetch makes nothing wait")
	_drain(ba)


func test_family_names() -> void:
	var want := {"rot_1_build_0": "rot_1", "rot_3_build_2": "rot_3", "rot_1_damaged": "rot_1", "rot_1_fire": "rot_1",
		"rot_1": "rot_1", "build_2": "built", "built": "built", "damaged": "built", "conn_5_open": "conn_5",
		"conn_5_damaged": "conn_5", "field_2_build_1": "field_2"}
	for st in want:
		check_eq(BatchArt.bld_family(st), want[st], "family of " + st)


# ------------------------------------------------------------------ drawfix12: airfield tiles
func test_airfield_tiles_go_through_the_worker_path() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/view/entity_layer.gd")
	var i := src.find("art._whole(\"strip|\"")
	check(i > 0, "the airfield tile draw is there")
	var blk := src.substr(maxi(0, i - 600), 900)
	check(not blk.contains("ArtCatalog._image(f)"), "tile pictures are not decoded on the main thread")
	check(blk.contains("art._img(f,") and blk.contains("art.sh_wait"), "they go through BatchArt._img (worker thread in a window)")
	check(blk.contains("if not pend"), "a field with a tile still decoding is built again next frame")


# ------------------------------------------------------------------ drawmain12: icons, decor, production prefetch
const LodIcons = preload("res://presentation/view/lod_icons.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")


func test_stand_in_icon_read_on_worker_thread() -> void:
	AC.load_all()
	var li := LodIcons.new()
	var cls := "vehicle"
	var spec: Dictionary = (AC.manifest().get("lod_icons", {}) as Dictionary).get("*", {}).get(cls, {})
	if not check(not spec.is_empty(), "the manifest has a vehicle stand-in icon"):
		return
	var f := String(spec.file)
	check(LodIcons.files().has(f), "the icon list has it")
	_forget([f])
	var ba = _async_ba()
	li.art = ba
	var d0: int = AC.main_decodes
	var r: Array = li.icon(ba.atlas, "nobody", cls)
	check_eq(String(r[0]), "lod:dot:" + cls, "the dot while its picture is read")
	check_eq(AC.main_decodes, d0, "nothing read on the main thread")
	check(ba._sh_jobs.has(f), "its picture is read on a worker thread")
	check_eq(li.dot_waits, 1, "one dot answer counted")
	check(_drain(ba), "read and landed")
	r = li.icon(ba.atlas, "nobody", cls)
	check_eq(String(r[0]), "lod:nobody|" + cls, "then its own picture")
	check(ba.atlas.page_of(String(r[0])) >= 0, "in the atlas")
	check_eq(AC.main_decodes, d0, "still nothing read on the main thread")
	var li2 := LodIcons.new()   # no art (tests, tools): read in line as before
	_forget([f])
	r = li2.icon(ba.atlas, "nobody2", cls)
	check_eq(String(r[0]), "lod:nobody2|" + cls, "without a worker path: its picture at once")
	check_eq(AC.main_decodes, d0 + 1, "read in line")


func test_icon_prefetch_starts_every_icon() -> void:
	AC.load_all()
	var li := LodIcons.new()
	var fs := LodIcons.files()
	_forget(fs)
	var ba = _async_ba()
	li.art = ba
	li.prefetch()
	for f in fs:
		check(ba._sh_jobs.has(f), "%s is read on a worker thread" % f)
	check_eq(ba.sh_waits, 0, "a prefetch makes nothing wait")
	_drain(ba)


func test_decor_pictures_wait_for_worker_reads() -> void:
	AC.load_all()
	var man: Dictionary = AC.manifest()
	var poi_id := ""
	for k in man.get("poi_decor", {}):
		poi_id = String(k)
		break
	var trees: Array = []
	for d in man.get("decor", {}).get("tree", []):
		trees.append(String(d.file))
	if not check(poi_id != "" and not trees.is_empty(), "the manifest has POIs and trees"):
		return
	var pf := String(man.poi_decor[poi_id].file)
	_forget(trees + [pf])
	var el = EntityLayer.new()
	el.art = _async_ba()
	var ww := {"map": {"decor": [{"id": poi_id, "cell": Vector2i(2, 2)}]}}
	var d0: int = AC.main_decodes
	check(not el._decor_files_ready(ww), "not ready while the pictures are read")
	check(el._decor_files.has(pf) and el._decor_files.has(trees[0]), "the POI and the tree pictures are listed")
	check(el.art._sh_jobs.has(pf) and el.art._sh_jobs.has(trees[0]), "read on worker threads")
	check_eq(AC.main_decodes, d0, "nothing read on the main thread")
	check(_drain(el.art), "landed")
	check(el._decor_files_ready(ww), "ready once landed")
	check_eq(AC.main_decodes, d0, "still nothing read on the main thread")
	el.art = BatchArt.new()   # no worker path (headless): ready at once, _build_decor reads in line as before
	el._decor_files.clear()
	check(el._decor_files_ready(ww), "in line without a worker path")
	el.free()


# drawmain12b: a small map world and match view, enough for EntityLayer._build_decor.
class MapWorld:
	extends RefCounted
	var entities: Dictionary = {}
	var sys_state: Dictionary = {}
	var map: Dictionary = {}


class MapMV:
	extends RefCounted
	var _world = MapWorld.new()
	func world_to_screen(p: Vector2) -> Vector2:
		return Vector2(p.x * 10.0, p.y * 5.0)


static func _first_poi(skip := "") -> String:
	for k in AC.manifest().get("poi_decor", {}):
		if String(k) != skip and FileAccess.file_exists(AC.BASE + String(AC.manifest().poi_decor[k].file)):
			return String(k)
	return ""


static func _decor_pics() -> Array:
	var out: Array = []
	var lists: Dictionary = AC.manifest().get("decor", {})
	for k in ["tree", "rock"]:
		for d in lists.get(k, []):
			if not out.has(String(d.file)):
				out.append(String(d.file))
	return out


## An entity layer on a 4 x 4 map with one POI, its worker path on, the POI and decor pictures not read yet.
func _decor_el(poi_id: String):
	var el = EntityLayer.new()
	el.art = _async_ba()
	el.icons.art = el.art
	var mv := MapMV.new()
	var t := PackedByteArray()
	t.resize(16)
	mv._world.map = {"w": 4, "h": 4, "terrain": t, "decor": [{"id": poi_id, "cell": Vector2i(1, 1)}]}
	el.mv = mv
	_forget(_decor_pics() + [String(AC.manifest().poi_decor[poi_id].file)])
	return el


func test_build_decor_waits_then_builds_once_read() -> void:
	AC.load_all()
	var poi_id := _first_poi()
	if not check(poi_id != "", "the manifest has a POI"):
		return
	var el = _decor_el(poi_id)
	var d0: int = AC.main_decodes
	el._build_decor()
	check(el._decor_wait, "the decor waits for its pictures")
	check_eq(int(el.poi_count), 0, "nothing built yet")
	check_eq(AC.main_decodes, d0, "nothing read on the main thread")
	el._decor_step()
	check(el._decor_wait and int(el.poi_count) == 0, "still waiting while they are read")
	check(_drain(el.art), "read and landed")
	el._decor_step()
	check(not el._decor_wait, "no longer waiting")
	check(int(el.poi_count) >= 1, "the POI is built once its picture landed")
	check_eq(AC.main_decodes, d0, "still nothing read on the main thread")
	el.free()


## The reviewer's case: a paused match (or the editor) at far zoom, where the far-list key never changes. Each frame is
## a _refresh in short: reuse the last list (_far_reuse), or build it (decor step, icons, flush_frame, _far_done).
func test_far_zoom_paused_still_lands_reads_and_builds_decor() -> void:
	AC.load_all()
	var poi_id := _first_poi()
	var cls := "vehicle"
	var ispec: Dictionary = (AC.manifest().get("lod_icons", {}) as Dictionary).get("*", {}).get(cls, {})
	if not check(poi_id != "" and not ispec.is_empty(), "the manifest has a POI and a vehicle stand-in icon"):
		return
	var el = _decor_el(poi_id)
	_forget([String(ispec.file)])
	var d0: int = AC.main_decodes
	var key := [100, Vector2(0.4, 0.4), Vector2(1600, 900), 0, 50, 0, true]   # the same every frame: paused
	var vr := Rect2(0, 0, 4000, 2000)
	el._build_decor()   # setup
	check(el._decor_wait, "the decor waits for its pictures")
	var ic: Array = []
	var full := 0
	var reused := 0
	var reused_waiting := 0
	for f in 3000:
		var waiting: bool = el._decor_wait
		if el._far_reuse(key, vr):
			reused += 1
			if waiting:
				reused_waiting += 1
		else:
			full += 1
			var dw0: int = el.icons.dot_waits
			el._decor_step()
			ic = el.icons.icon(el.art.atlas, "nobody", cls)
			el.art.flush_frame()
			el._far_key = key
			el._far_rect = vr
			el._far_done(true, dw0)
		if not el._decor_wait and not ic.is_empty() and String(ic[0]) == "lod:nobody|" + cls and not el._far_pend:
			break
		OS.delay_msec(2)
	check(not el._decor_wait and int(el.poi_count) >= 1, "the decor is built in the paused far view (%d full frames)" % full)
	check(not ic.is_empty() and String(ic[0]) == "lod:nobody|" + cls, "the stand-in icon gets its own picture, not the dot")
	check_eq(reused_waiting, 0, "no frame reuses the last list while the decor waits")
	check(el._far_reuse(key, vr), "then the far list is reused again")
	check_eq(AC.main_decodes, d0, "nothing read on the main thread")
	el.free()


func test_far_reuse_lands_reads_and_rebuilds_after() -> void:
	AC.load_all()
	var f := String(LodIcons.files()[0]) if not LodIcons.files().is_empty() else ""
	if not check(f != "", "an icon picture"):
		return
	var el = EntityLayer.new()
	el.art = _async_ba()
	_forget([f])
	var key := [7, Vector2.ONE]
	var vr := Rect2(0, 0, 100, 100)
	el._far_key = key
	el._far_rect = vr
	el.art._img(f, "", Color.WHITE, false)   # a read started earlier, nothing on screen waits for it
	var t0 := Time.get_ticks_msec()
	var landed := false
	while Time.get_ticks_msec() - t0 < 20000:
		el._far_key = key
		check(el._far_reuse(key, vr), "nothing pending: the list is reused")
		if AC._imgs.has(f):
			landed = true
			break
		OS.delay_msec(5)
	check(landed, "a reused frame still lands the read")
	check(el._far_key.is_empty(), "and the next frame is built in full, so what landed is drawn")
	el._far_pend = true
	el._far_key = key
	check(not el._far_reuse(key, vr), "never reused while the last list waited on pictures")
	el.free()


func test_decor_reads_come_after_what_is_on_screen() -> void:
	AC.load_all()
	var poi_id := _first_poi()
	var ispec: Dictionary = (AC.manifest().get("lod_icons", {}) as Dictionary).get("*", {}).get("vehicle", {})
	var pics := _decor_pics()
	if not check(poi_id != "" and not ispec.is_empty() and pics.size() >= BatchArt.SH_JOBS + 2, "enough decor pictures"):
		return
	var el = _decor_el(poi_id)
	var ba = el.art
	var vf := String(ispec.file)
	_forget([vf])
	check(not el._decor_files_ready(el.mv._world), "decor reads started")
	for p in pics:
		check(ba._sh_jobs.has(p) and not bool(ba._sh_jobs[p].vis), "%s is read as a prefetch (vis false)" % p)
	ba._img(vf, "", Color.WHITE)   # something on screen asks for a picture after them
	check(ba._sh_jobs.has(vf) and bool(ba._sh_jobs[vf].vis), "the on-screen read is a visible job")
	var t0 := Time.get_ticks_msec()
	var queued := -1
	while Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		if not ba._sh_jobs.has(vf) or int(ba._sh_jobs[vf].id) != -1:
			queued = 0
			for p in pics:
				if ba._sh_jobs.has(p) and int(ba._sh_jobs[p].id) == -1:
					queued += 1
			break
		OS.delay_msec(2)
	check(queued > 0, "the on-screen read starts before decor reads queued ahead of it (%d still queued)" % queued)
	_drain(ba)
	el.free()


func test_decor_list_follows_the_map() -> void:
	AC.load_all()
	var a := _first_poi()
	var b := _first_poi(a)
	if not check(a != "" and b != "", "two POIs"):
		return
	var fb := String(AC.manifest().poi_decor[b].file)
	if fb == String(AC.manifest().poi_decor[a].file):
		return
	var el = _decor_el(a)
	el._build_decor()
	check(_drain(el.art), "landed")
	el._decor_step()
	check(not el._decor_wait and el._decor_files.has(String(AC.manifest().poi_decor[a].file)), "built with POI a")
	_forget([fb])
	el.mv._world.map.decor = [{"id": b, "cell": Vector2i(1, 1)}]   # the map changes (an editor edit, a new map)
	var d0: int = AC.main_decodes
	el._build_decor()
	check(el._decor_files.has(fb), "the new POI's picture is listed")
	check(el._decor_wait and el.art._sh_jobs.has(fb), "and read on a worker thread")
	check_eq(AC.main_decodes, d0, "not read on the main thread")
	_drain(el.art)
	el.free()


func test_prefetch_pass_starts_queued_units() -> void:
	AC.load_all()
	var el = EntityLayer.new()
	el.art = _async_ba()
	var pid := ""
	for p in Content.table("production"):
		var sp: Array = (Content.table("production")[p] as Dictionary).get("spawns", [])
		if sp.size() == 1 and not el.art._unit_spec(String(sp[0])).is_empty():
			pid = String(p)
			break
	if not check(pid != "", "a production item with unit art"):
		el.free()
		return
	el._team[1] = TEAM
	el._ck[1] = "t1"
	var ents := {40: {"owner": 1, "queue": [{"item": pid, "progress": 0.0}]}}
	var statics := {40: {}}
	var e := PackedInt32Array()
	el._prefetch_pass(1, 0, e, {}, e, e, PackedStringArray(), true, ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 0, "not a pass frame")
	el._prefetch_pass(EntityLayer.PREFETCH_EVERY, 0, e, {}, e, e, PackedStringArray(), false, ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 0, "no live world: queues are not read")
	el._prefetch_pass(EntityLayer.PREFETCH_EVERY, 0, e, {}, e, e, PackedStringArray(), true, ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 1, "a pass frame with the live world starts the queued unit's sheet")
	_drain(el.art)
	el.free()


func test_production_queue_prefetches_unit_sheets() -> void:
	AC.load_all()
	var pid := ""
	var unit := ""
	var pcut := ""                   # G13 slice 7: the same for a unit whose sheets are cut into single pictures
	var ucut := ""
	var el = EntityLayer.new()
	el.art = _async_ba()
	for p in Content.table("production"):
		var sp: Array = (Content.table("production")[p] as Dictionary).get("spawns", [])
		if sp.size() == 1 and not el.art._unit_spec(String(sp[0])).is_empty():
			if Cut13.has(String(sp[0])):
				if pcut == "":
					pcut = String(p)
					ucut = String(sp[0])
			elif pid == "":
				pid = String(p)
				unit = String(sp[0])
	check(pcut != "", "a production item whose unit has a cut file")
	if not check(pid != "", "a production item with unit art"):
		el.free()
		return
	var s: Dictionary = el.art._unit_spec(unit)
	var key := String(G5Art.squad_sheet(s.spec, 0).file) + "|t1"
	el._team[1] = TEAM
	el._ck[1] = "t1"
	var ents := {40: {"owner": 1, "queue": [{"item": pid, "progress": 0.0}]}, 41: {"owner": 1, "queue": []}, 42: {"kind": "resource"}}
	var statics := {40: {}, 41: {}, 42: {}}
	el._prefetch_queued(ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 1, "the queued unit's sheet starts")
	check(el.art._nm_jobs.has(key) or el.art.atlas.page_of(key) >= 0, "its sheet builds on a worker thread")
	check(not bool(el.art._nm_jobs.get(key, {"vis": false}).vis), "as a prefetch (after what is on screen)")
	el._prefetch_queued(ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 1, "once per item and side")
	_drain(el.art)
	check(el.art.atlas.page_of(key) >= 0, "landed before the unit leaves its factory")
	# a cut unit: its standing pictures, in all eight headings, are asked for from its file and there before it leaves the factory
	ents[41].queue = [{"item": pcut, "progress": 0.0}]
	el._prefetch_queued(ents, statics, Color.WHITE)
	check_eq(el.queued_prefetches, 2, "the queued cut unit's pictures start")
	check(el.art.cut.busy(), "%s: they are being read" % ucut)
	_drain(el.art)
	check(el.art.cut.sets.size() == 1 and el.art.cut.sets[0].def == ucut, "%s: its cut file is open" % ucut)
	for si in el.art.cut.sets:
		var idle: int = (si.frames as Array).find("idle")
		for r in 8:
			var rec = si.recs[int(si.units[idle * 8 + r])]
			check(rec != null and rec.tex is Texture2D, "%s: standing picture, heading %d, landed" % [ucut, r])
	el.free()
