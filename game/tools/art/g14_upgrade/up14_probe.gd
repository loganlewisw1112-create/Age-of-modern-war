extends SceneTree
## Measures every approved model in its neutral pose: moving parts it uses, bounding box, front-most gun point.
const M = preload("res://tools/art/g7_cn_mesh.gd")
func _init() -> void:
	var dir := ""
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("--dir="):
			dir = String(x).substr(6)
	var P: GDScript = load(dir.path_join("upg_pose.gd"))
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("jobs.json")))
	var out := {}
	for id in jobs:
		var j: Array = jobs[id]
		var nm := "upg_models%s.gd" % String(j[1]).substr(1)
		var lib: GDScript = load(dir.path_join(nm))
		P.cnt = {"hd": 0, "disc": 0, "lk": 0, "wa": 0, "rec": 0}
		P.a = {}
		var S: Array = []
		lib.call(String(j[2]), S, M.pose(Vector2.ZERO, 0.0), {})
		var bb: AABB = P.bbox(S)
		var mz := Vector3(-1e9, 0, 0)
		var zmid := bb.position.z + bb.size.z * 0.45
		for p in S:
			for fc in p.f:
				for q in fc.w:
					if q.z > zmid and q.x > mz.x:
						mz = q
		var nf := 0
		for p in S:
			nf += (p.f as Array).size()
		out[id] = {"cnt": P.cnt.duplicate(), "lo": [bb.position.x, bb.position.y, bb.position.z], "sz": [bb.size.x, bb.size.y, bb.size.z],
			"front": [mz.x, mz.y, mz.z], "faces": nf, "file": nm, "fn": String(j[2])}
		print("PROBE %s %s L=%.1f W=%.1f H=%.1f z0=%.2f front=(%.2f,%.2f,%.2f) faces=%d" % [id, str(P.cnt), bb.size.x, bb.size.y, bb.size.z, bb.position.z, mz.x, mz.y, mz.z, nf])
	var f := FileAccess.open(dir.path_join("probe.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit(0)
