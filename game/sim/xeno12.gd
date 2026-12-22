extends RefCounted
## G12 slice 10: XENOGENESIS species, environment, ecology and population contracts
## (docs/g12/FORGE_AND_XENOGENESIS.md, design: docs/XENOGENESIS.md XG-01, XG-03, XG-04).
##
## An offline model over plain data: a set of species, a set of regions, and how many of each species live in each
## region. step() advances it one season. It is deterministic (no random numbers, fixed order) and every change is
## accounted for: what a population gains and loses in a step adds up exactly to its change, and animals that leave
## one region arrive in another. Nothing here touches a match and nothing here has authority over one; the only
## outputs besides the numbers are events and intents (proposals another system may act on or ignore).
##
## Species  {id, name, kind: producer | herbivore | carnivore | omnivore | sapient, diet: [species ids],
##           needs: {temp: [lo, hi], water: [lo, hi]}, growth, mortality, intake, yield, mobility, capacity,
##           territory (animals: the most a unit of area holds, whatever the food)}
##   producer: grows towards capacity * region fertility * region area * how well the region suits it
##   others:   eat their diet; births need food and a suitable region; unfed animals starve or move on
## Region   {id, name, biome, temp, water, fertility, area, neighbours: [region ids]}
## World    {schema, tick, species: {id: species}, regions: {id: region}, pop: {region: {species: amount}},
##           ledger: {region: {species: {births, starved, eaten, died, moved_in, moved_out}}}, events: [...]}
## Only species listed in the world can exist in it: a step never creates a new species.

const SCHEMA := 1
const KINDS := ["producer", "herbivore", "carnivore", "omnivore", "sapient"]
const EVENT_MAX := 200
const EXTINCT_BELOW := 0.5      # fewer than half an individual left in a region: the local population is gone
const FORAGE_SHARE := 0.5       # at most this share of a food source can be eaten in one step
const HUNGRY_BELOW := 0.6       # fed less than this: animals start to move on
const REFUGEE_BELOW := 0.5      # a sapient population fed less than this raises a refugee intent
const WORKFORCE_SHARE := 0.6    # share of a sapient population that can work


# ================================================================ validation
static func validate_species(sp) -> Array:
	var out: Array = []
	if not (sp is Dictionary) or (sp as Dictionary).is_empty():
		return ["There are no species."]
	for id in sp:
		var s = sp[id]
		if not (s is Dictionary):
			out.append("Species '%s' is not a dictionary." % String(id))
			continue
		if String(s.get("id", "")) != String(id):
			out.append("Species '%s' has a different id inside." % String(id))
		if not KINDS.has(String(s.get("kind", ""))):
			out.append("Species '%s' has unknown kind '%s'." % [String(id), String(s.get("kind", ""))])
			continue
		var kind := String(s.kind)
		var diet: Array = s.get("diet", [])
		if kind == "producer" and not diet.is_empty():
			out.append("Producer '%s' cannot have a diet." % String(id))
		if kind != "producer" and diet.is_empty():
			out.append("'%s' eats nothing." % String(id))
		for d in diet:
			if not (sp as Dictionary).has(String(d)):
				out.append("'%s' eats unknown species '%s'." % [String(id), String(d)])
			elif String(d) == String(id):
				out.append("'%s' eats itself." % String(id))
			elif kind == "herbivore" and String(sp[d].get("kind", "")) != "producer":
				out.append("Herbivore '%s' eats '%s', which is not a plant." % [String(id), String(d)])
			elif kind == "carnivore" and String(sp[d].get("kind", "")) == "producer":
				out.append("Carnivore '%s' eats the plant '%s'." % [String(id), String(d)])
		for k in ["temp", "water"]:
			var r = (s.get("needs", {}) as Dictionary).get(k, [])
			if not (r is Array) or (r as Array).size() != 2 or float(r[0]) > float(r[1]):
				out.append("'%s' needs a %s range [low, high]." % [String(id), k])
		for k in ["growth", "mortality", "mobility"]:
			if float(s.get(k, 0.0)) < 0.0 or float(s.get(k, 0.0)) > 1.0:
				out.append("'%s': %s must be 0 to 1." % [String(id), k])
		if float(s.get("yield", 0.0)) <= 0.0:
			out.append("'%s': yield must be above 0." % String(id))
		if kind == "producer" and float(s.get("capacity", 0.0)) <= 0.0:
			out.append("Producer '%s' needs a capacity above 0." % String(id))
		if kind != "producer" and float(s.get("intake", 0.0)) <= 0.0:
			out.append("'%s': intake must be above 0." % String(id))
	return out


static func validate_regions(rg) -> Array:
	var out: Array = []
	if not (rg is Dictionary) or (rg as Dictionary).is_empty():
		return ["There are no regions."]
	for id in rg:
		var r = rg[id]
		if not (r is Dictionary):
			out.append("Region '%s' is not a dictionary." % String(id))
			continue
		if float(r.get("area", 0.0)) <= 0.0:
			out.append("Region '%s' needs an area above 0." % String(id))
		if float(r.get("fertility", -1.0)) < 0.0 or float(r.get("fertility", -1.0)) > 1.0:
			out.append("Region '%s': fertility must be 0 to 1." % String(id))
		if float(r.get("water", -1.0)) < 0.0 or float(r.get("water", -1.0)) > 1.0:
			out.append("Region '%s': water must be 0 to 1." % String(id))
		for n in r.get("neighbours", []):
			if not (rg as Dictionary).has(String(n)):
				out.append("Region '%s' borders unknown region '%s'." % [String(id), String(n)])
			elif not ((rg[n] as Dictionary).get("neighbours", []) as Array).has(String(id)):
				out.append("Region '%s' borders '%s' but not the other way round." % [String(id), String(n)])
	return out


## Every problem with a fixture {species, regions, start}. Empty = a world can be made from it.
static func validate(fx) -> Array:
	if not (fx is Dictionary):
		return ["A fixture must be a dictionary."]
	var out: Array = validate_species(fx.get("species", {}))
	out.append_array(validate_regions(fx.get("regions", {})))
	if not out.is_empty():
		return out
	for rid in fx.get("start", {}):
		if not (fx.regions as Dictionary).has(String(rid)):
			out.append("Starting population in unknown region '%s'." % String(rid))
			continue
		for sid in fx.start[rid]:
			if not (fx.species as Dictionary).has(String(sid)):
				out.append("Starting population of unknown species '%s'." % String(sid))
			elif float(fx.start[rid][sid]) < 0.0:
				out.append("Starting population of '%s' is negative." % String(sid))
	return out


# ================================================================ world
## A world from a fixture. {"errors": [...]} when the fixture is not valid.
static func new_world(fx: Dictionary) -> Dictionary:
	var errs := validate(fx)
	if not errs.is_empty():
		return {"errors": errs}
	var w := {"schema": SCHEMA, "tick": 0, "species": (fx.species as Dictionary).duplicate(true),
		"regions": (fx.regions as Dictionary).duplicate(true), "pop": {}, "ledger": {}, "events": []}
	for rid in _sorted(w.regions):
		w.pop[rid] = {}
		for sid in _sorted(w.species):
			w.pop[rid][sid] = float(((fx.get("start", {}) as Dictionary).get(rid, {}) as Dictionary).get(sid, 0.0))
	return w


static func _sorted(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


## How well a region suits a species, 0 to 1: 1 inside both of its ranges, falling off outside them.
static func suitability(s: Dictionary, r: Dictionary) -> float:
	return _fit(float(r.get("temp", 15.0)), s.needs.temp, 10.0) * _fit(float(r.get("water", 0.5)), s.needs.water, 0.25)


static func _fit(v: float, rng: Array, slack: float) -> float:
	var lo := float(rng[0])
	var hi := float(rng[1])
	if v >= lo and v <= hi:
		return 1.0
	var d := lo - v if v < lo else v - hi
	return clampf(1.0 - d / slack, 0.0, 1.0)


## Growth of something towards a ceiling: fast when there is room, none at the ceiling, shrinking above it.
static func logistic(n: float, cap: float, rate: float) -> float:
	if cap <= 0.0:
		return -n * rate
	return n * rate * (1.0 - n / cap)


static func capacity(s: Dictionary, r: Dictionary) -> float:
	return float(s.get("capacity", 0.0)) * float(r.fertility) * float(r.area) * suitability(s, r)


static func total(w: Dictionary, sid: String) -> float:
	var t := 0.0
	for rid in w.pop:
		t += float(w.pop[rid].get(sid, 0.0))
	return t


## Advances the world one season. Returns the events of this step.
static func step(w: Dictionary) -> Array:
	w.tick = int(w.tick) + 1
	var rids := _sorted(w.regions)
	var sids := _sorted(w.species)
	var led := {}
	var fed := {}      # region -> species -> how well fed, 0..1
	var events: Array = []
	for rid in rids:
		led[rid] = {}
		fed[rid] = {}
		for sid in sids:
			led[rid][sid] = {"births": 0.0, "starved": 0.0, "eaten": 0.0, "died": 0.0, "moved_in": 0.0, "moved_out": 0.0}
	# 1. feeding: every eater takes from its diet; what is eaten is taken from the food's population
	for rid in rids:
		var pop: Dictionary = w.pop[rid]
		var want := {}      # food species -> total amount wanted, in food units
		var demand := {}    # eater -> food units wanted
		for sid in sids:
			var s: Dictionary = w.species[sid]
			if String(s.kind) == "producer" or float(pop[sid]) <= 0.0:
				continue
			demand[sid] = float(pop[sid]) * float(s.intake)
			var avail := 0.0
			for d in s.diet:
				avail += float(pop[String(d)]) * float(w.species[String(d)].yield) * FORAGE_SHARE
			fed[rid][sid] = clampf(avail / float(demand[sid]), 0.0, 1.0) if float(demand[sid]) > 0.0 else 1.0
			# split what it actually eats across its diet in proportion to what is there
			var eat := float(demand[sid]) * float(fed[rid][sid])
			for d in s.diet:
				var share := float(pop[String(d)]) * float(w.species[String(d)].yield) * FORAGE_SHARE
				if avail > 0.0:
					want[String(d)] = float(want.get(String(d), 0.0)) + eat * share / avail
		for d in _sorted(want):
			var units := float(want[d])
			var have := float(pop[d]) * float(w.species[d].yield) * FORAGE_SHARE
			if units > have:   # several eaters on one food: scale every one of them down
				var k := have / units
				for sid in demand:
					if (w.species[sid].diet as Array).has(d):
						fed[rid][sid] = float(fed[rid][sid]) * (1.0 - (1.0 - k) * _diet_share(w, pop, sid, d))
				units = have
			led[rid][d].eaten = snappedf(units / float(w.species[d].yield), 0.0001)
	# 2. births, starvation, natural deaths, plant growth
	for rid in rids:
		var r: Dictionary = w.regions[rid]
		var pop: Dictionary = w.pop[rid]
		for sid in sids:
			var s: Dictionary = w.species[sid]
			var n := float(pop[sid])
			var L: Dictionary = led[rid][sid]
			if n <= 0.0:
				continue
			if String(s.kind) == "producer":
				var g := logistic(n, capacity(s, r), float(s.growth))
				if g >= 0.0:
					L.births = snappedf(g, 0.0001)
				else:
					L.died = snappedf(-g, 0.0001)
			else:
				var f := float(fed[rid].get(sid, 1.0))
				var room := 1.0   # territory: a region only holds so many of an animal, however much food there is
				if s.has("territory"):
					var cap := float(s.territory) * float(r.area) * suitability(s, r)
					room = clampf(1.0 - n / cap, 0.0, 1.0) if cap > 0.0 else 0.0
				L.births = snappedf(n * float(s.growth) * f * suitability(s, r) * room, 0.0001)
				L.starved = snappedf(n * (1.0 - f) * float(s.get("starve", 0.3)), 0.0001)
				L.died = snappedf(n * float(s.mortality), 0.0001)
	# 3. moving on: hungry or badly suited animals go to the best neighbour
	for rid in rids:
		var r: Dictionary = w.regions[rid]
		for sid in sids:
			var s: Dictionary = w.species[sid]
			var n := float(w.pop[rid][sid])
			if String(s.kind) == "producer" or n <= 0.0 or float(s.get("mobility", 0.0)) <= 0.0:
				continue
			var here := suitability(s, r)
			if float(fed[rid].get(sid, 1.0)) >= HUNGRY_BELOW and here >= 0.3:
				continue
			var best := ""
			var bs := here * float(fed[rid].get(sid, 1.0))
			var nb: Array = (r.get("neighbours", []) as Array).duplicate()
			nb.sort()
			for o in nb:
				var sc := suitability(s, w.regions[o]) * _food_ratio(w, String(o), s)
				if sc > bs + 0.0001:
					bs = sc
					best = String(o)
			if best == "":
				continue
			var m := snappedf(n * float(s.mobility), 0.0001)
			led[rid][sid].moved_out = m
			led[best][sid].moved_in = snappedf(float(led[best][sid].moved_in) + m, 0.0001)
			events.append({"tick": int(w.tick), "type": "Migration", "species": sid, "from": rid, "to": best, "amount": m})
	# 4. apply the ledger; never below zero
	for rid in rids:
		for sid in sids:
			var L: Dictionary = led[rid][sid]
			var before := float(w.pop[rid][sid])
			var loss := float(L.starved) + float(L.eaten) + float(L.died) + float(L.moved_out)
			if loss > before + float(L.births) + float(L.moved_in):   # more leaving than there is: scale the losses, keep the books exact
				var room := before + float(L.births) + float(L.moved_in) - float(L.moved_out)
				var other := float(L.starved) + float(L.eaten) + float(L.died)
				var k := clampf(room / other, 0.0, 1.0) if other > 0.0 else 0.0
				for key in ["starved", "eaten", "died"]:
					L[key] = snappedf(float(L[key]) * k, 0.0001)
				loss = float(L.starved) + float(L.eaten) + float(L.died) + float(L.moved_out)
			var after := maxf(0.0, before + float(L.births) + float(L.moved_in) - loss)
			if after < EXTINCT_BELOW and before >= EXTINCT_BELOW and String(w.species[sid].kind) != "producer":
				L.died = snappedf(float(L.died) + after, 0.0001)
				after = 0.0
				events.append({"tick": int(w.tick), "type": "LocalExtinction", "species": sid, "region": rid})
			w.pop[rid][sid] = snappedf(after, 0.0001)
	# 5. intents: proposals only
	for rid in rids:
		for sid in sids:
			var s: Dictionary = w.species[sid]
			if String(s.kind) == "sapient" and float(w.pop[rid][sid]) > 0.0 and float(fed[rid].get(sid, 1.0)) < REFUGEE_BELOW:
				events.append({"tick": int(w.tick), "type": "RefugeeIntent", "species": sid, "region": rid,
					"people": snappedf(float(w.pop[rid][sid]) * (1.0 - float(fed[rid][sid])), 0.01)})
	w.ledger = led
	w["fed"] = fed
	for e in events:
		w.events.append(e)
	while (w.events as Array).size() > EVENT_MAX:
		w.events.pop_front()
	return events


## The share of an eater's diet that one food makes up in a region (by what is there to eat).
static func _diet_share(w: Dictionary, pop: Dictionary, sid: String, food: String) -> float:
	var all := 0.0
	var one := 0.0
	for d in w.species[sid].diet:
		var v := float(pop[String(d)]) * float(w.species[String(d)].yield)
		all += v
		if String(d) == food:
			one = v
	return one / all if all > 0.0 else 0.0


## Food available to a species in a region against what one more arrival would need, 0..1.
static func _food_ratio(w: Dictionary, rid: String, s: Dictionary) -> float:
	var avail := 0.0
	for d in s.diet:
		avail += float(w.pop[rid][String(d)]) * float(w.species[String(d)].yield) * FORAGE_SHARE
	var need := (float(w.pop[rid][String(s.id)]) + 1.0) * float(s.intake)
	return clampf(avail / need, 0.0, 1.0)


## People who can work in a region (sapient species only). A number for other systems to read; nothing is assigned.
static func workforce(w: Dictionary, rid: String) -> float:
	var t := 0.0
	for sid in w.species:
		if String(w.species[sid].kind) == "sapient":
			t += float(w.pop[rid].get(sid, 0.0)) * WORKFORCE_SHARE
	return snappedf(t, 0.01)


## Checks the books of the last step: for every population, change = births + moved in - losses, and everything
## that moved out of one region moved into another. Returns the problems found (empty = the books balance).
static func audit(before: Dictionary, after: Dictionary) -> Array:
	var out: Array = []
	var moved := {}
	for rid in after.ledger:
		var changed := 0.0   # residents (G13): every change of cohort arrives in another cohort of the same place
		for sid in after.ledger[rid]:
			var L: Dictionary = after.ledger[rid][sid]
			var exp := float(before.pop[rid][sid]) + float(L.births) + float(L.moved_in) - float(L.starved) - float(L.eaten) - float(L.died) - float(L.moved_out) \
				+ float(L.get("changed_in", 0)) - float(L.get("changed_out", 0))   # changed: residents only (G13)
			if absf(exp - float(after.pop[rid][sid])) > 0.002:
				out.append("%s in %s: the books say %.3f, the population is %.3f." % [String(sid), String(rid), exp, float(after.pop[rid][sid])])
			moved[sid] = float(moved.get(sid, 0.0)) + float(L.moved_in) - float(L.moved_out)
			changed += float(L.get("changed_in", 0)) - float(L.get("changed_out", 0))
			if float(after.pop[rid][sid]) < 0.0:
				out.append("%s in %s is negative." % [String(sid), String(rid)])
		if absf(changed) > 0.002:
			out.append("%s: %.3f changed cohort without arriving in one." % [String(rid), changed])
	for sid in moved:
		if absf(float(moved[sid])) > 0.002:
			out.append("%s: %.3f moved out without arriving anywhere." % [String(sid), float(moved[sid])])
	return out


static func hash_of(w: Dictionary) -> String:
	var d := w.duplicate(true)
	d.erase("events")
	return JSON.stringify(_norm(d), "", true).sha256_text()


## A world read back from JSON has its whole numbers as floats; hashing treats 12 and 12.0 as the same number.
static func _norm(v):
	if v is int:
		return float(v)
	if v is Dictionary:
		var o := {}
		for k in v:
			o[String(k)] = _norm(v[k])
		return o
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v


## One line per region for a report.
static func summary(w: Dictionary) -> Array:
	var out: Array = []
	for rid in _sorted(w.regions):
		var parts: Array = []
		for sid in _sorted(w.species):
			if float(w.pop[rid][sid]) > 0.0:
				parts.append("%s %d" % [String(w.species[sid].name), int(round(float(w.pop[rid][sid])))])
		out.append("%s: %s" % [String(w.regions[rid].get("name", rid)), ", ".join(parts) if not parts.is_empty() else "empty"])
	return out


# ================================================================ human residents (G13 POP-01)
## The same population code, for people who are counted one by one: integer cohorts "band:job" in a place (a bunker), each
## a list of resident ids in ascending order, with the ledger and audit() of the ecology above. A place is plain data:
##   {no, cohorts: {"adult:idle": [ids]}, next_id, born, moved_in, died, moved_out, health 0..100, pressure 0..100,
##    acc: {whole-number remainders}, ledger: {cohort: {births, starved, eaten, died, moved_in, moved_out, changed_in,
##    changed_out}}}
## changed_in / changed_out: growing up, growing old and taking or leaving a job: the same person in another cohort.
## Rates (rules) are parts per million per resident per day; a day has rules.steps_per_day steps. No random numbers.

const BANDS := ["child", "adult", "elder"]
const IDLE := "adult:idle"
const ID_SPAN := 1000000        # a resident's id = place number * ID_SPAN + serial
const PPM := 1000000
const BANDS_FRAIL := ["elder", "child", "adult"]   # who a famine or bad air takes first


static func cohort(band: String, job: String) -> String:
	return "%s:%s" % [band, job]


static func place_new(no: int) -> Dictionary:
	return {"no": no, "cohorts": {}, "next_id": 1, "born": 0, "moved_in": 0, "died": 0, "moved_out": 0, "health": 100,
		"pressure": 0, "acc": {}, "ledger": {}}


static func place_ledger_clear(p: Dictionary) -> void:
	p.ledger = {}


static func _row() -> Dictionary:
	return {"births": 0, "starved": 0, "eaten": 0, "died": 0, "moved_in": 0, "moved_out": 0, "changed_in": 0, "changed_out": 0}


static func _book(p: Dictionary, key: String, col: String, n: int) -> void:
	if not p.ledger.has(key):
		p.ledger[key] = _row()
	p.ledger[key][col] += n


static func _put(p: Dictionary, key: String, id: int) -> void:
	if not p.cohorts.has(key):
		p.cohorts[key] = []
	var a: Array = p.cohorts[key]
	a.insert(a.bsearch(id), id)


static func _drop(p: Dictionary, key: String, id: int) -> void:
	(p.cohorts[key] as Array).erase(id)
	if (p.cohorts[key] as Array).is_empty():
		p.cohorts.erase(key)


static func place_counts(p: Dictionary) -> Dictionary:
	var out := {}
	for k in _sorted(p.cohorts):
		out[k] = (p.cohorts[k] as Array).size()
	return out


static func place_total(p: Dictionary) -> int:
	var t := 0
	for k in p.cohorts:
		t += (p.cohorts[k] as Array).size()
	return t


static func band_total(p: Dictionary, band: String) -> int:
	var t := 0
	for k in p.cohorts:
		if String(k).begins_with(band + ":"):
			t += (p.cohorts[k] as Array).size()
	return t


static func _new_id(p: Dictionary) -> int:
	var id := int(p.no) * ID_SPAN + int(p.next_id)
	p.next_id = int(p.next_id) + 1
	return id


## New people from outside (a founding crew): booked as moved in. Returns their ids.
static func place_arrive(p: Dictionary, band: String, job: String, n: int) -> Array:
	var out: Array = []
	var key := cohort(band, job)
	for i in n:
		var id := _new_id(p)
		_put(p, key, id)
		out.append(id)
	p.moved_in = int(p.moved_in) + out.size()
	if not out.is_empty():
		_book(p, key, "moved_in", out.size())
	return out


## The residents of one band (all jobs), longest here first: [[id, cohort]].
static func _by_age(p: Dictionary, band: String) -> Array:
	var rows: Array = []
	for k in p.cohorts:
		if String(k).begins_with(band + ":"):
			for id in p.cohorts[k]:
				rows.append([id, k])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	return rows


## Whole events due this step for n residents at a rate; the remainder is carried, so nothing is rounded away.
static func _due(p: Dictionary, what: String, n: int, ppm: int, rules: Dictionary) -> int:
	var unit := PPM * int(rules.steps_per_day)
	var v := int(p.acc.get(what, 0)) + n * ppm
	p.acc[what] = v % unit
	return mini(v / unit, n)


static func _change(p: Dictionary, what: String, band: String, to: String, rules: Dictionary) -> void:
	var k := _due(p, what, band_total(p, band), int(rules[what]), rules)
	for row in (_by_age(p, band).slice(0, k) if k > 0 else []):
		_retask(p, row[1], to, row[0])


static func _die(p: Dictionary, what: String, bands: Array, col: String, rules: Dictionary) -> Array:
	var n := 0
	for band in bands:
		n += band_total(p, band)
	var k := _due(p, what, n, int(rules[what]), rules)
	var rows: Array = []
	for band in bands:
		if k > 0:
			rows.append_array(_by_age(p, band))
	var out: Array = []
	for row in rows.slice(0, k):
		_drop(p, row[1], row[0])
		_book(p, row[1], col, 1)
		p.died = int(p.died) + 1
		out.append(row[0])
	return out


## One step of a place. cond: {fed, air (life support served), room (free bunks)}. Returns {born: [ids], died: [ids]}.
static func place_step(p: Dictionary, rules: Dictionary, cond: Dictionary) -> Dictionary:
	place_ledger_clear(p)
	var fed := bool(cond.fed)
	var air := bool(cond.air)
	var water := bool(cond.get("water", true))   # G13 LIFE-01a: absent = enough (the ecology and older callers)
	var warm := bool(cond.get("warm", true))
	var morale := int(cond.get("morale", 50))   # POP-04: 50 = the plain rates
	var harm := (0 if fed else int(rules.hunger_harm)) + (0 if air else int(rules.air_harm)) \
		+ (0 if water else int(rules.thirst_harm)) + (0 if warm else int(rules.cold_harm))
	p.health = clampi(int(p.health) + (int(rules.heal) if harm == 0 else -harm), 0, 100)
	var mood := 0
	if rules.has("morale_low") and morale < int(rules.morale_low):
		mood = int(rules.morale_pressure)
	elif rules.has("morale_high") and morale >= int(rules.morale_high):
		mood = -int(rules.morale_pressure)
	p.pressure = clampi(int(p.pressure) + (-int(rules.pressure_down) if harm == 0 else int(rules.pressure_up)) + mood, 0, 100)
	_change(p, "age", "adult", cohort("elder", "none"), rules)
	_change(p, "grow", "child", IDLE, rules)
	var died := _die(p, "old_age", ["elder"], "died", rules)
	if int(p.health) < int(rules.starve_under):
		if not fed:
			died.append_array(_die(p, "starve", BANDS_FRAIL, "starved", rules))
		if not air:
			died.append_array(_die(p, "suffocate", BANDS_FRAIL, "died", rules))
		if not water:
			died.append_array(_die(p, "thirst", BANDS_FRAIL, "died", rules))
		if not warm:
			died.append_array(_die(p, "freeze", BANDS_FRAIL, "died", rules))
	var born: Array = []
	var room := int(cond.room)
	if harm == 0 and room > 0:
		var key := cohort("child", "none")
		var rate := int(rules.birth) * (50 + morale) / 100
		if bool(rules.get("birth_by_health", false)):   # G13: a worn-out population has fewer children
			rate = rate * int(p.health) / 100
		for i in mini(_due(p, "birth", band_total(p, "adult"), rate, rules), room):
			var id := _new_id(p)
			_put(p, key, id)
			_book(p, key, "births", 1)
			born.append(id)
		p.born = int(p.born) + born.size()
	return {"born": born, "died": died}


## Residents who want to leave this step (0 below the pressure line). The caller moves them if there is somewhere to go.
static func place_refugees(p: Dictionary, rules: Dictionary) -> int:
	if int(p.pressure) < int(rules.pressure_at):
		return 0
	return _due(p, "refugee", place_total(p), int(rules.refugee_move), rules)


## Moves up to n residents (idle adults first, then children, elders, workers; newest first) with their ids and cohorts.
static func place_move(from: Dictionary, to: Dictionary, n: int) -> Array:
	var keys := [IDLE, cohort("child", "none"), cohort("elder", "none")]
	for k in _sorted(from.cohorts):
		if not keys.has(k):
			keys.append(k)
	var out: Array = []
	for k in keys:
		while out.size() < n and from.cohorts.has(k):
			var id: int = (from.cohorts[k] as Array).back()
			_drop(from, k, id)
			_put(to, k, id)
			_book(from, k, "moved_out", 1)
			_book(to, k, "moved_in", 1)
			out.append(id)
	from.moved_out = int(from.moved_out) + out.size()
	to.moved_in = int(to.moved_in) + out.size()
	return out


## Jobs {job: workers wanted}: idle adults take open places; where fewer are wanted the newest leave. Adults only.
## fixed {id: job}: residents the player placed; they are never moved.
static func place_assign(p: Dictionary, jobs: Dictionary, fixed: Dictionary = {}) -> void:
	var held: Array = []
	for k in _sorted(p.cohorts):
		if String(k).begins_with("adult:") and k != IDLE:
			held.append(k)
	for k in held:
		var want := int(jobs.get(String(k).get_slice(":", 1), 0))
		while p.cohorts.has(k) and (p.cohorts[k] as Array).size() > want:
			var out := _last_free(p.cohorts[k], fixed)
			if out < 0:
				break
			_retask(p, k, IDLE, out)
	for job in _sorted(jobs):
		var k := cohort("adult", String(job))
		while p.cohorts.has(IDLE) and (p.cohorts.get(k, []) as Array).size() < int(jobs[job]):
			var next := _first_free(p.cohorts[IDLE], fixed)
			if next < 0:
				break
			_retask(p, IDLE, k, next)


static func _first_free(ids: Array, fixed: Dictionary) -> int:
	for id in ids:
		if not fixed.has(id):
			return id
	return -1


static func _last_free(ids: Array, fixed: Dictionary) -> int:
	for i in range(ids.size() - 1, -1, -1):
		if not fixed.has(ids[i]):
			return ids[i]
	return -1


static func _retask(p: Dictionary, from: String, to: String, id: int) -> void:
	_drop(p, from, id)
	_put(p, to, id)
	_book(p, from, "changed_out", 1)
	_book(p, to, "changed_in", 1)


## The ecology's audit() on a place: `before` is place_counts() from before the step. People who moved are booked against
## a second region "elsewhere", so the same moved-out-must-arrive rule holds for one place.
static func place_audit(before: Dictionary, p: Dictionary) -> Array:
	var now := place_counts(p)
	var keys := {}
	for d in [before, now, p.ledger]:
		for k in d:
			keys[k] = true
	var was := {"pop": {"here": {}, "elsewhere": {}}}
	var after := {"pop": {"here": {}, "elsewhere": {}}, "ledger": {"here": {}, "elsewhere": {}}}
	for k in _sorted(keys):
		var L: Dictionary = p.ledger.get(k, _row())
		was.pop.here[k] = int(before.get(k, 0))
		after.pop.here[k] = int(now.get(k, 0))
		after.ledger.here[k] = L
		var away := _row()
		away.moved_in = int(L.moved_out)
		away.moved_out = int(L.moved_in)
		was.pop.elsewhere[k] = int(L.moved_in)
		after.pop.elsewhere[k] = int(L.moved_out)
		after.ledger.elsewhere[k] = away
	return audit(was, after)
