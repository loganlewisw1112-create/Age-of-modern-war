extends "res://tests/test_base.gd"
## G13 slice 1, fx2 (B-017 follow-up): the real main scene, a match torn down and loaded twice, then a new match.
## Exactly one UnderViewSwitch under Main, nothing else piling up under Main, working switcher buttons and one response per
## key press. The runner's tree is not reachable from a test, so tests/support/reload13_driver.gd runs in its own Godot
## process (with real frames) and prints "RELOAD13 ok|FAIL ..." lines that this test reads. G13 on and G13 off.
## Saves go only to a temporary file in the system temp folder, removed at the end; matches are paused, so no replay is kept.

const DRIVER := "res://tests/support/reload13_driver.gd"


func _run(mode: String) -> void:
	var tmp := OS.get_temp_dir().path_join("fx2_reload13_%s_%d.sav" % [mode, Time.get_ticks_usec()])
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", DRIVER, "--", mode, tmp], out, true)
	var text := String(out[0]) if not out.is_empty() else ""
	for line in text.split("\n"):
		if line.begins_with("RELOAD13"):
			print(line.strip_edges())
	check(text.contains("RELOAD13 DONE fails=0"), "%s: the driver finished with no failed check (exit %d)" % [mode, code])
	check(not text.contains("RELOAD13 FAIL"), "%s: no failed line: %s" % [mode, text.get_slice("RELOAD13 FAIL", 1).get_slice("\n", 0)])
	check(not text.contains("SCRIPT ERROR"), "%s: no script error (a freed switch answering a key shows here): %s" % [mode, _errors(text)])
	check(text.count("RELOAD13 ok") >= 10, "%s: at least ten checks ran (%d)" % [mode, text.count("RELOAD13 ok")])
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	check(not FileAccess.file_exists(tmp), "%s: the temporary save is removed" % mode)


## The child's own error text: every SCRIPT ERROR line with the lines after it (the "at:" file and line), so a failure names its cause (B-044).
func _errors(text: String) -> String:
	var lines := text.split("\n")
	var out: Array = []
	for k in lines.size():
		if lines[k].contains("SCRIPT ERROR"):
			out.append(" | ".join(lines.slice(k, mini(k + 3, lines.size()))).strip_edges())
	return " ## ".join(out)


func test_teardown_and_load_twice_g13_on() -> void:
	_run("g13")


func test_teardown_and_load_twice_g13_off() -> void:
	_run("g12")
