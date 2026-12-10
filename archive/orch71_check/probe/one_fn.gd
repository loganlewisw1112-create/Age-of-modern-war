extends SceneTree
# ORCH: run one test function of one test file (args after --: <test_file> <func>)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var t = load("res://tests/%s.gd" % a[0]).new()
	t.call(a[1])
	for f in t.failures:
		print("FAILURE: " + str(f))
	print("ONEFN %s.%s done, failures=%d" % [a[0], a[1], t.failures.size()])
	quit()
