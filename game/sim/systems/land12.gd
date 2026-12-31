extends RefCounted
## G12 slice 10 (Phase III): terrestrial ecology and farms (docs/g12/LAND_AND_TACTICAL_AI.md); G12 close-out: timber.
## Off unless the match config has `land: true`; a match without it creates no state and hashes as before.
##
## The map is split into regions of 8 x 8 cells. Each region has:
##   woodland   how much timber stands there now, and the most it can carry (from its FOREST cells)
##   fertility  0 to 1, from its ground (grass is best, dirt half, hill poor; rock, water and roads nothing)
## Woodland grows back towards what the region carries (the growth law is the one in sim/xeno12.gd), slower when
## little is left, not at all in winter.
##
## Timber (sim/systems/timber12.gd): the wood buildings' vehicles cut logs from the woodland and their workers saw them
##   into timber, a building material. Soldiers no longer forage (owner, 2026-12-06).
## Farms: a side's finished main supply building can be turned into a farmstead. Every ten seconds it makes food
##   (sim/systems/food12.gd; G12 close-out food12, owner 2026-12-07) according to the fertility of its region and the
##   season; it makes nothing while enemy units are close. A side without food (none farms today) is paid credits.
##
## Commands (world.gd COMMANDS):
##   farm12   {issuer, building_id}     turn that supply building into a farmstead (cost in the rules)
## State (w.sys_state.land12): {cols, rows, wood: [..], cap: [..], fert: [..], farms: [building ids],
##   plots: {depot id: plot id}, got: {fid: {timber, crops}}}  (timber in timber, crops in food).
## Numbers: content/g12/rules_g12_land.json (provisional).

const Xeno12 = preload("res://sim/xeno12.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")  # G13 slice 8: footprints that are not square
const EcoMatch12 = preload("res://sim/systems/eco_match12.gd")  # G12 close-out: ecology (plant health 1.0 when off)
const Timber12 = preload("res://sim/systems/timber12.gd")  # G12 close-out: wood buildings, workers and gatherer vehicles
const Food12 = preload("res://sim/systems/food12.gd")  # G12 close-out (food12): food stock, eating, hunger, selling

const KEY := "land12"
const REGION := 8
const PLOT := "s_farm_plot12"     # the farm plot beside a farmstead (2 x 2, its own building)


static func rules() -> Dictionary:
	return Content.rules().get("g12_land", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("land", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	if not enabled(w) or w.sys_state.has(KEY):
		return
	var R := rules()
	var cols := int(ceil(float(int(w.map.w)) / REGION))
	var rows := int(ceil(float(int(w.map.h)) / REGION))
	var wood: Array = []
	var cap: Array = []
	var fert: Array = []
	var per := float(R.get("timber_per_forest_cell", 40.0))
	var F: Dictionary = R.get("fertility", {})
	var t: PackedByteArray = w.map.terrain
	for ry in rows:
		for rx in cols:
			var forest := 0
			var sum := 0.0
			var n := 0
			for y in range(ry * REGION, mini((ry + 1) * REGION, int(w.map.h))):
				for x in range(rx * REGION, mini((rx + 1) * REGION, int(w.map.w))):
					var code := t[y * int(w.map.w) + x]
					n += 1
					if code == Terrain.FOREST:
						forest += 1
						sum += float(F.get("forest", 0.4))
					elif code == Terrain.GRASS:
						sum += float(F.get("grass", 1.0))
					elif code == Terrain.DIRT:
						sum += float(F.get("dirt", 0.5))
					elif code == Terrain.HILL:
						sum += float(F.get("hill", 0.3))
			var c := snappedf(float(forest) * per, 0.01)
			cap.append(c)
			wood.append(snappedf(c * float(R.get("timber_start", 0.8)), 0.01))
			fert.append(snappedf(sum / float(maxi(1, n)), 0.001))
	w.sys_state[KEY] = {"cols": cols, "rows": rows, "wood": wood, "cap": cap, "fert": fert, "farms": [], "got": {}}
	Timber12.setup(w)   # timber: the human sides' starting stock and the wood buildings' state
	Food12.setup(w)   # food: the human sides' starting stock (Machine has none)


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func region_of(w: SimWorld, pos: Vector2) -> int:
	var st := _st(w)
	var rx := clampi(int(pos.x) / REGION, 0, int(st.cols) - 1)
	var ry := clampi(int(pos.y) / REGION, 0, int(st.rows) - 1)
	return ry * int(st.cols) + rx


## {wood, cap, fertility} of the region a point is in ({} when land use is off).
static func region(w: SimWorld, pos: Vector2) -> Dictionary:
	if not on(w):
		return {}
	var st := _st(w)
	var i := region_of(w, pos)
	return {"wood": float(st.wood[i]), "cap": float(st.cap[i]), "fertility": float(st.fert[i])}


## How much grows and is harvested this season, 0 to 1 (1 when the match has no seasons).
static func season_factor(w: SimWorld) -> float:
	if not w.sys_state.has("env12"):
		return 1.0
	var season := String((w.cfg.get("env", {}) as Dictionary).get("season", "summer"))
	return float((rules().get("season", {}) as Dictionary).get(season, 1.0))


static func is_farm(w: SimWorld, b: Dictionary) -> bool:
	return on(w) and (_st(w).farms as Array).has(int(b.id))


## What a side has earned from the land so far: {timber: timber sawn, crops: credits from farms}.
static func earned(w: SimWorld, fid: int) -> Dictionary:
	if not on(w):
		return {"timber": 0, "crops": 0}
	return _st(w).got.get(fid, {"timber": 0, "crops": 0})


## G12 close-out (owner, 2026-12-06): each side farms from its own main supply building, the factions.json role
## "depot" at any stage (Human A depot, Human B salvage yard, Shadow Coalition black market). Machine does not farm.
static func is_supply(w: SimWorld, b: Dictionary) -> bool:
	if String(b.kind) != "building" or int(b.owner) < 0 or int(b.owner) >= w.factions.size():
		return false
	return String(b.def) != "" and supply_defs(w, int(b.owner)).has(String(b.def))


## The defs of a side's main supply building, one or more by stage.
static func supply_defs(w: SimWorld, fid: int) -> Array:
	var fdef := String(w.factions[fid].get("faction_def", ""))
	if fdef == "" or fdef == "machine":
		return []
	var f := Content.faction(fdef)
	var ids: Array = [String(f.get("roles", {}).get("depot", ""))]
	for sr in (f.get("stage_roles", {}) as Dictionary).values():
		if (sr as Dictionary).has("depot"):
			ids.append(String(sr.depot))
	return ids


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Land use is off in this match."
	var R := rules()
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"farm12":
			var b = w.entities.get(int(cmd.get("building_id", -1)))
			if b == null or int(b.owner) != fid or not is_supply(w, b) or not bool(b.get("built", false)):
				return "Pick one of your finished supply depots."
			if is_farm(w, b):
				return "That depot is already a farmstead."
			if float(region(w, b.pos).fertility) < float(R.get("farm_min_fertility", 0.2)):
				return "The ground around that depot is too poor to farm."
			if plot_cell(w, b).x < 0:
				return "There is no free ground beside that depot for the farm plot."
			return w.can_afford(fid, {"credits": int(R.get("farm_cost", 200))})
	return "Unknown order."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var st := _st(w)
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"farm12":
			if not w.spend(fid, {"credits": int(rules().get("farm_cost", 200))}, "farm12"):
				return
			# the farm plot takes real ground beside the depot (its own building, so nothing else can stand there)
			var depot: Dictionary = w.entities[int(cmd.building_id)]
			var pc := plot_cell(w, depot)
			var pid := w.spawn_building(PLOT, fid, pc, true) if pc.x >= 0 else -1
			if pid < 0:
				return
			if not st.has("plots"):
				st["plots"] = {}
			st.plots[int(cmd.building_id)] = pid
			st.farms.append(int(cmd.building_id))
			st.farms.sort()
			w.emit("FarmFounded", {"owner": fid, "id": int(cmd.building_id)})


## Another order to a worker on its way to a wood building ends the walk (world.gd calls this after every order).
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	if on(w):
		Timber12.on_applied(w, cmd)


static func _pay(w: SimWorld, st: Dictionary, fid: int, what: String, amount: int) -> void:
	if amount <= 0:
		return
	if Food12.has_food(w, fid):
		Food12.add(w, fid, amount, "farmstead")   # food12: the farmstead makes food, not credits
	else:
		w.credit(fid, {"credits": amount}, "land12_" + what)
	note_earned(w, fid, what, amount)


## Adds to what a side has earned from the land (timber12 notes the timber it saws).
static func note_earned(w: SimWorld, fid: int, what: String, amount: int) -> void:
	var st := _st(w)
	if not st.got.has(fid):
		st.got[fid] = {"timber": 0, "crops": 0}
	st.got[fid][what] = int(st.got[fid].get(what, 0)) + amount


## Called every tick by Morale's realism pass; the work runs once a second (tick % 20 == 3).
static func on_tick(w: SimWorld) -> void:
	Timber12.on_tick(w)   # wood buildings, workers and vehicles (once a second, same phase)
	if Food12.on(w):
		Food12.on_tick(w)   # food: meals, hunger, the computer player's food choices (once a second, same phase)
	if w.tick % SimWorld.TICK_RATE != 3:
		return
	var st := _st(w)
	var R := rules()
	var sec := int(w.tick / SimWorld.TICK_RATE)
	if sec % 10 != 0:
		return
	# regrowth
	var g := float(R.get("regrow", 0.06)) * season_factor(w)
	if g > 0.0:
		for i in (st.wood as Array).size():
			var c := float(st.cap[i])
			if c > 0.0 and float(st.wood[i]) < c:
				var seed_stock := maxf(float(st.wood[i]), c * float(R.get("regrow_floor", 0.05)))   # stumps and seedlings: a stripped wood still comes back
				st.wood[i] = snappedf(minf(c, float(st.wood[i]) + Xeno12.logistic(seed_stock, c, g * EcoMatch12.plant_health(w, i))), 0.01)
	# farms
	if (st.farms as Array).is_empty():
		return
	var keep_f: Array = []
	var base := float(R.get("farm_yield", 30.0))
	var near := float(R.get("farm_enemy_range", 8.0))
	for bid in st.farms:
		var b = w.entities.get(int(bid))
		var plot = w.entities.get(int((st.get("plots", {}) as Dictionary).get(int(bid), -1)))
		if b == null or plot == null:
			# the depot or its plot was destroyed: the farmstead is gone; what is left of the pair is cleared away
			if plot != null:
				_take_away(w, plot)
			(st.get("plots", {}) as Dictionary).erase(int(bid))
			continue
		keep_f.append(int(bid))
		var blocked := false
		for id in w.entities:
			var u: Dictionary = w.entities[id]
			if String(u.kind) == "unit" and w.is_enemy(int(b.owner), int(u.owner)) and (u.pos as Vector2).distance_to(b.pos) <= near:
				blocked = true
				break
		if blocked:
			continue
		_pay(w, st, int(b.owner), "crops", int(round(base * float(st.fert[region_of(w, b.pos)]) * season_factor(w) * EcoMatch12.plant_health(w, region_of(w, b.pos)))))
	st.farms = keep_f


# ---------------------------------------------------------------- placed objects: the farm plot
## True when the n x n footprint at o is free ground: inside the map, buildable terrain (so no road, forest, water,
## ridge or map building), and no building, resource, wreck or unit on it.
static func ground_free(w: SimWorld, o: Vector2i, n: int) -> bool:
	for dy in n:
		for dx in n:
			var c := o + Vector2i(dx, dy)
			if not w.in_bounds(c) or not Terrain.buildable(w.terrain_at(c)):
				return false
	var lo := Vector2(o) - Vector2(0.3, 0.3)
	var hi := Vector2(o) + Vector2(n, n) + Vector2(0.3, 0.3)
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if String(e.kind) == "building":
			if Foot13.overlaps(e, o, Vector2i(n, n)):
				return false
		elif e.has("pos"):
			var p: Vector2 = e.pos
			if p.x > lo.x and p.x < hi.x and p.y > lo.y and p.y < hi.y:
				return false
	return true


## Where the farm plot of depot b goes: the free 2 x 2 footprint touching the depot that is nearest its front
## (the rally side) and, when there is a choice, not wedged against another building; (-1, -1) when there is none.
static func plot_cell(w: SimWorld, b: Dictionary) -> Vector2i:
	var bc := Vector2i(b.cell)
	var bs := int(b.size)
	var n := int(Content.building(PLOT).get("size", 2))
	var best := Vector2i(-1, -1)
	var bd := INF
	var want := Vector2(bc) + Vector2(bs + 0.5 * n, bs * 0.5)   # centre of a plot just outside the +x side
	for y in range(bc.y - n, bc.y + bs + 1):
		for x in range(bc.x - n, bc.x + bs + 1):
			var touching := x == bc.x - n or x == bc.x + bs or y == bc.y - n or y == bc.y + bs
			var corner := (x == bc.x - n or x == bc.x + bs) and (y == bc.y - n or y == bc.y + bs)
			if not touching or corner or not ground_free(w, Vector2i(x, y), n):
				continue
			var d := (Vector2(x, y) + Vector2(n, n) * 0.5).distance_to(want)
			if _crowded(w, Vector2i(x, y), n, int(b.id)):
				d += 100.0        # ground wedged against another building is the last choice, so lanes stay open
			if d < bd:
				bd = d
				best = Vector2i(x, y)
	return best


## True when a building other than `skip` stands on the one-cell ring around the n x n footprint at o.
static func _crowded(w: SimWorld, o: Vector2i, n: int, skip: int) -> bool:
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if String(e.kind) != "building" or int(e.id) == skip:
			continue
		if Foot13.overlaps(e, o - Vector2i.ONE, Vector2i(n + 2, n + 2)):
			return true
	return false


## Takes a placed object away without a wreck.
static func _take_away(w: SimWorld, b: Dictionary) -> void:
	w.entities.erase(int(b.id))
	SimWorld.Movement.on_footprint_changed(w, Vector2i(b.cell), int(b.size), false)
	w.cache.erase("sim_index")
	w.cache.erase("unit_subsets")
	w.emit("EntityRemoved", {"id": int(b.id), "kind": "building", "def": String(b.def), "owner": int(b.owner), "pos": b.pos})


## Lines for an info card: a farmstead's yield; a wood building's deck and workers, a gatherer's work.
static func info(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var rg := region(w, e.pos)
	if String(e.kind) == "building" and is_farm(w, e):
		out.append("Farmstead: %d %s every 10 s (fertility %d%%, season x%s)" % [
			int(round(float(rules().get("farm_yield", 30.0)) * float(rg.fertility) * season_factor(w) * EcoMatch12.plant_health(w, region_of(w, e.pos)))), "food" if Food12.has_food(w, int(e.owner)) else "credits", int(round(float(rg.fertility) * 100.0)), str(season_factor(w))])
	out.append_array(Timber12.info(w, e))
	return out


static func report_lines(w: SimWorld, fid: int) -> Array:
	if not on(w):
		return []
	var g := earned(w, fid)
	var farms := 0
	for bid in _st(w).farms:
		var b = w.entities.get(int(bid))
		if b != null and int(b.owner) == fid:
			farms += 1
	var out := ["Timber sawn: %d. Crops: %d %s from %d farmstead%s." % [int(g.timber), int(g.crops), "food" if Food12.has_food(w, fid) else "credits", farms, "" if farms == 1 else "s"]]
	out.append_array(Food12.report_lines(w, fid))
	return out
