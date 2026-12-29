extends RefCounted
## G12 slice 10: Myrieme Forge language generation and communication foundations
## (docs/g12/FORGE_AND_XENOGENESIS.md, design: docs/MYRIEME_FORGE_INTEGRATION.md).
##
## A language is generated from a profile (a seed plus sound and grammar rules) into a package: a sound inventory,
## syllable rules, a lexicon keyed by stable concept ids, names, and message templates. The same profile and engine
## version always give the same package. Nothing here touches a match: these are pure functions over plain data,
## with no simulation authority.
##
## What is covered at foundation level (Forge engine numbers in brackets):
##   seed streams (01)        every word has its own stream from seed + concept id, so adding a concept never
##                            changes the words already generated
##   phonology (03)           consonant and vowel inventories from the profile
##   phonotactics (04)        weighted syllable shapes, forbidden sequences, length limits
##   morphology (06)          plural, agent, place, negation, honorific as affixes
##   lexicon (08)             stable concept ids -> native words
##   names (09)               people, places, units, operations; unique inside a scope
##   controlled messages (11) typed intents -> native text, a word-for-word gloss and a readable subtitle;
##                            reading a message back with only the concepts an observer knows
##   quality (14)             duplicates, forbidden sequences, unpronounceable clusters, empty words
##   package checks (15)      checksum, verify, canon lock
## Canon lock: a word listed under profile.canon is used exactly as given and is never replaced by generated output.

const ENGINE_VERSION := "forge12/1"
const SCHEMA := 1
## Stable concept ids. Add at the end; never rename or reorder (ids are what saves and templates refer to).
const CONCEPTS := [
	"enemy", "friend", "unit", "soldier", "vehicle", "aircraft", "base", "building", "weapon", "supply",
	"attack", "defend", "hold", "move", "retreat", "see", "request", "send", "destroy", "finish",
	"north", "south", "east", "west", "near", "far", "here", "there",
	"now", "later", "many", "few", "one", "two", "three", "all", "none",
	"help", "fire", "danger", "safe", "wounded", "dead", "ready", "mission", "target",
	"water", "food", "metal", "fuel", "power", "trade", "price",
	"sky", "ground", "under", "tunnel", "road", "river", "forest", "hill", "city",
	"leader", "people", "home", "war", "peace", "yes", "no", "greeting", "thanks", "unknown",
]
## Typed intents: the order of concept slots for a subject-verb-object language, and the English subtitle.
## "{x}" is a slot the caller fills with a concept id.
const INTENTS := {
	"enemy_sighted": {"s": ["enemy"], "v": ["see"], "o": ["{dir}"], "sub": "Enemy sighted to the {dir}."},
	"attack_target": {"s": ["unit"], "v": ["attack"], "o": ["target"], "sub": "Attacking the target."},
	"hold_position": {"s": ["unit"], "v": ["hold"], "o": ["here"], "sub": "Holding position."},
	"retreat": {"s": ["unit"], "v": ["retreat"], "o": ["now"], "sub": "Falling back."},
	"request_support": {"s": ["unit"], "v": ["request"], "o": ["help"], "sub": "Requesting support."},
	"mission_done": {"s": ["mission"], "v": ["finish"], "o": [], "sub": "Mission complete."},
	"wounded": {"s": ["soldier"], "v": [], "o": ["wounded"], "sub": "We have wounded."},
	"greeting": {"s": [], "v": ["greeting"], "o": ["friend"], "sub": "Greetings, friend."},
	"warning": {"s": [], "v": [], "o": ["danger", "{where}"], "sub": "Danger {where}."},
	"trade_offer": {"s": ["people"], "v": ["trade"], "o": ["{good}"], "sub": "We will trade {good}."},
	# G12 close-out (barks in matches): added at the end; the ones above are unchanged
	"moving": {"s": ["unit"], "v": ["move"], "o": ["there"], "sub": "Moving."},
	"under_fire": {"s": ["enemy"], "v": ["fire"], "o": ["here"], "sub": "Taking fire!"},
}
const SLOT_WORDS := {"north": "north", "south": "south", "east": "east", "west": "west", "near": "nearby", "far": "far off",
	"here": "here", "there": "over there", "water": "water", "food": "food", "metal": "metal", "fuel": "fuel", "power": "power"}
const NAME_KINDS := {"person": [2, 3], "place": [2, 4], "unit": [2, 3], "operation": [2, 3],
	# G13 slice 6 (XG-02): added at the end; the ones above are unchanged
	"site": [2, 3], "artifact": [2, 3], "material": [2, 3], "bunker": [2, 2], "district": [2, 2]}


# ================================================================ profile checks
## Every problem with a profile, as plain sentences. Empty = usable.
static func validate_profile(p) -> Array:
	var out: Array = []
	if not (p is Dictionary):
		return ["A language profile must be a dictionary."]
	if String(p.get("id", "")) == "":
		out.append("The profile has no id.")
	if (p.get("consonants", []) as Array).size() < 3:
		out.append("A language needs at least 3 consonants.")
	if (p.get("vowels", []) as Array).size() < 2:
		out.append("A language needs at least 2 vowels.")
	var syl = p.get("syllables", {})
	if not (syl is Dictionary) or (syl as Dictionary).is_empty():
		out.append("The profile has no syllable shapes.")
	else:
		for s in syl:
			for ch in String(s):
				if ch != "C" and ch != "V":
					out.append("Syllable shape '%s' may only use C and V." % String(s))
					break
			if not String(s).contains("V"):
				out.append("Syllable shape '%s' has no vowel." % String(s))
			if float(syl[s]) <= 0.0:
				out.append("Syllable shape '%s' needs a weight above 0." % String(s))
	if not ["SVO", "SOV", "VSO"].has(String(p.get("word_order", "SVO"))):
		out.append("word_order must be SVO, SOV or VSO.")
	var ms := int(p.get("max_syllables", 3))
	if ms < 1 or ms > 5:
		out.append("max_syllables must be 1 to 5.")
	for c in (p.get("canon", {}) as Dictionary):
		if not CONCEPTS.has(String(c)):
			out.append("Canon word for unknown concept '%s'." % String(c))
		elif String(p.canon[c]) == "":
			out.append("Canon word for '%s' is empty." % String(c))
	return out


# ================================================================ generation
static func _stream(seed_value: int, key: String, attempt: int) -> SimRng:
	return SimRng.new(absi(int(seed_value) * 1000003 + key.hash() * 31 + attempt * 7919) % 2147483647 + 1)


static func _pick(rng: SimRng, arr: Array) -> String:
	return String(arr[rng.randi_range(0, arr.size() - 1)])


static func _shape(rng: SimRng, syl: Dictionary) -> String:
	var keys: Array = syl.keys()
	keys.sort()
	var total := 0.0
	for k in keys:
		total += float(syl[k])
	var r := rng.randf() * total
	for k in keys:
		r -= float(syl[k])
		if r <= 0.0:
			return String(k)
	return String(keys[-1])


## One word of n syllables from a stream. No checks: the caller tests it and asks again if it is not allowed.
static func _word(rng: SimRng, p: Dictionary, n: int) -> String:
	var w := ""
	for i in n:
		for ch in _shape(rng, p.syllables):
			w += _pick(rng, p.consonants) if ch == "C" else _pick(rng, p.vowels)
	return w


## True when a word breaks the profile's sound rules.
static func bad_word(p: Dictionary, w: String) -> String:
	if w == "":
		return "empty"
	for f in p.get("forbid", []):
		if w.contains(String(f)):
			return "has the forbidden sequence '%s'" % String(f)
	var run := 0
	var vowels := {}
	for v in p.vowels:
		vowels[String(v)] = true
	var i := 0
	while i < w.length():
		# inventory items may be two letters ("sh", "ae"): take the longest match
		var two := w.substr(i, 2)
		var one := w.substr(i, 1)
		var is_v := vowels.has(two) or vowels.has(one)
		i += 2 if (vowels.has(two) or (p.consonants as Array).has(two)) and two.length() == 2 else 1
		run = 0 if is_v else run + 1
		if run > int(p.get("max_cluster", 2)):
			return "has more than %d consonants in a row" % int(p.get("max_cluster", 2))
	if w.length() > int(p.get("max_letters", 12)):
		return "is longer than %d letters" % int(p.get("max_letters", 12))
	return ""


static func _make(p: Dictionary, key: String, lo: int, hi: int, used: Dictionary) -> String:
	for attempt in 200:
		var rng := _stream(int(p.get("seed", 1)), key, attempt)
		var w := _word(rng, p, rng.randi_range(lo, hi))
		if bad_word(p, w) == "" and not used.has(w):
			return w
	return ""


## Builds the language package for a profile. {} with "errors" when the profile is not usable.
static func generate(p: Dictionary) -> Dictionary:
	var errs := validate_profile(p)
	if not errs.is_empty():
		return {"errors": errs}
	var used := {}
	var lex := {}
	var canon: Dictionary = p.get("canon", {})
	for c in canon:
		lex[String(c)] = {"native": String(canon[c]), "canon": true}
		used[String(canon[c])] = true
	var ms := int(p.get("max_syllables", 3))
	for c in CONCEPTS:
		if lex.has(c):
			continue
		var w := _make(p, "lex:" + c, 1, mini(ms, 2) if c.length() <= 4 else ms, used)
		lex[c] = {"native": w, "canon": false}
		used[w] = true
	var mor := {}
	for m in ["plural", "agent", "place", "negation", "honorific"]:
		var given := String((p.get("morphology", {}) as Dictionary).get(m, ""))
		mor[m] = given if given != "" else _make(p, "mor:" + m, 1, 1, used)
		used[String(mor[m])] = true
	var pkg := {
		"schema": SCHEMA, "engine_version": ENGINE_VERSION, "language_id": String(p.id), "name": String(p.get("name", p.id)),
		"family_id": String(p.get("family", p.id)), "seed": int(p.get("seed", 1)), "canon_version": int(p.get("canon_version", 1)),
		"modalities": (p.get("modalities", ["acoustic"]) as Array).duplicate(),
		"phonology": {"consonants": (p.consonants as Array).duplicate(), "vowels": (p.vowels as Array).duplicate(),
			"stress": String(p.get("stress", "first"))},
		"phonotactics": {"syllables": (p.syllables as Dictionary).duplicate(), "forbid": (p.get("forbid", []) as Array).duplicate(),
			"max_syllables": ms, "max_cluster": int(p.get("max_cluster", 2)), "max_letters": int(p.get("max_letters", 12))},
		"morphology": mor, "affix_side": (p.get("affix_side", {}) as Dictionary).duplicate(),
		"word_order": String(p.get("word_order", "SVO")), "lexicon": lex,
	}
	pkg["checksum"] = checksum(pkg)
	return pkg


static func checksum(pkg: Dictionary) -> String:
	var d := pkg.duplicate(true)
	d.erase("checksum")
	return JSON.stringify(d, "", true).sha256_text()


## Why a package cannot be trusted ("" = it can): wrong schema, a changed content, a missing part.
static func verify(pkg) -> String:
	if not (pkg is Dictionary) or not pkg.has("lexicon") or not pkg.has("checksum"):
		return "Not a language package."
	if int(pkg.get("schema", 0)) != SCHEMA:
		return "This package was made for another schema."
	if String(pkg.checksum) != checksum(pkg):
		return "The package was changed after it was made."
	for c in CONCEPTS:
		if not (pkg.lexicon as Dictionary).has(c) or String(pkg.lexicon[c].native) == "":
			return "The package has no word for '%s'." % c
	return ""


# ================================================================ words
static func word(pkg: Dictionary, concept: String) -> String:
	return String((pkg.lexicon as Dictionary).get(concept, {}).get("native", ""))


## A word with one feature: plural, agent (the one who does), place (where it is done), negation, honorific.
## Negation and honorific go in front unless the profile says otherwise (affix_side); the rest go behind.
static func inflect(pkg: Dictionary, native: String, feature: String) -> String:
	var affix := String((pkg.morphology as Dictionary).get(feature, ""))
	if native == "" or affix == "":
		return native
	var side := String((pkg.get("affix_side", {}) as Dictionary).get(feature, "prefix" if feature == "negation" or feature == "honorific" else "suffix"))
	return affix + native if side == "prefix" else native + affix


## The stressed syllable of a word shown in capitals, as a pronunciation guide ("vaKAsh").
static func pronounce(pkg: Dictionary, native: String) -> String:
	var parts := syllables(pkg, native)
	if parts.is_empty():
		return native
	var at := 0
	match String(pkg.phonology.get("stress", "first")):
		"last": at = parts.size() - 1
		"penult": at = maxi(0, parts.size() - 2)
	parts[at] = String(parts[at]).to_upper()
	return "".join(parts)


## Splits a word into syllables: each ends after its vowel, a final consonant run joins the last one.
static func syllables(pkg: Dictionary, native: String) -> Array:
	var vowels := {}
	for v in pkg.phonology.vowels:
		vowels[String(v)] = true
	var out: Array = []
	var cur := ""
	var i := 0
	while i < native.length():
		var two := native.substr(i, 2)
		var tok := two if two.length() == 2 and (vowels.has(two) or (pkg.phonology.consonants as Array).has(two)) else native.substr(i, 1)
		i += tok.length()
		cur += tok
		if vowels.has(tok):
			out.append(cur)
			cur = ""
	if cur != "":
		if out.is_empty():
			out.append(cur)
		else:
			out[-1] = String(out[-1]) + cur
	return out


# ================================================================ names
## n different names of one kind (person, place, unit, operation). `scope` keeps lists apart: the same scope and
## kind always give the same names; no name repeats inside a list or equals a lexicon word.
static func names(pkg: Dictionary, kind: String, n: int, scope := "") -> Array:
	var out: Array = []
	if not NAME_KINDS.has(kind):
		return out
	var p := {"seed": int(pkg.seed), "consonants": pkg.phonology.consonants, "vowels": pkg.phonology.vowels,
		"syllables": pkg.phonotactics.syllables, "forbid": pkg.phonotactics.forbid, "max_cluster": int(pkg.phonotactics.max_cluster),
		"max_letters": int(pkg.phonotactics.max_letters)}
	var used := {}
	for c in pkg.lexicon:
		used[String(pkg.lexicon[c].native)] = true
	var lo := int(NAME_KINDS[kind][0])
	var hi := int(NAME_KINDS[kind][1])
	for i in n:
		var w := _make(p, "name:%s:%s:%d" % [kind, scope, i], lo, hi, used)
		if w == "":
			break
		used[w] = true
		var shown := w.capitalize() if kind != "operation" else w.to_upper()
		if kind == "place":
			shown = inflect(pkg, w, "place").capitalize()
		out.append(shown)
	return out


# ================================================================ messages
## A typed message in the language. slots fills "{x}" places with concept ids, e.g. {"dir": "north"}.
## Returns {ok, native, gloss, subtitle, concepts}. An unknown intent gives ok = false and "[unknown message]".
static func say(pkg: Dictionary, intent: String, slots := {}) -> Dictionary:
	if not INTENTS.has(intent):
		return {"ok": false, "native": "", "gloss": "", "subtitle": "[unknown message]", "concepts": []}
	var t: Dictionary = INTENTS[intent]
	var order := String(pkg.get("word_order", "SVO"))
	var seq: Array = []
	for part in order:
		for c in t[String(part).to_lower()]:
			var id := String(c)
			if id.begins_with("{"):
				id = String(slots.get(id.substr(1, id.length() - 2), "unknown"))
			if not CONCEPTS.has(id):
				id = "unknown"
			seq.append(id)
	var native: Array = []
	for id in seq:
		native.append(word(pkg, id))
	var sub := String(t.sub)
	for k in slots:
		sub = sub.replace("{%s}" % String(k), String(SLOT_WORDS.get(String(slots[k]), String(slots[k]))))
	return {"ok": true, "native": " ".join(native), "gloss": " ".join(seq), "subtitle": sub, "concepts": seq}


## Reads a native message back word by word. known = the concept ids this observer has learned (null = all).
## Returns {gloss, known, total, confidence}: a word the observer does not know stays "?", and a word that is not
## in the language at all stays "??". Nothing is guessed.
static func interpret(pkg: Dictionary, native: String, known = null) -> Dictionary:
	var back := {}
	for c in pkg.lexicon:
		back[String(pkg.lexicon[c].native)] = String(c)
	var gloss: Array = []
	var hit := 0
	var words := native.split(" ", false)
	for w in words:
		if not back.has(w):
			gloss.append("??")
		elif known != null and not (known as Array).has(back[w]):
			gloss.append("?")
		else:
			gloss.append(String(back[w]))
			hit += 1
	return {"gloss": " ".join(gloss), "known": hit, "total": words.size(),
		"confidence": snappedf(float(hit) / float(maxi(1, words.size())), 0.01)}


# ================================================================ quality
## Problems in a package's words, as plain sentences. Empty = clean.
static func quality(pkg: Dictionary) -> Array:
	var out: Array = []
	var p := {"consonants": pkg.phonology.consonants, "vowels": pkg.phonology.vowels, "forbid": pkg.phonotactics.forbid,
		"max_cluster": int(pkg.phonotactics.max_cluster), "max_letters": int(pkg.phonotactics.max_letters)}
	var seen := {}
	var keys: Array = (pkg.lexicon as Dictionary).keys()
	keys.sort()
	for c in keys:
		var w := String(pkg.lexicon[c].native)
		if seen.has(w):
			out.append("'%s' is the word for both %s and %s." % [w, String(seen[w]), String(c)])
		seen[w] = c
		if bool(pkg.lexicon[c].get("canon", false)):
			continue   # canon words are kept as given, even where they break the generator's rules
		var why := bad_word(p, w)
		if why != "":
			out.append("The word for %s, '%s', %s." % [String(c), w, why])
	return out


## A short language bible as Markdown: sounds, grammar, the whole lexicon, sample names and messages.
static func bible(pkg: Dictionary) -> String:
	var s := "# %s (%s)\n\n" % [String(pkg.name), String(pkg.language_id)]
	s += "Engine %s, seed %d, checksum %s.\n\n" % [String(pkg.engine_version), int(pkg.seed), String(pkg.checksum).substr(0, 12)]
	s += "## Sounds\n\nConsonants: %s\n\nVowels: %s\n\nStress: %s syllable. Word order: %s.\n\n" % [
		" ".join(pkg.phonology.consonants), " ".join(pkg.phonology.vowels), String(pkg.phonology.stress), String(pkg.word_order)]
	s += "## Word building\n\n| Feature | Affix | Example |\n|---|---|---|\n"
	for m in ["plural", "agent", "place", "negation", "honorific"]:
		s += "| %s | %s | %s (from %s) |\n" % [m, String(pkg.morphology[m]), inflect(pkg, word(pkg, "soldier"), m), word(pkg, "soldier")]
	s += "\n## Lexicon\n\n| Concept | Word | Said |\n|---|---|---|\n"
	for c in CONCEPTS:
		s += "| %s | %s%s | %s |\n" % [c, word(pkg, c), " (canon)" if bool(pkg.lexicon[c].get("canon", false)) else "", pronounce(pkg, word(pkg, c))]
	s += "\n## Names\n\n"
	for k in ["person", "place", "unit", "operation"]:
		s += "%s: %s\n\n" % [k.capitalize(), ", ".join(names(pkg, k, 6, "bible"))]
	s += "## Messages\n\n| Intent | Native | Word for word | Subtitle |\n|---|---|---|---|\n"
	var slots := {"enemy_sighted": {"dir": "north"}, "warning": {"where": "near"}, "trade_offer": {"good": "fuel"}}
	var ids: Array = INTENTS.keys()
	ids.sort()
	for i in ids:
		var m := say(pkg, String(i), slots.get(i, {}))
		s += "| %s | %s | %s | %s |\n" % [String(i), String(m.native), String(m.gloss), String(m.subtitle)]
	return s
