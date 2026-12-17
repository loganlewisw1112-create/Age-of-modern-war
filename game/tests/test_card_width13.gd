extends "res://tests/test_base.gd"
## B-030: changing the UI scale with a bunker floor open left the bottom panel wider than the screen (G12 too): the card's
## buttons kept the old canvas' width and that minimum stopped the panel from shrinking.
const DRIVER := "res://tests/support/card_width13_driver.gd"
const ARGS := ["--autostart", "--autostart-factions=human_a,machine", "--autostart-stages=10,10"]


func _run(tag: String, extra: Array) -> void:
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", DRIVER, "--"] + ARGS + extra + ["--tag=" + tag], out, true)
	var lines: Array = []
	for l in "".join(out).split("\n"):
		if l.begins_with("FIT "):
			lines.append(l.strip_edges())
	check(lines.size() == 4, "%s: 4 measurements expected, got %d: %s" % [tag, lines.size(), "".join(out).right(400)])
	for l in lines:
		check(l.ends_with("over=false"), "the bottom panel runs off the screen: " + l)


func test_panel_fits_after_a_scale_change_g13_on() -> void:
	_run("g13", ["--autostart-options=network13,practice13"])


func test_panel_fits_after_a_scale_change_g13_off() -> void:
	_run("g12", ["--understrike-practice"])
