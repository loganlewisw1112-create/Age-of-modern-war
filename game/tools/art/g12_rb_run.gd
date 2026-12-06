extends SceneTree
## REBUILD12 scratch build (docs/g12/REBUILD12_CONTRACT.md, lane rb_core). Builds the given rebuilt units from their
## models with tools/art/g12_rb.gd and writes them OUTSIDE assets/:
##   <out>/<group>/manifest.json (merged: ids already there from an earlier run are kept), <out>/<group>/units/*.png,
##   <out>/strips/<id>.png: old beside new, every old frame, facing rows 1, 3, 5, 7 (top line of each pair: old).
##   godot --headless --path . -s tools/art/g12_rb_run.gd -- --ids=a_ugv,g71_ugv_mg "--out=<abs dir>"
## Prints one "RB ..." line per unit, "RB_FAIL <id>: <why>" for a unit that cannot be built, and
##   RB_RUN ids=<n> ok=<n> fail=<n> out=<dir>
## Exit code 1 when any unit failed.
##   -- --snapshot   (re)writes the tracked baseline tools/art/g12_rb_base.json from .plan/s12/base/ for every lane
##                   UNITS id and the g10_coalition soldiers not in g12_fit; prints RB_SNAPSHOT units=<n> missing=[...]
##   --nobase        build without touching .plan/s12/base/ at all (no strips): proves the build needs only the
##                   tracked snapshot
const RB = preload("res://tools/art/g12_rb.gd")
const STRIP_ROWS := [1, 3, 5, 7]


func _init() -> void:
	var ids: Array = []
	var out := ""
	var nobase := OS.get_cmdline_user_args().has("--nobase")
	if OS.get_cmdline_user_args().has("--snapshot"):
		var w: Array = RB.write_snapshot()
		print("RB_SNAPSHOT units=%d missing=%s file=%s" % [int(w[0]), str(w[1]), RB.SNAP])
		quit(0 if (w[1] as Array).is_empty() else 1)
		return
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--ids="):
			for x in s.substr(6).split(",", false):
				ids.append(String(x).strip_edges())
		elif s.begins_with("--out="):
			out = s.substr(6).replace("\\", "/").trim_suffix("/")
	if ids.is_empty() or out == "" or out.contains("/assets/"):
		print("RB_RUN needs --ids=<a,b> and an absolute --out=<dir> outside assets/")
		quit(1)
		return
	var ok := 0
	var fail := 0
	var mans := {}
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var res: Dictionary = RB.build(String(id))
		for line in res.log:
			print(line)
		if not bool(res.ok):
			fail += 1
			print("RB_FAIL %s: %s" % [id, String(res.err)])
			continue
		var g := String(res.group)
		var gdir := out + "/" + g + "/"
		if not mans.has(g):
			var old = JSON.parse_string(FileAccess.get_file_as_string(gdir + "manifest.json")) if FileAccess.file_exists(gdir + "manifest.json") else null
			mans[g] = old if old is Dictionary else {"version": 2, "tile": [64, 32], "group": g,
				"_note": "REBUILD12 scratch build by tools/art/g12_rb_run.gd (not a game group)", "vehicles": {}, "infantry": {}}
		var man: Dictionary = mans[g]
		if not (man.get(res.sec) is Dictionary):
			man[res.sec] = {}
		man[res.sec][id] = res.entry
		for f in res.images:
			var p := gdir + String(f)
			DirAccess.make_dir_recursive_absolute(p.get_base_dir())
			(res.images[f] as Image).save_png(p)
		if not nobase and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(RB.BASE)):
			_strip(String(id), res, out + "/strips")
		ok += 1
		print("RB_BUILT %s group=%s sec=%s files=%d in %.1fs" % [id, g, String(res.sec), (res.images as Dictionary).size(), (Time.get_ticks_msec() - t0) / 1000.0])
	for g in mans:
		var gdir := out + "/" + String(g) + "/"
		DirAccess.make_dir_recursive_absolute(gdir)
		var f := FileAccess.open(gdir + "manifest.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(mans[g], "\t"))
		f.close()
	print("RB_RUN ids=%d ok=%d fail=%d out=%s" % [ids.size(), ok, fail, out])
	quit(1 if fail > 0 else 0)


## Old beside new: for each facing row in STRIP_ROWS a pair of lines, the old picture's frames over the rebuilt ones,
## every old frame name in order; then one line of the new ANIM12 columns of row 1.
func _strip(id: String, res: Dictionary, dir: String) -> void:
	var b: Dictionary = RB.base(id)
	var bs: Dictionary = b.sp
	var e: Dictionary = res.entry
	var fw := int(e.fw)
	var fh := int(e.fh)
	var z := 3 if fw <= 60 else (2 if fw <= 130 else 1)
	var oimg := RB._img(String(b.dir) + String(bs.file))
	var nimg: Image = res.images[String(e.file)]
	var old: Array = bs.frames
	var frames: Array = e.frames
	var extra := frames.size() - old.size()
	var cols := maxi(old.size(), extra)
	var lines := STRIP_ROWS.size() * 2 + 1
	var out := Image.create(cols * (fw * z + 2), lines * (fh * z + 2), false, Image.FORMAT_RGBA8)
	out.fill(Color8(96, 104, 92))
	var y := 0
	for r in STRIP_ROWS:
		for pass_i in 2:
			for i in old.size():
				var cell: Image
				if pass_i == 0:
					if oimg == null:
						continue
					var q: int = r if int(bs.get("facings", 8)) == 8 else (((r + 1) >> 1) & 3)
					cell = oimg.get_region(Rect2i(i * fw, q * fh, fw, fh))
				else:
					cell = nimg.get_region(Rect2i(i * fw, r * fh, fw, fh))
				if pass_i == 0:
					cell = cell.duplicate()
				cell.resize(fw * z, fh * z, Image.INTERPOLATE_NEAREST)
				out.blend_rect(cell, Rect2i(0, 0, fw * z, fh * z), Vector2i(i * (fw * z + 2), y))
			if pass_i == 0:
				out.fill_rect(Rect2i(0, y + fh * z, out.get_width(), 1), Color8(150, 60, 50))
			y += fh * z + 2
	for i in extra:
		var cell := nimg.get_region(Rect2i((old.size() + i) * fw, fh, fw, fh))
		cell.resize(fw * z, fh * z, Image.INTERPOLATE_NEAREST)
		out.blend_rect(cell, Rect2i(0, 0, fw * z, fh * z), Vector2i(i * (fw * z + 2), y))
	DirAccess.make_dir_recursive_absolute(dir)
	out.save_png(dir + "/" + id + ".png")
