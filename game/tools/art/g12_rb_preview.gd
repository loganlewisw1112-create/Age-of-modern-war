extends SceneTree
## REBUILD12 preview (docs/g12/REBUILD12_CONTRACT.md): render one mesh model at every facing row, in one or more
## poses, beside the older picture it replaces. Writes one contact PNG; changes nothing else.
##   godot --headless --path . -s tools/art/g12_rb_preview.gd -- --lib=res://tools/art/g12_rb_armor_models.gd
##       --fn=a_laser_tank "--out=<abs png>" [--old=<unit id>] [--pose=t:0.25,rec:1 ...] [--rows=8|4] [--k=1|2]
##       [--lift=<m>] [--zoom=3] [--id=<unit id passed as first argument, for build(id, S, T, a) style libraries>]
## The model is `static func <fn>(S: Array, T: Dictionary, a := {})`, metres, x forward, y right, z up.
## --pose may be given several times: each one adds a row of cells (use it to look at a gait or a recoil sequence).
## --rows=4 renders the four Shadow Coalition rows (row q serves headings 2q-1 and 2q, so it is drawn between them).
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const L = preload("res://tools/art/g12_lib.gd")


static func row_yaw(r: int, rows: int) -> float:
	return V7.row_yaw(r) if rows == 8 else r * PI / 2.0 - PI / 8.0


func _init() -> void:
	var lib := ""
	var fn := ""
	var out := ""
	var old := ""
	var uid := ""
	var rows := 8
	var k := 1.0
	var zoom := 3
	var lift := 0.0
	var poses: Array = []
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--lib="):
			lib = s.substr(6)
		elif s.begins_with("--fn="):
			fn = s.substr(5)
		elif s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--old="):
			old = s.substr(6)
		elif s.begins_with("--id="):
			uid = s.substr(5)
		elif s.begins_with("--rows="):
			rows = int(s.substr(7))
		elif s.begins_with("--k="):
			k = float(s.substr(4))
		elif s.begins_with("--zoom="):
			zoom = int(s.substr(7))
		elif s.begins_with("--lift="):
			lift = float(s.substr(7))
		elif s.begins_with("--pose="):
			poses.append(_pose(s.substr(7)))
	if poses.is_empty():
		poses.append({})
	var scr = load(lib) if lib != "" else null
	if scr == null or fn == "" or out == "":
		print("RB_PREVIEW needs --lib, --fn and --out (lib did not load: %s)" % lib)
		quit(1)
		return
	var cells: Array = []
	for a in poses:
		for r in rows:
			var w := int(420 * k)
			var cv = P.Canvas.new(w, w)
			var o := Vector2(w * 0.5, w * 0.62)
			var S: Array = []
			var f := func(S2, T2):
				if uid != "":
					scr.call(fn, uid, S2, T2, a)
				else:
					scr.call(fn, S2, T2, a)
			if k == 1.0:
				f.call(S, M.pose(o, row_yaw(r, rows), Vector3(0, 0, lift)))
			else:
				CM._place(f, S, M.pose(o, row_yaw(r, rows)), k, Vector3(0, 0, lift * k))
			M.shadow(cv, S, o)
			M.render_z(cv, S, o, 12)
			var u: Rect2i = (cv.img as Image).get_used_rect()
			cells.append({"img": cv.img, "pivot": o, "label": "%s row %d" % [fn.left(18), r],
				"sub": "%dx%d px  %s" % [u.size.x, u.size.y, _label(a)]})
	if old != "":
		var root := ProjectSettings.globalize_path("res://")
		for g in ["g12_fit", "g12_anim"]:
			var bdir: String = root + ".plan/s12/base/" + String(g) + "/"
			var man = JSON.parse_string(FileAccess.get_file_as_string(bdir + "manifest.json"))
			if not (man is Dictionary):
				continue
			for sec in ["vehicles", "infantry"]:
				var d = man.get(sec)
				if not (d is Dictionary) or not (d as Dictionary).has(old):
					continue
				var sp: Dictionary = d[old]
				var img := Image.load_from_file(bdir + String(sp.file))
				var fw := int(sp.fw)
				var fh := int(sp.fh)
				var ic := maxi(0, (sp.frames as Array).find("idle"))
				var orow := int(sp.get("facings", 8))
				for r in orow:
					var c := img.get_region(Rect2i(ic * fw, r * fh, fw, fh))
					var u := c.get_used_rect()
					cells.append({"img": c, "pivot": Vector2(float(sp.pivot[0]), float(sp.pivot[1])), "label": "OLD %s row %d" % [old.left(14), r],
						"sub": "%dx%d px  cell %dx%d" % [u.size.x, u.size.y, fw, fh]})
	L.sheet(cells, rows, zoom, "REBUILD12 PREVIEW  %s::%s  (%d rows, x%d)%s" % [lib.get_file(), fn, rows, int(k), "  LAST ROWS: THE OLD PICTURE" if old != "" else ""], out)
	print("RB_PREVIEW %s::%s cells=%d -> %s" % [lib.get_file(), fn, cells.size(), out])
	quit(0)


static func _pose(s: String) -> Dictionary:
	var d := {}
	for kv in s.split(",", false):
		var p := kv.split(":")
		if p.size() != 2:
			continue
		var v := String(p[1])
		if v == "true" or v == "false":
			d[String(p[0])] = v == "true"
		elif v.is_valid_float():
			d[String(p[0])] = float(v)
		else:
			d[String(p[0])] = v
	return d


static func _label(a: Dictionary) -> String:
	var s := ""
	for kk in a:
		s += "%s=%s " % [String(kk), str(a[kk])]
	return s.left(26)
