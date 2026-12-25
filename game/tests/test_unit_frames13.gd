extends "res://tests/test_base.gd"
## G13 slice 8: the Anvil and Juggernaut sheets are read frame by frame (cut13.gd), and the art of the strike group keeps to its budgets.
## Before: 2.9 GB at the start of a match, 0.7 GB kept.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Comp13 = preload("res://presentation/art/composite13.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const TEAM := Color(0.2, 0.45, 0.9)
const WHOLE_MAX := 100 * 1024 * 1024    # a sheet (with its mask) larger than this may not be read whole


static func _open() -> void:
	ArtCatalog.load_all()
	Comp13.open()


static func _unit(id: int, def: String) -> Dictionary:
	return {"id": id, "kind": "unit", "def": def, "owner": 0, "facing": 0.0, "squad_alive": 0}


## The cut files belong to the sheets that lie beside them.
func test_cut_files_are_current() -> void:
	_open()
	for def in Cut13.DEFS:
		if not check(Cut13.has(def), "%s has a cut file" % def):
			continue
		var idx := Cut13.index(def)
		var dir := String(ArtCatalog.manifest().vehicles[def].file).get_base_dir() + "/"
		check_eq((idx.src as Dictionary).size(), 4, "%s: two sheets, two masks" % def)
		for f in idx.src:
			check_eq(FileAccess.get_md5(dir + f), idx.src[f], "%s was drawn again: run tools/art/cut_units13.gd" % f)


## Every frame and heading of the normal sheets, tinted, pixel for pixel. (The hi-def ones are 322 MB each: evidence/s8/mem1/cmp.log.)
func test_same_pixels() -> void:
	_open()
	for def in Cut13.DEFS:
		var ba = BatchArt.new()
		ba.hd = false
		var s: Dictionary = ba._unit_spec(def)
		var raw := ArtCatalog.decode(s.file)
		ArtCatalog.tint_bytes(raw, ArtCatalog.decode(s.mask), ArtCatalog.tint_lut(TEAM))
		var c: Array = ba.cache_unit(_unit(1, def), TEAM, "t")
		var lay := BatchArt.pack_layout(raw, s)
		var bad := 0
		for fi in int(s.n):
			var set0: Dictionary = ba.cut.sets[0]
			var r := {"c": set0.cols[Cut13._own(set0.cols, fi)], "k": 1, "img": null}
			Cut13._read(r, set0.idx, set0.lut)
			for row in 8:
				ba.frame_src(c, fi, row)
				var got := Image.create(int(s.fw), int(s.fh), false, Image.FORMAT_RGBA8)
				var cell: Image = (r.img as Image).get_region(Rect2i(ba.out_src))
				if ba.out_flip:
					cell.flip_x()
				got.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(ba.out_doff + s.pivot))
				var q: int = fi * 8 + row
				var want := _old(raw, s, lay, fi, row)
				if _differ(got, want):
					bad += 1
		check_eq(bad, 0, "%s: pictures that differ from the sheet" % def)


## What BatchArt drew from the whole sheet for frame fi in heading row (some headings are the mirrored opposite one).
static func _old(raw: Image, s: Dictionary, lay: Dictionary, fi: int, row: int) -> Image:
	var out := Image.create(int(s.fw), int(s.fh), false, Image.FORMAT_RGBA8)
	var q := fi * 8 + row
	var t: Vector2 = lay.tb[q]
	if t.x < 0.0:
		return raw.get_region(Rect2i(fi * int(s.fw), row * int(s.fh), int(s.fw), int(s.fh)))
	for key in lay.at:
		var a: Array = lay.at[key]
		if a[6] == lay.pg[q] and a[0] == int(t.x) and a[1] == int(t.y):
			var cell := raw.get_region(Rect2i((int(key) / 8) * int(s.fw) + a[2], (int(key) % 8) * int(s.fh) + a[3], a[4], a[5]))
			if lay.sz[q].x < 0.0:
				cell.flip_x()
			out.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(lay.off[q] + s.pivot))
	return out


static func _differ(a: Image, b: Image) -> bool:
	var x := a.get_data()
	var y := b.get_data()
	if x == y:
		return false
	for i in range(0, x.size(), 4):   # a clear pixel has no colour to compare
		if x[i + 3] != y[i + 3] or (x[i + 3] > 0 and (x[i] != y[i] or x[i + 1] != y[i + 1] or x[i + 2] != y[i + 2])):
			return true
	return false


## No unit sheet of the strike group is read whole when that takes more than WHOLE_MAX.
func test_no_huge_sheet_is_read_whole() -> void:
	_open()
	var seen := 0
	for def in ArtCatalog.manifest().vehicles:
		var sp: Dictionary = ArtCatalog.manifest().vehicles[def]
		if not String(sp.get("file", "")).contains("/g13_"):
			continue
		seen += 1
		var px := int(sp.fw) * (sp.frames as Array).size() * int(sp.fh) * int(sp.get("facings", 8)) * int(pow(int((sp.get("hd", {}) as Dictionary).get("k", 1)), 2))
		check(px * 4 * 2 <= WHOLE_MAX or Cut13.has(def), "%s: its sheet and mask take %d MB; add it to Cut13.DEFS" % [def, px * 8 / 1048576])
	check(seen >= 5, "slice 13 sheets looked at: %d" % seen)


## All frames of all three, one after another, in two colours: never more than the budget and the picture that came last,
## no whole sheet kept beside them, and a unit on its pad costs only its first pictures.
func test_budget() -> void:
	_open()
	var ba = BatchArt.new()
	ba.hd = true
	var cs := []
	for def in Cut13.DEFS:
		for ck in ["a", "b"]:
			cs.append(ba.cache_unit(_unit(10 + cs.size(), def), TEAM if ck == "a" else Color.RED, ck))
	check_eq(ba.cut.bytes, 0, "nothing is read before it is drawn")
	var over := 0
	var all := 0
	for c in cs:
		if c.size() <= 46:
			check(false, "%s: its whole sheet is packed, not its frames" % c[0])
			return
		for fi in (ba.cut.sets[c[46]].recs as Array).size():
			check_eq(ba.cut.pick(c, fi), fi, "%s frame %d" % [c[0], fi])
			ba.cut.frame += Cut13.KEEP_FRAMES
			ba.cut.pump()
			over = maxi(over, ba.cut.bytes)
			all += 1
	check(over <= Cut13.CACHE_BYTES, "kept after a frame: %d MB of %d" % [over / 1048576, Cut13.CACHE_BYTES / 1048576])
	check(ba.cut.peak_bytes <= Cut13.CACHE_BYTES + 8 * 1048576, "peak %d MB" % (ba.cut.peak_bytes / 1048576))
	check(ba.cut.dropped > 100, "old pictures go: %d of %d" % [ba.cut.dropped, all])
	var real := 0
	for s in ba.cut.sets:
		for r in s.recs:
			if r != null:
				real += int(r.bytes)
	check_eq(real, ba.cut.bytes, "the count is the truth")
	for d in [ArtCatalog._imgs, ArtCatalog._sheets]:
		for key in d:
			if String(key).contains("/icons/"):
				continue   # the small build menu picture has the same file name
			for def in Cut13.DEFS:
				check(not String(key).get_file().begins_with(def + ".png") and not String(key).get_file().begins_with(def + "@2x") and not String(key).get_file().begins_with(def + "_mask"),
					"a whole sheet is kept: %s" % key)
	check_eq(ba.atlas.pages.size() + ba.hd_atlas.pages.size(), 0, "no atlas page is filled for them")


## In a window: the first pictures are read ahead, a frame that is not there yet is the last one shown, and it comes soon.
func test_hold_until_read() -> void:
	_open()
	var ba = BatchArt.new()
	ba.hd = true
	ba.norm_async = true
	ba.hd_async = true
	ba.prefetch("a_anvil_dropship", 0, 0, TEAM, "t")
	check(ba.busy(), "asked for before the ship is drawn")
	_wait(ba)
	var c: Array = ba.cache_unit(_unit(1, "a_anvil_dropship"), TEAM, "t")
	check(int(c[2]) >= Cut13.PAGE and int(c[16]) == 0, "a full entry at once, no stand-in icon")
	var landed: int = ba.frame_col("a_anvil_dropship", "landed")
	var g0: int = ba.frame_col("a_anvil_dropship", "gear12_0")
	check_eq(ba.cut.pick(c, landed), landed, "landed is there")
	check_eq(ba.cut.pick(c, g0), landed, "still the landed picture while gear12_0 is read")
	check_eq(ba.cut.holds, 1, "counted")
	_wait(ba)
	for i in 4:
		check_eq(ba.cut.pick(c, g0 + i), g0 + i, "the whole gear sequence came along")
	check_eq(ba.cut.blanks, 0, "never without a picture")


func _wait(ba) -> void:
	var t0 := Time.get_ticks_msec()
	while ba.busy() and Time.get_ticks_msec() - t0 < 20000:
		ba.flush_frame()
		OS.delay_msec(5)
	check(not ba.busy(), "everything asked for was read")


## The buildings and drones (Composite13): the same rule.
func test_composite_budget() -> void:
	_open()
	var c13 = Comp13.new()
	var n := 0
	var over := 0
	for def in Comp13.blds:
		for cell in Comp13.blds[def].cells:
			if n >= 60:
				break
			c13.begin_frame()
			c13.frame += Comp13.KEEP_FRAMES
			c13.pick(Comp13.blds[def].cells[cell], 0, 0, TEAM, true, "", true)
			c13.begin_frame()
			over = maxi(over, c13.bytes)
			n += 1
	check(n == 60 and c13.dropped > 0, "%d sheets, %d dropped" % [n, c13.dropped])
	check(over <= Comp13.CACHE_BYTES, "kept %d MB of %d" % [over / 1048576, Comp13.CACHE_BYTES / 1048576])
