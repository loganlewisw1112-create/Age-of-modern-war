extends RefCounted
## G13 slice 6 XG-02: names of finds and bunkers, the four sign systems on finds, and the Modern Human bunker dialect.
## Pure functions over content13/finds/scripts.json and sim/forge12.gd. Nothing here writes the world, uses the match's random
## source or needs a state key: every stream is forge12's own (seed + text key), so an answer never depends on what was asked before.
## The caches only save time; they are read-only.
##
## Names: a find is named from its place alone (match seed, entrance cell and depth, or the two entrance cells of a link), never
##   from its kind: the same place gives the same name whatever lies there, so a name cannot give the origin away.
## Signs: every kind of find has one of four systems (scripts.json script_of), each with its own signs, grammar and direction:
##   runs    short runs of one repeated scratch, columns read from the foot up
##   sounds  22 cut signs, one for each sound of the old tongue and one divider; the lines turn at each end and the signs with them
##   sevens  words of exactly seven signs in a ring; the seven curves each come once, a word starts with the last curve of the one before
##   mirror  one line that reads the same from both ends, never the same sign twice running (the middle apart)
##   Sign ids are never shared between systems. An id + 1000 or + 2000 is the same sign worn (base_id); LOST is a sign that is gone.
##   Signs are shown, never read: nothing here returns a meaning (reading them is G15).
## Canon lock: CANON holds the checksum of every data part. A changed part is refused (canon_error) and not used: names fall back to
##   UNNAMED and there are no signs. A deliberate change: tools/forge/script13_export.gd prints the new checksums.

const Forge = preload("res://sim/forge12.gd")

const DATA := "res://content13/finds/scripts.json"
const LOCK := "res://content13/finds/language_lock.json"
const CANON := {
	"scripts": "48d6ed84612b213be6ca288deef5bf8b12b8000f9e7027f9bf05716bc817b022",
	"bunker_dialect": "719f103c3986332c6094f2501c949bf149c066b45331a70b8f6fdb4eea46589e",
	"old_tongue": "42cc2cbfb83c2e918d9f90476228e2482ee4e683828b5061b9a4266dbfae096b",
}
const DIALECT := "bunker_dialect"
const HUMAN_A := "human_a"
const LOST := 0
const WORN := 1000                 # id + WORN * n = the n-th worn form
const WORN_FORMS := 2
const UNNAMED := "Unnamed site"
const NOTE := "Signs nobody can read yet."

## Filled whole when this script loads, in this order, and never written again (B-328: the view and the sim read them at the same time).
static var _data := _load_data()   # scripts.json, whole numbers as ints, read-only
static var _pkgs := _load_pkgs()   # language id -> locked package, "scripts" -> the four systems, read-only ({} = refused)
static var _marks := _load_marks() # sign id -> strokes


# ================================================================ data and canon lock
static func data() -> Dictionary:
	return _data


static func _load_data() -> Dictionary:
	return _frozen(_whole(_read(DATA)))


static func _load_pkgs() -> Dictionary:
	var out := {"scripts": _load_scripts()}
	for id in CANON:
		if id != "scripts":
			out[id] = _load_package(id)
	return out


static func _load_marks() -> Dictionary:
	var out := {}
	for s in _scripts():
		for g in _scripts()[s].signs:
			out[int(g.id)] = g.s
	return out


static func _read(path: String) -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## JSON gives every number as a float. A package's checksum counts "5" and "5.0" as different, so whole numbers become ints.
static func _whole(v):
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _whole(v[k])
		return d
	if v is Array:
		return (v as Array).map(func(x): return _whole(x))
	return int(v) if v is float and v == floorf(v) else v


static func _frozen(v):
	if v is Dictionary:
		for k in v:
			_frozen(v[k])
		v.make_read_only()
	elif v is Array:
		for x in v:
			_frozen(x)
		v.make_read_only()
	return v


## The checksum of the sign systems (everything in scripts.json but the profiles, which their packages cover, and the note).
static func scripts_checksum(d: Dictionary) -> String:
	var part := {}
	for k in d:
		if k != "_meta" and k != "profiles":
			part[k] = d[k]
	return JSON.stringify(part, "", true).sha256_text()


## Why a part cannot be used ("" = it can). part: "scripts", "bunker_dialect" or "old_tongue"; value: its data or package.
static func canon_error(part: String, value: Dictionary) -> String:
	if not CANON.has(part):
		return "'%s' is not a locked part." % part
	if part != "scripts":
		var err := Forge.verify(value)
		if err != "":
			return err
	var sum := scripts_checksum(value) if part == "scripts" else String(value.checksum)
	return "" if sum == String(CANON[part]) else "This is not the locked version of '%s'. Change CANON only on purpose." % part


## The package a profile gives today. The game uses the locked one; the test holds the two against each other.
static func generated(id: String) -> Dictionary:
	var p: Dictionary = (data().get("profiles", {}) as Dictionary).get(id, {})
	return Forge.generate(p) if not p.is_empty() else {}


## The locked package of a language, or {} when the file does not hold the locked version.
static func package(id: String) -> Dictionary:
	return _pkgs.get(id, {})


static func _load_package(id: String) -> Dictionary:
	var pkg: Dictionary = _whole((_read(LOCK).get("packages", {}) as Dictionary).get(id, {}))
	var err := canon_error(id, pkg)
	if err != "":
		push_warning("Script13 %s: %s" % [id, err])
		pkg = {}
	return _frozen(pkg)


static func dialect() -> Dictionary:
	return package(DIALECT)


## The four systems, or {} when scripts.json is not the locked version.
static func _scripts() -> Dictionary:
	return _pkgs.get("scripts", {})


static func _load_scripts() -> Dictionary:
	var err := canon_error("scripts", data())
	if err != "":
		push_warning("Script13 scripts: %s" % err)
	return data().scripts if err == "" else {}


# ================================================================ names
## One name of a kind (forge12 NAME_KINDS) for a place in this match. The same seed and key always give the same name.
static func name_at(match_seed: int, kind: String, key: String) -> String:
	var pkg := dialect()
	if pkg.is_empty() or key == "":
		return ""
	var got := Forge.names(pkg, kind, 1, "%d:%s" % [match_seed, key])
	return String(got[0]) if not got.is_empty() else ""


## The place of a find as text: entrance cell and depth, or the entrance cells of a link in fixed order. "" = the place is gone.
## No entity id is in it: ids depend on what else was built.
static func place_key(w: SimWorld, find: Dictionary) -> String:
	if String(find.get("where", "")) == "link":
		var net: Dictionary = w.sys_state.get("network13", {})
		var route: Array = (net.get("links", {}) as Dictionary).get(int(find.get("link_id", -1)), {}).get("route", [])
		if route.is_empty():
			return ""
		var a := Vector2i(route[0])
		var b := Vector2i(route[-1])
		return "l:%d,%d:%d,%d" % ([b.x, b.y, a.x, a.y] if b < a else [a.x, a.y, b.x, b.y])
	var entrance: Dictionary = w.entities.get(int(find.get("bunker", -1)), {})
	for floor in entrance.get("understrike_floors", []):
		if int(floor.id) == int(find.get("floor_id", -1)):
			return floor_key(Vector2i(int(floor.origin.x), int(floor.origin.z)), -int(floor.origin.y))
	return ""


static func floor_key(cell: Vector2i, depth: int) -> String:
	return "f:%d,%d:%d" % [cell.x, cell.y, depth]


static func site_name(w: SimWorld, find: Dictionary) -> String:
	var key := place_key(w, find)
	var got := name_at(w.seed_value, "site", key)
	if got == "":
		return UNNAMED
	var forms: Array = data().site_forms
	return "%s %s" % [got, String(forms[Forge._stream(w.seed_value, "site_form:" + key, 0).randi_range(0, forms.size() - 1)])]


## The dialect's own name of a Modern Human bunker, beside its number ("Bunker 2"). "" for any other side's building.
static func bunker_name(w: SimWorld, bunker_id: int) -> String:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if (entrance.get("understrike_floors", []) as Array).is_empty() or not w.factions.has(int(entrance.owner)) \
			or String(w.factions[int(entrance.owner)].faction_def) != HUMAN_A:
		return ""
	return name_at(w.seed_value, "bunker", "b:%d,%d" % [int(entrance.cell.x), int(entrance.cell.y)])


# ================================================================ signs
## The number the signs of a find grow from (contract: script_seed). From its place alone, like its name.
static func script_seed(w: SimWorld, find: Dictionary) -> int:
	return Forge._stream(w.seed_value, "script:" + place_key(w, find), 0).next_u32()


static func base_id(id: int) -> int:
	return id % WORN


## The sign ids of an inscription, in reading order. eroded: some signs worn (id + 1000 or + 2000) or LOST.
static func glyphs(kind: String, text_seed: int, eroded: bool) -> Array:
	return (text(kind, text_seed, eroded).get("ids", []) as Array).duplicate()


## An inscription: {look, dir, words [[ids]], ids}. {} for a kind without signs. words are what is drawn together (a run, a word,
## a ring, the line); ids are all of them in reading order, with the divider where the system has one.
static func text(kind: String, text_seed: int, eroded: bool) -> Dictionary:
	return _frozen(_write(String((data().get("script_of", {}) as Dictionary).get(kind, "")), text_seed, eroded))   # no cache: it would be written while a match runs


static func _write(script: String, text_seed: int, eroded: bool) -> Dictionary:
	var sc: Dictionary = _scripts().get(script, {})
	if sc.is_empty():
		return {}
	var rng := Forge._stream(text_seed, "text:" + script, 0)
	var words: Array = []
	match String(sc.system):
		"runs": words = _runs(rng, sc)
		"sounds": words = _sounds(rng, sc)
		"sevens": words = _sevens(rng, sc)
		"mirror": words = _mirror(rng, sc)
	if words.is_empty():
		return {}
	if eroded:
		_wear(Forge._stream(text_seed, "wear:" + script, 0), sc, words)
	var ids: Array = []
	for i in words.size():
		if i > 0 and sc.has("divider"):
			ids.append(int(sc.divider))
		ids.append_array(words[i])
	return {"look": String(sc.look), "dir": String(sc.dir), "words": words, "ids": ids}


static func _between(rng: SimRng, lo_hi: Array) -> int:
	return rng.randi_range(int(lo_hi[0]), int(lo_hi[1]))


static func _runs(rng: SimRng, sc: Dictionary) -> Array:
	var out: Array = []
	var last := -1
	for i in _between(rng, sc.words):
		var word: Array = []
		for r in _between(rng, sc.runs):
			var at := rng.randi_range(0, sc.signs.size() - 1)
			if at == last:
				at = (at + 1) % sc.signs.size()
			last = at
			for n in _between(rng, sc.run):
				word.append(int(sc.signs[at].id))
		out.append(word)
	return out


## Words of the old tongue, spelled one sign a sound; no word comes twice.
static func _sounds(rng: SimRng, sc: Dictionary) -> Array:
	var pkg := package(String(sc.language))
	if pkg.is_empty():
		return []
	var out: Array = []
	var pool: Array = Forge.CONCEPTS.duplicate()
	for i in _between(rng, sc.words):
		var word: Array = []
		for ch in Forge.word(pkg, String(pool.pop_at(rng.randi_range(0, pool.size() - 1)))):
			word.append(int(sc.signs[(sc.letters as Array).find(ch)].id))
		out.append(word)
	return out


## The signs stand in three rows of the same seven curves: bare, with one point, with two.
static func _sevens(rng: SimRng, sc: Dictionary) -> Array:
	var out: Array = []
	var first := rng.randi_range(0, 6)
	for i in _between(rng, sc.words):
		var left := range(7)
		left.erase(first)
		var word: Array = [first]
		while not left.is_empty():
			word.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
		first = int(word[-1])
		out.append(word.map(func(c): return int(sc.signs[int(c) + 7 * rng.randi_range(0, 2)].id)))
	return out


static func _mirror(rng: SimRng, sc: Dictionary) -> Array:
	var half: Array = []
	for i in _between(rng, sc.half):
		var at := rng.randi_range(0, sc.signs.size() - 1)
		if not half.is_empty() and int(sc.signs[at].id) == int(half[-1]):
			at = (at + 1) % sc.signs.size()
		half.append(int(sc.signs[at].id))
	var back := half.duplicate()
	back.reverse()
	return [half + back]


## Wears an inscription in place. wear [worn, lost] in 100. At least one sign stays whole or worn and at least one is no longer whole.
static func _wear(rng: SimRng, sc: Dictionary, words: Array) -> void:
	var worn := int(sc.wear[0])
	var lost := int(sc.wear[1])
	var hurt := 0
	var here := 0
	for word in words:
		for i in word.size():
			var r := rng.randi_range(0, 99)
			if r < worn:
				word[i] = int(word[i]) + WORN * rng.randi_range(1, WORN_FORMS)
				hurt += 1
			elif r < worn + lost:
				word[i] = LOST
				hurt += 1
			here += 1 if int(word[i]) != LOST else 0
		if String(sc.system) == "mirror":   # the line wears evenly from both ends
			for i in word.size() / 2:
				word[word.size() - 1 - i] = word[i]
	if hurt == 0 or here == 0:
		words[0][0] = int(sc.signs[0].id if int(words[0][0]) == LOST else words[0][0]) + WORN


## The strokes of a sign as point lists [x, y, x, y ..] on a field 4 wide and 6 high ([] for LOST and unknown ids).
static func strokes(id: int) -> Array:
	return _marks.get(base_id(id), [])


# ================================================================ what a side may see
## The signs on a find for one side: {look, dir, words, ids, note}, or {}: the find is not known to this side, its chamber is not open
## (a sign seen through closed rock would tell what lies there), or this kind carries none. Worn until research supports the find,
## then cleaned and copied whole. It names neither the kind nor the origin nor the system.
static func signs(w: SimWorld, fid: int, find: Dictionary) -> Dictionary:
	if not (find.get("known", {}) as Dictionary).has(fid) or not String(find.get("state", "")) in ["open", "worked_out"] \
			or not (data().carries as Array).has(String(find.get("kind", ""))) or place_key(w, find) == "":
		return {}
	var t := text(String(find.kind), script_seed(w, find), int((find.get("identity", {}) as Dictionary).get(fid, 0)) < 2)
	if t.is_empty():
		return {}
	var out := t.duplicate(true)
	out["note"] = NOTE
	return out
