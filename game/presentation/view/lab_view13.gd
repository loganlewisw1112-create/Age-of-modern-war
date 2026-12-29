extends RefCounted
## G13 slice 6: the main lab floor's own part of the bunker view. The hall and its back rooms are a full floor's picture (full_floor_view13.gd,
## assets/art/g13_floor_lab); this file says which state of it stands (people and machines only move while the rules say so) and draws the third view mode:
## the strip east of the hall with the tunnel, the corridor and the four add-on bays (assets/art/g13_geolab), larger than the screen and panned.
## Pictures, threads and memory: finds_view13.gd. Drawing reads _facts only, copied from Lab13.page and Lab13.strip between two sim steps (B-328).
## The pan is the view's (under_floor_view.gd strip_focus): no order, save or hash knows it, and the pointer's tile comes from the same position the picture has.

const FV := preload("res://presentation/view/finds_view13.gd")
const Life = preload("res://presentation/view/life_view13.gd")
const ArtFile13 = preload("res://presentation/art/art_file13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const U = preload("res://sim/systems/understrike11.gd")

const GROUP := "g13_geolab"
const HALL_TILE := Vector2i(20, 0)          # the strip's tile (0, 0) on the floor (manifest hall_tile)
const BOUNDS := Rect2(100, 226, 1300, 740)  # local px of the view that the strip fills: tiles 20..42 x 0..16 with their walls and lips
const START := Vector2(560, 520)            # where the strip opens: the tunnel mouth and the first bay (local px)
const FRAME := Vector2(860, 520)            # local px that are always in sight
const CART_ORDER := 6000                    # a cart comes after everything of its band (a band has 10000 places), the nearer one after the farther

static var _facts := {}          # "bunker/floor" -> {strip, state, filled, busy, dark}
static var _asked := {}
static var _paged := {}
static var _shown := {}          # "bunker/floor/piece" -> look id drawn last
static var _carts := {}          # carts.json with its texture


# ================================================================ reading the simulation
static func on(w) -> bool:
	return w != null and Lab13.on(w)


static func is_lab(floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("full13", "")) == "lab"


static func facts(e: Dictionary, floor: Dictionary) -> Dictionary:
	return _facts.get(FV._key(e, floor), {})


static func pulse(w, fid: int, e: Dictionary, floor: Dictionary, free: bool, strip_shown: bool) -> void:
	if not on(w) or e.is_empty() or floor.is_empty():
		return
	var k := FV._key(e, floor)
	if free and int(_asked.get(k, -1)) != int(w.tick):
		_asked[k] = int(w.tick)
		read(w, fid, e, floor)
	FV.keep("lab", _ids(k) if strip_shown else [])


static func read(w, fid: int, e: Dictionary, floor: Dictionary) -> void:
	var k := FV._key(e, floor)
	var f: Dictionary = _facts.get(k, {"state": "", "filled": 0, "busy": false}).duplicate()
	f["strip"] = Lab13.strip(w, fid, int(floor.id))
	f["dark"] = not U.bunker_has_power(w, e) or not is_lab(floor) or bool(floor.get("room", {}).get("off13", false))
	if is_lab(floor) and (int(w.tick) - int(_paged.get(k, -C6.LAB_STEP)) >= C6.LAB_STEP or int(_paged.get(k, 0)) > int(w.tick)):
		_paged[k] = int(w.tick)
		var page: Dictionary = Lab13.page(w, fid, int(e.id))
		if int(page.get("floor_id", -1)) == int(floor.id):
			f["state"] = String(page.state)
			f["filled"] = int(page.filled)
			f["busy"] = at_work(page)
	_facts[k] = f


## True while the main lab does something: its project runs, a package is made or the lab is being raised a tier.
static func at_work(page: Dictionary) -> bool:
	if String(page.get("state", "")) != "run" or int(page.get("filled", 0)) == 0:
		return false
	var main: Dictionary = page.slots[0] if not (page.get("slots", []) as Array).is_empty() else {}
	return not (main.get("project", {}) as Dictionary).is_empty() and String(main.get("reason", "")) == "" \
			or not (page.get("packages", {}).get("queue", []) as Array).is_empty() or bool(page.get("tier", {}).get("here", false))


static func leave(bunker := -1) -> void:
	for d in [_facts, _asked, _paged, _shown]:
		for k in d.keys():
			if bunker < 0 or not String(k).begins_with("%d/" % bunker):
				d.erase(k)
	if bunker < 0:
		_carts = {}


# ================================================================ the hall and the back rooms (hooks of full_floor_view13.gd)
const NOBODY := Color(0.60, 0.64, 0.78)     # the light of a floor without its crew (residents13.gd TINT.nocrew)

## The state of the lab's picture: "empty" while nobody is at its posts (the shutdown picture has its crew on the round and the lamps on), a raid before
## that; the sim's own (power, switched off) with people there, and shutdown as well while the lab stands for another reason.
static func hall_state(e: Dictionary, floor: Dictionary, state: String) -> String:
	var f := facts(e, floor)
	if not is_lab(floor) or not state in ["running", "shutdown"] or String(f.get("state", "")) == "":
		return state
	if int(f.filled) == 0:
		return "empty"
	return state if String(f.state) == "run" else "shutdown"


## The light on the picture that stands (full_floor_view13.gd standing()) and on whoever walks through it.
static func light(look: Dictionary) -> Color:
	return NOBODY if String(look.get("state", "")) == "empty" else Color.WHITE


## The loop's time: the picture stands still while the crew has nothing to do.
static func hall_time(e: Dictionary, floor: Dictionary, layers: Dictionary, t: float) -> float:
	var f := facts(e, floor)
	if not is_lab(floor) or String(f.get("state", "")) == "" or bool(f.busy) or String(f.state) != "run":
		return t
	return (float(layers.get("key_frame", 0)) + 0.5) / maxf(0.001, float(layers.get("loop", {}).get("hz", 1.0)))


# ================================================================ the strip: which pictures
static func has_strip(e: Dictionary, floor: Dictionary) -> bool:
	return not (facts(e, floor).get("strip", {}) as Dictionary).is_empty()


## "stub" with no add-on, "short" while only the bays at the tunnel's end are in use, "long" for a bay farther out; open, shut by a raid, or dark.
static func corridor_look(strip: Dictionary, dark: bool) -> String:
	var used: Array = strip.bays.filter(func(b): return int(b.id) >= 0).map(func(b): return int(b.bay))
	if used.is_empty():
		return "stub"
	var reach := "long" if used.has(1) or used.has(3) else "short"
	return reach + ("_shut" if String(strip.door) == "shut" else "_dark" if dark else "_open")


## {piece: look id}: the rock of the strip, the corridor and every bay whose door lies on the corridor shown.
static func looks(f: Dictionary) -> Dictionary:
	var strip: Dictionary = f.get("strip", {})
	if strip.is_empty():
		return {}
	var cor := corridor_look(strip, bool(f.dark))
	var out := {"strip": "%s/strip/strip" % GROUP, "corridor": "%s/corridor/%s" % [GROUP, cor]}
	for b in strip.bays:
		var k := int(b.bay)
		if int(b.id) >= 0:
			out["bay%d" % k] = "%s/%d/%s" % [GROUP, k, "running" if String(b.look) == "idle" else String(b.look)]
		elif cor != "stub" and (k % 2 == 0 or cor.begins_with("long")):
			out["bay%d" % k] = "%s/%d/rock" % [GROUP, k]
	return out


static func _ids(key: String) -> Array:
	var out: Array = []
	var want := looks(_facts.get(key, {}))
	for piece in want:
		out.append(want[piece])
		var was := String(_shown.get(key + "/" + piece, ""))
		if was != "" and not FV.ready(want[piece]) and not out.has(was):
			out.append(was)
	return out


## {piece: picture} that stands now: the look asked for once it is whole, else the piece's last one. Pieces without any are left out.
static func pictures(e: Dictionary, floor: Dictionary) -> Dictionary:
	var out := {}
	var key := FV._key(e, floor)
	var want := looks(facts(e, floor))
	for piece in want:
		var k: String = key + "/" + piece
		if FV.ready(want[piece]):
			_shown[k] = want[piece]
		var p := FV.pic(String(_shown.get(k, "")))
		if not p.is_empty():
			out[piece] = p
	return out


## What moves in a bay: everything only while its project runs, and as many people as it has posts filled.
static func bay_layers(bay: Dictionary) -> Dictionary:
	var runs := String(bay.look) == "running"
	var out := {"motion": String(bay.look) != "idle"}
	for i in 6:
		out["crew%d" % i] = runs and i < int(bay.crew)
	return out


## The picture of bay `k`'s loop. The bays take their step one after the other, a quarter of a step apart: all four at once made that frame long.
static func bay_frame(k: int, t: float) -> int:
	var m := FV.manifest(GROUP)
	return int(t * 6.0 + 0.25 * k) + int(m.slots[k].phase)


# ================================================================ the strip: drawing (strip_canvas13.gd keeps and shows the parts)
const PIECES := ["strip", "corridor", "bay0", "bay1", "bay2", "bay3"]


## Local px of the strip's tile (0, 0): every part is painted round it.
static func place(v) -> Vector2:
	return v.iso(HALL_TILE.x, HALL_TILE.y)


## All that changes the strip's picture, for each piece that stands: `fixed` what it is, how it is lit and who is in it, `step` its loop's picture. "pick" is the
## frame round the bay the player clicked.
static func draw_keys(v, floor: Dictionary, e: Dictionary, t: float) -> Dictionary:
	var out := {}
	var pics := pictures(e, floor)
	var bays: Array = facts(e, floor).strip.bays
	var mod := Life._tint(floor)
	for piece in pics:
		var k := PIECES.find(piece) - 2
		var fixed := [pics[piece].id, mod]
		if k >= 0:
			fixed += [bays[k].look, bays[k].crew]
		var moves: bool = k >= 0 and bool(bay_layers(bays[k]).motion) and pics[piece].layers.values().any(func(l): return int(l.frames) > 1)
		out[piece] = {"fixed": fixed, "step": bay_frame(k, t) if moves else 0}
	for b in bays:
		if int(v.picked_addon) >= 0 and int(b.id) == int(v.picked_addon):
			out["pick"] = {"fixed": [int(b.bay)], "step": 0}
	return out


## The parts of one piece now: [{name, order (its place among all parts of the strip, the farthest first), shows (paint it again when this changes), moves,
## paint (what puts it on a canvas item)}]; `moving` leaves out what stands still. First the floors, then in every band of tiles the corridor, the bays 0 to 3 and
## the carts of that band.
static func cells(piece: String, v, floor: Dictionary, e: Dictionary, t: float, moving := false) -> Array:
	var bays: Array = facts(e, floor).strip.bays
	if piece == "pick":
		var sel: Array = bays.filter(func(b): return int(b.id) == int(v.picked_addon))
		return [] if moving or sel.is_empty() else [{"name": "pick", "order": -1, "shows": int(sel[0].bay), "moves": false, "paint": _outline.bind(v, sel[0])}]
	var out: Array = []
	var p: Dictionary = pictures(e, floor).get(piece, {})
	if p.is_empty():
		return out
	var turn := PIECES.find(piece)
	var mod := Life._tint(floor)
	var ground := not String(p.id).ends_with("/rock")      # bare rock is in the strip's own picture
	if ground and not moving:
		out.append({"name": piece, "order": -100000 + 1000 * turn, "shows": [p.id, mod], "moves": false,
			"paint": func(item): RenderingServer.canvas_item_add_texture_rect(item, Rect2(-(p.origin as Vector2), p.pages[0].get_size()), p.pages[0].get_rid(), false, mod)})
	for part in _parts_of(piece, p, bays, t):
		var frames := int(p.layers[part[1]].frames)
		if (moving and frames == 1) or (int(part[0]) < 0 and not ground):
			continue
		var order := -99900 + 1000 * turn + 20 * int(part[0]) + int(part[3]) if int(part[0]) < 0 else 10000 * int(part[0]) + 1000 * turn + 50 * int(part[3])
		out.append({"name": "%s/%s/%d" % [piece, part[1], int(part[0])], "order": order, "shows": [p.id, part[2], mod], "moves": frames > 1, "paint": _paint.bind(p, part, mod)})
	if turn >= 2 and String(bays[turn - 2].look) == "running" and String(p.id).ends_with("/running"):
		out.append_array(_cart_cells(turn - 2, t, mod))
	return out


static func _parts_of(piece: String, p: Dictionary, bays: Array, t: float) -> Array:
	if not piece.begins_with("bay"):
		return FV.parts(p.layers, {}, 0, 0)
	var k := int(piece.trim_prefix("bay"))
	return FV.parts(p.layers, bay_layers(bays[k]), 0, bay_frame(k, t))


## One layer of one band (life_view13.gd _draw_part) on a canvas item.
static func _paint(item: RID, p: Dictionary, part: Array, mod: Color) -> void:
	for r in p.layers[part[1]].bands[part[0]][part[2]]:
		RenderingServer.canvas_item_add_triangle_array(item, r[3], r[1], PackedColorArray([mod]), r[2], PackedInt32Array(), PackedFloat32Array(),
			(p.pages[int(r[0]) + 1] as Texture2D).get_rid())


static func _outline(item: RID, v, bay: Dictionary) -> void:
	var r := Rect2(float(bay.rect[0]), float(bay.rect[1]), float(bay.rect[2]), float(bay.rect[3]))
	var pts := PackedVector2Array()
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]:
		pts.append(v.iso(c.x, c.y) - place(v))
	RenderingServer.canvas_item_add_polyline(item, pts, PackedColorArray([Color(0.45, 1.0, 0.55, 0.95)]), 2.0)


static func carts() -> Dictionary:
	if _carts.is_empty():
		var rec: Dictionary = FV.manifest(GROUP).get("carts", {})
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FV.ART + GROUP + "/" + String(rec.get("list", ""))))
		var img := ArtFile13.image(FV.ART + GROUP + "/" + String(rec.get("file", "")))
		_carts = {"bays": (parsed as Dictionary).bays, "tex": ImageTexture.create_from_image(img), "cols": int(rec.cols),
			"cell": Vector2(float(rec.cell[0]), float(rec.cell[1])), "at": Vector2(float(rec.at[0]), float(rec.at[1]))}
	return _carts


static func _cart_cells(k: int, t: float, mod: Color) -> Array:
	var c := carts()
	var frames: Array = c.bays[k]
	var row: Array = frames[posmod(bay_frame(k, t), frames.size())]
	var out: Array = []
	for i in range(0, row.size(), 4):
		var src := Rect2(Vector2(int(row[i]) % int(c.cols), int(row[i]) / int(c.cols)) * (c.cell as Vector2), c.cell)
		var to := Rect2(Vector2(float(row[i + 1]), float(row[i + 2])) - (c.at as Vector2), c.cell)
		out.append({"name": "bay%d/cart%d" % [k, i / 4], "order": 10000 * int(row[i + 3]) + CART_ORDER + 32 * clampi(int(row[i + 2]) - 16 * int(row[i + 3]) + 32, 0, 120) + 8 * k + i / 4, "shows": [src, to, mod], "moves": true,
			"paint": func(item): RenderingServer.canvas_item_add_texture_rect_region(item, to, c.tex.get_rid(), src, mod)})
	return out


# ================================================================ the strip: frame and pan
## The strip's own scale: a fixed quarter step for the size of the window, never the hall's, and never a zoom.
static func strip_scale(content: Vector2) -> float:
	return clampf(floorf(minf(content.x / FRAME.x, content.y / FRAME.y) * 4.0) / 4.0, 0.75, 2.0)


## The local point in the middle of the window for a wished one: kept so that no more than the strip comes into sight.
static func clamp_focus(at: Vector2, content: Vector2, s: float) -> Vector2:
	var half := content / s * 0.5
	var out := at
	for i in 2:
		var lo: float = BOUNDS.position[i] + half[i]
		var hi: float = BOUNDS.end[i] - half[i]
		out[i] = clampf(at[i], lo, hi) if lo < hi else (lo + hi) * 0.5
	return out


# ================================================================ for the view's input and the HUD
## The add-on bay under `at` (a point of the floor view, iso px): {addon (its id, -1: solid rock), bay}, {} for none.
static func pick(v, at: Vector2) -> Dictionary:
	if v.shown_mode() != "strip":
		return {}
	var c: Vector2 = v.cell_of(at)
	for b in facts(v.entrance(), v.current_floor()).strip.bays:
		if Rect2(float(b.rect[0]), float(b.rect[1]), float(b.rect[2]), float(b.rect[3])).has_point(c):
			return {"addon": int(b.id), "bay": int(b.bay)}
	return {}


const LOOK_WORDS := {"dug": "DIGGING", "fit1": "FITTING OUT", "fit2": "FITTING OUT", "running": "AT WORK", "idle": "READY", "shutdown": "STOPPED", "damaged": "DAMAGED", "destroyed": "WRECKED"}


## [[local point, text, lit]] of the bays' names.
static func labels(v, floor: Dictionary, e: Dictionary) -> Array:
	var out: Array = []
	if v.shown_mode() != "strip":
		return out
	for b in facts(e, floor).strip.bays:
		var at := Vector2(float(b.rect[0]) + float(b.rect[2]) * 0.5, float(b.rect[1]) + 0.2)
		if int(b.id) < 0:
			out.append([at, "BAY %d  ·  solid rock" % (int(b.bay) + 1), false])
			continue
		var words: String = LOOK_WORDS.get(String(b.look), "")
		if String(b.look) in ["dug", "fit1", "fit2"]:
			words += "  %d%%" % int(b.percent)
		out.append([at, "%s  ·  %s" % [String(C6.LABELS.get(b.type, b.type)).to_upper(), words], true])
	return out
