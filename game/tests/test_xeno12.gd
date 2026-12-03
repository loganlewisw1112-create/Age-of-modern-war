extends "res://tests/test_base.gd"
## G12 slice 10: XENOGENESIS species, environment, ecology and population contracts (sim/xeno12.gd).

const X = preload("res://sim/xeno12.gd")


func _fx() -> Dictionary:
	Content.load_all()
	return (Content.rules().g12_xeno.fixtures.temperate_valley as Dictionary).duplicate(true)


func test_fixture_is_valid_and_bad_data_is_named() -> void:
	check_eq(X.validate(_fx()), [], "the valley fixture is valid")
	var f := _fx()
	f.species.grazer.diet = ["stalker"]
	check(String(X.validate(f)[0]).contains("not a plant"), "a herbivore that eats an animal")
	f = _fx()
	f.species.stalker.diet = ["grass"]
	check(String(X.validate(f)[0]).contains("eats the plant"), "a carnivore that eats a plant")
	f = _fx()
	f.species.grass.diet = ["shrub"]
	check(String(X.validate(f)[0]).contains("cannot have a diet"), "a plant with a diet")
	f = _fx()
	f.species.browser.diet = ["moss"]
	check(String(X.validate(f)[0]).contains("unknown species"), "a diet of something that does not exist")
	f = _fx()
	f.species.grazer.needs.temp = [30, 10]
	check(String(X.validate(f)[0]).contains("range"), "a range the wrong way round")
	f = _fx()
	f.regions.meadow.neighbours = ["forest", "wetland", "highland"]
	check(String(X.validate(f)[0]).contains("not the other way round"), "a one-way border")
	f = _fx()
	f.start.meadow["dragon"] = 2
	check(String(X.validate(f)[0]).contains("unknown species"), "a starting population of a species that is not listed")
	check(X.new_world(f).has("errors"), "no world is made from a bad fixture")


func test_suitability_and_capacity() -> void:
	var f := _fx()
	check_eq(X.suitability(f.species.grass, f.regions.meadow), 1.0, "grass suits the meadow fully")
	check(X.suitability(f.species.grass, f.regions.highland) < 1.0 and X.suitability(f.species.grass, f.regions.highland) > 0.0, "and the cold highland partly")
	check(X.suitability(f.species.grazer, f.regions.wetland) < X.suitability(f.species.grazer, f.regions.meadow), "grazers like the meadow better than the wetland")
	check(X.capacity(f.species.grass, f.regions.meadow) > X.capacity(f.species.grass, f.regions.highland), "the meadow carries more grass than the highland")
	check(X.logistic(10.0, 100.0, 0.5) > 0.0, "below the ceiling a population grows")
	check_eq(X.logistic(100.0, 100.0, 0.5), 0.0, "at the ceiling it stops")
	check(X.logistic(150.0, 100.0, 0.5) < 0.0, "above it shrinks")


func test_steps_are_deterministic_and_the_books_balance() -> void:
	var a := X.new_world(_fx())
	var b := X.new_world(_fx())
	check(not a.has("errors"), "the world is made")
	for i in 60:
		var before := a.duplicate(true)
		X.step(a)
		X.step(b)
		var probs := X.audit(before, a)
		if not probs.is_empty():
			check(false, "season %d: %s" % [i + 1, String(probs[0])])
			break
	check_eq(X.hash_of(a), X.hash_of(b), "two runs of 60 seasons end the same")
	check_eq(int(a.tick), 60, "sixty seasons passed")
	var ids: Array = a.species.keys()
	ids.sort()
	check_eq(ids, ["browser", "grass", "grazer", "settler", "shrub", "stalker"], "no species appeared that was not listed")
	for rid in a.pop:
		for sid in a.pop[rid]:
			var n := float(a.pop[rid][sid])
			check(n >= 0.0 and not is_nan(n) and not is_inf(n), "%s in %s is a sane number" % [sid, rid])
	var f := _fx()
	for rid in a.pop:
		for sid in ["grass", "shrub"]:
			check(float(a.pop[rid][sid]) <= X.capacity(f.species[sid], f.regions[rid]) * 1.05 + 1.0 or float(a.pop[rid][sid]) <= float(f.start[rid].get(sid, 0.0)),
				"%s in %s stays at or under what the land carries" % [sid, rid])
	check(X.total(a, "grass") > 0.0 and X.total(a, "grazer") > 0.0, "plants and grazers are still there after 60 seasons")
	check_eq(X.summary(a).size(), 4, "one summary line per region")


func test_food_web_reacts() -> void:
	# no plants: the animals starve and die out, and the event says so
	var f := _fx()
	for rid in f.start:
		f.start[rid].erase("grass")
		f.start[rid].erase("shrub")
	var w := X.new_world(f)
	var gone := false
	for i in 80:
		for ev in X.step(w):
			if String(ev.type) == "LocalExtinction":
				gone = true
	check(X.total(w, "grazer") < 1.0 and X.total(w, "browser") < 1.0, "without plants the herbivores die out")
	check(gone, "and a local extinction is reported")
	# no predators: grazers do better than with them
	var with_p := X.new_world(_fx())
	var f2 := _fx()
	for rid in f2.start:
		f2.start[rid].erase("stalker")
	var without := X.new_world(f2)
	for i in 12:
		X.step(with_p)
		X.step(without)
	check(X.total(without, "grazer") + X.total(without, "browser") > X.total(with_p, "grazer") + X.total(with_p, "browser"), "herbivores are more numerous without predators")
	check(float(with_p.ledger.meadow.grazer.eaten) > 0.0, "the books show grazers being eaten")


func test_migration_is_conserved_and_hungry_people_raise_an_intent() -> void:
	# crowd the highland with grazers: too little grass, they move down to the forest
	var f := _fx()
	f.start.highland.grazer = 400
	var w := X.new_world(f)
	var before := w.duplicate(true)
	var evs := X.step(w)
	var moved := false
	for ev in evs:
		if String(ev.type) == "Migration" and String(ev.species) == "grazer" and String(ev.from) == "highland":
			moved = true
			check_eq(String(ev.to), "forest", "they go to the neighbouring region")
	check(moved, "hungry grazers move on")
	check_eq(X.audit(before, w), [], "and the books still balance")
	check(float(w.ledger.forest.grazer.moved_in) > 0.0 and is_equal_approx(float(w.ledger.forest.grazer.moved_in), float(w.ledger.highland.grazer.moved_out)), "what left the highland arrived in the forest")
	# starving settlers: an intent, not an action
	var f2 := _fx()
	f2.start.meadow.settler = 5000
	var w2 := X.new_world(f2)
	var intent := false
	for ev in X.step(w2):
		if String(ev.type) == "RefugeeIntent" and String(ev.region) == "meadow":
			intent = true
			check(float(ev.people) > 0.0, "the intent says how many people")
	check(intent, "a settlement that cannot feed itself raises a refugee intent")
	check(X.workforce(w2, "meadow") > 0.0 and X.workforce(w2, "highland") == 0.0, "workforce is counted where the people are")


func test_world_survives_a_json_round_trip() -> void:
	var w := X.new_world(_fx())
	for i in 10:
		X.step(w)
	var back = JSON.parse_string(JSON.stringify(w))
	check(back is Dictionary, "the world is plain data")
	var w2: Dictionary = back
	for i in 10:
		X.step(w)
		X.step(w2)
	check_eq(X.hash_of(w2), X.hash_of(w), "a world saved as JSON and loaded again carries on the same")
