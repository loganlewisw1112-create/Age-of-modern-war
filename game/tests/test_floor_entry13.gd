extends "res://tests/test_base.gd"
## B-095: the first entry to a bunker floor froze the game (fx50: about 630-670 ms at f11420ec on the practice portal floor). The floor view's
## own art (_load_art, about 145 ms) was decoded on the entry, and the hi-def sheets of the floor's units were requested only at open(), with no
## lead. The art is now loaded once per session and decoded on the worker pool from match start; the bunker switch requests the sheets of the
## player's bunker units when it is bound and every PREFETCH_EVERY frames on the surface. The pictures must not change: the art is compared
## texture by texture with the loader before B-095, kept below as the reference.

const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const UnderViewSwitch = preload("res://presentation/view/under_view_switch.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")


## The view / switch scripts; FLOOR_ENTRY_SRC names a folder with other copies (the fail-first run on the f11420ec ones in a scratch folder).
func _ufv():
	var d := OS.get_environment("FLOOR_ENTRY_SRC")
	return load(d + "/under_floor_view.gd") if d != "" else UnderFloorView


func _uvs():
	var d := OS.get_environment("FLOOR_ENTRY_SRC")
	return load(d + "/under_view_switch.gd") if d != "" else UnderViewSwitch


func _has(s, method: String) -> bool:
	for m in (s as Script).get_script_method_list():
		if String(m.name) == method:
			return true
	return false


## The loader before B-095 (UnderFloorView._load_art and PortalView13.load_art at f11420ec): every texture made at once on the main thread.
## Test-only reference.
func _ref_tex(path: String, fallback: bool) -> Texture2D:
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		var im := Image.new()
		if not bytes.is_empty() and im.load_png_from_buffer(bytes) == OK:
			return ImageTexture.create_from_image(im)
	if fallback and ResourceLoader.exists(path):
		var t = load(path)
		if t is Texture2D:
			return t
	return null


func _ref_art() -> Dictionary:
	var out := {"tex": {}, "props": {}, "tiles": {}, "portal": {}}
	var pm = JSON.parse_string(FileAccess.get_file_as_string(PortalView13.DIR + "manifest.json"))
	for name in pm.get("props", {}):
		var t := _ref_tex(PortalView13.DIR + String(pm.props[name].file), false)
		if t != null:
			out.portal[name] = t
	var art: String = UnderFloorView.ART
	var man = JSON.parse_string(FileAccess.get_file_as_string(art + "manifest.json"))
	for name in man.get("props", {}):
		var rec: Dictionary = man.props[name]
		var t := _ref_tex(art + String(rec.file), true)
		if t != null:
			out.tex[name] = t
			out.props[name] = Vector2(float(rec.pivot[0]), float(rec.pivot[1]))
	for kind in man.get("tiles", {}):
		var arr: Array = []
		for v in int(man.tiles[kind]):
			var t2 := _ref_tex(art + "tiles/%s_%d.png" % [kind, v], true)
			if t2 != null:
				arr.append(t2)
		out.tiles[kind] = arr
	return out


func _same_tex(a: Texture2D, b: Texture2D) -> bool:
	if a == null or b == null:
		return a == b
	var ia := a.get_image()
	var ib := b.get_image()
	if ia == null or ib == null:
		return ia == ib and a.get_size() == b.get_size()
	return ia.get_size() == ib.get_size() and ia.get_format() == ib.get_format() and ia.get_data() == ib.get_data()


## Every texture of view v is the reference's, in the same places (tiles in the same order); returns the number compared.
func _check_same_art(v, ref: Dictionary, tag: String) -> int:
	var n := 0
	check_eq(v._tex.keys(), ref.tex.keys(), "%s: the same props" % tag)
	check_eq(v._props, ref.props, "%s: the same prop pivots" % tag)
	check_eq(v._tiles.keys(), ref.tiles.keys(), "%s: the same tile kinds" % tag)
	check_eq(v._portal13.tex.keys(), ref.portal.keys(), "%s: the same portal props" % tag)
	var bad: Array = []
	for name in ref.tex:
		n += 1
		if not _same_tex(v._tex.get(name), ref.tex[name]): bad.append(name)
	for kind in ref.tiles:
		var a: Array = v._tiles.get(kind, [])
		if a.size() != ref.tiles[kind].size():
			bad.append(kind)
			continue
		for i in a.size():
			n += 1
			if not _same_tex(a[i], ref.tiles[kind][i]): bad.append("%s_%d" % [kind, i])
	for name in ref.portal:
		n += 1
		if not _same_tex(v._portal13.tex.get(name), ref.portal[name]): bad.append("portal " + name)
	check(bad.is_empty(), "%s: %d textures byte for byte the reference's (differ: %s)" % [tag, n, str(bad)])
	return n


func test_a_load_art_is_cached_across_views_and_identical() -> void:
	var F = _ufv()
	if not check(_has(F, "art_reset") and _has(F, "warm_art"), "the floor view keeps its art across opens (warm_art / art_reset)"):
		return
	F.art_reset()
	var ref := _ref_art()
	var v1 = F.new()
	v1._load_art()
	var n := _check_same_art(v1, ref, "first view, no lead")
	check(n > 20, "the art has its props, tiles and portal props (%d)" % n)
	check(ref.tex.values()[0].get_image() != null, "textures read back here, so the comparison is of real bytes")
	check(not F._art.is_empty() and F._art_job.is_empty(), "the art is kept and nothing runs")
	var v2 = F.new()
	var t0 := Time.get_ticks_usec()
	v2._load_art()
	var us := Time.get_ticks_usec() - t0
	var shared := true
	for name in v1._tex:
		shared = shared and v2._tex[name] == v1._tex[name]
	for name in v1._portal13.tex:
		shared = shared and v2._portal13.tex[name] == v1._portal13.tex[name]
	check(shared, "a second view takes the same textures: nothing decoded again")
	check(us < 20000, "the second view's _load_art is quick (%.1f ms)" % (us / 1000.0))
	_check_same_art(v2, ref, "second view")
	v1.free()
	v2.free()


func test_b_warmed_art_lands_a_slice_a_frame_and_is_identical() -> void:
	var F = _ufv()
	if not check(_has(F, "pump_art"), "the art warms on the worker pool (pump_art)"):
		return
	F.art_reset()
	var w0: int = F.art_waited
	F.warm_art()
	check(not F._art_job.is_empty(), "warm_art starts the decode on the worker pool")
	F.warm_art()
	var pumps := 0
	var worst := 0
	var t_end := Time.get_ticks_msec() + 20000
	while F._art.is_empty() and Time.get_ticks_msec() < t_end:
		var t0 := Time.get_ticks_usec()
		F.pump_art()
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		pumps += 1
		OS.delay_msec(1)
	check(not F._art.is_empty(), "the pumped art completes (%d pumps)" % pumps)
	check_eq(F.art_waited - w0, 1, "the decode task was waited exactly once (warm_art twice starts one)")
	check(worst < F.ART_BUDGET_USEC + 15000, "one pump stays near its budget (worst %.1f ms)" % (worst / 1000.0))
	var v = F.new()
	v._load_art()
	_check_same_art(v, _ref_art(), "warmed view")
	v.free()


func test_c_entry_during_the_decode_waits_once_and_is_identical() -> void:
	var F = _ufv()
	if not check(_has(F, "warm_art"), "the art warms (warm_art)"):
		return
	F.art_reset()
	var w0: int = F.art_waited
	F.warm_art()
	var v = F.new()
	v._load_art()   # the decode may still run: the entry waits for it and makes every texture now
	check(F._art_job.is_empty(), "nothing runs after the entry")
	check_eq(F.art_waited - w0, 1, "the decode was waited once")
	_check_same_art(v, _ref_art(), "entry during the decode")
	v.free()


## A world with the player's bunker: first floor open, vehicles parked on it and one on the lift (being lowered). SCRIPTED placement.
func _bunker_world(defs: Array, lift_def: String) -> Dictionary:
	var w := make_world()
	w.factions[0].stage = maxi(int(w.factions[0].stage), 8)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := {}
	for ring in [4, 6, 8, 10]:
		if not e.is_empty(): break
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				e = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
				break
	U.open_first_floor(w, e)
	var fl: Dictionary = e.understrike_floors[0]
	fl.vehicles = fl.get("vehicles", [])
	for i in defs.size():
		var id: int = w.spawn_unit(defs[i], 0, e.pos)
		var u: Dictionary = w.entities[id]
		w.entities.erase(id)
		u.ufp = Vector2(4.5 + 3.0 * i, 5.0)
		fl.vehicles.append(u)
	if lift_def != "":
		var id2: int = w.spawn_unit(lift_def, 0, e.pos)
		var u2: Dictionary = w.entities[id2]
		w.entities.erase(id2)
		if not e.has("understrike_lift"):
			e.understrike_lift = {}
		e.understrike_lift.units = [u2]
	return {"w": w, "e": e}


func _hd_files(defs: Array) -> Array:
	ArtCatalog.load_all()
	var out: Array = []
	for d in defs:
		var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get(d, {})
		var h = spec.get("hd")
		if h is Dictionary:
			out.append(String(h.file))
	return out


## G13 slice 7: a unit whose sheets are cut into single pictures (presentation/art/cut13.gd) has no sheet to ask for: its picture as the floor
## shows it is asked for ahead by the warm-up, and is there before the floor opens. sw: a switch bound to a WarmMV.
func _check_cut_ahead(sw, defs: Array, why: String) -> void:
	var col := WarmMV.new().team_color(0)
	var frames := 0
	while not sw._warm.is_empty() and frames < 200:   # one step is one surface frame within its budget
		frames += 1
		sw.warm_step()
	for d in defs:
		var pre := "%s|%s|" % [String(ArtCatalog._man.vehicles[d].hd.file), col.to_html()]
		var mine := func(k): return String(k).begins_with(pre)
		check(ArtCatalog._hd_queued.keys().any(mine) or ArtCatalog._hd_jobs.keys().any(mine) or ArtCatalog._hdf.keys().any(mine), "%s: its picture is asked for ahead (%s)" % [d, why])
	check(ArtCatalog._hd_jobs.size() <= ArtCatalog.PF_MAX and ArtCatalog._pf_jobs.size() <= ArtCatalog.PF_MAX, "never more than PF_MAX in flight")
	var steps := 0
	while (not ArtCatalog._hd_queue.is_empty() or not ArtCatalog._hd_jobs.is_empty()) and steps < 2000:
		steps += 1
		ArtCatalog._hd_pumped = -1
		ArtCatalog.hd_pump()
		OS.delay_usec(1000)
	for d in defs:
		var pre := "%s|%s|" % [String(ArtCatalog._man.vehicles[d].hd.file), col.to_html()]
		check(ArtCatalog._hdf.keys().any(func(k): return String(k).begins_with(pre)), "%s: its picture landed" % d)


func _is_cut(d: String) -> bool:
	ArtCatalog.load_all()
	return load("res://presentation/art/cut13.gd").has(d)


func test_d_the_switch_prefetches_bunker_sheets_early_and_bounded() -> void:
	var S = _uvs()
	if not check(_has(S, "prefetch_bunkers"), "the bunker switch prefetches bunker sheets (prefetch_bunkers)"):
		return
	var b := _bunker_world(["a_mb_atlas", "ifv"], "a_mb_leviathan")
	var defs := ["a_mb_atlas", "ifv", "a_mb_leviathan"]
	var cuts := defs.filter(_is_cut)
	var files := _hd_files(defs.filter(func(d): return not _is_cut(d)))
	check(files.size() >= 1 and files.size() + cuts.size() >= 2, "hi-def sheets: %d whole, %d cut" % [files.size(), cuts.size()])
	ArtCatalog.hd_clear()
	for f in files:
		ArtCatalog._imgs.erase(f)
	var sw = S.new()
	sw.bind_match_view({"_world": b.w}, 0)   # the match view's _world is all the switch reads here
	check_eq(sw.prefetch_calls, 1, "binding the switch prefetches at once")
	for f in files:
		check(ArtCatalog._pf_jobs.has(f) or ArtCatalog._imgs.has(f), "%s is requested ahead (parked or on the lift)" % f.get_file())
	check(ArtCatalog._pf_jobs.size() <= ArtCatalog.PF_MAX, "the requests stay within PF_MAX")
	for i in sw.PREFETCH_EVERY:
		sw._process(0.016)
	check_eq(sw.prefetch_calls, 2, "on the surface it looks again every PREFETCH_EVERY frames")
	var many: Array = []
	for i in 3 * ArtCatalog.PF_MAX:
		many.append("res://none/%d.png" % i)
	ArtCatalog.prefetch_sheets(many)
	check(ArtCatalog._pf_jobs.size() <= ArtCatalog.PF_MAX, "never more than PF_MAX in flight (%d)" % ArtCatalog._pf_jobs.size())
	ArtCatalog.hd_flush()
	for f in files:
		check(ArtCatalog._imgs.get(f) is Image, "%s landed" % f.get_file())
	sw.free()
	var mv := WarmMV.new()
	mv._world = b.w
	ArtCatalog.hd_clear()
	var sw2 = S.new()
	sw2.bind_match_view(mv, 0)
	_check_cut_ahead(sw2, cuts, "parked or on the lift")
	ArtCatalog.hd_flush()
	sw2.free()


func test_e_entry_without_a_lead_draws_the_same_frame() -> void:
	var S = _uvs()
	if not check(_has(S, "prefetch_bunkers"), "the bunker switch prefetches bunker sheets (prefetch_bunkers)"):
		return
	ArtCatalog.load_all()
	var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get("a_mb_atlas", {})
	var h: Dictionary = spec.hd
	var col := Color(0.31, 0.62, 0.2)
	ArtCatalog.hd_clear()
	ArtCatalog._imgs.erase(String(h.file))
	ArtCatalog._imgs.erase(String(h.get("mask", "")))
	var cold: Image = ArtCatalog.hd_frame(spec, col, 0, 2)   # no request at all: loaded on the draw, as before
	var b := _bunker_world(["a_mb_atlas"], "")
	ArtCatalog._imgs.erase(String(h.file))
	ArtCatalog._imgs.erase(String(h.get("mask", "")))
	var sw = S.new()
	sw.bind_match_view({"_world": b.w}, 0)
	var early: Image = ArtCatalog.hd_frame(spec, col, 0, 2)   # drawn before the request landed: waits for it
	check(cold != null and early != null, "both frames are built")
	if cold != null and early != null:
		check(cold.get_data() == early.get_data() and cold.get_mipmap_count() == early.get_mipmap_count(), "the frame is the same bytes with or without the lead")
	ArtCatalog.hd_flush()
	sw.free()


func test_f_flush_clear_and_free_leave_nothing_running() -> void:
	var F = _ufv()
	var S = _uvs()
	if not check(_has(F, "art_wait") and _has(S, "prefetch_bunkers"), "the art and the prefetch can be waited (art_wait)"):
		return
	var b := _bunker_world(["a_mb_atlas", "ifv"], "a_mb_leviathan")
	ArtCatalog.hd_clear()
	for f in _hd_files(["a_mb_atlas", "ifv", "a_mb_leviathan"]):
		ArtCatalog._imgs.erase(f)
	F.art_reset()
	var sw = S.new()
	sw.bind_match_view({"_world": b.w}, 0)
	check(not ArtCatalog._pf_jobs.is_empty(), "requests are in flight")
	check(not F._art_job.is_empty(), "the art decode is in flight")
	ArtCatalog.hd_flush()
	check(ArtCatalog._pf_jobs.is_empty() and ArtCatalog._hd_jobs.is_empty(), "hd_flush leaves no sheet request or build running")
	var v = F.new()
	v.free()   # a freed floor view waits the art decode
	check(F._art_job.is_empty(), "freeing a floor view leaves no art decode running")
	F.art_reset()
	F.warm_art()
	sw.prefetch_bunkers()
	for f in _hd_files(["a_mb_atlas"]):
		ArtCatalog._imgs.erase(f)
	sw.prefetch_bunkers()
	ArtCatalog.hd_clear()
	F.art_wait()
	check(ArtCatalog._pf_jobs.is_empty() and ArtCatalog._hd_jobs.is_empty() and ArtCatalog._hd_queue.is_empty(), "hd_clear leaves nothing running or queued")
	check(F._art_job.is_empty(), "art_wait leaves no art decode running")
	sw.free()
	F.art_reset()


## B-108: a match view as the switch reads it, with the team colours (test_d's plain Dictionary has none, so the warm-up never ran there).
class WarmMV:
	var _world = null
	func team_color(o: int) -> Color:
		return Color(0.2, 0.4, 0.9) if o == 0 else Color(0.9, 0.2, 0.2)


## B-108: the surface warm-up of the bunker units' pictures (B-095) waited on the main thread for the sheet decodes the prefetch had asked for one
## frame earlier: a 200-700 ms surface freeze at match start and whenever a new unit type reached the bunker. It must never wait, keep a frame
## within its budget, and still leave the same pictures in the caches the floor's first draw takes.
func test_g_the_surface_warm_up_never_waits_for_a_decode() -> void:
	var S = _uvs()
	load("res://presentation/view/batch_art.gd")    # compiled at game start (entity_layer preloads both): a first compile here is not the warm-up's
	load("res://presentation/view/veh_anim61.gd")
	var b := _bunker_world(["a_mb_atlas", "ifv"], "rifleman")
	var defs := ["a_mb_atlas", "ifv", "rifleman"]
	var mv := WarmMV.new()
	mv._world = b.w
	ArtCatalog.hd_clear()
	for d in defs:
		for f in ArtCatalog.unit_files(d):
			ArtCatalog._imgs.erase(f)
		for k in ArtCatalog._sheets.keys():
			if String(k).begins_with(String(ArtCatalog.unit_files(d)[0]) + "|"):
				ArtCatalog._sheets.erase(k)
	var sw = S.new()
	sw.bind_match_view(mv, 0)
	check(sw._warm.size() >= 3, "the warm-up path runs: %d units queued (Atlas, IFV, the rifleman on the lift)" % sw._warm.size())
	var t0 := Time.get_ticks_usec()
	sw._process(0.016)   # the surface frame after the bind: the warm-up's frame, the decodes asked for at the bind still running
	var us := Time.get_ticks_usec() - t0
	check(us < 50000, "the surface frame after the bind does not wait for the sheet decodes (%.1f ms; B-108 waited 200-700 ms)" % (us / 1000.0))
	if not check(_has(S, "warm_step"), "the warm-up keeps a frame budget (warm_step)"):
		ArtCatalog.hd_flush()
		sw.free()
		return
	var worst := 0
	var worst_at := -1
	var steps := 0
	while (not sw._warm.is_empty() or not sw._icons.is_empty()) and steps < 2000:
		steps += 1
		ArtCatalog._hd_pumped = -1   # one engine frame here: let hd_pump land what finished, as each new frame does
		var t1 := Time.get_ticks_usec()
		ArtCatalog.hd_pump()
		sw.warm_step()
		if Time.get_ticks_usec() - t1 > worst:
			worst = Time.get_ticks_usec() - t1
			worst_at = steps
		OS.delay_usec(2000)
	check(sw._warm.is_empty() and sw._icons.is_empty(), "every warm-up and icon is done in the end (%d frames)" % steps)
	check(sw.warm_waits > 0, "warm-ups whose sheets were still decoding were put back, not waited for (%d)" % sw.warm_waits)
	check(worst < sw.WARM_BUDGET_USEC + 8000, "a frame's pump and warm-up stay near the budget (worst %.1f ms, frame %d)" % [worst / 1000.0, worst_at])
	ArtCatalog.hd_flush()
	var col: Color = mv.team_color(0)
	for u in Floor11.bunker_units(b.e) + b.e.understrike_lift.units:
		var spec: Dictionary = ArtCatalog._man.get("infantry", {}).get(String(u.def), ArtCatalog._man.get("vehicles", {}).get(String(u.def), {}))
		var face := float(u.get("ufacing", u.get("facing", 0.0)))
		var proxy := {"id": int(u.id), "def": String(u.def), "kind": "unit", "facing": face, "moving": false, "firing": 0, "boring": ""}
		var fi := maxi(0, ArtCatalog.unit_frame(proxy, spec, 0.0))
		var srow := ArtCatalog.unit_sheet_row(ArtCatalog.facing_index(face), int(spec.get("facings", 8)))
		var h = spec.get("hd")
		if h is Dictionary and int(spec.get("facings", 8)) == 8:
			var t = ArtCatalog._hdf.get("%s|%s|%d|%d" % [String(h.file), col.to_html(), fi, srow])
			check(t is Texture2D, "%s: its hi-def frame was built ahead" % u.def)
			var ref: Image = ArtCatalog.hd_frame(spec, col, fi, srow)
			if t is CanvasTexture and ref != null:
				var got: Image = (t.diffuse_texture as Texture2D).get_image()
				check(got != null and got.get_data() == ref.get_data(), "%s: the hi-def frame built ahead is the draw's bytes" % u.def)
			var sp12 := ArtCatalog.spin12_cols(String(u.def), spec, spec.frames)
			var scol: int = -1 if sp12.is_empty() else load("res://presentation/view/veh_anim61.gd").spin_col(sp12, int(u.id), "idle", 0.0, fi)
			if scol >= 0:
				var sf := String(sp12.get("hd_file", "")) if String(sp12.get("hd_file", "")) != "" else String(sp12.file)
				var k := 2 if String(sp12.get("hd_file", "")) != "" else 1
				var st = ArtCatalog._spt.get("%s|%d|%d" % [sf, scol, srow])
				check(st is Texture2D, "%s: its spin cell was cut ahead" % u.def)
				var cut: Image = ArtCatalog._image(sf).get_region(Rect2i(scol * int(sp12.fw) * k, srow * int(sp12.fh) * k, int(sp12.fw) * k, int(sp12.fh) * k))
				if k == 2:
					cut.fix_alpha_edges()
					cut.generate_mipmaps()
				var sg: Image = ((st as CanvasTexture).diffuse_texture if st is CanvasTexture else st).get_image() if st is Texture2D else null
				check(sg != null and sg.get_data() == cut.get_data(), "%s: the spin cell cut ahead is spin_texture's bytes" % u.def)
		else:
			var key := "%s|%s" % [String(spec.file), col.to_html()]
			check(ArtCatalog._sheets.has(key), "%s: its team-tinted sheet was made ahead" % u.def)
			var m: Image = ArtCatalog._imgs.get(String(spec.get("mask", "")))
			var ref2: Image = (ArtCatalog._imgs[String(spec.file)] as Image).duplicate()
			if m != null:
				ArtCatalog.tint_bytes(ref2, m, ArtCatalog.tint_lut(col))
			check(ArtCatalog._sheets.get(key) is Image and (ArtCatalog._sheets[key] as Image).get_data() == ref2.get_data(), "%s: the sheet tinted ahead is _sheet's bytes" % u.def)
			check(ArtCatalog._frames.has("%s|%s|%d|%d" % [String(spec.file), col.to_html(), fi, srow]), "%s: its frame texture was made ahead" % u.def)
	check(ArtCatalog._pf_jobs.is_empty() and ArtCatalog._tint_jobs.is_empty() and ArtCatalog._spin_jobs.is_empty() and ArtCatalog._hd_jobs.is_empty(), "nothing is left running")
	sw.free()


## B-119: a unit trained in the bunker appeared on the viewed floor with its sheets never decoded (386-450 ms freeze at "Trained: MB-12 Atlas").
## The defs in the entrance's production queue are prefetched (the floor screen now looks again every PREFETCH_EVERY frames too: driver evidence fx56-perf.log).
func test_h_the_defs_being_trained_are_prefetched() -> void:
	var S = _uvs()
	if not check(_has(S, "prefetch_bunkers"), "the bunker switch prefetches bunker sheets (prefetch_bunkers)"):
		return
	var b := _bunker_world(["ifv"], "")
	var defs := ["a_mb_atlas", "a_mb_leviathan"]
	var cuts := defs.filter(_is_cut)
	var files := _hd_files(defs.filter(func(d): return not _is_cut(d)))
	check(files.size() >= 1, "one of the two has a whole hi-def sheet (%d)" % files.size())
	ArtCatalog.hd_clear()
	for f in files:
		ArtCatalog._imgs.erase(f)
	var sw = S.new()
	sw.bind_match_view({"_world": b.w}, 0)
	for f in files:
		check(not ArtCatalog._pf_jobs.has(f), "%s: none anywhere, nothing queued: not requested" % f.get_file())
	var mv := WarmMV.new()
	mv._world = b.w
	var sw2 = S.new()
	sw2.bind_match_view(mv, 0)
	for d in cuts:
		check(not sw2._warm.any(func(q): return q[0].def == d), "%s: none anywhere, nothing queued: not requested" % d)
	var e: Dictionary = b.w.buildings_of(0, U.ENTRANCE)[0]
	e.queue = defs.map(func(d): return {"item": d, "progress": 0.0, "paid": {}})
	sw.prefetch_bunkers()
	for f in files:
		check(ArtCatalog._pf_jobs.has(f) or ArtCatalog._imgs.has(f), "%s: requested once it is in the queue" % f.get_file())
	sw2.prefetch_bunkers()
	_check_cut_ahead(sw2, cuts, "in the queue")
	ArtCatalog.hd_flush()
	sw.free()
	sw2.free()
