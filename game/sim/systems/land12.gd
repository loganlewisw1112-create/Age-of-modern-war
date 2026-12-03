extends RefCounted
## G12 slice 10 (Phase III): terrestrial ecology, surface gathering and farms (docs/g12/LAND_AND_TACTICAL_AI.md).
## Off unless the match config has `land: true`; a match without it creates no state and hashes as before.
##
## The map is split into regions of 8 x 8 cells. Each region has:
##   woodland   how much timber stands there now, and the most it can carry (from its FOREST cells)
##   fertility  0 to 1, from its ground (grass is best, dirt half, hill poor; rock, water and roads nothing)
## Woodland grows back towards what the region carries (the growth law is the one in sim/xeno12.gd), slower when
## little is left, not at all in winter.
##
## Surface gathering: foot soldiers told to forage cut timber where they stand while they have no other order.
##   Every forager takes a little woodland a second and the side is paid for it. A stripped region gives nothing
##   until it has grown back. Any other order ends the foraging.
## Farms: a finished supply depot can be turned into a farmstead. Every ten seconds it pays according to the
##   fertility of its region and the season; it pays nothing while enemy units are close.
##
## Commands (world.gd COMMANDS):
##   forage12 {issuer, unit_ids}        the foot soldiers among them start foraging where they stand
##   farm12   {issuer, building_id}     turn that depot into a farmstead (cost in the rules)
## State (w.sys_state.land12): {cols, rows, wood: [..], cap: [..], fert: [..], forage: [unit ids],
##   farms: [building ids], got: {fid: {timber, crops}}}. Numbers: content/g12/rules_g12_land.json (provisional).

const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const Xeno12 = preload("res://sim/xeno12.gd")

const KEY := "land12"
const REGION := 8
const PLOT := "s_farm_plot12"     # the farm plot beside a farmstead (2 x 2, its own building)
const SITE := "s_cut_site12"      # a foragers' cutting site (1 x 1, its own building)
const SITE_REACH := 2.6
const TAKEOVER := ["move", "attack_move", "attack", "stop", "patrol", "guard", "hold", "load", "garrison", "ops12_start"]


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
	w.sys_state[KEY] = {"cols": cols, "rows": rows, "wood": wood, "cap": cap, "fert": fert, "forage": [], "farms": [], "got": {}}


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


static func foraging(w: SimWorld, uid: int) -> bool:
	return on(w) and (_st(w).forage as Array).has(uid)


## What a side has earned from the land so far: {timber, crops} in credits.
static func earned(w: SimWorld, fid: int) -> Dictionary:
	if not on(w):
		return {"timber": 0, "crops": 0}
	return _st(w).got.get(fid, {"timber": 0, "crops": 0})


static func _is_depot(b: Dictionary) -> bool:
	return String(b.kind) == "building" and String(b.def).contains("depot")


static func _foragers(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and int(e.owner) == int(cmd.issuer) and Soldiers12.is_soldier(e) and float(region(w, e.pos).wood) >= 1.0:
			out.append(e)
	return out


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Land use is off in this match."
	var R := rules()
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"forage12":
			if _foragers(w, cmd).is_empty():
				return "No foot soldier here is standing in woodland that has timber left."
			return ""
		"farm12":
			var b = w.entities.get(int(cmd.get("building_id", -1)))
			if b == null or int(b.owner) != fid or not _is_depot(b) or not bool(b.get("built", false)):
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
		"forage12":
			for e in _foragers(w, cmd):
				if not (st.forage as Array).has(int(e.id)):
					st.forage.append(int(e.id))
				e.order = {"type": "idle"}
			st.forage.sort()
			w.emit("ForageStarted", {"owner": fid, "units": cmd.get("unit_ids", [])})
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


## Any other order ends a soldier's foraging.
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	if not on(w) or not TAKEOVER.has(String(cmd.type)):
		return
	var st := _st(w)
	for id in cmd.get("unit_ids", []):
		(st.forage as Array).erase(int(id))


static func _pay(w: SimWorld, st: Dictionary, fid: int, what: String, amount: int) -> void:
	if amount <= 0:
		return
	w.credit(fid, {"credits": amount}, "land12_" + what)
	if not st.got.has(fid):
		st.got[fid] = {"timber": 0, "crops": 0}
	st.got[fid][what] = int(st.got[fid][what]) + amount


## Called once a second (Morale's realism pass, tick % 20 == 3).
static func on_tick(w: SimWorld) -> void:
	if w.tick % SimWorld.TICK_RATE != 3:
		return
	var st := _st(w)
	var R := rules()
	var sec := int(w.tick / SimWorld.TICK_RATE)
	# surface gathering
	if not (st.forage as Array).is_empty():
		var rate := float(R.get("forage_rate", 1.0))
		var value := float(R.get("timber_value", 2.0))
		var paid := {}
		var keep: Array = []
		for id in st.forage:
			var e = w.entities.get(int(id))
			if e == null or String((e.get("order", {}) as Dictionary).get("type", "idle")) != "idle":
				continue   # dead, or doing something else: no longer foraging
			var i := region_of(w, e.pos)
			if float(st.wood[i]) < rate:
				w.emit("ForageExhausted", {"owner": int(e.owner), "id": int(e.id), "pos": e.pos})
				continue
			st.wood[i] = snappedf(float(st.wood[i]) - rate, 0.01)
			paid[int(e.owner)] = float(paid.get(int(e.owner), 0.0)) + rate * value
			keep.append(int(id))
		st.forage = keep
		_sites(w, st)
		var fids: Array = paid.keys()
		fids.sort()
		for fid in fids:
			_pay(w, st, fid, "timber", int(round(float(paid[fid]))))
	elif not (st.get("sites", []) as Array).is_empty():
		_sites(w, st)
	if sec % 10 != 0:
		return
	# regrowth
	var g := float(R.get("regrow", 0.06)) * season_factor(w)
	if g > 0.0:
		for i in (st.wood as Array).size():
			var c := float(st.cap[i])
			if c > 0.0 and float(st.wood[i]) < c:
				var seed_stock := maxf(float(st.wood[i]), c * float(R.get("regrow_floor", 0.05)))   # stumps and seedlings: a stripped wood still comes back
				st.wood[i] = snappedf(minf(c, float(st.wood[i]) + Xeno12.logistic(seed_stock, c, g)), 0.01)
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
		_pay(w, st, int(b.owner), "crops", int(round(base * float(st.fert[region_of(w, b.pos)]) * season_factor(w))))
	st.farms = keep_f


# ---------------------------------------------------------------- placed objects: farm plot, cutting sites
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
			var bc := Vector2i(e.cell)
			var bs := int(e.size)
			if o.x < bc.x + bs and o.x + n > bc.x and o.y < bc.y + bs and o.y + n > bc.y:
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
		var bc := Vector2i(e.cell)
		var bs := int(e.size)
		if o.x - 1 < bc.x + bs and o.x + n + 1 > bc.x and o.y - 1 < bc.y + bs and o.y + n + 1 > bc.y:
			return true
	return false


## Takes a placed object away without a wreck.
static func _take_away(w: SimWorld, b: Dictionary) -> void:
	w.entities.erase(int(b.id))
	SimWorld.Movement.on_footprint_changed(w, Vector2i(b.cell), int(b.size), false)
	w.cache.erase("sim_index")
	w.cache.erase("unit_subsets")
	w.emit("EntityRemoved", {"id": int(b.id), "kind": "building", "def": String(b.def), "owner": int(b.owner), "pos": b.pos})


## Cutting sites: every forager works at a site within reach (SITE_REACH). A forager without one gets a site on the
## nearest free cell beside it (never on a road, in the trees, on a building or under a unit); foragers close
## together share one. A site nobody works at is taken away. st.sites = [building ids] ascending.
static func _sites(w: SimWorld, st: Dictionary) -> void:
	if not st.has("sites"):
		st["sites"] = []
	var used := {}
	var live: Array = []
	for sid in st.sites:
		if w.entities.has(int(sid)):
			live.append(int(sid))
	for uid in st.forage:
		var e = w.entities.get(int(uid))
		if e == null:
			continue
		var mine := -1
		for sid in live:
			if (w.entities[sid].pos as Vector2).distance_to(e.pos) <= SITE_REACH:
				mine = sid
				break
		if mine < 0:
			var c0: Vector2i = w.cell_of(e.pos)
			var best := Vector2i(-1, -1)
			var bd := INF
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var c := c0 + Vector2i(dx, dy)
					var d := (Vector2(c) + Vector2(0.5, 0.5)).distance_to(e.pos)
					if d < bd and d <= SITE_REACH and ground_free(w, c, 1):
						bd = d
						best = c
			if best.x >= 0:
				mine = w.spawn_building(SITE, int(e.owner), best, true)
				if mine >= 0:
					live.append(mine)
					live.sort()
		if mine >= 0:
			used[mine] = true
	var keep: Array = []
	for sid in live:
		if used.has(sid):
			keep.append(sid)
		else:
			_take_away(w, w.entities[sid])
	st.sites = keep


## Lines for an info card: a farmstead's yield, a forager's woodland.
static func info(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var rg := region(w, e.pos)
	if String(e.kind) == "building" and is_farm(w, e):
		out.append("Farmstead: %d credits every 10 s (fertility %d%%, season x%s)" % [
			int(round(float(rules().get("farm_yield", 30.0)) * float(rg.fertility) * season_factor(w))), int(round(float(rg.fertility) * 100.0)), str(season_factor(w))])
	elif String(e.kind) == "unit" and foraging(w, int(e.id)):
		out.append("Foraging: woodland here at %d%%" % int(round(100.0 * float(rg.wood) / maxf(1.0, float(rg.cap)))))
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
	return ["Timber cut: %d credits. Crops: %d credits from %d farmstead%s." % [int(g.timber), int(g.crops), farms, "" if farms == 1 else "s"]]
