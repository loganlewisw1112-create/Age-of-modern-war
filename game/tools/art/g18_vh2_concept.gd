extends SceneTree
## G18 Vhessar v2 concept export: for one unit (args: unit id), dump every pose of unit.poses() for the smooth concept
## renderer (vh2r) and render the same model at in-game sprite scale (1x and 2x, rows 1 and 3) with the house
## renderer for the sheet's scale strip. Output dir: /home/claude/vh18/v2/scenes/<id>/.
## usage: godot --headless --path . -s tools/art/g18_vh2_concept.gd -- fang
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const E = preload("res://tools/art/g18_vh2_export.gd")
const SH = preload("res://tools/art/g18_vh_sheet.gd")


func _init() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	var U = load("res://tools/art/g18_vh2_%s.gd" % id)
	var dir := "/home/claude/vh18/v2/scenes/%s" % id
	DirAccess.make_dir_recursive_absolute(dir)
	var ps: Dictionary = U.poses()
	var meta := {}
	for nm in ps:
		K.HD = true
		K.DENS = 2
		var S: Array = []
		var r: Dictionary = U.build(S, M.pose(Vector2.ZERO, 0.0), ps[nm])
		var top := -1.0e9
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		for p2 in S:
			for fc in p2.f:
				for q in fc.w:
					top = maxf(top, q.z)
					lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
					hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
		var m := {"top": top, "lo": [lo.x, lo.y, lo.z], "hi": [hi.x, hi.y, hi.z], "faces": E.dump(S, "%s/%s.txt" % [dir, nm])}
		if r.has("Th"):
			var hw := M.wm(r.Th, Vector3(0.15, 0, 0))
			m["head"] = [hw.x, hw.y, hw.z]
		if r.has("focus"):
			var fw: Vector3 = r.focus
			m["head"] = [fw.x, fw.y, fw.z]
		if U.get_script_constant_map().has("SP"):   # body crown (no weapon) for the height callout
			var S2: Array = []
			var pa: Dictionary = (ps[nm] as Dictionary).duplicate()
			var T2 := M.pose(Vector2.ZERO, 0.0, Vector3(0, 0, float(pa.get("air", 0.0))))
			K.predator(S2, T2, U.SP, pa)
			var bt := -1.0e9
			for p3 in S2:
				for fc in p3.f:
					for q in fc.w:
						bt = maxf(bt, q.z)
			m["body_top"] = bt - float(pa.get("air", 0.0))
		meta[nm] = m
	if U.has_method("kit"):   # weapons / kit pieces alone
		var kd: Dictionary = U.kit()
		for nm in kd:
			K.HD = true
			K.DENS = 2
			var S: Array = []
			(kd[nm] as Callable).call(S)
			meta["kit_" + nm] = {"faces": E.dump(S, "%s/kit_%s.txt" % [dir, nm])}
	# in-game scale: the house sprite renderer (flat 5-tone, outline), neutral pose, rows 1 and 3, 1x and 2x
	var sw: Vector2i = U.SPRITE_CANVAS
	for kk in [1, 2]:
		for row in [1, 3]:
			K.HD = kk >= 2
			K.DENS = 1
			var cv = P.Canvas.new(sw.x * kk, sw.y * kk)
			var o := Vector2(sw.x * kk * 0.5, sw.y * kk * 0.82)
			var S: Array = []
			U.build(S, M.pose(o, V7.row_yaw(row)), ps[ps.keys()[0]])
			SH._scale(S, float(kk))
			M.shadow(cv, S, o)
			M.render_z(cv, S, o, 7)
			C.selout(cv)
			cv.img.save_png("%s/sprite_r%d_k%d.png" % [dir, row, kk])
			meta["sprite_r%d_k%d" % [row, kk]] = [o.x, o.y]
	FileAccess.open("%s/meta.json" % dir, FileAccess.WRITE).store_string(JSON.stringify(meta, " "))
	print("VH2_CONCEPT %s poses=%d" % [id, ps.size()])
	quit()
