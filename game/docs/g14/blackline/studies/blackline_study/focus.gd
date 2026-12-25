extends SceneTree
# Godot -s focus.gd -- <clip> <out.json> : the point a close camera follows, every 0.04 s
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var here: String = (get_script() as Script).resource_path.get_base_dir()
	var A = load(here + "/clips/" + a[0] + ".gd"); var o := []; var n := int(round(float(A.info().len) / 0.04)) + 1
	for i in n:
		var f: Vector3 = A.focus(i * 0.04); o.append([f.x, f.y, f.z])
	var h := FileAccess.open(a[1], FileAccess.WRITE); h.store_string(JSON.stringify(o)); h.close(); print("OK focus ", n); quit()
