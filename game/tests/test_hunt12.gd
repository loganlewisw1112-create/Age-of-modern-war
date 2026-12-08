extends "res://tests/test_base.gd"
## hunt12: animals feed the army (owner option A, 2026-12-08; docs/g12/close12/hunt12.md).
## With ecology and land use both on, at each ecology step a region where a side that eats has an idle foot unit
## gives a little food from its grazers and browsers; the animals are booked in the ledger as eaten, so the herd
## shrinks. Machine does not hunt. Two sides in one region split one hunt. Off unless both options are on.

const EM = preload("res://sim/systems/eco_match12.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Xeno = preload("res://sim/xeno12.gd")
const Transport = preload("res://sim/systems/transport.gd")   # worldfix12


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	c.ecology = true
	c.land = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _herd(w: SimWorld, i: int) -> float:
	var world: Dictionary = w.sys_state[EM.KEY].world
	var r := EM.rid(i)
	return float(world.pop[r].get("grazer", 0.0)) + float(world.pop[r].get("browser", 0.0))


## The region with the most grazers and browsers.
func _rich(w: SimWorld) -> int:
	var st: Dictionary = w.sys_state[EM.KEY]
	var best := 0
	for i in int(st.cols) * int(st.rows):
		if _herd(w, i) > _herd(w, best):
			best = i
	return best


func _centre(w: SimWorld, i: int) -> Vector2:
	var cols := int(w.sys_state[EM.KEY].cols)
	return Vector2((i % cols) * 8 + 4, (i / cols) * 8 + 4)


## Every unit stops where it is with no order but hold, out of every region (so only the hunters we place count).
func _clear_hunters(w: SimWorld) -> void:
	for fid in w.factions:
		for e in w.units_of(int(fid)):
			if EM.can_hunt(e):
				e.order = {"type": "move"}


func _hunter(w: SimWorld, fid: int, i: int) -> Dictionary:
	var id := w.spawn_unit("rifleman", fid, _centre(w, i))
	var e: Dictionary = w.entities[id]
	e.order = {"type": "idle"}
	e.moving = false
	return e


func _hunted_food(w: SimWorld, fid: int) -> float:
	var hs: Dictionary = w.sys_state[EM.KEY].get("hunt", {})
	if hs.is_empty():
		return 0.0
	return float((hs.food as Dictionary).get(fid, 0)) + float((hs.carry as Dictionary).get(fid, 0.0))


func test_off_unless_ecology_and_land_use() -> void:
	for extra in [{"land": false}, {"ecology": false}]:
		var w := _match(extra)
		if w.sys_state.has(EM.KEY):
			_hunter(w, 0, _rich(w))
			for k in 2:
				EM.step(w)
			check(not w.sys_state[EM.KEY].has("hunt"), "ecology without land use: no hunting state")
			check_eq(EM.hunt_food(w, 0), 0, "ecology without land use: no hunted food")
		else:
			check(not Food12.on(w) or not w.sys_state.has(EM.KEY), "land use without ecology: no ecology, nothing to hunt")
			check_eq(EM.hunt_food(w, 0), 0, "land use without ecology: no hunted food")


func test_a_hunter_takes_food_and_the_herd_shrinks() -> void:
	var a := _match()
	var b := _match()
	_clear_hunters(a)
	_clear_hunters(b)
	var i := _rich(a)
	_hunter(a, 0, i)
	var busy := _hunter(b, 0, i)
	busy.order = {"type": "move"}   # same unit in b, but busy: no hunt there
	var food0 := Food12.stock(a, 0)
	EM.step(a)
	EM.step(b)
	var hs: Dictionary = a.sys_state[EM.KEY].hunt
	var got := float(hs.region.get(i, 0.0))
	var H := EM.hunt_rules()
	check(got > 0.0 and got <= float(H.max) + 0.001, "one hunt in the region: %.3f animals (max %s)" % [got, str(H.max)])
	check(absf((_herd(b, i) - _herd(a, i)) - got) < 0.01, "the herd is smaller by what was hunted (%.3f against %.3f)" % [_herd(b, i) - _herd(a, i), got])
	check_eq(int(a.sys_state[EM.KEY].audit_bad), 0, "the ledger still balances (hunted animals booked as eaten)")
	var food := float(hs.last[i][1])
	check(food > 0.0, "the hunt made food (%.2f)" % food)
	check_eq(Food12.stock(a, 0) - food0, int(hs.food.get(0, 0)), "the whole food went into side 0's stock")
	check(absf(_hunted_food(a, 0) - food) < 0.01, "food plus the kept fraction is the hunt's food")
	var saw := false
	for ev in a.events:
		if String(ev.get("type", "")) == "FoodMade" and String(ev.get("src", "")) == "hunt":
			saw = true
	check(saw or int(hs.food.get(0, 0)) == 0, "a FoodMade event names the hunt")
	check(not b.sys_state[EM.KEY].has("hunt") or float((b.sys_state[EM.KEY].hunt.region as Dictionary).get(i, 0.0)) == 0.0, "a unit with an order does not hunt")


func test_machine_does_not_hunt() -> void:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	c.sides[1].faction = "machine"
	c.ecology = true
	c.land = true
	var w := SimWorld.new_match(c)
	_clear_hunters(w)
	var i := _rich(w)
	_hunter(w, 1, i)
	check(not Food12.has_food(w, 1), "Machine has no food")
	check(not EM.hunters(w).has(i), "a Machine foot unit is not a hunter")
	EM.step(w)
	check(not w.sys_state[EM.KEY].has("hunt") or float((w.sys_state[EM.KEY].hunt.region as Dictionary).get(i, 0.0)) == 0.0, "nothing hunted where only Machine stands")


func test_two_sides_split_one_hunt() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	_hunter(w, 1, i)
	_hunter(w, 0, i)
	_hunter(w, 0, i)
	check_eq(EM.hunters(w).get(i, []), [0, 1], "both sides hunt there, in side id order")
	EM.step(w)
	var hs: Dictionary = w.sys_state[EM.KEY].hunt
	var got := float(hs.region.get(i, 0.0))
	check(got <= float(EM.hunt_rules().max) + 0.001, "still one hunt in the region (%.3f animals)" % got)
	check(absf(_hunted_food(w, 0) - _hunted_food(w, 1)) < 0.001, "the food is split equally (%.3f and %.3f)" % [_hunted_food(w, 0), _hunted_food(w, 1)])
	check(absf(_hunted_food(w, 0) + _hunted_food(w, 1) - float(hs.last[i][1])) < 0.01, "the shares add up to the hunt")


func test_shelling_means_less_food_later() -> void:
	var a := _match()
	var b := _match()
	_clear_hunters(a)
	_clear_hunters(b)
	var i := _rich(a)
	_hunter(a, 0, i)
	_hunter(b, 0, i)
	b.sys_state[EM.KEY].harm[i] = 200.0    # a heavy shelling in b before the first step
	for k in 6:
		EM.step(a)
		EM.step(b)
	check(_hunted_food(b, 0) < _hunted_food(a, 0) * 0.8, "shelled herd gives less food (%.1f against %.1f)" % [_hunted_food(b, 0), _hunted_food(a, 0)])
	check(_herd(b, i) < _herd(a, i), "and the shelled herd is smaller")


func test_a_small_herd_can_be_hunted_out() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	var world: Dictionary = w.sys_state[EM.KEY].world
	world.pop[EM.rid(i)].grazer = 2.0
	world.pop[EM.rid(i)].browser = 0.0
	world.pop[EM.rid(i)].stalker = 0.0
	# no neighbours bring animals in for this check
	for sid in ["grazer", "browser", "stalker"]:
		for r in (world.regions[EM.rid(i)].neighbours as Array):
			world.pop[r][sid] = 0.0
	_hunter(w, 0, i)
	var gone := false
	for k in 40:
		EM.step(w)
		if _herd(w, i) < Xeno.EXTINCT_BELOW:
			gone = true
			break
	check(gone, "a herd of 2 grazers with a hunter on it is hunted out (left %.2f)" % _herd(w, i))
	check_eq(int(w.sys_state[EM.KEY].audit_bad), 0, "the books balance all the way")


func test_small_beside_a_farm() -> void:
	var H := EM.hunt_rules()
	var best := 0.0
	for sid in H.food:
		best = maxf(best, float(H.food[sid]))
	var ff: Dictionary = {}
	var defs := FileAccess.get_file_as_string("res://content/g12/defs_g12_farm.json")
	var j = JSON.parse_string(defs)
	if j is Dictionary:
		ff = _find(j, "a_field_farm")
	var cyc := 0.0
	for c in ff.get("cycle", [24, 24, 24, 48]):
		cyc += float(c)
	var farm_step := float(ff.get("items", 6)) * float(ff.get("food", 60)) * float(EM.rules().get("step_s", 30)) / cyc
	var hunt_step := float(H.max) * best
	check(hunt_step < 0.5 * farm_step, "a full region gives at most %.0f food a step, a full Field Farm %.0f" % [hunt_step, farm_step])


func _find(d, key: String) -> Dictionary:
	if d is Dictionary:
		if (d as Dictionary).has(key) and d[key] is Dictionary:
			return d[key]
		for k in d:
			var r := _find(d[k], key)
			if not r.is_empty():
				return r
	return {}


func test_the_player_sees_it() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	var u := _hunter(w, 0, i)
	EM.step(w)
	var line := String(EM.info(w, u)[0])
	check(line.contains("hunted for food"), "the ground line (unit card and F8 map key) says food came from hunting: %s" % line)
	var all := "\n".join(EM.report_lines(w))
	check(all.contains("Hunted for food"), "the report says what was hunted and the food each side got")


func test_computer_match_hunts_and_same_hash_twice() -> void:
	var runs: Array = []
	for k in 2:
		var c := SimWorld.default_config()
		c.seed = 3
		c.sides[0].ai = true
		c.sides[1].faction = "shadow_coalition"
		c.ecology = true
		c.land = true
		var w := SimWorld.new_match(c)
		w.run_ticks(3000)
		runs.append(w)
	check_eq(runs[0].state_hash(), runs[1].state_hash(), "two runs with hunting give the same hash")
	var total := 0
	for fid in runs[0].factions:
		total += EM.hunt_food(runs[0], int(fid))
	check(total > 0, "the computer sides hunt with no new code (food %d)" % total)
	check_eq(int(runs[0].sys_state[EM.KEY].audit_bad), 0, "the books balanced on every step")


# ---------------------------------------------------------------- worldfix12 (review findings)
## The last animals of a kind are hunted out only when that still fits in the hunt's take: a hunt never takes more
## than `max` animals or `share` of the herd (review: grazer 7.5 + browser 0.6 took 2.45 with max 2).
func test_the_mop_up_stays_inside_the_take() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	var st: Dictionary = w.sys_state[EM.KEY]
	var world: Dictionary = st.world
	world.pop[EM.rid(i)].grazer = 7.5
	world.pop[EM.rid(i)].browser = 0.6
	_hunter(w, 0, i)
	var H := EM.hunt_rules()
	var take := minf(float(H.max), float(H.share) * 8.1)
	var L := {"grazer": {"eaten": 0.0}, "browser": {"eaten": 0.0}}   # the step's ledger (EM.step builds it, then clears it)
	world.ledger = {EM.rid(i): L}
	var e0 := 0.0
	EM._hunt(w, st, world)
	var got := float(st.hunt.region.get(i, 0.0))
	check(got > 0.0 and got <= take + 0.0002, "one hunt takes %.4f animals, at most its take %.4f (max %s)" % [got, take, str(H.max)])
	var left := float(world.pop[EM.rid(i)].grazer) + float(world.pop[EM.rid(i)].browser)
	check(absf(left - (8.1 - got)) < 0.0002, "the herd is smaller by exactly that (%.4f left)" % left)
	check(absf(float(L.grazer.eaten) + float(L.browser.eaten) - e0 - got) < 0.0002,
		"what was taken is what the ledger books as eaten")


## Hunting state (food, the kept fractions per side) survives a save and load: the loaded match goes on exactly as the
## one that was never saved.
func test_hunting_survives_save_and_load() -> void:
	var a := _match()
	_clear_hunters(a)
	var i := _rich(a)
	_hunter(a, 0, i)
	_hunter(a, 1, i)
	EM.step(a)
	var b := SimWorld.from_dict(bytes_to_var(var_to_bytes(a.to_dict())))
	check(b != null and b.sys_state[EM.KEY].has("hunt"), "the loaded match has the hunting state")
	if b == null:
		return
	check_eq(b.sys_state[EM.KEY].hunt.carry, a.sys_state[EM.KEY].hunt.carry, "the kept fractions are the same after loading")
	for k in 3:
		EM.step(a)
		EM.step(b)
	check(_hunted_food(b, 0) > 0.0 and absf(_hunted_food(a, 0) - _hunted_food(b, 0)) < 0.0001 and absf(_hunted_food(a, 1) - _hunted_food(b, 1)) < 0.0001,
		"three more hunts give the same food (%.4f and %.4f)" % [_hunted_food(a, 0), _hunted_food(b, 0)])
	check_eq(a.state_hash(), b.state_hash(), "and the same state hash")


## A unit in a building or carried in a transport does not hunt.
func test_units_inside_do_not_hunt() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	var g := _hunter(w, 0, i)
	g["garrisoned_in"] = 99
	check(not EM.can_hunt(g) and not EM.hunters(w).has(i), "a garrisoned unit is not a hunter")
	g.erase("garrisoned_in")
	check(EM.hunters(w).has(i), "the same unit out of the building is")
	var apc := w.spawn_unit("a_apc", 0, _centre(w, i) + Vector2(1.5, 0.0))
	check(Transport.load_now(w, w.entities[apc], g), "the unit boards an APC")
	check(not EM.hunters(w).has(i), "a unit carried in a transport is not a hunter")
	EM.step(w)
	check_eq(_hunted_food(w, 0), 0.0, "and nothing is hunted for it")


## A side that is out of the match does not hunt.
func test_an_eliminated_side_does_not_hunt() -> void:
	var w := _match()
	_clear_hunters(w)
	var i := _rich(w)
	_hunter(w, 1, i)
	check(EM.hunters(w).has(i), "side 1 hunts there while it is in the match")
	w.factions[1].alive = false
	check(not EM.hunters(w).has(i), "and not once it is out")
	EM.step(w)
	check_eq(_hunted_food(w, 1), 0.0, "no food for a side that is out")
