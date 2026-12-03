extends "res://tests/test_base.gd"
## G12 slice 10: Myrieme Forge language generation and communication foundations (sim/forge12.gd).

const F = preload("res://sim/forge12.gd")


func _profiles() -> Dictionary:
	Content.load_all()
	return Content.rules().get("g12_forge", {}).get("profiles", {})


func _golden(id: String) -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/forge12/%s.json" % id))
	return v if v is Dictionary else {}


func test_three_fixture_languages_reproduce_their_golden_packages() -> void:
	var P := _profiles()
	check_eq(P.size(), 3, "three fixture profiles")
	for id in P:
		var a := F.generate(P[id])
		var b := F.generate(P[id])
		check(not a.has("errors"), "%s generates" % id)
		check_eq(String(a.checksum), String(b.checksum), "%s: the same profile gives the same package" % id)
		check_eq(F.verify(a), "", "%s verifies" % id)
		check_eq(F.quality(a), [], "%s has no quality problems" % id)
		check_eq((a.lexicon as Dictionary).size(), F.CONCEPTS.size(), "%s has a word for every concept" % id)
		var g := _golden(String(id))
		check(not g.is_empty(), "%s has a golden package on disk" % id)
		if not g.is_empty():
			for c in F.CONCEPTS:
				if String(g.lexicon[c].native) != F.word(a, c):
					check(false, "%s: the word for %s changed from the golden package (%s -> %s)" % [id, c, String(g.lexicon[c].native), F.word(a, c)])
					break
			check_eq(F.names(a, "person", 5, "x"), F.names(g, "person", 5, "x"), "%s: names from the golden package match" % id)


func test_seed_changes_the_language_and_adding_nothing_changes_nothing() -> void:
	var p: Dictionary = (_profiles().scav_cant as Dictionary).duplicate(true)
	var a := F.generate(p)
	p.seed = int(p.seed) + 1
	var b := F.generate(p)
	var same := 0
	for c in F.CONCEPTS:
		if F.word(a, c) == F.word(b, c):
			same += 1
	check(same < F.CONCEPTS.size() / 4, "another seed gives another vocabulary (%d of %d words the same)" % [same, F.CONCEPTS.size()])
	var seen := {}
	for c in F.CONCEPTS:
		seen[F.word(a, c)] = true
	check_eq(seen.size(), F.CONCEPTS.size(), "no two concepts share a word")


func test_canon_lock() -> void:
	var p: Dictionary = (_profiles().fixture_xeno_a as Dictionary).duplicate(true)
	var a := F.generate(p)
	check_eq(F.word(a, "greeting"), "aelith", "a canon word is used as given")
	check_eq(F.word(a, "peace"), "ommae", "and the second one")
	p.seed = 777
	var b := F.generate(p)
	check_eq(F.word(b, "greeting"), "aelith", "another seed does not replace a canon word")
	check(F.word(b, "enemy") != F.word(a, "enemy"), "while generated words do change")
	p.canon["enemy"] = F.word(b, "friend")   # a new canon word that collides with what would have been generated
	var c := F.generate(p)
	check_eq(F.word(c, "enemy"), F.word(b, "friend"), "a new canon word takes its place")
	check(F.word(c, "friend") != F.word(c, "enemy"), "and the generated word that collided with it moves aside")
	check_eq(F.quality(c), [], "still no duplicates")


func test_bad_profiles_and_changed_packages_are_refused() -> void:
	check(String(F.validate_profile({"id": "x", "consonants": ["k"], "vowels": ["a", "e"], "syllables": {"CV": 1}})[0]).contains("3 consonants"), "too few consonants")
	check(String(F.validate_profile({"id": "x", "consonants": ["k", "t", "s"], "vowels": ["a", "e"], "syllables": {"CC": 1}})[0]).contains("no vowel"), "a syllable shape without a vowel")
	check(String(F.validate_profile({"id": "x", "consonants": ["k", "t", "s"], "vowels": ["a", "e"], "syllables": {"CV": 1}, "word_order": "OVS"})[0]).contains("word_order"), "an unsupported word order")
	check(String(F.validate_profile({"id": "x", "consonants": ["k", "t", "s"], "vowels": ["a", "e"], "syllables": {"CV": 1}, "canon": {"spaceship": "zog"}})[0]).contains("unknown concept"), "canon for a concept that does not exist")
	check(F.generate({"id": "x"}).has("errors"), "generate refuses a bad profile")
	var a := F.generate(_profiles().machine_proto)
	a.lexicon.enemy.native = "zzz"
	check(F.verify(a).contains("changed"), "an edited package fails its checksum")
	check_eq(F.verify({"x": 1}), "Not a language package.", "junk is refused")


func test_morphology_names_and_pronunciation() -> void:
	var a := F.generate(_profiles().scav_cant)
	var w := F.word(a, "soldier")
	check_eq(F.inflect(a, w, "plural"), w + String(a.morphology.plural), "plural goes behind")
	check_eq(F.inflect(a, w, "negation"), String(a.morphology.negation) + w, "negation goes in front")
	check_eq(F.inflect(a, w, "dual"), w, "an unknown feature leaves the word alone")
	var people := F.names(a, "person", 20, "roster")
	check_eq(people.size(), 20, "twenty names")
	var uniq := {}
	for n in people:
		uniq[n] = true
	check_eq(uniq.size(), 20, "all different")
	check_eq(F.names(a, "person", 20, "roster"), people, "the same scope gives the same names")
	check(F.names(a, "person", 5, "other") != people.slice(0, 5), "another scope gives other names")
	check(F.names(a, "operation", 1, "x")[0] == String(F.names(a, "operation", 1, "x")[0]).to_upper(), "operation names are in capitals")
	check(F.names(a, "galaxy", 3).is_empty(), "an unknown kind gives nothing")
	var syl := F.syllables(a, w)
	check_eq("".join(syl), w, "syllables add up to the word")
	check(F.pronounce(a, w).to_lower() == w and F.pronounce(a, w) != w, "the pronunciation guide marks the stressed syllable: %s" % F.pronounce(a, w))


func test_messages_round_trip_and_unknown_stays_unknown() -> void:
	var svo := F.generate(_profiles().scav_cant)
	var vso := F.generate(_profiles().machine_proto)
	var sov := F.generate(_profiles().fixture_xeno_a)
	var m := F.say(svo, "enemy_sighted", {"dir": "north"})
	check(bool(m.ok), "a known intent is said")
	check_eq(String(m.gloss), "enemy see north", "subject, verb, object")
	check_eq(String(m.subtitle), "Enemy sighted to the north.", "with a readable subtitle")
	check_eq(String(F.say(vso, "enemy_sighted", {"dir": "north"}).gloss), "see enemy north", "a verb-first language orders it differently")
	check_eq(String(F.say(sov, "enemy_sighted", {"dir": "north"}).gloss), "enemy north see", "and a verb-last one")
	var back := F.interpret(svo, String(m.native))
	check_eq(String(back.gloss), "enemy see north", "reading it back gives the same concepts")
	check_eq(float(back.confidence), 1.0, "with full confidence when every word is known")
	var part := F.interpret(svo, String(m.native), ["enemy"])
	check_eq(String(part.gloss), "enemy ? ?", "an observer who knows one word reads one word")
	check(float(part.confidence) < 0.5, "and the confidence says so")
	check_eq(String(F.interpret(svo, "blorp " + F.word(svo, "enemy")).gloss), "?? enemy", "a word that is not in the language stays unknown")
	var cross := F.interpret(vso, String(m.native))
	check(int(cross.known) < int(cross.total), "another language's message is not readable")
	var bad := F.say(svo, "declare_love")
	check(not bool(bad.ok) and String(bad.subtitle) == "[unknown message]", "an unknown intent is not invented")
	check_eq(String(F.say(svo, "enemy_sighted", {"dir": "sideways"}).gloss), "enemy see unknown", "a slot that is not a concept becomes 'unknown'")
	check(F.bible(sov).contains("## Lexicon") and F.bible(sov).contains("aelith (canon)"), "the language bible lists the lexicon and marks canon")
