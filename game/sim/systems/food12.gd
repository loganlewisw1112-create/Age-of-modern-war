extends RefCounted
## G12 close-out (food12): food, a side stock (owner 2026-12-07: food "is either sold for credits OR utilized to feed
## your growing population", the more units a side has, the more of its food is eaten). Record: docs/g12/close12/food12.md.
## Off unless land use is on: Land12.setup creates the state and Land12.on_tick drives it, so a match without land
## use has no food state and hashes as before. Food is not a world.gd ledger key; it lives here.
##
## Who has food: the human sides (Human A, Human B, Shadow Coalition; the timber sides). Machine has none and never eats.
## Making food: farms call add() (the Depot farmstead in land12.gd, the farm buildings in farm12.gd).
## Eating: every 10 s each side eats ceil(pop used x 0.1). When the stock cannot cover the meal, the side eats what is
##   there and is hungry until its stock covers the next meal again. While hungry:
##     its soldiers' morale can rise no higher than a ceiling that falls 0.5 a second, down to the rally line + 5
##       (so hunger alone never breaks a squad or keeps a broken one from rallying);
##     it trains no new infantry (Work Crews and other farm workers still train): "No food: build or work farms" (can_produce, called by Production);
##     the HUD shows the warning (presentation/hud/food12_hud.gd).
## Selling: sell_food12 {issuer, amount} turns food into credits, 1 food for 1 credit, at the side's finished main
##   supply building (the Depot or its stage equivalent). Surplus: everything above 3 minutes of meals.
## Unlimited player (map editor): food never runs below the unlimited floor and the side is never hungry.
## Start stock: 200, or the side's map editor start stock (side cfg stock.food).
##
## State (w.sys_state.food12): {sides: {fid: {food, hungry, hs, made: [last 6 ten-second sums], eaten: [..], cur,
##   total_made, total_eaten, sold}}, ai: {fid: tick of the next farm try}}

const KEY := "food12"
const START := 200
const MEAL_PER_POP := 0.1          # food per pop used, every MEAL_SECS
const MEAL_SECS := 10
const SURPLUS_MEALS := 18          # 3 minutes of meals are kept; the rest is surplus
const PRICE := 1                   # credits per food sold
const DRAIN_PER_SEC := 0.5         # hungry: the morale ceiling falls this much a second
const FLOOR_OVER_RALLY := 5.0      # ... down to the rally line + 5
const BUCKETS := 6                 # ten-second sums kept for the per-minute rates
const NO_FOOD := "No food: build or work farms"


static func land_rules() -> Dictionary:
	return Content.rules().get("g12_land", {})


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## The sides that have food: the land-use human sides (the timber list); Machine never.
static func _food_side(w: SimWorld, fid: int) -> bool:
	if not w.factions.has(fid):
		return false
	var fd := String(w.factions[fid].get("faction_def", ""))
	if fd == "" or fd == "machine":
		return false
	return ((land_rules().get("timber", {}) as Dictionary).get("sides", []) as Array).has(fd)


## Called by Land12.setup (land use on).
static func setup(w: SimWorld) -> void:
	if w.sys_state.has(KEY):
		return
	var sides := {}
	var fids: Array = w.factions.keys()
	fids.sort()
	var cfg_sides: Array = w.cfg.get("sides", [])
	for fid in fids:
		if not _food_side(w, int(fid)):
			continue
		var start := START
		var i := int(fid)
		if bool(w.cfg.get("scenario_rules", true)) and i < cfg_sides.size() and cfg_sides[i] is Dictionary:
			var st = (cfg_sides[i] as Dictionary).get("stock")
			if st is Dictionary and (st as Dictionary).has("food"):
				start = clampi(int(st.food), 0, 1000000)   # map editor start stock
		sides[int(fid)] = {"food": start, "hungry": false, "hs": 0, "made": [], "eaten": [], "cur": 0,
			"total_made": 0, "total_eaten": 0, "sold": 0}
	w.sys_state[KEY] = {"sides": sides, "ai": {}}
	for fid in sides:
		_unlimited_fill(w, int(fid))


static func _side(w: SimWorld, fid: int):
	if not on(w):
		return null
	return (w.sys_state[KEY].sides as Dictionary).get(fid)


static func _unlimited_fill(w: SimWorld, fid: int) -> void:
	var s = _side(w, fid)
	if s != null and w.factions[fid].has("unlimited"):
		s.food = maxi(int(s.food), SimWorld.UNLIMITED_FLOOR)


# ---------------------------------------------------------------- public API (fact food12.api)
## True when side fid has food (land use on and not Machine).
static func has_food(w: SimWorld, fid: int) -> bool:
	return _side(w, fid) != null


static func stock(w: SimWorld, fid: int) -> int:
	var s = _side(w, fid)
	return 0 if s == null else int(s.food)


static func hungry(w: SimWorld, fid: int) -> bool:
	var s = _side(w, fid)
	return s != null and bool(s.hungry)


## Adds n food made by src ("farm", "farmstead", ...). No-op for a side without food.
static func add(w: SimWorld, fid: int, n: int, src: String = "farm") -> void:
	var s = _side(w, fid)
	if s == null or n <= 0:
		return
	s.food = int(s.food) + n
	s.cur = int(s.cur) + n
	s.total_made = int(s.total_made) + n
	w.emit("FoodMade", {"owner": fid, "n": n, "src": src})


## Takes up to n food; returns what was taken.
static func take(w: SimWorld, fid: int, n: int, cause: String = "") -> int:
	var s = _side(w, fid)
	if s == null or n <= 0:
		return 0
	var got := mini(n, int(s.food))
	s.food = int(s.food) - got
	_unlimited_fill(w, fid)
	return got


## Food one meal takes now: ceil(pop used x 0.1).
static func meal(w: SimWorld, fid: int) -> int:
	if not w.factions.has(fid):
		return 0
	return int(ceil(float(maxi(0, int(w.factions[fid].pop))) * MEAL_PER_POP - 0.000001))


## Food above 3 minutes of meals (0 when there is none).
static func surplus(w: SimWorld, fid: int) -> int:
	if not has_food(w, fid) or w.factions[fid].has("unlimited"):
		return 0
	return maxi(0, stock(w, fid) - SURPLUS_MEALS * meal(w, fid))


## Short of food: hungry, or less than a minute of meals left. The computer player builds and works farms then.
static func short(w: SimWorld, fid: int) -> bool:
	if not has_food(w, fid) or w.factions[fid].has("unlimited"):
		return false
	return hungry(w, fid) or stock(w, fid) < 6 * maxi(1, meal(w, fid))


## Food made and eaten over the last minute: {made, eaten}.
static func rates(w: SimWorld, fid: int) -> Dictionary:
	var s = _side(w, fid)
	if s == null:
		return {"made": 0, "eaten": 0}
	var m := 0
	var e := 0
	for v in s.made:
		m += int(v)
	for v in s.eaten:
		e += int(v)
	return {"made": m, "eaten": e}


## Production gate: a hungry side trains no infantry (farm workers excepted). "" when allowed.
static func can_produce(w: SimWorld, fid: int, item: String) -> String:
	if not hungry(w, fid):
		return ""
	var p := Content.production(item)
	var workers: Array = (land_rules().get("timber", {}) as Dictionary).get("workers", [])
	for u in p.get("spawns", []):
		var d := Content.unit(String(u))
		if d.has("morale") and not workers.has(String(u)):
			return NO_FOOD
	return ""


# ---------------------------------------------------------------- command: sell_food12 {issuer, amount}
## The side's finished main supply building ({} when it has none).
static func market_of(w: SimWorld, fid: int) -> Dictionary:
	var best := {}
	if fid < 0 or fid >= w.factions.size():
		return best
	for d in SimWorld.Land12.supply_defs(w, fid):
		for b in (w.buildings_of(fid, d) if d != "" else []):
			if bool(b.get("built", false)) and (best.is_empty() or int(b.id) < int(best.id)):
				best = b
	return best


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Land use is off in this match."
	var fid := int(cmd.issuer)
	if String(cmd.get("type", "")) != "sell_food12":
		return "Unknown order."
	if not has_food(w, fid):
		return "This side has no food."
	var n := int(cmd.get("amount", 0))
	if n <= 0:
		return "Sell at least 1 food."
	if n > stock(w, fid):
		return "Only %d food to sell." % stock(w, fid)
	if market_of(w, fid).is_empty():
		return "Food is sold at your supply depot: build one first."
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	var n := take(w, fid, int(cmd.amount), "sell")
	if n <= 0:
		return
	var s = _side(w, fid)
	s.sold = int(s.sold) + n
	w.credit(fid, {"credits": n * PRICE}, "food12_sell")
	w.emit("FoodSold", {"owner": fid, "food": n, "credits": n * PRICE})


# ---------------------------------------------------------------- tick
## Called every tick by Land12.on_tick; works once a second (tick % 20 == 3), meals at second 5 of every ten. The
## morale ceiling of a hungry side is applied every tick.
static func on_tick(w: SimWorld) -> void:
	var sides: Dictionary = w.sys_state[KEY].sides
	var fids: Array = sides.keys()
	fids.sort()
	if w.tick % SimWorld.TICK_RATE != 3:
		# a hungry side's ceiling holds every tick (Morale recovers in between, so a once-a-second clamp would leak)
		for fid in fids:
			if bool(sides[fid].hungry):
				_morale_ceiling(w, int(fid), int(sides[fid].hs))
		return
	var sec := int(w.tick / SimWorld.TICK_RATE)
	for fid in fids:
		if not w.factions.has(fid) or not bool(w.factions[fid].alive):
			continue
		var s: Dictionary = sides[fid]
		_unlimited_fill(w, int(fid))
		if sec % MEAL_SECS == 5:
			_eat(w, int(fid), s)
			if bool(w.factions[fid].get("is_ai", false)):
				SimWorld.Tactical12.food_choices(w, int(fid))   # the computer player sells surplus, farms when short
		elif bool(s.hungry) and int(s.food) >= maxi(1, meal(w, int(fid))):
			s.hungry = false   # food came in (a harvest, a sale cancelled out): fed again before the next meal
			w.emit("FoodFed", {"owner": int(fid)})
		if bool(s.hungry):
			s.hs = int(s.hs) + 1
			_morale_ceiling(w, int(fid), int(s.hs))
		else:
			s.hs = 0


static func _eat(w: SimWorld, fid: int, s: Dictionary) -> void:
	var need := meal(w, fid)
	var ate := mini(need, int(s.food))
	s.food = int(s.food) - ate
	s.total_eaten = int(s.total_eaten) + ate
	(s.made as Array).append(int(s.cur))
	(s.eaten as Array).append(ate)
	s.cur = 0
	while (s.made as Array).size() > BUCKETS:
		(s.made as Array).remove_at(0)
	while (s.eaten as Array).size() > BUCKETS:
		(s.eaten as Array).remove_at(0)
	var was := bool(s.hungry)
	s.hungry = ate < need and not w.factions[fid].has("unlimited")
	_unlimited_fill(w, fid)
	if bool(s.hungry) and not was:
		w.emit("FoodShort", {"owner": fid, "need": need, "ate": ate})
	elif was and not bool(s.hungry):
		w.emit("FoodFed", {"owner": fid})


## End of every tick (world.gd, after all systems): Morale's recovery runs after Land12 in the same tick, so the
## ceiling is applied again here and nothing reads a hungry side's morale above it (G12 review, rev12b).
static func hold_ceiling(w: SimWorld) -> void:
	var sides: Dictionary = w.sys_state[KEY].sides
	var fids: Array = sides.keys()
	fids.sort()
	for fid in fids:
		if bool(sides[fid].hungry):
			_morale_ceiling(w, int(fid), int(sides[fid].hs))


## Hungry for hs seconds: soldiers' morale is held under max - 0.5 x hs, never below the rally line + 5.
static func _morale_ceiling(w: SimWorld, fid: int, hs: int) -> void:
	var M: Dictionary = Content.rules().get("morale", {})
	var floor_m := float(M.get("rally_at", 60)) + FLOOR_OVER_RALLY
	var caps := {}   # by kind of unit: every tick, for every soldier of a hungry side (G13 slice 9 NET-06)
	for e in SimWorld.SimIndex.units_by_owner(w).get(fid, []):
		if not e.has("morale"):
			continue
		var cap = caps.get(e.def)
		if cap == null:
			var top := float(Content.unit(String(e.def)).get("morale", 100))
			cap = maxf(minf(floor_m, top), top - DRAIN_PER_SEC * float(hs))
			caps[e.def] = cap
		if e.morale > cap and w.entities.has(int(e.id)):
			e.morale = cap


# ---------------------------------------------------------------- reports
static func info_line(w: SimWorld, fid: int) -> String:
	if not has_food(w, fid):
		return ""
	var r := rates(w, fid)
	return "Food %d (+%d / -%d a minute)%s" % [stock(w, fid), int(r.made), int(r.eaten), "  HUNGRY" if hungry(w, fid) else ""]


static func report_lines(w: SimWorld, fid: int) -> Array:
	var s = _side(w, fid)
	if s == null:
		return []
	return ["Food: %d made, %d eaten, %d sold for credits." % [int(s.total_made), int(s.total_eaten), int(s.sold)]]
