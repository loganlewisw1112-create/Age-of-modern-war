extends "res://tests/test_base.gd"
## G12 slice 12 (ANIM12, docs/g12/ANIM12_CONTRACT.md): runtime play of the new vehicle frame sets, proved on a synthetic
## sheet built in memory: pick order and timings (fire12 > reload12 > turn / bank > move12 > idle12), the native kernel
## exclusion, the non-batch path, and the atlas spill of a 250 px wide, 30 column sheet.

const AC = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const BatchAtlas = preload("res://presentation/view/batch_atlas.gd")
const Motion = preload("res://presentation/view/motion.gd")
const VA = preload("res://presentation/view/veh_anim61.gd")
const EL = preload("res://presentation/view/entity_layer.gd")

const DEF := "t12_synth_250"
const FILE := "t12_synth_250.png"
const FW := 250
const FH := 120


## 30 columns: 12 old frames, `damaged` (col 12, so block A is 12 x 250 = 3000 px wide), then 17 ANIM12 frames.
static func _frames() -> Array:
	var f: Array = ["idle", "move", "fire", "unload", "deployed", "old_5", "old_6", "old_7", "old_8", "old_9", "old_10", "old_11",
		"damaged", "idle12_1", "idle12_2", "move12_0", "move12_1", "move12_2", "move12_3", "fire12_0", "fire12_1", "fire12_2",
		"reload12_0", "reload12_1", "turn_l12", "turn_r12", "x12_0", "x12_1", "x12_2", "x12_3"]
	return f


static func _spec() -> Dictionary:
	return {"file": FILE, "mask": "", "fw": FW, "fh": FH, "pivot": [125, 90], "frames": _frames(),
		"anim61": {"damaged": "damaged", "idle12": ["idle", "idle12_1", "idle12_2"],
			"move12": ["move12_0", "move12_1", "move12_2", "move12_3"], "fire12": ["fire12_0", "fire12_1", "fire12_2"],
			"reload12": ["reload12_0", "reload12_1"], "turn_l12": "turn_l12", "turn_r12": "turn_r12",
			"move12_tile": 1.5, "fire12_s": 0.32, "reload12_s": 0.7}}


## Every cell a left-heavy (not mirror-symmetric) block whose size and colour depend on (column, row).
static func _sheet() -> Image:
	var n := _frames().size()
	var img := Image.create(FW * n, FH * 8, false, Image.FORMAT_RGBA8)
	for c in n:
		for r in 8:
			var w := 120 + (c * 7 + r * 13) % 120
			var h := 60 + (c * 5 + r * 3) % 55
			img.fill_rect(Rect2i(c * FW + 4 + r, r * FH + FH - h - 2, w, h), Color8((c * 8) % 256, r * 30, 90 + c, 255))
			img.set_pixel(c * FW + 4 + r, r * FH + FH - h - 2, Color8(255, 255, 255, 255))   # corner marker
	return img


func _install() -> void:
	AC.load_all()
	(AC._man["vehicles"] as Dictionary)[DEF] = _spec()
	AC._imgs[FILE] = _sheet()
	AC._v12.erase(DEF)


func _cols() -> Dictionary:
	return BatchArt.veh_cols(_spec(), _frames())


func test_veh_cols_resolve_anim12() -> void:
	var v := _cols()
	var f := _frames()
	check_eq(v.idle12, [0, f.find("idle12_1"), f.find("idle12_2")], "idle12 columns, first is idle")
	check_eq((v.move12 as Array).size(), 4, "move12 4 columns")
	check_eq(v.fire12, [19, 20, 21], "fire12 columns")
	check_eq(v.reload12, [22, 23], "reload12 columns")
	check_eq(int(v.turn_l12), 24, "turn_l12")
	check_eq(int(v.turn_r12), 25, "turn_r12")
	check(absf(float(v.fire12_s) - 0.32) < 1e-6 and absf(float(v.reload12_s) - 0.7) < 1e-6, "timings read")
	check(VA.has12(v), "has12")
	# a set naming a frame the sheet does not have is dropped whole (a half-drawn set never plays)
	var sp := _spec()
	(sp.anim61 as Dictionary)["move12"] = ["move12_0", "nope"]
	check(not BatchArt.veh_cols(sp, _frames()).has("move12"), "broken move12 list dropped")
	# an old sheet without the keys: no ANIM12 entry at all
	var old := {"anim61": {"recoil": "fire", "track": ["move"]}}
	var vo := BatchArt.veh_cols(old, ["idle", "move", "fire"])
	check(not VA.has12(vo) and not vo.has("idle12") and not vo.has("fire12_s"), "old sheet: no ANIM12 keys")


func test_pick_order_and_timings() -> void:
	var v := _cols()
	var m = Motion.new()
	var id := 4242
	var dt := 1.0 / 60.0
	var t := 10.0
	var pos := Vector2(20, 20)
	m.step(id, Motion.CLS_VEH, pos, 0.0, 0, t)
	t += dt
	m.step(id, Motion.CLS_VEH, pos, 0.0, 0, t)
	VA.forget(id)
	# shot at t0: fire12 over 0.32 s (3 frames), then reload12 over 0.7 s (2 frames), then idle12
	m.on_shot(id, -1)
	var t0 := t
	var seen: Array = []
	var times: Array = []
	while t < t0 + 1.3:
		var col: int = VA.pick(v, 2, false, false, m, id, 1.0, t, true)
		if seen.is_empty() or int(seen[-1]) != col:
			seen.append(col)
			times.append(t - t0)
		t += dt
		m.step(id, Motion.CLS_VEH, pos, 0.0, 0, t)
	print("ANIM12 shot sequence cols=%s at=%s" % [str(seen), str(times.map(func(x): return snappedf(x, 0.01)))])
	check_eq(seen.slice(0, 5), [19, 20, 21, 22, 23], "fire12 x3 then reload12 x2, once each")
	check(absf(float(times[1]) - 0.32 / 3.0) < 0.03 and absf(float(times[3]) - 0.32) < 0.03, "fire12 frames 0.107 s each, reload at 0.32 s (%s)" % str(times))
	check(absf(float(times[4]) - (0.32 + 0.35)) < 0.03, "reload12 second frame at 0.67 s")
	check((v.idle12 as Array).has(int(seen[5])) and absf(float(times[5]) - 1.02) < 0.03, "idle12 after 1.02 s (%s)" % str(seen))
	# a new shot during reload restarts fire12
	m.on_shot(id, -1)
	t += dt
	m.step(id, Motion.CLS_VEH, pos, 0.0, 0, t)
	check_eq(VA.pick(v, 0, true, false, m, id, 1.0, t), 19, "new shot restarts fire12")
	# fire wins over turning on the move
	check_eq(VA.pick12(v, 1, false, true, false, 0.05, 2.0, 0.3, id, 1.0, t), 19, "fire12 > turn")
	check_eq(VA.pick12(v, 1, false, true, false, 0.5, 2.0, 0.3, id, 1.0, t), 22, "reload12 > turn")
	# turns: ground unit turning on the move; not while standing
	check_eq(VA.pick12(v, 1, false, true, false, -1.0, -1.0, 0.3, id, 1.0, t), 24, "turn_l12 (turn rate < 0)")
	check_eq(VA.pick12(v, 1, false, true, false, -1.0, 1.0, 0.3, id, 1.0, t), 25, "turn_r12 (turn rate > 0)")
	check((v.move12 as Array).has(VA.pick12(v, 1, false, true, false, -1.0, 0.2, 0.3, id, 1.0, t)), "gentle turn: move12")
	check((v.idle12 as Array).has(VA.pick12(v, 0, true, false, false, -1.0, 2.0, 0.0, id, 1.0, t)), "turning in place: idle12, no lean")
	# move12 by distance (1.5 cycles per tile, 4 frames): frame k at dist k / 6 tile; time does not advance it
	var mv: Array = v.move12
	for k in 8:
		var d := (float(k) + 0.5) / 6.0
		check_eq(VA.pick12(v, 1, false, true, false, -1.0, 0.0, d, id, 1.0, t), int(mv[k % 4]), "move12 frame at %.3f tiles" % d)
	check_eq(VA.pick12(v, 1, false, true, false, -1.0, 0.0, 0.1, id, 1.0, t), VA.pick12(v, 1, false, true, false, -1.0, 0.0, 0.1, id, 1.0, t + 3.7), "move12 does not slide with time")
	# idle12 loop: 4 frames per second, per-unit phase
	var changes := 0
	var prev := -1
	var diff_phase := 0
	for s in 240:
		var tt := 20.0 + float(s) / 240.0
		var c: int = VA.pick12(v, 0, true, false, false, -1.0, 0.0, 0.0, 7, 1.0, tt)
		check((v.idle12 as Array).has(c), "idle12 frame")
		if prev >= 0 and c != prev:
			changes += 1
		prev = c
		if c != VA.pick12(v, 0, true, false, false, -1.0, 0.0, 0.0, 8, 1.0, tt):
			diff_phase += 1
	check(changes >= 3 and changes <= 4, "idle12 changes 4 times a second (%d)" % changes)
	check(diff_phase > 0, "two units idle out of phase")
	# wounded idle unit: damaged part of the time, idle12 the rest
	var dmg := 0
	var idl := 0
	for s in 400:
		var c2: int = VA.pick12(v, 0, true, false, false, -1.0, 0.0, 0.0, 9, 0.3, 30.0 + s * 0.01)
		dmg += int(c2 == int(v.damaged))
		idl += int((v.idle12 as Array).has(c2))
	print("ANIM12 wounded idle damaged=%d idle12=%d of 400" % [dmg, idl])
	check(dmg >= 150 and dmg <= 250 and dmg + idl == 400, "wounded idle shows damaged about half the time")
	# specials are never replaced
	check_eq(VA.pick12(v, 3, false, false, false, 0.05, 0.0, 0.0, id, 1.0, t), 3, "special (unload) kept even during a shot")


func test_aircraft_and_old_units() -> void:
	# aircraft: idle12 / move12 replace the anim cycle, bank_l / bank_r stay
	var air := {"idle12": [10, 11, 12], "move12": [13, 14, 15, 16], "bank_l": 4, "bank_r": 5}
	check_eq(VA.pick12(air, 8, false, true, false, -1.0, 1.0, 0.2, 1, 1.0, 0.0), 5, "air banks right")
	check_eq(VA.pick12(air, 8, false, true, false, -1.0, -1.0, 0.2, 1, 1.0, 0.0), 4, "air banks left")
	check(air.move12.has(VA.pick12(air, 8, false, true, false, -1.0, 0.0, 0.2, 1, 1.0, 0.0)), "air move12")
	check(air.idle12.has(VA.pick12(air, 8, true, false, false, -1.0, 0.0, 0.0, 1, 1.0, 0.0)), "air idle12 (hover)")
	# a unit without the keys behaves exactly as before (same results as the G7.1 rules)
	var m = Motion.new()
	var id := 77
	var t := 5.0
	var pos := Vector2(5, 5)
	m.step(id, Motion.CLS_VEH, pos, 0.0, Motion.P_MOVING, t)
	for k in 30:
		t += 1.0 / 60.0
		pos += Vector2(0.05, 0.0)
		m.step(id, Motion.CLS_VEH, pos, 0.0, Motion.P_MOVING, t)
	var old := {"track": [1, 2, 3], "recoil": 7, "damaged": 8, "pulse": 9}
	var ph: float = m.track_phase(id) if m.has_method("track_phase") else float(m.vs[id][Motion.S_DIST])
	check_eq(VA.pick(old, 0, false, true, m, id, 1.0, t), int(old.track[posmod(int(floor(ph * VA.TRACK_PX)), 3)]), "old track cycle unchanged")
	check_eq(VA.pick(old, 0, true, false, m, id, 0.3, t), 8, "old wounded idle: damaged always")
	check_eq(VA.pick(old, 2, false, false, m, id, 1.0, t, true), 2, "old unit firing: fire column kept (no firing override)")
	m.on_shot(id, -1)
	check_eq(VA.pick(old, 0, true, false, m, id, 1.0, t), 7, "old recoil while kick hot")


class FakeSW:
	var regs: Array = []
	var forgets: Array = []
	func reg(id: int, _rec: Array) -> void:
		regs.append(id)
	func forget(id: int) -> void:
		forgets.append(id)
	func set_post(_id: int, _p: int, _b: bool) -> void:
		pass


func test_kernel_exclusion() -> void:
	var el = EL.new()
	var sw := FakeSW.new()
	el._sw = sw
	el._sw65 = false
	el._dfl = PackedInt32Array([0])
	var c: Array = ["t12k", 0, 0, Vector2.ZERO, 64, 64, Vector2(-32, -40), 2, false, 0, 0, 1, false, -1, -1, -1,
		0, -1, -1, -1, -1, -1, -1, [], [], 8.0, {}, -1, -1, -1, -1, {}, {},
		-1, Vector2.ZERO, BatchArt.NO_BLK, PackedInt32Array(), 1, PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), 8, {},
		PackedInt32Array()]
	var old := {"track": [1, 1], "recoil": 2}
	el._sw_reg_unit(1, c, 0, 0, Motion.CLS_VEH, old, "t12k", "t12k")
	check(sw.regs.has(1), "control: a plain vehicle registers with the kernel")
	var v12 := old.duplicate()
	v12["idle12"] = [0, 3, 4]
	v12["move12"] = [5, 6, 7, 8]
	el._sw_reg_unit(2, c, 0, 0, Motion.CLS_VEH, v12, "t12k", "t12k")
	check(not sw.regs.has(2) and sw.forgets.has(2), "ANIM12 vehicle is not registered (forgotten)")
	var c2 := c.duplicate()
	c2[43] = PackedInt32Array([0, 1])
	el._sw_reg_unit(3, c2, 0, 0, Motion.CLS_VEH, old, "t12k", "t12k")
	check(not sw.regs.has(3) and sw.forgets.has(3), "sheet with spilled atlas images is not registered")
	el.free()


func test_wide_sheet_packs_and_draws() -> void:
	_install()
	var ba = BatchArt.new()
	var s: Dictionary = ba._unit_spec(DEF)
	var raw: Image = AC._image(FILE)
	check_eq(int(s.n), 30, "30 columns")
	var blk: Dictionary = s.blk
	check(not blk.is_empty() and int(blk.b) == 12, "block B from the first anim61 column (damaged, col 12): b=%s" % str(blk.get("b")))
	var lay: Dictionary = BatchArt.pack_layout(raw, s)
	var old: Dictionary = BatchArt.pack_layout(raw, s, 1 << 30)
	var ws: Array = lay.ws
	var widest := 0
	for w in ws:
		widest = maxi(widest, int(w))
	check(widest <= 2046, "every packed image <= 2046 px (%s)" % str(ws))
	check(int(lay.w) <= 2046, "lay.w <= 2046 (%d)" % int(lay.w))
	check_eq(int(lay.b), 8, "block A keeps 8 whole columns (8 x 250 = 2000 px)")
	# every cell of every column from block A's end on is stored, all 8 rows
	var tb: PackedVector2Array = lay.tb
	var missing := 0
	for col in range(int(lay.b), 30):
		for row in 8:
			if tb[col * 8 + row].x < 0.0:
				missing += 1
	check_eq(missing, 0, "every cell stored")
	# pixel exactness of every stored cell in the packed images
	var imgs: Array = BatchArt.split_images(FILE, "", Color.WHITE, s)
	check_eq(imgs.size(), ws.size(), "one image per layout image")
	var pv := Vector2(125, 90)
	var bad := 0
	for col in range(int(lay.b), 30):
		for row in 8:
			var k := col * 8 + row
			var dz: Vector2 = (lay.sz as PackedVector2Array)[k]
			var of: Vector2 = (lay.off as PackedVector2Array)[k]
			var src := Rect2i(Vector2i(tb[k]), Vector2i(int(absf(dz.x)), int(dz.y)))
			var stored_row := row
			var want := raw.get_region(Rect2i(col * FW + int(of.x + pv.x), stored_row * FH + int(of.y + pv.y), src.size.x, src.size.y))
			var got: Image = (imgs[int((lay.pg as PackedInt32Array)[k])] as Image).get_region(src)
			if dz.x < 0.0 or got.get_data() != want.get_data():
				bad += 1
	check_eq(bad, 0, "every packed cell equals its sheet cell (cropped, unmirrored)")
	for col in int(lay.b):
		var a: Image = (imgs[0] as Image).get_region(Rect2i(col * FW, 0, FW, FH * 8))
		if a.get_data() != raw.get_region(Rect2i(col * FW, 0, FW, FH * 8)).get_data():
			bad += 1
	check_eq(bad, 0, "block A columns copied whole")
	# memory per team tint (RGBA8): pre-slice-12 single image vs spilled images
	var h := FH * 8
	var b0 := int(old.w) * h * 4
	var b1 := 0
	for w in ws:
		b1 += int(w) * h * 4
	var at0 = BatchAtlas.new()
	at0.add("old", Image.create(int(old.w), h, false, Image.FORMAT_RGBA8))
	var p0 := (at0.pages[0].img as Image)
	print("ANIM12 atlas 250px x30 cols: before one image %dx%d = %.2f MB (page %dx%d = %.2f MB, own oversize page) | after %d images %s x %d = %.2f MB on regular 2048 pages | whole sheet %.2f MB" % [
		int(old.w), h, b0 / 1e6, p0.get_width(), p0.get_height(), p0.get_width() * p0.get_height() * 4 / 1e6,
		ws.size(), str(ws), h, b1 / 1e6, FW * 30 * h * 4 / 1e6])
	check(b1 <= b0 + FW * h * 4, "spill costs at most one cell column more than the single image")
	# drawing: cache_unit puts the spill images on their own atlas slots; frame_src finds each cell's page and rect
	var e := {"id": 9001, "def": DEF, "owner": 0, "kind": "unit"}
	var c: Array = ba.cache_unit(e, Color(0.2, 0.5, 0.9), "t0")
	check(int(c[2]) >= 0, "sheet uploaded")
	check_eq(int(c[35]), 8, "c[35] = block A end")
	check(not (c[43] as PackedInt32Array).is_empty(), "per-cell page table for spill images")
	var team: Array = BatchArt.split_images(FILE, "", Color(0.2, 0.5, 0.9), s)
	var dbad := 0
	var pages := {}
	for col in range(int(lay.b), 30):
		for row in 8:
			ba.frame_src(c, col, row)
			pages[ba.out_page] = true
			var k2 := col * 8 + row
			var pimg: Image = ba.atlas.pages[ba.out_page].img
			var got2: Image = pimg.get_region(Rect2i(ba.out_src))
			var li := int((lay.pg as PackedInt32Array)[k2])
			var want2: Image = (team[li] as Image).get_region(Rect2i(Vector2i(tb[k2]), Vector2i(ba.out_src.size)))
			if got2.get_data() != want2.get_data() or ba.out_flip:
				dbad += 1
	check_eq(dbad, 0, "every block-B cell draws from the right atlas page and rect")
	print("ANIM12 drawn cells use %d atlas pages; atlas pages=%d" % [pages.size(), ba.atlas.pages.size()])
	# block A column 3 (unload) from the main slot
	ba.frame_src(c, 3, 5)
	check(ba.out_page == int(c[2]) and ba.out_src.position == (c[3] as Vector2) + Vector2(3 * FW, 5 * FH), "block A column draws from the main slot")
	(AC._man["vehicles"] as Dictionary).erase(DEF)


func test_entity_sprite_plays_anim12() -> void:
	_install()
	var v := _cols()
	var tex_of := func(e: Dictionary, t: float) -> Image:
		var d: Dictionary = AC.entity_sprite(e, Color.WHITE, t)
		return (d.texture as Texture2D).get_image() if d.get("texture") is Texture2D else null
	var cell := func(col: int, row: int) -> Image:
		return AC._sheet(FILE, "", Color.WHITE).get_region(Rect2i(col * FW, row * FH, FW, FH))
	var row := AC.unit_sheet_row(AC.facing_index(0.0), 8)
	# standing: idle12 at 4 per second
	var e := {"id": 3, "def": DEF, "kind": "unit", "facing": 0.0}
	var want: int = VA.pick12(v, 0, true, false, false, -1.0, 0.0, 0.0, 3, 1.0, 1.3)
	var img: Image = tex_of.call(e, 1.3)
	check(img != null and img.get_data() == (cell.call(want, row) as Image).get_data(), "non-batch idle12 frame %d" % want)
	# firing: fire12 at the start of its cycle
	var ef := {"id": 3, "def": DEF, "kind": "unit", "facing": 0.0, "firing": 1, "fire_age": 0.2}
	img = tex_of.call(ef, 1.3)
	check(img != null and img.get_data() == (cell.call(20, row) as Image).get_data(), "non-batch fire12 frame (age 0.2 s -> col 20)")
	# moving and turning: turn_r12
	var em := {"id": 3, "def": DEF, "kind": "unit", "facing": 0.0, "moving": true, "turn_rate": 1.0}
	img = tex_of.call(em, 1.3)
	check(img != null and img.get_data() == (cell.call(25, row) as Image).get_data(), "non-batch turn_r12")

	(AC._man["vehicles"] as Dictionary).erase(DEF)
	AC._v12.erase(DEF)
