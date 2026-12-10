extends SceneTree
# ORCH: which native path makes test_airfield's air run differ from the GDScript run
func _init() -> void:
	var NativeCore = load("res://sim/native_core.gd")
	var C = load("res://sim/systems/combat.gd")
	var T = load("res://tests/test_airfield.gd").new()
	var combos = [["all_on", true, true, false], ["force_off", true, true, true], ["find_off", false, true, false], ["act_off", true, false, false], ["find_act_off", false, false, false]]
	for c in combos:
		C.native_find = c[1]
		C.native_act = c[2]
		var h: String = T._air_run(not c[3])
		print("AIRBISECT %s %s" % [c[0], h.substr(0, 16)])
	C.native_find = true
	C.native_act = true
	quit()
