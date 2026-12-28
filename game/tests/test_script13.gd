extends "res://tests/test_base.gd"
## G13 slice 6 XG-02 (U3-18): names of finds and bunkers, the four sign systems with worn forms, the Modern Human bunker dialect,
## the canon lock, and the drawing of the signs. sim/systems/script13.gd, presentation/view/glyphs13.gd, sim/forge12.gd NAME_KINDS.

const S = preload("res://sim/systems/script13.gd")
const F = preload("res://sim/forge12.gd")
const V = preload("res://presentation/view/glyphs13.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")

const OLD_KINDS := ["person", "place", "unit", "operation"]
const NEW_KINDS := ["site", "artifact", "material", "bunker", "district"]
## Origins as contract section 3 has them.
const ORIGIN := {"ore_body": "natural", "crystal_body": "natural", "quartz_vein": "natural", "void": "natural", "cavern": "natural",
	"hot_ground": "natural", "cut_stone": "ancient", "ribs": "nonhuman", "plates": "unknown"}
const ONE_EACH := ["cavern", "cut_stone", "ribs", "plates"]


## The statics as the game fills them when the script loads.
func _forget() -> void:
	S._data = S._load_data()
	S._pkgs = S._load_pkgs()
	S._marks = S._load_marks()


func _file(path: String) -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return S._whole(v) if v is Dictionary else {}


func _ids_of(kind: String) -> Array:
	return (S.data().scripts[S.data().script_of[kind]].signs as Array).map(func(g): return int(g.id))


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


func _find(e: Dictionary, kind: String, id := 900) -> Dictionary:
	return {"id": id, "kind": kind, "where": "floor", "bunker": int(e.id), "floor_id": int(e.understrike_floors[0].id), "link_id": -1,
		"known": {0: 5}, "identity": {0: 0}, "state": "open"}


# ---------------------------------------------------------------- reproducible, locked
func test_every_name_kind_of_g12_is_unchanged() -> void:
	var golden := _file("res://tests/fixtures/forge13/old_names.json")
	check(golden.size() == 3, "the list made with the G12 generator is there")
	check_eq(F.NAME_KINDS.keys().slice(0, 4), OLD_KINDS, "the old kinds stand first and in order")
	Content.load_all()
	for id in golden:
		var pkg := F.generate(Content.rules().g12_forge.profiles[id])
		check_eq(String(pkg.checksum), String(golden[id].checksum), "%s: the same package" % id)
		check_eq(F.bible(pkg).sha256_text(), String(golden[id].bible), "%s: the same language bible" % id)
		for kind in OLD_KINDS:
			for scope in golden[id].names[kind]:
				check_eq(F.names(pkg, kind, 12, scope), golden[id].names[kind][scope], "%s %s '%s'" % [id, kind, scope])


func test_same_seed_and_config_reproduce_names_signs_dialect_and_checksum() -> void:
	for id in ["bunker_dialect", "old_tongue"]:
		var made := S.generated(id)
		check_eq(String(made.get("checksum", "?")), String(S.CANON[id]), "%s: the profile gives the locked package" % id)
		check_eq(S.package(id), made, "%s: the file holds the same package" % id)
		check_eq(F.verify(S.package(id)), "", "%s verifies" % id)
		check_eq(F.quality(S.package(id)), [], "%s has no quality problems" % id)
	var golden := _file("res://tests/fixtures/forge13/corpus.json")
	check_eq(golden.get("texts", {}).size(), 27, "nine kinds, three seeds each")
	for key in golden.get("texts", {}):
		var kind := String(key).get_slice(":", 0)
		var n := int(String(key).get_slice(":", 1))
		check_eq([S.glyphs(kind, n, false), S.glyphs(kind, n, true)], golden.texts[key], "signs of %s" % key)
	for kind in golden.get("names", {}):
		check_eq(range(6).map(func(i): return S.name_at(4, kind, "f:%d,9:1" % i)), golden.names[kind], "names of the kind %s" % kind)


func test_answers_do_not_depend_on_what_was_asked_before() -> void:
	var asks: Array = []
	for kind in S.data().script_of:
		for n in [3, 4]:
			asks.append([kind, n, false])
			asks.append([kind, n, true])
	_forget()
	var first := {}
	for a in asks:
		first[str(a)] = [S.glyphs(a[0], a[1], a[2]), S.name_at(a[1], "site", a[0])]
	_forget()
	asks.reverse()
	for a in asks:
		check_eq([S.glyphs(a[0], a[1], a[2]), S.name_at(a[1], "site", a[0])], first[str(a)], "asked the other way round: %s" % str(a))
	var mine := S.glyphs("ribs", 3, false)
	mine.clear()
	check(not S.glyphs("ribs", 3, false).is_empty(), "a caller cannot change what the next one gets")
	check((S.dialect().lexicon as Dictionary).is_read_only(), "nor the dialect")


func test_canon_lock_refuses_a_silent_change() -> void:
	var pkg: Dictionary = S.package("bunker_dialect").duplicate(true)
	check_eq(S.canon_error("bunker_dialect", pkg), "", "the locked dialect is accepted")
	pkg.lexicon.tunnel.native = "hole"
	check(S.canon_error("bunker_dialect", pkg).contains("changed"), "an edited word is refused")
	pkg.checksum = F.checksum(pkg)
	check(S.canon_error("bunker_dialect", pkg).contains("not the locked version"), "also with a new checksum of its own")
	var p: Dictionary = S.data().profiles.old_tongue.duplicate(true)
	p.seed = int(p.seed) + 1
	check(S.canon_error("old_tongue", F.generate(p)).contains("not the locked version"), "another seed does not replace the old tongue")
	var d: Dictionary = S.data().duplicate(true)
	check_eq(S.canon_error("scripts", d), "", "the locked signs are accepted")
	d.scripts.s2.signs[3].s[0][0] = 1
	check(S.canon_error("scripts", d).contains("not the locked version"), "one moved stroke is refused")
	S._data = S._frozen(d)      # the game, handed the changed file: nothing is shown instead of something else
	S._pkgs = S._load_pkgs()
	S._marks = S._load_marks()
	check_eq(S.glyphs("cut_stone", 1, false), [], "changed signs are not used")
	_forget()
	S._pkgs = {"bunker_dialect": {}}
	check_eq(S.name_at(1, "site", "f:1,1:1"), "", "without the locked dialect there is no name")
	_forget()
	check(S.glyphs("cut_stone", 1, false).size() > 0 and S.name_at(1, "site", "f:1,1:1") != "", "and the real files work again")


# ---------------------------------------------------------------- four systems
func test_one_system_for_each_origin_and_no_shared_sign() -> void:
	var of := {}
	for kind in ORIGIN:
		var s := String(S.data().script_of.get(kind, ""))
		check(s != "" and of.get(ORIGIN[kind], s) == s, "%s has the signs of its origin" % kind)
		of[ORIGIN[kind]] = s
	check_eq(S.data().script_of.size(), ORIGIN.size(), "every kind and no other")
	var different := {}
	for o in of:
		different[of[o]] = true
	check_eq(different.size(), 4, "four origins, four systems")
	if ResourceLoader.exists("res://sim/systems/content13_s6.gd"):
		var kinds: Dictionary = load("res://sim/systems/content13_s6.gd").get_script_constant_map().get("KINDS", {})
		for kind in kinds:
			check_eq(String(kinds[kind].origin), String(ORIGIN.get(kind, "?")), "content13_s6 has the same origin for %s" % kind)
	var seen := {}
	var drawn := {}
	for kind in ONE_EACH:
		for id in _ids_of(kind):
			check(id > 0 and id < S.WORN and not seen.has(id), "sign %d belongs to one system" % id)
			seen[id] = kind
			for form in S.WORN_FORMS + 1:
				var d := V.dots(id + S.WORN * form)
				d.sort()
				if form == 0:
					check(not drawn.has(str(d)), "sign %d looks like no other (%s)" % [id, str(drawn.get(str(d), ""))])
				elif drawn.has(str(d)):
					check(drawn[str(d)][0] == kind, "worn sign %d of %s looks like %s" % [id, kind, str(drawn[str(d)])])
				if not drawn.has(str(d)):
					drawn[str(d)] = [kind, id, form]
	for n in 60:      # what the texts really use
		for kind in ONE_EACH:
			for id in S.glyphs(kind, n, true):
				check(id == S.LOST or seen.get(S.base_id(id), "") == kind, "text %d of %s uses its own signs only" % [n, kind])


func test_each_system_has_its_own_grammar() -> void:
	check_eq(ONE_EACH.map(func(k): return _ids_of(k).size()), [12, 22, 21, 11], "how many signs each has")
	check_eq(ONE_EACH.map(func(k): return String(S.text(k, 1, false).dir)), ["up", "turning", "ring", "both"], "four directions")
	var divider := int(S.data().scripts.s2.divider)
	var tongue := S.package("old_tongue")
	var words := {}
	for c in F.CONCEPTS:
		words[F.word(tongue, c)] = true
	for n in 80:
		for w in S.text("cavern", n, false).words:      # runs of one sign, 2 or 3 long, one or two in a group
			var runs := 1
			for i in range(1, w.size()):
				runs += 1 if w[i] != w[i - 1] else 0
			check(runs <= 2 and w.size() >= 2 and w.size() <= 6, "runs in text %d: %s" % [n, str(w)])
		var stone := S.text("cut_stone", n, false)
		check_eq(stone.ids.count(divider), stone.words.size() - 1, "a divider between two words, none at the ends")
		for w in stone.words:
			var said := "".join(w.map(func(id): return S.data().scripts.s2.letters[_ids_of("cut_stone").find(id)]))
			check(words.has(said), "'%s' is a word of the old tongue" % said)
		var ribs: Array = S.text("ribs", n, false).words
		for i in ribs.size():
			var curves: Array = ribs[i].map(func(id): return (id - 301) % 7)
			var all := curves.duplicate()
			all.sort()
			check_eq(all, range(7), "seven signs, each curve once")
			check(i == 0 or curves[0] == (ribs[i - 1][-1] - 301) % 7, "a word starts with the last curve of the one before")
		for eroded in [false, true]:
			var line := S.glyphs("plates", n, eroded)
			var back := line.duplicate()
			back.reverse()
			check_eq(back, line, "the line reads the same from both ends")
			for i in range(1, line.size() / 2):
				check(S.base_id(line[i]) != S.base_id(line[i - 1]), "never one sign twice running")


func test_worn_forms_keep_the_text_and_stay_readable_as_signs() -> void:
	for kind in ONE_EACH:
		var changed := {}
		for n in 60:
			var whole := S.glyphs(kind, n, false)
			var worn := S.glyphs(kind, n, true)
			check_eq(worn.size(), whole.size(), "%s %d: no sign is added or dropped" % [kind, n])
			check(worn != whole, "%s %d: something is worn" % [kind, n])
			check(worn.count(S.LOST) < worn.size(), "%s %d: something is left" % [kind, n])
			for i in whole.size():
				check(worn[i] == S.LOST or S.base_id(worn[i]) == whole[i], "%s %d: a worn sign is still that sign" % [kind, n])
				changed[worn[i] / S.WORN] = true
		check(changed.has(1) and changed.has(2), "%s: both worn forms occur" % kind)
		for id in _ids_of(kind):
			for size in [V.SMALL, V.LARGE]:
				var looks := {}
				for form in S.WORN_FORMS + 1:
					var img := V.sign_image(id + form * S.WORN, size, String(S.text(kind, 1, false).look))
					check_eq(img.get_size(), V.SIZE[size], "sign %d has the size of its cell" % id)
					check(not img.is_invisible(), "sign %d form %d is visible at size %d" % [id, form, size])
					looks[img.get_data()] = true
				check(looks.size() >= 2, "sign %d size %d: a worn form differs from the whole one" % [id, size])


func test_a_sign_is_never_the_mirror_of_another_where_lines_turn() -> void:
	var all := {}
	for id in _ids_of("cut_stone"):
		var d := V.dots(id)
		d.sort()
		all[str(d)] = id
	for id in _ids_of("cut_stone"):
		var m := V.dots(id).map(func(p): return Vector2i(4 - p.x, p.y))
		m.sort()
		check(int(all.get(str(m), id)) == id, "sign %d turned round is sign %s" % [id, str(all.get(str(m)))])


func test_layout_and_pictures() -> void:
	for kind in ONE_EACH:
		var t := S.text(kind, 5, true)
		for size in [V.SMALL, V.LARGE]:
			var l := V.layout(t, size, 60 * size)
			var drawn: Array = l.signs.map(func(s): return s.id)
			if kind == "cut_stone":
				check_eq(drawn, t.ids, "%s: every sign once, dividers too" % kind)
			else:
				check_eq(drawn.size(), t.ids.size(), "%s: every sign once" % kind)
			for i in l.signs.size():
				for j in i:
					check(not Rect2i(l.signs[i].at, V.SIZE[size]).intersects(Rect2i(l.signs[j].at, V.SIZE[size])),
						"%s size %d: signs %d and %d do not overlap" % [kind, size, j, i])
			check(l.size.x <= maxi(60 * size, t.words.size() * 8 * size) or kind == "plates", "%s fits its room: %s" % [kind, str(l.size)])
			var img := V.picture(t, size, 60 * size)
			check_eq(img.get_size(), l.size, "the picture has the size of the layout")
			check_eq(V.wall(img).get_size(), l.size + Vector2i(0, (l.size.x - 1) / 2), "and leans one down for two along")
	var turned: Array = V.layout(S.text("cut_stone", 5, false), V.SMALL, 60).signs
	check(turned.any(func(s): return s.mirror) and turned.any(func(s): return not s.mirror), "every second line of the cut signs runs back")
	check(V.card_texture({}, 200) == null, "no signs, no picture")


# ---------------------------------------------------------------- names
func test_new_name_kinds_and_the_dialect() -> void:
	var d := S.dialect()
	for c in F.CONCEPTS:
		check(bool(d.lexicon[c].canon) and not String(d.lexicon[c].native).contains(" "), "the word for %s is given, not made up" % c)
	check_eq(F.word(d, "tunnel"), "drift", "bunker talk")
	check_eq(String(F.say(d, "hold_position").native), "crew prop thisface", "says a message")
	for kind in NEW_KINDS:
		var names := F.names(d, kind, 40, "t")
		check_eq(names.size(), 40, "forty %s names" % kind)
		for n in names:
			check(String(n) == String(n).capitalize() and F.bad_word(S.data().profiles.bunker_dialect, String(n).to_lower()) == "", "%s keeps the sound rules" % n)
	check_eq(S.name_at(1, "galaxy", "x"), "", "an unknown kind gives nothing")
	var twice := 0
	for m in 100:      # forty places a match
		var seen := {}
		for i in 40:
			var n := S.name_at(m, "site", "f:%d,%d:1" % [i, m])
			twice += 1 if seen.has(n) else 0
			seen[n] = true
	check(twice <= 40, "of 4000 places at most 40 share a name with another one of their match (%d)" % twice)


func test_names_and_signs_never_tell_the_origin() -> void:
	var w := make_world({"network13": true})
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var names := {}
	var seeds := {}
	for kind in ORIGIN:
		var find := _find(e, kind)
		names[S.site_name(w, find)] = true
		seeds[S.script_seed(w, find)] = true
	check_eq([names.size(), seeds.size()], [1, 1], "one place has one name and one number, whatever lies there: %s" % str(names))
	check(names.keys()[0] != S.UNNAMED, "and it is a name")
	for kind in ORIGIN:
		var find := _find(e, kind)
		var got := S.signs(w, 0, find)
		check_eq(got.is_empty(), not (S.data().carries as Array).has(kind), "%s: signs or none" % kind)
		for word in ORIGIN.keys() + ORIGIN.values() + ["s1", "s2", "s3", "s4", "origin", "kind", "system"]:
			check(not str(got).contains('"%s"' % word), "the answer for %s holds no '%s'" % [kind, word])
		if got.is_empty():
			continue
		check(got.ids == S.glyphs(kind, S.script_seed(w, find), true), "%s: worn before support" % kind)
		find.identity[0] = 1
		check(S.signs(w, 0, find).ids == got.ids, "%s: a tentative find shows no more" % kind)
		find.identity[0] = 2
		check(S.signs(w, 0, find).ids == S.glyphs(kind, S.script_seed(w, find), false), "%s: whole once supported" % kind)
		check_eq(S.signs(w, 0, find).note, got.note, "%s: still unread" % kind)
		check_eq(S.signs(w, 1, find), {}, "%s: the other side sees nothing" % kind)
		for state in ["closed", "digging", "filled", "lost"]:
			find.state = state
			check_eq(S.signs(w, 0, find), {}, "%s: nothing while the chamber is %s" % [kind, state])


func test_bunker_names_are_modern_human_only_and_nothing_is_written() -> void:
	var w := make_world({"network13": true})
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	var other := _entrance(w, 1)
	w.factions[1].faction_def = "human_b"
	if not check(not a.is_empty() and not b.is_empty() and not other.is_empty(), "three bunker sites"):
		return
	var hash_before := w.state_hash()
	var events := w.events.size()
	var na := S.bunker_name(w, int(a.id))
	check(na != "" and na != S.bunker_name(w, int(b.id)), "two bunkers, two names")
	check_eq(S.bunker_name(w, int(other.id)), "", "no dialect name for another faction's bunker")
	check_eq(S.bunker_name(w, -5), "", "nor for a building that is not there")
	check_eq(S.bunker_name(w, int(w.buildings_of(0, "hq")[0].id)), "", "nor for one that is no bunker")
	var site := S.site_name(w, _find(a, "ribs"))
	S.signs(w, 0, _find(a, "ribs"))
	V.card_texture(S.text("ribs", 5, true), 200)
	check_eq([w.state_hash(), w.events.size()], [hash_before, events], "asking changes nothing in the match, its random source included")
	check_eq(S.site_name(w, _find(a, "ribs", 77)), site, "the find's own id is not in the name")
	var link := {"id": 5, "kind": "void", "where": "link", "link_id": 40, "bunker": int(a.id), "floor_id": -1}
	check_eq(S.site_name(w, link), S.UNNAMED, "a link that is gone has no name")
	w.sys_state.network13.links[40] = {"route": [a.cell, b.cell]}
	var there := S.site_name(w, link)
	w.sys_state.network13.links[40].route.reverse()
	check(there != S.UNNAMED and S.site_name(w, link) == there, "a link has one name from both ends: %s" % there)
	var again := make_world({"network13": true})
	check_eq(S.bunker_name(again, int(_entrance(again, 0).id)), na, "the same match gives the same name")
	w.seed_value += 1
	check(S.bunker_name(w, int(a.id)) != na and S.site_name(w, _find(a, "ribs")) != site, "another match seed gives other names")
