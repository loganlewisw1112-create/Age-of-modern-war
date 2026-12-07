extends "res://tests/test_base.gd"
## G12 timber (wood12v; table v2 by wood12pv3 / wood12pv4): game art for the three timber gatherer vehicles
## (assets/art/g12_wood_units, tools/art/g12_wood_units.gd) and the column and layer picker
## (presentation/view/wood12_anim.gd). Checks: every sheet on disk with its mask, hi-def sheet and wreck; the manifest's
## w12 table v2 resolves to columns and its layer pages are on disk; the logs on board grow log by log; the cut and
## unload cycles have enough frames to read as smooth; the picker turns the sim's w12 state (cp / up phases) into the
## right column and layers; the snapshot provider reads w12 only with the Land use option on; w12 sheets never mirror.
##
## Owner (close12_briefs.md L265, L268), the two lines the v2 expectations below come from:
##   "visually see the trucks filling up as they gather lumber"
##   "make sure ALL lumber crane animations are smoooth as fuck no errors/ no running into lumber buildings or roofs or etc"
const BASE := "res://assets/art/g12_wood_units/"
const Anim = preload("res://presentation/view/wood12_anim.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const IDS := ["a_timber_harwarder", "b_feller_skidder", "x_log_truck"]
const MAXL := {"a_timber_harwarder": 12, "b_feller_skidder": 10, "x_log_truck": 8}


func _man() -> Dictionary:
	var p := BASE + "manifest.json"
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


func _img(rel: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(BASE + rel))


## Opaque pixels that differ between two cells of one sheet (row r).
func _diff(img: Image, fw: int, fh: int, c0: int, c1: int, r: int) -> int:
	var n := 0
	for y in fh:
		for x in fw:
			var a := img.get_pixel(c0 * fw + x, r * fh + y)
			var b := img.get_pixel(c1 * fw + x, r * fh + y)
			if (a.a > 0.5 or b.a > 0.5) and (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06 or absf(a.a - b.a) > 0.5):
				n += 1
	return n


## Opaque pixels of layer lid, facing row r (0 when the layer has no cell there).
func _lay_px(pages: Array, cells: PackedInt32Array, lid: int, r: int) -> int:
	var q := (lid * 8 + r) * 7
	if q + 6 >= cells.size() or cells[q] < 0:
		return 0
	var img: Image = pages[cells[q]]
	var n := 0
	for y in cells[q + 4]:
		for x in cells[q + 3]:
			if img.get_pixel(cells[q + 1] + x, cells[q + 2] + y).a > 0.5:
				n += 1
	return n


func test_wood12v_sheets_on_disk() -> void:
	var man := _man()
	if not check(not man.is_empty(), "assets/art/g12_wood_units/manifest.json exists (run tools/art/g12_wood_units.gd)"):
		return
	var veh: Dictionary = man.get("vehicles", {})
	for id in IDS:
		if not check(veh.has(id), "%s has art" % id):
			continue
		var sp: Dictionary = veh[id]
		var fr: Array = sp.frames
		var fw := int(sp.fw)
		var fh := int(sp.fh)
		var img := _img(String(sp.file))
		var msk := _img(String(sp.mask))
		if not check(img != null and msk != null, "%s sheet and mask load" % id):
			continue
		check_eq(img.get_size(), Vector2i(fw * fr.size(), fh * 8), "%s sheet is frames x 8 facings" % id)
		check_eq(msk.get_size(), img.get_size(), "%s mask matches the sheet" % id)
		var hd: Dictionary = sp.get("hd", {})
		var himg := _img(String(hd.get("file", ""))) if not hd.is_empty() else null
		check(himg != null and himg.get_size() == img.get_size() * 2, "%s hi-def sheet at twice the size" % id)
		check(FileAccess.file_exists(BASE + "wrecks/%s_wreck.png" % id), "%s has a wreck" % id)
		# table v2 frame names (wood12pv3): park / off / bare, the haul cycle, w12_cut_NN / w12_unl_NN
		for f in ["idle", "w12_off", "w12_park", "w12_bare", "idle12_1", "idle12_2", "turn_l12", "turn_r12", "w12_cut_00"]:
			check(fr.has(f), "%s has %s" % [id, f])
		for j in 6:
			check(fr.has("move12_%d" % j) and fr.has("w12_haul_%d" % j), "%s has move12 / haul frame %d" % [id, j])
		var v61 := BatchArt.veh_cols(sp, fr)
		check(v61.has("idle12") and v61.has("move12") and v61.has("turn_l12"), "%s plays idle12 / move12 / turn (the layer reaches the timber pick)" % id)
		var cols := BatchArt.w12_cols(sp, fr)
		if not check(not cols.is_empty(), "%s w12 table v2 resolves to columns" % id):
			continue
		check_eq(int(cols.max), int(MAXL[id]), "%s table max = logs on a full load" % id)
		check_eq((cols.get("haul", []) as Array).size(), 6, "%s haul cycle has 6 columns" % id)
		# Owner: "make sure ALL lumber crane animations are smoooth as fuck no errors" -> the v1 table had 6 cut and 4
		# unload frames per set; v2 spreads frames by crane motion (no step over 0.5 m, checked by the generator), so a
		# cycle carries at least 24 frames.
		check((cols.cut as Array).size() >= 24, "%s cut cycle has >= 24 frames (%d)" % [id, (cols.cut as Array).size()])
		check((cols.unload as Array).size() >= 24, "%s unload cycle has >= 24 frames (%d)" % [id, (cols.unload as Array).size()])
		var ly: Dictionary = cols.get("layers", {})
		if not check(not ly.is_empty(), "%s has layer pages" % id):
			continue
		var cells: PackedInt32Array = ly.cells
		var nl := cells.size() / 56
		check(nl > 0 and cells.size() == nl * 56, "%s layer cells: 7 values per layer and facing" % id)
		check(not (ly.pages as Array).is_empty() and (ly.pages as Array).size() == (ly.masks as Array).size(), "%s page and mask per layer page" % id)
		check_eq((ly.hd_pages as Array).size(), (ly.pages as Array).size(), "%s hi-def layer pages" % id)
		var all_on_disk := true
		for p in (ly.pages as Array) + (ly.masks as Array) + (ly.hd_pages as Array) + (ly.hd_masks as Array):
			all_on_disk = all_on_disk and FileAccess.file_exists(BASE + String(p))
		check(all_on_disk, "%s every layer page and mask is on disk" % id)
		var bad := 0
		for kind in ["cut", "unload"]:
			for e in cols[kind]:
				for i in [1, 3, 4]:
					if int(e[i]) >= nl or (int(e[i]) >= 0 and i == 1 and int(e[i]) + int(cols.max) - 1 >= nl):
						bad += 1
		check_eq(bad, 0, "%s every cut / unload entry names layers inside the table" % id)
		check(not (cols.rest as Dictionary).is_empty() and (cols.rest as Dictionary).has(int(cols.park)) and (cols.rest as Dictionary).has(int(cols.off)),
			"%s park and off carry the logs as a layer" % id)
	check(is_equal_approx(float((veh.get("x_log_truck", {}).get("anim61", {}).get("motion12", {}) as Dictionary).get("drawn_scale", 0.0)), 0.82),
		"log truck drawn at 0.82 like the other Shadow trucks")
	for id in IDS:
		var fr: Array = veh.get(id, {}).get("frames", [])
		check(fr.has("move") and fr.has("track_1") and fr.has("track_2"), "%s carries the plain drive set" % id)


func test_wood12v_catalog_merges_the_group() -> void:
	var AC = load("res://presentation/art/art_catalog.gd")
	check(AC.G5_GROUPS.has("g12_wood_units") and AC.G5_GROUPS.has("g12_wood_bld"), "art catalog lists both timber groups")
	var veh: Dictionary = AC.manifest().get("vehicles", {})
	for id in IDS:
		check(veh.has(id) and (veh[id] as Dictionary).has("w12"), "%s reaches the game through the art catalog" % id)


func test_wood12v_work_frames_differ() -> void:
	var man := _man()
	if not check(not man.is_empty(), "manifest exists"):
		return
	for id in IDS:
		var sp: Dictionary = man.vehicles[id]
		var fr: Array = sp.frames
		var fw := int(sp.fw)
		var fh := int(sp.fh)
		var img := _img(String(sp.file))
		check(_diff(img, fw, fh, fr.find("idle"), fr.find("w12_off"), 1) >= 6, "%s: driver in the cab differs from the empty cab" % id)
		var cols := BatchArt.w12_cols(sp, fr)
		if cols.is_empty():
			check(false, "%s: w12 table v2" % id)
			continue
		# the crane really moves through the cut cycle: many distinct body columns, consecutive ones not all equal
		var seen := {}
		for e in cols.cut:
			seen[int(e[0])] = true
		check(seen.size() >= 12, "%s: the cut cycle shows >= 12 distinct crane positions (%d)" % [id, seen.size()])
		# Owner: "visually see the trucks filling up as they gather lumber" -> v2 draws the logs on board as one layer per
		# count (v1 had a light and a heavy set): each count shows more log than the one before, in every facing.
		var ly: Dictionary = cols.layers
		var pages: Array = []
		for p in ly.pages:
			pages.append(_img(String(p)))
		var lb := -1
		for e in cols.cut:
			if int(e[1]) >= 0:
				lb = int(e[1])
				break
		if not check(lb >= 0, "%s: the cut cycle draws the logs as a layer" % id):
			continue
		var grows := true
		var what := ""
		for r in [1, 3, 6]:
			var prev := 0
			for n in range(1, int(cols.max) + 1):
				var px := _lay_px(pages, ly.cells, lb + n - 1, r)
				if px <= prev:
					grows = false
					what = "row %d count %d: %d px after %d" % [r, n, px, prev]
				prev = px
		check(grows, "%s: the load grows log by log (%s)" % [id, what])


## A made-up v2 table: off 1, park 2, bare 3, haul 4..9; cut 10 entries cols 20..29, unload 10 entries cols 40..49.
## Entries [col, log layer of 1 log, lofs, front layer, crane layer for slot 0]: cut 20..24 front layer 100 + no crane
## layer, 25..29 crane per count from 200; unload 40..44 per count from 300, 45..49 front layer 101.
func _cols() -> Dictionary:
	var cut: Array = []
	var unl: Array = []
	for j in 10:
		cut.append([20 + j, 0, 0, 100, -1] if j < 5 else [20 + j, 0, 0, -1, 200])
		unl.append([40 + j, 0, 0, -1, 300] if j < 5 else [40 + j, 0, 0, 101, -1])
	return {"max": 12, "pick": 0.35, "drop": 0.75, "off": 1, "park": 2, "bare": 3, "haul": [4, 5, 6, 7, 8, 9], "haul_tile": 2.0,
		"idle": [40], "cut": cut, "unload": unl, "unload_one": true, "rest": {1: [0, 102], 2: [0, 103], 4: [0, 104]}}


func _v(st: int, load: int, drv: int, cp := 0, up := 0) -> PackedInt32Array:
	return PackedInt32Array([st, load, 12, drv, cp, up])


func _p(st: int, load: int, drv: int, base: int, moving: bool, dist := 0.0, cp := 0, up := 0) -> int:
	return Anim.pick(_cols(), _v(st, load, drv, cp, up), base, moving, dist, 7, 0.0)


func test_wood12v_picker_table() -> void:
	var c := _cols()
	check_eq(_p(Anim.DRIVE, 0, 5, 40, true), 40, "driving out empty: the normal pick (move12)")
	check(c.haul.has(_p(Anim.HAUL, 12, 5, 40, true, 0.3)), "hauling: the loaded haul cycle")
	check(c.haul.has(_p(Anim.DRIVE, 4, 5, 40, true, 0.3)), "moving with logs aboard: the haul cycle")
	# v2: the cut / unload frame follows the sim's phase (cp / up), so the log lands as the sim counts it
	check_eq(_p(Anim.CUT, 2, 5, 40, false, 0.0, 0), 20, "cut phase 0: the first cut frame")
	check_eq(_p(Anim.CUT, 2, 5, 40, false, 0.0, 999), 29, "cut phase 0.999: the last cut frame")
	check_eq(_p(Anim.CUT, 2, 5, 40, false, 0.0, 550), 25, "cut phase 0.55: frame 5 of 10")
	check_eq(_p(Anim.UNLOAD, 8, 5, 40, false, 0.0, 0, 750), 47, "unload phase 0.75: frame 7 of 10")
	check_eq(_p(Anim.PARK, 0, -1, 40, false), 1, "parked, no driver: cab empty (w12_off)")
	check_eq(_p(Anim.SAW, 0, 5, 40, false), 1, "driver out at the saw: cab empty")
	check_eq(_p(Anim.PARK, 0, 5, 40, false), 40, "parked with a driver, nothing aboard: the normal pick (idle12)")
	check_eq(_p(Anim.PARK, 6, 5, 40, false), 2, "parked with a driver and logs aboard: park (crane at rest)")
	check_eq(_p(Anim.DRIVE, 0, 5, 40, false), 40, "drive state standing: the normal pick")
	check_eq(Anim.pick({}, _v(Anim.CUT, 2, 5), 40, false, 0.0, 7, 0.0), 40, "no w12 table: the normal pick")
	# an old provider (no cp / up): the cycle runs by time from a per-vehicle phase
	var seen := {}
	for k in 10:
		seen[Anim.pick(c, PackedInt32Array([Anim.CUT, 2, 12, 5]), 40, false, 0.0, 7, k * Anim.CYCLE_S / 10.0)] = true
	check(seen.size() >= 8, "no phase in the snapshot: the cut cycle runs by time (%d columns)" % seen.size())
	var hs := {}
	for k in 6:
		hs[_p(Anim.HAUL, 12, 5, 40, true, k / 12.0)] = true
	check_eq(hs.size(), 6, "the haul cycle steps by distance (haul_tile cycles per tile)")
	check_eq(Anim.code("unload"), Anim.UNLOAD, "state code")
	check_eq(Anim.code("nonsense"), Anim.PARK, "unknown state reads as park")


func test_wood12v_layer_ids() -> void:
	var c := _cols()
	# cut, front-layer frame: logs on board (layer of load logs), then the crane in front
	check_eq(Anim.layer_ids(c, _v(Anim.CUT, 3, 5, 50), 20, 7, 0.0), [2, 100], "cut frame 0, 3 logs: log layer 3 then the front layer")
	# cut, per-count frame: the crane layer of the slot being worked (slot = load)
	check_eq(Anim.layer_ids(c, _v(Anim.CUT, 3, 5, 600), 26, 7, 0.0), [2, 203], "cut per-count frame, 3 logs: logs, crane layer slot 3")
	check_eq(Anim.layer_ids(c, _v(Anim.CUT, 0, 5, 600), 26, 7, 0.0), [200], "cut per-count frame, empty bunk: only the crane")
	# unload: before the pick the top log (slot load - 1) is still on the load; after it the same log is lifted off
	check_eq(Anim.layer_ids(c, _v(Anim.UNLOAD, 5, 5, 0, 100), 41, 7, 0.0), [3, 304], "unload before the pick, 5 logs: 4 logs layered + crane at slot 4")
	check_eq(Anim.layer_ids(c, _v(Anim.UNLOAD, 4, 5, 0, 400), 44, 7, 0.0), [3, 304], "unload after the pick, 4 logs: the same picture")
	check_eq(Anim.layer_ids(c, _v(Anim.UNLOAD, 4, 5, 0, 800), 48, 7, 0.0), [3, 101], "unload swing to the pile: logs, front layer")
	# the column must match the phase entry, else the rest layers (or none)
	check_eq(Anim.layer_ids(c, _v(Anim.CUT, 3, 5, 100), 25, 7, 0.0), [], "a column that is not the phase's entry draws no cycle layers")
	check_eq(Anim.layer_ids(c, _v(Anim.PARK, 7, 5), 2, 7, 0.0), [6, 103], "parked with 7 logs: log layer 7, park front layer")
	check_eq(Anim.layer_ids(c, _v(Anim.HAUL, 12, 5), 4, 7, 0.0), [11, 104], "hauling full: log layer 12 on the haul frame")
	check_eq(Anim.layer_ids(c, _v(Anim.PARK, 0, -1), 1, 7, 0.0), [], "empty: no layers")
	check_eq(Anim.layer_ids({}, _v(Anim.PARK, 7, 5), 2, 7, 0.0), [], "no table: no layers")


func test_wood12v_snapshot_provider() -> void:
	var ents := {20: {"id": 20, "def": "a_timber_harwarder", "w12": {"st": "cut", "load": 3, "max": 12, "driver": 5, "cp": 0.25}},
		21: {"id": 21, "def": "x_log_truck", "w12": {"st": "park", "load": 0, "max": 8, "driver": -1}}}
	var w := {"cfg": {"land": true}, "entities": ents, "sys_state": {"timber12": {"yards": {10: {"v": 20}, 11: {"v": 21}, 12: {"v": -1}}}}}
	var out := Anim.snap(w, {})
	check(out.has(20) and Array(out[20]) == [Anim.CUT, 3, 12, 5, 250, 0], "cutting harwarder, cp 0.25: %s" % str(out.get(20)))
	check(out.has(21) and Array(out[21]) == [Anim.PARK, 0, 8, -1, 0, 0], "parked truck, no driver: %s" % str(out.get(21)))
	check_eq(out.size(), 2, "a yard with no vehicle adds nothing")
	check(Anim.snap({"cfg": {}, "entities": ents, "sys_state": w.sys_state}, {}).is_empty(), "Land use off: nothing")
	check(Anim.snap({"cfg": {"land": true}, "entities": ents, "sys_state": {}}, {}).is_empty(), "no timber state: nothing")
	var sn := {"g71": {Anim.KEY: out}}
	check_eq(Anim.col(_cols(), sn, 21, 40, false, null, 0.0), 1, "col() reads the snapshot: parked truck shows w12_off")
	check_eq(Anim.col(_cols(), sn, 99, 40, false, null, 0.0), 40, "a vehicle with no timber state keeps its pick")
	check_eq(Anim.layers(_cols(), sn, 20, 22, 0.0), [2, 100], "layers() reads the snapshot: cut at cp 0.25, 3 logs")
	check(RenderSnap.g71_keys().has(Anim.KEY), "provider registered on first use")
	RenderSnap.unregister_g71(Anim.KEY)
	Anim._registered = false


func test_wood12v_w12_sheets_never_mirror() -> void:
	# the layers are drawn unmirrored, so a sheet whose spec carries w12 keeps all 8 facing rows
	var raw := Image.create(8 * 2, 8 * 8, false, Image.FORMAT_RGBA8)
	var s := {"fw": 8, "fh": 8, "n": 2, "pivot": Vector2(4, 4), "blk": {"b": 2, "mirror": 1, "keep": []}, "spec": {"facings": 8, "w12": true}}
	check(not bool(BatchArt.pack_layout(raw, s).get("mirror", true)), "w12 sheet: no mirrored rows")
	s.spec = {"facings": 8, "w12": false}
	check(bool(BatchArt.pack_layout(raw, s).get("mirror", false)), "plain sheet with mirror 1: mirrored rows (control)")
