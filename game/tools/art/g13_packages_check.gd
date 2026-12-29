extends SceneTree
## G13 slice 7: checks the finished kits in assets/art/g13_packages against the vehicles.
##   godot --headless --path . -s tools/art/g13_packages_check.gd -- [--ids=a,b] [--src=<abs dir>]
## 1 every vehicle and kit of the contract is there in both sizes, 2 nothing touches the edge of its cell, 3 for every frame and facing the kit as the
## game lays it (picture on disk, column and offset of the manifest) is compared with the vehicle and kit drawn together in that very pose:
##   swim = how far a kit point stands from its place on the hull, over = kit pixels lying over a part of the vehicle that is clearly
##   nearer (NEAR; 1 px of slack), lost = kit pixels clearly in front of the vehicle that are missing, hd = pixels in which the hi-def picture differs from the normal one, all at 1x.
##   over, lost and hd count patches at least two pixels wide and high; thin = everything else beyond the slack, strips one pixel wide, as a share of the kit;
##   what must be there counts for thin only where the hi-def drawing of that pose shows it too, at least half of its four pixels (rule of 2026-12-28).
##   gap = kit pixels missing from a column in the very pose it was drawn from, either size against a fresh drawing, without slack, in patches of 2 x 2, at 1x
##   (the slack of the others hides a gap of two pixels inside a kit). Pixels only one of the sizes shows are left out.
##   OLD_COUNT = old/new: the pixel counts of the first rule (every pixel beyond the slack, limit 14) beside today's; printed, decides nothing.
##   seat = how far the kit moves against the vehicle's own surface under it (middle value of many points, over all frames): the kit may only
##   follow the part it is bolted to. A kit on the hull is held against hull parts only, never against the turning turret above it;
##   "rests on a turning part" = the feet of a hull kit (its lowest 10 cm) stand on the turret and not on the hull.
## 4 the pose itself is held against the live sheet: model = the smallest share of a live frame's pixels the model hits. 5 no channel over 200.
const G = preload("res://tools/art/g13_packages.gd")
const H = G.H
const K = G.K
const FRONT := ["mbt", "ifv", "a_old_tank", "a_laser_tank", "g71_hunter_tank", "a_apc", "g7_cn_strike_apc", "g7_op_tactical_apc"]
const OVER_MAX := 6
const THIN_MAX := 0.12
const SWIM_MAX := 1.0
const MODEL_MIN := 0.9
const TONE_MAX := 200
const SEAT_MAX := 0.5
const REST_MAX := 0.3        # metres the feet of a hull kit may be nearer to a turning part than to the hull (middle value)
const NEAR := G.NEAR           # metres: closer together than this, kit and hull may win a pixel either way without anything looking wrong


func _init() -> void:
	var src := ProjectSettings.globalize_path("res://assets/art/g13_packages")
	var ids: Array = H.ARMOURED + H.TRUCKS
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		if s.begins_with("--ids="):
			ids = Array(s.substr(6).split(","))
		elif s.begins_with("--src="):
			src = s.substr(6)
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/manifest.json")).packs13
	var bad := 0
	var bytes := 0
	var n := 0
	var top := [0.0, "", 0, ""]
	for id: String in ids:
		var want: Array = ["plates"]
		if H.ARMOURED.has(id):
			want += ["slat", "mast", "cage"] + (["nose"] if FRONT.has(id) else [])
		var h = H.new(id)
		var fit: float = h.align()
		var mt := [fit, "idle"]
		var bare: Dictionary = ((h.e.get("anim61", {}) as Dictionary).get("turret13", {}) as Dictionary).get("bare", {})
		for nm in h.e.frames:
			if bare.has(nm):       # never drawn: the hull stands in its column without a turret or roof gun
				continue
			if String(nm) in ["hulk", "wreck"] or String(nm) == "damaged" and h.src != "lane":       # burnt or scorched after drawing
				continue
			for r in [1, 6]:
				var q: float = h.match_live(String(nm), r)
				if q < float(mt[0]):
					mt = [q, "%s row %d" % [nm, r]]
		var fits: bool = fit >= 0.98 and float(mt[0]) >= MODEL_MIN
		bad += 0 if fits else 1
		print("%s %s frames=%d model standing=%.3f worst=%.3f (%s)" % ["ok  " if fits else "BAD ", id, (h.e.frames as Array).size(), fit, mt[0], mt[1]])
		var S0: Array = h.body(h.pose("idle"), 0, 1.0)
		for pk: String in want:
			var e = man.get("%s|%s" % [id, pk])
			if e == null:
				print("PACKS_CHECK_FAIL %s|%s is missing" % [id, pk])
				bad += 1
				continue
			n += 1
			for part in ([["h", e], ["t", e.get("turret")]] if H.SPLIT.has(id) else [["", e]]):
				if not (part[1] is Dictionary) or not (part[1] as Dictionary).has("file"):
					continue
				var r := _one(h, pk, S0, String(part[0]), part[1], src)
				bytes += int(r.bytes)
				if float(r.swim) > float(top[0]):
					top[0] = r.swim
					top[1] = "%s|%s %s" % [id, pk, r.swim_at]
				if int(r.over) > int(top[2]):
					top[2] = r.over
					top[3] = "%s|%s %s" % [id, pk, r.over_at]
				var ok: bool = String(r.err) == "" and float(r.swim) <= SWIM_MAX and float(r.seat) <= SEAT_MAX and int(r.over) <= OVER_MAX and int(r.lost) <= OVER_MAX and int(r.hd) <= OVER_MAX and int(r.gap) <= OVER_MAX and float(r.thin) <= THIN_MAX
				bad += 0 if ok else 1
				print("%s %s|%s%s cols=%d swim=%.2f (%s) seat=%.2f (%s) over=%d (%s) lost=%d (%s) hd=%d (%s) gap=%d (%s) thin=%.1f%% (%s) max=%d %d kB %s" % ["ok  " if ok else "BAD ", id, pk, " turret" if part[0] == "t" else "", int(part[1].cols),
					r.swim, r.swim_at, r.seat, r.seat_at, r.over, r.over_at, r.lost, r.lost_at, r.hd, r.hd_at, r.gap, r.gap_at, 100.0 * float(r.thin), r.thin_at, r.tone, int(r.bytes) / 1024, r.err])
				print("OLD_COUNT %s|%s%s over=%d/%d lost=%d/%d hd=%d/%d" % [id, pk, " turret" if part[0] == "t" else "", r.old_over, r.over, r.old_lost, r.lost, r.old_hd, r.hd])
	print("PACKS_CHECK kits=%d faults=%d worst swim %.2f px (%s), worst over %d px (%s), %.2f MB on disk" % [n, bad, top[0], top[1], top[2], top[3], bytes / 1048576.0])
	quit(1 if bad > 0 else 0)


static func _one(h, pk: String, S0: Array, part: String, e: Dictionary, src: String) -> Dictionary:
	var o := {"err": "", "swim": 0.0, "swim_at": "", "seat": 0.0, "seat_at": "", "over": 0, "over_at": "", "lost": 0, "lost_at": "", "hd": 0, "hd_at": "", "gap": 0, "gap_at": "", "thin": 0.0, "thin_at": "", "tone": 0, "bytes": 0, "old_over": 0, "old_lost": 0, "old_hd": 0}
	var cs := Vector2i(int(e.fw), int(e.fh))
	var im: Image
	var im2: Image
	for hk: int in [1, 2]:
		var p: String = src + "/" + String(e.file if hk == 1 else e.hd_file)
		if not FileAccess.file_exists(p):
			o.err += "no file %s; " % p.get_file()
			return o
		o.bytes += FileAccess.get_file_as_bytes(p).size()
		var i := Image.load_from_file(p)
		if i.get_size() != Vector2i(cs.x * int(e.cols), cs.y * 8) * hk:
			o.err += "size of %s; " % p.get_file()
		for c in int(e.cols):
			for r in 8:
				var ur := i.get_region(Rect2i(Vector2i(c, r) * cs * hk, cs * hk)).get_used_rect()
				if ur.size.x == 0:
					var fl1: Array = G.frames_of(h, part)      # wholly behind a nearer part (a lowered mast behind the laser): then the drawn pose must show nothing either
					var a1: Dictionary = fl1[0][1]
					var s1: Dictionary = {}
					for x in G.RAISE:
						if int((e.get("raise", {}) as Dictionary).get(x[0], -1)) == c:
							s1 = {"up": x[1]}
					if s1.is_empty():
						for fi in fl1.size():
							if int(e.col[fi]) == c:
								a1 = fl1[fi][1]
								break
						s1 = G._state(pk, a1)
					if (G._mask(h, pk, S0, part, a1, s1, r)[0] as PackedByteArray).count(1) > 3:
						o.err += "empty cell %d,%d; " % [c, r]
				elif ur.position.x < 1 or ur.position.y < 1 or ur.end.x > cs.x * hk - 1 or ur.end.y > cs.y * hk - 1:
					o.err += "cell edge %d,%d; " % [c, r]
		var raw := i.get_data()
		for k in range(0, raw.size(), 4):
			if raw[k + 3] > 0:
				o.tone = maxi(o.tone, maxi(raw[k], maxi(raw[k + 1], raw[k + 2])))
		if hk == 1:
			im = i
		else:
			im2 = i
	if int(o.tone) > TONE_MAX:
		o.err += "too bright; "
	var fl: Array = G.frames_of(h, part)
	if fl.size() != int(e.nf) or (e.col as Array).size() != fl.size():
		o.err += "frame count; "
		return o
	var piv := Vector2i(int(e.pivot[0]), int(e.pivot[1]))
	for c in int(e.cols):
		for r in 8:
			var a := _bytes(im, Vector2i(c, r), cs, 1)
			var b := _bytes(im2, Vector2i(c, r), cs, 2)
			var d1 := G._miss([a, -piv, cs], [b, -piv, cs])
			# the other way only where all four hi-def pixels are solid: a rim thinner than half a pixel is rightly seen in the larger picture alone
			var d2 := G._miss([_bytes(im2, Vector2i(c, r), cs, 2, 4), -piv, cs], [a, -piv, cs])
			o.thin = maxf(o.thin, maxf(d1.y, d2.y))
			o.old_hd = maxi(o.old_hd, G._mask_diff([a, -piv, cs], [_bytes(im2, Vector2i(c, r), cs, 2), -piv, cs], Vector2.ZERO))
			if maxi(int(d1.x), int(d2.x)) > int(o.hd):
				o.hd = maxi(int(d1.x), int(d2.x))
				o.hd_at = "column %d row %d" % [c, r]
	for x in G.RAISE:       # the mast going up, over the standing vehicle
		if (e.get("raise", {}) as Dictionary).has(x[0]):
			for r in 8:
				_laid(o, h, pk, S0, part, fl0(h, part), {"up": x[1]}, r, [_bytes(im, Vector2i(int(e.raise[x[0]]), r), cs, 1), -piv, cs], "%s row %d" % [x[0], r])
	var pts: Array = G.points(h, pk, S0, part)
	if part != "t":
		_seat(o, h, S0, pts, fl)
	var rep := {}
	for fi in fl.size():       # the frame each column was drawn from is the first that uses it
		if not rep.has(int(e.col[fi])):
			rep[int(e.col[fi])] = fl[fi][1]
	_gap(o, h, pk, S0, part, e, im, im2, rep, fl0(h, part))
	for fi in fl.size():
		var ci := int(e.col[fi])
		for r in 8:
			var d := G._delta(G._screen(h, fl[fi][1], r, pts, part == "t"), G._screen(h, rep[ci], r, pts, part == "t"))
			var of := Vector2(float(e.off[r][fi][0]), float(e.off[r][fi][1]))
			var of2 := Vector2(float(e.off2[r][fi][0]), float(e.off2[r][fi][1])) * 0.5
			var sw := maxf(maxf(absf(d[0].x - of.x), absf(d[0].x - of2.x)) + d[1].x, maxf(absf(d[0].y - of.y), absf(d[0].y - of2.y)) + d[1].y)
			if sw > float(o.swim):
				o.swim = sw
				o.swim_at = "%s row %d" % [fl[fi][0], r]
			_laid(o, h, pk, S0, part, fl[fi][1], G._state(pk, fl[fi][1]), r, [_bytes(im, Vector2i(ci, r), cs, 1), Vector2i(of) - piv, cs], "%s row %d" % [fl[fi][0], r])
	return o


## Every column in the pose it was drawn from, against a fresh drawing of both sizes: what is missing in patches of 2 x 2.
static func _gap(o: Dictionary, h, pk: String, S0: Array, part: String, e: Dictionary, im: Image, im2: Image, rep: Dictionary, a0: Dictionary) -> void:
	var up := {}
	for x in G.RAISE:
		if (e.get("raise", {}) as Dictionary).has(x[0]):
			up[int(e.raise[x[0]])] = {"up": x[1]}
	var cs := Vector2i(int(e.fw), int(e.fh))
	var piv := Vector2i(int(e.pivot[0]), int(e.pivot[1]))
	for c in int(e.cols):
		var a: Dictionary = rep.get(c, a0)
		var st: Dictionary = up.get(c, G._state(pk, a))
		for r in 8:
			var d := [G._canvas(h, pk, S0, part, a, st, r, 1), G._canvas(h, pk, S0, part, a, st, r, 2)]
			for hk: int in [1, 2]:
				var px := (im if hk == 1 else im2).get_region(Rect2i(Vector2i(c, r) * cs * hk, cs * hk)).get_data()
				var size: Vector2i = d[hk - 1][3]
				var m := {}
				for i in size.x * size.y:
					if d[hk - 1][1][i] != K.OBJ:
						continue
					var q: Vector2i = d[hk - 1][2] + Vector2i(i % size.x, i / size.x)
					var both := 0       # the other size: at least half of the four, or the pixel it belongs to
					if hk == 1:
						for t: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
							both += 1 if _is_kit(d[1], q * 2 + t) else 0
					else:
						both = 2 if _is_kit(d[0], Vector2i((Vector2(q) * 0.5).floor())) else 0
					var t := q + piv * hk
					if both >= 2 and (t.x < 0 or t.y < 0 or t.x >= cs.x * hk or t.y >= cs.y * hk or px[(t.y * cs.x * hk + t.x) * 4 + 3] <= 250):
						m[q] = 1
				var thick := {}
				for q: Vector2i in m:
					if m.has(q + Vector2i(1, 0)) and m.has(q + Vector2i(0, 1)) and m.has(q + Vector2i(1, 1)):
						for t: Vector2i in [q, q + Vector2i(1, 0), q + Vector2i(0, 1), q + Vector2i(1, 1)]:
							thick[t] = 1
				if thick.size() / (hk * hk) > int(o.gap):
					o.gap = thick.size() / (hk * hk)
					o.gap_at = "column %d row %d %dx" % [c, r, hk]


## Does a canvas of G._canvas show the kit at q, px of its density from the drawing point?
static func _is_kit(c: Array, q: Vector2i) -> bool:
	var t: Vector2i = q - c[2]
	return t.x >= 0 and t.y >= 0 and t.x < c[3].x and t.y < c[3].y and c[1][t.y * int(c[3].x) + t.x] == K.OBJ


## Follows the vehicle's own corner points nearest to the kit through all frames and compares them with where the kit's transform puts them.
static func _seat(o: Dictionary, h, S0: Array, pts: Array, fl: Array) -> void:
	var turret := _turns(h, S0)
	var tips := _tips(h, S0)
	for g in 2:
		var own: Array = []       # [part, face, corner, place in the standing model]
		var step := maxi(1, (pts[g] as PackedVector3Array).size() / 60)
		for k in range(0, (pts[g] as PackedVector3Array).size(), step):
			var p: Vector3 = pts[g][k]       # masts and roof cages reach far above the roof: up to 1.6 m
			var best := [1.6]
			for pi in S0.size():
				if float(S0[pi].layer) < 0.5 or g == 0 and float(S0[pi].layer) >= 2.0 and turret.has(pi):       # wheels and tracks; under a hull kit, the turret
					continue
				for fi in (S0[pi].f as Array).size():
					var w: PackedVector3Array = S0[pi].f[fi].w
					for vi in w.size():
						if g == 1 and tips.has(Vector3i(pi, fi, vi)):
							continue
						if w[vi].distance_to(p) < float(best[0]):
							best = [w[vi].distance_to(p), pi, fi, vi, w[vi]]
			if best.size() > 1:
				own.append(best)
		if (pts[g] as PackedVector3Array).is_empty():
			continue
		if own.size() < 5:
			o.err += "stands on nothing; "
			continue
		if g == 0 and _rest(S0, pts[0], turret) > REST_MAX:
			o.err += "rests on a turning part; "
		for fr in fl:
			var B: Array = h.body(fr[1], 0, 1.0)
			var T: Dictionary = h.turret_t(fr[1], 0) if g == 1 else h.hull_t(fr[1], 0)
			var ds: Array = []
			for q in own:
				var to: Vector3 = G.M.wm(T, q[4])
				if B.size() == S0.size() and (B[q[1]].f as Array).size() == (S0[q[1]].f as Array).size() and (B[q[1]].f[q[2]].w as PackedVector3Array).size() > int(q[3]):
					ds.append(((B[q[1]].f[q[2]].w as PackedVector3Array)[q[3]] - to).length() * 9.8)
				else:       # this frame has other parts in the model (dust, open hatches, turned wheels): the nearest corner of the body
					var near := 1e9
					for bp in B:
						if float(bp.layer) >= 0.5:
							for fc in bp.f:
								for v: Vector3 in fc.w:
									near = minf(near, v.distance_to(to))
					ds.append(near * 9.8)
			ds.sort()
			if ds.size() < 5:
				o.err += "seat not measured in %s; " % fr[0]
			elif float(ds[ds.size() / 2]) > float(o.seat):
				o.seat = ds[ds.size() / 2]
				o.seat_at = "%s %s" % [fr[0], "turret" if g == 1 else "hull"]


## Corners of the standing model that move when the gun alone tips up. Only for a carrier that says its part stands on the gun ring (func elevated
## of g13_branches_hull.gd): the cradle next to such a part is no measure for it.
static func _tips(h, S0: Array) -> Dictionary:
	var out := {}
	if not h.has_method("elevated") or (h.elevated() as Dictionary).is_empty():
		return out
	var stays := {}       # places where a corner still is; by place, since a posed model may have other parts
	for p in h.body(h.elevated(), 0, 1.0):
		for fc in p.f:
			for v: Vector3 in fc.w:
				stays[Vector3i((v * 1000.0).round())] = true
	for pi in S0.size():
		for fi in (S0[pi].f as Array).size():
			var w: PackedVector3Array = S0[pi].f[fi].w
			for vi in w.size():
				if not stays.has(Vector3i((w[vi] * 1000.0).round())):
					out[Vector3i(pi, fi, vi)] = true
	return out


## How much nearer the feet of a hull kit are to a turning part than to the parts that do not turn, metres, middle value of up to 40 points.
static func _rest(S0: Array, pts: PackedVector3Array, turret: Dictionary) -> float:
	if turret.is_empty() or pts.is_empty():
		return 0.0
	var low := 1e9
	for v in pts:
		low = minf(low, v.z)
	var feet: Array = Array(pts).filter(func(v): return v.z < low + 0.1)
	var ds: Array = []
	for k in range(0, feet.size(), maxi(1, feet.size() / 40)):
		var d := [1e9, 1e9]       # to the hull, to what turns
		for pi in S0.size():
			if float(S0[pi].layer) >= 0.5:
				var g := 1 if turret.has(pi) else 0
				for fc in S0[pi].f:
					d[g] = minf(d[g], _face_dist(feet[k], fc.w))
		ds.append(d[0] - d[1])
	ds.sort()
	return ds[ds.size() / 2]


## Distance of a point from a flat face, its corners in order.
static func _face_dist(p: Vector3, w: PackedVector3Array) -> float:
	var best := 1e9
	for i in w.size():
		best = minf(best, p.distance_to(Geometry3D.get_closest_point_to_segment(p, w[i], w[(i + 1) % w.size()])))
	for i in range(1, w.size() - 1):
		var n := (w[i] - w[0]).cross(w[i + 1] - w[0])
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		var q := p - n * n.dot(p - w[0])
		if (w[i] - w[0]).cross(q - w[0]).dot(n) >= 0.0 and (w[i + 1] - w[i]).cross(q - w[i]).dot(n) >= 0.0 and (w[0] - w[i + 1]).cross(q - w[i + 1]).dot(n) >= 0.0:
			best = minf(best, absf(n.dot(p - w[0])))
	return best


## The parts of the standing model that move when the turret alone turns.
static func _turns(h, S0: Array) -> Dictionary:
	var a: Dictionary = h.pose("idle").duplicate()
	a["scan"] = float(a.get("scan", 0.0)) + 0.3
	var B: Array = h.body(a, 0, 1.0)
	var out := {}
	for pi in mini(S0.size(), B.size()):
		for fi in mini((S0[pi].f as Array).size(), (B[pi].f as Array).size()):
			if S0[pi].f[fi].w != B[pi].f[fi].w:
				out[pi] = true
				break
	return out


static func fl0(h, part: String) -> Dictionary:
	return G.frames_of(h, part)[0][1]


## Solid pixels of one cell at 1x; of the hi-def picture a pixel counts when at least `least` of its four are solid.
static func _bytes(im: Image, at: Vector2i, cs: Vector2i, hk: int, least := 1) -> PackedByteArray:
	var px := im.get_region(Rect2i(at * cs * hk, cs * hk)).get_data()
	var by := PackedByteArray()
	by.resize(cs.x * cs.y)
	for y in cs.y * hk:
		for x in cs.x * hk:
			if px[(y * cs.x * hk + x) * 4 + 3] > 250:
				by[(y / hk) * cs.x + x / hk] += 1
	for i in by.size():
		by[i] = 1 if by[i] >= least else 0
	return by


## Holds the kit as the game lays it against the kit pixels seen in the vehicle and kit drawn together.
static func _laid(o: Dictionary, h, pk: String, S0: Array, part: String, a: Dictionary, st: Dictionary, r: int, here: Array, at: String) -> void:
	var near := G._mask(h, pk, S0, part, a, st, r, NEAR)
	var must := G._mask(h, pk, S0, part, a, st, r, -NEAR)
	o.old_over = maxi(o.old_over, G._mask_miss(here, near, Vector2i.ZERO))
	o.old_lost = maxi(o.old_lost, G._mask_miss(must, here, Vector2i.ZERO))
	var mo := G._miss(here, near)
	if mo.y > float(o.thin):
		o.thin = mo.y
		o.thin_at = at
	if int(mo.x) > int(o.over):
		o.over = int(mo.x)
		o.over_at = at
	var ml: Vector2 = G._lack(h, pk, S0, part, a, st, r, must, here, float(o.thin))
	if ml.y > float(o.thin):
		o.thin = ml.y
		o.thin_at = at
	if int(ml.x) > int(o.lost):
		o.lost = int(ml.x)
		o.lost_at = at
