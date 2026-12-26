extends "res://tests/test_base.gd"
## G13 PLAY-03 P2: the top bar shows every readout, power, population, stage and clock included, and both food buttons,
## at 1280x720 and 1920x1080, in a practice and a normal match, with the usual and the longest realistic numbers.


func test_every_readout_fits_the_bar() -> void:
	var out: Array = []
	var rc := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "-s", "tests/topbar13_probe.gd"]), out, true)
	var text := "\n".join(PackedStringArray(out))
	var lines: Array = Array(text.split("\n")).filter(func(l): return String(l).begins_with("BAR "))
	check_eq(rc, 0, "the probe ran")
	check(not text.contains("SCRIPT ERROR"), "without a script error")
	check_eq(lines.size(), 8, "two matches, two sizes, two sets of numbers")
	for l in lines:
		var line := String(l).strip_edges()
		print("    " + line)
		check(line.ends_with("cut=[]"), line)
		check(absi(int(line.get_slice("canvas=", 1).get_slice(" ", 0)) - 1600) <= 1, "both sizes lay out on the 1600 canvas: " + line)
		check(line.contains("food=true"), "food can be sold from the bar: " + line)
		check(int(line.get_slice("height=", 1).get_slice(" ", 0)) <= 42, "the bar is no higher than before: " + line)
