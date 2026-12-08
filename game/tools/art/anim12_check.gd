extends SceneTree
## G12 slice 12 (ANIM12): the acceptance check of one art group's animation frames, and its review strips.
##   godot --headless --path . -s tools/art/anim12_check.gd -- --group=<g12_group> [--strip=<abs dir>] [--only=<id>]
## Reads assets/art/<group>/manifest.json and compares it with the copy taken before the slice began
## (.plan/s12/base/<group>/). The contract is docs/g12/ANIM12_CONTRACT.md. Prints one line per failure and
##   ANIM12_CHECK group=<g> units=<n> ok=<n> skip=<n> unarmed=<n> fail=<n>
## and exits 1 when fail > 0. Read-only apart from the strip pictures.

const OPAQUE := 0.5
const ROWS_STRIP := [1, 3]
## art12z (owner 2026-12-08, board fact owner.authority seq 2991, answer seq 3009): the owner had the HMG sandbag
## arc, the MG crate stack and the AT rocket crate removed from these weapon crews, so their idle picture box differs
## from the old picture's. The rebuilt12 place rule ("stands where the old one stood") skips exactly these three and
## prints one INFO line per unit; every other rebuilt12 rule still applies to them, and the baseline is unchanged.
const OWNER_PROP_REMOVED := ["a_g71_mg_crew", "a_hmg_team", "b_at_rocket_team"]


## artfix12 test hook: tests/test_art12z.gd sets this before .new() to call _rebuilt without running the check.
static var TEST := false


func _init() -> void:
	if TEST:
		return
	var group := ""
	var strip := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--group="):
			group = s.substr(8)
		elif s.begins_with("--strip="):
			strip = s.substr(8)
		elif s.begins_with("--only="):
			only = s.substr(7)
	var root := ProjectSettings.globalize_path("res://")
	var gdir := root + "assets/art/" + group + "/"
	var bdir := root + ".plan/s12/base/" + group + "/"
	for a in OS.get_cmdline_user_args():   # --dir=<abs dir>: check a scratch copy of the group (a rebuild lane's output)
		if String(a).begins_with("--dir="):
			gdir = String(a).substr(6).replace("\\", "/").trim_suffix("/") + "/"
	var man = JSON.parse_string(FileAccess.get_file_as_string(gdir + "manifest.json"))
	var bman = JSON.parse_string(FileAccess.get_file_as_string(bdir + "manifest.json"))
	if not (man is Dictionary) or not (bman is Dictionary):
		print("ANIM12_CHECK group=%s cannot read the manifest or its baseline" % group)
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--hd"):
		_hd(group, man, gdir, strip, only)
		return
	if OS.get_cmdline_user_args().has("--motion"):
		_motion(group, man, gdir, strip, only)
		return
	if OS.get_cmdline_user_args().has("--infantry"):
		_infantry(group, man.get("infantry", {}), bman.get("infantry", {}), gdir, bdir, strip, only)
		return
	var veh: Dictionary = man.get("vehicles", {})
	var bveh: Dictionary = bman.get("vehicles", {})
	var n := 0
	var ok := 0
	var skip := 0
	var unarmed := 0
	var fail := 0
	var ids: Array = veh.keys()
	ids.sort()
	for id in ids:
		if only != "" and String(id) != only:
			continue
		var sp: Dictionary = veh[id]
		if not (sp.get("anim61") is Dictionary) or not (sp.anim61 as Dictionary).has("v"):
			continue   # a weapon overlay sheet (APC gun / rocket pod), not a unit
		n += 1
		if sp.has("anim12_skip"):
			skip += 1
			print("  SKIP %s: %s" % [id, String(sp.anim12_skip)])
			continue
		if bool(sp.get("anim12_unarmed", false)):
			unarmed += 1
		var bo := _base_of(sp, "vehicles", String(id), bveh, bdir)
		var errs := _unit(String(id), sp, bo[0], gdir, String(bo[1]), strip)
		if errs.is_empty():
			ok += 1
		else:
			fail += 1
			for e in errs:
				print("  FAIL %s: %s" % [id, e])
	print("ANIM12_CHECK group=%s units=%d ok=%d skip=%d unarmed=%d fail=%d" % [group, n, ok, skip, unarmed, fail])
	quit(1 if fail > 0 else 0)


func _unit(id: String, sp: Dictionary, bs: Dictionary, gdir: String, bdir: String, strip: String) -> Array:
	var errs: Array = []
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var rows := int(sp.get("facings", 8))
	var frames: Array = sp.frames
	var a: Dictionary = sp.anim61
	var air := bool(sp.get("air", false)) or sp.has("aircraft")
	var img := Image.load_from_file(gdir + String(sp.file))
	if img == null:
		return ["sheet does not load"]
	if img.get_width() != fw * frames.size() or img.get_height() != fh * rows:
		errs.append("sheet is %dx%d, the manifest says %d frames of %dx%d on %d rows" % [img.get_width(), img.get_height(), frames.size(), fw, fh, rows])
		return errs
	if sp.has("mask"):
		var mk := Image.load_from_file(gdir + String(sp.mask))
		if mk == null or mk.get_size() != img.get_size():
			errs.append("team mask is missing or not the size of the sheet")
	# 1. what was there before stays where it was
	if bs.is_empty():
		errs.append("not in the baseline (new unit?)")
	else:
		var pad := Vector2i(-1, -1)
		if int(bs.fw) != fw or int(bs.fh) != fh or int(bs.pivot[0]) != int(sp.pivot[0]) or int(bs.pivot[1]) != int(sp.pivot[1]):
			pad = _padded(sp, bs)
			var why := _larger_cell(sp, bs) if pad.x < 0 else ""
			if why != "":
				errs.append("cell or pivot changed: was %dx%d pivot %s, is %dx%d pivot %s (%s)" % [int(bs.fw), int(bs.fh), str(bs.pivot), fw, fh, str(sp.pivot), why])
		var bf: Array = bs.frames
		for i in bf.size():
			if i >= frames.size() or String(frames[i]) != String(bf[i]):
				errs.append("old frame %d (%s) moved; new frames go after the old ones" % [i, String(bf[i])])
				break
		var bimg := Image.load_from_file(bdir + String(bs.file))
		if bimg != null and errs.is_empty():
			var ic := frames.find("idle")
			if sp.get("rebuilt12") is Dictionary:
				errs.append_array(_rebuilt(sp, bs, img, bimg, ic, fw, fh, rows, air))
			elif pad.x >= 0:
				var dp := _diff_padded(img, bimg, ic, fw, fh, int(bs.fw), int(bs.fh), rows, pad)
				# both exceptions at once (a padded cell whose still blades were left out): compare at the offset
				var op := _outside_spin(sp, gdir, img, bimg, ic, fw, fh, rows, pad, int(bs.fw), int(bs.fh)) if dp > 0 else -1
				if dp > 0 and op != 0:
					errs.append("the cell was padded from %dx%d to %dx%d, but the idle frame changed (%d px, margin included%s); the look of the unit at rest is approved art" % [int(bs.fw), int(bs.fh), fw, fh, dp, (", %d outside the area its spin layer draws" % op) if op > 0 else ""])
				elif dp > 0:
					print("  NOTE %s: cell padded from %dx%d to %dx%d with an empty margin, pivot moved by %s; idle frame differs by %d px, all inside the area its %s layer draws (still blades left out)" % [id, int(bs.fw), int(bs.fh), fw, fh, str(pad), dp, String((sp.spin12 as Dictionary).get("part", ""))])
				else:
					print("  NOTE %s: cell padded from %dx%d to %dx%d with an empty margin, pivot moved by %s; idle frame unchanged" % [id, int(bs.fw), int(bs.fh), fw, fh, str(pad)])
			else:
				var d := _diff(img, bimg, ic * fw, 0, ic * fw, 0, fw, fh * rows)
				if d > 0:
					var out := _outside_spin(sp, gdir, img, bimg, ic, fw, fh, rows)
					if out < 0:
						errs.append("the idle frame changed (%d px); the look of the unit at rest is approved art" % d)
					elif out > 0:
						errs.append("the idle frame changed (%d px, %d of them outside the area its spin layer draws); the look of the unit at rest is approved art" % [d, out])
					else:
						print("  NOTE %s: idle frame differs from the baseline by %d px, all inside the area its %s layer draws (still blades left out)" % [id, d, String((sp.spin12 as Dictionary).get("part", ""))])
	# 2. the sets
	var need := {"idle12": 3, "move12": 4}
	if not bool(sp.get("anim12_unarmed", false)):
		need["fire12"] = 3
		need["reload12"] = 2
	var cols := {}
	for k in need:
		var v = a.get(k)
		if not (v is Array) or (v as Array).size() < int(need[k]):
			errs.append("anim61.%s needs at least %d frame names" % [k, int(need[k])])
			continue
		var cc: Array = []
		for nm in v:
			var ci := frames.find(String(nm))
			if ci < 0:
				errs.append("anim61.%s names %s, which is not a frame" % [k, String(nm)])
			cc.append(ci)
		cols[k] = cc
	if not air:
		for k in ["turn_l12", "turn_r12"]:
			var ci := frames.find(String(a.get(k, "")))
			if ci < 0:
				errs.append("anim61.%s is missing (ground units lean or steer into a turn)" % k)
			else:
				cols[k] = [ci]
	if not errs.is_empty():
		return errs
	# 3. every frame is drawn on every row, inside the cell, and is a real change
	var idle := frames.find("idle")
	var opq := 0
	for r in rows:
		opq += _count(img, idle * fw, r * fh, fw, fh)
	var per := maxi(1, opq / rows)
	for k in cols:
		var cc: Array = cols[k]
		for j in cc.size():
			var c := int(cc[j])
			for r in rows:
				if _count(img, c * fw, r * fh, fw, fh) < per / 3:
					errs.append("%s frame %s row %d is empty or mostly missing" % [k, String(frames[c]), r])
					break
				if _edge(img, c * fw, r * fh, fw, fh) > _edge(img, idle * fw, r * fh, fw, fh) + 2:
					errs.append("%s frame %s row %d is cut off at the cell edge" % [k, String(frames[c]), r])
					break
		# least change over the rows, against the idle frame and against the frame before it in the cycle
		var lim := {"idle12": 3, "move12": maxi(8, per / 120), "fire12": maxi(10, per / 80), "reload12": maxi(8, per / 120),
			"turn_l12": maxi(10, per / 60), "turn_r12": maxi(10, per / 60)}
		var lm := int(lim[k])
		for j in cc.size():
			var c := int(cc[j])
			var prev := int(cc[(j + cc.size() - 1) % cc.size()]) if cc.size() > 1 else idle
			var worst := 1 << 30
			for r in rows:
				worst = mini(worst, _diff(img, img, c * fw, r * fh, prev * fw, r * fh, fw, fh))
			if c != prev and worst < lm:
				errs.append("%s frame %s differs from the frame before it by only %d px on some facing (needs %d)" % [k, String(frames[c]), worst, lm])
		if k != "idle12" and k != "move12":
			var w0 := 1 << 30
			for r in rows:
				w0 = mini(w0, _diff(img, img, int(cc[0]) * fw, r * fh, idle * fw, r * fh, fw, fh))
			if w0 < lm:
				errs.append("%s first frame is almost the idle frame (%d px, needs %d)" % [k, w0, lm])
	if strip != "" and errs.is_empty():
		_strip(id, img, fw, fh, rows, frames, cols, strip)
	return errs


## A padded cell (G12 close-out, 2026-12-06): tests/test_art_g3b now wants every cell at least 24 px each way, so a
## smaller one may grow by an empty margin. Allowed only when the cell grew, the pivot moved right/down by the
## margin added on the left/top, and the old cell fits inside the new one at that offset. Returns that offset, or
## (-1, -1). The idle frame is then compared through _diff_padded, which also counts any opaque pixel in the margin.
func _padded(sp: Dictionary, bs: Dictionary) -> Vector2i:
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var bw := int(bs.fw)
	var bh := int(bs.fh)
	var dx := int(sp.pivot[0]) - int(bs.pivot[0])
	var dy := int(sp.pivot[1]) - int(bs.pivot[1])
	if fw < bw or fh < bh or (fw == bw and fh == bh) or dx < 0 or dy < 0 or dx + bw > fw or dy + bh > fh:
		return Vector2i(-1, -1)
	return Vector2i(dx, dy)


func _diff_padded(img: Image, bimg: Image, ic: int, fw: int, fh: int, bw: int, bh: int, rows: int, pad: Vector2i) -> int:
	var n := 0
	for r in rows:
		n += _diff(img, bimg, ic * fw + pad.x, r * fh + pad.y, ic * bw, r * bh, bw, bh)
		n += _count(img, ic * fw, r * fh, fw, fh) - _count(img, ic * fw + pad.x, r * fh + pad.y, bw, bh)
	return n


## The one exception to "the idle frame does not change" (owner, 2026-12-06: "finish everything else in g12
## (section 3 and 4)"; section 3 lists the still rotor blades that show under the turning spin layer).
## Rotor, prop and fan blades may be left out of the idle frame when the unit's spin layer draws them there.
## Applies only when sp.spin12 is a Dictionary, its part is rotor, prop or fan, and "idle" is not in spin12.skip.
## Per facing row: the area is every pixel any spin phase shows (alpha > 0.08), grown 2 px (5x5 square), with the
## holes it encloses filled (pixels the cell border cannot reach). Returns the number of idle pixels that differ
## from the baseline outside that area (0 = allowed), or -1 when the exception does not apply.
## A padded cell (see _padded) passes pad and the old cell size bw x bh: each pixel is compared with the baseline
## pixel at the offset, and a margin pixel with an empty one.
func _outside_spin(sp: Dictionary, gdir: String, img: Image, bimg: Image, ic: int, fw: int, fh: int, rows: int,
		pad := Vector2i.ZERO, bw := -1, bh := -1) -> int:
	if bw < 0:
		bw = fw
		bh = fh
	var s = sp.get("spin12")
	if not (s is Dictionary) or not ["rotor", "prop", "fan"].has(String(s.get("part", ""))):
		return -1
	if (s.get("skip", []) as Array).has("idle") or String(s.get("file", "")) == "":
		return -1
	var sn := int(s.get("n", 0))
	var simg := Image.load_from_file(gdir + String(s.file))
	if sn < 1 or simg == null or simg.get_width() != fw * sn or simg.get_height() != fh * rows:
		return -1
	var out := 0
	for r in rows:
		var m := PackedByteArray()
		m.resize(fw * fh)
		for y in fh:
			for x in fw:
				for p in sn:
					if simg.get_pixel(p * fw + x, r * fh + y).a > 0.08:
						m[y * fw + x] = 1
						break
		var g := PackedByteArray()   # grow 2 px: rows, then columns
		g.resize(fw * fh)
		for y in fh:
			for x in fw:
				for dx in range(-2, 3):
					var xx := x + dx
					if xx >= 0 and xx < fw and m[y * fw + xx] == 1:
						g[y * fw + x] = 1
						break
		m.fill(0)
		for y in fh:
			for x in fw:
				for dy in range(-2, 3):
					var yy := y + dy
					if yy >= 0 and yy < fh and g[yy * fw + x] == 1:
						m[y * fw + x] = 1
						break
		var seen := PackedByteArray()   # fill enclosed holes: flood the outside from the border
		seen.resize(fw * fh)
		var todo: Array[int] = []
		for x in fw:
			todo.append(x)
			todo.append((fh - 1) * fw + x)
		for y in fh:
			todo.append(y * fw)
			todo.append(y * fw + fw - 1)
		while not todo.is_empty():
			var i: int = todo.pop_back()
			if seen[i] == 1 or m[i] == 1:
				continue
			seen[i] = 1
			var x := i % fw
			var y := i / fw
			if x > 0: todo.append(i - 1)
			if x < fw - 1: todo.append(i + 1)
			if y > 0: todo.append(i - fw)
			if y < fh - 1: todo.append(i + fw)
		for y in fh:
			for x in fw:
				if seen[y * fw + x] == 0:
					continue   # inside the area
				var p := img.get_pixel(ic * fw + x, r * fh + y)
				var bx := x - pad.x
				var by := y - pad.y
				var q := bimg.get_pixel(ic * bw + bx, r * bh + by) if bx >= 0 and by >= 0 and bx < bw and by < bh else Color(0, 0, 0, 0)
				if (p.a > OPAQUE) != (q.a > OPAQUE) or (p.a > OPAQUE and (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) > 0.06):
					out += 1
	return out


## A rebuilt unit may name the art group its old picture lives in (`rebuilt12.base`, for example a Shadow Coalition
## soldier that moved from g10_coalition into g12_fit). Returns [baseline entry, baseline dir] for this id.
var _bcache := {}
func _base_of(sp: Dictionary, sec: String, id: String, bsec: Dictionary, bdir: String) -> Array:
	var rb = sp.get("rebuilt12")
	var g := String((rb as Dictionary).get("base", "")) if rb is Dictionary else ""
	if g == "" or bsec.has(id):
		return [bsec.get(id, {}), bdir]
	var d := ProjectSettings.globalize_path("res://") + ".plan/s12/base/" + g + "/"
	if not _bcache.has(g):
		var m = JSON.parse_string(FileAccess.get_file_as_string(d + "manifest.json"))
		_bcache[g] = m if m is Dictionary else {}
	var s2 = (_bcache[g] as Dictionary).get(sec, {})
	return [(s2 as Dictionary).get(id, {}) if s2 is Dictionary else {}, d]


## Owner decision 2026-12-05 ("Yes, larger cells", docs/g12/REBUILD12_CONTRACT.md): a rebuilt unit that was clipped
## or shrunk by its old cell may use a larger one. It must say so: `rebuilt12.cell.was` = [old fw, old fh, old pivot
## x, old pivot y] must be the baseline cell, the new cell is not smaller in either direction, and rebuilt12.scale_note
## says what size the unit is drawn at. Any other change of cell or pivot still fails. Returns "" when allowed.
func _larger_cell(sp: Dictionary, bs: Dictionary) -> String:
	var rb = sp.get("rebuilt12")
	if not (rb is Dictionary):
		return "only a rebuilt unit may change its cell"
	var c = (rb as Dictionary).get("cell")
	if not (c is Dictionary) or not ((c as Dictionary).get("was") is Array) or ((c as Dictionary).was as Array).size() != 4:
		return "a rebuilt unit must declare a larger cell in rebuilt12.cell.was"
	var was: Array = (c as Dictionary).was
	if int(was[0]) != int(bs.fw) or int(was[1]) != int(bs.fh) or int(was[2]) != int(bs.pivot[0]) or int(was[3]) != int(bs.pivot[1]):
		return "rebuilt12.cell.was %s is not the old cell" % str(was)
	if int(sp.fw) < int(bs.fw) or int(sp.fh) < int(bs.fh):
		return "the declared cell is smaller than the old one"
	if String((rb as Dictionary).get("scale_note", "")) == "":
		return "a larger cell needs rebuilt12.scale_note (the size the unit is drawn at, and why)"
	return ""


## REBUILD12 (docs/g12/REBUILD12_CONTRACT.md; owner decision 2026-12-04, "Yes, rebuild them"): a unit whose entry
## carries `rebuilt12` is an owner-approved rebuild of an older picture as a model, so its pictures may change. In
## place of "the idle frame is unchanged" it must: name its model and its sources, have a real hi-def sheet, be a new
## picture, be drawn on every old frame and facing, and stand where the old one stood at about the old size.
func _rebuilt(sp: Dictionary, bs: Dictionary, img: Image, bimg: Image, ic: int, fw: int, fh: int, rows: int, air: bool, id := "") -> Array:
	var errs: Array = []
	var rb: Dictionary = sp.rebuilt12
	if String(rb.get("model", "")) == "":
		errs.append("rebuilt12.model is missing (file::function of the model)")
	if not (rb.get("refs") is Array) or (rb.refs as Array).is_empty():
		errs.append("rebuilt12.refs is empty (the real machines or kit the model was researched from, with sources)")
	var hd = sp.get("hd")
	if not (hd is Dictionary) or bool((hd as Dictionary).get("upscaled", false)):
		errs.append("a rebuilt unit needs a real hi-def sheet (hd without upscaled)")
	# Owner decision 2026-12-04 ("Yes, eight facings"): a rebuilt Shadow Coalition unit has eight rows where the old
	# sheet had four. New row r is compared with the old row the game showed for heading r.
	# the old sheet's own cell and pivot: the same as the new ones unless the unit declares a larger cell
	# (_larger_cell); pictures are then compared by their place relative to the pivot
	var bfw := int(bs.fw)
	var bfh := int(bs.fh)
	var dpx := int(sp.pivot[0]) - int(bs.pivot[0])
	var dpy := int(sp.pivot[1]) - int(bs.pivot[1])
	var orows := maxi(1, bimg.get_height() / bfh)
	if rows != 8:
		errs.append("a rebuilt unit has eight facing rows (this one has %d)" % rows)
		return errs
	if orows == rows and bfw == fw and bfh == fh and _diff(img, bimg, ic * fw, 0, ic * fw, 0, fw, fh * rows) == 0:
		errs.append("rebuilt12 is set but the idle frame is still the old picture")
	var noted := String(rb.get("scale_note", "")) != ""
	var place := not OWNER_PROP_REMOVED.has(id)
	if not place:
		print("  INFO %s: place rule skipped, owner removed its fieldwork (OWNER_PROP_REMOVED, owner 2026-12-08)" % id)
	for r in rows:
		var q := r if orows == rows else ((r + 1) >> 1) & 3
		var nb := img.get_region(Rect2i(ic * fw, r * fh, fw, fh)).get_used_rect()
		var ob := bimg.get_region(Rect2i(ic * bfw, q * bfh, bfw, bfh)).get_used_rect()
		ob.position += Vector2i(dpx, dpy)
		if nb.size.x == 0 or ob.size.x == 0:
			errs.append("row %d: the idle frame is empty" % r)
			break
		var sx := float(nb.size.x) / float(ob.size.x)
		var sy := float(nb.size.y) / float(ob.size.y)
		if not noted and (sx < 0.6 or sx > 1.5 or sy < 0.6 or sy > 1.5):
			errs.append("row %d: the rebuilt unit is %.2f x %.2f the size of the old picture (0.6 to 1.5 allowed; say why in rebuilt12.scale_note)" % [r, sx, sy])
			break
		var cx := absf((nb.position.x + nb.size.x * 0.5) - (ob.position.x + ob.size.x * 0.5))
		var by := absi(nb.end.y - ob.end.y)
		if place and (cx > maxf(6.0, fw * 0.15) or (not air and by > maxi(6, int(fh * 0.15)))):
			errs.append("row %d: the rebuilt unit does not stand where the old one stood (centre off by %.0f px, bottom by %d px)" % [r, cx, by])
			break
	var bf: Array = bs.frames
	var per := 0
	for r in rows:
		per += _count(img, ic * fw, r * fh, fw, fh)
	per = maxi(1, per / rows)
	for i in bf.size():   # every old frame is drawn again wherever the old sheet had a picture
		var bad := false
		for r in rows:
			var q := r if orows == rows else ((r + 1) >> 1) & 3
			if _count(bimg, i * bfw, q * bfh, bfw, bfh) > 20 and _count(img, i * fw, r * fh, fw, fh) < per / 4:
				errs.append("old frame %s row %d is empty or mostly missing in the rebuild" % [String(bf[i]), r])
				bad = true
				break
		if bad:
			break
	return errs


## Foot soldiers (--infantry). The frame names and their number are fixed (the engine and the native kernel read the
## standard set), so this checks the quality of the poses: every cycle frame is a real change from the one before it.
## Prints  ANIM12_CHECK_INF group=<g> units=<n> ok=<n> skip=<n> fail=<n>
const INF_SETS := [["idle", ["idle_0", "idle_1"], 40], ["walk", ["walk_0", "walk_1", "walk_2", "walk_3", "walk_4", "walk_5"], 12],
	["run", ["run_0", "run_1", "run_2", "run_3", "run_4", "run_5"], 10], ["fire", ["idle", "fire_s"], 12],
	["reload", ["idle", "reload_0", "reload_1"], 12], ["throw", ["idle", "throw_0", "throw_1"], 10], ["crawl", ["crawl_0", "crawl_1"], 12]]


func _infantry(group: String, inf: Dictionary, binf: Dictionary, gdir: String, bdir: String, strip: String, only: String) -> void:
	var n := 0
	var ok := 0
	var skip := 0
	var fail := 0
	var ids: Array = inf.keys()
	ids.sort()
	for id in ids:
		var sp: Dictionary = inf[id]
		if (only != "" and String(id) != only) or not (sp.get("frames") is Array):
			continue
		n += 1
		if sp.has("anim12_skip"):
			skip += 1
			print("  SKIP %s: %s" % [id, String(sp.anim12_skip)])
			continue
		var errs: Array = []
		var fw := int(sp.fw)
		var fh := int(sp.fh)
		var rows := int(sp.get("facings", 8))
		var frames: Array = sp.frames
		var bo := _base_of(sp, "infantry", String(id), binf, bdir)
		var bs: Dictionary = bo[0]
		bdir = String(bo[1])
		var img := Image.load_from_file(gdir + String(sp.file))
		if img == null or img.get_width() != fw * frames.size() or img.get_height() != fh * rows:
			errs.append("sheet does not load or is not %d frames of %dx%d on %d rows" % [frames.size(), fw, fh, rows])
		elif bs.is_empty():
			errs.append("not in the baseline (new unit?)")
		else:
			if int(bs.fw) != fw or int(bs.fh) != fh or int(bs.pivot[0]) != int(sp.pivot[0]) or int(bs.pivot[1]) != int(sp.pivot[1]):
				errs.append("cell or pivot changed")
			var bf: Array = bs.frames
			for i in bf.size():
				if i >= frames.size() or String(frames[i]) != String(bf[i]):
					errs.append("old frame %d (%s) moved; new frames go after the old ones" % [i, String(bf[i])])
					break
			var bimg := Image.load_from_file(bdir + String(bs.file))
			if bimg != null and errs.is_empty() and sp.get("rebuilt12") is Dictionary:
				errs.append_array(_rebuilt(sp, bs, img, bimg, 0, fw, fh, rows, false, String(id)))
			elif bimg != null and errs.is_empty() and _diff(img, bimg, 0, 0, 0, 0, fw, fh * rows) > 0:
				errs.append("the idle frame changed; the look of the soldier at rest is approved art")
		# REBUILD12: a rebuilt soldier's extra state sheets (Ghost Wing camouflage) are drawn from the model too:
		# one frame, every facing row drawn, with a real hi-def twin
		if errs.is_empty() and sp.get("rebuilt12") is Dictionary and sp.get("states") is Dictionary:
			for st in sp.states:
				var ss: Dictionary = sp.states[st]
				var sfw := int(ss.get("fw", fw))
				var sfh := int(ss.get("fh", fh))
				var srows := int(ss.get("facings", rows))
				var simg := Image.load_from_file(gdir + String(ss.get("file", "")))
				if simg == null or simg.get_width() != sfw or simg.get_height() != sfh * srows or srows != rows:
					errs.append("state sheet %s does not load or is not one %dx%d frame on %d rows" % [String(st), sfw, sfh, rows])
					continue
				for r in srows:
					if _count(simg, 0, r * sfh, sfw, sfh) < 20:
						errs.append("state sheet %s is empty on facing %d" % [String(st), r])
						break
				var shd = ss.get("hd")
				var himg: Image = Image.load_from_file(gdir + String(shd.file)) if shd is Dictionary and shd.has("file") else null
				if himg == null or himg.get_width() != sfw * 2 or himg.get_height() != sfh * srows * 2:
					errs.append("state sheet %s has no hi-def twin of twice the size" % String(st))
		if errs.is_empty():
			var per := 0
			for r in rows:
				per += _count(img, 0, r * fh, fw, fh)
			per = maxi(1, per / rows)
			var order: Array = []
			for st in INF_SETS:
				var names: Array = st[1]
				var cc: Array = []
				for nm in names:
					cc.append(frames.find(String(nm)))
				if cc.has(-1):
					errs.append("%s set: a frame of %s is missing" % [String(st[0]), str(names)])
					continue
				var lm := maxi(4, per / int(st[2]))
				var cyc: bool = String(st[0]) in ["walk", "run", "idle", "crawl"]
				for j in cc.size():
					if j == 0 and not cyc:
						continue
					var c := int(cc[j])
					var prev := int(cc[(j + cc.size() - 1) % cc.size()])
					var worst := 1 << 30
					for r in rows:
						if _count(img, c * fw, r * fh, fw, fh) < per / 3:
							worst = -1
							break
						worst = mini(worst, _diff(img, img, c * fw, r * fh, prev * fw, r * fh, fw, fh))
					if worst < 0:
						errs.append("%s frame %s is empty on some facing" % [String(st[0]), String(frames[c])])
					elif worst < lm:
						errs.append("%s frame %s differs from %s by only %d px on some facing (needs %d)" % [String(st[0]), String(frames[c]), String(frames[prev]), worst, lm])
				order.append_array(cc.slice(0 if cyc else 1))
				order.append(-1)
			if strip != "" and errs.is_empty():
				_strip_cols(String(id), img, fw, fh, rows, order, strip)
		if errs.is_empty():
			ok += 1
		else:
			fail += 1
			for e in errs:
				print("  FAIL %s: %s" % [id, e])
	print("ANIM12_CHECK_INF group=%s units=%d ok=%d skip=%d fail=%d" % [group, n, ok, skip, fail])
	quit(1 if fail > 0 else 0)


## Hi-def sheets (--hd, docs/g12/HD12_CONTRACT.md). Every unit sheet (vehicles and foot soldiers) has a second sheet
## at twice the pixel density: same frames, same rows, cell and pivot exactly doubled. It must show the same poses
## in the same place as the normal sheet, and be a real render, not the normal sheet enlarged.
## Prints  HD12_CHECK group=<g> units=<n> ok=<n> skip=<n> upscaled=<n> fail=<n>
func _hd(group: String, man: Dictionary, gdir: String, strip: String, only: String) -> void:
	var n := 0
	var ok := 0
	var skip := 0
	var ups := 0
	var fail := 0
	for sec in ["vehicles", "infantry"]:
		var d: Dictionary = man.get(sec, {})
		var ids: Array = d.keys()
		ids.sort()
		for id in ids:
			var sp: Dictionary = d[id]
			if (only != "" and String(id) != only) or not (sp.get("frames") is Array) or not sp.has("file"):
				continue
			if sec == "vehicles" and not (sp.get("anim61") is Dictionary and (sp.anim61 as Dictionary).has("v")):
				continue
			n += 1
			if sp.has("hd12_skip"):
				skip += 1
				print("  SKIP %s: %s" % [id, String(sp.hd12_skip)])
				continue
			var errs := _hd_unit(String(id), sp, gdir, strip, sec == "infantry")
			if errs.is_empty():
				ok += 1
				ups += int(bool((sp.hd as Dictionary).get("upscaled", false)))
			else:
				fail += 1
				for e in errs:
					print("  FAIL %s: %s" % [id, e])
	print("HD12_CHECK group=%s units=%d ok=%d skip=%d upscaled=%d fail=%d" % [group, n, ok, skip, ups, fail])
	quit(1 if fail > 0 else 0)


func _hd_unit(id: String, sp: Dictionary, gdir: String, strip: String, inf: bool) -> Array:
	var hd = sp.get("hd")
	if not (hd is Dictionary) or int(hd.get("k", 0)) != 2 or not hd.has("file"):
		return ["no hd entry {k: 2, file, mask}"]
	var img := Image.load_from_file(gdir + String(sp.file))
	var h := Image.load_from_file(gdir + String(hd.file))
	if img == null or h == null:
		return ["sheet or hi-def sheet does not load"]
	if h.get_width() != img.get_width() * 2 or h.get_height() != img.get_height() * 2:
		return ["hi-def sheet is %dx%d, twice the normal sheet is %dx%d" % [h.get_width(), h.get_height(), img.get_width() * 2, img.get_height() * 2]]
	var errs: Array = []
	if sp.has("mask"):
		var mk := Image.load_from_file(gdir + String(hd.get("mask", "")))
		if mk == null or mk.get_size() != h.get_size():
			errs.append("hi-def team mask is missing or not the size of the hi-def sheet")
	img.convert(Image.FORMAT_RGBA8)
	h.convert(Image.FORMAT_RGBA8)
	var a: PackedByteArray = img.get_data()
	var b: PackedByteArray = h.get_data()
	var w := img.get_width()
	var w2 := w * 2
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var rows := int(sp.get("facings", 8))
	var frames: Array = sp.frames
	var both := 0
	var any := 0
	var solid := 0
	var varied := 0
	var worst := 1.0
	var worst_at := ""
	for c in frames.size():
		for r in ([1, 5] if rows == 8 else [0, 2]):
			var cb := 0
			var ca := 0
			for y in fh:
				var yy: int = int(r) * fh + y
				for x in fw:
					var xx := c * fw + x
					var p := a[(yy * w + xx) * 4 + 3] > 127
					var i0: int = (yy * 2 * w2 + xx * 2) * 4
					var i1: int = i0 + w2 * 4
					var q := int(b[i0 + 3] > 127) + int(b[i0 + 7] > 127) + int(b[i1 + 3] > 127) + int(b[i1 + 7] > 127)
					if p and q >= 2:
						cb += 1
					if p or q >= 2:
						ca += 1
					if q == 4:
						solid += 1
						if b[i0] != b[i0 + 4] or b[i0] != b[i1] or b[i0] != b[i1 + 4] or b[i0 + 1] != b[i0 + 5] or b[i0 + 1] != b[i1 + 1] or b[i0 + 1] != b[i1 + 5]:
							varied += 1
			both += cb
			any += ca
			var iou := float(cb) / float(maxi(1, ca))
			if ca > 20 and iou < worst:
				worst = iou
				worst_at = "%s row %d" % [String(frames[c]), r]
	var all := float(both) / float(maxi(1, any))
	if all < 0.82:
		errs.append("hi-def poses do not sit where the normal ones do (overlap %.2f, needs 0.82)" % all)
	if worst < 0.55:
		errs.append("hi-def frame %s does not match the normal frame (overlap %.2f, needs 0.55)" % [worst_at, worst])
	if not bool(hd.get("upscaled", false)) and float(varied) / float(maxi(1, solid)) < 0.10:
		errs.append("hi-def sheet looks like the normal sheet enlarged (%.0f%% of pixel blocks carry detail, needs 10%%)" % (100.0 * float(varied) / float(maxi(1, solid))))
	if strip != "" and errs.is_empty():
		var order: Array = []
		var names: Array = []
		if inf:
			for st in INF_SETS:
				names.append_array(st[1])
				names.append("")
		else:
			for k in ["idle12", "move12", "fire12", "reload12"]:
				if (sp.anim61 as Dictionary).get(k) is Array:
					names.append_array(sp.anim61[k])
					names.append("")
		for nm in names:
			if String(nm) == "":
				order.append(-1)
			elif frames.has(nm):
				order.append(frames.find(nm))
		_strip_cols(id + "@2x", h, fw * 2, fh * 2, rows, order, strip)
	return errs


static func _count(img: Image, x0: int, y0: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			if img.get_pixel(x0 + x, y0 + y).a > OPAQUE:
				n += 1
	return n


static func _edge(img: Image, x0: int, y0: int, w: int, h: int) -> int:
	var n := 0
	for x in w:
		n += int(img.get_pixel(x0 + x, y0).a > OPAQUE) + int(img.get_pixel(x0 + x, y0 + h - 1).a > OPAQUE)
	for y in h:
		n += int(img.get_pixel(x0, y0 + y).a > OPAQUE) + int(img.get_pixel(x0 + w - 1, y0 + y).a > OPAQUE)
	return n


static func _diff(a: Image, b: Image, ax: int, ay: int, bx: int, by: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			var p := a.get_pixel(ax + x, ay + y)
			var q := b.get_pixel(bx + x, by + y)
			if (p.a > OPAQUE) != (q.a > OPAQUE) or (p.a > OPAQUE and (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) > 0.06):
				n += 1
	return n


## One picture per unit: for two facings, every ANIM12 frame in play order (idle | move | fire | reload | turns).
func _strip(id: String, img: Image, fw: int, fh: int, rows: int, frames: Array, cols: Dictionary, dir: String) -> void:
	var order: Array = []
	for k in ["idle12", "move12", "fire12", "reload12", "turn_l12", "turn_r12"]:
		if cols.has(k):
			order.append_array(cols[k])
			order.append(-1)
	_strip_cols(id, img, fw, fh, rows, order, dir)


func _strip_cols(id: String, img: Image, fw: int, fh: int, rows: int, order: Array, dir: String) -> void:
	var z := 3 if fw <= 60 else (2 if fw <= 130 else 1)
	var rr: Array = ROWS_STRIP if rows == 8 else [0, 1]
	var gap := 4
	var w := 0
	for c in order:
		w += fw * z + 2 if int(c) >= 0 else gap * 3
	var out := Image.create(w, (fh * z + 2) * rr.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color8(96, 104, 92))
	for ri in rr.size():
		var x := 0
		for c in order:
			if int(c) < 0:
				out.fill_rect(Rect2i(x + gap, ri * (fh * z + 2), gap, fh * z), Color8(40, 44, 40))
				x += gap * 3
				continue
			var cell := img.get_region(Rect2i(int(c) * fw, int(rr[ri]) * fh, fw, fh))
			if z > 1:
				cell.resize(fw * z, fh * z, Image.INTERPOLATE_NEAREST)
			out.blend_rect(cell, Rect2i(0, 0, fw * z, fh * z), Vector2i(x, ri * (fh * z + 2)))
			x += fw * z + 2
	DirAccess.make_dir_recursive_absolute(dir)
	out.save_png(dir.path_join(id + ".png"))


## MOTION12 (--motion, docs/g12/MOTION12_CONTRACT.md): real gaits, rolling wheels, running tracks, spinning parts on
## their own layer, and recoil. Prints
##   MOTION12_CHECK group=<g> units=<n> ok=<n> fail=<n> walker=<n> wheeled=<n> tracked=<n> spin=<n> armed=<n>
const KINDS12 := ["walker", "wheeled", "tracked", "spin", "jet", "hover", "static"]
const PLANTED_M := 0.02


func _motion(group: String, man: Dictionary, gdir: String, strip: String, only: String) -> void:
	var veh: Dictionary = man.get("vehicles", {})
	var n := 0
	var ok := 0
	var fail := 0
	var tally := {"walker": 0, "wheeled": 0, "tracked": 0, "spin": 0, "armed": 0}
	var ids: Array = veh.keys()
	ids.sort()
	for id in ids:
		if only != "" and String(id) != only:
			continue
		var sp: Dictionary = veh[id]
		var a = sp.get("anim61")
		if not (a is Dictionary) or not (a as Dictionary).has("v") or sp.has("anim12_skip"):
			continue
		n += 1
		var errs := _motion_unit(String(id), sp, gdir, strip, tally)
		if errs.is_empty():
			ok += 1
		else:
			fail += 1
			for e in errs:
				print("  FAIL %s: %s" % [id, e])
	print("MOTION12_CHECK group=%s units=%d ok=%d fail=%d walker=%d wheeled=%d tracked=%d spin=%d armed=%d" % [group, n, ok, fail,
		int(tally.walker), int(tally.wheeled), int(tally.tracked), int(tally.spin), int(tally.armed)])
	quit(1 if fail > 0 else 0)


func _motion_unit(id: String, sp: Dictionary, gdir: String, strip: String, tally: Dictionary) -> Array:
	var errs: Array = []
	var a: Dictionary = sp.anim61
	var fw := int(sp.fw)
	var fh := int(sp.fh)
	var rows := int(sp.get("facings", 8))
	var frames: Array = sp.frames
	var m = a.get("motion12")
	if not (m is Dictionary) or not ((m as Dictionary).get("kinds") is Array) or ((m as Dictionary).kinds as Array).is_empty():
		return ["no anim61.motion12.kinds"]
	var kinds: Array = m.kinds
	for k in kinds:
		if not KINDS12.has(String(k)):
			errs.append("unknown kind '%s'" % String(k))
	var img := Image.load_from_file(gdir + String(sp.file))
	if img == null or img.get_width() != fw * frames.size() or img.get_height() != fh * rows:
		return ["sheet does not load or is not the size the manifest says"]
	var mv: Array = a.get("move12", []) if a.get("move12") is Array else []
	var mt := float(a.get("move12_tile", 1.5))
	var cyc_m := 4.0 / maxf(mt, 0.001)   # metres travelled in one move12 cycle (a tile is 4 m)
	# 1. walkers
	if kinds.has("walker"):
		tally.walker += 1
		if mv.size() < 8:
			errs.append("a walker needs 8 or more move12 frames, has %d" % mv.size())
		for k in ["turnstep12_l", "turnstep12_r"]:
			if not (a.get(k) is Array) or (a[k] as Array).size() < 4:
				errs.append("anim61.%s needs 4 or more frames" % k)
			else:
				for nm in a[k]:
					if frames.find(String(nm)) < 0:
						errs.append("%s names a frame that is not on the sheet: %s" % [k, String(nm)])
		var g = m.get("gait")
		if not (g is Dictionary) or not (g.get("feet_x") is Array) or not (g.get("feet_z") is Array):
			errs.append("no motion12.gait {legs, duty, stride_m, phase, feet_x, feet_z}")
		elif (g.feet_x as Array).size() != mv.size() or (g.feet_z as Array).size() != mv.size():
			errs.append("gait.feet_x / feet_z need one entry per move12 frame")
		else:
			var legs := int(g.get("legs", 0))
			var stride := float(g.get("stride_m", 0.0))
			var nf := mv.size()
			var step := stride / float(nf)
			var min_planted := legs
			var slide := 0.0
			var lifts := []
			lifts.resize(maxi(legs, 0))
			lifts.fill(false)
			var shape_ok := legs >= 2
			for f in nf:
				if (g.feet_x[f] as Array).size() != legs or (g.feet_z[f] as Array).size() != legs:
					shape_ok = false
			if not shape_ok:
				errs.append("gait: every frame needs one feet_x and one feet_z value per leg (legs=%d)" % legs)
			else:
				for f in nf:
					var f2 := (f + 1) % nf
					var planted := 0
					for l in legs:
						var z := float(g.feet_z[f][l])
						if z <= PLANTED_M:
							planted += 1
							if float(g.feet_z[f2][l]) <= PLANTED_M:   # planted across the step: it goes back at body speed
								slide = maxf(slide, absf((float(g.feet_x[f][l]) - float(g.feet_x[f2][l])) - step))
						else:
							lifts[l] = true
					min_planted = mini(min_planted, planted)
				var need := 3 if legs == 4 else (maxi(1, legs / 2) if legs > 4 else 1)
				if min_planted < need:
					errs.append("gait: only %d of %d feet on the ground in some frame (needs %d)" % [min_planted, legs, need])
				if slide > 0.15 * step + 0.01:
					errs.append("gait: a planted foot slides %.3f m against a body step of %.3f m" % [slide, step])
				if lifts.has(false):
					errs.append("gait: a leg never leaves the ground")
				if legs == 4 and float(g.get("duty", 0.0)) < 0.6:
					errs.append("gait: a four-legged walk needs duty 0.6 or more, has %.2f" % float(g.get("duty", 0.0)))
				if legs == 4 and g.get("phase") is Array and (g.phase as Array).size() == 4:
					var ph: Array = []
					for v in g.phase:
						ph.append(fposmod(float(v), 1.0))
					ph.sort()
					var gapmin := 1.0
					for i in 4:
						gapmin = minf(gapmin, fposmod(float(ph[(i + 1) % 4]) - float(ph[i]), 1.0) if i < 3 else 1.0 - float(ph[3]) + float(ph[0]))
					if gapmin < 0.15:
						errs.append("gait: two legs of a four-legged walk swing together (phase gap %.2f)" % gapmin)
				elif legs == 4:
					errs.append("gait.phase needs four values")
				if stride <= 0.0 or absf(stride - cyc_m) > 0.1 * cyc_m:
					errs.append("gait: stride %.2f m per cycle but move12_tile %.2f plays a cycle every %.2f m" % [stride, mt, cyc_m])
	# 2. wheels and tracks
	if kinds.has("wheeled"):
		tally.wheeled += 1
		if mv.size() < 6:
			errs.append("a wheeled vehicle needs 6 or more move12 frames, has %d" % mv.size())
		var r = m.get("roll")
		if not (r is Dictionary) or float(r.get("wheel_r_m", 0.0)) <= 0.0 or mv.is_empty():
			errs.append("no motion12.roll {wheel_r_m, deg_per_frame, sym}")
		else:
			var per_frame := cyc_m / float(mv.size())
			var rolled := deg_to_rad(float(r.get("deg_per_frame", 0.0))) * float(r.wheel_r_m)
			if absf(rolled - per_frame) > 0.15 * per_frame:
				errs.append("wheel rolls %.3f m a frame but the vehicle travels %.3f m a frame" % [rolled, per_frame])
			var per := 360.0 / float(maxi(1, int(r.get("sym", 1))))
			var rem := fposmod(float(r.get("deg_per_frame", 0.0)) * float(mv.size()), per)
			if minf(rem, per - rem) > 2.0:
				errs.append("wheel cycle does not close: %d frames of %.1f deg on a wheel that repeats every %.1f deg" % [mv.size(), float(r.get("deg_per_frame", 0.0)), per])
	if kinds.has("tracked"):
		tally.tracked += 1
		if mv.size() < 6:
			errs.append("a tracked vehicle needs 6 or more move12 frames, has %d" % mv.size())
		var tk = m.get("track")
		if not (tk is Dictionary) or float(tk.get("pitch_m", 0.0)) <= 0.0:
			errs.append("no motion12.track {pitch_m}")
		else:
			var links := cyc_m / float(tk.pitch_m)
			if roundf(links) < 1.0 or absf(links - roundf(links)) > 0.1:
				errs.append("track: one move12 cycle is %.2f m = %.2f links of %.3f m; it must be a whole number" % [cyc_m, links, float(tk.pitch_m)])
	if (kinds.has("walker") or kinds.has("wheeled") or kinds.has("tracked")) and not mv.is_empty():
		for i in mv.size():   # every step of the cycle shows
			var c0 := frames.find(String(mv[i]))
			var c1 := frames.find(String(mv[(i + 1) % mv.size()]))
			if c0 < 0 or c1 < 0 or _diff(img, img, c0 * fw, fh, c1 * fw, fh, fw, fh) < 4:
				errs.append("move12 frames %d and %d look the same" % [i, (i + 1) % mv.size()])
				break
	# 3. spinning parts
	var spin_img: Image = null
	var sn := 0
	if kinds.has("spin"):
		tally.spin += 1
		var s = sp.get("spin12")
		if not (s is Dictionary) or String(s.get("file", "")) == "":
			errs.append("no spin12 {file, n, part, hz, ramp_s} on the sprite entry")
		else:
			sn = int(s.get("n", 0))
			spin_img = Image.load_from_file(gdir + String(s.file))
			if sn < 4:
				errs.append("spin12 needs 4 or more phases, has %d" % sn)
			if spin_img == null:
				errs.append("spin sheet %s does not load" % String(s.file))
			elif spin_img.get_width() != fw * sn or spin_img.get_height() != fh * rows:
				errs.append("spin sheet is %dx%d, needs %d phases of %dx%d on %d rows" % [spin_img.get_width(), spin_img.get_height(), sn, fw, fh, rows])
				spin_img = null
			elif sn >= 4:
				var shown := 0
				var same := ""
				for r in rows:
					var c := _count_a(spin_img, 0, r * fh, fw, fh)
					if c < 6:
						continue
					shown += 1
					for p in sn:
						var d := _diff_a(spin_img, p * fw, r * fh, ((p + 1) % sn) * fw, r * fh, fw, fh)
						if d < maxi(4, int(c * 0.06)) and same == "":
							same = "phases %d and %d differ by %d px on row %d (part is %d px)" % [p, (p + 1) % sn, d, r, c]
				if shown * 2 < rows:
					errs.append("the spinning part shows on %d of %d facing rows" % [shown, rows])
				if same != "":
					errs.append("spin: " + same)
			var hz = s.get("hz")
			var part := String(s.get("part", ""))
			if not (hz is Dictionary) or not ["rotor", "prop", "fan", "cutter"].has(part):
				errs.append("spin12 needs part (rotor | prop | fan | cutter) and hz {idle, move, work}")
			elif part == "cutter":
				if not (float(hz.get("idle", 0.0)) > 0.0 and float(hz.get("move", 0.0)) > float(hz.get("idle", 0.0)) \
						and float(hz.get("work", 0.0)) > float(hz.get("move", 0.0))) or float(s.get("ramp_s", 0.0)) <= 0.0:
					errs.append("a cutter head turns at rest, faster when driving, fastest when boring, with ramp_s > 0; has hz %s ramp %s" % [str(hz), str(s.get("ramp_s"))])
			else:
				var lo := 8.0 if part == "fan" else 16.0
				if float(hz.get("idle", 0.0)) < lo or float(hz.get("move", 0.0)) < lo:
					errs.append("a %s turns at %d phases a second or more; has hz %s" % [part, int(lo), str(hz)])
			if sp.get("hd") is Dictionary:
				var hf := String(s.get("hd_file", ""))
				var himg: Image = Image.load_from_file(gdir + hf) if hf != "" else null
				if himg == null or himg.get_width() != fw * sn * 2 or himg.get_height() != fh * rows * 2:
					errs.append("spin12.hd_file is missing or not exactly twice the spin sheet")
	# 4. recoil
	if a.get("fire12") is Array:
		tally.armed += 1
		var fl: Array = a.fire12
		if fl.size() < 4:
			errs.append("fire12 needs 4 or more frames, has %d" % fl.size())
		var kick := float(a.get("kick12", -1.0))
		if kick < 0.01 or kick > 0.6:
			errs.append("anim61.kick12 (metres) must be 0.01 to 0.6, has %s" % str(a.get("kick12")))
		var ic := frames.find("idle")
		if ic >= 0 and fl.size() >= 2:
			var dmax := 0
			var dlast := 0
			for i in fl.size():
				var ci := frames.find(String(fl[i]))
				if ci < 0:
					continue
				var d := _diff(img, img, ci * fw, fh, ic * fw, fh, fw, fh)
				dmax = maxi(dmax, d)
				if i == fl.size() - 1:
					dlast = d
			if dmax > 0 and float(dlast) > 0.7 * float(dmax):
				errs.append("the last fire12 frame has not settled (%d px from idle, peak %d)" % [dlast, dmax])
	if strip != "":
		var order: Array = []
		for k in ["move12", "turnstep12_l", "fire12"]:
			if a.get(k) is Array:
				for nm in a[k]:
					if frames.find(String(nm)) >= 0:
						order.append(frames.find(String(nm)))
				order.append(-1)
		_strip_cols(id + "_motion", img, fw, fh, rows, order, strip)
		if spin_img != null:   # the layer over the idle frame, phase by phase
			var ic2 := maxi(0, frames.find("idle"))
			var comp := Image.create(fw * sn, fh * rows, false, Image.FORMAT_RGBA8)
			for p in sn:
				comp.blit_rect(img, Rect2i(ic2 * fw, 0, fw, fh * rows), Vector2i(p * fw, 0))
			comp.blend_rect(spin_img, Rect2i(0, 0, fw * sn, fh * rows), Vector2i(0, 0))
			var so: Array = []
			for p in sn:
				so.append(p)
			_strip_cols(id + "_spin", comp, fw, fh, rows, so, strip)
	return errs


## Pixels that show at all (a spin layer is partly see-through).
static func _count_a(img: Image, x0: int, y0: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			if img.get_pixel(x0 + x, y0 + y).a > 0.08:
				n += 1
	return n


static func _diff_a(img: Image, ax: int, ay: int, bx: int, by: int, w: int, h: int) -> int:
	var n := 0
	for y in h:
		for x in w:
			var p := img.get_pixel(ax + x, ay + y)
			var q := img.get_pixel(bx + x, by + y)
			if absf(p.a - q.a) > 0.12 or (p.a > 0.08 and (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) > 0.08):
				n += 1
	return n
