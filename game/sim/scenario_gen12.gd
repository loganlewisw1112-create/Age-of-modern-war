extends RefCounted
## G12 slice 9: the scenario creator (docs/g12/SCENARIOS_AND_REPLAY.md).
## Turns a template (content/g12/scenarios12.json) plus a seed, a difficulty and optionally another map into a full
## scenario definition (sim/systems/scenario12.gd). The same inputs always give the same definition.
## Difficulty is two labelled handicaps and nothing hidden:
##   military  multiplies the size of the opposition's placed forces
##   economic  multiplies your starting credits
## Both numbers are written into the definition (definition.difficulty) so a record can show them.

const Scenario12 = preload("res://sim/systems/scenario12.gd")


static func rules() -> Dictionary:
	Content.load_all()
	return Content.rules().get("g12_scenarios", {})


## [{id, name}] in display order.
static func families() -> Array:
	var out: Array = []
	var f: Dictionary = rules().get("families", {})
	for id in ["crucible", "blackops", "academy"]:
		if f.has(id):
			out.append({"id": id, "name": String(f[id])})
	return out


## Templates of one family ("" = all), in file order: [{id, name, brief}].
static func list(family := "") -> Array:
	var out: Array = []
	for t in rules().get("templates", []):
		if family == "" or String(t.family) == family:
			out.append({"id": String(t.id), "name": String(t.name), "brief": String(t.brief), "family": String(t.family)})
	return out


static func difficulties() -> Array:
	return ["easy", "normal", "hard"]


static func template(id: String) -> Dictionary:
	for t in rules().get("templates", []):
		if String(t.id) == id:
			return t
	return {}


## The definition for a template. {} when the template is unknown. map = "" keeps the template's map.
static func make(id: String, seed_value: int, difficulty := "normal", map := "") -> Dictionary:
	var t := template(id)
	if t.is_empty():
		return {}
	var D: Dictionary = rules().get("difficulty", {}).get(difficulty, {"military": 1.0, "economic": 1.0})
	var d: Dictionary = t.duplicate(true)
	d["schema"] = Scenario12.SCHEMA
	d["seed"] = seed_value
	if map != "":
		d["map"] = map
	d["difficulty"] = {"preset": difficulty, "military": float(D.get("military", 1.0)), "economic": float(D.get("economic", 1.0))}
	d["generator"] = "scenario_gen12/1"
	var tagged := {}   # tags an objective or fail condition counts on are never scaled: the numbers in the text stay true
	for o in (d.objectives as Array) + (d.get("fail", []) as Array):
		if String(o.get("tag", "")) != "":
			tagged[String(o.tag)] = true
	for a in d.get("assets", []):
		if int(a.get("side", 0)) != 0 and not tagged.has(String(a.get("tag", ""))):
			a.n = maxi(1, int(round(float(a.get("n", 1)) * float(D.get("military", 1.0)))))
		else:
			a.n = int(a.get("n", 1))
	if not (d.sides as Array).is_empty():
		d.sides[0].credits = int(round(float(d.sides[0].credits) * float(D.get("economic", 1.0))))
		for s in d.sides:
			s.stage = int(s.stage)
			s.team = int(s.team)
			s.credits = int(s.credits)
	return d


## Match config for a template, ready for SimWorld.new_match. {} when the template is unknown.
static func config(id: String, seed_value: int, difficulty := "normal", map := "") -> Dictionary:
	var d := make(id, seed_value, difficulty, map)
	if d.is_empty():
		return {}
	return Scenario12.config(d)
