extends SceneTree
## G13 slice 7: checks the finished branch parts in assets/art/g13_branches against the borers.
##   godot --headless --path . -s tools/art/g13_branches_check.gd -- [--ids=a,b] [--src=<abs dir>] [--outlines] [--plant]
## For every frame and facing the measures of the package kits (g13_packages_check.gd _one, its limits too): swim, seat, over, lost, hd, gap, thin, max, cell edge.
## Of its own: model = share of the live frame's pixels the model hits; disc = part pixels over the spinning cutter, in patches of 2 x 2 (limit 0);
## out = part pixels standing outside the borer's own outline, mean of the 8 facings at normal size (a part one does not see is a fault).
## --outlines: every two borers with their parts, laid on each other: the share they have in common (limit 0.80), mean of the 8 facings.
## --plant: faults are put into copies and each must be caught; a fault that passes makes the run fail.
const LIB = preload("res://tools/art/g13_branches_lib.gd")
const H = preload("res://tools/art/g13_branches_hull.gd")
const K = preload("res://tools/art/g13_branches_kits.gd")
const OUT_MIN := 25
const SAME_MAX := 0.80

var CK: GDScript
var G: GDScript


func _init() -> void:
	var src := ProjectSettings.globalize_path("res://assets/art/g13_branches")
	var ids: Array = H.BORERS
	var outlines := false
	var plant := false
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		if s.begins_with("--ids="):
			ids = Array(s.substr(6).split(","))
		elif s.begins_with("--src="):
			src = s.substr(6)
		elif s == "--outlines":
			outlines = true
		elif s == "--plant":
			plant = true
	CK = LIB.check()
	G = LIB.draw()
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/manifest.json")).packs13
	var bad := 0
	if outlines:
		bad = _outlines(man, src, ids)
	elif plant:
		bad = _plant(man, src)
	else:
		var worst := [0.0, ""]
		for id: String in ids:
			var r := _borer(id, man, src, true)
			bad += 0 if r.ok else 1
			if float(r.get("swim", 0.0)) > float(worst[0]):
				worst = [r.swim, "%s %s" % [id, r.swim_at]]
		print("BRANCHES_CHECK borers=%d faults=%d worst swim %.2f px (%s)" % [ids.size(), bad, worst[0], worst[1]])
	quit(1 if bad > 0 else 0)


## All measures of one borer; `fit` false leaves the comparison of model and live sheet out (planted faults).
func _borer(id: String, man: Dictionary, src: String, fit: bool, h = null) -> Dictionary:
	var pk := String(K.OF[id])
	var e = man.get("%s|%s" % [id, pk])
	if e == null:
		print("BAD  %s|%s is missing" % [id, pk])
		return {"ok": false, "why": "missing"}
	if h == null:
		h = H.new(id)
	var q: float = h.align()
	var mt := [q, "idle"]
	if fit:
		for nm in h.e.frames:
			if String(nm) == "damaged":        # scorched after drawing
				continue
			for r in [1, 6]:
				var m: float = h.match_live(String(nm), r)
				if m < float(mt[0]):
					mt = [m, "%s row %d" % [nm, r]]
	var o: Dictionary = CK._one(h, pk, h.body(h.pose("idle"), 0, 1.0), "", e, src)
	var d := _disc(h, e, src)
	var ou := _outside(h, e, src)
	var why: Array = []
	for t in [["model", q >= 0.98 and float(mt[0]) >= CK.MODEL_MIN], ["cell", String(o.err) == ""], ["swim", float(o.swim) <= CK.SWIM_MAX], ["seat", float(o.seat) <= CK.SEAT_MAX],
			["over", int(o.over) <= CK.OVER_MAX], ["lost", int(o.lost) <= CK.OVER_MAX], ["hd", int(o.hd) <= CK.OVER_MAX], ["gap", int(o.gap) <= CK.OVER_MAX], ["thin", float(o.thin) <= CK.THIN_MAX],
			["disc", int(d[0]) == 0], ["out", ou >= OUT_MIN]]:
		if not t[1]:
			why.append(t[0])
	o["ok"] = why.is_empty()
	o["why"] = ",".join(why)
	print("%s %s|%s cols=%d model=%.3f/%.3f (%s) swim=%.2f (%s) seat=%.2f (%s) over=%d (%s) lost=%d (%s) hd=%d (%s) gap=%d (%s) thin=%.1f%% (%s) disc=%d (%s) out=%d max=%d %d kB %s%s" % ["ok  " if o.ok else "BAD ", id, pk,
		int(e.cols), q, mt[0], mt[1], o.swim, o.swim_at, o.seat, o.seat_at, o.over, o.over_at, o.lost, o.lost_at, o.hd, o.hd_at, o.gap, o.gap_at, 100.0 * float(o.thin), o.thin_at, d[0], d[1], ou, o.tone,
		int(o.bytes) / 1024, o.err, "" if o.ok else " <- " + o.why])
	return o


## Solid pixels of the part as laid in frame fi, row r, in the borer's cell coordinates (may stand outside the cell).
func _laid(e: Dictionary, h, src: String, fi: int, r: int, hk: int) -> Array:
	var key := "%s %s" % [src, e.file if hk == 1 else e.hd_file]
	if not _im.has(key):
		_im[key] = Image.load_from_file(src + "/" + String(e.file if hk == 1 else e.hd_file))
	var cs := Vector2i(int(e.fw), int(e.fh)) * hk
	var of: Array = (e.off if hk == 1 else e.off2)[r][fi]
	var at := (Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1])) - Vector2i(int(e.pivot[0]), int(e.pivot[1]))) * hk + Vector2i(int(of[0]), int(of[1]))
	return [(_im[key] as Image).get_region(Rect2i(Vector2i(int(e.col[fi]), r) * cs, cs)).get_data(), at, cs]


var _im := {}


## Most part pixels over the spinning cutter in any frame and facing, both sizes, in patches at least two pixels wide and high.
func _disc(h, e: Dictionary, src: String) -> Array:
	var best := [0, ""]
	var sp = h.e.get("spin12")
	if not (sp is Dictionary):
		return best
	for fi in (h.e.frames as Array).size():
		if (sp.skip as Array).has(h.e.frames[fi]):
			continue
		for r in 8:
			for hk: int in [1, 2]:
				var by: PackedByteArray = h.spin_px(r, hk)
				var p := _laid(e, h, src, fi, r, hk)
				var cs: Vector2i = p[2]
				var fw := int(h.e.fw) * hk
				var fh := int(h.e.fh) * hk
				var on := {}
				for y in cs.y:
					for x in cs.x:
						var t: Vector2i = p[1] + Vector2i(x, y)
						if p[0][(y * cs.x + x) * 4 + 3] > 40 and t.x >= 0 and t.y >= 0 and t.x < fw and t.y < fh and by[t.y * fw + t.x] == 1:
							on[t] = 1
				var n := 0
				for t: Vector2i in on:
					if on.has(t + Vector2i(1, 0)) and on.has(t + Vector2i(0, 1)) and on.has(t + Vector2i(1, 1)):
						n += 1
				if n > int(best[0]):
					best = [n, "%s row %d %dx" % [h.e.frames[fi], r, hk]]
	return best


## Outline of borer and part standing, row r at normal size: {point from the drawing point: 1}, and how many of its points the part alone adds.
func _outline(h, e: Dictionary, src: String, r: int) -> Array:
	var o := {}
	var lv: Image = h.live("idle", r, 1)
	var pv := Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1]))
	for y in lv.get_height():
		for x in lv.get_width():
			if lv.get_pixel(x, y).a > 0.9:
				o[Vector2i(x, y) - pv] = 1
	var p := _laid(e, h, src, 0, r, 1)
	var n := 0
	for i in p[2].x * p[2].y:
		if p[0][i * 4 + 3] > 250:
			var t: Vector2i = p[1] + Vector2i(i % int(p[2].x), i / int(p[2].x)) - pv
			if not o.has(t):
				o[t] = 1
				n += 1
	return [o, n]


func _outside(h, e: Dictionary, src: String) -> int:
	var n := 0
	for r in 8:
		n += int(_outline(h, e, src, r)[1])
	return n / 8


## Middle of an outline's box, so that two are compared where they fit best.
static func _mid(o: Dictionary) -> Vector2i:
	var b := Rect2i(o.keys()[0], Vector2i.ONE)
	for t: Vector2i in o:
		b = b.merge(Rect2i(t, Vector2i.ONE))
	return b.position + b.size / 2


func _outlines(man: Dictionary, src: String, ids: Array) -> int:
	var all := {}
	for id: String in ids:
		var h = H.new(id)
		all[id] = []
		for r in 8:
			var o: Dictionary = _outline(h, man["%s|%s" % [id, K.OF[id]]], src, r)[0]
			var m := _mid(o)
			var c := {}
			for t: Vector2i in o:
				c[t - m] = 1
			all[id].append(c)
	var pairs: Array = []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var s := 0.0
			for r in 8:
				var a: Dictionary = all[ids[i]][r]
				var b: Dictionary = all[ids[j]][r]
				var n := 0
				for t in a:
					n += 1 if b.has(t) else 0
				s += float(n) / (a.size() + b.size() - n) / 8.0
			pairs.append([s, ids[i], ids[j]])
	pairs.sort_custom(func(x, y): return x[0] > y[0])
	var bad := 0
	for p in pairs:
		bad += 1 if float(p[0]) > SAME_MAX else 0
	for p in pairs.slice(0, 5):
		print("OUTLINE %.3f %s %s" % p)
	print("OUTLINES %d pairs, %d over %.2f" % [pairs.size(), bad, SAME_MAX])
	return bad


## Puts one fault at a time into a copy and asks for the measure that has to catch it.
func _plant(man: Dictionary, src: String) -> int:
	var d := ProjectSettings.globalize_path("user://plant")
	DirAccess.make_dir_recursive_absolute(d)
	var bad := 0
	for c in [["none", "a_mb_viper", ""], ["missing", "a_mb_viper", "missing"], ["moved", "a_mb_viper", "over"], ["disc", "a_mb_viper", "disc"], ["edge", "a_mb_viper", "cell"], ["hd", "a_mb_viper", "hd"],
			["tiny", "a_mb_viper", "out"], ["offsets", "a_mb_ironclad", "swim"], ["seat", "a_mb_watchdog", "seat"], ["cradle", "a_mb_watchdog", "seat"], ["strip1", "a_mb_viper", "gap"], ["strip2", "a_mb_viper", "gap"]]:
		var id: String = c[1]
		var pk := String(K.OF[id])
		var m2: Dictionary = man.duplicate(true)
		var e: Dictionary = m2["%s|%s" % [id, pk]]
		_im.clear()
		var h = H.new(id)
		var a := Image.load_from_file(src + "/" + String(e.file))
		var b := Image.load_from_file(src + "/" + String(e.hd_file))
		a.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		var cs := Vector2i(int(e.fw), int(e.fh))
		match c[0]:
			"missing":
				m2.erase("%s|%s" % [id, pk])
			"moved":                           # the whole picture laid four pixels too low
				e.pivot = [e.pivot[0], int(e.pivot[1]) - 4]
			"disc":                            # a patch on the cutter in one facing
				var by: PackedByteArray = h.spin_px(0, 1)
				for i in by.size():
					var t: Vector2i = Vector2i(i % int(h.e.fw), i / int(h.e.fw)) - Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1])) + Vector2i(int(e.pivot[0]), int(e.pivot[1]))
					if by[i] == 1 and t.x > 1 and t.y > 1 and t.x < cs.x - 2 and t.y < cs.y - 2:
						a.set_pixelv(t, Color(0.5, 0.5, 0.5))
			"edge":
				a.set_pixel(0, 5, Color(0.5, 0.5, 0.5))
			"hd":                              # part of the hi-def picture gone
				b.fill_rect(Rect2i(0, 0, cs.x * 2, cs.y), Color(0, 0, 0, 0))
			"tiny":                            # nothing left but a few pixels in the middle
				for im: Image in [a, b]:
					for r in 8:
						var k := im.get_width() / (cs.x * int(e.cols))
						for col in int(e.cols):
							var cell := Rect2i(Vector2i(col, r) * cs * k, cs * k)
							var c0 := im.get_region(cell)
							var keep := Rect2i((Vector2i(c0.get_used_rect().get_center()) / k - Vector2i(2, 2)) * k, Vector2i(4, 4) * k)
							var few := Image.create(cell.size.x, cell.size.y, false, Image.FORMAT_RGBA8)
							few.fill_rect(keep, Color(0.5, 0.5, 0.5))
							im.blit_rect(few, Rect2i(Vector2i.ZERO, cell.size), cell.position)
			"offsets":                         # the collar stays behind when the front shield moves
				for r in 8:
					for fi in (e.off[r] as Array).size():
						e.off[r][fi] = [int(e.off[r][fi][0]) + (2 if String(h.e.frames[fi]).begins_with("bore12") else 0), int(e.off[r][fi][1])]
			"seat":                            # the shield bolted to the hull instead of the turning station
				h = load("res://tools/art/g13_branches_plant.gd").new(id)
			"cradle":                          # the shield bolted to the tipping gun cradle
				h = load("res://tools/art/g13_branches_plant.gd").new(id)
				h.cradle = true
			"strip1", "strip2":                # a strip two pixels wide taken out of the normal picture only, or of both
				var u := a.get_region(Rect2i(Vector2i.ZERO, cs)).get_used_rect()
				var cut := Rect2i(u.get_center().x - 1, u.position.y, 2, u.size.y)
				a.fill_rect(cut, Color(0, 0, 0, 0))
				if c[0] == "strip2":
					b.fill_rect(Rect2i(cut.position * 2, cut.size * 2), Color(0, 0, 0, 0))
		a.save_png(d + "/" + String(e.file))
		b.save_png(d + "/" + String(e.hd_file))
		var r := _borer(id, m2, d, false, h)
		var caught: bool = (c[0] == "none" and r.ok) or (c[0] != "none" and String(r.why).split(",").has(c[2]))
		print("PLANT %-8s %s must say '%s', says '%s': %s" % [c[0], id, c[2], r.why, "caught" if caught and c[0] != "none" else ("clean" if caught else "NOT CAUGHT")])
		bad += 0 if caught else 1
	print("PLANTS wrong=%d" % bad)
	return bad
