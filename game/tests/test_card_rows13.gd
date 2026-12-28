extends "res://tests/test_base.gd"
## G13 slice 4: the fullest bunker card in a real 1280x720 window. Seen in the practice match: with the borer on the empty floor picked the card has 27 buttons,
## the third line of Build Hub made its row higher than planned, and the row with Stop, Hold and Surface ran off the lower edge of the screen.
const DRIVER := "res://tests/support/card_rows13_driver.gd"
const ARGS := ["--autostart", "--autostart-factions=human_a,machine", "--autostart-stages=10,10", "--autostart-victory=endless",
	"--autostart-options=network13,practice13,rail13,practice13_s4"]
const EDGE := 8.0   # canvas pixels the card keeps from the edge of the screen


func test_the_fullest_card_shows_every_button_whole_at_1280x720() -> void:
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", DRIVER, "--"] + ARGS, out, true)
	var text := "".join(out)
	var seen: Array = []
	for l in text.split("\n"):
		if not l.begins_with("ROWS {"):
			continue
		var m: Dictionary = JSON.parse_string(l.trim_prefix("ROWS ").strip_edges())
		seen.append(String(m.what))
		check_eq(m.window, [1280.0, 720.0], "%s: measured in a 1280x720 window" % m.what)
		check(int(m.shown) >= 25, "%s: a card of four rows or more (%d buttons, %d columns)" % [m.what, int(m.shown), int(m.columns)])
		check((m.bad as Array).is_empty(), "%s: these are cut off or have more text than height: %s" % [m.what, str(m.bad)])
		check(float(m.low) <= float(m.canvas) - EDGE, "%s: the lowest button ends at %.0f of %.0f" % [m.what, float(m.low), float(m.canvas)])
		check(not bool(m.scrolls), "%s: nothing to scroll" % m.what)
	check_eq(seen, ["picked", "held"], "both cards were measured: %s" % text.right(500))
