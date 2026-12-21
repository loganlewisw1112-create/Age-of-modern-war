extends SceneTree
## Concept cells for UGV-R Courser: one PNG per (pose, facing row) at k (1 or 2), same renderer as g12_rb_preview.gd.
##   godot --headless --path . -s tools/art/g13_courser_cells.gd -- --out=<abs dir> --k=2 --pose=name|key:v,key:v ...
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const MOD = preload("res://tools/art/g13_courser_models.gd")

func _init() -> void:
	var out := ""
	var k := 2.0
	var poses: Array = []
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--k="):
			k = float(s.substr(4))
		elif s.begins_with("--pose="):
			var nm := s.substr(7).split("|")
			var d := {}
			for kv in String(nm[1]).split(",", false):
				var p := kv.split(":")
				d[String(p[0])] = float(p[1])
			poses.append([String(nm[0]), d])
	for pz in poses:
		for r in 8:
			var w := int(220 * k)
			var cv = load("res://tools/art/pix.gd").Canvas.new(w, w)
			var o := Vector2(w * 0.5, w * 0.62)
			var S: Array = []
			var a: Dictionary = pz[1]
			var f := func(S2, T2): MOD.courser(S2, T2, a)
			CM._place(f, S, M.pose(o, V7.row_yaw(r)), k * MOD.SCALE, Vector3.ZERO)
			M.shadow(cv, S, o)
			M.render_z(cv, S, o, 12)
			(cv.img as Image).save_png("%s/%s_k%d_r%d.png" % [out, pz[0], int(k), r])
	print("CELLS ok poses=%d" % poses.size())
	quit(0)
