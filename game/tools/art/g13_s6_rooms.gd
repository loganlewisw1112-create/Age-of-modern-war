extends SceneTree
## G13 slice 6: everything dug into the rock, as game layers: the nine chambers of the finds (g13_finds), the Refinery wing (g13_refinery) and the strip
## with the Geology + materials lab (g13_geolab). Cut from the design scripts g13_finds.gd, g13_cave_life.gd, g13_refinery.gd and g13_floor_geolab.gd in the
## format of the life floors (g13_life_sprites.gd, read by presentation/view/life_view13.gd): nothing is redrawn, every layer is made of pixels of the script's render.
##   godot --headless --path . -s tools/art/g13_s6_rooms.gd -- --room=chambers|refinery|geolab [--kind=ore_body,..] [--look=running,..] [--frames=0,9] [--shots=<abs dir>]
##       --shots: writes whole pictures of the given loop frames instead of the layers (the check of a drawing before it is cut)
##   ... -- --manifest --room=...            the manifest again, no rendering of layers
##   ... -- --verify --room=... --out=<abs dir>   puts the layers back together as a view does, counts the pixels that differ from a fresh render
## Files of a look: <look>.png the floor and what stands on it at rest; <look>_a.png atlas of 16 px tiles; <look>_a.bin (ZSTD, <look>_a.len = its size) the
## quads: layer -> {frames, hz, bands: {band: [PackedInt32Array(tile, x, y, ...) per frame]}}. Band = the tile's x + y (in the room's own tiles), -1 = flat on the floor.
## Layers, in the order inside a band:
##   wallx, wally   the back walls behind y = 0 and x = 0 (a view leaves one out where a dug passage lies behind it); the ground picture is clear there
##   still          machines and rock at rest        store   refinery: 0..4 full bags        motion   the loop (running, damaged, destroyed, open caverns and hot ground)
##   crewN          the worker of post N, drawn only while that post is filled                 fish, bats   the animals of a cavern (bats only with an open mouth)
const K = preload("res://tools/art/g13_geo_kit.gd")
const F = preload("res://tools/art/g13_finds.gd")
const R = preload("res://tools/art/g13_refinery.gd")
const LAB = preload("res://tools/art/g13_floor_geolab.gd")
const CL = preload("res://tools/art/g13_cave_life.gd")
const SP = preload("res://tools/art/g13_life_sprites.gd")
const M = K.M
const P = K.P
const T := 16
const ATLAS_W := 2048
const HZ := 8.0
const EDGE := 6
const STATUS := "ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING"
const KINDS := {"ore_body": "ore", "crystal_body": "coarse", "quartz_vein": "quartz", "void": "void", "cavern": "cavern", "hot_ground": "hot", "cut_stone": "worked", "ribs": "ribs", "plates": "plates"}
const STATES := {"dug": ["work", 1], "fit1": ["work", 2], "fit2": ["work", 3], "running": ["work", 4], "shutdown": ["power", 4], "damaged": ["damaged", 4], "destroyed": ["damaged", 4], "strip_tunnel": ["work", 1]}
const CAVE_LOOKS := ["open", "harmed", "dead", "lost"]
const LOOP_CAVE := 36
const LOOP_LAB := 108          # 18 s at 6 a second, the design's own loop

var _dir := ""
var _tiles: Array = []
var _seen := {}
var _base := {}
var _room := ""
var _sc: Dictionary
var _rect: Rect2i              # the picture in the scene's pixels round tile (0, 0)
var _opaque := false


func _init() -> void:
	var o := {"room": "", "kind": "", "look": "", "frames": "0", "shots": "", "out": ""}
	var flags := {}
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=")
		if kv.size() > 1:
			o[kv[0]] = kv[1]
		else:
			flags[kv[0]] = true
	K._load_art()
	K.INGAME = true
	for rm in String(o.room).split(","):
		var kinds: Array = Array(String(o.kind).split(",", false)) if rm == "chambers" else [""]
		for kind in (KINDS.keys() if rm == "chambers" and kinds.is_empty() else kinds):
			_open(rm, kind)
			for look in (looks_of(rm, kind) if o.look == "" else Array(String(o.look).split(","))):
				if not looks_of(rm, kind).has(look) or flags.has("manifest"):
					continue
				if o.shots != "":
					_shots(kind, look, Array(String(o.frames).split(",")), o.shots)
				elif flags.has("verify"):
					_verify(kind, look, o.out)
				else:
					_export(kind, look)
		if o.shots == "" and not flags.has("verify"):
			_manifest(rm)
	quit()


static func looks_of(room: String, kind: String) -> Array:
	if room != "chambers":
		return ["dug", "fit1", "fit2", "running", "shutdown", "damaged", "destroyed"] + (["strip_tunnel"] if room == "geolab" else [])
	if kind == "cavern":
		return CAVE_LOOKS
	return ["fresh", "open", "lost"] if kind in ["void", "hot_ground"] else ["fresh", "open", "worked", "lost"]


static func frames_of(room: String, kind: String, look: String) -> int:
	match room:
		"refinery":
			return R.LOOP if look in ["running", "damaged", "destroyed"] else 1
		"geolab":
			return LOOP_LAB if look == "running" else (24 if look in ["damaged", "destroyed"] else 1)
	if kind == "cavern":
		return LOOP_CAVE if look in ["open", "harmed"] else 1
	return LOOP_CAVE if kind == "hot_ground" and look != "lost" else 1


static func size_of(room: String, kind: String) -> Vector2i:
	return Vector2i(10, 7) if kind == "cavern" else Vector2i(7, 5)


## The room's scene, its picture box and folder.
func _open(room: String, kind: String) -> void:
	_room = room
	_base = {}
	_opaque = room == "geolab"
	match room:
		"refinery":
			_sc = R.room()
			_dir = "g13_refinery"
		"geolab":
			_sc = LAB.scene()
			_dir = "g13_geolab"
		_:
			_sc = F.chamber(KINDS[kind])
			_dir = "g13_finds"
	_dir = ProjectSettings.globalize_path("res://assets/art/%s/" % _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	var s := size_of(room, kind)
	_rect = Rect2i(-s.y * 32 - 16, -128, (s.x + s.y) * 32 + 32, 128 + (s.x + s.y) * 16 + 16)
	if _opaque:
		_rect = Rect2i(-540, -200, 1328, 736)      # the strip as far as the lab's bay, the corridor's end and the staked-out bays beside it


# ---------------------------------------------------------------- rendering
## One picture: {px, band, size, people}. crew = the posts with a worker ([] = nobody).
func _shot(kind: String, look: String, ph: float, crew: Array, store := 0.0, animals := [false, false]) -> Dictionary:
	var st: Array = STATES.get(look, ["work", 4])
	K.LSTATE = st[0]
	K.BSTAGE = st[1]
	K.WRECK = look == "destroyed"
	K.PH = ph
	K.WPH = ph
	K.CREW = range(9).map(func(i): return crew.has(i))
	K.STORE = store
	K.SIGNS = []
	K.BRIGHT = []
	K.CLIPS = []
	K._labels = []
	F.LOOK = "fresh" if _room != "chambers" or look in ["harmed", "dead"] else look
	CL.HARM = {"harmed": 1, "dead": 2, "lost": 2}.get(look, 0)
	CL.OPEN = true
	CL.SHOW = animals
	var g := _rect.grow(EDGE)
	K.ORG = -Vector2(g.position)
	K.CW = g.size.x
	K.CH = g.size.y
	K._T = M.pose(K.ORG, 0.0)
	if not _base.has(look):
		_base[look] = _ground(look, g.size)
	var b: Dictionary = _base[look]
	var img: Image = (b.img as Image).duplicate()
	K.PLOG = []
	K.PLOG_ON = true
	var S: Array = []
	if look != "strip_tunnel":
		(_sc.hall as Callable).call(S)
	else:
		_tunnel(S)
	K.PLOG_ON = false
	K._prune(S, Rect2(-40, -40, g.size.x + 80, g.size.y + 140))
	var people: Array = []
	for q in K.PLOG:
		people.append(K.iso(float(q[1]), float(q[2])) - Vector2(EDGE, EDGE + 9))
	var band := _draw(img, S, b.band)
	var alpha := _alpha(img)
	if K.WRECK:
		K._dim(img, Color(0.03, 0.02, 0.02, 0.36))
	else:
		K.light(img, _sc, st[0], st[1])
	if _sc.has("sign") and int(st[1]) >= 4 and st[0] != "work" and not K.WRECK:      # the lit board stands in the dimmed room, as in the design's own shoot()
		var Sg: Array = []
		var t0: Dictionary = K._T
		K._T = M.sub(t0, K.w(Vector3(_sc.sign.x - 1.0, _sc.sign.y - 1.0, 0.0)), 0.0)
		K.state_sign(Sg)
		K._T = t0
		var none := PackedInt32Array()
		none.resize(band.size())
		none.fill(-1)
		var b2 := _draw(img, Sg, none)
		for i in band.size():
			band[i] = maxi(band[i], b2[i])
		var a2 := _alpha(img)
		for i in alpha.size():
			alpha[i] = maxi(alpha[i], a2[i] if band[i] >= 0 else 0)
	return _cut(img, alpha, band, g.size, people)


## The floor (and concrete walls) alone: {img, band}. Rooms that lie in the bunker's own floor view are clear outside their tiles; the strip has a picture of its own.
func _ground(look: String, size: Vector2i) -> Dictionary:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var band := PackedInt32Array()
	band.resize(size.x * size.y)
	band.fill(-1)
	if _opaque:
		img.fill(K.BG)
		(_sc.ground as Callable).call(img)
		if look == "strip_tunnel":
			_solid(img)
	elif _room == "refinery":
		K.floor_tiles(img, 0, 7, 0, 5)
		if K.BSTAGE > 1:
			for c in [["wall_corner", 0, 0]] + range(7).map(func(x): return ["wall_x_" + K._wall_deco(x), x, 0]) + range(5).map(func(y): return ["wall_y_" + K._wall_deco(y + 3), 0, y]):
				var one := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
				K._sprite(one, c[0], Vector2(c[1], c[2]))
				var u := one.get_used_rect()
				for y in range(u.position.y, u.end.y):
					for x in range(u.position.x, u.end.x):
						if one.get_pixel(x, y).a > 0.0:
							band[y * size.x + x] = int(c[1]) + int(c[2])
				K._blit(img, one, Vector2.ZERO)
	if K.BSTAGE >= 4:
		K._paint(img, _sc.get("paint", []))
	return {"img": img, "band": band}


## The strip before a lab is bought: the bay is still solid rock with its survey lines, the tunnel ends at a shut face.
func _solid(img: Image) -> void:
	for y in range(LAB.BY, LAB.BY + LAB.BD):
		for x in range(LAB.BX, LAB.BX + LAB.BW):
			K.rock_tile(img, x, y, 0.0, 0.5)
	for x in range(3, 8):
		for y in [7, 8]:
			if y == 8 or x >= 4:
				K.rock_tile(img, x, y, 0.0, 0.5)
	K.floor_tiles(img, 0, 3, 7.5, 8.5)
	var ghost := Color(0.86, 0.68, 0.24, 0.32)
	K._paint(img, K.rect_segs(1, 2, 11, 7, ghost, 0.4) + K.rect_segs(3, 7.5, 12, 8.5, ghost, 0.4))


func _tunnel(S: Array) -> void:
	var pt := M.part(S, 0)
	var con := Color8(136, 138, 130)
	for r in [[0.0, 3.0, 7.44, 7.5], [0.0, 3.0, 8.5, 8.56]]:
		K.bx(pt, r[0], r[1], r[2], r[3], 0.0, 1.1, con)
	K.bx(pt, 3.0, 3.06, 7.5, 8.5, 0.0, 2.6, con.darkened(0.15))
	LAB._portal(S, "x", 0.55, 7.5, 8.5, 0.0)


## The parts of S over img; returns the band of every pixel (under = the bands below).
func _draw(img: Image, S: Array, under: PackedInt32Array) -> PackedInt32Array:
	var cv = P.Canvas.new(K.CW, K.CH)
	M.shadow(cv, S, K.ORG)
	var zb: PackedFloat32Array = SP._render_z(cv, S, K.ORG, 3)
	var w: int = K.CW
	var out := PackedInt32Array()
	out.resize(w * int(K.CH))
	out.fill(-1)
	for y in int(K.CH):
		var dy := float(y) + 0.5 - K.ORG.y
		for i in range(y * w, (y + 1) * w):
			if zb[i] > -1.0e8:
				out[i] = clampi(int((zb[i] + 0.05102 * dy) / 3.2659), 0, 40)
	SP._selout(cv, out)
	for i in out.size():
		if out[i] < 0:
			out[i] = under[i]
	K._blit(img, cv.img, Vector2.ZERO)
	return out


static func _alpha(img: Image) -> PackedByteArray:
	var d := img.get_data()
	var out := PackedByteArray()
	out.resize(d.size() / 4)
	for i in out.size():
		out[i] = d[i * 4 + 3]
	return out


func _cut(img: Image, alpha: PackedByteArray, band: PackedInt32Array, size: Vector2i, people: Array) -> Dictionary:
	var d := img.get_data()
	if not _opaque:
		for i in alpha.size():
			d[i * 4 + 3] = alpha[i]
			if alpha[i] == 0:
				d[i * 4] = 0
				d[i * 4 + 1] = 0
				d[i * 4 + 2] = 0
	var cut := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, d).get_region(Rect2i(Vector2i(EDGE, EDGE), _rect.size))
	var bo := PackedInt32Array()
	for y in _rect.size.y:
		var i := (y + EDGE) * size.x + EDGE
		bo.append_array(band.slice(i, i + _rect.size.x))
	return {"px": cut.get_data().to_int32_array(), "band": bo, "size": _rect.size, "people": people}


static func _image(px: PackedInt32Array, size: Vector2i) -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, px.to_byte_array())


func _stem(kind: String, look: String) -> String:
	return "chamber_%s_%s" % [kind, look] if _room == "chambers" else look


func _shots(kind: String, look: String, frames: Array, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var n := frames_of(_room, kind, look)
	for f in frames:
		var s := _shot(kind, look, fposmod(float(f) / n, 1.0), range(6), 1.0, [true, true])
		var img := Image.create(s.size.x, s.size.y, false, Image.FORMAT_RGBA8)
		img.fill(Color8(11, 15, 18))
		img.blend_rect(_image(s.px, s.size), Rect2i(Vector2i.ZERO, s.size), Vector2i.ZERO)
		img.save_png("%s/%s_%s_%03d.png" % [dir, _room, _stem(kind, look), int(f)])


# ---------------------------------------------------------------- layers
func _tile_id(t: PackedInt32Array) -> int:
	var b := t.to_byte_array()
	var key := hash(b)
	for i in _seen.get(key, []):
		if _tiles[i] == b:
			return i
	if not _seen.has(key):
		_seen[key] = []
	_seen[key].append(_tiles.size())
	_tiles.append(b)
	return _tiles.size() - 1


## Frame f of a layer gets the pixels idx of the shot (band -2 in `flat` = keep the shot's band).
func _put(layer: Dictionary, f: int, idx: PackedInt32Array, px: PackedInt32Array, band: PackedInt32Array, under: PackedInt32Array) -> void:
	var w := _rect.size.x
	var cells := {}
	for i in idx:
		var bd := band[i]
		if not under.is_empty():
			bd = maxi(bd, under[i])
		var x := i % w
		var y := i / w
		var key := Vector3i(x / T, y / T, bd)
		if not cells.has(key):
			var nw := PackedInt32Array()
			nw.resize(T * T)
			cells[key] = nw
		cells[key][(y % T) * T + x % T] = px[i]
	for key in cells:
		var per: Array = layer.bands.get(key.z, [])
		if per.is_empty():
			for k in int(layer.frames):
				per.append(PackedInt32Array())
			layer.bands[key.z] = per
		var q: PackedInt32Array = per[f]
		q.append_array(PackedInt32Array([_tile_id(cells[key]), key.x, key.y]))
		per[f] = q


static func _diff(a: PackedInt32Array, b: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	if a == b:
		return out
	for i in a.size():
		if a[i] != b[i]:
			out.append(i)
	return out


func _export(kind: String, look: String) -> void:
	var t0 := Time.get_ticks_msec()
	_tiles = []
	_seen = {}
	var n := frames_of(_room, kind, look)
	var hz := 6.0 if _room == "geolab" else HZ
	var none := PackedInt32Array()
	var rest := _shot(kind, look, 0.0, [])
	var rpx: PackedInt32Array = rest.px
	var rband: PackedInt32Array = rest.band
	var layers := {}
	var shots: Array = []
	if n > 1:
		for f in n:
			var s: Dictionary = rest if f == 0 else _shot(kind, look, float(f) / n, [])
			shots.append({"idx": none, "s": s} if not _opaque else {"idx": _diff(rpx, s.px), "s": s})
			if _opaque:      # the strip's picture is opaque: what differs is all a frame needs
				var e: Dictionary = shots[f]
				var px := PackedInt32Array()
				var bd := PackedInt32Array()
				for i in e.idx:
					px.append(s.px[i])
					bd.append(s.band[i])
				e.s = {"px": px, "band": bd}
		if not _opaque:      # a moving pixel over nothing cannot be painted over: it leaves the rest picture and every frame brings its own
			var free := {}
			for e in shots:
				for i in _diff(rpx, e.s.px):
					if ((rpx[i] >> 24) & 255) < 255 or ((e.s.px[i] >> 24) & 255) < 255:
						free[i] = true
			for i in free:
				rpx[i] = 0
	# the ground, the walls and what stands still
	var wall := PackedByteArray()
	wall.resize(rpx.size())
	if not _opaque:
		wall = _walls(kind, look, rest)
	var w := _rect.size.x
	var ox := -_rect.position.x
	var ground := rpx.duplicate()
	var li := {"still": PackedInt32Array(), "wallx": PackedInt32Array(), "wally": PackedInt32Array()}
	for i in rpx.size():
		if rband[i] < 0 or rpx[i] == 0:
			continue
		if wall[i] == 1:
			li["wallx" if i % w >= ox else "wally"].append(i)
			ground[i] = 0
		else:
			li.still.append(i)
			if ((rpx[i] >> 24) & 255) < 255:
				ground[i] = 0
	_image(ground, _rect.size).save_png(_dir + _stem(kind, look) + ".png")
	for name in ["wallx", "wally", "still"]:
		layers[name] = SP._layer(1)
		_put(layers[name], 0, li[name], rpx, rband, none)
	if n > 1:
		layers["motion"] = SP._layer(n, hz)
		for f in n:
			var e: Dictionary = shots[f]
			if _opaque:
				_put_list(layers.motion, f, e.idx, e.s.px, e.s.band, rband)
			else:
				_put(layers.motion, f, _some(_diff(rpx, e.s.px), e.s.px), e.s.px, e.s.band, rband)
	print("S6ROOMS %s %s %s rest+motion: %d tiles, %d s" % [_room, kind, look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	if _room == "refinery" and int(STATES[look][1]) == 4 and look != "destroyed":
		layers["store"] = SP._layer(5)
		for k in range(1, 5):
			var s := _shot(kind, look, 0.0, [], k * 0.25)
			_put(layers.store, k, _diff(rest.px if n == 1 else (_shot(kind, look, 0.0, [])).px, s.px), s.px, s.band, rband)
	if look == "running":
		_crew(layers, kind, look, n, shots, rpx, rband, hz)
	if kind == "cavern" and n > 1:
		for a in 2:
			var name: String = ["fish", "bats"][a]
			layers[name] = SP._layer(n, hz)
			for f in n:
				var s := _shot(kind, look, float(f) / n, [], 0.0, [a == 0, a == 1])
				_put(layers[name], f, _some(_diff((shots[f].s as Dictionary).px, s.px), s.px), s.px, s.band, none)
	_save(_stem(kind, look), layers)
	print("S6ROOMS %s %s %s done: %d tiles, %d s, still %d px" % [_room, kind, look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000, li.still.size()])


static func _some(idx: PackedInt32Array, px: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in idx:
		if px[i] != 0:
			out.append(i)
	return out


## _put for a frame that holds only its own pixels.
func _put_list(layer: Dictionary, f: int, idx: PackedInt32Array, px: PackedInt32Array, band: PackedInt32Array, under: PackedInt32Array) -> void:
	var fp := PackedInt32Array()
	fp.resize(_rect.size.x * _rect.size.y)
	var fb := fp.duplicate()
	for k in idx.size():
		fp[idx[k]] = px[k]
		fb[idx[k]] = band[k]
	_put(layer, f, idx, fp, fb, under)


## The workers: every frame once with all of them; a changed pixel belongs to the worker who stands nearest.
func _crew(layers: Dictionary, kind: String, look: String, n: int, shots: Array, rpx: PackedInt32Array, rband: PackedInt32Array, hz: float) -> void:
	var posts := posts_of(_room)
	for j in posts:
		layers["crew%d" % j] = SP._layer(n, hz)
	var w := _rect.size.x
	for f in n:
		var s := _shot(kind, look, float(f) / n, range(posts))
		if (s.people as Array).size() != posts:
			push_error("%s frame %d: %d people drawn, %d posts" % [_room, f, (s.people as Array).size(), posts])
			return
		var base := rpx
		if _opaque:
			base = rpx.duplicate()
			var e: Dictionary = shots[f]
			for k in e.idx.size():
				base[e.idx[k]] = e.s.px[k]
		else:
			base = shots[f].s.px
		var of: Array = range(posts).map(func(_j): return PackedInt32Array())
		for i in _diff(base, s.px):
			var at := Vector2(i % w, i / w)
			var best := 0
			for j in range(1, posts):
				if at.distance_squared_to(s.people[j]) < at.distance_squared_to(s.people[best]):
					best = j
			var l: PackedInt32Array = of[best]
			l.append(i)
			of[best] = l
		for j in posts:
			_put(layers["crew%d" % j], f, _some(of[j], s.px), s.px, s.band, rband)


static func posts_of(room: String) -> int:
	return {"refinery": 3, "geolab": 6}.get(room, 0)


## 1 for every pixel of the rest picture that shows nothing but a back wall.
func _walls(kind: String, look: String, rest: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(rest.px.size())
	var keep: Callable = _sc.hall
	var plain := _room == "refinery" and int(STATES[look][1]) > 1
	_sc.hall = func(S: Array) -> void:
		var pt := M.part(S, 0)
		if plain:
			return
		if _room == "refinery":
			K.ST.rock_wall(pt, "y", 0.0, 0.0, 7.0, 0.0, 7.4, 71, K.ST.ROCKS)
			K.ST.rock_wall(pt, "x", 0.0, 0.0, 5.0, 0.0, 7.4, 72, K.ST.ROCKS)
			K.rock_corner(pt, K.ST.ROCKS, 7.4, 71, 72)
		else:
			F.walls_ch(pt)
			if F.KIND != "ribs":
				F.trace(S, 0.3, F.RW - 0.6)
	var a := _shot(kind, look, 0.0, [])
	_sc.hall = keep
	for i in out.size():
		if a.band[i] >= 0 and rest.band[i] == a.band[i] and a.px[i] == rest.px[i]:
			out[i] = 1
	return out


func _save(stem: String, layers: Dictionary) -> void:
	var cols := ATLAS_W / T
	var img := Image.create(ATLAS_W, maxi(1, (_tiles.size() + cols - 1) / cols) * T, false, Image.FORMAT_RGBA8)
	for i in _tiles.size():
		img.blit_rect(Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, _tiles[i]), Rect2i(0, 0, T, T), Vector2i(i % cols, i / cols) * T)
	img.save_png(_dir + stem + "_a.png")
	var fa := FileAccess.open(_dir + stem + "_a.bin", FileAccess.WRITE)
	fa.store_buffer(var_to_bytes(layers).compress(FileAccess.COMPRESSION_ZSTD))
	fa.close()
	var raw := FileAccess.open(_dir + stem + "_a.len", FileAccess.WRITE)
	raw.store_string(str(var_to_bytes(layers).size()))
	raw.close()


# ---------------------------------------------------------------- manifest
## The tiles a machine or rock fills between knee and head height (a tenth of the tile or more), as for the clinic.
func _blocked(kind: String, look: String) -> Array:
	K.REC = []
	K.REC_ON = true
	_shot(kind, look, 0.0, [])
	K.REC_ON = false
	var n := {}
	for b in K.REC:
		if String(b[6]).ends_with("person") or b[4] > 1.7 or b[5] < 0.4:
			continue
		for y in range(int(ceilf(b[2] * 8.0 - 0.5)), int(ceilf(b[3] * 8.0 - 0.5))):
			for x in range(int(ceilf(b[0] * 8.0 - 0.5)), int(ceilf(b[1] * 8.0 - 0.5))):
				n[Vector2i(x, y)] = true
	var per := {}
	for c in n:
		var t := Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
		per[t] = int(per.get(t, 0)) + 1
	var s := size_of(_room, kind)
	var out: Array = []
	for y in s.y:
		for x in s.x:
			if int(per.get(Vector2i(x, y), 0)) >= 6:
				out.append([x, y])
	return out


func _look_rows(kind: String) -> Dictionary:
	var out := {}
	for look in looks_of(_room, kind):
		var st := _stem(kind, look)
		if FileAccess.file_exists(_dir + st + "_a.bin"):
			out[look] = {"ground": st + ".png", "atlas": st + "_a.png", "quads": st + "_a.bin", "bytes": int(FileAccess.get_file_as_string(_dir + st + "_a.len")),
				"frames": frames_of(_room, kind, look), "hz": 6 if _room == "geolab" else int(HZ)}
	return out


func _manifest(room: String) -> void:
	var path := _dir + "manifest.json"
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	man.merge({"tile": T, "version": 1, "approved": false, "ad_pass": false, "status": STATUS, "source": "tools/art/g13_s6_rooms.gd",
		"read": "life format (presentation/view/life_view13.gd): ground picture, atlas of 16 px tiles, quads per layer and band; bands are the room's own x + y; origin = the pixel of tile (0, 0) in the picture"}, true)
	if room == "chambers":
		if not man.has("chambers"):
			man["chambers"] = {}
		for kind in KINDS:
			_open(room, kind)
			var big: bool = kind == "cavern"
			man.chambers[kind] = {"size": [_rect.size.x, _rect.size.y], "origin": [-_rect.position.x, -_rect.position.y], "tiles": [10, 7] if big else [7, 5],
				"dig": [0, 1, 10, 6] if big else [0, 0, 7, 5],       # the tiles the crew digs, in the picture's tiles: the cavern's seventh row is painted on the north side
				"door": [4, 7, 3] if big else [2, 5, 3],               # the hall door: first tile, the line it lies on, tiles
				"use": {"fresh": "open", "open": "open", "worked": "open", "harmed": "harmed", "dead": "dead", "lost": "lost"} if big else {"fresh": "fresh", "open": "open", "worked": "worked" if looks_of(room, kind).has("worked") else "open", "lost": "lost"},      # the look for every state of the rules
				"work_point": [3.5, 3.4], "blocked": _blocked(kind, looks_of(room, kind)[0]), "looks": _look_rows(kind)}
	else:
		man["type"] = room
		man["size"] = [_rect.size.x, _rect.size.y]
		man["origin"] = [-_rect.position.x, -_rect.position.y]
		man["posts"] = posts_of(room)
		man["looks"] = _look_rows("")
		man["idle"] = "the running look without its motion and crew layers"
		if room == "refinery":
			man["tiles"] = [7, 5]
			man["blocked"] = _blocked("", "running")
			man["doors"] = {"n": [3, 4], "w": [6, 2]}      # the foot door's tile for a wing behind the hall's north wall (door to the south) or west wall (door to the east)
		else:
			man["hall_tile"] = [20, 0]                         # tile (0, 0) of the strip in the main lab's hall
			man["bays"] = [[21, 2, 10, 5], [32, 2, 10, 5], [21, 9, 10, 5], [32, 9, 10, 5]]
			man["drawn_bay"] = 0
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "\t"))
	fa.close()
	print("S6ROOMS manifest %s" % path)


# ---------------------------------------------------------------- verify
func _verify(kind: String, look: String, out: String) -> void:
	var st := _stem(kind, look)
	var layers: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(_dir + st + "_a.bin").decompress(int(FileAccess.get_file_as_string(_dir + st + "_a.len")), FileAccess.COMPRESSION_ZSTD))
	var atlas := Image.load_from_file(_dir + st + "_a.png")
	atlas.convert(Image.FORMAT_RGBA8)
	var n := frames_of(_room, kind, look)
	for f in ([0, n / 3, n / 2 + 1] if n > 1 else [0]):
		var img := Image.load_from_file(_dir + st + ".png")
		img.convert(Image.FORMAT_RGBA8)
		for b in range(-1, 41):
			for name in ["wallx", "wally", "still", "store", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "fish", "bats"]:
				if not layers.has(name) or not (layers[name].bands as Dictionary).has(b):
					continue
				var q: PackedInt32Array = layers[name].bands[b][4 if name == "store" else f % int(layers[name].frames)]
				for i in range(0, q.size(), 3):
					img.blend_rect(atlas, Rect2i(Vector2i(q[i] % (ATLAS_W / T), q[i] / (ATLAS_W / T)) * T, Vector2i(T, T)), Vector2i(q[i + 1], q[i + 2]) * T)
		var want := _shot(kind, look, float(f) / n, range(6), 1.0, [true, true])
		var got := img.get_data().to_int32_array()
		var bad := 0
		for i in got.size():
			if absi((got[i] >> 24 & 255) - (want.px[i] >> 24 & 255)) > 8 or ((got[i] ^ want.px[i]) & 0xf0f0f0) != 0 and (want.px[i] >> 24 & 255) > 8:
				bad += 1
		print("S6ROOMS verify %s %s frame %d: %d of %d pixels differ" % [_room, st, f, bad, got.size()])
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			img.save_png(out.path_join("%s_%s_%03d.png" % [_room, st, f]))
