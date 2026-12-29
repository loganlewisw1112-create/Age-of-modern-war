extends "res://tests/test_base.gd"
## G13 slice 9 (LOG-05i-R): the pictures of the shared power grid (assets/art/g13_grid, reader presentation/art/grid_art13.gd, tool tools/art/g13_grid_sheet.gd).
## Pictures are read from the files, not through the importer. `Art` and `dir` are variables so that a broken pack can be put in their place; the planted faults at the
## end do that in memory with the same checks.

var Art = preload("res://presentation/art/grid_art13.gd")
var dir := "res://assets/art/g13_grid/"
const ELECTRIC := ["idle", "out", "in", "off", "tripped", "cooling"]
const REPAIR := ["repair_0", "repair_1", "repair_2"]
const LOOP := {"idle": 1, "out": 12, "in": 12, "off": 1, "tripped": 24, "cooling": 24, "idle_hurt": 24, "out_hurt": 24, "in_hurt": 24, "off_hurt": 1, "tripped_hurt": 24,
	"cooling_hurt": 24, "wrecked": 24, "repair_wreck": 24, "repair_0": 24, "repair_1": 24, "repair_2": 24}
const CLIP := {"trip": [36, "out", "tripped"], "reset": [30, "cooling", "idle"], "isolate": [24, "idle", "off"], "energize": [24, "off", "idle"],
	"repair_0_lower": [24, "off_hurt", "repair_0"], "repair_1_lower": [24, "repair_0", "repair_1"], "repair_2_lower": [24, "repair_1", "repair_2"]}
const LINE := {"whole": [1, 1], "dead": [1, 1], "carry": [1, 12], "cooling": [1, 24], "whole_box": [1, 1], "dead_box": [1, 1], "carry_box": [1, 12], "cooling_box": [1, 24],
	"cut": [4, 24], "repair": [4, 24]}      # modules, frames
const ICONS := {"line_whole": 24, "line_carry": 24, "line_cut": 24, "line_tripped": 24, "line_cooling": 24, "line_repair": 24, "bunker_shares": 24, "bunker_takes": 24, "bunker_short": 24,
	"bunker_off": 24, "mark_shares": 15, "mark_takes": 15, "mark_short": 15, "mark_cut": 15, "mark_tripped": 15, "map_whole": 16, "map_carry": 16, "map_cut": 16, "map_cooling": 16}
const FLOOR := "res://docs/g13/grid/substation_floor.png"      # the approved terminal film round the substation, spot at (140, 170)
const LIMIT := 3 * 1024 * 1024
const ROOM := Rect2i(-125, -150, 260, 215)      # px round the spot a substation picture may cover: the back wall and the holding siding stay free of solid parts
const TOLD := 220                               # px at game size by which two states differ clearly

var _pics := {}
var _ground: Image = null


func _man() -> Dictionary:
	var m = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json"))
	return m if m is Dictionary else {}


func _art():
	var a = Art.new()
	a.threaded = false
	a.clock_test = 1000
	check_eq(a.open(dir), "", "the manifest is good")
	return a


func _sheet(file: String) -> Image:
	if not _pics.has(file):
		var im := Image.new()
		if im.load_png_from_buffer(FileAccess.get_file_as_bytes(dir + file)) != OK:
			im = null
		else:
			im.convert(Image.FORMAT_RGBA8)
		_pics[file] = im
	return _pics[file]


## One frame of a picture as the reader's parts lay it: a substation on the approved floor it is made for, the others on a plain ground. `solid`: without the see-through layer.
func _frame(a, group: String, key: String, frame: int, solid := false) -> Image:
	var im := Image.create(300, 260, false, Image.FORMAT_RGBA8)
	im.fill(Color8(96, 98, 92))
	if group == "sub":
		if _ground == null:
			_ground = Image.new()
			check_eq(_ground.load_png_from_buffer(FileAccess.get_file_as_bytes(FLOOR)), OK, "the approved floor opens")
			_ground.convert(Image.FORMAT_RGBA8)
		im.blit_rect(_ground, Rect2i(0, 0, 300, 260), Vector2i.ZERO)
	for p in a.parts(group, key, frame):
		if solid and String(p[0]).ends_with("_fx.png"):
			continue
		var s := _sheet(p[0])
		if s != null:
			im.blend_rect(s, p[1], Vector2i(140, 170) + p[2])
	return im


## Pixels that differ clearly between two pictures.
static func _apart(a: Image, b: Image, by := 60) -> int:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	for i in range(0, x.size(), 4):
		if absi(x[i] - y[i]) + absi(x[i + 1] - y[i + 1]) + absi(x[i + 2] - y[i + 2]) >= by:
			n += 1
	return n


## Everything wrong with a manifest: keys, files, sheet sizes, frames, anchors. Used on the real one and on broken copies.
func _faults(m: Dictionary) -> Array:
	var out: Array = []
	if String(m.get("format", "")) != "g13 grid 1" or int(m.get("hz", 0)) != 12:
		out.append("format")
	if m.get("sub_spot") != [181.0, 15.25] or m.get("line_step") != [32.0, 16.0] or float(m.get("line_r", 0)) != -3.0:
		out.append("anchor of the group")
	var sub: Dictionary = m.get("sub", {})
	for k in LOOP:
		if not sub.has(k):
			out.append("sub/%s missing" % k)
		elif not bool(sub[k].loop) or _count(sub[k]) != LOOP[k]:
			out.append("sub/%s frames %d" % [k, _count(sub[k])])
	for k in CLIP:
		if not sub.has(k):
			out.append("sub/%s missing" % k)
			continue
		var e: Dictionary = sub[k]
		if bool(e.loop) or [e.get("from"), e.get("to")] != [CLIP[k][1], CLIP[k][2]] or _count(sub.get(e.get("reverse_of", k), {})) != CLIP[k][0]:
			out.append("sub/%s is not the clip it should be" % k)
	for k in LINE:
		var e: Dictionary = m.get("line", {}).get(k, {})
		if e.is_empty() or int(e.modules) != LINE[k][0] or int(e.get("frames", 1)) != LINE[k][1]:
			out.append("line/%s" % k)
		elif int(e.size[0]) != 32 * LINE[k][0] or int(e.at[0]) != 0:
			out.append("line/%s does not join its neighbour" % k)
	for k in ICONS:
		var e: Dictionary = m.get("icons", {}).get(k, {})
		var want: Array = [float(ICONS[k]), 8.0 if k.begins_with("map_") else float(ICONS[k])]
		if e.is_empty() or e.size != want or e.at != [floorf(want[0] / 2), floorf(want[1] / 2)]:
			out.append("icons/%s" % k)
	for g in ["sub", "line", "icons"]:
		for k in m.get(g, {}):
			if not ((g == "sub" and (LOOP.has(k) or CLIP.has(k))) or (g == "line" and LINE.has(k)) or (g == "icons" and ICONS.has(k))):
				out.append("%s/%s is not in the list" % [g, k])
			for l in _layers(m[g][k]):
				var im := _sheet(String(l.file)) if FileAccess.file_exists(dir + String(l.file)) else null
				if im == null:
					out.append("%s does not open" % l.file)
					continue
				var top := 0
				for i in l.get("seq", [0]):
					top = maxi(top, int(i))
				var cols := int(l.get("cols", 1))
				if im.get_width() != cols * int(l.size[0]) or im.get_height() != (top / cols + 1) * int(l.size[1]) or l.get("seq", [0]).size() != int(l.get("frames", 1)):
					out.append("%s is not the sheet the manifest says" % l.file)
				if g == "sub" and not String(l.file).ends_with("_fx.png") and not ROOM.encloses(Rect2i(-int(l.at[0]), -int(l.at[1]), int(l.size[0]), int(l.size[1]))):
					out.append("%s stands outside its place" % l.file)
	return out


static func _layers(e: Dictionary) -> Array:
	if e.has("file"):
		return [e]
	return ["still", "move", "fx"].filter(func(q): return e.has(q)).map(func(q): return e[q])


static func _count(e: Dictionary) -> int:
	var n := 1
	for l in _layers(e):
		n = maxi(n, int(l.get("frames", 1)))
	return n


func test_every_key_size_and_anchor() -> void:
	check_eq(_faults(_man()), [], "keys, frames, sheets and anchors are as the list says")


func test_pack_is_small_and_has_no_strays() -> void:
	var m := _man()
	var named := {"manifest.json": true}
	for g in ["sub", "line", "icons"]:
		for k in m[g]:
			for l in _layers(m[g][k]):
				named[String(l.file)] = true
	var total := 0
	for d in ["", "sub/", "line/", "icons/"]:
		for f in DirAccess.get_files_at(dir + d):
			if f.ends_with(".import"):
				continue
			check(named.has(d + f), "%s is named by the manifest" % (d + f))
			total += FileAccess.get_file_as_bytes(dir + d + f).size()
	check(total > 10000 and total < LIMIT, "the pack is %d bytes, under 3 MB" % total)


## Every two states are told apart in one still frame at game size; the running arrows are small, so they count with their colour.
func test_states_differ_at_game_size() -> void:
	var a = _art()
	var shots := {}
	for k in ELECTRIC + ["idle_hurt", "repair_1", "wrecked"]:
		shots[k] = _frame(a, "sub", k, 4)
	var ks: Array = shots.keys()
	var least := 1 << 30
	for i in ks.size():
		for j in range(i + 1, ks.size()):
			var n := _apart(shots[ks[i]], shots[ks[j]])
			var need: int = 90 if [ks[i], ks[j]].all(func(q): return q in ["idle", "out", "in"]) else TOLD
			least = mini(least, n)
			check(n >= need, "%s and %s differ by %d px (at least %d)" % [ks[i], ks[j], n, need])
	print("    least difference between two substation states: %d px" % least)
	for k in ELECTRIC:
		check(_apart(_frame(a, "sub", k, 4), _frame(a, "sub", k + "_hurt", 4)) >= TOLD, "%s shows its damage" % k)
	# tripped and wrecked must not be mistaken even without vapour and lamps
	check(_apart(_frame(a, "sub", "tripped", 8, true), _frame(a, "sub", "wrecked", 8, true)) >= 4000, "tripped and wrecked have different shapes")
	var ln := ["whole", "carry", "cooling", "dead"]
	for i in 4:
		for j in range(i + 1, 4):
			var n := 0
			for box in ["", "_box"]:
				n += _apart(_frame(a, "line", ln[i] + box, 4), _frame(a, "line", ln[j] + box, 4), 40)
			check(n >= 12, "line %s and %s differ by %d px" % [ln[i], ln[j], n])
	check(_apart(_frame(a, "line", "cut", 4), _frame(a, "line", "repair", 4)) >= TOLD, "a cut line and a line under repair differ")
	var ic: Array = ICONS.keys()
	for i in ic.size():
		for j in range(i + 1, ic.size()):
			if ICONS[ic[i]] == ICONS[ic[j]]:
				check(_apart(_frame(a, "icons", ic[i], 0), _frame(a, "icons", ic[j], 0)) >= 10, "icons %s and %s differ" % [ic[i], ic[j]])


## A clip begins and ends on the picture it joins: no jump when the view goes from one to the other. The see-through layer is left out: a cloud is always moving.
func test_clips_join_their_loops() -> void:
	var a = _art()
	for k in CLIP:
		var e: Dictionary = a.ends("sub", k)
		check_eq([e.from, e.to], [CLIP[k][1], CLIP[k][2]], "%s says what it joins" % k)
		var last: int = a.frames("sub", k) - 1
		var joins: int = a.frames("sub", e.to) - 1 if k == "trip" else 0      # the red lamp flashes on: a trip ends on the frame before the loop's first
		check_eq(_apart(_frame(a, "sub", k, last, true), _frame(a, "sub", e.to, joins, true), 1), 0, "%s ends on %s" % [k, e.to])
		if k.begins_with("repair"):
			continue      # the gantry is set up at the first step
		check_eq(_apart(_frame(a, "sub", k, 0, true), _frame(a, "sub", e.from, 0, true), 1), 0, "%s begins on %s" % [k, e.from])
	check_eq(a.frame_at("sub", "trip", 99.0), 35, "a clip stays at its last frame")
	check_eq(a.frame_at("sub", "out", 1.25), 3, "a loop goes round at 12 frames a second")


## Nothing moves without an event: on and idle, and switched off, are still pictures; the fans turn only while power is carried; no repair gear stands in a base picture.
func test_movement_only_for_an_event() -> void:
	var a = _art()
	for k in ["idle", "off"]:
		check_eq(a.frames("sub", k), 1, "%s stands still" % k)
	for k in ["out", "in"]:
		check(_apart(_frame(a, "sub", k, 0), _frame(a, "sub", k, 1), 30) >= 20, "%s: the fans turn" % k)
	for k in ["tripped", "cooling"]:
		check_eq(_apart(_frame(a, "sub", k, 0, true).get_region(Rect2i(0, 120, 300, 140)), _frame(a, "sub", k, 1, true).get_region(Rect2i(0, 120, 300, 140)), 1), 0, "%s: the fans stand" % k)
	var yellow := func(im: Image) -> int:      # in the place of the gantry; the flow board and the gate are outside it
		var n := 0
		for y in range(100, 200):
			for x in range(166, 228):
				var c := im.get_pixel(x, y)
				n += int(c.r > 0.6 and c.g > 0.45 and c.g < c.r * 0.9 and c.b < 0.3)
		return n
	var base: int = yellow.call(_frame(a, "sub", "off", 0))
	check(yellow.call(_frame(a, "sub", "repair_1", 0)) > base + 150, "the gantry is there during a repair")
	for k in ELECTRIC:
		check(absi(yellow.call(_frame(a, "sub", k, 0, true)) - base) < 60, "%s holds no repair gear" % k)


func test_nothing_is_loaded_until_it_is_drawn() -> void:
	var a = _art()
	for k in 5:
		a.tick()
	check_eq([a.loads, a.bytes()], [0, 0], "only the manifest is held while no grid picture is in view")
	check(a.want("sub", "tripped"), "asked for, it is there")
	check_eq(a.loads, 3, "its three sheets and nothing else")
	check(a.bytes() < 24 * 1024 * 1024, "%d bytes of texture" % a.bytes())
	a.clock_test += a.IDLE_MS + 1
	a.tick()
	check_eq(a.bytes(), 0, "let go when it is no longer drawn")
	var b = Art.new()
	check_eq(b.open("res://assets/art/none/"), "no manifest of this format in res://assets/art/none/", "a missing pack is refused in words")
	var top := 0
	for g in ["sub", "line", "icons"]:
		for k in a.keys(g):
			var c = _art()
			c.want(g, k)
			top = maxi(top, c.bytes())
	print("    largest picture in memory: %d bytes" % top)
	check(top < 24 * 1024 * 1024, "no picture takes more than 24 MB")


## The threaded way gives the same: asked for once, taken in by tick(), never waited for.
func test_threaded_loading() -> void:
	var a = _art()
	a.threaded = true
	check(not a.want("icons", "line_cut"), "not there at once")
	var until := Time.get_ticks_msec() + 5000
	while a.loads == 0 and Time.get_ticks_msec() < until:
		OS.delay_msec(2)
		a.tick()
	check(a.want("icons", "line_cut"), "there after the worker is done")


## Planted faults: each must be found by the check that is there for it.
func test_planted_faults_are_found() -> void:
	var m := _man()
	var n := m.duplicate(true)
	n.sub.erase("tripped")
	check(_faults(n).has("sub/tripped missing"), "a missing state is found")
	n = m.duplicate(true)
	n.line.carry.at[0] = 3.0
	check(_faults(n).has("line/carry does not join its neighbour"), "a moved line anchor is found")
	n = m.duplicate(true)
	n.sub.wrecked.still.at[0] = 400.0
	check(_faults(n).has("sub/wrecked.png stands outside its place"), "a moved substation anchor is found")
	n = m.duplicate(true)
	n.sub.out.move.size[0] += 1.0
	check(_faults(n).has("sub/out_move.png is not the sheet the manifest says"), "a wrong size is found")
	n = m.duplicate(true)
	n.icons["extra"] = n.icons.line_cut
	check(_faults(n).has("icons/extra is not in the list"), "a stray key is found")
	n = m.duplicate(true)
	n.sub.trip.to = "wrecked"
	check(_faults(n).has("sub/trip is not the clip it should be"), "a clip with a wrong end is found")
	var a = _art()
	a._man.sub.tripped = a._man.sub.off.duplicate(true)
	check(_apart(_frame(a, "sub", "tripped", 4), _frame(a, "sub", "off", 4)) < TOLD, "a tripped picture that looks like a switched-off one falls under the limit")
	a = _art()
	a._man.sub.trip.move.seq[35] = 0.0
	check(_apart(_frame(a, "sub", "trip", 35, true), _frame(a, "sub", "tripped", 23, true), 1) > 0, "a clip that jumps at its end is found")
