extends SceneTree
func _init() -> void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--clip="):
			load((get_script() as Script).resource_path.get_base_dir() + "/clips/" + s.trim_prefix("--clip=") + ".gd").dbg()
	quit()
