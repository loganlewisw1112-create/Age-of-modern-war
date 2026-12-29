extends SceneTree
## G13 slice 5 (s5-imp1): the approved air wing floors (tools/art/g13_floor_<view>.gd through g13_floor_kit.gd), taken apart for the game. Nothing is
## redrawn: every frame is the kit's own build. This writes the raw pieces of each frame; tools/art/g13_air_floor_pack.py splits, packs and checks them.
##   ground   the build with the hall scene left out (rock, rooms, tubes, floor, walls, lift)
##   hall     the hall scene as the kit renders it (machines, crew, aircraft, ground shadow, the halves of decks and lifts that cross a wall)
##   band     who owns each pixel of the hall scene: 0 nobody (shadow, marks painted on the floor, light on the floor), 1 a part that lies flat, 2..6 the
##            depth band of the part that is in front there. One picture of the part ids, so the five prefix renders of g13_fullfloor_sprites.gd are not needed
##   full     the kit's finished frame, what the owner approved: every --full-th frame and the key frame (the packer checks its own picture against it)
##   godot --headless --path . -s tools/art/g13_air_floor_layers.gd -- --info
##   godot --headless --path . -s tools/art/g13_air_floor_layers.gd -- --view=wyvern_full --out=<abs dir> [--frames=0-31] [--full=16] [--plain]
##   --rows=-64:64 draws only these rows of the picture (0 = the top row of the approved one): the strip that tools/art/g13_air_floor_raise.py puts on top
const KIT := "res://tools/art/g13_floor_kit.gd"
const LIB := "res://tools/art/g7_cn_lib.gd"
const BANDS := 5
const SEED := 3
const FLAT_Z := 0.1        # metres: what lies no higher is floor a vehicle drives over (B-348)
const VIEWS := ["basilisk_full", "seraph_rooms", "seraph_module", "hospital_rooms", "gryphon_lift", "gryphon_turn", "wyvern_full", "wyvern_turn", "furies_lift", "stores_lift"]

var rows := PackedStringArray()
var K = null      # the kit, loaded after _quick()
var M = null


## Same pictures, less waiting. The kit renders each scene on the whole canvas in script; two of its steps are given a shorter way before anything loads them:
##   the outline looks only where something is drawn (its loops ran over the empty canvas too);
##   a scene without figures that is the same as in the last frame keeps its picture.
## The sources are not touched: the changed copies stand in for them in this process only. --plain draws with the untouched kit, to compare.
func _quick() -> void:
	_stand_in(LIB, [["	for y in h:\n		for x in w:\n			if src.get_pixel(x, y).a >= 0.6:\n				continue\n			var lit",
		"	var used := src.get_used_rect().grow(1).intersection(Rect2i(0, 0, w, h))\n	for y in range(used.position.y, used.end.y):\n		for x in range(used.position.x, used.end.x):\n			if src.get_pixel(x, y).a >= 0.6:\n				continue\n			var lit"]])
	_stand_in(KIT, [["static func _render(S: Array, shadow: bool, seed: int) -> Image:\n",
		"static var kept := {}\nstatic var fresh := {}\n\nstatic func _render(S: Array, shadow: bool, seed: int) -> Image:\n	if S.any(func(p): return p.has(\"draw\")):\n		return _render0(S, shadow, seed)\n	var key := [S.size(), S.hash(), shadow, seed]\n	if kept.has(key):\n		fresh[key] = kept[key]\n	else:\n		fresh[key] = _render0(S, shadow, seed)\n	return fresh[key]\n\n\nstatic func _render0(S: Array, shadow: bool, seed: int) -> Image:\n"]])


func _stand_in(path: String, swaps: Array) -> void:
	var code := FileAccess.get_file_as_string(path)
	for w in swaps:
		assert(code.count(w[0]) == 1, path + " has changed: look at _quick()")
		code = code.replace(w[0], w[1])
	var scr := GDScript.new()
	scr.source_code = code
	scr.take_over_path(path)
	var err := scr.reload()
	assert(err == OK, path)
	_hold.append(scr)


var _hold: Array = []


func _init() -> void:
	var view := ""
	var out := ""
	var a := 0
	var b := 100000
	var every := 16
	if not OS.get_cmdline_user_args().has("--plain"):
		_quick()
	K = load(KIT)
	M = K.M
	for arg in OS.get_cmdline_user_args():
		var s := String(arg)
		if s == "--info":
			_info()
			quit()
			return
		if s.begins_with("--view="):
			view = s.substr(7)
		elif s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--full="):
			every = maxi(1, int(s.substr(7)))
		elif s.begins_with("--rows="):
			rows = s.substr(7).split(":")
		elif s.begins_with("--frames="):
			a = int(s.substr(9).get_slice("-", 0))
			b = int(s.substr(9).get_slice("-", 1))
	var path := "res://tools/art/g13_floor_%s.gd" % view
	if view == "" or out == "" or not ResourceLoader.exists(path):
		push_error("usage: -- --info | --view=<floor view> --out=<abs dir> [--frames=a-b]")
		quit(1)
		return
	_export(load(path), view, out, a, b, every)
	quit()


func _info() -> void:
	for v in VIEWS:
		var sp: Dictionary = load("res://tools/art/g13_floor_%s.gd" % v).spec()
		K.set_canvas(sp)
		print("AIR_VIEW ", v, " ", JSON.stringify({"file": sp.file, "frames": sp.get("frames", 24), "key": sp.get("key", 0), "canvas": [K.CW, K.CH], "org": [K.ORG.x, K.ORG.y],
			"tubes": sp.get("tubes", []).map(func(t): return [K._kind(t), t.get("axis", ""), t.rect, t.get("gate", []), t.has("cross")]), "keys": sp.keys()}))


func _export(scr, view: String, out: String, a: int, b: int, every: int) -> void:
	var spec0: Dictionary = scr.spec()
	K.set_canvas(spec0)
	if rows.size() == 2:   # the same picture seen through a low window: the model, the light and the place of every pixel stay
		K.ORG.y -= K.CROP.position.y + int(rows[0])
		K.CH = int(rows[1]) - int(rows[0])
		K.CROP = Rect2i(K.CROP.position.x, 0, K.CROP.size.x, K.CH)
	K._load_art()
	DirAccess.make_dir_recursive_absolute(out)
	var n := int(spec0.get("frames", 24))
	var cuts: Array = []
	if FileAccess.file_exists(out.path_join("cuts.json")):   # a run that goes on where another stopped keeps its bands
		cuts = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("cuts.json")))
	var keys: Array = []
	for i in BANDS:
		keys.append({"layer": -1.0e9, "depth": -1.0e9})
	for k in range(a, mini(b, n - 1) + 1):
		var t0 := Time.get_ticks_msec()
		if "fresh" in K:
			K.kept = K.fresh
			K.fresh = {}
		_one(scr, k, n, out, cuts, keys, rows.is_empty() and (k % every == 0 or k == int(spec0.get("key", 0))))
		if k == a:
			_json(out.path_join("cuts.json"), cuts)
		print("AIR_FRAME %s %d/%d ms=%d" % [view, k + 1, n, Time.get_ticks_msec() - t0])
	_json(out.path_join("view_%d.json" % a), {"view": view, "file": spec0.file, "frames": n, "key": int(spec0.get("key", 0)), "canvas": [K.CW, K.CH],
		"crop": [K.CROP.position.x, K.CROP.position.y, K.CROP.size.x, K.CROP.size.y], "origin": [K.ORG.x - K.CROP.position.x, K.ORG.y - K.CROP.position.y],
		"hall": [K.W, K.D], "bands": keys, "depth_per_tile": M.VIEW.x * 4.0})


## The kit builds the frame with the hall scene taken out (caught, not drawn). It draws a tube's `cross` scene first in the tube's
## own layer and then, cut at the wall, with the hall: the second call is caught too, so the hall list here is the kit's list.
func _one(scr, k: int, n: int, out: String, cuts: Array, keys: Array, whole: bool) -> void:
	var ph := float(k) / float(n)
	var spec: Dictionary = scr.spec()
	var cap: Array = []
	var orig: Callable = spec.hall
	spec.hall = func(S: Array) -> void: orig.call(cap)
	var walls: Array = []
	var pits: Array = []
	for t in spec.get("tubes", []):
		if not (t as Dictionary).has("cross"):
			continue
		var cross: Callable = t.cross
		var calls := [0]
		var kind: String = K._kind(t)
		var ax := 2 if kind == "pit" else (0 if String(t.axis) == "w" else 1)
		var list: Array = pits if kind == "pit" else walls
		t.cross = func(S: Array) -> void:
			calls[0] += 1
			if calls[0] == 1:
				cross.call(S)
			else:
				var Sx: Array = []
				cross.call(Sx)
				list.append_array(K.clip_scene(Sx, ax))
	var ground: Image = K.build(spec, ph, SEED).img
	cap.append_array(walls)
	cap.append_array(pits)
	for pt in cap:
		pt["c"] = pt.sum / float(maxi(1, pt.n))
	if cuts.is_empty():
		var ds: Array = cap.map(func(pt): return M._depth(pt.c) + float(pt.bias))
		ds.sort()
		for i in range(1, BANDS):
			cuts.append(snappedf(ds[int(ds.size() * i / BANDS)], 0.001) + 0.0005)   # never exactly on a depth, so the file and the first run agree
	var ids: Array = []
	for pt in cap:
		var d: float = M._depth(pt.c) + float(pt.bias)
		var at := 0
		while at < BANDS - 1 and d > float(cuts[at]):
			at += 1
		keys[at].layer = maxf(float(keys[at].layer), float(pt.layer))
		keys[at].depth = maxf(float(keys[at].depth), d)
		var q: Dictionary = (pt as Dictionary).duplicate()
		q["obj"] = 1 if _lies_flat(pt) else at + 2
		ids.append(q)
	ground.get_region(K.CROP).save_png(out.path_join("f%03d_ground.png" % k))
	(K._render(cap, true, SEED) as Image).get_region(K.CROP).save_png(out.path_join("f%03d_hall.png" % k))
	_owner(ids).get_region(K.CROP).save_png(out.path_join("f%03d_band.png" % k))
	if whole:
		(K.build(scr.spec(), ph, SEED).img as Image).get_region(K.CROP).save_png(out.path_join("f%03d_full.png" % k))


## The part ids of the hall scene as a grey picture. A figure (a sprite part) gets its own id from the renderer, by its place in the drawing order.
func _owner(ids: Array) -> Image:
	var cv = K.P.Canvas.new(K.CW, K.CH)
	M.render_z(cv, ids, K.ORG, SEED)
	var order := ids.duplicate()
	order.sort_custom(func(x, y):
		if float(x.layer) != float(y.layer):
			return float(x.layer) < float(y.layer)
		return M._depth(x.c) + float(x.bias) < M._depth(y.c) + float(y.bias))
	var of := PackedInt32Array()
	for q in order:
		of.append(int(q.obj))
	var raw: PackedInt32Array = M._ids
	var px := PackedByteArray()
	px.resize(raw.size())
	for i in raw.size():
		var v := raw[i]
		if v >= 1000:
			px[i] = of[v - 1000]
		elif v > 0:
			px[i] = v
	return Image.create_from_data(K.CW, K.CH, false, Image.FORMAT_L8, px)


func _lies_flat(pt: Dictionary) -> bool:
	if pt.has("draw"):
		return false
	for fc in pt.f:
		for v in fc.w:
			if (v as Vector3).z > FLAT_Z:
				return false
	return true


func _json(path: String, v) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(v))
	f.close()
