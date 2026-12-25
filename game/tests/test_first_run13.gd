extends "res://tests/test_base.gd"
## G13 PLAY-03: a fresh download starts from PLAY_G13_S3.bat only with the engine files kept in tools/first_run (the class
## list and the native library's entry). A new class_name or library must be added there too.


func _files(dir: String, ending: String, out: Array) -> Array:
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_files(dir.path_join(d), ending, out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ending):
			out.append(dir.path_join(f))
	return out


func test_the_kept_class_list_is_complete() -> void:
	var want: Array = []
	for path in _files("res://", ".gd", []):
		var head := FileAccess.get_file_as_string(path)
		for line in head.split("\n"):
			if line.begins_with("class_name "):
				want.append("%s %s" % [line.get_slice(" ", 1).strip_edges(), path])
	var cfg := ConfigFile.new()
	check_eq(cfg.load("res://tools/first_run/global_script_class_cache.cfg"), OK, "the list is there")
	var got: Array = (cfg.get_value("", "list", []) as Array).map(func(c): return "%s %s" % [c.class, c.path])
	want.sort()
	got.sort()
	check(not want.is_empty(), "classes found")
	check_eq(got, want, "every class_name, and no other")


func test_the_kept_library_list_is_complete() -> void:
	var listed := Array(FileAccess.get_file_as_string("res://tools/first_run/extension_list.cfg").strip_edges().split("\n"))
	check_eq(listed.map(func(l): return String(l).strip_edges()), _files("res://bin", ".gdextension", []), "every native library")
