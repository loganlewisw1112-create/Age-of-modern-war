extends SceneTree
## G13 UGV fleet animated sheets (docs/g13/ugv/UGV_FLEET_SPEC.md section 5a). Models: tools/art/g13_ugv_models.gd.
## For each variant: one sheet per state (8 facing rows x frames; row r = yaw r * 45 deg via g7_cn_vehicles.row_yaw,
## house fact rb.rows8), its @2x (the model built at twice the size, not upscaled), team masks beside both, and the
## tier-3 kit overlay sheets (ow = weapon kit, oa = armor kit) for idle / move / fire as the pixels the kit adds or
## changes on the base frame (same cell, same pivot). Writes <out>/<id>/... and <out>/<id>/<id>_manifest.json.
##   godot --headless --path . -s tools/art/g13_ugv_sheet.gd -- --ids=a,b --out=<dir> [--hk=1,2]
const U = preload("res://tools/art/g13_ugv_models.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")

const ROWS := 8
const CANVAS := {"L": [150, 110, Vector2(75, 72)], "M": [210, 160, Vector2(105, 105)], "H": [250, 190, Vector2(125, 125)]}
const FPS := {"idle": 4, "move": 10, "fire": 12, "fire_aux": 12, "brace": 10, "jam": 8, "launch": 12, "repair": 8, "death": 8, "wreck": 1}
const LOOP := {"idle": true, "move": true, "fire": false, "fire_aux": false, "brace": false, "jam": true, "launch": false, "repair": true, "death": false, "wreck": false}
## Repair plays docked in the UGV Bay: the two facings along the bay's service lanes.
const REPAIR_ROWS := [0, 4]


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var out := String(args.get("out", "res://assets/art/g13_ugv/units"))
	var ids: Array = U.IDS if not args.has("ids") else Array(String(args.ids).split(","))
	var hks: Array = [1, 2]
	if args.has("hk"):
		hks = []
		for x in String(args.hk).split(","):
			hks.append(int(x))
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var n := _unit(String(id), out, hks)
		print("G13_UGV_SHEET %s %d cells %d ms" % [id, n, Time.get_ticks_msec() - t0])
	quit()


static func has_aux(id: String) -> bool:
	return U.hull_of(id) != "L"


## Frame parameter lists per state.
static func frames(id: String, state: String) -> Array:
	var hk := U.hull_of(id)
	var pitch := 0.16 if hk == "L" else 0.24
	var out: Array = []
	match state:
		"idle":
			for i in 4:
				out.append({"bob": i / 4.0, "scan": i / 4.0})
		"move":
			for i in 6:
				out.append({"D": i * 2.0 * pitch / 6.0, "bob": i / 6.0, "scan": 0.0})
		"fire", "fire_aux":
			var fl := [1.6, 0.7, 0.0, 0.0]
			var rc := [1.0, 0.7, 0.35, 0.0]
			for i in 4:
				out.append({"flash": fl[i], "rec": rc[i], "shot": "aux" if state == "fire_aux" else "main",
					"brace": 1.0 if U.role_of(id) == "breaker" and state == "fire" and hk == "L" else 0.0})
		"brace":
			for i in 6:
				out.append({"brace": i / 5.0, "elev": 0.2 * i / 5.0})
		"jam":
			for i in 4:
				out.append({"jam": (i + 1) / 4.0, "tyaw": 0.05 * sin(i * PI * 0.5), "bob": i / 4.0})
		"launch":
			for i in 6:
				out.append({"D": i * pitch * 0.6, "dust": 1.0 - i * 0.12, "_pitch": 0.07 * (1.0 - i / 5.0), "_lift": 0.05 * (1.0 - i / 5.0)})
		"repair":
			for i in 6:
				out.append({"hatch": minf(1.0, i / 2.0), "spark": (i - 2) / 4.0 if i >= 2 else 0.0})
		"death":
			for i in 6:
				out.append({"burn": (i + 1) / 6.0, "tyaw": 0.1 * i / 5.0})
		"wreck":
			out.append({"wreck": true})
	return out


static func states(id: String) -> Array:
	var s := ["idle", "move", "fire"]
	if has_aux(id):
		s.append("fire_aux")
	s.append_array(["brace", "jam", "launch", "repair", "death", "wreck"])
	return s


## One cell -> [img, mask]. Death and wreck frames: the hull is rendered without fire, charred (darkened,
## desaturated, lights dead: reviewer finding "wreck looks like a live drone"), then the fire is laid on top.
static func cell(id: String, r: int, a: Dictionary, k: int) -> Array:
	var burn := float(a.get("burn", 0.0))
	var wreck := bool(a.get("wreck", false))
	if burn <= 0.0 and not wreck:
		return _cell(id, r, a, k)
	var a1 := a.duplicate()
	a1["nofire"] = true
	var base := _cell(id, r, a1, k)
	_char(base[0], 0.62 if wreck else 0.6 * burn)
	var a2 := a.duplicate()
	a2["fire_only"] = true
	var fx := _cell(id, r, a2, k, false)
	(base[0] as Image).blend_rect(fx[0], Rect2i(Vector2i.ZERO, (fx[0] as Image).get_size()), Vector2i.ZERO)
	return base


## Burnt-out look: pull every drawn pixel toward soot (keeps alpha), killing the cyan glow.
static func _char(img: Image, amt: float) -> void:
	if amt <= 0.0:
		return
	var soot := Color(0.11, 0.095, 0.08)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var l := c.get_luminance()
			var g := Color(l, l * 0.96, l * 0.9)
			var o := c.lerp(g, minf(1.0, amt * 1.4)).lerp(soot, amt)
			img.set_pixel(x, y, Color(o.r, o.g, o.b, c.a))


static func _cell(id: String, r: int, a: Dictionary, k: int, shadow := true) -> Array:
	var cd: Array = CANVAS[U.hull_of(id)]
	var w: int = int(cd[0]) * k
	var h: int = int(cd[1]) * k
	var o: Vector2 = (cd[2] as Vector2) * k
	var cv = P.Canvas.new(w, h)
	var kk := float(k) * U.size_k(id)          # design units -> true size (owner: smaller than a tank) -> @k
	U.K = kk
	var T := M.pose(o, V7.row_yaw(r), Vector3(0, 0, float(a.get("_lift", 0.0))), float(a.get("_pitch", 0.0)))
	var S: Array = []
	U.build(S, T, id, a)
	_scale(S, kk)
	if shadow:
		M.shadow(cv, S, o)
	M.render_z(cv, S, o, 7)
	C.selout(cv)
	if k >= 2:
		C.selout(cv)
	U.K = 1.0
	return [cv.img, cv.mask]


static func _scale(S: Array, k: float) -> void:
	for p in S:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw


## Kit overlay: pixels of `kit` that differ from `base` (the kit and whatever it covers), else transparent.
static func diff(base: Image, kit: Image) -> Image:
	var o := Image.create(kit.get_width(), kit.get_height(), false, Image.FORMAT_RGBA8)
	for y in kit.get_height():
		for x in kit.get_width():
			var c := kit.get_pixel(x, y)
			if not c.is_equal_approx(base.get_pixel(x, y)):
				o.set_pixel(x, y, c if c.a > 0.0 else Color(0, 0, 0, 0))
	return o


static func _union(imgs: Array) -> Rect2i:
	var u := Rect2i()
	for im: Image in imgs:
		var r := im.get_used_rect()
		if r.size.x == 0:
			continue
		u = r if u.size.x == 0 else u.merge(r)
	return u.grow(1)


## Lays cells (rows x cols) cropped to their union rect into one sheet image.
static func compose(grid: Array, rect: Rect2i) -> Image:
	var rows := grid.size()
	var cols := (grid[0] as Array).size()
	var out := Image.create(rect.size.x * cols, rect.size.y * rows, false, Image.FORMAT_RGBA8)
	for r in rows:
		for c in cols:
			out.blit_rect(grid[r][c], rect, Vector2i(c * rect.size.x, r * rect.size.y))
	return out


func _unit(id: String, out: String, hks: Array) -> int:
	var dir := out.path_join(id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var man := {"id": id, "name": U.NAMES[id], "group": "g13_ugv", "hull": U.hull_of(id), "role": U.role_of(id),
		"rows": ROWS, "row_yaw_deg": [], "states": {}, "spec": "docs/g13/ugv/UGV_FLEET_SPEC.md 5a",
		"scale": "true size, 4 m per 64x32 tile (g7_cn_mesh); hull length L 1.6 m, M 2.4 m, H 3.5 m (owner: smaller than a tank)", "team_mask": "white = team colour, sheet pixels there are greyscale"}
	for r in ROWS:
		man.row_yaw_deg.append(rad_to_deg(V7.row_yaw(r)))
	var n := 0
	for k: int in hks:
		var sfx := "" if k == 1 else "@%dx" % k
		var cd: Array = CANVAS[U.hull_of(id)]
		var o: Vector2 = (cd[2] as Vector2) * k
		# muzzle screen offsets from the pivot per row (main weapon, turret forward)
		var mz: Array = []
		for r in ROWS:
			var p := M.scr_w(o, M.wm(M.pose(Vector2.ZERO, V7.row_yaw(r)), U.muzzle(id)) * k * U.size_k(id))
			mz.append([snappedf(p.x - o.x, 0.1), snappedf(p.y - o.y, 0.1)])
		if k == 1:
			man["muzzle"] = mz
		for st: String in states(id):
			var fr := frames(id, st)
			var rows: Array = REPAIR_ROWS if st == "repair" else range(ROWS)
			var gi: Array = []
			var gm: Array = []
			var go: Dictionary = {"ow": [], "oa": []}
			var kits := st in ["idle", "move", "fire", "fire_aux"]
			for r: int in rows:
				var ri: Array = []
				var rm: Array = []
				var ko: Dictionary = {"ow": [], "oa": []}
				for a: Dictionary in fr:
					var c := cell(id, r, a, k)
					ri.append(c[0])
					rm.append(c[1])
					n += 1
					if kits:
						for kk: String in ["ow", "oa"]:
							var a2 := a.duplicate()
							a2[kk] = true
							var c2 := cell(id, r, a2, k)
							ko[kk].append([diff(c[0], c2[0]), diff(c[1], c2[1])])
							n += 1
				gi.append(ri)
				gm.append(rm)
				if kits:
					go.ow.append(ko.ow)
					go.oa.append(ko.oa)
			var all: Array = []
			for row in gi:
				all.append_array(row)
			if kits:
				for kk in ["ow", "oa"]:
					for row in go[kk]:
						for pr in row:
							all.append(pr[0])
			var rect := _union(all)
			var base := "%s_%s" % [id, st]
			compose(gi, rect).save_png(ProjectSettings.globalize_path(dir.path_join(base + sfx + ".png")))
			compose(gm, rect).save_png(ProjectSettings.globalize_path(dir.path_join(base + sfx + "_mask.png")))
			var ent: Dictionary = man.states.get(st, {})
			ent["file"] = base + ".png"
			ent["frames"] = fr.size()
			ent["fps"] = FPS[st]
			ent["loop"] = LOOP[st]
			ent["rows"] = rows
			ent[("cell" if k == 1 else "cell" + sfx)] = [rect.size.x, rect.size.y]
			ent[("pivot" if k == 1 else "pivot" + sfx)] = [o.x - rect.position.x, o.y - rect.position.y]
			if kits:
				var ov: Dictionary = ent.get("overlays", {})
				for kk: String in ["ow", "oa"]:
					var oi: Array = []
					var om: Array = []
					for row in go[kk]:
						var a1: Array = []
						var a2: Array = []
						for pr in row:
							a1.append(pr[0])
							a2.append(pr[1])
						oi.append(a1)
						om.append(a2)
					compose(oi, rect).save_png(ProjectSettings.globalize_path(dir.path_join(base + "_" + kk + sfx + ".png")))
					compose(om, rect).save_png(ProjectSettings.globalize_path(dir.path_join(base + "_" + kk + sfx + "_mask.png")))
					ov[kk] = base + "_" + kk + ".png"
				ent["overlays"] = ov
			man.states[st] = ent
	man["overlay_note"] = "ow = Weapon tier-3 kit, oa = Armor tier-3 kit: draw over the base frame (same cell, same pivot)."
	var f := FileAccess.open(ProjectSettings.globalize_path(dir.path_join(id + "_manifest.json")), FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "\t"))
	f.close()
	return n
