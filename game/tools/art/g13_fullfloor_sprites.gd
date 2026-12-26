extends SceneTree
## G13 slice 2 ART2: the approved full floors (Storage, Vehicle Workshop) as game layers, cut from the APPROVED drawings
## (tools/art/g13_floor_storage*.gd, g13_floor_workshop*.gd through g13_floor_kit.gd). Nothing is redrawn: each frame is
## the kit's own build, split into pieces that put back together to the same pixels.
## Per type, per view (hall, rooms) and state (running, emergency, shutdown), per frame:
##   ground       the kit build with the hall scene left out (rock, rooms, floor, paint, lips, walls, lift, stairs); frame 0 is
##                the base image, the later frames add a replace layer (`ground_anim`) of the pixels that differ from it
##   shadow       ground shadow of the hall scene (blend over ground)
##   props_0..4   the hall scene (machines, crew, vehicles) in 5 depth bands, back to front, each a pixel piece of the one
##                render, so the pieces never overlap and any order gives the same picture; a game unit is drawn between
##                two bands by `sort_key` (layer, depth). Band b holds the pixels whose last change in the back-to-front
##                prefix renders happened at band b.
##   standin      (workshop hall only, `standin: true`) the repair-bay vehicles the approved drawing bakes in (A46, B-128): the pixels the three bay
##                vehicles change in the hall render, as their own layer drawn LAST. The props bands hold the hall WITHOUT them (where a vehicle pixel
##                is not opaque the band pixel is left out too, so the layer is exact); the game skips this layer, the verify composites it.
##   scaffold     (workshop only, B-346) the cutter scaffold of bay 4 with its ladder, crew, cutter pallet and shadow, lifted out of the finished shadow and props layers
##                so the game can leave it out: `scaffold` inside the record of the layer it came from, drawn right after that layer. Both together are the
##                old layers' picture pixel for pixel. `scaffold_off` holds the few pixels that show only without it (what lies under its see-through edges). A full export draws the scaffold into the layers again, so run this after it:
##   godot --headless --path . -s tools/art/g13_fullfloor_sprites.gd -- --scaffold --type=workshop [--state=...] [--from=<abs dir of the whole layers>]
##   flat art     (B-348) what lies flat on the floor (the lube pit, painted edges, shop slabs) belongs under every vehicle, but a full export leaves it in the props
##                bands with the machine it was drawn with. Run this last: it moves those pixels, and only those, into the shadow layer. The picture stays the same:
##   godot --headless --path . -s tools/art/g13_fullfloor_sprites.gd -- --flat --type=storage|workshop [--state=...] [--from=<abs dir of the layers>]
## Layers are cut to the kit's preview crop (20, 30, CW-40, CH-40), trimmed to the union box of their frames and packed as
## sheets (cols x rows cells). `origin` in the manifest is where tile (0, 0) lies in the crop image.
##   godot --headless --path . -s tools/art/g13_fullfloor_sprites.gd -- --type=storage|workshop [--view=hall|rooms] [--state=running|emergency|shutdown]
##   godot --headless --path . -s tools/art/g13_fullfloor_sprites.gd -- --verify --type=<t> --scratch=<abs dir> [--kit=N] [--contact=<abs dir>]
##       verify: composites the exported layers frame by frame, compares them with a fresh kit build (every N-th frame,
##       default 1) and writes the composites as frames/<stem>_fNN.png under <scratch>/<type>/ (g13_floor_gif.py input).
## Stage art (A52, B-145): the dig / fit-out loops of the accepted stage generators, exported unchanged into assets/art/g13_floor_stages/.
##   -- --stages --type=storage --stage=dig1|dig2|fit1|fit2 --view=hall|rooms --pick=0,16,32 [--kit-out=<abs dir>]   (one loop per process)
##   -- --stages-merge --type=storage          builds manifest.json from the parts the runs wrote (no rendering)
##   (workshop: --stage=dig|fit, one loop each, --pick=0,16,..,112 for dig and 0,8,..,56 for fit; the merge also names the sheet dig1/dig2 and fit1/fit2)
##   -- --stages-verify --type=storage --accepted=<abs dir>[,<abs dir>]   each picked frame against the accepted full frame (0 px)
## Docs: the manifest layout is the "Full floors" line of .plan/g13/run/plan/s2-contracts.md D16.
const K = preload("res://tools/art/g13_floor_kit.gd")
const M = K.M
const F11 = preload("res://sim/systems/understrike_floor11.gd")

const BANDS := 5              # the split loop in _frame is written out for exactly 5
const SEED := 3
const MS := 140                # the approved loops' frame time (tools/art/g13_floor_gif.py --ms default)
const SHEET_MAX := 8192
const SUFFIX := {
	"hall": {"running": "", "emergency": "_emergency", "shutdown": "_shutdown"},
	"rooms": {"running": "_rooms", "emergency": "_rooms_emergency", "shutdown": "_rooms_shutdown"},
}
const STATES := ["running", "emergency", "shutdown"]
## A46 / B-128: per type, the hall's vehicle stand-ins as [borer model id, name of the generator's position constant, yaw]: the same veh() calls as the
## approved generator's bays 1 to 4 (tools/art/g13_floor_workshop.gd :227 :281 :327). The wash-bay Viper and the rooms' Wraith are no repair-bay vehicle.
const STANDINS := {"workshop": [["mb08", "IRONCLAD", -PI * 0.5], ["mb05", "BADGER", -PI * 0.5], ["mb10", "LEVI", 0.0]]}
## G13 slice 4 (FLR-04): the security floor bakes in the two QRF carriers. Their poses are the generator's own functions, so they are worked out frame by frame
## (_apc_prints). The reaction force's real vehicles stand in those bays in the game, which leaves the layer out like the workshop's.
const APC_POSES := {"security": ["vin_pose", "vout_pose"]}
const LAYOUT_V := {"security": 2}   # the approved layout's version (docs/g13/<type>/layout_<type>_v<n>.json), 1 when not named
const BLOCK_KINDS := ["line", "store", "shop", "cell", "plant", "room"]   # hall items a unit cannot walk through

var _type := ""
var _out := ""
var _view_only := ""
var _state_only := ""
var _standin_prints := {}   # fingerprint -> true of every part of the stand-in vehicles (this combo)
var _max_frames := 0   # test runs only: export the first N frames
var _stage := ""
var _pick: Array = []
var _accepted: Array = []
var _hall_layers_only := false   # --hall-layers: the rooms view takes the hall view's shadow and props (the same scene) and builds only its own ground
var _from := ""        # --scaffold: where the layers with the scaffold in them are (default: the output directory)


func _init() -> void:
	var verify := false
	var scratch := ""
	var contact := ""
	var kit_every := 1
	var mode := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--type="):
			_type = s.substr(7)
		elif s.begins_with("--view="):
			_view_only = s.substr(7)
		elif s.begins_with("--state="):
			_state_only = s.substr(8)
		elif s.begins_with("--out="):
			_out = s.substr(6)
		elif s.begins_with("--maxframes="):
			_max_frames = int(s.substr(12))
		elif s == "--verify":
			verify = true
		elif s == "--stages" or s == "--stages-merge" or s == "--stages-verify":
			mode = s
		elif s == "--hall-layers":
			_hall_layers_only = true
		elif s == "--scaffold" or s == "--flat":
			mode = s
		elif s.begins_with("--from="):
			_from = s.substr(7)
		elif s.begins_with("--stage="):
			_stage = s.substr(8)
		elif s.begins_with("--pick="):
			for p in s.substr(7).split(","):
				_pick.append(int(p))
		elif s.begins_with("--accepted="):
			_accepted = Array(s.substr(11).split(","))
		elif s.begins_with("--scratch="):
			scratch = s.substr(10)
		elif s.begins_with("--contact="):
			contact = s.substr(10)
		elif s.begins_with("--kit="):
			kit_every = maxi(1, int(s.substr(6)))
	if not _type in ["storage", "workshop", "security"]:
		push_error("usage: -- --type=storage|workshop|security [--view= --state=] | --verify --scratch=<abs dir>")
		quit(1)
		return
	if _out == "":
		_out = ("res://assets/art/g13_floor_stages/" if mode.begins_with("--stages") else "res://assets/art/g13_floor_%s/" % _type)
	_out = ProjectSettings.globalize_path(_out) if _out.begins_with("res://") else _out
	if not _out.ends_with("/"):
		_out += "/"
	if mode == "--stages":
		_stage_export()
	elif mode == "--stages-merge":
		_stage_merge()
	elif mode == "--stages-verify":
		_stage_verify()
	elif mode == "--scaffold":
		_scaffold_export()
	elif mode == "--flat":
		_flat_export()
	elif verify:
		_verify(scratch, contact, kit_every)
	else:
		_export()
	quit()


func _combos() -> Array:
	var out: Array = []
	for view in ["hall", "rooms"]:
		for st in STATES:
			if (_view_only == "" or _view_only == view) and (_state_only == "" or _state_only == st):
				out.append([view, st])
	return out


func _script(view: String, st: String):
	return load("res://tools/art/g13_floor_%s%s.gd" % [_type, String(SUFFIX[view][st])])


# ================================================================== export
func _export() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var man := _load_manifest()
	for c in _combos():
		var view: String = c[0]
		var st: String = c[1]
		var t0 := Time.get_ticks_msec()
		var rec := _export_rooms(man, st) if view == "rooms" and _hall_layers_only else _export_combo(view, st)
		if not man.draws.has(view):
			man.draws[view] = {}
		man.draws[view][st] = rec.draw
		man.views[view] = rec.view
		print("ART2_EXPORT %s %s %s ms=%d" % [_type, view, st, Time.get_ticks_msec() - t0])
		_save_manifest(man)


## The rooms view of a state from the hall view's exported layers: its own ground (with the back rooms laid open) and the hall's shadow and props files, moved by
## the distance between the two pictures' origins. --verify compares the result with the kit's own build, as for a full export.
func _export_rooms(man: Dictionary, st: String) -> Dictionary:
	var scr = _script("rooms", st)
	var spec0: Dictionary = scr.spec()
	K.set_canvas(spec0)
	K._load_art()
	var n := int(spec0.get("frames", 24))
	var crop: Rect2i = K.CROP
	var org: Vector2 = K.ORG - Vector2(crop.position)
	var dir := _out + "rooms_%s/" % st
	DirAccess.make_dir_recursive_absolute(dir)
	var hall: Dictionary = man.draws.hall[st]
	var by: Vector2 = org - Vector2(man.views.hall.origin[0], man.views.hall.origin[1])
	var base: PackedInt32Array
	var anim: Array = [null]
	for k in n:
		var spec: Dictionary = scr.spec()
		spec.hall = func(_s: Array) -> void: pass
		var g: Image = (K.build(spec, float(k) / float(n), SEED).img as Image).get_region(crop)
		if k == 0:
			base = g.get_data().to_int32_array()
			g.save_png(dir + "ground.png")
		else:
			anim.append(_ground_diff(base, g, crop.size))
	var draw: Dictionary = hall.duplicate(true)
	draw.stem = String(spec0.file)
	draw.key_frame = int(spec0.get("key", 0))
	draw.ground = {"file": "rooms_%s/ground.png" % st, "frames": 1, "cols": 1, "rows": 1, "cell": [crop.size.x, crop.size.y], "pos": [0, 0]}
	draw.ground_anim = _pack(anim, dir, "ground_anim", "rooms_" + st, true)
	for rec in [draw.shadow] + (draw.props as Array):
		if rec.is_empty():
			continue
		var to := "rooms_%s/%s" % [st, String(rec.file).get_file()]
		DirAccess.copy_absolute(_out + String(rec.file), _out + to)
		rec.file = to
		rec.pos = [int(rec.pos[0]) + int(by.x), int(rec.pos[1]) + int(by.y)]
	return {"draw": draw, "view": {"canvas": [K.CW, K.CH], "crop": [crop.position.x, crop.position.y, crop.size.x, crop.size.y], "origin": [org.x, org.y], "hall": [K.W, K.D]}}


func _load_manifest() -> Dictionary:
	var path := _out + "manifest.json"
	var man: Dictionary = {}
	if FileAccess.file_exists(path):
		var js = JSON.parse_string(FileAccess.get_file_as_string(path))
		if js is Dictionary:
			man = js
	man["group"] = "g13_floor_" + _type
	man["version"] = 1
	man["tile"] = [64, 32]
	man["wall_height"] = 72
	man["hall_tiles"] = [20, 14]
	man["ms"] = MS
	man["hz"] = snappedf(1000.0 / MS, 0.0001)
	man["frames"] = 32
	man["states"] = {
		"running": {"look": "running", "approved": true},
		"emergency": {"look": "emergency", "approved": true},
		"shutdown": {"look": "shutdown", "approved": true},
		"dig": {"look": "dig", "approved": false, "note": "stage art not approved; WP11b draws G12 props"},
		"fit": {"look": "fit", "approved": false, "note": "stage art not approved; WP11b draws G12 props"},
	}
	for k in ["views", "draws"]:
		if not man.has(k):
			man[k] = {}
	for view in ["hall", "rooms"]:
		if not man.draws.has(view):
			man.draws[view] = {}
		for st in ["dig", "fit"]:
			man.draws[view][st] = {"approved": false}
	var lay := _layout()
	man["bay_points"] = lay.bay_points
	man["blocked"] = lay.blocked
	man["blocked_rule"] = "tiles any part of which is covered by a hall-level layout item of kind line, store, shop, cell, plant or room (docs/g13/%s/layout_%s_v1.json, metres / 4); bays, wash, dock, drives, lift, stairs stay open" % [_type, _type]
	man["bay_rule"] = "centre of each repair bay in tiles, 0.1 rounded (D11); a full storage floor has none (plan section 10, Q2)"
	man["sort_key"] = "{layer, depth}: depth = Mesh._depth(centroid) + bias = 0.6124 * (x + y) + 0.5 * z in world metres (x, y = 4 per tile); a unit at (tx, ty, z m) has 0.6124 * 4 * (tx + ty) + 0.5 * z; draw it after every props band whose depth is below its own"
	man["compose"] = "ground base; ground_anim[frame] (replace); shadow[frame] (blend); props_0..4[frame] (blend), all at crop origin + pos + cell offset. Layer images are RGBA sheets: cell (w, h), cols, rows, frame k at ((k % cols) * w, (k / cols) * h); frames = 1 means static"
	man["fixtures"] = "the ground layer carries the kit's own lift pit, stairs, walls and lift cabin exactly as approved"
	return man


func _save_manifest(man: Dictionary) -> void:
	var f := FileAccess.open(_out + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  ", true))
	f.close()


## bay points and blocked cells from the approved layout JSON; the check against the sim BLOCKERS is printed.
func _layout() -> Dictionary:
	var js = JSON.parse_string(FileAccess.get_file_as_string("res://docs/g13/%s/layout_%s_v%d.json" % [_type, _type, int(LAYOUT_V.get(_type, 1))]))
	var bays: Array = []
	var cells := {}
	for it in js.items:
		if String(it.level) != "hall":
			continue
		var x0 := float(it.x[0]) / 4.0
		var x1 := float(it.x[1]) / 4.0
		var y0 := float(it.y[0]) / 4.0
		var y1 := float(it.y[1]) / 4.0
		if String(it.kind) == "bay" and _type == "workshop":
			bays.append([snappedf((x0 + x1) * 0.5, 0.1), snappedf((y0 + y1) * 0.5, 0.1)])
		if BLOCK_KINDS.has(String(it.kind)):
			for y in range(int(floor(y0)), int(ceil(y1))):
				for x in range(int(floor(x0)), int(ceil(x1))):
					cells[Vector2i(x, y)] = true
	var keys := cells.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var blocked: Array = []
	for v in keys:
		blocked.append([v.x, v.y])
	var sim := {}
	for b in F11.BLOCKERS.get(_type, []):
		for y in range(int(floorf(float(b[1]))), int(ceilf(float(b[1]) + int(b[3])))):
			for x in range(int(floorf(float(b[0]))), int(ceilf(float(b[0]) + int(b[2])))):
				sim[Vector2i(x, y)] = true
	var only_sim: Array = []
	for v in sim:
		if not cells.has(v):
			only_sim.append([v.x, v.y])
	var only_art := 0
	for v in cells:
		if not sim.has(v):
			only_art += 1
	print("ART2_BLOCKED %s art=%d sim_BLOCKERS=%d in_both=%d art_only=%d sim_only=%d sim_only_cells=%s bay_points=%s" % [
		_type, cells.size(), sim.size(), cells.size() - only_art, only_art, only_sim.size(), str(only_sim), str(bays)])
	return {"bay_points": bays, "blocked": blocked}


func _export_combo(view: String, st: String) -> Dictionary:
	var scr = _script(view, st)
	var spec0: Dictionary = scr.spec()
	K.set_canvas(spec0)
	K._load_art()
	_standin_prints = _standin_scan(scr, view)
	var n := int(spec0.get("frames", 24))
	var nf := n if _max_frames <= 0 else mini(n, _max_frames)
	for t in spec0.get("tubes", []):
		if (t as Dictionary).has("cross"):
			push_error("a tube with a cross scene is not supported here")
	var crop: Rect2i = K.CROP
	var dir := _out + "%s_%s/" % [view, st]
	DirAccess.make_dir_recursive_absolute(dir)
	var cuts: Array = []
	var base: PackedInt32Array
	var base_img: Image
	var frames := {"ground_anim": [], "shadow": [], "standin": []}
	for b in BANDS:
		frames["props_%d" % b] = []
	var band_key: Array = []
	for b in BANDS:
		band_key.append({"layer": -1.0e9, "depth": -1.0e9, "parts": 0})
	for k in nf:
		var fr := _frame(scr, k, n, cuts)
		var g: Image = (fr.ground as Image).get_region(crop)
		if k == 0:
			base_img = g
			base = g.get_data().to_int32_array()
			frames.ground_anim.append(null)
		else:
			frames.ground_anim.append(_ground_diff(base, g, crop.size))
		frames.shadow.append(_piece(fr.shadow, crop))
		frames.standin.append(_piece(fr.standin, crop) if fr.standin != null else null)
		for b in BANDS:
			frames["props_%d" % b].append(_piece(fr.bands[b], crop))
			var kb: Dictionary = fr.keys[b]
			var cur: Dictionary = band_key[b]
			cur.layer = maxf(float(cur.layer), float(kb.layer))
			cur.depth = maxf(float(cur.depth), float(kb.depth))
			cur.parts = maxi(int(cur.parts), int(kb.parts))
		print("ART2_FRAME %s %s %s %d/%d" % [_type, view, st, k + 1, nf])
	base_img.save_png(dir + "ground.png")
	var draw := {
		"stem": String(spec0.file), "key_frame": int(spec0.get("key", 0)), "approved": true,
		"loop": {"frames": nf, "hz": snappedf(1000.0 / MS, 0.0001), "ms": MS},
		"ground": {"file": "%s_%s/ground.png" % [view, st], "frames": 1, "cols": 1, "rows": 1, "cell": [crop.size.x, crop.size.y], "pos": [0, 0]},
		"ground_anim": _pack(frames.ground_anim, dir, "ground_anim", view + "_" + st, true),
		"shadow": _pack(frames.shadow, dir, "shadow", view + "_" + st, false),
		"props": [],
	}
	for b in BANDS:
		var rec := _pack(frames["props_%d" % b], dir, "props_%d" % b, view + "_" + st, false)
		if rec.is_empty():
			continue
		var bk: Dictionary = band_key[b]
		rec["sort_key"] = {"layer": bk.layer, "depth": snappedf(float(bk.depth), 0.0001), "depth_tiles": snappedf(float(bk.depth) / (M.VIEW.x * 4.0), 0.01), "parts": bk.parts}
		(draw.props as Array).append(rec)
	var sd := _pack(frames.standin, dir, "standin", view + "_" + st, false)
	if not sd.is_empty():
		sd["standin"] = true
		sd["sort_key"] = {"layer": 99.0, "depth": 1.0e6, "depth_tiles": 1.0e6 / (M.VIEW.x * 4.0), "parts": _standin_prints.size()}
		(draw.props as Array).append(sd)
	var org: Vector2 = K.ORG - Vector2(crop.position)
	return {"draw": draw, "view": {"canvas": [K.CW, K.CH], "crop": [crop.position.x, crop.position.y, crop.size.x, crop.size.y],
		"origin": [org.x, org.y], "hall": [K.W, K.D]}}


## One frame: the kit build without the hall scene, plus the hall scene split into a shadow piece and BANDS depth bands.
func _frame(scr, k: int, n: int, cuts: Array) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var spec: Dictionary = scr.spec()
	var cap: Array = []
	var orig: Callable = spec.hall
	spec.hall = func(S: Array) -> void: orig.call(cap)
	var ground: Image = K.build(spec, float(k) / float(n), SEED).img
	var t_ground := Time.get_ticks_msec() - t0
	if APC_POSES.has(_type):
		_standin_prints = _apc_prints(scr)
	var is_stand: Array = []
	for pt in cap:
		pt["c"] = pt.sum / float(maxi(1, pt.n))
		is_stand.append(_standin_prints.has(_print(pt)))
	var base_cap: Array = []
	for i in cap.size():
		if not is_stand[i]:
			base_cap.append(cap[i])
	if cuts.is_empty():
		var ds: Array = []
		for pt in cap:
			ds.append(M._depth(pt.c) + float(pt.bias))
		ds.sort()
		for i in range(1, BANDS):
			cuts.append(ds[int(ds.size() * i / BANDS)])
	var band_of: Array = []
	var keys: Array = []
	for b in BANDS:
		keys.append({"layer": -1.0e9, "depth": -1.0e9, "parts": 0})
	for i in cap.size():
		if is_stand[i]:
			band_of.append(-1)
			continue
		var pt: Dictionary = cap[i]
		var d: float = M._depth(pt.c) + float(pt.bias)
		var b := 0
		while b < BANDS - 1 and d > float(cuts[b]):
			b += 1
		band_of.append(b)
		var kk: Dictionary = keys[b]
		kk.layer = maxf(float(kk.layer), float(pt.layer))
		kk.depth = maxf(float(kk.depth), d)
		kk.parts += 1
	var w := K.CW
	var h := K.CH
	var R_full: Image = K._render(cap, true, SEED)   # first, as the kit renders it
	var R: Image = R_full if base_cap.size() == cap.size() else K._render(base_cap, true, SEED)
	var pre: Array = []
	for b in BANDS:
		var part: Array = []
		for i in cap.size():
			if int(band_of[i]) >= 0 and int(band_of[i]) <= b:
				part.append(cap[i])
		pre.append((K._render(part, false, SEED) as Image).get_data().to_int32_array())
	var t_pre := Time.get_ticks_msec() - t0
	var ar := R.get_data().to_int32_array()
	var used := R.get_used_rect()
	var shadow := PackedInt32Array()
	shadow.resize(w * h)
	var o0 := PackedInt32Array()
	var o1 := PackedInt32Array()
	var o2 := PackedInt32Array()
	var o3 := PackedInt32Array()
	var o4 := PackedInt32Array()
	for o in [o0, o1, o2, o3, o4]:
		o.resize(w * h)
	# local packed arrays only: indexing through an Array element copies the whole array in GDScript. BANDS is 5 here.
	var p0: PackedInt32Array = pre[0]
	var p1: PackedInt32Array = pre[1]
	var p2: PackedInt32Array = pre[2]
	var p3: PackedInt32Array = pre[3]
	var p4: PackedInt32Array = pre[4]
	for y in range(used.position.y, used.end.y):
		var row := y * w
		for x in range(used.position.x, used.end.x):
			var i := row + x
			var v: int = ar[i]
			if ((v >> 24) & 255) == 0:
				continue
			if ((p4[i] >> 24) & 255) == 0:
				shadow[i] = v
			elif p4[i] != p3[i]:
				o4[i] = v
			elif p3[i] != p2[i]:
				o3[i] = v
			elif p2[i] != p1[i]:
				o2[i] = v
			elif p1[i] != p0[i]:
				o1[i] = v
			else:
				o0[i] = v
	var outs: Array = [o0, o1, o2, o3, o4]
	var stand = null
	if base_cap.size() != cap.size():
		var sp := _standin_split(R_full, R, used.merge(R_full.get_used_rect()))
		stand = sp.img
		for i in sp.zero:   # local arrays: an Array element would be a copy
			shadow[i] = 0
			o0[i] = 0
			o1[i] = 0
			o2[i] = 0
			o3[i] = 0
			o4[i] = 0
		outs = [o0, o1, o2, o3, o4]
	print("ART2_TIME ground=%d prefix_done=%d split_done=%d" % [t_ground, t_pre, Time.get_ticks_msec() - t0])
	var bands: Array = []
	for b in BANDS:
		bands.append(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, (outs[b] as PackedInt32Array).to_byte_array()))
	return {"ground": ground, "shadow": Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, shadow.to_byte_array()), "bands": bands, "keys": keys, "standin": stand}


## The stand-in layer: pixels where the render with the vehicles (full) differs from the one without (base). Composited last it gives `full` back
## exactly. Under an opaque vehicle pixel the base piece stays (the game shows what stands behind a vehicle that is not there); under a translucent
## one it is dropped, as the full pixel already holds it: returns {img, zero} with the pixel indices to clear in the base pieces.
func _standin_split(full: Image, base: Image, used: Rect2i) -> Dictionary:
	var zero := PackedInt32Array()
	var w := full.get_width()
	var af := full.get_data().to_int32_array()
	var ab := base.get_data().to_int32_array()
	var st := PackedInt32Array()
	st.resize(af.size())
	var lost := 0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var i := y * w + x
			if af[i] == ab[i]:
				continue
			var a := (af[i] >> 24) & 255
			if a == 0:
				if ((ab[i] >> 24) & 255) != 0:
					lost += 1   # a base pixel the vehicles erase: cannot be blended away
				continue
			st[i] = af[i]
			if a < 255:
				zero.append(i)
	if lost > 0:
		print("ART2_STANDIN_WARN %d base pixels vanish under the vehicles" % lost)
	return {"img": Image.create_from_data(full.get_width(), full.get_height(), false, Image.FORMAT_RGBA8, st.to_byte_array()), "zero": zero}


## Fingerprint of a scene part: its layer, bias and geometry (a sprite part: its layer, bias and anchor).
func _print(pt: Dictionary) -> int:
	if pt.has("draw"):
		return [pt.layer, pt.bias, pt.sum].hash()
	return [pt.layer, pt.bias, pt.n, pt.f, pt.dec].hash()


## The fingerprints of every part the stand-in vehicles of this type and view build (STANDINS; none outside the workshop hall). The vehicles are built
## alone through the generator's own veh(), so the parts are the very ones the hall scene holds.
func _standin_scan(scr, view: String) -> Dictionary:
	var out := {}
	if not view in ["hall", "rooms"]:   # B-290: the rooms picture holds the same bay vehicles
		return out
	var base = load("res://tools/art/g13_floor_%s.gd" % _type)   # the state scripts extend it; the constants and veh() are its
	var consts: Dictionary = base.get_script_constant_map()
	K._T = M.pose(K.ORG, 0.0)   # what K.build sets first; veh() reads it
	for v in STANDINS.get(_type, []):
		var only: Array = []
		base.veh(only, String(v[0]), consts[String(v[1])], float(v[2]))
		for pt in only:
			out[_print(pt)] = true
		print("ART2_STANDIN %s %s: %d parts" % [_type, String(v[0]), only.size()])
	return out


## The fingerprints of the carriers in the frame K.build has just set (its phase and pose origin still stand).
func _apc_prints(scr) -> Dictionary:
	var only: Array = []
	scr.apc_at(only, scr.VBAY_A2, 0.0)
	for f in APC_POSES[_type]:
		var a: Dictionary = scr.call(String(f))
		scr.apc_at(only, a.p, float(a.yaw))
	var out := {}
	for pt in only:
		out[_print(pt)] = true
	return out


## The cropped, trimmed piece {img, pos} of a layer image; null when empty.
func _piece(im: Image, crop: Rect2i):
	var r := im.get_region(crop)
	var u := r.get_used_rect()
	if u.size.x <= 0 or u.size.y <= 0:
		return null
	return {"img": r.get_region(u), "pos": u.position}


## The pixels of g (crop sized) that differ from base, trimmed.
func _ground_diff(base: PackedInt32Array, g: Image, sz: Vector2i):
	var cur := g.get_data().to_int32_array()
	var out := PackedInt32Array()
	out.resize(cur.size())
	var x0 := sz.x
	var y0 := sz.y
	var x1 := -1
	var y1 := -1
	for y in sz.y:
		var row := y * sz.x
		for x in sz.x:
			var i := row + x
			if cur[i] != base[i]:
				out[i] = cur[i]
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < 0:
		return null
	var im := Image.create_from_data(sz.x, sz.y, false, Image.FORMAT_RGBA8, out.to_byte_array())
	return {"img": im.get_region(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)), "pos": Vector2i(x0, y0)}


## Packs the frames of one layer into a sheet; returns the manifest record ({} when every frame is empty).
func _pack(frames: Array, dir: String, name: String, sub: String, _opaque: bool) -> Dictionary:
	var u := Rect2i()
	var any := false
	for f in frames:
		if f == null:
			continue
		var r := Rect2i(f.pos, (f.img as Image).get_size())
		u = r if not any else u.merge(r)
		any = true
	if not any:
		return {}
	var same := true
	var f0 = frames[0]
	for f in frames:
		if f == null or f0 == null or f.pos != f0.pos or (f.img as Image).get_data() != (f0.img as Image).get_data():
			same = false
			break
	var n := frames.size()
	var count := 1 if same else n
	var cols := 1 if same else clampi(SHEET_MAX / u.size.x, 1, n)
	var rows := int(ceil(float(count) / float(cols)))
	var sheet := Image.create(cols * u.size.x, rows * u.size.y, false, Image.FORMAT_RGBA8)
	for k in count:
		var f = frames[k]
		if f == null:
			continue
		var at: Vector2i = Vector2i((k % cols) * u.size.x, (k / cols) * u.size.y) + f.pos - u.position
		sheet.blit_rect(f.img, Rect2i(Vector2i.ZERO, (f.img as Image).get_size()), at)
	sheet.save_png(dir + name + ".png")
	return {"file": "%s/%s.png" % [sub, name], "frames": count, "cols": cols, "rows": rows,
		"cell": [u.size.x, u.size.y], "pos": [u.position.x, u.position.y]}


# ================================================================== verify
func _verify(scratch: String, contact: String, kit_every: int) -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json"))
	var total_bad := 0
	var total_frames := 0
	for c in _combos():
		var view: String = c[0]
		var st: String = c[1]
		var scr = _script(view, st)
		var spec: Dictionary = scr.spec()
		K.set_canvas(spec)
		K._load_art()
		var draw: Dictionary = man.draws[view][st]
		var vw: Dictionary = man.views[view]
		var crop := Rect2i(int(vw.crop[0]), int(vw.crop[1]), int(vw.crop[2]), int(vw.crop[3]))
		var stem := String(draw.stem)
		var fdir := scratch.path_join(_type).path_join("frames")
		DirAccess.make_dir_recursive_absolute(fdir)
		var sheets := {}
		var order := _draw_order(draw)
		for rec in order:
			if not (rec as Dictionary).is_empty():
				sheets[rec.file] = Image.load_from_file(_out + String(rec.file))
		var ground := Image.load_from_file(_out + String(draw.ground.file))
		ground.convert(Image.FORMAT_RGBA8)
		var bad_view := 0
		var kit_checked := 0
		var n := int(draw.loop.frames)
		var phases := int(spec.get("frames", 24))   # the loop's frame count; a test export may hold fewer
		for k in n:
			var comp := ground.duplicate() as Image
			for rec in order:
				if (rec as Dictionary).is_empty():
					continue
				var im: Image = sheets[rec.file]
				var fk: int = k if int(rec.frames) > 1 else 0
				var cw := int(rec.cell[0])
				var ch := int(rec.cell[1])
				var cols := int(rec.cols)
				var src := Rect2i((fk % cols) * cw, (fk / cols) * ch, cw, ch)
				comp.blend_rect(im, src, Vector2i(int(rec.pos[0]), int(rec.pos[1])))
			var full := Image.create(K.CW, K.CH, false, Image.FORMAT_RGBA8)
			full.fill(Color8(0, 0, 0, 255))
			full.blit_rect(comp, Rect2i(Vector2i.ZERO, comp.get_size()), crop.position)
			full.save_png(fdir.path_join("%s_f%02d.png" % [stem, k]))
			if contact != "" and k == int(draw.key_frame):
				DirAccess.make_dir_recursive_absolute(contact)
				comp.save_png(contact.path_join("art2-%s-%s-%s.png" % [_type, view, st]))
			if k % kit_every == 0:
				var sp2: Dictionary = scr.spec()
				var kit: Image = (K.build(sp2, float(k) / float(phases), SEED).img as Image).get_region(crop)
				kit_checked += 1
				var bd := _count_diff(kit, comp)
				bad_view += bd
				if bd > 0:
					print("ART2_FRAME_DIFF %s %s %s frame %d: %d px" % [_type, view, st, k, bd])
		total_bad += bad_view
		total_frames += kit_checked
		print("ART2_COMPOSITE %s %s %s frames=%d kit_frames_checked=%d px_differ_from_kit=%d" % [_type, view, st, n, kit_checked, bad_view])
	print("ART2_COMPOSITE_TOTAL %s kit_frames_checked=%d px_differ_from_kit=%d" % [_type, total_frames, total_bad])


## Pixels that differ in what a viewer sees: alpha or colour (colour only where alpha > 0). The first few are printed.
func _count_diff(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return a.get_width() * a.get_height()
	var da := a.get_data().to_int32_array()
	var db := b.get_data().to_int32_array()
	var wd := a.get_width()
	var bad := 0
	var raw := 0
	for i in da.size():
		if da[i] != db[i]:
			raw += 1
			if ((da[i] >> 24) & 255) == 0 and ((db[i] >> 24) & 255) == 0:
				continue
			bad += 1
			if bad <= 3:
				print("ART2_DIFFPX x=%d y=%d kit=%08x comp=%08x" % [i % wd, i / wd, da[i], db[i]])
	if raw != bad:
		print("ART2_NOTE %d pixels differ only in the colour of fully transparent pixels" % (raw - bad))
	return bad


# ================================================================== the scaffold layer (B-346)
const SCAF_BOX := [Vector3(18.4, 1.2, 0.0), Vector3(21.0, 5.0, 10.4)]   # tiles, metres up: room for the scaffold, its crew, the pallet's way and the shadows
const SCAF_EDGE := 3       # px at the small canvas's rim where a cut shape gets an outline of its own: not read


## A picture's layers in the order they are drawn, each scaffold record right after its own layer.
func _draw_order(draw: Dictionary) -> Array:
	var out: Array = []
	for rec in [draw.ground_anim, draw.shadow] + (draw.props as Array):
		out.append(rec)
		if (rec as Dictionary).has("scaffold"):
			out.append(rec.scaffold)
	return out


## Lifts the scaffold out of the exported layers of every state. The hall scene is the same in both views, so the hall is worked out and its files copied.
func _scaffold_export() -> void:
	var from := _out if _from == "" else _from.trim_suffix("/") + "/"
	var man = JSON.parse_string(FileAccess.get_file_as_string(from + "manifest.json"))
	for st in STATES:
		if _state_only != "" and _state_only != st:
			continue
		var t0 := Time.get_ticks_msec()
		var draw: Dictionary = man.draws.hall[st]
		for rec in [draw.shadow] + (draw.props as Array):
			if rec.has("scaffold") or rec.has("scaffold_off"):
				push_error("the scaffold is already out of these layers: run the full export first, or give --from=")
				return
			for q in [rec, _record(man.draws.rooms[st], String(rec.file).get_file())]:
				if FileAccess.get_md5(from + String(q.file)) != FileAccess.get_md5(from + String(rec.file)):
					push_error("hall and rooms differ: %s" % q.file)
					return
		_lift_scaffold(man, st, from)
		print("ART2_SCAFFOLD %s ms=%d" % [st, Time.get_ticks_msec() - t0])
	_save_manifest(man)


func _record(draw: Dictionary, name: String) -> Dictionary:
	for rec in [draw.shadow] + (draw.props as Array):
		if String(rec.file).get_file() == name:
			return rec
	return {}


## One frame of a layer sheet as a crop-sized picture.
func _whole(sheet: Image, rec: Dictionary, k: int, size: Vector2i) -> Image:
	var c := Vector2i(int(rec.cell[0]), int(rec.cell[1]))
	var f := k if int(rec.frames) > 1 else 0
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(sheet, Rect2i(Vector2i(f % int(rec.cols), f / int(rec.cols)) * c, c), Vector2i(int(rec.pos[0]), int(rec.pos[1])))
	return out


## The hall scene without its scaffold: the marked parts are left out, the marked faces and marks of the part it shares are cut (its depth key stays).
func _without_scaffold(cap: Array) -> Array:
	var out: Array = []
	for pt in cap:
		if not pt.has("scaffold"):
			out.append(pt)
		elif not (pt.scaffold as Dictionary).is_empty():
			var rest: Dictionary = pt.duplicate()
			for list in ["f", "dec"]:
				var gone := {}
				for i in pt.scaffold[list]:
					gone[i] = true
				rest[list] = range(pt[list].size()).filter(func(i): return not gone.has(i)).map(func(i): return pt[list][i])
			out.append(rest)
	return out


## One state. Inside the scaffold's box the hall is rendered with (the check against the exported layers) and without it. Where the two are the same the old
## layers stay; where they differ the layers take the pixel without it, split into bands as _frame does, and the scaffold record the old pixel.
func _lift_scaffold(man: Dictionary, st: String, from: String) -> void:
	var scr = _script("hall", st)
	var spec: Dictionary = scr.spec()
	K.set_canvas(spec)
	K._load_art()
	_standin_prints = _standin_scan(scr, "hall")
	var full_org: Vector2 = K.ORG
	var crop: Rect2i = K.CROP
	var box := Rect2(full_org + _box_px(0), Vector2.ZERO)
	for i in 8:
		box = box.expand(full_org + _box_px(i))
	var R := Rect2i(Vector2i(box.position.floor()) - Vector2i(8, 8), Vector2i(box.size.ceil()) + Vector2i(16, 16)).intersection(crop)
	var draw: Dictionary = man.draws.hall[st]
	var recs: Array = [draw.shadow] + (draw.props as Array).filter(func(p): return not bool(p.get("standin", false)))   # 0 the shadow, 1.. the bands
	var sheets: Array = recs.map(func(r): return _rgba(Image.load_from_file(from + String(r.file))))
	var nl := recs.size()
	assert(nl == BANDS + 1)
	var rest: Array = []
	var scaf: Array = []
	var gone: Array = []
	for l in nl:
		rest.append([])
		scaf.append([])
		gone.append([])
	var n := int(draw.loop.frames)
	var cuts: Array = []
	var changed := {}   # layer -> true: its sheet is written again
	var sum := {"differ": 0, "scaffold": 0, "only_without": 0, "edge": 0, "held": 0, "rim": 0}
	for k in n:
		K.CW = R.size.x
		K.CH = R.size.y
		K.ORG = full_org - Vector2(R.position)
		K.PH = float(k) / float(n)
		K._labels = []
		K._T = M.pose(K.ORG, 0.0)
		K.O2.air = false
		var cap: Array = []
		(spec.hall as Callable).call(cap)
		for pt in cap:
			pt["c"] = pt.sum / float(maxi(1, pt.n))
		if cuts.is_empty():
			var ds: Array = cap.map(func(pt): return M._depth(pt.c) + float(pt.bias))
			ds.sort()
			for i in range(1, BANDS):
				cuts.append(ds[int(ds.size() * i / BANDS)])
		var base: Array = cap.filter(func(pt): return not _standin_prints.has(_print(pt)))
		var bare := _without_scaffold(base)
		var img_b: Image = K._render(bare, true, SEED)
		var a := _ints(K._render(base, true, SEED))
		var b := _ints(img_b)
		var pre: Array = []
		for band in BANDS:
			pre.append(_ints(K._render(bare.filter(func(pt): return M._depth(pt.c) + float(pt.bias) <= (float(cuts[band]) if band < BANDS - 1 else INF)), false, SEED)))
		var whole: Array = []
		for l in nl:
			whole.append(_whole(sheets[l], recs[l], k, crop.size))
		var lift: Array = []
		var under: Array = []
		for l in nl:
			lift.append(Image.create(crop.size.x, crop.size.y, false, Image.FORMAT_RGBA8))
			under.append(Image.create(crop.size.x, crop.size.y, false, Image.FORMAT_RGBA8))
		for y in range(SCAF_EDGE, R.size.y - SCAF_EDGE):
			for x in range(SCAF_EDGE, R.size.x - SCAF_EDGE):
				var i := y * R.size.x + x
				var at := R.position + Vector2i(x, y) - crop.position
				if at.x < 0 or at.y < 0 or at.x >= crop.size.x or at.y >= crop.size.y:
					continue
				var was := -1
				var old := 0
				for l in nl:
					var c := (whole[l] as Image).get_pixelv(at).to_abgr32()
					if ((c >> 24) & 255) != 0:
						was = l
						old = c
				var va := a[i] & 0xffffffff
				var vb := b[i] & 0xffffffff
				if old == 0 and va != 0 and ((va >> 24) & 255) < 255:
					sum.held += 1   # a shadow pixel the stand-in layer holds: empty in the layers, and stays so
					continue
				if old != va:
					sum.edge += 1   # the small canvas rounds a shape's edge otherwise: `old` counts, a is only asked whether the scaffold is in it
				if va == vb or (old == 0 and vb == 0):
					continue
				sum.differ += 1
				if x < SCAF_EDGE + 2 or y < SCAF_EDGE + 2 or x >= R.size.x - SCAF_EDGE - 2 or y >= R.size.y - SCAF_EDGE - 2:
					sum.rim += 1   # the box is too small: some of the scaffold would stay behind
				var own := -1   # the layer of the pixel without the scaffold
				if ((vb >> 24) & 255) != 0:
					own = 0
					if ((pre[BANDS - 1][i] >> 24) & 255) != 0:
						own = BANDS
						while own > 1 and pre[own - 1][i] == pre[own - 2][i]:
							own -= 1
				if was >= 0:
					(lift[was] as Image).blit_rect(whole[was], Rect2i(at, Vector2i.ONE), at)
					(whole[was] as Image).set_pixelv(at, Color(0, 0, 0, 0))
					changed[was] = true
					sum.scaffold += 1
				if own >= 0:
					var hidden := own <= was and ((old >> 24) & 255) == 255
					((whole if hidden else under)[own] as Image).blit_rect(img_b, Rect2i(x, y, 1, 1), at)
					changed[own] = true
					sum.only_without += 0 if hidden else 1
		for l in nl:
			var all := Rect2i(Vector2i.ZERO, crop.size)
			rest[l].append(_piece(whole[l], all))
			scaf[l].append(_piece(lift[l], all))
			gone[l].append(_piece(under[l], all))
		print("ART2_SCAFFOLD_FRAME %s %d/%d" % [st, k + 1, n])
	print("ART2_SCAFFOLD_PIXELS %s box=%s %s" % [st, str(R), str(sum)])
	if int(sum.rim) > 0:
		push_error("SCAF_BOX is too small: %d scaffold pixels at its rim" % sum.rim)
	for l in nl:
		var name := String(recs[l].file).get_file().get_basename()
		if not changed.has(l):
			continue
		var made := {"": _emit(rest[l], name, st), "scaffold": _emit(scaf[l], name + "_scaffold", st), "scaffold_off": _emit(gone[l], name + "_scaffold_off", st)}
		for view in ["hall", "rooms"]:
			var to := _record(man.draws[view][st], name + ".png")
			for part in made:
				var rec: Dictionary = (made[part] as Dictionary).duplicate()
				if rec.is_empty():
					continue
				rec.file = "%s_%s/%s" % [view, st, String(rec.file).get_file()]
				if part == "":
					to.merge(rec, true)
				else:
					to[part] = rec


# ================================================================== flat art under the vehicles (B-348)
const FLAT_Z := 0.1        # metres: what lies no higher is floor a vehicle drives over


## Moves the flat pixels of every state from the props bands to the shadow layer. The hall is worked out and its files copied to the rooms, as for the scaffold.
func _flat_export() -> void:
	var from := _out if _from == "" else _from.trim_suffix("/") + "/"
	var man = JSON.parse_string(FileAccess.get_file_as_string(from + "manifest.json"))
	for st in STATES:
		if _state_only != "" and _state_only != st:
			continue
		var t0 := Time.get_ticks_msec()
		for rec in _hall_layers(man.draws.hall[st]):
			for q in [rec, _record(man.draws.rooms[st], String(rec.file).get_file())]:
				if FileAccess.get_md5(from + String(q.file)) != FileAccess.get_md5(from + String(rec.file)):
					push_error("hall and rooms differ: %s" % q.file)
					return
		_lay_flat(man, st, from)
		print("ART2_FLAT %s %s ms=%d" % [_type, st, Time.get_ticks_msec() - t0])
	_save_manifest(man)


## The shadow layer and the props bands of a picture, without the vehicle stand-ins.
func _hall_layers(draw: Dictionary) -> Array:
	return [draw.shadow] + (draw.props as Array).filter(func(p): return not bool(p.get("standin", false)))


## The hall scene without its flat faces and marks: what stands up. The parts keep their depth key.
func _standing(cap: Array) -> Array:
	var low := func(q): return (q as Vector3).z <= FLAT_Z
	var out: Array = []
	for pt in cap:
		if pt.has("draw"):
			out.append(pt)
			continue
		var rest: Dictionary = pt.duplicate()
		rest.f = (pt.f as Array).filter(func(fc): return not Array(fc.w).all(low))
		rest.dec = (pt.dec as Array).filter(func(d): return not _dec_points(d).all(low))
		out.append(rest)
	return out


func _dec_points(d: Dictionary) -> Array:
	match String(d.k):
		"line":
			return [d.a, d.b]
		"px":
			return [d.a]
	return Array(d.w)


## One state. A pixel is flat when something of the hall is drawn there and nothing that stands up is: neither a face or mark of it nor its outline.
func _lay_flat(man: Dictionary, st: String, from: String) -> void:
	var scr = _script("hall", st)
	var spec: Dictionary = scr.spec()
	K.set_canvas(spec)
	K._load_art()
	_standin_prints = _standin_scan(scr, "hall")
	var crop: Rect2i = K.CROP
	var draw: Dictionary = man.draws.hall[st]
	var recs := _hall_layers(draw)
	var parts := ["", "scaffold_off"]   # the scaffold itself stays whole: with it bay 4 is empty or holds the Leviathan it stands beside
	var sheets := {}
	for l in recs.size():
		for part in parts:
			var rec: Dictionary = recs[l] if part == "" else recs[l].get(part, {})
			if not rec.is_empty():
				sheets[[l, part]] = _rgba(Image.load_from_file(from + String(rec.file)))
	var made := {}      # [layer, part] -> its frames
	var changed := {}
	for key in sheets:
		made[key] = []
	made[[0, "scaffold_off"]] = []
	var n := int(draw.loop.frames)
	var sum := {"flat": 0, "moved": 0, "seen_through": 0, "clash": 0}
	for k in n:
		K.PH = float(k) / float(n)
		K._labels = []
		K._T = M.pose(K.ORG, 0.0)
		K.O2.air = false
		if APC_POSES.has(_type):   # the reaction carriers drive: worked out per frame, as in _frame, or the floor under them counts as standing and hides the real vehicles
			_standin_prints = _apc_prints(scr)
		var cap: Array = []
		(spec.hall as Callable).call(cap)
		var bare := _without_scaffold(cap.filter(func(pt): return not _standin_prints.has(_print(pt))))
		var all = _raw(bare)
		var up = _raw(_standing(bare))
		var a := _ints((all.img as Image).get_region(crop))
		var b := _ints((up.img as Image).get_region(crop))
		K.C.selout(up)
		var c := _ints((up.img as Image).get_region(crop))
		var held := Image.create(crop.size.x, crop.size.y, false, Image.FORMAT_RGBA8)   # where the bands hold a pixel at all
		for key in sheets:
			if int(key[0]) > 0:
				held.blend_rect(_whole(sheets[key], recs[key[0]] if key[1] == "" else recs[key[0]][key[1]], k, crop.size), Rect2i(Vector2i.ZERO, crop.size), Vector2i.ZERO)
		var h := _ints(held)
		var flat := PackedInt32Array()
		for i in a.size():
			if h[i] == 0 or (a[i] == 0 and c[i] != 0):
				continue
			var vb := (b[i] >> 24) & 255
			if vb == 0:
				flat.append(i)
			elif vb < 255 and a[i] != b[i]:
				sum.seen_through += 1   # flat art under a glow or a pane that stands up: stays with it
		sum.flat += flat.size()
		for part in parts:
			var under := PackedInt32Array()
			under.resize(a.size())
			var ground: Array = [0, part]
			if sheets.has(ground):
				under = _ints(_whole(sheets[ground], recs[0] if part == "" else recs[0][part], k, crop.size))
			for l in range(1, recs.size()):
				var key: Array = [l, part]
				if not sheets.has(key):
					continue
				var band := _ints(_whole(sheets[key], recs[l] if part == "" else recs[l][part], k, crop.size))
				for i in flat:
					if (band[i] >> 24) & 255 == 0:
						continue
					if (under[i] >> 24) & 255 != 0:
						sum.clash += 1
						continue
					under[i] = band[i]
					band[i] = 0
					sum.moved += 1
					changed[key] = true
					changed[ground] = true
				made[key].append(_from_ints(band, crop.size))
			made[ground].append(_from_ints(under, crop.size))
		print("ART2_FLAT_FRAME %s %d/%d" % [st, k + 1, n])
	print("ART2_FLAT_PIXELS %s %s %s" % [_type, st, str(sum)])
	if sum.clash > 0:
		push_error("%d flat pixels lie on a shadow pixel" % sum.clash)
	for key in changed:
		var name := String(recs[key[0]].file).get_file().get_basename()
		var rec := _emit(made[key], name + ("" if key[1] == "" else "_" + String(key[1])), st)
		for view in ["hall", "rooms"]:
			var to := _record(man.draws[view][st], name + ".png")
			if rec.is_empty() and key[1] == "":
				(man.draws[view][st].props as Array).erase(to)   # a band that held flat art only
			elif rec.is_empty():
				to.erase(key[1])
			else:
				var mine := rec.duplicate()
				mine.file = "%s_%s/%s" % [view, st, String(rec.file).get_file()]
				if key[1] == "":
					to.merge(mine, true)
				else:
					to[key[1]] = mine
			if rec.is_empty():
				DirAccess.remove_absolute(_out + "%s_%s/%s.png" % [view, st, name + ("" if key[1] == "" else "_" + String(key[1]))])


## The hall scene's faces, marks and people as K._render draws them, before the outline and without the shadow.
func _raw(S: Array):
	var cv = K.P.Canvas.new(K.CW, K.CH)
	M.render_z(cv, S, K.ORG, SEED)
	return cv


func _from_ints(px: PackedInt32Array, size: Vector2i):
	return _piece(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, px.to_byte_array()), Rect2i(Vector2i.ZERO, size))


## Packs a layer into the hall's directory and copies the sheet to the rooms'.
func _emit(frames: Array, name: String, st: String) -> Dictionary:
	for view in ["hall", "rooms"]:
		DirAccess.make_dir_recursive_absolute(_out + "%s_%s" % [view, st])
	var rec := _pack(frames, _out + "hall_%s/" % st, name, "hall_" + st, false)
	if not rec.is_empty():
		DirAccess.copy_absolute(_out + "hall_%s/%s.png" % [st, name], _out + "rooms_%s/%s.png" % [st, name])
	return rec


func _box_px(i: int) -> Vector2:
	return K.iso(SCAF_BOX[i & 1].x, SCAF_BOX[(i >> 1) & 1].y, SCAF_BOX[(i >> 2) & 1].z * M.ZP) - K.ORG


func _rgba(im: Image) -> Image:
	im.convert(Image.FORMAT_RGBA8)
	return im


func _ints(im: Image) -> PackedInt32Array:
	return im.get_data().to_int32_array()


# ================================================================== stage art (A52)
## The stage generators' own loops (g13_floor_<type>_stage.gd), built by the kit exactly as tools/art/g13_air_floors.gd builds them (K.build with the
## default seed, no layer split): the picked frames are cut to the preview crop, trimmed and packed in one sheet per loop. Nothing is redrawn.
const STAGE_AD_PASS := {"storage": {"dig": true, "fit": true}, "workshop": {"dig": true, "fit": true}, "security": {"dig": true, "fit": true}}   # A52: ad35 review 7 accepted Storage and Workshop, the orchestrator Security (2026-12-25); OWNER REVIEW PENDING
const STAGE_LOOPS := {"dig1": 128, "dig2": 128, "fit1": 64, "fit2": 64}


func _stage_script():
	return load("res://tools/art/g13_floor_%s_stage.gd" % _type)


func _stage_export() -> void:
	var view := _view_only
	var scr = _stage_script()
	var spec: Dictionary = scr.spec()   # reads --stage= and --view= from the command line
	K.set_canvas(spec)
	K._load_art()
	var n := int(spec.get("frames", 24))
	var crop: Rect2i = K.CROP
	var dir := _out + "%s_%s_%s/" % [_type, _stage, view]
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.make_dir_recursive_absolute(_out + "parts/")
	var frames: Array = []
	for k in _pick:
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = K.build(spec, float(k) / float(n))
		frames.append(_piece(r.img, crop))
		print("ART2_STAGE %s %s %s frame %d/%d ms=%d" % [_type, _stage, view, k, n, Time.get_ticks_msec() - t0])
	var rec := _pack(frames, dir, "frames", "%s_%s_%s" % [_type, _stage, view], false)
	rec["picked"] = _pick
	var org: Vector2 = K.ORG - Vector2(crop.position)
	var part := {"type": _type, "stage": _stage, "view": view, "draw": {"stem": String(spec.file), "loop": {"frames": _pick.size(), "of": n, "ms": 1000},
		"ground": rec}, "view_rec": {"canvas": [K.CW, K.CH], "crop": [crop.position.x, crop.position.y, crop.size.x, crop.size.y], "origin": [org.x, org.y], "hall": [K.W, K.D]}}
	var f := FileAccess.open(_out + "parts/%s_%s_%s.json" % [_type, _stage, view], FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "  ", true))
	f.close()
	print("ART2_STAGE_DONE %s %s %s picked=%s" % [_type, _stage, view, str(_pick)])


func _stage_merge() -> void:
	var man := {"group": "g13_floor_stages", "version": 1, "tile": [64, 32], "wall_height": 72, "hall_tiles": [20, 14], "ad_pass": STAGE_AD_PASS,
		"ad_note": "ad_pass is the art director's verdict per floor type and stage (A52). true: drawn in game, OWNER REVIEW PENDING. false: the view draws G12 _building props. Flip the flag only.",
		"stages": {"dig": ["dig1", "dig2"], "fit": ["fit1", "fit2"]},
		"progress": "the sim's fraction of the phase done picks the stage: below 0.5 the first, else the second; frames play at loop.ms per picked frame",
		"views": {}, "draws": {}}
	var d := DirAccess.open(_out + "parts/")
	for fn in d.get_files():
		if not fn.ends_with(".json"):
			continue
		var p = JSON.parse_string(FileAccess.get_file_as_string(_out + "parts/" + fn))
		var t: String = p.type
		if not man.views.has(t):
			man.views[t] = {}
			man.draws[t] = {}
		man.views[t][p.view] = p.view_rec
		if not man.draws[t].has(p.view):
			man.draws[t][p.view] = {}
		man.draws[t][p.view][p.stage] = p.draw
		if t in ["workshop", "security"]:   # these generators have ONE dig loop and ONE fit loop; the view picks the first / second loop by progress, so both names read the same sheet
			man.draws[t][p.view][p.stage + "1"] = p.draw
			man.draws[t][p.view][p.stage + "2"] = p.draw
	var f := FileAccess.open(_out + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  ", true))
	f.close()
	print("ART2_STAGE_MERGED")


func _stage_verify() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(_out + "manifest.json"))
	var bad := 0
	var checked := 0
	var missing := 0
	for view in man.draws[_type]:
		for stg in man.draws[_type][view]:
			if _type == "workshop" and (stg == "dig2" or stg == "fit2"):
				continue   # the same sheet as dig1 / fit1 (see _stage_merge): checked once, under the generator's own loop name
			var src: String = String(stg).trim_suffix("1") if _type == "workshop" else String(stg)   # workshop loops are floor_workshop_dig_* / _fit_*
			var g: Dictionary = man.draws[_type][view][stg].ground
			var sheet := Image.load_from_file(_out + String(g.file))
			var crop: Array = man.views[_type][view].crop
			for i in (g.picked as Array).size():
				var k := int(g.picked[i])
				var acc: Image = null
				for a in _accepted:
					var path := "%s/frames/floor_%s_%s_%s_f%02d.png" % [a, _type, src, view, k]
					if FileAccess.file_exists(path):
						acc = Image.load_from_file(path)
						break
				if acc == null:
					missing += 1
					print("STAGE_NO_ACCEPTED %s %s f%d" % [src, view, k])
					continue
				var want := acc.get_region(Rect2i(int(crop[0]), int(crop[1]), int(crop[2]), int(crop[3])))
				var cw := int(g.cell[0])
				var ch := int(g.cell[1])
				var cols := int(g.cols)
				var cell := sheet.get_region(Rect2i((i % cols) * cw, (i / cols) * ch, cw, ch))
				var got := Image.create(int(crop[2]), int(crop[3]), false, Image.FORMAT_RGBA8)
				got.blit_rect(cell, Rect2i(0, 0, cw, ch), Vector2i(int(g.pos[0]), int(g.pos[1])))
				want.convert(Image.FORMAT_RGBA8)
				var d := _count_diff(want, got)
				checked += 1
				bad += d
				print("STAGE_VERIFY %s %s f%d differ_px=%d" % [src, view, k, d])
	print("STAGE_VERIFY_RESULT checked=%d no_accepted=%d differ_px=%d" % [checked, missing, bad])
