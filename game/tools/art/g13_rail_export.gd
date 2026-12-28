extends SceneTree
## G13 slice 4 LOG-04: cuts the scenes of tools/art/g13_rail_rooms.gd into game sprites (assets/art/g13_rail/rooms/*.png, rooms/rooms.json).
##   godot --headless --path . -s tools/art/g13_rail_export.gd -- --gen[=station,hub,track,crew,gates]     (all parts without a list; a part keeps the rest of rooms.json)
## Every sprite is placed like the g11 props: draw at iso(origin tile) - pivot, iso(x, y) = ((x - y) * 32, (x + y) * 16). Origin: station wing (-6, 3),
## hub (0, 0), track tile = its own tile. `key`: draw order among units, origin.x + origin.y + key (ground = before every unit, near = after them).
## A sheet is a strip of `frames` cells of w x h with one pivot. Moving parts (deck, weight, bridge, trolley, grab) are drawn at an offset the game computes.
const K = preload("res://tools/art/g13_floor_kit.gd")
const R = preload("res://tools/art/g13_rail_rooms.gd")
const Y = preload("res://tools/art/g13_rail_yard.gd")
const G = preload("res://tools/art/g13_rail_gates.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")

const OUT := "res://assets/art/g13_rail/rooms/"
var W := 600
var H := 440
var ORG := Vector2(350, 120)
var recs := {}


func _init() -> void:
	var what: Array = ["station", "hub", "track", "crew", "gates"]
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--hall="):
			K._load_art()
			_hall(s.substr(7))
			quit()
			return
		if s.begins_with("--gen="):
			what = Array(s.substr(6).split(","))
	K._load_art()
	var jp := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(jp)
	if FileAccess.file_exists(jp + "rooms.json"):
		recs = JSON.parse_string(FileAccess.get_file_as_string(jp + "rooms.json"))
	for w: String in what:
		call("_" + w)
	var f := FileAccess.open(jp + "rooms.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(recs, " ", true))
	f.close()
	quit()


## The plain hall with the west mouth's gap, for the design sheets only (not a game file): --hall=<abs png>
func _hall(path: String) -> void:
	_view(1190, 700, Vector2(480, 100))
	_begin()
	var img := _blank()
	K._hall(img, [])
	K._lips(img)
	K._walls(img, {"w": [[6, 9]]})
	img.save_png(path)


## Draw order inside the hub's track field: by y (the tracks run along x and a car is 3.5 tiles long, so x + y would put it over what stands before it).
func _band(x: float, y: float) -> float:
	return snappedf(20.0 + (y - 6.0) + x * 0.01, 0.001)


func _view(w: int, h: int, o: Vector2) -> void:
	W = w
	H = h
	ORG = o


func _begin() -> void:
	K.ORG = ORG
	K.CW = W
	K.CH = H
	K._T = M.pose(ORG, 0.0)


func _shot(build: Callable, shadow := true, line := true, seed := 5) -> Image:
	_begin()
	var S: Array = []
	build.call(S)
	var cv = P.Canvas.new(W, H)
	if shadow:
		M.shadow(cv, S, ORG)
	M.render_z(cv, S, ORG, seed)
	if line:
		C.selout(cv)
	return cv.img


func _blank() -> Image:
	return Image.create(W, H, false, Image.FORMAT_RGBA8)


func _over(dst: Image, src: Image) -> Image:
	dst.blend_rect(src, Rect2i(0, 0, W, H), Vector2i.ZERO)
	return dst


## src inside the polygon (pixels) over dst.
func _clip(dst: Image, src: Image, poly: PackedVector2Array) -> void:
	var mk = P.Canvas.new(W, H)
	mk.poly(poly, Color.WHITE)
	dst.blend_rect_mask(src, mk.img, Rect2i(0, 0, W, H), Vector2i.ZERO)


## Darker by k; under half light it also goes a little blue, above that it keeps its colour.
func _dark(im: Image, k := 0.42) -> Image:
	var cool := 1.0 if k < 0.5 else 0.0
	var o := im.duplicate() as Image
	for y in o.get_height():
		for x in o.get_width():
			var c := o.get_pixel(x, y)
			if c.a > 0.0:
				o.set_pixel(x, y, Color(c.r * k, c.g * k * (1.0 + 0.04 * cool), c.b * k * (1.0 + 0.16 * cool), c.a))
	return o


func _put(room: String, name: String, frames: Array, cls: String, key: float, more := {}) -> void:
	var u := Rect2i()
	for im: Image in frames:
		var r := im.get_used_rect()
		if r.size != Vector2i.ZERO:
			u = r if u.size == Vector2i.ZERO else u.merge(r)
	var img := Image.create(u.size.x * frames.size(), u.size.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		img.blit_rect(frames[i], u, Vector2i(i * u.size.x, 0))
	var fn := "%s_%s.png" % [room, name]
	img.save_png(ProjectSettings.globalize_path(OUT) + fn)
	if not recs.has(room):
		recs[room] = {"props": {}}
	var rec := {"file": "rooms/" + fn, "w": u.size.x, "h": u.size.y, "frames": frames.size(), "pivot": [int(ORG.x) - u.position.x, int(ORG.y) - u.position.y], "class": cls, "key": key}
	rec.merge(more)
	recs[room].props[name] = rec
	print("G13_RAIL_ROOM %s_%s %dx%d x%d" % [room, name, u.size.x, u.size.y, frames.size()])


func _iso(x: float, y: float, z := 0.0) -> Vector2:
	return ORG + Vector2((x - y) * 32.0, (x + y) * 16.0 - z * 9.8)


# ================================================================== the station
func _station_ground(tr: String, back: Callable, lit: bool, bore := true, pit := true) -> Image:
	_begin()
	var img := _blank()
	for y in 9:
		for x in range(0, 6):
			K._blit(img, K._tile("conc", x + 4, y + 2), _iso(x, y) - Vector2(32, 0))
	if tr != "":
		_over(img, _shot(func(S): R.station_floor(S, tr), false, false))
		var ext := _shot(func(S):
			var pt := M.part(S, -1)
			for i in 8:
				var k := 1.0 - i / 8.0
				K.pg(pt, [Vector3(0.12, 9 + i * 0.16, 0), Vector3(2.9, 9 + i * 0.16, 0), Vector3(2.9, 9.16 + i * 0.16, 0), Vector3(0.12, 9.16 + i * 0.16, 0)], Color(0.28 * k, 0.28 * k, 0.26 * k, k))
				for t: float in [R.TA, R.TB]:
					for o: float in [-0.25, 0.25]:
						K.ln(pt, Vector3(t + o, 9 + i * 0.16, 0.01), Vector3(t + o, 9.16 + i * 0.16, 0.01), Color(0.7 * k, 0.7 * k, 0.68 * k, k)), false, false)
		_over(img, ext)
	if pit:
		var hole := PackedVector2Array([_iso(3, 0), _iso(6, 0), _iso(6, 3), _iso(3, 3)])
		var bl := _blank()
		bl.fill(Color8(9, 11, 13))
		_clip(img, bl, hole)
		_clip(img, _shot(func(S): R.lift_pit(S), false, false), hole)
	if bore:
		var poly := PackedVector2Array()
		for q: Vector2 in R.arch(0.12, 2.9):
			poly.append(_iso(q.x, 0.0, q.y))
		var b2 := _blank()
		b2.fill(Color8(6, 7, 8))
		_clip(img, b2, poly)
		_clip(img, _shot(func(S): R.bore(S, "n", 0.0, 0.12, 2.9, [R.TA, R.TB], lit), false, false), poly)
	_over(img, _shot(back))
	return img


func _station() -> void:
	_view(600, 460, Vector2(340, 130))
	var back := func(S: Array) -> void:
		R.station_back(S)
		R.lift_back(S)
	var on := _station_ground("laid", back, true)
	_put("station", "ground", [on], "ground", 0.0)
	var off := _dark(_station_ground("laid", func(S: Array) -> void:
		R.station_back(S, false)
		R.lift_back(S, false), false))
	_put("station", "ground_dark", [off], "ground", 0.0)
	_put("station", "ground_ruin", [_over(_dark(off, 0.95), _shot(func(S): R.station_ruin(S)))], "ground", 0.0)
	_put("station", "ground_damaged", [_over(_dark(on, 0.78), _shot(func(S): R.station_hurt(S)))], "ground", 0.0)
	_put("station", "stage_dig", [_station_ground("", func(S): R.station_stage(S, 0), false, false, false)], "ground", 0.0)
	_put("station", "stage_shell", [_station_ground("", func(S): R.station_stage(S, 1), false, true, true)], "ground", 0.0)
	_put("station", "stage_fit", [_station_ground("", func(S): R.station_stage(S, 2), false, true, true)], "ground", 0.0)
	_put("station", "near", [_shot(func(S): R.station_near(S))], "near", 15.0)
	_put("station", "door", range(6).map(func(i): return _shot(func(S): R.door(S, i / 5.0))), "near", 15.1, {"hz": 3.0})
	_put("station", "lift_deck", [_shot(func(S): R.lift_deck(S), false), _shot(func(S): R.lift_deck(S, 1.0), false)], "move", 3.0, {"frames_are": ["free", "wedges out (braked)"]})
	_put("station", "lift_ropes", [_shot(func(S): R.lift_ropes(S, 0.5, 7.9), false, false)], "sorted", 4.4, {"draw": "over the deck while it is at or below this floor, cut at the deck's sockets; z 0.5 .. 7.9 m"})
	_put("station", "lift_weight", [_shot(func(S): R.counterweight(S), false)], "move", 3.05)
	_put("station", "lift_sheaves", range(6).map(func(i): return _shot(func(S):
		R.sheave(S, 3.35, TAU / 5.0 * i / 6.0)
		R.sheave(S, 5.65, TAU / 5.0 * i / 6.0), false)), "sorted", 3.06, {"hz": 12.0, "note": "plays while the lift moves; backwards on the way up"})
	_put("station", "lift_gate", range(5).map(func(i): return _shot(func(S): R.lift_gate(S, i / 4.0))), "sorted", 7.55, {"hz": 6.0})
	_put("station", "lift_post_w", [_shot(func(S): R.lift_post(S, 3.12))], "sorted", 6.2)
	_put("station", "lift_post_e", [_shot(func(S): R.lift_post(S, 5.88))], "sorted", 9.0)
	_put("station", "runway", [_shot(func(S): R.runway_east(S))], "sorted", 13.5)
	_put("station", "crane_bridge", [_shot(func(S): R.crane_bridge(S, 6.0), false)], "move", 14.0, {"at": [0.0, 6.0]})
	_put("station", "crane_trolley", range(4).map(func(i): return _shot(func(S): R.crane_trolley(S, 2.0, 6.0, TAU / 3.0 * i / 4.0), false)), "move", 14.05, {"at": [2.0, 6.0], "hz": 10.0})
	_put("station", "crane_grab", [_shot(func(S): R.crane_grab(S, 2.0, 6.0, 5.0, 0.0), false), _shot(func(S): R.crane_grab(S, 2.0, 6.0, 5.0, 0.5), false), _shot(func(S): R.crane_grab(S, 2.0, 6.0, 5.0, 1.0), false),
		_shot(func(S): R.crane_grab(S, 2.0, 6.0, 5.0, 1.0, true), false)], "move", 13.9, {"at": [2.0, 6.0], "z_m": 5.0, "frames_are": ["open", "closing", "closed", "closed with 4 pallets"]})
	_put("station", "booth", range(4).map(func(i):
		K.PH = i / 8.0
		return _shot(func(S): R.booth(S, 5.35, 8.4))), "sorted", 13.9, {"hz": 4.0})
	_put("station", "booth_dark", [_dark(_shot(func(S): R.booth(S, 5.35, 8.4, false)))], "sorted", 13.9)
	for e in [["n", 2.98, 0.42, 3.4], ["s", 2.98, 8.55, 11.6]]:
		_put("station", "signal_" + e[0], range(3).map(func(i): return _shot(func(S): R.signal_mast(S, e[1], e[2], [0, 1, -1][i]))), "sorted", e[3], {"frames_are": ["red", "green", "off"]})
	_put("station", "pallet", range(4).map(func(i): return _shot(func(S):
		load("res://tools/art/g13_rail_model.gd").pallet(S, M.sub(K._T, Vector3(3.68 * 4.0, 4.4 * 4.0, 0.0), PI * 0.5), Vector3.ZERO, i))), "sorted", 8.1, {"at": [3.68, 4.4], "note": "one pallet of the lay-down box, four kinds; slots every 0.26 tile in y and 0.34 in x"})
	recs.station["origin"] = [-6, 3]
	recs.station["size"] = [6, 9]
	recs.station["track_x"] = {"home": R.TA, "visitor": R.TB}
	recs.station["car_y"] = [6.25, 2.75]
	recs.station["deck_rect"] = [3.0, 0.0, 3.0, 3.0]
	recs.station["crane_cycle"] = {"s": 12.0, "note": "keys [time 0..1, bridge y, trolley x, hook z m, grab frame]; the car's side: track centre x, the box: 3.9. Unloading; play backwards (grab frames too) to load",
		"keys": [[0.0, 6.0, 2.2, 5.6, 0], [0.12, 6.0, 2.2, 2.95, 0], [0.2, 6.0, 2.2, 2.95, 2], [0.22, 6.0, 2.2, 2.95, 3], [0.36, 6.0, 2.2, 5.6, 3], [0.52, 5.2, 3.9, 5.6, 3], [0.64, 5.2, 3.9, 1.85, 3], [0.68, 5.2, 3.9, 1.85, 2], [0.72, 5.2, 3.9, 1.85, 0], [0.84, 5.2, 3.9, 5.6, 0], [1.0, 6.0, 2.2, 5.6, 0]]}


# ================================================================== the hub
func _hub() -> void:
	_view(1190, 700, Vector2(480, 100))
	var mouth := func(img: Image, lit: bool) -> Image:
		var poly := PackedVector2Array()
		for q: Vector2 in R.arch(6.2, 9.0):
			poly.append(_iso(0.0, q.x, q.y))
		var b2 := _blank()
		b2.fill(Color8(6, 7, 8))
		_clip(img, b2, poly)
		_clip(img, _shot(func(S): R.bore(S, "w", 0.0, 6.2, 9.0, [R.HT[0], R.HT[1]], lit), false, false), poly)
		return _over(img, _shot(func(S): R.hub_back(S), false, false))
	var fl := func(S: Array) -> void:
		R.hub_floor(S)
		Y.floor_marks(S)
	var on: Image = mouth.call(_shot(fl, false, false), true)
	_put("hub", "ground", [on], "ground", 0.0)
	var off := _dark(mouth.call(_shot(fl, false, false), false), 0.78)      # the hall round it keeps its own light
	_put("hub", "ground_dark", [off], "ground", 0.0)
	_put("hub", "ground_ruin", [_over(_dark(off, 0.95), _shot(func(S):
		R.hub_ruin(S)
		Y.ruin(S)))], "ground", 0.0)
	_put("hub", "ground_damaged", [_over(on.duplicate() as Image, _shot(func(S): R.hub_hurt(S)))], "ground", 0.0)
	var none := _blank()
	mouth.call(none, true)
	_put("hub", "mouth", [none], "sorted", 9.0, {"note": "the west mouth alone, over the hall's own wall sprites"})
	_yard()
	_put("hub", "stage_prep", [_shot(func(S): R.hub_floor(S, "prep"), false, false)], "ground", 0.0)
	_put("hub", "stage_bed", [mouth.call(_shot(func(S): R.hub_floor(S, "bed"), false, false), false)], "ground", 0.0)
	var tl: Array = []
	for t: Dictionary in R.hub_turnouts():
		_put("hub", "blades_" + t.id, range(4).map(func(i): return _shot(func(S): R.turnout(M.part(S, 1), t.p, t.sx, t.sy, i / 3.0, "blades"), false, false)), "ground", 0.1, {"hz": 6.0, "frames_are": "0 straight on .. 3 set to the side"})
		_put("hub", "machine_" + t.id, range(4).map(func(i): return _shot(func(S): R.point_machine(S, t.p, t.sx, t.sy, i / 3.0))), "sorted", _band(t.p.x, t.p.y - t.sy * 0.62), {"hz": 6.0})
		tl.append({"id": t.id, "at": [snappedf(t.p.x, 0.001), t.p.y], "to": [snappedf(t.to.x, 0.001), t.to.y]})
	_put("hub", "cabin", [_shot(func(S): R.cabin(S))], "sorted", 19.6)
	_put("hub", "cabin_dark", [_dark(_shot(func(S): R.cabin(S, false)))], "sorted", 19.6)
	_put("hub", "island", [_shot(func(S): R.island(S))], "sorted", _band(16.4, 9.5))
	_put("hub", "island_dark", [_dark(_shot(func(S): R.island(S, false)))], "sorted", _band(16.4, 9.5))
	for e in [["w", 2.4, 5.9], ["m", 12.2, 9.5], ["e", 19.3, 9.5]]:
		_put("hub", "signal_" + e[0], range(3).map(func(i): return _shot(func(S): R.signal_mast(S, e[1], e[2], [0, 1, -1][i]))), "sorted", _band(e[1], e[2]), {"frames_are": ["red", "green", "off"]})
	recs.hub["origin"] = [0, 0]
	recs.hub["size"] = [20, 14]
	recs.hub["tracks_y"] = R.HT
	recs.hub["turnouts"] = tl
	recs.hub["wall_gap_w"] = [6, 9]
	recs.hub["roads"] = R.roads().map(func(r): return r.map(func(q): return [snappedf(q.x, 0.001), snappedf(q.y, 0.001)]))
	recs.hub["note"] = "ground lies over the hall's own concrete; leave the hall's west wall sprites out for y 6..8. blades: only the ids listed in turnouts move; a road sets w1 (T3, T4) and w2 (T4)"


# the hub's yard: tools/art/g13_rail_yard.gd
func _yard() -> void:
	_put("hub", "shelves", [_shot(func(S): Y.shelves(S))], "sorted", 9.0)
	_put("hub", "jacks", range(6).map(func(i): return _shot(func(S): Y.jacks(S, i / 5.0))), "sorted", 11.6, {"hz": 0.8, "frames_are": "0 wagon low .. 5 up 1.15 m; up, wait, down again"})
	_put("hub", "rack", [_shot(func(S): Y.rack(S))], "sorted", 16.4)
	_put("hub", "gantry", [_shot(func(S): Y.gantry(S, 11.4))], "move", 16.6, {"at": [11.4, 0.0]})
	_put("hub", "gantry_trolley", [_shot(func(S): Y.trolley(S, 11.4, 2.45), false)], "move", 16.7, {"at": [11.4, 2.45]})
	_put("hub", "gantry_hook", range(2).map(func(i): return _shot(func(S): Y.hook(S, 11.4, 2.45, 4.0, i), false)), "move", 16.65, {"at": [11.4, 2.45], "z_m": 4.0, "frames_are": ["empty", "wheel set"], "rope": "two dark lines from the hook up to z 5.6, drawn in code"})
	_put("hub", "shunter", range(4).map(func(i): return _shot(func(S): Y.shunter(S, 9.0, i / 4.0))), "move", 13.9, {"at": [9.0, Y.SIDE_Y], "range_x": [8.2, 14.6], "tile_per_frame": snappedf(PI * 0.5 * 2.0 / 28.0 / 4.0, 0.0001), "note": "frames forward for +x, backward for -x"})
	for e in [["a", 7.45], ["b", 15.45]]:
		_put("hub", "stop_" + e[0], [_shot(func(S): Y.stop(S, e[1]))], "sorted", e[1] + Y.SIDE_Y)
	_put("hub", "slabs_n", [_shot(func(S): Y.slabs(S, 15.4, 0.9, 4)), ], "sorted", 16.5)
	_put("hub", "slabs_n2", [_shot(func(S): Y.slabs(S, 15.4, 2.3, 3))], "sorted", 17.9)
	_put("hub", "slabs_s", [_shot(func(S): Y.slabs(S, 5.2, 11.5, 3))], "sorted", _band(5.2, 11.5))
	_put("hub", "saw", range(4).map(func(i): return _shot(func(S): Y.saw(S, i / 4.0))), "sorted", 19.7, {"hz": 12.0})
	_put("hub", "store", [_shot(func(S): Y.store(S))], "sorted", 27.0)
	_put("hub", "reels", [_shot(func(S): Y.reels(S))], "sorted", 27.1)
	_put("hub", "rails_w", [_shot(func(S): Y.rail_stack(S, 5.2, 8.6, 13.4, 3))], "sorted", 27.5)
	_put("hub", "rails_e", [_shot(func(S): Y.rail_stack(S, 9.4, 13.2, 13.4, 2, Color8(126, 88, 60)))], "sorted", 27.6)
	_put("hub", "rail_n", [_shot(func(S): Y.rails(S, 5.95, [[7.4, 13.8], [14.55, 15.8]]))], "sorted", 19.95)
	_put("hub", "rail_s", [_shot(func(S): Y.rails(S, 13.0, [[13.4, 13.85], [14.5, 19.6]]))], "sorted", 27.7)
	recs.hub["car_key"] = "20 + (y - 6) + x * 0.01 for a car whose middle is at x, y"
	recs.hub["blocks"] = Y.BLOCKS
	recs.hub["gantry_cycle"] = {"s": 24.0, "note": "keys [time 0..1, gantry x, trolley y, hook z m, hook frame]: a wheel set from the rack's empty place to the wagon's open end; play backwards to take one out",
		"keys": [[0.0, 13.49, 1.6, 4.9, 0], [0.1, 13.49, 1.6, 2.24, 0], [0.14, 13.49, 1.6, 2.24, 1], [0.26, 13.49, 1.6, 4.9, 1], [0.42, 11.4, 2.45, 4.9, 1], [0.56, 11.4, 2.45, 1.84, 1], [0.62, 11.4, 2.45, 1.84, 0], [0.74, 11.4, 2.45, 4.9, 0], [1.0, 13.49, 1.6, 4.9, 0]]}


# ================================================================== track tiles for the links (64 x 32 lattice, one tile each)
func _track() -> void:
	_view(128, 112, Vector2(64, 56))
	var shapes := {"x": [-1, -1], "y": [-1, -1], "c01": [0, 1], "c12": [1, 2], "c23": [2, 3], "c30": [3, 0]}
	for s: String in shapes:
		var ax := s != "y"
		var draw := func(S: Array, mode: String) -> void:
			var pt := M.part(S, -1)
			if s == "x":
				R.track(pt, Vector2(0, 0.5), Vector2(1, 0.5), mode)
			elif s == "y":
				R.track(pt, Vector2(0.5, 0), Vector2(0.5, 1), mode)
			else:
				R.track_corner(pt, Vector2.ZERO, shapes[s][0], shapes[s][1], mode)
		var fr: Array = [_shot(func(S): draw.call(S, "laid"), false, false)]
		for k in 4:
			fr.append(_shot(func(S):
				if s.length() == 1: R.lay_mark(S, Vector2.ZERO, ax, k)
				else: draw.call(S, ["prep", "bed", "bed", "laid"][k]), k != 1, false))
		fr.append(_over(_shot(func(S): draw.call(S, "laid"), false, false), _shot(func(S): R.cut_mark(S, Vector2.ZERO, ax))))
		fr.append(_shot(func(S): draw.call(S, "relaid"), false, false))
		_put("track", s, fr, "ground", 0.0, {"frames_are": ["laid", "lay_0 cut out", "lay_1 slab", "lay_2 rails in", "lay_3 welding", "cut", "relaid"]})
	recs.track["note"] = "x along +x, y along +y, cAB a quarter curve between tile sides A and B (0 +x, 1 +y, 2 -x, 3 -y)"


# ================================================================== the platform crew
func _crew() -> void:
	_view(48, 56, Vector2(24, 44))
	var kinds := {"loader": K.WORKER, "signaller": K.WORKER.merged({"suit": Color8(196, 92, 40), "plate": Color8(226, 220, 120), "helm": Color8(214, 214, 206)}, true)}
	var frames := ["idle", "act_0", "act_1", "walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5"]
	for k: String in kinds:
		var img := Image.create(48 * frames.size(), 56 * 8, false, Image.FORMAT_RGBA8)
		for r in 8:
			for i in frames.size():
				img.blit_rect(_shot(func(S): K.fig(S, kinds[k], 0.0, 0.0, r, frames[i]), false, false), Rect2i(0, 0, 48, 56), Vector2i(i * 48, r * 56))
		img.save_png(ProjectSettings.globalize_path(OUT) + "crew_%s.png" % k)
		if not recs.has("crew"):
			recs["crew"] = {"props": {}}
		recs.crew.props[k] = {"file": "rooms/crew_%s.png" % k, "w": 48, "h": 56, "pivot": [24, 44], "rows": 8, "frame_names": frames, "class": "sorted", "walk_tile_per_frame": 0.1375, "hz": {"act": 2.0, "walk": 8.0}}
	print("G13_RAIL_ROOM crew")


# ================================================================== gates in the mouths, the shaft on the floors above, the hatch on the surface (g13_rail_gates.gd)
func _gates() -> void:
	var cut := func(build: Callable, poly: PackedVector2Array) -> Image:
		var img := _blank()
		_clip(img, _shot(build, false, false), poly)
		return img
	_view(600, 460, Vector2(340, 130))
	var arch_n := PackedVector2Array(R.arch(0.12, 2.9).map(func(q): return _iso(q.x, 0.0, q.y)))
	_put("station", "gate_n", range(6).map(func(i): return cut.call(func(S): G.mouth_gate(S, "n", 0.0, 0.12, 2.9, i / 5.0), arch_n)), "ground", 0.2, {"hz": 3.0, "frames_are": "0 shut .. 5 up"})
	_put("station", "gate_s", range(6).map(func(i): return _shot(func(S): G.near_gate(S, i / 5.0), false)), "near", 15.05, {"hz": 3.0, "frames_are": "0 shut .. 5 up; cut at 1.1 m like the wall, so only 0 and 1 show the leaf"})
	_view(1190, 700, Vector2(480, 100))
	var arch_w := PackedVector2Array(R.arch(6.2, 9.0).map(func(q): return _iso(0.0, q.x, q.y)))
	_put("hub", "gate_w", range(6).map(func(i): return cut.call(func(S): G.mouth_gate(S, "w", 0.0, 6.2, 9.0, i / 5.0), arch_w)), "sorted", 9.01, {"hz": 3.0, "frames_are": "0 shut .. 5 up"})
	var hole := PackedVector2Array(G.shaft_opening().map(func(q): return _iso(0.0, q.x, q.y)))
	var inside := func(lit: bool) -> Image:
		var img := _blank()
		var bl := _blank()
		bl.fill(Color8(9, 11, 13))
		_clip(img, bl, hole)
		_clip(img, _shot(func(S): G.shaft_inside(S, lit), false, false), hole)
		return img
	_put("shaft", "inside", [inside.call(true)], "sorted", 7.0)
	_put("shaft", "inside_dark", [inside.call(false)], "sorted", 7.0)
	_put("shaft", "front", range(2).map(func(i): return _shot(func(S): G.shaft_front(S, i), false)), "sorted", 7.02, {"frames_are": ["still", "the deck moves"]})
	recs.shaft["origin"] = [0, 0]
	recs.shaft["opening"] = G.shaft_opening().map(func(q): return [q.x, q.y])
	recs.shaft["note"] = "on every floor above the station, in the hall's west wall (x 0, y 3 .. 6): inside, then the deck clipped to `opening` (y tiles, z metres at x 0), then front"
	_view(360, 300, Vector2(180, 90))
	var rim := PackedVector2Array([_iso(0, 0), _iso(3, 0), _iso(3, 3), _iso(0, 3)])
	var ground := func(i: int) -> Image:
		var img := _blank()
		_over(img, _shot(func(S): G.hatch_curb(S, i), false, false))
		var bl := _blank()
		bl.fill(Color8(9, 11, 13))
		_clip(img, bl, rim)
		_clip(img, _shot(func(S): G.hatch_hole(S), false, false), rim)
		return img
	_put("hatch", "ground", range(2).map(ground), "ground", 0.0, {"frames_are": ["beacons off", "beacons on"]})
	_put("hatch", "leaves", range(6).map(func(i): return cut.call(func(S): G.hatch_leaves(S, i / 5.0), rim)), "ground", 0.2, {"hz": 3.0, "frames_are": "0 shut .. 5 open"})
	recs.hatch["origin"] = [0, 0]
	recs.hatch["size"] = [3, 3]
	recs.hatch["note"] = "surface, beside the bunker entrance: ground, then the lift deck clipped to the 3 x 3 tile hole, then leaves"
