extends "res://tests/test_base.gd"
## G13 slice 5: the reader of the air wing's approved art (presentation/art/air_art13.gd) and the imported sets and floors. The importers compare every frame when they
## run (docs/g13/air/IMPORT.md); here a part of the frames is compared again through the reader's own code, and its rules are held.
## `Art` is a variable so that a mutant of the reader can be put in its place (RUN/tmp/s5-imp1/mutants.gd).

var Art = preload("res://presentation/art/air_art13.gd")
const Catalog = preload("res://presentation/art/art_catalog.gd")
const Facing = preload("res://presentation/view/view_facing.gd")

const FRAMES := {"wyvern": 78, "gryphon": 93, "basilisk": 77, "seraph": 76, "furies": 338}
const FACINGS := {"wyvern": 16, "gryphon": 16, "basilisk": 16, "seraph": 16, "furies": 8}
const CELLS := {"wyvern/hover": [194, 165, 97, 116], "wyvern/gun": [642, 325, 321, 210], "gryphon/salvo": [378, 331, 189, 236], "gryphon/land": [306, 231, 153, 154],
	"basilisk/ramp": [196, 146, 98, 93], "seraph/load": [369, 235, 185, 144], "furies/strix_w": [90, 92, 45, 74], "furies/halo_j": [98, 77, 49, 62]}
const SRC := "res://docs/g13/anim/%s/"
const TEAM := Color(0.2, 0.4, 0.9)
const TYPES := ["air_basilisk", "air_seraph", "air_hospital", "air_gryphon", "air_wyvern", "air_furies", "air_stores"]


## A reader that loads in line and whose clock the test moves.
func _reader(budget := 0):
	var a = Art.new()
	a.threaded = false
	a.clock_test = 1000
	if budget > 0:
		a.budget = budget
	return a


func test_sets_are_whole() -> void:
	var a = _reader()
	for id in FRAMES:
		check_eq(a.open(id), "", id + " opens")
		var m: Dictionary = a.manifest(id)
		var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC % id + id + "_manifest.json"))
		check_eq(int(m.facings), FACINGS[id], id + " facings")
		var n := 0
		for s in m.sheets:
			n += m.sheets[s].frames.size()
			check_eq([int(m.sheets[s].fw), int(m.sheets[s].fh), m.sheets[s].pivot, m.sheets[s].frames, m.sheets[s].alt_m], [int(src.sheets[s].fw), int(src.sheets[s].fh), src.sheets[s].pivot, src.sheets[s].frames, src.sheets[s].alt_m], "%s %s as approved" % [id, s])
		check_eq(n, FRAMES[id], id + " frames")
		check_eq(m.sheets.size(), src.sheets.size(), id + " sheets")
		check_eq(m.sequences, src.sequences, id + " sequences")
		check_eq(m.fx.size(), src.fx.size(), id + " effects")
	for c in CELLS:
		var d: Dictionary = a.manifest(c.get_slice("/", 0)).sheets[c.get_slice("/", 1)]
		check_eq([int(d.fw), int(d.fh), int(d.pivot[0]), int(d.pivot[1])], CELLS[c], c + " cell and ground point")
	check_eq(a.stats().bytes, 0, "opening a set loads no picture")


func _job(a, id: String, sheet: String, group: String, row: int, k: int, team := Color.TRANSPARENT) -> Dictionary:
	var p: Dictionary = a.manifest(id).packs[str(k)]
	var c: Array = p.index[sheet][group][row]
	var out := {}
	Art._work({"kind": "air", "path": "res://assets/art/g13_air/%s/%s" % [id, p.file], "at": int(c[0]), "len": int(c[1]), "k": k, "lut": Art._lut(team)}, out)
	return out


func _png(path: String) -> Image:
	var im := Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	im.convert(Image.FORMAT_RGBA8)
	return im


## A cell drawn on clear ground: what is under a fully clear pixel does not count.
func _cell(im: Image, r: Rect2i, at: Vector2i, size: Vector2i) -> PackedByteArray:
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.blend_rect(im, r, at)
	return out.get_data()


## Every facing: frames, shadows and ground points against the approved sheets (1x whole sheets, one @2x sheet).
func test_frames_are_the_approved_pixels() -> void:
	var a = _reader()
	for c in [["wyvern", "deck", 1], ["gryphon", "drop", 1], ["basilisk", "hover", 1], ["seraph", "cradle", 1], ["furies", "strix_b", 1], ["furies", "harpy_d", 1], ["furies", "halo_h", 2]]:
		var id: String = c[0]
		var k: int = c[2]
		var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC % id + id + "_manifest.json")).sheets[c[1]]
		var col := _png(SRC % id + String(src.file if k == 1 else src.hd.file))
		var sh := _png(SRC % id + String(src.shadow if k == 1 else src.shadow_hd))
		var shade: Color = Art._shade(a.manifest(id))
		var size := Vector2i(int(src.fw), int(src.fh)) * k
		var piv := Vector2i(int(src.pivot[0]), int(src.pivot[1])) * k
		var bad := 0
		var bad_sh := 0
		var n := 0
		for row in int(src.rows):
			var f := 0
			for g in a.manifest(id).sheets[c[1]].groups:
				var o := _job(a, id, c[1], g[0], row, k)
				(o.sh as Image).convert(Image.FORMAT_RGBA8)
				for i in int(g[1]):
					var p: Dictionary = Art._cut({"tab": o.tab, "k": 1, "tex": null, "sh": null}, i, a.manifest(id))
					var cell := Rect2i(Vector2i(f, row) * size, size)
					bad += int(_cell(o.img, p.src, Vector2i(p.at) + piv, size) != _cell(col, cell, Vector2i.ZERO, size))
					var s2 := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
					if p.sh_src.size.x > 0.0:
						var tint := Image.create(int(p.sh_src.size.x), int(p.sh_src.size.y), false, Image.FORMAT_RGBA8)
						tint.fill(shade)
						s2.blit_rect_mask(tint, (o.sh as Image).get_region(p.sh_src), Rect2i(Vector2i.ZERO, tint.get_size()), Vector2i(p.sh_at) + piv)
					bad_sh += int(s2.get_data() != _clean(sh.get_region(cell), shade))
					f += 1
					n += 1
		check(n > 0 and bad == 0, "%s %s @%d: %d of %d frames differ from the approved sheet" % [id, c[1], k, bad, n])
		check(bad_sh == 0, "%s %s @%d: %d of %d shadows differ or lie elsewhere" % [id, c[1], k, bad_sh, n])


func _clean(im: Image, shade: Color) -> PackedByteArray:
	var out := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	out.blit_rect_mask(im, im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	return out.get_data()


## Team colour goes on the approved team pixels with G12's own table, and nowhere else.
func test_team_colour() -> void:
	var a = _reader()
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC % "wyvern" + "wyvern_manifest.json")).sheets.hover
	var col := _png(SRC % "wyvern" + String(src.file))
	var cell := Rect2i(0, 3 * int(src.fh), int(src.fw), int(src.fh))
	var want := col.get_region(cell)
	Catalog.tint_bytes(want, _png(SRC % "wyvern" + String(src.mask)).get_region(cell), Catalog.tint_lut(TEAM))
	var o := _job(a, "wyvern", "hover", "idle_0", 3, 1, TEAM)
	var p: Dictionary = Art._cut({"tab": o.tab, "k": 1, "tex": null, "sh": null}, 0, a.manifest("wyvern"))
	var piv := Vector2i(int(src.pivot[0]), int(src.pivot[1]))
	check(_cell(o.img, p.src, Vector2i(p.at) + piv, cell.size) == _cell(want, Rect2i(Vector2i.ZERO, cell.size), Vector2i.ZERO, cell.size), "the Wyvern in team colours is G12's tint of the approved cell")
	check(o.img.get_data() != _job(a, "wyvern", "hover", "idle_0", 3, 1).img.get_data(), "team colour changes the picture")
	a.piece("gryphon", "hover", "idle_0", 0, 1, TEAM)
	a.piece("gryphon", "hover", "idle_0", 0, 1, Color.RED)
	check_eq(a.stats().chunks, 1, "an aircraft without team patches (Gryphon) is loaded once for all owners")


func test_facing_rows() -> void:
	var a = _reader()
	for id in ["wyvern", "furies"]:
		var n: int = FACINGS[id]
		for turn in 4:
			for r in n:
				var yaw := TAU * r / n
				var seen := Facing.world_to_face0(Vector2.from_angle(yaw), turn).angle()
				check_eq(a.row_of(id, yaw, turn), posmod(roundi(seen / TAU * n), n), "%s yaw row %d, camera turn %d" % [id, r, turn])
	check_eq(a.row_of("wyvern", deg_to_rad(33.0)), 1, "33 degrees is nearest to 22.5")
	check_eq(a.row_of("wyvern", deg_to_rad(-22.5)), 15, "a yaw below zero")


func test_sequences() -> void:
	var a = _reader()
	check_eq(a.frame_at("wyvern", "idle", 0.0), {"sheet": "hover", "frame": "idle_0", "i": 0, "done": false}, "idle starts")
	check_eq(a.frame_at("wyvern", "idle", 7.0 / 8.0).frame, "idle_1", "a loop goes round")
	var d: float = a.seconds_of("wyvern", "launch")
	check_eq(a.frame_at("wyvern", "launch", d + 1.0).frame, "climb", "a launch stops at its last frame")
	check(a.frame_at("wyvern", "launch", d + 1.0).done and not a.frame_at("wyvern", "launch", 0.0).done, "done only at the end")
	check_eq(a.frame_at("wyvern", "launch", 0.0, true).frame, "climb", "the homecoming is the launch backwards")
	check_eq(a.frame_at("wyvern", "launch", d + 1.0, true).frame, "deck", "and ends on the deck")
	check_eq(a.alt_of("wyvern", "deck", "lift_1"), 1.5, "height of a frame")
	check_eq(a.frame_at("wyvern", "nothing", 0.0), {}, "an unknown sequence")
	for id in FRAMES:
		for q in a.manifest(id).sequences:
			var f: Dictionary = a.frame_at(id, q, 0.0)
			check(not a.piece(id, f.sheet, f.frame, 0, 1).is_empty(), "%s %s can be drawn" % [id, q])


func test_only_what_is_drawn_is_loaded() -> void:
	var a = _reader()
	var p: Dictionary = a.piece("gryphon", "hover", "idle_0", 5, 2)
	check_eq(p.k, 2, "the @2x art when asked for")
	check_eq(a.stats().chunks, 1, "one sequence, one facing row, one density")
	a.piece("gryphon", "hover", "idle_3", 5, 2)
	check_eq(a.stats().chunks, 1, "the next frame of the sequence is in the same chunk")
	var c: Dictionary = a._live.values()[0]
	for key in c:
		check(not c[key] is Image, "no decoded picture stays beside its texture (%s)" % key)
	check_eq(a.stats().bytes, p.tex.get_width() * p.tex.get_height() * 4 + p.sh.get_width() * p.sh.get_height() * 2, "the count is the textures' size")
	check(a.stats().bytes < 6 * 1024 * 1024, "a hovering Gryphon in this facing is under 6 MB at @2x (%d)" % a.stats().bytes)
	a.clock_test += Art.IDLE_MS + 1
	a.tick()
	check_eq(a.stats().bytes, 0, "what nobody draws goes")


func test_camera_turn_lets_the_old_rows_go() -> void:
	var a = _reader()
	a.piece("wyvern", "hover", "idle_0", a.row_of("wyvern", 0.0, 0), 1)
	a.piece("wyvern", "hover", "idle_0", 2, 1)
	a.clock_test += 50
	a.tick(1)
	check_eq(a.stats().chunks, 2, "at the turn itself nothing goes")
	a.piece("wyvern", "hover", "idle_0", a.row_of("wyvern", 0.0, 1), 1)
	a.piece("wyvern", "hover", "idle_0", 2, 1)
	a.clock_test += Art.TURN_MS + 1
	a.tick(1)
	check_eq(a.stats().chunks, 2, "only the rows the new view draws are kept")
	check(a._live.has(a._key("wyvern", "hover", "idle_0", 2, 1, Color.TRANSPARENT)), "a row both views draw stays")


func test_budget_is_held() -> void:
	var a = _reader(4 * 1024 * 1024)
	for row in 16:
		a.piece("wyvern", "hover", "idle_0", row, 1)
		a.clock_test += 1000
		check(a.stats().bytes <= a.budget, "budget held (%d)" % a.stats().bytes)
	for row in 16:
		a.piece("wyvern", "hover", "idle_0", row, 2)
		a.clock_test += 1000
		check(a.stats().bytes <= a.budget, "budget held at @2x (%d)" % a.stats().bytes)
	check(a.stats().drops > 0, "and it needed drops")
	check(a.peak <= a.budget, "at no moment more than the budget")


func test_least_recently_used_goes_first() -> void:
	var a = _reader()
	var keys: Array = []
	for row in 3:
		a.piece("wyvern", "hover", "idle_0", row, 1)
		keys.append(a._key("wyvern", "hover", "idle_0", row, 1, Color.TRANSPARENT))
		a.clock_test += 1000
	a.piece("wyvern", "hover", "idle_0", 0, 1)
	a.clock_test += 1000
	a.budget = a.stats().bytes
	a.piece("wyvern", "hover", "slide_l_0", 0, 1)
	check(not a._live.has(keys[1]) and a._live.has(keys[0]), "row 1 was drawn longest ago and goes, row 0 stays")


## When everything on screen is in use, a @2x picture finds no room and the craft is drawn from the 1x art; a 1x picture takes the room of @2x ones.
func test_a_full_budget_never_hides_a_craft() -> void:
	var a = _reader()
	a.piece("wyvern", "hover", "idle_0", 0, 2)
	a.budget = a.stats().bytes + 1024
	check_eq(a.piece("wyvern", "hover", "idle_0", 1, 2), {}, "no room for a second @2x row while the first is on screen")
	check_eq(a.stats().chunks, 1, "the one on screen stays")
	check_eq(a.piece("wyvern", "hover", "idle_0", 1, 1).get("k", 0), 1, "the 1x art takes the room of the @2x")
	check_eq(a.piece("wyvern", "hover", "idle_0", 1, 2).get("k", 0), 1, "and stands in where @2x has none")
	check(a.stats().bytes <= a.budget, "within the budget")


func test_loading_in_the_background() -> void:
	var a = Art.new()
	var first: Dictionary = a.piece("basilisk", "hover", "idle_0", 4, 1)
	check_eq(first, {}, "nothing yet on the first ask")
	check(a.busy(), "a worker has it")
	a.finish()
	var p: Dictionary = a.piece("basilisk", "hover", "idle_0", 4, 1)
	check(not p.is_empty(), "there after the worker is done")
	check_eq(a.piece("basilisk", "cruise", "move_0", 4, 1, Color.TRANSPARENT, p), p, "the last picture stays until the new one is there")
	a.finish()
	check(a.piece("basilisk", "cruise", "move_0", 4, 1, Color.TRANSPARENT, p) != p, "then the new one is drawn")
	check(a.want("basilisk", "launch", 4) == false, "want() asks ahead")
	a.finish()
	check(a.want("basilisk", "launch", 4), "and says when it is there")
	a.clear()
	check_eq(a.stats().bytes, 0, "clear() leaves nothing")


func test_effects() -> void:
	var a = _reader()
	check_eq([a.fx_row("seraph", "wash", "water"), a.fx_row("seraph", "wash", "snow")], [1, 2], "ground wash rows by terrain")
	for id in FRAMES:
		for f in a.manifest(id).fx:
			for r in a.manifest(id).fx[f].rows.size():
				check(not a.fx_piece(id, f, 1, r).is_empty(), "%s effect %s row %d" % [id, f, r])
	check(a.fx_piece("seraph", "wash", 2, 0).tex != a.fx_piece("seraph", "wash", 2, 2).tex, "dust is not snow")


func test_a_broken_manifest_is_refused() -> void:
	var a = _reader()
	var good: Dictionary = a.manifest("basilisk")
	var dir := "res://assets/art/g13_air/basilisk/"
	check_eq(Art.check(good, dir), [], "the real one passes")
	var cases := {
		"facings of": func(m): m.row_yaw_deg = 45.0,
		"has no height": func(m): m.sheets.hover.alt_m.erase("idle_2"),
		"rows for": func(m): m.sheets.hover.rows = 8,
		"ground point is not in the cell": func(m): m.sheets.cruise.pivot = [99, 400],
		"do not cover its frames": func(m): m.sheets.hover.groups.pop_back(),
		"with one name": func(m): m.sheets.gun.frames[1] = "gun_0",
		"its frames are not in sheet": func(m): m.sequences.launch.n = 99,
		"effect wash": func(m): m.fx.wash.rows = [],
		"is missing": func(m): m.packs["2"].file = "nothing.airpack",
		"bytes, not": func(m): m.packs["1"].bytes = 5,
		"is not whole in it": func(m): m.packs["1"].index.hover.idle_0.pop_back(),
		"not packed yet": func(m): m.erase("packs"),
		"no sheets": func(m): m.sheets = {},
	}
	for want in cases:
		var m: Dictionary = good.duplicate(true)
		cases[want].call(m)
		var bad: Array = Art.check(m, dir)
		check(bad.any(func(s): return String(s).contains(want)), "refused with '%s' (got %s)" % [want, str(bad.slice(0, 3))])
	check(a.open("nothing").contains("no readable manifest"), "a set that is not there")
	check_eq([a.piece("nothing", "hover", "idle_0", 0), a.problems.size()], [{}, 1], "it draws nothing and says so once")
	check_eq(a.open("other_name", dir), "", "a set of the same format from any folder")
	check(not a.piece("other_name", "hover", "idle_0", 15).is_empty(), "is drawn the same way")


# ---------------------------------------------------------------- floors
func test_a_broken_floor_manifest_is_refused() -> void:
	var dir := "res://assets/art/g13_air/floors/"
	var good: Dictionary = Art.read_manifest(dir + "manifest.json")
	check_eq(Art.check_floors(good, dir), [], "the real one passes")
	var v: String = good.views.keys()[0]
	var cases := {
		"no view attic": func(m): m.types[TYPES[0]] = ["attic"],
		"its pack is missing": func(m): m.views[v].file = "nothing.airpack",
		"its loop is not whole": func(m): m.views[v].segs.pop_back(),
		"no ground layer": func(m): m.views[v].layers.pop_front(),
		"no readable manifest": func(m): m.clear(),
	}
	for want in cases:
		var m: Dictionary = good.duplicate(true)
		cases[want].call(m)
		var bad: Array = Art.check_floors(m, dir)
		check(bad.any(func(s): return String(s).contains(want)), "refused with '%s' (got %s)" % [want, str(bad.slice(0, 3))])


func test_floors_are_whole() -> void:
	var a = _reader()
	check_eq(a._floors().get("order", []), TYPES, "the owner's bunker order")
	check_eq(a.problems, [], "no floor is refused")
	for t in TYPES:
		check(not a.floor_views(t).is_empty(), t + " has its picture")
		for v in a.floor_views(t):
			var d: Dictionary = a.floor_view(v)
			var scr = load("res://tools/art/g13_floor_%s.gd" % v)
			check(scr != null, "%s: the drawing it was made from is in the project" % v)
			if scr == null:
				continue
			check_eq(int(d.frames), int(scr.spec().frames), "%s: the whole loop" % v)
			var z := -1.0e9
			for l in d.layers.slice(2):
				check(float(l.depth_tiles) >= z, "%s: bands from back to front" % v)
				z = float(l.depth_tiles)


## The key frame of each floor, put together from the layers as the game draws them, against the picture the owner approved.
func test_floor_key_pictures() -> void:
	var a = _reader()
	for t in TYPES:
		for v in a.floor_views(t):
			var d: Dictionary = a.floor_view(v)
			var path := "res://docs/g13/contact/floors/%s.png" % String(load("res://tools/art/g13_floor_%s.gd" % v).spec().file)
			var want := _png(path)
			if want.get_size() != Vector2i(int(d.size[0]), int(d.size[1]) - int(d.get("up", 0))):   # the approved picture still has the generator's border
				want = want.get_region(Rect2i(int(d.crop[0]), int(d.crop[1]) + int(d.get("up", 0)), int(d.crop[2]), int(d.crop[3]) - int(d.get("up", 0))))
			var got := _compose(d, int(d.key))
			var up := int(d.get("up", 0))   # rows drawn later above the approved picture: the hangar's back corner, cut off flat before
			if up > 0:
				check_eq(int(d.origin[1]), 300 + up, "%s: the floor lies where it lay in the approved picture" % v)
				check_eq(Vector2i(int(d.size[0]), int(d.size[1])), want.get_size() + Vector2i(0, up), "%s: only rows were added" % v)
				check(_one_colour(got, 0), "%s: nothing touches the new upper edge" % v)
				check(not _one_colour(got, up - 1), "%s: the corner goes on above the approved picture" % v)
				got = got.get_region(Rect2i(0, up, want.get_width(), want.get_height()))
			check_eq(up > 0, v in ["gryphon_lift", "gryphon_turn", "wyvern_full"], "%s: the three pictures that were cut off were made taller, no other" % v)
			var bad := 0
			var x := want.get_data().to_int32_array()
			var y := got.get_data().to_int32_array()
			for i in x.size():
				bad += int(x[i] != y[i])
			check_eq(bad, 0, "%s: pixels that differ from the approved picture" % v)


## Is this row of a picture one colour, the background?
func _one_colour(im: Image, y: int) -> bool:
	for x in im.get_width():
		if im.get_pixel(x, y) != im.get_pixel(0, y):
			return false
	return true


func _compose(d: Dictionary, k: int) -> Image:
	var path := "res://assets/art/g13_air/floors/" + String(d.file)
	var still := {}
	Art._work({"kind": "still", "path": path, "at": int(d.still[0]), "len": int(d.still[1])}, still)
	var s: Array = d.segs[k / 16]
	var seg := {}
	Art._work({"kind": "seg", "path": path, "at": int(s[0]), "len": int(s[1])}, seg)
	var out := Image.create(int(d.size[0]) + 32, int(d.size[1]) + 32, false, Image.FORMAT_RGBA8)
	for l in d.layers.size():
		var im = still.layers[l].img
		if im != null:
			out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(still.layers[l].at))
		var a = Art.new()
		var c := {"tex": null, "tab": seg.tab, "cols": seg.cols, "n_layers": seg.n_layers, "used": 0, "turn": 0, "k": 1, "bytes": 0}
		a._sets["floors"] = {"man": {"views": {"v": d}}}
		a._live = {"floor|v|-1": {"layers": range(d.layers.size()).map(func(_i): return {"tex": null, "at": Vector2.ZERO, "size": Vector2.ZERO}), "used": 0, "turn": 0, "k": 1, "bytes": 0}, "floor|v|%d" % (k / 16): c}
		for r in a.floor_rects("v", l, k):
			out.blend_rect(seg.img, Rect2i(r[2]), Vector2i(r[1].position))
	return out.get_region(Rect2i(0, 0, int(d.size[0]), int(d.size[1])))


func test_floor_loads_its_loop_in_parts() -> void:
	var a = _reader()
	var v := ""
	for t in TYPES:
		for x in a.floor_views(t):
			if int(a.floor_view(x).frames) > 32:
				v = x
	check(v != "", "a loop longer than two parts")
	check(a.floor_ready(v, 0), "ready")
	check_eq(a.stats().chunks, 3, "the still picture, this part of the loop and the next")
	check(a.floor_rects(v, 0, 0).size() >= 1, "ground")
	a.clock_test += Art.IDLE_MS + 1
	a.floor_ready(v, 32)
	a.tick()
	check_eq(a.stats().chunks, 3, "parts of the loop that are over go")
	check(a.stats().bytes < 64 * 1024 * 1024, "%s holds %d bytes" % [v, a.stats().bytes])
	check_eq(a.floor_frame_at(v, 0.14 * 5 + 0.01), 5, "140 ms a frame")
	var b = _reader()
	check(b.floor_ready(v, 0, true), "ready")
	check_eq(b.stats().chunks, 2, "a loop that ends here does not load the part after it")


## A loop of many parts watched to its end: the part that is over goes as the next but one comes, so a floor never holds three parts of one.
func test_a_long_loop_holds_two_parts() -> void:
	var a = _reader()
	for v in ["gryphon_lift", "wyvern_turn"]:
		var d: Dictionary = a.floor_view(v)
		for k in int(d.frames) * 2:
			a.clock_test += 140
			a.tick()
			check(a.floor_ready(v, k % int(d.frames)), "%s frame %d is there" % [v, k])
			a.tick()
			a.floor_ready(v, k % int(d.frames))
			var parts: Array = a._live.keys().filter(func(q): return not String(q).ends_with("|-1"))
			if k > 3 and k % 16 > 3:
				check(parts.size() <= 2, "%s frame %d: %s" % [v, k, parts])
		a.clock_test += 100000
		a.tick()
		a.tick()
		check_eq(a.stats().bytes, 0, "and nothing stays")


func _part_bytes(d: Dictionary, i: int) -> int:
	var out := {}
	Art._work({"kind": "seg", "path": "res://assets/art/g13_air/floors/" + String(d.file), "at": int(d.segs[i][0]), "len": int(d.segs[i][1])}, out)
	return out.img.get_data_size()


## Textures of a floor part are made in pieces, a few MB in a frame, and show the same pixels as the whole picture.
func test_a_floor_part_comes_in_pieces() -> void:
	var a = _reader()
	for v in ["gryphon_lift", "seraph_rooms"]:
		var d: Dictionary = a.floor_view(v)
		var job := {"kind": "seg", "path": "res://assets/art/g13_air/floors/" + String(d.file), "at": int(d.segs[0][0]), "len": int(d.segs[0][1]), "k": 1, "band": Art.BAND, "floor": v, "part": 0}
		var out := {}
		Art._work(job, out)
		var c: Dictionary = a._begin("x", job, out)
		var most := 0
		var steps := 0
		while not c.todo.is_empty():
			var n := 0
			for q in c.todo:
				n += q[2].get_data_size()
			a._step(c, Art.LAND_BYTES)
			for q in c.todo:
				n -= q[2].get_data_size()
			most = maxi(most, n)
			steps += 1
		check(most <= Art.LAND_BYTES + Art.LAND_BYTES / 2 and steps > 1, "%s: at most %d bytes in a frame, in %d frames" % [v, most, steps])
		check_eq(c.bytes, _part_bytes(d, 0), "all of it is counted")
		var whole := {}
		var plain := job.duplicate()
		plain.erase("band")
		Art._work(plain, whole)
		check(a.floor_ready(v, 5), "there")
		var bad := 0
		var seen := 0
		for l in d.layers.size():
			var b = Art.new()
			b._sets["floors"] = {"man": {"views": {"v": d}}}
			b._live = {"floor|v|-1": a._live["floor|%s|-1" % v], "floor|v|0": {"tex": null, "tab": whole.tab, "cols": whole.cols, "n_layers": whole.n_layers, "used": 0, "turn": 0, "k": 1, "bytes": 0}}
			var x: Array = a.floor_rects(v, l, 5).filter(func(r): return r[1].size.y == 32.0)
			var y: Array = b.floor_rects("v", l, 5).filter(func(r): return r[1].size.y == 32.0)
			check_eq(x.size(), y.size(), "as many pieces")
			for i in x.size():
				seen += 1
				bad += 0 if x[i][1] == y[i][1] and x[i][0].get_image().get_region(Rect2i(x[i][2])).get_data() == whole.img.get_region(Rect2i(y[i][2])).get_data() else 1
		check(seen > 20 and bad == 0, "%s: %d of %d pieces differ" % [v, bad, seen])


## In the game a floor part takes several frames to come, however long a frame was: what was drawn in the frame before stays.
func test_a_floor_part_takes_several_frames_and_a_slow_frame_loses_nothing() -> void:
	var a = _reader()
	a.threaded = true
	var v := "gryphon_lift"
	a.floor_ready(v, 0)
	var steps := 0
	var before := 0
	while a.busy():
		OS.delay_msec(2)
		var left := _left(a)
		a.tick()
		before = maxi(before, left - _left(a))
		steps += 1 if left != _left(a) else 0
		a.floor_ready(v, 0)
	check(before > 0 and before <= Art.LAND_BYTES * 2, "no frame made more than a few MB of textures (%d in %d frames)" % [before, steps])
	check_eq(a.stats().chunks, 3, "still picture, part and next part")
	a.clock_test += 900   # a frame of almost a second
	a.tick()
	check(a.floor_ready(v, 0) and a.stats().chunks == 3, "nothing on the screen went")
	a.clock_test += 900
	a.tick()
	a.tick()
	check_eq(a.stats().chunks, 0, "two frames without it: gone")


## Bytes of pictures waiting to become textures.
func _left(a) -> int:
	var n := 0
	for key in a._jobs:
		for q in a._jobs[key].get("chunk", {}).get("todo", []):
			n += q[2].get_data_size()
	return n


## From the goal on, what nobody draws right now makes room; what is drawn may use the rest of the budget.
func test_over_the_goal_only_what_is_drawn_stays() -> void:
	var a = _reader()
	a._live = {"old": {"bytes": 60 * 1048576, "used": a.clock_test - 1000, "turn": 0, "seen": 0, "k": 1, "keep": 99999}, "now": {"bytes": 40 * 1048576, "used": a.clock_test, "turn": 0, "seen": 0, "k": 1, "keep": 99999}}
	a._bytes = 100 * 1048576
	check(a._room_for(10 * 1048576, true) and a._live.keys() == ["now"], "the old one went: %s" % [a._live.keys()])
	check(a._room_for(80 * 1048576, true) and a._live.keys() == ["now"], "over the goal with what is drawn, inside the budget")
	var b = _reader()
	for held in [0, 40 * 1048576]:   # the portals' pictures count too
		b._live = {"old": {"bytes": 30 * 1048576, "used": b.clock_test - 1000, "turn": 0, "seen": 0, "k": 1, "keep": 99999}, "now": {"bytes": 20 * 1048576, "used": b.clock_test, "turn": 0, "seen": 0, "k": 1, "keep": 99999}}
		b._bytes = 50 * 1048576
		b.others = held
		check(b._room_for(10 * 1048576, true) and b._live.has("old") == (held == 0), "portals hold %d: %s" % [held, b._live.keys()])
	check(a._bytes == 40 * 1048576, "counted")


## Looking through all air floors one after another: what is not on the screen any more goes soon, a short loop on the screen stays whole.
func test_looking_through_the_floors_leaves_room_for_the_aircraft() -> void:
	var a = _reader()
	a.threaded = true   # as in the game: a picture comes some frames after it was asked for
	var most := 0
	var asked := 0
	for pass_no in 2:
		for t in TYPES:
			for v in a.floor_views(t):
				var n := int(a.floor_view(v).frames)
				var there := false
				for tenth in 12:   # a view for 1.2 seconds, as fast as anyone looks from floor to floor
					a.clock_test += 100
					there = a.floor_ready(v, int(tenth * 100 / 140.0) % n)
					while a.busy():
						OS.delay_msec(1)
						a.tick()
						a.floor_ready(v, int(tenth * 100 / 140.0) % n)
						most = maxi(most, int(a.stats().bytes))
					a.tick()
				check(there, "%s is there" % v)
				asked += 1
				most = maxi(most, int(a.stats().bytes))
	check(asked >= 14, "every view of every floor (%d)" % asked)
	check(most < 80 * 1024 * 1024 and a.peak < 80 * 1024 * 1024, "never more than 80 of the 128 MB for floors (%d, at the most %d)" % [most, a.peak])
	a.threaded = false
	a.clear()
	for t in TYPES:
		for v in a.floor_views(t):
			if int(a.floor_view(v).frames) in range(33, 49):   # a loop of three parts, watched for three rounds: no part is read twice
				a.floor_ready(v, 0)
				for k in 48:
					a.clock_test += 140
					a.floor_ready(v, k % int(a.floor_view(v).frames))
					a.tick()
				var before := int(a.stats().loads)
				for k in 96:
					a.clock_test += 140
					a.floor_ready(v, k % int(a.floor_view(v).frames))
					a.tick()
				check_eq(int(a.stats().loads), before, "%s is not loaded again and again" % v)
