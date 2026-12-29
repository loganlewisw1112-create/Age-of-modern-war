extends SceneTree
## G13 slice 7: the visible package kits of the 28 vehicles that show them, as pictures of their own on top of the approved sheets.
## The vehicle is built from the model of the sheet the game loads, in the pose of the frame, and stands in the depth picture as a hold-out:
## only kit pixels nothing nearer covers are kept.  docs/g13/packages/README.md says how the game puts them together.
##   godot --headless --path . -s tools/art/g13_packages.gd -- [--ids=a,b] [--packs=plates,slat] [--out=<abs dir>]
## Without --out the pictures go to assets/art/g13_packages/. Existing entries of other vehicles stay in the manifest.
const H = preload("res://tools/art/g13_packages_hull.gd")
const K = preload("res://tools/art/g13_packages_kits.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const PACKS := ["plates", "slat", "mast", "cage", "nose"]
const TOL := 0.8            # px at 1x a kit point may stand off its place on the hull before the frame gets a picture of its own
const MASK_TOL := 10        # kit pixels at 1x that may be covered differently before the frame gets a picture of its own
const PAD := 2
## Pose keys that move neither hull nor anything that can stand in front of a kit.
const QUIET := ["D", "t", "exh", "move", "ph", "cyc", "idle", "bump", "sway", "flash", "smoke", "fire", "kick", "rec", "hp", "hb", "hr", "steer", "turn", "damaged", "work",
	"scan", "base", "px", "pitch", "roll", "yaw", "lift", "bare", "puff", "beacon", "pose"]
## Metres the kit is drawn nearer to the camera than it stands (depth only, its place on the screen stays): plates bolted 5 cm off the hull would
## else be broken through by rivets, handles and the hull's own edges, and in other places at each picture size.
const FRONT := 0.12
const NEAR := 0.3           # metres: a part of the vehicle this much nearer than the kit must stay in front of it
const PATCH_MAX := 3        # a frame may use another frame's column only while no more pixels than this are wrong in patches two pixels wide ...
const THIN_MAX := 0.1       # ... and no larger share of the kit in strips one pixel wide
const RAISE := [["up_0", 0.0], ["up_1", 0.34], ["up_2", 0.68], ["up_3", 1.0]]


func _init() -> void:
	var out := ""
	var ids: Array = H.ARMOURED + H.TRUCKS
	var packs: Array = PACKS
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		if s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--ids="):
			ids = Array(s.substr(6).split(","))
		elif s.begins_with("--packs="):
			packs = Array(s.substr(8).split(","))
	if out == "":
		out = ProjectSettings.globalize_path("res://assets/art/g13_packages")
	DirAccess.make_dir_recursive_absolute(out)
	var man := {}
	if FileAccess.file_exists(out + "/manifest.json"):
		man = JSON.parse_string(FileAccess.get_file_as_string(out + "/manifest.json")).packs13
	for id in ids:
		var h = H.new(String(id))
		var q: float = h.align()
		if q < 0.98:
			print("PACKS_FAIL %s: the model does not match the sheet in use (%.3f of the pixels equal)" % [id, q])
			continue
		var S0: Array = h.body(h.pose("idle"), 0, 1.0)
		for pk in packs:
			if not K.has(String(id), String(pk)):
				continue
			var t0 := Time.get_ticks_msec()
			var gs: Array = K.groups(String(id), String(pk))
			var e := {}
			if H.SPLIT.has(id):       # hull and turret are drawn apart: a picture for each
				if gs.has("h"):
					e = _sheet(h, String(pk), S0, "h", out, "%s_%s" % [id, pk])
				if gs.has("t"):
					var et := _sheet(h, String(pk), S0, "t", out, "%s_%s_tur" % [id, pk])
					if e.is_empty():
						e = {"of": et.of, "nf": et.nf}
					e["turret"] = et
			else:
				e = _sheet(h, String(pk), S0, "", out, "%s_%s" % [id, pk])
			man["%s|%s" % [id, pk]] = e
			print("PACKS %s|%s cell=%s cols=%s %s %.0fs" % [id, pk, str([e.get("fw"), e.get("fh")]), str(e.get("cols")),
				"turret %s cols=%s" % [str([e.turret.fw, e.turret.fh]), str(e.turret.cols)] if e.has("turret") else "", (Time.get_ticks_msec() - t0) / 1000.0])
	var f := FileAccess.open(out + "/manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"packs13": man}, "\t"))
	f.close()
	quit(0)


## State of the kit itself in a frame, as text: frames with another state never share a picture.
static func _state(pk: String, a: Dictionary) -> Dictionary:
	return {"fold": 1.0} if pk == "slat" and float(a.get("pan", 0.0)) > 0.0 else {}


## The frames the kit is laid over: [[name, pose], ...] of the vehicle's sheet, or of its turret's.
static func frames_of(h, part: String) -> Array:
	var frames: Array = []
	if part == "t":
		var es: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.dir + "manifest.json")).vehicles[h.id + "_tur"]
		for nm in es.frames:
			frames.append([String(nm), {"only": 1.0}])
		return frames
	# a hull whose turret or roof gun is a picture of its own (turret13.gd, apc_gun7.gd) is drawn in its column without it
	var bare: Dictionary = ((h.e.get("anim61", {}) as Dictionary).get("turret13", {}) as Dictionary).get("bare", {})
	for nm in h.e.frames:
		frames.append([String(nm), h.pose(String(bare.get(nm, nm)))])
	return frames


## The kit's own corner points, [those on the hull, those on the turret], to follow both through the frames.
static func points(h, pk: String, S0: Array, part: String) -> Array:
	var pts := [PackedVector3Array(), PackedVector3Array()]
	var I := M.pose(Vector2.ZERO, 0.0)
	for g: String in K.groups(h.id, pk):
		if part != "" and g != part:
			continue
		var S: Array = []
		K.build(S, h.id, pk, I, I, S0, 1.0, {}, g)
		for p in S:
			for fc in p.f:
				for v: Vector3 in fc.w:
					pts[1 if g == "t" else 0].append(v)
	return pts


## One picture sheet: 8 rows, a column for every way the kit is seen; frames map to columns and offsets.
static func _sheet(h, pk: String, S0: Array, part: String, out: String, name: String) -> Dictionary:
	var tur := part == "t"
	var frames := frames_of(h, part)
	var of := String(h.id) + ("_tur" if tur else "")
	var pts := points(h, pk, S0, part)
	var cols: Array = []        # [pose, state, kit points per row, visible kit pixels per row, frame name]
	var fcol: Array = []
	var off: Array = []
	var off2: Array = []
	var skip: Array = []
	for r in 8:
		off.append([])
		off2.append([])
	var worst := 0.0
	var worst_at := ""
	for fr in frames:
		var a: Dictionary = fr[1]
		if String(fr[0]) == "hulk":
			skip.append(fr[0])
		var st := _state(pk, a)
		var loud := false
		for k in a:
			if not QUIET.has(k) and k != "only" and absf(float(a[k]) if a[k] is float or a[k] is int else 1.0) > 0.0:
				loud = true
		var sp: Array = []
		for r in 8:
			sp.append(_screen(h, a, r, pts, tur))
		var hit := -1
		var ho: Array = []
		var he := 0.0
		var near: Array = []       # kit pixels that may be drawn and those that must be, per row
		var must: Array = []
		for ci in cols.size():
			if str(cols[ci][1]) != str(st):
				continue
			var err := 0.0
			var os: Array = []
			for r in 8:
				var d := _delta(sp[r], cols[ci][2][r])
				var o1 := (d[0] as Vector2).round()
				os.append([o1, ((d[0] as Vector2) * 2.0).round()])
				err = maxf(err, maxf(absf(d[0].x - o1.x) + d[1].x, absf(d[0].y - o1.y) + d[1].y))
			if err > TOL:
				continue
			if loud or bool(cols[ci][5]):
				var df := 0
				for r in 8:
					df = maxi(df, _mask_diff(_mask(h, pk, S0, part, a, st, r), cols[ci][3][r], os[r][0]))
				if df > MASK_TOL:
					continue
			if near.is_empty():
				for r in 8:
					near.append(_mask(h, pk, S0, part, a, st, r, NEAR))
					must.append(_mask(h, pk, S0, part, a, st, r, -NEAR))
			var fits := true
			for r in 8:
				if not (cols[ci][6] as Dictionary).has(r):
					cols[ci][6][r] = _solid(_picture(h, pk, S0, part, cols[ci][0], cols[ci][1], r, 1))
				var own: Array = cols[ci][6][r]
				var laid := [own[0], own[1] + Vector2i(os[r][0]), own[2]]
				for m: Vector2 in [_miss(laid, near[r]), _lack(h, pk, S0, part, a, st, r, must[r], laid, THIN_MAX)]:
					fits = fits and m.x <= PATCH_MAX and m.y <= THIN_MAX
				if not fits:
					break
			if not fits:
				continue
			hit = ci
			ho = os
			he = err
			break
		if hit < 0:
			hit = cols.size()
			var ms: Array = []
			for r in 8:
				ms.append(_mask(h, pk, S0, part, a, st, r))
				ho.append([Vector2.ZERO, Vector2.ZERO])
			cols.append([a, st, sp, ms, fr[0], loud, {}])
		if he > worst:
			worst = he
			worst_at = String(fr[0])
		fcol.append(hit)
		for r in 8:
			off[r].append([int(ho[r][0].x), int(ho[r][0].y)])
			off2[r].append([int(ho[r][1].x), int(ho[r][1].y)])
	var cpose: Array = cols.map(func(c): return [c[0], c[1], c[4]])
	var raise := {}
	if pk == "mast":       # the mast going up: over the standing picture
		for x in RAISE:
			if float(x[1]) > 0.0:
				raise[x[0]] = cpose.size()
				cpose.append([frames[0][1], {"up": x[1]}, x[0]])
	# the cell: everything of the kit in every column and row. A picture is [image, its corner from the drawing point in px of its density]
	var box := Rect2i(0, 0, 1, 1)
	var pics := {}
	for hk: int in [1, 2]:
		for ci in cpose.size():
			for r in 8:
				var im := _picture(h, pk, S0, part, cpose[ci][0], cpose[ci][1], r, hk)
				pics["%d %d %d" % [hk, ci, r]] = im
				var ur: Rect2i = im[0].get_used_rect()
				if ur.size.x > 0:
					ur.position += im[1]
					box = box.merge(Rect2i(Vector2i((Vector2(ur.position) / hk).floor()), Vector2i.ONE).merge(Rect2i(Vector2i((Vector2(ur.end) / hk).ceil()) - Vector2i.ONE, Vector2i.ONE)))
	box = box.grow(PAD)
	for hk: int in [1, 2]:
		var cs := box.size * hk
		var sh := Image.create(cs.x * cpose.size(), cs.y * 8, false, Image.FORMAT_RGBA8)
		for ci in cpose.size():
			for r in 8:
				var im: Array = pics["%d %d %d" % [hk, ci, r]]
				var ur: Rect2i = im[0].get_used_rect()
				sh.blit_rect(im[0], ur, Vector2i(ci, r) * cs + im[1] + ur.position - box.position * hk)
		sh.save_png("%s/%s%s.png" % [out, name, "" if hk == 1 else "_2x"])
	print("  %s worst stand-off %.2f px at 1x (%s), columns %s" % [name, worst, worst_at, str(cpose.map(func(c): return c[2]))])
	var res := {"file": name + ".png", "hd_file": name + "_2x.png", "fw": box.size.x, "fh": box.size.y, "pivot": [-box.position.x, -box.position.y],
		"of": of, "nf": frames.size(), "cols": cpose.size(), "col": fcol, "off": off, "off2": off2, "skip": skip, "order": [0, 0, 0, 0, 0, 0, 0, 0], "worst_px": snappedf(worst, 0.01)}
	if not raise.is_empty():
		res["raise"] = raise
	return res


## The kit's transforms in pose a: [hull, turret]. The turret picture of its own stands with its ring on the drawing point.
static func _tf(h, a: Dictionary, r: int, tur: bool, o: Vector2) -> Array:
	if tur:
		var T := M.sub(M.pose(o, H.V7.row_yaw(r)), -(H.W14.RING[h.id] as Vector3))
		return [T, T]
	return [h.hull_t(a, r, o), h.turret_t(a, r, o)]


static func _screen(h, a: Dictionary, r: int, pts: Array, tur: bool) -> PackedVector2Array:
	var T := _tf(h, a, r, tur, Vector2.ZERO)
	var sh: Vector2 = h.shift(a, r)
	var o := PackedVector2Array()
	for g in 2:
		for v: Vector3 in pts[g]:
			o.append(M.scr_w(sh, M.wm(T[g], v)))
	return o


## [middle shift, half of its spread] between two sets of points on the screen.
static func _delta(p: PackedVector2Array, q: PackedVector2Array) -> Array:
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	for i in p.size():
		var d := p[i] - q[i]
		lo = lo.min(d)
		hi = hi.max(d)
	return [(lo + hi) * 0.5, (hi - lo) * 0.5]


## The vehicle in pose a with its kit, drawn on a canvas just large enough for the kit: [canvas, object ids, corner from the drawing point].
## push: metres the kit is brought nearer to the camera (its place on the screen stays), for the check.
static func _canvas(h, pk: String, S0: Array, part: String, a: Dictionary, st: Dictionary, r: int, hk: int, push := 0.0) -> Array:
	var od: Vector2 = Vector2.ZERO if part == "t" else ((h.off as Vector2) + h.shift(a, r)) * hk
	var S: Array = []
	var T := _tf(h, a, r, part == "t", Vector2.ZERO)
	K.build(S, h.id, pk, T[0], T[1], S0, float(hk), st, part)
	if hk != 1:
		H.RB._scale(S, float(hk))
	_push(S, M.VIEW * (push + FRONT) * hk)
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	for p in S:
		for fc in p.f:
			for v: Vector3 in fc.w:
				var q := M.scr_w(Vector2.ZERO, v)
				lo = lo.min(q)
				hi = hi.max(q)
	var at := Vector2i((lo + od).floor()) - Vector2i(6, 6)
	var size := Vector2i((hi + od).ceil()) + Vector2i(7, 7) - at
	var o := od - Vector2(at)
	var B: Array = h.body(a, r, float(hk), o)
	B.append_array(S)
	var cv = P.Canvas.new(size.x, size.y)
	M.render_z(cv, B, o, h.seed)
	return [cv, M._ids.duplicate(), at, size]      # the next drawing writes over M._ids


static func _push(S: Array, d: Vector3) -> void:
	for p in S:
		p.sum += d * float(p.n)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] += d
			fc.w = w
			fc.c += d
		for x in p.dec:
			for k in ["a", "b"]:
				if x.has(k):
					x[k] += d
			if x.has("w"):
				var dw: PackedVector3Array = x.w
				for i in dw.size():
					dw[i] += d
				x.w = dw


## The visible kit alone: [picture, corner]. Its own dark outline is added where it stands over open ground, and a soft shade under its edges
## on the vehicle.
static func _picture(h, pk: String, S0: Array, part: String, a: Dictionary, st: Dictionary, r: int, hk: int) -> Array:
	var c := _canvas(h, pk, S0, part, a, st, r, hk)
	var size: Vector2i = c[3]
	var img: Image = c[0].img
	var ids: PackedInt32Array = c[1].duplicate()
	if hk == 1:       # both sizes show the same kit, and at a grazing edge the hi-def picture is the truer one
		_seen_in_other(ids, c, _canvas(h, pk, S0, part, a, st, r, 2), 2)
	elif pk == "plates":       # not for bars: thinner than a normal pixel, they are rightly seen in the larger picture alone
		_seen_in_other(ids, c, _canvas(h, pk, S0, part, a, st, r, 1), 1)
	var free := img.duplicate() as Image
	C.selout(c[0])
	if hk > 1:
		C.selout(c[0])
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var shade := 0.0 if pk == "cage" else 0.32
	for y in range(2, size.y - 2):
		for x in range(2, size.x - 2):
			var i := y * size.x + x
			if ids[i] == K.OBJ:
				var q := img.get_pixel(x, y)
				q.a = 1.0
				out.set_pixel(x, y, q)
			elif ids[i] < 0 and free.get_pixel(x, y).a < 0.6:
				var near := false
				for d in range(1, hk + 1):
					if ids[i - d] == K.OBJ or ids[i + d] == K.OBJ or ids[i - d * size.x] == K.OBJ or ids[i + d * size.x] == K.OBJ:
						near = true
				if near and img.get_pixel(x, y).a >= 0.6:
					out.set_pixel(x, y, img.get_pixel(x, y))
			elif shade > 0.0 and (ids[i - size.x] == K.OBJ or ids[i - 1] == K.OBJ):
				out.set_pixel(x, y, Color(0.05, 0.06, 0.06, shade))
	return [out, c[2]]


## Takes from a picture the kit pixels of which the picture of the other size (hk2) shows nothing: a far edge a few centimetres behind a
## roof peeks over it as a bar at one size and is gone at the other.
static func _seen_in_other(ids: PackedInt32Array, c: Array, c2: Array, hk2: int) -> void:
	var size: Vector2i = c[3]
	var size2: Vector2i = c2[3]
	var at: Vector2i = c[2]
	var at2: Vector2i = c2[2]
	for y in size.y:
		for x in size.x:
			if ids[y * size.x + x] != K.OBJ:
				continue
			var seen := false
			var p := at + Vector2i(x, y)
			for dy in range(-1, 3) if hk2 == 2 else range(-1, 2):
				for dx in range(-1, 3) if hk2 == 2 else range(-1, 2):
					var q := p * 2 if hk2 == 2 else Vector2i((Vector2(p) * 0.5).floor())
					var t := q + Vector2i(dx, dy) - at2
					if t.x >= 0 and t.y >= 0 and t.x < size2.x and t.y < size2.y and c2[1][t.y * size2.x + t.x] == K.OBJ:
						seen = true
			if not seen:
				ids[y * size.x + x] = K.OBJ + 1


## Visible kit pixels at 1x: [bytes, corner, size].
static func _mask(h, pk: String, S0: Array, part: String, a: Dictionary, st: Dictionary, r: int, push := 0.0) -> Array:
	var c := _canvas(h, pk, S0, part, a, st, r, 1, push)
	var o := PackedByteArray()
	o.resize(c[1].size())
	for i in o.size():
		o[i] = 1 if c[1][i] == K.OBJ else 0
	return [o, c[2], c[3]]


## Solid pixels of a finished 1x picture, its dark outline included: [bytes, corner, size].
static func _solid(p: Array) -> Array:
	var im: Image = p[0]
	var px := im.get_data()
	var o := PackedByteArray()
	o.resize(im.get_width() * im.get_height())
	for i in o.size():
		o[i] = 1 if px[i * 4 + 3] > 250 else 0
	return [o, p[1], im.get_size()]


## Pixels of p that have no pixel of q within one pixel: x = those in patches at least two pixels wide and two high, y = all of them as a share of p.
## A column used for a second frame may stand up to one pixel off (swim), which leaves strips one pixel wide along the kit's edges and nothing thicker;
## how many pixels such a strip counts only tells how long the vehicle is.
static func _miss(p: Array, q: Array) -> Vector2:
	var ps: Vector2i = p[2]
	var qs: Vector2i = q[2]
	var g: Vector2i = p[1] - q[1]
	var m := PackedByteArray()
	m.resize(ps.x * ps.y)
	var solid := 0
	var n := 0
	for y in ps.y:
		for x in ps.x:
			if p[0][y * ps.x + x] == 0:
				continue
			solid += 1
			var ok := false
			for e: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var t := Vector2i(x, y) + g + e
				if t.x >= 0 and t.y >= 0 and t.x < qs.x and t.y < qs.y and q[0][t.y * qs.x + t.x] == 1:
					ok = true
					break
			if not ok:
				m[y * ps.x + x] = 1
				n += 1
	var thick := {}
	for y in ps.y - 1:
		for x in ps.x - 1:
			var i := y * ps.x + x
			if m[i] + m[i + 1] + m[i + ps.x] + m[i + ps.x + 1] == 4:
				for k in [i, i + 1, i + ps.x, i + ps.x + 1]:
					thick[k] = 1
	return Vector2(thick.size(), float(n) / maxf(solid, 60.0))


## What the picture laid as `here` lacks of the kit in pose a, as _miss: must = the kit pixels clearly in front of the vehicle (_mask with -NEAR).
## The strips one pixel wide (y) are counted among those pixels only that the hi-def drawing of the pose shows too, at least half of the four:
## the normal picture leaves the others out. That drawing is slow and left out where the strips cannot come to more than y_ok anyhow.
static func _lack(h, pk: String, S0: Array, part: String, a: Dictionary, st: Dictionary, r: int, must: Array, here: Array, y_ok: float) -> Vector2:
	var m := _miss(must, here)
	if m.y * maxf((must[0] as PackedByteArray).count(1), 60.0) / 60.0 <= y_ok:
		return Vector2(m.x, minf(m.y, y_ok))
	var c := _canvas(h, pk, S0, part, a, st, r, 2)
	var size: Vector2i = must[2]
	var size2: Vector2i = c[3]
	var o: PackedByteArray = must[0].duplicate()
	for i in o.size():
		if o[i] == 0:
			continue
		var t: Vector2i = (must[1] + Vector2i(i % size.x, i / size.x)) * 2 - c[2]
		var n := 0
		for e: Vector2i in [t, t + Vector2i(1, 0), t + Vector2i(0, 1), t + Vector2i(1, 1)]:
			if e.x >= 0 and e.y >= 0 and e.x < size2.x and e.y < size2.y and c[1][e.y * size2.x + e.x] == K.OBJ:
				n += 1
		if n < 2:
			o[i] = 0
	return Vector2(m.x, _miss([o, must[1], size], here).y)


## Kit pixels seen in one of two masks only when the second is shifted by d (the larger of both ways; edges of one pixel are allowed for).
static func _mask_diff(p: Array, q: Array, d: Vector2) -> int:
	return maxi(_mask_miss(p, q, Vector2i(d)), _mask_miss(q, p, -Vector2i(d)))


static func _mask_miss(p: Array, q: Array, d: Vector2i) -> int:
	var n := 0
	var ps: Vector2i = p[2]
	var qs: Vector2i = q[2]
	var g: Vector2i = p[1] - q[1] - d
	for y in ps.y:
		for x in ps.x:
			if p[0][y * ps.x + x] == 0:
				continue
			var ok := false
			for e: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var t := Vector2i(x, y) + g + e
				if t.x >= 0 and t.y >= 0 and t.x < qs.x and t.y < qs.y and q[0][t.y * qs.x + t.x] == 1:
					ok = true
					break
			if not ok:
				n += 1
	return n
