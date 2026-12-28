extends SceneTree
## G13 slice 6: everything dug into the rock, as game layers: the nine chambers of the finds (g13_finds), the Refinery wing (g13_refinery) and the strip
## with the Geology + materials lab (g13_geolab: the strip's rock, the corridor and each of the four bays for itself). Cut from the design scripts g13_finds.gd, g13_cave_life.gd, g13_refinery.gd and g13_floor_geolab.gd in the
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
const STATES := {"dug": ["work", 1], "fit1": ["work", 2], "fit2": ["work", 3], "running": ["work", 4], "shutdown": ["power", 4], "damaged": ["damaged", 4], "destroyed": ["damaged", 4], "rock": ["work", 1]}
const GRAIN_INV := 2996467841      # 1442695041 * this = 1 (modulo 2^32)
const BAY_LOOKS := ["rock", "dug", "fit1", "fit2", "running", "shutdown", "damaged", "destroyed"]
const CART_CELL := Vector2i(40, 40)
const CART_AT := Vector2i(20, 28)
const CORRIDORS := {"stub": [3.0, 0.0], "short_open": [8.0, 1.0], "short_shut": [8.0, 0.0], "short_dark": [8.0, 0.0], "long_open": [19.0, 1.0], "long_shut": [19.0, 0.0], "long_dark": [19.0, 0.0]}      # end, tunnel door
const STRIP_DRAW := "strip, then the corridor's ground, then the ground of every bay 0..3 that is built. Then for every band: the corridor, then bay 0, 1, 2, 3 (bands are the strip's own x + y, so the pictures interleave). A bay that is not built is drawn with its look rock (it closes the door's place in the corridor wall), but only if its door lies on the corridor shown: bays 1 and 3 need the long one. No bay built: corridor stub alone. short = only bays 0 and 2 in use, long = 1 or 3 too. dark = the main lab has no power. Bay k shows picture (f + phase) % 108 of its running look and of its carts, so that the carts of two bays never meet. Carts: carts.json bays[k][picture] = [cell, x, y, band, ...] far to near, x and y the pixel of the cart's ground point round the strip's tile (0, 0); each is drawn from carts.png after everything of its band (of all bays), bay 0 to 3, only while the bay runs. The four bays share one atlas for each look."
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
var _carts := true
var _left := {}                # pixels of a bay's picture that the corridor's picture shows
var _slim := false             # a long loop: only what differs from the rest picture is kept of each frame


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
		if rm == "geolab" and o.shots == "" and not flags.has("verify"):
			if not flags.has("manifest"):
				_geolab(o)
			_strip_manifest()
			continue
		var kinds: Array = Array(String(o.kind).split(",", false)) if rm != "refinery" else [""]
		if kinds.is_empty():
			kinds = KINDS.keys() if rm == "chambers" else ["strip", "corridor", "0", "1", "2", "3"]
		for kind in kinds:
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
	if room == "geolab":
		return ["strip"] if kind == "strip" else (CORRIDORS.keys() if kind == "corridor" else BAY_LOOKS)
	if room != "chambers":
		return ["dug", "fit1", "fit2", "running", "shutdown", "damaged", "destroyed"]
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
	match room:
		"refinery":
			_sc = R.room()
			_dir = "g13_refinery"
		"geolab":
			_sc = LAB.strip_scene() if kind == "strip" else (LAB.corridor_scene() if kind == "corridor" else LAB.bay_scene(int(kind)))
			_dir = "g13_geolab"
		_:
			_sc = F.chamber(KINDS[kind])
			_dir = "g13_finds"
	_dir = ProjectSettings.globalize_path("res://assets/art/%s/" % _dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	var s := size_of(room, kind)
	_rect = Rect2i(-s.y * 32 - 16, -128, (s.x + s.y) * 32 + 32, 128 + (s.x + s.y) * 16 + 16)
	if room == "geolab":
		_rect = LAB.box(kind)


# ---------------------------------------------------------------- rendering
## One picture: {px, band, size, people}. crew = the posts with a worker ([] = nobody).
func _shot(kind: String, look: String, ph: float, crew: Array, store := 0.0, animals := [false, false]) -> Dictionary:
	var s := _shot_plain(kind, look, ph, crew, store, animals)
	if _room == "geolab" and kind.is_valid_int() and LAB.PART == "all":
		_solid(kind, look, s.px)
	return s


## Bays: a half clear pixel (a shadow, an edge) over one of the corridor's own would show both. It is painted on the strip's rock, which always lies under it.
func _solid(kind: String, look: String, px: PackedInt32Array) -> void:
	if not _base.has("strip"):
		var g := Image.load_from_file(_dir + "strip.png")
		g.convert(Image.FORMAT_RGBA8)
		_base["strip"] = g.get_region(Rect2i(_rect.position - LAB.box("strip").position, _rect.size)).get_data().to_int32_array()
	if not _base.has("corridor " + look):
		LAB.PART = "corridor"
		_base["corridor " + look] = _shot_plain(kind, look, 0.0, [], 0.0, [false, false]).px
		LAB.PART = "all"
	var way: PackedInt32Array = _base["corridor " + look]
	var rock: PackedInt32Array = _base["strip"]
	for i in px.size():
		var a := (px[i] >> 24) & 255
		if a > 0 and a < 255 and way[i] != 0 and ((rock[i] >> 24) & 255) == 255:
			var out := 255 << 24
			for c in [0, 8, 16]:
				out |= roundi((((px[i] >> c) & 255) * a + ((rock[i] >> c) & 255) * (255 - a)) / 255.0) << c
			px[i] = out if out < 0x80000000 else out - 0x100000000


func _shot_plain(kind: String, look: String, ph: float, crew: Array, store: float, animals: Array) -> Dictionary:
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
	if _room == "geolab":
		LAB.ROCK = look == "rock"
		LAB.CARTS = _carts
		if CORRIDORS.has(look):
			LAB.LONG = CORRIDORS[look][0]
			LAB.DOOR = CORRIDORS[look][1]
			K.LSTATE = "power" if look.ends_with("dark") else "work"
			st = [K.LSTATE, 4]
			K.BSTAGE = 4
		elif look != "strip":
			LAB.DOOR = 1.0 if K.LSTATE == "work" or K.WRECK else 0.0
	var g := _rect.grow(EDGE)
	K.ORG = -Vector2(g.position)
	K.CW = g.size.x
	K.CH = g.size.y
	K._T = M.pose(K.ORG, 0.0)
	var bk := look + "/" + LAB.PART
	if not _base.has(bk):
		_base[bk] = _ground(look, g.size)
	var b: Dictionary = _base[bk]
	var img: Image = (b.img as Image).duplicate()
	K.PLOG = []
	K.PLOG_ON = true
	var S: Array = []
	(_sc.hall as Callable).call(S)
	K.PLOG_ON = false
	K._prune(S, Rect2(-40, -40, g.size.x + 80, g.size.y + 140))
	var people: Array = []
	for q in K.PLOG:
		people.append(K.iso(float(q[1]), float(q[2])) - Vector2(EDGE, EDGE + 9))
	var band := _draw(img, S, b.band)
	var alpha := _alpha(img)
	var over := _rock_over(img, band, g.size) if _room == "geolab" and LAB.PART == "all" and not LAB.ROCK and kind.is_valid_int() and (K.WRECK or st[0] != "work") else {}
	if K.WRECK:
		K._dim(img, Color(0.03, 0.02, 0.02, 0.36))
	else:
		K.light(img, _sc, st[0], st[1])
	for p in over:
		img.set_pixelv(p, over[p])
	if _sc.has("sign") and int(st[1]) >= 4 and st[0] != "work" and not K.WRECK and LAB.PART == "all":      # the lit board stands in the dimmed room, as in the design's own shoot()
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


## The floor (and concrete walls) alone: {img, band}. Rooms that lie in the bunker's own floor view are clear outside their tiles.
func _ground(look: String, size: Vector2i) -> Dictionary:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var band := PackedInt32Array()
	band.resize(size.x * size.y)
	band.fill(-1)
	if _room == "geolab":
		(_sc.ground as Callable).call(img)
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
	if K.BSTAGE >= 4 and LAB.PART == "all" and not LAB.ROCK:
		K._paint(img, _sc.get("paint", []))
	return {"img": img, "band": band}


## The pixels that still show the rock over a bay's walls, with their colour before the room is lit.
func _rock_over(img: Image, band: PackedInt32Array, size: Vector2i) -> Dictionary:
	var r := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	LAB._bay_rock(r)
	var out := {}
	var a := r.get_data().to_int32_array()
	var b := img.get_data().to_int32_array()
	for i in a.size():
		if a[i] != 0 and a[i] == b[i] and band[i] < 0:
			out[Vector2i(i % size.x, i / size.x)] = img.get_pixel(i % size.x, i / size.x)
	return out


## The parts of S over img; returns the band of every pixel (under = the bands below).
func _draw(img: Image, S: Array, under: PackedInt32Array) -> PackedInt32Array:
	var cv = P.Canvas.new(K.CW, K.CH)
	M.shadow(cv, S, K.ORG)
	var zb: PackedFloat32Array = SP._render_z(cv, S, K.ORG, _grain())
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


## The seed of the fine grain on every surface (pix.gd hn(): x * A + y * B + seed * C, modulo 2^32). Each of the four bays gets the seed that lays the first bay's
## grain over it, so the same machine is the same picture in every bay and they share their tiles.
func _grain() -> int:
	if _room != "geolab" or LAB.SLOT < 1:
		return 3
	var d := Vector2i(K.iso(LAB.BX, LAB.BY) - K.iso(LAB.AT[0][0], LAB.AT[0][1]))
	var off := (d.x * 374761393 + d.y * 668265263) & 0xFFFFFFFF
	return (3 - off * GRAIN_INV) & 0xFFFFFFFF


static func _alpha(img: Image) -> PackedByteArray:
	var d := img.get_data()
	var out := PackedByteArray()
	out.resize(d.size() / 4)
	for i in out.size():
		out[i] = d[i * 4 + 3]
	return out


func _cut(img: Image, alpha: PackedByteArray, band: PackedInt32Array, size: Vector2i, people: Array) -> Dictionary:
	var d := img.get_data()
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
	if _room == "geolab":
		return look if kind == "strip" else ("corridor_" + look if kind == "corridor" else "bay%s_%s" % [kind, look])
	return "chamber_%s_%s" % [kind, look] if _room == "chambers" else look


func _atlas_of(kind: String, look: String) -> String:
	if _room == "geolab":
		return "corridor_a.png" if kind == "corridor" else "bay_%s_a.png" % look
	return _stem(kind, look) + "_a.png"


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
	_tiles = []
	_seen = {}
	var layers := _layers_of(kind, look)
	_save_atlas(_stem(kind, look) + "_a.png")
	_save_quads(_stem(kind, look), layers)


## Writes the look's ground picture, puts its tiles into the atlas and returns its layers.
func _layers_of(kind: String, look: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var n := frames_of(_room, kind, look)
	var hz := 6.0 if _room == "geolab" else HZ
	var none := PackedInt32Array()
	_slim = _room == "geolab" and n > 1
	_carts = false      # the lab's carts are pictures of their own (_carts_out)
	var rest := _shot(kind, look, 0.0, [])
	var rpx: PackedInt32Array = rest.px
	var rband: PackedInt32Array = rest.band
	var whole := rpx.duplicate()
	var layers := {}
	var shots: Array = []
	if n > 1:
		for f in n:
			var s: Dictionary = rest if f == 0 and not _slim else _shot(kind, look, float(f) / n, [])
			if _slim:
				var e := {"idx": _diff(whole, s.px), "px": PackedInt32Array(), "band": PackedInt32Array()}
				for i in e.idx:
					e.px.append(s.px[i])
					e.band.append(s.band[i])
				shots.append(e)
			else:
				shots.append({"s": s})
		# a moving pixel over nothing cannot be painted over: it leaves the rest picture and every frame brings its own
		var free := {}
		for e in shots:
			if _slim:
				for k in e.idx.size():
					var i: int = e.idx[k]
					if ((whole[i] >> 24) & 255) < 255 or ((e.px[k] >> 24) & 255) < 255:
						free[i] = true
				continue
			for i in _diff(rpx, e.s.px):
				if ((rpx[i] >> 24) & 255) < 255 or ((e.s.px[i] >> 24) & 255) < 255:
					free[i] = true
		for i in free:
			rpx[i] = 0
	# the ground, the walls and what stands still
	var wall := PackedByteArray()
	wall.resize(rpx.size())
	if _room == "geolab":
		if kind.is_valid_int():
			_drop_corridor(kind, look, rpx, whole, rband)
	else:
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
			var s := _full(shots[f], whole, rband)
			_put(layers.motion, f, _some(_moved(rpx, whole, s.px), s.px), s.px, s.band, rband)
	print("S6ROOMS %s %s %s rest+motion: %d tiles, %d s" % [_room, kind, look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	if _room == "refinery" and int(STATES[look][1]) == 4 and look != "destroyed":
		layers["store"] = SP._layer(5)
		for k in range(1, 5):
			var s := _shot(kind, look, 0.0, [], k * 0.25)
			_put(layers.store, k, _diff(rest.px if n == 1 else (_shot(kind, look, 0.0, [])).px, s.px), s.px, s.band, rband)
	if look == "running":
		_crew(layers, kind, look, n, shots, whole, rband, hz)
	if kind == "cavern" and n > 1:
		for a in 2:
			var name: String = ["fish", "bats"][a]
			layers[name] = SP._layer(n, hz)
			for f in n:
				var s := _shot(kind, look, float(f) / n, [], 0.0, [a == 0, a == 1])
				_put(layers[name], f, _some(_diff((shots[f].s as Dictionary).px, s.px), s.px), s.px, s.band, none)
	print("S6ROOMS %s %s %s done: %d tiles, %d s, still %d px" % [_room, kind, look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000, li.still.size()])
	return layers


## A frame's whole picture: kept as it is, or put together from the rest picture and what differs from it.
func _full(e: Dictionary, whole: PackedInt32Array, rband: PackedInt32Array) -> Dictionary:
	if e.has("s"):
		return e.s
	var px := whole.duplicate()
	var bd := rband.duplicate()
	for k in e.idx.size():
		px[e.idx[k]] = e.px[k]
		bd[e.idx[k]] = e.band[k]
	return {"px": px, "band": bd}


## The pixels a frame has to bring: what the rest picture on file does not show. What was only left to the corridor's own picture is not among them.
func _moved(rpx: PackedInt32Array, whole: PackedInt32Array, px: PackedInt32Array) -> PackedInt32Array:
	if not _slim:
		return _diff(rpx, px)
	var out := PackedInt32Array()
	for i in _diff(rpx, px):
		if not (_left.has(i) and whole[i] == px[i]):
			out.append(i)
	return out


## A bay is drawn together with its corridor, so that walls and doors hide the carts rightly; what the corridor alone shows is left to the corridor's picture.
func _drop_corridor(kind: String, look: String, rpx: PackedInt32Array, whole: PackedInt32Array, rband: PackedInt32Array) -> void:
	_left = {}
	LAB.PART = "corridor"
	var a := _shot(kind, look, 0.0, [])
	LAB.PART = "all"
	for i in whole.size():
		if whole[i] == a.px[i] and rband[i] == a.band[i] and whole[i] != 0:
			_left[i] = true
			rpx[i] = 0


## The lab strip: the rock, the corridor's looks (one atlas), then every look of the four bays (one atlas for the four).
func _geolab(o: Dictionary) -> void:
	var only: Array = Array(String(o.look).split(",", false))
	var kinds: Array = Array(String(o.kind).split(",", false))
	if only.is_empty() and kinds.is_empty() or kinds.has("strip"):
		_open("geolab", "strip")
		var s := _shot("strip", "strip", 0.0, [])
		_image(s.px, s.size).save_png(_dir + "strip.png")
	if only.is_empty() and kinds.is_empty() or kinds.has("corridor"):
		_tiles = []
		_seen = {}
		var sets := {}
		for look in CORRIDORS:
			_open("geolab", "corridor")
			sets[look] = _layers_of("corridor", look)
		_save_atlas("corridor_a.png")
		for look in sets:
			_save_quads(_stem("corridor", look), sets[look])
	if only.is_empty() and kinds.is_empty() or kinds.has("carts"):
		_carts_out()
	for look in BAY_LOOKS:
		if not (only.has(look) or only.is_empty() and kinds.is_empty()):
			continue
		_tiles = []
		_seen = {}
		var sets := {}
		for slot in 4:
			_open("geolab", str(slot))
			sets[slot] = _layers_of(str(slot), look)
		_save_atlas("bay_%s_a.png" % look)
		for slot in 4:
			_save_quads(_stem(str(slot), look), sets[slot])


# ---------------------------------------------------------------- the carts of the lab
## The carts are pictures of their own (carts.png: cells of CART_CELL px, the cart's ground point at CART_AT; four headings, without and with a box, and the box
## alone): their way is up to 30 tiles long, as layers they filled three quarters of the atlas. carts.json: for every bay and picture of its loop the carts, four
## numbers each: cell, x, y (pixel of the ground point round the strip's tile (0, 0)), band; of = heading (0 east, 1 south, 2 west, 3 north) * 2 + 1 with a box, 8 = a
## box alone, for every cell. A view draws a cart after every layer of its band, the bays in their order. The band is the one that shows most of the cart's pixels
## right against the depths of the design's own scene; where no band does, the cart gets a cell with the hidden pixels cut out. In the dark hall it fades.
func _carts_out() -> void:
	var cells: Array = []
	var depths: Array = []
	var of: Array = []
	for k in 9:
		var c := _cart_cell(PI / 2.0 if k == 8 else k / 2 * PI / 2.0, k)
		cells.append(c.img)
		depths.append(c.z)
		of.append(k)
	var bays: Array = []
	var phase: Array = LAB.PHASE
	for slot in 4:
		_open("geolab", str(slot))
		_rect = LAB.box("way")
		var rows: Array = []
		for f in LOOP_LAB:
			var ph := float(f) / LOOP_LAB
			var sc := _depth_map(ph, 0)
			var row: Array = []
			for c in LAB.cart_list(ph):
				var k: int = 8 if c.kind == "box" else posmod(int(round(c.yaw / (PI / 2.0))), 4) * 2 + int(c.kind == "full")
				var at := Vector2i(K.iso(c.p.x, c.p.y).round() - K.ORG.round())
				var e := _cart_band(cells[k], depths[k], at, 0.6124 * 4.0 * (c.p.x + c.p.y), sc)
				e.merge({"k": k, "at": at, "p": c.p, "half": Vector2(0.225, 0.15) if k % 4 < 2 and k < 8 else Vector2(0.15, 0.225), "fade": roundi(clampf((c.p.x - LAB.DARK) / 3.0, 0.0, 1.0) * 8.0)})
				if int(e.fade) > 0:
					row.append(e)
			rows.append(row)
		bays.append(rows)
	var turned := 0
	for f in LOOP_LAB:
		var all: Array = []
		for slot in 4:
			for e in bays[slot][(f + int(phase[slot])) % LOOP_LAB]:
				all.append(e)
		turned += _cart_order(all)
	var out := {"frames": LOOP_LAB, "hz": 6, "bays": []}
	var cut := 0
	var sum := 0
	for slot in 4:
		var rows: Array = []
		for r in bays[slot]:
			var row: Array = []
			for e in r:
				var k: int = e.k
				var img: Image = cells[k]
				if e.img != null and _miss(e, int(e.band)) > 0:
					img = e.img
					cut += 1
				if int(e.fade) < 8:
					img = img.duplicate()
					for y in img.get_height():
						for x in img.get_width():
							var c := img.get_pixel(x, y)
							img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * int(e.fade) / 8.0))
				if img != cells[k]:
					var id := _cell_id(cells, 9, img)
					if id == of.size():
						of.append(k)
					k = id
				row.append_array([k, e.at.x, e.at.y, int(e.band)])
				sum += 1
			rows.append(row)
		out.bays.append(rows)
	var cols := 16
	var sheet := Image.create(cols * CART_CELL.x, ceili(float(cells.size()) / cols) * CART_CELL.y, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CART_CELL), Vector2i(i % cols, i / cols) * CART_CELL)
	sheet.save_png(_dir + "carts.png")
	out["cells"] = cells.size()
	out["cols"] = cols
	out["of"] = of
	var fa := FileAccess.open(_dir + "carts.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	print("S6ROOMS carts: %d in all pictures, %d with hidden pixels cut out, %d put behind another cart, %d cells" % [sum, cut, turned, cells.size()])


## Carts that overlap on the screen, four bays at work: the one farther south or east stands before the other and must be drawn after it. Returns the bands raised.
func _cart_order(all: Array) -> int:
	var n := 0
	for round_ in 12:
		var same := true
		for i in all.size():
			for j in all.size():
				var a: Dictionary = all[i]
				var b: Dictionary = all[j]
				if i == j or absi(a.at.x - b.at.x) > 32 or absi(a.at.y - b.at.y) > 32:
					continue
				var gap: Vector2 = (b.p - a.p) - a.half - b.half + Vector2(0.01, 0.01)
				var away: Vector2 = (a.p - b.p) - a.half - b.half + Vector2(0.01, 0.01)
				if gap.x > 0.0 and away.y > 0.0 or gap.y > 0.0 and away.x > 0.0:
					continue      # side by side on the screen: neither covers the other
				var before: bool = gap.x > 0.0 or gap.y > 0.0      # b stands before a
				if int(a.k) == 8 or int(b.k) == 8:
					before = int(b.k) == 8 and (b.p - a.p).length() < 0.5
				if not before:
					continue
				var need := int(a.band) + (0 if i < j else 1)
				if int(b.band) < need:
					b.band = need
					n += 1
					same = false
		if same:
			return n
	push_error("the carts' order does not settle")
	return n


static func _miss(e: Dictionary, band: int) -> int:
	var n := 0
	for k in e.before:
		n += int(e.before[k]) if k <= band else 0
	for k in e.behind:
		n += int(e.behind[k]) if k > band else 0
	return n


## One cart alone: its picture and the depth of every pixel, for a cart that stands on tile (0, 0).
func _cart_cell(yaw: float, kind: int) -> Dictionary:
	K.LSTATE = "work"
	K.BSTAGE = 4
	K.ORG = Vector2(CART_AT)
	K.CW = CART_CELL.x
	K.CH = CART_CELL.y
	K._T = M.pose(K.ORG, 0.0)
	var S: Array = []
	if kind == 8:
		LAB.sealed_box(S, M.sub(K._T, Vector3.ZERO, yaw))
	else:
		LAB.sealed_cart(S, 0.0, 0.0, yaw, kind % 2 == 1)
	var cv = P.Canvas.new(K.CW, K.CH)
	M.shadow(cv, S, K.ORG)
	var z: PackedFloat32Array = SP._render_z(cv, S, K.ORG, 3)
	var none := PackedInt32Array()
	none.resize(z.size())
	none.fill(-1)
	SP._selout(cv, none)
	var img: Image = cv.img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var u := img.get_used_rect()
	if u.position.x < 1 or u.position.y < 1 or u.end.x >= K.CW or u.end.y >= K.CH:
		push_error("the cart does not fit its cell: %s" % u)
	return {"img": img, "z": z}


## Depth of the bay's scene in the carts' box, without the carts, with the first `men` workers.
func _depth_map(ph: float, men: int) -> Dictionary:
	K.LSTATE = "work"
	K.BSTAGE = 4
	K.WRECK = false
	K.PH = ph
	K.WPH = ph
	K.CREW = range(9).map(func(i): return i < men)
	LAB.ROCK = false
	LAB.CARTS = false
	LAB.DOOR = 1.0
	K.ORG = -Vector2(_rect.position)
	K.CW = _rect.size.x
	K.CH = _rect.size.y
	K._T = M.pose(K.ORG, 0.0)
	var S: Array = []
	(_sc.hall as Callable).call(S)
	K._prune(S, Rect2(-40, -40, K.CW + 80, K.CH + 140))
	return {"z": SP._render_z(P.Canvas.new(K.CW, K.CH), S, K.ORG, 3)}


## The band after which the cart is drawn: {band, before, behind: band -> pixels of the scene, img: the cart without what stands before it, null if nothing does}.
func _cart_band(img: Image, z: PackedFloat32Array, at: Vector2i, dz: float, sc: Dictionary) -> Dictionary:
	var before := {}      # band -> pixels of the scene in it that stand before the cart
	var behind := {}
	var hide: Array = []
	var own := -1
	var w := _rect.size.x
	for y in CART_CELL.y:
		for x in CART_CELL.x:
			var i := y * CART_CELL.x + x
			if img.get_pixel(x, y).a <= 0.0:
				continue
			var p := at + Vector2i(x, y) - CART_AT - _rect.position
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= _rect.size.y:
				continue
			var zs: float = sc.z[p.y * w + p.x]
			var dy := float(p.y) + 0.5 - K.ORG.y
			var mine: float = z[i] + dz if z[i] > -1.0e8 else -1.0e8
			if mine > -1.0e8:
				own = maxi(own, int((mine + 0.05102 * dy) / 3.2659))
			if zs <= -1.0e8:
				continue
			var b := clampi(int((zs + 0.05102 * dy) / 3.2659), 0, 40)
			if zs > mine + 0.02:
				before[b] = int(before.get(b, 0)) + 1
				hide.append(Vector2i(x, y))
			else:
				behind[b] = int(behind.get(b, 0)) + 1
	var out := {"band": own, "before": before, "behind": behind, "img": null}
	var miss := 1 << 30
	for b in range(own - 3, own + 4):
		var n := _miss(out, b)
		if n < miss or n == miss and absi(b - own) < absi(int(out.band) - own):
			miss = n
			out.band = b
	if not hide.is_empty():
		out.img = img.duplicate()
		for q in hide:
			(out.img as Image).set_pixelv(q, Color(0, 0, 0, 0))
	if miss > 0:
		for k in behind:
			out.band = maxi(int(out.band), k)
	return out


static func _cell_id(cells: Array, from: int, img: Image) -> int:
	var d := img.get_data()
	for i in range(from, cells.size()):
		if (cells[i] as Image).get_data() == d:
			return i
	cells.append(img)
	return cells.size() - 1


static func _some(idx: PackedInt32Array, px: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in idx:
		if px[i] != 0:
			out.append(i)
	return out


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
		var base: PackedInt32Array = _full(shots[f], rpx, rband).px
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


func _save_atlas(file: String) -> void:
	var cols := ATLAS_W / T
	var img := Image.create(ATLAS_W, maxi(1, (_tiles.size() + cols - 1) / cols) * T, false, Image.FORMAT_RGBA8)
	for i in _tiles.size():
		img.blit_rect(Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, _tiles[i]), Rect2i(0, 0, T, T), Vector2i(i % cols, i / cols) * T)
	img.save_png(_dir + file)


func _save_quads(stem: String, layers: Dictionary) -> void:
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
	_eighths = n
	var per := {}
	for c in n:
		var t := Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
		per[t] = int(per.get(t, 0)) + 1
	var s := Vector2i(LAB.BW, LAB.BD) if _room == "geolab" else size_of(_room, kind)
	var at := Vector2i(LAB.BX, LAB.BY) if _room == "geolab" else Vector2i.ZERO      # a bay's own tiles, from 0
	var out: Array = []
	for y in s.y:
		for x in s.x:
			if int(per.get(Vector2i(x, y) + at, 0)) >= 6:
				out.append([x, y])
	return out


var _eighths := {}      # Vector2i in eighths of a tile -> true: what _blocked found last

## What stands inside each tile _blocked looked at, as the box round it to an eighth of a tile: [x0, y0, x1, y1] in tiles. A tile counts as blocked with a tenth
## of it filled; where a machine's hull may stand is measured against these.
func _solid_boxes(s: Vector2i) -> Array:
	var box := {}
	for c in _eighths:
		var t := Vector2i(floori(c.x / 8.0), floori(c.y / 8.0))
		if Rect2i(Vector2i.ZERO, s).has_point(t):
			box[t] = (box[t] as Rect2i).merge(Rect2i(c, Vector2i.ONE)) if box.has(t) else Rect2i(c, Vector2i.ONE)
	var keys := box.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return keys.map(func(t): return [box[t].position.x / 8.0, box[t].position.y / 8.0, box[t].end.x / 8.0, box[t].end.y / 8.0])


func _look_rows(kind: String) -> Dictionary:
	var out := {}
	for look in looks_of(_room, kind):
		var st := _stem(kind, look)
		if FileAccess.file_exists(_dir + st + "_a.bin"):
			out[look] = {"ground": st + ".png", "atlas": _atlas_of(kind, look), "quads": st + "_a.bin", "bytes": int(FileAccess.get_file_as_string(_dir + st + "_a.len")),
				"frames": frames_of(_room, kind, look), "hz": 6 if _room == "geolab" else int(HZ)}
	return out


func _strip_manifest() -> void:
	_open("geolab", "strip")
	var man := {"tile": T, "version": 2, "approved": false, "ad_pass": false, "status": STATUS, "source": "tools/art/g13_s6_rooms.gd", "type": "geolab",
		"read": "life format (presentation/view/life_view13.gd): ground picture, atlas of 16 px tiles, quads per layer and band; bands are the strip's own x + y; origin = the pixel of the strip's tile (0, 0) in each picture",
		"draw": STRIP_DRAW, "hall_tile": [20, 0], "bays": [[21, 2, 10, 5], [32, 2, 10, 5], [21, 9, 10, 5], [32, 9, 10, 5]], "posts": posts_of("geolab"),
		"idle": "the running look without its motion and crew layers", "strip": {"ground": "strip.png"}}
	for kind in ["strip", "corridor"]:
		_open("geolab", kind)
		var row: Dictionary = {"size": [_rect.size.x, _rect.size.y], "origin": [-_rect.position.x, -_rect.position.y]}
		row.merge({"ground": "strip.png"} if kind == "strip" else {"looks": _look_rows(kind), "end": {"stub": 3, "short": 8, "long": 19}})
		man[kind] = row
	man["carts"] = {"file": "carts.png", "list": "carts.json", "cell": [CART_CELL.x, CART_CELL.y], "at": [CART_AT.x, CART_AT.y], "cols": 16}
	man["slots"] = []
	for slot in 4:
		_open("geolab", str(slot))
		man.slots.append({"at": LAB.AT[slot], "tiles": [LAB.BW, LAB.BD], "size": [_rect.size.x, _rect.size.y], "origin": [-_rect.position.x, -_rect.position.y],
			"corridor": "long" if LAB.LONG > 9.0 else "short", "phase": LAB.PHASE[slot], "door": [LAB.BX + 4, LAB.BY - 1 if slot > 1 else LAB.BY + LAB.BD], "blocked": _blocked(str(slot), "running"), "looks": _look_rows(str(slot))})
	var fa := FileAccess.open(_dir + "manifest.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "\t"))
	fa.close()
	print("S6ROOMS manifest %smanifest.json" % _dir)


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
				"work_point": [3.5, 1.45] if kind in ["ore_body", "crystal_body", "quartz_vein"] else ([5.0, 5.4] if big else [3.5, 3.8] if kind == "plates" else [3.5, 3.4]), "blocked": _blocked(kind, looks_of(room, kind)[0]), "solid": _solid_boxes(size_of(room, kind)), "looks": _look_rows(kind)}
	else:
		man["type"] = room
		man["size"] = [_rect.size.x, _rect.size.y]
		man["origin"] = [-_rect.position.x, -_rect.position.y]
		man["posts"] = posts_of(room)
		man["looks"] = _look_rows("")
		man["idle"] = "the running look without its motion and crew layers"
		man["tiles"] = [7, 5]
		man["blocked"] = _blocked("", "running")
		man["doors"] = {"n": [3, 4], "w": [6, 2]}      # the foot door's tile for a wing behind the hall's north wall (door to the south) or west wall (door to the east)
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "\t"))
	fa.close()
	print("S6ROOMS manifest %s" % path)


# ---------------------------------------------------------------- verify
## A picture of the lab over the strip's rock, as a view shows it.
func _on_strip(img: Image) -> Image:
	var g := Image.load_from_file(_dir + "strip.png")
	g.convert(Image.FORMAT_RGBA8)
	var out := g.get_region(Rect2i(_rect.position - LAB.box("strip").position, _rect.size))
	out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	return out


func _verify(kind: String, look: String, out: String) -> void:
	_carts = false
	var st := _stem(kind, look)
	var layers: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(_dir + st + "_a.bin").decompress(int(FileAccess.get_file_as_string(_dir + st + "_a.len")), FileAccess.COMPRESSION_ZSTD))
	var atlas := Image.load_from_file(_dir + _atlas_of(kind, look))
	atlas.convert(Image.FORMAT_RGBA8)
	var n := frames_of(_room, kind, look)
	for f in ([0, n / 3, n / 2 + 1] if n > 1 else [0]):
		var img := Image.load_from_file(_dir + st + ".png")
		img.convert(Image.FORMAT_RGBA8)
		if _room == "geolab" and kind.is_valid_int():      # over the corridor alone, as the view draws it
			LAB.PART = "corridor"
			var c := _shot(kind, look, 0.0, [])
			LAB.PART = "all"
			var under := _on_strip(_image(c.px, c.size))
			under.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
			img = under
		for b in range(-1, 41):
			for name in ["wallx", "wally", "still", "store", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "fish", "bats"]:
				if not layers.has(name) or not (layers[name].bands as Dictionary).has(b):
					continue
				var q: PackedInt32Array = layers[name].bands[b][4 if name == "store" else f % int(layers[name].frames)]
				for i in range(0, q.size(), 3):
					img.blend_rect(atlas, Rect2i(Vector2i(q[i] % (ATLAS_W / T), q[i] / (ATLAS_W / T)) * T, Vector2i(T, T)), Vector2i(q[i + 1], q[i + 2]) * T)
		var want := _shot(kind, look, float(f) / n, range(6), 1.0, [true, true])
		if _room == "geolab" and kind.is_valid_int():
			want.px = _on_strip(_image(want.px, want.size)).get_data().to_int32_array()
		var got := img.get_data().to_int32_array()
		var bad := 0
		var where: Array = []
		for i in got.size():
			var g: int = got[i]
			var h: int = want.px[i]
			if g == h:
				continue
			var off := maxi(absi((g & 255) - (h & 255)), maxi(absi((g >> 8 & 255) - (h >> 8 & 255)), absi((g >> 16 & 255) - (h >> 16 & 255))))      # 2 steps of 255: two blends round apart
			if absi((g >> 24 & 255) - (h >> 24 & 255)) > 2 or off > 2 and (h >> 24 & 255) > 8:
				bad += 1
				if where.size() < 9:
					where.append("%s got %08x want %08x" % [Vector2i(i % _rect.size.x, i / _rect.size.x) + _rect.position, got[i] & 0xffffffff, want.px[i] & 0xffffffff])
		print("S6ROOMS verify %s %s frame %d: %d of %d pixels differ %s" % [_room, st, f, bad, got.size(), where])
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			img.save_png(out.path_join("%s_%s_%03d.png" % [_room, st, f]))
