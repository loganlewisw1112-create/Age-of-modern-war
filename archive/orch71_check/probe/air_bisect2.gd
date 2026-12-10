extends SceneTree
# ORCH: switch each native sub-path off alone (NativeCore on) and see which one reproduces the force_off hash
func _init() -> void:
	var T = load("res://tests/test_airfield.gd").new()
	var flags = [["res://sim/systems/combat.gd", "native_elev"], ["res://sim/systems/combat.gd", "native_los"], ["res://sim/systems/combat.gd", "native_prep"], ["res://sim/systems/combat.gd", "native_mirror"], ["res://sim/systems/combat.gd", "native_sorted_scan"], ["res://sim/systems/stray8.gd", "native_ss"], ["res://sim/systems/stray8.gd", "native_mz"], ["res://sim/systems/movement.gd", "native_gather"], ["res://sim/systems/fog.gd", "native_gather"], ["res://sim/systems/morale.gd", "native_scan"], ["res://sim/systems/senses7.gd", "native_spot"], ["res://sim/systems/formations7.gd", "native_polish"]]
	print("AIRB2 all_on %s" % T._air_run(true).substr(0, 16))
	print("AIRB2 force_off %s" % T._air_run(false).substr(0, 16))
	for f in flags:
		var s = load(f[0])
		s.set(f[1], false)
		print("AIRB2 %s.%s=off %s" % [f[0].get_file(), f[1], T._air_run(true).substr(0, 16)])
		s.set(f[1], true)
	for f in flags:
		load(f[0]).set(f[1], false)
	print("AIRB2 all_flags_off %s" % T._air_run(true).substr(0, 16))
	quit()
