extends "res://tests/test_base.gd"
## G12 slice 9: scenario templates and the creator (sim/scenario_gen12.gd, content/g12/scenarios12.json).

const G = preload("res://sim/scenario_gen12.gd")
const S = preload("res://sim/systems/scenario12.gd")


func test_catalogue() -> void:
	check_eq(G.families().size(), 3, "three families")
	check_eq(G.list("crucible").size(), 7, "seven Crucible challenges")
	check_eq(G.list("blackops").size(), 7, "seven Black Operations")
	check_eq(G.list("academy").size(), 5, "five Academy lessons")
	check(G.make("nope", 1).is_empty(), "an unknown template gives nothing")


func test_every_template_is_valid_and_starts() -> void:
	for t in G.list():
		var d := G.make(String(t.id), 7)
		check_eq(S.validate(d), [], "%s is a valid definition" % String(t.id))
		var c := G.config(String(t.id), 7)
		check_eq(SimWorld.validate_config(c), "", "%s gives a valid match config" % String(t.id))
		var w := SimWorld.new_match(c)
		check(w != null, "%s starts" % String(t.id))
		if w == null:
			continue
		# every tagged asset a condition counts on was really placed
		for o in (d.objectives as Array) + (d.get("fail", []) as Array):
			if String(o.get("tag", "")) != "":
				check(not (w.sys_state.scn12.tags.get(String(o.tag), []) as Array).is_empty(), "%s: tag %s is on the map" % [String(t.id), String(o.tag)])
		for i in 45:
			w.step()
		check(not bool(w.match_state.ended), "%s is not decided in the first two seconds" % String(t.id))
		check(not S.board(w).is_empty(), "%s has an objective board" % String(t.id))


func test_same_inputs_same_definition_and_difficulty_is_labelled() -> void:
	var a := G.make("cc01", 11, "normal")
	var b := G.make("cc01", 11, "normal")
	check_eq(S.hash_of(a), S.hash_of(b), "same template, seed and difficulty: same definition")
	check(S.hash_of(a) != S.hash_of(G.make("cc01", 12, "normal")), "another seed: another definition")
	var easy := G.make("cc01", 11, "easy")
	var hard := G.make("cc01", 11, "hard")
	var n := func(d: Dictionary) -> int:
		var k := 0
		for x in d.assets:
			if int(x.side) == 1 and x.has("unit"):
				k += int(x.n)
		return k
	check(n.call(easy) < n.call(a) and n.call(a) < n.call(hard), "harder means a bigger opposition: %d < %d < %d" % [n.call(easy), n.call(a), n.call(hard)])
	check(int(easy.sides[0].credits) > int(hard.sides[0].credits), "and less money for you")
	check_eq(String(hard.difficulty.preset), "hard", "the definition says which difficulty it was made with")
	check_eq(float(hard.difficulty.military), 1.5, "and with what numbers")
	# a tagged target is never scaled away from what the objective text says
	var post := 0
	for x in hard.assets:
		if String(x.get("tag", "")) == "post":
			post = int(x.n)
	check_eq(post, 1, "the command post stays one building on every difficulty")
	check_eq(String(G.make("cc01", 3, "normal", "river_crossing_s").map), "river_crossing_s", "another map can be chosen")
