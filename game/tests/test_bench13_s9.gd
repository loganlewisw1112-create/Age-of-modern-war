extends "res://tests/test_base.gd"
## G13 slice 9 (P2): tools/perf/bench13_s9.gd, the speed bench of the maglev and grid scenes. Not how fast anything is, but that its numbers cannot lie: a scene without its
## rules gives none, the timed copy of the step has a clock behind every call, and its match is the match of the real step. `B` is a variable, so that a broken bench can be
## put in its place.

var B = load("res://tools/perf/bench13_s9.gd")
const ScaleBench = preload("res://tools/scale_bench.gd")
const WORLD := "res://sim/world.gd"
const STEP := "func step() -> void:"


func test_the_fight_is_that_of_scale_bench() -> void:
	var a: SimWorld = B.build(B.spec("2k"), 300).w
	var b: SimWorld = ScaleBench.build("river_crossing_s", 300, ["human_a", "human_b"], "fight").w
	check_eq(a.state_hash(), b.state_hash(), "the same units and orders as the G6 method")
	for i in 5:
		a.step()
		b.step()
	check_eq(a.state_hash(), b.state_hash(), "and the same fight")


## A scene that this tree can play: real step and timed copy agree, and the split names the parts.
func test_civil_scene_and_split() -> void:
	var r: Dictionary = B.run("civil2", 40, 205, true, 50)
	if not check(not r.has("failed") and not r.has("skipped"), "it runs: %s" % str(r.get("failed", r.get("skipped", "")))):
		return
	check_eq([r.built.bunkers, r.built.deepest, r.built.links, r.ticks, r.units], [2, 15, 1, 205, 40], "two bunkers, one with 15 floors, a link")
	check(int(r.built.residents) > 500, "full of residents: %d" % r.built.residents)
	for k in ["Power13/_step", "People13/_step", "People13/_settle", "Network13/Raids13", "Network13/Links13", "Stock13.reconcile", "movement", "combat", "step.rest"]:
		check(r.split.has(k), "the split has " + k)
	var sum := 0.0
	for k in r.split:
		sum += r.split[k]
		check(r.split_worst[k] * 1.001 + 0.001 >= r.split[k], k + ": its worst tick is not under its mean")
	check(absf(sum - r.split_mean) < 0.02 and r.split_mean > 0.0, "the parts are the whole: %.3f of %.3f" % [sum, r.split_mean])
	check(r.mean > 0.0 and r.p50 <= r.p95 and r.p95 <= r.max, "mean, middle and worst tick")
	check(B.say(r).contains("People13/_step"), "the report names them")


func test_missing_rules_are_named_and_give_no_number() -> void:
	var src := "\tfor k13 in [\"network13\", \"rail13\", \"practice13\", \"practice13_s2\"]:   # not yet \"maglev13\"\n"
	check_eq(B.missing_rules(["network13", "rail13", "maglev13"], src), ["maglev13"], "a comment is not a rule")
	check_eq(B.rules_of(src), ["network13", "rail13"], "practice matches are not rules")
	var here := FileAccess.get_file_as_string(WORLD)
	check_eq(B.missing_rules(["network13", "civil13", "no_rule13"], here), ["no_rule13"], "this tree")
	for s in ["maglev2", "maglev5", "maglev10", "grid10", "civil10", "all10"]:
		var lack: Array = B.missing_rules(B.spec(s).rules, here)
		if lack.is_empty():
			continue
		var r: Dictionary = B.run(s, 10, 1)
		check_eq(r, {"scene": s, "skipped": lack}, s + ": skipped, and nothing else")
		check_eq(B.say(r), "%s: SKIPPED, this tree has no rule %s" % [s, ", ".join(lack)], s + ": says so")
	check(B.spec("maglev10").rules.has("maglev13") and B.spec("grid10").rules.has("grid13") and int(B.spec("grid10").chords) == 1, "what the scenes need; ring and chord: two loops")
	for k in B.RULE_STATE:
		check(B.spec("all10").rules.has(k) == (k != "far13"), "all10 has every rule but the one that is off everywhere: " + k)
	for s in ["maglev1", "maglev11", "tram2", ""]:
		check(B.run(s, 10, 1).has("failed"), "no such scene: " + s)


## The scene whose rule runs idle gives no number.
func test_idle_scenes_fail() -> void:
	var m: Dictionary = B.spec("maglev10")
	check(B.idle_why(m, {}, 100).begins_with("NOT BUSY") and B.idle_why(m, {"trains moving, ticks": 249}, 100) != "" and B.idle_why(m, {"trains moving, ticks": 250}, 100) == "", "trains")
	var g: Dictionary = B.spec("grid10")
	check(B.idle_why(g, {"trains moving, ticks": 1000}, 100) != "" and B.idle_why(g, {"trains moving, ticks": 1000, "bunkers importing, ticks": 25}, 100) == "", "grid")
	check_eq(B.idle_why(B.spec("2k"), {}, 100), "", "the fight needs neither")


## Every single call of the step and of the network's tick, taken out of the copy: each is found and named.
func test_every_missing_call_is_found() -> void:
	for f in [[WORLD, STEP, "self"], ["res://sim/systems/network13.gd", "static func tick(w: SimWorld) -> void:", "w"]]:
		var body: Array = B.body_of(FileAccess.get_file_as_string(f[0]), f[1])
		var copy: Array = B.timed_text(body, f[2], [], "")
		check_eq(B.missing_calls(body, copy, f[2]), [], f[0] + ": nothing is missing")
		var n := 0
		for i in copy.size():
			if not String(copy[i]).contains("(" + f[2]) or not String(copy[i]).contains(".") or not (i + 1 < copy.size() and String(copy[i + 1]).contains("bench_laps")):
				continue
			n += 1
			for gone in [[i], [i + 1]]:      # the call itself, and only its clock
				var less := copy.duplicate()
				less.remove_at(gone[0])
				check(not B.missing_calls(body, less, f[2]).is_empty(), "%s: found without '%s'" % [f[0], String(copy[gone[0]]).strip_edges()])
		check(n >= 8, "%s: %d calls tried" % [f[0], n])
	for m in ["Understrike11", "Raids13", "Freight13", "sys"]:
		var made: Dictionary = B.timed_copy(WORLD, STEP, "self", m)
		check(made.why.begins_with("MISSING TICK CALL ") and made.why.contains(m + ".tick"), "the bench stops: " + made.why)
	var r: Dictionary = B.run("2k", 10, 2, true, 1, "Combat" if FileAccess.get_file_as_string(WORLD).contains("\tCombat.tick(") else "Network13")
	check(r.has("failed") and not r.has("mean") and not r.has("split"), "and gives no number")


## What a later slice may write into the step: an ordinary call gets its clock by itself, any other form is refused by name.
func test_new_calls() -> void:
	var src := "x\n%s\n\ttick += 1\n%s\n\nfunc other() -> void:\n\tNot13.tick(self)\n"
	var plain := "\tif sys_state.has(\"new13\"):\n\t\tNew13.tick(self)   # New14.tick(self)\n\tpreload(\"res://sim/systems/odd13.gd\").tick(self)\n\tif a: New15.begin(self)\n\tfor s in LIST:\n\t\ts.tick(self)"
	var body: Array = B.body_of(src % [STEP, plain], STEP)
	var copy: Array = B.timed_text(body, "self", [], "")
	check_eq(B.missing_calls(body, copy, "self"), [], "ordinary calls")
	var text := "\n".join(copy)
	for w in ["lap(\"New13\")", "lap(\"odd13\")", "if a: New15.begin(self); bench_laps.lap(\"New15.begin\")", "lap_of(s)"]:
		check(text.contains(w), "has " + w)
	check(not text.contains("New14") and not text.contains("Not13"), "no comment, and no other function")
	for c in [["\tif New13.tick(self):\n\t\tpass", "New13.tick"], ["\tNew13.tick(self); New14.tick(self)", "New14.tick"], ["\tLIST[3].tick(self)", "LIST[3].tick"], ["\tvar n = New13.step(self, 1)", "New13.step"]]:
		body = B.body_of(src % [STEP, c[0]], STEP)
		check(B.missing_calls(body, B.timed_text(body, "self", [], ""), "self").has(c[1]), "named: " + c[1])


## The second guard: a copy that passes the text check but plays another match gives no split.
func test_another_match_is_refused() -> void:
	var sp: Dictionary = B.spec("2k")
	var st: Dictionary = B.build(sp, 60)
	var marks := {}
	for i in 6:
		st.w.step()
		marks[i + 1] = st.w.state_hash()
	var made: Dictionary = B.timed_copy(WORLD, STEP, "self")
	check_eq(made.why, "", "the copy is made")
	check_eq(B.follow(sp, 60, 6, made, marks).why, "", "the true copy plays the same match")
	var s := GDScript.new()
	s.source_code = made.script.source_code.replace("\t\tsys.tick(self)", "\t\tif sys != Movement: sys.tick(self)")
	check(s.source_code != made.script.source_code and s.reload() == OK, "a copy without movement")
	for l in s.source_code.split("\n"):
		if l.begins_with("static var bench_"):
			var n := l.trim_prefix("static var ").get_slice(" ", 0)
			s.set(n, made.script.get(n))
	made.script = s
	check(B.follow(sp, 60, 6, made, marks).why.contains("not the game's step"), "the false one is found")
