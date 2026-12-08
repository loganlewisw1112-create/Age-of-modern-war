extends RefCounted
## G12 close-out: XENOGENESIS ecology in a match (docs/g12/FORGE_AND_XENOGENESIS.md, "In matches (G12 close-out)").
## Off unless the match config has `ecology: true`; a match without it creates no state, draws no random number and
## hashes exactly as before. Numbers: rules g12_xeno.match (content/g12/rules_g12_xeno.json).
##
## World: one sim/xeno12.gd region per land-use region (8 x 8 cells, the grid of sim/systems/land12.gd). From its
##   ground: fertility (the land-use values: grass 1, dirt 0.5, forest 0.4, hill 0.3, anything else 0), water (a base
##   plus the share of water and forest cells), land area, and a biome name. Temperature from the match's season.
##   Species: the temperate_valley fixture without its sapient people (grass, shrub, grazer, browser, stalker).
##   Start: plants at start.plants of what the region carries, animals per unit of land area x suitability x fertility.
## Steps: one xeno12 step every step_s seconds of match time (a match's season does not change, so the step is on a
##   fixed interval). No random numbers. The ledger audit (xeno12.audit) runs on every step; a failure is counted in
##   st.audit_bad and kept in st.audit_msg.
## War: in each region, every shell (indirect shot) or strike that lands, every unit or building destroyed and every
##   hit taken adds harm. At the next step the region loses harm / (harm + plant_half) x plant_max of its plants and
##   harm / (harm + animal_half) x animal_max of its animals, booked in the ledger as deaths; then its harm is cleared.
## Land use: plant_health(w, i) = plants in region i now against its plants at the start, at most 1 (exactly 1 when
##   the option is off). land12 multiplies a farmstead's yield and its region's timber regrowth by it.
## Hunting (hunt12, owner option A 2026-12-08; only when land use is on too, so Food12 has a state): at each step,
##   after the war's harm, every region where a side that eats (Food12.has_food: not Machine) has an idle foot unit
##   gives up share x (its hunted animals), at most max animals, split over the species by their numbers. They are
##   booked in the ledger as eaten (by people), so the herd shrinks and can be hunted out. The food (animals x food
##   per animal) is split equally between the sides hunting there, in side id order; each side keeps its fraction of
##   a food until it makes a whole one (Food12.add, src "hunt"). One hunt per region per step. Numbers: match.hunt
##   in content/g12/rules_g12_xeno.json (first values for the owner).
## State (w.sys_state.eco12m): {cols, rows, world: xeno world (pop, regions, species), harm: {region index: harm},
##   plants0: {region index: plants}, start: {species: total}, war: {species: killed by war}, steps, audit_bad,
##   audit_msg, next: tick of the next step, hunt (land use on only): {animals: {species: hunted}, food: {fid: food},
##   carry: {fid: fraction}, region: {region index: animals hunted}, last: {region index: [animals, food]} of the last
##   step}}.

const Xeno = preload("res://sim/xeno12.gd")
const Env12 = preload("res://sim/systems/env12.gd")
const Food12 = preload("res://sim/systems/food12.gd")

const KEY := "eco12m"
const REGION := 8
const WATER_CODES := [Terrain.WATER, Terrain.SHALLOW, Terrain.DEEP]


static func rules() -> Dictionary:
	return (Content.rules().get("g12_xeno", {}) as Dictionary).get("match", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("ecology", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func rid(i: int) -> String:
	return "r%04d" % i


static func setup(w: SimWorld) -> void:
	if not enabled(w) or w.sys_state.has(KEY):
		return
	var R := rules()
	var fx: Dictionary = ((Content.rules().get("g12_xeno", {}) as Dictionary).get("fixtures", {}) as Dictionary).get(String(R.get("fixture", "temperate_valley")), {})
	var species := {}
	for sid in R.get("species", []):
		var s: Dictionary = (fx.get("species", {}) as Dictionary).get(String(sid), {})
		if not s.is_empty() and String(s.kind) != "sapient":
			species[String(sid)] = s.duplicate(true)
	var cols := int(ceil(float(int(w.map.w)) / REGION))
	var rows := int(ceil(float(int(w.map.h)) / REGION))
	var temp := float((R.get("temp", {}) as Dictionary).get(Env12.season(w), 16.0))
	var F: Dictionary = (Content.rules().get("g12_land", {}) as Dictionary).get("fertility", {})
	var WR: Dictionary = R.get("water", {})
	var S0: Dictionary = R.get("start", {})
	var t: PackedByteArray = w.map.terrain
	var regions := {}
	var start := {}
	for ry in rows:
		for rx in cols:
			var n := 0
			var counts := {"forest": 0, "grass": 0, "dirt": 0, "hill": 0, "water": 0}
			for y in range(ry * REGION, mini((ry + 1) * REGION, int(w.map.h))):
				for x in range(rx * REGION, mini((rx + 1) * REGION, int(w.map.w))):
					var code := t[y * int(w.map.w) + x]
					n += 1
					if code == Terrain.FOREST:
						counts.forest += 1
					elif code == Terrain.GRASS:
						counts.grass += 1
					elif code == Terrain.DIRT:
						counts.dirt += 1
					elif code == Terrain.HILL:
						counts.hill += 1
					elif WATER_CODES.has(code):
						counts.water += 1
			var nn := float(maxi(1, n))
			var fert := (float(counts.forest) * float(F.get("forest", 0.4)) + float(counts.grass) * float(F.get("grass", 1.0))
				+ float(counts.dirt) * float(F.get("dirt", 0.5)) + float(counts.hill) * float(F.get("hill", 0.3))) / nn
			var wet := float(counts.water) / nn
			var wood := float(counts.forest) / nn
			var biome := "open ground"
			if wet >= 0.5:
				biome = "water"
			elif wood >= 0.35:
				biome = "woodland"
			elif float(counts.grass) / nn >= 0.4:
				biome = "grassland"
			elif float(counts.hill) / nn >= 0.3:
				biome = "hills"
			elif fert < 0.2:
				biome = "bare ground"
			var i := ry * cols + rx
			var nb: Array = []
			if ry > 0:
				nb.append(rid(i - cols))
			if rx > 0:
				nb.append(rid(i - 1))
			if rx < cols - 1:
				nb.append(rid(i + 1))
			if ry < rows - 1:
				nb.append(rid(i + cols))
			nb.sort()
			var r := {"id": rid(i), "name": "Region %d-%d" % [rx + 1, ry + 1], "biome": biome, "temp": temp,
				"water": snappedf(clampf(float(WR.get("base", 0.4)) + float(WR.get("water_cell", 0.6)) * wet + float(WR.get("forest_cell", 0.25)) * wood, 0.0, 1.0), 0.001),
				"fertility": snappedf(clampf(fert, 0.0, 1.0), 0.001),
				"area": snappedf(maxf(0.05, float(R.get("area", 8.0)) * float(n - int(counts.water)) / float(REGION * REGION)), 0.001),
				"neighbours": nb}
			regions[rid(i)] = r
			var sp := {}
			for sid in species:
				var s: Dictionary = species[sid]
				if String(s.kind) == "producer":
					sp[sid] = snappedf(float(S0.get("plants", 0.7)) * Xeno.capacity(s, r), 0.01)
				else:
					sp[sid] = snappedf(float(S0.get(sid, 0.0)) * float(r.area) * Xeno.suitability(s, r) * float(r.fertility), 0.01)
			start[rid(i)] = sp
	var world := Xeno.new_world({"species": species, "regions": regions, "start": start})
	if world.has("errors"):
		push_warning("ecology: the match world could not be built: %s" % String(world.errors[0]))
		return
	var st := {"cols": cols, "rows": rows, "world": world, "harm": {}, "plants0": {}, "start": {}, "war": {}, "steps": 0,
		"audit_bad": 0, "audit_msg": "", "next": w.tick + _step_ticks()}
	for i in cols * rows:
		st.plants0[i] = snappedf(plants(world, rid(i)), 0.01)
	for sid in Xeno._sorted(species):
		st.start[sid] = snappedf(Xeno.total(world, sid), 0.01)
		st.war[sid] = 0.0
	w.sys_state[KEY] = st


static func _step_ticks() -> int:
	return maxi(1, int(float(rules().get("step_s", 30.0)) * SimWorld.TICK_RATE))


## Plants (all producers) standing in a region.
static func plants(world: Dictionary, r: String) -> float:
	var t := 0.0
	for sid in Xeno._sorted(world.species):
		if String(world.species[sid].kind) == "producer":
			t += float(world.pop[r].get(sid, 0.0))
	return t


static func region_of(w: SimWorld, pos: Vector2) -> int:
	var st: Dictionary = w.sys_state[KEY]
	var rx := clampi(int(pos.x) / REGION, 0, int(st.cols) - 1)
	var ry := clampi(int(pos.y) / REGION, 0, int(st.rows) - 1)
	return ry * int(st.cols) + rx


## Plant health of land-use region i, 0 to 1: plants now against plants at the start. Exactly 1.0 when the option is
## off or the region had no plants (read by land12: farmstead yield and timber regrowth).
static func plant_health(w: SimWorld, i: int) -> float:
	if not w.sys_state.has(KEY):
		return 1.0
	var st: Dictionary = w.sys_state[KEY]
	var p0 := float((st.plants0 as Dictionary).get(i, 0.0))
	if p0 <= 0.0 or not (st.world.pop as Dictionary).has(rid(i)):
		return 1.0
	return clampf(plants(st.world, rid(i)) / p0, 0.0, 1.0)


## Once a tick at the end of the step: harm from this tick's events; every step_s seconds, one ecology step.
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var H: Dictionary = rules().get("harm", {})
	var n: int = w.events.size()
	for k in n:
		var ev: Dictionary = w.events[k]
		match String(ev.get("type", "")):
			"ShotFired":
				if bool(ev.get("indirect", false)):
					_harm(w, st, ev.get("to"), float(H.get("shell", 1.0)))
			"StrikeImpact":
				_harm(w, st, ev.get("pos"), float(H.get("strike", 4.0)))
			"Damage":
				var t = w.entities.get(int(ev.get("target", -1)))
				if t != null:
					_harm(w, st, t.get("pos"), float(H.get("hit", 0.05)))
			"EntityDestroyed":
				var kind := String(ev.get("kind", ""))
				if kind == "unit":
					_harm(w, st, ev.get("pos"), float(H.get("wreck", 2.0)))
				elif kind == "building":
					_harm(w, st, ev.get("pos"), float(H.get("building", 4.0)))
	if w.tick >= int(st.next):
		st.next = w.tick + _step_ticks()
		step(w)


static func _harm(w: SimWorld, st: Dictionary, p, amount: float) -> void:
	if p is Vector2i:
		p = Vector2(p)
	if not (p is Vector2) or amount <= 0.0:
		return
	var i := region_of(w, p)
	st.harm[i] = snappedf(float((st.harm as Dictionary).get(i, 0.0)) + amount, 0.001)


## One ecology step: xeno12.step, then the war's harm, then the ledger audit.
static func step(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var world: Dictionary = st.world
	var before := {"pop": (world.pop as Dictionary).duplicate(true)}
	Xeno.step(world)
	var R := rules()
	var sids := Xeno._sorted(world.species)
	var idx: Array = (st.harm as Dictionary).keys()
	idx.sort()
	for i in idx:
		var h := float(st.harm[i])
		var r := rid(int(i))
		if h <= 0.0 or not (world.pop as Dictionary).has(r):
			continue
		var pf := h / (h + float(R.get("plant_half", 40.0))) * float(R.get("plant_max", 0.9))
		var af := h / (h + float(R.get("animal_half", 15.0))) * float(R.get("animal_max", 0.95))
		for sid in sids:
			var p := float(world.pop[r][sid])
			if p <= 0.0:
				continue
			var animal := String(world.species[sid].kind) != "producer"
			var loss := snappedf(p * (af if animal else pf), 0.0001)
			var left := snappedf(p - loss, 0.0001)
			if animal and left < Xeno.EXTINCT_BELOW:
				loss = p      # the last of them in this region are gone
				left = 0.0
			world.pop[r][sid] = left
			world.ledger[r][sid].died = snappedf(float(world.ledger[r][sid].died) + loss, 0.0001)
			st.war[sid] = snappedf(float(st.war.get(sid, 0.0)) + loss, 0.01)
	st.harm = {}
	if Food12.on(w):
		_hunt(w, st, world)
	var bad := Xeno.audit(before, world)
	if not bad.is_empty():
		st.audit_bad = int(st.audit_bad) + 1
		st.audit_msg = String(bad[0])
	# keep the saved state small: the ledger and the step's events have been read
	world.ledger = {}
	world.erase("fed")
	world.events = []
	st.steps = int(st.steps) + 1


# ---------------------------------------------------------------- hunting (hunt12)
static func hunt_rules() -> Dictionary:
	return rules().get("hunt", {})


## An idle foot unit standing in the open: on foot, no order but idle or hold, not moving, not in a building or a
## transport, alive.
static func can_hunt(e: Dictionary) -> bool:
	if not e.has("pos") or int(e.get("hp", 1)) <= 0:
		return false
	if String(Content.unit(String(e.def)).get("move_class", "foot")) != "foot":
		return false
	if bool(e.get("moving", false)) or not ["idle", "hold"].has(String((e.get("order", {}) as Dictionary).get("type", "idle"))):
		return false
	return int(e.get("garrisoned_in", -1)) < 0 and int(e.get("transport_id", -1)) < 0


## {region index: [fid, ...]}: the regions where sides that eat have an idle foot unit, sides in id order.
static func hunters(w: SimWorld) -> Dictionary:
	var out := {}
	var fids: Array = w.factions.keys()
	fids.sort()
	for fid in fids:
		if not bool(w.factions[fid].get("alive", true)) or not Food12.has_food(w, int(fid)):
			continue
		for e in w.units_of(int(fid)):
			if not can_hunt(e):
				continue
			var i := region_of(w, e.pos)
			if not out.has(i):
				out[i] = []
			if not (out[i] as Array).has(int(fid)):
				(out[i] as Array).append(int(fid))
	return out


static func _hunt(w: SimWorld, st: Dictionary, world: Dictionary) -> void:
	var HR := hunt_rules()
	var food_of: Dictionary = HR.get("food", {})
	if food_of.is_empty():
		return
	if not st.has("hunt"):
		st.hunt = {"animals": {}, "food": {}, "carry": {}, "region": {}, "last": {}}
	var hs: Dictionary = st.hunt
	hs.last = {}
	var sids: Array = []
	for sid in Xeno._sorted(world.species):
		if food_of.has(sid):
			sids.append(sid)
	var by_region := hunters(w)
	var idx: Array = by_region.keys()
	idx.sort()
	for i in idx:
		var r := rid(int(i))
		if not (world.pop as Dictionary).has(r):
			continue
		var herd := 0.0
		for sid in sids:
			herd += float(world.pop[r].get(sid, 0.0))
		var take := minf(float(HR.get("max", 1.0)), float(HR.get("share", 0.1)) * herd)
		if herd < Xeno.EXTINCT_BELOW or take < 0.001:
			continue
		var got := 0.0
		var food := 0.0
		for sid in sids:
			var p := float(world.pop[r].get(sid, 0.0))
			if p <= 0.0:
				continue
			var room := snappedf(take - got, 0.0001)   # worldfix12: one hunt never takes more than `take`
			var t := minf(snappedf(take * p / herd, 0.0001), room)
			var left := snappedf(p - t, 0.0001)
			if left < Xeno.EXTINCT_BELOW and p <= room:
				t = p      # the last of them here are hunted out, when that still fits in this hunt's take
				left = 0.0
			if t <= 0.0:
				continue
			world.pop[r][sid] = left
			world.ledger[r][sid].eaten = snappedf(float(world.ledger[r][sid].eaten) + t, 0.0001)
			hs.animals[sid] = snappedf(float((hs.animals as Dictionary).get(sid, 0.0)) + t, 0.0001)
			got += t
			food += t * float(food_of.get(sid, 0.0))
		hs.region[int(i)] = snappedf(float((hs.region as Dictionary).get(int(i), 0.0)) + got, 0.0001)
		hs.last[int(i)] = [snappedf(got, 0.01), snappedf(food, 0.01)]
		var sides: Array = by_region[i]
		for fid in sides:
			var c := snappedf(float((hs.carry as Dictionary).get(fid, 0.0)) + food / float(sides.size()), 0.0001)
			var n := int(floor(c + 0.00001))
			hs.carry[fid] = snappedf(c - float(n), 0.0001)
			if n > 0:
				hs.food[fid] = int((hs.food as Dictionary).get(fid, 0)) + n
				Food12.add(w, int(fid), n, "hunt")


## Food side fid has had from hunting (0 when off).
static func hunt_food(w: SimWorld, fid: int) -> int:
	if not on(w) or not w.sys_state[KEY].has("hunt"):
		return 0
	return int((w.sys_state[KEY].hunt.food as Dictionary).get(fid, 0))


## Animals hunted in land-use region i so far (0 when off).
static func hunted_in(w: SimWorld, i: int) -> float:
	if not on(w) or not w.sys_state[KEY].has("hunt"):
		return 0.0
	return float((w.sys_state[KEY].hunt.region as Dictionary).get(i, 0.0))


# ---------------------------------------------------------------- what the player sees
## {biome, health, plants, animals: [[name, n]]} of land-use region i ({} when off).
static func region_info(w: SimWorld, i: int) -> Dictionary:
	if not on(w):
		return {}
	var world: Dictionary = w.sys_state[KEY].world
	var r := rid(i)
	if not (world.regions as Dictionary).has(r):
		return {}
	var animals: Array = []
	for sid in Xeno._sorted(world.species):
		if String(world.species[sid].kind) != "producer":
			animals.append([String(world.species[sid].name), int(round(float(world.pop[r][sid])))])
	return {"biome": String(world.regions[r].biome), "health": plant_health(w, i), "plants": plants(world, r),
		"had_plants": float(w.sys_state[KEY].plants0.get(i, 0.0)) > 0.0, "animals": animals}


## One line for a unit or building card: the ground it stands on ([] when off).
static func info(w: SimWorld, e: Dictionary) -> Array:
	if not on(w) or not e.has("pos"):
		return []
	var d := region_info(w, region_of(w, e.pos))
	if d.is_empty():
		return []
	var parts: Array = []
	for a in d.animals:
		parts.append("%s %d" % [String(a[0]).to_lower() + ("s" if int(a[1]) != 1 else ""), int(a[1])])
	var plant := "plants %d%%" % int(round(float(d.health) * 100.0)) if bool(d.had_plants) else "no plants"
	return ["Ground: %s, %s, %s%s" % [String(d.biome), plant, ", ".join(parts), hunt_text(w, region_of(w, e.pos))]]


## "; hunted for food: 3 (last step 1, 12 food)" for region i, "" when nothing was hunted there.
static func hunt_text(w: SimWorld, i: int) -> String:
	var n := hunted_in(w, i)
	if n < 0.05:
		return ""
	var last: Array = (w.sys_state[KEY].hunt.last as Dictionary).get(i, [])
	var t := "; hunted for food: %s" % _amt(n)
	if not last.is_empty():
		t += " (last step %s, %d food)" % [_amt(float(last[0])), int(round(float(last[1])))]
	return t


static func _amt(v: float) -> String:
	return str(int(round(v))) if v >= 9.5 else "%.1f" % v


## Totals for the report: {species: [name, at start, now, killed by war]}, regions stripped bare, species gone.
static func summary(w: SimWorld) -> Dictionary:
	if not on(w):
		return {}
	var st: Dictionary = w.sys_state[KEY]
	var world: Dictionary = st.world
	var pops := {}
	var gone: Array = []
	for sid in Xeno._sorted(world.species):
		var now := Xeno.total(world, sid)
		pops[sid] = [String(world.species[sid].name), float(st.start.get(sid, 0.0)), now, float(st.war.get(sid, 0.0))]
		if float(st.start.get(sid, 0.0)) >= Xeno.EXTINCT_BELOW and now < Xeno.EXTINCT_BELOW:
			gone.append(String(world.species[sid].name))
	var bare := 0
	var counted := 0
	for i in int(st.cols) * int(st.rows):
		var p0 := float(st.plants0.get(i, 0.0))
		if p0 < 1.0:
			continue
		counted += 1
		if plants(world, rid(i)) < float(rules().get("bare_below", 0.1)) * p0:
			bare += 1
	return {"pops": pops, "bare": bare, "regions": counted, "gone": gone, "steps": int(st.steps), "audit_bad": int(st.audit_bad)}


## The ECOLOGY section of the after-action report ([] when off).
static func report_lines(w: SimWorld) -> Array:
	var s := summary(w)
	if s.is_empty():
		return []
	var out: Array = []
	for sid in s.pops:
		var p: Array = s.pops[sid]
		out.append("%s: %s at the start, %s now (%s killed by the fighting)." % [String(p[0]), _num(float(p[1])), _num(float(p[2])), _num(float(p[3]))])
	out.append("Regions stripped bare: %d of %d with plants." % [int(s.bare), int(s.regions)])
	out.append("Species gone from the map: %s." % (", ".join(s.gone) if not (s.gone as Array).is_empty() else "none"))
	if w.sys_state[KEY].has("hunt"):
		var hs: Dictionary = w.sys_state[KEY].hunt
		var an: Array = []
		for sid in Xeno._sorted(hs.animals):
			an.append("%s %s" % [String(w.sys_state[KEY].world.species[sid].name).to_lower() + "s", _amt(float(hs.animals[sid]))])
		var fd: Array = []
		var fids: Array = (hs.food as Dictionary).keys()
		fids.sort()
		for fid in fids:
			fd.append("%s %d" % [String(w.factions[fid].get("name", "side %d" % int(fid))) if w.factions.has(fid) else "side %d" % int(fid), int(hs.food[fid])])
		out.append("Hunted for food: %s; food: %s." % [", ".join(an) if not an.is_empty() else "none", ", ".join(fd) if not fd.is_empty() else "none"])
	if int(s.audit_bad) > 0:
		out.append("The ecology books did not balance on %d of %d steps." % [int(s.audit_bad), int(s.steps)])
	return out


static func _num(v: float) -> String:
	var n := int(round(v))
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.substr(s.length() - 3) + o
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o
