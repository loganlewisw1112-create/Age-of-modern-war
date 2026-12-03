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
		for sid in after.ledger[rid]:
			var L: Dictionary = after.ledger[rid][sid]
			var exp := float(before.pop[rid][sid]) + float(L.births) + float(L.moved_in) - float(L.starved) - float(L.eaten) - float(L.died) - float(L.moved_out)
			if absf(exp - float(after.pop[rid][sid])) > 0.002:
				out.append("%s in %s: the books say %.3f, the population is %.3f." % [String(sid), String(rid), exp, float(after.pop[rid][sid])])
			moved[sid] = float(moved.get(sid, 0.0)) + float(L.moved_in) - float(L.moved_out)
			if float(after.pop[rid][sid]) < 0.0:
				out.append("%s in %s is negative." % [String(sid), String(rid)])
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
